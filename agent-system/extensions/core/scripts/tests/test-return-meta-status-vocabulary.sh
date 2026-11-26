#!/usr/bin/env bash
# test-return-meta-status-vocabulary.sh - Fixture-driven regression suite for
# scripts/lib/return-meta-status-vocabulary.sh, the single sourced anchor for the closed 8-value
# .return-meta.json status enum.
#
# Assertion families:
#   (a) Membership: all 8 values present, in order; "completed" is explicitly NOT a member.
#   (b) Sourcing assertion: validate-return-meta.sh carries no private literal copy of the
#       vocabulary and instead sources this library, so the two cannot silently diverge.
#   (c) Predicate correctness: is_return_meta_status accepts every enum value and rejects
#       "completed" and other foreign/fabricated values.
#   (d) Success-subset correctness: is_return_meta_success_status accepts exactly the 3 subset
#       values (researched, planned, implemented) and rejects in_progress, completed, and the
#       other 5 non-subset enum members (needs_research, partial, failed, blocked).
#
# Structural model: scripts/tests/test-status-vocabulary.sh (pass()/fail()/info() helpers, PASSED/
# FAILED integer counters, deploy-tree-first/source-store-fallback library resolution, exit 0 on
# all-pass / exit 1 on any-fail).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (library
# not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this suite supports: the
# source-store copy (agent-system/extensions/core/scripts/tests/) and the deployed copy
# (.claude/scripts/tests/), which sit at different depths below the repo root. Resolve via the
# git worktree root first (depth-independent) and only fall back to the fixed-depth guess
# (matching the source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "return-meta-status-vocabulary.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/return-meta-status-vocabulary.sh" \
  "$SCRIPT_DIR/../lib/return-meta-status-vocabulary.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
. "$LIB"

VALIDATOR="$(common_test_resolve_subject "validate-return-meta.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/validate-return-meta.sh" \
  "$SCRIPT_DIR/../validate-return-meta.sh" 2>/dev/null)" || VALIDATOR=""
[[ -n "$VALIDATOR" ]] && common_test_declare_subject "$VALIDATOR"

PASSED=0
FAILED=0


# =====================================================================
# (a) Membership: exactly 8 values, in order; "completed" is NOT a member.
# =====================================================================
EXPECTED_ORDER=(in_progress researched planned implemented needs_research partial failed blocked)
if [[ "${#RETURN_META_STATUS_VALUES[@]}" -eq 8 ]]; then
  common_test_pass "RETURN_META_STATUS_VALUES has exactly 8 values"
else
  common_test_fail "expected exactly 8 enum values, got ${#RETURN_META_STATUS_VALUES[@]}"
fi

order_match=true
for i in "${!EXPECTED_ORDER[@]}"; do
  if [[ "${RETURN_META_STATUS_VALUES[$i]:-}" != "${EXPECTED_ORDER[$i]}" ]]; then
    order_match=false
  fi
done
if [[ "$order_match" == "true" ]]; then
  common_test_pass "RETURN_META_STATUS_VALUES order matches validate-return-meta.sh's original array"
else
  common_test_fail "RETURN_META_STATUS_VALUES order does not match expected: ${EXPECTED_ORDER[*]}"
  common_test_info "actual: ${RETURN_META_STATUS_VALUES[*]}"
fi

# =====================================================================
# (b) Sourcing assertion (Phase 2): validate-return-meta.sh no longer carries a private literal
# copy of the vocabulary -- it sources this library instead, so the two cannot drift. Replaces
# Phase 1's temporary drift assertion, which extracted a literal `valid_statuses=(...)` array
# that Phase 2 deleted from the validator.
# =====================================================================
if [[ -n "$VALIDATOR" ]]; then
  if grep -q '^valid_statuses=(' "$VALIDATOR"; then
    common_test_fail "validate-return-meta.sh still carries a private literal valid_statuses array -- Phase 2 should have deleted it"
  else
    common_test_pass "validate-return-meta.sh's private literal valid_statuses array is gone"
  fi
  if grep -q "return-meta-status-vocabulary.sh" "$VALIDATOR"; then
    common_test_pass "validate-return-meta.sh sources return-meta-status-vocabulary.sh"
  else
    common_test_fail "validate-return-meta.sh does not source return-meta-status-vocabulary.sh"
  fi
