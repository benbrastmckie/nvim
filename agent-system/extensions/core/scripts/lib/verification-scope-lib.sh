#!/usr/bin/env bash
# verification-scope-lib.sh - Single home of the repo-declared `verification_scope` reader: a
# repository's own touched-path-verification topology (which directory tree(s) a scoped run
# covers, where a project's own non-core-authored suites live, and which resolver backend to
# invoke), read from a hand-authored sibling key in <repo_root>/.claude-extensions.json. See
# context/standards/repo-level-declarations.md's "The verification_scope Entry Schema" section
# for the full schema writeup; this header states only the contract this library itself commits
# to.
#
# Sourced (never executed) -- modelled structurally on
# scripts/lib/derived-artifact-probe-lib.sh's `_derived_probe_load_entries_json` fail-open shape:
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - Never calls `exit` -- every function below always returns 0.
#   - Every internal variable/function is prefixed `_vsl_`. The public surface
#     (`verification_scope_*` functions) is this library's contract and is never unset.
#
# Declaration point:
#
#   {
#     "verification_scope": {
#       "tree_roots": ["<repo-root-relative dir>", ...],
#       "project_suite_roots": ["<repo-root-relative dir>", ...],
#       "resolver": {
#         "command": "<a single shell command string, or omitted for the default backend>",
#         "compose": "union" | "replace"
#       },
#       "project_gates": [
#         {
#           "name": "<short identifier>",
#           "command": "<a single shell command string>",
#           "input_corpus": ["<repo-root-relative path prefix>", "..."],
#           "accepts_paths": false
#         },
#         "..."
#       ],
#       "closing_gate": "<a single shell command string emitting ^FINDING -prefixed lines, or omitted>"
#     }
#   }
#
# `project_gates` resolves the consumer repository's OWN declared project-specific gates (a Lean
# build, a typst sync check -- anything outside the deploy tree's own shell suites) as a third
# narrowing form for the `## Batch Gate Deferral` directive, never hardcoded into this agent
# system: function (f) below. `closing_gate` has its own reader: function (e) below (see
# repo-level-declarations.md's "Decisions Settled" section for both fields' resolution).
#
# Seven exported functions:
#
#   (a) verification_scope_tree_roots <repo_root> - prints one repo-root-relative tree root per
#       line. Default (undeclared/malformed): the single resolved repository root (today's
#       behaviour -- a scoped run covers exactly the one tree it is invoked against).
#
#   (b) verification_scope_project_suite_roots <repo_root> - prints one repo-root-relative
#       project-suite root per line. Default: empty (no project-owned suites outside the deploy
#       tree).
#
#   (c) verification_scope_resolver_command <repo_root> - prints the declared resolver backend's
#       command string, or nothing (empty output, rc 0) when undeclared -- "nothing declared"
#       means "use the default backend", the caller's (suite-resolver-lib.sh's) job to interpret,
#       never this library's.
#
#   (d) verification_scope_resolver_compose <repo_root> - prints exactly one of "union" or
#       "replace". Default (undeclared, malformed, or no resolver.command at all): "union" --
#       i.e. today's behaviour (the default backend alone) is the degenerate case of "union with
#       nothing declared", so this default is safe even when no backend is declared at all.
#
#   (e) verification_scope_closing_gate <repo_root> - prints the declared `closing_gate` command
#       string, or nothing when undeclared/not a string. Default (undeclared, malformed): no
#       declared closing gate; the caller's own default (`verify-deploy.sh`) applies.
#
#   (f) verification_scope_project_gates <repo_root> - prints one compact JSON object per line,
#       one per well-formed `project_gates` array entry, in declaration order. An entry is
#       well-formed when it carries a non-empty string `name`, a non-empty string `command`, and
#       a non-empty array-of-non-empty-strings `input_corpus`; `accepts_paths` is carried through
#       when it is literally `true`, else normalized to `false`. A malformed entry (wrong type,
#       missing field, empty string/array) is dropped silently; its well-formed siblings are
#       still emitted. Default (key absent, not an array, or declared as the legacy reserved
#       string): empty output, rc 0 -- "nothing declared" degrades to the existing
#       `verify-touched.sh` OWED-NOT-PAID classification plus the once-per-batch close, never a
#       block.
#
#   (g) verification_scope_classify_by_project_gates <repo_root> <path...> - the shared
#       input_corpus prefix-matching loop, promoted out of verify-touched.sh so both touched-path
#       entry points (that script, and verify-deploy.sh's --gate8-touched block) consult one
#       implementation rather than two copies that can drift. Stdout: one TAB-separated
#       "<path>\t<gate_index>\t<gate_name>" line per given path that a declared `project_gates`
#       entry covers -- `gate_index` is the 0-based declaration-order position in function (f)'s
#       own output, so a caller already holding that array (as verify-touched.sh does) indexes
#       directly into it rather than re-parsing JSON here. `input_corpus` entries are matched as
#       repo-root-relative path PREFIXES (a prefix/substring test, never a glob); the first
#       declared gate, in declaration order, whose `input_corpus` matches any prefix of the given
#       path wins -- identical semantics to the loop this promotes. A path covered by nothing
#       contributes no output line at all: absence IS the "uncovered" signal; a caller computes
#       its own uncovered remainder by diffing the given path set against the paths that appear
#       in this function's output. Default (no declared `project_gates`, or no given path
#       covered): no output, rc 0.
#
# Fail-open posture (absolute, no exceptions -- same table shape as
# derived-artifact-probe-lib.sh's own): a missing .claude-extensions.json, a missing `jq`, an
# absent `verification_scope` key, or a malformed entry all yield the stated defaults above, NEVER
# a block and NEVER a hard failure. A repo that declares nothing is byte-for-byte unaffected. The
# ONE deliberate exception to this absolute posture lives in the CONSUMER
# (`scripts/orchestrate-batch-gate.sh`), not here: a declared-but-UNUSABLE `closing_gate` command
# (nonzero exit, no parseable `FINDING ` line) is a loud failure at that call site, never a
# silent empty-findings pass -- this library's own job stays limited to "declared or not,
# string or not", never to validating the command's own runtime behavior.
#
# Consumers:
#   - scripts/verify-touched.sh (the entry point; reads (a)-(d), (f), and (g))
#   - scripts/lib/suite-resolver-lib.sh (the declared-backend invocation; reads (c) and (d))
#   - scripts/report-suite-coverage.sh (the coverage report; reads (a))
#   - scripts/orchestrate-batch-gate.sh (the orchestration-close stage; reads (e))
#   - scripts/orchestrate-build-dispatch.sh (the composed `## Batch Gate Deferral` directive's
#     third narrowing form; reads (f))
#   - scripts/verify-deploy.sh (--gate8-touched project-gate awareness; reads (f) and (g))

