# Pull request policy

## Branches and commits

- Branch: `<agent>/<task>-<short-name>`, for example `example/12-read-tags` with GitHub Issues or `example/PROJ-12-read-tags` with Jira. Without a task, leave it out.
- Commit: one logical change, with an imperative summary of up to 72 characters.
- No direct pushes to `main` and no force-pushes.

## Pull requests

- One pull request carries the work of one agent.
- The description starts with `Agent: <name>@<version>` and `Task: <task>`. People write `Agent: human`.
- `Task:` is the [task's reference](orchestration.md#record-tasks): `#<issue>` with GitHub Issues or `<KEY>-<n>` with Jira. Without a task, write `Task: none` and the reason on the same line.
- When merging completes a GitHub issue, the description also says `Closes #<issue>`.
- It says what changes, why and how it was verified.
- Aim for at most 400 changed lines, not counting generated files. Split larger work or explain why it cannot be split.
- UI changes include screenshots.

## Reviewers

- At least one approval is required.
- `agent-team:github` requests a review from the `CODEOWNERS` of the paths touched.
- Authors cannot review their own work. If the author is the owner, `agent-team:github` asks them whom to assign.
- On paths that require an owner's approval, the reviewer must also be listed in `CODEOWNERS`.

## Merging

| Change | Who decides |
| --- | --- |
| Agents, policies, architecture, contracts, ports, CI | A person listed in `CODEOWNERS` |
| The inside of a module | `agent-team:github` merges after one approval |

`agent-team:github` merges only when every required check passes. It works under its own GitHub identity, never under a person's account.
