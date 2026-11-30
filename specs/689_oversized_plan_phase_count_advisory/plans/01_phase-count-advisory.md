# Implementation Plan: Oversized Plan Phase-Count Advisory

- **Task**: 689 - Oversized plan phase-count advisory in pre-dispatch review
- **Status**: [IMPLEMENTING]
- **Effort**: 2.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/689_oversized_plan_phase_count_advisory/reports/01_phase_count_advisory.md
- **Artifacts**: plans/01_phase-count-advisory.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: e7c2d8f20

## Overview

Add one new report-only advisory class (Class K) to
`agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`: for each admitted
candidate that already has a plan artifact, resolve that candidate's newest plan file, count its
conforming `### Phase N:` headings, and warn when the count exceeds a declared threshold of 10,
naming the task, the count, and `/task --expand` as the remedy. The class reuses the existing
`scripts/lib/phase-heading-patterns.sh` primitives and copies `orchestrate-cycle-plan.sh`'s
`cycle_budget_advisory` block as its structural reference (whole-file conformance gate before any
filtered count, suppress-never-block on a non-conforming hit), but stays wholly independent of the
cycle-budget pool — it is an admission-time structural statement about the plan itself, not a
statement about this run's remaining budget. Work lands in the source store and is published by a
closing `deploy-headless.sh` redeploy.

### Research Integration

The research report settles four questions this plan builds on directly:

- **Site and lettering**: the script already carries Classes A-J, each printing an explicit
  "0 findings" negative (its own stated "never silent" design). K is the next free letter, and
  Class K must follow the same negative-printing convention rather than omitting a section.
