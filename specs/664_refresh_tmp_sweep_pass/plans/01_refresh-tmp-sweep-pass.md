# Implementation Plan: Task #664

- **Task**: 664 - Add a /tmp sweep pass to /refresh for dead scratchpad sessions and agent-test litter
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None declared. Live shared file territory with open task 586
  (`suite_gate_cost_standing_consumer`, `[PARTIAL]`) over the `` `__WHOLE_TREE__` `` claim only --
  see Risks. No dependency edge, by the user's explicit choice.
- **Research Inputs**: specs/664_refresh_tmp_sweep_pass/reports/01_refresh-tmp-sweep-research.md
- **Artifacts**: plans/01_refresh-tmp-sweep-pass.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `7f27a6b5c`

## Overview

`/refresh` gains two new age-threshold-gated sweeps over `/tmp`, implemented as one new standalone
script (`reap-tmp-sweep.sh`) with two subcommands, wired in as two new `skill-refresh/SKILL.md`
Steps rather than as new internal passes inside `claude-refresh.sh`. The first sweep reclaims dead
Claude Code scratchpad session directories under `/tmp/claude-$UID`, keyed on the recursive newest
content mtime and excluding the invoking session by its own `$CLAUDE_CODE_SESSION_ID`. The second
reclaims four pattern-allow-listed agent-test litter families directly under `/tmp` on its own
shorter threshold. Both report per-item path, age and size under `--dry-run`, and both are
documented into the two Pass Inventory tables that their own prose requires to agree row-for-row.

### Premise Re-Validation (carried-figure discipline)

Every trigger-class line the dispatch flagged was re-derived live against the starting commit
`7f27a6b5c` on 2026-12-01. Results stated explicitly, including where they only confirm:

| Carried claim | Verdict | Re-derived value |
|---|---|---|
| "SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/**`" | **CONFIRMED unchanged** | `.claude-extensions.json`'s `.extensions.core.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core` |
| "`/refresh` has eleven documented passes and none of them touches `/tmp` at all" | **FALSE -- corrected** | `claude-refresh.sh:2377-2493` already carries `run_tmp_fixture_pass`, sweeping `/tmp` for the `tmp.*` glob under `TMP_FIXTURE_REAP_MIN` (default 1440 min). `/refresh` already reaches `/tmp`; it just misses the scratchpad dirs and four of the five named litter families |
| "pattern-allow-listed, never wildcard-matched" (litter sweep requirement) | **CONFIRMED as a requirement, narrowed in scope** | `tmp.*` is dropped from the new allow-list because the existing pass already covers it with a live-reference safety check the new sweep would not duplicate |
| "`du -s` on a glob of 68k entries fails SILENTLY ... returns success-looking output" | **PARTIALLY CONFIRMED -- corrected** | `du -s /tmp/*` exits **126** with a loud bash stderr `Argument list too long`, not a success exit. The load-bearing half holds: nothing reaches stdout. The prescribed mitigation works at this scale -- `find -print0` piped to `du --files0-from=-` returned 1,459,804 KB over the four litter families |
| "/tmp held 32G across 68,871 entries"; "25G of that was `/tmp/claude-1000`"; "619 session dirs idle >=48h totalling 21G"; "a single 14.9G session dir"; "a stray 2.6G `/tmp/strip-test.json`" | **ALL MATERIALLY STALE** | `/tmp` top level now holds 64,614 entries; `/tmp/claude-1000` is **2.2G**, not 25G; there are **83 depth-2 session dirs in total**, not 619 idle ones; `/tmp/strip-test.json` **no longer exists**. An ad-hoc manual cleanup evidently landed between 2026-11-20 and now |
| Per-pattern counts (`skill-task-data.*.json` 20,573; `tmp.*` 19,825; `sf1-*-test-*` 10,308; `verify-touched-timings.*` 1,442; `lb-*` 493) | **ALL DRIFTED** | Live: `skill-task-data.*.json` 11,393; `tmp.*` 553; `sf1-*-test-*` 21,751 (bare `sf1-*` 40,188); `verify-touched-timings.*` 645; `lb-*` 80 |
| "44,347 entries created on a single day, so this litter regenerates within days" | **STRUCTURALLY CONFIRMED** | The four uncovered families still total **33,869 entries / ~1.4G**, and `sf1-*-test-*` has more than doubled since 2026-11-20 while the others shrank under manual cleanup -- regrowth is real |
| "the directory mtime updates spuriously and reads as fresh for a dir whose contents are months old" | **CONFIRMED, and the stated direction is the less dangerous one** | A live session dir measured a **10,496-second (2.9 h) divergence** in the opposite direction: dir mtime read *staler* than its newest content. Reaping on dir mtime can therefore delete a recently-written session, which is worse than merely sparing an old one. The recursive-max key is mandatory either way |

**No magnitude from the description is carried into any phase below.** Every figure a phase acts
on is one of the re-derived values above.

### Research Integration

