#!/usr/bin/env bash
# test-validate-handoff.sh - Bidirectional fixture suite for validate-handoff.sh, asserting it
# enforces exactly the schema at context/schemas/orchestrator-handoff-schema.json: the full
# six-value status vocabulary, the conditional artifacts-non-empty rule, the required
# summary field, and the blockers[] element shape (canonical object accepted; bare string,
# {description, resolution}, and a non-probeable entry all rejected).
#
# Structural model: scripts/tests/test-phase-heading-patterns.sh /
# test-corroborate-phase-counts.sh (mktemp -d workdir with an EXIT-trap cleanup, deploy-tree-first
# / source-store-fallback candidate resolution, pass()/fail()/info() helpers with integer
# counters, exit 0 all-pass / 1 any-fail / 2 environment error).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# validator script was not found at any candidate path).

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

# Source-store-first (not deploy-first, unlike test-corroborate-phase-counts.sh's SKILL_BASE
# resolution): this suite validates the validator's own logic under active development, which
# lives in the source store before a Phase 7 redeploy copies it to the deploy tree. After
# redeploy the two are identical, so either order then yields the same result.
VALIDATOR="$(common_test_resolve_subject "validate-handoff.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/validate-handoff.sh" \
  "$SCRIPT_DIR/../validate-handoff.sh")" || exit 2
common_test_declare_subject "$VALIDATOR"

PASSED=0
FAILED=0


common_test_workdir_init

# ─── assert_accept <name> <json-content> ───────────────────────────────────────────────────────
# Writes the fixture, runs the validator, asserts exit 0.
assert_accept() {
  local name="$1" content="$2"
  local f="$WORKDIR/${name}.json"
  printf '%s' "$content" > "$f"
  if bash "$VALIDATOR" "$f" >"$WORKDIR/${name}.out" 2>&1; then
    common_test_pass "$name: validator exits 0 (accept)"
  else
    common_test_fail "$name: validator exited non-zero (expected accept) -- see $WORKDIR/${name}.out"
  fi
}

# ─── assert_reject <name> <json-content> ───────────────────────────────────────────────────────
# Writes the fixture, runs the validator, asserts non-zero exit.
assert_reject() {
  local name="$1" content="$2"
  local f="$WORKDIR/${name}.json"
  printf '%s' "$content" > "$f"
  if bash "$VALIDATOR" "$f" >"$WORKDIR/${name}.out" 2>&1; then
    common_test_fail "$name: validator exited 0 (expected reject) -- see $WORKDIR/${name}.out"
  else
    common_test_pass "$name: validator exits non-zero (reject)"
  fi
}

# ─── assert_accept_no_warn <name> <grep-pattern> <json-content> ──────────────────────────────
# Writes the fixture, runs the validator, asserts exit 0 AND that <grep-pattern> does not appear
# anywhere in the captured output -- pins that a given WARN class stays silent on this fixture.
assert_accept_no_warn() {
  local name="$1" pattern="$2" content="$3"
  local f="$WORKDIR/${name}.json"
  printf '%s' "$content" > "$f"
  if ! bash "$VALIDATOR" "$f" >"$WORKDIR/${name}.out" 2>&1; then
    common_test_fail "$name: validator exited non-zero (expected accept) -- see $WORKDIR/${name}.out"
    return
  fi
  if grep -q -- "$pattern" "$WORKDIR/${name}.out"; then
    common_test_fail "$name: validator accepted but pattern '$pattern' unexpectedly present -- see $WORKDIR/${name}.out"
  else
    common_test_pass "$name: validator exits 0 (accept) and pattern '$pattern' absent"
  fi
}

