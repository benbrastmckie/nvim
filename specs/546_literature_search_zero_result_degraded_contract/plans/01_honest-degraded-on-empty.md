# Implementation Plan: Task 546

- **Task**: 546 - Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/546_literature_search_zero_result_degraded_contract/reports/01_zero-result-degraded-contract-diagnosis.md
- **Artifacts**: plans/01_honest-degraded-on-empty.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Item 1 is already closed by research as cause (b) — tokenization/query construction, not coverage and
not a swallowed FTS5 error — so this plan makes no corpus operation and no ranking or query-construction
change. The remaining work is Item 2: make `degraded` honest on an empty result set
(`degraded = (query_error is not None)` when `results` is empty), bring each site's comment into
agreement with the code, pin the contract in both literature suites, document the raw-JSON consumer rule
and the short-query out-of-vocabulary failure variant, and redeploy. Done when code and comment agree at
every live site, a raw-JSON consumer has a checkable rule, the banner gate is byte-identical, and no
landed `agent-system/**` file carries an originating-run query string or count.

### Premise Re-Validation (flagged line, stated explicitly)

The dispatch flagged the description's cause-(a) line (coverage/stale index). Re-checked against
the research report and live code, and the result is a **correction, not a confirmation**: cause
(a) is ruled out (the report measured full, current chunk coverage and a `null` `query_error` on
every reproduction) and the cause is (b). The description's companion claim of **three**
envelope-construction sites is also stale: a live `grep` for `degraded = fallback_tier` over the
literature extension at this plan's authoring HEAD returns **two** sites, matching the report's
own `git log`-derived correction, not the description's three. Both corrections are adopted as
this plan's premise. Starting commit for any baseline this plan references: `5af5d442c`.

## Goals & Non-Goals

**Goals**: `degraded` distinguishes a genuine zero-result from a real retrieval failure at every live
site; each site's comment states the contract the code implements; a raw-JSON consumer has a checkable
rule, pinned by tests and recorded in context.

**Non-Goals**: any reindex/re-ingest/re-chunk (barred, and cause (b) does not need it); any change to
ranking, query construction, or `sanitize_query()`; any change to `literature-briefing.sh`, whose banner
gate and three variants stay byte-identical; adopting the proposed fourth banner variant (a follow-on).

## Risks & Mitigations

- An undiscovered raw-JSON consumer internalized the old always-true value — research enumerated
  consumers with two differently-shaped greps; Phase 1 re-runs the grep, Phase 1's doc states the rule.
- Reordering `degraded` after `query_error` disturbs the multi-query error aggregation — move only the
  assignment's position, never the aggregation logic; both suites re-run from the source store.
- The deployed mirror is left behind the source store — Phase 3 redeploys and declares `__WHOLE_TREE__`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Make `degraded` Honest and Agree With Its Comment [COMPLETED]

**Goal**: At every live envelope-construction site, `degraded` is `false` on an empty result set
with a `null` `query_error` and `true` on an empty set with a non-null one; the comment above each
site states that contract; and the context doc records the rule a raw-JSON consumer checks.

**Tasks**:
- [x] Re-run `grep -rn "degraded = fallback_tier" agent-system/extensions/literature/` at HEAD and
      confirm the site set before editing (see Scope Hypothesis). *(completed: confirmed exactly two sites, matching the Scope Hypothesis)*
- [x] In `lib/literature_search_pylib.py`'s `run_single_search()`: compute `query_error` before
      `degraded`, then derive `degraded = (fallback_tier != 'bm25') if merged else (query_error is not None)`.
      Leave the non-empty branch, every `fallback_tier` value, and `fallback_tier = 'none'` on empty unchanged. *(completed)*
- [x] In `literature-search.sh`'s `do_multi_search()`: same reordering and same derivation; leave the
      conservative `query_error` aggregation block itself byte-identical. *(completed)*
- [x] Rewrite each site's comment to state the implemented contract (empty + `query_error` null =>
      genuine zero-result; empty + non-null => retrieval broke; non-empty => `fallback_tier != 'bm25'`). *(completed)*