The research report's structural findings are adopted wholesale and drive this plan: the already-
existing `run_tmp_fixture_pass` and its undocumented status; `$CLAUDE_CODE_SESSION_ID` as the
exclusion key (distinct from this agent system's own `sess_{timestamp}_{random}` ids, which never
appear in the directory tree); the `^-` project-slug plus `scratchpad`-presence pair of
discriminators; and the `find -printf` / batched `du --files0-from=-` techniques
`run_tmp_fixture_pass` already proves at this corpus's scale. Two of its predicates were
re-verified independently here rather than taken on its word: the `^-` name test excludes exactly
the two non-session depth-1 dirs present (`bash-edit-diff`, `negmod`) and admits all 30
slugified-path dirs, and the dir-mtime divergence reproduced at 2.9 h.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` supplied in this dispatch; no roadmap phases are included.

## Decisions

### D1. Placement: `/refresh`-only skill Steps backed by one new standalone script

The dispatch reserved this decision for the plan. **Committed: skill Steps**, not new internal
passes inside `claude-refresh.sh`. Reasoning, with the counter-case named rather than suppressed:

- **The decisive argument is about which placement actually deletes anything.**
  `claude-refresh.timer`'s shipped `ExecStart` always passes `--dry-run`, so an internal pass is
  *report-only* on the hourly cadence -- it never reclaims a byte. The internal passes that do
  delete are `--force`-gated (removal is irrecoverable, a ruling `run_tmp_fixture_pass` records
  for itself). So the script placement would buy hourly journal *reporting* plus cleanup only
  under an explicit `/refresh --force`. The skill-Step placement follows the age-threshold-only
  rows 6-9 gate, which deletes past threshold on a plain `/refresh`. For litter that regenerates
  daily, acting on every plain `/refresh` is worth strictly more than hourly reporting that never
  acts.
- It eliminates the **real-path** territory conflict with open task 586 outright. 586 is live in
  `claude-refresh.sh` and its matcher test, not merely declared there.
- It matches the rows 6-11 shape, which is already doubly precedented by standalone scripts
  (`task-lock.sh`, `reap-session-runtime-files.sh`) invoked from a Step.
- `claude-refresh.sh` is 2704 lines and growing from two directions at once.

**Counter-case, named**: the hourly journal visibility is genuinely lost, and
`run_tmp_fixture_pass` is the closest structural precedent for the litter sweep specifically.
Rejected because the lost visibility is report-only, and its techniques are copyable into a
standalone script without co-location. **Split placement rejected**: it would scatter one task's
rows across two different gate and cadence treatments in both Pass Inventory tables for no
cleanup gain.

### D2. One script, two subcommands

`reap-tmp-sweep.sh scratchpad-reap` and `reap-tmp-sweep.sh litter-reap`, each with `--dry-run`.
This is exactly `task-lock.sh`'s shape: one script backing two unrelated sweeps, two separate
Pass Inventory rows (7 and 9 today), two separate Steps (4 and 4.6). Shared helpers -- ownership
test, batched sizing, age arithmetic, per-item reporting -- live once.

### D3. Thresholds and their derivations

- `SCRATCHPAD_SESSION_REAP_MIN`, default **2880** (48 h). Derived from the incident that
  motivated the task, whose own staleness cut was 48 h, and set deliberately **longer** than
  `TMP_FIXTURE_REAP_MIN` (1440): a leaked test fixture is never wanted again, whereas a
  scratchpad may hold intermediate work from a session a user resumes the next morning.
- `TMP_LITTER_REAP_MIN`, default **360** (6 h). Derived from the longest plausible producer
  runtime: the full shell-suite battery measures ~508 s sequential / ~212 s at `--jobs 4`
  (`context/standards/shell-script-testing.md`'s "Suite runtime" section), so 6 h is roughly 36x
  the slowest observed run that could still be holding one of these paths open. Shorter than both
  the scratchpad threshold (as the task requires) and `TMP_FIXTURE_REAP_MIN`.

Both follow the established `<DOMAIN>_REAP_MIN="${<DOMAIN>_REAP_MIN:-<default>}"` convention and
neither collides with `TMP_FIXTURE_REAP_MIN`, which governs a different, pre-existing pass.

### D4. Litter allow-list: four families, explicitly enumerated

`skill-task-data.*.json`, `sf1-*-test-*`, `verify-touched-timings.*`, `lb-*`.

- **`tmp.*` is excluded.** Already swept by `run_tmp_fixture_pass` with a `/proc` cwd/fd
  live-reference check. A second, shorter-threshold, live-reference-unaware pass over the same
  glob could reap an entry the existing pass would have protected.
- **Bare `sf1-*` is excluded.** The dispatch's "`sf1-*-test-*` and siblings" is under-specified:
  the bare namespace spans 40,188 live entries across 20+ sub-prefixes belonging to an unrelated
  project's harness, most without `-test-` anywhere in the name, and some of which are live
  working directories. The narrow literal shape still reaches 21,751 of those 40,188 -- the
  majority of the yield at none of the risk. This is the "pattern-allow-listed, never
  wildcard-matched" instruction applied to the dispatch's own under-specified phrase. Widening it
  is a separate decision needing an explicit sibling list from the user, recorded here as a
  non-blocking follow-up, not guessed at.

### D5. Backfill the undocumented `run_tmp_fixture_pass` row

**Committed: yes.** Both tables' own prose claims to be "the single canonical list of every pass
`/refresh` runs" -- a claim false today. Since this task already edits both table files, the
backfill restores the claim at near-zero marginal cost. `run_tmp_fixture_pass` is inserted as
**row 6** (keeping the internal passes contiguous and in `main()` call order), existing rows 6-11
renumber to **7-12**, and the two new sweeps append as **rows 13-14**. The row-number
cross-references that must move with it are a measured, closed set of five lines confined to the
two table files themselves (`refresh.md:29-31`, `SKILL.md:9,25-26`); a repo-wide grep for `rows
1-5` / `remaining six` / `eleven passes` found no other consumer.

### D6. No `/proc` live-reference check on the scratchpad sweep

The task mandates only `$CLAUDE_CODE_SESSION_ID` self-exclusion plus the age threshold. At a 48 h
threshold, reusing or re-deriving `take_tmp_fixture_live_refs` would duplicate a non-trivial
`/proc` scan into a second script to protect against a case the threshold already covers by a
wide margin -- and every other age-threshold-only sweep in this codebase makes the same trade.
Excluded deliberately, recorded as a follow-up should a real incident ever justify it.

## Goals & Non-Goals

**Goals**:
- `/refresh` reclaims dead scratchpad session dirs under `/tmp/claude-$UID`, keyed on recursive
  newest content mtime, with the invoking session excluded by its own id.
- `/refresh` reclaims four enumerated agent-test litter families directly under `/tmp` on a
  shorter threshold.
- `--dry-run` previews both without deleting, reporting per-item path, age and size.
- Both threshold env vars exist with documented defaults and derivations.
- The placement decision is made and its reasoning recorded in this deliverable.
- Both Pass Inventory tables agree row-for-row on gate and destructiveness, with an honest
  hourly-cadence column, and the pre-existing undocumented pass is backfilled.

**Non-Goals**:
- Moving, extending or refactoring `run_tmp_fixture_pass`, or any other edit to
  `claude-refresh.sh` or `test-claude-refresh-matcher.sh`.
- Sweeping `tmp.*` or the bare `sf1-*` namespace (D4).
- A `/proc` live-reference check on the scratchpad sweep (D6).
- Giving either new sweep hourly-timer reach (D1).
- Recursing into `/tmp` below depth 1, or into `/tmp/claude-$UID` below the session-dir level for
  anything other than computing the recursive mtime maximum.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A session dir is reaped while its session is idle-but-resumable (only the *invoking* session is id-excluded) | H | L | 48 h default threshold, 48x any plausible idle window for a session in active use; the same accepted trade every age-threshold-only sweep here already makes; documented explicitly in both owning subsections |
| A depth-2 dir that is not a session dir (`bash-edit-diff`'s children) is treated as one | H | L | Both discriminators required together, not either alone: depth-1 name must match `^-`, depth-2 dir must contain `scratchpad`. Verified live -- `^-` excludes exactly `bash-edit-diff` and `negmod` of 32 depth-1 dirs |
| The `du`/`find` argument-list hazard recurs at 64k entries | M | M | Never a bare glob: `find -maxdepth 1 -name <pattern> -print0` piped to `du --files0-from=-`, the technique `run_tmp_fixture_pass` already proves, re-verified here at 33,869 entries |
| A whole-day `-mtime` truncation silently spares a 30-hour-old entry | M | M | Epoch arithmetic only: `find -printf '%T@'` compared against an integer-second cut computed from the minute threshold. No `-mtime` or `-mmin` day-granularity form anywhere in either sweep |
| The two Pass Inventory tables drift apart during the renumbering | M | M | The tables land in two different phases (3 and 4), and Phase 4's verification is an explicit row-for-row diff of the two tables' gate and destructiveness columns against each other, not a read-through of one |
| `__WHOLE_TREE__` in Phase 5 produces an exact-match `file_scope` overlap with task 586, which also declares it | L | H (certain) | This is the correct detection signal, not a false positive: both tasks regenerate the whole deployed tree and must not run concurrently. Declared honestly so `orchestrate-batch-admit.sh` serializes them. The placement decision (D1) removes the *real-path* overlap, which is the one that could corrupt work |
| A sibling dispatch's edits land in a shared file mid-run (one sibling, task 390, is scheduled this cycle) | M | M | 390's declared scope (`cross-repo-task-migration.md`, `state.json`, `TODO.md`) is disjoint from every path below except the two `specs/` bookkeeping files. Per the dispatch's territory contract: re-read before editing, stage only this task's own hunks, never `git-snapshot.sh` in reverting mode |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

A strict chain: each phase's deliverable is the next one's input (the script's helpers before its
second subcommand; both subcommands before the Steps that invoke them; the Steps before the
documentation that points at them by number; everything before the redeploy). No two phases can
run in parallel.

---

### Phase 1: Scratchpad-session sweep and its test harness [COMPLETED]

**Goal**: `reap-tmp-sweep.sh scratchpad-reap` exists, correctly identifies dead session dirs by
recursive newest content mtime, excludes the invoking session by id, and is covered by a new
fixture-driven suite that is registered and discovered.

**Tasks**:
- [x] Create `agent-system/extensions/core/scripts/reap-tmp-sweep.sh` with the header-comment
      shape `reap-session-runtime-files.sh` establishes: purpose, what is swept, the staleness
      criterion, each threshold with its derivation stated inline, usage, and exit codes.
      *(completed)*
- [x] Implement the shared helpers: a root resolver honouring an overridable
      `TMP_SWEEP_CLAUDE_ROOT` (defaulting to `/tmp/claude-$(id -u)`) so the suite can point at a
      synthetic fixture and never the real `/tmp`; an ownership test against the current UID; an
      epoch-second age cut computed from a minute threshold; and a batched sizer that pipes
      `find -print0` into `du --files0-from=-`. *(completed)*
- [x] Implement `scratchpad-reap`: enumerate depth-1 dirs whose basename matches `^-`; within
      each, enumerate depth-1 children that contain a `scratchpad` subdirectory; compute each
      candidate's staleness key as the **maximum** `find -printf '%T@'` over the whole subtree;
      skip the candidate whose basename equals `$CLAUDE_CODE_SESSION_ID`, treating an unset or
      empty value as "nothing to exclude" rather than an error. *(completed)*
- [x] Implement the three-mode output contract: `--dry-run` reports per-item path, age in minutes
      and size without deleting; the no-flag path reports the same detail and then deletes past
      threshold (the age-threshold-only rows 6-9 gate, not a `--force` gate); exit 0 whether or
      not anything qualified. *(completed)*
- [x] Add `SCRATCHPAD_SESSION_REAP_MIN="${SCRATCHPAD_SESSION_REAP_MIN:-2880}"` with its
      derivation (D3) in the header. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-reap-tmp-sweep.sh` using the
      repository's common test harness and its subject-resolution helper, against a synthetic
      `TMP_SWEEP_CLAUDE_ROOT` built with `mktemp -d` -- never the real `/tmp`. *(completed)*
