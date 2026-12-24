# Research Report: Diagnose the zero-result literature retrieval and settle the degraded-signal contract

**Task**: Diagnose the zero-result literature retrieval and settle the degraded-signal contract
**Started**: 2026-12-24
**Completed**: 2026-12-24
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/literature/scripts/literature-search.sh`,
  `agent-system/extensions/literature/scripts/lib/literature_search_pylib.py`,
  `agent-system/extensions/literature/scripts/literature-briefing.sh`,
  `agent-system/extensions/literature/context/project/literature/domain/fts5-query-semantics.md`
- Live measurement: direct `sqlite3`/FTS5 queries against `~/Projects/Literature/.literature.db`,
  direct invocation of `literature-search.sh` and its `--multi` mode
- Prior-record provenance: the abandoned-and-folded record `degraded_retrieval_zero_result_directive`
  (now terminal; its unique content was transplanted into this task's own description before it
  was retired) and this task's own `issues.jsonl` citation
- `git log` on `lib/literature_search_pylib.py` (refactor-timeline check)
**Artifacts**:
- `specs/546_literature_search_zero_result_degraded_contract/reports/01_zero-result-degraded-contract-diagnosis.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Item 1 cause = (b)**, confirmed by live measurement: the chunks are fully indexed (758 rows
  for the source document; the term `quasimodel` alone matches 152 FTS5 rows) and no FTS5 error
  occurred (`query_error` is `null` on every reproduction). The zero-result query failed because
  `literature-search.sh`'s single-query path sends the whole query as one bareword `MATCH`, which
  implicitly ANDs every term, and one term in the reconstructed query — an author-initials
  abbreviation that never appears verbatim in the indexed text — poisoned the AND even though the
  substantive terms are abundantly present.
- **Not a coverage problem, not a swallowed error.** No reindex, re-ingest, or re-convert is
  indicated; no speculative change to ranking/query-construction code is warranted beyond the
  degraded-contract fix below.
- **Item 2's own premise is stale and corrected here by fresh measurement**: the task description
  (recorded 2026-10-18/19, carried through two prior record versions) asserts three
  envelope-construction sites. A `git log` on `lib/literature_search_pylib.py` shows a refactor
  landed 2026-11-05 that collapsed what used to be a duplicated third heredoc into the shared
  `run_single_search()` function. **Live count today: two sites**, not three — both still share
  the identical tautological shape (`fallback_tier = 'none'` on empty results ⇒
  `degraded = fallback_tier != 'bm25'` ⇒ always `true`).
- **Consumer enumeration (complete, cross-checked)**: exactly one code consumer of
  `degraded`/`fallback_tier` exists anywhere in the source store —
  `literature-briefing.sh`'s shape-aware parser, which already handles all three accepted
  envelope shapes (legacy bare array, single-query object, multi-query object). No other script
  in any extension reads these fields. The banner gate that uses them
  (`degraded == true AND briefing_lines non-empty`) is independent of the empty-result tautology
  by construction and needs no change.
- **Decision recorded**: make `degraded` honest rather than merely re-documenting the tautology —
  `degraded` is `false` on an empty result set when `query_error` is `null` (genuine zero-result),
  and remains `true` when `query_error` is non-null even on an empty set (a real failure, not a
  clean miss). This is verified, by direct inspection of the one consumer and the full test
  corpus, to change no current observable behavior in `literature-briefing.sh` or in either test
  suite — see Decisions and Risks & Mitigations below for the verification.

## Context & Scope

This is a **diagnosis-and-decision research round**, not an implementation round: per the task's
own "NOT A DATA REPAIR" instruction, no corpus content was re-ingested, re-converted, or
re-chunked, and no script file was edited. The two coupled items are:

1. **Item 1** — why a ranked query for "the HWZ quasimodel construction" returned zero results
   against indexed material, with the cause named as (a) coverage/staleness, (b)
   tokenization/query-construction, or (c) a swallowed FTS5 error.
2. **Item 2** — whether `degraded=true` on every empty result set (regardless of true
   degradation) should be made honest (an interface change) or kept and documented (a contract
   correction), with every consumer of `degraded`/`fallback_tier` enumerated before the choice is
   made.

