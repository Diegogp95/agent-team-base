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
- Workflow skills (#31): the `agent-team` plugin ships `agent-team:open-pull-request`, `agent-team:record-task` and `agent-team:review-result`. `agent-team:github` 2.3.0 gains the `Skill` tool; orchestrator 1.3.3. The validator checks that each skill folder has a `SKILL.md` with a matching name and a description. `tests.sh` tries native symlinks on Git Bash and skips that case only where they cannot be made.
- Reports skill (#33): `agent-team:create-reports` writes a technical and a product report, each with a `.pptx` deck, in the git-ignored `docs/reports/`. They cover progress, pending work, stability (stable, not stable or unknown), and the steps and migration notes for a new version. The language comes from an argument, then `reportLanguage` in `agent-team.json`, then English. `agent-team:github` gathers the data with read-only `gh` commands, and `agent-team:architecture` 1.1.0 writes the reports. Only the decks need Node.js 18 or later, with `pptxgenjs` installed outside the repository.
- Pull requests always target `main`: the pull request policy's "Base branch" section replaces the stacked pull request rule.
- Migration: none, first version.
