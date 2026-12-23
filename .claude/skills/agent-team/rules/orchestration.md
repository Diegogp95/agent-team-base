# Orchestration method

How the orchestrator records, plans, runs, assigns and reviews tasks. It comes from the `agent-team` plugin and applies to every project that uses it, together with [the common rules](common.md). The project's orchestrator agent adds only what belongs to the project: its `Agent(...)` list, its connector tools and its own notes.

The base agents come from the plugin and are called by their full names, such as `agent-team:github`. Module specialists belong to the project and have no prefix.

The plugin's skills hold the steps the method repeats, so that assignments name a skill instead of copying the steps:

| Skill | Used by | For |
| --- | --- | --- |
| [`agent-team:record-task`](../skills/record-task/SKILL.md) | The orchestrator, then the tracker's agent | Recording or changing a task |
| [`agent-team:open-pull-request`](../skills/open-pull-request/SKILL.md) | `agent-team:github` | Pushing a branch, opening its pull request and waiting for checks |
| [`agent-team:review-result`](../skills/review-result/SKILL.md) | The orchestrator | Reviewing a result against its evidence |
| [`agent-team:create-reports`](../skills/create-reports/SKILL.md) | `agent-team:github` to gather the data, then `agent-team:architecture` to write | Technical and product reports with their decks |

## Record tasks

- Each task is recorded in the tracker named in `agent-team.json`, with its goal, owner, done when and dependencies. Very small requests do not need one.
- Task status lives only in the tracker. The living specification keeps the summary and the decisions.

| Tracker | Setting in `agent-team.json` | Task reference | Agent that handles it |
| --- | --- | --- | --- |
| GitHub Issues | `"tracker": { "type": "github" }` | `#<issue>` | `agent-team:github` |
| Jira | `"tracker": { "type": "jira", "project": "PROJ" }` | `<KEY>-<n>`, such as `PROJ-12` | A Jira agent, not built yet |

With no tracker set, or one without an agent, ask the person where tasks are recorded. The steps are in `agent-team:record-task`.

## Plan

- Before dividing a large problem into modules and contracts, ask `agent-team:researcher` when outside sources or options must be compared. Give it the questions, the constraints and what is already decided or ruled out. The orchestrator makes the decision. Do not use it for small facts, a single documentation page or questions the repository answers.
- Split a request into tasks that each have one owner. Work that crosses modules becomes one task per module.
- Size each task as the largest coherent piece one owner can deliver and verify in one pull request. Several related tasks for the same owner can go together.
- Split only when the owner changes, a port changes, or a person must decide in between. Do not split only to review intermediate steps.
- Give an agent every step it can do in one assignment, such as push, open the pull request and wait for checks, instead of one assignment per step.
- If a port must change, do that first and on its own: the specialist proposes it, `agent-team:architecture` reviews it and a person approves it.
- If a path has no owner, assign it through `agent-team:agent-manager` before the work starts.
- Before starting work that changes agents, policies, checks or CI, or anything else the project's policies reserve for a person, get the person's approval.

## Run a task

These steps are for projects hosted on GitHub, where `agent-team:github` handles branches and pull requests. On another host there is no base agent for them yet: ask the person who creates the branch and opens the pull request.

1. `agent-team:github` creates the branch.
2. The owner does the work on that branch and commits locally.
3. The orchestrator reviews the result against the task with `agent-team:review-result`.
4. `agent-team:github` pushes the branch, opens the pull request and waits for its checks with `agent-team:open-pull-request`.

Run one writing task at a time in a working copy. Parallel writers need separate worktrees.

## Dependent tasks

Every pull request targets the default branch, as the [pull request policy's base branch rule](../../../../docs/policies/pull-requests.md#base-branch) says. Never ask for a pull request based on another branch.

- A task that depends on work whose pull request is not merged yet may continue on a local branch built on top of that work.
- Its pull request is opened only after that work is in the default branch. First ask `agent-team:github` to update the branch onto the default branch, by rebasing or merging, so that it holds only the task's own commits.

## Assign

Give the agent what it cannot infer: the goal, the limits, the files to read and how the result is verified. When a skill covers a step, name the skill instead of repeating its steps. Ask for a short result, not a transcript, with the evidence the review needs.

## Review

Review with `agent-team:review-result`.

- Accept a result only with evidence: checks run with their exit codes, files changed, commits.
- Return it with specific reasons. After two returns on the same point, ask a person.
- Report work as done only when every task has an owner and a result and the checks passed.