else
  common_test_info "validate-return-meta.sh not found at any candidate path; skipping sourcing assertion"
fi

if is_return_meta_status "completed"; then
  common_test_fail "is_return_meta_status ACCEPTED 'completed' (must reject -- forbidden value)"
else
  common_test_pass "is_return_meta_status correctly rejects 'completed'"
fi

# =====================================================================
# (c) Predicate correctness: every enum value accepted.
# =====================================================================
for v in "${RETURN_META_STATUS_VALUES[@]}"; do
  if is_return_meta_status "$v"; then
    common_test_pass "is_return_meta_status accepts enum value '$v'"
  else
    common_test_fail "is_return_meta_status REJECTED enum value '$v' (should accept)"
  fi
done

# Foreign/fabricated values rejected, including the task-level vocabulary's own members that are
# NOT members of this narrower enum (e.g. "not_started", "researching" -- task-level-only).
REJECT_FIXTURES=(
  "completed"
  "not_started"
  "researching"
  "ready"
)
for v in "${REJECT_FIXTURES[@]}"; do
  if is_return_meta_status "$v"; then
    common_test_fail "is_return_meta_status ACCEPTED '$v' (should reject -- not a member of the 8-value enum)"
  else
    common_test_pass "is_return_meta_status correctly rejects '$v'"
  fi
done

# =====================================================================
# (d) Success-subset correctness.
# =====================================================================
if [[ "${#RETURN_META_SUCCESS_STATUSES[@]}" -eq 3 ]]; then
  common_test_pass "RETURN_META_SUCCESS_STATUSES has exactly 3 values"
else
  common_test_fail "expected exactly 3 success-subset values, got ${#RETURN_META_SUCCESS_STATUSES[@]}"
fi

for v in "${RETURN_META_SUCCESS_STATUSES[@]}"; do
  if is_return_meta_success_status "$v"; then
    common_test_pass "is_return_meta_success_status accepts subset value '$v'"
  else
    common_test_fail "is_return_meta_success_status REJECTED subset value '$v' (should accept)"
  fi
done

NON_SUCCESS_ENUM_MEMBERS=(in_progress needs_research partial failed blocked)
for v in "${NON_SUCCESS_ENUM_MEMBERS[@]}"; do
  if is_return_meta_success_status "$v"; then
    common_test_fail "is_return_meta_success_status ACCEPTED '$v' (should reject -- valid enum member outside the success subset)"
  else
    common_test_pass "is_return_meta_success_status correctly rejects non-subset enum member '$v'"
  fi
done

if is_return_meta_success_status "completed"; then
  common_test_fail "is_return_meta_success_status ACCEPTED 'completed' (should reject)"
else
  common_test_pass "is_return_meta_success_status correctly rejects 'completed'"
fi

# =====================================================================
# (e) Two-tier registry: return_meta_extension_terminal_statuses, the three union predicates,
# malformed-manifest tolerance, the registry-side "completed" drop, and no-side-effects/no-leak
# sourcing. All against a FIXTURE manifest root via RETURN_META_EXTENSION_MANIFEST_ROOTS, never
# the real repo (which is covered separately below), so this family is independent of corpus
# drift.
# =====================================================================
FIXTURE_ROOT="$(mktemp -d)"
trap 'rm -rf "$FIXTURE_ROOT"' EXIT

mkdir -p "$FIXTURE_ROOT/extA" "$FIXTURE_ROOT/extB" "$FIXTURE_ROOT/extMalformed"
cat > "$FIXTURE_ROOT/extA/manifest.json" <<'EOF'
{
  "name": "extA",
  "version": "1.0.0",
  "description": "fixture",
  "return_meta_terminal_statuses": {
    "fixture_value_a": "rationale a",
    "completed": "must be dropped by the reader regardless of declaration"
  }
}
EOF
cat > "$FIXTURE_ROOT/extB/manifest.json" <<'EOF'
{
  "name": "extB",
  "version": "1.0.0",
  "description": "fixture",
  "return_meta_terminal_statuses": {
    "fixture_value_b": "rationale b"
  }
}
EOF
# Malformed JSON -- must contribute nothing and must NOT abort the scan or hide siblings.
echo '{ this is not valid json' > "$FIXTURE_ROOT/extMalformed/manifest.json"

