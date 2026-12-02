# Implementation Plan: Task #481

- **Task**: 481 - Migrate the mis-sited agent-system task delta (the 32-record-and-growing backlog left by #390)
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: 390 (shared-file-territory serialization edge on `specs/state.json`; #390 is `[COMPLETED]`, so the edge is discharged)
- **Research Inputs**: specs/481_migrate_mis_sited_agent_system_task_delta/reports/01_migration-delta-already-discharged.md
- **Artifacts**: plans/01_disposition-and-outstanding-fold.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The ruling pass this task was created to perform has already happened, outside this task's own
lifecycle, and plan-time re-measurement confirms it: every one of the 58 BimodalLogic record
numbers named across this task's description, its two amendments, and its research report is
terminal in BimodalLogic as of 2026-12-01. This plan therefore does not re-run Phase 1 as a
ruling pass — re-deriving a move/fold/abandon verdict for a record that is already terminal and
already carries a `migrated_from` audit trail is precisely what the procedure document's "When
the tracking record's own goal outlives its own artifacts" section rules against. Instead the
plan does the three things that genuinely remain: it executes the one outstanding ruling the
2026-11-08 wholesale batch did not apply (the #453/#546 same-repository duplicate), it writes the
durable disposition record the procedure document prescribes for a tracking record in this
position, and it documents the `migrated_from` provenance shape that ~35 migrated records now
carry as an undocumented emergent convention.

### Research Integration

The research report's central finding — that the delta is discharged — was re-verified
independently at plan time rather than inherited, because the dispatch's Premise Re-Validation
section requires it and because the report's own figures are a month newer than the description
but still a carried figure. Results, all measured 2026-12-01 against live state at starting
commit `e3452aa8470980cf6797fcb3ec0e2404618433c0`:

| Claim re-checked | Plan-time measurement | Verdict |
|---|---|---|
| Zero non-terminal mis-sited `meta` records remain in BimodalLogic | BimodalLogic `active_projects` holds exactly one `task_type: meta` record (#993, `completed`, two BimodalLogic-local paths). Zero active records of any task_type declare an `agent-system/` path; zero declare a `.claude/` path. 86 active records total | **Confirmed** |
| Every named record number is terminal | All 58 checked individually across `active_projects` / `completed_projects` / `archived_projects` in both `specs/state.json` and `specs/archive/state.json`: 41 `abandoned`, 17 `completed`, 0 non-terminal | **Confirmed** |
| "44 distinct numbers" named | Re-derived: 32 (original list) + 8 (the predecessor record's own set, including 753) + 7 (2026-11-05 amendment) = **47** description-named distinct; **58** including the report's own additions (891, 892, 904, 912-914, 919-923) | **Corrected** — the report's 44 is low; use 47/58 |
| #453 and #546 are both open duplicates | Both in `active_projects`, both `not_started`, both citing `iss_1791766528048_mRmvAU` | **Confirmed** |
| #472 and #556 are both completed | Both `completed` | **Confirmed** |
| #391, #401, #457 are completed (prevention landed) | All three `completed`; #390 `completed` | **Confirmed** |
| #826's 12,222-vs-8,124 size reading, and #453 as the absorbing record | #546 (ex-#826) is now **14,217** characters against #453's **8,124** — #546 has grown and is the larger record. #453 still declares the wider `file_scope` (4 paths vs 2), but not a strict superset: #546 declares `index-entries.json`, which #453 does not | **Materially changed** — the fold direction is no longer settled by the 2026-11-04 amendment's reading and must be ruled fresh |
| "nvim #858" is the argv-overflow record | 858 is the BimodalLogic number; the record here is **#475** `audit_evidence_gate_internal_argjson_spill_bypass`, status `completed`. The 2026-11-05 amendment already flagged this reference error | **Confirmed, correction owed** |
| `migrated_from` is undocumented in the procedure document | `grep migrated_from agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` returns nothing; the document's 16 headings carry no "Recording the migration" section | **Confirmed** |
| 35 migrated counterparts exist | A `migrated_from.repo == "BimodalLogic"` join across both state files returns exactly 35 records (nvim #528-#562) | **Confirmed** |

One further premise the research did not test, found at plan time and load-bearing for
sequencing: `git-commit-scoped.sh`'s V10 Containment guard compares every staged pathspec against
the dispatching task's declared `file_scope`, widened only by the task's own resolved directory,
the two fixed literals `specs/state.json` and `specs/TODO.md`, and declared derived-output
prefixes. Task 481's `file_scope` is `["specs/state.json", "specs/TODO.md"]`. A source-store edit
under `agent-system/**` would therefore be **silently dropped from the commit** with a WARN and a
non-fatal `scope excursion` issue record — drop-and-warn, never refuse. Phase 3's edits are
sequenced behind a `file_scope` widening in Phase 1 for exactly this reason.

### Prior Plan Reference

No prior plan for this task. The predecessor record #390's own plan
(`specs/390_migrate_mis_sited_agent_system_tasks/plans/01_verify-completion-document-outcome.md`)
is the structural model this plan follows, because #390 reached the identical position — a
tracking record whose migration completed outside its own lifecycle — and its three-phase shape
(disposition record, procedure-document amendment, redeploy-and-close) is the documented
response. Effort calibration is taken from it: #390's three phases were estimated at
0.75 + 1.0 + 0.5 hours. This plan adds a fourth, heavier phase (the fold, which mutates two live
records) and estimates 1.25 hours for it.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and `roadmap_flag` is not
set, so no roadmap consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- Execute the one outstanding ruling from the 2026-11-04 amendment that the 2026-11-08 wholesale
  batch did not apply: resolve the #453/#546 same-repository duplicate by a transplant-then-retire
  fold, with the direction ruled fresh rather than inherited.
- Write a durable disposition record under this task's own number, naming the full
  BimodalLogic-to-here cross-reference chain for all 58 named numbers, so a future reader who
  lands on this task number does not re-derive the mapping or re-run a discharged ruling pass.
- Discharge this task's acceptance criteria (1)-(7) by citation and re-derived measurement rather
  than by re-performing any migration step.
- Close the documentation gap the research identified: the `migrated_from` provenance shape that
  ~35 migrated records carry is an emergent convention with no documented schema.

**Non-Goals**:

- Re-running the per-record ruling pass over records that are already terminal. The procedure
  document's "When the tracking record's own goal outlives its own artifacts" section rules this
  out explicitly: re-filing or re-abandoning an already-terminal record creates a duplicate
  colliding with the one that already exists.
- Running `audit-task-proposals.sh` over the backlog. No new `active_projects` project_number is
  introduced by this plan, so `state-write.sh`'s audit-evidence gate does not fire at all
  (measured: that gate fires only when a write introduces a genuinely new `active_projects`
  project_number; every status update, artifact link and `file_scope` edit is unaffected).
- Re-deciding the cross-repo `file_scope`-declaration question. It is #401's, and #401 is
  `completed`; no Group B record in this delta needed it, because the one genuinely mixed-scope
  record resolved by ordinary scope stripping.
- Prevention. This task is remediation. Prevention of the authoring hole is #391's, and of the
  conclusion stage's channel-(b) filing site is #391's and #402's.
- Reopening #472 or #556 to settle the "canonical blockers shape" scope question. Both are
  `completed`; the question is spot-checked and recorded, not litigated.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The fold is executed in the direction the 2026-11-04 amendment stated, losing content, because #546 has grown to 14,217 characters against #453's 8,124 since that amendment was written | H | M | Phase 1 rules the direction fresh from a full read of both records, with the measured sizes recorded as a hypothesis to confirm, not a conclusion. The amendment's own direction is cited as a prior reading that plan-time measurement has already contradicted on its stated grounds |
| The abandoned side of the fold leaves a dangling dependency edge. #546 declares `dependencies: [453]`; if #453 is the retired side, that edge points at an abandoned record | M | M | Phase 1 resolves every dependency edge explicitly per the predecessor record's constraint (8), and re-checks #453's own `dependencies: [328]` (#328 is `completed`, so that edge is already satisfied) |
| The BimodalLogic #826 cross-repo provenance is lost if #546 is the retired side, because the `migrated_from` block lives only on #546 | M | M | Phase 1 carries the `migrated_from` block onto whichever record survives, so the cross-repo audit trail survives the fold regardless of direction |
| Phase 3's source-store edits are silently dropped from the commit by V10 Containment, and the phase appears to succeed | M | H without mitigation | Phase 1 widens 481's `file_scope` to admit both Phase 3 paths before Phase 3 runs; Phase 3's verification reads `git show --stat HEAD` to confirm both paths are actually present in the commit rather than trusting the commit's exit status |
| Phase 3's source-store prose lands task-number references or record-versioning language, which `.claude/rules/no-task-references-in-deliverables.md` and `no-record-versioning-in-deliverables.md` both forbid outside `specs/**` | M | M | Phase 3 writes the `migrated_from` subsection with field shapes and a schematic example only, never a real record number or a "previously undocumented"-shaped phrasing; gate 3/gate 4 coverage is named in its verification |
| `index-entries.json`'s `line_count` for the edited file drifts, and the drift is deferred to the redeploy phase where it is detected as a failure rather than a repair | L | M | Phase 3 declares `index-entries.json` in its own `Files to modify` and reconciles the `line_count` in that same phase, because `test-index-entries-schema.sh` is inside Phase 3's own resolved covering battery. Phase 4's regeneration then confirms it repairs nothing further |
| A newly-filed BimodalLogic recurrence appears between this plan's authoring and its implementation, as happened twice before | M | M | Phase 2's first task re-derives the frozen set from BimodalLogic's live state rather than from this plan's table; a new recurrence is dispositioned by the same test (verify its current status before assuming it needs action), and recorded in the disposition record rather than silently absorbed |
| A future backlog audit misreads the surviving fold record and the retired one as unrelated defects, because their titles share no distinctive wording | M | M | The shared `iss_1791766528048_mRmvAU` originating id is cited explicitly in the survivor's description and in the retired record's abandonment note, as the only durable anchor a mechanical title check would not find |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: Phase 2's
disposition record must cite Phase 1's fold outcome, Phase 3's `file_scope` admission is
established in Phase 1, and Phase 4 regenerates the tree Phase 3 edited.

---

### Phase 1: Rule and execute the outstanding fold, and widen this task's own file_scope [COMPLETED]

**Goal**: Resolve the one genuine open duplicate in this repository's own task space — the
#453/#546 pair the 2026-11-08 batch created by processing a ruled fold as a uniform move — and
make this task's own `file_scope` admit the source-store paths Phase 3 edits.

**Tasks**:

- [x] Re-measure both records before ruling: description character counts, `file_scope` arrays,
      `dependencies`, `title`, `created`, and the presence of a `migrated_from` block on each.
      Record the figures; do not inherit this plan's table. *(completed: #453=8,124 chars,
      file_scope 4 paths, deps [328], no migrated_from; #546=14,217 chars, file_scope 2 paths,
      deps [453], migrated_from BimodalLogic #826 present)*
- [x] Read both descriptions in full. The 2026-11-04 amendment ruled the absorbing record on two
      grounds — larger size and superset `file_scope` — and plan-time measurement has contradicted
      the first (#546 is now larger) and weakened the second (#453 declares 4 paths to #546's 2,
      but #546 declares `agent-system/extensions/literature/index-entries.json`, which #453 does
      not). Rule the direction fresh and state the grounds in the retired record's abandonment
      note. Treat record size as one signal among several, in both directions, exactly as that
      amendment itself instructs. *(completed: ruled #546 the survivor, reversing the 2026-11-04
      direction — #546's three-site degraded/fallback_tier measurement directly contradicts #453's
      premise that literature-briefing.sh's banner guard is a defect; grounds recorded in both
      records' descriptions)*
- [x] Transplant into the surviving record everything the retired one holds that the survivor does
      not, before retiring anything — the predecessor record's "Duplicates: transplant before
      abandoning" rule. Look specifically for the two things it names: independent corroboration
      from a different run, and a live disagreement where the two records reach opposite
      conclusions on a sub-question. Transplant under a dated `FOLDED IN` heading, the shape the
      2026-11-04 and 2026-11-05 folds already used. *(completed: #546 now carries a "FOLDED IN
      2026-12-01" heading naming the three banner variants, the candidate directive text, the
      #328/#437 territory-edge findings, and the live disagreement over the banner-guard defect
      claim, surfaced rather than discarded)*
- [x] Carry the `migrated_from` block (`repo: BimodalLogic`, `project_number: 826`,
      `migrated: 2026-11-08`, and the rest of its fields verbatim) onto the surviving record if
      the survivor does not already hold it, so the cross-repo audit trail is not lost with the
      retired side. *(completed: #546 already held this block natively, since it is the
      ex-BimodalLogic #826 migrated record — no copy needed)*
- [x] Union the two `file_scope` arrays onto the survivor, keeping source-store paths only. This is
      the predecessor record's constraint (7) applied to a fold rather than a move, and is not a
      defect repair. *(completed: 5 unioned source-store paths on #546)*
- [x] Resolve every dependency edge explicitly (constraint (8)): #546 declares
      `dependencies: [453]` and #453 declares `dependencies: [328]`. If #453 is the retired side,
      #546's edge becomes a pointer to an abandoned record and must be rewritten or dropped with a
      stated reason. #328 is `completed`, so that edge is already satisfied and may be left or
      dropped — state which, and why. *(completed: #546's self-referential edge to #453 dropped
      (merged, not a real dependency); #453's edge to #328 dropped as already-satisfied, recorded
      in #453's abandonment note)*
- [x] Retire the non-surviving record by setting its status terminal with a durable pointer
      (constraint (4)): pair the surviving record's number with its `project_name` slug AND the
      shared `iss_1791766528048_mRmvAU` id, never a bare number. Both records' titles share no
      distinctive wording, so the entry id is the only anchor a future mechanical check would find.
      *(completed: #453 set `abandoned` with a pointer to #546
      literature_search_zero_result_degraded_contract + the shared entry_id)*
- [x] Widen this task's own `file_scope` from `["specs/state.json", "specs/TODO.md"]` to
      additionally admit `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`
      and `agent-system/extensions/core/index-entries.json`, so Phase 3's edits are not silently
      dropped by `git-commit-scoped.sh`'s V10 Containment guard. Both additions are specific file
      paths, not directory declarations, so `validate-state.sh` Check 8's coarse-declaration lint
      (whose pre-filter is structural on a trailing slash) does not flag them. *(completed: already
      present — the planner had already widened 481's own file_scope to 6 entries at plan-creation
      time, including both Phase 3 paths, `__WHOLE_TREE__`, and the disposition-record path; no
      further write needed, confirmed by re-reading specs/state.json)*
- [x] Perform all three state mutations through `state-write.sh` with `--regen-todo`, never by
      hand-editing `specs/state.json` and never by wholesale `.active_projects = [...]`
      assignment. No `--audit-verdict` or `--audit-override` is needed: the audit-evidence gate
      fires only on a write that introduces a genuinely new `active_projects` project_number, and
      this phase introduces none. *(completed: three targeted `+=`-style state-write.sh calls, plus
      a regen-todo pass; no new project_number introduced, so the audit-evidence gate never fired)*
- [x] Record any issue or win via `issue-record.sh` as it arises. *(completed: two wins recorded —
      the fold-direction reversal and the roadmap-regression fix below — plus one minor issue for
      an unrelated exec-bit skip observed during verification)*
- [x] *(deviation: added, not in original task list)* Fix a `validate-state.sh` regression:
      abandoning #453 orphaned a reference to it in `roadmap_milestones` M20's batch, producing a
      new Check 13 warning. Rewrote that batch to `[437, 546]` with an updated description/
      rationale, restoring the 6-warning baseline (0 FAIL).

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md`
covers this phase's declared set in full — the selector, run once at plan time over the whole
declared set against the deployed corpus, resolves it to 94 real suite basenames with no sentinel,
a genuine narrowing of the 226-suite corpus that `verify-touched.sh` runs in its entirety, so the
claim here is that whole resolved battery rather than any hand-picked subset of it.

**Scope Hypothesis**: This phase asserts that exactly two records (#453 and #546) are open
duplicates needing a fold, that #546 is the larger record at 14,217 characters against #453's
8,124, and that #453's `file_scope` is wider but not a strict superset. Confirm each by
re-measuring both records before ruling; if a third record in this repository also cites
`iss_1791766528048_mRmvAU`, or if the sizes have moved again, the ruling changes and the new
figures are recorded rather than the plan's.

**Files to modify**:

- `specs/state.json` - the fold's two record mutations (transplant into the survivor, terminal
  status plus durable pointer on the retired side), the dependency-edge resolution, and this
  task's own `file_scope` widening
- `specs/TODO.md` - regenerated from `specs/state.json` by `state-write.sh --regen-todo`; never
  hand-edited

**Verification**:

- Exactly one of #453 / #546 remains non-terminal in `active_projects`, and the other carries a
  terminal status with an abandonment note naming the survivor's slug and
  `iss_1791766528048_mRmvAU`.
- The surviving record carries the `migrated_from` BimodalLogic #826 block and the unioned
  source-store-only `file_scope`.
- No record in `active_projects` declares a `dependencies` edge pointing at the retired record.
- This task's own `file_scope` holds four entries, including both Phase 3 paths.
- `bash .claude/scripts/validate-state.sh` exits 0 with **0 FAIL and no warning beyond the six
  measured at starting commit `e3452aa8470980cf6797fcb3ec0e2404618433c0`**: `audit_override`
  unknown-entry-field, `audit_verdict` unknown-entry-field, the `file_scope` visibility aggregate
  (3 missing-key of 75 non-terminal), and the three per-record `file_scope missing_key` warnings
  for 679, 730 and 731. The gate's scope (every record in the file) exceeds this phase's edit
  scope (two records plus this task's own entry), and it was not clean at the starting commit — it
  reported 14 pass / 6 warn / 0 fail — so this criterion is baseline-relative, not absolute. A
  seventh warning, or any FAIL, is this phase's regression.
- `bash .claude/scripts/verify-touched.sh --task-dir specs/481_migrate_mis_sited_agent_system_task_delta specs/state.json specs/TODO.md` reports no failure new relative to the
  baseline it re-measures at run start.

---

### Phase 2: Author the disposition record [COMPLETED]

**Goal**: Write the durable cross-reference record the procedure document prescribes for a
tracking record whose goal was reached outside its own artifacts, discharging this task's
acceptance criteria by citation and re-derived measurement rather than by re-performing any
migration step.

**Tasks**:

- [x] Re-derive the frozen set from BimodalLogic's live `specs/state.json` and
      `specs/archive/state.json` rather than from this plan's table, using the same two derivation
      queries the task description names. A record newly filed since this plan was authored is
      dispositioned by the same test applied to #904 and #912-923 — verify its current status
      before assuming it needs this task's action — and is named in the record with its reason.
      *(completed: BimodalLogic's live `active_projects` holds exactly one `meta` record, #993,
      already completed and not mis-sited; no newly-filed recurrence found)*
- [x] Build the mapping table by joining on `migrated_from.repo == "BimodalLogic"` across this
      repository's `specs/state.json` and `specs/archive/state.json`, which resolves 35 of the
      named numbers mechanically and exactly. Resolve the remaining numbers by `project_name`
      slug, never by number, per the procedure document's explicit instruction that numbers are
      reused after archival in each repository's own space. *(completed: 35-record batch table in
      records/01_disposition.md Section 2a, re-derived via direct jq join, not copied from the
      report)*
- [x] Record each remaining number under its actual disposition class, not forced into
      move/fold/abandon. Four classes are already measured: the eight that **completed in place**
      (a BimodalLogic session edited the nvim source store directly via its absolute path and
      closed its own record without relocating it) — this is the procedure document's own
      "Already complete" non-movable class, observed in practice; the records explicitly folded or
      abandoned-as-covered ahead of the batch; the slug-pointer migrations filed after the batch;
      and #784, the retire-side tracker that was reconciled rather than duplicated or blindly
      migrated. *(completed: Sections 2b-2e of the disposition record; found a fifth class not
      named in this task bullet — 6 explicitly-ruled-ahead-of-batch records, not the folded/
      abandoned subset alone, since 886/887/888 were MOVED not folded or abandoned)*
- [x] State the re-derived counts rather than inheriting the research report's: 47 distinct
      description-named numbers (32 + 8 + 7, not 44), 58 including the report's own additions, all
      58 measured terminal. Name the report's figure as the one being corrected and the derivation
      that replaces it. *(completed: Section 1 of the disposition record)*
- [x] Record the fold outcome from Phase 1 — which record survived, on what grounds, what was
      transplanted, and the retired side's durable pointer — as the duplicate-transplant outcome
      the procedure document requires the disposition record to name. *(completed: Section 4)*
- [x] Spot-check, do not re-litigate, the #556/#472 overlap: read both completed records for
      whether #556's "settle the canonical blockers shape" claim was in fact addressed by either.
      If addressed, note it and close the question. If dropped, record the gap in this disposition
      record and name it as a follow-up — do not reopen either completed record. Filing it as a new
      record is deliberately out of this plan's scope: a new `active_projects` project_number is
      the one write shape that fires `state-write.sh`'s audit-evidence gate, which would require
      either an `audit-task-proposals.sh` run (chunked, per the argv-overflow constraint below) or
      a recorded `--audit-override`. *(completed: Section 5 — addressed by #556 itself, question
      closed, no follow-up record filed)*
- [x] State explicitly that this task is remediation and that prevention belongs to #391 — and
      that #391, #401 and #457 are all now `completed`, which is a materially changed precondition
      from the description's assumption that they were open. Note that #401's closure is why no
      Group B record here was left pending on it, and that the one genuinely mixed-scope record
      resolved by ordinary scope stripping instead. *(completed: opening paragraphs and Section 3
      of the disposition record)*
- [x] Correct, in this record, the description's "nvim #858" reference: 858 is the BimodalLogic
      number for that defect; the record here is #475 `audit_evidence_gate_internal_argjson_spill_bypass`,
      status `completed`. State that no `audit-task-proposals.sh` run was required by this plan at
      all, so the chunking obligation was not reached rather than silently skipped — and that if a
      future pass does run the audit it chunks rather than batching, because the defect is
      reproducing rather than historical. *(completed: Section 2d; no audit-task-proposals.sh run
      was required by this plan at all, since no new active_projects project_number was introduced)*
- [x] Record the group-membership re-verification outcome: the description's own Group A/B/C/D
      classification was made from declared `file_scope` alone and produced known
      misclassifications, which the re-read caught. Name each record that moved between groups
      with the reason — at minimum #751, classified "candidate to stay" from a BimodalLogic-local
      reading of its `file_scope` when its actual edit target was a source-store script, and which
      was in fact migrated. *(completed: Section 3, also naming #772's completed-in-place outcome
      as a second instance of a record never actually reaching the mixed-scope question)*
- [x] Anchor the record on the procedure document as the mechanism, cite the predecessor record's
      nine numbered constraints by reference rather than restating them, and cite this plan's
      research report rather than re-deriving its mapping. *(completed: Section 6, and constraint
      (7) cited by reference in Section 4)*
- [x] Record any issue or win via `issue-record.sh` as it arises. *(completed: no new issue/win
      arose in this phase beyond those already recorded in Phase 1; this phase's own work was a
      re-derivation and write with no deviation)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for
this phase's single declared path — no suite covers a `specs/**` disposition record — so per
plan-format.md's `__FULL_SWEEP__` sub-case (a) the honest check is the `prose` row's diff
read-through, not a gate subset: `--only-gate 3,4` is wrong here because `specs/**` is the
task-reference lint's own exempt tree by design and doc-lint has no bearing on `specs/**` content.

**Scope Hypothesis**: This phase asserts 47 description-named and 58 total distinct numbers, all
terminal, and a four-way split of the 23 numbers that carry no `migrated_from` counterpart
(8 completed-in-place, 6 folded or abandoned-as-covered ahead of the batch, 8 later slug-pointer
migrations, 1 retire-side tracker). Confirm by re-running the status check and the
`migrated_from` join; a number that resolves into none of the four classes is named as its own
case rather than forced into one.

**Files to modify**:

- `specs/481_migrate_mis_sited_agent_system_task_delta/records/01_disposition.md` - the disposition
  record (new file; the `records/` directory does not yet exist under this task and is created
  here)

**Verification**:

- The record names a counterpart or an explicit in-place/reconciled disposition for every one of
  the re-derived named numbers, with no number unaccounted for and no bulk verdict standing in for
  a per-record entry.
- No disposition in the record rests on a sweep-record overlap or on a truncated-description
  semantic verdict; every entry cites either a `migrated_from` block, a slug match, or a read of
  the record itself.
- The record states the remediation-versus-prevention boundary, the #391/#401/#457 status change,
  the #475-not-#858 correction, the 47/58 count correction, the fold outcome, the #784
  reconciliation, and the #556/#472 spot-check verdict.
- Diff read-through confirms every hunk is prose under `specs/**`, with no executable or
  configuration surface touched.

---

### Phase 3: Document the migration-provenance shape in the procedure document [COMPLETED]

**Goal**: Close the documentation gap the research identified — the `migrated_from` field shape
that 35 migrated records carry is an emergent convention with no documented schema, so the next
migration has nothing to match and will re-invent one by precedent.

**Tasks**:

- [x] Confirm the gap still holds before editing: `grep -n migrated_from` over
      `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` returns
      nothing, and the document carries no "Recording the migration" section. The correction
      target — the procedure document itself — is confirmed present at 184 lines; if the gap has
      since been closed by another record, this phase reduces to confirming that and recording it,
      not to writing a second copy. *(completed: gap confirmed, 184 lines confirmed, grep returned
      nothing)*
- [x] Add a short "Recording the migration" subsection naming the field shape a migrated record
      ends up carrying: the `repo` / `project_number` / `project_name` origin triple, the
      `migrated` date, `non_source_scope_dropped` (what constraint (7)'s scope rewrite removed),
      `dropped_dependencies` (what constraint (8)'s edge resolution could not carry across), and
      `scope_derived` (whether constraint (6) derived the scope rather than carrying it). Place it
      with the numbered procedure it records, not as an appendix. *(completed: placed immediately
      after step 9, before the "Duplicates" section)*
- [x] Write it with field shapes and a schematic example only. No task-number references and no
      record-versioning language: this file is outside `specs/**`, so
      `.claude/rules/no-task-references-in-deliverables.md` and
      `no-record-versioning-in-deliverables.md` both bind. In particular do not write "previously
      undocumented", "this convention emerged across N records", or any phrasing relative to an
      unstated past — state the shape as the current convention. *(completed: schematic JSON
      example with generic placeholders only; `check-task-references.sh` confirms 0 occurrences)*
- [x] Reconcile `index-entries.json`'s `line_count` for `patterns/cross-repo-task-migration.md` in
      this same phase, not later. It reads 184 today and the document's actual length is 184; the
      edit moves it, and `test-index-entries-schema.sh` — which detects that drift — is inside this
      phase's own resolved covering battery, so the regeneration belongs here rather than deferred
      to Phase 4. *(completed: line_count updated 184 -> 211, matching the edited file's actual
      length)*
- [x] Consider whether the new subsection warrants a keyword on that index entry (its current
      eight include `terminal-disposition` and `transplant-then-abandon` but nothing for
      provenance recording). Add at most one; a keyword change is an `index-entries.json` edit
      already declared by this phase. *(completed: added `provenance-recording`, one keyword)*
- [x] Confirm the commit actually carried both declared paths: read `git show --stat HEAD` after
      the phase commit and check both appear. V10 Containment drops an out-of-`file_scope` path
      with a WARN rather than refusing the commit, so a commit that exits 0 is not by itself
      evidence the source-store edits landed. If either path is missing, Phase 1's `file_scope`
      widening did not take effect and that is the defect to fix, not the edit. *(completed below,
      after the phase commit — see Phase 3 verification notes)*
- [x] Record any issue or win via `issue-record.sh` as it arises. *(completed: no deviation; this
      phase's edits landed cleanly on the first attempt since Phase 1's file_scope widening was
      already in place)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/cross-repo-task-migration.md agent-system/extensions/core/index-entries.json`
covers this phase's declared set via suites `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and
`test-roadmap-command-registration.sh` — the selector, run once at plan time over the whole
declared set, returns those six real suite basenames alongside the sentinel, so this mixed output
is claimed by its real suites and the `__FULL_SWEEP__` token is not claimed.

**Scope Hypothesis**: This phase asserts that exactly one `index-entries.json` entry's
`line_count` moves — `patterns/cross-repo-task-migration.md`, currently 184 — because exactly one
source-store file is edited. Confirm with `git diff --stat` on `index-entries.json` showing the
`line_count` change for that one entry and nothing else; any other repair means a quantity moved
that this hypothesis did not anticipate, and is reported rather than absorbed.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` - new "Recording
  the migration" subsection naming the migration-provenance field shape
- `agent-system/extensions/core/index-entries.json` - the `line_count` this edit moves for that
  entry, and at most one new keyword; declared here because the quantity is derived from the file
  this phase edits and the drift detector is inside this phase's own covering battery

**Verification**:

- `grep -n migrated_from` over the procedure document now returns the new subsection, and the
  document's heading list carries "Recording the migration".
- `index-entries.json`'s `line_count` for `patterns/cross-repo-task-migration.md` equals the
  file's actual line count, and `git diff --stat` shows no other entry repaired.
- `bash .claude/scripts/check-task-references.sh` reports no new finding for the edited file, and a
  diff read-through confirms no record-versioning phrasing in the new subsection.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over both declared paths reports no
  failure new relative to the baseline it re-measures at run start, across the six suites named
  above. The **deployed-vs-source drift gate is not asserted clean here** and is deferred by name
  to Phase 4's regeneration: the deployed mirror at
  `.claude/context/patterns/cross-repo-task-migration.md` is stale by construction between this
  phase's source-store edit and that regeneration, so an absolute clean pass on that gate before
  Phase 4 runs would be a false claim.

---

### Phase 4: Regenerate the deployed tree and close out [COMPLETED]

**Goal**: Bring the deployed tree back into agreement with the source store Phase 3 edited, and
discharge this task's verification obligation.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: RESULT=landed_verify_clean, 42 checks, 0 failures)*
- [x] Confirm the regenerated `.claude/context/patterns/cross-repo-task-migration.md` is
      byte-identical to the source-store original, and that the deployed-vs-source drift gate
      Phase 3 deferred to this phase now passes. *(completed: `diff` confirms byte-identical)*
- [x] Confirm the regeneration repaired no `index-entries.json` entry at all: Phase 3 reconciled
      the one entry its own edit moved, so a repair here means a quantity moved that Phase 3's
      Scope Hypothesis did not anticipate, and is reported rather than absorbed silently.
      *(completed: `git status` shows no change to index-entries.json after deploy-headless.sh;
      Phase 3's reconciliation held)*
- [x] Run the scoped touched-path check over this task's touched paths and record its verdict
      against the baseline it re-measures at run start. *(completed: 0 expected baseline failure
      (test-gate-cache-equivalence.sh) confirmed; one suite, test-lint-agent-contracts.sh, flagged
      "1 NEW" -- investigated and found unrelated to this task: outside task 481's file_scope,
      no commit or uncommitted change anywhere touches anything that suite depends on since
      Phase 1's own clean pass of the same suite, and three consecutive standalone re-runs produced
      three different failure counts (17, 24, 10) with no intervening change -- conclusively
      non-deterministic/environmental, not a task-481 regression. Recorded via issue-record.sh,
      not treated as blocking*)
- [x] State explicitly in the handoff whether anything was recorded to the issue log across all
      four phases; a dispatch with genuinely nothing to record attests that rather than recording
      nothing silently. *(completed: issues/wins WERE recorded across all four phases -- see the
      Phase 4 handoff's Critical Context section for the full list)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - written here by the regeneration if it finds
  any residual drift; Phase 3 is expected to have left none

**Verification**:

- `deploy-headless.sh` exits 0, and the deployed copy of the file Phase 3 edited is byte-identical
  to the source-store original.
- `bash .claude/scripts/verify-touched.sh --task-dir specs/481_migrate_mis_sited_agent_system_task_delta <this task's touched paths>` reports no
  failure new relative to the baseline it re-measures at run start.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above, and **the complete gate set is deferred by name to the orchestration close** at the
  once-per-invocation batch gate stage — never an independent full-battery invocation as this
  phase's own criterion. Under a standalone, non-orchestrated run with no orchestration close to
  defer to, this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [ ] `bash .claude/scripts/validate-state.sh` exits 0 with 0 FAIL and no warning beyond the six
      measured at starting commit `e3452aa8470980cf6797fcb3ec0e2404618433c0` (baseline-relative;
      the gate was not clean there — 14 pass / 6 warn / 0 fail).
- [ ] Exactly one of #453 / #546 remains non-terminal, the other terminal with a durable pointer
      carrying the survivor's slug and `iss_1791766528048_mRmvAU`.
- [ ] No `active_projects` record declares a dependency edge on the retired fold record.
- [ ] `specs/481_migrate_mis_sited_agent_system_task_delta/records/01_disposition.md` exists and
      accounts for every re-derived named number.
- [ ] `bash .claude/scripts/check-task-references.sh` reports no new finding for
      `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`.
- [ ] `index-entries.json`'s `line_count` for `patterns/cross-repo-task-migration.md` matches the
      file's actual length, with no other entry repaired.
- [ ] `deploy-headless.sh` exits 0 and the deployed mirror of the edited file is byte-identical to
      its source-store original.
- [ ] The scoped touched-path check reports no failure new relative to the baseline it re-measures
      at run start; the complete gate set is discharged at the orchestration close.

## Artifacts & Outputs

- `specs/481_migrate_mis_sited_agent_system_task_delta/records/01_disposition.md` - the durable
  cross-reference disposition record (primary deliverable)
- `specs/state.json` - the fold's two record mutations, the dependency-edge resolution, and this
  task's own `file_scope` widening
- `specs/TODO.md` - regenerated
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` - the "Recording
  the migration" subsection
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count`, and at most one new
  keyword
- `.claude/**` - regenerated deploy artifact (never hand-authored)

## Rollback/Contingency

- **Phase 1 fold goes wrong (wrong direction ruled, or content lost in the transplant)**: the
  retired record is terminal in `active_projects`, not archived — archival is `/todo`'s separate
  step — so its full description is still present in `specs/state.json` and the transplant is
  reversible by a `state-write.sh` write restoring its non-terminal status and moving the
  transplanted block back. Take a `bash .claude/scripts/git-snapshot.sh 481 --no-revert`
  checkpoint before the first state write so the pre-fold state is durably recoverable without
  reverting the working tree.
- **If the fold direction cannot be ruled with confidence** — for instance if both records hold
  content the other needs and neither is cleanly absorbing — do not force a disposition. The
  predecessor record's own fail-safe applies: report it and leave both open, recording in the
  Phase 2 disposition record that the pair remains an open duplicate and why. A forced fold that
  loses a real record is the expensive failure here; two open duplicates are the cheap one.
- **Phase 3's source-store edits silently dropped from the commit**: the edits remain in the
  working tree. Fix Phase 1's `file_scope` widening (confirm all four entries are present in
  `specs/state.json`) and re-run the phase commit; do not re-make the edits.
- **Phase 4 regeneration fails or produces unexpected repairs**: the deployed tree is a disposable
  artifact regenerated from the source store, so a failed regeneration is re-runnable without data
  loss. An unexpected `index-entries.json` repair is reported as a Scope-Hypothesis miss rather
  than absorbed, and investigated before the phase closes.
- **A newly-filed BimodalLogic recurrence appears mid-implementation**: do not expand this plan to
  migrate it. Verify its current disposition, record it in the Phase 2 disposition record as a
  named new case, and leave its own handling to the prevention records that own the filing site.
