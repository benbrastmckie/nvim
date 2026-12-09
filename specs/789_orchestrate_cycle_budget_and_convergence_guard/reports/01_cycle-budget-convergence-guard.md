# Research Report: Task #789

**Task**: 789 - Fix two defects in `orchestrate-cycle-plan.sh` (shared-pool budget narrowing; convergence guard ignoring aux-only remedy cycles)
**Started**: 2026-12-09T04:17:00Z
**Completed**: 2026-12-09T04:40:00Z
**Effort**: Light (1 source script, 1 test file to extend, 1 doc sentence)
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh, scripts/tests/test-orchestrate-cycle-plan.sh, docs/architecture/orchestrate-state-machine.md, skills/skill-orchestrate/SKILL.md)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- Both defects described in the dispatch are confirmed live at HEAD, in the source store (`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`), which is byte-identical to the deployed `.claude/scripts/orchestrate-cycle-plan.sh` copy.
- Defect 1 (pool-width narrowing): `batch_cycle_budget=$(( ${#task_args[@]} * per_task_max_cycles ))` (line 875) is written unconditionally every call. A rolling-dispatch mid-cycle re-admit call passes only the newly-eligible task(s) positionally (per `--in-flight-tasks`'s documented contract at lines 416-420 and `skill-orchestrate/SKILL.md` line 253), so that call recomputes the pool from a narrower count and shrinks it even though `.cycle_counts` keeps accumulating across the whole batch.
- The session's persisted `.task_numbers` field (set once via `//=` at line 748, never mutated afterward in this script) reliably holds the FULL batch width for the life of the session's multi-state file — confirmed by `docs/architecture/orchestrate-state-machine.md` line 1961 ("the batch registers... with the full `task_numbers` set"). It is the correct denominator the dispatch's preferred fix names.
- Defect 2 (convergence guard vs. aux-only remedy): `convergence_guard_evaluate()` (line 3315) tests only `${#out_dispatch_rows[@]} -eq 0`, with no `out_aux_dispatch_rows` term, so an aux-only composition (a blocker-research or plan-revision remedy row, with its matching `blocked[]` reason explicitly withholding the `failed_tasks` charge "so the remedy has a chance to be consumed next cycle" — line 3149) is counted as an idle cycle toward the 3-strikes `convergence_guard` stop.
- This is not merely undocumented: it is the current CODIFIED design, asserted as correct in three places that a fix must change together: an inline comment at lines 3298-3304, a hand-authored doc sentence at `docs/architecture/orchestrate-state-machine.md:1963`, and two PASSING regression-test assertions (Group 40 Case F and Case I in `scripts/tests/test-orchestrate-cycle-plan.sh`) that currently assert the idle counter *does* increment on an aux-only cycle. Fixing the behavior without updating all three leaves the suite red and the doc wrong.
- A related, structurally-real aggravating factor for defect 2: the rolling-dispatch architecture (`docs/architecture/orchestrate-state-machine.md`'s "Rolling Dispatch in Move 2/3") can invoke `orchestrate-cycle-plan.sh` *multiple times within one logical cycle* (the original wave call, plus one or more narrower `--in-flight-tasks`-carrying re-admit calls). `convergence_guard_evaluate()` runs once per *call*, not once per logical cycle, so a narrow re-admit call that only produces an aux row increments the idle tally even while a sibling dispatch from an earlier call *this same logical cycle* is genuinely still in flight — exactly the "while a sibling dispatch was still in flight" scenario named in the dispatch's CONTEXT paragraph. `in_flight_tasks_arr` (already parsed, non-empty exactly on such a call) is a ready-made signal for the dispatch's second fix alternative ("exclude cycles with a live in-flight dispatch from the consecutive-idle tally").
- No existing test covers either fix target: Group 49 (`--in-flight-tasks unions into build_contended_manifest`) tests only the manifest-union effect, never `batch_cycle_budget`; Group 40's aux-only cases (F, I) currently assert the pre-fix behavior. The repository's existing test file (`scripts/tests/test-orchestrate-cycle-plan.sh`, currently 53 groups, ~9900 lines) is the right place to extend, confirming the dispatch's acceptance-criteria claim.

## Context & Scope

Researched the two defects named in the dispatch against live code at HEAD in this repository
(which is both the source-store repo and a deploy-consumer repo for this file, so "verified in
the source store" and "verified in the deployed copy" collapse to one check here — confirmed
byte-identical via `diff`). No external web research was needed; this is a pure codebase/logic
investigation plus confirmation that the described acceptance tests do not yet exist.

## Findings

### Codebase Patterns

**Defect 1 — shared-pool budget recomputed from positional count.**

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh:875`:
  `batch_cycle_budget=$(( ${#task_args[@]} * per_task_max_cycles ))`, followed immediately by an
  unconditional `mt_set --argjson b "$batch_cycle_budget" '.batch_cycle_budget = $b'` (line 876)
  and `mt_save` — every call persists this value, overwriting whatever a prior call in the same
  session wrote.
- The adjacent comment block (lines 733-741, 859-863) states the invariant twice: "a 2-task batch
  has 10 and a 3-task batch 15" and "[r]e-derived fresh every invocation from the CURRENT
  `--hard` flag and the CURRENT batch width, never `//=`" — the "never `//=`" language exists to
  protect fresh re-derivation of the **per-task `--hard` multiplier** (`per_task_max_cycles`,
  5 or 13), not to bless recomputing from a narrowed positional count.
- `--in-flight-tasks`'s own usage-block contract (lines 416-420) and its only consumer
  (`manifest_tasks_json` at lines 3849-3853, feeding `build_contended_manifest`) confirm the
  flag's documented, single effect is unioning still-in-flight task numbers into the V5
  contention manifest — "[n]ever added to this call's own eligibility/admission/dispatch."
  `skill-orchestrate/SKILL.md:253` states the caller contract identically: "Pass ONLY the
  newly-eligible task(s) positionally and every still-in-flight sibling in the csv." So a
  rolling-dispatch re-admit call's `task_args` (positional) is, by design, a strict subset of the
  session's real batch width whenever any sibling is still in flight.
- The eligibility gate that reads this value: lines 2327-2329, `_pool_used=$(mt_get
  '[.cycle_counts[]? // 0] | add // 0')`; `_pool_budget=$(mt_get '.batch_cycle_budget // 0')`;
  blocks with `"MAX_CYCLES reached (N/M shared batch work cycles for this run)"` when
  `_pool_used -ge _pool_budget` (line 2330). `.cycle_counts` is per-task and keeps accumulating
  across the whole batch regardless of which call's `task_args` is narrower, so a shrunk
  `_pool_budget` from a later narrow call can trip this gate well before the batch's true width
  would have allowed — exactly the measured "15 -> 5, then 6/5" scenario in the dispatch.
- **Fix target confirmed correct**: `.task_numbers` (line 748: `.task_numbers //= $tasks`) is set
  exactly once per session — the FIRST call of the session's first cycle always carries the
  user's full originally-requested task-number list positionally (the rolling re-admit mechanism
  only narrows *later*, mid-cycle, re-admit calls — see `docs/architecture/orchestrate-state-machine.md`'s
  "Rolling Dispatch in Move 2/3" section and `skill-orchestrate/SKILL.md` lines 95-99), and `//=`
  means no later call (narrow or not) ever overwrites it. `docs/architecture/orchestrate-state-machine.md:1961`
  independently confirms `.task_numbers` is "the full `task_numbers` set" used for session
  registration. Deriving `batch_cycle_budget` from `mt_get '.task_numbers | length'` instead of
  `${#task_args[@]}` preserves the "re-derive `per_task_max_cycles` fresh from `--hard` every
  invocation" property the comment protects, while making the pool width immune to a narrowed
  call — matching the dispatch's "Preferred fix" exactly. No code elsewhere mutates
  `.task_numbers` after its initial `//=` (grep confirms only read sites besides the init), and
  under `--dry-run` `mt_json` is always fresh `"{}"` per call (line 729), so `.task_numbers` and
  `task_args` coincide there too — the fix changes nothing observable for the single-call
  dry-run preview path.
- `--in-flight-tasks`'s admission semantics (what it does NOT do: add to eligibility/admission/
  dispatch) are untouched by this fix — the dispatch's explicit "do not change" instruction is
  satisfiable by editing only the `batch_cycle_budget=...` assignment at line 875 and nothing in
  the `--in-flight-tasks` parsing/validation block (lines 441-550) or the manifest-union site
  (lines 3841-3853).

**Defect 2 — convergence guard cannot distinguish a remedy cycle from a stuck cycle.**

- `convergence_guard_evaluate()` (lines 3315-3358):
  ```
  if [ "${#out_dispatch_rows[@]}" -eq 0 ] && [ "${#eligible_tasks[@]}" -gt 0 ]; then
    new_counter=$(( $(mt_get '.consecutive_no_dispatch_cycles') + 1 ))
    ...
    if [ "$new_counter" -ge 3 ]; then
      stop_reason="convergence_guard"
      ...
    fi
  else
    mt_set '.consecutive_no_dispatch_cycles = 0'
  fi
  ```
  There is no `out_aux_dispatch_rows` term anywhere in this predicate.
- Both terminal call sites invoke it unconditionally: the `--dry-run` path (line 3826,
  immediately before `emit_and_exit`) and the live path (line 4435, immediately before the final
  `emit_and_exit`). Neither call site special-cases an aux-only composition.
- This is confirmed as the CURRENT, deliberately-asserted design, not merely an oversight nobody
  wrote down:
  - Inline comment immediately above the function (lines 3298-3304): "An aux-only composition
    (>=1 out_aux_dispatch_rows, zero out_dispatch_rows) counts as NO dispatch for this guard --
    inherited for free from reusing out_dispatch_rows, no extra logic needed. Consistent by
    construction with the plan_cache write guard above..."
  - `docs/architecture/orchestrate-state-machine.md:1963` states the identical rule in prose:
    "An aux-only composition counts as zero, consistent with the `plan_cache` write guard's own
    identical `out_dispatch_rows`-only predicate." This doc sentence must be corrected in the
    same change that fixes the code, or the architecture spec will misdescribe the fixed
    behavior.
  - `scripts/tests/test-orchestrate-cycle-plan.sh` Group 40 Case F (~line 7253) seeds an
    `aux_pending` blocker-research obligation and asserts: `"Group 40 Case F: an aux-only
    composition (dispatch empty, aux_dispatch non-empty) still increments the counter"` — this
    assertion is currently PASSING and encodes the pre-fix behavior as correct. It also asserts
    "no `plan_cache` is written for an aux-only composition" — that half is a SEPARATE, correct
    invariant (the plan_cache write guard, which this task's dispatch explicitly says is
    consistent-by-construction and is NOT part of the two named defects) and must be preserved.
  - Group 40 Case I (~line 7357) builds the exact remedy scenario from the dispatch's CONTEXT
    paragraph: a `blocked` task with a seeded `aux_pending` blocker-research obligation,
    `consecutive_no_dispatch_cycles` pre-seeded to 2 (one cycle from the stop), and asserts
    `stop_reason=convergence_guard` DOES fire on this third cycle, with the task correctly
    *not* charged to `failed_tasks` (the remedy-in-flight withhold, working as designed) but the
    guard still stopping the batch regardless. This is the precise reproduction of "the guard
    then denied [the remedy] ... while a sibling dispatch was still in flight" from the dispatch
    description — confirmed as a live, asserted-correct-today test case, not a hypothetical.
- The remedy-in-flight withhold mechanism this interacts with: line 3149's `blocked[]` reason
  text — `"... the failed_tasks charge is withheld this cycle so the remedy has a chance to be
  consumed next cycle (see the needs_human charge-site exemption in
  docs/architecture/orchestrate-state-machine.md)"` — confirms the withhold is itself intentional
  and correct; the defect is specifically that the convergence guard's idle tally does not know
  about this exemption and keeps counting toward the stop regardless.
- **Structural aggravation not spelled out in the dispatch but confirmed during this round**: per
  `docs/architecture/orchestrate-state-machine.md`'s "Rolling Dispatch in Move 2/3" section and
  `skill-orchestrate/SKILL.md` lines 249-256, ONE logical `/orchestrate` cycle can invoke
  `orchestrate-cycle-plan.sh` more than once (the original wave call, plus a narrower
  `--in-flight-tasks`-carrying re-admit call per newly-eligible eviction). `convergence_guard_evaluate()`
  fires once per *script invocation*, so a mid-cycle re-admit call whose own `task_args` subset
  produces only an aux row increments the idle tally even while an EARLIER call *this same
  logical cycle* dispatched a real, still-running task. `in_flight_tasks_arr` (parsed at lines
  543-549, already non-empty exactly on such a call) is available at the `convergence_guard_evaluate`
  call site and is the natural signal for the dispatch's stated second fix alternative ("exclude
  cycles with a live in-flight dispatch from the consecutive-idle tally").
- The stop message's own text (line 3356) lists six causes verbatim — "an acquire-time lock
  conflict..., an orchestrate-build-dispatch.sh failure, an identity-seq mismatch, the
  identical-dispatch halt, an H1 hard-mode phase-selection refusal, or an unresolvable
  project_name" — none of which is "the remedy path ran," confirming the dispatch's claim that
  the message actively misdirects an operator in the aux-only-cycle case.

### Test Coverage (existing, and the gap)

- `scripts/tests/test-orchestrate-cycle-plan.sh` is the existing harness named in the dispatch's
  ACCEPTANCE paragraph — confirmed present, 53 named groups, ~9900 lines.
- Group 40 ("convergence_guard_evaluate (probe-non-empty / dispatch-empty shape)", Cases A-J)
  is the group that must change: Case F and Case I currently assert the behavior defect 2 fixes
  away. Cases A-E, G, H, J (build failure, acquire-time lock conflict, legitimate reset,
  genuine third-strike stop, dry-run non-persistence, H1 refusal, collision attribution, no-
  collision control) are all about genuinely-idle causes unrelated to aux rows and should be
  unaffected by the fix.
- Group 44 ("remedy-in-flight failed_tasks charge withhold (needs_human bucket arm)") already
  exercises the aux-row-emission-plus-withhold mechanism end to end (Case A: a `partial` task
  with a `.blocker-research.json` carrier gets a `plan-revision` aux row and is NOT charged to
  `failed_tasks`) but does not touch `consecutive_no_dispatch_cycles` at all — it is a sibling
  fixture to reuse/extend, not a duplicate of Group 40's job.
- Group 49 ("--in-flight-tasks unions into build_contended_manifest") Cases F/G/H test only the
  V5 contention-manifest union effect of `--in-flight-tasks`; none of its assertions touch
  `batch_cycle_budget`. **No existing test asserts that a narrowed positional call leaves
  `batch_cycle_budget` at the full batch width** — confirming the dispatch's claim that this
  specific regression check does not exist yet.
- Confirms the dispatch's acceptance framing precisely: the two tests named there (pool-width
  invariance under a narrowed rolling call; aux-only cycle not incrementing the idle tally) are
  both genuinely absent/inverted today, and both would have caught the respective defect before
  it shipped.

### Generated/Derived Companion Surfaces

None identified. `docs/architecture/orchestrate-state-machine.md` and
`context/patterns/batch-orchestration-guardrails.md` are hand-authored architecture-spec prose,
not mechanically generated/derived from the script — but `orchestrate-state-machine.md:1963`'s
sentence asserting "[a]n aux-only composition counts as zero" is a plain-prose restatement of
the exact behavior defect 2 changes, and will be factually wrong once the fix lands if not
edited in the same change. This is a hand-authored-doc-staleness risk to flag for the
implementer, not a regenerate-from-generator coupling.

## Recommendations

- **Defect 1**: Change line 875 from `batch_cycle_budget=$(( ${#task_args[@]} *
  per_task_max_cycles ))` to read the pool width from `mt_get '.task_numbers | length'` (read
  AFTER the `.task_numbers //= $tasks` merge at line 748, which must stay as-is) instead of
  `${#task_args[@]}`, e.g. `batch_cycle_budget=$(( $(mt_get '.task_numbers | length') *
  per_task_max_cycles ))`. Leave `per_task_max_cycles`'s own fresh-every-invocation derivation
  from `--hard` (lines 862-866) completely untouched — only the multiplicand changes. Do not
  touch `--in-flight-tasks` parsing/validation or the `build_contended_manifest` union site.
- **Defect 2**: In `convergence_guard_evaluate()` (line 3315), broaden the no-dispatch predicate
  to also require `out_aux_dispatch_rows` empty, e.g. `if [ "${#out_dispatch_rows[@]}" -eq 0 ]
  && [ "${#out_aux_dispatch_rows[@]}" -eq 0 ] && [ "${#eligible_tasks[@]}" -gt 0 ]`. Consider
  additionally excluding a call where `in_flight_tasks_arr` is non-empty (a mid-cycle re-admit
  call with a genuinely live sibling from this same logical cycle) from incrementing the tally,
  per the dispatch's second fix alternative and the structural aggravation found above — this is
  an "and/or" in the dispatch, so implementing just the `out_aux_dispatch_rows` term satisfies
  the stated acceptance criterion; the `in_flight_tasks_arr` exclusion is a worthwhile companion
  but not independently required by the acceptance test named in the dispatch.
- Update the inline comment at lines 3298-3304 to state the corrected rule (aux-only no longer
  counts as idle) and explicitly note it now DIVERGES from the `plan_cache` write guard's
  predicate (which correctly stays `out_dispatch_rows`-only — a cache replay is specifically
  about real dispatch rows, unrelated to this guard's idle/remedy semantics).
- Update `docs/architecture/orchestrate-state-machine.md:1963`'s sentence in the same change —
  this is a hand-authored prose edit, not a regeneration, but is squarely in scope for
  "deliverable files must state the current design only" and will otherwise misdescribe the
  just-fixed behavior.
- Consider adding one clause to the stop message's six-cause list (line 3356) naming "the remedy
  path ran but a sibling dispatch was still blocking the batch" or similar, since the dispatch
  specifically criticizes the current list for omitting any remedy-related cause — this is a
  message-text quality improvement adjacent to the fix, not itself a behavior change, so it can
  be scoped in or out at the plan's discretion without affecting the acceptance tests.
- Test additions, both extending `scripts/tests/test-orchestrate-cycle-plan.sh`:
  - A new case (or new group, e.g. Group 54) asserting: seed a 3-task session via a full-width
    first call, then issue a narrower `--in-flight-tasks`-carrying call with 1 positional task;
    assert `.batch_cycle_budget` on disk is still `3 * per_task_max_cycles`, not `1 *
    per_task_max_cycles`. This is the pool-width-invariance regression check the dispatch's
    ACCEPTANCE paragraph names.
  - Invert Group 40 Case F's and Case I's currently-passing assertions to match the corrected
    behavior: Case F's aux-only composition should now leave `consecutive_no_dispatch_cycles`
    at its pre-call value (not incremented); Case I's third aux-only cycle should no longer
    produce `stop_reason=convergence_guard` (the remedy consumes the cycle instead). The
    `plan_cache`-not-written assertion in Case F must be preserved unchanged (separate,
    unaffected invariant).
  - If the `in_flight_tasks_arr` exclusion is also implemented, add a case mirroring Group 49's
    fixture shape: a mid-cycle re-admit call carrying `--in-flight-tasks` for a genuinely
    in-flight sibling, whose own `task_args` produces zero dispatch and zero aux rows, should
    not increment the idle tally (or should increment it more conservatively) compared to the
    same shape with `--in-flight-tasks` omitted.

## Decisions

- Both defects are confirmed present at HEAD exactly as described; no premise in the dispatch
  needed revision.
- The preferred fix for defect 1 (derive pool width from `.task_numbers`, not `task_args`) is
  confirmed implementable with a one-line change at line 875, with `.task_numbers`'s `//=`-once
  persistence mechanics independently verified safe for both the live rolling-dispatch case and
  the `--dry-run` case.
- Defect 2's fix is scoped to `convergence_guard_evaluate()`'s predicate (line 3315) plus the
  three locations (inline comment, architecture doc sentence, two test-group assertions) that
  currently assert the pre-fix behavior as correct and must change in the same commit.
- The `in_flight_tasks_arr` exclusion (dispatch's "and/or" second alternative) is confirmed as a
  real, structurally-grounded improvement (not a hypothetical) but is NOT independently required
  by the dispatch's named acceptance test; left as a plan-level judgment call whether to include
  it alongside the `out_aux_dispatch_rows` fix.

## Risks & Mitigations

- **Test-suite breakage by construction**: Group 40 Cases F and I will fail immediately once the
  predicate changes, because they currently assert the opposite of the fixed behavior. Mitigation:
  the plan/implementation must update those two cases' assertions in the SAME change that edits
  `convergence_guard_evaluate()`, not as a follow-up — otherwise the suite goes red and looks
  like a regression rather than an intentional behavior change.
- **Doc/code divergence**: `orchestrate-state-machine.md:1963`'s sentence will become factually
  wrong if not updated alongside the code fix. Low risk of being missed since it is a single,
  easily-greppable sentence (`grep -n "aux-only composition counts as zero"`), but worth calling
  out explicitly since `no-record-versioning-in-deliverables.md` forbids describing the edit as
  "no longer counts as zero" — state the corrected rule on its own merits instead.
- **Scope creep via the structural aggravation finding**: the multi-call-per-logical-cycle
  nuance is real and well-evidenced, but implementing the `in_flight_tasks_arr` exclusion touches
  the same function and could be bundled or deferred; either choice is safe given it is an "and/
  or" in the dispatch, but the plan should make an explicit choice rather than leaving it
  ambiguous, since a half-implemented exclusion (added code with no test) would violate this
  task's own acceptance-criteria emphasis on tests catching what shipped untested before.
- **Source-store/deploy boundary**: confirmed both `agent-system/extensions/core/scripts/
  orchestrate-cycle-plan.sh` and `.claude/scripts/orchestrate-cycle-plan.sh` are byte-identical
  at research time, so there is no drift to reconcile before editing; the implementer must still
  edit only the source-store copy and redeploy via `deploy-headless.sh`, never hand-edit the
  `.claude/**` mirror directly, per `rules/source-store-deploy-boundary.md`.
- **Dirty-tree warning** (unrelated to this task's file scope): `agent-system/extensions/
  sapience/settings-fragment.json` is an uncommitted source-store edit outside this task's
  territory; this task's own commits must never stage it.

## Context Extension Recommendations

- **Topic**: Rolling-dispatch multi-call-per-cycle interaction with per-call idle/stop guards.
- **Gap**: `docs/architecture/orchestrate-state-machine.md`'s "Rolling Dispatch in Move 2/3"
  section documents the drain-loop mechanism and the contention-manifest union thoroughly, but
  does not cross-reference the convergence guard's per-call (not per-logical-cycle) granularity
  as a caveat a reader evaluating `consecutive_no_dispatch_cycles` behavior should know.
- **Recommendation**: After this task's fix lands, consider adding a short cross-reference in
  either `orchestrate-state-machine.md`'s "Rolling Dispatch in Move 2/3" section or its
  convergence-guard description (around line 1963) noting that a mid-cycle re-admit call is a
  separate guard-evaluation event from its logical cycle, and stating how (if at all)
  `in_flight_tasks_arr` factors into the idle tally after this task's fix. Scoped as a follow-up
  doc polish, not blocking this task.

## Appendix

- Searches/commands used: `grep -n "batch_cycle_budget"`, `grep -n "in-flight-tasks\|
  build_contended_manifest\|task_args"`, `grep -n "convergence_guard_evaluate\|
  consecutive_no_dispatch_cycles"`, `grep -n "task_numbers"`, `sed -n` ranged reads of
  `orchestrate-cycle-plan.sh` around lines 690-900, 2300-2345, 3290-3400, 3790-3830, 4380-4440;
  `grep -n "common_test_info \"Group"` and ranged reads of Group 40 (~7048-7441), Group 44
  (~7983-8060), Group 49 (~9636-9735) in `scripts/tests/test-orchestrate-cycle-plan.sh`; `grep
  -rln`/`grep -n` over `docs/architecture/orchestrate-state-machine.md`,
  `context/patterns/batch-orchestration-guardrails.md`, `skills/skill-orchestrate/SKILL.md` for
  `consecutive_no_dispatch_cycles`/`convergence_guard`/`batch_cycle_budget`/`in-flight-tasks`;
  `diff` confirming source-store/deploy byte-identity.
- Key file:line references: `orchestrate-cycle-plan.sh:748` (`.task_numbers //= $tasks`),
  `:862-876` (budget derivation), `:2327-2330` (eligibility gate), `:3149` (remedy-in-flight
  withhold reason text), `:3298-3358` (`convergence_guard_evaluate` and its comment),
  `:3826`/`:4435` (both call sites); `docs/architecture/orchestrate-state-machine.md:1961,1963`;
  `skills/skill-orchestrate/SKILL.md:253`; `scripts/tests/test-orchestrate-cycle-plan.sh` Group
  40 Cases F/I (~7253, ~7357), Group 44 Case A (~7983), Group 49 Cases F/G/H (~9636-9735).
