#!/usr/bin/env bash
# validate-return-meta.sh - Validate .return-meta.json artifacts-shape files
#
# The missing sibling of validate-handoff.sh (which validates .orchestrator-handoff.json): this
# script validates a `.return-meta.json` file's structure, with particular emphasis on the
# `artifacts` array shape. Per the strict-contract-plus-normalizing-chokepoint decision recorded
# in context/formats/return-metadata-file.md's `### artifacts (required)` section: this validator
# is STRICT. A bare-string artifacts array element is a FAIL here, never silently accepted --
# normalization-with-recovery happens only at the separate consumer chokepoint
# (skill_read_metadata in scripts/skill-base.sh), not here.
#
# Contract reference: context/formats/return-metadata-file.md (the normative schema) and
# context/contracts/return-meta-artifacts-template.md (the canonical copyable artifacts template
# and path-segment type-inference table).
#
# Usage: validate-return-meta.sh <return-meta-file-path> [--fix] [--help]
#
# Exit codes:
#   0 - Valid (required fields present, artifacts correctly shaped)
#   1 - Invalid (JSON parse failure, bare-string artifacts element, or other critical failure)
#   3 - File not found

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# ─── Root resolution (matches lint-agent-contracts.sh's git-rev-parse-first approach) ──────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="${REPO_ROOT:-}"
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
fi
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi

# ─── Shared inference/normalization library (deploy-tree-first / source-store-fallback) ────────
LIB_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/return-meta-artifacts-lib.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/return-meta-artifacts-lib.sh"
)
LIB_FILE=""
for _candidate in "${LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    LIB_FILE="$_candidate"
    break
  fi
done
if [[ -z "$LIB_FILE" ]]; then
  echo "Error: shared library return-meta-artifacts-lib.sh not found at any of:" >&2
  for _candidate in "${LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$LIB_FILE"

# ─── Shared status vocabulary library (deploy-tree-first / source-store-fallback) ──────────────
# Never scripts/lib/status-vocabulary.sh -- that is the unrelated 13-value TASK-LEVEL enum and
# legitimately contains "completed". See return-meta-status-vocabulary.sh's own header for the
# full trap explanation.
STATUS_LIB_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/return-meta-status-vocabulary.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh"
)
STATUS_LIB_FILE=""
for _candidate in "${STATUS_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    STATUS_LIB_FILE="$_candidate"
    break
  fi
done
if [[ -z "$STATUS_LIB_FILE" ]]; then
  echo "Error: shared library return-meta-status-vocabulary.sh not found at any of:" >&2
  for _candidate in "${STATUS_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$STATUS_LIB_FILE"

# ─── Shared route-verdict vocabulary library (deploy-tree-first / source-store-fallback) ───────
# "route verdict" is the fourth, distinct sense of "verdict" in this codebase -- see
# route-verdict-vocabulary.sh's own header. Never hardcode either closed set here.
ROUTE_VERDICT_LIB_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/route-verdict-vocabulary.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh"
)
ROUTE_VERDICT_LIB_FILE=""
for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    ROUTE_VERDICT_LIB_FILE="$_candidate"
    break
  fi
done
if [[ -z "$ROUTE_VERDICT_LIB_FILE" ]]; then
  echo "Error: shared library route-verdict-vocabulary.sh not found at any of:" >&2
  for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$ROUTE_VERDICT_LIB_FILE"

