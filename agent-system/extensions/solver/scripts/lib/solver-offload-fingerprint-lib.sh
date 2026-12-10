#!/usr/bin/env bash
# solver-offload-fingerprint-lib.sh - Computes a digest over exactly the inputs that invalidate
# a built dependency tree: the `lean-toolchain` file's content, plus the pinned revision of
# every dependency that builds a NATIVE artifact. A changed Lean-only dependency pin does NOT
# invalidate the digest; a changed native-building dependency pin, or the toolchain itself, does.
#
# NATIVE-BUILDING SET IS DERIVED, NEVER HARDCODED. Two detectors, unioned (either is sufficient
# to include a package):
#   (1) EMPIRICAL (requires the dependency to already be built at least once under
#       <repo>/.lake/packages/<dep>/.lake/build/): any `.so` file anywhere in that tree. This is
#       the actual produced artifact the whole hazard is about, confirmed live this round to
#       catch MORE than the obvious case: `cvc5` (its own `ffi.o`/FFI binding, 6 `.so` files),
#       `auto` (90 `.so` files -- `precompileModules := true`), `smt` (86, same setting), and
#       -- the finding that justifies NOT hardcoding a name list -- `Qq` (1 `.so`,
#       `libQq_Qq.so`), produced even though Qq's OWN lakefile declares no `precompileModules`
#       setting at all: a downstream dependency's `precompileModules := true` can force Qq's
#       own module to also be built as a shared object, purely from BEING DEPENDED ON. A
#       hardcoded list keyed on "which packages declare precompileModules" would have missed
#       Qq's own entry entirely.
#   (2) STATIC (available even before any build, e.g. on a genuinely clean checkout): a
#       `precompileModules := true` / `precompileModules = true` setting, or an `extern_lib`
#       declaration, anywhere in the dependency's own `lakefile.lean`/`lakefile.toml`. This is
#       the fallback for Phase 8's clean-checkout case, where (1) cannot run yet. It is known to
#       be INCOMPLETE on its own (it would miss Qq, by the same finding as above) -- (1) is
#       always preferred when available; (2) is used only when a dependency has not yet been
#       built under this checkout.
#
# FAIL CLOSED: if the dependency list itself cannot be read (no lake-manifest.json) or is
# empty, this refuses with a named error rather than silently fingerprinting over nothing.
#
# PRECONDITION ON A GENUINELY CLEAN CHECKOUT: both detectors read under
# <repo_dir>/.lake/packages/<dep>/, which does not exist at all until `lake update` (or a build)
# has resolved dependencies -- `lake-manifest.json` itself IS present immediately on a fresh
# `git clone` (a tracked lockfile), so the dependency NAME/REVISION list is always readable, but
# the native-building SET is not determinable until dependencies are resolved. On a checkout
# with NO `.lake/packages` at all, this library correctly refuses (an empty derived set, per the
# plan's own stated contract: "refuse with a named error if it cannot be determined, rather
# than silently fingerprinting over a short list") rather than guessing. The caller (the run
# script's `provision` step) is responsible for ensuring dependency lakefiles are resolvable
# first (a cheap `lake update --keep-existing`-class step resolves/clones without building) --
# see Phase 8's clean-checkout rehearsal for the concrete handling.
#
# Sourced only, never executed directly.

