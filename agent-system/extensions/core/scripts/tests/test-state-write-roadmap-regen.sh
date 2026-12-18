#!/usr/bin/env bash
# test-state-write-roadmap-regen.sh - Isolated-temp-root suite proving that state-write.sh's
# `--regen-todo` block renders the roadmap as well as specs/TODO.md: the render fires on a
# --regen-todo write, it fires AFTER the mutex is released in owned-here mode, a render failure
# is a loud warning rather than a failed state write, the non-default --state-file refusal still
# exits before any render, and a store that has not adopted the milestone layer pays for no
# render at all.
#
# Never touches the real specs/ tree. Follows test-state-write-regen-timing.sh's conventions
# exactly: a throwaway $TMPROOT, scripts copied byte-for-byte into $TMPROOT/.claude/scripts/, a
# fixture $TMPROOT/specs/state.json, pass/fail/info helpers, exit 0 on all pass and 1 on any
# failure.
#
# Controlled dependencies, not a violation of "scripts under test are copied unmodified": the
# script under test is state-write.sh. generate-todo.sh and roadmap-integration.sh are
# DEPENDENCIES it shells out to, and this suite needs to control their behavior
# deterministically -- the same substitution test-state-write-regen-timing.sh already makes for
# generate-todo.sh, and for the same reason. The real renderer's own output is exercised by
# test-roadmap-generation.sh; what is under test HERE is the seam, not the render.
#
# All polling is bounded, real-predicate polling (file existence), never a blind sleep used to
# fake an ordering.
#
# Exit 0 when every case PASSES, exit 1 when any case FAILS.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0

pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASSED=$((PASSED + 1)); }
fail() { echo -e "${RED}[FAIL]${NC} $1"; FAILED=$((FAILED + 1)); }
info() { echo -e "${YELLOW}[INFO]${NC} $1"; }

for f in state-write.sh task-lock.sh deploy-root-guard.sh lib/common.sh lib/task-lookup-lib.sh \
         lib/project-number-inuse.sh; do
  if [ ! -f "$SCRIPTS_DIR/$f" ]; then
    echo "ERROR: expected $f under $SCRIPTS_DIR" >&2
    exit 2
  fi
done

TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/state-write-roadmap-regen-test.XXXXXX")"
cleanup_root() { [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"; }
trap cleanup_root EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib" "$TMPROOT/specs"
for f in state-write.sh task-lock.sh deploy-root-guard.sh lib/common.sh lib/task-lookup-lib.sh \
         lib/project-number-inuse.sh; do
  cp "$SCRIPTS_DIR/$f" "$TMPROOT/.claude/scripts/$f"
done

# --- Controlled generate-todo.sh stub: a silent no-op that records that it ran. ---
cat > "$TMPROOT/.claude/scripts/generate-todo.sh" <<'STUB_EOF'
#!/usr/bin/env bash
set -uo pipefail
[ -n "${TODO_STUB_MARKER:-}" ] && touch "$TODO_STUB_MARKER"
exit 0
STUB_EOF

# --- Controlled roadmap-integration.sh stub, driven entirely by environment variables so it is a
# drop-in for the real script's `--regenerate` invocation:
#   RI_STUB_MARKER      - touch this path on start, recording that the render fired, and append
#                         the argv it was called with so the flag can be asserted.
#   RI_STUB_LOCKPROBE   - record whether $TMPROOT/specs/.scope-lock exists AT RENDER TIME, which
#                         is how the mutex-release-before-render ordering is proven without any
#                         timing assumption.
#   RI_STUB_FAIL        - exit 1 instead of 0, to exercise the non-fatal posture.
cat > "$TMPROOT/.claude/scripts/roadmap-integration.sh" <<'STUB_EOF'
#!/usr/bin/env bash
set -uo pipefail
if [ -n "${RI_STUB_MARKER:-}" ]; then
  printf '%s\n' "$*" >>"$RI_STUB_MARKER"
fi
if [ -n "${RI_STUB_LOCKPROBE:-}" ]; then
  if [ -d "${RI_STUB_LOCKDIR:-/nonexistent}" ]; then
    printf 'held\n' >>"$RI_STUB_LOCKPROBE"
  else
    printf 'released\n' >>"$RI_STUB_LOCKPROBE"
  fi
fi
if [ -n "${RI_STUB_FAIL:-}" ]; then
  echo "stub renderer failure" >&2
  exit 1
fi
exit 0
STUB_EOF

chmod +x "$TMPROOT/.claude/scripts/"*.sh

SW="$TMPROOT/.claude/scripts/state-write.sh"
STATE_FILE="$TMPROOT/specs/state.json"

# reset_state_json [with-milestones] -- the fixture store. With "none" it carries no
# roadmap_milestones at all, the day-one state of a repository that has not adopted the layer.
reset_state_json() {
  local layer="${1:-with}"
  if [ "$layer" = "none" ]; then
    cat > "$STATE_FILE" <<'EOF'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "case_a", "status": "implementing", "counter": 0},
    {"project_number": 2, "project_name": "case_b", "status": "implementing", "counter": 0}
  ]
}
EOF
  else
    cat > "$STATE_FILE" <<'EOF'
{
  "next_project_number": 3,
  "roadmap_milestones": [
    {"id": "R1", "title": "Fixture milestone", "aim": "Exist.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [1, 2], "description": "Fixture batch"}]}
  ],
  "active_projects": [
    {"project_number": 1, "project_name": "case_a", "status": "implementing", "counter": 0},
    {"project_number": 2, "project_name": "case_b", "status": "implementing", "counter": 0}
  ]
}
EOF
  fi
}

