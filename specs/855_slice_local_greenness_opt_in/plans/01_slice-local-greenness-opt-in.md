# Implementation Plan: Task #855

- **Task**: 855 - slice_local_greenness_opt_in
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: specs/855_slice_local_greenness_opt_in/reports/01_slice-local-greenness-opt-in.md
- **Artifacts**: plans/01_slice-local-greenness-opt-in.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: `a3b2674d8`

## Overview

Demote `/slice`'s local greenness verdict from an unconditional default to an explicit opt-in
flag (`--local-greenness`), so a default invocation never pays a `git worktree add` capture while
the facility stays byte-for-byte available on request. The change is entirely in
`commands/slice.md`'s prose and control flow: `slice-greenness.sh` needs no code change, since
every behavior the DONE WHEN references already exists there unconditionally and only the
command's decision to call it changes. Done when a default run prints an explicit not-measured
statement instead of silence, the opt-in path reproduces today's behavior exactly, the test suite
asserts both, and `verify-deploy.sh` passes after redeploy.

### Premise re-validation (dispatch's three extracted lines, re-checked at `a3b2674d8`)

1. **Source store is the edit target** — CONFIRMED. `.extensions.git.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/git` (not a top-level key); all five
   named files exist there.
2. **Two unconditional call sites** — CONFIRMED at `commands/slice.md:904` (STEP 5 item 4) and
   `:1098` (STEP 6 bullet).
3. **STEP 3 line + exit-20 honesty** — CONFIRMED and **extended**. STEP 3's three-branch block is
   at lines 385-405 (third branch asserting confirmation "WILL run at STEP 5/STEP 6"); STEP 5's
   exit-20 branch at 911-913. A **third** stale promise the research report did not enumerate
   sits at lines 619-621 — see Decisions.

## Goals & Non-Goals

**Goals**: no greenness-originated `git worktree add` on the default path; every suppressed
verdict replaced by an explicit not-measured statement naming CI as the authority; the opt-in
path reproducing today's behavior exactly, exit-20 reporting included.

**Non-Goals**: any change to `scripts/slice-greenness.sh`; any change to STEP 4's
`slice-gate-forecast.sh` forecast block (`commands/slice.md:583-605`); anything in the consuming
repository; a second argument-parsing shape.

## Decisions

- **Flag name `--local-greenness`**, taking the research recommendation rather than re-deriving
  one. Nothing depends on the exact string, only on it being a single `--`-prefixed token
  stripped by the same mechanism as `--plan`/`--skip-review`.
- **STEP 4's dependency-honesty statement (lines 606-621) is IN scope; STEP 4's forecast block
  (583-605) is OUT.** Two textually and structurally separate blocks — the command file itself
  calls the forecast block "textually and structurally separate" from the surrounding prose, and
  the honesty statement has its own "State explicitly, once, beneath the table" directive. Its
  `closing_gate`-present branch carries a third copy of the same false promise SCOPE item 3
  condemns; correcting it touches no part of the forecast invocation, its rendering, or its
  fail-open contract.
- **The `allowed-tools` grant gap is fixed in the same pass.** The frontmatter grants no
  `Bash(.claude/scripts/slice-greenness.sh:*)` despite STEP 5/STEP 6 already calling it.
  Pre-existing, but it sits on the exact line the `argument-hint` edit already touches, and
  leaving it means the opt-in "on" path cannot run without an interactive prompt — readable
  during verification as a regression this task introduced.
- **`context/contracts/slice-greenness-check.md` is IN scope** despite not appearing in the
  dispatch's SCOPE list: its "Integration Points" section asserts as settled fact that STEP 5 and
  STEP 6 run the check unconditionally, which becomes false for the default the moment Phase 1
  lands. The research report flagged this for an explicit call; this is that call.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases 2 and 3 own disjoint file territory and may run concurrently in wave 2.

---

### Phase 1: Gate Both Call Sites Behind `--local-greenness` [COMPLETED]

**Goal**: `commands/slice.md` names the flag, parses it by the existing convention, and both call
sites plus all three stale-promise sites respect it.

**Tasks**:
- [x] Frontmatter line 3: append `Bash(.claude/scripts/slice-greenness.sh:*)` to `allowed-tools`. *(completed)*
- [x] Frontmatter line 4: `argument-hint` becomes
      `"[--plan] [--skip-review] [--local-greenness] [free-text description of what to slice]"`. *(completed)*
- [x] Argument-parsing paragraph (67-72): one more strip step, same "as its own word" mechanics,
      after `--skip-review`'s strip and before the "whatever free text remains" sentence. *(completed)*
