#!/usr/bin/env bash
# slice-greenness.sh - repo-agnostic per-slice greenness facility, a sibling to
# scripts/slice-series.sh (never a sixth subcommand of that script: its own header states its
# subcommand set is "exactly five; any other argument, including none, is a named refusal", and
# its own test suite asserts both the no-subcommand and unknown-subcommand refusals). Answers the
# question a slice gate must answer when its baseline is not green and will not be: "does this
# slice break anything that was not already broken?" -- for ANY consuming repository, driven by
# the series JSON scripts/slice-series.sh already produces and by that repository's own declared
# `verification_scope.closing_gate` command, never by a hardcoded project-specific test/diagnose
# pair.
#
# THIS SCRIPT NEVER CALLS: git push, git checkout, git switch, git merge, git rebase, git
# replay, gh, or glab. It never touches HEAD, the shared index, or the primary working tree --
# every capture happens inside its own ephemeral `git worktree add --detach` scratch tree, torn
# down on every exit path.
#
# SUBCOMMANDS (exactly one today; any other argument, including none, is a named refusal)
# -------------------------------------------------------------------------------------
#   check [--only <id>] [--refresh] <document-path|->
#       Classifies every slice in the given series document (or, with `--only <id>`, just that
#       one slice) as known-baseline, new-regression, or undeclared cross-slice dependency,
#       relative to a reference capture of the repository's own declared `closing_gate` command
#       taken once per distinct commit the series needs (never once globally, and never
#       per-slice -- see "MEMOIZATION MODEL" below). `--refresh` forces a fresh capture for every
#       distinct commit, bypassing the durable cache. Takes the same candidate-document input
#       shape `slice-series.sh` accepts: a positional path, or `-` for stdin -- so a
#       not-yet-persisted proposal can be checked without a durable write.
#
# MEMOIZATION MODEL
# ------------------
# A dependent slice's base is a sibling slice's own built commit, not always the series' target
# -- so a single global target-only baseline would misattribute the sibling's own accepted
# changes to its dependent. The reference command is instead captured once per DISTINCT COMMIT
# appearing anywhere in the series (as a slice's own built `commit` or as a `base_commit`),
# memoized in a durable, commit-sha-keyed cache so a rebuild-due re-check never re-pays a still-
# valid sibling base's capture. This is the minimum correct cost for a topology where each
# slice's effective tree genuinely differs -- the one-global-baseline alternative is not
# cheaper, it is wrong.
#
# THE SKIPPED-NO-COMMAND REPORT -- A DELIBERATE DIVERGENCE
# ----------------------------------------------------------
# A repository that declares no `verification_scope.closing_gate` gets an explicit, named
# skipped report and a RESERVED, NON-ZERO, NON-REFUSAL exit code -- never a default to
# `verify-deploy.sh`, never a guessed project command, and never a silent empty-findings pass
# that would read as green. This is the deliberate divergence from this field's one other
# consumer (`scripts/orchestrate-batch-gate.sh`'s shared gate battery), which DOES default to
# `verify-deploy.sh` on absence -- correct there because that default verifies this agent
# system's OWN deploy tree, which is always present; it would be a false green here, where
# absence means "this consuming repository's own code was never checked at all."
#
# USAGE
# -----
#   slice-greenness.sh check [--only <id>] [--refresh] <document-path|->
#
# EXIT CODES
# ----------
#   0   success                     clean run: every slice (or the one named by --only) carries
#                                    only known-baseline findings
#   2   usage_error                 no subcommand, an unknown subcommand, a missing document
#                                    argument, or an unrecognized flag
#  10   document_invalid            the candidate document is not a JSON object, or has no
#                                    `slices` array
#  11   document_unreadable         the candidate document path does not exist (or stdin could
#                                    not be read)
#  12   only_id_unknown              `--only <id>` named an id not declared in the given document
#  20   no_closing_gate              this repository declares no `verification_scope.closing_gate`
#                                    (or it is malformed/non-string) -- a SKIPPED report, never a
#                                    green result. Reserved and distinct from 0.
#  30   new_regression_found         at least one processed slice carries at least one
#                                    new-regression finding (a finding present in its own
#                                    capture but absent from its declared base's capture, and not
#                                    reclassified as undeclared-dependency below)
#  31   undeclared_dependency_only   no slice has a new-regression finding, but at least one
#                                    slice's only non-baseline findings were reclassified as
#                                    [UNDECLARED-DEPENDENCY] -- a DIFFERENT operator action (amend
#                                    the series document's `depends_on`) than code 30's (fix the
#                                    code), so the two outcomes never share a code
#
# THREE-WAY CLASSIFICATION
# -------------------------
# For each processed slice: `deploy_baseline_new_findings` against its DECLARED base's own
# capture (never a base silently widened to make the slice pass -- widening would hide exactly
# the undeclared-dependency signal this classification exists to surface) yields the candidate
# new-finding set; everything else in the slice's own capture is **known-baseline**. Each
# candidate new finding is then tested against every sibling slice OUTSIDE the slice's own base
# chain (the transitive closure of `base_slice`, falling back to `depends_on` where `base_slice`
# is empty): a finding whose identifier-shaped token matches (bash `[[ token == glob ]]`, the
# same semantics `suite-selection-map.data` and `coupled_generated_surfaces.trigger_glob` already
# use -- `*` CROSSES `/`) an out-of-chain sibling's declared `paths` glob is reclassified
# **undeclared cross-slice dependency**, naming that sibling; everything else stays a plain
# **new-regression**. A glob-match primitive is used rather than
# `deploy_baseline_unattributable_findings`'s own basename-equality one -- deliberately: a
# slice's `paths` are globs, whose basenames are not comparable by equality, so the matching
# PREDICATE differs even though the matching PROBLEM (token-to-path attribution) is the same one
# that library already solves. This classification is **reported only**: it never writes to the
# series document, never proposes or mutates a `depends_on` edit -- mirroring every other
# division-mutation seam in this command family. A future proposed-amendment mode remains
# available later as a separate, additive feature.
#
# REFUSAL CONVENTION (mirrors slice-series.sh's own)
# -----------------------------------------------------------------------------------
#   REFUSED: slice-greenness.sh: <reason>: <message>
# printed to stderr, followed by `exit <code>`. Every resolver below is called as a plain
# statement, never wrapped in "$(...)" -- exit inside a command-substitution subshell would
# only terminate that subshell, silently losing the refusal's exit code.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/verification-scope-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/verification-scope-lib.sh"
# shellcheck source=lib/deploy-baseline-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh"

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

