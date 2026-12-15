#!/usr/bin/env bash
# check-stranded-research.sh — Non-blocking, always-exit-0 advisory detector for a backlog task
# resting at [RESEARCHED] whose only artifacts are vehicle-only (report/probe) and which names
# no landing target, as that concept is defined exactly once by
# context/standards/task-creation-standard.md (never restated here -- see that file's own "one
# definition, many pointers" principle).
#
# ALWAYS EXITS 0. This is an observation about the backlog, never a failure of any build: it
# must never fail a build, block an admission, gate a commit, or change an exit code any caller
# consumes. Modelled structurally on check-deploy-freshness.sh's always-exit-0 invariant. See
# "PROMOTION TO BLOCKING (explicitly out of scope)" below for the one way this could ever
# change, which this change itself does not do.
#
# ELIGIBILITY (a task is a candidate for the landing-target check below when ALL hold):
#   - its specs/state.json entry has status == "researched"
#   - declared_abandon_on_completion is not true (the Escape Hatch in task-creation-standard.md:
#     the no-durable-output case was declared, not discovered -- never flagged)
#   - it carries at least one artifact of type "report" or "probe"
#   - it carries zero artifacts of any OTHER type (a task that also landed a plan, an
#     implementation, or a summary is not vehicle-only, however its landing_target reads)
#
# LANDING-TARGET CHECK (R1): landing_target lives in the task's own
# specs/{NNN}_{SLUG}/.return-meta.json top-level `landing_target` field -- confirmed NOT
# mirrored into state.json (context/formats/return-metadata-file.md's `landing_target` field
# section; "Multiple Sequential Writers" means the file's current content already reflects the
# latest round for a task currently at rest). A candidate is flagged when:
#   (a) `landing_target` is absent (including an absent/unreadable/malformed .return-meta.json
#       itself, accumulated as a finding rather than aborting the sweep), OR
#   (b) `landing_target.resolved == true` but `target` is empty/absent (a claimed-but-empty
#       target is not actually named), OR
#   (c) `landing_target.resolved == false` (a located obstruction) whose `obstruction` is
#       null/absent, is not an object, or has fewer than the four required parts populated
#       (malformed, not located) -- task-creation-standard.md's Located Obstruction subsection
#       names the four parts (what was sought; which candidates were examined and why rejected;
#       what would resolve it; who/what resolves it) but pins no JSON key names for them, since
#       no producer has emitted the field yet at the time this detector was built. This script
#       therefore tests structurally: the `obstruction` value must be a JSON object with at
#       least four of its own keys holding a non-null, non-empty value. A COMPLETE located
#       obstruction (task-creation-standard.md's own "not a stranding" word choice) is
#       explicitly NOT flagged -- this resolves the one open reading question the literal
#       "resolved: false also names no landing target" phrasing would otherwise raise.
#   `declared_abandon_on_completion` is already excluded upstream at the eligibility step, so a
#   task honoring that escape hatch never reaches this check at all.
#
# ARCHIVAL-LOSS PHRASING IS REPOSITORY-CONDITIONAL, NEVER UNCONDITIONAL: whether archiving a
# flagged task actually removes its vehicle artifacts from version control depends on whether
# THIS repository's specs/archive/ is gitignored (checked live via `git check-ignore`) -- a
# repository whose specs/archive/ is tracked loses nothing on archival; only a gitignored
# specs/archive/ does. Human-mode output names this condition explicitly rather than asserting
# the loss as if it always happens.
#
# PROMOTION TO BLOCKING (explicitly out of scope): this change ships the check advisory-only, by
# design, and promotion to a blocking gate is NOT part of it. A future record could promote once
# (a) a producer gap closes -- no research-agent definition yet emits `landing_target`, so a
# fresh run of this very check flags nearly the whole live [RESEARCHED] population; that gap is
# a separate, not-yet-scoped follow-up, not a defect in this check (see the next paragraph) --
# and (b) a default-mode sweep over the live backlog shows zero findings. Neither condition is
# evaluated or acted on by this script; it is recorded here only so a future reader has the
# criterion rather than inventing one.
#
# WHY A LARGE FLAG COUNT ON THE FIRST RUN IS A FINDING ABOUT THE BACKLOG, NOT A DEFECT IN THIS
# CHECK: as of this script's own authoring, no research-agent definition has been updated to
# actually emit `landing_target` in its return metadata, so this check's first real run over the
# live backlog is expected to flag nearly every task resting at [RESEARCHED] -- that gap is
# outside this change's own file scope (no agent-definition file is in it) and is named here so
# a high count is read correctly.
#
# Usage:
#   check-stranded-research.sh [--root PATH] [--json] [-h|--help]
#
# Options:
#   --root PATH   Directory to assess. Default: the current git work tree's root
#                 (`git rev-parse --show-toplevel`), falling back to the current working
#                 directory when not inside a git work tree. Fixtures/tests should always pass
#                 --root explicitly.
#   --json        Emit the machine-readable object below instead of human-readable prose.
#                 Sole intended consumer: assess-repo-health.sh, which merges this object's two
#                 keys into its own emitted repository_health object.
#   -h, --help    Print this usage block and exit 0.
#
# --json output (stdout): one JSON object with exactly these keys:
#   stranded_research_count   integer, always measured (0 when none, including when
#                             specs/state.json is absent -- the mktemp -d fixture-tree case
#                             assess-repo-health.sh's own suite already exercises).
#   stranded_research_tasks   array of {project_number, project_name, vehicle_artifact_paths},
#                             empty in the healthy case. `vehicle_artifact_paths` lists the
#                             concrete report/probe paths archival would discard for that task.
#
# Human-mode output (default, stdout): a count line plus one block per flagged task naming it by
# number and name, its concrete vehicle artifact paths, and the repository-conditional
# archival-loss phrasing above; a zero-count line when nothing is flagged. Never written to
# stderr -- this is a report, not a diagnostic.
#
# Exit codes: ALWAYS 0, per the advisory contract stated at the top of this header. A missing
# jq, a missing/unreadable specs/state.json, or an unparseable .return-meta.json all degrade to
# "nothing measurable here" rather than a non-zero exit.

