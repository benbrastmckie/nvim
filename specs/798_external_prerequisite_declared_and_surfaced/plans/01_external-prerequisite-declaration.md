# Implementation Plan: Task #798

- **Task**: 798 - A task can name a prerequisite in another repository, surfaced but never gating
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/798_external_prerequisite_declared_and_surfaced/reports/01_external-prerequisite-declaration.md
- **Artifacts**: plans/01_external-prerequisite-declaration.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Add one advisory per-entry field, `external_prerequisites` (an array of `{repo, anchor, note}`),
to `specs/state.json` task records: validated by `validate-state.sh`, set and cleared by
`update-task-status.sh`, and rendered at exactly two sites, `orchestrate-suggest-next-batch.sh`
and a new Class L in `orchestrate-predispatch-review.sh`. The surfaces name the prerequisite and
say its status is not checked; nothing opens the other repository. Done when a declaration
survives validation, both surfaces render it distinctly from a dependency edge, admission and
dispatch are shown identical with and without it, and the rule text states it never gates.

### Research Integration

Adopted: the field name, the `{repo, anchor, note}` shape, the `migrated_from` precedent, WARN-only
Check 17, Class L, and the ruling that the surface claims no external status. Three points were
changed after reading the source; see Decisions 1, 2 and 3.

The dispatch's flagged premise ("exactly two sites") was re-checked at `ea28ea123`: `/next` and
`/orchestrate`'s end-of-run suggestion both run `orchestrate-suggest-next-batch.sh`, and
`skill-next` renders its stdout verbatim, so two scripts cover both commands. Confirmed.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap path was provided in this dispatch. The record's own `roadmap_annotation` places it
behind the `validate-state.sh` writers in its milestone. This plan adds no roadmap phase.

## Goals & Non-Goals

**Goals**:
- Declare an external prerequisite on a task record through a supported writer.
- Render it on both surfaces with one shared, explicitly non-gating phrase.
- Prove admission and dispatch output is unchanged by the field.
- State the non-gating property in `rules/state-management.md`.

**Non-Goals**:
- No read of, or write to, another repository, including any "try to read status" option.
- No change to any admission verdict, defer gate, cycle charge or exit status.
- No TODO.md rendering, no `/task` creation flag, no field added to the archive allowlists
  (`KNOWN_ARCHIVED_ENTRY_FIELDS`, `KNOWN_COMPLETED_ENTRY_FIELDS` do not track advisory fields
  such as `blocked_cause` or `migrated_from` either, and Check A5 is WARN-only).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Rule text breaks the eager-context ceiling: Gate 20 measured 82,871 B of 82,900 B at plan time, 29 B of room | H | H | Phase 4 trims `rules/state-management.md` by about as much as it adds; never raise `baseline_bytes` |
| `preflight:edge_only` resolves to `not_started`; loosening its guard could reset a live task's status | H | M | Decision 1's no-op restriction refuses any such call; Phase 2 tests it |
| A malformed field value aborts the pre-dispatch review (its shared jq pass exits 2 on error) | H | M | Class L gets its own fail-soft pass (Decision 3) |
| Suites silently test the stale deployed copy (default is deploy-tree-first; `core` is stale) | H | H | Every pre-redeploy run exports `CORE_TEST_SUBJECT_MODE=source-store` and uses the source-store `run-all.sh` |
| Task 920 is live on `update-task-status.sh` and `test-orchestrate-cycle-plan.sh` | M | H | Re-read both at HEAD, anchor on content rather than line numbers, stage only this task's hunks |
| A `note` holding newlines or a `proposed edge:` string confuses the `/next` approval gate | M | L | Collapse whitespace; print each entry on one line behind the fixed label |

## Decisions

1. **The writer flags are valid only on a status no-op call.** The report recommended no
   restriction, comparing only with `--hold-reason`. The closer precedent is `--depends-on-add`:
   also phase-independent, and restricted to replaying the task's current status so a field edit
   can never move the lifecycle. The restriction also makes `preflight N edge_only` safe for a
   `not_started` task, and leaves the real-transition write path untouched. A held task works
   through any ordinary pair, because the existing sticky-hold guard turns it into a no-op.
