#!/usr/bin/env bash
# solver-offload-fingerprint-lib.sh - Computes a digest over the inputs that invalidate a built
# dependency tree: the `lean-toolchain` file's content, plus the pinned revision of EVERY
# dependency in `lake-manifest.json` -- native-building or not. A changed pin for ANY dependency,
# or the toolchain itself, invalidates the digest.
#
# WIDENED COVERAGE (Phase 8 of the task that reopened this decline): an earlier revision of this
# function hashed only the NATIVE-building subset (see `_fingerprint_native_set` below), on the
# reasoning that a Lean-only dependency's own compiled output is byte-reproducible across hosts
# and so cannot itself be the cross-machine replay hazard. That reasoning covered the NATIVE
# artifacts' own PIN changing, but not two things the cross-machine replay refusal this task
# diagnosed turned out to also depend on: (1) a non-native dependency's own EXPORTED-ARTIFACT
# hash (`<dep>:importArts`), which is a function of OLEANS EACH MACHINE BUILT FOR ITSELF and so
# co-varies with the native artifacts across the same two hosts even though the dependency itself
# builds no native code; (2) the fingerprint deciding SNAPSHOT REUSE ONLY -- it had no role at all
# in deciding whether a target will actually REPLAY, which is a question about `depHash`
# agreement, not about what changed since the last snapshot. Widening the digest to cover every
# pin closes gap (1) at the fingerprint's own job (deciding reuse: a changed non-native pin now
# correctly invalidates a stale snapshot before a cold build is spent on top of it, rather than
# reusing a snapshot whose dependency closure has since moved). It does NOT, by itself, make a
# target REPLAY -- see "WHAT THIS DOES NOT CLAIM" below and `fingerprint_compute`'s own header.
#
# MEASURED COST CHECK (the tension the original decline named): read against the real target
# repository's OWN git history (`lake-manifest.json`'s full commit log in that repository, 2
# commits total at measurement time), one of those two commits changed a Lean-only dependency's
# pin (Veil, together with two of its own transitive Lean-only dependencies) WITHOUT changing any
# native-building dependency's pin -- exactly the gap case this widening closes, demonstrated
# rather than hypothesised. The sample is small (n=2 commits; this is the ENTIRE history of that
# file in that repository at measurement time, not a filtered subset), so "roughly half of all
# manifest-changing commits" is not a frequency safe to extrapolate from -- but it is sufficient
# to answer the actual cost question this phase exists to settle: the non-native closure is NOT
# static in this repository's own real history, so a widened fingerprint is not invalidating on a
# scenario that never happens. Carried as the primary mechanism on this basis.
#
# WHAT THIS DOES NOT CLAIM: widening the fingerprint does not transport or pin the built native
# artifacts themselves, and does not make `depHash` agree by construction the way doing so would.
# It only ensures a STALE snapshot is not silently reused once ANY dependency's pin has moved --
# stopping a doomed run earlier (before a cold-build cost is layered on top of a bad snapshot
# choice), never making a run succeed that would otherwise fail its own replay gate. Pinning the
# built `.so` set through the transport (the OTHER ranked fix shape this task records) is the
# mechanism that would make a target replay by construction; it needs a REMOTE build environment
# to provision and verify a native-artifact transport path against, which this phase does not
# have authorization to rent (see this task's own Non-Goals: "Renting a machine. Nothing below
# needs one."), and is recorded as the still-preferred, not-yet-built mechanism rather than
# claimed as delivered. A recorded limit is this phase's deliverable too.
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
# PRECONDITION, NARROWED BY THE WIDENING ABOVE: `_fingerprint_native_set` below still reads under
# <repo_dir>/.lake/packages/<dep>/ to derive which dependencies declare a native build, and that
# directory does not exist until dependencies have been resolved. `fingerprint_compute` itself,
# however, no longer calls `_fingerprint_native_set` at all (see WIDENED COVERAGE above): it reads
# only `lake-manifest.json`'s own top-level `name`/`rev` pairs, which -- unlike the per-dependency
# `.lake/packages/` tree -- IS present immediately on a fresh `git clone` (a tracked lockfile).
# `fingerprint_compute` is therefore now computable on a genuinely clean, dependency-unresolved
# checkout; `_fingerprint_native_set` itself is retained (for any future caller wanting the
# native-only subset specifically, and for its own existing test coverage) but is DEAD CODE from
# `fingerprint_compute`'s own point of view, not removed only because removing a function outside
# this phase's own motivating change is unneeded churn. `solver-offload-preflight.sh` check (h)'s
# own dependency-resolution step remains useful for `toolchain_assert_staging_support` and for a
# future caller of `_fingerprint_native_set`; its comment naming it as `fingerprint_compute`'s own
# precondition is now stale and is left as a known, out-of-scope-for-this-phase staleness rather
# than silently rewritten (that file is not among this phase's declared Files to modify).
#
# Sourced only, never executed directly.
#
# RECIPE VERSIONING: `fingerprint_stamp` embeds `FINGERPRINT_RECIPE_VERSION` into the token it
# emits (`fp:v<VERSION>:<hex>`), not only the hex digest. This exists because
# `fingerprint_compute`'s own input set has ALREADY changed shape once (see WIDENED COVERAGE
# above) -- when that happened, every snapshot stamped under the old, narrower recipe became
# silently unmatchable against the new digest, with no way for an operator reading a lookup miss
# to tell "the repository moved since this snapshot was built" apart from "the recipe that
# produces the digest itself changed shape, so this comparison was never going to match
# regardless of the repository's state." Bump `FINGERPRINT_RECIPE_VERSION` by exactly 1 every
# time `fingerprint_compute`'s own input set changes shape again (a new input added/removed, or
# an existing input's representation in the payload changed) -- never for a change that leaves
# the function's inputs and their representation untouched. A legacy bare `fp:<hex>` token (one
# stamped before this versioning existed) parses as recipe version `unversioned`, never as a
# parse error -- see `fingerprint_parse_token` below.
FINGERPRINT_RECIPE_VERSION=1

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
# plus "<name>:<rev>" for EVERY dependency declared in lake-manifest.json, sorted by name for
# stability -- WIDENED (Phase 8) from the native-only subset; see WIDENED COVERAGE above for why.
# Returns 1 (no stdout) on any failure (missing toolchain pin, missing/unreadable/empty
# lake-manifest.json). Needs no dependency resolution (`.lake/packages/`) at all -- unlike
# `_fingerprint_native_set`, it reads only the manifest's own top-level pins.
fingerprint_compute() {
  local repo_dir="$1"
  local pin="${repo_dir}/lean-toolchain"
  if [ ! -f "$pin" ] || [ ! -r "$pin" ]; then
    echo "ERROR: fingerprint_compute: no readable lean-toolchain at ${pin}" >&2
    return 1
  fi

  local manifest="${repo_dir}/lake-manifest.json"
  if [ ! -f "$manifest" ] || [ ! -r "$manifest" ]; then
    echo "ERROR: fingerprint_compute: no readable lake-manifest.json at ${manifest}" >&2
    return 1
  fi

  local all_deps
  all_deps="$(jq -r '.packages[]? | "\(.name):\(.rev // "")"' "$manifest" 2>/dev/null | sort)"
  if [ -z "$all_deps" ]; then
    echo "ERROR: fingerprint_compute: lake-manifest.json at ${manifest} lists no dependencies -- refusing rather than fingerprinting over nothing" >&2
    return 1
  fi

  local payload
  payload="$(cat "$pin")
${all_deps}"

  if command -v sha256sum >/dev/null 2>&1; then
    echo -n "$payload" | sha256sum | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    echo -n "$payload" | shasum -a 256 | awk '{print $1}'
  else
    echo "ERROR: fingerprint_compute: neither sha256sum nor shasum is available" >&2
    return 1
  fi
}

# fingerprint_parse_token <token> -- splits a stamped fp token into "<version> <hex>"
# (space-separated, on one line of stdout). Accepts both shapes this transport has ever stamped:
#   fp:v<N>:<hex>   -- versioned (current), version is the literal <N>
#   fp:<hex>        -- legacy bare (pre-versioning), version reads as the literal string
#                      "unversioned" -- never a parse error, since every snapshot stamped before
#                      this versioning existed is in exactly this shape (see RECIPE VERSIONING
#                      above).
# A token matching neither shape also reads as version "unversioned" with an EMPTY hex field
# (two fields are always printed) -- this helper's job is comparison, not strict validation, and
# an empty hex simply compares unequal to any real digest.
fingerprint_parse_token() {
  local token="$1"
  local version="" hex=""
  if [[ "$token" =~ ^fp:v([0-9]+):([0-9a-f]+)$ ]]; then
    version="${BASH_REMATCH[1]}"
    hex="${BASH_REMATCH[2]}"
  elif [[ "$token" =~ ^fp:([0-9a-f]+)$ ]]; then
    version="unversioned"
    hex="${BASH_REMATCH[1]}"
  else
    version="unversioned"
    hex=""
  fi
  echo "${version} ${hex}"
}

# fingerprint_matches <repo_dir> <snapshot_description> -- extracts the first fingerprint token
# (either `fp:v<N>:<hex>` or a legacy bare `fp:<hex>`) from <snapshot_description> and compares
# it against fingerprint_compute's current result for <repo_dir>, via fingerprint_parse_token so
# a RECIPE-VERSION mismatch and a HASH mismatch are distinguishable to a caller reading stderr --
# both still return non-zero; this function's own return value never changes meaning. Returns 0
# only on an exact version-AND-hash match, 1 on any mismatch OR if no `fp:` token at all is
# present in the description (a snapshot this transport never stamped is never silently reused).
fingerprint_matches() {
  local repo_dir="$1" description="$2"
  local current
  current="$(fingerprint_compute "$repo_dir")" || return 1
  local current_token="fp:v${FINGERPRINT_RECIPE_VERSION}:${current}"

  local stamped
  stamped="$(echo "$description" | grep -oE 'fp:v[0-9]+:[0-9a-f]+|fp:[0-9a-f]+' | head -1)"
  if [ -z "$stamped" ]; then
    return 1
  fi

  local stamped_version stamped_hex current_version current_hex
  read -r stamped_version stamped_hex <<< "$(fingerprint_parse_token "$stamped")"
  read -r current_version current_hex <<< "$(fingerprint_parse_token "$current_token")"

  if [ "$stamped_version" != "$current_version" ]; then
    echo "[INFO] fingerprint_matches: recipe version changed (stamped v${stamped_version} -> current v${current_version}) -- rebuild expected, not merely a repository move" >&2
  elif [ "$stamped_hex" != "$current_hex" ]; then
    echo "[INFO] fingerprint_matches: same recipe version (v${current_version}), hash changed -- repository moved since this snapshot was stamped" >&2
  fi

  [ "$stamped_version" = "$current_version" ] && [ "$stamped_hex" = "$current_hex" ]
}

# fingerprint_stamp <repo_dir> -- echoes the `fp:v<VERSION>:<hex>` token to append to a new
# snapshot's description, where <VERSION> is the current FINGERPRINT_RECIPE_VERSION.
fingerprint_stamp() {
  local repo_dir="$1"
  local fp
  fp="$(fingerprint_compute "$repo_dir")" || return 1
  echo "fp:v${FINGERPRINT_RECIPE_VERSION}:${fp}"
}
