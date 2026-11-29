# Bar Calibration: Measured Constants for the Corroboration Bar

This record is the durable measurement Phase 2 (`## The Corroboration Bar` in
`context/patterns/backlog-reconciliation.md`) and Phase 3 (`scripts/backlog-prompt-filter.sh`)
cite. It supersedes guessed thresholds with numbers read off the live corpus at this task's
starting commit (`4c94f476e`), re-measured during this implement phase.

## Probe Re-Runs (confirming the plan's Research Integration carried figures)

All three probes were re-run via
`REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/audit-task-proposals.sh`.

- **Probe 1** (no `file_scope`, "fix `--depends-on-add` not_started gap"): **45 verdicts, all
  `scope-blind`**, max `semantic_score` 0.0148. Matches the plan's carried figure exactly.
- **Probe 2** (same proposal, `file_scope` = `["agent-system/extensions/core/scripts/update-task-status.sh", "agent-system/extensions/core/scripts/tests/test-update-task-status.sh"]`):
  **73 verdicts — 45 `scope-blind`, 26 `covered-by-closed`, 1 `overlaps-open`, 1
  `subset-of-open`**. Matches the plan's carried figure exactly. Mechanical class breakdown of
  the 28 non-`scope-blind` verdicts: 9 `subset`, 19 `overlap`. Task 500
  (`edge_backfill_unreachable_for_not_started`) is confirmed caught as `covered-by-closed` /
  `mechanical_class: subset`, `semantic_score: 0.0148` — the one true positive in this probe.
