# SessionStart and SubagentStart hook for Windows: adds the plugin's common rules, rules\common.md,
# to the context of every session and subagent. Usage: session-rules.ps1 <hook event name>.
# It prints the hook's JSON answer. Runs on the Windows PowerShell 5.1 included in Windows.
# session-rules.sh is the Linux and macOS version; keep both equal.
param([string]$HookEvent)
$ErrorActionPreference = 'Stop'
try {
    if ($HookEvent -cnotin 'SessionStart', 'SubagentStart') { throw "unknown hook event '$HookEvent'." }
    $rules = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\rules\common.md'))
    if (-not [IO.File]::Exists($rules)) { throw "'$rules' is missing." }
    $utf8 = New-Object Text.UTF8Encoding $false
    $text = [IO.File]::ReadAllText($rules, $utf8).Replace("`r", '')
    $answer = @{ hookSpecificOutput = [ordered]@{ hookEventName = $HookEvent; additionalContext = $text } } | ConvertTo-Json -Compress
    $out = New-Object IO.StreamWriter ([Console]::OpenStandardOutput()), $utf8
    $out.Write($answer + "`n")
    $out.Flush()
    exit 0
} catch {
    [Console]::Error.WriteLine("Agent team rules not loaded: $($_.Exception.Message)")
    exit 1
}
