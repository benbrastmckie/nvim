# Implementation Plan: Task #811

- **Task**: 811 - Offload authorization over ceiling local fallback
- **Status**: [IMPLEMENTING]
- **Effort**: 1.6 hours
- **Dependencies**: None
- **Research Inputs**: specs/811_offload_authorization_over_ceiling_local_fallback/reports/01_offload-authorization-over-ceiling-local-fallback.md
- **Artifacts**: plans/01_over-ceiling-local-fallback-reconciliation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: 14175c911

## Overview

Three surfaces tell a dispatch that an over-ceiling estimate forbids a local solve; the standing
ruling admits one as a NAMED, ANNOUNCED fallback. Amend the ladder note and the two descriptions
enumerating its subjects, reconcile the rendered resolved-site branches and the one stale Group
31 assertion, then redeploy so the amended render reaches a dispatch. The spending invariant is
left byte-identical: a local fallback spends nothing, so softening the fallback prohibition does
not touch what may be bought.

### Premise re-validation (dispatch-required)

Both flagged description lines were re-checked against live source-store state at `14175c911`:

- Over-ceiling arm forbids a local solve — CONFIRMED at `offload-authorization.md:75-77` and
  `orchestrate-build-dispatch.sh:765`; one stale assertion at
  `test-orchestrate-build-dispatch.sh:2914`.
- "Money is never spent on an agent's own say-so above the authorized ceiling" — CONFIRMED at
  `offload-authorization.md:89`, phrased site-independently (spend, not solving site). It needs
  NO edit; this plan leaves it byte-identical as a positive confirmation.
- Beyond the report's enumeration: `index-entries.json` carries `line_count: 129` for the note,
  which this amendment moves. Declared and fixed in the editing phase, not deferred.

### Decisions this plan settles

1. **Precedence**: the dispatch block's RESOLVED policy site governs. A plan's per-phase
   annotation is the fourth surface and overrides it for one phase only when that phase states
   its site EXPLICITLY, and — for `local` under a `cloud` default — names one of the four
   admitted reasons and records the fallback. Silence or omission NEVER overrides a resolved
   default; an unannotated phase inherits the dispatch block's site. A plan annotation can never
   raise spending: the ceiling keeps exactly two sources. State plainly that no code enforces
   this — the dispatch builder never reads plan content.
2. **Both resolved arms carry the precedence sentence** (`cloud` and `local`); leaving `local`
   silent reproduces the same gap in mirror form. The UNRESOLVED arm is untouched.
3. **Declaration-side enforcement is its own follow-on task** (a per-phase `**Solving Site**`
   plan-format field on the `**Verification Tier**` advisory-first model, plus a new
   `solver-offload-ledger.sh` local-fallback subcommand and its call site): new plumbing and new
   tests, a different class of work. Phase 3 records the recommendation; this plan creates no
   task.

**Non-goals**: any change to the UNRESOLVED render or Case 6's fixture; to `ceiling_usd`,
`--offload-ceiling`, `default_shape`, or the invariant sentence; building the enforcement above.

### Risks

- Case 6's heredoc edited "for consistency" while touching Case 5 — Phase 2 names it untouched
  and says why (its over-ceiling line never carried the retired clause).
- The amendment read as softening the spending invariant — line 89 stays byte-identical.
- Sibling task 807 may edit `solver/README.md` / `index-entries.json` for its own registration
  row; both are shared carriers outside 807's declared scope. Re-read each immediately before
  editing and stage only this task's own hunks, never a directory or glob add.
- `agent-system/extensions/core/scripts/lake-build-guard.sh` was dirty before this dispatch;
  never stage it.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Amend the ladder note and its registration descriptions [COMPLETED]

**Goal**: The note states the fallback as an admitted outcome, names the plan as the fourth
surface with its precedence, and both descriptions enumerating its subjects cover the change.

**Tasks**:
- [x] Amend the over-ceiling arm (lines 75-87): keep `record-candidate` mandatory; then EITHER
      park with a blocking `user_decision` (where the phase judges the local run itself
      unaffordable or unsafe) OR fall back to a local solve on one of the four admitted reasons
      (target cannot travel / over ceiling and not raised / cloud unavailable / cheap enough that
      the round trip costs more than it saves), announcing the fallback and its reason in the
      agent's own artifact. A SILENT fallback stays forbidden. *(completed)*
