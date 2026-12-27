#!/usr/bin/env bash
# doc-layers-lib.sh - Single source of truth for the documentation-layer registry.
#
# Sourced (never executed). Resolves the manifest `documentation` block -- a resolve-ALL,
# fan-out seam declared by each loaded extension (core included) naming the documentation
# surfaces it owns -- structurally cloned from routing_resolve_observers() in
# manifest-routing-lib.sh: same `${ROUTE_MANIFEST_ROOT:-.claude}` root variable, same
# TAB-separated-line-per-entry stdout contract via plain command substitution, never the
# _ROUTE_LAST_VALUE/_ROUTE_LAST_VIA globals that first-match-wins ladder uses (there is no
# precedence question here -- an extension only ever ADDS layers, the same reasoning that makes
# `observers` a fan-out rather than a ladder).
#
# Manifest source: `${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json`. Every live
# caller runs with the default unset, resolving against the DEPLOYED, loaded-only tree -- this
# is the whole mechanism behind "a consumer repository's registry lists a layer only while that
# extension is loaded": `install-extension.sh`'s loader only ever populates
# `.claude/extensions/<name>/` for a loaded extension, so an unloaded extension's
# `agent-system/extensions/<name>/manifest.json` is never read by an ordinary (unset-root)
# caller. A validation-only caller (check-extension-docs.sh, this library's own test suite) sets
# `ROUTE_MANIFEST_ROOT=agent-system` first, exactly the same override
# `lint-routing-wiring.sh`/`test-routing-resolution.sh` already use for `manifest-routing-lib.sh`.
#
# WHAT A LAYER DECLARES (`manifest.json`'s `documentation.<layer-id>` object):
#   paths         (required, array of strings) -- the globs or literal paths this layer covers.
#   relative_to   (required, string) -- "repo" (paths are relative to the consuming repository)
#                 or "source_store" (paths are relative to the declaring extension's own
#                 source-store directory).
#   standard      (required, string OR array of strings) -- the context-file path(s) governing
#                 this layer. A string or an array are both valid; this library and
#                 check-extension-docs.sh's Rule Y both treat a bare string as a one-element
#                 list for uniform handling.
#   lint          (optional, paired with lint_tier) -- a script basename naming a lint/check
#                 command for this layer, resolved the same never-deploys-regardless-of-redeploy
#                 way Rules W/X resolve `hooks`/`observers` scripts: it must appear in
#                 `provides.scripts` by basename.
#   lint_tier     (optional, paired with lint) -- "blocking" or "advisory".
#   trigger       (optional, array of strings; defaults to `paths` when absent) -- which changed
#                 paths make this layer due for reconciliation. Distinct from `paths` because a
#                 layer's own covered-paths set and the set of edits that make it "due" need not
#                 be identical (e.g. a layer covering `docs/**` might be made due only by an
#                 edit under `docs/architecture/**`).
#
# This resolver performs NO schema validation -- an unknown field, a missing `standard` file, an
# unresolvable `lint` script, and an off-enum `lint_tier` are all check-extension-docs.sh's Rule
# Y's job, never this resolver's (same "skip without failing" posture
# routing_resolve_observers() states for itself). A malformed entry here is simply skipped,
# never causes this function to fail or exit.
#
# CONTRACT (same discipline manifest-routing-lib.sh states for itself):
#   - Never calls `exit` -- a faulty resolution at worst returns an empty registry; both
#     functions below always return 0.
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - Every internal variable is prefixed `_route_` and is explicitly unset before each
#     function returns (on top of already being `local`), so sourcing this file never leaks
#     state into the calling shell's environment.
#   - A miss is signalled by empty stdout, never by a non-zero exit status.
#
# Usage:
#   while IFS=$'\t' read -r manifest ext_name layer_id paths relative_to standard trigger lint lint_tier; do
#     ...
#   done < <(doc_layers_resolve)
#
#   # Which resolved layers does this set of changed paths make due for reconciliation?
#   doc_layers_resolve | doc_layers_match "agent-system/extensions/core/manifest.json" "docs/foo.md"
#
# FIELD ORDER NOTE: `lint`/`lint_tier` -- the two fields that can legitimately both be empty --
# are placed LAST, after the always-populated `trigger`, deliberately. `IFS=$'\t' read` in bash
# treats a run of IFS-whitespace characters (space, tab, newline are "IFS whitespace" even when
# IFS is set to a single one of them, e.g. just tab) as ONE delimiter and strips it, rather than
# preserving each as a separate empty field -- so two empty fields *in the middle* of a
# tab-separated line silently swallow the following field into the wrong variable. Two empty
# fields at the very END of the line have no such hazard: `read` simply leaves the corresponding
# trailing variables empty once the input is exhausted. Placing the only two fields that are
# ever jointly empty at the end sidesteps the bug entirely, rather than working around it with a
# placeholder sentinel for an absent value.

