#!/usr/bin/env bash
# test-milestone-maturity-lib.sh - Regression suite for scripts/lib/milestone-maturity-lib.sh:
# the shared member done-ness rule, the candidate resolver, and the "ready to cut" maturity
# predicate.
#
# Follows this directory's house convention: common_test_pass/_fail/_info from lib/common.sh,
# PASSED/FAILED counters, a mktemp -d workdir with a trap EXIT cleanup. No git repository is
# needed -- every case is a pair of scratch state.json/archive.json fixture files read directly
# by the library's functions.
#
# Fixture entities are referred to as "member N" throughout (never "task N"): these are
# synthetic active_projects/roadmap_milestones rows, unrelated to this repository's own
# task-management numbering.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED (or a required file is missing,
# reported loudly rather than silently skipped).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."

PASSED=0
FAILED=0

LIB_PATH="$SRC_SCRIPTS_DIR/lib/milestone-maturity-lib.sh"
if [ ! -f "$LIB_PATH" ]; then
  echo "ERROR: test-milestone-maturity-lib.sh cannot run -- missing required file: $LIB_PATH" >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: test-milestone-maturity-lib.sh cannot run -- missing required tool: jq" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$LIB_PATH"

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# write_fixture <name> <state_json> [<archive_json>] -- writes the two scratch files under a
# fresh case directory and echoes "state_path archive_path".
write_fixture() {
  # $1 (a human-readable case name) is intentionally unused inside the function; it exists only
  # for call-site readability.
  local state_json="$2" archive_json="${3:-}" dir
  dir="$(mktemp -d -p "$TOP_WORKDIR")"
  printf '%s' "$state_json" > "$dir/state.json"
  if [ -n "$archive_json" ]; then
    printf '%s' "$archive_json" > "$dir/archive.json"
  fi
  printf '%s %s\n' "$dir/state.json" "$dir/archive.json"
}

pass() { common_test_pass "$1"; }
fail() { common_test_fail "$1"; }
info() { common_test_info "$1"; }

# ─── Case group 1: milestone_maturity_candidate -- array order, closed skipped ────────────────
info "=== Case group 1: candidate resolver ==="

STATE_1='{
  "roadmap_milestones": [
    {"id": "M0", "progress": {"status": "closed"}, "batches": []},
    {"id": "M1", "progress": {"status": "active"}, "batches": [{"task_ids": [10, 11]}]},
    {"id": "M2", "progress": {"status": "planned"}, "batches": [{"task_ids": [12]}]}
  ]
}'
read -r S1 A1 < <(write_fixture case1 "$STATE_1")

cand="$(milestone_maturity_candidate "$S1")"
if [ "$cand" = "M1" ]; then
  pass "candidate resolver: skips the closed first entry and returns the next in array order"
else
  fail "candidate resolver: expected 'M1', got '$cand'"
fi

cand_missing="$(milestone_maturity_candidate "$TOP_WORKDIR/does-not-exist.json")"
if [ -z "$cand_missing" ]; then
  pass "candidate resolver: a missing state file prints nothing"
else
  fail "candidate resolver: expected empty output for a missing file, got '$cand_missing'"
fi

STATE_ALL_CLOSED='{"roadmap_milestones": [{"id": "M0", "progress": {"status": "closed"}, "batches": []}]}'
read -r S_AC _ < <(write_fixture case1b "$STATE_ALL_CLOSED")
cand_closed="$(milestone_maturity_candidate "$S_AC")"
if [ -z "$cand_closed" ]; then
  pass "candidate resolver: every milestone closed prints nothing (no ranking fallback)"
else
  fail "candidate resolver: expected empty output when every milestone is closed, got '$cand_closed'"
fi

# ─── Case group 1b: milestone_maturity_candidates -- the PLURAL form ──────────────────────────
info "=== Case group 1b: plural candidate resolver ==="

cands="$(milestone_maturity_candidates "$S1" | tr '\n' ' ' | sed 's/ $//')"
if [ "$cands" = "M1 M2" ]; then
  pass "plural candidate resolver: returns EVERY non-closed id in array order, closed entries skipped"
else
  fail "plural candidate resolver: expected 'M1 M2', got '$cands'"
fi

cands_count="$(milestone_maturity_candidates "$S1" | wc -l | tr -d ' ')"
if [ "$cands_count" = "2" ]; then
  pass "plural candidate resolver: one id per line"
else
  fail "plural candidate resolver: expected 2 lines, got $cands_count"
fi

# The singular form's own behaviour is asserted UNCHANGED alongside the new plural one, on the
# same fixture, rather than assumed: the plural addition must not have turned the singular form
# into a wrapper whose first element could drift.
cand_still="$(milestone_maturity_candidate "$S1")"
cands_first="$(milestone_maturity_candidates "$S1" | head -1)"
if [ "$cand_still" = "M1" ] && [ "$cands_first" = "M1" ]; then
  pass "plural candidate resolver: the singular form still returns the first entry, and the two agree on it"
else
  fail "plural candidate resolver: singular='$cand_still' plural-first='$cands_first', expected both 'M1'"
fi

cands_missing="$(milestone_maturity_candidates "$TOP_WORKDIR/does-not-exist.json")"
if [ -z "$cands_missing" ]; then
  pass "plural candidate resolver: a missing state file prints nothing"
else
  fail "plural candidate resolver: expected empty output for a missing file, got '$cands_missing'"
fi

cands_closed="$(milestone_maturity_candidates "$S_AC")"
if [ -z "$cands_closed" ]; then
  pass "plural candidate resolver: every milestone closed prints nothing"
else
  fail "plural candidate resolver: expected empty output when every milestone is closed, got '$cands_closed'"
fi

# The motivating shape: a READY milestone sitting BEHIND a refusing one. The plural form must
# reach it; the singular form, by contract, must not.
STATE_BEHIND='{
  "active_projects": [
    {"project_number": 20, "title": "still open", "status": "planned"},
    {"project_number": 21, "title": "done", "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "Mrefuse", "progress": {"status": "planned"}, "batches": [{"task_ids": [20]}]},
    {"id": "Mready", "progress": {"status": "active"}, "batches": [{"task_ids": [21]}]}
  ]
}'
read -r S_BEHIND A_BEHIND < <(write_fixture case1c "$STATE_BEHIND")
behind_singular="$(milestone_maturity_candidate "$S_BEHIND")"
behind_plural="$(milestone_maturity_candidates "$S_BEHIND" | tr '\n' ' ' | sed 's/ $//')"
milestone_maturity_evaluate "$S_BEHIND" "$A_BEHIND" "Mrefuse"
behind_refuse_verdict="$MILESTONE_MATURITY_VERDICT"
milestone_maturity_evaluate "$S_BEHIND" "$A_BEHIND" "Mready"
behind_ready_verdict="$MILESTONE_MATURITY_VERDICT"
if [ "$behind_singular" = "Mrefuse" ] && [ "$behind_plural" = "Mrefuse Mready" ] \
  && [ "$behind_refuse_verdict" = "refuse" ] && [ "$behind_ready_verdict" = "ready" ]; then
  pass "plural candidate resolver: a READY milestone behind a refusing one is reachable through the plural form and unreachable through the singular one"
