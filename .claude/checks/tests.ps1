# Runs the shared guard cases on guard-write.ps1. Windows version of tests.sh.
# The pull request check runs only on GitHub, on Linux, so tests.sh covers it.
$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
$root = Join-Path ([IO.Path]::GetTempPath()) "agent-team-$([guid]::NewGuid().ToString('N'))"
$link = Join-Path $root 'src\demo\link'
$failed = 0
try {
    New-Item -ItemType Directory -Force (Join-Path $root '.claude\checks'), (Join-Path $root 'src\demo'), (Join-Path $root 'docs') | Out-Null
    Copy-Item (Join-Path $PSScriptRoot '*') (Join-Path $root '.claude\checks')
    Copy-Item (Join-Path $PSScriptRoot 'test-ownership.json') (Join-Path $root '.claude\ownership.json')
    New-Item -ItemType Junction -Path $link -Value (Join-Path $root 'docs') | Out-Null
    $guard = Join-Path $root '.claude\checks\guard-write.ps1'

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
