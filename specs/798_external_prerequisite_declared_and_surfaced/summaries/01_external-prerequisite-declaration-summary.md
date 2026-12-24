# Implementation Summary: Task #798

- **Task**: 798 - A task can name a prerequisite in another repository, surfaced but never gating
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T05:15:03Z
- **Completed**: 2026-12-24T08:10:00Z
- **Effort**: ~6.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_external-prerequisite-declaration.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added an advisory, never-gating `external_prerequisites` field (`{repo, anchor, note}`) to
`specs/state.json` task records, naming a prerequisite a task is waiting on that lives in another
repository's own `specs/state.json`. The field is shape-checked by `validate-state.sh` (Check
17), set and cleared by two `update-task-status.sh` flags restricted to a status no-op call, and
rendered at exactly two sites — `orchestrate-suggest-next-batch.sh` and a new Class L in
`orchestrate-predispatch-review.sh` — both naming the prerequisite without claiming its external
status. No code anywhere reads, resolves, or writes to the named repository.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — added `external_prerequisites`
  to `definitions.projectEntry.properties`: an array of `{repo, anchor, note}` objects, each key a
  required non-empty string, `additionalProperties: false`, with a description stating the
  non-gating guarantee.
- `agent-system/extensions/core/scripts/validate-state.sh` — added `external_prerequisites` to
  `KNOWN_ENTRY_FIELDS` and a new Check 17 (WARN-only in base mode, `--strict`-promotable): flags a
  non-array value, a non-object entry, or a missing/empty/non-string `repo`/`anchor`/`note`, never
  a jq crash or a silent false pass.
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — 7 new fixtures for Check
  17 (well-formed, non-array, non-object entry, missing key, empty key, `--strict` promotion).
