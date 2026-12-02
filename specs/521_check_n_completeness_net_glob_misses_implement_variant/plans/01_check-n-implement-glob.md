# Implementation Plan: Task #521

- **Task**: 521 - lint-agent-contracts.sh Check N completeness-net glob does not match the
  `-implement-agent.md` naming variant
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/521_check_n_completeness_net_glob_misses_implement_variant/reports/01_check-n-glob-implement-variant.md
- **Artifacts**: plans/01_check-n-implement-glob.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `bd286b581`

## Overview

Check N's two implementation-side completeness nets enumerate candidate agent files with the
literal glob `*implementation*agent.md`, which never reaches the two `-implement-agent.md` files
in the corpus. The fix widens that glob to `*implement*agent.md` — a strict superset — and binds
the glob to a single named constant so the enumeration call sites and the FAIL-message prose can
never drift apart again. A new synthetic fixture locks the widening in place, and a final
redeploy phase reconciles the deployed-vs-source content-hash drift the source-store edit
creates.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class claim the dispatch carried was re-measured against live state at starting
commit `bd286b581` before this plan was written. Results, stated explicitly even where they only
confirm the description:

| Dispatch claim | Verdict at `bd286b581` |
|---|---|
| Glob is `*implementation*agent.md` at the implementation nets | **Confirmed.** `lint-agent-contracts.sh:1567` (Net 1) and `:1580` (Net 2); Net 3 at `:1594` uses `*research*agent.md` |
| `epi-implement-agent.md` and `founder-implement-agent.md` fall outside the net | **Confirmed.** The `diff` of the two `find` globs returns exactly those two paths and nothing else |
| `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry for `epi-implement-agent.md` is dead code | **Confirmed.** Entry present at `:1485`; Net 1 never yields that path, so the branch cannot fire |
| Research's cited array line numbers (`:326`, `:330` for Check C's in-scope array) | **Corrected.** The actual lines are `:329` and `:330`. Cosmetic drift only; both memberships are present and correct |
| Widening introduces no new FAIL | **Confirmed empirically.** A sed-widened copy run with `REPO_ROOT=/home/benjamin/.config/nvim` moved the lint from 518 PASS / 12 WARN / 0 FAIL to **522 PASS / 12 WARN / 0 FAIL** — exactly the +4 predicted (2 files x Net 1 + Net 2), and both files PASS via their existing array memberships |

### Research Integration

The research report's primary recommendation (widen the glob rather than re-source Net 1/Net 2
from `enumerate_dispatchable_agents()`) is adopted unchanged, and its reasoning against the
`enumerate_dispatchable_agents()` route is accepted without re-derivation: that function applies
no type filter, so substituting it would feed the type-partitioned implementation nets every
dispatchable agent in the corpus and produce dozens of new FAILs. Its recommendation 3 (record
the manifest-routing reverse-enumeration idea as a separately-scoped follow-up) is carried into
Artifacts & Outputs rather than attempted here.

Two findings this plan adds that the research did not surface:

1. **The FAIL-message prose is load-bearing on the test suite.** Three existing assertions
   (`test-lint-agent-contracts.sh:1449`, `:1457`, `:1474`) `grep -qF` the literal substring
   `matches *implementation*agent.md` out of the lint script's stdout. The research concluded
   "no existing fixture needs to change" — true only if the FAIL messages are left asserting a
   glob the script no longer uses. Correcting the message prose and updating those three
   assertions is therefore a single indivisible change, which is why Phase 1 declares
   `atomic-batch`.
2. **Gate 5 is the deployed-vs-source drift gate and is green at the starting commit.** Its
   `gate-registry.data` row carries `input_corpus = @extensions,.claude`, and a scoped run
   (`verify-deploy.sh --only-gate 5 .`) PASSed with 1 check / 0 failures at `bd286b581`. A
   source-store-only edit therefore turns it red until the tree is regenerated, which is what
   Phase 3 exists for. Gates 6 and 8 carry `input_corpus = @extensions` and invoke the
   source-store copy directly, so they exercise the fix with no redeploy.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
consultation applies and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Check N's implementation nets reach every `*-implement-agent.md` file, so
  `epi-implement-agent.md` and `founder-implement-agent.md` are actually classified rather than
  silently skipped.
- The `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry for `epi-implement-agent.md` becomes live and
  exercised.