# ─── assert_reject_with_pattern <name> <grep-pattern> <json-content> ──────────────────────────
# Writes the fixture, runs the validator, asserts non-zero exit AND that <grep-pattern> IS
# present in the captured output -- pins that a specific FAIL line (e.g. an offending array
# index) is actually emitted, not just that the validator rejected for some reason.
assert_reject_with_pattern() {
  local name="$1" pattern="$2" content="$3"
  local f="$WORKDIR/${name}.json"
  printf '%s' "$content" > "$f"
  if bash "$VALIDATOR" "$f" >"$WORKDIR/${name}.out" 2>&1; then
    common_test_fail "$name: validator exited 0 (expected reject) -- see $WORKDIR/${name}.out"
    return
  fi
  if grep -q -- "$pattern" "$WORKDIR/${name}.out"; then
    common_test_pass "$name: validator exits non-zero (reject) and pattern '$pattern' present"
  else
    common_test_fail "$name: validator rejected but pattern '$pattern' absent -- see $WORKDIR/${name}.out"
  fi
}

# =====================================================================
# ACCEPT fixtures
# =====================================================================

# Accept 1: conformant hard-mode implemented handoff, summary + non-empty artifacts.
assert_accept "accept-implemented" '{
  "status": "implemented",
  "summary": "Implemented all phases and verified the deploy tree.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md", "summary": "Implementation summary"}
  ],
  "phases_completed": 3,
  "phases_total": 3,
  "blockers": [],
  "continuation_path": null
}'

# Accept 2: partial handoff with artifacts: [] and a non-null continuation_path.
assert_accept "accept-partial" '{
  "status": "partial",
  "summary": "Stopped after phase 2 due to context pressure.",
  "artifacts": [],
  "phases_completed": 2,
  "phases_total": 5,
  "blockers": [],
  "continuation_path": "specs/000_x/handoffs/phase-2-handoff-20260101T000000Z.md"
}'

# Accept 3: researched-status handoff with a report artifact. This is the regression the fix
# exists to close -- the pre-change validator's 3-value status enum would have REJECTED it.
assert_accept "accept-researched" '{
  "status": "researched",
  "summary": "Completed research for the task.",
  "artifacts": [
    {"type": "report", "path": "specs/000_x/reports/01_x.md"}
  ],
  "phases_completed": 0,
  "phases_total": 0,
  "blockers": []
}'

# =====================================================================
# REJECT fixtures
# =====================================================================

# Reject 1: handoff missing artifacts entirely.
assert_reject "reject-no-artifacts" '{
  "status": "implemented",
  "summary": "Missing the artifacts field.",
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Reject 2: handoff missing summary.
assert_reject "reject-no-summary" '{
  "status": "implemented",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Reject 3: implemented handoff with artifacts: [] (non-empty required for implemented).
assert_reject "reject-implemented-empty-artifacts" '{
  "status": "implemented",
  "summary": "Claims implemented but has no artifacts.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Reject 4: off-vocabulary status.
assert_reject "reject-off-vocab-status" '{
  "status": "done",
  "summary": "Off-vocabulary status value.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Reject 6: handoff missing blockers entirely -- an otherwise-conforming implemented handoff with
# no blockers key at all, the exact shape measured live in production incidents that motivated
# this check.
assert_reject "reject-no-blockers" '{
  "status": "implemented",
  "summary": "Missing the blockers field.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1
}'

# =====================================================================
# blockers element-shape fixtures: the canonical shape is the object {phase, target, ...}
# per context/schemas/orchestrator-handoff-schema.json and docs/architecture/handoff-schema.md's
# ### blockers section. A bare string, an object missing phase/target, and a non-probeable
# entry (null, number) are all non-conforming elements.
# =====================================================================

# Accept 4: a blockers[] entry carrying the full canonical object shape.
assert_accept "accept-blockers-object-shape" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one open blocker.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {
      "phase": 2,
      "target": "close goal foo",
      "verbatim_goal": "foo : P -> Q",
      "what_was_tried": "rewrite with bar_lemma",
      "why_it_failed": "motive is not type correct"
    }
  ]
}'

# Reject 7: blockers[] entries are bare strings -- the shape a writer's prose instruction can
# yield, never a conforming element.
assert_reject "reject-blockers-string-shape" '{
  "status": "partial",
  "summary": "Stopped mid-phase with two open blockers.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": ["could not close goal foo", "could not close goal bar"]
}'

# Reject 8: a blockers[] entry shaped {description, resolution} -- the third live shape, missing
# both phase and target.
assert_reject "reject-blockers-object-missing-target" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one open blocker.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"description": "goal foo could not be closed", "resolution": "re-check with bar_lemma after refactor"}
  ]
}'

