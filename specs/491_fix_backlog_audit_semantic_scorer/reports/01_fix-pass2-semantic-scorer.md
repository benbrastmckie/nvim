# Research Report: Task #491

**Task**: 491 - Fix the Pass-2 semantic scorer in audit-task-proposals.sh
**Started**: 2026-11-29T09:33:16Z
**Completed**: 2026-11-29T09:42:59Z
**Effort**: medium
**Dependencies**: None (task 492 depends on this task; out of scope here, see Context & Scope)
**Sources/Inputs**:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh` (the scorer under study)
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` (existing hermetic fixtures)
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` (the design document the
  scorer implements, including the False-Negative Posture section at the dispatch-cited location)
- The live corpus: `specs/state.json`'s `active_projects` (159 records with title/description) and
  `specs/archive/state.json`'s `completed_projects`/`archived_projects`/`abandoned_projects` (600
  records) — 759 corpus documents total, read fresh for this research and tokenized with the
  script's own `tokenize`/`stopwords` definitions reproduced verbatim in a scratch jq harness
- Live record `project_number: 390` (`migrate_mis_sited_agent_system_tasks`), the real corpus record
  the dispatch's measured defect names
- Ad hoc jq experiments run against the above (scratchpad, not committed) measuring four candidate
  normalization schemes across six constructed/real proposal-vs-record pairs
**Artifacts**: specs/491_fix_backlog_audit_semantic_scorer/reports/01_fix-pass2-semantic-scorer.md (this report)
**Standards**: report-format.md, backlog-reconciliation.md, subagent-return.md
**Landing Target**: a plan for `/orchestrate 491 --plan` to implement against
`agent-system/extensions/core/scripts/audit-task-proposals.sh`,
`agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`, and
`agent-system/extensions/core/context/patterns/backlog-reconciliation.md` — all three are named by
the dispatch's REQUIRED OUTCOMES and are ready to plan against with no located obstruction.

## Executive Summary

- The dispatch's measured defect reproduces exactly: `token_overlap_score`'s `$inter / min($la,$lb)`
  degenerates to "what fraction of the PROPOSAL's tokens appear anywhere in the record" whenever the
  proposal is the smaller side — which this research confirms is true for essentially every
  proposal-vs-corpus-record comparison in this repo's real corpus (proposals run tens of tokens;
  several live corpus records, e.g. project 390 at 933 unique tokens, run into the hundreds).
- **Proposal-side normalization is not a fix — it is mathematically identical to the current
  defective metric whenever the proposal is the smaller side**, which this research shows is the
  overwhelmingly common case. Recommending it as the replacement would ship a metric indistinguishable
  from the bug.
- **Plain Jaccard (intersection / union) fixes the measured defect** (0.028 on the measured
  false-positive shape, vs. 0.4 threshold) **but introduces a second, distinct defect**: two SHORT,
  topically unrelated proposals that both carry this repo's standard boilerplate paragraph still
  score 0.408 under plain Jaccard — above threshold — because Jaccard has no notion of which shared
  tokens are substantive versus scaffolding when both sides are comparable in length. Measured
  directly in this research (see Findings).
- **Document-frequency (DF) weighting, applied as IDF-weighted Jaccard, resolves both defects
  simultaneously** and, measured against the live corpus's actual DF table (759 documents), preserves
  every existing required assertion in `test-audit-task-proposals.sh`'s Fixture A with margin to
  spare, at the SAME threshold (0.4) the script already names. No stopword hand-extension with repo
  nouns is needed; the house-style inflation the dispatch names (`agent`, `system`, `source`,
  `store`, `extensions`, `core`, `scripts`, `specs`, `json`) falls out of the corpus's own measured
  document frequencies (`agent` appears in 698/759 = 92% of corpus documents; `system` in 90%;
  `source` in 89%) rather than needing to be named in code.
- **Recommendation**: replace the metric with IDF-weighted Jaccard, keep the mechanical-pass branches
  untouched, keep `SEMANTIC_THRESHOLD` at `0.4` as the measured starting point, and let the
  implementation phase's own run of the required regression fixture (Outcome 4) plus the existing
  Fixture A be the final arbiter of whether `0.4` needs a small adjustment once the exact
  implementation (smoothing constant, corpus-doc count at implementation time) is in place.
- A genuine, disclosed residual risk remains: an extremely terse proposal compared against an
  extremely long corpus record (hundreds of unique tokens) can still under-score even under
  IDF-weighted Jaccard, because Jaccard's union-sized denominator is inherently sensitive to large
  length asymmetry in a way the current defective metric is not (the current metric gets this one
  case right only by also getting the opposite case catastrophically wrong). This is a known,
  bounded trade-off to record in the False-Negative Posture update, not a blocking defect — see
  Risks & Mitigations.

## Context & Scope

**What is being evaluated**: the Pass-2 semantic scorer's token-overlap normalization inside
`agent-system/extensions/core/scripts/audit-task-proposals.sh`'s `JQ_PROGRAM_BODY` (specifically
`tokenize`, `stopwords`, and `token_overlap_score`), and the `SEMANTIC_THRESHOLD` constant (`0.4`,
currently hardcoded as `--argjson threshold 0.4` at the `jq` invocation). The scope is bounded by the
dispatch's five REQUIRED OUTCOMES: (1) fix the normalization asymmetry, (2) reduce boilerplate
inflation without a repo-noun stopword hand-extension, (3) re-measure the threshold against the new
metric and update both the script's own comment block and
`context/patterns/backlog-reconciliation.md`'s False-Negative Posture section (around line 104),
(4) add a regression fixture built from the measured pair that fails against the current scorer, and
(5) leave the mechanical-pass (`mech_class`, Pass 1) branches of `record_verdict` untouched — only
`Pass-2`-only verdicts (a semantic-score-only hit with `mechanical_class` of `none` or weak
`overlap`) are in scope.

**Explicitly out of scope** (per the dispatch, not re-litigated here):
1. The consumer-side confirm-contract filter in `commands/task.md`, `commands/review.md`,
   `commands/errors.md` — filed separately as task 492, which depends on this task.
2. The size of the `audit_verdict` blob persisted into `specs/state.json` — deliberately left
   unmeasured here; the dispatch instructs measuring it only after this fix lands, since this fix is
   expected to shrink Pass-2-only verdict volume materially.

**Constraint carried forward from the existing design**: the dispatch is explicit that the
recall-biased **False-Negative Posture** (documented in `backlog-reconciliation.md`) is sound and
must be preserved — the fix is to the metric, not a de facto tightening of the threshold to "quiet
down" a noisy run. This research treats "does the fixed metric still classify the existing
hermetic-fixture's required true-positive case correctly at the SAME threshold" as the primary
acceptance bar for any candidate metric, not merely "does it kill the one measured false positive."

## Findings

### The measured defect reproduces, and the mechanism generalizes beyond the one cited record

Reproducing the dispatch's own numbers with the script's exact `tokenize`/`stopwords` definitions
against the real record 390 (`migrate_mis_sited_agent_system_tasks`, 933 unique tokens after
tokenization — confirmed, not merely carried from the dispatch) and a reconstructed proposal of
similar shape to the one named ("make generate-task-order.sh read active_goal"):

| Pair | proposal tokens | record tokens | shared | `$inter/min` (current) | Jaccard | proposal-side (`$inter/|p|`) |
|---|---|---|---|---|---|---|
| false-positive (reconstructed "active_goal" proposal vs. record 390) | 29 | 933 | 26 | **0.897** (clears 0.4) | 0.028 | **0.897** (identical to current) |

The proposal-side column is numerically **identical** to the current `$inter/min` column in this
row — not merely close — because `min(29, 933) = 29 = |proposal|`. This is not a coincidence of this
one pair: `min(la, lb) = la` (the proposal's own token count) for *any* pair where the proposal is
the smaller side, which is the dispatch's own stated premise ("the smaller side is almost always the
incoming proposal"). **Proposal-side normalization and the current metric are the same function on
the entire class of pairs the dispatch is trying to fix.** Any plan that adopts proposal-side
normalization as presented would ship the defect under a new name.

### Plain Jaccard fixes the measured case and preserves the existing required true-positive, but has its own blind spot

Running the same harness against the hermetic suite's own Fixture A pair that Pass 2 exists to
catch (`310-analog` vs. `272`, the case whose mechanical class is deliberately weak — `overlap`,
one shared path — so the semantic pass is the only thing that classifies it correctly):

| Pair | proposal tokens | record tokens | shared | Jaccard | Required outcome |
|---|---|---|---|---|---|
| `310-analog` vs `272` (genuine duplicate, Fixture A) | 14 | 24 | 12 | **0.462** (clears 0.4) | must clear threshold — confirmed |
| `309-analog` vs `302` (Fixture A, mechanically caught anyway) | 12 | 19 | 11 | 0.550 | mechanical `subset` already decides this one |
| `311-analog` vs `302` (Fixture A, genuinely-new) | 12 | 19 | 0 | 0.000 | must stay below threshold — confirmed |
| false-positive (active_goal vs record 390) | 29 | 933 | 26 | **0.028** (below 0.4) | must stay below threshold — confirmed |

Plain Jaccard alone already satisfies every assertion `test-audit-task-proposals.sh` currently makes,
at the unchanged `0.4` threshold. However, a second, independently constructed pair exposes a defect
plain Jaccard does not fix — two SHORT proposals of comparable length that share only this repo's
standard house boilerplate paragraph (`"SOURCE STORE IS THE EDIT TARGET: ... REDEPLOY AFTERWARDS via
deploy-headless.sh"`, the convention `rules/source-store-deploy-boundary.md` prescribes and that a
large fraction of real `meta`-type task descriptions in this corpus actually carry):

