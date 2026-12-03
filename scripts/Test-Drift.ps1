<#
.SYNOPSIS
    Kontrola driftu (GitOps): porovná skutočný stav v Azure so stavom v Gite.

.DESCRIPTION
    Skript spustí what-if nad Bicep šablónou. Ak Azure nesedí so šablónou
    (niekto zmenil zdroj ručne v portáli alebo ho zmazal), ide o drift.

    - Bez -Reconcile True: vypíše rozdiely a skončí s chybou (pipeline zlyhá).
    - S -Reconcile True: nasadí stav z Gitu (Deploy-Infra.ps1) a drift tým opraví.

    Vlastnosti, ktoré what-if hlási iba ako šum (propertyChangeType NoEffect),
    sa ignorujú. Ďalšie cesty môžete vynechať parametrom -IgnorePath.

.PARAMETER IgnorePath
    Cesty vlastností, ktoré sa nepovažujú za drift (operátor -like, napríklad 'tags.owner').
    Predvolene sa ignoruje 'properties.siteConfig.*' na webovej aplikácii. Azure tieto hodnoty
    pri čítaní webovej aplikácie nevracia, preto ich what-if hlási po každom nasadení.
    Skutočné nastavenia aplikácie sú v zdroji config 'web' a kontrolujú sa normálne.
    Overené v Azure 29 Nov 2026.

.PARAMETER Reconcile
    'True' = opraviť drift nasadením, 'False' = iba nahlásiť. Je to text, lebo ho
    pipeline odovzdáva ako ${{ parameters.reconcile }}.

.PARAMETER WhatIfFile
    Iba na test bez Azure: použije uložený JSON výstup what-if namiesto volania az.

.EXAMPLE
    ./scripts/Test-Drift.ps1 -WhatIfFile ./scripts/samples/whatif-drift.json
#>
[CmdletBinding()]
param(
    [string]$ParametersFile = 'infra/main.dev.bicepparam',
    [string]$Location = 'swedencentral',
    [string]$Reconcile = 'False',
    [string[]]$IgnorePath = @('properties.siteConfig.*'),
    [string]$WhatIfFile
)

$ErrorActionPreference = 'Stop'

# Vráti cesty vlastností, ktoré sa naozaj menia (bez NoEffect).
function Get-ChangedPath {
    param([object[]]$Delta, [string]$Prefix = '')
    foreach ($item in $Delta) {
        if ($null -eq $item) { continue }
        $path = if ($Prefix) { "$Prefix.$($item.path)" } else { $item.path }
        if ($item.children) {
            Get-ChangedPath -Delta $item.children -Prefix $path
        }
        elseif ($item.propertyChangeType -ne 'NoEffect') {
            $path
        }
    }
}

function Test-Ignored {
    param([string]$Path)
    foreach ($pattern in $IgnorePath) {
        if ($Path -like $pattern) { return $true }
    }
    return $false
}

# 1. Získať výsledok what-if.
if ($WhatIfFile) {
    Write-Host "Test bez Azure: čítam $WhatIfFile"
    $json = Get-Content -Path $WhatIfFile -Raw
}
else {
    Write-Host "Porovnávam Azure so šablónou $ParametersFile (región $Location)."
    $json = az deployment sub what-if `
        --location $Location `
        --parameters $ParametersFile `
        --exclude-change-types NoChange Ignore `
        --no-pretty-print `
        --only-show-errors
    if ($LASTEXITCODE -ne 0) {
        throw "what-if zlyhal (exit $LASTEXITCODE)."
    }
    $json = $json -join "`n"
}
$result = $json | ConvertFrom-Json

# 2. Vybrať skutočný drift.
$drift = @()
foreach ($change in @($result.changes)) {
    if ($null -eq $change) { continue }
    # Názov zdroja bez typu: 'moja-app' alebo 'moja-app/config/web'. Resource group nemá '/providers/'.
    $name = if ($change.resourceId -match '/providers/[^/]+/[^/]+/(.+)$') { $Matches[1] } else { ($change.resourceId -split '/')[-1] }
    switch ($change.changeType) {
        'Create' {
            $drift += [pscustomobject]@{ Resource = $name; Change = 'Chýba v Azure (vytvorí sa)'; Paths = '' }
        }
        'Delete' {
            $drift += [pscustomobject]@{ Resource = $name; Change = 'Navyše v Azure (zmaže sa)'; Paths = '' }
        }
        'Modify' {
            $paths = @(Get-ChangedPath -Delta $change.delta | Where-Object { -not (Test-Ignored $_) })
            if ($paths.Count -gt 0) {
                $drift += [pscustomobject]@{ Resource = $name; Change = 'Zmenené mimo Gitu'; Paths = ($paths -join ', ') }
            }
        }
        default {
            # Deploy a Unsupported: what-if nevie zmenu určiť presne. Iba upozorníme.
            Write-Host "##vso[task.logissue type=warning]$name`: what-if hlási $($change.changeType). Skontrolujte ručne."
        }
    }
}

# 3. Výsledok.
if ($drift.Count -eq 0) {
    Write-Host 'Bez driftu: Azure zodpovedá stavu v Gite.'
    exit 0
}

Write-Host "Našiel som drift v $($drift.Count) zdrojoch:"
$drift | Format-Table -AutoSize | Out-String | Write-Host

if ($env:TF_BUILD) {
    # Názov súboru podľa súboru parametrov. Viac behov v jednom jobe (napr. dev a prod) sa neprepíše.
    $summary = Join-Path $env:AGENT_TEMPDIRECTORY ('drift-' + [IO.Path]::GetFileNameWithoutExtension($ParametersFile) + '.md')
    $lines = @('## Drift: Azure nesedí so stavom v Gite', '', "Parametre: ``$ParametersFile``", '', '| Zdroj | Zmena | Vlastnosti |', '| --- | --- | --- |')
    $lines += $drift | ForEach-Object { "| $($_.Resource) | $($_.Change) | $($_.Paths) |" }
    $lines | Set-Content -Path $summary -Encoding utf8
    Write-Host "##vso[task.uploadsummary]$summary"
}

if ($Reconcile -eq 'True') {
    if ($WhatIfFile) {
        Write-Host 'Test bez Azure: reconcile preskakujem.'
        exit 0
    }
    Write-Host 'Reconcile: nasadzujem stav z Gitu.'
    & (Join-Path $PSScriptRoot 'Deploy-Infra.ps1') -ParametersFile $ParametersFile -Location $Location
    Write-Host '##vso[task.logissue type=warning]Drift bol opravený nasadením stavu z Gitu.'
    exit 0
}

Write-Host '##vso[task.logissue type=error]Drift: zmeny v Azure nie sú v Gite. Zmenu urobte cez pull request, alebo spustite pipeline s reconcile = true.'
exit 1
