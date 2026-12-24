#!/usr/bin/env bash
# test-deploy-orphans.sh - Scratch-tree regression harness for whole-tree orphan detection
# (verify.lua's M.find_orphans, exposed via init.lua's manager.find_orphans and verify-deploy.sh
# gate 13). Proves the gate fires on a planted orphan and a planted ghost index row, and stays
# silent on each documented exclusion class (including a planted scheduled_tasks.lock runtime
# lock file) -- see context/patterns/deploy-orphan-detection.md for the exclusion contract this
# harness exercises.
#
# Structural model: test-deploy-propagation.sh (pass()/fail()/info() helpers, PASSED/FAILED
# integer counters, a trap-based scratch WORKDIR, real deploy-headless.sh subprocess, exit
# 0/1/2 convention). This harness additionally plants files directly into the scratch deploy
# tree after the real deploy completes, then re-invokes manager.find_orphans via a headless nvim
# subprocess (mirroring gate 13's own invocation shape in verify-deploy.sh) to check the planted
# set is classified correctly.
#
# Source resolution: like test-deploy-propagation.sh, the Lua module under test
# (neotex.plugins.ai.shared.extensions.*) always resolves from the real ~/.config/nvim
# runtimepath regardless of the headless nvim's cwd -- only the TARGET project directory passed
# to manager.find_orphans is the scratch tree. This is deliberately hermetic on the TARGET side
# (a fresh git repo under mktemp, discarded on exit) even though the SOURCE/runtime side is the
# live checkout, matching every other scratch-tree harness in this suite.
#
# Exit codes: 0 -- all assertions PASS; 1 -- at least one assertion FAILED; 2 -- environment
# error (deploy-headless.sh or nvim not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPT="$(common_test_resolve_subject "deploy-headless.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-headless.sh" \
  "$SCRIPT_DIR/../deploy-headless.sh")" || exit 2
common_test_declare_subject "$DEPLOY_SCRIPT"

if ! command -v nvim >/dev/null 2>&1; then
  echo "ERROR: nvim not found on PATH; cannot run the real headless deploy / find_orphans." >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq not found on PATH; cannot plant a ghost context/index.json row." >&2
  exit 2
fi

PASSED=0
FAILED=0