# ─── Argument parsing ───────────────────────────────────────────────────────────────────────────
META_FILE=""
FIX_MODE=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --fix)
      FIX_MODE=true
      shift
      ;;
    --help|-h)
      echo "Usage: validate-return-meta.sh <return-meta-file-path> [--fix]"
      echo ""
      echo "Validates a .return-meta.json file against context/formats/return-metadata-file.md."
      echo ""
      echo "Validation rules:"
      echo "  - JSON must be parsable."
      echo "  - status must be drawn from the two-tier vocabulary: the canonical 8 (in_progress |"
      echo "    researched | planned | implemented | needs_research | partial | failed | blocked)"
      echo "    OR a value an extension has registered in its own manifest.json under"
      echo "    return_meta_terminal_statuses (e.g. description_updated, converted, consulted,"
      echo "    assembled). 'completed' is rejected explicitly and unconditionally, regardless of"
      echo "    any registration."
      echo "  - artifacts must be present and be a JSON array."
      echo "  - Every element must be an OBJECT carrying non-empty type, path, and summary. A"
      echo "    bare string element is a FAIL naming the offending index and the exact repair."
      echo "  - type must be one of: report | plan | summary | implementation | handoff."
      echo "  - Each path must resolve on disk (relative to the repo root); a non-resolving path"
      echo "    is a FAIL."
      echo "  - Empty artifacts is legal for in_progress/partial/failed/blocked; required"
      echo "    non-empty for researched/planned/implemented."
      echo "  - metadata.session_id, metadata.agent_type, metadata.delegation_depth, and"
      echo "    metadata.delegation_path must be present."
      echo "  - partial_progress, when present and non-null, must be a JSON object with"
      echo "    non-empty stage and details."
      echo "  - partial_progress must be absent unless status is in_progress or partial."
      echo "  - next, when present, must be an object {verdict, rationale, evidence[], condition?}."
      echo "    verdict must be a member of the set matching metadata.delegation_path[1]"
      echo "    ('research' or 'plan'); rationale must be non-empty; evidence must be an array;"
      echo "    condition is required iff verdict is hold_until, shape-validated against the"
      echo "    five closed hold_until condition kinds. Absent is a pass (no verdict proposed)."
      echo "  - next is REQUIRED (not merely shape-validated) when metadata.delegation_path[1]"
      echo "    is 'research' and status is 'researched' -- a completed research round with no"
      echo "    next is a FAIL. Not gated for any other status or phase."
      echo ""
      echo "--fix: opt-in only, never implicit. Promotes bare-string artifacts elements to the"
      echo "  object shape via the shared inference library, writes atomically (temp file plus"
      echo "  rename), and prints a per-element diff of what changed. Refuses on unparseable"
      echo "  JSON."
      echo ""
      echo "Exit codes: 0 = valid, 1 = invalid, 3 = file not found"
      exit 0
      ;;
    *)
      META_FILE="$1"
      shift
      ;;
  esac
done

if [[ -z "$META_FILE" ]]; then
  echo "Usage: validate-return-meta.sh <return-meta-file-path> [--fix]"
  exit 1
fi

if [[ ! -f "$META_FILE" ]]; then
  echo -e "${RED}[FAIL]${NC} File not found: $META_FILE"
  exit 3
fi

PASSED=0
FAILED=0
WARNINGS=0

log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASSED=$((PASSED + 1)); }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; FAILED=$((FAILED + 1)); }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; WARNINGS=$((WARNINGS + 1)); }

echo "Validating return-meta: $META_FILE"
echo ""

# ─── --fix mode: promote bare strings before validating, atomically, opt-in only ───────────────
if [[ "$FIX_MODE" == "true" ]]; then
  if ! jq empty "$META_FILE" 2>/dev/null; then
    echo -e "${RED}[FAIL]${NC} --fix refuses: unparseable JSON in $META_FILE"
    exit 1
  fi
  artifacts_raw=$(jq -c '.artifacts // []' "$META_FILE")
  bare_count=$(echo "$artifacts_raw" | jq '[.[] | select(type == "string")] | length')
  if [[ "$bare_count" -gt 0 ]]; then
    echo "--fix: found $bare_count bare-string artifacts element(s), repairing..."
    normalized=$(normalize_artifacts_array "$artifacts_raw")
    tmp_file="$(mktemp "${META_FILE}.XXXXXX")"
    jq --argjson newartifacts "$normalized" '.artifacts = $newartifacts' "$META_FILE" > "$tmp_file"
    # Per-element diff report
    len=$(echo "$artifacts_raw" | jq 'length')
    for ((i = 0; i < len; i++)); do
      before=$(echo "$artifacts_raw" | jq -c ".[$i]")
      after=$(echo "$normalized" | jq -c ".[$i]")
      if [[ "$before" != "$after" ]]; then
        echo "  [$i] BEFORE: $before"
        echo "  [$i] AFTER:  $after"
      fi
    done
    mv "$tmp_file" "$META_FILE"
    echo -e "${GREEN}--fix applied.${NC} Re-validating..."
    echo ""
  else
    echo "--fix: no bare-string artifacts elements found; nothing to repair."
    echo ""
  fi
fi

# ─── Check 1: JSON parsability ──────────────────────────────────────────────────────────────────
if jq empty "$META_FILE" 2>/dev/null; then
  log_pass "JSON is valid and parsable"
