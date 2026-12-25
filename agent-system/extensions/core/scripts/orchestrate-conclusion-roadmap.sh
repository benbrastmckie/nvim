#!/usr/bin/env bash
# orchestrate-conclusion-roadmap.sh - The single executable copy of /orchestrate's
# conclusion-stage roadmap-update step (context/contracts/conclusion-stage.md's "### Step 5 -
# Roadmap update"), invoked unconditionally from Move 4's finalize sequence so the regenerate
# cannot be skipped by a lead ending its turn early before Move 5 ever runs.
#
# SOLE CALL SITE: skills/skill-orchestrate/SKILL.md's Move 4, immediately after the Batch Gate
# Stage (orchestrate-batch-gate.sh) and before the consolidated output is rendered. Sibling of
# that script at the same call site, differing on exactly one axis: the batch gate is
# trigger-gated on `.implement_agents` being non-empty, this script is UNCONDITIONAL. A
# research-only or plan-only dispatch still moves a task's status, which changes what
# `--regenerate` would render from specs/state.json -- gating this step on an implement dispatch
# would reintroduce the lead-discretion-dependent skip this script exists to close. It fires on
# every exit status alike: `all_terminal`, `no_eligible_stuck`, `max_cycles`, and every `partial`.
#
# WHAT THIS SCRIPT DOES: transcribes Step 5's body verbatim -- no logic change, no new primitive
# beyond the five the contract already names (lib/roadmap-preflight-lib.sh classify,
# roadmap-integration.sh --regenerate, git-commit-scoped.sh, lint/lint-roadmap-batch-proposals.sh,
# events-append.sh/issue-record.sh for the degrade path). context/contracts/conclusion-stage.md
# keeps the authoritative prose description and points here as the sole executor; editing this
# script's sequence without also re-reading that contract (and vice versa) drifts the two apart.
#
# PREVIOUS-WORK RECORD: before the verdict case statement entirely (so it runs independently of
# verdict), this script composes and lands the single displaced `roadmap_previous_batch`
# state.json record -- the last DISPATCHING /orchestrate invocation's batch, each task's
# write-time title snapshot and per-invocation outcome -- via state-write.sh (never a hand-rolled
# jq-to-tmp-and-mv rewrite). Gated solely on a non-empty `.dispatch_start_ts` in THIS invocation's
# own `--state-file` (the ruled definition of "dispatching"); an invocation that dispatched
# nothing leaves any prior record untouched, and the write is skipped entirely under --dry-run.
# The write is a plain `=` assignment -- REPLACE, never append, so exactly one batch is kept at
# any time -- and lands via its OWN second, separate `git-commit-scoped.sh` call on
# specs/state.json alone, immediately after state-write.sh, never widening the roadmap-regenerate
# commit below. Both the write and its commit are non-fatal: a failure emits a named `WARNING:`
# to stderr and execution continues into the classify/regenerate this record precedes.
#
# Preflight classify, before --regenerate is ever called: this stage has no interactive surface
# (orchestrate runs autonomously, no confirmation gate between phases), so it cannot obtain the
# approval that creating the file, or migrating a hand-authored one, would need. The roadmap path
# is the store's own (roadmap_context.output_path, default specs/ROADMAP.md), resolved through
# lib/roadmap-entries-lib.sh.
#   - generated: --regenerate, then the scoped commit of that path.
#   - absent/classic/stage/unknown: --regenerate and the commit are skipped entirely; the file is
#     left untouched. This call site NEVER scaffolds, NEVER migrates and NEVER auto-writes. A
#     hand-authored file (classic, stage, unknown) needs migrate-roadmap-to-milestones.sh, and
#     the degrade summary says so. Degrades loudly at three surfaces: a named structured warning
#     in this step's own output; a durable `roadmap_regenerate_blocked` event plus its own scoped
#     commit of specs/events.jsonl; then a best-effort per-task-directory issue-record.sh loop
#     (additive, never a substitute for the events write).
#
# Usage:
#   orchestrate-conclusion-roadmap.sh --session SID --state-file PATH [--dry-run]
#
# --state-file PATH is the multi-task state file directly (the same file
# orchestrate-cycle-plan.sh/orchestrate-cycle-postflight.sh call mt_state_file, typically
# specs/.orchestration/.orchestrator-multi-state-<session_id>.json), never specs/state.json --
# modeled on orchestrate-batch-gate.sh's own contract. Task numbers for the degrade loop are read
# from that file's `.task_numbers`; task directories are resolved through the sanctioned
# task-lookup helper (scripts/lib/task-lookup-lib.sh), never an ad hoc glob.
#
# --dry-run: computes and prints the same outcome block, but performs no write and no commit --
# `--regenerate --dry-run` under generated, and no events-append.sh/issue-record.sh/
# git-commit-scoped.sh call at all under either branch. The pending marker (below) is not
# written under --dry-run either.
#
# PENDING MARKER: this script's last action (outside --dry-run) is writing
# <specs_dir>/.orchestration/.conclusion-pending-<session_id>.json (path resolved via
# scripts/lib/runtime-file-patterns.sh's runtime_conclusion_pending_marker_path, shared with
# hooks/orchestrate-conclusion-backstop.sh so the two never duplicate the path), carrying
# session_id, cc_session_id, continuation_count: 0, and created_ts. The backstop hook blocks a
# Claude Code session's Stop event while its own correlated marker is live, and
# context/contracts/conclusion-stage.md's Move 5 Step 6 deletes the marker as its own final
# action once the rest of the conclusion stage has run.
#
# OUTCOME BLOCK: emitted to STDOUT (everything else in this script is stderr diagnostics) as one
# named, parseable block so Move 4 can fold it into the report Move 5 Step 6 emits: the verdict,
# the roadmap-integration.sh `OUTCOME:` line verbatim (generated only -- the degrade branch
# never invokes --regenerate, so no `OUTCOME:` line is ever printed on that branch), the commit
# sha or "none", and the advisory lint's findings (every verdict -- the lint reads the authored
# roadmap entries in specs/state.json, never the rendered file, so the degrade branch runs it
# too; its exit code is never acted on).
#
# NOT RUNNABLE FROM THE SOURCE STORE: deploy-root-guard.sh (sourced below) fails loudly when
# invoked from agent-system/extensions/core/scripts/. Deploy first (bash
# .claude/scripts/deploy-headless.sh, or the picker's [Reload All]/[Regenerate]), then exercise
# the deployed .claude/scripts/orchestrate-conclusion-roadmap.sh copy.
#
# Invocation is foreground, not backgrounded: unlike the Batch Gate Stage (which wraps a full
# verify-deploy.sh run and needs the nohup/pid-capture/bounded-kill-0 idiom), a classify plus an
# idempotent regenerate is a sub-second operation.
#
# Exit codes:
#   0 - ran to completion (including the degrade branch)
#   2 - usage error (missing/invalid arguments, --state-file not found or not valid JSON)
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
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/roadmap-entries-lib.sh"
# task_is_ready()/task_readiness_reason() (the "next milestone:" line's classifier -- never a
# third readiness predicate) need is_terminal_status() from task-classification-lib.sh first,
# per task-readiness-lib.sh's own caller contract.
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-classification-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-readiness-lib.sh"
# milestone_maturity_candidate() -- the roadmap's own "first non-closed milestone in array
# order" predicate, sourced rather than re-derived.
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"