else
  fail "plural candidate resolver: singular='$behind_singular' plural='$behind_plural' refuse_verdict='$behind_refuse_verdict' ready_verdict='$behind_ready_verdict'"
fi

# ─── Case group 2: milestone_not_found ─────────────────────────────────────────────────────────
info "=== Case group 2: milestone_not_found ==="

milestone_maturity_evaluate "$S1" "$A1" "Mnone"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_found" ]; then
  pass "evaluate: an id matching no entry refuses milestone_not_found"
else
  fail "evaluate: expected refuse/milestone_not_found, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE"
fi

milestone_maturity_evaluate "$TOP_WORKDIR/does-not-exist.json" "$A1" "M1"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_found" ] && [ -n "$MILESTONE_MATURITY_MESSAGE" ]; then
  pass "evaluate: a missing state file degrades to refuse/milestone_not_found with a named message, caller stays alive"
else
  fail "evaluate: expected a degraded refuse/milestone_not_found for a missing state file"
fi

# ─── Case group 3: no_declared_members (D1's vacuity guard) ────────────────────────────────────
info "=== Case group 3: no_declared_members ==="

STATE_3='{
  "roadmap_milestones": [
    {"id": "M_EMPTY", "progress": {"status": "closed"}, "batches": [{"task_ids": []}]}
  ]
}'
read -r S3 A3 < <(write_fixture case3 "$STATE_3")
milestone_maturity_evaluate "$S3" "$A3" "M_EMPTY"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "no_declared_members" ]; then
  pass "evaluate: an empty declared-member union refuses no_declared_members (vacuity guard holds even when closed)"
else
  fail "evaluate: expected refuse/no_declared_members, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE"
fi

# ─── Case group 3b: a wholly-pruned milestone (task_ids empty, every member in done_ids) is
# full authored membership, never no_declared_members -- the state-write.sh prune
# must not make a maximally-done milestone look vacuous. ───────────────────────────────────────
info "=== Case group 3b: done_ids counts toward declared membership ==="

STATE_3B='{
  "active_projects": [
    {"project_number": 40, "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "M_PRUNED", "progress": {"status": "active"},
     "batches": [{"task_ids": [], "done_ids": [40]}]}
  ]
}'
read -r S3B A3B < <(write_fixture case3b "$STATE_3B")
milestone_maturity_evaluate "$S3B" "$A3B" "M_PRUNED"
if [ "$MILESTONE_MATURITY_VERDICT" = "ready" ]; then
  pass "evaluate: a wholly-pruned milestone (all members in done_ids) is ready, never no_declared_members"
else
  fail "evaluate: expected ready, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# ─── Case group 4: member_partial_or_blocked ───────────────────────────────────────────────────
info "=== Case group 4: member_partial_or_blocked ==="

STATE_4='{
  "active_projects": [
    {"project_number": 20, "status": "partial"},
    {"project_number": 21, "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "M4", "progress": {"status": "active"}, "batches": [{"task_ids": [20, 21]}]}
  ]
}'
read -r S4 A4 < <(write_fixture case4 "$STATE_4")
milestone_maturity_evaluate "$S4" "$A4" "M4"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_partial_or_blocked" ] \
   && printf '%s' "$MILESTONE_MATURITY_MESSAGE" | grep -q "20"; then
  pass "evaluate: a partial member refuses member_partial_or_blocked, naming that member"
else
  fail "evaluate: expected refuse/member_partial_or_blocked naming member 20, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

STATE_4B='{
  "active_projects": [
    {"project_number": 22, "status": "blocked"}
  ],
  "roadmap_milestones": [
    {"id": "M4B", "progress": {"status": "active"}, "batches": [{"task_ids": [22]}]}
  ]
}'
read -r S4B A4B < <(write_fixture case4b "$STATE_4B")
milestone_maturity_evaluate "$S4B" "$A4B" "M4B"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_partial_or_blocked" ] \
   && printf '%s' "$MILESTONE_MATURITY_MESSAGE" | grep -q "22"; then
  pass "evaluate: a blocked member refuses member_partial_or_blocked, naming that member"
else
  fail "evaluate: expected refuse/member_partial_or_blocked naming member 22, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# ─── Case group 5: member_not_done, including the done-by-archive case ────────────────────────
info "=== Case group 5: member_not_done (including done-by-archive) ==="

STATE_5='{
  "active_projects": [
    {"project_number": 30, "status": "implementing"}
  ],
  "roadmap_milestones": [
    {"id": "M5", "progress": {"status": "active"}, "batches": [{"task_ids": [30]}]}
  ]
}'
read -r S5 A5 < <(write_fixture case5 "$STATE_5")
milestone_maturity_evaluate "$S5" "$A5" "M5"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_not_done" ] \
   && printf '%s' "$MILESTONE_MATURITY_MESSAGE" | grep -q "30"; then
  pass "evaluate: a non-terminal, non-partial/blocked member refuses member_not_done, naming that member"
else
  fail "evaluate: expected refuse/member_not_done naming member 30, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# Done-by-archive: a member absent from active_projects entirely but present in the archive's
# completed_projects -- the shared rule's second clause, and the exact case a fresh
# reimplementation would be likeliest to miss.
STATE_5B='{
  "active_projects": [],
  "roadmap_milestones": [
    {"id": "M5B", "progress": {"status": "active"}, "batches": [{"task_ids": [31]}]}
  ]
}'
ARCHIVE_5B='{"completed_projects": [{"project_number": 31, "status": "completed"}], "archived_projects": [], "abandoned_projects": []}'
read -r S5B A5B < <(write_fixture case5b "$STATE_5B" "$ARCHIVE_5B")
milestone_maturity_evaluate "$S5B" "$A5B" "M5B"
if [ "$MILESTONE_MATURITY_VERDICT" = "ready" ]; then
  pass "evaluate: a member absent from active_projects and done in the archive counts as done (ready)"
else
  fail "evaluate: expected ready for a done-by-archive-only member, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# ─── Case group 6: milestone_not_dispatched -- reached only when every member is done ─────────
info "=== Case group 6: milestone_not_dispatched ==="

STATE_6='{
  "active_projects": [
    {"project_number": 40, "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "M6", "progress": {"status": "planned"}, "batches": [{"task_ids": [40]}]}
  ]
}'
read -r S6 A6 < <(write_fixture case6 "$STATE_6")
milestone_maturity_evaluate "$S6" "$A6" "M6"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_dispatched" ]; then
  pass "evaluate: every member done but progress.status planned refuses milestone_not_dispatched"
