# Pull request policy

## Branches and commits

- Branch: `<agent>/<task>-<short-name>`, for example `example/12-read-tags` with GitHub Issues or `example/PROJ-12-read-tags` with Jira. Without a task, leave it out.
- Commit: one logical change, with an imperative summary of up to 72 characters.
- No direct pushes to `main` and no force-pushes.
- Commits stay authored by the person who runs the session. The agent account only pushes, opens pull requests, merges and handles issues, as [`agent-team:github`'s identity rules](../../.claude/skills/agent-team/agents/github.md#identity) say.

## Pull requests

- One pull request carries the work of one agent.
- The description starts with `Agent: <name>@<version>` and `Task: <task>`. People write `Agent: human`.
- A pull request that declares an agent must be opened by the account in the repository variable `AGENT_GITHUB_LOGIN`, the agent account. That account cannot declare `Agent: human`. The `ownership` check enforces both.
- `Task:` is the [task's reference](../../.claude/skills/agent-team/rules/orchestration.md#record-tasks): `#<issue>` with GitHub Issues or `<KEY>-<n>` with Jira. Without a task, write `Task: none` and the reason on the same line.
- When merging completes a GitHub issue, the description also says `Closes #<issue>`.
- It says what changes, why and how it was verified.
- Aim for at most 400 changed lines, not counting generated files. Split larger work or explain why it cannot be split.
- UI changes include screenshots.

## Reviewers

- At least one approval is required.
- `agent-team:github` requests a review from the `CODEOWNERS` of the paths touched.
- Authors cannot review their own work. Agent pull requests are opened by the agent account, which is never a code owner, so a code owner can approve them. When a person opens a pull request on paths they own, they ask another code owner to review it.
- On paths that require an owner's approval, the reviewer must also be listed in `CODEOWNERS`.

## Merging

| Change | Who decides |
| --- | --- |
| Agents, policies, architecture, contracts, ports, CI | A person listed in `CODEOWNERS` |
| The inside of a module | `agent-team:github` merges after one approval |

`agent-team:github` merges only when every required check passes, with a merge commit, not a squash. It works under the agent account, never under a person's account.

## Stacked pull requests

- Stacks are allowed. The bottom pull request is based on `main`; each one above it is based on the branch of the one below.
- Each pull request in a stack follows every rule above and says in its description which pull request it is stacked on.
- The whole stack goes into `main`, from the bottom up: merge the bottom pull request into `main`, retarget the next one to `main`, wait for its checks and approval, and merge it. Repeat until the top one is in `main`.
- Never merge an upper pull request into the branch of the one below it. Its work would land in that branch instead of `main`.
