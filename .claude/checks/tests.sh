#!/bin/sh
# Tests the plugin's guard-write.sh with the shared guard cases, the hook commands for the guard and the common rules,
# the plugin's validator and the pull request check.
# Linux and macOS version; tests.ps1 is the Windows version. These tests are not distributed with the plugin.
here=$(CDPATH='' cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
plugin=$here/../skills/agent-team
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
root=$(CDPATH='' cd -P -- "$tmp" && pwd -P)/repo
failed=0
skipped=0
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

# Git Bash makes a real link only with Windows developer mode or administrator rights; otherwise ln copies or fails.
# There, and only there, the cases that need the link are skipped. Anywhere else a missing link is a failure.
links=yes
MSYS=winsymlinks:nativestrict ln -s ../../docs "$root/src/demo/link" 2>/dev/null
if [ ! -L "$root/src/demo/link" ]; then
    rm -rf "$root/src/demo/link"
    case $(uname -s) in
        MINGW* | MSYS* | CYGWIN*) links=no ;;
        *) expect 'guard: create a symbolic link for the link cases' 0 1 ;;
    esac
fi
tab=$(printf '\t')
while IFS=$tab read -r system expected name json; do
    case $system in all | unix) ;; *) continue ;; esac
    case $links$json in no*src/demo/link/*)
        echo "skip  guard: $name (this shell cannot create symbolic links; it runs on Linux and macOS)"
        skipped=$((skipped + 1)); continue ;;
    esac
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

# The commands that add the common rules at session and subagent start. On Git Bash they run the Windows script.
rules_hook() { # name, event, plugin folder, expected code
    printf '%s\n' "BEGIN { if (!json_file(ARGV[1])) exit 1; print JV[\"hooks|$2|1|hooks|1|command\"]; exit }" > "$tmp/command.awk"
    command=$(awk -f "$plugin/scripts/json.awk" -f "$tmp/command.awk" "$plugin/hooks/hooks.json")
    out=$(printf '{"hook_event_name":"%s"}' "$2" | CLAUDE_PLUGIN_ROOT=$3 sh -c "$command" 2> /dev/null)
    code=$?
    if [ "$4" = 0 ]; then
        case $out in *'"hookEventName":"'"$2"'"'*'"additionalContext":"# Agent team rules\n'*) ;; *) code="$code, unexpected output" ;; esac
    fi
    expect "rules hook: $1" "$4" "$code"
}
rules_hook 'session start' SessionStart "$root/.claude/skills/agent-team" 0
rules_hook 'subagent start' SubagentStart "$root/.claude/skills/agent-team" 0
sh "$root/.claude/skills/agent-team/scripts/session-rules.sh" Other > /dev/null 2>&1
expect 'rules hook: unknown event' 1 $?
rm "$root/.claude/skills/agent-team/rules/common.md"
rules_hook 'missing rules' SessionStart "$root/.claude/skills/agent-team" 1
rm -rf "$root/.git" "$root/.claude/worktrees"

# The plugin's validator, on fresh copies of the project in validate-fixture/.
fixture=$here/validate-fixture
project() { # number; sets p to a new project with the plugin, the fixture agents and a git repository
    p=$tmp/validate$1
    mkdir -p "$p/.claude/agents" "$p/.claude/skills" "$p/docs" "$p/src/demo"
    cp -R "$plugin" "$p/.claude/skills/agent-team"
    rm -rf "$p/.claude/skills/agent-team/agents"; mkdir "$p/.claude/skills/agent-team/agents"
    cp "$fixture/plugin-agents/"*.md "$p/.claude/skills/agent-team/agents/"
    cp "$fixture/agents/"*.md "$p/.claude/agents/"
    cp "$fixture/ownership.json" "$fixture/settings.json" "$p/.claude/"
    cp "$fixture/policy.md" "$p/docs/"
    echo x > "$p/src/demo/a.txt"
    git -C "$p" init -q
}
replace() { # file, old text, new text
    awk -v old="$2" -v new="$3" '{ out = ""; s = $0
        while ((i = index(s, old)) > 0) { out = out substr(s, 1, i - 1) new; s = substr(s, i + length(old)) }
        print out s }' "$1" > "$1.new" && mv "$1.new" "$1"
}
validate() { # name, expected code, folder to run from (default: pass the project root)
    if [ -n "$3" ]; then (cd "$3" && sh "$p/.claude/skills/agent-team/scripts/validate.sh") > /dev/null 2>&1
    else sh "$p/.claude/skills/agent-team/scripts/validate.sh" "$p" > /dev/null 2>&1; fi
    expect "validate: $1" "$2" $?
}
project 1; validate 'valid project' 0
project 2; validate 'run from a subfolder' 0 "$p/src/demo"
project 3; replace "$p/.claude/ownership.json" agent-team:base base; replace "$p/.claude/agents/orchestrator.md" agent-team:base base
validate 'plugin agent without its prefix' 1
project 4; replace "$p/.claude/agents/orchestrator.md" 'agent-team:base, ' ''; validate 'agent missing from the orchestrator' 1
project 5; cp "$fixture/plugin-agents/base.md" "$p/.claude/skills/agent-team/agents/other.md"; validate 'agent file without a map entry' 1
project 6; replace "$p/.claude/settings.json" '"orchestrator"' '"orchestrator", "hooks": "guard-write.sh"'; validate 'guard also in the settings' 1
project 7; rm "$p/.claude/skills/agent-team/hooks/hooks.json"; validate 'plugin without the guard hook' 1
project 8; echo x > "$p/src/a.txt"; validate 'file without an owner' 1
project 9; replace "$p/.claude/skills/agent-team/hooks/hooks.json" session-rules other; validate 'plugin without the rules hook' 1
project 10; rm "$p/.claude/skills/agent-team/rules/common.md"; validate 'plugin without the common rules' 1
project 11; replace "$p/.claude/skills/agent-team/agents/base.md" docs/policy.md .claude/skills/agent-team/rules/orchestration.md
validate 'policy inside the plugin' 0
project 12; replace "$p/.claude/skills/agent-team/agents/base.md" docs/policy.md docs/missing.md; validate 'missing policy' 1
skill=.claude/skills/agent-team/skills/review-result
project 13; replace "$p/$skill/SKILL.md" 'name: review-result' 'name: other'; validate 'skill name that does not match its folder' 1
project 14; replace "$p/$skill/SKILL.md" 'description: ' 'summary: '; validate 'skill without a description' 1
project 15; mkdir "$p/.claude/skills/agent-team/skills/empty"; validate 'skill folder without SKILL.md' 1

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
branch docs 'docs/b.md'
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
pr 'agent declared by the agent account' 0 own 'Agent: demo@1.0.0' bot bot
pr 'agent declared by the agent account in another case' 0 own 'Agent: demo@1.0.0' Bot bot
pr 'agent declared by another account' 1 own 'Agent: demo@1.0.0' ana bot
pr 'agent declared without the agent login set' 1 own 'Agent: demo@1.0.0' bot ''
pr 'missing branch' 1 nowhere 'Agent: demo@1.0.0' bot bot
pr 'plugin agent' 0 docs 'Agent: agent-team:architecture@1.0.1' bot bot
pr 'plugin agent without its prefix' 1 docs 'Agent: architecture@1.0.1' bot bot
pr 'plugin agent with another prefix' 1 docs 'Agent: other:architecture@1.0.1' bot bot
pr 'plugin agent with a partial name' 1 docs 'Agent: agent-team:arch@1.0.1' bot bot

[ $skipped -eq 0 ] || echo "$skipped skipped."
if [ $failed -eq 0 ]; then echo 'All tests passed.'; exit 0; fi
echo 'Some tests failed.'
exit 1
