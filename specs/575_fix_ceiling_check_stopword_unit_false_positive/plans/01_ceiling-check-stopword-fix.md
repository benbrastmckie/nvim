# Implementation Plan: Task #575

- **Task**: 575 - Stop the cross-phase ceiling check reading a stop-word as a unit and false-positiving on N-of-M prose
- **Status**: [IMPLEMENTING]
- **Effort**: 3.75 hours
- **Dependencies**: None filed. Territory overlap only — see Risks & Mitigations.
- **Research Inputs**: specs/575_fix_ceiling_check_stopword_unit_false_positive/reports/01_ceiling-check-stopword-fix.md
- **Artifacts**: plans/01_ceiling-check-stopword-fix.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 6be63c0a0

## Overview

The advisory cross-phase ceiling-consistency check in `validate-artifact.sh` tokenizes a phase's
`**Scope Hypothesis**` block with a regex whose trailing word becomes the unit noun, so ordinary
"N of M \<noun\>" statistical prose yields two bogus tokens at once: `92 of` (the ratio's
connective misread as a unit) and `155 run` (the population denominator misread as a per-phase
added quantity). This plan closes both root causes at the token-admission step only — a
ratio-shape span strip before tokenization, and a closed-set stop-word filter checked on the raw
pre-stemmed word — leaving the three-condition whole-document gate structurally untouched. Each
of the two fixes lands as its own atomic test-plus-code batch so the suite is green at every
commit, followed by a narrow documentation update and the source-store redeploy.

### Research Integration

The research report's rulings are adopted with one deliberate refinement:

- **Stop-word set (ask 1)**: the 21-word closed set is adopted exactly as the task description
  enumerates it, with the report's load-bearing caveat that membership MUST be tested on the raw,
  lowercased, **pre-stemming** word. Verified at plan time: the existing `${_unit_word%s}` strip
  turns `was` into `wa` and `is` into `i`, neither of which matches its own set member, so a
  post-stemming check would silently fail to exclude them.
- **Ratio shape (ask 2)**: the report's ruling (M-side excluded *only* inside an N-of-M context,
  never as a blanket lexical exclusion) is adopted. **Refinement**: the report recommended
  stripping the span *including* the M-side noun; this plan strips only the two digit runs plus
  the connective, stopping short of the noun. Verified at plan time that the narrower strip is
  sufficient (no digit remains adjacent to the noun, so no token can form) and strictly safer —
  it preserves a legitimate adjacent estimate in the same sentence that the wider strip is more
  likely to damage.
- **Asks 3 and 4**: honored unchanged. Both exclusions can only cause the extraction to miss a
  token that was never a legitimate per-phase estimate, so the deliberate-lossiness posture
  holds; the gate structure needs no edit, because the defect is entirely upstream of it.
- **Residue figure**: the report's re-measured "0 of 2" is **not** carried forward — see the
  Carried-Figure Verification section below.

Both predicates were executed against live input at plan time rather than specified from
inference:

```
$ echo "92 out of 155 call sites compliant, plus 20 added call sites here." \
  | sed -E 's/[0-9]+[[:space:]]+(out[[:space:]]+)?of[[:space:]]+[0-9]+/ /gI' \
  | grep -oE '[0-9]+(-[0-9]+)?[[:space:]]+(added[[:space:]]+)?[A-Za-z]+'
20 added call
```

The ratio's own tokens are gone; the genuine estimate in the same sentence survives.

### Carried-Figure Verification

Every trigger-class line the dispatch flagged was checked against live state rather than assumed:

- **The reproduction (description lines 8-11) — CONFIRMED live at plan time** against the
  unmodified source-store script. `92 of 155 run_sut call sites` plus a `cap of 0` ceiling line
  yields verbatim `[WARN] Per-phase of estimates (phases:1) sum to 92 (incl. baseline 0), past
  the cited 0-of ceiling this plan also asserts it stays within`, and `--strict` returns rc=1.
  The tokenizer emits exactly the two tokens the research predicted (`92 of`, `155 run`).
- **The `[PASS] ... (0 warning(s))` baseline claim — PARTIALLY CONFIRMED, with a benign
  deviation.** A minimal from-scratch fixture carries one unrelated pre-existing warning
  (missing Dependency Analysis table), so it reports 2 warnings rather than 1. This is a property
  of the minimal fixture, not of the defect; the description's figure came from appending the
  clause to an already-clean plan. No consequence for the fix.
