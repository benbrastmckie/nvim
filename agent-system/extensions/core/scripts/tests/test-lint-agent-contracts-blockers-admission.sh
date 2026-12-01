#!/usr/bin/env bash
# test-lint-agent-contracts-blockers-admission.sh - Fixture-driven regression suite for Check O
# (handoff-blockers admission-prose presence) in lint-agent-contracts.sh.
#
# Check O verifies that every derived handoff writer's bounded handoff-writing section (the same
# section Check J already locates) carries the canonical admission paragraph from
# context/contracts/handoff-blockers-admission.md, read at runtime via `grep -F` on a
# distinctive anchor substring -- never a hardcoded copy independent of the fragment. This suite
# mirrors test-lint-agent-contracts-handoff-section.sh's structure: isolated `mktemp -d` scratch
# repo trees, fixtures run against the REAL unmodified lint via `REPO_ROOT=<scratch>`, one
# assertion per case, exit 0 on all-pass.
#
# Six fixture cases, across two scratch trees:
#   MAIN tree (fragment present and anchor-bearing):
#   1. writer carrying the paragraph inside its handoff section    -> PASS
#   2. writer missing the paragraph entirely                       -> FAIL
#   3. writer carrying the paragraph OUTSIDE the bounded handoff
#      section (in a later, unrelated section)                     -> FAIL -- this is the
#      section-scoping regression the check exists to hold, mirroring Check J's own case 4.
#   4. a "never write one" research-agent contract                 -> skipped (neither PASS nor
#      FAIL), mirroring Check J's own case 5.
#   MISSING-FRAGMENT tree (no fragment file at all):
#   5. any writer                                                   -> FAIL, naming "canonical
#      fragment not found".
#   ANCHOR-LESS-FRAGMENT tree (fragment file present but lacking the anchor substring):
#   6. any writer                                                   -> FAIL, naming "could not
#      extract the admission-paragraph anchor".
#
# The anchor text embedded in MAIN-tree fixtures is extracted from the COPIED fragment at test-
# build time (the same `grep -F 'The engine that routes a'` the lint itself uses), not retyped
# independently -- so this suite tracks the fragment's actual wording rather than a frozen copy
# that could silently drift from it.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
LINT_SRC="$SCRIPT_DIR/../lint/lint-agent-contracts.sh"
FRAGMENT_SRC="$SCRIPT_DIR/../../context/contracts/no-task-references-bullet.md"
ARTIFACTS_FRAGMENT_SRC="$SCRIPT_DIR/../../context/contracts/return-meta-artifacts-template.md"
STATUS_LIB_SRC="$SCRIPT_DIR/../lib/return-meta-status-vocabulary.sh"
PLAN_STATUS_OWNERSHIP_FRAGMENT_SRC="$SCRIPT_DIR/../../context/contracts/plan-status-ownership.md"
BOUNDED_WAIT_FRAGMENT_SRC="$SCRIPT_DIR/../../context/patterns/bounded-build-waiter.md"
ADMISSION_FRAGMENT_SRC="$SCRIPT_DIR/../../context/contracts/handoff-blockers-admission.md"

PASSED=0
FAILED=0

for req in "$LINT_SRC" "$FRAGMENT_SRC" "$ARTIFACTS_FRAGMENT_SRC" "$STATUS_LIB_SRC" \
           "$PLAN_STATUS_OWNERSHIP_FRAGMENT_SRC" "$BOUNDED_WAIT_FRAGMENT_SRC" \
           "$ADMISSION_FRAGMENT_SRC"; do
  if [ ! -f "$req" ]; then
    echo "ERROR: expected required file at $req" >&2
    exit 1
  fi
done

# Extracted once, from the REAL source fragment, so the fixture content below tracks the
# fragment's actual current wording rather than a frozen retyped copy.
REAL_ANCHOR="$(grep -F 'The engine that routes a' "$ADMISSION_FRAGMENT_SRC" | head -n1)"
if [ -z "$REAL_ANCHOR" ]; then
  echo "ERROR: could not extract anchor from real fragment at $ADMISSION_FRAGMENT_SRC" >&2
  exit 1
fi

build_shared_dirs() {
  local root="$1"
  mkdir -p "$root/agent-system/extensions/core/context/contracts"
  mkdir -p "$root/agent-system/extensions/core/context/patterns"
  mkdir -p "$root/agent-system/extensions/core/docs/reference/standards"
  mkdir -p "$root/agent-system/extensions/core/scripts/lib"
  mkdir -p "$root/agent-system/extensions/fixture/agents"
  cp "$FRAGMENT_SRC" "$root/agent-system/extensions/core/context/contracts/no-task-references-bullet.md"
  cp "$ARTIFACTS_FRAGMENT_SRC" "$root/agent-system/extensions/core/context/contracts/return-meta-artifacts-template.md"
  cp "$STATUS_LIB_SRC" "$root/agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh"
  cp "$PLAN_STATUS_OWNERSHIP_FRAGMENT_SRC" "$root/agent-system/extensions/core/context/contracts/plan-status-ownership.md"
  cp "$BOUNDED_WAIT_FRAGMENT_SRC" "$root/agent-system/extensions/core/context/patterns/bounded-build-waiter.md"
}