set -uo pipefail  # deliberately NOT -e: every step degrades to a silent skip, never an abort

usage() {
  sed -n '2,70p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

ROOT=""
JSON_MODE=false

while [ $# -gt 0 ]; do
  case "$1" in
    --root)
      ROOT="${2:-}"
      shift 2
      ;;
    --json)
      JSON_MODE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1 (continuing with defaults -- this check never fails on a usage error)" >&2
      shift
      ;;
  esac
done

emit_empty() {
  if [ "$JSON_MODE" = true ]; then
    jq -n '{stranded_research_count: 0, stranded_research_tasks: []}'
  else
    echo "check-stranded-research.sh: 0 stranded research task(s) found (advisory only; never blocking)."
  fi
  exit 0
}

if ! command -v jq >/dev/null 2>&1; then
  echo "WARNING: jq not found on PATH -- cannot measure; reporting 0 (not a failure, this check never exits non-zero)" >&2
  emit_empty
fi

# ── Resolve --root ───────────────────────────────────────────────────────────────────────────
if [ -z "$ROOT" ]; then
  git_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  ROOT="${git_root:-$(pwd)}"
fi

if [ ! -d "$ROOT" ]; then
  echo "WARNING: --root path does not exist: $ROOT -- reporting 0" >&2
  emit_empty
fi
ROOT="$(cd "$ROOT" && pwd)"

STATE_FILE="$ROOT/specs/state.json"

if [ ! -f "$STATE_FILE" ] || [ ! -r "$STATE_FILE" ]; then
  # Degenerate case a mktemp -d fixture tree (no specs/state.json at all) hits by construction --
  # the same case assess-repo-health.sh's own fixtures exercise for build_errors. Report 0/[].
  emit_empty
fi

if ! jq empty "$STATE_FILE" >/dev/null 2>&1; then
  echo "WARNING: $STATE_FILE is not valid JSON -- reporting 0" >&2
  emit_empty
fi

