#!/usr/bin/env bash
# test-update-task-status.sh - Fixture-driven regression suite for
# scripts/update-task-status.sh, covering preflight/postflight transitions, the
# --phase-check=warn|refuse backstop, and its interaction with
# lib/phase-heading-patterns.sh's non-conforming-heading detection.
#
# NOTE on scope: this plan's own task list named "the refusal path on terminal statuses" as a
# case to cover. Live inspection of update-task-status.sh (all 564 lines) found NO terminal-status
# (completed/abandoned/expanded) refusal logic anywhere in the script -- it has no awareness of
# terminal statuses at all and will happily flip any task's state.json status field regardless of
# its current value. Enforcement of state-management.md's "any non-terminal status -> any command"
# permissive-transition model, if it exists, lives in a calling layer (a skill or command),
# never in this script. This is a stale planning assumption, the same class of finding recorded
# in this task's phase 7 closing commit for a different file -- no fabricated test case was
# written for behavior that does not exist; the suite instead covers the backstop this script
# DOES implement (--phase-check) at the depth the task list asked for.
#
# Structural model: test-corroborate-phase-counts.sh / test-skill-base-lifecycle.sh (mktemp -d
# workdir with an EXIT-trap cleanup, deploy-tree-first / source-store-fallback candidate
# resolution for the target script and its dependency chain, pass()/fail()/info() helpers with
# integer counters, exit 0 all-pass / 1 any-fail / 2 environment error).
#
# ISOLATION CONTRACT: every case runs against a complete, isolated fixture repo built fresh
# under a mktemp -d WORKDIR (a real deployed .claude/scripts/ dependency chain copied in, plus a
# private specs/state.json and task directory with a plan file carrying conforming phase
# headings). update-task-status.sh resolves its own PROJECT_ROOT from its OWN script location
# (BASH_SOURCE-relative, via common_repo_root), not from cwd, so no `cd` is required for the
# state.json path to resolve into the fixture -- only the subprocess invocation path itself
# (`$FIXTURE_ROOT/.claude/scripts/update-task-status.sh ...`) needs to point at the fixture
# copy. The suite never touches the real specs/ tree, real state.json, or real task locks.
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

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
if [[ ! -d "$DEPLOY_SCRIPTS_SRC" ]]; then
  echo "ERROR: deployed scripts tree not found at $DEPLOY_SCRIPTS_SRC -- this suite needs a" >&2
  echo "       real deployed .claude/scripts/ tree to copy update-task-status.sh's dependency" >&2
  echo "       chain from." >&2
  exit 2
fi
REQUIRED_SCRIPTS=(update-task-status.sh state-write.sh task-lock.sh generate-todo.sh
                   generate-task-order.sh update-plan-status.sh update-phase-status.sh
                   deploy-root-guard.sh validate-state.sh orchestrate-loop-guard-init.sh)
for req in "${REQUIRED_SCRIPTS[@]}"; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/$req" ]]; then
    echo "ERROR: required deployed script missing: $DEPLOY_SCRIPTS_SRC/$req" >&2
    exit 2
  fi
done

# ─── SOURCE-STORE-FIRST OVERRIDE for the files THIS suite's hold coverage actually tests ────────
# Same deliberate inversion test-force-phases.sh documents at its own header (this repository's
# .claude/ tree is a gitignored, disposable deploy artifact regenerated from
# agent-system/extensions/** -- every OTHER loader in this codebase resolves deploy-tree-first,
# correct for validating what actually runs in production, but WRONG for a suite that must prove
# a pre-deploy source-store edit landed correctly). Scoped to EXACTLY the three files this task's
# hold-related work touches -- update-task-status.sh (preflight:hold/unhold, the hold-sticky
# guard), generate-todo.sh (the "- **Held**:" line), and lib/status-vocabulary.sh (the "hold"
# enum member/marker-map entry both of those depend on) -- never the rest of the dependency
# chain, which stays deploy-sourced exactly as every other case in this suite already relies on.
SOURCE_STORE_EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || SOURCE_STORE_EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SOURCE_STORE_SCRIPTS="$SOURCE_STORE_EXT_ROOT/core/scripts"
HOLD_OVERRIDE_FILES=(update-task-status.sh generate-todo.sh)
for hf in "${HOLD_OVERRIDE_FILES[@]}"; do
  if [[ ! -f "$SOURCE_STORE_SCRIPTS/$hf" ]]; then
    echo "ERROR: source-store override file missing: $SOURCE_STORE_SCRIPTS/$hf" >&2
    exit 2
  fi
done
if [[ ! -f "$SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh" ]]; then
  echo "ERROR: source-store override file missing: $SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh" >&2
  exit 2
fi
# route-verdict-vocabulary.sh is a BRAND-NEW library this suite's own task created -- it does
# not exist in the deployed tree yet (deploy happens in a later phase), so it must ALSO be
# source-store-overridden into every fixture, exactly like status-vocabulary.sh above, or
# update-task-status.sh's own sourcing of it (added by this same task) fails closed with its
# "shared library not found" exit 5 inside every fixture.
if [[ ! -f "$SOURCE_STORE_SCRIPTS/lib/route-verdict-vocabulary.sh" ]]; then
  echo "ERROR: source-store override file missing: $SOURCE_STORE_SCRIPTS/lib/route-verdict-vocabulary.sh" >&2
  exit 2
fi

# push-grant-lib.sh: the privileged-operation grant class's library (task_status_write), sourced
# DEFENSIVELY by update-task-status.sh itself (see that file's own "Push-grant library" comment).
# The deployed tree's copy predates this class entirely (no PG_ACTION_CLASSES entry, no
# action-class parameter on pg_grant_consume_argv) -- override it from the source store into
# every fixture, exactly like the two vocab libraries above, or the Case 25 grant cases below
# would silently exercise stale library code.
if [[ ! -f "$SOURCE_STORE_SCRIPTS/lib/push-grant-lib.sh" ]]; then
  echo "ERROR: source-store override file missing: $SOURCE_STORE_SCRIPTS/lib/push-grant-lib.sh" >&2
  exit 2
fi

PASSED=0
FAILED=0


common_test_workdir_init

BASELINE_SPECS_STATUS="$(cd "$REPO_ROOT" && git status --short specs/ 2>/dev/null)"

