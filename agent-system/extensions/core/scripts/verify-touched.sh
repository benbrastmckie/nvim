#!/usr/bin/env bash
# verify-touched.sh - The single entry point "narrow" means: turns a touched-path set into a
# correct, parallel, timed, narrowed run-all.sh pass, with a verdict that can never be mistaken
# for a full-battery pass. Wraps (and adds no competing implementation of) three libraries this
# record built: scripts/lib/suite-resolver-lib.sh (the declarable resolver interface, default
# backend `suite_selection_select` unchanged), scripts/lib/unmapped-fallback-lib.sh (the
# classified NO-SUITE-BY-CLASS / OWED-NOT-PAID fallback replacing the old `__FULL_SWEEP__`
# collapse on any unmapped path), and scripts/lib/verification-scope-lib.sh (the repo-declared
# tree-root / project-suite-root / resolver-backend topology).
#
# Usage:
#   verify-touched.sh [OPTIONS] [PATH...]
#
#   --base REF             Base ref for the committed half of touched-path derivation (see
#                           "TOUCHED-PATH DERIVATION" below). Default: this repository's own
#                           determined default branch (origin/HEAD, then init.defaultBranch),
#                           falling back to HEAD (degrading to working-tree-only derivation) when
#                           neither resolves.
#   --tree-root DIR[,DIR...] / --root-set DIR[,DIR...]
#                           One or more tree roots (repo-root-relative or absolute) to run the
#                           resolved battery against -- the "a consumer repository may run a
#                           copied tree under several deploy roots" case. Both flags are the
#                           SAME parameter (a root SET is just a comma-separated root list);
#                           --root-set is accepted only so the plan's own "tree root and root
#                           set" wording has a literal flag to point at, not a second mechanism.
#                           Default: this repository's own declared `verification_scope.tree_roots`
#                           (or the single root `.` when undeclared).
#   --task-dir DIR          Task directory an OWED classification's durable record is written
#                           under (<DIR>/records/full-sweep-owed.jsonl). Optional: when absent,
#                           an OWED path is still reported but no record is written (a named
#                           warning says so) -- an ad hoc, non-task-scoped invocation is not
#                           blocked over having nowhere durable to write.
#   --session SID           Forwarded into an owed record's own `session_id` field. Optional.
#   --dispatch-seq N        Forwarded into an owed record's own `dispatch_seq` field. Optional.
#   --timings FILE          Where the main resolved run-all.sh pass's --timings output lands.
#                           Default: a fresh `mktemp` path, ALWAYS printed regardless of whether
#                           --timings was given. Diagnostic only -- see "TIMINGS" below.
#   --jobs N|auto           Forwarded to every run-all.sh invocation this script makes. Default:
#                           auto.
#   --class-census          REPORT-ONLY: print scripts/lib/unmapped-fallback-lib.sh's
#                           `unmapped_fallback_class_census` for this repository -- every path
#                           class it actually carries (from its own open owed rows AND its working
#                           tree), each class's open-owed-row count, and what
#                           suite-selection-noclass.data declares for a representative path of it --
#                           then exit 0 WITHOUT running any suite, lint, or project gate, and
#                           without writing or discharging any owed record. This is the surface
#                           that makes the declared class set repository-driven rather than
#                           hard-coded from one measurement: a consumer repository carrying
#                           classes this one does not (.typ, .tsv, .yml, .txt) reports them here.
#   --full-sweep            Opt-in STRICT MODE: skip resolution and classification entirely and
#                           run the complete, unnarrowed battery at every declared root instead --
#                           today's pre-this-record behaviour, for a caller that genuinely wants
#                           it. Still prints its own distinct, explicit verdict string.
#   -h, --help              Show this help and exit 0.
#
#   PATH...                 Explicit touched paths, overriding the default derivation entirely.
#
# TOUCHED-PATH DERIVATION (default, no PATH arguments given)
# ------------------------------------------------------------
# The union of two sets, sorted and de-duplicated:
#   1. "Working tree": every uncommitted change against HEAD (`git diff --name-only HEAD`, which
#      covers staged AND unstaged together) plus every untracked-but-not-ignored file
#      (`git ls-files --others --exclude-standard`).
#   2. "Staged diff against a named base": every path that differs between
#      `git merge-base <base> HEAD` and HEAD -- i.e. everything this branch has committed since
#      diverging from <base>, independent of what is or is not currently dirty.
# This is deliberately the union, not either alone: a fully-clean branch with committed-but-not-
# yet-merged work must still be covered (set 2), and uncommitted work-in-progress must still be
# covered (set 1) even before it is committed.
#
# PREFLIGHT (modeled on verify-deploy.sh's gate0: runs BEFORE any resolution, sits structurally
# outside the selection it validates, and so can never itself be deselected by that selection)
# ------------------------------------------------------------------------------------------------
# Refuses (named FINDING, exit 2, no suite runs) when, under `--full-sweep`'s absence:
#   - scripts/tests/suite-selection-map.data or suite-selection-noclass.data contains a
#     malformed row (not exactly 3 TAB-separated fields);
#   - any suite/lint basename either data file names does not exist on disk at either of the two
#     canonical suite locations (tests/test-*.sh or flat test-*.sh) relative to this script's own
#     tree;
#   - the declared OWED fallback set (`suite_selection_by_cost_class "$UNMAPPED_FALLBACK_COST_CLASS"`)
#     is empty -- an owed path with nothing to run against it now would be silently worse than
#     today's full-sweep collapse;
#   - a declared resolver backend (`verification_scope.resolver.command`) fails
#     `suite_resolver_conformance_check`.
#
# DUAL-MODE, PER-ROOT run-all.sh RESOLUTION
# -------------------------------------------
# Suite NAMES are resolved exactly ONCE, against THIS script's own co-located tree (multiple
# declared tree_roots are, by the "copied tree under several deploy roots" scenario this
# mechanism serves, identical copies of the same suite corpus -- resolving once and reusing the
# same --only list at every root is correct, not a shortcut). Running WHERE each resolved list
# actually executes is dual-mode and per-root: for each declared root, try
# "<root>/.claude/scripts/tests/run-all.sh" (the deployed mirror) first, then
# "<root>/agent-system/extensions/core/scripts/tests/run-all.sh" (the source-store copy) second;
# a root resolving neither is skipped with a named, loud Note (never silently treated as a pass).
#
# PROJECT GATES
# -------------
# A consumer repository's own declared `verification_scope.project_gates` entries (see
# scripts/lib/verification-scope-lib.sh's reader (f)) are classified AHEAD of the OWED fallback,
# never per-root and never per-path: each declared gate whose `input_corpus` covers at least one
# otherwise-unresolved touched path is invoked EXACTLY ONCE for that gate (not once per matching
# path), from this script's own invocation root -- honoring `accepts_paths` by appending the
# matched paths as trailing CLI arguments when `true`, or invoking with none when `false`. A
# matched path is removed from the OWED-bound set and reported under the `PROJECT-GATE`
# disposition (see "VERDICT STRINGS" below) instead. A non-zero exit from a declared gate folds
# into the same `overall_rc` a genuine suite failure would.
#
# TIMINGS
# -------
# Every scoped run-all.sh invocation's --timings output is diagnostic-only. It is NOT an input to
# scripts/tests/suite-cost-hints.txt, whose regeneration authority stays exclusively with
# `measure-gate-costs.sh --regen-hints` -- that script's own idle-guard and multi-run averaging
# cannot be satisfied by a scoped, single-sample, ambient-load run, so wiring this output in
# would silently corrupt the hints file's own measurement discipline. Do not "helpfully" change
# this.
#
# VERDICT STRINGS -- three, pairwise byte-distinct, and each distinct from both of the two
# pre-existing pass strings: plain run-all.sh's "all discovered suites passed", and
# verify-deploy.sh's --gate8-touched narrowed "... (narrowed by --gate8-touched -- NOT a
# full-battery pass)") -- see the final verdict block near the end of this file for the exact
# text; a subset pass is never rendered as a full pass, in output or in any record.
#   1. PASS (exit 0): "touched-path run complete -- ..." -- at least one real covering suite,
#      NO-SUITE-BY-CLASS lint, or project gate ran (or there was nothing to verify at all). The
#      composition report also carries the NO-GATE-BY-CLASS count (disposition (e)); like
#      COVERED-BY-GATE it is a classification, never a verdict of its own.
#   2. FAILURE (exit 1): "touched-path run reported a failure -- ..." -- a genuine suite or
#      project-gate command exited non-zero. Every run-all.sh invocation in this script passes
#      --fail-on-new, so a suite failure already documented in tests/known-failures.txt as
#      EXPECTED does not by itself produce this verdict; only a failure run-all.sh classifies as
#      NEW (or a failing project-gate command) does.
#   3. ZERO-COVERAGE REFUSAL (exit 3, `FINDING`-prefixed, per the convention this script's own
#      preflight already uses): zero real covering suites were selected, zero project gates ran,
#      and at least one touched path is OWED. A touched set composed ENTIRELY of COVERED-BY-GATE
#      and/or NO-GATE-BY-CLASS paths has zero owed paths and so never trips this refusal -- both
#      dispositions are carved out of it for the same reason: neither is an unpaid debt -- the exact selection a plain exit 0 would make
#      indistinguishable from verdict 1 above. Never reached when a genuine failure (verdict 2)
#      already applies, and never reached under `--full-sweep` (which exits via its own branch
#      before resolution/classification ever run). The `PROJECT-GATE` disposition itself is not a
#      distinct verdict string -- a matched path is folded into verdict 1's composition report
#      (gate count alongside suite/owed/no-suite-by-class counts) and its gate's exit code folds
#      into the same `overall_rc` a suite failure would, so a failing gate surfaces as verdict 2.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