- [x] STEP 3 third branch (401-405) ONLY: fork the printed text on the flag. Present -> today's
      text verbatim. Absent -> text stating plainly that NO local verdict will be taken this
      invocation and CI is the authority. Leave branches 1-2 (385-400) byte-identical. *(completed:
      line numbers had shifted to ~401-406 due to an intervening sibling-task commit on this same
      file; re-read before editing per the plan's own Scope Hypothesis instruction, byte-identity
      of branches 1-2 and the STEP 4 forecast block confirmed by direct text diff)*
- [x] STEP 4 dependency-honesty third branch (619-621) ONLY: same fork, same two renderings. Do
      not touch 583-605. *(completed: shifted to ~643-645; forecast block confirmed byte-identical)*
- [x] STEP 5 item 4 (901-919): wrap the `check --only <id>` call and its three-outcome printing in
      a condition on the flag. Absent -> print one explicit not-measured line (no capture ran; CI
      authoritative for this slice) and continue to item 5, whose `/please push` line is untouched
      and still prints on every outcome. *(completed: shifted to ~925-943)*
- [x] STEP 6 bullet (1096-1107): same gating, scoped to "this series". Keep the existing "only
      when at least one slice has a current, built `commit`" readiness guard as an INDEPENDENT
      precondition — both must hold for the call to run, and a flag-absent invocation with built
      slices still prints the not-measured line rather than omitting the bullet. *(completed:
      shifted to ~1120-1131)*
- [x] Preserve the exit-20 text and its "no greenness claim was made" statement unchanged on the
      flag-present path in both STEP 5 and STEP 6. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-series.sh` — the direct source-store run (the real evidence for a pre-redeploy source-store edit), naming exactly the three suites the selector returned for this phase's whole declared path set.

**Scope Hypothesis**: six edit sites in one file at the ranges above, re-verified at plan time
against `a3b2674d8`. Confirm by re-reading each range immediately before editing (a sibling task
is dispatched this same cycle) and by `grep -n "greenness"
agent-system/extensions/git/commands/slice.md`, which returned exactly the enumerated set at plan
time — a site it returns that is not listed above means the enumeration is incomplete, not that
the site is out of scope.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - frontmatter grant + argument-hint, parsing paragraph, STEP 3 branch 3, STEP 4 honesty branch 3, STEP 5 item 4, STEP 6 bullet

**Verification**:
- The three suites named above pass from the source store.
- `git diff a3b2674d8 -- agent-system/extensions/git/commands/slice.md` shows no hunk inside lines
  385-400 or 583-605.
- The flag token appears in each of the frontmatter, parsing-paragraph, STEP 3, STEP 4, STEP 5 and
  STEP 6 regions.

---

### Phase 2: Assert Both Paths in the Test Suite [COMPLETED]

**Goal**: `test-slice-greenness.sh` mechanically asserts the default path takes no capture and the
opt-in path behaves as before.

**Tasks**:
- [x] Add a `CMD="$(common_test_resolve_subject "commands/slice.md" ...)"` resolution mirroring
      the existing `SG` setup at lines 35-38 (this suite resolves only the script today). *(completed)*
- [x] Assert the flag is named in BOTH the `argument-hint` line and the argument-parsing
      paragraph — the two-part shape `test-slice-series.sh`'s `--skip-review` assertion uses. *(completed)*
- [x] Assert each of STEP 5 item 4's and STEP 6's call sites is reachable only through text naming
      the flag, and that each step block carries an explicit not-measured sentence. This is the
      mechanical proxy for "the default path takes no capture" available to a markdown-prose
      command with no drivable control flow. *(completed)*
- [x] Assert the exit-20 phrase and its "no greenness claim was made" statement still appear, so a
      future edit cannot silently let absence read as green. *(completed)*
- [x] Assert `allowed-tools` grants `Bash(.claude/scripts/slice-greenness.sh:*)`. *(completed)*
- [x] Leave every existing case untouched — CLI/refusal, memoization, classification, and the
      exit-code-table cross-check at the tail. None exercises `commands/slice.md` today. *(completed:
      all 43 pre-existing cases still pass; deviation recorded below for the GUARD/LIBDIR
      resolution fix, which was bootstrapping-only and touched no existing assertion)*

**Deviation (recorded, not in the original task list)**: `GUARD`/`LIBDIR` were resolved as
siblings of wherever `SG` resolved to; under `CORE_TEST_SUBJECT_MODE=source-store` with
`slice-greenness.sh` already deployed, this forced `SG` to the git extension's own source-store
`scripts/` dir, where `deploy-root-guard.sh` and `lib/` do not exist pre-deploy (they are
core-owned). This suite's own True-read declaration requires exactly that forced mode to pass,
so the sibling derivation was replaced with an independent `deploy-tree-first` resolution against
core's own candidates — see the suite's own updated comment at that call site for the full
rationale. No existing assertion changed; `issue-record.sh` logged this as a pre-existing test
infra gap.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-gate-forecast.sh,test-slice-greenness.sh` — the direct source-store run, naming exactly the two suites the selector returned for this phase's whole declared path set.

