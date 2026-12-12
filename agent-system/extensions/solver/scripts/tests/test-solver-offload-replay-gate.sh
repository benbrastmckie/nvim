#!/usr/bin/env bash
# test-solver-offload-replay-gate.sh - THE NEGATIVE CONTROL for the cloud offload transport's
# replay gate. Its job is to FAIL if the local side of the transport ever returns to re-solving a
# target the remote already solved -- so a silent regression trips a suite instead of silently
# costing a rented machine plus a local solve.
#
# FOUR SYNTHETIC SURFACES, THREE REFUSAL TIERS. A real refused replay turned out to have at least
# three structurally distinct causes behind Lake's one identical "target is out-of-date" message,
# and only one of them is modelled by a two-module workspace. This suite now builds FOUR surfaces
# to reach all three:
#   `dep`     -- `precompileModules = true`, the only surface with a native `.so` -- tier 1.
#   `leandep` -- a Lean-only dependency, no `precompileModules`, no `extern_lib` -- tier 2.
#   `Root/Sibling.lean` -- a module inside the SAME `root` package, `meta import`-ed by the
#               traced module rather than being the target -- also feeds tier 2's diagnostic
#               (a `transitive imports (meta)` / `:importArts (meta)` input, distinct from the
#               `(public)` one `leandep` produces).
#   `Root/Basic.lean` -- the traced target itself -- tier 3 turns on ITS OWN recorded source hash,
#               no dependency involved at all.
# `Root/Basic.lean` carries `module`, `public import Dep.Basic`, `public import LeanDep.Basic`,
# and `meta import Root.Sibling` -- Lean 4.35.0 requires every module on either side of a
# `public`/`meta` import to itself carry a `module` header, confirmed live (a plain, non-`module`
# `Dep.Basic` refused with "cannot import non-`module` Dep.Basic from `module`").
#
# TIER 1 (native dynlib content hash): an Ubuntu-built and a NixOS-built `.so` of the same pinned
# revision differ in bytes, so a root module carried home from a rented machine is out-of-date
# locally however faithfully the root package itself is carried. Modelled by perturbing `dep`'s
# dynlib `.hash` sidecar.
#
# TIER 2 (non-native dependency hash): modelled NOT by perturbing `leandep`'s own `.hash` sidecar
# in isolation -- that was TRIED FIRST and MEASURED to be insufficient on this toolchain (see
# "MEASURED CORRECTION" below) -- but by making `leandep`'s REAL, REBUILT content on the LOCAL
# side genuinely differ from what the REMOTE side's `root` was staged against. This is the
# faithful model of "the local machine's copy of a Lean-only dependency is not the one the root
# was built against", the non-native sibling of tier 1's cross-machine `.so` mismatch.
#
# TIER 3 (the target's own stale recorded source hash): modelled by editing `Root/Basic.lean`'s
# REAL file content after the tree is unstaged, then reverting it byte-for-byte. No dependency is
# involved; the refusal and its reversal both turn on the target module's own content alone.
#
# MEASURED CORRECTION (do not re-introduce without re-measuring): a plan for this suite expected a
# bare sidecar/trace-field tamper -- `leandep`'s `.hash` sidecar, or the `depHash` field inside
# `Root/Basic.trace` itself -- to survive refusal under `toolchain_lake_cached`, by analogy with
# tier 1's native case. Measured directly on this toolchain (Lean/Lake 4.35.0, commit
# eb6cafb7290e8bd5f2937522d8d804f58f02bafc): it does NOT. `LAKE_ARTIFACT_CACHE=true` drives a
# content-addressed cache lookup keyed by a FRESHLY RECOMPUTED `depHash`; recomputing from
# unperturbed real files reproduces the ORIGINAL (correct) depHash regardless of what a sidecar or
# a `.trace` field on disk says, and that original depHash already has a matching cache entry (the
# one `root`'s own earlier `-o outputs.jsonl` mapping staged, which was measured to cover `dep`'s
# and `leandep`'s own artifacts too, not only `root`'s). A bare metadata tamper is therefore
# self-healing under cache mode for EVERY surface, native or not -- what tier 2 and tier 3 both
# actually need is a change that alters what a fresh recompute itself produces: real, rebuilt
# content for tier 2; real, edited-then-reverted file bytes for tier 3.
#
# THE CASES. (i)-(iv) are tier 1's presence cases; (v) is tier 2; (vi) is tier 3's refusal and
# its own restore; (vii)/(viii) rebuild a dependency from DIFFERENT source on the local side, so
# the dependency's exported artifacts move together with its dynlib; (ix)-(xi) are the LINK-ONLY
# divergence -- identical source on both sides, one differing dynlib input and nothing riding
# along -- with the `platformIndependent` flag's positive case and its one-sided mutant; a
# trailing assertion checks tiers (i)/(v)/(vi) all produce the SAME bare "out-of-date" text,
# Lake's own non-diagnostic message:
#   (i)    staging WITHHELD          -- root build wiped, nothing restored        -> out-of-date (3)
#   (ii)   staging applied, env WITHHELD (`toolchain_lake`)        -> out-of-date (3)
#   (iii)  staging applied, env SET  (`toolchain_lake_cached`)     -> up-to-date  (0)
#   (iv)   the shipped verify step's invocation form carries `-o` alongside `--package`
#   (v)    leandep's real content diverges from what root was staged against, env SET -> out-of-date (3)
#   (vi)   root's own module content edited then reverted, env SET -> out-of-date (3), then up-to-date (0)
#   (vii)  dep REBUILT FROM DIFFERENT SOURCE on the LOCAL side only, env SET: Root.Basic (has the
#          dynlib member) -> out-of-date (3); Root.NoDeps (no dynlib member at all, no other
#          dependency either) -> up-to-date (0), the contrast between a dynlib-carrying module
#          and a nil-dynlib sibling under one and the same divergence
#   (viii) under the SAME (vii) divergence, Root.Basic's own compiled `.olean` bytes are
#          unchanged -- the refusal is a KEY mismatch over identical content, not a content
#          mismatch
#   (ix)   LINK-ONLY DIVERGENCE, env SET: both sides build `dep` from IDENTICAL source and the
#          local side's `Dep` library alone carries a weak link argument, so the two
#          `libdep_Dep.so` differ in bytes -> out-of-date (3), with `Dep.Basic:importArts` and
#          the root module's source hash EQUAL across the two sides, the `libdep_Dep.so`
#          dynlib input DIFFERING, and `Root/Basic.olean` byte-identical
#   (x)    the SAME pair with `platformIndependent = true` on the `Root` library on BOTH sides
#          -> up-to-date (0), the flagged trace carrying `import dynlibs` at the nil hash
#   (xi)   the SAME pair with the flag on the SOLVING side only -> out-of-date (3); this is the
#          case that shows (x) passes because of the CONSUMING side's flag
#
# WHAT EACH DIVERGENCE CASE MODELS, stated once here rather than re-derived by a future reader.
# A root module importing one native dep exercises the dynlib member's PRESENCE (cases (i)-(iv))
# but never its CROSS-MACHINE AGREEMENT -- whether two builds of the same dependency, on two
# different machines, produce the same `libTrace` member. Two different models of that
# disagreement live here, and they are not interchangeable:
#   (vii)/(viii) -- A DIFFERENT REBUILD. `dep` is rebuilt on the local side from different
#     source (real, different content, not a sidecar/trace-field tamper -- those were measured to
#     be rescued, see "MEASURED CORRECTION" above). The dependency's `.so` AND its exported
#     `.olean` artifacts both change, so the root module's `import dynlibs` member and its
#     `Dep.Basic:importArts` input move TOGETHER: tier 2 rides along with tier 1. These cases
#     establish that a divergent dependency refuses a dynlib-carrying module while a nil-dynlib
#     sibling replays, and that the refused module's own output bytes are unaffected.
#   (ix)-(xi) -- A DIFFERENT LINK OF THE SAME SOURCE. Lake excludes `weakLinkArgs` from a
#     library's trace, so a weak `-Wl,--build-id=...` on ONE side's `Dep` library changes that
#     side's `.so` bytes and nothing else: same source, same `.olean`, same `importArts`, same
#     job keys. This is the shape a real pair of differently-provisioned hosts produces -- one
#     dynlib input differing over identical source and identical output -- reproduced on one
#     machine with no tier-2 input riding along. Every case in this group first asserts that the
#     two sides' `libdep_Dep.so` differ in sha256, so a linker that ignores the argument fails
#     the case loudly instead of letting it pass vacuously.
#
# All numbered cases drive the SAME invocation form the shipped verify step uses --
# `build --no-build -o <scratch> --package root Root` -- including the `-o`, which Lake REQUIRES
# alongside `--package` ("error: `--package` requires `-o`"). Pinning the whole form here means a
# future edit that drops `-o` fails this suite instead of producing an exit-1 invocation error at
# transport runtime that reads like a refused replay.
#
# Case (ii) is the regression test proper: it is the cell the transport sat in before the cache
# environment was set on the local side, and it is the case that would have caught the defect.
# Case (iii) is the positive control that keeps (i) and (ii) from passing vacuously -- it asserts
# the SAME tree flips to up-to-date under the real `toolchain_lake_cached` wrapper. Case (v)'s own
# restore (leandep's content reverted and rebuilt) and case (vi)'s own restore play the same
# non-vacuousness role for tiers 2 and 3.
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
# COST CLASS: this suite runs real `lake build` invocations against synthetic four-module
# packages. Measured wall time is a few seconds, dominated by elan/lake startup rather than
# compilation. It carries NO row in the advisory `tests/suite-cost-hints.txt`, so
# `suite_selection_by_cost_class` buckets it `unknown` -- never silently folded into `free` -- and
# a `--cost-class free` narrowed run therefore does not pull it in. That is the intended
# conservative placement; it is not an omission.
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
# Build the synthetic failure shape: `dep` (precompileModules, tier 1) + `leandep` (Lean-only,
# tier 2) + `Root/Sibling.lean` (meta-imported sibling inside `root`, feeds tier 2's `(meta)`
# input) + `root` (whose traced module, `Root/Basic.lean`, is itself tier 3's subject).
# ---------------------------------------------------------------------
build_workspace() {
  local ws="$1" leandep_val="${2:-7}" dep_lib_extra="${3:-}"
  mkdir -p "${ws}/dep/Dep" "${ws}/leandep/LeanDep" "${ws}/root/Root"
  echo "$PIN" > "${ws}/dep/lean-toolchain"
  echo "$PIN" > "${ws}/leandep/lean-toolchain"
  echo "$PIN" > "${ws}/root/lean-toolchain"
  cat > "${ws}/dep/lakefile.toml" <<'EOF'
name = "dep"
defaultTargets = ["Dep"]

[[lean_lib]]
name = "Dep"
precompileModules = true
EOF
  # An optional extra line for the `Dep` library table (the last table in the file, so an
  # appended key lands in it) -- cases (ix)-(xi) pass a `weakLinkArgs` line for ONE side only.
  if [ -n "$dep_lib_extra" ]; then
    printf '%s\n' "$dep_lib_extra" >> "${ws}/dep/lakefile.toml"
  fi
  # `Dep.Basic` carries `module` + `public def`: `Root/Basic.lean` (below) is itself a `module`
  # file and Lake 4.35.0 refuses "cannot import non-`module` Dep.Basic from `module`" otherwise --
  # measured live, not assumed.
  cat > "${ws}/dep/Dep.lean" <<'EOF'
module

public import Dep.Basic
EOF
  cat > "${ws}/dep/Dep/Basic.lean" <<'EOF'
module

public def depValue : Nat := 41
EOF
  cat > "${ws}/leandep/lakefile.toml" <<'EOF'
name = "leandep"
defaultTargets = ["LeanDep"]

[[lean_lib]]
name = "LeanDep"
EOF
  echo 'import LeanDep.Basic' > "${ws}/leandep/LeanDep.lean"
  cat > "${ws}/leandep/LeanDep/Basic.lean" <<EOF
module

public def leanDepValue : Nat := ${leandep_val}
EOF
  cat > "${ws}/root/lakefile.toml" <<'EOF'
name = "root"
defaultTargets = ["Root"]

[[require]]
name = "dep"
path = "../dep"

[[require]]
name = "leandep"
path = "../leandep"

[[lean_lib]]
name = "Root"
EOF
  printf 'import Root.Basic\nimport Root.NoDeps\n' > "${ws}/root/Root.lean"
  cat > "${ws}/root/Root/Sibling.lean" <<'EOF'
module

public def siblingValue : Nat := 99
EOF
  # Phase 7's nil-dynlib-trace sibling: a module inside the SAME root package that imports
  # NOTHING -- no `dep`, no `leandep`, no `Root.Sibling`. Its own trace carries no `import
  # dynlibs` input at all, the exact shape of the real control's `Expect` module (whose nil
  # dynlib trace is what let it survive a cross-machine divergence that refused everything else).
  cat > "${ws}/root/Root/NoDeps.lean" <<'EOF'
module

public def noDepsValue : Nat := 1
EOF
  cat > "${ws}/root/Root/Basic.lean" <<'EOF'
module

public import Dep.Basic
public import LeanDep.Basic
meta import Root.Sibling

def rootValue : Nat := depValue + leanDepValue + 1
EOF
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

# Same precondition, for the two surfaces cases (v)/(vi) below depend on: without these two
# inputs, the non-native (tier 2) and meta-imported-sibling shapes are assumed, not reproduced.
if grep -q 'LeanDep.Basic:importArts' "$ROOT_TRACE" && grep -q 'transitive imports (public)' "$ROOT_TRACE"; then
  common_test_pass "the synthetic root module's trace carries a 'LeanDep.Basic:importArts' / 'transitive imports (public)' input -- the non-native dependency shape is reproduced, not assumed"
else
  common_test_fail "the synthetic root module's trace carries a 'LeanDep.Basic:importArts' / 'transitive imports (public)' input" "no such input in ${ROOT_TRACE}; without it case (v) asserts nothing"
  echo ""
  echo "Results: ${PASSED} passed, ${FAILED} failed"
  exit 1
fi
if grep -q 'Root.Sibling:importArts (meta)' "$ROOT_TRACE" && grep -q 'transitive imports (meta)' "$ROOT_TRACE"; then
  common_test_pass "the synthetic root module's trace carries a 'Root.Sibling:importArts (meta)' / 'transitive imports (meta)' input -- the meta-imported sibling shape is reproduced, not assumed"
else
  common_test_fail "the synthetic root module's trace carries a 'Root.Sibling:importArts (meta)' / 'transitive imports (meta)' input" "no such input in ${ROOT_TRACE}; this is the shape the real control's own 'Expect transitive imports (meta)' input named"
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
if echo "$OUT_I" | grep -qE 'Root(\.(Basic|Sibling))?'; then
  common_test_pass "(i) the gate NAMES the offending module under Root (Root, Root.Basic, or Root.Sibling, whichever the build graph reaches first with nothing restored), so a real refusal is actionable"
else
  common_test_fail "(i) the gate NAMES the offending module under Root" "$OUT_I"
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
# (v) TIER 2: leandep's real content diverges from what root was staged against, environment SET.
#
# NOT a bare `.hash` sidecar tamper -- see "MEASURED CORRECTION" in the header comment for why
# that was tried first and found to be rescued by toolchain_lake_cached on this toolchain, for
# BOTH the native and the non-native surface alike. What actually reproduces a non-rescuable tier
# 2 refusal is the same thing tier 1's REAL cross-machine case is (a genuinely different build on
# each side): leandep is rebuilt on the LOCAL tree with DIFFERENT content, so a fresh recompute of
# its own depHash no longer matches the one `root`'s earlier staging round trip cached.
# ---------------------------------------------------------------------
LEANDEP_BASIC="${B_WS}/leandep/LeanDep/Basic.lean"
cat > "$LEANDEP_BASIC" <<'EOF'
module

public def leanDepValue : Nat := 999
EOF
if ! lake_in "$LOCAL_CACHE" plain "${B_WS}/leandep" build >/dev/null 2>&1; then
  common_test_fail "(v) setup: the stand-in LOCAL leandep rebuilds with its diverged content" "rebuild failed -- environment problem, not the assertion under test"
else
  OUT_V="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-v.jsonl" --package root Root 2>&1)"
  RC_V=$?
  if [ "$RC_V" -ne 0 ] && echo "$OUT_V" | grep -q 'out-of-date'; then
    common_test_pass "(v) leandep's real content diverges from what root was staged against, cache environment SET: the gate still reports out-of-date (exit ${RC_V}) -- a non-native dependency mismatch is NOT rescued by LAKE_ARTIFACT_CACHE any more than tier 1's native mismatch would be if the .so content itself (not just its sidecar) genuinely differed"
  else
    common_test_fail "(v) leandep's real content diverges from what root was staged against, cache environment SET: the gate reports out-of-date" "rc=$RC_V out=$OUT_V"
  fi
