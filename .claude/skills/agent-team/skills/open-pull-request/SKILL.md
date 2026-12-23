---
name: open-pull-request
description: Push a finished branch and open its pull request under the agent account, with the Agent and Task lines, then wait for the checks and report them. Used by agent-team:github. Never merges or approves.
---

# Open a pull request

Follow the project's [pull request policy](../../../../../docs/policies/pull-requests.md) and [`agent-team:github`'s identity rules](../../agents/github.md#identity). This skill gives the steps; those documents hold the rules.

You need from the orchestrator: the branch, the base branch, the agent that did the work, the task reference and, for a stacked pull request, the pull request below.

1. **Identity.** Before each write below, check the identity as the identity rules say: the credential of the account in `AGENT_GITHUB_LOGIN`, for that one command only, and its login checked. Never switch the active `gh` account, log in or log out. If any step fails, stop and report it.
2. **Commits.** Run `git log --oneline <base>..<branch>`. It must list exactly the commits of the task. If it lists none, or commits of other work, stop and report the list.
3. **Agent line.** Read the version from the frontmatter of the agent that did the work, on that branch: `.claude/agents/<name>.md` for project agents, `.claude/skills/agent-team/agents/<name>.md` for plugin agents. Use its full name, with the plugin prefix for plugin agents, such as `agent-team:agent-manager`. Without this line the `ownership` check fails.
4. **Description.** Write it to a temporary file outside the repository. It starts with these lines:

   ```text
   Agent: <full agent name>@<version>
   Task: <task reference>
   ```

   Then `Closes #<issue>` for each issue the merge completes, what changes, why, and how it was verified. A stacked pull request also says `Stacked on #<number>; base: <branch>`.
5. **Push and open.** Push the branch over HTTPS with the scoped credential, then `gh pr create --base <base> --head <branch> --title <summary> --body-file <file>`. The base is the default branch, or the branch of the pull request below for a stacked one.
6. **Review.** Request a review from the `CODEOWNERS` of the paths touched, as the policy says.
7. **Read back.** `gh pr view <number> --json number,url,author,baseRefName,body`. The author must be the account in `AGENT_GITHUB_LOGIN`, without regard to case, and the body must start with the Agent and Task lines.
8. **Checks.** Wait with `gh pr checks <number> --watch`. If a check fails, report it with its log link. Do not change files or rerun checks to make it pass.

Never merge or approve here. Merging is a separate request that follows the policy.

## Report

- Pull request number and URL.
- Author: "the agent account" if it matches, or that it does not match.
- Base branch, and the pull request below for a stacked one.
- Each check with its result.
- Anything that stopped you.

Never name concrete accounts or show tokens in the report, the description or any command output you copy.