else
  echo -e "${RED}[FAIL]${NC} Invalid JSON: $(jq empty "$META_FILE" 2>&1)"
  echo ""
  echo "VALIDATION FAILED (invalid JSON)"
  exit 1
fi

status=$(jq -r '.status // ""' "$META_FILE")

# ─── Check 2: status value validation ───────────────────────────────────────────────────────────
# Normative vocabulary per context/formats/return-metadata-file.md's status table, sourced from
# lib/return-meta-status-vocabulary.sh -- never hardcoded here, so this validator, the recovery
# arm, and lint-agent-contracts.sh's Check E all read one definition. Two-tier union: accepts the
# canonical 8 OR a value a manifest.json has declared under `return_meta_terminal_statuses`
# (is_return_meta_terminal_status), NOT the canonical-only is_return_meta_status -- that is the
# whole point of the registry: a legitimate extension-local terminal outcome
# (description_updated/converted/consulted/assembled/...) is not a lifecycle-phase name and so is
# never added to the canonical array itself. The forbidden-value branch below runs strictly ahead
# of this union and is unconditional: "completed" is rejected regardless of any registration
# (D5's validator-side barrier, independent of the registry reader's own drop).
if is_return_meta_terminal_status "$status"; then
  status_valid=true
else
  status_valid=false
fi
if [[ "$status" == "$RETURN_META_FORBIDDEN_STATUS" ]]; then
  log_fail "$RETURN_META_FORBIDDEN_STATUS_MESSAGE"
elif [[ "$status_valid" == "true" ]]; then
  log_pass "status value is valid: $status"
else
  log_fail "status value invalid: '$status' (expected one of the canonical values: ${RETURN_META_STATUS_VALUES[*]}; or a value registered by an extension's manifest.json under return_meta_terminal_statuses -- to add a new one, declare it there rather than widening this script)"
fi

# ─── Check 3: artifacts is present and is a JSON array ─────────────────────────────────────────
artifacts_is_array=$(jq -r 'if has("artifacts") and (.artifacts | type) == "array" then "true" else "false" end' "$META_FILE")
if [[ "$artifacts_is_array" != "true" ]]; then
  log_fail "Required field missing or not an array: artifacts"
else
  artifacts_count=$(jq -r '.artifacts | length' "$META_FILE")
  case "$status" in
    researched|planned|implemented)
      if [[ "$artifacts_count" -gt 0 ]]; then
        log_pass "artifacts present ($artifacts_count entry(s), non-empty required for status='$status')"
      else
        log_fail "artifacts must be non-empty when status is researched/planned/implemented (found empty array for status='$status')"
      fi
      ;;
    *)
      log_pass "artifacts present ($artifacts_count entry(s); empty is legal for status='$status')"
      ;;
  esac

  # ─── Check 4: each artifacts element is a correctly-shaped object ────────────────────────────
  valid_types=("report" "plan" "summary" "implementation" "handoff")
  for ((idx = 0; idx < artifacts_count; idx++)); do
    el_type_kind=$(jq -r ".artifacts[$idx] | type" "$META_FILE")
    if [[ "$el_type_kind" == "string" ]]; then
      bare_val=$(jq -r ".artifacts[$idx]" "$META_FILE")
      log_fail "artifacts[$idx] is a bare string ('$bare_val'), not an object -- repair: {\"type\": \"<inferred-from-path-segment>\", \"path\": \"$bare_val\", \"summary\": \"<one-sentence description>\"} (run with --fix to apply this repair automatically)"
      continue
    fi
    if [[ "$el_type_kind" != "object" ]]; then
      log_fail "artifacts[$idx] is a $el_type_kind, not an object"
      continue
    fi

    el_type=$(jq -r ".artifacts[$idx].type // \"\"" "$META_FILE")
    el_path=$(jq -r ".artifacts[$idx].path // \"\"" "$META_FILE")
    el_summary=$(jq -r ".artifacts[$idx].summary // \"\"" "$META_FILE")

    el_ok=true
    if [[ -z "$el_type" ]]; then
      log_fail "artifacts[$idx].type is missing or empty"
      el_ok=false
    fi
    if [[ -z "$el_path" ]]; then
      log_fail "artifacts[$idx].path is missing or empty"
      el_ok=false
    fi
    if [[ -z "$el_summary" ]]; then
      log_fail "artifacts[$idx].summary is missing or empty"
      el_ok=false
    fi

    if [[ -n "$el_type" ]]; then
      type_valid=false
      for vt in "${valid_types[@]}"; do
        if [[ "$el_type" == "$vt" ]]; then
          type_valid=true
          break
        fi
      done
      if [[ "$type_valid" != "true" ]]; then
        log_fail "artifacts[$idx].type='$el_type' is not one of: ${valid_types[*]}"
        el_ok=false
      fi
    fi

    if [[ -n "$el_path" ]]; then
      if [[ ! -e "$REPO_ROOT/$el_path" ]] && [[ ! -e "$el_path" ]]; then
        log_fail "artifacts[$idx].path='$el_path' does not resolve on disk"
        el_ok=false
      fi
    fi

    if [[ "$el_ok" == "true" ]]; then
      log_pass "artifacts[$idx] is correctly shaped (type='$el_type', path='$el_path')"
    fi
  done
