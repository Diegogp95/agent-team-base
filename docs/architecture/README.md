# Architecture

How this repository is built: the parts of the agent team, what calls what, what is distributed to projects and how a session loads it. The summary of the work and the decisions is the [living specification](architecture.md). The decisions themselves are in [decisions](decisions/).

agent-team-base is the source of the `agent-team` plugin. A project adds a team of Claude Code agents by committing the plugin folder and a few project files. Each agent owns specific paths, and every change goes through a pull request that a person approves.

## Components

| Component | Where | Part of | What it does |
| --- | --- | --- | --- |
| Orchestrator | [`.claude/agents/orchestrator.md`](../../.claude/agents/orchestrator.md) | Project | The main session, set by `"agent": "orchestrator"` in [`.claude/settings.json`](../../.claude/settings.json). Plans, assigns and reviews tasks. The only agent with the `Agent` tool; its `Agent(...)` list names every other agent. |
| Base agents | [`.claude/skills/agent-team/agents/`](../../.claude/skills/agent-team/agents/) | Plugin | `agent-team:github`, `agent-team:architecture`, `agent-team:agent-manager` and `agent-team:researcher`. Each reads its policy from the project's `docs/policies/`. |
| Project agents | `.claude/agents/`, such as [`example.md`](../../.claude/agents/example.md) | Project | Module specialists, created from [`.claude/templates/module-specialist.md`](../../.claude/templates/module-specialist.md). No prefix in their name. |
| Common rules | [`rules/common.md`](../../.claude/skills/agent-team/rules/common.md) | Plugin | The working rules for every agent. |
| Orchestration method | [`rules/orchestration.md`](../../.claude/skills/agent-team/rules/orchestration.md) | Plugin | How tasks are recorded, planned, run, assigned and reviewed. |
| Skills | [`.claude/skills/agent-team/skills/`](../../.claude/skills/agent-team/skills/) | Plugin | `agent-team:record-task`, `agent-team:open-pull-request`, `agent-team:review-result` and `agent-team:create-reports`: steps the method repeats. |
| Write guard | `PreToolUse` hook in [`hooks/hooks.json`](../../.claude/skills/agent-team/hooks/hooks.json), `scripts/guard-write.ps1` and `guard-write.sh` | Plugin | Blocks an `Edit`, `Write` or `NotebookEdit` outside the agent's paths. Takes its root from the nearest `.git` above the hook's `cwd` and fails closed. It does not see files written through shell commands. |
| Rules hook | `SessionStart` and `SubagentStart` hooks in the same `hooks.json`, `scripts/session-rules.ps1` and `session-rules.sh` | Plugin | Adds `rules/common.md` to every session and subagent. |
| Validator | `scripts/validate.ps1` and `validate.sh` in the plugin; this repository's entry points in [`.claude/checks/`](../../.claude/checks/) | Plugin | Checks that the agents, the ownership map, the settings, the hooks and the skills agree. |
| Ownership map | [`.claude/ownership.json`](../../.claude/ownership.json) | Project | The paths each agent owns, the default owner and the paths that need an explicit owner. Read by the guard, the validator and the pull request check. |
| `agent-team.json` | [`agent-team.json`](../../agent-team.json) | Project | The release in use (`baseVersion`), the task tracker (`tracker`) and, optionally, the reports' language (`reportLanguage`). |
| Pull request check | [`.claude/checks/check-pr.sh`](../../.claude/checks/check-pr.sh), run by [`checks.yml`](../../.github/workflows/checks.yml) | This repository | Checks that every changed file belongs to the agent the description declares, and that only the agent account declares an agent. Judges with the map on the base branch. |
| Reusable workflow | [`.github/workflows/ownership.yml`](../../.github/workflows/ownership.yml) and [`.github/scripts/check-plugin-release.sh`](../../.github/scripts/check-plugin-release.sh) | This repository | What projects call: the pull request check, the comparison of the plugin folder with its release, and the validator. See [the pull request check in a project](#the-pull-request-check-in-a-project). |
| Tests | [`.claude/checks/tests.ps1`](../../.claude/checks/tests.ps1), [`tests.sh`](../../.claude/checks/tests.sh) and their fixtures | This repository | The shared guard cases, the hook commands, the validator and the pull request check. [`guards.yml`](../../.github/workflows/guards.yml) also runs them on Windows and macOS when the checks or the plugin change. |
| `CODEOWNERS` and branch protection | [`.github/CODEOWNERS`](../../.github/CODEOWNERS) | Project | Require a person's approval on agents, policies, CI, contracts, ports and the root files. |

## What calls what

```mermaid
flowchart TB
    person([Person])
    subgraph session["Claude Code session, trusted workspace"]
        orchestrator["Orchestrator<br/>(project agent)"]
        base["Base agents<br/>agent-team:github, architecture,<br/>agent-manager, researcher"]
        specialists["Module specialists<br/>(project agents)"]
        skills["Plugin skills"]
        rules["Rules hook<br/>SessionStart, SubagentStart"]
        guard["Write guard<br/>PreToolUse"]
    end
    map[(".claude/ownership.json")]
    config[("agent-team.json")]
    validator["Validator"]
    pr["Pull request"]
    check["Pull request check<br/>reusable workflow"]
    release[("agent-team-base<br/>release tag")]

    person --> orchestrator
    orchestrator -- "Agent tool" --> base
    orchestrator -- "Agent tool" --> specialists
    orchestrator -- "Skill tool" --> skills
    base -- "Skill tool" --> skills
    rules -- "adds rules/common.md" --> orchestrator
    rules -- "adds rules/common.md" --> base
    rules -- "adds rules/common.md" --> specialists
    guard -- "checks every Edit and Write" --> base
    guard -- "checks every Edit and Write" --> specialists
    guard -- reads --> map
    orchestrator -- "tracker" --> config
    base -- "agent-team:github opens" --> pr
    pr --> check
    check -- "map on the base branch" --> map
    check -- "baseVersion" --> config
    check -- "tree hash of the plugin folder" --> release
    check -- runs --> validator
    validator -- reads --> map
```

- The person talks to the orchestrator, which assigns each task to one agent. Agents do not call each other.
- `agent-team:github` creates branches, pushes and opens pull requests under the agent account; the other agents commit locally.
- A person approves every pull request. `agent-team:github` merges after the required checks pass.

## What is distributed

Only `.claude/skills/agent-team/` is distributed, as [decision 0003](decisions/0003-commit-the-plugin-in-each-project.md) says. A project commits it unchanged; nobody installs it.

| Distributed: the plugin folder | Stays in this repository |
| --- | --- |
| Base agents, common rules, orchestration method, skills | This repository's orchestrator, example module, ownership map, settings and `agent-team.json` |
| Write guard, rules hook and their scripts | `.claude/checks/`: the pull request check, the validator's entry points, the tests and their fixtures |
| Validator | `.claude/templates/`, `docs/`, `contracts/`, `src/`, `tests/` |
| The plugin manifest, `.claude-plugin/plugin.json` | `.github/`: the workflows, the reusable workflow and its script, `CODEOWNERS` and the pull request template |
| | `CLAUDE.md`, `README.md`, `CHANGELOG.md`, `LICENSE`, `.gitignore`, `.gitattributes` |

Projects call the reusable workflow from here; they do not copy it. A release is the git tag `v<version>` of this repository; see [the README](../../README.md#releases).

## The pull request check in a project

`check-pr.sh` is not distributed, and it finds the ownership map and the plugin's awk scripts relative to its own folder. The reusable workflow therefore builds that layout in the runner's temporary folder instead of using the project's files:

1. It takes `.claude/checks/check-pr.sh`, the plugin's `scripts/` and `.github/scripts/` from this repository's tag `v<baseVersion>`, where `baseVersion` is read from `agent-team.json` on the project's base branch. The first pull request, which adds `agent-team.json`, uses its own.
2. It puts the project's `.claude/ownership.json` from the base branch next to them. A pull request cannot change the rules that judge it, so [a change to the map goes in its own pull request](../policies/pull-requests.md#ownership-map-changes). Without a map on the base branch, only `Agent: human` passes.
3. `check-plugin-release.sh` compares the git tree hash of the project's `.claude/skills/agent-team/` with the same folder in the tag named by `baseVersion` on the pull request. An added, removed or edited file changes the hash, and the check lists the files.
4. `check-pr.sh` checks the changed files and the author, and the plugin's validator checks the project.

In this repository, the source of the plugin, the workflow takes the check and the map from the base branch and skips steps 3 and 4: the plugin folder is edited here, and the `repository` job already runs the validator. `checks.yml` calls the workflow as the `agent-team` job, next to the `ownership` job that branch protection requires.

## How a session loads the team

1. Claude Code starts in the project. In a trusted workspace it loads the committed plugin from `.claude/skills/agent-team/`, using `.claude-plugin/plugin.json`, and starts the session as the agent named in `.claude/settings.json`, the orchestrator.
2. The rules hook adds the common rules at session start and when each subagent starts.
3. The write guard runs before every `Edit`, `Write` and `NotebookEdit`, and reads the ownership map of the worktree it runs in.

In an untrusted workspace, including a headless session started in an untrusted folder, the plugin does not load and nothing warns: there are no plugin agents, no write guard and no common rules. Only the pull request check, `CODEOWNERS` and branch protection protect `main`. An installed plugin with the same name takes precedence over the committed copy, so projects must not install `agent-team` per person.

## Decisions

| Decision | Status |
| --- | --- |
| [0001: Enforce path ownership with a hook and a CI check](decisions/0001-enforce-path-ownership.md) | Applies |
| [0002: Distribute the shared parts as a plugin](decisions/0002-distribute-as-a-plugin.md) | Superseded by 0003 |
| [0003: Commit the plugin in each project](decisions/0003-commit-the-plugin-in-each-project.md) | Applies |
| [0004: Move the common rules and the orchestrator's method into the plugin](decisions/0004-move-common-rules-into-the-plugin.md) | Carried out |
| [0005: Keep the living specification in the repository](decisions/0005-keep-the-living-specification-in-the-repository.md) | Applies |