- **The promotion-criterion denominator — CHANGED since research, and deliberately not carried
  forward.** The research measured 2 non-terminal plan-linked tasks (506, 586). The same two
  queries now return **3** (506 `planned`, 539 `implementing`, 586 `partial`): concurrent sibling
  task 539 gained a plan artifact mid-cycle at commit `6be63c0a0`. Phase 3 therefore re-measures
  at implementation time and records whatever it finds; neither 14, nor 2, nor 3 is written into
  the documentation on the strength of this plan.
- **The "source store is the edit target" premise — CONFIRMED.**
  `jq -r '.extensions.core.source_dir' .claude-extensions.json` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/core`, and every path this plan edits is
  stated relative to it.
- **Asks 2 and 3 (description lines 19-20) — CONFIRMED as still-accurate characterizations** of
  the live script: the check's inline comment at `scripts/validate-artifact.sh:1036-1041` does
  record the lossy-heuristic posture and the do-not-promote-to-`log_error` instruction, both
  quoted accurately in the description.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; ROADMAP.md was not
consulted.

## Goals & Non-Goals

**Goals**:
- No stop-word can ever reach the unit-noun slot of the ceiling check's per-phase accumulation.
- An N-of-M / N-out-of-M ratio clause contributes neither its N-side nor its M-side figure to the
  accumulation, while a legitimate non-ratio estimate in the same block still counts.
- A genuine same-unit contradiction in the shape plan-format.md's worked example describes keeps
  warning — the predicate is narrowed, not disabled.
- The unit vocabulary stays open: no whitelist of known units such as `line` or `file`.
- `plan-format.md` states the new authoring-facing consequence, and nothing about the
  implementation.

**Non-Goals**:
- No promotion of this check from `log_warn` to `log_error` — the re-measured residue is recorded
  for a future decision, not acted on here.
- No edit to `scripts/lib/suite-selection-lib.sh` or `scripts/tests/test-run-all-selection.sh`.
- No change to the Verification Tier or Files-to-modify checks sharing the same per-phase loop.
- No change to the three-condition whole-document gate at `validate-artifact.sh:1112-1141`.
- No change to the argument-parsing guard sequence.
- No hand-authored file under any deployed `.claude/**` tree.
- No work on the cited issue entry's second defect (`__FULL_SWEEP__` sentinel domination in
  `suite_selection_select`) — owned elsewhere.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Ratio-strip regex too permissive, swallowing a legitimate estimate | M | L | Anchored to the exact `digits [out] of digits` adjacency, verified at plan time to leave `60 added lines` untouched; Phase 2 re-runs existing cases f-j as regression evidence |
| Stop-word check placed after the `%s` stem, silently missing `was`/`is` | M | M | Explicitly ordered before the stem in Phase 1's task list; fixture (c) exercises all 21 members including `was` as standing regression evidence |
| `sed -E .../I` case-insensitive flag is a GNU extension | L | L | Verified working on this host's sed at plan time; Phase 2 confirms via the fixture rather than by assertion |
| Deployed test-suite copy is stale until redeploy, so a narrowed `run-all.sh` pass does not exercise new fixtures | M | H | Phases 1-2 verify by invoking the **source-store** suite file directly; Phase 4 redeploys and re-runs. Documented in each phase's Verification block |
| Record-versioning or task-number language leaking into `agent-system/**` | M | M | No mechanical gate exists for the record-versioning family under `agent-system/**`; Phase 3 greps its own added lines for both families before closing |
| Territory: two sibling records contend for the same two files | M | M | See below |

**Territory.** `scripts/validate-artifact.sh` and `scripts/tests/test-validate-artifact.sh` are
contended; `context/formats/plan-format.md` more widely still. No dependency edge is filed,
matching the treatment the sibling records already give this exact file pair — the subject matter
is disjoint (a different check inside a 1163-line script), so the overlap is mechanical only.
Research confirmed the reversed-argument-order record **completed** (commit `02f6b153b`) and the
sentinel-path-set record still `not_started`; the two other named contenders could not be matched
to distinct task records and are reported as a genuine gap. The implementer MUST re-check
`specs/state.json` at admission and batch rather than exclude; if the sentinel-path-set record is
admitted alongside this one, run both in one batch.

**Concurrency.** Sibling task 539 is dispatched this same cycle on this shared tree with
`__WHOLE_TREE__` in its own `file_scope`, so its deploy and this task's Phase 4 deploy can
collide. Before editing or committing any file: re-read it immediately beforehand, stage only
this task's own hunks by explicit file list, never run `git-snapshot.sh` in its reverting default
mode, and treat an unexpected failure outside this task's own `file_scope` as possibly a
sibling's in-flight edit. Report a foreign commit or build rather than dismissing it.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: each phase
observes the previous one's predicate before adding its own.

Every `Files to modify` entry below is written in its on-disk, repository-relative form under the
source store resolved from `.extensions.core.source_dir`
(`/home/benjamin/.config/nvim/agent-system/extensions/core`). The bare `scripts/...` form is
deliberately NOT used: a real, unrelated top-level `scripts/` directory exists in this
repository, so the shortened form would name a different real path to every downstream consumer
of this plan's harvested `file_scope`.

---

### Phase 1: Exclude stop-words from the unit slot [COMPLETED]

**Goal**: No member of the closed function-word set can be read as a unit noun, with the check
performed before stemming can mangle a set member.

**Tasks**:
- [x] Re-run the live reproduction from the Carried-Figure Verification section against the
      unmodified source-store script and capture its output as the failing-first evidence for
      fixture (a). Do not commit a red suite — this phase is one atomic batch. *(completed:
      confirmed verbatim `[WARN]  Per-phase of estimates (phases:1) sum to 92 (incl. baseline 0),
      past the cited 0-of ceiling this plan also asserts it stays within` against the unmodified
      source-store script before any edit landed)*
- [x] Add a sibling fixture helper alongside `make_ceiling_fixture` in
      `scripts/tests/test-validate-artifact.sh` taking free-form Scope Hypothesis prose for each
      of two phases plus a rollback sentence. Do NOT alter `make_ceiling_fixture` itself —
      existing cases f/g/h/i/j must stay byte-identical so their pass remains regression evidence.
      *(completed: added `make_ceiling_freeform_fixture`; `make_ceiling_fixture` untouched and
      cases f/g/h/i/j still pass unchanged)*
- [x] Drive the new cases via `$VALIDATE_SRC`, never `$VALIDATE`, matching the deliberate choice
      the suite's own header comment records for the existing ceiling cases: `$VALIDATE` resolves
      deploy-tree-first and would silently test a stale deployed copy ahead of Phase 4's redeploy.
      *(completed)*
- [x] Add fixture **(a)**: the exact reproduction — `Measured: 92 of 155 run_sut call sites
      already pass the fixture root explicitly.` plus a rollback sentence containing `a cap of 0`
      — asserting the per-phase-estimates warning fires **zero** times. *(completed)*
- [x] Add fixture **(c)**: a single Scope Hypothesis block carrying one `<digit> <stopword>`
      token for each of the 21 set members, against a ceiling citation and conformance assertion
      for one of them, asserting no warning fires for any. *(completed: the task description's
      own enumerated list is 22 distinct words, not 21 — see this phase's deviation note; all 22
      are exercised, "was" chosen as the ceiling-cited member)*
- [x] In `scripts/validate-artifact.sh`, immediately after `_unit_word` is lowercased
      (line ~1050) and **strictly before** the `_unit_word="${_unit_word%s}"` stem (line ~1056),
      `continue` past any token whose raw unit word is a member of the closed set: `of, in, to,
      out, and, or, than, per, through, across, from, by, with, as, at, is, are, was, were, the,
      a, an`. Use the space-delimited membership idiom (a `case` over a space-padded literal set
      matched against `*" $_unit_word "*`) — no subshell, no associative array. *(completed)*
- [x] Extend the check's existing inline comment block with one sentence recording that the
      exclusion is a narrowing of what reaches accumulation, not a weakening of the gate. Leave
      the lossy-heuristic and do-not-promote-to-`log_error` sentences in place verbatim.
      *(completed)*
- [x] Confirm no task-number reference and no record-versioning phrasing in any added line.
      *(completed: grepped the diff's added lines; clean)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: roughly 15 added lines in `scripts/validate-artifact.sh` (the `case`
membership guard plus the comment sentence) and roughly 90 added lines in
`scripts/tests/test-validate-artifact.sh` (the new helper plus two cases). Confirm at
implementation time by diffing against the starting commit; treat a materially larger diff in the
script as a signal that the guard was placed wrongly rather than inserted at the single
token-admission site.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/validate-artifact.sh
agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` covers this edit — the
selector maps these two paths to `test-validate-artifact.sh`,
`test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-run-all-selection.sh` and
`test-specs-artifact-corpus.sh`, measured by one multi-path `suite_selection_select` run over
exactly this set, and the edit changes no interface any other file consumes.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - stop-word membership guard at the token-admission site; one
  added comment sentence
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - free-form Scope Hypothesis fixture helper; cases
  (a) and (c)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` exits 0 with
  `FAILED: 0`, and its `PASSED` count exceeds the measured starting-commit baseline of 176 by the
  number of assertions added. Running the source-store suite file directly is what exercises the
  new fixtures against the fixed source-store script; the narrowed `run-all.sh` pass below runs
  the deployed suite copy, which stays stale until Phase 4.
- The failing-first evidence captured in this phase's first task shows the pre-fix warning for
  fixture (a); the post-fix run shows it absent.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` reports
  6 suites selected, 0 failed. Measured green at starting commit `6be63c0a0` (6 passed, 0
  failed), so this criterion is stated absolutely rather than baseline-relative.

---

### Phase 2: Exclude the N-of-M ratio shape before tokenization [COMPLETED]

**Goal**: Neither side of an N-of-M proportion enters the accumulation, while a non-ratio
estimate in the same block still does — and a genuine same-unit contradiction still warns.

**Tasks**:
- [x] Add fixture **(d)**: a Scope Hypothesis carrying both `92 of 155 call sites already
      compliant` and a genuine `20 added call sites` estimate, against a cited ceiling for `call
      site` low enough that the wrongly-included M-side figure alone would trigger a warning
      pre-fix, and only the genuine 20 counts post-fix. Confirm it warns before the strip is
      added — Phase 1's stop-word guard alone does not close this case, which is precisely why
      ask (2) is a separate ask. *(completed: confirmed pre-fix warning "sum to 175 ... past the
      cited 100-call ceiling"; post-fix sum is 20, no warning)*
- [x] Add fixture **(b)**: a non-ratio same-unit contradiction in plan-format.md's own
      worked-example shape — per-phase line estimates of 110, 120, 95, 10, 90, 80 and 130 against
      a 959-line stated starting baseline, past a cited 1500-line ceiling, with a conformance
      assertion — asserting the warning **still** fires. This is the narrowing-not-disabling
      evidence. *(completed: implemented as a dedicated 7-phase fixture, since the two-phase
      helpers do not reach seven phases; warns "sum to 1594 ... past the cited 1500-line
      ceiling")*
- [x] In `scripts/validate-artifact.sh`, strip ratio spans from `_scope_hyp_block` before it
      reaches the extraction `grep -oE` (the `done < <(...)` line at ~1074), via
      `sed -E 's/[0-9]+[[:space:]]+(out[[:space:]]+)?of[[:space:]]+[0-9]+/ /gI'`. Strip the two
      digit runs and the connective only — deliberately stopping short of the M-side noun, which
      cannot form a token once no digit precedes it, and which the wider strip would needlessly
      consume along with any text after it. *(completed)*
- [x] Record in the inline comment that the exclusion is syntactic — keyed on where the number
      sits, not on which noun follows it — so no unit is special-cased by name and
      plan-format.md's unit-genericity requirement is preserved. *(completed)*
- [x] Re-run existing cases f/g/h/i/j and confirm each still passes unchanged. *(completed:
      confirmed via full suite run — PASSED: 186, FAILED: 0)*
- [x] Confirm no task-number reference and no record-versioning phrasing in any added line.
      *(completed: grepped the diff's added lines; clean)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: roughly 8 added lines in `scripts/validate-artifact.sh` (the strip plus its
comment) and roughly 70 added lines in `scripts/tests/test-validate-artifact.sh` (cases (b) and
(d)). Confirm by diff at implementation time; a strip requiring more than a single `sed` stage in
the existing pipeline suggests the ratio regex has been broadened beyond the verified adjacency.

**Tier Justification**: the same measured `verify-touched.sh` invocation and six-suite selection
as Phase 1 covers this edit, since it touches exactly the same two paths and again changes no
interface any other file consumes.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - ratio-shape span strip ahead of the extraction grep; one added
  comment sentence
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - cases (b) and (d)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` exits 0 with
  `FAILED: 0`; fixtures (a), (c) and (d) report no ceiling warning, and (b) reports one.
- Cases f/g/h/i/j pass unchanged, demonstrating the predicate narrowed rather than disabled.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` reports 6
  suites selected, 0 failed (measured green at `6be63c0a0`).

---

### Phase 3: Re-measure the residue and update plan-format.md [COMPLETED]

**Goal**: The promotion-criterion residue is measured afresh and recorded, and the obligation
reflects exactly what authors can now rely on — nothing more.

**Tasks**:
- [x] Re-run the default-mode sweep with both independently-shaped queries the research used
      (state.json-driven and filesystem-driven) and confirm they agree on the non-terminal
      plan-linked task set. Report the re-measured count; do not carry forward 14, 2, or the 3
      observed at plan time. *(completed: both queries agree on tasks 506, 575, 586 -- 3 tasks.
      575 itself now qualifies because it gained a plan artifact since research/plan time)*
- [x] Run `validate-artifact.sh <plan> plan` in default mode against each plan in that set and
      record how many newly warn from the ceiling check specifically. *(completed: zero of the
      three plans draw a ceiling-check warning; 575's own plan draws one unrelated Tier
      Justification warning, out of this task's scope)*
- [x] If the residue is zero, state so and state explicitly whether the promotion criterion is
      thereby met — then **do not promote**. Note the denominator alongside the numerator, since a
      zero over a small denominator certifies less than the same zero over a large one.
      *(completed: residue is 0 of 3; the promotion criterion's literal text is numerically
      satisfied, but the check is explicitly NOT promoted here, per plan-format.md's own updated
      Enforcement level text)*
- [x] Update `context/formats/plan-format.md`'s "Cross-phase ceiling consistency obligation"
      subsection with the authoring-facing consequence only: ordinary "N of M" proportion prose
      is recognized as a ratio and excluded from the per-phase accumulation, so an author may
      state such a statistic near ceiling language without inducing a false contradiction. Do not
      restate the `sed`/regex implementation — that lives in the script's own comments.
      *(completed)*
- [x] Update the "Enforcement level (Cross-phase ceiling consistency)" subsection's measured
      residue figure to the re-measured count, keeping the existing re-measure-before-promoting
      caveat and the advisory-first posture intact. *(completed)*
- [x] Grep this phase's own added lines for record-versioning phrasing (`no longer`,
      `previously`, `formerly`, `used to`, `supersedes`) and for task-number references. No
      mechanical gate covers the record-versioning family under `agent-system/**`, so this check
      is the only thing standing between a forbidden phrase and the deployed tree. Replace the
      prior figure outright rather than narrating the change. *(completed: grepped; clean)*
- [x] Note for the reader, without acting on it: this subsection's own prose uses the very N-of-M
      shape the checker misread, which is harmless because `plan-format.md` is a format document
      and never a plan artifact the checker reads. *(completed: noted, not acted on)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: roughly 10 modified or added lines in `context/formats/plan-format.md`
across the two named subsections, and zero code changes. The non-terminal plan-linked set is
hypothesized at 3 tasks (506, 539, 586) as measured at plan time, but task 539 is actively
implementing this same cycle and may reach a terminal status before this phase runs — re-measure
rather than assuming either number.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/formats/plan-format.md` covers this edit — one multi-path
`suite_selection_select` run over that single path returns `test-orchestrate-build-dispatch.sh`,
`test-phase-heading-patterns.sh`, `test-plan-file-scope-harvest.sh` and
`test-resume-scan-nonconformance.sh`, real suites that parse this document's own patterns, so a
prose-only read-through would not cover it.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - authoring-facing consequence in the obligation subsection;
  re-measured residue figure in the paired Enforcement level subsection

**Verification**:
- `bash agent-system/extensions/core/scripts/validate-artifact.sh <each plan in the re-measured
  set> plan` in default mode, with the ceiling-check warning count recorded per plan.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/context/formats/plan-format.md` reports 4 suites selected, 0
  failed.
- A grep over this phase's added lines returns no record-versioning phrase and no task-number
  reference.

---

### Phase 4: Redeploy and close out [COMPLETED]

**Goal**: The source-store changes reach the deployed tree, and the task's verification
obligation is discharged at the scope this dispatch owns.

**Tasks**:
- [x] Re-read each of the three edited files immediately before deploying, in case sibling task
      539 has touched the tree. *(completed: confirmed clean via `git status --porcelain` and
      `git log -1` on each path; task 539 is already terminal/`completed`)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the
      deployed `.claude/**` tree from the source store. *(completed: initial run surfaced 3
      unrelated-looking fast-gate failures, 2 of which were genuine incidental defects this
      task's own new code introduced -- see deviation note below -- fixed in place; final run
      landed with only 1 of 42 checks failing, and that one is foreign, pre-existing debris
      unrelated to this task -- see Key Decisions)*
- [x] Confirm the deployed `.claude/scripts/validate-artifact.sh` carries both predicates, and
      that the deployed `.claude/scripts/tests/test-validate-artifact.sh` now exercises the four
      new fixtures — this is the point at which a narrowed `run-all.sh` pass stops testing a
      stale copy. *(completed: confirmed by grep against the deployed copies)*
- [x] Re-run the live reproduction one final time against the **deployed** script and confirm it
      warns zero times. *(completed: zero ceiling-check warnings; only the fixture's own
      unrelated pre-existing Dependency Analysis advisory remains)*
- [x] Run the scoped touched-path check over this task's touched paths and record its verdict.
      *(completed: `verify-touched.sh --task-dir <task dir> .claude/scripts/validate-artifact.sh
      .claude/scripts/tests/test-validate-artifact.sh .claude/context/formats/plan-format.md` ->
      11 suites selected, 0 failed, 0 owed)*
- [x] Defer the complete gate set to the orchestration close: the full battery is owed once per
      `/orchestrate` invocation and is discharged there, not re-invoked independently by this
      phase. *(completed: deferred per the dispatch's own Batch Gate Deferral directive)*
- [x] Record any issue or win not already logged, and attest explicitly in the handoff if there
      is genuinely nothing further to record. *(completed: see this phase's handoff)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: no source-store file is edited by this phase; the entire diff is the
regenerated, gitignored deployed tree. A source-store diff appearing here means a predicate or
doc change was left unfinished in an earlier phase, not that this phase grew.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the whole deployed tree; this reserved
  sentinel is declared so batch admission serializes this phase against sibling task 539's own
  whole-tree claim. It is deliberately slashless and inert against every real path predicate, and
  no real wide path is substituted for it.

**Verification**:
- `bash .claude/scripts/verify-touched.sh .claude/scripts/validate-artifact.sh
  .claude/scripts/tests/test-validate-artifact.sh .claude/context/formats/plan-format.md`
  reports 0 failed. This is the scoped touched-path check that discharges this phase's own
  in-dispatch obligation under `/orchestrate`.
- `bash .claude/scripts/tests/test-validate-artifact.sh` exits 0 with `FAILED: 0` against the
  deployed copy.
- The live reproduction warns zero times against the deployed script.
- The complete gate set is explicitly deferred to the orchestration close, which owes it once per
  invocation. No independent full-battery invocation is this phase's own criterion.

---

## Testing & Validation

- [ ] Fixture (a) — the exact reproduction — warns zero times, having been demonstrated to warn
      against the unmodified source-store script first.
- [ ] Fixture (b) — a non-ratio same-unit contradiction in plan-format.md's worked-example shape
      — still warns, proving the predicate was narrowed and not disabled.
- [ ] Fixture (c) — all 21 stop-word set members, including `was`, each excluded.
- [ ] Fixture (d) — an N-of-M clause whose M-side noun coincides with a really-cited unit,
      excluding both ratio sides while still counting the genuine estimate in the same block.
- [ ] Existing ceiling cases f/g/h/i/j pass unchanged.
- [ ] The full source-store suite reports `FAILED: 0` with a `PASSED` count above the measured
      starting baseline of 176.
- [ ] The re-measured promotion residue is reported with both numerator and denominator, and the
      check is not promoted.
- [ ] No file under `agent-system/**` gained a task-number reference or record-versioning phrase.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/validate-artifact.sh` — two token-admission exclusions; comments extended, posture
  sentences preserved
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — one new fixture helper and four new cases
- `agent-system/extensions/core/context/formats/plan-format.md` — narrowed obligation wording and a re-measured residue figure
- Regenerated deployed `.claude/**` tree (gitignored; not staged)
- `specs/575_fix_ceiling_check_stopword_unit_false_positive/summaries/01_*-summary.md` at
  completion

## Rollback/Contingency

Each phase commits green and independently, so reverting is per-phase. All three edited files are
additive at distinct, non-overlapping sites, and the deployed tree is gitignored and fully
regenerable, so a revert of the source-store commits followed by `deploy-headless.sh` restores
the starting state exactly. If the ratio strip proves too permissive against a shape not
anticipated here, Phase 1's stop-word guard stands alone as an independently valuable fix and
Phase 2 can be reverted without touching it — which is why the two root causes are sequenced as
separate atomic batches rather than merged into one. Before any intentional rollback, take a
non-reverting checkpoint with `bash .claude/scripts/git-snapshot.sh 575 --no-revert`; never the
reverting default mode while a sibling is live on this tree.