WORKDIR="$(mktemp -d)"
cleanup() { [[ -n "${WORKDIR:-}" && -d "$WORKDIR" ]] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

TARGET="$WORKDIR/scratch-repo"
mkdir -p "$TARGET"
git -C "$TARGET" init -q
# Seeded from scripts/lib/runtime-file-patterns.sh's runtime_ignore_block() -- the single
# canonical source for the ephemeral-runtime-state gitignore block, also consumed by
# check-runtime-file-tracking.sh and pinned to context/standards/orchestrator-runtime-files.md's
# "Consumer Repo Setup" block by tests/test-runtime-file-tracking.sh Case 3. This is generated,
# not hand-mirrored, so it cannot drift ahead of or behind that block again -- seeded here only
# so this scratch repo represents a properly-onboarded consumer for gate14
# (check-runtime-file-tracking.sh)'s ignore-coverage check; a bare, never-onboarded git repo
# would fail Check A for reasons unrelated to what this harness actually tests (deploy
# propagation / orphan detection).
# shellcheck disable=SC1090,SC1091
. "${SCRIPT_DIR}/../lib/runtime-file-patterns.sh"
runtime_ignore_block > "$TARGET/.gitignore"
git -C "$TARGET" -c user.email="test@test.local" -c user.name="deploy-orphans-test" \
  commit -q --allow-empty -m "scratch init"

# This suite is a declared consumer of run-all.sh's shared
# deployed-tree fixture (see run-all.sh's SHARED_FIXTURE_CONSUMERS). When present (lent
# read-only), overlay its already-deployed content into $TARGET instead of paying for a fresh
# deploy-headless.sh subprocess again -- this suite only needs "a deployed tree" as scaffolding
# for orphan detection, never deploy-headless.sh's own behavior, so the shared tree's content is
# a faithful substitute. Falls back to a real deploy when run standalone (no run-all.sh ancestor,
# e.g. direct invocation while debugging this one suite).
#
# Three top-level artifacts, not just .claude/: manager.find_orphans(project_dir) (see
# init.lua's manager.find_orphans wrapper) resolves the ACTIVE extension set from
# project_dir/.claude-extensions.json and the exclusion set from project_dir/.syncprotect --
# both PROJECT-ROOT siblings of .claude/, not contents of it. A deploy writes all three;
# omitting either of the two root-level files from the overlay would make every active
# extension and every excluded path invisible to find_orphans, misclassifying the ENTIRE
# deployed tree as orphaned (caught by this exact symptom during this migration).
if [[ -n "${RUN_ALL_SHARED_FIXTURE:-}" ]] && [[ -d "$RUN_ALL_SHARED_FIXTURE/.claude" ]] \
   && [[ -f "$RUN_ALL_SHARED_FIXTURE/.claude-extensions.json" ]]; then
  common_test_info "Reusing run-all.sh's shared deployed-tree fixture (built once, lent read-only)"
  _overlay_ok=true
  common_test_fixture_overlay "$RUN_ALL_SHARED_FIXTURE/.claude" "$TARGET/.claude" || _overlay_ok=false
  common_test_fixture_overlay "$RUN_ALL_SHARED_FIXTURE/.claude-extensions.json" "$TARGET/.claude-extensions.json" || _overlay_ok=false
  if [[ -f "$RUN_ALL_SHARED_FIXTURE/.syncprotect" ]]; then
    common_test_fixture_overlay "$RUN_ALL_SHARED_FIXTURE/.syncprotect" "$TARGET/.syncprotect" || _overlay_ok=false
  fi
  if [[ "$_overlay_ok" != "true" ]]; then
    exit 2
  fi
  unset _overlay_ok
else
  common_test_info "Deploying real core manifest into scratch tree $TARGET"
  deploy_output="$(bash "$DEPLOY_SCRIPT" "$TARGET" 2>&1)"
  deploy_status=$?
  if [[ "$deploy_status" -ne 0 ]]; then
    echo "ERROR: deploy-headless.sh exited $deploy_status (expected 0). Output:" >&2
    echo "$deploy_output" | sed 's/^/    /' >&2
    exit 2
  fi
fi

# Runs manager.find_orphans(TARGET) via a headless nvim subprocess and prints the SAME tokens
# gate 13 in verify-deploy.sh emits (ORPHAN_FINDING/ORPHAN_ERROR/ORPHAN_DONE), so this harness
# exercises the identical code path the real gate runs, not a parallel hand-rolled call.
run_find_orphans() {
  cd "$REPO_ROOT" && nvim --headless \
    -c "lua local ok1, ext_config = pcall(require, 'neotex.plugins.ai.shared.extensions.config'); local ok2, ext_init = pcall(require, 'neotex.plugins.ai.shared.extensions.init'); if not (ok1 and ok2) then print('ORPHAN_ERROR require: ' .. tostring(ok1 and ext_init or ext_config)) else local manager = ext_init.create(ext_config.claude()); local pok, result = pcall(manager.find_orphans, '${TARGET}'); if not pok then print('ORPHAN_ERROR call: ' .. tostring(result)) else for _, rel in ipairs(result.orphans) do print('ORPHAN_FINDING orphan file: ' .. rel) end for _, path in ipairs(result.ghost_index_entries) do print('ORPHAN_FINDING ghost index row: ' .. path) end print('ORPHAN_DONE checked=' .. tostring(result.checked)) end end" \
    -c "qa!" 2>&1
}

# =====================================================================
# Assertion E (no-false-positive baseline): an unmodified scratch regenerate reports zero
# orphans and zero ghost rows. Run FIRST, before any planting, so a failure here means the
# detector itself is miscalibrated against a clean deploy rather than reacting to this harness's
# own plants.
# =====================================================================
common_test_info "Assertion E: unmodified scratch regenerate baseline"
baseline_output="$(run_find_orphans)"
if echo "$baseline_output" | grep -q 'ORPHAN_ERROR'; then
  common_test_fail "Assertion E: find_orphans could not run: $(echo "$baseline_output" | grep 'ORPHAN_ERROR' | head -1)"
elif ! echo "$baseline_output" | grep -q 'ORPHAN_DONE'; then
  common_test_fail "Assertion E: find_orphans produced no result"
else
  baseline_finding_count=$(echo "$baseline_output" | grep -c 'ORPHAN_FINDING ')
  if [[ "$baseline_finding_count" -eq 0 ]]; then
    common_test_pass "Assertion E: unmodified scratch regenerate reports zero orphans and zero ghost rows"
  else
    common_test_fail "Assertion E: unmodified scratch regenerate reported $baseline_finding_count finding(s) (expected 0):"
    echo "$baseline_output" | grep 'ORPHAN_FINDING ' | sed 's/^/    /'
  fi
fi

# =====================================================================
# Plant the five scenarios covering Assertions A/B/C/D/F, then run find_orphans ONCE more so all
# five are checked against a single consistent snapshot. (Letter E is already used above for the
# no-false-positive baseline assertion, so the new scheduled_tasks.lock scenario is labelled F.)
# =====================================================================

# A: a file under a declared category directory (scripts/) but absent from every manifest.
CANARY_ORPHAN_REL="scripts/orphan-test-canary.sh"
mkdir -p "$(dirname "$TARGET/.claude/$CANARY_ORPHAN_REL")"
cat > "$TARGET/.claude/$CANARY_ORPHAN_REL" <<'EOF'
#!/usr/bin/env bash
# Planted by test-deploy-orphans.sh -- not declared by any manifest.
echo "orphan canary"
EOF

# B: a runtime-artifact-shaped path (tmp/workflow-active-*) -- must NOT be reported.
mkdir -p "$TARGET/.claude/tmp"
echo "planted runtime artifact" > "$TARGET/.claude/tmp/workflow-active-test-canary"

# G: a tmp/noop-bash-count-<session-id> runtime artifact -- must NOT be reported. Shaped like
# the real per-session counter hooks/detect-noop-bash.sh writes as a side effect of interactive
# Bash tool use; it was observed appearing and disappearing between consecutive gate runs inside
# one dispatch, which made it a flaky orphan finding until this exclusion landed.
echo "3" > "$TARGET/.claude/tmp/noop-bash-count-sess_0000000000_canary"

# H: tmp/stash-pre-<session-id> and tmp/stash-owned-<session-id> runtime artifacts -- must NOT
# be reported. Shaped like the real per-session stash-provenance state
# hooks/guard-destructive-git.sh and hooks/record-stash-provenance.sh write as a side effect of
# any Bash tool use; unlike the noop-bash counter above, this one appears on the FIRST Bash
# call of any session (not only a trivial-command streak), so a stable orphan finding would be
# unavoidable without this exclusion.
echo "deadbeef" > "$TARGET/.claude/tmp/stash-pre-sess_0000000000_canary"
echo "deadbeef" > "$TARGET/.claude/tmp/stash-owned-sess_0000000000_canary"

# F: a scheduled_tasks.lock runtime artifact at the .claude/ root -- must NOT be reported.
# Shaped like the real lock written by the scheduled-task mechanism at execution time
# (sessionId/pid/acquiredAt), never by the copy engine.
echo '{"sessionId": "test-canary-session", "pid": 1, "acquiredAt": "1970-01-01T00:00:00Z"}' \
  > "$TARGET/.claude/scheduled_tasks.lock"

# C: context/index.json itself is already present from the real deploy (a merged/generated
# artifact) -- no additional planting needed, only the negative assertion below.

# D: inject a ghost row into context/index.json with no corresponding index-entries.json
# declaration anywhere in the source store.
INDEX_JSON="$TARGET/.claude/context/index.json"
if [[ ! -f "$INDEX_JSON" ]]; then
  echo "ERROR: expected context/index.json at $INDEX_JSON after deploy; cannot plant ghost row." >&2
  exit 2
fi
GHOST_PATH="orphan-test-ghost.md"
tmp_index="$(mktemp)"
jq --arg p "$GHOST_PATH" \
  '.entries += [{"path": $p, "domain": "test", "subdomain": "test", "summary": "planted ghost row", "line_count": 1, "keywords": [], "topics": [], "load_when": {"agents": [], "task_types": []}}]' \
  "$INDEX_JSON" > "$tmp_index"
if jq -e . "$tmp_index" >/dev/null 2>&1; then
  mv "$tmp_index" "$INDEX_JSON"
else
  echo "ERROR: planted context/index.json failed to parse as JSON; aborting." >&2
  rm -f "$tmp_index"
  exit 2
fi

common_test_info "Re-running find_orphans against the planted scratch tree"
planted_output="$(run_find_orphans)"

if echo "$planted_output" | grep -q 'ORPHAN_ERROR'; then
  common_test_fail "Assertions A/B/C/D/F: find_orphans could not run: $(echo "$planted_output" | grep 'ORPHAN_ERROR' | head -1)"
elif ! echo "$planted_output" | grep -q 'ORPHAN_DONE'; then
  common_test_fail "Assertions A/B/C/D/F: find_orphans produced no result"
else
  # Assertion A: the planted orphan file IS reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: $CANARY_ORPHAN_REL"; then
    common_test_pass "Assertion A: planted orphan '$CANARY_ORPHAN_REL' reported"
  else
    common_test_fail "Assertion A: planted orphan '$CANARY_ORPHAN_REL' NOT reported (expected orphan finding)"
  fi

  # Assertion B: the runtime-artifact path is NOT reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: tmp/workflow-active-test-canary"; then
    common_test_fail "Assertion B: runtime artifact 'tmp/workflow-active-test-canary' WAS reported (should be excluded)"
  else
    common_test_pass "Assertion B: runtime artifact 'tmp/workflow-active-test-canary' correctly excluded"
  fi

  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: tmp/noop-bash-count-sess_0000000000_canary"; then
    common_test_fail "Assertion G: runtime artifact 'tmp/noop-bash-count-*' WAS reported (should be excluded)"
  else
    common_test_pass "Assertion G: runtime artifact 'tmp/noop-bash-count-*' correctly excluded"
  fi

  # Assertion H: the stash-provenance runtime artifacts are NOT reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: tmp/stash-pre-sess_0000000000_canary" \
    || echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: tmp/stash-owned-sess_0000000000_canary"; then
    common_test_fail "Assertion H: runtime artifact 'tmp/stash-pre-*'/'tmp/stash-owned-*' WAS reported (should be excluded)"
  else
    common_test_pass "Assertion H: runtime artifact 'tmp/stash-pre-*'/'tmp/stash-owned-*' correctly excluded"
  fi

  # Assertion C: the merged/generated artifact context/index.json is NOT reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: context/index.json"; then
    common_test_fail "Assertion C: merged/generated artifact 'context/index.json' WAS reported (should be excluded)"
  else
    common_test_pass "Assertion C: merged/generated artifact 'context/index.json' correctly excluded"
  fi

  # Assertion D: the planted ghost index row IS reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING ghost index row: $GHOST_PATH"; then
    common_test_pass "Assertion D: planted ghost index row '$GHOST_PATH' reported"
  else
    common_test_fail "Assertion D: planted ghost index row '$GHOST_PATH' NOT reported (expected ghost-index finding)"
  fi

  # Assertion F: the scheduled_tasks.lock runtime artifact is NOT reported.
  if echo "$planted_output" | grep -qF "ORPHAN_FINDING orphan file: scheduled_tasks.lock"; then
    common_test_fail "Assertion F: runtime artifact 'scheduled_tasks.lock' WAS reported (should be excluded)"
  else
    common_test_pass "Assertion F: runtime artifact 'scheduled_tasks.lock' correctly excluded"
  fi
fi

# =====================================================================
# Assertions I/J (deploy-headless.sh's own prune step, not merely find_orphans detection): a
# SECOND, dedicated scratch tree, always via a REAL deploy-headless.sh invocation (never the
# shared read-only fixture, since this needs to plant files and then redeploy over them) --
# deploy once, plant an unowned file AND a .syncprotect-listed file, redeploy, and confirm the
# unowned file is gone while the protected one survives.
# =====================================================================
TARGET2="$WORKDIR/scratch-repo-prune"
mkdir -p "$TARGET2"
git -C "$TARGET2" init -q
runtime_ignore_block > "$TARGET2/.gitignore"
git -C "$TARGET2" -c user.email="test@test.local" -c user.name="deploy-orphans-prune-test" \
  commit -q --allow-empty -m "scratch init (prune)"

common_test_info "Assertions I/J: deploying real core manifest into a dedicated prune scratch tree $TARGET2"
deploy1_output="$(bash "$DEPLOY_SCRIPT" "$TARGET2" 2>&1)"
deploy1_status=$?
if [[ "$deploy1_status" -ne 0 ]]; then
  common_test_fail "Assertions I/J: first deploy-headless.sh call exited $deploy1_status (expected 0)" \
    "$(echo "$deploy1_output" | tail -20)"
else
  # Plant an unowned file (Assertion I's subject) under a declared category directory.
  PRUNE_ORPHAN_REL="scripts/prune-test-canary.sh"
  mkdir -p "$(dirname "$TARGET2/.claude/$PRUNE_ORPHAN_REL")"
  echo '#!/usr/bin/env bash' > "$TARGET2/.claude/$PRUNE_ORPHAN_REL"
  echo 'echo "prune canary"' >> "$TARGET2/.claude/$PRUNE_ORPHAN_REL"

  # Plant a SECOND unowned file that is ALSO listed in .syncprotect at the project root
  # (Assertion J's subject) -- must survive the prune despite being equally unowned by any
  # manifest, because .syncprotect's own exclusion is honored by find_orphans() before this
  # prune step ever sees its result.
  PRUNE_PROTECTED_REL="scripts/prune-test-protected-canary.sh"
  mkdir -p "$(dirname "$TARGET2/.claude/$PRUNE_PROTECTED_REL")"
  echo '#!/usr/bin/env bash' > "$TARGET2/.claude/$PRUNE_PROTECTED_REL"
  echo 'echo "prune protected canary"' >> "$TARGET2/.claude/$PRUNE_PROTECTED_REL"
  # .syncprotect entries are target_dir-relative (NO ".claude/" prefix) -- confirmed both by
  # the real repo's own .syncprotect ("context/repo/project-overview.md") and by
  # loader.lua's copy_file() rel_path convention (e.g. "extensions/<name>/manifest.json").
  echo "${PRUNE_PROTECTED_REL}" > "$TARGET2/.syncprotect"

  common_test_info "Assertions I/J: redeploying $TARGET2 to exercise the post-regeneration prune"
  deploy2_output="$(bash "$DEPLOY_SCRIPT" "$TARGET2" 2>&1)"
  deploy2_status=$?
  if [[ "$deploy2_status" -ne 0 ]]; then
    common_test_fail "Assertions I/J: second (redeploy) deploy-headless.sh call exited $deploy2_status (expected 0)" \
      "$(echo "$deploy2_output" | tail -20)"
  else
    # Assertion I: the unowned, unprotected file is actually REMOVED from disk.
    if [[ ! -e "$TARGET2/.claude/$PRUNE_ORPHAN_REL" ]]; then
      common_test_pass "Assertion I: unowned planted file '$PRUNE_ORPHAN_REL' was removed by the redeploy's prune step"
    else
      common_test_fail "Assertion I: unowned planted file '$PRUNE_ORPHAN_REL' is STILL PRESENT after redeploy -- prune did not fire"
    fi
    # The removal must be reported by name in deploy-headless.sh's own output, not silent.
    if echo "$deploy2_output" | grep -qF "removed: $PRUNE_ORPHAN_REL"; then
      common_test_pass "Assertion I: the removal of '$PRUNE_ORPHAN_REL' is reported by name in deploy-headless.sh's output"
    else
      common_test_fail "Assertion I: deploy-headless.sh's output does not name '$PRUNE_ORPHAN_REL' as removed:" \
        "$(echo "$deploy2_output" | grep -i prune)"
    fi

    # Assertion J: the .syncprotect-listed file survives the prune untouched.
    if [[ -e "$TARGET2/.claude/$PRUNE_PROTECTED_REL" ]]; then
      common_test_pass "Assertion J: .syncprotect-listed file '$PRUNE_PROTECTED_REL' survives the redeploy's prune step"
    else
      common_test_fail "Assertion J: .syncprotect-listed file '$PRUNE_PROTECTED_REL' was WRONGLY removed by the prune step"
    fi
    if echo "$deploy2_output" | grep -qF "removed: $PRUNE_PROTECTED_REL"; then
      common_test_fail "Assertion J: deploy-headless.sh's output wrongly names the protected file '$PRUNE_PROTECTED_REL' as removed"
    else
      common_test_pass "Assertion J: deploy-headless.sh's output does not name the protected file '$PRUNE_PROTECTED_REL' as removed"
    fi
  fi
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
