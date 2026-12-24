# Implementation Plan: Task #905

- **Task**: 905 - Make lean-challenge-snapshot.sh carry a dotted declaration name, a variable-based Challenge block, and a variable line between two declarations
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/905_lean_challenge_snapshot_dotted_and_variable/reports/01_dotted_variable_fixes.md
- **Artifacts**: plans/01_dotted-name-variable-block-fixes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Three measured defects in `lean-challenge-snapshot.sh` reduce to two one-line widenings of the
script's shared, `os.environ`-exported pattern constants: `LEAN_IDENT_PATTERN` gains dotted
segments, and `LEAN_DECL_BOUNDARY_KW` gains `variable` (the dropped-variable-line and
`--compile` exit-74 symptoms are one root cause observed two ways). `LEAN_DECL_NAME_KW` stays
untouched: a `variable` must never contribute a name or have its body forced, exactly as
`abbrev`/anonymous `instance` already behave. Done when `--check` returns a verdict on a tree
holding a dotted name, `--compile` assembles a variable-based block unchanged, and each defect
has its own regression case in `test-lean-challenge-snapshot.sh`.

### Research Integration

Both fixes were verified live against a scratch copy in research. Two findings shape this plan:
(1) the `--compile` regression test must use the variable's identifier in **function-application
position**, or `autoImplicit` invents a same-shaped binder and the case passes even unfixed
(research reproduced this trap); (2) `challenge-snapshot.md` quotes the boundary-keyword literal
verbatim and goes stale the moment the constant changes.

No prior plan exists for this task, and no `roadmap_path` was provided in this dispatch
(roadmap consultation skipped).

## Goals & Non-Goals

**Goals**:
- Dotted names harvest, cross-validate, and record in full, with no false `--check` ambiguity,
  while a genuine same-name collision still exits 71.
- A `variable` line between two forced declarations survives verbatim into the assembled module,
  and the module compiles.
- One regression case per defect, with the file's own mutation-check and no-name pairings.

**Non-Goals**:
- Widening `LEAN_DECL_BOUNDARY_KW` to `structure`/`class`/`inductive`/`section`/`namespace`/
  `open`. Same mechanism, but the acceptance bar names `variable` only, and `section ... end`
  nesting would additionally need checking against `find_top_level_assign`'s brace-depth
  tracking. Separate follow-up.
- Any change to `LEAN_DECL_NAME_KW`, `extract_r1()`'s chunk loop, or the four consuming heredocs
  (all read the two constants via `os.environ`).
- Redeploying `.claude/**`. Edits land in the source store; deploy is a separate operation.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `--compile` case passes even unfixed via `autoImplicit` | H | H | Apply the variable's identifier as a function (`f n`), per R15-REAL's precedent; pair with the content assertion, which has no such trap |
| New cases pass vacuously | M | M | The two mutation checks (revert each constant, assert RED), per the file's R11/R22 convention |
| A sibling's `__WHOLE_TREE__` redeploy sweeps an unnarrowed `line_count` rewrite into one commit | M | M | Use the narrowed `--write --only` form the script's header prescribes for this shared-tree case |
| Widened ident pattern swallows trailing punctuation | M | L | Each dotted segment must begin with a non-digit word char, so a bare trailing `.` is never consumed; Goals-side sites are backtick-anchored |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Widen the two shared pattern constants and their own documentation [COMPLETED]

**Goal**: Both defects fixed at their root, with every surface quoting the changed constants
brought into step in the same commit.

**Tasks**:
- [x] Re-read the two target lines at HEAD (a sibling may have moved them), then widen
      `LEAN_IDENT_PATTERN` to `"[^\W\d][\w']*(?:\.[^\W\d][\w']*)*"` and add `variable` to
      `LEAN_DECL_BOUNDARY_KW`. Leave `LEAN_DECL_NAME_KW` exactly as it is. *(completed: lines
      confirmed unmoved at 239/267 before editing; `LEAN_DECL_NAME_KW` re-grepped byte-identical
      post-edit)*
- [x] Update the two adjacent in-script comment blocks (boundary-keyword enumeration, identifier
      shape) so neither contradicts the new constants. *(completed)*
- [x] Update `challenge-snapshot.md`: the verbatim `LEAN_DECL_BOUNDARY_KW = "..."` literal, the
      `## Surviving Model-Layer Fixtures` heading and prose (which enumerate the surviving set as
      `abbrev`/anonymous `instance`), and a note that dotted names are supported. *(completed:
      heading/prose widened to include `variable`; new `## Dotted Declaration Names` subsection
      added)*
- [x] Review both of that note's registration descriptions against the new content, concluding
      explicitly on each: the `index-entries.json` `summary`, whose parenthetical enumerates
      `(abbrev/anonymous instance)` and is expected to need `variable` added; and the lean
      `README.md` Observer-section reference, which names the record's design topics without
      enumerating the keyword set and is expected to need no change. *(completed: summary updated
      to `(abbrev/anonymous instance/variable)` plus a "dotted declaration names" mention;
      README.md Observer section confirmed unchanged, as expected)*
- [x] Regenerate the coupled `line_count` for the edited note, narrowed to this task's own path:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
      *(completed: discharged via `deploy-headless.sh`'s own line_count auto-repair pass, which
      corrected the lean extension's entry from `wc -l` before verify-deploy ran; confirmed
      463/463 exact match via `--check` afterward, so the narrowed `--write --only` invocation
      itself was unnecessary)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
covers this phase's whole declared path set (selector run once over all three paths; the
source-store form is deliberate, since `verify-touched.sh` resolves the deployed mirror first
and would test the pre-edit script).

**Scope Hypothesis**: two single-line constant edits, at lines 239 and 267 as of this plan's
starting commit, with `line_count: 443` the pre-edit value for the edited note; the implementer
confirms all three by grep/`jq` at HEAD before editing rather than trusting these figures.