- [x] Assert each candidacy gate independently: a `^-`-named depth-1 dir is admitted and a
      non-`^-` one (the `bash-edit-diff` shape) is not; a depth-2 dir lacking `scratchpad` is not
      a candidate; a dir whose own mtime is old but whose *descendant* content is fresh is
      **spared** (the 2.9 h divergence case, driven in the dangerous direction); a dir past
      threshold is reaped; and the dir named by `$CLAUDE_CODE_SESSION_ID` is spared even when past
      threshold. Include the non-vacuousness check: drive each gate's opposite direction and
      confirm it trips. *(completed: 21 assertions, all PASS)*
- [x] Assert `--dry-run` deletes nothing, via a before/after `find` manifest of the fixture root
      that must be byte-identical. *(completed)*
- [x] Add the suite's row to `agent-system/extensions/core/scripts/tests/suite-classification.data`.
      *(completed)*
- [x] Run `bash .claude/scripts/lint/lint-shellcheck.sh` and resolve any finding in the two new
      files. *(completed: 0 findings)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that `lint-unit-integration-boundary.sh`'s discovered-suite
corpus is **225** suites with **0** violations, measured at the starting commit `7f27a6b5c` by this
plan's own authoring pass, and that adding one suite plus one classification row keeps it at 0
violations over 226. Confirm by running the lint before and after the edit; a non-zero violation
count on the first run means the baseline moved and the criterion below must be re-phrased
baseline-relative before proceeding.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's three paths resolves `test-central-log-lib.sh`,
`test-lint-unit-integration-boundary.sh`, `test-run-all-selection.sh` and
`test-specs-artifact-corpus.sh` (measured as one whole-set invocation at plan time; the output is
mixed, so the real suites are named and the accompanying sentinel is not claimed as a suite),
which together with the new suite run directly covers a self-contained new script with no
cross-module signature surface.

