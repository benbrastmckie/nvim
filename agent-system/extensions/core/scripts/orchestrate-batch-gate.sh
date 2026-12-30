#!/usr/bin/env bash
# orchestrate-batch-gate.sh - The once-per-invocation shared verify-deploy.sh gate stage for a
# multi-task /orchestrate batch (Mechanism B of the batch-shared verify-deploy-gate design;
# Mechanism A is orchestrate-build-dispatch.sh's `## Batch Gate Deferral` section).
#
# Runs the complete verify-deploy.sh gate set EXACTLY ONCE for the whole batch and attributes
# each confirmed finding back to the task(s) whose own modified_files plausibly caused it --
# reusing scripts/lib/deploy-baseline-lib.sh's existing per-task attribution function
# (deploy_baseline_self_attributable_findings) rather than building a new one. A finding
# attributable to NO task is recorded as a batch-level unattributed finding and stays blocking --
# never dropped, never assigned to one arbitrary task.
#
# SINGLE-CAPTURE DISTINCTION (read before assuming this re-triggers the rejected design recorded
# in context/patterns/batch-orchestration-guardrails.md): that design shared ONE capture across
# the Inter-Cycle Redeploy Checkpoint's own pre/post pair, straddling a DEPLOY boundary -- unsafe
# because roughly 41 of 73 Gate-8 suites resolve the DEPLOYED copy of their subject-under-test in
# preference to the source-store copy, so a pre-redeploy capture and a post-redeploy capture are
# provably not interchangeable there. THIS stage shares one capture across sibling TASKS inside
# ONE already-deployed tree, after each has already committed its own work -- it never straddles
# a deploy boundary. The two designs differ on exactly that axis; this stage does not re-trigger
# the rejection.
#
# Trigger condition: a no-op (exit 0, one explanatory line, no `batch_gate` key written) unless
# at least one implement-phase dispatch occurred this invocation -- read from the state file's
# `.implement_agents` map (populated by orchestrate-cycle-plan.sh whenever an implement dispatch
# is composed; never reset mid-invocation). Mirrors the "don't fire on every invocation
# regardless of relevance" reasoning already recorded for the Inter-Cycle Redeploy Checkpoint.
#
# Usage:
#   orchestrate-batch-gate.sh --session SID --state-file PATH [--dry-run]
#
# --state-file PATH is the multi-task state file path directly (the SAME file
# orchestrate-cycle-plan.sh/orchestrate-cycle-postflight.sh call mt_state_file -- typically
# specs/.orchestration/.orchestrator-multi-state-<session_id>.json), never specs/state.json.
# This script never reads or writes specs/state.json or any individual task's own state; its
# only durable side effect is the `batch_gate` key it adds to this one file.
#
# --dry-run: computes and prints the same summary to stdout, but writes nothing to PATH.
#
# Exit codes:
#   0 - ran (including the no-op trigger-condition-not-met case) successfully
#   2 - usage error (missing/invalid arguments, or --state-file not found)
#
# Sets no shell options a caller inherits (this script runs as its own process, invoked by
# skill-orchestrate/SKILL.md's Move 4; it is never sourced).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/batch-gate-marker-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/verification-scope-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/full-sweep-cadence-lib.sh"

# INDEPENDENT-COPY CROSS-REFERENCE: `deploy-baseline-lib.sh`'s exported
# `deploy_baseline_command_snapshot` implements this exact same declared-command/named-run-dir/
# CLOSING-GATE-UNUSABLE-synthesis shape. This function stays a deliberate independent copy
# rather than a caller of that one, because `_bg_bounded_snapshot` below dispatches this
# function through `export -f` into a `bash -c` child shell, which requires a self-contained
# function with no sourced-library dependency -- a function here that called back into the
# sourced library would not be visible in that child shell. The two must move together by hand;
# no behavior change is intended at this call site from that other function's existence.
#
# _bg_closing_gate_snapshot <command> <project_root> -- stdout: sorted, de-duplicated
# `^FINDING ` lines from running a repository-declared `closing_gate` command, in the same shape
# deploy_findings_snapshot produces for verify-deploy.sh -- what lets the existing
# Capture/Confirm/Attribute pipeline below consume either source unmodified. Unlike
# deploy_findings_snapshot, this never passes `--findings`/`--quiet`/`--override-batch-gate-
# deferral`: a declared closing_gate command has its own CLI, unrelated to verify-deploy.sh's.
#
# THE ONE DELIBERATE EXCEPTION to this declaration surface's otherwise-absolute fail-open
# posture (context/standards/repo-level-declarations.md's "Decisions Settled" section): a
# declared-but-UNUSABLE command -- nonzero exit, and no parseable `^FINDING ` line in its output
# -- becomes a batch-level UNATTRIBUTED finding naming the declared command itself, never a
# clean (empty) result. A silently empty finding set from a repository's own closing gate reads
# as green, which is worse than a loud, attributed failure a human can act on. A nonzero exit
# that DOES carry at least one `^FINDING ` line is read normally (the command's own genuine
# findings), exactly like a `verify-deploy.sh` run that failed gates and reported them.
#
# Invoked only INDIRECTLY, by name, through _bg_bounded_snapshot's `export -f "$fn"` dispatch
# below -- shellcheck's static analysis cannot trace that, hence the disable immediately below.
# shellcheck disable=SC2329
_bg_closing_gate_snapshot() {
  local _bgcg_cmd="$1"
  local _bgcg_root="$2"
  local _bgcg_rc=0
  local _bgcg_out
  _bgcg_out="$(cd "$_bgcg_root" 2>/dev/null && eval "$_bgcg_cmd" 2>/dev/null)" || _bgcg_rc=$?
  local _bgcg_findings
  _bgcg_findings="$(printf '%s\n' "$_bgcg_out" | grep '^FINDING ' | sort -u || true)"
  if [ "$_bgcg_rc" -ne 0 ] && [ -z "$_bgcg_findings" ]; then
    echo "FINDING gate0 [CLOSING-GATE-UNUSABLE] declared closing_gate command exited ${_bgcg_rc} with no parseable FINDING line: ${_bgcg_cmd}"
    return 0
  fi
  printf '%s\n' "$_bgcg_findings"
  return 0
}

# BATCH_GATE_BATTERY_TIMEOUT_SEC (gate-ceiling-fit internal wall-clock bound): default 1800
# (30 minutes), env-overridable. Derivation: this stage's own contract records a two-pass
# battery running past 28 minutes against roughly 210 suite files, so a per-snapshot bound of 30
# minutes leaves headroom while keeping the stage's worst case bounded and known. A runaway
# snapshot surfaces as a loud, blocking, unattributed [CLOSE-BATTERY-TIMEOUT] finding instead of
# as unbounded detached wall clock -- this bound is internal to this script because its own Move
# 4 launch is fire-and-forget and never awaited by any caller (see this file's own header);
# there is no caller-side wait to bound instead.
BATCH_GATE_BATTERY_TIMEOUT_SEC="${BATCH_GATE_BATTERY_TIMEOUT_SEC:-1800}"