sg_usage() {
  echo "Usage: $0 check [--only <id>] [--refresh] <document-path|->" >&2
  exit 2
}

# sg_refuse <exit_code> <reason> <message> -- the one refusal path every check below uses. Never
# call this inside "$(...)"; see the header note above.
sg_refuse() {
  local code="$1" reason="$2" message="$3"
  echo "REFUSED: slice-greenness.sh: ${reason}: ${message}" >&2
  exit "$code"
}

SG_DOC=""
# SG_CAPTURE_FINDINGS -- sha -> captured findings text, populated by sg_capture_commit and
# consumed by the classification step. Declared once, globally, associative (bash 4+; this
# codebase already requires bash 4+ elsewhere for the same reason).
declare -A SG_CAPTURE_FINDINGS=()
# SG_EXIT_NEW_REGRESSION / SG_EXIT_UNDECLARED_ONLY -- set by sg_classify_slice as it processes
# each slice; consulted once, after every slice has been classified, to pick the overall exit
# code (30 if any new-regression exists anywhere, else 31 if any undeclared-dependency-only
# exists anywhere, else 0). Plain integers, not per-slice, since the exit code is a whole-run
# verdict.
SG_EXIT_NEW_REGRESSION=0
SG_EXIT_UNDECLARED_ONLY=0

# sg_load_document <path|-> -- sets SG_DOC to the document's raw JSON text, or refuses. Accepts
# the same series-document shape slice-series.sh produces; the only hard requirement here is a
# `slices` array (this script needs no target/work_ref/bar/not_landing to classify findings).
sg_load_document() {
  local path="$1"
  if [ "$path" = "-" ]; then
    SG_DOC="$(cat)"
  else
    if [ ! -f "$path" ]; then
      sg_refuse 11 document_unreadable "no such file: ${path}"
    fi
    SG_DOC="$(cat "$path")"
  fi
  if ! printf '%s' "$SG_DOC" | jq -e 'type == "object"' >/dev/null 2>&1; then
    sg_refuse 10 document_invalid "candidate document is not a JSON object"
  fi
  if ! printf '%s' "$SG_DOC" | jq -e '(.slices // null) | type == "array"' >/dev/null 2>&1; then
    sg_refuse 10 document_invalid "candidate document has no 'slices' array"
  fi
}

