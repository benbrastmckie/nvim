#!/usr/bin/env bash
# orchestrate-triage-classify.sh — Shared handoff-triage classifier for /orchestrate.
#
# Purpose: single-task Stage 4 (`skills/skill-orchestrate/SKILL.md`) and multi-task Stage MT-4
# each decide, independently, what a task's current `status` routes to next (research, plan,
# implement, a human-escalation, a skip, or a terminal no-op). Before this script, that rule
# existed as two separately-maintained descriptions — the Stage 4 `partial` handler's prose and
# Stage MT-4's phase-grouping table — which genuinely disagree on one row (see below). This
# script is the "one code path" both the live dispatch and the read-only `--dry-run` mode of
# `orchestrate-cycle-plan.sh` call, so the rule cannot drift into two silently-diverging
# copies again.
#
# Two-engine rationale: `/orchestrate` selects between the single-task engine and the multi-task
# (Stage MT-4) engine purely by `len(TASK_NUMBERS)` — see `commands/orchestrate.md` STAGE 0
# (`== 1` falls through to single-task CHECKPOINT 1; `> 1` goes to the multi-task dispatch block).
# A
# dry-run's entire value is being a *prediction of what the live path will actually do*, so the
# classifier must branch on that SAME `len(task_numbers)` test — never assume one engine's
# semantics for the other's invocation shape. The engine tables below are unified on every row
# except `blocked` (see the justification adjacent to that row): both engines now route `partial`
# with neither a continuation nor blockers to `implement`, and the engine argument still exists
# only because the two engines are selected by that same `len(task_numbers)` test the live path
# uses — not because the two engines' verdicts still diverge on this row.
#
# Usage:
#   orchestrate-triage-classify.sh [--effort <fast|hard>] <engine> <task_number> [<task_number> ...]
#
# where <engine> is exactly "single" or "mt". `--effort` (and `--effort=<value>`) is parsed
# strictly BEFORE the positional <engine> so it can never be confused with a task number.
# Omitted means "no effort flag" — the research-first default applies. `--effort fast` changes
# ONLY the `not_started` routing (the live row below and the blocked-discharge
# `previous_status == "not_started"` arm) to `plan`, preserving the pre-research-first behavior
# as `--fast`'s escape hatch; `--effort hard` does NOT alter routing — only the literal value
# `"fast"` does. Any other `--effort` value exits 2 with a loud stderr line, matching the
# unknown-engine precedent below.
#
# Forbidden calls (this script is read-only; it must never be the mechanism by which a dry-run or
# a classification-only caller mutates anything):
#   - task-lock.sh acquire (or heartbeat/release) — this script does not touch task locks at all
#   - update-task-status.sh
#   - generate-todo.sh
#   - skill-base.sh write functions (skill_preflight_update, skill_postflight_update, etc.)
#   - reconcile-task-status.sh (without --dry-run)
#   - the Agent or Skill tool, or anything that dispatches one
# This script reads ONLY specs/state.json, its sibling specs/archive/state.json (Phase 5 of the
# task that fixed this classifier's archive-blindness -- read-only, active-wins, the same kind of
# read as state.json itself, not a new capability class; sourced via scripts/lib/task-lookup-lib.sh
# rather than a hand-copied jq), and, for `partial`-status candidates, that candidate's own
# specs/{NNN}_{SLUG}/.orchestrator-handoff.json AND, for the SAME candidates, that candidate's own
# specs/{NNN}_{SLUG}/.plan-revised.json — never a plan, report, or summary file (Context Flatness
# Constraint; the sentinel is a bounded JSON of the handoff's own genre, not an artifact-prose
# read, so reading it does not widen the Constraint to a fourth exception). The clears_when
# discharge count (scripts/lib/transient-blocker-lib.sh, sourced below) widens the Constraint to
# no new document genre either: its two predicate kinds read only specs/state.json (via the SAME
# task-lookup-lib.sh already sourced here) and a stat() on a path under PROJECT_ROOT -- no
# subprocess beyond `jq`/`stat`, and no artifact-prose read. The classifier's read-only,
# no-mutation, no-execution charter above is unchanged by this: the library executes nothing.
#
# Precedence for `partial` status (transcribed from the single-task Stage 4 handler's explicit
# reads, which both engines share):
#   1. a continuation pointer is present, in EITHER accepted form -- nested
#      continuation_context.handoff_path non-null, OR flat top-level continuation_path non-null
#      (dual-form acceptance, matching validate-handoff.sh's already-shipped precedent; see the
#      "One Write Form, Deprecated-But-Accepted Read Form" subsection of docs/architecture/handoff-schema.md)              -> `implement`
#   2. else blockers is non-empty                                  -> `needs_human`
#   3. else (neither)                                               -> `implement` (both engines)
#
# Engine tables (verbatim transcription; this table, Stage 4's single-task state handlers,
# Stage MT-4's "Phase grouping" table in skills/skill-orchestrate/SKILL.md, AND the degraded
# fallback classifier table inside orchestrate-cycle-plan.sh (used only when THIS script exits
# non-zero) MUST be changed together, never independently — this script is the executable source
# of truth those sections point back to. Four sites, not three: the degraded fallback is easy to
# forget precisely because it is normally dormant. The `not_started` row is now EFFORT-
# CONDITIONAL (research-first by default, plan-first under `--effort fast`); the degraded
# fallback in orchestrate-cycle-plan.sh must encode the identical effort branch, not just the
# same unconditional group, or the two sites silently diverge exactly on the row this rewrite
# touches.):
#
#   | status                                  | mt group    | single group  |
#   |------------------------------------------|-------------|---------------|
#   | not_started, no --effort or --effort hard | research    | research      |
#   | not_started, --effort fast                | plan        | plan          |
#   | researched                                 | plan        | plan          |
#   | planned, implementing                      | implement   | implement     |
#   | partial + continuation                     | implement   | implement     |
#   | partial + blockers, no continuation         | needs_human | needs_human   |
#     ^-- reachable only because orchestrate-cycle-postflight.sh's `partial)` arm writes
#     status="partial" to state.json when the handoff carries a non-empty blockers[]; without
#     that write, status stays "implementing" and this row is dead code. See that arm's own
#     cross-reference comment.
#   | partial + blockers, all discharged (no continuation, not superseded)       | implement   | implement     |
#     ^-- NEW row: every blockers[] entry carries a clears_when predicate set
#     (scripts/lib/transient-blocker-lib.sh) that evaluates fully satisfied, so the effective
#     blocker count used for the needs_human branch above drops to zero -- see
#     handoff_state "transient_cleared" below. A PARTIAL discharge (one of two blockers cleared,
#     the other not) does NOT reach this row; it still routes via the row above
#     (one-directional invariant: routing can only move needs_human -> implement, never the
#     reverse, and only when every blockers[] entry clears).
#   | partial, neither                            | implement   | implement     |
#   | blocked, discharged (all dependencies[] completed, no handoff blockers)   | previous_status-routed | previous_status-routed |
#   | blocked, dependency outstanding or empty dependencies[]                    | skip        | needs_human   |
#   | blocked, dependency abandoned/expanded (non-completed terminal)            | needs_human | needs_human   |
#   | blocked, handoff blockers present (discharge otherwise satisfied)          | needs_human | needs_human   |
#   | blocked, previous_status missing or unrecognized (discharge otherwise satisfied) | needs_human | needs_human |
#   | researching (NEW -- was skip, folded into the old "researching, planning, unknown" row) | research | research |
#   | planning (NEW -- was skip, folded into the old "researching, planning, unknown" row)    | plan     | plan     |
#   | hold                                         | hold        | hold          |
#     ^-- a DEDICATED group, not a reuse of `needs_human` (which connotes an error state needing
#     triage; a hold is a deliberate, informed pause) nor `skip` (whose existing reason text says
#     "transitional/unknown", which would misdescribe a deliberately-set status). Both engines
#     converge on `hold` with a `reason` built from the task's own `hold_reason` field. A held
#     task is never dispatched by status-derived routing; it surfaces in `blocked[]` (see
#     orchestrate-cycle-plan.sh's `hold)` bucketing arm) naming the hold. An explicit
#     --research/--plan/--implement forcing flag overrides this verdict for exactly one dispatch
#     via `task_has_forced_phase`/`effective_group` (unchanged, pre-existing machinery) and
#     preserves `status == "hold"` afterward.
#   | unknown (unrecognized/garbage status)       | skip        | skip          |
#   | terminal (completed/abandoned/expanded)      | terminal    | terminal      |
#
# The `terminal` row above applies identically whether the candidate is still in
# `active_projects` or has already been archived by `/todo` (Phase 5 archive read, both engines):
# an archived-and-terminal candidate reaches this row with its real status, not the null-entry
# "not found in state.json" `skip` branch. No new verdict value was added for the archived case —
# a forced `/orchestrate` dispatch never consults this verdict anyway (`effective_group` in
# orchestrate-cycle-plan.sh overrides it), and every OTHER caller of this classifier is correctly
# served by the plain `terminal` verdict either way.
#
# `researching`/`planning` no longer route to `skip`: eligibility is no longer status-gated (a
# task is admitted/deferred by locks, dependencies[], and file_scope overlap downstream, never by
# an in-flight status string), so a task stranded in `researching`/`planning` by a dead prior
# session's stale lock must actually classify to a real dispatch group, not fall into the same
# bucket as a genuinely unrecognized status string. `unknown` (any status string that is none of
# the above) keeps the old `skip` behavior unchanged — this row split is scoping-only, not a
# widening of what "unknown" means.
#
# `blocked` is NARROWED, not unconditional: a `blocked` candidate is DISCHARGED — its ordering
# constraint has actually resolved — when ALL of the following hold, resolved against the
# already-slurped `$all` array (a second `select(.project_number == ...)` against data already in
# memory, never against the classifier's own `$candidates`/CLI argument list: a dependency that
# has JUST completed is no longer among this cycle's eligible-task candidates, so checking
# candidate-list membership would reproduce the very infinite-skip defect this discrimination
# fixes):
#   1. `dependencies[]` is non-empty (empty is never evidence of resolution — a vacuous `all` over
#      an empty list must not silently discharge).
#   2. every listed dependency's own `status` in state.json is exactly `"completed"` (never the
#      broader terminal set — a dependency stuck at `abandoned`/`expanded` must never silently
#      promote a dependent whose precondition can never be met; that case is its own loud
#      `needs_human` branch instead).
#   3. the candidate's own handoff `blockers[]` (read under the SAME widened per-candidate read
#      this file already performs for `partial`, now extended to `blocked`) is empty or the
#      handoff is absent.
# When discharged, BOTH engines converge: route the candidate's `previous_status` through the
# SAME not_started/researched/planned-or-implementing/researching/planning logic already applied
# to a live `status` above, using `previous_status` as the input instead. A discharged candidate
# with no recorded `previous_status` never guesses — it stays `needs_human` with a reason naming
# the gap.
#
# The empty-`dependencies[]` non-discharged row no longer diverges by engine: it returns
# `needs_human` unconditionally now, agreeing with `orchestrate-cycle-plan.sh`'s degraded
# fallback table (`blocked) triage_group[$t]="needs_human"`). The divergence this row used to
# carry rested on a two-engine architecture in which a dedicated single-task engine's own Stage 4
# `#### State: blocked` handler independently escalated every non-discharged blocked candidate to
# a human, corroborating a `single`-needs_human / `mt`-skips split in this table rather than this
# table asserting it alone. That engine is gone: `commands/orchestrate.md` records it as deleted,
# and `skills/skill-orchestrate/SKILL.md` states one engine drives every invocation — "a single
# task number is a batch of size one through the SAME four-move loop, no separate single-task
# code path." The sole live caller of this script, `orchestrate-cycle-plan.sh`, always passes
# `mt` (see its `triage_classify_args=(mt)`); the `engine:"single"` value this script still
# accepts as an input parameter is exercised only by this file's own test fixtures, never by a
# production code path with an independent handler of its own. With no second handler left to
# corroborate it, the split this row used to assert was a bare assertion by one shared table, not
# a design two independently-written handlers agreed on — so it is converged here, the same
# resolution already applied to the discharged case above.
#
# The dependency-outstanding row (one or more deps still non-terminal, non-`"completed"`) keeps
# its engine split, on semantic grounds independent of the retired dual-handler argument: a
# same-batch dependency still in flight is not a dead end — a healthy chain resolves it as later
# cycles complete those dependencies — so `mt` skips it, letting the batch keep making progress
# without charging `failed_tasks` every cycle a dependency chain is still legitimately running.
# `single` keeps `needs_human` for this row because, absent any live single-task caller to
# exercise it at all, there is no basis for assuming it would ever see a later cycle in which the
# dependency resolves — it stays the conservative value for schema stability, not because a
# second handler still corroborates it.
#
# This narrows, but does not overturn, the archived `orchestrate_eligibility_not_status_gated`
# report's Decision 3 ("blocked and unknown rows: leave unchanged") — `unknown` stays untouched;
# `blocked` now diverges by engine only for the dependency-outstanding row, converged everywhere
# else (both the discharged case and the empty-dependencies non-discharged case).
#
# Output: NDJSON on stdout, one compact JSON object per candidate, in input order (duplicates
# preserved verbatim if given). Verdict schema (pinned as "orchestrate-triage-v1"; field order is
# stable):
#
#   $schema           string  Literal "orchestrate-triage-v1".
#   task_number        int    The candidate task number, echoed back.
#   engine             string "single" or "mt", echoed back from the invocation argument.
#   status              string|null  The candidate's raw state.json status, or null if unknown.
#   group               string  One of: research, plan, implement, needs_human, skip, terminal, and
#                                 exit_partial (RESERVED — defined but not currently emitted by any
#                                 row as of this schema version; retained for schema stability and
#                                 available to a future row or engine that wants a distinct
#                                 exit-without-dispatch verdict; see orchestrate-cycle-plan.sh's
#                                 defensive exclusion arm, which still treats it as an exclusion if
#                                 it is ever emitted).
#   handoff_state       string  "absent" (partial or blocked status, no readable handoff file),
#                                 "continuation" (a continuation pointer present in either accepted
#                                 form: nested continuation_context.handoff_path or flat
#                                 continuation_path; partial status only — blocked candidates never
#                                 carry a continuation pointer), "blockers" (blockers present, no
#                                 continuation), "superseded" (partial status only: blockers present
#                                 in the raw handoff, but a fresh reason:"blocker" .plan-revised.json
#                                 withdrew the one this candidate's partial branch would otherwise
#                                 escalate on — see blocker_supersession below), "transient_cleared"
#                                 (partial status only: blockers present in the raw handoff, no
#                                 continuation, not superseded, but one or more entries carry a
#                                 clears_when predicate set that evaluates fully satisfied — see
#                                 transient_discharged_count below and
#                                 docs/architecture/handoff-schema.md's clears_when subsection;
#                                 kept strictly AFTER "superseded" in branch precedence, so a
#                                 blocker discharged by both routes in the same cycle reports
#                                 "superseded"), "empty" (handoff present, neither continuation nor
#                                 blockers), or "not_applicable" (status is neither partial nor
#                                 blocked — no handoff was read).
#   blocker_count       int    Length of the handoff's blockers array (0 when status is neither
#                                 partial nor blocked, or no handoff file exists). Always the RAW
#                                 array length, even when blocker_supersession is true or
#                                 transient_discharged_count is positive — this field never
#                                 reflects the effective (post-supersession, post-discharge) count;
#                                 it stays a literal transcription of the handoff's own
#                                 blockers | length.
#   blocker_supersession bool   Emitted on every `partial`-status row only (false on every other
#                                 status). True iff a `.plan-revised.json` sentinel exists, parses,
#                                 carries reason == "blocker", and its revised_at is an integer
#                                 strictly greater than the handoff file's own mtime — i.e. the
#                                 branching effective blocker count used exactly one fewer than
#                                 blocker_count. See the per-candidate loop below for the full
#                                 freshness gate.
#   transient_discharged_count int  Emitted on every row (0 on every status other than `partial`,
#                                 matching how blocker_count is 0 there too). On a `partial` row:
#                                 the number of blockers[] entries whose clears_when predicate set
#                                 (scripts/lib/transient-blocker-lib.sh) evaluates fully satisfied —
#                                 always 0 for a handoff written before this field existed, or for
#                                 any entry with no clears_when, an unrecognized predicate kind, a
#                                 missing required field, or any evaluation error (fail-closed, per
#                                 the library's own contract). The branching effective blocker count
#                                 is max(blocker_count - transient_discharged_count - (1 if
#                                 blocker_supersession else 0), 0) — the two discharge routes
#                                 compose additively; neither feeds nor replaces the other. See the
#                                 per-candidate loop below for the full computation.
#   handoff_age_min     int|null  Handoff file mtime age in minutes; null when no handoff was read.
#   reason              string  Machine-templated human-readable summary; never the sole carrier
#                                 of a fact already present as a structured field above.
#
# Exit codes:
#   0 - verdicts were emitted on stdout, regardless of group (verdicts are data, not errors —
#       mirrors orchestrate-batch-admit.sh's convention).
#   2 - usage error (unknown engine, zero task numbers, or a non-integer task number), or state
#       unavailable (jq missing, or STATE_FILE missing/unparseable). Nothing is printed on
#       stdout in either case; a single loud line naming the reason goes to stderr.
#
# Output-channel discipline — AUDITED CLEAN, no change needed (audited alongside the fd-3
# structural fix in orchestrate-cycle-plan.sh/orchestrate-cycle-postflight.sh): this script
# already emits exactly once at the end (`printf '%s\n' "$verdicts"`), and every diagnostic
# above that point is already `>&2`. There is no per-call-site stopgap to remove and no
# entry-point redirect needed here. Do not re-open this question without new evidence.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/continuation-pointer-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/transient-blocker-lib.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
STATE_FILE="$PROJECT_ROOT/specs/state.json"

