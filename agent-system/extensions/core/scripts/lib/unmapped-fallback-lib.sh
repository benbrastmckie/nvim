#!/usr/bin/env bash
# unmapped-fallback-lib.sh - Replaces "unmapped means run everything now" with a per-path
# classified, never-silent outcome for whatever scripts/lib/suite-resolver-lib.sh's
# `suite_resolver_resolve` leaves `UNRESOLVED`:
#
#   (a) NO-SUITE-BY-CLASS -- the path's class cannot change any suite's own PASS/FAIL, but one or
#       more named LINT suites genuinely read it as part of their own corpus-wide or
#       registry-driven scan (scripts/tests/suite-selection-noclass.data).
#   (b) already resolved by an explicit map row -- handled upstream by suite-resolver-lib.sh;
#       this library never sees a path that reached (b), so it has no case for it here.
#   (c) OWED, NOT PAID -- a path matching neither (a) nor (b): runs a small DECLARED cheap
#       fallback set NOW (selected through `run-all.sh --cost-class free`, never a hand-written
#       suite list -- see UNMAPPED_FALLBACK_COST_CLASS below, the only sanctioned selecting
#       invocation) and writes a durable "full sweep owed" record that only a later complete,
#       unnarrowed batch-gate run discharges. Owed is never forgiven: a row is appended, never
#       deleted, and the only mutation ever applied to an existing row is the discharge stamp
#       (scripts/orchestrate-batch-gate.sh).
#   (d) COVERED-BY-GATE -- a path whose scripts/tests/suite-selection-noclass.data row's `lints`
#       field is EXACTLY the reserved sentinel UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL below
#       (never mixed with a real basename -- a mixed row is malformed, refused by
#       scripts/verify-touched.sh's own preflight). Asserts the path's class is already covered
#       by a declared project gate that is MANDATORILY run elsewhere in the same phase close
#       (e.g. a Lean path and the phase's own whole-library `lake build`), never that THIS
#       invocation ran anything for it. Runs nothing, writes NO owed record -- unlike (c), never
#       OWED, because the covering gate is not optional or deferred, it already always runs.
#   (e) NO-GATE-BY-CLASS -- a path whose scripts/tests/suite-selection-noclass.data row's `lints`
#       field is EXACTLY the reserved sentinel UNMAPPED_FALLBACK_NO_GATE_SENTINEL below (never
#       mixed with a real basename -- same malformed-row refusal as (d)). Asserts the OPPOSITE of
#       (d): no suite and no project gate anywhere in this repository genuinely reads this path
#       class, and the row's own `reason` field states why. Runs nothing and writes NO owed
#       record -- a class with no gate is RECORDED as having none, never carried as a standing
#       debt no later event can ever pay.
#
#       WHY (e) IS NOT COLLAPSED INTO (d): (d) is a positive coverage claim -- "a mandatory gate
#       elsewhere in this same phase close already inspects this path". (e) is a negative one --
#       "nothing inspects this path, and that is the recorded, reviewable answer". Collapsing
#       them would make every no-coverage record read as coverage to every downstream reader
#       (the resolution summary, the zero-coverage refusal's own carve-outs, and any future
#       coverage audit), which is precisely the dishonest-coverage failure this file's sibling
#       data-file header forbids. They are reported under separate headings for the same reason.
#
# Sourced (never executed) -- same discipline as suite-selection-lib.sh / suite-resolver-lib.sh:
# no shell options set, no `exit` ever called, internal names prefixed `_umf_`.
#
# THE SANCTIONED FALLBACK-SET SELECTING INVOCATION (never a hand-written suite list):
#   bash <run-all.sh> --cost-class "${UNMAPPED_FALLBACK_COST_CLASS:-free}" --jobs auto --timings FILE
# `scripts/verify-touched.sh` is the caller that actually runs this; this library exposes the
# cost-class value (and nothing more) via `unmapped_fallback_cost_class` so the entry point and
# this library can never drift on which class is "the" fallback set.
#
# THE OWED RECORD (plain, inspectable JSONL; append-only except for the discharge stamp):
#   <task_dir>/records/full-sweep-owed.jsonl, one JSON object per line:
#     {"path": "...", "reason": "...", "session_id": "...", "dispatch_seq": N,
#      "recorded_ts": "<ISO8601>", "discharged_ts": null}
# `scripts/orchestrate-batch-gate.sh` stamps `discharged_ts` on every OPEN row (discharged_ts ==
# null) for a task after that invocation's complete, unnarrowed `verify-deploy.sh` run succeeds.
# A batch-gate run that did not happen, or failed, discharges nothing -- rows stay open and are
# reported as such by any later reader.
#
# Consumers:
#   - scripts/verify-touched.sh (the entry point; the sole writer of owed rows via this library)
#   - scripts/orchestrate-batch-gate.sh (the sole discharger of owed rows; reads/stamps the file
#     directly rather than through this library, since discharge is a batch-level, cross-task
#     concern this per-task library does not own)