# ── Pass 1: eligibility, derived entirely from specs/state.json ────────────────────────────────
# Vehicle-only: at least one artifact of type report/probe, and zero of any other type.
CANDIDATES_JSON="$(jq -c '
  [ .active_projects[]?
    | select(.status == "researched")
    | select((.declared_abandon_on_completion // false) != true)
    | . as $t
    | ($t.artifacts // []) as $arts
    | select(($arts | length) > 0)
    | select(($arts | map(select(.type != "report" and .type != "probe")) | length) == 0)
    | {
        project_number: $t.project_number,
        project_name: $t.project_name,
        vehicle_artifact_paths: [ $arts[] | select(.type == "report" or .type == "probe") | .path ]
      }
  ]
' "$STATE_FILE" 2>/dev/null)"
[ -n "$CANDIDATES_JSON" ] || CANDIDATES_JSON="[]"

# ── Pass 2: landing-target check, read from each candidate's own .return-meta.json ─────────────
# jq filter shared by every candidate: resolves to boolean `true` (flagged/stranded) or `false`
# (has a named target, or a complete located obstruction -- R1).
LT_FILTER='
  def obstruction_complete:
    (. != null) and (type == "object")
    and ((to_entries | map(select(.value != null and ((.value | type != "string") or (.value | length > 0)))) | length) >= 4);
  (.landing_target // null) as $lt
  | if $lt == null then true
    elif ($lt.resolved == true) then
      (($lt.target // "") | tostring | length) == 0
    elif ($lt.resolved == false) then
      (($lt.obstruction // null) | obstruction_complete | not)
    else
      true
    end
'

STRANDED_TASKS_JSON="[]"
STRANDED_COUNT=0

while IFS= read -r -d '' candidate; do
  [ -n "$candidate" ] || continue
  proj_num="$(echo "$candidate" | jq -r '.project_number')"
  proj_name="$(echo "$candidate" | jq -r '.project_name')"
  padded_num="$(printf '%03d' "$proj_num" 2>/dev/null)" || padded_num=""
  [ -n "$padded_num" ] || continue
  return_meta_path="$ROOT/specs/${padded_num}_${proj_name}/.return-meta.json"

  flagged=false
  if [ ! -f "$return_meta_path" ] || [ ! -r "$return_meta_path" ]; then
    # Absent or unreadable .return-meta.json -- accumulated as a finding (it cannot assert a
    # landing_target), never aborting the sweep.
    flagged=true
  elif ! jq empty "$return_meta_path" >/dev/null 2>&1; then
    # Malformed JSON -- same treatment: accumulated as a finding, not an abort.
    flagged=true
  else
    if jq -e "$LT_FILTER" "$return_meta_path" >/dev/null 2>&1; then
      flagged=true
    fi
  fi

  if [ "$flagged" = true ]; then
    STRANDED_TASKS_JSON="$(jq -c --argjson entry "$candidate" '. + [$entry]' <<<"$STRANDED_TASKS_JSON")"
    STRANDED_COUNT=$((STRANDED_COUNT + 1))
  fi
done < <(jq -c '.[]' <<<"$CANDIDATES_JSON" | tr '\n' '\0')

# ── Output ───────────────────────────────────────────────────────────────────────────────────
if [ "$JSON_MODE" = true ]; then
  jq -n \
    --argjson count "$STRANDED_COUNT" \
    --argjson tasks "$STRANDED_TASKS_JSON" \
    '{stranded_research_count: $count, stranded_research_tasks: $tasks}'
  exit 0
fi

if [ "$STRANDED_COUNT" -eq 0 ]; then
  echo "check-stranded-research.sh: 0 stranded research task(s) found (advisory only; never blocking)."
  exit 0
fi

# Repository-conditional archival-loss phrasing, computed live -- never asserted unconditionally.
archive_loss_phrase="archival-loss status could not be determined for this root (not a git work tree)"
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$ROOT" check-ignore -q -- "specs/archive" 2>/dev/null; then
    archive_loss_phrase="this repository's specs/archive/ IS gitignored -- archiving this task WOULD remove the paths below from version control"
  else
    archive_loss_phrase="this repository's specs/archive/ is NOT gitignored -- archiving this task moves these paths but does NOT remove them from version control here"
  fi
fi

echo "check-stranded-research.sh: $STRANDED_COUNT stranded research task(s) found (advisory only; never blocking -- see R4/R5 in this script's own header)."
echo ""
echo "$archive_loss_phrase."
echo ""

jq -c '.[]' <<<"$STRANDED_TASKS_JSON" | while IFS= read -r entry; do
  num="$(echo "$entry" | jq -r '.project_number')"
  name="$(echo "$entry" | jq -r '.project_name')"
  paths="$(echo "$entry" | jq -r '.vehicle_artifact_paths[]' 2>/dev/null)"
  echo "Project $num ($name): resting at [RESEARCHED] with no usable landing target."
  if [ -n "$paths" ]; then
    while IFS= read -r p; do
      echo "    - $p"
    done <<<"$paths"
  fi
  echo ""
done

echo "Likely cause (R5): no research-agent definition yet emits the landing_target field this check expects -- a high count here is a finding about that producer gap, not a defect in this check. Promotion to a blocking check is explicitly out of scope (R4)."

exit 0
