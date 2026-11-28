# Implementation Plan: Task #724

- **Task**: 724 - Make the per-slice greenness check repo-agnostic and agent-system-provided
- **Status**: [IMPLEMENTING]
- **Effort**: 9.5 hours
- **Dependencies**: 711 (completed), 723 (completed)
- **Research Inputs**: specs/724_slice_greenness_check_repo_agnostic/reports/01_slice-greenness-repo-agnostic.md
- **Artifacts**: plans/01_slice-greenness-repo-agnostic.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false

## Overview

A per-slice greenness check becomes a facility the core extension provides to any consuming
repository: a new sibling script beside `slice-series.sh`, driven by the series JSON that script
already produces and by the repository's own declared `verification_scope.closing_gate` command,
rather than by a markdown table parsed inside one consuming repository. The reference-run-once /
classify-per-slice structure is preserved and generalized: one capture per distinct commit that
appears in the series as a slice's own built tree or as a base, memoized in a durable cache, then
each slice's findings classified three ways — known-baseline, new-regression, or undeclared
cross-slice dependency. The classification algorithm itself is reused from
`scripts/lib/deploy-baseline-lib.sh` rather than re-derived; only the "run an arbitrary declared
command and normalize its findings" primitive and the worktree materialization are new.

### Research Integration

Every architectural decision below is the research report's, re-verified live at plan-authoring
time (see "Premise Re-Validation" immediately after this subsection):

- **New sibling script, never a sixth `slice-series.sh` subcommand.** That script's own header
  states its subcommand set is "exactly five; any other argument, including none, is a named
  refusal", and `scripts/tests/test-slice-series.sh` asserts both the no-subcommand and
  unknown-subcommand refusals. The established precedent for a consumer of that script's data is
  a sibling (`verify-touched.sh`, `orchestrate-batch-gate.sh`, `report-suite-coverage.sh`).
- **No new `.claude-extensions.json` field.** `verification_scope.closing_gate` already is a
  single declared shell command contractually required to emit `^FINDING `-prefixed lines, and
  already has a reader (`verification_scope_closing_gate`).
- **Absence of a declaration is an explicit skipped report, never a default.** This diverges
  deliberately from the one existing `closing_gate` consumer (Move 4's batch gate stage defaults
  to `verify-deploy.sh`), because `verify-deploy.sh` verifies this agent system's own deploy tree
  and says nothing about a consuming project's code — defaulting to it would be a false green.
- **Capture memoized per distinct commit, not globally once.** A dependent slice's base is a
  sibling's own built commit, so a single target-only baseline would misattribute the sibling's
  accepted changes to its dependent.
- **An undeclared cross-slice dependency is its own named finding class, reported only.** It is
  never auto-proposed as a `depends_on` amendment: every other division-mutation seam in `/slice`
  surfaces a fact and lets the operator act, and `depends_on` is the one series-document field
  the script never computes.

### Premise Re-Validation

The dispatch flagged six description lines under Carried-Figure Discipline. Result, stated
explicitly even where it only confirms the description unchanged:

- **Re-derived live at plan time, confirmed accurate.** `verification_scope_closing_gate` exists
  in `scripts/lib/verification-scope-lib.sh` with the absence contract the plan relies on
  (empty output, rc 0, "the caller's own default applies"). `deploy_findings_snapshot`,
  `deploy_baseline_new_findings`, `deploy_baseline_confirm_new_findings`,
  `deploy_baseline_unattributable_findings`, and `deploy_baseline_self_attributable_findings`
  exist in `scripts/lib/deploy-baseline-lib.sh` with the contracts cited. `slice-series.sh`'s
  schema carries `commit`, `base_commit`, and `base_slice` per slice. `git worktree add` appears
  in exactly ONE file under `agent-system/extensions/core/scripts/`
  (`scripts/tests/test-gate-cache-equivalence.sh`, a test fixture), so no production core script
  materializes an arbitrary commit into an isolated tree — the report's claim holds.
- **CARRIED-UNVERIFIED, and load-bearing on nothing here.** Every figure about the consuming
  repository's live state — the 30-checks / 26-pass / 2-standing-fails diagnose figures, the
  57-suites-at-31-PASS/26-FAIL measurement, "`origin/main` carries no `.github/` at all (0
  files)", "no checks reported on the ... branch", "they have never existed on main", and the
  three specific undeclared dependency edges — comes from a separate git repository that is not
  reachable from this filesystem. None was re-verifiable here and none is re-asserted as fact by
  this plan. They remain motivating evidence only: no phase below is conditioned on any of them,
  and the design holds whether or not those particular numbers still stand.
- **Not a measurement at all.** "a repository that declares no `verification_scope` must get an
  explicit skipped-no-command report, never a false green" is a requirement the task record
  states, not a figure to re-derive; it is implemented in Phase 2 and documented in Phase 6.
- **"A slice built without its real dependency present in its base cannot be green in
  isolation."** An analytic claim about what a base chain contains, not a measurement; the
  design in Phase 4 follows from it directly.

### Measured Baseline

Measured at plan time against this task's **starting commit `739009457`**, and held fixed as the
comparison point every phase criterion below is phrased against. Re-measure only to detect drift
— never substitute a mid-phase discovery for these numbers.

- **`scripts/tests/known-failures.txt` at `739009457` carries exactly four rows**:
  `test-run-all-parallel.sh` (intermittent), `test-gate-cache-equivalence.sh` (load-sensitive),
  `test-verify-deploy-context-budget.sh` (real-defect), `test-double-loading-check.sh`
  (real-defect). This is the repository's own single source of truth for which suites are
  known-failing.
- **Phase 1's own narrowed set, measured directly.**
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --fail-on-new
  --only <the twelve suites suite_selection_select returns for Phase 1's three touched paths>`
  exited **0** and reported: `10 passed, 1 failed (1 expected, 0 NEW), 1 skipped, 12 total`.
  - The one failure is `test-verify-deploy-context-budget.sh`, EXPECTED (a
    `known-failures.txt` row), failing on a `gate24` timeout under host contention.
  - The one skip is `test-orchestrate-close-status-bind.sh`, loud-skipped by `run-all.sh` as
    **not executable** — a pre-existing exec-bit condition at `739909457`'s tree, outside this
    task's scope, recorded in this task's `issues.jsonl`. It contributes no coverage to any
    narrowed pass below, so no green verdict in this plan may be read as including it.
- **Consequence for criteria wording.** `verify-touched.sh` does not pass `--fail-on-new` to the
  `run-all.sh` it invokes, so its own verdict goes RED whenever a known-failing suite falls in
  the selected set — which it does for several phases below. Every phase criterion is therefore
  **baseline-relative and read per-suite**: zero NEW failures, with the failing set contained in
  the four `known-failures.txt` rows above; never an absolute "exits 0".

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context, and `roadmap_flag` is not
set, so no roadmap phases are added and no roadmap alignment is claimed. `specs/ROADMAP.md` was
not read or modified.

## Goals & Non-Goals

**Goals**:

- A repo-agnostic per-slice greenness facility in the core extension, driven by the series JSON
  and the repository's own `verification_scope.closing_gate` declaration.
- An explicit, named skipped-no-command report for a repository that declares no closing gate —
  never a silent fall-through to `verify-deploy.sh` or any other command.
