# Implementation Plan: Task #516

- **Task**: 516 - lean_compliance_check_end_state_goal_polarity
- **Status**: [IMPLEMENTING]
- **Effort**: 3.25 hours
- **Dependencies**: 493, 504, 515, 579 (all four resolved -- see Premise Re-Validation below)
- **Research Inputs**: specs/516_lean_compliance_check_end_state_goal_polarity/reports/01_end-state-goal-polarity.md
- **Artifacts**: plans/01_end-state-goal-polarity.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: f02b66430

## Overview

`lean-plan-compliance-check.sh`'s MUST-EXIST branch asserts that every harvested goal name is
already declared, with no notion of when that assertion becomes safe to make. This plan adopts
the research report's refined option (c): gate the MUST-EXIST verdict on the plan's own phase
headings, so a goal whose producing phase has not run yet yields `skipped` with a stated reason
instead of `failed`, and full-strength enforcement returns automatically the moment every phase
heading reads closed. The gate lives entirely inside the one script, driven by the plan file it
already receives as its first argument, using the already-canonical
`scripts/lib/phase-heading-patterns.sh` library.

Four phases: prepare the four existing test fixtures that the gate would otherwise silently flip
(a plan-time discovery, see below); land the gate plus its regression cases; correct the one
paragraph of `plan-format.md` that documents the old unconditional default, with its coupled
`line_count`; redeploy and verify the mirror.

**Source-store/deploy boundary, binding on every phase.** The edit target is
`agent-system/extensions/lean/**` and `agent-system/extensions/core/**` in this repository,
re-derived live at plan time from `.claude-extensions.json`'s per-extension
`.extensions.<name>.source_dir` (`lean` ->
`/home/benjamin/.config/nvim/agent-system/extensions/lean`, `core` -> `.../core`; both present on
disk here). Never hand-author under `.claude/**`. One consequence shapes every phase's
verification: the test harness resolves its subject as `$SCRIPT_DIR/../lean-plan-compliance-check.sh`,
so the **source-store** copy of the suite exercises source edits, while the **deployed** copy at
`.claude/scripts/tests/` keeps testing the old deployed script until Phase 4 redeploys. Each
phase below names the source-store invocation as its own in-phase check for that reason, and the
deployed copy becomes authoritative only at Phase 4.

### Premise Re-Validation

Every carried-figure line the dispatch flagged, checked against the prior report and live state,
with the result stated even where it only confirms the description:

1. **Source-store edit target** -- CONFIRMED, re-derived rather than trusted: both `source_dir`
   values resolve as quoted above, per-extension, not from a top-level key.
2. **The defect, in one sentence** -- CONFIRMED live by direct read, not from the report alone.
   `goal_polarity` is resolved by a single `grep -oP '^\s*-?\s*\*\*Goal Polarity\*\*:\s*\K.+' |
   head -1` over the whole plan file and branches three ways; the MUST-EXIST loop sets
   `compliance_failed=true` on any `[MISSING]`. The script contains exactly two occurrences of
   the word "phase", both prose comments about its own authoring history -- it has **zero**
   plan-phase awareness of any kind.
3. **`skipped` for a non-refutation polarity, with the quoted concession** -- CONFIRMED live: the
   script emits that message verbatim, including "a mixed or otherwise non-refutation polarity
   cannot be expressed by this single global field".
4. **The measured Phase-22.1-of-28 missing list** -- NOT re-measurable from this repository (the
   originating task lives in another repo and is now archived there). The research report
   verified it directly against the archived originating record and confirmed the seven names and
   the identical verdict across two plan revisions verbatim. **One correction carried, not
   forward**: the dispatch cites that entry's class as `costly`; the recorded fields are
   `class: tooling`, `severity: minor`. This plan therefore does not restate `costly`.
5. **Territory-edge statuses** -- CORRECTED. The dispatch states #504 is `not_started` and #493
   is `researching`/"IN FLIGHT". Live read: `specs/archive/493_*`, `specs/archive/504_*` and
   `specs/archive/515_*` all exist, and #579 is `status: completed` in `state.json`. All four
   dependency edges are resolved, so `plan-format.md` is **not** in flight and needs no
   hand reconciliation -- Phase 3 may edit it as a free file.
