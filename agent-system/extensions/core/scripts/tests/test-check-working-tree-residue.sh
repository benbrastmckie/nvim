#!/usr/bin/env bash
# test-check-working-tree-residue.sh - Fixture-driven regression suite for
# check-working-tree-residue.sh: an entry of each class attributed correctly, an unattributed
# entry reported by name, an in-flight task directory not reported as residue, a clean tree
# reporting PASS, and a no-side-effects proof (the script writes nothing).
#
# Structural model: test-redeploy-checkpoint-promotion.sh (mktemp -d WORKDIR with an EXIT-trap
# cleanup, pass()/fail()/info() counters via common_test_*, source-store-first resolution for
# the script under test, a real `git init` scratch repo per case since the subject resolves its
# own PROJECT_ROOT via `git rev-parse --show-toplevel` from its own SCRIPT_DIR).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"

SUT="$(common_test_resolve_subject "check-working-tree-residue.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/check-working-tree-residue.sh" \
  "$SOURCE_STORE_SCRIPTS/check-working-tree-residue.sh")" || exit 2
common_test_declare_subject "$SUT"

# Same deploy-tree-first/source-store-fallback pairing as the SUT itself, for the tracked-shape
# scan's own lib dependency -- the fixture repo needs a real copy at the sibling "lib/" position
# so the SUT's own sourcing (which resolves relative to ITS OWN tree root, not this test's) finds
# something real rather than silently running with the ephemeral-class check disabled.
RUNTIME_LIB_SRC="$(dirname "$SUT")/lib/runtime-file-patterns.sh"
if [[ ! -f "$RUNTIME_LIB_SRC" ]]; then
  echo "ERROR: test-check-working-tree-residue.sh: expected sibling lib not found at $RUNTIME_LIB_SRC" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# ─── build_fixture_repo <root>: a real git repo with specs/state.json, the SUT copied in at a
# deployed-shape relative position (.claude/scripts/check-working-tree-residue.sh) so its own
# `git -C "$SCRIPT_DIR" rev-parse --show-toplevel` resolves to this scratch repo, never the real
# one. ─────────────────────────────────────────────────────────────────────────────────────────
build_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  cp "$SUT" "$root/.claude/scripts/check-working-tree-residue.sh"
  chmod +x "$root/.claude/scripts/check-working-tree-residue.sh"
  cp "$RUNTIME_LIB_SRC" "$root/.claude/scripts/lib/runtime-file-patterns.sh"
  jq -n -c '{next_project_number: 99, active_projects: []}' > "$root/specs/state.json"
  git -C "$root" init -q
  git -C "$root" config user.email "test@example.com"
  git -C "$root" config user.name "Test"
  git -C "$root" add -A
  git -C "$root" commit -q -m "seed"
}

add_fixture_entry() { # <root> <num> <name> <status>
  local root="$1" num="$2" name="$3" status="$4"
  local cur
  cur="$(jq -c '.active_projects' "$root/specs/state.json")"
  jq -n -c --argjson prev "$cur" --argjson n "$num" --arg name "$name" --arg s "$status" \
    '{next_project_number: 99, active_projects: ($prev + [{project_number:$n, project_name:$name, status:$s}])}' \
    > "$root/specs/state.json.new"
  mv "$root/specs/state.json.new" "$root/specs/state.json"
}

run_sut() { # <root> [args...]
  local root="$1"; shift
  LAST_OUT="$(cd "$root" && bash .claude/scripts/check-working-tree-residue.sh "$@" 2>&1)"
  LAST_RC=$?
}

# =====================================================================
# Case 1: an entry of each class attributed correctly.
# =====================================================================
common_test_info "=== Case 1: per-class attribution ==="
CASE1_ROOT="$WORKDIR/case1"
build_fixture_repo "$CASE1_ROOT"

# Class 1: a terminal (completed) fixture entry with a modified .return-meta.json and plan file.
mkdir -p "$CASE1_ROOT/specs/001_fixture_done/plans"
echo '{"status":"implemented"}' > "$CASE1_ROOT/specs/001_fixture_done/.return-meta.json"
echo '# plan' > "$CASE1_ROOT/specs/001_fixture_done/plans/01_fixture-plan.md"
git -C "$CASE1_ROOT" add -A && git -C "$CASE1_ROOT" commit -q -m "seed fixture 001"
echo '{"status":"implemented","deploy_pending":false}' > "$CASE1_ROOT/specs/001_fixture_done/.return-meta.json"
add_fixture_entry "$CASE1_ROOT" 1 "fixture_done" "completed"

# Class 2: an untracked directory holding only a bare .return-meta.json.
mkdir -p "$CASE1_ROOT/specs/002_fixture_bare"
echo '{"status":"not_started"}' > "$CASE1_ROOT/specs/002_fixture_bare/.return-meta.json"
add_fixture_entry "$CASE1_ROOT" 2 "fixture_bare" "not_started"

