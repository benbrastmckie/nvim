# Research Report: Task #570

**Task**: 570 - stall_suspected counts unattributed commits
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: medium (single-script, two-site fix; test-fixture gap closes it)
**Dependencies**: #519 (infra_exempt_transport_error_dispatch_deaths), #543 (stall/strand
re-prompt remedy text), both declared as ordering dependencies, not blockers of this research
**Sources/Inputs**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (canonical
  `stall_suspected` block and the `rd_stall_*` record-time block)
- `agent-system/extensions/core/scripts/dispatch-metrics.sh` (`metrics_commits_and_churn`)
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` /
  `orchestrate-cycle-plan.sh` (`dispatch_start_ts` minting)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` (S1/S3/J1/
  VERIFY(4) fixtures)
- `.claude/rules/git-workflow.md`, `context/standards/git-staging-scope.md` (commit message
  conventions)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md
**Landing Target**: a plan dispatch against the same source-store file
(`agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`), redeployed via
`deploy-headless.sh`; ordered after #519 and #543 per this task's own declared dependencies.

## Executive Summary

- The canonical `stall_suspected` probe (`orchestrate-cycle-postflight.sh`, the
  `stall_suspected=false` block) counts **any** commit touching the task directory since
  `dispatch_start_ts`, with no check on who produced it. Two provenances can satisfy that count
  without the dispatched agent having done anything: an earlier dispatch's own commit landing
  inside the window, and — the more severe of the two — **postflight's own per-task commit for
  THIS SAME cycle (WORK (i))**, which always stages `${TASK_DIR}/` and runs chronologically
  *after* the canonical probe's git-log site.
- Because WORK (i) runs unconditionally for every live, non-dry-run postflight cycle on
  `plan`/`implement` phases (gated only on `is_live` and `research_gate_failed != true`, not on
  `have_outcome`), and virtually always has *something* new to stage under `TASK_DIR` (an
  `issues.jsonl` append, a `metrics.jsonl` line, a status-transition side effect), the canonical
  probe's commit-gated conjunction is close to **structurally defeated in live operation**: a
  live postflight cycle on a no-outcome `plan`/`implement` dispatch will, after WORK (i) commits,
  almost always find `stall_commit_count ≥ 1` from its own just-made commit alone.
- This is invisible to the existing test suite: every `stall_suspected` fixture (S1, S1b, S2,
  S3, S4, J1) invokes `run_sut` with `--dry-run`, which sets `is_live=false` and skips WORK (i)
  entirely. The suite exercises the git-log probe in isolation but never in the presence of the
  postflight commit it runs after in live operation.
- A working, narrower-scope precedent for excluding postflight's own commit already exists in
  this same script: the `rd_stall_*` record-time block (used only on a specific
  handoff-absent/`decline_reason` branch) and WORK (m)'s `dispatch-metrics.sh` call both compute
  their commit signal **before** WORK (i) runs, by construction — not by filtering commit
  content, but by ordering. `dispatch-metrics.sh`'s own `metrics_commits_and_churn` additionally
  filters by `--grep="$session_id"`, which narrows to commits carrying this dispatch's session
  trailer, but does **not** by itself distinguish dispatch_seq-level provenance within one
  session (see Risks).
- Recommended direction: (1) move the canonical `stall_suspected`/`stranded_suspected` git-log
  site to run before WORK (i), mirroring the `rd_stall_*` ordering, which mechanically closes the
  postflight-own-commit leak without weakening the commit-gated conjunction; and (2) separately
  decide an attribution key for cross-dispatch_seq commits (message-marker keying, as the
  RE-MEASURED addendum requests, or a baseline-sha delta) since no existing commit carries a
  dispatch_seq-level marker today — only a session_id and a task-number-prefixed subject.

## Context & Scope

Scope is research only: characterize the defect's two provenances precisely against the live
code, confirm (or refute) their mechanism, inventory what attribution primitives already exist
in the codebase that a later plan could reuse, and surface what a plan/implementation phase would
need to decide. No code is changed by this dispatch.

The two hard constraints from the dispatch (preserve the commit-gated conjunction as the field's
only discrimination; never stop firing for a genuine abandoned wrap-up) and the out-of-scope
boundary (`stranded_suspected` is a lexically separate field, not merged) are treated as fixed
inputs to every candidate evaluated below, not re-opened.

