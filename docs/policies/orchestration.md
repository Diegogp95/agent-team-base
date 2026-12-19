# Orchestration policy

## Plan

- Before dividing a large problem, ask `researcher` when outside sources or options must be compared. The orchestrator makes the decision.
- Split a request into tasks that each have one owner. Work that crosses modules becomes one task per module.
- If a port must change, do that first and on its own: the specialist proposes it, architecture reviews it and a person approves it.
- If a path has no owner, assign it through agent-manager before the work starts.

## Run a task

1. `github` creates the branch.
2. The owner does the work on that branch and commits locally.
3. The orchestrator reviews the result against the task.
4. `github` pushes the branch and opens the pull request.

Run one writing task at a time in a working copy. Parallel writers need separate worktrees.

## Assign

Give the agent what it cannot infer: the goal, the limits, the files to read and how the result is verified. Ask for a short result, not a transcript.

## Review

- Accept a result only with evidence: tests run, checks passed, files changed.
- Return it with specific reasons. After two returns on the same point, ask a person.
