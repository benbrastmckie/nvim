#!/usr/bin/env bash
# test-scribe-prose-patterns.sh - Dedicated fixture-driven suite for the shared library in
# lib/scribe-prose-patterns.sh: one case per BLOCKING rule (a refusal case and an acceptance
# case each), one case per ADVISORY rule (asserting exit 0 while still printing a finding), and
# the absent/malformed attribution-pair acceptance/refusal split context/contracts/
# scribe-prose.md's §1 requires. Neither consumer (git-commit-scoped.sh's message-content step,
# hooks/guard-commit-citations.sh's bare-git-commit bypass coverage) is exercised here -- this
# suite pins the library's own per-rule behavior in isolation, mirroring
# test-task-reference-patterns-lib.sh and test-record-version-patterns.sh's house style for the
# sibling diff-content libraries.
#
# Follows context/standards/shell-script-testing.md's common_test_pass()/common_test_fail() +
# PASSED/FAILED counters + exit-code convention. Every case below captures a function's output
# and exit code as TWO separate statements (`out=$(...)`, then `rc=$?`) before branching on
# `rc` -- never `if out=$(...); rc=$?; then`, which tests the trailing assignment's own
# (always-zero) exit status, not the command substitution's.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# shared library not found, or it fails to source cleanly).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
LIB_SRC="$SCRIPT_DIR/../lib/scribe-prose-patterns.sh"

PASSED=0
FAILED=0

if [[ ! -f "$LIB_SRC" ]]; then
  echo "ERROR: expected shared library at $LIB_SRC" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$LIB_SRC" || { echo "ERROR: failed to source $LIB_SRC" >&2; exit 2; }

# =====================================================================
# BLOCKING rule 1: subject-shape -- refusal case
# =====================================================================
out="$(scribe_check_subject_shape "update random stuff" 2>&1)"
rc=$?
if [[ "$rc" -eq 1 && "$out" == BLOCKING:\ subject-shape:* ]]; then
  common_test_pass "subject-shape refusal: non-conforming subject refused with a named BLOCKING: subject-shape reason"
else
  common_test_fail "subject-shape refusal: wrong rc ($rc) or missing named reason: $out"
fi

# =====================================================================
# BLOCKING rule 1: subject-shape -- acceptance cases (task-scoped and all 7 system-op prefixes)
# =====================================================================
# task-ref-ok category 6: every literal digit below is a parser test fixture for the
# subject-shape detector itself, asserting the regex triggers on a specific literal string; a
# placeholder would not match [0-9]+ and would silently disable the assertion.
accept_subjects=(
  "task 927: create implementation plan"                                   # task-ref-ok category 6
  "task 927 phase 3: pattern library and its own test suite"               # task-ref-ok category 6
  "task 927 phase 3.2: named reason strings"                               # task-ref-ok category 6
  "task 848,849: create verify-touched nix mapping and orphaned-command prune" # task-ref-ok category 6
  "task 639-642: migrate mis-sited agent-system records"                   # task-ref-ok category 6
  "task OC_194: complete implementation"                                   # task-ref-ok category 6
  "todo: archive 5 completed tasks"
  "errors: create fix plan for 3 errors (task 12)"                         # task-ref-ok category 6
  "review: scribe prose contract"
  "sync: reconcile TODO.md and state.json"
  "slice: write plan abc123"
  "meta: register metrics-lock as the 22nd ephemeral runtime-file class member"
  "orchestrate conclusion: channel (a) direct fixes"
)
accept_ok=1
for subj in "${accept_subjects[@]}"; do
  if ! scribe_check_subject_shape "$subj" >/dev/null 2>&1; then
    accept_ok=0
    common_test_fail "subject-shape acceptance: conforming subject wrongly refused: $subj"
  fi
done
if [[ "$accept_ok" -eq 1 ]]; then
  common_test_pass "subject-shape acceptance: all 13 conforming task-scoped/system-operation subjects accepted"
fi

# =====================================================================
# BLOCKING rule 2: subject-length -- refusal case (over the 500-char bound)
# =====================================================================
over_subject="task 1: $(printf 'x%.0s' $(seq 1 600))"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_subject_length "$over_subject" 2>&1)"
rc=$?
if [[ "$rc" -eq 1 && "$out" == BLOCKING:\ subject-length:* ]]; then
  common_test_pass "subject-length refusal: oversized subject refused with a named BLOCKING: subject-length reason"