for _vt_lib in verification-scope-lib.sh suite-selection-lib.sh suite-resolver-lib.sh unmapped-fallback-lib.sh; do
  if [ -f "${SCRIPT_DIR}/lib/${_vt_lib}" ]; then
    # shellcheck disable=SC1090
    . "${SCRIPT_DIR}/lib/${_vt_lib}"
  else
    echo "ERROR: verify-touched.sh: required library not found: ${SCRIPT_DIR}/lib/${_vt_lib}" >&2
    exit 2
  fi
done
unset _vt_lib

usage() {
  sed -n '2,56p' "$0" | sed 's/^# \{0,1\}//'
}

BASE_REF=""
TREE_ROOTS_ARG=""
TASK_DIR=""
SESSION_ID=""
DISPATCH_SEQ=""
TIMINGS_FILE=""
JOBS="auto"
FULL_SWEEP=false
CLASS_CENSUS=false
EXPLICIT_PATHS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --base)
      [ $# -ge 2 ] || { echo "ERROR: --base requires REF" >&2; exit 2; }
      BASE_REF="$2"; shift 2 ;;
    --tree-root|--root-set)
      [ $# -ge 2 ] || { echo "ERROR: $1 requires DIR[,DIR...]" >&2; exit 2; }
      TREE_ROOTS_ARG="$2"; shift 2 ;;
    --task-dir)
      [ $# -ge 2 ] || { echo "ERROR: --task-dir requires DIR" >&2; exit 2; }
      TASK_DIR="$2"; shift 2 ;;
    --session)
      [ $# -ge 2 ] || { echo "ERROR: --session requires SID" >&2; exit 2; }
      SESSION_ID="$2"; shift 2 ;;
    --dispatch-seq)
      [ $# -ge 2 ] || { echo "ERROR: --dispatch-seq requires N" >&2; exit 2; }
      DISPATCH_SEQ="$2"; shift 2 ;;
    --timings)
      [ $# -ge 2 ] || { echo "ERROR: --timings requires FILE" >&2; exit 2; }
      TIMINGS_FILE="$2"; shift 2 ;;
    --jobs)
      [ $# -ge 2 ] || { echo "ERROR: --jobs requires N or 'auto'" >&2; exit 2; }
      JOBS="$2"; shift 2 ;;
    --full-sweep) FULL_SWEEP=true; shift ;;
    --class-census) CLASS_CENSUS=true; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do EXPLICIT_PATHS+=("$1"); shift; done ;;
    -*)
      echo "ERROR: verify-touched.sh: unknown flag: $1" >&2
      exit 2
      ;;
    *) EXPLICIT_PATHS+=("$1"); shift ;;
  esac
