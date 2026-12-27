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
# DISPATCHABLE_SET / DEP_EDGES / DEPENDENTS_OF (dependency-closure derivation, Decision 1 of the
# task that added this): populated additively inside build_ready_set()'s existing single loop --
# never a second jq pass, matching the constraint already documented above for READY_REASON and
# READY_PRIORITY_RANK.
#
# DISPATCHABLE_SET: one key per active_projects entry that is present, non-terminal, and not
# itself hold/blocked/roadmap_ext_blocked -- Decision 1's "closure scope" ladder. Unlike
# READY_SET, an `implementing`/`partial` member IS a DISPATCHABLE_SET member (those are exactly
# the in-flight predecessors the task description says must not be dropped); Decision 1's
# predecessor-only restriction on those two statuses is applied later, inside the closure walk
# itself (compute_dependency_closure()), never here -- DISPATCHABLE_SET is pure scope, not the
# closure.
#
# DEP_EDGES: task_num -> comma-joined dependency task_nums (numbers only, no status suffix --
# contrast dep_pairs_csv below, which still carries ":<status>" for READY_SET's own waiting-
# reason walk). Populated for EVERY active_projects entry with a non-empty dependencies[], same
# coverage as READY_REASON/READY_PRIORITY_RANK (terminal and status-excluded entries included),
# so the closure walk can resolve a predecessor's own dependency edges even when that predecessor
# itself is excluded from READY_SET.
#
# DEPENDENTS_OF: the reverse adjacency -- dep_num -> comma-joined task_nums that declare it as a
# dependency. This is what the closure walk's in-flight-predecessor-only restriction and its
# predecessor-first ordering both read, rather than re-querying specs/state.json.
declare -A DISPATCHABLE_SET=()
declare -A DEP_EDGES=()
declare -A DEPENDENTS_OF=()
build_ready_set() {
  READY_SET=()
  READY_REASON=()
  READY_PRIORITY_RANK=()
  DISPATCHABLE_SET=()
  DEP_EDGES=()
  DEPENDENTS_OF=()
  local task_num status dep_pairs_csv priority ext_blocked all_ok dep_pair dep_num dep_status
  local status_lc priority_lc priority_rank
  local first_unsatisfied_num="" first_unsatisfied_status=""
  local -a _all_dep_pairs=()
  local _dep_nums_csv _dp _dn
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
    # DISPATCHABLE_SET: Decision 1's closure scope -- present, non-terminal, not
    # hold/blocked/roadmap_ext_blocked. Computed independently of the READY_SET continues below
    # so implementing/partial members (excluded from READY_SET) still land here.
    if ! is_terminal_status "$status" && [ "$status_lc" != "hold" ] && [ "$status_lc" != "blocked" ] \
      && [ "$ext_blocked" != "true" ]; then
      DISPATCHABLE_SET["$task_num"]=1
    fi
    # DEP_EDGES / DEPENDENTS_OF: adjacency over bare dependency numbers, every active_projects
    # entry, regardless of its own terminal/status disposition -- matches DEP_EDGES' own header
    # coverage note above.
    if [ -n "$dep_pairs_csv" ]; then
      _all_dep_pairs=()
      IFS=',' read -ra _all_dep_pairs <<< "$dep_pairs_csv"
      _dep_nums_csv=""
      for _dp in "${_all_dep_pairs[@]}"; do
        [ -z "$_dp" ] && continue
        _dn="${_dp%%:*}"
        if [ -z "$_dep_nums_csv" ]; then _dep_nums_csv="$_dn"; else _dep_nums_csv="$_dep_nums_csv,$_dn"; fi
        if [ -z "${DEPENDENTS_OF[$_dn]:-}" ]; then
          DEPENDENTS_OF["$_dn"]="$task_num"
        else
          DEPENDENTS_OF["$_dn"]="${DEPENDENTS_OF[$_dn]},$task_num"
        fi
      done
      DEP_EDGES["$task_num"]="$_dep_nums_csv"
    fi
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

# ── task_is_dispatchable(): membership test against DISPATCHABLE_SET (build_ready_set() must
#    have been called first). ─────────────────────────────────────────────────────────────────
task_is_dispatchable() {
  local task_num="$1"
  [ -n "${DISPATCHABLE_SET["$task_num"]:-}" ]
}

# ── closed_milestone_task_ids_json(): every task_id covered by a `closed` roadmap milestone's
#    own batches -- extracted verbatim from lint-roadmap-batch-proposals.sh finding (h)'s own
#    inline computation so both the lint and the closure walk below share one copy. Requires
#    STATE_FILE set (the same caller contract build_ready_set() documents). Prints a JSON array
#    (never empty-string or null) on stdout. ────────────────────────────────────────────────────
closed_milestone_task_ids_json() {
  local result
  result="$(jq -c '
    [ (.roadmap_milestones // [])[] | select((.progress.status // "") == "closed") | (.batches // [])[].task_ids[]? ]
    | unique
  ' "$STATE_FILE" 2>/dev/null)" || result="[]"
  [ -z "$result" ] && result="[]"
  printf '%s\n' "$result"
}

# ── out_of_batch_nonterminal_predecessors(): finding (h)'s own predicate -- the set of every
#    non-terminal predecessor of a given batch ($1, a JSON array of task ids) that is neither in
#    the batch itself nor covered by a closed milestone. Extracted verbatim (same jq program
#    lint-roadmap-batch-proposals.sh carried inline) so the lint calls this shared copy instead
#    of keeping a second one; the lint's own emitted finding text is unchanged by this move. This
#    is deliberately a NARROWER predicate than compute_dependency_closure() below: it does not
#    apply Decision 1's hold/blocked/roadmap_ext_blocked scope restriction at all (a hold
#    predecessor is still reported here, because it is still a real reason this batch cannot run
#    standalone, which is exactly the fact this finding exists to report), so it is kept as its
#    own function rather than derived from the closure. Prints a JSON array on stdout. ─────────
out_of_batch_nonterminal_predecessors() {
  local ids_json="$1"
  local closed_json
  closed_json="$(closed_milestone_task_ids_json)"
  jq -n --argjson ids "$ids_json" --argjson closed "$closed_json" --slurpfile state_arr "$STATE_FILE" '
    def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");
    ($state_arr[0].active_projects // []) as $all |
    [ $ids[] as $member
      | ($all[] | select(.project_number == $member) | (.dependencies // [])[])
      | select(. as $d | ($all[] | select(.project_number == $d) | ((.status // "") | is_terminal)) | not)
      | select(IN($ids[]) | not)
      | select(IN($closed[]) | not)
    ] | unique | sort
  '
}

# ── compute_dependency_closure(): the maximal dependency-closed subset of DISPATCHABLE_SET
#    reachable from a caller-supplied seed ($1, a whitespace-separated list of task numbers),
#    in predecessor-first (stable topological) order -- Decision 1/2's shared derivation.
#    Populates CLOSURE_SET (membership) and CLOSURE_ORDER (the ordered array). Requires
#    build_ready_set() to have been called first (DISPATCHABLE_SET/DEP_EDGES/DEPENDENTS_OF/
#    READY_REASON populated) and STATE_FILE set.
#
#    Two fixed-point directions, each its own body of work per the plan that added this:
#      UPWARD (predecessors): for every member, pull in any of its dependencies[] that is in
#        DISPATCHABLE_SET, not already a member, and not covered by a closed milestone
#        (Decision 1's closed-milestone exemption, shared with finding (h) above).
#      DOWNWARD (dependents): pull in any DISPATCHABLE_SET task, not yet a member, that
#        declares at least one dependency (an empty dependencies[] task is never a "dependent"
#        of anything and is never pulled in by this direction) where EVERY dependency resolves
#        to terminal, absent, closed-milestone-covered, or already a member, AND AT LEAST ONE
#        dependency is already a member -- that connectivity requirement is what keeps this
#        direction from silently absorbing an unrelated, already-ready task that merely happens
#        to have a single completed dependency of its own.
#    Both directions iterate to a fixed point bounded by DISPATCHABLE_SET's own size (a
#    dependency cycle in specs/state.json can only ever add a finite number of members, never
#    loop the walk itself) -- the visited-set/cycle-termination guard this derivation's own
#    plan requires.
#
#    Decision 1's in-flight-predecessor-only restriction (an implementing/partial member
#    survives only when some other member depends on it, directly or transitively) is applied
#    once the fixed point is reached, via _closure_apply_inflight_restriction(). ─────────────────
declare -A CLOSURE_SET=()
declare -a CLOSURE_ORDER=()

compute_dependency_closure() {
  local seed="$1"
  CLOSURE_SET=()
  CLOSURE_ORDER=()
  local closed_json
  closed_json="$(closed_milestone_task_ids_json)"
  local -A _closure_closed=()
  local cid
  while IFS= read -r cid; do
    [ -z "$cid" ] && continue
    _closure_closed["$cid"]=1
  done < <(jq -r '.[]?' <<< "$closed_json" 2>/dev/null)

  local s
  for s in $seed; do
    [ -z "$s" ] && continue
    CLOSURE_SET["$s"]=1
  done

  local changed=true guard=0 guard_max=$(( ${#DISPATCHABLE_SET[@]} + 10 ))
  local m d t td reason all_resolved connected
  local -a deps tdeps
  while $changed && [ "$guard" -lt "$guard_max" ]; do
    changed=false
    guard=$((guard + 1))
    # Upward: predecessors of current members.
    for m in "${!CLOSURE_SET[@]}"; do
      deps=()
      IFS=',' read -ra deps <<< "${DEP_EDGES[$m]:-}"
      for d in "${deps[@]}"; do
        [ -z "$d" ] && continue
        [ -n "${CLOSURE_SET[$d]:-}" ] && continue
        [ -z "${DISPATCHABLE_SET[$d]:-}" ] && continue
        [ -n "${_closure_closed[$d]:-}" ] && continue
        CLOSURE_SET["$d"]=1
        changed=true
      done
    done
    # Downward: dependents of current members, within DISPATCHABLE_SET.
    for t in "${!DISPATCHABLE_SET[@]}"; do
      [ -n "${CLOSURE_SET[$t]:-}" ] && continue
      [ -z "${DEP_EDGES[$t]:-}" ] && continue
      tdeps=()
      IFS=',' read -ra tdeps <<< "${DEP_EDGES[$t]}"
      all_resolved=true
      connected=false
      for td in "${tdeps[@]}"; do
        [ -z "$td" ] && continue
        if [ -n "${CLOSURE_SET[$td]:-}" ]; then
          connected=true
          continue
        fi
        if [ -n "${_closure_closed[$td]:-}" ]; then
          continue
        fi
        reason="$(task_readiness_reason "$td")"
        if [[ "$reason" == terminal:* || "$reason" == "absent" ]]; then
          continue
        fi
        all_resolved=false
        break
      done
      if [ "$all_resolved" = true ] && [ "$connected" = true ]; then
        CLOSURE_SET["$t"]=1
        changed=true
      fi
    done
  done

  _closure_apply_inflight_restriction

  local -a ordered_nodes=()
  mapfile -t ordered_nodes < <(printf '%s\n' "${!CLOSURE_SET[@]}" | sort -n)
  CLOSURE_ORDER=()
  local line cyc_excluded_any=false
  local -a cyc_excluded=()
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    case "$line" in
      __CYCLE_EXCLUDE__:*)
        cyc_excluded+=("${line#__CYCLE_EXCLUDE__:}")
        cyc_excluded_any=true
        ;;
      *)
        CLOSURE_ORDER+=("$line")
        ;;
    esac
  done < <(_closure_order_predecessor_first "${ordered_nodes[@]}")
  if [ "$cyc_excluded_any" = true ]; then
    local ex
    for ex in "${cyc_excluded[@]}"; do
      unset "CLOSURE_SET[$ex]"
    done
    # A cycle-exclusion removal can orphan an otherwise-legitimate dependent of a cycle member
    # (one that is not itself part of the cycle) -- re-run the prune/reorder once more so that
    # cascade is caught too, exactly as a hold/blocked predecessor's cascade already is above.
    _closure_apply_inflight_restriction
    ordered_nodes=()
    mapfile -t ordered_nodes < <(printf '%s\n' "${!CLOSURE_SET[@]}" | sort -n)
    CLOSURE_ORDER=()
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      case "$line" in
        __CYCLE_EXCLUDE__:*) : ;; # a stable DAG after one real cycle removal; ignore any residual
        *) CLOSURE_ORDER+=("$line") ;;
      esac
    done < <(_closure_order_predecessor_first "${ordered_nodes[@]}")
  fi
}

# ── _closure_apply_inflight_restriction(): internal. Mutates CLOSURE_SET in place to a fixed
#    point, applying two distinct removal rules each pass (both can cascade into the other, so
#    they share one fixed-point loop rather than two sequential ones):
#
#    (a) Decision 1's in-flight-predecessor-only restriction: a member whose own status reads
#        `status:implementing` or `status:partial` (via task_readiness_reason(), populated by
#        build_ready_set()) survives only if it has a dependent -- direct or transitive, over
#        the REAL dependency graph, not restricted to CLOSURE_SET membership of the intermediate
#        hops -- inside CLOSURE_SET.
#    (b) The task description's own definition of "dependency-closed": every surviving member's
#        dependencies[] must resolve to terminal, absent, closed-milestone-covered, or another
#        surviving CLOSURE_SET member. A seed member whose predecessor is hold/blocked/
#        roadmap_ext_blocked (never added to CLOSURE_SET by the upward pull, since that
#        predecessor is outside DISPATCHABLE_SET) therefore cascades its own exclusion here --
#        "a hold predecessor excluded [also excludes] its dependent", keeping the final set
#        closed per Decision 1's own framing.
#
#    A removal can only ever shrink the set, so this always terminates. ───────────────────────────
_closure_apply_inflight_restriction() {
  local changed=true
  local m reason
  local -a closed_ids=()
  local -A closed_lookup=()
  mapfile -t closed_ids < <(jq -r '.[]?' <<< "$(closed_milestone_task_ids_json)" 2>/dev/null)
  local cid
  for cid in "${closed_ids[@]}"; do
    [ -z "$cid" ] && continue
    closed_lookup["$cid"]=1
  done
  while [ "$changed" = true ]; do
    changed=false
    # (a) in-flight predecessor-only restriction
    for m in "${!CLOSURE_SET[@]}"; do
      reason="$(task_readiness_reason "$m")"
      if [ "$reason" = "status:implementing" ] || [ "$reason" = "status:partial" ]; then
        if ! _closure_has_in_set_dependent "$m"; then
          unset 'CLOSURE_SET[$m]'
          changed=true
        fi
      fi
    done
    # (a2) a member that is itself OUTSIDE DISPATCHABLE_SET (terminal, or
    # hold/blocked/roadmap_ext_blocked) is never itself dispatchable, regardless of its own
    # dependencies[] -- the upward/downward pulls never ADD such a member (both gate on
    # DISPATCHABLE_SET membership), but a raw SEED member bypasses that gate entirely (the seed
    # is admitted unconditionally in compute_dependency_closure() above), so a seed member that
    # is itself e.g. `blocked` with no declared dependencies at all (which rule (b) below would
    # never catch, having nothing to find unresolved) must be removed here instead.
    for m in "${!CLOSURE_SET[@]}"; do
      [ -n "${DISPATCHABLE_SET[$m]:-}" ] && continue
      unset 'CLOSURE_SET[$m]'
      changed=true
    done
    # (b) dependency-closed definition: drop a member with an unresolved dependency
    local -a deps=()
    local d ok dreason
    for m in "${!CLOSURE_SET[@]}"; do
      deps=()
      IFS=',' read -ra deps <<< "${DEP_EDGES[$m]:-}"
      ok=true
      for d in "${deps[@]}"; do
        [ -z "$d" ] && continue
        [ -n "${CLOSURE_SET[$d]:-}" ] && continue
        [ -n "${closed_lookup[$d]:-}" ] && continue
        dreason="$(task_readiness_reason "$d")"
        if [[ "$dreason" == terminal:* || "$dreason" == "absent" ]]; then
          continue
        fi
        ok=false
        break
      done
      if [ "$ok" = false ]; then
        unset 'CLOSURE_SET[$m]'
        changed=true
      fi
    done
  done
}

# ── _closure_has_in_set_dependent(): internal. True iff some member of CLOSURE_SET (any
#    distance away) is a transitive dependent of $1, walking DEPENDENTS_OF over the REAL graph
#    (never restricted to nodes already in CLOSURE_SET -- the chain connecting $1 to the
#    in-set dependent need not itself be fully in-set). The local `visited` set bounds the walk
#    to at most the total number of DEPENDENTS_OF entries, so a dependency cycle terminates
#    rather than looping. ──────────────────────────────────────────────────────────────────────
_closure_has_in_set_dependent() {
  local start="$1"
  local -A visited=()
  local -a queue=("$start")
  visited["$start"]=1
  local cur dep
  local -a dependents
  while [ "${#queue[@]}" -gt 0 ]; do
    cur="${queue[0]}"
    queue=("${queue[@]:1}")
    dependents=()
    IFS=',' read -ra dependents <<< "${DEPENDENTS_OF[$cur]:-}"
    for dep in "${dependents[@]}"; do
      [ -z "$dep" ] && continue
      if [ -z "${visited[$dep]:-}" ]; then
        visited["$dep"]=1
        queue+=("$dep")
        if [ -n "${CLOSURE_SET[$dep]:-}" ]; then
          return 0
        fi
      fi
    done
  done
  return 1
}

# ── _closure_order_predecessor_first(): internal. Args are the closure's members (any order).
#    Prints them one per line in predecessor-first (stable topological) order over the intra-set
#    DEP_EDGES, ties broken by ascending task number -- Kahn's algorithm, always picking the
#    smallest zero-indegree node still unemitted. DETERMINISTIC EXCLUSION for a leftover cycle
#    among intra-set edges (a malformed specs/state.json a prior write-time cycle refusal should
#    have already prevented, but this walk stays defensive against it regardless, per this
#    derivation's own cycle-termination requirement): a node that is never reachable via
#    zero-indegree selection is part of a cycle and is REMOVED from CLOSURE_SET (the global
#    membership set this function's caller populated) rather than printed -- no predecessor-first
#    order exists for a cyclic subgraph, so silently falling back to ascending order would
#    mislabel a malformed pair as a valid dependency-closed sequence. ──────────────────────────
_closure_order_predecessor_first() {
  # Compact out empty arguments before any associative-array subscripting below. A caller that
  # builds its node list with `printf '%s\n' "${!SOME_SET[@]}"` over an EMPTY set still emits one
  # empty line (printf reuses its format once with no arguments), so an empty closure arrives
  # here as a single empty-string "node"; `indeg[""]=0` is then a hard `bad array subscript`
  # error, not a silent no-op. An empty string is never a task number, so dropping it here is
  # strictly a guard, never a filter on real members.
  # The zero-indegree selection below picks the first eligible node in ARGUMENT order, so the
  # ascending tie-break this function's header promises holds only if the argument list is itself
  # ascending. Every current caller pre-sorts (`sort -n`/`sort -n -u`), so sorting again here
  # changes no production output; it makes the documented contract self-enforcing rather than
  # caller-dependent, so "any order" in the header above is true as written.
  local -a nodes=()
  local __n
  while IFS= read -r __n; do
    [ -n "$__n" ] && nodes+=("$__n")
  done < <(printf '%s\n' "$@" | grep -v '^$' | sort -n)
  if [ "${#nodes[@]}" -eq 0 ]; then
    return 0
  fi
  local -A indeg=()
  local -A dependents_csv=()
  local n d
  for n in "${nodes[@]}"; do
    indeg["$n"]=0
    dependents_csv["$n"]=""
  done
  local -a deps
  for n in "${nodes[@]}"; do
    deps=()
    IFS=',' read -ra deps <<< "${DEP_EDGES[$n]:-}"
    for d in "${deps[@]}"; do
      [ -z "$d" ] && continue
      [ -n "${indeg[$d]+x}" ] || continue
      indeg["$n"]=$(( indeg["$n"] + 1 ))
      if [ -z "${dependents_csv[$d]}" ]; then
        dependents_csv["$d"]="$n"
      else
        dependents_csv["$d"]="${dependents_csv[$d]},$n"
      fi
    done
  done
  local -A emitted=()
  local remaining=${#nodes[@]}
  local safety=$(( remaining + 1 ))
  local picked dc
  local -a dcsv
  while [ "$remaining" -gt 0 ] && [ "$safety" -gt 0 ]; do
    safety=$((safety - 1))
    picked=""
    for n in "${nodes[@]}"; do
      [ -n "${emitted[$n]:-}" ] && continue
      if [ "${indeg[$n]}" -eq 0 ]; then
        picked="$n"
        break
      fi
    done
    if [ -z "$picked" ]; then
      # A cycle among the remaining nodes. Printed with a sentinel prefix (never raw) because
      # this function's own stdout is consumed through a process-substitution subshell by its
      # caller below -- an `unset CLOSURE_SET[...]` issued from inside that subshell would never
      # propagate back to the parent shell's CLOSURE_SET. The caller strips this prefix and
      # performs the actual CLOSURE_SET removal itself, in its own (non-subshell) scope.
      for n in "${nodes[@]}"; do
        [ -n "${emitted[$n]:-}" ] && continue
        printf '__CYCLE_EXCLUDE__:%s\n' "$n"
        emitted["$n"]=1
        remaining=$((remaining - 1))
      done
      break
    fi
    printf '%s\n' "$picked"
    emitted["$picked"]=1
    remaining=$((remaining - 1))
    dcsv=()
    IFS=',' read -ra dcsv <<< "${dependents_csv[$picked]}"
    for dc in "${dcsv[@]}"; do
      [ -z "$dc" ] && continue
      indeg["$dc"]=$(( indeg["$dc"] - 1 ))
    done
  done
}

# ── dependency_closure_capped(): the closure-preserving cap entry point. $1 is the cap, the
#    remainder are the seed task numbers (same shape compute_dependency_closure() takes).
#    Truncates CLOSURE_ORDER to the first $1 entries -- always safe against orphaning an
#    ordinary dependent, because predecessor-first order guarantees every member's intra-set
#    predecessors sit at strictly earlier positions, so a prefix of any length is itself closed
#    under "every included dependent's included predecessors stay included" -- then RE-APPLIES
#    _closure_apply_inflight_restriction() over just the trimmed set, because truncation can
#    still orphan an implementing/partial member's sole in-set justification (the dependent that
#    justified it under Decision 1 may itself have been the entry trimmed away). Prints the
#    final, re-closed set in its original (already predecessor-first) relative order. ───────────
dependency_closure_capped() {
  local cap="$1"
  shift
  compute_dependency_closure "$*"
  if [ "${#CLOSURE_ORDER[@]}" -le "$cap" ]; then
    printf '%s\n' "${CLOSURE_ORDER[@]}"
    return 0
  fi
  local -a trimmed=("${CLOSURE_ORDER[@]:0:$cap}")
  CLOSURE_SET=()
  local n
  for n in "${trimmed[@]}"; do
    CLOSURE_SET["$n"]=1
  done
  _closure_apply_inflight_restriction
  for n in "${trimmed[@]}"; do
    [ -n "${CLOSURE_SET[$n]:-}" ] && printf '%s\n' "$n"
  done
}