6. **Baselines measured at the starting commit f02b66430**, so no criterion below rests on an
   inherited figure: `test-lean-plan-compliance-check.sh` = 28 passed / 0 failed;
   `check-extension-docs.sh` = `PASS: all extensions OK`; `verify-deploy.sh --only-gate 3` = PASS,
   2 checks, 0 failures (both doc-lint and the STRICT_CORE_DEPLOY deployed-vs-source sub-check);
   `verify-deploy.sh --only-gate 22` (shellcheck) = PASS, 1 check, 0 failures. Every gate this
   plan names was green at the starting commit, so every criterion below is phrased as an
   absolute clean pass rather than baseline-relative.

### Research Integration

The report's recommendation is adopted in full, with its rejections of options (a) and (b)
standing on the merits it recorded: (a) needs a per-goal-to-phase attribution the plan format
does not carry, pushing a new authoring obligation onto every Lean plan; (b) is expressible in the
existing field but discards the divergence signal for a plan's whole remaining life, where (c)
recovers full-strength enforcement automatically. The report's two independent confirmations are
load-bearing here and were re-verified at plan time:

- **No invocation-site change is needed.** The consumer in `lean-implementation-agent.md` parses
  the verdict with `grep -oP '^COMPLIANCE_CHECK: \K\w+'`, whose `\w+` stops at the space -- it
  already extracts `skipped` from a parenthetical-reason skip line, exactly as it does for the
  existing non-refutation skip. Confirmed by direct read.
- **The "second reader" is not implicated.** `lean-challenge-snapshot.sh`'s only references to
  this script are two `SHARED FRAGILITY` comments about the Goals-block range and the keyword
  denylist. This plan touches neither the harvest nor any token-shape rule, so the
  two-readers-must-not-drift caution is not triggered.

**One addition the report did not surface, measured at plan time and the reason Phase 1 exists.**
Four existing cases in the test harness (C23, C25, C26, C28) carry `### Phase 1: Fixture
[NOT STARTED]` inside their inline heredoc plans. Those are conforming phase headings with
DONE=0, TOTAL=1, so the gate would flip all four from their pinned `passed`/`failed` verdicts to
`skipped` -- silently turning four regression tests into no-ops. Measured: the harness holds
exactly 4 conforming phase headings; `fixtures/challenge/*.md` holds 0. Phase 1 therefore marks
those four `[COMPLETED]` **before** the gate lands, which is behaviour-neutral under today's
script and keeps every phase boundary green instead of landing a red suite mid-plan.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context, and `roadmap_flag` is not set, so no
roadmap phases are added and no roadmap consultation was performed.

## Goals & Non-Goals

**Goals**:

- A MUST-EXIST compliance verdict that reports `skipped`, with a stated reason naming the
  closed/total phase counts, while any conforming phase heading in the plan is still open.
- Full-strength MUST-EXIST enforcement restored automatically, with no further authoring action,
  once every conforming phase heading reads `COMPLETED` or `COMPLETED WITH EXCLUSIONS`.
- A fail-soft library-resolution ladder: an unresolvable `phase-heading-patterns.sh` degrades to
  today's unconditional behaviour, never to a hard script failure.
- Regression coverage that makes the change distinguishable from disabling the check: a diverged
  plan at a completed phase set still fails.
- `plan-format.md`'s documented must-exist default made accurate again, with no new field and no
  new authoring obligation.

**Non-Goals**:

- Any change to which backticked tokens count as goal declarations (the harvest contract -- the
  settled territory of the already-landed `lean_goals_block_harvest_contract` work). Narrowing
  the harvest would not fix this defect: every name in the measured missing list is a leading
  identifier and a genuine plan deliverable.
- Any new plan-level metadata field, including a third `end-state` polarity value (option (b),
  rejected on the merits).
- Any per-goal-to-phase attribution in the plan format (option (a), rejected on the merits).
- Any change to `lean-implementation-agent.md`, including its invocation line -- confirmed
  unnecessary above. It stays in the task's `file_scope` as an anticipated path that this plan
  deliberately does not reach.
- Stripping end-state names out of the Goals block. The full harvested name set is preserved and
  still checked, unconditionally, once the plan completes.
- Any change to the Challenge block's precedence or snapshot-prerequisite rules, or to the
  fixture-dependent gate statement.
