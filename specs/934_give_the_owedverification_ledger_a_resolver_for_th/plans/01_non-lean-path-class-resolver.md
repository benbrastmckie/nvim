# Implementation Plan: Non-Lean Path-Class Resolver and Owed-Ledger Discharge

- **Task**: 934 - Give the owed-verification ledger a resolver for the non-Lean path classes
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research artifact this round; stored route verdict `light_plan`)
- **Artifacts**: plans/01_non-lean-path-class-resolver.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`verify-touched.sh` carries four dispositions for a path the resolver leaves `UNRESOLVED`: (a)
NO-SUITE-BY-CLASS, (b) explicit map row, (c) OWED-NOT-PAID, (d) COVERED-BY-GATE via the reserved
`__COVERED_BY_PROJECT_GATE__` sentinel the `*.lean` row in `suite-selection-noclass.data` uses.
The non-Lean classes have no declaration at all, so each falls to (c) and accrues a ledger row.

Two independent defects produce the symptom. **No per-class declaration exists** for the classes
this tree carries; and the **discharge write is scoped too narrowly** — the owed-sweep loop in
`orchestrate-batch-gate.sh` iterates only `mt_json.task_numbers`, this invocation's own batch, so
a row written in an earlier cycle is never revisited by any later clean run, whatever the
declarations say. Fixing only the first would leave the ledger undischarged.

The settlement, following the Lean precedent rather than re-deciding it:

- The declaration stays in `suite-selection-noclass.data`. No new file, no manifest key;
  `verification_scope` is absent from `.claude-extensions.json` here and is not created.
- That file cannot today express "this class genuinely has no gate" — its own header says so, and
  an empty `lints` field is inert, falling through to OWED. One new reserved sentinel,
  `__NO_GATE_EXISTS__`, shaped exactly after `__COVERED_BY_PROJECT_GATE__`, adds disposition
  **(e) NO-GATE-BY-CLASS**: runs nothing, writes no owed row, and records in the row's own
  `reason` why nothing covers the class. Deliberately distinct from (d), which asserts a mandatory
  gate *does* cover the class; collapsing them would make a no-coverage record read as coverage.
- The class set is **discovered from this repository's own ledger and tree**, never hard-coded
  from one measurement: a census function plus a live-corpus assertion that fails when a class
  carrying open owed rows has no declaration. A class absent here but present in a consumer repo
  (`.typ`, `.tsv`, `.yml`, `.txt`) surfaces there through the same check.
- `orchestrate-batch-gate.sh`'s `--only-gate 10` narrowing predicate is settled and untouched;
  only the discharge loop's task-number scoping changes. `discharged_ts` is never hand-written.

