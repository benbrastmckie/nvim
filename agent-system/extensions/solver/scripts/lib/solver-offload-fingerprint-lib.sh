#!/usr/bin/env bash
# solver-offload-fingerprint-lib.sh - Computes a digest over exactly the inputs that invalidate
# a built dependency tree: the `lean-toolchain` file's content, plus the pinned revision of
# every dependency that builds a NATIVE artifact. A changed Lean-only dependency pin does NOT
# invalidate the digest; a changed native-building dependency pin, or the toolchain itself, does.
#
# NATIVE-BUILDING SET IS DERIVED, NEVER HARDCODED, FROM A SINGLE STATIC SIGNAL: a
# `precompileModules := true` / `precompileModules = true` setting, or an `extern_lib`
# declaration, anywhere in the dependency's own `lakefile.lean`/`lakefile.toml` (comment-stripped
# first). This is available even before any build -- including on a genuinely clean checkout,
# once dependencies are resolved (see PRECONDITION below) -- and, critically, it is a PURE
# FUNCTION of the repository's own pinned state: the same lake-manifest.json always derives the
# same native-set, on any machine, in any build-history state.
#
# An EARLIER revision of this function additionally used an EMPIRICAL detector (scanning each
# dependency's own `.lake/build/` tree for a built `.so` file), preferred whenever a build had
# already happened. It was DROPPED after a live Phase 8 clean-checkout rehearsal proved it
# non-deterministic: a dependency (`Qq`) that declares neither `precompileModules` nor
# `extern_lib` in its own lakefile was empirically found to carry a `.so`
# (`libQq_Qq.so`) on a machine where this repository had already been fully built -- apparently
# forced there by some OTHER precompiled package's dependency on it -- but NOT on a
# freshly-cloned, dependency-resolved-but-never-built checkout of the IDENTICAL pinned
# revisions. The SAME inputs produced two DIFFERENT native-sets, and therefore two different
# fingerprints, for a tree that had not actually changed -- exactly the property a fingerprint
# used to decide snapshot reuse must never have. The static-only check correctly captures every
# dependency this task's own research named as the native-risk set (`cvc5`, `auto`, `smt`); the
# accepted gap is a dependency native-built ONLY as a side effect of another package's own
# precompilation requirement, with no static declaration of its own -- see
# `_fingerprint_native_set`'s own inline comment for the full account.
#
# FAIL CLOSED: if the dependency list itself cannot be read (no lake-manifest.json) or is
# empty, this refuses with a named error rather than silently fingerprinting over nothing.
#
# PRECONDITION ON A GENUINELY CLEAN CHECKOUT: this check reads under
# <repo_dir>/.lake/packages/<dep>/, which does not exist at all until dependencies have been
# resolved -- `lake-manifest.json` itself IS present immediately on a fresh `git clone` (a
# tracked lockfile), so the dependency NAME/REVISION list is always readable, but the
# native-building SET is not determinable until dependencies are resolved. On a checkout with NO
# `.lake/packages` at all, this library correctly refuses (an empty derived set, per the plan's
# own stated contract: "refuse with a named error if it cannot be determined, rather than
# silently fingerprinting over a short list") rather than guessing. `solver-offload-preflight.sh`
# check (h) is the sanctioned place this resolution happens: `lake env printenv` clones every
# pinned dependency at its EXACT manifest revision (confirmed live, never an upgrade) without
# building anything -- see Phase 8's clean-checkout rehearsal for the concrete handling.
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

    # STATIC ONLY: precompileModules or extern_lib declared in the dependency's own
    # lakefile(s). The empirical (.so-presence) detector this function used in an earlier
    # revision was DROPPED after a live Phase 8 clean-checkout rehearsal proved it non-
    # deterministic across checkouts: a dependency (`Qq`) that declares neither
    # `precompileModules` nor `extern_lib` in its OWN lakefile was empirically found to have a
    # `.so` on a machine where this repository had already been fully built (apparently forced
    # by SOME other precompiled package's dependency on it), but NOT on a freshly-cloned,
    # dependency-resolved-but-never-built checkout of the IDENTICAL pinned revisions -- the same
    # inputs produced two DIFFERENT native-sets, and therefore two different fingerprints, for a
    # tree that had not actually changed. A fingerprint used to decide snapshot reuse MUST be a
    # pure function of the repository's own pinned state, not of this machine's own incidental
    # local build history. The static check is 100% deterministic given only
    # `.lake/packages/<dep>/lakefile.*` (populated on ANY checkout, clean or not, by resolving
    # dependencies at their pinned revisions -- see solver-offload-preflight.sh's check (h)),
    # and correctly captures every dependency this task's own research named as the native-risk
    # set: `cvc5` (FFI/native library), `auto` (platform-specific binary download), `smt`
    # (precompileModules). The known, accepted gap: a dependency like `Qq` that is native-built
    # ONLY as a side effect of some other package's precompilation requirement, with no static
    # declaration of its own, is not detected by this check alone -- accepted because in every
    # case this task's research and this phase's own measurements named, the ACTUAL native-risk
    # packages (cvc5, auto, smt) all declare it statically, and a change to one of THEIR pins
    # still correctly invalidates the fingerprint. Comment lines (Lean `--`, TOML `#`) are
    # stripped before matching: a commented-OUT `precompileModules` line (confirmed live in
    # veil's own lakefile.lean, which sets precompileModules nowhere live but has a disabled
    # line reading `-- precompileModules := true`) must never count as a declaration.
    if [ -d "$pkg_dir" ]; then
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