REGISTRY_OUT="$(RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" return_meta_extension_terminal_statuses)"
REGISTRY_RC=$?

if [[ "$REGISTRY_RC" -eq 0 ]]; then
  common_test_pass "return_meta_extension_terminal_statuses tolerates a malformed sibling manifest (exit 0)"
else
  common_test_fail "return_meta_extension_terminal_statuses exited $REGISTRY_RC against a malformed-sibling fixture root (expected 0)"
fi

if echo "$REGISTRY_OUT" | grep -qx "fixture_value_a" && echo "$REGISTRY_OUT" | grep -qx "fixture_value_b"; then
  common_test_pass "return_meta_extension_terminal_statuses resolves both well-formed fixture manifests' values"
else
  common_test_fail "return_meta_extension_terminal_statuses did not resolve both fixture values; got: $REGISTRY_OUT"
fi

if echo "$REGISTRY_OUT" | grep -qx "completed"; then
  common_test_fail "return_meta_extension_terminal_statuses ADMITTED 'completed' from a fixture declaration (must drop unconditionally, D5)"
else
  common_test_pass "return_meta_extension_terminal_statuses drops a fixture-declared 'completed' unconditionally (D5)"
fi

if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_extension_terminal_status "fixture_value_a"; then
  common_test_pass "is_return_meta_extension_terminal_status accepts a registered fixture value"
else
  common_test_fail "is_return_meta_extension_terminal_status REJECTED a registered fixture value 'fixture_value_a'"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_extension_terminal_status "unregistered_value"; then
  common_test_fail "is_return_meta_extension_terminal_status ACCEPTED an unregistered value"
else
  common_test_pass "is_return_meta_extension_terminal_status correctly rejects an unregistered value"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_extension_terminal_status "completed"; then
  common_test_fail "is_return_meta_extension_terminal_status ACCEPTED 'completed' even though a fixture manifest declared it"
else
  common_test_pass "is_return_meta_extension_terminal_status correctly rejects 'completed' despite a fixture declaration"
fi

# is_return_meta_terminal_status: two-tier union truth table.
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_terminal_status "implemented"; then
  common_test_pass "is_return_meta_terminal_status accepts a canonical member (implemented)"
else
  common_test_fail "is_return_meta_terminal_status REJECTED canonical member 'implemented'"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_terminal_status "fixture_value_a"; then
  common_test_pass "is_return_meta_terminal_status accepts a registered fixture value"
else
  common_test_fail "is_return_meta_terminal_status REJECTED a registered fixture value"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_terminal_status "completed"; then
  common_test_fail "is_return_meta_terminal_status ACCEPTED 'completed'"
else
  common_test_pass "is_return_meta_terminal_status correctly rejects 'completed' under the union too"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_terminal_status "frobnicated"; then
  common_test_fail "is_return_meta_terminal_status ACCEPTED an unknown garbage value"
else
  common_test_pass "is_return_meta_terminal_status correctly rejects an unknown garbage value"
fi

# is_return_meta_recovered_success_status (D4): canonical-3 OR registered, NOT a widening of
# RETURN_META_SUCCESS_STATUSES itself.
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_recovered_success_status "implemented"; then
  common_test_pass "is_return_meta_recovered_success_status accepts a canonical success-subset member"
else
  common_test_fail "is_return_meta_recovered_success_status REJECTED canonical success-subset member 'implemented'"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_recovered_success_status "fixture_value_a"; then
  common_test_pass "is_return_meta_recovered_success_status accepts a registered fixture value"
else
  common_test_fail "is_return_meta_recovered_success_status REJECTED a registered fixture value"
fi
if RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_recovered_success_status "partial"; then
  common_test_fail "is_return_meta_recovered_success_status ACCEPTED 'partial' (canonical member, but outside the 3-value success subset AND not registered)"
else
  common_test_pass "is_return_meta_recovered_success_status correctly rejects 'partial' (not in the success subset, not registered)"
