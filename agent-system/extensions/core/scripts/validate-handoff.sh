#!/usr/bin/env bash
# validate-handoff.sh - Validate orchestrator handoff JSON files
#
# Validates .orchestrator-handoff.json files produced by a hard-mode implementation agent
# (cslib/lean today; core's own standalone hard-mode engine is deleted) and read by
# skill-orchestrate, checking JSON structure, required fields, and status/continuation
# consistency.
#
# Contract reference: .claude/context/schemas/orchestrator-handoff-schema.json
# (the machine-checkable authority) and .claude/context/contracts/wrap-up.md (H9, prose)
#
# Usage: validate-handoff.sh <handoff-file-path> [--help]
#
# Exit codes:
#   0 - Valid (required fields present, status consistent)
#   1 - Invalid (JSON parse failure or critical field missing)
#   3 - File not found

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Parse arguments
HANDOFF_FILE=""

while [[ $# -gt 0 ]]; do
  case $1 in
    --help|-h)
      echo "Usage: validate-handoff.sh <handoff-file-path>"
      echo ""
      echo "Validates an .orchestrator-handoff.json file against"
      echo "context/schemas/orchestrator-handoff-schema.json (the machine-checkable authority;"
      echo "see also wrap-up.md's H9 prose contract)."
      echo ""
      echo "Required fields: status, summary, artifacts, phases_completed, phases_total, blockers"
      echo "Optional fields: phase, plan_markers_verified, skeleton, sorry_inventory, dispatch_seq,"
      echo "  next, continuation_path, continuation_context (deprecated, read-only),"
      echo "  next_action_hint, git_checkpoint"
      echo "Conditionally-required field: skeleton (boolean, defaults to false)"
      echo ""
      echo "Validation rules:"
      echo "  - JSON must be parsable"
      echo "  - status must be: researched | planned | implemented | partial | failed | blocked"
      echo "  - artifacts must be present and be a JSON array; non-empty required when status is"
      echo "    researched, planned, or implemented (empty [] is legal for partial/blocked/failed)"
      echo "  - summary must be present and a non-empty string"
      echo "  - When status is partial or blocked: continuation_path or continuation_context must be non-null"
      echo "  - When status is partial: phases_completed must be < phases_total"
      echo "  - skeleton=true requires status=='implemented', a non-empty sorry_inventory, and every"
      echo "    strategic:true entry must have non-empty assumption/why_deferred and non-null"
      echo "    follow_up_task"
      echo "  - dispatch_seq: present-and-integer passes; absent WARNs (never rejects -- the strict"
      echo "    reject-on-absent form is deliberately not adopted); present-but-non-integer FAILs"
      echo "  - next, when present, must be an object {verdict, rationale, evidence[], condition?}."
      echo "    verdict must be a member of the set matching this handoff's own phase field"
      echo "    ('research' or 'plan'); rationale non-empty; evidence an array; condition required"
      echo "    iff verdict is hold_until. Absent is a pass (no verdict proposed)."
      echo "  - sorry_inventory absence is not reported outside skeleton mode (hard-mode-only field;"
      echo "    expected absent on every base-mode handoff)"
      echo "  - continuation-pointer (continuation_path/continuation_context) absence is reported"
      echo "    only when status is partial or blocked (Check 5); not reported for other statuses"
      echo ""
      echo "Exit codes: 0 = valid, 1 = invalid, 3 = file not found"
      exit 0
      ;;
    *)
      HANDOFF_FILE="$1"
      shift
      ;;
  esac
done

if [[ -z "$HANDOFF_FILE" ]]; then
  echo "Usage: validate-handoff.sh <handoff-file-path>"
  exit 1
fi

if [[ ! -f "$HANDOFF_FILE" ]]; then
  echo -e "${RED}[FAIL]${NC} File not found: $HANDOFF_FILE"
  exit 3
fi

# Counters
PASSED=0
FAILED=0
WARNINGS=0

log_pass() {
  echo -e "${GREEN}[PASS]${NC} $1"
  PASSED=$((PASSED + 1))
}

log_fail() {
  echo -e "${RED}[FAIL]${NC} $1"
  FAILED=$((FAILED + 1))
}