- **Probe 3** ("add piper voice selection flag to recap skill", `file_scope` =
  `["agent-system/extensions/core/skills/skill-recap/SKILL.md", "agent-system/extensions/core/commands/recap.md"]`):
  **52 verdicts — 45 `scope-blind`, 7 `covered-by-closed`, all `mechanical_class: subset`.**
  This is 6 verdicts fewer than the plan's carried figure of 58 — the plan's Research Integration
  did not record the exact two paths used, so this probe's `file_scope` is a reconstruction
  (the SKILL.md path plus the command file both named in the report's finding), not a byte-exact
  replay. The qualitative finding is unchanged and, if anything, cleaner: task 644
  (`orchestration_recap_spoken_on_demand`) is the one true positive, with BOTH proposal paths as
  exact-path hits (`ratio=0.133` against its 15-path scope); all 6 other hits (435, 328, 434, 48,
  50, 135) share ONLY a directory-level prefix (`agent-system/extensions/core/skills/`,
  `agent-system/extensions/core/commands/`, or the very broad `agent-system/extensions/`) — zero
  specific shared paths. This is a closer, cleaner replay of the report's "bare directory-prefix"
  finding than a byte-exact one would necessarily have been.

## Finding: the specificity test alone cleanly separates Probe 3; Probe 2 needs the dilution test too

**Probe 3** validates the specificity test (exclude a directory-level entry from counting as a
"specific" shared path) in isolation: the true positive (644) is the ONLY hit with a specific
shared path; every false positive is directory-level-only. No dilution ratio was needed to
separate them here.

**Probe 2** is harder: both proposal files (`update-task-status.sh`,
`test-update-task-status.sh`) are themselves real, non-directory, non-catch-all paths (see
corpus-wide frequency measurement below — `update-task-status.sh` appears in only 2.4% of
scope-declaring records, far below any reasonable catch-all cutoff), so EVERY record that
happens to touch either file produces a "specific" shared-path hit under the specificity test
alone, regardless of whether that record's own purpose has anything to do with the proposal.
Of the 28 non-`scope-blind` verdicts, 10 are directory-level-only (correctly excluded by
specificity alone: 448, 328, 261, 238, 20, 48, 50, 135, 85, 12) and 18 retain at least one
specific shared path (598, 740, 438, 673, 568, 500[TP], 555, 430, 435, 446, 344, 377, 392, 293,
91, 144, 83, 35) — 17 of those 18 are, by title, unrelated to the proposal's actual subject
(a `--depends-on-add` admission gap), confirming the report's "25 of the other 27" finding to
within categorization tolerance.

**Measured per-match dilution ratio** (`shared_count / matched_record_scope_size`) for the 18
specific-hit verdicts in Probe 2:

| project | mechanical_class | scope_size | shared | ratio | title relation |
|---|---|---|---|---|---|
| 500 | subset | 10 | 2 | 0.200 | **TRUE POSITIVE** |
| 740 | subset | 5 | 2 | 0.400 | unrelated (file_scope widening) |
| 598 | overlap | 4 | 1 | 0.250 | unrelated (containment remedy) |
| 568 | overlap | 5 | 1 | 0.200 | unrelated (orchestrate postflight) |
| 430 | subset | 12 | 2 | 0.167 | unrelated (implement-path feed) |
| 144 | subset | 9 | 2 | 0.222 | unrelated (coarse scope narrowing) |
| 344 | subset | 6 | 2 | 0.333 | unrelated (batching doctrine) |
| 91 | overlap | 3 | 1 | 0.333 | unrelated (plan status line) |
| 35 | subset | 4 | 2 | 0.500 | unrelated (preflight phase advance) |
| 293 | subset | 40 | 2 | 0.050 | unrelated (hold status marker) |
| 438 | subset | 22 | 2 | 0.091 | unrelated (dependency edge semantic check) |
| 673 | subset | 24 | 2 | 0.083 | unrelated (attribution squash landing) |
| 555 | overlap | 16 | 1 | 0.062 | unrelated (external source-store test sweep) |
| 446 | overlap | 15 | 1 | 0.067 | unrelated (plan-to-scope reconciliation) |
| 83 | overlap | 12 | 1 | 0.083 | unrelated (postflight deploy gate) |
| 392 | overlap | 32 | 1 | 0.031 | unrelated (bounded-wait idiom) |
| 377 | overlap | 89 | 1 | 0.011 | unrelated (shellcheck gate) |
| 435 | overlap | 285 | 1 (+2 weak) | 0.011 (specific-only: 0.0035) | unrelated (dead command prose) |

**Residual, disclosed rather than solved**: no single ratio threshold perfectly separates the one
true positive (500, ratio 0.200) from every false positive — six false positives (740, 598, 568,
430, 144, 344, 91, 35; ratio 0.167-0.500) have a ratio AT OR ABOVE the true positive's own ratio,
because their matched records happen to declare a small absolute scope, which mechanically
inflates the ratio for any single shared file regardless of semantic relevance. This is an
irreducible limit of file-scope-size-based reasoning alone (no content understanding), not a
defect this task's calibration can remove without reworking Pass 1's overlap predicate — a
Non-Goal. **`DILUTION_MIN_RATIO = 0.13`** is chosen as the threshold that cleanly excludes the
worst (large-scope, heavily-diluted) false positives — 438, 673, 555, 446, 83, 392, 377, 435, and
293 (9 of 18, scope_size 12-285) — while preserving the true positive (500, ratio 0.200) and
accepting the residual (740, 598, 568, 430, 144, 344, 91, 35 — 8 of 18, all against small
absolute scopes of 3-6 files) as a disclosed, known-imprecise case. This is the same posture the
matcher's own header already takes for Pass 2 ("THE SCRIPT NEVER DECIDES DUPLICATION" — a human
renders the final ruling); a corroborated-but-wrong prompt costs one line's dismissal, same as an
uncorroborated one, which is the pre-existing False-Negative Posture's own cost model.

