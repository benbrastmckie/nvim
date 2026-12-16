#!/usr/bin/env bash
# solver-offload-guard-lib.sh - The mechanical root-package guard: refuses a staging set
# containing a dependency artifact, on a structural package-ownership test, before
# `lake cache unstage` is ever called on either side of the transport.
#
# MECHANISM (corrected from the plan's original "check a per-record output-path" design after a
# live premise check during Phase 1 implementation refuted it -- see
# specs/.../issues.jsonl, class "premise refuted"):
#
#   `lake build -o <mappings> ...` does NOT write a per-record output PATH at all. A real
#   mappings file generated this round against the real target repository has the schema:
#     line 1:  a schema-version date string, e.g. "2026-03-17"
#     line N:  a bare 2-element JSON array  [<hash>, "<cacheFile>.ltar"]
#   where <hash> is the content-addressed cache key Lake itself assigns, with NO repo path
#   anywhere in the record.
#
#   Lake's own per-toolchain cache ALREADY answers "which package does this hash belong to" FOR
#   A HASH THAT HAS ALREADY BEEN BUILT under this cache: `$LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json`
#   exists once that package's module has been built, filed under its own declared package name.
#   This is the toolchain-wide bookkeeping Lake itself maintains for incremental-build decisions,
#   not something this guard invents, and `guard_check_mappings` below uses it.
#
#   THIS ONLY WORKS ON ONE SIDE OF THE TRANSPORT, and an earlier revision of this header (and of
#   this guard's intended use) wrongly claimed it worked on both -- corrected after a live Phase
#   7 run refused its OWN fresh remote build's outputs after they were copied home, confirming
#   the asymmetry the untested claim had missed:
#     - the REMOTE side, right after a fresh build, has JUST POPULATED its own bookkeeping for
#       every module it built, including the root package's BRAND NEW content -- `guard_check_mappings`
#       / `guard_check_staging_dir` correctly attribute every hash there.
#     - the LOCAL side, before `unstage` ever runs, has NEVER built this run's new root-package
#       content -- by construction, that is the entire point of the transport. A hash-bookkeeping
#       lookup for genuinely new content therefore ALWAYS reports "unknown provenance" there,
#       which is a FALSE REFUSAL of exactly the legitimate case the transport exists to serve,
#       not a safety property. `guard_check_mappings` must never be used on the LOCAL side for
#       this reason; use `guard_write_verified_marker` (remote) and `guard_check_verified_marker`
#       (local) instead -- see their own headers below.
#
#   The check (REMOTE side only, via `guard_check_mappings`/`guard_check_staging_dir`): for every
#   record's hash, find which package directory under `<lake_cache_dir>/outputs/` holds a file
#   named `<hash>.json`. Exactly ROOT_PKG -> pass. Any OTHER package name, or NO package at all
#   (unknown hash) -> refuse, naming the hash and (if found) the offending package.
#
#   The LOCAL-side check instead trusts the REMOTE verdict over a content-identity guarantee:
#   once the remote check passes, `guard_write_verified_marker` stamps a sha256 of the exact
#   validated `outputs.jsonl` into the staging directory; `guard_check_verified_marker` (local,
#   post-transfer) refuses unless that marker is present AND its stamped hash matches the
#   transferred file's actual current hash. This is sound, not merely convenient: `rsync
#   --checksum` already guarantees transfer fidelity for every byte of the staging directory
#   (including the marker itself), so a hash mismatch here means either a tampered/corrupted
#   transfer (rsync's own job to prevent) or a staging directory that was never validated on the
#   remote at all (a caller skipped the "stage" step's own check) -- both real refusal reasons,
#   neither requiring the LOCAL side to re-derive package ownership it structurally cannot yet
#   derive.
#
# FAIL CLOSED on every uncertainty: an unreadable/missing mappings file, a line that is not a
# syntactically valid 2-element [string, string] array (after the schema-version first line), a
# missing/malformed/unreadable <lake_cache_dir>/outputs tree, or a hash found under NO package
# directory. None of these pass by default.
#
# TOOLCHAIN CAVEATS (recorded here, where a reader meets them, not only in the context note):
#   - The Lake artifact cache is documented as experimental.
#   - LAKE_ARTIFACT_CACHE=true is needed at THREE sites, which the run script sets as follows:
#     (1) the remote `lake build` AND the `lake cache stage` after it -- one `export` at the head
#         of the remote shell, because a `VAR=value cmd` prefix would scope the assignment to
#         `lake build` alone and the stage step would never see it;
#     (2) the local `lake cache unstage`;
#     (3) the local `verify` step's replay gate (`lake build --no-build`) and the corroborating
#         build that follows it.
#     Sites (2) and (3) go through `toolchain_lake_cached` in solver-offload-toolchain-lib.sh, a
#     named opt-in wrapper rather than a change to `toolchain_lake` itself, so this library's own
#     read-only probes are unaffected. See context/project/solver/domain/cloud-offload.md's
#     "Cross-Machine Freshness" section for the measured 2x2 behind this.
#   - A tool that reads the build directory afterward (rather than only the cache) needs
#     LAKE_RESTORE_ARTIFACTS -- this guard itself never reads the build directory, only the
#     staging directory and the cache's own outputs/ bookkeeping, so it needs neither variable
#     set to operate; they matter to the CALLER's build/unstage/verify steps, not to this check.
#   - This guard's own LOGIC needs no change under the cross-machine freshness finding: its
#     remote-side check is anchored on `outputs.jsonl` and on
#     $LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json, and its local-side check on a sha256 of the
#     validated outputs.jsonl -- all transport-level objects, none of them dependent on how
#     freshness is resolved.
#   - lean4 #15958: an `extern_lib`/custom-target job's artifacts are filed under whichever root
#     fetched them first, and the dependency's own `enableArtifactCache` setting is ignored --
#     this is the upstream mechanism this guard exists for (a dependency's native artifact can
#     end up recorded as if the consuming root owned it), not a platform-mismatch argument on
#     its own.
#   - lean4 #16924: non-atomic concurrent restores with no hash check on read -- this is why the
#     run script (Phase 4) serialises `unstage` under an exclusive lock; this guard runs BEFORE
#     `unstage`, so it does not itself need that lock.
#
# Sourced only, never executed directly.

