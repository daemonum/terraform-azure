# terraform-azure

A reusable Terraform baseline for an Azure Kubernetes Service platform, written with a
regulated healthcare environment in mind. Four small modules (network, Key Vault,
monitoring, AKS) are composed into
two environment root modules, `dev` and `prod`, with Microsoft Entra ID authentication,
network isolation, least-privilege role assignments, monitoring and pull-request
quality gates. The configuration is ready to review and validate; nothing has been
deployed to an Azure subscription.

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
| PR checks | Pull requests run Terraform fmt, validate both environments, TFLint with the repo ruleset, Checkov, terraform-docs drift checks and actionlint using tools pinned in `mise.toml`. |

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

## Repository layout

```
.
├── .github/workflows/pr.yml      # pull request checks
├── .checkov.yaml                 # Checkov frameworks and justified skips
├── .terraform-docs.yml           # terraform-docs formatter and injection config
├── .tflint.hcl                   # Terraform and AzureRM lint rules
├── mise.toml                     # pinned local/CI tool versions
├── environments/
│   ├── dev/                      # dev root: main, locals, variables, outputs, providers, versions
│   └── prod/                     # prod root with the same file set and backend key
└── modules/
    ├── aks/                      # AKS cluster, Entra ID RBAC, overlay networking, monitoring hook
    ├── keyvault/                 # Key Vault, optional private endpoint and role assignments
    ├── monitoring/               # Log Analytics, action group, diagnostic settings, metric alerts
    └── network/                  # VNet, subnets, NSGs and rules
```

Each `environments/*` directory also contains a `terraform.tfvars.example` with
placeholder values and a provider lock file.

## Environments

| Setting | dev | prod |
| ------- | --- | ---- |
| Region | `westus` | `westus2` |
| Resource group | `rg-daemonum-dev-wus` | `rg-daemonum-prod-wus2` |
| VNet address space | `10.20.0.0/16` (`10.20.1.0/24` nodes, `10.20.2.0/24` endpoints) | `10.21.0.0/16` (`10.21.1.0/24` nodes, `10.21.2.0/24` endpoints) |
| AKS system node pool | 1 node, no availability zones | 3 nodes, zones `1`, `2`, `3` |
| VM size and OS disk | `Standard_D2as_v5`, 30 GiB, max 110 pods | `Standard_D2as_v5`, 30 GiB, max 110 pods |
| Key Vault purge protection | Off | On |
| Log Analytics retention / daily cap | 30 days / 1 GB | 30 days / 10 GB |
| Remote state key | `dev.terraform.tfstate` | `prod.terraform.tfstate` |

Other defaults are shared: AKS Free SKU tier, Kubernetes automatic patch upgrades,
NodeImage OS upgrades, Azure Policy enabled, secret rotation enabled, and a private
Key Vault endpoint in every environment.

## Security design

- **No stored credentials.** Providers authenticate with `ARM_*` environment
  variables (CI adds `ARM_USE_OIDC`), state uses Entra ID auth
  (`use_azuread_auth = true`, `storage_use_azuread = true`), and `.gitignore` excludes
  all `*.tfvars` except placeholder example files. No secrets are committed.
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

  The deployment identity holds the built-in `Contributor` role on the subscription plus
  the built-in `Role Based Access Control Administrator` role with an Azure ABAC
  condition that lets it assign or remove only these three roles, so it never holds
  `Owner` or `User Access Administrator`. This identity, its GitHub federated
  credentials and the state storage are currently set up manually; bootstrap as code is
  on the roadmap.
- **Private Key Vault.** Public network access is disabled with a deny-by-default
  firewall, and the vault is reachable only through a private endpoint in the
  `private_endpoints` subnet and a linked `privatelink.vaultcore.azure.net` private DNS
  zone. That subnet's NSG allows TCP 443 only from the `aks_nodes` subnet and denies
  other virtual network inbound traffic. Dev turns purge protection off so the vault can
  be destroyed and recreated; prod leaves it on.