# Reject 9: a blockers[] entry that is neither an object nor a string -- null and a bare number.
assert_reject "reject-blockers-non-probeable-entry" '{
  "status": "partial",
  "summary": "Stopped mid-phase with malformed blocker entries.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [null, 42]
}'

# Reject 10: a MIXED blockers[] array -- two canonical objects surrounding one bare string at
# index 1. The four uniformly-bad fixtures above cannot distinguish "names the offending index"
# from "names the aggregate count", since every entry in them is bad; this fixture can, because
# only index 1 is bad and the output must say so by that index specifically.
assert_reject_with_pattern "reject-blockers-mixed-shape" "blockers\[1\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one well-formed and one malformed blocker around it.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 1, "target": "close goal foo"},
    "could not close goal bar",
    {"phase": 3, "target": "close goal baz"}
  ]
}'

# =====================================================================
# WARN-scoping fixtures (Phase 4): sorry_inventory and continuation_path/continuation_context
# must not WARN on an ordinary clean implemented handoff; Check 5's status-conditioned
# continuation WARN must still fire when status is partial/blocked with no pointer set.
# =====================================================================

# A clean implemented handoff emits neither the sorry_inventory WARN nor the unconditioned
# continuation WARN (both were removed/relocated in Phase 4).
assert_accept_no_warn "accept-clean-no-sorry-warn" "Optional field absent: sorry_inventory" '{
  "status": "implemented",
  "summary": "Clean implemented handoff with no sorry_inventory field.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

assert_accept_no_warn "accept-clean-no-continuation-warn" "continuation_path (or continuation_context)" '{
  "status": "implemented",
  "summary": "Clean implemented handoff with no continuation pointer at all.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Tripwire: Check 5's status-conditioned continuation WARN must still fire for a partial-status
# handoff with no continuation pointer set -- proving the WARN relaxation above did not silence
# the one case where this signal is actually informative.
assert_accept "accept-partial-no-continuation-still-warns" '{
  "status": "partial",
  "summary": "Partial handoff with no continuation pointer set.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "blockers": []
}'
if grep -q "continuation_path and continuation_context are both null or absent" \
    "$WORKDIR/accept-partial-no-continuation-still-warns.out" 2>/dev/null; then
  common_test_pass "accept-partial-no-continuation-still-warns: Check 5 continuation WARN still fires"
else
  common_test_fail "accept-partial-no-continuation-still-warns: Check 5 continuation WARN did not fire -- see $WORKDIR/accept-partial-no-continuation-still-warns.out"
fi

# =====================================================================
# dispatch_seq fixtures (three outcomes: valid integer, absent, non-integer)
# =====================================================================

# Accept 5: dispatch_seq present and a valid integer -- PASS, exit 0.
assert_accept "accept-dispatch-seq-integer" '{
  "status": "implemented",
  "summary": "Implemented with a valid dispatch_seq echoed back.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "dispatch_seq": 7
}'

# Accept 6: dispatch_seq absent entirely -- WARN, not a rejection (exit 0). Covers a writer that
# predates this contract or omits it by omission; the strict reject-on-absent form is
# deliberately not adopted.
assert_accept "accept-dispatch-seq-absent" '{
  "status": "implemented",
  "summary": "Implemented with no dispatch_seq field at all.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# Reject 5: dispatch_seq present but not an integer -- FAIL, exit non-zero.
assert_reject "reject-dispatch-seq-non-integer" '{
  "status": "implemented",
  "summary": "Implemented with a malformed dispatch_seq.",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "dispatch_seq": "not-an-integer"
}'

# =====================================================================
# clears_when element-shape fixtures: optional per-blocker field (see
# docs/architecture/handoff-schema.md's clears_when subsection and
# context/schemas/orchestrator-handoff-schema.json's blockers.items.properties.clears_when).
# Absence must stay entirely silent (no [FAIL]/[WARN]/[PASS] mentioning the field at all); a
# present-but-malformed value is rejected with a per-index [FAIL] citing blockers[N].clears_when.
# =====================================================================

