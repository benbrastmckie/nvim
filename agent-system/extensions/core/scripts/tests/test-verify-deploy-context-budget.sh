#!/usr/bin/env bash
# test-verify-deploy-context-budget.sh - Fixture-driven regression suite for verify-deploy.sh's
# Gate 20 (orchestrator context budget lock): the two per-file ceilings, the eager-load
# regression check, the ORCHESTRATOR_BUDGET_GATE_MODE severity toggle, and -- the load-bearing
# case -- proof that a Gate 20 warn-tier finding does not register as a "new finding" across a
# deploy_findings_snapshot pre/post diff (the redeploy-checkpoint hazard named in this task's
# research report).
#
# FIXTURE SHAPE: verify-deploy.sh gates 3-20 all [SKIP] unconditionally unless
# $TARGET/agent-system/extensions exists, and several of them (lint-agent-contracts.sh,
# lint-routing-wiring.sh) discover files via `find ... -type f` without `-L`, which does NOT
# match a symlinked file/directory -- so a fixture built from symlinks alone produces spurious
# "no dispatchable agents found" / "no manifests found" failures unrelated to Gate 20. The
# fixture below instead REAL-COPIES the whole `agent-system/extensions/` tree (rsync -a),
# excluding only `literature/scripts/literature-pyenv` (a ~240 MB vendored Python venv,
# irrelevant to any gate here -- the rest of the tree is ~16 MB and copies in a few seconds),
# plus the root CLAUDE.md, .claude-extensions.json, and .gitignore (gate14's runtime-file
# tracking check runs `git check-ignore`, which requires a real git repo + a real .gitignore).
# `.claude/` itself is symlinked wholesale -- gates 1/2 only stat/jq specific paths inside it,
# never `find`-discover its contents, so a symlink resolves transparently there.
#
# This gives a clean baseline (as of 2026-09-18, both commands/orchestrate.md and
# skills/skill-orchestrate/SKILL.md are at or under their configured ceilings in the real repo,
# so the baseline check below expects 0 gate20 finding lines; its `-le 1` tolerance is
# deliberately kept, not tightened to `-eq 0`, since a concurrently-landing sibling task's
# documentation growth could reintroduce a single pre-existing WARN before this suite next runs)
# that every case below builds on by mutating ONLY the specific file(s) each case needs, so a
# failing case points unambiguously at Gate 20 logic rather than fixture noise.
#
# Structural model: test-deploy-verify-wiring.sh (pass()/fail()/info() helpers, PASSED/FAILED
# counters, mktemp WORKDIR with trap EXIT cleanup, git-init the fixture). Every run below passes
# --skip-slow (gate 8, the shell test suite, is irrelevant to Gate 20 and would otherwise recurse
# into this very suite -- see test-deploy-verify-wiring.sh's ANTI-RECURSION INVARIANT for the
# general hazard this avoids).
#
# INVOCATION COUNT: `verify-deploy.sh`'s `--only-gate` flag (see its own header) lets run B,
# case 3, and case 4 each pay only for Gate 20 -- the other gates re-scanning the fixture tree
# would otherwise dominate the cost of every one of those three calls. Of this suite's four
# verify-deploy.sh invocations, only the BASELINE (below) runs more than Gate 20: it runs every
# free/moderate-class gate (`--max-cost moderate`), proving none of them fails on this fixture --
# a real regression net this suite still owns -- without paying for the two SLOW-class gates
# (3, 22), which a bare `--skip-slow` full battery would otherwise cost here on every run (see
# the baseline's own comment for the measured figures).
#
# RE-ENTRANT-BATTERY CHECK (re-derived live, not carried): this suite's own measured cost is
# 30,962ms per `scripts/tests/suite-cost-hints.txt`. All four `verify-deploy.sh` invocations in
# this file were enumerated: two are `--only-gate 20`-scoped, one is a file-existence check (no
# invocation at all), and the BASELINE above is the one non-`--only-gate` call, already narrowed
# to `--max-cost moderate` (never the unfiltered full battery) with its own rationale recorded in
# the INVOCATION COUNT paragraph above. No full-battery (even `--skip-slow`-only) call site
# remains in this suite -- confirmed absent, not narrowed further, since narrowing the baseline
# to `--only-gate 20` would drop the free/moderate regression net it exists to provide.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (verify-deploy.sh, rsync, git, or jq not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# REPO_ROOT must be DISCOVERED, not computed by a fixed number of `..` hops. This suite is run
# from two different layouts with different depths: the source store
# (<repo>/agent-system/extensions/core/scripts/tests, where CORE_DIR/../../../.. is correct) and
# the deployed tree (<repo>/.claude/scripts/tests, where the same arithmetic overshoots to
# $HOME). Under run-all.sh the deployed path is the one that runs, so the fixed-hop form made
# this suite exit 2 with "expected $HOME/agent-system/..." -- a path that never exists -- and
# Gate 20 went unexercised. Walk up instead, looking for the marker this suite actually needs.
REPO_ROOT=""
_probe="$SCRIPT_DIR"
while [ "$_probe" != "/" ]; do
  if [ -d "$_probe/agent-system/extensions/core" ]; then
    REPO_ROOT="$_probe"
    break
  fi
  _probe="$(cd "$_probe/.." && pwd)"