# _bg_bounded_snapshot <label> <snapshot_function> [args...] -- wraps either
# deploy_findings_snapshot or _bg_closing_gate_snapshot in `timeout
# $BATCH_GATE_BATTERY_TIMEOUT_SEC`. Both candidate functions are self-contained (neither calls
# into any OTHER sourced library function), so this exports the named function via `export -f`
# and calls it directly in the child shell -- hermetic by construction, with no re-sourcing step
# that could interact with a library's own top-level `read -d ''` heredoc under `set -e` (the
# hazard this approach was chosen specifically to route around; confirmed by direct test before
# this landed). On timeout (rc 124 from `timeout`), synthesizes an identifier-free
# `[CLOSE-BATTERY-TIMEOUT]` FINDING naming the bound -- carries no task identifier, so it lands
# in the unattributed set and stays blocking. The FINDING line's own text is deliberately
# IDENTICAL regardless of <label> (Capture or Confirm): the Confirm step downstream intersects
# the Capture and Confirm snapshots by exact line match (deploy_baseline_confirm_new_findings),
# so a persistently runaway battery must reproduce the SAME line on both calls to be confirmed
# rather than dropped as flaky -- a label-varying line would never match itself across the two
# calls and would silently vanish instead of blocking. <label> is used for the stderr notice
# only, modelled on _bg_closing_gate_snapshot's own `[CLOSING-GATE-UNUSABLE]` pattern above.
_bg_bounded_snapshot() {
  local _bgbs_label="$1" _bgbs_fn="$2"
  shift 2
  # shellcheck disable=SC2163  # `export -f "$_bgbs_fn"` IS the intended indirection: $_bgbs_fn
  # expands to the function's own name string before `-f` tells export to treat it as one;
  # confirmed working at runtime (export -f accepts the expanded name correctly; shellcheck's
  # warning is a known false positive for this exact "export -f over a variable" shape).
  export -f "$_bgbs_fn" >/dev/null 2>&1
  # Census instrumentation (gate-ceiling-fit invocation-cost-profile work): deploy_findings_snapshot
  # (one candidate $_bgbs_fn) calls deploy_findings_census_record internally, a SEPARATE function
  # in the same sourced library -- `export -f` only exports the one named function into the
  # `bash -c` child below, so the census recorder must be exported too or the child's call to it
  # fails with "command not found". Harmless no-op when $_bgbs_fn is _bg_closing_gate_snapshot
  # instead, which never calls it. DEPLOY_SNAPSHOT_CENSUS_SITE/_SESSION are plain environment
  # exports (not `export -f`), which cross the same child-shell boundary automatically -- site is
  # attributed per label (Capture or Confirm) so the two snapshots are distinguishable in the
  # census; session is this invocation's own --session argument, since $session_id itself (a
  # plain, unexported shell variable) is invisible inside the child.
  export -f deploy_findings_census_record >/dev/null 2>&1 || true
  export DEPLOY_SNAPSHOT_CENSUS_SITE="batch-gate:${_bgbs_label}"
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="$session_id"
  local _bgbs_rc=0
  local _bgbs_out
  # shellcheck disable=SC2016  # the single-quoted bash -c script body is deliberate: it must
  # NOT expand $_bgbs_inner_fn/$@ in THIS (outer) shell's quoting context -- they are the CHILD
  # shell's own positional parameters, substituted only after bash -c starts the child.
  _bgbs_out="$(timeout "$BATCH_GATE_BATTERY_TIMEOUT_SEC" bash -c '_bgbs_inner_fn="$1"; shift; "$_bgbs_inner_fn" "$@"' _ "$_bgbs_fn" "$@" 2>/dev/null)" || _bgbs_rc=$?
  if [ "$_bgbs_rc" -eq 124 ]; then
    echo "[orchestrate-batch-gate] the ${_bgbs_label} snapshot exceeded BATCH_GATE_BATTERY_TIMEOUT_SEC=${BATCH_GATE_BATTERY_TIMEOUT_SEC}s and was terminated" >&2
    echo "FINDING gate0 [CLOSE-BATTERY-TIMEOUT] shared gate battery snapshot exceeded BATCH_GATE_BATTERY_TIMEOUT_SEC=${BATCH_GATE_BATTERY_TIMEOUT_SEC}s and was terminated"
    return 0
  fi
  printf '%s\n' "$_bgbs_out"
  return 0
}

usage() {
  cat <<'USAGE'
Usage: orchestrate-batch-gate.sh --session SID --state-file PATH [--dry-run]
USAGE
}

session_id=""
state_file=""
dry_run="false"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --state-file) state_file="${2:-}"; shift 2 ;;
    --dry-run) dry_run="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *)
      echo "ERROR: orchestrate-batch-gate.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ -z "$session_id" ] || [ -z "$state_file" ]; then
  echo "ERROR: orchestrate-batch-gate.sh: --session and --state-file are required" >&2
  usage >&2
  exit 2
fi

if [ ! -f "$state_file" ]; then
  echo "ERROR: orchestrate-batch-gate.sh: --state-file not found: $state_file" >&2
  exit 2
fi

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
VERIFY_DEPLOY_PATH="${SCRIPT_DIR}/verify-deploy.sh"

mt_json="$(jq -c '.' "$state_file" 2>/dev/null)" || {
  echo "ERROR: orchestrate-batch-gate.sh: --state-file is not valid JSON: $state_file" >&2
  exit 2
}

# ─── Trigger condition ──────────────────────────────────────────────────────────────────────────
implement_count="$(echo "$mt_json" | jq -r '(.implement_agents // {}) | length' 2>/dev/null)" || implement_count=0
case "$implement_count" in ''|*[!0-9]*) implement_count=0 ;; esac
if [ "$implement_count" -eq 0 ]; then
  echo "[orchestrate-batch-gate] no-op: no implement-phase dispatch occurred this invocation (.implement_agents is empty) -- nothing for the shared gate stage to cover." >&2
  exit 0
fi

