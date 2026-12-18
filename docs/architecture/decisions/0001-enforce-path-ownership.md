# 0001: Enforce path ownership with a hook and a CI check

## Context

Limiting an agent's tools does not limit where it writes, and `CODEOWNERS` only accepts people and teams.

## Decision

`.claude/ownership.json` assigns each path to one agent. A hook checks edits as they happen, and a CI check verifies the files in each pull request. The hook, the validator and their tests have two versions, so nobody has to install a runtime: Windows PowerShell 5.1 on Windows, and `sh` with `awk` on Linux and macOS. The pull request check runs only on GitHub, on Linux, so it only has an `sh` version. If the hook cannot run, the edit is blocked.

## Consequences

- The hook gives fast feedback but misses files written through shell commands. The CI check covers them.
- Every rule change goes into both versions. The same guard cases run on both.
- A pull request carries the work of one agent only.
- New paths under `src/`, `tests/` and `docs/modules/` need an owner before work starts.
