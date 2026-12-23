# 0003: Commit the plugin in each project

Supersedes [0002](0002-distribute-as-a-plugin.md).

## Context

[Decision 0002](0002-distribute-as-a-plugin.md) planned a plugin that each person installs once per project. An experiment showed that this leaves new clones unprotected and makes every person responsible for updates. Claude Code also loads a plugin that is committed inside the project, so the shared parts can travel with the repository instead.

## Decision

Each project commits the plugin at `.claude/skills/agent-team/`, with its manifest in `.claude-plugin/plugin.json` inside that folder. Nobody installs it.

- Only `.claude/skills/agent-team/` is distributed. This repository's own files stay here: its decisions, tests and test data, `CLAUDE.md`, changelog, README, workflows and configuration.
- A release reaches a project as a pull request that replaces that folder. The project chooses when to merge it.
- The pull request check compares the folder's git tree hash with the hash of the released version named in the project's `agent-team.json`. Any edit to the folder fails the check.
- The write guard takes its root from the nearest `.git` above the hook's `cwd`, not from `CLAUDE_PROJECT_DIR`, so it reads the ownership map of the worktree it runs in. It stays fail-closed: if it cannot find a root or a map, it blocks the edit.

The split between shared and project parts in 0002 still holds: base agents, the guard, the validator, common skills and init templates are shared; the orchestrator, module specialists, ownership map, policies, `CODEOWNERS` and settings belong to each project. [Decision 0001](0001-enforce-path-ownership.md) still applies.

## Consequences

- A fresh clone is protected as soon as the workspace is trusted, and everyone runs the version committed on the branch.
- The plugin loads only in a trusted workspace. In an untrusted one nothing loads and nothing warns. The pull request check still protects `main`.
- An installed plugin with the same name takes precedence and the committed copy is skipped. Projects must not install `agent-team` per person.
- An edited copy can silently disable the guard. The tree hash check is what catches it.
- Every release means one pull request per project.
- Linux and macOS are still to be tested.

## Evidence

Tested with Claude Code 2.1.352 on Windows, using a local stub server that plays scripted tool calls. It tests how Claude Code loads plugins and runs hooks, not model behaviour.

Installed plugin:

- A fresh clone with nothing installed loaded no plugin agent, and a project agent wrote anywhere unguarded. The warning appeared only from the second session.
- `plugin update` reported "already at latest version" until `marketplace update` was run.
- Pinning to a commit worked, but each person still had to update.

Committed plugin at `.claude/skills/agent-team/` with `.claude-plugin/plugin.json`:

- Agents, skill and hook loaded with no install step once the workspace was trusted. Untrusted, nothing loaded and no error appeared.
- The version is the committed one.
- An edited copy silently disabled the guard. Comparing the git tree hash of the folder with the released one detects edits.
- An installed plugin with the same name takes precedence and the committed copy is skipped.

Worktrees:

- The hook receives `CLAUDE_PROJECT_DIR` as the main checkout, while `cwd` and the file path are inside `.claude/worktrees/agent-<id>/`.
- A guard rooted at `CLAUDE_PROJECT_DIR` blocks even owned paths. Rooted at the nearest `.git` above `cwd`, it works and reads the worktree's own ownership map.

Not tested: Linux, macOS, and the interactive trust and install prompts.
