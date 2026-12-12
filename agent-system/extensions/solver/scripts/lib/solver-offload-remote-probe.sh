#!/usr/bin/env bash
# solver-offload-remote-probe.sh - runs AFTER the build step, on the far side of the
# _remote_exec seam (the real remote host in real mode, or the local dry-run stand-in under
# --dry-run), to collect what a cross-machine replay refusal cannot be diagnosed without and
# what is gone once the machine is destroyed:
#   build.log            the build's own log
#   cache-env.txt        the three cache-environment variables in force for the build
#   traces/              every module `*.trace` under the root package's build directory, FLAT
#                        (one directory, basename only)
#   traces-by-path/      the same traces, PATH-PRESERVING relative to `.lake/build`, so two
#                        modules sharing a basename both arrive and a dotted module name resolves
#                        to exactly one file (`lib/lean/<Module/Path>.trace`)
#   so-paths.txt         every native dynlib resolved (see below), one path per line
#   so-digests.txt       sha256 of each resolved dynlib
#   so-lake-hashes.txt   Lake's own content hash of each resolved dynlib, read from the
#                        `<lib>.so.hash` sidecar -- the value a consuming module's
#                        `import dynlibs` entry records
#   so-traces/<pkg>/     each resolved dynlib's own `<lib>.so.trace` (its link inputs and link
#                        command), filed under the package that built it
#   so-link-traces.txt   one line per resolved dynlib naming where its link trace was filed
#   cpu-identity.txt     the machine's CPU model, flags, topology and memory
#
# WHY A STANDALONE SCRIPT, not an inline _remote_exec command string: the stage step's
# guard_check_staging_dir already set this precedent (solver-offload-guard-lib.sh copied to the
# remote once, then sourced and called there) -- a file this must be, because anything beyond a
# one-liner quoted through _remote_exec's "$*"/"$@" boundary becomes an escaping hazard, and this
# capture is not a one-liner.
#
# HOW THE DYNLIB SET IS RESOLVED: as the UNION of two sources, neither of which names a library.
#   (a) every string ending ".so" that a captured module trace carries -- a module's
#       `import dynlibs` members; and
#   (b) every `*.so` found by globbing the two places Lake links a package's shared libraries,
#       `<repo>/.lake/packages/*/.lake/build/lib/` and `<repo>/.lake/build/lib/`.
# Source (a) alone is not enough: a library built with `platformIndependent = true` records
# `import dynlibs` at the nil hash and names NO member, so a trace scan returns nothing for
# exactly the modules whose key has stopped covering the native set -- which is when a record of
# that set matters most. Source (b) alone is not enough either: a trace may name a dynlib that
# lives outside both directories. The union is what keeps the capture independent of the key.
#
# BOUNDED BY CONSTRUCTION: one build log, a few short lines per dynlib, one link trace per
# dynlib and one `*.trace` file per module -- kilobytes, never a build tree and never a library.
#
# EVERY STEP IS BEST-EFFORT. This script always exits 0. A missing build log, a missing jq, an
# empty .lake/build directory, an unreadable trace, a dynlib with no hash sidecar or no link
# trace each produce a named [WARN] line inside the evidence files themselves rather than a
# non-zero exit -- the caller (solver-offload-run.sh) treats this probe as advisory and must
# never have its own run outcome changed by it.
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

mkdir -p "${EVIDENCE_DIR}/traces" "${EVIDENCE_DIR}/traces-by-path" "${EVIDENCE_DIR}/so-traces" 2>/dev/null || true

# (1) the build log, copied as-is -- a free measurement that is gone once the remote host is
# destroyed.
if [ -n "$BUILD_LOG_PATH" ] && [ -f "$BUILD_LOG_PATH" ]; then
  cp "$BUILD_LOG_PATH" "${EVIDENCE_DIR}/build.log" 2>/dev/null \
    || echo "[WARN] remote-probe: could not copy build log from ${BUILD_LOG_PATH}" > "${EVIDENCE_DIR}/build.log"