else
  common_test_fail "subject-length refusal: wrong rc ($rc) or missing named reason: $out"
fi

# =====================================================================
# BLOCKING rule 2: subject-length -- acceptance case (at the measured historical max, 412 chars)
# =====================================================================
at_max_subject="task 1: $(printf 'x%.0s' $(seq 1 405))"  # task-ref-ok category 6: parser test fixture citation
if scribe_check_subject_length "$at_max_subject" >/dev/null 2>&1; then
  common_test_pass "subject-length acceptance: a 412-char subject (the measured historical max) is accepted"
else
  common_test_fail "subject-length acceptance: a 412-char subject was wrongly refused"
fi

# =====================================================================
# BLOCKING rule 3: session-trailer -- refusal case (present but empty/whitespace-only value)
# =====================================================================
malformed_session_msg="$(printf 'task 1: create thing\n\nSession:   ')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_session_trailer "$malformed_session_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 1 && "$out" == BLOCKING:\ session-trailer:* ]]; then
  common_test_pass "session-trailer refusal: malformed (empty-value) Session: trailer refused with a named BLOCKING: session-trailer reason"
else
  common_test_fail "session-trailer refusal: wrong rc ($rc) or missing named reason: $out"
fi

# =====================================================================
# BLOCKING rule 3: session-trailer -- acceptance case (well-formed canonical value)
# =====================================================================
wellformed_session_msg="$(printf 'task 1: create thing\n\nSession: sess_1798215782_b0f919')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_session_trailer "$wellformed_session_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && -z "$out" ]]; then
  common_test_pass "session-trailer acceptance: well-formed canonical Session: trailer accepted silently (rc=0, no finding)"
else
  common_test_fail "session-trailer acceptance: well-formed trailer wrongly refused or printed a finding (rc=$rc): $out"
fi

# =====================================================================
# ADVISORY rule 1: session-trailer absence -- never refused, always prints a named ADVISORY
# finding, and never affects the exit code (DONE WHEN requirement: ADVISORY rules return 0)
# =====================================================================
absent_session_msg="meta: fix a thing"
out="$(scribe_check_session_trailer "$absent_session_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && "$out" == ADVISORY:\ session-trailer:* ]]; then
  common_test_pass "session-trailer ADVISORY: absent Session: trailer prints a named ADVISORY finding and returns exit 0"
else
  common_test_fail "session-trailer ADVISORY: wrong output (rc=$rc): $out"
fi

# =====================================================================
# ADVISORY rule 2: session-trailer non-canonical value shape -- accepted (rc=0), ADVISORY only
# =====================================================================
noncanonical_session_msg="$(printf 'task 1: create thing\n\nSession: sess_slice_gate_ordering')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_session_trailer "$noncanonical_session_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && "$out" == ADVISORY:\ session-trailer:* ]]; then
  common_test_pass "session-trailer ADVISORY: non-canonical (but non-empty) Session: value accepted (rc=0) with a named ADVISORY finding -- a real historical shape, never refused"
else
  common_test_fail "session-trailer ADVISORY (non-canonical): wrong output (rc=$rc): $out"
fi

# =====================================================================
# BLOCKING rule 4: attribution-trailer -- refusal case (malformed Co-Authored-By)
# =====================================================================
malformed_co_msg="$(printf 'sync: reconcile TODO.md and state.json\n\nCo-Authored-By: NotAnEmail\nSession: sess_1_a')"
out="$(scribe_check_attribution_trailers "$malformed_co_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 1 ]] && printf '%s' "$out" | grep -q '^BLOCKING: attribution-trailer:.*Co-Authored-By'; then
  common_test_pass "attribution-trailer refusal: malformed Co-Authored-By: line refused with a named BLOCKING: attribution-trailer reason"
else
  common_test_fail "attribution-trailer refusal (Co-Authored-By): wrong rc ($rc) or missing named reason: $out"
fi