# sg_print_skipped_report <declared_point> -- the explicit, named, NEVER-A-GREEN skipped report.
# See the header's "THE SKIPPED-NO-COMMAND REPORT" section for the full rationale.
sg_print_skipped_report() {
  cat <<EOF
SLICE-GREENNESS: skipped -- no verification_scope.closing_gate declared
  declaration point: ${PROJECT_ROOT}/.claude-extensions.json ('.verification_scope.closing_gate')
  No per-slice greenness verdict was produced for this series. THIS IS NOT A GREEN RESULT: it
  means this repository has not declared a command this facility can run to check a slice, not
  that every slice is clean. Declare 'verification_scope.closing_gate' to enable this check.
EOF
}

# SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC: default 900 (15 minutes), env-overridable. Derivation:
# the record motivating this facility clocked a representative project test-suite reference
# capture at 2m08s under a 900s timeout; 15 minutes leaves roughly 7x headroom for a heavier
# declared command while still keeping a single capture's worst case bounded and known. A
# runaway declared command surfaces as a loud, named [SLICE-GREENNESS-TIMEOUT] finding instead
# of unbounded wall clock or a false green -- modelled on orchestrate-batch-gate.sh's own
# BATCH_GATE_BATTERY_TIMEOUT_SEC / [CLOSE-BATTERY-TIMEOUT] pair.
SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC="${SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC:-900}"

# SG_SCRATCH_REGISTRY -- a plain FILE (never an in-memory array) listing every scratch parent
# directory (each holding exactly one ephemeral worktree) created during this invocation, one
# per line, torn down by sg_cleanup_worktrees on every exit path via a single EXIT trap
# registered once below. A file, not a bash array, because sg_run_capture_in_worktree is always
# invoked through a `$(...)` command substitution (sg_capture_commit's own `findings=$(...)`),
# which bash always runs in a SUBSHELL -- an array append there would never be visible back in
# this (the main) shell, silently defeating the trap's own bookkeeping. Appending a line to a
# file, by contrast, is a real filesystem write visible everywhere. Each entry is also cleaned
# inline as soon as its own capture finishes (belt-and-suspenders); this registry exists for the
# refusal/interrupt paths that never reach that point.
SG_SCRATCH_REGISTRY="$(mktemp)"

sg_cleanup_worktrees() {
  local parent
  if [ -f "$SG_SCRATCH_REGISTRY" ]; then
    while IFS= read -r parent; do
      [ -n "$parent" ] || continue
      if [ -d "${parent}/wt" ]; then
        git worktree remove --force "${parent}/wt" >/dev/null 2>&1
      fi
      rm -rf "$parent" 2>/dev/null
    done < "$SG_SCRATCH_REGISTRY"
    rm -f "$SG_SCRATCH_REGISTRY" 2>/dev/null
  fi
  git worktree prune >/dev/null 2>&1
}
trap sg_cleanup_worktrees EXIT

# sg_cache_path <series_id> <sha> -- echoes the durable cache file path for one distinct commit.
# specs/.orchestration/ is already gitignored (directory-class coverage via
# scripts/lib/runtime-file-patterns.sh, confirmed at this facility's own plan-authoring time via
# `git check-ignore`) -- no new runtime-file-pattern class member is needed here.
sg_cache_path() {
  local series_id="$1" sha="$2"
  printf '%s/specs/.orchestration/slices/%s/greenness/%s.findings\n' "$PROJECT_ROOT" "$series_id" "$sha"
}