# ─── Deploy-tree scope predicate: decide whether this invocation's shared battery runs the
# complete gate set (scope=full) or substitutes a corpus-matched narrowed gate selection
# (scope=narrowed) for the verify-deploy.sh default path. Reuses the existing scopes_overlap()
# predicate (scripts/lib/file-scope-overlap.sh) against the batch's own union of
# invocation_modified_files, mirroring update-task-status.sh's deploy-check block's own
# deploy-tree-first / source-store-fallback resolution and inconclusive-passes-through posture:
# an absent, empty, or unresolvable union never buys a narrowed run -- it stays full.
bg_scope="full"
bg_narrowed_reason=""
# BATCH_GATE_NARROWED_ONLY_GATES default derivation: gate-registry.data's gate 10 declares
# input_corpus "specs/state.json,specs/TODO.md" -- the only lifecycle-reachable deep state
# validation (validate-state.sh --deep; no per-task postflight runs it) and the one gate whose
# declared corpus actually matches a specs-only batch's own edits. Re-verification trigger: a
# new or changed input_corpus row in gate-registry.data that matches a non-deploy-tree path.
BATCH_GATE_NARROWED_ONLY_GATES="${BATCH_GATE_NARROWED_ONLY_GATES:-10}"

bg_modified_union="$(echo "$mt_json" | jq -c '[(.invocation_modified_files // {}) | to_entries[] | .value[]?] | unique' 2>/dev/null)"
case "$bg_modified_union" in ''|null) bg_modified_union="[]" ;; esac
bg_modified_count="$(echo "$bg_modified_union" | jq 'length' 2>/dev/null)"
case "$bg_modified_count" in ''|*[!0-9]*) bg_modified_count=0 ;; esac

BG_OVERLAP_LIB_CANDIDATES=(
  "${PROJECT_ROOT}/.claude/scripts/lib/file-scope-overlap.sh"
  "${PROJECT_ROOT}/agent-system/extensions/core/scripts/lib/file-scope-overlap.sh"
)
BG_OVERLAP_LIB=""
for _bg_ov_candidate in "${BG_OVERLAP_LIB_CANDIDATES[@]}"; do
  if [ -f "$_bg_ov_candidate" ]; then
    BG_OVERLAP_LIB="$_bg_ov_candidate"
    break
  fi
done

# shellcheck disable=SC1090  # BG_OVERLAP_LIB is resolved at runtime from the candidate list
# above (source-store vs deployed path); not a constant shellcheck can follow.
if [ -z "$BG_OVERLAP_LIB" ]; then
  echo "[orchestrate-batch-gate] Note: shared library file-scope-overlap.sh not found -- inconclusive, scope stays full." >&2
elif [ "$bg_modified_count" -eq 0 ]; then
  : # absent/empty invocation_modified_files union -- inconclusive input never buys a narrowed
    # run; scope stays full (the safe default already initialized above).
# `if ! . "$BG_OVERLAP_LIB" ...; then` (not a bare source) is required: file-scope-overlap.sh's
# own FILE_SCOPE_OVERLAP_JQ_DEFS assignment uses `read -r -d '' ... <<'JQDEFS'`, which returns
# exit 1 at heredoc EOF even on a fully successful read -- under this script's own `set -euo
# pipefail`, a bare source would abort the whole script right here. Mirrors task-lock.sh's own
# ensure_file_scope_overlap_lib and update-task-status.sh's deploy-check block, same reason.
elif ! . "$BG_OVERLAP_LIB" 2>/dev/null; then
  echo "[orchestrate-batch-gate] Note: shared library file-scope-overlap.sh failed to source -- inconclusive, scope stays full." >&2
else
  bg_overlap_hit="$(scopes_overlap "$bg_modified_union" '["agent-system", ".claude"]')"
  if [ -z "$bg_overlap_hit" ]; then
    bg_scope="narrowed"
    bg_narrowed_reason="no task's own invocation_modified_files this invocation intersects the deploy tree (agent-system/** or .claude/**)"
  fi
fi

# ─── Resolve the closing gate: a repository-declared `closing_gate` command if one exists for
# the resolved project root, else verify-deploy.sh (today's behavior, byte-for-byte, when
# nothing is declared). See context/standards/repo-level-declarations.md's "Decisions Settled"
# section and scripts/lib/verification-scope-lib.sh's verification_scope_closing_gate header.
closing_gate_cmd="$(verification_scope_closing_gate "$PROJECT_ROOT" 2>/dev/null)"

# A declared closing_gate command has its own CLI, unrelated to verify-deploy.sh's --only-gate --
# the narrowed tier substitutes a verify-deploy.sh gate selection and has no meaning against an
# arbitrary repository-declared command, so it never applies here: force scope=full whenever a
# closing_gate command is declared, regardless of what the deploy-tree predicate above decided.
if [ -n "$closing_gate_cmd" ] && [ "$bg_scope" = "narrowed" ]; then
  bg_scope="full"
  bg_narrowed_reason=""
fi

bg_only_gate_args=()
if [ "$bg_scope" = "narrowed" ]; then
  bg_only_gate_args=(--only-gate "$BATCH_GATE_NARROWED_ONLY_GATES")
  echo "[orchestrate-batch-gate] NARROWED: scope=narrowed, gate selection=--only-gate ${BATCH_GATE_NARROWED_ONLY_GATES}, reason: ${bg_narrowed_reason}" >&2
fi

# ─── Cache-eligibility opt-in (battery-invocation-cost-fix work): --allow-skip-unchanged
# --skip-unchanged, UNCONDITIONALLY on both Capture and Confirm, regardless of bg_scope -- see
# scripts/lib/deploy-baseline-lib.sh's deploy_findings_snapshot header for the full per-call-site
# adjudication (D1/D2 in the plan this lands). Capture and Confirm are two absolute snapshots of
# one static, already-deployed tree combined by comm -12 intersection, never a before/after
# redeploy comparison, so the asymmetric-cache-skip hazard the unconditional filter exists to
# prevent cannot arise here. Never applied to the declared-closing_gate branch below (which calls
# _bg_closing_gate_snapshot, an entirely separate function with its own CLI, not
# deploy_findings_snapshot) -- that branch is structurally untouched by this opt-in.
bg_cache_args=(--allow-skip-unchanged --skip-unchanged)

# ─── Gate 8 touched-paths narrowing (--gate8-touched), gated on the full-sweep cadence
# (battery-invocation-cost-fix D3/(C)): a SEPARATE axis from bg_scope/bg_only_gate_args above --
# this narrows Gate 8's OWN internal suite sweep (via verify-deploy.sh's existing
# --gate8-touched PATH[,PATH...] input), never which gates run. Only reachable when bg_scope is
# "full" (a "narrowed" --only-gate 10 run skips Gate 8 entirely, so this axis never applies
# there) and no closing_gate_cmd is declared (an arbitrary repository command has no
# --gate8-touched CLI). Gated on the cadence: narrow only while no full sweep is owed/overdue;
# fail-safe toward the full (unnarrowed) sweep on any inconclusive input (bg_modified_count -eq 0
# mirrors the existing deploy-tree predicate's own inconclusive-passes-through posture above).
bg_cadence_owed_at_start="$(full_sweep_cadence_is_owed "$PROJECT_ROOT" 2>/dev/null)"
[ "$bg_cadence_owed_at_start" = "true" ] || bg_cadence_owed_at_start="false"
bg_gate8_narrowed="false"
bg_gate8_touched_args=()
if [ -z "$closing_gate_cmd" ] && [ "$bg_scope" = "full" ] && [ "$bg_modified_count" -gt 0 ] && [ "$bg_cadence_owed_at_start" = "false" ]; then
  bg_gate8_touched_csv="$(echo "$bg_modified_union" | jq -r 'join(",")' 2>/dev/null)"
  if [ -n "$bg_gate8_touched_csv" ]; then
    bg_gate8_touched_args=(--gate8-touched "$bg_gate8_touched_csv")
    bg_gate8_narrowed="true"
    echo "[orchestrate-batch-gate] GATE8-TOUCHED: narrowing Gate 8's own suite sweep to this invocation's touched-paths union (full-sweep cadence not owed)" >&2
  fi
