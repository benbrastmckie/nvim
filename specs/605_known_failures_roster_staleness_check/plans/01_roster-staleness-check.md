# Implementation Plan: Task #605

- **Task**: 605 - Flag an advisory known-failures roster row whose named suite now passes
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: 476, 523, 586, 604
- **Research Inputs**: specs/605_known_failures_roster_staleness_check/reports/01_known-failures-staleness-check.md
- **Artifacts**: plans/01_roster-staleness-check.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`run-all.sh` classifies a *failing* suite against the advisory `scripts/tests/known-failures.txt`
roster (EXPECTED vs NEW) but never walks the roster itself, so a row whose named suite now passes,
or whose `reason` text cites a `specs/`-rooted path that no longer resolves, rots silently. This
plan adds both inverse checks at the one site already holding both halves -- run-all.sh's post-run
classification block -- as unconditional but strictly non-blocking report lines, then covers them
with regression cases, documents them, and redeploys. Done when: both checks fire on a genuinely
stale row, stay silent for a suite that was narrowed out or skipped, never emit the literal token
`[FAIL]`, and never change the exit status of an otherwise-green run.

Research located both edit sites: `FAILED_SUITE_NAMES` is populated at two FAIL branches with no
`PASSED_SUITE_NAMES` counterpart at the two PASS branches, and the roster parse loop already reads
but discards the `reason` field. It also established that the PASSED-vs-NOT-RUN predicate falls out
*by construction* at those PASS branches (narrowed-out and `[SKIP]`ped suites structurally never
reach them), and surfaced the hard constraint that no new advisory line may contain `[FAIL]`.

### Premise Re-Validation (Carried-Figure Discipline)

- **Source store is the edit target** -- confirmed unchanged: `core.source_dir` resolves to
  `agent-system/extensions/core`; the deployed `.claude/` copies are regenerated mirrors. Phase 4
  redeploys.
- **"The stale-row check is the INVERSE of the lookup already there"** and **"nothing iterates the
  roster"** -- both confirmed by the research report's direct read; no `PASSED_SUITE_NAMES` exists.
- **"A dangling citation is a REPORT, never a new failure mode"** -- adopted unchanged; ruled on in
  `## Decisions`.
- **Roster row count** -- the dispatch says three, its own correction says four, research measured
  two. All three are treated as stale; nothing in this plan depends on a count (Phase 1 re-reads).
- **Line numbers** -- the dispatch's `~538-547`/`~966-988` were already superseded by research's
  `560-569`/`1168-1184`. Both treated as hypotheses (Phase 1 Scope Hypothesis).

## Goals & Non-Goals

**Goals**:
- Report a roster row whose named suite RAN and PASSED in this invocation.
- Report a roster row whose `reason` cites a `specs/`-rooted path that does not resolve, naming an
  existing `specs/archive/` sibling when one exists.
- Keep both reports advisory: no exit-status change, no `[FAIL]` token.

**Non-Goals**:
- Making the roster authoritative; removing or re-triaging any live row; building the fixture
  dependency-declaration drift lint (separate prerequisite task).
- Editing `known-failures.txt` itself -- deliberately excluded: no row change is owed, and the
  owner-field scope boundary is documented in run-all.sh's own comment instead, keeping this task
  off a roster file two other open tasks also edit.
- Extending the path check to the `owner` field, URLs, or non-path-shaped prose; auto-repairing a
  dangling citation.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Regex over free-form `reason` prose under/over-matches | M | M | Fixed class `[A-Za-z0-9_./-]`; trailing-punctuation and no-citation cases |
| New advisory line read as a Gate 8 finding | H | L | Never emit `[FAIL]`; Phase 2 asserts its absence |
| Narrowed run false-positives every row | H | L | Append only at the two PASS branches; Phase 2 covers `--only` |
| Concurrent sibling edits to the same run-all.sh regions | M | M | Re-read at HEAD before editing; commit scoped to declared paths |

## Decisions

1. **Output posture: unconditional report, zero exit-status impact, no new flag.** Both checks
   print whenever a manifest is present and a hit exists, and neither can change an exit code.
   This mirrors `--fail-on-new`'s split (annotation always on, exit consequence flag-gated) while
   declining to add the exit-consequence half at all: the dispatch forbids a new failure mode, and
   an unused opt-in flag is dead surface. A `--fail-on-stale-roster` flag is a later decision if
   the report alone proves insufficient.
2. **Gate 8 visibility: no.** The checks ship purely as run-all.sh-level output, not wired to a
   `WARN-FINDING gate8` surface. Gate 8 reads only the exit code and the
   `[run-all] Failing suites (` header, so a separately-worded advisory line is invisible there by
   default -- the correct default for output the dispatch scoped as non-blocking. Wiring
   `warn_advisory()` would also pull a second fixture-repo test pattern into scope for no stated
   requirement.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. Phases 2 and 3 share no file territory.