fi

# Positive control / non-vacuousness for (v): revert leandep's content byte-for-byte and rebuild;
# the SAME tree must flip back to up-to-date.
cat > "$LEANDEP_BASIC" <<EOF
module

public def leanDepValue : Nat := 7
EOF
if ! lake_in "$LOCAL_CACHE" plain "${B_WS}/leandep" build >/dev/null 2>&1; then
  common_test_fail "(v) restore: the stand-in LOCAL leandep rebuilds after its content is reverted" "rebuild failed -- environment problem, not the assertion under test"
else
  OUT_V_RESTORE="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-v-restore.jsonl" --package root Root 2>&1)"
  if [ $? -eq 0 ] && echo "$OUT_V_RESTORE" | grep -q 'up-to-date'; then
    common_test_pass "(v) restore: reverting leandep's content byte-for-byte and rebuilding flips the SAME tree back to up-to-date -- (v) is not vacuous"
  else
    common_test_fail "(v) restore: reverting leandep's content flips the tree back to up-to-date" "out=$OUT_V_RESTORE"
  fi
fi

# ---------------------------------------------------------------------
# (vi) TIER 3: the target module's OWN recorded source hash goes stale, no dependency involved.
#
# Also NOT a bare `.trace` field edit -- see "MEASURED CORRECTION" in the header comment. Editing
# only the `depHash` field (or an inputs[] entry) inside Root/Basic.trace by hand was measured to
# be rescued identically: toolchain_lake_cached recomputes depHash fresh from the real files and
# finds the original (unedited) depHash already cached. What actually reproduces tier 3 is editing
# the target module's REAL file content -- the one thing a cache lookup cannot rescue, because no
# cache entry for the NEW content has ever been staged -- then reverting it byte-for-byte.
# ---------------------------------------------------------------------
ROOT_BASIC_LEAN="${B_WS}/root/Root/Basic.lean"
cp "$ROOT_BASIC_LEAN" "${ROOT_BASIC_LEAN}.orig"
printf '\n-- tier-3 probe: this comment has no semantic effect\n' >> "$ROOT_BASIC_LEAN"
OUT_VI="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-vi.jsonl" --package root Root 2>&1)"
RC_VI=$?
if [ "$RC_VI" -ne 0 ] && echo "$OUT_VI" | grep -q 'out-of-date'; then
  common_test_pass "(vi) root's own module content edited, cache environment SET: the gate reports out-of-date (exit ${RC_VI}) with NO dependency involved -- the third tier the dispatch's own forensic reconstruction found and the original two-surface control could not reach"
