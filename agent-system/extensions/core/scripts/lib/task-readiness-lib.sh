#!/usr/bin/env bash
# task-readiness-lib.sh - Decision 4's readiness predicate, extracted verbatim from
# orchestrate-suggest-next-batch.sh so a second consumer (the lint's zero-ready-member and
# non-dependency-closed findings) can share it rather than forking a second copy.
#
# Exports build_ready_set() / the READY_SET associative array / task_is_ready() /
# build_ready_pool() -- moved byte-for-byte from orchestrate-suggest-next-batch.sh, including
# this header's own explanatory comments on build_ready_set(), which are load-bearing
# documentation of a real `set -e` footgun, not decoration.
#
# Also exports the READY_REASON associative array and task_readiness_reason(), populated
# additively inside build_ready_set()'s existing single loop -- no second `jq` pass. One of:
# `ready`, `terminal:<status>`, `status:<hold|implementing|blocked|partial>`,
# `status:ext_blocked`, or `waiting:<predecessor>(<predecessor status>)` naming the FIRST
# unsatisfied dependency in declaration order. The reason ladder is ordered
# terminal > status > ext-blocked > waiting: a task that is both terminal and externally
# blocked reads `terminal:<status>`, and one that is both held and externally blocked reads
# `status:hold`. task_readiness_reason() prints `absent` for a task number not in
# active_projects at all -- the same stale-roadmap-member case task_is_ready() already treats as
# false. This is purely additive: READY_SET/task_is_ready()/build_ready_pool()'s own output
# contract is unchanged.
#
# Also exports the READY_PRIORITY_RANK associative array and task_priority_rank(), populated
# additively inside the same single loop for EVERY active_projects entry read (terminal and
# status-excluded entries included -- the same coverage as READY_REASON, wider than READY_SET).
# Rank order is `critical=0, high=1, medium=2, ""/unrecognized=3, low=4` (lower number sorts
# first); an unrecognized non-empty value sorts as unset (3), never as low. task_priority_rank()
# prints the lowest rank (4) for a task number absent from active_projects entirely -- the same
# `absent` disposition task_readiness_reason() already takes for a stale roadmap member.
#
# Caller contract: the caller must set STATE_FILE (the path to specs/state.json) before calling
# build_ready_set()/build_ready_pool(), and must have already sourced
# scripts/lib/task-classification-lib.sh for is_terminal_status() -- this library sources
# nothing it does not need and does not re-source task-classification-lib.sh itself, exactly as
# orchestrate-suggest-next-batch.sh already required before this extraction.

