# terraform-azure

[![PR checks](https://github.com/daemonum/terraform-azure/actions/workflows/pr.yml/badge.svg)](https://github.com/daemonum/terraform-azure/actions/workflows/pr.yml)

A multi-environment Azure platform in Terraform for a regulated healthcare setting: AKS,
private Key Vault, networking and monitoring as four composable modules across `dev` and
`prod`. It ships through OIDC-authenticated GitHub Actions with approval gates, encrypted
saved plans and policy scanning, then verifies each deployment with a read-only PowerShell
script.

## Proven

- Dev deployed end-to-end through the deploy workflow on 2026-12-20 (plan, approval, apply).
- The `verify` job passed 18 of 18 checks against live dev on 2026-12-20.
- Dev was torn down with the destroy workflow the same day, confirmed empty, and its Key Vault
  purged; prod has not been deployed.
- Every pull request runs `terraform fmt`, `validate`, TFLint, Checkov, `terraform-docs`,
  actionlint and PSScriptAnalyzer.

## Skills shown

| Topic | Where the code shows it |
| ----- | ----------------------- |
| Azure | AKS, Key Vault with private endpoint and private DNS, Entra ID and workload identity, managed identities, Azure Monitor diagnostics and alerts. |
| Terraform modules | Four composable modules (`network`, `keyvault`, `aks`, `monitoring`) with typed inputs and generated docs. |
| CI/CD | OIDC-authenticated GitHub Actions, approval gates, encrypted saved plans, deploy and destroy workflows. |
| Security | Least-privilege role assignments, network isolation, Checkov policy scanning with justified skips. |
| PowerShell | Read-only post-deploy verification script, linted with PSScriptAnalyzer. |
| Cost control | AKS Free tier, per-environment Log Analytics daily caps, tear down after testing. |

## Highlights

| Area | What it shows |
| ---- | ------------- |
| Terraform modules | Four composable modules (`network`, `keyvault`, `aks`, `monitoring`) with typed, validated inputs and `terraform-docs` generated module READMEs. |
| Two environments | `dev` and `prod` root modules share the same modules and differ in region, names and address space, node count/zones, Key Vault purge protection and log ingestion cap. |
| Networking | VNet with `aks_nodes` and `private_endpoints` subnets, each with an NSG that allows only the traffic Azure and the cluster need. |
| Key Vault | RBAC authorization, public network access disabled, deny-by-default firewall, private endpoint and linked private DNS zone. |
| AKS | Microsoft Entra ID integration with Azure RBAC, local Kubernetes accounts disabled, OIDC issuer and workload identity enabled, Azure Policy and patch/NodeImage auto-upgrades. |
| Workload identity | OIDC issuer and workload identity enabled on the cluster; the Key Vault secrets provider gets its own identity for secret access. |
| Cilium overlay | Azure CNI overlay with Cilium data plane and network policy, so pods take IPs from a separate pod CIDR and the node subnet stays small. |
| Monitoring and alerts | Log Analytics workspace (PerGB2018, 30-day retention), diagnostic settings for AKS and Key Vault, an email action group and a node CPU above 80% metric alert. |
| Remote state | Azure Storage backend with Entra ID authentication (`use_azuread_auth = true`) and separate state keys for dev and prod. |
| PR checks | Pull requests run Terraform fmt, validate both environments, TFLint with the repo ruleset, Checkov, terraform-docs drift checks and actionlint using tools pinned in `mise.toml`, and PSScriptAnalyzer pinned to 1.25.0 from PSGallery. |
| Verification | Read-only `scripts/Test-Deployment.ps1` checks a deployed environment with Azure CLI show/list commands and a PASS/FAIL table; runs as the deploy workflow's `verify` job and locally after `az login`. |
| Deploy workflow | Pushes to `main` (dev) or a manual dispatch (dev/prod) run an OIDC-authenticated Terraform plan, wait for GitHub environment approval, apply the encrypted saved plan, then run the read-only verification check. |
| Destroy workflow | A manual dispatch on `main` with a matching confirmation input runs an OIDC-authenticated destroy plan, then waits for GitHub environment approval before applying the encrypted saved destroy plan. Shares the deploy concurrency group per environment so deploy and destroy never overlap. |

## Architecture

The diagram shows one environment (dev addresses shown; prod uses `10.21.0.0/16`).

```mermaid
flowchart TB
  subgraph RG["Resource group"]
    subgraph VNET["Virtual network 10.20.0.0/16"]
      SNET_AKS["aks_nodes subnet<br/>10.20.1.0/24"]
      NSG_AKS["aks_nodes NSG<br/>allow Azure Load Balancer inbound"]
      SNET_PE["private_endpoints subnet<br/>10.20.2.0/24"]
      NSG_PE["private_endpoints NSG<br/>allow aks_nodes TCP 443<br/>deny VirtualNetwork inbound"]
      PE["Private endpoint<br/>Key Vault vault subresource"]
    end
    UAMI["User-assigned identity<br/>AKS control plane"]
    AKS["AKS cluster<br/>Entra ID and Azure RBAC<br/>local accounts disabled<br/>workload identity, Cilium overlay"]
    KV["Key Vault<br/>RBAC mode<br/>public access disabled<br/>deny-by-default firewall"]
    DNS["Private DNS zone<br/>privatelink.vaultcore.azure.net"]
    LAW["Log Analytics workspace<br/>AKS and Key Vault diagnostics"]
    ALERT["Metric alert<br/>AKS node CPU above 80%"]
    AG["Action group<br/>email receiver"]
  end
  ST["Remote state<br/>storage account stdaemonumtfstate<br/>container tfstate, Entra ID auth"]

  NSG_AKS --- SNET_AKS
  NSG_PE --- SNET_PE
  SNET_PE --- PE
  PE --> KV
  DNS -.-> PE
  UAMI --> AKS
  SNET_AKS --> AKS
  AKS -->|secrets provider reads| KV
  AKS --> LAW
  KV --> LAW
  AKS --> ALERT
  ALERT --> AG
  AKS -.->|state stored in| ST
```

## Environments

| Setting | dev | prod |
| ------- | --- | ---- |
| Region | `westus` | `westus2` |
| Resource group | `rg-daemonum-dev-wus` | `rg-daemonum-prod-wus2` |
| VNet address space | `10.20.0.0/16` (`10.20.1.0/24` nodes, `10.20.2.0/24` endpoints) | `10.21.0.0/16` (`10.21.1.0/24` nodes, `10.21.2.0/24` endpoints) |
| AKS system node pool | 1 node, no availability zones | 3 nodes, zones `1`, `2`, `3` |
| VM size and OS disk | `Standard_D2as_v4`, 30 GiB, max 110 pods | `Standard_D2as_v5`, 30 GiB, max 110 pods |
| Key Vault purge protection | Off | On |
| Log Analytics retention / daily cap | 30 days / 1 GB | 30 days / 10 GB |
| Remote state key | `dev.terraform.tfstate` | `prod.terraform.tfstate` |

Dev uses the v4 size because the subscription has no DASv5 vCPU quota.

Other defaults are shared: AKS Free SKU tier, Kubernetes automatic patch upgrades,
NodeImage OS upgrades, Azure Policy enabled, secret rotation enabled, and a private Key Vault
endpoint in every environment.

## Security design

- **No stored credentials.** Providers authenticate with `ARM_*` environment variables (CI
  adds `ARM_USE_OIDC`), state uses Entra ID auth (`use_azuread_auth = true`,
  `storage_use_azuread = true`), and `.gitignore` excludes all `*.tfvars` except placeholder
  example files. No secrets are committed.
- **Entra ID everywhere.** AKS uses Microsoft Entra ID with Azure RBAC
  (`azure_rbac_enabled = true`), Key Vault uses RBAC authorization instead of access
  policies, and OIDC issuer plus workload identity are enabled for federated cluster
  workloads.
- **Local accounts disabled.** `local_account_disabled = true` removes certificate-based
  cluster admin access, so sign-in goes through Entra ID.
- **Exactly three role assignments**, each scoped to the resource that needs it:

  | Role | Scope | Principal | Why |
  | ---- | ----- | --------- | --- |
  | Network Contributor | `aks_nodes` subnet | AKS user-assigned control-plane identity | Lets AKS manage load balancer frontends, NICs and subnet resources for the cluster. |
  | Azure Kubernetes Service RBAC Cluster Admin | AKS cluster | Operator object ID from `cluster_admin_object_id` | Grants the operator Kubernetes admin access through Azure RBAC, not local accounts. |
  | Key Vault Secrets User | Key Vault | AKS Key Vault secrets provider identity | Lets the cluster's secrets store provider read secrets from the vault. |

  The deployment identity, the user-assigned managed identity `id-daemonum-github`, holds
  the built-in `Contributor` role on the subscription plus the built-in
  `Role Based Access Control Administrator` role with an Azure ABAC condition that lets it
  assign or remove only these three roles, so it never holds `Owner` or
  `User Access Administrator`. This identity, its GitHub federated credentials and the state
  storage are set up by hand on purpose, because creating them needs Owner-level rights the
  pipeline should never hold.
- **Private Key Vault.** Public network access is disabled with a deny-by-default firewall,
  and the vault is reachable only through a private endpoint in the `private_endpoints`
  subnet and a linked `privatelink.vaultcore.azure.net` private DNS zone. That subnet's NSG
  allows TCP 443 only from the `aks_nodes` subnet and denies other virtual network inbound
  traffic. Dev turns purge protection off so the vault can be destroyed and recreated; prod
  leaves it on. Both environments explicitly set the `key_vault`
  `purge_soft_delete_on_destroy = true` provider feature so a destroy in dev purges the
  vault while prod purge protection keeps it soft-deleted for its retention period.
- **Justified Checkov skips.** Repo-wide skips live in `.checkov.yaml` with a reason each:
  `CKV_AZURE_170` (Free SKU tier to keep cost down; `sku_tier` allows Standard),
  `CKV_AZURE_115` (GitHub-hosted runners cannot reach a private API server; Entra ID-only
  login, disabled local accounts and an optional API allow list compensate),
  `CKV_AZURE_117` (platform-managed disk encryption; customer-managed keys are a roadmap
  item), `CKV_AZURE_232` (single node pool; a user pool adds nodes), `CKV_AZURE_226`
  (default VM size has insufficient local storage for an ephemeral OS disk) and
  `CKV_AZURE_227` (needs a subscription-level feature registration outside this repo). Two
  inline skips cover `CKV_AZURE_168` (Checkov cannot resolve `max_pods` from a module input
  object and assumes 30) and `CKV2_AZURE_31` (false positive for `for_each` subnets where
  every subnet with an NSG is associated, but Checkov links only the first). TFLint's
  `prevent_destroy` rule is disabled so test environments stay destroyable.

## Design decisions

- **West US 2 for prod over West US**, because West US has no availability zones; dev stays
  in West US without zones and prod spreads three nodes across zones 1, 2 and 3.
- **Public AKS API with Entra ID sign-in over authorized IP ranges**, because GitHub-hosted
  runner IPs change, and **over a private cluster**, because a private cluster needs a
  self-hosted runner or VPN to reach the API server. Both environments currently pass an
  empty authorized IP range list; the module supports an allow list when needed.
- **A user-assigned control-plane identity over a system-assigned one**, so the identity
  exists before the cluster and the `aks_nodes` subnet role assignment can be created first;
  the cluster module depends on that assignment.
- **Azure CNI overlay with Cilium over a flat Azure CNI pod subnet**, because pods take IPs
  from the pod CIDR (`192.168.0.0/16`) instead of the node subnet, keeping the node subnet
  small while Cilium provides the data plane and network policy engine.
- **Key Vault RBAC mode over access policies**, because it uses standard Azure role
  assignments for data-plane access and fits the Entra ID identity model used across the
  rest of the environment.
- **A single system node pool on the Free SKU tier** (for now), to keep the test footprint
  and cost small; Standard tier and a separate user pool are noted as roadmap items in the
  Checkov skip reasons.

## Repository layout

```
.
├── .github/workflows/pr.yml      # pull request checks including PSScriptAnalyzer
├── .github/workflows/deploy.yml  # OIDC plan, approval-gated apply and verify
├── .github/workflows/destroy.yml # OIDC destroy plan and approval-gated destroy
├── .checkov.yaml                 # Checkov frameworks and justified skips
├── .terraform-docs.yml           # terraform-docs formatter and injection config
├── .tflint.hcl                   # Terraform and AzureRM lint rules
├── mise.toml                     # pinned local/CI tool versions
├── environments/
│   ├── dev/                      # dev root: main, locals, variables, outputs, providers, versions
│   └── prod/                     # prod root with the same file set and backend key
├── modules/
│   ├── aks/                      # AKS cluster, Entra ID RBAC, overlay networking, monitoring hook
│   ├── keyvault/                 # Key Vault, optional private endpoint and role assignments
│   ├── monitoring/               # Log Analytics, action group, diagnostic settings, metric alerts
│   └── network/                  # VNet, subnets, NSGs and rules
└── scripts/
    └── Test-Deployment.ps1       # read-only post-deploy Azure verification
```

Each `environments/*` directory also contains a `terraform.tfvars.example` with placeholder
values and a provider lock file.

## Verification

`scripts/Test-Deployment.ps1` is a read-only post-deploy check for one environment
(`dev` or `prod`). It uses only Azure CLI `show` and `list` commands with `-o json` piped
to `ConvertFrom-Json`, so it never changes Azure resources. It checks:

- the resource group exists;
- AKS `provisioningState` is `Succeeded` and `powerState` is `Running`;
- the system node pool node count and VM size match the environment;
- Entra ID is managed with Azure RBAC enabled, local accounts are disabled, and the OIDC
  issuer and workload identity are enabled;
- Key Vault RBAC authorization is on, public network access is `Disabled`, and purge
  protection matches the environment;
- the private endpoint connection is `Approved` and the private DNS zone has an A record for
  the vault;
- diagnostic settings on AKS and Key Vault point to the Log Analytics workspace;
- the CPU metric alert exists and is enabled, and the action group exists.

It prints a Check, Result and Detail table and exits 1 if any check fails. Detail never
includes resource IDs, subscription IDs, tenant IDs, object IDs or email addresses so the
output is safe in public logs. The deploy workflow runs it as the `verify` job after `apply`
(and also when `apply` is skipped because there are no changes). Locally, run it after
`mise install` and `az login`:

```sh
pwsh scripts/Test-Deployment.ps1 -Environment dev
```

It ran as the `verify` job against dev on 2026-12-20 and passed 18 of 18 checks. The first
live run reported one false failure in the Key Vault purge protection check, which treated
Azure's unset (`null`) value as unreadable; that was fixed in the next change.

## Tear down

To destroy an environment, open **Actions → Destroy → Run workflow** on the `main` branch,
choose `dev` or `prod`, and type the same environment name in `confirm`. The plan job refuses
to run if `confirm` does not match the chosen environment. If there are changes, the destroy
job waits for approval of the `dev` or `prod` GitHub environment before it applies the saved
destroy plan. The `tfdestroy-<env>` artifact expires after one day, so approval must happen
within that window.

The destroy plan removes the resources managed in that environment's Terraform state: the
resource group, virtual network, subnets and NSGs, the AKS cluster (including the
Azure-managed node resource group `MC_*` that holds its nodes), the user-assigned control
plane identity, Key Vault, private endpoint, private DNS zone and VNet link, Log Analytics
workspace, action group, metric alert, diagnostic settings and the Terraform role assignments
(Network Contributor on the `aks_nodes` subnet, AKS RBAC Cluster Admin on the cluster and Key
Vault Secrets User on the vault). The remote state storage and the deployment identity are
set up manually outside Terraform and are not removed.

Key Vault purge behaviour differs only by purge protection, which is set per environment in
`locals.tf`:

- **dev:** purge protection is off. Both environments set the provider's `key_vault`
  `purge_soft_delete_on_destroy = true`, so after the vault is soft-deleted on destroy the
  provider purges it, and the vault name can be recreated immediately.
- **prod:** purge protection is on. Azure does not allow the soft-deleted vault to be purged
  until its retention period ends, so the provider leaves it soft-deleted. The module default
  `soft_delete_retention_days` is 7, so the vault stays soft-deleted and recoverable for that
  period before Azure purges it. Prod purge protection is unchanged.

The destroy workflow was run in dev on 2026-12-20, removing the dev resources and purging the
Key Vault.

## Manual setup

The deployment identity and state storage are created by hand on purpose: creating them
needs Owner-level rights that the pipeline should never hold.

- The user-assigned managed identity `id-daemonum-github`, holding the built-in `Contributor`
  role on the subscription and `Role Based Access Control Administrator` conditioned to the
  three roles above, plus `Storage Blob Data Contributor` on the `tfstate` container. There is
  no app registration; `AZURE_CLIENT_ID` is this identity's client ID.
- GitHub repository secrets: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`,
  `ALERT_EMAIL`, `CLUSTER_ADMIN_OBJECT_ID` and `TF_PLAN_PASSPHRASE`. `TF_PLAN_PASSPHRASE` is
  a long random value generated straight into GitHub (for example with `gh secret set`) and
  never needs to be known by a person; the deploy workflow uses it to encrypt the saved plan
  artifact.
- Required reviewers on the `dev` and `prod` GitHub environments; the deploy workflow's apply
  job and the destroy workflow's destroy job target the chosen environment and wait for
  approval.
- Federated credentials on `id-daemonum-github`. This repository uses GitHub immutable OIDC
  subjects, so the issuer prefix is `repo:daemonum@91997921/terraform-azure@1503708657` and
  the subjects are:
  - plan (`github-main`, entity **Branch**, branch `main`):
    `repo:daemonum@91997921/terraform-azure@1503708657:ref:refs/heads/main`, used by the
    `plan` and `verify` jobs, which have no GitHub environment so they do not need approval;
  - apply and destroy (entity **Environment**, one credential each for `dev` and `prod`):
    `repo:daemonum@91997921/terraform-azure@1503708657:environment:dev` and
    `repo:daemonum@91997921/terraform-azure@1503708657:environment:prod`, used by the apply
    and destroy jobs.
  When adding a federated credential in the Azure portal, the portal fills the subject in
  from the selected scenario. Verify the actual customization with
  `gh api repos/daemonum/terraform-azure/actions/oidc/customization/sub`.

## Local checks

Install the pinned tools and run the same checks with [mise](https://mise.jdx.dev):

```sh
mise install

terraform fmt -check -recursive

for dir in modules/*/; do
  terraform-docs -c .terraform-docs.yml --output-check --lockfile=false "$dir"
done

for env in environments/*; do
  terraform -chdir="$env" init -backend=false -input=false
  terraform -chdir="$env" validate
done

tflint --init --config="$PWD/.tflint.hcl"
tflint --recursive --config="$PWD/.tflint.hcl"

checkov -d . --config-file .checkov.yaml
actionlint

pwsh -NoProfile -Command '
  Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
  Install-Module PSScriptAnalyzer -RequiredVersion 1.25.0 -Scope CurrentUser -Force
  Invoke-ScriptAnalyzer -Path scripts -Recurse -Severity Warning, Error
'
```

## Cost note

This configuration creates billable resources if applied: AKS worker nodes and their OS
disks, Log Analytics ingestion and retention (capped per day per environment), and the Key
Vault private endpoint (plus private DNS and outbound data charges). The Free AKS SKU tier
avoids the cluster uptime SLA charge but not node or log costs. Plan a short test deployment
and then tear it down with the **Destroy** workflow (or `terraform destroy` locally) after
approval. In dev, purge protection is off so the vault is purged on destroy and can be
recreated; in prod, purge protection keeps the soft-deleted vault recoverable for its
retention period.

## Known limitations

- Prod uses `Standard_D2as_v5` for its system node pool, but this subscription has no vCPU
  quota for that size. `Standard_D2as_v4` is not offered to this subscription in `westus2`
  zones 1 and 2, so prod needs a different VM size or a quota request before it can deploy.
- The plan, verify, apply and destroy jobs share one deployment identity
  (`id-daemonum-github`) with write access to the subscription, so the plan and verify jobs
  could change Azure without waiting for approval. A separate read-only identity for the plan
  and verify jobs is on the roadmap.

## How the pipelines work

### Pull request checks

`.github/workflows/pr.yml` runs on every pull request with read-only contents and cancels
superseded runs in the same workflow/ref. It checks out the PR without persisting
credentials and installs the tool versions pinned in `mise.toml`, then runs:

1. `terraform fmt -check -recursive`
2. `terraform-docs --output-check` on every `modules/*/` directory
3. `terraform init -backend=false` and `terraform validate` on each `environments/*` root
   (and `bootstrap` if that directory exists)
4. `tflint --init` and `tflint --recursive` with the absolute path to `.tflint.hcl`
   (Terraform recommended rules, AzureRM rules and naming/documentation checks)
5. `checkov -d . --config-file .checkov.yaml` for Terraform and GitHub Actions
6. `actionlint` on the workflows
7. `PSScriptAnalyzer` (pinned `1.25.0` from PSGallery) on `scripts/` recursively with
   Warning and Error severity

Checkout, mise and tool setup actions are pinned to commit SHAs.

### Deploy workflow

`.github/workflows/deploy.yml` runs on pushes to `main` that touch `environments/**`,
`modules/**`, `mise.toml` or the workflow file (deploying `dev`), and on `workflow_dispatch`
with an `environment` choice of `dev` or `prod`; dispatch runs are allowed only on `main`.
It has `contents: read` at workflow level, and each job adds `id-token: write` for OIDC.
The `plan` and `apply` jobs install only Terraform from `mise.toml` with the mise action
cache disabled and run `terraform init -input=false -lockfile=readonly`; the `verify` job
installs only PowerShell and authenticates the Azure CLI with `azure/login` (pinned
`v3.1.0` by commit SHA) using OIDC and no GitHub environment, so it uses the same
`github-main` branch federated credential as `plan`. All jobs have timeouts. Runs for the
same environment are serialized in the `deploy-<env>` concurrency group and an in-progress
run is never cancelled, but GitHub keeps only one pending run per group, so a newer queued
run replaces an older queued one.

1. The `plan` job has no GitHub environment, so it starts without approval. It uses
   Terraform's native OIDC authentication (`ARM_USE_OIDC=true`, `ARM_CLIENT_ID`,
   `ARM_TENANT_ID`, `ARM_SUBSCRIPTION_ID` from repository secrets; no `azure/login`), sets
   `TF_VAR_alert_email` and `TF_VAR_cluster_admin_object_id` from repository secrets, runs
   `terraform init -input=false -lockfile=readonly` then
   `plan -input=false -detailed-exitcode -out=tfplan`, and records `has_changes` from the
   exit code (0 none, 2 changes, other error). When `has_changes` is true, it encrypts the
   saved plan to `tfplan.enc` with `openssl enc -aes-256-cbc -pbkdf2` using
   `TF_PLAN_PASSPHRASE` as an environment variable (failing clearly if the secret is empty)
   and deletes the plaintext `tfplan`. `alert_email` and `cluster_admin_object_id` are marked
   sensitive in both environments so Terraform redacts them from plan output; the workflow
   never echoes variables or writes the plan to the job summary.
2. The encrypted plan `tfplan.enc` and the environment's `.terraform.lock.hcl` are uploaded
   as the `tfplan-<env>` artifact only when `has_changes` is true, with `retention-days: 1`
   (hidden files included for the lock file). The plaintext plan is never uploaded. Because
   the artifact expires after one day, an approval must happen within that window.
3. The `apply` job needs `plan`, runs only when `has_changes` is true, and targets the GitHub
   environment `dev` or `prod` (the approval gate and the `environment:<env>` federated
   credential subject). It downloads the artifact, decrypts `tfplan.enc` to `tfplan` using
   `TF_PLAN_PASSPHRASE` (failing clearly if the secret is empty), runs
   `terraform init -input=false -lockfile=readonly` and applies exactly the saved plan with
   `terraform apply -input=false tfplan`.
4. The `verify` job needs `plan` and `apply`, runs with `always()` when `plan` succeeded
   and `apply` succeeded or was skipped (no changes), has no GitHub environment, logs in with
   `azure/login` OIDC from the same `AZURE_CLIENT_ID`, `AZURE_TENANT_ID` and
   `AZURE_SUBSCRIPTION_ID` secrets, installs PowerShell from `mise.toml` with caching
   disabled, and runs `scripts/Test-Deployment.ps1 -Environment "$ENVIRONMENT"` with the
   environment expression from the dispatch input falling back to `dev`.

The saved plan is encrypted before upload, so the artifact contains only ciphertext and the
lock file, and the plaintext plan exists only on the ephemeral runner. Dev was deployed
through this workflow on 2026-12-20; prod has not been deployed.

### Destroy workflow

`.github/workflows/destroy.yml` runs only on `workflow_dispatch` (and only when the ref is
`refs/heads/main`), with inputs `environment` (choice `dev` or `prod`, default `dev`) and
`confirm` (required string). It uses the same `deploy-<env>` concurrency group as the deploy
workflow with `cancel-in-progress: false`, so a destroy and a deploy for the same environment
never overlap (GitHub still keeps only one pending run per group). It also has
`contents: read` at workflow level, per-job `id-token: write`, the same OIDC settings from
repository secrets, mise-installed Terraform with cache disabled, `terraform init
-input=false -lockfile=readonly` and job timeouts.

1. The `plan` job has no GitHub environment. Its first step fails immediately unless
   `confirm` equals the chosen `environment`, with both inputs read from environment
   variables and never interpolated into the script. It then runs
   `terraform plan -destroy -input=false -detailed-exitcode -out=tfplan` with
   `TF_VAR_alert_email` and `TF_VAR_cluster_admin_object_id` from repository secrets, and
   records `has_changes` from the exit code (0 none, 2 changes, other error). When there are
   changes it encrypts the plan to `tfplan.enc` with `openssl enc -aes-256-cbc -pbkdf2`
   using `TF_PLAN_PASSPHRASE` from an environment variable, deletes the plaintext plan and
   uploads only `tfplan.enc` and `.terraform.lock.hcl` as the `tfdestroy-<env>` artifact
   with `retention-days: 1`.
2. The `destroy` job needs `plan`, runs only when `has_changes` is true, and targets the
   GitHub environment `dev` or `prod` (the approval gate and the `environment:<env>`
   federated credential subject). It downloads `tfdestroy-<env>`, decrypts `tfplan.enc`, runs
   `terraform init -input=false -lockfile=readonly` and applies the saved destroy plan with
   `terraform apply -input=false tfplan`.

Like deploy, the destroy workflow never echoes variables or writes to the job summary.

## Status and roadmap

**Built:** the four Terraform modules, the `dev` and `prod` environments, the pull-request
checks workflow with lint, validation, security scan, documentation, workflow linting and
PowerShell linting, the deploy workflow (OIDC plan, GitHub environment approval gate, apply
of the saved plan and read-only verify job), the destroy workflow (manual confirmation, OIDC
destroy plan, shared `deploy-<env>` concurrency group and GitHub environment approval gate
before applying the saved destroy plan), and `scripts/Test-Deployment.ps1`. The deploy and
destroy workflows were run in dev on 2026-12-20, and the verification script ran as the
`verify` job against dev on 2026-12-20, passing 18 of 18 checks.

**Not yet:**

- Prod has not been deployed.
- No scheduled drift detection.

**Future:** a private AKS cluster (with the self-hosted runner or VPN it requires) and a
custom least-privilege subnet role to replace Network Contributor for the AKS control plane
identity.
