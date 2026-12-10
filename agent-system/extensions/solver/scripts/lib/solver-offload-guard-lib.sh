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
#   Lake's own per-toolchain cache ALREADY answers "which package does this hash belong to",
#   confirmed live this round: `$LAKE_CACHE_DIR/outputs/<packageName>/<hash>.json` exists for
#   EVERY package (root and every dependency alike) that this machine's toolchain has ever built
#   a module for, filed under that package's own declared name. This is the toolchain-wide
#   bookkeeping Lake itself maintains for incremental-build decisions -- not something this
#   guard invents -- and it is present and populated identically on:
#     - the REMOTE side, right after a fresh build (every built package gets its own directory)
#     - the LOCAL side, even against a brand-new "clean checkout" of the TARGET REPOSITORY,
#       because this bookkeeping is keyed by TOOLCHAIN, not by project checkout: a laptop that
#       has ever locally built these same pinned dependencies (true for ordinary local
#       development, and true after the Phase 8 clean-checkout rehearsal's own remote build
#       populates the SAME toolchain cache this guard reads) already has their hashes recorded.
#   This is what makes the guard's local-side check possible WITHOUT requiring the local repo's
#   own `.lake/build/` tree to already contain the newly-built module (which it structurally
#   cannot, pre-`unstage` -- that is the entire point of the transport).
#
#   The check: for every record's hash, find which package directory under
#   `<lake_cache_dir>/outputs/` holds a file named `<hash>.json`. Exactly ROOT_PKG -> pass.
#   Any OTHER package name, or NO package at all (unknown hash) -> refuse, naming the hash and
#   (if found) the offending package.
#
# FAIL CLOSED on every uncertainty: an unreadable/missing mappings file, a line that is not a
# syntactically valid 2-element [string, string] array (after the schema-version first line), a
# missing/malformed/unreadable <lake_cache_dir>/outputs tree, or a hash found under NO package
# directory. None of these pass by default.
#
# TOOLCHAIN CAVEATS (recorded here, where a reader meets them, not only in the context note):
#   - The Lake artifact cache is documented as experimental.
#   - Both the remote build and the local unstage need LAKE_ARTIFACT_CACHE=true.
#   - A tool that reads the build directory afterward (rather than only the cache) needs
#     LAKE_RESTORE_ARTIFACTS -- this guard itself never reads the build directory, only the
#     staging directory and the cache's own outputs/ bookkeeping, so it needs neither variable
#     set to operate; they matter to the CALLER's build/unstage steps, not to this check.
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