UNMAPPED_FALLBACK_COST_CLASS="${UNMAPPED_FALLBACK_COST_CLASS:-free}"

# UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL -- a reserved, slashless token (shaped after
# scripts/lib/suite-selection-lib.sh's SUITE_SELECTION_FULL_SWEEP_SENTINEL) a
# suite-selection-noclass.data row's `lints` field may hold, EXACTLY and alone, to declare
# disposition (d) COVERED-BY-GATE above for every path that row's glob matches. Never a real
# suite/lint basename -- scripts/verify-touched.sh's own preflight exempts an exact match of
# this value from its suite-existence check, but still refuses a row mixing it with a real
# basename (see that script's `_vt_preflight_check_data_file`).
UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL="${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL:-__COVERED_BY_PROJECT_GATE__}"

# UNMAPPED_FALLBACK_NO_GATE_SENTINEL -- the second reserved, slashless token, shaped EXACTLY after
# the covered-by-gate sentinel above, a suite-selection-noclass.data row's `lints` field may hold,
# EXACTLY and alone, to declare disposition (e) NO-GATE-BY-CLASS above. Never a real suite/lint
# basename; scripts/verify-touched.sh's preflight exempts an exact match from the suite-existence
# check and refuses a row mixing it with a real basename, the same two rules already applied to
# the covered-by-gate sentinel. Deliberately a DISTINCT token rather than a reuse: see the "WHY
# (e) IS NOT COLLAPSED INTO (d)" note in this file's header.
UNMAPPED_FALLBACK_NO_GATE_SENTINEL="${UNMAPPED_FALLBACK_NO_GATE_SENTINEL:-__NO_GATE_EXISTS__}"

_UMF_SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
_UMF_DEFAULT_NOCLASS_DATA="${_UMF_SELF_DIR}/../tests/suite-selection-noclass.data"

# unmapped_fallback_cost_class -- stdout: the declared --cost-class value the OWED fallback set
# is selected through. A thin accessor so no caller hand-codes the env-var-with-default idiom
# more than once.
unmapped_fallback_cost_class() {
  printf '%s\n' "${UNMAPPED_FALLBACK_COST_CLASS}"
  return 0
}

# _umf_noclass_lookup <noclass_file> <path> -- stdout: ONE TAB-separated line
# "<lints>\t<reason>" from the FIRST matching row of <noclass_file>, or nothing when no row
# matches or the file is absent. <lints> is either comma-separated lint basenames, or the
# UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL value alone (disposition (d)); callers distinguish
# the two by exact-string comparison, never by shape. Internal; not part of the public API.
_umf_noclass_lookup() {
  local _umf_file="$1"
  local _umf_path="$2"
  local _umf_glob _umf_lints _umf_reason

  [ -f "${_umf_file}" ] || return 0

  while IFS=$'\t' read -r _umf_glob _umf_lints _umf_reason; do
    case "${_umf_glob}" in
      ""|"#"*) continue ;;
    esac
    # shellcheck disable=SC2053
    if [[ "${_umf_path}" == ${_umf_glob} ]]; then
      printf '%s\t%s\n' "${_umf_lints}" "${_umf_reason}"
      unset _umf_file _umf_path _umf_glob _umf_lints _umf_reason
      return 0
    fi
  done < "${_umf_file}"

  unset _umf_file _umf_path _umf_glob _umf_lints _umf_reason
  return 0
}

