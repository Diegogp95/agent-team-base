# Changelog

Versions of the base. Each version also needs a migration note for projects created from an earlier one.

## 0.1.0

- Agents: orchestrator, `agent-team:github`, `agent-team:researcher`, `agent-team:architecture`, `agent-team:agent-manager` and an example module specialist.
- Policies, ownership map, write guard hook and pull request ownership check.
- Orchestration policy: size tasks as the largest coherent piece one owner can deliver in one pull request, split only when the owner or a port changes or a person must decide, and give an agent all its steps in one assignment.
- Decision 0003: each project commits the plugin at `.claude/skills/agent-team/` instead of installing it per person. It supersedes decision 0002.
- Task tracker: `agent-team.json` names it in `tracker`, either `{ "type": "github" }` or `{ "type": "jira", "project": "PROJ" }`. Pull requests reference the task as `#<issue>` or `<KEY>-<n>`.
- License: MIT.
- Decision 0004: the common working rules and the orchestrator's method move into the `agent-team` plugin; each project keeps its module specialists, ownership map, tracker setting and project-specific policies. The move itself is done under issue #20.
- Documentation: policies and the README name the base agents by their plugin names, `agent-team:github`, `agent-team:architecture`, `agent-team:agent-manager` and `agent-team:researcher`, and describe the write guard as the plugin's hook in `.claude/skills/agent-team/hooks/hooks.json`. A session has no guard until the plugin is loaded.
- `agent-team:github` 2.2.0: before every write to GitHub, it gets the credential of the account in `AGENT_GITHUB_LOGIN` from `gh` for that one command, checks that the login matches and stops otherwise. Which `gh` account is active does not matter, and the token is never shown or saved. Commits stay authored by the person; merges use a merge commit.
- Pull request check: `check-pr.sh` requires `AGENT_GITHUB_LOGIN`. A pull request that declares an agent fails unless the account in `AGENT_GITHUB_LOGIN` opened it, and that account cannot declare `Agent: human`.
- Common rules and orchestration method (decision 0004, #20): the `agent-team` plugin ships `rules/common.md`, added to every session and subagent by a `SessionStart` and `SubagentStart` hook, and `rules/orchestration.md`, the orchestrator's method. A project may tighten these rules but not relax them. `CLAUDE.md` keeps only this repository's rules, and `docs/policies/orchestration.md` is removed; the policies link to the plugin's rules. Orchestrator 1.3.2, `agent-team:github` 2.2.1 and `agent-team:researcher` 1.0.2 follow the plugin method. The validator requires the rules hook.
- Migration: none, first version.
