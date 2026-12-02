#!/usr/bin/env bash
# test-corroborate-phase-counts.sh - Fixture-driven regression suite for
# skill_corroborate_phase_counts() (scripts/skill-base.sh) and its sole consumer
# skill_gate_completion_claim() (also scripts/skill-base.sh), exercising the shared
# handoff-present corroboration path all three orchestration engines call into.
#
# Structural model: scripts/tests/test-phase-heading-patterns.sh (mktemp -d workdir with an
# EXIT-trap cleanup, deploy-tree-first / source-store-fallback candidate resolution, sourced --
# not subprocessed -- libraries, pass()/fail()/info() helpers with integer counters, exit 0
# all-pass / 1 any-fail / 2 environment error).
#
# This suite gives the verification bar's three fixtures (A, B, C below) a real harness that
# exercises production code -- skill_corroborate_phase_counts and skill_gate_completion_claim
# themselves -- rather than a hand-copied reimplementation of markdown-embedded bash.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# required library was not found at any candidate path).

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

SKILL_BASE="$(common_test_resolve_subject "skill-base.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$SKILL_BASE"

LIB="$(common_test_resolve_subject "phase-heading-patterns.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/phase-heading-patterns.sh" \
  "$SCRIPT_DIR/../lib/phase-heading-patterns.sh")" || exit 2
common_test_declare_subject "$LIB"

# shellcheck disable=SC1090
. "$LIB"
# shellcheck disable=SC1090
. "$SKILL_BASE"

PASSED=0
FAILED=0


common_test_workdir_init

# skill_corroborate_phase_counts no longer invokes the handoff schema validator at all (see
# Fixture H below) -- that check moved to scripts/orchestrate-cycle-postflight.sh's
# handoff-present read path. This `cd` is kept anyway: other fixtures in this suite rely on
# cwd == REPO_ROOT for their own relative-path resolution, matching a live dispatch's cwd under a
# real deploy.
cd "$REPO_ROOT" || { echo "ERROR: cannot cd to REPO_ROOT ($REPO_ROOT)" >&2; exit 2; }

# ─── parse_cpc_output <output_line> ────────────────────────────────────────────────────────────
# Parses skill_corroborate_phase_counts's single stdout line via `read` (never `eval`), setting
# CPC_COMPLETED / CPC_TOTAL / CPC_VERIFIED in the caller's scope.
parse_cpc_output() {
  local line="$1" a b c
  read -r a b c <<< "$line"
  CPC_COMPLETED="${a#phases_completed=}"
  CPC_TOTAL="${b#phases_total=}"
  CPC_VERIFIED="${c#plan_markers_verified=}"
}

# =====================================================================
# Fixture A (verification bar item 1): plan with all phases [COMPLETED], simulated handoff with
# null phase counts. Assert corroboration, the [UNVERIFIED PHASES CORROBORATED] banner, and that
# feeding the corroborated output into skill_gate_completion_claim returns 0 (ALLOW).
# =====================================================================
fixture_a_plan="$WORKDIR/fixture-a-plan.md"
cat > "$fixture_a_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED]
### Phase 3: Gamma [COMPLETED]
EOF
fixture_a_handoff="$WORKDIR/fixture-a-handoff.json"
cat > "$fixture_a_handoff" << 'EOF'
{
  "status": "implemented",
  "phases_completed": null,
  "phases_total": null,
  "blockers": [],
  "continuation_path": null
}
EOF

cpc_out_a="$(skill_corroborate_phase_counts 968 "$fixture_a_plan" "[test]" "$fixture_a_handoff" 2>"$WORKDIR/fixture-a.stderr")"
cpc_rc_a=$?

if [[ "$cpc_rc_a" -eq 0 ]]; then
  common_test_pass "Fixture A: skill_corroborate_phase_counts returns 0 (corroborated) for an all-closed plan"
else
  common_test_fail "Fixture A: expected return 0, got $cpc_rc_a"
fi

parse_cpc_output "$cpc_out_a"
if [[ "$CPC_VERIFIED" == "true" && "$CPC_COMPLETED" == "3" && "$CPC_TOTAL" == "3" ]]; then
  common_test_pass "Fixture A: output is phases_completed=3 phases_total=3 plan_markers_verified=true"
else
  common_test_fail "Fixture A: unexpected output ($cpc_out_a)"
fi

if grep -q "\[UNVERIFIED PHASES CORROBORATED\]" "$WORKDIR/fixture-a.stderr"; then
  common_test_pass "Fixture A: [UNVERIFIED PHASES CORROBORATED] banner emitted"
else
  common_test_fail "Fixture A: banner not found in stderr"
fi

if skill_gate_completion_claim 968 "$CPC_COMPLETED" "$CPC_TOTAL" "$CPC_VERIFIED" "[test]" 2>>"$WORKDIR/fixture-a.stderr"; then
  common_test_pass "Fixture A: skill_gate_completion_claim ALLOWS completion on the corroborated output"
else
  common_test_fail "Fixture A: gate refused despite corroborated evidence"