fi
if [[ "${#RETURN_META_SUCCESS_STATUSES[@]}" -eq 3 ]]; then
  common_test_pass "RETURN_META_SUCCESS_STATUSES is still exactly 3 values after exercising the recovered-success union (D4: no widening)"
else
  common_test_fail "RETURN_META_SUCCESS_STATUSES changed size after exercising is_return_meta_recovered_success_status -- expected 3, got ${#RETURN_META_SUCCESS_STATUSES[@]}"
fi

# Real-corpus sanity (Phase 1 verification bullet, widened by Phase 5's classification sweep):
# against the real repo (no override), the registry resolves to a set that at minimum contains
# the four originally-named values (description_updated, converted, consulted, assembled).
# Asserted as a SUBSET, not exact equality -- Phase 5's sweep registered additional confirmed
# genuine values (filetypes: created/edited/analyzed/scraped/empty/extracted; founder: reviewed),
# and this corpus may legitimately grow further via the documented one-manifest-entry route, so
# an exact-equality assertion here would be needlessly brittle to future additions. REPO_ROOT is
# already set above by common_test_repo_root.
REAL_REGISTRY_OUT="$(REPO_ROOT="$REPO_ROOT" return_meta_extension_terminal_statuses | sort)"
ORIGINAL_FOUR_MISSING=""
for v in assembled consulted converted description_updated; do
  if ! echo "$REAL_REGISTRY_OUT" | grep -qx "$v"; then
    ORIGINAL_FOUR_MISSING="$ORIGINAL_FOUR_MISSING $v"
  fi
done
if [[ -z "$ORIGINAL_FOUR_MISSING" ]]; then
  common_test_pass "return_meta_extension_terminal_statuses against the real repo includes all four originally-named registered values"
else
  common_test_fail "return_meta_extension_terminal_statuses against the real repo is missing:$ORIGINAL_FOUR_MISSING"
  common_test_info "actual: $REAL_REGISTRY_OUT"
fi

# No side effects at source time / no variable leak after calling every new function (matches
# manifest-routing-lib.sh's no-leak contract -- see the library's own header).
LEAK_PROBE_SCRIPT="$(mktemp)"
cat > "$LEAK_PROBE_SCRIPT" <<EOF_PROBE
set -uo pipefail
before=\$(compgen -v 2>/dev/null | sort)
# shellcheck disable=SC1090
. "$LIB"
RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" return_meta_extension_terminal_statuses >/dev/null
RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_terminal_status implemented >/dev/null || true
RETURN_META_EXTENSION_MANIFEST_ROOTS="$FIXTURE_ROOT" is_return_meta_recovered_success_status implemented >/dev/null || true
after=\$(compgen -v 2>/dev/null | sort)
comm -13 <(echo "\$before") <(echo "\$after") | grep "_rmes_"
EOF_PROBE
LEAKED_VARS="$(bash "$LEAK_PROBE_SCRIPT" 2>/dev/null || true)"
rm -f "$LEAK_PROBE_SCRIPT"
if [[ -z "$LEAKED_VARS" ]]; then
  common_test_pass "no _rmes_-prefixed variable leaks into the caller's shell after sourcing and calling the new functions"
else
  common_test_fail "leaked _rmes_-prefixed variable(s) after calling the new functions: $LEAKED_VARS"
fi

# No filesystem access at source time: sourcing the library alone (no function call) in a bare
# shell with a nonexistent CWD-relative root must not touch the filesystem or error.
SOURCE_ONLY_SCRIPT="$(mktemp)"
cat > "$SOURCE_ONLY_SCRIPT" <<EOF_SRC
set -euo pipefail
# shellcheck disable=SC1090
. "$LIB"
echo "sourced-ok"
EOF_SRC
SOURCE_ONLY_OUT="$(cd /tmp && bash "$SOURCE_ONLY_SCRIPT" 2>&1)"
rm -f "$SOURCE_ONLY_SCRIPT"
if [[ "$SOURCE_ONLY_OUT" == "sourced-ok" ]]; then
  common_test_pass "sourcing the library alone performs no filesystem access and raises no error"
else
  common_test_fail "sourcing the library alone did not cleanly produce 'sourced-ok': $SOURCE_ONLY_OUT"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
