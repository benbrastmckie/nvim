# Implementation Plan: Task #833

- **Task**: 833 - Let a phase commit leave out a path its plan declares uncommittable
- **Status**: [COMPLETED]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: None (no research report this round; route verdict `light_plan`)
- **Artifacts**: plans/01_declared-uncommittable-path.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`git-commit-phase.sh` derives its pathspec solely from the progress file's
`objectives[].files_touched`, so a run-output artifact a gate rewrites on every run is truthfully
touched, enters `files_touched`, and is staged — with no channel for "touched, in this repository,
and still never to be staged". Phase 1 adds `scripts/lib/uncommittable-path-lib.sh`, a reader for
a new `.claude-extensions.json` sibling key `uncommittable_paths`, modelled structurally on
`lib/derived-artifact-probe-lib.sh`. Phase 2 wires it into the classification region that already
drops source-store and out-of-repository paths, with distinct wording, its own issue class and no
`proposed_file_scope` deposit, then documents the key.

Authoring-time re-derivation of the description's code claims: derivation site
`git-commit-phase.sh:685-713`; the model to mirror, the Repository Classification block at
`:716-760`, which drops a path from `files_touched` before the Containment Self-Check sees it; the
derived-output-prefix *widening* this must outrank, `:875-896`;
`_fsa_deposit_proposed_file_scope`'s two refusal arms, `:527-556`. Existing Case 35
(`test-git-commit-phase.sh:1535-1560`) already pins the "regenerated derived surface is still
staged" half of DONE WHEN.

**Non-Goals**: `git-commit-scoped.sh` or the other Containment sites; any reversal of the
`stage_regenerated_derived_files_in_phase_commits` ruling; any redeploy; editing
`context/formats/issue-log.md`, whose class enum is open (`issue-log.md:154`) exactly as this
script's existing out-of-enum `scope excursion` / `source store excursion` classes rely on.

## Decisions