done

# ─── --class-census: REPORT-ONLY, strictly before any resolution, any suite, any gate, and any
# owed-record write (see the header entry for this flag). Placed ahead of even the timings-file
# mktemp below, because a mode that runs no suite has no timings to report and should leave no
# temp file behind. Exits 0 unconditionally: a census is a report about declarations, never a
# verdict about this tree's verification state, so it must never be mistakable for a pass.
# ────────────────────────────────────────────────────────────────────────────────────────────────
if [ "$CLASS_CENSUS" = "true" ]; then
  _vt_cc_root="$(pwd)"
  echo "verify-touched.sh --class-census: path classes this repository actually carries (report-only; NO suite, lint, or project gate runs, and no owed record is written or discharged)."
  echo ""
  printf '%-24s %12s  %s\n' "CLASS" "OPEN_OWED" "NOCLASS DECLARATION"
  _vt_cc_undeclared_with_debt=0
  while IFS=$'\t' read -r _vt_cc_class _vt_cc_count _vt_cc_disp; do
    [ -n "$_vt_cc_class" ] || continue
    printf '%-24s %12s  %s\n' "$_vt_cc_class" "$_vt_cc_count" "$_vt_cc_disp"
    if [ "$_vt_cc_count" -gt 0 ] && [ "$_vt_cc_disp" = "UNDECLARED" ]; then
      _vt_cc_undeclared_with_debt=$((_vt_cc_undeclared_with_debt + 1))
    fi
  done < <(unmapped_fallback_class_census "$_vt_cc_root")

  # FULL-PIPELINE PROBE -- the part unmapped_fallback_class_census itself cannot speak for (see
  # that function's "DELIBERATELY NOT 'OWED'" note). For every path still carrying an OPEN owed
  # row in this repository's own active task directories, run the REAL resolver and report its
  # end-to-end disposition. A class reported UNDECLARED above whose paths nonetheless resolve via
  # an upstream stratum (basename pairing, the grep stratum, or an explicit map row) is NOT a
  # coverage gap; only a path that reaches UNRESOLVED here genuinely needs a class declaration.
  echo ""
  echo "verify-touched.sh --class-census: full-pipeline probe over every OPEN owed row's own path"
  declare -a _vt_cc_open_paths=()
  if command -v jq >/dev/null 2>&1; then
    while IFS= read -r _vt_cc_p; do
      [ -n "$_vt_cc_p" ] && _vt_cc_open_paths+=("$_vt_cc_p")
    done < <(
      for _vt_cc_f in "${_vt_cc_root}"/specs/*/records/full-sweep-owed.jsonl; do
        [ -f "$_vt_cc_f" ] || continue
        jq -r 'select(.discharged_ts == null) | .path // empty' "$_vt_cc_f" 2>/dev/null
      done | sort -u
    )
  fi
  if [ "${#_vt_cc_open_paths[@]}" -eq 0 ]; then
    echo "  (no open owed rows under specs/*/records/full-sweep-owed.jsonl -- nothing to probe)"
  else
    declare -a _vt_cc_still_unresolved=()
    while IFS= read -r _vt_cc_line; do
      case "$_vt_cc_line" in
        "UNRESOLVED "*) _vt_cc_still_unresolved+=("${_vt_cc_line#UNRESOLVED }") ;;
      esac
    done < <(suite_resolver_resolve "$_vt_cc_root" "${_vt_cc_open_paths[@]}")
    echo "  ${#_vt_cc_open_paths[@]} open owed path(s); ${#_vt_cc_still_unresolved[@]} still UNRESOLVED by the resolver's own strata."
    if [ "${#_vt_cc_still_unresolved[@]}" -gt 0 ]; then
      while IFS=$'\t' read -r _vt_cc_tag _vt_cc_path _vt_cc_rest; do
        [ -n "$_vt_cc_tag" ] || continue
        printf '      %-18s %s\n' "$_vt_cc_tag" "$_vt_cc_path"
      # stderr suppressed deliberately: with the unwritable no-task-dir sentinel, an OWED path's
      # own record write fails by design here. --class-census must write NO owed record, so the
      # failed-append noise is the expected shape of "wrote nothing", not an error to surface.
      done < <(unmapped_fallback_classify "/dev/null/no-task-dir" "" "" "${_vt_cc_still_unresolved[@]}" 2>/dev/null)
    fi
  fi
  echo ""
  echo "verify-touched.sh --class-census: ${_vt_cc_undeclared_with_debt} class(es) carry open owed rows with NO suite-selection-noclass.data declaration."
  exit 0
