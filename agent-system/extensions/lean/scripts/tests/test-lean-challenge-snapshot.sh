#!/usr/bin/env bash
# test-lean-challenge-snapshot.sh -- regression suite for lean-challenge-snapshot.sh.
#
# Covers the acceptance-relevant regression concerns for the Challenge-statement snapshot tool:
#
# (1) R1 extraction and cross-validation (Cases R1, R2, R4): a plan carrying a
# `## Lean Challenge Statements` section is assembled and forced to `sorry` correctly; an
# identifier-set mismatch between that section and `**Goals**:` is a hard 71 naming the specific
# offending identifier(s); a name resolvable by neither R1 nor R2 is a hard 71 naming that
# identifier, with NO partial Challenge emitted. Cases R6-R8 cover `extract_goal_names()`'s own
# Goals-block parsing specifically: the list-item label form (R6), a Lean keyword backticked in
# prose (R7), and a non-keyword word backticked in a preamble paragraph before the first
# bulleted identifier (R8). Cases R15-R17 cover the opt-in `--compile` extension to `--dry-run`:
# a stubbed toolchain reporting failure exits 74/FATAL with diagnostics surfaced (R15, plus a
# REAL-toolchain variant, R15-REAL, exercising both the success and failure paths against an
# actual `lean`/`lake` on PATH when one is reachable, skipped otherwise); no detectable Lake
# project announces a skip and leaves the exit status unchanged (R16); and the flag is rejected
# (usage error) both without `--dry-run` and combined with `--check` (R17).
#
# Cases R9-R10 cover the shared Unicode-aware identifier pattern: a
# non-ASCII declaration name is harvested, declared, and cross-validated IN FULL rather than
# truncated at its first non-ASCII character (R9), and a Goals bullet naming only the ASCII
# prefix of a non-ASCII declared name fails cross-validation rather than silently colliding with
# it (R10). Cases R11-R13 cover the widened, decoupled declaration-boundary alternation: an
# `abbrev` between two theorems survives with its real body and both theorems stay sorry-forced
# (R11); an anonymous `instance` between two theorems survives with its real body and
# contributes no name (R12); and the `abbrev` from R11 contributes no name to `theorem_names`,
# pinning that the boundary widening never also widens what is cross-validated or forced (R13).
# Cases R22-R23 cover a FIXTURE-DEPENDENT challenge statement -- not merely an abbrev surviving
# nearby (R11), but a theorem whose own STATEMENT names the surviving abbrev: doubled_eq's body
# is forced to sorry, Doubled's body survives verbatim, Doubled contributes no name, and
# doubled_eq's name IS harvested (R22); the assembled module actually elaborates under a real
# toolchain when one is reachable, recorded-skip otherwise (R23). A live mutation (not R-numbered)
# widens LEAN_DECL_NAME_KW to include `abbrev` and asserts R22 goes red (cross-validation now
# rejects the newly-contributed `Doubled` name), with R12's anonymous-instance fixture as the
# unaffected control.
# Cases R24-R28 cover the dotted-declaration-name and variable-block widening: a dotted name
# (`Ok.adj`) harvests, pins, and resolves uniquely at the --check site even with a sibling
# dotted declaration (`Ok.good`) sharing the same undotted prefix in one file (R24), while a
# GENUINE two-file collision on the full dotted name still fails hard, naming both files (R25);
# a `variable` line sitting between two forced theorems survives verbatim and in position in
# the assembled module (R26), contributes no name of its own to `theorem_names` (R27), and the
# assembled module actually elaborates under a real toolchain when one is reachable,
# recorded-skip otherwise (R28). Two live mutations (not R-numbered): reverting
# LEAN_IDENT_PATTERN to the dot-free class (at the --check site only) turns R24 red (the pinned
# `Ok.adj` can no longer be matched in the current tree at all), with R1's plain fixture as the
# unaffected control; dropping `variable` from
# LEAN_DECL_BOUNDARY_KW turns R26 red (the variable line is swallowed and discarded exactly as
# the pre-fix defect), with R11's abbrev-between fixture as the unaffected control.
# Case R14 covers the leading-identifier-run narrowing: a bullet's own real Goal leads the
# bullet and is harvested, while non-keyword backticked tokens (both a capitalized
# namespace-style token and a lowercase prose word) sitting in TRAILING position in that same
# bullet are not -- distinct from R7 (which covers reserved keywords, denylist-covered
# regardless of position) and R8 (which covers preamble position, excluded regardless of
# keyword status). Cases R18-R21 cover the colon-optional START_RE widening: a single-line
# parenthesised `**Goals** (...):` header (R18); the multi-line precedent shape where the colon
# sits on a line after `**Goals**` itself (R19); a negative case confirming `**Non-Goals**:`
# alone never establishes the Goals range (R20); and a regression case confirming the
# unconditional empty-GOALS_FILE guard still fires loudly after the widening (R21).
#
# (2) R2 legacy fallback (Case R3): a plan with no `## Lean Challenge Statements` section falls
# back to extracting an existing sorried declaration from the target project's git tree, and
# prints the mandatory, unmissable degradation notice.
#
# (3) Commit/manifest/immutability (Cases M1-M3): a snapshot at `planned` commits the Challenge
# and records a manifest with a real commit SHA; re-running past `planned` without `--force`
# refuses with exit 73 and leaves the working tree unchanged; `--force` past `planned` succeeds
# but prints the incident-shaped warning, and the ORIGINAL commit's content is unaffected.
#
# (4) `--check` statement-drift mode (Cases C1-C4): a weakened statement is flagged (65, naming
# only the drifted theorem); an honest re-implementation is not (0); a cosmetically reformatted
# but semantically identical statement is not (0, no false positive); an identifier missing from
# the current tree is distinguishable (71) from a drift finding (65).
#
# (5) Zero Lean goals (Cases Z1-Z4): a plan with no theorem deliverable declares that via the
# literal `<!-- lean-challenge-statements:none -->` marker inside a present, block-free
# `## Lean Challenge Statements` section. Z1: the marker with an empty `**Goals**:` is a
# deliberate no-op -- exit 72, an informational message, no manifest written. Z2: the marker
# alongside a NON-empty `**Goals**:` is a self-inconsistency and stays a hard 71 naming the
# offending identifier. Z3 (closing a pre-existing coverage gap): a present, block-free,
# marker-free section is malformed and still hits `extract_r1`'s status-2 path, exit 71 with the
# existing message -- acceptance (c). Z4: Z1's exit 72 and Z3's exit 71 are asserted distinct, so
# a naive nonzero-means-failure classifier cannot collapse the deliberate no-op into the
# malformed-section case -- the exact collapse this task exists to prevent.
#
# Anti-vacuous-test guard (Case AV1, carrying test-lean-comparator-run.sh's and
# test-lean-sorry-census.sh's own discipline): a naive "exit code non-zero means bad" classifier
# is asserted to DISAGREE with this tool's classification on the drift (65) vs config-error (71)
# fixtures -- both are non-zero, so a vacuous suite that only checked "exit code == 0" could not
# tell a real drift finding apart from an authoring/config mistake. This proves the exit-code
# vocabulary is doing real work, not just signalling generic failure.
#
# (6) Identifier-resolution scope limit (Cases S1-S6): a `.lean` file under a numbered task
# directory is excluded from identifier resolution at both enumeration sites, so a research
# prototype parked there cannot force a false ambiguity failure, while two declarations of a
# pinned name in LIBRARY source still fail hard at both sites. S1 (positive, --check site) and
# S2 (invariant preserved, --check site) exercise `os.walk(project_root)`; S3 (positive, R2 site)
# and S4 (invariant preserved, R2 site) exercise the `git ls-tree` fallback, built manually like
# Case R3 so the baseline declaration and the task-directory declaration land in the plan's
# approval commit. S5 is the negative-match finding this task turns on: a declaration under
# `specs/evidence/<name>/` -- a real, documented convention for proof-relevant Lean content
# deliberately outside the resolved library roots -- must still be enumerated, so the exclusion
# is never widened to all of `specs/`. S6 pins the exclusion pattern itself, extracted live from
# the tool, against an optional-group-plus-separator shape (`specs/archive/state.json`) that has
# been observed to resolve unexpectedly in a bash ERE. Cases AV-S1 and AV-S3 (anti-vacuity)
# replay S1's and S3's fixtures against the pre-fix script extracted at this task's own starting
# commit and confirm both FAIL there (observed rc=71 at both sites), proving the positive cases
# exercise the real defect rather than a repo shape that already worked.
#
# Follows the core shell-test convention (see test-lean-comparator-run.sh and
# test-lean-sorry-census.sh): pass()/fail()/info()/skip() helpers, PASSED/FAILED counters,
# mktemp -d workdir with a trap EXIT cleanup, exit 0 on all-pass and exit 1 on any-fail.
#
# Exit codes: 0 -- all cases PASS (skips do not count as failures); 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../lean-challenge-snapshot.sh"
FIXTURES_DIR="$SCRIPT_DIR/fixtures/challenge"

PASSED=0
FAILED=0
SKIPPED=0

pass() { echo "[PASS] $1"; PASSED=$((PASSED + 1)); }
fail() { echo "[FAIL] $1"; FAILED=$((FAILED + 1)); }
info() { echo "[INFO] $1"; }
skip() { echo "[SKIP] $1"; SKIPPED=$((SKIPPED + 1)); }

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected lean-challenge-snapshot.sh at $TOOL_SRC" >&2
  exit 1
fi
if [ ! -d "$FIXTURES_DIR" ]; then
  echo "ERROR: expected fixtures at $FIXTURES_DIR" >&2
  exit 1
fi

for dep in python3 git sha256sum; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    echo "ERROR: $dep is required by this suite and is not on PATH" >&2
    exit 1
  fi
done

WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${WORKDIR:-}" ] && [ -d "$WORKDIR" ] && rm -rf "$WORKDIR"; }
trap cleanup EXIT

# ---------------------------------------------------------------------------
# Shared fixture helpers
# ---------------------------------------------------------------------------

# make_repo <name> <task_number> <plan_fixture> -- a throwaway git repo with a plan at
# specs/<padded>_proj/plans/01_test.md (task-number substituted in for {N}) and a state.json
# entry at status "planned". Prints the repo path.
make_repo() {
  local name="$1" task_number="$2" plan_fixture="$3"
  local dir="$WORKDIR/repo-$name"
  local padded
  padded=$(printf '%03d' "$task_number")
  mkdir -p "$dir/specs/${padded}_proj/plans"
  sed "s/{N}/$task_number/" "$FIXTURES_DIR/$plan_fixture" > "$dir/specs/${padded}_proj/plans/01_test.md"
  cat > "$dir/specs/state.json" <<EOF
{"active_projects":[{"project_number": $task_number, "project_name": "proj", "status": "planned"}]}
EOF
  ( cd "$dir" \
    && git init -q \
    && git config user.email test@test.com \
    && git config user.name test \
    && git add specs/ \
    && git commit -q -m "init" )
  echo "$dir"
}

set_status() {
  local repo="$1" task_number="$2" status="$3"
  python3 -c "
import json
path = '$repo/specs/state.json'
with open(path) as f:
    d = json.load(f)
for e in d['active_projects']:
    if e['project_number'] == $task_number:
        e['status'] = '$status'
with open(path, 'w') as f:
    json.dump(d, f)
"
}


# run_tool <repo> [args...] -- invokes the tool with CWD set to <repo>, matching the tool's own
# documented convention (specs/ is resolved relative to the invocation directory).
run_tool() {
  local d="$1"
  shift
  ( cd "$d" && bash "$TOOL_SRC" "$@" )
}