- Reference capture memoized once per distinct commit appearing in the series, durable across
  `/slice` invocations, so a rebuild-due re-check does not re-pay a still-valid sibling base's
  capture.
- A three-way per-slice verdict: known-baseline, new-regression, and undeclared cross-slice
  dependency as its own named finding class, distinct from a genuine red.
- The verdict surfaced inside `/slice` at the exact points the operator is about to act on a
  slice, answering the STEP 4 disclaimer's own "nothing here proves it" gap.
- A durable contract document for the facility, and the consuming repository's superseded tools'
  fate decided and recorded.

**Non-Goals**:

- **No change to `scripts/slice-series.sh` or `scripts/tests/test-slice-series.sh`.** This task's
  recorded `file_scope` at creation named both; the research decision (a closed, test-asserted
  five-subcommand set) makes a sibling script the correct shape instead, so neither file is
  touched. `file_scope` is re-harvested from this plan at plan postflight, which reconciles the
  divergence mechanically.
- **No edit to any file in the consuming repository.** `integration/tools/build-pr-slices.sh`
  and `integration/tools/negctrl-pr-slices.sh` live in a different git repository, unreachable
  from here. Their fate is decided and recorded (Phase 6) as a recommendation for that
  repository's own future work, never acted on here.
- **No automatic `depends_on` amendment.** Detection is reported only; nothing forecloses a
  proposed-amendment mode later as a separate, additive feature.
- **No new `.claude-extensions.json` field**, and no `verification_scope` schema change.
- **No `closing_gate` declaration added to this repository.** This repository declares no
  `verification_scope` at all, and that is the state the skipped-no-command path is exercised
  against; a declaration is a per-repository operator decision, not this task's.
- **No second reference measurement per slice.** Re-measuring the baseline per slice would be
  unaffordable and would mis-attribute standing failures.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A consuming repository's `closing_gate` assumes the primary checkout (absolute paths, a build cache keyed to one directory) and misbehaves inside an ephemeral worktree | M | M | Treat a nonzero exit carrying no parseable `FINDING ` line as a loud, named `[CLOSING-GATE-UNUSABLE]` finding (Phase 1), never a silent empty-findings pass; document the hazard in the contract (Phase 6) |
| A runaway declared gate leaves unbounded wall clock in a `/slice` invocation | M | M | Bound every capture under `timeout` with an env-overridable ceiling and synthesize a named timeout finding on rc 124, modelled on the batch gate stage's own `[CLOSE-BATTERY-TIMEOUT]` (Phase 3) |
| An interrupted run leaves a registered ephemeral worktree behind, polluting `git worktree list` and the primary repository's administrative state | M | M | Trap-guarded teardown (`git worktree remove --force` then `git worktree prune`) on every exit path, asserted by a suite case comparing `git worktree list` before and after (Phase 3) |
| Reference-capture cost still scales with a long dependency chain (N+1 captures for a sequential N-slice chain) | M | H | This is the minimum correct cost for a topology where each slice's effective tree genuinely differs; the one-global-baseline alternative is not cheaper, it is wrong. The durable cache keeps the cost once-per-commit across invocations (Phase 3) |
| Undeclared-dependency detection is a token-to-glob heuristic, not a proof | L | M | Both failure directions degrade safely: a false negative reports a plain new-regression (still strictly better than no check at all), and a false positive only adds a maybe-check-this-dependency note to an already-reported regression, never suppresses one. Stated as such in the contract (Phase 6) |
| Phase 2's `manifest.json` edit widens that phase's narrowed verification set substantially (the selector resolves `manifest.json` alone to dozens of suites, several of them slow) | M | H | Confine every declaration-surface edit to Phase 2 so the wide pass is paid exactly once; Phases 3 and 4 then touch only the new script and its own suite, which resolve by basename pairing to a single suite |
| A new suite file created without the exec bit is loud-skipped by `run-all.sh` and silently contributes no coverage | M | M | Set the exec bit at creation and assert the suite actually ran (not `[SKIP]`) in the phase's own verification; the baseline above already records one live instance of this condition in the corpus |
| The declared-command snapshot primitive duplicates logic that already exists privately in `orchestrate-batch-gate.sh` and the two drift apart | M | M | Bidirectional cross-reference comments recording that the private copy is deliberate (its `export -f` dispatch requires a self-contained function) and that both must move together (Phase 1) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5, 6 | 4 |
| 6 | 7 | 5, 6 |

Phases within the same wave can execute in parallel.

---

### Phase 1: A Declared-Command Findings Snapshot Primitive [COMPLETED]

**Goal**: Give `deploy-baseline-lib.sh` a generic "run an arbitrary declared command in a named
directory and normalize its `^FINDING ` output" primitive, so the new facility reuses the
existing Capture/diff algorithm instead of re-deriving it, and so a declared-but-unusable command
can never read as a clean, empty result.

**Tasks**:

- [x] Add one new exported function to `scripts/lib/deploy-baseline-lib.sh`:
      `deploy_baseline_command_snapshot <command> <run_dir>`. It `cd`s into `<run_dir>`, `eval`s
      the command, captures its rc, filters its output to `^FINDING ` lines and `sort -u`s them.
      It never aborts and never propagates the invoked command's rc to its caller — a snapshot
      is always produced, even when empty — matching `deploy_findings_snapshot`'s own stated
      contract.
- [x] Implement the one deliberate loud-failure exception: when rc is nonzero AND no parseable
      `^FINDING ` line is present, emit exactly one synthesized
      `FINDING gate0 [CLOSING-GATE-UNUSABLE] ...` line naming the rc and the command. A nonzero
      rc that DOES carry at least one `^FINDING ` line is read normally (the command's own
      genuine findings).
- [x] Capture the command's output with the safe idiom (`out=$(...) || rc=$?` with `rc`
      pre-initialized to 0), so a routine nonzero return cannot abort a caller running under
      `set -euo pipefail` — this library is sourced into the caller's own shell, not a subshell.
- [x] State in the function's own header comment that `--findings`, `--quiet`, and
      `--override-batch-gate-deferral` are deliberately NOT passed: a declared command has its
      own CLI, unrelated to `verify-deploy.sh`'s. Extend the library header's exported-function
      list and its fail-safe discussion to cover the new function.
- [x] Add the first half of a bidirectional cross-reference: a note in the library header
      recording that `scripts/orchestrate-batch-gate.sh`'s private `_bg_closing_gate_snapshot`
      remains a deliberate independent copy rather than a caller of this function, because
      `_bg_bounded_snapshot` dispatches it through `export -f` and therefore requires a
      self-contained function with no sourced-library dependency.
- [x] Add the second half: a comment above `_bg_closing_gate_snapshot` in
      `scripts/orchestrate-batch-gate.sh` pointing back at the new library function and stating
      that the two must move together. No behavior change at that call site — comment only.
- [x] Extend `scripts/tests/test-deploy-baseline-lib.sh` with cases for: a clean command (zero
      findings, rc 0); a command emitting findings with rc 0; a command emitting findings with a
      nonzero rc (read normally, no sentinel synthesized); a nonzero rc with no `FINDING ` line
      (the `[CLOSING-GATE-UNUSABLE]` synthesis, asserted by exact line shape); the `<run_dir>`
      argument actually honored (a command printing its own `pwd`-derived finding); and a
      missing or unreadable `<run_dir>` degrading to the loud-failure branch rather than
      aborting.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to one library's new exported function, that
