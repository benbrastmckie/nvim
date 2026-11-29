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

pass() { common_test_pass "$1"; PASSED=$((PASSED + 1)); }
fail() { common_test_fail "$1"; FAILED=$((FAILED + 1)); }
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