## Findings

### The canonical site and its trigger (orchestrate-cycle-postflight.sh:2699-2708)

```bash
stall_suspected=false
if { [ "$phase" = "implement" ] || [ "$phase" = "plan" ]; } && [ "$have_outcome" != "true" ] \
   && [ "$dispatch_start_ts" != "9999999999" ]; then
  stall_commit_count=$(git -C "${SKILL_REPO_ROOT:-.}" log --oneline \
    --since="@${dispatch_start_ts}" -- "$TASK_DIR" 2>/dev/null | grep -c . ) || stall_commit_count=0
  if [ "${stall_commit_count:-0}" -gt 0 ]; then
    stall_suspected=true
    ...
```

This is a bare existence/count probe: path-scoped to `$TASK_DIR`, time-scoped to
`--since=dispatch_start_ts` with **no upper bound**, and content-agnostic — it does not inspect
the commit subject, author, or session trailer at all. Any commit satisfying the path+time
filter counts, regardless of who made it or why.

### Provenance 1 — an earlier dispatch's own commit lands inside the window

`dispatch_start_ts` is minted once per dispatch_seq, at `date -u +%s` inside
`orchestrate-cycle-plan.sh` (`task_dispatch_start_ts=$(date -u +%s)`, lines ~3021/3026), at the
moment this dispatch_seq is admitted, and is threaded unchanged through
`orchestrate-build-dispatch.sh --dispatch-start-ts` into the dispatch file's Identity section
(confirmed in this very dispatch: `dispatch_start_ts: 1796045422` beside `dispatch_seq: 1`). It
is a per-dispatch_seq timestamp, not a per-cycle one — but it carries **no upper bound** and no
dispatch_seq-identity check at the consuming site. Since the probe is `--since=X` with no
`--until`, any commit under `$TASK_DIR` timestamped at or after `dispatch_start_ts` — including
one authored by a *different* dispatch_seq's own closing commit, if the clocks place it inside
this window — satisfies the conjunction. The dispatch names the measured instance: a `plan`
dispatch died via transport error (ESERVFAIL) having authored nothing, yet
`stall_suspected=true` fired on the strength of a commit "carried over from the previous phase."
No commit message or session trailer distinguishes "this dispatch_seq's own work" from "an
earlier phase's closing commit that happens to postdate this dispatch_seq's `dispatch_start_ts`"
— the probe has no vocabulary for that distinction today.

### Provenance 2 — postflight's own commit for this same cycle (the dominant leak)

WORK (i) (`orchestrate-cycle-postflight.sh:2249` onward) runs:

```bash
if is_live && [ "$research_gate_failed" != "true" ]; then
  stage_paths=("${TASK_DIR}/" "$(dirname "$STATE_FILE")/TODO.md" "$STATE_FILE")
  ...
  bash "${SCRIPT_DIR}/git-commit-scoped.sh" --message "$commit_full_message" \
    --session "$session_id" --honest-index-rows "$task_number" --task "$task_number" \
    -- "${stage_paths[@]}" || commit_rc=$?
```

This gate is **not** conditioned on `have_outcome` — it fires for every `dispatch_status`
(`researched|planned|implemented|partial|failed|blocked|needs_research`, even the off-schema
fallback), as the `case "$dispatch_status" in ...` message-selection block right above it shows
(e.g. `failed|blocked) commit_message="task ${task_number}: orchestration dispatch
${dispatch_status}"`). `stage_paths` unconditionally includes `"${TASK_DIR}/"` — the exact same
path the stall probe later greps. The canonical `stall_suspected` block is lexically **after**
WORK (i) in the script (line 2699 vs. 2249), so by the time it runs, this cycle's own commit (if
`git-commit-scoped.sh` found anything new to stage under `TASK_DIR`, which is the common case —
an `issues.jsonl` append, a status-transition side effect, or WORK (m)'s own `metrics.jsonl`
line appended immediately before WORK (i), explicitly so it is "staged and committed with the
work it describes") has already landed with a timestamp `>= dispatch_start_ts` (dispatch_start_ts
is necessarily in the past relative to the current cycle). That makes `stall_commit_count ≥ 1`
from postflight's own write alone, independent of whether the dispatched agent did anything.