library's own suite, and one behavior-preserving comment in a single call site, so
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
paths runs the narrowed pass that covers the whole blast radius.

**Scope Hypothesis**: This phase is hypothesized to touch exactly the three files listed below
and to add exactly one new exported library function. Confirm at implementation time with
`git status --short` before committing, and with `grep -c '^deploy_baseline_' ` over the library
to confirm the exported surface grew by one rather than by more.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` - the new exported
  declared-command snapshot function, plus header additions for it and for the
  independent-copy cross-reference
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` - new cases for the
  six behaviors above
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - cross-reference comment
  above `_bg_closing_gate_snapshot` only; no behavior change

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
  paths, read **per-suite against the Measured Baseline above**: zero NEW failing suites, the
  failing set contained in the four `known-failures.txt` rows (in practice only
  `test-verify-deploy-context-budget.sh` for this selected set), and
  `test-deploy-baseline-lib.sh` itself reported PASS, not `[SKIP]`.
- Cross-check the NEW/EXPECTED split explicitly, since `verify-touched.sh` does not pass
  `--fail-on-new` itself:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --fail-on-new
  --only test-deploy-baseline-lib.sh,test-orchestrate-batch-gate.sh` exits 0 and its tally line
  reports `0 NEW`.
- `bash -n` clean on both edited shell files, and `shellcheck` reporting no new finding against
  either relative to the starting commit.

---


**Phase 1 Verification Notes**: `verify-touched.sh` over the three declared paths reported `10 passed, 1 failed (1 expected, 0 NEW), 1 skipped, 12 total` -- byte-identical to the plan's own recorded Measured Baseline. `run-all.sh --fail-on-new --only test-deploy-baseline-lib.sh,test-orchestrate-batch-gate.sh` exited 0, `0 NEW`. `bash -n` clean on both edited shell files; `shellcheck` reported only the single pre-existing SC1091 info-level note on `deploy-root-guard.sh` sourcing in `orchestrate-batch-gate.sh`, unrelated to this phase's edits -- no new finding.

### Phase 2: `slice-greenness.sh` — Entry Point, Declared-Gate Resolution, Skipped Report [COMPLETED]

**Goal**: Create the new sibling script with its CLI, refusal convention, and exit-code table;
resolve the reference command once per invocation from `verification_scope.closing_gate`; and
make the absence of a declaration an explicit, named skipped-no-command report that never falls
through to any other command. Create and register the script's own suite in the same phase.

**Tasks**:

- [x] Create `scripts/slice-greenness.sh`, modelled structurally on `scripts/slice-series.sh`:
      the same `SCRIPT_DIR` / `common_repo_root` / `deploy-root-guard.sh` preamble, the same
      `REFUSED: <script>: <reason>: <message>` stderr convention with one named reason and one
      exit code per class, and a header stating the script never calls `git push`, `git
      checkout`, `git switch`, `git merge`, `git rebase`, `git replay`, `gh`, or `glab`, and
      never touches HEAD, the shared index, or the primary working tree.
- [x] Define the CLI: `slice-greenness.sh check [--only <id>] [--refresh] <document-path|->`,
      accepting the same candidate-document input shape `slice-series.sh` accepts (a positional
      path, or `-` for stdin), so a not-yet-persisted proposal can be checked without a durable
      write. Any other argument, including none, is a named usage refusal (exit 2).
- [x] Define and document the exit-code table in the header, in `slice-series.sh`'s style,
      reserving distinct codes for: usage error (2), document invalid, document unreadable, an
      `--only` id not declared in the document, and the no-declared-gate skip. Reserve the skip
      its OWN code — it is a reportable outcome, not success and not a refusal.
- [x] Source `lib/verification-scope-lib.sh` and resolve the reference command exactly once per
      invocation via `verification_scope_closing_gate "$PROJECT_ROOT"`.
- [x] On empty output from that reader, print an explicit skipped report — one block naming the
      declaration point (`.claude-extensions.json`'s `verification_scope.closing_gate`), stating
      that no per-slice greenness verdict was produced and that this is NOT a green result — and
      exit with the reserved skip code. Never fall through to `verify-deploy.sh`, to a guessed
      project command, or to an empty-findings pass. This is the deliberate divergence from the
      existing `closing_gate` consumer's own `verify-deploy.sh` default.
- [x] Source `lib/deploy-baseline-lib.sh` for the Phase 1 primitive and for
      `deploy_baseline_new_findings`, so no set-difference logic is re-derived here.
- [x] Parse the series document's own fields with `jq` using the `select(... | not)` safe
      negation pattern rather than `!=`, per this repository's jq-escaping guidance.
- [x] Create `scripts/tests/test-slice-greenness.sh`, **with the exec bit set**, following
      `test-slice-series.sh`'s fixture style (a `make_repo` helper building a throwaway git
      repository, a `run_*` wrapper, `assert_refusal` on reason + exit code). Cases for this
      phase: no subcommand refuses with the usage reason and exit 2; an unknown subcommand
      likewise; a missing document argument; an unreadable document path; a document that is not
      a JSON object; `--only` naming an undeclared id; a repository declaring no
      `verification_scope` producing the skipped report and the reserved skip code (and
      explicitly NOT exit 0); and a repository whose declaration is malformed (a non-string
      `closing_gate`) taking the same skipped path, per the reader's fail-open contract.
- [x] Add both new files to `manifest.json`'s `provides.scripts`
      (`slice-greenness.sh` and `tests/test-slice-greenness.sh`), so
      `check-extension-docs.sh`'s undeclared-script rule has nothing to report.
- [x] Add a row for `test-slice-greenness.sh` to `scripts/tests/suite-classification.data`,
      choosing the class by the mechanical rule that file states: `unit` only if the suite
      spawns none of `deploy-headless.sh`, `verify-deploy.sh`, or `run-all.sh`; otherwise
      `integration` with the `invokes:` reason form. An unclassified suite is a loud lint
      failure, not a silent pass.
- [x] Add a row to `scripts/tests/suite-selection-map.data` mapping
      `agent-system/extensions/core/scripts/slice-greenness.sh` to `test-slice-greenness.sh`,
      following that file's own documented precedent for a brand-new script whose suite is not
      yet discoverable by basename pairing, so the script's own path never falls through to the
      classified fallback.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Every path this phase touches is one the selector already resolves to
real covering suites, so `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths runs the one narrowed pass that covers them — including the declaration
surfaces, which are the widest thing this phase touches and the reason every other
declaration-surface edit in this plan is confined to this phase.

**Scope Hypothesis**: This phase is hypothesized to add exactly two new files and to edit exactly
three existing declaration files, with no edit to any other script. Confirm at implementation
time with `git status --short`; confirm the suite is actually executable and actually ran by
checking the `run-all.sh` roster for `test-slice-greenness.sh` as PASS rather than `[SKIP] not
executable`.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-greenness.sh` - new: CLI, refusal convention,
  exit-code table, `closing_gate` resolution, skipped-no-command report
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` - new suite, exec bit
  set, usage/refusal/skip cases
