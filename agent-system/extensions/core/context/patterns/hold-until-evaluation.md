# hold_until Evaluation

How a `hold_until` route verdict's pending condition is stored, evaluated, and either
auto-cleared or surfaced to a human. See `context/contracts/route-verdict.md`'s hold_until
Condition Vocabulary for the five closed condition kinds this evaluator acts on, and
`context/standards/status-markers.md`'s `[HOLD]` section for the full status-transition record
this evaluator is the one machine-driven exception to.

## The storage/evaluation split

A `hold_until` verdict's acceptance and its condition's later evaluation are two separate
writers, deliberately kept apart:

- **Storage** (acceptance time): `scripts/orchestrate-cycle-plan.sh`'s `apply_route_verdict_policy()`
  writes, in one `state-write.sh` call, `status: "hold"`, `prior_status` (the task's own current
  status, captured before the overwrite), `hold_reason` (naming the condition's kind), and
  `hold_until_condition` (the verdict's `condition` object plus `{proposed_at, dispatch_seq}`
  provenance). This mirrors `update-task-status.sh`'s own `preflight:hold` write shape exactly —
  the SAME three hold fields (`hold_reason`, `held_at`, `prior_status`), plus the one field that
  is new here (`hold_until_condition`).
- **Evaluation** (every cycle thereafter): `evaluate_hold_until_conditions()`, defined and called
  in the same script, reads every task currently `status: "hold"` with a `hold_until_condition`
  present, checks its condition, and either lifts the hold (restoring `prior_status`, clearing
  all four hold-related fields) or leaves it in place.

Keeping these separate means the evaluator's own logic never has to re-derive "was this hold
machine-liftable" from anything other than the one field (`hold_until_condition`) whose presence
or absence IS the answer — see "The bare-hold carve-out" below.

## Evaluation-pass placement

`evaluate_hold_until_conditions()` is called exactly once per cycle, at a specific point chosen
for two reasons at once:

1. **Before the eligibility loop**, not after. A task whose condition is met this cycle is
   lifted and immediately eligible for the SAME cycle's dispatch — there is no built-in
   one-cycle lag between a condition clearing and the task becoming dispatchable again. This
   matters for `task_status_is` especially: a dependency finishing and the dependent resuming
   should not cost an extra, otherwise-unnecessary `/orchestrate` cycle.
2. **Outside `apply_route_verdict_policy()`**, which only runs when a task's `route_verdict`
   history carries an unconsumed entry — i.e. only on the cycle a verdict was freshly accepted
   or refused. A held task can sit across arbitrarily many cycles, and arbitrarily many separate
   `/orchestrate` invocations, before its condition is met, with no new verdict ever arriving in
   that interval. The evaluator therefore cannot live inside that function; it has to run on
   every cycle regardless of whether this cycle's route-verdict machinery has anything new to
   act on.

The function is guarded by the same `--dry-run` check every other state-mutating or
code-executing step in this script uses: a dry run never lifts a hold and never invokes a
`command_exits_zero` script, because neither belongs in a read-only preview.

## The `command_exits_zero` allowlist contract

`command_exits_zero` is the one condition kind that executes anything, and it is the one most
directly exposed to a route verdict's own payload (a plan-round agent's proposed `condition`
object). The evaluator treats the `command` value as untrusted input and applies, in this exact
order, before anything runs:

1. **Bare-basename pattern**: `^[A-Za-z0-9_.-]+$`. No `/`, so no path traversal is expressible at
   all — not `..`, not an absolute path, not a relative path with any directory component.
2. **Canonicalize and contain**: resolve `hold-conditions/<value>` via `realpath`, and require the
   result to be a regular, readable file whose PARENT directory is exactly
   `scripts/hold-conditions/` (deployed) / `agent-system/extensions/core/scripts/hold-conditions/`
   (source store) — never a symlink pointing outside that one directory.
3. **No-argument invocation**: only once both checks pass, `timeout 10 bash "$resolved"` — one
   argv entry, no arguments, no shell interpolation of the agent-supplied value anywhere on this
   path. The script's own exit code is the answer: 0 means the condition is met.

A value failing step 1 or step 2 does **not** execute and does **not** clear the hold. It
degrades to the same `human_only` surfacing path described below, with the rejected value named
on stderr and in the resulting Needs Attention row — loud, not silently swallowed. See
`scripts/hold-conditions/README.md` for the allowlist root's own operator-facing contract (what a
script placed there is expected to do and how to add one).

The evaluator runs at most once per cycle per held task — it is a per-task, per-cycle scan, not
a persistent watcher — so a `command_exits_zero` script's own cost is paid at most once per
`/orchestrate` cycle for each task actually holding on it.

## The bare-hold carve-out

`[HOLD]` is, by design, non-resumable by any ordinary command and liftable only by a human
(`update-task-status.sh preflight ... unhold`) or by the one documented forcing-flag exception.
`evaluate_hold_until_conditions()` is the one place that narrows this: a hold whose entry carries
`hold_until_condition` is also liftable by this evaluator, with no human action, once its
condition is met.

This carve-out is additive, not a replacement: a bare operator hold — set via `preflight:hold`
with no `hold_until_condition` field at all — is invisible to this evaluator's own selection
query (`select(.status == "hold" and (.hold_until_condition != null))`). It is never read, never
touched, and stays exactly as human-lift-only as it always was. The discriminator is the
presence of one field, not a second status value or a separate flag.

## The `human_only` and allowlist-failure surfacing path

Two situations never auto-clear and both route to the same place:

- `condition.kind == "human_only"`: declared, by `context/contracts/route-verdict.md`, as the
  deliberately non-machine-checkable member of the five-kind vocabulary. It is never evaluated
  against anything; its `note` field is prose for a human to act on.
- A `command_exits_zero` value that fails the allowlist contract above.

Both append one entry to the mt_state field `held_on_condition_notices`
(`{cycle, task, kind, note}`) — the same durable-notices pattern this script already uses for
`redeploy_skip_notices`/`verify_deploy_baseline_notices`/`detected_defects`, read by the
`/orchestrate` lead at batch-results render time and rendered as the "Held on a condition" bullet
class in `context/patterns/orchestrate-batch-results-template.md`'s Needs Attention section. The
four machine-checkable kinds that have simply not yet been satisfied (`task_status_is`,
`path_exists`, `date_after`, or a validated `command_exits_zero` still exiting non-zero) never
populate this array — only a condition that genuinely cannot resolve itself without a human (or
an operator fixing a malformed value) does.