usage() {
  cat <<'USAGE'
Usage: orchestrate-conclusion-roadmap.sh --session SID --state-file PATH [--dry-run]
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
      echo "ERROR: orchestrate-conclusion-roadmap.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ -z "$session_id" ] || [ -z "$state_file" ]; then
  echo "ERROR: orchestrate-conclusion-roadmap.sh: --session and --state-file are required" >&2
  usage >&2
  exit 2
fi

if [ ! -f "$state_file" ]; then
  echo "ERROR: orchestrate-conclusion-roadmap.sh: --state-file not found: $state_file" >&2
  exit 2
fi

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
SPECS_DIR="${PROJECT_ROOT}/specs"
STATE_JSON_PATH="${SPECS_DIR}/state.json"
# The roadmap renders to the store's own output path; the same path is classified, regenerated
# and committed below.
ROADMAP_REL="$(roadmap_entries_output_path "$STATE_JSON_PATH")"
ROADMAP_PATH="${PROJECT_ROOT}/${ROADMAP_REL}"
ROADMAP_SCRIPT="${SCRIPT_DIR}/roadmap-integration.sh"
LINT_SCRIPT="${SCRIPT_DIR}/lint/lint-roadmap-batch-proposals.sh"
EVENTS_SCRIPT="${SCRIPT_DIR}/events-append.sh"
ISSUE_SCRIPT="${SCRIPT_DIR}/issue-record.sh"
COMMIT_SCRIPT="${SCRIPT_DIR}/git-commit-scoped.sh"
ROADMAP_PREFLIGHT_LIB="${SCRIPT_DIR}/lib/roadmap-preflight-lib.sh"

mt_json="$(jq -c '.' "$state_file" 2>/dev/null)" || {
  echo "ERROR: orchestrate-conclusion-roadmap.sh: --state-file is not valid JSON: $state_file" >&2
  exit 2
}

# ─── Task-to-milestone map: inverted over FULL authored membership (task_ids union done_ids),
# never task_ids alone -- state-write.sh's own locked transform can prune a task INTO
# done_ids in the SAME write that takes it terminal, which is exactly the write this attribution
# runs immediately after. Reading task_ids alone would silently drop the milestone attribution
# for the very task whose completion this "changes:" line is reporting. Used by both the
# "changes:" line's per-task attribution and (indirectly, via milestone_maturity_candidate())
# the "next milestone:" line below. Reads specs/state.json directly, on every verdict arm, since
# the authored entries are the source of truth regardless of whether the rendered roadmap file
# exists or regenerated this invocation.
TASK_TO_MILESTONE_JSON="$(jq -c '
  [ (.roadmap_milestones // [])[] | .id as $mid | (.batches // [])[]
    | ((.task_ids // []) + (.done_ids // []))[]
    | {key: (. | tostring), value: $mid} ] | from_entries
' "$STATE_JSON_PATH" 2>/dev/null)" || TASK_TO_MILESTONE_JSON='{}'
[ -z "$TASK_TO_MILESTONE_JSON" ] && TASK_TO_MILESTONE_JSON='{}'

# task_is_ready()/task_readiness_reason() (the "next milestone:" line's classifier) need
# STATE_FILE set and build_ready_set() called once before use, per task-readiness-lib.sh's own
# caller contract. One-time, independent of verdict.
# shellcheck disable=SC2034  # consumed by build_ready_set() in the sourced task-readiness-lib.sh, not referenced in this file
STATE_FILE="$STATE_JSON_PATH"
build_ready_set

# ─── Resolve this invocation's own task directories (degrade-loop use only) ────────────────────
# Never an ad hoc glob -- task-lookup-lib.sh's archive-aware helpers are the sanctioned resolver.
resolved_task_dirs=()
while IFS= read -r _ocr_t; do
  [ -z "$_ocr_t" ] && continue
  _ocr_entry="$(task_lookup_entry "$_ocr_t" "$STATE_JSON_PATH" 2>/dev/null)" || _ocr_entry=""
  [ -z "$_ocr_entry" ] && continue
  _ocr_pname="$(echo "$_ocr_entry" | jq -r '.project_name // empty' 2>/dev/null)"
  [ -z "$_ocr_pname" ] && continue
  _ocr_dir_rel="$(task_lookup_dir "$_ocr_t" "$_ocr_pname" "$PROJECT_ROOT" 2>/dev/null)" || continue
  resolved_task_dirs+=("${PROJECT_ROOT}/${_ocr_dir_rel}")
done < <(echo "$mt_json" | jq -r '(.task_numbers // [])[]' 2>/dev/null)
unset _ocr_t _ocr_entry _ocr_pname _ocr_dir_rel

# ─── Previous-work record: the displaced "last dispatching invocation" batch ───────────────────
# Sits BEFORE the verdict case entirely, and before any --regenerate call, so a dispatching
# invocation's record is landed independently of the verdict (state-writing and file-rendering
# are independent concerns -- a store whose roadmap is hand-authored still gains a correct
# record) and so the regenerate that follows already renders it in the same pass. Gated solely
# on R1's real signal: a non-empty .dispatch_start_ts on THIS invocation's own multi-state file
# -- the ruled definition of "dispatching". An invocation that dispatched nothing (empty/absent
# .dispatch_start_ts) leaves any prior record untouched: the whole block is skipped. Skipped
# under --dry-run too, matching this script's existing posture for every other write/commit.
# Displacement is a REPLACE of the single record (a plain `=` assignment below), never an
# append -- exactly one batch is kept at any time.
pw_outcome_stdout_line="previous work: not recorded (no dispatch this invocation)"
pw_roster_json="$(echo "$mt_json" | jq -c '[(.dispatch_start_ts // {}) | keys[] | tonumber] | sort' 2>/dev/null)" \
  || pw_roster_json='[]'
pw_task_count="$(echo "$pw_roster_json" | jq -r 'length' 2>/dev/null)" || pw_task_count=0
pw_tasks_json='[]'
pw_milestones_json='[]'

# This roster/outcome derivation runs whenever this invocation dispatched anything, REGARDLESS
# of --dry-run: the "changes:" line below needs it on every verdict arm, even a dry run, even
# though the write/commit further down stays dry-run-gated exactly as before.
if [ "$pw_task_count" -gt 0 ]; then
  pw_tasks_json='[]'
  while IFS= read -r _pw_t; do
    [ -z "$_pw_t" ] && continue
    _pw_entry="$(task_lookup_entry "$_pw_t" "$STATE_JSON_PATH" 2>/dev/null)" || _pw_entry=""
    [ -z "$_pw_entry" ] && _pw_entry='{}'
    _pw_title="$(echo "$_pw_entry" | jq -r '(.title // .project_name // "")' 2>/dev/null)" || _pw_title=""
    # Ruling Q2, first match wins -- positive jq matches only (Issue #1132: never `!=`):
    #   1. completed  -- member of .completed_tasks
    #   2. failed     -- member of .failed_tasks
    #   3. otherwise  -- .current_statuses[<task>], lowercased, inner whitespace collapsed to "-"
    #   4. unknown    -- .current_statuses[<task>] absent or empty (dispatched, postflight never ran)
    _pw_outcome="$(echo "$mt_json" | jq -r --argjson t "$_pw_t" '
      if ((.completed_tasks // []) | index($t)) then "completed"
      elif ((.failed_tasks // []) | index($t)) then "failed"
      else
        ((.current_statuses // {})[($t | tostring)] // "") as $cs
        | if ($cs | length) > 0
          then ($cs | tostring | ascii_downcase | gsub("[ \t\n\r]+"; "-"))
          else "unknown" end
      end' 2>/dev/null)" || _pw_outcome="unknown"
    # Per-task milestone attribution (Phase 3): looked up from TASK_TO_MILESTONE_JSON, never a
    # second milestone-membership derivation. null when the task is not a member of any
    # authored milestone's batches.
    _pw_milestone="$(echo "$TASK_TO_MILESTONE_JSON" | jq -r --arg t "$_pw_t" '.[$t] // ""' 2>/dev/null)" || _pw_milestone=""
    pw_tasks_json="$(jq -c -n --argjson arr "$pw_tasks_json" --argjson n "$_pw_t" \
      --arg title "$_pw_title" --arg outcome "$_pw_outcome" --arg mid "$_pw_milestone" \
      '$arr + [{number: $n, title: $title, outcome: $outcome, milestone: (if ($mid | length) > 0 then $mid else null end)}]' 2>/dev/null)" || pw_tasks_json='[]'
  done < <(echo "$pw_roster_json" | jq -r '.[]' 2>/dev/null)
  unset _pw_t _pw_entry _pw_title _pw_outcome _pw_milestone

  pw_milestones_json="$(echo "$pw_tasks_json" | jq -c '[.[].milestone] | map(select(. != null)) | unique | sort' 2>/dev/null)" || pw_milestones_json='[]'
fi

# route_verdicts / spawned_tasks (Decision 1): read defensively from the multi-task state file
# -- neither field exists in this codebase's schema yet (no producer emits either today), so
# this degrades to an empty array exactly like this script's own existing absent/unknown arms,
# never a failure. The moment a sibling series task starts populating either field, this read
# picks up the real values automatically with no change needed here.
pw_route_verdicts_json="$(echo "$mt_json" | jq -c '.route_verdicts // []' 2>/dev/null)" || pw_route_verdicts_json='[]'
pw_spawned_tasks_json="$(echo "$mt_json" | jq -c '.spawned_tasks // []' 2>/dev/null)" || pw_spawned_tasks_json='[]'

if [ "$dry_run" = "true" ]; then
  pw_outcome_stdout_line="previous work: not recorded (--dry-run)"
elif [ "$pw_task_count" -gt 0 ]; then
  pw_record="$(jq -c -n --arg sid "$session_id" --arg ts "$(common_timestamp_iso)" \
    --argjson tasks "$pw_tasks_json" --argjson milestones "$pw_milestones_json" \
    --argjson route_verdicts "$pw_route_verdicts_json" --argjson spawned_tasks "$pw_spawned_tasks_json" \
    '{session_id: $sid, recorded_at: $ts, tasks: $tasks, milestones: $milestones,
      route_verdicts: $route_verdicts, spawned_tasks: $spawned_tasks}' 2>/dev/null)" || pw_record=""

  if [ -n "$pw_record" ]; then
    pw_write_rc=0
    bash "${SCRIPT_DIR}/state-write.sh" '.roadmap_previous_batch = $rec' \
      --session-id "$session_id" --argjson rec "$pw_record" >&2 || pw_write_rc=$?
    if [ "$pw_write_rc" -eq 0 ]; then
      pw_commit_rc=0
      bash "$COMMIT_SCRIPT" --session "$session_id" \
        --message "orchestrate conclusion: previous-work record" -- "$STATE_JSON_PATH" \
        >&2 || pw_commit_rc=$?
      case "$pw_commit_rc" in
        0|1|8|9) : ;; # 0 committed; 1 nothing-to-commit; 8/9 contended/ignored -- all non-failure
        *)
          echo "WARNING: orchestrate-conclusion-roadmap.sh: git-commit-scoped.sh exited ${pw_commit_rc} for the previous-work record commit of specs/state.json; record is written but uncommitted" >&2
          ;;
      esac
      pw_outcome_stdout_line="previous work: recorded ${pw_task_count} task(s)"
    else
      echo "WARNING: orchestrate-conclusion-roadmap.sh: state-write.sh failed (exit ${pw_write_rc}) writing roadmap_previous_batch; continuing to classify/regenerate" >&2
      pw_outcome_stdout_line="previous work: not recorded (state-write.sh failed, see stderr)"
    fi
  else
    echo "WARNING: orchestrate-conclusion-roadmap.sh: failed to compose the roadmap_previous_batch record; skipping the write" >&2
    pw_outcome_stdout_line="previous work: not recorded (record composition failed, see stderr)"
  fi
fi

# ─── "changes:" outcome line (Phase 3): tasks completed, route verdicts that re-routed work,
# and new tasks spawned this invocation, each attributed to a milestone where one applies.
# Rendered on EVERY verdict arm below, including the degrade arms -- it reads this invocation's
# own roster and the multi-task state file, never the rendered roadmap file, so it has the same
# input regardless of whether --regenerate ran. "none recorded this invocation" per absent
# ingredient (Decision 1's universal degrade posture), never a line omitted entirely.
changes_completed_json="$(echo "$pw_tasks_json" | jq -c '[.[] | select(.outcome == "completed")]' 2>/dev/null)" || changes_completed_json='[]'
changes_completed_count="$(echo "$changes_completed_json" | jq -r 'length' 2>/dev/null)" || changes_completed_count=0
if [ "$changes_completed_count" -gt 0 ]; then
  changes_completed_desc="$(echo "$changes_completed_json" | jq -r '
    map(if .milestone then "\(.number) [\(.milestone)]" else "\(.number)" end) | join(", ")
  ' 2>/dev/null)"
  changes_completed_part="completed ${changes_completed_count} task(s) (${changes_completed_desc})"
else
  changes_completed_part="completed: none recorded this invocation"
fi

pw_route_verdicts_count="$(echo "$pw_route_verdicts_json" | jq -r 'length' 2>/dev/null)" || pw_route_verdicts_count=0
if [ "$pw_route_verdicts_count" -gt 0 ]; then
  changes_route_part="route verdicts: ${pw_route_verdicts_count} re-routed"
else
  changes_route_part="route verdicts: none recorded this invocation"
fi

pw_spawned_tasks_count="$(echo "$pw_spawned_tasks_json" | jq -r 'length' 2>/dev/null)" || pw_spawned_tasks_count=0
if [ "$pw_spawned_tasks_count" -gt 0 ]; then
  changes_spawned_part="spawned: ${pw_spawned_tasks_count} new task(s)"
else
  changes_spawned_part="spawned: none recorded this invocation"
fi

changes_stdout_line="changes: ${changes_completed_part}; ${changes_route_part}; ${changes_spawned_part}"

# ─── "next milestone:" outcome line (Phase 3): resolves milestone_maturity_candidate() (never a
# second milestone-candidate predicate) and classifies that milestone's remaining members
# through task_is_ready()/task_readiness_reason() (never a third readiness classifier) into a
# ready list and a blocked list with reasons. Rendered on every verdict arm, reading authored
# roadmap_milestones entries directly, exactly like the advisory lint already does, so a
# hand-authored roadmap store still gets this line.
next_milestone_candidate="$(milestone_maturity_candidate "$STATE_JSON_PATH")"
if [ -z "$next_milestone_candidate" ]; then
  next_milestone_stdout_line="next milestone: none (every milestone closed)"
else
  nm_member_ids_json="$(jq -c --arg mid "$next_milestone_candidate" '
    [(.roadmap_milestones // [])[] | select(.id == $mid) | (.batches // [])[].task_ids[]?] | unique
  ' "$STATE_JSON_PATH" 2>/dev/null)" || nm_member_ids_json='[]'
  nm_member_count="$(echo "$nm_member_ids_json" | jq -r 'length' 2>/dev/null)" || nm_member_count=0
  if [ "$nm_member_count" -eq 0 ]; then
    next_milestone_stdout_line="next milestone: ${next_milestone_candidate} -- no remaining members"
  else
    nm_ready_list=()
    nm_blocked_list=()
    while IFS= read -r nm_tid; do
      [ -z "$nm_tid" ] && continue
      if task_is_ready "$nm_tid"; then
        nm_ready_list+=("$nm_tid")
      else
        nm_reason="$(task_readiness_reason "$nm_tid")"
        case "$nm_reason" in
          terminal:*) : ;; # done -- not a "remaining" member, never rendered
          status:*) nm_blocked_list+=("${nm_tid} (${nm_reason#status:})") ;;
          waiting:*)
            nm_pred_full="${nm_reason#waiting:}"
            nm_pred_num="${nm_pred_full%%(*}"
            nm_blocked_list+=("${nm_tid} (waiting on ${nm_pred_num})")
            ;;
          absent) : ;; # stale roadmap member -- validate-state.sh's territory, not this line's
          *) nm_blocked_list+=("${nm_tid} (${nm_reason})") ;;
        esac
      fi
    done < <(echo "$nm_member_ids_json" | jq -r '.[]')
    unset nm_tid nm_reason nm_pred_full nm_pred_num
    nm_ready_desc="none"
    if [ "${#nm_ready_list[@]}" -gt 0 ]; then
      nm_ready_desc="$(IFS=', '; echo "${nm_ready_list[*]}")"
    fi
    nm_blocked_desc="none"
    if [ "${#nm_blocked_list[@]}" -gt 0 ]; then
      nm_blocked_desc="$(IFS=', '; echo "${nm_blocked_list[*]}")"
    fi
    next_milestone_stdout_line="next milestone: ${next_milestone_candidate} -- ready: ${nm_ready_desc}; blocked: ${nm_blocked_desc}"
  fi
fi

echo "[orchestrate-conclusion-roadmap] preflight classify: ${ROADMAP_PATH}" >&2
verdict="$(bash "$ROADMAP_PREFLIGHT_LIB" classify "$ROADMAP_PATH")"
echo "[orchestrate-conclusion-roadmap] verdict=${verdict}" >&2

outcome_line=""
commit_sha="none"
lint_output=""
degrade_summary=""

case "$verdict" in
  generated)
    regen_args=(--regenerate)
    [ "$dry_run" = "true" ] && regen_args+=(--dry-run)
    echo "[orchestrate-conclusion-roadmap] running: roadmap-integration.sh ${regen_args[*]}" >&2
    regen_rc=0
    regenerate_output="$(bash "$ROADMAP_SCRIPT" "${regen_args[@]}" 2>&1)" || regen_rc=$?
    printf '%s\n' "$regenerate_output" >&2
    if [ "$regen_rc" -ne 0 ]; then
      echo "ERROR: orchestrate-conclusion-roadmap.sh: roadmap-integration.sh ${regen_args[*]} failed (exit ${regen_rc})" >&2
      exit 2
    fi
    outcome_line="$(printf '%s\n' "$regenerate_output" | grep '^OUTCOME:' | tail -1)"

    if [ "$dry_run" != "true" ]; then
      commit_rc=0
      bash "$COMMIT_SCRIPT" --session "$session_id" \
        --message "orchestrate conclusion: roadmap regenerate" -- "$ROADMAP_PATH" || commit_rc=$?
      case "$commit_rc" in
        0)
          commit_sha="$(git -C "$PROJECT_ROOT" rev-parse HEAD 2>/dev/null || echo none)"
          ;;
        1)
          # Documented, routine "nothing to commit" outcome (roadmap content unchanged) --
          # not an error.
          commit_sha="none"
          ;;
        *)
          echo "WARNING: orchestrate-conclusion-roadmap.sh: git-commit-scoped.sh exited ${commit_rc} for ${ROADMAP_REL}; treating as no commit" >&2
          commit_sha="none"
          ;;
      esac
    fi

    ;;
  absent|classic|stage|unknown)
    if [ "$verdict" = "absent" ]; then
      degrade_remedy="the next interactive /roadmap run creates it"
    else
      degrade_remedy="it is a hand-authored file; run migrate-roadmap-to-milestones.sh (--dry-run first), or the next interactive /roadmap run offers that migration"
    fi
    degrade_summary="roadmap regenerate blocked: ${ROADMAP_REL} classifies '${verdict}', no approval surface at conclusion -- ${degrade_remedy}."
    echo "WARNING: [orchestrate-conclusion-roadmap] ${degrade_summary}" >&2

    if [ "$dry_run" != "true" ]; then
      bash "$EVENTS_SCRIPT" \
        --event-type roadmap_regenerate_blocked --category blocker --session "$session_id" \
        --message "roadmap regenerate blocked: ${ROADMAP_REL} classifies '${verdict}', no approval surface at conclusion" \
        --detail-json "$(jq -c -n --arg verdict "$verdict" --arg path "$ROADMAP_REL" \
          '{verdict: $verdict, path: $path}')" >/dev/null

      bash "$COMMIT_SCRIPT" --session "$session_id" \
        --message "orchestrate conclusion: roadmap regenerate blocked (${verdict})" -- "${SPECS_DIR}/events.jsonl" || true

      for _ocr_task_dir in "${resolved_task_dirs[@]}"; do
        bash "$ISSUE_SCRIPT" --task-dir "$_ocr_task_dir" \
          --kind issue --class "roadmap regenerate blocked, no approval surface" --severity costly \
          --phase conclusion --resolution open \
          --what-happened "${ROADMAP_REL} classifies '${verdict}' at /orchestrate's conclusion stage; --regenerate was skipped (no interactive approval surface here): ${degrade_remedy}." \
          >/dev/null 2>&1 || true
      done
      unset _ocr_task_dir
    fi
    ;;
  *)
    echo "ERROR: orchestrate-conclusion-roadmap.sh: unrecognized classify verdict: ${verdict}" >&2
    exit 2
    ;;