else
  fail "evaluate: expected refuse/milestone_not_dispatched, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE"
fi

# Clause-ladder ordering: a planned milestone with an UNDONE member refuses member_not_done, not
# milestone_not_dispatched -- milestone_not_dispatched sits last in the ladder, not first. This
# is the record's own VERIFY BY shape: a milestone whose only declared member is itself, still
# planned, refuses naming the member rather than the weaker "not dispatched" fact.
STATE_6B='{
  "active_projects": [
    {"project_number": 41, "status": "not_started"}
  ],
  "roadmap_milestones": [
    {"id": "M6B", "progress": {"status": "planned"}, "batches": [{"task_ids": [41]}]}
  ]
}'
read -r S6B A6B < <(write_fixture case6b "$STATE_6B")
milestone_maturity_evaluate "$S6B" "$A6B" "M6B"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_not_done" ]; then
  pass "evaluate: clause ladder order -- a planned milestone with an undone member refuses member_not_done, not milestone_not_dispatched"
else
  fail "evaluate: expected member_not_done to win over milestone_not_dispatched, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE"
fi

# ─── Case group 7: the ready case ──────────────────────────────────────────────────────────────
info "=== Case group 7: ready ==="

STATE_7='{
  "active_projects": [
    {"project_number": 50, "status": "completed"},
    {"project_number": 51, "status": "abandoned"}
  ],
  "roadmap_milestones": [
    {"id": "M7", "progress": {"status": "active"}, "batches": [{"task_ids": [50, 51]}]}
  ]
}'
read -r S7 A7 < <(write_fixture case7 "$STATE_7")
milestone_maturity_evaluate "$S7" "$A7" "M7"
if [ "$MILESTONE_MATURITY_VERDICT" = "ready" ] && [ -z "$MILESTONE_MATURITY_CLAUSE" ] && [ -z "$MILESTONE_MATURITY_MESSAGE" ]; then
  pass "evaluate: every member terminal, dispatched (not planned) -> ready, clause and message both empty"
else
  fail "evaluate: expected ready with empty clause/message, got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# ─── Case group 8: safety under set -euo pipefail, missing/unparseable archive ─────────────────
info "=== Case group 8: safety and degradation ==="

(
  set -euo pipefail
  # shellcheck disable=SC1090
  source "$LIB_PATH"
  milestone_maturity_evaluate "$S7" "$TOP_WORKDIR/no-archive-here.json" "M7"
  [ "$MILESTONE_MATURITY_VERDICT" = "ready" ]
)
if [ $? -eq 0 ]; then
  pass "evaluate: a missing archive file is treated as empty and the caller survives set -euo pipefail"
else
  fail "evaluate: a missing archive file should not kill a caller under set -euo pipefail"
fi

printf 'not valid json{{{' > "$TOP_WORKDIR/bad.json"
(
  set -euo pipefail
  # shellcheck disable=SC1090
  source "$LIB_PATH"
  milestone_maturity_evaluate "$TOP_WORKDIR/bad.json" "$A7" "M7"
  [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_found" ]
)
if [ $? -eq 0 ]; then
  pass "evaluate: an unparseable state file degrades to refuse/milestone_not_found, caller survives set -euo pipefail"
else
  fail "evaluate: an unparseable state file should degrade gracefully, not kill the caller"
fi

# ─── Case group 9: milestone_maturity_member_file_scope -- the union helper ───────────────────
info "=== Case group 9: milestone_maturity_member_file_scope ==="

# Union across two batches of one milestone, each batch contributing a distinct member.
STATE_9='{
  "active_projects": [
    {"project_number": 60, "status": "completed", "file_scope": ["a.sh", "b.sh"]},
    {"project_number": 61, "status": "completed", "file_scope": ["c.sh"]}
  ],
  "roadmap_milestones": [
    {"id": "M9A", "progress": {"status": "active"},
     "batches": [{"task_ids": [60]}, {"task_ids": [61]}]}
  ]
}'
read -r S9 A9 < <(write_fixture case9 "$STATE_9")
fs9="$(milestone_maturity_member_file_scope "$S9" "$A9" "M9A" | tr '\n' ' ')"
if [ "$fs9" = "a.sh b.sh c.sh " ]; then
  pass "member_file_scope: unions file_scope across two batches' members, sorted"
else
  fail "member_file_scope: expected 'a.sh b.sh c.sh ', got '$fs9'"
fi

# A member already pruned into done_ids still contributes its file_scope to the
# union -- it is a declared member, not a vanished one.
STATE_9AA='{
  "active_projects": [
    {"project_number": 62, "status": "completed", "file_scope": ["d.sh"]},
    {"project_number": 63, "status": "implementing", "file_scope": ["e.sh"]}
  ],
  "roadmap_milestones": [
    {"id": "M9AA", "progress": {"status": "active"},
     "batches": [{"task_ids": [63], "done_ids": [62]}]}
  ]
}'
read -r S9AA A9AA < <(write_fixture case9aa "$STATE_9AA")
fs9aa="$(milestone_maturity_member_file_scope "$S9AA" "$A9AA" "M9AA" | tr '\n' ' ')"
if [ "$fs9aa" = "d.sh e.sh " ]; then
  pass "member_file_scope: a done_ids member still contributes its file_scope to the union"
else
  fail "member_file_scope: expected 'd.sh e.sh ', got '$fs9aa'"
fi

# Deduplication of a path declared by two members.
STATE_9B='{
  "active_projects": [
    {"project_number": 62, "status": "completed", "file_scope": ["shared.sh", "only62.sh"]},
    {"project_number": 63, "status": "completed", "file_scope": ["shared.sh"]}
  ],
  "roadmap_milestones": [
    {"id": "M9B", "progress": {"status": "active"}, "batches": [{"task_ids": [62, 63]}]}
  ]
}'
read -r S9B A9B < <(write_fixture case9b "$STATE_9B")
fs9b="$(milestone_maturity_member_file_scope "$S9B" "$A9B" "M9B" | tr '\n' ' ')"
if [ "$fs9b" = "only62.sh shared.sh " ]; then
  pass "member_file_scope: deduplicates a path declared by two members"
else
  fail "member_file_scope: expected deduped 'only62.sh shared.sh ', got '$fs9b'"
fi

# An archived member (absent from active_projects) still contributes its file_scope.
STATE_9C='{
  "active_projects": [],
  "roadmap_milestones": [
    {"id": "M9C", "progress": {"status": "active"}, "batches": [{"task_ids": [64]}]}
  ]
}'
ARCHIVE_9C='{"completed_projects": [{"project_number": 64, "status": "completed", "file_scope": ["archived.sh"]}], "archived_projects": [], "abandoned_projects": []}'
read -r S9C A9C < <(write_fixture case9c "$STATE_9C" "$ARCHIVE_9C")
fs9c="$(milestone_maturity_member_file_scope "$S9C" "$A9C" "M9C" | tr '\n' ' ')"
if [ "$fs9c" = "archived.sh " ]; then
  pass "member_file_scope: an archived member (absent from active_projects) contributes its file_scope"
