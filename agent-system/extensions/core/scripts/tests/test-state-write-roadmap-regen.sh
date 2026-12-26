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

# =====================================================================
# Cases 9-18: the milestone staleness reset/prune mechanism (Phases 1-2) -- an
# always-on side effect of state-write.sh's locked transform, independent of --regen-todo. A
# fresh roadmap-shaped fixture, reset per case, with its own active_projects member statuses.
# =====================================================================
reset_roadmap_fixture() {
  cat > "$STATE_FILE" <<'EOF'
{
  "next_project_number": 20,
  "roadmap_milestones": [
    {"id": "R1", "title": "Closed and merged", "aim": "Stay omitted when unchanged.",
     "progress": {"status": "closed"},
     "review": {"state": "merged", "updated": "2026-12-01"},
     "batches": [{"task_ids": [1, 2], "description": "Fixture batch"}]},
    {"id": "R2", "title": "Open, no review", "aim": "A plain open milestone.",
     "progress": {"status": "active"},
     "review": {"state": "prepared", "updated": "2026-12-01"},
     "batches": [{"task_ids": [3], "description": "B2"}]},
    {"id": "R3", "title": "Mixed terminality batch", "aim": "Partly-terminal batch case.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [4, 5, 6], "description": "B3"}]},
    {"id": "R4", "title": "Wholly terminal batch", "aim": "Wholly-terminal batch case.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [7, 8], "description": "B4"}]},
    {"id": "R5", "title": "No terminal members", "aim": "Byte-identical batch case.",
     "progress": {"status": "active"},
     "batches": [{"task_ids": [9], "description": "B5"}]}
  ],
  "active_projects": [
    {"project_number": 1, "project_name": "p1", "status": "completed", "counter": 0},
    {"project_number": 2, "project_name": "p2", "status": "implementing", "counter": 0},
    {"project_number": 3, "project_name": "p3", "status": "implementing", "counter": 0},
    {"project_number": 4, "project_name": "p4", "status": "completed", "counter": 0},
    {"project_number": 5, "project_name": "p5", "status": "implementing", "counter": 0},
    {"project_number": 6, "project_name": "p6", "status": "abandoned", "counter": 0},
    {"project_number": 7, "project_name": "p7", "status": "completed", "counter": 0},
    {"project_number": 8, "project_name": "p8", "status": "expanded", "counter": 0},
    {"project_number": 9, "project_name": "p9", "status": "implementing", "counter": 0}
  ]
}
EOF
}

# Case 9: reopening a merged milestone (closed -> active) resets (drops) its carried-over review.
reset_roadmap_fixture
out9="$(bash "$SW" '(.roadmap_milestones[] | select(.id == "R1")).progress.status = "active"' \
  --session-id "sess_case9" 2>&1)"
if echo "$out9" | grep -qF 'milestone R1: dropped carried-over merged review and any landed[] entries (reopened)' \
    && [ "$(jq '(.roadmap_milestones[] | select(.id == "R1")) | has("review")' "$STATE_FILE")" = "false" ]; then
  pass "9: reopening a merged milestone drops its carried-over review and names the trigger"
else
  fail "9: reopen should drop the merged review (out: $out9)"
fi

# Case 10: adding a member to a merged milestone resets, even when that member is ALREADY
# completed at the moment it is added (the EVIDENCE case from the task description).
reset_roadmap_fixture
jq '.roadmap_milestones[0].progress.status = "closed" | .active_projects += [{"project_number": 15, "project_name": "p15", "status": "completed", "counter": 0}]' \
  "$STATE_FILE" >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
out10="$(bash "$SW" '(.roadmap_milestones[] | select(.id == "R1")).batches[0].task_ids += [15]' \
  --session-id "sess_case10" 2>&1)"
r1_after="$(jq -c '.roadmap_milestones[] | select(.id == "R1")' "$STATE_FILE")"
if echo "$out10" | grep -qF 'milestone R1: dropped carried-over merged review and any landed[] entries (gained member)' \
    && [ "$(echo "$r1_after" | jq 'has("review")')" = "false" ] \
    && [ "$(echo "$r1_after" | jq -c '.batches[0].done_ids')" = "[15]" ]; then
  pass "10: a member add to a merged milestone resets even when the added member is already completed"
else
  fail "10: the EVIDENCE case should reset and prune the already-completed member (out: $out10, r1: $r1_after)"
fi
# Pre-existing member 1 (already completed before this write, already a declared member before
# this write) is NOT pruned by this unrelated write -- pruning reacts to what THIS write did
# (reopen/add), never a background sweep over data an earlier write already settled; see case 11.
if [ "$(echo "$r1_after" | jq -c '.batches[0].task_ids')" = "[1,2]" ]; then
  pass "10b: a pre-existing, already-terminal, already-declared member is left in task_ids"
else
  fail "10b: expected the pre-existing member 1 to stay in task_ids (r1: $r1_after)"
fi

# Case 11: an unchanged merged milestone is untouched -- a no-op write elsewhere leaves it intact.
reset_roadmap_fixture
cp "$STATE_FILE" "$TMPROOT/before11.json"
bash "$SW" '(.roadmap_milestones[] | select(.id == "R2")).title = .title' --session-id "sess_case11" >"$TMPROOT/case11.out" 2>&1
r1_before="$(jq -c '.roadmap_milestones[] | select(.id == "R1")' "$TMPROOT/before11.json")"
r1_after11="$(jq -c '.roadmap_milestones[] | select(.id == "R1")' "$STATE_FILE")"
if [ "$r1_before" = "$r1_after11" ]; then
  pass "11: an unchanged merged milestone stays untouched"
else
  fail "11: an unchanged merged milestone should be byte-identical (before: $r1_before, after: $r1_after11)"
fi

# Case 12: a slice-series.sh-shaped close (status -> closed, review set to merged, no member
# change) leaves review intact -- the close itself must never trigger the reset.
reset_roadmap_fixture
out12="$(bash "$SW" '
  (.roadmap_milestones[] | select(.id == "R2")).progress.status = "closed"
  | (.roadmap_milestones[] | select(.id == "R2")).review = {"state": "merged", "updated": "2026-12-25"}
' --session-id "sess_case12" 2>&1)"
r2_after="$(jq -c '.roadmap_milestones[] | select(.id == "R2").review.state' "$STATE_FILE")"
if [ "$r2_after" = '"merged"' ] && ! echo "$out12" | grep -q 'milestone R2:'; then
  pass "12: a slice-series.sh-shaped close leaves the freshly-set merged review intact"
else
  fail "12: a bare close must not trigger the reset (review: $r2_after, out: $out12)"
fi

# Case 13: a milestone whose review state is prepared/in_review/approved is untouched by the
# reset even when reopened or gaining a member (the reset predicate requires review_state ==
# "merged" specifically).
reset_roadmap_fixture
jq '.roadmap_milestones[1].progress.status = "closed"' "$STATE_FILE" >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
bash "$SW" '(.roadmap_milestones[] | select(.id == "R2")).progress.status = "active"' --session-id "sess_case13" >"$TMPROOT/case13.out" 2>&1
r2_review="$(jq -c '.roadmap_milestones[] | select(.id == "R2").review' "$STATE_FILE")"
if [ "$r2_review" = '{"state":"prepared","updated":"2026-12-01"}' ]; then
  pass "13: a non-merged review state is untouched by a reopen"
else
  fail "13: a prepared/in_review/approved review must never be reset (got: $r2_review)"
fi

# Case 14: a partly-terminal batch -- a transform taking member 4 terminal moves it (and ONLY
# it) into done_ids; the two surviving task_ids members (5, still implementing, and 6, already
# abandoned BEFORE this write and already a declared member then -- case 10b's same
# already-settled-data principle, scoped here to a sibling member of the SAME batch) keep their
# original order, and the batch's description is untouched.
reset_roadmap_fixture
jq '(.active_projects[] | select(.project_number == 4)).status = "implementing"' "$STATE_FILE" \
  >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
bash "$SW" '(.active_projects[] | select(.project_number == 4)).status = "completed"' \
  --session-id "sess_case14" >"$TMPROOT/case14.out" 2>&1
r3="$(jq -c '.roadmap_milestones[] | select(.id == "R3").batches[0]' "$STATE_FILE")"
if [ "$(echo "$r3" | jq -c '.task_ids')" = "[5,6]" ] && [ "$(echo "$r3" | jq -c '.done_ids')" = "[4]" ] \
    && [ "$(echo "$r3" | jq -r '.description')" = "B3" ]; then
  pass "14: a partly-terminal batch keeps surviving order and prunes the member this write took terminal"
else
  fail "14: expected task_ids=[5,6], done_ids=[4] (got: $r3)"
fi

# Case 15: a wholly-terminal batch -- a transform taking member 7 terminal (8 was already
# expanded, and already a declared member, before this write -- left alone by the same
# already-settled principle) moves member 7 alone into done_ids; the batch object and its
# description survive intact even though task_ids is now a strict subset of the batch's full
# membership.
reset_roadmap_fixture
jq '(.active_projects[] | select(.project_number == 7)).status = "implementing"' "$STATE_FILE" \
  >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
bash "$SW" '(.active_projects[] | select(.project_number == 7)).status = "completed"' \
  --session-id "sess_case15" >"$TMPROOT/case15.out" 2>&1
r4="$(jq -c '.roadmap_milestones[] | select(.id == "R4").batches[0]' "$STATE_FILE")"
if [ "$(echo "$r4" | jq -c '.task_ids')" = "[8]" ] && [ "$(echo "$r4" | jq -c '.done_ids')" = "[7]" ] \
    && [ "$(echo "$r4" | jq -r '.description')" = "B4" ]; then
  pass "15: a wholly-terminal-transform batch prunes the member this write took terminal and keeps its description"
else
  fail "15: expected task_ids=[8], done_ids=[7] (got: $r4)"
fi

# Case 16: a batch with no terminal members is byte-identical (no done_ids key added at all).
r5="$(jq -c '.roadmap_milestones[] | select(.id == "R5").batches[0]' "$STATE_FILE")"
if [ "$r5" = '{"task_ids":[9],"description":"B5"}' ]; then
  pass "16: a batch with no terminal members is left byte-identical (no done_ids key added)"
else
  fail "16: a no-terminal-member batch must not gain a done_ids key (got: $r5)"
fi

# Case 17: a transform taking member 9 terminal, on a FRESH fixture, leaves no terminal member in
# any batch's task_ids repository-wide -- a wholly-terminal-free fixture before this one write, so
# the zero-findings cross-check is unambiguous (no case-10b-shaped pre-existing exception to
# reason about separately).
reset_roadmap_fixture
bash "$SW" '(.active_projects[] | select(.project_number == 9)).status = "completed"' \
  --session-id "sess_case17" >"$TMPROOT/case17.out" 2>&1
all_task_ids_terminal="$(jq -r '
  (reduce (.active_projects // [])[] as $t ({}; .[($t.project_number | tostring)] = ($t.status // ""))) as $statmap |
  [ (.roadmap_milestones // [])[] | select(.id == "R5") | (.batches // [])[] | (.task_ids // [])[]
    | select(($statmap[(. | tostring)] // "") | (. == "completed" or . == "abandoned" or . == "expanded")) ] | length
' "$STATE_FILE")"
if [ "$all_task_ids_terminal" = "0" ] \
    && [ "$(jq -c '.roadmap_milestones[] | select(.id == "R5").batches[0].done_ids' "$STATE_FILE")" = "[9]" ]; then
  pass "17: the transform that takes a member terminal leaves no terminal member in its task_ids"
else
  fail "17: expected member 9 pruned out of R5's task_ids (found: $all_task_ids_terminal terminal remaining)"
fi

# Case 18: a write touching no milestone at all leaves the store byte-identical outside the
# caller's own change (the early-out path never runs the comparison/apply machinery at all).
cat > "$STATE_FILE" <<'EOF'
{"next_project_number": 3, "active_projects": [{"project_number": 1, "project_name": "a", "status": "implementing", "counter": 0}]}
EOF
cp "$STATE_FILE" "$TMPROOT/before18.json"
bash "$SW" '(.active_projects[] | select(.project_number == 1)).counter = 5' --session-id "sess_case18" >"$TMPROOT/case18.out" 2>&1
expected18="$(jq -c '(.active_projects[] | select(.project_number == 1)).counter = 5' "$TMPROOT/before18.json")"
actual18="$(jq -c . "$STATE_FILE")"
if [ "$expected18" = "$actual18" ]; then
  pass "18: a write touching no milestone leaves the store identical outside the caller's own change"
else
  fail "18: a no-milestone write should change nothing beyond the caller's filter (expected: $expected18, got: $actual18)"
fi

# ─── specs/931: landed[] reset on the SAME two triggers that already reset review ───────────
# reset_roadmap_fixture_landed -- an R6 milestone shaped like R1 above but carrying landed[]
# (the per-line landing mechanism's own record) instead of review.state == "merged", since
# ss_cmd_reconcile no longer ever writes the latter. landed_any (not review_state == "merged")
# is this milestone's own live reset trigger.
reset_roadmap_fixture_landed() {
  cat > "$STATE_FILE" <<'EOF'
{
  "next_project_number": 20,
  "roadmap_milestones": [
    {"id": "R6", "title": "Closed and landed", "aim": "Stay omitted when unchanged.",
     "progress": {"status": "closed"},
     "landed": [{"line": "dev", "target": "/dev", "series": "s1", "at": "2026-12-01"}],
     "batches": [{"task_ids": [1, 2], "description": "Fixture batch"}]}
  ],
  "active_projects": [
    {"project_number": 1, "project_name": "p1", "status": "completed", "counter": 0},
    {"project_number": 2, "project_name": "p2", "status": "implementing", "counter": 0}
  ]
}
EOF
}

# Case 19: reopening a landed (never-merged-review) milestone drops its carried-over landed[],
# naming the trigger -- the same reset the review-bearing case above already proves, now for the
# review-less, landed-only shape reconcile actually produces after this mechanism landed.
reset_roadmap_fixture_landed
out19="$(bash "$SW" '(.roadmap_milestones[] | select(.id == "R6")).progress.status = "active"' \
  --session-id "sess_case19" 2>&1)"
if echo "$out19" | grep -qF 'milestone R6: dropped carried-over merged review and any landed[] entries (reopened)' \
    && [ "$(jq '(.roadmap_milestones[] | select(.id == "R6")) | has("landed")' "$STATE_FILE")" = "false" ]; then
  pass "19: reopening a landed-only milestone drops its carried-over landed[] and names the trigger"
else
  fail "19: reopen should drop landed[] on a review-less milestone (out: $out19)"
fi

# Case 20: gaining a member on a closed, landed milestone drops landed[] too -- the deadlock
# D5 names: without this, the new member's content could never land on line "dev" again,
# since the per-line filter would keep reading the stale landed[] entry as already-landed.
reset_roadmap_fixture_landed
jq '.active_projects += [{"project_number": 15, "project_name": "p15", "status": "completed", "counter": 0}]' \
  "$STATE_FILE" >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
out20="$(bash "$SW" '(.roadmap_milestones[] | select(.id == "R6")).batches[0].task_ids += [15]' \
  --session-id "sess_case20" 2>&1)"
r6_after="$(jq -c '.roadmap_milestones[] | select(.id == "R6")' "$STATE_FILE")"
if echo "$out20" | grep -qF 'milestone R6: dropped carried-over merged review and any landed[] entries (gained member)' \
    && [ "$(echo "$r6_after" | jq 'has("landed")')" = "false" ]; then
  pass "20: a member add to a landed-only milestone drops landed[] and names the trigger"
else
  fail "20: the gained-member case should drop landed[] (out: $out20, r6: $r6_after)"
fi

# Case 21 (negative): a slice-series.sh-shaped close that APPENDS a landed[] entry (status ->
# closed, landed[] grows, no member change) must satisfy NEITHER trigger -- this is the write
# the reset exists to leave alone, never to unwind.
reset_roadmap_fixture_landed
jq '(.roadmap_milestones[] | select(.id == "R6")).progress.status = "active"
    | (.roadmap_milestones[] | select(.id == "R6")).landed = []' \
  "$STATE_FILE" >"$STATE_FILE.new" && mv "$STATE_FILE.new" "$STATE_FILE"
out21="$(bash "$SW" '
  (.roadmap_milestones[] | select(.id == "R6")).progress.status = "closed"
  | (.roadmap_milestones[] | select(.id == "R6")).landed = [{"line": "release", "target": "/release", "series": "s2", "at": "2026-12-25"}]
' --session-id "sess_case21" 2>&1)"
r6_landed_after="$(jq -c '.roadmap_milestones[] | select(.id == "R6").landed' "$STATE_FILE")"
if [ "$r6_landed_after" = '[{"line":"release","target":"/release","series":"s2","at":"2026-12-25"}]' ] \
    && ! echo "$out21" | grep -q 'milestone R6:'; then
  pass "21: a slice-series.sh-shaped close that appends landed[] leaves it intact -- the close itself never triggers the reset"
else
  fail "21: a bare close/landing-append must not trigger the reset (landed: $r6_landed_after, out: $out21)"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"
[ "$FAILED" -gt 0 ] && exit 1
exit 0