fi
# Verification arm (1): a linear, all-[COMPLETED] plan with a matching complete handoff --
# ALLOWED, emitting the case 2/3 label exactly as today (the widened trigger does not change this
# shape's outcome or label).
if grep -q "COMPLETION-CLAIM GATE case 2/3" "$WORKDIR/fixture-a.stderr"; then
  common_test_pass "Fixture A (arm 1): the case 2/3 label is emitted for a linear, fully-complete plan"
else
  common_test_fail "Fixture A (arm 1): expected the case 2/3 label on stderr, got: $(cat "$WORKDIR/fixture-a.stderr")"
fi

# =====================================================================
# Fixture B (verification bar item 2): plan with a partial close. Assert non-corroborated,
# plan_markers_verified stays absent, and the gate returns 1 (REFUSE).
# =====================================================================
fixture_b_plan="$WORKDIR/fixture-b-plan.md"
cat > "$fixture_b_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [NOT STARTED]
### Phase 3: Gamma [NOT STARTED]
EOF

cpc_out_b="$(skill_corroborate_phase_counts 968 "$fixture_b_plan" "[test]" 2>"$WORKDIR/fixture-b.stderr")"
cpc_rc_b=$?

if [[ "$cpc_rc_b" -eq 1 ]]; then
  common_test_pass "Fixture B: skill_corroborate_phase_counts returns 1 (not corroborated) for a partial plan"
else
  common_test_fail "Fixture B: expected return 1, got $cpc_rc_b"
fi

parse_cpc_output "$cpc_out_b"
if [[ "$CPC_VERIFIED" == "absent" ]]; then
  common_test_pass "Fixture B: plan_markers_verified stays absent"
else
  common_test_fail "Fixture B: expected plan_markers_verified=absent, got $CPC_VERIFIED"
fi

if skill_gate_completion_claim 968 0 0 "$CPC_VERIFIED" "[test]" 2>>"$WORKDIR/fixture-b.stderr"; then
  common_test_fail "Fixture B: gate ALLOWED completion for a partial plan (should REFUSE)"
else
  common_test_pass "Fixture B: gate REFUSES completion for a partial plan (accounting absent, no corroboration)"
fi

# =====================================================================
# Fixture C (verification bar item 3): plan has zero CONFORMING phase headings -- every heading
# line present fails the canonical grammar or the closed marker enum. Assert non-corroborated,
# the non-conforming warning is emitted, and the gate refuses.
# =====================================================================
fixture_c_plan="$WORKDIR/fixture-c-plan.md"
cat > "$fixture_c_plan" << 'EOF'
### Phase 1a: Alpha [COMPLETED]
### Phase 2.1.3: Beta [DESCOPED]
EOF

cpc_out_c="$(skill_corroborate_phase_counts 968 "$fixture_c_plan" "[test]" 2>"$WORKDIR/fixture-c.stderr")"
cpc_rc_c=$?

if [[ "$cpc_rc_c" -eq 1 ]]; then
  common_test_pass "Fixture C: skill_corroborate_phase_counts returns 1 (not corroborated) for a heading-less-conforming plan"
else
  common_test_fail "Fixture C: expected return 1, got $cpc_rc_c"
fi

parse_cpc_output "$cpc_out_c"
if [[ "$CPC_VERIFIED" == "absent" ]]; then
  common_test_pass "Fixture C: plan_markers_verified stays absent"
else
  common_test_fail "Fixture C: expected plan_markers_verified=absent, got $CPC_VERIFIED"
fi

if grep -q "NON-CONFORMING PHASE HEADING" "$WORKDIR/fixture-c.stderr"; then
  common_test_pass "Fixture C: non-conforming warning emitted"
else
  common_test_fail "Fixture C: expected a NON-CONFORMING PHASE HEADING warning in stderr"
fi

if skill_gate_completion_claim 968 0 0 "$CPC_VERIFIED" "[test]" 2>>"$WORKDIR/fixture-c.stderr"; then
  common_test_fail "Fixture C: gate ALLOWED completion for a non-conforming-headings plan (should REFUSE)"
else
  common_test_pass "Fixture C: gate REFUSES completion for a non-conforming-headings plan"
fi

# =====================================================================
# Fixture D: mixed [COMPLETED] and [COMPLETED WITH EXCLUSIONS], all closed. Assert corroborated --
# COMPLETED WITH EXCLUSIONS counts as closed per the shared library's DONE alternation.
# =====================================================================
fixture_d_plan="$WORKDIR/fixture-d-plan.md"
cat > "$fixture_d_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED WITH EXCLUSIONS]
EOF

cpc_out_d="$(skill_corroborate_phase_counts 968 "$fixture_d_plan" "[test]" 2>"$WORKDIR/fixture-d.stderr")"
cpc_rc_d=$?

if [[ "$cpc_rc_d" -eq 0 ]]; then
  common_test_pass "Fixture D: COMPLETED WITH EXCLUSIONS counts as closed -- corroborated"
else
  common_test_fail "Fixture D: expected return 0, got $cpc_rc_d"
fi
parse_cpc_output "$cpc_out_d"
if [[ "$CPC_VERIFIED" == "true" && "$CPC_COMPLETED" == "2" && "$CPC_TOTAL" == "2" ]]; then
  common_test_pass "Fixture D: output is phases_completed=2 phases_total=2 plan_markers_verified=true"
