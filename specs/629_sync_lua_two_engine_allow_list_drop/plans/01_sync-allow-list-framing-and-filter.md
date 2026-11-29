# Implementation Plan: Task #629

- **Task**: 629 - sync_lua_two_engine_allow_list_drop
- **Status**: [NOT STARTED]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/629_sync_lua_two_engine_allow_list_drop/reports/01_sync-allow-list-stale-red-framing.md
- **Artifacts**: plans/01_sync-allow-list-framing-and-filter.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, neovim-lua.md
- **Type**: neovim
- **Lean Intent**: false
- **Starting commit**: 97126623a

## Overview

The task's acceptance criterion names two branches ("fix the filter so A/B go green" or "invert
the suite because `manager.load` is wrong"); research established that neither literally applies,
because Assertions A and B in `test-deploy-propagation.sh` are **already green** and have been
since the second engine (`load_all_globally`) was deleted and `deploy-headless.sh` was rewired
onto `manager.load` / `manager.resync_all`. The only stale thing is the suite's own prose, which
still declares A/B "Expected RED" and warns that a green A/B means the diagnosis is wrong. Phase 1
corrects that prose in the source store. Phase 2 takes the scope decision research deliberately
left open and generalizes the still-defective (but production-dead) allow-list match in
`sync.lua`, adding the one regression case that covers the shape nothing currently covers. Phase 3
redeploys so the disposable `.claude/` mirror stops printing the corrected-away warning, and
closes out.

### Research Integration

Four findings drive this plan directly:

- **Finding 1 / plan-time re-measurement**: the suite is green. Re-run at this plan's starting
  commit `97126623a` gave `Results: 11 passed, 0 failed`, exit 0, with `[PASS] Assertion A` and
  `[PASS] Assertion B`. Both gate criteria below can therefore be phrased absolutely.
- **Findings 2-3**: `deploy-headless.sh` no longer calls `sync.lua` at all; the live copy path is
  `loader.copy_category`, which joins a declared entry name verbatim onto the category directory
  with no allow-list lookup and no segment counting. Assertion C's 584/584 declared-vs-deployed
  parity depends on exactly that unfiltered behavior, which is why inverting A/B would be wrong.
- **Finding 4**: the originally-diagnosed top-path-segment bug is real and still live in
  `sync.lua`'s `sync_scan` post-filter (116 of 469 declared `provides.scripts` entries survive;
  the named canary is among the 353 dropped), but `M.scan_all_artifacts` has zero production
  callers — only `sync_spec.lua` calls it.
