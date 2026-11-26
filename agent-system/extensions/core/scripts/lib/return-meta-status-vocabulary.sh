#!/usr/bin/env bash
# return-meta-status-vocabulary.sh - Single source of truth for the canonical .return-meta.json
# STATUS vocabulary (the field consumed by orchestrate-recover-outcome.sh, validate-return-meta.sh,
# and lint-agent-contracts.sh's Check E) -- a different, narrower enum than the task-level
# vocabulary below.
#
# ─── THE TRAP THIS FILE EXISTS TO AVOID ────────────────────────────────────────────────────────
# scripts/lib/status-vocabulary.sh is the 13-value TASK-LEVEL enum for
# specs/state.json `.active_projects[].status` (not_started, researching, researched, planning,
# planned, implementing, pr_ready, completed, blocked, abandoned, partial, expanded, hold). It contains
# "completed" AS A VALID MEMBER, by design -- a task legitimately reaches state.json status
# "completed". Sourcing THAT file for .return-meta.json purposes is the exact defect this library
# exists to prevent: it would yield a lint/validator that ACCEPTS "status": "completed" in a
# .return-meta.json file, which is precisely the value context/formats/return-metadata-file.md
# forbids ("Never use 'completed' - it triggers Claude stop behavior"). The two vocabularies look
# similar by name and share several member strings (researched, planned, implemented, partial,
# blocked) but are NOT the same enum and MUST NOT be conflated or cross-sourced.
#
# context/formats/return-metadata-file.md's status table is the prose source of truth for the
# vocabulary below; this file is its sole executable anchor, extracted verbatim from
# validate-return-meta.sh (the array at :175, the forbidden-value message at :183) and
# orchestrate-recover-outcome.sh (the 3-value success subset at :242) so all three consumers --
# plus lint-agent-contracts.sh's Check E -- read one definition instead of four private copies.
#
# Modeled on scripts/lib/phase-heading-patterns.sh's "one sourced shared library, many consumers"
# shape: source-able from either the deployed (.claude/scripts/lib/) or source-store
# (agent-system/extensions/core/scripts/lib/) copy, no side effects at source time (defines
# functions/variables only; does not execute anything).
#
# Usage: `source` this file, then:
#   - Use $RETURN_META_STATUS_VALUES (bash array) directly for iteration/membership loops over the
#     canonical-only 8 (e.g. lint-agent-contracts.sh's Detector A inner loop).
#   - Call `is_return_meta_status <value>` to validate a candidate against the canonical 8 only.
#   - Call `is_return_meta_terminal_status <value>` to validate against the two-tier UNION
#     (canonical 8 OR a registered extension-local value) -- this is what validate-return-meta.sh's
#     Check 2 and lint-agent-contracts.sh's Check E Detector A actually call.
#   - Call `return_meta_extension_terminal_statuses` to enumerate every currently-registered
#     extension-local value (one per line, sorted, deduped), and
#     `is_return_meta_extension_terminal_status <value>` to test registry membership alone.
#   - Use $RETURN_META_SUCCESS_STATUSES (bash array), or call
#     `is_return_meta_success_status <value>` for the canonical-only 3-value success subset.
#   - Call `is_return_meta_recovered_success_status <value>` for the recovery arm's actual need
#     (canonical-3 OR registered) -- orchestrate-recover-outcome.sh's success-arm guard.
#   - Use $RETURN_META_FORBIDDEN_STATUS and $RETURN_META_FORBIDDEN_STATUS_MESSAGE for the
#     "completed" rejection, worded byte-identically to validate-return-meta.sh's existing message
#     so no consumer re-words it independently. No registry declaration can ever admit "completed"
#     -- see the Two-tier vocabulary section below.

# ─── Closed .return-meta.json status enum (8 values) ───────────────────────────────────────────
# Copied verbatim from validate-return-meta.sh:175 -- not re-derived. Order preserved so a manual
# diff between the two is trivial.
RETURN_META_STATUS_VALUES=(
  "in_progress"
  "researched"
  "planned"
  "implemented"
  "needs_research"
  "partial"
  "failed"
  "blocked"
)