# ── MAIN tree: fragment present and anchor-bearing (cases 1-4) ─────────────────────────────
build_main_tree() {
  local root="$1"
  build_shared_dirs "$root"
  cp "$ADMISSION_FRAGMENT_SRC" "$root/agent-system/extensions/core/context/contracts/handoff-blockers-admission.md"

  local fx="$root/agent-system/extensions/fixture/agents"

  # Case 1: writer carrying the paragraph inside its handoff section -> PASS
  cat > "$fx/case1-inside-agent.md" << EOF
---
name: case1-inside-agent
description: fixture
model: sonnet
---
# Fixture agent

### \`.orchestrator-handoff.json\` (orchestrator-mode dispatches)

Write this file always. \`artifacts[]\` entries MUST use that schema's {type, path, summary}
object shape, never a bare path string.

${REAL_ANCHOR}

### Stage 6: Create Implementation Summary

Write the summary file.
EOF

  # Case 2: writer missing the paragraph entirely -> FAIL
  cat > "$fx/case2-missing-agent.md" << 'EOF'
---
name: case2-missing-agent
description: fixture
model: sonnet
---
# Fixture agent

### `.orchestrator-handoff.json` (orchestrator-mode dispatches)

Write this file always. `artifacts[]` entries MUST use that schema's {type, path, summary}
object shape, never a bare path string.

### Stage 6: Create Implementation Summary

Write the summary file.
EOF

  # Case 3: writer carrying the paragraph OUTSIDE the bounded handoff section -- the
  # section-scoping regression this check exists to hold, mirroring Check J's own case 4
  # (correct content present, but in the wrong place).
  cat > "$fx/case3-outside-agent.md" << EOF
---
name: case3-outside-agent
description: fixture
model: sonnet
---
# Fixture agent

### \`.orchestrator-handoff.json\` (orchestrator-mode dispatches)

Write this file always. \`artifacts[]\` entries MUST use that schema's {type, path, summary}
object shape, never a bare path string.

### Stage 6: Create Implementation Summary

Write the summary file. ${REAL_ANCHOR}
EOF

  # Case 4: a "never write one" research-agent contract -> skipped, never failed.
  cat > "$fx/case4-researchagent-agent.md" << 'EOF'
---
name: case4-researchagent-agent
description: fixture
model: sonnet
---
# Fixture agent

### `.orchestrator-handoff.json` — research agents never write one

Research agents are explicitly prohibited from writing this file in any mode.
EOF
}

# ── MISSING-FRAGMENT tree: no fragment file at all (case 5) ────────────────────────────────
build_missing_fragment_tree() {
  local root="$1"
  build_shared_dirs "$root"
  # Deliberately no handoff-blockers-admission.md written into this tree.

  local fx="$root/agent-system/extensions/fixture/agents"
  cat > "$fx/case5-anywriter-agent.md" << EOF
---
name: case5-anywriter-agent
description: fixture
model: sonnet
---
# Fixture agent

### \`.orchestrator-handoff.json\` (orchestrator-mode dispatches)

Write this file always. \`artifacts[]\` entries MUST use that schema's {type, path, summary}
object shape, never a bare path string.

${REAL_ANCHOR}
EOF
}

# ── ANCHOR-LESS-FRAGMENT tree: fragment file present but lacking the anchor (case 6) ───────
build_anchorless_fragment_tree() {
  local root="$1"
  build_shared_dirs "$root"
  cat > "$root/agent-system/extensions/core/context/contracts/handoff-blockers-admission.md" << 'EOF'
# Handoff Blockers Admission Criterion (Canonical Fragment)

This fixture fragment deliberately carries no anchor substring, to exercise the
extraction-failure path.
EOF

  local fx="$root/agent-system/extensions/fixture/agents"
  cat > "$fx/case6-anywriter-agent.md" << EOF
---
name: case6-anywriter-agent
description: fixture
model: sonnet
---
# Fixture agent

### \`.orchestrator-handoff.json\` (orchestrator-mode dispatches)

Write this file always. \`artifacts[]\` entries MUST use that schema's {type, path, summary}
object shape, never a bare path string.

${REAL_ANCHOR}
EOF
}

run_lint() {
  local root="$1"
  REPO_ROOT="$root" bash "$LINT_SRC" --verbose 2>&1
}

common_test_info "=== Building MAIN fixture tree (cases 1-4) and running real, unmodified lint-agent-contracts.sh ==="
MAIN_ROOT="$(mktemp -d)"
build_main_tree "$MAIN_ROOT"
main_out="$(run_lint "$MAIN_ROOT")"

# All assertions below are scoped to Check O's own section of the output, found by line range
# (mirrors test-lint-agent-contracts-handoff-section.sh's own Check-J-scoping precedent).
check_o_section="$(echo "$main_out" | sed -n '/--- Check O:/,/^--- Check \|^========/p' | sed '$d')"

if echo "$check_o_section" | grep -qF "case1-inside-agent.md: handoff-writing section carries the admission-prose paragraph"; then
  common_test_pass "(1) writer carrying the paragraph inside its handoff section PASSes Check O"
else
  common_test_fail "(1) expected a Check O PASS for case1-inside-agent.md"
fi

if echo "$check_o_section" | grep -qF "case2-missing-agent.md" \
   && echo "$check_o_section" | grep -F "case2-missing-agent.md" | grep -q '\[FAIL\]' \
   && echo "$check_o_section" | grep -F "case2-missing-agent.md" | grep -qF "does not carry the admission-prose paragraph"; then
  common_test_pass "(2) writer missing the paragraph entirely FAILs Check O"
else
  common_test_fail "(2) expected a named Check O FAIL for case2-missing-agent.md"
fi

if echo "$check_o_section" | grep -qF "case3-outside-agent.md" \
   && echo "$check_o_section" | grep -F "case3-outside-agent.md" | grep -q '\[FAIL\]' \
   && echo "$check_o_section" | grep -F "case3-outside-agent.md" | grep -qF "does not carry the admission-prose paragraph"; then
  common_test_pass "(3) writer carrying the paragraph OUTSIDE the bounded handoff section still FAILs Check O (section-scoping regression closed)"
else
  common_test_fail "(3) expected a named Check O FAIL for case3-outside-agent.md despite the paragraph appearing later in the file"
fi

# Case 4's filename legitimately appears in a "Checking ..." INFO line (unconditional for any
# candidate under --verbose); the assertion is that NEITHER a [PASS] NOR a [FAIL] line names
# this file -- it must be a decided skip, never a scored outcome in either direction.
case4_lines="$(echo "$check_o_section" | grep -F "case4-researchagent-agent.md")"
if echo "$case4_lines" | grep -qF "is a 'never write one' non-writer contract -- skipped" \
   && ! echo "$case4_lines" | grep -qE '\[PASS\]|\[FAIL\]'; then
  common_test_pass "(4) 'never write one' research-agent contract is a decided skip -- no Check O PASS/FAIL line names it"
else
  common_test_fail "(4) expected case4-researchagent-agent.md to produce only the non-writer skip INFO line, with no [PASS]/[FAIL] line"
fi

rm -rf "$MAIN_ROOT"

common_test_info "=== Building MISSING-FRAGMENT fixture tree (case 5) and running real, unmodified lint-agent-contracts.sh ==="
MISSING_ROOT="$(mktemp -d)"
build_missing_fragment_tree "$MISSING_ROOT"
missing_out="$(run_lint "$MISSING_ROOT")"
missing_check_o_section="$(echo "$missing_out" | sed -n '/--- Check O:/,/^--- Check \|^========/p' | sed '$d')"

if echo "$missing_check_o_section" | grep -q '\[FAIL\]' \
   && echo "$missing_check_o_section" | grep -qF "canonical fragment not found"; then
  common_test_pass "(5) a missing fragment file FAILs Check O, naming the fragment-not-found condition"
else
  common_test_fail "(5) expected Check O to FAIL with a named fragment-not-found message when the fragment file is absent"
fi

rm -rf "$MISSING_ROOT"

common_test_info "=== Building ANCHOR-LESS-FRAGMENT fixture tree (case 6) and running real, unmodified lint-agent-contracts.sh ==="
ANCHORLESS_ROOT="$(mktemp -d)"
build_anchorless_fragment_tree "$ANCHORLESS_ROOT"
anchorless_out="$(run_lint "$ANCHORLESS_ROOT")"
anchorless_check_o_section="$(echo "$anchorless_out" | sed -n '/--- Check O:/,/^--- Check \|^========/p' | sed '$d')"

if echo "$anchorless_check_o_section" | grep -q '\[FAIL\]' \
   && echo "$anchorless_check_o_section" | grep -qF "could not extract the admission-paragraph anchor"; then
  common_test_pass "(6) a fragment file present but lacking the anchor FAILs Check O, naming the extraction-failure condition"
else
  common_test_fail "(6) expected Check O to FAIL with a named anchor-extraction-failure message when the fragment carries no anchor"
fi

rm -rf "$ANCHORLESS_ROOT"

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1
