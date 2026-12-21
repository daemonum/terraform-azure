<#
.SYNOPSIS
Checks a deployed environment in Azure without changing anything.

.DESCRIPTION
Runs read-only Azure CLI show and list commands for one environment and checks
that the AKS cluster, Key Vault, private networking, diagnostics, alert and
action group match the Terraform configuration. Prints a Check, Result, Detail
table and exits 1 if any check fails. Details never include IDs or email
addresses so the output is safe in public logs.

.PARAMETER Environment
Target environment to verify: dev or prod.

.EXAMPLE
pwsh scripts/Test-Deployment.ps1 -Environment dev
#>
#Requires -Version 7

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('dev', 'prod')]
    [string]$Environment
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Environments = @{
    dev = [pscustomobject]@{
        ResourceGroup             = 'rg-daemonum-dev-wus'
        AksCluster                = 'aks-daemonum-dev-wus'
        KeyVault                  = 'kv-daemonum-dev-wus'
        PrivateEndpoint           = 'pe-daemonum-dev-wus'
        PrivateServiceConnection  = 'psc-daemonum-dev-wus'
        DnsZone                   = 'privatelink.vaultcore.azure.net'
        Workspace                 = 'law-daemonum-dev-wus'
        AksDiagnosticSetting      = 'diag-daemonum-dev-wus-aks'
        KeyVaultDiagnosticSetting = 'diag-daemonum-dev-wus-kv'
        Alert                     = 'alert-daemonum-dev-wus-aks-cpu'
        ActionGroup               = 'ag-daemonum-dev-wus'
        NodeCount                 = 1
        VmSize                    = 'Standard_D2as_v4'
        PurgeProtection           = $false
    }
    prod = [pscustomobject]@{
        ResourceGroup             = 'rg-daemonum-prod-wus2'
        AksCluster                = 'aks-daemonum-prod-wus2'
        KeyVault                  = 'kv-daemonum-prod-wus2'
        PrivateEndpoint           = 'pe-daemonum-prod-wus2'
        PrivateServiceConnection  = 'psc-daemonum-prod-wus2'
        DnsZone                   = 'privatelink.vaultcore.azure.net'
        Workspace                 = 'law-daemonum-prod-wus2'
        AksDiagnosticSetting      = 'diag-daemonum-prod-wus2-aks'
        KeyVaultDiagnosticSetting = 'diag-daemonum-prod-wus2-kv'
        Alert                     = 'alert-daemonum-prod-wus2-aks-cpu'
        ActionGroup               = 'ag-daemonum-prod-wus2'
        NodeCount                 = 3
        VmSize                    = 'Standard_D2as_v5'
        PurgeProtection           = $true
    }
}

$Config = $Environments[$Environment]
$Results = [System.Collections.Generic.List[object]]::new()

function Invoke-AzJson {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$AzArguments
    )

    $raw = @(& az @AzArguments -o json 2>$null) -join "`n"
    if ($LASTEXITCODE -ne 0) {
        throw 'az command failed'
    }
    if ([string]::IsNullOrWhiteSpace($raw)) {
        throw 'az command returned no data'
    }
    return ($raw | ConvertFrom-Json)
}

function Get-PropValue {
    param(
        [Parameter(Mandatory = $false)]
        [object]$Object,
        [Parameter(Mandatory = $true)]
        [string[]]$Path
    )

    $current = $Object
    foreach ($name in $Path) {
        if ($null -eq $current) {
            return $null
        }
        $property = $current.PSObject.Properties |
            Where-Object { $_.Name -ieq $name } |
            Select-Object -First 1
        if ($null -eq $property) {
            return $null
        }
        $current = $property.Value
    }
    return $current
}

function Get-VaultProperty {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Vault,
        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $value = Get-PropValue -Object $Vault -Path @('properties', $Name)
    if ($null -eq $value) {
        $value = Get-PropValue -Object $Vault -Path @($Name)
    }
    return $value
}

function Add-Result {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Check,
        [Parameter(Mandatory = $true)]
        [bool]$Passed,
        [Parameter(Mandatory = $true)]
        [string]$Detail
    )

    $result = if ($Passed) { 'PASS' } else { 'FAIL' }
    $Results.Add([pscustomobject]@{
            Check  = $Check
            Result = $result
            Detail = $Detail
        })
}

