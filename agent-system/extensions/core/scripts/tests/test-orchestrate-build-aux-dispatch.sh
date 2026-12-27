#!/usr/bin/env bash
# test-orchestrate-build-aux-dispatch.sh - Fixture suite for orchestrate-build-aux-dispatch.sh,
# proving the fixed-agent-per-kind mapping, the frontmatter-only model resolution, the six
# kind-specific prompts, the "read your dispatch file first" pointer convention, and the negative
# assertion that this script NEVER shells out to sapience-retrieve.sh, any literature script, or
# command-route-agent.sh (Decision 2's own MUST NOT).
#
# Structural model: test-orchestrate-build-dispatch.sh's SKILL_REPO_ROOT-env-override fixture
# (no synthetic `.claude/scripts/` tree is needed -- this SUT's only collaborator is skill-base.sh,
# its own real, unmodified neighbor).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

SUT="$CORE_DIR/orchestrate-build-aux-dispatch.sh"
if [ ! -f "$SUT" ]; then
  echo "ERROR: orchestrate-build-aux-dispatch.sh not found at $SUT" >&2
  exit 2
fi
if [ ! -f "$CORE_DIR/skill-base.sh" ]; then
  echo "ERROR: skill-base.sh not found at $CORE_DIR/skill-base.sh" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

FIXTURE="$WORKDIR/fixture-repo"
TASK_NUM=999
PADDED="999"
PROJECT="fixture_task"
TASK_DIR_REL="specs/${PADDED}_${PROJECT}"

mkdir -p "$FIXTURE/${TASK_DIR_REL}/plans" "$FIXTURE/agents"
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "implementing",
      "description": "Fixture task description for orchestrate-build-aux-dispatch.sh test suite."
    }
  ]
}
EOF
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

# A fake agent-file tree the SUT's own EXT_ROOT candidate list can find: the SUT tries, in
# order, its source-store-relative glob, a git-rooted agent-system/extensions/ glob
# (common_test_ext_root(common_test_repo_root(...))), then the deployed agents/ tree directly --
# whichever invocation path this suite itself runs from, one of those candidates resolves to the
# REAL repo's agent-system/extensions/ (model resolution is NEVER fixture-relative -- it always
# searches the real, deployed-or-source-store agent tree). reviser-agent.md's real frontmatter
# already declares `model: opus`; assert against that pre-existing real fact rather than faking a
# second agents/ tree.

run_sut() {
  # Usage: run_sut <task_number> <kind> [extra SUT args...]
  local task="$1" kind="$2"; shift 2
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  SKILL_REPO_ROOT="$FIXTURE" bash "$SUT" "$task" "$kind" --session sess_test_fixture --seq 7 "$@" \
    >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

jqf() { echo "$LAST_STDOUT" | jq -r "$1" 2>/dev/null; }

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Usage errors
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Usage errors"

run_sut "$TASK_NUM" "not-a-kind"
if [ "$LAST_EXIT" -eq 2 ]; then
  common_test_pass "unrecognized kind exits 2"
else
  common_test_fail "unrecognized kind did not exit 2 (got $LAST_EXIT)"
fi

run_sut "$TASK_NUM" "plan-revision"
if [ "$LAST_EXIT" -eq 2 ] && [[ "$LAST_STDERR" == *"revision-reason"* ]]; then
  common_test_pass "plan-revision without --revision-reason exits 2 naming the missing flag"
else
  common_test_fail "plan-revision without --revision-reason did not fail as expected (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut "$TASK_NUM" "probe"
if [ "$LAST_EXIT" -eq 2 ] && [[ "$LAST_STDERR" == *"probe-question"* ]]; then
  common_test_pass "probe without --probe-question exits 2 naming the missing flag"
else
  common_test_fail "probe without --probe-question did not fail as expected (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut "$TASK_NUM" "scribe-pass"
if [ "$LAST_EXIT" -eq 2 ] && [[ "$LAST_STDERR" == *"due-layers"* ]]; then
  common_test_pass "scribe-pass without --due-layers exits 2 naming the missing flag"
else
  common_test_fail "scribe-pass without --due-layers did not fail as expected (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixed agent per kind -- never task-type-routed
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixed agent per kind"

run_sut "$TASK_NUM" "drift-inspection" --plan-path "${FIXTURE}/${TASK_DIR_REL}/plans/01_fixture-plan.md"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "fork" ]; then
  common_test_pass "drift-inspection resolves agent=fork"
