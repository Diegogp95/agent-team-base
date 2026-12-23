# Ownership rules for Windows PowerShell 5.1. ownership.awk is the Linux and macOS version; keep both equal.
function Read-Utf8([string]$Path) { [IO.File]::ReadAllText($Path, (New-Object Text.UTF8Encoding $false)) }

# True when the folder holds a .git folder (repository) or a .git file (worktree).
function Test-GitEntry([string]$Folder) {
    $git = Join-Path $Folder '.git'
    [IO.Directory]::Exists($git) -or [IO.File]::Exists($git)
}

function Read-OwnershipMap([string]$Root) {
    $map = Read-Utf8 (Join-Path $Root '.claude\ownership.json') | ConvertFrom-Json
    if (-not $map.defaultOwner -or -not $map.agents) { throw 'The ownership map cannot be read.' }
    $map
}

# Returns the owner's name, '*' for shared paths, or '' when an explicit owner is missing.
# The most specific (longest) matching prefix wins.
function Get-PathOwner($Map, [string]$Path, [StringComparison]$Comparison) {
    $rules = @(
        foreach ($entry in $Map.agents.PSObject.Properties) { foreach ($prefix in $entry.Value) { @{ Prefix = $prefix; Owner = $entry.Name } } }
        foreach ($prefix in $Map.shared) { @{ Prefix = $prefix; Owner = '*' } }
        foreach ($prefix in $Map.explicitOwnerRequired) { @{ Prefix = $prefix; Owner = '' } }
    )
    $owner = $Map.defaultOwner
    $length = -1
    foreach ($rule in $rules) {
        $hit = if ($rule.Prefix.EndsWith('/')) { $Path.StartsWith($rule.Prefix, $Comparison) } else { $Path.Equals($rule.Prefix, $Comparison) }
        if ($hit -and $rule.Prefix.Length -gt $length) { $length = $rule.Prefix.Length; $owner = $rule.Owner }
    }
    $owner
}
