# Policies

Each rule lives in one document; everything else links to it. Policies change only through an approved pull request.

| Policy | Covers | Applies to |
| --- | --- | --- |
| [Orchestration](../../.claude/skills/agent-team/rules/orchestration.md), from the plugin | Task records, planning, assignment and review | orchestrator, `agent-team:researcher`, `agent-team:github` |
| [Pull requests](pull-requests.md) | Branches, commits, reviews and merges | `agent-team:github`, and everyone who delivers work |
| [Architecture](architecture.md) | Documentation, ports, contracts and decisions | `agent-team:architecture` |
| [Agents](agents.md) | Agents, ownership and modules | `agent-team:agent-manager` |
| [Modules](modules.md) | Work inside a module | Module specialists |

The base agents come from the `agent-team` plugin in `.claude/skills/agent-team/` and are named `agent-team:<name>`. The orchestrator and the module specialists belong to the project and have no prefix. Following [decision 0004](../architecture/decisions/0004-move-common-rules-into-the-plugin.md), the plugin holds the [common rules](../../.claude/skills/agent-team/rules/common.md) and the [orchestration method](../../.claude/skills/agent-team/rules/orchestration.md). The policies here add only what belongs to this repository.

## Rules for everyone

Every agent follows the plugin's [common rules](../../.claude/skills/agent-team/rules/common.md). This repository adds:

- A person also approves changes to architecture, contracts and ports.
- Everything in the repository is in English.

## How ownership is enforced

1. The plugin's `PreToolUse` hook, defined in `.claude/skills/agent-team/hooks/hooks.json`, runs `guard-write.ps1` on Windows or `guard-write.sh` elsewhere and blocks edits outside the agent's paths. It does not see files written through shell commands. A session has no guard until the plugin is loaded; in a workspace that is not trusted, the plugin does not load.
2. The `ownership` check compares every file in a pull request with the paths of the agent that declares it. It uses the rules on the base branch. In a project, the [reusable workflow](../architecture/README.md#the-pull-request-check-in-a-project) runs it and also fails if `.claude/skills/agent-team/` differs from its release.
3. `CODEOWNERS` and branch protection require a person's approval on critical paths.

The same plugin's `SessionStart` and `SubagentStart` hooks, in the same `hooks.json`, add the common rules to every session and subagent, so each agent knows the ownership rules before it writes. They also load only with the plugin.
