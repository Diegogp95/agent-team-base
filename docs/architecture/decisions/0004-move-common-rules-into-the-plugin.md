# 0004: Move the common rules and the orchestrator's method into the plugin

Carried out under issue #20 in pull request #28, which resolved the open questions below except the living specification (question 7), deferred to issue #27. Kept as it was decided.

## Context

[Decision 0003](0003-commit-the-plugin-in-each-project.md) put the shared parts of the agent team in the committed plugin at `.claude/skills/agent-team/`: the base agents, the write guard and the validator. The rules those agents follow did not move. They are still in each project:

- `CLAUDE.md` holds working rules that apply to any project: write only to owned paths, never write through shell commands to get around a blocked edit, follow and link the policies, keep credentials out, and report what was done and verified.
- `docs/policies/orchestration.md` describes how the orchestrator records, plans, runs, assigns and reviews tasks. Almost none of it depends on the project.
- `.claude/agents/orchestrator.md` repeats parts of that method in its Autonomy and Verification sections.

Every project would have to copy these files and keep them in step with each plugin release by hand. A plugin release could change how the base agents work while the project's rules still describe the old behaviour.

## Decision

The common working rules and the orchestrator's method move into the `agent-team` plugin. Each project keeps only what is specific to it.

| Part | Where it lives | Contents |
| --- | --- | --- |
| Common rules | Plugin, `.claude/skills/agent-team/` | The generic rules now in `CLAUDE.md` |
| Orchestrator's method | Plugin, `.claude/skills/agent-team/` | The generic parts of `orchestration.md` and of the orchestrator agent: recording tasks, the tracker table, planning and task size, running a task, assigning and reviewing |
| Project | Each project's repository | Module specialists, the ownership map, the `tracker` setting in `agent-team.json`, project-specific policies and the orchestrator's `Agent(...)` list |

- The orchestrator agent stays in the project, as decided in [0002](0002-distribute-as-a-plugin.md), because its `Agent(...)` list names that project's specialists. Its method comes from the plugin.
- The plugin defines how each tracker type is used. The project only chooses one in `agent-team.json`.
- A project's `CLAUDE.md` keeps only rules that belong to that project.
- The move itself is done separately by the `agent-team:agent-manager` agent under issue #20, because it owns `.claude/` and `CLAUDE.md`. This decision changes no file under `.claude/` and does not change `CLAUDE.md`. Until the move lands, `CLAUDE.md` and `docs/policies/orchestration.md` remain the source of these rules.

## Alternatives considered

| Alternative | Consequences |
| --- | --- |
| Keep the rules in each project | Simple and fully editable, but each project drifts from the plugin, and every release needs a manual merge of `CLAUDE.md` and the policies. This is the cost [0002](0002-distribute-as-a-plugin.md) set out to avoid. |
| Copy the rules into each project with an init template | A new project starts correct, but later releases cannot update the copies, so the drift comes back after the first release. |
| Move every policy into the plugin | Nothing to maintain per project, but rules that differ per project, such as the architecture style or who approves merges, would be locked behind the tree hash check. Projects could not change them. |
| Move only the common rules and the orchestrator's method (chosen) | Generic rules update with the plugin and cannot drift. Projects keep control of what differs. The line between generic and project parts has to be drawn and kept. |

## Consequences

- A plugin release updates the common rules and the method together with the base agents that follow them.
- A project cannot edit the generic rules in place: the tree hash check from [0003](0003-commit-the-plugin-in-each-project.md) fails on any edit to the plugin folder. It changes them through a plugin release, or adds its own rules in its own files.
- Rules reach a session only when the plugin is loaded. In an untrusted workspace, the session has neither the guard nor the common rules.
- `docs/policies/orchestration.md` and the orchestrator agent shrink to what is specific to the project, or link to the plugin, once issue #20 lands.
- Agents and policies must link to the plugin's rules instead of copying them, following the existing rule that each rule lives in one document.

## Open questions

These need a decision before or during issue #20. They are not decided here.

1. **How the rules reach a session.** A plugin cannot provide a `CLAUDE.md`. The options include a skill in the plugin, the bodies of the plugin's agents, or a hook that adds context at session start. Each one loads at a different time and reaches different agents.
2. **The `policy` field of the base agents.** The plugin's agents point to `docs/policies/*.md` in the project, and the validator resolves that path from the project root. If `orchestration.md` moves into the plugin, the researcher's `policy` field and the validator both need a way to point inside the plugin.
3. **"Write everything in English".** It is in `CLAUDE.md` and in the "Rules for everyone" of [the policies](../../policies/README.md). It may be a preference of this repository rather than a common rule.
4. **"Follow the policies in `docs/policies/`".** If part of the policies lives in the plugin, this rule must name both places, or the project's policies must link to the plugin's.
5. **"Rules for everyone" in [the policies](../../policies/README.md).** Ownership, "only the orchestrator assigns work" and "no credentials" look generic. The list of changes that need a person's approval may depend on the project.
6. **"Run a task" in `docs/policies/orchestration.md`.** It assumes `agent-team:github` creates branches and opens pull requests. That holds for projects hosted on GitHub, not for every project.
7. **The living specification.** The orchestrator keeps one through the Claude Docs connector. It is unclear whether that is part of the generic method or a choice of this project, and its connector tools are in the orchestrator's frontmatter, which stays in the project.
8. **The researcher guidance.** The orchestrator's Autonomy section says when to ask `agent-team:researcher`. Both agents are generic, so this likely moves, but it is written in the project's orchestrator file.
9. **The other policies.** `pull-requests.md` and `agents.md` are followed by base agents and are largely generic too, such as the branch name format, the description header and agent versioning. This decision covers only `orchestration.md` and `CLAUDE.md`.
10. **Overrides.** It is not decided what happens when a project rule contradicts a plugin rule, or whether a project may tighten or relax one.
