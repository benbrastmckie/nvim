#!/usr/bin/env bash
# test-solver-offload-replay-gate.sh - THE NEGATIVE CONTROL for the cloud offload transport's
# replay gate. Its job is to FAIL if the local side of the transport ever returns to re-solving a
# target the remote already solved -- so a silent regression trips a suite instead of silently
# costing a rented machine plus a local solve.
#
# WHAT IT REPRODUCES: a module whose import closure crosses a `precompileModules` dependency
# records an `import dynlibs` trace input carrying that dependency dynlib's CONTENT HASH. An
# Ubuntu-built and a NixOS-built `.so` of the same pinned revision differ in bytes, so a root
# module carried home from a rented machine is out-of-date locally however faithfully the root
# package itself is carried. This suite builds that exact shape synthetically -- two local
# packages, `dep` with `precompileModules = true` and `root` importing it -- and models the
# cross-machine `.so` pair by perturbing the dependency dynlib's `.hash` sidecar. No Lean
# dependency download, no network, no cloud spend.
#
# THE THREE CASES:
#   (i)   staging WITHHELD          -- root build wiped, nothing restored        -> out-of-date (3)
#   (ii)  staging applied, env WITHHELD (`toolchain_lake`)        -> out-of-date (3)
#   (iii) staging applied, env SET  (`toolchain_lake_cached`)     -> up-to-date  (0)
#
# All three drive the SAME invocation form the shipped verify step uses --
# `build --no-build -o <scratch> --package root Root` -- including the `-o`, which Lake REQUIRES
# alongside `--package` ("error: `--package` requires `-o`"). Pinning the whole form here means a
# future edit that drops `-o` fails this suite instead of producing an exit-1 invocation error at
# transport runtime that reads like a refused replay.
#
# Case (ii) is the regression test proper: it is the cell the transport sat in before the cache
# environment was set on the local side, and it is the case that would have caught the defect.
# Case (iii) is the positive control that keeps (i) and (ii) from passing vacuously -- it asserts
# the SAME tree flips to up-to-date under the real `toolchain_lake_cached` wrapper.
#
# WHY THE REAL LIBRARY FUNCTIONS, NOT A BARE `env LAKE_ARTIFACT_CACHE=true lake ...`: cases (ii)
# and (iii) differ ONLY in which of `toolchain_lake` / `toolchain_lake_cached` they call, so this
# suite is bound to the shipped code rather than to a restatement of it. Reverting
# `toolchain_lake_cached` to a plain delegation turns (iii) red; moving the variables INTO
# `toolchain_lake` (the wider blast radius the design rejected, because it would also apply them
# to the read-only `lake cache --help` and `lake env printenv` probes) turns (ii) red.
#
# ISOLATION: LAKE_CACHE_DIR is pointed at a scratch directory under WORKDIR for every lake
# invocation, so the real toolchain-wide artifact cache is never written, read, or polluted by
# this suite -- `lake cache stage`/`unstage` both operate on that per-toolchain cache by default.
# The two sides get SEPARATE scratch cache directories, because they stand in for two different
# machines and because of a measured property of the cache: a build performed WITH
# LAKE_ARTIFACT_CACHE=true writes its outputs into the content-addressed cache, and a LATER
# `--no-build` query against the SAME cache directory resolves them as up-to-date even with the
# variable unset. A single shared cache therefore makes case (i) pass vacuously -- the stand-in
# remote's own cached build would satisfy the stand-in local side's query. One cache per side is
# what keeps case (i) a real negative control, and it is also the faithful model.
#
# COST CLASS: this suite runs real `lake build` invocations against synthetic two-module packages.
# Measured wall time is a few seconds, dominated by elan/lake startup rather than compilation. It
# carries NO row in the advisory `tests/suite-cost-hints.txt`, so `suite_selection_by_cost_class`
# buckets it `unknown` -- never silently folded into `free` -- and a `--cost-class free` narrowed
# run therefore does not pull it in. That is the intended conservative placement; it is not an
# omission.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error (including the
# named elan/toolchain skip below -- a loud, named refusal, never a silent pass).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-replay-gate.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

TOOLCHAIN_LIB="${LIB_DIR}/solver-offload-toolchain-lib.sh"
[ -f "$TOOLCHAIN_LIB" ] || { echo "ERROR: expected file at $TOOLCHAIN_LIB" >&2; exit 2; }
# shellcheck source=/dev/null
source "$TOOLCHAIN_LIB"

for _fn in toolchain_lake toolchain_lake_cached; do
  if ! declare -F "$_fn" >/dev/null 2>&1; then
    echo "ERROR: ${TOOLCHAIN_LIB} defines no ${_fn} -- the replay-gate negative control cannot run without it. This is the Phase-1 wrapper this suite exists to pin; its absence is a regression, not an environment problem." >&2
    exit 2
  fi