# _fingerprint_native_set <repo_dir> -- echoes one dependency NAME per line: the derived
# native-building set for <repo_dir>. Returns 1 (no stdout) if lake-manifest.json is
# unreadable.
_fingerprint_native_set() {
  local repo_dir="$1"
  local manifest="${repo_dir}/lake-manifest.json"
  if [ ! -f "$manifest" ] || [ ! -r "$manifest" ]; then
    echo "ERROR: _fingerprint_native_set: no readable lake-manifest.json at ${manifest}" >&2
    return 1
  fi

  local deps
  deps="$(jq -r '.packages[]?.name // empty' "$manifest" 2>/dev/null)"
  if [ -z "$deps" ]; then
    echo "ERROR: _fingerprint_native_set: lake-manifest.json at ${manifest} lists no dependencies" >&2
    return 1
  fi

  local dep pkg_dir found
  while IFS= read -r dep; do
    [ -n "$dep" ] || continue
    pkg_dir="${repo_dir}/.lake/packages/${dep}"
    found=0
    empirical_available=0

    # (1) Empirical: any .so under this dependency's own build tree -- ALWAYS PREFERRED.
    if [ -d "${pkg_dir}/.lake/build" ]; then
      empirical_available=1
      if find "${pkg_dir}/.lake/build" -iname "*.so" -print -quit 2>/dev/null | grep -q .; then
        found=1
      fi
    fi

    # (2) Static fallback: precompileModules or extern_lib in the dependency's own lakefile(s),
    # used ONLY when (1) could not run at all (no build tree yet -- a clean checkout). Comment
    # lines (Lean `--`, TOML `#`) are stripped first: a commented-OUT `precompileModules` line
    # (confirmed live this round in veil's own lakefile.lean, which sets precompileModules
    # nowhere live but has a disabled line reading `-- precompileModules := true`) must never
    # count as a declaration.
    if [ "$empirical_available" -eq 0 ] && [ -d "$pkg_dir" ]; then
      local lf
      for lf in "$pkg_dir"/lakefile*; do
        [ -f "$lf" ] || continue
        if grep -vE '^[[:space:]]*(--|#)' "$lf" 2>/dev/null | grep -qE 'precompileModules[[:space:]]*:?=[[:space:]]*true|extern_lib'; then
          found=1
          break
        fi
      done
    fi

    [ "$found" -eq 1 ] && echo "$dep"
  done <<< "$deps"
  return 0
}

# fingerprint_compute <repo_dir> -- echoes a sha256 hex digest over the lean-toolchain content
# plus "<name>:<rev>" for every member of the derived native-building set, sorted by name for
# stability. Returns 1 (no stdout) on any failure (missing toolchain pin, undeterminable native
# set).
fingerprint_compute() {
  local repo_dir="$1"
  local pin="${repo_dir}/lean-toolchain"
  if [ ! -f "$pin" ] || [ ! -r "$pin" ]; then
    echo "ERROR: fingerprint_compute: no readable lean-toolchain at ${pin}" >&2
    return 1
  fi

  local native_set
  native_set="$(_fingerprint_native_set "$repo_dir")" || return 1
  if [ -z "$native_set" ]; then
    echo "ERROR: fingerprint_compute: the native-building dependency set is EMPTY -- refusing rather than fingerprinting over nothing (this is almost certainly a detection bug, not a real zero-native-dependency repository, given this transport's own known cvc5/auto/smt dependencies)" >&2
    return 1
  fi

  local manifest="${repo_dir}/lake-manifest.json"
  local payload
  payload="$(cat "$pin")"
  local dep rev
  while IFS= read -r dep; do
    [ -n "$dep" ] || continue
    rev="$(jq -r --arg d "$dep" '.packages[] | select(.name == $d) | .rev // empty' "$manifest" 2>/dev/null)"
    payload="${payload}
${dep}:${rev}"
  done <<< "$(echo "$native_set" | sort)"

  if command -v sha256sum >/dev/null 2>&1; then
    echo -n "$payload" | sha256sum | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    echo -n "$payload" | shasum -a 256 | awk '{print $1}'
  else
    echo "ERROR: fingerprint_compute: neither sha256sum nor shasum is available" >&2
    return 1
  fi
}

# fingerprint_matches <repo_dir> <snapshot_description> -- extracts a fingerprint token of the
# form `fp:<hex>` from <snapshot_description> and compares it against fingerprint_compute's
# current result for <repo_dir>. Returns 0 on match, 1 on mismatch OR if no `fp:` token is
# present in the description (a snapshot this transport never stamped is never silently reused).
fingerprint_matches() {
  local repo_dir="$1" description="$2"
  local current
  current="$(fingerprint_compute "$repo_dir")" || return 1

  local stamped
  stamped="$(echo "$description" | grep -oE 'fp:[0-9a-f]+' | head -1 | cut -d: -f2)"
  if [ -z "$stamped" ]; then
    return 1
  fi

  [ "$stamped" = "$current" ]
}

# fingerprint_stamp <repo_dir> -- echoes the `fp:<hex>` token to append to a new snapshot's
# description.
fingerprint_stamp() {
  local repo_dir="$1"
  local fp
  fp="$(fingerprint_compute "$repo_dir")" || return 1
  echo "fp:${fp}"
}