log_warn() {
  echo -e "${YELLOW}[WARN]${NC} $1"
  WARNINGS=$((WARNINGS + 1))
}

# --- Shared route-verdict vocabulary library (deploy-tree-first / source-store-fallback) ---
# "route verdict" is the fourth, distinct sense of "verdict" -- see route-verdict-vocabulary.sh's
# own header. The mirrored `next` check below sources this rather than hardcoding either set.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="${REPO_ROOT:-}"
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
fi
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi
ROUTE_VERDICT_LIB_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/route-verdict-vocabulary.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh"
)
ROUTE_VERDICT_LIB=""
for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    ROUTE_VERDICT_LIB="$_candidate"
    break
  fi
done
if [[ -z "$ROUTE_VERDICT_LIB" ]]; then
  echo "Error: shared library route-verdict-vocabulary.sh not found at any of:" >&2
  for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$ROUTE_VERDICT_LIB"

echo "Validating handoff: $HANDOFF_FILE"
echo ""

# --- Check 1: JSON parsability ---
if jq empty "$HANDOFF_FILE" 2>/dev/null; then
  log_pass "JSON is valid and parsable"
else
  echo -e "${RED}[FAIL]${NC} Invalid JSON: $(jq empty "$HANDOFF_FILE" 2>&1)"
  echo ""
  echo "VALIDATION FAILED (invalid JSON)"
  exit 1
fi

# --- Read status and skeleton early (needed for skeleton-aware Check 3 below) ---
status=$(jq -r ".status // \"\"" "$HANDOFF_FILE" 2>/dev/null)
skeleton=$(jq -r ".skeleton // false" "$HANDOFF_FILE" 2>/dev/null)

