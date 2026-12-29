#!/usr/bin/env bash
# gate-evidence-lib.sh - The single home of the gate-evidence verdict rule: given a state file,
# decide for each roadmap goal and each roadmap milestone whether that entry's `gate` prose is
# met by its own AUTHORED, EXECUTABLE evidence.
#
# The question this answers, and the one it deliberately does not: derived done-ness counts
# batches, and a `gate` states in prose what closing the entry actually requires. Those two can
# disagree -- an entry whose every batch is terminal can still carry a gate naming a condition no
# member established. `milestone-maturity-lib.sh`'s own predicate says so explicitly: it "never
# verifies that the free-prose `gate` field is semantically satisfied". This library is the check
# of that remaining distance, and it reads only what an author wrote in the entry's own
# `gate_evidence[]` -- never the gate prose itself, and never member state.
#
# This file is SOURCED, never executed: it sets no shell options a caller inherits, defines
# functions only, and never calls `exit`. A missing or unparseable input degrades to an
# empty/undecided result, never a terminated caller. Internal helpers are prefixed `_gel_`.
#
# WHY THE EVIDENCE IS AUTHORED, NOT DERIVED
# ------------------------------------------
# `gate_evidence` lives on the same object as the `gate` it evidences, which is what makes it
# survive the entry closing. Every member-derived alternative fails exactly there: the roadmap
# closing convention drops a closed milestone's completed member ids, so a verdict resting on
# member landing proof or member summary existence would go undecidable precisely when the entry
# became most complete. See context/standards/repo-level-declarations.md for the full decision
# record and each rejected alternative on its own merits.
#
# THE EXECUTION CONTRACT IS BORROWED, NOT INVENTED
# -------------------------------------------------
# The bounded-probe posture below is `scripts/lib/derived-artifact-probe-lib.sh`'s, copied in
# shape: `( cd "$repo_root" && timeout "$BOUND" bash -c "$cmd" )`, output discarded, exit code
# captured, 124 reported as a named timeout. This library does NOT call that one: its entries come
# from `.claude-extensions.json`'s `derived_artifact_probes` key, a different declaration point
# with no per-roadmap-entry addressing. The mechanism is shared; the declaration is not. The bound
# is declared here as its own named constant rather than reaching into that library's.
#
# THE THREE VERDICTS
# -------------------
#   met               `gate_evidence` is non-empty and EVERY probe exited 0.
#   unmet             `gate_evidence` is non-empty and AT LEAST ONE probe exited non-zero or
#                     timed out.
#   cannot-determine  Anything else, always carrying one of the named reasons below.
#
# Named `cannot-determine` reasons (a verdict never carries an unnamed one):
#   no_gate                the entry declares no `gate`, so there is nothing to evidence
#   no_authored_evidence   the entry declares a `gate` but no usable `gate_evidence`
#   malformed_evidence     every declared element was dropped as malformed
#   probe_timed_out        every probe that finished passed, but one or more exceeded the
#                          bound, so the gate is undetermined rather than false
#
# A `cannot-determine` is STRUCTURALLY INCAPABLE of rendering as `met`: `gate_evidence_evaluate`
# is the single producer of a verdict string, it has no fallthrough path from an undecided state
# to `met`, and an unrecognised internal state resolves to `cannot-determine` with a reason
# rather than to a pass. This is the same fail-loud-not-silent direction the bounded runner takes
# on a timeout: a check that did not demonstrably succeed is never reported as success.
#
# Consumers (all MUST source this file, never re-implement any part of its algorithm):
#   - scripts/check-gate-evidence.sh (the advisory CLI, human report plus --json stream)
#   - scripts/milestone-review-handoff.sh (carries the verdict for a goal and each of its member
#     milestones into the drafted goal review handoff, as rendered evidence the operator weighs;
#     it gates on none of it, and the placement of its fetch after every skip arm in that
#     script's goal loop is what makes the non-gating property structural)

# Single named bound. An authored `check_command` is build-free by the author's own declaration,
# so this is headroom against incidental slowness, not a budget for a genuinely slow command.
#
# Exceeding it is a WARNING, not a gate failure. A timeout says the probe did not finish; it is
# never evidence that the clause is false, so it cannot stand in for one. Such a probe is counted
# on GATE_EVIDENCE_PROBES_TIMED_OUT and rostered on GATE_EVIDENCE_TIMED_OUT_CLAUSES, apart from
# genuine failures, and -- when nothing else failed -- yields `cannot-determine`
# (reason `probe_timed_out`). That verdict is structurally incapable of rendering as `met`, so a
# probe that did not demonstrably succeed is still never reported as success. A genuine failure
# anywhere decides `unmet` first, since that IS evidence a clause is false.
GATE_EVIDENCE_TIMEOUT_SECONDS=30

