#!/usr/bin/env bash
# solver-offload-toolchain-lib.sh - Resolves `lake` through the TARGET repository's own
# `lean-toolchain` pin (via `elan run <pin> lake`), never the first `lake` on PATH, and asserts
# the resolved Lake exposes the staging subcommands (`stage`/`unstage`) this transport depends
# on. Confirmed live this round: this machine's DEFAULT elan toolchain resolves Lake
# 5.0.0-src+2fcce72 (Lean 4.27.0-rc1), exposing only `get`/`put` -- a bare `lake` on PATH would
# fail this transport confusingly, not loudly, which is exactly what this precondition exists to
# prevent. The pinned toolchain (confirmed via the target repository's own `lean-toolchain`
# file) gives Lake 5.0.0-src+eb6cafb (Lean 4.35.0) with the full eight-subcommand cache surface.
#
# Sourced only, never executed directly.

# toolchain_read_pin <repo_dir> -- echoes the content of <repo_dir>/lean-toolchain (trimmed), or
# returns 1 if the file is absent/unreadable.
toolchain_read_pin() {
  local repo_dir="$1"
  local f="${repo_dir}/lean-toolchain"
  if [ ! -f "$f" ] || [ ! -r "$f" ]; then
    echo "ERROR: toolchain_read_pin: no readable lean-toolchain at ${f}" >&2
    return 1
  fi
  tr -d '[:space:]' < "$f"
}

# toolchain_lake <repo_dir> ARGS... -- runs `lake ARGS...` resolved through <repo_dir>'s own
# lean-toolchain pin via `elan run <pin> lake ARGS...`, executed WITH CWD set to <repo_dir> (a
# target repo path, not a module path, must be the cwd for lake to find its own lakefile).
# Never resolves a bare `lake` from PATH.
toolchain_lake() {
  local repo_dir="$1"; shift
  local pin
  pin="$(toolchain_read_pin "$repo_dir")" || return 1
  if ! command -v elan >/dev/null 2>&1; then
    echo "ERROR: toolchain_lake: 'elan' not found on PATH -- cannot resolve a pinned toolchain" >&2
    return 1
  fi
  ( cd "$repo_dir" && elan run "$pin" lake "$@" )
}

# toolchain_assert_staging_support <repo_dir> -- asserts the resolved lake's `cache --help`
# output lists BOTH `stage` and `unstage`. Refuses loudly, naming the resolved Lake version,
# when either is absent -- this is the exact failure mode a bare PATH `lake` hits on this
# machine's default toolchain (Lake 5.0.0-src+2fcce72, Lean 4.27.0-rc1, get/put only).
toolchain_assert_staging_support() {
  local repo_dir="$1"
  local help_out version_out
  help_out="$(toolchain_lake "$repo_dir" cache --help 2>&1)" || {
    echo "ERROR: toolchain_assert_staging_support: 'lake cache --help' failed: ${help_out}" >&2
    return 1
  }
  version_out="$(toolchain_lake "$repo_dir" --version 2>&1)"

  local missing=()
  echo "$help_out" | grep -q 'stage' || missing+=("stage")
  echo "$help_out" | grep -q 'unstage' || missing+=("unstage")

  if [ "${#missing[@]}" -gt 0 ]; then
    echo "ERROR: toolchain_assert_staging_support: resolved Lake (${version_out}) is missing required cache subcommand(s): ${missing[*]} -- this is a RESOLUTION bug (the wrong lake was resolved), not a missing feature in the target toolchain. Confirm the repository's own lean-toolchain pin is being used, not a bare PATH lake." >&2
    return 1
  fi

  echo "[PASS] toolchain_assert_staging_support: resolved Lake (${version_out}) exposes stage and unstage"
  return 0
}

# toolchain_cache_dir <repo_dir> -- echoes the resolved LAKE_CACHE_DIR for <repo_dir>'s own
# pinned toolchain (the per-toolchain, cross-project cache directory the guard library and
# unstage both operate on).
toolchain_cache_dir() {
  local repo_dir="$1"
  toolchain_lake "$repo_dir" env printenv LAKE_CACHE_DIR 2>/dev/null
}