else
  common_test_fail "Fixture D: unexpected output ($cpc_out_d)"
fi

# =====================================================================
# Fixture E: a non-conforming heading (letter-suffixed phase number) mixed with otherwise-closed
# phases. Assert the unreliable/absent branch, never a corroboration -- one bad heading is
# sufficient to block the whole plan's corroboration.
# =====================================================================
fixture_e_plan="$WORKDIR/fixture-e-plan.md"
cat > "$fixture_e_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED]
### Phase 3a: Gamma [COMPLETED]
EOF

cpc_out_e="$(skill_corroborate_phase_counts 968 "$fixture_e_plan" "[test]" 2>"$WORKDIR/fixture-e.stderr")"
cpc_rc_e=$?

if [[ "$cpc_rc_e" -eq 1 ]]; then
  common_test_pass "Fixture E: a single non-conforming heading blocks corroboration for the whole plan"
else
  common_test_fail "Fixture E: expected return 1, got $cpc_rc_e"
fi
parse_cpc_output "$cpc_out_e"
if [[ "$CPC_VERIFIED" == "absent" ]]; then
  common_test_pass "Fixture E: plan_markers_verified stays absent"
else
  common_test_fail "Fixture E: expected plan_markers_verified=absent, got $CPC_VERIFIED"
fi

# =====================================================================
# Fixture F (D4 guard): phases_total > 0 and incomplete. Assert the gate refuses regardless of
# any corroboration output -- proving Case 1 (phase accounting present, incomplete -> always
# refuse) is untouched and cannot be overridden by a plan_markers_verified=true value.
# =====================================================================
if skill_gate_completion_claim 968 3 5 "true" "[test]" 2>"$WORKDIR/fixture-f.stderr"; then
  common_test_fail "Fixture F: gate ALLOWED completion with phases_total=5 phases_completed=3 (Case 1 must always refuse)"
else
  common_test_pass "Fixture F: gate REFUSES completion when phase accounting is present and incomplete, even with plan_markers_verified=true"
fi

# =====================================================================
# Fixture G: empty/missing plan path. Assert the absent verdict, not a crash.
# =====================================================================
cpc_out_g="$(skill_corroborate_phase_counts 968 "" "[test]" 2>"$WORKDIR/fixture-g.stderr")"
cpc_rc_g=$?
if [[ "$cpc_rc_g" -eq 1 ]]; then
  common_test_pass "Fixture G: empty plan_path returns 1 (not corroborated), no crash"
else
  common_test_fail "Fixture G: expected return 1, got $cpc_rc_g"
fi
parse_cpc_output "$cpc_out_g"
if [[ "$CPC_VERIFIED" == "absent" ]]; then
  common_test_pass "Fixture G: plan_markers_verified stays absent for an empty plan path"
else
  common_test_fail "Fixture G: expected plan_markers_verified=absent, got $CPC_VERIFIED"
fi

skill_corroborate_phase_counts 968 "$WORKDIR/does-not-exist.md" "[test]" >/dev/null 2>"$WORKDIR/fixture-g2.stderr"
cpc_rc_g2=$?
if [[ "$cpc_rc_g2" -eq 1 ]]; then
  common_test_pass "Fixture G: missing (non-empty but nonexistent) plan_path returns 1, no crash"
else
  common_test_fail "Fixture G: expected return 1 for a nonexistent plan path, got $cpc_rc_g2"
fi

# =====================================================================
# Fixture H: a handoff path is still passed as the 4th argument (all three existing call sites
# remain valid, unchanged), but the function no longer invokes validate-handoff.sh at all -- that
# check now lives at the postflight handoff-present read path
# (scripts/orchestrate-cycle-postflight.sh), not here. Assert BOTH that the function returns its
# own verdict unaffected, AND that it never shells out to the validator in the first place.
# =====================================================================
fixture_h_plan="$WORKDIR/fixture-h-plan.md"
cat > "$fixture_h_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
EOF
fixture_h_handoff="$WORKDIR/fixture-h-handoff.json"
cat > "$fixture_h_handoff" << 'EOF'
{
  "status": "implemented",
  "phases_completed": null,
  "phases_total": null,
  "blockers": []
}
EOF

cpc_out_h="$(skill_corroborate_phase_counts 968 "$fixture_h_plan" "[test]" "$fixture_h_handoff" 2>"$WORKDIR/fixture-h.stderr")"
cpc_rc_h=$?
if [[ "$cpc_rc_h" -eq 0 ]]; then
  common_test_pass "Fixture H: function returns its own verdict (0, corroborated); the handoff_path argument is accepted-and-ignored"
else
  common_test_fail "Fixture H: expected return 0, got $cpc_rc_h"
fi
parse_cpc_output "$cpc_out_h"
if [[ "$CPC_VERIFIED" == "true" && "$CPC_COMPLETED" == "1" && "$CPC_TOTAL" == "1" ]]; then
  common_test_pass "Fixture H: output unaffected by the (now-removed) handoff validation call"
else
  common_test_fail "Fixture H: unexpected output ($cpc_out_h)"