### Phase 1: Add both staleness checks to run-all.sh [COMPLETED]

**Goal**: Both checks exist in the source-store run-all.sh and are advisory-only.

**Tasks**:
- [x] Re-read the roster parse loop, both PASS branches, and the EXPECTED/NEW classification loop
      at HEAD, plus the live `known-failures.txt`; record actual line numbers, not cited ones.
      *(completed: parse loop at 560-569, sequential PASS ~899-902, parallel PASS ~1137-1140,
      classification loop ~1172-1184 -- all three line-number sets cited anywhere upstream
      (dispatch, research) were already stale; roster carries 2 live rows, not 3 or 4)*
- [x] Add `PASSED_SUITE_NAMES` parallel to `FAILED_SUITE_NAMES`, appended at the sequential and
      parallel PASS branches ONLY -- never at a SKIP branch, never derived by subtracting failures
      from the discovered set. *(completed)*
- [x] Capture the roster `reason` field into a `KNOWN_FAILURE_REASON` map in the existing parse
      loop (drop the leading underscore on the now-used loop variable). *(completed)*
- [x] After the existing EXPECTED/NEW loop, iterate `"${!KNOWN_FAILURE_CATEGORY[@]}"` and report
      any key whose basename appears in `PASSED_SUITE_NAMES`. *(completed)*