# Accept 6 (silence pin): a blocker with NO clears_when at all -- validator accepts, and the
# string "clears_when" never appears anywhere in the output.
assert_accept_no_warn "accept-blockers-no-clears-when-silent" "clears_when" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one open blocker, no clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo"}
  ]
}'

# Accept 7: a well-formed task_status_is predicate.
assert_accept "accept-clears-when-task-status-is" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one self-clearing blocker.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "task_status_is", "task": 123, "status": "completed"}]}
  ]
}'

# Accept 8: a well-formed path_absent predicate.
assert_accept "accept-clears-when-path-absent" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one self-clearing blocker.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "path_absent", "path": "specs/123_x/.lock/holder.json"}]}
  ]
}'

# Accept 9: a well-formed path_exists predicate.
assert_accept "accept-clears-when-path-exists" '{
  "status": "partial",
  "summary": "Stopped mid-phase with one self-clearing blocker.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "path_exists", "path": "specs/123_x/.blocker-discharged-abc123"}]}
  ]
}'

# Reject 11: clears_when is an empty array -- never valid; must be non-empty.
assert_reject_with_pattern "reject-clears-when-empty-array" "blockers\[0\].clears_when" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo", "clears_when": []}
  ]
}'

# Reject 12: an unrecognized kind.
assert_reject_with_pattern "reject-clears-when-unrecognized-kind" "blockers\[0\].clears_when\[0\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "git_worktree_clean_at_path", "path": "x"}]}
  ]
}'

# Reject 13: task_status_is missing its required status field.
assert_reject_with_pattern "reject-clears-when-task-status-is-missing-status" "blockers\[0\].clears_when\[0\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "task_status_is", "task": 123}]}
  ]
}'

# Reject 14: path_absent missing its required path field.
assert_reject_with_pattern "reject-clears-when-path-absent-missing-path" "blockers\[0\].clears_when\[0\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "path_absent"}]}
  ]
}'

# Reject 14b: path_exists missing its required path field.
assert_reject_with_pattern "reject-clears-when-path-exists-missing-path" "blockers\[0\].clears_when\[0\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo",
     "clears_when": [{"kind": "path_exists"}]}
  ]
}'

# Reject 15: a non-object element inside clears_when.
assert_reject_with_pattern "reject-clears-when-non-object-element" "blockers\[0\].clears_when\[0\]" '{
  "status": "partial",
  "summary": "Stopped mid-phase with a malformed clears_when.",
  "artifacts": [],
  "phases_completed": 1,
  "phases_total": 3,
  "continuation_path": "specs/000_x/handoffs/phase-1-handoff-20260101T000000Z.md",
  "blockers": [
    {"phase": 2, "target": "close goal foo", "clears_when": ["not-an-object"]}
  ]
}'

# =====================================================================
# next (route verdict) -- accepted, rejected, and absent cases, mirroring
# test-validate-return-meta.sh's own Check 7 fixture set.
# =====================================================================

# Accept: every research-set value under phase "research".
for v in needs_more_research implement_direct light_plan phased_plan divide; do
  assert_accept "next-research-accept-$v" "{
    \"status\": \"researched\",
    \"phase\": \"research\",
    \"summary\": \"fixture\",
    \"artifacts\": [{\"type\": \"report\", \"path\": \"specs/000_x/reports/01_x.md\"}],
    \"phases_completed\": 1,
    \"phases_total\": 1,
    \"blockers\": [],
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

# Accept: every plan-set value under phase "plan".
for v in research probe revise divide implement; do
  assert_accept "next-plan-accept-$v" "{
    \"status\": \"planned\",
    \"phase\": \"plan\",
    \"summary\": \"fixture\",
    \"artifacts\": [{\"type\": \"plan\", \"path\": \"specs/000_x/plans/01_x.md\"}],
    \"phases_completed\": 1,
    \"phases_total\": 1,
    \"blockers\": [],
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

