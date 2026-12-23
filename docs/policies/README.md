# Policies

Each rule lives in one document; everything else links to it. Policies change only through an approved pull request.

| Policy | Covers | Applies to |
| --- | --- | --- |
| [Orchestration](orchestration.md) | Task records, planning, assignment and review | orchestrator, `agent-team:researcher` |
| [Pull requests](pull-requests.md) | Branches, commits, reviews and merges | `agent-team:github`, and everyone who delivers work |
| [Architecture](architecture.md) | Documentation, ports, contracts and decisions | `agent-team:architecture` |
| [Agents](agents.md) | Agents, ownership and modules | `agent-team:agent-manager` |
| [Modules](modules.md) | Work inside a module | Module specialists |

The base agents come from the `agent-team` plugin in `.claude/skills/agent-team/` and are named `agent-team:<name>`. The orchestrator and the module specialists belong to the project and have no prefix. [Decision 0004](../architecture/decisions/0004-move-common-rules-into-the-plugin.md) moves the common rules and the orchestrator's method into the plugin; until that move is done, they stay here and in `CLAUDE.md`.

## Rules for everyone

- Each path has one owner, defined in `.claude/ownership.json`. An agent writes only to its own paths.
- Only the orchestrator assigns work. Other agents do not call each other.
- A person approves changes to agents, policies, architecture, contracts, ports and CI.
- Everything in the repository is in English.
- Credentials never enter the repository.

## How ownership is enforced

1. The plugin's `PreToolUse` hook, defined in `.claude/skills/agent-team/hooks/hooks.json`, runs `guard-write.ps1` on Windows or `guard-write.sh` elsewhere and blocks edits outside the agent's paths. It does not see files written through shell commands. A session has no guard until the plugin is loaded; in a workspace that is not trusted, the plugin does not load.
2. The `ownership` check compares every file in a pull request with the paths of the agent that declares it. It uses the rules on the base branch.
3. `CODEOWNERS` and branch protection require a person's approval on critical paths.
