# Implementation Summary: Task #546

- **Task**: 546 - Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T04:21:00Z
- **Completed**: 2026-12-24T05:05:00Z
- **Effort**: ~45 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_honest-degraded-on-empty.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Item 1 (the zero-result diagnosis) was already closed by research as cause (b) — tokenization/query
construction, not coverage and not a swallowed FTS5 error — so this implementation made no corpus
operation and no change to ranking or query construction. The remaining work, Item 2, made `degraded`
honest on an empty result set at both of the two live envelope-construction sites
(`literature_search_pylib.py`'s `run_single_search()` and `literature-search.sh`'s `do_multi_search()`),
brought each site's comment into agreement with the code, pinned the new three-way contract in both
literature suites, documented a raw-JSON consumer's checkable rule and a short-query out-of-vocabulary
failure variant, and redeployed.

## What Changed

- `agent-system/extensions/literature/scripts/lib/literature_search_pylib.py` — `run_single_search()`:
  `query_error` is now computed before `degraded`; `degraded` is `(fallback_tier != 'bm25')` when
  `merged` is non-empty, else `(query_error is not None)`. Comment rewritten to state the three-way
  contract.
- `agent-system/extensions/literature/scripts/literature-search.sh` — `do_multi_search()`: identical
  reordering/derivation; the conservative `query_error` aggregation block itself is byte-identical,
  only its position relative to the `fallback_tier`/`degraded` block moved. Comment rewritten to match.
- `agent-system/extensions/literature/context/project/literature/domain/fts5-query-semantics.md` —
  added "A short query is not immune: one out-of-vocabulary term still poisons the whole AND" (naming
  `--multi` per-term recall as the existing mitigation) and "The envelope's three-way rule: telling
  'nothing matched' from 'retrieval broke'" (the raw-JSON consumer's checkable rule, as a table).
- `agent-system/extensions/literature/index-entries.json` — this doc's `summary` field rewritten to
  reflect the new content; `keywords` gained `degraded`; `line_count` regenerated (142 -> 188) via
  `generate-context-line-counts.sh --write`.
- `agent-system/extensions/literature/scripts/tests/test-literature-search.sh` — new Mode K: four
  cases pinning `degraded=false`/`degraded=true` on an empty result set, covering both the single-query
  and `--multi` paths, keyed on whether `query_error` is null.
- `agent-system/extensions/literature/scripts/test-lit-pipeline.sh` — new Section J (opt-in via
  `--runtime`): six cases, using a stub `literature-search.sh` beside a copied `literature-briefing.sh`,
  confirming all three accepted envelope shapes (legacy bare array, single-query object, multi-query
  object) still parse without an "unparseable payload" warning; that the degraded banner never fires on
  an empty result set regardless of the `degraded` value; and that the banner's trigram/phrase_retry
  variant strings fire byte-identically on a non-empty degraded result.
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` (gitignored, not committed).

## Decisions

- Kept `degraded`'s existing name and position in the envelope rather than introducing a new field;
  the fix is purely in its derivation (computed after `query_error`, branching on it when `results` is
  empty), matching the plan's chosen option of "make the value honest" over "keep the value and correct
  the contract only."
- `literature-briefing.sh`'s banner gate (`degraded` AND a non-empty line array) was left completely
  untouched, confirmed byte-identical pre/post. The gate was already correct: it can never fire on an
  empty result set regardless of `degraded`'s value, because the line array is itself always empty when
  `results` is empty — the dishonesty was confined to the raw envelope field, never visible through the
  briefing consumer.
- Chose a stub-script fixture (Section J) over a real-FTS5 fixture (the idiom Section I uses) for the
  envelope-shape/banner-gate regression, because the exact shape and `degraded`/`fallback_tier`/
  `query_error` combination under test needs to be dictated directly rather than derived from what a
  real query happens to match.

## Plan Deviations

- **Task 1.6** (index-entries.json summary review) altered: the summary was rewritten to mention the
  new content, not merely reviewed and left unchanged as the task's minimal phrasing allowed.
- **Task 3.4** (confirm no originating-run string leaked) altered: the check found and fixed a real
  leak — the OOV illustrative example in `fts5-query-semantics.md` originally used the word
  "quasimodel," echoing the originating report's HWZ quasimodel query. Replaced with a neutral
  "lattice homomorphism frobnicator" example, then re-deployed and re-checked clean.

## Verification

- Build: N/A (no build step for this extension)
- Tests: `test-literature-search.sh` 69/69 passed (including the new Mode K cases); `test-lit-pipeline.sh
  --runtime` 52/53 passed — the one failure (Section F, "could not extract Validate Step 1/2/2b logic
  from SKILL.md") is a pre-existing defect unrelated to this task: `skills/skill-literature/SKILL.md`
  has had no `### Validate Step N` headings at any point in its git history, so Section F's regex
  extraction could never succeed; this task's four declared files are untouched by that gap, and
  `literature-briefing.sh` (the script Section F exercises) passed every other section.