# sg_run_capture_in_worktree <sha> <command> -- materializes <sha> into a fresh, detached
# ephemeral worktree (never the primary working tree, never HEAD, never the shared index) under
# a `mktemp -d` scratch parent outside the repository tree, runs <command> there via Phase 1's
# deploy_baseline_command_snapshot (sourced fresh inside a `timeout`-bounded child shell, since
# the bound must wrap the declared command's own execution, not just this function's bash-level
# bookkeeping), and tears the worktree down immediately on return. On a bound timeout (rc 124),
# synthesizes one identifier-free `[SLICE-GREENNESS-TIMEOUT]` finding naming the bound, modelled
# on orchestrate-batch-gate.sh's own `[CLOSE-BATTERY-TIMEOUT]` pattern -- never unbounded wall
# clock, never a false green.
sg_run_capture_in_worktree() {
  local sha="$1" cmd="$2"
  local parent wt
  parent="$(mktemp -d)"
  wt="${parent}/wt"
  printf '%s\n' "$parent" >> "$SG_SCRATCH_REGISTRY"

  if ! git worktree add --detach "$wt" "$sha" >/dev/null 2>&1; then
    echo "FINDING gate0 [CLOSING-GATE-UNUSABLE] could not materialize an ephemeral worktree for commit ${sha}"
    rm -rf "$parent" 2>/dev/null
    return 0
  fi

  local rc=0
  local out
  # shellcheck disable=SC2016  # the single-quoted bash -c body is deliberate: it must NOT
  # expand $1/$2/$3 in THIS (outer) shell's quoting context -- they are the CHILD shell's own
  # positional parameters, substituted only after bash -c starts the child. Mirrors
  # orchestrate-batch-gate.sh's own _bgbs_out disable for the identical shape.
  out="$(timeout "$SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC" bash -c '
    source "$1"
    deploy_baseline_command_snapshot "$2" "$3"
  ' _ "${SCRIPT_DIR}/lib/deploy-baseline-lib.sh" "$cmd" "$wt" 2>/dev/null)" || rc=$?

  git worktree remove --force "$wt" >/dev/null 2>&1
  rm -rf "$parent" 2>/dev/null

  if [ "$rc" -eq 124 ]; then
    echo "FINDING gate0 [SLICE-GREENNESS-TIMEOUT] capture for commit ${sha} exceeded SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC=${SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC}s and was terminated"
  else
    printf '%s\n' "$out"
  fi
  return 0
}

# sg_capture_commit <sha> <command> <series_id> <refresh> -- the memoized capture: consults the
# durable, commit-sha-keyed cache first (unless <refresh> is "true"), treating a cache entry
# recording a DIFFERENT command string as a miss rather than a hit (a sha pins the tree exactly,
# but not the declared command itself -- see sg_cache_path's header note and this file's own
# "MEMOIZATION MODEL" section). On a miss, captures via sg_run_capture_in_worktree and writes the
# cache. Always prints one "SLICE-GREENNESS: capture ..." summary line to stdout (so the
# memoization is visible to an operator, never implicit), then the findings themselves,
# `sort -u`'d, one per line.
sg_capture_commit() {
  local sha="$1" cmd="$2" series_id="$3" refresh="$4"
  local cache_file cached="no" findings=""
  cache_file="$(sg_cache_path "$series_id" "$sha")"

  if [ "$refresh" != "true" ] && [ -f "$cache_file" ]; then
    local cached_cmd
    cached_cmd="$(jq -r '.command // ""' "$cache_file" 2>/dev/null)"
    if [ "$cached_cmd" = "$cmd" ]; then
      findings="$(jq -r '(.findings // [])[]?' "$cache_file" 2>/dev/null)"
      cached="yes"
    fi
  fi

  if [ "$cached" = "no" ]; then
    findings="$(sg_run_capture_in_worktree "$sha" "$cmd")"
    findings="$(printf '%s\n' "$findings" | sort -u)"
    mkdir -p "$(dirname "$cache_file")" 2>/dev/null
    local findings_json
    findings_json="$(printf '%s\n' "$findings" | jq -R -s 'split("\n") | map(select(length > 0))' 2>/dev/null)"
    [ -n "$findings_json" ] || findings_json='[]'
    jq -n --arg command "$cmd" --argjson findings "$findings_json" \
      '{command: $command, findings: $findings}' > "$cache_file" 2>/dev/null
  fi

  local count=0
  [ -n "$findings" ] && count="$(printf '%s\n' "$findings" | grep -c '^FINDING ' || true)"
  echo "SLICE-GREENNESS: capture sha=${sha} cached=${cached} findings=${count}"
  # shellcheck disable=SC2034  # consumed by the three-way classification step added in the
  # next phase of this facility's own build-out (deploy_baseline_new_findings reads this map by
  # sha); this phase's own contract ends at capture and memoization.
  SG_CAPTURE_FINDINGS["$sha"]="$findings"
  return 0
}