fi

# ─── Check 5: metadata required sub-fields ─────────────────────────────────────────────────────
for field in session_id agent_type delegation_depth delegation_path; do
  value=$(jq -r ".metadata.${field} // \"__MISSING__\"" "$META_FILE")
  if [[ "$value" == "__MISSING__" ]] || [[ "$value" == "null" ]]; then
    log_fail "Required field missing: metadata.${field}"
  else
    log_pass "Required field present: metadata.${field}"
  fi
done

# ─── Check 6: partial_progress type and conditional presence ───────────────────────────────────
# Per context/formats/return-metadata-file.md, partial_progress is an OBJECT (required `stage`,
# `details`) present ONLY when status is in_progress or partial. The motivating regression: a
# bare STRING partial_progress alongside status="researched" crashed a downstream unguarded jq
# read (scripts/orchestrate-recover-outcome.sh) -- two violations in one field (wrong type, and
# present under a disallowed status). Both rules below use log_fail (never log_warn): the
# validator's own exit-code contract stays STRICT here; only the postflight CALL SITE downgrades
# this to a warning (see orchestrate-cycle-postflight.sh's warn-only probe).
#
# --fix is deliberately NOT extended to repair this field: a bare-string partial_progress has no
# unambiguous object-shaped repair (its stage/details split cannot be inferred from free prose),
# unlike the bare-string artifacts case above, which has a mechanical path-segment inference.
partial_progress_present=$(jq -r 'has("partial_progress") and (.partial_progress != null)' "$META_FILE")
if [[ "$partial_progress_present" == "true" ]]; then
  pp_type=$(jq -r '.partial_progress | type' "$META_FILE")
  pp_ok=true
  if [[ "$pp_type" != "object" ]]; then
    log_fail "partial_progress is a $pp_type, not an object (required shape: {\"stage\": \"...\", \"details\": \"...\"})"
    pp_ok=false
  else
    pp_stage=$(jq -r '.partial_progress.stage // ""' "$META_FILE")
    pp_details=$(jq -r '.partial_progress.details // ""' "$META_FILE")
    if [[ -z "$pp_stage" ]]; then
      log_fail "partial_progress.stage is missing or empty"
      pp_ok=false
    fi
    if [[ -z "$pp_details" ]]; then
      log_fail "partial_progress.details is missing or empty"
      pp_ok=false
    fi
  fi

  if [[ "$status" != "in_progress" ]] && [[ "$status" != "partial" ]]; then
    log_fail "partial_progress is present but status='$status' -- it must be absent unless status is in_progress or partial (repair: remove partial_progress, or correct status to in_progress/partial)"
    pp_ok=false
  fi

  if [[ "$pp_ok" == "true" ]]; then
    log_pass "partial_progress is a well-formed object under a permitted status ('$status')"
  fi
else
  log_pass "partial_progress is absent (not required for status='$status')"
fi