# Class B: an untracked milestone review-handoff file.
mkdir -p "$CASE1_ROOT/specs/milestones"
echo '# handoff' > "$CASE1_ROOT/specs/milestones/M1-review-handoff.md"

# durable-tracked-store: specs/state.json itself is already modified by add_fixture_entry above.

run_sut "$CASE1_ROOT"
if [[ "$LAST_RC" -eq 0 ]]; then
  common_test_pass "Case 1: exits 0"
else
  common_test_fail "Case 1: expected exit 0, got $LAST_RC: $LAST_OUT"
fi
if grep -qE 'class-1 \(finding\)[[:space:]]+[1-9]' <<< "$LAST_OUT"; then
  common_test_pass "Case 1: Class 1 entry attributed"
else
  common_test_fail "Case 1: expected a class-1 finding: $LAST_OUT"
fi
if grep -qE 'class-2 \(finding\)[[:space:]]+[1-9]' <<< "$LAST_OUT"; then
  common_test_pass "Case 1: Class 2 entry attributed"
else
  common_test_fail "Case 1: expected a class-2 finding: $LAST_OUT"
fi
if grep -qE 'class-b \(finding\)[[:space:]]+[1-9]' <<< "$LAST_OUT"; then
  common_test_pass "Case 1: Class B entry attributed"
else
  common_test_fail "Case 1: expected a class-b finding: $LAST_OUT"
fi
if grep -qE 'durable-tracked-store[[:space:]]+[1-9]' <<< "$LAST_OUT"; then
  common_test_pass "Case 1: durable-tracked-store entry attributed, not flagged as a finding"
else
  common_test_fail "Case 1: expected a durable-tracked-store tally: $LAST_OUT"
fi

# =====================================================================
# Case 2: an unattributed entry is reported by name.
# =====================================================================
common_test_info "=== Case 2: unattributed entry reported by name ==="
CASE2_ROOT="$WORKDIR/case2"
build_fixture_repo "$CASE2_ROOT"
echo "stray" > "$CASE2_ROOT/zzz-unknown-residue.txt"
run_sut "$CASE2_ROOT"
if [[ "$LAST_RC" -eq 0 ]] && grep -q "UNATTRIBUTED: zzz-unknown-residue.txt" <<< "$LAST_OUT"; then
  common_test_pass "Case 2: a deliberately planted unknown file is reported by name"
else
  common_test_fail "Case 2: expected UNATTRIBUTED: zzz-unknown-residue.txt, got: $LAST_OUT"
fi

# =====================================================================
# Case 3: an in-flight fixture entry (non-terminal status) is not reported as residue.
# =====================================================================
common_test_info "=== Case 3: in-flight fixture entry, not residue ==="
CASE3_ROOT="$WORKDIR/case3"
build_fixture_repo "$CASE3_ROOT"
mkdir -p "$CASE3_ROOT/specs/003_fixture_inflight/plans"
echo '{"status":"implementing"}' > "$CASE3_ROOT/specs/003_fixture_inflight/.return-meta.json"
echo '# plan' > "$CASE3_ROOT/specs/003_fixture_inflight/plans/01_fixture-plan.md"
git -C "$CASE3_ROOT" add -A && git -C "$CASE3_ROOT" commit -q -m "seed fixture 003"
echo '{"status":"implementing","note":"mid-dispatch"}' > "$CASE3_ROOT/specs/003_fixture_inflight/.return-meta.json"
add_fixture_entry "$CASE3_ROOT" 3 "fixture_inflight" "implementing"
run_sut "$CASE3_ROOT"
if [[ "$LAST_RC" -eq 0 ]] && grep -qE 'in-flight[[:space:]]+[1-9]' <<< "$LAST_OUT" \
   && ! grep -q "UNATTRIBUTED:.*003_fixture_inflight" <<< "$LAST_OUT"; then
  common_test_pass "Case 3: in-flight (non-terminal status) fixture entry attributed as in-flight, not residue"
else
  common_test_fail "Case 3: expected an in-flight tally and no unattributed hit for fixture 003: $LAST_OUT"
fi
if ! grep -qE 'class-1 \(finding\)[[:space:]]+[1-9]' <<< "$LAST_OUT"; then
  common_test_pass "Case 3: no class-1 finding for the in-flight (non-terminal) fixture entry"
else
  common_test_fail "Case 3: in-flight fixture entry incorrectly counted as a class-1 finding: $LAST_OUT"
fi

# =====================================================================
# Case 4: a clean tree reports PASS.
# =====================================================================
common_test_info "=== Case 4: clean tree reports PASS ==="
CASE4_ROOT="$WORKDIR/case4"
build_fixture_repo "$CASE4_ROOT"
run_sut "$CASE4_ROOT"
if [[ "$LAST_RC" -eq 0 ]] && grep -q "PASS -- clean tree, nothing to attribute" <<< "$LAST_OUT"; then
  common_test_pass "Case 4: a clean tree reports the PASS verdict line"
else
  common_test_fail "Case 4: expected the clean-tree PASS line, got: $LAST_OUT"