fi

[ -z "$TIMINGS_FILE" ] && TIMINGS_FILE="$(mktemp -t verify-touched-timings.XXXXXX)"
echo "verify-touched.sh: timings file (diagnostic-only; NOT an input to suite-cost-hints.txt): ${TIMINGS_FILE}"

# ─── tree_roots resolution ──────────────────────────────────────────────────────────────────────
INVOCATION_ROOT="$(pwd)"
declare -a TREE_ROOTS=()
if [ -n "$TREE_ROOTS_ARG" ]; then
  IFS=',' read -r -a TREE_ROOTS <<< "$TREE_ROOTS_ARG"
else
  while IFS= read -r _vt_r; do
    [ -n "$_vt_r" ] && TREE_ROOTS+=("$_vt_r")
  done < <(verification_scope_tree_roots "$INVOCATION_ROOT")
  unset _vt_r
fi
[ "${#TREE_ROOTS[@]}" -eq 0 ] && TREE_ROOTS=(".")

# project_suite_roots are additional roots this invocation also covers (see header "DUAL-MODE,
# PER-ROOT run-all.sh RESOLUTION" and repo-level-declarations.md's verification_scope schema).
declare -a PROJECT_SUITE_ROOTS=()
while IFS= read -r _vt_r; do
  [ -n "$_vt_r" ] && PROJECT_SUITE_ROOTS+=("$_vt_r")
done < <(verification_scope_project_suite_roots "$INVOCATION_ROOT")
unset _vt_r
declare -a ALL_ROOTS=("${TREE_ROOTS[@]}" "${PROJECT_SUITE_ROOTS[@]}")

# project_gates: a consumer repository's own declared gate scripts (see header "PROJECT GATES"
# and repo-level-declarations.md's "The verification_scope Entry Schema" section). Resolved here,
# alongside tree_roots/project_suite_roots, so it is in hand before the classification stage below
# runs. Absent/empty output (the normal, today-universal case) changes nothing downstream.
declare -a PROJECT_GATES=()
while IFS= read -r _vt_g; do
  [ -n "$_vt_g" ] && PROJECT_GATES+=("$_vt_g")
done < <(verification_scope_project_gates "$INVOCATION_ROOT")
unset _vt_g

# _vt_resolve_run_all_sh <root> -- stdout: the resolved run-all.sh path for <root> under the
# dual-mode, deployed-mirror-first / source-store-second pattern; empty (rc 1) if neither exists.
_vt_resolve_run_all_sh() {
  local _vt_root="$1"
  local -a _vt_candidates=(
    "${_vt_root}/.claude/scripts/tests/run-all.sh"
    "${_vt_root}/agent-system/extensions/core/scripts/tests/run-all.sh"
  )
  local _vt_c
  for _vt_c in "${_vt_candidates[@]}"; do
    if [ -f "$_vt_c" ]; then
      printf '%s\n' "$_vt_c"
      return 0
    fi
  done
  return 1
}

# --full-sweep: skip resolution/classification entirely.
if [ "$FULL_SWEEP" = "true" ]; then
  overall_rc=0
  for root in "${ALL_ROOTS[@]}"; do
    ra="$(_vt_resolve_run_all_sh "$root")" || {
      echo "Note: verify-touched.sh --full-sweep: neither a deployed .claude/ mirror nor an agent-system source-store tree resolves under root '${root}'; skipping this root." >&2
      continue
    }
    echo "verify-touched.sh --full-sweep: running the complete, unnarrowed battery at root '${root}' (${ra})"
    _vt_fs_tag="root"
    [ "$root" = "." ] || _vt_fs_tag="$(basename "$root" | tr -c 'A-Za-z0-9_-' '_')"
    bash "$ra" --jobs "$JOBS" --timings "${TIMINGS_FILE}.${_vt_fs_tag}.full-sweep" || overall_rc=1
  done
  echo "verify-touched.sh: --full-sweep requested -- ran the complete, unnarrowed battery at every resolved root (this IS a full-battery pass, not a touched-path narrowing)."
  exit "$overall_rc"
fi

# ─── Touched-path derivation ────────────────────────────────────────────────────────────────────
declare -a TOUCHED=()
if [ "${#EXPLICIT_PATHS[@]}" -gt 0 ]; then
  TOUCHED=("${EXPLICIT_PATHS[@]}")
else
  if [ -z "$BASE_REF" ]; then
    BASE_REF="$(git -C "$INVOCATION_ROOT" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)"
    BASE_REF="${BASE_REF#origin/}"
    if [ -z "$BASE_REF" ]; then
      BASE_REF="$(git -C "$INVOCATION_ROOT" config --get init.defaultBranch 2>/dev/null)"
    fi
    [ -z "$BASE_REF" ] && BASE_REF="HEAD"
  fi

  declare -A _vt_seen=()
  _vt_merge_base="$(git -C "$INVOCATION_ROOT" merge-base "$BASE_REF" HEAD 2>/dev/null)"
  if [ -n "$_vt_merge_base" ]; then
    while IFS= read -r _vt_p; do
      [ -n "$_vt_p" ] || continue
      [ -z "${_vt_seen[$_vt_p]:-}" ] && { TOUCHED+=("$_vt_p"); _vt_seen[$_vt_p]=1; }
    done < <(git -C "$INVOCATION_ROOT" diff --name-only "$_vt_merge_base" HEAD 2>/dev/null)
  fi
  while IFS= read -r _vt_p; do
    [ -n "$_vt_p" ] || continue
    [ -z "${_vt_seen[$_vt_p]:-}" ] && { TOUCHED+=("$_vt_p"); _vt_seen[$_vt_p]=1; }
  done < <(git -C "$INVOCATION_ROOT" diff --name-only HEAD 2>/dev/null)
  while IFS= read -r _vt_p; do
    [ -n "$_vt_p" ] || continue
    [ -z "${_vt_seen[$_vt_p]:-}" ] && { TOUCHED+=("$_vt_p"); _vt_seen[$_vt_p]=1; }
  done < <(git -C "$INVOCATION_ROOT" ls-files --others --exclude-standard 2>/dev/null)
  unset _vt_seen _vt_merge_base _vt_p
