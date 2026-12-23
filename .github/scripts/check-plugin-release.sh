#!/bin/sh
# Checks that a project's .claude/skills/agent-team/ is exactly the released plugin.
# Usage, from the project's checkout: sh check-plugin-release.sh <head> <source repository URL>
# It compares the git tree hash of the folder at <head> with the same folder in the tag v<baseVersion> of the
# source repository, agent-team-base, where baseVersion comes from agent-team.json at <head>. Any added, removed or
# edited file changes the hash. The reusable workflow .github/workflows/ownership.yml runs it in projects only:
# agent-team-base is the source of the plugin, so its own pull requests are not compared.
LC_ALL=C; export LC_ALL
fail() { printf 'ERROR: %s\n' "$1"; exit 1; }
[ $# -eq 2 ] || fail 'Usage: check-plugin-release.sh <head> <source repository URL>'
folder=.claude/skills/agent-team
ref=refs/agent-team/release

git cat-file -e "$1:agent-team.json" 2>/dev/null || fail "agent-team.json is missing; it names the plugin release in 'baseVersion'."
version=$(git show "$1:agent-team.json" | tr -d '\r' |
    sed -n 's/.*"baseVersion"[[:blank:]]*:[[:blank:]]*"\([^"]*\)".*/\1/p' | head -n 1)
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' ||
    fail "agent-team.json needs 'baseVersion' set to a released version, such as \"0.1.0\"; found '$version'."

actual=$(git rev-parse --verify --quiet "$1:$folder") || fail "$folder/ is missing; copy it from the release v$version."
git fetch --quiet --no-tags --depth=1 "$2" "+refs/tags/v$version:$ref" ||
    fail "Cannot fetch the release tag v$version from $2."
release=$(git rev-parse --verify --quiet "$ref^{commit}") || fail "Cannot read the release tag v$version."
expected=$(git rev-parse --verify --quiet "$release:$folder") || fail "The release v$version has no $folder/."

if [ "$actual" != "$expected" ]; then
    echo "$folder/ differs from the release v$version. Replace the whole folder with the released one; do not edit it."
    echo 'Changed files (A added, D removed, M modified):'
    git diff --no-renames --name-status "$expected" "$actual" | sed 's/^/  /'
    exit 1
fi
echo "$folder/ matches the release v$version."