else
  common_test_fail "drift-inspection did not resolve agent=fork (exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR)"
fi
if [ "$(jqf '.model')" = "" ]; then
  common_test_pass "fork has no agent-frontmatter file in this repo -- model resolves to empty, never the string null"
else
  common_test_fail "fork's model did not resolve to empty (got: $(jqf '.model'))"
fi

run_sut "$TASK_NUM" "blocker-research" --blocker-desc "widget X is missing"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "fork" ]; then
  common_test_pass "blocker-research resolves agent=fork"
else
  common_test_fail "blocker-research did not resolve agent=fork (exit=$LAST_EXIT stdout=$LAST_STDOUT)"
fi

run_sut "$TASK_NUM" "plan-revision" --revision-reason blocker \
  --blocker-desc "widget X is missing" --findings-summary "typo in config" \
  --plan-path "${FIXTURE}/${TASK_DIR_REL}/plans/01_fixture-plan.md"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "reviser-agent" ]; then
  common_test_pass "plan-revision resolves agent=reviser-agent"
else
  common_test_fail "plan-revision did not resolve agent=reviser-agent (exit=$LAST_EXIT stdout=$LAST_STDOUT)"
fi
if [ "$(jqf '.model')" = "opus" ]; then
  common_test_pass "plan-revision's model is read from reviser-agent.md's OWN real frontmatter (opus)"
else
  common_test_fail "plan-revision's model did not resolve to opus (got: $(jqf '.model'))"
fi

run_sut "$TASK_NUM" "divergence-audit" --target "the flaky step" --verbatim-goal "make it pass" \
  --research-agent "nix-research-agent"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "nix-research-agent" ]; then
  common_test_pass "divergence-audit uses the passed-in --research-agent verbatim, never re-resolved by task type"
else
  common_test_fail "divergence-audit did not use the passed-in research agent (exit=$LAST_EXIT stdout=$LAST_STDOUT)"
fi

run_sut "$TASK_NUM" "divergence-audit" --target "x" --verbatim-goal "y"
if [ "$(jqf '.agent')" = "general-research-agent" ]; then
  common_test_pass "divergence-audit defaults to general-research-agent when --research-agent is omitted"
else
  common_test_fail "divergence-audit default agent incorrect (got: $(jqf '.agent'))"
fi

run_sut "$TASK_NUM" "probe" --probe-question "Does the vendor API support streaming?"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "fork" ]; then
  common_test_pass "probe resolves agent=fork"
else
  common_test_fail "probe did not resolve agent=fork (exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR)"
fi
if [ "$(jqf '.model')" = "" ]; then
  common_test_pass "probe's fixed agent (fork) has no agent-frontmatter file -- model resolves to empty, never the string null"
else
  common_test_fail "probe's model did not resolve to empty (got: $(jqf '.model'))"
fi

run_sut "$TASK_NUM" "scribe-pass" --due-layers "core:readme-extension-md,core:docs-tree"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.agent')" = "scribe-agent" ]; then
  common_test_pass "scribe-pass resolves agent=scribe-agent (fixed, never task-type-routed)"
else
  common_test_fail "scribe-pass did not resolve agent=scribe-agent (exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR)"
fi
if [ "$(jqf '.model')" = "sonnet" ]; then
  common_test_pass "scribe-pass's model is read from scribe-agent.md's OWN real frontmatter (sonnet)"
else
  common_test_fail "scribe-pass's model did not resolve to sonnet (got: $(jqf '.model'))"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Dispatch file content and naming
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Dispatch file content and naming"

run_sut "$TASK_NUM" "blocker-research" --blocker-desc "widget X is missing"
DF=$(jqf '.dispatch_file')
if [[ "$DF" == *".dispatch/7-aux-blocker-research.md" ]] && [ -f "$DF" ]; then
  common_test_pass "dispatch file is named {seq}-aux-{kind}.md under the task's .dispatch/ directory"
else
  common_test_fail "dispatch file naming incorrect (got: $DF)"
