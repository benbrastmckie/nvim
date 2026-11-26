# Research Report: Task #696

**Task**: 696 - Narrow batch gate stage verify deploy invocation
**Started**: 2026-11-26
**Completed**: 2026-11-26
**Effort**: medium
**Dependencies**: None (serializing edges owed to #586 and #726 on shared files — see Decisions)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh`,
  `scripts/lib/deploy-baseline-lib.sh`, `scripts/verify-deploy.sh`,
  `scripts/lib/unmapped-fallback-lib.sh`, `skills/skill-orchestrate/SKILL.md`,
  `context/contracts/batch-gate-stage.md`
- `specs/state.json` (territory task statuses)
**Artifacts**:
- `specs/696_narrow_batch_gate_stage_verify_deploy_invocation/reports/01_narrow-batch-gate-verify-deploy.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's four compounding causes are all confirmed in the current code, but the fix is
  **not** the free choice the dispatch frames it as: two of the four proposed remedies collide
  with design decisions already recorded elsewhere, and acting on either without first resolving
  that collision would either silently violate a settled contract or require amending it.
- **Remedy (c)** (route Gate 8/31 through `--gate8-touched`) is already **explicitly rejected**
  for this exact call site in `context/contracts/batch-gate-stage.md`'s "Suite-Level Narrowing
  Convergence (Gate 8)" section: the stage is documented to deliberately stay unnarrowed as "the
  batch's one unconditional, full-coverage signal," with narrowing rejected "absent a periodic
  full-sweep cadence yet built to compensate." Choosing (c) here means either overturning that
  contract paragraph explicitly (a real decision, not a silent one) or abandoning (c).
- **Remedy (b)** (`--skip-unchanged`) cannot simply be passed as an extra argument: it is
  **unconditionally stripped**, with a loud stderr warning, by `deploy_findings_snapshot()` in
  `scripts/lib/deploy-baseline-lib.sh` — a documented, deliberate policy applied identically to
  all six of that function's call sites (including this one), to prevent an asymmetric
  cache-skip hole across a pre/post findings diff. Adopting (b) for this stage requires either
  bypassing `deploy_findings_snapshot()` for this call site (losing its SENTINEL/FINDING-line
  normalization) or amending the library's own unconditional-rejection policy — not a bare flag
  addition.
- **Remedy (a)** (no-op the whole stage when no task's `invocation_modified_files` intersects the
  deploy tree) has **no conflicting prior decision** and is the cheapest of the four, but it has
  a real side effect the dispatch does not mention: this stage's clean, unnarrowed run is also
  the *only* mechanism that discharges `records/full-sweep-owed.jsonl` rows and
  `records/close-battery-red.jsonl` rows (Owed-Sweep Discharge / Open Close Obligations in the
  same contract). No-opping entirely on a non-intersecting batch means those discharge paths
  never run for that invocation either, so owed obligations from other tasks/sessions would
  persist longer than they do today.
- **Remedy (d)** (bound the wall clock) cannot be implemented as a change to an orchestrating
  session's own wait loop, because no such wait loop exists for this stage today: Move 4's launch
  is **fire-and-forget** (`nohup ... &`, pid captured for diagnostics only, "no wait of any kind
  following it" — `context/contracts/batch-gate-stage.md`'s "Detachment Mechanics" section). The
  540-second kill-0 idiom the dispatch cites exists in `skill-orchestrate/SKILL.md` for a
  *different* wait (the `orchestrate-cycle-plan.sh` dispatch, line 113), not for the batch-gate
  battery itself. A timeout for this stage must therefore be internal to
  `orchestrate-batch-gate.sh`'s own Capture/Confirm calls (e.g. wrapping the
  `deploy_findings_snapshot`/`_bg_closing_gate_snapshot` invocations in `timeout N`), not a
  change to any caller-side wait.
- Recommended path: pursue remedy (a) first (cheapest, no contract conflict, matches the
  dispatch's own claim that it alone would have reduced the measured run to nothing), explicitly
  decide and record the owed/close-obligation discharge trade-off it introduces, and treat (b),
  (c), (d) as separate decisions requiring their own explicit resolution of the conflicts found
  here — not a single combined patch.

## Context & Scope

This task researches, but does not implement, narrowing `orchestrate-batch-gate.sh`'s own
verify-deploy invocation at the batch-gate stage (Move 4 of `/orchestrate`'s loop). The dispatch
supplied a measured baseline (45 minutes of wall clock, two confirmed findings, both
pre-existing and unattributed, from a batch whose implement phase touched only three
`specs/decisions/**` files) and four compounding causes, each with a proposed remedy of rising
cost. The brief for this research phase was to verify the causes against the current source, and
surface anything a planner needs before choosing among the remedies — in particular, whether any
remedy collides with a decision already recorded elsewhere in the repository's own declaration
surfaces. This report covers code verification of all four causes, the discovery of two
remedy/contract collisions, and the territory boundary against tasks #586, #599, and #726.

## Findings

### Codebase Patterns

**Cause 1 (trigger reads the wrong field) — confirmed exactly as described.**
`orchestrate-batch-gate.sh` lines 136-142:

```bash
implement_count="$(echo "$mt_json" | jq -r '(.implement_agents // {}) | length' 2>/dev/null)" || implement_count=0
case "$implement_count" in ''|*[!0-9]*) implement_count=0 ;; esac
if [ "$implement_count" -eq 0 ]; then
  echo "[orchestrate-batch-gate] no-op: ..." >&2
  exit 0
fi
```

The predicate consults only `.implement_agents` (any implement dispatch at all), never
`.invocation_modified_files` (what that dispatch actually touched). The latter field already
exists on the same state file and is populated per-task (read later in the same script at the
Attribute step, line 248: `(.invocation_modified_files // {})[$t] // []`), so a modified_files-based
predicate needs no new data source — only a different read of data the script already has.

**Cause 2 (invocation declines every narrowing verify-deploy offers) — confirmed.**
The Capture/Confirm calls (lines 193-213) pass only `"$PROJECT_ROOT"` as the sole extra argument
to `deploy_findings_snapshot`/`_bg_closing_gate_snapshot`: no `--skip-slow`, `--skip-unchanged`,
or `--gate8-touched`. The script's own header (lines 185-192) documents this as deliberate: "full
depth (no `--skip-slow`), explicit TARGET, exactly once."

**Cause 3 (no cache reuse) — confirmed, but the mechanism is stronger than "simply not passed."**
`deploy_findings_snapshot()` (`scripts/lib/deploy-baseline-lib.sh` lines 161-198) actively
**filters out** `--skip-unchanged` from any caller's extra args, unconditionally, printing a
stderr warning when a caller supplies it:

```bash
for _dfs_arg in "$@"; do
  if [ "$_dfs_arg" = "--skip-unchanged" ]; then
    echo "WARNING: deploy_findings_snapshot: ignoring --skip-unchanged passed by caller -- ..." >&2
    continue
  fi
  _dfs_filtered_args+=("$_dfs_arg")
done
```

The function's own header comment (lines 147-160) states this is deliberate and applies to
**all six call sites** of this function repository-wide, "regardless of whether any caller ever
actually passes it today," because a pre/post findings comparison that cache-skips on only one
side of the diff is "a correctness hole, not a speedup." This means remedy (b) is not an
oversight to patch by adding a flag at the call site in `orchestrate-batch-gate.sh` — the flag
would be silently stripped by the shared library function one layer down. Adopting (b) requires
one of:
1. Calling `verify-deploy.sh` directly (bypassing `deploy_findings_snapshot`/
   `_bg_closing_gate_snapshot`) for this one call site, losing their SENTINEL-normalization and
   `_bg_closing_gate_snapshot`'s declared-closing-gate indirection.
2. Amending `deploy_findings_snapshot()`'s own unconditional-rejection policy to exempt this
   caller — a real decision that needs its own stated rationale for why this call site's
   Capture/Confirm pair (two fresh same-target snapshots, no redeploy boundary between them) does
   not carry the asymmetric-cache-skip risk the library's header worries about, distinct from the
   risk profile of the library's other five call sites (which do straddle a redeploy boundary).

**Cause 4 (no timeout; 18-minute floor vs. a 540-second wait window) — the specific wait-window
claim does not match current code; the underlying cost floor is real.**
`grep -c timeout` and `grep -c '\--skip-slow'` over `orchestrate-batch-gate.sh` confirm no
timeout construct exists anywhere in the script, so the "no timeout" half of cause 4 is correct.
However, the "540-second kill-0 loop" the dispatch attributes to this stage's own wait is, in the
current `skills/skill-orchestrate/SKILL.md`, the wait idiom for a **different** dispatch (the
`orchestrate-cycle-plan.sh` launch, line 113: `timeout 540 bash -c 'while kill -0 "$1" ...'`).
The batch-gate stage's own launch (lines 364-367) is explicitly documented as fire-and-forget,
**never awaited**:

> "Fire-and-forget launch, never awaited... pid captured to
> `specs/.orchestration/.batch-gate-pid-${session_id}` for operator diagnostics only, with no
> wait of any kind following it" (`context/contracts/batch-gate-stage.md`, "Detachment
> Mechanics").

So nothing in the current orchestrating session blocks on this stage's own 18-minute floor via
repeated 540-second rounds; the battery runs detached and its result is picked up later (by the
next invocation's startup scan, or never, if the session that launched it has already exited).
The 18-minute-suite-cost figure and the zero-timeout gap are both real and both actionable
(remedy (d) is still worth doing), but a fix framed as "shrink the number of 540-second wait
rounds this stage forces" is solving a problem that does not exist in the code as written today.
The actionable form of remedy (d) is an **internal** timeout inside
`orchestrate-batch-gate.sh`'s own Capture/Confirm calls (e.g. `timeout N bash "$VERIFY_DEPLOY_PATH" ...`
inside `deploy_findings_snapshot`, or a caller-supplied bound around the two calls at lines
193-213), so a runaway surfaces in the battery's own log and `batch_gate` record rather than
running unbounded in the background.

**Remedy (c)'s stated consequence (OWED fallback for `specs/**`) — confirmed.**
`scripts/lib/unmapped-fallback-lib.sh` lines 43 and 159-161 confirm: a touched path matching
neither a map row nor a class row is classified `OWED` and runs the full
`UNMAPPED_FALLBACK_COST_CLASS` (`free`, default) fallback suite set — exactly the mechanism the
dispatch's "ADDITIONAL EVIDENCE" section describes. `specs/**` paths carry no map/class row today
(confirmed by the dispatch's own 2026-11-25 measurement, not independently re-measured here), so
routing gate8/31 through `suite_selection_select` with a specs-only batch's modified-files union
would resolve to the 156-suite fallback, not the empty set the dispatch's remedy (c) assumes —
exactly as the dispatch itself already flags. This report adds no new figure here; it confirms
the mechanism the dispatch's own evidence already names.

### External Resources

Not applicable — this is a pure in-repo mechanism change; no external documentation was
consulted or needed.

## Recommendations

1. **Implement remedy (a) first, as its own self-contained change.** It has no conflict with any
   existing contract, directly uses data the script already reads
   (`.invocation_modified_files`), and — per the dispatch's own framing — alone would have
   reduced the measured baseline run to nothing. Concretely: before the existing
   `implement_count` check (or folded into it), compute the union of every task's own
   `.invocation_modified_files[$t]` entries and test whether any path matches `agent-system/**`
   or `.claude/**` (the same two-glob deploy-tree test the per-task postflight's own
   `deploy_findings_snapshot`-adjacent deploy-check already applies, per the dispatch's own
   description of that log line — reuse that predicate rather than writing a second one).
2. **Before shipping (a), explicitly decide what happens to Owed-Sweep Discharge and Open Close
   Obligations on a no-op invocation.** Both currently piggyback on this stage's own clean,
   unnarrowed run (see Findings and `context/contracts/batch-gate-stage.md`'s "Owed-Sweep
   Discharge" / "Open Close Obligations" sections). A no-op skips both. Options to record
   explicitly, not silently: (i) accept the delay — an owed/red-close row simply waits for the
   next batch that *does* touch the deploy tree to be discharged, which may be a long time if the
   repository runs many specs-only batches in a row; (ii) run the owed-sweep/close-obligation
   discharge logic even on a no-op invocation (it costs nothing extra — it only reads/stamps
   existing JSONL rows, never runs a gate), decoupling "did the full battery run" from "should
   already-overdue obligations from before this invocation get swept." Option (ii) looks cheap
   and does not weaken the "never forgiven" invariant, since it still gates the stamp on
   `gate_exit_code == 0`, which only applies when a battery *did* run — so under a pure no-op
   there is nothing to stamp a discharge from anyway, meaning (ii) is likely moot and (i) is the
   actual behavior regardless of preference. State this explicitly in the plan rather than
   leaving it implicit either way.
3. **Treat remedy (b) as blocked on a prior decision, not as a flag addition.** Either propose
   amending `deploy_findings_snapshot()`'s unconditional `--skip-unchanged` rejection with a
   stated, call-site-specific rationale (the Capture/Confirm pair here never straddles a redeploy
   boundary, unlike the library's other five callers), or drop (b) from this task's scope and
   call verify-deploy.sh's cache path out of reach for this call site until that library decision
   is revisited on its own terms (naming that library file would then put a second record's file
   scope on `deploy-baseline-lib.sh`, so check for collisions before doing so).
4. **Treat remedy (c) as requiring an explicit contract amendment, not an implementation
   detail.** `context/contracts/batch-gate-stage.md`'s "Suite-Level Narrowing Convergence (Gate
   8)" section is a settled decision against narrowing this exact call site via
   `--gate8-touched`, citing the absence of "a periodic full-sweep cadence yet built to
   compensate" as the reason. Before implementing (c), either: (i) build that periodic full-sweep
   cadence first (separate, larger scope, likely its own task) and then revisit the contract
   paragraph with that cadence named as the compensating mechanism, or (ii) drop (c) from this
   task entirely and let (a) carry the cost reduction instead — (a) and (c) are not additive in
   the way the dispatch's "rising cost" framing implies; (a) already captures the no-cost-benefit
   case (nothing in the deploy tree changed) that (c) was trying to approximate via suite
   selection, and (c) additionally requires solving the `specs/**` OWED-fallback gap (owned by
   #726) before it narrows anything at all for a specs-only batch.
5. **Implement remedy (d) as an internal bound inside `orchestrate-batch-gate.sh`, never as a
   caller-side wait-loop change**, since no caller-side wait exists for this stage to begin with
   (see Findings, Cause 4). Wrap each of the two Capture/Confirm calls in a `timeout N` (sized
   above the current ~18-minute measured floor with headroom, e.g. 1800-2400s) and treat a
   timeout exit as a loud, attributed-nowhere batch-level finding — the same documented pattern
   `_bg_closing_gate_snapshot` already uses for a declared-but-unusable closing_gate command
   (nonzero exit, no parseable `FINDING` line -> synthesized `[CLOSING-GATE-UNUSABLE]`-style
   finding) — so a runaway surfaces as blocking evidence rather than as silent unbounded wall
   clock.
6. **Sequence (a) ahead of (b)/(c)/(d), and land it as a separately verifiable change.** This
   keeps the one remedy with no open design question shippable now, while (b)/(c)/(d) each wait
   on an explicit decision this research surfaced but does not itself make (that decision belongs
   to planning/implementation, per this task's own scope).

## Decisions

- No remedy was selected or rejected by this research phase — that decision belongs to the plan
  phase. This report's job was to verify the four causes and surface prior-decision conflicts a
  plan must account for; it does not itself choose among (a)-(d).
- Confirmed territory boundary: task #586 (status partial) owns `scripts/verify-deploy.sh` and
  the cost-class/suite-cost-hints half of this subject; a serializing dependency edge is owed if
  this task's implementation ends up editing `scripts/verify-deploy.sh` (likely under remedy (d)
  if the internal timeout wraps verify-deploy.sh itself rather than only the
  `deploy_findings_snapshot` wrapper call, or under any revisit of remedy (b)'s library policy).
- Confirmed territory boundary: task #726 (status not_started) owns `suite-selection-map.data`,
  `suite-selection-noclass.data`, `lib/unmapped-fallback-lib.sh`, and `report-suite-coverage.sh` —
  the data this task's remedy (c) would need `specs/**` rows in before it narrows anything. A
  serializing edge is owed if this task's implementation and #726 both end up editing
  `lib/suite-selection-lib.sh` or either data file.
- Confirmed territory boundary: task #599 (status not_started) owns the dispatch-time
  `## Batch Gate Deferral` directive composed by `orchestrate-build-dispatch.sh` — a distinct
  surface from this task's close-time invocation inside `orchestrate-batch-gate.sh` itself. No
  file overlap found during this research; keep the two declaration surfaces distinct per the
  dispatch's own instruction.

## Risks & Mitigations

- **Risk**: implementing remedy (a) alone, without explicitly recording the Owed-Sweep/Open
  Close Obligations interaction (Recommendation 2), could later read as a silent behavior change
  if an operator notices an owed row staying open longer than before. **Mitigation**: state the
  trade-off explicitly in the plan and verification sections, as Recommendation 2 does.
- **Risk**: a future implementer reads the dispatch's cause-4 claim at face value and "fixes" a
  caller-side 540-second wait loop that does not exist for this stage, missing the real fix
  (an internal timeout). **Mitigation**: this report's Findings section states the discrepancy
  plainly; a plan building on this report should cite the fire-and-forget launch in
  `context/contracts/batch-gate-stage.md`'s "Detachment Mechanics" section directly.
- **Risk**: implementing remedy (c) without first either building the periodic full-sweep cadence
  or amending `context/contracts/batch-gate-stage.md`'s Gate-8-narrowing-rejection paragraph would
  leave two contradicting statements in the repository's own declaration surfaces (the contract
  saying "never narrows," the code now narrowing). **Mitigation**: Recommendation 4's two-branch
  resolution keeps the contract and the code in agreement either way.
- **Risk (verification)**: the dispatch's own verification section asks for a
  `scripts/tests/test-orchestrate-batch-gate.sh` specs-only-batch no-op case and a
  deploy-tree-touching full-battery case, baselined against the two currently-red suites
  (`tests/test-gate-lock.sh`, `tests/test-lint-unit-integration-boundary.sh`). This research did
  not re-run those suites to confirm they are still red as of this session; a plan/implementation
  phase should re-check their current status before writing the baseline-relative acceptance
  criterion, since "currently red" is a time-sensitive claim this report does not refresh.

## Context Extension Recommendations

- **Topic**: the distinction between a stage's own wait-loop and a stage's fire-and-forget
  detachment (cause-4-class mistakes).
- **Gap**: nothing in `context/patterns/` currently calls out, as a named anti-pattern, the risk
  of attributing a wait-loop idiom documented for one dispatch (e.g. `orchestrate-cycle-plan.sh`'s
  540-second kill-0 loop) to a different, textually-nearby dispatch in the same file that is
  actually fire-and-forget. This research needed a direct code read to catch the mismatch; a
  future task description drafted from memory or from a different session's measurement could
  repeat it.
- **Recommendation**: consider a short note in `context/standards/external-process-wait.md` or
  `context/patterns/bounded-build-waiter.md` cross-referencing `batch-gate-stage.md`'s
  "Detachment Mechanics" section as a named counter-example: "not every background launch in
  skill-orchestrate/SKILL.md is awaited — check the specific launch site's own contract before
  attributing a wait-loop cost to it." Low priority; this is a documentation nicety, not a
  blocking gap.

## Appendix

- Search queries / inspection used: direct `Read`/`grep -n` of
  `orchestrate-batch-gate.sh` (all 508 lines), `deploy-baseline-lib.sh` (header +
  `deploy_findings_snapshot` body), `verify-deploy.sh` (flag-parsing and narrowing-flag header
  comments), `unmapped-fallback-lib.sh` (OWED classification), `skill-orchestrate/SKILL.md`
  (Move 4 launch site and the unrelated 540s wait at line 113), `context/contracts/batch-gate-stage.md`
  (full file, 520 lines) for Trigger/Evidence Base/Detachment Mechanics/Suite-Level Narrowing
  Convergence sections; `jq` queries against `specs/state.json` for tasks #586/#599/#726 status.
- No web research was needed or performed; this is a pure in-repo mechanism-design question.