done

# ---------------------------------------------------------------------
# Guarded skip-with-reason: elan plus the pinned toolchain. Reported explicitly and by name --
# a bare CI host without elan must not read as a pass. Same shape and same exit code as the
# sibling test-solver-offload-run-dryrun.sh's own toolchain precondition.
# ---------------------------------------------------------------------
PIN="leanprover/lean4:v4.35.0"
if ! command -v elan >/dev/null 2>&1; then
  echo "SKIP: test-solver-offload-replay-gate.sh requires 'elan' on PATH to resolve the pinned Lean toolchain (${PIN}). Not present -- this suite's three cases all drive real 'lake build' invocations and cannot be simulated. Install elan and the pin, then re-run." >&2
  exit 2
fi
if ! elan toolchain list 2>/dev/null | grep -q "v4.35.0"; then
  echo "SKIP: test-solver-offload-replay-gate.sh requires the ${PIN} toolchain to already be installed via elan (the pin the target repository and the transport both use). 'elan toolchain list' does not report it -- this suite will not trigger a multi-hundred-megabyte toolchain download of its own. Run 'elan toolchain install ${PIN}', then re-run." >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# Every lake invocation in this suite reads and writes one of THESE caches, never the real one.
# REMOTE_CACHE belongs to tree A (the machine that solved); LOCAL_CACHE to tree B (the machine
# the artifacts are carried home to). See the ISOLATION note in the header for why they are
# separate rather than one shared directory.
REMOTE_CACHE="${WORKDIR}/lake-cache-remote"
LOCAL_CACHE="${WORKDIR}/lake-cache-local"
mkdir -p "$REMOTE_CACHE" "$LOCAL_CACHE"

# lake_in <cache_dir> <cached|plain> <repo_dir> ARGS... -- runs one lake invocation against the
# named scratch cache, through the REAL library function the transport itself calls:
# `toolchain_lake_cached` for `cached` (the shipped, post-fix call shape, which sets
# LAKE_ARTIFACT_CACHE and LAKE_RESTORE_ARTIFACTS) and plain `toolchain_lake` for `plain` (the
# pre-fix call shape, which sets neither). Keeping both paths inside the shipped library is what
# binds this suite to the code rather than to a restatement of it.
lake_in() {
  local cache="$1" mode="$2" repo="$3"; shift 3
  if [ "$mode" = "cached" ]; then
    ( export LAKE_CACHE_DIR="$cache"; toolchain_lake_cached "$repo" "$@" )
  else
    ( export LAKE_CACHE_DIR="$cache"; toolchain_lake "$repo" "$@" )
  fi
}

# ---------------------------------------------------------------------
# Build the synthetic failure shape: `dep` (precompileModules) + `root` importing it.
# ---------------------------------------------------------------------
build_workspace() {
  local ws="$1"
  mkdir -p "${ws}/dep/Dep" "${ws}/root/Root"
  echo "$PIN" > "${ws}/dep/lean-toolchain"
  echo "$PIN" > "${ws}/root/lean-toolchain"
  cat > "${ws}/dep/lakefile.toml" <<'EOF'
name = "dep"
defaultTargets = ["Dep"]

[[lean_lib]]
name = "Dep"
precompileModules = true
EOF
  echo 'import Dep.Basic' > "${ws}/dep/Dep.lean"
  echo 'def depValue : Nat := 41' > "${ws}/dep/Dep/Basic.lean"
  cat > "${ws}/root/lakefile.toml" <<'EOF'
name = "root"
defaultTargets = ["Root"]

[[require]]
name = "dep"
path = "../dep"

[[lean_lib]]
name = "Root"
EOF
  echo 'import Root.Basic' > "${ws}/root/Root.lean"
  printf 'import Dep.Basic\n\ndef rootValue : Nat := depValue + 1\n' > "${ws}/root/Root/Basic.lean"
}

# Tree A stands in for the REMOTE (the machine that solved); tree B for the LOCAL side. Each is
# built independently, exactly as the cross-machine pair is.
A_WS="${WORKDIR}/A"
B_WS="${WORKDIR}/B"
build_workspace "$A_WS"
build_workspace "$B_WS"

# Tree A is built under the cache environment, exactly as the transport's own remote BUILD_CMD
# does -- `lake cache stage` can only stage what the artifact cache holds. Tree B is built WITHOUT
# it, exactly as an ordinary local `lake build` in the repository does today; that is what leaves
# B's own cache empty and makes case (i) a real refusal rather than a cache hit.
if ! lake_in "$REMOTE_CACHE" cached "${A_WS}/root" build >/dev/null 2>&1; then
  echo "ERROR: the stand-in REMOTE workspace at ${A_WS} did not build -- the suite cannot assert anything about replay against a tree that never built. This is an environment/toolchain problem, not a transport regression." >&2
  exit 2
