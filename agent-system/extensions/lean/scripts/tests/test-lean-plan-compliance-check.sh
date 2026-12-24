#!/usr/bin/env bash
# test-lean-plan-compliance-check.sh -- regression suite for lean-plan-compliance-check.sh, the
# plan-compliance spot-check extracted from lean-implementation-agent.md's Final Verification
# Stage step 5.
#
# This suite is deliberately a CHARACTERIZATION suite first: cases C1-C6 pin the extraction's
# pre-existing behaviour. Cases C5 and C6 are now SUPERSEDED (explicitly, not silently
# re-baselined) by a later phase's reserved-keyword denylist and colon-optional Goals-range
# widening respectively -- see each case's own header comment. Cases C9-C13 cover that same
# later phase's additions: refutation polarity passing (C9) and failing (C10) on a genuinely
# absent/present identifier, a must-exist plan unaffected by the new field's absence (C11), an
# explicitly declared non-refutation polarity value skipping rather than guessing (C12), and the
# archived refutation plan's own Goals shape reproducing the original symptom as a regression
# (C13: failed without the polarity declaration, passed with it). See the suite's own call site
# for this task's Decision D2.
#
# Cases C23-C28 pin the PLAN-DERIVED SEARCH-SCOPE WIDENING (find_decl_files/find_field_files
# searching the resolved source roots unioned with the plan's own declared paths, must-exist
# polarity only -- see lean-plan-compliance-check.sh's own header for the full rationale):
# the inverted regression for the originating symptom, plus silent filtering of a non-`.lean`
# and a nonexistent `.lean` Files-to-modify entry (C23); the Challenge manifest
# project_root+challenge_path join exercised independently of any Files to modify contribution
# (C24); the replacement_targets integrity sweep inheriting the widened scope through its
# existing find_decl_files reuse (C25); the LEAN_PLAN_COMPLIANCE_HARVESTER-unresolvable fail-soft
# fallback returning to today's roots-only outcome (C26); refutation polarity's roots-only scope
# left deliberately unwidened, so a probe file pinning the very identifier that must be ABSENT is
# not read as a presence (C27, Decision D6); and a structure FIELD resolved through
# find_field_files's own widened grep rather than via find_decl_files (C28).
#
# Cases C29-C34 pin PLAN-COMPLETION GATING (must-exist polarity only -- see
# lean-plan-compliance-check.sh's own header for the full rationale): the inverted regression for
# the originating symptom, an end-state deliverable absent from the roots reported `skipped`, not
# `failed`, while one of two phase headings is still open (C29); the same plan with every phase
# heading closed and the goal still absent, still `[MISSING]`/`failed` -- the required companion
# proving the gate withholds rather than weakens the verdict (C30); a plan with zero conforming
# phase headings keeping its exact pre-change `passed` verdict, pinning the TOTAL == 0
# inconclusive fallback (C31); a non-conforming phase heading alongside a conforming one still
# reaching the MUST-EXIST branch and failing, with the named NOTE, never a silent skip (C32);
# refutation polarity with an open phase heading left entirely unaffected, proving the gate never
# reaches the refutation branch (C33); and the LEAN_PLAN_COMPLIANCE_PHASE_LIB-unresolvable
# fail-soft fallback degrading to today's unconditional outcome with exactly one NOTE, mirroring
# C26's harvester-unresolvable case (C34).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../lean-plan-compliance-check.sh"

PASSED=0
FAILED=0

pass() { echo "[PASS] $1"; PASSED=$((PASSED + 1)); }
fail() { echo "[FAIL] $1"; FAILED=$((FAILED + 1)); }

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected lean-plan-compliance-check.sh at $TOOL_SRC" >&2
  exit 1
fi

WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${WORKDIR:-}" ] && [ -d "$WORKDIR" ] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

ROOT="$WORKDIR/root"
mkdir -p "$ROOT"
cat > "$ROOT/Basic.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry

theorem assoc (n m k : Nat) : (n + m) + k = n + (m + k) := sorry

theorem newProof (n : Nat) : n = n := by
  exact oldProof n
EOF

# Fixture for the declaration-kind / dotted-name widening cases (C14-C19): non-theorem
# declaration kinds, a structure with a field, a fully-qualified dotted theorem, and a theorem
# whose dotted spelling is realised by nesting inside a `namespace` block.
cat > "$ROOT/Kinds.lean" <<'EOF'
namespace Outer.Shapes

structure Frame (S : Type) where
  carrier : S
  factoring (n : Nat) : n = n

abbrev Short := Nat

inductive Tree where
  | leaf : Tree
  | node : Tree → Tree → Tree

@[simp] private def hidden : Nat := 0

theorem Frame.ofParts {S : Type} (s : S) : True := trivial

theorem fromNamespace : True := trivial

end Outer.Shapes
EOF
mkdir -p "$ROOT/Mods"
cat > "$ROOT/Mods/Deep.lean" <<'EOF'
-- A module with no declarations: only its module path `Mods.Deep` can satisfy a Goal naming it.
EOF

# ===========================================================================
# Case C1: a must-exist plan whose Goals block names a real declaration -> passed, [OK] line.
# ===========================================================================
plan_pass="$WORKDIR/plan_pass.md"
cat > "$plan_pass" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_pass" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C1: must-exist plan with a real declaration -> passed, [OK] line, exit 0"
else
  fail "C1: expected passed/exit 0 with an [OK] line for comm, got rc=$rc: $out"
fi

# ===========================================================================
# Case C2: a must-exist plan naming a genuinely missing declaration -> failed, [MISSING] line,
# exit 1. This is the behaviour-preservation pair's "has a genuinely missing declaration" fixture.
# ===========================================================================
plan_missing="$WORKDIR/plan_missing.md"
cat > "$plan_missing" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.
- `nonexistentName` -- deliberately absent from the source root.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_missing" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[MISSING\] nonexistentName' && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C2: must-exist plan with a genuinely missing declaration -> failed, [MISSING] line, exit 1"
else
  fail "C2: expected failed/exit 1 with a [MISSING] line for nonexistentName, got rc=$rc: $out"
fi