# toolchain_lake_cached <repo_dir> ARGS... -- the OPT-IN cached form of toolchain_lake: sets
# LAKE_ARTIFACT_CACHE=true and LAKE_RESTORE_ARTIFACTS=true for the duration of ONE delegated
# toolchain_lake call, then delegates unchanged.
#
# WHY THIS IS A SEPARATE FUNCTION, not a change to toolchain_lake itself: toolchain_lake is also
# what toolchain_assert_staging_support uses for its read-only `lake cache --help` and
# `lake --version` probes, and what toolchain_cache_dir uses for `lake env printenv`. Setting the
# artifact-cache variables inside toolchain_lake would apply them to every one of those too -- a
# wider blast radius than the fix needs. A named wrapper keeps the variable names in exactly one
# place while making the opt-in visible at each call site that genuinely needs it.
#
# WHICH SITES NEED IT: the three staging-path sites of this transport --
#   1. the REMOTE `lake build` + `lake cache stage` pair (set by `export` inside
#      solver-offload-run.sh's own BUILD_CMD remote shell, not through this wrapper, because that
#      shell runs on the rented machine and never sources this library);
#   2. the LOCAL `lake cache unstage` (solver-offload-run.sh's `unstage` step);
#   3. the LOCAL `lake build --no-build` replay gate and the real build that follows it
#      (solver-offload-run.sh's `verify` step).
# Measured: on a tree built to the cross-machine failure shape, `lake build --no-build` returns
# exit 3 with no environment set and exit 0 under LAKE_ARTIFACT_CACHE=true alone. Omitting it on
# the local side is what made a returned remote solve re-solve on arrival.
#
# LAKE_RESTORE_ARTIFACTS is set alongside it because a caller that reads the BUILD DIRECTORY
# afterward (rather than only the cache) needs the artifacts materialised there -- the verify
# step's own real build does exactly that.
toolchain_lake_cached() {
  local repo_dir="$1"; shift
  # A subshell with explicit `export`, deliberately NOT a `VAR=value toolchain_lake ...` prefix:
  # the prefix form's persistence across a SHELL FUNCTION call is posix-mode-dependent in bash,
  # and the variables must reach the `elan run ... lake` CHILD PROCESS's environment, not merely
  # the calling shell's variable namespace. A subshell export is unambiguous on both counts and
  # leaves the caller's own environment untouched.
  (
    export LAKE_ARTIFACT_CACHE=true
    export LAKE_RESTORE_ARTIFACTS=true
    toolchain_lake "$repo_dir" "$@"
  )
}

# _toolchain_trace_flatten_jq -- the jq program `toolchain_trace_input_diff` uses to turn a
# trace file's `inputs` array into a flat `{leaf-key: leaf-value}` object. A trace's `inputs` is
# a tree of `[key, value]` pairs nested to varying depth (e.g. `deps` -> `imports` ->
# `"<dep> transitive imports (public)"` -> hash, or `libs` -> `import dynlibs` ->
# `[[<abs .so path>, hash], ...]`), and the keys genuinely used for diagnosis (an `importArts`
# entry, a `.lean`/`.so` path, `depHash` itself) are always the DEEPEST string key whose value is
# itself a scalar -- so this flattens by that criterion alone, discarding the grouping keys
# (`deps`/`libs`/`imports`) entirely rather than prefixing with them, which is what lets a
# differing entry be named exactly as the research round's own forensic reconstruction named it
# (`Veil:importArts`, not `deps.imports.Veil:importArts`). Measured live against both a 2-surface
# and the extended 4-surface synthetic trace (Phase 1): produces the expected flat key set with no
# false grouping-key leakage, because a "list of several pairs" node's own `.[0]` is always itself
# an array (never a bare string), which is exactly what distinguishes it from a single
# `[key, scalar-or-array]` pair at every nesting depth.
_toolchain_trace_flatten_jq='
def leaves:
  if type == "array" then
    if (length == 2) and ((.[0] | type) == "string") and (((.[1]|type) == "string") or ((.[1]|type) == "number") or ((.[1]|type) == "boolean")) then
      {(.[0]): .[1]}
    elif (length == 2) and ((.[0] | type) == "string") and ((.[1]|type) == "array") then
      (.[1] | leaves)
    else
      reduce .[] as $x ({}; . + ($x | leaves))
    end
  else {} end;