# unmapped_fallback_record_owed <task_dir> <path> <reason> <session_id> <dispatch_seq>
# Idempotent append to <task_dir>/records/full-sweep-owed.jsonl: a re-run that re-classifies the
# SAME path while an OPEN (discharged_ts == null) row for it already exists is a no-op -- never a
# duplicate, never a delete. Creates the records/ directory and the file if either is absent.
# Fails open (prints a warning, returns 0) if `jq` is unavailable, rather than blocking
# classification over a logging mechanism.
unmapped_fallback_record_owed() {
  local _umfr_task_dir="${1:?unmapped_fallback_record_owed: task_dir required}"
  local _umfr_path="${2:?unmapped_fallback_record_owed: path required}"
  local _umfr_reason="${3:-owed: no map row, no class row}"
  local _umfr_session_id="${4:-}"
  local _umfr_dispatch_seq="${5:-}"
  local _umfr_records_dir="${_umfr_task_dir}/records"
  local _umfr_records_file="${_umfr_records_dir}/full-sweep-owed.jsonl"

  if ! command -v jq >/dev/null 2>&1; then
    echo "unmapped_fallback_record_owed: WARNING -- jq not found; owed record for '${_umfr_path}' NOT written (classification itself is unaffected)." >&2
    return 0
  fi

  mkdir -p "${_umfr_records_dir}" 2>/dev/null

  if [ -f "${_umfr_records_file}" ]; then
    local _umfr_open_count
    _umfr_open_count="$(jq -s --arg p "${_umfr_path}" \
      '[.[] | select(.discharged_ts == null and .path == $p)] | length' \
      "${_umfr_records_file}" 2>/dev/null)"
    case "${_umfr_open_count}" in ''|*[!0-9]*) _umfr_open_count=0 ;; esac
    if [ "${_umfr_open_count}" -gt 0 ]; then
      # An OPEN row for this exact path already exists -- never duplicate, never delete.
      return 0
    fi
  fi

  local _umfr_ts
  _umfr_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  local _umfr_row
  _umfr_row="$(jq -n -c \
    --arg path "${_umfr_path}" \
    --arg reason "${_umfr_reason}" \
    --arg session_id "${_umfr_session_id}" \
    --arg dispatch_seq "${_umfr_dispatch_seq}" \
    --arg ts "${_umfr_ts}" \
    '{path: $path, reason: $reason, session_id: $session_id,
      dispatch_seq: ($dispatch_seq | tonumber? // null),
      recorded_ts: $ts, discharged_ts: null}')"
  printf '%s\n' "${_umfr_row}" >> "${_umfr_records_file}"
  return 0
}

