#!/usr/bin/env bash
# containment-predicate-lib.sh - Single home of the boundary-correct, trailing-slash-normalizing
# file_scope Containment predicate -- one concrete candidate path tested against one bash array
# of declared scope entries. Modelled structurally on
# scripts/lib/engine-written-state-paths-lib.sh's header style: a contract statement, the
# fail-open posture, and an explicit enumeration of its consumers.
#
# Sourced, never executed; sets no shell options a caller inherits; exports nothing a caller
# must guess at.
#
# Contract: a site's own Containment check widens or narrows nothing by sourcing this file --
# it only stops hand-copying the rule. The rule itself, applied identically at every consumer:
#
#   1. Reduce BOTH the candidate path and each scope entry by stripping every trailing slash
#      ("dir/", "dir//", ... all reduce to "dir") before any comparison below.
#   2. Exact match after that reduction is IN.
#   3. A reduced entry ending in a literal "/**" suffix is a deep-glob prefix: strip the
#      literal "/**", and the candidate is IN if it equals that base OR is a descendant of it
#      (the base itself, every direct child, and every deeper descendant -- nothing outside it).
#   4. The candidate is IN if it is a descendant of the (non-"/**") reduced entry
#      ("$entry/*").
#   5. The candidate is IN if the (non-"/**") reduced entry is itself a descendant of the
#      candidate ("$path/*") -- the reverse, ancestor-of-entry direction. Taken in isolation
#      this clause admits a candidate that is an ancestor directory of a declared entry, which
#      is marginally wider than a pure child test; adopted anyway for parity with both existing
#      bash copies, since it is unreachable for a concrete-file candidate (a real
#      `modified_files`/`files_touched` entry is always a file, never a bare directory one of
#      its own scope entries sits under) and is pinned by a fixture rather than asserted.
#
# This is a SUPERSET of both pre-existing bash copies' normalization (git-commit-phase.sh's
# `is_contained()` and git-commit-scoped.sh's `is_contained_v10()`), and cannot disagree with
# either on any input where they currently agree: `is_contained()` already reduces the ENTRY
# side with the same full `while` loop this library applies to both sides; `is_contained_v10()`
# strips at most one trailing slash from each side. The one documented divergence from both
# existing copies -- this library additionally fully reduces a CANDIDATE path carrying a double
# (or deeper) trailing slash, which neither existing copy normalizes -- is UNREACHABLE from
# either site's real input: every live caller passes a `modified_files`/`files_touched` entry,
# which is always a concrete file path with no trailing slash at all, never a directory
# candidate. Documented here rather than papered over.
#
# Fail-open posture, mirrored at every consumer (not inside this file): a failed `source` of
# this file, or a call to the exported function that errors, must never narrow a site's admitted
# scope below what it admits today. This library implements NO fallback itself -- it cannot,
# since a sourcing failure means code in THIS file never runs at all -- so each consumer site
# keeps its own existing fail-open shape (an empty/absent scope array already disables the whole
# check at every current call site) exactly as it does today.
#
# One exported function:
#
#   containment_predicate_is_contained <candidate_path> <scope_array_name>
#     Returns 0 (true) if <candidate_path> is contained by the scope entries held in the bash
#     array NAMED <scope_array_name> (a nameref parameter -- the caller passes the array's own
#     NAME as a string, e.g. `containment_predicate_is_contained "$f" file_scope_arr`, so each
#     consumer keeps its own differently-named array; this file introduces no array name a
#     caller must adopt). Returns 1 (false) otherwise. Never calls `exit`; never prints.
#
# Consumers (each MUST source this file and call containment_predicate_is_contained, never
# re-hand-copy the predicate rule again):
#   - scripts/orchestrate-cycle-postflight.sh (WORK (h)'s compute_scope_excursions comparison)
#   - scripts/git-commit-scoped.sh (V10's is_contained_v10, delegating its body to this function)
#
# NOT a consumer, by this plan's own Non-Goals: scripts/git-commit-phase.sh. Its own
# `is_contained()` is not in this change's file_scope; migrating it onto this library is a
# disclosed follow-up, not performed here. The corpus therefore holds one shared library plus
# one remaining independent (but behaviorally superset-compatible) hand-copy at that one site.

# containment_predicate_is_contained <candidate_path> <scope_array_name>
# Implements the rule documented in this file's header. All internal locals are
# `_cpl_`-prefixed specifically so a caller's scope-array name (passed as $2 and bound via
# `local -n`) can never collide with one of this function's own variable names.
containment_predicate_is_contained() {
  local _cpl_path="$1"
  local _cpl_scope_name="$2"
  local -n _cpl_scope_ref="$_cpl_scope_name"
  local _cpl_entry _cpl_entry_base

  # Reduce the candidate: strip every trailing slash. Unreachable in practice (see header), but
  # applied unconditionally since it costs nothing and keeps the rule a true superset.
  while [ "${_cpl_path%/}" != "$_cpl_path" ] && [ -n "${_cpl_path%/}" ]; do
    _cpl_path="${_cpl_path%/}"
  done

  for _cpl_entry in "${_cpl_scope_ref[@]}"; do
    # Reduce the entry the same way: "dir/", "dir//" (and deeper) all reduce to "dir". A
    # literal "/**" suffix never ends in a bare "/" so it is left untouched here; the lone "/"
    # entry is left alone rather than reduced to an empty string.
    while [ "${_cpl_entry%/}" != "$_cpl_entry" ] && [ -n "${_cpl_entry%/}" ]; do
      _cpl_entry="${_cpl_entry%/}"
    done

    [ "$_cpl_path" = "$_cpl_entry" ] && return 0

    # Reduced entry ends in a literal "/**": strip the literal suffix and test deep-glob prefix
    # containment against the stripped base (the base itself, its direct children, and every
    # deeper descendant -- nothing outside it).
    _cpl_entry_base="${_cpl_entry%/\*\*}"
    if [ "$_cpl_entry_base" != "$_cpl_entry" ]; then
      case "$_cpl_path" in
        "$_cpl_entry_base"|"$_cpl_entry_base"/*) return 0 ;;
      esac
    fi

    # Child-of-entry.
    case "$_cpl_path" in
      "$_cpl_entry"/*) return 0 ;;
    esac

    # Ancestor-of-entry (reverse direction) -- adopted for parity; see header.
    case "$_cpl_entry" in
      "$_cpl_path"/*) return 0 ;;
    esac
  done

  return 1
}