**Files to modify**:
- `agent-system/extensions/core/scripts/reap-tmp-sweep.sh` - new: the shared helpers plus the
  scratchpad-reap subcommand
- `agent-system/extensions/core/scripts/tests/test-reap-tmp-sweep.sh` - new: fixture-driven suite
  for the above
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one new row for the new
  suite; confirmed present at authoring time, and the lint that consumes it fails loudly on an
  unclassified suite, so a missing row cannot pass silently

**Verification**:
- `bash .claude/scripts/tests/test-reap-tmp-sweep.sh` exits 0 with every assertion passing,
  including both directions of each candidacy gate.
- `bash .claude/scripts/lint/lint-unit-integration-boundary.sh` reports 0 violations across 226
  discovered suites (baseline-relative to the measured 0 across 225 at `7f27a6b5c`).
- `bash .claude/scripts/lint/lint-shellcheck.sh` reports no new finding relative to its own
  starting-commit output.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's three paths
  appended explicitly as `PATH...` arguments exits 0 -- never the no-argument form, whose default
  derivation on a shared tree is every sibling's edits too.
- **Deferred by name**: the deployed-vs-source drift gates (`verify-deploy.sh --only-gate 3`,
  doc-lint / `check-extension-docs.sh`, plus gates 5 and 13, identified from
  `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are
  **deferred to Phase 5**, the redeploy phase. Gate 3 is green at `7f27a6b5c` (measured: exit 0,
  all extensions PASS), and this phase's own new, undeployed script turns its Rule Q
  (undeclared-script) and Rule F (deployed-vs-source content drift) checks red by design. No
  absolute clean pass on those gates is asserted before Phase 5 runs.

---

### Phase 2: Agent-test litter sweep [COMPLETED]

**Goal**: `reap-tmp-sweep.sh litter-reap` exists, matches exactly the four enumerated families
directly under `/tmp` on its own shorter threshold, and is covered by new cases in the same suite.

**Tasks**:
- [x] Implement `litter-reap` in `reap-tmp-sweep.sh`: a literal, enumerated allow-list array of
      the four patterns from D4, matched with `find -maxdepth 1 -mindepth 1 -name <pattern>` per
      entry -- never a single combined wildcard, never a bare `sf1-*`, never `tmp.*`. Reuse the
      Phase 1 helpers for ownership, the epoch age cut, batched sizing and per-item reporting.
      *(completed)*
- [x] Honour an overridable `TMP_SWEEP_LITTER_ROOT` (defaulting to `/tmp`) so the suite points at
      a synthetic fixture root, mirroring the Phase 1 root override. *(completed)*
- [x] Add `TMP_LITTER_REAP_MIN="${TMP_LITTER_REAP_MIN:-360}"` with its derivation (D3) in the
      header, stating explicitly that it is shorter than both `SCRATCHPAD_SESSION_REAP_MIN` and
      `TMP_FIXTURE_REAP_MIN`, and why. *(completed)*
- [x] Record inline, in a header comment, that `tmp.*` is deliberately **not** in the allow-list
      because `claude-refresh.sh`'s `run_tmp_fixture_pass` already sweeps it with a `/proc`
      live-reference check this sweep does not duplicate -- so a future reader cannot mistake the
      omission for an oversight and "fix" it. *(completed)*
- [x] De-duplicate across patterns before reaping, so no path is reported or deleted twice.
      *(completed: `seen_path` associative-array guard)*
- [x] Extend `test-reap-tmp-sweep.sh`: assert each of the four patterns matches its own fixture
      entry past threshold; assert a fresh entry of each shape is spared; and assert
      non-vacuously that a planted `tmp.NNNN` entry and a planted `sf1-plugin-xyz` entry (a live
      sibling shape with no `-test-` substring) are both **left untouched** past threshold.
      *(completed)*
- [x] Assert `--dry-run` for this subcommand deletes nothing, by the same before/after fixture
      manifest. *(completed)*
- [x] Re-run `bash .claude/scripts/lint/lint-shellcheck.sh` on the changed files. *(completed: 0
      findings)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that the four allow-listed families are the ones
genuinely uncovered, and that the narrow `sf1-*-test-*` shape reaches the majority of its
namespace's yield -- measured live at plan time as 21,751 of 40,188 bare `sf1-*` entries, with the
other three families at 11,393 / 645 / 80 and `tmp.*` at 553. These figures drift daily and are
load-bearing only for the *shape* decision, never as a target. Confirm the shape decision still
holds by re-running the per-pattern `find -maxdepth 1 -name <pattern> | wc -l` census before
implementing; if bare `sf1-*` has collapsed to near-parity with `sf1-*-test-*`, D4's narrowing
has lost its rationale and should be revisited rather than silently kept.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two paths returns `__FULL_SWEEP__` as its entire output (measured as one whole-set
invocation at plan time -- both paths are new files with no suite mapped at the starting commit),
so no pre-existing suite covers them and none is claimed; the covering checks are the suite this
task itself authors, run directly, plus `lint-shellcheck.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/reap-tmp-sweep.sh` - add the `litter-reap` subcommand, its
  threshold, and the allow-list rationale comment
- `agent-system/extensions/core/scripts/tests/test-reap-tmp-sweep.sh` - add the litter-sweep
  cases, including the two must-be-spared negative cases

**Verification**:
- `bash .claude/scripts/tests/test-reap-tmp-sweep.sh` exits 0 with every assertion passing,
  including the `tmp.*` and `sf1-plugin-*` must-be-spared cases.
- `bash .claude/scripts/lint/lint-shellcheck.sh` reports no new finding relative to its own
  starting-commit output.
- A manual `--dry-run` against the real `/tmp` prints per-item path, age in minutes and size for
  each of the four families and deletes nothing, confirmed by an entry count taken immediately
  before and after.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's two paths
  appended explicitly as `PATH...` arguments exits 0 (an `OWED-NOT-PAID` classification for an
  unmapped path is the expected, correct outcome here, not a failure).
- **Deferred by name**: the deployed-vs-source drift gates (3, 5, 13) remain **deferred to Phase
  5** for the same reason stated in Phase 1.

---

### Phase 3: Register the script and wire both sweeps into skill-refresh [COMPLETED]

**Goal**: the script is declared so the deploy reaches it, and `/refresh` actually invokes both
subcommands, with `SKILL.md`'s own Pass Inventory table and intro made correct in the same phase.

**Tasks**:
- [x] Add `reap-tmp-sweep.sh` and `tests/test-reap-tmp-sweep.sh` to
      `agent-system/extensions/core/manifest.json`'s `provides.scripts`, in the existing
      alphabetical position of each list. *(completed; confirmed by `sync-manifest-scripts.sh
      --check`: core 477 on disk, 477 declared, 0 missing, 0 absent)*
- [x] Add `### Step 4.7: Reap Dead Scratchpad Session Directories` to
      `skills/skill-refresh/SKILL.md`, following Step 4.5/4.6's shape exactly: the `X.N`
      numbering so Steps 5-7 keep their numbers, reuse of the `dry_run` boolean parsed in Step 1,
      a `--dry-run` passthrough branch, and the explicit "echo this script's output verbatim
      rather than summarizing it away" instruction that Steps 4, 4.5 and 4.6 all carry.
      *(completed)*
- [x] Add `### Step 4.8: Reap Agent-Test Litter Under /tmp` in the same shape, invoking
      `litter-reap`. *(completed)*
- [x] State in both Step bodies that the cleanup runs only on explicit `/refresh` invocation,
      never on the hourly `claude-refresh.timer` cadence, and name each sweep's threshold env var.
      *(completed)*
- [x] Update `SKILL.md`'s Pass Inventory table per D5: insert `run_tmp_fixture_pass` as row 6,
      renumber existing rows 6-11 to 7-12, and append rows 13 and 14 for the two new sweeps with
      their gate (`age-threshold-only`, each naming its own env var and default), destructiveness
      (`Yes`), and hourly cadence (`No (/refresh-only)`). *(completed: 14 rows total)*
- [x] Update `SKILL.md`'s intro count and its table preamble to match: "eleven distinct passes"
      becomes fourteen, "`claude-refresh.sh`'s five internal passes (rows 1-5)" becomes six
      internal passes (rows 1-6), and "the remaining six are `/refresh`-only" becomes eight. Add
      the two new sweeps to the numbered area list in the intro. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that the row-number cross-references needing to move with
the D5 renumbering are a closed set of five lines confined to the two table files
(`commands/refresh.md:29-31`, `skills/skill-refresh/SKILL.md:9,25-26`), measured at plan time by a
repo-wide grep over `agent-system/**` for `rows 1-5` / `Row 5 is` / `remaining six` / `eleven
passes` / `eleven distinct` / `rows 6-11`. Three of the five sit in `SKILL.md` and are this
phase's to fix; the other two sit in `refresh.md` and belong to Phase 4, which declares that file.
Confirm by re-running that grep before editing; a hit in any third file is a consumer this plan
did not account for, and the correct response is to report it rather than silently edit a file
this phase does not declare.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's two paths appended explicitly covers the edit, and `interface` rather than `local` is the
cheapest tier that reaches it because the manifest entry changes what the deploy exposes to every
consumer of `provides.scripts` -- a declaration whose dependents span files beyond the two edited
here, which a single-module check would not observe.

**Files to modify**:
- `agent-system/extensions/core/manifest.json` - two new `provides.scripts` entries
- `agent-system/extensions/core/skills/skill-refresh/SKILL.md` - two new Steps (4.7, 4.8), the
  Pass Inventory table renumbering plus three new rows, and the intro/preamble counts; confirmed
  present at authoring time with its table at rows 1-11

**Verification**:
- `bash .claude/scripts/tests/test-manifest-scripts-sync.sh` exits 0.
- `bash .claude/scripts/tests/test-skill-base-lifecycle.sh` exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's two paths
  appended explicitly as `PATH...` arguments exits 0.
- `SKILL.md`'s table has 14 rows, rows 1-6 are exactly `main()`'s six pass functions in call
  order, and the intro's three counts (fourteen total, six internal, eight `/refresh`-only) are
  internally consistent with the table -- checked by reading the rendered table, since no lint
  covers it.
- `bash .claude/scripts/check-task-references.sh --quiet agent-system/` exits 0 (absolute: it
  exits 0 at `7f27a6b5c`).
- **Deferred by name**: the deployed-vs-source drift gates (3, 5, 13) remain **deferred to Phase
  5**. This phase's manifest entry names a script with no deployed copy yet, which is precisely
  what Rule F detects; asserting a clean gate 3 here would be asserting something this phase
  cannot make true.

---

### Phase 4: Documentation coupling -- refresh.md and the systemd cadence comment [COMPLETED]

**Goal**: `commands/refresh.md` carries the same fourteen-row inventory, two new owning
subsections describing the sweeps in full, and an honest hourly-cadence column; the systemd unit's
pass-count comment stops contradicting the script.

**Tasks**:
- [x] Apply the identical D5 renumbering to `commands/refresh.md`'s Pass Inventory table: insert
      `run_tmp_fixture_pass` as row 6, renumber 6-11 to 7-12, append rows 13-14. Every gate and
      destructiveness cell must read identically to `SKILL.md`'s corresponding cell. *(completed:
      verified by field-by-field extraction across all 14 rows -- Gate/Destructive/Hourly columns
      agree exactly)*