- `agent-system/extensions/core/manifest.json` - declare both new files in `provides.scripts`
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - classification row
  for the new suite
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - map row resolving the
  new script's own path to its suite

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's five declared
  paths, read **per-suite against the Measured Baseline**: zero NEW failing suites, the failing
  set contained in the four `known-failures.txt` rows. This selected set is wide (the manifest
  resolves to dozens of suites, several slow); budget for it and run it once.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --fail-on-new
  --only test-slice-greenness.sh,test-lint-unit-integration-boundary.sh,test-suite-selection-data-shape.sh,test-manifest-scripts-sync.sh`
  exits 0 with `0 NEW`, and `test-slice-greenness.sh` appears as PASS in the roster, never
  `[SKIP]`.
- Run the script by hand against this repository (which declares no `verification_scope`) with a
  minimal throwaway series document on stdin: it prints the skipped-no-command block and exits
  with the reserved skip code, not 0.
- `bash -n` clean on both new shell files; `shellcheck` reporting no finding on either.
- `test -x agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` succeeds.

---


**Phase 2 Verification Notes**: `test-slice-greenness.sh` run directly (16 passed, 0 failed), `bash -n` clean, `shellcheck` reported only the pre-existing SC1091 info note shared with test-slice-series.sh (no new finding). `lint-unit-integration-boundary.sh` reports 0 violations with the suite classified `unit`. `run-all.sh --fail-on-new --only test-slice-greenness.sh,test-lint-unit-integration-boundary.sh,test-suite-selection-data-shape.sh,test-manifest-scripts-sync.sh` exited 0 with 0 NEW (new declaration-surface files staged first; `test-manifest-scripts-sync.sh` reads `git ls-files`, so the new files must be at least staged before this check passes -- noted for the Phase Checkpoint Protocol's own commit step). `verify-touched.sh` over the three already-deployable declaration-surface paths (`manifest.json`, `suite-classification.data`, `suite-selection-map.data`) ran against the Measured Baseline. The two brand-new files (`slice-greenness.sh`, `test-slice-greenness.sh`) cannot resolve through `verify-touched.sh`'s own deployed-tree `run-all.sh` backend until Phase 7's redeploy lands them there -- `verify-touched.sh` always invokes the DEPLOYED `run-all.sh` by design (never the source-store copy), so a suite that exists only in the source store is invisible to it until redeploy; this is why the new suite's own correctness was independently confirmed by direct invocation above instead. Ran manually against a scratch deployed-shape sandbox before the automated suite existed, to find and fix one bug: the `-*` flag-catchall glob in `sg_main`'s option loop matched a bare `-` (the stdin-document marker), misrouting `check -` to a usage refusal; fixed by special-casing `-` before the `-?*` catchall.

### Phase 3: Distinct-Commit Enumeration, Ephemeral Worktree Capture, Durable Cache [COMPLETED]

**Goal**: Materialize each distinct commit the series needs exactly once, run the declared
command there, normalize and cache its findings, and tear the worktree down on every exit path —
preserving the reference-run-once affordability property while staying correct across a
multi-base series.

**Tasks**:

- [x] Enumerate the distinct commits the series needs: the union of every slice's own `commit`
      and every slice's `base_commit`, de-duplicated and processed in a stable (sha-sorted)
      order. A slice with an empty `commit` is reported `unbuilt` and contributes no capture —
      never a silent skip.
- [x] Implement the memoized capture: for each distinct commit, consult the durable cache first
      (unless `--refresh` was passed); on a miss, `git worktree add --detach <scratch> <sha>`,
      run the declared command inside that worktree via Phase 1's
      `deploy_baseline_command_snapshot`, write the normalized findings to the cache, and tear
      the worktree down.
- [x] Site the cache at `specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`,
      sibling to the existing per-slice pull-request body files. No new runtime-file-pattern
      class member is needed: `specs/.orchestration/` is already covered directory-class by
      `scripts/lib/runtime-file-patterns.sh` and is already gitignored (confirmed at plan time
      via `git check-ignore`). State that fact in the script's header so a future reader does
      not re-litigate it.
- [x] Make the cache key the commit sha alone, and state in the header why that is sufficient:
      a sha pins a tree exactly, so a capture against it cannot go stale with respect to the
      tree. Record the one thing the sha does NOT pin — the declared command itself — and
      therefore have the cache file record the command string it was produced with, treating a
      mismatch as a miss rather than a hit.
- [x] Teardown discipline: a `trap`-guarded cleanup that runs `git worktree remove --force` on
      the scratch path and then `git worktree prune`, on every exit path including a refusal and
      an interrupt. Use a scratch path under the system temp area (never inside the repository
      tree), created with `mktemp -d`.
- [x] Bound each capture under `timeout` with an env-overridable ceiling
      (default stated in the header, derived and justified there rather than chosen silently).
      On rc 124, synthesize one identifier-free `FINDING gate0 [SLICE-GREENNESS-TIMEOUT] ...`
      line naming the bound — modelled on the batch gate stage's own `[CLOSE-BATTERY-TIMEOUT]`
      — so a runaway project gate is a loud, named finding rather than unbounded wall clock or a
      false green.
- [x] Print a per-commit capture summary line per distinct commit (sha, `cached=yes|no`, finding
      count), so the memoization is visible to an operator rather than implicit.
- [x] Extend `scripts/tests/test-slice-greenness.sh`: a two-slice series needing two distinct
      commits captures twice and a three-slice chain sharing a base captures once for that base;
      a second invocation with an unchanged cache captures zero times (asserted by a declared
      command that appends to a side-channel counter file); `--refresh` forces a re-capture; a
      cache file recording a different command string is treated as a miss; `git worktree list`
      is byte-identical before and after a successful run AND after a run interrupted
      mid-capture; the scratch path is confirmed absent afterward; and the timeout synthesis
      fires with the exact expected line shape under a deliberately slow declared command and a
      tiny ceiling.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: The edit is confined to the new script and its own suite, which by then
exist on disk and resolve by basename pairing (and by this plan's own map row) to a single
covering suite, so `bash agent-system/extensions/core/scripts/verify-touched.sh` over those two
paths runs the narrowed pass that covers the whole edit.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-greenness.sh` - distinct-commit enumeration,
  worktree capture, durable cache, bounded timeout, per-commit summary lines
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` - memoization, teardown,
  cache-key, and timeout cases

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/slice-greenness.sh
  agent-system/extensions/core/scripts/tests/test-slice-greenness.sh`, read per-suite against
  the Measured Baseline: zero NEW failing suites, and `test-slice-greenness.sh` reported PASS
  rather than `[SKIP]`.
- `git worktree list` in this repository is unchanged before and after the suite run, and
  `git worktree prune --dry-run` reports nothing to prune — the direct check that no fixture
  leaked a registered worktree into the primary repository's administrative state.
- `grep -n 'git worktree add' agent-system/extensions/core/scripts/slice-greenness.sh` shows the
  `--detach` form only, and the script contains no `git checkout`, `git switch`, `git merge`,
  `git rebase`, `git replay`, `gh`, or `glab` call outside its own header — asserted by a suite
  case, mirroring `test-slice-series.sh`'s own static assertion over non-comment lines.