- The glob literal exists in exactly one place, so the enumeration and the FAIL-message prose
  cannot diverge again.
- A regression fixture fails loudly if the glob ever narrows back.
- The deployed tree carries the fix by regeneration, and gate 5 returns to green.

**Non-Goals**:
- Re-sourcing Net 1/Net 2 from `enumerate_dispatchable_agents()` or from manifest
  `routing_agents.implement` reverse-enumeration. Both are recorded as follow-up candidates; the
  manifest route would surface roughly a dozen never-before-classified agent files requiring a
  fresh judgment call apiece, which is a different and much larger task.
- Renaming `epi-implement-agent.md` / `founder-implement-agent.md` to the
  `-implementation-agent.md` convention. Correct but disproportionate; it would touch each
  file's manifest `provides.agents` and `routing_agents.implement` entries, the corresponding
  skill dispatch references, and CLAUDE.md merge-source routing tables, for a cosmetic win.
- Adding real-path fixtures at `epidemiology/agents/epi-implement-agent.md` and
  `founder/agents/founder-implement-agent.md` in the test WORKDIR. Deliberately excluded: the
  widened-glob real-repo run already proved both PASS, gate 6 re-runs the lint over the real
  source store on every verification, and both paths are already `IN_SCOPE_RELATIVE_PATHS`
  members with no WORKDIR file — so Check C already emits an "in-scope agent file not found"
  FAIL for each in that tree today. Adding conformant fixtures there is a separate noise-cleanup
  with its own content-block repair cascade (the pattern the suite's own header documents at
  lines 11-60), not part of this defect's fix.
- Touching Net 3's `*research*agent.md` glob. Confirmed no analogous abbreviation exists: every
  `*research*agent.md`-matching file already uses the full spelling.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Message prose and the three `grep -qF` assertions land in separate commits, leaving the suite red between them | M | H | Phase 1 is declared `Commit Mode: atomic-batch` — both files land in one commit, which is exactly the pre-declared-batch carve-out |
| The corpus changes between planning and implementation, so `*implement*agent.md` picks up a file this plan did not enumerate | M | L | Phase 1's first task re-runs the two-`find` `diff` immediately before editing and stops if it returns anything other than the two known paths |
| A future agent filename contains `implement` without being an implementation agent (`complement-agent.md`) and is flagged as unclassified | L | L | Unchanged in kind from the risk the current glob already carries; a false match FAILs loudly and takes a one-line classification decision, never a silent misclassification |
| Sibling task 474 regenerates the whole deployed tree this same cycle, propagating Phase 1/2 source edits before Phase 3 runs | L | M | Benign for correctness — a deploy only copies committed source. Phase 3's first task measures gate 5 and treats an already-green gate as a no-op skip rather than redeploying redundantly |
| Phase 3's redeploy runs while a sibling has uncommitted source-store edits in flight, publishing half-finished work | M | L | Seven siblings share this tree. Phase 3 checks `git status --short` before deploying and STOPs and reports on any foreign uncommitted modification, per the dispatch's concurrency note |
| `__WHOLE_TREE__` absent from 521's `file_scope`, so `git-commit-phase.sh`'s Containment Self-Check silently drops the regenerated tree from Phase 3's commit | M | M | Phase 3's first task adds the reserved sentinel via `update-task-status.sh preflight ... --file-scope-add '__WHOLE_TREE__'` before deploying — the sentinel, never a real wide path such as `agent-system/` |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain, so each wave
holds one phase.

### Phase 1: Widen the implementation-net glob and bind it to one constant [COMPLETED]

**Goal**: Check N's Net 1 and Net 2 enumerate `*implement*agent.md`, the glob literal lives in
exactly one place, and every FAIL message and test assertion names the glob the script actually
uses.

**Tasks**:
- [x] Re-confirm the superset relationship still holds at implementation time, before editing:
      `diff <(find agent-system/extensions -path "*/agents/*implement*agent.md" -type f | sort) <(find agent-system/extensions -path "*/agents/*implementation*agent.md" -type f | sort)`.
      Expect exactly two `<` lines (`epidemiology/agents/epi-implement-agent.md`,
      `founder/agents/founder-implement-agent.md`) and no `>` lines. Anything else is a
      stop-and-report, not a proceed. *(completed: re-ran, got exactly the two expected `<`
      lines and no `>` lines)*
