#!/bin/sh
# Checks that agents, ownership map, policies and settings agree with each other.
# Linux and macOS version; validate.ps1 is the Windows version. Keep both equal.
LC_ALL=C; export LC_ALL
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
root=$(CDPATH='' cd -P -- "$here/../.." && pwd -P) || exit 1
cd "$root" || exit 1
status=0

scripts=$here/../skills/agent-team/scripts
ROOT=. awk -f "$scripts/json.awk" -f "$here/validate.awk" .claude/agents/*.md || status=1

list=$(mktemp) || exit 1
trap 'rm -f "$list"' EXIT
git ls-files -z --cached --others --exclude-standard > "$list" || { echo 'git ls-files failed.'; status=1; }
tr '\n\0' '\001\n' < "$list" | MAP=.claude/ownership.json AGENT='' IGNORE_CASE=0 \
    awk -f "$scripts/json.awk" -f "$scripts/ownership.awk" || status=1

if grep -q '@<owner>' .github/CODEOWNERS; then echo 'WARNING: .github/CODEOWNERS still has the @<owner> placeholder.'; fi
[ $status -eq 0 ] && echo 'Valid.'
exit $status