- `agent-system/extensions/core/scripts/update-task-status.sh` — added
  `--external-prereq-set=<json-array>` (wholesale overwrite; a malformed value, including an empty
  array, is a hard error naming the clear flag) and `--external-prereq-clear` (deletes the key,
  never writes `null`/`[]`). Both are restricted to a call whose `operation:target_status` pair
  resolves to the task's own current status — the same sibling restriction `--depends-on-add`
  already has, including the `preflight edge_only` vehicle for a `not_started` task — and refused
  alongside any other field-setting flag on the same call. Widened the `edge_only` admission guard
  to accept either new flag.
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` — Case 26, 26 new
  assertions covering set/overwrite/clear via `edge_only`, set on a researched task, set on a held
  task (hold fields untouched), every refusal (malformed value, empty array, set+clear combined,
  combined with another field-setting flag, a real status transition, edge_only on a
  non-not_started task), bare `edge_only` still refused, `--dry-run` writing nothing, and a set
  declaration passing `validate-state.sh` cleanly.
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — added
  `render_external_prerequisites()`, called after every task line in `render_verdict_evidence()`
  and, on all four propose-only return paths of `propose_edge_for_pair()`, for both pair members.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — 8 new
  cases: field present/absent/malformed, the degradation case (nonexistent path, unreadable
  directory, truncated-state.json directory all render the identical line apart from the path),
  the propose-only pair, and the `--write-edges` pair.
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` — added Class L after
  Class K: its own fail-soft jq pass (never joins the shared Class A/B/F/G program), scoped to the
  invocation's candidates, with an explicit "0 findings" line and an `INCONCLUSIVE` line on a read
  failure. Corrected the header's class count from eleven to twelve.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` — 4 new
  scenarios (18-21): present, absent, malformed, and the same three-way degradation case.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` — a new
  `EXTERNAL-PREREQ-NO-EFFECT` case comparing admit and defer verdicts with and without the field:
  byte-identical, same exit status.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — a new Group 58
  comparing the `--dry-run` composed JSON with and without the field: byte-identical, same exit
  status.
- `agent-system/extensions/core/rules/state-management.md` — a new, deliberately terse
  `## External Prerequisites` section stating the non-gating property and pointing to the schema
  reference, offset by merging `## File Scope` and `## Schema Reference` into one section (Gate
  20's eager-load ceiling left only 29 B of room).
- `agent-system/extensions/core/context/reference/state-management-schema.md` — a new `###
  External Prerequisites Field` section (shape, anchor convention, writer contract, the two
  rendering surfaces, no TODO.md rendering, the Check 17 shape check) plus its row in the Project
  Entry Fields table.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — a new row in
  the blocking-versus-advisory Classification Table, marked ADVISORY, for Class L.
- `agent-system/extensions/core/index-entries.json` — corrected `line_count` for `state-schema.json`,
  `state-management-schema.md`, and `batch-orchestration-guardrails.md`.

## Decisions

- The two writer flags are restricted to a status no-op call (the `--depends-on-add` precedent),
  not `--file-scope-add`'s unrestricted one — declaring or clearing an external prerequisite has
  nothing to do with the task's own lifecycle phase.
- The two flags are refused alongside any other field-setting flag on the same call, since the
  no-op write branch is an if/elif chain and a combined call would silently drop one write.
- Class L runs its own fail-soft jq pass rather than joining the shared Class A/B/F/G program,
  whose failure exits 2 — an advisory must never be able to fail the pre-dispatch review.
- `propose_edge_for_pair()`'s propose-only path needed its own render call, added at all four
  `return 1` sites, since none of them reach `render_verdict_evidence()`.
- No external status is read or claimed anywhere: `repo` is rendered as an opaque label on both
  surfaces, never resolved, opened, or read as a path — confirmed by the degradation case (a
  nonexistent path, an unreadable directory, and a directory holding a truncated
  `specs/state.json` each render the identical line).
- Phase 1's inherited jq filter (from an earlier interrupted session) had a "Cannot iterate over
  string" crash from mixed array/flattened-stream branches in the same if/elif/else; rewrote it
  using `empty`/bare-string generator branches collected once by a single outer `[ ... ] | .[]`.

## Plan Deviations

- **Phase 4, Task 1** altered: `rules/state-management.md`'s new section does not name the two
  writer flags by their exact spelling inline (Gate 20's eager-load ceiling left only 29 B of
  room). The section states the non-gating property and links to the schema reference, which does
  name both flags explicitly.

## Verification

- Build: N/A (bash/jq/markdown, no build step)
- Tests: Passed — `test-validate-state.sh` (139/0), `test-update-task-status.sh` (186/1, the 1
  being the pre-recorded concurrent-write contamination-guard baseline, never a real failure),
  `test-orchestrate-suggest-next-batch.sh` (64/0), `test-orchestrate-predispatch-review.sh`
  (62/0), `test-orchestrate-batch-admit.sh` (37/0), `test-orchestrate-cycle-plan.sh` (748/0, full
  suite including a concurrently-dispatched sibling task's own fixtures). Plus 16 further suites
  named in Phase 3's tier justification, all passing.
- `verify-deploy.sh --skip-slow --only-gate 4,20` passed both before and after Phase 4's edits
  (eager-load total 82871 B -> 82895 B, within the 82900 B baseline, `baseline_bytes` unedited).
- `deploy-headless.sh` landed the full deploy and ran its own post-deploy verification (43
  checks): 42 passed, 1 failed on a 40-second timeout independently classified by the gate's own
  logic as load-correlated (system load average measured 28-33 throughout this dispatch, from
  many concurrently-running sibling `/orchestrate` batch tasks). Re-ran that one lint
  (`lint-scoped-commit-boundary.sh`) directly afterward: 1652 files checked, 0 violations, exit 0
  — confirming the failure was transient contention, not a regression.
- Files verified: Yes.
- End-to-end check (Phase 4, Task 6), run against a throwaway `/tmp` sandbox built the same way
  the test suites' own fixtures are, never against the live `specs/state.json`: declared the
  field on a single-task scratch state, validated (`Check 17: PASS`), rendered on both surfaces,
  cleared it, and confirmed removal. Quoted output:

  ```
  Option 1 -- graph width -- the widest independent set in the ready pool:
  /orchestrate 906
    - task 906: admit
      external prerequisite (declared, not gated; status not checked): sapience-hackathon / offload-transport-proof -- waiting on the real-control proof there

  -- Class L: External prerequisite declaration advisory --
  #906: external prerequisite (declared, not gated; status not checked): sapience-hackathon / offload-transport-proof -- waiting on the real-control proof there
  ```

  After clearing: `has("external_prerequisites") == false`, and Class L renders
  `0 findings (no candidate declares an external_prerequisites entry).`

## Impacts

- A cross-repository ordering constraint that previously lived only in the operator's head can
  now be declared on the record, surfaced on both the batch-suggestion command and the
  pre-dispatch review, without widening the admission predicate's scope or adding any
  cross-repository read.
- `rules/state-management.md` is now 5 B under Gate 20's eager-load ceiling (82895/82900 B) — the
  next addition to that file will need its own offsetting trim or a different home.

## Follow-ups

- Two cross-task coordination incidents during this implementation, both already recorded in
  `issues.jsonl` and communicated directly to the affected task's own session: (1) this task's own
  Phase 3 commit (`ffea98d77`) accidentally absorbed a concurrently-dispatched sibling task's
  uncommitted test-file hunk in a file declared in both tasks' `file_scope` (the V5 contended-path
  lease did not refuse at that exact moment); (2) a load-correlated gate timeout during the final
  deploy verification, independently reconfirmed as a false positive.
- None blocking; no further action needed from this task.

## References

- `specs/798_external_prerequisite_declared_and_surfaced/plans/01_external-prerequisite-declaration.md`
- `specs/798_external_prerequisite_declared_and_surfaced/reports/01_external-prerequisite-declaration.md`
- `specs/798_external_prerequisite_declared_and_surfaced/progress/phase-{1,2,3,4}-progress.json`