fi

if [ "${#TOUCHED[@]}" -eq 0 ]; then
  echo "verify-touched.sh: no touched paths detected (derivation against --base '${BASE_REF:-HEAD}' and the working tree both empty) -- nothing to verify."
  exit 0
fi

echo "verify-touched.sh: ${#TOUCHED[@]} touched path(s):"
printf '    %s\n' "${TOUCHED[@]}"

# ─── Preflight (strictly before resolution; see header) ────────────────────────────────────────
# Read through the SAME env-var overrides suite-resolver-lib.sh / unmapped-fallback-lib.sh
# themselves honour (SUITE_RESOLVER_MAP_DATA / UNMAPPED_FALLBACK_NOCLASS_DATA), so the preflight
# always validates the exact files resolution will actually consult -- never a second, divergent
# path computation.
MAP_DATA="${SUITE_RESOLVER_MAP_DATA:-${SCRIPT_DIR}/tests/suite-selection-map.data}"
NOCLASS_DATA="${UNMAPPED_FALLBACK_NOCLASS_DATA:-${SCRIPT_DIR}/tests/suite-selection-noclass.data}"

_vt_suite_exists() {
  local _vt_s="$1"
  [ -f "${SCRIPT_DIR}/tests/${_vt_s}" ] || [ -f "${SCRIPT_DIR}/${_vt_s}" ]
}

_vt_preflight_fail() {
  echo "FINDING preflight verify-touched.sh could not run: $1" >&2
  exit 2
}

_vt_preflight_check_data_file() {
  local _vt_file="$1"
  local _vt_col="$2"
  [ -f "$_vt_file" ] || return 0
  local _vt_lineno=0 _vt_glob _vt_names _vt_reason
  while IFS=$'\t' read -r _vt_glob _vt_names _vt_reason; do
    _vt_lineno=$((_vt_lineno + 1))
    case "$_vt_glob" in ""|"#"*) continue ;; esac
    if [ -z "${_vt_names:-}" ] || [ -z "${_vt_reason:-}" ]; then
      _vt_preflight_fail "${_vt_file} line ${_vt_lineno}: malformed row (expected 3 TAB-separated fields: path_glob, ${_vt_col}, reason)"
    fi
    # The reserved COVERED-BY-GATE sentinel is exempt from suite-existence checking when it is
    # the ENTIRE field (never a real suite/lint basename) -- applies only to the "lints" column
    # (suite-selection-noclass.data); suite-selection-map.data's "suites" column has no sentinel
    # concept. A row MIXING the sentinel with a real basename falls through to the ordinary
    # comma-split existence loop below, where the sentinel token itself fails
    # `_vt_suite_exists` and the row is refused -- never half-honoured.
    if [ "$_vt_col" = "lints" ] && [ "$_vt_names" = "${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}" ]; then
      continue
    fi
    # The reserved NO-GATE-BY-CLASS sentinel (disposition (e)) takes the SAME two rules as the
    # covered-by-gate sentinel above, for the same reasons: exempt from suite-existence checking
    # when it is the ENTIRE field, and refused when MIXED with a real basename -- a mixed row
    # falls through to the comma-split existence loop below, where the sentinel token itself fails
    # `_vt_suite_exists` and the whole row is refused rather than half-honoured.
    if [ "$_vt_col" = "lints" ] && [ "$_vt_names" = "${UNMAPPED_FALLBACK_NO_GATE_SENTINEL}" ]; then
      continue
    fi
    local -a _vt_name_arr=()
    IFS=',' read -r -a _vt_name_arr <<< "$_vt_names"
    local _vt_n
    for _vt_n in "${_vt_name_arr[@]}"; do
      [ -n "$_vt_n" ] || continue
      if ! _vt_suite_exists "$_vt_n"; then
        _vt_preflight_fail "${_vt_file} line ${_vt_lineno}: names '${_vt_n}', which does not exist at ${SCRIPT_DIR}/tests/${_vt_n} or ${SCRIPT_DIR}/${_vt_n}"
      fi
    done
  done < "$_vt_file"
  return 0
}

_vt_preflight_check_data_file "$MAP_DATA" "suites"
_vt_preflight_check_data_file "$NOCLASS_DATA" "lints"

_vt_fallback_set="$(suite_selection_by_cost_class "$(unmapped_fallback_cost_class)" 2>/dev/null)"
if [ -z "$_vt_fallback_set" ]; then
  _vt_preflight_fail "the declared OWED fallback set (suite_selection_by_cost_class '$(unmapped_fallback_cost_class)') is empty -- an owed path would have nothing to run against it now"
fi
unset _vt_fallback_set