# --- Check 2: Required field existence ---
required_fields=("status" "phases_completed" "phases_total" "blockers")
for field in "${required_fields[@]}"; do
  value=$(jq -r ".$field // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
  if [[ "$value" == "__MISSING__" ]] || [[ "$value" == "null" && "$field" != "blockers" ]]; then
    log_fail "Required field missing or null: $field"
  else
    log_pass "Required field present: $field"
  fi
done

# --- Check 2b: summary (required, non-empty string) ---
summary_value=$(jq -r ".summary // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
if [[ "$summary_value" == "__MISSING__" ]] || [[ "$summary_value" == "null" ]] || [[ -z "$summary_value" ]]; then
  log_fail "Required field missing or empty: summary"
else
  log_pass "Required field present: summary"
fi

# --- Check 2c: artifacts (required array; non-empty required for researched/planned/implemented) ---
artifacts_is_array=$(jq -r "if has(\"artifacts\") and (.artifacts | type) == \"array\" then \"true\" else \"false\" end" "$HANDOFF_FILE" 2>/dev/null)
if [[ "$artifacts_is_array" != "true" ]]; then
  log_fail "Required field missing or not an array: artifacts"
else
  artifacts_count=$(jq -r ".artifacts | length" "$HANDOFF_FILE" 2>/dev/null || echo "0")
  case "$status" in
    researched|planned|implemented)
      if [[ "$artifacts_count" -gt 0 ]]; then
        log_pass "Required field present: artifacts ($artifacts_count entry(s), non-empty required for status='$status')"
      else
        log_fail "artifacts must be non-empty when status is researched/planned/implemented (found empty array for status='$status')"
      fi
      ;;
    *)
      log_pass "Required field present: artifacts ($artifacts_count entry(s); empty is legal for status='$status')"
      ;;
  esac

  if [[ "$artifacts_count" -gt 0 ]]; then
    entry0_kind=$(jq -r ".artifacts[0] | type" "$HANDOFF_FILE" 2>/dev/null)
    if [[ "$entry0_kind" != "object" ]]; then
      log_fail "artifacts[0] is a $entry0_kind, not an object -- a bare-string (or other non-object) artifacts element is never valid, per handoff-schema.md's ### artifacts (required) section; repair to {\"type\": ..., \"path\": ..., \"summary\": ...}"
    else
      entry0_type=$(jq -r ".artifacts[0].type // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
      entry0_path=$(jq -r ".artifacts[0].path // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
      entry0_summary=$(jq -r ".artifacts[0].summary // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
      if [[ "$entry0_type" == "__MISSING__" ]] || [[ "$entry0_path" == "__MISSING__" ]]; then
        log_fail "artifacts[0] missing required field(s): type and/or path"
      else
        log_pass "artifacts[0] has required fields (type, path)"
      fi
      if [[ "$entry0_summary" == "__MISSING__" ]]; then
        log_warn "artifacts[0].summary absent (optional per schema, but read by both orchestrate engines)"
      fi
    fi
  fi
fi

# --- Check 3: sorry_inventory validation (skeleton-aware) ---
sorry_inventory_present=true
if [[ "$(jq -r ".sorry_inventory // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)" == "__MISSING__" ]]; then
  sorry_inventory_present=false
fi
sorry_count=$(jq -r ".sorry_inventory | length" "$HANDOFF_FILE" 2>/dev/null || echo "0")

if [[ "$skeleton" == "true" ]]; then
  # --- status/skeleton combination (wrap-up.md interaction table) ---
  if [[ "$status" != "implemented" ]]; then
    log_fail "Invalid status/skeleton combination: skeleton=true requires status=='implemented' (found status='$status'); see wrap-up.md status/skeleton interaction table"
  else
    log_pass "skeleton=true paired with status='implemented' (valid combination)"
  fi

  # --- skeleton mode requires a non-empty sorry_inventory ---
  if [[ "$sorry_inventory_present" == "false" ]] || [[ "$sorry_count" -eq 0 ]]; then
    log_fail "skeleton=true requires non-empty sorry_inventory enumerating every strategic sorry"
  else
    log_pass "sorry_inventory present with $sorry_count entry(s) (skeleton mode)"

    invalid_entries=0
    strategic_count=0
    for i in $(seq 0 $((sorry_count - 1))); do
      strategic=$(jq -r ".sorry_inventory[$i].strategic // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
      if [[ "$strategic" == "true" ]]; then
        strategic_count=$((strategic_count + 1))
        assumption=$(jq -r ".sorry_inventory[$i].assumption // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
        why_deferred=$(jq -r ".sorry_inventory[$i].why_deferred // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
        follow_up_task=$(jq -r ".sorry_inventory[$i].follow_up_task // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
        entry_bad=false
        if [[ -z "$assumption" ]] || [[ "$assumption" == "__MISSING__" ]] || [[ "$assumption" == "null" ]]; then
          log_fail "sorry_inventory[$i]: strategic=true but assumption is empty/missing"
          entry_bad=true
        fi
        if [[ -z "$why_deferred" ]] || [[ "$why_deferred" == "__MISSING__" ]] || [[ "$why_deferred" == "null" ]]; then
          log_fail "sorry_inventory[$i]: strategic=true but why_deferred is empty/missing"
          entry_bad=true
        fi
        if [[ "$follow_up_task" == "__MISSING__" ]] || [[ "$follow_up_task" == "null" ]]; then
          log_fail "sorry_inventory[$i]: strategic=true but follow_up_task is null/missing (untracked strategic sorry -- relaxed zero-debt must stay tracked)"
          entry_bad=true
        fi
        if [[ "$entry_bad" == "true" ]]; then
          invalid_entries=$((invalid_entries + 1))
        fi
      fi
    done

    if [[ "$strategic_count" -eq 0 ]]; then
      log_fail "skeleton=true but no sorry_inventory entry has strategic:true (skeleton dispatch requires at least one tracked strategic sorry)"
    elif [[ "$invalid_entries" -eq 0 ]]; then
      log_pass "All $strategic_count strategic sorry entry(s) are fully tracked (assumption, why_deferred, follow_up_task all present)"
    fi
  fi
else
  # --- STANDARD mode (skeleton absent/false) ---
  # sorry_inventory is a hard-mode-only field (see handoff-schema.md's ### sorry_inventory
  # section): its absence is the expected, universal case for every base-mode writer, so
  # absence is silent here -- WARNing on it would fire on ~100% of ordinary dispatches.
  if [[ "$sorry_inventory_present" == "true" ]]; then
    log_pass "Optional field present: sorry_inventory"
  fi
fi

# --- Check 3b: dispatch_seq validation (conditionally-required, same idiom as skeleton) ---
dispatch_seq_raw=$(jq -r ".dispatch_seq // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
if [[ "$dispatch_seq_raw" == "__MISSING__" ]] || [[ "$dispatch_seq_raw" == "null" ]]; then
  log_warn "Optional field absent: dispatch_seq (writer contract: echo back the delegation context's dispatch_seq unchanged; see context/patterns/dispatch-report-not-termination.md and docs/architecture/handoff-schema.md)"
elif [[ "$dispatch_seq_raw" =~ ^-?[0-9]+$ ]]; then
  log_pass "dispatch_seq present and is an integer: $dispatch_seq_raw"
else
  log_fail "dispatch_seq present but not an integer: '$dispatch_seq_raw'"
fi

# --- Check 3c: next (route verdict) -- presence-guarded, mirrored from validate-return-meta.sh ---
# Optional mirror of .return-meta.json's own `next` key (the authoritative carrier -- see
# context/formats/return-metadata-file.md's `### next (optional)` section and
# context/contracts/route-verdict.md). Absent is a pass. When present: verdict must be a member
# of the set matching this handoff's own `phase` field (research or plan -- the direct signal
# this file already carries, unlike validate-return-meta.sh which infers it from
# metadata.delegation_path); rationale non-empty; evidence an array; condition required iff
# verdict is hold_until, shape-validated against the five closed condition kinds.
next_present=$(jq -r 'has("next") and (.next != null)' "$HANDOFF_FILE" 2>/dev/null)
if [[ "$next_present" == "true" ]]; then
  next_type=$(jq -r '.next | type' "$HANDOFF_FILE")
  next_ok=true
  if [[ "$next_type" != "object" ]]; then
    log_fail "next is a $next_type, not an object (required shape: {verdict, rationale, evidence[], condition?})"
    next_ok=false
  else
    next_verdict=$(jq -r '.next.verdict // ""' "$HANDOFF_FILE")
    next_rationale=$(jq -r '.next.rationale // ""' "$HANDOFF_FILE")
    next_evidence_type=$(jq -r '(.next.evidence // null) | type' "$HANDOFF_FILE")
    handoff_phase=$(jq -r '.phase // ""' "$HANDOFF_FILE")

    if [[ -z "$next_verdict" ]]; then
      log_fail "next.verdict is missing or empty"
      next_ok=false
    elif [[ "$handoff_phase" != "research" ]] && [[ "$handoff_phase" != "plan" ]]; then
      log_fail "next is present but phase ('$handoff_phase') is neither 'research' nor 'plan' -- next may only be carried by a research-round or plan-round handoff"
      next_ok=false
    elif ! is_route_verdict_value_for_phase "$handoff_phase" "$next_verdict"; then
      log_fail "next.verdict '$next_verdict' is not a member of the $handoff_phase-round verdict set (wrong-set rule; see context/contracts/route-verdict.md)"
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
      next_condition_json=$(jq -c '.next.condition // null' "$HANDOFF_FILE")
      if [[ "$next_condition_json" == "null" ]]; then
        log_fail "next.verdict is 'hold_until' but next.condition is missing -- hold_until requires a condition"
        next_ok=false
      elif ! route_verdict_hold_condition_shape_ok "$next_condition_json"; then
        log_fail "next.condition is malformed for a hold_until verdict: $next_condition_json"
        next_ok=false
      fi
    else
      next_condition_present=$(jq -r '(.next.condition // null) != null' "$HANDOFF_FILE" 2>/dev/null || echo "false")
      if [[ "$next_condition_present" == "true" ]]; then
        log_fail "next.condition is present but next.verdict is '$next_verdict', not 'hold_until' -- condition is only permitted on a hold_until verdict"
        next_ok=false
      fi
    fi

    # question / children: the same permitted-only-on checks as validate-return-meta.sh's
    # mirrored Check 7 -- see context/contracts/route-verdict.md's "The probe question field"
    # and "The divide children field" subsections.
    next_question_present=$(jq -r '(.next.question // null) != null' "$HANDOFF_FILE" 2>/dev/null || echo "false")
    if [[ "$next_question_present" == "true" ]] && [[ "$next_verdict" != "probe" ]]; then
      log_fail "next.question is present but next.verdict is '$next_verdict', not 'probe' -- question is only permitted on a probe verdict"
      next_ok=false
    fi

    next_children_present=$(jq -r '(.next.children // null) != null' "$HANDOFF_FILE" 2>/dev/null || echo "false")
    if [[ "$next_children_present" == "true" ]]; then
      if [[ "$next_verdict" != "divide" ]]; then
        log_fail "next.children is present but next.verdict is '$next_verdict', not 'divide' -- children is only permitted on a divide verdict"
        next_ok=false
      else
        next_children_json=$(jq -c '.next.children' "$HANDOFF_FILE")
        if ! route_verdict_children_shape_ok "$next_children_json"; then
          log_fail "next.children is malformed for a divide verdict: $next_children_json"
          next_ok=false
        fi
      fi
    fi
  fi

  if [[ "$next_ok" == "true" ]]; then
    log_pass "next is a well-formed route verdict ('$next_verdict') for phase '$handoff_phase'"
  fi
else
  log_pass "next is absent (no route verdict proposed)"
fi

# continuation_path or continuation_context (one of these two forms is acceptable).
# Pure variable capture here -- Check 5 below is the single, correctly status-conditioned
# reporting site for this field (it WARNs exactly when status is partial/blocked with no
# continuation pointer set); reporting unconditionally here was redundant and fired on every
# implemented-status handoff, where absence is schematically correct.
continuation_path=$(jq -r ".continuation_path // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)
continuation_context=$(jq -r ".continuation_context // \"__MISSING__\"" "$HANDOFF_FILE" 2>/dev/null)

# --- Check 4: Status value validation ---
status=$(jq -r ".status // \"\"" "$HANDOFF_FILE" 2>/dev/null)
valid_statuses=("researched" "planned" "implemented" "needs_research" "partial" "failed" "blocked")
status_valid=false
for valid in "${valid_statuses[@]}"; do
  if [[ "$status" == "$valid" ]]; then
    status_valid=true
    break
  fi
done

if [[ "$status_valid" == "true" ]]; then
  log_pass "Status value is valid: $status"
else
  log_fail "Status value invalid: '$status' (expected: researched | planned | implemented | partial | failed | blocked)"
fi

# --- Check 5: Status/continuation consistency ---
if [[ "$status" == "partial" ]] || [[ "$status" == "blocked" ]]; then
  # Continuation must be non-null
  path_is_set=false
  if [[ "$continuation_path" != "__MISSING__" ]] && [[ "$continuation_path" != "null" ]]; then
    path_is_set=true
  fi
  context_is_set=false
  if [[ "$continuation_context" != "__MISSING__" ]] && [[ "$continuation_context" != "null" ]]; then
    context_is_set=true
  fi

  if [[ "$path_is_set" == "true" ]] || [[ "$context_is_set" == "true" ]]; then
    log_pass "Status is '$status' and continuation field is non-null (consistent)"
  else
    log_warn "Status is '$status' but continuation_path and continuation_context are both null or absent (inconsistent)"
    # This WARN is load-bearing for a LATER, PERMANENT escalation: orchestrate-triage-classify.sh
    # routes `partial + blockers, no continuation` to needs_human, which lands the task in
    # failed_tasks for the rest of the invocation and cascade-blocks its dependents. Emitted as a
    # bare WARN among many PASS lines, the cheap fix window (populating one field) is silently
    # missed for cycle after cycle. It deliberately stays NON-FATAL -- rejecting the handoff would
    # discard real work, and test-validate-handoff.sh's own tripwire asserts this accepts -- so
    # instead name the recoverable candidate and the exact remedy. A candidate is only SUGGESTED,
    # never auto-adopted: this script does not know which artifact belongs to this dispatch, and
    # guessing wrong would misroute the task with stale context.
    # This script runs under `set -euo pipefail`: an unmatched glob makes `ls` exit non-zero and,
    # through the command substitution, would abort the whole validator -- turning an advisory
    # WARN into a spurious REJECT that discards the dispatch. Hence the explicit `|| true`.
    _handoff_dir=$(dirname "$HANDOFF_FILE")
    _cont_candidate=$(ls -1t "${_handoff_dir}/handoffs/"*.md 2>/dev/null | head -1 || true)
    if [[ -n "$_cont_candidate" ]]; then
      log_warn "  -> RECOVERABLE: newest continuation artifact on disk is '${_cont_candidate}'. If that is this dispatch's own handoff, set \"continuation_path\" to it. Left unset, orchestrate-triage-classify.sh will route this task to needs_human (PERMANENT failed_tasks for the invocation, cascade-blocking its dependents)."
    else
      log_warn "  -> No handoffs/*.md artifact found to recover from either. Left unset, orchestrate-triage-classify.sh will route this task to needs_human (PERMANENT failed_tasks for the invocation, cascade-blocking its dependents)."
    fi
  fi
fi

# --- Check 6: Phase count consistency for partial status ---
if [[ "$status" == "partial" ]]; then
  phases_completed=$(jq -r ".phases_completed // -1" "$HANDOFF_FILE" 2>/dev/null)
  phases_total=$(jq -r ".phases_total // -1" "$HANDOFF_FILE" 2>/dev/null)

  if [[ "$phases_completed" -ne -1 ]] && [[ "$phases_total" -ne -1 ]]; then
    if [[ "$phases_completed" -lt "$phases_total" ]]; then
      log_pass "Partial status: phases_completed ($phases_completed) < phases_total ($phases_total)"
    else
      log_warn "Partial status: phases_completed ($phases_completed) >= phases_total ($phases_total) (expected incomplete)"
    fi
  fi
fi

# --- Check 7: Blockers array structure (when non-empty) ---
blockers_count=$(jq -r ".blockers | length" "$HANDOFF_FILE" 2>/dev/null || echo "0")
if [[ "$blockers_count" -gt 0 ]]; then
  log_pass "Blockers array present with $blockers_count entry(s)"
  # Validate each blocker against the canonical object shape. This verdict is BLOCKING, not
  # advisory: context/schemas/orchestrator-handoff-schema.json's blockers.items already
  # requires phase and target, so a non-conforming element is a genuine schema violation, not a
  # style preference -- and a jq probe failure on a well-typed entry is reported by name rather
  # than silently discarded, so a shape surprise this check cannot probe degrades to a visible
  # [FAIL] instead of an undocumented abort.
  #
  # Aggregate-line disposition: every non-conforming branch below (missing-fields, bare-string,
  # other-non-object, and the two jq-probe-failure branches) calls log_fail once per offending
  # index, naming that index directly so a writer can find the entry without re-deriving it from
  # the aggregate count. The post-loop summary line calls log_warn, not log_fail: calling log_fail
  # there too would double-count entries already counted by their own per-index log_fail. The
  # log_warn restates the kind/count breakdown as a non-blocking aggregate; the blocking verdict is
  # carried entirely by the per-index log_fail calls above it.
  invalid_blockers=0
  invalid_missing_fields=0
  invalid_bare_string=0
  invalid_other=0
  invalid_clears_when_entries=0
  for i in $(seq 0 $((blockers_count - 1))); do
    if ! blocker_type=$(jq -r ".blockers[$i] | type" "$HANDOFF_FILE" 2>&1); then
      log_fail "blockers[$i]: jq could not determine its type ($blocker_type)"
      invalid_blockers=$((invalid_blockers + 1))
      invalid_other=$((invalid_other + 1))
      continue
    fi
    if [[ "$blocker_type" == "object" ]]; then
      if ! has_phase=$(jq -r ".blockers[$i].phase // \"__MISSING__\"" "$HANDOFF_FILE" 2>&1); then
        log_fail "blockers[$i].phase: jq probe failed ($has_phase)"
        invalid_blockers=$((invalid_blockers + 1))
        invalid_other=$((invalid_other + 1))
        continue
      fi
      if ! has_target=$(jq -r ".blockers[$i].target // \"__MISSING__\"" "$HANDOFF_FILE" 2>&1); then
        log_fail "blockers[$i].target: jq probe failed ($has_target)"
        invalid_blockers=$((invalid_blockers + 1))
        invalid_other=$((invalid_other + 1))
        continue
      fi
      if [[ "$has_phase" == "__MISSING__" ]] || [[ "$has_target" == "__MISSING__" ]]; then
        log_fail "blockers[$i]: object missing phase and/or target -- expected {\"phase\": ..., \"target\": ...}"
        invalid_blockers=$((invalid_blockers + 1))
        invalid_missing_fields=$((invalid_missing_fields + 1))
      fi
      # clears_when (optional; see docs/architecture/handoff-schema.md's clears_when
      # subsection). ABSENT is entirely silent -- no [FAIL], no [WARN], no [PASS] noise; absence
      # is the normal, backward-compatible case. When PRESENT, it must be a non-empty array each
      # of whose elements is an object carrying a recognized `kind` and that kind's required
      # fields. Cited by its own index path (blockers[N].clears_when[M]), one [FAIL] line per
      # offender, matching this check's existing per-index citation convention -- tracked in a
      # SEPARATE counter (invalid_clears_when_entries) from invalid_blockers above, since the two
      # are independent sub-checks (the canonical {phase, target} shape vs. the optional
      # clears_when predicate shape) and a defect in one must not be folded into the other's own
      # "well-formed" accounting.
      if ! cw_present=$(jq -r ".blockers[$i] | has(\"clears_when\")" "$HANDOFF_FILE" 2>&1); then
        log_fail "blockers[$i].clears_when: jq probe failed ($cw_present)"
        invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
      elif [[ "$cw_present" == "true" ]]; then
        cw_type=$(jq -r ".blockers[$i].clears_when | type" "$HANDOFF_FILE" 2>/dev/null)
        if [[ "$cw_type" != "array" ]]; then
          log_fail "blockers[$i].clears_when: must be a non-empty array, got $cw_type"
          invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
        else
          cw_len=$(jq -r ".blockers[$i].clears_when | length" "$HANDOFF_FILE" 2>/dev/null)
          if [[ "$cw_len" -eq 0 ]]; then
            log_fail "blockers[$i].clears_when: must be a non-empty array, got an empty one"
            invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
          else
            for j in $(seq 0 $((cw_len - 1))); do
              elem_type=$(jq -r ".blockers[$i].clears_when[$j] | type" "$HANDOFF_FILE" 2>/dev/null)
              if [[ "$elem_type" != "object" ]]; then
                log_fail "blockers[$i].clears_when[$j]: non-object element ($elem_type), expected a recognized predicate object"
                invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
                continue
              fi
              cw_kind=$(jq -r ".blockers[$i].clears_when[$j].kind // \"\"" "$HANDOFF_FILE" 2>/dev/null)
              case "$cw_kind" in
                task_status_is)
                  cw_has_task=$(jq -r ".blockers[$i].clears_when[$j] | (has(\"task\") and (.task | type) == \"number\")" "$HANDOFF_FILE" 2>/dev/null)
                  cw_has_status=$(jq -r ".blockers[$i].clears_when[$j] | (has(\"status\") and (.status | type) == \"string\")" "$HANDOFF_FILE" 2>/dev/null)
                  if [[ "$cw_has_task" != "true" ]] || [[ "$cw_has_status" != "true" ]]; then
                    log_fail "blockers[$i].clears_when[$j]: kind task_status_is requires an integer task and a string status"
                    invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
                  fi
                  ;;
                path_absent)
                  cw_has_path=$(jq -r ".blockers[$i].clears_when[$j] | (has(\"path\") and (.path | type) == \"string\")" "$HANDOFF_FILE" 2>/dev/null)
                  if [[ "$cw_has_path" != "true" ]]; then
                    log_fail "blockers[$i].clears_when[$j]: kind path_absent requires a string path"
                    invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
                  fi
                  ;;
                path_exists)
                  cw_has_path=$(jq -r ".blockers[$i].clears_when[$j] | (has(\"path\") and (.path | type) == \"string\")" "$HANDOFF_FILE" 2>/dev/null)
                  if [[ "$cw_has_path" != "true" ]]; then
                    log_fail "blockers[$i].clears_when[$j]: kind path_exists requires a string path"
                    invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
                  fi
                  ;;
                *)
                  log_fail "blockers[$i].clears_when[$j]: unrecognized kind '${cw_kind}' -- expected task_status_is, path_absent, or path_exists"
                  invalid_clears_when_entries=$((invalid_clears_when_entries + 1))
                  ;;
              esac
            done
          fi
        fi
      fi
    elif [[ "$blocker_type" == "string" ]]; then
      # A bare string is never a conforming blockers[] element -- the canonical shape is the
      # object {phase, target, ...} per docs/architecture/handoff-schema.md's ### blockers
      # section. Counted as non-conforming, not accepted as shorthand.
      log_fail "blockers[$i]: bare string, not the canonical object shape -- expected {\"phase\": ..., \"target\": ...}"
      invalid_blockers=$((invalid_blockers + 1))
      invalid_bare_string=$((invalid_bare_string + 1))
    else
      log_fail "blockers[$i]: non-object entry ($blocker_type), not the canonical object shape -- expected {\"phase\": ..., \"target\": ...}"
      invalid_blockers=$((invalid_blockers + 1))
      invalid_other=$((invalid_other + 1))
    fi
  done
  if [[ "$invalid_blockers" -eq 0 ]]; then
    log_pass "All blockers well-formed ($blockers_count entry(s); object form checked for phase+target)"
  else
    kinds_text=""
    if [[ "$invalid_missing_fields" -gt 0 ]]; then
      kinds_text="${kinds_text}${invalid_missing_fields} object(s) missing phase and/or target; "
    fi
    if [[ "$invalid_bare_string" -gt 0 ]]; then
      kinds_text="${kinds_text}${invalid_bare_string} bare string(s); "
    fi
    if [[ "$invalid_other" -gt 0 ]]; then
      kinds_text="${kinds_text}${invalid_other} other non-object entry/entries (null/number/array/boolean) or jq probe failure(s); "
    fi
    kinds_text="${kinds_text%; }"
    log_warn "$invalid_blockers blocker(s) are not the canonical object shape ($kinds_text) -- repair to {\"phase\": ..., \"target\": ...} (optionally verbatim_goal/what_was_tried/why_it_failed), per docs/architecture/handoff-schema.md's ### blockers section; see the blockers[N] lines above for the offending indices"
  fi
  # clears_when aggregate restatement -- non-blocking [WARN] only, same split as the blockers
  # shape check above: the blocking verdict is carried entirely by the per-index [FAIL] lines
  # emitted inside the loop. Entirely silent (no line at all) when every present clears_when is
  # well-formed and no blocker carries one at all -- absence is the normal case.
  if [[ "$invalid_clears_when_entries" -gt 0 ]]; then
    log_warn "$invalid_clears_when_entries clears_when element(s) are malformed -- see the blockers[N].clears_when[M] lines above for the offending indices; per docs/architecture/handoff-schema.md's clears_when subsection, each element must be an object with a recognized kind (task_status_is, path_absent, or path_exists) and that kind's required fields"
  fi
else
  log_pass "Blockers array is empty or absent (normal for implemented status)"
fi

# --- Summary ---
echo ""
echo "========================================"
echo "Validation Summary"
echo "========================================"
echo -e "Passed:   ${GREEN}$PASSED${NC}"
echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
echo -e "Failed:   ${RED}$FAILED${NC}"
echo ""

if [[ "$FAILED" -gt 0 ]]; then
  echo -e "${RED}HANDOFF VALIDATION FAILED${NC}"
  exit 1
elif [[ "$WARNINGS" -gt 0 ]]; then
  echo -e "${YELLOW}HANDOFF VALIDATION PASSED WITH WARNINGS${NC}"
  exit 0
else
  echo -e "${GREEN}HANDOFF VALIDATION PASSED${NC}"
  exit 0
fi