else
  common_test_fail "(vi) root's own module content edited, cache environment SET: the gate reports out-of-date" "rc=$RC_VI out=$OUT_VI"
fi

# Restore byte-for-byte: the positive control that keeps (vi) non-vacuous.
cp "${ROOT_BASIC_LEAN}.orig" "$ROOT_BASIC_LEAN"
OUT_VI_RESTORE="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-vi-restore.jsonl" --package root Root 2>&1)"
if [ $? -eq 0 ] && echo "$OUT_VI_RESTORE" | grep -q 'up-to-date'; then
  common_test_pass "(vi) restore: reverting root's own module content byte-for-byte flips the SAME tree back to up-to-date -- (vi) is not vacuous"
else
  common_test_fail "(vi) restore: reverting root's own module content flips the tree back to up-to-date" "out=$OUT_VI_RESTORE"
fi

# ---------------------------------------------------------------------
# (vii)/(viii) A DEPENDENCY REBUILT FROM DIFFERENT SOURCE: a key divergence over byte-identical
# root output, and the contrast between a dynlib-carrying module and a nil-dynlib sibling under
# the SAME divergence (a nil-dynlib module replays; its dynlib-carrying sibling does not).
#
# dep's own REAL .so content is changed by rebuilding dep WITH DIFFERENT SOURCE on the LOCAL
# side only, never touching root's own files at all. Per the MEASURED CORRECTION above, a bare
# sidecar tamper is rescued by toolchain_lake_cached; only genuine content divergence reproduces
# a non-rescuable refusal, exactly as tiers 2 and 3 above required for their own surfaces.
#
# WHAT THIS MODEL CARRIES ALONG: a rebuild from different source changes dep's exported `.olean`
# artifacts as well as its `.so`, so Root.Basic's `Dep.Basic:importArts` input moves together
# with its `import dynlibs` member. These cases therefore establish that a `libTrace` member
# differing is SUFFICIENT for the refusal-over-identical-output shape; they do not isolate it.
# The link-only divergence, with identical source and one differing input, is cases (ix)-(xi).
# ---------------------------------------------------------------------
DEP_BASIC="${B_WS}/dep/Dep/Basic.lean"
cp "$DEP_BASIC" "${DEP_BASIC}.orig"
cat > "$DEP_BASIC" <<'EOF'
module