- **Finding 6**: `sync_spec.lua`'s five existing cases cover directory-shaped categories and flat
  *un-nested* categories, but no case covers a flat category holding a subdirectory-nested
  `provides` entry — which is precisely why manifest growth silently invalidated an
  earlier-correct fix without turning any test red.

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` was not set, so no roadmap
consultation was performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- Replace every "Expected RED" / "a green A/B means the diagnosis is wrong" claim in
  `test-deploy-propagation.sh` with an accurate standing statement of why A/B are green, so the
  suite stops asserting a false expectation and a future RED A/B reads as the real regression it
  would be.
- Leave Assertions A and B's logic exactly as it is — they are already correct and already green.
- Close Finding 6's blind spot: generalize `sync_scan`'s allow-list match so a flat category's
  subdirectory-nested `provides` entry is admitted, and add the regression case that covers that
  shape.
- Refresh the deployed `.claude/` mirror so the corrected prose is what the deployed copy prints.

**Non-Goals**:
- Deleting `M.scan_all_artifacts`, `sync_scan`, or any of `sync_spec.lua`'s five existing cases.
  That deletion was deliberately deferred twice before; this plan does not revisit it and does
  not depend on it. Phase 2 generalizes the match only — an orthogonal, additive change.
- Re-wiring `scan_all_artifacts` back into any live path.
- Changing any assertion's logic, adding new assertions, or changing exit-code behavior in
  `test-deploy-propagation.sh`.
- Repairing the two unrelated stale in-file plan-phase references already present in that suite
  (`merge_spec.lua`'s "(Phase 4)" at ~line 200 and "that lands in Phase 7" at ~line 303). They are
  pre-existing, out of scope, and explicitly left untouched so this edit does not widen.
- Any change to `loader.lua`, `manifest.lua`, or `deploy-headless.sh`.

## Decisions

**Decision 1 — resolve the acceptance criterion by correcting the prose, not the assertions.**
Branch 1 is moot (A/B are already green, via engine retirement rather than a filter fix) and
branch 2 is affirmatively wrong (Assertion C's 584/584 parity check depends on `manager.load`'s
unfiltered copy, so inverting A/B would make the suite fail against correct behavior). The
acceptance text's closing clause — "do not leave the two engines divergent and the suite
permanently red" — is satisfied: there is one engine, and the suite is not red. What remains is to
stop the file claiming otherwise.

**Decision 2 — take up research Recommendation 2 (generalize the dead filter), in Phase 2.**
Research explicitly declined to choose and handed the scope decision to this plan. Chosen:
generalize, with one new spec case. Rationale: (a) the twice-prior deferral was about *deleting*
the function and its tests, which is a different question this plan does not touch; (b) the change
is a single `elseif` arm in one chain, with `sync_spec.lua` as the only caller in the whole
repository and therefore no production blast radius; (c) Finding 6 shows the failure mode is
"a correct-at-the-time fix silently invalidated by later manifest growth, caught by no test",
which is exactly what one regression case fixes permanently; (d) this task's record is the natural
carrier — a fourth deferral would create no new record to hold it. Phase 2 is sequenced
independently of Phase 1 so that if it proves larger than its Scope Hypothesis allows, it can be
recorded as deferred without putting the acceptance criterion (Phase 1) at risk.

**Decision 3 — no task numbers in the new comment text.** The corrected prose lands in
`agent-system/**`, outside `specs/**`, so `no-task-references-in-deliverables.md` applies. The new
text must explain *why* A/B are green using durable anchors only — the retired function name
(`load_all_globally`), the live call path (`manager.load` / `manager.resync_all` ->
`loader.copy_category`), and the absence of an allow-list post-filter there — and must never cite
the task or phase that retired the engine.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 3's redeploy regenerates the whole deployed tree while sibling task 560's implement dispatch is editing this same working tree and also claims `__WHOLE_TREE__` | H | M | Phase 3 declares `__WHOLE_TREE__`; before running the deploy, re-read `git status --short` and `git log --oneline -5` and STOP and report a foreign commit or foreign uncommitted modification rather than proceeding, per the dispatch's Territory block |
| A comment-only edit accidentally changes assertion logic or breaks the heredoc/quoting around the closing `echo` block | M | L | Re-run the source-store suite immediately after the Phase 1 edit and require `11 passed, 0 failed`, exit 0; read the staged diff to confirm every changed line is a comment or an `echo` string |
| The new full-relative-path arm in `sync_scan` changes one of the five existing spec outcomes | M | L | The new arm is ordered FIRST but only fires on an exact full-path key hit; `skills`-style entries (`rel_path = "skill-alpha/SKILL.md"`, allow-list key `"skill-alpha"`) miss it and fall through to the unchanged `top_dir` arm. Verified by requiring all five pre-existing cases to stay green alongside the new one (measured baseline: 5 successes, 0 failures, 0 errors) |
| `scan_all_artifacts` turns out to have a production caller after all, making Phase 2 a behavior change | M | L | Phase 2's first task re-greps `scan_all_artifacts` across all file types (not just `*.lua`) before editing, and records the result; a live caller found means stopping and re-planning Phase 2, not proceeding |
| Correcting the prose without re-running leaves a stale claim pointing the other way | M | L | Both Phase 1 and Phase 3 re-run the suite; Phase 3 runs the deployed copy specifically, which is the copy whose printed text a reader is most likely to see |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files
(`agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` vs. the two
`picker/operations/sync*.lua` files) and have no ordering relationship.

---

### Phase 1: Correct the stale expected-red framing in test-deploy-propagation.sh [NOT STARTED]

**Goal**: Every claim in the suite that Assertions A/B are expected to be RED, or that a green
A/B means the diagnosis is wrong, is replaced by an accurate statement of why they are green —
with no change to any assertion's logic.

**Tasks**:
- [ ] Re-read `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` immediately
      before editing (a sibling task is live in this tree this cycle), and confirm the six edit
      sites are still at approximately lines 5, 24-29, 123-124, 204-208, 303-313, and 441-444.
- [ ] Run `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` once
      before editing and record the exact pass/fail counts as this phase's own pre-change
      baseline (plan-time measurement at `97126623a`: `11 passed, 0 failed`, exit 0).
- [ ] Edit site (a), the file header's defect-class line (~line 5): keep the sentence's subject
      but make the tense honest — this suite guards the surface the two-engine defect class
      *broke before the second engine was retired*, not a surface it currently breaks.
- [ ] Edit site (b), the canary-file comment block (~lines 24-29): keep the factual part (the
      canary is a real `provides.scripts` entry naming a subdirectory path,
      `lib/phase-heading-patterns.sh`, and no manifest mutation is needed) and replace "exactly
      the shape the allow-list top-path-segment bug ... drops" / "the bug already fires on this
      real entry today" with: that shape is what the retired `load_all_globally` ->
      `scan_all_artifacts` -> `sync_scan` allow-list post-filter dropped; the live deploy path
      (`manager.load` / `manager.resync_all` -> `loader.copy_category`) carries no allow-list
      post-filter and joins a declared entry name verbatim onto the category directory, so the
      canary deploys correctly and A/B pass.
- [ ] Edit site (c), the Assertion A block comment (~lines 123-124): delete "Expected RED at
      authorship time (this is the defect)" and state instead that this assertion passes on the
      live path, and that a RED here now indicates a real regression in `loader.copy_category`'s
      flat-copy branch rather than an expected pre-fix state.
- [ ] Edit site (d), the Assertion B block comment (~lines 204-208): same treatment; drop
      "Expected RED at authorship time (manager.load's already-loaded abort / load_all_globally's
      same allow-list bug on the resync path)" and state that the resync path is
      `manager.resync_all`, which carries no allow-list post-filter either, so B passes for the
      same reason A does.
- [ ] Edit site (e), Assertion D's synthetic-seed fallback (~lines 303-313): leave the fallback
      CODE in place as defensive, and amend only its comment and its `common_test_info` string so
      they describe the branch as dormant-but-retained (it fires only if the canary was not
      deployed, which no longer happens) rather than as the expected case.
- [ ] Edit site (f), the closing summary `echo` block (~lines 441-444): replace the four
      "Expected-red baseline ... stop and re-investigate rather than proceeding" lines with a
      standing statement of the inverse: A and B assert canary presence on the real
      `deploy-headless.sh` path, that path has no allow-list post-filter, and a RED A or B is a
      genuine regression to investigate.
- [ ] Verify the new text cites no task number and no plan-phase number anywhere (this file is
      outside `specs/**`); use only durable anchors — `load_all_globally`, `scan_all_artifacts`,
      `sync_scan`, `manager.load`, `manager.resync_all`, `loader.copy_category`.
- [ ] Leave the two pre-existing out-of-scope plan-phase references (`merge_spec.lua`'s
      "(Phase 4)" near line 200 and "that lands in Phase 7" near line 303) exactly as they are.
- [ ] Re-run the source-store suite and confirm `11 passed, 0 failed`, exit 0, and that the new
      closing block prints the corrected text.
- [ ] Read `git diff --staged` for this file and confirm every changed line is a comment line or
      an `echo` string — no changed `if`, `[[`, `common_test_pass`, or `common_test_fail` line.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` on this path returns
`test-consumer-freshness.sh, test-deploy-freshness.sh, test-deploy-orphans.sh,
test-deploy-propagation.sh, test-run-all-shared-fixture.sh`, and the covering check is
`bash .claude/scripts/tests/run-all.sh --only test-consumer-freshness.sh,test-deploy-freshness.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-run-all-shared-fixture.sh`
together with a direct run of the edited source-store copy — the edited file IS one of those
suites, so its own 11/11 result plus the four sibling suites is exact coverage for a
comment-and-echo-only change.

**Scope Hypothesis**: There are exactly six stale-framing sites in this file (~lines 5, 24-29,
123-124, 204-208, 303-313, 441-444), identified by
`grep -n -iE "expected.red|RED|re-investigate|diagnosis is wrong|two-engine|load_all_globally" `.
Confirm by re-running that grep after the edit and checking that no "expected RED" or
"diagnosis is wrong" occurrence survives; if a seventh site turns up, fix it in this phase rather
than closing the sweep against the hypothesis.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - six comment/`echo`
  sites reframed from "expected RED" to an accurate account of why A/B are green; no assertion
  logic touched

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` prints
  `Results: 11 passed, 0 failed` and exits 0, with `[PASS] Assertion A` and `[PASS] Assertion B`
  both present.
- The suite's closing block no longer contains the strings `Expected-red`, `are RED`, or
  `diagnosis is wrong`.
- `grep -n -iE "expected RED|diagnosis is wrong" agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
  returns nothing.
- `bash .claude/scripts/tests/run-all.sh --only test-consumer-freshness.sh,test-deploy-freshness.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-run-all-shared-fixture.sh`
  exits 0.
- `git diff --staged -- agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`
  shows no changed assertion-logic line.

---

### Phase 2: Generalize sync_scan's allow-list match and cover the uncovered shape [NOT STARTED]

**Goal**: `sync_scan`'s allow-list post-filter admits a flat category's subdirectory-nested
`provides` entry, and `sync_spec.lua` has a case that fails if that regresses — without changing
the outcome of any of its five existing cases.

**Tasks**:
- [ ] Re-grep `scan_all_artifacts` across every file type (not only `*.lua`) and record the
      result. If any production call site exists, STOP, record it via `issue-record.sh`, and
      re-plan this phase rather than proceeding — the no-blast-radius premise would be false.
- [ ] Run `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua" -c qa`
      and record the pre-change baseline (plan-time measurement at `97126623a`: 5 successes,
      0 failures, 0 errors).
- [ ] Reproduce the defect read-only against the live manifest and record the count, to confirm
      Finding 4 still holds at this phase's own starting point (plan-time figure: 116 of 469
      declared `provides.scripts` entries survive, canary absent).
- [ ] In `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua`'s `sync_scan`
      post-filter, add a full-relative-path arm ahead of the existing `top_dir` arm:
      `if rel_path and allowed[rel_path] then admitted = true`, keeping the existing
      `elseif top_dir and allowed[top_dir]` and `elseif not top_dir and allowed[file_info.name]`
      arms unchanged and in that order.
- [ ] Extend the anchor-invariant comment block above that chain to document the three-arm order
      and why full-path-first is correct: `manifest.build_allow_list` keys the allow-list by the
      full `provides` entry string, so a nested entry like `lib/phase-heading-patterns.sh` is a
      direct key hit, while a directory-shaped entry like `skill-orchestrate` is not and still
      resolves through the `top_dir` arm. Keep the existing OpenCode `agents_subdir` anchor
      rationale intact. Use durable anchors only — no task or plan-phase numbers (this file is
      outside `specs/**`).
- [ ] Add one `it(...)` case to `sync_spec.lua` covering the uncovered shape: a scratch core
      manifest declaring `scripts = { "lib/alpha.sh", "flat.sh" }` with both files written on
      disk, asserting both are admitted; and, in the same case, that a nested file present on
      disk but absent from `provides` (e.g. `lib/undeclared.sh`) is still excluded, so the new arm
      is demonstrably not a pass-through.
- [ ] Update `sync_spec.lua`'s own header comment to name the second shape the suite now guards
      (a flat category with a subdirectory-nested `provides` entry), keeping the existing
      skills/OpenCode rationale.
- [ ] Confirm all five pre-existing cases are still green alongside the new one.
- [ ] Re-run the read-only live-manifest reproduction and confirm the canary is now present and
      the surviving count is strictly greater than the recorded 116 baseline.
- [ ] Keep indentation at 2 spaces and lines within ~100 characters, per `neovim-lua.md`.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `test-deploy-propagation.sh` for
`sync.lua` and `__FULL_SWEEP__` for `sync_spec.lua`, so the covering checks are
`bash .claude/scripts/tests/run-all.sh --only test-deploy-propagation.sh` plus the spec file's own
`nvim --headless -c "PlenaryBustedFile .../sync_spec.lua" -c qa` run, which is what actually
exercises both the changed arm and the new case — `sync_spec.lua` is `scan_all_artifacts`'s only
caller in the repository, so nothing outside those two checks can observe this edit.

**Scope Hypothesis**: The change is one added `elseif`-chain arm inside `sync_scan` plus its
comment, and one added `it(...)` block plus a header-comment line in `sync_spec.lua` — four edits
across two files, with zero production callers. The first task above (the all-file-type re-grep)
is the confirmation, not an assumption; a live caller found means stopping and re-planning rather
than proceeding.

**Files to modify**:
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua` - new full-relative-path arm
  ordered ahead of the `top_dir` arm in `sync_scan`'s allow-list post-filter, plus the
  anchor-invariant comment documenting the three-arm order
- `lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua` - one new case covering a
  flat category with a subdirectory-nested `provides` entry (positive and negative halves), plus a
  header-comment line naming the newly guarded shape

**Verification**:
- `nvim --headless -c "PlenaryBustedFile lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua" -c qa`
  reports 6 successes, 0 failures, 0 errors (baseline 5/0/0; the five pre-existing cases must all
  still be listed as `Success`).
- The read-only live-manifest reproduction of `scan_all_artifacts("scripts")` now contains
  `scripts/lib/phase-heading-patterns.sh` and returns strictly more than the 116 entries recorded
  before the change.
- `bash .claude/scripts/tests/run-all.sh --only test-deploy-propagation.sh` exits 0.

---

### Phase 3: Redeploy the mirror and close out [NOT STARTED]

**Goal**: The deployed `.claude/` copy of the suite prints the corrected prose, the deployed tree
matches the source store, and the task's touched paths pass their scoped check with the complete
gate set explicitly deferred to the orchestration close.

**Tasks**:
- [ ] Re-read `git status --short` and `git log --oneline -5`. If a foreign commit, a foreign
      uncommitted modification, or a running build this dispatch did not start is present, STOP
      and report rather than proceeding — sibling task 560's implement dispatch also claims
      `__WHOLE_TREE__` on this same working tree this cycle.
- [ ] Run `bash .claude/scripts/deploy-headless.sh` (the sanctioned deploy process — the only
      permitted writer of `.claude/**`; never a hand `cp` into the deployed tree).
- [ ] Confirm the mirror converged:
      `diff -q agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh .claude/scripts/tests/test-deploy-propagation.sh`
      reports the files identical.
- [ ] Run the DEPLOYED copy, `bash .claude/scripts/tests/test-deploy-propagation.sh`, and confirm
      it prints `11 passed, 0 failed` AND the corrected closing block.
- [ ] Run the scoped touched-path check over this task's own paths and record the result.
- [ ] Record in the handoff that the complete gate battery is deferred to the orchestration close
      (Move 4) rather than invoked independently here.
- [ ] Stage only this task's own files by explicit path — never a directory or glob add — and
      review `git status --short` and `git diff --staged` before committing.

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree; declared
  per the whole-tree-claim rule so this task serializes against any sibling that also regenerates
  it
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - re-verified only, not
  edited in this phase

**Verification**:
- `bash .claude/scripts/tests/test-deploy-propagation.sh` (the deployed copy) prints
  `Results: 11 passed, 0 failed`, exits 0, and its closing block contains none of
  `Expected-red`, `are RED`, `diagnosis is wrong`.
- `diff -q` between the source-store and deployed copies of the suite reports them identical.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths exits 0 (scoped
  touched-path check only).
- The complete gate set is explicitly deferred to the orchestration close (Move 4) and recorded as
  such in the handoff; this phase does not invoke the full battery independently.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` -> 11 passed,
      0 failed, exit 0, with Assertions A and B green (unchanged from the `97126623a` baseline).
- [ ] No occurrence of `Expected-red`, `Expected RED`, `are RED`, or `diagnosis is wrong` survives
      anywhere in `test-deploy-propagation.sh`.
- [ ] `nvim --headless -c "PlenaryBustedFile .../sync_spec.lua" -c qa` -> 6 successes, 0 failures,
      0 errors, with all five pre-existing cases still listed as `Success`.
- [ ] Read-only live-manifest reproduction: the canary
      `scripts/lib/phase-heading-patterns.sh` is present in `scan_all_artifacts("scripts")`'s
      result and the surviving count exceeds the recorded 116.
- [ ] `bash .claude/scripts/tests/run-all.sh --only test-consumer-freshness.sh,test-deploy-freshness.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-run-all-shared-fixture.sh`
      exits 0.
- [ ] Deployed and source-store copies of the suite are byte-identical after Phase 3's redeploy.
- [ ] No new task number or plan-phase number appears in any file outside `specs/**`.

## Artifacts & Outputs

- Corrected `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` (source
  store), with the deployed `.claude/scripts/tests/` mirror refreshed to match.
- Generalized `sync_scan` allow-list match in
  `lua/neotex/plugins/ai/claude/commands/picker/operations/sync.lua`.
- One new regression case in
  `lua/neotex/plugins/ai/claude/commands/picker/operations/sync_spec.lua`.
- `specs/629_sync_lua_two_engine_allow_list_drop/summaries/01_*-summary.md` at completion.
- Issue-log entries for any deviation, plus the plan-time baseline win already recorded.

## Rollback/Contingency

Every change here is confined to three files, two of which are comment/test-only, and the deployed
`.claude/` tree is gitignored and regenerable.

- **Phase 1 or 2 goes wrong**: revert the single file with an ordinary targeted checkout of the
  committed version; both phases commit independently, so neither revert disturbs the other.
- **Phase 2's premise fails** (a production caller of `scan_all_artifacts` is found): abandon
  Phase 2, record the finding via `issue-record.sh`, and close the task on Phase 1 alone — Phase 1
  satisfies the acceptance criterion by itself, which is why the two phases are sequenced
  independently.
- **Phase 3's redeploy misbehaves or a sibling's concurrent work is detected mid-deploy**: STOP
  and report rather than re-running; the deployed tree is disposable and the next ordinary deploy
  reconverges it. Do not run `git-snapshot.sh` in its reverting default form at any point in this
  task; if a defensive checkpoint is wanted before the redeploy, use
  `bash .claude/scripts/git-snapshot.sh 629 --no-revert`.