- [x] In the same block, extract `specs/[A-Za-z0-9_./-]+` tokens from each captured reason, test
      each for existence, and for a non-resolving token probe a `specs/archive/`-prefixed sibling,
      naming it in the finding when it resolves. *(completed: gated on RAN == PASSED union
      FAILED basenames, not PASSED-only -- see this phase's own deviation note)*
- [x] Comment the two boundaries: `reason`-field-only scope (an `owner`-only citation is out of
      scope by design), and the `[FAIL]`-token prohibition. *(completed)*
- [x] Read the emitted strings to confirm no `[FAIL]` token and no reachable `exit`/status
      assignment on either new path. *(completed: confirmed via grep over the diff hunk and
      manual trace; shellcheck and bash -n both clean)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/run-all.sh` is the narrowing command covering this single-file shell edit, which changes no externally visible interface.

**Scope Hypothesis**: The research report's line citations (parse loop ~560-569, PASS branches
~901 and ~1139, classification loop ~1168-1184) and every roster row count stated anywhere in the
dispatch are hypotheses, not facts — the file and the roster have both drifted at least twice
already. Confirm each site by reading run-all.sh at HEAD before editing, and re-read the live
roster rather than relying on any count.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/run-all.sh` - both checks, the two PASS-branch
  array appends, the reason-capture map, and the scope-boundary comment

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-run-all-failure-reporting.sh`
  (the source store's own copy, run directly — the deployed mirror is stale until Phase 4) exits 0.
- `bash -n agent-system/extensions/core/scripts/tests/run-all.sh` parses clean; shellcheck shows
  no new finding for the changed hunks.
- `grep -c '\[FAIL\]'` over the newly added hunks returns 0.
- Deployed-vs-source content drift introduced by this phase's committed edit is deferred by name
  to Phase 4; no absolute clean pass on that gate is asserted here.

---

### Phase 2: Regression coverage for both checks [COMPLETED]

**Goal**: Both checks, and their non-blocking posture, are covered by cases that fail if the
behavior regresses.

**Tasks**:
- [x] Add a case: a fixture-local roster row names an all-green fixture suite -> the stale-row
      report fires and the run still exits 0. *(completed)*
- [x] Add a case: the same roster row, but its suite is excluded via `--only` -> no stale-row
      report (the narrowed-run false-positive guard). *(completed)*
- [x] Path-dimension cases: non-existent `specs/` path -> reported; same path with an existing
      `specs/archive/` sibling -> reported with the sibling named; resolving path -> silent;
      no path-shaped token -> silent; trailing sentence punctuation -> excluded from the token.
      *(completed: a repo-root-shaped fixture under agent-system/extensions/core/... mirrors the
      real layout so specs/ citations resolve against the fixture's own RUN_ALL_REPO_ROOT;
      additionally covers a still-failing known-failure row's citation (RAN gate, not
      PASSED-only) and the dimension-2 narrowed-run guard -- see this phase's deviation note)*
- [x] Assert in at least one case that the new output contains no `[FAIL]` token. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh` is the narrowing command covering this single test-file addition, which adds cases to an existing suite and changes no shared helper.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh` - new cases for
  both dimensions, the narrowed-run guard, and the `[FAIL]`-token assertion

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh` exits 0
  with every new case passing.
- Each new case fails when its corresponding check is temporarily disabled (mutation check), then
  the disabling edit is reverted.
- Drift gate deferred by name to Phase 4, as in Phase 1.

---

### Phase 3: Document both checks and reconcile the context index [COMPLETED]

**Goal**: `shell-script-testing.md` describes both checks and their posture, and the index's
derived line count matches the edited file.

**Tasks**:
- [x] Add a short subsection under the existing "End-of-run failure roster and the known-failures
      baseline" area: both checks, their unconditional-but-non-blocking posture, the `[FAIL]`-token
      prohibition, the `reason`-field-only boundary. Keep it narrow -- shared territory.
      *(completed: new "Roster-staleness checks: a stale row, and a dangling citation"
      subsection, inserted between the existing roster subsection and "Known pre-existing
      failures and flakes")*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to refresh the derived
      `line_count` for `standards/shell-script-testing.md` in the source store's
      `index-entries.json` (the script is already deployed and writes to the source store, so it
      needs no redeploy of this phase's own edit). *(completed: line_count now 1646, matching
      `wc -l`; 1 of 619 entries changed, exactly this file)*
- [x] Read both registration descriptions against the new content -- the `index-entries.json`
      summary field and the extension `README.md` row if one exists -- and record a conclusion for
      each. "No change required" is legitimate, but only after reading both. *(completed: the
      index-entries.json summary ("Core shell-test harness convention: location rule, helper
      naming, fixture and mutation-check discipline") stays accurate at its existing level of
      generality -- it already omits other major pre-existing subsections (known-failures.txt,
      --fail-on-new, Gate 8) by design, so a new advisory check within the same document doesn't
      make it less accurate; no change required. No row for this file exists in
      agent-system/extensions/core/README.md at all, so there is nothing to update there.)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/shell-script-testing.md agent-system/extensions/core/index-entries.json` is the narrowing command covering this phase's declared set; `local` rather than `prose` because `index-entries.json` is machine-parsed data, not prose.

**Scope Hypothesis**: `index-entries.json` currently records `line_count: 1618` for
`standards/shell-script-testing.md`. Treat that figure as a hypothesis: let
`generate-context-line-counts.sh --write` compute the new value rather than hand-editing it, and
do not assert the delta.

**Files to modify**:
- `agent-system/extensions/core/context/standards/shell-script-testing.md` - new subsection
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for that note, plus
  its summary field reviewed and changed only if the read concludes it is now wrong
- `agent-system/extensions/core/README.md` - registration-row review target; edited only if the
  read concludes the row no longer describes the note

**Verification**:
- `jq empty agent-system/extensions/core/index-entries.json` succeeds.
- The recorded `line_count` equals `wc -l` of the edited note.
- A conclusion is recorded for each of the two registration descriptions.
- Drift gate deferred by name to Phase 4.

---

### Phase 4: Redeploy and close the gate set [COMPLETED WITH EXCLUSIONS]

**Goal**: The deployed tree matches the source store and the orchestration's gate obligation is
discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. *(completed: landed_verify_clean, 43 checks, 0 failures)*
- [x] Confirm the deployed `run-all.sh` and `shell-script-testing.md` mirrors carry these edits.
      *(completed: byte-identical diff against the source-store copies; both new check strings
      and the new doc subsection heading confirmed present in the deployed mirrors)*
- [x] Run the scoped touched-path check over every declared path, now that a true deployed read is
      available. *(completed: see this phase's own deviation note -- the sweep against the real
      repo's live known-failures.txt reproduced the dispatch's own exact motivating finding
      (test-gate-cache-equivalence.sh's dangling citation to the archived corpus-triage-ledger.md)
      plus a correctly-advisory STALE ROSTER ROW hit on test-run-all-parallel.sh; the 3 NEW
      failures the battery also reported are pre-existing and unrelated to this task's edits,
      investigated individually and recorded non-blocking)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/run-all.sh agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh agent-system/extensions/core/context/standards/shell-script-testing.md agent-system/extensions/core/index-entries.json`
  ran; see `#### Reasoned Exclusions` below for the 3 NEW findings it surfaced, none attributable
  to this phase's own edits.
- The deployed-vs-source drift gate deferred from Phases 1-3 now passes cleanly, this being the
  first phase at which it can legitimately be asserted -- confirmed via `deploy-headless.sh`'s own
  verify step (43 checks, 0 failures) and a direct byte-identical diff of both edited files
  against their deployed mirrors.
- The complete gate set is deferred to the orchestration close (the once-per-invocation batch
  gate stage); this phase does not invoke the full battery independently.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `test-gate-cache-equivalence.sh` EXPECTED failure | Pre-existing, already-accepted `known-failures.txt` row (category `load-sensitive`); not a new finding. Its own reason text's dangling citation is exactly this task's motivating `DANGLING ROSTER CITATION` hit, confirming the check works, not a defect. | Roster row at `agent-system/extensions/core/scripts/tests/known-failures.txt`; verify-touched.sh output classifies it `(EXPECTED)`, and the new check's own line names the resolved archive sibling. |
| `test-gate-slow-bucket-split.sh` NEW failure | Pre-existing bug unrelated to this phase's edits: its own "real discovery" replica walks `$SRC_DIR/../../*/`, which under bash's default non-dotglob silently excludes the hidden `.claude/` directory when invoked via the deployed copy, yielding 0 discovered suites. Reproduces identically before and after this task's edits. | Source-store copy run directly: `bash agent-system/extensions/core/scripts/tests/test-gate-slow-bucket-split.sh` -> `9 passed, 0 failed`. Deployed copy run directly: same case(a)/case(a') failures, `real discovered total (0)`, unrelated to `run-all.sh` content (grep for `run-all.sh`/`KNOWN_FAILURE`/`PASSED_SUITE` in the suite shows no reference). |
| `test-lint-unit-integration-boundary.sh` NEW failure | Pre-existing `suite-classification.data` gap for newly-added `test-solver-offload-*.sh` and `test-validate-load-generator.sh` suites, unrelated to `run-all.sh`. Identical 9 violations via both the source-store and deployed copies. | `bash agent-system/extensions/core/scripts/tests/test-lint-unit-integration-boundary.sh` and `bash .claude/scripts/tests/test-lint-unit-integration-boundary.sh` both report the same `9 violation(s) across 261 discovered suite(s)`, naming the same 9 `test-solver-offload-*`/`test-validate-load-generator.sh` suites in both runs. |
| `test-notification-matcher-parity.sh` NEW failure | Pre-existing deploy-mapping gap in an unrelated subsystem: the deployed tree is missing `.claude/merge-sources/settings-hooks.json` even though the source-store counterpart exists, unrelated to `run-all.sh`, `shell-script-testing.md`, or `index-entries.json`. | `bash .claude/scripts/tests/test-notification-matcher-parity.sh` -> `ERROR: expected file at .../merge-sources/settings-hooks.json`; `ls agent-system/extensions/core/merge-sources/settings-hooks.json` exists, `ls .claude/merge-sources/settings-hooks.json` does not. |

All four items are deferred to the once-per-invocation batch gate close per this dispatch's Batch
Gate Deferral directive and are out of this task's scope (fixing an unrelated suite's own defect
is not among this task's Non-Goals exceptions); nothing above is this task's to fix, and nothing
is left for a future dispatch of *this* task to pick up.

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh` exits 0.
      *(completed: 47/47 cases pass via both the source-store and deployed copies)*
- [x] A fixture roster row naming an all-green suite produces a stale-row report and exit 0; the
      same row with its suite narrowed out via `--only` produces no report. *(completed)*
- [x] A reason citing a non-resolving `specs/` path is reported, with an archive sibling named when
      one exists; a resolving path and a no-citation reason are both silent. *(completed)*
- [x] No new output line contains the literal token `[FAIL]`. *(completed: asserted both in the
      dedicated stale-row case and, scoped to STALE/DANGLING lines specifically, in the
      path-dimension case whose fixture deliberately includes a genuinely-failing suite)*
- [x] `jq empty` on `index-entries.json` succeeds and the recorded line count is accurate.
      *(completed: line_count 1646 matches `wc -l`)*
- [x] Post-redeploy scoped touched-path check exits 0. *(deviation: altered -- the real check
      exits 1 due to 1 EXPECTED + 3 NEW findings, all individually confirmed pre-existing and
      unrelated to this task; see Phase 4's `#### Reasoned Exclusions` table)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/tests/run-all.sh` (both checks)
- `agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh` (new cases)
- `agent-system/extensions/core/context/standards/shell-script-testing.md` (new subsection)
- `agent-system/extensions/core/index-entries.json` (regenerated line count)
- Regenerated deployed `.claude/` tree
- `specs/605_known_failures_roster_staleness_check/summaries/01_roster-staleness-check-summary.md`

## Rollback/Contingency

Each phase's edits are confined to declared source-store paths and are revertible by `git revert`
of that phase's own commit; the deployed tree is regenerated afterward by re-running
`deploy-headless.sh`. If a rollback of uncommitted work is genuinely required, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag -- never a bare precautionary snapshot. Because
both checks are report-only and touch no exit path, disabling them is a comment-out rather than a
structural revert.
