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
- Migration: none, first version.