public def depValue : Nat := 4141
EOF
if ! lake_in "$LOCAL_CACHE" plain "${B_WS}/dep" build >/dev/null 2>&1; then
  common_test_fail "(vii)/(viii) setup: the stand-in LOCAL dep rebuilds with its diverged content" "rebuild failed -- environment problem, not the assertion under test"
else
  # Non-vacuousness: Root.NoDeps's own trace must genuinely carry the NIL hash for 'import
  # dynlibs' (`00000000000006bb`, measured live -- a module with no native dependency at all
  # still carries the KEY with the nil value, never an absent key; this is exactly the real
  # `Expect.trace` shape the task description measured) -- otherwise the contrast below asserts
  # nothing.
  NODEPS_TRACE="${A_WS}/root/.lake/build/lib/lean/Root/NoDeps.trace"
  if [ -f "$NODEPS_TRACE" ] && grep -q '"import dynlibs", "00000000000006bb"' "$NODEPS_TRACE"; then
    common_test_pass "(vii) precondition: Root.NoDeps's own trace carries the NIL 'import dynlibs' hash (00000000000006bb) -- the nil-trace contrast is reproduced, not assumed, matching the real 'Expect' module's own measured shape"
  else
    common_test_fail "(vii) precondition: Root.NoDeps's own trace carries the nil 'import dynlibs' hash" "$(cat "$NODEPS_TRACE" 2>&1 || echo "missing: $NODEPS_TRACE")"
  fi

  ROOT_BASIC_OLEAN="${B_WS}/root/.lake/build/lib/lean/Root/Basic.olean"
  OLEAN_HASH_BEFORE="$(sha256sum "$ROOT_BASIC_OLEAN" 2>/dev/null | awk '{print $1}')"

  OUT_VII_BASIC="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-vii-basic.jsonl" --package root Root.Basic 2>&1)"
  RC_VII_BASIC=$?
  OUT_VII_NODEPS="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-vii-nodeps.jsonl" --package root Root.NoDeps 2>&1)"
  RC_VII_NODEPS=$?

  OLEAN_HASH_AFTER="$(sha256sum "$ROOT_BASIC_OLEAN" 2>/dev/null | awk '{print $1}')"

  if [ "$RC_VII_BASIC" -ne 0 ] && echo "$OUT_VII_BASIC" | grep -q 'out-of-date'; then
    common_test_pass "(vii) the elimination-argument contrast, half A: Root.Basic (carries the dynlib member) refuses after dep's REAL content diverges on the local side -- exit ${RC_VII_BASIC}"
  else
    common_test_fail "(vii) the elimination-argument contrast, half A: Root.Basic refuses" "rc=$RC_VII_BASIC out=$OUT_VII_BASIC"
  fi
  if [ "$RC_VII_NODEPS" -eq 0 ]; then
    common_test_pass "(vii) the elimination-argument contrast, half B: Root.NoDeps (carries NO dynlib member) stays up-to-date under the SAME dep divergence -- the synthetic analogue of the one real key that matched"
  else
    common_test_fail "(vii) the elimination-argument contrast, half B: Root.NoDeps stays up-to-date" "rc=$RC_VII_NODEPS out=$OUT_VII_NODEPS"
  fi

  if [ -n "$OLEAN_HASH_BEFORE" ] && [ "$OLEAN_HASH_BEFORE" = "$OLEAN_HASH_AFTER" ]; then
    common_test_pass "(viii) key divergence over identical content: Root.Basic's own compiled .olean bytes are UNCHANGED by dep's content divergence (sha256 ${OLEAN_HASH_BEFORE:0:12}...) -- the refusal in (vii) is a KEY mismatch over a faithful content transport, not a content mismatch, exactly as the real run's shared payload was found byte-identical under two different keys"
  else
    common_test_fail "(viii) key divergence over identical content: Root.Basic's own .olean bytes are unchanged" "before=$OLEAN_HASH_BEFORE after=$OLEAN_HASH_AFTER"
  fi