**Cross-probe correction, caught by implementation-time testing**: an initial pass at this
constant picked `0.15` from Probe 2's table alone, without checking it against Probe 3's own
true positive. Probe 3's true positive (644) has `shared_count=2`, `matched_record_scope_size=15`,
ratio **0.133** — BELOW `0.15`, which would have wrongly demoted the one true positive in Probe 3
to weakly-corroborated (verified by running `scripts/backlog-prompt-filter.sh` against Probe 3's
real verdict document during Phase 3 and observing `counts.corroborated: 0`). `0.13` is the
corrected value: it clears 644's ratio with a small margin, and — checked against every ratio in
Probe 2's table above — admits no additional false positive between 0.13 and 0.15 (none of
Probe 2's measured ratios fall in that gap), so the Probe 2 split is unaffected by the
correction. This is recorded here as a concrete instance of why Phase 3's fixture suite must
assert the exact predicted split from a REAL probe run, not merely trust a hand-picked constant.

**Design refinement, recorded explicitly**: the plan's Phase 2 task list words `exact`/`subset`/
`superset` as unconditionally "a containment relation" (always Corroborated, no dilution test).
This measurement shows that wording does not hold against the live corpus — 8 of the 9 `subset`
verdicts in Probe 2 are false positives whose matched record's scope is large and generic. Phase
2 therefore applies the SAME specificity-and-dilution test uniformly across all four non-trivial
mechanical classes (`exact`/`subset`/`superset`/`overlap`), not `overlap` alone. This is a
measured correction, not a silent one: `exact` matches are unaffected in practice (shared_count
equals both sides' full scope by definition, so ratio is always 1.0 against a same-size
denominator), and the true positive (500, `subset`) still clears the uniform test.

## Catch-All Basename / Directory-Prefix Measurement

Swept `specs/state.json` + `specs/archive/state.json` (all `active_projects` /
`completed_projects` / `archived_projects` / `abandoned_projects` arrays): **714 of 759 total
records declare a non-empty `file_scope`.**

**Exact-path frequency** (not bare basename — see below for why) among those 714:

| path | records | % |
|---|---|---|
| `__WHOLE_TREE__` | 191 | 26.8% (inert by construction — see note) |
| `agent-system/extensions/core/index-entries.json` | 110 | 15.4% |
| `agent-system/extensions/core/manifest.json` | 98 | 13.7% |
| `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` | 72 | 10.1% |
| `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` | 69 | 9.7% |
| `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` | 68 | 9.5% |

For comparison, `agent-system/extensions/core/scripts/update-task-status.sh` (Probe 2's shared
file) appears in only **17 records (2.4%)** — far below any reasonable catch-all cutoff, which is
why it correctly stayed classified as a "specific" path above rather than demoting the true
positive.

**Why exact-path frequency, not basename frequency, is the measured signal**: the real overlap
predicate (`scopes_overlap_first` in `scripts/lib/file-scope-overlap.sh`) matches on exact
normalized paths (or directory-prefix containment), never on a bare basename. A basename-level
frequency count is measurably the WRONG signal for a file like `SKILL.md` — 152 records (21.3%)
declare SOME path ending in `SKILL.md`, but these are 152 DIFFERENT skills at 152 different
paths; two records sharing only the `SKILL.md` basename at DIFFERENT directories never actually
overlap under the real predicate, so basename-level catch-all classification would wrongly
demote a genuine single-skill exact-path match (e.g., two records both specifically about
`skill-fix-it/SKILL.md`). Exact-path frequency avoids this: `index-entries.json` and
`manifest.json` are measured as catch-all because each extension has only ONE such file, so
basename and exact-path frequency coincide for them, while `SKILL.md` is correctly excluded.

**`__WHOLE_TREE__` note**: this is the reserved whole-tree-claim sentinel
(`file-footprint-overlap.md`), already structurally inert against the plain `scopes_overlap_first`
predicate this script uses — a slashless token never satisfies `startswith(x + "/")` against a
real path, and it is not itself a real path a caller's own proposal would declare. It is excluded
from the catch-all set as a no-op (it was never going to register a hit in the first place), not
because the frequency measurement required it.

