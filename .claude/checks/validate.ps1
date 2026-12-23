# Runs the plugin's validator on this repository. validate.sh is the Linux and macOS version.
& (Join-Path $PSScriptRoot '..\skills\agent-team\scripts\validate.ps1') (Join-Path $PSScriptRoot '..\..')
exit $LASTEXITCODE