# Phase 5 (Defect 2, Decision (d)): archive read, placed ABOVE the `engine` branch so `single` and
# `mt` behave identically. /todo moves every terminal task (completed/abandoned/expanded) OUT of
# `.active_projects` and into the sibling `archive/state.json`; without this, an archived
# candidate hit the null-entry branch below ("not found in state.json") and returned
# `group:"skip"`, while orchestrate-cycle-plan.sh's own `lookup_project` already resolved the same
# candidate to its real terminal status via this exact archive. The two scripts disagreed on the
# same task. Sourced from scripts/lib/task-lookup-lib.sh (Phase 1) -- the same library, same
# normalization rule, not a second hand-copied jq. Read-only: this array is never written back.
#
# Written to a temp file and read back via --slurpfile rather than passed as a jq --argjson
# command-line argument: a repo with a long-lived archive can flatten to a JSON string well past
# the OS argv/environment size limit (observed: ~960KB triggering "Argument list too long", exit
# 126, on a real archive/state.json), which --argjson embeds directly into jq's exec argv while
# --slurpfile reads from disk with no such ceiling.
archived_projects_json="$(task_lookup_archived_projects_json "$STATE_FILE")"
archived_projects_tmpfile="$(mktemp "${TMPDIR:-/tmp}/orchestrate-triage-archived.XXXXXX")"
trap 'rm -f "$archived_projects_tmpfile"' EXIT
printf '%s' "$archived_projects_json" > "$archived_projects_tmpfile"