- [x] Update the table preamble at `refresh.md:29-31` to match: rows 1-6 internal, the remaining
      eight `/refresh`-only, and re-check whether the "Row 5 is the only one of those five whose
      destructive action is not gated by `--force`" sentence still holds once row 6 is a
      `--force`-gated internal pass (it does -- `run_tmp_fixture_pass` is `--force`-gated -- so
      the sentence becomes "of those six"). *(completed; re-confirmed live against
      claude-refresh.sh at edit time: still FORCE-gated)*
- [x] Add `### Leaked Test Fixtures Under /tmp` as the owning subsection for the backfilled row 6,
      describing `run_tmp_fixture_pass`'s existing behavior: the `tmp.*` glob, the
      `/proc` cwd/fd live-reference exclusion, `TMP_FIXTURE_REAP_MIN`'s 1440-minute default, and
      its `--force` gate. *(completed)*
- [x] Add `### Dead Scratchpad Session Directories` as the owning subsection for row 13: the
      `/tmp/claude-$UID` layout, both discriminators (`^-` depth-1 name and `scratchpad`
      presence) and why either alone is insufficient, the recursive newest-content-mtime staleness
      key and why the dir's own mtime is wrong for this, the `$CLAUDE_CODE_SESSION_ID` exclusion
      (and that an unset value means nothing to exclude, which is the systemd case),
      `SCRATCHPAD_SESSION_REAP_MIN`'s default and derivation, and the explicit statement of the
      idle-but-resumable trade from the Risks table. *(completed)*