_vt_declared_backend="$(verification_scope_resolver_command "$INVOCATION_ROOT" 2>/dev/null)"
if [ -n "$_vt_declared_backend" ]; then
  if ! suite_resolver_conformance_check "$_vt_declared_backend" "$INVOCATION_ROOT"; then
    _vt_preflight_fail "declared resolver backend '${_vt_declared_backend}' failed suite_resolver_conformance_check (see the REFUSED line above for the specific violation)"
  fi
fi
unset _vt_declared_backend

echo "verify-touched.sh: preflight passed (map/class data parse, every named suite exists, the OWED fallback set is non-empty, any declared backend conforms)."

# ─── Resolve + classify ─────────────────────────────────────────────────────────────────────────
declare -a RESOLVE_OUT=()
mapfile -t RESOLVE_OUT < <(suite_resolver_resolve "$INVOCATION_ROOT" "${TOUCHED[@]}")

declare -a RESOLVED_SUITES=()
declare -a UNRESOLVED_PATHS=()
declare -A _vt_suite_seen=()
for _vt_line in "${RESOLVE_OUT[@]:-}"; do
  case "$_vt_line" in
    "SELECT "*)
      _vt_tok="${_vt_line#SELECT }"
      if [ -z "${_vt_suite_seen[$_vt_tok]:-}" ]; then
        RESOLVED_SUITES+=("$_vt_tok")
        _vt_suite_seen[$_vt_tok]=1
      fi
      ;;
    "UNRESOLVED "*)
      UNRESOLVED_PATHS+=("${_vt_line#UNRESOLVED }")
      ;;
  esac
done
unset _vt_line _vt_tok _vt_suite_seen

# ─── project-gates classification (ahead of OWED): a touched path falling under a declared
# gate's input_corpus prefix is removed from UNRESOLVED_PATHS -- it never reaches
# unmapped_fallback_classify / OWED -- and recorded as a PROJECT-GATE <path> <gate-name> line.
# The prefix-matching loop itself now lives in verification-scope-lib.sh's
# verification_scope_classify_by_project_gates (function (g)), shared with verify-deploy.sh's
# --gate8-touched block, rather than duplicated inline here -- behavior unchanged: input_corpus
# entries are matched as repo-root-relative path PREFIXES (a prefix/substring test, not a glob);
# the first declared gate, in declaration order, that matches any of its input_corpus entries
# wins. ──────────────────────────────────────────────────────────────────────────────────────────
declare -a PROJECT_GATE_SUMMARY=()
declare -A _vt_gate_paths=()   # gate index -> newline-joined matched touched paths
if [ "${#PROJECT_GATES[@]}" -gt 0 ] && [ "${#UNRESOLVED_PATHS[@]}" -gt 0 ]; then
  declare -A _vt_matched_set=()
  declare -a _vt_classify_out=()
  mapfile -t _vt_classify_out < <(verification_scope_classify_by_project_gates "$INVOCATION_ROOT" "${UNRESOLVED_PATHS[@]}")
  for _vt_line in "${_vt_classify_out[@]:-}"; do
    [ -n "$_vt_line" ] || continue
    IFS=$'\t' read -r _vt_path _vt_gi _vt_gate_name <<< "$_vt_line"
    PROJECT_GATE_SUMMARY+=("PROJECT-GATE ${_vt_path} ${_vt_gate_name}")
    _vt_gate_paths[$_vt_gi]="${_vt_gate_paths[$_vt_gi]:-}"$'\n'"${_vt_path}"
    _vt_matched_set[$_vt_path]=1
  done
  declare -a _vt_still_unresolved=()
  for _vt_path in "${UNRESOLVED_PATHS[@]}"; do
    [ -n "${_vt_matched_set[$_vt_path]:-}" ] || _vt_still_unresolved+=("$_vt_path")
  done
  UNRESOLVED_PATHS=("${_vt_still_unresolved[@]}")
  unset _vt_still_unresolved _vt_path _vt_gi _vt_gate_name _vt_line _vt_matched_set _vt_classify_out
fi

# ─── project-gates invocation: once per matched gate (never once per path), honoring
# accepts_paths, from the invocation root. A non-zero exit folds into overall_rc, declared here
# (rather than in the "Run" section below) so a gate's own failure is never overwritten by that
# section's prior behaviour of resetting it to 0. ──────────────────────────────────────────────
overall_rc=0
PROJECT_GATE_COUNT=0
for _vt_gi in "${!_vt_gate_paths[@]}"; do
  _vt_gate_json="${PROJECT_GATES[$_vt_gi]}"
  _vt_gate_name="$(printf '%s' "$_vt_gate_json" | jq -r '.name')"
  _vt_gate_cmd="$(printf '%s' "$_vt_gate_json" | jq -r '.command')"
  _vt_gate_accepts_paths="$(printf '%s' "$_vt_gate_json" | jq -r '.accepts_paths')"
  declare -a _vt_gp=()
  while IFS= read -r _vt_p; do
    [ -n "$_vt_p" ] && _vt_gp+=("$_vt_p")
  done <<< "${_vt_gate_paths[$_vt_gi]}"
  PROJECT_GATE_COUNT=$((PROJECT_GATE_COUNT + 1))
  echo "verify-touched.sh: PROJECT-GATE '${_vt_gate_name}' matched ${#_vt_gp[@]} path(s) -- invoking: ${_vt_gate_cmd}"
  if [ "$_vt_gate_accepts_paths" = "true" ]; then
    ( cd "$INVOCATION_ROOT" && bash -c "${_vt_gate_cmd} \"\$@\"" bash "${_vt_gp[@]}" ) || overall_rc=1
  else
    ( cd "$INVOCATION_ROOT" && bash -c "$_vt_gate_cmd" ) || overall_rc=1
  fi