- The new degraded/fallback_tier contract cases were spot-checked against the pre-fix derivation in a
  scratch copy (never the working tree): both "clean empty -> degraded=false" cases fail as expected
  against the reverted derivation, confirming they pin the change rather than tautologically passing.
- `generate-context-line-counts.sh --check`: literature entry 0 mismatch, both before and after the
  redeploy.
- `literature-briefing.sh` deployed vs. source: byte-identical (`diff` confirms).
- Scoped touched-path verification (`verify-touched.sh --task-dir ... <6 touched paths>`, per this
  dispatch's Batch Gate Deferral directive): exit 0, 10 suites selected, 102 passed/0 failed, 1 owed
  path recorded (`literature_search_pylib.py`, no dedicated suite/class row — deferred to the
  once-per-batch close, not forgiven).
- `deploy-headless.sh`'s own inline fast-gate check reported 2 unrelated findings (doc-lint,
  routing-wiring lint) confined entirely to the `translation` extension's manifest (a nonexistent
  `port-research-agent`/`port-implementation-agent`); `literature`, `core`, and `lean` all passed. A
  third finding seen on the first deploy run (manifest-driven content-hash drift on `core`/`lean`
  sibling-task files) resolved itself by the second deploy run as those concurrent sibling tasks
  (896, 905) landed their own deploys. None of these findings touch the literature extension or this
  task's declared file scope.

## Impacts

- Any future raw-JSON consumer of `literature-search.sh`'s envelope (single-query or `--multi`) can
  now distinguish a genuine zero-result from a broken retrieval by checking `degraded` together with
  `query_error`, per the documented three-way rule — previously `degraded` was always `true` on an
  empty result set regardless of whether anything had actually failed.
- `literature-briefing.sh` and its banner gate are unaffected; no downstream agent-facing behavior
  changes from this task.

## Follow-ups

- The proposed fourth banner variant (degraded-plus-zero-results) raised by the originating report is
  explicitly not adopted — it only becomes applicable once `degraded=true` on an empty set is reserved
  for genuine retrieval failure, which this task now makes true, but adopting the new banner variant
  itself was out of this task's scope and is a candidate for a future task if desired.
- Section F of `test-lit-pipeline.sh` (`could not extract Validate Step 1/2/2b logic from SKILL.md`)
  is a pre-existing, out-of-scope test defect (logged via `issue-record.sh` during this dispatch) that
  a future task should repair or retire.
- The `translation` extension's `doc-lint`/`routing-wiring` findings (referencing a nonexistent
  `port-research-agent`/`port-implementation-agent`) are pre-existing/out-of-scope and were logged via
  `issue-record.sh`, not fixed here.

## References

- `specs/546_literature_search_zero_result_degraded_contract/reports/01_zero-result-degraded-contract-diagnosis.md`
- `specs/546_literature_search_zero_result_degraded_contract/plans/01_honest-degraded-on-empty.md`