- [x] Extend `fts5-query-semantics.md` with (i) the short-query variant of bareword-AND poisoning by a
      single out-of-vocabulary term, naming `--multi` per-term recall as the existing mitigation, and
      (ii) the three-way envelope rule above as the raw-JSON consumer's checkable test. Use a neutral
      illustrative example — no originating-run query string, theorem number, or count. *(completed)*
- [x] Review this doc's registration description — its `index-entries.json` `summary` field — against
      the new content and record a stated conclusion either way; a repo-wide grep found no extension
      `README.md` row for this doc, so the `summary` is its only registration description (re-confirm). *(completed: summary text updated to mention the OOV variant and the three-way rule, not merely reviewed-and-left-unchanged)*
- [x] Regenerate the coupled `line_count`: `bash .claude/scripts/generate-context-line-counts.sh --write`
      (writes the source store; never hand-edit the field), then `--check`. *(completed: 142 -> 188; --check reports CHECK PASSED for this entry, 0 mismatch)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: exactly two live envelope-construction sites exist, both inside the two script
files declared below, and `fts5-query-semantics.md`'s `index-entries.json` `line_count` currently
agrees with the file on disk. The implementer confirms both at HEAD — the `grep` above for the site
set, and `generate-context-line-counts.sh --check` before editing for the `line_count` baseline. If
the grep reports a site in any file not declared below, stop and report rather than editing an
undeclared path.