elif [ "$bg_cadence_owed_at_start" = "true" ] && [ "$bg_scope" = "full" ] && [ -z "$closing_gate_cmd" ]; then
  echo "[orchestrate-batch-gate] full-sweep cadence is OWED/OVERDUE -- forcing the unnarrowed Gate 8 suite sweep this close" >&2
fi

if [ -n "$closing_gate_cmd" ]; then
  echo "[orchestrate-batch-gate] running this repository's own declared closing gate once for this invocation's batch: ${closing_gate_cmd}" >&2
elif [ "$bg_scope" = "full" ]; then
  echo "[orchestrate-batch-gate] running the complete verify-deploy.sh gate set once for this invocation's batch..." >&2
fi

# ─── specs/.gate-lock serialization ────────────────────────────────────────────────────────────
# Two detached, unnarrowed batteries must never run concurrently over one tree, and nothing in
# Move 4's own fire-and-forget launch provides that throttle -- this script must provide it
# itself. Brackets ONLY the Capture/Confirm
# battery immediately below -- never the Attribute, Red-Close, Owed-Sweep, or Open-Close-
# Obligations steps that follow, none of which touch the shared, unnarrowed gate set this mutex
# exists to serialize. stale_sec (3600s) is sized well above task-lock.sh's own
# GATE_MUTEX_STALE_SEC default (1800s) for a complete two-pass (Capture+Confirm) battery against
# roughly 210 suite files, one historical run of which ran past 28 minutes. Fails OPEN on budget
# exhaustion (inherited posture, unchanged): never refuses the battery, only warns loudly naming
# the holder. GATE_MUTEX_HELD=1 is exported while held so verify-deploy.sh's and run-all.sh's own
# brackets run as guests with no nested acquire (both already check this flag).
BG_GATE_LOCK_TOKEN=""
BG_GATE_LOCK_OWNED_HERE="false"
BG_TASK_LOCK_SH="${SCRIPT_DIR}/task-lock.sh"
if [ -n "${GATE_MUTEX_HELD:-}" ]; then
  echo "[orchestrate-batch-gate] Note: an outer holder already owns the specs/.gate-lock mutex (GATE_MUTEX_HELD=1 inherited); running as guest, no nested acquire." >&2
elif [ ! -f "$BG_TASK_LOCK_SH" ]; then
  echo "[orchestrate-batch-gate] Note: task-lock.sh not found at '$BG_TASK_LOCK_SH'; specs/.gate-lock coordination is skipped for this battery (fail-open: coordination is optional, verification is not)." >&2
else
  bg_gate_token=""
  if bg_gate_token="$(bash "$BG_TASK_LOCK_SH" gate-acquire "$session_id" 3600)"; then
    BG_GATE_LOCK_TOKEN="$bg_gate_token"
    BG_GATE_LOCK_OWNED_HERE="true"
    export GATE_MUTEX_HELD=1
  else
    echo "WARNING: orchestrate-batch-gate.sh: failed to acquire the specs/.gate-lock mutex (session=${session_id}); proceeding unserialized (non-blocking, fail-open) -- a sibling session's own battery may now overlap with this one." >&2
  fi
fi

# ─── Capture: full depth (no --skip-slow), explicit TARGET, exactly once ──────────────────────
# NOTE (gate-ceiling-fit Phase 5/8): deploy_findings_snapshot itself now unconditionally passes
# --override-batch-gate-deferral to every verify-deploy.sh call it makes (see that function's
# own header comment in lib/deploy-baseline-lib.sh for the full rationale) -- this script's own
# two calls below need no explicit flag of their own any more, though passing it here too would
# have been harmless (a boolean, idempotent either way). This NOTE applies only to the
# verify-deploy.sh branch; a declared closing_gate command has its own CLI and is invoked
# through _bg_closing_gate_snapshot instead (see that function's own header above).
#
# DEPTH stays unchanged (full, no --skip-slow) -- CACHE ELIGIBILITY now differs
# (battery-invocation-cost-fix work): bg_cache_args (--allow-skip-unchanged --skip-unchanged) is
# passed on both Capture and Confirm, regardless of bg_scope, per the per-call-site adjudication
# in deploy-baseline-lib.sh's own header. The declared-closing_gate branch below never receives
# it (a different function, its own CLI).
if [ -n "$closing_gate_cmd" ]; then
  first_findings="$(_bg_bounded_snapshot "Capture" _bg_closing_gate_snapshot "$closing_gate_cmd" "$PROJECT_ROOT")"
else
  first_findings="$(_bg_bounded_snapshot "Capture" deploy_findings_snapshot "$VERIFY_DEPLOY_PATH" "$PROJECT_ROOT" "${bg_only_gate_args[@]}" "${bg_cache_args[@]}" "${bg_gate8_touched_args[@]}")"
fi
first_exit=0
printf '%s\n' "$first_findings" | grep -q '\[SENTINEL\]' && first_exit=2
[ -n "$first_findings" ] && [ "$first_exit" -ne 2 ] && first_exit=1

# ─── Force the unnarrowed Gate 8 sweep for Confirm whenever Capture's own gate8-touched-narrowed
# run turned up a candidate finding (battery-invocation-cost-fix (C), "force the unnarrowed sweep
# after a red close"): a dirty Capture result is never followed by a narrowed Confirm re-check
# that could cache or select its way past the finding -- Confirm broadens to the full Gate 8
# suite set so its confirm/drop verdict is never itself a product of the same narrowing that
# might be hiding a real break. Harmless no-op when bg_gate8_touched_args was already empty.
if [ "$bg_gate8_narrowed" = "true" ] && [ -n "$first_findings" ]; then
  echo "[orchestrate-batch-gate] Capture's gate8-touched-narrowed run found candidate finding(s) -- Confirm runs the unnarrowed Gate 8 suite sweep rather than repeating the same narrowing." >&2
  bg_gate8_touched_args=()
fi

if [ -z "$first_findings" ]; then
  echo "[orchestrate-batch-gate] shared gate run: clean (0 findings)." >&2
  gate_exit_code=0
  confirmed_findings=""
