#!/bin/sh
# Checks that every file changed in a pull request belongs to the agent that declares it.
# Usage, from the pull request checkout: sh <base checkout>/.claude/checks/check-pr.sh <base> <head>
# It runs from the base branch so that a pull request cannot change the rules that judge it.
# Reads PR_BODY, PR_AUTHOR and AGENT_GITHUB_LOGIN from the environment.
LC_ALL=C; export LC_ALL
fail() { printf 'ERROR: %s\n' "$1"; exit 1; }
[ $# -eq 2 ] || fail 'Usage: check-pr.sh <base> <head>'
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
scripts=$here/../skills/agent-team/scripts

# Plugin agents are declared by their full name, such as agent-team:github; it must match the map exactly.
declared=$(printf '%s\n' "$PR_BODY" | tr -d '\r' |
    grep -E '^Agent:[[:blank:]]*(human|([a-z0-9-]+:)?[a-z0-9-]+@[0-9]+\.[0-9]+\.[0-9]+)[[:blank:]]*$')
[ "$(printf '%s\n' "$declared" | grep -c .)" -eq 1 ] ||
    fail "The description needs exactly one line 'Agent: <name>@<version>' or 'Agent: human'."
agent=$(printf '%s\n' "$declared" | sed -e 's/^Agent:[[:blank:]]*//' -e 's/@.*//' -e 's/[[:blank:]]*$//')

[ -n "$AGENT_GITHUB_LOGIN" ] || fail "Set the repository variable AGENT_GITHUB_LOGIN to the GitHub agent's login."
# GitHub logins are not case sensitive.
by_agent_account=no
[ "$(printf %s "$PR_AUTHOR" | tr '[:upper:]' '[:lower:]')" != "$(printf %s "$AGENT_GITHUB_LOGIN" | tr '[:upper:]' '[:lower:]')" ] ||
    by_agent_account=yes

if [ "$agent" = human ]; then
    [ "$by_agent_account" = no ] || fail "The GitHub agent's account cannot declare 'Agent: human'."
    echo 'Pull request made by a person: CODEOWNERS applies.'
    exit 0
fi
[ "$by_agent_account" = yes ] ||
    fail "Only the GitHub agent's account '$AGENT_GITHUB_LOGIN' can open a pull request that declares an agent; '$PR_AUTHOR' opened this one. A person writes 'Agent: human'."

list=$(mktemp) || exit 1
trap 'rm -f "$list"' EXIT
# --no-renames lists both the old and the new path of a moved file.
git diff --no-renames --name-only -z "$1...$2" > "$list" || fail 'git diff failed.'
problems=$(tr '\n\0' '\001\n' < "$list" | MAP="$here/../ownership.json" AGENT="$agent" IGNORE_CASE=0 \
    awk -f "$scripts/json.awk" -f "$scripts/ownership.awk") || fail "${problems:-The ownership check failed.}"
echo "All changed files belong to '$agent'."