| Pair | proposal tokens | record tokens | shared | Jaccard |
|---|---|---|---|---|
| two unrelated short proposals sharing only the house boilerplate paragraph | 34 | 36 | 20 | **0.408** (clears 0.4 — false positive) |

This is the second, independent dimension the dispatch's Outcome 2 names: fixing the asymmetric
normalization (Outcome 1) does not by itself "reduce boilerplate inflation" when both sides are
comparable in length, because Jaccard treats every shared token as equally informative regardless of
whether it is scaffolding or subject matter.

### Document-frequency weighting resolves both dimensions at once, measured against the real corpus

A document-frequency table was built over the full live corpus (759 documents: 159 live
`active_projects` with title/description + 600 archived) using the script's own tokenizer, via a
single `reduce` pass (`reduce (docs[] | tokenize | .[]) as $w ({}; .[$w] += 1)` — an
O(total-tokens) pass; a naive per-word `index()` approach over the same corpus did not complete in
120 seconds and must be avoided in the implementation). The measured top document frequencies
confirm the dispatch's own characterization of the shared tokens as "house style, not subject
matter" with real numbers, not an assumption: `agent` appears in 698/759 (92%) of corpus documents,
`system` in 685/759 (90%), `source` in 676/759 (89%), `claude` in 672/759 (88%), `extensions` in
663/759 (87%), `store` in 655/759 (86%), `file` in 650/759 (86%), `scripts` in 557/759 (73%), `specs`
in 544/759 (72%), `json` in 533/759 (70%), `core` in 569/759 (75%).