# _vsl_load_scope_json <repo_root> -- stdout: the raw (unvalidated) `verification_scope` object
# from <repo_root>/.claude-extensions.json, or "{}" for every absence/cannot-parse case. Never
# signals failure; every caller below treats the output as the object to read fields from.
_vsl_load_scope_json() {
  local repo_root="$1"
  local state_file="${repo_root}/.claude-extensions.json"

  if [ ! -f "$state_file" ] || ! command -v jq >/dev/null 2>&1; then
    echo "{}"
    return 0
  fi

  local json
  json="$(cat "$state_file" 2>/dev/null)"
  if [ -z "$json" ] || ! echo "$json" | jq -e . >/dev/null 2>&1; then
    echo "{}"
    return 0
  fi

  local raw
  raw="$(echo "$json" | jq -c '.verification_scope // {} | if (type == "object") then . else {} end' 2>/dev/null)"
  if [ -z "$raw" ]; then
    echo "{}"
    return 0
  fi
  echo "$raw"
  return 0
}

# verification_scope_tree_roots <repo_root>
# Prints one repo-root-relative tree root per line. Default: the resolved repo_root itself
# (repo-root-relative form: "."), when the key is absent, malformed, or declares an empty array.
verification_scope_tree_roots() {
  local repo_root="${1:?verification_scope_tree_roots: repo_root required}"
  local scope_json roots_json count
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  roots_json="$(echo "$scope_json" | jq -c '.tree_roots // null' 2>/dev/null)"

  if ! echo "$roots_json" | jq -e 'type == "array" and (all(.[]; type == "string" and length > 0))' >/dev/null 2>&1; then
    echo "."
    return 0
  fi
  count="$(echo "$roots_json" | jq 'length' 2>/dev/null)"
  case "$count" in ''|*[!0-9]*) count=0 ;; esac
  if [ "$count" -eq 0 ]; then
    echo "."
    return 0
  fi
  echo "$roots_json" | jq -r '.[]'
  return 0
}