# Reject: a plan-only value under phase "research" (wrong-set rule).
assert_reject_with_pattern "next-wrongset-plan-under-research" "wrong-set rule" "{
  \"status\": \"researched\",
  \"phase\": \"research\",
  \"summary\": \"fixture\",
  \"artifacts\": [{\"type\": \"report\", \"path\": \"specs/000_x/reports/01_x.md\"}],
  \"phases_completed\": 1,
  \"phases_total\": 1,
  \"blockers\": [],
  \"next\": {\"verdict\": \"implement\", \"rationale\": \"x\", \"evidence\": []}
}"

# Reject: a research-only value under phase "plan" (wrong-set rule).
assert_reject_with_pattern "next-wrongset-research-under-plan" "wrong-set rule" "{
  \"status\": \"planned\",
  \"phase\": \"plan\",
  \"summary\": \"fixture\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"specs/000_x/plans/01_x.md\"}],
  \"phases_completed\": 1,
  \"phases_total\": 1,
  \"blockers\": [],
  \"next\": {\"verdict\": \"phased_plan\", \"rationale\": \"x\", \"evidence\": []}
}"

# Accept: divide is the one shared member, accepted under both phases.
assert_accept "next-divide-accepted-under-research" '{
  "status": "researched",
  "phase": "research",
  "summary": "fixture",
  "artifacts": [{"type": "report", "path": "specs/000_x/reports/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "divide", "rationale": "x", "evidence": []}
}'
assert_accept "next-divide-accepted-under-plan" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "divide", "rationale": "x", "evidence": []}
}'

# Reject: an unknown verdict value.
assert_reject_with_pattern "next-unknown-value-rejected" "is not a member of the plan-round verdict set" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "frobnicated", "rationale": "x", "evidence": []}
}'

# Reject: hold_until with no condition.
assert_reject_with_pattern "next-hold-until-no-condition" "hold_until requires a condition" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "hold_until", "rationale": "x", "evidence": []}
}'

# Accept: hold_until with a well-formed condition.
assert_accept "next-hold-until-well-formed" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "hold_until", "rationale": "x", "evidence": [], "condition": {"kind": "human_only", "note": "needs a human call"}}
}'

# Reject: hold_until with a malformed condition.
assert_reject_with_pattern "next-hold-until-malformed-condition" "next.condition is malformed" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "hold_until", "rationale": "x", "evidence": [], "condition": {"kind": "path_exists"}}
}'

# Accept: question on a probe verdict.
assert_accept "next-probe-with-question" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "probe", "rationale": "x", "evidence": [], "question": "Does the vendor API support streaming?"}
}'

# Reject: question on a non-probe verdict.
assert_reject_with_pattern "next-question-on-non-probe-rejected" "question is only permitted on a probe verdict" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "implement", "rationale": "x", "evidence": [], "question": "Does the vendor API support streaming?"}
}'

# Accept: children on a divide verdict.
assert_accept "next-divide-with-children" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "divide", "rationale": "x", "evidence": [], "children": [{"title": "Split off the parser", "description": "Extract the parser into its own module"}]}
}'

# Reject: children on a non-divide verdict.
assert_reject_with_pattern "next-children-on-non-divide-rejected" "children is only permitted on a divide verdict" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "implement", "rationale": "x", "evidence": [], "children": [{"title": "A", "description": "B"}]}
}'

# Reject: divide verdict with a malformed children entry.
assert_reject_with_pattern "next-divide-malformed-children-rejected" "next.children is malformed" '{
  "status": "planned",
  "phase": "plan",
  "summary": "fixture",
  "artifacts": [{"type": "plan", "path": "specs/000_x/plans/01_x.md"}],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": [],
  "next": {"verdict": "divide", "rationale": "x", "evidence": [], "children": []}
}'

# Accept: next entirely absent stays green (no verdict proposed).
assert_accept "next-absent" '{
  "status": "implemented",
  "summary": "fixture",
  "artifacts": [
    {"type": "summary", "path": "specs/000_x/summaries/01_x-summary.md", "summary": "x"}
  ],
  "phases_completed": 1,
  "phases_total": 1,
  "blockers": []
}'

# =====================================================================
# Summary
# =====================================================================
common_test_info "Validator resolved to: $VALIDATOR"
echo ""
echo "========================================"
echo "test-validate-handoff.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
