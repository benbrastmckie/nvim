#!/usr/bin/env bash
# solver-offload-remote-probe.sh - runs AFTER the build step, on the far side of the
# _remote_exec seam (the real remote host in real mode, or the local dry-run stand-in under
# --dry-run), to collect the three things whose absence left a real cross-machine replay
# refusal unprovable: the build's own log, a sha256 digest of every `import dynlibs` member any
# staged module's own trace names, and a copy of every staged module's `*.trace` file itself.
#
# WHY A STANDALONE SCRIPT, not an inline _remote_exec command string: the stage step's
# guard_check_staging_dir already set this precedent (solver-offload-guard-lib.sh copied to the
# remote once, then sourced and called there) -- a file this must be, because anything beyond a
# one-liner quoted through _remote_exec's "$*"/"$@" boundary becomes an escaping hazard, and this
# capture is not a one-liner.
#
# NEVER HARD-CODES the native dependency path list: the member set is resolved by scanning every
# captured trace's own JSON for string values ending in ".so" (`jq '.. | strings | select(...)'`)
# rather than assuming today's three known `.so` files, so the probe does not silently go stale
# when the dependency set changes.
#
# BOUNDED BY CONSTRUCTION: one build log, one digest line per `import dynlibs` member, and one
# `*.trace` file per staged module -- kilobytes, never a build tree.
#
# EVERY STEP IS BEST-EFFORT. This script always exits 0. A missing build log, a missing jq, an
# empty .lake/build directory, or an unreadable trace each produce a named [WARN] line inside the
# evidence files themselves rather than a non-zero exit -- the caller (solver-offload-run.sh)
# treats this probe as advisory and must never have its own run outcome changed by it.
#
# Usage: solver-offload-remote-probe.sh <repo_dir> <evidence_dir> <build_log_path>

set -u

REPO_DIR="${1:-}"
EVIDENCE_DIR="${2:-}"
BUILD_LOG_PATH="${3:-}"

if [ -z "$REPO_DIR" ] || [ -z "$EVIDENCE_DIR" ]; then
  echo "ERROR: solver-offload-remote-probe.sh: <repo_dir> and <evidence_dir> are both required" >&2
  exit 0
fi

mkdir -p "${EVIDENCE_DIR}/traces" 2>/dev/null || true

# (1) the build log, copied as-is -- the one free measurement the transport previously threw
# away (the gap this phase exists to close: nothing fetched it before the remote host was
# destroyed).
if [ -n "$BUILD_LOG_PATH" ] && [ -f "$BUILD_LOG_PATH" ]; then
  cp "$BUILD_LOG_PATH" "${EVIDENCE_DIR}/build.log" 2>/dev/null \
    || echo "[WARN] remote-probe: could not copy build log from ${BUILD_LOG_PATH}" > "${EVIDENCE_DIR}/build.log"
else
  echo "[WARN] remote-probe: no build log found at '${BUILD_LOG_PATH:-<unset>}'" > "${EVIDENCE_DIR}/build.log"
fi

# (2) the three cache-environment variables actually in force for this build, read back through
# the repository's own pinned toolchain -- the same three sites the three-site fix exports.
if [ -f "${REPO_DIR}/lean-toolchain" ] && command -v elan >/dev/null 2>&1; then
  PIN="$(tr -d '[:space:]' < "${REPO_DIR}/lean-toolchain" 2>/dev/null)"
  (
    export PATH="$HOME/.elan/bin:$PATH"
    cd "$REPO_DIR" 2>/dev/null && elan run "$PIN" lake env printenv LAKE_ARTIFACT_CACHE LAKE_RESTORE_ARTIFACTS LAKE_CACHE_DIR
  ) > "${EVIDENCE_DIR}/cache-env.txt" 2>&1
  if [ ! -s "${EVIDENCE_DIR}/cache-env.txt" ]; then
    echo "[WARN] remote-probe: cache-env probe produced no output" >> "${EVIDENCE_DIR}/cache-env.txt"
  fi
else
  echo "[WARN] remote-probe: no readable lean-toolchain or no elan at '${REPO_DIR}' -- cache-env not captured" > "${EVIDENCE_DIR}/cache-env.txt"
fi

