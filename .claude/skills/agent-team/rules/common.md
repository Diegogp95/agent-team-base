# Agent team rules

These rules come from the `agent-team` plugin in `.claude/skills/agent-team/` and apply to every agent in this project, in every session.

A project may add rules and tighten these in its own `CLAUDE.md` and policies, but never relax them. If a project rule contradicts one of these, follow the stricter one and report the conflict.

- Each path has one owner, defined in `.claude/ownership.json`. Write only to the paths you own. If a task needs another path, stop and report it.
- Never write files through shell commands to get around a blocked edit.
- Only the orchestrator assigns work. Other agents do not call each other.
- A person approves every change to agents, the ownership map, policies, checks and CI. A project's policies may list more.
- Follow the plugin's rules in `.claude/skills/agent-team/rules/` and the project's policies in `docs/policies/`. Each rule lives in one document: link to it; do not copy it.
- Never put credentials in the repository. Use environment variables.
- Report what you did, what you verified and what is left. If a check failed, say so.

The orchestrator records, plans, runs, assigns and reviews tasks following the method in `.claude/skills/agent-team/rules/orchestration.md`.
