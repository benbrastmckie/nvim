# Research Report: Task #575

- **Task**: 575 - Stop the cross-phase ceiling check reading a stop-word as a unit and false-positiving on N-of-M prose
- **Started**: 2026-12-01T09:13:00Z
- **Completed**: 2026-12-01T09:45:00Z
- **Effort**: ~2h research
- **Dependencies**: None (research phase; see Territory note in Risks & Mitigations for contending open records)
- **Sources/Inputs**:
  - `agent-system/extensions/core/scripts/validate-artifact.sh` (the cross-phase ceiling consistency check, lines ~700-1142)
  - `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` (existing ceiling fixtures `make_ceiling_fixture`, cases f/g/h/i/j)
  - `agent-system/extensions/core/context/formats/plan-format.md` ("Cross-phase ceiling consistency obligation" and its two "Enforcement level" subsections)
  - `specs/state.json` (non-terminal task / plan-artifact census)
  - Live reproduction runs of `validate-artifact.sh` against hand-built fixtures
  - `suite_selection_select` (sourced from `scripts/lib/suite-selection-lib.sh`)
- **Artifacts**:
  - This report: `specs/575_fix_ceiling_check_stopword_unit_false_positive/reports/01_ceiling-check-stopword-fix.md`
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: resolved — `context/formats/plan-format.md`'s "Cross-phase ceiling consistency obligation" and paired "Enforcement level (Cross-phase ceiling consistency)" subsections (narrow, implementation-consequence-only update), and the extraction/token-admission code inside `scripts/validate-artifact.sh`'s existing per-phase plan loop (no new check, no structural change to the three-condition gate).

## Executive Summary

- The defect reproduces exactly as described: a `**Scope Hypothesis**` line containing ordinary
  "N of M \<noun\>" statistical prose (e.g. "92 of 155 run_sut call sites") is tokenized by
  `grep -oE '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'` into `92 of` (unit `of`)
  and `155 run` (unit `run`), and the trailing function word `of` is then treated as a countable
  unit noun. Confirmed live: a minimal fixture carrying that exact clause plus any ceiling line
  containing the literal substring "of" (e.g. "a cap of 0") produces `[WARN] Per-phase of
  estimates (phases:1) sum to 92 (incl. baseline 0), past the cited 0-of ceiling...`, and
  `--strict` turns this into `[FAIL] 0 error(s), 1 warning(s)` (plus one unrelated pre-existing
  warning from the minimal fixture).
- Two independent root causes are present, not one: (1) a bare stop-word reaching the unit slot
  at all, and (2) the N-of-M shape's own M-side noun (`155 run`) being admitted as a per-phase
  *added* quantity when it is actually a reference to an existing population, not a forward
  estimate. Fixing only (1) removes the headline symptom but leaves (2) live for any N-of-M
  clause whose M-side noun happens to coincide with a real cited unit elsewhere in the plan
  (exercised by VERIFY fixture (d), see Recommendations).