else
  fail "member_file_scope: expected 'archived.sh ' from the archived member, got '$fs9c'"
fi

# A member with absent or empty file_scope contributes nothing (no error, no null entry).
STATE_9D='{
  "active_projects": [
    {"project_number": 65, "status": "completed"},
    {"project_number": 66, "status": "completed", "file_scope": []},
    {"project_number": 67, "status": "completed", "file_scope": ["d.sh"]}
  ],
  "roadmap_milestones": [
    {"id": "M9D", "progress": {"status": "active"}, "batches": [{"task_ids": [65, 66, 67]}]}
  ]
}'
read -r S9D A9D < <(write_fixture case9d "$STATE_9D")
fs9d="$(milestone_maturity_member_file_scope "$S9D" "$A9D" "M9D" | tr '\n' ' ')"
if [ "$fs9d" = "d.sh " ]; then
  pass "member_file_scope: a member with absent or empty file_scope contributes nothing"
else
  fail "member_file_scope: expected only 'd.sh ' from the one member with a non-empty file_scope, got '$fs9d'"
fi

# An unknown milestone id yields empty output and exit 0.
out9e="$(milestone_maturity_member_file_scope "$S9D" "$A9D" "M_UNKNOWN")"
rc9e=$?
if [ -z "$out9e" ] && [ "$rc9e" -eq 0 ]; then
  pass "member_file_scope: an unknown milestone id yields empty output and exit 0"
else
  fail "member_file_scope: expected empty output and exit 0 for an unknown milestone id, got '$out9e' (rc=$rc9e)"
fi

# A missing state file yields empty output and exit 0.
out9f="$(milestone_maturity_member_file_scope "$TOP_WORKDIR/does-not-exist.json" "$A9D" "M9D")"
rc9f=$?
if [ -z "$out9f" ] && [ "$rc9f" -eq 0 ]; then
  pass "member_file_scope: a missing state file yields empty output and exit 0"
else
  fail "member_file_scope: expected empty output and exit 0 for a missing state file, got '$out9f' (rc=$rc9f)"
fi

# ─── Case group 9g: rename-following via the two optional trailing commit arguments, using a ──
# real throwaway git repository -- new to this suite: every fixture above passes no repository
# at all, so a stray `R###` path can only be exercised against real git rename detection.
info "=== Case group 9g: rename-following (real git repo) ==="

RENAME_REPO="$(mktemp -d -p "$TOP_WORKDIR")"
git -C "$RENAME_REPO" init -q
git -C "$RENAME_REPO" config user.email "test@example.com"
git -C "$RENAME_REPO" config user.name "test"
mkdir -p "$RENAME_REPO/old"
echo x > "$RENAME_REPO/old/renamed.sh"
echo y > "$RENAME_REPO/old/other.sh"
git -C "$RENAME_REPO" add old/renamed.sh old/other.sh
git -C "$RENAME_REPO" commit -q -m target
TARGET_SHA="$(git -C "$RENAME_REPO" rev-parse HEAD)"

git -C "$RENAME_REPO" mv old/renamed.sh old/moved.sh
echo z >> "$RENAME_REPO/old/other.sh"
git -C "$RENAME_REPO" add -u
git -C "$RENAME_REPO" commit -q -m work
WORK_SHA="$(git -C "$RENAME_REPO" rev-parse HEAD)"

STATE_9G='{
  "active_projects": [
    {"project_number": 70, "status": "completed", "file_scope": ["old/renamed.sh", "old/other.sh"]}
  ],
  "roadmap_milestones": [
    {"id": "M9G", "progress": {"status": "active"}, "batches": [{"task_ids": [70]}]}
  ]
}'
read -r S9G A9G < <(write_fixture case9g "$STATE_9G")

# Three-argument call (trailing commits omitted) still emits the pre-rename OLD path -- the
# derivation is not consulted about renames at all unless both trailing arguments are given.
out9g_three="$(cd "$RENAME_REPO" && milestone_maturity_member_file_scope "$S9G" "$A9G" "M9G" | tr '\n' ' ')"
if [ "$out9g_three" = "old/other.sh old/renamed.sh " ]; then
  pass "member_file_scope: three-argument call emits the pre-rename OLD path unchanged"
else
  fail "member_file_scope: expected 'old/other.sh old/renamed.sh ', got '$out9g_three'"
fi

# Five-argument call resolves the declared pre-rename path through the live target->work_ref
# rename map to its current location.
out9g_five="$(cd "$RENAME_REPO" && milestone_maturity_member_file_scope "$S9G" "$A9G" "M9G" "$TARGET_SHA" "$WORK_SHA" | tr '\n' ' ')"
if [ "$out9g_five" = "old/moved.sh old/other.sh " ]; then
  pass "member_file_scope: five-argument call resolves a stale pre-rename declaration to its post-rename path"
else
  fail "member_file_scope: expected 'old/moved.sh old/other.sh ', got '$out9g_five'"
fi

# Negative case: an unresolvable commit argument degrades to the three-argument output.
out9g_bad_commit="$(cd "$RENAME_REPO" && milestone_maturity_member_file_scope "$S9G" "$A9G" "M9G" "deadbeef0000" "$WORK_SHA" | tr '\n' ' ')"
if [ "$out9g_bad_commit" = "$out9g_three" ]; then
  pass "member_file_scope: an unresolvable commit argument degrades to the three-argument output"
else
  fail "member_file_scope: expected degrade to '$out9g_three', got '$out9g_bad_commit'"
fi

# Negative case: a non-repository working directory degrades to the three-argument output.
out9g_non_repo="$(cd "$TOP_WORKDIR" && milestone_maturity_member_file_scope "$S9G" "$A9G" "M9G" "$TARGET_SHA" "$WORK_SHA" | tr '\n' ' ')"
if [ "$out9g_non_repo" = "$out9g_three" ]; then
  pass "member_file_scope: a non-repository working directory degrades to the three-argument output"
else
  fail "member_file_scope: expected degrade to '$out9g_three', got '$out9g_non_repo'"
fi

# ─── Case group 10: milestone_maturity_member_report -- the reporting-only sibling ────────────
info "=== Case group 10: milestone_maturity_member_report ==="

