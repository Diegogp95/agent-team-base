# Policies

Each rule lives in one document; everything else links to it. Policies change only through an approved pull request.

| Policy | Covers | Applies to |
| --- | --- | --- |
| [Orchestration](orchestration.md) | Task records, planning, assignment and review | orchestrator, researcher |
| [Pull requests](pull-requests.md) | Branches, commits, reviews and merges | github, and everyone who delivers work |
| [Architecture](architecture.md) | Documentation, ports, contracts and decisions | architecture |
| [Agents](agents.md) | Agents, ownership and modules | agent-manager |
| [Modules](modules.md) | Work inside a module | Module specialists |

## Rules for everyone

- Each path has one owner, defined in `.claude/ownership.json`. An agent writes only to its own paths.
- Only the orchestrator assigns work. Other agents do not call each other.
- A person approves changes to agents, policies, architecture, contracts, ports and CI.
- Everything in the repository is in English.
- Credentials never enter the repository.

## How ownership is enforced

1. A `PreToolUse` hook blocks edits outside the agent's paths. It does not see files written through shell commands.
2. The `ownership` check compares every file in a pull request with the paths of the agent that declares it. It uses the rules on the base branch.
3. `CODEOWNERS` and branch protection require a person's approval on critical paths.
