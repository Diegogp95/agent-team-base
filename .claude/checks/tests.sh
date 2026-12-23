#!/bin/sh
# Tests the plugin's guard-write.sh with the shared guard cases, the hook command, and the pull request check.
# Linux and macOS version; tests.ps1 is the Windows version. These tests are not distributed with the plugin.
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
plugin=$here/../skills/agent-team
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
root=$(CDPATH='' cd -P -- "$tmp" && pwd -P)/repo
failed=0
expect() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1 (expected $2, got $3)"; failed=1; fi; }

mkdir -p "$root/.git" "$root/.claude/checks" "$root/.claude/skills" "$root/src/demo" "$root/docs"
cp -R "$plugin" "$root/.claude/skills/agent-team"
cp "$here/check-pr.sh" "$root/.claude/checks/"
cp "$here/test-ownership.json" "$root/.claude/ownership.json"
wt=$root/.claude/worktrees/wt
mkdir -p "$wt/.claude" "$wt/src/demo" "$root/.claude/worktrees/nomap"
echo 'gitdir: /nowhere' > "$wt/.git"
echo 'gitdir: /nowhere' > "$root/.claude/worktrees/nomap/.git"
cp "$here/test-worktree-ownership.json" "$wt/.claude/ownership.json"
guard=$root/.claude/skills/agent-team/scripts/guard-write.sh

ln -s ../../docs "$root/src/demo/link"
tab=$(printf '\t')
while IFS=$tab read -r system expected name json; do
    case $system in all | unix) ;; *) continue ;; esac
    printf '%s' "$json" | sed "s|@ROOT@|$root|g" | sh "$guard" 2>/dev/null
    expect "guard: $name" "$expected" $?
done < "$here/guard-cases.tsv"
rm -rf "$root/src/demo/link"

# The command registered in hooks.json, as Claude Code runs it. On Git Bash it runs the Windows guard.
printf '%s\n' 'BEGIN { if (!json_file(ARGV[1])) exit 1; print JV["hooks|PreToolUse|1|hooks|1|command"]; exit }' > "$tmp/command.awk"
command=$(awk -f "$plugin/scripts/json.awk" -f "$tmp/command.awk" "$plugin/hooks/hooks.json")
native=$root; if command -v cygpath > /dev/null 2>&1; then native=$(cygpath -m "$root"); fi
hook() { # name, expected code, plugin folder, file path
    printf '{"cwd":"%s","agent_type":"demo","tool_input":{"file_path":"%s"}}' "$native" "$4" |
        CLAUDE_PLUGIN_ROOT=$3 sh -c "$command" > /dev/null 2>&1
    expect "hook: $1" "$2" $?
}
hook 'own module' 0 "$root/.claude/skills/agent-team" src/demo/a.cs
hook 'path of another agent' 2 "$root/.claude/skills/agent-team" docs/a.md
hook 'missing guard script' 2 "$tmp/missing" src/demo/a.cs
rm -rf "$root/.git" "$root/.claude/worktrees"

run_git() { git -C "$root" -c user.name=test -c user.email=test@example.invalid -c core.autocrlf=false -c commit.gpgsign=false "$@" > /dev/null 2>&1; }
branch() { # name, files
    name=$1; shift
    run_git checkout -b "$name" main
    for file; do mkdir -p "$(dirname "$root/$file")"; echo x > "$root/$file"; done
    run_git add -A; run_git commit -m "$name"
}
run_git init -b main; run_git add -A; run_git commit -m base
branch own "src/demo/$(printf '\303\261') a.cs" 'docs/reports/week.md'
branch mixed 'src/demo/a.cs' 'docs/a.md'
pr() { # name, expected code, branch, body, author, agent login
    (cd "$root" && PR_BODY=$4 PR_AUTHOR=$5 AGENT_GITHUB_LOGIN=$6 sh .claude/checks/check-pr.sh main "$3" > /dev/null 2>&1)
    expect "pr: $1" "$2" $?
}
pr 'own files' 0 own "$(printf 'Agent: demo@1.0.0\r\nTask: A-1')" bot bot
pr 'file of another agent' 1 mixed 'Agent: demo@1.0.0' bot bot
pr 'unknown agent' 1 own 'Agent: nobody@1.0.0' bot bot
pr 'no agent' 1 own 'Nothing here' bot bot
pr 'two agents' 1 own "$(printf 'Agent: demo@1.0.0\nAgent: human')" ana bot
pr 'person' 0 mixed 'Agent: human' ana bot
pr 'agent account posing as a person' 1 mixed 'Agent: human' Bot bot
pr 'person without the agent login set' 1 mixed 'Agent: human' ana ''
pr 'missing branch' 1 nowhere 'Agent: demo@1.0.0' bot bot

if [ $failed -eq 0 ]; then echo 'All tests passed.'; else echo 'Some tests failed.'; fi
exit $failed