- **Threshold needs no fresh measurement**: `docs/architecture/orchestrate-state-machine.md`'s
  "MAX_CYCLES Enforcement" section already documents the 127-task sample this signal needs —
  verified live at this plan's authoring (that file, lines 301-317): 117 of 127 (92%) of implement
  dispatches closed their entire plan in one dispatch, with observed single-dispatch totals
  running as high as 10, and the text names the 10/11 boundary explicitly ("a 10-phase plan
  against a fresh 5-cycle budget does not fire; an 11-phase plan does"). The declared constant is
  therefore 10 (fire at 11+), citing that section rather than restating its numbers.
- **Not a duplicate of `cycle_budget_advisory`**: that mechanism answers the mid-run,
  budget-dependent question, only for implement-phase candidates, inside
  `orchestrate-cycle-plan.sh`. Class K answers the admission-time, budget-independent question,
  once per invocation, for any candidate with a plan on disk. Keeping them separate is a
  correctness requirement, not a stylistic preference.
- **Reusable primitives and fixture precedent**: `PHASE_HEADING_ERE`,
  `has_nonconforming_phase_headings`, `warn_nonconforming`, and `task_lookup_dir` all already
  exist; `test-orchestrate-cycle-plan.sh`'s Group 36 is the fixture-plan-file template, and
  `test-orchestrate-predispatch-review.sh`'s `setup_sandbox`/`write_state`/`run_sut` harness is
  the host.

### Premise Re-Validation

Both lines the dispatch file extracted under Carried-Figure Discipline were re-checked against
live state at this plan's authoring. Result in each case: **confirmed, description unchanged**.

- *Source store is the edit target.* `jq -r '.extensions.core.source_dir' .claude-extensions.json`
  returns `/home/benjamin/.config/nvim/agent-system/extensions/core`; the target script exists
  there at 951 lines. The dispatch's own `<deploy-freshness-context>` independently reports the
  deployed `.claude/` tree stale for the `core` extension, corroborating that the source store is
  the only correct write target and that a closing redeploy is required.
- *The deliverable's shape.* Verified reachable as specified: the script documents nine advisory
  classes A-J in its header (letter K free), is report-only on its default path with `exit 0`
  regardless of finding count (its own Exit Codes section), and its test suite's three-helper
  harness supports the required fixture pair. No part of the deliverable depends on a mechanism
  that has since changed.

Two further live measurements this plan's verification criteria rest on, taken at starting commit
`e7c2d8f20`:

- `bash scripts/tests/test-orchestrate-predispatch-review.sh` -> **37 passed, 0 failed, exit 0**.
  The suite is green at baseline, so this plan's criteria over it are stated absolutely, not
  baseline-relative.
- `bash scripts/lint/lint-fixture-dependency-declaration.sh` -> **0 violations across 16 selected
  suites, exit 0**; `shellcheck -S warning` over both target files -> **clean, exit 0**. Likewise
  absolute.

One memory-context entry is stale and is not relied on: it records that this repository declares
neither `integration_branch` nor `worktree_isolation`. `integration_branch` now reads `"master"`
(the currently checked-out branch), so the off-branch admission refusal is armed; this changes
nothing for this plan's work beyond the ordinary obligation not to switch branches.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch context, and no roadmap flag is set, so no
roadmap phases are added and no roadmap alignment is claimed.

## Goals & Non-Goals

**Goals**:
- A new Class K in `orchestrate-predispatch-review.sh` that warns, once per invocation at
  pre-dispatch review time, when an admitted candidate's newest plan artifact carries more than 10
  conforming phase headings — naming the task number, the count, and `/task --expand` as remedy.
- Strictly advisory behavior: never blocks, never defers, never fails, never alters a status,
  never gates admission, and never changes the script's exit code.
- A declared threshold constant whose rationale is stated at its own declaration site, pointing at
  the already-measured sample rather than restating a bare number.
- Fixture coverage pinning the over-threshold (warns), at-threshold/under-threshold (silent), and
  no-plan-artifact (silent) cases, plus an explicit assertion that the warning leaves the exit
  code at 0.
- A Classification Table row documenting the new class as ADVISORY, and a cross-reference naming
  both phase-count-derived advisories so a future third one finds both precedents in one place.
- The change published to the deployed tree by a `deploy-headless.sh` redeploy.

**Non-Goals**:
- Dividing the seven-phase record that motivated this signal. That is a `/task --expand`
  task-management operation and the operator's call, explicitly excluded by the dispatch file.
- Any change to `cycle_budget_advisory`, to `orchestrate-cycle-plan.sh`, or to
  `docs/architecture/orchestrate-state-machine.md`. The new class cites that documentation; it
  does not edit it. (That file is also in a concurrent sibling's declared `file_scope` — see
  Risks.)
- Mode-awareness (a `--hard` K-split) for Class K. No `--hard` plumbing reaches
  `orchestrate-predispatch-review.sh` today, threading it through is new plumbing outside this
  deliverable, and hard mode's per-phase behavior is already covered by `cycle_budget_advisory`'s
  own `K=1` branch. The residual is documented at the declaration site rather than silently
  omitted.
- Any change to `orchestrate-batch-admit.sh`'s verdict schema or collision algorithm. Class K
  reads only state.json and the candidate's own plan file; it adds no subprocess call.
- A header cross-reference inside `scripts/lib/phase-heading-patterns.sh`. The research recommended
  that note in the guardrails pattern file "and/or" the library header; this plan takes the
  guardrails-file half only. A comment-only edit to that library resolves to 21 covering suites
  (measured via `suite_selection_select` at authoring time), which is a disproportionate
  verification cost for a comment, and the library is sourced by a large consumer set this task
  has no reason to touch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Counting phase headings without the whole-file conformance gate first silently undercounts a plan containing a non-conforming heading — masking exactly the oversized case the class exists to catch | H | M | Copy `cycle_budget_advisory`'s ordering verbatim: `has_nonconforming_phase_headings` over the whole file BEFORE any `PHASE_HEADING_ERE`-filtered count, `warn_nonconforming ... \|\| true` and skip the candidate on a hit. Mandated by `phase-heading-patterns.sh`'s own header for every count-deriving consumer. Phase 3 pins it with a fixture. |
| Adding a `source lib/phase-heading-patterns.sh` line to the SUT without declaring that library in the test suite's sandbox copy list makes the suite fail at run time with a bare "No such file or directory" | M | H | Phase 1 lands the sourcing line and the test-suite `require_file`/`cp` declaration together, as one unit, and verifies with `scripts/lint/lint-fixture-dependency-declaration.sh` — the lint that exists specifically to detect this drift class (green at baseline, 0 violations). |
| Collapsing Class K into `cycle_budget_advisory` (or making Class K consult the cycle-budget pool) loses the admission-time, budget-independent signal that is the whole point | H | L | Class K reads only `state.json` and the candidate's own plan file; it never references `cycle_counts`, `batch_cycle_budget`, or `hard_mode`. Phase 4's Classification Table row states the distinction in prose so a future reader does not merge them. |
| Class K accidentally becomes blocking or non-zero-exiting (a `set -euo pipefail` script where a failing `grep -c` or an unguarded arithmetic aborts the run) | H | M | Reuse the exact guarded idioms the reference block already proves under the same strict mode: `x=$(grep -cE ...) \|\| x=0` (never `\|\| echo 0`), a non-numeric sanitizer `case`, a `[ "$n" -eq 0 ] && continue` degenerate pass-through, and `\|\| true` on the warn call. Phase 3 asserts `$LAST_EXIT -eq 0` identically in the firing and non-firing cases. |
| A single mode-unaware constant under-warns for a 2-10 phase plan run under `--hard`, where dispatches close roughly one phase each | L | H | Explicitly accepted, not mitigated: `cycle_budget_advisory`'s `K=1` branch already covers that case once a hard-mode candidate reaches implement-phase cycle planning. Documented as a stated residual at the declaration site so a future reader does not mistake it for an oversight. |
| Resolving "newest plan artifact" by filesystem glob could diverge from `state.json`'s `artifacts[]` pointer if a stale plan file is left on disk | L | L | Reuse the resolution method already in production in `cycle_budget_advisory` (`ls -1 .../plans/*.md \| sort -V \| tail -1`) rather than inventing a second one. Introducing a parallel `artifacts[]`-reading resolver would be the actual novelty risk. |
| A concurrent sibling task is dispatched this same cycle on this shared working tree, with `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`, `.../orchestrate-cycle-postflight.sh`, `skills/skill-orchestrate/SKILL.md`, `docs/architecture/orchestrate-state-machine.md`, `context/patterns/infra-failure-discrimination.md`, and `scripts/tests/test-orchestrate-cycle-plan.sh` in its declared `file_scope` | M | M | This plan's declared file set is disjoint from that sibling's: it reads `orchestrate-cycle-plan.sh` and `orchestrate-state-machine.md` as references and edits neither. Per the dispatch's territory note: re-read each file immediately before editing, stage only this task's own hunks (explicit file lists, never a directory or glob add), never run `git-snapshot.sh` in its reverting default mode, and STOP and report a foreign commit or modification rather than dismissing it. Both this plan's Phase 5 and that sibling's work may regenerate the deployed tree, which is why Phase 5 declares `__WHOLE_TREE__`. |
| The redeploy lands but the tree fails its own fast-gate verification battery (`RESULT=landed_verify_red`) | M | L | Treat a landed-but-red deploy as a failure, not an acceptable outcome: fix the flagged source-store issues and redeploy. Phase 5's criteria require a non-red deploy result explicitly. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Wire the Phase-Heading Library Into the Script and Its Sandbox [COMPLETED]

**Goal**: `orchestrate-predispatch-review.sh` sources `lib/phase-heading-patterns.sh`, and the
fixture suite's sandbox carries that library, with the existing 37 assertions still green. This
phase adds no behavior — it only makes the primitives Class K needs reachable in both the real and
the sandboxed script, so the dependency-declaration drift the lint guards against can never open.

**Tasks**:
- [x] Re-read both target files immediately before editing (concurrent-sibling territory rule). *(completed)*
- [x] In `scripts/orchestrate-predispatch-review.sh`, add `. "${SCRIPT_DIR}/lib/phase-heading-patterns.sh"`
      beside the existing `lib/task-lookup-lib.sh` source line. Use the plain `.` form, NOT the
      tested-`if` form the adjacent `lib/file-scope-overlap.sh` sourcing requires: that guard
      exists only because that library's `read -r -d ''` heredoc idiom returns non-zero under
      `set -e`. `lib/phase-heading-patterns.sh` uses no such idiom and sources no files of its own
      (verified: zero `source`/`.` lines in it), and `orchestrate-cycle-plan.sh` already sources it
      with the plain form under the same `set -euo pipefail`.
- [x] In `scripts/tests/test-orchestrate-predispatch-review.sh`, add the matching pair in the two
      places the suite's open-coded convention requires: a `require_file "$CORE_DIR/lib/phase-heading-patterns.sh"`
      line beside the existing per-library `require_file` calls, and a
      `cp "$CORE_DIR/lib/phase-heading-patterns.sh" "$WORKDIR/.claude/scripts/lib/phase-heading-patterns.sh"`
      line inside `setup_sandbox()`. Add a one-line comment stating why the library is now
      required, matching the existing comments above the `file-scope-overlap.sh`, `task-lock.sh`,
      and `project-number-inuse.sh` entries.

**Timing**: 0.4 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` covers both edited files, via the suites `test-lint-fixture-dependency-declaration.sh` and `test-orchestrate-predispatch-review.sh` that `suite_selection_select` returned for this exact path pair at plan authoring.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` - add the plain `.` source line for `lib/phase-heading-patterns.sh`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` - add the matching `require_file` and `setup_sandbox` `cp` declaration for that library

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` exits 0
  and reports `37 passed, 0 failed` — unchanged from the baseline measured at commit `e7c2d8f20`.
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh` exits 0
  with `Total violations: 0` (baseline: 0 across 16 selected suites).
- `shellcheck -S warning` over both edited files exits 0 with no output (baseline: clean).

---

### Phase 2: Implement Class K and Update the Script's Own Class List [COMPLETED]

**Goal**: Class K computes and prints its finding (or its explicit "0 findings" negative) for every
candidate, strictly advisory, with the threshold declared once and its rationale stated at the
declaration site.

**Tasks**:
- [x] Re-read the script immediately before editing. *(completed)*
- [x] Declare the threshold as a single named constant near Class K's own code —
      `PHASE_COUNT_ADVISORY_THRESHOLD=10` — with a comment that (a) cites
      `docs/architecture/orchestrate-state-machine.md`'s "MAX_CYCLES Enforcement" section by name
      as the measured rationale rather than restating its figures, (b) states the honest caveat
      that section already records (raw phase count is a weak predictor; this is a heuristic signal
      about likely non-completion, never a proof of impossibility), and (c) states the accepted
      mode-unaware residual and why it is accepted (`cycle_budget_advisory`'s `K=1` branch covers
      hard mode's per-phase behavior once a candidate reaches implement-phase cycle planning).
- [x] Resolve each candidate's `project_name` in bash. One `jq -r` pass over `$STATE_FILE` plus the
      already-computed archived-projects temp file, emitting `number<TAB>project_name` for members
      of `$candidates_json` only (never a global scan), is sufficient; follow the existing
      candidate-scoped convention Classes A/B/F already use.
- [x] Add the Class K computation loop, structurally mirroring
      `orchestrate-cycle-plan.sh`'s `cycle_budget_advisory` block: resolve
      `"${PROJECT_ROOT}/$(task_lookup_dir "$t" "$name" "$PROJECT_ROOT")"`; resolve the newest plan
      via `ls -1 "${dir}/plans/"*.md 2>/dev/null | sort -V | tail -1`, skipping silently when the
      result is empty or not a regular file; call `has_nonconforming_phase_headings` over the whole
      file FIRST and on a hit call `warn_nonconforming "$plan" "orchestrate-predispatch-review-class-k" || true`
      and skip that candidate (suppress, never block); then count with
      `n=$(grep -cE "$PHASE_HEADING_ERE" "$plan" 2>/dev/null) || n=0`, sanitize a non-numeric result
      with a `case` guard, pass through a degenerate `n -eq 0`, and record a finding when
      `n -gt PHASE_COUNT_ADVISORY_THRESHOLD`.
- [x] Emit the Class K section in the script's report, placed after Class J and before Class F to
      keep the existing lettering order of the output untouched, or appended after Class G —
      whichever placement the implementer finds leaves the existing section order intact; state the
      choice in the phase's verification notes. The finding line names the task number, the counted
      phase total, the threshold, and that `/task --expand` is the sanctioned remedy, matching
      Classes C/D/H's established "name the hazard, name the remedy, never write anything" style.
      Print an explicit, precisely-worded "0 findings (...)" line when nothing fires, per every
      other class's convention.
- [x] Update the script header: change the "reports TEN classes" wording to ELEVEN and add a
      `Class K` paragraph to the header's class list, stating that it is report-only, that it reads
      the candidate's own newest plan artifact and nothing else, and that it is deliberately
      distinct from `cycle_budget_advisory` (admission-time and budget-independent, versus mid-run
      and budget-dependent).
- [x] Confirm by inspection that Class K touches none of the script's forbidden calls, writes
      nothing to `state.json` on any path (including `--repair`), and leaves every `exit` statement
      in the script unchanged.

**Verification Notes**: Placement chosen: appended after Class G, immediately before the script's
existing `exit 0` -- this is the placement the task's own alternatives left open and it leaves
every pre-existing section's order untouched. Manual smoke run: `deploy-root-guard.sh` refuses
running the source-store copy directly by design, so the smoke run used a throwaway sandbox
(`.claude/scripts/` tree with the edited script plus its required libs, `specs/` symlinked to
this repository's real `specs/`) exercising this repository's live `specs/state.json` for
candidates #689 and #741. Observed output: `-- Class K: Oversized plan phase-count advisory --`
followed by `0 findings (no candidate's newest plan artifact exceeds 10 conforming phase
headings).` -- correct, since both candidates' own plans carry 5 and 6 conforming phase headings
respectively, both under the threshold. Exit code: 0.

**Timing**: 0.9 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` covers this phase's single edited file, via the suites `test-lint-fixture-dependency-declaration.sh` and `test-orchestrate-predispatch-review.sh` that `suite_selection_select` returned for that path at plan authoring.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` - threshold constant, Class K computation loop, Class K report section, header class-list update

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` exits 0
  and still reports `37 passed, 0 failed` (Phase 3 adds the new assertions; this phase must not
  regress the existing ones).
- `shellcheck -S warning agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`
  exits 0 with no output (baseline: clean).
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh` exits 0
  with `Total violations: 0`.
- A manual smoke run of the script against this repository's live `specs/state.json` for one
  candidate that has a plan on disk exits 0 and prints a Class K section (finding or explicit
  negative). Record the observed output line in the phase's verification notes.

---

### Phase 3: Fixture Coverage for the Firing, Silent, and Exit-Code Cases [COMPLETED]

**Goal**: The required fixture pair, plus the skip cases and the exit-code-unchanged assertion, are
pinned in `test-orchestrate-predispatch-review.sh`.

**Tasks**:
- [x] Re-read the test file immediately before editing (it is also Phase 1's edit target; confirm
      Phase 1's `require_file`/`cp` lines are present before adding scenarios).
- [x] Add a scenario for the firing case: `write_state` with one candidate, then
      `mkdir -p "$WORKDIR/specs/{NNN}_{slug}/plans"` and a heredoc'd `plans/01_plan.md` containing
      eleven literal `### Phase k: Name [NOT STARTED]` headings (the shape
      `test-orchestrate-cycle-plan.sh`'s Group 36 Case 1 already uses). Assert the Class K finding
      line is present, names the candidate's number, names the count 11, and names `/task --expand`;
      assert `$LAST_EXIT -eq 0`.
- [x] Add a scenario for the silent case: a second candidate whose plan carries a count at or below
      the threshold (use exactly 10 to pin the boundary the measured sample names, not an
      arbitrarily small number). Assert Class K's explicit "0 findings" negative line is present,
      assert no finding line names that candidate, and assert `$LAST_EXIT -eq 0` — the same
      assertion string as the firing scenario, so the "warning changes no exit code" requirement is
      pinned by identical assertions on both sides.
- [x] Add a scenario for the no-plan-artifact case: a candidate with no `plans/` directory at all.
      Assert Class K prints its negative and does not fire, and that the SUT exits 0 — a
      research/plan-phase candidate's absent plan is not a defect.
- [x] Add a scenario for the non-conforming-heading case: a plan whose heading count would exceed
      the threshold but which contains one non-conforming `### Phase` heading. Assert Class K
      suppresses the finding for that candidate (the INCONCLUSIVE branch) rather than warning on a
      possibly-undercounted total, that the non-conformance warning reaches stderr, and that the SUT
      still exits 0.
- [x] Number the new scenarios continuing from Scenario 11 and follow the suite's existing
      `common_test_info` / `setup_sandbox` / `write_state` / `run_sut` idiom exactly; no
      `stub_admit` is needed for any of them, since Class K never consults
      `orchestrate-batch-admit.sh`.

**Verification Notes**: Four scenarios (12-15) added, carrying 11 new assertions on top of the
baseline 37 (`Results: 48 passed, 0 failed`). While authoring Scenario 12 (firing case), found and
fixed a real defect in Phase 2's project_name-resolution jq call: it was missing the `-n` flag
every other jq call in this script uses, so with no stdin content it silently produced zero rows,
leaving Class K's project-name map empty and masking every firing case. Fixed (`jq -n -r ...`)
and reverified; see the issue log for the full account.

**Timing**: 0.7 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` covers this phase's single edited file, via the suites `test-lint-fixture-dependency-declaration.sh` and `test-orchestrate-predispatch-review.sh` that `suite_selection_select` returned for that path at plan authoring.

**Scope Hypothesis**: four new scenarios are expected to suffice (firing, at-threshold silent,
no-plan silent, non-conforming suppressed), carrying roughly 12-14 new assertions on top of the
baseline 37. Confirm at implementation time by reading the suite's actual `Results:` line rather
than assuming this count; if the harness needs a fifth scenario or a different assertion split to
pin the same four behaviors, that is an expected adjustment, not a scope change. The deliverable
is the four pinned behaviors, not a specific assertion count.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` - four new scenarios covering the firing, at-threshold-silent, no-plan-silent, and non-conforming-suppressed cases, each asserting exit 0

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` exits 0
  with `0 failed`, and its passed count has grown from the baseline 37 by exactly the number of
  assertions added (read the actual `Results:` line; do not assert a pre-guessed total).
- Each new scenario's `$LAST_EXIT -eq 0` assertion passes, in the firing and non-firing cases
  alike.
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh` exits 0
  with `Total violations: 0`.
- `shellcheck -S warning` over the edited test file exits 0 with no output.

---

### Phase 4: Document the Class as ADVISORY and Cross-Reference Both Phase-Count Consumers [COMPLETED]

**Goal**: `context/patterns/batch-orchestration-guardrails.md` carries a Classification Table row
for the new class and a short note naming both phase-count-derived advisories, so a future third
such mechanism finds both precedents in one place.

**Tasks**:
- [x] Re-read the file immediately before editing.
- [x] Add one Classification Table row for the new class, modeled on the existing
      `cycle_budget_advisory` row's wording: classification ADVISORY; fails condition 1 in spirit
      (a measured heuristic estimate of likely non-completion, not a hard structural fact); fails
      condition 2 (the harm of a false positive is fully recoverable — the operator either splits
      the record with `/task --expand` or simply proceeds). State that it is surfaced loudly in the
      pre-dispatch review report and never blocks, defers, fails, or alters a status.
- [x] Add a short cross-reference note near the `cycle_budget_advisory` row naming both
      phase-count-derived consumers and the question each answers (budget-fit versus structural
      oversizing), so a reader adding a third one finds both rather than whichever a search
      surfaces first.
- [x] Add no version-history or supersession language, and no task-number reference: this file
      lands under `agent-system/**`, where both are prohibited. State the design on its own merits
      and cite durable anchors (file names, section headings) only.

**Timing**: 0.4 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` covers this phase's single edited file, via the suites `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`, and `test-gate-out-self-attribution.sh` that `suite_selection_select` returned for that path at plan authoring.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - one Classification Table row for the new advisory class, plus a cross-reference note naming both phase-count-derived consumers

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`
  exits 0.
- `grep -n` over the file confirms exactly one new table row for the class and that the row's
  Classification cell reads ADVISORY.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` (verified to exist at that
  path at plan authoring) reports no new occurrence in the edited file; a manual read confirms no
  record-versioning phrasing was introduced.

---

### Phase 5: Redeploy and Close [COMPLETED WITH EXCLUSIONS]

**Goal**: The source-store change is published to the deployed `.claude/` tree, the deployed copy
of the script carries Class K, and the task's own verification obligation is discharged.

**Tasks**:
- [x] Confirm every prior phase is committed and the working tree holds no uncommitted hunk of this
      task's own (a sibling's in-flight edits may legitimately be present; do not commit or revert
      them, and do not run `git-snapshot.sh` in its reverting default mode). *(completed)*
- [x] Redeploy with the bounded-wait idiom the dispatch's `<deploy-freshness-context>` requires:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool's `timeout`
      parameter raised to 600000 (not its 120000 ms default). *(completed)*
- [x] Read the deploy's `RESULT=` line. A `landed_verify_red` result is a failure, not an
      acceptable outcome: fix the flagged source-store issues and redeploy rather than accepting a
      landed-but-red tree, and never hand-patch any file under `.claude/**` as a substitute.
      *(deviation: altered — one flagged issue attributable to this task's own work (the lint
      tool's Case 7 self-test fixture under-declaring the new mandatory phase-heading-patterns.sh
      dependency) was fixed and redeployed; two residual flagged failures are excluded -- see
      Reasoned Exclusions below)*
- [x] Confirm the deployed `.claude/scripts/orchestrate-predispatch-review.sh` carries the Class K
      section and the ELEVEN-class header. *(completed)*
- [x] Record the issue-log entries this dispatch's work produced (and `kind: win` entries on equal
      footing), or attest explicitly in the handoff that there was nothing to record. *(completed)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| A non-red `RESULT=` from `deploy-headless.sh`'s own embedded verify-deploy fast-gate battery | Two of its 42 checks (Orchestrator context budget lock: eager-load total and `skills/skill-orchestrate/SKILL.md`'s configured ceiling) concern `commands/orchestrate.md` and `skill-orchestrate/SKILL.md`, neither of which this task's own file_scope names or touches. Both files are in concurrent sibling task 741's declared file_scope and were already committed by that task's own Phase 1 (commit `71fe5a25a`) before this task's redeploy ran, growing `SKILL.md` past its configured ceiling independent of this task's work. Editing either file's content or the budget-ceiling config to force green would mean editing files outside this task's declared file_scope and actively owned by a concurrently-dispatched sibling -- exactly what the territory contract prohibits. This task's own deliverable is confirmed landed regardless (see the prior checklist item's evidence), and resolving the ceiling overage is task 741's (or the operator's) call, not this record's. | `deploy-headless.sh` output: `[FAIL] eager-load total (72664 B) exceeds recorded baseline (72400 B)`; `[FAIL] skills/skill-orchestrate/SKILL.md (28374 B) exceeds its configured ceiling (27500 B)`. `git log -1 -- agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` -> `71fe5a25a task 741 phase 1: ...`. Confirmed one of the three originally-flagged failures (the lint tool's own Case 7 self-test fixture) WAS attributable to this task and was fixed in a separate commit, with `test-lint-fixture-dependency-declaration.sh` subsequently reporting `18 passed, 0 failed` and the full `lint-fixture-dependency-declaration.sh` reporting `Total violations: 0`. |

**Timing**: 0.35 hours

**Depends on**: 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - the redeploy regenerates the entire deployed `.claude/` tree from the source store

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` reports a non-red `RESULT=` (a
  `landed_verify_red` result fails this phase).
- `grep -c "Class K" .claude/scripts/orchestrate-predispatch-review.sh` is greater than 0, and the
  deployed header no longer says "TEN classes".
- `bash .claude/scripts/verify-touched.sh` over this task's own touched paths
  (`agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`,
  `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh`,
  `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`) exits 0. Under
  `/orchestrate`, that scoped touched-path check plus an explicit deferral of the complete gate set
  to the orchestration close is this phase's own in-dispatch obligation — not an independent
  full-battery invocation. On a standalone, non-orchestrated run with no orchestration close to
  defer to, run the complete gate set directly instead:
  `bash agent-system/extensions/core/scripts/verify-deploy.sh`.

---

## Testing & Validation

- [ ] `test-orchestrate-predispatch-review.sh` exits 0 with `0 failed`, and its passed count has
      grown from the baseline 37 by exactly the assertions this plan adds.
- [ ] A fixture plan with 11 conforming phase headings produces a Class K finding naming the task
      number, the count, and `/task --expand`.
- [ ] A fixture plan with exactly 10 conforming phase headings produces no finding and Class K's
      explicit negative line, pinning the measured 10/11 boundary.
- [ ] A candidate with no plan artifact produces no finding and no error.
- [ ] A plan containing a non-conforming phase heading suppresses the finding (the INCONCLUSIVE
      branch) and warns on stderr, rather than warning on a possibly-undercounted total.
- [ ] `$LAST_EXIT -eq 0` holds in the firing and non-firing scenarios alike — the warning changes
      no exit code.
- [ ] `lint-fixture-dependency-declaration.sh` reports `Total violations: 0`.
- [ ] `shellcheck -S warning` over every edited shell file exits 0 with no output.
- [ ] The deploy reports a non-red `RESULT=` and the deployed script carries Class K.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` — Class K, its threshold
  constant and rationale, and the updated header class list.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` — the
  `phase-heading-patterns.sh` sandbox declaration and four new scenarios.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — the
  Classification Table row and the both-consumers cross-reference.
- A regenerated deployed `.claude/` tree carrying all of the above.
- `specs/689_oversized_plan_phase_count_advisory/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

Every phase is additive and independently revertable: Class K is a new, self-contained block in one
script, the sandbox declaration is two lines, the fixtures are new scenarios, and the documentation
is one table row plus a note. To revert, `git revert` this task's own phase commits in reverse order
and redeploy — the deployed tree is a disposable artifact regenerated from the source store, so a
source-store revert plus a redeploy fully restores the prior behavior with no hand-patching under
`.claude/**`.

If Class K turns out to be noisy in live use (firing on plans the operator considers correctly
sized), the contingency is to raise `PHASE_COUNT_ADVISORY_THRESHOLD` at its single declaration
site, re-grounded in a fresh measurement as the MAX_CYCLES Enforcement section's own guidance
requires — not to delete the class. Because the class never blocks, never defers, and never
changes an exit code, a noisy threshold is a readability cost only; nothing downstream can fail
because of it.