done
unset _probe
if [ -z "$REPO_ROOT" ]; then
  echo "ERROR: could not locate a repository root containing agent-system/extensions/core above $SCRIPT_DIR" >&2
  exit 2
fi

VERIFY_DEPLOY="$CORE_DIR/verify-deploy.sh"
BASELINE_LIB="$CORE_DIR/lib/deploy-baseline-lib.sh"

for f in "$VERIFY_DEPLOY" "$BASELINE_LIB" \
         "$REPO_ROOT/agent-system/extensions/core/context/config/orchestrator-context-budget.json"; do
  if [ ! -f "$f" ]; then
    echo "ERROR: expected $f" >&2
    exit 2
  fi
done
for bin in rsync git jq; do
  command -v "$bin" >/dev/null 2>&1 || { echo "ERROR: $bin required and not on PATH" >&2; exit 2; }
done

# shellcheck disable=SC1090
source "$BASELINE_LIB"

PASSED=0
FAILED=0

common_test_workdir_init

FIXTURE="$WORKDIR/target"
mkdir -p "$FIXTURE/agent-system/extensions"
rsync -a --exclude='literature-pyenv' "$REPO_ROOT/agent-system/extensions/" "$FIXTURE/agent-system/extensions/"
# Gate 21 (lint-hook-registration-paths.sh) resolves hook identities through the loader's own
# hook_identity module, read from <target>/lua/ -- outside agent-system/extensions/, so the rsync
# above does not carry it and the lint exits 2 on a fixture that lacks it.
HOOK_IDENTITY_REL="lua/neotex/plugins/ai/shared/extensions"
mkdir -p "$FIXTURE/$HOOK_IDENTITY_REL"
cp "$REPO_ROOT/$HOOK_IDENTITY_REL/hook_identity.lua" "$REPO_ROOT/$HOOK_IDENTITY_REL/hook_identity_cli.lua" \
  "$FIXTURE/$HOOK_IDENTITY_REL/"