Applying smoothed IDF weights (`idf(w) = ln(N / df(w))`) to a Jaccard numerator and denominator
(`weighted_jaccard = Σ idf(t) for t in intersection / Σ idf(t) for t in union`) and re-running every
pair above:

| Pair | plain Jaccard | **IDF-weighted Jaccard** | Required outcome |
|---|---|---|---|
| `310-analog` vs `272` (Fixture A, must-catch) | 0.462 | **0.428** (clears 0.4 — margin ~7%) | preserved |
| `311-analog` vs `302` (Fixture A, genuinely-new) | 0.000 | 0.000 | preserved |
| false-positive (active_goal vs record 390) | 0.028 | **0.0099** (further below 0.4) | preserved, wider margin |
| two short proposals sharing only house boilerplate | **0.408 (fails)** | **0.0836** (clears, correctly below 0.4) | **fixed — plain Jaccard alone does not fix this case** |

IDF-weighted Jaccard is the only candidate of the four measured (current `/min`, proposal-side,
plain Jaccard, IDF-weighted Jaccard) that satisfies every row simultaneously at the unchanged `0.4`
threshold. It requires no hand-authored stopword additions naming this repo's nouns — the dispatch's
explicit prohibition — because the down-weighting is derived from the corpus's own measured
frequencies at run time, which is also why it generalizes to a different repo's own house style
without code changes (a different deploy's structural vocabulary will simply have different, but
still correctly down-weighted, high-DF tokens).