The originating incident's exact query text, theorem/definition numbers, and corpus token counts
are **CARRIED-UNVERIFIED** from the folded prior record and this task's own description; per
`rules/no-record-versioning-in-deliverables.md` / `no-task-references-in-deliverables.md`, none of
that originating-run detail (query strings, counts) is to land in any `agent-system/**` file this
task eventually produces — this report lives under `specs/**`, where it is explicitly permitted,
and is the only place those details are recorded.

## Findings

### Item 1 — Diagnosis (cause, evidence, coverage verdict)

**Cause: (b) — tokenization/query construction, not coverage and not a swallowed error.**

Evidence, all measured fresh in this session against the live global corpus
(`~/Projects/Literature/.literature.db`, 38,955 total `chunks_data` rows):

1. **Coverage is current — (a) is ruled out.** The source document
   (`gabbay_kurucz_wolter_zakharyaschev_2003_many_dimensional_modal_logics`) has 758 rows in
   `chunks_data`. A direct FTS5 `MATCH` for the single term `quasimodel` returns 152 rows from
   `chunks_fts` — the primary bm25 index, not a fallback rung. The chunks were indexed and the
   index is not stale with respect to them.
2. **No FTS5 error occurred — (c) is ruled out.** Reproducing the reported shape
   (`bash literature-search.sh "HWZ quasimodel construction" 5`) returns
   `{"results": [], "degraded": true, "fallback_tier": "none", "query_error": null}` — `query_error`
   is `null` on every reproduction, including a direct trigram-rung probe. Nothing was swallowed;
   the query is syntactically valid and ran to completion at every rung.
3. **The actual mechanism — (b).** `literature-search.sh`'s single-query path (`do_search`) sends
   the full query as one bareword FTS5 `MATCH`, which requires **every** whitespace-separated
   term to appear in a row (documented already in
   `context/project/literature/domain/fts5-query-semantics.md`'s "FTS5's bareword-AND default").
   A direct FTS5 probe of the individual terms shows why this query specifically fails:
   - `quasimodel` → 152 matches; `quasimodel construction` (bareword AND of two terms) → 54
     matches — the substantive content terms are abundant and well-indexed.
   - The literal token `HWZ` → **0** matches anywhere in the corpus. The source text spells the
     three authors' surnames out in full (`Hodkinson` 176 matches, `Wolter` 433, `Zakharyaschev`
     443) and never uses the initialism.
   - The trigram rung (rung 2, triggered on zero rows) does not rescue this either: it retries
     the **whole sanitized query as one quoted phrase**, and the literal substring
     `"HWZ quasimodel construction"` is, unsurprisingly, not contiguous anywhere in the source
     text either (direct trigram probe: 0 rows).
   - Switching to the `--multi` per-term-recall path (`printf '%s\n' "HWZ" "quasimodel"
     "construction" | literature-search.sh --multi`) immediately surfaces multiple on-topic,
     correctly-ranked `bm25`-tier rows from the same document — confirming the content was
     reachable all along and the failure is specific to the single-query bareword-AND path.

**This is a short-query instance of an already-documented failure class, not a new one.** The
existing `fts5-query-semantics.md` doc already documents the bareword-AND recall ceiling, but
frames it as a *long-query* (15-30+ words) problem solved by decomposing into a multi-query. This
incident shows the same AND-poisoning mechanism firing on a **3-word** query that is well within
that doc's own "2-6 words" guidance for the single-query path — the poisoning term here is not
"too many words to all co-occur" but a single out-of-vocabulary shorthand (an author-initials
abbreviation the corpus text never spells that way). The doc does not currently name this
variant; see Context Extension Recommendations.

**Coverage verdict for the task's own "DONE WHEN" item 1**: the FTS5 database **did** cover the
chunks in question — fully and currently. No reindex is indicated. Per "NOT A DATA REPAIR", no
corpus operation was performed and none is recommended.

### Item 2 — The field/comment agreement audit