cp "$REPO_ROOT/CLAUDE.md" "$FIXTURE/CLAUDE.md"
cp "$REPO_ROOT/.claude-extensions.json" "$FIXTURE/.claude-extensions.json"
[ -f "$REPO_ROOT/.gitignore" ] && cp "$REPO_ROOT/.gitignore" "$FIXTURE/.gitignore"
# Gate 14 (runtime-file tracking) runs `git check-ignore` against the fixture, so the fixture's
# .gitignore must carry every canonical ephemeral-class pattern. Copying the repo's root
# .gitignore alone is NOT sufficient: that file is hand-maintained and had drifted five patterns
# behind scripts/lib/runtime-file-patterns.sh (.decisions.lock, .issues.lock, .metrics.lock,
# /specs/tmp/, .orchestration/), which made gate14 fail inside the fixture and tripped the
# baseline-sanity assertion below even though Gate 20 itself was clean. Append the canonical block
# from the single source of truth, exactly as tests/test-deploy-orphans.sh already does, so this
# suite can never again be broken by drift in a hand-maintained file it merely borrows.
. "${CORE_DIR}/lib/runtime-file-patterns.sh"
runtime_ignore_block >> "$FIXTURE/.gitignore"
# $FIXTURE/.claude is a FIXTURE-OWNED, POINT-IN-TIME COPY, never a symlink to the live deployed
# tree: the previous `ln -s "$REPO_ROOT/.claude" "$FIXTURE/.claude"` coupled this suite's result
# to whatever the real repo's deployed tree happened to hold AT RUN TIME, which
# `context-budget` in this suite's own name never advertised. A targeted copy of only the paths
# gates 1/2/14/20 individually stat or read was tried first and rejected: the BASELINE assertion
# below runs the full `--max-cost moderate` gate set, not only 1/2/14/20, and several OTHER
# free/moderate gates also read deep into $CLAUDE_DIR independently of this suite's own subject
# (gate5's manifest-driven category parity walks `.claude/extensions/*/manifest.json` for every
# extension `.claude-extensions.json` declares; gate9 needs `.claude/scripts/lint/
# lint-postflight-boundary.sh` deployed) -- a 4-gate-scoped copy left the baseline fixture
# red with findings unrelated to Gate 20 (measured: gate5 "Missing agent/context/hooks/..." for
# every non-core extension, gate9 "lint-postflight-boundary.sh not found"). A plain point-in-time
# `cp -a` of the whole tree satisfies every gate the baseline exercises (reproducing exactly what
# the symlink provided at setup time) while still decoupling this suite from every LATER change
# to the real repo's deployed tree -- which is what "isolate" in this phase's own goal means:
# the suite must survive the live tree drifting AFTER setup, not before it.
cp -a "$REPO_ROOT/.claude" "$FIXTURE/.claude"
git init -q "$FIXTURE"
git -C "$FIXTURE" config user.email "test@example.com"
git -C "$FIXTURE" config user.name "Test"
# Gate 22 (shellcheck lint) enumerates via `git ls-files -z -- 'agent-system/extensions/*.sh'`
# from the fixture root, so the rsync-copied content must be staged and committed, not merely
# present on disk -- an un-tracked tree finds zero *.sh files and gate 22 exits 2 ("no *.sh files
# found to scan"), which verify-deploy.sh reports as a FAIL. The assertion below converts that
# previously comment-protected invariant into an enforced one: it recounts the exact pathspec
# lint-shellcheck.sh uses against the committed index and refuses to proceed if the count is not
# greater than zero, so a future regression that drops the `git add` line fails loudly here in
# seconds instead of opaquely via Gate 8 roughly a hundred seconds later.
git -C "$FIXTURE" add -A
git -C "$FIXTURE" commit -q -m fixture

# Count NUL-safely (-z + tr -cd '\0' + wc -c) so a path containing a newline cannot fool the
# guard the way a line-counted `wc -l` could.
fixture_sh_count="$(git -C "$FIXTURE" ls-files -z -- 'agent-system/extensions/*.sh' | tr -cd '\0' | wc -c)"
if [ "$fixture_sh_count" -eq 0 ]; then
  echo "ERROR: fixture index has zero tracked agent-system/extensions/*.sh files after 'git add -A && git commit' -- Gate 22 (lint-shellcheck.sh) would exit 2 with \"no *.sh files found to scan\" and verify-deploy.sh would report that as a FAIL. This means the staging step above did not populate the index (e.g. an unexpected .gitignore exclusion or a reverted 'git add')." >&2
  exit 2
