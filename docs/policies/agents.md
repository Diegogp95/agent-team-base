# Agent policy

## Definitions

- Each agent is one file in `.claude/agents/`. Its name matches the file name.
- The frontmatter holds its name, version, layer, tools, model, effort and policy. The body holds the remaining properties.
- The paths an agent owns are only in `.claude/ownership.json`.
- Only the orchestrator has the `Agent` tool, and it lists every other agent.
- Agents get only the tools they need.

## Versions

- Every change to an agent raises its version and adds a line to its change log.
- Major: its role or paths change. Minor: it gains or loses a capability. Patch: wording.

## Adding a module

1. agent-manager copies `.claude/templates/module-specialist.md` to `.claude/agents/<module>.md`.
2. It adds the module's three paths to the ownership map and the agent to the orchestrator's `Agent(...)` list.
3. A person approves and merges that pull request.
4. The specialist starts work in the next pull request, because the `ownership` check uses the rules on `main`.

## Retiring an agent

Assign its paths to another agent in the same pull request that removes it.
