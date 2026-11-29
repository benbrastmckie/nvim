# Implementation Plan: Task #491

- **Task**: 491 - Fix the Pass-2 semantic scorer in audit-task-proposals.sh
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None (task 492 depends on this task; out of scope here)
- **Research Inputs**: specs/491_fix_backlog_audit_semantic_scorer/reports/01_fix-pass2-semantic-scorer.md
- **Artifacts**: plans/01_fix-pass2-semantic-scorer.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: fcccf22f31b65de9bf54b13a797d9c60e8de234e

## Overview

Replace Pass 2's `$inter / min($la, $lb)` overlap coefficient in
`agent-system/extensions/core/scripts/audit-task-proposals.sh` with IDF-weighted Jaccard —
`(Σ idf(t) : t ∈ ta∩tb) / (Σ idf(t) : t ∈ ta∪tb)` — where the document-frequency table is built
once per invocation from the same `full_corpus($live; $archive)` the script already assembles,
using the existing `tokenize` definition unchanged. Jaccard's union denominator removes the
corpus-verbosity dependence (Outcome 1); corpus-derived IDF suppresses this repo's house
vocabulary without naming a single repo noun in code (Outcome 2). The mechanical-pass branches of
`record_verdict` are untouched (Outcome 5); the threshold constant is re-measured and both
rationale surfaces are updated to match the implemented metric (Outcome 3); a new hermetic
fixture pair, proven red against the pre-fix scorer, locks the regression (Outcome 4).

### Research Integration

The research report settled the metric choice by measurement, and three of its findings shape
this plan directly:

1. **Proposal-side normalization is rejected, not deferred.** It is *mathematically identical* to
   the current defective metric whenever the proposal is the smaller side (`min(29,933) = 29 =
   |proposal|`), which is the dominant case. Adopting it would ship the defect renamed. No phase
   below evaluates it further; Outcome 1's "evaluate at least Jaccard and proposal-side
   normalization, and state why the chosen metric is right" is discharged in Phase 3's comment
   block by recording this identity as the reason for rejection.
2. **Plain Jaccard is necessary but not sufficient.** It fixes the measured long-record false
   positive (0.028 vs. threshold 0.4) but still scores two short, topically unrelated proposals
   sharing only this repo's house boilerplate paragraph *above* threshold. The IDF weighting is
   what closes that second, independent dimension — it is not decoration on top of Jaccard.
3. **One residual is accepted and must be disclosed, not solved.** A terse genuine duplicate
   (21 tokens) compared against a very long record (933 tokens) scores 0.012 under IDF-weighted
   Jaccard — a false negative intrinsic to any union-normalized measure under ~40x length
   asymmetry. The current metric "catches" that shape only as a side effect of the asymmetry that
   produces its false positives. Phase 3 discloses this in the False-Negative Posture section.

### Plan-Time Re-Validation of Carried Figures

Per the dispatch's Premise Re-Validation section and report-format.md's Carried-Figure
Discipline, every extracted line was checked against live code at plan time. Results stated
explicitly, including where they only confirm the description unchanged:

| Carried claim | Plan-time result |
|---|---|
| `token_overlap_score` computes `$inter / ([$la,$lb] \| min)` | **CONFIRMED unchanged**, read live at `scripts/audit-task-proposals.sh:290-296` |
| The `SEMANTIC_THRESHOLD` comment block states the lenient posture and "tune ONLY after re-measuring both error costs" | **CONFIRMED unchanged**, read live at `scripts/audit-task-proposals.sh:263-270`; the constant itself is `--argjson threshold 0.4` at line 427, not inside the comment block |
| False-Negative Posture section of `context/patterns/backlog-reconciliation.md` "at :104" | **CONFIRMED present**, section heading at line 104; the metric's own description ("shared-token count over the smaller token set's size") is a *separate* line at :81 that must also change — the dispatch names only the posture section, so this is an addition, not a substitution |
| `audit_verdict` blob "roughly 970 lines / 97 verdict rows" | **NOT re-measured — deliberately.** The dispatch places this out of scope and instructs measuring it only after this fix lands. No claim is carried forward into any phase below |
| Source store is `agent-system/extensions/core/` | **CONFIRMED**; all three target files exist there and `.claude-extensions.json` resolves core's `source_dir` to it |