### A disclosed residual: extreme length asymmetry between a terse genuine duplicate and a very long record

Constructing a *genuine* near-duplicate of record 390's actual topic, written tersely (21 tokens,
vs. record 390's 933):

| Pair | shared | plain Jaccard | IDF-weighted Jaccard |
|---|---|---|---|
| terse genuine restatement of record 390's topic vs. record 390 itself | 20/21 | 0.021 | 0.012 |

Both Jaccard variants score this pair **below** the 0.4 threshold — a false negative neither
candidate metric catches, even though 20 of the terse proposal's 21 tokens are present in the
record. This is not a flaw unique to the weighting scheme; it is intrinsic to any symmetric
(union-denominator) measure once one side is roughly 40x longer than the other — the union is
dominated by the long side's vocabulary regardless of weighting. The current (defective) metric
"catches" this particular shape of pair only as a side effect of the same asymmetry that produces
its false positives; no candidate measured here reproduces that behavior without also reproducing
the false-positive defect. This trade-off is inherent to the metric family the dispatch asks to
adopt (Jaccard-shaped, union-normalized) and should be named explicitly as a known limitation when
Outcome 3 updates the False-Negative Posture section, rather than silently left for a future
incident report to rediscover. See Risks & Mitigations.

### Mechanical-pass isolation (Outcome 5) is structurally easy to satisfy

`record_verdict`'s `mech_class` branches (`exact`/`subset`/`superset`, lines corresponding to the
`if $mc == "exact" ... elif $mc == "subset" ... elif $mc == "superset"` chain) do not reference
`token_overlap_score` or `$sem_score` at all except as a carried-through output field, and the
`covered`/`all_covered`/`any_overlap`/`mech_class` predicate chain is entirely independent of
tokenization. A metric swap confined to `tokenize`, `stopwords`, and `token_overlap_score` (plus the
new DF pre-pass) does not touch any mechanical branch; this was confirmed by reading the full
`record_verdict` definition (`audit-task-proposals.sh:358-402`) rather than assumed.

## Decisions

- **Adopt IDF-weighted Jaccard as the Pass-2 metric**, replacing `$inter / min($la, $lb)` with
  `(Σ idf(t) : t ∈ ta∩tb) / (Σ idf(t) : t ∈ ta∪tb)`, where `idf` is computed once per audit
  invocation from a document-frequency table built over the full corpus (`full_corpus($live;
  $archive)`, the same corpus already assembled in the existing script) using the existing
  `tokenize` definition unchanged. This is a metric replacement, not a constant retune, per the
  dispatch's own framing of the defect ("the asymmetry, not the constant, is the defect").
- **Reject proposal-side normalization** as the chosen metric: measured as mathematically identical
  to the current defective metric in the dominant case (proposal smaller than record), so adopting
  it would not discharge Outcome 1.
- **Reject plain (unweighted) Jaccard** as sufficient on its own: it fixes the one measured defect
  but was measured to fail on a second, independently constructed boilerplate-sharing pair of
  comparable length, which is squarely inside Outcome 2's scope.
- **Reject hand-extending the stopword list with repo nouns** as the mechanism for Outcome 2, per the
  dispatch's explicit instruction; DF weighting achieves the same suppression of `agent`/`system`/
  `source`/`extensions`/etc. without naming any of them in code, and generalizes to a different
  deploy's own house vocabulary.
- **Do not change `SEMANTIC_THRESHOLD` from `0.4` as a starting point.** Measured against the real
  corpus's current DF table, `0.4` already correctly separates every tested true-positive case
  (margin ~7% on the tightest case, `310-analog`/`272` at 0.428) from every tested false-positive
  case (all ≤0.084, a 5-40x margin below threshold). The implementation phase should still run both
  the existing Fixture A and the new required regression fixture (Outcome 4) against its actual
  implementation — the exact smoothing constant chosen for `idf` and the corpus document count at
  implementation time can shift these numbers slightly from this report's prototype measurements —
  and adjust the constant only if that run demonstrates a need, recording the measured scores in the
  updated comment block per Outcome 3.
- **Do not attempt to also close the extreme-length-asymmetry false-negative edge** (terse genuine
  duplicate vs. a very long record) within this task. It is a disclosed, bounded trade-off of the
  Jaccard-shaped metric family the dispatch directs adoption of, not a regression this task
  introduces relative to a metric that handles it correctly — the current metric only "handles" it
  by also producing the defect this task exists to fix.