else
  # ─── Confirm: a second fresh snapshot; drop candidates that did not reproduce (flaky under
  # the ambient load this very capture just added). ────────────────────────────────────────────
  if [ -n "$closing_gate_cmd" ]; then
    confirm_snapshot="$(_bg_bounded_snapshot "Confirm" _bg_closing_gate_snapshot "$closing_gate_cmd" "$PROJECT_ROOT")"
  else
    confirm_snapshot="$(_bg_bounded_snapshot "Confirm" deploy_findings_snapshot "$VERIFY_DEPLOY_PATH" "$PROJECT_ROOT" "${bg_only_gate_args[@]}" "${bg_cache_args[@]}" "${bg_gate8_touched_args[@]}")"
  fi
  confirmed_findings="$(deploy_baseline_confirm_new_findings "$first_findings" "$confirm_snapshot")"
  flaky_findings="$(comm -23 <(printf '%s\n' "$first_findings" | sort -u) <(printf '%s\n' "$confirmed_findings" | sort -u) 2>/dev/null || true)"
  if [ -n "$flaky_findings" ]; then
    echo "[orchestrate-batch-gate] dropped as flaky (did not reproduce on the confirmation re-run):" >&2
    printf '%s\n' "$flaky_findings" | sed 's/^/    /' >&2
  fi
  if [ -z "$confirmed_findings" ]; then
    echo "[orchestrate-batch-gate] shared gate run: every candidate finding was flaky; confirmed set is empty." >&2
    gate_exit_code=0
  else
    gate_exit_code=1
    printf '%s\n' "$confirmed_findings" | grep -q '\[SENTINEL\]' && gate_exit_code=2
  fi
fi

# ─── specs/.gate-lock release ───────────────────────────────────────────────────────────────────
# Unconditional on every path out of the Capture/Confirm block above (clean, red, and
# flaky-dropped alike -- none of those paths exits early), so the mutex is never left held into
# the Attribute/Red-Close/Owed-Sweep/Open-Close-Obligations steps below, nor into the later
# --dry-run early exit, which sits well after this point and can therefore never find the mutex
# still held.
if [ "$BG_GATE_LOCK_OWNED_HERE" = "true" ]; then
  bash "$BG_TASK_LOCK_SH" gate-release "$BG_GATE_LOCK_TOKEN" >&2 || true
  unset GATE_MUTEX_HELD
fi

# ─── Attribute: for each task in .task_numbers, the subset of confirmed_findings attributable to
# that task's own invocation-scoped modified_files. A finding matching no task's files is
# recorded as a batch-level unattributed finding and stays blocking -- never dropped. ───────────
attributed_json="{}"
unattributed_findings="$confirmed_findings"
if [ -n "$confirmed_findings" ]; then
  while IFS= read -r _bg_t; do
    [ -z "$_bg_t" ] && continue
    _bg_mf="$(echo "$mt_json" | jq -c --arg t "$_bg_t" '(.invocation_modified_files // {})[$t] // []' 2>/dev/null)" || _bg_mf='[]'
    _bg_attr="$(deploy_baseline_self_attributable_findings "$confirmed_findings" "$_bg_mf")"
    if [ -n "$_bg_attr" ]; then
      attributed_json="$(jq -c --arg t "$_bg_t" --arg f "$_bg_attr" \
        '.[$t] = ($f | split("\n") | map(select(length > 0)))' <<<"$attributed_json")"
    fi
  done < <(echo "$mt_json" | jq -r '(.task_numbers // [])[]' 2>/dev/null)

  # unattributed = confirmed_findings minus every line that WAS claimed by some task's own
  # attribution above. Deliberately NOT deploy_baseline_unattributable_findings: that function's
  # own documented fail-safe NEVER prints an identifier-free line (it fail-safes toward staying
  # blocking by omission, under the assumption its caller treats "not in the unattributable set"
  # as "still blocking"). This script's own unattributed set must instead POSITIVELY CONTAIN an
  # identifier-free finding -- it is exactly as unattributed as any other finding no task claimed
  # -- so it is computed directly as the plain set complement against the union of every task's
  # own attributed lines, never via that narrowing filter.
  _bg_attributed_union="$(echo "$attributed_json" | jq -r '[.[] | .[]] | unique | .[]' 2>/dev/null)"
  unattributed_findings="$(comm -23 \
    <(printf '%s\n' "$confirmed_findings" | sort -u) \
    <(printf '%s\n' "$_bg_attributed_union" | sort -u) 2>/dev/null || true)"
fi

if [ -n "$unattributed_findings" ]; then
  echo "[orchestrate-batch-gate] UNATTRIBUTED (names no identifier matching any task's own modified_files this invocation -- stays blocking at batch level):" >&2
  printf '%s\n' "$unattributed_findings" | sed 's/^/    /' >&2
fi

