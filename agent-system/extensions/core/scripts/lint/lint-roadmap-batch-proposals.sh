#!/usr/bin/env bash
# lint-roadmap-batch-proposals.sh - ADVISORY lint over the authored roadmap entries in a
# repository's specs/state.json: the batches nested under `roadmap_milestones`, and the bounded
# prose fields rendered into specs/ROADMAP.md beside them.
#
# INPUT IS STATE, NEVER THE RENDERED FILE
# ---------------------------------------
# specs/ROADMAP.md is wholly generated from specs/state.json, so the authored batch proposals
# live in state and that is what this script reads. Batches are read through
# scripts/lib/roadmap-entries-lib.sh: the batches of every non-closed milestone in
# milestone-then-batch order, or the flat `roadmap_batches` array of a store that carries no
# `roadmap_milestones` key. This script never opens, parses, or needs specs/ROADMAP.md.
#
# ADVISORY CONTRACT (read this before reading anything else in this file)
# -------------------------------------------------------------------------
# The exit code is NEVER affected by findings: exit 0 means the scan completed, not that
# nothing was found. WHY: an authored roadmap batch is never dispatched by being written down,
# so an under-inclusive batch causes no silent concurrent write -- the real admission gate
# (orchestrate-batch-admit.sh, the dependency-graph eligibility gate, and the write-time cycle
# refusal in update-task-status.sh's --depends-on-add) still fires at dispatch time regardless
# of anything this lint does or does not report. This lint exists to catch an under-inclusive
# batch at AUTHORING time instead of only at dispatch -- or never -- not to gate anything.
#
# DELIBERATE DIVERGENCE FROM SIBLING LINTS: every other scripts/lint/*.sh in this extension
# exits 1 on a violation. This script never does -- there is no exit 1 at all. Pin a test
# asserting exit 0 with findings present if this divergence is ever questioned.
#
# VALIDATOR, NEVER PROPOSER: this script validates a batch that was already authored. It must
# NEVER author, suggest, rank, or print a trimmed/corrected batch. Batch *selection* is the
# territory of scripts/orchestrate-suggest-next-batch.sh and roadmap-agent; a second copy of an
# admission predicate drifts from the real one. Every finding below states a fact about the
# batch as authored; none of them emits a replacement batch.
#
# ABSENT-file_scope POSTURE: an absent or empty `file_scope` on a candidate task is treated as
# "no evidence of overlap" -- finding (a) cannot fire using such a task as either side of a
# comparison. This mirrors docs/architecture/batch-admit-schema.md's `absent_scope_advisory`
# ruling, which this script does not itself implement but adopts the same posture as.
#
# FINDINGS IMPLEMENTED (all advisory):
#   (a) a non-terminal task whose declared file_scope overlaps an in-batch task but which is
#       absent from that batch (territory under-inclusion -- the primary finding).
#   (c) a batch's task_ids count exceeds MAX_TASKS=8 (commands/orchestrate.md's "MAX_TASKS
#       Guard"; contract: docs/architecture/orchestrate-state-machine.md's "Batch Size Cap").
#   (f) a repository path cited in backticks inside one of the bounded roadmap string fields
#       (primary_goals; a milestone's title, aim, gate and progress.note; a batch's
#       description; a task's roadmap_annotation) that does not resolve on disk. The iteration
#       below still walks roadmap_context's overview/rules/conventions through a `// []`
#       default; those three arrays are retired -- nothing writes them and the roadmap does not
#       render them -- so that arm is a no-op on a current store and is left in place rather
#       than removed, so a store that still carries the arrays is checked rather than skipped.
#   (g) zero-ready-member batch (authored-batch width work, Decision 2a): no member of the
#       batch satisfies the shared readiness predicate (scripts/lib/task-readiness-lib.sh),
#       so the batch prints no command at all -- the renderer suppresses it and states the
#       reason instead.
#   (h) non-dependency-closed batch (Decision 2a): a member has a non-terminal predecessor
#       that is neither in the batch nor covered by any closed milestone. Deliberately
#       NARROWER than the REJECTED-BY-DESIGN entry below -- an intra-batch edge is still never
#       a finding here either; this fires only on an OUT-OF-BATCH non-terminal predecessor.
#   (i) milestone ordered before a predecessor milestone (Decision 4a): an open milestone sits
#       at an earlier array position than another open milestone that is a transitive
#       predecessor of one of its own batch members. Checked, never constrained.
#
# (g), (h) and (i) are ALL advisory, exactly like (a), (c) and (f): none proposes a replacement
# batch, a reordering, or a repair of any kind.
#
# NOT A FINDING HERE: a terminal or unresolvable batch member. validate-state.sh Check 13 owns
# member integrity (abandoned / expanded members, terminal members of a closed milestone,
# members found in neither the active list nor the archive); a second report from this lint
# would only disagree with it over time.
#
# REJECTED BY DESIGN and intentionally absent: "a non-terminal dependent of an in-batch
# prerequisite that is absent from the batch". An intra-batch dependencies[] edge is never, by
# itself, grounds to flag a batch as defective -- /orchestrate performs dependency-aware wave
# dispatch, so such an edge merely sequences the two tasks into successive waves.
#
# KNOWN RESIDUAL NOISE in finding (f), stated plainly rather than hidden: a citation that drops
# MORE than the "agent-system/extensions/<ext>/" prefix this script's extra resolution roots
# account for -- e.g. "scripts/" additionally dropped ("lib/foo.sh" for "scripts/lib/foo.sh"),
# or the per-extension directory name itself dropped -- still reports as unresolved. Also
# residual: a placeholder word that is not one of the bracketed/glob tokens filtered below (e.g.
# "hooks/NAME.sh"), and a transient runtime path that only exists conditionally (e.g.
# "specs/.gate-lock", a lock file present only while held).
#
# LOCATION LABELS: a batch finding is prefixed `[milestone ID batch N]` (N is the batch's
# 1-based position inside its milestone), or `[batch N]` for the flat shape. A finding (f) is
# prefixed with the state path of the field carrying the citation.
#
# Usage: lint-roadmap-batch-proposals.sh [--verbose] [--state PATH] [--touched-milestones CSV] [--full]
#   --verbose              Print additional diagnostic detail (per-finding path detail, finding
#                          (f)'s skipped-cross-repo and skipped-shorthand counts).
#   --state PATH           Path to state.json (default: specs/state.json under the resolved repo
#                          root).
#   --touched-milestones CSV
#                          Comma-separated milestone ids this invocation touched. DEFAULT SCOPE
#                          AND CLASS FILTER (no flag needed): only findings of a remedy-bearing
#                          class -- (a), (c), (f), (i); never the diagnostic (g)/(h) -- whose
#                          milestone is in this set are emitted. A finding with no determinable
#                          milestone (a citation in primary_goals, or a task's
#                          roadmap_annotation for a task outside every milestone's batches) is
#                          never "in the touched set" and so is never emitted in scoped mode.
#                          Omitting this flag means "no milestone touched": the scoped run then
#                          emits NO scoped findings at all -- not "every milestone", which would
#                          silently reproduce the unscoped findings wall this flag exists to
#                          avoid. An id not found among the state file's roadmap_milestones is
#                          refused loudly (exit 2), never silently matched against nothing.
#   --full                 Restore today's unconditional whole-state, all-classes scan,
#                          byte-for-byte: both the milestone-scope and the remedy-bearing-class
#                          predicates are disabled together. Mutually exclusive with
#                          --touched-milestones having any effect (accepted together without
#                          error; --full simply wins).
#
# Exit codes:
#   0 - the scan completed (findings or not -- see the Advisory Contract above).
#   2 - usage or environment error only (missing jq, unreadable state file, or an unknown
#       --touched-milestones id). There is no exit 1.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "${SCRIPT_DIR}/../lib/common.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/common.sh" >&2
  exit 2