**Files to modify**:
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` - the two constants and
  their adjacent design comments
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` - boundary
  literal, surviving-fixtures section, dotted-name note
- `agent-system/extensions/lean/index-entries.json` - that entry's `line_count` (regenerated,
  narrowed) and its `summary` (reviewed, updated if the review concludes so)

**Verification**:
- The 11-suite source-store run named in Tier Justification is green. A failure naming a file
  outside this phase's declared paths is recorded as a pre-existing baseline finding, with
  evidence each touched file passes individually, not as this phase's regression.
- `generate-context-line-counts.sh --check` reports no drift for the edited note's own entry
  (never narrowed, so other extensions' drift is a sibling's or a baseline finding).
- `grep` confirms `LEAN_DECL_NAME_KW` is byte-identical to its pre-edit value.

---

### Phase 2: One regression case per defect, with mutation and no-name pairings [IN PROGRESS]

**Goal**: Each defect has a case that is RED on the unfixed script and green on the fixed one,
in the existing suite's idiom.

**Tasks**:
- [x] Add a dotted-name fixture plan naming `` `Ok.adj` `` under `**Goals**:` and
      `theorem Ok.adj (n : Nat) : n = n := sorry` under `## Lean Challenge Statements`; build via
      `make_repo`, produce the manifest at `planned`, then populate `Theories/Basic.lean` with
      sibling `Ok.adj` and `Ok.good`. Assert `--check` exits 0 and `theorem_names` records the
      full `Ok.adj`. *(completed: Case R24, fixture `plan_dotted_name.md`)*
- [x] Add the paired invariant case: two files each declaring the full `Ok.adj` still exits 71
      naming both files. *(completed: Case R25)*
- [x] Add a variable-block fixture plan: a forced theorem, a `variable (f : Nat -> Nat)` line,
      then a second forced theorem applying `f` as a function. Assert via `--dry-run` that the
      assembled module holds the `variable` line verbatim in position, and via `--dry-run
      --compile` that compilation succeeds where it exited 74. *(completed: Case R26 (position),
      fixture `plan_variable_between.md`; Case R28 (compile, real toolchain present in this
      environment, not skipped))*
- [x] Add the "contributes no name" assertion: `f` never appears in `theorem_names` (per R13).
      *(completed: Case R27)*
- [x] Add two mutation checks in the file's idiom: reverting `LEAN_IDENT_PATTERN` to the dot-free
      class turns the dotted-name case RED; dropping `variable` from `LEAN_DECL_BOUNDARY_KW`
      turns the variable-block case RED. *(completed: Mutation (R24) and Mutation (R26), each
      with its own unaffected control, R1 and R11 respectively; Mutation (R24)'s RED signal
      surfaces as a "missing" exit 71 rather than the original "resolves to more than one
      declaration" wording, since only the --check site is mutated while the manifest itself is
      still produced by the fixed tool -- see the test file's own comment for the full
      explanation; still an equally conclusive RED proof of dependency on the widened pattern)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: exactly two new fixture files, named below; the implementer confirms the
directory's `plan_*` naming convention at HEAD and may land different filenames, in which case
the ones declared below simply do not materialize.

**Files to modify**:
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` - the new cases,
  invariant pairings, and two mutation checks
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_dotted_name.md` - new
  fixture (name is a hypothesis; follow the directory's own `plan_*` convention at HEAD)
- `agent-system/extensions/lean/scripts/tests/fixtures/challenge/plan_variable_between.md` - new
  fixture (same)

**Verification**:
- Scoped in-dispatch check (final phase, under `/orchestrate`): `bash
  agent-system/extensions/core/scripts/tests/run-all.sh --only test-lean-challenge-snapshot.sh`
  is green, every new case passing and both mutation checks observing RED. The source-store form
  is named for the same pre-redeploy reason as Phase 1.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch
  gate stage), not independently invoked by this phase.
- If `lean`/`lake` are absent from `PATH`, the `--compile` assertion skips loudly in the file's
  own skip idiom, never silently passing; the content assertion runs regardless.

## Testing & Validation

- [x] Every pre-existing case in `test-lean-challenge-snapshot.sh` still passes unchanged
      (research measured 53 green against the same change; re-measure at HEAD rather than
      carrying that figure forward). *(completed: re-measured at HEAD, 62 passed/0 failed total
      -- the pre-existing cases plus the 5 new R24-R28 cases and their 2 mutation+control pairs)*
- [x] The new cases fail pre-fix and pass post-fix, proven by the mutation checks, not asserted.
      *(completed: Mutation (R24) and Mutation (R26), both passing)*
- [x] A genuine two-file `Ok.adj` collision still exits 71; a genuine compile failure still exits
      74 (neither fix weakens a real detection). *(completed: R25 pins the two-file collision at
      71; R15/R15-REAL, unchanged, still pin a genuine compile failure at 74)*
- [x] `generate-context-line-counts.sh --check` reports no drift for the edited note.
      *(completed: 463/463 exact match, confirmed Phase 1)*

## Artifacts & Outputs

- Two widened constants plus updated design comments in `lean-challenge-snapshot.sh`
- Updated design record `challenge-snapshot.md` and its `index-entries.json` registration
- New regression cases and two fixture plans under `agent-system/extensions/lean/scripts/tests/`

## Rollback/Contingency

Both code changes are single-line and independently revertible: restoring either constant's
pre-edit string restores prior behaviour exactly, and the new cases then go RED — the mutation
checks' own designed signal. Nothing here requires discarding uncommitted work; for a defensive
checkpoint before Phase 1 use `bash .claude/scripts/git-snapshot.sh 905 --no-revert`, never the
reverting default form.
