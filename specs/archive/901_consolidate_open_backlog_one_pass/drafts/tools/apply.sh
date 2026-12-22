#!/usr/bin/env bash
# apply.sh N [extra state-write flags...] -- write survivor N from drafts/survivors.json via state-write.sh
set -u
cd /home/benjamin/.config/nvim
D=specs/901_consolidate_open_backlog_one_pass/drafts/survivors.json
SID=sess_1797579168_e1b69a
n=$1; shift
e=$(jq -c --argjson n "$n" '.[]|select(.survivor==$n)' "$D")
[ -n "$e" ] || { echo "no draft for $n" >&2; exit 2; }
title=$(jq -r '.title' <<<"$e"); desc=$(jq -r '.description' <<<"$e")
scope=$(jq -c '.file_scope' <<<"$e"); deps=$(jq -c '.dependencies' <<<"$e"); rat=$(jq -c '.dependency_rationale' <<<"$e")
rv=$(jq -c '.route_verdict' <<<"$e")
ts=$(date -u +%Y-%m-%dT%H:%M:%SZ)
base='. + {title: $title, description: $desc, file_scope: $scope, dependencies: $deps, last_updated: $ts} | .dependency_rationale = $rationale'
if [ "$rv" != "null" ]; then
  bash .claude/scripts/state-write.sh "(.active_projects[] | select(.project_number == \$num)) |= ($base | .route_verdict = \$route_verdict | .route_verdict_history = (((.route_verdict_history // []) + [\$route_verdict_history_entry]) | .[-10:]))" \
    --session-id "$SID" --argjson num "$n" --arg title "$title" --arg desc "$desc" --argjson scope "$scope" --argjson deps "$deps" --argjson rationale "$rat" --arg ts "$ts" \
    --route-verdict-creation="$rv" "$@"
else
  bash .claude/scripts/state-write.sh "(.active_projects[] | select(.project_number == \$num)) |= ($base)" \
    --session-id "$SID" --argjson num "$n" --arg title "$title" --arg desc "$desc" --argjson scope "$scope" --argjson deps "$deps" --argjson rationale "$rat" --arg ts "$ts" "$@"
fi
rc=$?; echo "apply $n rc=$rc"; exit $rc
