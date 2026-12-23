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
4. Give the GitHub agent its own GitHub account or app, and save its login in the repository variable `AGENT_GITHUB_LOGIN`.
5. Replace the `example` module with your first real module. See [adding a module](docs/policies/agents.md#adding-a-module).
6. Run `claude` in the repository and accept the workspace trust prompt. The session starts as the orchestrator.

## Layout

| Path | Contents |
| --- | --- |
| `.claude/agents/` | Agent definitions |
| `.claude/ownership.json` | Paths each agent can write to |
| `.claude/checks/` | Write guard, pull request check and their tests |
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
