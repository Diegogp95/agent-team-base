# Runs the shared guard cases on the plugin's guard-write.ps1. Windows version of tests.sh.
# The pull request check runs only on GitHub, on Linux, and the hook command runs in Git Bash, so tests.sh covers them.
# These tests are not distributed with the plugin.
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
$plugin = Join-Path $PSScriptRoot '..\skills\agent-team'
$root = Join-Path ([IO.Path]::GetTempPath()) "agent-team-$([guid]::NewGuid().ToString('N'))"
$link = Join-Path $root 'src\demo\link'
$failed = 0
try {
    $wt = Join-Path $root '.claude\worktrees\wt'
    $noMap = Join-Path $root '.claude\worktrees\nomap'
    New-Item -ItemType Directory -Force (Join-Path $root '.git'), (Join-Path $root '.claude\skills'), (Join-Path $root 'src\demo'),
        (Join-Path $root 'docs'), (Join-Path $wt '.claude'), (Join-Path $wt 'src\demo'), $noMap | Out-Null
    Copy-Item -Recurse $plugin (Join-Path $root '.claude\skills\agent-team')
    Copy-Item (Join-Path $PSScriptRoot 'test-ownership.json') (Join-Path $root '.claude\ownership.json')
    Copy-Item (Join-Path $PSScriptRoot 'test-worktree-ownership.json') (Join-Path $wt '.claude\ownership.json')
    [IO.File]::WriteAllText((Join-Path $wt '.git'), "gitdir: /nowhere`n")
    [IO.File]::WriteAllText((Join-Path $noMap '.git'), "gitdir: /nowhere`n")
    New-Item -ItemType Junction -Path $link -Value (Join-Path $root 'docs') | Out-Null
    $guard = Join-Path $root '.claude\skills\agent-team\scripts\guard-write.ps1'

    foreach ($line in [IO.File]::ReadAllLines((Join-Path $PSScriptRoot 'guard-cases.tsv'), $utf8)) {
        if (-not $line -or $line.StartsWith('#')) { continue }
        $system, $expected, $name, $json = $line.Split("`t")
        if ($system -notin 'all', 'windows') { continue }

        $start = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', "-NoProfile -ExecutionPolicy Bypass -File `"$guard`""
        $start.UseShellExecute = $false
        $start.RedirectStandardInput = $true
        $start.RedirectStandardError = $true
        $process = [Diagnostics.Process]::Start($start)
        $bytes = $utf8.GetBytes($json.Replace('@ROOT@', $root.Replace('\', '/')))
        $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $process.StandardInput.Close()
        $process.StandardError.ReadToEnd() | Out-Null
        $process.WaitForExit()

        if ($process.ExitCode -eq [int]$expected) { Write-Host "ok    guard: $name" }
        else { Write-Host "FAIL  guard: $name (expected $expected, got $($process.ExitCode))"; $failed++ }
    }
}
finally {
    # Remove the junction first, so that its target is never followed.
    if (Test-Path -LiteralPath $link) { [IO.Directory]::Delete($link) }
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
if ($failed) { Write-Host "$failed failed."; exit 1 }
Write-Host 'All tests passed.'
exit 0