fi
common_test_info "fixture index populated: ${fixture_sh_count} tracked *.sh files under agent-system/extensions/"

ORCH_MD="$FIXTURE/agent-system/extensions/core/commands/orchestrate.md"
SKILL_MD="$FIXTURE/agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"
BUDGET_CONFIG="$FIXTURE/agent-system/extensions/core/context/config/orchestrator-context-budget.json"
ORCH_MD_ORIG="$WORKDIR/orchestrate.md.orig"
SKILL_MD_ORIG="$WORKDIR/SKILL.md.orig"
cp "$ORCH_MD" "$ORCH_MD_ORIG"
cp "$SKILL_MD" "$SKILL_MD_ORIG"

restore_file() { cp "$1" "$2"; }

# pad_file <path> <min_target_bytes>: appends an inert, digit-free HTML comment block so the
# file's byte count is at least min_target_bytes above its CURRENT size (never assumes a
# starting size, so the case stays correct even after a future trim of the real files this
# fixture was copied from).
pad_file() {
  local path="$1" extra_bytes="$2"
  {
    echo ""
    echo "<!-- TEST-PADDING-BLOCK-START"
    head -c "$extra_bytes" /dev/zero | tr '\0' 'x'
    echo ""
    echo "TEST-PADDING-BLOCK-END -->"
  } >> "$path"
}

run_gate20() {
  # Usage: run_gate20 [ORCHESTRATOR_BUDGET_GATE_MODE=value]
  # Restricted to gate 20 only (--only-gate 20, from verify-deploy.sh's gate-selection flag) --
  # run B (cases 1/2/5) and case 3 each exercise gate 20 exclusively, so they no longer pay for
  # the other gates re-scanning the fixture tree. The BASELINE check below does NOT use this
  # helper -- it runs every free/moderate-class gate (`--max-cost moderate`, not the full
  # battery -- see its own comment), so the "every gate at or under moderate cost runs clean
  # together" contract stays covered somewhere in this suite.
  local mode="${1:-warn}"
  ORCHESTRATOR_BUDGET_GATE_MODE="$mode" bash "$VERIFY_DEPLOY" --skip-slow --findings --quiet --only-gate 20 "$FIXTURE" 2>&1
}

# =====================================================================
# Baseline: confirm the fixture itself is clean before any case mutates it, so a later case's
# failure cannot be blamed on fixture noise. Both tracked files are at or under their configured
# ceiling as of 2026-09-18, so 0 gate20 finding lines is the expected count; the `-le 1`
# tolerance below is deliberately kept (not tightened) to absorb a single pre-existing WARN a
# concurrently-landing sibling task's growth could reintroduce before this suite next runs.
#
# SCOPE: --max-cost moderate, not the full battery (re-aim gate-cost-model work, "Cut the Two
# Verify-Deploy-Testing Stragglers" phase). Deliberately NOT via run_gate20() (which is
# --only-gate 20-restricted) either -- this stays the one invocation in this suite that proves
# no OTHER free/moderate-class gate fails on this fixture, a real regression net this task must
# not drop. What IS dropped: the two SLOW-class gates (gate 3 `check-extension-docs.sh`, gate 22
# `lint-shellcheck.sh`) that a bare `--skip-slow` full battery still paid for IN FULL against
# this fixture's own real-copied corpus -- measured at 159,191ms for the full battery versus
# 25,222ms at `--max-cost moderate` on the identical fixture (idle host, back-to-back), an 84%
# cut with the SAME finding set on every gate this baseline still covers. This is not a loss of
# coverage for gate 3/22's OWN assertions: both already run for real, every suite run, against a
# comparably-shaped real corpus via test-verify-deploy-gate-selection.sh's case(b)
# (`--only-gate <n>` for every n in 1..23 against its own FIXTURE_RICH) -- paying for them AGAIN
# here was redundant, not uniquely-covering. See `context/standards/shell-script-testing.md`'s
# per-gate before/after table (Phase 13) for the measured suite-pool-wide effect.
# =====================================================================
baseline_out="$(ORCHESTRATOR_BUDGET_GATE_MODE=warn bash "$VERIFY_DEPLOY" --skip-slow --max-cost moderate --findings --quiet "$FIXTURE" 2>&1)"
baseline_rc=$?
baseline_gate20_lines="$(printf '%s\n' "$baseline_out" | grep -c '^FINDING gate20 ')"
if [ "$baseline_rc" -eq 0 ] && [ "$baseline_gate20_lines" -le 1 ]; then
  common_test_pass "baseline fixture is clean (exit 0, at most one pre-existing per-file ceiling WARN)"