# Members resolvable from active_projects, in declared order, with their titles.
STATE_10A='{
  "active_projects": [
    {"project_number": 70, "status": "completed", "title": "Member Seventy"},
    {"project_number": 71, "status": "partial", "title": "Member Seventy-One"}
  ],
  "roadmap_milestones": [
    {"id": "M10A", "progress": {"status": "active"}, "batches": [{"task_ids": [70, 71]}]}
  ]
}'
read -r S10A A10A < <(write_fixture case10a "$STATE_10A")
rep10a="$(milestone_maturity_member_report "$S10A" "$A10A" "M10A")"
expected_10a="$(printf '70 status=completed title=Member Seventy\n71 status=partial title=Member Seventy-One')"
if [ "$rep10a" = "$expected_10a" ]; then
  pass "member_report: members resolvable from active_projects report status and title in declared order"
else
  fail "member_report: expected '$expected_10a', got '$rep10a'"
fi

# A done_ids member still appears in the report, in declared order alongside a
# task_ids survivor -- the report is over FULL membership, never only the runnable set.
STATE_10AA='{
  "active_projects": [
    {"project_number": 73, "status": "completed", "title": "Member Pruned"},
    {"project_number": 74, "status": "partial", "title": "Member Open"}
  ],
  "roadmap_milestones": [
    {"id": "M10AA", "progress": {"status": "active"},
     "batches": [{"task_ids": [74], "done_ids": [73]}]}
  ]
}'
read -r S10AA A10AA < <(write_fixture case10aa "$STATE_10AA")
rep10aa="$(milestone_maturity_member_report "$S10AA" "$A10AA" "M10AA")"
expected_10aa="$(printf '74 status=partial title=Member Open\n73 status=completed title=Member Pruned')"
if [ "$rep10aa" = "$expected_10aa" ]; then
  pass "member_report: a done_ids member still appears in the report alongside a task_ids survivor"
else
  fail "member_report: expected '$expected_10aa', got '$rep10aa'"
fi

# Members resolvable only from the archive: status reports "archived", title still resolves.
STATE_10B='{
  "active_projects": [],
  "roadmap_milestones": [
    {"id": "M10B", "progress": {"status": "active"}, "batches": [{"task_ids": [72]}]}
  ]
}'
ARCHIVE_10B='{"completed_projects": [{"project_number": 72, "title": "Archived Member"}], "archived_projects": [], "abandoned_projects": []}'
read -r S10B A10B < <(write_fixture case10b "$STATE_10B" "$ARCHIVE_10B")
rep10b="$(milestone_maturity_member_report "$S10B" "$A10B" "M10B")"
if [ "$rep10b" = "72 status=archived title=Archived Member" ]; then
  pass "member_report: a member absent from active_projects but present in the archive reports status=archived"
else
  fail "member_report: expected '72 status=archived title=Archived Member', got '$rep10b'"
fi

# Degrade path: no state file at all -- exit 0, empty output.
out10c="$(milestone_maturity_member_report "$TOP_WORKDIR/does-not-exist.json" "$A10B" "M10B")"
rc10c=$?
if [ -z "$out10c" ] && [ "$rc10c" -eq 0 ]; then
  pass "member_report: a missing state file yields empty output and exit 0"
else
  fail "member_report: expected empty output and exit 0 for a missing state file, got '$out10c' (rc=$rc10c)"
fi

# ─── Case group 11: predicate-unchanged regression -- evaluate's verdict/clause/message are ──
# ─── exactly what they are today, for all five refusal clauses plus ready ─────────────────────
info "=== Case group 11: predicate-unchanged regression (evaluate untouched by this report sibling) ==="

milestone_maturity_evaluate "$S1" "$A1" "Mnone"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_found" ] \
   && [ "$MILESTONE_MATURITY_MESSAGE" = "Refused: no roadmap_milestones entry has id 'Mnone'." ]; then
  pass "regression: milestone_not_found message is byte-identical to today's text"
else
  fail "regression: milestone_not_found message changed -- got '$MILESTONE_MATURITY_MESSAGE'"
fi

milestone_maturity_evaluate "$S3" "$A3" "M_EMPTY"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "no_declared_members" ] \
   && [ "$MILESTONE_MATURITY_MESSAGE" = "Refused: milestone 'M_EMPTY' has no declared members (its batches' task_ids union is empty)." ]; then
  pass "regression: no_declared_members message is byte-identical to today's text"
else
  fail "regression: no_declared_members message changed -- got '$MILESTONE_MATURITY_MESSAGE'"
fi

milestone_maturity_evaluate "$S4" "$A4" "M4"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_partial_or_blocked" ] \
   && [ "$MILESTONE_MATURITY_MESSAGE" = "Refused: milestone 'M4' member 20 is partial; finish or unblock it before this milestone is ready to cut." ]; then
  pass "regression: member_partial_or_blocked message is byte-identical to today's text"
else
  fail "regression: member_partial_or_blocked message changed -- got '$MILESTONE_MATURITY_MESSAGE'"
fi

milestone_maturity_evaluate "$S5" "$A5" "M5"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "member_not_done" ] \
   && [ "$MILESTONE_MATURITY_MESSAGE" = "Refused: milestone 'M5' member 30 is not done; finish it before this milestone is ready to cut." ]; then
  pass "regression: member_not_done message is byte-identical to today's text"
else
  fail "regression: member_not_done message changed -- got '$MILESTONE_MATURITY_MESSAGE'"
fi

milestone_maturity_evaluate "$S6" "$A6" "M6"
if [ "$MILESTONE_MATURITY_VERDICT" = "refuse" ] && [ "$MILESTONE_MATURITY_CLAUSE" = "milestone_not_dispatched" ] \
   && [ "$MILESTONE_MATURITY_MESSAGE" = "Refused: milestone 'M6' has not been dispatched (progress.status is 'planned'); dispatch it before it can be ready to cut." ]; then
  pass "regression: milestone_not_dispatched message is byte-identical to today's text"
else
  fail "regression: milestone_not_dispatched message changed -- got '$MILESTONE_MATURITY_MESSAGE'"
fi

milestone_maturity_evaluate "$S7" "$A7" "M7"
if [ "$MILESTONE_MATURITY_VERDICT" = "ready" ] && [ -z "$MILESTONE_MATURITY_CLAUSE" ] && [ -z "$MILESTONE_MATURITY_MESSAGE" ]; then
  pass "regression: ready still carries empty clause and message"
else
  fail "regression: ready verdict/clause/message changed -- got $MILESTONE_MATURITY_VERDICT/$MILESTONE_MATURITY_CLAUSE: $MILESTONE_MATURITY_MESSAGE"
fi

# ─── Case group 12: goal_maturity_candidate -- first OBJECT entry, bare strings filtered ──────
info "=== Case group 12: goal_maturity_candidate ==="

STATE_G1='{
  "primary_goals": [
    "GBARE",
    {"id": "G1"},
    {"id": "G2"}
  ]
}'
read -r SG1 _ < <(write_fixture caseg1 "$STATE_G1")
gcand="$(goal_maturity_candidate "$SG1")"
if [ "$gcand" = "G1" ]; then
  pass "goal_maturity_candidate: skips a bare-string entry and returns the first OBJECT entry"