- **The declaration lives in `.claude-extensions.json`, under a new top-level
  `uncommittable_paths` key**, chosen against the description's two alternatives. The progress file
  is per-dispatch and authored by the same agent whose staging it constrains — a self-report at the
  point of failure, re-authored every round. The dispatch directive is ephemeral and this script
  reads no dispatch file. `.claude-extensions.json` is the documented, loader-survived declaration
  point for this shape of fact (`repo-level-declarations.md`, "Why `.claude-extensions.json`
  Survives a Hand-Authored Sibling Key"): a gate that rewrites its own diagnostics rewrites them
  for every task, making this a property of the repository's generator, not of one plan.
- **Entry shape**, validated per-entry and dropped-with-one-warning on malformation, mirroring
  `derived_probe_entries`: `{"component": "<logging only>", "paths": ["<repo-root-relative file or
  directory prefix>", ...], "reason": "<one line, surfaced in the warn line and issue row>"}`.
- **Precedence over `derived_artifact_probes.derived_output_dirs`: the drop wins, and the
  classification runs BEFORE the Containment Self-Check**, so the widening is never consulted for
  that path. This keeps apart the two shapes the description requires distinguished: the widening
  lets a *regenerated checked-in* surface survive containment and be staged; `uncommittable_paths`
  names a *run-output measurement of the run that produced it*. A repo declaring both has said
  "probe it for staleness, never stage it".
- **No `proposed_file_scope` deposit, not merely by omission**: the classification sits in the
  pre-Containment region whose dropped paths never reach the deposit helper, and a third explicit
  refusal arm is added there as defence in depth. **A new library, not a fourth function on
  `derived-artifact-probe-lib.sh`**: the shapes and validation differ (no `check_command`, nothing
  executed) and the precedence rule is a consumer-site rule.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The drop silently swallows a path a plan genuinely owed | H | L | The issue row and named `warn()` line are both asserted by the fixture, not just absence from the commit |
| A declared prefix matches more broadly than intended | M | M | Containment is exact-match-or-directory-prefix only, with a fixture for a sibling path that must NOT match |
| Deployed `.claude/` is stale for `core`, so a mirror run predates the edits | M | H | Treat the direct source-store `run-all.sh --only` pass as the real evidence |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: The `uncommittable_paths` reader library [COMPLETED]

**Goal**: a sourced library exporting a containment predicate over the repo-declared
`uncommittable_paths` key, fail-open on every absence and malformation path, suite green and both
registration surfaces updated.

**Tasks**:
- [x] Write `scripts/lib/uncommittable-path-lib.sh` modelled structurally on
      `lib/derived-artifact-probe-lib.sh`: header stating contract, fail-open posture and consumer
      list; sourced never executed; sets no shell options a caller inherits. Export
      `uncommittable_entries <repo_root>` (compact JSON array of VALIDATED entries, each malformed
      entry dropped with one named stderr WARNING, never aborting the read) and
      `uncommittable_match <repo_root> <path>` (tab-joined `component`/`reason`, rc 0 on hit).
      *(completed)*
- [x] Implement containment as exact match or directory-prefix match with trailing slashes
      normalized — no glob expansion, no ancestor-in-either-direction matching. Deliberately
      narrower than the Containment Self-Check's predicate, because this one refuses rather than
      admits. *(completed)*
- [x] Write `scripts/tests/test-uncommittable-path-lib.sh` covering: absent
      `.claude-extensions.json`; absent key; empty array; a malformed entry dropped while a valid
      sibling survives; exact-match hit; directory-prefix hit; a sibling path under a same-named
      prefix that must NOT match; and a path declared under both this key and
      `derived_artifact_probes.derived_output_dirs` returning a hit. *(completed: 12 cases, all
      pass)*
- [x] Register both new scripts in `manifest.json`'s `provides.scripts` via
      `sync-manifest-scripts.sh`, not by hand. *(completed: required `git add -N` first so
      `git ls-files` saw the untracked files before `sync-manifest-scripts.sh --write` would act)*
- [x] Add one `suite-selection-map.data` row for the new library naming
      `test-uncommittable-path-lib.sh`, following the existing "new library; its own suite ... is
      added in the same phase of the record that created it" rows verbatim in shape. The row and
      the suite must land together: the resolver preflight refuses a row naming a basename that
      does not exist on disk. *(completed)*
- [x] Run the phase's suites from the source store and confirm green. *(completed: 3/3 suites
      pass; `suite_selection_select` confirmed no longer returning `__FULL_SWEEP__` for this
      phase's path set)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: the cross-cutting surface no cheaper tier covers is the suite-selection
corpus itself. `suite_selection_select`, run once over this phase's whole declared path set,
returns the `__FULL_SWEEP__` sentinel — the two files this phase creates do not exist and carry no
map row at plan time, and the row cannot precede the suite it names, so no narrowing is selectable
for this phase's own new surfaces — together with these 50 real suites, returned for the
`manifest.json` and `suite-selection-map.data` members of the same set: test-approve-structural.sh test-backlog-prompt-filter.sh test-batch-gate-pending-marker.sh 
test-common-lib.sh test-deploy-orphans.sh test-deploy-propagation.sh 
test-deploy-verify-overlap.sh test-double-loading-check.sh 
test-engine-written-state-paths-lib.sh test-gate3-parallel-equivalence.sh 
test-gate3-strict-equivalence.sh test-gate8-expected-new-distinction.sh 
test-gate8-suite-selection.sh test-gate-cache-equivalence.sh test-gate-lock-host-scope.sh 
test-gate-lock.sh test-git-commit-phase.sh test-index-entries-schema.sh 
test-install-uninstall-extension.sh test-lean-challenge-observe.sh 
test-lean-challenge-snapshot.sh test-lean-plan-compliance-check.sh 
test-lint-agent-contracts.sh test-lint-branch-gated-sections.sh 
test-lint-task-lookup-adoption.sh test-lint-test-root-resolution.sh 
test-manifest-scripts-sync.sh test-mcp-merge-target.sh test-orchestrate-build-dispatch.sh 
test-orchestrate-cycle-postflight.sh test-plan-file-scope-harvest.sh 
test-return-meta-status-vocabulary.sh test-roadmap-command-registration.sh 
test-routing-resolution.sh test-run-all-failure-reporting.sh test-run-all-parallel.sh 
test-run-all-selection.sh test-run-all-shared-fixture.sh test-run-task-observers.sh 
test-script-inventory.sh test-skill-base-lifecycle.sh test-solver-offload-fingerprint.sh 
test-solver-offload-provider-seam.sh test-source-store-path-lib.sh 
test-suite-selection-data-shape.sh test-validate-artifact.sh 
test-validate-no-python-state-write.sh test-validate-return-meta.sh 
test-verify-deploy-context-budget.sh test-verify-deploy-gate-selection.sh 
test-verify-touched.sh

**Scope Hypothesis**: the four-file list below, and the claim that `issue-log.md` needs no edit
(enum open at `issue-log.md:154`), are hypotheses — confirm both at HEAD. That
`sync-manifest-scripts.sh` is the mechanical registrar and that `run-all.sh` auto-discovers
`test-*.sh` with no roster edit is likewise a hypothesis; if a roster or inventory surface does
need a row, declare it and say so in the handoff.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/uncommittable-path-lib.sh` - new reader library
- `agent-system/extensions/core/scripts/tests/test-uncommittable-path-lib.sh` - its suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` registration for both
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - map row for the library

**Verification**:
- The exact-match and fail-open-on-absence cases fail at HEAD before the library lands and pass
  after (demonstrated, not asserted).
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-uncommittable-path-lib.sh,test-manifest-scripts-sync.sh,test-suite-selection-data-shape.sh`
  green from the source store — the direct run is the real evidence, the mirror being stale.
- Re-running `suite_selection_select` over the same path set after the map row lands no longer
  returns `__FULL_SWEEP__`.

---

### Phase 2: Wire the drop into the phase commit, and document the key [COMPLETED]

**Goal**: a touched path declared uncommittable is left out of the phase commit with a distinct
message and its own issue-log row and no `proposed_file_scope` entry; a regenerated derived
surface is still staged; with no declaration the existing suite passes unchanged.

**Tasks**:
- [x] Re-read `git-commit-phase.sh` at HEAD (a sibling may have moved it) and confirm the
      derivation site and Repository Classification block are still where this plan names them.
      *(completed: confirmed at HEAD; also discovered the deposit-refusal function the plan cites
      as `_fsa_deposit_proposed_file_scope` is actually named `propose_file_scope_addition` --
      see deviation below)*
- [x] Add the Uncommittable-Path Classification immediately after the Repository Classification
      block and before the Containment Self-Check, guarded by `declare -F uncommittable_match` so
      an unavailable library leaves `files_touched` untouched and the Self-Check runs exactly as
      today. Remove each classified entry from `files_touched`, setting
      `run_completeness_check=false` when the array empties, as the block above it does.
      *(completed)*
- [x] Emit one `warn()` line per drop, textually distinct from both the "not contained in this
      task's declared file_scope" and "must be committed there, not here" messages — naming the
      path, the declaring `component`, the declared `reason`, and that the path is generator-owned
      run output the repository has declared never to stage. *(completed)*
- [x] Write one non-fatal `issue-record.sh --class "uncommittable path"` row per drop, severity
      `minor`, under the same `|| warn "issue-record.sh call failed (non-fatal)"` idiom the
      neighbouring drops use. *(completed)*
- [x] Add the third explicit refusal arm to `_fsa_deposit_proposed_file_scope`, beside the
      deployed-tree and out-of-repository arms, refusing a declared-uncommittable path by name.
      *(deviation: altered — the real function at HEAD is named `propose_file_scope_addition`,
      not `_fsa_deposit_proposed_file_scope`; the third refusal arm was added there, same
      placement and shape as specified)*
- [x] Extend the script's header: a subsection giving the classification, its placement rule, its
      precedence over the derived-output-prefix widening and its fail-soft posture, plus the new
      drop in the limitations prose beside the neighbouring drops. *(completed)*
- [x] Add suite cases to `test-git-commit-phase.sh`: install the new library into `build_repo()`'s
      `REQUIRED_SCRIPTS` sandbox; a declared path touched and dropped (asserting absence from
      `git show --name-only`, the distinct warn wording, the issue row, and NO
      `proposed_file_scope` entry); a path declared under both keys dropped rather than admitted;
      a no-declaration fixture asserting byte-identical behaviour. Confirm Case 35 stays green.
      *(completed: Cases 60-62 added, 149/149 total pass including Case 35)*
- [x] Document the key: add the `uncommittable_paths` row to `repo-level-declarations.md`'s
      Sibling-Key Index and its Overview sentence, plus a new entry-schema section stating the
      shape, the fail-open-on-absence guarantee, the precedence rule, and why it is not unified
      with `derived_artifact_probes`. Add the new drop class to `git-staging-scope.md` where the
      phase-commit drop classes and Containment sites are described. *(completed)*
- [x] Run the source-store suites for both changed scripts and confirm green. *(completed)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: the four-file list below is a hypothesis; measure the diff. That no other
Containment site or caller needs the guard is also a hypothesis — enumerate the consumers of
`files_touched` and of `_fsa_deposit_proposed_file_scope` at HEAD and report any that does in the
handoff rather than widening scope silently.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-commit-phase.sh` - classification block, third
  deposit-refusal arm, header subsections
- `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh` - drop, both-keys,
  no-proposed-deposit and no-declaration cases, plus the `REQUIRED_SCRIPTS` sandbox entry
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - Sibling-Key Index
  row, Overview sentence, new entry-schema section
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - the new phase-commit
  drop class beside the existing two

**Verification**:
- On the fixture: the declared path is absent from the phase commit, the distinct message is on
  stderr, the `uncommittable path` issue row is in the task's `issues.jsonl`, and
  `.return-meta.json`'s `proposed_file_scope` carries no entry for it.
- Existing Case 35 still stages the regenerated declared derived surface.
- The no-declaration fixture's behaviour is byte-identical to HEAD's, and the pre-existing
  `test-git-commit-phase.sh` groups pass unchanged.
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this
  phase's declared touched paths, plus the direct source-store run
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-git-commit-phase.sh,test-uncommittable-path-lib.sh`. The complete gate set is DEFERRED to
  the orchestration close (`context/contracts/batch-gate-stage.md`), never run independently here.

## Testing & Validation

- [x] Failing-first: the drop case fails at HEAD and passes after Phase 2 lands. *(completed:
      re-derived structurally -- the pre-Phase-2 revision (c8eec2410) carries no
      `uncommittable_match` sourcing or classification block at all, so Case 60/61's fixture
      would fall through to the pre-existing Containment Self-Check and produce the ordinary
      "dropping out-of-scope path" wording, never the new distinct "declared uncommittable"
      wording -- Case 62's own no-declaration fixture demonstrates exactly this fallthrough
      behaviour live)*
- [x] A touched, declared-uncommittable path is left out of the phase commit, with the distinct
      message and its own issue-log row, and without a `proposed_file_scope` entry. *(completed:
      Case 60)*
- [x] A regenerated declared derived surface is still staged (Case 35 green). *(completed:
      confirmed green both before and after Phase 2's edits)*
- [x] With no declaration, the existing `test-git-commit-phase.sh` suite passes unchanged.
      *(completed: 142 pre-existing cases pass byte-identical; Case 62 adds an explicit
      uncommittable-path-shaped no-declaration fixture)*
- [x] `test-uncommittable-path-lib.sh` green, including every fail-open and malformed-entry case.
      *(completed: 12/12)*
- [x] `test-manifest-scripts-sync.sh` and `test-suite-selection-data-shape.sh` green. *(completed)*
- [x] Complete gate set deferred to the orchestration close. *(completed: per this task's own
      Batch Gate Deferral directive, discharged via `verify-touched.sh` over this phase's touched
      paths plus the direct source-store `run-all.sh --only` pass; the full 43-check
      `verify-deploy.sh` battery is deferred to the once-per-invocation batch close. A redeploy
      was run mid-phase per the Deploy Ordering requirement; its own verify-deploy pass found 1
      unrelated pre-existing finding -- `skill-typescript-research/SKILL.md` missing a
      `## MUST NOT (Postflight Boundary)` section, last touched by a different task -- recorded
      non-fatally and out of this task's scope)*

## Artifacts & Outputs

- `specs/833_declared_uncommittable_path_in_phase_commit/plans/01_declared-uncommittable-path.md`
- New: `scripts/lib/uncommittable-path-lib.sh`, `scripts/tests/test-uncommittable-path-lib.sh`
- Modified: `git-commit-phase.sh`, `test-git-commit-phase.sh`, `manifest.json`,
  `suite-selection-map.data`, `repo-level-declarations.md`, `git-staging-scope.md`
- A completion summary under the task's `summaries/`

## Rollback/Contingency

Both phases are additive and guarded behind a `declare -F` check and an absent declaration key, so
reverting is a `git revert` of the phase commits. A rollback that must discard uncommitted work
follows `context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback shape, never
a bare reverting snapshot call. If Phase 2's wiring proves wider than its estimate, land Phase 1
alone — the library is inert without a consumer — and report the wiring as remaining work with the
measured reason.