reset_state_json with
info "Fixture built at $TMPROOT"

# =====================================================================
# Case 1: the render fires on a --regen-todo write, with --regenerate, alongside the TODO regen.
# =====================================================================
reset_state_json with
rm -f "$TMPROOT/ri1.log" "$TMPROOT/todo1.marker"
RI_STUB_MARKER="$TMPROOT/ri1.log" TODO_STUB_MARKER="$TMPROOT/todo1.marker" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).status = "completed"' \
  --session-id "sess_case1" --regen-todo >"$TMPROOT/case1.out" 2>&1
case1_exit=$?

c1_ok=true
[ "$case1_exit" = "0" ] || { c1_ok=false; info "case1: exited $case1_exit (expected 0): $(cat "$TMPROOT/case1.out")"; }
[ -f "$TMPROOT/todo1.marker" ] || { c1_ok=false; info "case1: generate-todo.sh did not run"; }
[ -f "$TMPROOT/ri1.log" ] || { c1_ok=false; info "case1: roadmap-integration.sh did not run"; }
[ "$(cat "$TMPROOT/ri1.log" 2>/dev/null)" = "--regenerate" ] \
  || { c1_ok=false; info "case1: renderer argv was '$(cat "$TMPROOT/ri1.log" 2>/dev/null)', expected '--regenerate'"; }
[ "$(jq -r '(.active_projects[] | select(.project_number == 1)).status' "$STATE_FILE")" = "completed" ] \
  || { c1_ok=false; info "case1: the state write itself did not land"; }
if $c1_ok; then
  pass "1: a --regen-todo status change renders the roadmap with --regenerate, alongside TODO.md"
else
  fail "1: a --regen-todo status change should render the roadmap with --regenerate"
fi

# =====================================================================
# Case 2: the render fires exactly ONCE per write -- never a second writer.
# =====================================================================
if [ "$(wc -l <"$TMPROOT/ri1.log" 2>/dev/null | tr -d ' ')" = "1" ]; then
  pass "2: the roadmap render fires exactly once per --regen-todo write (no second writer)"
else
  fail "2: expected exactly one render per write, got $(wc -l <"$TMPROOT/ri1.log" 2>/dev/null) ($(cat "$TMPROOT/ri1.log"))"
fi

# =====================================================================
# Case 3: a write WITHOUT --regen-todo renders nothing -- the roadmap render is bound to that
# flag, not to every state write.
# =====================================================================
reset_state_json with
rm -f "$TMPROOT/ri3.log"
RI_STUB_MARKER="$TMPROOT/ri3.log" \
  bash "$SW" '(.active_projects[] | select(.project_number == 2)).counter = 7' \
  --session-id "sess_case3" >"$TMPROOT/case3.out" 2>&1
case3_exit=$?
if [ "$case3_exit" = "0" ] && [ ! -f "$TMPROOT/ri3.log" ]; then
  pass "3: a write without --regen-todo renders nothing"
else
  fail "3: a write without --regen-todo should render nothing (rc=$case3_exit, log=$(cat "$TMPROOT/ri3.log" 2>/dev/null))"
fi

# =====================================================================
# Case 4: the render runs AFTER the mutex is released in owned-here mode. Proven by a real
# predicate read at render time -- whether specs/.scope-lock still exists -- never by timing.
# =====================================================================
reset_state_json with
rm -f "$TMPROOT/ri4.log" "$TMPROOT/lock4.probe"
RI_STUB_MARKER="$TMPROOT/ri4.log" RI_STUB_LOCKPROBE="$TMPROOT/lock4.probe" \
  RI_STUB_LOCKDIR="$TMPROOT/specs/.scope-lock" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).status = "partial"' \
  --session-id "sess_case4" --regen-todo >"$TMPROOT/case4.out" 2>&1
case4_exit=$?
if [ "$case4_exit" = "0" ] && [ "$(cat "$TMPROOT/lock4.probe" 2>/dev/null)" = "released" ]; then
  pass "4: in owned-here mode the roadmap render runs after the mutex is released"
else
  fail "4: expected the mutex released at render time (rc=$case4_exit, probe='$(cat "$TMPROOT/lock4.probe" 2>/dev/null)')"
fi