fi
if ! lake_in "$LOCAL_CACHE" plain "${B_WS}/root" build >/dev/null 2>&1; then
  echo "ERROR: the stand-in LOCAL workspace at ${B_WS} did not build -- the suite cannot assert anything about replay against a tree that never built. This is an environment/toolchain problem, not a transport regression." >&2
  exit 2
fi

ROOT_TRACE="${A_WS}/root/.lake/build/lib/lean/Root/Basic.trace"
if [ ! -f "$ROOT_TRACE" ]; then
  echo "ERROR: expected a root module trace at ${ROOT_TRACE} after a successful build" >&2
  exit 2
fi

# Non-vacuousness precondition: the shape this suite exists to model must actually be present.
# Without an `import dynlibs` input the three cases below would be measuring nothing.
if grep -q 'import dynlibs' "$ROOT_TRACE"; then
  common_test_pass "the synthetic root module's trace carries an 'import dynlibs' input -- the cross-machine failure shape is reproduced, not assumed"
else
  common_test_fail "the synthetic root module's trace carries an 'import dynlibs' input" "no such input in ${ROOT_TRACE}; without it cases (i)-(iii) assert nothing. Has 'precompileModules = true' stopped taking effect on this toolchain?"
  echo ""
  echo "Results: ${PASSED} passed, ${FAILED} failed"
  exit 1
fi

# ---------------------------------------------------------------------
# (i) staging WITHHELD: B's root build directory wiped, nothing restored.
# ---------------------------------------------------------------------
rm -rf "${B_WS}/root/.lake/build"
OUT_I="$(lake_in "$LOCAL_CACHE" plain "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-i.jsonl" --package root Root 2>&1)"
RC_I=$?
if [ "$RC_I" -ne 0 ] && echo "$OUT_I" | grep -q 'out-of-date'; then
  common_test_pass "(i) staging withheld: the gate reports out-of-date (exit ${RC_I}) -- the baseline negative control"
else
  common_test_fail "(i) staging withheld: the gate reports out-of-date" "rc=$RC_I out=$OUT_I"
fi
if echo "$OUT_I" | grep -q 'Root.Basic'; then
  common_test_pass "(i) the gate NAMES the offending root module (Root.Basic), so a real refusal is actionable"
else
  common_test_fail "(i) the gate NAMES the offending root module (Root.Basic)" "$OUT_I"
fi

# ---------------------------------------------------------------------
# Restore B's root build the way the transport does: a real `lake cache stage` on the A side and
# a real `lake cache unstage` on the B side. The dependency dynlib's `.hash` sidecar is perturbed
# first: "the native library present locally is not the one the root was built against", which is
# exactly what a NixOS/Ubuntu `.so` pair produces.
# ---------------------------------------------------------------------
DEP_SIDECAR="${B_WS}/dep/.lake/build/lib/libdep_Dep.so.hash"
if [ ! -f "$DEP_SIDECAR" ]; then
  echo "ERROR: expected a dependency dynlib hash sidecar at ${DEP_SIDECAR}" >&2
  exit 2
fi
printf 'deadbeefdeadbeef' > "$DEP_SIDECAR"

# The three staging operations below are themselves ASSERTIONS, not setup: each goes through the
# real `toolchain_lake_cached` wrapper, and `lake cache stage` can only stage what the artifact
# cache holds -- so a wrapper that has stopped setting LAKE_ARTIFACT_CACHE makes them fail. They
# are therefore reported as case FAILURES naming that cause, never as exit-2 environment errors:
# both trees already built successfully above, so the toolchain is known good at this point and an
# exit-2 "environment" verdict here would misattribute a real regression to the host.
STAGED="${WORKDIR}/staged"
STAGE_REGRESSION_HINT="the stand-in remote path runs through toolchain_lake_cached, and 'lake cache stage' can only stage what the artifact cache holds -- if this step fails while both trees built successfully, the most likely cause is that toolchain_lake_cached has stopped setting LAKE_ARTIFACT_CACHE"
STAGING_OK=1
if ! lake_in "$REMOTE_CACHE" cached "${A_WS}/root" build -o outputs.jsonl --package root Root >/dev/null 2>&1; then
  common_test_fail "staging path: 'lake build -o outputs.jsonl --package root Root' succeeds on the stand-in remote tree" "$STAGE_REGRESSION_HINT"
  STAGING_OK=0
fi
if [ "$STAGING_OK" -eq 1 ] && ! lake_in "$REMOTE_CACHE" cached "${A_WS}/root" cache stage outputs.jsonl "$STAGED" >/dev/null 2>&1; then
  common_test_fail "staging path: 'lake cache stage' succeeds on the stand-in remote tree" "$STAGE_REGRESSION_HINT"
  STAGING_OK=0