# ─── Red-Close Per-Task Record: a nonzero gate_exit_code with at least one task carrying a
# non-empty attributed finding set (from the Attribute step just above) writes a durable,
# append-only, attributed row to that task's own records/close-battery-red.jsonl -- a deliberate
# sibling of full-sweep-owed.jsonl's own shape (recorded_ts / discharged_ts-null-until-paid
# convention), never a divergent copy. Idempotent PER SESSION: a re-run of the same session's
# close does not duplicate an open row for the same task, mirroring unmapped-fallback-lib.sh's
# own open-row-exists no-op (keyed there on path; keyed here on session_id, since this row's
# identity is "this session's close against this task", not a path). Gated on gate_exit_code -ne
# 0 AND not --dry-run; a clean close or a dry-run writes nothing here, leaving every open row
# exactly as it was. Append-only: never deleted; the only mutation ever applied is a later clean
# close's discharge stamp (see "Owed-Sweep Discharge" below for the sibling mechanism this
# mirrors, and the open-obligation discharge this stage grows elsewhere). ─────────────────────────
close_red_recorded_total=0
close_red_roster_json="[]"
if [ "$gate_exit_code" -ne 0 ] && [ "$dry_run" != "true" ]; then
  while IFS= read -r _bg_rt; do
    [ -z "$_bg_rt" ] && continue
    _bg_rt_findings="$(echo "$attributed_json" | jq -c --arg t "$_bg_rt" '.[$t] // []' 2>/dev/null)"
    _bg_rt_count="$(echo "$_bg_rt_findings" | jq 'length' 2>/dev/null)"
    case "$_bg_rt_count" in ''|*[!0-9]*) _bg_rt_count=0 ;; esac
    [ "$_bg_rt_count" -eq 0 ] && continue

    _bg_rt_padded="$(printf '%03d' "$_bg_rt" 2>/dev/null)" || continue
    _bg_rt_task_dir="$(find "${PROJECT_ROOT}/specs" -maxdepth 1 -type d -name "${_bg_rt_padded}_*" 2>/dev/null | head -1)"
    [ -z "$_bg_rt_task_dir" ] && continue
    _bg_rt_records_dir="${_bg_rt_task_dir}/records"
    _bg_rt_records_file="${_bg_rt_records_dir}/close-battery-red.jsonl"
    mkdir -p "$_bg_rt_records_dir" 2>/dev/null

    _bg_rt_open_count=0
    if [ -f "$_bg_rt_records_file" ]; then
      _bg_rt_open_count="$(jq -s --arg sid "$session_id" \
        '[.[] | select(.discharged_ts == null and .session_id == $sid)] | length' \
        "$_bg_rt_records_file" 2>/dev/null)"
      case "$_bg_rt_open_count" in ''|*[!0-9]*) _bg_rt_open_count=0 ;; esac
    fi
    if [ "$_bg_rt_open_count" -gt 0 ]; then
      # An OPEN row for this session already exists for this task -- never duplicate, never delete.
      continue
    fi

    _bg_rt_ts="$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
    _bg_rt_row="$(jq -n -c \
      --arg ts "$_bg_rt_ts" \
      --arg session_id "$session_id" \
      --argjson gate_exit_code "$gate_exit_code" \
      --argjson findings "$_bg_rt_findings" \
      '{recorded_ts: $ts, discharged_ts: null, session_id: $session_id,
        gate_exit_code: $gate_exit_code, findings: $findings}')"
    printf '%s\n' "$_bg_rt_row" >> "$_bg_rt_records_file"
    close_red_recorded_total=$((close_red_recorded_total + 1))
    close_red_roster_json="$(jq -c -n --argjson a "$close_red_roster_json" \
      --arg task "$_bg_rt" --arg path "$_bg_rt_records_file" --argjson fc "$_bg_rt_count" \
      '$a + [{task: $task, path: $path, finding_count: $fc}]')"
  done < <(echo "$mt_json" | jq -r '(.task_numbers // [])[]' 2>/dev/null)
fi
echo "[orchestrate-batch-gate] red-close: recorded=${close_red_recorded_total}" >&2

confirmed_count="$(printf '%s\n' "$confirmed_findings" | grep -c . || true)"
[ -z "$confirmed_findings" ] && confirmed_count=0
unattributed_count="$(printf '%s\n' "$unattributed_findings" | grep -c . || true)"
[ -z "$unattributed_findings" ] && unattributed_count=0
echo "[orchestrate-batch-gate] summary: gate_exit_code=${gate_exit_code} confirmed=${confirmed_count} unattributed=${unattributed_count}" >&2

# ─── Owed-sweep discharge: this invocation's complete, unnarrowed run above is the ONLY event
# that discharges a task's own `records/full-sweep-owed.jsonl` open rows (scripts/verify-touched.sh
# / scripts/lib/unmapped-fallback-lib.sh's OWED-NOT-PAID fallback). Discharge fires ONLY when
# gate_exit_code -eq 0 (this run was clean, including the all-flaky-dropped case above) AND this
# is not a --dry-run -- a failing or skipped run discharges nothing, and a dry-run mutates
# nothing, in both cases leaving every open row exactly as it was and reported as still open.
#
# WHY THE SWEEP IS TREE-WIDE, NOT SCOPED TO THIS INVOCATION'S OWN BATCH: the obligation an owed
# row carries, stated verbatim by unmapped-fallback-lib.sh's disposition (c), is "a later
# complete, unnarrowed batch-gate run" -- exactly the event the three gating conditions below
# test for. The row's ORIGINATING TASK NUMBER is no part of that obligation. Scoping the loop to
# `mt_json.task_numbers` (this invocation's own batch) therefore made the obligation
# undischargeable in practice: a row written in one cycle is never revisited by any later clean
# run, because a later cycle's batch almost never contains the earlier cycle's task. The run that
# pays the debt is a property of the RUN, not of who incurred it -- so the loop enumerates every
# owed ledger under PROJECT_ROOT/specs/ instead.
#
# `specs/*/records/` deliberately does NOT reach `specs/archive/<task>/records/`: an archived task
# is closed, and its ledger is history rather than a live obligation. Stamping an archived row
# would rewrite a settled record to no one's benefit.
#
# Every gating condition below is byte-identical to the batch-scoped version this replaced. Only
# WHICH DIRECTORIES the loop visits changed -- never when it is allowed to write. ────────────────
owed_discharge_ts="$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
owed_discharged_total=0
owed_open_roster_json="[]"

while IFS= read -r _bg_owed_file; do
  [ -z "$_bg_owed_file" ] && continue
  [ -f "$_bg_owed_file" ] || continue
  # Derive the owning task number from the ledger's own directory name for the still-open roster's
  # `task` field, so that field keeps its existing unpadded shape. A directory whose name carries
  # no leading numeric segment yields an empty tag rather than being skipped -- the row's debt is
  # real whatever its directory is called, and dropping it would silently un-report an obligation.
  _bg_task_dir="$(dirname "$(dirname "$_bg_owed_file")")"
  _bg_t="$(basename "$_bg_task_dir" | sed -n 's/^0*\([0-9][0-9]*\)_.*/\1/p')"

  _bg_open_before="$(jq -s '[.[] | select(.discharged_ts == null)] | length' "$_bg_owed_file" 2>/dev/null)"
  case "$_bg_open_before" in ''|*[!0-9]*) _bg_open_before=0 ;; esac
  [ "$_bg_open_before" -eq 0 ] && continue

  if [ "$gate_exit_code" -eq 0 ] && [ "$dry_run" != "true" ] && [ "$bg_scope" = "full" ]; then
    jq -c --arg ts "$owed_discharge_ts" \
      'if .discharged_ts == null then .discharged_ts = $ts else . end' \
      "$_bg_owed_file" > "${_bg_owed_file}.tmp" && mv "${_bg_owed_file}.tmp" "$_bg_owed_file"
    owed_discharged_total=$((owed_discharged_total + _bg_open_before))
  else
    _bg_still_open_json="$(jq -s --arg t "$_bg_t" \
      '[.[] | select(.discharged_ts == null) | {task: $t, path: .path}]' \
      "$_bg_owed_file" 2>/dev/null)"
    [ -z "$_bg_still_open_json" ] && _bg_still_open_json="[]"
    owed_open_roster_json="$(jq -c -n --argjson a "$owed_open_roster_json" --argjson b "$_bg_still_open_json" '$a + $b')"
  fi