fi
if grep -q "read your dispatch file first" "$DF" 2>/dev/null || grep -qi "Read this file" "$DF" 2>/dev/null; then
  common_test_pass "dispatch file carries the 'read your dispatch file first' pointer convention"
else
  common_test_fail "dispatch file is missing the pointer convention"
fi
if grep -q "orchestrator_mode: false" "$DF" 2>/dev/null; then
  common_test_pass "dispatch file states orchestrator_mode: false"
else
  common_test_fail "dispatch file does not state orchestrator_mode: false"
fi
if grep -q "\.blocker-research\.json" "$DF" 2>/dev/null; then
  common_test_pass "blocker-research prompt instructs the fork to write .blocker-research.json (Decision 2's own departure from Stage 6's returned-text channel)"
else
  common_test_fail "blocker-research prompt does not name .blocker-research.json"
fi
if grep -qi "unconditionally" "$DF" 2>/dev/null && grep -q "\.blocker-research\.json" "$DF" 2>/dev/null; then
  common_test_pass "blocker-research prompt carries an unconditional insistence clause naming .blocker-research.json"
else
  common_test_fail "blocker-research prompt is missing the unconditional insistence clause naming .blocker-research.json"
fi
if ! grep -qi "memory-context\|literature-briefing" "$DF" 2>/dev/null; then
  common_test_pass "dispatch file carries no memory-context or literature-briefing block"
else
  common_test_fail "dispatch file unexpectedly carries a memory/literature block"
fi

run_sut "$TASK_NUM" "drift-inspection" --plan-path "${FIXTURE}/${TASK_DIR_REL}/plans/01_fixture-plan.md"
DF2=$(jqf '.dispatch_file')
if grep -q "\.drift-inspection\.json" "$DF2" 2>/dev/null && grep -q "drift_pct" "$DF2" 2>/dev/null; then
  common_test_pass "drift-inspection prompt names .drift-inspection.json and drift_pct"
else
  common_test_fail "drift-inspection prompt missing expected content"
fi

run_sut "$TASK_NUM" "plan-revision" --revision-reason drift --drift-pct "0.42" \
  --drift-summary "too many deviations" --plan-path "${FIXTURE}/${TASK_DIR_REL}/plans/01_fixture-plan.md"
DF3=$(jqf '.dispatch_file')
if grep -q "drift_pct=0.42" "$DF3" 2>/dev/null; then
  common_test_pass "plan-revision (drift reason) interpolates the given drift_pct into the prompt"
else
  common_test_fail "plan-revision (drift reason) prompt missing drift_pct interpolation"
fi
if grep -q "\.plan-revised\.json" "$DF3" 2>/dev/null; then
  common_test_pass "plan-revision (drift reason) prompt carries the unconditional .plan-revised.json sentinel clause"
else
  common_test_fail "plan-revision (drift reason) prompt is missing the .plan-revised.json sentinel clause"
fi
if grep -qF "${FIXTURE}/${TASK_DIR_REL}/.plan-revised.json" "$DF3" 2>/dev/null; then
  common_test_pass "plan-revision (drift reason) sentinel clause names the absolute task-dir path"
else
  common_test_fail "plan-revision (drift reason) sentinel clause does not name the absolute task-dir path"
fi

run_sut "$TASK_NUM" "plan-revision" --revision-reason blocker \
  --blocker-desc "widget X is missing" --findings-summary "typo in config" \
  --plan-path "${FIXTURE}/${TASK_DIR_REL}/plans/01_fixture-plan.md"
DF5=$(jqf '.dispatch_file')
if grep -q "\.plan-revised\.json" "$DF5" 2>/dev/null; then
  common_test_pass "plan-revision (blocker reason) prompt carries the unconditional .plan-revised.json sentinel clause"
else
  common_test_fail "plan-revision (blocker reason) prompt is missing the .plan-revised.json sentinel clause"
fi
if grep -qF "${FIXTURE}/${TASK_DIR_REL}/.plan-revised.json" "$DF5" 2>/dev/null; then
  common_test_pass "plan-revision (blocker reason) sentinel clause names the absolute task-dir path"
else
  common_test_fail "plan-revision (blocker reason) sentinel clause does not name the absolute task-dir path"
fi

