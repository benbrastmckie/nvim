#!/usr/bin/env bash
# test-lint-postflight-boundary.sh - Both-polarity fixture test for the section-presence check
# added to scripts/lint/lint-postflight-boundary.sh: a delegating skill missing the
# "## MUST NOT (Postflight Boundary)" heading must fail the lint (exit non-zero); the same skill
# with the section present must pass (exit 0).
#
# This closes a real gap the shared-skill-stage-skeleton report found: 28/91 skills carried the
# exact heading and 32/91 carried any MUST NOT heading, but the lint itself never asserted
# section PRESENCE -- only pattern ABSENCE within an already-found postflight section. A skill
# missing the section entirely produced a silent pass, not a loud failure.
#
# Structural model: test-postflight-marker-schema.sh (mktemp -d workdir, deploy-tree-first /
# source-store-fallback candidate resolution, pass()/fail()/info() helpers, exit 0 all-pass /
# 1 any-fail / 2 environment error).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this suite supports: the
# source-store copy (agent-system/extensions/core/scripts/tests/) and the deployed copy
# (.claude/scripts/tests/), which sit at different depths below the repo root. A single
# fixed levels-up count cannot be correct for both depths at once, so resolve via the git
# worktree root first (depth-independent) and only fall back to the fixed-depth guess
# (matching the source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LINT_SCRIPT="$(common_test_resolve_subject "lint-postflight-boundary.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lint/lint-postflight-boundary.sh" \
  "$SCRIPT_DIR/../lint/lint-postflight-boundary.sh")" || exit 2
common_test_declare_subject "$LINT_SCRIPT"

PASSED=0
FAILED=0


common_test_workdir_init

# A minimal synthetic DELEGATING skill (matches the tightened does_skill_delegate() predicate via
# `subagent_type:`), with no MUST NOT section of any kind.
SYNTHETIC_NO_SECTION="$WORKDIR/skill-synthetic-no-section.md"
cat > "$SYNTHETIC_NO_SECTION" << 'EOF'
---
name: skill-synthetic-no-section
description: Synthetic fixture skill for test-lint-postflight-boundary.sh
---

# Synthetic Skill

## Execution Flow

### Stage 5: Invoke Subagent

```
Tool: Agent
Parameters:
  - subagent_type: "general-research-agent"
```

### Stage 6: Postflight

Read metadata and update status.

## Return Format

Returns a brief text summary.
EOF

# =====================================================================
# Case 1 (negative polarity): delegating skill WITHOUT the section -> lint must fail (non-zero)
# =====================================================================
common_test_info "=== negative case: missing section ==="

if bash "$LINT_SCRIPT" "$SYNTHETIC_NO_SECTION" >/tmp/lint-neg-out.$$ 2>&1; then
  common_test_fail "lint exited 0 for a delegating skill missing the MUST NOT (Postflight Boundary) section (expected non-zero)"
else
  common_test_pass "lint exited non-zero for a delegating skill missing the section"
fi

if grep -q "missing '## MUST NOT (Postflight Boundary)' section" /tmp/lint-neg-out.$$; then
  common_test_pass "lint names the specific missing-section violation"
else
  common_test_fail "lint output did not name the missing-section violation"
fi
rm -f /tmp/lint-neg-out.$$

# =====================================================================
# Case 2 (positive polarity): same skill WITH the section -> lint must pass (exit 0)
# =====================================================================
common_test_info "=== positive case: section present ==="

SYNTHETIC_WITH_SECTION="$WORKDIR/skill-synthetic-with-section.md"
cat > "$SYNTHETIC_WITH_SECTION" << 'EOF'
---
name: skill-synthetic-with-section
description: Synthetic fixture skill for test-lint-postflight-boundary.sh
---

# Synthetic Skill

## Execution Flow

### Stage 5: Invoke Subagent

```
Tool: Agent
Parameters:
  - subagent_type: "general-research-agent"
```

### Stage 6: Postflight

Read metadata and update status.

## MUST NOT (Postflight Boundary)

After the agent returns, this skill MUST NOT:

1. **Edit source files** - All work is done by agent

The postflight phase is LIMITED TO:
- Reading agent metadata file

## Return Format

Returns a brief text summary.
EOF

if bash "$LINT_SCRIPT" "$SYNTHETIC_WITH_SECTION" >/tmp/lint-pos-out.$$ 2>&1; then
  common_test_pass "lint exited 0 for a delegating skill with the section present"
else
  common_test_fail "lint exited non-zero for a delegating skill WITH the section present (unexpected):
$(cat /tmp/lint-pos-out.$$)"
fi
rm -f /tmp/lint-pos-out.$$

# =====================================================================
# Case 3 (control): a non-delegating synthetic skill without the section must NOT be flagged
# (the section-presence check is gated behind does_skill_delegate(), like the pattern checks).
# =====================================================================
common_test_info "=== control case: non-delegating skill, no section, must be skipped ==="

SYNTHETIC_NON_DELEGATING="$WORKDIR/skill-synthetic-direct-exec.md"
cat > "$SYNTHETIC_NON_DELEGATING" << 'EOF'
---
name: skill-synthetic-direct-exec
description: Synthetic fixture skill for test-lint-postflight-boundary.sh
---

# Synthetic Skill

Direct execution skill. Executes inline without spawning a subagent.

## Execution Flow

### Stage 1: Do the work directly

No delegation of any kind.
EOF