function Invoke-Check {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,
        [Parameter(Mandatory = $true)]
        [string]$FailureDetail,
        [Parameter(Mandatory = $true)]
        [scriptblock]$Body
    )

    try {
        $outcome = & $Body
        Add-Result -Check $Name -Passed ([bool]$outcome.Passed) -Detail ([string]$outcome.Detail)
    }
    catch {
        Add-Result -Check $Name -Passed $false -Detail $FailureDetail
    }
}

function Get-AksCluster {
    return Invoke-AzJson -AzArguments @(
        'aks', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.AksCluster
    )
}

function Get-KeyVault {
    return Invoke-AzJson -AzArguments @(
        'keyvault', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.KeyVault
    )
}

Invoke-Check -Name 'Resource group exists' -FailureDetail 'Resource group not found or az call failed' -Body {
    $resourceGroup = Invoke-AzJson -AzArguments @(
        'group', 'show',
        '--name', $Config.ResourceGroup
    )
    [pscustomobject]@{
        Passed = ($null -ne $resourceGroup)
        Detail = "Resource group $($Config.ResourceGroup) found"
    }
}

$Aks = $null
$Vault = $null
$Workspace = $null
try { $Aks = Get-AksCluster } catch { $Aks = $null }
try { $Vault = Get-KeyVault } catch { $Vault = $null }
try {
    $Workspace = Invoke-AzJson -AzArguments @(
        'monitor', 'log-analytics', 'workspace', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.Workspace
    )
}
catch { $Workspace = $null }

Invoke-Check -Name 'AKS provisioningState' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $state = Get-PropValue -Object $Aks -Path @('provisioningState')
    [pscustomobject]@{
        Passed = ($state -eq 'Succeeded')
        Detail = if ($state -eq 'Succeeded') { 'provisioningState Succeeded' } elseif ($state -is [string]) { "provisioningState $state" } else { 'provisioningState missing' }
    }
}

Invoke-Check -Name 'AKS powerState' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $powerState = Get-PropValue -Object $Aks -Path @('powerState', 'code')
    if ($null -eq $powerState) {
        $powerState = Get-PropValue -Object $Aks -Path @('powerState')
    }
    $isRunning = ($powerState -is [string]) -and ($powerState -eq 'Running')
    [pscustomobject]@{
        Passed = $isRunning
        Detail = if ($isRunning) { 'powerState Running' } else { 'powerState is not Running' }
    }
}

Invoke-Check -Name 'AKS node count' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $pool = @(Get-PropValue -Object $Aks -Path @('agentPoolProfiles')) |
        Where-Object { (Get-PropValue -Object $_ -Path @('name')) -ieq 'system' } |
        Select-Object -First 1
    $actual = Get-PropValue -Object $pool -Path @('count')
    $isMatch = ($null -ne $actual) -and ($actual -eq $Config.NodeCount)
    [pscustomobject]@{
        Passed = $isMatch
        Detail = if ($isMatch) { "node count $($Config.NodeCount)" } else { "node count does not match expected $($Config.NodeCount)" }
    }
}

Invoke-Check -Name 'AKS VM size' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $pool = @(Get-PropValue -Object $Aks -Path @('agentPoolProfiles')) |
        Where-Object { (Get-PropValue -Object $_ -Path @('name')) -ieq 'system' } |
        Select-Object -First 1
    $actual = Get-PropValue -Object $pool -Path @('vmSize')
    $isMatch = ($null -ne $actual) -and ($actual -ieq $Config.VmSize)
    [pscustomobject]@{
        Passed = $isMatch
        Detail = if ($isMatch) { "VM size $($Config.VmSize)" } else { "VM size does not match expected $($Config.VmSize)" }
    }
}

Invoke-Check -Name 'AKS Entra ID with Azure RBAC' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $managed = Get-PropValue -Object $Aks -Path @('aadProfile', 'managed')
    $rbac = Get-PropValue -Object $Aks -Path @('aadProfile', 'enableAzureRBAC')
    $passed = ($managed -eq $true) -and ($rbac -eq $true)
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'Entra ID managed with Azure RBAC enabled' } else { 'Entra ID managed with Azure RBAC not confirmed' }
    }
}