(.inputs // []) | leaves
'

# toolchain_trace_input_diff <repo_dir> <module_name> -- the LOCAL STALENESS comparison. On a
# replay-gate refusal, names the SPECIFIC trace input whose hash differs between the STORED
# `<module>.trace` and the RECOMPUTED `<module>.trace.nobuild` that `lake build --no-build` itself
# writes alongside it -- the per-input comparison the gate's own bare "target is out-of-date"
# message never prints.
#
# BOTH FILES ARE THE CONSUMING MACHINE'S OWN. This comparison answers "what changed on THIS
# machine since its own trace was stored" (a source edit, a locally rebuilt dependency); it
# cannot name a divergence between the machine that solved and the machine that consumes, and it
# has nothing to read for a module that was never built locally. The comparison that can is
# `toolchain_trace_cross_machine_diff` below. Every line this function prints is labelled
# `local staleness` so the two are never read as one.
#
# Classifies each differing entry: tier 1 (native dynlib content hash, key ends `.so` or is the
# literal `import dynlibs` grouping), tier 2 (a non-native dependency's own exported-artifact
# hash, key carries `transitive imports` or `:importArts`), or tier 3 (the module's OWN recorded
# source hash, key ends `.lean`) -- in that order, never assuming the refusal is
# dependency-related by default.
#
# <module_name> is a DOTTED module name (e.g. `Root.Basic`, `LogosAgentSystems.SF1.Controls.Reach`)
# exactly as Lake itself names a failing target; the caller resolves it from the gate's own output
# (see `toolchain_replay_refusal_diagnostic`), never assumed to be the invocation's own TARGET
# argument -- a refusal can name any module in the import closure, not only the one requested.
#
# BEST EFFORT, NEVER FATAL: a missing or unparseable trace file prints a named, explicit line and
# returns 0 either way -- this diagnostic exists to add information on top of the gate's own
# verdict, never to change or block it.
toolchain_trace_input_diff() {
  local repo_dir="$1" module_name="$2"
  local rel base trace_stored trace_fresh
  rel="${module_name//./\/}"
  base="${repo_dir}/.lake/build/lib/lean/${rel}"
  trace_stored="${base}.trace"
  trace_fresh="${base}.trace.nobuild"

  if [ ! -f "$trace_stored" ]; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): no stored trace at ${trace_stored} for '${module_name}' -- no per-input comparison available"
    return 0
  fi
  if [ ! -f "$trace_fresh" ]; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): no recomputed trace at ${trace_fresh} for '${module_name}' (expected from the preceding '--no-build' run) -- no per-input comparison available"
    return 0
  fi
  if ! jq -e . "$trace_stored" >/dev/null 2>&1; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): ${trace_stored} is not valid JSON -- no per-input comparison available"
    return 0
  fi
  if ! jq -e . "$trace_fresh" >/dev/null 2>&1; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): ${trace_fresh} is not valid JSON -- no per-input comparison available"
    return 0
  fi

  local stored_flat fresh_flat stored_dep fresh_dep
  stored_flat="$(jq -c "$_toolchain_trace_flatten_jq" "$trace_stored" 2>/dev/null)" || stored_flat="{}"
  fresh_flat="$(jq -c "$_toolchain_trace_flatten_jq" "$trace_fresh" 2>/dev/null)" || fresh_flat="{}"
  stored_dep="$(jq -r '.depHash // "?"' "$trace_stored" 2>/dev/null)"
  fresh_dep="$(jq -r '.depHash // "?"' "$trace_fresh" 2>/dev/null)"

  if [ "$stored_dep" = "$fresh_dep" ] && [ "$stored_flat" = "$fresh_flat" ]; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): '${module_name}' -- stored and recomputed traces agree on every input and on depHash (${stored_dep}); no differing input to name"
    return 0
  fi

  echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): '${module_name}' depHash differs -- stored=${stored_dep} fresh=${fresh_dep}"

  local diff_keys
  diff_keys="$(jq -n --argjson a "$stored_flat" --argjson b "$fresh_flat" '
    (($a|keys) + ($b|keys) | unique) as $allkeys
    | $allkeys[] | select(($a[.] // null) != ($b[.] // null))
  ' 2>/dev/null)"

  if [ -z "$diff_keys" ]; then
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): depHash differs but no individual input entry differs -- the mismatch is in an untracked/structural field (e.g. the Lean toolchain string, Module.leanArgs), not a named input"
    return 0
  fi

  local key_json key sval fval tier
  while IFS= read -r key_json; do
    [ -n "$key_json" ] || continue
    key="$(jq -r '.' <<<"$key_json")"
    sval="$(jq -r --arg k "$key" '.[$k] // "(absent)"' <<<"$stored_flat")"
    fval="$(jq -r --arg k "$key" '.[$k] // "(absent)"' <<<"$fresh_flat")"
    case "$key" in
      "import dynlibs"|*.so)
        tier="tier 1 (native dynlib content hash)" ;;
      *"transitive imports"*|*:importArts*)
        tier="tier 2 (non-native dependency import-artifact hash)" ;;
      *.lean)
        tier="tier 3 (the module's own recorded source hash)" ;;
      *)
        tier="unclassified (not one of the three known tiers)" ;;
    esac
    echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): differing input '${key}' [${tier}]: stored=${sval} fresh=${fval}"
  done <<<"$diff_keys"

  return 0
}