effort=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --effort)
      effort="${2:-}"
      shift 2 || true
      ;;
    --effort=*)
      effort="${1#--effort=}"
      shift || true
      ;;
    *)
      break
      ;;
  esac
done

if [ -n "$effort" ] && [ "$effort" != "fast" ] && [ "$effort" != "hard" ]; then
  echo "ERROR: orchestrate-triage-classify.sh: --effort must be 'fast' or 'hard' (got '$effort')." >&2
  exit 2
fi

engine="${1:-}"
shift || true

if [ "$engine" != "single" ] && [ "$engine" != "mt" ]; then
  echo "ERROR: orchestrate-triage-classify.sh: <engine> must be 'single' or 'mt' (got '${engine:-<empty>}')." >&2
  exit 2
fi

if [ "$#" -eq 0 ]; then
  echo "ERROR: orchestrate-triage-classify.sh requires at least one <task_number> argument." >&2
  exit 2
fi

for arg in "$@"; do
  case "$arg" in
    ''|*[!0-9]*)
      echo "ERROR: orchestrate-triage-classify.sh: '$arg' is not a non-negative integer task_number." >&2
      exit 2
      ;;
  esac
done

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: orchestrate-triage-classify.sh: jq is not available; cannot evaluate triage." >&2
  exit 2