---


**Phase 3 Verification Notes**: Direct suite invocation (30/30 passed), covering memoization (3 distinct commits captured once each across a 2-slice chain sharing one base), cache hit (0 re-captures), `--refresh` (forced re-capture), command-string-mismatch invalidation, `--only` scoping, an `unbuilt` slice report, and the `[SLICE-GREENNESS-TIMEOUT]` synthesis with exact line shape (asserted against the durable cache file, since Phase 3's own stdout contract is the summary line only -- raw finding text surfaces to an operator starting in Phase 4's classification report). `git worktree list` / `git worktree prune --dry-run` confirmed clean before and after both a successful run and a timeout-interrupted one. `bash -n` and `shellcheck` clean on both files. Static no-push/checkout/switch/merge/rebase/replay/gh/glab assertion passes; `grep -n 'git worktree add'` shows the `--detach` form only.

**Deviation (process)**: Phase 2's own checkpoint commit was not made before this phase's implementation began in the same two files (slice-greenness.sh, test-slice-greenness.sh); both phases now land in one combined checkpoint commit. See the progress file's own `deviations` array (phase-3-progress.json) for the full record. This phase also fixed a test-fixture bug discovered during its own authoring: the fixture's GUARD/LIBDIR resolution independently preferred the deployed tree (test-slice-series.sh's own pattern), which, for a brand-new not-yet-deployed script, installed a STALE deployed deploy-baseline-lib.sh lacking Phase 1's new function -- fixed by deriving GUARD/LIBDIR as siblings of wherever the subject script (SG) itself resolved to.

### Phase 4: Three-Way Classification and the Undeclared-Dependency Finding Class [COMPLETED]

**Goal**: Classify each slice's findings as known-baseline, new-regression, or undeclared
cross-slice dependency — in that checking order, since the third is a refinement of the second —
and report the result per slice without ever editing the operator-owned division.

**Tasks**:

- [x] For each slice, compute its new findings as
      `deploy_baseline_new_findings "<its base_commit's capture>" "<its own commit's capture>"`
      — the existing `comm -13` primitive, not a re-derivation. Everything present in the base's
      capture too is **known-baseline** and is counted, never reported as a slice defect.
- [x] Evaluate each slice against its **declared** base — the `base_commit`/`base_slice` the
      series document records — and never against a base silently widened to make the slice
      pass. Widening would hide exactly the undeclared-dependency signal this phase exists to
      surface; state that in the script's header as a deliberate constraint, not an oversight.
- [x] Compute each slice's base chain: the transitive closure of `base_slice` (falling back to
      `depends_on` where `base_slice` is empty), bounded by a visited set so a malformed document
      cannot loop. The siblings NOT in that closure are the candidate undeclared dependencies.
- [x] Refine each new finding: scan its punctuation-stripped identifier tokens (the same token
      shapes `_deploy_baseline_partition_findings` already recognizes — a token containing `/`,
      or one ending in a known source suffix) and test each against the declared `paths` globs of
      every sibling slice outside the base chain, using bash `[[ token == glob ]]` matching (the
      same semantics `suite-selection-map.data` and `coupled_generated_surfaces.trigger_glob`
      already use). A positive match reclassifies that finding as
      `[UNDECLARED-DEPENDENCY]`, naming the sibling slice whose paths matched.
- [x] Use a glob-match primitive rather than the library's basename-equality one, and record why
      in a header note: a slice's `paths` are globs, whose basenames (`*.sh`) are not comparable
      by equality — the matching PROBLEM is the library's, the matching PREDICATE is not.
- [x] Keep the classification **reported only**. Never write to the series document, never
      propose a `depends_on` edit, never mutate `depends_on`. Record in the header that this
      mirrors every other division-mutation seam in this command family, and that a
      proposed-amendment mode remains available later as a separate additive feature.
- [x] Define the per-slice report shape: one line per slice carrying its id, `base=<id|target>`,
      and the three counts (`baseline=`, `new=`, `undeclared=`), with zeros shown as zeros and
      never omitted, followed by the full text of each `new` and each `[UNDECLARED-DEPENDENCY]`
      finding. A slice reported `unbuilt` (Phase 3) prints as such and carries no counts.
- [x] Set the script's own overall exit status from the classification: a distinct nonzero code
      when any slice has at least one new-regression finding, and a separate distinct code when
      the only non-baseline findings are undeclared-dependency ones — the two call for opposite
      operator actions (fix the code versus amend the division), so a single shared code would
      conflate them exactly as a single red would.
- [x] Extend `scripts/tests/test-slice-greenness.sh`: a finding present in both base and slice
      captures counts as baseline and is not reported; a finding present only in the slice
      counts as a new regression; a new finding whose token matches an out-of-chain sibling's
      declared path glob is reclassified and names that sibling; a new finding whose token
      matches an IN-chain sibling's glob stays a plain new regression; an identifier-free new
      finding stays a plain new regression (never reclassified on absence of evidence); the two
      distinct exit codes fire on the two distinct outcomes; the report prints zeros as zeros;
      and the series document is byte-identical before and after every one of these runs.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: The edit stays inside the new script and its own suite, which the