# ─── Check 7: next (route verdict) presence-guarded shape and wrong-set check ───────────────────
# Per context/formats/return-metadata-file.md's `### next (optional)` section and
# context/contracts/route-verdict.md: `next` is absent by default (a pass, changing nothing).
# When present it must be an object whose `verdict` is a member of the set matching the
# dispatch's own phase (metadata.delegation_path[1] -- the only phase signal this validator has,
# since it takes only a file path argument), whose `rationale` is a non-empty string, whose
# `evidence` is an array, and which carries a well-formed `condition` when and only when
# `verdict` is `hold_until`. Every membership test below sources route-verdict-vocabulary.sh;
# neither set is hardcoded here.
#
# Phase-normalization note: a raw delegation_path[1] of "revise" (reviser-agent's documented
# value) is normalized to the plan-round phase "plan" before the wrong-set test below, rather
# than being treated as its own phase or rejected outright. This aligns Check 7 with two
# existing consumers that already treat a revise round as a plan round:
# `update-task-status.sh`'s `ROUTE_VERDICT_PHASE` derivation, and `command-gate-out.sh`'s own
# `revise -> plan` target_status mapping. The raw literal "revise" itself is never changed here
# or anywhere else -- it is independently load-bearing in `command-gate-in.sh`,
# `command-gate-out.sh`, `skill-base.sh`, and `skills/skill-reviser/SKILL.md`.
next_present=$(jq -r 'has("next") and (.next != null)' "$META_FILE")
if [[ "$next_present" == "true" ]]; then
  next_type=$(jq -r '.next | type' "$META_FILE")
  next_ok=true
  if [[ "$next_type" != "object" ]]; then
    log_fail "next is a $next_type, not an object (required shape: {verdict, rationale, evidence[], condition?})"
    next_ok=false
  else
    next_verdict=$(jq -r '.next.verdict // ""' "$META_FILE")
    next_rationale=$(jq -r '.next.rationale // ""' "$META_FILE")
    next_evidence_type=$(jq -r '(.next.evidence // null) | type' "$META_FILE")
    dispatch_phase_raw=$(jq -r '.metadata.delegation_path[1] // ""' "$META_FILE")
    if [[ "$dispatch_phase_raw" == "revise" ]]; then
      dispatch_phase="plan"
    else
      dispatch_phase="$dispatch_phase_raw"
    fi

    if [[ -z "$next_verdict" ]]; then
      log_fail "next.verdict is missing or empty"
      next_ok=false
    elif [[ "$dispatch_phase" != "research" ]] && [[ "$dispatch_phase" != "plan" ]]; then
      log_fail "next is present but metadata.delegation_path[1] ('$dispatch_phase_raw') is none of 'research', 'plan', or 'revise' -- next may only be carried by a research-round or plan-round (including a revise round) return"
      next_ok=false
    elif ! is_route_verdict_value_for_phase "$dispatch_phase" "$next_verdict"; then
      log_fail "next.verdict '$next_verdict' is not a member of the $dispatch_phase-round verdict set (wrong-set rule; see context/contracts/route-verdict.md)"
      next_ok=false
    fi

    if [[ -z "$next_rationale" ]]; then
      log_fail "next.rationale is missing or empty"
      next_ok=false
    fi

    if [[ "$next_evidence_type" != "array" ]]; then
      log_fail "next.evidence is a $next_evidence_type, not an array (must be present, may be empty)"
      next_ok=false
    fi

    if [[ "$next_verdict" == "hold_until" ]]; then
      next_condition_json=$(jq -c '.next.condition // null' "$META_FILE")
      if [[ "$next_condition_json" == "null" ]]; then
        log_fail "next.verdict is 'hold_until' but next.condition is missing -- hold_until requires a condition"
        next_ok=false
      elif ! route_verdict_hold_condition_shape_ok "$next_condition_json"; then
        log_fail "next.condition is malformed for a hold_until verdict: $next_condition_json"
        next_ok=false
      fi
    else
      next_condition_present=$(jq -r '(.next.condition // null) != null' "$META_FILE" 2>/dev/null || echo "false")
      if [[ "$next_condition_present" == "true" ]]; then
        log_fail "next.condition is present but next.verdict is '$next_verdict', not 'hold_until' -- condition is only permitted on a hold_until verdict"
        next_ok=false
      fi
    fi

    # question: permitted only when verdict is probe (documented-optional, never required --
    # see context/contracts/route-verdict.md's "The probe question field" subsection). Mirrors
    # condition's permitted-only-on check above; question's own absence is never a failure.
    # (Reads $META_FILE directly, not a piped .next sub-extraction: a double-jq pipe here would
    # redundantly re-apply the .next prefix to already-.next-scoped JSON and always evaluate
    # false -- the bug this fix corrects alongside the equivalent pre-existing `condition` line
    # above.)
    next_question_present=$(jq -r '(.next.question // null) != null' "$META_FILE" 2>/dev/null || echo "false")
    if [[ "$next_question_present" == "true" ]] && [[ "$next_verdict" != "probe" ]]; then
      log_fail "next.question is present but next.verdict is '$next_verdict', not 'probe' -- question is only permitted on a probe verdict"
      next_ok=false
    fi

    # children: permitted only when verdict is divide (documented-optional -- see
    # context/contracts/route-verdict.md's "The divide children field" subsection). When
    # present on a divide verdict, shape-validated via route_verdict_children_shape_ok.
    next_children_present=$(jq -r '(.next.children // null) != null' "$META_FILE" 2>/dev/null || echo "false")
    if [[ "$next_children_present" == "true" ]]; then
      if [[ "$next_verdict" != "divide" ]]; then
        log_fail "next.children is present but next.verdict is '$next_verdict', not 'divide' -- children is only permitted on a divide verdict"
        next_ok=false
      else
        next_children_json=$(jq -c '.next.children' "$META_FILE")
        if ! route_verdict_children_shape_ok "$next_children_json"; then
          log_fail "next.children is malformed for a divide verdict: $next_children_json"
          next_ok=false
        fi
      fi
    fi
  fi

  if [[ "$next_ok" == "true" ]]; then
    log_pass "next is a well-formed route verdict ('$next_verdict') for phase '$dispatch_phase'"
  fi
