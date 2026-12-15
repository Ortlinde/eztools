# Synced areas (rules, postmortem categories): 3-way pull and push. Dot-sourced by sync-rules.ps1.
function Get-SyncAreas {
    $rules = @{ Prefix = ''; Sub = 'rules'; Flat = $false; Src = (Join-Path $SyncDir '.cursor\rules'); Dst = (Join-Path $ProjectDir '.cursor\rules') }
    $cats = @{ Prefix = 'postmortem/categories/'; Sub = 'postmortem\categories'; Flat = $true }
    $cats.Src = Join-Path $SyncDir '.cursor\postmortem\categories'
    $cats.Dst = Join-Path $ProjectDir '.cursor\postmortem\categories'
    return @($rules, $cats)
}

function Get-AreaFiles([hashtable]$Area) {
    if (-not (Test-Path -LiteralPath $Area.Src)) { return @() }
    if ($Area.Flat) { return @(Get-ChildItem -LiteralPath $Area.Src -File -Filter *.md | ForEach-Object { $_.Name }) }
    return @(Get-RuleFiles $Area.Src | Where-Object { -not $_.StartsWith('postmortem/categories/', 'OrdinalIgnoreCase') })
}

function Update-AreaFile([hashtable]$Area, [string]$Rel, [hashtable]$State) {
    $key = $Area.Prefix + $Rel
    $src = Get-RulePath $Area.Src $Rel
    $dst = Get-RulePath $Area.Dst $Rel
    $rh = Get-FileSha $src
    $edited = $false
    if (Test-Path -LiteralPath $dst) {
        $lh = Get-FileSha $dst
        if ($lh -eq $rh) { $State[$key] = $rh; return $false }
        $edited = (-not $State.ContainsKey($key)) -or ($State[$key] -ne $lh)
        if ($edited) { Copy-RuleFile $dst (Get-RulePath (Join-Path $ProjectDir ".cursor\.rules-backup\$Stamp") $key) }
    }
    Copy-RuleFile $src $dst
    $State[$key] = $rh
    return $edited
}

function Sync-RulesDown {
    $state = Read-RuleState
    $edited = @()
    foreach ($area in Get-SyncAreas) {
        foreach ($rel in Get-AreaFiles $area) { if (Update-AreaFile $area $rel $state) { $edited += ($area.Prefix + $rel) } }
    }
    Remove-UpstreamGone $state
    Save-RuleState $state
    if ($edited) {
        Write-Warning ('WARNING: local edits were backed up to .cursor\.rules-backup\' + $Stamp + ' and replaced by the repo version: ' + ($edited -join ', ') + '. Next time run /push-rules before /pull-rules.')
    }
}

function Push-AreaFile([hashtable]$Area, [string]$Rel, [hashtable]$State) {
    $key = $Area.Prefix + $Rel
    $loc = Get-RulePath $Area.Dst $Rel
    if (-not (Test-Path -LiteralPath $loc)) { return }
    $src = Get-RulePath $Area.Src $Rel
    $lh = Get-FileSha $loc; $rh = Get-FileSha $src
    if ($lh -eq $rh) { $script:Pushed[$key] = $lh; return }
    if ($State.ContainsKey($key) -and ($State[$key] -eq $lh)) { return }
    if ((-not $State.ContainsKey($key)) -or ($State[$key] -ne $rh)) {
        Write-Warning "CONFLICT: $key changed in repo since last pull (or no baseline). Skipped."
        $script:Conflicts += $key
        return
    }
    Copy-RuleFile $loc $src
    $script:Pushed[$key] = $lh
}

function Push-RuleFiles([hashtable]$State) {
    $script:Pushed = @{}
    foreach ($area in Get-SyncAreas) {
        foreach ($rel in Get-AreaFiles $area) { Push-AreaFile $area $rel $State }
    }
    return $script:Pushed
}

function Write-ConflictSummary {
    if (-not $script:Conflicts) { return }
    Write-Host ('CONFLICT summary (' + $script:Conflicts.Count + ' file(s) skipped, not pushed): ' + ($script:Conflicts -join ', '))
    Write-Host 'Resolve: run /pull-rules (your version is backed up to .cursor\.rules-backup), merge from the backup, then run /push-rules again.'
    $script:ExitCode = 3
}