# The maxItems ceiling context/schemas/state-schema.json declares for the field. Stated here so a
# caller can report an over-long array without re-reading the schema; the library itself reads and
# runs whatever is present rather than refusing at the boundary, because a schema-invalid state
# file is validate-state.sh's finding to report, not this advisory surface's.
# shellcheck disable=SC2034  # result variable, read by the sourcing caller
GATE_EVIDENCE_MAX_ITEMS=12

# ─── _gel_load_entries <state_file> <kind> ─────────────────────────────────────────────────────
# Internal helper, not part of the exported contract. Prints a compact JSON array of normalized
# entries for <kind> (`goal` or `milestone`), each `{id, kind, gate, gate_evidence}`. Prints "[]"
# and returns 0 for every absence case (missing file, missing jq, invalid JSON, absent layer).
#
# A bare-string `primary_goals` item is SKIPPED via `select(type == "object")`, matching
# validate-state.sh's own goal-shape convention: a bare string is a permanently valid entry shape
# that declares no id and no gate, so it is not an entry this check can address at all.
_gel_load_entries() {
  local state_file="$1" kind="$2"

  if [ ! -f "$state_file" ] || ! command -v jq >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi
  if ! jq -e . "$state_file" >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi

  local filter
  case "$kind" in
    goal)
      filter='[(.primary_goals // [])[] | select(type == "object")
               | {id: (.id // ""), kind: "goal", gate: (.gate // ""),
                  gate_evidence: (.gate_evidence // [])}]'
      ;;
    milestone)
      filter='[(.roadmap_milestones // [])[] | select(type == "object")
               | {id: (.id // ""), kind: "milestone", gate: (.gate // ""),
                  gate_evidence: (.gate_evidence // [])}]'
      ;;
    *)
      echo "[]"
      return 0
      ;;
  esac

  local out
  out="$(jq -c "$filter" "$state_file" 2>/dev/null)"
  if [ -z "$out" ]; then
    echo "[]"
    return 0
  fi
  echo "$out"
  return 0
}

# gate_evidence_entries <state_file>
# Prints a compact JSON array of every addressable roadmap entry, goals first then milestones, in
# each layer's own array order. Each element is `{id, kind, gate, gate_evidence}`. Always
# returns 0; an absent layer contributes nothing rather than failing the read.
gate_evidence_entries() {
  local state_file="${1:?gate_evidence_entries: state_file required}"

  local goals milestones combined
  goals="$(_gel_load_entries "$state_file" goal)"
  milestones="$(_gel_load_entries "$state_file" milestone)"

  combined="$(jq -c -n --argjson g "$goals" --argjson m "$milestones" '$g + $m' 2>/dev/null)"
  if [ -z "$combined" ]; then
    echo "[]"
    return 0
  fi
  echo "$combined"
  return 0
}

# gate_evidence_validate <entry_json> <entry_label>
# Prints a compact JSON array of the VALIDATED `gate_evidence` elements of <entry_json>: those
# whose `clause` and `check_command` are both present, both strings, and both non-empty. A
# malformed element is DROPPED with one named WARNING line on stderr per dropped element -- never
# aborting the read, the same posture derived-artifact-probe-lib.sh takes on its own declaration.
#
# Sets GATE_EVIDENCE_DROPPED to the number of elements dropped, so a caller can distinguish
# "nothing was declared" from "everything declared was malformed" -- the distinction between the
# `no_authored_evidence` and `malformed_evidence` reasons. Always returns 0.
gate_evidence_validate() {
  local entry_json="${1:?gate_evidence_validate: entry_json required}"
  local entry_label="${2:-<unnamed>}"

  GATE_EVIDENCE_DROPPED=0

  local raw count
  raw="$(echo "$entry_json" | jq -c '.gate_evidence // [] | if (type == "array") then . else [] end' 2>/dev/null)"
  [ -z "$raw" ] && raw="[]"
  count="$(echo "$raw" | jq 'length' 2>/dev/null)"
  case "$count" in ''|*[!0-9]*) count=0 ;; esac
  if [ "$count" -eq 0 ]; then
    echo "[]"
    return 0
  fi

  local validated="[]"
  local i element clause check_command
  for ((i = 0; i < count; i++)); do
    element="$(echo "$raw" | jq -c ".[$i]" 2>/dev/null)"
    [ -z "$element" ] && element="null"

    clause=""
    check_command=""
    if echo "$element" | jq -e 'type == "object"' >/dev/null 2>&1; then
      if echo "$element" | jq -e '.clause | type == "string"' >/dev/null 2>&1; then
        clause="$(echo "$element" | jq -r '.clause' 2>/dev/null)"
      fi
      if echo "$element" | jq -e '.check_command | type == "string"' >/dev/null 2>&1; then
        check_command="$(echo "$element" | jq -r '.check_command' 2>/dev/null)"
      fi
    fi

    if [ -n "$clause" ] && [ -n "$check_command" ]; then
      validated="$(echo "$validated" | jq -c --arg c "$clause" --arg cc "$check_command" \
        '. + [{clause: $c, check_command: $cc}]' 2>/dev/null)"
      [ -z "$validated" ] && validated="[]"
    else
      GATE_EVIDENCE_DROPPED=$((GATE_EVIDENCE_DROPPED + 1))
      echo "WARNING: gate-evidence-lib.sh: dropping malformed gate_evidence element at index ${i} of entry '${entry_label}' -- clause and check_command are both required, both strings, both non-empty." >&2
    fi
  done

  echo "$validated"
  return 0
}

# gate_evidence_run_probe <repo_root> <check_command>
# Runs ONE authored command under the bound, cwd <repo_root>, output discarded. Returns the
# command's own exit status (124 on timeout). This is the only place a probe is executed.
gate_evidence_run_probe() {
  local repo_root="${1:?gate_evidence_run_probe: repo_root required}"
  local check_command="${2:?gate_evidence_run_probe: check_command required}"

  local rc=0
  ( cd "$repo_root" && timeout "${GATE_EVIDENCE_TIMEOUT_SECONDS}" bash -c "$check_command" ) \
    >/dev/null 2>&1 || rc=$?
  return "$rc"
}

# gate_evidence_clause_segments <gate_string>
# Prints the gate's clause-segment count: a coarse split on sentence and conjunction boundaries.
#
# THIS NUMBER NEVER CHANGES A VERDICT. It is printed beside the probe count as a DISCLOSURE, so
# that evidence thinner than the gate it claims to cover is visible to a reader. It is
# deliberately not compared against the probe count by any threshold: both candidate thresholds
# (a probe-per-segment floor, and a fractional-coverage floor) were measured against the live
# corpus of authored gates and behave unevenly across it, because a single probe can legitimately
# settle several segments at once while an elaborate gate can decompose into segments no author
# would evidence separately. A threshold would therefore manufacture findings on well-evidenced
# entries and miss thin evidence on terse ones. Disclosure reports the same information without
# asserting a conclusion the measurement does not support.
gate_evidence_clause_segments() {
  local gate="${1:-}"

  if [ -z "$gate" ]; then
    echo 0
    return 0
  fi

  local n
  n="$(printf '%s' "$gate" \
    | sed -e 's/[.;]/\n/g' -e 's/\(^\| \)and \|\(^\| \)plus \|, / \n/g' \
    | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
    | grep -c '[A-Za-z]' 2>/dev/null)"
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  [ "$n" -lt 1 ] && n=1
  echo "$n"
  return 0
}

# gate_evidence_evaluate <repo_root> <state_file> <entry_json>
# THE SINGLE PRODUCER OF A VERDICT STRING. Sets the following, always returning 0:
#
#   GATE_EVIDENCE_VERDICT         `met`, `unmet` or `cannot-determine` -- nothing else
#   GATE_EVIDENCE_REASON          empty on `met`/`unmet`; else one of `no_gate`,
#                                 `no_authored_evidence`, `malformed_evidence`
#   GATE_EVIDENCE_PROBES_RUN      count of probes actually executed
#   GATE_EVIDENCE_PROBES_FAILED   count of those that exited non-zero or timed out
#   GATE_EVIDENCE_FAILING_CLAUSES newline-separated `clause (exit N)` lines, empty when none
#   GATE_EVIDENCE_SEGMENTS        the gate's clause-segment count (disclosure only)
#
# There is NO path in this function from an undecided state to `met`: `met` is assigned once, in
# one branch, guarded by both "evidence was validated" and "zero probes failed". Every other
# outcome -- including an internal state this function does not recognise -- resolves to
# `cannot-determine` with a named reason.
gate_evidence_evaluate() {
  local repo_root="${1:?gate_evidence_evaluate: repo_root required}"
  local state_file="${2:?gate_evidence_evaluate: state_file required}"
  local entry_json="${3:?gate_evidence_evaluate: entry_json required}"

  GATE_EVIDENCE_VERDICT="cannot-determine"
  GATE_EVIDENCE_REASON="no_authored_evidence"
  GATE_EVIDENCE_PROBES_RUN=0
  GATE_EVIDENCE_PROBES_FAILED=0
  GATE_EVIDENCE_PROBES_TIMED_OUT=0
  GATE_EVIDENCE_FAILING_CLAUSES=""
  GATE_EVIDENCE_TIMED_OUT_CLAUSES=""
  GATE_EVIDENCE_SEGMENTS=0

  local entry_id gate
  entry_id="$(echo "$entry_json" | jq -r '.id // ""' 2>/dev/null)"
  gate="$(echo "$entry_json" | jq -r '.gate // ""' 2>/dev/null)"

  GATE_EVIDENCE_SEGMENTS="$(gate_evidence_clause_segments "$gate")"

  # A gate is what evidence evidences. With no gate there is no condition to check, which is a
  # distinct state from a gate whose evidence is merely absent -- and reporting it as a pass would
  # be the exact silent-success failure this library exists to avoid.
  if [ -z "$gate" ]; then
    GATE_EVIDENCE_VERDICT="cannot-determine"
    GATE_EVIDENCE_REASON="no_gate"
    # shellcheck disable=SC2034  # result variable, read by the sourcing caller
    GATE_EVIDENCE_SEGMENTS=0
    return 0
  fi

  local validated declared_count validated_count
  validated="$(gate_evidence_validate "$entry_json" "$entry_id")"
  [ -z "$validated" ] && validated="[]"
  declared_count="$(echo "$entry_json" | jq '(.gate_evidence // []) | if (type == "array") then length else 0 end' 2>/dev/null)"
  case "$declared_count" in ''|*[!0-9]*) declared_count=0 ;; esac
  validated_count="$(echo "$validated" | jq 'length' 2>/dev/null)"
  case "$validated_count" in ''|*[!0-9]*) validated_count=0 ;; esac

  if [ "$validated_count" -eq 0 ]; then
    GATE_EVIDENCE_VERDICT="cannot-determine"
    if [ "$declared_count" -gt 0 ]; then
      # Something was declared and all of it was dropped: a distinguishable authoring error,
      # reported as its own reason rather than collapsed into "nothing was authored".
      GATE_EVIDENCE_REASON="malformed_evidence"
    else
      GATE_EVIDENCE_REASON="no_authored_evidence"
    fi
    return 0
  fi

  local i clause check_command probe_rc failed=0 timed_out=0
  for ((i = 0; i < validated_count; i++)); do
    clause="$(echo "$validated" | jq -r ".[$i].clause" 2>/dev/null)"
    check_command="$(echo "$validated" | jq -r ".[$i].check_command" 2>/dev/null)"

    probe_rc=0
    gate_evidence_run_probe "$repo_root" "$check_command" || probe_rc=$?
    GATE_EVIDENCE_PROBES_RUN=$((GATE_EVIDENCE_PROBES_RUN + 1))

    if [ "$probe_rc" -eq 124 ]; then
      # A timeout is a WARNING, never a gate failure: the bound is headroom against incidental
      # slowness, so exceeding it says the probe did not finish -- never that the clause is
      # false. Counted apart from $failed, and surfaced on its own roster.
      timed_out=$((timed_out + 1))
      GATE_EVIDENCE_TIMED_OUT_CLAUSES="${GATE_EVIDENCE_TIMED_OUT_CLAUSES}${clause} (exit 124, timed out after ${GATE_EVIDENCE_TIMEOUT_SECONDS}s)"$'\n'
    elif [ "$probe_rc" -ne 0 ]; then
      failed=$((failed + 1))
      GATE_EVIDENCE_FAILING_CLAUSES="${GATE_EVIDENCE_FAILING_CLAUSES}${clause} (exit ${probe_rc})"$'\n'
    fi
  done
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GATE_EVIDENCE_PROBES_FAILED="$failed"
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GATE_EVIDENCE_PROBES_TIMED_OUT="$timed_out"

  # A genuine failure decides first: it is evidence the clause is false, which a timeout is not.
  if [ "$failed" -gt 0 ]; then
    GATE_EVIDENCE_VERDICT="unmet"
    GATE_EVIDENCE_REASON=""
    return 0
  fi
  # Every probe that finished passed, but at least one did not finish. This is NOT `met` (the
  # bound's own fail-loud direction: a check that did not demonstrably succeed is never reported
  # as success) and NOT `unmet` (nothing showed a clause false) -- it is undetermined.
  if [ "$timed_out" -gt 0 ]; then
    GATE_EVIDENCE_VERDICT="cannot-determine"
    GATE_EVIDENCE_REASON="probe_timed_out"
    return 0
  fi
  if [ "$GATE_EVIDENCE_PROBES_RUN" -gt 0 ]; then
    GATE_EVIDENCE_VERDICT="met"
    GATE_EVIDENCE_REASON=""
    return 0
  fi

  # Unreachable by construction: validated_count > 0 means at least one probe ran, so one of the
  # two branches above decided. Kept as the explicit floor that an unrecognised state resolves to
  # cannot-determine with a reason -- never to met.
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GATE_EVIDENCE_VERDICT="cannot-determine"
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GATE_EVIDENCE_REASON="no_authored_evidence"
  return 0
}