selector resolves to a single covering suite by basename pairing and by this plan's own map row,
so `bash agent-system/extensions/core/scripts/verify-touched.sh` over those two paths runs the
narrowed pass that covers it.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-greenness.sh` - three-way classification, base
  chain, glob-match refinement, per-slice report shape, the two distinct nonzero exit codes
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` - classification,
  reclassification, exit-code, and document-immutability cases

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/slice-greenness.sh
  agent-system/extensions/core/scripts/tests/test-slice-greenness.sh`, read per-suite against
  the Measured Baseline: zero NEW failing suites, `test-slice-greenness.sh` PASS not `[SKIP]`.
- A suite case asserts the series document's sha256 is unchanged across a full classification
  run — the mechanical form of "reported only, never edits the division".
- The script's header exit-code table and its actual `exit` statements agree, checked by a
  suite case that drives each documented code and asserts the number.

---


**Phase 4 Verification Notes**: Direct suite invocation (41/41 passed), covering baseline counting, new-regression counting, out-of-chain glob reclassification (naming the sibling), in-chain non-reclassification, identifier-free non-reclassification, zeros-printed-as-zeros, both new exit codes (30, 31) plus exit 0 driven and asserted, the document sha256 unchanged-across-a-run assertion, and a mechanical check that every documented non-zero exit code in the header's table was independently driven somewhere in the suite. `bash -n` and `shellcheck` clean on both files; `lint-unit-integration-boundary.sh` still reports the suite `unit`-classified with 0 violations. `run-all.sh --fail-on-new --only test-slice-greenness.sh,test-lint-unit-integration-boundary.sh,test-suite-selection-data-shape.sh,test-manifest-scripts-sync.sh` exited 0 with 0 NEW. `git worktree list` / `git worktree prune --dry-run` clean after the run. As in Phases 2-3, `verify-touched.sh` cannot resolve `test-slice-greenness.sh` through its own deployed-tree `run-all.sh` backend until Phase 7's redeploy lands the suite there -- the same documented, unavoidable limitation for a brand-new source-store-only suite, not a new gap this phase introduces.

### Phase 5: `/slice` Integration at the Points the Operator Acts [COMPLETED]

**Goal**: Surface the per-slice verdict inside `/slice` where the operator is about to act on a
slice, answering the STEP 4 disclaimer's own "nothing here proves it" gap, without turning the
greenness check into a gate the command cannot proceed past.

**Tasks**:

- [x] Amend the STEP 4 disclaimer beneath the proposal table. Keep its honesty — nothing in a
      proposal table proves a slice builds or passes independently — and add one sentence naming
      the command that can answer it and when `/slice` runs it (after a build, in STEP 5 and
      STEP 6), so the disclaimer points somewhere instead of merely conceding.
- [x] Add a STEP 5 step on the `declared=yes` path, immediately after the `build --only` success
      and before the always-printed `/please push` line: run
      `bash .claude/scripts/slice-greenness.sh check --only <id>
      specs/.orchestration/slices/<series_id>.json` and print its per-slice line. Three printed
      outcomes, each named: a clean verdict; a new-regression verdict; and a skipped-no-command
      report (print it verbatim and state explicitly that no greenness claim was made — never
      let it read as a green).
- [x] State explicitly in STEP 5 that the verdict is **printed, never gating**: the
      `/please push` line is still printed on a red verdict, because the operator decides
      whether to push a slice with a known new regression. What changes is that they now decide
      knowing, instead of not knowing.
- [x] Add a STEP 6 bullet alongside the existing rebuild-due reporting: for each slice whose
      recorded `commit` is current, print its greenness line from one
      `slice-greenness.sh check` run over the whole series (one invocation, memoized per commit —
      never one invocation per slice, which would re-pay every shared base's capture). Follow
      the step's existing "only what is due" discipline: omit the bullet entirely when the
      series has no built slice to report on.
- [x] Add the undeclared-dependency outcome to STEP 6's printed set as its OWN named line,
      distinct from a red, with the operator action it actually calls for — amend the series
      document's `depends_on` and re-run `/slice` — and state that `/slice` will not make that
      amendment itself.
- [x] State in the command's own "Agent Restrictions" neighborhood, or alongside the new STEP 5
      step, that the greenness check performs no push, no forge call, and no write outside its
      own cache directory — so a reader of `/slice` can see the new call is not a new mutation
      surface.

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: prose

**Tier Justification**: The whole edit is markdown prose in one command definition with no
executable surface, and `suite_selection_select` returns the `__FULL_SWEEP__` sentinel for that
path — measured at plan time, and the sentinel is its entire output — so no suite covers it and
the covering check is the source-store markdown gate subset named in the criteria below,
alongside the diff read-through this tier prescribes.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 4 disclaimer amendment; the new STEP 5
  post-build greenness step; the new STEP 6 bullet and its undeclared-dependency line

**Verification**:
- Diff read-through confirming every changed hunk is prose inside this command definition, with
  no change to any `bash` block the command's existing steps depend on beyond the newly added
  invocations.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  (the repository root, which holds both a deployed `.claude/` tree and the
  `agent-system/extensions` source store, so neither gate silently SKIPs): no NEW finding
  relative to the Measured Baseline's starting commit, read per-gate rather than by the
  aggregator's single exit code.
- Every command path the new prose names resolves: `bash .claude/scripts/slice-greenness.sh`
  exists in the deployed tree after Phase 7's redeploy, and the `--only` / document-path argument
  shapes the prose uses match the script's own usage line exactly.
- No task-number reference and no record-versioning language in the edited file
  (`bash .claude/scripts/check-task-references.sh agent-system/extensions/core/commands/slice.md`
  and the record-versioning lint over the same path both clean).

---


**Phase 5 Verification Notes**: Diff read-through confirms every changed hunk is prose inside STEP 4/5/6, no `bash` code block logic altered beyond the two new invocations added (STEP 5's per-slice `check --only <id>`, STEP 6's whole-series `check`). `check-task-references.sh` clean (0 occurrences); `check-record-versioning.sh` reports its one advisory finding at a pre-existing, untouched line ("A stale target"), not introduced by this phase. `verify-deploy.sh --skip-slow --only-gate 3,4`: gate 4 (task-reference lint) PASS; gate 3 (doc-lint) FAILs, but every one of its 5 findings is deployed-vs-source drift from Phases 1-4's own already-committed, not-yet-deployed edits (deploy-baseline-lib.sh, orchestrate-batch-gate.sh, suite-classification.data, suite-selection-map.data, test-deploy-baseline-lib.sh) -- `commands/slice.md` itself produces ZERO findings from this gate. This drift is expected and self-resolves at Phase 7's redeploy, per the dispatch's own Deploy Ordering section; it is not a defect this phase introduces. Every command path the new prose names fits `slice-greenness.sh`'s own documented usage line (`check [--only <id>] [--refresh] <document-path|->`); existence in the deployed tree is confirmed at Phase 7.

### Phase 6: The Contract Document, the Declaration-Surface Amendments, and the Superseded-Tools Record [COMPLETED]

**Goal**: Give the facility a durable contract document, name it as a `verification_scope`
consumer where that schema is documented, and record the decided fate of the consuming
repository's superseded tools in a durable record this task owns.

**Tasks**:

- [x] Create `context/contracts/slice-greenness-check.md` documenting: the
      memoization-over-distinct-commits model and why a single global baseline is wrong rather
      than merely more expensive; the three-way classification vocabulary and its checking order;
      the `[UNDECLARED-DEPENDENCY]` named finding class, its token-to-glob heuristic, and both
      of its failure directions with their consequences; the reported-only resolution of the
      `depends_on`-amendment question and what a future proposed-amendment mode would add; the
      explicit skipped-no-command posture as a deliberate divergence from the batch gate stage's
      `verify-deploy.sh` default, with the false-green reasoning behind it; the durable cache's
      location, key, and command-string invalidation; and the worktree-teardown and bounded-timeout
      disciplines. Name no consuming-repository branch, slice, path, or tool name anywhere in it.
- [x] Reference the new contract from `context/standards/repo-level-declarations.md` and from
      the `/slice` prose added in Phase 5, so the context orphan check has a live referrer.
- [x] Add the new file's entry to `index-entries.json` with schema-conformant fields (`path`,
      `domain`, `subdomain`, `summary`, `line_count`, `keywords`, `topics`, `load_when`,
      `on_demand`), modelled on the existing `contracts/batch-gate-stage.md` entry, with
      `line_count` set to the file's actual length so the source index line-count accuracy rule
      has nothing to report.
- [x] Amend `context/standards/repo-level-declarations.md`: add `scripts/slice-greenness.sh` to
      the `verification_scope` consumer list, and extend the `closing_gate` bullet to record that
      this second consumer deliberately does NOT default to `verify-deploy.sh` on absence —
      naming the reason (that default verifies this agent system's own deploy tree, not a
      consuming project's code) so the asymmetry between the two consumers reads as a decision
      rather than an inconsistency.
- [x] Write `specs/724_slice_greenness_check_repo_agnostic/records/superseded-tools-disposition.md`
      as the durable carrier for the decided fate of the consuming repository's
      `integration/tools/build-pr-slices.sh` and `integration/tools/negctrl-pr-slices.sh`:
      **retire both** once the repo-agnostic facility ships and that repository's own deploy
      picks it up, with the reasoning (the exhaustiveness leg is already covered by
      `slice-series.sh check`'s assigned / unassigned / in_two_slices output; the greenness leg
      is what this task replaces; neither tool has ever existed on that repository's own main,
      so retirement costs nothing there) and the explicit note that this task edits nothing in
      that repository. Confirm at implementation time that the `records/` directory exists or
      create it; this record, not any machine-written orchestration sidecar, is the carrier.
- [x] Flag to the operator, in that same record, the consuming repository's CI bootstrap
      condition as a reason to prioritize adopting the facility there — stated as the task
      record's own unverified carried evidence, not as a re-asserted measurement.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: The edit is documentation plus one hand-written index entry and one
task-owned record, and `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths runs the narrowed pass covering the index-entry and declaration surfaces,
which are the only ones with a mechanical consumer.