2. **The two flags are refused alongside any other field-setting flag** (exit 1). The no-op
   branch is an `if/elif` chain, so a combined call would silently drop one of the two writes.
3. **Class L runs its own jq pass**, as Class K does, instead of joining the shared Class
   A/B/F/G program, whose failure exits 2. An advisory must not be able to fail the review.
4. **`propose_edge_for_pair()` needs its own render call.** In the default propose-only form it
   prints an ordered `/orchestrate A, then B` line and never reaches `render_verdict_evidence()`,
   so the report's single choke point misses that case.
5. **No external status is read or claimed** (the report's ruling, adopted). An absent, unreadable
   or mid-write repository therefore cannot affect either surface.
6. **One shared label**, used verbatim by both scripts and pinned by both suites:
   `external prerequisite (declared, not gated; status not checked)`.
7. **No redeploy phase.** Deployment is left to the orchestration's serialized redeploy
   checkpoint, so this plan makes no whole-tree claim.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

**Baselines measured at plan time** (source-store mode, `ea28ea123`): `test-validate-state.sh`,
`test-orchestrate-predispatch-review.sh`, `test-orchestrate-suggest-next-batch.sh` and
`test-orchestrate-batch-admit.sh` pass. `test-update-task-status.sh` is 166 passed, 1 failed: only
its contamination guard, which fires when concurrent agents write `specs/` during the run. Judge
that suite as "no failure other than the contamination guard". Gates 3, 4 and 20 pass.

### Phase 1: Field shape in the schema and validator [COMPLETED]

**Goal**: `external_prerequisites` is a known, shape-checked entry field.

**Tasks**:
- [x] Add `external_prerequisites` to `definitions.projectEntry.properties` in
      `state-schema.json`, beside `migrated_from`: an array of objects with required non-empty
      strings `repo`, `anchor`, `note` and `additionalProperties: false`. The description says it
      MUST never affect dispatch eligibility, dependency waves, or admission; that `anchor`
      prefers the external `project_name`, since numbers are renumbered, and accepts a title; and
      that no consumer reads the other repository. *(completed)*
- [x] Add the name to `KNOWN_ENTRY_FIELDS` in `validate-state.sh` in the same edit (the pair is
      drift-tested in both directions). *(completed)*
- [x] Add Check 17 after Check 16, in the same active-mode block: WARN-only in base mode, naming
      the project number and the defect, for a non-array value, a non-object entry, and a missing,
      empty or non-string `repo`, `anchor` or `note`. Make the jq type-safe so a malformed value
      produces a WARN, never a jq error or a false pass. State the promotion criterion, and add
      the check to the script's header list if Checks 14-16 appear there.
      *(completed: Checks 14-16 are not listed in a header list anywhere in the script, so that
      conditional sub-step is a no-op; the jq program was rewritten from the inherited
      partially-done draft to use `empty`/bare-string generator branches collected once by a
      single outer `[ ... ] | .[]`, fixing a "Cannot iterate over string" crash in the inherited
      draft -- see the progress file's `approaches_tried` entry)*
- [x] Add suite cases modelled on the Check 16 fixtures: well-formed (no Check 4 or Check 17
      finding, exit 0), non-array, non-object entry, each missing or empty key, and `--strict`
      promotion. *(completed: 7 new fixtures added)*
- [x] Correct `state-schema.json`'s `line_count`:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/schemas/state-schema.json`.
      *(completed: 1146 -> 1172)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-assess-repo-health.sh,test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-init-specs.sh,test-install-uninstall-extension.sh,test-lint-roadmap-batch-proposals.sh,test-manifest-scripts-sync.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-status-vocabulary.sh,test-update-task-status.sh,test-validate-state.sh` is the selector's output for this phase's whole path set.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - field definition
- `agent-system/extensions/core/scripts/validate-state.sh` - known-field entry and Check 17
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - Check 17 cases
- `agent-system/extensions/core/index-entries.json` - `line_count` for the schema; review its `summary`

**Verification**:
- The suites named above pass, subject to the recorded `test-update-task-status.sh` baseline.
- The source-store `validate-state.sh`, run against this repository's own `specs/state.json`,
  reports no Check 17 finding and the same exit status as before the edit.

---

### Phase 2: Writer flags [COMPLETED]

**Goal**: `update-task-status.sh` sets and clears the field without moving task status.

**Tasks**:
- [x] Re-read `update-task-status.sh` at HEAD; task 920 may have added a `--state-file` option.
      If it has, honour it in the new write. *(completed: re-read at HEAD; no `--state-file`
      option exists there, so this sub-step is a no-op)*
- [x] Add `--external-prereq-set=<json-array>`: a wholesale overwrite. A malformed value, a
      missing, empty or non-string key, or an empty array is a hard error (exit 1); the
      empty-array message names the clear flag. *(completed)*
- [x] Add `--external-prereq-clear`: deletes the key, never writing `null` or `[]`. Clearing an
      absent field succeeds. Set and clear together is an error (exit 1). *(completed)*
- [x] Refuse either flag beside `--file-scope-add`, `--research-questions`, `--route-verdict`,
      `--hold-reason`, `--blocked-cause-kind`, `--blocked-cause-detail` or `--depends-on-add`
      (Decision 2). *(completed)*
- [x] Refuse either flag when the call does not resolve to the task's current status, beside the
      `--depends-on-add` check and with the same `edge_only` hint for a `not_started` task.
      *(completed)*
- [x] Widen the `edge_only` refusal guard to accept either new flag as well as
      `--depends-on-add`, keeping the current error wording as a substring. Update the comments
      that call `edge_only` solely a `--depends-on-add` vehicle. *(completed)*
- [x] Add one arm to the no-op branch's chain: a single `state-write.sh --regen-todo` call, with
      the branch's named-`Error:`-then-`exit 2` failure shape. Add the matching dry-run preview.
      *(completed: two arms -- set and clear -- since the two writes are mutually exclusive)*
- [x] Document both flags in the header and usage string, stating that the field never gates and
      why the no-op restriction exists. *(completed)*
- [x] Add suite cases: set, overwrite and clear on a `not_started` task through `edge_only`; set
      on a `researched` task; set on a held task with `hold_reason`, `held_at` and `prior_status`
      unchanged; every refusal above leaving `state.json` byte-identical; `edge_only` with a new
      flag on a non-`not_started` task refused with status unchanged; bare `edge_only` still
      refused; `--dry-run` writing nothing; and a set declaration passing the source-store
      `validate-state.sh` with no Check 4 or Check 17 finding. *(completed: Case 26, 26 new
      assertions, all passing)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-backfill-file-scope.sh,test-dependency-liveness-lib.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-gate-out-self-attribution.sh,test-handoff-dispatch-identity.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts.sh,test-lint-fixture-dependency-declaration.sh,test-lint-lifecycle-status-var.sh,test-orchestrate-batch-gate.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-suggest-next-batch.sh,test-orchestrate-unwind-dispatch.sh,test-please-grant.sh,test-postflight-deploy-gate.sh,test-postflight-landing-gate.sh,test-reconcile-handoff-status.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-skill-base-lifecycle.sh,test-update-task-status.sh` is the selector's output for this phase's whole path set.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - two flags, guards, one no-op arm
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - new case group

**Verification**:
- The suites named above pass, subject to the recorded `test-update-task-status.sh` baseline.
- With neither flag given, every existing case in `test-update-task-status.sh` is unchanged.

---

### Phase 3: Two surfaces and the no-effect proof [COMPLETED]

**Goal**: both surfaces name a declared prerequisite, and admission and dispatch ignore it.

**Tasks**:
- [x] In `orchestrate-suggest-next-batch.sh`, add `render_external_prerequisites <task>`: read the
      task's entry from `$STATE_FILE` and print one indented line per entry using Decision 6's
      label, then repo, anchor and note, with whitespace collapsed. It always returns 0 under
      `set -euo pipefail`, and prints nothing when the field is absent. A malformed value prints
      one line pointing to `validate-state.sh` Check 17. *(completed)*
- [x] Call it after each task line in `render_verdict_evidence()`, and for both members in
      `propose_edge_for_pair()` on every path that does not reach `render_verdict_evidence()`
      (Decision 4), so no pair is rendered twice. *(completed: four return-1 paths each carry
      their own render call)*
- [x] In `orchestrate-predispatch-review.sh`, add Class L after Class K, in its own fail-soft jq
      pass scoped to the candidates: a `-- Class L: ... --` section, one line per entry with the
      same label, and an explicit "0 findings" line. If the read fails, say so instead of printing
      "0 findings". Add the class to the header and correct its class count from eleven to twelve.
      *(completed)*
- [x] Add surface cases to both suites: field present, absent, and malformed; exit status equal
      in all three; the label pinned; the task's rendered line distinct from a `dependencies[]`
      finding and from any `proposed edge:` line; `state.json` byte-identical afterwards.
      *(completed: Case tt/uu/vv in the suggest suite; Scenario 18/19/20 in the predispatch-review
      suite)*
- [x] Add the degradation case to both suites: `repo` naming a nonexistent path, an unreadable
      directory, and a directory holding a truncated `specs/state.json` each render the same line
      apart from the path, with exit status unchanged. *(completed: Case yy and Scenario 21)*
- [x] In the suggest suite, cover the propose-only pair and the `--write-edges` pair (each entry
      rendered once per rendered pair). *(completed: Case ww/xx, scoped to each pair's own
      rendered block since Mode B's separate alternatives search may legitimately re-render one
      member again in a different, equally correct option elsewhere in the same invocation)*
- [x] In `test-orchestrate-batch-admit.sh`, compare verdict output for one fixture with and
      without the field, for an admit and for a defer: byte-identical, same exit status.
      *(completed: EXTERNAL-PREREQ-NO-EFFECT)*
- [x] In `test-orchestrate-cycle-plan.sh`, compare the `--dry-run` dispatch plan with and without
      the field: identical apart from run-specific values such as timestamps, same exit status.
      *(completed: Group 58. Live inspection found `--dry-run` leaves `model`/`dispatch_file`
      null on every row and persists nothing, so the composed JSON is fully determined by
      state.json plus the fixed `--session` value -- no run-specific-value normalization was
      actually needed, unlike `cycle_plan_dispatch_hash()`'s own dispatch-FILE comparison
      elsewhere in the main script. This file was concurrently dirty with another task's
      in-progress work throughout this sub-step; the addition was scoped to a single new,
      self-contained group appended at the end of the file, verified by a full suite run showing
      748 passed, 0 failed, including both that task's own fixture and this one)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-dependency-liveness-lib.sh,test-deploy-ledger-lib.sh,test-force-phases.sh,test-gate-out-self-attribution.sh,test-lint-fixture-dependency-declaration.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-admit.sh,test-orchestrate-batch-gate.sh,test-orchestrate-churn.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-record-decision.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-suggest-next-batch.sh,test-resume-scan-nonconformance.sh,test-session-registry.sh,test-task-readiness-lib.sh,test-validate-state.sh` is the selector's output for this phase's whole path set.

**Scope Hypothesis**: `render_verdict_evidence()` and the propose-only path of
`propose_edge_for_pair()` are taken to be the only places the suggestion script prints a task it
is recommending. Confirm by listing every `echo` of an `/orchestrate` line at HEAD.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - render helper and calls
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` - Class L
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - surface cases
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` - surface cases
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` - verdict comparison
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - dispatch comparison

**Verification**:
- The suites named above pass.
- `git diff` over this phase touches neither `orchestrate-batch-admit.sh` nor
  `orchestrate-cycle-plan.sh`.

---

### Phase 4: Rule text, reference docs and closing checks [COMPLETED]

**Goal**: the rule and reference state the field and that it never gates; the whole change is checked
end to end.

**Tasks**:
- [x] Add a short `external_prerequisites` section to `rules/state-management.md`: what it
      declares, that it is advisory and never affects admission, dependency waves or dispatch,
      that its status is never checked, the two flags, and a pointer to the schema reference.
      *(completed with a deviation: Gate 20's eager-load ceiling had only 29 B of room at plan
      time (82871 of 82900), measured again at 82871/82900 immediately before this edit --
      unchanged, confirming no other concurrent source-store edit had consumed it meanwhile. The
      section states the non-gating property and points to the schema reference, but does NOT
      name the two flags by their exact spelling inline -- that detail lives in the schema
      reference section this rule links to, which does name them. Final measured eager-load
      total after this phase: 82895/82900 B, 5 B of room, `baseline_bytes` unedited)*
- [x] Offset that text by trimming restatement in the same file (the `## File Scope` and
      `## Schema Reference` sections both point to the same reference). First grep the
      source store for tests or lints that pin any wording being cut. Drop no rule.
      *(completed: grepped for the exact pre-existing wording first, found no pin; merged the two
      sections into one `## File Scope and Schema Reference` section, dropping no rule)*
- [x] Add an `### External Prerequisites Field` section to `state-management-schema.md`, plus its
      row in the Project Entry Fields table: shape, anchor convention, writer and its no-op
      restriction with an `edge_only` example, Check 17, the two surfaces, no TODO.md rendering,
      and why no external status is read. *(completed)*
- [x] Add a Class L row to the blocking-versus-advisory table in
      `batch-orchestration-guardrails.md`, marked ADVISORY. *(completed)*
- [x] Correct both files' `line_count` with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only` and their two paths,
      and re-read both entries' `summary` text against the new content. *(completed: both
      existing `summary` strings stayed accurate and needed no edit)*
- [x] Run the end-to-end check in a scratch copy, never on the live store: declare one of the
      description's own examples, validate, render on both surfaces, confirm it admits and appears
      in a `--dry-run` dispatch plan, then clear it. Quote the output in the summary. *(completed
      against a throwaway /tmp sandbox, built the same way the test suites' own fixtures are --
      never against the live specs/state.json; output quoted in the summary)*

**Timing**: 1 hour

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/rules/state-management.md` - new section, offsetting trim
- `agent-system/extensions/core/context/reference/state-management-schema.md` - field reference
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - advisory row
- `agent-system/extensions/core/index-entries.json` - two `line_count` values; review both `summary` fields

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4,20 /home/benjamin/.config/nvim`
  passes (both gates read the source store), with the eager-load total at or under 82,900 B and
  `baseline_bytes` unedited.
- The five directly affected suites pass in source-store mode, subject to the recorded baseline:
  `test-validate-state.sh`, `test-update-task-status.sh`,
  `test-orchestrate-suggest-next-batch.sh`, `test-orchestrate-predispatch-review.sh`,
  `test-orchestrate-batch-admit.sh`.
- Under `/orchestrate`, this phase's own obligation is the scoped check: `verify-touched.sh` over
  the four paths above plus the two items before this one. The deployed-versus-source gates (3, 5
  and 13) stay red until the edits are deployed, so they are deferred by name to the
  orchestration's redeploy checkpoint. The complete gate set is deferred to the orchestration
  close. A standalone run has no such close: redeploy, then run
  `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [ ] A declared prerequisite passes `validate-state.sh`; malformed shapes WARN and exit 0.
- [ ] Set, overwrite and clear work on `not_started`, `researched` and held tasks with no status change.
- [ ] Both surfaces render the shared label, distinct from any dependency edge.
- [ ] Admission verdicts and the dry-run dispatch plan are identical with and without the field.
- [ ] A missing, unreadable or corrupt external repository changes neither output nor exit status.
- [ ] The rule text states the non-gating property and Gate 20 still passes.

## Artifacts & Outputs

- `specs/798_external_prerequisite_declared_and_surfaced/plans/01_external-prerequisite-declaration.md` (this plan)
- `specs/798_external_prerequisite_declared_and_surfaced/summaries/01_external-prerequisite-declaration-summary.md`
- The source-store files listed per phase, all under `agent-system/extensions/core/`

## Rollback/Contingency

The change is additive, so `git revert` of the phase commits, newest first, removes it. Clear the
field from any record that carries it before reverting Phase 2; otherwise Check 4 warns about an
unknown field. If the rule text cannot be fitted under the eager-context ceiling without dropping
a rule, stop and report that rather than raising the ceiling. Discarding uncommitted work follows
the rollback rung in `context/contracts/recovery.md`.