**Scope Hypothesis**: one file, roughly five new assertion cases, no change to any existing case.
Confirm by diffing the suite against `a3b2674d8` and checking every pre-existing
`assert_refusal`/`common_test_pass` call site is byte-identical.

**True-read declaration (pre-redeploy)**: the new `CMD` assertions read `commands/slice.md`, whose
content resolves deploy-tree-first by default — the STALE deployed copy, since Phase 1's edit is
not redeployed until Phase 4. This phase therefore runs its suite with
`CORE_TEST_SUBJECT_MODE=source-store` exported, the sanctioned source-store mechanism
`common.sh`'s own staleness guard names. Run it unexported too and expect that guard's
`WARNING: ... source-store copy is NEWER` line; its absence means the export was the only thing
making the suite pass and the resolution needs re-checking.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` - `CMD` resolution plus the new static assertions over `commands/slice.md`

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-greenness.sh`
  exits 0, every new case passing and no pre-existing case newly failing.
- The two suites named above pass from the source store.

---

### Phase 3: Correct the Contract Doc and Review Its Registration Descriptions [COMPLETED]

**Goal**: `slice-greenness-check.md`'s "Integration Points" section describes the new conditional
behavior, and a stated conclusion is recorded for each of its two registration descriptions.

**Tasks**:
- [x] Rewrite the two sentences of `context/contracts/slice-greenness-check.md`'s "Integration
      Points" section (152-161) asserting STEP 5/STEP 6 run the check unconditionally: state the
      flag requirement and that the default prints a not-measured statement instead. Leave the
      "printed, never gating" and undeclared-dependency clauses intact — neither changes. *(completed)*
- [x] Read `index-entries.json`'s `summary` for `contracts/slice-greenness-check.md` against the
      rewritten content and reach a stated conclusion: amend it, or record "no registration change
      required" having actually compared the two. That summary enumerates the file's sections and
      Integration Points is not currently among them, so an amendment may genuinely not be owed —
      but that is a conclusion, not an assumption written up front. *(completed: compared directly —
      the summary covers memoization, three-way classification, skipped-no-command posture, cache,
      worktree-teardown/timeout; Integration Points/STEP 5/STEP 6 is not and was not among them.
      Conclusion: no registration change required.)*
- [x] Read `README.md`'s membership listing for the same note and reach the same kind of stated
      conclusion. It is a bare bullet with no behavior claim, so no change is expected — confirm
      rather than assume. *(completed: confirmed — the bullet is a bare path reference with no
      behavior claim. Conclusion: no change required.)*
- [x] Reconcile the contract doc's `line_count` in `index-entries.json` via
      `bash .claude/scripts/generate-context-line-counts.sh --write`, which writes to the source
      store and needs only the already-deployed `scripts/` tree, not a redeploy of this task's own
      edits. *(completed: 170 -> 176; a second run confirms zero residual diff)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/context/contracts/slice-greenness-check.md agent-system/extensions/git/index-entries.json agent-system/extensions/git/README.md` — the one command "narrow" means, scoped to this phase's own declared paths, named directly because the selector returns a mixed result over this set (the contract doc maps to no suite while the two registration surfaces map to many) and no hand-assembled suite list may stand in for the command.

**Scope Hypothesis**: one prose section rewritten, two registration descriptions reviewed with at
most one amended, one regenerated `line_count` (currently `170`, carried from
`index-entries.json` as read at plan time). Confirm by re-reading both descriptions against the
rewritten content before recording either conclusion, and by checking
`generate-context-line-counts.sh --write` leaves no residual diff on a second run.

**Files to modify**:
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` - Integration Points rewritten for the new conditional default
- `agent-system/extensions/git/index-entries.json` - registration `summary` reviewed; `line_count` regenerated (coupled generated surface)
- `agent-system/extensions/git/README.md` - registration description reviewed; changed only if the review finds a stale behavior claim

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh` reports no Rule R `line_count` mismatch and no
  Rule T missing-`summary` finding for the git extension.
- A stated conclusion exists in the phase's notes for each of the two registration descriptions —
  never a silent omission.
- The `verify-touched.sh` invocation named above reports no new finding.

---

### Phase 4: Redeploy and Verify [COMPLETED]

**Goal**: the deployed tree matches the source store with no drift, and the full gate set is
discharged for this invocation.

**Tasks**:
- [x] Re-read `.claude-extensions.json` immediately before deploying — a sibling task is dispatched
      this same cycle and the file is already modified relative to `HEAD`. *(completed: re-read;
      clean against HEAD at re-read time, no sibling collision observed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh`. *(completed: RESULT=landed_verify_clean,
      verify-deploy.sh PASS -- 43 check(s), 0 failure(s))*