- Any change to the refutation branch. A refutation plan's success is verifiable at any point in
  its execution, so the gate is conditioned on must-exist polarity only, mirroring the existing
  roots-only carve-out the script already applies to refutation.
- New standalone fixture files under `scripts/tests/fixtures/challenge/`. The new cases follow
  C23-C28's established inline-heredoc idiom, which is both the closest-neighbour convention and
  the shape that keeps this work inside the task's declared `file_scope`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The gate silently neuters the four existing cases carrying `[NOT STARTED]` fixture headings | H | H (certain without action) | Phase 1 marks them `[COMPLETED]` before the gate lands; Phase 2's criterion requires all of C1-C28 still passing, so a missed site shows up as a failure, not a silent skip |
| A premature `[COMPLETED]` marker opens the check too early, racing the same phase's own commit | M | L | Not a new failure mode: every other consumer of `PHASE_HEADING_DONE_ERE` (including `update-task-status.sh`'s own postflight gate) already carries it identically; the phase-heading contract is the completion signal this codebase already trusts for exactly this judgment |
| Sourcing a core-extension library from a lean-extension script is a new dependency shape (script-invocation cross-extension calls exist; a `source`-based one does not yet) | M | L | The library sets no `set -e`/`set -u` and has no source-time side effects (pure definitions); the four-rung ladder mirrors the existing harvester ladder and degrades to today's behaviour when unresolvable; Phase 2 pins that degradation with its own case |
| A non-conforming phase heading makes a filtered count undercount, silently skipping a check that should run | M | L | The library's mandatory ordering rule is honoured: `has_nonconforming_phase_headings` over the whole file FIRST, with a named INCONCLUSIVE branch that proceeds unconditionally; pinned by its own case |
| Editing `core/index-entries.json` trips `git-commit-phase.sh`'s Containment Self-Check, dropping the path from the phase commit | M | H (the path is outside the declared `file_scope`) | Phase 3's first task runs `update-task-status.sh preflight ... --file-scope-add=[...]` for that path before the edit, rather than discovering the drop afterwards |
| `plan-format.md` is edited concurrently by an in-flight predecessor | H | None | Disproved at plan time: all four dependency edges are resolved and archived/completed (see Premise Re-Validation item 5) |
| The deploy's own pre-deploy `line_count` regeneration writes back into the source store, producing an uncommitted residual after Phase 4 | L | M | Phase 3 already regenerates it, so Phase 4's pass should be a no-op; Phase 4 checks for a residual and commits it with the two-step `--file-scope-add` then `git-commit-scoped.sh` remedy, never a widened pathspec |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a deliberate linear chain: the
fixture preparation must precede the gate (or the suite lands red), the documentation must follow
the behaviour it documents (or the committed tree carries a doc/source skew), and the redeploy
must follow everything.

### Phase 1: Prepare the Four Affected Fixtures Before the Gate Lands [COMPLETED]

**Goal**: Make the four existing inline heredoc plans whose cases pin search-scope widening read
as complete, so that when Phase 2's gate lands those cases continue to reach the MUST-EXIST
branch and pin exactly the behaviour they were written for -- with zero verdict change in this
phase.

**Tasks**:

- [x] Re-measure before editing:
      `grep -nE '^### Phase [0-9]+(\.[0-9]+)?:' agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
      -- expect exactly 4 hits, every one `### Phase 1: Fixture [NOT STARTED]`, inside the C23,
      C25, C26 and C28 heredocs. *(completed: 4 hits confirmed, matching the Scope Hypothesis
      count exactly; deviation: the case-identity was off by one -- the four heredocs are
      actually C23, C25, C27 and C28, since C26 reuses plan_c23's heredoc via an env override
      rather than declaring its own; recorded via issue-record.sh)*
- [x] Re-measure that no standalone fixture needs the same treatment:
      `grep -rlE '^### Phase ' agent-system/extensions/lean/scripts/tests/fixtures/challenge/`
      -- expect no output. *(completed: confirmed no output)*
- [x] Change `[NOT STARTED]` to `[COMPLETED]` at each of the four sites. Touch nothing else in
      those heredocs, and no assertion line. *(completed: C23, C25, C27, C28 -- see deviation
      note above)*