Invoke-Check -Name 'AKS local accounts disabled' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $passed = (Get-PropValue -Object $Aks -Path @('disableLocalAccounts')) -eq $true
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'Local accounts disabled' } else { 'Local accounts not disabled' }
    }
}

Invoke-Check -Name 'AKS OIDC issuer enabled' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $passed = (Get-PropValue -Object $Aks -Path @('oidcIssuerProfile', 'enabled')) -eq $true
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'OIDC issuer enabled' } else { 'OIDC issuer not enabled' }
    }
}

Invoke-Check -Name 'AKS workload identity enabled' -FailureDetail 'AKS cluster not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    $passed = (Get-PropValue -Object $Aks -Path @('securityProfile', 'workloadIdentity', 'enabled')) -eq $true
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'Workload identity enabled' } else { 'Workload identity not enabled' }
    }
}

Invoke-Check -Name 'Key Vault RBAC authorization' -FailureDetail 'Key Vault not found or az call failed' -Body {
    if ($null -eq $Vault) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Key Vault could not be fetched' }
    }
    $passed = (Get-VaultProperty -Vault $Vault -Name 'enableRbacAuthorization') -eq $true
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'RBAC authorization enabled' } else { 'RBAC authorization not enabled' }
    }
}

Invoke-Check -Name 'Key Vault public network access' -FailureDetail 'Key Vault not found or az call failed' -Body {
    if ($null -eq $Vault) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Key Vault could not be fetched' }
    }
    $value = Get-VaultProperty -Vault $Vault -Name 'publicNetworkAccess'
    $passed = ($value -is [string]) -and ($value -ieq 'Disabled')
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'Public network access Disabled' } else { 'Public network access is not Disabled' }
    }
}

Invoke-Check -Name 'Key Vault purge protection' -FailureDetail 'Key Vault not found or az call failed' -Body {
    if ($null -eq $Vault) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Key Vault could not be fetched' }
    }
    $value = Get-VaultProperty -Vault $Vault -Name 'enablePurgeProtection'
    $expected = if ($Config.PurgeProtection) { 'enabled' } else { 'disabled' }
    # Azure reports null when purge protection was never enabled.
    if (($null -ne $value) -and ($value -isnot [bool])) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Purge protection value is not a boolean' }
    }
    $passed = ([bool]$value) -eq $Config.PurgeProtection
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { "Purge protection $expected" } else { "Purge protection does not match expected ($expected)" }
    }
}

Invoke-Check -Name 'Private endpoint connection' -FailureDetail 'Private endpoint not found or az call failed' -Body {
    $endpoint = Invoke-AzJson -AzArguments @(
        'network', 'private-endpoint', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.PrivateEndpoint
    )
    $connections = @()
    foreach ($path in @('privateLinkServiceConnections', 'manualPrivateLinkServiceConnections')) {
        $items = Get-PropValue -Object $endpoint -Path @($path)
        if ($null -ne $items) {
            $connections += @($items)
        }
    }
    $connection = $connections |
        Where-Object { (Get-PropValue -Object $_ -Path @('name')) -ieq $Config.PrivateServiceConnection } |
        Select-Object -First 1
    if ($null -eq $connection) {
        [pscustomobject]@{
            Passed = $false
            Detail = 'Private endpoint connection not found'
        }
    }
    else {
        $status = Get-PropValue -Object $connection -Path @('privateLinkServiceConnectionState', 'status')
        $approved = ($status -is [string]) -and ($status -ieq 'Approved')
        [pscustomobject]@{
            Passed = $approved
            Detail = if ($approved) { 'Private endpoint connection Approved' } else { 'Private endpoint connection is not Approved' }
        }
    }
}

Invoke-Check -Name 'Private DNS A record' -FailureDetail 'Private DNS zone not found or az call failed' -Body {
    $records = Invoke-AzJson -AzArguments @(
        'network', 'private-dns', 'record-set', 'a', 'list',
        '--resource-group', $Config.ResourceGroup,
        '--zone-name', $Config.DnsZone
    )
    $record = @($records) |
        Where-Object {
            $name = Get-PropValue -Object $_ -Path @('name')
            ($name -is [string]) -and ($name.TrimEnd('.') -ieq $Config.KeyVault)
        } |
        Select-Object -First 1
    $addresses = Get-PropValue -Object $record -Path @('aRecords')
    $passed = ($null -ne $addresses) -and (@($addresses).Count -gt 0)
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'A record found for the vault' } else { 'No A record found for the vault' }
    }
}