done
unset _vt_gi _vt_gate_json _vt_gate_name _vt_gate_cmd _vt_gate_accepts_paths _vt_gp _vt_p

declare -a NOCLASS_SUITES=()
declare -a OWED_PATHS=()
declare -a NOCLASS_LINES=()
declare -a COVERED_BY_GATE_LINES=()
declare -a NO_GATE_BY_CLASS_LINES=()
if [ "${#UNRESOLVED_PATHS[@]}" -gt 0 ]; then
  declare -a CLASSIFY_OUT=()
  mapfile -t CLASSIFY_OUT < <(unmapped_fallback_classify "${TASK_DIR:-/dev/null/no-task-dir}" "$SESSION_ID" "$DISPATCH_SEQ" "${UNRESOLVED_PATHS[@]}")
  declare -A _vt_noclass_seen=()
  for _vt_line in "${CLASSIFY_OUT[@]:-}"; do
    IFS=$'\t' read -r _vt_tag _vt_path _vt_rest <<< "$_vt_line"
    case "$_vt_tag" in
      NO-SUITE-BY-CLASS)
        NOCLASS_LINES+=("$_vt_line")
        IFS=',' read -r -a _vt_lint_arr <<< "$_vt_rest"
        for _vt_lint in "${_vt_lint_arr[@]:-}"; do
          [ -n "$_vt_lint" ] || continue
          if [ -z "${_vt_noclass_seen[$_vt_lint]:-}" ]; then
            NOCLASS_SUITES+=("$_vt_lint")
            _vt_noclass_seen[$_vt_lint]=1
          fi
        done
        ;;
      COVERED-BY-GATE)
        # Never appended to NOCLASS_SUITES or MAIN_SUITES below -- a covered-by-gate path's
        # declared gate is this phase's own and is never run here (see unmapped-fallback-lib.sh's
        # disposition (d) header).
        COVERED_BY_GATE_LINES+=("$_vt_line")
        ;;
      NO-GATE-BY-CLASS)
        # Disposition (e): no suite and no gate anywhere reads this class -- recorded as such,
        # never appended to NOCLASS_SUITES or MAIN_SUITES (there is nothing honest to run) and
        # never owed (unmapped-fallback-lib.sh writes no record for it).
        NO_GATE_BY_CLASS_LINES+=("$_vt_line")
        ;;
      OWED)
        OWED_PATHS+=("$_vt_path")
        ;;
    esac
  done
  unset _vt_line _vt_tag _vt_path _vt_rest _vt_lint_arr _vt_lint _vt_noclass_seen
fi

if [ -z "${TASK_DIR:-}" ] && [ "${#OWED_PATHS[@]}" -gt 0 ]; then
  echo "WARNING: verify-touched.sh: ${#OWED_PATHS[@]} owed path(s) with no --task-dir given -- reported below but NOT durably recorded. Pass --task-dir to write records/full-sweep-owed.jsonl." >&2
fi

# ─── Union MAIN_SUITES = resolved SELECT suites + NO-SUITE-BY-CLASS lints (a plain --only union;
# never combined with --cost-class, which intersects rather than unions with --only) ────────────
declare -a MAIN_SUITES=("${RESOLVED_SUITES[@]}" "${NOCLASS_SUITES[@]}")

echo ""
echo "verify-touched.sh: resolution summary"
if [ "${#RESOLVED_SUITES[@]}" -gt 0 ]; then
  echo "  SELECT (resolved via default/explicit-map/declared backend):"
  printf '      %s\n' "${RESOLVED_SUITES[@]}"
else
  echo "  SELECT: (none)"
fi
if [ "${#NOCLASS_LINES[@]}" -gt 0 ]; then
  echo "  NO-SUITE-BY-CLASS:"
  printf '      %s\n' "${NOCLASS_LINES[@]}"
fi
if [ "${#COVERED_BY_GATE_LINES[@]}" -gt 0 ]; then
  echo "  COVERED-BY-GATE (matched a covered-by-gate class row; the named gate is the phase's own, not run here):"
  printf '      %s\n' "${COVERED_BY_GATE_LINES[@]}"
fi
if [ "${#NO_GATE_BY_CLASS_LINES[@]}" -gt 0 ]; then
  echo "  NO-GATE-BY-CLASS (matched a no-gate-by-class row; nothing in this repository reads the class, recorded rather than owed):"
  printf '      %s\n' "${NO_GATE_BY_CLASS_LINES[@]}"
fi
if [ "${#PROJECT_GATE_SUMMARY[@]}" -gt 0 ]; then
  echo "  PROJECT-GATE (matched a declared verification_scope.project_gates entry; never reaches OWED):"
  printf '      %s\n' "${PROJECT_GATE_SUMMARY[@]}"
fi
if [ "${#OWED_PATHS[@]}" -gt 0 ]; then
  echo "  OWED (fallback set: --cost-class $(unmapped_fallback_cost_class)):"
  printf '      %s\n' "${OWED_PATHS[@]}"
  if [ -n "${TASK_DIR:-}" ]; then
    echo "  owed record: ${TASK_DIR}/records/full-sweep-owed.jsonl"
  fi
fi