**Premise correction (re-derived, not carried).** The task description states "three
envelope-construction sites" — a figure that traces back to the original 2026-10-18 record and
has been carried through two subsequent record versions without re-measurement. A fresh `git log`
on `agent-system/extensions/literature/scripts/lib/literature_search_pylib.py` shows commit
`ff880f772` (2026-11-05, "collapse literature-search.sh's self-internal repetition") landed
**after** that original figure was recorded. That refactor's own module docstring confirms the
prior shape directly: `do_search()` used to re-run "an entire second ~230-line copy of the search
pipeline" as a **second, separately-interpolated python3 heredoc** for the project-filter-retry
case — a genuine third site — and the refactor collapsed it into one in-process call to the new
shared `run_single_search()` function.

**Live count today: exactly two envelope-construction sites**, both still carrying the identical
tautological shape:

1. `agent-system/extensions/literature/scripts/lib/literature_search_pylib.py`,
   `run_single_search()` (around the `# --- Envelope construction ---` comment): the
   single-query path, called once for a project-scoped search and, when that yields zero rows,
   called again in-process unscoped (this is the former second site, now the same function
   call rather than a second heredoc).
2. `agent-system/extensions/literature/scripts/literature-search.sh`, `do_multi_search()`
   (the `if merged: ... else: fallback_tier = 'none'` block feeding `degraded = fallback_tier !=
   'bm25'`): the multi-query path.

Both sites share byte-for-byte the same logic shape:
```
if merged:
    ...fallback_tier = 'bm25' | 'phrase_retry' | 'trigram' | 'none' (by tier priority)...
else:
    fallback_tier = 'none'
degraded = fallback_tier != 'bm25'
```
On an empty `merged` set, `fallback_tier` is unconditionally `'none'` and `degraded` is
unconditionally `true` — so a genuine zero-result query and a truly-degraded zero-result query
are indistinguishable in the envelope, exactly as the task describes. This **does** contradict the
comment directly above site 1 (`run_single_search()`'s own in-code comment: "'degraded' is true
whenever the primary bm25 tier is not what answered this is the honest, never-silent signal that
distinguishes 'retrieval degraded' from 'genuine zero-result'" — the code cannot make that
distinction on an empty set, so the comment overpromises).

**Consumer enumeration (complete, cross-checked by two differently-shaped searches).**
- Search 1: `grep -rn "degraded\|fallback_tier\|query_error"` across the entire
  `agent-system/extensions/literature/` tree (all `.sh`/`.py` files).
- Search 2 (independent shape, to catch a consumer outside the literature extension entirely):
  `grep -rn "\.degraded\b\|fallback_tier"` across `agent-system/` and the deployed `.claude/`
  mirror, excluding the literature extension's own source-store copy.

Result, both searches agree: the **only** code that reads `degraded`/`fallback_tier` anywhere in
this repository is `literature-briefing.sh`'s shape-aware parser (its own "Shape-aware parsing"
comment block, which already documents and accepts: the legacy bare-array shape — defaults
`degraded="false"`, `fallback_tier="bm25"` — the single-query envelope object, and the multi-query
envelope object). No other extension, core script, or test asserts on these fields by value.
`tests/test-literature-search.sh` and `test-lit-pipeline.sh` both exercise `query_error` behavior
(the I3a/I3b error-isolation cases) but neither asserts a specific `degraded` value anywhere —
confirmed by grep; no test in the corpus pins the current tautological behavior.

