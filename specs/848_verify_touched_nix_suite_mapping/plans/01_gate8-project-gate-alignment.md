# Implementation Plan: Task #848

- **Task**: 848 - Verify touched nix suite mapping
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: task 854 (satisfied — landed and deployed before this round)
- **Research Inputs**: specs/848_verify_touched_nix_suite_mapping/reports/01_nix-project-gates-mapping.md
- **Artifacts**: plans/01_gate8-project-gate-alignment.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `9a0858c3e`

## Overview

A Nix-only touched-path set escalates `verify-deploy.sh --gate8-touched` to the full, unnarrowed
shell battery because that entry point resolves touched paths through a bare
`suite_selection_select` call and treats the `__FULL_SWEEP__` sentinel as a fail-safe trigger,
with no awareness of a consuming repository's declared `verification_scope.project_gates`. This
plan closes that gap on the entry point that still has it — the sibling entry point
(`verify-touched.sh`) already honors `project_gates` — and documents the declaration pattern as
the stated rule for what a Nix-only edit should actually verify. Definition of done: a touched
path covered by a declared project gate no longer forces a Gate 8 full sweep; a touched path
covered by nothing still does; the nix extension's own rule file tells a consuming repository how
to declare the gate; and no surface in the tree still asserts the now-closed divergence.

### Research Integration