Four figures were additionally measured fresh at plan time, because the research measured them
against the *live* 759-document corpus while the hermetic suite will exercise them against its
own 1-2 document synthetic corpora — a DF regime the research never measured:

| Measurement | Plan-time value | Why it matters |
|---|---|---|
| `test-audit-task-proposals.sh` at starting commit `fcccf22f3` | **16 passed, 0 failed, exit 0** | The scoped gate this plan's criteria name is GREEN at baseline, so every criterion below is stated absolutely, not baseline-relative |
| Fixture A's must-catch pair (`310-analog` vs `272`) under IDF-weighted Jaccard with the **hermetic N=2** DF table, smoothing `idf(w) = ln((N+1)/(df(w)+1)) + 1` | **0.4447** (clears 0.4, ~11% margin) | The research's 0.428 was measured under the live 759-doc DF table. The must-catch case holds in **both** DF regimes — the single largest risk to this metric swap is measured closed before implementation starts |
| Boilerplate-sharing pair, plain Jaccard | **0.451** (clears 0.4 — false positive) | Independently reproduces the research's second defect (it measured 0.408 on its own constructed pair); same conclusion |
| Same pair, IDF-weighted, corpus of **1** doc vs **7** docs | **0.379** vs **0.232** | A design constraint on Phase 2's fixture: at N=1 every record token has df=1 and IDF carries almost no signal, leaving only a 5% margin. A boilerplate fixture needs several corpus documents carrying the boilerplate for a robust margin |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; ROADMAP.md was not
consulted and is not modified.

## Goals & Non-Goals

**Goals**:
- Pass 2's score no longer depends on corpus-record verbosity (Outcome 1).
- Boilerplate inflation is suppressed by corpus-derived document frequency, with no repo noun
  added to the hardcoded stopword list (Outcome 2).