fi
if grep -q "HANDOFF VALIDATION" "$WORKDIR/fixture-h.stderr" 2>/dev/null; then
  common_test_fail "Fixture H: function's stderr unexpectedly mentions HANDOFF VALIDATION -- it should no longer invoke validate-handoff.sh at all"
else
  common_test_pass "Fixture H: function never invokes validate-handoff.sh (no HANDOFF VALIDATION mention on its stderr)"
fi

# =====================================================================
# corroborate_and_gate <plan_path> <handoff_completed> <handoff_total> <log_prefix>
# <stderr_capture_file> -- replicates orchestrate-cycle-postflight.sh's OWN widened corroboration
# block verbatim in shape: call skill_corroborate_phase_counts unconditionally for an
# "implemented" dispatch, then gate the phases_completed/phases_total overwrite on
# plan_markers_verified=="true", leaving both untouched on any non-corroborating result. Then
# feeds the resulting (possibly-corrected) counts into skill_gate_completion_claim, exactly as
# the real caller does. Sets COG_COMPLETED/COG_TOTAL/COG_VERIFIED/COG_GATE_RC in the caller's
# scope. This is the arms (1)-(4) harness: the real production functions, called in the real
# widened sequence, without needing test-orchestrate-cycle-postflight.sh's full git/filesystem
# harness (which carries a large, pre-existing, unrelated flakiness surface -- confirmed via
# `git stash` bisection to already fail 34/110 cases before this change's first edit).
# =====================================================================
corroborate_and_gate() {
  local plan_path="$1" handoff_completed="$2" handoff_total="$3" log_prefix="$4" stderr_file="$5"
  local cpc_line cpc_a cpc_b cpc_c cog_cpc_completed cog_cpc_total cog_cpc_verified
  COG_COMPLETED="$handoff_completed"
  COG_TOTAL="$handoff_total"
  COG_VERIFIED="absent"
  cpc_line=$(skill_corroborate_phase_counts 968 "$plan_path" "$log_prefix" 2>>"$stderr_file")
  read -r cpc_a cpc_b cpc_c <<< "$cpc_line"
  cog_cpc_completed="${cpc_a#phases_completed=}"
  cog_cpc_total="${cpc_b#phases_total=}"
  cog_cpc_verified="${cpc_c#plan_markers_verified=}"
  if [[ "$cog_cpc_verified" == "true" ]]; then
    COG_COMPLETED="$cog_cpc_completed"
    COG_TOTAL="$cog_cpc_total"
  fi
  COG_VERIFIED="$cog_cpc_verified"
  if skill_gate_completion_claim 968 "$COG_COMPLETED" "$COG_TOTAL" "$COG_VERIFIED" "$log_prefix" 2>>"$stderr_file"; then
    COG_GATE_RC=0
  else
    COG_GATE_RC=1
  fi
}

# =====================================================================
# Fixture I (verification arm 2, plan-fixture half): a branched plan modeled on the observed
# incident -- seven phases, three of them [COMPLETED WITH EXCLUSIONS] with a full
# `#### Reasoned Exclusions` record, against a handoff reporting phases_completed=4
# phases_total=7 (the understated Case 1 shape). Assert ALLOWED, the case 2/3 label, and that the
# count reaches 7/7 through skill_corroborate_phase_counts -- not through any new field.
# =====================================================================
fixture_i_plan="$WORKDIR/fixture-i-plan.md"
cat > "$fixture_i_plan" << 'EOF'
### Phase 1: Rerunnable Harness and Pre-Change Baseline [COMPLETED]
### Phase 2: Twenty-Plus-Seed Sweep of the Renamed Construction [COMPLETED]
### Phase 3: Land the Alpha-Rename in core.py [COMPLETED WITH EXCLUSIONS]

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Land the alpha-rename | Phase 2's gate failed (5/25 undecided vs. 2/25 baseline); contingency branch taken instead | Sweep measurement in Phase 2's own report |

### Phase 4: Full Example-Set Regression Diff [COMPLETED WITH EXCLUSIONS]

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Regression diff | Bypassed by the same gate failure as Phase 3 | Sweep measurement in Phase 2's own report |

### Phase 5: Full Bimodal Suite and Gating Oracle Suite [COMPLETED WITH EXCLUSIONS]

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Full suite run | Bypassed by the same gate failure as Phase 3 | Sweep measurement in Phase 2's own report |

### Phase 6: Correct the Stale Claims and Record the History [COMPLETED]
### Phase 7: CONDITIONAL -- Revert and Author an UNSTABLE entry [COMPLETED]
EOF

: > "$WORKDIR/fixture-i.stderr"
corroborate_and_gate "$fixture_i_plan" 4 7 "[test]" "$WORKDIR/fixture-i.stderr"

if [[ "$COG_VERIFIED" == "true" && "$COG_COMPLETED" == "7" && "$COG_TOTAL" == "7" ]]; then
  common_test_pass "Fixture I: the branched-plan incident shape corroborates to 7/7 through skill_corroborate_phase_counts (no new field)"
else
  common_test_fail "Fixture I: expected 7/7 verified=true, got completed=$COG_COMPLETED total=$COG_TOTAL verified=$COG_VERIFIED"
