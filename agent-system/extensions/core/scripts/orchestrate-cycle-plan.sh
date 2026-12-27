#!/usr/bin/env bash
# orchestrate-cycle-plan.sh — Per-cycle dispatch-plan composer for multi-task /orchestrate.
#
# Purpose: absorbs skill-orchestrate/SKILL.md's Stage MT-3 (status refresh, all-terminal check,
# eligibility, classification, admission) and Stage MT-4's PRE-dispatch half (per-task force-phase
# consumption, task-directory creation, lock acquire, dispatch_seq mint, preflight status write,
# and the orchestrate-build-dispatch.sh call) into one script the thin lead calls once per cycle.
# Everything from "After all Agent tool calls complete" onward (per-task postflight, commits, the
# handoff/`.return-meta.json` read, and cycle_modified_files accumulation) is NOT this script's
# job — that is a separate, not-yet-built postflight composer. This script only ever DECIDES and
# PREPARES a dispatch plan; it never invokes the Agent or Skill tool itself.
#
# SELF-OVERWRITE HAZARD: this script's own Inter-Cycle Redeploy Checkpoint (the "(k, part 2)"
# section below) can invoke deploy-headless.sh, which regenerates this very file's deployed copy
# WHILE this script is still executing. bash reads a script incrementally by byte offset, not by
# loading the whole file into memory upfront, so a flat sequence of top-level statements would
# resume reading at a stale offset into the newly-written file after such an overwrite --
# undefined behavior (observed live as a spurious mid-file "unbound variable" error, and
# reproduced deterministically in this file's own test suite as a spurious "--state-file is
# required" argument-parsing error — two different symptoms of the identical root cause). The
# fix, generalized from deploy-headless.sh's own header comment (search that file for
# "SELF-OVERWRITE HAZARD" for the origin of this pattern): everything from the checkpoint onward,
# through true EOF, lives inside one `orchestrate_cycle_plan_main` function, defined in full (and
# therefore fully parsed by bash) BEFORE any of it runs, invoked as this file's last physical
# statement with nothing following it. Do not undo this structure by moving logic back to top
# level; see `context/patterns/regeneration-is-manual-only.md`'s `Automated Exception` subsections
# and `scripts/tests/test-lint-deploy-caller-wrap.sh`, which enforces this structurally for every
# genuine deploy-headless.sh caller, not just this one.
#
# --focus "<text>" carries the user's own free-form "$2+" text typed on the /orchestrate command
# line (see commands/orchestrate.md); it is composed with any task's research_questions field
# (neither silently replaces the other — see section (l)) and threaded into every dispatched
# phase's dispatch file as a "User focus:" block, and surfaced per row under --dry-run.
#
# Two-function structure (mandated design, see the originating plan's Phase 1): a single decision
# pass computes the WHOLE cycle's plan with no live side effects beyond a read-only lock PROBE;
# a second, live-only pass applies side effects (directory creation, real lock acquire,
# dispatch_seq mint, preflight write, the orchestrate-build-dispatch.sh call) and enriches the
# decision's dispatch rows with real dispatch_file/model values. --dry-run runs ONLY the first
# pass and renders its output directly — there is exactly one computation of every admission
# verdict, never two independently-maintained renderings.
#
# mt_state_file field list this script reads and/or writes (byte-identical names to
# skill-orchestrate/SKILL.md's Stage MT-1 initialization list — Stage MT-1 itself is UNCHANGED by
# this script and remains the field list's canonical initializer for the live path; this script
# additionally self-initializes any field found missing, via non-destructive `//=`, so it also
# runs standalone against a freshly-touched or nonexistent file, e.g. for --dry-run or tests):
#   session_id, task_numbers, cycle_counts, max_cycles_per_task, failed_tasks, completed_tasks,
#   current_statuses, task_dirs, research_agents, implement_agents, descriptions, infra_failures,
#   dispatch_start_ts, dispatch_seq_counter, dispatch_seq, deferred_self_modifying,
#   deferred_deploy_checkpoint, deployed_critical_paths, consecutive_no_dispatch_cycles,
#   remedy_cycles_since_dispatch (aux-only cycles since the last real dispatch; see
#   convergence_guard_evaluate()'s INVARIANT block),
#   verify_deploy_baseline_notices, defer_ledger, detected_defects, held_on_condition_notices,
#   open_offload_runs (advisory-only: an open rented-machine run still billing at a dispatch's
#   death, appended by skill_orchestrate_append_open_offload_run from
#   orchestrate-cycle-postflight.sh -- never read by, or fed back into, any verdict/status
#   decision this script or that one makes; see orchestrate-batch-results-template.md's
#   "Open offload runs" bullet class for its sole consumer),
#   forward_progress_violated,
#   idle_overlap_ledger, absent_scope_ledger, cross_session_hazard_ledger,
#   unrecognized_defer_reason_ledger (three additive ledger fields mirroring idle_overlap_ledger's
#   own shape, added alongside the absent_file_scope defer_reason and the cross_session_hazard/
#   absent_scope_advisory additive verdict fields -- see orchestrate-batch-admit.sh's header for
#   the full admission-posture ruling these ledgers observe), dirty_scope_ledger (a FOURTH such
#   additive ledger field, mirroring the same shape, capturing orchestrate-batch-admit.sh's
#   dirty_scope_advisory field regardless of decision), cycle_modified_files. PLUS TWO
#   genuinely NEW fields this script introduces
#   (per-task force_phases consumption, a feature gap no prior stage closed):
#   force_phases_remaining (map task_number(string) -> ordered array of not-yet-dispatched forced
#   phases, canonical research/plan/implement order, popped as each forced phase is dispatched);
#   forced_round_seeded (map task_number(string) -> true, once `force_phases_remaining[t]` has ever
#   been seeded for t THIS run — the marker `//` alone cannot supply, since it cannot distinguish
#   "never forced this run" from "forced this run, queue since popped to []": see section (f)'s
#   three-way branch, the "stop after the last forced phase" fix).
# PLUS THREE MORE new fields (Phase 5's Decision 2 aux_dispatch[] emission): aux_pending (map
#   task_number(string) -> {kind, ...} | absent — written by orchestrate-cycle-postflight.sh for
#   the blocker-research/drift-inspection kinds, and by this script's own
#   apply_route_verdict_policy() for the probe kind, read and cleared here), blocker_escalation_count
#   and drift_inspection_count (maps task_number(string) -> int, the per-task per-invocation caps
#   MAX_BLOCKER_ESCALATIONS/MAX_DRIFT_INSPECTIONS below).
# PLUS ONE MORE new field (the probe route-verdict move): probe_count (map task_number(string) ->
#   int, the per-task per-invocation cap MAX_PROBES below) — same shape and reset-per-invocation
#   semantics as blocker_escalation_count/drift_inspection_count, kept as its own field rather than
#   folded into either because it counts a structurally different move (a route-verdict-accepted
#   aux question, not a postflight-triggered escalation).
# PLUS ONE MORE new field (the in-session plan cache — "do not charge for a read"): plan_cache,
#   shaped `{dispatch_seq_counter: int, force_phases: array, plan: <plan object>}` or `null`.
#   WRITE/CLEAR PAIRING INVARIANT (stated here so a future reader can check it without
#   re-deriving it): written ONLY when a composition actually built >=1 REAL `dispatch` row (an
#   `aux_dispatch`-only composition is deliberately EXCLUDED from this guard, not merely an
#   oversight -- an aux dispatch structurally never runs orchestrate-cycle-postflight.sh, the
#   SOLE `del(.plan_cache)` site below, so a cache entry written for an aux-only composition
#   could never be cleared and would become replayable indefinitely); cleared UNCONDITIONALLY by
#   orchestrate-cycle-postflight.sh on any postflight outcome (reaching postflight at all is
#   proof the cached plan was consumed). Every write site funnels through this one guard and
#   every clear happens at that one site -- there is no other writer and no other clearer. Read
#   at entry, before any composition side effect, to detect and replay an unconsumed prior
#   composition without re-charging, requiring BOTH `dispatch_seq_counter` AND the canonicalized
#   `--force-phases` value to match the cached entry (a human-issued `--force-phases` override
#   must be able to break a replay -- see the replay-check and write-site comments below for the
#   full mechanics).
# PLUS ONE MORE new field (the quota-exhausted whole-run stop): quota_halt, shaped
#   `{reset_hint, model, alternatives}` | absent/null -- written by
#   orchestrate-cycle-postflight.sh's QUOTA_EXHAUSTED classification arm, read-only here by
#   `cycle_plan_admission`'s own quota check (never cleared by this script: mt_state_file is
#   minted fresh per `/orchestrate` invocation, exactly the right lifetime for a whole-run halt
#   marker, so a fresh invocation never inherits a stale one).
# Stage MT-5 (multi-task postflight/report, untouched by this task) still reads every one of the
# pre-existing fields above; this script never renames or drops one.
#
# Decision 1 (originating plan's Phase 1) — per-task cumulative cycle budget: the batch-wide
# scalars `max_cycles`/`cycle_count` are REPLACED by `max_cycles_per_task`/`cycle_counts`, both
# maps keyed by task_number(string). `cycle_counts[t]` is a LIVE, in-memory-this-invocation mirror
# of a DURABLE per-task counter whose real home is the pre-existing, gitignored, reap-exempt
# `${TASK_DIR}/.orchestrator-loop-guard` file's own `cycle_count` field (read/written via
# `orchestrate-loop-guard-init.sh --seed`/`--flush` — see that script's header). This is
# deliberate: `mt_state_file` itself is minted fresh every `/orchestrate` invocation (a new
# `session_id` each time), so a field living ONLY there could never be cumulative across
# invocations — exactly the trap `test-session-runtime-files.sh` Case 3 exists to catch for the
# single-task engine's own `cycle_count`. Routing a single task through this batch path must not
# become a silent way to bypass that same budget. `max_cycles_per_task[t]` is instead re-derived
# FRESH every invocation from the CURRENT run's `--hard` flag (13 under hard mode, 5 otherwise —
# ported verbatim from single-task Stage 2), matching single-task's own non-persisted MAX_CYCLES
# computation; it is never seeded from the durable file and is always overwritten, never `//=`.
#
# Bare-vs-suffixed session_id invariant (load-bearing; get this wrong and the lock layer, the
# session registry, and a dispatched agent's own heartbeat desync from each other):
#   - BARE `$session_id` (the `--session` value passed to THIS script): task-lock.sh acquire/
#     check/heartbeat, orchestrate-batch-admit.sh --session-id, and the IMPLEMENT dispatch's own
#     --session/context.session_id (general-implementation-agent's per-phase heartbeat presents
#     this exact value against holder.json).
#   - SUFFIXED `${session_id}_${task_num}`: skill_preflight_update's session_id argument, and the
#     RESEARCH/PLAN dispatches' --session/context.session_id.
#
# Output contract (emit direction — STRUCTURAL, not per-call-site): immediately after sourcing
# common.sh, this script runs `exec 3>&1 1>&2`, dup'ing the process's original stdout to fd 3 and
# repointing fd 1 (plain, unredirected stdout) at the original stderr for the rest of the
# process's life. The single-line plan JSON is the ONLY thing ever written to fd 3 (in
# emit_and_exit(), both dry-run and live), and every other write in this file — diagnostics,
# the --dry-run human table, any collaborator's uncaptured output — lands on fd 1/2, i.e.
# stderr, by construction. This means no per-call-site `>&2` bookkeeping is needed anywhere else
# in the file: a future addition that forgets to redirect still cannot reach the data channel.
# (Prior to this, individual call sites — e.g. skill_preflight_update — carried their own `>&2`;
# that per-site stopgap is now redundant and has been removed in favor of this entry-point
# redirect.) This governs only what the script EMITS; `run_capture_stdout` above governs what it
# INGESTS from its own collaborators and is a separate, complementary mechanism.
#
# --dry-run design (absorbs the retired orchestrate-dry-run-report.sh — see that script's own
# retirement in this task): runs the IDENTICAL read-only decision pass (admission, classification,
# forced phases, a read-only lock PROBE via `task-lock.sh check` — never `acquire`) and prints the
# SAME plan JSON the live path would emit, with dispatch_file/model forced to null on every
# dispatch row (nothing was actually built), on fd 3 — plus a compact human table on STDERR,
# rendered by reading back that SAME already-printed JSON object and nothing else (no second
# computation, no independent formatting of any decision). fd 3 stays pure, single-line JSON in
# BOTH modes, so a machine caller never needs to distinguish dry-run from live output shape; the
# table exists purely for a human running `/orchestrate --dry-run` at a terminal, where stderr
# renders inline with stdout (fd 1, which after the entry-point redirect IS stderr). Table
# sections, in order: `-- Dispatch --` (task, phase, agent),
# `-- Deferred --` (task, reason), `-- Blocked --` (task, reason), `-- Stop --` (reason: message,
# or a none-line). Mutates nothing: no mt_state_file write, no directory creation, no lock
# acquire, no dispatch_seq mint, no preflight status write, no orchestrate-build-dispatch.sh call,
# no deploy-headless.sh/verify-deploy.sh call. Every deferred row's `reason` is the admission or
# triage verdict's OWN string, relayed verbatim — never reconstructed. This file never asserts, in
# its own words, that self-modifying work must be isolated to a solo invocation — the two retired
# phrases making that claim are absent here by construction (grep-enforced by this task's own test
# suite) and must stay absent from any future edit to this header or its code.
#
# Inter-cycle redeploy checkpoint — timing note (a deliberate re-siting, not a behavioral change):
# the original Stage MT-3 step 7 ran AFTER a cycle's own dispatch + per-task postflight commits,
# consulting THAT SAME cycle's `cycle_modified_files`. This script runs strictly BEFORE the Agent
# tool dispatches of ITS OWN cycle (it only decides and prepares them), so it cannot consult a
# same-cycle `cycle_modified_files` that does not exist yet. This script therefore runs the
# checkpoint at the START of each invocation instead, consuming `cycle_modified_files` accumulated
# by the PRIOR cycle's (not-yet-built) postflight composer, then resets the field to `[]` for the
# new cycle. Read the field's own doc comment at its `//=` initialization site below for the exact
# mechanism. The checkpoint's own overlap/idempotence/fire/three-way-outcome logic is otherwise
# byte-for-byte the ported Stage MT-3 step 7 algorithm — see
# context/patterns/batch-orchestration-guardrails.md's "### The Inter-Cycle Redeploy Checkpoint"
# subsection for the full narrative (referenced here, not restated).
#
# MAX_CYCLES_MT budget guard — also re-sited to the TOP of this script (mirroring the original
# `while cycle_count < MAX_CYCLES_MT` loop CONDITION, which is checked before a loop body runs at
# all, not after): when the guard trips, this script does NO other work this invocation (no status
# refresh, no eligibility, no admission) and returns `stop` immediately.
#
# Usage:
#   orchestrate-cycle-plan.sh --session SID --state-file F [--invocation-count N]
#     [--force-phases "research,plan,implement"] [--clean] [--lit] [--compare] [--gate] [--hard]
#     [--fast]
#     [--model M] [--offload-ceiling N] [--solve-local] [--allow-self-modifying]
#     [--allow-scope-collision]
#     [--dry-run] <task_number> [<task_number> ...]
#   --state-file is always required. --session is required EXCEPT under --dry-run, where it is
#   optional: an internal, never-persisted identity is synthesized when omitted (mt_save() is
#   unconditionally a no-op under --dry-run, so the synthesized session_id's derived
#   mt_state_file path is never created).
#
# `--compare` is forwarded into `build_args` (as `--compare`, mirroring `--lit`) ONLY for an
# implement-phase candidate (`$g = "implement"`) — it is meaningless for research/plan dispatches
# and is never forwarded to them.
#
# `--gate` is forwarded into `build_args` (as `--gate`) ONLY for an implement-phase candidate
# (`$g = "implement"`), by the same guard shape as `--compare` immediately above — it is
# meaningless for research/plan dispatches and is never forwarded to them. `--gate` is ADVISORY
# ONLY: it never blocks a dispatch, never fails one, and never downgrades status.
#
# `--state-file F` is the CANONICAL specs/state.json (or a fixture copy in tests) — the same
# STATE_FILE every sibling script (orchestrate-batch-admit.sh, orchestrate-triage-classify.sh)
# reads. This script separately derives its OWN per-invocation bookkeeping file via the shared
# `runtime_mt_state_path()` resolver (scripts/lib/runtime-file-patterns.sh), at
# `<dirname F>/.orchestration/.orchestrator-multi-state-${session_id}.json` (mirroring Stage
# MT-1's own `specs/.orchestration/.orchestrator-multi-state-${session_id}.json` naming exactly
# when F is specs/state.json — relocated off the `specs/` root into `specs/.orchestration/`; see
# context/standards/orchestrator-runtime-files.md's Class Table).
# `--team`/`--team-size` are REJECTED as unrecognized flags (usage error, exit 2) — team mode is
# withdrawn; no `team` key is ever emitted on a dispatch row.
#
# Decision 2 (originating plan's Phase 5) — aux_dispatch[]: a SIBLING array, never widening
# `dispatch[]`'s own `phase` vocabulary (which stays exactly {research, plan, implement} so the
# `--phase` contract of orchestrate-cycle-postflight.sh is never touched by an aux row). Rows are
# `{task, kind, agent, model, dispatch_file, orchestrator_mode: false}` with
# `kind ∈ {drift-inspection, blocker-research, plan-revision, divergence-audit, probe,
# scribe-pass}` and a FIXED `agent` chosen by `orchestrate-build-aux-dispatch.sh`'s own emitting
# logic (`fork`, `fork`, `reviser-agent`, the task's own already-resolved `research_agents[t]`,
# `fork`, and `scribe-agent` respectively) — never resolved through `command-route-agent.sh`.
# `scribe-pass` is written by `postflight-scribe-pass.sh` (core-shipped, unguarded, called from
# BOTH task-completion paths — see that script's own header), never from WORK (k) below, and is
# cleared the moment it is read here rather than confirm-then-cleared (no escalation-cap
# machinery; see its own case arm further down). Every other kind is emitted from
# `aux_pending[task]` (written by orchestrate-cycle-postflight.sh's WORK (k) — divergence-audit
# under hard mode, drift-inspection or blocker-research under base mode) and from the
# blocker-research/drift-inspection CHAIN
# (`${TASK_DIR}/.blocker-research.json` / `.drift-inspection.json`, written by a PRIOR cycle's own
# aux dispatch once it actually runs), which take priority over a fresh `aux_pending` entry for
# the SAME task this cycle and produce a `plan-revision` row instead. Aux rows never reach
# `orchestrate-cycle-postflight.sh` and never contribute to `failed_tasks` — their only effect is
# a written file or a revised plan, which the NEXT cycle's ordinary status-derived dispatch picks
# up. Computed in the SAME shared decision section as everything else (both --dry-run and live
# render the identical choice of kind/target per task); only the dispatch-file WRITE, the
# `aux_pending`/marker-file consumption, and the two per-task escalation counters
# (`blocker_escalation_count`/`drift_inspection_count`, capped at `MAX_BLOCKER_ESCALATIONS`=2 /
# `MAX_DRIFT_INSPECTIONS`=1 per task per invocation — i.e. per `mt_state_file`, which is fresh
# every `/orchestrate` invocation, matching single-task's own "reset each invocation" caps) are
# live-only side effects.
#
# Output: a single line of compact JSON on the process's ORIGINAL stdout — fd 3 from this
# script's own perspective after its entry-point `exec 3>&1 1>&2`; a caller invoking this script
# normally (without itself touching fd 3) observes it as plain stdout, unchanged from the
# caller's point of view:
#   {cycle: int, dispatch: [{task, phase, agent, model, dispatch_file, force, focus}],
#    aux_dispatch: [{task, kind, agent, model, dispatch_file, orchestrator_mode: false}],
#    deferred: [{task, reason}], blocked: [{task, reason}], stop: null | {reason, message}}
# `model`/`dispatch_file` are `null` on every dispatch row in --dry-run mode (nothing was built),
# and are the real resolved values in the live path. `force` (Phase 7 addition of the task that
# built orchestrate-cycle-postflight.sh) is `true` only when this row's phase was popped off that
# task's own `force_phases_remaining` queue THIS cycle -- the only point in the pipeline where
# that fact is still observable, since the queue is popped before this row is built. Consumed by
# Stage MT-4's postflight call as `--force-invoked`, mirroring single-task Stage 5's own
# `force_invoked` (A2) semantics for the monotonic-max status clamp and the forced-dispatch
# artifact-round advance.
#
# Posture: every dispatch runs in the repository's single shared working tree -- no per-dispatch
# isolation row fields exist. Build contention is closed by the Mode 2 co-scheduling admission
# rule below. See the isolation-removal decision record under `specs/decisions/` for the full
# verdict.
#
# Decision (this task) — Mode 2 build-heavy co-scheduling admission: the shared bucketing loop
# (same loop as the `file_scope_collision`/`self_modifying`/`session_active` defers surfaced by
# orchestrate-batch-admit.sh above) now also enforces "never co-schedule two MEASURED-build-heavy
# implement tasks in the same cycle" — closing the one concurrency failure mode declared
# `file_scope` is structurally unable to cover (no task declares `.lake/` in its `file_scope`, so
# two source-disjoint build-heavy implement tasks previously admitted together and collided in
# one shared build directory). Implement-phase-only, same rationale as
# `task_is_build_heavy_implement()` itself: a research or plan dispatch does not build, so
# two build-heavy candidates in different phases still co-schedule freely. The verdict is no
# longer static task_type family membership alone: a `task_type` in the lean4/cslib family is
# only a CANDIDATE for build-heaviness; the actual verdict comes from that candidate's own
# recorded implement-dispatch wall-clock history (`specs/{NNN}_{SLUG}/metrics.jsonl`), aggregated
# by `max` with a minimum-sample floor before any *light* verdict is trusted, and a candidate
# with no usable measurement history conservatively defaults to *heavy* — reproducing today's
# family-list behavior byte-for-byte for every unmeasured task. See
# `scripts/lib/task-classification-lib.sh`'s own header for the full measured-signal design, the
# declined alternatives (Lake job count; `lake-build-guard.sh`'s per-build epoch pair), and the
# omission-not-zeroing constraint. The deferred second (and any later) build-heavy implement
# candidate gets its OWN `deferred[]` reason — distinct text, never the `file_scope_collision`
# string, whose payload (`collision_scope`/cross-task detail) would be empty here — phrased
# `build-heavy implement co-scheduling: candidate #<N> is already this cycle's one build-heavy
# implement dispatch (signal: <basis prose>); deferring to a later cycle`, where `<basis prose>`
# names the measured max/sample-count or the conservative-fallback reason. Emitted identically in
# --dry-run and the live path: one shared loop, one row builder for this decision, no second copy
# to keep in sync — unchanged by the signal change, since nothing about WHERE this check sits in
# the loop has moved. See the isolation-removal decision record under `specs/decisions/`'s
# "Mode 2 Ruling: an Admission Rule, Not a PATH Shim" section for the full ruling this implements.
# Deliberately NOT a PATH-shim wrapper
# around build tools — a bare build invocation from outside an orchestration (an operator's own
# shell, or a script this system does not own) still bypasses `lake-build-guard.sh`'s opt-in lock;
# that residual is named and declined in the decision record, not solved here.
#
# Exit codes:
#   0 - a plan was printed on stdout, regardless of its dispatch/deferred/blocked/stop contents
#       (verdicts are data, not errors — mirrors orchestrate-batch-admit.sh's and
#       orchestrate-triage-classify.sh's convention).
#   2 - usage error (missing/invalid flags, zero task_number arguments, a non-integer
#       task_number, an unrecognized flag including --team/--team-size, an invalid
#       --force-phases token) or environment error (jq missing, --state-file unreadable).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"
source "${SCRIPT_DIR}/lib/batch-gate-marker-lib.sh"
# Degrade-safe guarded source (context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy
# Emission Sites" subsection, Decision 1(c)): a missing lib falls back to a no-op fragment rather
# than a source-time failure.
_RR_LIB="${SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
# shellcheck source=lib/redeploy-remedy-lib.sh
[ -f "$_RR_LIB" ] && . "$_RR_LIB"
declare -F redeploy_remedy_fragment >/dev/null 2>&1 || redeploy_remedy_fragment() { printf '%s' ""; }

# ── Structural output-channel discipline (emit direction) ──────────────────────────────────────
# fd 3 is THE data channel for the rest of this script's life: it is dup'd from the original
# stdout once, here, at entry, and every subsequent stdout write (fd 1) — ours or any callee we
# invoke without an explicit capture — lands on the original stderr instead. This replaces the
# earlier per-call-site `>&2` stopgap (see the removed redirect on the skill_preflight_update
# call below) with a structural guarantee: no future addition anywhere in this file, and no
# uncaptured callee output, can leak into the plan-JSON payload, because there is no longer a
# plain stdout for it to leak into. The sole intentional write to fd 3 is the plan-JSON emit in
# emit_and_exit(). Command substitution ($(...)) is unaffected — it privately rebinds fd 1 inside
# its own subshell, so every existing `x=$(...)` capture in this script keeps working exactly as
# before this redirect. Note this governs only what this script EMITS; run_capture_stdout below
# governs what it INGESTS from its own collaborators, and is a separate, complementary mechanism.
exec 3>&1 1>&2

# ── Stream-discipline helper ────────────────────────────────────────────────────────────────────
# Every orchestrate-* helper this script shells out to contracts stdout for its JSON/NDJSON payload
# and stderr for human diagnostics. Capturing such a helper with `2>&1` folds the diagnostics into
# the payload, and the `jq` that parses it then fails (or, for the NDJSON consumers that branch on
# exit status, silently ingests a garbage row while still reporting success). This runs a helper
# with the streams kept apart: stdout lands in the caller's named variable, stderr is forwarded to
# our own stderr so nothing is lost, and the helper's exit status is preserved for the caller's
# `if`. The forwarded text is also left in CAPTURE_DIAG for failure-branch warning messages.
CAPTURE_DIAG=""
run_capture_stdout() {
  local __outvar="$1"; shift
  local __diag_file __out __rc=0
  __diag_file=$(mktemp "${TMPDIR:-/tmp}/orchestrate-capture.XXXXXX")
  __out=$("$@" 2>"$__diag_file") || __rc=$?
  CAPTURE_DIAG=$(cat "$__diag_file" 2>/dev/null || true)
  rm -f "$__diag_file"
  [ -n "$CAPTURE_DIAG" ] && printf '%s\n' "$CAPTURE_DIAG" >&2
  printf -v "$__outvar" '%s' "$__out"
  return "$__rc"
}
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
if ! . "${SCRIPT_DIR}/lib/file-scope-overlap.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/file-scope-overlap.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/deploy-baseline-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/task-lookup-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/task-lookup-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/deploy-ledger-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/deploy-ledger-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/territory-contention-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/territory-contention-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/task-classification-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/task-classification-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/dependency-liveness-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/dependency-liveness-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/redeploy-checkpoint-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/redeploy-checkpoint-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/batch-admission-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/batch-admission-lib.sh." >&2
  exit 2
fi
if ! . "${SCRIPT_DIR}/lib/transient-blocker-lib.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-cycle-plan.sh: could not source ${SCRIPT_DIR}/lib/transient-blocker-lib.sh." >&2
  exit 2
fi

MAX_INFRA_FAILURES=3
# Decision 2 (Phase 5) — aux_dispatch[] escalation caps, ported verbatim from single-task Stage
# 2/5a/6's own values; per-task per-invocation (i.e. per mt_state_file, fresh every /orchestrate
# invocation — matching single-task's own "reset each invocation" semantics).
MAX_BLOCKER_ESCALATIONS=2
MAX_DRIFT_INSPECTIONS=1
# Route-verdict `probe` move's own per-task per-invocation cap, same per-mt_state_file semantics
# as the two caps above -- see context/contracts/route-verdict.md's "Divide lineage depth"
# sibling note and the probe policy arm below.
MAX_PROBES=1
# divide route-verdict move's own lineage-depth bound -- NOT per-invocation like the three caps
# above (split_depth is a durable specs/state.json field, not an mt_state_file counter), since
# divide lineage spans arbitrarily many /orchestrate invocations. See
# context/contracts/route-verdict.md's "Divide lineage depth" subsection.
MAX_SPLIT_DEPTH=3

usage() {
  cat <<'USAGE'
Usage: orchestrate-cycle-plan.sh --session SID --state-file F [--invocation-count N]
         [--force-phases "research,plan,implement"] [--focus "<text>"] [--clean] [--lit]
         [--compare] [--gate] [--hard] [--fast] [--model M] [--offload-ceiling N]
         [--solve-local]
         [--allow-self-modifying]
         [--allow-scope-collision] [--dry-run] [--no-plan-cache] [--in-flight-tasks CSV]
         <task_number> [<task_number> ...]

--state-file is always required. --session is required EXCEPT under --dry-run, where an
internal, never-persisted identity is synthesized when omitted. --no-plan-cache disables the
in-session plan-cache replay (both the read and the write) for this invocation; every
composition re-evaluates fresh and charges normally. Intended for debugging and for this
script's own test suite's non-cache groups -- not needed in ordinary /orchestrate use.
--focus is the user's free-form "$2+" text typed after the task number(s) on the /orchestrate
command line (see commands/orchestrate.md). It is composed with any task-level
research_questions (neither silently replaces the other) and threaded into every dispatched
phase's dispatch file as a labelled "User focus:" block; a --dry-run report also surfaces it per
row so it can be checked before a live run.
--in-flight-tasks is a comma-separated list of task numbers dispatched by an EARLIER call THIS
SAME cycle (the rolling-dispatch mid-cycle re-admit call) that have not yet returned. Never
added to this call's own eligibility/admission/dispatch. It does two things, neither of which
touches admission: (1) those numbers are unioned into this call's build_contended_manifest
invocation so the V5 contention manifest still names every still-in-flight sibling, not only
this narrower call's own newly-admitted subset; (2) its presence marks this call as a re-admit
call, which the convergence guard does not count as an idle cycle when it dispatches nothing (a
sibling is still running). A re-admit call never resizes the shared cycle pool: the pool is
sized from the session's registered batch, not from this call's positional task count.
USAGE
}

# ─── Flag parsing ──────────────────────────────────────────────────────────────────────────────
session_id=""
state_file_arg=""
invocation_count_override=""
force_phases_arg=""
focus_prompt=""
clean_flag="false"
lit_flag="false"
compare_flag="false"
gate_flag="false"
hard_mode="false"
effort_flag=""
model_flag=""
offload_ceiling_flag=""
solve_local_flag="false"
allow_self_modifying="false"
allow_scope_collision="false"
dry_run="false"
no_plan_cache="false"
in_flight_tasks_arg=""
task_args=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --state-file) state_file_arg="${2:-}"; shift 2 ;;
    --invocation-count) invocation_count_override="${2:-}"; shift 2 ;;
    --force-phases) force_phases_arg="${2:-}"; shift 2 ;;
    --focus) focus_prompt="${2:-}"; shift 2 ;;
    --clean) clean_flag="true"; shift ;;
    --lit) lit_flag="true"; shift ;;
    --compare) compare_flag="true"; shift ;;
    --gate) gate_flag="true"; shift ;;
    --hard) hard_mode="true"; effort_flag="hard"; shift ;;
    --fast) effort_flag="fast"; shift ;;
    --model) model_flag="${2:-}"; shift 2 ;;
    --offload-ceiling) offload_ceiling_flag="${2:-}"; shift 2 ;;
    --solve-local) solve_local_flag="true"; shift ;;
    --allow-self-modifying) allow_self_modifying="true"; shift ;;
    --allow-scope-collision) allow_scope_collision="true"; shift ;;
    --dry-run) dry_run="true"; shift ;;
    --no-plan-cache) no_plan_cache="true"; shift ;;
    # --in-flight-tasks <csv> (NEW, rolling-dispatch mid-cycle re-admit call): OPTIONAL,
    # comma-separated non-negative integers naming task numbers dispatched by an EARLIER
    # orchestrate-cycle-plan.sh call THIS SAME cycle that have not yet returned. Absent ->
    # today's behavior exactly (no union). These task numbers are NEVER added to this call's own
    # eligibility/admission/dispatch consideration -- they are not re-evaluated, re-admitted, or
    # re-dispatched by this call at all. Their ONLY effect is at the build_contended_manifest call
    # site further below: they are UNIONED into that call's own task-number argument list, so the
    # V5 contention manifest this cycle writes still names every still-in-flight sibling's
    # declared file_scope, not only the newly-admitted subset this narrower re-admit call itself
    # processes. See build_contended_manifest's own header comment in
    # scripts/lib/territory-contention-lib.sh for why passing only the newly-admitted subset here
    # would silently strip V5 protection from an uncommitted in-flight sibling.
    --in-flight-tasks) in_flight_tasks_arg="${2:-}"; shift 2 ;;
    --in-flight-tasks=*) in_flight_tasks_arg="${1#--in-flight-tasks=}"; shift ;;
    --team|--team-size|--team=*|--team-size=*)
      echo "ERROR: orchestrate-cycle-plan.sh: --team/--team-size are withdrawn — team mode is deleted." >&2
      exit 2
      ;;
    --help|-h) usage; exit 0 ;;
    --*)
      echo "ERROR: orchestrate-cycle-plan.sh: unrecognized flag: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      task_args+=("$1")
      shift
      ;;
  esac
done

if [ -z "$state_file_arg" ]; then
  echo "ERROR: orchestrate-cycle-plan.sh: --state-file is required." >&2
  usage >&2
  exit 2
fi

# --session is required in live mode (every downstream side effect -- the lock layer, the
# session registry, dispatch bookkeeping -- is keyed on it), but is OPTIONAL under --dry-run:
# mt_save() above is unconditionally a no-op when dry_run=true, so the mt_state_file path this
# session_id derives (below) is never created regardless of its value. When --dry-run is given
# with no --session, synthesize an internal, never-persisted identity so every downstream
# session_id-keyed read still has a well-formed (if synthetic) value to work with.
if [ -z "$session_id" ]; then
  if [ "$dry_run" = "true" ]; then
    session_id="dryrun-$$-$(date +%s)"
  else
    echo "ERROR: orchestrate-cycle-plan.sh: --session is required (except under --dry-run)." >&2
    usage >&2
    exit 2
  fi
fi

if [ "${#task_args[@]}" -eq 0 ]; then
  echo "ERROR: orchestrate-cycle-plan.sh requires at least one <task_number> argument." >&2
  exit 2
fi

for arg in "${task_args[@]}"; do
  case "$arg" in
    ''|*[!0-9]*)
      echo "ERROR: orchestrate-cycle-plan.sh: '$arg' is not a non-negative integer task_number." >&2
      exit 2
      ;;
  esac
done

if [ -n "$invocation_count_override" ]; then
  case "$invocation_count_override" in
    ''|*[!0-9]*)
      echo "ERROR: orchestrate-cycle-plan.sh: '--invocation-count $invocation_count_override' is not a non-negative integer." >&2
      exit 2
      ;;
  esac
fi

# --in-flight-tasks validation: same malformed-value-is-a-hard-error shape as the comma-separated
# siblings elsewhere in this engine (--failed-tasks on orchestrate-batch-admit.sh) -- a value that
# does not match a comma-separated non-negative-integer list is a usage error, not a best-effort
# partial parse. Converted to a bash array below, after this check, for the union at the
# build_contended_manifest call site.
declare -a in_flight_tasks_arr=()
if [ -n "$in_flight_tasks_arg" ]; then
  if ! [[ "$in_flight_tasks_arg" =~ ^[0-9]+(,[0-9]+)*$ ]]; then
    echo "ERROR: orchestrate-cycle-plan.sh: '--in-flight-tasks $in_flight_tasks_arg' is not a valid comma-separated list of non-negative integers." >&2
    exit 2
  fi
  IFS=',' read -ra in_flight_tasks_arr <<< "$in_flight_tasks_arg"
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: orchestrate-cycle-plan.sh: jq is not available." >&2
  exit 2
fi

case "$state_file_arg" in
  /*) STATE_FILE="$state_file_arg" ;;
  *) STATE_FILE="$PROJECT_ROOT/$state_file_arg" ;;
esac

if [ ! -f "$STATE_FILE" ]; then
  echo "ERROR: orchestrate-cycle-plan.sh: state file not found at $STATE_FILE." >&2
  exit 2
fi

# NOTE: the per-candidate active_projects read this section used to bind once (all_projects_json)
# has moved inside scripts/lib/task-lookup-lib.sh's task_lookup_entry, which now owns both the
# active-projects lookup and the archive-fallback lookup behind lookup_project() below — the
# single-shared-library requirement (Phase 1) outweighs the one-read-instead-of-N micro-
# optimization the old inline binding bought; every lookup_project() call re-reads STATE_FILE via
# jq, same as it already did for the archive branch before this change.

# Companion read of the ARCHIVE, resolved as STATE_FILE's sibling
# (`${STATE_PATH%state.json}archive/state.json`), so a fixture state.json in a temp dir with no
# sibling archive degrades to an empty array rather than erroring.
#
# WHY THIS EXISTS: /todo moves every terminal task out of `.active_projects` and into the archive.
# An active task whose `dependencies[]` names an archived predecessor therefore had that
# dependency resolve to NOTHING — and the eligibility loop below reads an unresolvable dependency
# as "predecessor still in flight", so the task silently became permanently un-dispatchable. It
# did not even surface in `blocked[]`; it vanished from the plan, leaving only the aggregate
# `no_eligible_stuck` stop message. A COMPLETED dependency read as an UNFINISHED one purely
# because it had been archived. Both lookup_project call sites (the candidate's own status
# refresh, and dependency resolution) need the archive to see a terminal predecessor at all.
#
# Status normalization: archive membership IS terminality — /todo only ever archives
# completed/abandoned/expanded tasks, plus `orphan_archived` recovery entries it writes for
# already-finished task directories that lost their state entry. The real status is preserved
# verbatim for completed/abandoned/expanded so the eligibility loop's completed-vs-failed
# predecessor distinction still works; any other archive-only status (`orphan_archived`) maps to
# "completed", since an orphan recovery is applied to finished work and there is no in-flight
# orphan to wait on.
# Extracted to scripts/lib/task-lookup-lib.sh (sourced above) so the archive-normalization rule
# lives in exactly one place; lookup_project below is kept as a thin wrapper so no call site
# changes in this phase.
lookup_project() {
  # Usage: lookup_project <project_number> — echoes the matching record (or nothing). Thin
  # wrapper over task_lookup_entry (active projects win; the archive is consulted only when the
  # number is absent from them).
  task_lookup_entry "$1" "$STATE_FILE"
}

# build_sibling_cloud_targets <self_task> <sibling_task_number>...
#
# For every sibling task this SAME /orchestrate cycle dispatches to `implement` (excluding
# $self_t; a sibling at any other phase is skipped, since a plan's "Cloud Offload Target" field
# only exists on a plan that has already been written, and only an implement-phase dispatch
# consumes a cloud-offload advisory), resolves that sibling's directory via task_lookup_dir,
# picks its version-ordered latest plans/*.md, and invokes
# scripts/plan-cloud-target-harvest.sh on it as a subprocess -- never re-implementing
# extraction, and never itself Read/Grep-ing the plan file in this script's own turn (the
# subprocess does the one sanctioned read; see context/project/solver/domain/
# warm-queue-collection-decision.md's Context-Flatness-Constraint argument).
#
# Echoes a compact JSON array of {"task_number","repo","package","target"} objects (deduplicated,
# sorted), or the empty string when the sibling list is empty, no sibling is an implement-phase
# candidate, no sibling has a plan file yet, or no sibling plan harvests anything -- the same
# empty-value-skips-flag convention build_sibling_territory above already uses, so the caller
# skips the --sibling-cloud-targets flag entirely in every one of those cases.
#
# Deliberately separate from build_sibling_territory (Decision 5 of this task's plan): the
# cloud-offload advisory travels on its own dispatch flag rather than inside the documented
# --territory payload shape context/contracts/territory.md and its byte-identity regression
# fixture guard, so neither that function nor that payload shape is touched here.
build_sibling_cloud_targets() {
  local self_t="$1"; shift
  local -a siblings=("$@")
  [ "${#siblings[@]}" -eq 0 ] && { printf ''; return 0; }

  local harvester="${SCRIPT_DIR}/plan-cloud-target-harvest.sh"
  [ -f "$harvester" ] || { printf ''; return 0; }

  local -a rows=()
  local s sib_project sib_dir sib_plan harvested entry
  for s in "${siblings[@]}"; do
    [ "$s" = "$self_t" ] && continue
    [ "${effective_group[$s]:-}" != "implement" ] && continue
    sib_project="${project_names[$s]:-}"
    [ -z "$sib_project" ] && continue
    sib_dir="${PROJECT_ROOT}/$(task_lookup_dir "$s" "$sib_project" "$PROJECT_ROOT")"
    sib_plan=$(ls -1 "${sib_dir}/plans/"*.md 2>/dev/null | sort -V | tail -1) || sib_plan=""
    [ -z "$sib_plan" ] && continue
    harvested=$(bash "$harvester" "$sib_plan" 2>/dev/null) || harvested="[]"
    [ -z "$harvested" ] && harvested="[]"
    echo "$harvested" | jq -e 'type == "array" and length > 0' >/dev/null 2>&1 || continue
    while IFS= read -r entry; do
      [ -z "$entry" ] && continue
      rows+=("$(jq -c --argjson t "$s" '. + {task_number: $t}' <<<"$entry" 2>/dev/null)")
    done < <(echo "$harvested" | jq -c '.[]' 2>/dev/null)
  done

  [ "${#rows[@]}" -eq 0 ] && { printf ''; return 0; }
  printf '%s' "[$(IFS=,; echo "${rows[*]}")]" | jq -c 'unique'
}

# serialization_edge_auto_status_pair($status): maps a task's CURRENT state.json status to the
# "<operation> <target_status>" pair update-task-status.sh's --depends-on-add status-no-op
# restriction requires (the call must resolve to the task's own CURRENT status -- see that
# flag's own header-comment section in update-task-status.sh). This is map_status()'s case
# statement read in the OPPOSITE direction (status -> pair, rather than pair -> status), kept as
# its own small helper per this phase's own task list rather than inlined at the call site below.
# Echoes nothing (empty string) on an unrecognized or terminal-adjacent status the caller has no
# safe no-op vehicle for -- the caller treats an empty result as "skip the auto-edge add, do not
# crash the cycle over it", never a hard error.
serialization_edge_auto_status_pair() {
  local status="$1"
  case "$status" in
    not_started)  echo "preflight edge_only" ;;
    researching)  echo "preflight research" ;;
    researched)   echo "postflight research" ;;
    planning)     echo "preflight plan" ;;
    planned)      echo "postflight plan" ;;
    implementing) echo "preflight implement" ;;
    pr_ready)     echo "preflight pr_ready" ;;
    hold)         echo "preflight hold" ;;
    partial)      echo "postflight partial" ;;
    blocked)      echo "postflight blocked" ;;
    *) echo "" ;;
  esac
}

# auto_serialization_edge($rt; $ctn; $ov_path): goal (c) of the rolling-dispatch-and-shared-
# record-scope decision -- an UNORDERED in_batch file_scope_collision defer backfills a durable
# dependencies[] edge (the DEFERRED task $rt depends on the peer $ctn that stayed admitted,
# matching the existing deferral-direction convention) carrying dependency_rationale kind
# "serialization", so the pair sequences through the ordinary dependency gate on a later cycle
# instead of re-colliding every cycle. Callers guard cscope == "in_batch" and $ctn != null
# THEMSELVES before calling (this function assumes both already hold); kept as a guard at the
# call site per this phase's own task list, not duplicated here.
#
# Pre-checks specs/state.json directly (no subprocess) for an existing dependencies[] edge
# between $rt and $ctn in EITHER direction, or an existing dependency_rationale entry for $ctn on
# $rt, and SKIPS the --depends-on-add call entirely on a hit: that flag runs a mandatory
# write-time validate-state.sh --deep cycle check on every invocation, a real per-cycle cost even
# when the write itself would be a no-op (--depends-on-add's own union-merge is already
# idempotent, but the subprocess and its cycle check are not free).
#
# Non-fatal and loud: an unrecognized current status, or update-task-status.sh itself failing,
# logs a named WARNING on stderr and returns 0 without aborting the cycle -- the caller's
# defer_ledger write is unconditional and happens exactly as today regardless of this function's
# outcome; the edge add is additive to it, never a replacement.
auto_serialization_edge() {
  local rt="$1" ctn="$2" ov_path="$3"

  # Record lookups go through the canonical lookup_project() wrapper (Layer 1 above) rather than
  # a hand-rolled inline jq scan of the whole active_projects array -- see
  # lint-task-lookup-adoption.sh's own header for the narrow full-record shape it exists to
  # prevent from regrowing. Two bash-level lookups, one small jq step over their JSON output,
  # never a second scan of the whole active_projects array.
  local r_entry c_entry already_edged
  r_entry=$(lookup_project "$rt") || r_entry=""
  [ -z "$r_entry" ] && r_entry='{}'
  c_entry=$(lookup_project "$ctn") || c_entry=""
  [ -z "$c_entry" ] && c_entry='{}'
  already_edged=$(jq -n -r --argjson rt "$rt" --argjson ctn "$ctn" \
    --argjson r "$r_entry" --argjson c "$c_entry" '
    (($r.dependencies // []) | index($ctn)) != null or
    (($c.dependencies // []) | index($rt)) != null or
    (($r.dependency_rationale // {}) | has(($ctn | tostring)))
  ' 2>/dev/null) || already_edged="false"
  if [ "$already_edged" = "true" ]; then
    return 0
  fi

  # --dry-run guard (NEW): --dry-run is documented as mutating nothing (commands/orchestrate.md,
  # skill-orchestrate/SKILL.md), but until this guard existed the live arm below called
  # update-task-status.sh --depends-on-add unconditionally, writing a durable dependencies[] edge
  # to $STATE_FILE regardless of mode -- the one write in this script reachable under --dry-run.
  # Reports the edge a live run would add (both task numbers and the overlapping path) and
  # returns before ever reaching that call; the live arm and the already_edged pre-check above
  # are both left untouched.
  if [ "$dry_run" = "true" ]; then
    echo "[orchestrate] DRY-RUN-EDGE: task #$rt would be given a dependency on #$ctn under a live run (overlap at $ov_path; dependency_rationale kind \"serialization\"). No write performed under --dry-run." >&2
    return 0
  fi

  local rt_status="${current_statuses[$rt]:-}"
  local pair
  pair=$(serialization_edge_auto_status_pair "$rt_status")
  if [ -z "$pair" ]; then
    echo "[orchestrate] WARNING: auto-serialization-edge SKIPPED for task #$rt (would depend on #$ctn, overlap at $ov_path) -- unrecognized or unsupported current status '$rt_status' has no --depends-on-add status-no-op vehicle to ride." >&2
    return 0
  fi
  local op="${pair% *}" target="${pair#* }"

  local add_out add_rc=0
  # --state-file "$STATE_FILE" (Phase 2, Part 3): this run's own resolved state file, never the
  # hardcoded live default update-task-status.sh would otherwise write through -- so a run
  # pointed at a non-default --state-file (a test fixture, or any other isolated target) has its
  # auto-serialization edge land there too, not in the real specs/state.json. In ordinary
  # operation $STATE_FILE already IS the live default, so this is a no-op passthrough then.
  add_out=$(bash "$SCRIPT_DIR/update-task-status.sh" "$op" "$rt" "$target" "$session_id" --depends-on-add="[$ctn]" --state-file="$STATE_FILE" 2>&1) || add_rc=$?
  if [ "$add_rc" -ne 0 ]; then
    echo "[orchestrate] WARNING: auto-serialization-edge FAILED for task #$rt -> #$ctn (overlap at $ov_path, update-task-status.sh exit $add_rc): $add_out" >&2
    return 0
  fi

  echo "[orchestrate] AUTO-EDGE: task #$rt now depends on #$ctn (dependency_rationale kind \"serialization\"; overlap at $ov_path). Added automatically because the two tasks share an unordered in_batch file_scope collision -- an operator may remove this edge with an ordinary state.json edit if the ordering is not actually required." >&2
  return 0
}

# Force-phases: split + validate against the closed set, up front (a corrupted delegation
# context, not a user typo — mirrors single-task Stage 2b's posture exactly).
declare -a force_phases_list=()
if [ -n "$force_phases_arg" ]; then
  IFS=',' read -ra _fp_split <<< "$force_phases_arg"
  for _fp in "${_fp_split[@]}"; do
    case "$_fp" in
      research|plan|implement) force_phases_list+=("$_fp") ;;
      *)
        echo "ERROR: orchestrate-cycle-plan.sh: --force-phases contains an invalid entry '${_fp}' (expected one of: research, plan, implement)." >&2
        exit 2
        ;;
    esac
  done
fi
# Canonicalize to research < plan < implement order regardless of typed order.
canonical_force_phases_json="[]"
if [ "${#force_phases_list[@]}" -gt 0 ]; then
  canonical_force_phases_json=$(printf '%s\n' "${force_phases_list[@]}" | jq -R -s -c '
    split("\n") | map(select(length > 0)) | unique |
    (["research","plan","implement"]) as $order |
    [ $order[] as $o | select(. as $x | ($x as $_ | . as $y | [$y] | index($o))) ] as $noop | .
    ' 2>/dev/null) || canonical_force_phases_json="[]"
fi
# The jq above is intentionally simple: dedupe then reorder against the fixed canonical list.
canonical_force_phases_json=$(jq -n -c --argjson given "$(printf '%s\n' "${force_phases_list[@]:-}" | jq -R -s -c 'split("\n") | map(select(length > 0)) | unique')" '
  ["research","plan","implement"] | map(select(. as $o | $given | index($o) != null))
' 2>/dev/null) || canonical_force_phases_json="[]"

# ─── mt_state_file: derived path, in-memory representation, non-destructive defaults ───────────
mt_state_file="$(runtime_mt_state_path "$(dirname "$STATE_FILE")" "$session_id")"
mkdir -p "$(dirname "$mt_state_file")"

mt_json="{}"
if [ "$dry_run" != "true" ] && [ -f "$mt_state_file" ]; then
  mt_json=$(jq -c '.' "$mt_state_file" 2>/dev/null) || mt_json="{}"
fi

# Decision 1: the batch-wide `default_max_cycles = ntasks * 5` (capped 25) budget is RETIRED.
# `.cycle_count` below is KEPT, unchanged, for its pre-existing NON-budget role only — a
# batch-wide invocation-sequence counter used for the output `cycle` field and ledger `cycle:`
# audit stamps (`idle_overlap_ledger`, `defer_ledger`, `verify_deploy_baseline_notices`); no
# decision in this script has ever branched on it as a budget, and none does after this change.
# The work-cycle budget is a SHARED BATCH POOL: each task contributes `per_task_max_cycles` to
# `.batch_cycle_budget`, and the eligibility gate tests the SUM of `.cycle_counts` against that
# pool rather than any single task's own count. `.cycle_counts` stays per-task because the charge
# site, the ledgers and the output all attribute spend per task; only the GATE is pooled.
per_task_max_cycles=5
[ "$hard_mode" = "true" ] && per_task_max_cycles=13

mt_json=$(jq -c \
  --arg sid "$session_id" \
  --argjson tasks "$(printf '%s\n' "${task_args[@]}" | jq -R -s -c 'split("\n") | map(select(length > 0) | tonumber)')" \
  '
  .session_id //= $sid
  | .task_numbers //= $tasks
  | .cycle_counts //= {}
  | .max_cycles_per_task //= {}
  | .cycle_count //= 0
  | .failed_tasks //= []
  | .failed_tasks_cause //= {}
  | .completed_tasks //= []
  | .current_statuses //= {}
  | .task_summaries //= {}
  | .task_dirs //= {}
  | .research_agents //= {}
  | .implement_agents //= {}
  | .descriptions //= {}
  | .infra_failures //= {}
  | .dispatch_start_ts //= {}
  | .dispatch_seq_counter //= 0
  | .dispatch_seq //= {}
  | .deferred_self_modifying //= []
  | .deferred_deploy_checkpoint //= []
  | .deployed_critical_paths //= []
  | .redeploy_skip_notices //= []
  | .consecutive_no_dispatch_cycles //= 0
  | .remedy_cycles_since_dispatch //= 0
  | .verify_deploy_baseline_notices //= []
  | .post_deploy_reconcile_notices //= []
  | .defer_ledger //= []
  | .detected_defects //= []
  | .held_on_condition_notices //= []
  | .forward_progress_violated //= false
  | .idle_overlap_ledger //= []
  | .absent_scope_ledger //= []
  | .cross_session_hazard_ledger //= []
  | .dirty_scope_ledger //= []
  | .open_offload_runs //= []
  | .unrecognized_defer_reason_ledger //= []
  | .cycle_modified_files //= []
  | .invocation_modified_files //= {}
  | .force_phases_remaining //= {}
  | .forced_round_seeded //= {}
  | .aux_pending //= {}
  | .blocker_escalation_count //= {}
  | .drift_inspection_count //= {}
  | .probe_count //= {}
  | .plan_cache //= null
  | .last_dispatch_hash //= {}
  | .last_dispatch_phase //= {}
  | .identical_dispatch_streak //= {}
  | .identical_dispatch_halted //= []
  | .last_dispatch_phases_completed //= {}
  | .route_verdicts //= []
  ' <<<"$mt_json")

# ─── Item (b): in-session plan cache — replay check (must run before ANY composition side ────
# effect: the seed/eligibility pass, the first mt_save below, any budget increment, any loop-guard
# flush). `plan_cache` is `{dispatch_seq_counter: int, force_phases: array, plan: <plan object>}`
# or `null`, written by emit_and_exit() below ONLY when a composition actually built >=1 REAL
# dispatch row (i.e. actually charged a task's budget -- an aux-only composition never writes
# this cache; see the write site's own comment for why). If the CURRENT `dispatch_seq_counter`
# (read fresh from mt_json, before this composition touches anything) still equals the value the
# cache was written at, AND this invocation's canonicalized `--force-phases` value (computed
# above, before this check, from the CLI) still equals the one the cache was built with, then
# NOTHING has been dispatched since that composition AND the human has not issued a differing
# override — no postflight ever ran to consume it and advance the counter
# (orchestrate-cycle-postflight.sh clears plan_cache unconditionally on any postflight outcome,
# so a run that reached postflight can never replay a stale plan). Replay the cached plan verbatim
# to fd 3 and exit 0 without composing, without touching cycle_counts, and without flushing the
# durable loop-guard file — this invocation costs nothing. A genuine cycle (one where something
# WAS consumed since, OR --force-phases now differs) always falls through to the real composition
# below and charges exactly one, as before. A PRE-EXISTING cache entry written before this
# force-phases key existed has no `.plan_cache.force_phases` key at all, which reads as JSON
# `null` here -- `null` never equals a canonicalized array (even the empty-array "no forcing flag
# given" case), so a missing key is always treated as a non-match (fall through and recompose),
# never as an error and never as a false match. Skipped entirely under --dry-run (mt_json is
# always freshly "{}" there, by construction above) and under the --no-plan-cache escape hatch.
if [ "$dry_run" != "true" ] && [ "$no_plan_cache" != "true" ]; then
  plan_cache_present=$(echo "$mt_json" | jq -r '.plan_cache != null')
  if [ "$plan_cache_present" = "true" ]; then
    plan_cache_seq=$(echo "$mt_json" | jq -r '.plan_cache.dispatch_seq_counter')
    current_seq=$(echo "$mt_json" | jq -r '.dispatch_seq_counter // 0')
    plan_cache_force_phases_match=$(echo "$mt_json" | jq -r --argjson fp "$canonical_force_phases_json" '(.plan_cache.force_phases == $fp)')
    if [ "$plan_cache_seq" = "$current_seq" ] && [ "$plan_cache_force_phases_match" = "true" ]; then
      cached_plan=$(echo "$mt_json" | jq -c '.plan_cache.plan')
      echo "[orchestrate] PLAN CACHE REPLAY: dispatch_seq_counter=${current_seq} unchanged since the last composition that built it, and --force-phases matches the cached composition's value -- nothing was dispatched (no postflight ran to consume it and advance the counter) and no override invalidates it, so this composition is replayed verbatim from cache. No cycle is charged and the durable loop-guard file is not flushed." >&2
      printf '%s\n' "$cached_plan" >&3
      exit 0
    fi
  fi
fi

mt_save() {
  [ "$dry_run" = "true" ] && return 0
  printf '%s\n' "$mt_json" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
}
mt_get() {
  local argc="$#"
  local filter="${!argc}"
  echo "$mt_json" | jq -r "${@:1:$((argc-1))}" "$filter"
}
mt_get_json() {
  local argc="$#"
  local filter="${!argc}"
  echo "$mt_json" | jq -c "${@:1:$((argc-1))}" "$filter"
}
# mt_set [jq-flag-args...] <filter> — the LAST argument is always the jq filter; every argument
# before it is passed through to jq verbatim (--arg/--argjson pairs). Mirrors every other script
# in this codebase's `jq ... > tmp && mv tmp file` idiom, just against an in-memory variable
# instead of a file (mt_save is what actually persists it, and is a no-op under --dry-run).
mt_set() {
  local argc="$#"
  local filter="${!argc}"
  mt_json=$(echo "$mt_json" | jq -c "${@:1:$((argc-1))}" "$filter")
}

mt_save

# Re-derive every task's max_cycles FRESH this invocation from the CURRENT --hard flag (never
# `//=` — a task must not stay pinned to whichever effort mode first saw it; mirrors single-task
# Stage 2's own non-persisted MAX_CYCLES computation).
for _mt_t in "${task_args[@]}"; do
  mt_set --arg t "$_mt_t" --argjson m "$per_task_max_cycles" '.max_cycles_per_task[$t] = $m'
done
mt_save

# ── INVARIANT: the shared work-cycle pool is sized by the REGISTERED BATCH, never by one call ──
# Every task in the batch CONTRIBUTES per_task_max_cycles to one pool that all of them draw
# from, so a 2-task batch has 10 and a 3-task batch 15 (26 and 39 under --hard). The gate in
# (c) Eligibility below tests the pool, not any single task's own count, which is what lets one
# task spend more than its own contribution when a sibling needs fewer. MAX_TASKS bounds the
# pool by construction.
#
#   batch_cycle_budget = batch_width * per_task_max_cycles
#
#   - batch_width is the length of the PERSISTED `.task_numbers` (seeded once, by the `//=`
#     merge above, from the session's first call -- which always carries the whole batch
#     positionally). It is NEVER `${#task_args[@]}`. A rolling-dispatch re-admit call is
#     narrower than the batch BY DESIGN: it passes only the newly-eligible task(s) positionally
#     and every still-in-flight sibling via --in-flight-tasks, while `.cycle_counts` keeps
#     accumulating across the whole batch. Sizing the pool from that call's own positional
#     count shrinks the budget underneath spend that was charged against the full width, and
#     the eligibility gate then reports MAX_CYCLES with tasks still undispatched.
#   - per_task_max_cycles is re-derived FRESH every invocation from the CURRENT --hard flag.
#     That is why the write below is unconditional and never `//=`: a conditional write would
#     make the width immune to a narrowed call only by also freezing the effort-mode
#     re-derivation.
#
# DO NOT "simplify" batch_width back to a positional count, and do not make the write
# conditional. Both halves are pinned by this script's test suite: the group titled
# "shared pool width is the registered batch, never one call's positional count" fails on
# either change.
#
# Under --dry-run `mt_json` starts empty on every call, so the merge above seeds
# `.task_numbers` from this call's own positional set and batch_width equals the positional
# count -- a preview is always sized by what it was asked to preview.
batch_width=$(mt_get '.task_numbers | length' 2>/dev/null) || batch_width=""
case "$batch_width" in
  ''|*[!0-9]*|0)
    # Not a reachable state through the merge above (it seeds a non-empty array on first
    # contact); reaching here means the multi-state file was hand-edited or corrupted. A zero
    # pool would block every candidate on its first eligibility check, so size this one call by
    # its own positional count and say so loudly rather than stop the run on a malformed field.
    echo "[orchestrate] WARNING: persisted .task_numbers in the multi-state file is empty or unreadable; sizing the shared cycle pool from this call's ${#task_args[@]} positional task(s) instead. The pool may be UNDERSIZED for the real batch -- inspect $mt_state_file." >&2
    batch_width=${#task_args[@]}
    ;;
esac
batch_cycle_budget=$(( batch_width * per_task_max_cycles ))
mt_set --argjson b "$batch_cycle_budget" '.batch_cycle_budget = $b'
mt_save

# Out-of-batch membership WARNING (non-fatal; changes neither the budget nor admission): every
# positional and every --in-flight-tasks number is expected to be a member of the registered
# batch. One that is not means a caller is driving this session's multi-state file with a task
# the batch never registered -- its work cycles will be charged against a pool that was never
# widened for it. The pool stays at the registered width regardless; the remedy is a fresh
# /orchestrate invocation that names the task, never a wider call into this session.
_bw_registered_json=$(mt_get_json '.task_numbers // []')
_bw_strays=$(printf '%s\n' "${task_args[@]}" "${in_flight_tasks_arr[@]}" \
  | jq -R 'select(length > 0) | tonumber' \
  | jq -s -r --argjson reg "$_bw_registered_json" '[.[] | select(. as $n | ($reg | index($n)) == null)] | unique | map("#" + tostring) | join(", ")' 2>/dev/null) || _bw_strays=""
if [ -n "$_bw_strays" ]; then
  echo "[orchestrate] WARNING: task(s) $_bw_strays not in this session's registered batch (.task_numbers = $(echo "$_bw_registered_json" | jq -c '.')); the shared cycle pool stays at ${batch_cycle_budget} (${batch_width} registered task(s) x ${per_task_max_cycles}) and is NOT widened for them. Re-invoke /orchestrate naming every task to give each its own contribution." >&2
fi

cycle_count=$(mt_get '.cycle_count')

stop_reason=""
stop_message=""
declare -a out_dispatch_rows=()   # each element: a compact JSON object
declare -a out_aux_dispatch_rows=()
declare -a out_deferred_rows=()
declare -a out_blocked_rows=()

emit_and_exit() {
  local cycle_val="$1"
  local dispatch_json aux_dispatch_json deferred_json blocked_json stop_json
  if [ "${#out_dispatch_rows[@]}" -gt 0 ]; then
    dispatch_json="[$(IFS=,; echo "${out_dispatch_rows[*]}")]"
  else
    dispatch_json="[]"
  fi
  if [ "${#out_aux_dispatch_rows[@]}" -gt 0 ]; then
    aux_dispatch_json="[$(IFS=,; echo "${out_aux_dispatch_rows[*]}")]"
  else
    aux_dispatch_json="[]"
  fi
  if [ "${#out_deferred_rows[@]}" -gt 0 ]; then
    deferred_json="[$(IFS=,; echo "${out_deferred_rows[*]}")]"
  else
    deferred_json="[]"
  fi
  if [ "${#out_blocked_rows[@]}" -gt 0 ]; then
    blocked_json="[$(IFS=,; echo "${out_blocked_rows[*]}")]"
  else
    blocked_json="[]"
  fi
  if [ -n "$stop_reason" ]; then
    stop_json=$(jq -n -c --arg r "$stop_reason" --arg m "$stop_message" '{reason: $r, message: $m}')
  else
    stop_json="null"
  fi
  local plan_json dirty_warning_json
  dirty_warning_json="${invocation_dirty_warning:-}"
  if [ -z "$dirty_warning_json" ] || ! printf '%s' "$dirty_warning_json" | jq -e '.' >/dev/null 2>&1; then
    dirty_warning_json="null"
  fi
  # The dispatch rows and the dirty-tree warning arrive on stdin (slurped, in that order), never
  # as arguments: the warning grows with the number of dirty paths (and a --dry-run row embeds
  # it), and a single argument over the kernel's per-string limit (128 KiB on Linux) makes the
  # exec itself fail.
  plan_json=$(printf '%s\n%s\n' "$dispatch_json" "$dirty_warning_json" | jq -c -s \
    --argjson cycle "$cycle_val" \
    --argjson aux_dispatch "$aux_dispatch_json" \
    --argjson deferred "$deferred_json" --argjson blocked "$blocked_json" --argjson stop "$stop_json" \
    '{cycle: $cycle, dispatch: .[0], aux_dispatch: $aux_dispatch, deferred: $deferred, blocked: $blocked, stop: $stop, dirty_tree_warning: .[1]}')

  # Item (b): write plan_cache ONLY when this composition actually built >=1 REAL dispatch row
  # (i.e. actually charged a task's per-task budget) -- a no-dispatch composition already
  # charges nothing and MUST stay uncached, so it always re-evaluates fresh next time (state may
  # have changed even though nothing was dispatched). THIS GUARD DELIBERATELY EXCLUDES an
  # aux-only composition (>=1 aux_dispatch row, zero dispatch rows): an aux dispatch structurally
  # never runs orchestrate-cycle-postflight.sh (the sole `del(.plan_cache)` site -- see this
  # script's own header field-list comment above), so a cache entry written for an aux-only
  # composition could never be cleared and would become replayable indefinitely. This closes
  # that defect at the root, for ANY invocation difference, not only a --force-phases mismatch
  # (see Decision (D3) immediately below for the defense-in-depth half of that same fix). Keyed
  # by dispatch_seq_counter's value AFTER this composition (every row-charging site above
  # already minted/advanced it), so a subsequent invocation's pre-composition read of the SAME
  # still-unchanged value, AND a matching canonicalized forced-phases value, is proof nothing was
  # dispatched since -- see the replay check near the top of this script for the read side.
  #
  # Decision (D3), Phase 1 (--focus) -- AMENDED by Part B's force-phases fix, not contradicted:
  # --focus stays OUT of the cache key for the original reason D3 gave (it is parsed once, into
  # the read-only $focus_prompt variable, fixed for the whole invocation, so a cache replay can
  # only ever replay the same composition, built with the same focus value, it was originally
  # cached with). `--force-phases` is different and goes IN the key: it is the human's
  # documented override lever (see commands/orchestrate.md), and a replay that ignores a changed
  # --force-phases value silently defeats that lever -- the live defect this phase fixes (a
  # cached "needs human" blocked row kept replaying across a --force-phases re-invocation that
  # should have broken out of it). The write guard above already closes the whole defect class
  # at the root (no aux-only cache entry is ever written), so this key component is defense in
  # depth: it guarantees ACCEPTANCE (a) literally even if some future change reintroduces another
  # cache-writing path that does not route through this exact guard.
  if [ "$dry_run" != "true" ] && [ "$no_plan_cache" != "true" ] && \
     [ "${#out_dispatch_rows[@]}" -gt 0 ]; then
    # Not mt_set: the plan carries the dirty-tree warning, so it is slurped from stdin beside
    # the state object instead of riding an argument past the kernel's per-string limit.
    mt_json=$(printf '%s\n%s\n' "$mt_json" "$plan_json" | jq -c -s --argjson fp "$canonical_force_phases_json" \
      '.[1] as $plan | .[0] | .plan_cache = {dispatch_seq_counter: (.dispatch_seq_counter // 0), force_phases: $fp, plan: $plan}')
    mt_save
  fi

  printf '%s\n' "$plan_json" >&3
  # --dry-run human table (STDERR only — stdout stays pure, single-line JSON in both modes, per
  # this script's own Output contract). Rendered by reading back plan_json ALONE: no second
  # computation, no independent formatting of any decision (Phase 6's mandate) — every line below
  # is a `jq -r` projection of the exact object just printed to stdout.
  if [ "$dry_run" = "true" ]; then
    {
      echo "=== /orchestrate --dry-run cycle plan ==="
      echo ""
      echo "-- Dispatch --"
      if [ "$(echo "$plan_json" | jq '.dispatch | length')" -eq 0 ]; then
        echo "0 dispatched."
      else
        echo "$plan_json" | jq -r '.dispatch[] | "#\(.task)  phase=\(.phase)  agent=\(.agent)\(if .focus == "" then "" else "  focus=\(.focus)" end)"'
      fi
      echo ""
      echo "-- Aux Dispatch --"
      if [ "$(echo "$plan_json" | jq '.aux_dispatch | length')" -eq 0 ]; then
        echo "0 aux-dispatched."
      else
        echo "$plan_json" | jq -r '.aux_dispatch[] | "#\(.task)  kind=\(.kind)  agent=\(.agent)"'
      fi
      echo ""
      echo "-- Deferred --"
      if [ "$(echo "$plan_json" | jq '.deferred | length')" -eq 0 ]; then
        echo "0 deferred."
      else
        echo "$plan_json" | jq -r '.deferred[] | "#\(.task)  reason: \(.reason)"'
      fi
      echo ""
      echo "-- Blocked --"
      if [ "$(echo "$plan_json" | jq '.blocked | length')" -eq 0 ]; then
        echo "0 blocked."
      else
        echo "$plan_json" | jq -r '.blocked[] | "#\(.task)  reason: \(.reason)"'
      fi
      echo ""
      echo "-- Stop --"
      echo "$plan_json" | jq -r 'if .stop == null then "(none — this cycle would proceed)" else "\(.stop.reason): \(.stop.message)" end'
    } >&2
  fi
  exit 0
}

# ─── Admission: integration branch, primary-tree dirt, isolation mode ──────────────────────────
# Runs once per composition, after the plan-cache replay above (a replay re-emits a plan that
# was itself admitted) and BEFORE orchestrate_cycle_plan_main below, whose first act is the
# inter-cycle redeploy checkpoint -- so a refused invocation never reaches deploy-headless.sh, a
# lock acquisition, or a dispatch composition. The predicate, both declaration readers and the
# batch-record writer live in lib/batch-admission-lib.sh; see
# context/standards/repo-level-declarations.md's `integration_branch` and `worktree_isolation`
# sections for what is refused and why. A refusal leaves through the ordinary `stop` object: no
# dispatch row is built, so emit_and_exit writes no plan cache and a re-run re-evaluates. On
# admit the library writes the one batch record this invocation gets (its existence is what
# makes every later cycle skip the dirty-tree test); under --dry-run the verdict is still
# evaluated and reported but nothing is written. A project root that is not a git work tree
# skips silently. Diagnostics go to stderr only -- the library writes nothing to stdout, and the
# JSON channel on fd 3 is reached only through emit_and_exit.
# invocation_dirty_warning: the compact-JSON dirty-tree warning object (or "" for none),
# captured once here and threaded, unmodified, into EVERY dispatch row's `--dirty-warning` flag
# below (both the live build_args block and the --dry-run row builder) and into plan_json's own
# additive `dirty_tree_warning` key -- see Decisions D2: this is the SAME first-cycle-computed
# (or later-cycle-replayed) object `batch_admission_evaluate` returns, never re-derived here.
# DIRTY_WARNING_INLINE_MAX: the largest warning (in characters) the live build_args block still
# passes inline as `--dirty-warning`; a larger one goes through `--dirty-warning-file`, because
# the kernel caps a single argument string at 128 KiB on Linux. Set well under that cap so a
# multi-byte path name cannot push the byte length over it.
DIRTY_WARNING_INLINE_MAX=32768
invocation_dirty_warning=""
cycle_plan_admission() {
  local tasks_json
  tasks_json="$(printf '%s\n' "${task_args[@]}" | jq -R -s -c 'split("\n") | map(select(length > 0) | tonumber)' 2>/dev/null)" || tasks_json="[]"
  batch_admission_evaluate "$PROJECT_ROOT" "$(dirname "$STATE_FILE")" "$session_id" "$dry_run" \
    "$tasks_json" ""
  if [ "$BATCH_ADMISSION_VERDICT" = "refuse" ]; then
    echo "[orchestrate] ADMISSION REFUSED (${BATCH_ADMISSION_REASON}): ${BATCH_ADMISSION_MESSAGE}" >&2
    stop_reason="$BATCH_ADMISSION_REASON"
    stop_message="$BATCH_ADMISSION_MESSAGE"
    emit_and_exit "$cycle_count"
  fi
  invocation_dirty_warning="${BATCH_ADMISSION_DIRTY_WARNING:-}"
  if [ -n "$invocation_dirty_warning" ]; then
    batch_admission_dirty_warning_render "$invocation_dirty_warning" operator >&2
  fi
  return 0
}
cycle_plan_admission

# ─── Quota-exhausted whole-run stop ─────────────────────────────────────────────────────────────
# Consumed from mt_state_file's `quota_halt` marker (written by orchestrate-cycle-postflight.sh's
# QUOTA_EXHAUSTED classification arm) at the earliest point a cycle can halt -- immediately after
# cycle_plan_admission and its plan-cache replay above, strictly BEFORE
# orchestrate_cycle_plan_main (the inter-cycle redeploy checkpoint, lock acquisition, and dispatch
# composition all live inside that function). A usage limit binds account-wide for the rest of
# the session regardless of which task hits it next, so this halts the WHOLE run immediately
# rather than consuming the per-occurrence MAX_INFRA_FAILURES budget (see this task's own
# Decisions record). Builds no dispatch row, so emit_and_exit's plan-cache write guard
# (`"${#out_dispatch_rows[@]}" -gt 0`) stays false here -- a re-invocation always re-evaluates
# from fresh state rather than replaying the stop.
quota_halt_marker="$(mt_get_json '.quota_halt // null')"
if [ "$quota_halt_marker" != "null" ] && [ -n "$quota_halt_marker" ]; then
  quota_reset_hint="$(echo "$quota_halt_marker" | jq -r '.reset_hint // ""' 2>/dev/null)" || quota_reset_hint=""
  quota_model="$(echo "$quota_halt_marker" | jq -r '.model // ""' 2>/dev/null)" || quota_model=""
  quota_alternatives="$(echo "$quota_halt_marker" | jq -r '.alternatives // ""' 2>/dev/null)" || quota_alternatives=""
  # Resume-line composition: degrades gracefully to a marker-less-field wording for any absent
  # sub-field rather than printing an empty hint -- the marker's own fields are a best-effort
  # narrated capture (same judgment class as --transport-error), not guaranteed populated.
  quota_resume_line="Usage-limit/quota wall reached"
  if [ -n "$quota_model" ]; then
    quota_resume_line="${quota_resume_line} on model '${quota_model}'"
  fi
  quota_resume_line="${quota_resume_line}."
  if [ -n "$quota_reset_hint" ]; then
    quota_resume_line="${quota_resume_line} Resets: ${quota_reset_hint}."
  fi
  if [ -n "$quota_alternatives" ]; then
    quota_resume_line="${quota_resume_line} Model alternatives: ${quota_alternatives}."
  fi
  quota_resume_line="${quota_resume_line} Resume with /orchestrate once the limit resets, or retry now with --haiku/--sonnet/--opus/--fable (or --fast) to pick a different model."
  echo "[orchestrate] QUOTA EXHAUSTED: ${quota_resume_line}" >&2
  stop_reason="quota_exhausted"
  stop_message="$quota_resume_line"
  emit_and_exit "$cycle_count"
fi

# SELF-OVERWRITE HAZARD wrap starts here (see the file header's own "SELF-OVERWRITE HAZARD"
# paragraph): everything from this point through true EOF is inside orchestrate_cycle_plan_main,
# so the Inter-Cycle Redeploy Checkpoint's own deploy-headless.sh call below (which can regenerate
# this very file's deployed copy) cannot invalidate bash's read of any statement that runs after
# it. Deliberately NOT re-indented -- the wrapped body's heredocs must not gain leading
# whitespace, the diff must stay reviewable as this comment plus the brace/invocation lines added
# at the two ends, and git blame continuity matters for this ~1,700-line region. This differs in
# cosmetics, not in mechanism, from deploy-headless.sh's own originally-authored indented main().
orchestrate_cycle_plan_main() {

# ── (k, part 1) Budget guard — not a single whole-invocation check here. The shared batch pool
# (`.batch_cycle_budget` vs. the SUM of `.cycle_counts`) is checked per candidate inside (c)
# Eligibility below; because the pool is batch-wide, exhausting it excludes every candidate in the
# same cycle. The WHOLE-batch `stop_reason="max_cycles"` outcome is derived by the "No-eligible
# circuit breaker" section further down, which fires it only when EVERY non-terminal task was
# excluded specifically for budget exhaustion this cycle — a batch of one reduces to a pool of
# `per_task_max_cycles`, i.e. exactly a whole-invocation stop.

# ── (k, part 2) Inter-cycle redeploy checkpoint — consumes the PRIOR cycle's cycle_modified_files
# (see the header note on re-siting). orchestrate-cycle-postflight.sh DOES populate
# cycle_modified_files (the composer landed); this checkpoint is live, not a no-op. ─────────────
#
# Firing this checkpoint once per batch, earlier in the cycle (ahead of Move 3's per-task
# postflight sweep) instead of here, was evaluated and intentionally not built -- see
# context/patterns/batch-orchestration-guardrails.md's "A Pre-Postflight-Sweep Deploy Trigger:
# Evaluated, Intentionally Not Built" subsection for the full reasoning.
#
# Durable redeploy ledger: before the first expensive call below, this checkpoint now consults a
# cross-invocation ledger (lib/deploy-ledger-lib.sh, specs/.orchestrator-deploy-ledger.json by
# default) and can skip the whole deploy+verify body on positive evidence -- a hash skip for the
# ordinary unchanged-content case, or an attributed-recency skip for a task whose own file_scope
# is the orchestrator source store (the hash always changes for that class, by construction). See
# context/patterns/batch-orchestration-guardrails.md's "Durable redeploy ledger" paragraph for the
# full contract; `deployed_critical_paths` below keeps its own, narrower within-invocation role
# unchanged.
#
# Failure contract (the same three-branch (a)/(b)/(c) contract
# context/patterns/batch-orchestration-guardrails.md's "### The Inter-Cycle Redeploy Checkpoint"
# subsection documents, and command-gate-out.sh's rc==6 handler already implements, EXTENDED by
# the confirmation/attribution filters below):
#   (a) deploy-headless.sh exit 1 or 2 (the deploy did not land) -- unconditional defer, no
#       baseline consultation. Exit 3 is deliberately EXCLUDED from this branch: it means the
#       deploy LANDED but inline verification reported failures, which belongs to the
#       baseline-relative comparison below, not here.
#   (b)/(c) deploy landed (exit 0 or 3) -- compare pre/post verify-deploy.sh --findings snapshots
#       (via lib/deploy-baseline-lib.sh, which also folds a verify-deploy.sh exit 2 into the
#       single FINDING gate0 [SENTINEL] line per the documented exit-2 resolution rule). A
#       candidate new finding (present post, absent pre) is then passed through TWO additive
#       filters, in order, before it is allowed to defer anything:
#         1. CONFIRMATION (deploy_baseline_confirm_new_findings): re-run verify-deploy.sh once
#            more, on a now-settled machine, and keep only candidate findings that REPRODUCE. A
#            candidate that does not reproduce was flaky -- most concretely, a load-sensitive
#            test flaking under the load THIS checkpoint's own full deploy + full verify just
#            generated (see lib/deploy-baseline-lib.sh's load-sensitivity note) -- and is dropped.
#         2. ATTRIBUTION (deploy_baseline_unattributable_findings): of the confirmed findings,
#            drop any that POSITIVELY name an identifier absent from this batch's own
#            `cycle_modified_files` -- i.e. a red gate this batch could not have caused. This is
#            the SAME "pre-existing, unrelated red gate must not defer the batch" philosophy
#            branch (c) already embodies, extended from *temporally* pre-existing (branch (c)'s
#            original scope: identical in both snapshots) to *causally* unattributable (a NEW
#            finding this batch still did not cause). Fail-safe direction: a finding naming no
#            identifier at all is NEVER dropped by this filter and stays blocking.
#       Only findings surviving BOTH filters ("blocking") defer (b), naming themselves in the
#       stderr warning and the defer_ledger detail (Defect B). An empty blocking set -- whether
#       because new_findings was empty outright (original branch (c)) or because every candidate
#       was shown flaky/unrelated (the new filtered sub-branch) -- proceeds loudly with a
#       recorded verify_deploy_baseline_notices entry; the notice's own fields distinguish the
#       two cases (see the `filtered` marker below) so they are never confused with each other.
#
# Post-deploy reconcile accumulator: initialized unconditionally here, BEFORE the checkpoint
# body below (including its ledger-skip and dry-run paths), so it is always defined when the
# post-checkpoint reconcile loop near the bottom of this block reads it. It is populated (set to
# deploy_pending_tasks_json, computed below) ONLY inside the three clean-success branches that
# also append to .deployed_critical_paths -- never on branch (a) (deploy-headless.sh did not
# land) or branch (b) (confirmed, attributable blocking findings). See the reconcile loop's own
# header comment after this checkpoint's closing `fi` for why this promotes deploy-unblocked
# tasks within the SAME cycle instead of leaving them for a second, wastefully-identical dispatch.
post_deploy_reconcile_json='[]'
CRITICAL_PATHS_FILE="$SCRIPT_DIR/../context/reference/orchestrator-critical-paths.json"
cycle_modified_files_json=$(mt_get_json '.cycle_modified_files')
if [ "$cycle_modified_files_json" != "[]" ] && [ "$cycle_modified_files_json" != "null" ] && [ -f "$CRITICAL_PATHS_FILE" ]; then
  critical_expanded_json=$(jq -c '
    (.scope_roots // []) as $roots | (.critical_paths // []) as $paths |
    [ $roots[] as $r | $paths[] as $p | {path: ($r + "/" + $p.path), label: $p.label} ]
  ' "$CRITICAL_PATHS_FILE" 2>/dev/null) || critical_expanded_json='[]'
  deployed_json=$(mt_get_json '.deployed_critical_paths')
  matched_json=$(jq -n -c --argjson crit "$critical_expanded_json" --argjson mods "$cycle_modified_files_json" \
    --argjson deployed "$deployed_json" "$FILE_SCOPE_OVERLAP_JQ_DEFS"'
    [ $crit[] | select(.path as $cp | ($deployed | index($cp)) == null) |
      select(scopes_overlap_first([.path]; $mods) != null) ] | unique_by(.path)
  ' 2>/dev/null) || matched_json='[]'
  matched_count=$(echo "$matched_json" | jq 'length')

  # deploy_pending override (Decision 5) — HOISTED out of the `matched_count -gt 0` branch below
  # and computed unconditionally here, before that branch decision, so its own reach is NOT
  # bounded by the narrow orchestrator-critical-paths.json allowlist matched_count measures.
  # Before this hoist, a `meta` task whose modified_files touched some OTHER file under
  # agent-system/extensions/** (i.e. postflight's completion-deploy gate already refused it and
  # annotated its own .return-meta.json with deploy_pending:true — see
  # orchestrate-cycle-postflight.sh's WORK (f)) never reached this override at all unless it ALSO
  # happened to touch a curated critical path, leaving the D6 residual this hoist retires. Any
  # batch task whose OWN .return-meta.json carries deploy_pending:true still forces the ledger
  # decision to `run` exactly as before (see deploy_ledger_decide below); the only change is that
  # this signal is no longer gated behind matched_count.
  deploy_pending_any="false"
  deploy_pending_tasks_json="[]"
  # Per-task modified_files, keyed by task number (as a string key -- jq object keys are always
  # strings). Captured HERE, in this already-existing per-task `_dp_meta` resolution loop,
  # rather than re-deriving the directory lookup later -- consumed by the self-attribution
  # screen in branch (c) below (search "SELF-ATTRIBUTION SCREEN"), which needs each deploy-
  # pending task's OWN modified_files to screen that task's own post-redeploy findings.
  deploy_pending_modified_files_json="{}"
  for _dp_t in $(mt_get_json '.task_numbers' | jq -r '.[]' 2>/dev/null || true); do
    _dp_entry="$(lookup_project "$_dp_t" 2>/dev/null || true)"
    if [ -n "$_dp_entry" ] && [ "$_dp_entry" != "null" ]; then
      _dp_pname="$(echo "$_dp_entry" | jq -r '.project_name // ""' 2>/dev/null || true)"
      if [ -n "$_dp_pname" ]; then
        _dp_dir="${PROJECT_ROOT}/$(task_lookup_dir "$_dp_t" "$_dp_pname" "$PROJECT_ROOT")"
        _dp_meta="${_dp_dir}/.return-meta.json"
        if [ -f "$_dp_meta" ]; then
          _dp_flag="$(jq -r '.deploy_pending // false' "$_dp_meta" 2>/dev/null || true)"
          if [ "$_dp_flag" = "true" ]; then
            deploy_pending_any="true"
            deploy_pending_tasks_json="$(jq -n -c --argjson prev "$deploy_pending_tasks_json" --argjson t "$_dp_t" '$prev + [$t]')"
            _dp_mf="$(jq -c '.modified_files // []' "$_dp_meta" 2>/dev/null || echo '[]')"
            deploy_pending_modified_files_json="$(jq -n -c --argjson prev "$deploy_pending_modified_files_json" --arg t "$_dp_t" --argjson mf "$_dp_mf" '$prev + {($t): $mf}')"
          fi
        fi
      fi
    fi
  done

  # ── Widened trigger predicate (this task's core change): the deploy body is now reachable via
  # EITHER matched_count -gt 0 (the pre-existing curated-allowlist match) OR deploy_pending_any
  # (a batch task's own postflight completion-deploy gate refusal, independent of the allowlist).
  # `dry_run != true` is preserved unchanged on both arms.
  #
  # CONCURRENCY POSTURE (recorded here per this task's plan -- see also
  # context/patterns/batch-orchestration-guardrails.md's "### The Postflight Completion-Deploy
  # Gate" subsection): this checkpoint, not per-task postflight, is deliberately where a
  # deploy_pending-driven redeploy fires. orchestrate-cycle-postflight.sh's own `implemented)` arm
  # never triggers a redeploy itself (see that script's own no-retry comment) precisely BECAUSE
  # SKILL.md's Move 2 issues every dispatch[] row's Agent call in ONE message (genuinely
  # simultaneous) -- a redeploy fired from inside per-task postflight would race the fail-open
  # specs/.deploy-lock mutex against a sibling task's still-in-flight dispatch. This checkpoint
  # runs at the START of each cycle in orchestrate-cycle-plan.sh, strictly BEFORE Move 2 issues
  # this cycle's own dispatch batch -- the one point in the loop with no dispatch in flight -- so
  # widening its predicate adds no new automated deploy-trigger site and does not disturb the
  # "exactly two sanctioned sites" carve-out in context/patterns/regeneration-is-manual-only.md
  # (this checkpoint was already one of the two). Cost: convergence for a deploy-pending refusal
  # is deferred by one cycle (this checkpoint redeploys; the FOLLOWING cycle's postflight then
  # succeeds) rather than resolved within the same postflight -- strictly preferable to an
  # unserialized redeploy racing a live batch.
  if { [ "$matched_count" -gt 0 ] || [ "$deploy_pending_any" = "true" ]; } && [ "$dry_run" != "true" ]; then
    if [ "$matched_count" -gt 0 ]; then
      echo "[orchestrate] REDEPLOY CHECKPOINT: this cycle's modified files touched $matched_count orchestrator-critical path(s):" >&2
      echo "$matched_json" | jq -r '.[] | "  - \(.path) (\(.label))"' >&2
    else
      echo "[orchestrate] REDEPLOY CHECKPOINT: triggered by the deploy_pending marker on task(s) ${deploy_pending_tasks_json} (postflight's completion-deploy gate refused a prior cycle; 0 orchestrator-critical path(s) matched the curated allowlist)." >&2
    fi
    if [ "$matched_count" -gt 0 ] && [ "$deploy_pending_any" = "true" ]; then
      echo "[orchestrate] REDEPLOY CHECKPOINT: ALSO triggered by the deploy_pending marker on task(s) ${deploy_pending_tasks_json}." >&2
    fi

    # ── Durable redeploy ledger consult (Decisions 4-5) ─────────────────────────────────────────
    # Consulted BEFORE the first expensive call (deploy_findings_snapshot below). Fail-safe
    # throughout: a CANNOTVERIFY hash state or an unreadable ledger both degrade to a "run"
    # decision inside deploy_ledger_decide, never to a false skip. See
    # context/patterns/batch-orchestration-guardrails.md's "Durable redeploy ledger" paragraph.
    ledger_file="$(deploy_ledger_path "$PROJECT_ROOT")"
    hash_state_json="$(deploy_ledger_hash_state "$PROJECT_ROOT" "$CRITICAL_PATHS_FILE" 2>/dev/null)" || hash_state_json=""
    ledger_json="$(deploy_ledger_read "$ledger_file" 2>/dev/null)" || ledger_json=""

    ledger_decision_json="$(deploy_ledger_decide "$ledger_json" "$hash_state_json" "$(date +%s)" "$cycle_modified_files_json" "$(mt_get_json '.task_numbers')" "$deploy_pending_any")"
    ledger_decision="$(echo "$ledger_decision_json" | jq -r '.decision')"

    if [ "$ledger_decision" = "run" ]; then
    # --skip-slow (harness-wall-clock fix): this pre-redeploy snapshot no longer runs gate 8
    # (tests/run-all.sh, the 105-suite shell-test battery) -- see the POST-redeploy call below
    # for the full trade-off rationale. Both this call and its post-redeploy counterpart MUST
    # carry the identical flag so the comm -13 diff below stays meaningful (an asymmetric pair
    # would make every gate-8 finding look "new" simply because pre never looked for it).
    pre_findings=$(deploy_findings_snapshot "$SCRIPT_DIR/verify-deploy.sh" --skip-slow)

    # --skip-verify: suppression is safe HERE specifically because this checkpoint already takes
    # its own independent pre/post (and, on a new finding, confirm) verify-deploy.sh --skip-slow
    # findings snapshot pair around this call (pre_findings above, post_findings/confirm_findings
    # below) and derives its real clean/red signal from THAT comparison, never from
    # deploy-headless.sh's own exit code -- so its own inline --skip-slow verify (exactly the
    # same gate set as this pair) is wholly redundant. Exit 4 (landed_verify_skipped) falls into
    # the existing `else` branch below alongside 0 and 3, with no predicate change: see the
    # `-eq 1 || -eq 2` check two lines down.
    deploy_exit=0
    bash "$SCRIPT_DIR/deploy-headless.sh" --skip-verify >&2 || deploy_exit=$?

    if [ "$deploy_exit" -eq 1 ] || [ "$deploy_exit" -eq 2 ]; then
      # Branch (a): the redeploy itself failed to land -- NO baseline consultation, do not
      # re-attempt. See the header comment above for why exit 3 is excluded from this branch.
      echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: deploy-headless.sh exited $deploy_exit -- the deploy did not land; deferring remaining tasks. Fix the deploy failure, redeploy manually, then re-run /orchestrate on the remaining task numbers. $(redeploy_remedy_fragment)" >&2
      mt_set --argjson tn "$(mt_get_json '.task_numbers')" --argjson ft "$(mt_get_json '.failed_tasks')" '
        .deferred_deploy_checkpoint = ((.deferred_deploy_checkpoint + ($tn - $ft)) | unique)'
      mt_set --argjson entry "$(jq -n -c --argjson c "$cycle_count" --argjson e "$deploy_exit" '{task:null, defer_reason:"deploy_checkpoint", collision_scope:null, cycle:$c, detail:("deploy-headless.sh exit " + ($e|tostring))}')" '.defer_ledger += [$entry]'
      if [ -n "$hash_state_json" ]; then
        deploy_ledger_write "$ledger_file" "$hash_state_json" "deploy_failed" "$(mt_get_json '.task_numbers')" "$session_id" "$cycle_count" \
          || echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: failed to write the durable deploy ledger at $ledger_file (non-fatal)." >&2
      fi
    else
      # Deploy landed (exit 0 or 3) -- reachable from exit 3 for the first time. A fresh
      # post-redeploy findings snapshot is taken independently of deploy-headless.sh's own
      # internal `--skip-slow` verify. deploy_findings_snapshot's FINDING-line vocabulary is
      # empty if and only if verify-deploy.sh exited 0 (see its own FAILURES-eq-0 exit-0 rule),
      # so an empty post_findings is a reliable, cheaper stand-in for a separately-captured exit
      # code; post_exit below is derived from that emptiness (and the exit-2 sentinel marker)
      # purely for the diagnostic notice field, not as a second live invocation.
      #
      # DEFECT A / --skip-slow WALL-CLOCK TRADE-OFF (this comment replaces an earlier version
      # that documented the OPPOSITE choice -- full depth, deliberately preserved -- as the fix
      # for the same underlying tension; read on for why the decision flipped, AND for a residual
      # gap this flip re-opens that the earlier "resolved" note below this comment already found
      # and rejected weakening once). This pre/post pair now ALSO runs `--skip-slow`, deferring
      # gate 8 (tests/run-all.sh, the 105-suite shell battery) here too, matching
      # deploy-headless.sh's own internal verify depth exactly. Measured cost: this full-depth
      # pair was a redundant THIRD full run of the same battery within one cycle on top of every
      # dispatched implementation agent's own phase-gate run -- the dominant wall-clock cost this
      # task's Phase 5 exists to remove.
      #
      # RESIDUAL GAP THIS TRADE-OFF DOES NOT FULLY COVER (read alongside the "Resolved: the
      # sibling redundant-verify-deploy-passes task's outcome" note in
      # context/patterns/batch-orchestration-guardrails.md's Inter-Cycle Redeploy Checkpoint
      # section, which already investigated a WEAKER version of this same idea -- single-capture
      # Gate-8 sharing between pre and post -- and REJECTED it for exactly this reason): of the
      # suites under agent-system/extensions/core/scripts/tests/, roughly 40 resolve their own
      # subject-under-test preferentially from the DEPLOYED tree (`$REPO_ROOT/.claude/scripts/...`
      # via a `git rev-parse --show-toplevel` + deploy-tree-first / source-store-fallback
      # pattern -- see e.g. test-assess-repo-health.sh's own REPO_ROOT resolution), not the
      # source-store sibling. For those suites, a dispatched agent's OWN pre-deploy phase-gate run
      # of run-all.sh tests the STALE, pre-deploy copy of their subject, never its own just-made
      # source-store edits; only a run AFTER deploy-headless.sh has landed tests the FRESH,
      # just-deployed copy. This checkpoint's full-depth pre/post pair was the one thing that
      # exercised those ~40 suites against the freshly-deployed tree; deferring gate 8 here
      # removes that specific coverage, not merely a redundant re-check of source already tested
      # elsewhere. This is a MATERIAL, KNOWN gap, not merely a theoretical one -- flagged for
      # human review in this task's implementation summary rather than silently accepted. A
      # narrower future fix (running only the deploy-tree-first suites against gate 8 post-deploy,
      # cheaply, instead of either the full 105-suite battery or nothing) is recommended as a
      # follow-up task; it is out of this task's scope (see the plan's Non-Goals on the
      # changed-files-to-affected-suites selector).
      # The pre/post pair itself MUST stay at IDENTICAL depth (both --skip-slow, or both not) --
      # an asymmetric pair would make every non-gate-8 finding's comparison invalid in the other
      # direction, which is a strictly worse bug than the coverage gap accepted above.
      post_findings=$(deploy_findings_snapshot "$SCRIPT_DIR/verify-deploy.sh" --skip-slow)
      matched_paths_json=$(echo "$matched_json" | jq -c '[.[].path]')
      if [ -z "$post_findings" ]; then
        post_exit=0
        mt_set --argjson mp "$matched_paths_json" '.deployed_critical_paths = ((.deployed_critical_paths + $mp) | unique)'
        # Clean-success branch (i): the deploy landed and verify-deploy.sh is fully clean.
        post_deploy_reconcile_json="$deploy_pending_tasks_json"
        echo "[orchestrate] REDEPLOY CHECKPOINT: deploy-headless.sh succeeded; verify-deploy.sh clean." >&2
        if [ -n "$hash_state_json" ]; then
          deploy_ledger_write "$ledger_file" "$hash_state_json" "clean" "$(mt_get_json '.task_numbers')" "$session_id" "$cycle_count" \
            || echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: failed to write the durable deploy ledger at $ledger_file (non-fatal)." >&2
        fi
      else
        post_exit=1
        printf '%s\n' "$post_findings" | grep -q '\[SENTINEL\]' && post_exit=2
        new_findings=$(deploy_baseline_new_findings "$pre_findings" "$post_findings")
        if [ -z "$new_findings" ]; then
          # Branch (c): every post-redeploy finding was already present pre-redeploy -- proceed,
          # loudly, and record a baseline notice. UNCHANGED (PRESERVE) -- this is the original,
          # temporally-pre-existing case; it never reaches the confirmation/attribution filters
          # below because there is no candidate new finding to filter in the first place.
          echo "[PRE-EXISTING VERIFY-DEPLOY FAILURE - findings predate this redeploy, 0 newly introduced; batch continuing]" >&2
          echo "<!-- verify-deploy-baseline pre=$(echo "$pre_findings" | grep -c .) post=$(echo "$post_findings" | grep -c .) new=0 proceeded=true -->" >&2
          mt_set --argjson mp "$matched_paths_json" '.deployed_critical_paths = ((.deployed_critical_paths + $mp) | unique)'

          # SELF-ATTRIBUTION SCREEN -- PARITY PAIR with command-gate-out.sh's rc==6 branch (c)
          # (search that file for "SELF-ATTRIBUTION SCREEN" for its own half of this pair; both
          # sites consume the same deploy_baseline_self_attributable_findings library function --
          # see that function's header in deploy-baseline-lib.sh). This checkpoint's BATCH-LEVEL
          # verdict above is UNCHANGED -- it still proceeds, still records a baseline notice. The
          # screen operates PER DEPLOY-PENDING TASK instead, withholding only the offending
          # task(s) from post_deploy_reconcile_json rather than deferring the whole batch (see
          # this task's plan Non-Goals: only SELF-attribution may newly block; a finding
          # attributable to a different task in the same batch is still waved through exactly as
          # today). A disk-driven check's verdict is a pure function of committed source-store
          # state, so it cannot change between pre_findings and post_findings -- a task's own
          # violation is therefore always "pre-existing" relative to this checkpoint's
          # measurement window, which is indistinguishable from "unrelated to this batch" unless
          # screened against that task's own modified_files (deploy_pending_modified_files_json,
          # captured above in the deploy_pending_tasks_json derivation loop), as done here.
          self_attributed_withheld_json="[]"
          self_attribution_notices_json="[]"
          for _sa_t in $(echo "$deploy_pending_tasks_json" | jq -r '.[]' 2>/dev/null || true); do
            _sa_mf="$(echo "$deploy_pending_modified_files_json" | jq -c --arg t "$_sa_t" '.[$t] // []' 2>/dev/null || echo '[]')"
            _sa_attributed="$(deploy_baseline_self_attributable_findings "$post_findings" "$_sa_mf")"
            if [ -n "$_sa_attributed" ] && [ "$SELF_ATTRIBUTION_GATE_MODE" != "off" ]; then
              echo "[orchestrate] REDEPLOY CHECKPOINT SELF-ATTRIBUTION (mode=$SELF_ATTRIBUTION_GATE_MODE): task ${_sa_t}'s own modified_files positively name the file in a finding that predates this redeploy -- this task caused it." >&2
              printf '%s\n' "$_sa_attributed" | sed 's/^/    /' >&2
              self_attribution_notices_json="$(jq -n -c --argjson prev "$self_attribution_notices_json" --argjson t "$_sa_t" --arg f "$_sa_attributed" '$prev + [{task:$t, findings:$f}]')"
              if [ "$SELF_ATTRIBUTION_GATE_MODE" = "hard" ]; then
                self_attributed_withheld_json="$(jq -n -c --argjson prev "$self_attributed_withheld_json" --argjson t "$_sa_t" '$prev + [$t]')"
                echo "[orchestrate] REDEPLOY CHECKPOINT: withholding task ${_sa_t} from this cycle's reconcile (self-attributed finding; stays at implementing for the next cycle, whose own checkpoint will re-screen it)." >&2
              fi
            fi
          done

          # Clean-success branch (ii): every post-redeploy finding predates the redeploy. Any
          # self-attributed task is subtracted from the reconcile set under hard mode; every
          # other deploy-pending task in the same batch still reconciles exactly as today.
          post_deploy_reconcile_json="$(jq -n -c --argjson all "$deploy_pending_tasks_json" --argjson withheld "$self_attributed_withheld_json" '$all - $withheld')"
          mt_set --argjson entry "$(jq -n -c --argjson c "$cycle_count" --argjson pre "$(echo "$pre_findings" | grep -c .)" --argjson post "$(echo "$post_findings" | grep -c .)" --argjson pe "$post_exit" --argjson sa "$self_attribution_notices_json" --argjson withheld "$self_attributed_withheld_json" '{cycle:$c, gate:"verify-deploy.sh", pre_findings:$pre, post_findings:$post, new_findings:0, post_exit:$pe, filtered:false, self_attribution_notices:$sa, self_attributed_withheld:$withheld}')" '.verify_deploy_baseline_notices += [$entry]'
          if [ -n "$hash_state_json" ]; then
            deploy_ledger_write "$ledger_file" "$hash_state_json" "pre_existing" "$(mt_get_json '.task_numbers')" "$session_id" "$cycle_count" \
              || echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: failed to write the durable deploy ledger at $ledger_file (non-fatal)." >&2
          fi
        else
          # At least one CANDIDATE new finding relative to the pre-redeploy baseline. DEFECT C:
          # before this candidate is allowed to defer the whole batch, run it through the
          # confirmation filter (drop findings that do not reproduce on a fresh, now-settled
          # re-run -- flaky) and then the attribution filter (drop confirmed findings that
          # positively name an identifier absent from this batch's own cycle_modified_files --
          # unrelated). Only the survivors ("blocking") may defer. This confirmation snapshot is
          # taken at the SAME depth as the pre/post pair above (--skip-slow, per this task's
          # wall-clock trade-off -- see the post_findings comment above for the full rationale)
          # so it is comparing like with like -- exactly one extra verify-deploy.sh call, fired
          # only on this rare would-be-defer path.
          confirm_findings=$(deploy_findings_snapshot "$SCRIPT_DIR/verify-deploy.sh" --skip-slow)
          confirmed_new=$(deploy_baseline_confirm_new_findings "$new_findings" "$confirm_findings")
          flaky_findings=$(comm -23 <(printf '%s\n' "$new_findings" | sort -u) <(printf '%s\n' "$confirmed_new" | sort -u))
          unrelated_findings=$(deploy_baseline_unattributable_findings "$confirmed_new" "$cycle_modified_files_json")
          blocking=$(comm -23 <(printf '%s\n' "$confirmed_new" | sort -u) <(printf '%s\n' "$unrelated_findings" | sort -u))

          if [ -z "$blocking" ]; then
            # Branch (c)-equivalent: every candidate new finding was shown flaky or unrelated to
            # this batch's own modified_files -- proceed loudly, exactly like the original
            # branch (c), but with a notice that carries WHAT was filtered and WHY (`filtered:
            # true` is the distinguishing marker so this sub-branch is never confused with the
            # original, temporally-pre-existing branch (c) above).
            echo "[orchestrate] REDEPLOY CHECKPOINT: every new verify-deploy.sh finding vs. the pre-redeploy baseline was confirmed flaky or unrelated to this batch's own modified files; batch continuing." >&2
            [ -n "$flaky_findings" ] && { echo "  flaky (did not reproduce on re-run):" >&2; printf '%s\n' "$flaky_findings" | sed 's/^/    /' >&2; }
            [ -n "$unrelated_findings" ] && { echo "  unrelated (names an identifier absent from this batch's modified files):" >&2; printf '%s\n' "$unrelated_findings" | sed 's/^/    /' >&2; }
            mt_set --argjson mp "$matched_paths_json" '.deployed_critical_paths = ((.deployed_critical_paths + $mp) | unique)'
            # Clean-success branch (iii): every candidate new finding was flaky or unrelated.
            # shellcheck disable=SC2034  # Read later by run_post_deploy_reconcile_pass()
            # (redeploy-checkpoint-lib.sh), sourced as a top-level global -- see that function's
            # own header. Not locally unused.
            post_deploy_reconcile_json="$deploy_pending_tasks_json"
            mt_set --argjson entry "$(jq -n -c \
              --argjson c "$cycle_count" \
              --argjson pre "$(echo "$pre_findings" | grep -c .)" \
              --argjson post "$(echo "$post_findings" | grep -c .)" \
              --argjson nfc "$(printf '%s\n' "$new_findings" | grep -c .)" \
              --argjson pe "$post_exit" \
              --arg flaky "$flaky_findings" \
              --argjson flakyc "$(printf '%s\n' "$flaky_findings" | grep -c .)" \
              --arg unrelated "$unrelated_findings" \
              --argjson unrelatedc "$(printf '%s\n' "$unrelated_findings" | grep -c .)" \
              '{cycle:$c, gate:"verify-deploy.sh", pre_findings:$pre, post_findings:$post, new_findings:$nfc, post_exit:$pe, filtered:true, flaky_count:$flakyc, flaky_findings:$flaky, unrelated_count:$unrelatedc, unrelated_findings:$unrelated, blocking_count:0}')" '.verify_deploy_baseline_notices += [$entry]'
            if [ -n "$hash_state_json" ]; then
              deploy_ledger_write "$ledger_file" "$hash_state_json" "filtered" "$(mt_get_json '.task_numbers')" "$session_id" "$cycle_count" \
                || echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: failed to write the durable deploy ledger at $ledger_file (non-fatal)." >&2
            fi
          else
            # Branch (b): at least one CONFIRMED, ATTRIBUTABLE finding relative to the
            # pre-redeploy baseline -- defer, do not re-attempt. Name the specific blocking
            # finding(s) in both the stderr warning and the defer_ledger detail, so the operator
            # can act without re-running the whole gate to discover what was new (Defect B) --
            # printing the FILTERED `blocking` set, never the raw pre-filter `new_findings`.
            echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: verify-deploy.sh exit $post_exit with new findings vs. pre-redeploy baseline (confirmed reproducible and attributable to this batch); deferring remaining tasks. Fix the deploy/verify failure, redeploy manually, then re-run /orchestrate on the remaining task numbers. $(redeploy_remedy_fragment)" >&2
            printf '%s\n' "$blocking" | sed 's/^/    /' >&2
            # DEFECT A depth-disagreement report: deploy_exit -eq 0 means deploy-headless.sh's
            # own internal --skip-slow verify already reported landed_verify_clean (a fast PASS)
            # for THIS same tree -- yet this checkpoint's own comparison still finds a blocking
            # finding. Since this task's wall-clock fix (see the post_findings comment above),
            # this pre/post/confirm pair ALSO runs --skip-slow, at the SAME depth as
            # deploy-headless.sh's own internal check -- so a disagreement here can no longer be
            # explained by "the finding lives in gate 8, which only one side checked" (gate 8 is
            # deferred on both sides now). It signals a genuine difference between the two
            # verify-deploy.sh invocations at equal depth (different TARGET/scope, a
            # non-deterministic gate, or a state change between the two calls), not a depth
            # mismatch -- the name and detection are kept (still worth surfacing loudly) but the
            # message below no longer attributes it to the slow gate specifically.
            #
            # EFFECTIVELY DEAD IN REAL OPERATION as of this task's `--skip-verify` addition
            # (search this file for "suppression is safe HERE" above): this call site now always
            # passes `--skip-verify`, so `deploy_exit` is never genuinely 0 or 3 here any more --
            # it is 4 (landed_verify_skipped) whenever the deploy lands, because deploy-headless.sh's
            # own internal verify no longer runs at all, leaving no second verdict to agree or
            # disagree with. Deliberately NOT widened to `-eq 0 || -eq 4`: a 4 means "suppressed",
            # not "ran and passed", so reporting a depth "agreement" against a verify that never
            # ran would be dishonest, not merely imprecise. Left as `-eq 0` rather than deleted
            # because (a) it is harmless and decision-independent -- branch (b) already defers
            # unconditionally regardless of this flag's value -- (b) test-orchestrate-cycle-plan.sh's
            # checkpoint (k) fixture exercises it via an arg-agnostic stub that ignores
            # `--skip-verify` and returns exit 0 directly, so the assertion stays meaningful as a
            # fixture-level regression guard even though the real call site can no longer produce
            # that exit code, and (c) the escape-hatch rollback of removing `--skip-verify` from
            # this call site (see deploy-headless.sh's header) would make this branch live again
            # unchanged.
            depth_disagreement=false
            if [ "$deploy_exit" -eq 0 ]; then
              depth_disagreement=true
              echo "  [orchestrate] DEPTH NOTE: deploy-headless.sh's own --skip-slow verify passed (fast PASS); the finding(s) above come from this checkpoint's own independent verify-deploy.sh run at the same --skip-slow depth -- a genuine disagreement between two equal-depth verdicts, not a slow-gate-vs-fast-gate depth mismatch (gate 8 is deferred on both sides as of this task's wall-clock fix)." >&2
            fi
            mt_set --argjson tn "$(mt_get_json '.task_numbers')" --argjson ft "$(mt_get_json '.failed_tasks')" '
              .deferred_deploy_checkpoint = ((.deferred_deploy_checkpoint + ($tn - $ft)) | unique)'
            mt_set --argjson entry "$(jq -n -c --argjson c "$cycle_count" --arg nf "$blocking" --argjson nfc "$(printf '%s\n' "$blocking" | grep -c .)" --argjson dd "$depth_disagreement" '{task:null, defer_reason:"deploy_checkpoint", collision_scope:null, cycle:$c, detail:("verify-deploy.sh new findings vs. pre-redeploy baseline (" + ($nfc|tostring) + ", confirmed+attributable): " + $nf), depth_disagreement:$dd}')" '.defer_ledger += [$entry]'
            if [ -n "$hash_state_json" ]; then
              deploy_ledger_write "$ledger_file" "$hash_state_json" "blocking" "$(mt_get_json '.task_numbers')" "$session_id" "$cycle_count" \
                || echo "[orchestrate] REDEPLOY CHECKPOINT WARNING: failed to write the durable deploy ledger at $ledger_file (non-fatal)." >&2
            fi
          fi
        fi
      fi
    fi
  else
    # Durable redeploy ledger: skip_hash or skip_attributed -- positive ledger evidence says this
    # exact content (or, for skip_attributed, this batch's own edits to it) was already verified
    # recently enough. Bypass the whole deploy/verify body via this if/else wrapper (never an
    # early exit), so the trailing cycle_modified_files reset and mt_save below still run. See
    # context/patterns/batch-orchestration-guardrails.md's "Durable redeploy ledger" paragraph.
    ledger_reason="$(echo "$ledger_decision_json" | jq -r '.reason')"
    ledger_age="$(echo "$ledger_decision_json" | jq -r '.age_sec')"
    ledger_prev_outcome="$(echo "$ledger_json" | jq -r '.verify_outcome // "unknown"')"
    ledger_agg_short="$(echo "$ledger_json" | jq -r '(.aggregate // "unknown") | .[0:12]')"
    ledger_attributing_json="$(echo "$ledger_decision_json" | jq -c '.attributing_tasks')"
    echo "[orchestrate] REDEPLOY CHECKPOINT: skipped (${ledger_decision}) -- ledger shows aggregate ${ledger_agg_short} verified ${ledger_prev_outcome} ${ledger_age}s ago by task(s) ${ledger_attributing_json}; ${ledger_reason}" >&2
    mt_set --argjson entry "$(jq -n -c \
      --argjson c "$cycle_count" \
      --arg d "$ledger_decision" \
      --arg r "$ledger_reason" \
      --argjson age "$ledger_age" \
      --arg o "$ledger_prev_outcome" \
      --argjson changed "$(echo "$ledger_decision_json" | jq -c '.changed_paths')" \
      --argjson attributing "$ledger_attributing_json" \
      '{cycle:$c, decision:$d, reason:$r, age_sec:$age, ledger_outcome:$o, changed_paths:$changed, attributing_tasks:$attributing}')" \
      '.redeploy_skip_notices += [$entry]'
  fi
  fi
fi

# ── Post-deploy reconcile pass: extracted to scripts/lib/redeploy-checkpoint-lib.sh (sourced
# above) as run_post_deploy_reconcile_pass(). See that file's own header for why this is the
# plan's declared fallback (the leaf sub-region alone), not the whole inter-cycle redeploy
# checkpoint region -- the deploy-headless.sh call above stays inline, deliberately, for
# test-lint-deploy-caller-wrap.sh's two-genuine-caller invariant.
run_post_deploy_reconcile_pass

# ── Hold-until condition evaluation (Phase 5 of the probe/divide/hold_until series): runs ONCE
# per cycle, BEFORE the eligibility loop below (so a task whose condition is met this cycle is
# eligible in the SAME cycle, not only starting next cycle) and OUTSIDE
# apply_route_verdict_policy (defined much further down this script) -- it must fire on every
# cycle, including one where no route verdict was freshly accepted, since a task can sit held
# across arbitrarily many cycles before its condition is met. Never runs under --dry-run: this
# function performs real specs/state.json writes (lifting a hold) and, for `command_exits_zero`,
# executes a script -- neither belongs in a read-only preview. See
# context/patterns/hold-until-evaluation.md for the full contract this implements and
# context/contracts/route-verdict.md's hold_until Condition Vocabulary for the five closed kinds.
#
# A task carrying `hold_until_condition` is, by construction (Decision 4's narrow carve-out), the
# ONLY kind of `status: "hold"` entry this function ever touches. A bare operator hold (no
# `hold_until_condition` field at all) is invisible to the `select()` below and is therefore
# never evaluated, never auto-cleared, and stays human-lift-only exactly as before this
# evaluator existed.
HOLD_CONDITIONS_ALLOWLIST_ROOT="$SCRIPT_DIR/hold-conditions"
evaluate_hold_until_conditions() {
  [ "$dry_run" = "true" ] && return 0
  local hc_held_nums
  hc_held_nums=$(jq -r '[.active_projects[] | select(.status == "hold" and (.hold_until_condition != null)) | .project_number] | .[]' "$STATE_FILE" 2>/dev/null) || return 0
  [ -z "$hc_held_nums" ] && return 0

  local hc_t
  while IFS= read -r hc_t; do
    [ -z "$hc_t" ] && continue
    local hc_entry hc_condition hc_kind hc_met hc_human_only hc_note
    hc_met="false"; hc_human_only="false"; hc_note=""
    hc_entry=$(lookup_project "$hc_t") || continue
    hc_condition=$(echo "$hc_entry" | jq -c '.hold_until_condition // null')
    [ "$hc_condition" = "null" ] && continue
    hc_kind=$(echo "$hc_condition" | jq -r '.kind // ""')

    case "$hc_kind" in
      task_status_is)
        local hc_other_task hc_other_want hc_other_entry hc_other_status
        hc_other_task=$(echo "$hc_condition" | jq -r '.task // ""')
        hc_other_want=$(echo "$hc_condition" | jq -r '.status // ""')
        if [ -n "$hc_other_task" ] && [ -n "$hc_other_want" ]; then
          hc_other_entry=$(lookup_project "$hc_other_task") || hc_other_entry=""
          hc_other_status=$(echo "$hc_other_entry" | jq -r '.status // ""' 2>/dev/null) || hc_other_status=""
          [ "$hc_other_status" = "$hc_other_want" ] && hc_met="true"
        fi
        ;;
      path_exists)
        local hc_path
        hc_path=$(echo "$hc_condition" | jq -r '.path // ""')
        if [ -n "$hc_path" ] && [ -e "${PROJECT_ROOT}/${hc_path}" ]; then
          hc_met="true"
        fi
        ;;
      date_after)
        local hc_date hc_today
        hc_date=$(echo "$hc_condition" | jq -r '.date // ""')
        hc_today=$(date -u +%Y-%m-%d)
        if [ -n "$hc_date" ] && [[ "$hc_today" > "$hc_date" ]]; then
          hc_met="true"
        fi
        ;;
      command_exits_zero)
        # Decision 3's allowlist, applied strictly, in order: (1) bare-basename pattern, no
        # slashes, so no traversal is expressible at all; (2) realpath-canonicalize and require a
        # regular, readable file whose PARENT is exactly the allowlist root (never a symlink
        # pointing outside it); (3) only then `timeout 10 bash "$resolved"` -- one argv entry, no
        # arguments, no shell interpolation of the agent-supplied value anywhere on this path. A
        # value failing (1) or (2) never executes and degrades to human_only, named and loud.
        local hc_command hc_resolved hc_allowlist_root_resolved
        hc_command=$(echo "$hc_condition" | jq -r '.command // ""')
        hc_allowlist_root_resolved=$(realpath -m "$HOLD_CONDITIONS_ALLOWLIST_ROOT" 2>/dev/null) || hc_allowlist_root_resolved=""
        if [[ "$hc_command" =~ ^[A-Za-z0-9_.-]+$ ]]; then
          hc_resolved=$(realpath -m "${HOLD_CONDITIONS_ALLOWLIST_ROOT}/${hc_command}" 2>/dev/null) || hc_resolved=""
          if [ -n "$hc_resolved" ] && [ -f "$hc_resolved" ] && [ -r "$hc_resolved" ] && \
             [ -n "$hc_allowlist_root_resolved" ] && [ "$(dirname "$hc_resolved")" = "$hc_allowlist_root_resolved" ]; then
            if timeout 10 bash "$hc_resolved" >/dev/null 2>&1; then
              hc_met="true"
            fi
          else
            hc_human_only="true"
            hc_note="command_exits_zero value '${hc_command}' failed allowlist validation (resolved outside ${HOLD_CONDITIONS_ALLOWLIST_ROOT}, or not a readable regular file)"
            echo "[orchestrate] HOLD CONDITION: task #$hc_t's $hc_note -- degrading to human_only; the hold stays in place." >&2
          fi
        else
          hc_human_only="true"
          hc_note="command_exits_zero value '${hc_command}' failed the bare-basename allowlist pattern"
          echo "[orchestrate] HOLD CONDITION: task #$hc_t's $hc_note -- degrading to human_only; the hold stays in place." >&2
        fi
        ;;
      human_only)
        hc_human_only="true"
        hc_note=$(echo "$hc_condition" | jq -r '.note // ""')
        ;;
      *)
        # Unknown/malformed kind: never auto-clear, never execute. Should not happen given
        # write-time shape validation (validate-return-meta.sh/validate-handoff.sh Check 7/3c),
        # but an evaluator must degrade safely rather than crash or silently clear on a
        # defensively-unexpected value.
        hc_human_only="true"
        hc_note="unrecognized hold_until_condition kind '${hc_kind}'"
        ;;
    esac

    if [ "$hc_met" = "true" ]; then
      bash "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == $num)) |= (
           .status = .prior_status
           | del(.hold_reason, .held_at, .prior_status, .hold_until_condition)
         )' \
        --session-id "$session_id" --argjson num "$hc_t" \
        || echo "[orchestrate] WARNING: could not lift the hold_until condition for task #$hc_t after it was met (non-fatal; will retry next cycle)." >&2
      echo "[orchestrate] HOLD CONDITION MET: task #$hc_t's '$hc_kind' condition is satisfied -- hold lifted, restored to its prior status." >&2
    elif [ "$hc_human_only" = "true" ]; then
      mt_set --argjson entry "$(jq -n -c --argjson t "$hc_t" --arg k "$hc_kind" --arg note "$hc_note" --argjson c "${cycle_count:-0}" \
        '{cycle: $c, task: $t, kind: $k, note: $note}')" \
        '.held_on_condition_notices += [$entry]'
    fi
  done <<< "$hc_held_nums"
}
evaluate_hold_until_conditions
mt_save

# ── (a) Status refresh + session heartbeat ───────────────────────────────────────────────────────
declare -A current_statuses=()
declare -A project_names=()
declare -A task_types=()
declare -A dependency_lists=()
declare -A infra_failure_counts=()
declare -A task_descriptions=()
# Route-verdict policy inputs (read-only here; consumed by apply_route_verdict_policy below).
# route_verdicts[$t] is the current verdict object (or the literal string "null" when absent --
# the no-verdict short-circuit tests for exactly that string, never an empty bash value, so a
# genuinely empty `jq -c` result is never mistaken for "no verdict"). route_verdict_histories[$t]
# defaults to "[]", matching route_verdict_history's own schema default.
declare -A route_verdicts=()
declare -A route_verdict_histories=()
declare -A effort_budgets=()
declare -A depth_budgets=()
declare -A route_verdict_usages=()
# split_depths[$t]: divide-lineage depth read off the task's own entry, consumed by the divide
# route-verdict policy arm's split_depth_exhausted admission gate (never depth_budget/
# route_verdict_usage.overrides -- those count accepted overrides for one task, not divide
# lineage; see context/contracts/route-verdict.md's "Divide lineage depth" subsection). Absence
# means 0, matching split_depth's own documented-optional default.
declare -A split_depths=()
for t in "${task_args[@]}"; do
  entry=$(lookup_project "$t") || entry=""
  if [ -z "$entry" ] || [ "$entry" = "null" ]; then
    current_statuses[$t]=""
    project_names[$t]=""
    task_types[$t]="general"
    dependency_lists[$t]="[]"
    infra_failure_counts[$t]=0
    task_descriptions[$t]=""
    route_verdicts[$t]="null"
    route_verdict_histories[$t]="[]"
    effort_budgets[$t]=""
    depth_budgets[$t]=""
    route_verdict_usages[$t]="{}"
    split_depths[$t]=""
    continue
  fi
  current_statuses[$t]=$(echo "$entry" | jq -r '.status // ""')
  project_names[$t]=$(echo "$entry" | jq -r '.project_name // ""')
  task_types[$t]=$(echo "$entry" | jq -r '.task_type // "general"')
  dependency_lists[$t]=$(echo "$entry" | jq -c '.dependencies // []')
  task_descriptions[$t]=$(echo "$entry" | jq -r '.description // ""')
  infra_failure_counts[$t]=$(mt_get --arg t "$t" '.infra_failures[$t] // 0' 2>/dev/null) || infra_failure_counts[$t]=0
  route_verdicts[$t]=$(echo "$entry" | jq -c '.route_verdict // null')
  route_verdict_histories[$t]=$(echo "$entry" | jq -c '.route_verdict_history // []')
  # effort_budgets/depth_budgets are read by the route-verdict policy's budget gates
  # (route_verdict_policy:effort_budget_exhausted / :depth_budget_exhausted) inside
  # apply_route_verdict_policy below.
  effort_budgets[$t]=$(echo "$entry" | jq -r '.effort_budget // ""')
  depth_budgets[$t]=$(echo "$entry" | jq -r '.depth_budget // ""')
  route_verdict_usages[$t]=$(echo "$entry" | jq -c '.route_verdict_usage // {}')
  split_depths[$t]=$(echo "$entry" | jq -r '.split_depth // ""')
  mt_set --arg t "$t" --arg s "${current_statuses[$t]}" '.current_statuses[$t] = $s'
done
mt_save

if [ "$dry_run" != "true" ]; then
  bash "$SCRIPT_DIR/task-lock.sh" session-heartbeat "$session_id" 2>/dev/null || true
  # Co-sited deliberately with the session-heartbeat call immediately above, same
  # best-effort/non-blocking posture, so the orchestration queue never acquires a second,
  # independently-timed currency mechanism -- see context/patterns/task-lock.md's
  # Orchestration-Queue CLI section.
  bash "$SCRIPT_DIR/task-lock.sh" queue-heartbeat "$session_id" 2>/dev/null || true
  # Per-cycle best-effort self-heal: gives `reap` a call site an /orchestrate run actually
  # reaches, so a same-process orphaned lock (the defect holder_is_live() above now makes
  # recoverable past TASK_LOCK_LIVENESS_BAND_MIN) self-heals within THIS run rather than sitting
  # until an explicit `/refresh` invocation. Same best-effort posture as the two heartbeat calls
  # above -- a sweep failure can never take down the cycle. Output is filtered to `reaped:`
  # lines only (the common no-op case adds no cycle noise) and sent to STDERR, never stdout --
  # this script's stdout is a single JSON blob (emit_and_exit, at the very end) that every
  # consumer parses as such, and an interleaved plain-text line ahead of it would corrupt that
  # contract.
  bash "$SCRIPT_DIR/task-lock.sh" reap 2>/dev/null | grep '^reaped:' >&2 || true
fi

# ── (a2) Per-run cycle-budget contract (Decision (a)): `cycle_counts[t]` starts at a value of
# zero every run and is NEVER seeded from the durable per-task guard file's `cycle_count` any
# more -- the `//= {}` default on `.cycle_counts` (above) already gives every named task a
# starting value of zero on first sight this invocation, and that is now the WHOLE seeding story
# for budgeting. `cycle_count` in the durable guard file is no longer read or written by this
# script for budgeting purposes; re-running /orchestrate is the explicit, only way to continue
# past a per-run-exhausted budget (see the MAX_CYCLES block below). `cycle_count` itself is left
# alone in the guard file's JSON schema as inert historical data (never read, never written by
# this engine any more) -- an old guard file needs no migration, and any OTHER caller of
# `--flush`/`--seed` (e.g. a future single-task resume) keeps working against it unchanged.
#
# What DOES still need durable, cross-invocation seeding: `dispatch_seq_counter`. Unlike the
# budget, a dispatch_seq value must NEVER repeat within a task across separate /orchestrate runs
# (a repeat would let a new run's dispatch file silently collide with a prior run's still-live
# one) -- so this loop seeds `mt_json.dispatch_seq_counter` to the MAX of its current value and
# every named task's own durable guard-file value, via `orchestrate-loop-guard-init.sh --seed`
# (READ-ONLY, `mkdir -p`-free, safe under --dry-run). Taking a running max rather than a `//=`
# first-sight assignment is deliberately idempotent regardless of how many times this loop runs
# (e.g. once per cycle of the same run) -- it can only ever move the counter up, never down, and
# a candidate whose durable value is already <= the in-session value (the common case on a
# second-or-later cycle of the same run, since the live charge site below flushes durably on
# every real dispatch) is a no-op.
#
# Also seeds `pending_dispatch_seed[$t]` (Item (b)'s durable, CROSS-invocation counterpart to the
# in-session plan_cache above): the recorded `{seq, phase, forced, dispatch_file, recorded_at}`
# of the last dispatch this task's durable guard file charged, or absent if none/never-recorded.
# Consumed at the charge site below, in the live per-task dispatch loop. UNCHANGED by the per-run
# cycle-budget contract above -- this ledger's own durability is orthogonal to the cycle-count
# budget.
#
# Unwind-support capture (`orchestrate-unwind-dispatch.sh`'s Phase 1 pre-image): also seeds
# `pd_prior_dsc[$t]`, the durable `dispatch_seq_counter` value as it stood BEFORE this run's own
# `--flush-seq` calls (both this task's own, at the live per-task charge site below, and any
# earlier aux-dispatch-emission flush for the SAME task, which runs between this loop and the live
# per-task loop). This loop is the earliest point in the whole script that reads a task's durable
# guard file, so capturing here — rather than re-reading `--seed` again immediately before the
# live charge site's own `--flush-seq` call — is what "move the read to before the earliest
# durable write" means in practice for this script.
declare -A pending_dispatch_seed=()
declare -A pd_prior_dsc=()
for t in "${task_args[@]}"; do
  [ -z "${project_names[$t]:-}" ] && continue
  _task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
  _seed_out=$(bash "$SCRIPT_DIR/orchestrate-loop-guard-init.sh" --seed "$_task_dir_abs" 2>/dev/null) || _seed_out=""
  _seeded_dsc=$(printf '%s' "$_seed_out" | jq -r '.dispatch_seq_counter // 0' 2>/dev/null) || _seeded_dsc=0
  case "$_seeded_dsc" in ''|*[!0-9]*) _seeded_dsc=0 ;; esac
  mt_set --argjson d "$_seeded_dsc" '.dispatch_seq_counter = ([.dispatch_seq_counter, $d] | max)'
  pd_prior_dsc[$t]="$_seeded_dsc"
  _seed_pending=$(printf '%s' "$_seed_out" | jq -c '.pending_dispatch // null' 2>/dev/null) || _seed_pending="null"
  [ "$_seed_pending" != "null" ] && pending_dispatch_seed[$t]="$_seed_pending"
done
mt_save

# ── AUX DECISION (Decision 2, Phase 5): choose, for every task named on the command line, which
# aux_dispatch[] row (if any) this cycle emits — read-only, computed identically for --dry-run and
# live (the shared-decision-section mandate this script's header already states). A task's
# blocker-research/drift-inspection CHAIN (its own dispatch file's JSON output, written by a PRIOR
# cycle's aux dispatch once it actually ran) takes priority over a fresh `aux_pending[t]` entry for
# the SAME task this cycle, and always produces a `plan-revision` row. Mutual exclusion between
# `drift-inspection` (base mode) and `divergence-audit` (hard mode) is asserted defensively even
# though it already holds by construction (postflight only ever writes one or the other, gated on
# the SAME `hard_mode` flag this whole invocation shares). ─────────────────────────────────────
declare -A aux_emit_kind=()             # t -> drift-inspection|blocker-research|plan-revision|divergence-audit
declare -A aux_emit_target=()
declare -A aux_emit_verbatim_goal=()
declare -A aux_emit_blocker_desc=()
declare -A aux_emit_revision_reason=()  # plan-revision only: blocker|drift
declare -A aux_emit_findings_summary=()
declare -A aux_emit_drift_pct=()
declare -A aux_emit_drift_summary=()
declare -A aux_emit_plan_path=()
declare -A aux_clear_pending=()         # t -> true: clear aux_pending[t] in the live-only half
declare -A aux_consume_blocker_file=()  # t -> true: rm .blocker-research.json in the live-only half
declare -A aux_consume_drift_file=()    # t -> true: rm .drift-inspection.json in the live-only half
declare -A aux_consume_probe_file=()    # t -> true: rm .probe-result.json in the live-only half
declare -A aux_emit_question=()         # probe only
declare -A aux_emit_due_layers=()       # scribe-pass only: comma-joined ext_name:layer_id pairs
declare -A aux_consume_scribe_file=()   # t -> true: rm .scribe-pending.json in the live-only half
# route_probe_answer is read by the build_args block forwarding --probe-answer to
# orchestrate-build-dispatch.sh for a plan-phase dispatch, same consumption shape as
# route_spec_from_report/route_plan_tier declared near apply_route_verdict_policy below.
declare -A route_probe_answer=()

for t in "${task_args[@]}"; do
  [ -z "${project_names[$t]:-}" ] && continue
  aux_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
  aux_blocker_file="${aux_task_dir_abs}/.blocker-research.json"
  aux_drift_file="${aux_task_dir_abs}/.drift-inspection.json"
  aux_probe_file="${aux_task_dir_abs}/.probe-result.json"

  # Probe carrier (confirm-then-clear success half): unlike blocker-research/drift-inspection,
  # a confirmed probe carrier does NOT chain into a further aux_dispatch[] row -- it just
  # threads its answer into whichever ordinary plan dispatch this task gets this cycle (the
  # build_args block below forwards it as --probe-answer). Priority over a fresh aux_pending[t]
  # entry for the same reason the blocker/drift carriers take priority above: a PRIOR cycle's
  # aux dispatch already ran and wrote this file, so it is consumed before any new pending entry
  # for the same task is even considered.
  if [ -f "$aux_probe_file" ] && jq empty "$aux_probe_file" 2>/dev/null; then
    route_probe_answer[$t]=$(jq -r '.answer // ""' "$aux_probe_file" 2>/dev/null) || route_probe_answer[$t]=""
    aux_consume_probe_file[$t]="true"
    aux_clear_pending[$t]="true"
    continue
  fi

  if [ -f "$aux_blocker_file" ] && jq empty "$aux_blocker_file" 2>/dev/null; then
    aux_emit_kind[$t]="plan-revision"
    aux_emit_revision_reason[$t]="blocker"
    aux_emit_blocker_desc[$t]=$(jq -r '.blocker_desc // "Unspecified blocker"' "$aux_blocker_file" 2>/dev/null) || aux_emit_blocker_desc[$t]="Unspecified blocker"
    aux_emit_findings_summary[$t]=$(jq -r '.summary // "No findings"' "$aux_blocker_file" 2>/dev/null) || aux_emit_findings_summary[$t]="No findings"
    aux_emit_plan_path[$t]=$(ls -1 "${aux_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1) || aux_emit_plan_path[$t]=""
    aux_consume_blocker_file[$t]="true"
    # Confirm-then-clear (the carrier-success half): a confirmed, parseable carrier clears any
    # outstanding blocker-research aux_pending[t] obligation for this task, so it is not
    # re-evaluated next cycle. Without this, the emission-time clear removed in the
    # blocker-research) case arm below would leave a confirmed carrier's obligation stale forever.
    aux_clear_pending[$t]="true"
    continue
  fi
  if [ -f "$aux_drift_file" ] && jq empty "$aux_drift_file" 2>/dev/null; then
    aux_consume_drift_file[$t]="true"
    aux_drift_pct=$(jq -r '.drift_pct // 0' "$aux_drift_file" 2>/dev/null) || aux_drift_pct=0
    aux_drift_over=$(awk -v p="$aux_drift_pct" 'BEGIN{ printf (p+0 > 0.30) ? "true" : "false" }' 2>/dev/null) || aux_drift_over="false"
    if [ "$aux_drift_over" = "true" ]; then
      aux_emit_kind[$t]="plan-revision"
      aux_emit_revision_reason[$t]="drift"
      aux_emit_drift_pct[$t]="$aux_drift_pct"
      aux_emit_drift_summary[$t]=$(jq -r '.summary // "No summary"' "$aux_drift_file" 2>/dev/null) || aux_emit_drift_summary[$t]="No summary"
      aux_emit_plan_path[$t]=$(ls -1 "${aux_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1) || aux_emit_plan_path[$t]=""
    else
      echo "[orchestrate] Drift check passed. Continuing." >&2
    fi
    continue
  fi

  aux_pending_json=$(mt_get_json --arg t "$t" '.aux_pending[$t] // null')
  [ "$aux_pending_json" = "null" ] && continue
  aux_kind=$(echo "$aux_pending_json" | jq -r '.kind // ""')

  if [ "$aux_kind" = "drift-inspection" ] && [ "$hard_mode" = "true" ]; then
    aux_clear_pending[$t]="true"
    continue
  fi
  if [ "$aux_kind" = "divergence-audit" ] && [ "$hard_mode" != "true" ]; then
    aux_clear_pending[$t]="true"
    continue
  fi

  case "$aux_kind" in
    drift-inspection)
      aux_cnt=$(mt_get --arg t "$t" '.drift_inspection_count[$t] // 0')
      if [ "$aux_cnt" -ge "$MAX_DRIFT_INSPECTIONS" ]; then
        echo "[orchestrate] MAX_DRIFT_INSPECTIONS ($MAX_DRIFT_INSPECTIONS) reached for task #$t this invocation — skipping the drift-inspection aux dispatch." >&2
        aux_clear_pending[$t]="true"
        continue
      fi
      aux_emit_kind[$t]="drift-inspection"
      aux_emit_plan_path[$t]=$(ls -1 "${aux_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1) || aux_emit_plan_path[$t]=""
      aux_clear_pending[$t]="true"
      ;;
    blocker-research)
      # Discharge guard, BEFORE the MAX_BLOCKER_ESCALATIONS check below: if this candidate's own
      # .orchestrator-handoff.json now has EVERY blockers[] entry discharged via clears_when
      # (scripts/lib/transient-blocker-lib.sh -- the same library orchestrate-triage-classify.sh's
      # partial branch reads), the pending blocker-research obligation this aux_pending[t] entry
      # represents is stale: the condition it was raised to research has already cleared on its
      # own, so emitting a fresh aux dispatch would just re-research something no longer true.
      # Clear aux_pending[t] without emitting a row and without touching blocker_escalation_count
      # -- nothing was escalated on this path, so the cap counter must not move.
      #
      # This guard reads transient_blocker_discharged_count directly rather than the triage
      # verdict, because the aux-emission loop (this section) runs BEFORE the classification step
      # further down in this script -- triage_group is not yet populated here. That ordering is
      # exactly why the shared library exists rather than a reordering of the two steps: both
      # consumers call the same read-only evaluator independently, at the point in the script
      # each one actually needs the answer.
      aux_handoff_path="${aux_task_dir_abs}/.orchestrator-handoff.json"
      if [ -f "$aux_handoff_path" ]; then
        aux_handoff_bc=$(jq -r '(.blockers // []) | length' "$aux_handoff_path" 2>/dev/null) || aux_handoff_bc=0
        case "$aux_handoff_bc" in ''|*[!0-9]*) aux_handoff_bc=0 ;; esac
        if [ "$aux_handoff_bc" -gt 0 ]; then
          aux_handoff_disc=$(transient_blocker_discharged_count "$aux_handoff_path" "$STATE_FILE" "$PROJECT_ROOT")
          case "$aux_handoff_disc" in ''|*[!0-9]*) aux_handoff_disc=0 ;; esac
          if [ "$aux_handoff_disc" -ge "$aux_handoff_bc" ]; then
            echo "[orchestrate] task #$t: every handoff blocker ($aux_handoff_bc) carries a satisfied clears_when predicate set -- the pending blocker-research obligation is stale; suppressing the aux dispatch without counting it as an escalation." >&2
            aux_clear_pending[$t]="true"
            continue
          fi
        fi
      fi
      aux_cnt=$(mt_get --arg t "$t" '.blocker_escalation_count[$t] // 0')
      if [ "$aux_cnt" -ge "$MAX_BLOCKER_ESCALATIONS" ]; then
        echo "[orchestrate] MAX_BLOCKER_ESCALATIONS ($MAX_BLOCKER_ESCALATIONS) reached for task #$t. Manual intervention required. Suggest: (1) /orchestrate $t --research, (2) /revise $t, (3) /orchestrate $t --implement." >&2
        # Audibility at the cap: the carrier never appeared across $MAX_BLOCKER_ESCALATIONS
        # confirm-then-clear cycles, so the give-up is surfaced in the emitted blocked[] array and
        # the durable issue log, not only on the stderr line above -- a reader of the run's own
        # output must be able to tell a chain that completed from one that evaporated.
        out_blocked_rows+=("$(jq -n -c --argjson t "$t" --argjson n "$aux_cnt" --argjson m "$MAX_BLOCKER_ESCALATIONS" --arg f "$aux_blocker_file" '{task: $t, reason: ("MAX_BLOCKER_ESCALATIONS reached (" + ($n|tostring) + "/" + ($m|tostring) + " blocker-research escalations) with no confirmed carrier at " + $f)}')")
        if [ "$dry_run" != "true" ]; then
          bash "${SCRIPT_DIR}/issue-record.sh" --task "$t" --kind issue --class "orchestration defect" \
            --severity blocking --phase implement \
            --what-happened "MAX_BLOCKER_ESCALATIONS reached ($aux_cnt/$MAX_BLOCKER_ESCALATIONS blocker-research escalations) for task #$t with no confirmed carrier at $aux_blocker_file; manual intervention required" \
            --resolution open --suggested-channel agent_system --session "$session_id" \
            >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
        fi
        aux_clear_pending[$t]="true"
        continue
      fi
      aux_emit_kind[$t]="blocker-research"
      aux_emit_blocker_desc[$t]=$(echo "$aux_pending_json" | jq -r '.blocker_desc // "Unspecified blocker"')
      # Confirm-then-clear: aux_pending[t] is deliberately left set here, not cleared at emission.
      # It is cleared only when a later cycle confirms a parseable .blocker-research.json carrier
      # (the carrier-success branch above) or when MAX_BLOCKER_ESCALATIONS is reached (the cap
      # branch above). This is the fix for the dead-drop-with-no-receipt failure mode: a fork that
      # returns without writing its carrier must not silently evaporate the obligation.
      ;;
    divergence-audit)
      aux_emit_kind[$t]="divergence-audit"
      aux_emit_target[$t]=$(echo "$aux_pending_json" | jq -r '.target // "unknown"')
      aux_emit_verbatim_goal[$t]=$(echo "$aux_pending_json" | jq -r '.verbatim_goal // ""')
      aux_clear_pending[$t]="true"
      ;;
    probe)
      # No cap check here, unlike drift-inspection/blocker-research above: MAX_PROBES is already
      # enforced once, at write time, by apply_route_verdict_policy's own probe-count admission
      # gate -- aux_pending[t].kind=="probe" is only ever written there after that gate passes,
      # and that same write is what bumps probe_count[$t]. Re-checking (or re-bumping) the same
      # counter here would double-gate against a single accepted probe and could make it never
      # actually dispatch (confirmed during implementation: a second check at >= MAX_PROBES=1
      # would immediately cancel the one probe the policy arm just admitted).
      #
      # Confirm-then-clear, exactly as blocker-research above: aux_pending[t] is deliberately
      # left set at emission (no aux_clear_pending[$t]="true" here). It clears only when a later
      # cycle confirms a parseable .probe-result.json carrier (the carrier branch above).
      aux_emit_kind[$t]="probe"
      aux_emit_question[$t]=$(echo "$aux_pending_json" | jq -r '.question // "Unspecified question"')
      ;;
    scribe-pass)
      # No cap check, no confirm-then-clear: per the implementation plan's own Decisions
      # ("queued at most once per carrier write, never re-queued on failure"), a scribe-pass
      # obligation is cleared the moment it is read here, whether or not the resulting aux
      # dispatch later succeeds. The durable .scribe-pending.json carrier this same
      # aux_pending[t] entry was written alongside (postflight-scribe-pass.sh) is consumed
      # (removed) in the SAME live-only pass below, so neither this cycle's own emission nor a
      # later /scribe N can double-dispatch the same obligation.
      aux_emit_kind[$t]="scribe-pass"
      aux_emit_due_layers[$t]=$(echo "$aux_pending_json" | jq -r '(.due_layers // []) | map(.ext_name + ":" + .layer_id) | join(",")')
      aux_clear_pending[$t]="true"
      aux_consume_scribe_file[$t]="true"
      ;;
    *)
      aux_clear_pending[$t]="true"
      continue
      ;;
  esac
done

# ── AUX EMISSION (Decision 2, Phase 5): build every aux_dispatch[] row decided above IMMEDIATELY,
# here, at the true top of the cycle — BEFORE the all-terminal check, the no-eligible circuit
# breaker, and every other early `emit_and_exit` call below. This placement is load-bearing, not
# cosmetic: a task can become failed_tasks/terminal-for-this-cycle PRECISELY BECAUSE it needs an
# aux escalation (a `blocked` verdict is charged to `failed_tasks` by
# orchestrate-cycle-postflight.sh's own WORK (j) in the SAME cycle its `blocker-research` signal
# is recorded), so building aux rows any later than this would let the all-terminal short-circuit
# silently swallow the very escalation that task needs. `--dry-run` renders the identical choice
# with no side effects; the live branch performs the real dispatch-file build, counter increments,
# and aux_pending/chain-marker consumption -- neither needs `skill-base.sh` or a `cd`, since
# `orchestrate-build-aux-dispatch.sh` resolves its own `SKILL_REPO_ROOT` independently as a
# subprocess. ─────────────────────────────────────────────────────────────────────────────────
aux_fixed_agent() {
  local kind="$1" t="$2"
  case "$kind" in
    drift-inspection|blocker-research|probe) echo "fork" ;;
    plan-revision) echo "reviser-agent" ;;
    divergence-audit) mt_get --arg t "$t" '.research_agents[$t] // "general-research-agent"' ;;
    scribe-pass) echo "scribe-agent" ;;
    *) echo "" ;;
  esac
}

if [ "$dry_run" = "true" ]; then
  for t in "${task_args[@]}"; do
    [ -z "${aux_emit_kind[$t]:-}" ] && continue
    aux_agent=$(aux_fixed_agent "${aux_emit_kind[$t]}" "$t")
    out_aux_dispatch_rows+=("$(jq -n -c --argjson t "$t" --arg k "${aux_emit_kind[$t]}" --arg a "$aux_agent" \
      '{task: $t, kind: $k, agent: $a, model: null, dispatch_file: null, orchestrator_mode: false}')")
  done
else
  for t in "${task_args[@]}"; do
    [ -z "${aux_emit_kind[$t]:-}" ] && continue
    aux_kind="${aux_emit_kind[$t]}"
    aux_dispatch_seq=$(mt_get '(.dispatch_seq_counter // 0) + 1')
    aux_dispatch_start_ts=$(date -u +%s)
    mt_set --argjson seq "$aux_dispatch_seq" '.dispatch_seq_counter = $seq'
    # Durable dispatch_seq_counter persistence (same guarantee as the main per-task dispatch
    # loop below, and the SAME reason this call site cannot instead use skill-base.sh's
    # skill_orchestrate_mint_dispatch_seq: this whole aux-emission section runs BEFORE
    # skill-base.sh is sourced later in this script -- see this section's own header comment
    # ("neither needs skill-base.sh or a cd"). --flush-seq is the uniform mechanism used at BOTH
    # mint sites instead, so a repeated dispatch_seq across separate /orchestrate runs can never
    # happen regardless of which loop minted it.
    aux_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
    bash "$SCRIPT_DIR/orchestrate-loop-guard-init.sh" --flush-seq "$aux_task_dir_abs" "$aux_dispatch_seq" >/dev/null 2>&1 || true

    build_aux_args=(--session "$session_id" --seq "$aux_dispatch_seq" --dispatch-start-ts "$aux_dispatch_start_ts")
    case "$aux_kind" in
      drift-inspection)
        build_aux_args+=(--plan-path "${aux_emit_plan_path[$t]:-}")
        ;;
      blocker-research)
        build_aux_args+=(--blocker-desc "${aux_emit_blocker_desc[$t]:-Unspecified blocker}")
        ;;
      plan-revision)
        build_aux_args+=(--revision-reason "${aux_emit_revision_reason[$t]}" --plan-path "${aux_emit_plan_path[$t]:-}")
        if [ "${aux_emit_revision_reason[$t]}" = "blocker" ]; then
          build_aux_args+=(--blocker-desc "${aux_emit_blocker_desc[$t]:-Unspecified blocker}" --findings-summary "${aux_emit_findings_summary[$t]:-No findings}")
        else
          build_aux_args+=(--drift-pct "${aux_emit_drift_pct[$t]:-0}" --drift-summary "${aux_emit_drift_summary[$t]:-No summary}")
        fi
        ;;
      divergence-audit)
        aux_research_agent=$(mt_get --arg t "$t" '.research_agents[$t] // "general-research-agent"')
        build_aux_args+=(--target "${aux_emit_target[$t]:-unknown}" --verbatim-goal "${aux_emit_verbatim_goal[$t]:-}" --research-agent "$aux_research_agent")
        ;;
      probe)
        build_aux_args+=(--probe-question "${aux_emit_question[$t]:-Unspecified question}")
        ;;
      scribe-pass)
        build_aux_args+=(--due-layers "${aux_emit_due_layers[$t]:-}")
        ;;
    esac

    if run_capture_stdout aux_dispatch_json bash "$SCRIPT_DIR/orchestrate-build-aux-dispatch.sh" "$t" "$aux_kind" "${build_aux_args[@]}"; then
      aux_build_exit=0
    else
      aux_build_exit=$?
    fi
    if [ "$aux_build_exit" -ne 0 ]; then
      echo "[orchestrate] WARNING: orchestrate-build-aux-dispatch.sh failed for task #$t kind=$aux_kind (exit $aux_build_exit): ${CAPTURE_DIAG:-$aux_dispatch_json}" >&2
      continue
    fi
    aux_file=$(echo "$aux_dispatch_json" | jq -r '.dispatch_file')
    aux_agent=$(echo "$aux_dispatch_json" | jq -r '.agent')
    aux_model=$(echo "$aux_dispatch_json" | jq -r '.model')
    [ -z "$aux_model" ] && aux_model_json="null" || aux_model_json="\"$aux_model\""

    out_aux_dispatch_rows+=("$(jq -n -c --argjson t "$t" --arg k "$aux_kind" --arg a "$aux_agent" \
      --argjson m "$aux_model_json" --arg df "$aux_file" \
      '{task: $t, kind: $k, agent: $a, model: $m, dispatch_file: $df, orchestrator_mode: false}')")

    case "$aux_kind" in
      drift-inspection)
        aux_new_cnt=$(mt_get --arg t "$t" '((.drift_inspection_count[$t] // 0) + 1)')
        mt_set --arg t "$t" --argjson v "$aux_new_cnt" '.drift_inspection_count[$t] = $v'
        ;;
      blocker-research)
        aux_new_cnt=$(mt_get --arg t "$t" '((.blocker_escalation_count[$t] // 0) + 1)')
        mt_set --arg t "$t" --argjson v "$aux_new_cnt" '.blocker_escalation_count[$t] = $v'
        ;;
    esac
  done
  # Consume aux_pending[t] and any chain marker file for every task decided above, whether a row
  # was actually built or the cap/mutual-exclusion guard suppressed it — a suppressed entry must
  # not be re-evaluated every subsequent cycle of this SAME invocation. EXCEPTION: a
  # blocker-research entry that was emitted (not suppressed) is deliberately NOT in
  # aux_clear_pending here (confirm-then-clear) — it is re-evaluated every subsequent cycle of
  # this invocation until a confirmed carrier clears it (the carrier-success branch above) or the
  # escalation cap is reached (the cap branch above), so it is correctly re-emitted rather than
  # dropped if the aux fork returns without writing its carrier.
  for t in "${task_args[@]}"; do
    if [ "${aux_clear_pending[$t]:-}" = "true" ]; then
      mt_set --arg t "$t" 'del(.aux_pending[$t])'
    fi
    if [ "${aux_consume_blocker_file[$t]:-}" = "true" ]; then
      aux_task_dir_abs2="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
      rm -f "${aux_task_dir_abs2}/.blocker-research.json"
    fi
    if [ "${aux_consume_drift_file[$t]:-}" = "true" ]; then
      aux_task_dir_abs2="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
      rm -f "${aux_task_dir_abs2}/.drift-inspection.json"
    fi
    if [ "${aux_consume_probe_file[$t]:-}" = "true" ]; then
      aux_task_dir_abs2="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
      rm -f "${aux_task_dir_abs2}/.probe-result.json"
    fi
    if [ "${aux_consume_scribe_file[$t]:-}" = "true" ]; then
      aux_task_dir_abs2="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"
      rm -f "${aux_task_dir_abs2}/.scribe-pending.json"
    fi
  done
  mt_save
fi

# is_terminal_status(): extracted to scripts/lib/task-classification-lib.sh (sourced above).

deferred_deploy_checkpoint_json=$(mt_get_json '.deferred_deploy_checkpoint')
failed_tasks_json=$(mt_get_json '.failed_tasks')
identical_dispatch_halted_json=$(mt_get_json '.identical_dispatch_halted')
# in_json_array(): extracted to scripts/lib/task-classification-lib.sh (sourced above).

# task_has_forced_phase(): extracted to scripts/lib/task-classification-lib.sh (sourced above).

# compute_dependency_verdict(): the single source of truth for the dependency verdict on one
# task. Reads the task number as $1 plus the surrounding globals already in scope at this point
# in the cycle (dependency_lists, failed_tasks_json, task_args, lookup_project,
# is_terminal_status), and sets its five results as named globals the caller reads --
# all_preds_done, has_failed_pred, dangling_preds, pending_preds_in_batch and
# pending_preds_out_of_batch -- exactly as the inline block it replaces did, so every existing
# caller needs no further change. Two callers: the eligibility pass in section (c) below, and the
# re-derivation step this cycle's own per-session state re-evaluation runs ahead of section (b).
# Never duplicate this predicate inline a second time; add a third caller instead.
compute_dependency_verdict() {
  local _cdv_t="$1" _cdv_deps _cdv_dep_count _cdv_d _cdv_d_entry _cdv_d_status _cdv_dl_rc
  _cdv_deps="${dependency_lists[$_cdv_t]}"
  _cdv_dep_count=$(echo "$_cdv_deps" | jq 'length')
  all_preds_done=true
  has_failed_pred=false
  dangling_preds=""
  pending_preds_in_batch=""
  pending_preds_out_of_batch=""
  if [ "$_cdv_dep_count" -gt 0 ]; then
    while IFS= read -r _cdv_d; do
      [ -z "$_cdv_d" ] && continue
      _cdv_d_entry=$(lookup_project "$_cdv_d") || _cdv_d_entry=""
      _cdv_d_status=$(echo "${_cdv_d_entry:-null}" | jq -r '.status // ""' 2>/dev/null) || _cdv_d_status=""
      # Delegates the terminal/completed distinction to the shared predicate
      # (scripts/lib/dependency-liveness-lib.sh) so this reader and generate-todo.sh's derived-
      # BLOCKED render cannot drift apart (docs/architecture/task-status-model.md). Exit 0 =
      # discharged (completed; an EMPTY _cdv_d_status never reaches this call, since an empty
      # status here means lookup_project found no live entry at all -- that is this function's
      # OWN separate dangling/archived-resolution branch below, not this predicate's "not found"
      # case, which is specific to dependency_liveness_check_task()'s own state.json-only walk).
      # Exit 2 = permanent (non-completed terminal: abandoned|expanded). Exit 1 = ordinary live
      # wait -- falls through to the unchanged failed_tasks_json/dangling/batch-membership logic
      # below, exactly as before.
      if [ -n "$_cdv_d_status" ]; then
        # The guarded `&& ... || ...` form (never a bare call followed by `_cdv_dl_rc=$?` on its
        # own line) is load-bearing under this script's own `set -e`: a bare nonzero-returning
        # statement at top level trips -e immediately, before the next line ever assigns the rc.
        dependency_liveness_classify_status "$_cdv_d_status" && _cdv_dl_rc=0 || _cdv_dl_rc=$?
        if [ "$_cdv_dl_rc" -eq 0 ]; then
          continue
        elif [ "$_cdv_dl_rc" -eq 2 ]; then
          has_failed_pred=true
          continue
        fi
      fi
      if in_json_array "$_cdv_d" "$failed_tasks_json"; then
        has_failed_pred=true
        continue
      fi
      # A dependency that resolves in NEITHER active_projects NOR the archive is dangling: the
      # number names no task this repo knows about (a hand-edited dependencies[], a vault
      # renumber, a deleted task). Never let it masquerade as "predecessor still in flight" and
      # drop the task silently — that is exactly how the archived-dependency defect stayed
      # invisible. Report it in blocked[] with the offending numbers named.
      if [ -z "$_cdv_d_entry" ]; then
        dangling_preds="${dangling_preds:+${dangling_preds},}${_cdv_d}"
        continue
      fi
      # The predecessor is live and non-terminal. Classify it by BATCH MEMBERSHIP, because the
      # two cases have opposite operator meanings and only one of them is a defect to surface:
      #   in-batch     -> ordinary wave ordering. A later cycle of THIS run will dispatch the
      #                   predecessor and then this task becomes eligible. Stay silent.
      #   out-of-batch -> this task can NEVER become eligible this run, because nothing in the
      #                   batch will ever advance that predecessor. Surfaced in blocked[] below.
      if printf '%s\n' "${task_args[@]}" | grep -qxF "$_cdv_d"; then
        pending_preds_in_batch="${pending_preds_in_batch:+${pending_preds_in_batch},}${_cdv_d}"
      else
        pending_preds_out_of_batch="${pending_preds_out_of_batch:+${pending_preds_out_of_batch},}${_cdv_d}"
      fi
      all_preds_done=false
    done < <(echo "$_cdv_deps" | jq -r '.[]')
  fi
}

# ── (a3) Dependency-tagged failed_tasks re-derivation ─────────────────────────────────────────────
# Re-derive every DEPENDENCY-TAGGED failed_tasks entry from CURRENT specs/state.json before
# section (b)'s all-terminal check or section (c)'s eligibility pass ever run. This step exists
# specifically because (b)'s emit_and_exit can fire and return before (c) ever runs on a
# fully-terminal-or-failed batch -- the exact measured defect: a task charged into failed_tasks by
# a dependency verdict that was later fixed in specs/state.json stayed excluded for the rest of
# the session, and the batch reported the all_terminal SUCCESS verdict with dispatch[], deferred[]
# and blocked[] all empty, naming nothing.
#
# Gated STRICTLY on the provenance tag written at the one re-derivable charge site below
# (`.failed_tasks_cause[$t] == "dependency"`). An entry with any other cause -- including an
# ABSENT tag, which reads as JSON null and never equals the string "dependency" -- is NEVER
# touched here and stays excluded for the rest of this session by design: those four other
# causes (needs_human; an off-schema/failed/blocked dispatch verdict; the MAX_INFRA_FAILURES cap;
# a generic verdict=="failed") are judgments about THIS session's own dispatch history, not a
# pure function of repository state, so re-checking them would risk wrongly un-charging an entry
# whose real cause has nothing to do with dependencies. See
# docs/architecture/orchestrate-state-machine.md's "What may be charged to failed_tasks, and by
# whom" section for the full reconsidered/permanent classification by charge site.
#
# Iterated to a FIXED POINT, bounded by the number of failed_tasks members, so a dependent task
# whose charged predecessor is retracted in THIS SAME cycle is retracted too, rather than waiting
# one more cycle and meanwhile emitting a misleading "predecessor failed" blocked[] row.
failed_tasks_cause_json=$(mt_get_json '.failed_tasks_cause')
_fts_bound=$(echo "$failed_tasks_json" | jq 'length')
_fts_pass=0
while [ "$_fts_pass" -le "$_fts_bound" ]; do
  _fts_pass=$((_fts_pass + 1))
  _fts_retracted_this_pass=false
  for t in "${task_args[@]}"; do
    if is_terminal_status "${current_statuses[$t]}"; then continue; fi
    if ! in_json_array "$t" "$failed_tasks_json"; then continue; fi
    _fts_cause=$(echo "$failed_tasks_cause_json" | jq -r --arg t "$t" '.[$t] // ""')
    [ "$_fts_cause" != "dependency" ] && continue
    compute_dependency_verdict "$t"
    if [ "$has_failed_pred" != "true" ]; then
      # The charging cause is gone: retract the entry AND its provenance tag together, in one
      # write, so they can never disagree -- the same discipline the charge site itself follows.
      mt_set --arg t "$t" '.failed_tasks = (.failed_tasks - [($t|tonumber)]) | del(.failed_tasks_cause[$t])'
      failed_tasks_json=$(mt_get_json '.failed_tasks')
      failed_tasks_cause_json=$(mt_get_json '.failed_tasks_cause')
      echo "[orchestrate] retracted task $t from failed_tasks: the dependency charging cause no longer holds" >&2
      _fts_retracted_this_pass=true
    fi
  done
  [ "$_fts_retracted_this_pass" = "false" ] && break
done
mt_save

# Reaffirmation: every failed_tasks member STILL excluded after the fixed point above emits a
# reasoned blocked[] row THIS cycle -- mirroring the pattern the three other exclusion mechanisms
# in this script already use (MAX_INFRA_FAILURES, the shared cycle-budget pool, the
# identical-dispatch convergence guard) -- so all_terminal can never again be reported with
# dispatch[], deferred[] and blocked[] all empty while a non-terminal, excluded task sits silent.
# Section (c)'s own `continue` on a failed_tasks member (below) means this is the ONLY row a
# persisted exclusion emits per cycle; it is never duplicated there.
for t in "${task_args[@]}"; do
  if is_terminal_status "${current_statuses[$t]}"; then continue; fi
  if ! in_json_array "$t" "$failed_tasks_json"; then continue; fi
  _fts_cause=$(echo "$failed_tasks_cause_json" | jq -r --arg t "$t" '.[$t] // ""')
  if [ "$_fts_cause" = "dependency" ]; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed"}')")
  else
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "excluded by failed_tasks from earlier this session (not a dependency cause, so not re-derived); permanent for the rest of this session -- re-invoke /orchestrate with a fresh session to retry"}')")
  fi
done

# ── (b) All-terminal check ───────────────────────────────────────────────────────────────────────
# Contract: only an explicitly forced phase may admit a terminal task past this check. An
# `/orchestrate` invocation with no forcing flag on a fully terminal set must still stop here.
all_done=true
for t in "${task_args[@]}"; do
  if is_terminal_status "${current_statuses[$t]}" && ! task_has_forced_phase "$t"; then continue; fi
  if in_json_array "$t" "$failed_tasks_json"; then continue; fi
  if in_json_array "$t" "$deferred_deploy_checkpoint_json"; then continue; fi
  all_done=false
  break
done
if [ "$all_done" = "true" ]; then
  stop_reason="all_terminal"
  stop_message="Every task is terminal, failed, or excluded by the redeploy checkpoint; nothing left to do."
  emit_and_exit "$cycle_count"
fi

# ── (c) Eligibility ───────────────────────────────────────────────────────────────────────────────
# Same contract as (b) immediately above: only an explicitly forced phase may admit a terminal
# task into eligible_tasks; ordinary dispatch never can.
declare -a eligible_tasks=()
declare -A budget_blocked_tasks=()
for t in "${task_args[@]}"; do
  if is_terminal_status "${current_statuses[$t]}" && ! task_has_forced_phase "$t"; then continue; fi
  if in_json_array "$t" "$failed_tasks_json"; then continue; fi
  if in_json_array "$t" "$deferred_deploy_checkpoint_json"; then continue; fi
  # Fix 2: a task the identical-dispatch convergence guard halted earlier THIS run is excluded
  # from the rest of the run's eligibility pass, emitting the same blocked[] reason every
  # subsequent cycle so the exclusion stays visible rather than silent.
  if in_json_array "$t" "$identical_dispatch_halted_json"; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "identical-dispatch convergence guard: dispatch content matched the previous dispatch twice in a row earlier this run; halted for the rest of this run -- re-invoke /orchestrate to continue"}')")
    continue
  fi

  compute_dependency_verdict "$t"

  if [ "$has_failed_pred" = "true" ]; then
    # This is the one `failed_tasks` write site whose cause is a pure function of current
    # repository state (the dependency verdict, recomputed above from `dependency_lists`, which
    # is itself re-read fresh from specs/state.json every cycle). The `"dependency"` tag below is
    # what gates re-derivation: it is written in the SAME mt_set call that appends the task
    # number, so the entry and its provenance can never disagree. An entry written at any of the
    # other four `.failed_tasks` sites gets no tag, reads back as JSON `null`, and is therefore
    # fail-safe-permanent-for-the-session with no edit needed at those sites.
    mt_set --arg t "$t" '.failed_tasks = ((.failed_tasks + [($t|tonumber)]) | unique) | .failed_tasks_cause[$t] = "dependency"'
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed"}')")
    continue
  fi
  if [ -n "$dangling_preds" ]; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg d "$dangling_preds" '{task: $t, reason: ("dependencies[] names task(s) " + $d + " that resolve in neither active_projects nor the archive; fix or drop the dangling edge before this task can be dispatched")}')")
    continue
  fi
  # An out-of-batch live predecessor with NO in-batch live predecessor means no cycle of this run
  # can ever make this task eligible. Report it rather than dropping it silently: the aggregate
  # `no_eligible_stuck` stop message names no task and no predecessor, so an operator running
  # `/orchestrate N` on a task whose predecessor is merely open saw a bare "waiting for next
  # cycle" with nothing to act on. This is the live-predecessor twin of the archived-dependency
  # defect the dangling_preds branch above was added for; that fix covered the resolve-to-nothing
  # case and left this one silent.
  if [ -n "$pending_preds_out_of_batch" ] && [ -z "$pending_preds_in_batch" ]; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg d "$pending_preds_out_of_batch" '{task: $t, reason: ("dependencies[] names non-terminal task(s) " + $d + " that are not in this batch; no cycle of this run can advance them, so this task cannot be dispatched -- add them to the invocation (e.g. /orchestrate " + $d + "," + ($t|tostring) + "), complete them first, or drop the edge")}')")
    continue
  fi
  if [ "$all_preds_done" != "true" ]; then
    continue
  fi

  # MAX_INFRA_FAILURES accounting (WORK k, flat per task — see
  # context/patterns/infra-failure-discrimination.md): the counter itself is incremented only by
  # the (not-yet-built) postflight composer's corroborated-transport-failure detection, so this
  # is a dormant no-op today; the exclusion mechanism is ready for when it starts populating
  # infra_failures. There is no budget-override flag any more, for this gate or for MAX_CYCLES
  # below -- re-invoking /orchestrate is the only way to continue.
  if [ "${infra_failure_counts[$t]:-0}" -ge "$MAX_INFRA_FAILURES" ]; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --argjson n "${infra_failure_counts[$t]}" --argjson m "$MAX_INFRA_FAILURES" '{task: $t, reason: ("MAX_INFRA_FAILURES reached (" + ($n|tostring) + "/" + ($m|tostring) + " corroborated Agent-tool transport/API failures)")}')")
    # Loop-guard exhaustion: today's only durable trace is the blocked row above, which is
    # per-run scratch state, not a per-task durable record. --task (not --task-dir): this site
    # holds only the bare task number $t, no task directory.
    if [ "$dry_run" != "true" ]; then
      bash "${SCRIPT_DIR}/issue-record.sh" --task "$t" --kind issue --class "resource/OOM including misdiagnosis" \
        --severity blocking --phase implement \
        --what-happened "MAX_INFRA_FAILURES reached (${infra_failure_counts[$t]:-0}/${MAX_INFRA_FAILURES} corroborated Agent-tool transport/API failures); task blocked for the remainder of this run" \
        --resolution open --suggested-channel agent_system --session "$session_id" \
        >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
    fi
    continue
  fi

  # Decision (a) — per-RUN cycle budget, drawn from the SHARED BATCH POOL: the sum of every
  # task's cycle_counts (each starting at zero every run per the (a2) contract above) against
  # .batch_cycle_budget. How that pool is sized -- and why it is the REGISTERED batch width, not
  # this call's positional count -- is stated once, at the "INVARIANT: the shared work-cycle
  # pool" block where it is written; this gate only reads it. A task may therefore spend more
  # than its own contribution when a sibling needs fewer; the pool, not the task, is the bound.
  # There is no budget-override flag any more, and no override branch:
  # an exhausted per-run budget is a hard stop for this run, and re-invoking /orchestrate (which
  # starts a fresh run, hence a fresh zero-valued cycle count) is the explicit, only way to
  # continue. This replaces the former archive-the-durable-guard-and-reset override branch, which
  # is retired along with the flag that used to authorize it.
  _pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')
  _pool_budget=$(mt_get '.batch_cycle_budget // 0')
  if [ "$_pool_used" -ge "$_pool_budget" ]; then
    budget_blocked_tasks[$t]=1
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --argjson n "$_pool_used" --argjson m "$_pool_budget" '{task: $t, reason: ("MAX_CYCLES reached (" + ($n|tostring) + "/" + ($m|tostring) + " shared batch work cycles for this run); re-invoke /orchestrate to continue")}')")
    # Loop-guard exhaustion: today's only durable trace is the blocked row above, which is
    # per-run scratch state, not a per-task durable record. --task (not --task-dir): this site
    # holds only the bare task number $t, no task directory.
    if [ "$dry_run" != "true" ]; then
      bash "${SCRIPT_DIR}/issue-record.sh" --task "$t" --kind issue --class "cost-forced exclusion or substituted verification" \
        --severity costly --phase implement \
        --what-happened "MAX_CYCLES reached (${_pool_used}/${_pool_budget} shared batch work cycles for this run); task blocked for the remainder of this run, re-invoke /orchestrate to continue" \
        --resolution open --suggested-channel agent_system --session "$session_id" \
        >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
    fi
    continue
  fi

  eligible_tasks+=("$t")
done
mt_save
failed_tasks_json=$(mt_get_json '.failed_tasks')

# ── No-eligible circuit breaker ──────────────────────────────────────────────────────────────────
if [ "${#eligible_tasks[@]}" -eq 0 ]; then
  any_stuck=false
  any_stuck_not_budget=false
  for t in "${task_args[@]}"; do
    is_terminal_status "${current_statuses[$t]}" && continue
    in_json_array "$t" "$failed_tasks_json" && continue
    in_json_array "$t" "$deferred_deploy_checkpoint_json" && continue
    any_stuck=true
    [ -z "${budget_blocked_tasks[$t]:-}" ] && any_stuck_not_budget=true
  done
  if [ "$any_stuck" = "true" ] && [ "$any_stuck_not_budget" != "true" ]; then
    # Decision 1: EVERY non-terminal task was excluded specifically for budget exhaustion this
    # cycle — the batch-wide stop this reduces to for a batch of one, matching single-task Stage
    # 2's own MAX_CYCLES refusal exactly.
    stop_reason="max_cycles"
    stop_message="Every remaining task has reached its own per-task work-cycle budget for this run; re-invoke /orchestrate to continue."
  elif [ "$any_stuck" = "true" ]; then
    stop_reason="no_eligible_stuck"
    stop_message="No task is eligible this cycle (all remaining tasks are waiting on in-progress predecessors); waiting for next cycle."
  fi
  emit_and_exit "$cycle_count"
fi

# ── (e) Classification (triage-classify.sh, called once, reused for both phase-map and grouping) ──
triage_classify_args=(mt)
[ -n "${effort_flag:-}" ] && triage_classify_args=(--effort "$effort_flag" mt)
if run_capture_stdout triage_ndjson bash "$SCRIPT_DIR/orchestrate-triage-classify.sh" "${triage_classify_args[@]}" "${eligible_tasks[@]}"; then
  triage_exit=0
else
  triage_exit=$?
fi
declare -A triage_group=()
declare -A triage_reason=()
if [ "$triage_exit" -ne 0 ]; then
  echo "[orchestrate] WARNING: orchestrate-triage-classify.sh degraded (exit $triage_exit); falling back to the inline Phase-grouping table per task." >&2
  for t in "${eligible_tasks[@]}"; do
    st="${current_statuses[$t]}"
    case "$st" in
      # not_started is EFFORT-CONDITIONAL (research-first default, inverted from plan-first --
      # see orchestrate-triage-classify.sh's own header table and the identical live jq row this
      # fallback must stay in lockstep with; the Group 13 parity fixture in
      # tests/test-orchestrate-cycle-plan.sh asserts both effort variants agree with the live
      # classifier). researching stays in the research arm -- that row is load-bearing for the
      # needs_research return path (a task a planner sent back for research must re-enter
      # research, not plan) and is NEVER skipped by --fast (only not_started reads effort).
      # researched/planning are unaffected by effort and still route to plan.
      not_started) if [ "${effort_flag:-}" = "fast" ]; then triage_group[$t]="plan"; else triage_group[$t]="research"; fi ;;
      researching) triage_group[$t]="research" ;;
      researched|planning) triage_group[$t]="plan" ;;
      planned|implementing|partial) triage_group[$t]="implement" ;;
      blocked) triage_group[$t]="needs_human" ;;
      *) triage_group[$t]="skip" ;;
    esac
    triage_reason[$t]="fallback classification (triage-classify.sh degraded): status ${st:-unknown}"
  done
else
  # shellcheck disable=SC2154 # triage_ndjson is assigned above via run_capture_stdout's
  # printf -v indirection ("$__outvar"), which shellcheck cannot trace statically.
  while IFS= read -r row; do
    [ -z "$row" ] && continue
    rt=$(echo "$row" | jq -r '.task_number')
    triage_group[$rt]=$(echo "$row" | jq -r '.group')
    triage_reason[$rt]=$(echo "$row" | jq -r '.reason')
  done <<< "$triage_ndjson"
fi

# ── Post-triage override: withhold implement readmission while a blocker-research obligation is
# outstanding. A candidate that either engine above routed to `implement` -- including
# orchestrate-triage-classify.sh's own `blocked`-discharge arm, which readmits a discharged
# `blocked` candidate by its previous_status -- is overridden back to `needs_human` while
# aux_pending[t].kind == "blocker-research" is still set: the confirm-then-clear obligation from a
# blocker-research aux round that has not yet been confirmed by a parseable carrier or capped out.
# This override lives HERE, in this post-triage seam, rather than inside
# orchestrate-triage-classify.sh or its own blocked-discharge arm, because that script reads only
# specs/state.json and a candidate's own .orchestrator-handoff.json per its own header and never
# opens the per-invocation multi-task state file where aux_pending lives. Placing it here also
# applies it identically to whichever engine (live classifier or the degraded fallback table
# above) produced the base verdict, so NEITHER routing table itself is changed and the two stay in
# agreement (the Group 13 parity fixture is unaffected). An explicit forcing-flag override (the
# force_phases consumption step immediately below) still admits one dispatch regardless of this
# override, because the forced branch never consults triage_group[$t] at all.
for t in "${eligible_tasks[@]}"; do
  if [ "${triage_group[$t]:-}" = "implement" ]; then
    aux_obligation_kind=$(mt_get --arg t "$t" '.aux_pending[$t].kind // ""')
    if [ "$aux_obligation_kind" = "blocker-research" ]; then
      triage_group[$t]="needs_human"
      triage_reason[$t]="withholding implement dispatch for task #$t: an unconfirmed blocker-research obligation is outstanding (aux_pending[$t].kind == blocker-research) -- a plan revision is owed before this task is implement-eligible again"
    fi
  fi
done

# ── Route-verdict policy: map a task's already-persisted route_verdict (specs/state.json) onto
# an override of triage_group[$t] -- a SECOND post-triage override seam, placed strictly AFTER
# the blocker-research override above and strictly BEFORE the force_phases consumption step
# below, so an explicit forcing flag structurally bypasses it exactly as it already bypasses the
# blocker-research override (the forced branch at (f) never consults triage_group[$t] at all).
#
# apply_route_verdict_policy reads ONLY specs/state.json (via the route_verdicts/
# route_verdict_histories/effort_budgets/depth_budgets/route_verdict_usages maps populated in the
# (a) slurp loop above) plus this invocation's own multi-task state file (mt_json, via mt_get/
# mt_set); it never edits orchestrate-triage-classify.sh's live routing table nor the degraded
# fallback table above -- both stay byte-identical for the no-verdict case, which is every task
# today (no agent emits a route_verdict yet; see docs/architecture/orchestrate-state-machine.md's
# Route-Verdict Policy section for the full design and the recorded --fast decision).
#
# Every proposal is validated against the effort budget, the depth budget and admission before
# it is acted on. A refusal is recorded by route_verdict_policy_refuse() (defined immediately
# below) with the refusing gate's name, leaving triage_group[$t] exactly as the classifier set
# it (the default linear move) -- the refusal is audit trail, never itself a routing decision.
#
# route_verdict_policy_refuse <t> <gate-name> <verdict> <phase> -- the single refusal writer.
# Appends one `route_verdict_history` entry (disposition `refused:<gate-name>`, Phase 1's pinned
# shape) via the direct state-write.sh precedent this same script already uses at its
# identical-dispatch-halt restore filter, trimmed to the same last-10 bound the accept path
# uses. The entry's own `dispatch_seq` is `pd_prior_dsc[$t]` -- the durable dispatch_seq_counter
# value as it stood before this run's own writes (seeded well before the triage call; see this
# phase's own Scope Hypothesis) -- not the (possibly unresolvable) verdict_seq the caller was
# responding to, so this one mechanism covers every refusal uniformly, including the
# unresolvable-verdict_seq case where no originating seq exists to reuse. Also sets
# route_verdict_usage.consumed_seq to that same value, so a refused verdict is never re-proposed
# next cycle. Mirrors the refusal into the mt.route_verdicts row Phase 2 already writes for
# accepted overrides. Never touches triage_group[$t]; only sets triage_reason[$t] and emits one
# `[orchestrate]` stderr line so the refusal is audible in the cycle output.
route_verdict_policy_refuse() {
  local t="$1" gate="$2" verdict="$3" rphase="$4"
  local seq="${pd_prior_dsc[$t]:-0}"
  local disposition="refused:${gate}"
  local from_group="${triage_group[$t]:-}"

  echo "[orchestrate] ROUTE-VERDICT REFUSED: task #$t verdict '$verdict' (round: ${rphase:-unknown}) refused by gate '$gate' -- taking the default linear move ('$from_group' unchanged)." >&2
  triage_reason[$t]="route-verdict policy: refused verdict '$verdict' (round: ${rphase:-unknown}) by gate '$gate' -- default linear move taken"

  mt_set --argjson t "$t" --arg v "$verdict" --arg ph "${rphase:-}" --arg fg "$from_group" --arg d "$disposition" \
    '.route_verdicts += [{task: $t, verdict: $v, phase: $ph, from_group: $fg, to_group: $fg, disposition: $d}]'

  # Durable write guarded by dry_run, matching every other specs/state.json mutation in this
  # script -- the in-memory triage_group/triage_reason/mt.route_verdicts above are what --dry-run
  # previews (unconditional, so the preview is accurate), but a dry run must never persist.
  if [ "$dry_run" != "true" ]; then
    bash "$SCRIPT_DIR/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)) |= (
        .route_verdict_history = (((.route_verdict_history // []) + [{verdict: $v, phase: $ph, dispatch_seq: $seq, timestamp: $ts, disposition: $d}]) | .[-10:])
        | .route_verdict_usage.consumed_seq = $seq
      )' \
      --session-id "$session_id" \
      --argjson num "$t" \
      --arg v "$verdict" \
      --arg ph "${rphase:-}" \
      --argjson seq "$seq" \
      --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --arg d "$disposition" \
      || echo "[orchestrate] WARNING: route-verdict policy could not persist the refusal for task #$t (gate '$gate'; non-fatal)." >&2
  fi
}

apply_route_verdict_policy() {
  local t="$1"
  local rv="${route_verdicts[$t]:-null}"
  # No-verdict short-circuit FIRST: leaves triage_group[$t] and triage_reason[$t] untouched.
  [ "$rv" = "null" ] && return 0
  # A needs_human group is never overridden by a verdict -- the blocker-research withhold above
  # (or triage-classify.sh's own blocked-discharge arm) already takes precedence.
  [ "${triage_group[$t]:-}" = "needs_human" ] && return 0

  local verdict
  verdict=$(echo "$rv" | jq -r '.verdict // ""')
  [ -z "$verdict" ] && return 0

  local hist="${route_verdict_histories[$t]:-[]}"
  local verdict_seq
  verdict_seq=$(echo "$hist" | jq -r '(.[-1].dispatch_seq // "null")')
  local rphase
  rphase=$(echo "$hist" | jq -r '(.[-1].phase // "")')
  if [ "$verdict_seq" = "null" ] || [ -z "$verdict_seq" ]; then
    # Unresolvable verdict_seq (history absent, or its last entry carries no dispatch_seq): named
    # refusal, using pd_prior_dsc[$t] (the only dispatch_seq this function has in hand here) for
    # the written entry's own seq -- see route_verdict_policy_refuse's header for why that is
    # always the right source, not just for this one case.
    #
    # NOTE: dispatch_seq: 0 is the deliberate creation-time sentinel, NOT an unresolvable value --
    # it never reaches this branch. jq's `//` substitutes only on `null`/`false` (Premise
    # Re-Validation: `echo '[{"dispatch_seq":0}]' | jq -r '(.[-1].dispatch_seq // "null")'` prints
    # `0`), so the `verdict_seq=$(... // "null" ...)` read above resolves `0` to the literal
    # string `"0"`, which fails both `[ "$verdict_seq" = "null" ]` and `[ -z "$verdict_seq" ]` and
    # falls through to the once-only-consumption check below exactly like any real dispatch_seq
    # would. See context/contracts/route-verdict.md's creation-time narrowing subsection for the
    # full sentinel contract and why `0` can never collide with a real round's dispatch_seq
    # (every real one is minted starting from 1). A future refactor that rewrites this `//
    # "null"` idiom as a `.dispatch_seq > 0` test, or that normalizes dispatch_seq to a positive
    # integer, would silently re-route every creation-time verdict into THIS refusal branch with
    # no test failing unless the regression case below is kept.
    route_verdict_policy_refuse "$t" "route_verdict_policy:unresolvable_verdict_seq" "$verdict" "$rphase"
    return 0
  fi

  # Once-only consumption: act only when route_verdict_usage.consumed_seq is absent or strictly
  # less than verdict_seq, so an already-acted-on verdict (accepted or refused) is never
  # re-proposed next cycle.
  local usage="${route_verdict_usages[$t]:-}"
  [ -z "$usage" ] && usage="{}"
  local consumed_seq
  consumed_seq=$(echo "$usage" | jq -r '.consumed_seq // "null"')
  if [ "$consumed_seq" != "null" ] && [ "$consumed_seq" -ge "$verdict_seq" ] 2>/dev/null; then
    return 0
  fi

  local to_group="" spec_from_report="false" plan_tier="" is_probe="false" probe_question=""
  local is_divide="false" divide_children_json=""
  local is_hold_until="false" hold_until_condition_json=""
  case "$verdict" in
    needs_more_research|research) to_group="research" ;;
    implement_direct)
      to_group="implement"
      # Decision 6: the two spec-source flags are mutually exclusive per dispatch. A
      # creation-time implement_direct (rphase == "creation") spec-sources from the task's own
      # description, never the report -- spec_from_report stays "false" here so the admission
      # gate below (and the forwarding at the build_args block) never sets BOTH
      # route_spec_from_report[$t] and route_spec_from_description[$t] for the same task.
      [ "${rphase:-}" != "creation" ] && spec_from_report="true"
      ;;
    light_plan) to_group="plan"; plan_tier="light" ;;
    phased_plan) to_group="plan"; plan_tier="phased" ;;
    revise) to_group="plan" ;;
    implement) to_group="implement" ;;
    probe)
      # Supported move: to_group is "skip" (no phase applies this cycle; the aux dispatch this
      # verdict schedules is what actually runs, one cycle later -- see this function's own
      # one-cycle-latency note and the Risks & Mitigations table in this series' own plan). The
      # probe-count admission gate sits further down, alongside implement_direct/revise's own
      # verdict-specific checks, so it runs AFTER the generic effort/depth budget gates exactly
      # like those two.
      to_group="skip"
      is_probe="true"
      probe_question=$(echo "$rv" | jq -r '.question // .rationale // ""')
      ;;
    divide)
      # Supported move: to_group is "skip", same rationale as probe above -- the task's own
      # dispatch is withheld this cycle because its "work" this cycle is handing off to the
      # children this arm creates, not any of research/plan/implement. The divide-specific
      # admission gates (divide_without_children, split_depth_exhausted) sit further down,
      # alongside implement_direct/revise/probe's own verdict-specific checks.
      to_group="skip"
      is_divide="true"
      divide_children_json=$(echo "$rv" | jq -c '.children // []')
      ;;
    hold_until)
      # Supported move: to_group is "skip" for the same reason probe/divide above use it -- the
      # task's own research/plan/implement dispatch is withheld this cycle because it is pausing,
      # not progressing. No divide/probe-style named admission gate exists for hold_until beyond
      # the generic effort/depth budget gates every verdict already passes through below.
      to_group="skip"
      is_hold_until="true"
      hold_until_condition_json=$(echo "$rv" | jq -c '.condition // null')
      ;;
    *)
      # Off-vocabulary verdict value: never act on it. Not a named refusal gate (no valid gate
      # name would describe it); simply inert, matching the unresolvable-seq posture above.
      return 0
      ;;
  esac

  # Each round this history entry's own `phase` field names (research or plan) distinguishes a
  # research-round refusal from a plan-round one for probe/divide above -- already carried via
  # $rphase into every route_verdict_policy_refuse call, so a research-round `divide` refusal
  # stays distinguishable from a plan-round one in the written history/mt row.

  # Budget resolution: absence-means-default, never zero. effort_budget defaults to 3,
  # depth_budget defaults to 6.
  local effort_budget="${effort_budgets[$t]:-}"
  [ -z "$effort_budget" ] && effort_budget=3
  local depth_budget="${depth_budgets[$t]:-}"
  [ -z "$depth_budget" ] && depth_budget=6
  local overrides_used research_rounds_used
  overrides_used=$(echo "$usage" | jq -r '.overrides // 0')
  research_rounds_used=$(echo "$usage" | jq -r '.research_rounds // 0')

  # Effort-budget gate: refuse a back-to-research override once research_rounds already meets
  # or exceeds effort_budget.
  if [ "$to_group" = "research" ] && [ "$research_rounds_used" -ge "$effort_budget" ] 2>/dev/null; then
    route_verdict_policy_refuse "$t" "route_verdict_policy:effort_budget_exhausted" "$verdict" "$rphase"
    return 0
  fi

  # Depth-budget gate: refuse ANY override once overrides already meets or exceeds depth_budget.
  if [ "$overrides_used" -ge "$depth_budget" ] 2>/dev/null; then
    route_verdict_policy_refuse "$t" "route_verdict_policy:depth_budget_exhausted" "$verdict" "$rphase"
    return 0
  fi

  # Admission gate for implement_direct: an implement dispatch composed with the research report
  # as its spec cannot be built without one. This is the concrete form of "a plan OR an accepted
  # implement_direct verdict" -- the existing forced-implement no-plan gate elsewhere in this
  # script is NOT edited.
  #
  # Decision 6: the creation-time case branches BEFORE the report-count check, never falls
  # through into it. A creation-time implement_direct (rphase == "creation") has no report to
  # consult at all -- the task's own `.description` is the admissible spec source instead, and
  # the report count is not read for this branch. Both halves of this coupled fix (the gate
  # relaxation here, and the --spec-from-description forwarding below) land in this same phase;
  # landing only one half would leave either a relaxation with nothing to forward, or a forward
  # flag nothing ever sets -- see this plan's Rollback/Contingency section.
  _RVP_CREATION_SPEC_MIN_LEN=80
  if [ "$verdict" = "implement_direct" ] && [ "${rphase:-}" = "creation" ]; then
    local _rvp_creation_desc _rvp_creation_desc_len
    _rvp_creation_desc=$(lookup_project "$t" | jq -r '.description // ""')
    _rvp_creation_desc_len=${#_rvp_creation_desc}
    if [ "$_rvp_creation_desc_len" -lt "$_RVP_CREATION_SPEC_MIN_LEN" ]; then
      # NEW, distinct gate name -- never implement_direct_no_report, which stays scoped to the
      # non-creation (report-backed) path below and keeps its own byte-identical behaviour. The
      # two refusals have different remedies (write a substantive description vs. produce a
      # research report) and must stay distinguishable in route_verdict_history's disposition
      # string and in this cycle's stderr line -- route_verdict_policy_refuse already names the
      # gate in both places, so no further plumbing is needed here.
      route_verdict_policy_refuse "$t" "route_verdict_policy:implement_direct_no_spec_source" "$verdict" "$rphase"
      return 0
    fi
    route_spec_from_description[$t]="true"
  elif [ "$verdict" = "implement_direct" ]; then
    local _rvp_task_dir_abs _rvp_report_count
    _rvp_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]:-}" "$PROJECT_ROOT")"
    # `|| _rvp_report_count=0`: under `set -e -o pipefail`, `find` on a NOT-YET-EXISTING
    # reports/ directory (the exact case this gate exists to catch) makes the whole pipeline
    # exit non-zero even with its own stderr silenced, which would otherwise abort this entire
    # script silently right here -- confirmed by direct reproduction. The fallback is itself the
    # correct answer (zero reports found), not a swallowed error.
    _rvp_report_count=$(find "${_rvp_task_dir_abs}/reports" -maxdepth 1 -name '*.md' 2>/dev/null | wc -l | tr -d '[:space:]') || _rvp_report_count=0
    if [ -z "$_rvp_report_count" ] || [ "$_rvp_report_count" -eq 0 ] 2>/dev/null; then
      route_verdict_policy_refuse "$t" "route_verdict_policy:implement_direct_no_report" "$verdict" "$rphase"
      return 0
    fi
  fi

  # Advisory refusal for revise with no plan artifact: the resulting group is `plan` either way
  # (this verdict's own mapping above), so record the refusal for audit and take the default
  # move -- do NOT change the group; return before ever touching triage_group[$t] below.
  if [ "$verdict" = "revise" ]; then
    local _rvp_task_dir_abs2 _rvp_plan_count
    _rvp_task_dir_abs2="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]:-}" "$PROJECT_ROOT")"
    # Same `|| ... =0` guard as the implement_direct admission gate above, for the identical
    # set -e/pipefail hazard against a not-yet-existing plans/ directory.
    _rvp_plan_count=$(find "${_rvp_task_dir_abs2}/plans" -maxdepth 1 -name '*.md' 2>/dev/null | wc -l | tr -d '[:space:]') || _rvp_plan_count=0
    if [ -z "$_rvp_plan_count" ] || [ "$_rvp_plan_count" -eq 0 ] 2>/dev/null; then
      route_verdict_policy_refuse "$t" "route_verdict_policy:revise_without_plan" "$verdict" "$rphase"
      return 0
    fi
  fi

  # Probe-count admission gate: its own named cap (MAX_PROBES), independent of effort_budget/
  # depth_budget -- a probe is still charged against depth_budget below (every accepted override
  # is), but a task can be well within depth_budget and still be refused here once it has used
  # its one probe for this invocation.
  if [ "$is_probe" = "true" ]; then
    local _rvp_probe_cnt
    _rvp_probe_cnt=$(mt_get --arg t "$t" '.probe_count[$t] // 0')
    if [ "$_rvp_probe_cnt" -ge "$MAX_PROBES" ] 2>/dev/null; then
      route_verdict_policy_refuse "$t" "route_verdict_policy:probe_budget_exhausted" "$verdict" "$rphase"
      return 0
    fi
  fi

  # Divide admission gates (Decision 5 / Decision 2): divide_without_children first (a verdict
  # naming no children would otherwise silently do nothing), then split_depth_exhausted (the
  # lineage bound). Both refuse before any child is created or the parent is touched.
  if [ "$is_divide" = "true" ]; then
    local _rvp_children_count
    _rvp_children_count=$(jq -r 'length' <<< "$divide_children_json" 2>/dev/null) || _rvp_children_count=0
    if [ -z "$_rvp_children_count" ] || [ "$_rvp_children_count" -eq 0 ] 2>/dev/null; then
      route_verdict_policy_refuse "$t" "route_verdict_policy:divide_without_children" "$verdict" "$rphase"
      return 0
    fi
    local _rvp_split_depth
    _rvp_split_depth="${split_depths[$t]:-}"
    [ -z "$_rvp_split_depth" ] && _rvp_split_depth=0
    if [ "$_rvp_split_depth" -ge "$MAX_SPLIT_DEPTH" ] 2>/dev/null; then
      route_verdict_policy_refuse "$t" "route_verdict_policy:split_depth_exhausted" "$verdict" "$rphase"
      return 0
    fi
  fi

  local from_group="${triage_group[$t]:-}"
  triage_group[$t]="$to_group"
  if [ "$is_probe" = "true" ]; then
    triage_reason[$t]="route-verdict policy: accepted verdict 'probe' (round: ${rphase:-unknown}) -- one bounded aux question pending ('${probe_question}'); task skipped this cycle, dispatches as an aux probe next cycle"
  elif [ "$is_divide" = "true" ]; then
    local _rvp_divide_titles
    _rvp_divide_titles=$(jq -r '[.[].title] | join(", ")' <<< "$divide_children_json" 2>/dev/null) || _rvp_divide_titles=""
    triage_reason[$t]="route-verdict policy: accepted verdict 'divide' (round: ${rphase:-unknown}) -- creating children (${_rvp_divide_titles}); parent stays live at status 'blocked', task skipped this cycle"
  elif [ "$is_hold_until" = "true" ]; then
    local _rvp_hold_kind
    _rvp_hold_kind=$(jq -r '.kind // "unknown"' <<< "$hold_until_condition_json" 2>/dev/null) || _rvp_hold_kind="unknown"
    triage_reason[$t]="route-verdict policy: accepted verdict 'hold_until' (round: ${rphase:-unknown}) -- paused pending a '${_rvp_hold_kind}' condition; status set to 'hold', task skipped this cycle"
  else
    triage_reason[$t]="route-verdict policy: accepted verdict '$verdict' (round: ${rphase:-unknown}) overrides group '$from_group' -> '$to_group'"
  fi
  [ "$spec_from_report" = "true" ] && route_spec_from_report[$t]="true"
  [ -n "$plan_tier" ] && route_plan_tier[$t]="$plan_tier"

  mt_set --argjson t "$t" --arg v "$verdict" --arg ph "${rphase:-}" --arg fg "$from_group" --arg tg "$to_group" \
    '.route_verdicts += [{task: $t, verdict: $v, phase: $ph, from_group: $fg, to_group: $tg, disposition: "accepted"}]'

  # Write the pending probe obligation and bump its own counter, mirroring the shape
  # blocker-research/drift-inspection's aux_pending entries already carry. This is the ONLY
  # place that writes aux_pending[t].kind=="probe" -- the aux-decision loop further up this
  # script (which runs BEFORE this function, earlier in the SAME cycle) picks it up starting
  # next cycle; see this function's own one-cycle-latency note on the probe case arm above.
  if [ "$is_probe" = "true" ]; then
    mt_set --arg t "$t" --arg q "$probe_question" '.aux_pending[$t] = {kind: "probe", question: $q}'
    local _rvp_probe_new_cnt
    _rvp_probe_new_cnt=$(mt_get --arg t "$t" '((.probe_count[$t] // 0) + 1)')
    mt_set --arg t "$t" --argjson v "$_rvp_probe_new_cnt" '.probe_count[$t] = $v'
  fi

  # Divide: create every named child, then write the parent LIVE at status "blocked" with
  # dependency edges onto every child -- NEVER "expanded" (expanded is terminal in 19+ call
  # sites across this codebase; writing it here is exactly what would hand a dependent task to
  # a person instead of letting it wait on a live parent). Durable writes only; guarded by
  # dry_run like every other real state.json mutation in this function.
  if [ "$is_divide" = "true" ] && [ "$dry_run" != "true" ]; then
    local _rvp_parent_entry _rvp_parent_topic _rvp_parent_task_type _rvp_parent_split_depth
    _rvp_parent_entry=$(lookup_project "$t") || _rvp_parent_entry="{}"
    _rvp_parent_topic=$(echo "$_rvp_parent_entry" | jq -r '.topic // ""')
    _rvp_parent_task_type=$(echo "$_rvp_parent_entry" | jq -r '.task_type // "general"')
    _rvp_parent_split_depth="${split_depths[$t]:-}"
    [ -z "$_rvp_parent_split_depth" ] && _rvp_parent_split_depth=0
    local _rvp_child_split_depth=$((_rvp_parent_split_depth + 1))

    local _rvp_child_nums_json="[]" _rvp_child_rationale_json="{}"
    local _rvp_child_count
    _rvp_child_count=$(jq -r 'length' <<< "$divide_children_json")
    local _rvp_ci=0
    while [ "$_rvp_ci" -lt "$_rvp_child_count" ]; do
      local _rvp_child_json _rvp_child_title _rvp_child_desc _rvp_child_task_type _rvp_child_effort _rvp_child_slug
      _rvp_child_json=$(jq -c --argjson i "$_rvp_ci" '.[$i]' <<< "$divide_children_json")
      _rvp_child_title=$(echo "$_rvp_child_json" | jq -r '.title')
      _rvp_child_desc=$(echo "$_rvp_child_json" | jq -r '.description')
      _rvp_child_task_type=$(echo "$_rvp_child_json" | jq -r --arg d "$_rvp_parent_task_type" '.task_type // $d')
      _rvp_child_effort=$(echo "$_rvp_child_json" | jq -r '.effort // ""')
      _rvp_child_slug=$(echo "$_rvp_child_title" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | sed 's/[^a-z0-9_]//g')

      local _rvp_new_num
      bash "$SCRIPT_DIR/state-write.sh" \
        '.active_projects += [{
           project_number: $new_num, project_name: $ARGS.named.slug, status: "not_started",
           task_type: $ARGS.named.task_type, description: $ARGS.named.desc,
           parent_task: $ARGS.named.parent, split_depth: $ARGS.named.split_depth,
           dependencies: [], created: $ARGS.named.ts, last_updated: $ARGS.named.ts
         } + (if ($ARGS.named.title != "") then {title: $ARGS.named.title} else {} end)
           + (if ($ARGS.named.effort != "") then {effort: $ARGS.named.effort} else {} end)
           + (if ($ARGS.named.topic != "") then {topic: $ARGS.named.topic} else {} end)]' \
        --allocate-into new_num \
        --arg slug "$_rvp_child_slug" --arg task_type "$_rvp_child_task_type" --arg desc "$_rvp_child_desc" \
        --arg title "$_rvp_child_title" --arg effort "$_rvp_child_effort" --arg topic "$_rvp_parent_topic" \
        --argjson parent "$t" --argjson split_depth "$_rvp_child_split_depth" \
        --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        --audit-override "route_verdict_policy:divide -- the proposing plan-round agent is responsible for naming and duplicate-checking every child it requests; this policy arm is purely mechanical and performs no backlog audit of its own" \
        --session-id "$session_id" \
        || echo "[orchestrate] WARNING: route-verdict policy could not create divide child '$_rvp_child_title' for task #$t (non-fatal; remaining children and the parent write still proceed)." >&2

      _rvp_new_num=$(jq -r --arg slug "$_rvp_child_slug" \
        '.active_projects[] | select(.project_name == $slug) | .project_number' "$STATE_FILE" | tail -1)
      if [[ "$_rvp_new_num" =~ ^[0-9]+$ ]]; then
        mkdir -p "${PROJECT_ROOT}/specs/$(printf '%03d' "$_rvp_new_num")_${_rvp_child_slug}"
        _rvp_child_nums_json=$(jq --argjson n "$_rvp_new_num" '. + [$n]' <<< "$_rvp_child_nums_json")
        _rvp_child_rationale_json=$(jq --arg k "$_rvp_new_num" \
          '. + {($k): {"kind": "semantic", "consumes": "resolution of the child task this divide verdict created"}}' \
          <<< "$_rvp_child_rationale_json")
      fi
      _rvp_ci=$((_rvp_ci + 1))
    done

    bash "$SCRIPT_DIR/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)) |= (
         .previous_status = .status
         | .status = "blocked"
         | .dependencies = ((.dependencies // []) + $new_deps)
         | .dependency_rationale = ((.dependency_rationale // {}) + $new_rationale)
       )' \
      --session-id "$session_id" \
      --argjson num "$t" --argjson new_deps "$_rvp_child_nums_json" --argjson new_rationale "$_rvp_child_rationale_json" \
      || echo "[orchestrate] WARNING: route-verdict policy could not write the live-blocked parent state for task #$t (non-fatal; children were still created)." >&2

    # TODO.md regeneration, non-blocking (Decision 5's own task item): the new children and the
    # parent's new blocked status should be visible without waiting for a separate /todo pass.
    bash "$SCRIPT_DIR/generate-todo.sh" --state "$STATE_FILE" --todo "$(dirname "$STATE_FILE")/TODO.md" \
      >/dev/null 2>&1 || echo "[orchestrate] WARNING: generate-todo.sh failed after a divide verdict for task #$t (non-fatal)." >&2
  fi

  # hold_until: write hold_reason/held_at/prior_status/hold_until_condition in the SAME
  # state-write.sh call as the status flip to "hold" -- never a second write -- mirroring
  # update-task-status.sh's own preflight:hold shape exactly (Decision 4). `prior_status` (never
  # `previous_status`, which is the DIFFERENT field divide/`/spawn`'s `blocked` status uses) is
  # what `evaluate_hold_until_conditions()` above, and `preflight:unhold`, both restore from.
  if [ "$is_hold_until" = "true" ] && [ "$dry_run" != "true" ]; then
    local _rvp_hold_kind_name
    _rvp_hold_kind_name=$(jq -r '.kind // "unknown"' <<< "$hold_until_condition_json" 2>/dev/null) || _rvp_hold_kind_name="unknown"
    bash "$SCRIPT_DIR/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)) |= (
         .prior_status = .status
         | .status = "hold"
         | .hold_reason = $reason
         | .held_at = $date
         | .hold_until_condition = ($condition + {proposed_at: $ts, dispatch_seq: $seq})
       )' \
      --session-id "$session_id" \
      --argjson num "$t" \
      --arg reason "hold_until route verdict: paused pending a '${_rvp_hold_kind_name}' condition" \
      --arg date "$(date -u +%Y-%m-%d)" \
      --argjson condition "$hold_until_condition_json" \
      --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --argjson seq "$verdict_seq" \
      || echo "[orchestrate] WARNING: route-verdict policy could not write the hold_until state for task #$t (non-fatal)." >&2
  fi

  local is_research_bump="false"
  [ "$to_group" = "research" ] && is_research_bump="true"
  # Durable write guarded by dry_run, matching every other specs/state.json mutation in this
  # script and route_verdict_policy_refuse's own identical guard above.
  if [ "$dry_run" != "true" ]; then
    bash "$SCRIPT_DIR/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)) |= (
        .route_verdict_usage.research_rounds = ((.route_verdict_usage.research_rounds // 0) + (if $isr == "true" then 1 else 0 end))
        | .route_verdict_usage.overrides = ((.route_verdict_usage.overrides // 0) + 1)
        | .route_verdict_usage.consumed_seq = $seq
      )' \
      --session-id "$session_id" \
      --argjson num "$t" \
      --argjson seq "$verdict_seq" \
      --arg isr "$is_research_bump" \
      || echo "[orchestrate] WARNING: route-verdict policy could not persist route_verdict_usage for task #$t (non-fatal; the override is still applied in-memory for this cycle)." >&2
  fi
}

# route_spec_from_report/route_plan_tier are read by the build_args block forwarding
# --spec-from-report / --plan-tier to orchestrate-build-dispatch.sh. route_spec_from_description
# is its Decision 6 sibling: forwarded as --spec-from-description instead, for a creation-time
# implement_direct whose spec source is the task's own description rather than a report. The two
# are mutually exclusive per dispatch (apply_route_verdict_policy's implement_direct case arm
# above never sets both for the same task).
declare -A route_spec_from_report=()
declare -A route_spec_from_description=()
declare -A route_plan_tier=()
for t in "${eligible_tasks[@]}"; do
  apply_route_verdict_policy "$t"
done

# ── (f) Per-task force_phases consumption ────────────────────────────────────────────────────────
# Lazily seed force_phases_remaining for any task first seen this invocation, from the CLI's
# uniform --force-phases value (canonicalized above). Idempotent: a task already carrying a
# (possibly now-shorter) queue from a prior cycle is never reseeded.
if [ "$(echo "$canonical_force_phases_json" | jq 'length')" -gt 0 ]; then
  for t in "${eligible_tasks[@]}"; do
    mt_set --arg t "$t" --argjson q "$canonical_force_phases_json" \
      '.force_phases_remaining[$t] //= $q | .forced_round_seeded[$t] //= true'
  done
fi

declare -A effective_group=()
declare -A forced_this_cycle=()
for t in "${eligible_tasks[@]}"; do
  remaining=$(echo "$mt_json" | jq -c --arg t "$t" '.force_phases_remaining[$t] // []')
  remaining_len=$(echo "$remaining" | jq 'length')
  seeded_this_run=$(echo "$mt_json" | jq -r --arg t "$t" '.forced_round_seeded[$t] // false')
  if [ "$remaining_len" -gt 0 ]; then
    # Queue non-empty -- today's behavior, unchanged.
    forced_phase=$(echo "$remaining" | jq -r '.[0]')
    effective_group[$t]="$forced_phase"
    forced_this_cycle[$t]="true"
    # Forcing-flag override audibility: the forced branch above never consults triage_group[$t],
    # so it structurally bypasses the post-triage withhold-implement override (Decision 2) without
    # any code change here -- an explicit forcing flag still admits exactly one dispatch. Make
    # that admission audible, not silent, whenever it is bypassing an outstanding blocker-research
    # obligation.
    forced_aux_obligation_kind=$(mt_get --arg t "$t" '.aux_pending[$t].kind // ""')
    if [ "$forced_aux_obligation_kind" = "blocker-research" ]; then
      echo "[orchestrate] WARNING: task #$t is force-dispatched to phase '$forced_phase' although an unconfirmed blocker-research obligation is outstanding (aux_pending[$t].kind == blocker-research) -- a plan revision is owed. The forcing flag admits this one dispatch anyway." >&2
    fi
  elif [ "$seeded_this_run" = "true" ]; then
    # Queue empty AND this run itself seeded it (as opposed to a task that was simply never
    # forced this run) -- every phase this run's --research/--plan/--implement flag named has
    # already been dispatched. Narrowed fix: terminate for this run (forced_round_complete) ONLY
    # when the task's natural route (triage_group[$t], e.g. "implementing"/"partial" status
    # resolving to "implement") lands OUTSIDE the phase set THIS run's --force-phases named
    # (canonical_force_phases_json) -- membership checked against that explicit set, never
    # against the already-empty force_phases_remaining[$t] (checking the emptied queue would
    # trivially never match and defeat this guard entirely). When the natural route still lands
    # INSIDE the forced set (the motivating case: forced --implement produced a partial outcome,
    # and the task's own ordinary status-derived routing is ALSO "implement"), fall through to
    # ordinary routing instead of terminating, so the task's participation in the rest of this
    # run is decoupled from the forcing flag having already been consumed. An empty or
    # unrecognized triage_group[$t] (e.g. "needs_human", "skip", "hold") keeps today's
    # unconditional termination -- fail toward the existing, narrower behavior when there is
    # nothing concrete to test membership against.
    _p3_natural_group="${triage_group[$t]:-}"
    if [ -n "$_p3_natural_group" ] && echo "$canonical_force_phases_json" | jq -e --arg g "$_p3_natural_group" 'index($g) != null' >/dev/null 2>&1; then
      effective_group[$t]="$_p3_natural_group"
      forced_this_cycle[$t]="false"
    else
      effective_group[$t]="forced_round_complete"
      forced_this_cycle[$t]="false"
    fi
    unset _p3_natural_group
  else
    # Never forced this run (no --force-phases flag was given, or this task was not named by
    # it) -- ordinary status-derived routing, byte-for-byte unchanged from before this fix.
    effective_group[$t]="${triage_group[$t]:-skip}"
    forced_this_cycle[$t]="false"
  fi
done

# ── (d) Admission: build --phase-map from the (possibly force-overridden) effective group, call
# orchestrate-batch-admit.sh once for the whole eligible set ────────────────────────────────────
phase_map_pairs=()
for t in "${eligible_tasks[@]}"; do
  g="${effective_group[$t]}"
  case "$g" in
    research|plan|implement) phase_map_pairs+=("${t}:${g}") ;;
  esac
done
phase_map_arg=""
if [ "${#phase_map_pairs[@]}" -gt 0 ]; then
  phase_map_arg=$(IFS=,; echo "${phase_map_pairs[*]}")
fi

inv_count="${#eligible_tasks[@]}"
[ -n "$invocation_count_override" ] && inv_count="$invocation_count_override"

# failed_tasks_json here is the SAME variable re-read at the end of section (d)'s own
# dependency-tagged re-derivation step above (line ~1922, "failed_tasks_json=$(mt_get_json
# '.failed_tasks')") -- never a value captured earlier in this cycle -- so a task retracted
# from failed_tasks earlier in this same cycle is never passed in this flag. The list is
# same-invocation scheduling state from mt_state_file, never state.json's own .status field,
# and this script re-reads it fresh every cycle (mt_state_file itself is per-invocation, not
# durable across invocations).
failed_tasks_csv=""
if [ "$(echo "$failed_tasks_json" | jq 'length')" -gt 0 ]; then
  failed_tasks_csv=$(echo "$failed_tasks_json" | jq -r 'map(tostring) | join(",")')
fi

admit_args=(--invocation-count "$inv_count" --session-id "$session_id")
[ -n "$phase_map_arg" ] && admit_args+=(--phase-map "$phase_map_arg")
[ -n "$failed_tasks_csv" ] && admit_args+=(--failed-tasks "$failed_tasks_csv")
# Captured BEFORE this cycle's own admission loop below can append anything to defer_ledger --
# convergence_guard_evaluate()'s attribution clause slices from this offset onward so it only
# ever attributes THIS cycle's own deferrals, never a stale entry left over from an earlier
# cycle whose blocker has since cleared. defer_ledger's own `cycle` field is NOT used for this
# windowing: `cycle_count` (the mt_state_file field it is stamped from) is a long-vestigial
# scalar that stays 0 for the life of a session (see its own "KEPT, unchanged, for its
# pre-existing NON-budget role only" comment further up this file) and therefore cannot
# distinguish one cycle's entries from another's.
_this_cycle_defer_ledger_prelen=$(mt_get '.defer_ledger | length')
if run_capture_stdout admit_ndjson bash "$SCRIPT_DIR/orchestrate-batch-admit.sh" "${admit_args[@]}" "${eligible_tasks[@]}"; then
  admit_exit=0
else
  admit_exit=$?
fi

declare -A admit_decision=()
declare -A admit_defer_reason=()
declare -A admit_reason=()
if [ "$admit_exit" -ne 0 ]; then
  echo "[orchestrate] WARNING: orchestrate-batch-admit.sh degraded (exit $admit_exit); proceeding WITHOUT the cross-batch admission check this cycle." >&2
  for t in "${eligible_tasks[@]}"; do
    admit_decision[$t]="admit"
  done
else
  # shellcheck disable=SC2154 # admit_ndjson is assigned above via run_capture_stdout's
  # printf -v indirection ("$__outvar"), which shellcheck cannot trace statically.
  while IFS= read -r row; do
    [ -z "$row" ] && continue
    rt=$(echo "$row" | jq -r '.task_number')
    admit_decision[$rt]=$(echo "$row" | jq -r '.decision')
    admit_defer_reason[$rt]=$(echo "$row" | jq -r '.defer_reason // ""')
    admit_reason[$rt]=$(echo "$row" | jq -r '.reason // ""')

    idle_adv=$(echo "$row" | jq -c 'if (.idle_overlap_advisory != null) then .idle_overlap_advisory else null end')
    if [ "$idle_adv" != "null" ]; then
      mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --argjson a "$idle_adv" '{task:$t, colliding_task_number:$a.colliding_task_number, colliding_task_status:$a.colliding_task_status, overlapping_path:$a.overlapping_path, cycle:$c}')" '.idle_overlap_ledger += [$entry]'
    fi

    # absent_scope_ledger / cross_session_hazard_ledger (NEW): the same "capture the advisory
    # regardless of decision" convention idle_overlap_ledger above already uses, for the two
    # additive advisory fields orchestrate-batch-admit.sh's absent-scope ruling and
    # cross-session-hazard fix introduced. Neither ever excludes a task from dispatch; both are
    # observation logs only.
    absent_adv=$(echo "$row" | jq -c 'if (.absent_scope_advisory != null) then .absent_scope_advisory else null end')
    if [ "$absent_adv" != "null" ]; then
      mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --argjson a "$absent_adv" '{task:$t, scope_state:$a.scope_state, codispatch_count:$a.codispatch_count, cycle:$c}')" '.absent_scope_ledger += [$entry]'
    fi

    cross_sess_hazard=$(echo "$row" | jq -c 'if (.cross_session_hazard != null) then .cross_session_hazard else null end')
    if [ "$cross_sess_hazard" != "null" ]; then
      mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --argjson h "$cross_sess_hazard" '{task:$t, session_id:$h.session_id, colliding_task_number:$h.colliding_task_number, overlapping_path:$h.overlapping_path, cycle:$c}')" '.cross_session_hazard_ledger += [$entry]'
    fi

    # dirty_scope_ledger (NEW): the same "capture the advisory regardless of decision" convention
    # the three ledgers above already use, for orchestrate-batch-admit.sh's dirty_scope_advisory
    # field. Never excludes a task from dispatch; an observation log only.
    dirty_scope_adv=$(echo "$row" | jq -c 'if (.dirty_scope_advisory != null) then .dirty_scope_advisory else null end')
    if [ "$dirty_scope_adv" != "null" ]; then
      mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --argjson a "$dirty_scope_adv" '{task:$t, dirty_paths:$a.dirty_paths, cycle:$c}')" '.dirty_scope_ledger += [$entry]'
    fi

    if [ "${admit_decision[$rt]}" = "defer" ]; then
      dr="${admit_defer_reason[$rt]}"
      bypass="false"
      if [ "$dr" = "self_modifying" ] && [ "$allow_self_modifying" = "true" ]; then
        bypass="true"
        echo "[orchestrate] BYPASS: --allow-self-modifying is active. Task #$rt dispatching this cycle anyway per explicit human-intent override." >&2
      fi
      if [ "$dr" = "file_scope_collision" ]; then
        cscope=$(echo "$row" | jq -r '.collision_scope // ""')
        if [ "$cscope" = "cross_batch" ] && [ "$allow_scope_collision" = "true" ]; then
          bypass="true"
          echo "[orchestrate] BYPASS: --allow-scope-collision is active. Task #$rt dispatching this cycle anyway per explicit human-intent override (cross-batch only)." >&2
        fi
      fi
      if [ "$bypass" = "true" ]; then
        admit_decision[$rt]="admit"
      else
        case "$dr" in
          self_modifying)
            mt_set --arg t "$rt" '.deferred_self_modifying = ((.deferred_self_modifying + [($t|tonumber)]) | unique)'
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:"self_modifying", collision_scope:null, cycle:$c, detail:$d}')" '.defer_ledger += [$entry]'
            ;;
          file_scope_collision)
            cscope=$(echo "$row" | jq -r '.collision_scope // ""')
            # colliding_task_number (NEW): captured straight off the admit verdict row itself
            # (already present there -- see orchestrate-batch-admit.sh's own verdict schema),
            # never re-derived or parsed out of $d's prose -- so the convergence guard's
            # attribution clause (below) can name the blocking task structurally, without ever
            # parsing the `detail` string.
            ctn=$(echo "$row" | jq -c '.colliding_task_number // null')
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg s "$cscope" --argjson ctn "$ctn" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:"file_scope_collision", collision_scope:$s, colliding_task_number:$ctn, cycle:$c, detail:$d}')" '.defer_ledger += [$entry]'
            # auto_serialization_edge (NEW, goal (c) of the rolling-dispatch-and-shared-record-
            # scope decision): an UNORDERED in_batch collision converts a recurring per-cycle
            # defer into a one-time durable dependencies[] edge, instead of needing a hand-added
            # one. Guarded here (cscope == "in_batch" and $ctn != null) exactly per this phase's
            # own task list; the function itself assumes both already hold. The defer_ledger
            # write immediately above is unconditional and already complete by the time this
            # runs -- the edge add is purely additive to it, never a replacement, and a failure
            # inside this call (logged as a WARNING by the function itself) never unwinds or
            # skips that write.
            if [ "$cscope" = "in_batch" ] && [ "$ctn" != "null" ] && [ -n "$ctn" ]; then
              ov_path_for_edge=$(echo "$row" | jq -r '.overlapping_path // ""')
              auto_serialization_edge "$rt" "$ctn" "$ov_path_for_edge"
            fi
            ;;
          session_active)
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:"session_active", collision_scope:null, cycle:$c, detail:$d}')" '.defer_ledger += [$entry]'
            ;;
          absent_file_scope)
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:"absent_file_scope", collision_scope:null, cycle:$c, detail:$d}')" '.defer_ledger += [$entry]'
            ;;
          whole_tree_claim)
            # NEW (v7, Part A): mirrors file_scope_collision's shape above (collision_scope IS
            # present on this defer_reason too), with no --allow-X bypass -- matching
            # file_scope_collision/session_active/absent_file_scope's own no-override posture,
            # not self_modifying's --allow-self-modifying exception.
            cscope=$(echo "$row" | jq -r '.collision_scope // ""')
            # colliding_task_number (NEW): same structural capture as file_scope_collision above.
            ctn=$(echo "$row" | jq -c '.colliding_task_number // null')
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg s "$cscope" --argjson ctn "$ctn" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:"whole_tree_claim", collision_scope:$s, colliding_task_number:$ctn, cycle:$c, detail:$d}')" '.defer_ledger += [$entry]'
            ;;
          *)
            # Loud default arm (NEW): closes a PRE-EXISTING gap this convergence found, not one
            # introduced by absent_file_scope above -- this case block had no default arm even
            # before that value existed. Without this, an unrecognized defer_reason left the task
            # excluded from dispatch (admit_decision stays "defer") with NO defer_ledger entry and
            # NO warning -- silent exclusion, worse than mis-bucketing. Warn loudly AND still
            # record a ledger entry, so a future unrecognized value is never invisible.
            echo "[orchestrate] WARNING: orchestrate-cycle-plan.sh: task #$rt deferred with an UNRECOGNIZED defer_reason \"$dr\" from orchestrate-batch-admit.sh -- excluding it from dispatch this cycle but recording a defer_ledger entry so this is never silent. If this is a new defer_reason value, add a matching case arm here." >&2
            mt_set --argjson entry "$(jq -n -c --argjson t "$rt" --argjson c "$cycle_count" --arg dr "$dr" --arg d "${admit_reason[$rt]}" '{task:$t, defer_reason:$dr, collision_scope:null, cycle:$c, detail:$d}')" '.unrecognized_defer_reason_ledger += [$entry]'
            ;;
        esac
      fi
    fi
  done <<< "$admit_ndjson"
fi
mt_save

# ── Build-heavy task_type family and task_is_build_heavy_implement(): extracted to
# scripts/lib/task-classification-lib.sh (sourced above), alongside is_terminal_status,
# in_json_array, and task_has_forced_phase -- see that file's own header for the extraction
# method and the now-moot hoisting history.

# ── Bucket eligible_tasks into dispatch-candidates / deferred / blocked / skip ───────────────────
declare -a dispatch_candidates=()
# Mode 2 build-heavy co-scheduling admission (the isolation-removal decision record under
# specs/decisions/, "Mode 2 Ruling") -- holds the task number of the first build-heavy implement
# candidate admitted
# THIS cycle, or "" if none yet. Checked/set inside the loop below, immediately before a candidate
# is pushed onto dispatch_candidates. build_heavy_implement_admitted_basis carries that admitted
# candidate's own measured-signal basis prose (captured at admission time, since
# BUILD_HEAVY_SIGNAL_BASIS is a shared global the NEXT candidate's own evaluation overwrites).
build_heavy_implement_admitted=""
build_heavy_implement_admitted_basis=""
for t in "${eligible_tasks[@]}"; do
  g="${effective_group[$t]}"
  case "$g" in
    needs_human)
      # Remedy-in-flight charge withhold: reuses the `ask_user` non-charge precedent
      # (docs/architecture/orchestrate-state-machine.md's "What may be charged to failed_tasks,
      # and by whom" section) rather than re-opening that section's deliberate
      # four-permanent-causes/one-re-derived-cause split. `aux_emit_kind[$t]` is populated above
      # (the aux decision block runs strictly before this bucketing loop), so when THIS cycle
      # also prepared an aux_dispatch[] row for this same task, the charge is withheld for this
      # cycle only -- the classification itself stays needs_human, and the task is simply left
      # uncharged so a successful aux revision (consumed via .plan-revised.json's freshness, see
      # orchestrate-triage-classify.sh) has a cycle in which to actually change next cycle's
      # verdict before any dependent is written off. If the remedy never lands, the next cycle's
      # ordinary classification charges it exactly as before -- this withhold is not a new
      # permanent non-charge cause, only a one-cycle deferral of the existing one.
      if [ -n "${aux_emit_kind[$t]:-}" ]; then
        out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg k "${aux_emit_kind[$t]}" \
          '{task:$t, reason:("task #" + ($t|tostring) + " is needs_human but an aux_dispatch[] row (kind: " + $k + ") was prepared for it this same cycle; the failed_tasks charge is withheld this cycle so the remedy has a chance to be consumed next cycle (see the needs_human charge-site exemption in docs/architecture/orchestrate-state-machine.md)")}')")
        continue
      fi
      mt_set --arg t "$t" '.failed_tasks = ((.failed_tasks + [($t|tonumber)]) | unique)'
      out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg r "${triage_reason[$t]:-handoff-triage needs_human}" '{task:$t, reason:$r}')")
      # Durable charge-site write (docs/architecture/task-status-model.md): a genuine
      # orchestration failure needing human intervention is now recorded in the task's own
      # `status` (blocked + a structured cause), not only in this session-ephemeral
      # failed_tasks[] array -- which a fresh invocation can never see. Guarded on NO
      # blocked_cause already being durably recorded for this task -- never on bare status,
      # since needs_human classification itself requires status=="blocked" already (empty
      # dependencies[]), which would otherwise make this write unreachable on the very first
      # cycle that needs it. A task that stays needs_human across many cycles within the same
      # invocation is written durably exactly once, not re-stamped every cycle. Never fired
      # under --dry-run (no state.json write of any kind happens on that path).
      _bc_already_has_cause=$(jq -r --arg n "$t" '.active_projects[]? | select((.project_number|tostring) == $n) | has("blocked_cause")' "$STATE_FILE" 2>/dev/null)
      if [ "$dry_run" != "true" ] && [ "$_bc_already_has_cause" != "true" ]; then
        _bc_detail="${triage_reason[$t]:-task #$t is needs_human}"
        _bc_out=$(bash "$SCRIPT_DIR/update-task-status.sh" postflight "$t" blocked "$session_id" \
          --blocked-cause-kind=needs_human --blocked-cause-detail="$_bc_detail" 2>&1) || \
          echo "[orchestrate] WARNING: durable blocked_cause write FAILED for task #$t (kind=needs_human): $_bc_out" >&2
      fi
      continue
      ;;
    hold)
      # A held task reaches here only when it was NOT forced this run --
      # task_has_forced_phase()/effective_group above already route a forced phase straight to
      # "research"/"plan"/"implement", bypassing triage_group[$t]="hold" entirely (see the
      # effective_group assignment loop's `elif [ "$seeded_this_run" ...`/else branches), so this
      # arm is reached only by ordinary, unforced status-derived routing. Mirrors the
      # forced_round_complete) arm immediately below: push a reasoned blocked[] row naming the
      # hold and `continue` strictly BEFORE the lock probe, dispatch_seq mint,
      # skill_preflight_update, and orchestrate-build-dispatch.sh -- so no lock is touched, no
      # dispatch file is written, no status write happens, and no cycle charge accrues for this
      # task this cycle. is_terminal_status() is deliberately NOT widened to include "hold" (see
      # that function's own definition above): a hold is a pause, not an archival-eligible
      # terminus, and widening it would let /todo archive held tasks and would let a held
      # dependency wrongly satisfy a dependent task's completion-discharge check in section (c).
      out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg r "${triage_reason[$t]:-task is held}" '{task: $t, reason: $r}')")
      # One-acceptance hold admission (pushed ALONGSIDE the blocked[] row above, never instead of
      # it -- see docs/architecture/task-status-model.md's hold-liftability section): a held,
      # unforced task is a natural producer of exactly one pending_ask_user[] entry, drained by
      # skill-orchestrate/SKILL.md's Move 4 batched AskUserQuestion relay. Duplicate-suppressed
      # across cycles within the same invocation -- a task that stays held and unanswered must
      # not accumulate a second entry every cycle it is re-triaged.
      _hold_already_pending=$(mt_get --argjson t "$t" '[.pending_ask_user[]? // empty | select(.task == $t)] | length > 0')
      if [ "$_hold_already_pending" != "true" ]; then
        _hold_reason_text=$(jq -r --arg n "$t" '.active_projects[]? | select((.project_number|tostring) == $n) | .hold_reason // "no reason recorded"' "$STATE_FILE" 2>/dev/null)
        _hold_prior_status=$(jq -r --arg n "$t" '.active_projects[]? | select((.project_number|tostring) == $n) | .prior_status // empty' "$STATE_FILE" 2>/dev/null)
        # Mirrors orchestrate-triage-classify.sh's own blocked-discharge not_started/researched/
        # planned-or-implementing/researching/planning mapping, and orchestrate-admit-held-task.sh's
        # own (duplicated-by-necessity, since that script runs later and independently) copy of
        # the same closed table -- an absent/unrecognized prior_status renders "unknown" here
        # rather than refusing, since this site only RENDERS the question; the admit script itself
        # is what refuses loudly if prior_status cannot be resolved at admission time.
        case "$_hold_prior_status" in
          not_started)          _hold_phase="research" ;;
          researched)           _hold_phase="plan" ;;
          planned|implementing) _hold_phase="implement" ;;
          researching)          _hold_phase="research" ;;
          planning)             _hold_phase="plan" ;;
          *)                    _hold_phase="unknown" ;;
        esac
        _hold_question="Task #${t} is held (${_hold_reason_text}). Admit it for exactly one dispatch (phase: ${_hold_phase}), or keep it held?"
        _hold_decision_json=$(jq -n -c --arg q "$_hold_question" --arg phase "$_hold_phase" \
          '{question: $q, options: ["Admit for one dispatch", "Keep held"], recommended: "Keep held", phase: $phase}')
        mt_set --arg t "$t" --argjson d "$_hold_decision_json" \
          '.pending_ask_user = ((.pending_ask_user // []) + [{"task": ($t|tonumber), "decision": $d}])'
        mt_save
      fi
      continue
      ;;
    forced_round_complete)
      # Narrowed condition (see the effective_group assignment loop's `elif [ "$seeded_this_run"
      # ...` branch above for the full guard): this run's --force-phases queue for this task was
      # seeded THIS run and has since been emptied by dispatching every phase it named, AND the
      # task's natural route (triage_group[$t]) lands OUTSIDE the phase set this run's
      # --force-phases named -- never routed by status in that case. When the natural route
      # still lands INSIDE the forced set, the effective_group assignment loop already fell
      # through to ordinary routing for this task, so this arm is never reached for it; this arm
      # fires only for the genuinely-terminal case. Sits here in the bucketing step, strictly
      # BEFORE the lock probe, dispatch_seq mint, skill_preflight_update,
      # orchestrate-build-dispatch.sh and the cycle charge below -- so no lock, no dispatch file,
      # no status write and no cycle charge happen for this task this cycle, by construction
      # (this `continue` exits the loop before any of them run). Decision (D4): blocked[], not a
      # new top-level excluded[] array -- blocked[] already carries no-defect-just-a-rule reasons
      # (see MAX_CYCLES above) and needs no schema change in orchestrate-cycle-postflight.sh or
      # SKILL.md Moves 2-4 (both already treat any blocked[] row as an inert, non-fatal
      # per-task terminal-for-this-cycle outcome).
      out_blocked_rows+=("$(jq -n -c --argjson t "$t" \
        '{task: $t, reason: "forced round complete: every phase named by this run'"'"'s --research/--plan/--implement flag has been dispatched; this task is terminal for this run. Re-invoke /orchestrate to continue."}')")
      continue
      ;;
    skip)
      # A genuine, intentional no-op for this cycle (e.g. a same-batch dependency still
      # outstanding -- see orchestrate-triage-classify.sh's own header for why that row stays
      # `skip` rather than converging to `needs_human`). Logged, not silent: a future verdict
      # routed to `skip` for a reason this script's author did not anticipate should announce
      # itself on stderr rather than vanish with no row, no log, and no trace -- the exact failure
      # mode that let a non-discharged `blocked`/empty-dependencies[] row disappear for three
      # cycles before this arm existed.
      echo "[orchestrate] skip: task #$t (group=skip) dropped with no dispatch/blocked/deferred row this cycle -- ${triage_reason[$t]:-no reason recorded}" >&2
      continue
      ;;
    terminal|exit_partial|"")
      # exit_partial is a reserved verdict value orchestrate-triage-classify.sh defines but does
      # not currently emit from any row; excluded defensively here so an unexpected future emission
      # never falls through silently into a phase dispatch (the same defensive posture the retired
      # orchestrate-dry-run-report.sh applied to this same reserved value).
      continue
      ;;
  esac

  # Task-directory resolution, HOISTED here so one resolved value serves both the Phase 5
  # forced-implement-needs-a-plan gate immediately below AND the build-heavy co-scheduling check
  # further down, rather than calling task_lookup_dir twice in this same loop iteration. Kept
  # UNCONDITIONAL (every task reaching this point gets it resolved), because the two gates have
  # different applicability: Phase 5's gate runs only for forced implements, the build-heavy
  # check runs for every implement candidate regardless of forced status.
  _p5_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "${project_names[$t]}" "$PROJECT_ROOT")"

  # Phase 5 (artifact-based admission): a forced implement with NO plan artifact -- blocked, not
  # dispatched. PRECEDENCE (stated once, honored by construction): the `forced_round_complete`
  # case arm above already `continue`d any task whose forced queue emptied THIS run, so a task
  # reaching this point was either never forced, or is still mid-queue -- the two exclusion paths
  # (Phase 3's forced-round-complete and this Phase 5 no-plan check) can never both claim the same
  # candidate in the same cycle. Sits strictly BEFORE the lock probe, dispatch_seq mint,
  # skill_preflight_update and orchestrate-build-dispatch.sh below, so no lock, dispatch file, or
  # status write happens for a candidate excluded here.
  if [ "$g" = "implement" ] && [ "${forced_this_cycle[$t]:-false}" = "true" ]; then
    if ! ls "${_p5_task_dir_abs}/plans/"*.md >/dev/null 2>&1; then
      out_blocked_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "no plan artifact; run --plan first"}')")
      continue
    fi
  fi

  if [ "${admit_decision[$t]:-admit}" = "defer" ]; then
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" --arg r "${admit_reason[$t]:-file_scope or self-modification admission defer}" '{task:$t, reason:$r}')")
    continue
  fi

  # Mode 2 build-heavy co-scheduling admission rule: never co-schedule two MEASURED-build-heavy
  # implement tasks in the same cycle. Implement-phase-scoped for the same reason the underlying
  # predicate already is -- a research or plan dispatch does not build, so two build-heavy
  # candidates in different phases are unaffected and both admit normally below. This sits in the
  # SAME shared bucketing loop that both --dry-run and the live path already run through (no
  # second row builder exists for this decision), so the two modes render the identical choice by
  # construction -- not by keeping two copies in sync, and this remains true after the signal
  # change below since nothing about where this check sits has moved. Deferred, never failed: the
  # second (and any later) build-heavy implement candidate simply waits for a future cycle,
  # exactly like a file_scope_collision defer today. Calls the single reader of
  # BUILD_HEAVY_CANDIDATE_TASK_TYPES (defined in task-classification-lib.sh, sourced above --
  # see that file's own header) rather than re-iterating the array here, so "single array, single
  # reader" holds literally. The verdict itself is no longer the family-membership test alone: the
  # family array is now only a candidacy pre-filter, and the resolved task directory (hoisted
  # above) is passed as the predicate's third argument so it can consult that task's own measured
  # wall-clock history and fall back conservatively to *heavy* when no usable history exists --
  # see task-classification-lib.sh's own header for the full measured-signal design.
  if task_is_build_heavy_implement "$g" "${task_types[$t]:-}" "$_p5_task_dir_abs"; then
    if [ -n "$build_heavy_implement_admitted" ]; then
      # BUILD_HEAVY_SIGNAL_BASIS was just overwritten by THIS candidate's own evaluation above --
      # the basis named in the reason must be the ALREADY-ADMITTED candidate's own basis (why
      # that earlier dispatch is occupying this cycle's one build-heavy slot), captured into
      # build_heavy_implement_admitted_basis at the moment it was admitted, below.
      out_deferred_rows+=("$(jq -n -c --argjson t "$t" --arg r "build-heavy implement co-scheduling: candidate #${build_heavy_implement_admitted} is already this cycle's one build-heavy implement dispatch (signal: ${build_heavy_implement_admitted_basis:-basis unavailable}); deferring to a later cycle" '{task:$t, reason:$r}')")
      continue
    fi
    build_heavy_implement_admitted="$t"
    build_heavy_implement_admitted_basis="$BUILD_HEAVY_SIGNAL_BASIS"
  fi

  dispatch_candidates+=("$t")
done
mt_save

# ── Lock PROBE (read-only; part of the shared decision set — never `acquire` here) ───────────────
declare -a probed_dispatch=()
for t in "${dispatch_candidates[@]}"; do
  if lock_out=$(bash "$SCRIPT_DIR/task-lock.sh" check "$t" 2>/dev/null); then
    lock_exit=0
  else
    lock_exit=$?
  fi
  case "$lock_exit" in
    0|2)
      probed_dispatch+=("$t")
      ;;
    1)
      holder_session=$(printf '%s' "$lock_out" | grep -oE 'session=[^ ]*' | cut -d= -f2-) || true
      if [ "$holder_session" = "$session_id" ]; then
        probed_dispatch+=("$t")
      else
        out_deferred_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "locked by another session; deferring to a later cycle"}')")
      fi
      ;;
    *)
      # Degraded lock check (exit 3): proceed optimistically — orchestration must still make
      # forward progress; the real acquire below is the final safety net.
      probed_dispatch+=("$t")
      ;;
  esac
done

# ── Convergence guard ─────────────────────────────────────────────────────────────────────────────
# INVARIANT: only a call that had the chance to dispatch, and emitted NOTHING AT ALL, is idle.
#
# Every guard evaluation falls into exactly one of four classes, tested in this order:
#
#   1. PROGRESS   -- >=1 real dispatch row (or no eligible task at all). Both tallies reset to 0.
#   2. REMEDY     -- zero dispatch rows, >=1 aux_dispatch row. The idle tally is UNCHANGED and
#                    `.remedy_cycles_since_dispatch` advances by one. An aux-only composition is
#                    the system's own designed remedy path: a blocker-research row, then a
#                    plan-revision row, each on its own cycle, each with a blocked[] row that
#                    withholds the failed_tasks charge "so the remedy has a chance to be consumed
#                    next cycle". Counting that cycle as idle denies the next cycle the withhold
#                    was written to wait for.
#   3. RE-ADMIT   -- zero dispatch rows, zero aux rows, --in-flight-tasks non-empty. Both tallies
#                    UNCHANGED. A rolling-dispatch re-admit call is not a cycle boundary: a
#                    sibling dispatched by an earlier call this same cycle is still running, so
#                    "nothing dispatched by THIS call" says nothing about whether the batch is
#                    stuck. This guard runs once per CALL, and one logical cycle makes several.
#   4. IDLE       -- none of the above. `.consecutive_no_dispatch_cycles` advances by one and the
#                    run stops at 3.
#
# The remedy path is bounded separately, because class 2 must not be a way to run forever: the
# idle tally is never RESET by a remedy cycle (alternating idle and remedy cycles still reach
# 3), and `.remedy_cycles_since_dispatch` stops the run once it EXCEEDS the longest designed
# remedy chain for the whole batch,
#
#     (MAX_BLOCKER_ESCALATIONS + 1) * batch_width
#
# -- per task, MAX_BLOCKER_ESCALATIONS blocker-research rows plus the one plan-revision row that
# consumes the carrier; the drift-inspection chain (one row plus one plan-revision) and the
# single divergence-audit row are shorter. A `probe` row is confirm-then-clear with NO
# re-emission cap of its own, so this bound is what ends a probe whose carrier is never written.
# If a longer designed chain is ever added, RAISE the bound and record its derivation here; the
# bound is not optional. Both stops share `stop_reason: convergence_guard` (one enum member, so
# no consumer of `.stop.reason` changes) and are told apart by their messages.
#
# This predicate deliberately DIFFERS from the plan_cache write guard (emit_and_exit's Item
# (b)), which stays `${#out_dispatch_rows[@]} -gt 0` only. That guard answers "did this
# composition charge a budget, so that replaying it is free?" -- an aux row charges nothing and
# is never followed by the postflight that clears the cache, so it must not be cached. This
# guard answers "is the batch stuck?" -- an aux row is work in motion, so it must not be idle.
# Do not "unify" the two predicates.
#
# Pinned by this script's test suite, group "convergence_guard_evaluate (probe-non-empty /
# dispatch-empty shape)": Case F (aux-only leaves the idle tally unchanged; no plan_cache), Case
# I (a remedy cycle one short of the idle threshold does not stop), Case K (the remedy bound
# fires with the remedy message), Case L (a zero-dispatch re-admit call leaves both tallies
# unchanged) and Case M (the same call without --in-flight-tasks is idle). Reverting class 2 or
# class 3 to "idle" fails F, I and L; removing the bound fails K.
#
# Evaluated at BOTH terminal emit sites (the dry-run emit_and_exit and the live
# emit_and_exit), each against that path's own fully-populated out_dispatch_rows -- never
# against probed_dispatch, which is only the read-only task-lock.sh check PROBE built above.
# Admission defer, acquire-time lock failure, acquire error, orchestrate-build-dispatch.sh
# failure, identity-seq mismatch, the identical-dispatch halt, and the H1 hard-mode
# phase-selection refusal all narrow the candidate set further downstream of this comment's own
# position, before a row is ever appended to out_dispatch_rows. Deferring evaluation to the two
# terminal sites is what lets every one of those exclusions have its say first, so the tallies
# reflect what the call actually emitted rather than what merely passed the early lock probe.
#
# Under --dry-run, mt_save is a no-op (see its own definition above), so this function's
# counter arithmetic is read-only on that path: the dry-run preview reports the verdict it
# would produce without persisting it.
#
# The function sets the stop_reason/stop_message globals (and the persisted tallies) only, and
# returns -- it never calls emit_and_exit itself. Each call site already reaches its own
# unconditional emit_and_exit immediately afterward, so leaving that call to the caller means
# this function cannot skip a side-effect block (the live site's .cycle_count write,
# batch-gate-pending marker, and close-battery-obligations block) that runs ahead of it.
CONVERGENCE_IDLE_LIMIT=3
convergence_guard_evaluate() {
  local _cg_idle _cg_remedy _cg_remedy_bound _cg_remedy_rows _cg_remedy_note _cg_failed_now_json
  _cg_idle=$(mt_get '.consecutive_no_dispatch_cycles // 0')
  _cg_remedy=$(mt_get '.remedy_cycles_since_dispatch // 0')
  _cg_remedy_bound=$(( (MAX_BLOCKER_ESCALATIONS + 1) * batch_width ))

  # Class 1 -- PROGRESS.
  if [ "${#out_dispatch_rows[@]}" -gt 0 ] || [ "${#eligible_tasks[@]}" -eq 0 ]; then
    mt_set '.consecutive_no_dispatch_cycles = 0 | .remedy_cycles_since_dispatch = 0'
    mt_save
    return 0
  fi

  # Class 2 -- REMEDY (aux-only). Idle tally untouched; the remedy streak is the bound.
  if [ "${#out_aux_dispatch_rows[@]}" -gt 0 ]; then
    _cg_remedy=$(( _cg_remedy + 1 ))
    mt_set --argjson c "$_cg_remedy" '.remedy_cycles_since_dispatch = $c'
    mt_save
    _cg_remedy_rows=$(printf '%s\n' "${out_aux_dispatch_rows[@]}" | jq -s -r 'map("task #" + (.task | tostring) + " (" + .kind + ")") | join(", ")' 2>/dev/null) || _cg_remedy_rows="(unreadable aux rows)"
    if [ "$_cg_remedy" -gt "$_cg_remedy_bound" ]; then
      stop_reason="convergence_guard"
      stop_message="$_cg_remedy consecutive remedy-only cycles (aux_dispatch rows, no task dispatch) since the last real dispatch, past the longest designed remedy chain of $_cg_remedy_bound for this batch ((MAX_BLOCKER_ESCALATIONS + 1) x $batch_width task(s)). This cycle's remedy rows: $_cg_remedy_rows. A remedy carrier is probably not being written: the aux fork for one of these rows is returning without its carrier file in the task directory (.probe-result.json for a probe, .blocker-research.json for blocker-research, .drift-inspection.json for drift-inspection), so the same row is re-emitted every cycle. Read that fork's own return before re-invoking /orchestrate; this is NOT a lock conflict or a build failure."
    else
      echo "[orchestrate] convergence guard: remedy cycle (aux-only: $_cg_remedy_rows) -- NOT counted as idle; idle tally stays $_cg_idle/$CONVERGENCE_IDLE_LIMIT, remedy streak $_cg_remedy/$_cg_remedy_bound." >&2
    fi
    return 0
  fi

  # Class 3 -- RE-ADMIT call. Not a cycle boundary; neither tally moves.
  if [ "${#in_flight_tasks_arr[@]}" -gt 0 ]; then
    echo "[orchestrate] convergence guard: re-admit call with ${#in_flight_tasks_arr[@]} sibling(s) still in flight dispatched nothing -- NOT counted as idle; idle tally stays $_cg_idle/$CONVERGENCE_IDLE_LIMIT." >&2
    return 0
  fi

  # Class 4 -- IDLE.
  new_counter=$(( _cg_idle + 1 ))
  mt_set --argjson c "$new_counter" '.consecutive_no_dispatch_cycles = $c'
  mt_save
  if [ "$new_counter" -ge "$CONVERGENCE_IDLE_LIMIT" ]; then
    stop_reason="convergence_guard"
    # Attribution clause: walk the defer_ledger entries THIS cycle's own admission loop just
    # appended (from _this_cycle_defer_ledger_prelen onward -- see that variable's own comment
    # for why array-position windowing is used instead of defer_ledger's vestigial `cycle`
    # field) whose defer_reason is file_scope_collision or whole_tree_claim -- the two reasons
    # that carry a real colliding_task_number -- and name each distinct blocking task plus every
    # deferred task waiting on it, so the stop message names the actual blocker instead of only
    # a closed list of mechanism-level causes. A colliding task that is a CURRENT failed_tasks
    # member is labelled with the same fresh-session remedy the blocked[] reaffirmation row
    # uses. Prepended to the mechanism-level sentence, never a replacement -- when the ledger
    # yields no attribution (no matching entries this cycle), the clause is empty.
    _cg_failed_now_json=$(mt_get_json '.failed_tasks')
    attribution_clause=$(mt_get --argjson prelen "${_this_cycle_defer_ledger_prelen:-0}" --argjson failed "$_cg_failed_now_json" '
      ([(.defer_ledger // [])[$prelen:][] |
        select((.defer_reason == "file_scope_collision" or .defer_reason == "whole_tree_claim") and (.colliding_task_number != null))]
       | group_by(.colliding_task_number)
       | map({colliding: .[0].colliding_task_number, waiters: ([.[].task] | unique | sort)})
       | sort_by(.colliding)
      ) as $groups
      | if ($groups | length) == 0 then ""
        else
          ($groups | map(
            .colliding as $c |
            "task #" + ($c | tostring) +
            (if ($failed | index($c)) then " (failed this session; re-invoke /orchestrate with a fresh session to retry)" else "" end) +
            " is blocking " + (if (.waiters | length) > 1 then "tasks " else "task " end) +
            (.waiters | map("#" + tostring) | join(", "))
          ) | join("; ")) + "; "
        end
    ')
    _cg_remedy_note=""
    if [ "$_cg_remedy" -gt 0 ]; then
      _cg_remedy_note=" $_cg_remedy remedy-only cycle(s) ran since the last real dispatch and are not part of this count."
    fi
    stop_message="${attribution_clause}$new_counter consecutive cycles with zero dispatched tasks; likely an acquire-time lock conflict (another session holds the task lock), an orchestrate-build-dispatch.sh failure, an identity-seq mismatch, the identical-dispatch halt, an H1 hard-mode phase-selection refusal, or an unresolvable project_name -- or, less likely since it is deferred upstream of this guard, a tie-breaker defect. Pass --allow-self-modifying only if the tie-breaker itself is confirmed broken. Remedy cycles (aux_dispatch rows only) and rolling re-admit calls (--in-flight-tasks) are excluded from this count, so every cycle counted here emitted no dispatch and no remedy.${_cg_remedy_note}"
  fi
}

# ── Resolve agent per candidate (needed for both dry-run rendering and live dispatch) ────────────
# Phase 5 (artifact-based plan admission): the `plan)` arm below takes a THIRD argument,
# task_number, so it can check for an existing plan artifact and choose reviser-agent (revise) vs.
# planner-agent (author) accordingly -- the whole admission rule for plan is "always admitted;
# which agent depends only on whether plans/*.md already exists", never a status check. Every
# call site below is updated to pass task_number as the new third positional argument;
# command-route-agent.sh (the `research`/`implement` path) is UNCHANGED and never consulted for
# `plan` -- confirmed by this arm's own early `return` before reaching that source line.
# ── cycle_plan_dispatch_hash <dispatch_file> ────────────────────────────────────────────────────
# Fix 2 (identical-dispatch convergence guard): normalizes a dispatch file's content and emits a
# sha256sum digest, so two dispatch files for the same task/phase that differ ONLY in known
# per-cycle-varying content can be recognized as content-identical. There are FOUR such varying
# locations today, not three — the second was added on 2026-10-03 (commit 21f282089) to this same
# script's own Issue Log block without this normalizer ever being extended to match, which left
# the IDENTICAL DISPATCH HALT permanently inert (two genuinely identical dispatches always hashed
# unequal, so `_idh_streak` never reached 2). All four are enumerated here; the strip pattern
# below removes exactly this set and nothing else:
#   1. `- dispatch_seq: N` (orchestrate-build-dispatch.sh's "## Identity" section)
#   2. `- dispatch_start_ts: N` (same Identity section)
#   3. the Issue Log's `--what-happened "..." [--phase P] [--dispatch-seq N] \` boilerplate line
#      (orchestrate-build-dispatch.sh's "## Issue Log" block, ~line 512)
#   4. the "## Dispatch Freshness Precheck" section's interpolated
#      `orchestrate-check-dispatch-fresh.sh "<task_dir_abs>" <dispatch_seq> <task_number>`
#      command line (same script, immediately after "## Identity") — added in the SAME change
#      that introduced this section, per that section's own FORWARD-POINTER comment.
# Every other line (task_number, phase, task_type, session_id, the Description body, the
# Territory block, etc.) is reproduced byte-for-byte across cycles within one /orchestrate run for
# an otherwise-unchanged task/phase, so a real behavioral change to the dispatch (a different
# phase_number, a different territory payload, a different focus string) changes some OTHER line
# and therefore still changes the digest. STANDING OBLIGATION: any future addition of new
# per-cycle-varying content to a composed dispatch file (in orchestrate-build-dispatch.sh or any
# other dispatch-composing script) MUST extend the strip pattern below in the SAME change, or this
# guard silently goes inert again exactly as it did between 2026-10-03 and its repair here — see
# the regression fixture pinning this failure mode in
# scripts/tests/test-orchestrate-cycle-plan.sh's "Group 27 Case F".
#
# EXCEPTION to the assertion directly above: the enumerated dimensions ("a different
# phase_number, a different territory payload, a different focus string") hold as stated, but an
# ordinary (non-hard-mode) multi-phase `implement` dispatch closing a plan phase is a case the
# assertion does not cover at all -- it changes NO line of the composed body, because the only
# phase-progress interpolation a composed dispatch ever carries (the `## Phase Mission` section's
# `PHASES COMPLETED: <n> of <m>` line) is gated on a `phase_number` that is set for a hard-mode
# phase-scoped candidate only. Two dispatches straddling a real, committed phase closure therefore
# hash identically for this case, exactly as if nothing had happened. What keeps the guard correct
# despite this: the caller (the Fix 2 streak-accounting block immediately below this function)
# additionally reads a per-task persisted plan-file completed-phase count
# (`last_dispatch_phases_completed`) and freezes the streak, rather than charging it as churn,
# whenever that count strictly increased between two hash-identical compositions -- see that
# block's own inline comment for the full mechanism.
#
# DECIDED AND RECORDED (phase-progress signal): the `last_dispatch_phases_completed` persisted
# field the Fix 2 block reads to resolve the exception above is deliberately NOT added to the
# strip pattern below, and must never be converted into a hashed dispatch-body line. It is
# per-PROGRESS-varying, not per-cycle-varying -- the composed dispatch body genuinely does not
# change line-for-line with phase progress for this case, so there is no body line to strip in the
# first place, and the STANDING OBLIGATION above (which governs new per-cycle-varying BODY
# content) does not apply to it. It is read instead as an independent, persisted side-channel
# signal, exactly as `deploy_pending` is read as an independent per-task signal by the sibling
# freeze branch in the same block.
#
# Reuses lib/deploy-ledger-lib.sh's degrade idiom verbatim in spirit: `sha256sum` unavailable (or
# the file unreadable) returns exit 2, never a silent skip and never fatal — the caller surfaces a
# named stderr notice and disables the guard for the run.
#
# DECIDED AND RECORDED (batch-gate deferral): orchestrate-build-dispatch.sh's `## Batch Gate
# Deferral` section (emitted only when `--batch-gate-deferral` is passed, implement phase only)
# is deliberately NOT added to the strip pattern below, for the same reason the `## Territory`
# block above is deliberately unstripped — its presence tracks real batch membership (whether
# this cycle's invocation is a multi-task batch with more than one task scheduled), exactly as
# `## Territory`'s content tracks real concurrent-sibling membership. A dispatch that gains or
# loses this section between cycles is a genuine behavioral change, not per-cycle-varying
# boilerplate, so it must still change the digest. This satisfies the STANDING OBLIGATION stated
# above: this is the decision that obligation calls for, not an omission of it.
#
# DECIDED AND RECORDED (batch-gate deferral phase-list content): within that same `## Batch Gate
# Deferral` section, the body text now also names the SET of plan phases declaring
# `**Verification Tier**: full` (e.g. "Phases 2, 4 of the plan declare..."), derived by scanning
# the plan file's phase sections rather than hardcoded to "the final phase". This content is
# likewise deliberately NOT added to the strip pattern below, for a THIRD distinct reason from
# the two already recorded above: the scan orchestrate-build-dispatch.sh runs to produce it is
# explicitly status-marker-INDEPENDENT (it reads each phase's `**Verification Tier**` field, never
# its `[NOT STARTED]`/`[IN PROGRESS]`/`[COMPLETED]` heading marker), so the rendered phase-number
# set is stable across repeated cycles of the SAME unchanged plan, exactly as the Territory and
# pending-gate-finding content above are stable for their own unchanged inputs. A dispatch whose
# phase-list text changes between cycles reflects a genuine plan edit (a phase's tier was added,
# removed, or changed), which must still change the digest — never a phase simply progressing from
# `[NOT STARTED]` to `[COMPLETED]`, which this scan is deliberately blind to. This satisfies the
# STANDING OBLIGATION stated above in the same change that introduced the scan.
#
# DECIDED AND RECORDED (pending gate finding): orchestrate-build-dispatch.sh's `## Outstanding
# Gate Finding` section (emitted only when `--pending-gate-finding` is passed, built from
# verify_deploy_baseline_notices) is likewise deliberately NOT added to the strip pattern below.
# Its content is stable across repeated cycles for the SAME unresolved finding (by design -- see
# that flag's own composition comment where build_args is assembled), which is exactly the
# desired behavior: if this section's text is still identical after two consecutive dispatches,
# the task genuinely has not made progress on its outstanding finding, and the IDENTICAL DISPATCH
# HALT firing on that is correct, not a false positive. A dispatch that gains, loses, or changes
# this section's text between cycles (a different finding attributed, or the finding newly
# cleared) IS a genuine behavioral change and must still change the digest.
cycle_plan_dispatch_hash() {
  local f="$1"
  command -v sha256sum >/dev/null 2>&1 || return 2
  [ -f "$f" ] || return 2
  grep -v -E '^- dispatch_seq: [0-9]+$|^- dispatch_start_ts: [0-9]+$|^    --what-happened "\.\.\." \[--phase [^]]+\] \[--dispatch-seq [0-9]+\] \\$|^  bash \.claude/scripts/orchestrate-check-dispatch-fresh\.sh "[^"]*" [0-9]+ [0-9]+$' "$f" | sha256sum | awk '{print $1}'
}

resolve_agent() {
  local op="$1" ttype="$2" tasknum="${3:-}"
  case "$op" in
    plan)
      if [ -n "$tasknum" ] && [ -n "${project_names[$tasknum]:-}" ]; then
        local _ra_task_dir_abs
        _ra_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$tasknum" "${project_names[$tasknum]}" "$PROJECT_ROOT")"
        if ls "${_ra_task_dir_abs}/plans/"*.md >/dev/null 2>&1; then
          echo "reviser-agent"; return
        fi
      fi
      echo "planner-agent"; return
      ;;
  esac
  local default_agent="general-research-agent"
  [ "$op" = "implement" ] && default_agent="general-implementation-agent"
  # shellcheck disable=SC1091
  source "$SCRIPT_DIR/command-route-agent.sh" "$op" "$ttype" "$default_agent" "${effort_flag:-}"
  echo "$AGENT_NAME"
}

# ── Phase 1 (focus-prompt threading): compose ONE --focus value from up to two labelled
# segments, shared verbatim by both the --dry-run row builder below and section (l)'s live
# build_args composition, so there is exactly one computation of this value, never two
# independently-maintained ones. Order: "From the user: <focus_prompt>" (any phase, whenever
# --focus was non-empty) then "Research questions: <joined research_questions>" (research phase
# only). The "Research questions:" label is added ONLY when the user segment is also present —
# with no --focus given, a research task's own research_questions renders as the bare joined
# string, byte-for-byte identical to the pre-Phase-1 output (see Decision D1/D2 in the plan).
compose_focus() {
  local task_num="$1" phase="$2"
  local user_seg="" research_seg="" rq=""
  if [ -n "$focus_prompt" ]; then
    user_seg="From the user: ${focus_prompt}"
  fi
  if [ "$phase" = "research" ]; then
    rq=$(jq -r --argjson num "$task_num" \
      '.active_projects[] | select(.project_number == $num) | .research_questions // [] | if (type == "array") then . else [] end | join("; ")' \
      "$STATE_FILE" 2>/dev/null) || rq=""
    if [ -n "$rq" ]; then
      if [ -n "$user_seg" ]; then
        research_seg="Research questions: ${rq}"
      else
        research_seg="$rq"
      fi
    fi
  fi
  if [ -n "$user_seg" ] && [ -n "$research_seg" ]; then
    printf '%s\n%s' "$user_seg" "$research_seg"
  elif [ -n "$user_seg" ]; then
    printf '%s' "$user_seg"
  else
    printf '%s' "$research_seg"
  fi
}

# ── Sibling territory and contended-path manifest: extracted to
# scripts/lib/territory-contention-lib.sh (sourced above, immediately after PROJECT_ROOT is
# assigned). _sibling_territory_classify_entry, build_sibling_territory, _paths_contend,
# build_contended_manifest, and the CONTENDED_MANIFEST_DIR assignment all now live there,
# verbatim -- see that file's own header for the extraction method and why no call site
# below needed to change.

# ── H1: hard-mode per-phase dispatch selection (Phase 4 of the task that ported single-task
# features into the batch engine) — one blocking phase per task per cycle, selected by the SAME
# shared heading-scan machinery single-task Stage 4's H1 branch uses. Runs ONCE, here, in the
# shared decision section BEFORE the dry-run/live fork (never two independently-computed
# renderings — mirrors this script's own header mandate), so a hard-mode implement candidate's
# blocked-vs-dispatch bucketing is identical in both modes. Only the plan-file repair (the
# disputed-heading downgrade) is deferred to the live-only continuation below, since --dry-run
# must mutate nothing.
#
# The "exactly one blocking phase per cycle" property (H1's own name for this behavior) holds BY
# CONSTRUCTION and needs no second limiter: this script already builds at most one dispatch row
# per task per cycle (the per-task loops below iterate `probed_dispatch` once), so a hard-mode
# implement candidate never receives more than one phase-scoped dispatch in a single cycle.
#
# Scope Hypothesis confirmation (diffed end-to-end against SKILL.md's own
# "##### Hard branch: Per-Phase Dispatch (H1)" section): every region of that section is either
# ported below, already owned elsewhere in this script, or deliberately left out of THIS phase's
# scope, named here rather than silently dropped:
#   - Ported: the conformance gate, the heading-scan `next_phase` selection, the pre-dispatch
#     marker/handoff crosscheck (with the disputed-heading downgrade), and the H7 territory
#     literal — all four regions this phase's own task list names.
#   - Already owned elsewhere, unchanged by this port: `dispatch_seq` minting and
#     `skill_preflight_update` (the existing per-task live-dispatch loop below already does both,
#     unconditionally, for every implement row — not H1-specific); `phases_completed_before`
#     capture (superseded by `orchestrate-churn.sh`'s own `phases_completed_last` persistence,
#     Decision 3 / Phase 2); the phase-mission prompt text (ported into
#     `orchestrate-build-dispatch.sh`'s new `--phase-number`-gated "## Phase Mission" section).
#   - Deliberately NOT ported by this phase (named exclusions, not gaps): (1) the Agent tool
#     invocation table itself — this script only ever PREPARES a dispatch row; issuing the Agent
#     tool call is `SKILL.md` Stage MT-4's job (Phase 6). (2) The `elif last_skeleton` branch
#     (skeleton-exhaustion routing: `pr_ready` postflight, completion-summary propagation,
#     `.dispatch/`/loop-guard cleanup, `EXIT (success)`) — a Lean/formal skeleton-plan-specific
#     completion path outside this phase's task list; a hard-mode skeleton plan routed through the
#     batch engine today falls through to the "no open heading" branch below (ordinary dispatch)
#     rather than the single-task engine's specialized skeleton-completion handling. Recorded here
#     as a known, out-of-scope gap for a future phase/task, not a silent omission.
declare -A h1_blocked_reason=()      # t -> blocked-row reason string (H1 refusal)
declare -A h1_next_phase=()          # t -> selected phase number (only when actually dispatching)
declare -A h1_territory=()           # t -> H7 territory JSON literal (only when dispatching)
declare -A h1_disputed_plan_path=()  # t -> plan_path (live-only repair, paired with the next map)
declare -A h1_disputed_linenum=()    # t -> line number to downgrade to [PARTIAL]

# Unconditional: the plan-size-vs-cycle-budget admission advisory below also needs this
# library's functions/variables (PHASE_HEADING_ERE, PHASE_HEADING_DONE_ERE,
# has_nonconforming_phase_headings, warn_nonconforming), and it is not hard-mode-gated. Sourcing
# only defines functions and variables -- no side effect -- so widening this to unconditional is
# safe; the H1 loop immediately below keeps its OWN `[ "$hard_mode" != "true" ] && continue`
# guard untouched, so every hard-mode-only side effect stays exactly as gated as before.
# shellcheck disable=SC1091
. "$SCRIPT_DIR/lib/phase-heading-patterns.sh"

for t in "${probed_dispatch[@]}"; do
  [ "$hard_mode" != "true" ] && continue
  [ "${effective_group[$t]}" != "implement" ] && continue
  h1_project_name="${project_names[$t]:-}"
  [ -z "$h1_project_name" ] && continue
  h1_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "$h1_project_name" "$PROJECT_ROOT")"
  h1_plan_path=$(ls -1 "${h1_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1) || h1_plan_path=""
  h1_handoff_file="${h1_task_dir_abs}/.orchestrator-handoff.json"
  if [ -f "$h1_handoff_file" ]; then
    h1_phases_completed=$(jq -r '.phases_completed // 0' "$h1_handoff_file" 2>/dev/null) || h1_phases_completed=0
  else
    h1_phases_completed=0
  fi
  case "$h1_phases_completed" in ''|*[!0-9]*) h1_phases_completed=0 ;; esac

  h1_next_phase_val=""
  h1_inconclusive="false"
  if [ -n "$h1_plan_path" ] && [ -f "$h1_plan_path" ]; then
    # --- resume-scan-conformance-gate: whole-file check BEFORE the filtered scan, ported
    # verbatim from single-task's own H1 branch (same sentinel name, same rationale: a
    # non-conforming heading is INVISIBLE to PHASE_HEADING_ERE, not merely unmatched). ---
    if has_nonconforming_phase_headings "$h1_plan_path"; then
      warn_nonconforming "$h1_plan_path" "orchestrate-cycle-plan-h1-next-phase" || true
      h1_inconclusive="true"
    else
      # --- enterable-phase-select: select_enterable_phase's three-way exit contract replaces the
      # old plain `grep PHASE_HEADING_ERE.*PHASE_STATUS_OPEN_ERE | head -1`. Captured with the
      # `rc=0; out=$(...) || rc=$?` idiom (never a pipe into `grep -q`, and never
      # `$(cmd || echo ...)` -- see phase-heading-patterns.sh's own module header for the
      # SIGPIPE/pipefail rationale this convention exists to avoid).
      h1_select_rc=0
      h1_select_out=$(select_enterable_phase "$h1_plan_path") || h1_select_rc=$?
      case "$h1_select_rc" in
        0)
          # Enterable heading found -- continue into the existing extract_phase_number call and
          # marker/handoff crosscheck below, untouched.
          h1_next_heading="$h1_select_out"
          h1_next_phase_val=$(extract_phase_number "$h1_next_heading") || h1_next_phase_val=""
          [ -z "$h1_next_phase_val" ] && h1_inconclusive="true"
          ;;
        3)
          # Open headings exist (marker in PHASE_STATUS_OPEN_ERE) but NONE is enterable (marker
          # rejected, or an unmet/dangling `Depends on`). A distinct, named refusal -- never an
          # unscoped dispatch into a closed route. $h1_select_out carries one
          # `<phase>:<marker>:<reason>` diagnostic line per rejected heading, in file order.
          h1_select_count=0
          h1_select_count=$(printf '%s\n' "$h1_select_out" | grep -c . 2>/dev/null) || h1_select_count=0
          h1_select_list=""
          h1_select_shown=0
          while IFS=: read -r h1_sel_phase h1_sel_marker h1_sel_reason; do
            [ -z "$h1_sel_phase" ] && continue
            [ "$h1_select_shown" -ge 5 ] && continue
            h1_select_list="${h1_select_list}phase ${h1_sel_phase} [${h1_sel_marker}] — ${h1_sel_reason}; "
            h1_select_shown=$((h1_select_shown + 1))
          done <<< "$h1_select_out"
          h1_select_list="${h1_select_list%; }"
          if [ "$h1_select_count" -gt 5 ]; then
            h1_select_list="${h1_select_list} (+$((h1_select_count - 5)) more)"
          fi
          h1_blocked_reason[$t]="H1: NO ENTERABLE PHASE in ${h1_plan_path} — ${h1_select_count} open phase(s) rejected: ${h1_select_list}. The plan needs a /revise, or the gate phases need closing."
          ;;
        4)
          # No heading matched PHASE_STATUS_OPEN_ERE at all -- the pre-existing fallthrough
          # (nothing left open). Leave h1_next_phase_val empty so control reaches the
          # pre-existing fallthrough comment and the ordinary status-derived dispatch below,
          # exactly as before this change.
          :
          ;;
        *)
          # Unrecognized exit code from select_enterable_phase -- treat conservatively as
          # inconclusive rather than silently falling through to an unscoped dispatch.
          h1_inconclusive="true"
          ;;
      esac
    fi
  fi

  if [ "$h1_inconclusive" = "true" ]; then
    h1_blocked_reason[$t]="H1: non-conforming phase heading(s) in ${h1_plan_path} — the filtered resume scan cannot see them, so the true next phase is UNKNOWN. Fix the plan's heading grammar (see plan-format.md's canonical phase-heading shape) and re-run."
  elif [ -n "$h1_next_phase_val" ]; then
    # --- marker-handoff-crosscheck-predispatch: Defect 6, PRE-dispatch and dispatch-REFUSING
    # (distinct from base Stage 5's own POST-dispatch, diagnostic-and-downgrading crosscheck).
    # Ported verbatim from single-task's H1 branch, EXIT (partial) mapped to a blocked row per
    # Decision 4. ---
    # `x=$(grep -c ...) || x=0` idiom, never `$(grep -c ... || echo 0)` — grep -c already
    # prints "0" before exiting 1 on zero matches, so the `|| echo 0` form emits TWO lines
    # ("0\n0"), which fails the string compare below against a single-line phases_completed
    # and then breaks the `-gt` test with "integer expected".
    h1_marker_completed_count=$(grep -cE "$PHASE_HEADING_DONE_ERE" \
      "$h1_plan_path" 2>/dev/null) || h1_marker_completed_count=0
    if [ "$h1_marker_completed_count" != "$h1_phases_completed" ]; then
      h1_blocked_reason[$t]="H1: MARKER/HANDOFF MISMATCH — plan file shows ${h1_marker_completed_count} phase(s) marked [COMPLETED]/[COMPLETED WITH EXCLUSIONS], but the handoff's own phases_completed=${h1_phases_completed}. Not dispatching the successor over unconfirmed work."
      if [ "$h1_marker_completed_count" -gt "$h1_phases_completed" ]; then
        h1_disputed_line=$(grep -nE "$PHASE_HEADING_DONE_ERE" "$h1_plan_path" | sed -n "$((h1_phases_completed + 1))p")
        if [ -n "$h1_disputed_line" ]; then
          h1_disputed_plan_path[$t]="$h1_plan_path"
          h1_disputed_linenum[$t]="${h1_disputed_line%%:*}"
        fi
      fi
    else
      h1_next_phase[$t]="$h1_next_phase_val"
      # H7 territory literal, ported verbatim (Defect 5 — a woken PREDECESSOR dispatch resuming
      # outside this orchestrator's own control flow, never a same-cycle sibling-file conflict).
      h1_territory[$t]='{
    "owned_files": "derive from plan_path'"'"'s Phase '"$h1_next_phase_val"' \"Files to modify\" list",
    "read_only_files": [],
    "forbidden_files": [],
    "concurrency_note": "This declaration asserts only which files THIS dispatch owns. It does NOT assert exclusive access -- a still-live predecessor may exist. If you observe foreign commits, foreign uncommitted modifications, or a running build you did not start, STOP and report it rather than proceeding or dismissing it. See context/contracts/territory.md and context/patterns/dispatch-report-not-termination.md."
  }'
    fi
  fi
  # else: no OPEN heading found, not inconclusive -- falls through to ORDINARY status-derived
  # implement dispatch for this task below (no phase-number, no territory). Mirrors single-task's
  # own "all genuinely complete / not a skeleton plan" fallthrough, which defers to the
  # completion-claim gate rather than blocking or forcing a phase — orchestrate-cycle-postflight.sh
  # already owns that gate for the batch engine.
done

# Move every H1-refused candidate straight to blocked[] and out of BOTH per-mode loops below —
# never built as a dispatch row in either mode. Live-only: apply the disputed-heading downgrade
# to [PARTIAL] (a plan-file repair; --dry-run must mutate nothing).
declare -a probed_dispatch_post_h1=()
for t in "${probed_dispatch[@]}"; do
  if [ -n "${h1_blocked_reason[$t]:-}" ]; then
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --arg r "${h1_blocked_reason[$t]}" '{task: $t, reason: $r}')")
    if [ "$dry_run" != "true" ] && [ -n "${h1_disputed_linenum[$t]:-}" ]; then
      echo "[orchestrate] H1: downgrading disputed phase heading to [PARTIAL] in ${h1_disputed_plan_path[$t]} (line ${h1_disputed_linenum[$t]})" >&2
      sed -i -E "${h1_disputed_linenum[$t]}s/\[(COMPLETED|COMPLETED WITH EXCLUSIONS)\]/[PARTIAL]/" "${h1_disputed_plan_path[$t]}"
    fi
    continue
  fi
  probed_dispatch_post_h1+=("$t")
done

# ── Plan-size vs. remaining-cycle-budget ADVISORY (admission-layer, non-blocking) ──────────────
# Surfaces a heuristic signal, for every implement-phase candidate that survived H1 above, that
# compares the plan's own remaining phase count against the shared batch cycle pool's remaining
# budget. ADVISORY ONLY, mirroring --gate's own documented posture: this block never appends to
# out_blocked_rows / out_deferred_rows, never mutates eligible_tasks / probed_dispatch_post_h1 /
# cycle_counts / any status, and never alters control flow for any candidate. See
# docs/architecture/orchestrate-state-machine.md's MAX_CYCLES Enforcement section and
# context/patterns/batch-orchestration-guardrails.md's Classification Table for the full
# rationale, the measured phases-per-cycle distribution the threshold below is drawn from, and
# the two sanctioned remedies named in the emitted message.
#
# Iterating probed_dispatch_post_h1 (not probed_dispatch) is deliberate: an H1-refused candidate
# is already blocked above and must receive no advisory of its own (Decision 2).
declare -A adv_fired=()              # t -> "true" (only when the threshold trips)
declare -A adv_phases_total=()       # t -> plan-derived total conforming phase count
declare -A adv_phases_remaining=()   # t -> plan-derived remaining phase count (total - done)
declare -A adv_remaining_cycles=()   # t -> shared-pool cycles remaining, at computation time
declare -A adv_mode_label=()         # t -> "base" or "hard", as in effect for this invocation
declare -A adv_message=()            # t -> human-readable line (also echoed to stderr below)

for t in "${probed_dispatch_post_h1[@]}"; do
  [ "${effective_group[$t]}" != "implement" ] && continue
  adv_project_name="${project_names[$t]:-}"
  [ -z "$adv_project_name" ] && continue
  adv_task_dir_abs="${PROJECT_ROOT}/$(task_lookup_dir "$t" "$adv_project_name" "$PROJECT_ROOT")"
  adv_plan_path=$(ls -1 "${adv_task_dir_abs}/plans/"*.md 2>/dev/null | sort -V | tail -1) || adv_plan_path=""
  [ -z "$adv_plan_path" ] && continue
  [ -f "$adv_plan_path" ] || continue

  # Whole-file conformance gate BEFORE any filtered scan -- same ordering obligation as H1's own
  # resume-scan-conformance-gate above (a non-conforming heading is INVISIBLE to the filtered
  # grep, not merely unmatched). On a hit: suppress the advisory for this candidate; never block
  # (Decision 2 -- the blocking response to this condition is H1's alone, and hard-mode-only).
  if has_nonconforming_phase_headings "$adv_plan_path"; then
    warn_nonconforming "$adv_plan_path" "orchestrate-cycle-plan-cycle-budget-advisory" || true
    continue
  fi

  # grep -c already prints "0" before exiting 1 on zero matches -- `x=$(grep -c ...) || x=0`,
  # never `x=$(grep -c ... || echo 0)`, which would emit two lines and break the arithmetic below.
  adv_total=$(grep -cE "$PHASE_HEADING_ERE" "$adv_plan_path" 2>/dev/null) || adv_total=0
  case "$adv_total" in ''|*[!0-9]*) adv_total=0 ;; esac
  # `phases_total == 0` pass-through (mirrors skill_gate_completion_claim's Case 3): a plan with
  # no conforming phase heading at all gets no advisory rather than a false/degenerate one.
  [ "$adv_total" -eq 0 ] && continue

  adv_done=$(grep -cE "$PHASE_HEADING_DONE_ERE" "$adv_plan_path" 2>/dev/null) || adv_done=0
  case "$adv_done" in ''|*[!0-9]*) adv_done=0 ;; esac

  adv_remaining=$(( adv_total - adv_done ))
  [ "$adv_remaining" -lt 0 ] && adv_remaining=0
  [ "$adv_remaining" -eq 0 ] && continue

  # Same two mt_get expressions the blocking eligibility gate itself reads above (the shared
  # batch-wide pool, not a per-task counter) -- a notice that disagreed with the mechanism that
  # actually enforces the budget would be actively misleading rather than merely imprecise.
  adv_pool_used=$(mt_get '[.cycle_counts[]? // 0] | add // 0')
  adv_pool_budget=$(mt_get '.batch_cycle_budget // 0')
  adv_cycles_left=$(( adv_pool_budget - adv_pool_used ))
  [ "$adv_cycles_left" -lt 0 ] && adv_cycles_left=0

  # Mode-aware threshold: per-phase hard-mode dispatch justifies zero slack (K=1); base mode's
  # right-skewed multi-phase-per-dispatch distribution justifies one dispatch's worth of slack
  # (K=2). See the documentation homes named above for the measured sample this is drawn from.
  adv_k=2
  adv_mode_label[$t]="base"
  if [ "$hard_mode" = "true" ]; then
    adv_k=1
    adv_mode_label[$t]="hard"
  fi

  if [ "$adv_remaining" -gt "$(( adv_cycles_left * adv_k ))" ]; then
    adv_fired[$t]="true"
    adv_phases_total[$t]="$adv_total"
    adv_phases_remaining[$t]="$adv_remaining"
    adv_remaining_cycles[$t]="$adv_cycles_left"
    adv_message[$t]="task #${t}: plan has ${adv_remaining} phase(s) remaining (of ${adv_total} total), but only ${adv_cycles_left} cycle(s) remain in this run's shared budget (mode: ${adv_mode_label[$t]}) -- this plan is unlikely to finish in this invocation and the task will come to rest blocked for the remainder of the run; re-invoke /orchestrate to continue in a fresh run, or consider dividing a plan materially larger than one run's budget"
    echo "[orchestrate] ADVISORY: ${adv_message[$t]}" >&2
  fi
done

# Shared composition idiom for both dispatch-row construction sites below (dry-run and live), so
# they cannot drift: `{}` -- the key entirely ABSENT, never `null` -- when this task has no
# advisory, matching the `byte-identical when absent` convention this script's header already
# states for --compare/--gate, and dirty_scope_advisory's own empty-fragment shape.
adv_fragment_json() {
  local __t="$1"
  if [ -n "${adv_fired[$__t]:-}" ]; then
    jq -n -c --argjson pt "${adv_phases_total[$__t]}" --argjson pr "${adv_phases_remaining[$__t]}" \
      --argjson rc "${adv_remaining_cycles[$__t]}" --arg mode "${adv_mode_label[$__t]}" \
      --arg msg "${adv_message[$__t]}" \
      '{cycle_budget_advisory: {phases_total: $pt, phases_remaining: $pr, remaining_cycles: $rc, mode: $mode, message: $msg}}'
  else
    echo '{}'
  fi
}

if [ "$dry_run" = "true" ]; then
  for t in "${probed_dispatch_post_h1[@]}"; do
    g="${effective_group[$t]}"
    agent=$(resolve_agent "$g" "${task_types[$t]}" "$t")
    dry_force_json="false"; [ "${forced_this_cycle[$t]:-false}" = "true" ] && dry_force_json="true"
    dry_focus=$(compose_focus "$t" "$g")
    dry_adv_frag=$(adv_fragment_json "$t")
    dry_dirty_warning_json="${invocation_dirty_warning:-}"
    if [ -z "$dry_dirty_warning_json" ] || ! printf '%s' "$dry_dirty_warning_json" | jq -e '.' >/dev/null 2>&1; then
      dry_dirty_warning_json="null"
    fi
    out_dispatch_rows+=("$(printf '%s' "$dry_dirty_warning_json" | jq -c --argjson t "$t" --arg p "$g" --arg a "$agent" --argjson force "$dry_force_json" --arg focus "$dry_focus" --argjson adv "$dry_adv_frag" \
      '. as $dw | {task: $t, phase: $p, agent: $a, model: null, dispatch_file: null, force: $force, focus: $focus, dirty_tree_warning: $dw} + $adv')")
  done
  convergence_guard_evaluate
  emit_and_exit "$cycle_count"
fi

# =====================================================================================================
# LIVE-ONLY SIDE-EFFECT HALF (never reached under --dry-run)
# =====================================================================================================

# shellcheck disable=SC1091
source "$SCRIPT_DIR/skill-base.sh"
cd "$SKILL_REPO_ROOT"

new_cycle_count=$(( cycle_count + 1 ))

# Contended-path manifest (Phase 8): computed ONCE per cycle, over the full dispatched-task set,
# before any per-task work below. UNIONED with --in-flight-tasks (rolling-dispatch mid-cycle
# re-admit call, goal (a) of the rolling-dispatch-and-shared-record-scope decision): this call's
# own probed_dispatch_post_h1 names only the newly-admitted subset this narrower re-admit call
# itself processes, never the still-in-flight siblings an EARLIER call this same cycle already
# dispatched -- passing only the newly-admitted subset to build_contended_manifest would let its
# own `< 2` branch strip the manifest (and the V5 protection it backs) out from under an
# uncommitted in-flight sibling. Deduped via `sort -nu`: a task number present in both sets
# (should not happen under correct caller usage, but cheap to guard) must not be double-counted.
manifest_tasks_json=$(printf '%s\n' "${probed_dispatch_post_h1[@]}" "${in_flight_tasks_arr[@]}" | \
  jq -R 'select(length > 0)' | jq -s 'map(tonumber) | sort | unique')
declare -a manifest_tasks_arr=()
while IFS= read -r _mt; do [ -n "$_mt" ] && manifest_tasks_arr+=("$_mt"); done < <(echo "$manifest_tasks_json" | jq -r '.[]')
build_contended_manifest "${manifest_tasks_arr[@]}"

for t in "${probed_dispatch_post_h1[@]}"; do
  g="${effective_group[$t]}"
  project_name="${project_names[$t]}"
  if [ -z "$project_name" ]; then
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "task not found in state.json; cannot resolve project directory"}')")
    continue
  fi
  task_dir_rel="$(task_lookup_dir "$t" "$project_name" "$SKILL_REPO_ROOT")"
  task_dir_abs="${SKILL_REPO_ROOT}/${task_dir_rel}"

  # (g) Task directory creation — the multi-task missing-directory gap. Ordered strictly before
  # the orchestrate-build-dispatch.sh call, which re-derives state directly from state.json/disk.
  if [ ! -d "$task_dir_abs" ]; then
    mkdir -p "$task_dir_abs"
    echo "[orchestrate] Created missing task directory: $task_dir_rel" >&2
  fi
  mt_set --arg t "$t" --arg d "$task_dir_rel" '.task_dirs[$t] = $d'

  # (h) Lock acquire — the real, mutating acquire; final safety net past the read-only probe above.
  if acquire_out=$(bash "$SCRIPT_DIR/task-lock.sh" acquire "$t" "$g" "$session_id" "/orchestrate (multi-task)" 2>&1); then
    acquire_exit=0
  else
    acquire_exit=$?
  fi
  if [ "$acquire_exit" -eq 1 ]; then
    echo "[orchestrate] WARNING: Task #$t is locked by another session; deferring to a later cycle." >&2
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "locked by another session at acquire time; deferring to a later cycle"}')")
    continue
  elif [ "$acquire_exit" -ne 0 ]; then
    echo "[orchestrate] WARNING: task-lock.sh acquire errored for task #$t (exit $acquire_exit): $acquire_out" >&2
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "task-lock.sh acquire errored; deferring to a later cycle"}')")
    continue
  fi

  # ── Replay decision (hoisted above the mint and above orchestrate-build-dispatch.sh) ──────────
  # Decide BEFORE minting whether this task's durable pending_dispatch_seed describes an
  # unconsumed, still-live prior dispatch for this exact row (same phase, same forced flag, and
  # its recorded dispatch_file still exists on disk -- proof no postflight ever consumed it:
  # postflight clears pending_dispatch as its own first act on any outcome). This decision used
  # to be made ~140 lines below, AFTER both the mint (which always ran unconditionally) and the
  # orchestrate-build-dispatch.sh call that composes the dispatch file from the just-minted seq --
  # so the file could be (and, on a genuine replay, always was) composed with a seq that the
  # replay branch then retroactively discarded in favor of the OLDER, reused one, leaving the
  # file and mt_json.dispatch_seq[$t] permanently disagreeing. Deciding here instead means the
  # seq used to compose the file below IS the seq this branch commits to: exactly one seq is ever
  # in play for the row. This block performs no mutation, no logging, and no
  # orchestrate-loop-guard-init.sh call -- it only decides. The branch that still needs
  # $dispatch_file (the REPLAY log line, the budget charge, --flush-seq, the prior_* pre-image
  # capture, --record-pending) stays at its original position further below, now simply branching
  # on the already-computed `_pd_replay`.
  #
  # Discovered while hoisting (RED-first full-suite run, not anticipated by the plan's own Scope
  # Hypothesis/Risks): the durable match predicate alone (phase/forced/file-exists) is ALSO
  # satisfiable by an ordinary WITHIN-RUN repeat of the identical dispatch for the same session --
  # exactly the scenario Fix 2's identical-dispatch streak/halt guard further below exists to
  # catch. Pre-hoist, this never collided because Fix 2 (which always ran against a freshly
  # minted seq's own file) got first refusal and could `continue` before the old, later-positioned
  # replay check was ever reached. Hoisting the hierarchy decision to run first removes that
  # accidental ordering shield: without the extra condition below, a same-session second dispatch
  # of identical content would be misclassified as a cross-process crash-recovery replay, reuse
  # the FIRST cycle's own seq, and recompose ON TOP OF that first cycle's own still-meaningful
  # dispatch file -- which Fix 2's streak halt would then delete out from under it. The two
  # mechanisms are supposed to divide the world along the in-session/cross-invocation line the
  # header comments already draw (see "Item (b), durable CROSS-invocation half" below): a durable
  # replay is meant to catch a NEW session discovering a stale pending dispatch left by a
  # predecessor that never got to run Fix 2 against it at all. `last_dispatch_hash[$t]` (set by
  # Fix 2, keyed by THIS session's own ephemeral multi-state) already encodes exactly "has this
  # session already dispatched this task during this run" with no new field needed -- a durable
  # replay is honored only when it is still empty, i.e. this is this session's first look at the
  # task this run, consistent with the crash-recovery scenario the mechanism exists for.
  _pd_forced_this_cycle="${forced_this_cycle[$t]:-false}"
  _pd_replay=false
  _pd_seq=""
  if [ -n "${pending_dispatch_seed[$t]:-}" ] && [ -z "$(mt_get --arg t "$t" '.last_dispatch_hash[$t] // ""')" ]; then
    _pd_phase=$(printf '%s' "${pending_dispatch_seed[$t]}" | jq -r '.phase // ""')
    _pd_forced=$(printf '%s' "${pending_dispatch_seed[$t]}" | jq -r '.forced // false')
    _pd_dispatch_file=$(printf '%s' "${pending_dispatch_seed[$t]}" | jq -r '.dispatch_file // ""')
    if [ "$_pd_phase" = "$g" ] && [ "$_pd_forced" = "$_pd_forced_this_cycle" ] && \
       [ -n "$_pd_dispatch_file" ] && [ -f "$_pd_dispatch_file" ]; then
      _pd_replay=true
      _pd_seq=$(printf '%s' "${pending_dispatch_seed[$t]}" | jq -r '.seq')
    fi
  fi

  # (i) dispatch_seq mint + dispatch_start_ts — one atomic multi-state write, now branch-
  # conditional on the replay decision just made. A replay reuses the already-recorded seq and
  # mints no new global value at all: it never calls `mt_get '(.dispatch_seq_counter // 0) + 1'`
  # and never writes `.dispatch_seq_counter`, so there is nothing minted-but-discarded to leak
  # (DELIVERABLE 1b resolves by construction, not by patching). A non-replay dispatch mints a
  # genuinely new value exactly as before. NOTE the global-vs-per-task split this invariant rests
  # on: `mt_json.dispatch_seq_counter` is ONE scalar shared by every task in this run, while each
  # task's own `.orchestrator-loop-guard` file carries its OWN counter -- "the durable and
  # in-memory counters agree by construction after a replay" is a per-task claim about that pair,
  # not about one global value equaling one per-task value.
  if [ "$_pd_replay" = "true" ]; then
    task_dispatch_seq="$_pd_seq"
    task_dispatch_start_ts=$(date -u +%s)
    mt_set --arg t "$t" --argjson ts "$task_dispatch_start_ts" --argjson seq "$task_dispatch_seq" \
      '.dispatch_start_ts[$t] = $ts | .dispatch_seq[$t] = $seq'
  else
    task_dispatch_seq=$(mt_get '(.dispatch_seq_counter // 0) + 1')
    task_dispatch_start_ts=$(date -u +%s)
    mt_set --arg t "$t" --argjson ts "$task_dispatch_start_ts" --argjson seq "$task_dispatch_seq" \
      '.dispatch_start_ts[$t] = $ts | .dispatch_seq[$t] = $seq | .dispatch_seq_counter = $seq'
  fi

  # (f, continued) pop the forced phase now that it is actually being dispatched this cycle.
  if [ "${forced_this_cycle[$t]:-false}" = "true" ]; then
    mt_set --arg t "$t" '.force_phases_remaining[$t] = (.force_phases_remaining[$t][1:])'
  fi

  # Bare-vs-suffixed session_id invariant: research/plan use the suffixed form; implement uses
  # the bare form (see header comment).
  dispatch_session="${session_id}_${t}"
  [ "$g" = "implement" ] && dispatch_session="$session_id"

  # Unwind-support capture (`orchestrate-unwind-dispatch.sh`'s Phase 1 pre-image): the LAST
  # read of this task's state.json entry before the preflight write below overwrites
  # status/last_updated/session_id. Empty string when the entry or field is absent (mirrors the
  # rest of this script's `// ""` convention). This is deliberately a fresh `lookup_project` call
  # rather than a reuse of the early `current_statuses[$t]` capture near the top of this script:
  # only this call site also has `last_updated`/`session_id` in scope, and nothing durably writes
  # this task's own state.json entry between here and `skill_preflight_update` below.
  _pd_prior_entry=$(lookup_project "$t") || _pd_prior_entry=""
  _pd_prior_status=$(printf '%s' "$_pd_prior_entry" | jq -r '.status // ""' 2>/dev/null) || _pd_prior_status=""
  _pd_prior_last_updated=$(printf '%s' "$_pd_prior_entry" | jq -r '.last_updated // ""' 2>/dev/null) || _pd_prior_last_updated=""
  _pd_prior_session_id=$(printf '%s' "$_pd_prior_entry" | jq -r '.session_id // ""' 2>/dev/null) || _pd_prior_session_id=""

  # (j) Preflight status write. update-task-status.sh confirms on stdout; the entry-point
  # `exec 3>&1 1>&2` redirect above already routes fd 1 (this call's stdout) to the diagnostic
  # stream structurally, so no per-call-site `>&2` is needed here any more.
  # Phase 4 (Decision (b)): a forced round on a terminal task must never regress its status.
  # "monotonic-max" is passed ONLY when this cycle's dispatch is forced; an ordinary dispatch
  # passes the empty string, preserving today's exact preflight-write behavior byte-for-byte.
  preflight_clamp_mode=""
  [ "${forced_this_cycle[$t]:-false}" = "true" ] && preflight_clamp_mode="monotonic-max"
  skill_preflight_update "$t" "$g" "$dispatch_session" "$preflight_clamp_mode"

  # --pending-gate-finding: thread a previously self-attributed, withheld verify-deploy finding
  # for THIS task into its next dispatch file. Without this, a re-dispatch after the Inter-Cycle
  # Redeploy Checkpoint withholds a task (self-attribution screen, SELF_ATTRIBUTION_GATE_MODE=
  # hard -- see the "SELF-ATTRIBUTION SCREEN" block above) carries no mention of the finding that
  # caused the withholding: the dispatched agent repeats its already-complete work and
  # re-reports "implemented" without ever touching the actual blocker, looping until the cycle
  # budget drains (the observed failure this closes). verify_deploy_baseline_notices is appended
  # to once per checkpoint, most-recent-last; scan in REVERSE for the latest entry whose
  # self_attributed_withheld names this task, and thread THAT entry's own recorded finding text
  # for this task. KNOWN LIMITATION: the checkpoint records attribution, not resolution -- there
  # is no explicit "this finding was since fixed" signal in this array, so if an earlier re-
  # dispatch already fixed it but no LATER checkpoint happened to re-screen this specific task
  # (e.g. it was not deploy-pending that cycle), this can surface an already-resolved finding. A
  # dispatched agent that checks and finds it already closed simply says so and proceeds; this
  # mechanism only ever ADDS information a re-dispatch previously had none of, never withholds
  # any.
  pending_gate_finding="$(mt_get --argjson t "$t" '[.verify_deploy_baseline_notices[]? | select((.self_attributed_withheld // []) | index($t))] | last | ((.self_attribution_notices // [])[] | select(.task == $t) | .findings) // empty' 2>/dev/null)" || pending_gate_finding=""

  # (l) orchestrate-build-dispatch.sh — Stage 3.5 Dispatch Prep's sole implementation.
  build_args=(--session "$dispatch_session" --seq "$task_dispatch_seq" --dispatch-start-ts "$task_dispatch_start_ts")
  [ "$clean_flag" = "true" ] && build_args+=(--clean)
  [ "$lit_flag" = "true" ] && build_args+=(--lit)
  [ "$compare_flag" = "true" ] && [ "$g" = "implement" ] && build_args+=(--compare)
  [ "$gate_flag" = "true" ] && [ "$g" = "implement" ] && build_args+=(--gate)
  # --batch-gate-deferral: narrows an implement-phase dispatch's own full-gate obligation to a
  # scoped tier, deferring the complete gate set to the once-per-invocation shared batch-gate
  # stage (see orchestrate-build-dispatch.sh's own header comment and
  # context/formats/plan-format.md's "Batch-aware deferral" subsection). NO LONGER gated on
  # `.task_numbers | length > 1` (Phase 4 of the gate-ceiling-fit work): a batch of ONE now
  # receives this directive identically to a genuine multi-task batch, closing the single-task
  # invariance gap context/contracts/batch-gate-stage.md's own trigger section documented. The
  # mechanical half that makes this safe to do unconditionally is the batch-gate-pending marker
  # written above (this cycle's own `specs/.orchestration/batch-gate-pending-<session_id>.json`)
  # plus the entry guards Phase 5 adds to verify-deploy.sh/run-all.sh: a nested unfiltered
  # battery now mechanically refuses itself when a marker is pending, rather than merely being
  # asked not to run one by this advisory directive text alone.
  if [ "$g" = "implement" ]; then
    build_args+=(--batch-gate-deferral)
  fi
  [ "$hard_mode" = "true" ] && build_args+=(--hard)
  [ "${effort_flag:-}" = "fast" ] && build_args+=(--fast)
  [ -n "$model_flag" ] && build_args+=(--model "$model_flag")
  [ -n "$offload_ceiling_flag" ] && build_args+=(--offload-ceiling "$offload_ceiling_flag")
  [ "$solve_local_flag" = "true" ] && build_args+=(--solve-local)
  # Route-verdict policy forwarding (Phase 4): empty-value-skips-flag, the same convention as
  # every other flag in this block. route_spec_from_report[$t]/route_plan_tier[$t] are set by
  # apply_route_verdict_policy's accept path above, only for an accepted implement_direct /
  # light_plan / phased_plan verdict respectively -- absent for every other task (in particular
  # every task today, since no agent emits a route_verdict yet), so this is byte-identical to a
  # build before this feature existed in the common case.
  [ "${route_spec_from_report[$t]:-false}" = "true" ] && [ "$g" = "implement" ] && build_args+=(--spec-from-report)
  # Decision 6's sibling forward: route_spec_from_description[$t] is set only for an accepted
  # CREATION-TIME implement_direct verdict whose description cleared the admission gate's
  # minimum-substantive-length check above. Mutually exclusive with --spec-from-report per
  # dispatch by construction (apply_route_verdict_policy's implement_direct case arm never sets
  # both route_spec_from_report[$t] and route_spec_from_description[$t] for the same task), so no
  # further assertion is needed here beyond the two flags never being forwarded together.
  [ "${route_spec_from_description[$t]:-false}" = "true" ] && [ "$g" = "implement" ] && build_args+=(--spec-from-description)
  [ -n "${route_plan_tier[$t]:-}" ] && [ "$g" = "plan" ] && build_args+=(--plan-tier "${route_plan_tier[$t]}")
  # --probe-answer (Phase 3, the probe move): route_probe_answer[$t] is set by the aux-decision
  # loop's .probe-result.json carrier branch, far above this point in the cycle -- a confirmed
  # probe answer threaded into whichever plan dispatch this task gets THIS cycle. Same
  # empty-value-skips-flag convention as every other flag in this block.
  [ -n "${route_probe_answer[$t]:-}" ] && [ "$g" = "plan" ] && build_args+=(--probe-answer "${route_probe_answer[$t]}")
  # Phase 3 (Defect 3): a forced dispatch against an already-terminal task must survive
  # skill_validate_input's terminal-state gate inside orchestrate-build-dispatch.sh. Empty-value-
  # skips-flag, same convention as every other flag above: an ordinary (unforced) dispatch never
  # sets forced_this_cycle[$t], so this never appends for it.
  [ "${forced_this_cycle[$t]:-false}" = "true" ] && build_args+=(--allow-terminal)
  # --phase-number (H1, Phase 4): only ever set for a hard-mode implement candidate whose
  # heading-scan selected a phase this cycle — absent from every base-mode call and from a
  # hard-mode implement candidate that fell through to ordinary status-derived dispatch (no open
  # heading found, not inconclusive). Unlike --territory immediately below, --phase-number stays
  # hard-mode-implement-only: it names a within-plan phase number that base mode's ordinary
  # status-derived dispatch has no equivalent of.
  [ -n "${h1_next_phase[$t]:-}" ] && build_args+=(--phase-number "${h1_next_phase[$t]}")
  # --territory: NO LONGER hard-mode-only (see the "Sibling territory" header block above this
  # loop for the full contract). Built fresh for THIS task from every OTHER task
  # `probed_dispatch_post_h1` schedules this same cycle, in every mode. When this task is also a
  # hard-mode implement candidate with its own H1/H7 owned-files literal, the sibling payload is
  # MERGED into that same JSON object under a `concurrent_siblings` key (Decision 1) rather than
  # replacing it, so hard mode gains this cross-task fact too instead of it staying a base-mode-only
  # feature by another name. Empty-value-skips-flag: a single-task cycle (no siblings) and no H1
  # territory together produce no --territory flag at all, byte-identical to a build before this
  # feature existed.
  declare -a _sibling_tasks=()
  for _sib_t in "${probed_dispatch_post_h1[@]}"; do
    [ "$_sib_t" != "$t" ] && _sibling_tasks+=("$_sib_t")
  done
  sibling_territory_json=$(build_sibling_territory "$t" "${_sibling_tasks[@]}")
  territory_arg=""
  if [ -n "${h1_territory[$t]:-}" ]; then
    if [ -n "$sibling_territory_json" ]; then
      territory_arg=$(jq -n -c --argjson base "${h1_territory[$t]}" --argjson sibs "$sibling_territory_json" \
        '$base + {concurrent_siblings: $sibs.concurrent_siblings}')
    else
      territory_arg="${h1_territory[$t]}"
    fi
  else
    territory_arg="$sibling_territory_json"
  fi
  [ -n "$territory_arg" ] && build_args+=(--territory "$territory_arg")
  # --sibling-cloud-targets: built from the SAME `_sibling_tasks` list the --territory block
  # above already computed (every other task `probed_dispatch_post_h1` schedules this same
  # cycle, excluding $t) -- reused rather than recomputed, since the sibling set does not change
  # between the two flags. Scoped to this task's own `implement`-phase dispatch only: a plan's
  # "Cloud Offload Target" field is read only by an implement-phase candidate's own
  # <solver-cloud-context> consumer, and a research/plan-phase dispatch has no use for it.
  # Empty-value-skips-flag, the same convention as --territory immediately above: no siblings, no
  # implement-phase siblings, no sibling plan yet, or no sibling harvest all produce no flag at
  # all, byte-identical to a build before this feature existed.
  if [ "$g" = "implement" ]; then
    sibling_cloud_targets_json=$(build_sibling_cloud_targets "$t" "${_sibling_tasks[@]}")
    [ -n "$sibling_cloud_targets_json" ] && build_args+=(--sibling-cloud-targets "$sibling_cloud_targets_json")
  fi
  # --focus wiring (Phase 1): compose the user's own --focus text (any phase, from
  # orchestrate-cycle-plan.sh's own --focus flag) with the task's research_questions
  # (research phase only, unchanged source field) via the shared compose_focus() helper --
  # exactly one computation of this value, reused by the --dry-run row builder above. Pass
  # --focus only when the composed value is non-empty (empty-value-skips-flag, the same
  # convention every other flag in this block already uses); orchestrate-build-dispatch.sh's
  # already-built, already phase-gated --focus flag renders it into the dispatch file's
  # "User focus:" block -- no code change inside that script is needed. A task with neither a
  # user focus string nor research_questions (an ordinary not_started->research dispatch, or a
  # non-research phase with no --focus given) passes no --focus flag at all -- byte-for-byte
  # no-op, matching the pre-Phase-1 behavior exactly.
  task_composed_focus=$(compose_focus "$t" "$g")
  if [ -n "$task_composed_focus" ]; then
    build_args+=(--focus "$task_composed_focus")
  fi
  # --pending-gate-finding: computed above, right after this task's preflight write. Empty-
  # value-skips-flag, the same convention as --focus/--territory above.
  if [ -n "$pending_gate_finding" ]; then
    build_args+=(--pending-gate-finding "$pending_gate_finding")
  fi
  # --dirty-warning: the invocation-scoped warning captured once by cycle_plan_admission()
  # above, threaded unmodified into EVERY dispatch row of this invocation (first cycle and
  # later cycles alike -- a later cycle replays the same first-cycle snapshot rather than
  # re-deriving it). Empty-value-skips-flag, the same convention as --focus/--territory above.
  # A warning too large to ride one argument (the kernel caps a single argument string at
  # 128 KiB on Linux, and an over-limit argument makes the exec itself fail) is handed over
  # through a temporary file via --dirty-warning-file instead; the file is removed as soon as
  # the builder returns.
  dirty_warning_handoff_file=""
  if [ -n "${invocation_dirty_warning:-}" ]; then
    if [ "${#invocation_dirty_warning}" -gt "$DIRTY_WARNING_INLINE_MAX" ]; then
      dirty_warning_handoff_file=$(mktemp "${TMPDIR:-/tmp}/orchestrate-dirty-warning.XXXXXX")
      printf '%s' "$invocation_dirty_warning" > "$dirty_warning_handoff_file"
      build_args+=(--dirty-warning-file "$dirty_warning_handoff_file")
    else
      build_args+=(--dirty-warning "$invocation_dirty_warning")
    fi
  fi
  if run_capture_stdout dispatch_json bash "$SCRIPT_DIR/orchestrate-build-dispatch.sh" "$t" "$g" "${build_args[@]}"; then
    build_exit=0
  else
    build_exit=$?
  fi
  [ -n "$dirty_warning_handoff_file" ] && rm -f "$dirty_warning_handoff_file"
  if [ "$build_exit" -ne 0 ]; then
    echo "[orchestrate] WARNING: orchestrate-build-dispatch.sh failed for task #$t (exit $build_exit): ${CAPTURE_DIAG:-$dispatch_json}" >&2
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" '{task: $t, reason: "orchestrate-build-dispatch.sh failed; deferring to a later cycle"}')")
    continue
  fi
  dispatch_file=$(echo "$dispatch_json" | jq -r '.dispatch_file')
  dispatch_model=$(echo "$dispatch_json" | jq -r '.model')
  [ -z "$dispatch_model" ] && dispatch_model_json="null" || dispatch_model_json="\"$dispatch_model\""

  # ── DELIVERABLE 2: post-compose Identity-vs-state consistency assertion ────────────────────────
  # The backstop that makes the whole seq-decided-after-compose defect class non-silent
  # independently of whether the replay hoist above is perfect: if the dispatch file this cycle
  # just composed ever disagrees with the seq this cycle itself decided (mint or replay), defer
  # the row LOUDLY with an explicit reason rather than dispatching a file the postflight's own
  # seq check will later disagree with. Parses the Identity value directly OFF THE FILE rather
  # than through cycle_plan_dispatch_hash()'s normalizer -- that normalizer deliberately STRIPS
  # the `dispatch_seq`/`dispatch_start_ts` lines before hashing (see its own comment), so routing
  # this check through it would make the check vacuous by construction; this check and that hash
  # guard are deliberately independent and this check must never disturb the hash. A missing or
  # unparseable Identity line is treated as a disagreement (defer loudly), never as a pass --
  # an unreadable file is exactly the situation this backstop exists for.
  _idc_identity_seq=$(grep -m1 '^- dispatch_seq: ' "$dispatch_file" 2>/dev/null | sed 's/^- dispatch_seq: //') || _idc_identity_seq=""
  if [ -z "$_idc_identity_seq" ] || [ "$_idc_identity_seq" != "$task_dispatch_seq" ]; then
    echo "[orchestrate] WARNING: task #$t's composed dispatch file Identity dispatch_seq ('${_idc_identity_seq:-<missing>}') disagrees with this cycle's own decided dispatch_seq ($task_dispatch_seq) -- deferring rather than dispatching a file the postflight's own seq check would later disagree with. dispatch_file=$dispatch_file" >&2
    out_deferred_rows+=("$(jq -n -c --argjson t "$t" --arg identity_seq "${_idc_identity_seq:-}" --argjson state_seq "$task_dispatch_seq" \
      '{task: $t, reason: ("composed dispatch file Identity dispatch_seq (" + (if $identity_seq == "" then "<missing>" else $identity_seq end) + ") disagrees with this cycle'\''s decided dispatch_seq (" + ($state_seq|tostring) + "); deferring to a later cycle")}')")
    continue
  fi

  # ── Fix 2: identical-dispatch content hashing and per-task streak accounting ───────────────────
  # Runs immediately after dispatch_file is resolved and BEFORE any budget-charge side effect
  # below, so a halt (streak >= 2, just below) can back out cleanly without having charged
  # anything yet. `_idh_streak` stays 0 (never halts) when the hash degrades (sha256sum missing or
  # the just-written file unreadable) -- disabling the guard for this run rather than failing it.
  #
  # Streak-freeze backstop (deploy_pending vs. identical-dispatch composition defect): a task
  # refused by the postflight completion-deploy gate (exit 6) is deploy-blocked and therefore
  # NECESSARILY re-derives a byte-identical dispatch next cycle -- that is the deterministic
  # signature of its own deploy-gated situation, not evidence of genuine non-convergence. Freeze,
  # never suppress: when this task's OWN .return-meta.json carries deploy_pending:true (read
  # fresh here, via the same lookup_project + task_lookup_dir resolution the checkpoint's
  # deploy_pending_any scan above already uses -- deliberately NEVER the batch-wide
  # deploy_pending_any, so a sibling's deploy-pending state can never mask THIS task's genuine
  # churn) and the hash matches the previous cycle's for the same phase, the streak counter is
  # left at its current persisted value -- not incremented, and not reset to 1 either, so a
  # pre-existing genuine streak survives the deploy-gated interruption intact. The `_idh_streak
  # -ge 2` halt block below is completely unmodified: the freeze acts only on this counter's
  # input, so halt semantics are untouched for every non-deploy-pending task. The Phase-2 post-
  # deploy reconcile pass above is the reason this freeze is even needed only as a backstop: once
  # that reconcile clears deploy_pending (via update-task-status.sh's completion chokepoint), this
  # per-task read goes back to false and the guard is fully live again for that task -- an
  # uncleared marker would otherwise arm this freeze permanently.
  _idh_streak=0
  if _idh_hash=$(cycle_plan_dispatch_hash "$dispatch_file"); then
    _idh_prev_hash=$(mt_get --arg t "$t" '.last_dispatch_hash[$t] // ""')
    _idh_prev_phase=$(mt_get --arg t "$t" '.last_dispatch_phase[$t] // ""')

    _idh_deploy_pending="false"
    _idh_dp_entry="$(lookup_project "$t" 2>/dev/null || true)"
    if [ -n "$_idh_dp_entry" ] && [ "$_idh_dp_entry" != "null" ]; then
      _idh_dp_pname="$(echo "$_idh_dp_entry" | jq -r '.project_name // ""' 2>/dev/null || true)"
      if [ -n "$_idh_dp_pname" ]; then
        _idh_dp_dir="${PROJECT_ROOT}/$(task_lookup_dir "$t" "$_idh_dp_pname" "$PROJECT_ROOT")"
        _idh_dp_meta="${_idh_dp_dir}/.return-meta.json"
        if [ -f "$_idh_dp_meta" ]; then
          _idh_dp_flag="$(jq -r '.deploy_pending // false' "$_idh_dp_meta" 2>/dev/null || true)"
          [ "$_idh_dp_flag" = "true" ] && _idh_deploy_pending="true"
        fi
      fi
    fi

    # ── Streak-freeze backstop #2 (independent phase-progress signal vs. the no-phase-content
    # composition defect): for an ordinary (non-hard-mode) multi-phase `implement` dispatch, the
    # composed dispatch body carries NO phase-progress content at all (the dispatch's only
    # phase-progress interpolation, `## Phase Mission`'s `PHASES COMPLETED: <n> of <m>` line, is
    # gated on `--phase-number`, which is set for a hard-mode phase-scoped candidate only) -- so
    # closing a real plan phase between two cycles changes no line of the hashed body, and the
    # hash-match-twice-in-a-row halt below would read genuine, committed progress as
    # non-convergence. D1: the independent signal is the plan file's OWN `[COMPLETED]`/
    # `[COMPLETED WITH EXCLUSIONS]` phase-heading count, never the handoff's self-reported
    # `phases_completed` -- the plan file is ground truth already committed to the repository by
    # the time the next cycle composes, whereas the handoff's self-report can be stale, absent on
    # a `partial` return, or in active disagreement with the markers (the H1 marker/handoff
    # crosscheck a few hundred lines above exists precisely because the two can diverge). D6:
    # scoped to `[ "$g" = "implement" ]` only -- research and plan phases have no plan-phase
    # concept, so their hash accounting is byte-for-byte identical to before this signal existed.
    # D5: a non-conforming heading, or no resolvable plan file, makes the signal UNAVAILABLE, never
    # zero -- "unavailable" must never be spelled "0 phases completed", which would read as an
    # advance the instant any count later appeared, silently neutering the guard for genuine
    # non-convergence. This is a PERSISTED SIDE-CHANNEL (`last_dispatch_phases_completed`,
    # initialized above), never dispatch-body content: it is per-PROGRESS-varying, not
    # per-cycle-varying, so the STANDING OBLIGATION in cycle_plan_dispatch_hash()'s own header
    # (extend the strip pattern for any new per-cycle-varying dispatch-body content) does not apply
    # to it, and it must never be added to that strip pattern nor converted into a hashed body
    # line. Reuses the SAME task-directory resolution the `deploy_pending` branch above just
    # computed (`_idh_dp_dir`) rather than re-resolving it a second time.
    _idh_progress_available="false"
    _idh_progress_count=""
    if [ "$g" = "implement" ] && [ -n "${_idh_dp_dir:-}" ]; then
      _idh_plan_path=$(ls -1 "${_idh_dp_dir}/plans/"*.md 2>/dev/null | sort -V | tail -1) || _idh_plan_path=""
      if [ -n "$_idh_plan_path" ] && [ -f "$_idh_plan_path" ]; then
        # Whole-file conformance gate BEFORE any filtered scan -- same ordering obligation as H1's
        # own resume-scan-conformance-gate above (a non-conforming heading is INVISIBLE to
        # PHASE_HEADING_DONE_ERE, not merely unmatched; D5 requires treating that as "unavailable"
        # rather than silently under-counting).
        if has_nonconforming_phase_headings "$_idh_plan_path"; then
          warn_nonconforming "$_idh_plan_path" "orchestrate-cycle-plan-identical-dispatch-progress-signal" || true
        else
          # `x=$(grep -c ...) || x=0` idiom, never `x=$(grep -c ... || echo 0)` -- grep -c already
          # prints "0" before exiting 1 on zero matches, so the latter form emits two lines and
          # breaks the numeric `-gt` compare below (the H1 marker-crosscheck site above carries
          # this same warning inline).
          _idh_progress_count=$(grep -cE "$PHASE_HEADING_DONE_ERE" "$_idh_plan_path" 2>/dev/null) || _idh_progress_count=0
          case "$_idh_progress_count" in ''|*[!0-9]*) _idh_progress_count=0 ;; esac
          _idh_progress_available="true"
        fi
      fi
    fi

    if [ -n "$_idh_hash" ] && [ "$_idh_hash" = "$_idh_prev_hash" ] && [ "$g" = "$_idh_prev_phase" ]; then
      _idh_prev_progress=""
      [ "$_idh_progress_available" = "true" ] && _idh_prev_progress=$(mt_get --arg t "$t" '.last_dispatch_phases_completed[$t] // ""')
      if [ "$_idh_deploy_pending" = "true" ]; then
        _idh_streak=$(mt_get --arg t "$t" '.identical_dispatch_streak[$t] // 0')
        echo "[orchestrate] IDENTICAL DISPATCH: task #$t $g content matches the previous one, but the task is deploy-pending -- streak frozen at ${_idh_streak}, not charged as churn." >&2
      elif [ "$_idh_progress_available" = "true" ] && [ -n "$_idh_prev_progress" ] && [ "$_idh_progress_count" -gt "$_idh_prev_progress" ]; then
        # D3 (freeze, never suppress; re-arm every cycle): a strictly-increased plan-file
        # completed-phase count between two hash-identical compositions means a real plan phase
        # landed in between -- the guard's own premise ("re-issuing an identical dispatch means no
        # progress is being made") is false here. Read the persisted streak WITHOUT incrementing
        # and WITHOUT resetting it to 1, so a pre-existing genuine streak survives this
        # interruption intact; the new count is still persisted unconditionally below, so the next
        # cycle's comparison re-arms and a second non-advancing repeat accumulates normally. D4
        # (seed, not freeze): a MISSING prior measurement is excluded by the `-n
        # "$_idh_prev_progress"` test above, so the very first repeat is never forgiven for free.
        _idh_streak=$(mt_get --arg t "$t" '.identical_dispatch_streak[$t] // 0')
        echo "[orchestrate] IDENTICAL DISPATCH: task #$t $g content matches the previous one, but the plan file's completed-phase count advanced ${_idh_prev_progress} -> ${_idh_progress_count} -- streak frozen at ${_idh_streak}, not charged as churn." >&2
      else
        _idh_streak=$(( $(mt_get --arg t "$t" '.identical_dispatch_streak[$t] // 0') + 1 ))
        mt_set --arg t "$t" --argjson s "$_idh_streak" '.identical_dispatch_streak[$t] = $s'
        if [ "$_idh_streak" -gt 1 ]; then
          echo "[orchestrate] IDENTICAL DISPATCH: task #$t $g dispatch content matches the previous one (streak=$_idh_streak) -- ${dispatch_file}" >&2
        fi
      fi
    else
      _idh_streak=1
      mt_set --arg t "$t" --argjson s "$_idh_streak" '.identical_dispatch_streak[$t] = $s'
    fi
    mt_set --arg t "$t" --arg h "$_idh_hash" '.last_dispatch_hash[$t] = $h'
    mt_set --arg t "$t" --arg p "$g" '.last_dispatch_phase[$t] = $p'
    # D3's re-arm: persisted unconditionally whenever the signal is available, regardless of
    # which branch above fired, so the NEXT cycle's comparison is always against the freshest
    # measurement -- never only on a freeze, or a stalled-forever task would never resume
    # incrementing the streak once it stopped advancing.
    if [ "$_idh_progress_available" = "true" ]; then
      mt_set --arg t "$t" --argjson c "$_idh_progress_count" '.last_dispatch_phases_completed[$t] = $c'
    fi
  elif [ "$?" -eq 2 ]; then
    echo "[orchestrate] NOTICE: identical-dispatch convergence guard disabled for this run (sha256sum unavailable, or task #$t's just-written dispatch file was unreadable)." >&2
  fi

  # ── Fix 2: halt on a second consecutive identical dispatch (N=2) ────────────────────────────────
  # Backs out every side effect already taken for this task THIS cycle rather than issuing a
  # dispatch that would be byte-identical to the one just refused. `orchestrate-unwind-dispatch.sh`
  # is deliberately NOT invoked here -- its own header declares it a by-hand tool "never invoked
  # automatically by the orchestrate loop." Nothing below this block runs for a halted task: no
  # agent resolution, no budget charge, no --flush-seq, no pending_dispatch record, no dispatch row.
  if [ "$_idh_streak" -ge 2 ]; then
    echo "[orchestrate] IDENTICAL DISPATCH HALT: task #$t $g dispatch content matched the previous dispatch twice in a row (streak=$_idh_streak) -- halting this task for the rest of the run rather than re-issuing an identical dispatch." >&2
    rm -f "$dispatch_file"
    if [ -n "$_pd_prior_status" ]; then
      _idh_restore_filter='(.active_projects[] | select(.project_number == $num)) |= (
        .status = $status
        | (if $lu == "" then del(.last_updated) else .last_updated = $lu end)
        | (if $sid == "" then del(.session_id) else .session_id = $sid end)
      )'
      bash "$SCRIPT_DIR/state-write.sh" "$_idh_restore_filter" \
        --session-id "$session_id" \
        --argjson num "$t" \
        --arg status "$_pd_prior_status" \
        --arg lu "$_pd_prior_last_updated" \
        --arg sid "$_pd_prior_session_id" \
        --regen-todo || echo "WARN: orchestrate-cycle-plan.sh: identical-dispatch halt could not restore task #$t's pre-dispatch status (non-fatal; the halt itself still applies)." >&2
    fi
    bash "$SCRIPT_DIR/task-lock.sh" release "$t" "$session_id" >/dev/null 2>&1 || true
    mt_set --argjson t "$t" '.identical_dispatch_halted = ((.identical_dispatch_halted + [$t]) | unique)'
    out_blocked_rows+=("$(jq -n -c --argjson t "$t" --argjson n "$_idh_streak" '{task: $t, reason: ("identical-dispatch convergence guard: dispatch content matched the previous dispatch " + ($n|tostring) + " times in a row; halted for the rest of this run -- re-invoke /orchestrate to continue")}')")
    continue
  fi

  agent=$(resolve_agent "$g" "${task_types[$t]}" "$t")
  if [ "$g" = "research" ]; then
    mt_set --arg t "$t" --arg a "$agent" '.research_agents[$t] = $a'
  elif [ "$g" = "implement" ]; then
    mt_set --arg t "$t" --arg a "$agent" '.implement_agents[$t] = $a'
  fi
  mt_set --arg t "$t" --arg d "${task_descriptions[$t]:-}" '.descriptions[$t] = $d'

  # Decision 1 — charge this task's per-task cycle budget now that a dispatch row for it is
  # actually being built this cycle (mirrors single-task Stage 7's "increment cycle_count after a
  # dispatch" idiom, scoped per task), and flush the new value back to the durable
  # ${TASK_DIR}/.orchestrator-loop-guard file so it survives past this ephemeral mt_state_file.
  #
  # Item (b), durable CROSS-invocation half (the in-session half is the plan_cache replay near
  # the top of this script, which already short-circuits the trivial "re-run this exact
  # composition with nothing new" case before this point is ever reached again within one
  # session). The replay-vs-charge DECISION itself (`_pd_replay`, and `_pd_seq` when it is true)
  # was already made above, before the mint and before orchestrate-build-dispatch.sh composed
  # $dispatch_file -- deliberately hoisted there so the seq used to compose the file is the one
  # this branch commits to (see that block's own comment for why). This branch now only owns the
  # side effects that genuinely need $dispatch_file: the REPLAY log line, the budget charge,
  # --flush-seq, the prior_* pre-image capture, and --record-pending.
  if [ "$_pd_replay" = "true" ]; then
    task_new_cycle_count=$(mt_get --arg t "$t" '(.cycle_counts[$t] // 0)')
    echo "[orchestrate] UNCONSUMED DISPATCH REPLAY: task #$t's $g dispatch (seq=$_pd_seq) was already charged by a prior invocation and never consumed (its recorded dispatch_file still exists on disk) -- reusing that charge instead of charging again." >&2
  else
    task_new_cycle_count=$(mt_get --arg t "$t" '((.cycle_counts[$t] // 0) + 1)')
    mt_set --arg t "$t" --argjson v "$task_new_cycle_count" '.cycle_counts[$t] = $v'
    # Per-run cycle-budget contract: durable `cycle_count` is no longer flushed here (the budget
    # itself never persists past this run). What DOES still need a durable flush is
    # `dispatch_seq_counter` -- this task's own mt_json.dispatch_seq_counter was already minted
    # (incremented) at section (i) above, at exactly `task_dispatch_seq`; persist that same value
    # now via --flush-seq so a LATER run's own (a2) seeding sees it and never mints a repeat.
    bash "$SCRIPT_DIR/orchestrate-loop-guard-init.sh" --flush-seq "$task_dir_abs" "$task_dispatch_seq" >/dev/null 2>&1 || true
    # Unwind-support pre-image (`orchestrate-unwind-dispatch.sh`'s Phase 1): the four `prior_*`
    # fields below are the ONLY input the unwind script needs beyond what pending_dispatch already
    # carried -- the pre-dispatch status triple (captured just above, immediately before
    # skill_preflight_update overwrote it) and the durable dispatch_seq_counter as it stood before
    # THIS charge's own --flush-seq call just above (captured earlier still, in the (a2)-adjacent
    # seed loop at the top of this script -- the earliest point that reads this task's durable
    # guard file this run). Recorded only on this non-replay path: a replay branch (above) reuses
    # an existing pending_dispatch record verbatim and must never overwrite its pre-image with the
    # CURRENT (already in-flight) status.
    _pd_prior_seq_counter="${pd_prior_dsc[$t]:-0}"
    _pd_record_json=$(jq -n -c --argjson seq "$task_dispatch_seq" --arg phase "$g" \
      --argjson forced "$_pd_forced_this_cycle" --arg df "$dispatch_file" \
      --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --arg prior_status "$_pd_prior_status" --arg prior_last_updated "$_pd_prior_last_updated" \
      --arg prior_session_id "$_pd_prior_session_id" --argjson prior_dsc "$_pd_prior_seq_counter" \
      '{seq: $seq, phase: $phase, forced: $forced, dispatch_file: $df, recorded_at: $ts,
        prior_status: $prior_status, prior_last_updated: $prior_last_updated,
        prior_session_id: $prior_session_id, prior_dispatch_seq_counter: $prior_dsc}')
    bash "$SCRIPT_DIR/orchestrate-loop-guard-init.sh" --record-pending "$task_dir_abs" "$_pd_record_json" >/dev/null 2>&1 || true
  fi

  # `force` (Phase 7 addition, orchestrate-cycle-postflight.sh's --force-invoked wiring): this is
  # the ONLY point in the whole per-cycle pipeline where "was this task's phase forced this
  # cycle" is known -- forced_this_cycle[$t] was computed above (per-candidate force_phases
  # consumption) and the queue is popped just above this row, so by the time Stage MT-4 reads
  # this row back the pop has already happened and the information would otherwise be lost.
  # Threading it through the row (rather than recomputing it downstream) is the same shape as
  # every other per-task field this row already carries.
  force_json="false"; [ "${forced_this_cycle[$t]:-false}" = "true" ] && force_json="true"
  live_adv_frag=$(adv_fragment_json "$t")
  out_dispatch_rows+=("$(jq -n -c --argjson t "$t" --arg p "$g" --arg a "$agent" --argjson dm "$dispatch_model_json" --arg df "$dispatch_file" --argjson force "$force_json" --arg focus "$task_composed_focus" --argjson adv "$live_adv_frag" \
    '{task: $t, phase: $p, agent: $a, model: $dm, dispatch_file: $df, force: $force, focus: $focus} + $adv')")
done

mt_set --argjson c "$new_cycle_count" '.cycle_count = $c'
mt_save

# ── Batch-gate-pending marker (Phase 4 of the gate-ceiling-fit work; see
# context/contracts/batch-gate-stage.md's single-task invariance section) ───────────────────
# Write a durable, staleness-bounded marker whenever THIS cycle dispatched at least one
# `implement` phase -- gated on `.implement_agents` being non-empty (the EXACT trigger
# orchestrate-batch-gate.sh's own no-op check already reads), NEVER on task count. This is what
# makes a batch of one receive the same mechanical guard a genuine multi-task batch gets: the
# `--batch-gate-deferral` directive above (see its own comment) is no longer task-count-gated
# either, and the entry guards Phase 5 adds read THIS marker, not task count, to decide whether
# an unfiltered battery must defer. `specs/.orchestration/` is already ignored wholesale
# (`specs/.gitignore`'s `**/.orchestration/` rule), so this marker needs no new ephemeral class.
# A `--dry-run` invocation writes nothing, mirroring orchestrate-batch-gate.sh's own no-mutation
# dry-run contract (mt_save itself is already a no-op under --dry-run, see its own definition
# above; this block adds its own explicit guard rather than relying on that side effect alone).
if [ "$dry_run" != "true" ]; then
  _bgp_implement_count="$(mt_get_json '(.implement_agents // {}) | length' 2>/dev/null)"
  case "$_bgp_implement_count" in ''|*[!0-9]*) _bgp_implement_count=0 ;; esac
  if [ "$_bgp_implement_count" -gt 0 ]; then
    mkdir -p "$PROJECT_ROOT/specs/.orchestration" 2>/dev/null || true
    _bgp_marker_file="$(batch_gate_marker_path "$PROJECT_ROOT" "$session_id")"
    _bgp_written_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    jq -n -c --arg sid "$session_id" --argjson pid "$$" --arg wa "$_bgp_written_at" \
      --argjson task_numbers "$(mt_get_json '.task_numbers // []')" \
      --argjson dispatch_seq "$(mt_get_json '.dispatch_seq // {}')" \
      '{session_id: $sid, pid: $pid, written_at: $wa, task_numbers: $task_numbers, dispatch_seq: $dispatch_seq}' \
      > "${_bgp_marker_file}.tmp" 2>/dev/null && mv "${_bgp_marker_file}.tmp" "$_bgp_marker_file" 2>/dev/null \
      || echo "[orchestrate-cycle-plan] WARNING: could not write batch-gate-pending marker at $_bgp_marker_file (non-fatal; the batch-gate entry guards fail OPEN on a missing marker, same as today)" >&2
  fi
fi

# ── Open close-battery obligations (Phase 5 of the gate-ceiling-fit work; see
# context/contracts/batch-gate-stage.md's "Open Close Obligations" section) ──────────────────
# Surface every STALE batch-gate-pending marker found under the repository -- any session, not
# only this one -- as an open obligation THIS invocation's own consolidated output can render.
# A stale marker means a prior orchestration dispatched an implement phase and never reached
# Move 4's batch gate stage to discharge it (a stop verdict, a crash, an operator interrupt):
# the complete gate set it owed is still owed, nobody has reported it until now. This session's
# OWN marker (just written above, when applicable) is never stale at this instant, so it is
# never included here by construction -- no special-case exclusion needed. Read-only: recording
# never removes or mutates a marker; discharge (removal) stays orchestrate-batch-gate.sh's own
# job on a clean close (see that script's "Open Close Obligations" discharge logic). Runs
# unconditionally (even under --dry-run): this is a read of ambient repository state, not a
# mutation of this cycle's own work.
# jq -s (slurp) collects zero, one, or many JSONL lines into a single array uniformly.
_bgo_roster_json="$(batch_gate_marker_roster "$PROJECT_ROOT" 2>/dev/null | jq -s -c '.' 2>/dev/null)"
[ -z "$_bgo_roster_json" ] && _bgo_roster_json='[]'
_bgo_stale_json="$(echo "$_bgo_roster_json" | jq -c '[.[] | select(.stale == true)]' 2>/dev/null)"
[ -z "$_bgo_stale_json" ] && _bgo_stale_json='[]'
mt_set --argjson obl "$_bgo_stale_json" '.close_battery_obligations = $obl'

convergence_guard_evaluate
emit_and_exit "$new_cycle_count"
}
orchestrate_cycle_plan_main