else
  fail "goal_maturity_candidate: expected 'G1', got '$gcand'"
fi

gcand_missing="$(goal_maturity_candidate "$TOP_WORKDIR/does-not-exist.json")"
if [ -z "$gcand_missing" ]; then
  pass "goal_maturity_candidate: a missing state file prints nothing"
else
  fail "goal_maturity_candidate: expected empty output for a missing file, got '$gcand_missing'"
fi

STATE_G_BARE_ONLY='{"primary_goals": ["GBARE1", "GBARE2"]}'
read -r SG_BARE _ < <(write_fixture caseg1b "$STATE_G_BARE_ONLY")
gcand_bare="$(goal_maturity_candidate "$SG_BARE")"
if [ -z "$gcand_bare" ]; then
  pass "goal_maturity_candidate: every entry a bare string prints nothing (no object entry exists)"
else
  fail "goal_maturity_candidate: expected empty output when every entry is a bare string, got '$gcand_bare'"
fi

# ─── Case group 13: goal_maturity_evaluate -- the clause ladder, each verdict ──────────────────
info "=== Case group 13: goal_maturity_evaluate clause ladder ==="

# goal_not_found
STATE_G2='{"primary_goals": [{"id": "G2"}]}'
read -r SG2 AG2 < <(write_fixture caseg2 "$STATE_G2")
goal_maturity_evaluate "$SG2" "$AG2" "GNONE"
if [ "$GOAL_MATURITY_VERDICT" = "refuse" ] && [ "$GOAL_MATURITY_CLAUSE" = "goal_not_found" ]; then
  pass "goal_maturity_evaluate: an id matching no primary_goals entry refuses goal_not_found"
else
  fail "goal_maturity_evaluate: expected refuse/goal_not_found, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE"
fi

goal_maturity_evaluate "$TOP_WORKDIR/does-not-exist.json" "$AG2" "G2"
if [ "$GOAL_MATURITY_VERDICT" = "refuse" ] && [ "$GOAL_MATURITY_CLAUSE" = "goal_not_found" ] && [ -n "$GOAL_MATURITY_MESSAGE" ]; then
  pass "goal_maturity_evaluate: a missing state file degrades to refuse/goal_not_found with a named message"
else
  fail "goal_maturity_evaluate: expected a degraded refuse/goal_not_found for a missing state file"
fi

# no_declared_members (the vacuity guard: an empty or absent milestone_ids)
STATE_G3='{"primary_goals": [{"id": "G3"}]}'
read -r SG3 AG3 < <(write_fixture caseg3 "$STATE_G3")
goal_maturity_evaluate "$SG3" "$AG3" "G3"
if [ "$GOAL_MATURITY_VERDICT" = "refuse" ] && [ "$GOAL_MATURITY_CLAUSE" = "no_declared_members" ]; then
  pass "goal_maturity_evaluate: a goal with no milestone_ids refuses no_declared_members"
else
  fail "goal_maturity_evaluate: expected refuse/no_declared_members, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE"
fi

# milestone_id_unresolved -- a dangling milestone_ids entry, named in the message
STATE_G4='{
  "primary_goals": [{"id": "G4", "milestone_ids": ["MZZZ", "M80"]}],
  "roadmap_milestones": [
    {"id": "M80", "progress": {"status": "active"}, "batches": [{"task_ids": [80]}]}
  ],
  "active_projects": [{"project_number": 80, "status": "completed"}]
}'
read -r SG4 AG4 < <(write_fixture caseg4 "$STATE_G4")
goal_maturity_evaluate "$SG4" "$AG4" "G4"
if [ "$GOAL_MATURITY_VERDICT" = "refuse" ] && [ "$GOAL_MATURITY_CLAUSE" = "milestone_id_unresolved" ] \
   && printf '%s' "$GOAL_MATURITY_MESSAGE" | grep -q "MZZZ"; then
  pass "goal_maturity_evaluate: a dangling milestone_ids entry refuses milestone_id_unresolved, naming it"
else
  fail "goal_maturity_evaluate: expected refuse/milestone_id_unresolved naming MZZZ, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE: $GOAL_MATURITY_MESSAGE"
fi

# member_not_review_ready -- a declared member that is neither closed nor fully done
STATE_G5='{
  "primary_goals": [{"id": "G5", "milestone_ids": ["M90"]}],
  "roadmap_milestones": [
    {"id": "M90", "progress": {"status": "active"}, "batches": [{"task_ids": [90]}]}
  ],
  "active_projects": [{"project_number": 90, "status": "implementing"}]
}'
read -r SG5 AG5 < <(write_fixture caseg5 "$STATE_G5")
goal_maturity_evaluate "$SG5" "$AG5" "G5"
if [ "$GOAL_MATURITY_VERDICT" = "refuse" ] && [ "$GOAL_MATURITY_CLAUSE" = "member_not_review_ready" ] \
   && printf '%s' "$GOAL_MATURITY_MESSAGE" | grep -q "M90"; then
  pass "goal_maturity_evaluate: a not-review-ready member refuses member_not_review_ready, naming it"
else
  fail "goal_maturity_evaluate: expected refuse/member_not_review_ready naming M90, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE: $GOAL_MATURITY_MESSAGE"
fi

# ready -- every member either closed or fully done (the closed disjunct is load-bearing)
STATE_G6='{
  "primary_goals": [{"id": "G6", "milestone_ids": ["M91", "M92"]}],
  "roadmap_milestones": [
    {"id": "M91", "progress": {"status": "closed"}, "batches": []},
    {"id": "M92", "progress": {"status": "active"}, "batches": [{"task_ids": [92]}]}
  ],
  "active_projects": [{"project_number": 92, "status": "completed"}]
}'
read -r SG6 AG6 < <(write_fixture caseg6 "$STATE_G6")
goal_maturity_evaluate "$SG6" "$AG6" "G6"
if [ "$GOAL_MATURITY_VERDICT" = "ready" ] && [ -z "$GOAL_MATURITY_CLAUSE" ] && [ -z "$GOAL_MATURITY_MESSAGE" ]; then
  pass "goal_maturity_evaluate: a closed member plus a fully-done member -> ready, clause and message both empty"
else
  fail "goal_maturity_evaluate: expected ready with empty clause/message, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE: $GOAL_MATURITY_MESSAGE"
fi

