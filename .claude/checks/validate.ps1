# Checks that agents, ownership map, policies and settings agree with each other. Windows version.
# validate.sh is the Linux and macOS version; keep both equal.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\skills\agent-team\scripts\ownership.ps1')
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\')
$map = Read-OwnershipMap $root
$owners = @($map.agents.PSObject.Properties)
$problems = New-Object Collections.Generic.List[string]
$required = 'name', 'description', 'version', 'layer', 'tools', 'model', 'effort', 'policy'
$sections = 'Purpose', 'Reads', 'Forbidden', 'Autonomy', 'Requires approval for',
            'Receives from / delivers to', 'Verification', 'Activity', 'Change log'
$tools = @{}

foreach ($file in Get-ChildItem (Join-Path $root '.claude\agents') -Filter *.md) {
    $id = $file.BaseName
    $text = (Read-Utf8 $file.FullName).Replace("`r", '')
    $fields = @{}
    $body = ''
    if ($text -match '(?s)\A---\n(.*?)\n---\n(.*)\z') {
        $body = $Matches[2]
        foreach ($line in $Matches[1].Split("`n")) { if ($line -match '^([\w-]+):\s*(.*?)\s*$') { $fields[$Matches[1]] = $Matches[2] } }
    } else { $problems.Add("${id}: missing frontmatter.") }

    foreach ($key in $required) { if (-not $fields[$key]) { $problems.Add("${id}: missing field '$key'.") } }
    foreach ($section in $sections) { if ($body -cnotmatch "(?m)^## $([regex]::Escape($section))$") { $problems.Add("${id}: missing section '$section'.") } }
    if ($fields.name -cne $id) { $problems.Add("${id}: 'name' must match the file name.") }
    if ($body -notmatch "(?m)^- $([regex]::Escape([string]$fields.version)): ") { $problems.Add("${id}: version $($fields.version) is not in its change log.") }
    if ($fields.policy -and -not (Test-Path -LiteralPath (Join-Path $root $fields.policy))) { $problems.Add("${id}: policy '$($fields.policy)' does not exist.") }
    if (-not ($owners | Where-Object { $_.Name -ceq $id })) { $problems.Add("${id}: not in the ownership map.") }
    if ($id -cne 'orchestrator' -and $fields.tools -cmatch '(^|[ ,])Agent([ ,(]|$)') { $problems.Add("${id}: only the orchestrator can have the Agent tool.") }
    $tools[$id] = [string]$fields.tools
}

$callable = @()
if ($tools['orchestrator'] -cmatch 'Agent\(([^)]*)\)') { $callable = @($Matches[1] -split '[ ,]+' | Where-Object { $_ }) }
foreach ($entry in $owners) {
    if (-not $tools.ContainsKey($entry.Name)) { $problems.Add("ownership map: '$($entry.Name)' has no agent file.") }
    if ($entry.Name -cne 'orchestrator' -and $callable -cnotcontains $entry.Name) { $problems.Add("orchestrator: Agent(...) does not list '$($entry.Name)'.") }
}
foreach ($name in $callable) {
    if (-not ($owners | Where-Object { $_.Name -ceq $name })) { $problems.Add("orchestrator: Agent(...) lists '$name', which is not in the ownership map.") }
}
if (-not ($owners | Where-Object { $_.Name -ceq $map.defaultOwner })) { $problems.Add('ownership map: the default owner is not an agent.') }
@($owners | ForEach-Object { $_.Value }) + @($map.shared) | Group-Object -CaseSensitive | Where-Object { $_.Count -gt 1 } |
    ForEach-Object { $problems.Add("ownership map: '$($_.Name)' is claimed more than once.") }

$settings = Read-Utf8 (Join-Path $root '.claude\settings.json') | ConvertFrom-Json
if ($settings.agent -cne 'orchestrator') { $problems.Add("settings: 'agent' must be 'orchestrator'.") }

$files = (git -C $root ls-files -z --cached --others --exclude-standard) -join "`n"
if ($LASTEXITCODE -ne 0) { $problems.Add('git ls-files failed.') }
foreach ($path in $files.Split([char]0)) {
    if ($path -and -not (Get-PathOwner $map $path ([StringComparison]::Ordinal))) { $problems.Add("'$path' has no owner. Assign it in .claude/ownership.json first.") }
}

if ((Read-Utf8 (Join-Path $root '.github\CODEOWNERS')).Contains('@<owner>')) {
    Write-Host 'WARNING: .github/CODEOWNERS still has the @<owner> placeholder.'
}
if ($problems.Count) { $problems | ForEach-Object { Write-Host $_ }; exit 1 }
Write-Host 'Valid.'
exit 0