# ─── Forbidden value ────────────────────────────────────────────────────────────────────────────
# "completed" is deliberately NOT a member of RETURN_META_STATUS_VALUES above. It IS a legitimate
# member of the unrelated task-level scripts/lib/status-vocabulary.sh enum -- see the file header
# trap warning. The message text is copied verbatim from validate-return-meta.sh:183.
# shellcheck disable=SC2034  # Exported public contract: read by validate-return-meta.sh and
# orchestrate-cycle-postflight.sh (both source this file), not locally unused.
RETURN_META_FORBIDDEN_STATUS="completed"
# shellcheck disable=SC2034  # Same as above.
RETURN_META_FORBIDDEN_STATUS_MESSAGE="status value is 'completed', which is explicitly forbidden (triggers Claude stop behavior) -- use 'implemented' instead"

# ─── Success-outcome subset (3 values) ─────────────────────────────────────────────────────────
# Copied verbatim from orchestrate-recover-outcome.sh:242's success case arm. This is a
# DELIBERATE SUBSET of RETURN_META_STATUS_VALUES above, not a second independent vocabulary, and
# it stays exactly 3 values. The question of whether an intentional extension-local terminal
# vocabulary (consulted, converted, assembled, description_updated, ...) should count as a
# recovered success is DECIDED, not deferred: see the two-tier model below --
# `is_return_meta_recovered_success_status` is the union predicate the recovery arm calls instead
# of widening this array.
RETURN_META_SUCCESS_STATUSES=(
  "researched"
  "planned"
  "implemented"
)

# ─── Two-tier vocabulary: canonical + registered extension-local terminal statuses ─────────────
# DECIDED (Option (b) of the once-for-the-corpus question this file used to defer): a terminal
# status that is a legitimate dispatch outcome but not a lifecycle-phase name is never added to
# RETURN_META_STATUS_VALUES above. Instead, the OWNING extension declares it in its own
# `manifest.json` under an additive top-level `return_meta_terminal_statuses` key (object:
# value -> one-line rationale string), and every consumer of this library (validate-return-meta.sh
# Check 2, orchestrate-recover-outcome.sh's success arm, lint-agent-contracts.sh's Check E
# Detector A) consults the UNION of the canonical 8 and every declared registry value, via the
# three predicates below. `completed` is excluded from the union unconditionally, at the reader
# (see `return_meta_extension_terminal_statuses` below) and independently again at every
# consumer's own forbidden-value branch -- two barriers, neither reachable by any manifest
# declaration.
#
# THE ROUTE A FIFTH VALUE TAKES: the owning extension adds one entry to its own manifest.json's
# `return_meta_terminal_statuses` object. Nothing else -- no script, library, or validator edit is
# needed; the three predicates below and every consumer already read the registry at call time.
#
# Registry source: `<root>/extensions/*/manifest.json` under BOTH roots, unioned (D3: a status
# value's meaning does not depend on load state) --
#   - the deployed tree:     <repo>/.claude/extensions/*/manifest.json   (loaded extensions only)
#   - the source store:      <repo>/agent-system/extensions/*/manifest.json (all extensions)
# Override both via RETURN_META_EXTENSION_MANIFEST_ROOTS (colon-separated list of root directories,
# each expected to directly contain `*/manifest.json`), for tests.