esac

# ─── Milestone push/review handoff: non-fatal, "generated" verdict only ────────────────────────
# Fires only after a successful roadmap regenerate (the "generated" verdict's own branch above),
# never on the degrade arm (there is no fresh milestone state to act on there) and never under
# --dry-run. A handoff failure of any kind must never fail this conclusion-stage step -- the
# roadmap regenerate it follows already succeeded, and this step only PREPARES a push/review
# request through the existing consent-gated path; see milestone-review-handoff.sh's own header
# and specs/decisions/branch-topology-and-landing-strategy.md, ruling R8.
HANDOFF_SCRIPT="${SCRIPT_DIR}/milestone-review-handoff.sh"
if [ "$verdict" = "generated" ] && [ "$dry_run" != "true" ] && [ -f "$HANDOFF_SCRIPT" ]; then
  # Stdout captured SEPARATELY from stderr (not folded together as `2>&1` did before this
  # change) so the `PREPARED:` stdout contract (see milestone-review-handoff.sh's own header)
  # can be parsed without every diagnostic line also matching the grep below.
  _ocr_handoff_stderr="$(mktemp)"
  handoff_stdout="$(bash "$HANDOFF_SCRIPT" --session "$session_id" 2>"$_ocr_handoff_stderr")" || true
  cat "$_ocr_handoff_stderr" >&2
  rm -f "$_ocr_handoff_stderr"
  unset _ocr_handoff_stderr

  mapfile -t prepared_paths < <(printf '%s\n' "$handoff_stdout" | grep '^PREPARED: ' | sed 's/^PREPARED: //')

  # A SECOND, separate scoped commit -- never a widening of the roadmap-regenerate commit
  # above -- because milestone-review-handoff.sh runs AFTER that commit has already fired, so
  # the prepared file(s) do not exist yet at that commit's own time. See
  # context/standards/working-tree-residue-disposition.md's Class B row.
  if [ "${#prepared_paths[@]}" -gt 0 ]; then
    handoff_commit_rc=0
    bash "$COMMIT_SCRIPT" --session "$session_id" \
      --message "orchestrate conclusion: milestone review handoff" \
      -- "${prepared_paths[@]}" "${SPECS_DIR}/state.json" || handoff_commit_rc=$?
    case "$handoff_commit_rc" in
      0) : ;;
      1) : ;; # nothing to commit -- routine, not an error
      *)
        echo "WARNING: orchestrate-conclusion-roadmap.sh: git-commit-scoped.sh exited ${handoff_commit_rc} for the milestone review handoff; treating as no commit (non-fatal -- the handoff's own files are already on disk)" >&2
        ;;
    esac
  fi
