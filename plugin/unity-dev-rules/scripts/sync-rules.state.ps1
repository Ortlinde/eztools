# Hash-based 3-way state for .cursor/rules (dot-sourced by sync-rules.ps1).
function Get-FileSha([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($Path)))).Replace('-', '').ToLower() }
    finally { $sha.Dispose() }
}

function Get-StatePath { return (Join-Path $ProjectDir '.cursor\.rules-sync.json') }

function Read-RuleState {
    $h = @{}
    $f = Get-StatePath
    if (-not (Test-Path -LiteralPath $f)) { return $h }
    try {
        $o = [IO.File]::ReadAllText($f, $Utf8) | ConvertFrom-Json
        if ($o) { $o.PSObject.Properties | ForEach-Object { $h[$_.Name] = [string]$_.Value } }
    } catch { Write-Warning "state file unreadable, ignoring: $f" }
    return $h
}

function Save-RuleState([hashtable]$State) {
    $sorted = [ordered]@{}
    foreach ($k in ($State.Keys | Sort-Object)) { $sorted[$k] = $State[$k] }
    $json = $sorted | ConvertTo-Json
    $f = Get-StatePath
    if ((Test-Path -LiteralPath $f) -and ((Get-Norm ([IO.File]::ReadAllText($f, $Utf8))) -eq (Get-Norm $json))) { return }
    Write-Text $f $json
}

function Get-RuleFiles([string]$Root) {
    if (-not (Test-Path -LiteralPath $Root)) { return @() }
    $base = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')
    return @(Get-ChildItem -LiteralPath $base -Recurse -File | ForEach-Object { $_.FullName.Substring($base.Length + 1).Replace('\', '/') })
}

function Get-RulePath([string]$Root, [string]$Rel) { return (Join-Path $Root $Rel.Replace('/', '\')) }

function Copy-RuleFile([string]$Src, [string]$Dst) {
    if ($Preview) { Write-Host "[preview] copy $Src -> $Dst"; return }
    New-Item -ItemType Directory -Force (Split-Path $Dst) | Out-Null
    Copy-Item -LiteralPath $Src -Destination $Dst -Force
}

function Update-RuleFile([string]$Rel, [hashtable]$State) {
    $src = Get-RulePath (Join-Path $SyncDir '.cursor\rules') $Rel
    $dst = Get-RulePath (Join-Path $ProjectDir '.cursor\rules') $Rel
    $rh = Get-FileSha $src
    $edited = $false
    if (Test-Path -LiteralPath $dst) {
        $lh = Get-FileSha $dst
        if ($lh -eq $rh) { $State[$Rel] = $rh; return $false }
        $edited = (-not $State.ContainsKey($Rel)) -or ($State[$Rel] -ne $lh)
        if ($edited) { Copy-RuleFile $dst (Get-RulePath (Join-Path $ProjectDir ".cursor\.rules-backup\$Stamp") $Rel) }
    }
    Copy-RuleFile $src $dst
    $State[$Rel] = $rh
    return $edited
}

function Sync-RulesDown {
    $state = Read-RuleState
    $edited = @()
    foreach ($rel in Get-RuleFiles (Join-Path $SyncDir '.cursor\rules')) { if (Update-RuleFile $rel $state) { $edited += $rel } }
    Save-RuleState $state
    if ($edited) {
        Write-Warning ('WARNING: local edits were backed up to .cursor\.rules-backup\' + $Stamp + ' and replaced by the repo version: ' + ($edited -join ', ') + '. Next time run /push-rules before /pull-rules.')
    }
}

function Push-RuleFiles([hashtable]$State) {
    $pushed = @{}
    $root = Join-Path $SyncDir '.cursor\rules'
    foreach ($rel in Get-RuleFiles $root) {
        $loc = Get-RulePath (Join-Path $ProjectDir '.cursor\rules') $Rel
        if (-not (Test-Path -LiteralPath $loc)) { continue }
        $src = Get-RulePath $root $rel
        $lh = Get-FileSha $loc; $rh = Get-FileSha $src
        if ($lh -eq $rh) { $pushed[$rel] = $lh; continue }
        if ($State.ContainsKey($rel) -and ($State[$rel] -eq $lh)) { continue }
        if ((-not $State.ContainsKey($rel)) -or ($State[$rel] -ne $rh)) {
            Write-Warning "CONFLICT: $rel changed in repo since last pull (or no baseline). Skipped. Run /pull-rules, merge the backup, then /push-rules."
            continue
        }
        Copy-RuleFile $loc $src
        $pushed[$rel] = $lh
    }
    return $pushed
}