# =====================================================================
# BLOCKING rule 4: attribution-trailer -- refusal case (malformed Claude-Session)
# =====================================================================
malformed_cs_msg="$(printf 'sync: reconcile TODO.md and state.json\n\nClaude-Session: not-a-url\nSession: sess_1_a')"
out="$(scribe_check_attribution_trailers "$malformed_cs_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 1 ]] && printf '%s' "$out" | grep -q '^BLOCKING: attribution-trailer:.*Claude-Session'; then
  common_test_pass "attribution-trailer refusal: malformed Claude-Session: line refused with a named BLOCKING: attribution-trailer reason"
else
  common_test_fail "attribution-trailer refusal (Claude-Session): wrong rc ($rc) or missing named reason: $out"
fi

# =====================================================================
# BLOCKING rule 4 / acceptance: well-formed pair accepted silently
# =====================================================================
wellformed_pair_msg="$(printf 'task 1: create thing\n\nCo-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01ABC123\n\nSession: sess_1_a')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_attribution_trailers "$wellformed_pair_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && -z "$out" ]]; then
  common_test_pass "attribution-trailer acceptance: well-formed Co-Authored-By:/Claude-Session: pair accepted silently (rc=0, no finding)"
else
  common_test_fail "attribution-trailer acceptance: well-formed pair wrongly refused or printed a finding (rc=$rc): $out"
fi

# =====================================================================
# Required split: an ABSENT attribution pair is accepted (no finding at all); a MALFORMED
# PRESENT one is refused -- context/contracts/scribe-prose.md section 1 / Testing & Validation.
# =====================================================================
absent_pair_msg="$(printf 'task 1: create thing\n\nSession: sess_1_a')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_attribution_trailers "$absent_pair_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && -z "$out" ]]; then
  common_test_pass "attribution-trailer split: an absent pair is accepted silently (rc=0, no finding at all)"
else
  common_test_fail "attribution-trailer split (absent): unexpected output/rc: rc=$rc out=$out"
fi

# =====================================================================
# ADVISORY rule 3: exactly one of the pair present -- accepted (rc=0), ADVISORY only (the
# legitimate OpenCode-style shape: Co-Authored-By with no Claude-Session)
# =====================================================================
one_of_pair_msg="$(printf 'task 1: create thing\n\nCo-Authored-By: OpenCode <noreply@opencode.ai>\nSession: sess_1_a')"  # task-ref-ok category 6: parser test fixture citation
out="$(scribe_check_attribution_trailers "$one_of_pair_msg" 2>&1)"
rc=$?
if [[ "$rc" -eq 0 && "$out" == ADVISORY:\ attribution-trailer:* ]]; then
  common_test_pass "attribution-trailer ADVISORY: exactly one of Co-Authored-By:/Claude-Session: present is accepted (rc=0) with a named ADVISORY finding"
else
  common_test_fail "attribution-trailer ADVISORY: wrong output: rc=$rc out=$out"
fi

# =====================================================================
# Aggregator: scribe_validate_message combines every rule; a message violating multiple
# BLOCKING rules at once prints multiple named findings and returns non-zero.
# =====================================================================
multi_violation_msg="$(printf 'not a conforming subject at all\n\nCo-Authored-By: NotAnEmail\nSession:   ')"
out="$(scribe_validate_message "$multi_violation_msg" 2>&1)"
rc=$?
blocking_count=$(printf '%s\n' "$out" | grep -c '^BLOCKING:')
if [[ "$rc" -eq 1 && "$blocking_count" -ge 3 ]]; then
  common_test_pass "aggregator: a message violating subject-shape, session-trailer, and attribution-trailer prints $blocking_count BLOCKING findings and returns rc=1"
else
  common_test_fail "aggregator: expected rc=1 and >= 3 BLOCKING findings, got rc=$rc count=$blocking_count: $out"
fi

# =====================================================================
# Aggregator: a fully conforming message (subject + full trailer set) passes clean (rc=0).
# =====================================================================
clean_msg="$(printf 'task 927 phase 3: write the pattern library\n\nCo-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01ABC123\n\nSession: sess_1798215782_b0f919')"  # task-ref-ok category 6: parser test fixture citation
if scribe_validate_message "$clean_msg" >/dev/null 2>&1; then
  common_test_pass "aggregator: a fully conforming message (subject + full trailer set) passes clean, rc=0"
else
  common_test_fail "aggregator: a fully conforming message was wrongly refused"
fi

echo
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
