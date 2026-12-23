#!/bin/sh
# SessionStart and SubagentStart hook for Linux and macOS: adds the plugin's common rules, rules/common.md,
# to the context of every session and subagent. Usage: sh session-rules.sh <hook event name>.
# It prints the hook's JSON answer. session-rules.ps1 is the Windows version; keep both equal.
LC_ALL=C; export LC_ALL
fail() { printf 'Agent team rules not loaded: %s\n' "$1" >&2; exit 1; }

case $1 in SessionStart | SubagentStart) ;; *) fail "unknown hook event '$1'." ;; esac
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || fail 'the script cannot find its folder.'
rules=${here%/*}/rules/common.md
[ -f "$rules" ] || fail "'$rules' is missing."

awk -v event="$1" '
    function escape(s,   out, i, c) {
        out = ""
        for (i = 1; i <= length(s); i++) {
            c = substr(s, i, 1)
            if (c == "\\") c = "\\\\"; else if (c == "\"") c = "\\\""; else if (c == "\t") c = "\\t"
            out = out c
        }
        return out
    }
    { sub(/\r$/, ""); text = text escape($0) "\\n" }
    END { printf "{\"hookSpecificOutput\":{\"hookEventName\":\"%s\",\"additionalContext\":\"%s\"}}\n", event, text }
' "$rules" || fail 'the rules cannot be read.'