- [x] At each site, add a one-line comment in the suite's existing style recording why the marker
      is `[COMPLETED]`: the case pins the plan-derived search-scope widening, not plan-completion
      gating, so its fixture plan must read as complete for the MUST-EXIST branch to be reached
      at all. A future reader must not mistake the marker for incidental scaffolding and revert
      it. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
selects exactly one suite, `test-lean-plan-compliance-check.sh`, which is the only suite covering
this file and which exercises all four edited cases directly.

**Scope Hypothesis**: exactly four conforming phase headings exist in the harness and zero in
`fixtures/challenge/*.md`, measured at the starting commit f02b66430. The implementer confirms
both counts with the two greps above before editing, and stops to re-plan rather than guessing if
either count differs -- a fifth site would mean a fifth case silently at risk.

**Files to modify**:

- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` - four
  `[NOT STARTED]` -> `[COMPLETED]` marker changes, plus one explanatory comment per site.

**Verification**:

- `bash agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` reports
  `28 passed, 0 failed` -- identical to the baseline measured at the starting commit. This phase
  is deliberately behaviour-neutral: today's script reads no phase heading, so a changed verdict
  here would mean something other than the intended edit was made.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
  reports green over its one selected suite.

---

### Phase 2: Gate the MUST-EXIST Verdict on Plan Completion [COMPLETED]

**Goal**: Teach the script to withhold -- not weaken -- its MUST-EXIST verdict while the plan's
own phase headings say work remains, and pin both the new skip and its companion still-failing
divergence case.

**Tasks**:

- [x] Add a `phase-heading-patterns.sh` resolution ladder immediately mirroring the existing
      `plan-file-scope-harvest.sh` ladder's four rungs and its terminal-override semantics: an
      env override (e.g. `LEAN_PLAN_COMPLIANCE_PHASE_LIB`) that is terminal when set -- used if
      readable, else treated as unresolved outright, never falling through -- then
      `$pcc_self_dir/lib/phase-heading-patterns.sh` (the deployed rung, where the library lands
      under `.claude/scripts/lib/`), then `.claude/scripts/lib/phase-heading-patterns.sh`
      (repo-relative), then `$pcc_self_dir/../../core/scripts/lib/phase-heading-patterns.sh` (the
      source-store sibling-extension rung). Unresolvable -> one stderr NOTE in the existing
      fail-soft style and today's unconditional behaviour, never a hard script failure.
      *(completed)*
- [x] `source` the library when resolved. It defines no strict-mode directives and has no
      source-time side effects, so this is safe under the caller's own `set -uo pipefail`.
      *(completed)*
- [x] Insert the gate under MUST-EXIST polarity ONLY, conditioned on `$goal_polarity` exactly as
      the existing `search_roots` assignment conditions its own widening, so the refutation branch
      is provably untouched. Order the branches per the library's own mandatory ordering rule:
      *(completed)*
      - [x] `has_nonconforming_phase_headings "$plan_file"` FIRST, over the whole file. A hit ->
            a named INCONCLUSIVE branch that proceeds unconditionally with today's behaviour and
            one stderr NOTE. Use the boolean predicate; the
            `nonconforming_phase_headings <file> | grep -q .` pipe form is forbidden.
            *(completed)*
      - [x] Otherwise count conforming headings with `PHASE_HEADING_TOTAL_ERE` and closed ones
            with `PHASE_HEADING_DONE_ERE`. `TOTAL == 0` (no conforming headings at all) -> the
            same INCONCLUSIVE branch, proceeding unconditionally -- the "no data, pass through"
            convention `update-task-status.sh`'s own phase-check already applies, and what keeps
            every legacy plan's current verdict intact. *(completed)*
      - [x] `DONE < TOTAL` -> emit `COMPLIANCE_CHECK: skipped (plan not yet complete:
            <DONE>/<TOTAL> phases closed; an end-state deliverable cannot be judged missing
            before the phase that produces it has run)` and exit 0, running neither the per-name
            loop nor the `replacement_targets` integrity sweep. *(completed)*
      - [x] `DONE == TOTAL` -> the existing MUST-EXIST loop and integrity sweep, unchanged.
            *(completed)*
- [x] Document the change as a new named paragraph in the script's own header block, in the
      established style of `GOAL POLARITY`, `COLON-OPTIONAL GOALS RANGE` and the rest -- e.g.
      `PLAN-COMPLETION GATING (must-exist polarity only)` -- naming all three branches, the
      fail-soft ladder, the must-exist-only conditioning, and the fact that deferring the
      integrity sweep changes nothing observable (it already no-ops against a declaration that
      does not yet exist). A future reader must not mistake any of this for original extraction
      behaviour. *(completed)*
- [x] Add the new cases as inline heredocs following C23-C28's idiom, numbered from the next free
      case number: *(completed: C29-C34)*
      - [x] A multi-phase plan whose Goals declare an end-state deliverable absent from the
            roots, with some phase headings closed and some open, evaluated before completion ->
            `skipped`, exit 0, NOT `failed`. This is the inverted regression for the originating
            symptom. *(completed: C29)*
      - [x] The same plan with every phase heading `[COMPLETED]` and the goal still absent ->
            `[MISSING]` plus `failed`, exit 1. This is the dispatch's required second fixture:
            without it the change is indistinguishable from disabling the check.
            *(completed: C30)*
      - [x] A plan with no conforming phase heading at all, goal present and satisfied ->
            unchanged `passed`. Pins the `TOTAL == 0` inconclusive fallback so no legacy plan
            acquires a new skip. *(completed: C31)*
      - [x] A plan carrying a non-conforming phase heading (e.g. `### Phase 3a:`) alongside
            conforming ones, goal absent -> still `failed`, with the named NOTE. Pins the
            INCONCLUSIVE branch as proceeding unconditionally rather than silently skipping.
            *(completed: C32)*
      - [x] A refutation-polarity plan with open phase headings -> unaffected, pinning that the
            gate never reaches the refutation branch. *(completed: C33)*
      - [x] With the env override pointed at a nonexistent path, the first case's fixture returns
            today's `failed` outcome with exactly one fail-soft NOTE -- pinning the ladder as a
            degradation, not a crash, mirroring the existing harvester-unresolvable case.
            *(completed: C34)*
