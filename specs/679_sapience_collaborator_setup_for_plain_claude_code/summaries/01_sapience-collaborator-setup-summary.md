# Implementation Summary: Task #679

- **Task**: 679 - Sapience collaborator setup for plain Claude Code
- **Status**: [COMPLETED]
- **Started**: 2026-12-26T04:18:13Z
- **Completed**: 2026-12-26T06:14:00Z
- **Effort**: 5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_sapience-collaborator-setup.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Authored and deployed one new on-demand domain note,
`agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md`, that
gives a collaborator with no `agent-system` extension loader a documented, minimal path from a
fresh clone to a verified Sapience project note: prerequisites, per-person MCP registration, the
portable hooks snippet, the one committed artifact (`.sapience/project.json`), a verify recipe,
and the parallel path for a collaborator who does load the extension. The page was tested once on
a clean scratch `$HOME` before registration, corrected against what that pass found, registered
across all five extension surfaces, and the deployed tree was regenerated to carry it.

## What Changed

- `agent-system/extensions/sapience/context/project/sapience/domain/collaborator-setup.md` — new domain note, the task's whole deliverable; one section per the task's six numbered requirements plus a dependency-on-reader's-own-configuration statement.
- `agent-system/extensions/sapience/index-entries.json` — new entry for the note (`line_count: 285`, `on_demand: true`).
- `agent-system/extensions/sapience/README.md` — File Inventory row extended to name the new note.
- `agent-system/extensions/sapience/context/project/sapience/README.md` — Loading Strategy row added.
- `agent-system/extensions/sapience/EXTENSION.md` — Context Pointers bullet added.
- `agent-system/extensions/sapience/rules/sapience-write-path.md` — sanctioned-discussion-site bullet added for the new note; governed-surface counts moved 14→15 `.md` files / 5→6 naming a governed tool name.
- `specs/679_sapience_collaborator_setup_for_plain_claude_code/records/clean-profile-run.md` — durable record of the clean-profile pass: approach used (scratch `$HOME`, existing account's token), per-step observed results, and the one real defect the pass found and fixed (a project-key-resolution mismatch in the write recipe, copied from `sapience-remember.sh`'s own `jq`, which did not match the live endpoint shape).
- `.claude-extensions.json` — rewritten by `deploy-headless.sh`'s regeneration; the deployed tree now carries `.claude/context/project/sapience/domain/collaborator-setup.md` (byte-identical to the source-store file) and `.claude/context/index.json`'s merged entry.

## Decisions

- Write-path tension resolved to a standalone `curl` recipe against `POST /ingest-kos`, never an MCP write tool — the page sits inside `rules/sapience-write-path.md`'s governed path set, so the recommended write path must not prescribe `sapience_remember`/`sapience_wrapup`/`sapience_handoff`/`sapience_adddoc`.
- The verify observable is the hosted web app plus the suggestions endpoint, with the `project_cid`/`REPO_LINK_FOR` search-side gate named explicitly rather than presented as a working proof.
- The hooks snippet is an inline fenced block inside the page, not a second committed file.
- Registration lands after the clean-profile pass (Phase 3 after Phase 2), so the derived `line_count` and hand-written `summary` describe tested content.
- The clean-profile pass ran on a fresh scratch `$HOME` with the existing account's own token rather than a second Sapience account, per user decision (cycle 1) — this exercises every mechanical step except a genuinely non-creator member's suggestion-view path and invite acceptance, both named explicitly in the records file.
- The live write-and-verify round trip against a real project was excluded by user decision (cycle 2): no existing Sapience project is a disposable sandbox, and creating one always notifies a real person. Phase 2 closed `[COMPLETED WITH EXCLUSIONS]` with a full `#### Reasoned Exclusions` record rather than attempting or deferring the write.

## Plan Deviations

- **Phase 2, tasks 2.4/2.5** (execute the live `curl` write against a real project; execute the
  verify observables that depend on it) skipped by user decision (cycle 2 `.decisions.json`
  answer) and recorded in Phase 2's `#### Reasoned Exclusions` table — not deferred to a future
  dispatch; the task's "verified project note" done-when bar is accepted as verified only up to
  request construction, not end to end.

## Verification

- Build: N/A (documentation + one JSON entry + registration edits + regeneration)
- Tests: Passed for this task's own scope. `check-extension-docs.sh` reports `[sapience] OK`
  (zero Rule R/Rule T findings). `context-reachability.sh` confirms the new note is reachable.
  `verify-touched.sh --task-dir ... .claude-extensions.json` (Phase 4's scoped obligation)
  resolved a 44-suite run: 42 passed, 2 failed — both failures (`test-routing-resolution.sh`,
  `test-verify-deploy-context-budget.sh`) trace entirely to the unrelated `translation` extension
  (sibling task 888's in-progress manifest, missing `agents/port-research-agent.md` and
  `agents/port-implementation-agent.md` on disk; committed at HEAD before this dispatch began),
  recorded non-blocking via `issue-record.sh`. The complete gate set is deferred by name to the
  once-per-invocation orchestration close per this dispatch's Batch Gate Deferral directive.
- Files verified: Yes — the deployed note is byte-identical to the source-store file, and
  `.claude/context/index.json` carries the merged entry.

## Impacts

- A collaborator cloning a linked repository with no extension loader now has one page to follow,
  tested once end-to-end (short of the live write), to reach a working Sapience MCP connection
  with hooks and a verified write recipe.
- `rules/sapience-write-path.md`'s governed-surface counts now reflect the new note as a
  sanctioned discussion site (15 `.md` files, 6 naming a governed tool name).

## Follow-ups

- The live write-and-verify round trip against a real project remains untested end-to-end; no
  follow-up task is filed for it per the user's cycle-2 decision (accepted, not deferred).
- A genuinely non-creator member's suggestion-view path and invite-acceptance step remain
  unexercised by the clean-profile pass (named explicitly in `records/clean-profile-run.md`).
- The 2 pre-existing `translation`-extension test/lint failures observed during this phase's
  verification are sibling task 888's own open work, not a follow-up for this task.

## References

- Plan: `specs/679_sapience_collaborator_setup_for_plain_claude_code/plans/01_sapience-collaborator-setup.md`
- Report: `specs/679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md`
- Records: `specs/679_sapience_collaborator_setup_for_plain_claude_code/records/clean-profile-run.md`
- Handoffs: `specs/679_sapience_collaborator_setup_for_plain_claude_code/handoffs/phase-2-handoff-20261226T051117Z.md`, `specs/679_sapience_collaborator_setup_for_plain_claude_code/handoffs/phase-3-handoff-20261226T055415Z.md`
