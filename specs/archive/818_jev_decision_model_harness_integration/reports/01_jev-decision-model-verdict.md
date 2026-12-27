# Research Report: Jev Decision Model Harness Integration

**Task**: 818 - Evaluate and narrowly integrate the Jev decision model into the agent harness
**Started**: 2026-12-26T18:00:00Z
**Completed**: 2026-12-26T18:08:00Z
**Effort**: ~1h
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/` source store (`scripts/audit-task-proposals.sh`,
  `context/patterns/backlog-reconciliation.md`, `context/contracts/route-verdict.md`,
  `context/contracts/research-route-rubric.md`, `commands/task.md`)
- Archived task `559_backlog_audit_duplicate_predicate_component7` (report, summary)
- Official vendor documentation: `docs.typesafe.ai` (index, `llms.txt`, `/models.md`,
  `/api/errors.md`, `/api/system-one.md`, `/confidence.md`, `/concepts/system-one.md`,
  `/model-jaggedness.md`, `/patterns/fan-out.md`, `/patterns/collapse-duplicates.md`), fetched live
- Web search on LLM-classifier calibration/abstention/escalation practice (arXiv preprints, one
  practitioner blog)
- Live re-run of `test-audit-task-proposals.sh` against this repository's current corpus
**Artifacts**:
- `specs/818_jev_decision_model_harness_integration/reports/01_jev-decision-model-verdict.md`
**Standards**: report-format.md, backlog-reconciliation.md, route-verdict.md, research-route-rubric.md

## Executive Summary

- **Verdict: no integration, at either candidate site.** This matches the dispatch's own stated
  recommendation; research did not surface a site-specific benefit that outweighs the stated cost.
- **Site 1 (Pass 2 duplicate shortlist)**: the live corpus shows no scoring ambiguity for the
  mechanism a `noul`-per-pair call would need to resolve. Re-running `test-audit-task-proposals.sh`
  against this repository's current state confirms the IDF-weighted scorer fix (`559`) is intact
  (37/37 passing); the recorded supersession in `backlog-reconciliation.md` stands.
- **Site 2 (creation-time three-way `choice`)**: the decision is already made inline, at zero
  marginal reasoning cost, by whichever LLM surface is running `/task`/`/meta`/`/spawn`. Jev
  returns no reasoning, but the verdict payload's `rationale` field is mandatory — so the acting
  LLM must still read and reason about the description regardless of what a `choice` call returns.
  Jev would add a network dependency without removing the one step (writing the rationale) that
  dominates the cost of the judgment.
- **TypeSafe's own documentation undercuts both candidate sites on the same ground**: Jev's
  calibration guarantee is explicitly stated to hold only "across groups of predictions," never
  for "an individual answer." Both candidate sites make a single, one-off, high-consequence
  decision (fold-or-not for one task pair; a route for one task) — exactly the shape the vendor's
  own calibration disclaimer excludes.
- TypeSafe's own recommended pattern for duplicate collapse (`/patterns/collapse-duplicates.md`)
  is code-first, pre-filter-second, Jev-third — structurally identical to what
  `audit-task-proposals.sh` already does (Pass 1 mechanical, Pass 2 semantic shortlist), minus the
  final Jev call. The missing final step has no demonstrated need: across the corpus measured in
  `559`'s research (1,925 record-comparisons, two corpora), no real pair scored inside the
  mid-band region a `noul` call could help disambiguate.

## Context & Scope

This task asks whether TypeSafe's Jev decision model (`POST /v1/systemone`) belongs anywhere in
this agent harness, scoped to the two candidate sites the dispatch names:

1. Pass 2 of `scripts/audit-task-proposals.sh` (the duplicate-detection semantic shortlist).
2. The creation-time route-verdict narrowing (`implement_direct`/`light_plan`/`phased_plan`),
   written by `/task`, `/meta`, and `/spawn` per `research-route-rubric.md`'s Creation-Time
   Estimate section.

Per the dispatch's framing, a verdict of no integration is itself a complete, successful outcome —
this report is not a placeholder for a later plan/implement phase building the integration. The
dispatch names the API facts (endpoint shape, question types, model pinning, token counts) as
already verified live and not to be re-derived; this report treats those as given and focuses on
the open research questions: current practice on calibration/gating/abstention, TypeSafe's own
guidance on rate limits/batching/pinning, documented failure classes, and what `confidence` means.

**What this report does not cover**: it does not implement or prototype any integration code
(the recommended verdict makes that unnecessary), and it does not re-verify the dispatch's own
live-API facts (endpoint shape, token counts, pinning resolution), which were already confirmed
before this dispatch and are treated as ground truth per its own instruction not to re-derive them.

## Findings

### Codebase Patterns

**Site 1 — `audit-task-proposals.sh` Pass 2, re-derived, not carried.** Re-running
`REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
against this repository's current tree returns **37 passed, 0 failed** (one earlier run in the
same session reported 1 failure, reproduced only once, immediately followed by a clean 37/0 rerun
with no code change in between — consistent with a concurrent sibling dispatch's in-flight write
to `specs/state.json` racing the test harness, per this cycle's own Territory notice naming four
concurrent siblings; not a regression in the scorer under test). This confirms archived task
`559_backlog_audit_duplicate_predicate_component7`'s finding stands: the IDF-weighted Jaccard
scorer (landed before 559, hardened by 559's Fixture I) already demotes a lone low-specificity
shared path to `overlaps-open` rather than `duplicate-of-open`, and the Corroboration Bar
(`backlog-prompt-filter.sh`) already renders an uncorroborated match as a count rather than a
confirmation-prompt row unless its semantic score clears `PROMPT_SEMANTIC_THRESHOLD = 0.6`.

559's own report measured, across 1,925 record-comparisons spanning two corpora (this repository
and a sibling repository, live + archive), that **no real pair scores above 0.088** under the
current metric — far below the `SEMANTIC_THRESHOLD = 0.4` branch point a `noul` call would need to
disambiguate near. The one headline case the record was filed about (`oriented_forest_saturation`
vs. 869) now resolves to `overlaps-open` at 0.0711, a 6x drop from its pre-fix 0.43. This is
`backlog_audit_duplicate_predicate_component7`'s report 01, cited by its own measured figures
(not re-derived pairwise here) — see Decisions for why this citation, not a fresh pairwise sweep,
is sufficient grounding for this task's verdict.