fi

if [ ! -f "$STATE_FILE" ]; then
  echo "ERROR: orchestrate-triage-classify.sh: state file not found at $STATE_FILE." >&2
  exit 2
fi

now_epoch() { date -u +%s; }

# Build the candidates JSON array (preserves input order, including duplicates if given).
candidates_json="[$(printf '%s\n' "$@" | paste -sd, -)]"

# Single read of STATE_FILE to resolve each candidate's status/project_name — needed up front so
# we know, per candidate, whether (and where) to read a handoff file below. Archive-aware: `$all`
# is active_projects FIRST, archived projects appended after -- `first` below therefore prefers an
# active entry over an archived one for any project_number that (should never, but) appears in
# both, matching task_lookup_entry's own active-wins contract.
if lookup_json=$(jq -n -c --argjson candidates "$candidates_json" --slurpfile archived_raw "$archived_projects_tmpfile" --slurpfile state_arr "$STATE_FILE" '
  (($state_arr[0].active_projects // []) + $archived_raw[0]) as $all |
  [ $candidates[] as $c |
    ([$all[] | select(.project_number == $c)] | first) as $entry |
    { task_number: $c, status: ($entry.status // null), project_name: ($entry.project_name // null) }
  ]
' 2>&1); then
  lookup_exit=0
else
  lookup_exit=$?
fi
if [ "$lookup_exit" -ne 0 ]; then
  echo "ERROR: orchestrate-triage-classify.sh: failed to evaluate state lookup against $STATE_FILE (jq exit $lookup_exit): $lookup_json" >&2
  exit 2
fi

# Per-partial-or-blocked-candidate handoff read (Context Flatness Constraint: only for
# status == "partial" or status == "blocked", and only .orchestrator-handoff.json, plus — for the
# same candidates — .plan-revised.json, the one additional bounded JSON this loop reads, of the
# same genre as the handoff itself and never an artifact-prose read. Widened from "partial"-only so
# the discriminating `blocked` arm below can read the SAME `blocker_count`/`continuation_ok`/
# `age_min` extraction for a `blocked` candidate's discharge-blockers check (discriminator 3),
# reusing this loop verbatim rather than duplicating it. The `.plan-revised.json` freshness read
# (revision_supersedes below) is computed for every such candidate regardless of status, but is
# consumed only by the `partial` branch below — the `blocked` arm's own `($bc > 0)` discharge test
# deliberately reads the raw, unsuperseded `$bc`.
handoff_info_json="{}"
lookup_count=$(echo "$lookup_json" | jq 'length')
idx=0
while [ "$idx" -lt "$lookup_count" ]; do
  row=$(echo "$lookup_json" | jq -c ".[$idx]")
  idx=$((idx + 1))

  row_status=$(echo "$row" | jq -r '.status // ""')
  [ "$row_status" = "partial" ] || [ "$row_status" = "blocked" ] || continue

  row_task=$(echo "$row" | jq -r '.task_number')
  row_project=$(echo "$row" | jq -r '.project_name // ""')

  if [ -z "$row_project" ]; then
    handoff_info_json=$(echo "$handoff_info_json" | jq --argjson t "$row_task" \
      '. + {($t|tostring): {state: "absent", blocker_count: 0, continuation: false, age_min: null, revision_supersedes: false, transient_discharged: 0}}')
    continue
  fi

  # Archive-aware directory resolution (task-lookup-lib.sh): in practice a partial/blocked
  # candidate is never archived (/todo only archives terminal completed/abandoned/expanded
  # tasks), but this keeps the handoff path correct rather than silently assuming the active
  # path should that ever change.
  row_task_dir="$PROJECT_ROOT/$(task_lookup_dir "$row_task" "$row_project" "$PROJECT_ROOT")"
  handoff_path="$row_task_dir/.orchestrator-handoff.json"

  if [ ! -f "$handoff_path" ]; then
    handoff_info_json=$(echo "$handoff_info_json" | jq --argjson t "$row_task" \
      '. + {($t|tostring): {state: "absent", blocker_count: 0, continuation: false, age_min: null, revision_supersedes: false, transient_discharged: 0}}')
    continue
  fi

  blocker_count=$(jq -r '(.blockers // []) | length' "$handoff_path" 2>/dev/null) || true
  case "$blocker_count" in ''|*[!0-9]*) blocker_count=0 ;; esac

  # Dual-form acceptance (Option B): a continuation pointer is present when EITHER the nested
  # `continuation_context.handoff_path` is non-null OR the flat top-level `continuation_path` is
  # non-null. This codifies the precedent validate-handoff.sh already ships (it accepts
  # continuation_path OR continuation_context as two equally valid forms) rather than inventing a
  # new contract. The nested form now has NO writer -- it is retained on the read side only for
  # backward compatibility with handoffs written before the nested-form writer was deleted; the
  # flat continuation_path form is the one canonical, writable form every live writer emits. Do
  # not re-narrow this to one form without updating every reader in lockstep (see
  # docs/architecture/handoff-schema.md's "One Write Form, Deprecated-But-Accepted Read Form" subsection).
  # Shared helper (scripts/lib/continuation-pointer-lib.sh) -- the SAME resolution
  # orchestrate-build-dispatch.sh's implement-phase gatherer also calls, collapsing what were
  # two independently hand-copied implementations into one. This predicate only needs the
  # boolean: non-"null" means a pointer was found in either accepted form.
  continuation_resolved=$(resolve_continuation_pointer "$handoff_path")
  if [ "$continuation_resolved" = "null" ]; then
    continuation_ok="false"
  else
    continuation_ok="true"
  fi

  mtime=$(stat -c %Y "$handoff_path" 2>/dev/null || stat -f %m "$handoff_path" 2>/dev/null || echo "")
  if [ -n "$mtime" ]; then
    age_min=$(( ($(now_epoch) - mtime) / 60 ))
  else
    age_min="null"
  fi

  # Plan-revision sentinel freshness gate (context/patterns/plan-revision-notification.md pins
  # the field list). Guarded exactly the way the handoff read above is guarded: file exists AND
  # `jq empty` parses. Fail closed on every doubt -- missing file, unparseable JSON, a reason
  # other than the literal string "blocker", a non-integer/absent revised_at, or no readable
  # handoff mtime to compare against (the $mtime variable already in scope above; never a second
  # timestamp source) -- revision_supersedes defaults to "false" and only flips to "true" when
  # every one of those checks positively holds.
  revision_supersedes="false"
  sentinel_path="$row_task_dir/.plan-revised.json"
  if [ -f "$sentinel_path" ] && jq empty "$sentinel_path" >/dev/null 2>&1 && [ -n "$mtime" ]; then
    sentinel_reason=$(jq -r '.reason // ""' "$sentinel_path" 2>/dev/null) || sentinel_reason=""
    sentinel_revised_at=$(jq -r '.revised_at // ""' "$sentinel_path" 2>/dev/null) || sentinel_revised_at=""
    case "$sentinel_revised_at" in ''|*[!0-9]*) sentinel_revised_at="" ;; esac
    if [ "$sentinel_reason" = "blocker" ] && [ -n "$sentinel_revised_at" ] && [ "$sentinel_revised_at" -gt "$mtime" ]; then
      revision_supersedes="true"
    fi
  fi

  # clears_when discharge count (scripts/lib/transient-blocker-lib.sh, sourced above). Computed
  # for every candidate reaching this point regardless of status (partial or blocked) -- the
  # `partial` branch below is the only consumer today, exactly as revision_supersedes above is
  # computed unconditionally but consumed only by the `partial` branch. Read-only: this library
  # touches no state beyond STATE_FILE/PROJECT_ROOT, the same genre of read the rest of this loop
  # already performs.
  transient_discharged=$(transient_blocker_discharged_count "$handoff_path" "$STATE_FILE" "$PROJECT_ROOT")
  case "$transient_discharged" in ''|*[!0-9]*) transient_discharged=0 ;; esac

  handoff_info_json=$(echo "$handoff_info_json" | jq \
    --argjson t "$row_task" --argjson bc "$blocker_count" --argjson cont "$continuation_ok" --argjson age "$age_min" \
    --argjson sup "$revision_supersedes" --argjson disc "$transient_discharged" \
    '. + {($t|tostring): {state: "present", blocker_count: $bc, continuation: $cont, age_min: $age, revision_supersedes: $sup, transient_discharged: $disc}}')
done

if verdicts=$(jq -n -c \
  --arg engine "$engine" \
  --arg effort "$effort" \
  --argjson candidates "$candidates_json" \
  --argjson handoff_info "$handoff_info_json" \
  --slurpfile archived_raw "$archived_projects_tmpfile" \
  --slurpfile state_arr "$STATE_FILE" \
  '
  def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");

  # Archive-aware, same active-wins-by-concatenation-order contract as the lookup_json pass
  # above: an archived-and-terminal candidate now reaches the is_terminal branch below with its
  # real status, instead of the null-entry branch group:"skip". Also used, unchanged in shape, by
  # the dependency-status resolution the blocked arm performs further down -- a dependency that
  # has itself been archived (a completed predecessor /todo already swept out of active_projects)
  # is now visible there too, for the same reason.
  (($state_arr[0].active_projects // []) + $archived_raw[0]) as $all |
  $candidates[] as $c |
  ([$all[] | select(.project_number == $c)] | first) as $entry |
  ($handoff_info[($c|tostring)] // null) as $hinfo |

  if ($entry == null) then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:null, group:"skip",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " not found in state.json; treated as skip")}
  else
  ($entry.status // "") as $status |
  if ($status|is_terminal) then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"terminal",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is terminal (" + $status + ")")}
  elif $status == "not_started" then
    (if $effort == "fast" then "plan" else "research" end) as $grp |
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:$grp,
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:(if $effort == "fast" then
       ("task #" + ($c|tostring) + " is not_started; --effort fast routes to plan (research-first default skipped -- the planner can still request research via needs_research if the description does not suffice)")
     else
       ("task #" + ($c|tostring) + " is not_started; routes to research (research-first default -- pass --fast to route straight to plan instead)")
     end)}
  elif $status == "researched" then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"plan",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is researched; routes to plan")}
  elif ($status == "planned" or $status == "implementing") then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"implement",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is " + $status + "; routes to implement")}
  elif $status == "researching" then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"research",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is researching (in-flight, possibly stranded by a dead prior session); routes to research")}
  elif $status == "planning" then
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"plan",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is planning (in-flight, possibly stranded by a dead prior session); routes to plan")}
  elif $status == "partial" then
    (($hinfo.state // "absent")) as $hstate |
    (($hinfo.blocker_count // 0)) as $bc |
    (($hinfo.continuation // false)) as $cont |
    (($hinfo.age_min // null)) as $age |
    (($hinfo.revision_supersedes // false)) as $sup |
    (($hinfo.transient_discharged // 0)) as $disc |
    (([$bc - $disc, 0] | max)) as $undisch |
    (if $sup then ([$undisch - 1, 0] | max) else $undisch end) as $eff_bc |
    if $cont then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"implement",
       handoff_state:"continuation", blocker_count:$bc, blocker_supersession:$sup, transient_discharged_count:$disc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is partial with a valid continuation pointer; routes to implement")}
    elif ($eff_bc > 0) then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
       handoff_state:"blockers", blocker_count:$bc, blocker_supersession:$sup, transient_discharged_count:$disc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is partial with " + ($bc|tostring) + " unresolved blocker(s) and no continuation; needs human (if a handoffs/*.md continuation artifact exists for this task, the cause may be an unpopulated continuation_path on the handoff rather than a genuine dead end -- check the RECOVERABLE line emitted by validate-handoff.sh in the prior cycle output before treating this as human-only)")}
    elif $sup then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"implement",
       handoff_state:"superseded", blocker_count:$bc, blocker_supersession:$sup, transient_discharged_count:$disc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is partial with " + ($bc|tostring) + " handoff blocker(s), but a fresh plan revision withdrew the one blocking blocker; routes to implement")}
    elif ($disc > 0) then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"implement",
       handoff_state:"transient_cleared", blocker_count:$bc, blocker_supersession:$sup, transient_discharged_count:$disc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is partial with " + ($bc|tostring) + " handoff blocker(s), but " + ($disc|tostring) + " of them carry a satisfied clears_when predicate set; routes to implement")}
    else
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"implement",
       handoff_state:(if $hstate == "absent" then "absent" else "empty" end), blocker_count:$bc, blocker_supersession:$sup, transient_discharged_count:$disc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is partial with neither continuation nor blockers; routes to implement")}
    end
  elif $status == "blocked" then
    ($entry.dependencies // []) as $deps |
    # previous_status is now modelled in state-schema.json, in definitions.projectEntry (reuses
    # #/definitions/taskStatus) -- written by /spawn preflight status update, read here for
    # blocked-task discharge routing. No behavioural change; this is a provenance note only.
    ($entry.previous_status // null) as $prev |
    (($hinfo.state // "absent")) as $hstate |
    (($hinfo.blocker_count // 0)) as $bc |
    (($hinfo.age_min // null)) as $age |
    (if $hstate == "absent" then "absent" elif $bc > 0 then "blockers" else "empty" end) as $hstate_out |
    # Mechanism constraint (do not substitute candidate-list membership for this lookup): each
    # dependency status is resolved from the already-slurped $all array, NOT from $candidates --
    # a dependency that has JUST completed is no longer among this cycle eligible-task candidates
    # in the live path, so checking membership here would reproduce the very infinite-skip defect
    # this discrimination fixes.
    ($deps | map(. as $d | {dep: $d, dep_status: (([$all[] | select(.project_number == $d)] | first).status // null)})) as $dep_rows |
    ($dep_rows | map(select(.dep_status == "abandoned" or .dep_status == "expanded"))) as $dep_terminal_bad |
    ($dep_rows | map(select(.dep_status != "completed"))) as $dep_outstanding |
    if ($deps | length) == 0 then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
       handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is blocked with no tracked dependencies; likely externally or manually blocked (needs human)")}
    elif ($dep_terminal_bad | length) > 0 then
      ($dep_terminal_bad | map((.dep|tostring) + " (" + .dep_status + ")") | join(", ")) as $bad_list |
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
       handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is blocked on dependency(ies) " + $bad_list + " which reached a non-completed terminal status; this precondition can never be met, needs human")}
    elif ($dep_outstanding | length) > 0 then
      ($dep_outstanding | map((.dep|tostring) + " (" + (.dep_status // "unknown") + ")") | join(", ")) as $outstanding_list |
      ((if $engine == "mt" then "skip" else "needs_human" end)) as $grp |
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:$grp,
       handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is blocked on outstanding dependency(ies) " + $outstanding_list + " (" + (if $engine == "mt" then "mt skips" else "single needs human" end) + ")")}
    elif ($bc > 0) then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
       handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " has all dependencies completed but its handoff carries " + ($bc|tostring) + " unresolved blocker(s); needs human")}
    elif ($prev == null) then
      {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
       handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
       reason:("task #" + ($c|tostring) + " is blocked with satisfied dependencies but no previous_status; cannot determine discharge phase, needs human")}
    else
      ($prev) as $p |
      (if $p == "not_started" then (if $effort == "fast" then "plan" else "research" end)
       elif $p == "researched" then "plan"
       elif ($p == "planned" or $p == "implementing") then "implement"
       elif $p == "researching" then "research"
       elif $p == "planning" then "plan"
       else null end) as $routed_group |
      if $routed_group == null then
        {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"needs_human",
         handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
         reason:("task #" + ($c|tostring) + " is discharged (dependencies completed, no handoff blockers) but previous_status \"" + $p + "\" is unrecognized; needs human")}
      else
        {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:$routed_group,
         handoff_state:$hstate_out, blocker_count:$bc, handoff_age_min:$age,
         reason:("task #" + ($c|tostring) + " is blocked but discharged (all dependencies completed, no handoff blockers); routes via previous_status \"" + $p + "\" to " + $routed_group)}
      end
    end
  elif $status == "hold" then
    (($entry.hold_reason // "no reason recorded")) as $hr |
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"hold",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " is held (" + $hr + "); excluded from dispatch until a human lifts the hold (update-task-status.sh preflight unhold), or admitted for exactly one dispatch via an explicit --research/--plan/--implement forcing flag")}
  else
    {"$schema":"orchestrate-triage-v1", task_number:$c, engine:$engine, status:$status, group:"skip",
     handoff_state:"not_applicable", blocker_count:0, transient_discharged_count:0, handoff_age_min:null,
     reason:("task #" + ($c|tostring) + " status \"" + $status + "\" is transitional/unknown; skip")}
  end
  end
  ' 2>&1); then
  verdicts_exit=0
else
  verdicts_exit=$?
fi

if [ "$verdicts_exit" -ne 0 ]; then
  echo "ERROR: orchestrate-triage-classify.sh: failed to evaluate triage against $STATE_FILE (jq exit $verdicts_exit): $verdicts" >&2
  exit 2
fi

printf '%s\n' "$verdicts"
exit 0