Invoke-Check -Name 'AKS diagnostic setting' -FailureDetail 'AKS diagnostic setting not found or az call failed' -Body {
    if ($null -eq $Aks) {
        return [pscustomobject]@{ Passed = $false; Detail = 'AKS cluster could not be fetched' }
    }
    if ($null -eq $Workspace) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Log Analytics workspace could not be fetched' }
    }
    $aksId = Get-PropValue -Object $Aks -Path @('id')
    $workspaceId = Get-PropValue -Object $Workspace -Path @('id')
    if ([string]::IsNullOrEmpty($aksId) -or [string]::IsNullOrEmpty($workspaceId)) {
        [pscustomobject]@{
            Passed = $false
            Detail = 'Diagnostic setting could not be checked'
        }
    }
    else {
        $setting = Invoke-AzJson -AzArguments @(
            'monitor', 'diagnostic-settings', 'show',
            '--resource', $aksId,
            '--name', $Config.AksDiagnosticSetting
        )
        $target = Get-PropValue -Object $setting -Path @('workspaceId')
        $passed = ($target -is [string]) -and ($target -ieq $workspaceId)
        [pscustomobject]@{
            Passed = $passed
            Detail = if ($passed) { 'AKS diagnostics point to the workspace' } else { 'AKS diagnostics do not point to the workspace' }
        }
    }
}

Invoke-Check -Name 'Key Vault diagnostic setting' -FailureDetail 'Key Vault diagnostic setting not found or az call failed' -Body {
    if ($null -eq $Vault) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Key Vault could not be fetched' }
    }
    if ($null -eq $Workspace) {
        return [pscustomobject]@{ Passed = $false; Detail = 'Log Analytics workspace could not be fetched' }
    }
    $vaultId = Get-PropValue -Object $Vault -Path @('id')
    $workspaceId = Get-PropValue -Object $Workspace -Path @('id')
    if ([string]::IsNullOrEmpty($vaultId) -or [string]::IsNullOrEmpty($workspaceId)) {
        [pscustomobject]@{
            Passed = $false
            Detail = 'Diagnostic setting could not be checked'
        }
    }
    else {
        $setting = Invoke-AzJson -AzArguments @(
            'monitor', 'diagnostic-settings', 'show',
            '--resource', $vaultId,
            '--name', $Config.KeyVaultDiagnosticSetting
        )
        $target = Get-PropValue -Object $setting -Path @('workspaceId')
        $passed = ($target -is [string]) -and ($target -ieq $workspaceId)
        [pscustomobject]@{
            Passed = $passed
            Detail = if ($passed) { 'Key Vault diagnostics point to the workspace' } else { 'Key Vault diagnostics do not point to the workspace' }
        }
    }
}

Invoke-Check -Name 'CPU metric alert' -FailureDetail 'Metric alert not found or az call failed' -Body {
    $alert = Invoke-AzJson -AzArguments @(
        'monitor', 'metrics', 'alert', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.Alert
    )
    $enabled = (Get-PropValue -Object $alert -Path @('enabled')) -eq $true
    [pscustomobject]@{
        Passed = $enabled
        Detail = if ($enabled) { 'Metric alert exists and is enabled' } else { 'Metric alert exists but is not enabled' }
    }
}

Invoke-Check -Name 'Action group exists' -FailureDetail 'Action group not found or az call failed' -Body {
    $actionGroup = Invoke-AzJson -AzArguments @(
        'monitor', 'action-group', 'show',
        '--resource-group', $Config.ResourceGroup,
        '--name', $Config.ActionGroup
    )
    $passed = $null -ne $actionGroup
    [pscustomobject]@{
        Passed = $passed
        Detail = if ($passed) { 'Action group found' } else { 'Action group not found' }
    }
}

$Results | Format-Table -Property Check, Result, Detail -AutoSize -Wrap | Out-String -Width 4096 | Write-Output

if (@($Results | Where-Object { $_.Result -eq 'FAIL' }).Count -gt 0) {
    exit 1
}
exit 0
