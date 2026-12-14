# Sync my-cursor-rules to this machine / project. Windows PowerShell 5.1 compatible.
param(
    [Parameter(Mandatory = $true)][ValidateSet('Machine', 'Init', 'Pull', 'Push')][string]$Mode,
    [string]$SyncDir,
    [string]$ProjectDir = $PWD.Path,
    [string]$ClaudeHome = "$HOME\.claude",
    [string]$AgentsSkillsDir = "$HOME\.agents\skills",
    [string]$ProjectName,
    [switch]$Personal,
    [switch]$RemoveLegacy,
    [switch]$Adopt,
    [switch]$Preview
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'sync-rules.lib.ps1')
. (Join-Path $PSScriptRoot 'sync-rules.state.ps1')
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$EntrySkills = @('init-machine', 'init-project', 'pull-rules', 'push-rules')
$ExitCode = 0

function Install-Stub {
    $p = Join-Path $ClaudeHome 'CLAUDE.md'
    if ($SyncDir -match '\s') { throw "SyncDir must not contain whitespace (@import would break): $SyncDir" }
    $stub = "$StubMarker`r`n@" + ($SyncDir -replace '\\', '/') + "/global/claude-global.md`r`n"
    if (Test-Path -LiteralPath $p) {
        $cur = [IO.File]::ReadAllText($p, $Utf8)
        if ($cur.Contains($StubMarker)) {
            if ((Get-Norm $cur) -ne (Get-Norm $stub)) { Write-Text $p $stub }
            return $true
        }
        $repo = [IO.File]::ReadAllText((Join-Path $SyncDir 'global\claude-global.md'), $Utf8)
        if (((Get-Norm $cur) -ne (Get-Norm $repo)) -and -not $Adopt) {
            Write-Host 'DIFF: live CLAUDE.md differs from repo; review then rerun with -Adopt'
            Write-Host "  git diff --no-index --stat `"$p`" `"$SyncDir\global\claude-global.md`""
            return $false
        }
        if ($Preview) { Write-Host "[preview] backup $p.$Stamp.bak" } else { Copy-Item -LiteralPath $p "$p.$Stamp.bak" -Force }
    }
    Write-Text $p $stub
    return $true
}

function Install-Rules {
    Get-ChildItem (Join-Path $SyncDir '.cursor\rules') -Filter *.mdc | ForEach-Object {
        $text = [IO.File]::ReadAllText($_.FullName, $Utf8)
        $out = Convert-MdcToClaudeRule $text
        if ($null -eq $out) { Write-Warning "skip (agent-requested rule, no Claude equivalent): $($_.Name)"; return }
        Write-ManagedFile (Join-Path $ClaudeHome "rules\$($_.BaseName).md") $out
    }
}

function Install-Agents {
    $src = Join-Path $SyncDir 'global\agents'
    if (-not (Test-Path -LiteralPath $src)) { return }
    Get-ChildItem $src -Filter *.md | ForEach-Object {
        Write-ManagedFile (Join-Path $ClaudeHome "agents\$($_.Name)") (Add-Marker ([IO.File]::ReadAllText($_.FullName, $Utf8)))
    }
}

function Sync-Skills([string]$BackupRoot) {
    $flag = '.managed-by-my-cursor-rules'
    $skills = Get-ChildItem (Join-Path (Split-Path $PSScriptRoot) 'skills') -Directory | Where-Object { $EntrySkills -notcontains $_.Name }
    foreach ($s in $skills) {
        $dst = Join-Path $AgentsSkillsDir $s.Name
        if ((Test-Path -LiteralPath $dst) -and -not (Test-Path -LiteralPath (Join-Path $dst $flag))) { Move-Safe $dst $BackupRoot "agents-skills\$($s.Name)" }
        Invoke-Robo $s.FullName $dst @('/MIR', '/XF', $flag)
        if (-not (Test-Path -LiteralPath (Join-Path $dst $flag))) { Write-Text (Join-Path $dst $flag) 'managed by my-cursor-rules' }
    }
}

function Move-Legacy([string]$BackupRoot) {
    $items = @('coding-standards', 'self-review', 'deliberate-development', 'sharelogger-usage') | ForEach-Object { "skills\$_" }
    $items += @('pullRules', 'pushRules', 'syncSkills') | ForEach-Object { "commands\$_.md" }
    foreach ($rel in $items) {
        $p = Join-Path $ClaudeHome $rel
        if (Test-Path -LiteralPath $p) { Move-Safe $p $BackupRoot $rel }
    }
}

function Set-SyncEnv {
    $def = [IO.Path]::GetFullPath("$HOME\.claude").TrimEnd('\', '/')
    $cur = [IO.Path]::GetFullPath($ClaudeHome).TrimEnd('\', '/')
    if ($Preview -or ($cur -ne $def -and -not $cur.Equals($def, 'OrdinalIgnoreCase'))) { return }
    [Environment]::SetEnvironmentVariable('RULES_SYNC_DIR', $SyncDir, 'User')
    $env:RULES_SYNC_DIR = $SyncDir
}

function Invoke-Machine {
    Update-SyncDir
    if (-not (Install-Stub)) { $script:ExitCode = 2; return }
    $backup = Join-Path $ClaudeHome ".legacy-backup\$Stamp"
    Install-Rules
    Install-Agents
    Sync-Skills $backup
    Move-Legacy $backup
    Set-SyncEnv
    $cache = Join-Path $ClaudeHome 'plugins\cache\ortlinde-tools'
    $missing = @('unity-dev-rules', 'crlf-tab-formatter') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $cache $_)) }
    Write-Host "Machine sync done (SyncDir=$SyncDir)."
    if ($missing) { Write-Host ('Recommended plugins not installed: ' + ($missing -join ', ')) }
}