# unmapped_fallback_class_census <project_root> -- READ-ONLY. Enumerates the path classes THIS
# REPOSITORY ACTUALLY CARRIES, from two independent sources unioned together, and reports what
# this file's own class declarations say about each:
#
#   1. Every OPEN row (discharged_ts == null) in <project_root>/specs/*/records/full-sweep-owed.jsonl
#      -- the classes that have demonstrably accrued real debt here.
#   2. The working tree itself (`git ls-files`, falling back to `find` outside a git checkout)
#      -- the classes a future touched-path set could draw from even with zero rows today.
#
# Output: one TAB-separated line per class, sorted by descending open-row count then class name:
#   <class>	<open_row_count>	<disposition>
#   <class>            A bare extension WITH its leading dot (".md", ".sh"), or the literal
#                      "(noext)" for a path whose basename carries no dot at all.
#   <open_row_count>   How many OPEN owed rows name a path of this class (0 for a class seen only
#                      in the tree).
#   <disposition>      What suite-selection-noclass.data declares for a REPRESENTATIVE CONCRETE
#                      path of this class (an owed row's own path where one exists, else a tree
#                      path) -- one of NO-SUITE-BY-CLASS, COVERED-BY-GATE, NO-GATE-BY-CLASS, or
#                      UNDECLARED (no class row matches that representative at all).
#
# WHY A REPRESENTATIVE CONCRETE PATH, NOT THE CLASS GLOB: every row in suite-selection-noclass.data
# is a full repo-root-relative path glob (e.g. `specs/*/reports/*`), not a bare extension pattern,
# so a bare `*.md` probe would match almost none of them and report a false UNDECLARED. Probing a
# real path of the class reports what the resolver would really find for that path.
#
# DELIBERATELY NOT "OWED": UNDECLARED states only that no class row covers the representative.
# Whether such a path ultimately lands on OWED also depends on the upstream resolver strata
# (suite-resolver-lib.sh's basename/grep/map pre-pass), which this per-path library never runs and
# must not pretend to speak for. scripts/verify-touched.sh's --class-census mode is the consumer
# that adds the full-pipeline probe on top of this.
#
# Never writes, never mutates, never creates a directory. Always returns 0; a missing specs/
# tree, a missing jq, or a non-git <project_root> each degrade to the sources that do resolve.
unmapped_fallback_class_census() {
  local _umfcc_root="${1:?unmapped_fallback_class_census: project_root required}"
  local _umfcc_noclass_file="${UNMAPPED_FALLBACK_NOCLASS_DATA:-${_UMF_DEFAULT_NOCLASS_DATA}}"
  local -A _umfcc_count=()
  local -A _umfcc_rep=()
  local _umfcc_p _umfcc_base _umfcc_class _umfcc_f

  _umf_class_of() {
    local _umfco_base="${1##*/}"
    case "${_umfco_base}" in
      *.*) printf '%s\n' ".${_umfco_base##*.}" ;;
      *)   printf '%s\n' "(noext)" ;;
    esac
  }

  # Source 1: open owed rows across this repository's own active task directories. `specs/*/`
  # deliberately does NOT reach specs/archive/<task>/ -- an archived task is closed and its
  # ledger is history, not a live obligation this census should report as outstanding.
  if command -v jq >/dev/null 2>&1; then
    for _umfcc_f in "${_umfcc_root}"/specs/*/records/full-sweep-owed.jsonl; do
      [ -f "${_umfcc_f}" ] || continue
      while IFS= read -r _umfcc_p; do
        [ -n "${_umfcc_p}" ] || continue
        _umfcc_class="$(_umf_class_of "${_umfcc_p}")"
        _umfcc_count["${_umfcc_class}"]=$(( ${_umfcc_count["${_umfcc_class}"]:-0} + 1 ))
        [ -n "${_umfcc_rep["${_umfcc_class}"]:-}" ] || _umfcc_rep["${_umfcc_class}"]="${_umfcc_p}"
      done < <(jq -r 'select(.discharged_ts == null) | .path // empty' "${_umfcc_f}" 2>/dev/null)
    done
  fi

  # Source 2: the working tree. Classes with zero rows today still get a line, so a consumer
  # repository carrying a class this one does not (.typ, .tsv, .yml, .txt) surfaces there too.
  while IFS= read -r _umfcc_p; do
    [ -n "${_umfcc_p}" ] || continue
    _umfcc_class="$(_umf_class_of "${_umfcc_p}")"
    [ -n "${_umfcc_count["${_umfcc_class}"]:-}" ] || _umfcc_count["${_umfcc_class}"]=0
    [ -n "${_umfcc_rep["${_umfcc_class}"]:-}" ] || _umfcc_rep["${_umfcc_class}"]="${_umfcc_p}"
  done < <(
    if git -C "${_umfcc_root}" rev-parse --git-dir >/dev/null 2>&1; then
      git -C "${_umfcc_root}" ls-files 2>/dev/null
    else
      ( cd "${_umfcc_root}" 2>/dev/null && find . -type f -not -path './.git/*' 2>/dev/null | sed 's|^\./||' )
    fi
  )

  local _umfcc_lookup _umfcc_lints _umfcc_reason _umfcc_disp
  for _umfcc_class in "${!_umfcc_count[@]}"; do
    _umfcc_lookup="$(_umf_noclass_lookup "${_umfcc_noclass_file}" "${_umfcc_rep["${_umfcc_class}"]}")"
    IFS=$'\t' read -r _umfcc_lints _umfcc_reason <<< "${_umfcc_lookup}"
    if [ "${_umfcc_lints}" = "${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}" ]; then
      _umfcc_disp="COVERED-BY-GATE"
    elif [ "${_umfcc_lints}" = "${UNMAPPED_FALLBACK_NO_GATE_SENTINEL}" ]; then
      _umfcc_disp="NO-GATE-BY-CLASS"
    elif [ -n "${_umfcc_lints}" ]; then
      _umfcc_disp="NO-SUITE-BY-CLASS"
    else
      _umfcc_disp="UNDECLARED"
    fi
    printf '%s\t%s\t%s\n' "${_umfcc_class}" "${_umfcc_count["${_umfcc_class}"]}" "${_umfcc_disp}"
  done | sort -t"$(printf '\t')" -k2,2nr -k1,1

  unset -f _umf_class_of
  unset _umfcc_root _umfcc_noclass_file _umfcc_count _umfcc_rep _umfcc_p _umfcc_base _umfcc_class _umfcc_f _umfcc_lookup _umfcc_lints _umfcc_reason _umfcc_disp
  return 0
}

# unmapped_fallback_classify <task_dir> <session_id> <dispatch_seq> PATH [PATH...]
# For each PATH (normally the UNRESOLVED set from suite_resolver_resolve), prints exactly one
# line:
#   NO-SUITE-BY-CLASS <path>	<comma-separated lints>
#   COVERED-BY-GATE <path>	<reason>
#   NO-GATE-BY-CLASS <path>	<reason>
#   OWED <path>	<reason>
# and, for every OWED path, appends (idempotently) an owed-record row via
# unmapped_fallback_record_owed above. A COVERED-BY-GATE path (disposition (d): its matched row's
# `lints` field is EXACTLY UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL) and a NO-GATE-BY-CLASS path
# (disposition (e): EXACTLY UNMAPPED_FALLBACK_NO_GATE_SENTINEL) both never call
# unmapped_fallback_record_owed -- neither is ever owed. Never silent: every input path produces
# exactly one output line. Always returns 0 (classification itself cannot fail; a jq-absent
# owed-record write degrades to a warning, not a block -- see unmapped_fallback_record_owed).
unmapped_fallback_classify() {
  local _umfc_task_dir="${1:?unmapped_fallback_classify: task_dir required}"
  local _umfc_session_id="${2:-}"
  local _umfc_dispatch_seq="${3:-}"
  shift 3
  if [ "$#" -eq 0 ]; then
    return 0
  fi
  local -a _umfc_paths=("$@")
  local _umfc_p _umfc_lints _umfc_reason _umfc_noclass_file _umfc_lookup_out

  _umfc_noclass_file="${UNMAPPED_FALLBACK_NOCLASS_DATA:-${_UMF_DEFAULT_NOCLASS_DATA}}"

  for _umfc_p in "${_umfc_paths[@]}"; do
    _umfc_lookup_out="$(_umf_noclass_lookup "${_umfc_noclass_file}" "${_umfc_p}")"
    IFS=$'\t' read -r _umfc_lints _umfc_reason <<< "${_umfc_lookup_out}"
    if [ "${_umfc_lints}" = "${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}" ]; then
      printf 'COVERED-BY-GATE\t%s\t%s\n' "${_umfc_p}" "${_umfc_reason}"
    elif [ "${_umfc_lints}" = "${UNMAPPED_FALLBACK_NO_GATE_SENTINEL}" ]; then
      # Disposition (e): no gate exists for this class. Runs nothing and -- critically -- never
      # calls unmapped_fallback_record_owed, so the path never enters the owed ledger at all.
      printf 'NO-GATE-BY-CLASS\t%s\t%s\n' "${_umfc_p}" "${_umfc_reason}"
    elif [ -n "${_umfc_lints}" ]; then
      printf 'NO-SUITE-BY-CLASS\t%s\t%s\n' "${_umfc_p}" "${_umfc_lints}"
    else
      printf 'OWED\t%s\t%s\n' "${_umfc_p}" "owed: no map row (suite-selection-map.data) and no class row (suite-selection-noclass.data); falls back to the --cost-class ${UNMAPPED_FALLBACK_COST_CLASS} set now"
      unmapped_fallback_record_owed "${_umfc_task_dir}" "${_umfc_p}" \
        "no map row and no class row; ran the --cost-class ${UNMAPPED_FALLBACK_COST_CLASS} fallback set" \
        "${_umfc_session_id}" "${_umfc_dispatch_seq}"
    fi
  done

  unset _umfc_task_dir _umfc_session_id _umfc_dispatch_seq _umfc_paths _umfc_p _umfc_lints _umfc_reason _umfc_noclass_file _umfc_lookup_out
  return 0
}
