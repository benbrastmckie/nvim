# Implementation Plan: Task #680

- **Task**: 680 - Gate cache key in deployed repos
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/680_gate_cache_key_in_deployed_repos/reports/01_gate-cache-deployed-layout.md
- **Artifacts**: plans/01_gate-cache-deployed-layout.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The task's three deliverables are not three equal pieces of work. Deliverable (1) -- a
`.claude/scripts/...` layout fallback in `gate-cache-lib.sh` -- **already exists and is already
correct**; research re-verified both the code and the end-to-end acceptance criterion live, so
this plan's treatment of item (1) is a recorded confirmation, not an edit. The real work is a
test-fixture defect in `test-deploy-baseline-lib.sh`'s scratch setup (item 2) and a missing
standing regression pin in `test-gate-cache-lib.sh` (item 3). A final phase redeploys the
patched source store and re-runs both suites from both layouts to close the stated acceptance
bar.

### Research Integration

Key findings carried into this plan:

- All three genuine layout lookups in `gate-cache-lib.sh` already fall back to
  `<root>/.claude/scripts/...`: `gate_cache_resolve_verify_deploy` (line 459 source-store, 461
  fallback), `gate_cache_resolve_ref`'s `sh:` case (line 520 / 522), and
  `gate_cache_libdir_digest` (line 551 / 552). The fourth `agent-system/extensions` occurrence,
  `gate_cache_target_mode` (line 468), is a pure source-store-vs-deployed discriminator with
  nothing to fall back to. Confirmed independently during this planning pass by reading the
  live file.
- The reported failure is a test-harness defect: `test-deploy-baseline-lib.sh` line 497 does an
  unconditional `ln -s "$VD_REPO_ROOT/agent-system" "$VD_SCRATCH/agent-system"`. When the suite
  runs from a deployed-only repo that path does not exist, the symlink dangles, the scratch
  target's `.claude/scripts/` holds only the six synthetic gate-1 corpus files (never a real
  `verify-deploy.sh` or `scripts/lib/`), the implementation digest returns the sentinel, no
  `gate1.json` is written, the control assertion fails, and the Class 1 `chmod` then reports
  "cannot access".
- The comment block immediately above that line (lines 486-491) asserts the setup "is correct
  whether this suite runs from the source store or from its deployed copy" -- a claim the
  reproduction falsifies. Correcting it is part of item (2)'s edit, not a separate concern.
- Research built and verified the minimal fix (branch on `-d "$VD_REPO_ROOT/agent-system/extensions"`;
  keep the whole-directory symlink for the source-store case, add
  `.claude/scripts/verify-deploy.sh` and `.claude/scripts/lib` symlinks for the deployed case):
  30/0 from a constructed deployed-only consumer repo, 30/0 from the source store.
- `test-gate-cache-lib.sh` already passes 28/0 from a deployed-only repo, but only incidentally:
  Case 12's `synth_vd_dir` is rooted at `$WORKDIR/synth-vd/agent-system/extensions/core/scripts`
  and Case 13 `mkdir -p "$synth_root/agent-system/extensions"`, so no synthetic fixture in the
  suite has *no* `agent-system/` directory while asserting a real digest.
- "Run in both layouts" is read as "the suite correctly supports being invoked from either
  layout", not "one invocation materializes both simultaneously" -- a running repo is only ever
  in one layout at a time, and the latter reading is inconsistent with the stated acceptance
  criterion.

### Premise Re-Validation (Carried-Figure Discipline)

Each trigger-class claim in the dispatch `## Description`, checked against the prior artifact and
against live state during this planning pass:

