# 0002: Distribute the shared parts as a plugin

Superseded by [0003](0003-commit-the-plugin-in-each-project.md). Kept as it was decided.

## Context

This repository is a complement added to existing projects, not a template to clone. This replaces the earlier plan of copying everything from a template.

Copying everything protects every clone immediately, but each update becomes a merge in every project. A plugin alone cannot hold what differs per project.

## Decision

Split the agent team by what is shared and what belongs to each project.

| Part | Where it lives | Contents |
| --- | --- | --- |
| Shared | Versioned plugin, published from this repository | Base agents (`architecture`, `agent-manager`, `github` and later Jira), the write guard hook, the validator, the common skills and the init templates |
| Project | Each project's repository | Orchestrator, module specialists, ownership map, policies, `CODEOWNERS` and settings |
| Pull request check | Reusable workflow in this repository | Each project calls it at a pinned version. It judges changes by the ownership map on the project's base branch |

- An init skill, `/agent-team:init`, creates the project files without overwriting existing ones.
- The orchestrator lives in the project because its `Agent(...)` list names that project's specialists.
- A small hook committed in each project blocks edits when the plugin is missing and explains how to install it.

## What is distributed

Only the contents of the plugin folder are distributed. Everything else stays in this repository, so a new file is never distributed by accident. Projects call the reusable pull request workflow from here; they do not copy it.

| Distributed | Stays here |
| --- | --- |
| Base agents | This repository's decisions and documentation |
| Write guard and validator | Tests and test data of the checks |
| Common skills | `CLAUDE.md`, `.gitignore`, README and changelog |
| Templates used by `/agent-team:init` | This repository's own `CODEOWNERS`, ownership map, settings, contracts and example module |

- A file can exist in both forms. This repository's `CODEOWNERS` names its owner; the template has no names, and init fills them in for each project.
- Templates never contain this repository's names or data.
- Init does not modify a project's existing `CLAUDE.md` or `.gitignore`.

## Consequences

- Updating the shared parts means moving to a new version, not merging files in every project.
- Each person installs the plugin once per project. Without it, a session starts as a normal one, with no guard and no message. The project hook is meant to close that gap. The pull request check does not depend on the plugin, so it should still protect `main`.
- Plugin agents are named `agent-team:<name>`; project agents have no prefix. The guard, the ownership map and the orchestrator's list must handle both.
- The checks, the validator, the README and this repository's layout change in later pull requests. Until then, the README still describes a template.
- The tests now sit next to the checks in `.claude/checks/`. They must be separated when the plugin folder is created, so that they are not distributed.
- Still to be designed: what the guard does in a project without an ownership map. Init needs this because it writes the map last.

[Decision 0001](0001-enforce-path-ownership.md) still applies: a hook checks edits and a CI check covers what the hook misses. This decision changes where they live.

## Evidence and open checks

Tested on 2026-12-18 with Claude Code 2.1.352 on Windows, in short non-interactive sessions with simplified agents.

Confirmed:

- The hook receives the agent names.
- A project setting starts the session as the orchestrator.
- The plugin hook reads the project's ownership map. It allowed a specialist in its module and blocked it outside.
- A project orchestrator can call both plugin and project agents.

Not confirmed:

- Init creating `.claude/ownership.json`. Claude Code asked for permission and nobody could answer.
- The project hook for a missing plugin.
- A real installation and version pinning.
- Linux and macOS.
- The reusable workflow, which is based on documentation only.

Sources: [Claude Code plugins](https://code.claude.com/docs/en/plugins/org) and [GitHub reusable workflows](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows).