else
  echo "[WARN] remote-probe: no build log found at '${BUILD_LOG_PATH:-<unset>}'" > "${EVIDENCE_DIR}/build.log"
fi

# (2) the three cache-environment variables actually in force for this build, read back through
# the repository's own pinned toolchain -- the same three sites the three-site fix exports.
# `$HOME/.elan/bin` is put on PATH BEFORE the test for `elan`: a non-login remote shell does not
# inherit it, and a test made against the inherited PATH reports "no elan" on a host that has
# one. Prepending an existing directory is harmless where elan is already resolvable.
if [ -n "${HOME:-}" ] && [ -d "${HOME}/.elan/bin" ]; then
  PATH="${HOME}/.elan/bin:${PATH}"
  export PATH
fi
if [ -f "${REPO_DIR}/lean-toolchain" ] && command -v elan >/dev/null 2>&1; then
  PIN="$(tr -d '[:space:]' < "${REPO_DIR}/lean-toolchain" 2>/dev/null)"
  (
    cd "$REPO_DIR" 2>/dev/null && elan run "$PIN" lake env printenv LAKE_ARTIFACT_CACHE LAKE_RESTORE_ARTIFACTS LAKE_CACHE_DIR
  ) > "${EVIDENCE_DIR}/cache-env.txt" 2>&1
  if [ ! -s "${EVIDENCE_DIR}/cache-env.txt" ]; then
    echo "[WARN] remote-probe: cache-env probe produced no output" >> "${EVIDENCE_DIR}/cache-env.txt"
  fi
else
  echo "[WARN] remote-probe: no readable lean-toolchain or no elan at '${REPO_DIR}' -- cache-env not captured" > "${EVIDENCE_DIR}/cache-env.txt"
fi

# (3) every module's own *.trace file under the root package's build directory, copied verbatim
# TWICE: flat into traces/ (basename only), and path-preserving into traces-by-path/ (relative to
# `.lake/build`). The flat copy cannot hold two modules that share a basename -- the later copy
# overwrites the earlier -- and cannot be addressed by a dotted module name; the path-preserving
# copy can do both.
TRACE_COUNT=0
if [ -d "${REPO_DIR}/.lake/build" ]; then
  while IFS= read -r -d '' trace_file; do
    cp "$trace_file" "${EVIDENCE_DIR}/traces/" 2>/dev/null && TRACE_COUNT=$((TRACE_COUNT + 1))
    trace_rel="${trace_file#"${REPO_DIR}/.lake/build/"}"
    if mkdir -p "${EVIDENCE_DIR}/traces-by-path/$(dirname "$trace_rel")" 2>/dev/null; then
      cp "$trace_file" "${EVIDENCE_DIR}/traces-by-path/${trace_rel}" 2>/dev/null \
        || echo "[WARN] remote-probe: could not copy ${trace_file} path-preserving" >> "${EVIDENCE_DIR}/traces-by-path/.warnings"
    fi
  done < <(find "${REPO_DIR}/.lake/build" -name '*.trace' -print0 2>/dev/null)
fi
if [ "$TRACE_COUNT" -eq 0 ]; then
  echo "[WARN] remote-probe: no *.trace files found under ${REPO_DIR}/.lake/build -- no module traces captured" > "${EVIDENCE_DIR}/traces/.none"
fi

# (4) the native dynlib set, resolved as the union described in the header -- never hard-coded
# and never dependent on a trace naming the libraries.
: > "${EVIDENCE_DIR}/so-paths.txt"
: > "${EVIDENCE_DIR}/so-digests.txt"
: > "${EVIDENCE_DIR}/so-lake-hashes.txt"
: > "${EVIDENCE_DIR}/so-link-traces.txt"