# ── build_ready_set(): Decision 4's readiness predicate, the SOLE computation of it. Populates
#    the script-level associative set READY_SET (declared below) with one key per
#    specs/state.json active_projects entry that is (1) non-terminal (is_terminal_status()
#    false — sourced, never re-transcribed), (2) not itself hold/implementing/blocked/partial (a
#    status-exclusion set distinct from "terminal": a held task is paused by a human, not
#    finished; implementing/blocked/partial tasks are already mid-dispatch or stuck and are not
#    ready for a FRESH next-batch suggestion), (2b) not carrying roadmap_ext_blocked (a
#    schema-backed boolean declaring the task blocked on something outside this repository's
#    task graph -- no dependency edge can express it, so the status ladder cannot see it), and
#    (3) every dependencies[] entry is either
#    absent from active_projects (already completed and archived, or never existed as a live
#    task — treated as satisfied) or itself "completed". This is readiness only — a small,
#    independent, local predicate. It never establishes ADMISSIBILITY; that always comes from
#    probe_candidate_set() below. Two consumers share this one set: build_ready_pool() (the flat
#    ascending stream below) and, from Phase 2 on, the roadmap-batch walk's per-batch filtering
#    via task_is_ready(). Idempotent — safe to call more than once; it always starts from an
#    empty set. ─────────────────────────────────────────────────────────────────────────────────
declare -A READY_SET=()
declare -A READY_REASON=()
declare -A READY_PRIORITY_RANK=()
build_ready_set() {
  READY_SET=()
  READY_REASON=()
  READY_PRIORITY_RANK=()
  local task_num status dep_pairs_csv priority ext_blocked all_ok dep_pair dep_num dep_status
  local status_lc priority_lc priority_rank
  local first_unsatisfied_num="" first_unsatisfied_status=""
  # \x01, not a literal tab: bash classifies tab as "IFS whitespace" REGARDLESS of what IFS is
  # set to, so a run of IFS-whitespace delimiters (two adjacent tabs, from an empty
  # dep_pairs_csv field followed by a non-empty priority field) silently COLLAPSES into one
  # delimiter and shifts every field after it left by one -- caught by this phase's own test
  # fixtures (critical/high/medium each misread as rank 3) before landing. \x01 is never
  # classified as IFS whitespace, so adjacent delimiters are never collapsed and empty fields
  # read back empty, exactly as written.
  while IFS=$'\x01' read -r task_num status dep_pairs_csv priority ext_blocked; do
    [ -z "$task_num" ] && continue
    status_lc="$(echo "$status" | tr '[:upper:]' '[:lower:]')"
    priority_lc="$(echo "$priority" | tr '[:upper:]' '[:lower:]')"
    case "$priority_lc" in
      critical) priority_rank=0 ;;
      high) priority_rank=1 ;;
      medium) priority_rank=2 ;;
      low) priority_rank=4 ;;
      *) priority_rank=3 ;; # "" (unset) or unrecognized -- sorts as unset, never as low
    esac
    READY_PRIORITY_RANK["$task_num"]="$priority_rank"
    if is_terminal_status "$status"; then
      READY_REASON["$task_num"]="terminal:${status_lc}"
      continue
    fi
    case "$status_lc" in
      hold|implementing|blocked|partial)
        READY_REASON["$task_num"]="status:${status_lc}"
        continue
        ;;
    esac
    # ext-blocked sits one rung below the status exclusions and one above `waiting`: an
    # external block is a real reason a non-terminal, unexcluded task cannot be dispatched,
    # but it never overrides a reason that already fired above it.
    if [ "$ext_blocked" = "true" ]; then
      READY_REASON["$task_num"]="status:ext_blocked"
      continue
    fi
    all_ok=true
    first_unsatisfied_num=""
    first_unsatisfied_status=""
    if [ -n "$dep_pairs_csv" ]; then
      local -a dep_pairs=()
      IFS=',' read -ra dep_pairs <<< "$dep_pairs_csv"
      for dep_pair in "${dep_pairs[@]}"; do
        [ -z "$dep_pair" ] && continue
        dep_num="${dep_pair%%:*}"
        dep_status="${dep_pair#*:}"
        if [ "$(echo "$dep_status" | tr '[:upper:]' '[:lower:]')" != "completed" ]; then
          all_ok=false
          first_unsatisfied_num="$dep_num"
          first_unsatisfied_status="$(echo "$dep_status" | tr '[:upper:]' '[:lower:]')"
          break
        fi
      done
    fi
    # if/then, never a bare `[ ... ] && READY_SET[...]=1`: under `set -e`, a short-circuited
    # && list (left side false) propagates ITS exit status (nonzero) to the enclosing
    # statement, which aborts the whole script the moment the LAST line read happens to have
    # all_ok=false -- latent in the pre-refactor one-liner (`[ "$all_ok" = true ] && echo
    # "$task_num"`) too, but silently harmless there because that call ran inside a process
    # substitution subshell whose death coincided with the pipe's own natural EOF. Calling
    # build_ready_set() directly in the caller's own shell (required so READY_SET actually
    # persists -- see mode_next_batch()) removes that accidental insulation, so the footgun is
    # fixed here rather than re-introduced.
    if [ "$all_ok" = true ]; then
      READY_SET["$task_num"]=1
      READY_REASON["$task_num"]="ready"
    else
      READY_REASON["$task_num"]="waiting:${first_unsatisfied_num}(${first_unsatisfied_status})"
    fi
  done < <(jq -r '
    (.active_projects | map({(.project_number|tostring): .status}) | add // {}) as $smap
    | .active_projects[]
    | [
        (.project_number|tostring),
        .status,
        ((.dependencies // []) | map(((.|tostring) as $d | $d + ":" + ($smap[$d] // "completed"))) | join(",")),
        (.priority // ""),
        ((.roadmap_ext_blocked // false) | tostring)
      ]
    | join("\u0001")
  ' "$STATE_FILE" | sort -n -k1,1)
}

# ── task_is_ready(): membership test against READY_SET (build_ready_set() must have been
#    called first). A task_id absent from active_projects entirely — e.g. a stale
#    roadmap_batches member left behind by vault renumbering — is false here rather than
#    silently true, since an absent key never populates READY_SET. ────────────────────────────
task_is_ready() {
  local task_num="$1"
  [ -n "${READY_SET["$task_num"]:-}" ]
}

# ── task_readiness_reason(): membership read against READY_REASON (build_ready_set() must have
#    been called first). Prints `absent` for a task_num with no active_projects entry at all --
#    the same stale-roadmap-member case task_is_ready() treats as false. ──────────────────────
task_readiness_reason() {
  local task_num="$1"
  printf '%s\n' "${READY_REASON["$task_num"]:-absent}"
}

# ── task_priority_rank(): membership read against READY_PRIORITY_RANK (build_ready_set() must
#    have been called first). Prints the integer rank (`critical=0, high=1, medium=2,
#    ""/unrecognized=3, low=4`; lower sorts first). Prints the lowest rank (4) for a task_num
#    with no active_projects entry at all -- the same `absent` disposition task_readiness_reason()
#    already takes for a stale roadmap member. ─────────────────────────────────────────────────
task_priority_rank() {
  local task_num="$1"
  printf '%s\n' "${READY_PRIORITY_RANK["$task_num"]:-4}"
}

# ── build_ready_pool(): thin consumer of READY_SET (Decision 4's shared readiness predicate,
#    now computed once by build_ready_set() above). Emits one task_number per line, ascending —
#    the exact pre-existing output contract (sort -n -k1,1 ordering, one number per line, no
#    trailing noise) — preserved byte-identical to before this refactor. ───────────────────────
build_ready_pool() {
  build_ready_set
  if [ "${#READY_SET[@]}" -eq 0 ]; then
    return 0
  fi
  printf '%s\n' "${!READY_SET[@]}" | sort -n
}