fi
if [[ "$COG_GATE_RC" -eq 0 ]]; then
  common_test_pass "Fixture I: skill_gate_completion_claim ALLOWS completion on the corrected 7/7 count"
else
  common_test_fail "Fixture I: gate refused despite the corroborated 7/7 count"
fi
if grep -q "COMPLETION-CLAIM GATE case 2/3" "$WORKDIR/fixture-i.stderr"; then
  common_test_pass "Fixture I: the case 2/3 label is emitted (arm 2's caller-level label assertion)"
else
  common_test_fail "Fixture I: expected the case 2/3 label on stderr, got: $(cat "$WORKDIR/fixture-i.stderr")"
fi
if grep -q "\[UNVERIFIED PHASES CORROBORATED\].*7/7 phases closed" "$WORKDIR/fixture-i.stderr"; then
  common_test_pass "Fixture I: the corroboration banner names 7/7 phases closed"
else
  common_test_fail "Fixture I: expected the 7/7 corroboration banner, got: $(cat "$WORKDIR/fixture-i.stderr")"
fi

# =====================================================================
# Fixture J (verification arm 3): a bare shortfall -- the handoff reports phases_completed=4
# phases_total=7, and the PLAN ALSO shows only 4 of 7 phases closed (no exclusions anywhere).
# Assert REFUSED, the case 1/3 label, phases_total NOT zeroed, and -- replicating
# orchestrate-cycle-postflight.sh's own downstream defect-recording predicate verbatim -- that the
# condition guarding META_MISSING_AFTER_NARRATION (`phases_total == 0 && plan_markers_verified !=
# "true"`) evaluates FALSE, proving no false-positive defect record would be written. Fail-closed
# is preserved: a genuine shortfall is not silently reclassified as Case 3.
# =====================================================================
fixture_j_plan="$WORKDIR/fixture-j-plan.md"
cat > "$fixture_j_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED]
### Phase 3: Gamma [COMPLETED]
### Phase 4: Delta [COMPLETED]
### Phase 5: Epsilon [NOT STARTED]
### Phase 6: Zeta [NOT STARTED]
### Phase 7: Eta [NOT STARTED]
EOF

: > "$WORKDIR/fixture-j.stderr"
corroborate_and_gate "$fixture_j_plan" 4 7 "[test]" "$WORKDIR/fixture-j.stderr"

if [[ "$COG_COMPLETED" == "4" && "$COG_TOTAL" == "7" ]]; then
  common_test_pass "Fixture J: a bare shortfall leaves the handoff's own counts (4/7) untouched -- phases_total NOT zeroed"
else
  common_test_fail "Fixture J: expected the handoff's own 4/7 to survive untouched, got completed=$COG_COMPLETED total=$COG_TOTAL"
fi
if [[ "$COG_GATE_RC" -ne 0 ]]; then
  common_test_pass "Fixture J: skill_gate_completion_claim REFUSES on the genuine shortfall"
else
  common_test_fail "Fixture J: gate unexpectedly ALLOWED a genuine 4/7 shortfall"
fi
if grep -q "COMPLETION-CLAIM GATE case 1/3" "$WORKDIR/fixture-j.stderr"; then
  common_test_pass "Fixture J: the case 1/3 label is emitted -- refused as an ordinary Case 1, not reclassified"
else
  common_test_fail "Fixture J: expected the case 1/3 label on stderr, got: $(cat "$WORKDIR/fixture-j.stderr")"
fi
if [[ "$COG_TOTAL" -eq 0 && "$COG_VERIFIED" != "true" ]]; then
  common_test_fail "Fixture J: the caller's own defect-recording predicate (phases_total==0 && plan_markers_verified!=true) would WRONGLY fire -- false-positive META_MISSING_AFTER_NARRATION risk"
else
  common_test_pass "Fixture J: the caller's own defect-recording predicate does not fire (phases_total=$COG_TOTAL, plan_markers_verified=$COG_VERIFIED) -- no false-positive defect record"
fi

# =====================================================================
# Fixture K (verification arm 4): an agent under-reporting phases_total (handoff reports
# phases_completed=0 phases_total=0) against the SAME incomplete plan as Fixture J. Assert
# REFUSED, the case 3/3 label, and that the pre-existing defect-recording predicate DOES fire --
# regression guard proving an agent cannot escape the gate by under-reporting phases_total.
# =====================================================================
: > "$WORKDIR/fixture-k.stderr"
corroborate_and_gate "$fixture_j_plan" 0 0 "[test]" "$WORKDIR/fixture-k.stderr"

if [[ "$COG_GATE_RC" -ne 0 ]]; then
  common_test_pass "Fixture K: skill_gate_completion_claim REFUSES an under-reported 0/0 against an incomplete plan"
else
  common_test_fail "Fixture K: gate unexpectedly ALLOWED an under-reported 0/0"
fi
if grep -q "COMPLETION-CLAIM GATE case 3/3" "$WORKDIR/fixture-k.stderr"; then
  common_test_pass "Fixture K: the case 3/3 label is emitted"
else
  common_test_fail "Fixture K: expected the case 3/3 label on stderr, got: $(cat "$WORKDIR/fixture-k.stderr")"
