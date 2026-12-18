#!/usr/bin/env bash
# test-pending-decision-lib.sh - Fixture-driven regression suite for
# scripts/lib/pending-decision-lib.sh's task_owes_pending_decision() predicate, which answers
# "does this task owe the operator a blocking decision right now?" from a task directory's
# .return-meta.json and .decisions.json.
#
# Structural model: test-task-readiness-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail, a mktemp -d workdir with a trap EXIT cleanup). The subject
# is resolved SOURCE-STORE ONLY (never deploy-tree-first): a freshly-added library may not yet
# exist in a stale deployed tree, and resolving the deployed copy first would silently test a
# file this suite's own change did not touch.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found, or REPO_ROOT unresolvable).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "pending-decision-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/pending-decision-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/pending-decision-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

SPECS="$WORKDIR/specs"
mkdir -p "$SPECS"

QUESTION="Should the renderer print a command for a batch whose sole open member is held?"

# ── make_task <dirname> -- creates an empty task directory and prints its path ───────────────
make_task() {
  local d="$SPECS/$1"
  mkdir -p "$d"
  printf '%s\n' "$d"
}

# =====================================================================
# Fixture (a): a blocking user_decision with nothing answering it -- a decision IS owed.
# =====================================================================
A="$(make_task 801_blocking_unanswered)"
cat > "$A/.return-meta.json" <<EOF
{
  "status": "partial",
  "user_decision": {
    "question": "$QUESTION",
    "options": ["print it", "suppress it"],
    "recommended": "suppress it",
    "blocking": true
  }
}
EOF
if task_owes_pending_decision "$A"; then
  common_test_pass "fixture (a): a blocking user_decision with no answering entry owes a decision"
else
  common_test_fail "fixture (a): expected an unanswered blocking user_decision to owe a decision"
fi
if [ "$(pending_decision_question "$A")" = "$QUESTION" ]; then
  common_test_pass "fixture (a): pending_decision_question() prints the pending question text"
else
  common_test_fail "fixture (a): pending_decision_question() prints the pending question text" \
    "  got: $(pending_decision_question "$A")"
fi

# =====================================================================
# Fixture (b): the same blocking decision, answered in .decisions.json -- no longer owed.
# =====================================================================
B="$(make_task 802_blocking_answered)"
cp "$A/.return-meta.json" "$B/.return-meta.json"
cat > "$B/.decisions.json" <<EOF
[
  {
    "question": "$QUESTION",
    "answer": "suppress it",
    "cycle": 3,
    "timestamp": "2026-12-17T12:00:00Z"
  }
]
EOF
if ! task_owes_pending_decision "$B"; then
  common_test_pass "fixture (b): a blocking user_decision answered in .decisions.json is no longer owed"
else
  common_test_fail "fixture (b): expected an answered blocking decision to be NOT owed"
fi
if [ -z "$(pending_decision_question "$B")" ]; then
  common_test_pass "fixture (b): pending_decision_question() prints nothing for an answered decision"
else
  common_test_fail "fixture (b): pending_decision_question() prints nothing for an answered decision" \
    "  got: $(pending_decision_question "$B")"
fi

# =====================================================================
# Fixture (b2): a .decisions.json entry answering a DIFFERENT question does not discharge this
# one -- the match is on the question text, not on the file's mere existence.
# =====================================================================
B2="$(make_task 803_answered_other_question)"
cp "$A/.return-meta.json" "$B2/.return-meta.json"
cat > "$B2/.decisions.json" <<'EOF'
[
  {
    "question": "An entirely unrelated question from an earlier cycle",
    "answer": "yes",
    "cycle": 1,
    "timestamp": "2026-12-16T12:00:00Z"
  }
]
EOF
if task_owes_pending_decision "$B2"; then
  common_test_pass "fixture (b2): an entry answering a different question does not discharge the pending one"
else
  common_test_fail "fixture (b2): expected a decision answered only for another question to still be owed"
fi

