#Requires -Modules Microsoft.Graph.Authentication
<#
.SYNOPSIS
    Read-only inventory of Windows 365 Cloud PCs and provisioning policies.

.DESCRIPTION
    Builds a baseline of the existing Windows 365 estate before user-initiated
    provisioning is enabled: how many Cloud PCs exist, under which provisioning
    policies, with which service plans and in which states.

    The script only sends GET requests to the Microsoft Graph endpoints documented
    under /deviceManagement/virtualEndpoint (provisioningPolicies and cloudPCs).
    It never writes to the tenant, so it has no -Apply parameter.

    Minimum Microsoft Graph permission: CloudPC.Read.All (delegated or application).
    The Global Reader role alone may not be enough for every Intune read through
    Graph and can return a 401 error.

    Results are emitted as PowerShell objects. Counters and notices are written to
    the information stream (use -InformationAction Continue to display them).
    Property names such as provisioningPolicyName or servicePlanName depend on what
    the API returns at run time; the script reports any missing property.

.PARAMETER GraphVersion
    Microsoft Graph profile to query: 'beta' (default) or 'v1.0'.

.PARAMETER Report
    Type of objects to emit:
    - CloudPc     : one row per Cloud PC (default).
    - Status      : number of Cloud PCs per status.
    - PolicyUsage : number of Cloud PCs per provisioning policy name.
    - Policy      : provisioning policies as returned by the API.

.PARAMETER CsvPath
    Optional path of a local CSV file that receives the selected report.
    The file is written only on the local machine, never in the tenant.
    Honors -WhatIf and -Confirm.

.PARAMETER UseExistingConnection
    Reuses the Microsoft Graph session already opened with Connect-MgGraph
    (for example an application session) instead of calling
    Connect-MgGraph -Scopes 'CloudPC.Read.All'.

.EXAMPLE
    .\Get-CloudPcProvisioningInventory.ps1

    Connects with the CloudPC.Read.All scope and lists every Cloud PC.

.EXAMPLE
    .\Get-CloudPcProvisioningInventory.ps1 -Report Status -InformationAction Continue

    Shows the number of Cloud PCs per status, with policy and Cloud PC counters.

.EXAMPLE
    .\Get-CloudPcProvisioningInventory.ps1 -GraphVersion v1.0 -Report PolicyUsage

    Queries the v1.0 profile and counts Cloud PCs per provisioning policy name.

.EXAMPLE
    .\Get-CloudPcProvisioningInventory.ps1 -CsvPath .\cloudpc-baseline.csv -WhatIf

    Shows which local file would be written without creating it.

.EXAMPLE
    .\Get-CloudPcProvisioningInventory.ps1 -UseExistingConnection -Report Policy

    Reuses the current Microsoft Graph session and returns the provisioning policies.

.OUTPUTS
    System.Management.Automation.PSCustomObject

.NOTES
    Version 1.0.0. Read-only. Validate the module version and the returned
    properties in your own environment before drawing conclusions.
#>
[CmdletBinding(SupportsShouldProcess)]
[OutputType([pscustomobject])]
param(
    [ValidateSet('v1.0', 'beta')]
    [string]$GraphVersion = 'beta',

    [ValidateSet('CloudPc', 'Status', 'PolicyUsage', 'Policy')]
    [string]$Report = 'CloudPc',

    [string]$CsvPath,

    [switch]$UseExistingConnection
)

function Get-GraphCollection {
    <#
    .SYNOPSIS
        Reads every page of a Microsoft Graph collection with GET requests.
    .PARAMETER Uri
        Absolute URI of the collection.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory)]
        [string]$Uri
    )

    $items = [System.Collections.Generic.List[object]]::new()
    $next = $Uri
    while ($next) {
        Write-Verbose "GET $next"
        $page = Invoke-MgGraphRequest -Method GET -Uri $next -OutputType PSObject
        foreach ($entry in $page.value) {
            $items.Add($entry)
        }
        $next = $page.'@odata.nextLink'
    }
    return $items.ToArray()
}

if (-not $UseExistingConnection) {
    Connect-MgGraph -Scopes 'CloudPC.Read.All' -NoWelcome
}

$context = Get-MgContext
if (-not $context) {
    throw 'No active Microsoft Graph session. Run Connect-MgGraph first or omit -UseExistingConnection.'
}
Write-Verbose ("Tenant {0}, account {1}, Graph version {2}." -f $context.TenantId, $context.Account, $GraphVersion)

$base = "https://graph.microsoft.com/$GraphVersion/deviceManagement/virtualEndpoint"
$policies = @(Get-GraphCollection -Uri "$base/provisioningPolicies")
$cloudPcs = @(Get-GraphCollection -Uri "$base/cloudPCs")

Write-Information "Provisioning policies: $($policies.Count)"
Write-Information "Cloud PCs: $($cloudPcs.Count)"

$expectedProperties = @(
    'displayName'
    'userPrincipalName'
    'status'
    'provisioningPolicyName'
    'servicePlanName'
    'lastModifiedDateTime'
)

if ($cloudPcs.Count -gt 0) {
    $returnedProperties = @($cloudPcs[0].PSObject.Properties.Name)
    foreach ($propertyName in $expectedProperties) {
        if ($returnedProperties -notcontains $propertyName) {
            Write-Information "Property '$propertyName' was not returned by the $GraphVersion endpoint. The matching column will be empty."
        }
    }
}

$rows = @(
    switch ($Report) {
        'CloudPc' {
            $cloudPcs |
                Select-Object -Property $expectedProperties |
                Sort-Object -Property status, provisioningPolicyName
        }
        'Status' {
            $cloudPcs |
                Group-Object -Property status |
                Sort-Object -Property Count -Descending |
                Select-Object -Property @{ Name = 'Status'; Expression = { $_.Name } }, Count
        }
        'PolicyUsage' {
            $cloudPcs |
                Group-Object -Property provisioningPolicyName |
                Sort-Object -Property Count -Descending |
                Select-Object -Property @{ Name = 'ProvisioningPolicyName'; Expression = { $_.Name } }, Count
        }
        'Policy' {
            $policies
        }
    }
)

if ($CsvPath) {
    if ($PSCmdlet.ShouldProcess($CsvPath, "Export $Report report to a local CSV file")) {
        $rows | Export-Csv -Path $CsvPath -NoTypeInformation -Encoding UTF8
        Write-Information "Local report exported to $CsvPath."
    }
}

Write-Output $rows
