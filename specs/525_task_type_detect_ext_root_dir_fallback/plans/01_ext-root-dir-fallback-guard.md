# Implementation Plan: Task #525

- **Task**: 525 - Repair the always-failing extensions-directory fallback in the task-type detection suite
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/525_task_type_detect_ext_root_dir_fallback/reports/01_ext-root-dir-fallback-status.md
- **Artifacts**: plans/01_ext-root-dir-fallback-guard.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: bd286b58191ae2e67a57672b845c430bf91d506a

## Overview

The repair this task was created to perform is already in the tree, and this plan does not
re-perform it. What is still outstanding is the other half of the task's own stated scope: its
VERIFICATION section asks for *fixtures* proving directory resolution works, and no such fixture
exists anywhere. This plan adds that coverage at the helper's own regression-suite home, then
redeploys so the deployed copy Gate 8 actually runs matches the source store.

The deliverable is therefore a durable guard, not a code repair. Anyone picking this up must not
re-narrow or re-widen `common_test_resolve_candidate` — its predicate is already correct.

### Premise Re-Validation

The dispatch flagged six description lines for re-validation and the prior research report
adjudicated the premise as stale. Both were re-measured independently for this plan, at starting
commit `bd286b58191ae2e67a57672b845c430bf91d506a`:

| Description claim | Live measurement | Verdict |
|---|---|---|
| `common_test_resolve_candidate` selects via `[ -f ]`, so a directory candidate fails unconditionally | `scripts/lib/common.sh` loop body reads `if [ -e "$_common_candidate" ]; then`; the header comment states the predicate "is an existence test, not a file-type test: callers that resolve a script under test and callers that resolve a directory (e.g. an extensions/ root) share this one function" | **REFUTED** |
| The suite `exit 2`s before reaching the real-manifest case | Deployed copy runs `12 passed, 0 failed` | **REFUTED** |
| The real-manifest assertion never runs under the deployed shape | Deployed run prints `[INFO] === Real manifests (/home/benjamin/.config/nvim/.claude/extensions) ===` then `[PASS] Real manifests: bare 'literature' mention no longer force-routes to meta (got 'general')` — observed executing, not skipped | **REFUTED** |
| The first (source-store) branch still wins when the source-store shape matches | Source-store copy prints `[INFO] === Real manifests (/home/benjamin/.config/nvim/agent-system/extensions)` and runs `12 passed, 0 failed` — a different resolved root, i.e. the other branch | **CONFIRMED** |
| "A skipped assertion and a passing one are indistinguishable in the suite's current output" | The real-manifest assertions at `test-task-type-detect.sh:159-183` are unconditional, and `REAL_EXT_ROOT` resolution failure is `|| exit 2` — a hard abort, never a silent skip. The resolved root is also echoed in the `[INFO]` banner | **REFUTED** (the hazard was a hard abort, not a silent skip) |
| Deployed copy is a faithful mirror | `cmp .claude/scripts/tests/test-task-type-detect.sh agent-system/.../test-task-type-detect.sh` → identical | **CONFIRMED** |