fi
if [[ "$COG_TOTAL" -eq 0 && "$COG_VERIFIED" != "true" ]]; then
  common_test_pass "Fixture K: the caller's own defect-recording predicate DOES fire (phases_total=0, plan_markers_verified=$COG_VERIFIED) -- unchanged pre-existing behavior"
else
  common_test_fail "Fixture K: expected the defect-recording predicate to fire for an under-reported 0/0, got phases_total=$COG_TOTAL plan_markers_verified=$COG_VERIFIED"
fi

# task-ref-ok:begin category 6 analog: literal fixture commit subjects exercising the
# phase-commit-boundary detector's own commit-subject matching (skill_phase_closing_subject_matches
# / skill_phase_commit_boundary_check); a placeholder would not match the literal git log output
# under test. Fixture task number is 968, same fictional value corroborate_and_gate already uses
# above.
# =====================================================================
# Fixture L: direct fixtures for skill_phase_closing_subject_matches -- the positive
# closing-subject predicate, never a counting/attribution function (see its own header in
# skill-base.sh for why it does not live in commit-attribution-lib.sh).
# =====================================================================
if skill_phase_closing_subject_matches 968 3 "task 968 phase 3: do the thing"; then
  common_test_pass "Fixture L: accepts the conforming closing subject"
else
  common_test_fail "Fixture L: rejected a conforming closing subject"
fi
if skill_phase_closing_subject_matches 968 3 "task 968 phase 3.1: objective"; then
  common_test_fail "Fixture L: wrongly accepted the per-objective sub-step form"
else
  common_test_pass "Fixture L: rejects the per-objective sub-step form (task N phase P.O: ...)"
fi
if skill_phase_closing_subject_matches 968 1 "task 968 phase 1-2: thing"; then
  common_test_fail "Fixture L: wrongly accepted the coalesced form for its first constituent phase number"
else
  common_test_pass "Fixture L: rejects the coalesced form for its first constituent phase number"
fi
if skill_phase_closing_subject_matches 968 2 "task 968 phase 1-2: thing"; then
  common_test_fail "Fixture L: wrongly accepted the coalesced form for its second constituent phase number"
else
  common_test_pass "Fixture L: rejects the coalesced form for its second constituent phase number"
fi
if skill_phase_closing_subject_matches 968 1 "task 968 phase 10: thing"; then
  common_test_fail "Fixture L: phase 1 wrongly matched a phase-10 subject sharing its leading digit"
else
  common_test_pass "Fixture L: does not confuse a one-digit phase with a two-digit one sharing its prefix"
fi

# =====================================================================
# Fixture M: skill_phase_commit_boundary_check over a throwaway git repository -- built under
# this suite's own $WORKDIR using the mktemp -d + EXIT-trap pattern already installed by
# common_test_workdir_init above. Exercises all three outcomes (ok, missing, wrong-branch), the
# wrong-branch -> ok transition when the expected ref is the side branch itself, and the
# subject-only regression guard (a commit whose BODY mentions a phase while its subject does not
# must not yield ok).
#
# Commit layout:
#   C0 (master)        "init"
#   C1 (master)        "task 968 phase 1: alpha"            -- closing commit for phase 1
#   <branch "side" created here, at C1>
#   C2 (master)        "task 968: unrelated change"          -- subject does NOT name a phase;
#                       body "task 968 phase 4: sneaky in the body" -- so the --grep
#                       pre-filter DOES surface this commit as a candidate (confirmed live:
#                       git's --grep matches a `^`-anchored pattern against each line of the
#                       full message, body included), but the subject-only extraction
#                       (--format='%H %s') must still reject it for phase 4.
#   C3 (side)          "task 968 phase 3: gamma"              -- closing commit for phase 3,
#                       reachable from "side" but NOT from "master"
# Plan: phases 1-4 all [COMPLETED]. Phase 2 has no commit anywhere -- genuinely missing.
# =====================================================================
RESOLVER_REPO="$WORKDIR/resolver-repo"
mkdir -p "$RESOLVER_REPO"
(
  cd "$RESOLVER_REPO" || exit 1
  git init -q -b master
  git config user.email "t@t.com"
  git config user.name "t"
  echo "x" > f.txt
  git add f.txt
  git commit -q -m "init"
  echo "y" >> f.txt
  git add f.txt
  git commit -q -m "task 968 phase 1: alpha"
  git branch side
  echo "z" >> f.txt
  git add f.txt
  git commit -q -m "task 968: unrelated change" -m "task 968 phase 4: sneaky in the body"
  git checkout -q side
  echo "w" >> f.txt
  git add f.txt
  git commit -q -m "task 968 phase 3: gamma"
  git checkout -q master
) > "$WORKDIR/resolver-repo-build.log" 2>&1
if [ $? -ne 0 ]; then
  common_test_fail "Fixture M: failed to build the throwaway resolver repository" "$(cat "$WORKDIR/resolver-repo-build.log")"
fi

resolver_plan="$WORKDIR/resolver-plan.md"
cat > "$resolver_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED]
### Phase 3: Gamma [COMPLETED]
### Phase 4: Delta [COMPLETED]
EOF

: > "$WORKDIR/resolver-master.stderr"
skill_phase_commit_boundary_check "$RESOLVER_REPO" 968 "$resolver_plan" "master" "[test]" \
  2> "$WORKDIR/resolver-master.stderr"
