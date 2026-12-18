#!/bin/sh
# PreToolUse hook for Linux and macOS: blocks edits outside the paths the current agent owns.
# Any failure blocks the edit (exit code 2). guard-write.ps1 is the Windows version; keep both equal.
LC_ALL=C; export LC_ALL
block() { printf 'Write blocked: %s Report it instead of working around it.\n' "$1" >&2; exit 2; }

here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || block 'The guard cannot find its folder.'
root=$(CDPATH='' cd -P -- "$here/../.." && pwd -P) || block 'The guard cannot find the repository.'
fields=$(awk -f "$here/json.awk" -f "$here/hook-fields.awk") || block 'The hook input cannot be read.'
agent=$(printf '%s\n' "$fields" | sed -n 1p)
target=$(printf '%s\n' "$fields" | sed -n 2p)
cwd=$(printf '%s\n' "$fields" | sed -n 3p)
[ -n "$agent" ] || block 'The hook did not receive an agent name. Start the session with --agent <name>.'
[ -n "$target" ] || block 'The hook did not receive a file path.'

ignore_case=0; [ "$(uname -s)" != Darwin ] || ignore_case=1
case $target in /*) ;; *) target=${cwd:-$root}/$target ;; esac

# Resolve "." and "..", then the links in the folders that already exist.
target=$(printf '%s\n' "$target" | awk -F/ '{
    for (i = 1; i <= NF; i++) { if ($i == "" || $i == ".") continue; if ($i == "..") { if (n) n--; continue } p[++n] = $i }
    for (i = 1; i <= n; i++) out = out "/" p[i]; print out }')
[ ! -L "$target" ] || block "'$target' is a symbolic link."
folder=${target%/*}; rest=${target##*/}
while [ -n "$folder" ] && [ ! -d "$folder" ]; do rest=${folder##*/}/$rest; folder=${folder%/*}; done
folder=$(CDPATH='' cd -P -- "${folder:-/}" && pwd -P) || block "'$target' cannot be resolved."
full=${folder%/}/$rest
case $full in "$root"/*) path=${full#"$root"/} ;; *) block "'$target' is outside the repository." ;; esac

problem=$(printf '%s\n' "$path" | MAP="$root/.claude/ownership.json" AGENT="$agent" IGNORE_CASE=$ignore_case \
    awk -f "$here/json.awk" -f "$here/ownership.awk") || block "${problem:-The ownership check failed.}"
exit 0