**Tier Justification**: `interface` is the cheapest tier covering a change to an envelope field that a
different file consumes — the selector over this phase's whole declared path set returns
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-literature-search.sh`, `test-lit-pipeline.sh`,
`test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`, and the pre-redeploy true
read of the two edited scripts comes from running the source-store copies
`bash agent-system/extensions/literature/scripts/tests/test-literature-search.sh` and
`bash agent-system/extensions/literature/scripts/test-lit-pipeline.sh`, each of which resolves the
scripts under test relative to its own location and so exercises the edited source store rather than
the stale deployed mirror.

**Files to modify**:
- `agent-system/extensions/literature/scripts/lib/literature_search_pylib.py` - honest `degraded` on empty in `run_single_search()`, plus its comment
- `agent-system/extensions/literature/scripts/literature-search.sh` - same in `do_multi_search()`, plus its comment
- `agent-system/extensions/literature/context/project/literature/domain/fts5-query-semantics.md` - short-query OOV variant and the raw-JSON envelope rule
- `agent-system/extensions/literature/index-entries.json` - coupled `line_count` regeneration and `summary` review for the doc above

**Verification**:
- The two source-store suites named in the Tier Justification both pass when run from the source store.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports CHECK PASSED.
- `git diff --quiet -- agent-system/extensions/literature/scripts/literature-briefing.sh` — untouched.
- The deployed-vs-source content-parity drift gate is deferred by name to Phase 3's redeploy, not
  asserted here: this phase's own commits deliberately leave the deployed mirror behind the source store.

---

### Phase 2: Pin the Contract in Both Suites [COMPLETED]

**Goal**: The new contract is pinned by tests, and the briefing consumer's three accepted envelope
shapes plus its untouched banner gate are covered by regression cases.

**Tasks**:
- [x] In `tests/test-literature-search.sh`: add a case pinning `degraded=false, fallback_tier='none'`
      on an empty result with `query_error` null, and a case pinning `degraded=true,
      fallback_tier='none'` on an empty result with a non-null `query_error`. Cover both the
      single-query and `--multi` paths. *(completed: Mode K, 4 cases -- K1/K3 clean-empty, K2/K4 broken-empty, single-query and --multi)*
- [x] In `test-lit-pipeline.sh`'s briefing section: add regression cases confirming all three accepted
      envelope shapes still parse (legacy bare array, single-query object, multi-query object) and that
      the banner fires in none of the empty-result cases. *(completed: Section J, cases J1-J3, via a stub literature-search.sh since the three shapes and exact degraded/query_error combination need to be dictated directly)*
- [x] Assert the banner gate's byte-identity (the gate line and its three variant strings) rather than
      rewriting any of them. *(completed: Section J cases J4/J5 assert the trigram and phrase_retry variant strings byte-for-byte; J6 pins the bm25-clean no-banner case)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: no existing case in either suite asserts a `degraded` or `fallback_tier` value, so
these are additions, not amendments. Confirm with `grep -n "degraded\|fallback_tier"` over both suites at
HEAD; if a case does assert one, update that case instead of adding a contradicting one.

**Tier Justification**: `local` is the cheapest tier covering a test-file-only edit with no externally
visible signature change — the selector over this phase's declared path set returns exactly
`test-literature-search.sh` and `test-lit-pipeline.sh` with no sentinel, and both are run as their
source-store copies (the pre-redeploy true read), which is also the in-phase lint/build this tier prescribes.

**Files to modify**:
- `agent-system/extensions/literature/scripts/tests/test-literature-search.sh` - new empty-result contract cases
- `agent-system/extensions/literature/scripts/test-lit-pipeline.sh` - briefing envelope-shape and banner-gate regression cases

**Verification**:
- `bash agent-system/extensions/literature/scripts/tests/test-literature-search.sh` passes, new cases included.
- `bash agent-system/extensions/literature/scripts/test-lit-pipeline.sh` passes, new cases included.
- The new cases fail against the pre-Phase-1 derivation (spot-checked once by reverting the derivation
  in a scratch copy, never in the working tree) — evidence they pin the change rather than tautologically passing.
- The deployed-vs-source content-parity drift gate stays deferred by name to Phase 3.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: Every edited source-store file reaches the deployed tree, the drift gate deferred by Phases 1
and 2 is discharged, and the task's verification closes.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed: ran twice -- once after Phases 1/2, once more after fixing an illustrative-example leak found by the originating-run-string check below; both landed)*
- [x] Re-run the deployed-vs-source content-parity gate and `generate-context-line-counts.sh --check`. *(completed: literature entry 0 mismatch; the deploy's own manifest-driven content-hash check reported findings only for core/lean sibling-task files, resolved by the second deploy run, never literature)*
- [x] Confirm the deployed `literature-briefing.sh` banner gate and its three variant strings are
      byte-identical to the source store's. *(completed: diff reports byte-identical)*
- [x] Confirm no landed `agent-system/**` file carries an originating-run query string or count. *(completed: found and fixed one leak -- the fts5-query-semantics.md OOV illustrative example originally used "quasimodel", echoing the originating report's HWZ quasimodel query; replaced with a neutral "lattice homomorphism frobnicator" example. Re-grepped clean afterward.)*

**Timing**: 45 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <this task's touched paths>` — plus an
  explicit deferral of the complete gate set to the orchestration close (the batch gate stage). It does
  not invoke the full battery itself. A standalone, non-orchestrated run instead invokes
  `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [ ] `degraded` is `false` on empty results with `query_error` null, `true` on empty with a non-null
      `query_error`, at both live sites (DONE WHEN 3, 4).
- [ ] Each site's comment states the implemented contract (DONE WHEN 3).
- [ ] Both literature suites pass, including the new contract and briefing-shape cases (DONE WHEN 5).
- [ ] `literature-briefing.sh` is byte-identical, banner gate and all three variants (DONE WHEN 6).
- [ ] No reindex, re-ingest, or re-chunk performed, and no ranking or query-construction change (DONE WHEN 2).
- [ ] No originating-run query string or count in any landed `agent-system/**` file (DONE WHEN 6).
- [ ] `generate-context-line-counts.sh --check` reports CHECK PASSED after the redeploy.

## Artifacts & Outputs

- Amended `literature_search_pylib.py` and `literature-search.sh` (code plus comments)
- Extended `fts5-query-semantics.md` and its regenerated `index-entries.json` entry
- New contract cases in `tests/test-literature-search.sh` and `test-lit-pipeline.sh`
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Each phase commits separately, so a single `git revert` of a phase commit undoes it without touching
the others. If a rollback must discard uncommitted work, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (never a bare precautionary `git-snapshot.sh`), then
roll back. If Phase 1's grep finds an envelope site outside the two declared files, stop and report
rather than editing an undeclared path.