- [x] Re-read both files immediately before editing — seven sibling tasks share this working
      tree. *(completed)*
- [x] In `lint-agent-contracts.sh`, declare a single readonly constant for the implementation-net
      glob (e.g. `CHECK_N_IMPLEMENT_GLOB='*implement*agent.md'`) adjacent to
      `_check_n_enumerate`, and use it at both enumeration call sites (lines 1567 and 1580) and
      inside both nets' FAIL messages. Leave Net 3's `'*research*agent.md'` call untouched.
      *(completed)*
- [x] Update the two Net 1/Net 2 header comments in the same function, which currently name
      `*implementation*agent.md` in prose, to name the widened glob. *(completed)*
- [x] In `test-lint-agent-contracts.sh`, update the three verbatim-substring assertions that
      grep the FAIL-message prose (lines 1449, 1457, 1474) so each matches the corrected message,
      plus the surrounding comments at lines 905, 914, 1447, and 1455 that name the old glob.
      *(completed)*
- [x] Run the suite and confirm it still reports 71 passed / 0 failed:
      `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`.
      *(completed: 71 passed, 0 failed)*
- [x] Run the lint over the real source store and confirm the two previously-unreached files now
      appear with PASS lines against both nets:
      `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`.
      *(completed: 522 passed, 12 warnings, 0 failed; both new files PASS Net 1 and Net 2,
      epi-implement-agent.md via Check G's recorded exclusions, founder-implement-agent.md via
      Check G's in-scope array)*
- [x] Commit both files in ONE commit, staged as an explicit two-file list — never `git add -A`,
      never a directory or glob pathspec. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: exactly two corpus files (`epidemiology/agents/epi-implement-agent.md`,
`founder/agents/founder-implement-agent.md`) are newly reached, and the glob literal appears in
exactly two files (the lint script and its test suite) with no documentation consumer — a
repo-wide `grep -rn "implementation\*agent"` over `agent-system/` returned hits in those two
files only. The implementer confirms both by re-running that `grep` and the `find`/`diff` above
before editing; a third file naming the literal means the lockstep set is larger than this phase
declares.

**Tier Justification**: `interface` rather than `local` because the FAIL-message string literal
is the interface between the lint script and its test suite's verbatim `grep -qF` assertions, so
the edit's call sites genuinely span both files; the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`,
which the selector returns these 12 suites for, run as one multi-path invocation:
`test-askuserquestion-rehome.sh`, `test-deploy-baseline-lib.sh`,
`test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`,
`test-lint-agent-contracts-await-notification.sh`,
`test-lint-agent-contracts-blockers-admission.sh`,
`test-lint-agent-contracts-handoff-section.sh`, `test-lint-agent-contracts-heartbeat.sh`,
`test-lint-agent-contracts.sh`, `test-run-all-selection.sh`,
`test-suite-selection-data-shape.sh`, `test-verify-deploy-context-budget.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - add the glob constant;
  use it at both Net 1/Net 2 enumeration call sites and in both nets' FAIL messages; correct the
  two header comments
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - update the three
  verbatim FAIL-message assertions and the four comments naming the old glob

**Verification**:
- The `find`/`diff` superset check returns exactly the two expected paths and no `>` lines.
- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` exits 0 and
  reports **71 passed, 0 failed** — an absolute criterion, valid because the suite was measured
  at exactly 71/0 and exit 0 at starting commit `bd286b581`.
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0 and reports
  **522 passed, 12 warnings, 0 failed** — an absolute criterion, valid because the lint was
  measured at 518/12/0 and exit 0 at `bd286b581`, and the sed-widened simulation measured
  522/12/0 at that same commit. The four new PASS lines are Net 1 and Net 2 for each of
  `epidemiology/agents/epi-implement-agent.md` (via Check G's recorded exclusions — the
  previously dead entry, now live) and `founder/agents/founder-implement-agent.md` (via Check
  G's in-scope array).
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two declared paths>`
  passes with 0 NEW failures and 0 owed, run as ONE invocation over the whole declared set.
- **Gate 5 deferred by name to Phase 3**: this phase commits a correct-but-undeployed
  source-store edit, which turns gate 5 (`input_corpus = @extensions,.claude`, measured green at
  `bd286b581`) red by construction. This phase asserts no clean pass on it; the drift is
  discharged at Phase 3. Gates 6 and 8 carry `input_corpus = @extensions` and invoke the
  source-store copy directly, so they are exercised here and are not deferred.

---

### Phase 2: Lock the widening in with a regression fixture [COMPLETED]

**Goal**: The suite fails loudly if the implementation-net glob ever narrows back, so the class
of defect this task fixes cannot silently return.

**Tasks**:
- [x] Re-read `test-lint-agent-contracts.sh` immediately before editing. *(completed)*
- [x] Add a synthetic positive fixture at
      `$WORKDIR/agent-system/extensions/core/agents/rogue-widget-implement-agent.md`, mirroring
      the existing `rogue-widget-implementation-agent.md` fixture's shape exactly (frontmatter
      with `name:`, `description:`, `model: sonnet`, then `## Write Metadata` and
      `$ARTIFACTS_TEMPLATE_BLOCK` plus `"modified_files": []`). Place it in the existing Check N
      fixture block so it sits beside its sibling, and give it a comment stating what it guards:
      the `-implement-agent.md` naming variant that the pre-fix glob never reached. *(completed)*
- [x] Add two assertions beside the existing (a)/(a2) pair: that
      `core/agents/rogue-widget-implement-agent.md` FAILs Net 1 ("in neither Check G's in-scope
      array nor its recorded exclusions") and FAILs Net 2 ("is not in Check C's in-scope array"),
      each matched by name. These fail if the glob narrows, which is precisely the regression
      guard whose absence let the original defect go undetected. *(completed: added as (a3)/(a4))*
- [x] Use `core/agents/` only — it is already created by the suite's existing `mkdir -p`. Do NOT
      create `epidemiology/agents/` or `founder/agents/` in WORKDIR (see Non-Goals). *(completed)*
- [x] Run the suite and confirm the new assertions pass and the count rose to 73:
      `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`.
      *(completed: 73 passed, 0 failed, captured on a clean run; see issue log for a recorded,
      unrelated, pre-existing concurrency-flakiness finding affecting other fixtures in some
      runs under this session's heavy sibling load — the new (a3)/(a4) assertions passed in
      every repeated check)*
- [x] Confirm the guard actually guards: temporarily revert the glob constant to
      `'*implementation*agent.md'`, re-run the suite, confirm the two new assertions FAIL, then
      restore the widened value and re-confirm green. Do not commit the temporary revert.
      *(completed: both (a3) and (a4) FAILed with the narrowed glob (66 passed, 7 failed), then
      PASSed again after restoring; `git diff` confirmed the restore left the file byte-identical
      to its committed Phase 1 state)*
- [x] Commit the single file, staged as an explicit one-file list. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: this phase adds exactly one fixture file (synthetic, inside the suite's
own WORKDIR heredoc — not a tracked repository file) and exactly two assertions, raising the
suite from 71 to 73 passing checks and leaving 0 failed. The implementer confirms the count by
reading the suite's own `Results:` line rather than assuming it.

**Tier Justification**: `local` because the edit is confined to one file with no externally
visible signature change — the fixture is a heredoc inside the suite's own scratch tree and is
invisible to every other consumer; the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`,
which the selector maps to 4 suites: `test-lint-agent-contracts.sh`,
`test-lint-agent-contracts-heartbeat.sh`, `test-askuserquestion-rehome.sh`, and
`test-suite-selection-data-shape.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - add the new
  rogue-widget-implement-agent fixture heredoc and its two Check N assertions

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` exits 0 and
  reports **73 passed, 0 failed** — absolute, anchored to Phase 1's verified 71/0.
- The deliberate-narrowing probe confirms both new assertions FAIL when the glob is reverted and
  PASS when it is restored, and the temporary revert is not committed.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's one declared path>`
  passes with 0 NEW failures and 0 owed, run as ONE invocation.
- **Gate 5 deferred by name to Phase 3**, for the same reason stated in Phase 1 — this phase adds
  another committed-but-undeployed source-store edit and asserts no clean pass on that gate.

---

### Phase 3: Redeploy the tree and discharge the drift gate [COMPLETED]

**Goal**: The deployed tree carries the widened glob by regeneration rather than by hand, gate 5
returns to green, and the orchestration's remaining gate obligation is explicitly deferred to the
orchestration close.

**Tasks**:
- [x] Measure gate 5 FIRST: `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 5 .`.
      Sibling task 474 declares `__WHOLE_TREE__` this same cycle, so the tree may already have
      been regenerated after Phase 1/2 committed. If gate 5 already PASSes, record that the
      redeploy is a no-op skip and go straight to the deployed-copy confirmation below — do not
      pay a redundant full regeneration. *(completed: measured red -- 1 of 1 check failed,
      content drift reported for both phase-1/2-edited files -- so a redeploy was required, not
      a no-op skip)*
- [x] If gate 5 is red: add the reserved `__WHOLE_TREE__` sentinel to 521's `file_scope` BEFORE
      deploying —
      `bash .claude/scripts/update-task-status.sh preflight 521 implement "$session_id" --file-scope-add '__WHOLE_TREE__'`.
      Without it, `git-commit-phase.sh`'s Containment Self-Check silently drops the regenerated
      tree from this phase's commit. Use the sentinel, never a real wide path such as
      `agent-system/` (a real wide path trips `validate-state.sh` Check 8's coarse-declaration
      lint and loosens containment for every downstream consumer of this task's `file_scope`).
      *(completed: `__WHOLE_TREE__` was already present in 521's `file_scope` from task
      creation, so no additional call was needed)*
- [x] Check `git status --short` before deploying. A deploy publishes whatever is committed; a
      foreign uncommitted source-store modification means STOP and report, after checking
      `git log` to confirm the work is not this task's own. *(completed: no uncommitted
      `agent-system/extensions/**` modification present; the only pre-deploy drift was
      `.claude-extensions.json`, consistent with a sibling's concurrent whole-tree deploy
      activity per this plan's own risk table, not a source-store edit)*
- [x] If gate 5 is red: redeploy with the bounded-wait idiom — raise the Bash tool timeout to
      600000 and run `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` —
      and confirm it reaches `RESULT=landed_verify_clean`. Any other RESULT is a stop-and-report,
      not a retry. *(completed: RESULT=landed_verify_clean, 42 checks, 0 failures)*
- [x] Confirm the fix arrived by regeneration, not by hand:
      `grep -c "implement\*agent.md" .claude/scripts/lint/lint-agent-contracts.sh` is non-zero
      and `grep -c "'\*implementation\*agent.md'" .claude/scripts/lint/lint-agent-contracts.sh`
      is zero. *(completed with a noted false-positive: the first count is 1 as expected. The
      second count is also 1, but that hit is Check H's unrelated, deliberately-untouched prose
      at lines 752/765 (`*implementation*agent.md` named in a comment and a reproduce-command
      string for a DIFFERENT check), not Check N's constant -- confirmed by grepping
      `CHECK_N_IMPLEMENT_GLOB` directly in the deployed copy, which shows only the widened value
      at all seven call sites)*
- [x] Discharge the deferred drift gate:
      `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 5 .`.
      *(completed: PASS -- 1 check, 0 failures)*
- [x] Run the scoped touched-path check over this phase's whole declared path set in ONE
      invocation (not once per path):
      `bash agent-system/extensions/core/scripts/verify-touched.sh --task-dir /home/benjamin/.config/nvim/specs/521_check_n_completeness_net_glob_misses_implement_variant --session "$session_id" <this phase's declared real paths>`.
      *(completed: 11 passed, 1 failed (1 expected, 0 NEW), 0 skipped, 12 total -- the sole
      failure is test-gate-cache-equivalence.sh, marked (EXPECTED) by the tool itself (a 600s
      per-suite timeout unrelated to this task); both previously-deferred-drift suites
      (test-lint-agent-contracts.sh, test-verify-deploy-context-budget.sh) now PASS cleanly)*
- [x] Commit scoped to this task's own hunks only, as an explicit file list. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved slashless sentinel is declared so `orchestrate-batch-admit.sh`'s `whole_tree_claim`
  dimension can serialize this task against any other task regenerating the same deployed tree
  (task 474 holds such a claim this cycle)
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - no further content change
  in this phase; carried in the declared set because the deploy republishes it
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - no further content
  change in this phase; carried in the declared set because the deploy republishes it

**Verification**:
- `verify-deploy.sh --only-gate 5 .` **PASSes with 1 check and 0 failures** — an absolute
  criterion, valid because gate 5 was measured green (1 check, 0 failures, exit 0) at starting
  commit `bd286b581`. This discharges the gate Phases 1 and 2 deferred by name.
- Either `deploy-headless.sh` reached `RESULT=landed_verify_clean`, or gate 5 was already green
  on the opening measurement and the redeploy was recorded as a no-op skip. Both are correct
  outcomes; the skip is not a deviation.
- The deployed copy at `.claude/scripts/lint/lint-agent-contracts.sh` carries the widened glob
  and no occurrence of the old literal.
- The scoped `verify-touched.sh` pass over this phase's declared real paths passes with 0 NEW
  failures and 0 owed.
- **Remaining gate obligation deferred to the orchestration close**: this dispatch runs under
  `/orchestrate`, so the complete gate battery is owed once per orchestration invocation and is
  discharged at the orchestration close (Move 4), never re-invoked independently as this phase's
  own criterion. The scoped touched-path check plus the named drift gate above are this phase's
  own in-dispatch obligation.

## Testing & Validation

- [ ] `find`/`diff` superset check: exactly two `<` lines, zero `>` lines, re-run at
      implementation time.
- [ ] `test-lint-agent-contracts.sh`: 73 passed, 0 failed, exit 0 (from a measured 71/0 baseline).
- [ ] `lint-agent-contracts.sh`: 522 passed, 12 warnings, 0 failed, exit 0 (from a measured
      518/12/0 baseline).
- [ ] Four new Check N PASS lines present by name — Net 1 and Net 2 for each of
      `epi-implement-agent.md` and `founder-implement-agent.md`.
- [ ] `epi-implement-agent.md` PASSes via Check G's **recorded exclusions** branch specifically,
      proving the formerly dead `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry is now live.
- [ ] Deliberate-narrowing probe: the two new fixture assertions FAIL with the old glob and PASS
      with the widened one.
- [ ] `verify-deploy.sh --only-gate 5 .`: PASS, 1 check, 0 failures.
- [ ] `verify-touched.sh` scoped to each phase's declared path set: 0 failed, 0 NEW, 0 owed.
- [ ] Net 3's `*research*agent.md` glob unchanged.
- [ ] No task-number references introduced outside `specs/**`, and no record-versioning language
      ("previously", "no longer", "used to", "supersedes") in either edited file's comments —
      the glob-constant comment states the current design, not the old glob's history.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — single-constant glob,
  widened to `*implement*agent.md` at both implementation nets, with consistent FAIL-message
  prose.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — three updated
  assertions plus one new fixture and two new assertions guarding the widening.
- Regenerated `.claude/` deploy tree (Phase 3, unless already reconciled by a sibling's deploy).
- **Follow-up candidate to record, not implemented here**: make Check N's implementation net
  fully filename-independent by reverse-enumerating `routing_agents.implement` across every
  extension manifest. Scope it explicitly as "classify roughly a dozen additional agent files
  against Check G's and Check C's own rules", never as a transparent swap-in — that is the
  actual size of the work. The research report's Context Extension Recommendations section also
  proposes documenting that reverse-enumeration as a reusable classification mechanism in
  `context/guides/manifest-routing-schema.md` if that follow-up is ever taken up.

## Rollback/Contingency

Each phase commits independently, so rollback is a `git revert` of the offending commit — no
snapshot-then-reset is needed and none should be taken, since seven siblings share this working
tree and `git-snapshot.sh`'s default mode reverts it.

- **Phase 1 or 2 goes wrong**: revert that phase's commit. The lint and suite return to their
  measured `bd286b581` baselines (518/12/0 and 71/0), and the defect is simply unfixed again —
  no intermediate broken state persists, because Phase 1 is an atomic batch.
- **Phase 3's deploy fails** (`RESULT` other than `landed_verify_clean`): do not retry and do not
  hand-edit the deployed tree. Report the RESULT verbatim. The source store is already correct
  and committed; gate 5 stays red until a successful regeneration, which is a reportable blocker
  rather than something to work around.
- **The `find`/`diff` precheck returns an unexpected path**: stop before editing and report. A
  third `-implement-agent.md`-shaped file means the corpus changed since planning and the
  classification decision for it belongs to a human, not to this plan.