# ─── build_fixture_repo <root>: a full isolated repo shape, real deployed scripts copied in ────
build_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  for f in "${REQUIRED_SCRIPTS[@]}"; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  cp "$DEPLOY_SCRIPTS_SRC"/lib/*.sh "$root/.claude/scripts/lib/" 2>/dev/null || true
  # Source-store-first override (see the header comment above this suite's HOLD_OVERRIDE_FILES
  # declaration): re-copy exactly the three hold-related files from agent-system/extensions/core/
  # ON TOP of the deploy-sourced copies above, so this suite exercises the pre-deploy edit.
  for hf in "${HOLD_OVERRIDE_FILES[@]}"; do
    cp "$SOURCE_STORE_SCRIPTS/$hf" "$root/.claude/scripts/$hf"
    chmod +x "$root/.claude/scripts/$hf"
  done
  cp "$SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh" "$root/.claude/scripts/lib/status-vocabulary.sh"
  cp "$SOURCE_STORE_SCRIPTS/lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  # dependency-liveness-lib.sh: generate-todo.sh now sources this one (the derived-BLOCKED
  # work) -- the deploy-tree lib/*.sh copy above predates its existence, so override from the
  # source store, same as the two vocab libs immediately above.
  cp "$SOURCE_STORE_SCRIPTS/lib/dependency-liveness-lib.sh" "$root/.claude/scripts/lib/dependency-liveness-lib.sh"
  # push-grant-lib.sh: see this file's own existence-check comment above -- override from the
  # source store so the Case 25 grant cases exercise current library code, not the deploy
  # tree's pre-task_status_write copy.
  cp "$SOURCE_STORE_SCRIPTS/lib/push-grant-lib.sh" "$root/.claude/scripts/lib/push-grant-lib.sh"
  cat > "$root/specs/state.json" << 'EOF'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "fixture_task",
      "status": "not_started",
      "task_type": "general",
      "next_artifact_number": 1
    }
  ]
}
EOF
}

# ─── build_multi_task_fixture_repo <root>: same shape as build_fixture_repo, but with THREE
# fixture entries and one pre-existing dependencies[] edge (project_number 2 depends on
# project_number 1) -- enough to close a cycle with exactly one more edge. Used by the
# --depends-on-add cycle-refusal/idempotence cases below, which need a real pre-existing edge to
# close a cycle against, unlike every earlier case in this suite which only ever needs the
# single bare fixture entry. ─────────────────────────────────────────────────────────────────
build_multi_task_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  for f in "${REQUIRED_SCRIPTS[@]}"; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  cp "$DEPLOY_SCRIPTS_SRC"/lib/*.sh "$root/.claude/scripts/lib/" 2>/dev/null || true
  for hf in "${HOLD_OVERRIDE_FILES[@]}"; do
    cp "$SOURCE_STORE_SCRIPTS/$hf" "$root/.claude/scripts/$hf"
    chmod +x "$root/.claude/scripts/$hf"
  done
  cp "$SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh" "$root/.claude/scripts/lib/status-vocabulary.sh"
  cp "$SOURCE_STORE_SCRIPTS/lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  # dependency-liveness-lib.sh: generate-todo.sh now sources this one (the derived-BLOCKED
  # work) -- the deploy-tree lib/*.sh copy above predates its existence, so override from the
  # source store, same as the two vocab libs immediately above.
  cp "$SOURCE_STORE_SCRIPTS/lib/dependency-liveness-lib.sh" "$root/.claude/scripts/lib/dependency-liveness-lib.sh"
  # push-grant-lib.sh: see this file's own existence-check comment above -- override from the
  # source store so the Case 25 grant cases exercise current library code, not the deploy
  # tree's pre-task_status_write copy.
  cp "$SOURCE_STORE_SCRIPTS/lib/push-grant-lib.sh" "$root/.claude/scripts/lib/push-grant-lib.sh"
  # project_number 1 carries dependencies=[4] (not []) so Case 18's cycle-refusal sub-case has a
  # real pre-existing reverse edge to close against without disturbing entries 2/3's shape --
  # entry 1 depending on entry 4 is otherwise inert for every pre-existing Case 17 sub-case,
  # which only ever asserts dependencies[]-array EQUALITY (before/after), never entry 1's
  # specific dependency content.
  cat > "$root/specs/state.json" << 'EOF'
{
  "next_project_number": 5,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "fixture_entry_one",
      "status": "researched",
      "task_type": "general",
      "dependencies": [4],
      "next_artifact_number": 1
    },
    {
      "project_number": 2,
      "project_name": "fixture_entry_two",
      "status": "researched",
      "task_type": "general",
      "dependencies": [1],
      "next_artifact_number": 1
    },
    {
      "project_number": 3,
      "project_name": "fixture_entry_three",
      "status": "researched",
      "task_type": "general",
      "dependencies": [],
      "next_artifact_number": 1
    },
    {
      "project_number": 4,
      "project_name": "fixture_entry_four_not_started",
      "status": "not_started",
      "task_type": "general",
      "dependencies": [],
      "next_artifact_number": 1
    }
  ]
}
EOF
}

UTS() { "$FIXTURE_ROOT/.claude/scripts/update-task-status.sh" "$@"; }
task_status() { jq -r '.active_projects[0].status' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }

# mint_task_status_grant <fixture_root> <argv_text> -- mints a task_status_write grant into
# <fixture_root>'s own grant store, bound to <argv_text>. The grant store location MUST agree
# with what UTS itself will resolve: pg_project_root's non-git fallback tier (3 levels up from
# .claude/scripts/lib) resolves to <fixture_root> itself, since this suite's WORKDIR (a bare
# mktemp -d tree, per the ISOLATION CONTRACT header) carries no .git ancestor -- sourcing the
# FIXTURE's own push-grant-lib.sh copy (not the real repo's) is what makes PG_LIB_DIR resolve
# inside the fixture rather than inside this real checkout. HEAD_SHA binds to the REAL
# repository's current HEAD (git rev-parse HEAD, no -C) because this suite never `cd`s into the
# fixture (see UTS() above) -- update-task-status.sh's own `git rev-parse HEAD` call at consume
# time runs against that SAME un-cd'd CWD, so the two must agree for the staleness check to pass.
mint_task_status_grant() {
  local fixture_root="$1" argv_text="$2" head_sha
  head_sha="$(git rev-parse HEAD 2>/dev/null)"
  (
    # shellcheck disable=SC1091
    source "$fixture_root/.claude/scripts/lib/push-grant-lib.sh" 2>/dev/null
    pg_grant_mint "task_status_write" "local" "HEAD" "0" "$head_sha" \
      "/please task-status $argv_text" "please" "" "$argv_text" >/dev/null
  )
}
grant_count_in_fixture() {
  find "$1/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' -type f 2>/dev/null | wc -l | tr -d ' '
}

# =====================================================================
# Case 1: preflight transition (not_started -> researching)
# =====================================================================
common_test_info "=== Case 1: preflight transition ==="
FIXTURE_ROOT="$WORKDIR/case1"
build_fixture_repo "$FIXTURE_ROOT"

if UTS preflight 1 research sess_test_c1 >"$WORKDIR/c1.out" 2>"$WORKDIR/c1.err"; then
  st="$(task_status)"
  if [[ "$st" == "researching" ]]; then
    common_test_pass "preflight research: not_started -> researching"
  else
    common_test_fail "preflight research: expected 'researching', got '$st' (see $WORKDIR/c1.err)"
  fi
else
  common_test_fail "preflight research exited nonzero (see $WORKDIR/c1.err)"
fi

# =====================================================================
# Case 2: postflight transition (researching -> researched), continuing from Case 1's fixture
# =====================================================================
common_test_info "=== Case 2: postflight transition ==="
if UTS postflight 1 research sess_test_c1 >"$WORKDIR/c2.out" 2>"$WORKDIR/c2.err"; then
  st="$(task_status)"
  if [[ "$st" == "researched" ]]; then
    common_test_pass "postflight research: researching -> researched"
  else
    common_test_fail "postflight research: expected 'researched', got '$st' (see $WORKDIR/c2.err)"
  fi
else
  common_test_fail "postflight research exited nonzero (see $WORKDIR/c2.err)"
fi

# =====================================================================
# Case 3: generate-todo.sh regeneration is invoked (TODO.md appears/updates as a side effect)
# =====================================================================
common_test_info "=== Case 3: TODO.md regeneration ==="
if [[ -f "$FIXTURE_ROOT/specs/TODO.md" ]]; then
  if grep -q "fixture_task\|RESEARCHED" "$FIXTURE_ROOT/specs/TODO.md" 2>/dev/null; then
    common_test_pass "generate-todo.sh regenerated specs/TODO.md with the fixture task's current status"
  else
    common_test_fail "specs/TODO.md exists but does not reflect the fixture task (see $FIXTURE_ROOT/specs/TODO.md)"
  fi
else
  common_test_fail "generate-todo.sh did not produce specs/TODO.md in the fixture"
fi

# =====================================================================
# Case 4: idempotency (no-op) -- re-running the same postflight call must not error and must
# leave status unchanged, while still regenerating TODO.md (self-healing on retry).
# =====================================================================
common_test_info "=== Case 4: idempotency (no-op) ==="
rm -f "$FIXTURE_ROOT/specs/TODO.md"
if UTS postflight 1 research sess_test_c1 >"$WORKDIR/c4.out" 2>"$WORKDIR/c4.err"; then
  st="$(task_status)"
  if [[ "$st" == "researched" ]]; then
    common_test_pass "idempotent postflight replay leaves status unchanged (researched)"
  else
    common_test_fail "idempotent postflight replay changed status to '$st' unexpectedly"
  fi
  if [[ -f "$FIXTURE_ROOT/specs/TODO.md" ]]; then
    common_test_pass "idempotent postflight replay still regenerates TODO.md (self-healing on retry)"
  else
    common_test_fail "idempotent postflight replay did not regenerate TODO.md"
  fi
else
  common_test_fail "idempotent postflight replay exited nonzero (see $WORKDIR/c4.err)"
fi

# =====================================================================
# Case 5: --phase-check=warn on an INCOMPLETE plan -- logs loudly, proceeds (exit 0, status DOES
# flip to completed).
# =====================================================================
common_test_info "=== Case 5: --phase-check=warn (incomplete plan) ==="
FIXTURE_ROOT="$WORKDIR/case5"
build_fixture_repo "$FIXTURE_ROOT"
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]

### Phase 2: Second phase [NOT STARTED]
PLANEOF
UTS preflight 1 implement sess_test_c5 >/dev/null 2>&1
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c5 --phase-check=warn >"$WORKDIR/c5.out" 2>"$WORKDIR/c5.err"
C5_EXIT=$?
if [[ "$C5_EXIT" -eq 0 ]]; then
  if grep -q "WARNING.*phase-check" "$WORKDIR/c5.err"; then
    common_test_pass "--phase-check=warn on an incomplete plan (1/2 phases) logs a WARNING"
  else
    common_test_fail "--phase-check=warn did not log the expected WARNING (see $WORKDIR/c5.err)"
  fi
  st="$(task_status)"
  if [[ "$st" == "completed" ]]; then
    common_test_pass "--phase-check=warn still proceeds with the status flip (implementing -> completed)"
  else
    common_test_fail "--phase-check=warn: expected status 'completed', got '$st'"
  fi
else
  common_test_fail "--phase-check=warn unexpectedly exited nonzero ($C5_EXIT) (see $WORKDIR/c5.err)"
fi

# =====================================================================
# Case 6: --phase-check=refuse on the SAME incomplete plan shape -- exits 4, writes NOTHING
# (state.json status stays 'implementing', no plan-file [COMPLETED] stamp).
# =====================================================================
common_test_info "=== Case 6: --phase-check=refuse (incomplete plan) ==="
FIXTURE_ROOT="$WORKDIR/case6"
build_fixture_repo "$FIXTURE_ROOT"
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]

### Phase 2: Second phase [NOT STARTED]
PLANEOF
UTS preflight 1 implement sess_test_c6 >/dev/null 2>&1
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c6 --phase-check=refuse >"$WORKDIR/c6.out" 2>"$WORKDIR/c6.err"
C6_EXIT=$?
if [[ "$C6_EXIT" -eq 4 ]]; then
  common_test_pass "--phase-check=refuse on an incomplete plan (1/2 phases) exits 4"
else
  common_test_fail "--phase-check=refuse: expected exit 4, got $C6_EXIT (see $WORKDIR/c6.err)"
fi
st="$(task_status)"
if [[ "$st" == "implementing" ]]; then
  common_test_pass "--phase-check=refuse writes NOTHING to state.json (status stays 'implementing')"
else
  common_test_fail "--phase-check=refuse: expected status to stay 'implementing', got '$st' -- state.json was written despite the refusal"
fi
if grep -qE '^\*\*Status\*\*: \[COMPLETED\]' "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" 2>/dev/null; then
  common_test_fail "--phase-check=refuse: plan file top-level Status was stamped [COMPLETED] despite the refusal"
else
  common_test_pass "--phase-check=refuse: plan file top-level Status was NOT stamped (no plan-file write occurred)"
fi

# =====================================================================
# Case 7: non-conforming phase heading -- INCONCLUSIVE, passes through even under
# --phase-check=refuse (the count is refused as evidence, not trusted as "incomplete").
# =====================================================================
common_test_info "=== Case 7: non-conforming heading -> inconclusive, passes through ==="
FIXTURE_ROOT="$WORKDIR/case7"
build_fixture_repo "$FIXTURE_ROOT"
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]

### Phase 2: Second phase [DESCOPED]
PLANEOF
UTS preflight 1 implement sess_test_c7 >/dev/null 2>&1
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c7 --phase-check=refuse >"$WORKDIR/c7.out" 2>"$WORKDIR/c7.err"
C7_EXIT=$?
if [[ "$C7_EXIT" -eq 0 ]]; then
  common_test_pass "a non-conforming [DESCOPED] heading makes the count inconclusive; --phase-check=refuse passes through (exit 0)"
else
  common_test_fail "--phase-check=refuse: expected exit 0 (inconclusive pass-through) for a non-conforming heading, got $C7_EXIT (see $WORKDIR/c7.err)"
fi
if grep -q "non-conforming\|INCONCLUSIVE" "$WORKDIR/c7.err"; then
  common_test_pass "non-conforming heading path logs the INCONCLUSIVE/non-conforming diagnostic"
else
  common_test_fail "non-conforming heading path did not log the expected diagnostic (see $WORKDIR/c7.err)"
fi
st="$(cd "$FIXTURE_ROOT" && jq -r '.active_projects[0].status' specs/state.json 2>/dev/null)"
if [[ "$st" == "completed" ]]; then
  common_test_pass "non-conforming heading pass-through still completes the status flip (implementing -> completed)"
else
  common_test_fail "non-conforming heading pass-through: expected status 'completed', got '$st'"
fi

# =====================================================================
# Case 8 (failing-input case): usage error -- missing required positional arguments -> exit 1
# =====================================================================
common_test_info "=== Case 8: usage/validation errors ==="
FIXTURE_ROOT="$WORKDIR/case8"
build_fixture_repo "$FIXTURE_ROOT"
if UTS preflight 1 >"$WORKDIR/c8.out" 2>"$WORKDIR/c8.err"; then
  common_test_fail "missing session_id argument: expected exit 1, got exit 0"
else
  c8_exit=$?
  if [[ "$c8_exit" -eq 1 ]]; then
    common_test_pass "missing session_id argument exits 1 with a usage message"
  else
    common_test_fail "missing session_id argument: expected exit 1, got $c8_exit"
  fi
fi

# Failing-input case: a non-integer task_number must be rejected (exit 1), never silently
# coerced or passed through to the jq lookup.
if UTS preflight not-a-number research sess_test_c8b >"$WORKDIR/c8b.out" 2>"$WORKDIR/c8b.err"; then
  common_test_fail "non-integer task_number: expected exit 1, got exit 0"
else
  c8b_exit=$?
  if [[ "$c8b_exit" -eq 1 ]]; then
    common_test_pass "non-integer task_number is rejected with exit 1"
  else
    common_test_fail "non-integer task_number: expected exit 1, got $c8b_exit"
  fi
fi

# =====================================================================
# Case 9: off-schema status -> generate-todo.sh hard-fails (nonzero exit, named error), writing
# nothing, instead of silently rendering an uppercased marker (the permissive `*)` catch-all this
# task's plan removed). Seeds the off-schema value directly into the fixture's state.json (not
# via update-task-status.sh, which independently validates its own resolved resting state and
# would reject 'foobar' before it ever reached state.json) -- this case is specifically about
# generate-todo.sh's OWN format_status()/status_vocabulary_todo_marker() enforcement, exercised
# the same way a corrupted or hand-edited state.json would trigger it.
#
# task-ref-ok:begin category 6-adjacent: the asserted substring below is generate-todo.sh's own
# literal runtime error text, which embeds the fixture's project_number (1) via its
# "for task ${task_num}" format string -- a functional assertion on produced output, not a
# citation of this repo's own ephemeral task tracker.
# =====================================================================
common_test_info "=== Case 9: off-schema status -> generate-todo.sh hard-fails ==="
FIXTURE_ROOT="$WORKDIR/case9"
build_fixture_repo "$FIXTURE_ROOT"
jq '.active_projects[0].status = "foobar"' "$FIXTURE_ROOT/specs/state.json" > "$WORKDIR/c9-state.json.tmp"
mv "$WORKDIR/c9-state.json.tmp" "$FIXTURE_ROOT/specs/state.json"

rm -f "$FIXTURE_ROOT/specs/TODO.md"
if "$FIXTURE_ROOT/.claude/scripts/generate-todo.sh" \
    --state "$FIXTURE_ROOT/specs/state.json" --todo "$FIXTURE_ROOT/specs/TODO.md" --no-log \
    >"$WORKDIR/c9.out" 2>"$WORKDIR/c9.err"; then
  common_test_fail "off-schema status 'foobar': expected generate-todo.sh to exit nonzero, got exit 0"
else
  c9_exit=$?
  if [[ "$c9_exit" -eq 1 ]]; then
    common_test_pass "off-schema status 'foobar': generate-todo.sh exits 1"
  else
    common_test_fail "off-schema status 'foobar': expected exit 1, got $c9_exit"
  fi
fi
if grep -q "off-schema status 'foobar' for task 1" "$WORKDIR/c9.err"; then
  common_test_pass "off-schema status error names both the bad value and the fixture's project_number"
else
  common_test_fail "off-schema status error did not name the value and project_number as expected (see $WORKDIR/c9.err)"
fi
# task-ref-ok:end
if [[ -f "$FIXTURE_ROOT/specs/TODO.md" ]]; then
  common_test_fail "off-schema status: TODO.md was written despite the hard-fail (nothing should be written)"
else
  common_test_pass "off-schema status: nothing was written to TODO.md"
fi

# =====================================================================
# Case 10: implement preflight regression guard -- a preflight that dispatches nothing for a
# phase must never advance that phase's marker, because a false [IN PROGRESS] marker feeds
# fabricated territory-conflict signals into hard-mode dispatch reasoning (the defect this
# suite's authoring plan deletes update_plan_file()'s auto-advance convenience to fix). Asserts
# a non-dispatching implement preflight leaves plan phase headings byte-identical, with a
# required positive control proving the fixture plan file was actually found and processed.
# =====================================================================
common_test_info "=== Case 10: implement preflight leaves phase headings byte-identical ==="
FIXTURE_ROOT="$WORKDIR/case10"
build_fixture_repo "$FIXTURE_ROOT"
# 'planned' is a legitimate resting status from which an implement preflight is valid.
jq '.active_projects[0].status = "planned"' "$FIXTURE_ROOT/specs/state.json" > "$WORKDIR/c10-state.json.tmp"
mv "$WORKDIR/c10-state.json.tmp" "$FIXTURE_ROOT/specs/state.json"
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [NOT STARTED]

## Implementation Phases

### Phase 1: First phase [NOT STARTED]

### Phase 2: Second phase [NOT STARTED]
PLANEOF

C10_PLAN="$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md"
BEFORE_HEADINGS="$(grep -E '^### Phase ' "$C10_PLAN")"

if UTS preflight 1 implement sess_test_c10 >"$WORKDIR/c10.out" 2>"$WORKDIR/c10.err"; then
  C10_EXIT=0
else
  C10_EXIT=$?
fi

AFTER_HEADINGS="$(grep -E '^### Phase ' "$C10_PLAN")"

if [[ "$BEFORE_HEADINGS" == "$AFTER_HEADINGS" ]]; then
  common_test_pass "implement preflight leaves plan phase headings byte-identical (no dispatch, no advance)"
else
  common_test_fail "implement preflight changed phase headings unexpectedly -- before:
$BEFORE_HEADINGS
-- after:
$AFTER_HEADINGS"
fi

if grep -q '\[IN PROGRESS\]' "$C10_PLAN"; then
  common_test_fail "implement preflight left a phase heading marked [IN PROGRESS] -- the deleted auto-advance regressed"
else
  common_test_pass "no phase heading contains [IN PROGRESS] after a non-dispatching implement preflight"
fi

# Positive control (required): the call must have exited 0 AND the plan-level Status line must
# have flipped to [IMPLEMENTING], proving update_plan_file() was entered and the fixture plan
# file was found -- without this, the case above would pass even if the fixture were never
# located, making it worthless as a regression guard.
if [[ "$C10_EXIT" -eq 0 ]]; then
  common_test_pass "Case 10 positive control: implement preflight call exited 0 (see $WORKDIR/c10.err on failure)"
else
  common_test_fail "Case 10 positive control: implement preflight call exited $C10_EXIT (see $WORKDIR/c10.err)"
fi
if grep -qE '^- \*\*Status\*\*: \[IMPLEMENTING\]' "$C10_PLAN"; then
  common_test_pass "Case 10 positive control: plan-level Status line flipped to [IMPLEMENTING] (function was entered, plan file was found)"
else
  common_test_fail "Case 10 positive control: plan-level Status line did not flip to [IMPLEMENTING] -- the byte-identity assertion above would be vacuous"
fi

# =====================================================================
# Case 11: --file-scope-add -- additive-only union-merge onto file_scope, restricted to
# (operation=postflight/target_status in {research, plan, implement}) or
# (operation=preflight/target_status=implement). Nine sub-cases (a)-(i) share one fixture, run
# in sequence, mirroring Case 1/2's continuation pattern. (f)/(g)/(h)/(i) cover the four
# permitted combinations and the still-rejected target_status axis: (f) asserts
# preflight/implement is accepted and, against a non-implementing task, performs the real
# transition and emits the non-no-op NOTICE (the mid-dispatch scope-widening consumer point's
# real-write branch; its status-no-op branch is covered separately in Case 19), (g) asserts
# postflight/plan is accepted, (h) asserts postflight/implement is accepted and merges
# additively (the implement-postflight consumer point forwarding a path git-commit-phase.sh
# deposited at containment-drop time), and (i) asserts a target_status outside the three
# postflight-permitted ones (e.g. "completed") is still rejected -- preserving the target_status
# axis of the guard, distinct from the operation axis (f) now exercises as an acceptance. (a)/
# (b)/(c) additionally assert the emit_file_scope_notice() stderr behavior: (a) is the
# real-write branch gaining both paths (delta 2, notice fires), (b) is the status no-op branch
# re-forwarding an identical array (delta 0, the cry-wolf case -- notice must stay silent), and
# (c) is the status no-op branch with one already-present and one genuinely new path (delta 1,
# notice fires naming only the new path).
# =====================================================================
common_test_info "=== Case 11: --file-scope-add ==="
FIXTURE_ROOT="$WORKDIR/case11"
build_fixture_repo "$FIXTURE_ROOT"
file_scope() { jq -c '.active_projects[0].file_scope' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }

UTS preflight 1 research sess_test_c11 >"$WORKDIR/c11pre.out" 2>"$WORKDIR/c11pre.err" || true

# --- 11a: an already-null file_scope becomes the added array (real, non-noop write path) ---
if UTS postflight 1 research sess_test_c11 --file-scope-add='["a.sh","b.sh"]' \
    >"$WORKDIR/c11a.out" 2>"$WORKDIR/c11a.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh"]' ]]; then
    common_test_pass "11a: null file_scope becomes the added array"
  else
    common_test_fail "11a: expected [\"a.sh\",\"b.sh\"], got '$fs' (see $WORKDIR/c11a.err)"
  fi
  if grep -q '\[file-scope\].*2 new path' "$WORKDIR/c11a.err"; then
    common_test_pass "11a: [file-scope] notice fires naming a count of 2 (real-write branch)"
  else
    common_test_fail "11a: expected a [file-scope] notice naming a count of 2 (see $WORKDIR/c11a.err)"
  fi
else
  common_test_fail "11a: postflight with --file-scope-add exited nonzero (see $WORKDIR/c11a.err)"
fi

# --- 11b: re-running with the same array is idempotent (status is now a no-op path) ---
if UTS postflight 1 research sess_test_c11 --file-scope-add='["a.sh","b.sh"]' \
    >"$WORKDIR/c11b.out" 2>"$WORKDIR/c11b.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh"]' ]]; then
    common_test_pass "11b: re-running with the same array is idempotent"
  else
    common_test_fail "11b: expected unchanged [\"a.sh\",\"b.sh\"], got '$fs' (see $WORKDIR/c11b.err)"
  fi
  if grep -q '\[file-scope\]' "$WORKDIR/c11b.err"; then
    common_test_fail "11b: [file-scope] notice fired on a zero-delta forward (cry-wolf case; see $WORKDIR/c11b.err)"
  else
    common_test_pass "11b: no [file-scope] notice on a zero-delta forward (all paths already present)"
  fi
else
  common_test_fail "11b: idempotent re-run exited nonzero (see $WORKDIR/c11b.err)"
fi

# --- 11c: union adds only new paths (status no-op path; only 'c.sh' is genuinely new) ---
if UTS postflight 1 research sess_test_c11 --file-scope-add='["b.sh","c.sh"]' \
    >"$WORKDIR/c11c.out" 2>"$WORKDIR/c11c.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh","c.sh"]' ]]; then
    common_test_pass "11c: union adds only the new path ('c.sh'), 'b.sh' not duplicated"
  else
    common_test_fail "11c: expected [\"a.sh\",\"b.sh\",\"c.sh\"], got '$fs' (see $WORKDIR/c11c.err)"
  fi
  if grep -q '\[file-scope\].*1 new path' "$WORKDIR/c11c.err"; then
    common_test_pass "11c: [file-scope] notice fires naming a count of 1 (no-op branch, one new path)"
  else
    common_test_fail "11c: expected a [file-scope] notice naming a count of 1 (see $WORKDIR/c11c.err)"
  fi
else
  common_test_fail "11c: union-add call exited nonzero (see $WORKDIR/c11c.err)"
fi

# --- 11d: no flag leaves file_scope untouched ---
if UTS postflight 1 research sess_test_c11 >"$WORKDIR/c11d.out" 2>"$WORKDIR/c11d.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh","c.sh"]' ]]; then
    common_test_pass "11d: no --file-scope-add flag leaves file_scope untouched"
  else
    common_test_fail "11d: expected unchanged [\"a.sh\",\"b.sh\",\"c.sh\"], got '$fs' (see $WORKDIR/c11d.err)"
  fi
else
  common_test_fail "11d: postflight without the flag exited nonzero (see $WORKDIR/c11d.err)"
fi

# --- 11e: a malformed value exits non-zero without writing state ---
BEFORE_11E="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 research sess_test_c11 --file-scope-add='{"bad":1}' \
    >"$WORKDIR/c11e.out" 2>"$WORKDIR/c11e.err"; then
  common_test_fail "11e: malformed --file-scope-add value unexpectedly exited 0"
else
  AFTER_11E="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_11E" == "$AFTER_11E" ]]; then
    common_test_pass "11e: malformed --file-scope-add value exits non-zero without writing state"
  else
    common_test_fail "11e: malformed --file-scope-add value exited non-zero but state.json changed anyway"
  fi
fi

# --- 11f: preflight implement --file-scope-add is accepted -- this operation/target_status
# pair is the mid-dispatch, no-status-transition scope-widening consumer point. The fixture's
# task is "researched" here (not yet "implementing"), so this call performs the real transition
# in the same write as the merge, and emits the NOTICE naming the status change (Decision 1: the
# pair is allowed unrestricted rather than restricted to a status no-op). The status-no-op
# branch of this same pair (task already "implementing") is covered in Case 19 below. ---
if UTS preflight 1 implement sess_test_c11 --file-scope-add='["x.sh"]' \
    >"$WORKDIR/c11f.out" 2>"$WORKDIR/c11f.err"; then
  fs="$(file_scope)"
  st="$(task_status)"
  if [[ "$fs" == '["a.sh","b.sh","c.sh","x.sh"]' ]]; then
    common_test_pass "11f: preflight/implement --file-scope-add is accepted and merges additively"
  else
    common_test_fail "11f: expected [\"a.sh\",\"b.sh\",\"c.sh\",\"x.sh\"], got '$fs' (see $WORKDIR/c11f.err)"
  fi
  if [[ "$st" == "implementing" ]]; then
    common_test_pass "11f: the real (non-no-op) write branch's status transition to 'implementing' rode along"
  else
    common_test_fail "11f: expected status 'implementing' after the real-write branch, got '$st'"
  fi
  if grep -q "preflight implement --file-scope-add also performed a status transition ('researched' -> 'implementing')" "$WORKDIR/c11f.err"; then
    common_test_pass "11f: the non-no-op NOTICE fires naming the status transition"
  else
    common_test_fail "11f: expected the non-no-op NOTICE naming the transition (see $WORKDIR/c11f.err)"
  fi
else
  common_test_fail "11f: preflight/implement --file-scope-add unexpectedly exited nonzero (see $WORKDIR/c11f.err)"
fi

# --- 11g: postflight ... plan ... --file-scope-add is now ACCEPTED and merges additively ---
# (the widened restriction this phase adds: target_status=plan alongside target_status=research)
if UTS postflight 1 plan sess_test_c11 --file-scope-add='["d.sh"]' \
    >"$WORKDIR/c11g.out" 2>"$WORKDIR/c11g.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh","c.sh","d.sh","x.sh"]' ]]; then
    common_test_pass "11g: postflight/plan --file-scope-add is accepted and merges additively"
  else
    common_test_fail "11g: expected [\"a.sh\",\"b.sh\",\"c.sh\",\"d.sh\",\"x.sh\"], got '$fs' (see $WORKDIR/c11g.err)"
  fi
else
  common_test_fail "11g: postflight/plan --file-scope-add unexpectedly exited nonzero (see $WORKDIR/c11g.err)"
fi

# --- 11h: postflight ... implement ... --file-scope-add is NOW ACCEPTED and merges additively
# (the widened restriction this phase adds: target_status=implement alongside
# target_status=research/plan -- the implement-postflight write-back consumer point forwarding a
# path git-commit-phase.sh deposited at containment-drop time). A plan file with every phase
# already [COMPLETED] is seeded first -- postflight/implement's own (unrelated-to-file-scope)
# plan-file [COMPLETED] stamp step requires a resolvable plan directory to succeed, exactly as
# Case 5/6/7/10 above already seed for the same reason; no --phase-check flag is passed, so the
# phase-check gate itself stays inactive regardless of plan content. ---
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
if UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c11 --file-scope-add='["y.sh"]' \
    >"$WORKDIR/c11h.out" 2>"$WORKDIR/c11h.err"; then
  fs="$(file_scope)"
  if [[ "$fs" == '["a.sh","b.sh","c.sh","d.sh","x.sh","y.sh"]' ]]; then
    common_test_pass "11h: postflight/implement --file-scope-add is accepted and merges additively"
  else
    common_test_fail "11h: expected [\"a.sh\",\"b.sh\",\"c.sh\",\"d.sh\",\"x.sh\",\"y.sh\"], got '$fs' (see $WORKDIR/c11h.err)"
  fi
else
  common_test_fail "11h: postflight/implement --file-scope-add unexpectedly exited nonzero (see $WORKDIR/c11h.err)"
fi

# --- 11i: a target_status that is otherwise valid for postflight but outside the three
# permitted for --file-scope-add ("partial") is STILL rejected -- preserves the target_status
# axis of the guard that 11h used to cover before this widening, distinct from 11f's operation
# axis. "partial" (not "completed") is used deliberately: "completed" is not in the script's
# general target_status enum at all and would be rejected earlier by that unrelated check,
# never reaching the --file-scope-add-specific guard this case exists to pin. ---
BEFORE_11I="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 partial sess_test_c11 --file-scope-add='["z.sh"]' \
    >"$WORKDIR/c11i.out" 2>"$WORKDIR/c11i.err"; then
  common_test_fail "11i: --file-scope-add on postflight/partial unexpectedly exited 0"
else
  AFTER_11I="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_11I" == "$AFTER_11I" ]]; then
    common_test_pass "11i: --file-scope-add rejected on postflight/partial, state unchanged"
  else
    common_test_fail "11i: --file-scope-add rejection exited non-zero but state.json changed anyway"
  fi
  if grep -q "target_status in {research, plan, implement}" "$WORKDIR/c11i.err"; then
    common_test_pass "11i: rejection error names all three permitted target statuses"
  else
    common_test_fail "11i: rejection error does not name all three permitted target statuses (see $WORKDIR/c11i.err)"
  fi
fi

task_field() { jq -r --arg f "$1" '.active_projects[0][$f] // ""' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }
task_has_field() { jq -e --arg f "$1" '.active_projects[0] | has($f)' "$FIXTURE_ROOT/specs/state.json" >/dev/null 2>&1; }

# =====================================================================
# Case 12: preflight:hold sets all three new fields and the [HOLD] marker, capturing
# prior_status from the real current status (planned, not a hardcoded literal).
# =====================================================================
common_test_info "=== Case 12: preflight:hold sets hold_reason/held_at/prior_status ==="
FIXTURE_ROOT="$WORKDIR/case12"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 plan sess_test_c12 >/dev/null 2>&1
UTS postflight 1 plan sess_test_c12 >/dev/null 2>&1   # -> planned, the pre-hold status to capture

if UTS preflight 1 hold sess_test_c12 --hold-reason="Awaiting upstream API decision" \
    >"$WORKDIR/c12.out" 2>"$WORKDIR/c12.err"; then
  st="$(task_status)"
  if [[ "$st" == "hold" ]]; then
    common_test_pass "12a: preflight:hold sets status to 'hold'"
  else
    common_test_fail "12a: expected status 'hold', got '$st' (see $WORKDIR/c12.err)"
  fi
  hr="$(task_field hold_reason)"
  if [[ "$hr" == "Awaiting upstream API decision" ]]; then
    common_test_pass "12b: hold_reason captured from --hold-reason"
  else
    common_test_fail "12b: expected hold_reason 'Awaiting upstream API decision', got '$hr'"
  fi
  ha="$(task_field held_at)"
  if [[ "$ha" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    common_test_pass "12c: held_at is a YYYY-MM-DD date ('$ha')"
  else
    common_test_fail "12c: held_at is not a YYYY-MM-DD date, got '$ha'"
  fi
  ps="$(task_field prior_status)"
  if [[ "$ps" == "planned" ]]; then
    common_test_pass "12d: prior_status captured from the REAL current status ('planned'), not a literal"
  else
    common_test_fail "12d: expected prior_status 'planned', got '$ps'"
  fi
  if grep -q '\[HOLD\]' "$FIXTURE_ROOT/specs/TODO.md" 2>/dev/null; then
    common_test_pass "12e: TODO.md regenerated with the [HOLD] marker"
  else
    common_test_fail "12e: TODO.md missing the [HOLD] marker (see $FIXTURE_ROOT/specs/TODO.md)"
  fi
  if grep -q -- '- \*\*Held\*\*:' "$FIXTURE_ROOT/specs/TODO.md" 2>/dev/null; then
    common_test_pass "12f: TODO.md renders the '- **Held**:' line"
  else
    common_test_fail "12f: TODO.md missing the '- **Held**:' line"
  fi
else
  common_test_fail "12: preflight:hold exited nonzero unexpectedly (see $WORKDIR/c12.err)"
fi

# =====================================================================
# Case 13: preflight:hold WITHOUT --hold-reason fails loudly (hard validation error), writing
# nothing to state.json.
# =====================================================================
common_test_info "=== Case 13: preflight:hold without --hold-reason fails loudly ==="
FIXTURE_ROOT="$WORKDIR/case13"
build_fixture_repo "$FIXTURE_ROOT"
BEFORE_13="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 hold sess_test_c13 >"$WORKDIR/c13.out" 2>"$WORKDIR/c13.err"; then
  common_test_fail "13: preflight:hold with no --hold-reason unexpectedly exited 0"
else
  AFTER_13="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_13" == "$AFTER_13" ]]; then
    common_test_pass "13a: missing --hold-reason is rejected, state.json unchanged"
  else
    common_test_fail "13a: missing --hold-reason rejection exited nonzero but state.json changed anyway"
  fi
  if grep -qi "hold-reason" "$WORKDIR/c13.err"; then
    common_test_pass "13b: rejection error names --hold-reason"
  else
    common_test_fail "13b: rejection error does not mention --hold-reason (see $WORKDIR/c13.err)"
  fi
fi

# =====================================================================
# Case 14: a set-then-lift round trip (preflight:unhold) restores prior_status EXACTLY and
# removes all three hold fields (field omission via del(), not nulling).
# =====================================================================
common_test_info "=== Case 14: preflight:unhold restores prior_status and clears hold fields ==="
FIXTURE_ROOT="$WORKDIR/case14"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 plan sess_test_c14 >/dev/null 2>&1
UTS postflight 1 plan sess_test_c14 >/dev/null 2>&1
UTS preflight 1 hold sess_test_c14 --hold-reason="pausing for case 14" >/dev/null 2>&1

if UTS preflight 1 unhold sess_test_c14 >"$WORKDIR/c14.out" 2>"$WORKDIR/c14.err"; then
  st="$(task_status)"
  if [[ "$st" == "planned" ]]; then
    common_test_pass "14a: preflight:unhold restores status to the exact recorded prior_status ('planned')"
  else
    common_test_fail "14a: expected status 'planned' after unhold, got '$st' (see $WORKDIR/c14.err)"
  fi
  if task_has_field hold_reason || task_has_field held_at || task_has_field prior_status; then
    common_test_fail "14b: one or more of hold_reason/held_at/prior_status still present after unhold"
  else
    common_test_pass "14b: hold_reason/held_at/prior_status all removed (field omission, not nulling)"
  fi
else
  common_test_fail "14: preflight:unhold exited nonzero unexpectedly (see $WORKDIR/c14.err)"
fi

# =====================================================================
# Case 15: preflight:unhold with a MISSING prior_status fails loudly and writes nothing -- never
# falls back to 'not_started' or any other default.
# =====================================================================
common_test_info "=== Case 15: preflight:unhold with missing prior_status fails loudly ==="
FIXTURE_ROOT="$WORKDIR/case15"
build_fixture_repo "$FIXTURE_ROOT"
# Hand-craft a "hold" entry with NO prior_status field at all (simulating a corrupted/pre-feature
# entry), bypassing UTS's own preflight:hold (which always sets prior_status) on purpose.
jq '.active_projects[0].status = "hold" | .active_projects[0].hold_reason = "manually corrupted fixture"' \
  "$FIXTURE_ROOT/specs/state.json" > "$WORKDIR/c15-state.json.tmp" && mv "$WORKDIR/c15-state.json.tmp" "$FIXTURE_ROOT/specs/state.json"
BEFORE_15="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 unhold sess_test_c15 >"$WORKDIR/c15.out" 2>"$WORKDIR/c15.err"; then
  common_test_fail "15: preflight:unhold with no prior_status unexpectedly exited 0"
else
  AFTER_15="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_15" == "$AFTER_15" ]]; then
    common_test_pass "15a: missing prior_status is rejected, state.json unchanged"
  else
    common_test_fail "15a: missing-prior_status rejection exited nonzero but state.json changed anyway"
  fi
  if grep -qi "prior_status" "$WORKDIR/c15.err"; then
    common_test_pass "15b: rejection error names prior_status"
  else
    common_test_fail "15b: rejection error does not mention prior_status (see $WORKDIR/c15.err)"
  fi
fi

# =====================================================================
# Case 16: a forced ordinary operation (preflight:implement) against an ALREADY-held task does
# NOT clear the hold -- the sticky guard keeps status=="hold" and every hold field intact. This
# is the actual mechanism (not the rank-based monotonic-max clamp) that preserves a hold across
# an /orchestrate forcing-flag override.
# =====================================================================
common_test_info "=== Case 16: an ordinary preflight write on an already-held task does not clear the hold ==="
FIXTURE_ROOT="$WORKDIR/case16"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 plan sess_test_c16 >/dev/null 2>&1
UTS postflight 1 plan sess_test_c16 >/dev/null 2>&1
UTS preflight 1 hold sess_test_c16 --hold-reason="pausing for case 16" >/dev/null 2>&1

if UTS preflight 1 implement sess_test_c16 >"$WORKDIR/c16.out" 2>"$WORKDIR/c16.err"; then
  st="$(task_status)"
  if [[ "$st" == "hold" ]]; then
    common_test_pass "16a: preflight:implement on a held task leaves status == 'hold' (sticky guard fired)"
  else
    common_test_fail "16a: expected status to stay 'hold', got '$st' (see $WORKDIR/c16.err)"
  fi
  ps="$(task_field prior_status)"
  if [[ "$ps" == "planned" ]]; then
    common_test_pass "16b: prior_status is still intact ('planned'), untouched by the forced implement"
  else
    common_test_fail "16b: expected prior_status to remain 'planned', got '$ps'"
  fi
  if grep -qi "does not clear the hold" "$WORKDIR/c16.err"; then
    common_test_pass "16c: a NOTICE names the skipped status write"
  else
    common_test_fail "16c: expected a NOTICE naming the skipped status write (see $WORKDIR/c16.err)"
  fi
else
  common_test_fail "16: preflight:implement on a held task exited nonzero unexpectedly (see $WORKDIR/c16.err)"
fi

# =====================================================================
# Case 17: --depends-on-add -- mandatory write-time cycle refusal, idempotent re-run, negative
# cases, and --dry-run rendering. Uses build_multi_task_fixture_repo (three entries,
# project_number 2 pre-existing dependencies=[1]) rather than build_fixture_repo's single-entry
# shape, since closing a cycle needs a real pre-existing edge to close against.
# =====================================================================
common_test_info "=== Case 17: --depends-on-add ==="
FIXTURE_ROOT="$WORKDIR/case17"
build_multi_task_fixture_repo "$FIXTURE_ROOT"
deps_of() { jq -c --argjson n "$1" '.active_projects[] | select(.project_number == $n) | (.dependencies // [])' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }
rationale_of() { jq -c --argjson n "$1" '.active_projects[] | select(.project_number == $n) | (.dependency_rationale // {})' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }
all_active() { jq -c '.active_projects' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }

# --- 17a: write-time cycle refusal. Pre-existing edge: entry 2 depends on entry 1. Adding
# entry 1 depends on entry 2 would close the cycle {1,2}. ---
BEFORE_17A="$(all_active)"
if UTS postflight 1 research sess_test_17a --depends-on-add='[2]' \
    >"$WORKDIR/c17a.out" 2>"$WORKDIR/c17a.err"; then
  common_test_fail "17a: cycle-closing --depends-on-add unexpectedly exited 0"
else
  AFTER_17A="$(all_active)"
  if [[ "$BEFORE_17A" == "$AFTER_17A" ]]; then
    common_test_pass "17a: cycle-closing --depends-on-add exits nonzero, dependencies[] byte-identical"
  else
    common_test_fail "17a: cycle-closing --depends-on-add exited nonzero but state.json changed anyway"
  fi
  if grep -q "Dependency cycle detected among project_number(s)" "$WORKDIR/c17a.err"; then
    common_test_pass "17a: refusal output names the cycle (matches the reused validate-state.sh verdict line)"
  else
    common_test_fail "17a: refusal output does not name the cycle (see $WORKDIR/c17a.err)"
  fi
fi

# --- 17b: the SAME cycle-closing call under --dry-run is also refused (never merely previewed
# as addable) ---
BEFORE_17B="$(all_active)"
if UTS postflight 1 research sess_test_17b --depends-on-add='[2]' --dry-run \
    >"$WORKDIR/c17b.out" 2>"$WORKDIR/c17b.err"; then
  common_test_fail "17b: cycle-closing --depends-on-add --dry-run unexpectedly exited 0"
else
  AFTER_17B="$(all_active)"
  if [[ "$BEFORE_17B" == "$AFTER_17B" ]]; then
    common_test_pass "17b: --dry-run also refuses a cycle-closing edge (exit nonzero, no state change)"
  else
    common_test_fail "17b: --dry-run cycle refusal exited nonzero but state.json changed anyway"
  fi
  if grep -q "Dependency cycle detected among project_number(s)" "$WORKDIR/c17b.err"; then
    common_test_pass "17b: --dry-run refusal output also names the cycle"
  else
    common_test_fail "17b: --dry-run refusal output does not name the cycle (see $WORKDIR/c17b.err)"
  fi
fi

# --- 17c: idempotent re-run. A valid, acyclic add (entry 3 depends on entry 1) merges once,
# then a repeated identical call is a byte-for-byte no-op. ---
if UTS postflight 3 research sess_test_17c --depends-on-add='[1]' \
    >"$WORKDIR/c17c1.out" 2>"$WORKDIR/c17c1.err"; then
  d3="$(deps_of 3)"
  if [[ "$d3" == '[1]' ]]; then
    common_test_pass "17c: valid acyclic --depends-on-add merges the edge ([1])"
  else
    common_test_fail "17c: expected dependencies [1] for entry 3, got '$d3' (see $WORKDIR/c17c1.err)"
  fi
  r3="$(rationale_of 3)"
  if [[ "$r3" == '{"1":{"kind":"serialization"}}' ]]; then
    common_test_pass "17c: dependency_rationale carries exactly one serialization entry for the added predecessor"
  else
    common_test_fail "17c: expected dependency_rationale {\"1\":{\"kind\":\"serialization\"}} for entry 3, got '$r3' (see $WORKDIR/c17c1.err)"
  fi
else
  common_test_fail "17c: valid acyclic --depends-on-add exited nonzero (see $WORKDIR/c17c1.err)"
fi
AFTER_17C1="$(all_active)"
if UTS postflight 3 research sess_test_17c2 --depends-on-add='[1]' \
    >"$WORKDIR/c17c2.out" 2>"$WORKDIR/c17c2.err"; then
  AFTER_17C2="$(all_active)"
  if [[ "$AFTER_17C1" == "$AFTER_17C2" ]]; then
    common_test_pass "17c: repeated identical --depends-on-add call is a byte-for-byte no-op (dependencies AND dependency_rationale)"
  else
    common_test_fail "17c: repeated identical --depends-on-add call changed state.json"
  fi
else
  common_test_fail "17c: idempotent re-run exited nonzero (see $WORKDIR/c17c2.err)"
fi

# --- 17d: malformed value (strings, not numbers) exits nonzero without writing state ---
BEFORE_17D="$(all_active)"
if UTS postflight 3 research sess_test_17d --depends-on-add='["x"]' \
    >"$WORKDIR/c17d.out" 2>"$WORKDIR/c17d.err"; then
  common_test_fail "17d: malformed --depends-on-add value unexpectedly exited 0"
else
  AFTER_17D="$(all_active)"
  if [[ "$BEFORE_17D" == "$AFTER_17D" ]]; then
    common_test_pass "17d: malformed --depends-on-add value exits nonzero without writing state"
  else
    common_test_fail "17d: malformed --depends-on-add value exited nonzero but state.json changed anyway"
  fi
fi

# --- 17e: self-edge refusal ---
BEFORE_17E="$(all_active)"
if UTS postflight 3 research sess_test_17e --depends-on-add='[3]' \
    >"$WORKDIR/c17e.out" 2>"$WORKDIR/c17e.err"; then
  common_test_fail "17e: self-edge --depends-on-add unexpectedly exited 0"
else
  AFTER_17E="$(all_active)"
  if [[ "$BEFORE_17E" == "$AFTER_17E" ]]; then
    common_test_pass "17e: self-edge --depends-on-add exits nonzero, state unchanged"
  else
    common_test_fail "17e: self-edge --depends-on-add exited nonzero but state.json changed anyway"
  fi
fi

# --- 17f: nonexistent predecessor refusal ---
BEFORE_17F="$(all_active)"
if UTS postflight 3 research sess_test_17f --depends-on-add='[999]' \
    >"$WORKDIR/c17f.out" 2>"$WORKDIR/c17f.err"; then
  common_test_fail "17f: nonexistent-predecessor --depends-on-add unexpectedly exited 0"
else
  AFTER_17F="$(all_active)"
  if [[ "$BEFORE_17F" == "$AFTER_17F" ]]; then
    common_test_pass "17f: nonexistent-predecessor --depends-on-add exits nonzero, state unchanged"
  else
    common_test_fail "17f: nonexistent-predecessor --depends-on-add exited nonzero but state.json changed anyway"
  fi
fi

# --- 17g: a call that would ALSO perform a real status transition is refused (status-no-op
# restriction) ---
BEFORE_17G="$(all_active)"
if UTS preflight 3 implement sess_test_17g --depends-on-add='[2]' \
    >"$WORKDIR/c17g.out" 2>"$WORKDIR/c17g.err"; then
  common_test_fail "17g: --depends-on-add on a real status transition unexpectedly exited 0"
else
  AFTER_17G="$(all_active)"
  if [[ "$BEFORE_17G" == "$AFTER_17G" ]]; then
    common_test_pass "17g: --depends-on-add on a real status transition exits nonzero, state unchanged"
  else
    common_test_fail "17g: --depends-on-add status-transition refusal exited nonzero but state.json changed anyway"
  fi
  if grep -q "CURRENT status (a no-op replay)" "$WORKDIR/c17g.err"; then
    common_test_pass "17g: rejection error names the status-no-op requirement"
  else
    common_test_fail "17g: rejection error does not name the status-no-op requirement (see $WORKDIR/c17g.err)"
  fi
fi

# --- 17h: --dry-run on a valid, acyclic, new edge prints the diff and leaves state.json
# unchanged (cmp before/after) ---
BEFORE_17H="$(all_active)"
if UTS postflight 2 research sess_test_17h --depends-on-add='[3]' --dry-run \
    >"$WORKDIR/c17h.out" 2>"$WORKDIR/c17h.err"; then
  AFTER_17H="$(all_active)"
  if [[ "$BEFORE_17H" == "$AFTER_17H" ]]; then
    common_test_pass "17h: --dry-run on a valid edge leaves state.json unchanged"
  else
    common_test_fail "17h: --dry-run on a valid edge changed state.json"
  fi
  if grep -q "dependencies union-merge" "$WORKDIR/c17h.out"; then
    common_test_pass "17h: --dry-run prints the dependencies union-merge diff"
  else
    common_test_fail "17h: --dry-run did not print the expected diff line (see $WORKDIR/c17h.out)"
  fi
  if grep -q "dependency_rationale merge (kind: serialization" "$WORKDIR/c17h.out"; then
    common_test_pass "17h: --dry-run prints the dependency_rationale merge diff"
  else
    common_test_fail "17h: --dry-run did not print the expected dependency_rationale diff line (see $WORKDIR/c17h.out)"
  fi
  r2="$(rationale_of 2)"
  if [[ "$r2" == '{}' ]]; then
    common_test_pass "17h: --dry-run writes nothing -- dependency_rationale for entry 2 stays absent/empty"
  else
    common_test_fail "17h: --dry-run on a valid edge changed dependency_rationale for entry 2, got '$r2'"
  fi
else
  common_test_fail "17h: --dry-run on a valid edge exited nonzero unexpectedly (see $WORKDIR/c17h.err)"
fi

# =====================================================================
# Case 18: preflight:edge_only -- the not_started --depends-on-add admission gap. Fresh fixture
# (own FIXTURE_ROOT) so entries 1-3's Case 17 mutations never leak in. Entry 4 is the
# not_started dependent; entry 1 pre-exists with dependencies=[4] so 18d has a real reverse edge
# to close a cycle against.
# =====================================================================
common_test_info "=== Case 18: preflight:edge_only ==="
FIXTURE_ROOT="$WORKDIR/case18"
build_multi_task_fixture_repo "$FIXTURE_ROOT"

# --- 18a: preflight 4 edge_only --depends-on-add=[3] succeeds, merges the edge, leaves status
# not_started (acceptance 1). Predecessor 3 is chosen deliberately over 2: entry 1 already
# depends on entry 4, and entry 2 depends on entry 1, so entry 2 transitively depends on entry
# 4 already -- making entry 4 depend on entry 2 would close a REAL cycle (4->2->1->4), which
# would make this "valid acyclic add" sub-case indistinguishable from 18d's cycle-refusal
# sub-case. Entry 3 has no dependents and depends on nothing, so it is genuinely acyclic. ---
BEFORE_18A_STATUS="$(jq -r '.active_projects[] | select(.project_number == 4) | .status' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 4 edge_only sess_test_18a --depends-on-add='[3]' \
    >"$WORKDIR/c18a.out" 2>"$WORKDIR/c18a.err"; then
  d4="$(deps_of 4)"
  st4="$(jq -r '.active_projects[] | select(.project_number == 4) | .status' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$d4" == '[3]' ]]; then
    common_test_pass "18a: preflight edge_only --depends-on-add merges the edge ([3]) on a not_started task"
  else
    common_test_fail "18a: expected dependencies [3] for entry 4, got '$d4' (see $WORKDIR/c18a.err)"
  fi
  if [[ "$st4" == "not_started" && "$st4" == "$BEFORE_18A_STATUS" ]]; then
    common_test_pass "18a: entry 4's status stays 'not_started' after the edge-only call"
  else
    common_test_fail "18a: entry 4's status changed (before='$BEFORE_18A_STATUS', after='$st4')"
  fi
else
  common_test_fail "18a: preflight edge_only --depends-on-add on a not_started task exited nonzero (see $WORKDIR/c18a.err)"
fi

# --- 18b: preflight 4 edge_only WITHOUT --depends-on-add is refused with the new named error,
# writing nothing ---
BEFORE_18B="$(all_active)"
if UTS preflight 4 edge_only sess_test_18b \
    >"$WORKDIR/c18b.out" 2>"$WORKDIR/c18b.err"; then
  common_test_fail "18b: preflight edge_only without --depends-on-add unexpectedly exited 0"
else
  AFTER_18B="$(all_active)"
  if [[ "$BEFORE_18B" == "$AFTER_18B" ]]; then
    common_test_pass "18b: preflight edge_only without --depends-on-add exits nonzero, state unchanged"
  else
    common_test_fail "18b: preflight edge_only without --depends-on-add exited nonzero but state.json changed anyway"
  fi
  if grep -q "requires --depends-on-add" "$WORKDIR/c18b.err"; then
    common_test_pass "18b: rejection names the edge_only-requires---depends-on-add restriction"
  else
    common_test_fail "18b: rejection does not name the edge_only restriction (see $WORKDIR/c18b.err)"
  fi
fi

# --- 18c: postflight 4 edge_only is refused by the preflight-only guard ---
BEFORE_18C="$(all_active)"
if UTS postflight 4 edge_only sess_test_18c --depends-on-add='[2]' \
    >"$WORKDIR/c18c.out" 2>"$WORKDIR/c18c.err"; then
  common_test_fail "18c: postflight edge_only unexpectedly exited 0"
else
  AFTER_18C="$(all_active)"
  if [[ "$BEFORE_18C" == "$AFTER_18C" ]]; then
    common_test_pass "18c: postflight edge_only exits nonzero (preflight-only guard), state unchanged"
  else
    common_test_fail "18c: postflight edge_only exited nonzero but state.json changed anyway"
  fi
  if grep -q "is only valid with operation=preflight" "$WORKDIR/c18c.err"; then
    common_test_pass "18c: rejection names the preflight-only restriction"
  else
    common_test_fail "18c: rejection does not name the preflight-only restriction (see $WORKDIR/c18c.err)"
  fi
fi

# --- 18d: a cycle-closing edge onto the not_started entry is refused by the write-time cycle
# check, on the real path and under --dry-run, with state unchanged (entry 1 already depends on
# entry 4, so entry 4 depending on entry 1 closes cycle {1,4}) ---
BEFORE_18D="$(all_active)"
if UTS preflight 4 edge_only sess_test_18d --depends-on-add='[1]' \
    >"$WORKDIR/c18d1.out" 2>"$WORKDIR/c18d1.err"; then
  common_test_fail "18d: cycle-closing preflight edge_only unexpectedly exited 0"
else
  AFTER_18D1="$(all_active)"
  if [[ "$BEFORE_18D" == "$AFTER_18D1" ]]; then
    common_test_pass "18d: cycle-closing preflight edge_only (real path) exits nonzero, state unchanged"
  else
    common_test_fail "18d: cycle-closing preflight edge_only (real path) exited nonzero but state.json changed anyway"
  fi
  if grep -q "Dependency cycle detected among project_number(s)" "$WORKDIR/c18d1.err"; then
    common_test_pass "18d: real-path refusal names the cycle"
  else
    common_test_fail "18d: real-path refusal does not name the cycle (see $WORKDIR/c18d1.err)"
  fi
fi
if UTS preflight 4 edge_only sess_test_18d2 --depends-on-add='[1]' --dry-run \
    >"$WORKDIR/c18d2.out" 2>"$WORKDIR/c18d2.err"; then
  common_test_fail "18d: cycle-closing preflight edge_only --dry-run unexpectedly exited 0"
else
  AFTER_18D2="$(all_active)"
  if [[ "$BEFORE_18D" == "$AFTER_18D2" ]]; then
    common_test_pass "18d: cycle-closing preflight edge_only (--dry-run) exits nonzero, state unchanged"
  else
    common_test_fail "18d: cycle-closing preflight edge_only (--dry-run) exited nonzero but state.json changed anyway"
  fi
  if grep -q "Dependency cycle detected among project_number(s)" "$WORKDIR/c18d2.err"; then
    common_test_pass "18d: --dry-run refusal also names the cycle"
  else
    common_test_fail "18d: --dry-run refusal does not name the cycle (see $WORKDIR/c18d2.err)"
  fi
fi

# --- 18e: malformed value, self-edge, missing-predecessor each exit nonzero with state
# unchanged on the new edge_only path ---
BEFORE_18E="$(all_active)"
if UTS preflight 4 edge_only sess_test_18e1 --depends-on-add='["x"]' \
    >"$WORKDIR/c18e1.out" 2>"$WORKDIR/c18e1.err"; then
  common_test_fail "18e: malformed --depends-on-add value on edge_only unexpectedly exited 0"
else
  AFTER_18E1="$(all_active)"
  if [[ "$BEFORE_18E" == "$AFTER_18E1" ]]; then
    common_test_pass "18e: malformed --depends-on-add value on edge_only exits nonzero, state unchanged"
  else
    common_test_fail "18e: malformed --depends-on-add value on edge_only exited nonzero but state.json changed anyway"
  fi
fi
if UTS preflight 4 edge_only sess_test_18e2 --depends-on-add='[4]' \
    >"$WORKDIR/c18e2.out" 2>"$WORKDIR/c18e2.err"; then
  common_test_fail "18e: self-edge --depends-on-add on edge_only unexpectedly exited 0"
else
  AFTER_18E2="$(all_active)"
  if [[ "$BEFORE_18E" == "$AFTER_18E2" ]]; then
    common_test_pass "18e: self-edge --depends-on-add on edge_only exits nonzero, state unchanged"
  else
    common_test_fail "18e: self-edge --depends-on-add on edge_only exited nonzero but state.json changed anyway"
  fi
fi
if UTS preflight 4 edge_only sess_test_18e3 --depends-on-add='[999]' \
    >"$WORKDIR/c18e3.out" 2>"$WORKDIR/c18e3.err"; then
  common_test_fail "18e: nonexistent-predecessor --depends-on-add on edge_only unexpectedly exited 0"
else
  AFTER_18E3="$(all_active)"
  if [[ "$BEFORE_18E" == "$AFTER_18E3" ]]; then
    common_test_pass "18e: nonexistent-predecessor --depends-on-add on edge_only exits nonzero, state unchanged"
  else
    common_test_fail "18e: nonexistent-predecessor --depends-on-add on edge_only exited nonzero but state.json changed anyway"
  fi
fi

# --- 18f: a repeated identical edge_only call is a byte-for-byte no-op (idempotence) ---
AFTER_18A="$(all_active)"
if UTS preflight 4 edge_only sess_test_18f --depends-on-add='[3]' \
    >"$WORKDIR/c18f.out" 2>"$WORKDIR/c18f.err"; then
  AFTER_18F="$(all_active)"
  if [[ "$AFTER_18A" == "$AFTER_18F" ]]; then
    common_test_pass "18f: repeated identical preflight edge_only call is a byte-for-byte no-op"
  else
    common_test_fail "18f: repeated identical preflight edge_only call changed state.json"
  fi
else
  common_test_fail "18f: repeated identical preflight edge_only call exited nonzero (see $WORKDIR/c18f.err)"
fi

# --- 18g: edge_only against a NON-not_started task is refused by the pre-existing no-op check
# (byte-identical message to the pre-change form -- no not_started-only hint sentence) ---
BEFORE_18G="$(all_active)"
if UTS preflight 1 edge_only sess_test_18g --depends-on-add='[2]' \
    >"$WORKDIR/c18g.out" 2>"$WORKDIR/c18g.err"; then
  common_test_fail "18g: edge_only against a researched (non-not_started) task unexpectedly exited 0"
else
  AFTER_18G="$(all_active)"
  if [[ "$BEFORE_18G" == "$AFTER_18G" ]]; then
    common_test_pass "18g: edge_only against a non-not_started task exits nonzero, state unchanged"
  else
    common_test_fail "18g: edge_only against a non-not_started task exited nonzero but state.json changed anyway"
  fi
  if grep -q "CURRENT status (a no-op replay)" "$WORKDIR/c18g.err"; then
    common_test_pass "18g: rejection names the pre-existing status-no-op requirement"
  else
    common_test_fail "18g: rejection does not name the status-no-op requirement (see $WORKDIR/c18g.err)"
  fi
  if grep -q "edge_only <session_id>" "$WORKDIR/c18g.err"; then
    common_test_fail "18g: rejection unexpectedly carries the not_started-only hint sentence for a non-not_started task (see $WORKDIR/c18g.err)"
  else
    common_test_pass "18g: rejection does NOT carry the not_started-only hint sentence (message stays byte-identical to the pre-change form for this status)"
  fi
fi

# =====================================================================
# Case 19: preflight:implement --file-scope-add -- the status-no-op branch of the mid-dispatch
# scope-widening consumer point (Case 11's 11f sub-case exercises the same operation/
# target_status pair's real-write branch, against a non-implementing task). Fresh fixture, own
# FIXTURE_ROOT, so Case 11/17/18's mutations never leak in.
# =====================================================================
common_test_info "=== Case 19: preflight:implement --file-scope-add (status no-op branch) ==="
FIXTURE_ROOT="$WORKDIR/case19"
build_fixture_repo "$FIXTURE_ROOT"

UTS preflight 1 implement sess_test_c19setup >"$WORKDIR/c19setup.out" 2>"$WORKDIR/c19setup.err" || true

# --- 19a: against a task already at "implementing", --file-scope-add merges the paths and
# leaves status, last_updated, and session_id byte-identical (the status-no-op branch) ---
BEFORE_19A="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 implement sess_test_c19a --file-scope-add='["m.sh","n.sh"]' \
    >"$WORKDIR/c19a.out" 2>"$WORKDIR/c19a.err"; then
  fs="$(file_scope)"
  AFTER_19A="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$fs" == '["m.sh","n.sh"]' ]]; then
    common_test_pass "19a: preflight/implement --file-scope-add merges the paths against an implementing task"
  else
    common_test_fail "19a: expected [\"m.sh\",\"n.sh\"], got '$fs' (see $WORKDIR/c19a.err)"
  fi
  if [[ "$BEFORE_19A" == "$AFTER_19A" ]]; then
    common_test_pass "19a: status, last_updated, and session_id stay byte-identical (status-no-op branch)"
  else
    common_test_fail "19a: expected status/last_updated/session_id unchanged, before='$BEFORE_19A' after='$AFTER_19A'"
  fi
else
  common_test_fail "19a: preflight/implement --file-scope-add against an implementing task exited nonzero (see $WORKDIR/c19a.err)"
fi

# --- 19b: re-running the identical call is idempotent on both the merge and the byte-identical
# status/last_updated/session_id fields ---
BEFORE_19B="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 implement sess_test_c19b --file-scope-add='["m.sh","n.sh"]' \
    >"$WORKDIR/c19b.out" 2>"$WORKDIR/c19b.err"; then
  fs="$(file_scope)"
  AFTER_19B="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$fs" == '["m.sh","n.sh"]' ]]; then
    common_test_pass "19b: repeated identical call is idempotent on file_scope"
  else
    common_test_fail "19b: expected unchanged [\"m.sh\",\"n.sh\"], got '$fs' (see $WORKDIR/c19b.err)"
  fi
  if [[ "$BEFORE_19B" == "$AFTER_19B" ]]; then
    common_test_pass "19b: status, last_updated, and session_id stay byte-identical on the repeat"
  else
    common_test_fail "19b: expected status/last_updated/session_id unchanged on repeat, before='$BEFORE_19B' after='$AFTER_19B'"
  fi
else
  common_test_fail "19b: repeated preflight/implement --file-scope-add exited nonzero (see $WORKDIR/c19b.err)"
fi

# --- 19c: a malformed value is still a hard exit 1 on this pair too, writing nothing ---
BEFORE_19C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 implement sess_test_c19c --file-scope-add='{"bad":1}' \
    >"$WORKDIR/c19c.out" 2>"$WORKDIR/c19c.err"; then
  common_test_fail "19c: malformed --file-scope-add value on preflight/implement unexpectedly exited 0"
else
  AFTER_19C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_19C" == "$AFTER_19C" ]]; then
    common_test_pass "19c: malformed --file-scope-add value on preflight/implement exits non-zero without writing state"
  else
    common_test_fail "19c: malformed --file-scope-add value exited non-zero but state.json changed anyway"
  fi
fi

# --- 19d: a still-invalid pair's refusal message names all four permitted combinations ---
BEFORE_19D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 research sess_test_c19d --file-scope-add='["p.sh"]' \
    >"$WORKDIR/c19d.out" 2>"$WORKDIR/c19d.err"; then
  common_test_fail "19d: --file-scope-add on preflight/research unexpectedly exited 0"
else
  AFTER_19D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_19D" == "$AFTER_19D" ]]; then
    common_test_pass "19d: --file-scope-add rejected on preflight/research, state unchanged"
  else
    common_test_fail "19d: --file-scope-add rejection exited non-zero but state.json changed anyway"
  fi
  if grep -q "target_status in {research, plan, implement}" "$WORKDIR/c19d.err" \
      && grep -q "operation=preflight and target_status=implement" "$WORKDIR/c19d.err"; then
    common_test_pass "19d: rejection error names all four permitted combinations"
  else
    common_test_fail "19d: rejection error does not name all four permitted combinations (see $WORKDIR/c19d.err)"
  fi
fi

# =====================================================================
# Case 20: the lead-call gate on the finalizing postflight:implement write (exit 8). Covers (a)
# an unsignalled call refuses with the new code and writes nothing, (b) the refusal names the
# preflight...--file-scope-add alternative, (c) UPDATE_TASK_STATUS_LEAD_CALL=1 lets the write
# proceed exactly as before, (d) the operator override UPDATE_TASK_STATUS_ALLOW_DIRECT=1 also
# lets it proceed, and (e) the gate does not fire on postflight research/plan/partial or the
# preflight/implement --file-scope-add pair.
# =====================================================================
common_test_info "=== Case 20: lead-call gate on postflight:implement (exit 8) ==="

# --- 20a/20b: fresh fixture, brought to "implementing"; a plan file with every phase already
# [COMPLETED] is seeded so the (unrelated-to-this-gate) optional plan-file stamp step has a
# resolvable plan directory on the later acceptance sub-case, exactly as Case 11's 11h seeds for
# the same reason. An unsignalled postflight/implement call refuses with exit 8, writes nothing,
# and names the --file-scope-add alternative. ---
FIXTURE_ROOT="$WORKDIR/case20ab"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c20setup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF

BEFORE_20A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 implement sess_test_c20a >"$WORKDIR/c20a.out" 2>"$WORKDIR/c20a.err"
rc20a=$?
if [[ "$rc20a" -eq 8 ]]; then
  common_test_pass "20a: unsignalled postflight/implement exits with the new code (8)"
else
  common_test_fail "20a: expected exit 8, got $rc20a (see $WORKDIR/c20a.err)"
fi
AFTER_20A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_20A" == "$AFTER_20A" ]]; then
  common_test_pass "20a: state.json is byte-identical after the refusal (nothing written)"
else
  common_test_fail "20a: state.json changed despite the refusal, before='$BEFORE_20A' after='$AFTER_20A'"
fi
if grep -q "preflight 1 implement <session_id> --file-scope-add" "$WORKDIR/c20a.err"; then
  common_test_pass "20b: the refusal names the preflight implement --file-scope-add alternative"
else
  common_test_fail "20b: the refusal does not name the --file-scope-add alternative (see $WORKDIR/c20a.err)"
fi

# --- 20c: UPDATE_TASK_STATUS_LEAD_CALL=1 lets the SAME call proceed exactly as before (the
# real implementing -> completed transition fires) ---
BEFORE_20C_STATUS="$(task_status)"
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c20c \
    >"$WORKDIR/c20c.out" 2>"$WORKDIR/c20c.err"
rc20c=$?
if [[ "$rc20c" -eq 0 ]]; then
  st20c="$(task_status)"
  if [[ "$BEFORE_20C_STATUS" == "implementing" && "$st20c" == "completed" ]]; then
    common_test_pass "20c: UPDATE_TASK_STATUS_LEAD_CALL=1 lets the write proceed (implementing -> completed)"
  else
    common_test_fail "20c: expected implementing -> completed, got '$BEFORE_20C_STATUS' -> '$st20c'"
  fi
else
  common_test_fail "20c: UPDATE_TASK_STATUS_LEAD_CALL=1 postflight/implement exited nonzero ($rc20c, see $WORKDIR/c20c.err)"
fi

# --- 20d: the operator override UPDATE_TASK_STATUS_ALLOW_DIRECT=1 also lets an unsignalled call
# proceed (fresh fixture, since 20a-c's task is now terminal) ---
FIXTURE_ROOT="$WORKDIR/case20d"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c20dsetup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
UPDATE_TASK_STATUS_ALLOW_DIRECT=1 UTS postflight 1 implement sess_test_c20d \
    >"$WORKDIR/c20d.out" 2>"$WORKDIR/c20d.err"
rc20d=$?
if [[ "$rc20d" -eq 0 ]]; then
  st20d="$(task_status)"
  if [[ "$st20d" == "completed" ]]; then
    common_test_pass "20d: the operator override UPDATE_TASK_STATUS_ALLOW_DIRECT=1 lets an unsignalled call proceed"
  else
    common_test_fail "20d: expected status 'completed' under the operator override, got '$st20d'"
  fi
else
  common_test_fail "20d: UPDATE_TASK_STATUS_ALLOW_DIRECT=1 postflight/implement exited nonzero ($rc20d, see $WORKDIR/c20d.err)"
fi

# --- 20e: the gate does not fire on postflight research/plan/partial or the preflight/implement
# --file-scope-add pair (fresh fixture, walked through its own natural lifecycle) ---
FIXTURE_ROOT="$WORKDIR/case20e"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 research sess_test_c20e >/dev/null 2>&1 || true
UTS postflight 1 research sess_test_c20e >"$WORKDIR/c20e1.out" 2>"$WORKDIR/c20e1.err"
rc20e1=$?
if [[ "$rc20e1" -ne 8 ]]; then
  common_test_pass "20e: postflight/research is not refused by the implement-only gate"
else
  common_test_fail "20e: postflight/research was unexpectedly refused with exit 8 (see $WORKDIR/c20e1.err)"
fi
UTS preflight 1 plan sess_test_c20e >/dev/null 2>&1 || true
UTS postflight 1 plan sess_test_c20e >"$WORKDIR/c20e2.out" 2>"$WORKDIR/c20e2.err"
rc20e2=$?
if [[ "$rc20e2" -ne 8 ]]; then
  common_test_pass "20e: postflight/plan is not refused by the implement-only gate"
else
  common_test_fail "20e: postflight/plan was unexpectedly refused with exit 8 (see $WORKDIR/c20e2.err)"
fi
UTS postflight 1 partial sess_test_c20e >"$WORKDIR/c20e3.out" 2>"$WORKDIR/c20e3.err"
rc20e3=$?
if [[ "$rc20e3" -ne 8 ]]; then
  common_test_pass "20e: postflight/partial is not refused by the implement-only gate"
else
  common_test_fail "20e: postflight/partial was unexpectedly refused with exit 8 (see $WORKDIR/c20e3.err)"
fi
UTS preflight 1 implement sess_test_c20e --file-scope-add='["q.sh"]' \
    >"$WORKDIR/c20e4.out" 2>"$WORKDIR/c20e4.err"
rc20e4=$?
if [[ "$rc20e4" -ne 8 ]]; then
  common_test_pass "20e: preflight/implement --file-scope-add is not refused by the postflight-only gate"
else
  common_test_fail "20e: preflight/implement --file-scope-add was unexpectedly refused with exit 8 (see $WORKDIR/c20e4.err)"
fi

# =====================================================================
# Case 21: --route-verdict / --dispatch-seq
#
# Covers: accept (research-phase and plan-phase, both real-write and status-no-op branches),
# reject-malformed (non-object value, missing verdict/rationale/evidence, wrong-set verdict,
# hold_until with no/malformed condition), reject-wrong-operation (preflight), overwrite-current
# (a second accepted call replaces route_verdict, never merges), append-and-trim-history (more
# than 10 accepted calls trims to the last 10), and absent-is-a-no-op (no flag -> byte-identical
# state.json).
# =====================================================================
common_test_info "=== Case 21: --route-verdict / --dispatch-seq ==="
FIXTURE_ROOT="$WORKDIR/case21"
build_fixture_repo "$FIXTURE_ROOT"
route_verdict() { jq -c '.active_projects[0].route_verdict' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }
route_verdict_history() { jq -c '.active_projects[0].route_verdict_history' "$FIXTURE_ROOT/specs/state.json" 2>/dev/null; }

UTS preflight 1 research sess_test_c21 >"$WORKDIR/c21pre.out" 2>"$WORKDIR/c21pre.err" || true

# --- 21a: accept, research phase, real-write branch (postflight/research moves not_started -> researched) ---
if UTS postflight 1 research sess_test_c21 \
    --route-verdict='{"verdict":"phased_plan","rationale":"needs phases","evidence":["x"]}' --dispatch-seq=3 \
    >"$WORKDIR/c21a.out" 2>"$WORKDIR/c21a.err"; then
  rv="$(route_verdict)"
  if [[ "$rv" == '{"verdict":"phased_plan","rationale":"needs phases","evidence":["x"]}' ]]; then
    common_test_pass "21a: route_verdict written on the real-write branch"
  else
    common_test_fail "21a: expected the phased_plan object, got '$rv'"
  fi
  hist="$(route_verdict_history)"
  if [[ "$(echo "$hist" | jq 'length')" == "1" ]] \
      && [[ "$(echo "$hist" | jq -r '.[0].phase')" == "research" ]] \
      && [[ "$(echo "$hist" | jq -r '.[0].dispatch_seq')" == "3" ]] \
      && [[ "$(echo "$hist" | jq -r '.[0].disposition')" == "accepted" ]]; then
    common_test_pass "21a: route_verdict_history carries one well-formed entry (phase=research, dispatch_seq=3, disposition=accepted)"
  else
    common_test_fail "21a: expected a well-formed single history entry, got: $hist"
  fi
else
  common_test_fail "21a: postflight with --route-verdict exited nonzero (see $WORKDIR/c21a.err)"
fi

# --- 21b: overwrite-current -- a second accepted call (status no-op: already 'researched') replaces route_verdict, never merges ---
if UTS postflight 1 research sess_test_c21 \
    --route-verdict='{"verdict":"implement_direct","rationale":"spec is sufficient","evidence":[]}' --dispatch-seq=4 \
    >"$WORKDIR/c21b.out" 2>"$WORKDIR/c21b.err"; then
  rv="$(route_verdict)"
  if [[ "$rv" == '{"verdict":"implement_direct","rationale":"spec is sufficient","evidence":[]}' ]]; then
    common_test_pass "21b: route_verdict OVERWRITTEN by the second call (no merge with the first)"
  else
    common_test_fail "21b: expected the implement_direct object (overwritten), got '$rv'"
  fi
  hist="$(route_verdict_history)"
  if [[ "$(echo "$hist" | jq 'length')" == "2" ]]; then
    common_test_pass "21b: route_verdict_history APPENDED (now 2 entries, never overwritten)"
  else
    common_test_fail "21b: expected 2 history entries after the second accepted call, got: $hist"
  fi
else
  common_test_fail "21b: idempotent-branch postflight with --route-verdict exited nonzero (see $WORKDIR/c21b.err)"
fi

# --- 21c: append-and-trim-history -- 10 more accepted calls (12 total) trims to the last 10 ---
for i in $(seq 5 14); do
  UTS postflight 1 research sess_test_c21 \
    --route-verdict="{\"verdict\":\"divide\",\"rationale\":\"fixture $i\",\"evidence\":[]}" --dispatch-seq="$i" \
    >"$WORKDIR/c21c_$i.out" 2>"$WORKDIR/c21c_$i.err" || true
done
hist="$(route_verdict_history)"
hist_len="$(echo "$hist" | jq 'length')"
if [[ "$hist_len" == "10" ]]; then
  common_test_pass "21c: route_verdict_history trimmed to exactly 10 entries after 12 accepted calls"
else
  common_test_fail "21c: expected exactly 10 history entries after trimming, got $hist_len: $hist"
fi
oldest_seq="$(echo "$hist" | jq -r '.[0].dispatch_seq')"
newest_seq="$(echo "$hist" | jq -r '.[-1].dispatch_seq')"
if [[ "$oldest_seq" == "5" && "$newest_seq" == "14" ]]; then
  common_test_pass "21c: trim keeps the MOST RECENT 10 entries (oldest=5, newest=14), dropping the two oldest (dispatch_seq 3,4)"
else
  common_test_fail "21c: expected oldest=5 newest=14 after trim, got oldest=$oldest_seq newest=$newest_seq"
fi

# --- 21d: accept, plan phase ---
FIXTURE_ROOT="$WORKDIR/case21d"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 plan sess_test_c21d >/dev/null 2>&1 || true
if UTS postflight 1 plan sess_test_c21d \
    --route-verdict='{"verdict":"implement","rationale":"plan is ready","evidence":[]}' --dispatch-seq=9 \
    >"$WORKDIR/c21d.out" 2>"$WORKDIR/c21d.err"; then
  rv="$(jq -c '.active_projects[0].route_verdict' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$rv" == '{"verdict":"implement","rationale":"plan is ready","evidence":[]}' ]]; then
    common_test_pass "21d: route_verdict accepted under plan phase"
  else
    common_test_fail "21d: expected the implement object under plan phase, got '$rv'"
  fi
else
  common_test_fail "21d: postflight/plan with --route-verdict exited nonzero (see $WORKDIR/c21d.err)"
fi

# --- 21e: reject-malformed -- non-object value ---
UTS postflight 1 plan sess_test_c21d --route-verdict='"not an object"' --dispatch-seq=10 \
    >"$WORKDIR/c21e.out" 2>"$WORKDIR/c21e.err"
if [[ $? -ne 0 ]] && grep -q "must be a JSON object" "$WORKDIR/c21e.err"; then
  common_test_pass "21e: a non-object --route-verdict value is a hard validation error"
else
  common_test_fail "21e: expected a hard validation error naming the object requirement (see $WORKDIR/c21e.err)"
fi

# --- 21f: reject-malformed -- missing verdict ---
UTS postflight 1 plan sess_test_c21d --route-verdict='{"rationale":"x","evidence":[]}' --dispatch-seq=10 \
    >"$WORKDIR/c21f.out" 2>"$WORKDIR/c21f.err"
if [[ $? -ne 0 ]] && grep -q "verdict is missing or empty" "$WORKDIR/c21f.err"; then
  common_test_pass "21f: a --route-verdict with missing verdict is a hard validation error"
else
  common_test_fail "21f: expected a hard validation error naming the missing verdict (see $WORKDIR/c21f.err)"
fi

# --- 21g: reject-malformed -- a research-only verdict under plan phase (wrong-set rule) ---
UTS postflight 1 plan sess_test_c21d --route-verdict='{"verdict":"phased_plan","rationale":"x","evidence":[]}' --dispatch-seq=10 \
    >"$WORKDIR/c21g.out" 2>"$WORKDIR/c21g.err"
if [[ $? -ne 0 ]] && grep -q "wrong-set rule" "$WORKDIR/c21g.err"; then
  common_test_pass "21g: a wrong-set verdict is a hard validation error naming the wrong-set rule"
else
  common_test_fail "21g: expected a hard validation error naming the wrong-set rule (see $WORKDIR/c21g.err)"
fi

# --- 21h: reject-malformed -- hold_until with no condition ---
UTS postflight 1 plan sess_test_c21d --route-verdict='{"verdict":"hold_until","rationale":"x","evidence":[]}' --dispatch-seq=10 \
    >"$WORKDIR/c21h.out" 2>"$WORKDIR/c21h.err"
if [[ $? -ne 0 ]] && grep -q "hold_until requires a condition" "$WORKDIR/c21h.err"; then
  common_test_pass "21h: hold_until with no condition is a hard validation error"
else
  common_test_fail "21h: expected a hard validation error naming the missing condition (see $WORKDIR/c21h.err)"
fi

# --- 21i: reject-malformed -- hold_until with a malformed condition ---
UTS postflight 1 plan sess_test_c21d --route-verdict='{"verdict":"hold_until","rationale":"x","evidence":[],"condition":{"kind":"path_exists"}}' --dispatch-seq=10 \
    >"$WORKDIR/c21i.out" 2>"$WORKDIR/c21i.err"
if [[ $? -ne 0 ]] && grep -q "condition is malformed" "$WORKDIR/c21i.err"; then
  common_test_pass "21i: hold_until with a malformed condition is a hard validation error"
else
  common_test_fail "21i: expected a hard validation error naming the malformed condition (see $WORKDIR/c21i.err)"
fi

# --- 21j: reject-malformed -- --route-verdict without --dispatch-seq ---
UTS postflight 1 plan sess_test_c21d --route-verdict='{"verdict":"implement","rationale":"x","evidence":[]}' \
    >"$WORKDIR/c21j.out" 2>"$WORKDIR/c21j.err"
if [[ $? -ne 0 ]] && grep -q "requires --dispatch-seq" "$WORKDIR/c21j.err"; then
  common_test_pass "21j: --route-verdict without --dispatch-seq is a hard validation error"
else
  common_test_fail "21j: expected a hard validation error naming the --dispatch-seq requirement (see $WORKDIR/c21j.err)"
fi

# --- 21k: reject-malformed -- --dispatch-seq without --route-verdict (companion-only) ---
UTS postflight 1 plan sess_test_c21d --dispatch-seq=10 \
    >"$WORKDIR/c21k.out" 2>"$WORKDIR/c21k.err"
if [[ $? -ne 0 ]] && grep -q "only valid alongside --route-verdict" "$WORKDIR/c21k.err"; then
  common_test_pass "21k: --dispatch-seq without --route-verdict is a hard validation error"
else
  common_test_fail "21k: expected a hard validation error naming the companion-only restriction (see $WORKDIR/c21k.err)"
fi

# --- 21l: reject-wrong-operation -- preflight ---
FIXTURE_ROOT="$WORKDIR/case21l"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c21l --route-verdict='{"verdict":"implement","rationale":"x","evidence":[]}' --dispatch-seq=1 \
    >"$WORKDIR/c21l.out" 2>"$WORKDIR/c21l.err"
if [[ $? -ne 0 ]] && grep -q "only valid with operation=postflight" "$WORKDIR/c21l.err"; then
  common_test_pass "21l: --route-verdict on a preflight call is a hard validation error naming the restriction"
else
  common_test_fail "21l: expected a hard validation error naming the postflight restriction (see $WORKDIR/c21l.err)"
fi

# --- 21m: reject-malformed -- target_status outside {research, plan, needs_research} ---
UTS postflight 1 implement sess_test_c21l --route-verdict='{"verdict":"implement","rationale":"x","evidence":[]}' --dispatch-seq=1 \
    >"$WORKDIR/c21m.out" 2>"$WORKDIR/c21m.err"
if [[ $? -ne 0 ]] && grep -q "research, plan, needs_research" "$WORKDIR/c21m.err"; then
  common_test_pass "21m: --route-verdict under target_status=implement is a hard validation error naming the permitted set"
else
  common_test_fail "21m: expected a hard validation error naming the permitted target_status set (see $WORKDIR/c21m.err)"
fi

# --- 21n: absent-is-a-no-op -- no --route-verdict/--dispatch-seq flags leaves state.json byte-identical ---
FIXTURE_ROOT="$WORKDIR/case21n"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 research sess_test_c21n >/dev/null 2>&1 || true
BEFORE_21N="$(cat "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 research sess_test_c21n >"$WORKDIR/c21n.out" 2>"$WORKDIR/c21n.err"
rc21n=$?
AFTER_21N_PRE_STATUS_CHANGE="$(jq -c 'del(.active_projects[0].status, .active_projects[0].last_updated, .active_projects[0].session_id)' "$FIXTURE_ROOT/specs/state.json")"
BEFORE_21N_SAME_FIELDS="$(echo "$BEFORE_21N" | jq -c 'del(.active_projects[0].status, .active_projects[0].last_updated, .active_projects[0].session_id)')"
if [[ "$rc21n" -eq 0 ]] && [[ "$AFTER_21N_PRE_STATUS_CHANGE" == "$BEFORE_21N_SAME_FIELDS" ]] \
    && [[ "$(jq 'has("route_verdict")' <<< "$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")")" == "false" ]] \
    && [[ "$(jq 'has("route_verdict_history")' <<< "$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")")" == "false" ]]; then
  common_test_pass "21n: absent --route-verdict/--dispatch-seq is a byte-for-byte no-op (no route_verdict/route_verdict_history fields written)"
else
  common_test_fail "21n: expected an untouched entry with no route_verdict fields, got: $(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
fi

# =====================================================================
# External-source-store fixture: SOURCE_STORE_SCRIPTS must resolve through the
# .claude-extensions.json indirection when REPO_ROOT holds no local agent-system/extensions of
# its own, not the bare "$REPO_ROOT/agent-system/extensions/core/scripts" path this suite relied
# on before. Reproduces the condition synthetically since this repository owns its own source
# store and cannot otherwise exhibit it.
# =====================================================================
common_test_info "=== external-source-store fixture: SOURCE_STORE_SCRIPTS resolution ==="
EXTSTORE_FIXTURE_ROOT="$(mktemp -d)"
cat > "$EXTSTORE_FIXTURE_ROOT/.claude-extensions.json" <<EOF
{"extensions":{"core":{"source_dir":"$SOURCE_STORE_EXT_ROOT/core"}}}
EOF

EXTSTORE_RESOLVED="$(REPO_ROOT="$EXTSTORE_FIXTURE_ROOT" bash -c '
  source "'"$SCRIPT_DIR"'/../lib/common.sh"
  ext_root="$(common_test_ext_root "$REPO_ROOT")" || ext_root=""
  printf "%s" "$ext_root"
')"
if [[ -n "$EXTSTORE_RESOLVED" && -f "$EXTSTORE_RESOLVED/core/scripts/update-task-status.sh" ]]; then
  common_test_pass "SOURCE_STORE_SCRIPTS resolves via the .claude-extensions.json indirection against the external-source-store fixture"
else
  common_test_fail "SOURCE_STORE_SCRIPTS did not resolve against the external-source-store fixture (got '$EXTSTORE_RESOLVED')"
fi
rm -rf "$EXTSTORE_FIXTURE_ROOT"

# =====================================================================
# Case 22: --allow-planless-direct -- the sanctioned direct-completion transition for a
# planless, never-dispatched task. Covers: (a) a planless never-dispatched task passes and
# completes; (b) a plan-bearing task is refused naming precondition (a); (c) a planless task
# with a nonzero dispatch_seq_counter is refused naming precondition (b); (d) the bare gate (no
# flag, no signal) still refuses with exit 8 and writes nothing, unchanged by this addition.
# =====================================================================
common_test_info "=== Case 22: --allow-planless-direct (exit 8 preconditions) ==="

# --- 22a: a planless, never-dispatched task passes and completes. Fresh fixture: not_started,
# no plans/ dir, no .orchestrator-loop-guard at all (absent -> dispatch_seq_counter degrades to
# 0 via orchestrate-loop-guard-init.sh --seed's own documented first-sight default). ---
FIXTURE_ROOT="$WORKDIR/case22a"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c22asetup >/dev/null 2>&1 || true
BEFORE_22A_STATUS="$(task_status)"
UTS postflight 1 implement sess_test_c22a --allow-planless-direct \
    >"$WORKDIR/c22a.out" 2>"$WORKDIR/c22a.err"
rc22a=$?
if [[ "$rc22a" -eq 0 ]]; then
  st22a="$(task_status)"
  if [[ "$BEFORE_22A_STATUS" == "implementing" && "$st22a" == "completed" ]]; then
    common_test_pass "22a: --allow-planless-direct admits a planless never-dispatched task (implementing -> completed)"
  else
    common_test_fail "22a: expected implementing -> completed, got '$BEFORE_22A_STATUS' -> '$st22a'"
  fi
else
  common_test_fail "22a: --allow-planless-direct postflight/implement exited nonzero ($rc22a, see $WORKDIR/c22a.err)"
fi
if grep -q "both preconditions held" "$WORKDIR/c22a.err"; then
  common_test_pass "22a: stderr names both preconditions held"
else
  common_test_fail "22a: stderr does not name the preconditions-held notice (see $WORKDIR/c22a.err)"
fi

# --- 22b: a plan-bearing task is refused naming precondition (a). Fresh fixture with a plan
# file under plans/ (mirrors Case 20's own plan-seeding pattern) -- never dispatched (no
# .orchestrator-loop-guard), so precondition (b) alone would pass; (a) must be what refuses. ---
FIXTURE_ROOT="$WORKDIR/case22b"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c22bsetup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
BEFORE_22B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 implement sess_test_c22b --allow-planless-direct \
    >"$WORKDIR/c22b.out" 2>"$WORKDIR/c22b.err"
rc22b=$?
if [[ "$rc22b" -eq 8 ]]; then
  common_test_pass "22b: a plan-bearing task is refused with exit 8"
else
  common_test_fail "22b: expected exit 8, got $rc22b (see $WORKDIR/c22b.err)"
fi
if grep -q "precondition (a) failed" "$WORKDIR/c22b.err"; then
  common_test_pass "22b: the refusal names precondition (a)"
else
  common_test_fail "22b: the refusal does not name precondition (a) (see $WORKDIR/c22b.err)"
fi
AFTER_22B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_22B" == "$AFTER_22B" ]]; then
  common_test_pass "22b: state.json is byte-identical after the refusal (nothing written)"
else
  common_test_fail "22b: state.json changed despite the refusal, before='$BEFORE_22B' after='$AFTER_22B'"
fi

# --- 22c: a planless task with a NONZERO dispatch_seq_counter is refused naming precondition
# (b). No plans/ dir at all, so precondition (a) alone would pass; the seeded loop-guard file's
# dispatch_seq_counter must be what refuses. ---
FIXTURE_ROOT="$WORKDIR/case22c"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c22csetup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/.orchestrator-loop-guard" << 'EOF'
{"dispatch_seq_counter": 2, "detected_defects": [], "infra_failures": 0}
EOF
BEFORE_22C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 implement sess_test_c22c --allow-planless-direct \
    >"$WORKDIR/c22c.out" 2>"$WORKDIR/c22c.err"
rc22c=$?
if [[ "$rc22c" -eq 8 ]]; then
  common_test_pass "22c: a planless task with a minted dispatch_seq is refused with exit 8"
else
  common_test_fail "22c: expected exit 8, got $rc22c (see $WORKDIR/c22c.err)"
fi
if grep -q "precondition (b) failed" "$WORKDIR/c22c.err"; then
  common_test_pass "22c: the refusal names precondition (b)"
else
  common_test_fail "22c: the refusal does not name precondition (b) (see $WORKDIR/c22c.err)"
fi
AFTER_22C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_22C" == "$AFTER_22C" ]]; then
  common_test_pass "22c: state.json is byte-identical after the refusal (nothing written)"
else
  common_test_fail "22c: state.json changed despite the refusal, before='$BEFORE_22C' after='$AFTER_22C'"
fi

# --- 22d: the bare gate (no flag, no signal) still refuses with exit 8 and writes nothing --
# this addition must not have weakened PHASE 0.4's own unconditional refusal. ---
FIXTURE_ROOT="$WORKDIR/case22d"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c22dsetup >/dev/null 2>&1 || true
BEFORE_22D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 implement sess_test_c22d \
    >"$WORKDIR/c22d.out" 2>"$WORKDIR/c22d.err"
rc22d=$?
if [[ "$rc22d" -eq 8 ]]; then
  common_test_pass "22d: the bare gate (no --allow-planless-direct, no cooperative signal) still refuses with exit 8"
else
  common_test_fail "22d: expected exit 8, got $rc22d (see $WORKDIR/c22d.err)"
fi
AFTER_22D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_22D" == "$AFTER_22D" ]]; then
  common_test_pass "22d: state.json is byte-identical after the bare-gate refusal (nothing written)"
else
  common_test_fail "22d: state.json changed despite the bare-gate refusal, before='$BEFORE_22D' after='$AFTER_22D'"
fi

# =====================================================================
# Case 22e-22g: a DISPATCHED planless task (accepted implement_direct route verdict) has no plan
# file to stamp. Covers: (e) both the preflight and the lead-signalled postflight succeed with a
# NOTE and no malformed-plan diagnostic; (f) a missing plan file WITHOUT that verdict is still
# fatal (exit 3); (g) the verdict does not excuse a plan artifact that state.json records but
# that is missing on disk (exit 3).
# =====================================================================
common_test_info "=== Case 22e-22g: dispatched planless implement_direct plan-stamp skip ==="

seed_planless_case() {
  local filter="$1"
  build_fixture_repo "$FIXTURE_ROOT"
  mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task"
  rm -rf "$FIXTURE_ROOT/specs/001_fixture_task/plans"
  echo '{"dispatch_seq_counter": 2, "detected_defects": [], "infra_failures": 0}' \
    > "$FIXTURE_ROOT/specs/001_fixture_task/.orchestrator-loop-guard"
  jq "$filter" "$FIXTURE_ROOT/specs/state.json" > "$FIXTURE_ROOT/specs/state.json.tmp" \
    && mv "$FIXTURE_ROOT/specs/state.json.tmp" "$FIXTURE_ROOT/specs/state.json"
}
DIRECT_VERDICT='.active_projects[0].route_verdict = {"verdict":"implement_direct","rationale":"fixture","evidence":["fixture"]}'

FIXTURE_ROOT="$WORKDIR/case22e"
seed_planless_case "$DIRECT_VERDICT"
UTS preflight 1 implement sess_test_c22e >"$WORKDIR/c22e-pre.out" 2>"$WORKDIR/c22e-pre.err"
rc22e_pre=$?
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c22e \
    >"$WORKDIR/c22e.out" 2>"$WORKDIR/c22e.err"
rc22e=$?
if [[ "$rc22e_pre" -eq 0 && "$rc22e" -eq 0 && "$(task_status)" == "completed" ]]; then
  common_test_pass "22e: a dispatched implement_direct planless task completes with exit 0"
else
  common_test_fail "22e: expected exit 0/0 and completed, got $rc22e_pre/$rc22e and '$(task_status)' (see $WORKDIR/c22e.err)"
fi
if grep -q "planless-dispatch" "$WORKDIR/c22e-pre.err" && grep -q "planless-dispatch" "$WORKDIR/c22e.err" \
    && ! grep -q "plan file update failed\|failed to update plan file" "$WORKDIR/c22e-pre.err" "$WORKDIR/c22e.err"; then
  common_test_pass "22e: both operations name the skip and neither reports a failed plan-file update"
else
  common_test_fail "22e: expected the planless-dispatch NOTE on both operations and no failure diagnostic"
fi

FIXTURE_ROOT="$WORKDIR/case22f"
seed_planless_case '.'
UTS preflight 1 implement sess_test_c22f >/dev/null 2>&1 || true
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c22f \
    >"$WORKDIR/c22f.out" 2>"$WORKDIR/c22f.err"
rc22f=$?
if [[ "$rc22f" -eq 3 ]]; then
  common_test_pass "22f: a missing plan file without an implement_direct verdict is still fatal (exit 3)"
else
  common_test_fail "22f: expected exit 3, got $rc22f (see $WORKDIR/c22f.err)"
fi

FIXTURE_ROOT="$WORKDIR/case22g"
seed_planless_case "$DIRECT_VERDICT"' | .active_projects[0].artifacts = [{"type":"plan","path":"specs/001_fixture_task/plans/01_gone.md"}]'
UTS preflight 1 implement sess_test_c22g >/dev/null 2>&1 || true
UPDATE_TASK_STATUS_LEAD_CALL=1 UTS postflight 1 implement sess_test_c22g \
    >"$WORKDIR/c22g.out" 2>"$WORKDIR/c22g.err"
rc22g=$?
if [[ "$rc22g" -eq 3 ]]; then
  common_test_pass "22g: a recorded-but-missing plan artifact is still fatal under implement_direct (exit 3)"
else
  common_test_fail "22g: expected exit 3, got $rc22g (see $WORKDIR/c22g.err)"
fi

# =====================================================================
# Case 23: no-op-branch failure propagation -- each of the six state-write.sh call sites inside
# update_state_json()'s state_is_noop branch must, on a forced write failure, exit nonzero and
# print no "OK:" line. Each sub-case sets up the fixture with the REAL state-write.sh so the
# setup transition(s) land normally, then swaps in a stub that always fails before the one call
# under test, so only that call's own write is forced to fail.
# =====================================================================
common_test_info "=== Case 23: no-op-branch failure propagation (six sites) ==="

install_failing_state_write() {
  local root="$1"
  cat > "$root/.claude/scripts/state-write.sh" << 'STUBEOF'
#!/usr/bin/env bash
# Forced-failure stub for Case 23: deterministically refuses every call without touching any
# file, standing in for a jq transform failure (state-write.sh's own real behavior on a
# transform error: fail loudly, write nothing -- that part is explicitly out of scope and is
# not what this stub is testing; this stub only exercises the CALLER's reaction to a failure).
echo "Error: stubbed state-write.sh failure (Case 23 fixture)" >&2
exit 1
STUBEOF
  chmod +x "$root/.claude/scripts/state-write.sh"
}

# --- 23a: file_scope merge (site 1) ---
FIXTURE_ROOT="$WORKDIR/case23a"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c23asetup >/dev/null 2>&1 || true
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS preflight 1 implement sess_test_c23a --file-scope-add='["x.sh"]' \
    >"$WORKDIR/c23a.out" 2>"$WORKDIR/c23a.err"
rc23a=$?
if [[ "$rc23a" -ne 0 ]]; then
  common_test_pass "23a: file_scope merge site propagates a forced write failure as nonzero exit ($rc23a)"
else
  common_test_fail "23a: file_scope merge site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23a.out"; then
  common_test_fail "23a: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23a.out)"
else
  common_test_pass "23a: no OK: line on stdout"
fi
if grep -q "file_scope merge did not land" "$WORKDIR/c23a.err"; then
  common_test_pass "23a: stderr names the file_scope merge mutation that did not land"
else
  common_test_fail "23a: stderr does not name the file_scope merge mutation (see $WORKDIR/c23a.err)"
fi
AFTER_23A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_23A" == "$AFTER_23A" ]]; then
  common_test_pass "23a: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23a: state.json changed despite the forced write failure, before='$BEFORE_23A' after='$AFTER_23A'"
fi

# --- 23b: research_questions/route_verdict write (site 2) ---
FIXTURE_ROOT="$WORKDIR/case23b"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 research sess_test_c23bsetup >/dev/null 2>&1 || true
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 needs_research sess_test_c23b --research-questions='["q1"]' \
    >"$WORKDIR/c23b.out" 2>"$WORKDIR/c23b.err"
rc23b=$?
if [[ "$rc23b" -ne 0 ]]; then
  common_test_pass "23b: research_questions/route_verdict write site propagates a forced write failure as nonzero exit ($rc23b)"
else
  common_test_fail "23b: research_questions/route_verdict write site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23b.out"; then
  common_test_fail "23b: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23b.out)"
else
  common_test_pass "23b: no OK: line on stdout"
fi
if grep -q "research_questions/route_verdict write did not land" "$WORKDIR/c23b.err"; then
  common_test_pass "23b: stderr names the research_questions/route_verdict mutation that did not land"
else
  common_test_fail "23b: stderr does not name the research_questions/route_verdict mutation (see $WORKDIR/c23b.err)"
fi
AFTER_23B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_23B" == "$AFTER_23B" ]]; then
  common_test_pass "23b: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23b: state.json changed despite the forced write failure, before='$BEFORE_23B' after='$AFTER_23B'"
fi

# --- 23c: hold-reason update (site 3) ---
FIXTURE_ROOT="$WORKDIR/case23c"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 hold sess_test_c23csetup --hold-reason="initial" >/dev/null 2>&1 || true
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS preflight 1 hold sess_test_c23c --hold-reason="updated" \
    >"$WORKDIR/c23c.out" 2>"$WORKDIR/c23c.err"
rc23c=$?
if [[ "$rc23c" -ne 0 ]]; then
  common_test_pass "23c: hold-reason update site propagates a forced write failure as nonzero exit ($rc23c)"
else
  common_test_fail "23c: hold-reason update site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23c.out"; then
  common_test_fail "23c: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23c.out)"
else
  common_test_pass "23c: no OK: line on stdout"
fi
if grep -q "hold-reason update did not land" "$WORKDIR/c23c.err"; then
  common_test_pass "23c: stderr names the hold-reason update mutation that did not land"
else
  common_test_fail "23c: stderr does not name the hold-reason update mutation (see $WORKDIR/c23c.err)"
fi
AFTER_23C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_23C" == "$AFTER_23C" ]]; then
  common_test_pass "23c: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23c: state.json changed despite the forced write failure, before='$BEFORE_23C' after='$AFTER_23C'"
fi

# --- 23d: blocked_cause update (site 4) ---
FIXTURE_ROOT="$WORKDIR/case23d"
build_fixture_repo "$FIXTURE_ROOT"
UTS postflight 1 blocked sess_test_c23dsetup --blocked-cause-kind=failed --blocked-cause-detail="initial" \
    >/dev/null 2>&1 || true
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 blocked sess_test_c23d --blocked-cause-kind=failed --blocked-cause-detail="updated" \
    >"$WORKDIR/c23d.out" 2>"$WORKDIR/c23d.err"
rc23d=$?
if [[ "$rc23d" -ne 0 ]]; then
  common_test_pass "23d: blocked_cause update site propagates a forced write failure as nonzero exit ($rc23d)"
else
  common_test_fail "23d: blocked_cause update site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23d.out"; then
  common_test_fail "23d: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23d.out)"
else
  common_test_pass "23d: no OK: line on stdout"
fi
if grep -q "blocked_cause update did not land" "$WORKDIR/c23d.err"; then
  common_test_pass "23d: stderr names the blocked_cause update mutation that did not land"
else
  common_test_fail "23d: stderr does not name the blocked_cause update mutation (see $WORKDIR/c23d.err)"
fi
AFTER_23D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_23D" == "$AFTER_23D" ]]; then
  common_test_pass "23d: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23d: state.json changed despite the forced write failure, before='$BEFORE_23D' after='$AFTER_23D'"
fi

# --- 23e: dependencies merge (site 5) -- mirrors Case 17c's own valid-acyclic-edge setup, which
# is already a status no-op against build_multi_task_fixture_repo's initial fixture (entry 3 is
# already "researched"), so no setup transition is needed before installing the failing stub. ---
FIXTURE_ROOT="$WORKDIR/case23e"
build_multi_task_fixture_repo "$FIXTURE_ROOT"
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23E="$(all_active)"
UTS postflight 3 research sess_test_c23e --depends-on-add='[1]' \
    >"$WORKDIR/c23e.out" 2>"$WORKDIR/c23e.err"
rc23e=$?
if [[ "$rc23e" -ne 0 ]]; then
  common_test_pass "23e: dependencies merge site propagates a forced write failure as nonzero exit ($rc23e)"
else
  common_test_fail "23e: dependencies merge site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23e.out"; then
  common_test_fail "23e: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23e.out)"
else
  common_test_pass "23e: no OK: line on stdout"
fi
if grep -q "dependencies merge did not land" "$WORKDIR/c23e.err"; then
  common_test_pass "23e: stderr names the dependencies merge mutation that did not land"
else
  common_test_fail "23e: stderr does not name the dependencies merge mutation (see $WORKDIR/c23e.err)"
fi
AFTER_23E="$(all_active)"
if [[ "$BEFORE_23E" == "$AFTER_23E" ]]; then
  common_test_pass "23e: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23e: state.json changed despite the forced write failure, before='$BEFORE_23E' after='$AFTER_23E'"
fi

# --- 23f: bare TODO.md regen (site 6, the "else" arm with no flags at all) -- mirrors Case 4's
# plain idempotent-replay setup. ---
FIXTURE_ROOT="$WORKDIR/case23f"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 research sess_test_c23fsetup1 >/dev/null 2>&1 || true
UTS postflight 1 research sess_test_c23fsetup2 >/dev/null 2>&1 || true
install_failing_state_write "$FIXTURE_ROOT"
BEFORE_23F="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 research sess_test_c23f \
    >"$WORKDIR/c23f.out" 2>"$WORKDIR/c23f.err"
rc23f=$?
if [[ "$rc23f" -ne 0 ]]; then
  common_test_pass "23f: bare TODO.md regen site propagates a forced write failure as nonzero exit ($rc23f)"
else
  common_test_fail "23f: bare TODO.md regen site exited 0 despite a forced state-write.sh failure"
fi
if grep -q "^OK:" "$WORKDIR/c23f.out"; then
  common_test_fail "23f: stdout still printed an OK: line despite the forced failure (see $WORKDIR/c23f.out)"
else
  common_test_pass "23f: no OK: line on stdout"
fi
if grep -q "TODO.md regen did not land" "$WORKDIR/c23f.err"; then
  common_test_pass "23f: stderr names the TODO.md regen mutation that did not land"
else
  common_test_fail "23f: stderr does not name the TODO.md regen mutation (see $WORKDIR/c23f.err)"
fi
AFTER_23F="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if [[ "$BEFORE_23F" == "$AFTER_23F" ]]; then
  common_test_pass "23f: state.json is byte-identical after the forced failure (nothing written)"
else
  common_test_fail "23f: state.json changed despite the forced write failure, before='$BEFORE_23F' after='$AFTER_23F'"
fi

# =====================================================================
# Case 24: --depends-on-add boundary refusal on a PRE-EXISTING non-object dependency_rationale
# -- refused at argument-validation time, before any transform runs, writing nothing. Live
# specs/state.json held zero such entries at plan time (not reproducible against live state),
# so this fixture is synthetic, injected directly.
# =====================================================================
common_test_info "=== Case 24: --depends-on-add pre-existing non-object dependency_rationale ==="
FIXTURE_ROOT="$WORKDIR/case24"
build_multi_task_fixture_repo "$FIXTURE_ROOT"
# Inject a malformed (string-valued) dependency_rationale onto entry 1 -- the exact shape
# observed in a consuming repository (schema requires an object keyed by predecessor task
# number).
tmp_state="$(mktemp)"
jq '(.active_projects[] | select(.project_number == 1) | .dependency_rationale) = "a string, not an object"' \
  "$FIXTURE_ROOT/specs/state.json" > "$tmp_state" && mv "$tmp_state" "$FIXTURE_ROOT/specs/state.json"
BEFORE_24="$(all_active)"
UTS postflight 1 research sess_test_c24 --depends-on-add='[2]' \
    >"$WORKDIR/c24.out" 2>"$WORKDIR/c24.err"
rc24=$?
if [[ "$rc24" -eq 1 ]]; then
  common_test_pass "24: pre-existing string-valued dependency_rationale refused with exit 1"
else
  common_test_fail "24: expected exit 1, got $rc24 (see $WORKDIR/c24.err)"
fi
if grep -q "dependency_rationale is a JSON string, not an object" "$WORKDIR/c24.err"; then
  common_test_pass "24: refusal names the actual type and the required shape"
else
  common_test_fail "24: refusal does not name the type/shape mismatch (see $WORKDIR/c24.err)"
fi
AFTER_24="$(all_active)"
if [[ "$BEFORE_24" == "$AFTER_24" ]]; then
  common_test_pass "24: state.json is byte-identical after the refusal (nothing written, no transform ran)"
else
  common_test_fail "24: state.json changed despite the refusal, before='$BEFORE_24' after='$AFTER_24'"
fi

# =====================================================================
# Case 25: the task_status_write grant alternative at PHASE 0.4 (the lead-call gate) -- a THIRD
# alternative alongside UPDATE_TASK_STATUS_LEAD_CALL=1 and UPDATE_TASK_STATUS_ALLOW_DIRECT=1,
# never a replacement for either. Covers (a) mint-then-consume lands the write for an otherwise-
# unsignalled call, (b) the grant is spent exactly once (delete-on-use), (c) a grant minted for a
# different project number does not match (still refused exit 8), (d) --dry-run spends nothing,
# and (e) the pre-existing mid-dispatch protection (no grant, no signal) is unaffected by this
# library now being sourced at all.
# =====================================================================
common_test_info "=== Case 25: task_status_write grant alternative at PHASE 0.4 ==="

# --- 25a/25b: mint a grant bound to the exact invocation, then call UNSIGNALLED (no LEAD_CALL,
# no ALLOW_DIRECT) -- the write proceeds (grant consumed), and the grant file is gone afterward
# (single-use). ---
FIXTURE_ROOT="$WORKDIR/case25ab"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25setup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
mint_task_status_grant "$FIXTURE_ROOT" "update-task-status.sh postflight 1 implement sess_test_c25a"
GRANTS_BEFORE_25A="$(grant_count_in_fixture "$FIXTURE_ROOT")"
UTS postflight 1 implement sess_test_c25a >"$WORKDIR/c25a.out" 2>"$WORKDIR/c25a.err"
rc25a=$?
if [[ "$rc25a" -eq 0 ]]; then
  st25a="$(task_status)"
  if [[ "$st25a" == "completed" ]]; then
    common_test_pass "25a: an unsignalled call succeeds when a matching task_status_write grant is live"
  else
    common_test_fail "25a: expected status 'completed', got '$st25a'"
  fi
else
  common_test_fail "25a: expected exit 0 with a matching grant, got $rc25a (see $WORKDIR/c25a.err)"
fi
if grep -q "grant-consumed.*task_status_write grant consumed at PHASE 0.4" "$WORKDIR/c25a.err"; then
  common_test_pass "25a: a loud NOTE names the class, the gate, and the sha on consumption"
else
  common_test_fail "25a: expected a [grant-consumed] NOTE naming PHASE 0.4, got: $(tr '\n' ' ' < "$WORKDIR/c25a.err")"
fi
GRANTS_AFTER_25A="$(grant_count_in_fixture "$FIXTURE_ROOT")"
if [[ "$GRANTS_BEFORE_25A" -eq 1 && "$GRANTS_AFTER_25A" -eq 0 ]]; then
  common_test_pass "25b: the grant is spent exactly once (delete-on-use; 1 grant before, 0 after)"
else
  common_test_fail "25b: expected 1 grant before and 0 after, got before=$GRANTS_BEFORE_25A after=$GRANTS_AFTER_25A"
fi

# --- 25c: a grant minted for a DIFFERENT project number's invocation text does not match -- an
# unsignalled call for this fixture's own project_number (1) stays refused exit 8, and the
# mismatched grant is left live and unconsumed (argv-exact binding, not a looser
# "authorize this task's status change" tuple). ---
FIXTURE_ROOT="$WORKDIR/case25c"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25csetup >/dev/null 2>&1 || true
mint_task_status_grant "$FIXTURE_ROOT" "update-task-status.sh postflight 999 implement sess_test_c25c"
UTS postflight 1 implement sess_test_c25c >"$WORKDIR/c25c.out" 2>"$WORKDIR/c25c.err"
rc25c=$?
GRANTS_AFTER_25C="$(grant_count_in_fixture "$FIXTURE_ROOT")"
if [[ "$rc25c" -eq 8 && "$GRANTS_AFTER_25C" -eq 1 ]]; then
  common_test_pass "25c: a grant minted for a different project number does not match -- still refused exit 8, grant left live"
else
  common_test_fail "25c: expected exit 8 and 1 grant remaining, got rc=$rc25c grants=$GRANTS_AFTER_25C (see $WORKDIR/c25c.err)"
fi

# --- 25d: --dry-run spends nothing -- a live, matching grant is NOT consumed under --dry-run,
# and the unconditional refusal still fires (exit 8), since dry-run carries no exemption from
# PHASE 0.4's own refusal logic. ---
FIXTURE_ROOT="$WORKDIR/case25d"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25dsetup >/dev/null 2>&1 || true
mint_task_status_grant "$FIXTURE_ROOT" "update-task-status.sh postflight 1 implement sess_test_c25d --dry-run"
GRANTS_BEFORE_25D="$(grant_count_in_fixture "$FIXTURE_ROOT")"
UTS postflight 1 implement sess_test_c25d --dry-run >"$WORKDIR/c25d.out" 2>"$WORKDIR/c25d.err"
rc25d=$?
GRANTS_AFTER_25D="$(grant_count_in_fixture "$FIXTURE_ROOT")"
if [[ "$rc25d" -eq 8 && "$GRANTS_BEFORE_25D" -eq 1 && "$GRANTS_AFTER_25D" -eq 1 ]]; then
  common_test_pass "25d: --dry-run never consumes a live, matching grant (still refused exit 8, grant count unchanged)"
else
  common_test_fail "25d: expected exit 8 and grant count unchanged (1 -> 1), got rc=$rc25d before=$GRANTS_BEFORE_25D after=$GRANTS_AFTER_25D"
fi

# --- 25e: the pre-existing mid-dispatch protection is unaffected -- a dispatched implementer
# with NEITHER a grant NOR LEAD_CALL is still refused exit 8, now that push-grant-lib.sh is
# sourced unconditionally (defensive sourcing must never itself grant anything). ---
FIXTURE_ROOT="$WORKDIR/case25e"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25esetup >/dev/null 2>&1 || true
UTS postflight 1 implement sess_test_c25e >"$WORKDIR/c25e.out" 2>"$WORKDIR/c25e.err"
rc25e=$?
if [[ "$rc25e" -eq 8 ]]; then
  common_test_pass "25e: mid-dispatch protection unaffected -- no grant and no signal still refuses exit 8"
else
  common_test_fail "25e: expected exit 8 with no grant and no signal, got $rc25e (see $WORKDIR/c25e.err)"
fi

# --- 25f: the one-grant-two-gates integration case -- mint exactly ONE task_status_write
# grant, run a finalizing postflight unsignalled so it traverses PHASE 0.4 (which consumes it,
# via pg_grant_consume_argv_once) and then reaches PHASE 0.6's code (which, in this fixture, has
# no task-landing-verify.sh beside it at all -- see REQUIRED_SCRIPTS above -- so it passes
# through inconclusively and never itself attempts a second consume). The state write still
# reaches `completed`, and the grant store shows the single real consume: exactly ONE
# push_grant_consumed audit record was ever buffered for this exact argv, never two, which is
# the direct demonstration DONE WHEN's second clause (one minted grant survives the whole gate
# sequence, reaching the state write) asks for. ---
FIXTURE_ROOT="$WORKDIR/case25f"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25fsetup >/dev/null 2>&1 || true
mkdir -p "$FIXTURE_ROOT/specs/001_fixture_task/plans"
cat > "$FIXTURE_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
mint_task_status_grant "$FIXTURE_ROOT" "update-task-status.sh postflight 1 implement sess_test_c25f"
GRANTS_BEFORE_25F="$(grant_count_in_fixture "$FIXTURE_ROOT")"
UTS postflight 1 implement sess_test_c25f >"$WORKDIR/c25f.out" 2>"$WORKDIR/c25f.err"
rc25f=$?
if [[ "$rc25f" -eq 0 ]]; then
  st25f="$(task_status)"
  if [[ "$st25f" == "completed" ]]; then
    common_test_pass "25f: one minted grant, unsignalled, reaches the state write (status completed)"
  else
    common_test_fail "25f: expected status 'completed', got '$st25f'"
  fi
else
  common_test_fail "25f: expected exit 0 with a matching grant, got $rc25f (see $WORKDIR/c25f.err)"
fi
GRANTS_AFTER_25F="$(grant_count_in_fixture "$FIXTURE_ROOT")"
if [[ "$GRANTS_BEFORE_25F" -eq 1 && "$GRANTS_AFTER_25F" -eq 0 ]]; then
  common_test_pass "25f: the one grant is spent exactly once total (1 before, 0 after)"
else
  common_test_fail "25f: expected 1 grant before and 0 after, got before=$GRANTS_BEFORE_25F after=$GRANTS_AFTER_25F"
fi
CONSUMED_COUNT_25F="$(jq -s '[.[] | select(.event_type == "push_grant_consumed" and .detail.argv == "update-task-status.sh postflight 1 implement sess_test_c25f")] | length' \
  "$FIXTURE_ROOT/specs/.push-grant/.pending-audit.jsonl" 2>/dev/null)"
if [[ "$CONSUMED_COUNT_25F" == "1" ]]; then
  common_test_pass "25f: exactly one push_grant_consumed audit record for this argv across the whole invocation"
else
  common_test_fail "25f: expected exactly one push_grant_consumed audit record, got '$CONSUMED_COUNT_25F'"
fi

# --- 25g: refusal-message content assertions -- an unsignalled, ungranted finalizing call still
# exits 8 and still writes nothing (the exit-8-and-no-write half is the "every existing refusal
# still refuses" check for this gate), AND its stderr now names the lead-side issuers and
# reconcile-task-status.sh's own summary precondition, in that order, ahead of the operator-only
# hatch. ---
FIXTURE_ROOT="$WORKDIR/case25g"
build_fixture_repo "$FIXTURE_ROOT"
UTS preflight 1 implement sess_test_c25gsetup >/dev/null 2>&1 || true
BEFORE_25G="$(cat "$FIXTURE_ROOT/specs/state.json")"
UTS postflight 1 implement sess_test_c25g >"$WORKDIR/c25g.out" 2>"$WORKDIR/c25g.err"
rc25g=$?
AFTER_25G="$(cat "$FIXTURE_ROOT/specs/state.json")"
if [[ "$rc25g" -eq 8 && "$BEFORE_25G" == "$AFTER_25G" ]]; then
  common_test_pass "25g: an unsignalled, ungranted finalizing call still exits 8 and writes nothing"
else
  common_test_fail "25g: expected exit 8 and no state.json change, got rc=$rc25g (see $WORKDIR/c25g.err)"
fi
if grep -q "UPDATE_TASK_STATUS_LEAD_CALL=1 itself: skill-base.sh" "$WORKDIR/c25g.err"; then
  common_test_pass "25g: stderr names the lead-side issuers as remedy 1"
else
  common_test_fail "25g: expected stderr to name the lead-side issuers, got: $(tr '\n' ' ' < "$WORKDIR/c25g.err")"
fi
if grep -q "reconcile-task-status.sh 1 <session_id>" "$WORKDIR/c25g.err" \
  && grep -q "status=implementing but summary exists, replaying postflight" "$WORKDIR/c25g.err" \
  && grep -q "NOT reached by this route" "$WORKDIR/c25g.err"; then
  common_test_pass "25g: stderr names reconcile-task-status.sh as remedy 2, with its summary precondition stated"
else
  common_test_fail "25g: expected stderr to name reconcile-task-status.sh with its precondition, got: $(tr '\n' ' ' < "$WORKDIR/c25g.err")"
fi
if grep -q "mint a single-use task_status_write grant and have it run for them after one confirmation" "$WORKDIR/c25g.err"; then
  common_test_pass "25g: stderr describes /please task-status as a route that now completes in-session"
else
  common_test_fail "25g: expected stderr to describe /please task-status as completing in-session, got: $(tr '\n' ' ' < "$WORKDIR/c25g.err")"
fi
if grep -q "UPDATE_TASK_STATUS_ALLOW_DIRECT=1 -- this escape hatch is OPERATOR-ONLY; an agent MUST NOT set it" "$WORKDIR/c25g.err"; then
  common_test_pass "25g: the operator-only hatch is still named, still labelled OPERATOR-ONLY, still carries the MUST-NOT-set sentence"
else
  common_test_fail "25g: expected the operator-only hatch sentence verbatim, got: $(tr '\n' ' ' < "$WORKDIR/c25g.err")"
fi

# =====================================================================
# Case 26: --external-prereq-set / --external-prereq-clear -- advisory, never-gating field
# (context/schemas/state-schema.json's external_prerequisites). A TRUE SIBLING of
# --depends-on-add's own status-no-op restriction (Case 17/18 above), not --file-scope-add's
# unrestricted one: valid ONLY on a call that resolves to the task's own CURRENT status, with the
# same `preflight edge_only` admission path for a `not_started` task. Mutually exclusive with
# each other and refused alongside every other field-setting flag (the no-op branch is an
# if/elif chain). Reuses build_multi_task_fixture_repo's shape (entry 4 is not_started).
# =====================================================================
common_test_info "=== Case 26: --external-prereq-set / --external-prereq-clear ==="
FIXTURE_ROOT="$WORKDIR/case26"
build_multi_task_fixture_repo "$FIXTURE_ROOT"

EP_VAL='[{"repo":"sapience-hackathon","anchor":"offload-transport-proof","note":"waiting on the real-control proof there"}]'
EP_VAL2='[{"repo":"other-repo","anchor":"other-anchor","note":"a different wait"}]'

# --- 26a: preflight 4 edge_only --external-prereq-set=... succeeds, sets the field, leaves
# status not_started ---
BEFORE_26A_STATUS="$(jq -r '.active_projects[] | select(.project_number == 4) | .status' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 4 edge_only sess_test_26a --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26a.out" 2>"$WORKDIR/c26a.err"; then
  ep4="$(jq -c '.active_projects[] | select(.project_number == 4) | .external_prerequisites' "$FIXTURE_ROOT/specs/state.json")"
  st4="$(jq -r '.active_projects[] | select(.project_number == 4) | .status' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$ep4" == "$EP_VAL" ]]; then
    common_test_pass "26a: preflight edge_only --external-prereq-set sets the field on a not_started task"
  else
    common_test_fail "26a: expected external_prerequisites '$EP_VAL' for entry 4, got '$ep4' (see $WORKDIR/c26a.err)"
  fi
  if [[ "$st4" == "not_started" && "$st4" == "$BEFORE_26A_STATUS" ]]; then
    common_test_pass "26a: entry 4's status stays 'not_started' after the external-prereq-set call"
  else
    common_test_fail "26a: entry 4's status changed (before='$BEFORE_26A_STATUS', after='$st4')"
  fi
else
  common_test_fail "26a: preflight edge_only --external-prereq-set on a not_started task exited nonzero (see $WORKDIR/c26a.err)"
fi

# --- 26a2: a second set OVERWRITES wholesale (never merges with the prior value) ---
if UTS preflight 4 edge_only sess_test_26a2 --external-prereq-set="$EP_VAL2" \
    >"$WORKDIR/c26a2.out" 2>"$WORKDIR/c26a2.err"; then
  ep4b="$(jq -c '.active_projects[] | select(.project_number == 4) | .external_prerequisites' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$ep4b" == "$EP_VAL2" ]]; then
    common_test_pass "26a2: a second --external-prereq-set overwrites wholesale (never merges)"
  else
    common_test_fail "26a2: expected overwrite to '$EP_VAL2', got '$ep4b' (see $WORKDIR/c26a2.err)"
  fi
else
  common_test_fail "26a2: second --external-prereq-set exited nonzero (see $WORKDIR/c26a2.err)"
fi

# --- 26a3: --external-prereq-clear deletes the key entirely (never writes null or []) ---
if UTS preflight 4 edge_only sess_test_26a3 --external-prereq-clear \
    >"$WORKDIR/c26a3.out" 2>"$WORKDIR/c26a3.err"; then
  has_key="$(jq -r '.active_projects[] | select(.project_number == 4) | has("external_prerequisites")' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$has_key" == "false" ]]; then
    common_test_pass "26a3: --external-prereq-clear deletes the key entirely"
  else
    common_test_fail "26a3: expected the key to be deleted, has(\"external_prerequisites\")='$has_key' (see $WORKDIR/c26a3.err)"
  fi
else
  common_test_fail "26a3: --external-prereq-clear exited nonzero (see $WORKDIR/c26a3.err)"
fi

# --- 26a4: clearing an already-absent field is itself a byte-for-byte no-op and succeeds ---
BEFORE_26A4="$(all_active)"
if UTS preflight 4 edge_only sess_test_26a4 --external-prereq-clear \
    >"$WORKDIR/c26a4.out" 2>"$WORKDIR/c26a4.err"; then
  AFTER_26A4="$(all_active)"
  if [[ "$BEFORE_26A4" == "$AFTER_26A4" ]]; then
    common_test_pass "26a4: clearing an already-absent external_prerequisites field is a byte-for-byte no-op"
  else
    common_test_fail "26a4: clearing an already-absent field changed state.json"
  fi
else
  common_test_fail "26a4: clearing an already-absent field exited nonzero (see $WORKDIR/c26a4.err)"
fi

# --- 26b: set on an already-researched task (status-no-op replay via postflight:research) ---
if UTS postflight 3 research sess_test_26b --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26b.out" 2>"$WORKDIR/c26b.err"; then
  ep3="$(jq -c '.active_projects[] | select(.project_number == 3) | .external_prerequisites' "$FIXTURE_ROOT/specs/state.json")"
  st3="$(jq -r '.active_projects[] | select(.project_number == 3) | .status' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$ep3" == "$EP_VAL" && "$st3" == "researched" ]]; then
    common_test_pass "26b: --external-prereq-set on an already-researched task sets the field without moving status"
  else
    common_test_fail "26b: expected external_prerequisites='$EP_VAL' and status='researched', got ep='$ep3' st='$st3' (see $WORKDIR/c26b.err)"
  fi
else
  common_test_fail "26b: --external-prereq-set on a researched task exited nonzero (see $WORKDIR/c26b.err)"
fi

# --- 26c: set on a HELD task leaves hold_reason/held_at/prior_status and status=hold unchanged
# -- own single-task fixture via build_fixture_repo, temporarily swapping FIXTURE_ROOT since UTS()
# reads it dynamically at call time ---
FIXTURE_ROOT_HOLD="$WORKDIR/case26hold"
build_fixture_repo "$FIXTURE_ROOT_HOLD"
_saved_fixture_root_26="$FIXTURE_ROOT"
FIXTURE_ROOT="$FIXTURE_ROOT_HOLD"
UTS preflight 1 hold sess_test_26csetup --hold-reason="pausing for the external prereq fixture" \
    >/dev/null 2>&1
BEFORE_26C_HOLD="$(jq -c '.active_projects[0] | {hold_reason, held_at, prior_status}' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 research sess_test_26c --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26c.out" 2>"$WORKDIR/c26c.err"; then
  AFTER_26C_HOLD="$(jq -c '.active_projects[0] | {hold_reason, held_at, prior_status}' "$FIXTURE_ROOT/specs/state.json")"
  ep1="$(jq -c '.active_projects[0].external_prerequisites' "$FIXTURE_ROOT/specs/state.json")"
  st1="$(jq -r '.active_projects[0].status' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$AFTER_26C_HOLD" == "$BEFORE_26C_HOLD" && "$st1" == "hold" && "$ep1" == "$EP_VAL" ]]; then
    common_test_pass "26c: --external-prereq-set on a held task sets the field; hold_reason/held_at/prior_status and status=hold stay unchanged"
  else
    common_test_fail "26c: expected hold fields unchanged and field set; before='$BEFORE_26C_HOLD' after='$AFTER_26C_HOLD' ep='$ep1' st='$st1' (see $WORKDIR/c26c.err)"
  fi
else
  common_test_fail "26c: --external-prereq-set on a held task exited nonzero (see $WORKDIR/c26c.err)"
fi
FIXTURE_ROOT="$_saved_fixture_root_26"

# --- 26d: a malformed value (missing required key) is refused, state unchanged ---
BEFORE_26D="$(all_active)"
if UTS postflight 3 research sess_test_26d --external-prereq-set='[{"repo":"r","anchor":"a"}]' \
    >"$WORKDIR/c26d.out" 2>"$WORKDIR/c26d.err"; then
  common_test_fail "26d: malformed --external-prereq-set value unexpectedly exited 0"
else
  AFTER_26D="$(all_active)"
  if [[ "$BEFORE_26D" == "$AFTER_26D" ]]; then
    common_test_pass "26d: malformed --external-prereq-set value exits nonzero, state unchanged"
  else
    common_test_fail "26d: malformed --external-prereq-set value exited nonzero but state.json changed anyway"
  fi
fi

# --- 26e: an empty array is refused outright, naming --external-prereq-clear as the dedicated
# clearing vehicle ---
BEFORE_26E="$(all_active)"
if UTS postflight 3 research sess_test_26e --external-prereq-set='[]' \
    >"$WORKDIR/c26e.out" 2>"$WORKDIR/c26e.err"; then
  common_test_fail "26e: empty-array --external-prereq-set unexpectedly exited 0"
else
  AFTER_26E="$(all_active)"
  if [[ "$BEFORE_26E" == "$AFTER_26E" ]]; then
    common_test_pass "26e: empty-array --external-prereq-set exits nonzero, state unchanged"
  else
    common_test_fail "26e: empty-array --external-prereq-set exited nonzero but state.json changed anyway"
  fi
  if grep -q -- "--external-prereq-clear" "$WORKDIR/c26e.err"; then
    common_test_pass "26e: rejection names --external-prereq-clear as the dedicated clearing vehicle"
  else
    common_test_fail "26e: rejection does not name --external-prereq-clear (see $WORKDIR/c26e.err)"
  fi
fi

# --- 26f: --external-prereq-set and --external-prereq-clear together on the same call are
# mutually-exclusive refused ---
BEFORE_26F="$(all_active)"
if UTS postflight 3 research sess_test_26f --external-prereq-set="$EP_VAL" --external-prereq-clear \
    >"$WORKDIR/c26f.out" 2>"$WORKDIR/c26f.err"; then
  common_test_fail "26f: combined --external-prereq-set/--external-prereq-clear unexpectedly exited 0"
else
  AFTER_26F="$(all_active)"
  if [[ "$BEFORE_26F" == "$AFTER_26F" ]]; then
    common_test_pass "26f: combined --external-prereq-set/--external-prereq-clear exits nonzero, state unchanged"
  else
    common_test_fail "26f: combined call exited nonzero but state.json changed anyway"
  fi
fi

# --- 26g: combined with another field-setting flag (--depends-on-add) is refused (Decision 2 --
# the no-op branch is an if/elif chain, a combined call would silently drop one write) ---
BEFORE_26G="$(all_active)"
if UTS postflight 3 research sess_test_26g --external-prereq-set="$EP_VAL" --depends-on-add='[2]' \
    >"$WORKDIR/c26g.out" 2>"$WORKDIR/c26g.err"; then
  common_test_fail "26g: --external-prereq-set combined with --depends-on-add unexpectedly exited 0"
else
  AFTER_26G="$(all_active)"
  if [[ "$BEFORE_26G" == "$AFTER_26G" ]]; then
    common_test_pass "26g: --external-prereq-set combined with --depends-on-add exits nonzero, state unchanged"
  else
    common_test_fail "26g: combined call exited nonzero but state.json changed anyway"
  fi
fi

# --- 26h: a call that would ALSO perform a real status transition is refused (status-no-op
# restriction -- a true sibling of --depends-on-add's own) ---
BEFORE_26H="$(all_active)"
if UTS preflight 3 implement sess_test_26h --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26h.out" 2>"$WORKDIR/c26h.err"; then
  common_test_fail "26h: --external-prereq-set on a real status transition unexpectedly exited 0"
else
  AFTER_26H="$(all_active)"
  if [[ "$BEFORE_26H" == "$AFTER_26H" ]]; then
    common_test_pass "26h: --external-prereq-set on a real status transition exits nonzero, state unchanged"
  else
    common_test_fail "26h: status-transition refusal exited nonzero but state.json changed anyway"
  fi
  if grep -q "CURRENT status (a no-op replay)" "$WORKDIR/c26h.err"; then
    common_test_pass "26h: rejection names the status-no-op requirement"
  else
    common_test_fail "26h: rejection does not name the status-no-op requirement (see $WORKDIR/c26h.err)"
  fi
fi

# --- 26i: edge_only with --external-prereq-set against a non-not_started task is refused with
# status unchanged (the pre-existing status-no-op check, distinct from the edge_only-admission
# guard 26j exercises below) ---
BEFORE_26I="$(all_active)"
if UTS preflight 1 edge_only sess_test_26i --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26i.out" 2>"$WORKDIR/c26i.err"; then
  common_test_fail "26i: edge_only --external-prereq-set against a researched (non-not_started) task unexpectedly exited 0"
else
  AFTER_26I="$(all_active)"
  if [[ "$BEFORE_26I" == "$AFTER_26I" ]]; then
    common_test_pass "26i: edge_only --external-prereq-set against a non-not_started task exits nonzero, state unchanged"
  else
    common_test_fail "26i: edge_only --external-prereq-set against a non-not_started task exited nonzero but state.json changed anyway"
  fi
fi

# --- 26j: bare edge_only (no --depends-on-add, no --external-prereq-* flag) is STILL refused,
# exactly as before the admission guard was widened ---
BEFORE_26J="$(all_active)"
if UTS preflight 2 edge_only sess_test_26j \
    >"$WORKDIR/c26j.out" 2>"$WORKDIR/c26j.err"; then
  common_test_fail "26j: bare preflight edge_only (no flags) unexpectedly exited 0"
else
  AFTER_26J="$(all_active)"
  if [[ "$BEFORE_26J" == "$AFTER_26J" ]]; then
    common_test_pass "26j: bare preflight edge_only (no flags) still refused post-widening, state unchanged"
  else
    common_test_fail "26j: bare preflight edge_only exited nonzero but state.json changed anyway"
  fi
  if grep -q "requires --depends-on-add" "$WORKDIR/c26j.err"; then
    common_test_pass "26j: rejection still names the edge_only admission restriction"
  else
    common_test_fail "26j: rejection does not name the edge_only restriction (see $WORKDIR/c26j.err)"
  fi
fi

# --- 26k: --dry-run writes nothing and previews the overwrite ---
BEFORE_26K="$(all_active)"
if UTS postflight 3 research sess_test_26k --external-prereq-set="$EP_VAL" --dry-run \
    >"$WORKDIR/c26k.out" 2>"$WORKDIR/c26k.err"; then
  AFTER_26K="$(all_active)"
  if [[ "$BEFORE_26K" == "$AFTER_26K" ]]; then
    common_test_pass "26k: --external-prereq-set --dry-run writes nothing"
  else
    common_test_fail "26k: --dry-run changed state.json"
  fi
  if grep -q "external_prerequisites overwrite" "$WORKDIR/c26k.out"; then
    common_test_pass "26k: --dry-run previews the overwrite"
  else
    common_test_fail "26k: --dry-run did not preview the overwrite (see $WORKDIR/c26k.out)"
  fi
else
  common_test_fail "26k: --external-prereq-set --dry-run exited nonzero (see $WORKDIR/c26k.err)"
fi

# --- 26l: a set declaration passes the SOURCE-STORE validate-state.sh with no Check 4
# (unknown-field) or Check 17 (shape) finding ---
if UTS postflight 2 research sess_test_26l --external-prereq-set="$EP_VAL" \
    >"$WORKDIR/c26l.out" 2>"$WORKDIR/c26l.err"; then
  val_out="$(bash "$SOURCE_STORE_SCRIPTS/validate-state.sh" "$FIXTURE_ROOT/specs/state.json" 2>&1)"
  val_rc=$?
  if [[ "$val_rc" -eq 0 ]] \
      && ! grep -q "Unknown entry field: external_prerequisites" <<< "$val_out" \
      && ! grep -q "WARN.*Check 17:" <<< "$val_out"; then
    common_test_pass "26l: a set declaration passes the source-store validate-state.sh with no Check 4/17 finding"
  else
    common_test_fail "26l: source-store validate-state.sh unexpectedly found an issue (rc=$val_rc) (see output below)"
    common_test_info "$val_out"
  fi
else
  common_test_fail "26l: --external-prereq-set setup call exited nonzero (see $WORKDIR/c26l.err)"
fi

# =====================================================================
# Case 27: --file-scope-remove / --file-scope-remove-reason -- the reviewed, recorded
# subtractive sibling of --file-scope-add (Case 11). Same restricted four (operation,
# target_status) combinations, but NEVER a silent no-op: every removal requires a mandatory
# reason and is permanently recorded in the append-only file_scope_removed audit array. Fresh
# fixture, own FIXTURE_ROOT, bootstrapped via --file-scope-add (mirroring Case 11's own setup
# pattern) so there is a real array to subtract from.
# =====================================================================
common_test_info "=== Case 27: --file-scope-remove / --file-scope-remove-reason ==="
FIXTURE_ROOT="$WORKDIR/case27"
build_fixture_repo "$FIXTURE_ROOT"

UTS preflight 1 research sess_test_c27 >"$WORKDIR/c27pre.out" 2>"$WORKDIR/c27pre.err" || true
UTS postflight 1 research sess_test_c27 --file-scope-add='["a.sh","b.sh","c.sh"]' \
  >"$WORKDIR/c27setup.out" 2>"$WORKDIR/c27setup.err" || true

# --- 27a: a malformed value exits non-zero without writing state ---
BEFORE_27A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 plan sess_test_c27 --file-scope-remove='{"bad":1}' --file-scope-remove-reason="x" \
    >"$WORKDIR/c27a.out" 2>"$WORKDIR/c27a.err"; then
  common_test_fail "27a: malformed --file-scope-remove value unexpectedly exited 0"
else
  AFTER_27A="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_27A" == "$AFTER_27A" ]]; then
    common_test_pass "27a: malformed --file-scope-remove value exits non-zero without writing state"
  else
    common_test_fail "27a: malformed --file-scope-remove value exited non-zero but state.json changed anyway"
  fi
fi

# --- 27b: --file-scope-remove with no --file-scope-remove-reason is a hard error (the "a
# removal without that record is refused" guarantee), writing nothing ---
BEFORE_27B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 plan sess_test_c27 --file-scope-remove='["b.sh"]' \
    >"$WORKDIR/c27b.out" 2>"$WORKDIR/c27b.err"; then
  common_test_fail "27b: --file-scope-remove with no reason unexpectedly exited 0"
else
  AFTER_27B="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_27B" == "$AFTER_27B" ]]; then
    common_test_pass "27b: missing --file-scope-remove-reason exits non-zero without writing state"
  else
    common_test_fail "27b: missing-reason rejection exited non-zero but state.json changed anyway"
  fi
  if grep -q "removal with no recorded reason is never acceptable" "$WORKDIR/c27b.err"; then
    common_test_pass "27b: the refusal names the missing-reason requirement"
  else
    common_test_fail "27b: the refusal does not name the missing-reason requirement (see $WORKDIR/c27b.err)"
  fi
fi

# --- 27c: --file-scope-remove combined with --file-scope-add on the same call is refused ---
BEFORE_27C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 plan sess_test_c27 --file-scope-remove='["b.sh"]' --file-scope-remove-reason="x" --file-scope-add='["z.sh"]' \
    >"$WORKDIR/c27c.out" 2>"$WORKDIR/c27c.err"; then
  common_test_fail "27c: --file-scope-remove combined with --file-scope-add unexpectedly exited 0"
else
  AFTER_27C="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_27C" == "$AFTER_27C" ]]; then
    common_test_pass "27c: --file-scope-remove combined with --file-scope-add exits non-zero without writing state"
  else
    common_test_fail "27c: combined-flags rejection exited non-zero but state.json changed anyway"
  fi
fi

# --- 27d: --file-scope-remove-reason given without --file-scope-remove is itself refused
# (never a silent, unused flag) ---
BEFORE_27D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 plan sess_test_c27 --file-scope-remove-reason="x" \
    >"$WORKDIR/c27d.out" 2>"$WORKDIR/c27d.err"; then
  common_test_fail "27d: bare --file-scope-remove-reason unexpectedly exited 0"
else
  AFTER_27D="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_27D" == "$AFTER_27D" ]]; then
    common_test_pass "27d: bare --file-scope-remove-reason exits non-zero without writing state"
  else
    common_test_fail "27d: bare-reason rejection exited non-zero but state.json changed anyway"
  fi
fi

# --- 27e: a target_status outside the three permitted (e.g. "partial") is rejected, naming the
# restriction -- the disqualified operation/target_status axis ---
BEFORE_27E="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
if UTS postflight 1 partial sess_test_c27 --file-scope-remove='["b.sh"]' --file-scope-remove-reason="x" \
    >"$WORKDIR/c27e.out" 2>"$WORKDIR/c27e.err"; then
  common_test_fail "27e: --file-scope-remove on postflight/partial unexpectedly exited 0"
else
  AFTER_27E="$(jq -c '.active_projects[0]' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$BEFORE_27E" == "$AFTER_27E" ]]; then
    common_test_pass "27e: --file-scope-remove rejected on postflight/partial, state unchanged"
  else
    common_test_fail "27e: disqualified target_status rejection exited non-zero but state.json changed anyway"
  fi
  if grep -q "target_status in {research, plan, implement}" "$WORKDIR/c27e.err"; then
    common_test_pass "27e: rejection error names all three permitted target statuses"
  else
    common_test_fail "27e: rejection error does not name all three permitted target statuses (see $WORKDIR/c27e.err)"
  fi
fi

# --- 27f: a real removal (postflight/plan) genuinely shrinks file_scope and populates
# file_scope_removed with the verbatim reason, session id, and a timestamp ---
if UTS postflight 1 plan sess_test_c27 --file-scope-remove='["b.sh"]' --file-scope-remove-reason="guessed wrong module before research" \
    >"$WORKDIR/c27f.out" 2>"$WORKDIR/c27f.err"; then
  fs="$(file_scope)"
  removed="$(jq -c '.active_projects[0].file_scope_removed' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$fs" == '["a.sh","c.sh"]' ]]; then
    common_test_pass "27f: file_scope genuinely shrinks (b.sh removed)"
  else
    common_test_fail "27f: expected [\"a.sh\",\"c.sh\"], got '$fs' (see $WORKDIR/c27f.err)"
  fi
  if echo "$removed" | jq -e '. as $r | ($r | length) == 1 and $r[0].path == "b.sh" and $r[0].reason == "guessed wrong module before research" and $r[0].session_id == "sess_test_c27" and ($r[0].removed_at | length) > 0' >/dev/null 2>&1; then
    common_test_pass "27f: file_scope_removed populated with path, verbatim reason, session_id, and a timestamp"
  else
    common_test_fail "27f: file_scope_removed not populated as expected, got '$removed'"
  fi
  if grep -q '\[file-scope-removed\].*1 path' "$WORKDIR/c27f.err"; then
    common_test_pass "27f: [file-scope-removed] notice fires naming a count of 1 (real-write branch)"
  else
    common_test_fail "27f: expected a [file-scope-removed] notice naming a count of 1 (see $WORKDIR/c27f.err)"
  fi
else
  common_test_fail "27f: postflight/plan --file-scope-remove exited nonzero (see $WORKDIR/c27f.err)"
fi

# --- 27g: re-running the identical removal is idempotent on both file_scope and
# file_scope_removed (the already-absent path contributes neither a further shrink nor a
# further audit record), and the notice stays silent (cry-wolf avoidance, mirroring 11b) ---
if UTS postflight 1 plan sess_test_c27 --file-scope-remove='["b.sh"]' --file-scope-remove-reason="guessed wrong module before research" \
    >"$WORKDIR/c27g.out" 2>"$WORKDIR/c27g.err"; then
  fs="$(file_scope)"
  removed_len="$(jq '.active_projects[0].file_scope_removed | length' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$fs" == '["a.sh","c.sh"]' ]]; then
    common_test_pass "27g: repeated identical removal is idempotent on file_scope"
  else
    common_test_fail "27g: expected unchanged [\"a.sh\",\"c.sh\"], got '$fs' (see $WORKDIR/c27g.err)"
  fi
  if [[ "$removed_len" -eq 1 ]]; then
    common_test_pass "27g: repeated identical removal appends no further file_scope_removed record"
  else
    common_test_fail "27g: expected file_scope_removed length 1, got '$removed_len'"
  fi
  if grep -q '\[file-scope-removed\]' "$WORKDIR/c27g.err"; then
    common_test_fail "27g: [file-scope-removed] notice fired on a zero-delta repeat (cry-wolf case; see $WORKDIR/c27g.err)"
  else
    common_test_pass "27g: no [file-scope-removed] notice on a zero-delta repeat (path already absent)"
  fi
else
  common_test_fail "27g: idempotent repeat exited nonzero (see $WORKDIR/c27g.err)"
fi

# --- 27h: preflight:implement --file-scope-remove against a task already "implementing" is the
# status-no-op branch: file_scope shrinks and file_scope_removed grows, but status, last_updated,
# and session_id stay byte-identical (mirrors Case 19a's shape for the add side) ---
UTS preflight 1 implement sess_test_c27setup2 >"$WORKDIR/c27setup2.out" 2>"$WORKDIR/c27setup2.err" || true
BEFORE_27H="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
if UTS preflight 1 implement sess_test_c27h --file-scope-remove='["c.sh"]' --file-scope-remove-reason="no longer touched after research" \
    >"$WORKDIR/c27h.out" 2>"$WORKDIR/c27h.err"; then
  fs="$(file_scope)"
  removed_len="$(jq '.active_projects[0].file_scope_removed | length' "$FIXTURE_ROOT/specs/state.json")"
  AFTER_27H="$(jq -c '.active_projects[0] | {status, last_updated, session_id}' "$FIXTURE_ROOT/specs/state.json")"
  if [[ "$fs" == '["a.sh"]' ]]; then
    common_test_pass "27h: preflight/implement --file-scope-remove shrinks file_scope against an implementing task"
  else
    common_test_fail "27h: expected [\"a.sh\"], got '$fs' (see $WORKDIR/c27h.err)"
  fi
  if [[ "$removed_len" -eq 2 ]]; then
    common_test_pass "27h: file_scope_removed grows to 2 records (status-no-op branch still appends)"
  else
    common_test_fail "27h: expected file_scope_removed length 2, got '$removed_len'"
  fi
  if [[ "$BEFORE_27H" == "$AFTER_27H" ]]; then
    common_test_pass "27h: status, last_updated, and session_id stay byte-identical (status-no-op branch)"
  else
    common_test_fail "27h: expected status/last_updated/session_id unchanged, before='$BEFORE_27H' after='$AFTER_27H'"
  fi
else
  common_test_fail "27h: preflight/implement --file-scope-remove against an implementing task exited nonzero (see $WORKDIR/c27h.err)"
fi

# --- 27i: run-all.sh --only test-validate-state.sh (the source-store copy) still exits 0
# against a state file carrying a populated file_scope_removed ---
val_out="$(bash "$SOURCE_STORE_SCRIPTS/validate-state.sh" "$FIXTURE_ROOT/specs/state.json" 2>&1)"
val_rc=$?
if [[ "$val_rc" -eq 0 ]] && ! grep -q "Unknown entry field" <<< "$val_out" && ! grep -q "Unknown top-level field" <<< "$val_out"; then
  common_test_pass "27i: the source-store validate-state.sh passes with no unknown-field finding against a populated file_scope_removed"
else
  common_test_fail "27i: source-store validate-state.sh unexpectedly found an issue (rc=$val_rc) (see output below)"
  common_test_info "$val_out"
fi

# =====================================================================
# Real-tree contamination guard (delta check against the pre-suite baseline; see
# test-skill-base-lifecycle.sh's identical guard for why this is a delta, not an absolute
# emptiness check).
# =====================================================================
common_test_info "=== contamination guard ==="
FINAL_SPECS_STATUS="$(cd "$REPO_ROOT" && git status --short specs/ 2>/dev/null)"
if [[ "$FINAL_SPECS_STATUS" == "$BASELINE_SPECS_STATUS" ]]; then
  common_test_pass "real specs/ tree status is unchanged relative to this suite's pre-run baseline"
else
  common_test_fail "real specs/ tree status changed during this suite (baseline vs. final differ) -- baseline:
$BASELINE_SPECS_STATUS
-- final:
$FINAL_SPECS_STATUS"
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