function Invoke-Pull {
    Update-SyncDir
    Sync-RulesDown
    Invoke-Robo (Join-Path $SyncDir '.cursor\postmortem') (Join-Path $ProjectDir '.cursor\postmortem') @('/E', '/XC', '/XN', '/XO', '/XD', 'project-specific')
    $legacy = @('code-reviewer', 'complexity-triage', 'rules-maintainer') | ForEach-Object { ".cursor\agents\$_.md" }
    $agentsMd = Join-Path $ProjectDir 'AGENTS.md'
    if ((Test-Path -LiteralPath $agentsMd) -and (Select-String -LiteralPath $agentsMd -Pattern '<skills_system' -Quiet)) { $legacy += 'AGENTS.md' }
    $found = $legacy | Where-Object { Test-Path -LiteralPath (Join-Path $ProjectDir $_) }
    if (-not $found) { return }
    Write-Host ('Legacy items found: ' + ($found -join ', '))
    if (-not $RemoveLegacy) { Write-Host 'Rerun with -RemoveLegacy to move them to .cursor\.legacy-backup.'; return }
    $root = Join-Path $ProjectDir ".cursor\.legacy-backup\$Stamp"
    $found | ForEach-Object { Move-Safe (Join-Path $ProjectDir $_) $root $_ }
}

function Add-GitExclude {
    $git = Join-Path $ProjectDir '.git'
    if (-not (Test-Path -LiteralPath $git -PathType Container)) { return }
    $f = Join-Path $git 'info\exclude'
    $cur = @()
    if (Test-Path -LiteralPath $f) { $cur = [IO.File]::ReadAllLines($f, $Utf8) }
    $add = @('.cursor/', 'CLAUDE.local.md') | Where-Object { $cur -notcontains $_ }
    if ($add) { Write-Text $f ((($cur + $add) -join "`r`n") + "`r`n") }
}

function Invoke-Init {
    Invoke-Pull
    $name = $ProjectName
    if (-not $name) { $name = Split-Path $ProjectDir -Leaf }
    $target = Join-Path $ProjectDir 'CLAUDE.local.md'
    if ($Personal) { $target = Join-Path $ProjectDir 'CLAUDE.md' }
    $tmpl = Join-Path $SyncDir 'templates\CLAUDE.project.md.tmpl'
    if (Test-Path -LiteralPath $target) { Write-Host "skip (exists): $target" }
    elseif (Test-Path -LiteralPath $tmpl) { Write-Text $target (([IO.File]::ReadAllText($tmpl, $Utf8)).Replace('<Project_Name>', $name)) }
    else { Write-Warning "template missing: $tmpl" }
    if (-not $Personal) { Add-GitExclude }
}

function Test-HasChanges([string[]]$Paths) {
    if ($Preview) { return [bool](git -C $SyncDir status --porcelain -- @Paths) }
    git -C $SyncDir diff --cached --quiet -- @Paths
    return ($LASTEXITCODE -ne 0)
}

function Get-Ahead {
    $ErrorActionPreference = 'Continue'
    $n = git -C $SyncDir rev-list --count '@{u}..HEAD' 2>$null
    if (($LASTEXITCODE -ne 0) -or (-not $n)) { return 0 }
    return [int]$n
}

function Test-HasUpstream {
    $ErrorActionPreference = 'Continue'
    git -C $SyncDir rev-parse --abbrev-ref '@{u}' *> $null
    return ($LASTEXITCODE -eq 0)
}

function Sync-Remote {
    if (-not (Test-HasUpstream)) { Invoke-GitStep @('push', '-u', 'origin', 'HEAD'); return }
    try { Invoke-GitStep @('pull', '--rebase', '--autostash') }
    catch {
        $how = 'the local commit is kept and the next /push-rules will retry.'
        if (Test-GitState $SyncDir @('rebase-merge', 'rebase-apply')) { $how = "rebase is in progress; recover with: git -C `"$SyncDir`" rebase --abort (the local commit is kept)." }
        throw "pull --rebase failed: $how"
    }
    Invoke-GitStep @('push')
}

function Invoke-Push {
    $paths = @('.cursor', 'global', 'templates')
    $state = Read-RuleState
    $pushed = Push-RuleFiles $state
    Invoke-Robo (Join-Path $ProjectDir '.cursor\postmortem\categories') (Join-Path $SyncDir '.cursor\postmortem\categories') @('/E', '/XO')
    Invoke-GitStep (@('add', '--') + $paths)
    $work = Test-HasChanges $paths
    if ($work) {
        $name = $ProjectName
        if (-not $name) { $name = Split-Path $ProjectDir -Leaf }
        Invoke-GitStep (@('commit', '-m', "chore: sync rules from $name", '--') + $paths)
    } elseif ((Get-Ahead) -gt 0) { $work = $true; Write-Host 'no new changes; retrying push of unpushed local commits' }
    else { Write-Host 'nothing to push' }
    if ($work) { Sync-Remote }
    foreach ($k in $pushed.Keys) { $state[$k] = $pushed[$k] }
    Save-RuleState $state
}

try {
    $SyncDir = Resolve-SyncDir
    switch ($Mode) {
        'Machine' { Invoke-Machine }
        'Init' { Invoke-Init }
        'Pull' { Invoke-Pull }
        'Push' { Invoke-Push }
    }
} catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    exit 1
}
exit $ExitCode