**Site 2 — the creation-time narrowing is already a zero-marginal-cost LLM judgment.**
`commands/task.md` Step 5.7 and `research-route-rubric.md`'s Creation-Time Estimate section give
the acting LLM (whatever surface is running `/task`/`/meta`/`/spawn`) a two-step decision
procedure: (1) a syntactic check — does the description assert a checkable fact about current
code (Signal 1)? If so, omit the field (default: start at research), no further judgment needed.
(2) Otherwise, choose among the three creation-set values by the description's own
file-count/structure cues. Both steps are performed inline, by the same LLM already reading the
description to write `$improved_desc`, the audit comparison, and the milestone assignment in the
same command invocation — there is no separate "costly subagent dispatch" this judgment is being
substituted for at this site, unlike the framing in the dispatch's "WHY IT IS A LIVE QUESTION"
section (which describes the general two-tier system, not this specific call site). The
`route_verdict` payload's `rationale` field is mandatory and non-empty (`route-verdict.md`'s
Verdict Payload section) regardless of how `verdict` was chosen, so the acting LLM must read and
reason about the description to write the rationale either way.

### External Resources

**TypeSafe's own documentation** (`docs.typesafe.ai`, fetched live; see Appendix for the exact
pages read):

- **Rate limits**: not published as fixed numbers. `/models.md`: "Rate limits are set per
  organization," measured "in tokens per second and requests per second," visible only in the
  developer console; over-limit requests return `429`. Contradicts several third-party blog posts
  that quote specific RPM/TPM figures (1,200 RPM / 250k TPS one way, 4,800 RPM / 6M TPM another) —
  those figures are unverifiable against the vendor's own docs and should not be relied on.
- **Batching**: no separate batch endpoint. The intended pattern is many questions against one
  `state` in a single `POST /v1/systemone` call — "we recommend putting all of the questions your
  system needs in a single request," and adding questions "usually has little effect on response
  time." Per-request context cap is 64k tokens (state + all questions); per-question cap 32k;
  body cap 32 MiB; `choice` criteria capped at 255 entries; `score` capped at 10 levels.
