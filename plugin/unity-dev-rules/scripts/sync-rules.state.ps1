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
