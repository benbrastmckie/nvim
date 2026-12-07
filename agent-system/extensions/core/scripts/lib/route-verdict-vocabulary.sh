#!/usr/bin/env bash
# route-verdict-vocabulary.sh - Single sourced executable anchor for the two closed ROUTE VERDICT
# sets (context/contracts/route-verdict.md's prose source of truth) and the hold_until condition
# vocabulary. Every validator and later consumer sources this file instead of hardcoding a
# private copy of either enum.
#
# ─── THE TRAP THIS FILE EXISTS TO AVOID ────────────────────────────────────────────────────────
# "route verdict" is the FOURTH, distinct sense of the word "verdict" in this codebase (see
# context/contracts/route-verdict.md's disambiguation table). `route_verdict` is NOT
# `audit_verdict` (scripts/state-write.sh's `--audit-verdict` duplicate-detection evidence
# field), is NOT a gate verdict (scripts/lib/gate-verdict-extract-lib.sh's PASS/FAIL/VIOLATION
# row extraction), and is NOT the informal `needs_research` planner status value
# (context/formats/return-metadata-file.md). A script that sources this file for ANY of those
# three other senses has made exactly the mistake this file's name and header exist to prevent.
#
# Modeled structurally on scripts/lib/return-meta-status-vocabulary.sh: Class C (sourced only --
# no shell options set, no side effects at source time; never invoked directly as
# `bash route-verdict-vocabulary.sh`). This library has no dependency on any other sourced
# library and performs no filesystem or deploy/source-store path resolution of its own -- the
# deploy-tree-first/source-store-fallback choice that governs HOW a consumer finds this file in
# the first place is the consumer's own `common_test_resolve_subject` (or equivalent) call, same
# as every other scripts/lib/ anchor; nothing inside this file needs to re-derive REPO_ROOT or
# choose between deployed and source-store copies of anything else.
#
# Usage (after sourcing):
#   - Use $ROUTE_VERDICT_RESEARCH_VALUES / $ROUTE_VERDICT_PLAN_VALUES (bash arrays) directly for
#     iteration/membership loops.
#   - Use $ROUTE_VERDICT_HOLD_CONDITION_KINDS (bash array) for the five hold_until condition
#     kinds.
#   - Call `is_route_verdict_research_value <value>` / `is_route_verdict_plan_value <value>` for
#     single-set membership tests.
#   - Call `is_route_verdict_value_for_phase <phase> <value>` for the wrong-set check: <phase> is
#     "research", "plan", or "creation"; true iff <value> is a member of that phase's own set.
#     `divide` is accepted under both "research" and "plan"; every other value is accepted under
#     exactly one of those two. "creation" routes to the narrower three-member creation set below
#     (`is_route_verdict_creation_value`), not to the research set directly.
#   - Use $ROUTE_VERDICT_CREATION_VALUES (bash array) for the three-member creation-time
#     NARROWING of the research-round set (not a third independent set). Call
#     `is_route_verdict_creation_value <value>` for membership.
#   - Call `route_verdict_hold_condition_shape_ok <json>` to shape-validate a `condition` object
#     against the five-kind vocabulary. SHAPE ONLY: this predicate evaluates nothing and executes
#     nothing, matching scripts/lib/transient-blocker-lib.sh's own non-executing posture for its
#     sibling clears_when vocabulary. Requires `jq` on PATH; fails closed (returns 1) if `jq` is
#     unavailable or <json> does not parse.
#   - Call `route_verdict_children_shape_ok <json>` to shape-validate a `divide` verdict's
#     `children` array: non-empty, every entry an object with non-empty string `title` and
#     `description`. Requires `jq` on PATH; fails closed (returns 1) if `jq` is unavailable or
#     <json> does not parse.
#
# Exit codes: this file is sourced, never executed; sourcing it always succeeds (exit 0) because
# it only defines arrays and functions.

# ─── Closed route-verdict sets ──────────────────────────────────────────────────────────────────
# Copied from context/contracts/route-verdict.md's "## The Two Closed Sets" section, order
# preserved so a manual diff between the two is trivial.

# shellcheck disable=SC2034  # Exported public contract; read by every sourcing consumer.
ROUTE_VERDICT_RESEARCH_VALUES=(
  "needs_more_research"
  "implement_direct"
  "light_plan"
  "phased_plan"
  "divide"
)

# shellcheck disable=SC2034  # Exported public contract; read by every sourcing consumer.
ROUTE_VERDICT_PLAN_VALUES=(
  "research"
  "probe"
  "revise"
  "divide"
  "hold_until"
  "implement"
)

# shellcheck disable=SC2034  # Exported public contract; read by every sourcing consumer.
# This is a NARROWING of ROUTE_VERDICT_RESEARCH_VALUES above, not a third independent set: every
# member here is also a research-round value, and the creation-time predicate below defers to
# this narrower three-member array rather than to the full research set. Two of the five
# research-round values are deliberately excluded:
#   - needs_more_research: a creation-time proposal of this value is not a free no-op. Accepting
#     it would bump route_verdict_usage.research_rounds and route_verdict_usage.overrides for
#     exactly the group a created task already starts in ("start at research" is the undecorated
#     default), consuming budget for zero behavioural change.
#   - divide: at creation time the three creation sites are already creating tasks, so "divide
#     this task" is expressible by creating the children directly. Permitting it here would let
#     the policy set a just-created task to live-blocked with child dependencies for no gain over
#     having created the children in the first place.
# Absence of a creation-time route_verdict on a created task means "start at research" -- this is
# the documented default, not an omission to fix.
ROUTE_VERDICT_CREATION_VALUES=(
  "implement_direct"
  "light_plan"
  "phased_plan"
)

