# Helper functions for sync-rules.ps1 (dot-sourced; shares its script scope).
$Marker = '<!-- managed-by: my-cursor-rules -->'
$StubMarker = '<!-- managed-by: my-cursor-rules stub -->'
$Utf8 = New-Object System.Text.UTF8Encoding $false
$FmPattern = '(?s)^(---\r?\n(?:.*?\r?\n)?---\r?\n?)(.*)$'

function Get-Norm([string]$Text) { return ($Text -replace "`r", '').TrimEnd() }

function Test-GitState([string]$Dir, [string[]]$Names) {
    $ErrorActionPreference = 'Continue'
    git -C $Dir rev-parse --git-dir *> $null
    if ($LASTEXITCODE -ne 0) { return $false }
    foreach ($n in $Names) {
        $p = git -C $Dir rev-parse --git-path $n
        if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path $Dir $p }
        if (Test-Path -LiteralPath $p) { return $true }
    }
    return $false
}

function Assert-RepoUsable([string]$Dir) {
    $hint = "Resolve it or run: git -C `"$Dir`" rebase --abort"
    if (Test-GitState $Dir @('rebase-merge', 'rebase-apply', 'MERGE_HEAD')) { throw "SyncDir repo is mid-rebase/merge. $hint" }
    $ErrorActionPreference = 'Continue'
    $bad = git -C $Dir diff --name-only --diff-filter=U
    if ($bad) { throw "SyncDir repo has unmerged files ($($bad -join ', ')). $hint" }
}

function Resolve-SyncDir {
    $dir = $SyncDir
    if (-not $dir) { $dir = $env:RULES_SYNC_DIR }
    $mem = Join-Path $ClaudeHome 'MEMORY.md'
    if ((-not $dir) -and (Test-Path -LiteralPath $mem)) {
        $m = Select-String -LiteralPath $mem -Pattern '^\s*-?\s*syncDir:\s*(.+?)\s*$' | Select-Object -First 1
        if ($m) { $dir = $m.Matches[0].Groups[1].Value.Trim('`', '"', "'") }
    }
    if (-not $dir) { throw 'SyncDir not found. Pass -SyncDir <path of my-cursor-rules clone>.' }
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'global\claude-global.md'))) { throw "Invalid SyncDir (missing global\claude-global.md): $dir" }
    foreach ($sub in @('templates', '.cursor\rules')) {
        if (-not (Test-Path -LiteralPath (Join-Path $dir $sub))) { throw "Invalid SyncDir (missing $sub): $dir" }
    }
    $full = (Resolve-Path -LiteralPath $dir).Path
    Assert-RepoUsable $full
    return $full
}

function Invoke-Robo([string]$Src, [string]$Dst, [string[]]$Opts) {
    if (-not (Test-Path -LiteralPath $Src)) { return }
    $a = @($Src, $Dst) + $Opts + @('/NJH', '/NJS', '/NDL', '/NP')
    if ($Preview) { $a += '/L' }
    robocopy @a | Where-Object { $_.Trim() } | ForEach-Object { Write-Host "  $_" }
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE): $Src -> $Dst" }
}

function Write-Text([string]$Path, [string]$Content) {
    if ($Preview) { Write-Host "[preview] write $Path"; return }
    $d = Split-Path $Path
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force $d | Out-Null }
    [IO.File]::WriteAllText($Path, $Content, $Utf8)
    Write-Host "  wrote $Path"
}

function Write-ManagedFile([string]$Path, [string]$Content) {
    if (Test-Path -LiteralPath $Path) {
        $cur = [IO.File]::ReadAllText($Path, $Utf8)
        if (-not $cur.Contains($Marker)) { Write-Warning "skip (not managed): $Path"; return }
        if ((Get-Norm $cur) -eq (Get-Norm $Content)) { return }
    }
    Write-Text $Path $Content
}

function Move-Safe([string]$Path, [string]$Root, [string]$Rel) {
    $dest = Join-Path $Root $Rel
    if ($Preview) { Write-Host "[preview] move $Path -> $dest"; return }
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    Move-Item -LiteralPath $Path -Destination $dest
    Write-Host "  moved $Path -> $dest"
}

function Invoke-GitStep([string[]]$GitArgs) {
    if ($Preview) { Write-Host "[preview] git -C $SyncDir $GitArgs"; return }
    git -C $SyncDir @GitArgs
    if ($LASTEXITCODE -ne 0) { throw "git failed: $GitArgs" }
}

function Update-SyncDir {
    try { Invoke-GitStep @('pull', '--ff-only') }
    catch { Write-Warning "git pull --ff-only failed (diverged or dirty); continuing with LOCAL clone content of $SyncDir" }
}

function Get-Globs([string]$Fm) {
    $lines = $Fm -split "`n"
    $out = @()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -notmatch '^globs:\s*(.*)$') { continue }
        $val = $Matches[1].Trim()
        if ($val) { $out = $val.Trim('[', ']') -split ','; break }
        for ($j = $i + 1; ($j -lt $lines.Count) -and ($lines[$j] -match '^\s*-\s+(.+)$'); $j++) { $out += $Matches[1] }
    }
    return @($out | ForEach-Object { $_.Trim().Trim('"', "'") } | Where-Object { $_ })
}

function ConvertTo-PathGlob([string]$Glob) {
    if ($Glob -match '^\*?(\.\w+)$') { return '**/*' + $Matches[1] }
    return $Glob
}

function Add-Marker([string]$Text) {
    if ($Text.Contains($Marker)) { return $Text }
    if ($Text -match $FmPattern) { return $Matches[1] + $Marker + "`n" + $Matches[2] }
    return $Marker + "`n" + $Text
}

function Convert-MdcToClaudeRule([string]$Text) {
    $t = $Text -replace "`r`n", "`n"
    $fm = ''; $body = $t
    if ($t -match '(?s)^---\n(?:(.*?)\n)?---\n?(.*)$') { $fm = $Matches[1]; $body = $Matches[2] }
    $globs = Get-Globs $fm
    $always = $fm -match '(?m)^alwaysApply:\s*true'
    if ((-not $always) -and ($globs.Count -eq 0) -and ($fm -match '(?m)^alwaysApply:\s*false')) { return $null }
    $head = ''
    if ((-not $always) -and ($globs.Count -gt 0)) {
        $items = $globs | ForEach-Object { '  - "' + (ConvertTo-PathGlob $_) + '"' }
        $head = "---`npaths:`n" + ($items -join "`n") + "`n---`n"
    }
    return $head + $Marker + "`n" + $body
}