# guard_check_mappings <mappings_file> <root_pkg> <lake_cache_dir> -- the core check. Prints
# nothing on success (exit 0). On refusal, prints exactly one line per offending record to
# stderr naming the hash and (if determinable) the owning package, and returns 1.
guard_check_mappings() {
  local mappings_file="$1" root_pkg="$2" cache_dir="$3"

  if [ -z "$mappings_file" ] || [ -z "$root_pkg" ] || [ -z "$cache_dir" ]; then
    echo "ERROR: guard_check_mappings: missing required argument (mappings_file, root_pkg, cache_dir all required)" >&2
    return 1
  fi

  if [ ! -f "$mappings_file" ] || [ ! -r "$mappings_file" ]; then
    echo "ERROR: guard_check_mappings: mappings file unreadable or absent: ${mappings_file}" >&2
    return 1
  fi

  local outputs_dir="${cache_dir}/outputs"
  if [ ! -d "$outputs_dir" ]; then
    echo "ERROR: guard_check_mappings: no outputs/ bookkeeping directory under cache dir: ${outputs_dir} -- cannot determine package ownership of any hash, refusing" >&2
    return 1
  fi

  local root_dir="${outputs_dir}/${root_pkg}"
  if [ ! -d "$root_dir" ]; then
    echo "ERROR: guard_check_mappings: no '${root_pkg}' directory under ${outputs_dir} -- the root package has apparently never been built under this cache, refusing" >&2
    return 1
  fi

  local line_no=0
  local failures=0
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line_no=$((line_no + 1))
    [ -n "$line" ] || continue

    # Line 1 is the schema-version date string (e.g. "2026-03-17"), not a record -- skip it,
    # but only when it is in fact a bare JSON string, never silently skip anything else.
    if [ "$line_no" -eq 1 ]; then
      if echo "$line" | jq -e 'type == "string"' >/dev/null 2>&1; then
        continue
      fi
      # Not a string on line 1 -- fall through and parse it as a record instead, in case a
      # future schema drops the version line. Do not refuse solely for this.
    fi

    local hash
    hash="$(echo "$line" | jq -e -r 'if (type == "array" and length == 2 and (.[0] | type == "string") and (.[1] | type == "string")) then .[0] else empty end' 2>/dev/null)"
    if [ -z "$hash" ]; then
      echo "ERROR: guard_check_mappings: line ${line_no} is not a recognized [hash, cacheFile] record: ${line}" >&2
      failures=$((failures + 1))
      continue
    fi

    if [ -f "${root_dir}/${hash}.json" ]; then
      continue
    fi

    # Not under the root package -- find which package (if any) actually owns it, for a
    # precise refusal message.
    local owner=""
    local pkg_dir
    for pkg_dir in "${outputs_dir}"/*/; do
      [ -d "$pkg_dir" ] || continue
      local pkg_name
      pkg_name="$(basename "$pkg_dir")"
      [ "$pkg_name" = "$root_pkg" ] && continue
      if [ -f "${pkg_dir}${hash}.json" ]; then
        owner="$pkg_name"
        break
      fi
    done

    if [ -n "$owner" ]; then
      echo "ERROR: guard_check_mappings: line ${line_no} hash ${hash} belongs to package '${owner}', not the root package '${root_pkg}' -- REFUSED (dependency artifact)" >&2
    else
      echo "ERROR: guard_check_mappings: line ${line_no} hash ${hash} belongs to no known package under ${outputs_dir} -- REFUSED (unknown provenance, fail-closed)" >&2
    fi
    failures=$((failures + 1))
  done < "$mappings_file"

  [ "$failures" -eq 0 ]
}

# guard_check_staging_dir <staging_dir> <root_pkg> <lake_cache_dir> -- as guard_check_mappings,
# but resolves the mappings file at the FIXED filename `outputs.jsonl` inside <staging_dir> --
# the exact name `lake cache stage`/`unstage` themselves read and write (confirmed live from the
# toolchain's own help text). This is the guard's single attachment point on BOTH the cloud-side
# stage and the laptop-side unstage.
#
# INCREMENTAL (PER-BATCH) STAGING NEEDS NO LOGIC CHANGE HERE: this function's ownership
# derivation reads whatever hashes the given `outputs.jsonl` currently holds against whatever
# `<lake_cache_dir>/outputs/` bookkeeping currently exists on the remote -- it has no dependency
# on how many `lake cache stage` calls preceded this one, or how many batches the manifest
# currently represents. A staging directory holding only a SUBSET of a target's eventual hashes
# (the normal state after one of several batches has staged) is checked exactly like a complete
# one: every hash present is attributed against the remote's own cache bookkeeping, nothing more
# is assumed. Only the caller's OWN re-stamping discipline (calling `guard_write_verified_marker`
# again after every stage call, never only once at the end) needs to change for incremental
# staging to be safe -- see `scripts/solver-offload-run.sh`'s per-batch build segment.
guard_check_staging_dir() {
  local staging_dir="$1" root_pkg="$2" cache_dir="$3"

  if [ -z "$staging_dir" ]; then
    echo "ERROR: guard_check_staging_dir: missing staging_dir argument" >&2
    return 1
  fi
  if [ ! -d "$staging_dir" ]; then
    echo "ERROR: guard_check_staging_dir: staging directory does not exist: ${staging_dir}" >&2
    return 1
  fi

  local mappings_file="${staging_dir}/outputs.jsonl"
  if [ ! -f "$mappings_file" ]; then
    echo "ERROR: guard_check_staging_dir: no outputs.jsonl inside staging directory: ${staging_dir} -- refusing (a staging directory with no mappings file is not a valid lake cache stage/unstage input)" >&2
    return 1
  fi

  guard_check_mappings "$mappings_file" "$root_pkg" "$cache_dir"
}

# guard_write_verified_marker <staging_dir> -- REMOTE-side only. Call this immediately after
# `guard_check_staging_dir` returns 0 on the remote. Stamps a sha256 of the staging directory's
# `outputs.jsonl` into a sibling file, `outputs.jsonl.guard-verified`, inside the SAME staging
# directory, so it travels home with the rest of the transfer.
guard_write_verified_marker() {
  local staging_dir="$1"
  local mappings_file="${staging_dir}/outputs.jsonl"
  if [ ! -f "$mappings_file" ]; then
    echo "ERROR: guard_write_verified_marker: no outputs.jsonl inside staging directory: ${staging_dir}" >&2
    return 1
  fi
  local digest
  if command -v sha256sum >/dev/null 2>&1; then
    digest="$(sha256sum "$mappings_file" | awk '{print $1}')"
  elif command -v shasum >/dev/null 2>&1; then
    digest="$(shasum -a 256 "$mappings_file" | awk '{print $1}')"
  else
    echo "ERROR: guard_write_verified_marker: neither sha256sum nor shasum is available" >&2
    return 1
  fi
  echo "$digest" > "${staging_dir}/outputs.jsonl.guard-verified"
}

# guard_check_verified_marker <staging_dir> -- LOCAL-side only, after transfer, before
# `unstage`. Refuses (fail closed) unless `outputs.jsonl.guard-verified` is present AND its
# stamped sha256 matches `outputs.jsonl`'s actual current content. Never re-derives package
# ownership itself -- see this file's own header for why that is structurally impossible on
# this side of the transport for genuinely new content.
guard_check_verified_marker() {
  local staging_dir="$1"
  local mappings_file="${staging_dir}/outputs.jsonl"
  local marker_file="${staging_dir}/outputs.jsonl.guard-verified"

  if [ ! -f "$mappings_file" ]; then
    echo "ERROR: guard_check_verified_marker: no outputs.jsonl inside staging directory: ${staging_dir} -- refusing" >&2
    return 1
  fi
  if [ ! -f "$marker_file" ]; then
    echo "ERROR: guard_check_verified_marker: no outputs.jsonl.guard-verified marker inside staging directory: ${staging_dir} -- this staging directory was never validated on the remote side (or the marker did not survive transfer); refusing" >&2
    return 1
  fi

  local stamped current
  stamped="$(tr -d '[:space:]' < "$marker_file")"
  if command -v sha256sum >/dev/null 2>&1; then
    current="$(sha256sum "$mappings_file" | awk '{print $1}')"
  elif command -v shasum >/dev/null 2>&1; then
    current="$(shasum -a 256 "$mappings_file" | awk '{print $1}')"
  else
    echo "ERROR: guard_check_verified_marker: neither sha256sum nor shasum is available" >&2
    return 1
  fi

  if [ -z "$stamped" ] || [ "$stamped" != "$current" ]; then
    echo "ERROR: guard_check_verified_marker: marker hash (${stamped:-<empty>}) does not match outputs.jsonl's actual current content hash (${current}) -- transfer corruption, tampering, or a staging directory assembled after the fact; refusing" >&2
    return 1
  fi

  return 0
}