fi

# ─── Advisory batch lint: every verdict ────────────────────────────────────────────────────────
# The lint reads the authored roadmap entries in specs/state.json and never the rendered file,
# so it runs on the degrade arm exactly as on the regenerate arm. Its exit code is never acted
# on. Scoped to THIS invocation's own touched-milestone set (pw_milestones_json, already derived
# above for the "changes:"/record composition -- reused here, never re-derived) via the lint's
# own `--touched-milestones`, so the advisory block shows only in-scope remedy-bearing findings
# rather than the unscoped wall; an empty touched set still invokes the lint (never `--full`),
# which is this script's own documented default ("no milestone touched" -> no scoped findings).
lint_touched_csv="$(echo "$pw_milestones_json" | jq -r 'join(",")' 2>/dev/null)" || lint_touched_csv=""
lint_scope_header_suffix="(no touched milestone this invocation)"
lint_args=()
if [ -n "$lint_touched_csv" ]; then
  lint_args+=(--touched-milestones "$lint_touched_csv")
  lint_scope_header_suffix="(scope: touched milestone(s) ${lint_touched_csv}, remedy-bearing classes only)"
fi
lint_rc=0
lint_output="$(bash "$LINT_SCRIPT" "${lint_args[@]}" 2>&1)" || lint_rc=$?
echo "[orchestrate-conclusion-roadmap] advisory lint exit=${lint_rc} (never acted on)" >&2
printf '%s\n' "$lint_output" >&2

