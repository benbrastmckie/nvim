#!/usr/bin/env bash
# dry-run.sh - Runs the /meta backlog check over the three composed proposals in
# dry-run-proposals.json, exactly as Stage 4.6 of context/workflows/meta-interview.md gives it
# (audit-task-proposals.sh, the jq join, backlog-prompt-filter.sh), and writes dry-run.json.
#
# Read-only apart from a scratch directory and dry-run.json. It asks nothing, creates no task
# and writes nothing to specs/state.json. Run from the repository root:
#   timeout 540 bash specs/903_meta_amend_before_create_smaller_builder/probes/dry-run.sh
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/../../.." && pwd)"
cd "$REPO_ROOT"

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT
SESSION_ID="dryrun"

proposals_json="$(jq -c '[.[] | {id, title, description, file_scope}]' "$HERE/dry-run-proposals.json")"

start=$(date +%s)
echo "$proposals_json" | timeout 500 bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${SESSION_ID}.json"
audit_rc=$?
elapsed=$(( $(date +%s) - start ))

backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${SESSION_ID}.json" | bash .claude/scripts/backlog-prompt-filter.sh)

jq -n --slurpfile src "$HERE/dry-run-proposals.json" \
      --argjson filtered "$(echo "$backlog_filtered" | jq -s '.')" \
      --argjson audit_rc "$audit_rc" --argjson elapsed "$elapsed" '
  {
    audit_exit: $audit_rc,
    audit_seconds: $elapsed,
    proposals: [ $src[0][] as $p
      | ($filtered[] | select(.proposal.id == $p.id)) as $f
      | {
          id: $p.id,
          event: $p.event,
          class: $p.class,
          title: $p.title,
          description_length: ($p.description | length),
          file_scope: $p.file_scope,
          full_row_verdicts: [ $f.prompt_worthy_verdicts[]
            | {verdict, project_number, project_name, mechanical_class, semantic_score, shared_paths} ],
          counts: $f.counts,
          prompt: $f.prompt
        } ]
  }' > "$HERE/dry-run.json"

jq -r '.proposals[] | "\(.event)\t\(.description_length)\t\([.full_row_verdicts[] | "\(.verdict) #\(.project_number)"] | join(", ") | if . == "" then "(no full-row verdict)" else . end)\t\(.counts | tojson)"' "$HERE/dry-run.json"
echo "audit exit ${audit_rc}, ${elapsed}s"