# verification_scope_project_suite_roots <repo_root>
# Prints one repo-root-relative project-suite root per line. Default: empty output (no project
# suites declared outside the deploy tree).
verification_scope_project_suite_roots() {
  local repo_root="${1:?verification_scope_project_suite_roots: repo_root required}"
  local scope_json roots_json
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  roots_json="$(echo "$scope_json" | jq -c '.project_suite_roots // null' 2>/dev/null)"

  if ! echo "$roots_json" | jq -e 'type == "array" and (all(.[]; type == "string" and length > 0))' >/dev/null 2>&1; then
    return 0
  fi
  echo "$roots_json" | jq -r '.[]'
  return 0
}

# verification_scope_resolver_command <repo_root>
# Prints the declared resolver backend command string, or nothing when undeclared/malformed.
verification_scope_resolver_command() {
  local repo_root="${1:?verification_scope_resolver_command: repo_root required}"
  local scope_json cmd
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  cmd="$(echo "$scope_json" | jq -r '.resolver.command // ""' 2>/dev/null)"
  [ -n "$cmd" ] && printf '%s\n' "$cmd"
  return 0
}

# verification_scope_resolver_compose <repo_root>
# Prints exactly one of "union" or "replace". Default: "union".
verification_scope_resolver_compose() {
  local repo_root="${1:?verification_scope_resolver_compose: repo_root required}"
  local scope_json compose
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  compose="$(echo "$scope_json" | jq -r '.resolver.compose // "union"' 2>/dev/null)"
  case "$compose" in
    union|replace) printf '%s\n' "$compose" ;;
    *) printf '%s\n' "union" ;;
  esac
  return 0
}

# verification_scope_closing_gate <repo_root>
# Prints the declared `closing_gate` command string, or nothing (empty output, rc 0) when
# undeclared, empty, or not a string -- "nothing declared" means "no repository-specific closing
# gate; the caller's own default (verify-deploy.sh) applies", exactly the same absence contract
# `verification_scope_resolver_command` already uses for `resolver.command`. This is the first
# reader `closing_gate` has had since it was reserved on this object -- see
# context/standards/repo-level-declarations.md's "Decisions Settled" section for the field's own
# resolution and `scripts/orchestrate-batch-gate.sh` for the consumer.
verification_scope_closing_gate() {
  local repo_root="${1:?verification_scope_closing_gate: repo_root required}"
  local scope_json cmd
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  cmd="$(echo "$scope_json" | jq -r 'if (.closing_gate | type) == "string" then .closing_gate else "" end' 2>/dev/null)"
  [ -n "$cmd" ] && printf '%s\n' "$cmd"
  return 0
}