# ─── Second advisory: working-tree residue classifier, every verdict ──────────────────────────
# Same "capture output, print to stderr, never act on the exit code" idiom as the lint above.
# This script's own exit is always 0 on a successful run (advisory); a nonzero exit here means
# the CHECK itself failed to run, never that it found something. See
# context/standards/working-tree-residue-disposition.md for the detection mechanism's advisory
# posture and its named promotion criterion.
RESIDUE_SCRIPT="${SCRIPT_DIR}/check-working-tree-residue.sh"
if [ -f "$RESIDUE_SCRIPT" ]; then
  residue_rc=0
  residue_output="$(bash "$RESIDUE_SCRIPT" --quiet 2>&1)" || residue_rc=$?
  echo "[orchestrate-conclusion-roadmap] advisory working-tree-residue check exit=${residue_rc} (never acted on)" >&2
  printf '%s\n' "$residue_output" >&2
fi

# ─── Third advisory: roadmap gate-evidence checker, every verdict ─────────────────────────────
# Same "capture output, print to stderr, never act on the exit code" idiom as the two advisories
# above. Reports, per goal and per milestone, whether that entry's `gate` prose is met by its own
# authored `gate_evidence[]` -- the question derived batch done-ness cannot answer, since an entry
# whose every batch is terminal can still carry a gate naming a condition no member established.
#
# THE PLACEMENT IS THE GUARANTEE, not the prose. This block sits AFTER the
# milestone-review-handoff.sh block above, which is what already wrote any `review.state`
# transition and prepared any handoff file. A verdict reported here therefore cannot gate that
# transition or refuse a slice invitation even in principle: by the time this runs, the decision
# it might otherwise have influenced has already been made and committed. That is structural, and
# it is why this block is here rather than earlier.
#
# The advisory posture is deliberate and its reason is load-bearing: a false "gate unmet" on a
# genuinely closed milestone would block the slice path that works today, which is a worse failure
# than the one the check exists to surface. Whether this ever becomes blocking is a later,
# separate decision this wiring does not pre-empt -- see
# context/standards/repo-level-declarations.md for the decision record and the named promotion
# criterion.
#
# NO validate-state.sh WIRING, deliberately: that script's --strict mode promotes a WARN into its
# exit-blocking finding total, which would make this advisory surface exit-blocking in exactly the
# mode most likely to run in CI -- the opposite of the posture above.
#
# Runs on every verdict, including the degrade arm: like the batch lint, it reads the authored
# entries in specs/state.json rather than the rendered roadmap file, so it has the same input
# either way.
GATE_EVIDENCE_SCRIPT="${SCRIPT_DIR}/check-gate-evidence.sh"
if [ -f "$GATE_EVIDENCE_SCRIPT" ]; then
  gate_evidence_rc=0
  gate_evidence_output="$(bash "$GATE_EVIDENCE_SCRIPT" --quiet 2>&1)" || gate_evidence_rc=$?
  echo "[orchestrate-conclusion-roadmap] advisory gate-evidence check exit=${gate_evidence_rc} (never acted on)" >&2
  printf '%s\n' "$gate_evidence_output" >&2