fi

# Restore dep's content byte-for-byte and rebuild -- the positive control that keeps (vii)/(viii)
# non-vacuous and leaves the tree clean for anything that runs after this suite.
cp "${DEP_BASIC}.orig" "$DEP_BASIC"
if ! lake_in "$LOCAL_CACHE" plain "${B_WS}/dep" build >/dev/null 2>&1; then
  common_test_fail "(vii)/(viii) restore: the stand-in LOCAL dep rebuilds after its content is reverted" "rebuild failed"
else
  OUT_VII_RESTORE="$(lake_in "$LOCAL_CACHE" cached "${B_WS}/root" build --no-build -o "${WORKDIR}/gate-vii-restore.jsonl" --package root Root.Basic 2>&1)"
  if [ $? -eq 0 ] && echo "$OUT_VII_RESTORE" | grep -q 'up-to-date'; then
    common_test_pass "(vii)/(viii) restore: reverting dep's content byte-for-byte and rebuilding flips Root.Basic back to up-to-date -- (vii)/(viii) are not vacuous"
  else
    common_test_fail "(vii)/(viii) restore: reverting dep's content flips Root.Basic back to up-to-date" "out=$OUT_VII_RESTORE"
  fi
fi

# ---------------------------------------------------------------------
# (ix)-(xi) THE LINK-ONLY DIVERGENCE: identical source on both sides, one differing dynlib input.
#
# A SEPARATE two-sided pair, LD_A (the solving side) and LD_B (the consuming side), each with its
# own scratch cache, built from byte-identical source. LD_B's `Dep` library alone carries
# `weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]`. Lake excludes weak arguments from the library's
# trace, so nothing Lake hashes on the way INTO the link differs between the two sides; only the
# linked `.so` bytes do, and with them the one `import dynlibs` member of the root module's key.
#
# The three cases share one pair and run in a fixed order, each a full stage / unstage / gate
# round trip through the shipped wrappers:
#   (ix) no flag on either side                  -> refused
#   (x)  `platformIndependent = true` on BOTH    -> replays
#   (xi) the flag on the solving side ONLY       -> refused
# (xi) is what makes (x) meaningful: it shows the replay in (x) turns on the CONSUMING side's
# flag, not on something else the flagged round trip happened to change.
# ---------------------------------------------------------------------
LD_A="${WORKDIR}/LD-A"
LD_B="${WORKDIR}/LD-B"
LD_REMOTE_CACHE="${WORKDIR}/lake-cache-ld-remote"
LD_LOCAL_CACHE="${WORKDIR}/lake-cache-ld-local"
LD_WEAK_LINK_LINE='weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]'
LD_FLAG_LINE='platformIndependent = true'
NIL_HASH="00000000000006bb"
mkdir -p "$LD_REMOTE_CACHE" "$LD_LOCAL_CACHE"
build_workspace "$LD_A"
build_workspace "$LD_B" 7 "$LD_WEAK_LINK_LINE"

LD_A_SO="${LD_A}/dep/.lake/build/lib/libdep_Dep.so"
LD_B_SO="${LD_B}/dep/.lake/build/lib/libdep_Dep.so"
LD_A_TRACE="${LD_A}/root/.lake/build/lib/lean/Root/Basic.trace"

# trace_leaf <trace_file> <key_suffix> -- echoes the hash of the ONE flattened input of
# <trace_file> whose leaf key ends with <key_suffix> (empty when there is none). Flattening is
# the shipped diagnostic's own (`_toolchain_trace_flatten_jq`), so a leaf here is named exactly
# as the diagnostic names it. Suffix matching is what lets one call address a path-keyed leaf
# (a dynlib, the module's own source) on either side, whose absolute prefix differs by tree.
trace_leaf() {
  # shellcheck disable=SC2154  # assigned by the toolchain library sourced above
  jq -r --arg s "$2" "${_toolchain_trace_flatten_jq} | to_entries[] | select(.key | endswith(\$s)) | .value" "$1" 2>/dev/null | head -1
}

# ld_so_differ -- 0 when the two sides' `libdep_Dep.so` both exist and differ in sha256. Every
# case below calls it BEFORE asserting anything about the gate.
ld_so_differ() {
  local a b
  a="$(sha256sum "$LD_A_SO" 2>/dev/null | awk '{print $1}')"
  b="$(sha256sum "$LD_B_SO" 2>/dev/null | awk '{print $1}')"
  [ -n "$a" ] && [ -n "$b" ] && [ "$a" != "$b" ]
}