**Measured constant: `CATCHALL_PATH_FREQ_THRESHOLD = 0.10`** (10% of scope-declaring records).
Selected at the natural break in the frequency table: the top three real paths (15.4%, 13.7%,
10.1%) are clearly bookkeeping/hub artifacts (two auto-regenerated metadata files, one
near-universal orchestration hub skill); the next tier (9.5-9.7%) are substantive orchestration
scripts whose shared-path signal should NOT be discounted, since two orchestration-focused
proposals genuinely sharing them is meaningful. This is computed FRESH per filter invocation from
the live corpus (mirroring the matcher's own per-invocation IDF document-frequency table), not
frozen into a static list, so it tracks the corpus as it evolves.

A directory-level entry (trailing `/`) is unconditionally weak regardless of frequency — this was
already the specificity rule's primary target (Probe 3) and needs no threshold.

## PROMPT_SEMANTIC_THRESHOLD

Grounds: task 491's own measured true-positive fixture margins are 0.4410 and 0.4447 (from
`specs/491_fix_backlog_audit_semantic_scorer/summaries/01_fix-pass2-semantic-scorer-summary.md`),
just above the matcher's own `SEMANTIC_THRESHOLD` of 0.4 — those are synthetic boundary fixtures
proving the scorer clears 0.4 for a genuine near-duplicate pair, not a measurement of how high a
REAL, naturally-worded duplicate backlog proposal would score. No corpus record in any of the
three live probes crossed 0.4 on semantics alone (max observed: 0.0148), so this task has no live
example to pin the crossover point empirically.

**Measured constant: `PROMPT_SEMANTIC_THRESHOLD = 0.6`.** Chosen as a materially higher bar than
0.4 (consistent with Decision 3's "higher semantic bar than the matcher's own recall-biased
threshold"), on the reasoning that a genuinely near-identical real-world proposal description
(unlike a synthetic boundary fixture) is expected to score well above the fixture margin when
the two records substantively overlap in subject matter. This constant is the least
corpus-grounded of the three measured here — recorded honestly as an estimate, not a corpus
measurement — and is made overridable by environment variable (Phase 3) specifically so it can
be re-tuned without a code change once a live near-duplicate example is observed.

## Summary: the Three Measured Constants

| Constant | Value | Applies to |
|---|---|---|
| `DILUTION_MIN_RATIO` | `0.13` | `shared_count / matched_record_scope_size`, uniformly across `exact`/`subset`/`superset`/`overlap` |
| `CATCHALL_PATH_FREQ_THRESHOLD` | `0.10` | exact-path corpus-wide frequency (computed fresh per invocation), used by the specificity test alongside the unconditional directory-level-entry rule |
| `PROMPT_SEMANTIC_THRESHOLD` | `0.6` | the bar a Pass-2-only (`mechanical_class` `none`/`scope-blind`) verdict's `semantic_score` must clear to prompt rather than count |

## Predicted Prompt/No-Prompt Split (for Phase 7's re-verification)

Applying the three constants above to Probe 2 and Probe 3's raw verdict documents:

- **Probe 2**: prompts = {500 (TP), 740, 598, 568, 430, 144, 344, 91, 35} — 9 of 28 non-`scope-blind`
  verdicts (down from 28 that would have prompted under the pre-existing label-only filter);
  weakly-corroborated count = 19; uncorroborated count = 45 (`scope-blind`, none crossing
  `PROMPT_SEMANTIC_THRESHOLD`).
- **Probe 3**: prompts = {644 (TP)} — 1 of 7 non-`scope-blind` verdicts; weakly-corroborated count
  = 6; uncorroborated count = 45.
- **Probe 1**: prompts = {} (no file_scope at all; all 45 verdicts `scope-blind`, uncorroborated,
  none crossing `PROMPT_SEMANTIC_THRESHOLD`) — the escape hatch fires.