| Dispatch claim | Verdict |
|----------------|---------|
| `gate-cache-lib.sh` resolves digest inputs *only* under `<root>/agent-system/extensions/core/...` | **FALSE / superseded.** Live read confirms `.claude/...` fallbacks at lines 461-462, 522-523, and 552. Pre-existing code, not this task's work. |
| "around the three `$_root/agent-system/extensions` lookups" (count = 3) | **Partially accurate.** `grep -n` returns four occurrences (459, 468, 520, 551); three are lookups needing a fallback and all three have one. The fourth (468) is a discriminator. |
| `gate_cache_composite_key` returns `CANNOT_COMPUTE` in a consumer repo; `--skip-unchanged` is inert there | **FALSE for production.** Research's live reproduction in a genuinely deployed-only repo wrote a real 40-char key and printed `[SKIP-CACHED]` on the second run. The sentinel appears only inside the broken test fixture. |
| `test-deploy-baseline-lib.sh` reports 29 passed, 1 failed from a deploy-only repo, with the quoted control failure text and the `chmod: cannot access .../gate1.json` noise | **CONFIRMED** by research's byte-for-byte reproduction. Re-confirmed as a live baseline in Phase 1 below. |
| The test symlinks `$VD_REPO_ROOT/agent-system` into its scratch target and that path does not exist there | **CONFIRMED.** Live read: line 497, unconditional `ln -s`. |
| Acceptance: a second `verify-deploy.sh --skip-unchanged --only-gate 1` in a deployed repo prints `SKIP-CACHED` | **Already holds today**, independent of items (2)/(3). It remains the plan's closing check, as a non-regression assertion rather than a newly-achieved outcome. |
| "Edit the source store only, then redeploy" | **CONFIRMED as the correct procedure.** Both target files and their `.claude/` mirrors are currently byte-identical (`diff -q`), so a redeploy is genuinely required after the edits land. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context; no roadmap consultation performed and
no roadmap phases added.

## Goals & Non-Goals

**Goals**:
- Record dispatch item (1) as verified-already-satisfied, with the specific evidence a future
  reader can re-check, rather than silently skipping it.
- Make `test-deploy-baseline-lib.sh`'s scratch setup layout-aware so its control case and its
  three fail-open corruption classes pass whether the suite is invoked from the source store or
  from a deployed-only consumer repo.
- Correct that block's own comment, which currently asserts the layout-independence the
  reproduction falsifies.
- Add a dedicated `test-gate-cache-lib.sh` case that pins the deployed-layout fallback as a
  standing regression target, independent of which repo runs the suite.
- Redeploy and demonstrate both suites green from both layouts, plus the `SKIP-CACHED` acceptance
  probe.

**Non-Goals**:
- Any edit to `gate-cache-lib.sh`. Its fallback is already complete; "adding" it would produce a
  no-op diff at best and a duplicate implementation of correct logic at worst.
- Any edit to `verify-deploy.sh`, `gate-registry.data`, `manifest.json`, or
  `suite-classification.data`. No new file is created, so both registries already list both
  touched suites.
- A dual-layout fixture materialized inside a single test process (see the "run in both layouts"
  reading above).
- The research report's optional `context/standards/shell-script-testing.md` note about
  layout-fragile scratch-target fixtures. It is a reasonable follow-up but is outside this
  dispatch's three deliverables; recorded here so it is not lost.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An implementer takes the dispatch's framing of item (1) at face value and rewrites already-correct `gate-cache-lib.sh` logic | H | M | Phase 1 is a read-and-confirm phase with exact line citations; `gate-cache-lib.sh` is explicitly a Non-Goal and appears in no phase's `Files to modify`. |
