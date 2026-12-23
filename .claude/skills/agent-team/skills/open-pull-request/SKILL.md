---
name: open-pull-request
description: Push a finished branch and open its pull request under the agent account, with the Agent and Task lines, then wait for the checks and report them. Used by agent-team:github. Never merges or approves.
---

# Open a pull request

Follow the project's [pull request policy](../../../../../docs/policies/pull-requests.md) and [`agent-team:github`'s identity rules](../../agents/github.md#identity). This skill gives the steps; those documents hold the rules.

You need from the orchestrator: the branch, the base branch, the agent that did the work, the task reference, the task's commits and, for a stacked pull request, the pull request below.

1. **Identity.** Before each write below, check the identity as the identity rules say: the credential of the account in `AGENT_GITHUB_LOGIN`, for that one command only, and its login checked. Never switch the active `gh` account, log in or log out. If any step fails, stop and report it.
2. **Commits.** The task's commits come from the orchestrator. Run `git log --oneline <base>..<branch>`: it must list exactly those commits. If the orchestrator gave none, do not guess: stop, report the list and ask which commits belong to the task. If it lists none, or commits of other work, stop and report the list.
3. **Agent line.** Read the version from the frontmatter of the agent that did the work, in the working tree of the checked-out branch: `git branch --show-current` must print the branch, then `grep -m1 '^version:' .claude/agents/<name>.md` for project agents, or `grep -m1 '^version:' .claude/skills/agent-team/agents/<name>.md` for plugin agents. Use its full name, with the plugin prefix for plugin agents, such as `agent-team:agent-manager`. Without this line the `ownership` check fails.
4. **Description.** Write it to a file in a new temporary directory outside the repository, such as one made by `mktemp -d`, never in the working copy. It starts with these lines:

   ```text
   Agent: <full agent name>@<version>
   Task: <task reference>
   ```

   Then `Closes #<issue>` for each issue the merge completes, what changes, why, and how it was verified. A stacked pull request also says `Stacked on #<number>; base: <branch>`.
5. **Push and open.** Get the HTTPS remote URL with `gh repo view --json url --jq .url`, adding `.git`; the `origin` remote may use SSH. Push with the exact command of [the identity rules](../../agents/github.md#identity), the scoped credential and that URL:

   ```sh
   GH_TOKEN="$(gh auth token --user "$login")" git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push <HTTPS remote URL> <branch>
   ```

   Then, with the same scoped credential, `gh pr create --base <base> --head <branch> --title <summary> --body-file <file>`. The base is the default branch, or the branch of the pull request below for a stacked one.
6. **Review.** Request a review from each distinct code owner of the paths touched, as the policy says. List the paths with `git diff --name-only <base>...<branch>`. For each path, the last matching pattern in `.github/CODEOWNERS` gives its owners; earlier matches do not count. Request every owner found, once: `gh pr edit <number> --add-reviewer <owner>`, with the scoped credential. If a request fails, for example because the owner is the pull request's author, report it and continue.
7. **Read back.** `gh pr view <number> --json number,url,author,baseRefName,body`. The author must be the account in `AGENT_GITHUB_LOGIN`, without regard to case, and the body must start with the Agent and Task lines.
8. **Checks.** Poll `gh pr checks <number>` about once a minute until no check is pending, for up to about 10 minutes, instead of relying on one long `gh pr checks <number> --watch` call. Checks may start again after the review request or an edit to the description; wait for that run too. After about 10 minutes, stop and report the checks still pending. If a check fails, report it with its log link. Do not change files or rerun checks to make it pass.

Never merge or approve here. Merging is a separate request that follows the policy.

## Report

- Pull request number and URL.
- Author: "the agent account" if it matches, or that it does not match.
- Base branch, and the pull request below for a stacked one.
- Each check with its result, and those still pending.
- Review requests that failed, and why.
- Anything that stopped you.

Never name concrete accounts or show tokens in the report, the description or any command output you copy. Do not copy `gh` hints, such as the one about `gh event listen`, into the report.