# ─── Run: per declared root, dual-mode resolve run-all.sh and invoke ───────────────────────────
# overall_rc is already declared above (project-gates invocation) -- never reset to 0 here, or a
# project gate's own failure would be silently discarded.
any_root_ran=false
for root in "${ALL_ROOTS[@]}"; do
  ra="$(_vt_resolve_run_all_sh "$root")" || {
    echo "Note: verify-touched.sh: neither a deployed .claude/ mirror nor an agent-system source-store tree resolves under root '${root}'; skipping this root." >&2
    continue
  }
  any_root_ran=true
  if [ "$root" = "." ]; then
    root_tag="root"
  else
    root_tag="$(printf '%s' "$root" | tr -c 'A-Za-z0-9_-' '_')"
    [ -z "$root_tag" ] && root_tag="root"
  fi

  if [ "${#MAIN_SUITES[@]}" -gt 0 ]; then
    only_arg="$(IFS=,; echo "${MAIN_SUITES[*]}")"
    echo "verify-touched.sh: root '${root}' (${ra}) -- running ${#MAIN_SUITES[@]} selected suite(s): --only ${only_arg}"
    # Source-store-required-suite SKIP channel (tests/run-all.sh's own SOURCE_STORE_REQUIRED_BASENAMES
    # + is_source_store_required_suite/source_store_is_local): honoured here by pure delegation,
    # never a second basename list. A rostered suite named in $only_arg SKIPs inside the `$ra`
    # invocation below and increments its own SKIP_COUNT, never FAIL_COUNT -- the exit code this
    # line reads already reflects that (a run of only skips/passes exits 0), so this script needs
    # no roster-awareness of its own to "honour" it; it inherits the channel's effect for free by
    # calling the resolved run-all.sh exactly as it always has.
    bash "$ra" --only "$only_arg" --fail-on-new --jobs "$JOBS" --timings "${TIMINGS_FILE}.${root_tag}.main" || overall_rc=1
  fi

  if [ "${#OWED_PATHS[@]}" -gt 0 ]; then
    echo "verify-touched.sh: root '${root}' (${ra}) -- running the OWED fallback set: --cost-class $(unmapped_fallback_cost_class)"
    bash "$ra" --cost-class "$(unmapped_fallback_cost_class)" --fail-on-new --jobs "$JOBS" --timings "${TIMINGS_FILE}.${root_tag}.owed-fallback" || overall_rc=1
  fi
done

if [ "$any_root_ran" = "false" ]; then
  echo "FINDING verify-touched.sh could not run: no declared root resolved either a deployed .claude/ mirror or an agent-system source-store tree." >&2
  exit 2
fi

# ─── Zero-coverage refusal (see header "VERDICT STRINGS"): a run that resolved zero real
# covering suites, ran zero project gates, and still has at least one owed path is exactly the
# selection a plain overall_rc==0 would render indistinguishable from a real pass -- the silent-
# pass defect this stage closes. Gated on overall_rc still being 0 here: a GENUINE suite or gate
# failure is already non-zero and already reported by the ordinary failure verdict below, so it is
# never re-labeled as this refusal. --full-sweep is structurally exempt -- it exits via its own
# branch near the top of this file, long before resolution/classification run at all, so it can
# never reach this predicate. ───────────────────────────────────────────────────────────────────
ZERO_COVERAGE_REFUSAL_RC=3
if [ "$overall_rc" -eq 0 ] && [ "${#MAIN_SUITES[@]}" -eq 0 ] && [ "$PROJECT_GATE_COUNT" -eq 0 ] \
   && [ "${#OWED_PATHS[@]}" -gt 0 ]; then
  echo "FINDING verify-touched.sh: zero real coverage ran this invocation -- ${#OWED_PATHS[@]} owed path(s), no resolved suite, no NO-SUITE-BY-CLASS lint, and no project gate; refusing rather than printing a pass (touched-path narrowed via verify-touched.sh, NOT a full-battery pass):" >&2
  printf '    %s\n' "${OWED_PATHS[@]}" >&2
  if [ "${#COVERED_BY_GATE_LINES[@]}" -gt 0 ]; then
    echo "  (${#COVERED_BY_GATE_LINES[@]} other touched path(s) classified COVERED-BY-GATE -- not owed, listed in the resolution summary above; this refusal is solely for the owed path(s) named above, which genuinely ran nothing this invocation):" >&2
  fi
  if [ "${#NO_GATE_BY_CLASS_LINES[@]}" -gt 0 ]; then
    echo "  (${#NO_GATE_BY_CLASS_LINES[@]} other touched path(s) classified NO-GATE-BY-CLASS -- not owed either, and carved out of this refusal exactly as COVERED-BY-GATE is: a declared no-gate class is a RECORDED answer, not an unpaid debt. This refusal is solely for the owed path(s) named above):" >&2
  fi
  exit "$ZERO_COVERAGE_REFUSAL_RC"
fi

# ─── Verdict (see header "VERDICT STRINGS") ─────────────────────────────────────────────────────
if [ "$overall_rc" -eq 0 ]; then
  echo "verify-touched.sh: touched-path run complete -- ${#MAIN_SUITES[@]} suite(s) selected, ${PROJECT_GATE_COUNT} project gate(s) run, ${#COVERED_BY_GATE_LINES[@]} covered-by-gate, ${#NO_GATE_BY_CLASS_LINES[@]} no-gate-by-class, ${#OWED_PATHS[@]} owed, ${#NOCLASS_LINES[@]} no-suite-by-class, across ${#TOUCHED[@]} touched path(s) -- touched-path narrowed via verify-touched.sh, NOT a full-battery pass."
else
  echo "verify-touched.sh: touched-path run reported a failure -- see the run-all.sh output above (touched-path narrowed via verify-touched.sh, NOT a full-battery pass)."
fi

exit "$overall_rc"
