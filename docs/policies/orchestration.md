# Orchestration policy

## Record tasks

- Each task is recorded in the tracker named in `agent-team.json`, with its goal, owner, done when and dependencies. Very small requests do not need one.
- Task status lives only in the tracker. The living specification keeps the summary and the decisions.

| Tracker | Setting in `agent-team.json` | Task reference | Agent that handles it |
| --- | --- | --- | --- |
| GitHub Issues | `"tracker": { "type": "github" }` | `#<issue>` | `agent-team:github` |
| Jira | `"tracker": { "type": "jira", "project": "PROJ" }` | `<KEY>-<n>`, such as `PROJ-12` | A Jira agent, not built yet |

## Plan

- Before dividing a large problem, ask `agent-team:researcher` when outside sources or options must be compared. The orchestrator makes the decision.
- Split a request into tasks that each have one owner. Work that crosses modules becomes one task per module.
- Size each task as the largest coherent piece one owner can deliver and verify in one pull request. Several related issues for the same owner can go together.
- Split only when the owner changes, a port changes, or a person must decide in between. Do not split only to review intermediate steps.
- Give an agent every step it can do in one assignment, such as push, open the pull request and wait for checks, instead of one assignment per step.
- If a port must change, do that first and on its own: the specialist proposes it, `agent-team:architecture` reviews it and a person approves it.
- If a path has no owner, assign it through `agent-team:agent-manager` before the work starts.
- A task that depends on one whose pull request is not merged yet can be stacked on it, following the [stacked pull request rules](pull-requests.md#stacked-pull-requests).

## Run a task

1. `agent-team:github` creates the branch.
2. The owner does the work on that branch and commits locally.
3. The orchestrator reviews the result against the task.
4. `agent-team:github` pushes the branch and opens the pull request.

Run one writing task at a time in a working copy. Parallel writers need separate worktrees.

A stack of tasks is done only when every pull request in it is in `main`. Ask `agent-team:github` to retarget each pull request to `main` after the one below it merges, never to merge it into the branch below.

## Assign

Give the agent what it cannot infer: the goal, the limits, the files to read and how the result is verified. Ask for a short result, not a transcript.

## Review

- Accept a result only with evidence: tests run, checks passed, files changed.
- Return it with specific reasons. After two returns on the same point, ask a person.