- [x] Add the new case block to the suite's own header comment block, in its existing style.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh`
selects exactly one suite, `test-lean-plan-compliance-check.sh`, which covers both files, and the
verdict strings and exit codes this edit adds to are consumed only by
`lean-implementation-agent.md`'s `grep -oP '^COMPLIANCE_CHECK: \K\w+'`, which already handles a
parenthetical-reason skip.

**Scope Hypothesis**: C28 is the highest existing case number, so C29 onward is free, and the
script is 524 lines with its MUST-EXIST branch in the final quarter. The implementer confirms the
next free number with `grep -oP '# Case C[0-9]+' <suite> | sort -V -u | tail -1` and locates the
branch by its `# MUST-EXIST POLARITY` comment rather than by any line number quoted here -- line
numbers move.

**Files to modify**:

- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh` - the library resolution
  ladder, the three-branch gate under must-exist polarity, and the new header paragraph.
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` - the new cases
  and the header-block entry naming them.

**Verification**:

- `bash agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` reports
  `0 failed`, with every one of C1-C28 still passing alongside the new cases. All of C1-C28 still
  passing is the specific criterion that catches a missed Phase 1 site.
- The originating symptom's regression case reports `skipped` and exit 0; its diverged companion
  reports `[MISSING]`/`failed` and exit 1. Both verdicts observed directly, not inferred from the
  suite's aggregate line.
- `bash .claude/scripts/lint/lint-shellcheck.sh --verbose` reports no findings at `-S warning`.
  This lint reads the source store (`agent-system/extensions/**/*.sh`) via `git ls-files`, so it
  is dischargeable here, pre-redeploy; it was measured green at the starting commit as gate 22.
- `bash .claude/scripts/verify-touched.sh <both paths above>` reports green over its one selected
  suite.

---

### Phase 3: Correct plan-format.md's Documented Must-Exist Default [COMPLETED]

**Goal**: `plan-format.md`'s `## Goal Polarity` section documents the field-absent default as
"every named identifier MUST be present (declared) in the resolved source roots", with no timing
qualification. Phase 2 makes that inaccurate. Restore accuracy without adding a field or an
authoring obligation.

**Tasks**:

