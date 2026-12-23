---
name: review-result
description: Review an agent's result against its task and evidence before accepting it, and return it with specific reasons when it falls short. Used by the orchestrator after each task and before the pull request is opened.
---

# Review a result

Follow the review section of the [orchestration method](../../rules/orchestration.md#review). This skill says what to look at.

## Evidence

A result is accepted only with evidence. Evidence is:

- each check run, with its command, its exit code and the end of its output;
- the files changed;
- the commits, with their hashes and messages.

"It works" or "tests pass" without the command and exit code is not evidence. A check reported as failed means the task is not done, even if the agent explains why.

## What to check

Read each changed file. If the result does not show what changed, ask for `git show --stat` and the diff of its commits.

- **Task:** the `Done when` of the task is met, and nothing outside the task changed.
- **Owned paths:** every changed path belongs to the agent in `.claude/ownership.json`.
- **Versions:** each changed agent has a higher version and a change log line, as the [agent policy](../../../../../docs/policies/agents.md#versions) says.
- **Links:** each new or changed link points to a file and heading that exist.
- **No copies:** rules are linked, not copied, as the [common rules](../../rules/common.md) say.
- **Commits:** they follow the [pull request policy](../../../../../docs/policies/pull-requests.md#branches-and-commits).
- **Approval:** changes the policies reserve for a person had that approval before the work started.

## Decide

- **Accept:** record the result and go on, for example to `agent-team:open-pull-request` through `agent-team:github`.
- **Return:** name each problem with its file and line and what must change. Do not fix it yourself.
- **Ask a person:** when a result comes back a second time with the same problem, or the agent disputes it twice, stop and ask the person, with both positions.