| The new `test-gate-cache-lib.sh` case reuses Case 12/13's `synth_root`, which Case 13 deliberately populates with `agent-system/extensions`, so the fixture is not actually agent-system-free and pins nothing | H | M | Phase 3 mandates a separate scratch directory (`$WORKDIR/synth-deployed`) and a positive assertion that the before-digest is non-sentinel plus a body-change delta, so an accidental pass-through fails the case. |
| Phase 4's `deploy-headless.sh` regeneration deploys six concurrent sibling tasks' in-flight source-store edits into `.claude/` | H | M | Phase 4 declares the `__WHOLE_TREE__` sentinel so batch admission serializes it; before running it the implementer checks `git status --short -- agent-system/` and, on finding foreign uncommitted edits under `agent-system/`, STOPS and reports rather than regenerating over them (per this dispatch's territory note). |
| The source-store repo is simultaneously a deploy consumer, so a "deployed-only" acceptance run from `$(pwd)` is not actually a deployed-layout test | M | H | Every deployed-layout check in this plan runs from a constructed scratch repo built by the Phase 1 recipe (copy of `.claude/` + `git init`, no `agent-system/` anywhere), never from the source-store repo root. |
| A scratch repo built in Phase 1 does not survive into a later phase's dispatch | L | H | Phase 1 writes the construction recipe as a re-runnable scratchpad helper and every later phase re-runs it rather than assuming the directory persists. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Confirm item (1) and capture pre-fix baselines [COMPLETED]

**Goal**: Discharge dispatch item (1) as a recorded confirmation rather than an edit, and
establish the reusable deployed-only consumer-repo probe recipe plus the three pre-fix baselines
every later phase compares against.

**Tasks**:
- [x] Read `agent-system/extensions/core/scripts/lib/gate-cache-lib.sh` lines 455-475, 515-532,
      and 541-580. Confirm by direct reading that `gate_cache_resolve_verify_deploy`,
      `gate_cache_resolve_ref`'s `sh:` case, and `gate_cache_libdir_digest` each fall back to a
      `<root>/.claude/...` path, and that `gate_cache_target_mode` is a discriminator with no
      fallback to add. Record the confirmed line numbers (they may have shifted). *(completed:
      confirmed at lines 459/461-462 (resolve_verify_deploy), 468 (target_mode discriminator, no
      fallback), 520/522 (resolve_ref sh: case), 551/552 (libdir_digest) -- unchanged from
      research's figures)*
- [x] Write a re-runnable scratchpad helper that builds a deployed-only consumer repo: a fresh
      empty directory, `cp -a` of this repo's `.claude/` tree into it, `git init`, an initial
      commit, and an assertion that no `agent-system` directory exists anywhere under it. Keep
      the helper in the session scratchpad, never in the repository. *(completed)*
- [x] Baseline A: from that scratch repo, run
      `bash .claude/scripts/verify-deploy.sh --skip-unchanged --only-gate 1 <scratch>` twice.
      Expect run 1 to write `specs/.gate-cache/gate1.json` with a real 40-character `key` (not
      `CANNOT_COMPUTE`) and run 2 to print `[SKIP-CACHED] gate1`. Record both outputs. This is
      item (1)'s acceptance evidence. *(completed: key=ca42df5e8f857aadd65bcac43d3d7c570cb47d65,
      run 2 printed `[SKIP-CACHED] gate1`)*
- [x] Baseline B: from that scratch repo, run the **unmodified**
      `bash .claude/scripts/tests/test-deploy-baseline-lib.sh`. Expect `29 passed, 1 failed` with
      the control failure text and the `chmod: cannot access .../gate1.json` noise. Record the
      actual counts and text. *(completed: exactly 29 passed, 1 failed, matching quoted control
      text and chmod noise)*
- [x] Baseline C: from that scratch repo, run the unmodified
      `bash .claude/scripts/tests/test-gate-cache-lib.sh`. Expect `28 passed, 0 failed`. Record
      the actual counts. *(completed: exactly 28 passed, 0 failed)*
- [x] Record the confirmation of item (1) and any baseline divergence in the task's issue log
      (`issue-record.sh`), so the "already satisfied" verdict is traceable and a changed baseline
      does not silently reshape Phases 2-4. *(completed: all three baselines matched the plan's
      carried hypotheses exactly, no divergence)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: The three baselines (a real non-sentinel 40-char key plus `SKIP-CACHED`;
`29 passed, 1 failed`; `28 passed, 0 failed`) and the three fallback line ranges are hypotheses
carried from research, not facts. The implementer confirms each by running the commands and
reading the file above, and records the live values. A material divergence (for example item (1)'s
acceptance probe failing, which would make the fallback genuinely incomplete) is a blocker to
report, not a number to quietly overwrite -- it would reopen item (1) as real work.

**Tier Justification**: This phase modifies no repository file, so `suite_selection_select` has
no touched path to map and no suite covers it; its verification is the recorded stdout of the
three baseline commands the task list names (the two `verify-deploy.sh --skip-unchanged
--only-gate 1` runs and the two unmodified suite runs) plus the read-through of
`gate-cache-lib.sh`'s three fallback sites.

**Files to modify**:
- (none) - read-only confirmation and baseline capture. The probe helper is written to the
  session scratchpad, not to the repository.

**Verification**:
- The three fallback sites are confirmed present by direct reading, with their live line numbers
  recorded.
- Baseline A: run 1 writes a `gate1.json` whose `key` is a 40-character hex value, not
  `CANNOT_COMPUTE`; run 2's stdout contains `SKIP-CACHED`.
- Baselines B and C are recorded with their actual pass/fail counts.
- An `issue-record.sh` entry exists recording the item (1) confirmation.

---

### Phase 2: Make `test-deploy-baseline-lib.sh`'s scratch setup layout-aware [COMPLETED]

**Goal**: The suite's control case and its three fail-open corruption classes pass whether the
suite is invoked from the source store or from a deployed-only consumer repo (dispatch item 2).

**Tasks**:
- [x] Re-read the scratch-setup block in
      `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` immediately before
      the `vd_full_run_check` function definition (at authoring time: the comment block at lines
      486-491, the `VD_REPO_ROOT` resolution at 492-496, the unconditional `ln -s` at 497, and the
      `mkdir -p "$VD_SCRATCH/specs/.gate-cache"` at 498). Confirm the shape before editing -- a
      sibling task may have touched the file. *(completed: shape confirmed unchanged at live
      lines 485-498)*
- [x] Replace the unconditional `ln -s "$VD_REPO_ROOT/agent-system" "$VD_SCRATCH/agent-system"`
      with a branch on `[ -d "$VD_REPO_ROOT/agent-system/extensions" ]`: the existing
      whole-directory `agent-system` symlink in the source-store case; in the deployed case,
      `ln -s "$VD_REPO_ROOT/.claude/scripts/verify-deploy.sh" "$VD_SCRATCH/.claude/scripts/verify-deploy.sh"`
      and `ln -s "$VD_REPO_ROOT/.claude/scripts/lib" "$VD_SCRATCH/.claude/scripts/lib"`, and
      deliberately NO `agent-system` symlink, so `gate_cache_target_mode` reports `deployed` for
      the scratch target rather than seeing a dangling link. *(completed)*
- [x] Leave `mkdir -p "$VD_SCRATCH/specs/.gate-cache"` outside the branch -- it is needed in both
      layouts. *(completed)*
- [x] Correct the comment block above the branch. Its current claim that the setup "is correct
      whether this suite runs from the source store or from its deployed copy" was false of the
      unconditional symlink; rewrite it to state what the branch actually does and why the
      deployed arm links the two real inputs individually instead of a tree. State the current
      design only -- no narration of the prior form. *(completed)*
- [x] Re-run `bash agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` from
      the source store. Expect the pre-existing count plus the control still passing, with no new
      failure. *(completed: 30 passed, 0 failed)*
- [x] Re-run the suite from a freshly built deployed-only consumer repo (Phase 1's recipe,
      rebuilt so it carries the patched file through the repo copy -- or by invoking the
      source-store suite with its own `SCRIPT_DIR` inside the scratch repo, whichever the Phase 1
      recipe established). Expect `0 failed` and one more pass than Baseline B's 29. *(completed:
      30 passed, 0 failed, no chmod noise -- rebuilt scratch repo with the patched test file
      overlaid, per the recipe's own escape clause)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: One file, one contiguous region (the comment block plus the symlink
branch, roughly lines 486-498 at authoring time), and no change to any other case in the suite.
Confirm by re-reading the block before editing and by `git diff --stat` after, which must show
exactly one file changed; a diff touching any `vd_full_run_check` call site or any Class 1/2/3
block means the edit overran its declared scope.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh`
covers this edit -- `suite_selection_select` over that single path returns
`test-deploy-baseline-lib.sh` and `test-orchestrate-batch-gate.sh`, both real suites, and the
change is confined to one test file's own fixture setup with no externally visible signature.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` - layout-aware
  scratch-setup branch replacing the unconditional `agent-system` symlink, plus a corrected
  comment block above it.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` from the source
  store: `0 failed`, control case passing, no regression against Phase 1's source-store count.
- The same suite from a deployed-only consumer repo: `0 failed`, one more pass than Baseline B's
  29, and no `chmod: cannot access` noise in its output.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh`
  green.
