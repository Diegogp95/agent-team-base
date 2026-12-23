# Changelog

Versions of the base. Each version also needs a migration note for projects created from an earlier one.

## 0.1.0

- Agents: orchestrator, github, researcher, architecture, agent-manager and an example module specialist.
- Policies, ownership map, write guard hook and pull request ownership check.
- Orchestration policy: size tasks as the largest coherent piece one owner can deliver in one pull request, split only when the owner or a port changes or a person must decide, and give an agent all its steps in one assignment.
- Decision 0003: each project commits the plugin at `.claude/skills/agent-team/` instead of installing it per person. It supersedes decision 0002.
- Task tracker: `agent-team.json` names it in `tracker`, either `{ "type": "github" }` or `{ "type": "jira", "project": "PROJ" }`. Pull requests reference the task as `#<issue>` or `<KEY>-<n>`.
- License: MIT.
- Migration: none, first version.