# verification_scope_project_gates <repo_root>
# Prints one compact JSON object per line -- {name, command, input_corpus, accepts_paths} -- one
# per well-formed `project_gates` array entry, in declaration order. Default (key absent, not an
# array -- including the legacy reserved string placeholder -- or an empty array): empty output,
# rc 0. A malformed entry (non-object, missing/empty/wrong-typed `name`/`command`/`input_corpus`)
# is dropped; its well-formed siblings are still emitted. `accepts_paths` is normalized to a
# boolean: literal `true` is carried through, everything else (absent, non-boolean, `false`)
# becomes `false` -- this field alone never disqualifies an otherwise well-formed entry. See
# context/standards/repo-level-declarations.md's "The verification_scope Entry Schema" section
# for the full field writeup consumed by scripts/orchestrate-build-dispatch.sh.
verification_scope_project_gates() {
  local repo_root="${1:?verification_scope_project_gates: repo_root required}"
  local scope_json gates_json
  scope_json="$(_vsl_load_scope_json "$repo_root")"
  gates_json="$(echo "$scope_json" | jq -c '.project_gates // null' 2>/dev/null)"

  if ! echo "$gates_json" | jq -e 'type == "array"' >/dev/null 2>&1; then
    return 0
  fi

  echo "$gates_json" | jq -c '
    .[] |
    select(
      type == "object" and
      ((.name // null) | type) == "string" and ((.name) | length) > 0 and
      ((.command // null) | type) == "string" and ((.command) | length) > 0 and
      ((.input_corpus // null) | type) == "array" and
      ((.input_corpus | length) > 0) and
      (.input_corpus | all(type == "string" and length > 0))
    ) |
    {
      name: .name,
      command: .command,
      input_corpus: .input_corpus,
      accepts_paths: (if .accepts_paths == true then true else false end)
    }
  ' 2>/dev/null
  return 0
}

# verification_scope_classify_by_project_gates <repo_root> <path...>
# See function (g) in the header comment above for the full contract. Promotes the
# input_corpus prefix-matching loop that verify-touched.sh used to carry inline (now a thin call
# into this function instead) so verify-deploy.sh's --gate8-touched block can consult the exact
# same matching semantics without duplicating the loop.
verification_scope_classify_by_project_gates() {
  local repo_root="${1:?verification_scope_classify_by_project_gates: repo_root required}"
  shift
  [ "$#" -gt 0 ] || return 0

  local gates_json
  gates_json="$(verification_scope_project_gates "$repo_root")"
  [ -n "$gates_json" ] || return 0

  local -a _vsl_gates=()
  local _vsl_g
  while IFS= read -r _vsl_g; do
    [ -n "$_vsl_g" ] && _vsl_gates+=("$_vsl_g")
  done <<< "$gates_json"
  [ "${#_vsl_gates[@]}" -gt 0 ] || return 0

  local _vsl_path _vsl_gi _vsl_prefix _vsl_matched_gi _vsl_name
  local -a _vsl_corpus
  for _vsl_path in "$@"; do
    _vsl_matched_gi=""
    for _vsl_gi in "${!_vsl_gates[@]}"; do
      _vsl_corpus=()
      mapfile -t _vsl_corpus < <(printf '%s' "${_vsl_gates[$_vsl_gi]}" | jq -r '.input_corpus[]' 2>/dev/null)
      for _vsl_prefix in "${_vsl_corpus[@]}"; do
        [ -n "$_vsl_prefix" ] || continue
        case "$_vsl_path" in
          "${_vsl_prefix}"*) _vsl_matched_gi="$_vsl_gi" ;;
        esac
        [ -n "$_vsl_matched_gi" ] && break
      done
      [ -n "$_vsl_matched_gi" ] && break
    done
    if [ -n "$_vsl_matched_gi" ]; then
      _vsl_name="$(printf '%s' "${_vsl_gates[$_vsl_matched_gi]}" | jq -r '.name')"
      printf '%s\t%s\t%s\n' "$_vsl_path" "$_vsl_matched_gi" "$_vsl_name"
    fi
  done
  return 0
}
