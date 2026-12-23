#!/bin/sh
# Runs the plugin's validator on this repository. validate.ps1 is the Windows version.
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
exec sh "$here/../skills/agent-team/scripts/validate.sh" "$here/../.."