# =====================================================================
# Fixture (b3): a matching entry with an EMPTY answer does not discharge the question -- the
# entry records that it was asked, not that it was answered.
# =====================================================================
B3="$(make_task 804_empty_answer)"
cp "$A/.return-meta.json" "$B3/.return-meta.json"
cat > "$B3/.decisions.json" <<EOF
[
  { "question": "$QUESTION", "answer": "", "cycle": 2 }
]
EOF
if task_owes_pending_decision "$B3"; then
  common_test_pass "fixture (b3): a matching entry with an empty answer does not discharge the question"
else
  common_test_fail "fixture (b3): expected an empty-answer entry to leave the decision owed"
fi

# =====================================================================
# Fixture (c): user_decision present with blocking:false -- not owed. A non-blocking decision
# is a relayed preference, not a gate on dispatch.
# =====================================================================
C="$(make_task 805_non_blocking)"
cat > "$C/.return-meta.json" <<EOF
{
  "status": "implemented",
  "user_decision": {
    "question": "$QUESTION",
    "blocking": false
  }
}
EOF
if ! task_owes_pending_decision "$C"; then
  common_test_pass "fixture (c): a user_decision with blocking:false does not owe a decision"
else
  common_test_fail "fixture (c): expected blocking:false to be NOT owed"
fi

# =====================================================================
# Fixture (c2): .return-meta.json present but carrying no user_decision at all -- not owed.
# =====================================================================
C2="$(make_task 806_no_user_decision)"
cat > "$C2/.return-meta.json" <<'EOF'
{ "status": "implemented", "artifacts": [] }
EOF
if ! task_owes_pending_decision "$C2"; then
  common_test_pass "fixture (c2): a return-meta with no user_decision field does not owe a decision"
else
  common_test_fail "fixture (c2): expected a return-meta with no user_decision to be NOT owed"
fi

# =====================================================================
# Fixture (d): .return-meta.json absent entirely -- not owed, and no error.
# =====================================================================
D="$(make_task 807_no_return_meta)"
if ! task_owes_pending_decision "$D"; then
  common_test_pass "fixture (d): an absent .return-meta.json does not owe a decision"
else
  common_test_fail "fixture (d): expected an absent .return-meta.json to be NOT owed"
fi

# =====================================================================
# Fixture (d2): the task directory itself absent -- not owed, and no error.
# =====================================================================
if ! task_owes_pending_decision "$SPECS/808_does_not_exist"; then
  common_test_pass "fixture (d2): an absent task directory does not owe a decision"
else
  common_test_fail "fixture (d2): expected an absent task directory to be NOT owed"
fi
if ! task_owes_pending_decision ""; then
  common_test_pass "fixture (d2): an empty task-directory argument does not owe a decision"
else
  common_test_fail "fixture (d2): expected an empty argument to be NOT owed"
fi

# =====================================================================
# Fixture (e): malformed JSON in .return-meta.json -- false, with no error on stderr and no
# non-zero process exit. A task directory mid-write must never fail a consuming renderer.
# =====================================================================
E="$(make_task 809_malformed_meta)"
printf '%s\n' '{ "user_decision": { "blocking": true, ' > "$E/.return-meta.json"
E_ERR="$(task_owes_pending_decision "$E" 2>&1 >/dev/null)"
E_RC=0
task_owes_pending_decision "$E" >/dev/null 2>&1 || E_RC=$?
if [ "$E_RC" = "1" ]; then
  common_test_pass "fixture (e): malformed .return-meta.json reads false, never an error exit"
else
  common_test_fail "fixture (e): malformed .return-meta.json reads false" "  got rc: $E_RC"
fi
if [ -z "$E_ERR" ]; then
  common_test_pass "fixture (e): malformed .return-meta.json writes nothing to stderr"
else
  common_test_fail "fixture (e): malformed .return-meta.json writes nothing to stderr" "  got: $E_ERR"
fi