# sg_next_hops <id> -- prints the next base-chain hop(s) for <id>: its own `base_slice` when
# non-empty, else every entry of its `depends_on` array (one per line, null-delimited to be
# `mapfile -d ''`-safe against an id containing no NUL, which no JSON string id ever does).
sg_next_hops() {
  local id="$1" base_slice
  base_slice="$(printf '%s' "$SG_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .base_slice // ""')"
  if [ -n "$base_slice" ]; then
    printf '%s\000' "$base_slice"
  else
    printf '%s' "$SG_DOC" | jq -j --arg id "$id" '(.slices[] | select(.id == $id) | .depends_on // [])[] | . + "\u0000"'
  fi
}

# sg_base_chain <start_id> -- prints one sibling id per line: the transitive closure of
# <start_id>'s own base_slice chain (falling back to depends_on at any node whose base_slice is
# empty), bounded by a visited set so a malformed/cyclic document cannot loop. Never includes
# <start_id> itself. See this file's header's "THREE-WAY CLASSIFICATION" section.
sg_base_chain() {
  local start_id="$1"
  declare -A visited=()
  local -a queue=()
  mapfile -d '' -t queue < <(sg_next_hops "$start_id")
  local id
  while [ "${#queue[@]}" -gt 0 ]; do
    id="${queue[0]}"
    queue=("${queue[@]:1}")
    [ -n "$id" ] || continue
    [ "$id" = "$start_id" ] && continue
    [ -n "${visited[$id]:-}" ] && continue
    visited["$id"]=1
    local -a next_hops=()
    mapfile -d '' -t next_hops < <(sg_next_hops "$id")
    queue+=("${next_hops[@]}")
  done
  local k
  for k in "${!visited[@]}"; do
    printf '%s\n' "$k"
  done
  return 0
}

# sg_sibling_paths <id> -- prints each declared `paths` glob of slice <id>, one per line.
sg_sibling_paths() {
  local id="$1"
  printf '%s' "$SG_DOC" | jq -r --arg id "$id" '(.slices[] | select(.id == $id) | .paths // [])[]?'
}