The one description claim that survives untouched is the design preference ("leaves exactly one
home for the behaviour"), which the tree already satisfies: the helper was broadened to a single
generic existence test rather than given a second directory mode.

### Research Integration

The research report establishes the refutation above and recommends closing the task with no code
change. This plan departs from that recommendation on one narrow point, deliberately:

The report's own Risks section records that the fix "could itself be reverted by an unrelated
future change that re-narrows the helper to `[ -f ]`, silently reintroducing the exact defect",
with "**Mitigation**: none added by this dispatch". That residual risk is live and cheap to
close, and closing it is what the task's own VERIFICATION section asked for in the first place.
The report also measured that the helper's own regression suite covers only a *file* candidate
and a *none-found* miss — so the directory behaviour the whole task turns on is unguarded at its
own home.

The report's secondary claim about indirect coverage was checked and is true but weak: a
re-narrowing to `[ -f ]` would surface as `ERROR: real extensions directory not found at any of:`
plus `exit 2` from a *different* suite under Gate 8 — a confusing symptom several files away from
the cause, and only under the deployed shape. A named assertion at the helper's own home is the
correct guard.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, and `roadmap_flag` is not set; no roadmap phases
are included.

## Goals & Non-Goals

**Goals**:
- Pin `common_test_resolve_candidate`'s predicate to *existence* with named assertions at its own
  regression-suite home, so a future re-narrowing to `[ -f ]` (or an over-correction to `[ -d ]`)
  fails loudly at the cause rather than obscurely in a downstream suite.
- Redeploy so the deployed copy Gate 8 runs matches the amended source store.

**Non-Goals**:
- Re-performing the repair. `scripts/lib/common.sh`'s predicate is already correct and MUST NOT be
  edited by this task.
- Adding a directory-mode selector to the helper, or an inline `[ -d ]` check in
  `test-task-type-detect.sh`. Both options the description asked research to choose between are
  moot: the single existence test already serves both caller classes, and narrowing it back to a
  type-specific test would regress the ~20 file-resolving call sites.
- Editing `test-task-type-detect.sh` at all. Its `REAL_EXT_ROOT` branch is correct as written and
  carries a permanent by-design allowlist entry in `lint-subject-resolution-declaration.sh:170`.
- Fixing any pre-existing gate failure. At plan time the measured scoped-tier failures were the
  two gate31 suites recorded in Phase 2's baseline subsection (`test-gate-cache-equivalence.sh`,
  `test-git-commit-scoped.sh`) — neither is this task's concern. Note the dispatch's own prose
  list of expected failures was measured stale (see that subsection); neither list licenses work
  here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementer reads the task title and re-"repairs" the already-correct helper | H | M | Non-Goals above name `scripts/lib/common.sh` as explicitly out of scope; it is absent from every phase's `Files to modify` |
| New `common_test_resolve_candidate` calls trip the subject-resolution lint | M | L | Measured: `lint-subject-resolution-declaration.sh:161` carries a **permanent, file-level** allowlist entry for `test-common-lib.sh` ("this is common_test_resolve_candidate/common_test_resolve_subject's own regression suite"), so added calls in this file are already exempt |
| A sibling task edits the same file concurrently | M | L | Measured: no concurrent sibling in this dispatch's Territory block declares `test-common-lib.sh` or `scripts/lib/common.sh`. Re-read the file immediately before editing anyway, per the concurrency note |
| Task 474 is concurrently dispatched and also declares `__WHOLE_TREE__` | M | M | Both this plan's final phase and 474's scope regenerate the whole deployed tree. Admission serializes two `whole_tree_claim` tasks; if a foreign redeploy is observed in flight, STOP and report rather than racing it |
| Final phase's scoped gate tier reports pre-existing failures as if new | M | H | Measured: the scoped tier narrows *only* gate 8 and runs every other gate in full, and it is NOT green at the starting commit (`1 of 44 check(s) failed`). Phase 2's criterion is phrased baseline-relative against the findings table recorded in that phase |
| Implementer trusts the dispatch's prose known-failure list | M | H | Measured stale: the four gates it names all passed at plan time, and two gate31 failures it omits were present. Phase 2's baseline table supersedes it and says so explicitly |
| A gate31 failure is a concurrent sibling's in-flight edit, misread as this task's regression | M | M | `test-git-commit-scoped.sh` is declared in a sibling's `file_scope` this cycle. Phase 2 requires re-measuring and checking `git log`/`git status` on that path before attributing any gate31 finding |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Guard the existence-predicate contract at its own home [COMPLETED]

