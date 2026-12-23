# Agent policy

## Definitions

- Each project agent is one file in `.claude/agents/`. Its name matches the file name.
- The base agents are files in `.claude/skills/agent-team/agents/`, inside the plugin. Their name is the file name with the plugin prefix, such as `agent-team:github`. Projects do not edit them.
- The frontmatter holds its name, version, layer, tools, model, effort and policy. The body holds the remaining properties.
- The paths an agent owns are only in `.claude/ownership.json`.
- Only the orchestrator has the `Agent` tool, and it lists every other agent.
- Agents get only the tools they need.

## Versions

- Every change to an agent raises its version and adds a line to its change log.
- Major: its role or paths change. Minor: it gains or loses a capability. Patch: wording.

## Adding a module

1. `agent-team:agent-manager` copies `.claude/templates/module-specialist.md` to `.claude/agents/<module>.md`.
2. It adds the module's three paths to the ownership map and the agent to the orchestrator's `Agent(...)` list.
3. A person approves and merges that pull request.
4. The specialist starts work in the next pull request, as the rule for [ownership map changes](pull-requests.md#ownership-map-changes) says.

## Retiring an agent

Assign its paths to another agent in the same pull request that removes it.