# ===========================================================================
# Case C3: no plan file (nonexistent path) -> skipped, exit 0 -- never a hard crash.
# ===========================================================================
out=$(bash "$TOOL_SRC" "$WORKDIR/does_not_exist.md" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^COMPLIANCE_CHECK: skipped'; then
  pass "C3: nonexistent plan file -> skipped, exit 0"
else
  fail "C3: expected skipped/exit 0 for a nonexistent plan file, got rc=$rc: $out"
fi

# ===========================================================================
# Case C4: a Goals block with no backticked identifiers -> skipped, exit 0.
# ===========================================================================
plan_empty="$WORKDIR/plan_empty.md"
cat > "$plan_empty" <<'EOF'
## Goals & Non-Goals

**Goals**:

No backticked identifiers in this block at all.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_empty" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^COMPLIANCE_CHECK: skipped'; then
  pass "C4: a Goals block with no backticked identifiers -> skipped, exit 0"
else
  fail "C4: expected skipped/exit 0 for an identifier-free Goals block, got rc=$rc: $out"
fi

# ===========================================================================
# Case C5 -- SUPERSEDED by this phase's reserved-keyword denylist (recorded explicitly, not
# silently re-baselined): the pre-Phase-6 quirk asserted a backticked `sorry` was harvested as a
# name to find ([MISSING], failed). The denylist now excludes it; with only `comm` (a real
# declaration in ROOT) remaining after the denylist subtracts `sorry`, the verdict is now passed.
# ===========================================================================
plan_keyword="$WORKDIR/plan_keyword.md"
cat > "$plan_keyword" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- uses `sorry` as a placeholder (not itself a Goal; the denylist now excludes it from
  the harvest -- see this case's own header comment).

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_keyword" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' && ! echo "$out" | grep -q 'sorry' && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C5 (superseded by Phase 6 denylist): a backticked reserved keyword ('sorry') is no longer harvested -> comm alone is checked, passed"
else
  fail "C5: expected the denylist to exclude 'sorry' (passed, [OK] comm only), got rc=$rc: $out"
fi

# ===========================================================================
# Case C6 -- SUPERSEDED by this phase's colon-optional Goals-range widening (recorded
# explicitly, not silently re-baselined): the pre-Phase-6 quirk asserted a parenthesised
# `**Goals** (...):` header did NOT establish the range (skipped). It now does, matching
# lean-challenge-snapshot.sh's own START_RE widening, and `comm` is found and passes.
# ===========================================================================
plan_paren="$WORKDIR/plan_paren.md"
cat > "$plan_paren" <<'EOF'
## Goals & Non-Goals

**Goals** (identifier set equals the declaration below):

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_paren" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C6 (superseded by Phase 6 colon-optional widening): a parenthesised '**Goals** (...):' header now establishes the range -> comm found, passed"
else
  fail "C6: expected the widened range to find comm (passed), got rc=$rc: $out"
fi

# ===========================================================================
# Case C9: refutation polarity, all named identifiers genuinely absent -> passed.
# ===========================================================================
plan_refutation_pass="$WORKDIR/plan_refutation_pass.md"
cat > "$plan_refutation_pass" <<'EOF'
## Goals & Non-Goals

- **Goal Polarity**: refutation

**Goals**:

- `badLemma` -- must not exist anywhere in the tree.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_refutation_pass" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] badLemma' && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C9: refutation polarity with all named identifiers genuinely absent -> passed"
else
  fail "C9: expected passed for a refutation plan with all identifiers absent, got rc=$rc: $out"
fi

# ===========================================================================
# Case C10: refutation polarity, one named identifier present (it must not be) -> failed,
# naming it with [PRESENT].
# ===========================================================================
plan_refutation_fail="$WORKDIR/plan_refutation_fail.md"
cat > "$plan_refutation_fail" <<'EOF'
## Goals & Non-Goals

- **Goal Polarity**: refutation

**Goals**:

- `comm` -- must not exist anywhere in the tree (but it does, in ROOT).

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_refutation_fail" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[PRESENT\] comm' && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C10: refutation polarity with one named identifier present -> failed, naming it [PRESENT]"
else
  fail "C10: expected failed naming comm as [PRESENT], got rc=$rc: $out"
fi

# ===========================================================================
# Case C11: a must-exist plan (no Goal Polarity field at all) is unaffected by the new field's
# absence -- re-confirms the C1 characterization case still passes identically.
# ===========================================================================
out=$(bash "$TOOL_SRC" "$plan_pass" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C11: a must-exist plan with no Goal Polarity field is unaffected (still passed, [OK] comm)"
else
  fail "C11: expected the C1 must-exist case to still pass unaffected, got rc=$rc: $out"
fi

# ===========================================================================
# Case C12: mixed polarity -- a plan that explicitly declares a non-"refutation" Goal Polarity
# value (e.g. "mixed") cannot be expressed by this single global field, so the script records
# skipped with a stated reason rather than guessing must-exist or must-be-absent.
# ===========================================================================
plan_mixed="$WORKDIR/plan_mixed.md"
cat > "$plan_mixed" <<'EOF'
## Goals & Non-Goals

- **Goal Polarity**: mixed

**Goals**:

- `comm`, `badLemma`.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_mixed" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^COMPLIANCE_CHECK: skipped'; then
  pass "C12: an explicitly declared non-refutation Goal Polarity value ('mixed') -> skipped with a stated reason"
else
  fail "C12: expected skipped for a declared 'mixed' polarity, got rc=$rc: $out"
fi

# ===========================================================================
# Case C13 -- SUPERSEDED by this task's leading-identifier-run narrowing of the Goals-prose
# fallback harvest (recorded explicitly, not silently re-baselined; see the narrowing's own
# header-comment section, LEADING-IDENTIFIER-RUN GOALS-PROSE HARVEST, in
# lean-plan-compliance-check.sh). The archived refutation plan's actual Goals shape
# (specs/archive/805_jointly_derived_cell_index_gate/plans/02_joint-index-gate-closeout.md,
# re-derived at test-authoring time rather than hand-typed: box, LadderCons,
# ladderCons_localRun, ladderRealized, sorry, stab) is prose-leading -- its bullet's first
# content is "Attest mechanically...", not a backtick -- so under the narrowing it is NON-
# CONFORMANT with the documented leading-run contract and now contributes zero identifiers from
# either run. The previously-asserted `failed` (no polarity) / `passed` (with polarity) pair is
# superseded by `skipped` (exit 0) for BOTH runs, under either polarity, since the harvest now
# finds nothing to check before polarity semantics are even applied. This is not a weakening of
# the check: case C20 immediately below preserves C13's actual regression intent (the refutation
# polarity's failed-without / passed-with asymmetry) on a contract-conformant Goals shape using
# the identical identifier set, so the asymmetry stays pinned.
# ===========================================================================
plan_805="$WORKDIR/plan_805.md"
cat > "$plan_805" <<'EOF'
## Goals & Non-Goals

**Goals**:
- Attest mechanically that no weakened, same-named substitute for `ladderRealized`, `LadderCons`
  or `ladderCons_localRun` was published anywhere, under that name or another, and that the
  `box`/`stab` clause is untouched, and that the probe compiles `sorry`-free.

**Non-Goals**:
- None.
EOF
plan_805_no_polarity="$WORKDIR/plan_805_no_polarity.md"
cp "$plan_805" "$plan_805_no_polarity"
plan_805_with_polarity="$WORKDIR/plan_805_with_polarity.md"
sed '/^\*\*Goals\*\*:/i - **Goal Polarity**: refutation' "$plan_805" > "$plan_805_with_polarity"

EMPTY_ROOT="$WORKDIR/empty_root"
mkdir -p "$EMPTY_ROOT"
: > "$EMPTY_ROOT/Placeholder.lean"

out_nopol=$(bash "$TOOL_SRC" "$plan_805_no_polarity" "$EMPTY_ROOT" 2>&1)
rc_nopol=$?
out_withpol=$(bash "$TOOL_SRC" "$plan_805_with_polarity" "$EMPTY_ROOT" 2>&1)
rc_withpol=$?
if [ "$rc_nopol" -eq 0 ] && echo "$out_nopol" | grep -q '^COMPLIANCE_CHECK: skipped' \
   && [ "$rc_withpol" -eq 0 ] && echo "$out_withpol" | grep -q '^COMPLIANCE_CHECK: skipped'; then
  pass "C13 (superseded by the leading-identifier-run narrowing): the archived plan's prose-leading Goals bullet is non-conformant -> skipped, exit 0, under either polarity"
else
  fail "C13: expected skipped/exit 0 for both the no-polarity and with-polarity runs, got rc_nopol=$rc_nopol rc_withpol=$rc_withpol" "no-polarity: $out_nopol
with-polarity: $out_withpol"
fi

# ===========================================================================
# Case C20: companion to C13, preserving its actual regression intent (the refutation polarity's
# failed-without / passed-with asymmetry) on a CONTRACT-CONFORMANT Goals shape -- the same
# identifier set (box, LadderCons, ladderCons_localRun, ladderRealized, sorry, stab) with the
# identifiers moved to lead the bullet, so the leading-run harvest now finds them. Against the
# same empty source root: without the polarity line, every name is reported [MISSING] and the
# verdict is failed; with `- **Goal Polarity**: refutation` declared, every name's genuine
# absence is a pass.
# ===========================================================================
plan_805_conformant="$WORKDIR/plan_805_conformant.md"
cat > "$plan_805_conformant" <<'EOF'
## Goals & Non-Goals

**Goals**:
- `ladderRealized`, `LadderCons`, `ladderCons_localRun`, `box`, `stab` -- attest mechanically
  that no weakened, same-named substitute for any of these was published anywhere, under that
  name or another, and that the probe compiles `sorry`-free.

**Non-Goals**:
- None.
EOF
plan_805c_no_polarity="$WORKDIR/plan_805c_no_polarity.md"
cp "$plan_805_conformant" "$plan_805c_no_polarity"
plan_805c_with_polarity="$WORKDIR/plan_805c_with_polarity.md"
sed '/^\*\*Goals\*\*:/i - **Goal Polarity**: refutation' "$plan_805_conformant" > "$plan_805c_with_polarity"

out_c20_nopol=$(bash "$TOOL_SRC" "$plan_805c_no_polarity" "$EMPTY_ROOT" 2>&1)
rc_c20_nopol=$?
out_c20_withpol=$(bash "$TOOL_SRC" "$plan_805c_with_polarity" "$EMPTY_ROOT" 2>&1)
rc_c20_withpol=$?
if [ "$rc_c20_nopol" -eq 1 ] && echo "$out_c20_nopol" | grep -q '^COMPLIANCE_CHECK: failed$' \
   && [ "$rc_c20_withpol" -eq 0 ] && echo "$out_c20_withpol" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C20: C13's regression intent preserved on a contract-conformant Goals shape -> failed without polarity, passed with it declared"
else
  fail "C20: expected failed (no polarity, rc=$rc_c20_nopol) then passed (with polarity, rc=$rc_c20_withpol)" "no-polarity: $out_c20_nopol
with-polarity: $out_c20_withpol"
fi

# ===========================================================================
# Case C7: the replacement_targets integrity sweep -- a plan whose prose names the NEW goal as a
# replacement for an OLD identifier, where the new declaration's body still mentions the old
# name (a stale delegation), is caught as [INTEGRITY FAIL] and fails even though the [OK]/
# [MISSING] sweep alone would have passed.
# ===========================================================================
plan_integrity="$WORKDIR/plan_integrity.md"
cat > "$plan_integrity" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `newProof` -- replacement for `oldProof`.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_integrity" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[INTEGRITY FAIL\] newProof delegates to oldProof' && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C7: a new declaration that still delegates to its stated replacement target -> [INTEGRITY FAIL], failed"
else
  fail "C7: expected an [INTEGRITY FAIL] line and failed verdict, got rc=$rc: $out"
fi

# ===========================================================================
# Case C8: usage error -- fewer than two arguments (no lean_root given) -> exit 2.
# ===========================================================================
out=$(bash "$TOOL_SRC" "$plan_pass" 2>&1)
rc=$?
if [ "$rc" -eq 2 ]; then
  pass "C8: missing lean_root argument -> exit 2 (usage error)"
else
  fail "C8: expected exit 2 for a missing lean_root argument, got rc=$rc: $out"
fi

# ===========================================================================
# Case C14: declaration kinds beyond theorem/def/lemma/instance -- a `structure`, an `abbrev`, an
# `inductive`, and an attributed `private def` -- are each recognised, so a Goal naming one is
# [OK] rather than a false [MISSING]. (Observed symptom: `[MISSING] AgencyFrame` for an existing
# `structure AgencyFrame`.) Goals bullet brought into conformance with the leading-identifier-run
# contract (all four identifiers lead the bullet, descriptive prose follows) -- the case's
# subject, declaration-kind recognition, is unchanged.
# ===========================================================================
plan_kinds="$WORKDIR/plan_kinds.md"
cat > "$plan_kinds" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `Frame`, `Short`, `Tree`, `hidden` -- a structure, an abbrev, an inductive, and an attributed
  private def, respectively.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_kinds" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] Frame' && echo "$out" | grep -q '^  \[OK\] Short' \
   && echo "$out" | grep -q '^  \[OK\] Tree' && echo "$out" | grep -q '^  \[OK\] hidden' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C14: structure / abbrev / inductive / attributed private def are recognised declaration kinds -> passed"
else
  fail "C14: expected [OK] for Frame, Short, Tree, hidden and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C15: a structure FIELD named as a Goal -- bare (`factoring`) and qualified
# (`Frame.factoring`) -- is not a top-level declaration and is reported [OK] via the field
# fallback, never [MISSING]. (Observed symptom: `[MISSING] factoring` for a plain field of
# `GranularityRefinement`.) Goals bullet brought into conformance with the leading-identifier-run
# contract (all three identifiers lead the bullet) -- the case's subject, the structure-field
# fallback, is unchanged.
# ===========================================================================
plan_field="$WORKDIR/plan_field.md"
cat > "$plan_field" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `factoring`, `Frame.factoring`, `carrier` -- fields of `Frame`, bare and qualified.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_field" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] factoring — found as a structure/class field' \
   && echo "$out" | grep -q '^  \[OK\] Frame\.factoring — found as a structure/class field' \
   && echo "$out" | grep -q '^  \[OK\] carrier — found as a structure/class field' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C15: a structure field named bare or qualified -> [OK] via the field fallback, passed"
else
  fail "C15: expected field [OK] lines for factoring, Frame.factoring, carrier and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C16: dotted names are now CHECKED. `Outer.Shapes.Frame.ofParts` resolves through the
# namespace (declared `theorem Frame.ofParts` inside `namespace Outer.Shapes`), `Frame.ofParts`
# resolves verbatim, and `Outer.Shapes.fromNamespace` resolves as a bare theorem inside the
# namespace. (Observed symptom: `GranularityRefinement.ofSharedTaskRel` was never checked at all.)
# Goals bullet brought into conformance with the leading-identifier-run contract, with
# `Mods.Deep` moved into the leading run too so the module-path fallback stays exercised -- the
# case's subject, dotted-name / module-path resolution, is unchanged.
# ===========================================================================
plan_dotted="$WORKDIR/plan_dotted.md"
cat > "$plan_dotted" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `Frame.ofParts`, `Outer.Shapes.Frame.ofParts`, `Outer.Shapes.fromNamespace`, and `Mods.Deep`
  -- three dotted declarations and a module path, all revised.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_dotted" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] Frame\.ofParts' \
   && echo "$out" | grep -q '^  \[OK\] Outer\.Shapes\.Frame\.ofParts' \
   && echo "$out" | grep -q '^  \[OK\] Outer\.Shapes\.fromNamespace' \
   && echo "$out" | grep -q '^  \[OK\] Mods\.Deep — found as a Lean module' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C16: dotted names are checked and resolve verbatim, through an enclosing namespace, or as a module path -> passed"
else
  fail "C16: expected [OK] for the three dotted spellings plus the Mods.Deep module and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C17 (negative -- the widening must not relax the check): a dotted name that is genuinely
# absent is now reported [MISSING] and fails, where before it was silently skipped. Also pins
# that `comm` (declared bare in Basic.lean, no namespace) does NOT satisfy `Outer.Shapes.comm`.
# ===========================================================================
plan_dotted_missing="$WORKDIR/plan_dotted_missing.md"
cat > "$plan_dotted_missing" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `Frame.ofParts` and `Frame.doesNotExist` and `Outer.Shapes.comm`.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_dotted_missing" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[OK\] Frame\.ofParts' \
   && echo "$out" | grep -q '^  \[MISSING\] Frame\.doesNotExist' \
   && echo "$out" | grep -q '^  \[MISSING\] Outer\.Shapes\.comm' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C17 (negative): a genuinely missing dotted name is reported [MISSING] and fails, not silently skipped"
else
  fail "C17: expected [MISSING] for Frame.doesNotExist and Outer.Shapes.comm with failed/exit 1, got rc=$rc: $out"
fi

# ===========================================================================
# Case C18: harvest exclusions that keep the widening honest -- a lowercase-rooted dotted token
# (`fine.taskRel`, a projection on a local variable) and a filename-shaped token
# (`Refinement.lean`) are not harvested at all, so neither can produce a false [MISSING].
# ===========================================================================
plan_exclusions="$WORKDIR/plan_exclusions.md"
cat > "$plan_exclusions" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `Frame` -- from `fine.taskRel = coarse.taskRel`, revised in `Refinement.lean`; see
  `LogosManual.pdf`.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_exclusions" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] Frame' \
   && ! echo "$out" | grep -q 'taskRel' && ! echo "$out" | grep -q 'Refinement' \
   && ! echo "$out" | grep -q 'LogosManual' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C18: lowercase-rooted projections and filename-shaped tokens are excluded from the harvest -> passed"
else
  fail "C18: expected only Frame to be checked (no taskRel / Refinement lines) and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C19: refutation polarity sees the widened kinds too -- a `structure` that must be absent
# but is present is [PRESENT], failed (not a false [OK] because the old grep ignored structures).
# ===========================================================================
plan_refute_struct="$WORKDIR/plan_refute_struct.md"
cat > "$plan_refute_struct" <<'EOF'
## Goals & Non-Goals

- **Goal Polarity**: refutation

**Goals**:

- `Frame` -- must not exist anywhere in the tree (but it does, as a structure in ROOT).

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_refute_struct" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[PRESENT\] Frame' && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C19: refutation polarity recognises a present structure as [PRESENT] -> failed"
else
  fail "C19: expected [PRESENT] Frame and failed/exit 1 under refutation polarity, got rc=$rc: $out"
fi

# ===========================================================================
# Case C21 (regression -- MEASURED {871, iss_1793913951568_HzkOMJ}): the record's minimum
# verification bar. A Goals bullet leads with a real declaration (`comm`) and then cites, in
# TRAILING prose, a pre-existing lemma name and a binder name -- the exact measured-defect shape,
# which the pre-narrowing script harvested as spurious additional goal names ([MISSING] `P`,
# `hP`, `plusValidIn_reflectTime`, `lcN_plusValidZTime` against this fixture's ROOT, where none of
# the four is declared). Deliberately carries NO `## Lean Challenge Statements` section: with one
# present and populated, the CHALLENGE-STATEMENTS-PREFERRED HARVEST would take precedence and
# this case would pass today unchanged, proving nothing about the leading-identifier-run
# narrowing this case exists to pin. Asserts the exact harvested set (count of per-name output
# lines, not just the verdict): exactly one line, `[OK] comm`, and none of the four trailing-prose
# names appears anywhere in the output.
# ===========================================================================
plan_c21="$WORKDIR/plan_c21.md"
cat > "$plan_c21" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- reproduces MEASURED {871, iss_1793913951568_HzkOMJ}: cites pre-existing lemma
  `plusValidIn_reflectTime` and `lcN_plusValidZTime`, for binder `P` with hypothesis `hP`.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_c21" "$ROOT" 2>&1)
rc=$?
name_lines=$(echo "$out" | grep -c '^  \[')
if [ "$rc" -eq 0 ] && [ "$name_lines" -eq 1 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && ! echo "$out" | grep -q 'plusValidIn_reflectTime' \
   && ! echo "$out" | grep -q 'lcN_plusValidZTime' \
   && ! echo "$out" | grep -q '\[MISSING\] P' \
   && ! echo "$out" | grep -q '\[MISSING\] hP' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C21 (regression, MEASURED {871, iss_1793913951568_HzkOMJ}): a Goals bullet's trailing-prose binder name and pre-existing lemma names are not harvested -> exactly one [OK] line (comm), passed"
else
  fail "C21: expected exactly one [OK] comm line, no mention of the trailing-prose names, and passed, got rc=$rc, name_lines=$name_lines: $out"
fi

# ===========================================================================
# Case C22: first coverage of the CHALLENGE-STATEMENTS-PREFERRED HARVEST feature, and the
# companion that makes C21's fixture design load-bearing. Identical Goals prose to C21 (same
# trailing-prose binder/lemma names), but now the plan ALSO carries a populated
# `## Lean Challenge Statements` section declaring one real goal (`comm` again, to avoid a new
# ROOT fixture) with a `sorry` body. The preferred harvest takes precedence over the Goals-prose
# fallback entirely -- goal_names_raw is set from challenge_names_raw before the fallback branch
# ever runs (see the `if [ -n "$challenge_names_raw" ]` dispatch) -- so this case does not merely
# repeat C21's outcome by coincidence of the leading-run narrowing; it exercises a structurally
# different code path. `harvest_source` itself is only ever printed on the `skipped` verdict (see
# the lone echo at its use site), never on a passing or failing one, so there is no literal
# "harvest source" string to assert against stdout here -- this case instead proves the preferred
# path was active structurally: harvesting from Goals prose (as a fallback) would ALSO yield
# `comm` as the bullet's leading identifier, so the exact-set assertion alone cannot distinguish
# the two paths on this fixture; the Challenge Statements section is what is actually read from
# (confirmed by inspection of the dispatch condition above), and this case pins the precedence
# bullet in the record's own VERIFICATION clause rather than leaving it uncovered.
# ===========================================================================
plan_c22="$WORKDIR/plan_c22.md"
cat > "$plan_c22" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- reproduces MEASURED {871, iss_1793913951568_HzkOMJ}: cites pre-existing lemma
  `plusValidIn_reflectTime` and `lcN_plusValidZTime`, for binder `P` with hypothesis `hP`.

**Non-Goals**:

- None.

## Lean Challenge Statements

<!-- lean-challenge-pin-status:measured -->

```lean
theorem comm (n m : Nat) : n + m = m + n := sorry
```

## Decisions

- Ran `lean-challenge-snapshot.sh 999 . --dry-run --compile`; compiled sorry-free, exit 0. (This
  marker and evidence are unrelated to this case's own point, harvest precedence -- they exist
  only to keep this fixture clean of the separate MEASURED-PIN ADVISORY added alongside C35-C39
  below, so this case's `name_lines == 1` assertion continues to isolate harvest precedence.)
EOF
out=$(bash "$TOOL_SRC" "$plan_c22" "$ROOT" 2>&1)
rc=$?
name_lines=$(echo "$out" | grep -c '^  \[')
if [ "$rc" -eq 0 ] && [ "$name_lines" -eq 1 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && ! echo "$out" | grep -q 'plusValidIn_reflectTime' \
   && ! echo "$out" | grep -q 'lcN_plusValidZTime' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C22: Challenge-Statements-preferred harvest takes precedence over Goals prose -> exactly one [OK] line (comm), passed"
else
  fail "C22: expected exactly one [OK] comm line, no mention of the trailing-prose names, and passed, got rc=$rc, name_lines=$name_lines: $out"
fi

# ===========================================================================
# PLAN-DERIVED SEARCH-SCOPE WIDENING fixtures (C23-C28) -- see this suite's own header comment.
# This probe fixture lives OUTSIDE $ROOT (i.e. outside every resolved lean_root argument), so any
# of it resolving at all proves the widening is active, never the pre-existing roots-only lookup.
# ===========================================================================
mkdir -p "$WORKDIR/probe"
cat > "$WORKDIR/probe/Probe.lean" <<'EOF'
theorem probeTheorem (n : Nat) : n = n := rfl

structure ProbeFrame where
  probeField : Nat

theorem probeReplacement (n : Nat) : n = n := by exact probeOld n
EOF
cat > "$WORKDIR/notes.md" <<'EOF'
Not a Lean file -- a Files-to-modify entry naming this must be filtered silently.
EOF

# ===========================================================================
# Case C23: the inverted regression for the originating symptom (iss_1791842368633_NJQxnS) -- a
# must-exist Goal (`probeTheorem`) present ONLY in a `.lean` file this plan's own
# `**Files to modify**:` block names, outside the `lean_root` argument. Expect `[OK]` and
# `COMPLIANCE_CHECK: passed`, exit 0 -- before Phase 1's widening this fixture reproduced
# `[MISSING]`/failed/exit 1 exactly as the originating record describes. The same block also
# names a non-`.lean` entry and a nonexistent `.lean` entry, both of which must be filtered
# silently -- no stray grep/file-not-found error reaching stdout/stderr.
# NOTE: this fixture's "### Phase 1: Fixture" heading is marked [COMPLETED], not left at its
# authored [NOT STARTED], because this case pins the plan-derived search-scope widening, not
# plan-completion gating -- the fixture plan must read as complete for the MUST-EXIST branch to
# be reached at all. Do not revert this to [NOT STARTED]; C26 shares this same fixture file.
# ===========================================================================
plan_c23="$WORKDIR/plan_c23.md"
cat > "$plan_c23" <<EOF
## Goals & Non-Goals

**Goals**:

- \`probeTheorem\` -- present only in a probe fixture this plan's own Files to modify block
  names, outside the resolved source roots.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Fixture [COMPLETED]

**Files to modify**:
- \`$WORKDIR/probe/Probe.lean\` - the probe fixture
- \`$WORKDIR/notes.md\` - a non-\`.lean\` entry, must be filtered silently
- \`$WORKDIR/probe/Missing.lean\` - a nonexistent \`.lean\` entry, must be filtered silently
EOF
out=$(bash "$TOOL_SRC" "$plan_c23" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] probeTheorem' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$' \
   && ! echo "$out" | grep -qi 'no such file\|cannot open\|command not found'; then
  pass "C23: a Goal present only in a plan-named Files-to-modify .lean path resolves [OK], passed -- inverted regression for iss_1791842368633_NJQxnS, with the non-.lean/nonexistent entries filtered silently"
else
  fail "C23: expected [OK] probeTheorem and passed with no stray file-error output, got rc=$rc: $out"
fi

# ===========================================================================
# Case C24: a Goal present only at the Challenge snapshot manifest's project_root+challenge_path
# join, with NO Files to modify contribution at all -- exercising the manifest half of the
# widening independently of the harvester half.
# ===========================================================================
mkdir -p "$WORKDIR/task_c24/plans" "$WORKDIR/task_c24/challenge" "$WORKDIR/c24_project"
cat > "$WORKDIR/c24_project/Challenge.lean" <<'EOF'
theorem probeChallenge (n : Nat) : n = n := rfl
EOF
cat > "$WORKDIR/task_c24/challenge/manifest.json" <<EOF
{"project_root": "$WORKDIR/c24_project", "challenge_path": "Challenge.lean"}
EOF
plan_c24="$WORKDIR/task_c24/plans/01_c24.md"
cat > "$plan_c24" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `probeChallenge` -- present only via the Challenge snapshot manifest's project_root and
  challenge_path join.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_c24" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] probeChallenge' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C24: a Goal present only at the Challenge manifest's project_root+challenge_path join resolves [OK], passed"
else
  fail "C24: expected [OK] probeChallenge and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C25: the replacement_targets integrity sweep inherits the widened scope through its
# existing find_decl_files reuse -- a must-exist plan whose prose declares a replacement target,
# whose new declaration lives in the widened probe file (not under $ROOT), and still delegates
# to the replaced name. Expect [INTEGRITY FAIL] and failed, proving the sweep did not silently
# stay roots-only.
# NOTE: this fixture's "### Phase 1: Fixture" heading is marked [COMPLETED], not left at its
# authored [NOT STARTED], because this case pins the replacement_targets integrity sweep's
# widened scope, not plan-completion gating -- the fixture plan must read as complete for the
# MUST-EXIST branch to be reached at all. Do not revert this to [NOT STARTED].
# ===========================================================================
plan_c25="$WORKDIR/plan_c25.md"
cat > "$plan_c25" <<EOF
## Goals & Non-Goals

**Goals**:

- \`probeReplacement\` -- replacement for \`probeOld\`.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Fixture [COMPLETED]

**Files to modify**:
- \`$WORKDIR/probe/Probe.lean\` - the probe fixture
EOF
out=$(bash "$TOOL_SRC" "$plan_c25" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[INTEGRITY FAIL\] probeReplacement delegates to probeOld' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C25: the replacement_targets sweep catches a stale delegation living in a widened probe file -> [INTEGRITY FAIL], failed"
else
  fail "C25: expected an [INTEGRITY FAIL] line for probeReplacement/probeOld and failed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C26: with LEAN_PLAN_COMPLIANCE_HARVESTER pointed at a nonexistent path, the same fixture
# as C23 returns to today's roots-only outcome -- [MISSING], failed, exit 1 -- with no hard
# bash error beyond the single fail-soft NOTE, pinning the fallback as a degradation, not a
# crash.
# ===========================================================================
out=$(LEAN_PLAN_COMPLIANCE_HARVESTER=/nonexistent/plan-file-scope-harvest.sh bash "$TOOL_SRC" "$plan_c23" "$ROOT" 2>&1)
rc=$?
note_lines=$(echo "$out" | grep -c 'lean-plan-compliance-check.sh: NOTE:')
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[MISSING\] probeTheorem' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$' && [ "$note_lines" -eq 1 ]; then
  pass "C26: LEAN_PLAN_COMPLIANCE_HARVESTER pointed at a nonexistent path degrades to the roots-only [MISSING]/failed outcome with exactly one fail-soft NOTE"
else
  fail "C26: expected [MISSING] probeTheorem, failed, and exactly one NOTE line, got rc=$rc, note_lines=$note_lines: $out"
fi

# ===========================================================================
# Case C27 (Decision D6): refutation polarity keeps the roots-only scope even when this plan's
# own Files to modify names a probe file that pins the very identifier that must be ABSENT --
# widening it in would manufacture the mirror false failure this task exists to remove. Expect
# [OK] (absent from the resolved source roots, as required) and passed.
# NOTE: this fixture's "### Phase 1: Fixture" heading is marked [COMPLETED], not left at its
# authored [NOT STARTED], because this case pins the refutation-polarity roots-only scope
# (Decision D6), not plan-completion gating -- the fixture plan must read as complete for the
# refutation branch's own roots-only check to be exercised at all. Do not revert this to
# [NOT STARTED].
# ===========================================================================
plan_c27="$WORKDIR/plan_c27.md"
cat > "$plan_c27" <<EOF
## Goals & Non-Goals

- **Goal Polarity**: refutation

**Goals**:

- \`probeTheorem\` -- must be absent from the resolved source roots; this plan's own Files to
  modify block below deliberately names a probe file that declares it, proving refutation
  polarity does not widen into it (Decision D6).

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Fixture [COMPLETED]

**Files to modify**:
- \`$WORKDIR/probe/Probe.lean\` - the probe fixture (pins the identifier that must be ABSENT)
EOF
out=$(bash "$TOOL_SRC" "$plan_c27" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] probeTheorem' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C27 (Decision D6): refutation polarity is unaffected by the plan-derived widening -- a probe file pinning the must-be-absent identifier is not read as a presence"
else
  fail "C27: expected [OK] probeTheorem and passed under refutation polarity, got rc=$rc: $out"
fi

# ===========================================================================
# Case C28: a structure FIELD present only in the widened probe file resolves through
# find_field_files's OWN widened grep (the bare-NAME branch), not by reaching the result through
# find_decl_files.
# NOTE: this fixture's "### Phase 1: Fixture" heading is marked [COMPLETED], not left at its
# authored [NOT STARTED], because this case pins find_field_files's own widened grep, not
# plan-completion gating -- the fixture plan must read as complete for the MUST-EXIST branch to
# be reached at all. Do not revert this to [NOT STARTED].
# ===========================================================================
plan_c28="$WORKDIR/plan_c28.md"
cat > "$plan_c28" <<EOF
## Goals & Non-Goals

**Goals**:

- \`probeField\` -- a structure field declared only in the probe fixture outside the resolved
  source roots.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Fixture [COMPLETED]

**Files to modify**:
- \`$WORKDIR/probe/Probe.lean\` - the probe fixture
EOF
out=$(bash "$TOOL_SRC" "$plan_c28" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] probeField — found as a structure/class field' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C28: a structure field present only in a widened probe file resolves through find_field_files's own widened grep, passed"
else
  fail "C28: expected [OK] probeField with the structure/class field fragment and passed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C29: the inverted regression for the originating symptom this task exists to fix
# (iss_1793993819916_UOHnrR) -- a multi-phase must-exist plan whose Goals declare an end-state
# deliverable absent from the roots, with one phase closed and one still open, evaluated BEFORE
# completion. Expect `skipped`, exit 0, NOT `failed`: the MUST-EXIST loop must not even run, so
# no `[MISSING]` line appears at all.
# ===========================================================================
plan_c29="$WORKDIR/plan_c29.md"
cat > "$plan_c29" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `endStateDecl` -- produced only by this plan's final phase, not yet reached.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Earlier Work [COMPLETED]

### Phase 2: Final Phase (Not Yet Run) [NOT STARTED]
EOF
out=$(bash "$TOOL_SRC" "$plan_c29" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^COMPLIANCE_CHECK: skipped (plan not yet complete: 1/2 phases closed' \
   && ! echo "$out" | grep -q '\[MISSING\]' && ! echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C29: an end-state deliverable absent from the roots is reported skipped, not failed, while a conforming phase heading is still open -- inverted regression for iss_1793993819916_UOHnrR"
else
  fail "C29: expected a skipped (plan not yet complete: 1/2 phases closed...) verdict with no [MISSING] line and no failed verdict, got rc=$rc: $out"
fi

# ===========================================================================
# Case C30: companion to C29, proving the gate withholds rather than weakens the verdict -- the
# SAME plan with every phase heading now [COMPLETED] and the goal still absent. Expect
# `[MISSING]` and `failed`, exit 1. Without this case the change would be indistinguishable from
# disabling the check.
# ===========================================================================
plan_c30="$WORKDIR/plan_c30.md"
cat > "$plan_c30" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `endStateDecl` -- produced only by this plan's final phase, not yet reached.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Earlier Work [COMPLETED]

### Phase 2: Final Phase (Not Yet Run) [COMPLETED]
EOF
out=$(bash "$TOOL_SRC" "$plan_c30" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[MISSING\] endStateDecl' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$'; then
  pass "C30: a genuinely diverged plan at a fully-closed phase set still fails -- proves the gate withholds the verdict rather than weakening it"
else
  fail "C30: expected [MISSING] endStateDecl and failed once every phase heading is closed, got rc=$rc: $out"
fi

# ===========================================================================
# Case C31: a must-exist plan with NO '## Implementation Phases' section at all (zero conforming
# phase headings), goal present and satisfied. Expect unchanged `passed`, pinning the TOTAL == 0
# inconclusive fallback -- the "no data, pass through" convention update-task-status.sh's own
# phase-check already applies -- so no legacy plan predating this change acquires a new skip.
# ===========================================================================
plan_c31="$WORKDIR/plan_c31.md"
cat > "$plan_c31" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- a pre-existing declaration, present in the resolved source roots.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_c31" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$' \
   && echo "$out" | grep -q 'NOTE:.*no conforming.*INCONCLUSIVE'; then
  pass "C31: a plan with zero conforming phase headings keeps its exact pre-change passed verdict, pinning the TOTAL == 0 inconclusive fallback"
else
  fail "C31: expected [OK] comm, passed, and the TOTAL==0 inconclusive NOTE, got rc=$rc: $out"
fi

# ===========================================================================
# Case C32: a must-exist plan carrying a non-conforming phase heading (`### Phase 3a:`) alongside
# a conforming one, goal absent. Expect `[MISSING]` and `failed` still, with the named NOTE --
# pinning the INCONCLUSIVE branch as proceeding unconditionally rather than silently skipping a
# check that should run.
# ===========================================================================
plan_c32="$WORKDIR/plan_c32.md"
cat > "$plan_c32" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `missingGoal2` -- genuinely absent from the resolved source roots.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Setup [COMPLETED]

### Phase 3a: Oops [NOT STARTED]
EOF
out=$(bash "$TOOL_SRC" "$plan_c32" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[MISSING\] missingGoal2' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$' \
   && echo "$out" | grep -q 'NOTE:.*non-conforming phase heading.*INCONCLUSIVE'; then
  pass "C32: a non-conforming phase heading alongside a conforming one still reaches the MUST-EXIST branch and fails, with the named NOTE -- never a silent skip"
else
  fail "C32: expected [MISSING] missingGoal2, failed, and the non-conforming-heading NOTE, got rc=$rc: $out"
fi

# ===========================================================================
# Case C33: a refutation-polarity plan with an open (NOT STARTED) phase heading. Expect
# unaffected `passed` behaviour -- pinning that the plan-completion gate is conditioned on
# must-exist polarity only and never reaches the refutation branch, even when phase headings are
# incomplete. A `skipped (plan not yet complete...)` line appearing here would mean the gate
# leaked into the wrong branch.
# ===========================================================================
plan_c33="$WORKDIR/plan_c33.md"
cat > "$plan_c33" <<'EOF'
## Goals & Non-Goals

- **Goal Polarity**: refutation

**Goals**:

- `refuteGoal` -- must be absent; the gate must not reach the refutation branch despite an open
  phase heading below.

**Non-Goals**:

- None.

## Implementation Phases

### Phase 1: Setup [NOT STARTED]
EOF
out=$(bash "$TOOL_SRC" "$plan_c33" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] refuteGoal' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$' \
   && ! echo "$out" | grep -q 'plan not yet complete'; then
  pass "C33: refutation polarity with an open phase heading is unaffected by the plan-completion gate, proving it never reaches the refutation branch"
else
  fail "C33: expected [OK] refuteGoal and passed with no plan-not-yet-complete skip text, got rc=$rc: $out"
fi

# ===========================================================================
# Case C34: with LEAN_PLAN_COMPLIANCE_PHASE_LIB pointed at a nonexistent path, C29's own fixture
# returns to today's unconditional MUST-EXIST outcome -- [MISSING], failed, exit 1 -- with no
# hard bash error beyond the single fail-soft NOTE, pinning the resolution ladder as a
# degradation, not a crash, mirroring the existing harvester-unresolvable case (C26).
# ===========================================================================
out=$(LEAN_PLAN_COMPLIANCE_PHASE_LIB=/nonexistent/phase-heading-patterns.sh bash "$TOOL_SRC" "$plan_c29" "$ROOT" 2>&1)
rc=$?
note_lines=$(echo "$out" | grep -c 'lean-plan-compliance-check.sh: NOTE:')
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^  \[MISSING\] endStateDecl' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: failed$' && [ "$note_lines" -eq 1 ]; then
  pass "C34: LEAN_PLAN_COMPLIANCE_PHASE_LIB pointed at a nonexistent path degrades to the unconditional [MISSING]/failed outcome with exactly one fail-soft NOTE"
else
  fail "C34: expected [MISSING] endStateDecl, failed, and exactly one NOTE line, got rc=$rc, note_lines=$note_lines: $out"
fi


# ===========================================================================
# Cases C35-C39 pin the MEASURED-PIN ADVISORY (see lean-plan-compliance-check.sh's own header
# comment for the full contract): a `measured` marker with recorded evidence prints no finding
# and the verdict stays `passed` (C35); an `unpinned` marker -- and the same-shaped
# absent-marker default -- each print their own `[ADVISORY: UNMEASURED PIN]` line, still
# `passed` (C36); a `gate-dependent` marker prints `[ADVISORY: GATE-DEPENDENT PIN]`, still
# `passed` (C37); a `measured` marker with NO recorded evidence anywhere in the plan is read
# identically to `unpinned` (C38); and a Goals-prose-harvested plan (no Challenge Statements
# section at all) emits no advisory line regardless of marker-shaped text elsewhere, proving the
# check never fires outside the Challenge-Statements-preferred path (C39, no-false-positive
# negative). All five reuse `comm`, already declared at $ROOT, to avoid a new ROOT fixture.
# ===========================================================================

# Case C35: measured, with evidence recorded via the exact command string in plan prose.
plan_c35="$WORKDIR/plan_c35.md"
cat > "$plan_c35" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.

## Lean Challenge Statements

<!-- lean-challenge-pin-status:measured -->

```lean
theorem comm (n m : Nat) : n + m = m + n := sorry
```

## Decisions

- Ran `lean-challenge-snapshot.sh 999 . --dry-run --compile`; compiled sorry-free, exit 0.
EOF
out=$(bash "$TOOL_SRC" "$plan_c35" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && ! echo "$out" | grep -q 'ADVISORY' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C35: measured pin with recorded evidence prints no advisory finding, passed"
else
  fail "C35: expected [OK] comm, no ADVISORY line, and passed, got rc=$rc: $out"
fi

# Case C36: explicit unpinned marker -> [ADVISORY: UNMEASURED PIN], still passed.
plan_c36="$WORKDIR/plan_c36.md"
cat > "$plan_c36" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.

## Lean Challenge Statements

<!-- lean-challenge-pin-status:unpinned -->

```lean
theorem comm (n m : Nat) : n + m = m + n := sorry
```
EOF
out=$(bash "$TOOL_SRC" "$plan_c36" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && echo "$out" | grep -q '^  \[ADVISORY: UNMEASURED PIN\] comm' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C36: explicit unpinned marker prints [ADVISORY: UNMEASURED PIN], still passed"
else
  fail "C36: expected [OK] comm, an UNMEASURED PIN advisory, and passed, got rc=$rc: $out"
fi

# Case C37: gate-dependent marker -> [ADVISORY: GATE-DEPENDENT PIN], still passed.
plan_c37="$WORKDIR/plan_c37.md"
cat > "$plan_c37" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.

## Lean Challenge Statements

<!-- lean-challenge-pin-status:gate-dependent -->

```lean
theorem comm (n m : Nat) : n + m = m + n := sorry
```
EOF
out=$(bash "$TOOL_SRC" "$plan_c37" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && echo "$out" | grep -q '^  \[ADVISORY: GATE-DEPENDENT PIN\] comm' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C37: gate-dependent marker prints [ADVISORY: GATE-DEPENDENT PIN], still passed"
else
  fail "C37: expected [OK] comm, a GATE-DEPENDENT PIN advisory, and passed, got rc=$rc: $out"
fi

# Case C38: measured marker with NO recorded evidence anywhere in the plan -> read identically
# to unpinned, per plan-format.md's "Measured, Unpinned, and Gate-Dependent Pins" subsection.
plan_c38="$WORKDIR/plan_c38.md"
cat > "$plan_c38" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition.

**Non-Goals**:

- None.

## Lean Challenge Statements

<!-- lean-challenge-pin-status:measured -->

```lean
theorem comm (n m : Nat) : n + m = m + n := sorry
```
EOF
out=$(bash "$TOOL_SRC" "$plan_c38" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && echo "$out" | grep -q '^  \[ADVISORY: UNMEASURED PIN\] comm' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C38: measured marker with no recorded evidence anywhere in the plan is read identically to unpinned"
else
  fail "C38: expected [OK] comm, an UNMEASURED PIN advisory (measured-without-evidence), and passed, got rc=$rc: $out"
fi

# Case C39 (no-false-positive negative): a Goals-prose-harvested plan (no Challenge Statements
# section at all -- same shape as C21) never emits a pin-status advisory, even though it
# incidentally carries marker-shaped text in unrelated prose.
plan_c39="$WORKDIR/plan_c39.md"
cat > "$plan_c39" <<'EOF'
## Goals & Non-Goals

**Goals**:

- `comm` -- commutativity of addition. Unrelated prose mentioning
  lean-challenge-pin-status:measured as plain text, not a real marker.

**Non-Goals**:

- None.
EOF
out=$(bash "$TOOL_SRC" "$plan_c39" "$ROOT" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  \[OK\] comm' \
   && ! echo "$out" | grep -q 'ADVISORY' \
   && echo "$out" | grep -q '^COMPLIANCE_CHECK: passed$'; then
  pass "C39 (no-false-positive negative): a Goals-prose-harvested plan with no Challenge Statements section never emits a pin-status advisory"
else
  fail "C39: expected [OK] comm, no ADVISORY line, and passed, got rc=$rc: $out"
fi

echo ""
echo "================================================================================"
echo "Results: $PASSED passed, $FAILED failed"
echo "================================================================================"

[ "$FAILED" -eq 0 ] && exit 0 || exit 1