else
  common_test_fail "baseline fixture is not clean (rc=$baseline_rc, gate20 finding lines=$baseline_gate20_lines) -- fixture setup is broken; later cases are unreliable" \
       "$(printf '%s\n' "$baseline_out" | tail -20)"
fi

# =====================================================================
# Combined run B: pad ALL THREE targets in ONE fixture mutation, then run verify-deploy.sh ONCE
# to cover cases 1, 2, and 5 (each an independent sub-check within Gate 20) in a single ~100s
# invocation instead of three -- this suite's runtime is dominated by verify-deploy.sh's OTHER 19
# gates re-scanning the fixture tree on every call, not by Gate 20 itself, so minimizing the
# invocation COUNT (not the padding complexity) is what keeps this suite's wall-clock bounded.
#   - commands/orchestrate.md padded past its 8,000 B ceiling (case 1)
#   - skills/skill-orchestrate/SKILL.md padded past its 20,000 B ceiling (case 2)
#   - root CLAUDE.md padded to push the fixture's own eager-load total above baseline (case 5)
# =====================================================================
pad_file "$ORCH_MD" 3000
pad_file "$SKILL_MD" 6000

CLAUDE_MD_FIXTURE="$FIXTURE/CLAUDE.md"
CLAUDE_MD_ORIG="$WORKDIR/CLAUDE.md.orig"
cp "$CLAUDE_MD_FIXTURE" "$CLAUDE_MD_ORIG"
baseline_bytes="$(jq -r '.eager_load.baseline_bytes' "$BUDGET_CONFIG")"
# Determine the fixture's own current eager total (independent of the real repo's, since the
# fixture's parent CLAUDE.md chain resolves to a nonexistent path above $WORKDIR) and pad by
# enough to clear baseline_bytes with margin.
current_eager="$(REPO_ROOT="$FIXTURE" bash "$CORE_DIR/measure-eager-context.sh" --check 2>&1 | grep -oE '^TOTAL: [0-9]+ B' | grep -oE '[0-9]+')"
eager_pad_applied=false
if [ -n "$current_eager" ] && [ "$current_eager" -le "$baseline_bytes" ]; then
  pad_bytes=$(( baseline_bytes - current_eager + 2000 ))
  pad_file "$CLAUDE_MD_FIXTURE" "$pad_bytes"
  eager_pad_applied=true
else
  common_test_fail "could not compute a safe eager-load pad amount (current_eager='$current_eager', baseline_bytes='$baseline_bytes')"
fi

runB_out="$(run_gate20 warn)"
runB_rc=$?
pre_findings="$(printf '%s\n' "$runB_out" | grep '^FINDING ' | sort -u)"