run_sut "$TASK_NUM" "divergence-audit" --target "the flaky step" --verbatim-goal "make it pass"
DF4=$(jqf '.dispatch_file')
if grep -q "DIVERGENCE AUDIT" "$DF4" 2>/dev/null && grep -q "the flaky step" "$DF4" 2>/dev/null; then
  common_test_pass "divergence-audit prompt names DIVERGENCE AUDIT and the target verbatim"
else
  common_test_fail "divergence-audit prompt missing expected content"
fi

run_sut "$TASK_NUM" "probe" --probe-question "Does the vendor API support streaming?"
DF6=$(jqf '.dispatch_file')
if grep -q "Does the vendor API support streaming?" "$DF6" 2>/dev/null; then
  common_test_pass "probe prompt names the question verbatim"
else
  common_test_fail "probe prompt missing the question text"
fi
if grep -qF "${FIXTURE}/${TASK_DIR_REL}/.probe-result.json" "$DF6" 2>/dev/null; then
  common_test_pass "probe prompt names the absolute .probe-result.json carrier path"
else
  common_test_fail "probe prompt does not name the absolute carrier path"
fi
if grep -qi "produces no plan artifact" "$DF6" 2>/dev/null; then
  common_test_pass "probe prompt states it produces no plan artifact"
else
  common_test_fail "probe prompt does not state the no-plan-artifact contract"
fi

run_sut "$TASK_NUM" "scribe-pass" --due-layers "core:readme-extension-md,core:docs-tree"
DF7=$(jqf '.dispatch_file')
if grep -q "SCRIBE PASS" "$DF7" 2>/dev/null && grep -qF "core:readme-extension-md,core:docs-tree" "$DF7" 2>/dev/null; then
  common_test_pass "scribe-pass prompt names SCRIBE PASS and the due-layers list verbatim"
else
  common_test_fail "scribe-pass prompt missing expected content"
fi
if grep -qi "re-resolve each fresh" "$DF7" 2>/dev/null; then
  common_test_pass "scribe-pass prompt instructs re-resolving the due layers fresh, not trusting the forwarded snapshot"
else
  common_test_fail "scribe-pass prompt does not state the re-resolve-fresh instruction"
fi
if grep -q "already \[COMPLETED\]" "$DF7" 2>/dev/null; then
  common_test_pass "scribe-pass prompt states the task is already [COMPLETED]"
else
  common_test_fail "scribe-pass prompt does not state the task is already completed"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Negative assertion: this script never shells out to memory/lit/route-agent collaborators
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Negative assertion: no memory/lit/route-agent collaborator calls"

if ! grep -vE '^\s*#' "$SUT" | grep -qE "sapience-retrieve\.sh|literature-lit-flag-resolve\.sh|literature-briefing-invoke\.sh|command-route-agent\.sh|orchestrate-build-dispatch\.sh"; then
  common_test_pass "orchestrate-build-aux-dispatch.sh's own EXECUTABLE code never references memory/lit/route-agent/build-dispatch collaborators (header prose mentions them only to disclaim them)"
else
  common_test_fail "orchestrate-build-aux-dispatch.sh unexpectedly references a forbidden collaborator outside a comment"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Resolve-on-compose (task-lookup-lib.sh's task_lookup_resolve_text) -- a citation in $description
# to a since-archived task's live specs/{NNN}_{SLUG}/ path resolves to its specs/archive/... path
# in the composed "## Description" text; an unresolvable citation carries the inline marker; the
# same substitution applies to "## Prompt" via a citation embedded in --blocker-desc; and the
# ${TASK_DIR_ABS}-embedded output-file instruction (e.g. '.../.blocker-research.json') already
# asserted present verbatim above (naming a file about to be WRITTEN, not read) stays
# byte-identical -- this IS fixture (h)'s real call site, and the pre-existing assertions above
# already regression-guard it since this whole suite must stay green.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Resolve-on-compose (## Description and ## Prompt): archived-citation resolution, unresolved marker"

RESOLVE_ARCHIVED_PADDED="560"
RESOLVE_ARCHIVED_SLUG="aux_g_archived_fixture"
mkdir -p "$FIXTURE/specs/archive/${RESOLVE_ARCHIVED_PADDED}_${RESOLVE_ARCHIVED_SLUG}/reports"
echo "archived fixture report" > "$FIXTURE/specs/archive/${RESOLVE_ARCHIVED_PADDED}_${RESOLVE_ARCHIVED_SLUG}/reports/01_archived.md"
RESOLVE_ARCHIVED_LIVE_CITATION="specs/${RESOLVE_ARCHIVED_PADDED}_${RESOLVE_ARCHIVED_SLUG}/reports/01_archived.md"
RESOLVE_ARCHIVED_RESOLVED="specs/archive/${RESOLVE_ARCHIVED_PADDED}_${RESOLVE_ARCHIVED_SLUG}/reports/01_archived.md"
RESOLVE_NONEXISTENT_PATH="specs/778_aux_g_nonexistent_fixture/reports/01_missing.md"
RESOLVE_MARKER='[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]'

cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "implementing",
      "description": "See ${RESOLVE_ARCHIVED_LIVE_CITATION} and ${RESOLVE_NONEXISTENT_PATH} for context."
    }
  ]
}
EOF

