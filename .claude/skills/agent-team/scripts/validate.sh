#!/bin/sh
# Checks that a project's agents, ownership map and settings agree with each other and with this plugin.
# Usage: sh validate.sh [project root]. Without a root, it uses the nearest folder with a .git entry
# above the current directory. Linux and macOS version; validate.ps1 is the Windows version. Keep both equal.
LC_ALL=C; export LC_ALL
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
plugin=${here%/*}
if [ $# -gt 0 ]; then
    root=$(CDPATH='' cd -P -- "$1" && pwd -P) || { echo "The project root '$1' does not exist."; exit 1; }
else
    root=$(pwd -P)
    until [ -e "${root:-/}/.git" ]; do
        [ -n "$root" ] || { echo 'There is no repository above the current directory.'; exit 1; }
        root=${root%/*}
    done
fi
cd "${root:-/}" || exit 1
status=0

# Project agents keep their name; plugin agents are called <plugin>:<name>.
set --
for file in .claude/agents/*.md "$plugin"/agents/*.md; do [ ! -f "$file" ] || set -- "$@" "$file"; done
ROOT=. PLUGIN="$plugin" awk -f "$here/json.awk" -f "$here/validate.awk" "$@" < /dev/null || status=1

list=$(mktemp) || exit 1
trap 'rm -f "$list"' EXIT
git ls-files -z --cached --others --exclude-standard > "$list" || { echo 'git ls-files failed.'; status=1; }
tr '\n\0' '\001\n' < "$list" | MAP=.claude/ownership.json AGENT='' IGNORE_CASE=0 \
    awk -f "$here/json.awk" -f "$here/ownership.awk" || status=1

# The plugin runs the write guard and loads the common rules. A second copy of the guard in the settings would run it twice.
grep -q 'guard-write' "$plugin/hooks/hooks.json" 2>/dev/null || { echo 'plugin: hooks/hooks.json does not run the write guard.'; status=1; }
grep -q 'session-rules' "$plugin/hooks/hooks.json" 2>/dev/null || { echo 'plugin: hooks/hooks.json does not load the common rules.'; status=1; }
[ -f "$plugin/rules/common.md" ] || { echo 'plugin: rules/common.md is missing.'; status=1; }

# Plugin skills: skills/<name>/SKILL.md, whose frontmatter has a name equal to the folder and a description.
for dir in "$plugin"/skills/*; do
    [ -d "$dir" ] || continue
    skill=${dir##*/}
    if [ ! -f "$dir/SKILL.md" ]; then echo "plugin: skills/$skill/SKILL.md is missing."; status=1; continue; fi
    awk -v skill="$skill" '{ sub(/\r$/, "") }
        NR == 1 { if ($0 != "---") exit; next }
        $0 == "---" { closed = 1; exit }
        /^name:/ { name = $0; sub(/^name:[ \t]*/, "", name); sub(/[ \t]+$/, "", name) }
        /^description:[ \t]*[^ \t]/ { described = 1 }
        END {
            id = "plugin: skills/" skill "/SKILL.md"
            if (!closed) { print id ": missing frontmatter."; exit 1 }
            if (name != skill) print id ": \047name\047 must match the folder name."
            if (!described) print id ": missing field \047description\047."
            exit !(name == skill && described)
        }' "$dir/SKILL.md" || status=1
done
if grep -q 'guard-write' .claude/settings.json 2>/dev/null; then echo 'settings: the write guard runs from the plugin; remove it from .claude/settings.json.'; status=1; fi

if grep -q '@<owner>' .github/CODEOWNERS 2>/dev/null; then echo 'WARNING: .github/CODEOWNERS still has the @<owner> placeholder.'; fi
[ $status -eq 0 ] && echo 'Valid.'
exit $status