# ld_root_flag <on|off> <workspace> -- sets or clears `platformIndependent = true` on the
# workspace's `Root` library (the last table of its lakefile, so an appended key lands in it).
ld_root_flag() {
  local state="$1" lf="${2}/root/lakefile.toml"
  sed -i "/^${LD_FLAG_LINE}\$/d" "$lf"
  if [ "$state" = "on" ]; then
    printf '%s\n' "$LD_FLAG_LINE" >> "$lf"
  fi
}

# ld_round_trip <tag> -- one transport round trip on the pair, in the shipped form: stage LD_A's
# root outputs, wipe LD_B's root build directory, unstage on LD_B, run the replay gate on LD_B.
# Sets LD_RC / LD_OUT to the GATE's own exit status and output. Returns 1 (LD_OUT naming the
# step) when a step BEFORE the gate failed, so a caller never asserts a verdict on a tree the
# staging path did not produce.
ld_round_trip() {
  local tag="$1"
  local staged="${WORKDIR}/ld-staged-${tag}"
  LD_RC=""
  LD_OUT=""
  if ! lake_in "$LD_REMOTE_CACHE" cached "${LD_A}/root" build -o outputs.jsonl --package root Root >/dev/null 2>&1; then
    LD_OUT="solving side: 'lake build -o outputs.jsonl --package root Root' failed"
    return 1
  fi
  if ! lake_in "$LD_REMOTE_CACHE" cached "${LD_A}/root" cache stage outputs.jsonl "$staged" >/dev/null 2>&1; then
    LD_OUT="solving side: 'lake cache stage' failed"
    return 1
  fi
  rm -rf "${LD_B}/root/.lake/build"
  if ! lake_in "$LD_LOCAL_CACHE" cached "${LD_B}/root" cache unstage "$staged" >/dev/null 2>&1; then
    LD_OUT="consuming side: 'lake cache unstage' failed"
    return 1
  fi
  LD_OUT="$(lake_in "$LD_LOCAL_CACHE" cached "${LD_B}/root" build --no-build -o "${WORKDIR}/gate-ld-${tag}.jsonl" --package root Root 2>&1)"
  LD_RC=$?
  return 0
}

# LD_A is built under the cache environment (the solving side stages from its cache); LD_B is
# built WITHOUT it, as an ordinary local build is, which leaves LD_B's own cache holding nothing
# of its own and so keeps a refusal there a real refusal.
LD_PAIR_BUILT=1
lake_in "$LD_REMOTE_CACHE" cached "${LD_A}/root" build >/dev/null 2>&1 || LD_PAIR_BUILT=0
lake_in "$LD_LOCAL_CACHE" plain "${LD_B}/root" build >/dev/null 2>&1 || LD_PAIR_BUILT=0

if [ "$LD_PAIR_BUILT" -ne 1 ]; then
  common_test_fail "(ix)-(xi) setup: both sides of the link-divergence pair build" "one of ${LD_A}/root, ${LD_B}/root did not build -- does this toolchain reject '${LD_WEAK_LINK_LINE}' on a lean_lib?"
elif ! ld_so_differ; then
  common_test_fail "(ix)-(xi) precondition: the two sides' libdep_Dep.so differ in sha256 over identical source" "A=$(sha256sum "$LD_A_SO" 2>&1) B=$(sha256sum "$LD_B_SO" 2>&1) -- the weak link argument did not change the linked bytes, so cases (ix)-(xi) would assert nothing about a link divergence and are NOT reported"