# ---------------------------------------------------------------------------------------------
# THE CROSS-MACHINE COMPARISON: the remote build's captured trace against the LOCAL recompute.
#
# A replay is refused when the key the consuming machine recomputes for a module has no artifact
# filed under it. The remote build's own `<module>.trace` (brought home by
# solver-offload-remote-probe.sh) records the key the SOLVING machine computed and every input
# that went into it; the local `<module>.trace.nobuild` records the same for the CONSUMING
# machine. Diffing those two input trees names the input the two machines disagree on.
# ---------------------------------------------------------------------------------------------

# _toolchain_trace_normkey_jq -- jq definitions that rewrite the PATH-BEARING leaf keys of a
# flattened trace so the two machines' keys can be compared at all. Two kinds of leaf are keyed
# by an absolute path that differs by machine (`/root/offload-repo/...` on a rented host, the
# local checkout path here):
#   a dynlib member  -> its path below `.lake/packages/` (`smt/.lake/build/lib/libsmt_Smt.so`);
#                       for a library outside `.lake/packages/` (a path dependency), the package
#                       directory's own name plus its path below it (`dep/.lake/build/lib/...`);
#   the module's own source -> `<Module/Path>.lean`, its path below the directory the module
#                       name is resolved against.
# Without this, EVERY path-keyed input reads as absent on one side and present on the other.
# Lake itself never hashes these paths into the key -- only the leaf hashes -- so normalizing
# the captions changes nothing about what is being compared.
_toolchain_trace_normkey_jq='
def normkey($rel):
  if endswith(".so") then
    if test("/\\.lake/packages/") then sub("^.*/\\.lake/packages/"; "")
    elif test("/\\.lake/build/") then
      (capture("^(?<pre>.*)/\\.lake/build/(?<post>.*)$") | ((.pre | split("/") | last) + "/.lake/build/" + .post))
    else (split("/") | last) end
  elif ($rel | length) > 0 and endswith("/" + $rel + ".lean") then $rel + ".lean"
  else . end;
'

# _toolchain_trace_norm_flat <trace_file> <module_name> -- echoes <trace_file>'s inputs as one
# flat `{leaf-key: hash}` JSON object with path-bearing keys normalized (see above).
_toolchain_trace_norm_flat() {
  local trace_file="$1" module_name="$2"
  jq -c --arg rel "${module_name//./\/}" \
    "${_toolchain_trace_normkey_jq} ${_toolchain_trace_flatten_jq} | with_entries(.key |= normkey(\$rel))" \
    "$trace_file" 2>/dev/null
}

