# Living specification

The summary of the work on agent-team-base and the decisions taken. It is not a task list: task status lives only in the tracker, GitHub Issues. How the repository is built is in the [architecture overview](README.md).

`agent-team:architecture` keeps this document. The orchestrator decides what changes and assigns the update, as [decision 0005](decisions/0005-keep-the-living-specification-in-the-repository.md) says. This repository also keeps a Claude Doc, as its own choice.

## Purpose

Give any existing project a team of Claude Code agents that work safely in its repository: each agent has a role and owns specific paths, follows written rules, and delivers every change through a pull request that a person approves.

## Scope

- In: the `agent-team` plugin (base agents, common rules, orchestration method, workflow skills, write guard, rules hook and validator), the pull request check that projects call, and the instructions to add the team to a project and update it.
- Out: what belongs to each project, such as its module specialists, ownership map, policies and orchestrator's agent list. This repository keeps its own as an example.
- Planned: a setup skill, `/start-agent-team`, to add the team to a project automatically.

## Summary of the work

- **Ownership.** Every path has one owner in `.claude/ownership.json`. A hook blocks edits outside the agent's paths as they happen, and a pull request check covers what the hook misses, such as files written through shell commands. Both run without installing a runtime: PowerShell on Windows, `sh` and `awk` elsewhere.
- **Distribution.** Projects commit the plugin at `.claude/skills/agent-team/` instead of installing it, so a fresh clone is protected once its workspace is trusted. Only that folder is distributed. A release is the tag `v<version>` of this repository, and a project moves to a new one with a pull request that replaces the folder.
- **Rules.** The common working rules and the orchestrator's method live in the plugin and reach every session and subagent through a hook. Projects may tighten them, never relax them, and keep only their own rules in their files.
- **Work flow.** The orchestrator records tasks in the tracker named in `agent-team.json`, sizes each as the largest coherent piece one owner can deliver in one pull request, and reviews results. Workflow skills hold the repeated steps: recording a task, opening a pull request and reviewing a result.
- **Identity.** Commits stay authored by the person who runs the session. A separate GitHub account, `AGENT_GITHUB_LOGIN`, pushes, opens pull requests and merges; only it may declare an agent in a pull request.
- **Pull request check.** It judges each pull request with the ownership map on the base branch. Projects call it as a reusable workflow, which also compares the plugin folder's git tree hash with the released one, so an edited copy is detected.
- **Reports.** The `agent-team:create-reports` skill writes a technical and a product report with their decks, in a git-ignored folder.

## Decisions

| Decision | Summary |
| --- | --- |
| [0001](decisions/0001-enforce-path-ownership.md) | Enforce path ownership with a hook and a CI check. |
| [0002](decisions/0002-distribute-as-a-plugin.md) | Distribute the shared parts as an installed plugin. Superseded by 0003. |
| [0003](decisions/0003-commit-the-plugin-in-each-project.md) | Commit the plugin in each project; the tree hash check detects edits. |
| [0004](decisions/0004-move-common-rules-into-the-plugin.md) | Move the common rules and the orchestrator's method into the plugin. |
| [0005](decisions/0005-keep-the-living-specification-in-the-repository.md) | Keep the living specification in each project's repository, separate from the architecture overview. |
| [Pull request policy](../policies/pull-requests.md#base-branch) | Every pull request targets `main`; no stacked pull requests. |
| [Pull request policy](../policies/pull-requests.md#ownership-map-changes) | A change to the ownership map goes in its own pull request, merged before the work that needs it. |
| [Policies](../policies/README.md#rules-for-everyone) | Everything in this repository is in English. |

## Open questions

- Sessions on Linux and macOS have not been tested with Claude Code itself; CI runs only the scripts there.
- The interactive workspace trust prompt has not been tested.
- The Jira tracker has a setting but no agent yet.
- What a project's setup does before its ownership map exists, since the guard blocks every edit without one.