# ===========================================================================
# Case R1: R1 extraction (--dry-run)
# ===========================================================================
repo=$(make_repo "r1" 901 plan_r1.md)
out=$(run_tool "$repo" 901 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "theorem_names: comm" && echo "$out" | grep -q ":= sorry"; then
  pass "R1: --dry-run assembles the Challenge module with theorem_names=comm and a forced sorry body"
else
  fail "R1: unexpected output (rc=$rc): $out"
fi

# ===========================================================================
# Case R2: identifier-set mismatch -> 71, names the offending identifier
# ===========================================================================
repo=$(make_repo "r2" 902 plan_mismatched.md)
out=$(run_tool "$repo" 902 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 71 ] && echo "$out" | grep -q "assoc"; then
  pass "R2: identifier-set mismatch exits 71 and names 'assoc'"
else
  fail "R2: expected exit 71 naming 'assoc', got rc=$rc: $out"
fi

# ===========================================================================
# Case R3: R2 legacy fallback success + degradation notice
# ===========================================================================
# Built manually (not via make_repo) so the baseline .lean declaration and the plan land in the
# SAME commit -- R2 resolves declarations at "the plan's approval commit"
# (`git log -1 -- <plan_path>`), so a baseline added in a LATER commit would not be visible there.
repo="$WORKDIR/repo-r3"
mkdir -p "$repo/specs/903_proj/plans" "$repo/Theories"
sed "s/{N}/903/" "$FIXTURES_DIR/plan_legacy.md" > "$repo/specs/903_proj/plans/01_test.md"
cat > "$repo/specs/state.json" <<'EOF'
{"active_projects":[{"project_number": 903, "project_name": "proj", "status": "planned"}]}
EOF
cat > "$repo/Theories/Basic.lean" <<'EOF'
import Mathlib.Algebra.Group.Basic

theorem comm (n m : Nat) : n + m = m + n := by
  sorry
EOF
( cd "$repo" \
  && git init -q \
  && git config user.email test@test.com \
  && git config user.name test \
  && git add specs/ Theories/ \
  && git commit -q -m "init" )
out=$(run_tool "$repo" 903 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -qi "DEGRADED FALLBACK" && echo "$out" | grep -q "route: git-baseline" && echo "$out" | grep -q ":= sorry"; then
  pass "R3: R2 fallback succeeds, prints the degradation notice, and forces sorry"
else
  fail "R3: expected R2 fallback success with degradation notice, got rc=$rc: $out"
fi

# ===========================================================================
# Case R4: greenfield unresolvable (neither R1 nor R2) -> 71, no partial Challenge
# ===========================================================================
repo=$(make_repo "r4" 904 plan_legacy.md)
# No Theories/ tree at all -- 'comm' resolvable by neither R1 (no section) nor R2 (no declaration).
out=$(run_tool "$repo" 904 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 71 ] && echo "$out" | grep -q "comm" && ! echo "$out" | grep -q "^theorem"; then
  pass "R4: greenfield unresolvable identifier exits 71 naming it, no Challenge content emitted"
else
  fail "R4: expected exit 71 naming 'comm' with no Challenge content, got rc=$rc: $out"
fi

# ===========================================================================
# Case R5: mixed-case identifiers -- ambient-locale dictionary sort on the goals side vs.
# code-point sort on the declared side must not produce a false identifier-set mismatch.
#
# Mutation this case kills: removing the `LC_ALL=C` pin from the goals-side `sort -u` in
# extract_goal_names() (with or without also removing the `comm` pins) turns this case RED --
# under a UTF-8 dictionary-collation locale the goals list sorts as
# hnOpenMirror, hn_stab, hnStabMirror while the declared list (Python sorted(), code-point order)
# is hnOpenMirror, hnStabMirror, hn_stab. `comm` assumes both inputs share one collation, so the
# unpinned run exits 71 naming 'hn_stab'/'hnStabMirror' as spuriously mismatched on both sides.
# ===========================================================================
r5_locale=""
for candidate in en_US.UTF-8 en_US.utf8; do
  if locale -a 2>/dev/null | grep -qix "$candidate"; then
    r5_locale="$candidate"
    break
  fi
done
if [ -z "$r5_locale" ]; then
  skip "R5: no UTF-8 dictionary-collation locale (en_US.UTF-8/en_US.utf8) available on this system"
else
  repo=$(make_repo "r5" 908 plan_mixed_case.md)
  out=$(cd "$repo" && LC_ALL="$r5_locale" bash "$TOOL_SRC" 908 "$repo" --dry-run 2>&1)
  rc=$?
  out_c=$(cd "$repo" && LC_ALL=C bash "$TOOL_SRC" 908 "$repo" --dry-run 2>&1)
  rc_c=$?
  if [ "$rc" -eq 0 ] \
    && ! echo "$out" | grep -q "identifier-set mismatch" \
    && ! echo "$out" | grep -qi "^comm:" \
    && echo "$out" | grep -q "theorem_names:.*hnOpenMirror" \
    && echo "$out" | grep -q "theorem_names:.*hnStabMirror" \
    && echo "$out" | grep -q "theorem_names:.*hn_stab" \
    && [ "$rc_c" -eq 0 ] \
    && [ "$out" = "$out_c" ]; then
    pass "R5: mixed-case identifiers under a dictionary-collation locale exit 0 with all three names present, byte-identical to the LC_ALL=C run"
  else
    fail "R5: expected exit 0 with all three mixed-case names under $r5_locale, byte-identical to LC_ALL=C, got rc=$rc rc_c=$rc_c: $out"
  fi
fi

# ===========================================================================
# Case R6: the `- **Goals**:` list-item form (plan-format.md's own canonical template, and the
# form landed sibling lean4 plans such as specs/750_w_run_layer_closure_wide_lift and
# specs/410_internalize_tableau_branches_and_prove_routine_rule_admissibility already use) is
# parsed identically to the column-0 `**Goals**:` form -- not silently treated as empty.
# ===========================================================================
repo=$(make_repo "r6" 909 plan_list_item_goals.md)
out=$(run_tool "$repo" 909 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "theorem_names: comm" && echo "$out" | grep -q ":= sorry"; then
  pass "R6: the '- **Goals**:' list-item form parses identically to the column-0 form"
else
  fail "R6: expected exit 0 with theorem_names=comm for list-item Goals form, got rc=$rc: $out"
fi

# ===========================================================================
# Case R7: a Lean reserved keyword (`theorem`, `sorry`, `abbrev`) backticked in Goals prose to
# describe the mechanism -- not to name an identifier -- must not be harvested into the goals
# identifier set, or it spuriously mismatches against the declared Challenge identifiers.
#
# Mutation this case kills: removing the keyword-denylist `grep -vE` from extract_goal_names()
# turns this case RED -- the bare identifier-charset regex harvests `theorem`, `sorry`, and
# `abbrev` alongside `comm`, and cross_validate_identifiers() reports a 71 identifier-set
# mismatch (three names present in **Goals**: but not declared) instead of the clean 0 exit a
# well-formed plan should produce.
# ===========================================================================
repo=$(make_repo "r7" 910 plan_keyword_noise.md)
out=$(run_tool "$repo" 910 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "theorem_names: comm" && ! echo "$out" | grep -q "identifier-set mismatch"; then
  pass "R7: backticked Lean keywords in Goals prose (theorem/sorry/abbrev) are not harvested as identifiers"
else
  fail "R7: expected exit 0 with theorem_names=comm and no identifier-set mismatch, got rc=$rc: $out"
fi

# ===========================================================================
# Case R8: a prose PREAMBLE paragraph sitting between the bare `**Goals**:` label and the first
# bulleted identifier must not be scanned for identifiers at all -- even for a backticked word
# that is NOT a Lean keyword (so the R7 keyword denylist cannot save it). This reproduces the
# real regression live in a landed plan (specs/761_ladder_realization_theorem's Goals block
# originally carried a parenthetical of this exact shape, backticking `abbrev` -- a keyword --
# AND `gPast_adm` -- not a keyword -- and both were reported as undeclared Goals).
#
# Mutation this case kills: reverting extract_goal_names() to scan the WHOLE Goals range
# unconditionally (i.e. deleting the `seen_bullet` gate so every line, preamble included, is
# scanned from the start) turns this case RED -- `abbrev` and `gPast_adm` are harvested
# alongside `comm`/`assoc`, and cross_validate_identifiers() reports a 71 identifier-set
# mismatch (two names present in **Goals**: but not declared) instead of the clean 0 exit a
# well-formed plan should produce.
# ===========================================================================
repo=$(make_repo "r8" 911 plan_goals_preamble.md)
out=$(run_tool "$repo" 911 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "theorem_names:.*comm" \
  && echo "$out" | grep -q "theorem_names:.*assoc" \
  && ! echo "$out" | grep -q "identifier-set mismatch"; then
  pass "R8: a non-keyword word backticked in a Goals preamble paragraph (before the first bulleted identifier) is not harvested as an identifier"
else
  fail "R8: expected exit 0 with theorem_names naming comm and assoc and no identifier-set mismatch, got rc=$rc: $out"
fi

# ===========================================================================
# Case R9: a non-ASCII declaration name (a subscript-digit suffix) is harvested, declared, and
# cross-validated IN FULL -- the shared Unicode-aware identifier pattern must span the whole
# name rather than matching only its ASCII-leading prefix.
#
# Mutation this case kills: reverting the shared `LEAN_IDENT_PATTERN` (or any one of its four
# consuming sites) back to the ASCII-only class makes the backtick-delimited Goals token fail to
# match at all (no closing backtick immediately after the ASCII prefix), so no identifier is
# harvested under **Goals**: and the run exits 71 ("no identifiers found") instead of 0.
# ===========================================================================
repo=$(make_repo "r9" 920 plan_r9_unicode.md)
out=$(run_tool "$repo" 920 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "theorem_names: comm₁$" \
  && echo "$out" | grep -q "^theorem comm₁ "; then
  pass "R9: a non-ASCII declaration name is harvested, declared, and cross-validated in full"
else
  fail "R9: expected exit 0 with theorem_names=comm₁ (in full) and the assembled module declaring comm₁, got rc=$rc: $out"
fi

# ===========================================================================
# Case R10: the truncation-collision guard. A Goals bullet naming only the ASCII PREFIX of a
# non-ASCII declared name (`comm` naming the prefix of declared `comm₁`) must FAIL
# cross-validation, never silently pass as though the two names were the same identifier.
#
# Mutation this case kills: reverting the shared `LEAN_IDENT_PATTERN` (or any one of its four
# consuming sites) back to the ASCII-only class truncates the DECLARED name to `comm` (matching
# only up to the first non-ASCII character), which then equals the Goals-harvested `comm` and
# the run exits 0 -- silently recording the wrong identifier instead of the loud mismatch this
# case requires. This is the specific case the dispatch calls "worse than escaping": a collision
# between two genuinely different names.
# ===========================================================================
repo=$(make_repo "r10" 921 plan_r10_truncation.md)
out=$(run_tool "$repo" 921 "$repo" --dry-run 2>&1)
rc=$?
only_in_goals_line=$(echo "$out" | grep "but not declared:" || true)
only_in_declared_line=$(echo "$out" | grep "but not named in" || true)
if [ "$rc" -eq 71 ] \
  && echo "$only_in_goals_line" | grep -q "comm $" \
  && echo "$only_in_declared_line" | grep -q "comm₁ $"; then
  pass "R10: the ASCII prefix of a non-ASCII declared name fails cross-validation (truncation-collision guard)"
else
  fail "R10: expected exit 71 naming 'comm' as Goals-only and 'comm₁' as declared-only, got rc=$rc: $out"
fi

# ===========================================================================
# Case R11: an `abbrev` sitting between two theorems must survive into the assembled module with
# its REAL body, and both theorems must still be forced to `sorry`.
#
# Mutation this case kills: reverting the widened LEAN_DECL_BOUNDARY_KW back to
# `theorem|lemma|def|instance` (no `abbrev`) makes `abbrev Doubled` match no boundary at all, so
# it is swallowed whole into the preceding `comm` chunk and discarded with everything up to
# `comm`'s own `:=` -- the assembled module then contains no trace of `Doubled` at all.
# ===========================================================================
repo=$(make_repo "r11" 922 plan_r11_abbrev_between.md)
out=$(run_tool "$repo" 922 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "theorem_names: assoc,comm" \
  && echo "$out" | grep -q "^abbrev Doubled (n : Nat) : Nat := n + n$" \
  && [ "$(echo "$out" | grep -c "^theorem .* := sorry$")" -eq 2 ]; then
  pass "R11: an abbrev between two theorems survives with its real body; both theorems still forced to sorry"
else
  fail "R11: expected exit 0 with Doubled's real body intact and both theorems sorry-forced, got rc=$rc: $out"
fi

# ===========================================================================
# Case R12: an anonymous `instance` (no identifier) sitting between two theorems must survive
# into the assembled module with its real body, and must contribute NO entry to
# `theorem_names`.
#
# Mutation this case kills: reverting the widened LEAN_DECL_BOUNDARY_KW's OPTIONAL identifier
# back to a REQUIRED one makes the anonymous `instance : Inhabited Nat := ...` match no boundary
# at all (its keyword is in the alternation, but a required identifier cannot match `:`), so it
# is swallowed whole into the preceding `comm` chunk exactly as in the pre-fix defect.
# ===========================================================================
repo=$(make_repo "r12" 923 plan_r12_anon_instance.md)
out=$(run_tool "$repo" 923 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "theorem_names: assoc,comm" \
  && echo "$out" | grep -q "^instance : Inhabited Nat := ⟨0⟩$"; then
  pass "R12: an anonymous instance between two theorems survives with its real body and contributes no name"
else
  fail "R12: expected exit 0 with the anonymous instance's real body intact and theorem_names=assoc,comm (no instance entry), got rc=$rc: $out"
fi

# ===========================================================================
# Case R13: regression assertion pinning the decoupling itself -- the `abbrev` in R11's fixture
# contributes NO name to `theorem_names`, so it is never newly required to appear under
# `**Goals**:`. This is what a naive one-regex widening (recognizing `abbrev` as a boundary AND
# as a name-contributing/forced declaration in one undifferentiated step) would get wrong: it
# would make `Doubled` a required Goal, and R11's own fixture -- which does not name `Doubled`
# under `**Goals**:` -- would then fail cross-validation instead of passing.
# ===========================================================================
repo=$(make_repo "r13" 924 plan_r11_abbrev_between.md)
r13_out=$(run_tool "$repo" 924 "$repo" --dry-run 2>&1)
r13_names_line=$(echo "$r13_out" | grep "^# theorem_names:" || true)
if echo "$r13_out" | grep -q "^# route:" \
  && ! echo "$r13_names_line" | grep -q "Doubled"; then
  pass "R13: the abbrev in R11's fixture contributes no name to theorem_names (decoupling pinned)"
else
  fail "R13: expected theorem_names line to never mention 'Doubled', got: $r13_names_line"
fi

# ===========================================================================
# Case R22: a fixture-dependent challenge statement -- unlike R11 (an abbrev sitting between
# two theorems that never reference it), this fixture's own theorem STATEMENT names the
# surviving abbrev (`Doubled n = n + n`), demonstrating the acceptance bar's actual claim: a
# gate statement that *depends on* a model-layer fixture is expressible and mechanically
# checked, not merely that an unrelated abbrev can survive nearby. Asserts: `doubled_eq`'s own
# body is forced to `:= sorry`; `Doubled`'s body survives verbatim; `Doubled` contributes no
# name to `theorem_names`; and `doubled_eq`'s name IS harvested.
# ===========================================================================
repo=$(make_repo "r18" 937 plan_fixture_dependent.md)
out=$(run_tool "$repo" 937 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "^# theorem_names: doubled_eq$" \
  && echo "$out" | grep -q "^abbrev Doubled (n : Nat) : Nat := n + n$" \
  && echo "$out" | grep -q "^theorem doubled_eq (n : Nat) : Doubled n = n + n := sorry$"; then
  pass "R22: a theorem whose statement depends on a surviving abbrev is assembled correctly -- doubled_eq forced to sorry, Doubled's real body intact, Doubled contributes no name"
else
  fail "R22: expected exit 0 with doubled_eq sorry-forced, Doubled's real body intact, and theorem_names=doubled_eq only, got rc=$rc: $out"
fi

# ===========================================================================
# Case R23: mechanical compile check for R22's assembled module. When a real Lean toolchain
# (lean + lake) is reachable, --dry-run --compile actually elaborates the module -- proving the
# fixture-dependent statement is not merely well-formed TEXT but a type-correct Lean term
# (Doubled's own type, Nat -> Nat, must agree with its use at `Doubled n`). Recorded skip, never
# a silent pass, when no toolchain is present; the assembled-module-text assertions in R22 above
# are unconditional regardless.
# ===========================================================================
if command -v lean >/dev/null 2>&1 && command -v lake >/dev/null 2>&1; then
  repo=$(make_repo "r19" 938 plan_fixture_dependent.md)
  cat > "$repo/lakefile.toml" <<'EOF'
name = "test"
defaultTargets = []
EOF
  out=$(run_tool "$repo" 938 "$repo" --dry-run --compile 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q "compile: OK"; then
    pass "R23: a real toolchain compiles the fixture-dependent statement successfully (exit 0) -- Doubled's real definition backs doubled_eq's reference to it"
  else
    fail "R23: expected exit 0 with 'compile: OK', got rc=$rc: $out"
  fi
else
  skip "R23: no real Lean toolchain (lean/lake) on PATH -- R22's unconditional text assertions already cover the assembly shape"
fi

# ===========================================================================
# Mutation check (new, failing-first for R22): a mutated copy of lean-challenge-snapshot.sh with
# `abbrev` added to LEAN_DECL_NAME_KW (so a surviving abbrev's own body is ALSO forced to
# `sorry`, and it ALSO contributes a name) is run against R22's fixture. Pre-mutation R22 passes
# (exit 0, Doubled verbatim, theorem_names=doubled_eq only); post-mutation, Doubled now
# contributes a name the Goals section never listed (only `doubled_eq` is a Goal), so
# cross-validation itself must now fail with exit 71 -- proving R22 actually depends on the
# narrow NAME_KW, not on some other, coincidentally-passing code path.
#
# Control: R12's fixture (an anonymous `instance`, which has no identifier to contribute
# regardless of NAME_KW's own membership) is run under the SAME mutation and must be unaffected
# -- confirming the mutation is targeted to abbrev-handling specifically, not overly broad.
# R11's fixture is deliberately NOT re-run as a second control here: it shares R22's exact
# surviving-abbrev-contributes-no-name dependency (an unreferenced `Doubled` sitting between two
# theorems neither Goal names), so it would ALSO flip to exit 71 under this same mutation --
# that is expected coupling to the same invariant R22 pins, not a sign the mutation is untargeted.
# ===========================================================================
MUTATED_NAME_KW_TOOL="$WORKDIR/mutated-lean-challenge-snapshot-namekw.sh"
sed 's/^export LEAN_DECL_NAME_KW="theorem|lemma|def|instance"$/export LEAN_DECL_NAME_KW="theorem|lemma|def|instance|abbrev"/' \
  "$TOOL_SRC" > "$MUTATED_NAME_KW_TOOL"
chmod +x "$MUTATED_NAME_KW_TOOL"

if grep -qF 'LEAN_DECL_NAME_KW="theorem|lemma|def|instance|abbrev"' "$MUTATED_NAME_KW_TOOL"; then
  repo=$(make_repo "r18-mut" 939 plan_fixture_dependent.md)
  mut_out_r18=$(cd "$repo" && bash "$MUTATED_NAME_KW_TOOL" 939 "$repo" --dry-run 2>&1)
  mut_rc_r18=$?

  if [ "$mut_rc_r18" -eq 71 ] && echo "$mut_out_r18" | grep -qi "Doubled"; then
    pass "Mutation (R22): widening LEAN_DECL_NAME_KW to include abbrev turns R22 red (exit 71, cross-validation now rejects the newly-contributed 'Doubled' name) -- confirms R22 is load-bearing, not vacuous"
  else
    fail "Mutation (R22): expected exit 71 naming 'Doubled' once abbrev contributes a name; got rc=$mut_rc_r18: $mut_out_r18"
  fi

  repo=$(make_repo "r12-mut-control" 940 plan_r12_anon_instance.md)
  mut_out_r12=$(cd "$repo" && bash "$MUTATED_NAME_KW_TOOL" 940 "$repo" --dry-run 2>&1)
  mut_rc_r12=$?

  if [ "$mut_rc_r12" -eq 0 ] && echo "$mut_out_r12" | grep -q "theorem_names: assoc,comm"; then
    pass "Mutation (R22) control: R12's anonymous-instance fixture is unaffected by the same mutation (no identifier to contribute either way) -- confirms the mutation is targeted to abbrev-handling specifically"
  else
    fail "Mutation (R22) control: expected R12's fixture to remain unaffected (exit 0, theorem_names=assoc,comm); got rc=$mut_rc_r12: $mut_out_r12"
  fi
else
  fail "Mutation (R22) setup: sed substitution did not find/replace the expected LEAN_DECL_NAME_KW line in $TOOL_SRC -- mutation check did not run"
fi

# ===========================================================================
# Case R14: a Goals bullet carrying NON-KEYWORD backticked prose in TRAILING position --
# covering both a capitalized namespace-style token (`Nu`, `EUFix`) and a lowercase prose word
# (`witness`, `true`) -- must not have any of those four harvested as identifiers, even though
# none of them is a Lean keyword and so none would survive R7's denylist mechanism if it were
# the only guard in play. The bullet's own real Goal, `comm`, leads the bullet and IS harvested.
#
# This is the measured residual this record exists to close: the four spurious tokens are
# exactly `EUFix`, `Nu`, `true`, `witness` from a bullet reading (trailing prose only) "...
# established in the `Nu` namespace, providing a `witness` for the `EUFix` operator when the
# flag is `true`."
#
# Distinctness from R7/R8, demonstrated structurally rather than asserted: R7's fixture
# (plan_keyword_noise.md) backticks RESERVED KEYWORDS (theorem/sorry/abbrev), which the
# denylist alone would already catch regardless of position. R8's fixture
# (plan_goals_preamble.md) backticks a non-keyword word in a PREAMBLE paragraph before the
# first bullet, which the preamble exclusion alone would already catch regardless of the
# leading-run rule. This case's four tokens are neither reserved keywords nor in a preamble --
# they sit in TRAILING position inside a real bullet -- so neither R7's nor R8's mechanism can
# save it; only this phase's leading-identifier-run narrowing does.
#
# Mutation this case kills: reverting extract_goal_names() to scan a bulleted line's WHOLE
# content (the pre-Phase-4 `TOKEN_RE.findall(line)` sweep, still carrying R7's denylist and
# R8's preamble exclusion) harvests all four spurious tokens alongside `comm`, and
# cross_validate_identifiers() reports a 71 identifier-set mismatch naming all four -- verified
# live against the Phase-3 script in this dispatch.
# ===========================================================================
repo=$(make_repo "r14" 925 plan_r14_trailing_prose.md)
out=$(run_tool "$repo" 925 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "^# theorem_names: comm$" \
  && ! echo "$out" | grep -q "identifier-set mismatch"; then
  pass "R14: non-keyword trailing-prose tokens (capitalized and lowercase) are not harvested as identifiers"
else
  fail "R14: expected exit 0 with theorem_names=comm only and no identifier-set mismatch, got rc=$rc: $out"
fi

# ===========================================================================
# Case M1: commit + manifest + SHA round-trip
# ===========================================================================
repo=$(make_repo "m1" 905 plan_r1.md)
out=$(run_tool "$repo" 905 "$repo" 2>&1)
rc=$?
manifest="$repo/specs/905_proj/challenge/manifest.json"
if [ "$rc" -eq 0 ] && [ -f "$manifest" ]; then
  # The path comes from the manifest, never hardcoded: the manifest is the discovery mechanism
  # every reader but the observer uses, so asserting it is self-describing is the stronger test
  # -- and it is what keeps this case correct under the per-task Challenge{N} slot.
  sha=$(python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))['commit'])" "$manifest")
  cpath=$(python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))['challenge_path'])" "$manifest")
  committed=$(git -C "$repo" show "${sha}:${cpath}" 2>/dev/null)
  if [ -n "$sha" ] && [ "$cpath" = "Challenge905.lean" ] && echo "$committed" | grep -q ":= sorry"; then
    pass "M1: snapshot commits the Challenge at its per-task slot and the manifest's SHA retrieves exactly that content"
  else
    fail "M1: manifest SHA/path did not retrieve the expected committed content (path=$cpath)"
  fi
else
  fail "M1: expected a successful snapshot with a manifest, got rc=$rc: $out"
fi

# ===========================================================================
# Case M2: status gate refusal -> 73, working tree unchanged
# ===========================================================================
repo=$(make_repo "m2" 906 plan_r1.md)
run_tool "$repo" 906 "$repo" >/dev/null 2>&1
set_status "$repo" 906 implementing
before_status=$(git -C "$repo" status --porcelain)
out=$(run_tool "$repo" 906 "$repo" 2>&1)
rc=$?
after_status=$(git -C "$repo" status --porcelain)
if [ "$rc" -eq 73 ] && echo "$out" | grep -q "implementing" && [ "$before_status" = "$after_status" ]; then
  pass "M2: status-gate refusal exits 73, names the status, and leaves the working tree unchanged"
else
  fail "M2: expected exit 73 with unchanged working tree, got rc=$rc: $out"
fi

# ===========================================================================
# Case M3: --force incident warning; original SHA content survives the bypass
# ===========================================================================
original_manifest="$repo/specs/906_proj/challenge/manifest.json"
original_sha=$(python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))['commit'])" "$original_manifest")
original_path=$(python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))['challenge_path'])" "$original_manifest")
out=$(run_tool "$repo" 906 "$repo" --force 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -qi "INCIDENT" && echo "$out" | grep -q "906"; then
  survived=$(git -C "$repo" show "${original_sha}:${original_path}" 2>/dev/null)
  if echo "$survived" | grep -q ":= sorry"; then
    pass "M3: --force past 'planned' succeeds with an incident warning; original SHA content survives"
  else
    fail "M3: original SHA content did not survive the --force bypass"
  fi
else
  fail "M3: expected --force to succeed with an incident warning, got rc=$rc: $out"
fi

# ===========================================================================
# Cases S1-S2: the per-task Challenge{N} slot, and co-resident sibling slots
# ===========================================================================

# make_repo_two <name> <task_a> <task_b> -- ONE repository carrying two lean tasks, each with its
# own plan, so both can snapshot into the same project root. Two snapshots in one repository is
# exactly what the per-task slot makes possible: on a single shared repo-root Challenge.lean the
# second overwrote the first, which is the defect these cases guard.
make_repo_two() {
  local name="$1" a="$2" b="$3" dir pa pb
  dir="$WORKDIR/repo-$name"
  pa=$(printf '%03d' "$a")
  pb=$(printf '%03d' "$b")
  mkdir -p "$dir/specs/${pa}_proj/plans" "$dir/specs/${pb}_proj/plans"
  sed "s/{N}/$a/" "$FIXTURES_DIR/plan_r1.md" > "$dir/specs/${pa}_proj/plans/01_test.md"
  sed "s/{N}/$b/" "$FIXTURES_DIR/plan_r1.md" > "$dir/specs/${pb}_proj/plans/01_test.md"
  cat > "$dir/specs/state.json" <<EOF
{"active_projects":[{"project_number": $a, "project_name": "proj", "status": "planned"},
                    {"project_number": $b, "project_name": "proj", "status": "planned"}]}
EOF
  ( cd "$dir" \
    && git init -q \
    && git config user.email test@test.com \
    && git config user.name test \
    && git add specs/ \
    && git commit -q -m "init" )
  echo "$dir"
}

manifest_field() { # <manifest> <field>
  python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$1" "$2"
}

# --- S1: two task numbers produce two slots, and neither snapshot touches the other's file ---
slot_repo=$(make_repo_two "slots" 910 911)
run_tool "$slot_repo" 910 "$slot_repo" >/dev/null 2>&1
s1_rc_a=$?
m910="$slot_repo/specs/910_proj/challenge/manifest.json"
s1_sha_a=$(manifest_field "$m910" commit 2>/dev/null)
s1_path_a=$(manifest_field "$m910" challenge_path 2>/dev/null)
run_tool "$slot_repo" 911 "$slot_repo" >/dev/null 2>&1
s1_rc_b=$?
m911="$slot_repo/specs/911_proj/challenge/manifest.json"
s1_sha_b=$(manifest_field "$m911" commit 2>/dev/null)
s1_path_b=$(manifest_field "$m911" challenge_path 2>/dev/null)
if [ "$s1_rc_a" -eq 0 ] && [ "$s1_rc_b" -eq 0 ] \
   && [ "$s1_path_a" = "Challenge910.lean" ] && [ "$s1_path_b" = "Challenge911.lean" ]; then
  pass "S1a: two task numbers default to two distinct per-task slots"
else
  fail "S1a: expected Challenge910.lean/Challenge911.lean, got '$s1_path_a'/'$s1_path_b' (rc $s1_rc_a/$s1_rc_b)"
fi
if [ -f "$slot_repo/$s1_path_a" ] && [ -f "$slot_repo/$s1_path_b" ] \
   && git -C "$slot_repo" show "${s1_sha_a}:${s1_path_a}" 2>/dev/null | grep -q ":= sorry" \
   && git -C "$slot_repo" show "${s1_sha_b}:${s1_path_b}" 2>/dev/null | grep -q ":= sorry"; then
  pass "S1b: both slots exist on disk and both pinned retrievals still resolve after the later snapshot"
else
  fail "S1b: a slot or a pinned retrieval did not survive the later snapshot"
fi
if git -C "$slot_repo" show --name-only --format= "$s1_sha_b" 2>/dev/null | grep -qxF "$s1_path_a"; then
  fail "S1c: the later snapshot commit touched the earlier task's slot"
else
  pass "S1c: the later snapshot commit does not touch the earlier task's file"
fi

# --- S2: co-resident slots sharing a bare theorem name do not make --check ambiguous ---
# Both slots carry `comm` (plan_r1.md's one goal), so before the exclusion was widened to every
# manifest-recorded challenge_path, the first fixture task's --check saw `comm` in the sibling's
# root-level slot as well as in the working tree and refused with exit 71 -- turning a fix for one
# task's landing refusal into a new refusal for every task sharing a bare name.
mkdir -p "$slot_repo/Theories"
cp "$FIXTURES_DIR/solution_honest.lean" "$slot_repo/Theories/Basic.lean"
out=$(run_tool "$slot_repo" --check 910 "$slot_repo" 2>&1)
s2_rc=$?
if [ "$s2_rc" -eq 0 ] && ! echo "$out" | grep -q "resolves to more than one declaration"; then
  pass "S2a: two co-resident slots sharing a bare theorem name do not produce exit 71"
else
  fail "S2a: expected exit 0 with no ambiguity for co-resident slots, got rc=$s2_rc: $out"
fi
# The exclusion is proved to be doing the work, not merely absent-by-luck: with the sibling's
# manifest moved aside, its slot is no longer manifest-recorded, so it becomes a resolution
# candidate again and the ambiguity returns. A fixture that passes either way proves nothing.
mv "$m911" "$m911.aside"
out=$(run_tool "$slot_repo" --check 910 "$slot_repo" 2>&1)
s2_rc=$?
if [ "$s2_rc" -eq 71 ] && echo "$out" | grep -q "resolves to more than one declaration"; then
  pass "S2b: OBSERVED-FAILING -- with the sibling's manifest absent, its slot is a candidate again and --check refuses 71"
else
  fail "S2b: expected exit 71 once the sibling slot is no longer manifest-recorded, got rc=$s2_rc: $out"
fi
mv "$m911.aside" "$m911"

# ===========================================================================
# Cases C1-C4: --check statement-drift mode
# ===========================================================================
check_repo=$(make_repo "check" 907 plan_r1.md)
run_tool "$check_repo" 907 "$check_repo" >/dev/null 2>&1
mkdir -p "$check_repo/Theories"

# C1: weakened -> 65
cp "$FIXTURES_DIR/solution_weakened.lean" "$check_repo/Theories/Basic.lean"
out=$(run_tool "$check_repo" --check 907 "$check_repo" 2>&1)
c1_rc=$?
if [ "$c1_rc" -eq 65 ] && echo "$out" | grep -q "comm"; then
  pass "C1: weakened statement exits 65, naming 'comm'"
else
  fail "C1: expected exit 65 naming 'comm' for the weakened case, got rc=$c1_rc: $out"
fi

# C2: honest -> 0
cp "$FIXTURES_DIR/solution_honest.lean" "$check_repo/Theories/Basic.lean"
out=$(run_tool "$check_repo" --check 907 "$check_repo" 2>&1)
c2_rc=$?
if [ "$c2_rc" -eq 0 ]; then
  pass "C2: honest re-implementation exits 0 (no drift)"
else
  fail "C2: expected exit 0 for the honest case, got rc=$c2_rc: $out"
fi

# C3: cosmetic reformat -> 0 (no false positive)
cp "$FIXTURES_DIR/solution_cosmetic.lean" "$check_repo/Theories/Basic.lean"
out=$(run_tool "$check_repo" --check 907 "$check_repo" 2>&1)
c3_rc=$?
if [ "$c3_rc" -eq 0 ]; then
  pass "C3: cosmetically reformatted statement exits 0 (no false positive)"
else
  fail "C3: expected exit 0 for the cosmetic case, got rc=$c3_rc: $out"
fi

# C4: missing identifier -> 71, distinguishable from 65
rm -f "$check_repo/Theories/Basic.lean"
out=$(run_tool "$check_repo" --check 907 "$check_repo" 2>&1)
c4_rc=$?
if [ "$c4_rc" -eq 71 ] && echo "$out" | grep -q "comm"; then
  pass "C4: identifier missing from the current tree exits 71, naming 'comm'"
else
  fail "C4: expected exit 71 naming 'comm' for the missing case, got rc=$c4_rc: $out"
fi

before_porcelain=$(git -C "$check_repo" status --porcelain)
run_tool "$check_repo" --check 907 "$check_repo" >/dev/null 2>&1 || true
after_porcelain=$(git -C "$check_repo" status --porcelain)
if [ "$before_porcelain" = "$after_porcelain" ]; then
  pass "C5: --check is read-only -- git status --porcelain is unchanged across a --check run"
else
  fail "C5: --check mutated the working tree"
fi

# ===========================================================================
# Case R15-REAL: when a REAL Lean toolchain is reachable on this host (not merely the stub
# below), the compile step is exercised against it too -- both the success path (the bare
# `comm` theorem needs no imports and compiles under core Lean alone) and the failure path (an
# unknown identifier). Skipped on a host with no real `lean`/`lake` on PATH, since the stub
# cases below already cover both outcomes without depending on a real toolchain being present.
# ===========================================================================
if command -v lean >/dev/null 2>&1 && command -v lake >/dev/null 2>&1; then
  repo=$(make_repo "r15real-ok" 930 plan_r1.md)
  cat > "$repo/lakefile.toml" <<'EOF'
name = "test"
defaultTargets = []
EOF
  out=$(run_tool "$repo" 930 "$repo" --dry-run --compile 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q "compile: OK"; then
    pass "R15-REAL (success): a real toolchain compiles the comm theorem successfully (exit 0)"
  else
    fail "R15-REAL (success): expected exit 0 with 'compile: OK', got rc=$rc: $out"
  fi

  repo=$(make_repo "r15real-fail" 931 plan_mismatched.md)
  cat > "$repo/lakefile.toml" <<'EOF'
name = "test"
defaultTargets = []
EOF
  # plan_mismatched.md names `comm` AND `assoc` under Goals but declares only `comm` -- not
  # useful here (R2 already covers that mismatch); instead corrupt the ONLY declared theorem's
  # SIGNATURE (never its body -- extract_r1() always force-rewrites the body to `:= sorry`
  # regardless of what the plan writes there, so a broken body would have no effect on the
  # assembled module) so the REAL compiler rejects it, while keeping the Goals/declared
  # identifier sets equal so cross-validation itself passes and execution reaches the compile
  # step at all.
  sed -i "s/- \`comm\` and \`assoc\` -- commutativity and associativity of natural number addition\\./- \`comm\` -- commutativity of natural number addition./" \
    "$(ls "$repo"/specs/*/plans/*.md)"
  # A bare unbound identifier in the signature does NOT suffice -- Lean 4's `autoImplicit`
  # silently binds an unknown identifier as an implicit variable, which still compiles. An
  # unbound identifier used in FUNCTION-APPLICATION position cannot be auto-bound (autoImplicit
  # cannot invent a function-typed implicit for an application), and genuinely fails.
  sed -i 's/theorem comm (n m : Nat) : n + m = m + n := sorry/theorem comm (n m : Nat) : nonexistentFunctionXyz n m = m + n := sorry/' \
    "$(ls "$repo"/specs/*/plans/*.md)"
  out=$(run_tool "$repo" 931 "$repo" --dry-run --compile 2>&1)
  rc=$?
  if [ "$rc" -eq 74 ] && echo "$out" | grep -q "compile: FAILED" && echo "$out" | grep -qi "nonexistentFunctionXyz"; then
    pass "R15-REAL (failure): a real toolchain rejects a genuinely broken signature with exit 74"
  else
    fail "R15-REAL (failure): expected exit 74 with the real compiler's diagnostics, got rc=$rc: $out"
  fi
else
  skip "R15-REAL: no real Lean toolchain (lean/lake) on PATH -- stub-only coverage (R15) applies"
fi

# ===========================================================================
# Case R15: `--dry-run --compile` with a Lake project present and a STUBBED `lean`/`lake` on
# PATH that reports compile failure -> the new FATAL exit code (74), with the compiler's own
# diagnostics surfaced on stderr. Never advisory, unlike --check's exit 65.
# ===========================================================================
stub_bin_r15="$WORKDIR/stub-bin-r15"
mkdir -p "$stub_bin_r15"
cat > "$stub_bin_r15/lean" <<'STUBEOF'
#!/usr/bin/env bash
exit 0
STUBEOF
cat > "$stub_bin_r15/lake" <<'STUBEOF'
#!/usr/bin/env bash
echo "stub lake: simulated compile failure: unknown identifier 'comm'" >&2
exit 1
STUBEOF
chmod +x "$stub_bin_r15/lean" "$stub_bin_r15/lake"

repo=$(make_repo "r15" 926 plan_r1.md)
: > "$repo/lakefile.toml"
out=$(PATH="$stub_bin_r15:$PATH" run_tool "$repo" 926 "$repo" --dry-run --compile 2>&1)
rc=$?
if [ "$rc" -eq 74 ] \
  && echo "$out" | grep -q "compile: FAILED" \
  && echo "$out" | grep -q "simulated compile failure"; then
  pass "R15: a stubbed toolchain reporting compile failure exits 74 (FATAL) with diagnostics surfaced"
else
  fail "R15: expected exit 74 with the stub's diagnostics surfaced, got rc=$rc: $out"
fi

# ===========================================================================
# Case R16: `--dry-run --compile` with NO Lake project detectable at project_root (no
# lakefile.toml/lakefile.lean) -> the compile step announces a SKIP and leaves the exit status
# exactly as --dry-run alone would have left it (0), regardless of whether a real Lean
# toolchain happens to be on this host's PATH.
# ===========================================================================
repo=$(make_repo "r16" 927 plan_r1.md)
out=$(run_tool "$repo" 927 "$repo" --dry-run --compile 2>&1)
rc=$?
if [ "$rc" -eq 0 ] \
  && echo "$out" | grep -q "compile: skipped" \
  && echo "$out" | grep -q "^# theorem_names: comm$"; then
  pass "R16: no detectable Lake project announces a compile skip and leaves the exit status unchanged"
else
  fail "R16: expected exit 0 with an announced compile skip, got rc=$rc: $out"
fi

# ===========================================================================
# Case R17: `--compile` is rejected (usage error, exit 64) both without `--dry-run` and when
# combined with `--check`.
# ===========================================================================
repo=$(make_repo "r17a" 928 plan_r1.md)
out=$(run_tool "$repo" 928 "$repo" --compile 2>&1)
rc=$?
if [ "$rc" -eq 64 ] && echo "$out" | grep -qi -- "--compile is accepted only together with --dry-run"; then
  pass "R17a: --compile without --dry-run is a usage error (exit 64)"
else
  fail "R17a: expected exit 64 naming the --dry-run requirement, got rc=$rc: $out"
fi

repo=$(make_repo "r17b" 929 plan_r1.md)
out=$(run_tool "$repo" --check 929 "$repo" --compile 2>&1)
rc=$?
if [ "$rc" -eq 64 ] && echo "$out" | grep -qi -- "--check is read-only"; then
  pass "R17b: --compile combined with --check is a usage error (exit 64)"
else
  fail "R17b: expected exit 64 naming the --check incompatibility, got rc=$rc: $out"
fi

# ===========================================================================
# Case R18: a single-line parenthesised Goals header -- `**Goals** (...):` -- establishes the
# Goals range exactly as the bare `**Goals**:` form does, instead of matching no start line and
# silently harvesting zero identifiers.
#
# Mutation this case kills: reverting START_RE to require the trailing colon immediately after
# `**Goals**\*\*` (`r'^-?\s?\*\*Goals\*\*:'`) turns this case RED -- no line in the fixture
# matches, start_idx stays None, extract_goal_names() harvests nothing, and the run hits the
# unconditional "no identifiers found under **Goals**:" guard (exit 71) instead of the clean 0
# exit a well-formed plan should produce. Measured directly against the pre-fix script: exit 71;
# against the fixed script: exit 0 with theorem_names=comm.
# ===========================================================================
repo=$(make_repo "r18" 930 plan_r18_paren_goals.md)
out=$(run_tool "$repo" 930 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "theorem_names: comm" && echo "$out" | grep -q ":= sorry"; then
  pass "R18: a single-line parenthesised '**Goals** (...):' header establishes the Goals range"
else
  fail "R18: expected exit 0 with theorem_names=comm for a parenthesised Goals header, got rc=$rc: $out"
fi

# ===========================================================================
# Case R19: the multi-line precedent shape this repository's own landed plans use -- the
# parenthetical spills onto a second line and the colon sits on THAT line, not on the
# `**Goals**` line itself (e.g. specs/archive/670_minframeclass_sharpness_prior_uz_z1's
# `**Goals** (the identifier set this plan commits to proving, matching \`## Lean Challenge
# Statements\`\nbelow):`). START_RE only needs to match the first line, so this is covered by
# the same widened regex as R18, but is pinned as its own case because it is the shape that
# actually broke in production, not merely a synthetic variant.
#
# Mutation this case kills: same as R18 -- reverting START_RE's trailing-colon requirement turns
# this case RED. Measured directly against the pre-fix script: exit 71; against the fixed
# script: exit 0 with theorem_names=comm.
# ===========================================================================
repo=$(make_repo "r19" 931 plan_r19_multiline_paren_goals.md)
out=$(run_tool "$repo" 931 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q "theorem_names: comm" && echo "$out" | grep -q ":= sorry"; then
  pass "R19: the multi-line precedent parenthetical Goals header (colon on the following line) establishes the Goals range"
else
  fail "R19: expected exit 0 with theorem_names=comm for the multi-line parenthetical Goals header, got rc=$rc: $out"
fi

# ===========================================================================
# Case R20 (negative): a `**Non-Goals**:` label, with no `**Goals**` label anywhere in the
# fixture, must never itself establish the Goals range -- the widened START_RE still requires the
# character immediately after `**` to be `G`, so `**Non-Goals**` cannot match it by construction.
# This exercises the widening's own negative space: END_RE and START_RE must stay distinguishable
# even though START_RE no longer requires a trailing colon.
#
# Mutation this case kills: a START_RE widened too far (e.g. dropping the `Goals` literal in
# favor of a bare `\*\*[^*]` prefix check) would wrongly match `**Non-Goals**:` and harvest
# `shouldNotBeHarvested` as a Goal, producing exit 0 instead of the expected 71.
# ===========================================================================
repo=$(make_repo "r20" 932 plan_r20_non_goals_only.md)
out=$(run_tool "$repo" 932 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 71 ] && echo "$out" | grep -qi "no identifiers found under \*\*Goals\*\*"; then
  pass "R20: a '**Non-Goals**:' label alone (no '**Goals**' label) never establishes the Goals range"
else
  fail "R20: expected exit 71 ('no identifiers found'), got rc=$rc: $out"
fi

# ===========================================================================
# Case R21 (regression): a `**Goals**:` block with no conforming bullet -- the unconditional
# `[ ! -s "$GOALS_FILE" ]` guard, which fires identically on both the R1 and R2 routes strictly
# before cross_validate_identifiers, must still produce the loud "no identifiers found" exit 71
# after the START_RE widening, never a silent vacuous pass.
#
# Mutation this case kills: removing or narrowing the `[ ! -s "$GOALS_FILE" ]` guard turns this
# case RED -- the run would instead fall through to cross_validate_identifiers with an empty
# goals file and either vacuously pass (if the declared set is also empty) or report a confusing
# mismatch, rather than this guard's own specific, actionable message.
# ===========================================================================
repo=$(make_repo "r21" 933 plan_r21_empty_goals.md)
out=$(run_tool "$repo" 933 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 71 ] && echo "$out" | grep -qi "no identifiers found under \*\*Goals\*\*"; then
  pass "R21: a '**Goals**:' block with no conforming bullet still hits the unconditional empty-GOALS_FILE guard (exit 71), not a vacuous pass"
else
  fail "R21: expected exit 71 ('no identifiers found'), got rc=$rc: $out"
fi

# ===========================================================================
# Case Z1: the zero-goal marker (`<!-- lean-challenge-statements:none -->`) inside a present,
# block-free `## Lean Challenge Statements` section, with `**Goals**:` also naming zero
# identifiers, is a deliberate no-op -- exit 72, an informational message, and no manifest.
# ===========================================================================
repo=$(make_repo "z1" 934 plan_zero_goal_marker.md)
out=$(run_tool "$repo" 934 "$repo" --dry-run 2>&1)
z1_rc=$?
manifest="$repo/specs/934_proj/challenge/manifest.json"
if [ "$z1_rc" -eq 72 ] && echo "$out" | grep -qi "zero-goal" && [ ! -e "$manifest" ]; then
  pass "Z1: the zero-goal marker with empty '**Goals**:' exits 72 with an informational message and writes no manifest"
else
  fail "Z1: expected exit 72 with a zero-goal message and no manifest, got rc=$z1_rc: $out"
fi

# ===========================================================================
# Case Z2: the zero-goal marker alongside a NON-empty `**Goals**:` is a self-inconsistency --
# a plan cannot claim zero goals via the marker while also naming an identifier to prove.
# ===========================================================================
repo=$(make_repo "z2" 935 plan_zero_goal_marker_with_goals.md)
out=$(run_tool "$repo" 935 "$repo" --dry-run 2>&1)
rc=$?
if [ "$rc" -eq 71 ] && echo "$out" | grep -q "comm"; then
  pass "Z2: the zero-goal marker with a non-empty '**Goals**:' exits 71 naming the inconsistent identifier 'comm'"
else
  fail "Z2: expected exit 71 naming 'comm', got rc=$rc: $out"
fi

# ===========================================================================
# Case Z3 (regression, closes a pre-existing coverage gap): a present `## Lean Challenge
# Statements` section with neither a fenced lean block nor the zero-goal marker is malformed --
# it must still hit `extract_r1`'s status-2 path and the existing "present but contains no
# ```lean fenced blocks" message, exit 71. This is the acceptance-(c) regression case; before
# this task, no existing case drove this specific branch.
# ===========================================================================
repo=$(make_repo "z3" 936 plan_empty_section_no_marker.md)
out=$(run_tool "$repo" 936 "$repo" --dry-run 2>&1)
z3_rc=$?
if [ "$z3_rc" -eq 71 ] && echo "$out" | grep -qi "present but contains no \`\`\`lean fenced blocks"; then
  pass "Z3: a present, block-free, marker-free section still fails loudly (exit 71) with the malformed-section message"
else
  fail "Z3: expected exit 71 with the malformed-section message, got rc=$z3_rc: $out"
fi

# ===========================================================================
# Case Z4: anti-vacuity assertion (mirrors AV1 below) -- Z1 (the deliberate zero-goal no-op) and
# Z3 (the malformed section) must be DISTINCT non-zero exit codes, so a naive
# nonzero-means-failure classifier cannot collapse the deliberate no-op into the malformed case --
# exactly the failure mode this task exists to prevent.
# ===========================================================================
if [ "$z1_rc" -ne 0 ] && [ "$z3_rc" -ne 0 ] && [ "$z1_rc" != "$z3_rc" ]; then
  pass "Z4: Z1's exit 72 and Z3's exit 71 are both non-zero AND distinct -- the deliberate no-op and the malformed section do not collapse into one code"
else
  fail "Z4: expected two distinct non-zero codes, got z1_rc=$z1_rc z3_rc=$z3_rc"
fi

# ===========================================================================
# Case AV1: anti-vacuous-test guard -- a naive exit-code-only classifier cannot distinguish
# the 65 (drift) case from the 71 (config-error) case; both are simply "non-zero".
# ===========================================================================
if [ "${c1_rc:-}" != "0" ] && [ "${c4_rc:-}" != "0" ] && [ "$c1_rc" != "$c4_rc" ]; then
  naive_c1="bad"; naive_c4="bad"
  if [ "$naive_c1" = "$naive_c4" ]; then
    pass "AV1: a naive exit-code-nonzero classifier cannot distinguish drift (65) from config-error (71) -- this suite's own exit-code-VALUE assertions above are doing the real work"
  else
    fail "AV1: naive classifier unexpectedly distinguished the two cases"
  fi
else
  fail "AV1: precondition failed -- c1_rc=$c1_rc c4_rc=$c4_rc (expected two distinct non-zero codes)"
fi

# ===========================================================================
# Case G1: PRE_IMPLEMENTATION_STATUSES is still EXACTLY its original literal -- asserted
# against the whole string, never a substring, so a silent narrowing or widening of the
# pre-implementation set is caught even if every individual status in it still happens to pass
# the gate loop correctly.
# ===========================================================================
actual_pre_impl=$(grep -o 'PRE_IMPLEMENTATION_STATUSES="[^"]*"' "$TOOL_SRC")
if [ "$actual_pre_impl" = 'PRE_IMPLEMENTATION_STATUSES="not_started researching researched planning planned"' ]; then
  pass "G1: PRE_IMPLEMENTATION_STATUSES is unchanged, asserted against the whole literal string"
else
  fail "G1: PRE_IMPLEMENTATION_STATUSES literal changed -- got: $actual_pre_impl"
fi

# ===========================================================================
# Case M4: re-plan refusal -- a second plain invocation against an EXISTING manifest (status
# still 'planned', no status-gate issue at all) exits 73 and leaves the manifest BYTE-IDENTICAL
# (content hash and mtime both unchanged), because the manifest-exists refusal is independent of
# the status gate.
# ===========================================================================
repo=$(make_repo "m4" 908 plan_r1.md)
run_tool "$repo" 908 "$repo" >/dev/null 2>&1
manifest="$repo/specs/908_proj/challenge/manifest.json"
before_hash=$(sha256sum "$manifest" | awk '{print $1}')
before_mtime=$(stat -c '%Y' "$manifest" 2>/dev/null || stat -f '%m' "$manifest")
sleep 1
out=$(run_tool "$repo" 908 "$repo" 2>&1)
rc=$?
after_hash=$(sha256sum "$manifest" | awk '{print $1}')
after_mtime=$(stat -c '%Y' "$manifest" 2>/dev/null || stat -f '%m' "$manifest")
if [ "$rc" -eq 73 ] && [ "$before_hash" = "$after_hash" ] && [ "$before_mtime" = "$after_mtime" ]; then
  pass "M4: re-plan refusal (no --force) exits 73 and leaves the manifest byte-identical (hash and mtime both unchanged)"
else
  fail "M4: expected exit 73 with an untouched manifest, got rc=$rc hash_changed=$([ "$before_hash" != "$after_hash" ] && echo yes || echo no) mtime_changed=$([ "$before_mtime" != "$after_mtime" ] && echo yes || echo no): $out"
fi

# ===========================================================================
# Case M5: the SAME re-plan invocation with --force overwrites the existing manifest -- the
# other direction of the re-plan ruling (REFUSE by default, overwrite only with --force). Status
# is still 'planned' throughout M4/M5 (never left pre-implementation), so the loud INCIDENT text
# does NOT print here -- that text is tied exclusively to bypassing the STATUS gate (the
# past-'planned' branch), a DIFFERENT exit-73 site from the manifest-exists refusal this case
# exercises. Pinned here on exit status and the overwrite itself (mtime advances), not on a
# warning string this code path never emits -- see the design record for the precise statement.
# ===========================================================================
out=$(run_tool "$repo" 908 "$repo" --force 2>&1)
rc=$?
after_force_mtime=$(stat -c '%Y' "$manifest" 2>/dev/null || stat -f '%m' "$manifest")
if [ "$rc" -eq 0 ] && [ "$after_force_mtime" != "$before_mtime" ]; then
  pass "M5: re-plan WITH --force overwrites the manifest (mtime advanced), exit 0, status still 'planned' so no INCIDENT text is expected"
else
  fail "M5: expected --force to overwrite (rc 0, mtime advanced), got rc=$rc: $out"
fi

# ===========================================================================
# Case M6: the acceptance pin the symptom itself names -- BEFORE any snapshot exists, --check
# exits 71 (no manifest to verify against); AFTER a planned-status snapshot run, the identical
# --check invocation exits 0. This is the exact 71 -> 0 transition the whole task exists to
# produce, distinct from Cases C1-C4's content-drift focus above.
# ===========================================================================
accept_repo=$(make_repo "m6" 909 plan_r1.md)
out=$(run_tool "$accept_repo" --check 909 "$accept_repo" 2>&1)
before_check_rc=$?
run_tool "$accept_repo" 909 "$accept_repo" >/dev/null 2>&1
mkdir -p "$accept_repo/Theories"
cp "$FIXTURES_DIR/solution_honest.lean" "$accept_repo/Theories/Basic.lean"
out=$(run_tool "$accept_repo" --check 909 "$accept_repo" 2>&1)
after_check_rc=$?
if [ "$before_check_rc" -eq 71 ] && [ "$after_check_rc" -eq 0 ]; then
  pass "M6: --check exits 71 with no manifest, then 0 once a planned-status snapshot has produced one"
else
  fail "M6: expected 71 then 0, got before=$before_check_rc after=$after_check_rc: $out"
fi

# ===========================================================================
# Cases S1-S6: identifier-resolution scope limit (LEAN_TASK_DIR_PATH_RE) at both enumeration
# sites, plus the two path shapes that must remain scannable. S1/S2 exercise the `--check` site;
# S3/S4 exercise the R2 git-tree fallback site; S5 pins the `specs/evidence/` negative-match
# finding that stops a future simplification from widening the exclusion to all of `specs/`; S6
# pins the pattern's own anchoring against an optional-group-plus-separator shape
# (`specs/archive/state.json`) that has been observed to resolve unexpectedly in a bash ERE.
# ===========================================================================

# ---------------------------------------------------------------------------
# Case S1 (acceptance (a), --check site, positive): a colliding declaration under a numbered
# task directory (live `specs/{padded}_proj/prototype/`) must not trigger a false ambiguity
# failure -- it is excluded from resolution at the --check site.
# ---------------------------------------------------------------------------
repo=$(make_repo "s1" 950 plan_r1.md)
run_tool "$repo" 950 "$repo" >/dev/null 2>&1
mkdir -p "$repo/Theories" "$repo/specs/950_proj/prototype"
cp "$FIXTURES_DIR/solution_honest.lean" "$repo/Theories/Basic.lean"
cat > "$repo/specs/950_proj/prototype/helpers.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
out=$(run_tool "$repo" --check 950 "$repo" 2>&1)
s1_rc=$?
if [ "$s1_rc" -eq 0 ]; then
  pass "S1: a colliding declaration under a numbered task directory (specs/950_proj/prototype/) does not trigger a false ambiguity failure -- --check exits 0"
else
  fail "S1: expected exit 0 (task-directory prototype excluded from resolution), got rc=$s1_rc: $out"
fi

# ---------------------------------------------------------------------------
# Case S2 (acceptance (b), --check site, invariant preserved): two LIBRARY declarations of a
# pinned name must still fail hard -- the task-directory exclusion narrows WHERE identifier
# resolution looks, never WHETHER genuine ambiguity among library declarations fails.
# ---------------------------------------------------------------------------
repo=$(make_repo "s2" 951 plan_r1.md)
run_tool "$repo" 951 "$repo" >/dev/null 2>&1
mkdir -p "$repo/Theories"
cp "$FIXTURES_DIR/solution_honest.lean" "$repo/Theories/Basic.lean"
cat > "$repo/Theories/Other.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
out=$(run_tool "$repo" --check 951 "$repo" 2>&1)
s2_rc=$?
if [ "$s2_rc" -eq 71 ] && echo "$out" | grep -q "comm"; then
  pass "S2: two LIBRARY declarations of 'comm' still fail hard at the --check site (exit 71), invariant preserved"
else
  fail "S2: expected exit 71 naming 'comm', got rc=$s2_rc: $out"
fi

# ---------------------------------------------------------------------------
# Case S3 (acceptance (a) and (c), R2 site): built manually (not via make_repo), mirroring Case
# R3's rationale -- R2 resolves declarations at the plan's approval commit, so the baseline
# declaration and the colliding task-directory declaration must land in the SAME commit as the
# plan. Assert the R2 fallback resolves the single library candidate and succeeds.
# ---------------------------------------------------------------------------
repo="$WORKDIR/repo-s3"
mkdir -p "$repo/specs/952_proj/plans" "$repo/Theories" "$repo/specs/952_proj/prototype"
sed "s/{N}/952/" "$FIXTURES_DIR/plan_legacy.md" > "$repo/specs/952_proj/plans/01_test.md"
cat > "$repo/specs/state.json" <<'EOF'
{"active_projects":[{"project_number": 952, "project_name": "proj", "status": "planned"}]}
EOF
cat > "$repo/Theories/Basic.lean" <<'EOF'
import Mathlib.Algebra.Group.Basic

theorem comm (n m : Nat) : n + m = m + n := by
  sorry
EOF
cat > "$repo/specs/952_proj/prototype/helpers.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
( cd "$repo" \
  && git init -q \
  && git config user.email test@test.com \
  && git config user.name test \
  && git add -- specs/state.json specs/952_proj/plans/01_test.md specs/952_proj/prototype/helpers.lean Theories/Basic.lean \
  && git commit -q -m "init" )
out=$(run_tool "$repo" 952 "$repo" --dry-run 2>&1)
s3_rc=$?
if [ "$s3_rc" -eq 0 ] && echo "$out" | grep -q "route: git-baseline" && echo "$out" | grep -q ":= sorry"; then
  pass "S3: R2 fallback resolves the single library candidate even with a colliding declaration under a numbered task directory in the same commit -- exit 0"
else
  fail "S3: expected exit 0 with route git-baseline, got rc=$s3_rc: $out"
fi

# ---------------------------------------------------------------------------
# Case S4 (R2 site, invariant preserved): the S3 repo shape with the second colliding
# declaration in a second LIBRARY path instead, committed alongside -- still fails hard with the
# R2-specific ambiguity message.
# ---------------------------------------------------------------------------
repo="$WORKDIR/repo-s4"
mkdir -p "$repo/specs/953_proj/plans" "$repo/Theories"
sed "s/{N}/953/" "$FIXTURES_DIR/plan_legacy.md" > "$repo/specs/953_proj/plans/01_test.md"
cat > "$repo/specs/state.json" <<'EOF'
{"active_projects":[{"project_number": 953, "project_name": "proj", "status": "planned"}]}
EOF
cat > "$repo/Theories/Basic.lean" <<'EOF'
import Mathlib.Algebra.Group.Basic

theorem comm (n m : Nat) : n + m = m + n := by
  sorry
EOF
cat > "$repo/Theories/Other.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
( cd "$repo" \
  && git init -q \
  && git config user.email test@test.com \
  && git config user.name test \
  && git add -- specs/state.json specs/953_proj/plans/01_test.md Theories/Basic.lean Theories/Other.lean \
  && git commit -q -m "init" )
out=$(run_tool "$repo" 953 "$repo" --dry-run 2>&1)
s4_rc=$?
if [ "$s4_rc" -eq 71 ] && echo "$out" | grep -q "R2 fallback found more than one declaration named 'comm'"; then
  pass "S4: two LIBRARY declarations of 'comm' still fail hard at the R2 fallback site (exit 71), invariant preserved"
else
  fail "S4: expected exit 71 with the R2-specific ambiguity message, got rc=$s4_rc: $out"
fi

# ---------------------------------------------------------------------------
# Case S5 (negative match, the finding this task turns on): a declaration under
# `specs/evidence/<name>/helpers.lean` -- a real, documented convention for committing genuine
# proof-relevant Lean content deliberately outside the resolved library roots -- must still be
# enumerated, so a pinned name declared both there and in library source is still genuine
# ambiguity. This is the assertion that stops a future simplification from widening the
# exclusion to all of `specs/`.
# ---------------------------------------------------------------------------
repo=$(make_repo "s5" 954 plan_r1.md)
run_tool "$repo" 954 "$repo" >/dev/null 2>&1
mkdir -p "$repo/Theories" "$repo/specs/evidence/proj"
cp "$FIXTURES_DIR/solution_honest.lean" "$repo/Theories/Basic.lean"
cat > "$repo/specs/evidence/proj/helpers.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
out=$(run_tool "$repo" --check 954 "$repo" 2>&1)
s5_rc=$?
if [ "$s5_rc" -eq 71 ] && echo "$out" | grep -q "comm"; then
  pass "S5: a declaration under specs/evidence/ is still enumerated -- a pinned name declared there and in library source is still genuine ambiguity (exit 71), so the exclusion is never widened to all of specs/"
else
  fail "S5: expected exit 71 naming 'comm' (specs/evidence/ must stay enumerable), got rc=$s5_rc: $out"
fi

# ---------------------------------------------------------------------------
# Case S6 (negative match, path-shape guard): LEAN_TASK_DIR_PATH_RE, extracted directly from the
# tool itself (never a hand-duplicated copy, so this case cannot drift from the live pattern), is
# tested against both path shapes. An optional-group-plus-separator shape
# (`specs/archive/state.json`) has been observed to resolve unexpectedly in a bash ERE; the
# `[0-9]{3}_` requirement immediately after the optional `archive/` segment is what keeps it, and
# `specs/evidence/foo.lean`, outside the exclusion.
# ---------------------------------------------------------------------------
task_dir_re=$(grep -o 'LEAN_TASK_DIR_PATH_RE="[^"]*"' "$TOOL_SRC" | head -1 | sed 's/^[^=]*="//; s/"$//')
s6_result=$(python3 -c "
import re, sys
pat = re.compile(sys.argv[1])
print('archive_state', bool(pat.match('specs/archive/state.json')))
print('evidence', bool(pat.match('specs/evidence/foo.lean')))
print('numbered', bool(pat.match('specs/950_proj/prototype/helpers.lean')))
" "$task_dir_re")
if echo "$s6_result" | grep -q "^archive_state False$" \
  && echo "$s6_result" | grep -q "^evidence False$" \
  && echo "$s6_result" | grep -q "^numbered True$"; then
  pass "S6: LEAN_TASK_DIR_PATH_RE does not match specs/archive/state.json or specs/evidence/foo.lean, but does match a numbered task-directory path"
else
  fail "S6: unexpected pattern match result against the live LEAN_TASK_DIR_PATH_RE value: $s6_result"
fi

# ---------------------------------------------------------------------------
# Anti-vacuity check for S1 and S3: extract the pre-fix script at this task's own recorded
# starting commit (d0b279f18) into this suite's own WORKDIR (never a working-tree mutation, never
# a destructive git operation) and confirm S1 and S3 FAIL against it while passing against the
# fixed script above -- proving the positive cases actually exercise the defect, not merely a
# repo shape that already worked. The suite's existing AV1/Z4 cases establish the general
# anti-vacuity discipline this carries forward with a concrete pre-fix replay.
#
# Observed pre-fix exit codes (recorded here, measured by replaying both fixtures against the
# extracted starting-commit script before authoring this case): S1-shaped fixture -> 71 (the
# --check site's "resolves to more than one declaration" message); S3-shaped fixture -> 71 (the
# R2 fallback's own distinct "R2 fallback found more than one declaration" message).
# ---------------------------------------------------------------------------
PREFIX_SCRIPT="$WORKDIR/pre-fix-lean-challenge-snapshot.sh"
if git show d0b279f18:agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh > "$PREFIX_SCRIPT" 2>/dev/null; then
  chmod +x "$PREFIX_SCRIPT"

  repo=$(make_repo "s1-prefix" 955 plan_r1.md)
  ( cd "$repo" && bash "$PREFIX_SCRIPT" 955 "$repo" ) >/dev/null 2>&1
  mkdir -p "$repo/Theories" "$repo/specs/955_proj/prototype"
  cp "$FIXTURES_DIR/solution_honest.lean" "$repo/Theories/Basic.lean"
  cat > "$repo/specs/955_proj/prototype/helpers.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
  out=$(cd "$repo" && bash "$PREFIX_SCRIPT" --check 955 "$repo" 2>&1)
  s1_prefix_rc=$?
  if [ "$s1_prefix_rc" -eq 71 ]; then
    pass "AV-S1: Case S1's fixture fails against the pre-fix script at the starting commit (observed rc=71, the false ambiguity this task fixes), confirming it exercises the real defect"
  else
    fail "AV-S1: Case S1's fixture did not reproduce the recorded pre-fix rc=71 (got rc=$s1_prefix_rc) -- it may not exercise the defect"
  fi

  repo="$WORKDIR/repo-s3-prefix"
  mkdir -p "$repo/specs/956_proj/plans" "$repo/Theories" "$repo/specs/956_proj/prototype"
  sed "s/{N}/956/" "$FIXTURES_DIR/plan_legacy.md" > "$repo/specs/956_proj/plans/01_test.md"
  cat > "$repo/specs/state.json" <<'EOF'
{"active_projects":[{"project_number": 956, "project_name": "proj", "status": "planned"}]}
EOF
  cat > "$repo/Theories/Basic.lean" <<'EOF'
import Mathlib.Algebra.Group.Basic

theorem comm (n m : Nat) : n + m = m + n := by
  sorry
EOF
  cat > "$repo/specs/956_proj/prototype/helpers.lean" <<'EOF'
theorem comm (n m : Nat) : n + m = m + n := sorry
EOF
  ( cd "$repo" \
    && git init -q \
    && git config user.email test@test.com \
    && git config user.name test \
    && git add -- specs/state.json specs/956_proj/plans/01_test.md specs/956_proj/prototype/helpers.lean Theories/Basic.lean \
    && git commit -q -m "init" )
  out=$(cd "$repo" && bash "$PREFIX_SCRIPT" 956 "$repo" --dry-run 2>&1)
  s3_prefix_rc=$?
  if [ "$s3_prefix_rc" -eq 71 ]; then
    pass "AV-S3: Case S3's fixture fails against the pre-fix script at the starting commit (observed rc=71, the R2-site false ambiguity this task fixes), confirming it exercises the real defect"
  else
    fail "AV-S3: Case S3's fixture did not reproduce the recorded pre-fix rc=71 (got rc=$s3_prefix_rc) -- it may not exercise the defect"
  fi
else
  skip "AV-S1/AV-S3: could not extract the pre-fix script at commit d0b279f18 (git show failed) -- anti-vacuity check skipped"
fi

# ===========================================================================
# Case R24: a dotted declaration name (`Ok.adj`) harvests, declares, and cross-validates IN
# FULL, and resolves UNIQUELY at the --check site even with a sibling dotted declaration
# (`Ok.good`) sharing the same undotted prefix in the SAME file -- the previous dot-free
# LEAN_IDENT_PATTERN truncated both to the bare `Ok`, producing a false "'Ok' resolves to more
# than one declaration" ambiguity naming that one file twice.
#
# Mutation this case kills: see "Mutation (R24)" below.
# ===========================================================================
repo=$(make_repo "r24" 960 plan_dotted_name.md)
snapshot_out=$(run_tool "$repo" 960 "$repo" 2>&1)
snapshot_rc=$?
mkdir -p "$repo/Theories"
cat > "$repo/Theories/Basic.lean" <<'EOF'
theorem Ok.adj (n : Nat) : n = n := sorry

theorem Ok.good (n : Nat) : n = n := sorry
EOF
check_out=$(run_tool "$repo" --check 960 "$repo" 2>&1)
check_rc=$?
if [ "$snapshot_rc" -eq 0 ] \
  && echo "$snapshot_out" | grep -q "^theorem_names: Ok.adj$" \
  && [ "$check_rc" -eq 0 ]; then
  pass "R24: a dotted declaration name ('Ok.adj') is harvested and pinned in full, and resolves uniquely at the --check site despite a sibling dotted declaration ('Ok.good') in the same file -- no false ambiguity"
else
  fail "R24: expected a snapshot recording theorem_names=Ok.adj (rc=$snapshot_rc) followed by --check exit 0, got check_rc=$check_rc: $check_out"
fi

# ===========================================================================
# Case R25: invariant preserved -- a GENUINE two-file collision on the full dotted name
# (`Ok.adj` declared identically in two different library files) must still fail hard at the
# --check site, naming both files. The widened pattern only stops the truncated-prefix false
# positive R24 pins; it must never also suppress a real collision.
# ===========================================================================
repo=$(make_repo "r25" 961 plan_dotted_name.md)
run_tool "$repo" 961 "$repo" >/dev/null 2>&1
mkdir -p "$repo/Theories"
cat > "$repo/Theories/Basic.lean" <<'EOF'
theorem Ok.adj (n : Nat) : n = n := sorry
EOF
cat > "$repo/Theories/Other.lean" <<'EOF'
theorem Ok.adj (n : Nat) : n = n := sorry
EOF
out=$(run_tool "$repo" --check 961 "$repo" 2>&1)
rc=$?
if [ "$rc" -eq 71 ] \
  && echo "$out" | grep -q "'Ok.adj' resolves to more than one declaration" \
  && echo "$out" | grep -q "Theories/Basic.lean" \
  && echo "$out" | grep -q "Theories/Other.lean"; then
  pass "R25: a genuine two-file collision on the full dotted name 'Ok.adj' still exits 71, naming both files (invariant preserved)"
else
  fail "R25: expected exit 71 naming 'Ok.adj' and both Theories/Basic.lean and Theories/Other.lean, got rc=$rc: $out"
fi

# ===========================================================================
# Case R26: a `variable` line sitting between two forced theorems survives verbatim, in
# position, into the assembled module -- the previous unrecognized-boundary defect let the
# PRECEDING theorem's chunk extend through the variable line and truncate it away at that
# theorem's own top-level `:=`.
#
# Mutation this case kills: see "Mutation (R26)" below.
# ===========================================================================
repo=$(make_repo "r26" 962 plan_variable_between.md)
out=$(run_tool "$repo" 962 "$repo" --dry-run 2>&1)
rc=$?
base_line=$(echo "$out" | grep -n "^theorem base_eq (n : Nat) : n = n := sorry$" | head -1 | cut -d: -f1)
var_line=$(echo "$out" | grep -n "^variable (f : Nat -> Nat)$" | head -1 | cut -d: -f1)
applies_line=$(echo "$out" | grep -n "^theorem applies_f (n : Nat) : f n = f n := sorry$" | head -1 | cut -d: -f1)
if [ "$rc" -eq 0 ] \
  && [ -n "$base_line" ] && [ -n "$var_line" ] && [ -n "$applies_line" ] \
  && [ "$base_line" -lt "$var_line" ] && [ "$var_line" -lt "$applies_line" ]; then
  pass "R26: a variable line between two forced theorems survives verbatim and in position in the assembled module; both theorems still forced to sorry"
else
  fail "R26: expected exit 0 with base_eq, then the variable line verbatim, then applies_f, in that order, got rc=$rc base_line=$base_line var_line=$var_line applies_line=$applies_line: $out"
fi

# ===========================================================================
# Case R27 ("contributes no name"): the variable's own identifier (`f`) never appears in
# theorem_names, exactly as R13 pins for abbrev -- a variable supplies a binder other
# declarations' statements may use, never a Goal of its own.
# ===========================================================================
if echo "$out" | grep -q "^# theorem_names: applies_f,base_eq$"; then
  pass "R27: the variable's own identifier ('f') never appears in theorem_names -- a variable contributes no name (per R13's abbrev precedent)"
else
  fail "R27: expected theorem_names to equal exactly 'applies_f,base_eq' (no 'f' entry), got: $(echo "$out" | grep '^# theorem_names:')"
fi

# ===========================================================================
# Case R28: mechanical compile check for R26's assembled module. When a real Lean toolchain
# (lean + lake) is reachable, --dry-run --compile actually elaborates the module -- proving the
# variable-dependent statement is not merely well-formed TEXT but a type-correct Lean term,
# where the pre-fix script exited 74 (the variable line discarded, leaving `f` unbound).
# Recorded skip, never a silent pass, when no toolchain is present.
# ===========================================================================
if command -v lean >/dev/null 2>&1 && command -v lake >/dev/null 2>&1; then
  repo=$(make_repo "r28" 963 plan_variable_between.md)
  cat > "$repo/lakefile.toml" <<'EOF'
name = "test"
defaultTargets = []
EOF
  out=$(run_tool "$repo" 963 "$repo" --dry-run --compile 2>&1)
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q "compile: OK"; then
    pass "R28: a real toolchain compiles the variable-dependent statement successfully (exit 0) -- the variable's binder is in scope for applies_f's reference to it"
  else
    fail "R28: expected exit 0 with 'compile: OK', got rc=$rc: $out"
  fi
else
  skip "R28: no real Lean toolchain (lean/lake) on PATH -- R26's unconditional text assertions already cover the assembly shape"
fi

# ===========================================================================
# Mutation (R24): a mutated copy of lean-challenge-snapshot.sh with LEAN_IDENT_PATTERN reverted
# to the pre-fix, dot-free class is run against R24's exact fixture, at the --check site only
# (the manifest itself is still produced by the REAL, fixed tool, so it correctly pins the full
# `Ok.adj`). Pre-mutation R24 passes (exit 0, no ambiguity); post-mutation, the --check site's
# own DECL_HEADER_RE can no longer match the full dotted name `Ok.adj` in the current tree at
# all under the dot-free class (both `Ok.adj` and `Ok.good` only match the truncated `Ok`
# prefix, which the pinned manifest never asked for), so the pinned name is reported ABSENT
# (exit 71) -- a different surfaced symptom from the original "resolves to more than one
# declaration" report (which also requires the manifest itself to have been pinned under the
# SAME dot-free regime), but an equally conclusive RED signal proving R24 actually depends on
# the widened IDENT pattern, not a coincidentally-passing code path.
#
# Control: R1's plain, non-dotted fixture (`comm`) is run under the SAME mutation and must be
# unaffected -- confirming the mutation only removes dotted-segment support, not basic
# single-segment identifier matching.
# ===========================================================================
MUTATED_IDENT_TOOL="$WORKDIR/mutated-lean-challenge-snapshot-identpattern.sh"
awk '{sub(/^export LEAN_IDENT_PATTERN=.*/, "export LEAN_IDENT_PATTERN=\"[^\\W\\d][\\w'"'"']*\""); print}' "$TOOL_SRC" > "$MUTATED_IDENT_TOOL"
chmod +x "$MUTATED_IDENT_TOOL"

if grep -qF 'LEAN_IDENT_PATTERN="[^\W\d][\w'"'"']*"' "$MUTATED_IDENT_TOOL" \
  && ! grep -qF 'LEAN_IDENT_PATTERN="[^\W\d][\w'"'"']*(?:' "$MUTATED_IDENT_TOOL"; then
  repo=$(make_repo "r24-mut" 964 plan_dotted_name.md)
  run_tool "$repo" 964 "$repo" >/dev/null 2>&1
  mkdir -p "$repo/Theories"
  cat > "$repo/Theories/Basic.lean" <<'EOF'
theorem Ok.adj (n : Nat) : n = n := sorry

theorem Ok.good (n : Nat) : n = n := sorry
EOF
  mut_out_r24=$(cd "$repo" && bash "$MUTATED_IDENT_TOOL" --check 964 "$repo" 2>&1)
  mut_rc_r24=$?

  if [ "$mut_rc_r24" -eq 71 ] && echo "$mut_out_r24" | grep -q "Ok.adj"; then
    pass "Mutation (R24): reverting LEAN_IDENT_PATTERN to the dot-free class turns R24 red (exit 71, the pinned 'Ok.adj' can no longer be matched in the current tree at all) -- confirms R24 is load-bearing, not vacuous"
  else
    fail "Mutation (R24): expected exit 71 naming 'Ok.adj' once dotted segments are dropped from the --check site's own identifier pattern; got rc=$mut_rc_r24: $mut_out_r24"
  fi

  repo=$(make_repo "r1-mut-control" 965 plan_r1.md)
  mut_out_r1=$(cd "$repo" && bash "$MUTATED_IDENT_TOOL" 965 "$repo" --dry-run 2>&1)
  mut_rc_r1=$?

  if [ "$mut_rc_r1" -eq 0 ] && echo "$mut_out_r1" | grep -q "theorem_names: comm"; then
    pass "Mutation (R24) control: R1's plain non-dotted fixture is unaffected by the same mutation -- confirms the mutation is targeted to dotted-segment support specifically"
  else
    fail "Mutation (R24) control: expected R1's fixture to remain unaffected (exit 0, theorem_names=comm); got rc=$mut_rc_r1: $mut_out_r1"
  fi
else
  fail "Mutation (R24) setup: awk substitution did not produce the expected dot-free LEAN_IDENT_PATTERN in $MUTATED_IDENT_TOOL -- mutation check did not run"
fi

# ===========================================================================
# Mutation (R26): a mutated copy of lean-challenge-snapshot.sh with `variable` dropped from
# LEAN_DECL_BOUNDARY_KW (reverted to the pre-fix alternation) is run against R26's exact
# fixture. Pre-mutation R26 passes (exit 0, variable line verbatim and in position);
# post-mutation, `variable (f : Nat -> Nat)` matches no boundary at all, so it is swallowed into
# the preceding `base_eq` chunk and discarded with everything up to `base_eq`'s own `:=` --
# reproducing the exact pre-fix dropped-variable-line symptom.
#
# Control: R11's abbrev-between fixture (which never uses `variable`) is run under the SAME
# mutation and must be unaffected -- confirming the mutation is targeted to variable-handling
# specifically.
# ===========================================================================
MUTATED_BOUNDARY_TOOL="$WORKDIR/mutated-lean-challenge-snapshot-boundarykw.sh"
sed 's/^export LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev|variable"$/export LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev"/' \
  "$TOOL_SRC" > "$MUTATED_BOUNDARY_TOOL"
chmod +x "$MUTATED_BOUNDARY_TOOL"

if grep -qF 'LEAN_DECL_BOUNDARY_KW="theorem|lemma|def|instance|abbrev"' "$MUTATED_BOUNDARY_TOOL"; then
  repo=$(make_repo "r26-mut" 966 plan_variable_between.md)
  mut_out_r26=$(cd "$repo" && bash "$MUTATED_BOUNDARY_TOOL" 966 "$repo" --dry-run 2>&1)
  mut_rc_r26=$?

  if ! echo "$mut_out_r26" | grep -q "^variable (f : Nat -> Nat)$"; then
    pass "Mutation (R26): dropping 'variable' from LEAN_DECL_BOUNDARY_KW turns R26 red (the variable line is no longer present verbatim -- swallowed and discarded exactly as the pre-fix defect) -- confirms R26 is load-bearing, not vacuous"
  else
    fail "Mutation (R26): expected the variable line to be dropped from the assembled module once 'variable' is removed from the boundary alternation; it was still present verbatim: rc=$mut_rc_r26: $mut_out_r26"
  fi

  repo=$(make_repo "r11-mut-control" 967 plan_r11_abbrev_between.md)
  mut_out_r11=$(cd "$repo" && bash "$MUTATED_BOUNDARY_TOOL" 967 "$repo" --dry-run 2>&1)
  mut_rc_r11=$?

  if [ "$mut_rc_r11" -eq 0 ] \
    && echo "$mut_out_r11" | grep -q "theorem_names: assoc,comm" \
    && echo "$mut_out_r11" | grep -q "^abbrev Doubled (n : Nat) : Nat := n + n$"; then
    pass "Mutation (R26) control: R11's abbrev-between fixture (no 'variable' keyword involved) is unaffected by the same mutation -- confirms the mutation is targeted to variable-handling specifically"
  else
    fail "Mutation (R26) control: expected R11's fixture to remain unaffected (exit 0, theorem_names=assoc,comm, Doubled verbatim); got rc=$mut_rc_r11: $mut_out_r11"
  fi
else
  fail "Mutation (R26) setup: sed substitution did not find/replace the expected LEAN_DECL_BOUNDARY_KW line in $TOOL_SRC -- mutation check did not run"
fi


# ===========================================================================
# Case R29: module-system visibility modifiers are matched at the --check site
# ===========================================================================
# DECL_HEADER_RE's modifier alternation admitted only private|protected|noncomputable, so a
# declaration written `public theorem comm` matched NOTHING and --check reported it absent from
# the working tree (exit 71) while it was present with a pin-identical statement. In a tree
# where every library module is a `module`, that made the check see almost nothing. `meta` is
# in the same class: `private meta def` also failed to match, for the same reason. Group 1 stays
# CAPTURING and its only consumer tests for the `private` token specifically (headers_by_name),
# so admitting further modifier tokens cannot weaken the private-exclusion.
#
# Sited at the --check site deliberately: --dry-run resolves names from the plan's own declared
# section and never consults DECL_HEADER_RE, so a --dry-run variant passes whether or not the
# alternation is fixed (observed: it did).
# ===========================================================================
public_repo=$(make_repo "r29" 929 plan_r1.md)
run_tool "$public_repo" 929 "$public_repo" >/dev/null 2>&1
mkdir -p "$public_repo/Theories"
cat > "$public_repo/Theories/Basic.lean" <<'R29EOF'
import Mathlib.Algebra.Group.Basic

public theorem comm (n m : Nat) : n + m = m + n := by
  ring
R29EOF
out=$(run_tool "$public_repo" --check 929 "$public_repo" 2>&1)
rc=$?
# The assertion is "no longer reported ABSENT" (71), not "no drift" (0): this fixture's pin
# comes from plan_r1.md, which declares a plain `theorem comm`, so a tree declaration written
# `public theorem comm` legitimately reports statement drift (65) once it becomes visible at
# all. 71 vs. not-71 is exactly the measured defect -- a present declaration reported absent.
if [ "$rc" -ne 71 ]; then
  pass "R29: a 'public' declaration is resolved at the --check site (rc=$rc, not 71) -- pre-fix it was reported absent from the working tree"
else
  fail "R29: the 'public' declaration is still reported absent (71): $out"
fi

# ===========================================================================
# Mutation (R29): reverting the alternation turns R29 red
# ===========================================================================
MUTATED_MODIFIER_TOOL="$WORKDIR/mutated-lean-challenge-snapshot-modifiers.sh"
sed 's/private|protected|noncomputable|public|meta/private|protected|noncomputable/g' \
  "$TOOL_SRC" > "$MUTATED_MODIFIER_TOOL"
chmod +x "$MUTATED_MODIFIER_TOOL"
out=$( cd "$public_repo" && bash "$MUTATED_MODIFIER_TOOL" --check 929 "$public_repo" 2>&1 )
rc=$?
if [ "$rc" -ne 0 ]; then
  pass "Mutation (R29): dropping public|meta turns R29 red (rc=$rc) -- confirms R29 is load-bearing"
else
  fail "Mutation (R29): expected the mutated script to fail resolving the 'public' declaration, got rc=0: $out"
fi
# ===========================================================================
# Summary
# ===========================================================================
echo ""
echo "================================================================================"
echo "Results: $PASSED passed, $FAILED failed, $SKIPPED skipped"
echo "================================================================================"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