run_sut "$TASK_NUM" "divergence-audit" --target "x" --verbatim-goal "y"
DFR=$(jqf '.dispatch_file')
if [ -f "$DFR" ]; then
  if grep -qF -- "$RESOLVE_ARCHIVED_RESOLVED" "$DFR"; then
    common_test_pass "## Description: archived task's live-path citation resolves to its specs/archive/... location"
  else
    common_test_fail "## Description: expected to find '$RESOLVE_ARCHIVED_RESOLVED'"
  fi
  if grep -qF -- "${RESOLVE_ARCHIVED_LIVE_CITATION} ${RESOLVE_MARKER}" "$DFR"; then
    common_test_fail "## Description: resolved citation was ALSO marked unresolved (should not be)"
  else
    common_test_pass "## Description: resolved citation is not ALSO marked unresolved"
  fi
  if grep -qF -- "${RESOLVE_NONEXISTENT_PATH} ${RESOLVE_MARKER}" "$DFR"; then
    common_test_pass "## Description: unresolvable citation carries the inline marker"
  else
    common_test_fail "## Description: expected to find '${RESOLVE_NONEXISTENT_PATH} ${RESOLVE_MARKER}'"
  fi
else
  common_test_fail "resolve-on-compose (## Description): dispatch file missing (exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR)"
fi

run_sut "$TASK_NUM" "blocker-research" --blocker-desc "see ${RESOLVE_ARCHIVED_LIVE_CITATION} for prior findings"
DFP=$(jqf '.dispatch_file')
if [ -f "$DFP" ]; then
  if grep -qF -- "$RESOLVE_ARCHIVED_RESOLVED" "$DFP"; then
    common_test_pass "## Prompt: archived task's live-path citation (embedded via --blocker-desc) resolves to its specs/archive/... location"
  else
    common_test_fail "## Prompt: expected to find '$RESOLVE_ARCHIVED_RESOLVED'"
  fi
  if grep -qF -- ".blocker-research.json" "$DFP"; then
    common_test_pass "## Prompt: the \${TASK_DIR_ABS}-embedded .blocker-research.json output-file instruction is still present"
  else
    common_test_fail "## Prompt: .blocker-research.json output-file instruction missing"
  fi
  if grep -qF -- "${FIXTURE}/${TASK_DIR_REL}/.blocker-research.json" "$DFP"; then
    common_test_pass "## Prompt: the \${TASK_DIR_ABS}-embedded output-file path is byte-identical (not marked unresolved despite the file not yet existing)"
  else
    common_test_fail "## Prompt: expected the absolute output-file path byte-identical, not found"
  fi
else
  common_test_fail "resolve-on-compose (## Prompt): dispatch file missing (exit=$LAST_EXIT stdout=$LAST_STDOUT stderr=$LAST_STDERR)"
fi

# Restore fixture state (this group added an archive/ directory and a custom description).
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "implementing",
      "description": "Fixture task description for orchestrate-build-aux-dispatch.sh test suite."
    }
  ]
}
EOF

# ═══════════════════════════════════════════════════════════════════════════════════════════════
echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -eq 0 ]; then
  exit 0
else
  exit 1
fi