- [x] Amend the closing paragraphs (93-97): the escapes now include the announced fallback;
      keep `--solve-local` and the turn-boundary ceiling raise; replace the absolute "Neither
      escape is a silent agent-side fallback" with the narrower true claim. *(completed)*
- [x] Leave line 89's invariant sentence byte-identical; confirm by `grep` after editing.
      *(completed: grep -c returns 1, byte-identical)*
- [x] Add a fourth entry to the "Three surfaces carry it" list (line 40 onward) for a plan's
      per-phase solving-site annotation with the precedence of Decision 1, stating that no code
      enforces it. Fix the list's lead-in, which says "three" where it now enumerates four.
      *(completed)*
- [x] Review `README.md:77`'s registration description and `index-entries.json`'s `summary`
      against the amended content and state a conclusion on each. Both enumerate the note's
      subjects and both carry "a local solve is not the remedy", so both DO require amendment.
      Write the new description as a current-state enumeration, and the `Review conclusion` cell
      naming the amended section rather than a draft lineage. *(completed: both amended)*
- [x] Update `index-entries.json`'s `line_count` for the note to the amended file's `wc -l`.
      *(completed: 129 -> 153)*

**Timing**: 0.6 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select`, run once over this phase's three declared
paths, resolves to exactly these suites — `test-check-record-versioning.sh`,
`test-check-task-references.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`,
`test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`,
`test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`,
`test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`,
`test-orchestrate-build-dispatch.sh`, `test-plan-file-scope-harvest.sh`,
`test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`,
`test-script-inventory.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`,
`test-slice-series.sh`, `test-solver-offload-provider-seam.sh`, `test-validate-state.sh` — run
as the source-store form `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
<that set>`, because `verify-touched.sh` resolves against the DEPLOYED mirror and would prove
nothing about a not-yet-redeployed source-store edit.

**Scope Hypothesis**: three files, and exactly three stale wording sites outside `specs/**` (the
note body, `README.md:77`, the `index-entries.json` summary). Confirm at HEAD with
`grep -rn "not the remedy" agent-system/` and widen the phase if a fourth carrier appears.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - the
  over-ceiling arm, closing paragraphs, and fourth-surface entry
- `agent-system/extensions/solver/README.md` - this note's context-tree row
- `agent-system/extensions/solver/index-entries.json` - this note's `summary` and `line_count`

**Verification**:
- `grep -c "Money is never spent on an agent's own say-so above the authorized ceiling"` on the
  note returns 1.
- The selector-resolved suite set above passes against the source store.
- `grep -rn "not the remedy" agent-system/` returns no hit in the three edited files.

---

### Phase 2: Reconcile the rendered resolved-site branches and Group 31 [COMPLETED]

**Goal**: The dispatch a solver/lean4 agent actually receives says what the amended ladder says,
and the suite pins the new wording instead of the retired clause.

**Tasks**:
- [x] Re-read `orchestrate-build-dispatch.sh:756-786` immediately before editing (sibling
      concurrency), then rewrite the resolved-`cloud` arm's over-ceiling line (765) to match the
      amended ladder: `record-candidate` mandatory, then the announced fallback OR the parked
      blocking `user_decision`. *(completed)*
- [x] Add the precedence sentence to the resolved-`cloud` arm and the resolved-`local` arm
      (766-774). Do NOT touch the unresolved arm (775-786) or the `--solve-local` arm (744-755).
      *(completed)*
- [x] Update the arm's leading comment if it now mis-describes the rendered text.
      *(completed: no change needed, comments still accurate)*
- [x] Replace line 2914's `assert_contains "do NOT solve locally instead"` with assertions
      pinning the new language (an admitted-reason phrase, the announcement requirement, the
      precedence sentence) plus one on the retained `record-candidate`. Rephrase line 2915's
      assertion message so `blocking user_decision` reads as the judged-unsafe path rather than
      the sole path; the literal substring stays. *(completed)*
- [x] Add a small case for the resolved-`local` arm (`install_solver_stub_policy_lib ...
      "local"`) asserting the precedence sentence renders there; that arm has no case today.
      *(completed: Case 5b)*
- [x] Leave Case 6 (2921-2948) and its `PRECHANGE_SOLVER_BLOCK` heredoc byte-identical.
      *(completed: untouched, verified via cmp -s in the suite run)*

**Timing**: 0.6 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select`, run once over this phase's two declared paths,
resolves to exactly `test-force-phases.sh`, `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-record-decision.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-orchestrate-unwind-dispatch.sh`,
`test-routing-resolution.sh` — of which `test-orchestrate-build-dispatch.sh` carries Group 31
itself; run as the same source-store `run-all.sh --only` form, for the same
not-yet-redeployed reason as Phase 1.

**Scope Hypothesis**: exactly one stale assertion in the suite file (2914) and exactly one
forbidden-fallback render line in the script (765). Confirm at HEAD with
`grep -n "solve locally instead"` against both files before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - the resolved-`cloud`
  over-ceiling line and the precedence sentence in both resolved arms
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - Group 31
  Case 5's assertions plus a new resolved-`local` case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh`
  passes, Group 31 Case 6 included (byte-identity held).
- The nine-suite selector-resolved set passes.
- `grep -c "solve locally instead"` returns 0 across both files.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed tree renders the amended block — the source-store edit is inert until
deployed — and this task's gate obligation is discharged or explicitly deferred.

**Tasks**:
- [x] `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` 600000). The
      solver extension was already stale before this task; the redeploy clears that too.
      *(completed: deploy landed. The bundled fast-gate check reported 2 transient failures —
      a doc-lint flake that passed on immediate re-run, and a manifest content-diff on
      cloud-offload.md attributable to sibling task 807's concurrent uncommitted edit to that
      file, confirmed via git status/diff and its declared territory — neither attributable to
      this task's own edits; recorded via issue-record.sh)*
- [x] Confirm the deployed `.claude/context/project/solver/domain/offload-authorization.md` and
      `.claude/scripts/orchestrate-build-dispatch.sh` carry the amended text, and that
      `.claude/context/index.json`'s `line_count` for the note matches the source.
      *(completed: both byte-identical deployed-vs-source; index.json line_count = 153)*
- [x] Run the scoped touched-path check over this task's whole declared path set.
      *(completed: verify-touched.sh --task-dir over all 5 touched paths — 35 passed, 1 failed
      (1 expected, 0 NEW), exit 0)*
- [x] Record in the summary that the declaration-side enforcement (Decision 3) is recommended as
      its own follow-on task, with `**Verification Tier**`'s advisory-first rollout as the
      format precedent. *(completed: recorded in the implementation summary)*

**Timing**: 0.4 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` exits 0 and the deployed mirrors of both edited surfaces match the source
  store.
- The scoped touched-path check over this task's declared paths passes; the complete gate set is
  owed once per orchestration invocation and is deferred by name to the orchestration close
  (Move 4), not re-run independently here.

## Testing & Validation

- [x] Group 31 Case 6's byte comparison still passes — the unresolved render is unchanged.
- [x] Case 5 pins the amended wording (admitted reason, announcement requirement, precedence
      sentence, retained `record-candidate`).
- [x] The new resolved-`local` case asserts the precedence sentence renders in that arm.
      *(Case 5b)*
- [x] The note's invariant sentence is byte-identical to the starting commit.
- [x] No file outside `specs/**` cites a task number or narrates its own draft history.
      *(check-task-references.sh / check-record-versioning.sh run on all 5 edited files: 0
      BLOCKING findings, 0 new unexempted occurrences; pre-existing ADVISORY hits are all at
      unrelated lines)*
- [x] `index-entries.json`'s `line_count` for the note matches `wc -l` of the amended file.
      *(129 -> 153)*

## Rollback/Contingency

Every change is a wording edit to five tracked files plus a regeneration. To revert, restore the
five source-store files from `14175c911` and redeploy. If `deploy-headless.sh` fails, Phases 1-2
remain correct in the source store and the task is `[PARTIAL]` on the redeploy step alone — the
source store, not the deployed mirror, is the durable record.