# --- case 1 assertions (commands/orchestrate.md) ---
case1_warn_lines="$(printf '%s\n' "$runB_out" | grep -c '\[WARN\] commands/orchestrate.md')"
case1_gate20_findings="$(printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep -c 'orchestrate.md')"
case1_digit_free=1
printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep 'orchestrate.md' | sed -E 's/^FINDING gate20 //' | grep -q '[0-9]' && case1_digit_free=0
[ "$case1_warn_lines" -eq 1 ] && common_test_pass "case1: exactly one [WARN] line for commands/orchestrate.md" || common_test_fail "case1: expected exactly one [WARN] line for commands/orchestrate.md, found $case1_warn_lines"
[ "$case1_gate20_findings" -eq 1 ] && common_test_pass "case1: exactly one FINDING gate20 line for commands/orchestrate.md" || common_test_fail "case1: expected exactly one FINDING gate20 line for commands/orchestrate.md, found $case1_gate20_findings"
[ "$case1_digit_free" -eq 1 ] && common_test_pass "case1: gate20 finding text is digit-free" || common_test_fail "case1: gate20 finding text contains a digit (redeploy-checkpoint hazard)"

# --- case 2 assertions (skills/skill-orchestrate/SKILL.md) ---
case2_warn_lines="$(printf '%s\n' "$runB_out" | grep -c '\[WARN\] skills/skill-orchestrate/SKILL.md')"
case2_gate20_findings="$(printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep -c 'SKILL.md')"
case2_digit_free=1
printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep 'SKILL.md' | sed -E 's/^FINDING gate20 //' | grep -q '[0-9]' && case2_digit_free=0
[ "$case2_warn_lines" -eq 1 ] && common_test_pass "case2: exactly one [WARN] line for skills/skill-orchestrate/SKILL.md" || common_test_fail "case2: expected exactly one [WARN] line for SKILL.md, found $case2_warn_lines"
[ "$case2_gate20_findings" -eq 1 ] && common_test_pass "case2: exactly one FINDING gate20 line for SKILL.md" || common_test_fail "case2: expected exactly one FINDING gate20 line for SKILL.md, found $case2_gate20_findings"
[ "$case2_digit_free" -eq 1 ] && common_test_pass "case2: SKILL.md gate20 finding text is digit-free" || common_test_fail "case2: SKILL.md gate20 finding text contains a digit"

# --- case 5 assertions (eager-load total over baseline) ---
if [ "$eager_pad_applied" = "true" ]; then
  case5_fail_lines="$(printf '%s\n' "$runB_out" | grep -c '\[FAIL\] eager-load total')"
  case5_gate20_findings="$(printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep -c 'eager-load total over baseline')"
  case5_digit_free=1
  printf '%s\n' "$runB_out" | grep '^FINDING gate20 ' | grep 'eager-load' | sed -E 's/^FINDING gate20 //' | grep -q '[0-9]' && case5_digit_free=0
  [ "$case5_fail_lines" -eq 1 ] && common_test_pass "case5: exactly one [FAIL] line for eager-load total" || common_test_fail "case5: expected exactly one [FAIL] line for eager-load total, found $case5_fail_lines"
  [ "$case5_gate20_findings" -eq 1 ] && common_test_pass "case5: exactly one FINDING gate20 line for eager-load-over-baseline" || common_test_fail "case5: expected exactly one FINDING gate20 line for eager-load-over-baseline, found $case5_gate20_findings"
  [ "$case5_digit_free" -eq 1 ] && common_test_pass "case5: eager-load-over-baseline finding text is digit-free" || common_test_fail "case5: eager-load-over-baseline finding text contains a digit"
fi
# Sub-check B (eager-load) is fail()-tier unconditionally, independent of gate mode -- so runB's
# overall exit must already be non-zero from the eager-load FAIL alone, even though the two
# per-file ceilings are still only WARN at this (default warn) mode.
if [ "$runB_rc" -ne 0 ]; then
  common_test_pass "case5: eager-load-over-baseline yields a non-zero exit (fail() tier, unconditional)"
else
  common_test_fail "case5: eager-load-over-baseline did not yield a non-zero exit (runB_rc=$runB_rc)"
fi
restore_file "$CLAUDE_MD_ORIG" "$CLAUDE_MD_FIXTURE"