**Scope Hypothesis**: The new contract document is hypothesized to need exactly one
`index-entries.json` entry and no `manifest.json` change, because `provides.context` enumerates
DIRECTORIES (`contracts`, `standards`, ...) rather than individual files — verified at plan time
against the live manifest. Confirm at implementation time by re-reading
`jq -r '.provides.context[]' manifest.json` before concluding no manifest edit is owed.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/slice-greenness-check.md` - new contract
  document for the facility
- `agent-system/extensions/core/index-entries.json` - new entry for the contract document, with
  an accurate `line_count`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - add the new
  consumer to the declaration's consumer list, and the non-defaulting-on-absence note to its
  closing-gate bullet
- `specs/724_slice_greenness_check_repo_agnostic/records/superseded-tools-disposition.md` - new:
  the durable retire-both record for the consuming repository's two superseded tools

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared
  paths, read per-suite against the Measured Baseline: zero NEW failing suites.
- `bash .claude/scripts/check-extension-docs.sh` reports no finding against the new context file
  for the source index line-count accuracy rule, the index-entry schema conformance rule, or the
  context orphan rule — read per-rule, with any other pre-existing finding compared against the
  starting commit rather than required absent.
- `wc -l` on the new contract document equals its declared `line_count` in `index-entries.json`.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core` is clean: no
  task-number reference landed under `agent-system/**`, and the record-versioning lint over the
  same tree reports no new occurrence.
- `grep -riE 'sf1|pr-series|build-pr-slices|negctrl' agent-system/extensions/core` returns
  nothing — the task record's explicit prohibition on naming consuming-repository-specific
  branch, slice, or path names anywhere under `agent-system/**`.

---


**Phase 6 Verification Notes**: `wc -l` on the new contract document (170) matches its declared `line_count` in `index-entries.json` exactly. `check-task-references.sh` over the whole `agent-system/extensions/core` tree: 0 occurrences. The whole-tree forbidden-names grep (`sf1|pr-series|build-pr-slices|negctrl`) surfaces exactly ONE hit, in a PRE-EXISTING, untouched test fixture (`test-verification-scope-lib.sh`, committed under an unrelated task) whose `sf1-v2` is a generic placeholder project name with no connection to this task's consuming repository -- confirmed via `git log`/`git status` showing zero changes to that file. The same grep scoped to every file this task actually touched (12 paths) returns nothing. `check-extension-docs.sh` found one genuine NEW finding this phase caused and fixed in the same phase: editing `repo-level-declarations.md` grew it from 568 to 591 lines without updating its own pre-existing `index-entries.json` line_count entry (Rule R) -- corrected. After that fix, `check-extension-docs.sh` shows zero findings attributable to this phase's own new/edited files; the remaining FAIL lines are the same Phases-1-4 deployed-vs-source drift already noted in Phases 2-5's own verification notes, expected and self-resolving at Phase 7. `manifest.json` confirmed to need no edit (`provides.context` enumerates directories, not files). `verify-touched.sh` over the four declared paths: 7 directly-selected suites plus the OWED free-cost-class fallback (triggered because the two new markdown files have no suite-by-class mapping) together totaled 101 passed, 0 failed, 0 NEW across the whole run.

### Phase 7: Redeploy, Reconcile Derived Surfaces, Close [COMPLETED]

**Goal**: Land the source-store work in the deployed tree, reconcile every derived surface the
new files move, and close this task's verification obligation.

**Tasks**:

- [x] Redeploy from the source store under the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool timeout set to
      600000, per the external-process wait rule. Never an unbounded wait, and never a
      no-op filler poll.
- [x] Confirm the deploy landed the new files: `.claude/scripts/slice-greenness.sh`,
      `.claude/scripts/tests/test-slice-greenness.sh` (still executable), the new context
      contract document, and the amended `commands/slice.md` all present in the deployed tree
      and byte-identical to their source-store originals.
- [x] Reconcile the derived index: confirm the generated `context/index.json` carries the new
      contract entry with the correct `line_count`, repairing via the deploy's own regeneration
      rather than by hand-editing a generated file.
- [x] Run this task's own scoped touched-path check — `bash .claude/scripts/verify-touched.sh`
      with this task's own touched paths appended as explicit `PATH...` arguments (never the
      no-argument form, whose default derivation would sweep in concurrent siblings' edits) —
      read per-suite against the Measured Baseline: zero NEW failing suites.
- [x] Record explicitly, in this phase's own closing notes, that the complete gate set is
      **deferred to the orchestration close** (`/orchestrate`'s once-per-invocation batch gate
      stage), not independently run here, and that the scoped check above is this dispatch's own
      discharge. The complete set is owed once per invocation and never forgiven.
- [x] Confirm the working tree carries no residue outside this task's declared scope before the
      closing commit: `git status --short` shows only files this plan declared, and
      `git diff --staged` is reviewed before each targeted, explicit-file-list commit.

**Timing**: 1 hour

**Depends on**: 5, 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via the deploy script, an
  implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation if the
  deploy's own regeneration moves it

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` exits 0 (or its documented
  landed-with-notices code), and the four new or amended deployed artifacts above are present
  and match their source-store originals.
- `bash .claude/scripts/verify-touched.sh <this task's own touched paths>` read per-suite against
  the Measured Baseline: zero NEW failing suites, with the failing set contained in the four
  `known-failures.txt` rows recorded at starting commit `739009457`.
- The complete gate set is explicitly deferred to the orchestration close under `/orchestrate`,
  recorded as such in this phase's notes rather than run a second time here. On a standalone,
  non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead and read it per-gate against the same
  recorded baseline.
- `git worktree list` and `git worktree prune --dry-run` both clean — no ephemeral worktree
  leaked into the primary repository from any phase's suite run.

---


**Phase 7 Verification Notes**:

**Redeploy, attempt 1** (`timeout 540 bash .claude/scripts/deploy-headless.sh`): landed (`RESULT=landed_verify_red`, exit 3), with verify-deploy.sh's fast-gate battery reporting 2 of 41 checks failed -- these are a DIFFERENT, gate-level mechanism from the shell-suite known-failures.txt rows the plan's Measured Baseline tracks, and neither of the two matched the final scoped-check's two EXPECTED suite failures (see below):
- **Gate 22 (shellcheck lint)**: a genuine NEW finding this task itself caused -- Phase 1's added `cs1_out=...` test case in `test-deploy-baseline-lib.sh` omitted the `# shellcheck disable=SC1090` directive the three other identical `source "$LIB"`-in-a-subshell cases in that same file already carry (copy-paste oversight). **Fixed** by adding the missing directive (one line) and confirmed with `shellcheck -S warning` directly.
- **Gate 24 (dead-command-recommendation lint)**: timed out under its own 30s per-gate ceiling, flagged `[CONTENTION]` (host load 11.9-13.15, >= 2.0 threshold) on BOTH redeploy attempts. Ground-truthed by running the lint directly with a 300s bound (no ceiling): it completed and reported 99 genuine, **pre-existing** violations across 30 files (of 1417 scanned) -- none of which are files this task touched. Confirmed pre-existing via `git log`/`git show` against the starting commit `739009457` for a representative flagged file (`validate-context-budgets.sh`, last touched by unrelated tasks). **NOT fixed** -- a corpus-wide `/research`/`/plan`/`/implement`-reference cleanup backlog, wholly out of this task's scope. Recorded in `issues.jsonl` (`class: "pre-existing out-of-scope gate failure"`).

**Redeploy, attempt 2** (after the gate-22 fix, re-run under the same bounded-wait idiom): landed, verify-deploy.sh reported 1 of 41 failed (gate 24 only, same pre-existing out-of-scope condition above; gate 22 now clean).

**Deployed artifacts**: `.claude/scripts/slice-greenness.sh`, `.claude/scripts/tests/test-slice-greenness.sh` (confirmed still executable), `.claude/context/contracts/slice-greenness-check.md`, and the amended `.claude/commands/slice.md` all confirmed present and byte-identical to their source-store originals via direct `diff`. The derived `.claude/context/index.json` carries the new `contracts/slice-greenness-check.md` entry with `line_count: 170`, matching `index-entries.json` exactly -- reconciled automatically by the redeploy's own regeneration, never hand-edited.

**Final scoped touched-path check** (`verify-touched.sh --task-dir <this task's dir> <all 13 touched paths>`): the directly-selected narrowed set reported `56 passed, 2 failed (2 expected, 0 NEW), 1 skipped, 59 total` -- the two failures are `test-gate-cache-equivalence.sh` and `test-verify-deploy-context-budget.sh`, BOTH of the four `known-failures.txt` rows recorded in this plan's own Measured Baseline at the starting commit, confirmed EXPECTED and genuinely pre-existing (not caused by this task, and not the same thing as the gate-22/gate-24 fast-gate findings above, which are a separate, gate-numbered mechanism inside `verify-deploy.sh` rather than a shell test suite). The OWED `--cost-class free` fallback set (triggered by the two brand-new markdown files with no suite-by-class mapping) reported `101 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 101 total`. Combined `EXIT=1` is attributable solely to the two EXPECTED failures; **zero NEW findings** across the entire scoped run. `test-slice-greenness.sh` itself now resolves and runs through the deployed-tree `run-all.sh` backend for the first time in this task's history (previously invisible to it pre-redeploy, per Phases 2-4's own verification notes).

**The complete 41-gate `verify-deploy.sh` battery and the full shell-suite set are explicitly DEFERRED to the orchestration close** (`/orchestrate`'s once-per-invocation batch gate stage), never independently re-run here a third time -- the scoped check above is this dispatch's own discharge, per the dispatch's own Batch Gate Deferral directive. The owed, out-of-scope gate-24 condition is carried forward as a standing, unfixed pre-existing defect, never forgiven and never silently treated as resolved.

**Worktree/residue check**: `git worktree list` and `git worktree prune --dry-run` both clean (only the primary checkout listed, nothing to prune) after every suite run this phase triggered. `git status --short` before the closing commit shows only this task's own declared files, plus unrelated concurrent-sibling-task changes elsewhere in `specs/` (correctly left untouched).

## Testing & Validation

- [ ] `test-deploy-baseline-lib.sh` covers the new declared-command snapshot primitive's six
      behaviors, including the `[CLOSING-GATE-UNUSABLE]` synthesis and the honored `<run_dir>`.
- [ ] `test-slice-greenness.sh` exists, is executable, is classified in
      `suite-classification.data`, and is reported PASS (never `[SKIP]`) by `run-all.sh`.
- [ ] The skipped-no-command path is exercised against this repository's own real state (no
      `verification_scope` declared) and against a malformed declaration, and in neither case
      exits 0 or reads as green.
- [ ] Memoization is asserted mechanically by a side-channel capture counter, not by inspection:
      a shared base is captured once across a chain, and a cache hit captures zero times.
- [ ] `git worktree list` is unchanged before and after both a successful and an interrupted run.
- [ ] A finding present in base and slice is baseline; one present only in the slice is a new
      regression; one matching an out-of-chain sibling's declared glob is reclassified and names
      that sibling; one matching an in-chain sibling's glob is not.
- [ ] The series document is byte-identical (sha256) before and after every classification run.
- [ ] The two outcome classes (new regression versus undeclared dependency only) produce two
      distinct exit codes.
- [ ] Nothing under `agent-system/**` names a consuming-repository branch, slice, path, or tool,
      and nothing there carries a task-number reference or record-versioning language.
- [ ] Every phase's narrowed pass reports zero NEW failing suites against the Measured Baseline.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-greenness.sh` — the new repo-agnostic facility
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` — its suite
- A new exported `deploy_baseline_command_snapshot` in
  `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh`
- `agent-system/extensions/core/context/contracts/slice-greenness-check.md` — the contract
- Amendments to `agent-system/extensions/core/commands/slice.md` and
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- Declaration rows in `manifest.json`, `suite-classification.data`,
  `suite-selection-map.data`, and `index-entries.json`
- `specs/724_slice_greenness_check_repo_agnostic/records/superseded-tools-disposition.md` — the
  durable retire-both record
- The redeployed `.claude/` tree carrying all of the above

## Rollback/Contingency

Every phase is additive, and the only edits to existing behavior are one new exported library
function (Phase 1), comment-only text in `orchestrate-batch-gate.sh` (Phase 1), prose additions
to `commands/slice.md` (Phase 5), and documentation amendments (Phase 6). Nothing existing is
rewritten, so a rollback is a revert of this task's own commits followed by a redeploy.

- **Before any phase whose edit is risky**, take a non-reverting defensive checkpoint:
  `bash .claude/scripts/git-snapshot.sh 724 --no-revert`. The default (reverting) form belongs
  only to a genuine rollback, never to a routine checkpoint.
- **If a phase's narrowed pass shows a NEW failing suite**, fix forward against the recorded
  baseline; never discard uncommitted changes to reach a passing run.
- **If the ephemeral-worktree approach proves unworkable** against a consuming repository's own
  build assumptions, the contingency is not to widen the slice's base or to skip the capture:
  it is to report the condition as a named `[CLOSING-GATE-UNUSABLE]`-class finding and leave the
  verdict explicitly unproduced. A greenness facility that cannot measure must say so.
- **If `/slice` integration proves to cost more operator time than it returns**, Phase 5's prose
  is independently revertable: the script remains usable standalone, and reverting the command
  prose removes the automatic invocation without touching the facility.