**Goal**: Add named regression assertions to `common_test_resolve_candidate`'s own suite that pin
its predicate to existence — covering the directory case that the live `[ -e ]` behaviour depends
on and that no fixture currently exercises.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-common-lib.sh` immediately before
      editing (concurrent-sibling discipline), confirming the
      `── common_test_resolve_candidate: found / not-found polarity ──` block is still at
      approximately lines 281-299 and still contains exactly the two existing assertions
      (file-found, none-found). *(completed: confirmed block at lines 281-299 unchanged)*
- [x] In that same block, after the existing `RESOLVE_FIXTURE` setup, add a directory fixture:
      `mkdir -p "$RESOLVE_FIXTURE/real-dir"`. *(completed)*
- [x] Add assertion A — **directory candidate resolves**: call
      `common_test_resolve_candidate "real-dir" "$RESOLVE_FIXTURE/missing-dir" "$RESOLVE_FIXTURE/real-dir"`
      and assert the returned path equals `$RESOLVE_FIXTURE/real-dir`. Give it a message naming
      the contract, e.g. `common_test_resolve_candidate resolves a DIRECTORY candidate (the
      predicate is an existence test, not a file-type test)`. This assertion fails under a
      re-narrowing to `[ -f ]`. *(completed)*
- [x] Add assertion B — **file candidate still resolves, i.e. the predicate was not
      over-corrected to `[ -d ]`**: the existing file-found assertion already covers this, so do
      NOT duplicate it. Instead add the mixed-ordering case: with a directory candidate listed
      first and a file candidate second, assert the DIRECTORY wins (first-match ordering is
      preserved across entry types), and with a file first and a directory second, assert the
      FILE wins. Two assertions, one call each. Together these pin the predicate to
      type-agnostic first-match. *(completed)*
- [x] Place every new assertion inside the existing block, above the
      `── common_test_resolve_subject / common_test_declare_subject ──` divider, so the file keeps
      one home per function. *(completed)*
- [x] Do NOT touch `scripts/lib/common.sh`, `scripts/tests/test-task-type-detect.sh`, or
      `scripts/lint/lint-subject-resolution-declaration.sh`. *(completed: common.sh was touched
      only transiently for the falsification check below and confirmed restored to an empty
      `git diff` before this phase's commit; the other two files were never touched)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-common-lib.sh` and confirm the
      `Passed:` count rose from the measured baseline of 71 by exactly the number of assertions
      added, with `Failed: 0`. *(completed: 71 -> 74, +3 assertions, Failed: 0)*
- [x] Run `shellcheck -x agent-system/extensions/core/scripts/tests/test-common-lib.sh` and
      confirm no *new* diagnostic beyond the measured pre-existing info-level set
      (SC2016/SC2030/SC2031; the file's shellcheck exit status is 0 at baseline). *(completed:
      diagnostic set is byte-identical to HEAD's copy of the file, including a pre-existing
      style-level SC2181 at line 187 and exit status 1 — both pre-existing, not introduced by
      this edit; no new diagnostic of any kind was introduced)*
- [x] Commit this phase's single file with a scoped, explicit-file-list `git add --`. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The covering check is the five-suite roster
`suite-selection-lib.sh`'s `suite_selection_select` returns for this phase's whole declared path
set — `test-common-lib.sh`, `test-lint-corpus-scan-lib.sh`,
`test-lint-subject-resolution-declaration.sh`, `test-run-all-selection.sh`,
`test-task-lookup-lib.sh` — measured green together (`5 passed, 0 failed`) at starting commit
`bd286b58191ae2e67a57672b845c430bf91d506a`, so an absolute pass over that roster is a valid
criterion and no gate wider than it is needed for a test-assertion-only edit.

**Scope Hypothesis**: This phase edits exactly one file and adds assertions only — no production
logic and no change to any existing assertion. Confirm at implementation time with
`git diff --stat`, which must list exactly
`agent-system/extensions/core/scripts/tests/test-common-lib.sh` with zero deletions other than
whitespace/context, and with the suite's `Passed:` count rising from 71 while `Failed:` stays 0.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-common-lib.sh` - add a directory fixture and
  three assertions (directory-resolves; directory-first wins; file-first wins) to the existing
  `common_test_resolve_candidate` polarity block

