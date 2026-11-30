# Implementation Plan: Task #570

- **Task**: 570 - stall_suspected counts unattributed commits
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: #519 (infra_exempt_transport_error_dispatch_deaths), #543 (stall/strand re-prompt remedy text) -- declared ordering dependencies on the same script; #501 depends on this task
- **Research Inputs**: specs/570_stall_signal_counts_unattributed_commits/reports/01_stall-commit-attribution.md
- **Artifacts**: plans/01_stall-commit-attribution.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 1d0b67800

## Overview

`stall_suspected`'s commit term counts any commit touching `$TASK_DIR` since `dispatch_start_ts`
with no attribution, so two commit provenances that cannot belong to the dispatch under judgement
satisfy it: an earlier dispatch_seq's own phase commit, and postflight's own per-task commit for
this same cycle. The fix narrows the existing commit term along two independent axes without
touching the conjunction's shape: attribution is keyed on the commit message's task/phase marker
(replacing `$TASK_DIR` path scoping, which also closes the structural blind spot in a repository
whose `specs/` is gitignored), and the canonical probe's measurement is captured EARLY -- before
WORK (i)'s own commit -- mirroring the two ordering-based exclusions this script already relies
on (`rd_stall_*` and WORK (m)'s `dispatch-metrics.sh` call). The attribution predicate lands in a
new `scripts/lib/commit-attribution-lib.sh` so both stall probes consult one implementation and a
later branch-aware per-task commit attribution can reuse it.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch flagged, checked against live state at `1d0b67800`:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/\*\*"** -- CONFIRMED.
   `.claude-extensions.json` resolves `extensions.core.source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`. The deployed tree is additionally
   reported STALE for `core` in this dispatch's own deploy-freshness context, so the redeploy
   step is owed regardless.
2. **The `rd_stall_*` comment's quoted asymmetry** -- CONFIRMED verbatim at
   `orchestrate-cycle-postflight.sh:1097-1099`: "WORK (i)'s own per-task commit (~line 1843)
   lands strictly between this point and that later computation, so a commit this block sees
   here is necessarily the DISPATCHED AGENT's own work, never postflight's". The parenthetical
   line number has drifted: WORK (i)'s `git-commit-scoped.sh` call is now at line 2343, and the
   comment's forward references to the canonical sites ("~2199 and ~2242") are now 2699 and 2742.
   The claim itself holds; only its line citations are stale.
3. **The DELIBERATE NON-WIDENING comment** -- CONFIRMED at lines 2694-2698, reading exactly as the
   dispatch describes: it refuses to OR a stale-dispatch_seq signal into the trigger, on the
   ground that a stale seq cannot distinguish an abandoned wrap-up from an instant death. This
   plan narrows the commit term and adds no disjunct, so that ruling stands unchanged. The test
   suite pins it mechanically (VERIFY (4), test line 1435).
4. **RE-MEASURED: "both stall probes ... are `git log --since=... -- "$TASK_DIR"`"** -- CONFIRMED,
   with the referent made explicit: the two probes of that shape are the canonical
   `stall_commit_count` (line 2702) and the record-time `rd_stall_commit_count` (line 1110).
   `stranded_suspected` is NOT one of them -- its own comment at lines 2718-2719 states it is
   "DELIBERATELY NOT stall_suspected's commit-gated trigger", so it carries no `$TASK_DIR` git-log
   probe and stays out of scope as the hard constraints require. The structural-zero consequence
   in a gitignored-`specs/` repository is confirmed by reading the code; it is not reproduced in a
   fixture here either.

Additional live measurements taken at `1d0b67800` for this plan's verification criteria:

- `scripts/tests/test-orchestrate-cycle-postflight.sh`: **398 passed, 0 failed, rc=0** -- GREEN.
- `scripts/lint/lint-unit-integration-boundary.sh`: **rc=1, 3 violations across 189 discovered
  suites** -- NOT green. The three are `test-audit-task-proposals.sh`, `test-option-render.sh`,
  `test-task-readiness-lib.sh`, none of them this task's territory. Criteria naming this lint are
  phrased baseline-relative below.
- `shellcheck -S warning` over `orchestrate-cycle-postflight.sh`,
  `lib/specs-ignore-lib.sh`, `tests/test-orchestrate-cycle-postflight.sh`: rc=0 -- clean.

### Research Integration

The research report's three load-bearing findings are adopted:

- **Provenance 2 is the dominant leak and is closed by ordering, not filtering.** WORK (i) (line
  2249) is gated on `is_live && research_gate_failed != true` -- never on `have_outcome` -- and
  unconditionally stages `"${TASK_DIR}/"`. The canonical probe at 2702 runs after it. Every live
  cycle that has anything to stage under `TASK_DIR` therefore sees its own commit. The script
  already has two sites that avoid this purely by running earlier (`rd_stall_*` at 1110, WORK
  (m)'s metrics call at 2239); `strand_probe_verdict`'s EARLY capture at line 2501 is a third
  precedent for the exact shape used here -- capture early, consume at the canonical site.
- **No commit in this codebase carries a dispatch_seq.** Confirmed: `git-commit-scoped.sh` appends
  a `Session: {session_id}` trailer and nothing else identity-bearing. A dispatch_seq-level key is
  a new primitive, not a reuse, so this plan does not build one and states the residual in code.
- **The existing fixtures cannot catch this.** Every `stall_suspected` fixture (S1/S1b/S2/S3/S4 at
  test lines ~3870-3960, J1/J2/J3 at ~1253-1420, fixture 1000 at ~2297) runs `run_sut ...
  --dry-run`, which sets `is_live=false` and skips WORK (i) entirely. Live-mode fixture
  infrastructure already exists in the same file (the fixtures at lines 240/299/347/392 exercise
  WORK (i) directly), and a gitignored-`specs/` fixture already exists at line 4643, so both new
  fixture shapes need new fixtures, not new infrastructure.

Research Recommendation 2's second candidate (a baseline commit-set or HEAD sha captured at
`dispatch_start_ts` mint time) is **rejected**, for three stated reasons: it widens the edit
surface into `orchestrate-cycle-plan.sh`'s dispatch-build pipeline; it duplicates state
`dispatch_start_ts` already exists to carry; and `orchestrate-cycle-plan.sh` plus its own suite
are declared file territory of concurrent sibling 577 this same cycle. The message-marker key is
also what the RE-MEASURED ruling explicitly requests, and is the only path-scoping-independent
mechanism, so it is the one adopted.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` is set, so no roadmap
consultation or roadmap phases apply.

## Goals & Non-Goals

**Goals**:

- Narrow the existing commit term so a commit that cannot belong to the dispatch under judgement
  stops satisfying it, with the conjunction's shape and the commit-gated discrimination intact.
- Close the postflight-own-commit leak (Provenance 2) mechanically, by the same ordering device
  the script's two existing exclusions already use.
- Key attribution on the commit message's task/phase marker rather than `$TASK_DIR` paths, closing
  the gitignored-`specs/` structural blind spot as a side effect.
- Put the predicate in one reusable library both stall probes consult, so a later branch-aware
  per-task commit attribution can source it rather than reinvent the convention.
- Give the defect regression coverage it structurally lacks today: a live (non-`--dry-run`)
  fixture for Provenance 2, an earlier-phase-commit fixture for Provenance 1, and a
  gitignored-`specs/` fixture for the blind spot.

**Non-Goals**:

- Touching `stranded_suspected`'s trigger expression, or merging the two fields. It is lexically
  separate, carries no commit probe, and is out of scope per the hard constraints.
- Adding any disjunct to `stall_suspected`'s trigger, including a stale-dispatch_seq signal. The
  DELIBERATE NON-WIDENING ruling stands.
- Introducing a dispatch_seq marker into commit messages or `git-commit-scoped.sh`. That is a new
  primitive with a repo-wide blast radius; the residual it would close is documented in code
  instead.
- Editing `skills/skill-orchestrate/SKILL.md`, `docs/architecture/handoff-schema.md`, or
  `docs/architecture/orchestrate-state-machine.md`. The emitted field keeps its name, type, and
  advisory contract, so the consumer documentation is not invalidated; all three are also
  declared territory of concurrent siblings 577 and 742 this cycle.
- Changing `orchestrate-cycle-plan.sh` or the dispatch-build pipeline (see the rejected candidate
  above).
- Reclassifying any defect, verdict, severity, or `failed_tasks` bookkeeping. The field stays
  purely advisory.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Message-marker keying under-counts a genuine agent commit whose subject does not match the convention, making a real abandoned wrap-up stop firing (violates a hard constraint) | H | M | The predicate is a **deny-list over a broad positive key**, never an allow-list: any commit carrying this task's own `task {N}` marker counts unless its subject is provably another dispatch's. An unrecognized subject still counts, so the failure direction is "keeps firing", not "stops firing". |
| Phase=plan loses coverage, because a plan-phase agent produces no commits of its own (postflight commits the plan) | M | M | Deliberately NOT acted on. The deny-list excludes only subjects provably belonging to another dispatch; it never excludes a commit for being plan-phase. Phase 3 carries a Scope Hypothesis requiring the implementer to confirm whether any plan-path agent commits before trusting any phase-shaped reasoning. |
| The EARLY-capture site lacks a variable the probe needs | M | L | All inputs are established well before WORK (i): `have_outcome` is last assigned at line 952, `dispatch_start_ts` at 486-491, `phase`/`task_number`/`TASK_DIR`/`SKILL_REPO_ROOT`/`notice_prefix` during argument parsing. Phase 3 re-verifies availability at the chosen site rather than assuming it. |
| VERIFY (4)'s verbatim pin (test line 1435) fails because the canonical block's lines change | M | H | Expected, not a surprise: the pin reads `sed -n '/^stall_suspected=false$/,+6p'`. Phase 3 updates the pinned expression in the same phase as the rewire, and keeps the pin asserting the unwidened conjunction rather than deleting it. |
| Dependencies #519 and #543 restructure the same branch or the same remedy text in this script, producing a conflict | M | M | Both are declared ordering dependencies so batch admission serializes rather than parallelizes them. Each phase re-reads the file immediately before editing, per the dispatch's concurrency note. |
| Concurrent siblings edit shared territory this same cycle | M | M | No sibling declares any file in this plan's scope. Every phase re-reads before editing, stages only its own hunks by explicit file list, and never uses `git-snapshot.sh` in reverting mode. |
| The boundary lint is already red at the starting commit, so a bare "lint passes" criterion can never be met | L | H | Measured: 3 violations, named above. Every criterion naming that lint is phrased baseline-relative. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is strictly sequential: phases
2-4 all edit `orchestrate-cycle-postflight.sh` and/or its single suite, and each phase's commit
must leave that suite green.

---

### Phase 1: Attribution library and its registration surfaces [COMPLETED]

**Goal**: One reusable predicate answering "does this commit belong to the dispatch under
judgement?", with its own suite, registered in every surface a new script and a new suite are
owed.

**Tasks**:

- [x] Re-read `scripts/lib/specs-ignore-lib.sh`'s header as the structural model (contract
      statement, fail-open posture, explicit consumer enumeration, sourced-never-executed, never
      calls `exit`). *(completed)*
- [x] Create `agent-system/extensions/core/scripts/lib/commit-attribution-lib.sh` exporting a
      counting function over an attributed commit set. Contract to implement:
      - Positive key: the commit subject carries this task's own marker at a word boundary --
        both sanctioned subject shapes, `task {N}: {action}` and `task {N} phase {P}[.{O}]:
        {name}`. Implemented as `git log --since="@${ts}" --format=... --extended-regexp
        --grep="^task ${n}([ :])"` with NO `-- <pathspec>`, so the count is independent of whether
        `specs/` is tracked.
      - Deny-list, applied over the positive key: a subject that provably belongs to a DIFFERENT
        dispatch of the same task. Two members: (a) postflight's own bookkeeping subjects
        (`orchestration paused`, `orchestration dispatch`, `request research`) -- the
        defense-in-depth backstop for Provenance 2, independent of ordering; (b) a phase-closing
        subject for a phase other than the dispatch's own phase (`complete research` when
        `phase != research`, `create implementation plan` when `phase != plan`, `complete
        implementation` when `phase != implement`) -- Provenance 1's measured case.
      - Direction of failure, stated in the header: an unrecognized subject COUNTS. The deny-list
        never grows into an allow-list, because under-counting makes a genuine abandoned wrap-up
        stop firing, which a hard constraint forbids.
      - Residual, stated in the header: a same-phase re-prompt at a later dispatch_seq whose prior
        seq produced identically-shaped subjects is NOT distinguishable by message alone. Closing
        it needs a dispatch_seq marker in the commit message or trailer, which no commit in this
        codebase carries today; the ordering device below is what covers the postflight case, and
        this residual is accepted and documented rather than silently left unmentioned.
      - Fail-open rc/stdout posture mirroring `specs-ignore-lib.sh`: a git failure or an
        indeterminate read yields `0` on stdout, never a nonzero exit propagated to a caller.
        *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-commit-attribution-lib.sh` using
      `common.sh`'s `common_test_pass`/`common_test_fail`/`common_test_info` harness as every
      sibling `test-*-lib.sh` does. Cases: a conventional agent sub-step subject counts; an
      earlier phase's closing subject does not, for each of the three phase values; each of
      postflight's own bookkeeping subjects does not; an unrecognized subject DOES count
      (the fail-open-direction pin); a commit under a gitignored `specs/` tree still counts (the
      blind-spot pin, keyed on the message, not the path); a commit for a different task number
      does not; a commit before `dispatch_start_ts` does not; a git failure yields `0` and a zero
      exit. *(completed: 15 passed, 0 failed)*
- [x] Register the new library in `agent-system/extensions/core/manifest.json`'s
      `provides.scripts[]` -- it enumerates every `lib/*.sh` and `tests/*` entry explicitly, so an
      unregistered file simply never deploys. *(completed)*
- [x] Register the new suite in `agent-system/extensions/core/manifest.json`'s `provides.scripts[]`
      and add its row to `scripts/tests/suite-classification.data`
      (`test-commit-attribution-lib.sh<TAB>unit<TAB>-`, matching
      `test-specs-ignore-lib.sh`'s own row shape). *(completed)*
- [x] Add the pairing row to `scripts/tests/suite-selection-map.data` naming
      `lib/commit-attribution-lib.sh -> test-commit-attribution-lib.sh`, and a wall_ms row to
      `scripts/tests/suite-cost-hints.txt`, so the new suite does not fall through to
      `unmapped-fallback-lib.sh`'s OWED path. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/test-commit-attribution-lib.sh` is the new code's own
covering suite, and `lint/lint-unit-integration-boundary.sh` is the specific check that fails on
an unregistered or misclassified suite -- no consumer reads the library yet at this phase's close.

**Scope Hypothesis**: this phase asserts the registration set is exactly five files
(`manifest.json`, `suite-classification.data`, `suite-selection-map.data`,
`suite-cost-hints.txt`, plus the two new files themselves). Confirm at implementation time by
grepping for every consumer of a suite basename list before committing -- if a sixth registry
names suites, add its row in this same phase rather than deferring it.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/commit-attribution-lib.sh` - new; the attributed-commit
  predicate and its contract header
- `agent-system/extensions/core/scripts/tests/test-commit-attribution-lib.sh` - new; the suite
- `agent-system/extensions/core/manifest.json` - add both new paths to `provides.scripts[]`
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - add the suite's
  unit/integration row (commit-blocking: the boundary lint fails on an unclassified suite)
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - add the
  source-file -> suite pairing row
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - add the advisory wall_ms row

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-commit-attribution-lib.sh` exits 0 with
  zero failures.
- `shellcheck -S warning` is clean on both new files (baseline for the existing in-scope files is
  clean at `1d0b67800`, so any new finding is this phase's own).
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` reports no
  more than its measured baseline of 3 violations at `1d0b67800`
  (`test-audit-task-proposals.sh`, `test-option-render.sh`, `test-task-readiness-lib.sh`) and
  names no violation mentioning `test-commit-attribution-lib.sh`.
- `jq -e '.provides.scripts | index("lib/commit-attribution-lib.sh")' manifest.json` succeeds, and
  the same for the suite path.

---

### Phase 2: Rewire the record-time probe onto the library [COMPLETED]

**Goal**: The record-time `rd_stall_commit_count` site consults the library, proving the predicate
against real postflight behavior at the site that is already ordering-safe, before the canonical
site's ordering work begins.

**Tasks**:

- [x] Re-read `orchestrate-cycle-postflight.sh` lines 1085-1150 immediately before editing.
      *(completed)*
- [x] Source `lib/commit-attribution-lib.sh` alongside the existing `lib/*.sh` sources at lines
      280-296, following the surrounding sourcing convention. *(completed)*
- [x] Replace the inline `git log ... -- "$TASK_DIR" | grep -c .` at lines 1110-1111 with the
      library call, leaving the enclosing `if` condition and the
      `rd_stall_corroborated`/`rd_stall_commit_count` variable names and semantics untouched.
      *(completed)*
- [x] Update that block's own comment: keep its existing ordering claim, correct its three stale
      line citations (WORK (i) is 2343, not ~1843; the canonical sites are 2699 and 2742, not
      ~2199 and ~2242), and record that the count is now message-attributed rather than
      path-scoped, so the block no longer depends on `specs/` being tracked. *(completed: actual
      post-edit line numbers are 2371 for WORK (i) and 2727/2770 for the canonical sites, since
      this phase's own edits shifted lines further than the plan's pre-edit measurement
      anticipated; the comment cites the real post-edit numbers, not the plan's figures)*
- [x] Update the J1 / fixture-1000 fixture commit subjects in
      `tests/test-orchestrate-cycle-postflight.sh` from their current non-conventional strings
      (`"fixture: plan phase 1 landed, wrap-up abandoned"` at test line 1256, `"in-window progress
      commit"` at line 2313) to the real convention a dispatched agent actually uses
      (`task 916 phase 1: ...`, `task 1000 phase 1: ...`). J2/J3 are negative fixtures and need no
      commit at all; confirm rather than assume before editing them. *(completed: J2/J3 confirmed
      commit-free by reading both fixtures; also required adding commit-attribution-lib.sh to
      setup_sandbox()'s lib-copy allowlist and task-ref-ok markers around the two literal fixture
      subjects, neither named explicitly in this task item)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/test-orchestrate-cycle-postflight.sh` is the sole
covering check for this site -- `rd_stall_*` is consumed only within this one script, reaching
`recovery_declined_detail` and the issues.jsonl tags that the J1/J2/J3 fixtures already assert.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - source the library;
  replace the record-time inline probe; correct and extend the block comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - J1 and
  fixture-1000 commit subjects corrected to the real convention

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0
  with zero failures and no fewer than the 398 passing assertions measured at `1d0b67800`.
- J1 still asserts `tags.stall_corroborated == true` and a positive `tags.stall_commit_count`; J2
  and J3 still assert `false`.
- `shellcheck -S warning` clean on both edited files.

---

### Phase 3: EARLY capture and the canonical probe rewire [COMPLETED]

**Goal**: The canonical `stall_suspected` term counts only attributed commits measured before
WORK (i)'s own commit exists, with the conjunction unchanged and the new behavior pinned by
fixtures that reproduce both provenances.

**Tasks**:

- [x] Re-read lines 2240-2260 (WORK (i)'s gate), 2495-2520 (`strand_probe_verdict`'s EARLY-capture
      precedent) and 2655-2712 (the canonical block) immediately before editing. *(completed:
      actual line numbers at the start of this phase had already shifted to ~2267-2286, ~2528-2548,
      ~2745-2772 after Phase 2's edits; re-grepped fresh rather than trusting the plan's figures)*
- [x] Verify, at the chosen capture site, that every input is in scope: `phase`, `have_outcome`
      (last assigned line 952), `dispatch_start_ts` (486-491), `task_number`, `TASK_DIR`,
      `SKILL_REPO_ROOT`. Do not assume -- read. *(completed: have_outcome last assigned at line
      956 post-Phase-2, all other inputs confirmed in scope)*
- [x] Add an EARLY capture block sited strictly BEFORE WORK (i) (line 2249), modelled on
      `strand_probe_verdict`'s own EARLY-capture block at 2501 including its explanatory header:
      compute the attributed commit count into a dedicated variable, under the same guard the
      canonical block uses, and state in the comment WHY the site is early (WORK (i)'s own commit
      has not been made yet) and that moving it below WORK (i) reintroduces the defect. *(completed:
      `early_stall_commit_count`, now at line 2307, strictly before WORK (i)'s git-commit-scoped.sh
      call at line 2408 -- verified by grep, not assumed)*
- [x] Rewrite the canonical block at 2699-2708 to consume the early-captured value instead of
      running its own `git log`. The `if` conjunction stays byte-identical; only the commit term's
      source changes. The stderr notice text is unchanged (its remedy wording is #543's
      territory). *(completed; canonical block now at line 2764)*
- [x] Extend the canonical block's comment: keep the BOUNDARY and DELIBERATE NON-WIDENING
      paragraphs verbatim, and add an ordering-dependency paragraph naming WORK (i) explicitly, in
      the same shape `rd_stall_*`'s comment already uses, so a future reorder is caught by reading
      rather than by incident. Note alongside it that the count is message-attributed, and name
      the accepted same-phase-re-prompt residual. *(completed)*
- [x] Update VERIFY (4) (test line 1435-1443) so its `sed`-extracted window and verbatim
      expression match the rewritten block, while still asserting the conjunction is unwidened and
      present exactly once. Do not delete or weaken the pin. *(completed: verified directly that
      the existing +6p window and verbatim expression still match the rewritten block without
      modification -- the if-conjunction line itself is byte-identical and the window's line count
      did not shift past the grep target; no edit was actually required)*
- [x] Update the S1 and S4 fixture commit subjects (test lines ~3881, ~3950) to the real
      convention; S3 is the no-commit negative and needs no commit. *(completed: S3 confirmed
      commit-free by reading it)*
- [x] Add fixture **P2** (Provenance 2, the measured dominant leak): a no-outcome `plan` or
      `implement` dispatch run WITHOUT `--dry-run`, with nothing under `TASK_DIR` committed by any
      agent, so the only commit in the window is WORK (i)'s own. Assert `stall_suspected=false`.
      Model the live-mode `run_sut` invocation on the existing live fixtures at test lines
      240/299/347/392. *(completed: added a direct precondition check confirming WORK (i) actually
      landed a commit in-window, so the stall_suspected=false assertion cannot pass vacuously)*
- [x] Add fixture **P1** (Provenance 1, the measured incident): a no-outcome `plan` dispatch whose
      only in-window commit carries an earlier phase's closing subject
      (`task {N}: complete research`). Assert `stall_suspected=false`, and assert the genuine case
      still fires by keeping an adjacent positive case with a `task {N} phase {P}: ...` subject.
      *(completed: P1b contrast case added as a separate candidate in the same fixture group)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: this phase changes the meaning of a field `orchestrate-cycle-postflight.sh`
emits and `skill-orchestrate/SKILL.md`'s Move 3 consumes, a producer/consumer surface across two
files that the postflight suite alone does not exercise; the interface check is that the emitted
JSON keeps the field's name, boolean type, and advisory position in both emission arms (lines 2821
and 2845).

**Scope Hypothesis**: this phase assumes no plan-path agent produces a commit of its own (the
plan file is committed by postflight's WORK (i)), which is why Provenance 1's and 2's exclusion
cannot remove a legitimate plan-phase firing. Confirm at implementation time by grepping the
plan-path agent contracts and `git-commit-scoped.sh`'s call sites for an agent-side commit on the
plan path. If one exists, the deny-list is still correct -- it excludes only provably-foreign
subjects -- but record the finding, because it changes what the P1/P2 fixtures prove.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - new EARLY capture block
  before WORK (i); canonical block consumes it; comment extended with the ordering dependency and
  the documented residual
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - VERIFY (4)
  pin updated; S1/S4 subjects corrected; fixtures P1 and P2 added

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0
  with zero failures, and its passing count is at least 398 (the `1d0b67800` baseline) plus the
  new assertions.
- Fixture P2 asserts `stall_suspected=false` in live (non-`--dry-run`) mode -- the direct
  regression pin for the postflight-own-commit leak.
- Fixture P1 asserts `stall_suspected=false` for an earlier-phase closing subject, and its
  adjacent positive case still asserts `true` for a genuine agent sub-step subject (the hard
  constraint that a real abandoned wrap-up keeps firing).
- S1 still asserts `true`, S3 still `false`, S4 still `false`; VERIFY (4) still passes.
- `grep -n 'EARLY capture'` confirms the new block's line number is lower than WORK (i)'s
  `git-commit-scoped.sh` call site.
- `shellcheck -S warning` clean on both edited files.

---

### Phase 4: Blind-spot fixture and the marker convention's documentation [COMPLETED]

**Goal**: The gitignored-`specs/` blind spot has a fixture, and the commit-message marker the
attribution now keys on is documented once, where a future consumer will look for it.

**Tasks**:

- [x] Re-read the existing gitignored-`specs/` fixture at test line ~4643 and reuse its `.gitignore`
      setup technique rather than inventing a second one. *(completed: the plan's cited line had
      drifted; the actual reusable unit is the `make_specs_ignored()` helper inside the
      case-987/987b fixture block, called directly rather than re-copying its body)*
- [x] Add fixture **P3**: a no-outcome `implement` dispatch in a sandbox whose `specs/` tree is
      gitignored, with an in-window commit carrying a conventional `task {N} phase {P}: ...`
      subject that touches a TRACKED path outside `specs/`. Assert `stall_suspected=true` --
      the blind spot the old path-scoped probe structurally could not detect. *(completed: sited
      after make_specs_ignored()'s own definition, not adjacent to P1/P2, since bash has no
      function hoisting; added a direct precondition check confirming specs/ is actually
      gitignored in the fixture)*
- [x] Document the marker convention in `context/standards/git-staging-scope.md` alongside its
      existing message-convention material: the exact subject shapes attribution keys on, the
      deny-list's two members, the fail-open direction (an unrecognized subject counts), and the
      pointer to `lib/commit-attribution-lib.sh` as the single implementation a future consumer
      sources rather than reimplements. Use durable anchors only -- no task numbers, no
      record-versioning language, per `rules/no-task-references-in-deliverables.md` and
      `rules/no-record-versioning-in-deliverables.md`. *(completed: new "Commit-Message Marker
      Convention and Attribution" subsection added right after "Phase Commit (mid-dispatch)",
      which already quoted the phase-commit subject shape; check-task-references.sh reports 0
      occurrences)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/test-orchestrate-cycle-postflight.sh` covers the new
fixture, and the documentation edit is a standards-file prose addition with no generated surface
and no script reading it.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - fixture P3
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - the marker convention,
  the deny-list, the fail-open direction, and the library pointer

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0
  with zero failures; fixture P3 asserts `stall_suspected=true` under a gitignored `specs/`.
- `bash .claude/scripts/check-task-references.sh` (or the equivalent repo-wide lint) reports no new
  occurrence for the edited standards file.
- `grep -n 'commit-attribution-lib' context/standards/git-staging-scope.md` returns the pointer.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The source-store change reaches the deployed tree, and the orchestration's gate
obligation is discharged at its own close rather than duplicated here.

**Tasks**:

- [x] Re-read `rules/source-store-deploy-boundary.md`'s Correct Edit Target section and confirm no
      file under `.claude/**` was hand-authored at any point in this plan. *(completed: confirmed
      by `git log --oneline -- .claude/` showing no commit from this task touching that path)*
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's `timeout`
      parameter raised to 600000, per the bounded-wait idiom in
      `context/patterns/external-process-wait.md` Rule 1. The deployed `core` tree is already
      STALE at the starting commit, so this deploy carries that pre-existing divergence as well as
      this task's own change. *(completed)*
- [x] If the deploy reports `RESULT=landed_verify_red`, fix the flagged source-store issues and
      redeploy. A landed-but-red deploy is not an acceptable terminus. *(completed: the first
      deploy landed_verify_clean; a chmod +x fix (see below) and its follow-up redeploy
      transiently reported landed_verify_red once, remediated by redeploying once more, which
      landed_verify_clean and stayed stable -- recorded via issue-record.sh as likely transient
      drift on this shared, concurrently-edited tree, not a defect in this task's own files)*
- [x] Confirm the two new files exist under `.claude/scripts/lib/` and `.claude/scripts/tests/`
      after the deploy -- the direct check that the manifest registrations in Phase 1 were correct.
      *(completed: both present; also discovered and fixed a missing +x bit on
      test-commit-attribution-lib.sh -- not an explicit plan task -- via `run-all.sh --only`
      reporting it SKIP/"not executable"; fixed and confirmed PASS on re-run)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- (no source-store file is edited in this phase unless the deploy reports `landed_verify_red`)

**Verification**:

- `deploy-headless.sh` reports a landed, verify-green result; `landed_verify_red` is remediated and
  redeployed, never accepted.
- `test -f .claude/scripts/lib/commit-attribution-lib.sh` and
  `test -f .claude/scripts/tests/test-commit-attribution-lib.sh` both succeed.
- Scoped touched-path check over this task's own edited paths: `shellcheck -S warning` clean on
  every edited `.sh`, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-cycle-postflight.sh,test-commit-attribution-lib.sh` exits 0.
- The complete gate battery is DEFERRED to the orchestration close (Move 4), not invoked
  independently here. `deploy-headless.sh`'s own internal verification battery is the prescribed
  deploy step's built-in behavior and is not an additional sweep.

---

## Testing & Validation

- [ ] `test-commit-attribution-lib.sh` passes, including the fail-open-direction pin (an
      unrecognized subject still counts) and the gitignored-`specs/` message-keyed case.
- [ ] `test-orchestrate-cycle-postflight.sh` passes with at least its `1d0b67800` baseline of 398
      assertions plus the new ones, zero failures.
- [ ] Fixture P2 (live mode, postflight's own commit the only one in the window) asserts
      `stall_suspected=false`.
- [ ] Fixture P1 (earlier phase's closing subject) asserts `stall_suspected=false`, and its
      adjacent genuine-agent-subject case still asserts `true`.
- [ ] Fixture P3 (gitignored `specs/`, conventional subject) asserts `stall_suspected=true`.
- [ ] S1 `true`, S3 `false`, S4 `false`, J1 corroborated `true`, J2/J3 `false`, fixture 1000 still
      `verdict=failed` + `stall_suspected=true` + `infra_exempt_cycle=false` -- all unchanged.
- [ ] VERIFY (4) still asserts both canonical trigger expressions are present verbatim exactly
      once; `stranded_suspected`'s half is untouched.
- [ ] `lint-unit-integration-boundary.sh` at no more than its 3-violation baseline, naming none of
      this task's files.
- [ ] `shellcheck -S warning` clean on every edited shell file.
- [ ] No file under `.claude/**` hand-authored; the deploy is the only writer there.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/commit-attribution-lib.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-commit-attribution-lib.sh` (new)
- Edits to `scripts/orchestrate-cycle-postflight.sh`,
  `scripts/tests/test-orchestrate-cycle-postflight.sh`, `manifest.json`,
  `scripts/tests/suite-classification.data`, `scripts/tests/suite-selection-map.data`,
  `scripts/tests/suite-cost-hints.txt`, `context/standards/git-staging-scope.md`
- A regenerated `.claude/` deploy tree
- `specs/570_stall_signal_counts_unattributed_commits/summaries/01_stall-commit-attribution-summary.md`

## Rollback/Contingency

Every phase is a single scoped commit on the integration branch, so reverting is per-phase:
`git revert` the phase's own commit, then redeploy. Phases 2-4 each leave the postflight suite
green, so a revert never lands a red suite. If a defensive checkpoint is wanted before Phase 3's
EARLY-capture move, use `bash .claude/scripts/git-snapshot.sh 570 --no-revert` -- never the
default reverting form, which would discard concurrent siblings' uncommitted work in this shared
tree. If the attribution predicate proves to under-count a genuine abandoned wrap-up in live
operation, the contingency is to shrink the deny-list (its members are independent), not to revert
to path scoping, which carries the gitignored-`specs/` blind spot.
