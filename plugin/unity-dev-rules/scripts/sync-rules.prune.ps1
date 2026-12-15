# Pruning of files removed upstream: project state entries and managed machine files. Dot-sourced by sync-rules.ps1.
function Resolve-AreaKey([string]$Key) {
    $areas = Get-SyncAreas
    $hit = $areas | Where-Object { $_.Prefix -and $Key.StartsWith($_.Prefix) } | Select-Object -First 1
    if (-not $hit) { $hit = $areas | Where-Object { -not $_.Prefix } | Select-Object -First 1 }
    return @{ Area = $hit; Rel = $Key.Substring($hit.Prefix.Length) }
}

function Remove-GoneFile([string]$Key, [hashtable]$State) {
    $r = Resolve-AreaKey $Key
    if (-not (Test-Path -LiteralPath $r.Area.Src)) { return }
    if (@(Get-AreaFiles $r.Area).Count -eq 0) { Write-Warning "no $($r.Area.Sub) sources in repo; prune skipped"; return }
    if (Test-Path -LiteralPath (Get-RulePath $r.Area.Src $r.Rel)) { return }
    $loc = Get-RulePath $r.Area.Dst $r.Rel
    if (-not (Test-Path -LiteralPath $loc)) { $State.Remove($Key); return }
    if ((Get-FileSha $loc) -ne $State[$Key]) {
        Write-Warning "removed upstream but edited locally, kept: $Key (delete it yourself or push it back)"
        return
    }
    Move-Safe $loc (Join-Path $ProjectDir ".cursor\.legacy-backup\$Stamp") (Join-Path $r.Area.Sub $r.Rel.Replace('/', '\'))
    $State.Remove($Key)
}

function Remove-UpstreamGone([hashtable]$State) {
    foreach ($k in @($State.Keys | Sort-Object)) { Remove-GoneFile $k $State }
}

function Remove-OrphanManaged([string]$Kind, [string]$BackupRoot) {
    $isRules = ($Kind -eq 'rules')
    $src = Join-Path $SyncDir $(if ($isRules) { '.cursor\rules' } else { 'global\agents' })
    $ext = $(if ($isRules) { '.mdc' } else { '.md' })
    $live = Join-Path $ClaudeHome $Kind
    if ((-not (Test-Path -LiteralPath $src)) -or (-not (Test-Path -LiteralPath $live))) { return }
    if (-not (Get-ChildItem -LiteralPath $src -Filter $(if ($isRules) { '*.mdc' } else { '*.md' }) -File)) { Write-Warning "no $Kind sources in $src; prune skipped"; return }
    foreach ($f in Get-ChildItem -LiteralPath $live -Filter *.md -File) {
        if (Test-RuleSourceLive (Join-Path $src ($f.BaseName + $ext)) $isRules) { continue }
        if (([IO.File]::ReadAllText($f.FullName, $Utf8)).Contains($Marker)) { Move-Safe $f.FullName $BackupRoot "$Kind\$($f.Name)" }
    }
}

function Test-RuleSourceLive([string]$Path, [bool]$IsRules) {
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    if (-not $IsRules) { return $true }
    return ($null -ne (Convert-MdcToClaudeRule ([IO.File]::ReadAllText($Path, $Utf8))))
}
