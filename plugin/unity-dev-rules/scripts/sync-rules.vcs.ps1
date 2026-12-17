# Fill the CLAUDE.md template placeholders written by Init mode.
# A .git entry (folder or file) in ProjectDir or any parent directory means git.
function Resolve-Vcs {
    if ($Vcs) { return $Vcs }
    $dir = [IO.Path]::GetFullPath($ProjectDir)
    while ($dir) {
        if (Test-Path -LiteralPath (Join-Path $dir '.git')) { return 'git' }
        $dir = Split-Path -Parent $dir
    }
    return 'unknown'
}

function Expand-Template([string]$Text, [string]$Name) {
    $ownership = 'team'
    if ($Personal) { $ownership = 'personal' }
    $vcsName = Resolve-Vcs
    if ($vcsName -eq 'unknown') { Write-Host 'Version control not detected; set it in CLAUDE.md or rerun with -Vcs' }
    return $Text.Replace('<Project_Name>', $Name).Replace('<Ownership>', $ownership).Replace('<Version_Control>', $vcsName)
}
