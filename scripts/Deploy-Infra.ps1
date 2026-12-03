<#
.SYNOPSIS
    Nasadí infraštruktúru z Bicep (az deployment sub create) a zverejní výstupy ako premenné pipeline.

.DESCRIPTION
    Skript spúšťa úloha AzureCLI@2 (scriptType: pscore), ktorá je už prihlásená cez service connection.
    Po nasadení nastaví premenné pipeline webAppName, webAppUrl a resourceGroupName.
    Ďalšie kroky v tom istom jobe ich použijú ako $(webAppName) a podobne.

.EXAMPLE
    ./scripts/Deploy-Infra.ps1 -ParametersFile infra/main.dev.bicepparam -Location swedencentral
#>
[CmdletBinding()]
param(
    [string]$ParametersFile = 'infra/main.dev.bicepparam',
    [string]$Location = 'swedencentral'
)

$ErrorActionPreference = 'Stop'

# Jedinečný názov nasadenia. Rovnaký názov s iným regiónom by Azure odmietol.
$deploymentName = 'infra-' + (Get-Date -Format 'yyyyMMdd-HHmmss')

Write-Host "Nasadzujem $ParametersFile do subscription (región $Location, nasadenie $deploymentName)."
$json = az deployment sub create `
    --name $deploymentName `
    --location $Location `
    --parameters $ParametersFile `
    --only-show-errors `
    --output json
if ($LASTEXITCODE -ne 0) {
    throw "Nasadenie Bicep zlyhalo (exit $LASTEXITCODE)."
}

$outputs = ($json -join "`n" | ConvertFrom-Json).properties.outputs
foreach ($name in 'resourceGroupName', 'webAppName', 'webAppUrl') {
    $value = $outputs.$name.value
    Write-Host "$name = $value"
    Write-Host "##vso[task.setvariable variable=$name]$value"
}
