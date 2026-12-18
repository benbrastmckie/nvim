#!/usr/bin/env bash
# abandon.sh N [--unhold] -- archive constituent N by context/patterns/task-abandon-mode.md, with abandon_reason from the map.
# Each task runs in its own subshell so gate-in's exports and any failure stay local.
cd /home/benjamin/.config/nvim || exit 2
M=specs/901_consolidate_open_backlog_one_pass/reports/01_consolidation-map.json
PASS_SID=sess_1797579168_e1b69a
task_number=$1; unhold=${2:-}
surv=$(jq -r --argjson n "$task_number" '.groups[]|select(.members|index($n))|.survivor' "$M")
if [ -n "$surv" ]; then
  reason="Merged into $surv: $(jq -r --arg n "$task_number" '.grounds[$n]' "$M")"
else
  reason="Abandoned on a measurement: $(jq -r --argjson n "$task_number" '.abandon_on_premise[]|select(.task==$n)|.ground' "$M")"
fi
[ -n "$reason" ] && [ "$reason" != "Merged into $surv: null" ] || { echo "FAIL $task_number: no reason"; exit 2; }
orig_hold_reason=""
if [ "$unhold" = "--unhold" ]; then
  orig_hold_reason=$(jq -r --argjson n "$task_number" '.active_projects[]|select(.project_number==$n)|.hold_reason // ""' specs/state.json)
  bash .claude/scripts/update-task-status.sh preflight "$task_number" unhold "$PASS_SID" >/dev/null 2>&1 || { echo "FAIL $task_number: unhold"; exit 3; }
fi
rehold() { [ "$unhold" = "--unhold" ] && bash .claude/scripts/update-task-status.sh preflight "$task_number" hold "$PASS_SID" --hold-reason="$orig_hold_reason" >/dev/null 2>&1; echo "re-held $task_number rc=$?"; }
source .claude/scripts/command-gate-in.sh "$task_number" "abandon" >/dev/null 2>&1 || { echo "FAIL $task_number: gate-in"; rehold; exit 4; }
slug="$PROJECT_NAME"
task_data=$(jq -c --argjson num "$task_number" --arg r "$reason" '.active_projects[] | select(.project_number == $num) | .abandon_reason = $r | del(.hold_reason, .held_at, .prior_status)' specs/state.json)
[ -n "$task_data" ] || { echo "FAIL $task_number: no task json"; exit 5; }
bash .claude/scripts/state-write.sh \
  '.completed_projects = [$task | .status = "abandoned" | .abandoned = $ts] + .completed_projects' \
  --state-file specs/archive/state.json --session-id "$SESSION_ID" \
  --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --argjson task "$task_data" >/dev/null 2>&1 || { echo "FAIL $task_number: archive write"; bash .claude/scripts/task-lock.sh release "$task_number" "$SESSION_ID" >/dev/null 2>&1; rehold; exit 6; }
bash .claude/scripts/state-write.sh \
  'del(.active_projects[] | select(.project_number == ($num | tonumber)))' \
  --session-id "$SESSION_ID" --arg num "$task_number" --regen-todo >/dev/null 2>&1 || { echo "FAIL $task_number: live delete (archive entry already written)"; exit 7; }
bash .claude/scripts/task-lock.sh release "$task_number" "$SESSION_ID" >/dev/null 2>&1 || true
if [ -d "specs/${PADDED_NUM}_${slug}" ]; then
  mv "specs/${PADDED_NUM}_${slug}" "specs/archive/${PADDED_NUM}_${slug}"
elif [ -d "specs/${task_number}_${slug}" ]; then
  mv "specs/${task_number}_${slug}" "specs/archive/${PADDED_NUM}_${slug}"
fi
bash .claude/scripts/task-lock.sh session-release "$SESSION_ID" >/dev/null 2>&1 || true
echo "OK $task_number -> archive (${reason:0:40}...)"
