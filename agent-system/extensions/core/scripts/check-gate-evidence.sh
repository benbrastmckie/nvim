#!/usr/bin/env bash
# check-gate-evidence.sh - Advisory checker for the repository's own roadmap gates: for each
# primary_goals goal object and each roadmap_milestones entry, decides whether that entry's `gate`
# prose is met by its own authored `gate_evidence[]`, and reports met, unmet, or cannot-determine
# with the evidence it acted on named.
#
# Exists because derived done-ness counts batches while a `gate` states in prose what closing the
# entry actually requires, and those two can disagree. An entry whose every batch is terminal can
# still carry a gate naming a condition no member established. All verdict logic lives in
# scripts/lib/gate-evidence-lib.sh; this script is its CLI and reports what that library decides.
#
# ADVISORY, NOT BLOCKING: this script's own internal failure (a missing dependency, an unreadable
# state.json, an unrecognized argument) exits nonzero; a FINDING -- any unmet or cannot-determine
# verdict -- never does. A caller invoking this at a cycle boundary (see
# orchestrate-conclusion-roadmap.sh) treats the exit code as "did the check itself run", never as
# a verdict to act on. This is the same posture check-working-tree-residue.sh commits to, and it
# is deliberate: a false "gate unmet" on a genuinely closed milestone would block a path that
# works today, which is a worse failure than the one this check exists to surface. Whether this
# ever becomes blocking is a later, separate decision this script does not pre-empt.
#
# THE THREE VERDICTS, and the reason a cannot-determine is never a pass:
#   met               every authored probe for the entry exited 0
#   unmet             at least one authored probe exited non-zero or timed out
#   cannot-determine  the entry could not be decided, always with a named reason:
#                       no_gate               the entry declares no gate, so nothing to evidence
#                       no_authored_evidence  a gate, but no usable gate_evidence
#                       malformed_evidence    evidence was declared and all of it was dropped
#
# EXPECTED CENSUS ON A CORPUS WITH NO AUTHORED EVIDENCE: every entry reports cannot-determine
# (reason no_authored_evidence, or no_gate for an entry declaring no gate). That is the correct
# and honest result, not a broken checker: `gate_evidence` is an authoring act by the gate's own
# author, and the census of what lacks evidence is itself the signal. A run reporting
# met=0 unmet=0 is what a repository looks like before any gate has been evidenced.
#
# Usage: bash agent-system/extensions/core/scripts/check-gate-evidence.sh [--json] [--quiet] [--help]
#   --json    Emit one JSON object per entry on STDOUT, with every human diagnostic on stderr.
#   --quiet   Print only the summary verdict line and any unmet entries.
#   --help    Print this contract and exit 0.
#
# Exit codes: 0 on a successful run (regardless of findings); nonzero ONLY on this script's own
# internal failure.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Git-aware repo-root resolution, for the same reason check-working-tree-residue.sh gives: a
# fixed-deploy-depth helper resolves wrongly when this script runs from the deeper source-store
# path (agent-system/extensions/core/scripts/) rather than the deployed .claude/scripts/.
# `git rev-parse --show-toplevel` is correct and depth-independent at either invocation site.
PROJECT_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)"
if [[ -z "$PROJECT_ROOT" ]]; then
  echo "ERROR: check-gate-evidence.sh: not inside a git work tree (resolved from $SCRIPT_DIR)" >&2
  exit 2
fi

LIB_PATH="$SCRIPT_DIR/lib/gate-evidence-lib.sh"
if [[ ! -f "$LIB_PATH" ]]; then
  echo "ERROR: check-gate-evidence.sh: missing required library: $LIB_PATH" >&2
  exit 2
fi

print_help() {
  sed -n '2,41p' "${BASH_SOURCE[0]}" | sed -e 's/^# \{0,1\}//'
}

JSON_MODE="false"
QUIET="false"
for arg in "$@"; do
  case "$arg" in
    --json) JSON_MODE="true" ;;
    --quiet) QUIET="true" ;;
    --help|-h) print_help; exit 0 ;;
    *) echo "ERROR: check-gate-evidence.sh: unrecognized argument: $arg" >&2; exit 2 ;;
  esac
done

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: check-gate-evidence.sh: missing required tool: jq" >&2
  exit 2
fi

STATE_FILE="${PROJECT_ROOT}/specs/state.json"
if [[ ! -f "$STATE_FILE" ]]; then
  echo "ERROR: check-gate-evidence.sh: specs/state.json not found at $STATE_FILE" >&2
  exit 2
fi

# shellcheck disable=SC1090
source "$LIB_PATH"

# Every human diagnostic goes to stderr, unconditionally -- not only under --json. This keeps
# stdout a single-purpose channel (JSON under --json, nothing otherwise), the same stdout/stderr
# split milestone-review-handoff.sh already enforces for its own parsed contract, so a consumer
# parsing this script's stdout never has to strip prose out of it first.
say() { echo "$1" >&2; }

ENTRIES="$(gate_evidence_entries "$STATE_FILE")"
ENTRY_COUNT="$(echo "$ENTRIES" | jq 'length' 2>/dev/null)"
case "$ENTRY_COUNT" in ''|*[!0-9]*) ENTRY_COUNT=0 ;; esac

if [[ "$QUIET" != "true" ]]; then
  say "Checking roadmap gate evidence from ${STATE_FILE#"$PROJECT_ROOT"/} ..."
  say ""
fi

N_MET=0
N_UNMET=0
N_CANNOT=0