The research report re-verified the task description's premise against live post-854 code and
refuted half of it: `verify-touched.sh`'s own `__FULL_SWEEP__` escalation is already gone, so the
description's stated mechanism does not reproduce there. The symptom reproduces through
`verify-deploy.sh --gate8-touched`, byte-identical to its pre-854 shape. The report's
recommendations 2 and 3 (document the pattern; align the second entry point) and its
recommendation 4 (treat them as separable, ordered phases mirroring task 854's four-phase shape)
are adopted directly as this plan's structure. Its Decisions section's ruling that the task's
original landing target (`.nix` rows in `tests/suite-selection-map.data` /
`suite-selection-noclass.data`) is structurally invalid rather than merely weaker is adopted as
a Non-Goal below.

### Prior Plan Reference

No prior plan for this task.

### Roadmap Alignment

No `roadmap_path` and no `roadmap_flag` were provided in this dispatch's delegation context; no
roadmap consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- `verify-deploy.sh --gate8-touched` stops escalating to the full, unnarrowed battery for a
  touched path that a declared `verification_scope.project_gates` entry's `input_corpus` covers,
  and invokes that declared gate instead, folding its exit status into Gate 8's own verdict.
- The `input_corpus` prefix-matching logic lives in exactly one place, shared by both entry
  points, rather than being copied into a second script.
- `agent-system/extensions/nix/rules/nix.md` states the `project_gates` declaration pattern, with
  a Nix-flavored worked example, as the answer to "what should a Nix-only edit verify".
- Every surface asserting the now-closed divergence is corrected, including the registration
  description that enumerates it.

**Non-Goals**:

- No row is added to `agent-system/extensions/core/scripts/tests/suite-selection-map.data` or
  `suite-selection-noclass.data` for `.nix` paths. No suite in this corpus scans a consuming
  repository's flake/home-manager content, so such a row would be exactly the dishonest coverage
  both files' own headers forbid.
- Gate 8's existing fail-safe for a path covered by nothing at all is NOT replaced with
  `verify-touched.sh`'s `OWED` / zero-coverage-refusal semantics. See Decisions.
- No change to `suite_selection_select` itself, to `unmapped-fallback-lib.sh`, or to
  `verify-touched.sh`'s own classification order beyond the single-call-site refactor in Phase 1.
- This repository does not itself gain a `verification_scope.project_gates` declaration
  (confirmed at plan time: `jq '.verification_scope' .claude-extensions.json` -> absent). The
  mechanism is for consuming repositories to declare; adding one here is out of scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Changing Gate 8's unmapped-path handling regresses the existing fail-safe that `test-gate8-suite-selection.sh` Cases D and G explicitly pin | H | M | The Phase 1 design is strictly additive: the sentinel fallback is suppressed ONLY when a declared project gate covers the unresolved remainder. Cases D and G build fixtures with no `verification_scope` at all, so both must stay green WITHOUT edits — Phase 2 asserts that explicitly rather than rewriting them |
| Suppressing the escalation without invoking the covering gate creates a silent coverage hole — Gate 8 reports narrowed, and nothing ever runs the declared gate in that invocation | H | M | Phase 1 invokes the matched gate(s) once per gate from the invocation root, folding a non-zero exit into the gate verdict, mirroring `verify-touched.sh`'s existing invoker exactly. Phase 2 covers the non-zero-exit path, not only the suppression |
| A declared gate runs twice in one orchestration (once via `verify-touched.sh` in an implement dispatch, once via `orchestrate-batch-gate.sh`'s `--gate8-touched` at the close) | L | H | Accepted, and noted in Phase 1's own header comment: a project gate is a verification command, not a mutation, so a second run costs time and nothing else — and it is cheaper than the full battery it replaces. Not mitigated further |
| Duplicating the `input_corpus` prefix-matching loop into `verify-deploy.sh` lets the two entry points drift again in a different dimension | M | M | Phase 1 promotes the loop into `verification-scope-lib.sh` as a shared helper and rewires `verify-touched.sh` to call it, so there is one implementation with one test suite |
| A worked `project_gates` example in `nix.md` naming concrete `input_corpus` paths (`hosts/`, `modules/`) reads as a universal convention when it is per-repository | M | M | Phase 3 writes the example explicitly as a template with an inline note that `input_corpus` must name that repository's own actual Nix-relevant directories, matching how `repo-level-declarations.md` already frames the field |
| Phases 1-3 commit correct source-store edits that turn the deployed-vs-source drift gates red until the Phase 4 redeploy lands | M | H | Measured at plan time against starting commit `9a0858c3e`: gates 3 and 5 both PASS (`verify-deploy.sh --only-gate 3,5 <repo_root>` -> `PASS -- 3 check(s), 0 failure(s)`). Phases 1-3 therefore defer gates 3 and 5 BY NAME to Phase 4 rather than asserting an absolute pass on either |
| `verify-touched.sh` resolves its suites against the DEPLOYED `run-all.sh` mirror first, so naming it as evidence for a not-yet-redeployed source-store edit proves nothing | M | H | Every pre-redeploy phase's Tier Justification and verification criteria name the direct source-store run (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only ...`), never `verify-touched.sh`, until Phase 4 has redeployed |

## Decisions

- **The alignment is additive suppression, not fallback replacement.** Research recommendation 3
  reads as routing `--gate8-touched` wholesale through `suite_resolver_resolve` so an unmapped
  path lands in `verify-touched.sh`'s full `OWED` / zero-coverage-refusal classification. This
  plan declines the second half of that: Gate 8 keeps its full-sweep fallback for a path covered
  by nothing, and suppresses it only for a path a declared project gate covers. Grounds: the
  existing fallback is a deliberate, test-pinned fail-safe (`test-gate8-suite-selection.sh` Cases
  D and G, whose fixtures declare no `verification_scope`), and `orchestrate-batch-gate.sh` is a
  real caller that relies on Gate 8 as a close-time safety net. The narrower change resolves the
  measured Nix symptom in full — a repository that declares the gate stops sweeping — while
  leaving every repository that declares nothing exactly where it is today.
- **Gate 8 invokes the matched gate rather than merely reporting it.** Suppressing the escalation
  and attributing coverage to a command that never ran in that invocation would be the
  "dishonest coverage" class this codebase polices elsewhere. Invoking it, with a non-zero exit
  folding into the gate verdict, is what makes the suppression honest, and it is what
  "alignment with `verify-touched.sh`" actually means.
- **The shared helper's home is `verification-scope-lib.sh`, not `suite-resolver-lib.sh`.**
  `verification-scope-lib.sh` already owns every `verification_scope.*` reader, including
  `verification_scope_project_gates`, and `suite-resolver-lib.sh` already sources it. Placing a
  `project_gates` corpus-matching helper beside its own reader keeps both call sites on one
  source. Phase 1's Scope Hypothesis records the contingency if that placement turns out to
  create a sourcing-order problem in `verify-deploy.sh`'s lazy-source context.
- **No rows in the suite-map data files.** Adopted from the research report's own Decisions
  section; stated as a Non-Goal above.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Share the project-gate corpus matcher and wire it into Gate 8 [COMPLETED]

**Goal**: One shared `project_gates` corpus-matching helper, consumed by both touched-path entry
points, with `verify-deploy.sh --gate8-touched` suppressing its sentinel escalation for a
project-gate-covered path and invoking the covering gate instead.

**Tasks**:

- [x] Re-read the current post-854 state of `verify-touched.sh` lines ~385-445 (the inline
      `input_corpus` prefix-matching loop and the per-gate invoker) before editing; do not assume
      the pre-854 shape this task's description was written against. *(completed)*
- [x] Add a public helper to `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh`
      that takes a repo root and a path set and reports, per path, which declared gate (by
      declaration-order index and name) covers it — preserving the existing semantics exactly:
      `input_corpus` entries matched as repo-root-relative path PREFIXES (not globs), first
      declared matching gate wins. Name it in the established `verification_scope_*` style and
      document its output shape in the function's own header comment, as every sibling reader in
      that file already does. *(completed: function (g) verification_scope_classify_by_project_gates)*
- [x] Rewire `verify-touched.sh`'s inline loop to call the new helper, deleting the duplicated
      matching logic while leaving its `PROJECT-GATE` summary lines, its `UNRESOLVED_PATHS`
      pruning, and its per-gate invoker behaviorally identical. *(completed)*
- [x] In `verify-deploy.sh`'s `--gate8-touched` block, after `suite_selection_select` returns and
      before the sentinel branch decides, lazily source `verification-scope-lib.sh` from the same
      `$TARGET/agent-system/extensions/core/scripts/lib/` root the block already uses for
      `suite-selection-lib.sh`, degrading to today's behavior on a missing library exactly as
      that existing source does (a missing coordination library is never a reason to skip
      verification). *(completed)*
- [x] Partition the touched set: for each touched path, determine whether a declared gate covers
      it via the new helper. Suppress the sentinel escalation only when every path that would
      have contributed the sentinel is project-gate-covered; if any uncovered path remains,
      preserve today's full-sweep fallback unchanged. *(completed: via suite_selection_unmapped's exact remainder, all-or-nothing)*
- [x] Invoke each matched gate once (never once per path) from `$TARGET`, honoring its
      `accepts_paths` field the same way `verify-touched.sh` does, and fold a non-zero exit into
      Gate 8's own failure accounting rather than discarding it. *(completed: GATE8_PROJECT_GATE_RC folded via a dedicated fail() call)*
- [x] Emit a `Note:` line naming the covering gate(s) and the suppressed escalation, distinct in
      wording from the existing sentinel-fallback Note so a reader (and a test) can tell the two
      outcomes apart. *(completed)*
- [x] Verify the narrowed run is still forced onto `GATE_DIRTY_LIST` (the existing
      cache-write-ineligibility guard immediately below the block) in the new suppression path,
      not only in the pre-existing `GATE8_NARROWED=true` path. *(completed: confirmed the existing force is keyed on GATE8_NARROWED alone, already true in the new branch)*
- [x] Update `verify-deploy.sh`'s own "Gate 8 touched-paths narrowing" header section to
      cross-reference `verify-touched.sh` and `lib/suite-resolver-lib.sh` by name, so the two
      surfaces stop being discoverable only by reading a third file. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-check-task-references.sh,test-claude-refresh-matcher.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-verify-overlap.sh,test-deploy-verify-wiring.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-gate-contention-tagging.sh,test-gate-lock.sh,test-gate-out-self-attribution.sh,test-gate-registry-resolution.sh,test-gate-slow-bucket-split.sh,test-lint-branch-gated-sections.sh,test-lint-hook-registration-paths.sh,test-lint-json-channel-discipline.sh,test-lint-shellcheck-parallel.sh,test-lint-task-lookup-adoption.sh,test-lint-unit-integration-boundary.sh,test-lint-verdict-extraction-anchoring.sh,test-measure-gate-costs.sh,test-option-render.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-predispatch-review.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-slice-gate-forecast.sh,test-slice-series.sh,test-suite-resolver-lib.sh,test-suite-selection-data-shape.sh,test-validate-artifact.sh,test-verification-scope-lib.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection-crash-net.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh`
— that is the selector's complete output, run once over this phase's whole declared path set
(44 real suites, no sentinel), and the source-store invocation form is named deliberately
because this phase's edits are not yet redeployed.

**Scope Hypothesis**: The helper is asserted to belong in `verification-scope-lib.sh` and the
edit is asserted to span four files. The implementer confirms this by checking, at HEAD, that
`verify-deploy.sh`'s lazy-source context can source `verification-scope-lib.sh` without a
circular or ordering conflict against the `suite-selection-lib.sh` source already there; if it
cannot, the contingency is to place the helper in
`agent-system/extensions/core/scripts/lib/suite-resolver-lib.sh` instead (declared below) and
record the deviation.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` - new shared project-gate corpus-matching helper beside its existing `verification_scope_project_gates` reader
- `agent-system/extensions/core/scripts/verify-touched.sh` - replace the inline prefix-matching loop with a call to the new helper; behavior unchanged
- `agent-system/extensions/core/scripts/verify-deploy.sh` - `--gate8-touched` project-gate awareness, gate invocation, new Note line, header cross-reference
- `agent-system/extensions/core/scripts/lib/suite-resolver-lib.sh` - CONTINGENCY ONLY: alternative home for the helper if the sourcing-order check above fails

**Verification**:

- The complete 44-suite set named in this phase's Tier Justification above passes under
  `run-all.sh --only`, run from the source store so it exercises this phase's own edited copies
  rather than the deployed mirror.
- `bash -n` clean on all three (or four) edited shell files, and `shellcheck` clean on each.
- Gates 3 and 5 (the deployed-vs-source drift gates, `input_corpus` naming both `@extensions` and
  `.claude`) are DEFERRED BY NAME to Phase 4, the redeploy phase. Both were measured PASS at
  starting commit `9a0858c3e`; this phase's committed-but-undeployed source edits are expected to
  turn them red until Phase 4 runs, so no absolute pass is asserted on either here.

---

### Phase 2: Cover the new Gate 8 behavior and pin the preserved fail-safe [COMPLETED]

**Goal**: Test coverage for the project-gate suppression path, the gate's non-zero exit folding
into Gate 8's verdict, and an explicit assertion that the uncovered-path fail-safe is unchanged.

**Tasks**:

- [x] Add a case to `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh`
      whose fixture writes a `.claude-extensions.json` declaring one
      `verification_scope.project_gates` entry whose `input_corpus` covers the otherwise-unmapped
      touched path, asserting: the run narrows rather than falling back, the new Note line names
      the covering gate, the stub receives the mapped path's `--only` set (never full discovery),
      and the declared gate's command actually ran. *(completed: Case H)*
- [x] Add a companion case asserting that a declared gate exiting non-zero fails Gate 8 rather
      than being swallowed. *(completed: Case I)*
- [x] Add a case covering the mixed remainder: one project-gate-covered unmapped path AND one
      uncovered unmapped path in the same touched set must still fall back to the full,
      unnarrowed battery — the suppression is all-or-nothing on the sentinel-contributing
      remainder. *(completed: Case J)*
- [x] Re-run Cases D and G unmodified and confirm both still pass. If either needs an edit to
      stay green, Phase 1's design is not additive and the deviation is recorded rather than the
      test rewritten to match. *(completed: both pass unmodified, confirming Phase 1's design is additive)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` with
      direct coverage of the new helper: a covering prefix, a non-covering path, declaration-order
      precedence when two gates both match, and the absent-`verification_scope` default. *(completed)*
- [x] Re-run `test-verify-touched.sh` and confirm its existing Case M (declared gate covers an
      otherwise-unmapped path) and Case O (non-covering declared gate leaves `OWED` and the
      zero-coverage refusal intact) still pass after Phase 1's refactor, unmodified. *(completed: all 35 cases pass, including M, N, O, P)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-gate8-suite-selection.sh,test-suite-selection-data-shape.sh,test-verification-scope-lib.sh,test-verify-touched.sh`
— that is the selector's complete output, run once over this phase's whole declared path set
(four real suites, no sentinel); the edits are confined to test files with no externally visible
signature change, and the source-store invocation form is named because Phase 1's edits are not
yet redeployed.

**Scope Hypothesis**: Three new cases in `test-gate8-suite-selection.sh` plus one extension to
`test-verification-scope-lib.sh` are asserted to be the whole coverage delta, and Cases D, G, M
and O are asserted to need no edit. The implementer confirms both by running the suites at HEAD
after Phase 1 lands and comparing against this assertion before writing anything.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` - three new cases (suppression, non-zero gate exit, mixed remainder); Cases D and G expected unchanged
- `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` - direct coverage of the new shared helper
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` - re-run only; expected unchanged, listed because a refactor-forced edit here is a real possibility

**Verification**:

- The four suites named in the Tier Justification all pass when run from the source store.
- Cases D, G, M and O pass with no edit to their assertions; any edit to them is recorded as a
  deviation.
- `shellcheck` clean on each edited suite.
- Gates 3 and 5 are DEFERRED BY NAME to Phase 4 (measured PASS at `9a0858c3e`; see Phase 1).

---

### Phase 3: State the rule and correct the surfaces that assert the divergence [COMPLETED]

**Goal**: `nix.md` tells a consuming repository what a Nix-only edit should verify and how to
declare it; no surface still asserts the two-entry-point divergence Phase 1 closed.

**Tasks**:

- [x] Add a subsection to `agent-system/extensions/nix/rules/nix.md`'s existing
      `## Testing and Verification` section stating that the orchestrator-level answer for a
      Nix-only touched-path edit is a declared `verification_scope.project_gates` entry in the
      consuming repository's own `.claude-extensions.json`, with a worked example naming
      `nix flake check` as the gate command. *(completed)*
- [x] Write that example explicitly as a template: an inline note that `input_corpus` must name
      THAT repository's own actual Nix-relevant directories (the example's `flake.nix`, `hosts/`,
      `modules/` are illustrative, not a convention), and that `input_corpus` entries are matched
      as repo-root-relative path prefixes, not globs. *(completed)*
- [x] Cross-reference `context/standards/repo-level-declarations.md`'s
      `verification_scope` entry schema from the new subsection rather than restating the field
      schema there. *(completed)*
- [x] Rewrite `agent-system/extensions/core/context/standards/repo-level-declarations.md`'s
      "Two entry points, diverging unmapped-path behavior" paragraph (currently lines ~259-268).
      Its central claim — that `verify-deploy.sh --gate8-touched` falls through to the sentinel
      where `verify-touched.sh` classifies — is false once Phase 1 lands. State what remains true
      instead: both entry points now honor `project_gates`, and they still differ in what they do
      with a path covered by NOTHING (bounded classification plus loud refusal vs. the full-sweep
      fail-safe), which is a deliberate difference rather than a gap. *(completed)*
- [x] Reach a stated conclusion on this note's registration descriptions, having read both
      against the rewritten content: (a) `index-entries.json`'s `summary` for
      `standards/repo-level-declarations.md` explicitly enumerates "the
      verify-touched.sh/verify-deploy.sh --gate8-touched two-entry-point note" and is therefore
      overturned by the rewrite above — update that clause; (b) no `README.md` row exists for this
      note (confirmed at plan time: `grep -n repo-level-declarations
      agent-system/extensions/core/README.md` returns nothing), so no README edit is owed —
      re-confirm at HEAD before concluding the same. *(completed: re-confirmed at HEAD, still no README row; index-entries.json summary clause rewritten)*
- [x] Leave `index-entries.json`'s derived `line_count` for
      `standards/repo-level-declarations.md` to Phase 4's redeploy, which repairs it as a side
      effect. Declared here because this phase moves the quantity. *(completed: left untouched for Phase 4)*
- [x] *(deviation: altered — a fresh `grep -rn "gate8-touched" agent-system/ --include=*.md` sweep
      found one more surface describing `--gate8-touched`'s own fallback condition without
      mentioning project-gate awareness:
      `agent-system/extensions/core/context/standards/shell-script-testing.md`'s
      "Gate 8's own touched-paths narrowing" section. It does not frame the two entry points as
      diverging (no comparison to `verify-touched.sh` there), so it is not strictly "asserting
      the closed divergence" this phase's Goal targets, but leaving it silent on project-gate
      awareness would be stale. Added a short clause plus a cross-reference to
      `repo-level-declarations.md`'s "Two entry points" note, widening file_scope by this one
      path via `update-task-status.sh preflight --file-scope-add` before committing.)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
— that is the selector's complete real-suite output, run once over this phase's whole declared
path set; the output is MIXED (those nine real suites alongside the sentinel, contributed by
`rules/nix.md`, which no suite maps), so this claim names the real suites and does not reproduce
the sentinel, and the sentinel's own markdown sub-case (b) gate subset is folded into the
criteria below under its gate-3 deferral.

**Scope Hypothesis**: Three files are asserted to carry every assertion of the closed divergence,
and `rules/nix.md` is asserted NOT to be registered in any `index-entries.json` (confirmed at plan
time: `grep -rn "rules/nix.md" agent-system/extensions/*/index-entries.json` returns nothing).
The implementer confirms both at HEAD with an independent sweep — `grep -rn "gate8-touched"
agent-system/ --include=*.md` and a fresh `index-entries.json` lookup — before concluding the file
list is complete.

**Files to modify**:

- `agent-system/extensions/nix/rules/nix.md` - new `project_gates` subsection under `## Testing and Verification`, with a template-flavored worked example
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - rewrite the "Two entry points, diverging unmapped-path behavior" paragraph to state what remains true
- `agent-system/extensions/core/index-entries.json` - update the `summary` clause for `standards/repo-level-declarations.md` that enumerates the two-entry-point note; its derived `line_count` is reconciled in Phase 4

**Verification**:

- The complete nine-suite real-suite set named in this phase's Tier Justification above passes
  under `run-all.sh --only`, run from the source store.
- `jq -e . agent-system/extensions/core/index-entries.json` parses.
- Gate 4 (task-reference lint) passes at full repo scope:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`.
  Gate 4 is not a deployed-vs-source drift gate and was green at `9a0858c3e`, so an absolute pass
  is correct here. True-read note: this invocation deliberately resolves the DEPLOYED
  `verify-deploy.sh`, whose source-store copy Phase 1 edited; that edit is confined to the
  `--gate8-touched` block and cannot affect gate 4's behavior, and the true read of the Phase 1
  edit itself is Phase 2's direct source-store suite run plus Phase 4's post-redeploy check —
  never this gate-4 invocation.
- Gates 3 and 5 are DEFERRED BY NAME to Phase 4 (measured PASS at `9a0858c3e`; the `line_count`
  staleness this phase's own markdown edits introduce is precisely what Phase 4's redeploy
  repairs).
- A fresh `grep -rn "gate8-touched" agent-system/ --include=*.md` surfaces no remaining prose
  asserting the closed divergence.

---

### Phase 4: Redeploy and confirm no residual drift [COMPLETED]

**Goal**: The deployed `.claude/` tree matches the source store, the derived `line_count` values
are reconciled, and the complete gate set is accounted for.

**Tasks**:

- [x] Confirm every Phase 1-3 source-store edit is committed before redeploying. *(completed)*
- [x] Redeploy with the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool `timeout`
      parameter raised to 600000 (not its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1. *(completed: RESULT=landed_verify_clean, 43 check(s), 0 failure(s))*
- [x] Re-check the derived `line_count` values for the markdown files Phase 3 edited. If the
      redeploy's own auto-repair left any stale, run
      `bash .claude/scripts/generate-context-line-counts.sh --write` — noting that this tool runs
      from the deployed tree but writes BACK into the source store, producing a second
      source-store edit that lands after the first redeploy, and therefore requires re-running
      `deploy-headless.sh` a second time as a genuinely new final step rather than treating it as
      a trailing fix. *(completed: the single deploy-headless.sh run already reconciled both stale line_count values (shell-script-testing.md 1611->1618, repo-level-declarations.md 934->942); no second source-store edit, so no second redeploy was needed)*
- [x] Run the scoped touched-path check over this task's whole touched-path set, now that a
      redeploy has landed and `verify-touched.sh`'s deployed-mirror resolution is honest.
      *(completed; see this phase's verification notes for the 3 pre-existing, deployed-mode-structural, task-unrelated failures found and independently verified)*
- [x] Confirm gates 3 and 5 — deferred by name from Phases 1, 2 and 3 — are green again, matching
      the plan-time baseline measured at starting commit `9a0858c3e`. *(completed: PASS -- 3 check(s), 0 failure(s))*

**Timing**: 30 minutes

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/core/index-entries.json` - derived `line_count` reconciliation for the files Phase 3 edited

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5 /home/benjamin/.config/nvim` passes,
  matching the plan-time baseline (`PASS -- 3 check(s), 0 failure(s)` at `9a0858c3e`). This is the
  discharge point for the deferral every earlier phase recorded.
- `bash .claude/scripts/verify-touched.sh <this task's touched paths>` passes — legitimately named
  here, and only here, because the redeploy has landed and its deployed-mirror resolution now
  reflects this task's own edits.
- Under `/orchestrate`, the complete gate set is DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not invoked independently by this phase; the scoped
  checks above are this dispatch's own in-dispatch obligation. On a standalone, non-orchestrated
  run with no orchestration close to defer to, `bash .claude/scripts/verify-deploy.sh` runs in
  full here instead.

## Testing & Validation

- [x] `test-gate8-suite-selection.sh` passes with its three new cases and with Cases D and G
      unmodified.
- [x] `test-verification-scope-lib.sh` passes with direct coverage of the new shared helper.
- [x] `test-verify-touched.sh` passes unmodified, Cases M and O included, after the Phase 1
      refactor.
- [x] `test-verify-deploy-gate-selection.sh` passes.
- [x] `test-index-entries-schema.sh` passes and `index-entries.json` parses.
- [x] `shellcheck` clean on every edited shell file.
- [x] Gates 3 and 5 green after the Phase 4 redeploy, matching the `9a0858c3e` baseline.
- [x] No `.nix` row added to either suite-map data file (negative check:
      `grep -n nix agent-system/extensions/core/scripts/tests/suite-selection-map.data agent-system/extensions/core/scripts/tests/suite-selection-noclass.data`
      still returns nothing).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` - shared project-gate corpus matcher
- `agent-system/extensions/core/scripts/verify-deploy.sh` - project-gate-aware `--gate8-touched`
- `agent-system/extensions/core/scripts/verify-touched.sh` - refactored onto the shared helper
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` - three new cases
- `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` - helper coverage
- `agent-system/extensions/nix/rules/nix.md` - the stated rule for a Nix-only edit
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - corrected two-entry-point paragraph
- `agent-system/extensions/core/index-entries.json` - corrected `summary`, reconciled `line_count`
- `specs/848_verify_touched_nix_suite_mapping/summaries/01_*-summary.md` - completion summary

## Rollback/Contingency

Each phase commits independently, so reverting is per-phase via `git revert` of that phase's own
commit — no working-tree discard is needed and none is planned. If Phase 1's suppression turns
out not to be additive (Cases D or G go red in Phase 2), the correct response is to revert Phase
1's `verify-deploy.sh` hunk alone, keeping the shared helper and the `verify-touched.sh`
refactor, and re-scope the Gate 8 half; the nix documentation in Phase 3 stands on its own,
because `verify-touched.sh` already honors `project_gates` without any Gate 8 change. If a
genuine working-tree rollback becomes necessary, follow `context/contracts/recovery.md`'s
rollback rung for the exact snapshot-then-rollback invocation, including its out-of-scope
override flag — never a bare precautionary `git-snapshot.sh` as a start-of-phase default.
