# agent-team-base

The source of the `agent-team` plugin: a team of Claude Code agents that you add to an existing project. Each agent has a role, owns specific paths and follows written rules. Every change goes through a pull request that a person approves.

A project commits the plugin folder, `.claude/skills/agent-team/`, and adds a few files of its own. Nobody installs anything. How it fits together is in the [architecture overview](docs/architecture/README.md).

## Requirements

- Claude Code
- Git (on Windows, Git for Windows)
- A GitHub repository, for the pull request check and `agent-team:github`

Nothing else to install. The scripts use PowerShell on Windows, and `sh` with `awk` on Linux and macOS. Only the report decks need Node.js.

## Add the team to a project

A setup skill, `/start-agent-team`, will do these steps in the future. Until then, do them by hand in one pull request, opened by a person with `Agent: human`.

1. **The plugin.** Copy `.claude/skills/agent-team/` from a [release](#releases) and commit it unchanged. Any edit fails the pull request check.

   ```sh
   git clone --depth 1 --branch v0.1.0 https://github.com/Diegogp95/agent-team-base.git ../agent-team-base
   mkdir -p .claude/skills
   cp -R ../agent-team-base/.claude/skills/agent-team .claude/skills/
   ```

2. **The project files.** Use this repository's files as a starting point:

   | File | Contents |
   | --- | --- |
   | `.claude/settings.json` | `{ "agent": "orchestrator" }`, so the session starts as the orchestrator |
   | `.claude/agents/orchestrator.md` | The orchestrator. Its `Agent(...)` list names the base agents and the project's module specialists |
   | `.claude/agents/<module>.md` | One specialist per module, from [`.claude/templates/module-specialist.md`](.claude/templates/module-specialist.md) |
   | `.claude/ownership.json` | The paths each agent owns. See [adding a module](docs/policies/agents.md#adding-a-module) |
   | `agent-team.json` | `baseVersion`, the release in use; `tracker`, `{ "type": "github" }` or `{ "type": "jira", "project": "PROJ" }`; optionally `reportLanguage` |
   | `docs/policies/` | The project's policies. The base agents read `agents.md`, `architecture.md` and `pull-requests.md`, and the validator checks that they exist |
   | `.github/CODEOWNERS` | The people or teams that approve agents, policies, CI, the ownership map and `agent-team.json`. They need write access |
   | `.github/workflows/agent-team.yml` | The pull request check, below |

   ```yaml
   name: agent-team
   on:
     pull_request:
       types: [opened, synchronize, reopened, edited]
   permissions:
     contents: read
   jobs:
     agent-team:
       uses: Diegogp95/agent-team-base/.github/workflows/ownership.yml@v0.1.0
       with:
         agent-github-login: ${{ vars.AGENT_GITHUB_LOGIN }}
   ```

   The check takes the ownership check of the release named in `agent-team.json` on the base branch, judges with the ownership map on the base branch, and fails if `.claude/skills/agent-team/` differs from the release named in `baseVersion`. See [the pull request check in a project](docs/architecture/README.md#the-pull-request-check-in-a-project).

3. **The agent account** that `agent-team:github` works under:
   - Create a GitHub user account for the agents (a machine user), not a GitHub App: the check compares the pull request author's login with it.
   - Give it write access to the repository. Do not list it in `CODEOWNERS`.
   - Save its login in the repository variable `AGENT_GITHUB_LOGIN`. The check fails without it.
   - Whoever runs a session logs the agent account into `gh` with `gh auth login`, next to their own account. See [its identity rules](.claude/skills/agent-team/agents/github.md#identity).
   - Never store a token in the repository. Where `gh`'s keyring is not available, `GH_TOKEN` may hold a token of the agent account in the environment.
4. **Protect the default branch:** require a pull request, one approval, code owner review and the `agent-team / ownership` check.
5. **Trust the workspace.** Run `claude` in the repository and accept the trust prompt. The plugin loads only in a trusted workspace. In an untrusted one, including a headless session in an untrusted folder, there is no write guard and there are no common rules; only the pull request check protects the default branch. Do not install `agent-team` as a personal plugin: an installed plugin with the same name replaces the committed one.

Then check the setup with the plugin's validator: `sh .claude/skills/agent-team/scripts/validate.sh`, or `.claude/skills/agent-team/scripts/validate.ps1` in PowerShell on Windows.

## Update the team

Open one pull request, as a person with `Agent: human`, that:

1. Replaces `.claude/skills/agent-team/` with the folder from the new release tag. Delete the old folder first, so that removed files go too.
2. Sets `baseVersion` in `agent-team.json` to the new version.
3. Follows the release's migration note in the [changelog](CHANGELOG.md).

The folder and `baseVersion` change together, so the check compares the new folder with the new release. The workflow's own `@v<version>` reference changes only when the changelog says so.

## Releases

A release is the git tag `v<version>` of this repository, such as `v0.1.0`. It is set on `main`, on the commit where `baseVersion` in `agent-team.json` and `version` in `.claude/skills/agent-team/.claude-plugin/plugin.json` are both `<version>`, and the [changelog](CHANGELOG.md) has a section for it. Tags are never moved or deleted: projects compare their plugin folder with them.

Only the plugin folder is distributed. Everything else here stays in this repository: see [what is distributed](docs/architecture/README.md#what-is-distributed).

## Run the checks

Windows, in PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/checks/validate.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/checks/tests.ps1
```

Linux and macOS:

```sh
sh .claude/checks/validate.sh
sh .claude/checks/tests.sh
```

These entry points and the tests exist only in this repository. In a project, run the plugin's validator directly.

## License

[MIT](LICENSE).