## Recommendations

1. **(Primary, required for Outcome 1+2)** Implement IDF-weighted Jaccard as described in Decisions.
   Concretely: add one `reduce`-based document-frequency pass over `full_corpus($live; $archive)`
   (reusing the existing `tokenize` def, never a per-word `index()` scan — measured to not complete
   within 120s at this corpus's current size) immediately before the per-proposal loop, thread the
   resulting DF table (plus a smoothing choice, e.g. `idf(w) = ln((N+1)/(df(w)+1)) + 1` to stay
   positive and finite for the N=0/1-document corpora the hermetic test's own small synthetic
   fixtures use) through to a replaced `token_overlap_score`, and leave every other `record_verdict`
   branch untouched (Outcome 5).
2. **(Required for Outcome 3)** Re-run the implementation's own version of the measurements in
   Findings — at minimum, Fixture A's three cases plus the new regression fixture — before finalizing
   `SEMANTIC_THRESHOLD`. Update the script's comment block (currently at
   `audit-task-proposals.sh:264-270`) to name the new metric, the measured scores for both the
   true-positive and false-positive sides, and that the asymmetry (not the constant) was the defect
   being corrected — mirroring this report's own measured numbers rather than re-deriving them from
   scratch if they still hold after implementation.
3. **(Required for Outcome 3)** Update `context/patterns/backlog-reconciliation.md`'s False-Negative
   Posture section (around line 104) to (a) name the corrected metric, (b) retain the recall-biased
   framing (a false positive still costs "one line's dismissal"; a false negative is still the
   expensive error), and (c) explicitly disclose the extreme-length-asymmetry residual named in
   Findings/Risks as a bounded, known trade-off of the adopted metric family — so a future reader
   encountering that shape of miss does not mistake it for an unconsidered regression.
4. **(Required for Outcome 4)** Add a new fixture to `test-audit-task-proposals.sh` modeled directly
   on the measured false-positive shape in Findings: a synthetic long corpus record (hundreds of
   unique tokens, built the same way Fixture A's records are — plain JSON heredocs, no live-state
   dependency) sharing only generic/structural vocabulary with a short, subject-unrelated proposal
   that declares a disjoint `file_scope`, asserting the resulting verdict is `genuinely-new` (or at
   worst `scope-blind` if the synthetic record declares no `file_scope`) and explicitly NOT
   `duplicate-of-open`/`covered-by-closed`, with `mechanical_class: "none"` and `semantic_score`
   below the (possibly re-measured) threshold. Confirm this fixture fails against the current,
   unmodified scorer before the fix lands, per the dispatch's explicit requirement.
5. **(Not required, worth a one-line mention in the plan rather than a separate task)** Structural
   scaffolding stripping (fenced code blocks, section banners, raw path fragments) was evaluated
   qualitatively and found unnecessary to meet Outcomes 1-2 given IDF weighting's measured
   sufficiency; it is not recommended as additional required work for this task, since it would add
   implementation surface without closing a gap the measurements above show still open.

## Risks & Mitigations

- **Risk**: the threshold's margin on the true-positive side (measured ~7% for `310-analog`/`272`
  under IDF-weighted Jaccard) is narrower than its margin on every measured false-positive side
  (5-40x). A corpus composition shift (as the live corpus grows past today's 759 documents, or as
  its vocabulary mix changes) could in principle move a near-threshold true-positive below `0.4`.
  **Mitigation**: this is exactly why Recommendation 2 requires the implementation to re-measure
  against its own corpus snapshot and its own exact smoothing constant rather than copying this
  report's prototype numbers verbatim into the comment block; if the implementation's own measured
  margin is materially different, lowering the threshold slightly (there is ample room on the
  false-positive side to do so) is the correct, documented response — never silently accepting a
  narrower-than-measured margin.