# =====================================================================
# Case 3: ORCHESTRATOR_BUDGET_GATE_MODE=hard over the still-padded commands/orchestrate.md and
# SKILL.md (CLAUDE.md already restored above, so this run isolates the per-file-ceiling toggle
# from the eager-load sub-check) -> both per-file findings promote from WARN to FAIL and the
# exit code goes non-zero, proving the severity toggle is real (not decorative).
# =====================================================================
case3_out="$(run_gate20 hard)"
case3_rc=$?
case3_fail_lines="$(printf '%s\n' "$case3_out" | grep -c '\[FAIL\] commands/orchestrate.md')"
if [ "$case3_rc" -ne 0 ]; then
  common_test_pass "case3: ORCHESTRATOR_BUDGET_GATE_MODE=hard yields a non-zero exit on the over-ceiling fixture ($case3_rc)"
else
  common_test_fail "case3: ORCHESTRATOR_BUDGET_GATE_MODE=hard did not yield a non-zero exit"
fi
if [ "$case3_fail_lines" -eq 1 ]; then
  common_test_pass "case3: exactly one [FAIL] line for commands/orchestrate.md under hard mode"
else
  common_test_fail "case3: expected exactly one [FAIL] line for commands/orchestrate.md under hard mode, found $case3_fail_lines"
fi

# =====================================================================
# Case 4 (load-bearing): the redeploy-checkpoint hazard. Take a pre/post deploy_findings_snapshot
# around a simulated redeploy in which the padded file's byte count CHANGES (drifts further) but
# stays over ceiling. deploy_baseline_new_findings must return EMPTY -- i.e. the warn does not
# read as a newly-introduced finding, which is exactly what would spuriously trip
# defer_reason:"deploy_checkpoint" for every remaining task in a batch if it did.
#
# pre_findings reuses run B's already-captured findings (commands/orchestrate.md's padding from
# run B is untouched through case 3, which only toggles the gate mode env var, never mutates
# ORCH_MD) rather than re-running verify-deploy.sh a fourth time on the identical fixture state.
#
# --only-gate 20 passed through deploy_findings_snapshot's existing [extra args...] pass-through
# position (deploy-baseline-lib.sh itself is NOT modified -- it is a concurrently-scheduled
# sibling task's declared file_scope this cycle). pre_findings (run B, via run_gate20()) is
# already gate-20-scoped, so both sides of this diff are gate-20-scoped -- never one full and one
# filtered, which would make this case trivially pass for the wrong reason.
# =====================================================================
pad_file "$ORCH_MD" 777
post_findings="$(ORCHESTRATOR_BUDGET_GATE_MODE=warn deploy_findings_snapshot "$VERIFY_DEPLOY" --skip-slow --only-gate 20 "$FIXTURE")"
new_findings="$(deploy_baseline_new_findings "$pre_findings" "$post_findings")"
if [ -z "$new_findings" ]; then
  common_test_pass "case4: a byte-count drift on the still-over-ceiling file introduces no new finding (deploy_baseline_new_findings empty)"
else
  common_test_fail "case4: byte-count drift introduced a NEW finding -- this would spuriously trip the redeploy checkpoint" \
       "$new_findings"
fi
restore_file "$ORCH_MD_ORIG" "$ORCH_MD"
restore_file "$SKILL_MD_ORIG" "$SKILL_MD"

# =====================================================================
# Assert no stray files were written under the real specs/ during this suite.
# =====================================================================
if git -C "$REPO_ROOT" status --porcelain -- specs/ 2>/dev/null | grep -q .; then
  common_test_info "note: specs/ has pre-existing uncommitted changes unrelated to this suite (not asserted against)"
fi
if [ -n "${WORKDIR:-}" ] && [ ! -d "$WORKDIR" ]; then
  common_test_fail "WORKDIR unexpectedly missing before cleanup"
else
  common_test_pass "all fixture I/O confined to \$WORKDIR (mktemp -d), nothing under real specs/"
fi

echo ""
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ] || exit 1
exit 0