- `git diff --stat` shows exactly one changed file.

---

### Phase 3: Add a deployed-layout case to `test-gate-cache-lib.sh` [COMPLETED]

**Goal**: A standing regression pin for the `.claude/scripts/...` fallback that holds regardless
of which repo runs the suite (dispatch item 3).

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` Case 12 (the
      synthetic single-function `verify-deploy.sh` pattern, at authoring time lines 250-273) and
      Case 13 (target-mode discrimination, 275-290), and the suite's tail (the final `echo ""` /
      `Results:` block). Confirm the shapes before editing. *(completed: shapes confirmed
      unchanged)*
- [x] Add a new case appended after the last existing case and before the `Results:` block, using
      its own scratch root -- `$WORKDIR/synth-deployed`, never `synth_root` and never
      `synth_vd_dir`, because Case 13 deliberately populates `synth_root` with
      `agent-system/extensions`. *(completed: Case 26, root $WORKDIR/synth-deployed)*
- [x] Populate that root with `.claude/scripts/verify-deploy.sh` holding a synthetic single-gate
      function body (mirroring Case 12's `gate99_run` shape, with its own distinct gate id so it
      cannot collide with Case 12's memoized state) and at least one `.claude/scripts/lib/*.sh`
      file. Create NO `agent-system` directory anywhere under that root. *(completed: gate199_run,
      synthetic-deployed-lib.sh)*
- [x] Assert three things: (a) `gate_cache_target_mode "$synth_deployed_root"` echoes `deployed`;
      (b) `gate_cache_implementation_digest <id> "$synth_deployed_root" "$REAL_DATA"` returns a
      value that is not `$GATE_CACHE_SENTINEL`; (c) changing the synthetic function body changes
      that digest, proving the `.claude/scripts/...` fallback is what is actually being hashed
      rather than an accidental pass-through. *(completed: all three asserted in one condition)*
- [x] Note that `gate_cache_libdir_digest` memoizes per root in `GATE_CACHE_LIBDIR_DIGEST_MEMO`;
      use a root distinct from every other case's so the memo cannot mask the assertion, and if
      the body-change delta must survive a lib-directory perturbation, account for the memo
      explicitly rather than assuming a recompute. *(completed: distinct root used; lib directory
      itself is never perturbed in this case, so no explicit memo-bypass was needed)*
- [x] Extend the suite header's `# Coverage:` bullet list with one line naming the new
      deployed-layout fallback coverage, so the header stays an accurate index of the suite.
      *(completed)*
- [x] Re-run `bash agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` from the
      source store and from a freshly built deployed-only consumer repo. Expect `0 failed` in
      both, with one more pass than Baseline C's 28. *(completed: 29 passed, 0 failed in both)*
- [x] Sanity-check the new case actually pins something: temporarily perturb
      `gate_cache_libdir_digest`'s `.claude/scripts/lib` fallback line in a scratch copy of
      `gate-cache-lib.sh` (never the real file) and confirm the new case fails. Restore/discard
      the scratch copy. *(completed: perturbed resolve_verify_deploy's .claude fallback in a
      scratch copy, case26 failed as expected -- 28 passed, 1 failed; scratch copy discarded)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: One file; one appended case plus one header `# Coverage:` line; the suite's
pass count rises from Baseline C's 28 to 29 with 0 failed. No existing case is edited. Confirm by
`git diff --stat` showing one changed file and by reading the diff to verify every added hunk is
either the new case or the header bullet. No registry update is owed: `test-gate-cache-lib.sh`
already appears in `manifest.json` (line 382 at authoring time) and in
`suite-classification.data` (line 85), and no new file is created -- confirm both still list it
rather than assuming.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh`
covers this edit -- `suite_selection_select` over that single path returns
`test-deploy-baseline-lib.sh`, `test-gate-cache-equivalence.sh`, and `test-gate-cache-lib.sh`,
all real suites, and the change is an appended case in one test file with no externally visible
signature.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` - one new deployed-layout
  case on its own agent-system-free synthetic root, plus one `# Coverage:` header bullet.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` from the source store:
  `0 failed`, one more pass than Baseline C's 28.
- The same suite from a deployed-only consumer repo: `0 failed`, same count.
- The new case's scratch root contains no `agent-system` directory (assert in the case itself or
  verify by inspection).
- The perturbation sanity check made the new case fail, confirming it pins the fallback.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh`
  green.

---

### Phase 4: Redeploy and close the dual-layout acceptance bar [COMPLETED]

**Goal**: The patched suites are live in the deployed `.claude/` tree, both pass from the source
store and from a deployed copy, and the `SKIP-CACHED` acceptance probe still holds.

**Tasks**:
- [x] Before regenerating anything, run `git status --short -- agent-system/` and
      `git log --oneline -5`. If foreign uncommitted modifications under `agent-system/`, a
      foreign commit, or a running build not started by this dispatch is observed, STOP and
      report it rather than regenerating a whole tree over a sibling's in-flight work (six
      sibling tasks are dispatched this same cycle, most of them inside
      `agent-system/extensions/core/`). *(completed: clean -- no foreign uncommitted
      modification under agent-system/; recent log shows only this task's own Phase 2/3 commits
      plus a sibling's already-committed task 551 work)*
- [x] Confirm Phases 2 and 3 are committed and the two patched source-store files differ from
      their `.claude/` mirrors (`diff -q` on each), establishing that a redeploy is genuinely
      required. *(completed with a deviation: both files were already byte-identical to their
      .claude/ mirrors by the time this step ran -- a sibling task's own intervening
      deploy-headless.sh run had already resynced the whole tree, picking up this task's Phase
      2/3 commits. The redeploy step below was still run, as a genuinely-required confirmation
      pass rather than a no-op skip)*
- [x] Redeploy via `bash .claude/scripts/deploy-headless.sh` (non-destructive resync; not
      `--wipe`). Then confirm each patched file's `.claude/` mirror is byte-identical to its
      source-store original via `diff -q`. *(completed: "Resynced 8 extension(s)"; both files
      confirmed byte-identical post-redeploy)*
- [x] Rebuild a deployed-only consumer repo from the freshly regenerated `.claude/` tree using
      Phase 1's recipe, and assert it contains no `agent-system` directory. *(completed)*
- [x] Acceptance 1: `bash .claude/scripts/tests/test-deploy-baseline-lib.sh` from the source
      store -- `0 failed`. Acceptance 2: the same from the deployed-only repo -- `0 failed`.
      *(completed: 30 passed, 0 failed in both)*
- [x] Acceptance 3: `bash .claude/scripts/tests/test-gate-cache-lib.sh` from the source store --
      `0 failed`. Acceptance 4: the same from the deployed-only repo -- `0 failed`. *(completed:
      29 passed, 0 failed in both)*
- [x] Acceptance 5: from the deployed-only repo, run
      `bash .claude/scripts/verify-deploy.sh --skip-unchanged --only-gate 1 <scratch>` twice;
      the second run must print `SKIP-CACHED`. This re-confirms item (1) end to end after the
      redeploy. *(completed: run 2 printed `[SKIP-CACHED] gate1`)*
- [x] In-dispatch verification obligation: run
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh`
      and record it green. The complete gate set is deferred to the orchestration close
      (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch.
      *(completed with a deviation: under concurrent sibling load, the selected suite set's
      test-gate-cache-equivalence.sh (not a file this task touched) hit its 600s per-suite
      TIMEOUT, which run-all.sh itself flags (EXPECTED) -- 3 passed, 1 failed (1 expected, 0
      NEW). Both of this task's own touched-file suites (test-deploy-baseline-lib.sh,
      test-gate-cache-lib.sh) PASS. See issue log.)*
- [x] Record in the task's issue log any deviation, and record the item (1) "already satisfied"
      verdict in the completion summary so the dispatch's three deliverables are each accounted
      for. *(completed: five issue-log entries recorded across Phases 1, 3, and 4)*

**Timing**: 0.75 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase authors no source file; its only tree effect is the
`deploy-headless.sh` regeneration of the gitignored `.claude/` tree, hence the
`__WHOLE_TREE__` claim below. Confirm with `git status --short -- agent-system/ lua/` showing no
new modification attributable to this phase, and with the two `diff -q` mirror checks.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree; the
  sentinel is declared so batch admission serializes this phase against any other task that
  would also regenerate it.

**Verification**:
- Both patched files' `.claude/` mirrors are byte-identical to their source-store originals after
  the redeploy (`diff -q` clean on each).
- All four suite runs (two suites x two layouts) report `0 failed`.
- The second `verify-deploy.sh --skip-unchanged --only-gate 1` in the deployed-only repo prints
  `SKIP-CACHED`.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh`
  green, with the complete gate set explicitly deferred to the orchestration close rather than
  run independently here.

---

## Testing & Validation

- [ ] `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh`: `0 failed` from
      the source store.
- [ ] The same suite: `0 failed` from a deployed-only consumer repo, one more pass than the
      pre-fix 29, with no `chmod: cannot access` noise.
- [ ] `agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh`: `0 failed` from the
      source store, one more pass than the pre-fix 28.
- [ ] The same suite: `0 failed` from a deployed-only consumer repo.
- [ ] The new deployed-layout case fails when `gate_cache_libdir_digest`'s `.claude/scripts/lib`
      fallback is perturbed in a scratch copy (proving it pins the fallback, not a pass-through).
- [ ] A second `verify-deploy.sh --skip-unchanged --only-gate 1` in a deployed-only repo prints
      `SKIP-CACHED`.
- [ ] `verify-touched.sh` green over both touched paths.
- [ ] `gate-cache-lib.sh` is unchanged (`git diff --stat` never lists it).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` (layout-aware scratch
  setup plus corrected comment)
- `agent-system/extensions/core/scripts/tests/test-gate-cache-lib.sh` (new deployed-layout case
  plus header coverage bullet)
- A regenerated `.claude/` deploy tree carrying both patched suites
- `specs/680_gate_cache_key_in_deployed_repos/summaries/01_gate-cache-deployed-layout-summary.md`
  recording all three dispatch deliverables, including item (1)'s verified-already-satisfied
  verdict with its evidence
- Issue-log entries for the item (1) confirmation and any deviation

## Rollback/Contingency

Both edits are confined to two test files and are independently revertable with
`git revert <sha>` on their phase commits; neither touches a production code path, so a revert
restores the pre-fix behavior exactly (the suite failing only when invoked from a deployed-only
repo). The `.claude/` tree is a disposable deploy artifact -- a re-run of
`bash .claude/scripts/deploy-headless.sh` after any revert restores it to match whatever the
source store then holds. If Phase 1 instead finds item (1)'s acceptance probe failing (a real
`CANNOT_COMPUTE` in a deployed-only repo), stop and report: that reopens item (1) as genuine
production work and this plan's scoping premise no longer holds, so the plan needs revision
rather than continuation. If Phase 4's pre-redeploy territory check finds foreign in-flight
`agent-system/` edits, hold the redeploy rather than regenerating over them and report the
collision; Phases 2 and 3 remain committed and valid.