# sg_line_has_identifier <finding_line> -- returns 0 iff the line carries at least one
# identifier-shaped token (a token containing `/`, or ending in a known source suffix), the same
# token-shape recognition `_deploy_baseline_partition_findings` already uses. An identifier-free
# line is never reclassified below, on absence of evidence -- stays a plain new-regression.
sg_line_has_identifier() {
  local line="$1" word token
  for word in $line; do
    token="$(printf '%s' "$word" | sed -e 's/^[][(),:;]*//' -e 's/[][(),:;]*$//' -e 's/\.$//')"
    case "$token" in
      */*|*.sh|*.md|*.lua|*.json) return 0 ;;
    esac
  done
  return 1
}

# sg_finding_matches_sibling_paths <finding_line> <sibling_id> -- returns 0 (match) iff any
# identifier-shaped token in <finding_line> matches (bash `[[ token == glob ]]`, `*` CROSSES
# `/`) any declared `paths` glob of <sibling_id>.
sg_finding_matches_sibling_paths() {
  local line="$1" sibling_id="$2" word token glob
  local -a globs=()
  mapfile -t globs < <(sg_sibling_paths "$sibling_id")
  [ "${#globs[@]}" -gt 0 ] || return 1
  for word in $line; do
    token="$(printf '%s' "$word" | sed -e 's/^[][(),:;]*//' -e 's/[][(),:;]*$//' -e 's/\.$//')"
    case "$token" in
      */*|*.sh|*.md|*.lua|*.json)
        for glob in "${globs[@]}"; do
          # shellcheck disable=SC2254  # deliberate glob (not literal) match against $token
          case "$token" in
            $glob) return 0 ;;
          esac
        done
        ;;
    esac
  done
  return 1
}

# sg_classify_slice <id> -- the three-way classification for one already-captured slice: prints
# its report line (`id base=<id|target> baseline=N new=N undeclared=N`) followed by the full
# text of each new and undeclared-dependency finding, and updates SG_EXIT_NEW_REGRESSION /
# SG_EXIT_UNDECLARED_ONLY. A slice reported `unbuilt` by the capture phase above is silently
# skipped here (already reported there; never double-reported).
sg_classify_slice() {
  local id="$1"
  local own_commit base_commit base_slice base_label
  own_commit="$(printf '%s' "$SG_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .commit // ""')"
  [ -n "$own_commit" ] || return 0
  base_commit="$(printf '%s' "$SG_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .base_commit // ""')"
  base_slice="$(printf '%s' "$SG_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .base_slice // ""')"
  base_label="${base_slice:-target}"

  local own_findings="" base_findings="" own_total=0
  own_findings="${SG_CAPTURE_FINDINGS["$own_commit"]:-}"
  # Guarded, not a bare `${SG_CAPTURE_FINDINGS["$base_commit"]}`: an empty base_commit (a slice
  # with no resolvable base at all) is a valid, if degenerate, document shape, but bash prints a
  # loud (harmless, rc-0) "bad array subscript" warning for an EMPTY-STRING associative-array
  # subscript specifically -- guarding the access avoids that noise rather than suppressing it.
  if [ -n "$base_commit" ]; then
    base_findings="${SG_CAPTURE_FINDINGS["$base_commit"]:-}"
  fi
  [ -n "$own_findings" ] && own_total="$(printf '%s\n' "$own_findings" | grep -c '^FINDING ' || true)"

  local candidate_new
  candidate_new="$(deploy_baseline_new_findings "$base_findings" "$own_findings")"

  local -a chain=()
  mapfile -t chain < <(sg_base_chain "$id")
  local -a all_ids=()
  mapfile -d '' -t all_ids < <(printf '%s' "$SG_DOC" | jq -j '.slices[].id | . + "\u0000"')
  local -a out_of_chain=()
  local cand in_chain sib
  for cand in "${all_ids[@]}"; do
    [ -n "$cand" ] || continue
    [ "$cand" = "$id" ] && continue
    in_chain="no"
    for sib in "${chain[@]}"; do
      [ "$cand" = "$sib" ] && { in_chain="yes"; break; }
    done
    [ "$in_chain" = "no" ] && out_of_chain+=("$cand")
  done

  local new_count=0 undeclared_count=0
  local -a new_lines=() undeclared_lines=()
  local line matched sib2
  if [ -n "$candidate_new" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      matched=""
      if sg_line_has_identifier "$line"; then
        for sib2 in "${out_of_chain[@]}"; do
          if sg_finding_matches_sibling_paths "$line" "$sib2"; then
            matched="$sib2"
            break
          fi
        done
      fi
      if [ -n "$matched" ]; then
        undeclared_count=$((undeclared_count + 1))
        undeclared_lines+=("${line}  [UNDECLARED-DEPENDENCY: matches declared paths of sibling slice '${matched}']")
      else
        new_count=$((new_count + 1))
        new_lines+=("$line")
      fi
    done <<< "$candidate_new"
  fi

  local baseline_count=$((own_total - new_count - undeclared_count))
  [ "$baseline_count" -lt 0 ] && baseline_count=0

  echo "SLICE-GREENNESS: ${id} base=${base_label} baseline=${baseline_count} new=${new_count} undeclared=${undeclared_count}"
  local nl
  for nl in "${new_lines[@]}"; do
    echo "  ${nl}"
  done
  for nl in "${undeclared_lines[@]}"; do
    echo "  ${nl}"
  done

  [ "$new_count" -gt 0 ] && SG_EXIT_NEW_REGRESSION=1
  [ "$undeclared_count" -gt 0 ] && SG_EXIT_UNDECLARED_ONLY=1
  return 0
}

# sg_cmd_check <document-path|-> <only_id> <refresh> -- the one implemented subcommand.
sg_cmd_check() {
  local doc_path="$1" only_id="$2" refresh="$3"
  sg_load_document "$doc_path"

  if [ -n "$only_id" ]; then
    if ! printf '%s' "$SG_DOC" | jq -e --arg id "$only_id" 'any(.slices[]?; .id == $id)' >/dev/null 2>&1; then
      sg_refuse 12 only_id_unknown "slice id '${only_id}' is not declared in the given document"
    fi
  fi

  local closing_gate_cmd
  closing_gate_cmd="$(verification_scope_closing_gate "$PROJECT_ROOT")"
  if [ -z "$closing_gate_cmd" ]; then
    sg_print_skipped_report
    exit 20
  fi

  local series_id
  series_id="$(printf '%s' "$SG_DOC" | jq -r '.series_id // "unknown"')"

  # Slices this invocation processes: every declared slice, or just the one --only named.
  local -a slice_ids
  if [ -n "$only_id" ]; then
    slice_ids=("$only_id")
  else
    mapfile -d '' -t slice_ids < <(printf '%s' "$SG_DOC" | jq -j '.slices[].id | . + "\u0000"')
  fi

  # Report `unbuilt` slices up front -- never a silent skip -- and collect each processed
  # slice's own `commit` (when built) and `base_commit` (when declared).
  local -a wanted_commits=()
  local sid scommit sbase
  for sid in "${slice_ids[@]}"; do
    [ -n "$sid" ] || continue
    scommit="$(printf '%s' "$SG_DOC" | jq -r --arg id "$sid" '.slices[] | select(.id == $id) | .commit // ""')"
    sbase="$(printf '%s' "$SG_DOC" | jq -r --arg id "$sid" '.slices[] | select(.id == $id) | .base_commit // ""')"
    if [ -z "$scommit" ]; then
      echo "SLICE-GREENNESS: slice ${sid} unbuilt (no commit recorded) -- no capture, no verdict"
    else
      wanted_commits+=("$scommit")
    fi
    [ -n "$sbase" ] && wanted_commits+=("$sbase")
  done

  # Distinct-commit enumeration: de-duplicated, stable (sha-sorted) order -- the union of every
  # processed slice's own built commit and base_commit. See this file's header's "MEMOIZATION
  # MODEL" section for why this is captured once per distinct commit, never once globally and
  # never once per slice.
  local -a distinct_commits=()
  if [ "${#wanted_commits[@]}" -gt 0 ]; then
    mapfile -t distinct_commits < <(printf '%s\n' "${wanted_commits[@]}" | sort -u)
  fi

  local sha
  for sha in "${distinct_commits[@]}"; do
    [ -n "$sha" ] || continue
    sg_capture_commit "$sha" "$closing_gate_cmd" "$series_id" "$refresh"
  done

  # Three-way classification: one pass per processed slice, against its own just-captured
  # findings and its declared base's. See this file's header's "THREE-WAY CLASSIFICATION"
  # section for the full contract; never writes to SG_DOC or any document on disk.
  for sid in "${slice_ids[@]}"; do
    [ -n "$sid" ] || continue
    sg_classify_slice "$sid"
  done

  if [ "$SG_EXIT_NEW_REGRESSION" -eq 1 ]; then
    exit 30
  elif [ "$SG_EXIT_UNDECLARED_ONLY" -eq 1 ]; then
    exit 31
  fi
  return 0
}

sg_main() {
  local sub="${1:-}"
  case "$sub" in
    check)
      shift
      local only_id="" refresh="false"
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --only)
            shift
            [ "$#" -ge 1 ] || sg_usage
            only_id="$1"
            shift
            ;;
          --refresh)
            refresh="true"
            shift
            ;;
          --)
            shift
            break
            ;;
          -)
            # The stdin-document marker, never an option -- must not fall into the -?*
            # unrecognized-flag catch-all below.
            break
            ;;
          -?*)
            sg_usage
            ;;
          *)
            break
            ;;
        esac
      done
      [ "$#" -ge 1 ] || sg_usage
      sg_cmd_check "$1" "$only_id" "$refresh"
      ;;
    "")
      sg_refuse 2 usage_error "no subcommand given; expected: check"
      ;;
    *)
      sg_refuse 2 usage_error "unknown subcommand '${sub}'; expected: check"
      ;;
  esac
}

sg_main "$@"