# ─── return_meta_extension_terminal_statuses ───────────────────────────────────────────────────
# Emits one registered extension-local terminal-status value per line, sorted and deduplicated,
# read from every manifest.json's `return_meta_terminal_statuses` key under both roots (or the
# RETURN_META_EXTENSION_MANIFEST_ROOTS override). All filesystem/glob access happens HERE, inside
# the function body, never at source time -- sourcing this file performs no I/O. A manifest that
# fails to parse (malformed JSON, or `return_meta_terminal_statuses` present but not an object)
# contributes nothing and is skipped; it never aborts the scan or hides its siblings' values. Any
# value equal to "completed" is dropped unconditionally (D5's registry-side barrier) -- no
# manifest declaration can ever admit it, however it is phrased.
return_meta_extension_terminal_statuses() {
  local _rmes_roots=() _rmes_root _rmes_manifest _rmes_repo_root _rmes_keys _rmes_v _rmes_values=()

  if [[ -n "${RETURN_META_EXTENSION_MANIFEST_ROOTS:-}" ]]; then
    local _rmes_saved_ifs="$IFS"
    IFS=':'
    read -r -a _rmes_roots <<< "$RETURN_META_EXTENSION_MANIFEST_ROOTS"
    IFS="$_rmes_saved_ifs"
  else
    _rmes_repo_root="${REPO_ROOT:-}"
    if [[ -z "$_rmes_repo_root" ]]; then
      _rmes_repo_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
    fi
    if [[ -z "$_rmes_repo_root" ]]; then
      _rmes_repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../../.." 2>/dev/null && pwd || true)"
    fi
    if [[ -n "$_rmes_repo_root" ]]; then
      _rmes_roots=(
        "$_rmes_repo_root/.claude/extensions"
        "$_rmes_repo_root/agent-system/extensions"
      )
    fi
  fi

  for _rmes_root in "${_rmes_roots[@]}"; do
    [[ -d "$_rmes_root" ]] || continue
    for _rmes_manifest in "$_rmes_root"/*/manifest.json; do
      [[ -f "$_rmes_manifest" ]] || continue
      _rmes_keys=$(jq -r 'if (.return_meta_terminal_statuses | type) == "object" then (.return_meta_terminal_statuses | keys[]) else empty end' "$_rmes_manifest" 2>/dev/null) || continue
      [[ -z "$_rmes_keys" ]] && continue
      while IFS= read -r _rmes_v; do
        [[ -z "$_rmes_v" ]] && continue
        [[ "$_rmes_v" == "completed" ]] && continue
        _rmes_values+=("$_rmes_v")
      done <<< "$_rmes_keys"
    done
  done

  if [[ "${#_rmes_values[@]}" -gt 0 ]]; then
    printf '%s\n' "${_rmes_values[@]}" | sort -u
  fi

  unset _rmes_roots _rmes_root _rmes_manifest _rmes_repo_root _rmes_keys _rmes_v _rmes_values
  return 0
}

# ─── is_return_meta_extension_terminal_status <value> ──────────────────────────────────────────
# Returns 0 (true) iff <value> is currently a REGISTERED extension-local terminal status (never
# true for a canonical member that happens not to also be registered). "completed" always returns
# false here, even if some manifest declares it, because the reader above already dropped it.
is_return_meta_extension_terminal_status() {
  local candidate="$1" _rmes_v
  while IFS= read -r _rmes_v; do
    [[ -z "$_rmes_v" ]] && continue
    if [[ "$candidate" == "$_rmes_v" ]]; then
      unset _rmes_v
      return 0
    fi
  done < <(return_meta_extension_terminal_statuses)
  unset _rmes_v
  return 1
}

# ─── is_return_meta_terminal_status <value> ────────────────────────────────────────────────────
# Returns 0 (true) iff <value> is EITHER a canonical member (is_return_meta_status) OR a
# registered extension-local terminal status (is_return_meta_extension_terminal_status) -- the
# two-tier union. This is the predicate validate-return-meta.sh's Check 2 and
# lint-agent-contracts.sh's Check E Detector A call; it is never true for "completed" because
# neither tier admits it.
is_return_meta_terminal_status() {
  local candidate="$1"
  is_return_meta_status "$candidate" && return 0
  is_return_meta_extension_terminal_status "$candidate" && return 0
  return 1
}

# ─── is_return_meta_status <value> ─────────────────────────────────────────────────────────────
# Returns 0 (true) iff <value> is exactly one of the eight closed enum values, 1 (false)
# otherwise. Never partial-matches.
is_return_meta_status() {
  local candidate="$1" v
  for v in "${RETURN_META_STATUS_VALUES[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# ─── is_return_meta_success_status <value> ─────────────────────────────────────────────────────
# Returns 0 (true) iff <value> is one of the 3-value success subset, 1 (false) otherwise
# (including for a value that is a member of RETURN_META_STATUS_VALUES but not the success
# subset, e.g. "partial" or "blocked").
is_return_meta_success_status() {
  local candidate="$1" v
  for v in "${RETURN_META_SUCCESS_STATUSES[@]}"; do
    [[ "$candidate" == "$v" ]] && return 0
  done
  return 1
}

# ─── is_return_meta_recovered_success_status <value> ───────────────────────────────────────────
# Returns 0 (true) iff <value> is EITHER a member of the canonical 3-value success subset
# (is_return_meta_success_status) OR a registered extension-local terminal status
# (is_return_meta_extension_terminal_status) -- the recovery arm's actual need ("is this a
# successful terminal outcome") expressed as a union, per D4. This is NOT a widening of
# RETURN_META_SUCCESS_STATUSES, which stays exactly 3 values with its current meaning and test
# assertions intact; orchestrate-recover-outcome.sh's success-arm guard calls this predicate
# instead of is_return_meta_success_status.
is_return_meta_recovered_success_status() {
  local candidate="$1"
  is_return_meta_success_status "$candidate" && return 0
  is_return_meta_extension_terminal_status "$candidate" && return 0
  return 1
}