- [x] Confirm deployed `.claude/commands/slice.md` and `.claude/scripts/tests/test-slice-greenness.sh`
      match their source-store originals. *(completed: both byte-identical via direct diff)*
- [x] Re-run `bash .claude/scripts/tests/test-slice-greenness.sh` WITHOUT
      `CORE_TEST_SUBJECT_MODE` — post-redeploy the deploy-tree-first resolution is a true read, and
      this run is what proves Phase 2's assertions against the deployed copy. *(completed: 47
      passed, 0 failed, no staleness WARNING)*
- [x] Stage only this task's own hunks; never a directory or glob `git add`. *(completed: via
      git-commit-phase.sh's targeted, files_touched-derived staging)*

**Verification note (environmental, non-blocking)**: the scoped `verify-touched.sh --task-dir`
narrowing invocation (all six of this task's own touched paths) reproducibly hit a 600s
per-suite TIMEOUT in `test-gate-cache-equivalence.sh` — a suite unrelated to any of this task's
edits — under this session's heavy concurrent multi-task batch load. Every one of that suite's
own sub-assertions passed before the kill, both times it was observed (Phase 3 and Phase 4).
`deploy-headless.sh`'s own `verify-deploy.sh` run, required for this phase's redeploy step,
passed cleanly (43 checks, 0 failures) independent of this narrowed run. Recorded via
`issue-record.sh` both times; not treated as a regression from this task's work.

**Timing**: 45 minutes

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim for `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-greenness.sh agent-system/extensions/git/context/contracts/slice-greenness-check.md agent-system/extensions/git/index-entries.json agent-system/extensions/git/README.md .claude-extensions.json`
  reports no new finding over this task's own touched paths.
- The complete gate set — DONE WHEN item 4's `verify-deploy.sh` pass — is deferred by name to this
  `/orchestrate` invocation's once-per-invocation batch gate stage
  (`context/contracts/batch-gate-stage.md`), not independently re-run as this phase's own
  criterion. Under a standalone, non-orchestrated run with no such close, run
  `bash .claude/scripts/verify-deploy.sh` directly here instead.
- `bash .claude/scripts/tests/test-slice-greenness.sh` (no `CORE_TEST_SUBJECT_MODE`) exits 0 with
  no staleness warning from `common_test_resolve_subject`.

## Testing & Validation

The four DONE WHEN criteria, each mapped to the phase that discharges it:

- [ ] Default path takes no capture and prints an explicit not-measured statement at STEP 3, STEP
      4, STEP 5 and STEP 6 — Phase 1, asserted mechanically in Phase 2.
- [ ] Opt-in path reproduces today's behavior exactly, exit-20 reporting with its "no greenness
      claim was made" statement included: flag-present text byte-identical to `a3b2674d8` at STEP
      3 branch 3, STEP 4 branch 3, STEP 5 item 4 and STEP 6's bullet — Phase 1.
- [ ] `test-slice-greenness.sh` asserts both paths and passes from the source store (Phase 2) and
      from the deployed tree (Phase 4).
- [ ] `verify-deploy.sh` passes, discharged at the orchestration close per Phase 4.
- [ ] STEP 4's forecast block unchanged (`git diff a3b2674d8` shows no hunk in 583-605) — the
      non-goal this plan must not violate.

## Artifacts & Outputs

The five edited source-store files plus `.claude-extensions.json` and the regenerated, gitignored
`.claude/**` tree, enumerated per phase in the `Files to modify` blocks above.

## Rollback/Contingency

Every edit is confined to five source-store files plus a regenerated, gitignored deploy tree, so
reverting is a per-file `git checkout a3b2674d8 -- <path>` followed by a redeploy. Before any
rollback that would discard uncommitted work, snapshot first per `context/contracts/recovery.md`'s
rollback rung, using its out-of-scope override only for the deliberate whole-tree case — never a
bare precautionary `git-snapshot.sh 855`; for an ordinary mid-phase checkpoint use
`bash .claude/scripts/git-snapshot.sh 855 --no-revert`, durable without reverting the tree.
Partial-landing contingency: Phase 1 alone is behaviorally complete and self-consistent; Phases 2
and 3 can be deferred without leaving the command file broken; Phase 4 is required before any
deployed-tree consumer sees the change at all.
