# Phase 5: Deferred Latency Items

Every item below was ranked in `ranked-latency-list.md` with a `defer-to-user` verdict. Each
carries its measurement, estimated saving, and the reason it was not landed in this task.

## 1. The 8 remaining per-Bash hooks (candidate 1, hooks other than the 2 landed)

- **Hooks**: `detect-noop-bash.sh`, `guard-git-push.sh`, `validate-task-creation-audit.sh`,
  `validate-load-generator.sh`, `validate-bounded-waiter.sh`, `guard-gh-write.sh`,
  `guard-commit-citations.sh`, `validate-no-python-state-write.sh`.
- **Measured cost**: 10.2-41.7 ms each (see `latency-baseline.md` Section 3).
- **Estimated saving if narrowed**: single-digit-to-low-tens of milliseconds per hook at best —
  each is already near the measured process-startup floor (shell start + ~2 `jq` calls), and none
  carries the "unconditional expensive call ahead of a cheap text check" shape that made
  `guard-destructive-git.sh` provably narrowable (confirmed by reading each hook's own source).
- **Why not landed**: the effort of independently verifying a narrowing's coverage for each of
  8 separate fail-open security guards is not justified by a saving this small, especially once
  the two highest-value hooks are already landed and account for the overwhelming majority of
  the measured chain cost.
- **For the user to decide**: if a future measurement shows these hooks' aggregate cost growing
  materially (e.g. a new detector added to one of them), re-rank this item against the then-
  current cost.

## 2. Shared-process merging of same-event hooks (candidate 2)

- **Measured cost it is bounded by**: `bash -c 'exit 0'` ≈ 3.5 ms, one `jq` call ≈ 3.0 ms (this
  task's own measurement at Phase 1).
- **Estimated saving**: at most ≈31 ms across the whole chain (merging 9 `PreToolUse:Bash` hooks
  saves at most 8 shell-starts ≈28 ms; merging 2 `PostToolUse:Bash` hooks saves at most 1 ≈3.5
  ms) — under 7% of the ≈500 ms pre-narrowing chain, and that is the best case.
- **Why not landed**: eleven independently-authored, independently fail-open guards would share
  one process's failure domain. A crash or unexpected exit in any one guard's code path could now
  silently skip every OTHER guard in the merged group — a materially worse failure mode than
  today's fully independent guards. The saving ceiling does not justify this risk, and no
  concrete merge design (ordering, partial-failure semantics, output aggregation) was reduced to
  a provable, testable change in this round.
- **For the user to decide**: if this ceiling later becomes material (e.g. the hook count grows
  further), a merge would need its own design-and-fixture round separate from this programme.

## 3. Per-cycle wall clock and serial-to-concurrent steps (candidates 3 & 4)

- **Measured cost**: real historical `specs/events.jsonl` aggregates — `preflight` 7.11 s mean
  (n=2,694), `postflight` 6.51 s mean (n=2,585); the plan's own carried (unverified this round)
  estimate of the gate-8 suite battery at ≈212 s at `--jobs 4` as the believed dominant per-cycle
  cost.
- **Why not landed, and why not even fully measured**: `orchestrate-cycle-plan.sh`,
  `orchestrate-build-dispatch.sh`, and `orchestrate-cycle-postflight.sh` each mutate
  `specs/state.json`, dispatch files, and/or locks on a live invocation; this task ran inside a
  live, concurrently-dispatched multi-task `/orchestrate` batch with over a dozen sibling
  dispatches active throughout. Invoking any of the three scripts directly against the real
  `specs/state.json` — even in `--dry-run` mode — was judged a needless concurrency risk for a
  measurement this task did not strictly require fresh. `verify-deploy.sh`'s full gate battery is
  additionally out of scope for an independent reason: this dispatch's own Batch Gate Deferral
  directive explicitly forbids running the complete gate set a second time during a multi-task
  batch. No serial-to-concurrent candidate could be named without a per-script breakdown, so the
  plan's own bar ("name the gate, show inputs unchanged") could not be met.
- **For the user to decide / recommended follow-up**: run this task's own
  `records/hook-latency-probe.sh` in `--cycle-stage` mode against a PRIVATE, throwaway copy of
  `specs/state.json` (not the live one) during a quiet, non-batch window, to get the per-script
  breakdown this round deliberately did not collect. This is the single most concrete,
  actionable follow-up this programme identified but did not execute.

## 4. Mid-dispatch watchdog alert-file reader (candidate 5)

- **What already exists**: `orchestrate-cycle-postflight.sh`'s `--alert-file` fold of
  `orchestrate-dispatch-watchdog.sh`'s `stranded`/`outer_bound_reached` verdicts, plus the
  `pending_stall_reprompt[]`/`stall_ledger[]` batched re-prompt relay (`skill-orchestrate/
  SKILL.md`), covered by `test-stall-reprompt-wiring.sh`. All confirmed by direct reading, not
  assumed.
- **Residual gap**: every one of these consumption points runs AFTER a dispatch returns, inside
  postflight. Nothing reads the alert file WHILE a dispatch is still running — a stalled dispatch
  is only noticed at the NEXT postflight. (This task's own dispatch window experienced exactly
  this class of event: the stall re-prompt that recovered this dispatch's own wrap-up fired at
  the next postflight cycle, not during the stall itself — a live, first-hand illustration of the
  gap this item describes.)
- **Why not landed**: a true mid-dispatch reader needs new standing infrastructure (a poller or
  daemon running concurrently with the dispatch, plus a mechanism to signal the live
  orchestrating session) — this is a new feature, not a latency narrowing, and sits outside this
  programme's measured-cost-vs-risk frame. The benefit is detection LEAD TIME on an already-rare
  event, not a wall-clock reduction on the common path, so it was never commensurable with the
  other ranked items' cost/saving framing to begin with.
- **For the user to decide**: whether detection lead time on a stalled dispatch is worth
  designing and building standing concurrent infrastructure for, as a separate task.

## 5. Promoting `hook-latency-probe.sh` to a durable `scripts/` entry (Decision D5)

- **What this is**: the probe built in Phase 1 is sited at
  `specs/923_hook_and_dispatch_latency_programme/records/hook-latency-probe.sh` — a task record,
  not a deployed script, per the plan's own Decision D5 (a `scripts/` siting would drag
  `manifest.json` into Phase 1's touched set, turning its selector output from a clean
  `__FULL_SWEEP__` into a mixed 50-suite output, and would couple the harness to the deploy
  cycle it measures).
- **Why not promoted here**: promoting it is a separate, deliberate decision (new manifest entry,
  new deploy-category membership, its own doc-lint/routing coverage) outside this task's own
  scope as written.
- **For the user to decide**: if hook/cycle latency measurement becomes a recurring need (e.g.
  re-run after every future hook-registration change), promote this probe to
  `agent-system/extensions/core/scripts/` as its own follow-up task.

## 6. `guard-local-solve.sh` (Decision D7)

- **Measured cost**: 58.3 ms (D1, plan-time quiet-host figure; not independently re-measured this
  round — it is provided by the `solver` extension, not `core`).
- **Why not touched**: it lives in `agent-system/extensions/solver/hooks/guard-local-solve.sh`,
  a different extension's territory. Editing it would widen Phase 3 into a second extension's
  territory for a saving an ordering change inside the hook may not even reach (its cost is
  dominated by a `python3` interpreter start, per D1).
- **Residual timeout gap**: `guard-local-solve.sh`'s own registration is one of the 4 registrations
  still carrying no `timeout` field (see `latency-baseline.md` Section 6) — and the only one of
  those 4 that is Bash-relevant. Attributed to
  `move_task_number_check_off_edits_and_speed_up_agent_system` Part 2 as its residual to close,
  per this plan's own Non-Goal; no timeout is set by this task.
- **For the user to decide**: whether a `solver`-territory follow-up task is worth opening to
  rank `guard-local-solve.sh`'s own narrowing candidates (a command-shape precondition analogous
  to `guard-destructive-git.sh`'s, or avoiding the `python3` start for the common case) against
  its measured cost.

## Residual timeout gap (carried from latency-baseline.md Section 6, restated here for the record)

Of the 4 hook registrations still carrying no `timeout` field in the deployed `settings.json`
(two `UserPromptSubmit` hooks, one `Write`-only `PreToolUse` permission hook, and
`guard-local-solve.sh`), only `guard-local-solve.sh` is Bash-relevant (see item 6 above). All 4
are attributed to `move_task_number_check_off_edits_and_speed_up_agent_system` Part 2 as that
task's residual to close; no timeout is set by this task per its own stated Non-Goal.