done < <(
  # Tree-wide enumeration (see the block comment above for why this is not batch-scoped).
  # `-mindepth 3 -maxdepth 3` from PROJECT_ROOT/specs reaches exactly
  # specs/<task_dir>/records/full-sweep-owed.jsonl and stops short of
  # specs/archive/<task>/records/full-sweep-owed.jsonl, which sits one level deeper -- the
  # archive exclusion is therefore STRUCTURAL, not a name filter a future directory could slip
  # past. Sorted so the discharge order, and so the still-open roster, is deterministic.
  find "${PROJECT_ROOT}/specs" -mindepth 3 -maxdepth 3 -type f \
    -path '*/records/full-sweep-owed.jsonl' 2>/dev/null | sort
)

owed_open_total="$(echo "$owed_open_roster_json" | jq 'length' 2>/dev/null)"
case "$owed_open_total" in ''|*[!0-9]*) owed_open_total=0 ;; esac
echo "[orchestrate-batch-gate] owed sweep: discharged=${owed_discharged_total} still_open=${owed_open_total}" >&2

# ─── Full-sweep cadence (battery-invocation-cost-fix D3/D4, extended by (C)'s Gate 8
# touched-paths narrowing): the compensating mechanism batch-gate-stage.md named as not yet
# built when it rejected --gate8-touched. The suite-level signal is narrowed in either of TWO
# ways -- bg_scope == "narrowed" (skips Gate 8 entirely) or bg_gate8_narrowed == "true" (Gate 8
# ran, but its own internal suite sweep was narrowed to the touched-paths cover) -- and recording
# an obligation covers BOTH, independent of gate_exit_code: even a RED gate8-touched-narrowed
# close did not establish the full suite signal, so "force the unnarrowed sweep after a red
# close as well" means the obligation must be recorded then too, not only on a clean narrowed
# close. Discharge is the mirror-opposite and stricter: it fires ONLY on a clean (gate_exit_code
# -eq 0) close that was BOTH bg_scope == "full" AND NOT bg_gate8_narrowed -- the one case that
# actually ran the complete, unnarrowed Gate 8 suite sweep. Never records or discharges on
# --dry-run -- it mutates nothing by contract (same posture as the owed-sweep/close-obligations
# blocks above).
cadence_recorded="false"
cadence_discharged_count=0
if [ "$dry_run" != "true" ]; then
  if [ "$bg_scope" = "narrowed" ] || [ "$bg_gate8_narrowed" = "true" ]; then
    full_sweep_cadence_record_narrowed "$PROJECT_ROOT" "$session_id"
    cadence_recorded="true"
  elif [ "$gate_exit_code" -eq 0 ] && [ "$bg_scope" = "full" ]; then
    cadence_discharge_ts="$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
    cadence_discharged_count="$(full_sweep_cadence_discharge "$PROJECT_ROOT" "$cadence_discharge_ts")"
    case "$cadence_discharged_count" in ''|*[!0-9]*) cadence_discharged_count=0 ;; esac
  fi
fi
cadence_is_owed="$(full_sweep_cadence_is_owed "$PROJECT_ROOT" 2>/dev/null)"
[ "$cadence_is_owed" = "true" ] || cadence_is_owed="false"
echo "[orchestrate-batch-gate] full-sweep cadence: recorded=${cadence_recorded} discharged=${cadence_discharged_count} owed=${cadence_is_owed}" >&2

# ─── Open Close Obligations: discharge, on a clean close only ──────────────────────────────────
# This invocation's just-completed run above is a COMPLETE, unnarrowed battery against the whole
# tree -- when it is clean (gate_exit_code -eq 0) and not --dry-run, that run itself covers
# whatever ANY stale foreign batch-gate-pending marker was still owed, and whatever open
# close-battery-red.jsonl row any implicated task (this invocation's own, or one named by a
# stale marker from a crashed prior session) still carries. Never discharges on a red or dry-run
# close: a failing or skipped run proves nothing about the obligation, and --dry-run mutates
# nothing by contract. Never removes a NON-stale marker: a live sibling session still owns it
# (batch_gate_marker_roster's own `stale` field is the single source of truth for this, computed
# identically to batch_gate_marker_is_pending's own comparison).
close_obl_discharge_ts="$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)"
close_obl_markers_removed=0
close_obl_red_discharged=0
close_obl_roster_json="$(batch_gate_marker_roster "$PROJECT_ROOT" 2>/dev/null | jq -s -c '.' 2>/dev/null)"
[ -z "$close_obl_roster_json" ] && close_obl_roster_json='[]'
close_obl_stale_json="$(echo "$close_obl_roster_json" | jq -c '[.[] | select(.stale == true)]' 2>/dev/null)"
[ -z "$close_obl_stale_json" ] && close_obl_stale_json='[]'
close_obl_stale_count="$(echo "$close_obl_stale_json" | jq 'length' 2>/dev/null)"
case "$close_obl_stale_count" in ''|*[!0-9]*) close_obl_stale_count=0 ;; esac

if [ "$gate_exit_code" -eq 0 ] && [ "$dry_run" != "true" ] && [ "$bg_scope" = "full" ]; then
  # Union of task numbers to discharge close-battery-red.jsonl rows for: this invocation's own
  # .task_numbers, plus every stale marker's own declared task_numbers (a crashed session's
  # implicated tasks, now covered by this invocation's clean, unnarrowed run).
  _bg_obl_task_union_json="$(jq -n -c --argjson a "$(echo "$mt_json" | jq -c '.task_numbers // []')" \
    --argjson b "$(echo "$close_obl_stale_json" | jq -c '[.[].task_numbers[]?] // []')" \
    '($a + $b) | unique')"

  while IFS= read -r _bg_obl_t; do
    [ -z "$_bg_obl_t" ] && continue
    _bg_obl_padded="$(printf '%03d' "$_bg_obl_t" 2>/dev/null)" || continue
    _bg_obl_task_dir="$(find "${PROJECT_ROOT}/specs" -maxdepth 1 -type d -name "${_bg_obl_padded}_*" 2>/dev/null | head -1)"
    [ -z "$_bg_obl_task_dir" ] && continue
    _bg_obl_red_file="${_bg_obl_task_dir}/records/close-battery-red.jsonl"
    [ -f "$_bg_obl_red_file" ] || continue
    _bg_obl_red_open_before="$(jq -s '[.[] | select(.discharged_ts == null)] | length' "$_bg_obl_red_file" 2>/dev/null)"
    case "$_bg_obl_red_open_before" in ''|*[!0-9]*) _bg_obl_red_open_before=0 ;; esac
    [ "$_bg_obl_red_open_before" -eq 0 ] && continue
    jq -c --arg ts "$close_obl_discharge_ts" \
      'if .discharged_ts == null then .discharged_ts = $ts else . end' \
      "$_bg_obl_red_file" > "${_bg_obl_red_file}.tmp" && mv "${_bg_obl_red_file}.tmp" "$_bg_obl_red_file"
    close_obl_red_discharged=$((close_obl_red_discharged + _bg_obl_red_open_before))
  done < <(echo "$_bg_obl_task_union_json" | jq -r '.[]' 2>/dev/null)

  # Remove every STALE marker found (any session) -- this clean, unnarrowed run just paid
  # whatever that marker still owed.
  while IFS= read -r _bg_obl_marker_path; do
    [ -z "$_bg_obl_marker_path" ] && continue
    rm -f "$_bg_obl_marker_path" 2>/dev/null && close_obl_markers_removed=$((close_obl_markers_removed + 1))
  done < <(echo "$close_obl_stale_json" | jq -r '.[].path' 2>/dev/null)