- [x] Add `### Agent-Test Litter Under /tmp` as the owning subsection for row 14: the four
      enumerated patterns, that the list is an allow-list and never a wildcard,
      `TMP_LITTER_REAP_MIN`'s default and derivation, and that `tmp.*` is deliberately excluded
      because row 6 already covers it with a live-reference check. *(completed)*
- [x] Update `refresh.md`'s Options table so the `--dry-run` and `--force` cells name the two new
      sweeps among the age-threshold-only passes unaffected by `--force`. *(completed)*
- [x] Correct `agent-system/extensions/core/systemd/claude-refresh.service`'s "New-passes ruling"
      comment (lines 29-30 and its continuation at 67): `main()` calls **six** pass functions, not
      five. State that the two new `/tmp` sweeps are skill Steps, so the ruling still holds
      unmodified for this unit -- the timer's reach is unchanged. *(completed)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the tables reach **14 rows** and that `refresh.md`'s "Row
5 is the only one of those five whose destructive action is not gated by `--force`" sentence
survives the renumbering as "of those six" -- which holds only if `run_tmp_fixture_pass` is
genuinely `--force`-gated. That was read at plan time from `claude-refresh.sh`'s own FORCE-gated
three-mode contract, but it is a claim about a file this plan deliberately does not touch and that
open task 586 is actively editing. Confirm by re-reading `run_tmp_fixture_pass`'s gate immediately
before writing the sentence; if 586 has changed that gate, the sentence must be re-derived from
the live code rather than from this plan.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two paths returns `__FULL_SWEEP__` as its entire output (measured as one whole-set
invocation at plan time), so no suite covers either file; both are source-store non-`specs/**`
prose, whose covering check is the sub-case (b) gate subset narrowed to the one gate this phase
can actually discharge -- `--only-gate 4` -- plus the `prose` row's diff read-through confirming
every changed hunk is markdown or a shell comment.

**Files to modify**:
- `agent-system/extensions/core/commands/refresh.md` - the Pass Inventory renumbering plus three
  new rows, the preamble counts, three new owning subsections, and the Options table cells;
  confirmed present at authoring time with its table at rows 1-11