# ready -- a milestone whose only batch is wholly pruned (task_ids empty, member in done_ids) is
# b=1, b_done=1, never a b=0 vacuous "closed" shape (the done_ids union).
STATE_G6B='{
  "primary_goals": [{"id": "G6B", "milestone_ids": ["M93"]}],
  "roadmap_milestones": [
    {"id": "M93", "progress": {"status": "active"}, "batches": [{"task_ids": [], "done_ids": [93]}]}
  ],
  "active_projects": [{"project_number": 93, "status": "completed"}]
}'
read -r SG6B AG6B < <(write_fixture caseg6b "$STATE_G6B")
goal_maturity_evaluate "$SG6B" "$AG6B" "G6B"
if [ "$GOAL_MATURITY_VERDICT" = "ready" ] && [ -z "$GOAL_MATURITY_CLAUSE" ] && [ -z "$GOAL_MATURITY_MESSAGE" ]; then
  pass "goal_maturity_evaluate: a wholly-pruned milestone (member in done_ids) counts toward b_done and is ready"
else
  fail "goal_maturity_evaluate: expected ready with empty clause/message, got $GOAL_MATURITY_VERDICT/$GOAL_MATURITY_CLAUSE: $GOAL_MATURITY_MESSAGE"
fi

# Safety under set -euo pipefail.
(
  set -euo pipefail
  # shellcheck disable=SC1090
  source "$LIB_PATH"
  goal_maturity_evaluate "$SG6" "$AG6" "G6"
  [ "$GOAL_MATURITY_VERDICT" = "ready" ]
)
if [ $? -eq 0 ]; then
  pass "goal_maturity_evaluate: caller survives set -euo pipefail"
else
  fail "goal_maturity_evaluate: should not kill a caller under set -euo pipefail"
fi

# ─── Case group 14: goal_maturity_member_groups -- the overlap-merge fixture (REQUIRED) ───────
info "=== Case group 14: goal_maturity_member_groups overlap-merge and disjoint counter-fixture ==="

# REQUIRED fixture: two member milestones whose member tasks' file_scope sets share exactly one
# path. No live goal exercises this case, so this fixture is synthetic by necessity. Asserts
# goal_maturity_member_groups returns ONE group (not two) whose paths are the union with the
# shared path appearing once.
STATE_G7='{
  "primary_goals": [{"id": "G7", "milestone_ids": ["MOV1", "MOV2"]}],
  "roadmap_milestones": [
    {"id": "MOV1", "progress": {"status": "active"}, "batches": [{"task_ids": [100]}]},
    {"id": "MOV2", "progress": {"status": "active"}, "batches": [{"task_ids": [101]}]}
  ],
  "active_projects": [
    {"project_number": 100, "status": "completed", "file_scope": ["shared/overlap.txt", "ov1/only.txt"]},
    {"project_number": 101, "status": "completed", "file_scope": ["shared/overlap.txt", "ov2/only.txt"]}
  ]
}'
read -r SG7 AG7 < <(write_fixture caseg7 "$STATE_G7")
groups_g7="$(goal_maturity_member_groups "$SG7" "$AG7" "G7")"
groups_g7_count="$(printf '%s\n' "$groups_g7" | sed '/^$/d' | wc -l | tr -d ' ')"
members_g7="$(printf '%s' "$groups_g7" | jq -r '.members | sort | join(",")')"
paths_g7="$(printf '%s' "$groups_g7" | jq -r '.paths | sort | join(",")')"
if [ "$groups_g7_count" = "1" ] && [ "$members_g7" = "MOV1,MOV2" ] \
   && [ "$paths_g7" = "ov1/only.txt,ov2/only.txt,shared/overlap.txt" ]; then
  pass "goal_maturity_member_groups: an overlapping shared path merges two members into ONE group, paths unioned with the shared path appearing once"
else
  fail "goal_maturity_member_groups: expected one merged group MOV1,MOV2 with paths ov1/only.txt,ov2/only.txt,shared/overlap.txt -- got $groups_g7_count group(s): $groups_g7"
fi

# Disjoint-scope counter-fixture: two members with no path overlap stay in TWO separate groups,
# so the merge fixture above cannot pass by a function that merges unconditionally.
STATE_G8='{
  "primary_goals": [{"id": "G8", "milestone_ids": ["MDJ1", "MDJ2"]}],
  "roadmap_milestones": [
    {"id": "MDJ1", "progress": {"status": "active"}, "batches": [{"task_ids": [110]}]},
    {"id": "MDJ2", "progress": {"status": "active"}, "batches": [{"task_ids": [111]}]}
  ],
  "active_projects": [
    {"project_number": 110, "status": "completed", "file_scope": ["dj1/only.txt"]},
    {"project_number": 111, "status": "completed", "file_scope": ["dj2/only.txt"]}
  ]
}'
read -r SG8 AG8 < <(write_fixture caseg8 "$STATE_G8")
groups_g8="$(goal_maturity_member_groups "$SG8" "$AG8" "G8")"
groups_g8_count="$(printf '%s\n' "$groups_g8" | sed '/^$/d' | wc -l | tr -d ' ')"
if [ "$groups_g8_count" = "2" ]; then
  pass "goal_maturity_member_groups: disjoint-scope members stay in TWO separate groups (counter-fixture)"
else
  fail "goal_maturity_member_groups: expected 2 groups for disjoint scopes, got $groups_g8_count: $groups_g8"
fi

# Stack order: groups are ordered by each group's lowest member's declared milestone_ids
# position. Three members, declared order M_A, M_B, M_C; M_B and M_C overlap (merge), M_A is
# disjoint -- expect group order [M_A], [M_B, M_C] (M_A's group first, since M_A is position 0).
STATE_G9='{
  "primary_goals": [{"id": "G9", "milestone_ids": ["MOA", "MOB", "MOC"]}],
  "roadmap_milestones": [
    {"id": "MOA", "progress": {"status": "active"}, "batches": [{"task_ids": [120]}]},
    {"id": "MOB", "progress": {"status": "active"}, "batches": [{"task_ids": [121]}]},
    {"id": "MOC", "progress": {"status": "active"}, "batches": [{"task_ids": [122]}]}
  ],
  "active_projects": [
    {"project_number": 120, "status": "completed", "file_scope": ["a/only.txt"]},
    {"project_number": 121, "status": "completed", "file_scope": ["shared/x.txt"]},
    {"project_number": 122, "status": "completed", "file_scope": ["shared/x.txt"]}
  ]
}'
read -r SG9 AG9 < <(write_fixture caseg9 "$STATE_G9")
groups_g9_members="$(goal_maturity_member_groups "$SG9" "$AG9" "G9" | jq -r '.members | join(",")')"
expected_g9="$(printf 'MOA\nMOB,MOC')"
if [ "$groups_g9_members" = "$expected_g9" ]; then
  pass "goal_maturity_member_groups: groups are ordered by each group's lowest member's declared position"
else
  fail "goal_maturity_member_groups: expected group order 'MOA' then 'MOB,MOC', got: $groups_g9_members"
fi