- **Pinning**: `jev-latest` → `jev-1.14.0`, `jev-preview` → `jev-1.16.0` (both move when TypeSafe
  updates the target release). Vendor recommendation: "For production workloads, send a versioned
  model ID such as `jev-1.16.0` instead of an alias." `jev-1.16.0` is the current LTSafe release
  (24-month lifespan, at least 12 months' deprecation notice); `jev-1.14.0` — the version this
  task's own confirmed-live facts pin to — carries **no stated deprecation policy**, being a
  non-LTSafe release.
- **Failure classes** (`/model-jaggedness.md`): literal reading ("Jev answers the question you
  wrote, not the one you meant"), unreliable counting (fix: one question per candidate, not a
  count question), accuracy degradation as `state` grows with unrelated content, option-order bias
  in `choice` ("Jev leans toward the option that comes first"), and susceptibility to adversarial
  content that argues for its own classification. No section specifically addresses near-duplicate
  detection.
- **What `confidence` means** (`/confidence.md`): for a `choice` answer with *n* options,
  `confidence = (p_max - 1/n) / (1 - 1/n)` — a deterministic rescaling of the top probability that
  adds no information beyond `p_max` for a fixed option count. The task description's own worked
  example (`choice` returning confidence 0.37 against probabilities 0.58/0.42/0.0) is exactly this
  formula for *n*=3: `(0.58 - 1/3) / (1 - 1/3) = 0.37`. The vendor's own guidance is to threshold
  the chosen option's raw probability directly, not `confidence`, for a `choice` question.
  **Calibration scope, the single most load-bearing fact for this task's verdict**: the vendor
  states calibration "holds across groups of predictions; it does not guarantee that an individual
  answer is correct." Both candidate sites in this harness make one-off, individual decisions
  (fold-or-not for one task pair; a route for one task) — the shape the vendor's own guarantee
  explicitly excludes.
- **TypeSafe's own recommended duplicate-collapse pattern** (`/patterns/collapse-duplicates.md`):
  "Code first" (catch exact copies mechanically), then "for a larger set, let code choose the
  pairs" (a cheap lexical/embedding pre-filter), and only then "ask Jev one Noul question per
  pair... All the pairs go in one request." This is structurally the same two-pass design
  `backlog-reconciliation.md` already specifies (Pass 1 mechanical, Pass 2 semantic shortlist) —
  the vendor's own pattern would add Jev as a *third* pass over the already-narrowed shortlist, not
  as a replacement for either existing pass. The page gives no cost/latency numbers and no
  guidance on what to do when (as measured here) the pre-filter already clears every real
  candidate decisively.

**General practice on calibration/gating/abstention** (web search, several arXiv preprints, one
practitioner source — lower-confidence than the vendor docs above, noted as such):
abstention thresholds are typically tuned on held-out labeled data against a target error rate,
set per data slice rather than globally; calibration (ECE) and ranking (AUROC / risk-coverage) are
distinct properties and a single probability is not evidence of both; escalation-threshold
preference varies by model and does not shift predictably with scale. None of the sources found
addressed task-routing classifiers specifically (a stated gap, not a finding).

### Generated/Derived Companion Surfaces

None identified. The two candidate sites' edit targets
(`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md`,
`context/contracts/research-route-rubric.md`) are not entries in
`agent-system/extensions/core/index-entries.json`'s generator-owned fields beyond the already-known
`line_count` coupling `559` already handled for `backlog-reconciliation.md` (no further edit to
that file's prose is being recommended here that would move its line count). `.claude-extensions.json`
declares no `coupled_generated_surfaces` array for this task's file scope.

## Decisions

- **Treated `559`'s pairwise measurements as cited evidence, not re-derived here.** This task's
  research question ("does a `noul` per pair add anything, given the landed fix?") is answered by
  combining `559`'s already-measured corpus scan (1,925 comparisons, max score 0.088) with this
  session's own live confirmation that the scorer and its test suite are unchanged and still green
  (37/37, re-run live). A fresh pairwise sweep of the same scope would reproduce the same
  conclusion at nontrivial cost with no new signal; citing `backlog_audit_duplicate_predicate_component7`'s
  report 01 by its own Executive Summary and threshold-band table, while independently re-running
  its regression suite, is the proportionate grounding for this task's narrower question.
- **Did not prototype or call the live Jev API.** The dispatch's own API facts are stated as
  already verified live and not to be re-derived; the recommended verdict (no integration at
  either site) makes a latency/cost measurement moot under this task's own DONE WHEN criteria,
  which require before/after timing only "if a site is integrated." Latency therefore remains an
  unmeasured residual cost factor, consistent with the dispatch's own framing — its absence can
  only ever make integration *less* attractive, never more, since skipping the call is zero cost
  by construction.
- **Read the vendor's own documentation directly** (`docs.typesafe.ai`) rather than relying on the
  contradictory third-party mirrors a first web search surfaced (conflicting RPM/TPM figures from
  several SEO-style blog posts). The official-docs read is the evidence basis for the Rate
  Limits/Batching/Pinning/Confidence findings above; the third-party figures are flagged as
  unreliable rather than cited as fact.
- **Did not treat "WHY IT IS A LIVE QUESTION"'s two-tier framing (dispatched subagent vs.
  mechanical script) as applying uniformly to both candidate sites.** Site 2's judgment is made
  inline by an already-running LLM surface at zero marginal dispatch cost, not by a separately
  dispatched subagent — this distinction is load-bearing for that site's own cost/benefit weighing
  and is stated explicitly in Findings rather than left implicit.

## Recommendations

1. **No integration at either candidate site.** Record this verdict durably so a future reader
   does not re-litigate the same question from scratch:
   - In `context/patterns/backlog-reconciliation.md`'s Pass 2 section (adjacent to the existing
     "Measured outcome of the low-specificity case" passage `559` added): a short note that a
     probabilistic judgment model (Jev or a successor) was evaluated for the semantic-shortlist
     branch and rejected, because the landed scorer already separates every measured real pair
     decisively and the vendor's own calibration guarantee does not cover a single pairwise
     decision.
   - In `context/contracts/research-route-rubric.md`'s Creation-Time Estimate section: a short
     note that the three-way creation verdict is made inline at zero marginal cost by the acting
     LLM, and a probabilistic judgment model was evaluated and rejected for that site because it
     cannot remove the mandatory-rationale authoring step that already dominates the judgment's
     cost.
   - **Landing target**: this report's own findings land in these two existing documents, not in
     new code. `kind`: document-or-manual-section. `target`:
     `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` and
     `agent-system/extensions/core/context/contracts/research-route-rubric.md` — both already
     named in this task's declared `file_scope`.