else
  common_test_pass "(ix)-(xi) precondition: the two sides' libdep_Dep.so differ in sha256 although both sides build dep from identical source -- the divergence comes from the link alone"

  # LD_B's own BUILT trace and olean are read before the first round trip wipes its root build.
  LD_B_TRACE_BUILT="${WORKDIR}/ld-b-built-Basic.trace"
  cp "${LD_B}/root/.lake/build/lib/lean/Root/Basic.trace" "$LD_B_TRACE_BUILT" 2>/dev/null
  LD_A_OLEAN_SHA="$(sha256sum "${LD_A}/root/.lake/build/lib/lean/Root/Basic.olean" 2>/dev/null | awk '{print $1}')"
  LD_B_OLEAN_SHA="$(sha256sum "${LD_B}/root/.lake/build/lib/lean/Root/Basic.olean" 2>/dev/null | awk '{print $1}')"

  LD_ARTS_A="$(trace_leaf "$LD_A_TRACE" 'Dep.Basic:importArts')"
  LD_ARTS_B="$(trace_leaf "$LD_B_TRACE_BUILT" 'Dep.Basic:importArts')"
  LD_SRC_A="$(trace_leaf "$LD_A_TRACE" '/root/Root/Basic.lean')"
  LD_SRC_B="$(trace_leaf "$LD_B_TRACE_BUILT" '/root/Root/Basic.lean')"
  LD_DYN_A="$(trace_leaf "$LD_A_TRACE" '/libdep_Dep.so')"
  LD_DYN_B="$(trace_leaf "$LD_B_TRACE_BUILT" '/libdep_Dep.so')"

  # ---- (ix) no flag on either side: refused, on one differing input.
  if ! ld_round_trip ix; then
    common_test_fail "(ix) link-only divergence: the stage/unstage round trip completes" "$LD_OUT"
  else
    if [ "$LD_RC" -eq 3 ] && echo "$LD_OUT" | grep -q 'out-of-date'; then
      common_test_pass "(ix) link-only divergence, cache environment SET: the gate reports out-of-date (exit 3) on a pair built from identical source whose dep dynlibs differ only by their link"
    else
      common_test_fail "(ix) link-only divergence, cache environment SET: the gate reports out-of-date (exit 3)" "rc=$LD_RC out=$LD_OUT"
    fi
  fi
  if [ -n "$LD_ARTS_A" ] && [ "$LD_ARTS_A" = "$LD_ARTS_B" ]; then
    common_test_pass "(ix) the two sides' traces carry an EQUAL 'Dep.Basic:importArts' input -- no tier-2 input rides along with the dynlib divergence"
  else
    common_test_fail "(ix) the two sides' traces carry an equal 'Dep.Basic:importArts' input" "A=${LD_ARTS_A:-(none)} B=${LD_ARTS_B:-(none)}"
  fi
  if [ -n "$LD_SRC_A" ] && [ "$LD_SRC_A" = "$LD_SRC_B" ]; then
    common_test_pass "(ix) the two sides' traces carry an EQUAL source hash for Root/Basic.lean -- the two sides built the same source"
  else
    common_test_fail "(ix) the two sides' traces carry an equal source hash for Root/Basic.lean" "A=${LD_SRC_A:-(none)} B=${LD_SRC_B:-(none)}"
  fi
  if [ -n "$LD_DYN_A" ] && [ -n "$LD_DYN_B" ] && [ "$LD_DYN_A" != "$LD_DYN_B" ]; then
    common_test_pass "(ix) the two sides' traces carry a DIFFERING 'import dynlibs' entry for libdep_Dep.so -- the one input the refusal turns on"
  else
    common_test_fail "(ix) the two sides' traces carry a differing 'import dynlibs' entry for libdep_Dep.so" "A=${LD_DYN_A:-(none)} B=${LD_DYN_B:-(none)}"
  fi
  if [ -n "$LD_A_OLEAN_SHA" ] && [ "$LD_A_OLEAN_SHA" = "$LD_B_OLEAN_SHA" ]; then
    common_test_pass "(ix) Root/Basic.olean is byte-identical on the two sides (sha256 ${LD_A_OLEAN_SHA:0:12}...) -- the refusal is a key mismatch over identical output"
  else
    common_test_fail "(ix) Root/Basic.olean is byte-identical on the two sides" "A=${LD_A_OLEAN_SHA:-(none)} B=${LD_B_OLEAN_SHA:-(none)}"
  fi

  # ---- (x) the flag on BOTH sides: replays.
  ld_root_flag on "$LD_A"
  ld_root_flag on "$LD_B"
  if ! ld_so_differ; then
    common_test_fail "(x) precondition: the two sides' libdep_Dep.so still differ in sha256" "the flag case would pass for the wrong reason"
  elif ! ld_round_trip x; then
    common_test_fail "(x) the flag on both sides: the stage/unstage round trip completes" "$LD_OUT"
  else
    if [ "$LD_RC" -eq 0 ] && echo "$LD_OUT" | grep -q 'All targets up-to-date'; then
      common_test_pass "(x) 'platformIndependent = true' on the Root library on BOTH sides: the gate reports up-to-date (exit 0) on the SAME pair case (ix) refused, the dynlibs still differing"
    else
      common_test_fail "(x) 'platformIndependent = true' on the Root library on both sides: the gate reports up-to-date (exit 0)" "rc=$LD_RC out=$LD_OUT"
    fi
    LD_DYN_FLAGGED="$(trace_leaf "$LD_A_TRACE" 'import dynlibs')"
    if [ "$LD_DYN_FLAGGED" = "$NIL_HASH" ]; then
      common_test_pass "(x) the flagged trace carries 'import dynlibs' at the nil hash (${NIL_HASH}) -- the flag removes the dynlib members from the key rather than making them agree"
    else
      common_test_fail "(x) the flagged trace carries 'import dynlibs' at the nil hash (${NIL_HASH})" "got '${LD_DYN_FLAGGED:-(none)}' in ${LD_A_TRACE}"
    fi
  fi

  # ---- (xi) the flag on the SOLVING side only: refused.
  ld_root_flag off "$LD_B"
  if ! ld_so_differ; then
    common_test_fail "(xi) precondition: the two sides' libdep_Dep.so still differ in sha256" "the one-sided case would assert nothing"
  elif ! ld_round_trip xi; then
    common_test_fail "(xi) the flag on the solving side only: the stage/unstage round trip completes" "$LD_OUT"
  else
    if [ "$LD_RC" -eq 3 ] && echo "$LD_OUT" | grep -q 'out-of-date'; then
      common_test_pass "(xi) the flag on the SOLVING side only: the gate reports out-of-date (exit 3) -- case (x) replays because of the CONSUMING side's flag"
    else
      common_test_fail "(xi) the flag on the solving side only: the gate reports out-of-date (exit 3)" "rc=$LD_RC out=$LD_OUT -- if this replays, case (x) is not evidence about the consuming side's flag; do NOT weaken this assertion"
    fi
  fi
fi

# ---------------------------------------------------------------------
# All three tiers (i native/withheld, v non-native, vi the target's own source) produce the SAME
# bare "out-of-date" text -- Lake's own refusal message does not distinguish them. This is the
# measured justification for Phase 2's per-input diagnostic existing at all.
# ---------------------------------------------------------------------
if echo "$OUT_I" | grep -q 'out-of-date' && echo "$OUT_V" | grep -q 'out-of-date' && echo "$OUT_VI" | grep -q 'out-of-date'; then
  common_test_pass "tiers (i)/(v)/(vi) all produce the identical bare 'out-of-date' refusal text, confirming the gate's own message cannot discriminate between a withheld-staging baseline, a non-native dependency mismatch, and the target's own stale source hash"
else
  common_test_fail "tiers (i)/(v)/(vi) all produce the identical bare 'out-of-date' refusal text" "i=$OUT_I v=$OUT_V vi=$OUT_VI"
fi

# ---------------------------------------------------------------------
# toolchain_trace_input_diff: unit coverage against synthetic trace-file pairs, not a transport
# run -- cheap, and exercises each of the three tiers plus the two non-vacuous edge cases
# (identical pair; recomputed trace absent) independently of whether lake build actually refuses.
# ---------------------------------------------------------------------
FIXTURE_ROOT="${WORKDIR}/diff-fixtures"
mkdir -p "$FIXTURE_ROOT"