resolver_master_out="$(cat "$WORKDIR/resolver-master.stderr")"

if ! grep -q "phase 1 " <<< "$resolver_master_out"; then
  common_test_pass "Fixture M (expected_ref=master): phase 1 reports ok (no finding emitted)"
else
  common_test_fail "Fixture M (expected_ref=master): phase 1 unexpectedly produced a finding" "$resolver_master_out"
fi
if grep -q "phase 2 — missing" <<< "$resolver_master_out"; then
  common_test_pass "Fixture M (expected_ref=master): phase 2 (no commit anywhere) classifies missing"
else
  common_test_fail "Fixture M (expected_ref=master): expected a phase 2 missing finding" "$resolver_master_out"
fi
if grep -q "phase 3 — wrong-branch" <<< "$resolver_master_out"; then
  common_test_pass "Fixture M (expected_ref=master): phase 3's side-branch-only commit classifies wrong-branch"
else
  common_test_fail "Fixture M (expected_ref=master): expected a phase 3 wrong-branch finding" "$resolver_master_out"
fi
if grep -q "phase 4 — missing" <<< "$resolver_master_out"; then
  common_test_pass "Fixture M (expected_ref=master): subject-only guard -- a body-only phase-4 mention classifies missing, never ok"
else
  common_test_fail "Fixture M (expected_ref=master): expected the subject-only guard to classify phase 4 missing" "$resolver_master_out"
fi

: > "$WORKDIR/resolver-side.stderr"
skill_phase_commit_boundary_check "$RESOLVER_REPO" 968 "$resolver_plan" "side" "[test]" \
  2> "$WORKDIR/resolver-side.stderr"
resolver_side_out="$(cat "$WORKDIR/resolver-side.stderr")"

if ! grep -q "phase 3 " <<< "$resolver_side_out"; then
  common_test_pass "Fixture M (expected_ref=side): passing the side branch itself as the expected ref turns phase 3's wrong-branch into ok"
else
  common_test_fail "Fixture M (expected_ref=side): expected phase 3 to resolve ok against its own branch" "$resolver_side_out"
fi
if grep -q "phase 1 " <<< "$resolver_side_out"; then
  common_test_fail "Fixture M (expected_ref=side): phase 1 unexpectedly produced a finding" "$resolver_side_out"
else
  common_test_pass "Fixture M (expected_ref=side): phase 1 still resolves ok (side descends from phase 1's commit)"
fi

# =====================================================================
# Fixture N: wholly-gitignored specs/ tree -- the one posture under which a genuine
# closing-commit attempt yields no commit at all by design. Not a reproduction of a
# gitignored-repo commit flow (that is read from git-commit-scoped.sh and
# rules/git-workflow.md instead, per the plan's own scope note); this fixture only confirms
# the resolver's own early-return notice fires and no per-phase classification is attempted.
# =====================================================================
IGNORED_REPO="$WORKDIR/ignored-repo"
mkdir -p "$IGNORED_REPO"
(
  cd "$IGNORED_REPO" || exit 1
  git init -q -b master
  git config user.email "t@t.com"
  git config user.name "t"
  echo "specs/" > .gitignore
  git add .gitignore
  git commit -q -m "init"
) > "$WORKDIR/ignored-repo-build.log" 2>&1
if [ $? -ne 0 ]; then
  common_test_fail "Fixture N: failed to build the wholly-gitignored throwaway repository" "$(cat "$WORKDIR/ignored-repo-build.log")"
fi
ignored_plan_dir="$IGNORED_REPO/specs"
mkdir -p "$ignored_plan_dir"
ignored_plan="$ignored_plan_dir/plan.md"
cat > "$ignored_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
EOF
: > "$WORKDIR/ignored.stderr"
skill_phase_commit_boundary_check "$IGNORED_REPO" 968 "$ignored_plan" "master" "[test]" \
  2> "$WORKDIR/ignored.stderr"
ignored_out="$(cat "$WORKDIR/ignored.stderr")"
if grep -q "not applicable" <<< "$ignored_out"; then
  common_test_pass "Fixture N: wholly-gitignored specs/ tree emits the not-applicable notice and skips every phase"
else
  common_test_fail "Fixture N: expected the not-applicable notice for a wholly-gitignored specs/ tree" "$ignored_out"
fi

# =====================================================================
# Fixture O (RED-FIRST, verification bar item 5): skill_corroborate_phase_counts end-to-end,
# over a throwaway repo whose ONLY commit is a coalesced `task N phase 1-2: ...` subject against
# a two-phase plan with both phases [COMPLETED]. Must emit the boundary finding for BOTH phase 1
# and phase 2 -- a coalesced commit matches NEITHER constituent phase number's sanctioned shape.
# This fixture is authored BEFORE skill_corroborate_phase_counts calls the resolver at all, so it
# is expected to FAIL against the unwired code; the observed red output is captured in this
# phase's own progress notes before the wiring lands.
#
# SKILL_REPO_ROOT is temporarily overridden for the one call (bash's per-command variable-
# assignment scoping -- restored immediately after) so the resolver, once wired, consults this
# throwaway repo's history instead of the real one.
# =====================================================================
COALESCED_REPO="$WORKDIR/coalesced-repo"
mkdir -p "$COALESCED_REPO"
(
  cd "$COALESCED_REPO" || exit 1
  git init -q -b master
  git config user.email "t@t.com"
  git config user.name "t"
  echo "x" > f.txt
  git add f.txt
  git commit -q -m "task 968 phase 1-2: coalesced work"
) > "$WORKDIR/coalesced-repo-build.log" 2>&1
if [ $? -ne 0 ]; then
  common_test_fail "Fixture O: failed to build the throwaway coalesced-boundary repository" "$(cat "$WORKDIR/coalesced-repo-build.log")"
