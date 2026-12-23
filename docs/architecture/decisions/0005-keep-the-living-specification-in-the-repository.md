# 0005: Keep the living specification in the repository

## Context

The orchestration method keeps task status in the tracker and "the summary and the decisions" in a living specification, but it does not say where that document is. This repository keeps it in a Claude Doc, reached through connector tools listed in its own orchestrator; [decision 0004](0004-move-common-rules-into-the-plugin.md) left open whether that is part of the common method (question 7). A Claude Doc is outside the repository, needs a connector, and is not reviewed through pull requests.

This repository also needed an architecture overview, [`docs/architecture/README.md`](../README.md), which describes how the repository is built.

## Decision

In the common method, the living specification is a Markdown document in each project's repository, at `docs/architecture/architecture.md`, owned by `agent-team:architecture`.

- It holds the summary of the work and the decisions, not task status, which lives only in the tracker.
- Its sections are: purpose, scope, summary of the work, decisions, and open questions. [This repository's specification](../architecture.md) is the example.
- The orchestrator decides what changes and assigns the update to `agent-team:architecture`, like any other task.
- It is a separate document from the architecture overview, `docs/architecture/README.md`. The overview describes the components and must match the code; the specification follows the work and the decisions. Each links to the other.
- Keeping a Claude Doc as well is this repository's own choice, not part of the common method. The orchestrator maintains it through its connector tools.

## Alternatives considered

| Alternative | Consequences |
| --- | --- |
| One document: the overview is the specification | One file to keep, but it mixes a description that must match the code with a summary of plans and decisions that changes with the work, so neither can be checked on its own. |
| A Claude Doc in every project | Easy for people to read, but it needs the connector, sits outside the repository and its review, and agents without the connector cannot read it. |
| Two documents in the repository (chosen) | Each has one purpose and is reviewed in pull requests. They must link to each other and not repeat each other. |

## Consequences

- No change to the ownership map: `docs/` already belongs to `agent-team:architecture`.
- The plugin's orchestration method must describe the document, its path and its sections. `agent-team:agent-manager` adds that to `.claude/skills/agent-team/rules/orchestration.md`, and updates this repository's orchestrator, whose "Living specification" section names only the Claude Doc.
- Every project gets the same path, so the base agents and a future setup skill can rely on it.