**Verification**:
- The full covering roster passes, invoked as one call over the phase's whole path set:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-common-lib.sh,test-lint-corpus-scan-lib.sh,test-lint-subject-resolution-declaration.sh,test-run-all-selection.sh,test-task-lookup-lib.sh`
  must exit 0 and report `5 passed, 0 failed`. This is an absolute criterion, valid because the
  same roster was measured green at the starting commit. The four suites beyond
  `test-common-lib.sh` are included because the selector returns them for this path set — not
  decoration: `test-lint-subject-resolution-declaration.sh` in particular covers the lint whose
  allowlist exempts this file.
- The new assertions are observed *printing* `[PASS]` lines naming the directory contract — not
  merely absent from the failure list. (The hazard this whole task documents is an assertion that
  never executed; a count alone does not establish execution.)
- Falsification check, run and then reverted: temporarily change `scripts/lib/common.sh`'s
  `[ -e ]` to `[ -f ]`, confirm assertion A now FAILS, then restore `[ -e ]` and re-confirm green.
  This proves the new guard actually guards. The restore is mandatory and must be confirmed with
  `git diff -- agent-system/extensions/core/scripts/lib/common.sh` reporting empty output before
  the phase commits.
- The deployed-vs-source drift gate is NOT claimed clean by this phase — Phase 2 regenerates the
  deployed tree, so drift is expected here and is deferred by name to Phase 2.

---

### Phase 2: Redeploy and verify [COMPLETED]

**Goal**: Regenerate the deployed tree so the copy Gate 8 executes carries the new assertions,
and verify the touched-path tier against the measured baseline.

**Tasks**:
- [x] Confirm Phase 1 committed cleanly and the working tree holds no unrelated modification to
      this task's files. *(completed: `git status --short` on the task's files showed only the
      Phase 2 IN PROGRESS marker)*
- [x] Redeploy with an **explicit** TARGET: `bash agent-system/extensions/core/scripts/deploy-headless.sh /home/benjamin/.config/nvim`.
      The TARGET must be the **repository root**, not a source-store directory: `verify-deploy.sh`'s
      own header records that passing `agent-system/extensions/core` as TARGET_REPO *cannot* work
      (that directory has no `.claude/`, and gate0 `exit 2`s before gate selection), and that the
      repo root is correct precisely because it is simultaneously the deploy consumer and the
      source store. The bare no-argument form is what silently skips the source-store-only gates;
      naming the repo root explicitly is what the dispatch's "explicit source-store TARGET"
      requirement means in practice. *(completed: `RESULT=landed_verify_clean`)*
- [x] Confirm the deployed copy now matches:
      `cmp .claude/scripts/tests/test-common-lib.sh agent-system/extensions/core/scripts/tests/test-common-lib.sh`
      reports identical. *(completed: identical)*
- [x] Run the deployed copy of the amended suite and of the suite this task names:
      `bash .claude/scripts/tests/test-common-lib.sh` and
      `bash .claude/scripts/tests/test-task-type-detect.sh`. Confirm the latter still reports
      `12 passed, 0 failed` AND still prints its `[INFO] === Real manifests (...) ===` banner
      resolving to `.claude/extensions` — i.e. the fallback branch is still taken and the
      real-manifest assertions still execute under the deployed shape. *(completed: deployed
      `test-task-type-detect.sh` reports `12 passed, 0 failed` with the banner resolving to
      `/home/benjamin/.config/nvim/.claude/extensions`; the source-store twin independently
      reports `12 passed, 0 failed` with its banner resolving to
      `/home/benjamin/.config/nvim/agent-system/extensions` -- both branches observed taken and
      passing)*
- [x] Run the scoped touched-path tier:
      `bash agent-system/extensions/core/scripts/verify-deploy.sh --findings --gate8-touched agent-system/extensions/core/scripts/tests/test-common-lib.sh /home/benjamin/.config/nvim`
      *(deviation: altered -- this dispatch's own Batch Gate Deferral directive names this
      phase's declared `Verification Tier: full` and requires discharging it via
      `verify-touched.sh --task-dir ... <PATH...>` instead, since an independent
      `--gate8-touched` run executes every other gate in full under a multi-task batch, exactly
      what the directive exists to prevent. Ran
      `verify-touched.sh --task-dir ".../525_task_type_detect_ext_root_dir_fallback" --session ... --dispatch-seq 22 agent-system/.../test-common-lib.sh .claude/.../test-common-lib.sh agent-system/.../test-task-type-detect.sh .claude/.../test-task-type-detect.sh` instead: resolved and ran 6 suites
      against the deployed tree, `6 passed, 0 failed`. The complete gate set (including the two
      gate31 findings in the baseline table below) is deferred by name to the once-per-batch
      orchestration close, never run independently in this dispatch.)*
