# Runs the shared guard cases on the plugin's guard-write.ps1, and tests the plugin's validate.ps1 and session-rules.ps1. Windows version of tests.sh.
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

    # The plugin's validator, on fresh copies of the project in validate-fixture.
    $fixture = Join-Path $PSScriptRoot 'validate-fixture'
    function New-Project([int]$Number) {
        $p = Join-Path $root "validate$Number"
        $pluginCopy = Join-Path $p '.claude\skills\agent-team'
        New-Item -ItemType Directory -Force (Join-Path $p '.claude\agents'), (Join-Path $p '.claude\skills'), (Join-Path $p 'docs'), (Join-Path $p 'src\demo') | Out-Null
        Copy-Item -Recurse $plugin $pluginCopy
        $agents = Join-Path $pluginCopy 'agents'
        if (Test-Path -LiteralPath $agents) { Remove-Item -LiteralPath $agents -Recurse -Force }
        New-Item -ItemType Directory $agents | Out-Null
        Copy-Item (Join-Path $fixture 'plugin-agents\*.md') $agents
        Copy-Item (Join-Path $fixture 'agents\*.md') (Join-Path $p '.claude\agents')
        Copy-Item (Join-Path $fixture 'ownership.json'), (Join-Path $fixture 'settings.json') (Join-Path $p '.claude')
        Copy-Item (Join-Path $fixture 'policy.md') (Join-Path $p 'docs')
        [IO.File]::WriteAllText((Join-Path $p 'src\demo\a.txt'), "x`n")
        $ErrorActionPreference = 'Continue'  # Windows PowerShell turns native error output into errors.
        git -C $p -c init.defaultBranch=main init -q 2>&1 | Out-Null
        if ($LASTEXITCODE) { throw 'git init failed.' }
        $p
    }
    function Edit-Text([string]$File, [string]$Old, [string]$New) {
        [IO.File]::WriteAllText($File, [IO.File]::ReadAllText($File, $utf8).Replace($Old, $New), $utf8)
    }
    function Test-Validate([string]$Name, [int]$Expected, [string]$Project, [string]$From) {
        $ErrorActionPreference = 'Continue'  # Windows PowerShell turns native error output into errors.
        $validator = Join-Path $Project '.claude\skills\agent-team\scripts\validate.ps1'
        if ($From) {
            Push-Location -LiteralPath $From
            try { powershell.exe -NoProfile -ExecutionPolicy Bypass -File $validator 2>&1 | Out-Null } finally { Pop-Location }
        } else { powershell.exe -NoProfile -ExecutionPolicy Bypass -File $validator $Project 2>&1 | Out-Null }
        if ($LASTEXITCODE -eq $Expected) { Write-Host "ok    validate: $Name" }
        else { Write-Host "FAIL  validate: $Name (expected $Expected, got $LASTEXITCODE)"; $script:failed++ }
    }
    $p = New-Project 1; Test-Validate 'valid project' 0 $p
    $p = New-Project 2; Test-Validate 'run from a subfolder' 0 $p (Join-Path $p 'src\demo')
    $p = New-Project 3
    Edit-Text (Join-Path $p '.claude\ownership.json') 'agent-team:base' 'base'
    Edit-Text (Join-Path $p '.claude\agents\orchestrator.md') 'agent-team:base' 'base'
    Test-Validate 'plugin agent without its prefix' 1 $p
    $p = New-Project 4; Edit-Text (Join-Path $p '.claude\agents\orchestrator.md') 'agent-team:base, ' ''; Test-Validate 'agent missing from the orchestrator' 1 $p
    $p = New-Project 5; Copy-Item (Join-Path $fixture 'plugin-agents\base.md') (Join-Path $p '.claude\skills\agent-team\agents\other.md'); Test-Validate 'agent file without a map entry' 1 $p
    $p = New-Project 6; Edit-Text (Join-Path $p '.claude\settings.json') '"orchestrator"' '"orchestrator", "hooks": "guard-write.sh"'; Test-Validate 'guard also in the settings' 1 $p
    $p = New-Project 7; Remove-Item -LiteralPath (Join-Path $p '.claude\skills\agent-team\hooks\hooks.json'); Test-Validate 'plugin without the guard hook' 1 $p
    $p = New-Project 8; [IO.File]::WriteAllText((Join-Path $p 'src\a.txt'), "x`n"); Test-Validate 'file without an owner' 1 $p
    $p = New-Project 9; Edit-Text (Join-Path $p '.claude\skills\agent-team\hooks\hooks.json') 'session-rules' 'other'; Test-Validate 'plugin without the rules hook' 1 $p
    $p = New-Project 10; Remove-Item -LiteralPath (Join-Path $p '.claude\skills\agent-team\rules\common.md'); Test-Validate 'plugin without the common rules' 1 $p
    $p = New-Project 11
    Edit-Text (Join-Path $p '.claude\skills\agent-team\agents\base.md') 'docs/policy.md' '.claude/skills/agent-team/rules/orchestration.md'
    Test-Validate 'policy inside the plugin' 0 $p
    $p = New-Project 12; Edit-Text (Join-Path $p '.claude\skills\agent-team\agents\base.md') 'docs/policy.md' 'docs/missing.md'; Test-Validate 'missing policy' 1 $p
    $skill = '.claude\skills\agent-team\skills\review-result\SKILL.md'
    $p = New-Project 13; Edit-Text (Join-Path $p $skill) 'name: review-result' 'name: other'; Test-Validate 'skill name that does not match its folder' 1 $p
    $p = New-Project 14; Edit-Text (Join-Path $p $skill) 'description: ' 'summary: '; Test-Validate 'skill without a description' 1 $p
    $p = New-Project 15; New-Item -ItemType Directory (Join-Path $p '.claude\skills\agent-team\skills\empty') | Out-Null; Test-Validate 'skill folder without SKILL.md' 1 $p

    # The script that adds the common rules at session and subagent start.
    $rulesScript = Join-Path $root '.claude\skills\agent-team\scripts\session-rules.ps1'
    $rulesText = [IO.File]::ReadAllText((Join-Path $plugin 'rules\common.md'), $utf8).Replace("`r", '')
    function Test-Rules([string]$Name, [string]$HookEvent, [int]$Expected) {
        $ErrorActionPreference = 'Continue'  # Windows PowerShell turns native error output into errors.
        $out = (powershell.exe -NoProfile -ExecutionPolicy Bypass -File $rulesScript $HookEvent 2> $null) -join "`n"
        $code = $LASTEXITCODE
        if ($Expected -eq 0 -and $code -eq 0) {
            $answer = $null
            try { $answer = $out | ConvertFrom-Json } catch { }
            if (-not $answer -or $answer.hookSpecificOutput.hookEventName -cne $HookEvent -or $answer.hookSpecificOutput.additionalContext -cne $rulesText) { $code = 'unexpected output' }
        }
        if ("$code" -eq "$Expected") { Write-Host "ok    rules hook: $Name" }
        else { Write-Host "FAIL  rules hook: $Name (expected $Expected, got $code)"; $script:failed++ }
    }
    Test-Rules 'session start' SessionStart 0
    Test-Rules 'subagent start' SubagentStart 0
    Test-Rules 'unknown event' Other 1
    Remove-Item -LiteralPath (Join-Path $root '.claude\skills\agent-team\rules\common.md')
    Test-Rules 'missing rules' SessionStart 1
}
finally {
    # Remove the junction first, so that its target is never followed.
    if (Test-Path -LiteralPath $link) { [IO.Directory]::Delete($link) }
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
if ($failed) { Write-Host "$failed failed."; exit 1 }
Write-Host 'All tests passed.'
exit 0