This is the more severe of the two provenances because it is not a timing coincidence confined to
one measured incident — it is a structural property of the current ordering: **every** live,
non-dry-run postflight cycle that reaches WORK (i) for a `plan`/`implement` dispatch and has
anything at all to stage under `TASK_DIR` will, from that point forward in the same script
execution, see its own commit satisfy the stall probe's conjunction. The commit-gated half of the
conjunction therefore does very little real discrimination in live operation; the field's
practical trigger condition collapses close to `(phase is plan or implement) AND (no outcome
recovered)` alone — exactly the "no outcome" signal the field's own design rationale says cannot
by itself distinguish an abandoned wrap-up from a dispatch that never did anything (the comment
block directly above `stall_suspected`'s own code: "'no outcome' alone cannot distinguish an
abandoned wrap-up from a dispatch that never did anything").

### Why the existing header comment does not already prevent this

The `stall_suspected` block's own "DELIBERATE NON-WIDENING" comment (lines 2694-2698) addresses a
different axis entirely: it refuses to OR in a stale-`dispatch_seq` signal as an *additional*
disjunct to the trigger. That ruling is about not *widening* the trigger with a second,
independent signal. The defect here is the opposite failure mode on the *existing* commit term:
the commit term is not wide enough in its *target* (it doesn't check which dispatch produced the
commit), so it is accidentally satisfied by a non-agent commit. Narrowing what counts as a
qualifying commit is orthogonal to, and does not reopen, the stale-`dispatch_seq`-widening
ruling — the dispatch's own "Why the existing comment does not already cover this" section
states this correctly and this research confirms the code supports that reading: the
stale-`dispatch_seq` ruling and this defect sit on different sides of the same conjunction (the
`have_outcome` term vs. the commit term) and do not interact.

### An existing, narrower-scope precedent for excluding postflight's own commit

Two sites in this same script already avoid Provenance 2, by **ordering**, not content
filtering:

1. **`rd_stall_*` (record-time block, lines ~1093-1148).** Its own comment states the mechanism
   explicitly: "WORK (i)'s own per-task commit (~line 1843 [now ~2343]) lands strictly between
   this point and that later computation, so a commit this block sees here is necessarily the
   DISPATCHED AGENT's own work, never postflight's." This block is reachable only on a specific
   branch — `handoff_file` absent AND `handoff_expected=true` AND `decline_reason` is one of
   `STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH` — so it is not a general
   substitute for the canonical field; it corroborates a narrower recovery-declined detail string
   feeding `recovery_declined_detail`, not the `stall_suspected` JSON field consumed by
   `skill-orchestrate`'s Move 3.
2. **WORK (m) → `dispatch-metrics.sh`'s `metrics_commits_and_churn`** (`--since="@<since_epoch>"
   --grep="<session_id>"` over the whole repo, not path-scoped to `TASK_DIR`). This call is
   explicitly sited "BEFORE WORK (i)'s per-task commit... so that `commits` inside that record
   deliberately EXCLUDES this very postflight bookkeeping commit (Decision D3), capturing only
   the commits the dispatched agent itself produced between dispatch_start_ts and this postflight
   run." Same ordering-based exclusion as `rd_stall_*`, documented as a deliberate design
   decision (D3) in this codebase's own history.

Both existing exclusions work by **running before WORK (i) in program order**, not by inspecting
commit content to recognize "this was postflight's own commit." That is a load-bearing
distinction for any fix: a commit-message-only filter applied *after* WORK (i) runs would still
match postflight's own commit for this cycle unless the filter can positively distinguish it,
which the current commit-message vocabulary (`task {N}: {action}`, no dispatch_seq) cannot do
reliably — see Risks.

### Commit-message vocabulary available for a cross-dispatch_seq (Provenance 1) key

Per `.claude/rules/git-workflow.md` and the live code:
- Postflight's own WORK (i) messages: `task {N}: complete research` / `create implementation
  plan` / `complete implementation` / `orchestration paused (cycle {C})` / `orchestration
  dispatch {status}` / `request research (needs_research)` / `orchestration dispatch
  off-schema`.
- The dispatched agent's own sub-step commits (implement phase only, per
  `git-staging-scope.md`'s Commit-Per-Green-Substep Mandate): `task {N} phase {P}.{O}:
  {objective}` and `task {N} phase {P}: {phase_name}`.
- Every commit from either source carries a `Session: {session_id}` trailer
  (`git-commit-scoped.sh`'s own appended line), and `dispatch-metrics.sh` already greps on it.

None of these carry a `dispatch_seq` value. `--grep="$session_id"` (the existing
`dispatch-metrics.sh` technique) narrows to commits made under the current orchestrate session,
but this dispatch file's own session_id (`sess_1796045385_4bb99d_570`) is suffixed with the task
number, not a dispatch_seq — and whether the same session_id value is reused across multiple
dispatch_seq values for the same task within one `/orchestrate` run (research → plan →
implement, or a same-phase retry) determines whether session_id-grep alone would also absorb
Provenance 1's "earlier phase's own commit." The two existing ordering-based exclusions
(`rd_stall_*`, WORK (m)) never needed to resolve this because they only ever run once per
postflight invocation, before that invocation's own commit exists — they have no occasion to see
a *different* dispatch_seq's commit at all within their own window framing. A content-based
dispatch_seq key does not exist anywhere in this codebase's commit messages or trailers today;
building one is a new primitive, not a reuse of an existing one.

### The RE-MEASURED addendum's path-scoping finding

The dispatch's own "RE-MEASURED AND RULED" block records, from reading the code (not a fixture):
in a repository whose `specs/` is gitignored, `git log ... -- "$TASK_DIR"` structurally never
matches any commit (nothing under a gitignored path is ever committed), so `stall_suspected`
cannot fire there at all — a false-negative blind spot, the mirror image of the false-positive
defect this report otherwise documents. Its request — key the chosen attribution on the commit
message's task/phase marker rather than on `$TASK_DIR` paths — would close that blind spot as a
side effect, and lets task 655 (`branch_aware_orchestration_and_squash_landing`)'s own per-task
commit attribution reuse the same mechanism. This pulls the design in the same direction as
Provenance 1's fix: a message/trailer-level attribution key is not just a Provenance-1
convenience, it is also the only path-scoping-independent way to make the probe work at all in a
gitignored-`specs/` repository. A path-scoped mechanism (Candidate B below) does not inherit this
benefit.

### Test coverage confirms the leak is invisible today

Every `stall_suspected` fixture (S1 ~line 3881, S1b, S2, S3 ~line 3923, S4 ~line 3950, J1
~line 1281) calls `run_sut ... --dry-run`. `--dry-run` sets `is_live=false`, and WORK (i)'s gate
is `if is_live && ...` — so WORK (i) never executes in any existing `stall_suspected` fixture.
The suite exercises the git-log probe exactly as written, in complete isolation from the commit
it will actually run after in live operation. This is not a hypothetical edge case the tests
happen to miss by bad luck: dry-run is the *only* mode the existing fixtures use for this field,
so the ordering hazard has structurally zero existing coverage. The test harness does support
non-dry-run (`is_live=true`) fixtures elsewhere in the same file (e.g. the fixtures beginning at
lines 240, 299, 347, 392... exercise WORK (i)'s commit behavior directly), so a live fixture that
exercises the interaction between WORK (i) and the stall probe is mechanically feasible for a
later implementation phase to add — it requires a new fixture, not new test infrastructure.

## Decisions

- No code changes are made by this research dispatch; findings are advisory input to the plan
  phase, per this dispatch's own phase/task_type routing.
- Confirmed, by reading the live code (not a fixture), that Provenance 2 (postflight's own
  commit) is reachable on every live cycle where WORK (i) has anything to stage under
  `$TASK_DIR`, and that the existing test suite's exclusive use of `--dry-run` for this field
  means this is untested, not merely rare.
- Confirmed the `rd_stall_*`/WORK (m) precedents exclude postflight's own commit purely by
  running earlier in program order, not by any commit-content filter — so "reuse the
  `rd_stall_*` snapshot at the canonical site" is not a valid shortcut as-is: `rd_stall_*` is only
  computed on a narrower, specific `decline_reason` branch and is not populated on every path that
  reaches the canonical `stall_suspected` check.

## Recommendations

1. **Close Provenance 2 by reordering, not by filtering.** Move the canonical
   `stall_suspected` (and, by the same reasoning, `stranded_suspected`, since both currently sit
   after WORK (i)) git-log/probe computation to run before WORK (i) executes — mirroring where
   `rd_stall_*` and WORK (m)'s metrics call already sit, and for the same structural reason: a
   commit this block sees at that point in program order is necessarily *not* this cycle's own
   bookkeeping commit, because that commit has not been made yet. This directly satisfies the
   dispatch's hard constraint ("preserve the commit-gated conjunction as the field's only
   discrimination") since the conjunction's logic is unchanged — only its temporal vantage point
   moves earlier, closing the leak without weakening or widening the trigger expression itself.
   This is the lowest-risk fix for Provenance 2 and should be done regardless of what is decided
   for Provenance 1.
2. **Decide Provenance 1's attribution key deliberately, as its own sub-decision.** The dispatch
   names three candidates (message/phase marker, a window bounded by this dispatch's own start on
   both ends, or a commit-set-delta-since-admission comparison) as non-mandated options. Given
   the findings above:
   - A **message/phase-marker key** (the RE-MEASURED addendum's own request) is the most reusable
     option — it also fixes the gitignored-`specs/` blind spot and is explicitly wanted by task
     655's own per-task commit attribution — but it requires deciding what marker distinguishes
     "this exact dispatch_seq's own work" from "an earlier phase's own closing commit for the
     same task," since neither existing message convention (`task {N}: {action}` /
     `task {N} phase {P}.{O}: ...`) carries a dispatch_seq today. Emitting a dispatch_seq into the
     commit message or trailer (a small, additive change to `git-commit-scoped.sh`'s call sites,
     or a new `--dispatch-seq` passthrough analogous to its existing `--session`) would need to
     land before this key can be read back reliably; until then, a session_id-grep (the
     `dispatch-metrics.sh` precedent) is only as narrow as "same orchestrate session," which does
     not by itself rule out an earlier phase's commit within the same session.
   - A **baseline-commit-set-at-admission delta** (capture the `TASK_DIR`-scoped commit log, or a
     HEAD sha, at the moment `dispatch_start_ts` is minted in `orchestrate-cycle-plan.sh`, store
     it alongside `dispatch_start_ts` in the dispatch file/multi-state, and diff against it at
     postflight time) is attribution-exact for Provenance 1 without requiring any new commit-
     message vocabulary, but is a larger surface: it touches the dispatch-build pipeline
     (`orchestrate-cycle-plan.sh`/`orchestrate-build-dispatch.sh`) in addition to the postflight
     script, and duplicates state the `--since=dispatch_start_ts` timestamp was presumably meant
     to make unnecessary.
   - Either candidate is compatible with Recommendation 1's reordering and with the hard
     constraints; they are not mutually exclusive with each other (a message-marker key is also
     useful once Provenance 2 is closed by reordering).
3. **Add a live (non-`--dry-run`) fixture exercising WORK (i) immediately before the stall
   probe**, reproducing Provenance 2 directly (a no-outcome `plan`/`implement` dispatch, live
   mode, with nothing but WORK (i)'s own write under `TASK_DIR`) before accepting any fix as
   verified — the existing S1/S3 fixtures do not and cannot catch a regression here while they
   stay `--dry-run`-only, per the test-coverage finding above.
4. Whatever mechanism is chosen, update the `stall_suspected` block's own header comment (which
   currently only documents the "BOUNDARY: a stall occurring before this task's first commit..."
   case and the "DELIBERATE NON-WIDENING" ruling) to name the ordering dependency on WORK (i)
   explicitly, the way `rd_stall_*`'s own comment already does — so a future edit that
   accidentally reorders the two blocks back into the current (leaky) sequence is caught by
   comment-reading, not re-discovered by incident.

## Risks & Mitigations

- **Risk**: reordering the canonical probe earlier in the script could change which variables are
  in scope at that point (`phase`, `have_outcome`, `dispatch_start_ts`, `task_number`,
  `TASK_DIR`, `SKILL_REPO_ROOT`, `notice_prefix` for `stall_suspected`; additionally
  `strand_probe_verdict` for `stranded_suspected`, which is captured early — "EARLIER-captured
  `strand_probe_verdict`... captured before WORK (j) releases this task's lock" — per its own
  header comment, so moving `stranded_suspected`'s *computation* earlier does not require moving
  its underlying probe). All of `stall_suspected`'s own inputs are established well before WORK
  (i) in the current script (during outcome recovery, long before line 2249), so this is a
  low-probability risk, but the implementing plan should re-verify variable availability at the
  chosen new site rather than assume it.
- **Risk**: a message/trailer-level dispatch_seq key (Provenance 1 candidate) requires a
  `git-commit-scoped.sh`/call-site change that is used by every commit path in this pipeline —
  any mistake there has a wide blast radius. Mitigate by making the new field strictly additive
  (new optional trailer line or message suffix) and keeping the existing `Session:` trailer
  format unchanged, so no existing `--grep` or message-parsing call site elsewhere in the
  codebase breaks.
- **Risk**: because the only existing fixtures for this field are `--dry-run`, any fix implemented
  without first adding a live fixture risks landing unverified against the exact failure mode
  this task describes (the implementer could "fix" the git-log filter and have every existing
  test still pass, having never exercised WORK (i) at all). Recommendation 3 exists specifically
  to close this verification gap, not as an optional nicety.
- **Risk of scope creep**: `stranded_suspected` is explicitly out of scope per the dispatch's hard
  constraints. Recommendation 1 proposes moving its *site* earlier purely because it currently
  sits immediately after `stall_suspected` and has its own, separate ordering dependency on WORK
  (j)'s lock release (not WORK (i)) — but its *trigger expression* must not be touched. A plan
  implementing Recommendation 1 should move the site, verify the lock-release ordering constraint
  independently, and leave the heartbeat-based trigger logic itself untouched, to avoid
  accidentally reopening the "lexically separate field, never merged" boundary this task's hard
  constraints preserve.

## Context Extension Recommendations

- **Topic**: commit-message/trailer attribution vocabulary for dispatch_seq.
- **Gap**: `context/standards/git-staging-scope.md` and `.claude/rules/git-workflow.md` document
  the `task {N}: {action}` / `task {N} phase {P}.{O}: ...` message conventions and the
  `Session: {session_id}` trailer, but neither documents (because none exists) any
  dispatch_seq-level marker, even though `dispatch-metrics.sh` already greps commits by
  session_id for a related purpose and task 655 is expected to need the same kind of
  attribution for its own per-task commit work.
- **Recommendation**: once a Provenance-1 mechanism is chosen (plan phase), document the new
  marker's exact format in `git-staging-scope.md` alongside the existing message-convention
  table, so `dispatch-metrics.sh`, this field's fix, and task 655's branch-aware attribution all
  cite one documented convention rather than three independently-invented ad hoc formats.

## Appendix

- Searches/reads performed: `grep -n "stall_suspected\|stranded_suspected\|stall_commit_count\|
  DELIBERATE NON-WIDENING\|rd_stall_"` over `orchestrate-cycle-postflight.sh`; targeted `Read` of
  lines 1080-1150, 1800-1890, 2190-2360, 2655-2745; `grep` for `WORK (i)`/`WORK (j)`/`WORK (e)`/
  `git-commit-scoped`/`git commit`/`per-task commit` to locate the commit site; `grep` for
  `dispatched-agent` across `scripts/` to rule out an existing agent-vs-postflight attribution
  flag on `git-commit-scoped.sh` (found none — `--dispatched-agent` belongs to
  `system-defect-record.sh`, unrelated to git); `grep` of `dispatch-metrics.sh` for
  `commits|git log|dispatch-start-ts|since=` to find the `metrics_commits_and_churn`
  precedent; `grep` of `orchestrate-build-dispatch.sh`/`orchestrate-cycle-plan.sh` for
  `dispatch_start_ts` to confirm per-dispatch_seq, `date -u +%s`-based minting; `grep` across
  `agent-system/extensions/core/` for `dispatch_start_sha|baseline_sha|pre_dispatch_sha|
  dispatch_head_sha|commit_attribution` to rule out an existing baseline-sha precedent (none
  found; the `commit_attribution_note` hits are an unrelated commit-failure-note variable); `grep`
  of the test file for `stall_suspected\|stall_commit_count` and direct reads of the S1/S3
  fixtures (confirming `--dry-run` throughout) and of other `run_sut` call sites without
  `--dry-run` (confirming live-mode fixture infrastructure already exists elsewhere in the same
  file).
- Durable evidence anchors (from the dispatch, not re-verified against BimodalLogic since that
  repository is not present here): BimodalLogic `specs/893_lcu_until_form_schema_ztime_validity/
  issues.jsonl` entries `iss_1794248764333_aYwsfu`, `iss_1794248927414_qePymU` — recorded in the
  dispatch as `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]`, i.e. not
  independently re-checked by this research dispatch.
