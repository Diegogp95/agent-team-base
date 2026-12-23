# PreToolUse hook for Windows: blocks edits outside the paths the current agent owns.
# The repository root is the nearest folder with a .git entry above the hook's working directory,
# so a worktree uses its own ownership map. Runs on the Windows PowerShell 5.1 included in Windows.
# Any failure blocks the edit (exit code 2). guard-write.sh is the Linux and macOS version; keep both equal.
$ErrorActionPreference = 'Stop'
try {
    . (Join-Path $PSScriptRoot 'ownership.ps1')
    $reader = New-Object IO.StreamReader ([Console]::OpenStandardInput()), (New-Object Text.UTF8Encoding $false)
    $call = $reader.ReadToEnd() | ConvertFrom-Json

    $agent = [string]$call.agent_type
    if (-not $agent) { throw 'The hook did not receive an agent name. Start the session with --agent <name>.' }
    $target = [string]$call.tool_input.file_path
    if (-not $target) { $target = [string]$call.tool_input.notebook_path }
    if (-not $target) { throw 'The hook did not receive a file path.' }
    $cwd = [string]$call.cwd
    if (-not $cwd) { throw 'The hook did not receive a working directory.' }
    $cwd = [IO.Path]::GetFullPath($cwd)
    if (-not [IO.Directory]::Exists($cwd)) { throw 'The working directory does not exist.' }

    $root = $cwd
    while ($root -and -not (Test-GitEntry $root)) { $root = [IO.Path]::GetDirectoryName($root) }
    if (-not $root) { throw 'There is no repository above the working directory.' }
    $root = $root.TrimEnd('\')

    $full = [IO.Path]::GetFullPath([IO.Path]::Combine($cwd, $target))
    $ignoreCase = [StringComparison]::OrdinalIgnoreCase
    if (-not $full.StartsWith("$root\", $ignoreCase)) { throw "'$target' is outside the repository." }
    $path = $full.Substring($root.Length + 1).Replace('\', '/')

    for ($item = $full; $item.Length -gt $root.Length; $item = [IO.Path]::GetDirectoryName($item)) {
        # A link or junction inside the repository could point to another owner's path.
        if ((Test-Path -LiteralPath $item) -and
            ((Get-Item -LiteralPath $item -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "'$item' is a link."
        }
        # A worktree or repository inside this one has its own owners.
        if ($item -ne $full -and (Test-GitEntry $item)) { throw "'$path' is inside another working copy." }
    }

    $map = Read-OwnershipMap $root
    if (-not ($map.agents.PSObject.Properties | Where-Object { $_.Name -ceq $agent })) { throw "Agent '$agent' is not in .claude/ownership.json." }
    $owner = Get-PathOwner $map $path $ignoreCase
    if (-not $owner) { throw "'$path' has no owner. Assign it in .claude/ownership.json first." }
    if ($owner -ne '*' -and $owner -cne $agent) { throw "'$path' belongs to '$owner', not to '$agent'." }
    exit 0
}
catch {
    [Console]::Error.WriteLine("Write blocked: $($_.Exception.Message) Report it instead of working around it.")
    exit 2
}