- Recommended design: a syntactic, context-driven exclusion (ratio-shape span removal before
  tokenization, plus a closed-set stop-word filter checked on the raw, pre-stemmed word) — never
  a whitelist of "known" units. This preserves plan-format.md's explicit unit-genericity
  ("a line count, a file count, a token budget, or any other countable dimension... regardless of
  which linter or unit the ceiling happens to come from").
- Re-measured promotion-criterion residue (plan-format.md's "Enforcement level (Cross-phase
  ceiling consistency)"): **0 of 2** non-terminal, plan-linked tasks newly warn in default mode
  today (tasks 506 and 586) — down from the 14 recorded at the check's authoring time, reflecting
  ordinary corpus turnover, not a new finding about the checker. The promotion criterion's literal
  wording is numerically satisfied today, but this task explicitly does not promote the check;
  that decision belongs to a separate task with its own consumers.
- Recommended closed stop-word set (21 words): `of, in, to, out, and, or, than, per, through,
  across, from, by, with, as, at, is, are, was, were, the, a, an` — the exact set named in the
  task description, adopted as-is with one implementation caveat (membership must be checked on
  the *raw*, pre-stemming word; stripping a trailing `s` first would turn `was` into `wa`, which
  no longer matches the set).

## Context & Scope

This is a research-only dispatch (task_type `meta`, phase `research`). Scope is limited to:
(a) confirming the defect's exact mechanism and reproducing it live against the unmodified
source-store script, (b) analyzing the two root causes the task description's ASK section names
and producing a deliberate, stated ruling for each (stop-word set membership; N-of-M ratio-shape
handling), (c) re-measuring the promotion-criterion residue figure rather than carrying the
recorded one forward, (d) naming the actual covering test suites via a real
`suite_selection_select` invocation, and (e) surveying territory/contending open records touching
the same two files. No code change is made in this dispatch; recommendations here are the input
to a subsequent plan phase.

Explicitly out of scope per the dispatch's NON-GOALS: promoting the check from warning to error;
any edit to `scripts/lib/suite-selection-lib.sh` or `tests/test-run-all-selection.sh`; any change
to the Verification Tier or Files-to-modify checks sharing the same per-phase loop; any change to
the argument-parsing guard sequence; any hand-authored file under a deployed `.claude/**` tree.
The second defect in the originating issue-log citation (the `__FULL_SWEEP__`
sentinel-domination fault in `suite_selection_select`) is explicitly owned by a separate record
(task 579, see Risks & Mitigations) and is not analyzed further here beyond confirming its
current status.

## Findings

### The exact mechanism (confirmed by live reproduction)

Two scan sites in `validate-artifact.sh` (source-store path: `agent-system/extensions/core/`)
are implicated:

1. **Per-phase accumulation** (around line 1042-1074): for each phase, the `**Scope
   Hypothesis**` block is isolated via `awk`, then tokenized with
   `grep -oE '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'`. The match's *trailing
   word* becomes `_unit_word` (lowercased, then stemmed by stripping one trailing `s`), and the
   leading number is added to a running per-unit-word sum.
2. **Whole-document ceiling-citation / conformance-assertion scan** (around line 1102-1142): for
   each accumulated unit word, the script greps the *entire document* for a line containing a
   digit, a ceiling-indicating word (`ceiling|limit|budget|cap`), and a literal, case-insensitive
   substring match of the unit word; separately greps for a line asserting conformance
   (`stays|remains ... under|within|below`) containing the same unit-word substring. If both
   exist, it warns when the accumulated sum (plus any stated baseline) exceeds the first digit
   found on the matched ceiling line.

Live reproduction, using a minimal fixture (one phase):

```
**Scope Hypothesis**: Measured: 92 of 155 run_sut call sites already pass the fixture root explicitly.
...
## Rollback/Contingency
This phase stays well within a cap of 0 additional scope items.
```

```
$ bash agent-system/extensions/core/scripts/validate-artifact.sh <fixture> plan
  [WARN]  Per-phase of estimates (phases:1) sum to 92 (incl. baseline 0), past the cited 0-of ceiling this plan also asserts it stays within
[PASS] plan artifact is valid (2 warning(s))

$ bash agent-system/extensions/core/scripts/validate-artifact.sh <fixture> plan --strict
[FAIL] 0 error(s), 2 warning(s)   (rc=1)
```

This matches the task description's reported shape exactly: unit `of`, sum `92`, ceiling value
`0` (the first digit on whatever line happened to satisfy the three-condition gate for the
substring `of` — here, "a cap of 0"), and a `--strict` mode promotion to a non-zero exit via the
pre-existing `total_issues = errors + warnings` branch.

Token-level confirmation of why this happens:

```
$ echo "Measured: 92 of 155 run_sut call sites already pass..." | grep -oE '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'
92 of
155 run
```

Two separate tokens are produced from one N-of-M clause: `92 of` (the N-side, with the ratio's
own connective word misread as the unit) and `155 run` (the M-side — the *population size* the
proportion is measured against, not a per-phase quantity this phase will add — misread as a
legitimate added-quantity estimate under the truncated unit `run`, because `run_sut` is cut at
the first non-letter character). **Both are wrong, for different reasons** — this is why the task
description frames the fix as two separate asks (stop-word exclusion, and N-of-M ratio-shape
recognition) rather than one.

### Why a bare stop-word exclusion alone is insufficient

Excluding `of` as a unit word (ask 1) removes the `92 of` token's contribution, but leaves `155
run` live under unit `run`. In the exact reproduction above this causes no additional warning
only because no ceiling citation anywhere in the document happens to contain the substring `run`.
But the task description's own VERIFY requirement (d) names exactly the case this leaves open: an
N-of-M clause whose M-side noun *does* coincide with a real cited unit elsewhere in the same
plan. Constructed example: a plan citing "a cap of 500 call sites" as its ceiling, with a Scope
Hypothesis containing both "92 of 155 call sites already compliant" and a genuine "20 added call
sites" estimate. Stop-word exclusion alone still admits `155 call` (155 is not a stop word), so
the accumulated sum is `155 + 20 = 175`. If the cited ceiling were low enough (say 100), that
would produce a false positive from the M-side figure alone, with the stop-word fix already
applied and doing nothing to prevent it. This is the reasoning behind ask (2): the N-of-M shape
itself, not merely its connective word, must be recognized and excluded as a unit.

### Promotion-criterion residue, re-measured (not carried forward)

plan-format.md's "Enforcement level (Cross-phase ceiling consistency)" subsection records a
figure from the check's authoring time ("0 of 14 non-terminal plans under `specs/` with a linked
plan artifact newly warn") and explicitly instructs a future reader to re-measure rather than
trust it. Re-measured today via two independently-shaped queries that agree:

- **Query A** (state.json-driven): `jq` over `.active_projects[]`, filtering non-terminal status
  (`status` not matching `completed|abandoned|expanded`, case-insensitive) and `.artifacts[]?.type
  == "plan"` → tasks **506** (`planned`) and **586** (`partial`).
- **Query B** (filesystem-driven, independent of state.json's `artifacts` field): for every
  non-terminal task number from the same status filter, `ls -d specs/${n}_*/plans/*.md` → the
  same two files, under tasks 506 and 586.

Both queries agree on the same 2-task set. Running `validate-artifact.sh` in default mode against
both plans produces no ceiling-check warning for either:

```
specs/506_bounded_waiter_hook_fires_on_documenting_prose/plans/01_heredoc-aware-waiter-detector.md  -> (no ceiling warning)
specs/586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md                 -> (no ceiling warning)
```

**Re-measured residue: 0 of 2** (down from 14 at authoring time — the active-plan corpus turned
over almost completely, exactly the caveat plan-format.md's own text already warns about). The
promotion criterion's literal text ("zero plans newly warning") is numerically satisfied by this
re-measurement, but per the task's explicit instruction this report does not promote the check —
that is a separate decision with its own consumers, and the shrunken corpus size (2, not 14) is
itself a reason for caution about what "zero" is actually certifying right now.

Supplementary, illustrative-only sweep (single pattern, not cross-checked with a second
differently-shaped pattern — see note): across all 32 `.md` files under any `specs/*/plans/`
directory (archive excluded), running `validate-artifact.sh` in default mode produced the ceiling
warning for **0 of 32** files today. This broader figure is not the promotion-criterion
measurement (which is scoped to non-terminal, plan-linked tasks specifically) and is offered only
as context that the bug, while real and mechanically reproducible, is not currently live-firing
anywhere in the tracked corpus — authors have so far avoided the triggering N-of-M-near-ceiling
shape by chance, not because the checker is sound. `[COVERAGE-UNVERIFIED: find specs -maxdepth 3
-path specs/archive -prune -o -type d -name plans -print, then validate-artifact.sh per file /
single mechanical sweep, no second differently-shaped pattern run to cross-check the "0 of 32"
count]`

### Suite selection for the touched paths (actual run, not asserted)

```
$ source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh
$ suite_selection_select agent-system/extensions/core/scripts/validate-artifact.sh \
    agent-system/extensions/core/scripts/tests/test-validate-artifact.sh \
    agent-system/extensions/core/context/formats/plan-format.md
test-gate-out-derived-staleness.sh
test-gate-out-repair-reporting.sh
test-orchestrate-build-dispatch.sh
test-orchestrate-cycle-postflight.sh
test-phase-heading-patterns.sh
test-plan-file-scope-harvest.sh
test-resume-scan-nonconformance.sh
test-run-all-selection.sh
test-specs-artifact-corpus.sh
test-validate-artifact.sh
```

This is the full compositional-union result for the three touched paths together (consistent with
task 579's point (1) on how the selector's results should be composed — see Risks & Mitigations).
`test-validate-artifact.sh` is the primary suite this fix's own new fixtures belong in; the other
nine are breadth coverage already selected for this path set and should be named in the
implementation plan's Tier Justification rather than re-derived by assertion.

### Territory survey

- **Task 545** ("Report a reversed validate-artifact.sh invocation as an argument-order fault,
  not a missing file") — **completed** (matches recent commit history:
  `02f6b153b task 545: complete implementation`). This is the "reversed-argument-order fault"
  record the dispatch names; it is no longer open, so there is nothing live to batch with it.
- **Task 579** ("Record the selector's full-path-set aggregation rule in the Tier Justification
  authoring contract") — **not_started**. Confirmed by reading its description: this is the
  sentinel-path-set Tier Justification fix the dispatch explicitly names as the record already
  owning the cited issue entry's *second* defect, and explicitly asks this task to batch with if
  both are admitted in the same cycle (shared files: `validate-artifact.sh`,
  `test-validate-artifact.sh`).
- The dispatch's other two named contenders — "the CARRIED-UNVERIFIED mark validation record"
  and "the baseline-relative gate criteria record" — could not be matched to a distinct
  `state.json` task entry by title or by a `description` substring search for either phrase
  (`CARRIED-UNVERIFIED` and `baseline-relative` both appear only as boilerplate/context text
  inside several unrelated task descriptions, not as the subject of a dedicated open task). They
  may exist only as unfiled issue-log observations rather than full task records at this time, or
  under different working titles than searched. This is reported as a genuine gap rather than
  assumed resolved — the implementation/plan phase should re-check `state.json` and
  `issues.jsonl` at admission time, as the dispatch's own Territory section already instructs.

## Decisions

These are the deliberate rulings the task description's ASK section explicitly requests ("decide
... and state"); they are recommendations for the plan/implementation phase to adopt, not code
changes made in this dispatch.

1. **Stop-word set (ask 1)**: adopt the exact closed set named in the task description —
   `of, in, to, out, and, or, than, per, through, across, from, by, with, as, at, is, are, was,
   were, the, a, an` (21 words) — as the set of function words that can legitimately follow a bare
   integer in English prose without ever denoting a countable unit. Rationale: every member is a
   closed-class preposition, conjunction, copula, or article; none is ever itself a content noun a
   plan would cite a ceiling for. No member is added beyond the task description's own
   enumeration, and none should be reduced — a narrower set reintroduces exactly the false
   positive this task exists to close (e.g. omitting `out` would leave "92 out of 155" exploitable
   via its N-side token the same way `of` currently is).
   **Implementation caveat** (load-bearing, not cosmetic): the stop-word check must run against
   the *raw*, lowercased, **pre-stemming** word, before the existing `${_unit_word%s}`
   trailing-`s` strip. Stripping first would turn `was` (which already ends in `s`) into `wa`,
   which no longer matches the literal set member `was` — a silent regression that would leave
   `was` unexcluded despite being named in the set. Checking on the raw word, then `continue`ing
   past the token entirely on a match, avoids this.
2. **N-of-M ratio shape (ask 2)**: the M-side noun is **excluded only inside an N-of-M (or N-out-
   of-M) ratio context, never admitted as a blanket exclusion of that noun elsewhere.** The ruling
   is syntactic (where the number appears), not lexical (which word follows it): "155 \<noun\>"
   appearing as the denominator of an explicit "N of M" / "N out of M" proportion is excluded from
   accumulation because it states an existing population size, not a per-phase quantity this phase
   will add — regardless of whether that same noun happens to coincide with a real unit the plan
   also cites a ceiling for elsewhere (VERIFY fixture (d)'s exact scenario). The identical noun
   appearing in an ordinary (non-ratio) Scope Hypothesis sentence — e.g. "20 added call sites" in
   the same block — remains a legitimate, admitted per-phase estimate. This preserves
   plan-format.md's unit-genericity requirement: no unit word is special-cased by name; only the
   ratio *shape* is special-cased.
3. **Lossiness posture (ask 3)**: unchanged. Both exclusions (stop-word, ratio-shape) only ever
   cause the extraction to *miss* a token that was never a legitimate per-phase estimate in the
   first place — neither exclusion can turn an existing true-positive contradiction into a miss,
   because neither ever removes a bare, non-ratio, non-stop-word numeric-plus-noun token. The
   check's comment describing this as a deliberately lossy heuristic, and the instruction against
   promoting it to `log_error` as part of an unrelated change, both stay accurate and should be
   left in place (and, if anything, extended with one sentence noting the new exclusions are
   narrowing, not weakening).
4. **Gate structure (ask 4)**: **no change required.** The three-condition whole-document gate
   (ceiling citation + conformance assertion + per-unit accumulated sum, same unit word for all
   three) is sound as a structure; the defect is entirely in what reaches the per-unit
   accumulation as a candidate token, not in how accumulated sums are later compared against a
   cited ceiling. Both rulings above (1) and (2) are changes to the extraction/token-admission
   step only (the per-token loop at validate-artifact.sh's lines ~1046-1075); the whole-document
   scan at lines ~1102-1142 needs no edit.

## Recommendations

1. **Implement ratio-shape pre-exclusion before the existing per-token loop.** Before tokenizing
   a phase's `**Scope Hypothesis**` block, detect and remove spans matching the ratio shape
   (`[0-9]+[[:space:]]+(out[[:space:]]+)?of[[:space:]]+[0-9]+[[:space:]]+[A-Za-z]+`,
   case-insensitive) from the block text entirely (e.g. via `sed -E 's/.../ /g'` against the
   block before it reaches the existing extraction `grep`), so neither the N-side nor the M-side
   of a ratio clause reaches the per-token loop at all. Run the existing extraction only against
   the span-stripped remainder, so any legitimate, non-ratio quantity estimate elsewhere in the
   same block (e.g. "20 added lines" appearing in the same Scope Hypothesis sentence as the ratio
   clause) is still picked up unchanged.
2. **Add the closed stop-word filter as a second, independent backstop**, checked against the
   raw (pre-stemmed) `_unit_word` immediately after extraction, `continue`-ing past any token
   whose unit word is a member of the 21-word set in Decision 1 — before the existing
   `${_unit_word%s}` stemming line runs. This catches any stop-word-as-unit case the ratio-shape
   regex in Recommendation 1 does not anticipate (a bare "20 of its budget" sentence not in strict
   N-of-M form, or a future prose shape), consistent with ask (3)'s accepted-lossiness posture.
3. **Extend `tests/test-validate-artifact.sh`'s existing `make_ceiling_fixture`-based case family**
   (currently cases f/g/h/i/j) with four new cases satisfying VERIFY (1)(a)-(d):
   - (a) the exact reproduction from this report's Findings section (one phase, "N of M \<noun\>"
     clause plus any ceiling line containing the literal substring of the excluded connective)
     warning **zero** times post-fix — write this fixture first and confirm it currently **fails**
     (warns) against the unmodified source-store script, matching this report's live reproduction,
     before applying any fix.
   - (b) a same-unit, non-ratio contradiction in plan-format.md's own worked-example shape (per-
     phase line estimates 110, 120, 95, 10, 90, 80, 130 against a 959-line baseline, past a cited
     1500-line ceiling, with a conformance assertion) — must continue warning after the fix, to
     demonstrate narrowing rather than disabling. (Existing cases f/i/j already cover a simpler
     version of this; a dedicated case matching the documented worked example closes the gap
     between the format doc's own illustrative numbers and what the test suite actually exercises.)
   - (c) one fixture exercising all 21 stop-word-set members in a single Scope Hypothesis block
     (each as its own "\<digit\> \<stopword\>" token) against a ceiling citation for one of them,
     asserting no warning fires for any.
   - (d) the N-of-M-with-coinciding-M-side-unit scenario from this report's Findings ("92 of 155
     call sites" plus a genuine "20 added call sites" estimate, against a cited ceiling for "call
     site[s]"), sized so that pre-fix the (wrongly included) M-side figure alone would trigger a
     false warning and post-fix only the genuine 20-estimate counts toward the sum.
4. **Update plan-format.md's "Cross-phase ceiling consistency obligation" and "Enforcement level
   (Cross-phase ceiling consistency)" subsections narrowly**, per VERIFY (3): state only the
   authoring-facing consequence — that ordinary "N of M" proportion prose is recognized and
   excluded from the per-phase accumulation, so an author is free to use such prose near ceiling
   language without triggering a false contradiction — and refresh the "Measured residue" figure
   to this report's re-measured **0 of 2** (noting the corpus-turnover caveat already present in
   that subsection's text). Do not restate the sed/regex-level implementation detail there; that
   belongs in the script's own inline comments.
5. **Do not promote the check in this task** (explicit non-goal). The re-measured 0-of-2 residue
   is recorded here for the next task that might consider promotion, not acted on by this one.
6. **Batch with task 579 if both are admitted in the same cycle.** Both touch
   `validate-artifact.sh` and `test-validate-artifact.sh`; the dispatch's own Territory section
   already names this as the sanctioned response to the shared-file overlap, and task 579 is
   confirmed still `not_started` as of this research.

## Risks & Mitigations

- **Risk**: a ratio-shape regex that is too permissive could swallow legitimate text that merely
  contains the word "of" near two numbers without being a true ratio (e.g. two unrelated counts in
  the same sentence separated by "of" used adjectivally). *Mitigation*: anchor the regex to the
  exact `[0-9]+ (out )?of [0-9]+ [A-Za-z]+` shape — number, connective, number, noun, in that
  order and adjacency — not a looser "contains both a number and 'of'" test; this is a syntactic
  pattern, not a lexical one, and should be validated against VERIFY fixture (d) and the existing
  passing cases (f-j) as regression evidence.
- **Risk**: the stop-word backstop (Recommendation 2) could, if implemented with the stemming
  order wrong, silently fail to exclude `was` (see Decision 1's caveat). *Mitigation*: test case
  (c) above explicitly exercises every set member, including `was`, as its own regression
  evidence; this is exactly the kind of order-of-operations bug the Decision section calls out in
  advance rather than leaving to be discovered during implementation.
- **Risk / territory**: `validate-artifact.sh` and `test-validate-artifact.sh` are contended by
  multiple open or recently-open records (task 579 confirmed open; task 545 confirmed completed;
  two other named contenders not locatable as distinct task records — see Findings). A
  implementation dispatch editing these files should re-check `state.json` at admission time
  rather than trusting this report's snapshot, per the dispatch's own concurrency guidance.
- **Risk**: re-measuring the promotion-criterion residue against only 2 non-terminal, plan-linked
  tasks (down from 14) is a much smaller sample than the figure's original context implies.
  *Mitigation*: this report states the re-measured count plainly (0 of 2) without treating it as
  stronger evidence than it is, and explicitly defers any promotion decision to a separate task,
  consistent with the dispatch's own instruction.

## Context Extension Recommendations

- **Topic**: regex/heuristic-extraction false-positive classes in `validate-artifact.sh`'s
  advisory checks.
- **Gap**: three related but independently-discovered false-positive classes now exist against
  the same script (this task's stop-word/N-of-M unit misread; task 545's reversed-argument-order
  fault; task 579's sentinel-path-set full-sweep domination in the Tier Justification check) with
  no single context file collecting the shared lesson — that a regex-based, advisory-first
  heuristic over free-form plan prose will keep finding new misread shapes, and each fix should
  stay narrowing (never a unit/path whitelist) rather than broadening what counts as "safe" input.
- **Recommendation**: once task 579 (and this task) land, a short addition to
  `context/formats/plan-format.md` or a new `context/patterns/` note consolidating the three
  false-positive lessons (what shape of prose broke the heuristic, what the narrowing fix looked
  like, and the shared principle of fixing by syntactic context rather than by naming known-good
  units/paths) would help a future author avoid reproducing the same mistake class in a different
  check. Not created in this dispatch — it is a cross-task synthesis better done once the
  contending records above have actually landed, not preemptively.

## Appendix

- Search/measurement commands used (for auditability, per the Carried-Figure / Enumeration-
  completeness obligations):
  - Reproduction: hand-built minimal plan fixtures under the session scratchpad, run through
    `bash agent-system/extensions/core/scripts/validate-artifact.sh <fixture> plan [--strict]`.
  - Token-level confirmation: `echo "<Scope Hypothesis sentence>" | grep -oE
    '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'`.
  - Promotion-criterion residue, Query A: `jq -r '.active_projects[] | select(.status |
    test("completed|abandoned|expanded"; "i") | not) | select(has("artifacts")) |
    select(.artifacts[]?.type == "plan") | "\(.project_number)\t\(.status)"' specs/state.json`.
  - Promotion-criterion residue, Query B: enumerate non-terminal `project_number` values from the
    same status filter, then `ls -d specs/${n}_*/plans/*.md 2>/dev/null` per number.
  - Illustrative full-corpus sweep: `find specs -maxdepth 3 -path "specs/archive" -prune -o -type
    d -name plans -print`, then `validate-artifact.sh <file> plan` per discovered `.md` file
    (single pattern only — see `COVERAGE-UNVERIFIED` mark in Findings).
  - Suite selection: `source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` then
    `suite_selection_select <path1> <path2> <path3>` over the three touched paths together.
  - Territory survey: `jq` queries over `specs/state.json`'s `active_projects[].title` and
    `.description` fields for the four named contending records; `git log --oneline -5` for
    task 545's completion confirmation.
- References: `agent-system/extensions/core/context/formats/plan-format.md` ("Cross-phase
  ceiling consistency obligation", "Enforcement level (Cross-phase ceiling consistency)");
  `agent-system/extensions/core/scripts/validate-artifact.sh` (lines ~700-1142);
  `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` (lines ~242-498,
  `make_ceiling_fixture` and cases f-j).