- `agent-system/extensions/core/systemd/claude-refresh.service` - correct the five-pass count in
  the "New-passes ruling" comment; confirmed present at authoring time with that comment at lines
  29-30 and 67

**Verification**:
- The two Pass Inventory tables agree **row-for-row** on the `Gate`, `Destructive` and `Hourly
  cadence` columns for all 14 rows -- checked by extracting both tables and diffing those three
  columns field by field, not by reading one and assuming the other. This is the task's own
  stated defect condition, so it is checked mechanically rather than by eye.
- Every one of the 14 rows in each table names an owning subsection or Step that exists in that
  same file, confirmed by resolving each pointer.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 with gate 4 reporting no finding (absolute: `check-task-references.sh --quiet
  agent-system/` exits 0 at `7f27a6b5c`). Gate 3 is deliberately **not** named in this invocation
  -- see the deferral below.
- Diff read-through confirms every changed hunk lies inside markdown prose, a markdown table cell,
  or a shell comment, with no executable surface touched.
- No file carries record-versioning language: the two edited deliverables state the current design
  only, with no "v2", "supersedes", "no longer", "previously" or "formerly" framing about their own
  earlier drafts. Checked by reading both diffs; `scripts/lib/record-version-patterns.sh` is the
  mechanical source of truth but no repo-wide lint consuming it exists yet.
- **Deferred by name**: the deployed-vs-source drift gates (3, 5, 13) are **deferred to Phase 5**.
  Phases 1-3 have by now committed correct-but-undeployed source-store edits, which is exactly the
  content drift Rule F reports; an absolute clean pass on gate 3 is not assertable until the
  redeploy runs.

---

### Phase 5: Redeploy and end-to-end verification [COMPLETED]

**Goal**: the source-store changes reach the deployed tree, `/refresh` demonstrably runs both new
sweeps end to end, and the previously deferred drift gates are discharged.

**Tasks**:
- [x] Re-read the working tree and confirm every prior phase's files are committed before
      deploying -- a deploy regenerates the whole tree and must not race an uncommitted edit. If a
      foreign commit or foreign uncommitted modification is present, check `git log` to confirm it
      is not this task's own work, then STOP and report rather than proceeding or dismissing it.
      Sibling task 390 is scheduled this same cycle. *(completed: git status showed only foreign,
      disjoint sibling-task bookkeeping -- specs/481.../.return-meta.json,
      specs/718.../, specs/730.../, two milestone handoff files, tmp/ -- none overlapping this
      task's declared scope; task 390 was already merged to master before this dispatch started,
      confirmed via `git log`)*
- [x] Run the redeploy with the bounded-wait idiom: `timeout 540 bash
      agent-system/extensions/core/scripts/deploy-headless.sh` under a Bash-tool timeout of
      600000 ms (`context/patterns/external-process-wait.md` Rule 1). *(completed: first run hit
      a self-caused gate-27 false positive from a header-comment literal substring match, fixed
      by rewording the comment; second run landed clean: RESULT=landed_verify_clean, 42
      checks, 0 failures)*
- [x] Derive the actual list of files this task changed from its own commits, then confirm each
      one's deployed copy is byte-identical to its source-store original via `cmp` -- working from
      the derived list, not from the count in this phase's Scope Hypothesis. *(completed: 7
      source-store files derived via `git log --name-only`, all 7 confirmed byte-identical via
      `cmp`: refresh.md, manifest.json, reap-tmp-sweep.sh, suite-classification.data,
      test-reap-tmp-sweep.sh, SKILL.md, claude-refresh.service)*
- [x] Commit any `index-entries.json` reconciliation the deploy produced, scoped to that file
      alone. *(completed: no-op -- `git status --porcelain` on index-entries.json was empty,
      the expected no-diff case)*
- [x] Run `bash .claude/scripts/reap-tmp-sweep.sh scratchpad-reap --dry-run` and
      `bash .claude/scripts/reap-tmp-sweep.sh litter-reap --dry-run` from the deployed tree,
      confirming each prints per-item path, age and size and deletes nothing. *(completed: both
      ran from `.claude/scripts/`; scratchpad-reap correctly excluded the invoking session and
      found 0 stale candidates among 53 scanned; litter-reap reported 12947 per-item candidates;
      `/tmp` entry count was unchanged before/after, 73237 -> 73237)*
- [x] Walk `skill-refresh/SKILL.md`'s Steps 4.7 and 4.8 as written and confirm each resolves to a
      deployed script path that exists and runs, so the Step bodies are not pointing at a path the
      deploy did not produce. *(completed: both Steps invoke `.claude/scripts/reap-tmp-sweep.sh`,
      confirmed present and executable in the deployed tree)*
- [x] Record the issue-log entries this dispatch accrued across all five phases, and attest
      explicitly in the summary if nothing arose. *(completed: 3 non-blocking issues recorded --
      a flaky-test observation in Phase 1's verify-touched.sh full-sweep, a pre-existing
      row-order inconsistency observation in Phase 3, and this phase's self-caused gate-27 false
      positive and its fix; 0 wins recorded separately, folded into the summary instead)*