fi
coalesced_plan="$WORKDIR/coalesced-plan.md"
cat > "$coalesced_plan" << 'EOF'
### Phase 1: Alpha [COMPLETED]
### Phase 2: Beta [COMPLETED]
EOF
: > "$WORKDIR/fixture-o.stderr"
SKILL_REPO_ROOT="$COALESCED_REPO" skill_corroborate_phase_counts 968 "$coalesced_plan" "[test]" \
  > "$WORKDIR/fixture-o.stdout" 2> "$WORKDIR/fixture-o.stderr"
fixture_o_stderr="$(cat "$WORKDIR/fixture-o.stderr")"
fixture_o_stdout="$(cat "$WORKDIR/fixture-o.stdout")"
if grep -q "phase 1 — missing" <<< "$fixture_o_stderr"; then
  common_test_pass "Fixture O: coalesced boundary -- phase 1 reports missing"
else
  common_test_fail "Fixture O: expected a phase 1 missing finding for the coalesced commit" "$fixture_o_stderr"
fi
if grep -q "phase 2 — missing" <<< "$fixture_o_stderr"; then
  common_test_pass "Fixture O: coalesced boundary -- phase 2 ALSO reports missing (both constituent phases)"
else
  common_test_fail "Fixture O: expected a phase 2 missing finding for the coalesced commit" "$fixture_o_stderr"
fi

# =====================================================================
# Fixture P (companion, verification bar item 5): the same two-phase plan, but with two REAL
# conforming per-phase closing commits. Must emit no boundary finding at all.
# =====================================================================
CONFORMING_REPO="$WORKDIR/conforming-repo"
mkdir -p "$CONFORMING_REPO"
(
  cd "$CONFORMING_REPO" || exit 1
  git init -q -b master
  git config user.email "t@t.com"
  git config user.name "t"
  echo "x" > f.txt
  git add f.txt
  git commit -q -m "task 968 phase 1: alpha"
  echo "y" >> f.txt
  git add f.txt
  git commit -q -m "task 968 phase 2: beta"
) > "$WORKDIR/conforming-repo-build.log" 2>&1
if [ $? -ne 0 ]; then
  common_test_fail "Fixture P: failed to build the throwaway conforming repository" "$(cat "$WORKDIR/conforming-repo-build.log")"
fi
: > "$WORKDIR/fixture-p.stderr"
SKILL_REPO_ROOT="$CONFORMING_REPO" skill_corroborate_phase_counts 968 "$coalesced_plan" "[test]" \
  > "$WORKDIR/fixture-p.stdout" 2> "$WORKDIR/fixture-p.stderr"
fixture_p_stderr="$(cat "$WORKDIR/fixture-p.stderr")"
fixture_p_stdout="$(cat "$WORKDIR/fixture-p.stdout")"
if grep -q "Phase commit boundary" <<< "$fixture_p_stderr"; then
  common_test_fail "Fixture P: expected no boundary finding for two conforming per-phase commits" "$fixture_p_stderr"
else
  common_test_pass "Fixture P: two conforming per-phase commits emit no boundary finding"
fi

# =====================================================================
# Fixture Q (verification bar item 5, stdout-shape regression guard): skill_corroborate_phase_counts's
# single documented stdout line is byte-identical in SHAPE whether or not a boundary finding
# fired -- Fixture O (finding fired) and Fixture P (no finding) must both still print exactly
# "phases_completed=<int> phases_total=<int> plan_markers_verified=<true|absent>".
# =====================================================================
STDOUT_SHAPE_ERE='^phases_completed=[0-9]+ phases_total=[0-9]+ plan_markers_verified=(true|absent)$'
if grep -qE "$STDOUT_SHAPE_ERE" <<< "$fixture_o_stdout"; then
  common_test_pass "Fixture Q: stdout shape unchanged when a boundary finding fired (Fixture O): $fixture_o_stdout"
else
  common_test_fail "Fixture Q: stdout shape violated when a boundary finding fired" "$fixture_o_stdout"
fi
if grep -qE "$STDOUT_SHAPE_ERE" <<< "$fixture_p_stdout"; then
  common_test_pass "Fixture Q: stdout shape unchanged when no boundary finding fired (Fixture P): $fixture_p_stdout"
else
  common_test_fail "Fixture Q: stdout shape violated when no boundary finding fired" "$fixture_p_stdout"
fi
# task-ref-ok:end

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "========================================"
echo "Results: $PASSED passed, $FAILED failed"
echo "========================================"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
