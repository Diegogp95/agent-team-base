# agent-team-base

Template for repositories worked on by a team of Claude Code agents. Each agent has a role, owns specific paths and follows written policies. Every change goes through a pull request that a person approves.

## Requirements

- Claude Code
- Git (on Windows, Git for Windows)

Nothing else to install. The checks use PowerShell on Windows, and `sh` with `awk` on Linux and macOS.

## Start a project

1. Create a repository from this template.
2. In `.github/CODEOWNERS`, replace `@<owner>` with the people or teams that approve changes. They need write access.
3. Protect `main`: require a pull request, one approval, code owner review, and the `ownership` and `repository` checks.
4. Set up the agent account that `agent-team:github` works under:
   - Create a GitHub user account for the agents (a machine user), not a GitHub App: the `ownership` check compares the pull request author's login with it.
   - Give it write access to the repository. Do not list it in `CODEOWNERS`.
   - Save its login in the repository variable `AGENT_GITHUB_LOGIN`. The `ownership` check fails without it.
   - Whoever runs the session logs the agent account into `gh` with `gh auth login`, alongside their own account. The agent gets the agent account's credential for each command, so which account is active does not matter. See [its identity rules](.claude/skills/agent-team/agents/github.md#identity).
   - Never store a token in the repository. For CI or machines without `gh`'s keyring, `GH_TOKEN` may be set in the environment to a token of the agent account.
5. Replace the `example` module with your first real module. See [adding a module](docs/policies/agents.md#adding-a-module).
6. Run `claude` in the repository and accept the workspace trust prompt. The session starts as the orchestrator, and the committed `agent-team` plugin loads with it. The write guard is the plugin's hook, so a session has no guard until the plugin is loaded. See [how ownership is enforced](docs/policies/README.md#how-ownership-is-enforced).

## Layout

| Path | Contents |
| --- | --- |
| `.claude/skills/agent-team/` | The `agent-team` plugin: base agents (`agent-team:github`, `agent-team:architecture`, `agent-team:agent-manager`, `agent-team:researcher`), the write guard hook and the validator |
| `.claude/agents/` | Project agents: the orchestrator and module specialists |
| `.claude/ownership.json` | Paths each agent can write to |
| `.claude/checks/` | Pull request check, validator entry points and the tests of the plugin's scripts |
| `docs/policies/` | Rules, one source of truth for each |
| `docs/architecture/` | Global architecture and decisions |
| `docs/modules/` | How each module works |
| `contracts/` | Versioned API contracts |
| `src/`, `tests/` | Code and tests, by module |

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

The base version is in `agent-team.json`; changes are listed in the [changelog](CHANGELOG.md).

## License

[MIT](LICENSE).