**The banner gate is independent of the tautology, and is NOT to be touched** (task's own hard
constraint, reconfirmed by direct read): `literature-briefing.sh` line ~565,
`if [ "$degraded" = "true" ] && [ "${#briefing_lines[@]}" -gt 0 ]`. The second conjunct already
excludes every empty-result case regardless of what `degraded` reports, so this gate's observable
behavior is unaffected by whatever Item 2 decides. The three existing banner variants
(`trigram_fallback`→trigram, `phrase_retry`, and the generic `*` case) were read verbatim at their
current call site and are not proposed for any textual change.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/literature/index-entries.json` carries a `line_count` field for every
  context file in this extension, including `fts5-query-semantics.md`. If that doc's line count
  changes (per the Context Extension Recommendation below), `index-entries.json`'s entry for it
  must be updated to match, or the index drifts stale against the file on disk — this is a
  hand-authored metadata field for a generated-adjacent artifact, not itself regenerated by any
  script found in this session's search.
- No other generated/derived companion surface was identified as forced stale by this task's
  anticipated edits (the two envelope-construction sites and, conditionally, one context doc).
  `TODO.md`/`state.json` are regenerated by `generate-todo.sh` from state writes this research
  round itself performs via the standard task-status mechanism, not by any edit this report's
  findings would drive.

## Decisions

1. **Item 1 is closed as cause (b)**: tokenization/query-construction (bareword-AND poisoned by
   one out-of-vocabulary term), not coverage/staleness and not a swallowed FTS5 error. No corpus
   operation (reindex, re-ingest, re-convert) is warranted; none was performed.
2. **Item 2's remedy is the honest-value interface change, not the document-only correction.**
   Chosen shape: on an empty result set, `degraded = (query_error is not None)` instead of the
   current unconditional `true`; `fallback_tier` stays `'none'` on an empty set (that part is
   already honest — no tier did answer). On a non-empty result set, `degraded = fallback_tier !=
   'bm25'` is unchanged. Rationale for choosing the interface change over documenting the
   tautology:
   - It is the only option that brings the code into agreement with its own existing comment,
     satisfying the task's own acceptance criterion #3 directly rather than rewriting the comment
     to match the tautology.
   - The consumer enumeration above establishes this change is **safe**: the one code consumer
     (`literature-briefing.sh`) is provably unaffected (its banner gate's non-empty-results
     conjunct already excludes the changed case), and neither test suite pins the old value.
   - It gives a raw-JSON caller — which is exactly what produced the originating incident, per
     the folded prior record's own account of an agent inventing a corpus-grep fallback because
     "the tool told it retrieval had degraded and then told it nothing about what to do next" —
     the *correct* signal directly in the field it already reads, with no secondary lookup or
     documented rule required to interpret it.
   - Retaining `fallback_tier='none'` on empty (rather than inventing a new sentinel) keeps the
     field's existing, already-correct meaning ("no tier answered") untouched; only `degraded`'s
     derivation on the empty branch changes.
3. **Stated rule for a raw-JSON consumer** (closing the task's DONE-WHEN item 4, independent of
   whether a future implementation round lands Decision 2 verbatim): after Decision 2 lands,
   `results == [] AND query_error == null` ⇒ genuine zero-result (nothing matched, retrieval
   healthy); `results == [] AND query_error != null` ⇒ retrieval broke (a hard failure that
   reached every rung on every database that exists); `results != [] AND fallback_tier != 'bm25'`
   ⇒ retrieval degraded but answered (unaffected by this decision). This rule is checkable
   directly from the envelope with no external lookup.
4. **No change to the Decisions-adjacent item**: the folded prior record's own proposed fourth
   banner variant (keyed directly on today's `degraded` flag) is correctly left un-adopted, as the
   task description itself already states — it would fire on every ordinary empty-result query
   under today's tautology. It becomes applicable, as a follow-on, once Decision 2 lands and
   `degraded=true` on an empty set is reserved for a genuine failure.

## Recommendations

1. **Implement Decision 2 at the two live sites** (not three — see Item 2 premise correction):
   `literature_search_pylib.py`'s `run_single_search()` and `literature-search.sh`'s
   `do_multi_search()`. Change only the `else:`/empty branch's `degraded` derivation; leave the
   non-empty branch, `fallback_tier`'s own values, and every banner-variant string byte-identical.
2. **Update the two sites' in-code comments** to state the corrected contract in place (not just
   the code) — the comment immediately above site 1 already claims the honest distinction; make it
   accurate rather than aspirational.
3. **Add the test coverage the task's own description calls for** (a future implement-phase
   concern, not performed in this research round): a case pinning `degraded=false,
   fallback_tier='none'` on a genuine empty/no-error result, a case pinning `degraded=true,
   fallback_tier='none'` on an empty result with a non-null `query_error`, and regression cases
   confirming all three accepted envelope shapes still parse in `literature-briefing.sh` and that
   its banner gate still fires in none of the empty cases.
4. **Extend `fts5-query-semantics.md`** with the short-query, out-of-vocabulary-term variant of
   the bareword-AND failure found in Item 1 (distinct from the long-query case the doc already
   covers), and with the Decision 2/3 envelope contract for `degraded` on an empty set — this is
   the natural home for the "stated, checkable rule" a raw-JSON consumer needs, since the doc
   already documents the single-query envelope shape at the line cited in Findings. If this
   doc's line count changes, update its `line_count` entry in `index-entries.json` to match (see
   Generated/Derived Companion Surfaces).
5. **Do not touch `literature-briefing.sh`'s banner gate or its three banner-variant strings** —
   reconfirmed unnecessary by the consumer-independence analysis above, and explicitly barred by
   the task's own hard constraint.

## Risks & Mitigations

- **Risk**: changing `degraded`'s value is, by the task's own framing, "an interface change" and
  could in principle surprise an undiscovered consumer. **Mitigation**: the consumer enumeration
  above was performed with two independently-shaped greps across the entire literature extension
  and the rest of `agent-system/`/``.claude/`` (the deployed mirror), not a single pattern — both
  agree on exactly one consumer, which is provably unaffected. No test in either literature test
  suite pins the current value. Residual risk is limited to a human or agent reading the raw
  envelope JSON directly and having internalized the old tautological behavior; Decision 3's
  stated rule and Recommendation 4's doc update are the mitigation for that residual case.
- **Risk**: a future caller passing a rare/out-of-vocabulary short query could still hit the same
  class of zero-recall bareword-AND failure Item 1 diagnoses, even after Decision 2 lands — Item 2
  only fixes the *signal*, not the underlying recall ceiling. **Mitigation**: this is the existing,
  already-accepted design tradeoff documented in `fts5-query-semantics.md` ("Known residual
  limitation") and is out of this task's scope (which is the signal's honesty, not the ranking
  algorithm) — Recommendation 4 makes the failure mode more discoverable rather than eliminating
  it, which is the correct scope boundary per the task's own "no speculative change to ranking"
  constraint.

## Context Extension Recommendations

- **Topic**: short-query bareword-AND poisoning by an out-of-vocabulary abbreviation/shorthand.
- **Gap**: `context/project/literature/domain/fts5-query-semantics.md` documents the bareword-AND
  recall ceiling only as a long-query (15-30+ word) phenomenon; it does not name the shorter-query
  variant this diagnosis found, where a single short term absent from the corpus's actual
  vocabulary (an author-initials shorthand, in the diagnosed case) silently zeroes an otherwise
  well-covered 3-word query.
- **Recommendation**: add a short subsection to that doc (see Recommendation 4) naming this
  variant and pointing at `--multi` per-term recall as the existing, already-implemented mitigation
  — no new mechanism is needed, only documentation of a failure mode the existing fallback ladder
  does not rescue (confirmed in Findings: neither `phrase_retry` nor `trigram` relaxes the
  all-terms-present requirement).

## Appendix

- Search queries used (direct `sqlite3`/FTS5, run against `~/Projects/Literature/.literature.db`):
  `quasimodel`, `HWZ`, `quasimodel construction`, `Hodkinson`, `Wolter`, `Zakharyaschev`,
  `"H W Z"`, trigram phrase probe of the full reconstructed query.
- Live script invocations: `literature-search.sh "HWZ quasimodel construction" 5` (single-query
  path, reproduces the zero-result/degraded=true/query_error=null shape) and
  `printf '%s\n' "HWZ" "quasimodel" "construction" | literature-search.sh --multi 5` (multi-query
  path, surfaces on-topic `bm25`-tier rows from the same document).
- `git log --follow -- agent-system/extensions/literature/scripts/lib/literature_search_pylib.py`
  → `ff880f772 2026-11-05 task 328 phase 11: collapse literature-search.sh's self-internal
  repetition` (the commit establishing the premise correction in Findings/Item 2).
- Files read in full: `literature-search.sh`, `lib/literature_search_pylib.py`,
  `literature-briefing.sh` (lines 1-130, 420-670), `fts5-query-semantics.md`.
- Prior-record provenance consulted: the now-terminal, folded record
  `degraded_retrieval_zero_result_directive` and this task's own current description in
  `specs/state.json`, both read in full for the incident narrative and the territory-edge history
  (neither narrative detail is repeated outside this report, per the deliverable-hygiene
  constraint the task description states for any `agent-system/**` file).