# fixture_pair <name> <stored_json> <fresh_json_or_empty> -- writes <name>.trace (and, unless
# <fresh_json_or_empty> is the literal string "ABSENT", <name>.trace.nobuild) under a scratch
# repo's own .lake/build/lib/lean/ directory, mirroring where toolchain_trace_input_diff expects
# them for module name "Fake".
fixture_pair() {
  local name="$1" stored="$2" fresh="$3"
  local repo="${FIXTURE_ROOT}/${name}"
  local dir="${repo}/.lake/build/lib/lean"
  mkdir -p "$dir"
  printf '%s' "$stored" > "${dir}/Fake.trace"
  if [ "$fresh" != "ABSENT" ]; then
    printf '%s' "$fresh" > "${dir}/Fake.trace.nobuild"
  fi
  echo "$repo"
}

# (a) tier 1: an `import dynlibs` entry differs.
REPO_A="$(fixture_pair tier1-native \
  '{"inputs":[["libs",[["import dynlibs",[["/fake/libdep.so","HASH_STORED"]]]]]],"depHash":"DEP_STORED"}' \
  '{"inputs":[["libs",[["import dynlibs",[["/fake/libdep.so","HASH_FRESH"]]]]]],"depHash":"DEP_FRESH"}')"
OUT_DIFF_A="$(toolchain_trace_input_diff "$REPO_A" "Fake" 2>&1)"
if echo "$OUT_DIFF_A" | grep -q "tier 1" && echo "$OUT_DIFF_A" | grep -q 'HASH_STORED' && echo "$OUT_DIFF_A" | grep -q 'HASH_FRESH'; then
  common_test_pass "toolchain_trace_input_diff names a differing 'import dynlibs' entry as tier 1, with both hashes"
else
  common_test_fail "toolchain_trace_input_diff names a differing 'import dynlibs' entry as tier 1, with both hashes" "$OUT_DIFF_A"
fi

# (b) tier 2: a `:importArts` entry differs.
REPO_B="$(fixture_pair tier2-nonnative \
  '{"inputs":[["deps",[["imports",[["Dep.Basic:importArts","ARTS_STORED"]]]]]],"depHash":"DEP_STORED"}' \
  '{"inputs":[["deps",[["imports",[["Dep.Basic:importArts","ARTS_FRESH"]]]]]],"depHash":"DEP_FRESH"}')"
OUT_DIFF_B="$(toolchain_trace_input_diff "$REPO_B" "Fake" 2>&1)"
if echo "$OUT_DIFF_B" | grep -q "tier 2" && echo "$OUT_DIFF_B" | grep -q 'ARTS_STORED' && echo "$OUT_DIFF_B" | grep -q 'ARTS_FRESH'; then
  common_test_pass "toolchain_trace_input_diff names a differing ':importArts' entry as tier 2, with both hashes"
else
  common_test_fail "toolchain_trace_input_diff names a differing ':importArts' entry as tier 2, with both hashes" "$OUT_DIFF_B"
fi

# (c) tier 3: the module's own source-file entry differs, no dependency involved.
REPO_C="$(fixture_pair tier3-ownsource \
  '{"inputs":[["/fake/repo/Fake.lean","SRC_STORED"]],"depHash":"DEP_STORED"}' \
  '{"inputs":[["/fake/repo/Fake.lean","SRC_FRESH"]],"depHash":"DEP_FRESH"}')"
OUT_DIFF_C="$(toolchain_trace_input_diff "$REPO_C" "Fake" 2>&1)"
if echo "$OUT_DIFF_C" | grep -q "tier 3" && echo "$OUT_DIFF_C" | grep -q 'SRC_STORED' && echo "$OUT_DIFF_C" | grep -q 'SRC_FRESH'; then
  common_test_pass "toolchain_trace_input_diff names a differing module-source entry as tier 3, with both hashes, no dependency involved"
else
  common_test_fail "toolchain_trace_input_diff names a differing module-source entry as tier 3, with both hashes" "$OUT_DIFF_C"
fi

# (d) identical pair: no differing input to name.
REPO_D="$(fixture_pair identical-pair \
  '{"inputs":[["/fake/repo/Fake.lean","SAME_HASH"]],"depHash":"SAME_DEP"}' \
  '{"inputs":[["/fake/repo/Fake.lean","SAME_HASH"]],"depHash":"SAME_DEP"}')"
OUT_DIFF_D="$(toolchain_trace_input_diff "$REPO_D" "Fake" 2>&1)"
if echo "$OUT_DIFF_D" | grep -qi 'agree on every input'; then
  common_test_pass "toolchain_trace_input_diff reports no differing input for an identical stored/fresh pair"
else
  common_test_fail "toolchain_trace_input_diff reports no differing input for an identical stored/fresh pair" "$OUT_DIFF_D"
fi

# (e) recomputed trace absent: named, explicit line, never silent, never fatal.
REPO_E="$(fixture_pair absent-nobuild \
  '{"inputs":[["/fake/repo/Fake.lean","SOME_HASH"]],"depHash":"SOME_DEP"}' \
  'ABSENT')"
OUT_DIFF_E="$(toolchain_trace_input_diff "$REPO_E" "Fake" 2>&1)"
RC_DIFF_E=$?
if [ "$RC_DIFF_E" -eq 0 ] && echo "$OUT_DIFF_E" | grep -qi 'no recomputed trace'; then
  common_test_pass "toolchain_trace_input_diff names the absent recomputed trace explicitly and returns 0 (never fatal, never silent)"
else
  common_test_fail "toolchain_trace_input_diff names the absent recomputed trace explicitly and returns 0" "rc=$RC_DIFF_E out=$OUT_DIFF_E"
fi

# (f) call-site pin, in the shape of case (iv): the shipped verify step actually calls the
# diagnostic at its refusal site.
if [ -f "$RUN_SCRIPT" ]; then
  if grep -q 'toolchain_trace_input_diff "\$REPO"' "$RUN_SCRIPT"; then
    common_test_pass "(iv-style) the shipped verify step calls toolchain_trace_input_diff at its refusal site"
  else
    common_test_fail "(iv-style) the shipped verify step calls toolchain_trace_input_diff at its refusal site" "no such call in ${RUN_SCRIPT}"
  fi
else
  common_test_fail "(iv-style) solver-offload-run.sh is present to check the call site against" "no file at ${RUN_SCRIPT}"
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