fi

# ─── Pending marker: this script's last action, skipped entirely under --dry-run ───────────────
if [ "$dry_run" != "true" ]; then
  marker_path="$(runtime_conclusion_pending_marker_path "$SPECS_DIR" "$session_id")"
  mkdir -p "$(dirname "$marker_path")"
  jq -n \
    --arg sid "$session_id" \
    --arg ccsid "${CLAUDE_CODE_SESSION_ID:-}" \
    --arg ts "$(common_timestamp_iso)" \
    '{session_id: $sid, cc_session_id: $ccsid, continuation_count: 0, created_ts: $ts}' \
    > "$marker_path"
  echo "[orchestrate-conclusion-roadmap] pending marker written: ${marker_path}" >&2
fi

# ─── Outcome block (stdout; everything above is stderr diagnostics) ────────────────────────────
echo "=== orchestrate-conclusion-roadmap: outcome ==="
echo "verdict: ${verdict}"
echo "${pw_outcome_stdout_line}"
echo "${changes_stdout_line}"
echo "${next_milestone_stdout_line}"
case "$verdict" in
  generated)
    echo "${outcome_line}"
    echo "commit: ${commit_sha}"
    ;;
  absent|classic|stage|unknown)
    echo "regenerate: skipped (${degrade_summary})"
    echo "commit: none"
    if [ "$dry_run" = "true" ]; then
      echo "degrade surfaces: not recorded (--dry-run)"
    else
      echo "degrade surfaces: roadmap_regenerate_blocked event recorded; issue-record.sh best-effort loop ran over ${#resolved_task_dirs[@]} task director$([ "${#resolved_task_dirs[@]}" -eq 1 ] && echo y || echo ies)"
    fi
    ;;
esac
echo "--- advisory batch-proposal lint findings ${lint_scope_header_suffix} (never acted on) ---"
if [ -z "$lint_touched_csv" ]; then
  echo "(no touched milestone this invocation)"
fi
if [ -n "$lint_output" ]; then
  printf '%s\n' "$lint_output"
else
  echo "(none)"
fi
echo "=== end outcome ==="

exit 0