- **Risk**: the disclosed extreme-length-asymmetry false negative (a terse proposal vs. an
  unusually long corpus record like project 390's 933 tokens) is a real, if narrow, gap the new
  metric does not close relative to one specific shape the old metric happened to catch.
  **Mitigation**: per Decisions, this is accepted and disclosed rather than solved here — solving it
  would require abandoning symmetric, union-normalized scoring in favor of some length-independent
  measure, which the research above shows (via the `weighted_proposal_coverage` experiment, which
  scored the *false positive* case at 0.76, high enough to still clear threshold) reopens Outcome 1's
  defect from a different angle. No measured candidate in this family avoids trading one of the two
  failure shapes for the other; Jaccard-shaped scoring trades toward the dispatch's own stated
  priority (false positives are cheap to dismiss; false negatives are the expensive error) in every
  case except this one narrow, now-disclosed shape.
- **Risk**: computing a document-frequency table over the full corpus on every invocation adds a
  measurable O(corpus-size) pass that did not exist before. **Mitigation**: measured in this
  research to complete well within seconds at 759 documents using the `reduce`-based counting
  pattern (the naive per-word-indexed alternative did not complete in 120 seconds and must be
  avoided); the existing script already does O(corpus-size) work per proposal for both passes, so
  one additional O(corpus-size) pass shared across all proposals in a single invocation is not a
  qualitative regression in cost.

## Context Extension Recommendations

- **Topic**: document-frequency / IDF weighting as a general technique for token-overlap matchers in
  this agent system.
- **Gap**: `context/patterns/backlog-reconciliation.md` documents the token-overlap Pass 2 and its
  False-Negative Posture, but (before this task's Outcome 3 update) has no language distinguishing
  "shared tokens that are house-style scaffolding" from "shared tokens that are subject matter," and
  no other context file in this repo documents DF/IDF weighting as a reusable technique for a future
  matcher that faces the same length-asymmetry-plus-boilerplate shape (a plausible future case: any
  matcher comparing short user-facing text against this repo's own long, convention-heavy records).
- **Recommendation**: once Outcome 3's update to `backlog-reconciliation.md` lands, consider whether
  the DF-weighting technique itself (corpus-wide document frequency, smoothed IDF, applied to a
  Jaccard-shaped overlap measure, computed once per invocation and shared across comparisons) is
  general enough to warrant its own short entry in `context/patterns/` rather than living only
  inside this one document — a judgment call for the implementation/plan phase, not a separate task
  to file now.

## Appendix

### Search queries / commands used

- `grep -n "migrate_mis_sited_agent_system_tasks\|active_goal" specs/state.json specs/archive/state.json`
- `jq -c '.active_projects[] | select(.project_number==390)' specs/state.json` — retrieved the real
  record 390 text used for the verbose-record measurements.
- Corpus assembly: `jq -c '[.active_projects[] | ((.title // "") + " " + (.description // ""))]'
  specs/state.json` unioned with the equivalent query over
  `specs/archive/state.json`'s `completed_projects`/`archived_projects`/`abandoned_projects` → 759
  total corpus documents (159 live + 600 archived).
- Document-frequency computation: `reduce (docs[] | tokenize | .[]) as $w ({}; .[$w] += 1)` over the
  759-document corpus, using the tokenizer and stopword list reproduced verbatim from
  `audit-task-proposals.sh:275-288`.
- All four candidate metrics (`$inter/min`, proposal-side, plain Jaccard, IDF-weighted Jaccard) were
  computed with standalone jq scripts in this session's scratchpad directory (not committed; not a
  project artifact) against: the real record 390, a reconstructed proposal matching the dispatch's
  cited shape, the existing hermetic suite's Fixture A pairs (`309`/`310`/`311`-analog vs. `302`/
  `272`), and two newly constructed pairs (a terse genuine restatement of record 390's topic; two
  short proposals sharing only the standard house boilerplate paragraph).

### References

- `agent-system/extensions/core/scripts/audit-task-proposals.sh:264-421` — the full
  `JQ_PROGRAM_BODY`, in particular `tokenize`/`stopwords` (lines 275-288), `token_overlap_score`
  (lines 290-296), and `record_verdict` (lines 358-402, confirming mechanical-branch isolation).
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh:48-140` — Fixture A, the
  existing required true-positive/true-negative assertions this task must not regress.
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md:72-117` — Pass 2 and the
  False-Negative Posture section Outcome 3 requires updating.
- `.claude-extensions.json` — confirmed the source-store edit target is
  `agent-system/extensions/core/` for this repo, per `rules/source-store-deploy-boundary.md`.