fi

echo "[orchestrate-batch-gate] open close obligations: stale_markers_found=${close_obl_stale_count} markers_discharged=${close_obl_markers_removed} close_red_rows_discharged=${close_obl_red_discharged}" >&2

bg_narrowed_reason_arg="$bg_narrowed_reason"
batch_gate_record="$(jq -n -c \
  --argjson exit_code "$gate_exit_code" \
  --arg findings "$confirmed_findings" \
  --argjson attributed "$attributed_json" \
  --arg unattributed "$unattributed_findings" \
  --argjson owed_discharged "$owed_discharged_total" \
  --argjson owed_open "$owed_open_total" \
  --argjson owed_open_roster "$owed_open_roster_json" \
  --argjson close_red_recorded "$close_red_recorded_total" \
  --argjson close_red_roster "$close_red_roster_json" \
  --argjson close_obl_stale_count "$close_obl_stale_count" \
  --argjson close_obl_markers_discharged "$close_obl_markers_removed" \
  --argjson close_obl_red_discharged "$close_obl_red_discharged" \
  --arg scope "$bg_scope" \
  --arg narrowed_reason "$bg_narrowed_reason_arg" \
  --argjson cadence_recorded "$([ "$cadence_recorded" = "true" ] && echo true || echo false)" \
  --argjson cadence_discharged "$cadence_discharged_count" \
  --argjson cadence_owed "$([ "$cadence_is_owed" = "true" ] && echo true || echo false)" \
  --argjson gate8_touched_narrowed "$([ "$bg_gate8_narrowed" = "true" ] && echo true || echo false)" \
  --arg ts "$(common_timestamp_iso 2>/dev/null || date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{
    ran_at: $ts,
    gate_exit_code: $exit_code,
    confirmed_findings: ($findings | split("\n") | map(select(length > 0))),
    attributed: $attributed,
    unattributed: ($unattributed | split("\n") | map(select(length > 0))),
    owed_discharged_count: $owed_discharged,
    owed_open_count: $owed_open,
    owed_open_roster: $owed_open_roster,
    close_red_recorded_count: $close_red_recorded,
    close_red_roster: $close_red_roster,
    close_obligations_found_count: $close_obl_stale_count,
    close_obligations_markers_discharged_count: $close_obl_markers_discharged,
    close_obligations_red_rows_discharged_count: $close_obl_red_discharged,
    scope: $scope,
    narrowed_reason: (if $narrowed_reason == "" then null else $narrowed_reason end),
    full_sweep_cadence_recorded: $cadence_recorded,
    full_sweep_cadence_discharged_count: $cadence_discharged,
    full_sweep_cadence_owed: $cadence_owed,
    gate8_touched_narrowed: $gate8_touched_narrowed
  }')"

# dry-run early exit: returns before the state-file write below, so it deliberately never
# reaches either the write or the tail status-bind invocation that follows it. This is why
# orchestrate-close-status-bind.sh's own --dry-run flag is intentionally not threaded through
# here -- the call site below is simply never reached under --dry-run in the first place.
if [ "$dry_run" = "true" ]; then
  echo "[orchestrate-batch-gate] [dry-run] would write the following batch_gate record to ${state_file}:" >&2
  echo "$batch_gate_record"
  exit 0
fi

# ─── Final state-file write: batch_gate record, then the tail status-bind invocation ───────────
# Reap-window guard: a long-running detached battery can outlive reap-session-runtime-files.sh's
# ORCHESTRATOR_SESSION_REAP_MIN window, which removes this session's own mt_state_file out from
# under it. Check for that explicitly and warn loudly by name rather than letting a bare
# jq/mv failure on a missing input surface as an unexplained crash under set -euo pipefail.
# Marker removal below is unconditional and still runs even when this branch is skipped.
if [ ! -f "$state_file" ]; then
  echo "WARNING: orchestrate-batch-gate.sh: --state-file ${state_file} no longer exists at the final write point -- most likely reaped by reap-session-runtime-files.sh's ORCHESTRATOR_SESSION_REAP_MIN window while this detached battery ran. Skipping the batch_gate write and the tail status-bind call; the owed-sweep and open-close-obligations discharge above already ran against the state this process read at startup, and marker removal below still proceeds." >&2
else
  jq --argjson bg "$batch_gate_record" '.batch_gate = $bg' "$state_file" > "${state_file}.tmp" && mv "${state_file}.tmp" "$state_file"
  echo "[orchestrate-batch-gate] batch_gate record written to ${state_file}." >&2

  # ── Tail status-bind invocation (relocated from a separate Move 4 step) ───────────────────────
  # orchestrate-close-status-bind.sh reads this script's own close_red_roster from the state file
  # just written above and performs the completed-to-partial status demotion. Under detachment,
  # a separate post-gate Move 4 step would read an absent batch_gate key and never run again, so
  # this script's own tail -- the one place guaranteed to run after the write above, whatever the
  # orchestrating session is doing by then -- is now the sole call site. Guarded with `|| ...`
  # (never `set -e`-fatal): this sits strictly after the batch_gate write and strictly before
  # marker removal below, so a nonzero exit here can never strand the marker.
  bash "${SCRIPT_DIR}/orchestrate-close-status-bind.sh" --session "$session_id" --state-file "$state_file" \
    || echo "WARNING: orchestrate-batch-gate.sh: the tail orchestrate-close-status-bind.sh invocation exited nonzero -- a red-close status demotion may not have been applied; check the implicated task's records/close-battery-red.jsonl and specs/state.json by hand." >&2
fi

# ── Batch-gate-pending marker removal (the discharge point) ─────────────────────────────────
# This run just discharged the complete-gate-set obligation the marker represents -- remove it
# now, idempotently and failure-tolerantly. A missing marker here is NORMAL, not an error: this
# script's own trigger condition above already guarantees at least one implement dispatch
# occurred THIS session, but a crash between that dispatch and this discharge, an operator
# deleting the marker by hand (sanctioned per its own escape-hatch design), or a staleness-aware
# consumer already having ignored/removed it, are all unexceptional. Never fail this stage over
# a removal that doesn't happen.
_bg_marker_file="$(batch_gate_marker_path "$PROJECT_ROOT" "$session_id")"
rm -f "$_bg_marker_file" 2>/dev/null || true
exit 0