# =====================================================================
# Fixture (e2): malformed JSON in .decisions.json, with a valid blocking decision in the
# return-meta -- the decision is still owed (an unreadable answer file answers nothing), and
# nothing is written to stderr.
# =====================================================================
E2="$(make_task 810_malformed_decisions)"
cp "$A/.return-meta.json" "$E2/.return-meta.json"
printf '%s\n' '[ { "question": ' > "$E2/.decisions.json"
E2_ERR="$(task_owes_pending_decision "$E2" 2>&1 >/dev/null)"
if task_owes_pending_decision "$E2" && [ -z "$E2_ERR" ]; then
  common_test_pass "fixture (e2): a malformed .decisions.json leaves the decision owed, silently"
else
  common_test_fail "fixture (e2): expected a malformed .decisions.json to leave the decision owed, silently" \
    "  stderr: $E2_ERR"
fi

# =====================================================================
# Fixture (f): a handoff-only mirror with no .return-meta.json -- NOT owed. The
# .orchestrator-handoff.json mirror is deliberately never read: it is written by a different
# writer on a different schedule and was measured to disagree with the return-meta.
# =====================================================================
F="$(make_task 811_handoff_mirror_only)"
cat > "$F/.orchestrator-handoff.json" <<EOF
{
  "task_number": 811,
  "status": "partial",
  "user_decision": { "question": "$QUESTION", "blocking": true }
}
EOF
if ! task_owes_pending_decision "$F"; then
  common_test_pass "fixture (f): a handoff-only mirror with no return-meta does not owe a decision"
else
  common_test_fail "fixture (f): expected the handoff mirror to be ignored entirely"
fi

# =====================================================================
# Fixture (g): pending_decision_dir_for_task() resolves a task NUMBER to its directory under a
# specs root, zero-padding the number, and prints nothing for a number with no directory.
# =====================================================================
if [ "$(pending_decision_dir_for_task 801 "$SPECS")" = "$A" ]; then
  common_test_pass "fixture (g): pending_decision_dir_for_task() resolves a task number to its directory"
else
  common_test_fail "fixture (g): pending_decision_dir_for_task() resolves a task number to its directory" \
    "  got: $(pending_decision_dir_for_task 801 "$SPECS")"
fi
mkdir -p "$SPECS/012_padded_slug"
if [ "$(pending_decision_dir_for_task 12 "$SPECS")" = "$SPECS/012_padded_slug" ]; then
  common_test_pass "fixture (g): an unpadded task number resolves against the zero-padded directory name"
else
  common_test_fail "fixture (g): an unpadded task number resolves against the zero-padded directory name" \
    "  got: $(pending_decision_dir_for_task 12 "$SPECS")"
fi
if [ -z "$(pending_decision_dir_for_task 777 "$SPECS")" ]; then
  common_test_pass "fixture (g): a task number with no directory resolves to nothing"
else
  common_test_fail "fixture (g): a task number with no directory resolves to nothing" \
    "  got: $(pending_decision_dir_for_task 777 "$SPECS")"
fi
if [ -z "$(pending_decision_dir_for_task 801 "$WORKDIR/no_such_specs_root")" ]; then
  common_test_pass "fixture (g): an absent specs root resolves to nothing, without an error"
else
  common_test_fail "fixture (g): an absent specs root resolves to nothing"
fi

# =====================================================================
# Fixture (h): sourcing this library leaks no internal state into the calling shell -- every
# `_pdl_`-prefixed name is unset before each function returns.
# =====================================================================
task_owes_pending_decision "$A" >/dev/null 2>&1
leaked="$(set | grep -c '^_pdl_' || true)"
if [ "$leaked" = "0" ]; then
  common_test_pass "fixture (h): no _pdl_-prefixed internal name leaks into the calling shell"
else
  common_test_fail "fixture (h): no _pdl_-prefixed internal name leaks into the calling shell" \
    "  leaked names: $(set | grep '^_pdl_' | cut -d= -f1 | tr '\n' ' ')"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