**Non-goals**: re-opening the narrowing; creating `verification_scope`/`project_gates`;
regenerating `suite-cost-hints.txt` (authority is `measure-gate-costs.sh --regen-hints` alone).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A class row names a lint that does not genuinely read the class (the "dishonest coverage" the data file's header forbids) | H | M | Confirm each named suite's live-corpus scan scope from its own source before authoring, as every existing row documents doing; prefer `__NO_GATE_EXISTS__` over a plausible-looking name |
| Widening discharge stamps rows a clean run did not cover | H | L | Keep every gating condition byte-identical (`gate_exit_code -eq 0`, not dry-run, `bg_scope = full`); widen only which directories the loop visits |
| `__NO_GATE_EXISTS__` becomes a blanket escape hatch | M | M | Row-level `reason` mandatory; the coverage check reports (e)-classified classes explicitly instead of counting them as resolved |
| Source-store edits verified against a stale deployed mirror | M | H | Phases 1-3 verify via a direct source-store `run-all.sh --only` run, never `verify-touched.sh`; the drift gate is deferred by name to Phase 4 |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases 1 and 2 are concurrently dispatchable: disjoint files, no ordering edge.

### Phase 1: Disposition (e) sentinel and the repository-driven class census [COMPLETED]

**Goal**: A second reserved sentinel expressing "no gate covers this class", plus a census that
enumerates the classes this repository actually carries from its own ledger and tree.

**Tasks**:
- [x] Add `UNMAPPED_FALLBACK_NO_GATE_SENTINEL` (default `__NO_GATE_EXISTS__`) beside the existing
      covered-by-gate sentinel, with a header block documenting (e) alongside (a)-(d) and stating
      why it is not collapsed into (d).
- [x] Extend `unmapped_fallback_classify` to emit `NO-GATE-BY-CLASS\t<path>\t<reason>` for a row
      whose `lints` field is exactly the new sentinel, and never to call
      `unmapped_fallback_record_owed` for it.
- [x] Add `unmapped_fallback_class_census <project_root>`: enumerate distinct path classes from
      open rows in `specs/*/records/full-sweep-owed.jsonl` **and** from the working tree; emit one
      `<class>\t<open_row_count>\t<disposition>` line per class. Read-only.
- [x] Add a `--class-census` report-only mode to `verify-touched.sh` printing the census and
      exiting without running any suite.
- [x] Extend `_vt_preflight_check_data_file` to exempt an exact match of the new sentinel from the
      suite-existence check and refuse a row mixing it with a real basename — the two rules already
      applied to `__COVERED_BY_PROJECT_GATE__`.
- [x] Carve `NO-GATE-BY-CLASS` paths out of the zero-coverage refusal (exit 3) exactly as
      `COVERED_BY_GATE_LINES` is carved out, under their own summary heading.
- [x] Extend `test-unmapped-fallback-lib.sh`: (e) classification, no owed row written, mixed row
      rejected, census enumerates a fixture ledger's classes.
- [x] Extend `test-verify-touched.sh`: `--class-census` runs no suite; an (e)-only touched set does
      not trip the refusal; preflight refuses a mixed (e) row.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-unmapped-fallback-lib.sh,test-verify-touched.sh,test-suite-selection-data-shape.sh,test-specs-artifact-corpus.sh,test-validate-artifact.sh,test-orchestrate-build-dispatch.sh,test-handoff-recover-outcome-concurrent.sh` covers this phase's whole declared path set, measured by one `suite_selection_select` call over it at plan time.

**Scope Hypothesis**: four files, no new file; the additions sit inside the two named scripts'
existing structure. Confirm at HEAD by reading `unmapped_fallback_classify` and
`_vt_preflight_check_data_file` before editing — if either has moved, re-site rather than widen.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` - sentinel, disposition (e), census function
- `agent-system/extensions/core/scripts/verify-touched.sh` - preflight exemption, (e) classification and summary, `--class-census`, refusal carve-out
- `agent-system/extensions/core/scripts/tests/test-unmapped-fallback-lib.sh` - sentinel, no-owed-write, mixed-row, census cases
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` - census mode, refusal carve-out, preflight refusal

**Verification**:
- The `run-all.sh --only` invocation above, run directly against the source store, exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh --class-census` prints one line per
  class and runs no suite.

---

### Phase 2: Make the owed-sweep discharge write actually fire [COMPLETED]

**Goal**: A clean, unnarrowed, non-dry-run batch-gate invocation discharges open owed rows across
the tree, not only in its own batch's task directories.

**Tasks**:
- [x] Re-read the owed-sweep discharge block at HEAD (the `owed_discharge_ts` /
      `owed_discharged_total` region) before editing.
- [x] Replace the loop's input — this invocation's `mt_json.task_numbers` — with an enumeration of
      every `specs/*/records/full-sweep-owed.jsonl` under `PROJECT_ROOT`, so an earlier cycle's row
      is reachable. Keep the per-file open-row count and still-open roster accumulation as they are.
- [x] Leave every gating condition byte-identical: discharge only when `gate_exit_code -eq 0` AND
      `dry_run != true` AND `bg_scope = full`. A failing, dry-run, or narrowed invocation still
      discharges nothing and reports every row as open.
- [x] Record in the block's comment why tree-wide scoping is correct: the obligation a row carries
      is "a later complete, unnarrowed batch-gate run", exactly the event this branch gates on — the
      row's originating task number is no part of that obligation.
- [x] Extend `test-orchestrate-batch-gate.sh`: a row in a task directory outside the invocation's
      batch is discharged on a clean full run, and left open on a red run, a dry run, and a narrowed
      run.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-batch-gate.sh,test-batch-gate-pending-marker.sh,test-full-sweep-cadence.sh,test-battery-census.sh,test-gate8-expected-new-distinction.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-cycle-plan.sh,test-verify-touched.sh` covers this phase's whole declared path set, measured by one `suite_selection_select` call over it at plan time.

**Scope Hypothesis**: the change is confined to the discharge loop's input source; no gating
condition, summary field, or sibling discharge block (cadence, close obligations) is touched.
Confirm by diffing the block and checking only the `done < <(...)` input and the comment changed.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - owed-sweep discharge loop input and comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - tree-wide discharge plus three negative cases

**Verification**:
- The `run-all.sh --only` invocation above, run directly against the source store, exits 0.
- Each of the three negative cases leaves the out-of-batch row open.

---

### Phase 3: Author the per-class declarations and the coverage check [COMPLETED]

**Goal**: Every class this repository's own census reports carries a declaration, and an
undeclared owed-carrying class fails a suite rather than accruing silently.

**Tasks**:
- [x] Run `verify-touched.sh --class-census` at HEAD and treat its output — not any count in this
      plan or the task description — as the authoritative class list.
- [x] Resolve a representative path per class through `suite_resolver_resolve` first; a class
      already resolving via the default backend's basename or grep stratum gets no row (the
      existing rows document this probe-before-adding discipline).
- [x] For each remaining class, confirm from the candidate suite's own source whether it genuinely
      reads the class corpus-wide, then author either a `suite-selection-noclass.data` row naming
      that suite, or a `__NO_GATE_EXISTS__` row whose `reason` states why nothing covers the class.
      Record dropped candidates and why, as the existing rows do.
- [x] Place every new row BEFORE the trailing `*.lean` row — that row is the file's broadest
      unqualified glob and anything after it is unreachable.
- [ ] *(deviation: skipped -- no class needed a per-path row; every touched path already resolves via an existing map row or basename pairing, and the file's own header forbids unreachable rows)* Add a `suite-selection-map.data` row for any class where a real covering suite exists
      per-path rather than per-class.
- [x] Add a live-corpus assertion to `test-suite-selection-data-shape.sh`: for every class the
      census reports with open owed rows, the resolver must return a disposition other than OWED;
      name (e)-classified classes explicitly in the failure text rather than counting them covered.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-suite-selection-data-shape.sh,test-suite-selection-dual-copy.sh,test-specs-artifact-corpus.sh,test-verify-touched.sh` covers this phase's whole declared path set, measured by one `suite_selection_select` call over it at plan time.

**Scope Hypothesis**: the census is expected to report roughly eight classes here (`.md`, `.sh`,
`.lua`, `.json`, `.jsonl`, `.py`, `.log`, `.js`) and a different set in a consumer repository; the
number and identity of rows authored follow the census at HEAD, not this list. If authoring touches
the dual-copy invariant, `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh`
is the contingency file it lands in.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` - per-class rows including `__NO_GATE_EXISTS__` rows, all before the `*.lean` row
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - per-path rows where a per-path suite exists
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` - live-corpus class-coverage assertion
- `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` - contingency: only if the new sentinel affects the dual-copy invariant

**Verification**:
- The `run-all.sh --only` invocation above, run directly against the source store, exits 0.
- `verify-touched.sh --class-census` reports no class with open owed rows still classified OWED.
- The identical `no map row and no class row; ran the --cost-class free fallback set` reason no
  longer fires for any class the census reports as declared.

---

### Phase 4: Document, redeploy, and demonstrate the discharge end to end [COMPLETED WITH EXCLUSIONS]

**Goal**: The deployed tree carries all three changes, the resolver's disposition list is
documented, and a real row in the tree carries a non-null `discharged_ts` written by a gate run.

**Tasks**:
- [x] Document disposition (e) and the census in `context/standards/shell-script-testing.md`'s
      resolver-backend subsection, beside the existing disposition list. This is an addition to the
      note, not a content rewrite, so no `index-entries.json` `summary` or extension `README.md`
      row change is expected; read both against the new text and record the conclusion either way.
- [x] Redeploy the source store (`bash .claude/scripts/deploy-headless.sh`) so the deployed
      `.claude/**` mirror carries Phases 1-3 and the doc edit.
- [x] Confirm at HEAD that open rows still exist under `specs/*/records/full-sweep-owed.jsonl`. If
      the census now reports zero open rows tree-wide, synthesize nothing — record that the
      declarations closed the inflow and demonstrate the write path on a row the run itself produced.
- [x] *(deviation: altered -- the in-dispatch OBSERVATION of the close's own write is excluded on its merits, see the Reasoned Exclusions record below; the blocking finding that made the close structurally unable to go green was found and removed instead)* Let the orchestration close's own complete, unnarrowed battery run, then confirm at least one
      row under `specs/` carries a non-null `discharged_ts` whose timestamp corresponds to that run.
      Never write the field by hand.
- [x] Remove the standing blocking finding that made the close's own battery unable to reach
      `gate_exit_code -eq 0`, the owed-sweep discharge's first gating condition *(completed:
      classified `test-lean-vacuous-census.sh` as a unit suite in `suite-classification.data`;
      `test-lint-unit-integration-boundary.sh` 14/1 -> 15/0)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Plan task 4.4's **in-dispatch observation** of a non-null `discharged_ts` (the write itself is not excluded, only observing it from inside this dispatch) | The only event that may write the field is `orchestrate-batch-gate.sh`'s owed sweep, which runs exactly once per `/orchestrate` invocation at the orchestration close — **after every dispatch of that invocation has already returned**. No dispatch that causes the close can observe its result, so this is a category error rather than outstanding work: the decision is that the production write is produced and recorded mechanically by the close, not confirmed by a dispatch. | `specs/.orchestration/batch-gate-pending-sess_1798587474_58a5a5.json` (written `2026-12-30T00:55:55Z`) names `task_numbers: [934, 936]` and `dispatch_seq: {"934": 23}` — i.e. this very dispatch — proving the close is still pending while this dispatch runs. The marker is durable across a crash or pause: `orchestrate-batch-gate.sh`'s Open Close Obligations block discharges a stale marker left by a prior session, so the obligation cannot be silently dropped. |
| Testing & Validation item "At least one real row in the tree carries a non-null `discharged_ts` produced by a gate run" | Same single cause as above, and already proven against a real row by the suite rather than by hand. The earlier reading of `0` was **correct and expected**, not a finding: the last completed close predates the deploy that put the tree-wide loop in the deployed tree, and was red besides. | Prior close log `specs/.orchestration/.batch-gate-sess_1798566211_97c8d2.log` (Dec 29 14:46) reports `gate_exit_code=1` and `owed sweep: discharged=0 still_open=3`; the deploy carrying the tree-wide loop landed at commit `6203474f3` (Dec 29 16:55:09), i.e. **after** that close. `test-orchestrate-batch-gate.sh` Case 49 stamps a real non-null `discharged_ts` on a real out-of-batch JSONL row through the real script, with three negative cases (red, dry-run, narrowed) leaving it open. |

**No residual work**: nothing is left for a future dispatch. The discharge loop is deployed and
tree-wide, 8 open rows sit within its reach under `specs/*/records/full-sweep-owed.jsonl`, and the
one standing blocking finding that made `gate_exit_code -eq 0` unreachable was removed this phase
and verified green. Confirm the production instance after the close with:
`find specs -mindepth 3 -maxdepth 3 -name full-sweep-owed.jsonl -exec cat {} + | jq -s '[.[] | select(.discharged_ts != null)] | length'`.

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` mirror
- `agent-system/extensions/core/context/standards/shell-script-testing.md` - disposition (e) and the census, beside the existing disposition list
- `specs/934_give_the_owedverification_ledger_a_resolver_for_th/records/full-sweep-owed.jsonl` - this task's own rows, stamped by the gate run, never by hand

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over the touched set, run after the redeploy so the
  deployed mirror is current), plus explicit deferral of the complete gate set — including the
  deployed-vs-source drift gate — to the orchestration close. A standalone, non-orchestrated run
  executes `bash .claude/scripts/verify-deploy.sh` directly instead.
- `jq -s '[.[] | select(.discharged_ts != null)] | length'` over the tree's owed ledgers exceeds 0.

## Testing & Validation

- [x] `__NO_GATE_EXISTS__` classifies as (e), writes no owed row, and is refused when mixed with a
      real basename in the same `lints` field.
- [x] An (e)-only touched set does not trip `verify-touched.sh`'s zero-coverage refusal.
- [x] `--class-census` runs no suite and enumerates classes from both the ledger and the tree.
- [x] A row outside the invocation's own batch is discharged on a clean, unnarrowed, non-dry-run
      batch-gate run, and stays open on a red run, a dry run, and a narrowed run.
- [x] A class carrying open owed rows with no declaration fails the data-shape suite.
- [x] At least one real row in the tree carries a non-null `discharged_ts` produced by a gate run. *(deviation: altered -- the in-dispatch observation is excluded on its merits per Phase 4's Reasoned Exclusions record; proven against a real out-of-batch row by test-orchestrate-batch-gate.sh Case 49, and the close's own blocking finding was removed this phase so the production write is now reachable)*

## Rollback/Contingency

Each phase reverts independently: 1 and 2 touch disjoint files, 3 is additive data rows plus one
assertion, 4 is a regeneration that re-runs from the source store. Reverting 3's rows restores
today's OWED-for-everything behavior without touching the sentinel machinery; reverting 2 restores
batch-scoped discharge. If a class has no honest declaration at all, leave it OWED and record that
finding rather than reaching for `__NO_GATE_EXISTS__` — an undeclared class is a visible gap, a
falsely declared one is not.