fi

# =====================================================================
# Case 5: no side effects -- the script writes nothing (working tree byte-identical before/after).
# =====================================================================
common_test_info "=== Case 5: no side effects ==="
CASE5_ROOT="$WORKDIR/case5"
build_fixture_repo "$CASE5_ROOT"
mkdir -p "$CASE5_ROOT/specs/005_fixture_done/plans"
echo '{"status":"implemented"}' > "$CASE5_ROOT/specs/005_fixture_done/.return-meta.json"
echo '# plan' > "$CASE5_ROOT/specs/005_fixture_done/plans/01_fixture-plan.md"
git -C "$CASE5_ROOT" add -A && git -C "$CASE5_ROOT" commit -q -m "seed fixture 005"
echo '{"status":"implemented","x":1}' > "$CASE5_ROOT/specs/005_fixture_done/.return-meta.json"
add_fixture_entry "$CASE5_ROOT" 5 "fixture_done" "completed"
before_hash="$(cd "$CASE5_ROOT" && git status --porcelain | sort | sha256sum)"
before_find="$(find "$CASE5_ROOT" -type f | sort | sha256sum)"
run_sut "$CASE5_ROOT" --quiet
after_hash="$(cd "$CASE5_ROOT" && git status --porcelain | sort | sha256sum)"
after_find="$(find "$CASE5_ROOT" -type f | sort | sha256sum)"
if [[ "$before_hash" == "$after_hash" && "$before_find" == "$after_find" ]]; then
  common_test_pass "Case 5: the script writes nothing (git status and file listing byte-identical before/after)"
else
  common_test_fail "Case 5: working tree or file listing changed across the run"
fi
if [[ "$LAST_RC" -eq 0 ]]; then
  common_test_pass "Case 5: --quiet run exits 0"
else
  common_test_fail "Case 5: expected exit 0 under --quiet, got $LAST_RC"
fi
if ! grep -q "per-class tally" <<< "$LAST_OUT"; then
  common_test_pass "Case 5: --quiet suppresses the per-class tally header"
else
  common_test_fail "Case 5: --quiet unexpectedly printed the per-class tally: $LAST_OUT"
fi

# =====================================================================
# Case 6 (tracked-shape scan, positive): a committed file of an INVENTED, unclassified shape
# under specs/ is named by the new scan, while the script's own exit status is unchanged.
# =====================================================================
common_test_info "=== Case 6: tracked-shape scan names an invented unclassified shape ==="
CASE6_ROOT="$WORKDIR/case6"
build_fixture_repo "$CASE6_ROOT"
mkdir -p "$CASE6_ROOT/specs/006_fixture_shape/zzz-invented-shape"
echo "stray content" > "$CASE6_ROOT/specs/006_fixture_shape/zzz-invented-shape/marker.txt"
git -C "$CASE6_ROOT" add -A && git -C "$CASE6_ROOT" commit -q -m "commit an invented unclassified shape under specs/"
run_sut "$CASE6_ROOT"
if [[ "$LAST_RC" -eq 0 ]]; then
  common_test_pass "Case 6: exit 0 (tracked-shape scan is advisory, never changes exit status)"
else
  common_test_fail "Case 6: expected exit 0, got $LAST_RC: $LAST_OUT"
fi
if grep -q "UNATTRIBUTED (tracked-shape): zzz-invented-shape" <<< "$LAST_OUT"; then
  common_test_pass "Case 6: the invented unclassified shape is named by the tracked-shape scan"
else
  common_test_fail "Case 6: expected 'UNATTRIBUTED (tracked-shape): zzz-invented-shape', got: $LAST_OUT"
fi

# =====================================================================
# Case 7 (tracked-shape scan, negative control): a known durable name (a `reports/` artifact)
# is NOT reported by the tracked-shape scan.
# =====================================================================
common_test_info "=== Case 7: tracked-shape scan does not report a known durable shape ==="
CASE7_ROOT="$WORKDIR/case7"
build_fixture_repo "$CASE7_ROOT"
mkdir -p "$CASE7_ROOT/specs/007_fixture_durable/reports"
echo "# a research report" > "$CASE7_ROOT/specs/007_fixture_durable/reports/01_fixture-report.md"
git -C "$CASE7_ROOT" add -A && git -C "$CASE7_ROOT" commit -q -m "commit a durable reports/ artifact"
run_sut "$CASE7_ROOT"
if [[ "$LAST_RC" -eq 0 ]]; then
  common_test_pass "Case 7: exit 0"
else
  common_test_fail "Case 7: expected exit 0, got $LAST_RC: $LAST_OUT"
fi
if grep -q "UNATTRIBUTED (tracked-shape): reports" <<< "$LAST_OUT"; then
  common_test_fail "Case 7: a durable 'reports' shape was wrongly reported as unattributed: $LAST_OUT"
else
  common_test_pass "Case 7: the durable 'reports' shape is not reported by the tracked-shape scan"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