fi
# shellcheck source=../lib/common.sh
source "${SCRIPT_DIR}/../lib/common.sh"

# Sourced via `if ! . file; then ...; fi` rather than a bare `source` -- file-scope-overlap.sh's
# own `read -r -d '' FILE_SCOPE_OVERLAP_JQ_DEFS <<'JQDEFS'` heredoc assignment always returns
# exit status 1 at EOF (no literal NUL in the heredoc), even though it reads the full content
# successfully. Under this script's own `set -e`, an unguarded `source` would abort right there
# -- running that command as an `if` condition suspends -e checking for its entire execution
# (matching task-lock.sh's and orchestrate-batch-admit.sh's identical guard around this same
# library), so the transient 1 from the read is never seen as a script-ending failure.
if [[ ! -f "${SCRIPT_DIR}/../lib/file-scope-overlap.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/file-scope-overlap.sh" >&2
  exit 2
fi
# shellcheck source=../lib/file-scope-overlap.sh
if ! . "${SCRIPT_DIR}/../lib/file-scope-overlap.sh" 2>/dev/null; then
  echo "ERROR: could not source ${SCRIPT_DIR}/../lib/file-scope-overlap.sh" >&2
  exit 2
fi

# roadmap-entries-lib.sh is the one accessor for the ordered authored-batch list (milestone
# shape, flat fallback). Never re-inline a copy of that question here.
if [[ ! -f "${SCRIPT_DIR}/../lib/roadmap-entries-lib.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/roadmap-entries-lib.sh" >&2
  exit 2
fi
# shellcheck source=../lib/roadmap-entries-lib.sh
source "${SCRIPT_DIR}/../lib/roadmap-entries-lib.sh"

# Findings (g)/(h) (Phase 6, authored-batch width work) share Phase 1's readiness predicate
# (scripts/lib/task-readiness-lib.sh, which itself needs is_terminal_status() from
# task-classification-lib.sh) -- sourced here, never re-expressed in this script's own jq, which
# would be exactly the forked second copy this script's own header's VALIDATOR, NEVER PROPOSER
# contract and general no-second-copy posture forbid.
if [[ ! -f "${SCRIPT_DIR}/../lib/task-classification-lib.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/task-classification-lib.sh" >&2
  exit 2
fi
# shellcheck source=../lib/task-classification-lib.sh
source "${SCRIPT_DIR}/../lib/task-classification-lib.sh"
if [[ ! -f "${SCRIPT_DIR}/../lib/task-readiness-lib.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/task-readiness-lib.sh" >&2
  exit 2
fi
# shellcheck source=../lib/task-readiness-lib.sh
source "${SCRIPT_DIR}/../lib/task-readiness-lib.sh"

# Phase 6 (shared whole-invocation verdict): this lint gains the same up-front preamble the
# other two batch-presenting surfaces render, via the one shared presentation wrapper -- never
# a second copy of the admission predicate.
if [[ ! -f "${SCRIPT_DIR}/../lib/batch-admission-lib.sh" ]]; then
  echo "ERROR: shared library not found at ${SCRIPT_DIR}/../lib/batch-admission-lib.sh" >&2
  exit 2
fi
# shellcheck source=../lib/batch-admission-lib.sh
source "${SCRIPT_DIR}/../lib/batch-admission-lib.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required but not found on PATH" >&2
  exit 2
fi

# ---------------------------------------------------------------------------
# Root resolution: dual-mode probe (deployed .claude/scripts/lint/, or source-store
# agent-system/extensions/core/scripts/lint/), keyed on the presence of a `specs/` directory --
# the actual target this script reads from, unlike lint-task-lookup-adoption.sh's
# `agent-system/extensions` marker (which keys on the extension tree it scans instead). Mirrors
# that script's walk-up shape.
# ---------------------------------------------------------------------------
resolve_project_root() {
  local candidate
  candidate="$(common_repo_root "$SCRIPT_DIR" 3)"
  if [[ -n "$candidate" && -d "$candidate/specs" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi

  local dir="$SCRIPT_DIR"
  local i=0
  while [[ $i -lt 8 ]]; do
    dir="$(cd "$dir/.." 2>/dev/null && pwd)" || break
    [[ -z "$dir" || "$dir" == "/" ]] && break
    if [[ -d "$dir/specs" ]]; then
      printf '%s\n' "$dir"
      return 0
    fi
    i=$((i + 1))
  done

  printf '%s\n' "$candidate"
  return 0
}

PROJECT_ROOT="$(resolve_project_root)"
STATE_PATH="${PROJECT_ROOT}/specs/state.json"
VERBOSE=false
FULL_MODE=false
TOUCHED_MILESTONES_CSV=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose)
      VERBOSE=true
      shift
      ;;
    --state)
      STATE_PATH="$2"
      shift 2
      ;;
    --touched-milestones)
      TOUCHED_MILESTONES_CSV="$2"
      shift 2
      ;;
    --full)
      FULL_MODE=true
      shift
      ;;
    --help|-h)
      sed -n '2,111p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ ! -f "$STATE_PATH" ]]; then
  echo "ERROR: state file not found: $STATE_PATH" >&2
  exit 2
fi
if ! jq empty "$STATE_PATH" >/dev/null 2>&1; then
  echo "ERROR: state file is not valid JSON: $STATE_PATH" >&2
  exit 2
fi

# ---------------------------------------------------------------------------
# Default scope / remedy-bearing class filter. REMEDY_BEARING_CLASSES is the one named,
# auditable place this ruling lives: (a)/(c)/(f)/(i) each state an action a reader can take
# directly from the finding text; (g)/(h) are diagnostic (nothing to do but wait) and are
# suppressed by default REGARDLESS of scope. The suppressed set is this array's complement,
# never listed a second time.
# ---------------------------------------------------------------------------
REMEDY_BEARING_CLASSES=(a c f i)

class_is_remedy_bearing() {
  local cls="$1" c
  for c in "${REMEDY_BEARING_CLASSES[@]}"; do
    [[ "$c" == "$cls" ]] && return 0
  done
  return 1
}

# An unknown milestone id in --touched-milestones is refused loudly (exit 2), never silently
# matched against nothing -- the plan's own stated requirement.
declare -A KNOWN_MILESTONE_IDS=()
while IFS= read -r km_id; do
  [[ -z "$km_id" ]] && continue
  KNOWN_MILESTONE_IDS["$km_id"]=1
done < <(jq -r '(.roadmap_milestones // [])[].id // empty' "$STATE_PATH" 2>/dev/null)

declare -A TOUCHED_SET=()
if [[ -n "$TOUCHED_MILESTONES_CSV" ]]; then
  IFS=',' read -ra _touched_ids <<< "$TOUCHED_MILESTONES_CSV"
  for _tid in "${_touched_ids[@]}"; do
    [[ -z "$_tid" ]] && continue
    if [[ -z "${KNOWN_MILESTONE_IDS[$_tid]:-}" ]]; then
      echo "ERROR: unknown milestone id in --touched-milestones: $_tid" >&2
      exit 2
    fi
    TOUCHED_SET["$_tid"]=1
  done
fi

# milestone_in_scope: true under --full unconditionally; false for a finding with no
# determinable milestone (mid=""); otherwise membership in TOUCHED_SET. An absent
# --touched-milestones flag leaves TOUCHED_SET empty, so every milestone-attributed finding is
# out of scope by construction -- "no milestone touched" means the scoped run emits nothing, by
# design, never "every milestone".
milestone_in_scope() {
  local mid="$1"
  $FULL_MODE && return 0
  [[ -z "$mid" ]] && return 1
  [[ -n "${TOUCHED_SET[$mid]:-}" ]] && return 0
  return 1
}

# finding_emit_allowed: the single gate every finding site below calls. --full disables both
# predicates together, byte-for-byte reproducing the pre-change unscoped, all-classes scan.
finding_emit_allowed() {
  local cls="$1" mid="$2"
  $FULL_MODE && return 0
  class_is_remedy_bearing "$cls" || return 1
  milestone_in_scope "$mid" || return 1
  return 0
}

# batch_milestone_id: extracts "M18" from a "milestone M18 batch 1" label, or "" from the flat
# shape's "batch N" label (no milestone attribution -- excluded from scoped mode by construction
# via milestone_in_scope above).
batch_milestone_id() {
  local label="$1"
  if [[ "$label" =~ ^milestone[[:space:]]+([^[:space:]]+)[[:space:]]+batch ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  else
    printf ''
  fi
}

MAX_TASKS=8
SHAPE="$(roadmap_entries_shape "$STATE_PATH")"

# Findings (g)/(h): build_ready_set() reads STATE_FILE (the caller-set variable name
# task-readiness-lib.sh documents) and task_is_ready() below reads the READY_SET it populates.
# shellcheck disable=SC2034  # consumed by build_ready_set() in the sourced task-readiness-lib.sh, not referenced in this file
STATE_FILE="$STATE_PATH"
build_ready_set

# Shared whole-invocation verdict (Decision D5 of the task that added this): an up-front
# preamble, printed before any batch finding, never a twelfth finding class. Reuses
# batch_admission_present_verdict (dry_run hardcoded internally; writes nothing) -- the same
# wrapper orchestrate-predispatch-review.sh and orchestrate-suggest-next-batch.sh call, never a
# second copy of the predicate. No session_id is available to this ad hoc lint (it is not tied
# to any one orchestration session); an empty session identity still evaluates correctly (every
# invocation is treated as a first cycle, which is the right behavior for an on-demand lint). On
# a refusal, states the reason and remedy up front; on an admit carrying a dirty-tree warning,
# renders it; on a clean admit, prints nothing.
lrbp_tasks_json="$(jq -c '[.active_projects[]?.project_number]' "$STATE_PATH" 2>/dev/null)" || lrbp_tasks_json="[]"
lrbp_verdict_out="$(batch_admission_present_verdict "$PROJECT_ROOT" "$(dirname "$STATE_PATH")" "" "$lrbp_tasks_json")"
if [ -n "$lrbp_verdict_out" ]; then
  echo "-- Whole-invocation admission verdict --"
  printf '%s\n' "$lrbp_verdict_out"
  echo ""
fi

# ---------------------------------------------------------------------------
# Authored batches, through the accessor. One entry per batch, index-aligned:
#   BATCH_LABELS[i]  the finding prefix (`milestone ID batch N`, or `batch N` for the flat shape)
#   BATCH_IDS[i]     the batch's task ids as a compact JSON array
# ---------------------------------------------------------------------------
BATCH_LABELS=()
BATCH_IDS=()
while IFS=$'\t' read -r b_label b_ids; do
  [[ -z "$b_label" ]] && continue
  BATCH_LABELS+=("$b_label")
  BATCH_IDS+=("$b_ids")
done < <(roadmap_entries_batches "$STATE_PATH" | jq -r '
  [ (if .milestone == null then "batch \(.ordinal)" else "milestone \(.milestone) batch \(.ordinal)" end),
    ((.task_ids // []) | map(select(type == "number")) | tojson) ] | @tsv')

FINDINGS_TOTAL=0

# ---------------------------------------------------------------------------
# Finding (c): a batch's task-id count exceeds MAX_TASKS.
# ---------------------------------------------------------------------------
for i in "${!BATCH_IDS[@]}"; do
  count="$(jq -n --argjson ids "${BATCH_IDS[$i]}" '$ids | length')"
  if [[ "$count" -gt "$MAX_TASKS" ]]; then
    c_mid="$(batch_milestone_id "${BATCH_LABELS[$i]}")"
    if finding_emit_allowed c "$c_mid"; then
      FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
      echo "[${BATCH_LABELS[$i]}] FINDING (c): batch has $count tasks, exceeds MAX_TASKS=$MAX_TASKS. Any trim must list territory-mandatory groups first so the cut never splits one off the end (see context/patterns/batch-orchestration-guardrails.md's truncation-precedence rule). This lint does not propose a trimmed batch."
    fi
  fi
done

# ---------------------------------------------------------------------------
# Finding (g): zero-ready-member batch (Decision 2a, authored-batch width work). No member of
# the batch satisfies Phase 1's shared readiness predicate (task_is_ready(), sourced above --
# never a second copy), so this batch renders a command that cannot run at suggestion time
# (orchestrate-suggest-next-batch.sh's own Mode A walk would skip it as empty-filtered).
#
# GUARD against a false positive this finding must NOT produce: a batch whose members are ALL
# terminal (done) or absent from active_projects entirely (unresolvable -- validate-state.sh
# Check 13's own territory, not this lint's, per the header's NOT A FINDING HERE note) also has
# zero ready members, but for a completely different, non-defective reason -- it is a done
# batch (the renderer's own bsection() renders it "(done)" with no /orchestrate line at all,
# never a command that "cannot run") or an already-flagged-elsewhere member integrity problem.
# This finding therefore fires ONLY when the batch has at least one OPEN member (present in
# active_projects, non-terminal) that is nonetheless not ready.
# ---------------------------------------------------------------------------
declare -A STATUS_BY_NUM=()
while IFS=$'\t' read -r g_sn g_ss; do
  [[ -z "$g_sn" ]] && continue
  STATUS_BY_NUM["$g_sn"]="$g_ss"
done < <(jq -r '.active_projects[] | [(.project_number|tostring), .status] | @tsv' "$STATE_PATH")

for i in "${!BATCH_IDS[@]}"; do
  g_any_ready=false
  g_any_open=false
  while IFS= read -r g_tid; do
    [[ -z "$g_tid" ]] && continue
    if task_is_ready "$g_tid"; then
      g_any_ready=true
    fi
    g_status="${STATUS_BY_NUM[$g_tid]:-}"
    if [[ -n "$g_status" ]] && ! is_terminal_status "$g_status"; then
      g_any_open=true
    fi
  done < <(jq -r '.[]' <<<"${BATCH_IDS[$i]}")
  if [[ "$g_any_open" == true && "$g_any_ready" == false ]]; then
    g_mid="$(batch_milestone_id "${BATCH_LABELS[$i]}")"
    if finding_emit_allowed g "$g_mid"; then
    FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
    echo "[${BATCH_LABELS[$i]}] FINDING (g): no member of this batch satisfies the readiness predicate (every dependency pending, or every member itself hold/implementing/blocked/partial); this batch renders a command that cannot run. This lint does not propose a replacement batch."
    fi
  fi
done

# ---------------------------------------------------------------------------
# Finding (h): non-dependency-closed batch (Decision 2a). DELIBERATELY NARROWER than finding
# (a)'s REJECTED-BY-DESIGN intra-batch-edge non-finding above: an edge INSIDE this batch is
# still never a finding here either -- this finding fires ONLY when a member's non-terminal
# predecessor is OUT-OF-BATCH and not already covered by a closed milestone's own batches (a
# closed milestone's members are done in substance even if a stale non-terminal status lingers
# in active_projects -- see milestone-maturity-lib.sh's own done-ness rule for the precedent).
# This is the structurally-unrunnable case Decision 2 names: an out-of-batch, non-terminal
# predecessor can never become eligible while this batch alone is dispatched.
# ---------------------------------------------------------------------------
CLOSED_MILESTONE_TASK_IDS_JSON="$(jq -c '
  [ (.roadmap_milestones // [])[] | select((.progress.status // "") == "closed") | (.batches // [])[].task_ids[]? ]
  | unique
' "$STATE_PATH" 2>/dev/null)" || CLOSED_MILESTONE_TASK_IDS_JSON="[]"
[[ -z "$CLOSED_MILESTONE_TASK_IDS_JSON" ]] && CLOSED_MILESTONE_TASK_IDS_JSON="[]"

for i in "${!BATCH_IDS[@]}"; do
  h_hits_json="$(jq -n --argjson ids "${BATCH_IDS[$i]}" --argjson closed "$CLOSED_MILESTONE_TASK_IDS_JSON" \
    --slurpfile state_arr "$STATE_PATH" '
    def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");
    ($state_arr[0].active_projects // []) as $all |
    [ $ids[] as $member
      | ($all[] | select(.project_number == $member) | (.dependencies // [])[])
      | select(. as $d | ($all[] | select(.project_number == $d) | ((.status // "") | is_terminal)) | not)
      | select(IN($ids[]) | not)
      | select(IN($closed[]) | not)
    ] | unique | sort')"
  h_count="$(jq 'length' <<<"$h_hits_json" 2>/dev/null)" || h_count=0
  if [[ "$h_count" -gt 0 ]]; then
    h_mid="$(batch_milestone_id "${BATCH_LABELS[$i]}")"
    if finding_emit_allowed h "$h_mid"; then
      FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
      h_hits_list="$(jq -r 'map(tostring) | join(", ")' <<<"$h_hits_json")"
      echo "[${BATCH_LABELS[$i]}] FINDING (h): batch has a non-terminal predecessor outside this batch, not covered by any closed milestone: $h_hits_list. An intra-batch dependencies[] edge is still never flagged -- only an out-of-batch, non-terminal predecessor is. This lint does not propose a replacement batch."
    fi
  fi
done

# ---------------------------------------------------------------------------
# Finding (i): milestone ordered before a predecessor milestone (Decision 4a). An open milestone
# sits at an earlier array position than another open milestone that is a TRANSITIVE predecessor
# of one of its own batch members. CHECKED, never constrained -- milestone array order stays
# the authoring agent's own judgment; this finding only reports a disagreement with the
# dependency graph, it never reorders anything.
#
# Self-contained transitive closure (dep_closure below): a SEPARATE, independent walk from
# orchestrate-batch-admit.sh's own same-named def (Phase 2 of this same plan) -- both compute
# the same mathematical relation, over different inputs for a different purpose (an admission
# predicate's comparison-set exclusion there; a milestone-ordering fact here), and neither is
# a shared library function today. Carries its own $visited set for the same reason that one
# does: the graph is a DAG by construction, but a malformed store must not hang this lint.
# ---------------------------------------------------------------------------
FINDING_I_JQ='
def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");
def dep_closure($all; $start):
  def expand($frontier; $visited):
    if ($frontier | length) == 0 then $visited
    else
      ($frontier[0]) as $cur |
      if ($visited | index($cur)) != null then
        expand($frontier[1:]; $visited)
      else
        ($visited + [$cur]) as $visited2 |
        (([$all[] | select(.project_number == $cur)] | first).dependencies // []) as $deps |
        expand(($frontier[1:] + $deps); $visited2)
      end
    end;
  (([$all[] | select(.project_number == $start)] | first).dependencies // []) as $start_deps |
  expand($start_deps; []);

($state_arr[0].active_projects // []) as $all |
($state_arr[0].roadmap_milestones // []) as $ms |
[ $ms | to_entries[] | {mid: (.value.id | tostring), pos: .key,
    status: (.value.progress.status // "planned"),
    task_ids: ([(.value.batches // [])[].task_ids[]?] | unique) } ] as $minfo |
( [ $minfo[] | .mid as $mid | .task_ids[] as $t | {key: ($t | tostring), value: $mid} ] | from_entries ) as $task_to_mid |
[ ($minfo | map(select(.status != "closed"))[]) as $m |
  $m.task_ids[] as $member |
  (dep_closure($all; $member)) as $preds |
  $preds[] as $pred |
  ($task_to_mid[$pred | tostring]) as $pred_mid |
  select($pred_mid != null and $pred_mid != $m.mid) |
  ($minfo[] | select(.mid == $pred_mid)) as $pm |
  select($pm.status != "closed") |
  select($pm.pos > $m.pos) |
  {mid: $m.mid, pos: $m.pos, member: $member, pred_mid: $pred_mid, pred_pos: $pm.pos, pred_task: $pred}
] | group_by([.mid, .pred_mid]) | map(.[0])
'
finding_i_results="$(jq -n -c --slurpfile state_arr "$STATE_PATH" "$FINDING_I_JQ" 2>/dev/null)" || finding_i_results=""
if [[ -n "$finding_i_results" && "$finding_i_results" != "[]" ]]; then
  while IFS= read -r i_hit; do
    [[ -z "$i_hit" ]] && continue
    i_mid="$(jq -r '.mid' <<<"$i_hit")"
    i_pred_mid="$(jq -r '.pred_mid' <<<"$i_hit")"
    i_member="$(jq -r '.member' <<<"$i_hit")"
    i_pred_task="$(jq -r '.pred_task' <<<"$i_hit")"
    if finding_emit_allowed i "$i_mid"; then
      FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
      echo "[milestone $i_mid] FINDING (i): sits before milestone $i_pred_mid in array order, but $i_pred_mid is a transitive predecessor of this milestone (member $i_member depends, directly or indirectly, on $i_pred_task in $i_pred_mid). Array order is checked against the dependency graph, never constrained by it; this lint does not reorder anything."
    fi
  done < <(jq -c '.[]' <<<"$finding_i_results")
fi

# ---------------------------------------------------------------------------
# Finding (f): a repository path cited in backticks inside a bounded roadmap string field that
# does not resolve on disk. The scan covers exactly the string fields named in the header --
# the prose roadmap-integration.sh renders -- one "state-path<TAB>text" record per field.
#
# RESOLUTION ROOTS: roadmap prose cites paths relative to several different roots without a
# prefix disambiguating which -- `commands/orchestrate.md` (the deployed .claude/ tree) and
# `core/docs/fork-patterns.md` (a source-store path with the "agent-system/extensions/" prefix
# dropped but the per-extension directory name kept as the candidate's own first segment). A
# candidate is reported ONLY when it resolves under NONE of: PROJECT_ROOT itself;
# PROJECT_ROOT/.claude (the deployed tree, when present); or
# PROJECT_ROOT/agent-system/extensions (the source-store extensions parent, when present).
# ---------------------------------------------------------------------------
skipped_cross_repo=0
skipped_shorthand=0

RESOLUTION_ROOTS=("$PROJECT_ROOT")
[[ -d "${PROJECT_ROOT}/.claude" ]] && RESOLUTION_ROOTS+=("${PROJECT_ROOT}/.claude")
[[ -d "${PROJECT_ROOT}/agent-system/extensions" ]] && RESOLUTION_ROOTS+=("${PROJECT_ROOT}/agent-system/extensions")

candidate_resolves() {
  local cand="$1" root
  for root in "${RESOLUTION_ROOTS[@]}"; do
    [[ -e "${root}/${cand}" ]] && return 0
  done
  return 1
}

# field_path_milestone_id: a finding (f) field_path of the shape "roadmap_milestones[N].field"
# carries the milestone's authored-array INDEX, not its id -- MILESTONE_ID_BY_INDEX maps that
# index to the milestone's own id for scope gating. Every other field_path shape
# (primary_goals[...], active_projects[...].roadmap_annotation, and roadmap_context.* on a store
# that still carries the retired arrays) has no
# milestone to attribute to and returns "" -- excluded from scoped mode by construction via
# milestone_in_scope, shown only under --full.
declare -A MILESTONE_ID_BY_INDEX=()
while IFS=$'\t' read -r mi_idx mi_id; do
  [[ -z "$mi_idx" ]] && continue
  MILESTONE_ID_BY_INDEX["$mi_idx"]="$mi_id"
done < <(jq -r '(.roadmap_milestones // []) | to_entries[] | [(.key|tostring), (.value.id|tostring)] | @tsv' "$STATE_PATH" 2>/dev/null)

field_path_milestone_id() {
  local fp="$1"
  if [[ "$fp" =~ ^roadmap_milestones\[([0-9]+)\] ]]; then
    printf '%s\n' "${MILESTONE_ID_BY_INDEX[${BASH_REMATCH[1]}]:-}"
  else
    printf ''
  fi
}

# shellcheck disable=SC2016  # $-prefixed names below are jq variables, not shell expansions
ROADMAP_FIELDS_JQ='
def rec($p; $v): select(($v | type) == "string" and ($v | length) > 0) | [$p, ($v | gsub("[\t\n\r]"; " "))] | @tsv;
( (.primary_goals // []) | to_entries[] | rec("primary_goals[\(.key)]"; .value) ),
( (.roadmap_milestones // []) | to_entries[] | .key as $i | .value as $m |
  ( rec("roadmap_milestones[\($i)].title"; $m.title),
    rec("roadmap_milestones[\($i)].aim"; $m.aim),
    rec("roadmap_milestones[\($i)].gate"; $m.gate),
    rec("roadmap_milestones[\($i)].progress.note"; $m.progress.note),
    ( ($m.batches // []) | to_entries[] | rec("roadmap_milestones[\($i)].batches[\(.key)].description"; .value.description) ) ) ),
( if has("roadmap_milestones") then empty else
    ( (.roadmap_batches // []) | to_entries[] | rec("roadmap_batches[\(.key)].description"; .value.description) ) end ),
( (.roadmap_context // {}) as $c | ("overview", "rules", "conventions") as $k |
  ( ($c[$k] // []) | to_entries[] | rec("roadmap_context.\($k)[\(.key)]"; .value) ) ),
( (.active_projects // [])[] | rec("active_projects[project_number=\(.project_number)].roadmap_annotation"; .roadmap_annotation) )
'

while IFS=$'\t' read -r field_path line; do
  [[ -z "$field_path" ]] && continue
  # Extract each `...` span in this field.
  rest="$line"
  while [[ "$rest" == *'`'* ]]; do
    rest="${rest#*\`}"
    [[ "$rest" == *'`'* ]] || break
    candidate="${rest%%\`*}"
    rest="${rest#*\`}"
    [[ -z "$candidate" ]] && continue

    # Not a bare-path citation at all: contains whitespace (a shell command or a prose
    # expression) rather than a single path token. Skipped silently -- a structural
    # precondition for "is this candidate shaped like a path".
    [[ "$candidate" == *[[:space:]]* ]] && continue

    # Elision marker: a literal "..." abbreviates a path prefix, never a real citation.
    [[ "$candidate" == *'...'* ]] && continue

    # Guard 1: must carry path structure (at least one '/') to count as a citation at all --
    # a bare backticked basename (ci.yml, MintBound.lean) is prose shorthand, never reported.
    # A candidate that is exactly ONE segment plus a trailing slash (e.g. "lint/", quoting a
    # path SEGMENT name under discussion) carries no more real path structure than a bare
    # basename and is treated identically.
    if [[ "$candidate" != */* ]] || [[ "$candidate" =~ ^[^/]+/$ ]]; then
      skipped_shorthand=$((skipped_shorthand + 1))
      continue
    fi

    # Skip placeholder/glob tokens -- never a concrete citation.
    case "$candidate" in
      *'{'*|*'}'*|*'*'*|*'<'*) continue ;;
    esac

    # Guard 2: a path qualified for another repository (leading ~/ or leading /) is skipped
    # explicitly and counted, never resolved against the local root.
    # shellcheck disable=SC2088  # deliberate literal-tilde case pattern, not an expansion site
    case "$candidate" in
      '~/'*|'/'*)
        skipped_cross_repo=$((skipped_cross_repo + 1))
        continue
        ;;
    esac

    if ! candidate_resolves "$candidate"; then
      f_mid="$(field_path_milestone_id "$field_path")"
      if finding_emit_allowed f "$f_mid"; then
        FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
        echo "[$field_path] FINDING (f): cited path does not resolve: \`$candidate\`"
      fi
    fi
  done
done < <(jq -r "$ROADMAP_FIELDS_JQ" "$STATE_PATH" 2>/dev/null)

if $VERBOSE; then
  echo "INFO: finding (f) skipped $skipped_shorthand bare-basename candidate(s) and $skipped_cross_repo cross-repository candidate(s)." >&2
fi

# ---------------------------------------------------------------------------
# Finding (a): territory under-inclusion — the primary finding. A non-terminal task whose
# declared file_scope overlaps an in-batch task but which is absent from that batch.
#
# REAL OBSERVED FAILURE this finding exists for (recorded here so a reader of just this script
# understands the stakes): a task was REMOVED from an authored batch because it depended on another task already in that batch. That
# reasoning was wrong: /orchestrate performs dependency-aware wave dispatch, so an intra-batch
# dependencies[] edge merely sequences the two tasks into successive waves. The two tasks ALSO
# shared file
# territory (three files under one component's certificate/ directory), which under Rule 1
# (shared file territory is unconditional) makes batching them MANDATORY, not optional. Nothing
# caught either error at authoring time.
#
# This finding splices $FILE_SCOPE_OVERLAP_JQ_DEFS (norm, scopes_overlap_first) into ONE jq -n
# program over the whole cross-product — the same shape orchestrate-batch-admit.sh
# uses — rather than a per-pair scopes_overlap() shell-out. Nothing about the overlap algorithm
# is restated, re-derived, or "improved" locally.
#
# SUPPRESSIONS (by construction, each for its own reason): a terminal candidate (nothing to
# batch); a candidate with an absent/empty file_scope (no evidence of overlap — this script's
# adopted absent-scope posture, see header); the task's own in-batch members (excluded from the
# candidate pool entirely). Deliberately NEVER suppressed: the presence of a dependencies[] edge
# between the candidate and an in-batch task — Rule 1's territory requirement is unconditional,
# and an edge-based suppression would re-admit exactly the reasoning the observed failure used.
#
# The reserved __WHOLE_TREE__ sentinel is inert against real paths under scopes_overlap_first
# (it has no '/' and so satisfies neither the exact-match nor the prefix-containment clause
# against anything other than another literal __WHOLE_TREE__ declarant) — a hit against it is
# the intended same-whole-tree-claim detection signal, not a false positive.
# ---------------------------------------------------------------------------
BATCHES_JSON='[]'
if [[ ${#BATCH_IDS[@]} -gt 0 ]]; then
  BATCHES_JSON="$(printf '%s\n' "${BATCH_IDS[@]}" | jq -c -s '.')"
fi

if [[ "$BATCHES_JSON" != "[]" ]]; then
  FINDING_A_JQ_PROGRAM='
def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");

($state_arr[0].active_projects // []) as $all |
($all | map({key: (.project_number|tostring), value: (.file_scope // [])}) | from_entries) as $scope_by_num |
$batches as $bs |
range(0; ($bs|length)) as $bi |
($bs[$bi]) as $batch_ids |
($all[] | select((.project_number as $pn | ($batch_ids | index($pn))) == null)) as $cand |
select(($cand.status // "") | is_terminal | not) |
select((($cand.file_scope // []) | length) > 0) |
( [ $batch_ids[] as $bnum |
    ($scope_by_num[$bnum|tostring] // []) as $bscope |
    select(($bscope | length) > 0) |
    scopes_overlap_first($cand.file_scope; $bscope) as $ov |
    select($ov != null and $ov != "") |
    {bnum: $bnum, path: $ov}
  ] | sort_by(.bnum)
) as $hits |
select(($hits | length) > 0) |
{run_line_index: $bi, absent: $cand.project_number, hits: $hits}
'
  finding_a_results="$(jq -n -c --argjson batches "$BATCHES_JSON" --slurpfile state_arr "$STATE_PATH" \
    "${FILE_SCOPE_OVERLAP_JQ_DEFS}${FINDING_A_JQ_PROGRAM}" 2>/dev/null)" || finding_a_results=""

  if [[ -n "$finding_a_results" ]]; then
    while IFS= read -r result_line; do
      [[ -z "$result_line" ]] && continue
      run_line_index="$(echo "$result_line" | jq -r '.run_line_index')"
      absent_task="$(echo "$result_line" | jq -r '.absent')"
      first_bnum="$(echo "$result_line" | jq -r '.hits[0].bnum')"
      first_path="$(echo "$result_line" | jq -r '.hits[0].path')"
      batch_label="${BATCH_LABELS[$run_line_index]}"
      a_mid="$(batch_milestone_id "$batch_label")"
      if finding_emit_allowed a "$a_mid"; then
        FINDINGS_TOTAL=$((FINDINGS_TOTAL + 1))
        echo "[$batch_label] FINDING (a): task $absent_task is absent from this batch but its declared file_scope overlaps in-batch task $first_bnum at \`$first_path\`. Rule 1 (shared file territory) is unconditional and does not depend on topic cohesion; an intra-batch dependencies[] edge is never grounds to exclude a task."
        if $VERBOSE; then
          hit_count="$(echo "$result_line" | jq '.hits | length')"
          if [[ "$hit_count" -gt 1 ]]; then
            echo "$result_line" | jq -c '.hits[1:][]' | while IFS= read -r extra_hit; do
              extra_bnum="$(echo "$extra_hit" | jq -r '.bnum')"
              extra_path="$(echo "$extra_hit" | jq -r '.path')"
              echo "  [verbose] also overlaps in-batch task $extra_bnum at \`$extra_path\`"
            done
          fi
        fi
      fi
    done <<< "$finding_a_results"
  fi
fi

echo "---"
if $FULL_MODE; then
  scan_scope_desc="full"
  scan_class_desc="all"
elif [[ -n "$TOUCHED_MILESTONES_CSV" ]]; then
  scan_scope_desc="touched:${TOUCHED_MILESTONES_CSV}"
  scan_class_desc="remedy-bearing"
else
  scan_scope_desc="none"
  scan_class_desc="remedy-bearing"
fi
echo "Scan complete. shape=$SHAPE batches=${#BATCH_IDS[@]} findings=$FINDINGS_TOTAL scope=$scan_scope_desc classes=$scan_class_desc"
exit 0