if bash "$LINT_SCRIPT" "$SYNTHETIC_NON_DELEGATING" >/tmp/lint-ctrl-out.$$ 2>&1; then
  common_test_pass "lint exited 0 for a non-delegating skill lacking the section (correctly skipped)"
else
  common_test_fail "lint exited non-zero for a non-delegating skill (should be skipped, not flagged):
$(cat /tmp/lint-ctrl-out.$$)"
fi
rm -f /tmp/lint-ctrl-out.$$

# =====================================================================
# Case 4 (real target, fail-open regression guard): skill-orchestrate/SKILL.md -- the four-move
# loop rewrite (see docs/architecture/orchestrate-state-machine.md) abandoned the deleted
# single-task engine's "### Stage N" numbering entirely, which is exactly the shape
# check_postflight_violations()'s ^### Stage [6-9]|^### Stage 1[0-9] heading heuristic used to
# locate a postflight section by. Without a heading that heuristic can still match, the
# section-content scan silently SKIPs (verbose-only, exit 0, no violations found) even though
# has_postflight_boundary_section()'s separate, loud presence check still runs -- this case
# proves BOTH halves fire correctly against the real, live file rather than being fooled by the
# rewrite's new heading shape.
# =====================================================================
common_test_info "=== real target: skill-orchestrate/SKILL.md is not silently SKIPped ==="

ORCH_SKILL="$(common_test_resolve_subject "skill-orchestrate/SKILL.md" "deploy-tree-first" \
  "$REPO_ROOT/.claude/skills/skill-orchestrate/SKILL.md" \
  "$REPO_ROOT/agent-system/extensions/core/skills/skill-orchestrate/SKILL.md")" || ORCH_SKILL=""
[[ -n "$ORCH_SKILL" ]] && common_test_declare_subject "$ORCH_SKILL"

if [[ -z "$ORCH_SKILL" ]]; then
  common_test_fail "skill-orchestrate/SKILL.md not found at any candidate path -- cannot run the real-target case"
else
  real_out="$(bash "$LINT_SCRIPT" --verbose "$ORCH_SKILL" 2>&1)"
  real_exit=$?
  if [[ "$real_exit" -eq 0 ]]; then
    common_test_pass "lint exits 0 for the real skill-orchestrate/SKILL.md"
  else
    common_test_fail "lint exited non-zero for the real skill-orchestrate/SKILL.md:
$real_out"
  fi
  if echo "$real_out" | grep -q '\[SKIP\] No postflight section found'; then
    common_test_fail "skill-orchestrate/SKILL.md is silently SKIPped (No postflight section found) -- the fail-open gap has regressed"
  else
    common_test_pass "skill-orchestrate/SKILL.md is not reported as SKIPped"
  fi
fi

# =====================================================================
# Case 5 (Class 2 pathspec regression guard, independent of the lint script under test above):
# skill-meta/SKILL.md's and commands/task.md's documented "Postflight Git Commit" blocks must
# each still name a `.return-meta.json` path in their commit pathspec -- the widening a future
# edit could silently narrow back out, stranding a newly-created task's `.return-meta.json` as
# untracked residue again (see context/standards/working-tree-residue-disposition.md's Class 2
# row). A grep-based pin, not a lint-script assertion: this suite's subject under test is
# lint-postflight-boundary.sh, but this case pins the OTHER file this record found adjacent to
# it (the postflight commit pathspec itself), the same both-polarity-fixture idiom this suite
# already uses for a real-target regression above.
# =====================================================================
common_test_info "=== Class 2 regression guard: widened .return-meta.json pathspec stays documented ==="

SKILL_META_MD="$(common_test_resolve_subject "skill-meta/SKILL.md" "source-store" \
  "$REPO_ROOT/.claude/skills/skill-meta/SKILL.md" \
  "$REPO_ROOT/agent-system/extensions/core/skills/skill-meta/SKILL.md")" || SKILL_META_MD=""
[[ -n "$SKILL_META_MD" ]] && common_test_declare_subject "$SKILL_META_MD"

if [[ -z "$SKILL_META_MD" ]]; then
  common_test_fail "skill-meta/SKILL.md not found at any candidate path -- cannot run the Class 2 pathspec guard"
elif grep -A20 'Postflight Git Commit' "$SKILL_META_MD" | grep -q 'return-meta.json'; then
  common_test_pass "skill-meta/SKILL.md's Postflight Git Commit section still names a .return-meta.json path"
else
  common_test_fail "skill-meta/SKILL.md's Postflight Git Commit section no longer names a .return-meta.json path -- Class 2 widening has been narrowed back out"
fi

TASK_MD="$(common_test_resolve_subject "task.md" "source-store" \
  "$REPO_ROOT/.claude/commands/task.md" \
  "$REPO_ROOT/agent-system/extensions/core/commands/task.md")" || TASK_MD=""
[[ -n "$TASK_MD" ]] && common_test_declare_subject "$TASK_MD"

if [[ -z "$TASK_MD" ]]; then
  common_test_fail "commands/task.md not found at any candidate path -- cannot run the Class 2 pathspec guard"
elif grep -A8 '7\. \*\*Git commit\*\*' "$TASK_MD" | grep -q 'return-meta.json'; then
  common_test_pass "commands/task.md's Step 7 git commit block still names a .return-meta.json path"
else
  common_test_fail "commands/task.md's Step 7 git commit block no longer names a .return-meta.json path -- Class 2 widening has been narrowed back out"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