for ((idx = 0; idx < ENTRY_COUNT; idx++)); do
  ENTRY="$(echo "$ENTRIES" | jq -c ".[$idx]" 2>/dev/null)"
  [[ -z "$ENTRY" ]] && continue

  E_ID="$(echo "$ENTRY" | jq -r '.id // ""' 2>/dev/null)"
  E_KIND="$(echo "$ENTRY" | jq -r '.kind // ""' 2>/dev/null)"
  [[ -z "$E_ID" ]] && E_ID="<unnamed ${E_KIND}>"

  gate_evidence_evaluate "$PROJECT_ROOT" "$STATE_FILE" "$ENTRY"

  case "$GATE_EVIDENCE_VERDICT" in
    met) N_MET=$((N_MET + 1)) ;;
    unmet) N_UNMET=$((N_UNMET + 1)) ;;
    *) N_CANNOT=$((N_CANNOT + 1)) ;;
  esac

  # Build the failing-clause list once, for both output modes.
  FAILING_JSON="[]"
  if [[ -n "$GATE_EVIDENCE_FAILING_CLAUSES" ]]; then
    FAILING_JSON="$(printf '%s' "$GATE_EVIDENCE_FAILING_CLAUSES" \
      | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null)"
    [[ -z "$FAILING_JSON" ]] && FAILING_JSON="[]"
  fi

  # The timed-out roster is built the same way and kept SEPARATE: a timeout is a warning, not
  # evidence a clause is false, so it never joins failing_clauses.
  TIMED_OUT_JSON="[]"
  if [[ -n "${GATE_EVIDENCE_TIMED_OUT_CLAUSES:-}" ]]; then
    TIMED_OUT_JSON="$(printf '%s' "$GATE_EVIDENCE_TIMED_OUT_CLAUSES" \
      | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null)"
    [[ -z "$TIMED_OUT_JSON" ]] && TIMED_OUT_JSON="[]"
  fi

  if [[ "$JSON_MODE" == "true" ]]; then
    jq -c -n \
      --arg id "$E_ID" \
      --arg kind "$E_KIND" \
      --arg verdict "$GATE_EVIDENCE_VERDICT" \
      --arg reason "$GATE_EVIDENCE_REASON" \
      --argjson probes_run "${GATE_EVIDENCE_PROBES_RUN:-0}" \
      --argjson probes_failed "${GATE_EVIDENCE_PROBES_FAILED:-0}" \
      --argjson clause_segments "${GATE_EVIDENCE_SEGMENTS:-0}" \
      --argjson failing_clauses "$FAILING_JSON" \
      --argjson probes_timed_out "${GATE_EVIDENCE_PROBES_TIMED_OUT:-0}" \
      --argjson timed_out_clauses "$TIMED_OUT_JSON" \
      '{id: $id, kind: $kind, verdict: $verdict, reason: $reason,
        probes_run: $probes_run, probes_failed: $probes_failed,
        probes_timed_out: $probes_timed_out,
        clause_segments: $clause_segments, failing_clauses: $failing_clauses,
        timed_out_clauses: $timed_out_clauses}'
  fi

  # The human report. Under --quiet an unmet entry prints, plus any entry carrying a timeout
  # warning -- a timeout used to report as unmet and so was visible here, and demoting it to a
  # warning must not make it silent at the one call site that filters. Any other
  # cannot-determine is still counted in the summary line only.
  if [[ "$QUIET" == "true" && "$GATE_EVIDENCE_VERDICT" != "unmet" \
        && -z "${GATE_EVIDENCE_TIMED_OUT_CLAUSES:-}" ]]; then
    continue
  fi

  # The probe count is printed on EVERY line, so a verdict resting on nothing is visibly resting
  # on nothing. The clause-segment count beside it is a DISCLOSURE only: it is never compared
  # against the probe count by any threshold, because both candidate thresholds behave unevenly
  # across the live corpus of authored gates -- a single probe can legitimately settle several
  # segments, while an elaborate gate decomposes into segments no author would evidence apart.
  LINE="${E_ID}: ${GATE_EVIDENCE_VERDICT}"
  if [[ -n "$GATE_EVIDENCE_REASON" ]]; then
    LINE="${LINE} (${GATE_EVIDENCE_REASON})"
  fi
  LINE="${LINE} -- ${GATE_EVIDENCE_PROBES_RUN} probe(s) over ~${GATE_EVIDENCE_SEGMENTS} clause segment(s)"
  say "$LINE"

  if [[ "$GATE_EVIDENCE_VERDICT" == "unmet" ]]; then
    while IFS= read -r failing; do
      [[ -n "$failing" ]] && say "    failing clause: ${failing}"
    done <<< "$GATE_EVIDENCE_FAILING_CLAUSES"
  fi

  # Printed on ANY verdict carrying a timeout, not just one verdict: a warning the operator
  # never sees would be weaker than the gate failure this replaced.
  if [[ -n "${GATE_EVIDENCE_TIMED_OUT_CLAUSES:-}" ]]; then
    while IFS= read -r timed_out; do
      [[ -n "$timed_out" ]] && say "    WARNING, not a failure -- clause did not finish: ${timed_out}"
    done <<< "$GATE_EVIDENCE_TIMED_OUT_CLAUSES"
  fi
done

if [[ "$QUIET" != "true" ]]; then
  say ""
fi
say "met=${N_MET} unmet=${N_UNMET} cannot_determine=${N_CANNOT} (${ENTRY_COUNT} entr$([[ "$ENTRY_COUNT" -eq 1 ]] && echo "y" || echo "ies") checked)"
if [[ "$N_CANNOT" -gt 0 && "$N_MET" -eq 0 && "$N_UNMET" -eq 0 ]]; then
  say "Every entry is undecided. On a corpus where no gate has been evidenced yet this is the expected and honest result, not a checker failure -- gate_evidence is an authoring act, and the census of what lacks it is the signal. See --help."
fi

# Unconditional: a finding is never this script's exit status. See the ADVISORY note in the
# header -- the whole non-blocking guarantee of this surface rests on this line.
exit 0