fi
if [ "$STAGING_OK" -eq 1 ] && [ ! -f "${STAGED}/outputs.jsonl" ]; then
  common_test_fail "staging path: 'lake cache stage' produces an outputs.jsonl" "nothing at ${STAGED}/outputs.jsonl -- ${STAGE_REGRESSION_HINT}"
  STAGING_OK=0
fi
if [ "$STAGING_OK" -eq 1 ] && ! lake_in "$LOCAL_CACHE" cached "${B_WS}/root" cache unstage "$STAGED" >/dev/null 2>&1; then
  common_test_fail "staging path: 'lake cache unstage' succeeds on the stand-in local tree" "$STAGE_REGRESSION_HINT"
  STAGING_OK=0
fi
if [ "$STAGING_OK" -ne 1 ]; then
  echo "[INFO] cases (ii) and (iii) are NOT reported: they assert a verdict on a tree the staging path above failed to produce, and asserting against an unrestored tree would report a misleading verdict rather than no verdict. The staging failure above is the finding." >&2
  echo ""
  echo "Results: ${PASSED} passed, ${FAILED} failed"
  exit 1
fi
common_test_pass "staging path: a real 'lake build -o outputs.jsonl' + 'cache stage' + 'cache unstage' round trip completes through toolchain_lake_cached"

# ---------------------------------------------------------------------
# (ii) staging applied, environment WITHHELD -- the pre-fix call shape (`toolchain_lake`).
#      THIS is the case that would have caught the defect.
# ---------------------------------------------------------------------
OUT_II="$(lake_in "$LOCAL_CACHE" plain "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-ii.jsonl" --package root Root 2>&1)"
RC_II=$?
if [ "$RC_II" -ne 0 ] && echo "$OUT_II" | grep -q 'out-of-date'; then
  common_test_pass "(ii) staging applied but the cache environment WITHHELD (plain toolchain_lake): the gate still reports out-of-date (exit ${RC_II}) -- a transport that stages and unstages without setting LAKE_ARTIFACT_CACHE locally re-solves on arrival"
else
  common_test_fail "(ii) staging applied, cache environment withheld: the gate still reports out-of-date" "rc=$RC_II out=$OUT_II -- if this now passes as up-to-date, either the cache variables leaked into plain toolchain_lake (the wider blast radius the design rejected) or this tree no longer reproduces the cross-machine failure shape; do NOT weaken this assertion"
fi

# ---------------------------------------------------------------------
# (iii) staging applied, environment SET -- the shipped call shape
#       (`toolchain_lake_cached`). The positive control on the SAME tree.
# ---------------------------------------------------------------------
OUT_III="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-iii.jsonl" --package root Root 2>&1)"
RC_III=$?
if [ "$RC_III" -eq 0 ]; then
  common_test_pass "(iii) staging applied and the cache environment SET (toolchain_lake_cached): the gate reports up-to-date (exit 0) on the SAME tree case (ii) refused"
else
  common_test_fail "(iii) staging applied and the cache environment SET: the gate reports up-to-date" "rc=$RC_III out=$OUT_III -- toolchain_lake_cached no longer flips this tree's verdict, so the local side of the transport would re-solve a target the remote already solved"
fi
if echo "$OUT_III" | grep -q 'All targets up-to-date'; then
  common_test_pass "(iii) the gate's own up-to-date line is present, so exit 0 is a positive verdict rather than a vacuous success"
else
  common_test_fail "(iii) the gate's own up-to-date line is present" "$OUT_III"
fi

# ---------------------------------------------------------------------
# (iv) the shipped verify step uses the SAME invocation form these cases exercise, `-o` included.
#      Lake refuses `--package` without `-o`, so a gate missing it exits 1 on every real run and
#      reads like a refused replay rather than an invalid command line.
# ---------------------------------------------------------------------
RUN_SCRIPT="${SCRIPT_DIR}/../solver-offload-run.sh"
if [ -f "$RUN_SCRIPT" ]; then
  if grep -qE 'build --no-build -o "\$GATE_MAPPINGS"' "$RUN_SCRIPT"; then
    common_test_pass "(iv) the shipped verify step's replay gate passes '-o' alongside '--package', the form Lake requires"
  else
    common_test_fail "(iv) the shipped verify step's replay gate passes '-o' alongside '--package'" "no such invocation in ${RUN_SCRIPT} -- Lake refuses '--package' without '-o', so the gate would exit 1 on every real run and be misread as a refused replay"
  fi
else
  common_test_fail "(iv) solver-offload-run.sh is present to check the gate's invocation form against" "no file at ${RUN_SCRIPT}"
fi

# ---------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