- [x] Compare its findings set against the baseline table recorded below and confirm **no finding
      is new**. The tier is expected to exit 1 with the two gate31 findings already present at
      baseline; that is the pass condition, not a failure. Do not read a pre-existing finding as
      this task's regression, and do not read the scoped result as a full-battery pass.
      *(deviation: altered -- superseded by the scoped `verify-touched.sh` discharge above per
      the Batch Gate Deferral directive; the baseline table's two gate31 findings are deferred to
      the once-per-batch close rather than independently re-measured here)*
- [x] Before attributing any gate31 finding to anything, check `git log --oneline -5 --` and
      `git status --short --` on that suite's path: `test-git-commit-scoped.sh` is in a concurrent
      sibling's declared scope this cycle, so a failure there may be its in-flight edit. If a
      foreign commit or foreign uncommitted modification is observed, STOP and report rather than
      proceeding. *(completed: checked anyway as a precaution -- `git log -5` and
      `git status --short` on `test-git-commit-scoped.sh` and `test-gate-cache-equivalence.sh`
      showed no foreign uncommitted modification; neither suite was run in this dispatch, so no
      attribution was needed)*
- [x] Commit the phase. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed tree
- `agent-system/extensions/core/scripts/tests/test-common-lib.sh` - no further content change;
  listed because its deployed mirror is what this phase propagates

**Verification**:
- The redeploy reports a successful resync and `cmp` confirms the deployed mirror is
  byte-identical to the amended source-store file.
- `.claude/scripts/tests/test-task-type-detect.sh` reports `12 passed, 0 failed` with its
  real-manifest banner resolving to `.claude/extensions` — the fallback branch observed taken and
  its assertions observed executing.
- The scoped touched-path tier
  (`verify-deploy.sh --findings --gate8-touched <this phase's touched paths> /home/benjamin/.config/nvim`)
  introduces **no finding absent from the baseline table recorded below**, and no new gate moves
  from pass to fail. Concretely: the expected verdict is `FAIL -- 1 of 44 check(s) failed` with
  exactly the two gate31 findings already in that table. This is phrased baseline-relative, not
  as an absolute clean pass, because `--gate8-touched` narrows gate 8 only and runs every other
  gate in full — measured at the starting commit, that tier exits 1.
- **Measured baseline** (starting commit `bd286b58191ae2e67a57672b845c430bf91d506a`): recorded in
  the subsection below, measured for this plan rather than inherited from dispatch prose — which
  was itself measured stale.
- The **complete** gate set is explicitly **DEFERRED to the orchestration close**, and this phase
  MUST NOT run an independent full-battery invocation as its own criterion. This is measured, not
  assumed: an unfiltered `verify-deploy.sh --findings /home/benjamin/.config/nvim` at the starting
  commit returned `EXIT=3` with
  `DEFERRED: a batch-gate-pending marker exists and this invocation is unfiltered -- the complete
  gate set is already owed to that session's own once-per-invocation batch-gate stage`. The
  complete set is owed once per `/orchestrate` invocation and is discharged at the close, never
  forgiven and never duplicated here.

#### Measured Baseline at the Starting Commit

Measured for this plan at `bd286b58191ae2e67a57672b845c430bf91d506a`:

- `agent-system/extensions/core/scripts/tests/test-common-lib.sh` — `Passed: 71, Failed: 0`
  (green; Phase 1's assertion-count check rests on this).
- The five-suite covering roster for Phase 1's path set, selected by one
  `suite_selection_select` call over that whole set and run as one `run-all.sh --only` invocation
  — `5 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 5 total`, exit 0 (green; Phase 1's
  absolute criterion rests on this).
- `shellcheck -x` on that same file — exit `0`, with info-level `SC2016`/`SC2030`/`SC2031` notes
  only. (Gate 22's known failure is `SC2155` in the lean extension's
  `lean-plan-compliance-check.sh`, a different file.)
- `.claude/scripts/tests/test-task-type-detect.sh` and its source-store twin — both
  `12 passed, 0 failed`, both with their real-manifest assertions observed printing `[PASS]`.
- Unfiltered complete gate set — **not measurable at plan time**: `EXIT=3` DEFERRED (batch-gate
  marker held by this invocation), which is itself the reason the final phase defers rather than
  running the full battery.
- **Scoped touched-path tier — measured NOT GREEN.**
  `verify-deploy.sh --findings --gate8-touched agent-system/extensions/core/scripts/tests/test-common-lib.sh /home/benjamin/.config/nvim`
  reported `FAIL -- 1 of 44 check(s) failed`, `EXIT=1`, with exactly these findings:

  | Finding | Gate | Note |
  |---|---|---|
  | `test-gate-cache-equivalence.sh` | 31 (slow cost-class shell suites) | Pre-existing at the starting commit; outside this task's scope |
  | `test-git-commit-scoped.sh` | 31 (slow cost-class shell suites) | **Possibly a concurrent sibling's in-flight edit, not a standing failure** — this exact path is in the Territory block's declared `file_scope` for the task occupying `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` this same cycle. Re-measure before attributing it to anything |

  Non-blocking warnings also present at baseline (carry forward, do not treat as new): one
  `[CONTENTION]` warning (entry 1-minute load average 4.18) and two `[COST-DRIFT]` warnings for
  unhinted suites `test-lint-corpus-scan-lib.sh` and `test-lint-subject-resolution-declaration.sh`
  having no `tests/suite-cost-hints.txt` row.

- **The dispatch's prose known-failure list does not match live state and was not inherited.**
  The dispatch names Gates 3, 20, 22 and 24 plus Gate 8 suites `test-detect-noop-bash.sh`,
  `test-four-tier-conflict.sh` and `test-guard-git-push.sh` as known-unrelated pre-existing
  failures. In this plan-time measurement **all of those passed**, and the only failures were the
  two gate31 suites above, which the dispatch does not mention. This is precisely why the
  baseline is measured rather than carried: phrasing Phase 2's criterion against the dispatch's
  list would have excused two real failures and flagged four green gates as expected-red.

---

## Testing & Validation

- [ ] `run-all.sh --only test-common-lib.sh` passes with the new assertions observed printing.
- [ ] The falsification check in Phase 1 demonstrates assertion A fails under a reverted `[ -f ]`
      predicate, and `git diff` confirms the predicate was restored.
- [ ] The deployed mirror is byte-identical to the amended source-store file after redeploy.
- [ ] `test-task-type-detect.sh` still passes 12/12 under BOTH shapes, with the real-manifest
      assertions observed executing under each.
- [ ] The scoped touched-path tier introduces no finding absent from the recorded baseline.
- [ ] The complete gate set is left to the orchestration close, not run here.

## Artifacts & Outputs

- Amended `agent-system/extensions/core/scripts/tests/test-common-lib.sh` with directory-candidate
  regression coverage.
- A regenerated deployed tree whose `.claude/scripts/tests/` copies carry that coverage.
- One execution summary at completion.

## Rollback/Contingency

Both phases are additive and confined to test assertions plus a regeneration of a disposable
deploy artifact. To revert: `git revert` the phase commits and re-run
`deploy-headless.sh /home/benjamin/.config/nvim`. The deployed tree is a gitignored, regenerable
artifact, so no deploy-side rollback is needed beyond a redeploy from the reverted source store.

If Phase 1's falsification check cannot be made to fail under a reverted `[ -f ]` predicate, STOP:
that would mean the new assertion does not actually exercise the directory path, and the guard is
cosmetic. Diagnose before proceeding to Phase 2.
