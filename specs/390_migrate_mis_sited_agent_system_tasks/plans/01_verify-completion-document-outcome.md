# Implementation Plan: Task #390

- **Task**: 390 - Migrate mis-sited agent-system tasks out of BimodalLogic and retire the duplicated upstream record
- **Status**: [IMPLEMENTING]
- **Effort**: 2.25 hours
- **Dependencies**: 391 (agent_system_task_siting_and_target_root) — archived/terminal, satisfied
- **Research Inputs**: specs/390_migrate_mis_sited_agent_system_tasks/reports/01_migration-already-complete.md
- **Artifacts**: plans/01_verify-completion-document-outcome.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 7f27a6b5c

## Overview

The migration this task's description directs has already been executed, in full, through
independently-numbered records rather than through this task's own lifecycle — the research phase
verified all eleven candidate records plus the duplicate-transplant case and found every one
terminal with the acceptance criteria discharged. This plan therefore does not re-perform the
migration (doing so would create duplicate records colliding with the eight that already satisfy
the criteria). It does three things instead: re-derives the completion finding against live state
at implementation time, writes the durable disposition record that gives a future auditor a trail
through this task's own number, and lands the one documentation residual the research identified —
a section in `context/patterns/cross-repo-task-migration.md` naming the outcome class this
migration actually exhibited, namely a tracking record whose goal is achieved by
independently-numbered records.

### Research Integration

Key findings carried into the phase structure:

- **The migration is complete.** BimodalLogic's seven originals plus the four leaked-in items are
  terminal there (abandoned with durable pointers, or completed directly); this repository holds
  the migrated records as `529`, `530`, `532`, `533`, `534`, `535`, `538`, `562`. Re-performing any
  acceptance criterion would duplicate them. Phase 1 re-derives this rather than trusting it.
- **The procedure document already exists** (`cross-repo-task-migration.md`, 159 lines) and matches
  the migration actually performed — the research independently rediscovered its three non-movable
  classes as live cases. It needs an addition, not authoring.
- **The duplicate-transplant case followed this task's own named fail-safe.** The absorbing record
  (`373`) was already terminal when migration ran, so amendment was correctly withheld and the
  migrated duplicate (`562`) was kept open and closed on its own remaining item.
- **One residual the research flagged as unverified is now discharged**, inside this plan dispatch
  rather than deferred to implementation:
  `specs/archive/562_conclusion_stage_drops_null_resolution_entries/records/01_settled-disposition.md`
  was opened and read directly. It confirms the research's account on every point — `373` archived
  at `implemented` and therefore unamendable, transplant item (i) re-derived fresh against
  `specs/436_orient_command_with_scout_agent_retire_review/issues.jsonl` (12 entries, 1 costly /
  8 minor, `implicit_open_count: 9`, 7 proposals, 3 wins), and transplant item (ii) resolved by an
  explicit null-`suggested_channel` clause added to `conclusion-stage.md` and `issue-log.md`.
  Phase 1 does not need to re-open it; the plan records the result instead.
- **The research's own Context Extension Recommendation is this task's work, not a future task's.**
  The report declined to propose wording, saying it "belongs to whichever task next touches that
  file" — and this task's declared `file_scope` names exactly that file, and its description makes
  this record the author of it. Phase 2 therefore writes the section.

### Premise Re-Validation (dispatch-flagged carried figures)

The dispatch flagged seven description lines under the Carried-Figure Discipline. Checked at plan
time against the research report and live state; results stated even where they only confirm:

| Flagged claim | Result |
|---|---|
| "SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**" | **Confirmed and still governing.** `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` exists (159 lines); Phase 2 edits it there, never the `.claude/**` mirror. |
| "their work targets the source store ... and therefore cannot be performed or committed from" BimodalLogic | **Partly refuted, and this is why the task is already done.** The research measured that `768`, `769`, `772` and `774` completed from inside BimodalLogic using absolute paths. The *risk* the description names (relative-pathspec staging) is real; the absolute "cannot" is not. This refutation is the reason four of the eleven never needed migrating. |
| #752's "caller still cannot distinguish outcomes from the message channel" | **Superseded by disposition, not re-verified.** The record carrying it is this repository's `532`, archived at `implemented`. Not this plan's premise to re-derive. |
| "It is the SHAPE that corroborates (exit 0, marker-only on stderr ...)" | **Not re-derived; out of scope.** Same record (`532`) is terminal. No phase here acts on it. |
| "the authoring path the siting-and-target-root record diagnoses as never resolving target_root" | **Confirmed closed.** `391` is archived/terminal here, so the inflow hole the description warned would keep the candidate list "stale-by-construction" is shut. |
| "must be sequenced in that order, never parallelised" (`772` before `783`) | **Moot.** Both are terminal — `772` completed in BimodalLogic, `783` abandoned there with its migrated counterpart `538` archived at `implemented`. No sequencing left to honor. |
| "SPLIT-SCOPE record, a class migration cannot repair" (`778`) | **Confirmed.** `778` was correctly excluded, was never migrated, and reached its own terminus in BimodalLogic independently. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` and no `roadmap_flag` were provided in this dispatch; `specs/ROADMAP.md` was not
consulted and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:

- Re-derive, at implementation time, that the migration this task describes is complete, and that
  the eight migrated records plus the BimodalLogic originals' terminal dispositions still read as
  the research measured them.
- Give this task's own number a durable artifact a future auditor can land on, carrying the
  cross-reference chain to where the work actually went.
- Close the one documentation residual: name, in the procedure document, the outcome class where a
  migration's goal is achieved by independently-numbered records rather than by the tracking record.
- Leave the deployed tree consistent with the source store after the edit.

**Non-Goals**:

- Re-performing any migration step (renumbering, verbatim copying, citation rewriting, terminal
  disposition, `file_scope` rewriting, dependency resolution, title supply). Each is already
  discharged by `529`/`530`/`532`/`533`/`534`/`535`/`538`/`562`; redoing any would create
  duplicates.
- Amending the absorbing record `373`. It is archived at `implemented`; this repository's
  transition model admits no transition out of a terminal state, and the procedure document's own
  fail-safe governs that case.
- Advancing `529`, `530` or `533`. They are legitimately `not_started` and own their future
  lifecycles independently of this task.
- Settling the deploy-path-declaration question (whether BimodalLogic's convention of declaring
  `.claude/**` for gate visibility is better). The description assigns that to the
  `agent_system_task_siting_and_target_root` record, not here.
- Any write against `~/Projects/BimodalLogic`. Its side is already terminal and archived.

## Decisions

- **Terminal status chosen: COMPLETED, not ABANDONED.** The research recommended closing as
  superseded and explicitly left the status to whoever applies it. This plan delivers real
  deliverables under this task's own number (the disposition record and the procedure-document
  section), so the ordinary implementation terminus is the honest one; ABANDONED would misdescribe
  a task that shipped work. This is surfaced as a non-blocking `user_decision` — the plan is
  executable either way, and the alternative only changes the closing transition, not any phase.
- **The disposition carrier is a `records/` file, not the task description.** `plan-format.md`'s
  correction-target rule names both as sanctioned; a `records/` file is additive, needs no
  `state.json` description rewrite, and matches the precedent set by `562`'s own
  `records/01_settled-disposition.md`.
- **No phase hand-edits `specs/state.json` or `specs/TODO.md`.** The declared `file_scope` names
  them, but the only state mutation this task needs is the status transition and artifact link that
  `/orchestrate`'s own postflight performs. Hand-editing either would duplicate that writer, and
  `TODO.md` is generated from `state.json` in any case.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Live state has drifted since the research pass (2026-12-01), invalidating the "already complete" finding | H | L | Phase 1 re-derives every row of the research's two tables from `state.json`/`specs/archive/**` before anything is written; a mismatch stops the phase and reports rather than proceeding |
| A concurrent writer collides on `state.json`/`TODO.md` | M | M | No phase edits either file; the only writer is postflight. Sibling task 664's declared scope (refresh command/skill/script and its matcher test) is disjoint from every path this plan declares |
| The cross-repo half of this task's scope is invisible to the local overlap gate (the description states this explicitly) | M | L | No phase writes to BimodalLogic at all, so the blindness carries no live risk for this plan |
| The procedure-document section drifts into record-versioning or task-number language, both barred outside `specs/**` | M | M | Phase 2's task list states the constraint inline: durable anchors (`project_name` slugs, the named source-store file) only, no task numbers, no "previously/no longer" framing |
| The pre-existing baseline gate failure is mistaken at implementation time for a regression this task caused | M | M | The measured baseline and its starting commit are recorded below and in both phases' criteria, phrased baseline-relative rather than as an absolute clean pass |

### Measured baseline for the gate this plan's criteria name

Measured at plan time against the starting commit `7f27a6b5c`, over this plan's Phase 2 declared
path set, with the invocation the criteria name:

```
bash agent-system/extensions/core/scripts/verify-touched.sh \
  agent-system/extensions/core/context/patterns/cross-repo-task-migration.md \
  agent-system/extensions/core/index-entries.json
```

Result: **101 passed, 1 failed (0 expected, 1 NEW), 0 skipped, 102 total** — not green. The single
failure is `.claude/scripts/tests/test-stall-reprompt-wiring.sh` (21 passed, 3 failed internally;
the failing discrimination anchor reads "Move 3 region does not appear to read .verdict"). It is
pre-existing, lies outside every path this plan declares, and is unrelated to this task's subject.
Note also that the selector's output for this path set is **mixed** — `__FULL_SWEEP__` for the
markdown file alongside six real suites for `index-entries.json` — so the narrowed invocation
runs the whole 102-suite battery in practice rather than six suites.

Every criterion below that names this gate is therefore phrased baseline-relative: **no suite
failing beyond `test-stall-reprompt-wiring.sh`, and no increase past 1 failed / 101 passed.** An
implementer must re-measure the baseline at the commit the phase actually starts from rather than
inheriting these numbers, since another task may legitimately fix or add to them in the interim.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel; this plan is a strict chain, so none do.

### Phase 1: Re-derive the completion finding and author the disposition record [COMPLETED]

**Goal**: Confirm against live state that the migration is complete and the dispositions still
stand, then leave a durable artifact under this task's own number carrying the cross-reference
chain to where the work went.

**Tasks**:

- [x] Re-derive this repository's side: for each of `529`, `530`, `532`, `533`, `534`, `535`, `538`,
      `562`, read its status from `specs/state.json` (`active_projects`) or confirm its archived
      directory under `specs/archive/`. Expected at plan time: `529`, `530`, `533` active and
      `not_started`; `532`, `534`, `535`, `538`, `562` archived. *(completed: confirmed exactly as
      expected on 2026-12-01 — 529/530/533 active/not_started, 532/534/535/538/562 present under
      specs/archive/ with full lifecycle directories)*
- [x] Re-derive the BimodalLogic side read-only: confirm none of `730`, `741`, `752`, `753`, `767`,
      `768`, `769`, `770`, `772`, `774`, `777`, `783` is present in that repository's
      `active_projects`, resolving by `project_name` slug and not by number (numbers are reused
      there after archival, so a number lookup resolves to unrelated later tasks). *(completed: all
      twelve project_name slugs confirmed absent from BimodalLogic's active_projects on 2026-12-01)*
- [x] Confirm no duplicate `project_number` exists in this repository's `state.json`, and record
      `next_project_number`'s current value as read in this phase (do not carry a value read
      earlier — the description records two measured collisions from exactly that mistake).
      *(completed: 113 active_projects, 113 distinct project_number values, no duplicates;
      next_project_number read as 752, max active number 751)*
- [x] Confirm `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` exists
      and note its line count as read now (159 at plan time). *(completed: confirmed present,
      still 159 lines, immediately before Phase 2's edit)*
- [x] Write `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md` recording:
      the finding that the migration completed outside this task's lifecycle; the mapping from each
      BimodalLogic original to its counterpart here; the procedure document as the durable anchor;
      the duplicate-transplant fail-safe outcome (including that `562`'s own
      `records/01_settled-disposition.md` was read directly at plan time and corroborates it); the
      re-derived figures from the steps above with the date they were taken; and the three migrated
      records that remain legitimately open work of their own. *(completed)*
- [x] If any re-derivation above contradicts the research's tables, STOP: do not write a
      disposition record asserting a completion that no longer holds. Record the mismatch via
      `issue-record.sh` and report it in the handoff as a blocker instead. *(completed: no
      contradiction found; all re-derivations matched the research's tables exactly)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for
this phase's one declared path, which lies wholly under `specs/**` and is not a report/plan/summary
artifact, so per plan-format.md's sub-case (a) the honest covering check is the `prose` row's diff
read-through and no suite covers the file.

**Scope Hypothesis**: this phase assumes the eight migrated records carry the statuses the research
tabulated (three `not_started`, five archived) and that no BimodalLogic original remains active.
Both are hypotheses measured 2026-12-01, not facts — the first two task items confirm them against
live state before the record is written, and a mismatch stops the phase.

**Files to modify**:

- `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md` - created by this phase; no existence obligation (it does not exist yet, confirmed at authoring time)

**Verification**:

- `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md` exists, is non-empty,
  and names all eight counterpart records plus the procedure document path.
- Diff read-through confirms the only changed path is that one file, wholly under `specs/**`.
- Every figure in the record is annotated with the date it was re-derived in this phase, with no
  figure carried verbatim from the research report without such an annotation.

---

### Phase 2: Add the superseded-tracking-record outcome to the procedure document [COMPLETED]

**Goal**: Name, in the migration procedure document, the outcome class this migration actually
exhibited — a tracking record whose goal is achieved by independently-numbered records — so a
future reader recognizes and reports it without re-deriving the conclusion from scratch.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` in full
      immediately before editing (a sibling task is dispatched this same cycle; its declared scope
      is disjoint, but re-reading is the territory contract's requirement regardless). *(completed:
      re-read in full on 2026-12-01, confirmed 159 lines before this phase's edit)*
- [x] Add one new section describing the outcome: the individual records that need moving may be
      filed, carried through their own lifecycles, and closed under their own numbers
      independently of the record that tracks the migration, leaving the tracking record's goal
      achieved with none of its own artifacts showing it. State how to recognize it (resolve each
      candidate by `project_name` slug in both repositories rather than by number, since numbers
      are reused after archival) and what to do (report the chain and close the tracking record,
      rather than re-performing steps that would duplicate the already-migrated records).
      *(completed: added "When the tracking record's own goal outlives its own artifacts" section)*
- [x] Place the section under its own heading, outside the three non-movable classes — it is an
      outcome, not a reason a record cannot move. Keep the document's existing heading structure
      and its "When a record must move" readability test untouched. *(completed: new section placed
      after "## Order of operations" at the end of the document; diff confirms pure addition, no
      existing heading touched)*
- [x] Observe both deliverable-content rules for this path, which lies outside `specs/**`: no task
      numbers of either repository (use durable anchors — `project_name` slugs, the named
      source-store file), and no record-versioning or relative-to-the-past framing ("previously",
      "no longer", "this is now a fourth case"). State the current design only. *(completed:
      check-task-references.sh reports 0 occurrences; diff read-through confirms no
      record-versioning framing)*
- [x] Do not edit `agent-system/extensions/core/index-entries.json` in this phase. Its
      `patterns/cross-repo-task-migration.md` entry's `line_count` (159 at plan time) drifts as a
      consequence of the edit above; it is declared here because the quantity moves here, and
      reconciled by Phase 3's regeneration. *(completed: index-entries.json left untouched this
      phase; file now 184 lines, up from 159, reconciliation deferred to Phase 3)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/cross-repo-task-migration.md agent-system/extensions/core/index-entries.json` covers this phase's declared set via suites `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh` (run at plan time over the whole declared set in one invocation; the selector's output is mixed, so the real suite names are claimed here and the `__FULL_SWEEP__` token is not).

**Scope Hypothesis**: this phase assumes the edit is one added section to a single existing
159-line file, moving only that file's own `line_count` and no other derived quantity. Confirm by
re-reading the file immediately before editing and by checking Phase 3's regeneration output for
any index entry other than `patterns/cross-repo-task-migration.md` reporting drift.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` - add the new outcome section; confirmed present at authoring time (159 lines). If it is absent when this phase runs, STOP and report — do not re-create it, since its absence would mean the migration record's own prior deliverable was removed and that fact needs reporting, not silent repair.
- `agent-system/extensions/core/index-entries.json` - declared as the coupled generated surface whose `patterns/cross-repo-task-migration.md` `line_count` the edit above moves; not edited by this phase. `check-extension-docs.sh` Rule R is advisory in this repository (no `pre-commit` hook is installed, verified at authoring time), so reconciliation legitimately lands in Phase 3's regeneration.

**Verification**:

- The new section exists, carries its own heading, and sits outside the three non-movable-class
  sections; the document's pre-existing headings are unchanged.
- `bash .claude/scripts/check-task-references.sh` (or an equivalent targeted scan) reports no
  task-number citation in the edited file.
- Diff read-through confirms no "previously/no longer/formerly" framing and no page-level version
  label in the added text.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/cross-repo-task-migration.md agent-system/extensions/core/index-entries.json`
  reports **no suite failing beyond `test-stall-reprompt-wiring.sh`** and no increase past the
  baseline measured at the phase's own starting commit (1 failed / 101 passed at `7f27a6b5c`; re-measure
  rather than inheriting). An absolute clean pass is not the criterion — that gate is not green at
  the starting commit.
- The deployed-vs-source drift gate is **deferred by name to Phase 3**: `index-entries.json`'s
  `line_count` is knowingly stale at the end of this phase and `.claude/`'s mirror of the edited
  file is knowingly behind the source store, so `verify-deploy.sh`'s drift check cannot pass here
  and is not claimed. Phase 3's regeneration discharges it.

---

### Phase 3: Regenerate the deployed tree and close out [COMPLETED]

**Goal**: Bring the deployed tree and the derived index back into agreement with the source store,
and discharge this task's verification obligation.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the source
      store, which also auto-repairs `index-entries.json`'s `line_count` for the file Phase 2
      edited. *(completed: deploy-headless.sh exited `RESULT=landed_verify_clean`, 42 checks / 0
      failures)*
- [x] Confirm the regenerated `.claude/context/patterns/cross-repo-task-migration.md` matches the
      source-store file, and that `index-entries.json`'s entry for it now reports the file's actual
      line count. *(completed: byte-identical via diff; line_count field now 184, matching the
      file's actual line count)*
- [x] Confirm the regeneration repaired no index entry other than
      `patterns/cross-repo-task-migration.md` — any other repair means a quantity moved that Phase
      2's Scope Hypothesis did not anticipate, and is reported rather than absorbed silently.
      *(completed: `git diff --stat` on index-entries.json shows exactly 1 line changed — the
      line_count field for this one entry — no other repair)*
- [x] Run the scoped touched-path check over this task's touched paths and record its verdict
      against the re-measured baseline. *(completed: verify-touched.sh --task-dir ... over both
      touched paths reports 102 passed, 0 failed — no new failure and an improvement on the plan's
      recorded 101/1 baseline at 7f27a6b5c; the markdown path classified owed-not-paid, deferred to
      the once-per-batch close per this dispatch's Batch Gate Deferral directive)*
- [x] Record any issue or win encountered across all three phases via `issue-record.sh` as it
      arises, and state explicitly in the handoff if there was genuinely nothing to record.
      *(completed: one win recorded in Phase 2 for the gate-count improvement; no other issue or
      win arose across any of the three phases)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - written here by the regeneration, reconciling the `line_count` drift Phase 2 declared

**Verification**:

- `deploy-headless.sh` exits 0, and the deployed copy of the edited file is byte-identical to the
  source-store original.
- `index-entries.json`'s `patterns/cross-repo-task-migration.md` entry's `line_count` equals the
  file's actual line count, and no other entry was repaired by the regeneration.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths reports **no suite
  failing beyond `test-stall-reprompt-wiring.sh`** and no increase past the baseline re-measured at
  this phase's own starting commit. Phrased baseline-relative deliberately: that gate is not green
  at `7f27a6b5c`, so an absolute clean pass is not an available criterion.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`, source-store path
  `agent-system/extensions/core/scripts/verify-deploy.sh`) is **explicitly deferred to the
  orchestration close** rather than invoked independently as this phase's own criterion — this
  phase runs under `/orchestrate`, whose Move 4 owns that discharge once per invocation. The
  deployed-vs-source drift check Phase 2 deferred by name is discharged here by the regeneration
  above, which is what makes that close-time run able to pass.

---

## Testing & Validation

- [ ] Every row of the research report's two tables re-derived against live state in Phase 1, with
      the date of re-derivation recorded.
- [ ] `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md` exists and carries
      the full cross-reference chain (eight counterpart records, the procedure document, the
      duplicate-transplant fail-safe outcome).
- [ ] The procedure document's new section exists, is free of task-number citations and
      record-versioning language, and leaves the pre-existing heading structure intact.
- [ ] Source store and deployed tree agree for the edited file; `index-entries.json` reports its
      true line count.
- [ ] The narrowed gate reports no failure beyond the recorded baseline, re-measured at each
      phase's own starting commit.
- [ ] No write of any kind landed against `~/Projects/BimodalLogic`.
- [ ] No duplicate `project_number` in `specs/state.json`, and `next_project_number` unchanged by
      this task (it allocates nothing).

## Artifacts & Outputs

- `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md` — durable disposition
  record and cross-reference chain.
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` — one new outcome
  section.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`.
- The regenerated `.claude/` tree.
- `specs/390_migrate_mis_sited_agent_system_tasks/summaries/01_*-summary.md` — written at
  implementation close.

## Rollback/Contingency

- Phase 1 writes one new file under `specs/**`; reverting is deleting it. Nothing else is touched,
  so a Phase 1 abort leaves the tree as it started.
- Phase 2 is a single-file additive markdown edit. If the added section proves wrong or unwanted,
  revert that one file with a targeted checkout of its last committed state (take a
  `git-snapshot.sh --no-revert` checkpoint first if the tree is dirty — never the default
  reverting form, which a sibling task is live on this tree) and re-run Phase 3's regeneration to
  restore agreement.
- Phase 3 is idempotent: `deploy-headless.sh` regenerates from the source store, so re-running it
  after any source-store revert restores consistency. A failed regeneration leaves the source store
  authoritative and is recoverable by fixing the source file and re-running.
- If Phase 1's re-derivation contradicts the research finding, the correct contingency is to stop
  and report rather than to fall back on re-performing the migration: the records that already
  exist would collide with anything re-created.
