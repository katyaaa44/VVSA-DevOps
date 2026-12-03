<#
.SYNOPSIS
    Ukáže, čo by nasadenie Bicep zmenilo v Azure (what-if). Nič nemení.

.DESCRIPTION
    Používa ho kontrolná pipeline pre pull request. Výsledok vypíše do logu
    a v pipeline ho pridá aj do súhrnu behu (záložka Extensions / Summary),
    aby ho recenzent videl bez otvárania logov.

.EXAMPLE
    ./scripts/Show-WhatIf.ps1 -ParametersFile infra/main.dev.bicepparam -Location swedencentral
#>
[CmdletBinding()]
param(
    [string]$ParametersFile = 'infra/main.dev.bicepparam',
    [string]$Location = 'swedencentral'
)

$output = az deployment sub what-if `
    --location $Location `
    --parameters $ParametersFile `
    --exclude-change-types NoChange Ignore `
    --only-show-errors
$exitCode = $LASTEXITCODE

# Odstráni farebné kódy terminálu, aby bol text čitateľný aj v súhrne.
$text = ($output -join "`n") -replace '\x1b\[[0-9;]*m', ''
Write-Host $text

if ($env:TF_BUILD) {
    $fence = '```'
    # Názov súboru podľa súboru parametrov. Viac behov v jednom jobe (napr. dev a prod) sa neprepíše.
    $summary = Join-Path $env:AGENT_TEMPDIRECTORY ('what-if-' + [IO.Path]::GetFileNameWithoutExtension($ParametersFile) + '.md')
    @(
        '## Náhľad zmeny infraštruktúry (what-if)'
        ''
        "Parametre: ``$ParametersFile``"
        ''
        "${fence}text"
        $text
        $fence
    ) | Set-Content -Path $summary -Encoding utf8
    Write-Host "##vso[task.uploadsummary]$summary"
}

if ($exitCode -ne 0) {
    Write-Host "##vso[task.logissue type=error]what-if zlyhal (exit $exitCode). Skontrolujte šablónu a práva service connection."
}
exit $exitCode