# Degrade path: a goal with no declared milestone_ids yields empty output and exit 0.
STATE_G10='{"primary_goals": [{"id": "G10"}]}'
read -r SG10 AG10 < <(write_fixture caseg10 "$STATE_G10")
out_g10="$(goal_maturity_member_groups "$SG10" "$AG10" "G10")"
rc_g10=$?
if [ -z "$out_g10" ] && [ "$rc_g10" -eq 0 ]; then
  pass "goal_maturity_member_groups: a goal with no declared milestone_ids yields empty output and exit 0"
else
  fail "goal_maturity_member_groups: expected empty output and exit 0, got '$out_g10' (rc=$rc_g10)"
fi

# Degrade path: an unknown goal id yields empty output and exit 0.
out_g11="$(goal_maturity_member_groups "$SG10" "$AG10" "G_UNKNOWN")"
rc_g11=$?
if [ -z "$out_g11" ] && [ "$rc_g11" -eq 0 ]; then
  pass "goal_maturity_member_groups: an unknown goal id yields empty output and exit 0"
else
  fail "goal_maturity_member_groups: expected empty output and exit 0 for an unknown goal id, got '$out_g11' (rc=$rc_g11)"
fi

# ─── Case group 11 (specs/931): milestone_landed_on_line / milestone_landed_on_every_line ─────
info "=== Case group 11: per-line landing predicates ==="

# A two-line declaration (dev, release) lives in its own fixture directory's
# .claude-extensions.json, since milestone_landed_on_line's compatibility branch resolves
# batch_admission_landing_lines against the invoking process's CWD (the same CWD-relative
# convention every repo-level-declaration reader in this codebase already follows).
# batch_admission_landing_lines itself is sourced explicitly here (rather than relying on
# milestone_landed_on_line's own lazy, call-time `source` of batch-admission-lib.sh) because
# every call below runs inside a `(cd ... && ...)` parenthesized subshell: a `source` taken
# INSIDE such a subshell evaporates with it, so the function must already exist in THIS shell
# before this test calls it directly (DECLARED_11 below).
# shellcheck source=../lib/batch-admission-lib.sh disable=SC1091
source "$SRC_SCRIPTS_DIR/lib/batch-admission-lib.sh"
LL11_DIR="$(mktemp -d -p "$TOP_WORKDIR")"
cat > "$LL11_DIR/.claude-extensions.json" <<'EOF'
{"landing_lines":[{"id":"dev","remote":"origin","branch":"dev","mode":"squash"},{"id":"release","remote":"origin","branch":"release-1.2","mode":"pr"}]}
EOF

STATE_11='{
  "roadmap_milestones": [
    {"id": "M11a", "landed": [{"line": "dev", "target": "origin/dev", "series": "s1", "at": "2026-12-26"}]},
    {"id": "M11b", "landed": [
      {"line": "dev", "target": "origin/dev", "series": "s1", "at": "2026-12-26"},
      {"line": "release", "target": "origin/release-1.2", "series": "s2", "at": "2026-12-26"}
    ]},
    {"id": "M11c", "review": {"state": "merged"}},
    {"id": "M11d"}
  ]
}'
read -r S11 _ < <(write_fixture "11" "$STATE_11")

# A milestone landed on one of two declared lines: on_line true for that line, false for the
# other -- the omission AND offering halves of the same DONE WHEN pair, both asserted here.
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11a dev); then
  pass "milestone_landed_on_line: M11a (landed on dev only) reads true for dev"
else
  fail "milestone_landed_on_line: M11a reads true for dev"
fi
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11a release); then
  fail "milestone_landed_on_line: M11a reads true for release (should be false -- still offered for a release cut)"
else
  pass "milestone_landed_on_line: M11a (landed on dev only) reads false for release, so it is still offered for a release cut"
fi

# A milestone landed on BOTH declared lines reads true for each individually, and
# milestone_landed_on_every_line reads true for the pair.
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11b dev) \
  && (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11b release); then
  pass "milestone_landed_on_line: M11b (landed on both) reads true for dev and for release"
else
  fail "milestone_landed_on_line: M11b reads true for dev and for release"
fi
DECLARED_11="$(cd "$LL11_DIR" && batch_admission_landing_lines .)"
v_11b="$(milestone_landed_on_every_line "$S11" /dev/null M11b "$DECLARED_11")"
if [ "$v_11b" = "true" ]; then
  pass "milestone_landed_on_every_line: M11b (landed on both declared lines) reads true"
else
  fail "milestone_landed_on_every_line: M11b expected true, got '$v_11b'"
fi
v_11a="$(milestone_landed_on_every_line "$S11" /dev/null M11a "$DECLARED_11")"
if [ "$v_11a" = "false" ]; then
  pass "milestone_landed_on_every_line: M11a (landed on only one of two declared lines) reads false"
else
  fail "milestone_landed_on_every_line: M11a expected false, got '$v_11a'"
fi

# Legacy compatibility: review.state == "merged", no landed[] at all -- reads as landed on the
# FIRST declared line only (dev), never on the second (release).
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11c dev); then
  pass "milestone_landed_on_line: a legacy review.state==merged milestone with no landed[] reads true for the FIRST declared line"
else
  fail "milestone_landed_on_line: legacy-merged M11c expected true for dev (the first declared line)"
fi
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11c release); then
  fail "milestone_landed_on_line: legacy-merged M11c reads true for release (should be false -- only the first declared line gets the compatibility read)"
else
  pass "milestone_landed_on_line: a legacy review.state==merged milestone reads false for every OTHER declared line"
fi

# A milestone with neither landed[] nor review.state=="merged" reads false for every line --
# no compatibility fallback applies.
if (cd "$LL11_DIR" && milestone_landed_on_line "$S11" M11d dev); then
  fail "milestone_landed_on_line: M11d (no landed[], no merged review) should read false"
else
  pass "milestone_landed_on_line: M11d (no landed[], no merged review) reads false, no compatibility fallback"
fi

# The no-declaration skipped verdict: distinct from both true and false, asserted by exact
# string equality (never truthy/falsy coercion) so a caller's three-way branch is exercised.
v_skip_empty="$(milestone_landed_on_every_line "$S11" /dev/null M11b "[]")"
v_skip_null="$(milestone_landed_on_every_line "$S11" /dev/null M11b "")"
if [ "$v_skip_empty" = "skipped" ] && [ "$v_skip_null" = "skipped" ] \
  && [ "$v_skip_empty" != "true" ] && [ "$v_skip_empty" != "false" ]; then
  pass "milestone_landed_on_every_line: an empty or absent declared-lines set reads 'skipped', distinct from both 'true' and 'false'"
else
  fail "milestone_landed_on_every_line: skipped verdict expected -- empty='$v_skip_empty' null='$v_skip_null'"
fi

echo
echo "========================================"
echo "test-milestone-maturity-lib.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