- `SEMANTIC_THRESHOLD` is re-measured against the implemented metric, and both rationale
  surfaces (the script's comment block and `backlog-reconciliation.md`) state the implemented
  metric, the measured error costs on both sides, and the disclosed residual (Outcome 3).
- A hermetic regression fixture, proven red against the pre-fix scorer, holds the long-record
  false-positive shape below threshold (Outcome 4).
- Every mechanically corroborated verdict (`exact`/`subset`/`superset`/`overlap`) fires exactly
  as before (Outcome 5).

**Non-Goals**:
- The consumer-side confirm contract in `commands/task.md`, `commands/review.md`,
  `commands/errors.md` — task 492's territory, which carries its own precondition to re-measure
  against this corrected scorer.
- The size of the `audit_verdict` blob persisted into `specs/state.json` — measured only after
  this fix lands, per the dispatch.
- Closing the extreme-length-asymmetry false negative. Disclosed in Phase 3, not solved; the
  research measured that every candidate closing it reopens Outcome 1's defect from the other
  side (`weighted_proposal_coverage` scored the false-positive case at 0.76).
- Structural-scaffolding stripping (fenced blocks, section banners, path fragments). Evaluated by
  the research and found unnecessary once IDF weighting is in place; recorded as a considered-and-
  declined option in Phase 3's comment block rather than implemented.
- Promoting DF/IDF weighting to its own `context/patterns/` entry. The research raised it as a
  judgment call; declined here to keep this task's surface at the dispatch's five outcomes. The
  technique is documented where it is used, in `backlog-reconciliation.md`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The must-catch true positive (`310-analog`/`272`) falls below threshold under the implementation's actual smoothing constant | H | L | Measured at plan time under both DF regimes — 0.4447 (hermetic N=2) and 0.428 (research, live 759-doc) — both clear 0.4. Phase 1 re-measures against its own implementation and records the number; if margin is materially narrower, lower the threshold (there is 5-40x room on the false-positive side) and record the measurement, never silently accept a narrower margin |
| Two DF regimes diverge: the hermetic suite's tiny-N table behaves differently from the live corpus's | M | M | Phase 1 measures explicitly in BOTH regimes and records both. The smoothing form `ln((N+1)/(df+1)) + 1` was chosen specifically to stay positive and finite at N=0/1 |
| A boilerplate fixture built on a 1-document corpus gives only a 5% margin (measured 0.379 vs 0.4) and would be fragile | M | M | Phase 2 builds the boilerplate case with several corpus documents carrying the boilerplate (measured 0.232 at N=7), and asserts the score, not merely the verdict |
| The DF pre-pass costs an O(corpus-size) pass that did not exist before | L | M | Use the `reduce (docs[] \| tokenize \| .[]) as $w ({}; .[$w] += 1)` counting form. The research measured the naive per-word `index()` alternative as not completing in 120s at 759 documents — that form is prohibited, not merely discouraged |
| Threading the DF table changes internal `jq` def signatures and could disturb a mechanical branch | H | L | Phase 1's own verification diffs the `record_verdict` mechanical chain and asserts no line of `mech_class`/`covered`/`all_covered`/`any_overlap`/`shared_paths` changed; Fixture A's `mechanical_class == "overlap"` and shared-path-count-of-1 assertions already guard this and must stay green |
| Editing `backlog-reconciliation.md` drifts `index-entries.json`'s `line_count: 199` for that entry | L | H | Declared and regenerated in the same phase (Phase 3) via `generate-context-line-counts.sh --write`. The drift check is non-blocking (a warning with a 10%-or-10-line tolerance in `validate-context-index.sh`, which is not wired into `verify-deploy.sh` or `run-all.sh`) — the declaration is owed regardless |
| A red test committed between the fixture landing and the fix landing would block sibling tasks' Gate 8 | H | L | Phase ordering avoids it: the fix lands first (Phase 1), the fixture second (Phase 2), and the required red-against-current-scorer proof is obtained from the pre-Phase-1 blob via `git show`. See the Decisions note below |

### Decision: fix-before-fixture ordering, with the red proof taken from git history

The dispatch requires the new fixture to "fail against the current scorer". That is a property of
the fixture, provable in either order. Landing the fixture first would leave the shell suite red
at that commit, which Gate 8 runs for every concurrent task in this repo — a real cost to
siblings. So Phase 1 lands the metric fix and Phase 2 lands the fixture, and Phase 2 discharges
the red requirement by materializing the pre-Phase-1 scorer out of git
(`git show <pre-P1-sha>:agent-system/extensions/core/scripts/audit-task-proposals.sh`) into the
scratchpad and running the fixture's own inputs through it, asserting it emits
`duplicate-of-open` with `semantic_score >= 0.4`. That is stronger evidence than a transiently
red suite, because it names the exact pre-fix score. The demonstration is a one-time
implementation-phase step with recorded output; it is never wired into the hermetic suite, which
must not depend on git history.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a linear chain: Phase 2 needs
Phase 1's metric in place to go green, Phase 3 records measured numbers that only exist once
Phases 1 and 2 have run, and Phase 4 deploys the finished source-store state.

---

### Phase 1: Replace the metric with IDF-weighted Jaccard [COMPLETED]

**Goal**: Pass 2's score depends on neither corpus-record verbosity nor house boilerplate, with
the mechanical pass provably untouched and the threshold re-measured under both DF regimes.

**Tasks**:
- [x] Record the pre-edit HEAD sha (`git rev-parse HEAD`) in the phase notes — Phase 2's red
      proof reads the scorer blob from it. *(completed: 9c26c7c981ef0b6313ca0d842c4940f96cae4300, see .phase-notes/phase-1.md)*
- [x] Add a `document_frequency($corpus)` def to `JQ_PROGRAM_BODY` that builds the DF table with
      `reduce ($corpus[] | ((.title // "") + " " + (.description // "")) | tokenize | .[]) as $w
      ({}; .[$w] += 1)`. Never a per-word `index()` scan over the corpus — the research measured
      that form as not completing in 120s at 759 documents. *(completed)*
- [x] Add an `idf($w; $df; $N)` def using `ln((N+1)/(df+1)) + 1` (positive and finite at
      `df == 0` and at `N == 0`/`N == 1`, which the hermetic fixtures' small synthetic corpora
      exercise). *(completed)*
- [x] Replace `token_overlap_score($ta; $tb)` (lines 290-296) with a weighted form taking the DF
      table and corpus size: numerator `Σ idf(t)` over the intersection, denominator `Σ idf(t)`
      over the union. Keep the existing `($la == 0 or $lb == 0) then 0` guard, and guard a
      zero-weight union the same way. *(completed)*
- [x] Thread the DF table and `$N` from the top-level `full_corpus($live_doc; $archive_doc)`
      binding through `proposal_result` into `record_verdict` as added parameters. Compute the DF
      table ONCE at top level, before the `$proposals[] as $p` loop — never once per proposal.
      *(completed)*
- [x] Leave `tokenize` and `stopwords` byte-for-byte unchanged. Outcome 2 is discharged by
      corpus-derived weighting, and the dispatch explicitly prohibits hand-extending the stopword
      list with repo nouns. *(completed: confirmed via targeted git diff grep)*
- [x] Leave every `mech_class`/`covered`/`all_covered`/`any_overlap`/`shared_paths` definition and
      every mechanical branch of `record_verdict` unchanged (Outcome 5). *(completed: confirmed via targeted git diff grep)*
- [x] Measure the implementation's own scores and record them in the phase notes, in BOTH DF
      regimes: (a) the hermetic Fixture A corpus (N=2) for `310-analog`/`272`,
      `309-analog`/`302`, `311-analog`/`302`; (b) the live corpus (759 documents at research time)
      for the `active_goal`-shaped proposal vs. record 390. Plan-time expectations to compare
      against: 0.4447 and 0.428 respectively for the must-catch pair. *(completed: measured 0.4447 hermetic, 0.4410 live-DF; see .phase-notes/phase-1.md)*
- [x] Decide the threshold: keep `--argjson threshold 0.4` (line 427) if the measured
      true-positive margin is comparable to plan-time measurement; lower it only if the
      implementation's own measurement shows a narrower margin, and record the measured numbers
      either way. Do not raise it to quiet output. *(completed: kept 0.4, margins comparable to plan-time estimate)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/audit-task-proposals.sh` selects `test-audit-task-proposals.sh`, which is the suite that asserts every Fixture A true-positive/true-negative and the mechanical-isolation properties this edit could break; the edit is confined to one file's internal `jq` defs with no change to the script's CLI contract or output schema.

**Scope Hypothesis**: the edit touches only `token_overlap_score`, the new DF/IDF defs, the
`record_verdict`/`proposal_result` parameter lists, and the top-level invocation plumbing — no
mechanical-branch line and no `tokenize`/`stopwords` line. Confirm by reading
`git diff -- agent-system/extensions/core/scripts/audit-task-proposals.sh` and verifying no hunk
touches `mech_class`, `covered`, `all_covered`, `any_overlap`, `shared_paths`, `tokenize`, or
`stopwords`; if any does, the hypothesis is wrong and the diff must be narrowed before the phase
closes.

**Files to modify**:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh` - new `document_frequency`/`idf`
  defs; `token_overlap_score` replaced with IDF-weighted Jaccard; DF table threaded through
  `proposal_result`/`record_verdict`; threshold constant at line 427 kept or re-measured

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/audit-task-proposals.sh` is green (baseline for the selected suite measured at starting commit `fcccf22f3`: 16 passed, 0 failed — so this criterion is absolute, not baseline-relative).
- Fixture A's three required assertions specifically pass: `309-analog` → `subset-of-open` naming 302; `310-analog` → `duplicate-of-open` naming 272 with `mechanical_class == "overlap"` and exactly 1 shared path; `311-analog` → `genuinely-new` present.
- The diff contains no hunk touching a mechanical-branch or tokenizer definition (Scope Hypothesis check above).
- Measured scores for both DF regimes are recorded in the phase notes, with the chosen threshold and the reason it was kept or changed.

---

### Phase 2: Add the regression fixture and prove it red against the pre-fix scorer [COMPLETED]

**Goal**: The measured false-positive shape is locked below threshold by a hermetic fixture, with
recorded evidence that the same fixture fails against the pre-Phase-1 scorer.

**Tasks**:
- [x] Add **Fixture F — long verbose record, structural vocabulary only** to
      `test-audit-task-proposals.sh`, modeled on the measured pair: one synthetic corpus record
      with several hundred unique tokens, written as a plain JSON heredoc in the same style as
      Fixtures A-D (no live-state dependency, written into the existing `mktemp -d` workdir),
      carrying this repo's structural vocabulary (`agent-system`, `extensions`, `core`,
      `scripts`, `specs`, `state`, `json`, `source`, `store`, `deploy`, and similar) and a
      subject wholly unrelated to the proposal; plus a short proposal declaring a **disjoint**
      `file_scope`. *(completed: record 601, 290 filler tokens, single-document corpus)*
- [x] Assert on Fixture F: the verdict for that record is NOT `duplicate-of-open` and NOT
      `covered-by-closed`; `mechanical_class` is `"none"`; `semantic_score` is below the
      threshold Phase 1 settled. Assert the score numerically, not only the verdict, so a future
      threshold change cannot silently hollow the fixture out. The record declares a
      `file_scope`, so `scope-blind` must not be the escape hatch either. *(completed: measured 0.0377 via a threshold-forced-to-0 probe of the real record_verdict def, since the CLI's own "else empty" branch correctly emits nothing for this pair)*
- [x] Add **Fixture G — boilerplate-only sharing at comparable length**, the second dimension
      plain Jaccard does not fix: a corpus of several synthetic records that EACH carry the house
      boilerplate paragraph plus distinct subject matter, and a short proposal sharing only that
      boilerplate with one of them. Plan-time measurement: 0.232 at 7 corpus documents versus
      0.379 at 1 — build it with several boilerplate-bearing documents, never one, and assert the
      score below threshold. *(completed: 7-document corpus, real house boilerplate paragraph, measured 0.2394, matching the plan-time 0.232 prediction)*
- [x] Obtain the red proof: `git show <pre-Phase-1-sha>:agent-system/extensions/core/scripts/audit-task-proposals.sh`
      into the scratchpad, run Fixture F's and Fixture G's own proposal/state/archive inputs
      through it, and record the pre-fix verdict and `semantic_score` for each. Fixture F must
      show `duplicate-of-open` with `semantic_score >= 0.4` against the pre-fix scorer. Do not
      wire this proof into the hermetic suite — it stays a one-time recorded step. *(completed as a one-time scratchpad step, recorded in .phase-notes/phase-2.md: F=0.5455, G=0.6290, both duplicate-of-open >=0.4. An earlier draft wired this into the permanent suite via git show at run time; caught and removed per this exact constraint before closing the phase)*
- [x] Confirm the suite's existing "specs/** untouched" assertion still passes (both new fixtures
      write only into the `mktemp -d` workdir). *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` selects `test-audit-task-proposals.sh` — the very suite being extended — and the edit adds self-contained fixtures to one file with no other caller.

**Scope Hypothesis**: the two new fixtures are additive — no existing Fixture A-E block, helper
(`run_audit`, `fxa_verdict`), or assertion is modified. Confirm with
`git diff -- agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`: every hunk
should be an insertion. If an existing assertion had to change, that is a signal Phase 1 altered
behavior the suite already pinned, and it must be investigated rather than edited away.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` - new Fixture F (long
  verbose record, structural vocabulary only) and Fixture G (boilerplate-only sharing at
  comparable length), each asserting verdict, `mechanical_class`, and a numeric `semantic_score`
  below threshold

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` is green, with the new-fixture assertions present in the PASS output and the total passing count higher than the baseline 16 measured at starting commit `fcccf22f3`.
- The recorded red proof shows Fixture F reaching `duplicate-of-open` with `semantic_score >= 0.4` against the pre-Phase-1 scorer blob, and `genuinely-new` (or a non-duplicate verdict) with a sub-threshold score against the current one.
- The suite's `specs/** untouched` assertion still passes.

---

### Phase 3: Update both rationale surfaces to match the implemented metric [COMPLETED]

**Goal**: Every place that describes the metric names IDF-weighted Jaccard and the measured error
costs, the rejected alternatives are recorded with their reasons, and the disclosed residual is
stated where a future reader encountering it will look.

**Tasks**:
- [x] Rewrite the `SEMANTIC_THRESHOLD` comment block (`scripts/audit-task-proposals.sh:263-270`)
      to: name IDF-weighted Jaccard over `title + description` with corpus-derived document
      frequency; give the measured scores on both sides from Phase 1 and Phase 2 (true-positive
      and false-positive); state that the ASYMMETRY, not the constant, was the defect corrected;
      record that proposal-side normalization was rejected as mathematically identical to the old
      metric when the proposal is the smaller side, and that plain Jaccard was rejected as
      insufficient against boilerplate-only sharing at comparable length; and retain the standing
      instruction to re-measure both error costs before any future retune. *(completed, comment-only edit confirmed via git diff grep)*
- [x] Update `context/patterns/backlog-reconciliation.md:81` — the Pass 2 bullet currently reads
      "shared-token count over the smaller token set's size", which becomes false the moment
      Phase 1 lands. This line is in addition to the posture section the dispatch names. *(completed)*
- [x] Update the **False-Negative Posture** section (`backlog-reconciliation.md:104`) to (a) name
      the corrected metric, (b) retain the recall-biased framing unchanged — a false positive
      still costs one line's dismissal, a false negative is still the expensive error, and (c)
      explicitly disclose the extreme-length-asymmetry residual: a terse genuine duplicate
      against a very long record can score below threshold (measured 0.012 on a 21-token
      restatement of a 933-token record), that this is intrinsic to any union-normalized measure
      under large length asymmetry, and that the old metric caught that shape only as a side
      effect of the asymmetry producing its false positives. *(completed)*
- [x] Check the entry for `patterns/backlog-reconciliation.md` in
      `agent-system/extensions/core/index-entries.json` (currently `line_count: 199`, summary
      naming "semantic token-overlap"): run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` to
      recompute `line_count`, and update the summary only if the edits made it inaccurate. *(completed: line_count 199->217 via `REPO_ROOT=$(pwd) bash ... --write`; summary left unchanged, still accurate; --check now clean 613/613)*
- [x] Confirm no other surface carries a normalization claim. Plan-time grep over the source
      store found exactly two:  `scripts/audit-task-proposals.sh:267` and
      `context/patterns/backlog-reconciliation.md:81`.
      `docs/reference/standards/multi-task-creation-standard.md:359` says only "a recall-biased
      token-overlap shortlist", which stays accurate and needs no edit — re-run the grep to
      confirm nothing new appeared. *(completed: fresh grep confirms no hit describing the live metric)*
- [x] Add no new `context/patterns/` file. The DF/IDF technique is documented where it is used
      (see Non-Goals). *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/audit-task-proposals.sh agent-system/extensions/core/context/patterns/backlog-reconciliation.md agent-system/extensions/core/index-entries.json` selects `test-audit-task-proposals.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, and `test-roadmap-command-registration.sh`, which together cover the index-entry schema and reachability surface this phase's only non-prose edit touches.

**Scope Hypothesis**: the `audit-task-proposals.sh` edit in this phase is confined to the comment
block above `read -r -d '' JQ_PROGRAM_BODY` and changes no executable line. Confirm with
`git diff` that every hunk in that file lies inside a `#`-prefixed region; an executable-line hunk
here means Phase 1 work leaked into Phase 3 and belongs in Phase 1's own commit instead.

**Files to modify**:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh` - `SEMANTIC_THRESHOLD` comment
  block rewritten (comment-only, lines 263-270)
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` - Pass 2 metric
  description (:81) and False-Negative Posture section (:104) updated, residual disclosed
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for this task's
  edited context entry (coupled generated surface: the doc edit moves the
  quantity this entry derives; drift is a non-blocking warning with a 10%-or-10-line tolerance in
  the `validate-context-index.sh` checker, which is not gate-wired, so the declaration is owed but
  the regeneration is cheap and done here rather than deferred)

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/audit-task-proposals.sh agent-system/extensions/core/context/patterns/backlog-reconciliation.md agent-system/extensions/core/index-entries.json` is green across the seven selected suites.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no mismatch for the `patterns/backlog-reconciliation.md` entry.
- Diff read-through confirms every `audit-task-proposals.sh` hunk in this phase lies inside a comment region.
- A fresh grep for `smaller side|smaller token set` over `agent-system/extensions/core/` returns no hit describing the live metric.
- The comment block and the posture section both name IDF-weighted Jaccard, carry the measured scores from Phases 1-2, and state the disclosed residual.

---

### Phase 4: Deploy the source store and close [COMPLETED]

**Goal**: The deployed `.claude/` tree matches the corrected source store, and the complete gate
set is accounted for.

**Tasks**:
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's
      `timeout` parameter raised to 600000 (not its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1. The dispatch's deploy-freshness context
      already reports core as STALE before this task's edits, so this redeploy also clears
      pre-existing divergence. *(completed: deploy landed; RESULT=landed_verify_red due to one pre-existing, unrelated lint failure — see .phase-notes/phase-4.md)*
- [x] Confirm the deployed copies of all four changed source-store files match their sources, and
      that nothing was hand-patched under `.claude/**` at any point in this task. *(completed: diff confirmed IDENTICAL for all three deployable files)*
- [x] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/audit-task-proposals.sh agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh agent-system/extensions/core/context/patterns/backlog-reconciliation.md agent-system/extensions/core/index-entries.json`. *(completed: 7/7 selected suites passed against the fresh deployed tree; default-mode test-audit-task-proposals.sh directly confirmed 24 passed, 0 failed)*
- [x] Record in the phase notes that the complete gate set is deferred to the orchestration
      close's once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`),
      not independently run here. *(completed)*
- [x] Record a one-line follow-up note (not a task) that the post-fix `audit_verdict` blob size
      is now measurable, per the dispatch's out-of-scope item 2, and that task 492's precondition
      to re-measure against the corrected scorer is now satisfiable. *(completed, see .phase-notes/phase-4.md)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: this task changed exactly four source-store files — the scorer, its test
suite, `backlog-reconciliation.md`, and `index-entries.json`. Confirm by
`git diff --name-only <starting-commit>..HEAD -- agent-system/` before running the scoped check,
and pass whatever that command actually lists to `verify-touched.sh` rather than the hardcoded
four; if the set differs, the scoped check must widen to match it and the discrepancy belongs in
the phase notes.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel declares that claim so a concurrently admitted task that would also
  regenerate the deployed tree is serialized against this one
- The deployed `.claude/**` mirror is written by the deploy script, never hand-authored

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes within the bounded wait and reports no error; core is no longer reported stale.
- The scoped touched-path check above is green for all four touched source-store paths (baseline for the selected suites measured at starting commit `fcccf22f3`: `test-audit-task-proposals.sh` 16 passed, 0 failed).
- No file under `.claude/**` was edited by hand in this task.
- The phase notes state explicitly that the complete gate set is deferred to the orchestration close rather than independently run in this dispatch.

## Testing & Validation

- [ ] Fixture A's `310-analog` → `duplicate-of-open` naming 272, with `mechanical_class == "overlap"` and exactly one shared path, still passes (the must-catch true positive Pass 2 exists for).
- [ ] Fixture A's `309-analog` → `subset-of-open` and `311-analog` → `genuinely-new` still pass.
- [ ] Fixtures B-E (archive-side `covered-by-closed`, live-completed union, `scope-blind`, no-suppression, durable-anchor, D4 call shape, `specs/**` untouched) all still pass.
- [ ] New Fixture F holds the long-verbose-record false-positive shape below threshold with `mechanical_class == "none"`, asserted numerically.
- [ ] New Fixture G holds the boilerplate-only-sharing shape below threshold, built on a multi-document corpus.
- [ ] The red proof against the pre-Phase-1 scorer blob is recorded for Fixture F.
- [ ] Measured scores under both DF regimes (hermetic tiny-N and live corpus) are recorded in the comment block.
- [ ] `generate-context-line-counts.sh --check` is clean for the edited context file.
- [ ] Deployed tree matches the source store; nothing hand-patched under `.claude/**`.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/audit-task-proposals.sh` - IDF-weighted Jaccard scorer, DF pre-pass, rewritten threshold comment block
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` - Fixtures F and G
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` - corrected Pass 2 metric description, updated False-Negative Posture with the disclosed residual
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count`
- Regenerated `.claude/**` deploy mirror (Phase 4)
- `specs/491_fix_backlog_audit_semantic_scorer/summaries/01_fix-pass2-semantic-scorer-summary.md` (written at implementation close)

## Rollback/Contingency

Each phase commits independently (Phase 1 the scorer, Phase 2 the fixtures, Phase 3 the
documentation plus regenerated index entry, Phase 4 the deploy), so reverting is a per-phase
`git revert` of that phase's commit followed by a redeploy. The metric change is confined to the
`jq` program body of a single script with no schema or CLI change, so a revert of Phase 1 alone
restores the previous scorer without touching any consumer surface — though it would leave
Fixtures F and G red, so a Phase 1 revert must be paired with a Phase 2 revert.

If Phase 1's own measurement contradicts the plan-time figures and no threshold in a sane range
separates the measured true positives from the measured false positives, stop and report rather
than tuning the constant to force a pass: that outcome would mean the metric family itself is
wrong for this corpus, which is a finding the dispatch's own constraint ("tune ONLY after
re-measuring both error costs") requires surfacing rather than absorbing.