# =====================================================================
# Case 5: a render failure is a loud warning, not a failed state write. The state.json write is
# already durable when the render runs, so a renderer that exits non-zero must not undo it.
# =====================================================================
reset_state_json with
rm -f "$TMPROOT/ri5.log"
RI_STUB_MARKER="$TMPROOT/ri5.log" RI_STUB_FAIL=1 \
  bash "$SW" '(.active_projects[] | select(.project_number == 2)).status = "completed"' \
  --session-id "sess_case5" --regen-todo >"$TMPROOT/case5.out" 2>&1
case5_exit=$?

c5_ok=true
[ "$case5_exit" = "0" ] || { c5_ok=false; info "case5: exited $case5_exit, expected 0 (a render failure must not fail the write)"; }
grep -q 'Warning: roadmap-integration.sh --regenerate failed' "$TMPROOT/case5.out" \
  || { c5_ok=false; info "case5: expected a named warning, got: $(cat "$TMPROOT/case5.out")"; }
[ "$(jq -r '(.active_projects[] | select(.project_number == 2)).status' "$STATE_FILE")" = "completed" ] \
  || { c5_ok=false; info "case5: the state write did not survive the render failure"; }
if $c5_ok; then
  pass "5: a render failure warns loudly and leaves the state write successful"
else
  fail "5: a render failure should warn and leave the state write successful"
fi

# =====================================================================
# Case 6: a store with no roadmap_milestones pays for no render at all.
# =====================================================================
reset_state_json none
rm -f "$TMPROOT/ri6.log" "$TMPROOT/todo6.marker"
RI_STUB_MARKER="$TMPROOT/ri6.log" TODO_STUB_MARKER="$TMPROOT/todo6.marker" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).status = "completed"' \
  --session-id "sess_case6" --regen-todo >"$TMPROOT/case6.out" 2>&1
case6_exit=$?
if [ "$case6_exit" = "0" ] && [ -f "$TMPROOT/todo6.marker" ] && [ ! -f "$TMPROOT/ri6.log" ]; then
  pass "6: a store that has not adopted the milestone layer regenerates TODO.md and renders no roadmap"
else
  fail "6: expected TODO.md regenerated and no render for a store with no milestones (rc=$case6_exit, ri=$(cat "$TMPROOT/ri6.log" 2>/dev/null))"
fi

# An empty roadmap_milestones array is the same case as an absent one.
reset_state_json with
jq '.roadmap_milestones = []' "$STATE_FILE" >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
rm -f "$TMPROOT/ri6b.log"
RI_STUB_MARKER="$TMPROOT/ri6b.log" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).counter = 1' \
  --session-id "sess_case6b" --regen-todo >"$TMPROOT/case6b.out" 2>&1
if [ ! -f "$TMPROOT/ri6b.log" ]; then
  pass "6b: an empty roadmap_milestones array renders no roadmap either"
else
  fail "6b: an empty roadmap_milestones array should render nothing ($(cat "$TMPROOT/ri6b.log"))"
fi

# =====================================================================
# Case 7: the non-default --state-file refusal still fires, and exits BEFORE any render. The
# roadmap renders from the default live state.json, so rendering after a write to another target
# would publish a view of a file that was not the one just written.
# =====================================================================
reset_state_json with
mkdir -p "$TMPROOT/specs/vault"
cp "$STATE_FILE" "$TMPROOT/specs/vault/state.json"
rm -f "$TMPROOT/ri7.log"
RI_STUB_MARKER="$TMPROOT/ri7.log" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).counter = 2' \
  --session-id "sess_case7" --state-file "$TMPROOT/specs/vault/state.json" --regen-todo \
  >"$TMPROOT/case7.out" 2>&1
case7_exit=$?
if [ "$case7_exit" != "0" ] \
    && grep -q 'cannot be combined with a non-default --state-file' "$TMPROOT/case7.out" \
    && [ ! -f "$TMPROOT/ri7.log" ]; then
  pass "7: the non-default --state-file refusal still fires and exits before any render"
else
  fail "7: expected the non-default --state-file refusal with no render (rc=$case7_exit, ri=$(cat "$TMPROOT/ri7.log" 2>/dev/null), out=$(cat "$TMPROOT/case7.out"))"
fi

# =====================================================================
# Case 8: --dry-run writes nothing and renders nothing.
# =====================================================================
reset_state_json with
rm -f "$TMPROOT/ri8.log"
RI_STUB_MARKER="$TMPROOT/ri8.log" \
  bash "$SW" '(.active_projects[] | select(.project_number == 1)).status = "completed"' \
  --session-id "sess_case8" --regen-todo --dry-run >"$TMPROOT/case8.out" 2>&1
case8_exit=$?
if [ "$case8_exit" = "0" ] && [ ! -f "$TMPROOT/ri8.log" ] \
    && [ "$(jq -r '(.active_projects[] | select(.project_number == 1)).status' "$STATE_FILE")" = "implementing" ]; then
  pass "8: --dry-run renders nothing, exactly as it writes nothing"
else
  fail "8: --dry-run should render nothing (rc=$case8_exit, ri=$(cat "$TMPROOT/ri8.log" 2>/dev/null))"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
[ "$FAILED" -gt 0 ] && exit 1
exit 0