else
  log_pass "next is absent (no route verdict proposed)"
fi

# ─── Check 8: next (route verdict) PRESENCE REQUIRED on a completed research round ──────────────
# This is a deliberately SEPARATE check from Check 7 above, not an extension of it. Check 7 is
# presence-GUARDED shape validation (context/contracts/route-verdict.md's contract, shared with
# validate-handoff.sh's mirrored Check 3c): it says nothing about whether next must be present at
# all. Presence REQUIREMENT is a different rule with a different gate -- keeping it a separate
# check leaves this new FAIL line independently greppable (by a future orchestrator-side
# consumer) from both Check 6's partial_progress-scoped lines and Check 7's shape lines, without
# disturbing either.
#
# Gate: log_fail when BOTH conditions hold -- metadata.delegation_path[1] is exactly "research"
# AND status is exactly "researched" -- and next is absent or null. Every other combination logs
# a pass, including every non-"researched" status for a research-phase dispatch: a `partial`
# (context-exhaustion handoff), `in_progress`, or `failed` return has no COMPLETED round to
# attach a verdict to, so none of those is gated here -- there is nothing yet to route.
#
# The two deck/slides research agents (founder/agents/deck-research-agent.md,
# present/agents/slides-research-agent.md) are structurally outside this gate: their own
# documented delegation_path[1] is "deck"/"slides", never "research", so this check never fires
# for either regardless of whether they ever emit next -- and if either did emit one anyway, it
# would already be rejected by Check 7's wrong-phase rule above, independently of this check.
# See context/contracts/research-route-rubric.md's "Scope and Recorded Exclusions" section.
check8_phase=$(jq -r '.metadata.delegation_path[1] // ""' "$META_FILE")
check8_next_present=$(jq -r 'has("next") and (.next != null)' "$META_FILE")
if [[ "$check8_phase" == "research" ]] && [[ "$status" == "researched" ]] && [[ "$check8_next_present" != "true" ]]; then
  log_fail "next is required on a completed research round (metadata.delegation_path[1]='research', status='researched') but is absent -- every research agent must emit a route verdict into next per context/contracts/research-route-rubric.md and context/contracts/route-verdict.md"
else
  log_pass "next-presence requirement satisfied (not a completed research round, or next is present)"
fi

# ─── Summary ─────────────────────────────────────────────────────────────────────────────────────
echo ""
echo "========================================"
echo "Validation Summary"
echo "========================================"
echo -e "Passed:   ${GREEN}$PASSED${NC}"
echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
echo -e "Failed:   ${RED}$FAILED${NC}"
echo ""

if [[ "$FAILED" -gt 0 ]]; then
  echo -e "${RED}RETURN-META VALIDATION FAILED${NC}"
  exit 1
elif [[ "$WARNINGS" -gt 0 ]]; then
  echo -e "${YELLOW}RETURN-META VALIDATION PASSED WITH WARNINGS${NC}"
  exit 0
else
  echo -e "${GREEN}RETURN-META VALIDATION PASSED${NC}"
  exit 0
fi