- **Justified Checkov skips.** Repo-wide skips live in `.checkov.yaml` with a reason
  each: `CKV_AZURE_170` (Free SKU tier to keep cost down; `sku_tier` allows Standard),
  `CKV_AZURE_115` (GitHub-hosted runners cannot reach a private API server; Entra ID-only
  login, disabled local accounts and an optional API allow list compensate),
  `CKV_AZURE_117` (platform-managed disk encryption; customer-managed keys are a roadmap
  item), `CKV_AZURE_232` (single node pool; a user pool adds nodes),
  `CKV_AZURE_226` (default VM size has insufficient local storage for an ephemeral OS
  disk) and `CKV_AZURE_227` (needs a subscription-level feature registration outside
  this repo). Two inline skips cover `CKV_AZURE_168` (Checkov cannot resolve `max_pods`
  from a module input object and assumes 30) and `CKV2_AZURE_31` (false positive for
  `for_each` subnets where every subnet with an NSG is associated, but Checkov links
  only the first). TFLint's `prevent_destroy` rule is disabled so test environments stay
  destroyable.

## CI

`.github/workflows/pr.yml` runs on every pull request with read-only contents and
cancels superseded runs in the same workflow/ref. It checks out the PR without
persisting credentials and installs the tool versions pinned in `mise.toml`, then runs:

1. `terraform fmt -check -recursive`
2. `terraform-docs --output-check` on every `modules/*/` directory
3. `terraform init -backend=false` and `terraform validate` on each `environments/*`
   root (and `bootstrap` if that directory exists)
4. `tflint --init` and `tflint --recursive` with the absolute path to `.tflint.hcl`
   (Terraform recommended rules, AzureRM rules and naming/documentation checks)
5. `checkov -d . --config-file .checkov.yaml` for Terraform and GitHub Actions
6. `actionlint` on the workflows

Checkout, mise and tool setup actions are pinned to commit SHAs.

## Design decisions

- **West US 2 for prod over West US**, because West US has no availability zones; dev
  stays in West US without zones and prod spreads three nodes across zones 1, 2 and 3.
- **Public AKS API with Entra ID sign-in over authorized IP ranges**, because
  GitHub-hosted runner IPs change, and **over a private cluster**, because a private
  cluster needs a self-hosted runner or VPN to reach the API server. Both environments
  currently pass an empty authorized IP range list; the module supports an allow list
  when needed.
- **A user-assigned control-plane identity over a system-assigned one**, so the
  identity exists before the cluster and the `aks_nodes` subnet role assignment can be
  created first; the cluster module depends on that assignment.
- **Azure CNI overlay with Cilium over a flat Azure CNI pod subnet**, because pods take
  IPs from the pod CIDR (`192.168.0.0/16`) instead of the node subnet, keeping the node
  subnet small while Cilium provides the data plane and network policy engine.
- **Key Vault RBAC mode over access policies**, because it uses standard Azure role
  assignments for data-plane access and fits the Entra ID identity model used across
  the rest of the environment.
- **A single system node pool on the Free SKU tier** (for now), to keep the test
  footprint and cost small; Standard tier and a separate user pool are noted as roadmap
  items in the Checkov skip reasons.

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
```

## Cost note

This configuration creates billable resources if applied: AKS worker nodes and their OS
disks, Log Analytics ingestion and retention (capped per day per environment), and the
Key Vault private endpoint (plus private DNS and outbound data charges). The Free AKS
SKU tier avoids the cluster uptime SLA charge but not node or log costs. Plan a short
test deployment and then run `terraform destroy`; in dev, purge protection is off so the
vault can be deleted and recreated, while prod's purge protection keeps a soft-deleted
vault recoverable for the retention period.

## Status and roadmap

**Built:** the four Terraform modules, the `dev` and `prod` environments, and the
pull-request checks workflow with lint, validation, security scan, documentation and
workflow linting.

**Not yet:**

- No deployment workflow (OIDC login to Azure with an approval gate).
- No scheduled drift detection.
- No PowerShell post-deploy verification script (`mise.toml` pins PowerShell for it, but
  no script exists yet).
- No bootstrap configuration as code yet (remote state storage, deploy identity with its
  GitHub federated credentials and its conditioned role assignments); they are currently
  set up manually.
- Nothing has been deployed to Azure yet.

**Future:** a private AKS cluster (with the self-hosted runner or VPN it requires) and a
custom least-privilege subnet role to replace Network Contributor for the AKS control
plane identity.