- [x] FIRST, before any edit, widen the declared scope for the coupled generated surface:
      `bash .claude/scripts/update-task-status.sh preflight 516 implement "$session_id" --file-scope-add=["agent-system/extensions/core/index-entries.json"]`
      -- that path is outside this task's declared `file_scope`, and without this step
      `git-commit-phase.sh`'s Containment Self-Check silently drops it from this phase's commit
      with only a warning and a `proposed_file_scope` deposit. *(completed: ran as a no-op --
      the path was already present in `file_scope` from task creation, confirmed via `jq` against
      `specs/state.json` before and after)*
- [x] Confirm the coupled surface is in sync before editing:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0.
      *(completed: deviation -- that exact source-store invocation refuses to run
      ("must run from a deployed scripts/ tree, not the agent-system source store"); ran
      `bash .claude/scripts/generate-context-line-counts.sh --check` instead, which is the
      intended entry point and reported 613/613 exact before this phase's edit)*
- [x] Amend the `**Default (field absent)**` paragraph of `## Goal Polarity` to state the
      completion condition: the must-exist verdict is asserted once every conforming phase heading
      in the plan reads `COMPLETED` or `COMPLETED WITH EXCLUSIONS`; before that the spot-check
      records `skipped` with a stated reason naming the closed and total phase counts; and a plan
      carrying no conforming phase heading at all keeps the unconditional behaviour unchanged.
      *(completed)*
- [x] State explicitly, in that same paragraph, that this adds no new field and no new authoring
      obligation -- the gate reads the `### Phase N: {name} [STATUS]` grammar this same document
      already mandates, so a plan that follows the existing canonical phase-heading shape is
      already fully expressive here. *(completed)*
- [x] Keep the existing `refutation` and mixed-polarity paragraphs untouched: the gate is
      conditioned on must-exist polarity only, and the mixed-polarity `skipped` ruling is
      unaffected. *(completed: both paragraphs left byte-identical)*
- [x] Regenerate the coupled count:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, then
      re-run `--check` and confirm it exits 0. This phase commits a self-consistent tree rather
      than relying on Phase 4's deploy to fix the count up in a different phase's commit.
      *(completed: via the deployed invocation -- see the deviation noted two tasks above;
      `line_count` for `formats/plan-format.md` moved 1488 -> 1497, `--check` now exits 0 at
      613/613 exact)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/formats/plan-format.md agent-system/extensions/core/index-entries.json`
selects twelve real suites and no `__FULL_SWEEP__` sentinel -- `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-lean-challenge-snapshot.sh`, `test-manifest-scripts-sync.sh`,
`test-orchestrate-build-dispatch.sh`, `test-phase-heading-patterns.sh`,
`test-plan-file-scope-harvest.sh`, `test-resume-scan-nonconformance.sh`,
`test-roadmap-command-registration.sh` and `test-validate-artifact.sh` -- a narrowed set that
covers both the prose edit and the index-entries schema and `line_count` surface.

**Scope Hypothesis**: `core/index-entries.json`'s entry for `formats/plan-format.md` declares
`line_count: 1488` and `wc -l` of that file returns 1488 at the starting commit -- the surface is
exactly in sync now, so this phase's prose edit is the only thing moving it. The implementer
confirms with `generate-context-line-counts.sh --check` before and after, and investigates rather
than regenerating blindly if the pre-edit check is already dirty.

**Files to modify**:

- `agent-system/extensions/core/context/formats/plan-format.md` - the `## Goal Polarity`
  section's field-absent default paragraph.
- `agent-system/extensions/core/index-entries.json` - the coupled `line_count` for
  `formats/plan-format.md`, regenerated in this same phase. Declared here because this phase's
  edit moves the quantity that entry derives; `deploy-headless.sh` also regenerates it before
  every deploy, but a later phase's fix-up is not a substitute for this phase's own commit being
  self-consistent.

**Verification**:

- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` exits 0.
- `bash .claude/scripts/check-extension-docs.sh` reports `PASS: all extensions OK` -- it reads the
  source-store `index-entries.json` files, so Rule R's `line_count` accuracy is dischargeable here
  pre-redeploy. Measured `PASS` at the starting commit.
- `bash .claude/scripts/verify-touched.sh <both paths above>` reports green over the twelve
  selected suites.
- The deployed-vs-source drift gate -- `verify-deploy.sh --only-gate 3`, including its
  `STRICT_CORE_DEPLOY` sub-check -- is **deferred by name to Phase 4**, which declares
  `__WHOLE_TREE__`. The source store is deliberately ahead of the deployed tree at this point, so
  a clean pass on that gate is not claimable here. It was measured `PASS` (2 checks, 0 failures)
  at the starting commit, so Phase 4's criterion is an absolute clean pass.

---

### Phase 4: Redeploy and Verify the Deployed Mirror [COMPLETED]

**Goal**: Regenerate the deployed tree so `.claude/scripts/lean-plan-compliance-check.sh`, its
deployed suite, and the deployed context index all carry this work, then verify the mirror
actually moved.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh`. This invokes
      `generate-context-line-counts.sh --write` against the source store before deploying, so it
      may write back into `agent-system/extensions/core/index-entries.json`. *(completed: deploy
      landed; its own internal full verification reported `landed_verify_red` with 1 of 42
      checks failing -- `check-task-references.sh`, caused by a pre-existing, unrelated stray
      repo-root `.return-meta.json` from a different, earlier dispatch (session
      sess_1796135934_68d4b4, tasks 748/749/750), already present before this dispatch began.
      Not this task's own defect; recorded as an observation-duty finding via
      `issue-record.sh`, not fixed (out of this task's file_scope))*
- [x] Check for a residual source-store change the deploy's own regeneration pass wrote
      (`git status --short -- agent-system/`). If one exists, commit it as a scoped follow-up for
      exactly that path via `git-commit-scoped.sh` -- never a widened pathspec, and never by
      re-running `git-commit-phase.sh` for the same path. If the path is not yet in scope, run
      `update-task-status.sh preflight ... --file-scope-add=[...]` first. Phase 3 should already
      have made this pass a no-op; confirm rather than assume. *(completed: confirmed a no-op --
      `git status --short -- agent-system/` is empty, exactly as Phase 3 predicted)*
- [x] Confirm the deployed mirror carries the change by content, not by the deploy's exit code:
      `diff agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh .claude/scripts/lean-plan-compliance-check.sh`
      is empty, and the same for the suite. *(completed: both diffs empty)*
- [x] Run the scoped touched-path check over this task's source-store paths and record the
      result. *(completed: `verify-touched.sh` over all four paths reports 13/13 suites green,
      0 owed, 0 no-suite-by-class)*
- [x] Record the complete gate set as deferred to the orchestration close, naming it explicitly in
      the handoff rather than invoking the full battery here. *(completed: see phase-4 handoff)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: the deploy regenerates the entire `.claude/**` tree, so this phase's touched
set is not enumerable in advance and no count is asserted for it. The implementer confirms the
mirror actually moved by the two `diff` invocations above rather than by trusting
`deploy-headless.sh`'s exit code, and treats a non-empty diff as a blocker, not a warning.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared per plan-format.md's whole-tree-claim declaration rule, so a
  concurrently-admitted task that would also regenerate the whole deployed tree is serialized
  against this one.
- `agent-system/extensions/core/index-entries.json` - any residual `line_count` correction the
  deploy's own pre-deploy regeneration pass writes back into the source store.

**Verification**:

- Both `diff` invocations above are empty.
- `bash .claude/scripts/tests/test-lean-plan-compliance-check.sh` (the **deployed** copy, now
  authoritative) reports `0 failed` with the new cases present -- the first point in this plan at
  which the deployed suite exercises the new behaviour.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3 .` reports `PASS -- 2 check(s), 0
  failure(s)`: the deployed-vs-source drift gate deferred by name from Phase 3, now dischargeable.
  Measured `PASS` with the same 2/0 shape at the starting commit, so this is an absolute clean
  pass.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh agent-system/extensions/core/context/formats/plan-format.md agent-system/extensions/core/index-entries.json`
  reports green -- the scoped touched-path check that discharges this phase's own in-dispatch
  obligation.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **deferred to the
  orchestration close's once-per-invocation batch gate stage**
  (`context/contracts/batch-gate-stage.md`), not invoked independently here. A standalone,
  non-orchestrated run of this phase, with no orchestration close to defer to, runs
  `bash .claude/scripts/verify-deploy.sh` directly instead.

## Testing & Validation

- [x] `test-lean-plan-compliance-check.sh` reports 0 failed, with all of C1-C28 still passing and
      at least four new cases added -- never a replaced or renumbered existing case.
      *(completed: 34 passed, 0 failed -- C1-C28 plus six new cases C29-C34)*
- [x] The end-state regression case `skipped`s at a non-final phase; its diverged companion still
      `failed`s at a complete phase set. Both are required: without the second, the change is
      indistinguishable from disabling the check. *(completed: C29 skipped/exit 0; C30
      [MISSING]/failed/exit 1)*
- [x] A plan with no conforming phase heading keeps its exact pre-change verdict. *(completed:
      C31, passed, with the TOTAL==0 inconclusive NOTE)*
- [x] A non-conforming phase heading reaches the named INCONCLUSIVE branch and proceeds, never a
      silent skip. *(completed: C32, [MISSING]/failed with the named NOTE)*
- [x] Refutation polarity is provably untouched by the gate. *(completed: C27, C33)*
- [x] The library-unresolvable path degrades to today's behaviour with exactly one fail-soft NOTE.
      *(completed: C34, exactly one NOTE line)*
- [x] `lint-shellcheck.sh --verbose` reports no findings at `-S warning`. *(completed: 0 findings
      across 554 files)*
- [x] `check-extension-docs.sh` reports `PASS: all extensions OK`. *(completed: PASS after the
      Phase 4 redeploy; FAIL at Phase 3 was the deferred-by-name deployed-vs-source drift for
      Phase 2's already-committed edits, resolved by this redeploy as expected)*
- [x] `generate-context-line-counts.sh --check` exits 0. *(completed: 613/613 exact)*
- [x] `verify-deploy.sh --only-gate 3 .` reports PASS after the redeploy. *(completed: PASS -- 2
      check(s), 0 failure(s), matching the starting-commit shape)*

## Artifacts & Outputs

- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh` with the plan-completion
  gate and its new header paragraph.
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` with four
  prepared fixtures and at least four new regression cases.
- `agent-system/extensions/core/context/formats/plan-format.md` with an accurate must-exist
  default.
- `agent-system/extensions/core/index-entries.json` with the regenerated coupled `line_count`.
- A regenerated `.claude/**` deploy tree carrying all of the above.
- An execution summary at `specs/516_lean_compliance_check_end_state_goal_polarity/summaries/01_end-state-goal-polarity-summary.md`.

## Rollback/Contingency

Every phase is independently revertible and the chain is linear, so rollback is per-phase rather
than wholesale.

- **Phase 1 or 2 fails** (the suite will not go green): the gate is a single conditional block
  plus a resolution ladder in one script. Revert that script's hunk and the new cases; the suite
  returns to its 28/0 baseline. Nothing else in the tree depends on the gate.
- **A behaviour nobody anticipated surfaces after Phase 2**: the ladder's env override is a
  ready-made kill switch -- pointing `LEAN_PLAN_COMPLIANCE_PHASE_LIB` at a nonexistent path
  degrades the script to today's unconditional MUST-EXIST behaviour without any code change. That
  is a diagnosis aid, not a shipping configuration.
- **Phase 3 fails**: the `plan-format.md` edit is one paragraph; revert it and re-run
  `generate-context-line-counts.sh --write` to restore the coupled count. Phases 1-2 stand on
  their own -- the behaviour is correct and tested whether or not the document has caught up,
  though leaving it uncorrected is a known doc/source skew to record, not to ignore.
- **Phase 4 fails**: a deploy failure leaves the source store correct and committed. Re-run
  `deploy-headless.sh`; the deploy is idempotent and regenerates from the source store. Never
  hand-patch `.claude/**` to make the mirror agree -- that edit is wiped by the next
  regeneration.
- **Before any intentional rollback that would discard uncommitted work**, run
  `bash .claude/scripts/git-snapshot.sh 516` first, then the destructive command. For an ordinary
  defensive checkpoint before the Phase 2 script edit, use
  `bash .claude/scripts/git-snapshot.sh 516 --no-revert`, which is durable without reverting the
  working tree.

## Notes for the Operator

Not a blocker for implementation, recorded because this plan's research established it: all four
dependency edges on this task (#493, #504, #515, #579) are resolved -- three archived, one
`completed` in `state.json` -- so none of them gates this work, and the conditional edge on the
predecessor sharing `lean-implementation-agent.md` is confirmed liftable, since this plan
deliberately does not touch that file. They can be cleared with
`update-task-status.sh ... --depends-on-remove` at the operator's convenience.
