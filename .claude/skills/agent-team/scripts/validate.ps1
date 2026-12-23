# Checks that a project's agents, ownership map and settings agree with each other and with this plugin.
# Usage: validate.ps1 [project root]. Without a root, it uses the nearest folder with a .git entry
# above the current directory. Windows version; validate.sh is the Linux and macOS version. Keep both equal.
param([string]$Root)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'ownership.ps1')
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$plugin = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\')
if ($Root) {
    if (-not [IO.Directory]::Exists($Root)) { Write-Host "The project root '$Root' does not exist."; exit 1 }
    $root = [IO.Path]::GetFullPath($Root).TrimEnd('\')
} else {
    $root = (Get-Location).ProviderPath
    while ($root -and -not (Test-GitEntry $root)) { $root = [IO.Path]::GetDirectoryName($root) }
    if (-not $root) { Write-Host 'There is no repository above the current directory.'; exit 1 }
    $root = $root.TrimEnd('\')
}
$problems = New-Object Collections.Generic.List[string]

$prefix = ''
try { $prefix = [string](Read-Utf8 (Join-Path $plugin '.claude-plugin\plugin.json') | ConvertFrom-Json).name } catch { }
if (-not $prefix) { $problems.Add('plugin: .claude-plugin/plugin.json has no name.') }
$prefix += ':'

$map = Read-OwnershipMap $root
$owners = @($map.agents.PSObject.Properties)
$required = 'name', 'description', 'version', 'layer', 'tools', 'model', 'effort', 'policy'
$sections = 'Purpose', 'Reads', 'Forbidden', 'Autonomy', 'Requires approval for',
            'Receives from / delivers to', 'Verification', 'Activity', 'Change log'
$tools = @{}

# Project agents keep their name; plugin agents are called <plugin>:<name>.
$agentFiles = @(
    foreach ($source in @{ Folder = (Join-Path $root '.claude\agents'); Prefix = '' }, @{ Folder = (Join-Path $plugin 'agents'); Prefix = $prefix }) {
        if ([IO.Directory]::Exists($source.Folder)) {
            foreach ($file in Get-ChildItem -LiteralPath $source.Folder -Filter *.md) { @{ File = $file; Id = $source.Prefix + $file.BaseName } }
        }
    }
)
foreach ($agentFile in $agentFiles) {
    $file = $agentFile.File
    $id = $agentFile.Id
    $text = (Read-Utf8 $file.FullName).Replace("`r", '')
    $fields = @{}
    $body = ''
    if ($text -match '(?s)\A---\n(.*?)\n---\n(.*)\z') {
        $body = $Matches[2]
        foreach ($line in $Matches[1].Split("`n")) { if ($line -match '^([\w-]+):\s*(.*?)\s*$') { $fields[$Matches[1]] = $Matches[2] } }
    } else { $problems.Add("${id}: missing frontmatter.") }

    foreach ($key in $required) { if (-not $fields[$key]) { $problems.Add("${id}: missing field '$key'.") } }
    foreach ($section in $sections) { if ($body -cnotmatch "(?m)^## $([regex]::Escape($section))$") { $problems.Add("${id}: missing section '$section'.") } }
    if ($fields.name -cne $file.BaseName) { $problems.Add("${id}: 'name' must match the file name.") }
    if ($body -notmatch "(?m)^- $([regex]::Escape([string]$fields.version)): ") { $problems.Add("${id}: version $($fields.version) is not in its change log.") }
    if ($fields.policy -and -not (Test-Path -LiteralPath (Join-Path $root $fields.policy))) { $problems.Add("${id}: policy '$($fields.policy)' does not exist.") }
    if (-not ($owners | Where-Object { $_.Name -ceq $id })) { $problems.Add("${id}: not in the ownership map.") }
    if ($id -cne 'orchestrator' -and $fields.tools -cmatch '(^|[ ,])Agent([ ,(]|$)') { $problems.Add("${id}: only the orchestrator can have the Agent tool.") }
    $tools[$id] = [string]$fields.tools
}

$callable = @()
if ($tools['orchestrator'] -cmatch 'Agent\(([^)]*)\)') { $callable = @($Matches[1] -split '[ ,]+' | Where-Object { $_ }) }
foreach ($entry in $owners) {
    if (-not ($tools.Keys | Where-Object { $_ -ceq $entry.Name })) { $problems.Add("ownership map: '$($entry.Name)' has no agent file.") }
    if ($entry.Name -cne 'orchestrator' -and $callable -cnotcontains $entry.Name) { $problems.Add("orchestrator: Agent(...) does not list '$($entry.Name)'.") }
}
foreach ($name in $callable) {
    if (-not ($owners | Where-Object { $_.Name -ceq $name })) { $problems.Add("orchestrator: Agent(...) lists '$name', which is not in the ownership map.") }
}
if (-not ($owners | Where-Object { $_.Name -ceq $map.defaultOwner })) { $problems.Add('ownership map: the default owner is not an agent.') }
@($owners | ForEach-Object { $_.Value }) + @($map.shared) | Group-Object -CaseSensitive | Where-Object { $_.Count -gt 1 } |
    ForEach-Object { $problems.Add("ownership map: '$($_.Name)' is claimed more than once.") }

$settingsFile = Join-Path $root '.claude\settings.json'
$settingsText = if ([IO.File]::Exists($settingsFile)) { Read-Utf8 $settingsFile } else { '' }
$settings = $null
try { $settings = $settingsText | ConvertFrom-Json } catch { }
if (-not $settings -or $settings.agent -cne 'orchestrator') { $problems.Add("settings: 'agent' must be 'orchestrator'.") }

$files = (git -C $root ls-files -z --cached --others --exclude-standard) -join "`n"
if ($LASTEXITCODE -ne 0) { $problems.Add('git ls-files failed.') }
foreach ($path in $files.Split([char]0)) {
    if ($path -and -not (Get-PathOwner $map $path ([StringComparison]::Ordinal))) { $problems.Add("'$path' has no owner. Assign it in .claude/ownership.json first.") }
}

# The plugin runs the write guard and loads the common rules. A second copy of the guard in the settings would run it twice.
$hooksFile = Join-Path $plugin 'hooks\hooks.json'
$hooksText = if ([IO.File]::Exists($hooksFile)) { Read-Utf8 $hooksFile } else { '' }
if (-not $hooksText.Contains('guard-write')) { $problems.Add('plugin: hooks/hooks.json does not run the write guard.') }
if (-not $hooksText.Contains('session-rules')) { $problems.Add('plugin: hooks/hooks.json does not load the common rules.') }
if (-not [IO.File]::Exists((Join-Path $plugin 'rules\common.md'))) { $problems.Add('plugin: rules/common.md is missing.') }

# Plugin skills: skills/<name>/SKILL.md, whose frontmatter has a name equal to the folder and a description.
$skillsFolder = Join-Path $plugin 'skills'
if ([IO.Directory]::Exists($skillsFolder)) {
    foreach ($dir in Get-ChildItem -LiteralPath $skillsFolder -Directory) {
        $id = "plugin: skills/$($dir.Name)/SKILL.md"
        $skillFile = Join-Path $dir.FullName 'SKILL.md'
        if (-not [IO.File]::Exists($skillFile)) { $problems.Add("plugin: skills/$($dir.Name)/SKILL.md is missing."); continue }
        $text = (Read-Utf8 $skillFile).Replace("`r", '')
        if ($text -notmatch '(?s)\A---\n(.*?)\n---(\n|\z)') { $problems.Add("${id}: missing frontmatter."); continue }
        $fields = @{}
        foreach ($line in $Matches[1].Split("`n")) { if ($line -match '^([\w-]+):\s*(.*?)\s*$') { $fields[$Matches[1]] = $Matches[2] } }
        if ($fields.name -cne $dir.Name) { $problems.Add("${id}: 'name' must match the folder name.") }
        if (-not $fields.description) { $problems.Add("${id}: missing field 'description'.") }
    }
}
if ($settingsText.Contains('guard-write')) { $problems.Add('settings: the write guard runs from the plugin; remove it from .claude/settings.json.') }

$codeOwners = Join-Path $root '.github\CODEOWNERS'
if ([IO.File]::Exists($codeOwners) -and (Read-Utf8 $codeOwners).Contains('@<owner>')) {
    Write-Host 'WARNING: .github/CODEOWNERS still has the @<owner> placeholder.'
}
if ($problems.Count) { $problems | ForEach-Object { Write-Host $_ }; exit 1 }
Write-Host 'Valid.'
exit 0
