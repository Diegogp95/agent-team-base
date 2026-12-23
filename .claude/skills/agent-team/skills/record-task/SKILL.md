---
name: record-task
description: Record or update a task in the tracker named in agent-team.json, with its goal, owner, done when and dependencies. The orchestrator prepares the task; the tracker's agent, such as agent-team:github for GitHub Issues, writes it.
---

# Record a task

Follow the [orchestration method](../../rules/orchestration.md#record-tasks), which says when a task needs a record and which agent handles each tracker.

## Orchestrator

1. Read `tracker` in `agent-team.json` at the project root.
2. If there is no tracker, or the method lists no agent for it, ask the person where the task is recorded. Do not record it anywhere else.
3. Prepare the task:
   - **Title:** a short imperative summary.
   - **Goal:** what the task achieves.
   - **Owner:** one agent.
   - **Done when:** how the result is checked.
   - **Depends on:** task references, or "nothing".
4. Ask the tracker's agent to record it and to report the reference. Use that reference as `Task:` in later assignments and pull requests.

## Tracker's agent

For GitHub Issues this is `agent-team:github`, under the agent account, with the identity check of [its identity rules](../../agents/github.md#identity) before each write.

1. Check that `tracker` in `agent-team.json` names your tracker. If it does not, stop and report it.
2. Create the issue with the title and a body of four lines, written to a temporary file outside the repository:

   ```text
   **Goal:** <goal>
   **Owner:** <agent>
   **Done when:** <check>
   **Depends on:** <#issues, or nothing>
   ```

   `gh issue create --title <title> --body-file <file>`.
3. To change a task, edit the issue and add a comment that says what changed.
4. Read the issue back and report its number and URL.

Never name concrete accounts or show tokens.