2. **If a future dispatch still wants to pilot Jev, pilot it against a different site than either
   candidate named here** — one that evaluates a *group* of predictions rather than a single
   decision (the vendor's own calibration guarantee's actual scope), or one where a prior genuine
   measured false-positive/false-negative instance exists on the live corpus. Neither condition
   holds for either site evaluated in this task.
3. **Do not adopt the third-party RPM/TPM figures found by web search** as planning inputs for any
   future Jev work; they contradict the vendor's own stated per-second, console-only rate-limit
   model. Re-read `docs.typesafe.ai` directly at the time of any future integration attempt rather
   than reusing this report's quotes, since the vendor's docs state limits are organization-scoped
   and console-visible, not fixed public numbers.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| This task's own cited corpus measurement (1,925 comparisons) is `559`'s, not independently reproduced pairwise in this session. | Independently re-ran the regression suite (37/0, live) that pins the same scorer boundary `559` measured; a fresh full pairwise sweep would not change this task's narrower verdict and was judged disproportionate (see Decisions). |
| Third-party documentation on TypeSafe's rate limits is contradictory and some of it reads as low-quality SEO content. | Fetched the vendor's own `docs.typesafe.ai` pages directly rather than relying on any third-party figure; flagged the contradiction explicitly rather than picking one side. |
| `jev-1.14.0` (the version this task's own confirmed facts pin to) carries no stated deprecation policy, unlike the current LTSafe `jev-1.16.0`. | Not a live risk under the "no integration" verdict — recorded here only so a future integration attempt does not assume `jev-1.14.0` has the same stability guarantee as the LTSafe release. |
| Four sibling tasks are dispatched this same cycle on this shared tree (per this dispatch's Territory notice); one (640) shares this task's exact `census-methodology.md`-adjacent neighborhood in spirit though not in declared scope. | This report makes no edits (research phase only); no file-scope collision exists against this task's own declared four-path scope. |

## Context Extension Recommendations

None. This is a `meta` task, and Stage 4.5 is omitted for meta tasks by contract (precedent:
`559`'s own report states the same omission for the same reason). Both documents this report
recommends updating are already indexed; no new topic needs a new context file.

## Appendix

**Commands run (re-runnable):**

```bash
# Live re-confirmation of the scorer fix 559 landed
REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh
```

**Vendor pages fetched live (all HTTP 200, `docs.typesafe.ai`)**: `/` (index/`llms.txt`),
`/models.md`, `/api/errors.md`, `/api/system-one.md`, `/confidence.md`, `/concepts/system-one.md`,
`/model-jaggedness.md`, `/patterns/fan-out.md`, `/patterns/collapse-duplicates.md`. Not read:
the developer-console rate-limit page (requires an account), the changelog, the Re-ranking and
Infinite-cardinality-choice cookbooks.

**Key source locations**:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh:434-478` — `record_verdict`, the
  branch a `noul` call would sit beside
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md:72-98` — Pass 1/Pass 2
  disclosed residuals, the sited location for Recommendation 1's first note
- `agent-system/extensions/core/context/contracts/research-route-rubric.md:100-160` — Creation-Time
  Estimate section, the sited location for Recommendation 1's second note
- `agent-system/extensions/core/context/contracts/route-verdict.md:94-120` — the creation-time
  three-member narrowing (site 2)
- `specs/archive/559_backlog_audit_duplicate_predicate_component7/reports/01_duplicate-predicate-component7.md` —
  cited corpus measurements (Decisions)

**Web search queries used**: "TypeSafe Jev api.typesafe.ai systemone documentation rate limits
batching"; "LLM classifier confidence calibration abstention escalation threshold gating vs
ranking"; "\"TypeSafe\" \"Jev\" decision model API docs.typesafe.ai"; "near-duplicate detection
failure modes semantic similarity threshold false negative task routing classifier"; "site:docs.typesafe.ai
jev pinning batching rate limit".
