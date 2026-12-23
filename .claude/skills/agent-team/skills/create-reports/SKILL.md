---
name: create-reports
description: Write a technical and a product report, each with a PowerPoint (.pptx) deck, on the project's progress, pending work, stability and the steps and migration notes for a new version. Takes the report language as an argument, such as es. Written to docs/reports/, which is not committed. agent-team:github gathers the GitHub data with read-only gh commands; agent-team:architecture writes the reports and decks. Decks need Node.js.
argument-hint: "[language tag, such as es]"
---

# Create reports

Reports show the state of the project to two audiences, from the same facts:

- **Technical:** for the people and agents who work on the project. Pull requests, checks, decisions, risks and exact migration steps.
- **Product:** for the people who use or decide about the project. Plain language, no hashes, paths or agent names: what is new, what comes next, whether it is safe to use now and what changes for them.

Each report is a Markdown file with a .pptx deck built from it.

## Who runs it

The orchestrator has no shell, so it runs this skill through two agents, one assignment each, as the [orchestration method](../../rules/orchestration.md) says:

1. **Gather:** `agent-team:github`, when the tracker is GitHub Issues. It runs only the read-only `gh` commands under [Gather](#gather) and never writes to GitHub. With another tracker, or none, the orchestrator asks the person for the task list instead.
2. **Write:** `agent-team:architecture`. It reads the local sources and writes the reports and decks in `docs/reports/` under [Write](#write). It does not commit them.
3. The orchestrator reviews the result with `agent-team:review-result` and gives the person the file paths.

Reports are not kept in the repository: `docs/reports/` stays in `.gitignore`. Never commit or force-add them, and never ask to change `.gitignore` for them.

## Language

The report language is an argument of the skill, as a language tag such as `en` or `es`:

- The person passes it when running the skill, such as `/agent-team:create-reports es`.
- The orchestrator passes it in the writing assignment as `language: es`.

The language is, in this order: the argument, then `reportLanguage` in `agent-team.json`, then English, `en`. It applies to all the reports' and decks' text: headings, section names, labels such as "stable", "not stable" or "unknown", slide titles and bullets, and the outline's `language` field. File names, commit messages and everything else stay as the project's rules say.

## Settings

Read `agent-team.json` at the project root:

| Key | Meaning | When unset |
| --- | --- | --- |
| `tracker` | Where tasks are, as the [orchestration method](../../rules/orchestration.md#record-tasks) says | Ask the person for the task list |
| `reportLanguage` | Default language of the reports, as a language tag such as `"en"` or `"es"`, used when the skill gets no [language argument](#language) | English, `"en"` |
| `baseVersion` | Version of the base the project is on | Leave the version out |

## Gather

`agent-team:github`, after checking that `tracker` in `agent-team.json` is `github`. These commands only read; none of them needs the agent account's credential. Gathering needs only `gh`, not Node.js: Node.js is needed only to build the decks under [Write](#write).

1. Inside the repository, get its name and its default branch:

   ```sh
   gh repo view --json nameWithOwner --jq .nameWithOwner
   gh repo view --json defaultBranchRef --jq .defaultBranchRef.name
   ```

2. Create a new temporary directory outside the repository and save each output there as JSON. Pass `-R <owner>/<repo>`, the name from step 1, to every command: the outputs go to a folder outside the repository, where `gh` cannot tell which repository you mean.

   ```sh
   gh pr list -R <owner>/<repo> --state all --limit 100 --json number,title,state,isDraft,baseRefName,headRefName,createdAt,mergedAt,closedAt,mergeCommit,url > prs.json
   gh issue list -R <owner>/<repo> --state all --limit 200 --json number,title,state,labels,createdAt,closedAt,url > issues.json
   gh run list -R <owner>/<repo> --branch <default branch> --limit 20 --json workflowName,conclusion,status,headSha,createdAt,url > default-branch-runs.json
   gh pr checks <number> -R <owner>/<repo> --json name,state,bucket,link > checks-<number>.json   # once for each open pull request
   ```

3. If `default-branch-runs.json` is empty, because the project's checks run only on pull requests, also save the checks of the last pull request merged into the default branch, the one with the newest `mergedAt` and `baseRefName` equal to the default branch in `prs.json`, as `checks-<number>.json`.
4. When `gh pr checks` returns nothing for a pull request, or says it has no checks, record that the pull request has no checks; do not treat it as a failed command.

Report the repository name, the default branch, the directory path, the number of records in each file, which pull requests have no checks, which pull request's checks stand in for the default branch runs, and anything that failed. Leave out account names, and never copy tokens.

## Write

`agent-team:architecture`, in the language chosen under [Language](#language).

### Sources

- The files from [Gather](#gather), or the task list the person gave.
- `CHANGELOG.md`: the newest version and its migration note.
- `docs/architecture/decisions/`: each decision's title and status, as [Decision status](#decision-status) says.
- The history of the remote default branch: run `git fetch origin <default branch>`, then `git log --oneline origin/<default branch>` since the previous report in `docs/reports/`, or the whole history for the first report. Never use the local default branch: it may be behind. If the fetch fails, say so and name the commit `origin/<default branch>` points to.
- The previous report of the same layer, to say what changed since then.

Every claim links its source: `#<number>` for pull requests and issues, a relative link for files. If a source is missing or a command failed, say so in the report instead of guessing.

### Decision status

Decision files may have no status field. When a file states its status, use it. Otherwise infer it, and say in the report that it was inferred:

- **Superseded** when the decision, or a later one, says it is superseded or replaced, naming the decision that replaces it.
- **Carried out** when a note says the decision was carried out, done or applied, with the pull request or issue it names.
- **Accepted** otherwise.

### Progress or pending

Decide each pull request from git, not from its base branch:

- **Progress:** it is merged and its merge commit is an ancestor of `origin/<default branch>`, whatever branch it was merged into. Check with `git merge-base --is-ancestor <merge commit> origin/<default branch>`; exit code 0 means it is in. The merge commit is `mergeCommit.oid` in `prs.json`; for data gathered without that field, look for it with `git log --merges --oneline origin/<default branch> --grep "#<number> "`, and treat a pull request with no merge commit found as pending.
- **Pending:** it is open, or it is merged but its merge commit is not in `origin/<default branch>`. For the second, add the note "merged into `<branch>`, not in `<default branch>`".
- **Opened after the data was gathered:** a pull request you know of, from the git history or the person, that is not in `prs.json`. List it under pending as "opened after the data was gathered", without checks, and do not guess its state.

### Stable or not

The state is **stable** only when all of these hold:

- the latest run of each workflow on the default branch passed or, when the default branch has no workflow runs, every check of the last pull request merged into the default branch passed;
- no open issue is labeled as a bug or a blocker;
- the newest version in `CHANGELOG.md` has a migration note.

If a point fails, the state is **not stable**, with each failing point and its link. If no point fails but one cannot be checked, such as when there are no default branch runs and the last merged pull request has no checks, the state is **unknown**, with what is missing. Missing data never makes the state stable.

### Contents

Both layers have these sections, in this order:

1. **Summary:** three to five lines, including the state: stable, not stable or unknown.
2. **Progress:** the pull requests that count as progress under [Progress or pending](#progress-or-pending) and the tasks closed since the previous report. Only work in `origin/<default branch>` counts.
3. **Pending:** open tasks, and the pull requests that are pending under [Progress or pending](#progress-or-pending) with their checks, or "no checks", or "opened after the data was gathered".
4. **Stability:** the result of [Stable or not](#stable-or-not).
5. **New version:** the steps to adopt the newest version and its migration notes. A version without a migration note is a finding, not a blank.

The technical report adds **Decisions** (each decision with its status) and **Risks**. The product report says the same things without technical detail.

### Files

In `docs/reports/`, a shared path in `.claude/ownership.json` that `.gitignore` excludes, with today's date:

- `<YYYY-MM-DD>-technical.md` and `<YYYY-MM-DD>-technical.pptx`, built from `<YYYY-MM-DD>-technical.outline.json`
- `<YYYY-MM-DD>-product.md` and `<YYYY-MM-DD>-product.pptx`, built from `<YYYY-MM-DD>-product.outline.json`

If files with that date exist, add `-2`, `-3` and so on. Never overwrite an earlier report.

Write the Markdown files with your edit tools. Then build each deck:

1. **Runtime.** Run `node --version` and `npm --version`. Node.js 18 or later is needed. On Windows, if `node` is not on `PATH`, try the default location before stopping, because a session started before the install does not see the new `PATH`: `"C:\Program Files\nodejs\node.exe" --version` and `"C:\Program Files\nodejs\npm.cmd" --version`. If they work, use those full paths for `node` and `npm` in the steps below. If neither way works, or the version is older, stop before building any deck and report how to install it, then continue only when the person says it is installed:
   - Windows: `winget install OpenJS.NodeJS.LTS`, then open a new terminal.
   - macOS: `brew install node`.
   - Linux: the distribution's `nodejs` and `npm` packages, or the LTS installer from <https://nodejs.org>.
2. **Library.** Install [pptxgenjs](https://gitbrent.github.io/PptxGenJS/) once into a temporary directory outside the repository, never into the project: `npm install --no-save --no-package-lock --prefix <temp dir> pptxgenjs@3`. It needs network access. Nothing is added to the repository.
3. **Outline.** For each report, write a JSON outline with your edit tools to `docs/reports/<name>.outline.json`, next to its deck: the write guard refuses paths outside the repository, so it cannot go to a temporary directory. It is git-ignored like the reports and may stay there. Use one slide per section and up to six short bullets per slide:

   ```json
   {
     "title": "Technical report, 2026-01-31",
     "subtitle": "<project> <version>: stable",
     "language": "<language tag>",
     "slides": [
       { "title": "Summary", "bullets": ["..."], "notes": "Optional speaker notes" }
     ]
   }
   ```

4. **Build.** Run the plugin's generator with `NODE_PATH` pointing at the library:

   ```sh
   NODE_PATH="<temp dir>/node_modules" node .claude/skills/agent-team/skills/create-reports/scripts/make-deck.cjs docs/reports/<name>.outline.json docs/reports/<name>.pptx
   ```

   In PowerShell: `$env:NODE_PATH = "<temp dir>\node_modules"; try { node .claude/skills/agent-team/skills/create-reports/scripts/make-deck.cjs docs/reports/<name>.outline.json docs/reports/<name>.pptx } finally { Remove-Item Env:NODE_PATH }`.

   The generator writes only the deck it is given, inside the shared `docs/reports/`. Never use it, or any shell command, to write a path your edit tools would refuse.

Leave the reports, decks and outlines uncommitted: `git status` does not show them, and that is expected.

## Report

- The four file paths, or what stopped you.
- The language used and where it came from: argument, `reportLanguage` or the English default.
- The state, stable, not stable or unknown, with the reasons.
- Node.js and npm versions and the paths used, or the install steps you gave.
- Sources that were missing or commands that failed.