# toolchain_remote_trace_path <remote_evidence_dir> <module_name> -- echoes the path of the
# remote build's captured trace for <module_name> inside the probe's evidence directory, or
# returns 1 when there is none. The path-preserving copy (`traces-by-path/lib/lean/<Module/Path>.trace`)
# is preferred. The flat copy (`traces/<Basename>.trace`) is used ONLY when the trace itself
# names this module (its own `Module.name: <dotted name>` input): a flat directory holds one
# file per basename, so a bare basename match could be a different module's trace.
toolchain_remote_trace_path() {
  local evidence_dir="$1" module_name="$2"
  local rel="${module_name//./\/}"
  local by_path="${evidence_dir}/traces-by-path/lib/lean/${rel}.trace"
  if [ -f "$by_path" ]; then
    echo "$by_path"
    return 0
  fi
  local flat="${evidence_dir}/traces/${rel##*/}.trace"
  if [ -f "$flat" ] && jq -e --arg k "Module.name: ${module_name}" \
      '[.. | arrays | select(length == 2 and .[0] == $k)] | length > 0' "$flat" >/dev/null 2>&1; then
    echo "$flat"
    return 0
  fi
  return 1
}

# toolchain_trace_cross_machine_diff <remote_trace_file> <local_trace_file> <module_name> --
# compares two trace FILES for one module: the remote build's captured trace and the local
# recompute. Prints, each line labelled `cross-machine`:
#   - explicit agreement when no input and no key differs; or
#   - both keys, then one line per differing input, classified:
#       native dynlib content hash       -- a `.so` member both sides list, with different hashes
#       a dependency's import artifacts  -- a `transitive imports` / `:importArts` entry
#       the module's own source          -- the two sides built DIFFERENT SOURCE
#       one-sided platformIndependent    -- one side records `import dynlibs` at the nil hash
#                                           while the other lists members: the flag is set on one
#                                           side only, and the two keys cannot agree
#       unclassified                     -- anything else
# A one-sided flag is reported ONCE, as that shape; the listing side's members are not also
# reported as individually "absent" on the other side.
#
# BEST EFFORT, NEVER FATAL: an absent or unparseable file prints a named line and returns 0.
toolchain_trace_cross_machine_diff() {
  local remote_trace="$1" local_trace="$2" module_name="$3"
  local label="[DIAGNOSTIC] cross-machine (remote build vs local recompute):"

  if [ ! -f "$remote_trace" ]; then
    echo "${label} no remote trace at ${remote_trace} for '${module_name}' -- no cross-machine comparison available"
    return 0
  fi
  if [ ! -f "$local_trace" ]; then
    echo "${label} no local recompute at ${local_trace} for '${module_name}' -- no cross-machine comparison available"
    return 0
  fi
  if ! jq -e '.inputs' "$remote_trace" >/dev/null 2>&1; then
    echo "${label} ${remote_trace} is not a trace with an inputs tree -- no cross-machine comparison available"
    return 0
  fi
  if ! jq -e '.inputs' "$local_trace" >/dev/null 2>&1; then
    echo "${label} ${local_trace} is not a trace with an inputs tree -- no cross-machine comparison available"
    return 0
  fi

  local remote_flat local_flat remote_dep local_dep
  remote_flat="$(_toolchain_trace_norm_flat "$remote_trace" "$module_name")"
  local_flat="$(_toolchain_trace_norm_flat "$local_trace" "$module_name")"
  [ -n "$remote_flat" ] || remote_flat="{}"
  [ -n "$local_flat" ] || local_flat="{}"
  remote_dep="$(jq -r '.depHash // "?"' "$remote_trace" 2>/dev/null)"
  local_dep="$(jq -r '.depHash // "?"' "$local_trace" 2>/dev/null)"

  if [ "$remote_dep" = "$local_dep" ] && [ "$remote_flat" = "$local_flat" ]; then
    echo "${label} '${module_name}' -- remote and local agree on every input and on the key (${remote_dep}); the two machines compute the same key, so a refusal of this module is not a key disagreement"
    return 0
  fi

  echo "${label} '${module_name}' key differs -- remote=${remote_dep} local=${local_dep}"

  local rows
  rows="$(jq -rn --argjson a "$remote_flat" --argjson b "$local_flat" '
    def cls:
      if endswith(".so") then "dynlib"
      elif test("transitive imports|:importArts") then "imports"
      elif endswith(".lean") then "source"
      else "other" end;
    ($a | keys) as $ka | ($b | keys) as $kb
    | [$ka[] | select(endswith(".so"))] as $sa
    | [$kb[] | select(endswith(".so"))] as $sb
    | (if ($a | has("import dynlibs")) and ($sb | length) > 0 and ($b | has("import dynlibs") | not) then "remote"
       elif ($b | has("import dynlibs")) and ($sa | length) > 0 and ($a | has("import dynlibs") | not) then "local"
       else "" end) as $nilside
    | (if ($nilside | length) > 0
       then ["flag", $nilside, ((if $nilside == "remote" then $sb else $sa end) | length | tostring), ((if $nilside == "remote" then $sb else $sa end) | join(", "))]
       else empty end),
      ( ($ka + $kb | unique)[] as $k
        | select((($a[$k] // null) == ($b[$k] // null)) | not)
        | select((($nilside | length) > 0 and (($k | endswith(".so")) or $k == "import dynlibs")) | not)
        | [($k | cls), $k, ($a[$k] // "(absent)" | tostring), ($b[$k] // "(absent)" | tostring)] )
    | @tsv
  ' 2>/dev/null)"

  if [ -z "$rows" ]; then
    echo "${label} the keys differ but no individual input differs -- the mismatch is in a structural field the inputs tree does not name"
    return 0
  fi

  local row_class row_key row_remote row_local other_side
  while IFS=$'\t' read -r row_class row_key row_remote row_local; do
    [ -n "$row_class" ] || continue
    case "$row_class" in
      flag)
        if [ "$row_key" = "remote" ]; then other_side="local"; else other_side="remote"; fi
        echo "${label} 'import dynlibs' is at the nil hash on the ${row_key} side while the ${other_side} side lists ${row_remote} member(s) (${row_local}) [one-sided platformIndependent: the flag is set on the ${row_key} side only, so the two keys cannot agree]"
        ;;
      dynlib)
        echo "${label} differing input '${row_key}' [native dynlib content hash]: remote=${row_remote} local=${row_local}"
        ;;
      imports)
        echo "${label} differing input '${row_key}' [a dependency's import artifacts]: remote=${row_remote} local=${row_local}"
        ;;
      source)
        echo "${label} differing input '${row_key}' [the module's own source -- the two sides built different source]: remote=${row_remote} local=${row_local}"
        ;;
      *)
        echo "${label} differing input '${row_key}' [unclassified]: remote=${row_remote} local=${row_local}"
        ;;
    esac
  done <<<"$rows"

  return 0
}

# toolchain_gate_failed_targets <gate_out_file> -- echoes, one per line, the entries of the
# replay gate's own "Some required targets logged failures:" bullet list. Nothing when the
# output carries no such list.
toolchain_gate_failed_targets() {
  awk '/Some required targets logged failures:/{found=1; next} found && /^- /{sub(/^- /, ""); print}' "$1" 2>/dev/null
}

# _toolchain_is_root_module <repo_dir> <failure_list_entry> -- 0 when the entry is a module of
# the consuming repository's OWN package: a dotted module name whose `<Module/Path>.lean` exists
# under the repository, either at its root or one directory below it (a library `srcDir`). A
# dependency's build job (`cvc5/cvc5Enums`), an external library (`libcadical`) and a module of
# a dependency package (whose source lives under `.lake/packages/`) all fail this test.
_toolchain_is_root_module() {
  local repo_dir="$1" entry="$2"
  case "$entry" in
    ""|*/*|*" "*) return 1 ;;
  esac
  local rel="${entry//./\/}"
  [ -f "${repo_dir}/${rel}.lean" ] && return 0
  local candidate
  for candidate in "${repo_dir}"/*/"${rel}.lean"; do
    [ -f "$candidate" ] && return 0
  done
  return 1
}

# toolchain_gate_failure_class <repo_dir> <gate_out_file> -- echoes ONE token classifying a
# non-zero replay gate by its own failure list:
#   refused-replay                -- at least one entry is a root-package module: the gate
#                                    evaluated a module of the consuming repository and found no
#                                    artifact under its recomputed key.
#   dependency-closure-not-built  -- the list names NO root-package module: the gate stopped in
#                                    the consuming repository's dependency closure (an unbuilt
#                                    or stale dependency package) and never evaluated a module
#                                    the transport carried. Not a refused replay, and no
#                                    statement about the transported artifacts at all.
#   no-failure-list               -- the output carries no failure list to classify.
toolchain_gate_failure_class() {
  local repo_dir="$1" gate_out="$2"
  local entry total=0 root=0
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    total=$((total + 1))
    if _toolchain_is_root_module "$repo_dir" "$entry"; then
      root=$((root + 1))
    fi
  done < <(toolchain_gate_failed_targets "$gate_out")
  if [ "$total" -eq 0 ]; then
    echo "no-failure-list"
  elif [ "$root" -eq 0 ]; then
    echo "dependency-closure-not-built"
  else
    echo "refused-replay"
  fi
}

# toolchain_replay_refusal_diagnostic <repo_dir> <gate_out_file> <remote_evidence_dir> <root_pkg> <target>...
# -- THE ONE ENTRY POINT for diagnosing a non-zero replay gate. <gate_out_file> is the gate's own
# captured output; <remote_evidence_dir> is the probe's evidence directory for the run (holding
# `traces-by-path/` and `traces/`); <root_pkg> and <target>... are the gate's own `--package` and
# target arguments, with which the SAME gate form is re-run when a local recompute has to be
# obtained. <target>... is VARIADIC (one or more names): a single-name call is a 1-element list,
# so every existing caller keeps working unchanged. The target list is used ONLY to reproduce the
# gate's own invocation when a local recompute is needed -- the per-module comparison loop below
# is driven entirely by the gate's OWN failure list (`toolchain_gate_failed_targets`/
# `toolchain_gate_failure_class`), never by the target list itself.
#
# Prints, in this order:
#   1. the failure-list classification (`toolchain_gate_failure_class`). For a dependency
#      closure that was never built it stops there: the entries are not modules, and there is
#      nothing per-module to compare.
#   2. for each root-package module the gate named: the LOCAL STALENESS line(s) where a local
#      stored trace exists, and the CROSS-MACHINE line(s) against the remote build's trace.
#
# A MODULE NEVER BUILT LOCALLY -- the ordinary case for an offloaded target -- has no local
# trace, and Lake writes the recomputed `<module>.trace.nobuild` sidecar only where a trace file
# already exists. For each such module this function creates an EMPTY placeholder
# `<module>.trace`, re-runs the shipped gate form ONCE for all of them, reads the sidecars Lake
# then writes, and removes every placeholder, every sidecar that run wrote beside one, and every
# directory it had to create -- under an EXIT trap, so an interrupted run leaves no zero-byte
# trace behind. It never creates, overwrites or removes a trace that already existed. Should
# Lake replace a placeholder with a restored trace (the module replays after all), that file is
# a real artifact and is left in place.
#
# The caller is responsible for holding whatever lock the gate itself runs under: the re-run
# reads the artifact cache exactly as the gate does.
#
# BEST EFFORT, NEVER FATAL: always returns 0, and never changes the gate's own verdict.
toolchain_replay_refusal_diagnostic() {
  local repo_dir="$1" gate_out="$2" remote_evidence_dir="$3" root_pkg="$4"
  shift 4
  local -a targets=("$@")
  local failure_class entry
  local -a entries=() root_modules=()

  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    entries+=("$entry")
    if _toolchain_is_root_module "$repo_dir" "$entry"; then
      root_modules+=("$entry")
    fi
  done < <(toolchain_gate_failed_targets "$gate_out")
  failure_class="$(toolchain_gate_failure_class "$repo_dir" "$gate_out")"

  case "$failure_class" in
    no-failure-list)
      echo "[DIAGNOSTIC] failure-list class: NO FAILURE LIST -- the gate's output carries no 'Some required targets logged failures:' bullet list, so there is no module to compare"
      return 0
      ;;
    dependency-closure-not-built)
      echo "[DIAGNOSTIC] failure-list class: CONSUMER DEPENDENCY CLOSURE NOT BUILT -- none of the ${#entries[@]} failing target(s) is a module of the consuming repository (${entries[*]}). The gate stopped in this repository's own dependency closure and never evaluated a transported module: this is NOT a refused replay and says nothing about the returned artifacts. Build the dependency closure here (an ordinary 'lake build' of the dependencies), then re-run."
      return 0
      ;;
    *)
      echo "[DIAGNOSTIC] failure-list class: REFUSED REPLAY -- ${#root_modules[@]} of the ${#entries[@]} failing target(s) are modules of the consuming repository; per-module comparison follows"
      ;;
  esac

  (
    placeholders=()
    created_dirs=()
    _toolchain_diag_cleanup() {
      local ph dir
      for ph in "${placeholders[@]}"; do
        if [ -f "$ph" ] && [ ! -s "$ph" ]; then
          rm -f "$ph" "${ph}.nobuild"
        fi
      done
      if [ "${#created_dirs[@]}" -gt 0 ]; then
        while IFS= read -r dir; do
          [ -n "$dir" ] && rmdir "$dir" 2>/dev/null
        done < <(printf '%s\n' "${created_dirs[@]}" | awk '{ print length($0) "\t" $0 }' | sort -rn | cut -f2- | uniq)
      fi
      return 0
    }
    trap _toolchain_diag_cleanup EXIT
    trap 'exit 130' INT TERM

    for module_name in "${root_modules[@]}"; do
      base="${repo_dir}/.lake/build/lib/lean/${module_name//./\/}"
      if [ ! -e "${base}.trace" ]; then
        dir="$(dirname "$base")"
        probe_dir="$dir"
        while [ ! -d "$probe_dir" ] && [ "$probe_dir" != "/" ] && [ "$probe_dir" != "." ]; do
          created_dirs+=("$probe_dir")
          probe_dir="$(dirname "$probe_dir")"
        done
        if mkdir -p "$dir" 2>/dev/null && : > "${base}.trace" 2>/dev/null; then
          placeholders+=("${base}.trace")
        fi
      fi
    done

    if [ "${#placeholders[@]}" -gt 0 ]; then
      scratch_map="$(mktemp 2>/dev/null)" || scratch_map=""
      if [ -n "$scratch_map" ]; then
        toolchain_lake_cached "$repo_dir" build --no-build -o "$scratch_map" \
          --package "$root_pkg" "${targets[@]}" >/dev/null 2>&1
        rm -f "$scratch_map"
      fi
    fi

    for module_name in "${root_modules[@]}"; do
      base="${repo_dir}/.lake/build/lib/lean/${module_name//./\/}"
      is_placeholder=0
      for ph in "${placeholders[@]}"; do
        if [ "$ph" = "${base}.trace" ]; then is_placeholder=1; break; fi
      done
      if [ "$is_placeholder" -eq 1 ]; then
        echo "[DIAGNOSTIC] local staleness (local stored trace vs local recompute): '${module_name}' was never built locally -- there is no local stored trace to go stale"
      else
        toolchain_trace_input_diff "$repo_dir" "$module_name"
      fi
      if remote_trace="$(toolchain_remote_trace_path "$remote_evidence_dir" "$module_name")"; then
        toolchain_trace_cross_machine_diff "$remote_trace" "${base}.trace.nobuild" "$module_name"
      else
        echo "[DIAGNOSTIC] cross-machine (remote build vs local recompute): no remote trace for '${module_name}' under ${remote_evidence_dir:-<no evidence directory>} (looked for traces-by-path/lib/lean/${module_name//./\/}.trace, then a flat traces/ copy naming this module) -- no cross-machine comparison available"
      fi
    done
  )

  return 0
}