# ─── is_route_verdict_creation_value <value> ───────────────────────────────────────────────────
# Returns 0 (true) iff <value> is exactly one of the three creation-time verdict values.
is_route_verdict_creation_value() {
  local candidate="$1" v
  for v in "${ROUTE_VERDICT_CREATION_VALUES[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# shellcheck disable=SC2034  # Exported public contract; read by every sourcing consumer.
ROUTE_VERDICT_HOLD_CONDITION_KINDS=(
  "task_status_is"
  "path_exists"
  "command_exits_zero"
  "date_after"
  "human_only"
)

# ─── is_route_verdict_research_value <value> ───────────────────────────────────────────────────
# Returns 0 (true) iff <value> is exactly one of the five research-round verdict values.
is_route_verdict_research_value() {
  local candidate="$1" v
  for v in "${ROUTE_VERDICT_RESEARCH_VALUES[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# ─── is_route_verdict_plan_value <value> ───────────────────────────────────────────────────────
# Returns 0 (true) iff <value> is exactly one of the six plan-round verdict values.
is_route_verdict_plan_value() {
  local candidate="$1" v
  for v in "${ROUTE_VERDICT_PLAN_VALUES[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# ─── is_route_verdict_value_for_phase <phase> <value> ──────────────────────────────────────────
# The wrong-set check: <phase> must be exactly "research" or "plan". Returns 0 (true) iff
# <value> is a member of that phase's own set. Any other <phase> value returns 1 (fails closed;
# never a default accept).
is_route_verdict_value_for_phase() {
  local phase="$1" candidate="$2"
  case "$phase" in
    research) is_route_verdict_research_value "$candidate" ;;
    plan) is_route_verdict_plan_value "$candidate" ;;
    creation) is_route_verdict_creation_value "$candidate" ;;
    *) return 1 ;;
  esac
}

# ─── is_route_verdict_hold_condition_kind <kind> ───────────────────────────────────────────────
# Returns 0 (true) iff <kind> is exactly one of the five hold_until condition kinds.
is_route_verdict_hold_condition_kind() {
  local candidate="$1" v
  for v in "${ROUTE_VERDICT_HOLD_CONDITION_KINDS[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# ─── route_verdict_hold_condition_shape_ok <json> ──────────────────────────────────────────────
# Shape-validates a hold_until `condition` object against the five-kind vocabulary. SHAPE ONLY --
# evaluates nothing, executes nothing (in particular, `command_exits_zero`'s own `command` field
# is checked for presence and non-emptiness, never run). Returns 0 (true) iff <json>:
#   - parses as a JSON object (via jq; fails closed if jq is unavailable or parse fails), AND
#   - has a `.kind` that is one of the five kinds above, AND
#   - carries that kind's required field(s), non-empty:
#       task_status_is      -> .task (number), .status (non-empty string)
#       path_exists         -> .path (non-empty string)
#       command_exits_zero  -> .command (non-empty string)
#       date_after          -> .date (non-empty string)
#       human_only          -> .note (non-empty string)
# Returns 1 (false) on any malformed JSON, missing/unknown kind, or missing/empty required field.
route_verdict_hold_condition_shape_ok() {
  local json="$1" kind
  command -v jq >/dev/null 2>&1 || return 1
  [[ -n "$json" ]] || return 1

  jq -e 'type == "object"' >/dev/null 2>&1 <<< "$json" || return 1

  kind="$(jq -r '.kind // ""' <<< "$json" 2>/dev/null)" || return 1
  is_route_verdict_hold_condition_kind "$kind" || return 1

  case "$kind" in
    task_status_is)
      jq -e '(.task | type) == "number" and (.status | type) == "string" and (.status | length) > 0' \
        >/dev/null 2>&1 <<< "$json" || return 1
      ;;
    path_exists)
      jq -e '(.path | type) == "string" and (.path | length) > 0' \
        >/dev/null 2>&1 <<< "$json" || return 1
      ;;
    command_exits_zero)
      jq -e '(.command | type) == "string" and (.command | length) > 0' \
        >/dev/null 2>&1 <<< "$json" || return 1
      ;;
    date_after)
      jq -e '(.date | type) == "string" and (.date | length) > 0' \
        >/dev/null 2>&1 <<< "$json" || return 1
      ;;
    human_only)
      jq -e '(.note | type) == "string" and (.note | length) > 0' \
        >/dev/null 2>&1 <<< "$json" || return 1
      ;;
    *)
      return 1
      ;;
  esac

  return 0
}

# ─── route_verdict_children_shape_ok <json> ────────────────────────────────────────────────────
# Shape-validates a `divide` verdict's `children` array. Returns 0 (true) iff <json>:
#   - parses as a JSON array (via jq; fails closed if jq is unavailable or parse fails), AND
#   - is non-empty, AND
#   - every entry is an object carrying non-empty string `title` and `description` (`task_type`
#     and `effort` are optional and unchecked here).
# Returns 1 (false) on any malformed JSON, an empty array, or an entry missing/empty `title` or
# `description`.
route_verdict_children_shape_ok() {
  local json="$1"
  command -v jq >/dev/null 2>&1 || return 1
  [[ -n "$json" ]] || return 1

  jq -e 'type == "array"' >/dev/null 2>&1 <<< "$json" || return 1
  jq -e 'length > 0' >/dev/null 2>&1 <<< "$json" || return 1

  jq -e 'all(.[];
    (type == "object") and
    ((.title | type) == "string") and ((.title | length) > 0) and
    ((.description | type) == "string") and ((.description | length) > 0)
  )' >/dev/null 2>&1 <<< "$json" || return 1

  return 0
}