# (3) every staged module's own *.trace file, copied verbatim.
TRACE_COUNT=0
if [ -d "${REPO_DIR}/.lake/build" ]; then
  while IFS= read -r -d '' trace_file; do
    cp "$trace_file" "${EVIDENCE_DIR}/traces/" 2>/dev/null && TRACE_COUNT=$((TRACE_COUNT + 1))
  done < <(find "${REPO_DIR}/.lake/build" -name '*.trace' -print0 2>/dev/null)
fi
if [ "$TRACE_COUNT" -eq 0 ]; then
  echo "[WARN] remote-probe: no *.trace files found under ${REPO_DIR}/.lake/build -- no module traces captured" > "${EVIDENCE_DIR}/traces/.none"
fi

# (4) sha256 of every `import dynlibs` member the captured traces themselves name -- resolved,
# never hard-coded. A trace's recorded dynlib entries are the only ".so"-suffixed string values
# a trace file carries, so a plain recursive string scan over the JSON is sufficient and does not
# need to replicate the trace's own nested-pair tree shape.
: > "${EVIDENCE_DIR}/so-digests.txt"
if command -v jq >/dev/null 2>&1; then
  : > "${EVIDENCE_DIR}/so-paths.txt"
  for trace_file in "${EVIDENCE_DIR}"/traces/*.trace; do
    [ -f "$trace_file" ] || continue
    jq -r '.. | strings | select(endswith(".so"))' "$trace_file" 2>/dev/null >> "${EVIDENCE_DIR}/so-paths.txt"
  done
  sort -u -o "${EVIDENCE_DIR}/so-paths.txt" "${EVIDENCE_DIR}/so-paths.txt" 2>/dev/null
  while IFS= read -r so_path; do
    [ -n "$so_path" ] || continue
    if [ -f "$so_path" ]; then
      sha256sum "$so_path" >> "${EVIDENCE_DIR}/so-digests.txt" 2>/dev/null \
        || echo "ERROR hashing ${so_path}" >> "${EVIDENCE_DIR}/so-digests.txt"
    else
      echo "MISSING ${so_path}" >> "${EVIDENCE_DIR}/so-digests.txt"
    fi
  done < "${EVIDENCE_DIR}/so-paths.txt" 2>/dev/null
else
  echo "[WARN] remote-probe: no jq available -- import-dynlibs member list could not be resolved from the captured traces" >> "${EVIDENCE_DIR}/so-digests.txt"
fi

# (5) the machine's own CPU identity -- model, flags and topology -- so a run of this shape can
# be compared against another run of the same shape on more than the instance name. `lscpu` is
# preferred (a few dozen lines); where it is unavailable, fall back to `/proc/cpuinfo`'s own
# first processor block plus its `flags` line, never the whole file on a many-vCPU machine.
if command -v lscpu >/dev/null 2>&1; then
  lscpu > "${EVIDENCE_DIR}/cpu-identity.txt" 2>&1 \
    || echo "[WARN] remote-probe: lscpu failed" > "${EVIDENCE_DIR}/cpu-identity.txt"
elif [ -r /proc/cpuinfo ]; then
  awk '/^processor/{n++} n>1{exit} {print}' /proc/cpuinfo > "${EVIDENCE_DIR}/cpu-identity.txt" 2>/dev/null \
    || echo "[WARN] remote-probe: could not read /proc/cpuinfo" > "${EVIDENCE_DIR}/cpu-identity.txt"
  if [ ! -s "${EVIDENCE_DIR}/cpu-identity.txt" ]; then
    echo "[WARN] remote-probe: /proc/cpuinfo read produced no output" > "${EVIDENCE_DIR}/cpu-identity.txt"
  fi
else
  echo "[WARN] remote-probe: no lscpu and no readable /proc/cpuinfo -- CPU identity not captured" > "${EVIDENCE_DIR}/cpu-identity.txt"
fi
{
  command -v nproc >/dev/null 2>&1 && echo "nproc: $(nproc 2>/dev/null)" \
    || echo "[WARN] remote-probe: nproc not available"
  command -v free >/dev/null 2>&1 && free -h 2>/dev/null \
    || echo "[WARN] remote-probe: free not available"
} >> "${EVIDENCE_DIR}/cpu-identity.txt" 2>&1

exit 0