# (4a) trace-named members. A module trace's recorded dynlib entries are the only ".so"-suffixed
# string values it carries, so a plain recursive string scan over the JSON is sufficient and does
# not need to replicate the trace's own nested-pair tree shape. `*.so.trace` files are a
# library's own link trace, not a module trace, and are skipped here.
if command -v jq >/dev/null 2>&1; then
  while IFS= read -r -d '' trace_file; do
    case "$trace_file" in *.so.trace) continue ;; esac
    jq -r '.. | strings | select(endswith(".so"))' "$trace_file" 2>/dev/null >> "${EVIDENCE_DIR}/so-paths.txt"
  done < <(find "${EVIDENCE_DIR}/traces-by-path" "${EVIDENCE_DIR}/traces" -name '*.trace' -print0 2>/dev/null)
else
  echo "[WARN] remote-probe: no jq available -- dynlib members NAMED BY the captured traces could not be resolved; the set below is the build-directory glob alone" >> "${EVIDENCE_DIR}/so-digests.txt"
fi

# (4b) every shared library actually present where Lake links them.
for so_glob_path in "${REPO_DIR}"/.lake/packages/*/.lake/build/lib/*.so "${REPO_DIR}"/.lake/build/lib/*.so; do
  [ -f "$so_glob_path" ] || continue
  echo "$so_glob_path" >> "${EVIDENCE_DIR}/so-paths.txt"
done
sort -u -o "${EVIDENCE_DIR}/so-paths.txt" "${EVIDENCE_DIR}/so-paths.txt" 2>/dev/null

# (4c) per resolved dynlib: its sha256, Lake's own content hash from the `.so.hash` sidecar, and
# its own link trace filed under the package that built it. The package is read off the path:
# `<repo>/.lake/packages/<pkg>/...` is <pkg>; the root package's own build directory is `_root`;
# anything else is `_external`.
while IFS= read -r so_path; do
  [ -n "$so_path" ] || continue
  if [ ! -f "$so_path" ]; then
    echo "MISSING ${so_path}" >> "${EVIDENCE_DIR}/so-digests.txt"
    continue
  fi
  sha256sum "$so_path" >> "${EVIDENCE_DIR}/so-digests.txt" 2>/dev/null \
    || echo "ERROR hashing ${so_path}" >> "${EVIDENCE_DIR}/so-digests.txt"

  if [ -r "${so_path}.hash" ]; then
    echo "$(tr -d '[:space:]' < "${so_path}.hash" 2>/dev/null)  ${so_path}" >> "${EVIDENCE_DIR}/so-lake-hashes.txt"
  else
    echo "[WARN] remote-probe: no readable .so.hash sidecar beside ${so_path} -- Lake's own content hash not captured for it" >> "${EVIDENCE_DIR}/so-lake-hashes.txt"
  fi

  case "$so_path" in
    "${REPO_DIR}"/.lake/packages/*/.lake/build/lib/*)
      so_pkg="${so_path#"${REPO_DIR}/.lake/packages/"}"
      so_pkg="${so_pkg%%/*}" ;;
    "${REPO_DIR}"/.lake/build/lib/*)
      so_pkg="_root" ;;
    *)
      so_pkg="_external" ;;
  esac
  so_base="$(basename "$so_path")"
  if [ -r "${so_path}.trace" ] && mkdir -p "${EVIDENCE_DIR}/so-traces/${so_pkg}" 2>/dev/null \
      && cp "${so_path}.trace" "${EVIDENCE_DIR}/so-traces/${so_pkg}/${so_base}.trace" 2>/dev/null; then
    echo "so-traces/${so_pkg}/${so_base}.trace  ${so_path}" >> "${EVIDENCE_DIR}/so-link-traces.txt"
  else
    echo "[WARN] remote-probe: no readable .so.trace beside ${so_path} -- its link trace not captured" >> "${EVIDENCE_DIR}/so-link-traces.txt"
  fi
done < "${EVIDENCE_DIR}/so-paths.txt" 2>/dev/null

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