**Timing**: 0.75 hours

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that **six** source-store files were edited or created
across Phases 1-4 (the two new script files, `suite-classification.data`, `manifest.json`,
`SKILL.md`, `refresh.md`) plus `claude-refresh.service`, making seven whose deployed copies must
be confirmed byte-identical -- a count derived from this plan's own `Files to modify` blocks, not
measured against the world. Confirm by deriving the actual list from this task's own commits
(`git log --name-only` scoped to this task's commits) rather than from this sentence, and `cmp`
whatever that list actually contains; a phase that was partially completed or that picked up an
unplanned file would make the literal "six" wrong while the obligation (confirm every file this
task actually changed) stays the same.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, an implicit scope
  claim over it that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - the `line_count` reconciliation the deploy
  produces, if any indexed file's count moved; confirmed present at authoring time. If the deploy
  produces no diff here (because a sibling's own deploy already landed a reconciled file), that is
  the expected no-op, not a missed step

**Verification**:
- **In-dispatch obligation (scoped)**: `bash .claude/scripts/verify-touched.sh` with this phase's
  own touched paths appended explicitly as `PATH...` arguments -- never the no-argument form,
  whose default derivation under a multi-task batch on one shared tree is every sibling's edits
  too, not this phase's.
- **Deferral statement**: the complete gate set is **deferred to the orchestration close** -- the
  once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`) -- and is not
  independently invoked as this phase's own criterion. It is owed, not forgiven. Under a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- `deploy-headless.sh` reports a clean verify: **no new finding relative to the pre-deploy
  baseline the script itself captures**. Phrased baseline-relative deliberately -- the script's own
  pre/post baseline mechanism is the sanctioned comparison for a gate whose scope far exceeds this
  phase's edit scope, and a pre-existing standing finding must not be charged to this work.
- The drift gates deferred from Phases 1-4 are discharged here:
  `bash .claude/scripts/check-extension-docs.sh` exits 0 with every extension PASS (absolute: that
  is its measured result at `7f27a6b5c`, so the task is accountable for returning it to green, not
  merely to a baseline).
- `bash .claude/scripts/tests/test-reap-tmp-sweep.sh` exits 0 from the deployed tree.
- Both `--dry-run` invocations print per-item detail and leave the `/tmp` entry count unchanged,
  confirmed by a count taken immediately before and after each.

---

## Testing & Validation

- [ ] Every candidacy gate of the scratchpad sweep is asserted independently, in both directions,
      against a synthetic fixture root -- never the real `/tmp`.
- [ ] The dir-mtime-vs-recursive-mtime divergence is driven in the dangerous direction (old dir
      mtime, fresh descendant content) and the candidate is spared.
- [ ] The invoking session's own dir is spared past threshold; an unset `$CLAUDE_CODE_SESSION_ID`
      excludes nothing and does not error.
- [ ] All four litter patterns match past threshold and are spared fresh.
- [ ] A planted `tmp.NNNN` entry and a planted `sf1-plugin-*` entry are both left untouched past
      threshold -- the two negative cases that prove the allow-list is an allow-list.
- [ ] `--dry-run` deletes nothing, proven by a byte-identical before/after fixture manifest for
      each subcommand.
- [ ] No `-mtime` or day-granularity comparison appears anywhere in either sweep.
- [ ] No bare `du` glob appears anywhere; sizing goes through `find -print0` into
      `du --files0-from=-`.
- [ ] The two Pass Inventory tables agree row-for-row on gate and destructiveness across all 14
      rows, checked by field-by-field extraction rather than by reading one table.
- [ ] Both threshold env vars are documented with their defaults and derivations in the script
      header and in both documentation files.
- [ ] `lint-unit-integration-boundary.sh` reports 0 violations over 226 suites.
- [ ] `check-extension-docs.sh` is green after the Phase 5 redeploy.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/reap-tmp-sweep.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-reap-tmp-sweep.sh` (new)
- `agent-system/extensions/core/scripts/tests/suite-classification.data` (one row)
- `agent-system/extensions/core/manifest.json` (two `provides.scripts` entries)
- `agent-system/extensions/core/skills/skill-refresh/SKILL.md` (Steps 4.7-4.8, 14-row table,
  intro counts)
- `agent-system/extensions/core/commands/refresh.md` (14-row table, three new owning subsections,
  Options cells)
- `agent-system/extensions/core/systemd/claude-refresh.service` (corrected pass count)
- `specs/664_refresh_tmp_sweep_pass/summaries/01_refresh-tmp-sweep-pass-summary.md` (at completion)
- Two recorded non-blocking follow-ups: widening the `sf1-` allow-list given an explicit sibling
  list from the user (D4), and a `/proc` live-reference check on the scratchpad sweep should an
  incident justify it (D6).

## Rollback/Contingency

Every phase commits per green sub-step, so rollback is per-commit `git revert` of this task's own
commits -- never a destructive working-tree operation while uncommitted sibling work may be
present on the shared tree.

- **Phases 1-2 (new files only)**: reverting the commits removes two files that nothing yet
  invokes. No deployed behavior changes, because the script is not in `provides.scripts` until
  Phase 3.
- **Phase 3 (the wiring)**: this is the first phase whose revert matters to a running `/refresh`.
  Reverting the `manifest.json` and `SKILL.md` commits returns `/refresh` to its eleven-pass
  behavior; a redeploy is then required for the deployed tree to match.
- **Phases 4-5 (docs and redeploy)**: documentation-only revert, plus a re-run of
  `deploy-headless.sh` to bring the deployed tree back into agreement with the reverted source
  store. A reverted source store with a stale deployed tree is itself a gate-3 failure, so the
  redeploy is part of the rollback, not optional cleanup.
- **If a defensive checkpoint is wanted before Phase 5's redeploy**, use
  `bash .claude/scripts/git-snapshot.sh 664 --no-revert` -- never the default reverting form,
  which is reserved for a genuine rollback and is explicitly barred while a sibling dispatch is
  live on this tree.
- **If the scratchpad sweep is found to have reaped a wanted session dir**, the data is
  unrecoverable: that is the recall-for-safety trade this plan accepts, and the contingency is to
  raise `SCRATCHPAD_SESSION_REAP_MIN` in the environment (no code change needed) and revisit D6's
  excluded `/proc` live-reference check.