# doc_layers_resolve -- echoes one TAB-separated line per declared layer, across every manifest
# under `${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json` that has a `documentation`
# key: manifest_path, ext_name, layer_id, paths (comma-joined), relative_to, standard
# (comma-joined), trigger (comma-joined; defaults to `paths` when the manifest entry omits
# `trigger` -- so this field is NEVER empty for a well-formed entry), lint, lint_tier (see the
# FIELD ORDER NOTE above for why these trailing two, and only these two, may both be empty).
doc_layers_resolve() {
  local _route_manifest _route_ext_name _route_has_doc _route_layer_keys _route_layer_key
  local _route_paths _route_relative_to _route_standard _route_lint _route_lint_tier _route_trigger

  for _route_manifest in "${ROUTE_MANIFEST_ROOT:-.claude}"/extensions/*/manifest.json; do
    [ -f "$_route_manifest" ] || continue
    _route_has_doc=$(jq -r 'has("documentation")' "$_route_manifest" 2>/dev/null)
    [ "$_route_has_doc" = "true" ] || continue
    _route_ext_name=$(jq -r '.name // empty' "$_route_manifest" 2>/dev/null)
    _route_layer_keys=$(jq -r '.documentation | keys_unsorted | sort | .[]' "$_route_manifest" 2>/dev/null)

    while IFS= read -r _route_layer_key; do
      [ -n "$_route_layer_key" ] || continue

      _route_paths=$(jq -r --arg k "$_route_layer_key" \
        '(.documentation[$k].paths // []) | if type == "array" then join(",") else . end' \
        "$_route_manifest" 2>/dev/null)
      _route_relative_to=$(jq -r --arg k "$_route_layer_key" \
        '.documentation[$k].relative_to // empty' "$_route_manifest" 2>/dev/null)
      _route_standard=$(jq -r --arg k "$_route_layer_key" \
        '(.documentation[$k].standard // empty) | if type == "array" then join(",") else . end' \
        "$_route_manifest" 2>/dev/null)
      _route_lint=$(jq -r --arg k "$_route_layer_key" \
        '.documentation[$k].lint // empty' "$_route_manifest" 2>/dev/null)
      _route_lint_tier=$(jq -r --arg k "$_route_layer_key" \
        '.documentation[$k].lint_tier // empty' "$_route_manifest" 2>/dev/null)
      _route_trigger=$(jq -r --arg k "$_route_layer_key" \
        '((.documentation[$k].trigger // .documentation[$k].paths) // []) | if type == "array" then join(",") else . end' \
        "$_route_manifest" 2>/dev/null)

      # Skip without failing: structural validation is Rule Y's job, not this resolver's.
      [ -n "$_route_paths" ] || continue
      [ -n "$_route_relative_to" ] || continue
      [ -n "$_route_standard" ] || continue

      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$_route_manifest" "$_route_ext_name" "$_route_layer_key" "$_route_paths" \
        "$_route_relative_to" "$_route_standard" "$_route_trigger" "$_route_lint" "$_route_lint_tier"
    done <<EOF_KEYS
$_route_layer_keys
EOF_KEYS
  done

  unset _route_manifest _route_ext_name _route_has_doc _route_layer_keys _route_layer_key
  unset _route_paths _route_relative_to _route_standard _route_lint _route_lint_tier _route_trigger
  return 0
}

# doc_layers_match <changed-path> [<changed-path>...] -- reads a doc_layers_resolve-shaped
# registry from stdin and echoes the subset of lines whose `trigger` (comma-split into
# individual globs) matches at least one of the given changed paths, under bash's own
# `[[ path == glob ]]` matching (`*` crosses `/`) -- the identical idiom
# `validate-artifact.sh`'s `coupled_generated_surfaces` consumer already uses for
# `trigger_glob`, copied byte-for-byte including the ShellCheck suppression, for consistency
# with the one existing glob-matching consumer in this codebase. A line with an empty `trigger`
# field never matches (there is nothing to match against); this is defensive only -- the
# resolver above always defaults `trigger` to `paths`, so a registry line reaching this function
# should never actually have an empty trigger field.
doc_layers_match() {
  local -a _route_changed_paths=("$@")
  local _route_manifest _route_ext_name _route_layer_key _route_paths _route_relative_to
  local _route_standard _route_lint _route_lint_tier _route_trigger
  local -a _route_trigger_list
  local _route_one_trigger _route_changed_path _route_matched

  while IFS=$'\t' read -r _route_manifest _route_ext_name _route_layer_key _route_paths \
      _route_relative_to _route_standard _route_trigger _route_lint _route_lint_tier; do
    [ -n "$_route_layer_key" ] || continue
    [ -n "$_route_trigger" ] || continue

    _route_matched=0
    IFS=',' read -r -a _route_trigger_list <<< "$_route_trigger"
    for _route_one_trigger in "${_route_trigger_list[@]}"; do
      [ -n "$_route_one_trigger" ] || continue
      for _route_changed_path in "${_route_changed_paths[@]}"; do
        # shellcheck disable=SC2053  # Deliberately unquoted: this IS bash's own
        # `[[ path == glob ]]` glob matching (the same idiom validate-artifact.sh's
        # coupled_generated_surfaces consumer uses for trigger_glob), where `*` crosses `/`.
        # Quoting $_route_one_trigger here would silently turn the declared glob into a
        # literal-string comparison.
        if [[ "$_route_changed_path" == $_route_one_trigger ]]; then
          _route_matched=1
          break 2
        fi
      done
    done

    if [ "$_route_matched" -eq 1 ]; then
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$_route_manifest" "$_route_ext_name" "$_route_layer_key" "$_route_paths" \
        "$_route_relative_to" "$_route_standard" "$_route_trigger" "$_route_lint" "$_route_lint_tier"
    fi
  done

  unset _route_changed_paths _route_manifest _route_ext_name _route_layer_key _route_paths
  unset _route_relative_to _route_standard _route_lint _route_lint_tier _route_trigger
  unset _route_trigger_list _route_one_trigger _route_changed_path _route_matched
  return 0
}
