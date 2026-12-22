#!/usr/bin/env bash
# orchestrate-build-dispatch.sh — Per-dispatch context file builder for /orchestrate.
#
# Purpose: every dispatch site in skill-orchestrate/SKILL.md (single-task Stage 4 and the
# multi-task MT-4 loops) used to author its own Agent-tool prompt inline: the task description,
# the memory-context block, the literature briefing, the hard-mode contract block, the effort
# note, the plan/report path, and the handoff anchor were all string-interpolated by the lead
# itself. This script is the single canonical replacement: it performs Stage 3.5 (Dispatch Prep)
# in full, gathers every additional per-dispatch input the inline recipes used to interpolate,
# writes `specs/{NNN}_{slug}/.dispatch/{seq}.md`, and prints a one-line JSON return so the calling
# dispatch site's own prompt can shrink to a fixed one-sentence pointer: "Read {dispatch_file}
# first and execute it exactly."
#
# This is a TRANSPORT change only -- it must never change what a dispatched agent receives
# semantically. A generated dispatch file must carry every input the inline recipe it replaces
# would have interpolated.
#
# Precedent / style: follows the doc-header, usage, and exit-code conventions of
# orchestrate-triage-classify.sh and orchestrate-recover-outcome.sh.
#
# Usage:
#   orchestrate-build-dispatch.sh <task_number> <phase> --session SID --seq N
#     [--clean] [--lit] [--compare] [--gate] [--hard] [--fast] [--model M] [--focus "..."]
#     [--territory "..."] [--offload-ceiling N] [--solve-local]
#     [--sibling-cloud-targets "..."] [--phase-number N]
#     [--dispatch-start-ts TS]
#     [--allow-terminal] [--spec-from-report] [--spec-from-description]
#     [--plan-tier light|phased] [--probe-answer "..."]
#
# --sibling-cloud-targets <json>: a compact JSON array of {"task_number","repo","package",
# "target"} objects, one per cloud offload target a SIBLING task (another task this same
# /orchestrate cycle dispatches to `implement`) declared via its plan's `Cloud Offload Target`
# field -- composed by orchestrate-cycle-plan.sh's own sibling-collection helper, which invokes
# scripts/plan-cloud-target-harvest.sh as a subprocess against each sibling's own latest plan
# file (never read by the lead itself; see context/project/solver/domain/
# warm-queue-collection-decision.md's Context-Flatness-Constraint argument). Empty-value-skips-
# flag: absent, `[]`, or an unparseable value all leave `solver_cloud_context` BYTE-IDENTICAL to
# a pre-change build -- the same degrade-to-today guarantee the block's other three branches
# already carry. When present and the dispatch's own `<solver-cloud-context>` block is otherwise
# rendering (gated by the same `routing_lookup_flat "solver_cloud"` check as the rest of that
# block), advisory lines are appended inside it, naming each sibling task, its declared
# repository/package, and its target names, with emphasis on any repo+package shared by two or
# more distinct sibling tasks (the one case that could actually share a single rented machine's
# provision via solver-offload-run.sh's own repeated `--target` support). The advisory decides
# nothing: see context/project/solver/domain/no-offload-command-decision.md's standing ruling
# that the offload-vs-local choice is reached implicitly, by whichever agent runs the build.
#
# --offload-ceiling N: per-invocation override (no sticky state) of the solver extension's
# standing cloud-offload authorization ceiling, read by the solver_cloud_context Stage 3.5
# output below. Threaded exactly as --lit is: commands/orchestrate.md flag-table row ->
# skill-orchestrate/SKILL.md passthrough -> orchestrate-cycle-plan.sh's own parse arm + forward
# -> this script's parse arm -> the one conditional read inside solver_cloud_context's gather.
#
# --solve-local: the explicit way to ASK FOR a local solve, for this invocation only and with no
# sticky state. Threaded through the identical six-site chain as --offload-ceiling above. Solving
# otherwise belongs where the standing policy's default_solve_site says it belongs; this flag is
# how the exception is requested, and the rendered block instructs the agent to say in its own
# artifact that local solving was ASKED FOR -- which is what makes the asked-for case
# distinguishable from a silent fallback. It wins over a `cloud` site and never touches
# default_shape.
#
# --allow-terminal: forwarded verbatim as skill_validate_input's 2nd positional argument, so a
# forced /orchestrate dispatch (--research/--plan/--implement on an already-terminal task) can
# reach this script's task-identity resolution instead of hitting skill_validate_input's
# terminal-state exit 1. Absent by default -- only orchestrate-cycle-plan.sh's forced path ever
# passes it (when forced_this_cycle[$t] is true). An ordinary (unforced) dispatch never sees this
# flag and behaves exactly as before.
#
# --compare: advisory-only, lean-implementation-scoped mode hint (see COMPARE_FLAG in
# parse-command-args.sh). Emits a single `- compare_flag: true` line into the written dispatch
# file's `## Identity` section — emitted ONLY when the flag is true, so a no-flag dispatch file
# is byte-identical to one built before this flag existed.
#
# --gate: advisory-only intermediate verification-tier mode hint (see GATE_FLAG in
# parse-command-args.sh). Emits a single `- gate_flag: true` line into the written dispatch
# file's `## Identity` section — emitted ONLY when the flag is true, so a no-flag dispatch file
# is byte-identical to one built before this flag existed, exactly as for --compare above.
# ADVISORY ONLY: the flag never blocks a dispatch, never fails one, and never downgrades status.
# This script is deliberately phase-agnostic about it — it records whatever it is told. Scoping
# `--gate` to implement dispatches is orchestrate-cycle-plan.sh's forwarding guard's job.
#
# --batch-gate-deferral (implement phase only): narrows what THIS dispatch must independently
# discharge for its final phase's `**Verification Tier**: full` declaration, when this task is
# one of several `implement`-phase dispatches inside one multi-task /orchestrate batch
# invocation. Emitted ONLY when the flag is present AND phase is `implement` — a `## Batch Gate
# Deferral` section is appended naming: that the plan's final phase declares `full`; that this
# dispatch discharges a scoped tier against the files this phase actually touched instead; the
# two sanctioned narrowing invocations (`run-all.sh --only SUITE[,...]`,
# `verify-deploy.sh --only-gate N[,...]`); and that the complete gate set runs once for the whole
# batch at the end of this invocation, with its result attributed back to this task. See
# `context/formats/plan-format.md`'s "Batch-aware deferral" subsection and
# `context/contracts/phase-closure.md`'s no-promotion-without-evidence carve-out for the contract
# this honors. BYTE-IDENTICAL-WHEN-ABSENT, exactly like --compare/--gate above: a dispatch built
# without this flag is unchanged by its existence — no section is emitted, and the plan file's
# own `**Verification Tier**:` field is never read, derived, or rewritten by this script either
# way. On a non-`implement` phase the flag is silently accepted and ignored (no section emitted),
# matching `--gate`'s own phase-agnostic recording posture — scoping it to implement dispatches
# only is orchestrate-cycle-plan.sh's forwarding guard's job, exactly as documented for --gate.
#
# Prior Decisions: when `specs/{NNN}_{slug}/.decisions.json` exists and is non-empty (schema in
# docs/architecture/handoff-schema.md's "## Decisions File Schema (.decisions.json)" section),
# emits a "## Prior Decisions" section listing each entry's question/answer/cycle/timestamp, so a
# dispatched agent sees what the lead's batched AskUserQuestion relay already settled. Absent or
# empty file emits nothing — a dispatch built for a task with no .decisions.json stays
# byte-identical to one built before this feature existed.
#
# Supersession marking: each entry's optional `description_fingerprint` (written by
# orchestrate-record-decision.sh from the point that field was introduced forward) is compared
# against a digest of the CURRENT description, computed here with the identical
# `printf '%s' | sha256sum` shape. A mismatching entry gains an inline `POTENTIALLY SUPERSEDED`
# line; an entry with no fingerprint is never marked (absence means "cannot be verified", not
# "superseded"). The section's own intro prose is conditional: the unconditional "Treat these as
# settled" wording fires only when NO entry in this render mismatched (or sha256sum/the field is
# unavailable, in which case the render is byte-identical to before this feature existed); a
# render with at least one mismatch instead says to treat only an unmarked answer as settled, and
# points at `docs/architecture/orchestrate-state-machine.md`'s "Prior Decisions vs. Current
# Description: Precedence" section for the full rule. See that section for the complete
# precedence statement and its two accepted approximations.
#
# Obligation rendering: each entry's optional `obligation` (written by
# orchestrate-record-decision.sh's `--obligation` argument, schema in handoff-schema.md's
# "Decisions File Schema" section) is rendered inline as an `Obligation: ...` line when present,
# in both the fingerprint-aware and fingerprint-unavailable branches below -- this composer only
# EMITS the claim, it never ADJUDICATES whether the named obligation is actually discharged by
# the recorded route (see context/formats/report-format.md's "Owner ruling — split by
# capability" paragraph; the receiving agent adjudicates). When at least one rendered entry
# carries an obligation, the section additionally emits an instruction to verify discharge
# before beginning phase work and to raise a NEW, specific blocking question (never a re-ask of
# the original) if the route does not hold. An entry with no `obligation` key renders exactly as
# before this field existed.
#
# --pending-gate-finding "TEXT": the caller's own resolution (orchestrate-cycle-plan.sh scans
# this session's verify_deploy_baseline_notices for the latest entry that withheld THIS task via
# the Inter-Cycle Redeploy Checkpoint's self-attribution screen -- see
# context/patterns/batch-orchestration-guardrails.md for that screen's full contract) of whatever
# verify-deploy finding caused this task to be withheld from reconcile and left at `implementing`
# for a re-dispatch. Without this, a re-dispatch after a withheld completion carried no mention
# of the finding that caused the withholding at all, so the dispatched agent would repeat its
# already-complete work and re-report `implemented` without ever touching the actual blocker,
# looping until the cycle budget drained. When non-empty, emits an "## Outstanding Gate Finding"
# section naming the finding text verbatim and stating it must be closed before completion will
# be allowed. Empty-value-skips-section, the same convention as every other flag in this file: a
# dispatch built with no pending finding (the common case) stays byte-identical to one built
# before this flag existed.
#
# --dirty-warning "<json>": the invocation-scoped dirty-tree warning object
# orchestrate-cycle-plan.sh's cycle_plan_admission() captured once (first cycle only; a later
# cycle replays the same object rather than re-deriving it -- see
# scripts/lib/batch-admission-lib.sh's own header). Renders an additive "## Dirty Tree Warning"
# section via batch_admission_dirty_warning_render's `dispatch` audience: the do-not-stage
# instruction naming every pre-existing dirty path, with its layer 1-3 cause when known.
# Empty-value-skips-section, the same convention as every other flag in this file: a dispatch
# built with no warning (the common case -- a clean tree, or state-territory-only dirt) stays
# byte-identical to one built before this flag existed.
#
# --dirty-warning-file PATH: the same warning object, read from PATH instead of taken inline.
# The caller uses it for a warning too large to pass as one argument (the kernel caps a single
# argument string at 128 KiB on Linux); the rendered section is identical either way. An
# unreadable or empty PATH yields no section, the same as an empty --dirty-warning.
#
# --phase-number N (implement phase only, hard mode's per-phase dispatch -- Decision Structure H1
# in the task that ported single-task features into the batch engine): records the SINGLE plan
# phase this dispatch is scoped to. Adds a "## Phase Mission" section to the dispatch file naming
# the phase and this task's own phases_completed/phases_total (read from the handoff file, the
# same named-field read the caller's own heading-scan already performs). Optional and absent from
# every base-mode call.
#
# Wait Discipline (external-process-wait + bounded-build-waiter pointers): this script
# unconditionally appends a "## Wait Discipline" pointer to every dispatch file it writes, in
# every phase (research, plan, implement) and mode (base and --hard) -- so a dispatched agent
# receives both the external-process wait discipline (bounded polling; never an unbounded watch,
# no-op filler calls, or a Monitor/background wait that wakes on every unchanged poll) AND the
# local-detached-command bounded-waiter discipline (hard timeout, `kill -0` on a captured PID,
# never `ps | grep`/`pgrep -f`, one waiter per log) independent of which agent contract or
# `hard_contracts` routing it happens to load. This block and "## User-Decision Contract" are
# the two deliberate, permanent exceptions to the byte-identical-when-inactive invariant every
# other section in this file follows -- neither is gated behind an `if`, and neither should be.
#
# --spec-from-report (implement phase only -- a route-verdict policy accepted an
# `implement_direct` verdict): when present AND phase is `implement`, skips the `plan_path`
# resolution entirely, resolves the research report with the SAME two-step the `plan` phase's
# `research_artifact` resolution above already uses (the `state.json` `artifacts[] | select(.type
# == "report")` read, falling back to `ls -1 "${TASK_DIR}/reports/"*.md | sort -V | tail -1`), and
# emits a "## Spec (No Plan)" section in place of "## Plan". BYTE-IDENTICAL-WHEN-ABSENT, exactly
# like --compare/--gate/--batch-gate-deferral above: a dispatch built without this flag is
# unchanged by its existence. Never edits agents/general-implementation-agent.md -- the no-plan
# implement directive is carried entirely by this composed section.
#
# --spec-from-description (implement phase only -- a route-verdict policy accepted a
# CREATION-TIME `implement_direct` verdict, whose spec source is the task's own `.description`
# in `specs/state.json` rather than any research report, because no research round ever ran):
# when present AND phase is `implement`, skips the `plan_path` resolution entirely, resolves the
# task description directly from `specs/state.json` for this task number, and emits a
# "## Spec (No Plan — Description)" section in place of "## Plan". BYTE-IDENTICAL-WHEN-ABSENT,
# exactly like `--spec-from-report` above: a dispatch built without this flag is unchanged by its
# existence. A SIBLING flag, never a silent fallback inside `--spec-from-report` -- the two are
# mutually exclusive per dispatch (refused loudly, exit 2, if both are given), because
# `--spec-from-report`'s own prose above says in as many words "the research report named above
# is the work list", which would be false for a dispatch with no report at all. The composed
# section's own prose states that NO research round validated any claim this description makes
# about current code, and that the implementer owes premise re-validation against live state
# before acting on any such claim (Decision 6's counterweight to a wrong creation-time estimate
# skipping research on something that needed it).
#
# --plan-tier light|phased (plan phase only -- a route-verdict policy accepted a `light_plan` or
# `phased_plan` verdict): when present AND phase is `plan`, emits a single `- plan_tier: <value>`
# line in the "## Identity" section, exactly as compare_flag/gate_flag do above.
# BYTE-IDENTICAL-WHEN-ABSENT: no line is emitted when the flag is absent. An unrecognised value
# (anything other than `light` or `phased`) is a usage error (exit 2), never silently ignored.
#
# --probe-answer "..." (plan phase only -- a route-verdict policy accepted a `probe` verdict and
# its aux dispatch's carrier answer has since been threaded back in by
# orchestrate-cycle-plan.sh's build_args block): when present AND phase is `plan`, emits a
# "## Probe Answer" section (not merely an Identity line, unlike --plan-tier -- the answer text
# itself needs room a single Identity line cannot give it), placed beside "## Research Artifact"
# /"## Prior Plan" above. BYTE-IDENTICAL-WHEN-ABSENT: no section is emitted when the flag is
# absent or empty.
#
# --territory "<json>" (the task that carries concurrent-sibling territory into base-mode
# dispatch briefs): NO LONGER hard-mode-only. `orchestrate-cycle-plan.sh`'s per-cycle planner now
# populates this flag for EVERY dispatch a multi-task cycle builds, in EVERY mode, whenever the
# cycle schedules more than one task this same cycle -- carrying a `concurrent_siblings` payload
# (each sibling's task number, phase, declared `file_scope`, an explicit `file`/`coarse`/
# `undeclared` granularity classification, and a generic re-read-before-editing/stage-your-own-
# hunks/no-reverting-snapshot procedural note) alongside, or merged into, whatever hard-mode H1/H7
# owned-files literal that same task may also carry. This script itself only ever renders whatever
# JSON it is given, unchanged, under "## Territory" below -- it never computes or validates the
# payload's shape. The one behavior this script DOES own: the `context/contracts/territory.md`
# pointer is emitted directly inside the "## Territory" block for every case except
# hard_mode=true+phase=implement (the one case where hard_contracts_block's own core_contracts
# list already pulls that same contract in via `<hard-mode-contracts>`), so a base-mode dispatch --
# which never renders `<hard-mode-contracts>` at all -- still gets pointed at the contract that
# governs the JSON it just received. See `## Territory` below and
# `context/contracts/territory.md`'s "Cross-Task Territory (Base Mode)" section.
#
# where <phase> is one of: research | plan | implement
#
# Caller-owned, never generated here (per this task's Non-Goals -- see the plan this script
# implements): `--seq N` (minted by the caller's own dispatch_seq counter, e.g.
# skill_orchestrate_mint_dispatch_seq) and `--dispatch-start-ts` (the caller's own `date -u +%s`
# capture immediately before the Agent tool call). This script only RECORDS both values into the
# dispatch file; it never mints or stamps either one itself.
#
# Output: a single line of compact JSON on stdout:
#   {"dispatch_file": "<absolute path>", "model": "<haiku|sonnet|opus|fable|>"}
# `model` is empty (never the string "null") when --model was not passed.
#
# Exit codes:
#   0 - dispatch file written successfully; JSON printed on stdout
#   1 - task not found in state.json or the archive, or task is in a terminal state and
#       --allow-terminal was not passed (propagated from skill_validate_input, which itself
#       exits 1 in both cases)
#   2 - usage error (missing/invalid arguments)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Degrade-safe guarded source (context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy
# Emission Sites" subsection, Decision 1(c)): a missing lib falls back to a no-op fragment rather
# than a source-time failure.
_RR_LIB="${SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
# shellcheck source=lib/redeploy-remedy-lib.sh
[ -f "$_RR_LIB" ] && . "$_RR_LIB"
declare -F redeploy_remedy_fragment >/dev/null 2>&1 || redeploy_remedy_fragment() { printf '%s' ""; }

usage() {
  cat <<'USAGE'
Usage: orchestrate-build-dispatch.sh <task_number> <phase> --session SID --seq N
         [--clean] [--lit] [--compare] [--gate] [--batch-gate-deferral] [--hard] [--fast]
         [--model M] [--focus "..."] [--territory "..."] [--offload-ceiling N] [--phase-number N]
         [--dispatch-start-ts TS] [--allow-terminal] [--pending-gate-finding "..."]
         [--dirty-warning "..." | --dirty-warning-file PATH]

<phase> is one of: research | plan | implement
USAGE
}

if [ "$#" -lt 2 ]; then
  usage >&2
  exit 2
fi

task_number="$1"; shift
phase="$1"; shift

case "$phase" in
  research|plan|implement) ;;
  *)
    echo "ERROR: orchestrate-build-dispatch.sh: phase must be research|plan|implement, got '$phase'" >&2
    usage >&2
    exit 2
    ;;
esac

session_id=""
dispatch_seq=""
clean_flag="false"
lit_flag="false"
compare_flag="false"
gate_flag="false"
batch_gate_deferral_flag="false"
hard_mode="false"
effort_flag=""
model_flag=""
focus_prompt=""
territory=""
offload_ceiling_flag=""
solve_local_flag="false"
sibling_cloud_targets_flag=""
dispatch_start_ts=""
phase_number=""
allow_terminal="false"
pending_gate_finding=""
dirty_warning=""
spec_from_report_flag="false"
spec_from_description_flag="false"
plan_tier_flag=""
probe_answer_flag=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --seq) dispatch_seq="${2:-}"; shift 2 ;;
    --phase-number) phase_number="${2:-}"; shift 2 ;;
    --clean) clean_flag="true"; shift ;;
    --lit) lit_flag="true"; shift ;;
    --compare) compare_flag="true"; shift ;;
    --gate) gate_flag="true"; shift ;;
    --batch-gate-deferral) batch_gate_deferral_flag="true"; shift ;;
    --hard) hard_mode="true"; effort_flag="hard"; shift ;;
    --fast) effort_flag="fast"; shift ;;
    --model) model_flag="${2:-}"; shift 2 ;;
    --focus) focus_prompt="${2:-}"; shift 2 ;;
    --territory) territory="${2:-}"; shift 2 ;;
    --offload-ceiling) offload_ceiling_flag="${2:-}"; shift 2 ;;
    --solve-local) solve_local_flag="true"; shift ;;
    --sibling-cloud-targets) sibling_cloud_targets_flag="${2:-}"; shift 2 ;;
    --dispatch-start-ts) dispatch_start_ts="${2:-}"; shift 2 ;;
    --allow-terminal) allow_terminal="true"; shift ;;
    --pending-gate-finding) pending_gate_finding="${2:-}"; shift 2 ;;
    --dirty-warning) dirty_warning="${2:-}"; shift 2 ;;
    --dirty-warning-file) dirty_warning="$(cat -- "${2:-}" 2>/dev/null || true)"; shift 2 ;;
    --spec-from-report) spec_from_report_flag="true"; shift ;;
    --spec-from-description) spec_from_description_flag="true"; shift ;;
    --plan-tier)
      plan_tier_flag="${2:-}"
      case "$plan_tier_flag" in
        light|phased) ;;
        *)
          echo "ERROR: orchestrate-build-dispatch.sh: --plan-tier must be 'light' or 'phased', got '${plan_tier_flag}'" >&2
          usage >&2
          exit 2
          ;;
      esac
      shift 2
      ;;
    --probe-answer) probe_answer_flag="${2:-}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *)
      echo "ERROR: orchestrate-build-dispatch.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ -z "$session_id" ] || [ -z "$dispatch_seq" ]; then
  echo "ERROR: orchestrate-build-dispatch.sh: --session and --seq are required" >&2
  usage >&2
  exit 2
fi

if [ "$spec_from_report_flag" = "true" ] && [ "$spec_from_description_flag" = "true" ]; then
  echo "ERROR: orchestrate-build-dispatch.sh: --spec-from-report and --spec-from-description are mutually exclusive per dispatch" >&2
  usage >&2
  exit 2
fi

if ! [[ "$task_number" =~ ^[0-9]+$ ]]; then
  echo "ERROR: orchestrate-build-dispatch.sh: task_number must be numeric, got '$task_number'" >&2
  exit 2
fi

# ─── Task identity: skill-base.sh's skill_validate_input is the single source (no separate
# DESCRIPTION/description case-alias reconciliation needed -- this script IS the source) ───────
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/skill-base.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
cd "$SKILL_REPO_ROOT"

skill_validate_input "$task_number" "$allow_terminal"
description="$DESCRIPTION"
task_type="$TASK_TYPE"

handoff_path_abs="${TASK_DIR_ABS}/.orchestrator-handoff.json"

# ─── Dispatch-start heartbeat pulse (Piece 1, Phase 2 of the honest-session-liveness task) ────
# Fires the SAME mechanized task-lock/session-registry heartbeat update-phase-status.sh uses,
# at this always-run dispatch-boundary entry point, so a task routed to an implementation agent
# that never calls update-phase-status.sh still gets liveness coverage. Labelled "dispatch-start"
# (non-numeric, distinct from any real phase number) so the two pulse sources stay separable in
# .agent-logs/heartbeat-trace.log. Never blocks, never writes to stdout, never affects this
# script's exit code -- see context/patterns/task-lock.md's "Heartbeat Coverage Is Per-Caller,
# Not Repo-Wide" section and scripts/lib/phase-heartbeat-lib.sh's own header comment.
hb_lib_candidates=(
  "${SKILL_REPO_ROOT}/.claude/scripts/lib/phase-heartbeat-lib.sh"
  "${SKILL_REPO_ROOT}/agent-system/extensions/core/scripts/lib/phase-heartbeat-lib.sh"
)
for _hb_candidate in "${hb_lib_candidates[@]}"; do
  if [ -f "$_hb_candidate" ]; then
    # shellcheck disable=SC1090
    . "$_hb_candidate"
    break
  fi
done
if [ -z "${PHASE_HEARTBEAT_DISABLE:-}" ] && declare -f phase_heartbeat_pulse >/dev/null 2>&1; then
  phase_heartbeat_pulse "$SKILL_REPO_ROOT" "$TASK_DIR_ABS" "$task_number" "dispatch-start" "$session_id" >/dev/null || true
fi

if [ -z "$description" ]; then
  echo "[orchestrate-build-dispatch] WARNING: empty description at dispatch prep (phase=$phase) — memory retrieval and literature briefing will be skipped" >&2
fi

# ─── Artifact round resolution (mirrors SKILL.md's resolve_cycle_artifact_number()) ────────────
case "$phase" in
  research) artifact_mode="current"; artifact_dir="reports/" ;;
  plan)     artifact_mode="prev";    artifact_dir="plans/" ;;
  implement) artifact_mode="prev";   artifact_dir="summaries/" ;;
esac
skill_read_artifact_number "$task_number" "$PADDED_NUM" "$PROJECT_NAME" "$artifact_dir" "$artifact_mode"
# ARTIFACT_NUMBER / ARTIFACT_PADDED now exported by skill_read_artifact_number.

# ─── Phase-specific inputs ──────────────────────────────────────────────────────────────────────
research_artifact=""
existing_plan_path=""
plan_path=""
spec_report_path=""
spec_description=""
continuation="null"

if [ "$phase" = "plan" ]; then
  research_artifact=$(jq -r --argjson num "$task_number" \
    '[.active_projects[] | select(.project_number == $num) | .artifacts // [] | .[] | select(.type == "report")] | .[0].path // ""' \
    specs/state.json)
  # Phase 5 (artifact-based admission): a forced --plan round on a task that already has a plan
  # dispatches reviser-agent, which reads `existing_plan_path` (see agents/reviser-agent.md's
  # Stage 1/2) to enter Plan Revision mode rather than Description Update mode. Same
  # `ls | sort -V | tail -1` newest-artifact idiom the implement branch below already uses.
  # Absent plan -> stays "" -> neither line is rendered below -> the ordinary planner-agent path
  # (no prior plan) is byte-for-byte unchanged.
  existing_plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1) || existing_plan_path=""
fi

if [ "$phase" = "implement" ]; then
  if [ "$spec_from_report_flag" = "true" ]; then
    # --spec-from-report: an accepted implement_direct route verdict. Skip plan_path resolution
    # entirely -- this dispatch carries no plan artifact -- and resolve the research report with
    # the SAME two-step the plan phase's research_artifact resolution above uses.
    spec_report_path=$(jq -r --argjson num "$task_number" \
      '[.active_projects[] | select(.project_number == $num) | .artifacts // [] | .[] | select(.type == "report")] | .[0].path // ""' \
      specs/state.json)
    if [ -z "$spec_report_path" ]; then
      spec_report_path=$(ls -1 "${TASK_DIR}/reports/"*.md 2>/dev/null | sort -V | tail -1) || spec_report_path=""
    fi
  elif [ "$spec_from_description_flag" = "true" ]; then
    # --spec-from-description: an accepted CREATION-TIME implement_direct route verdict. Skip
    # plan_path resolution entirely -- this dispatch carries no plan artifact and no report --
    # and resolve the task's own description directly from specs/state.json.
    spec_description=$(jq -r --argjson num "$task_number" \
      '.active_projects[] | select(.project_number == $num) | .description // ""' \
      specs/state.json)
  else
    plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1) || plan_path=""
  fi
  # Shared helper (scripts/lib/continuation-pointer-lib.sh) — the SAME resolution
  # orchestrate-triage-classify.sh's continuation_ok predicate now also calls, collapsing the two
  # previously hand-copied implementations into one.
  # shellcheck disable=SC1091
  source "${SCRIPT_DIR}/lib/continuation-pointer-lib.sh"
  continuation=$(resolve_continuation_pointer "$handoff_path_abs")

  # phases_completed/phases_total for --phase-number's "## Phase Mission" section below (hard
  # mode's per-phase dispatch only) — the same named-field handoff read single-task Stage 4's H1
  # branch performs before any dispatch. Absent handoff (first cycle) defaults to 0/0, matching
  # that branch's own defaults exactly.
  if [ -n "$phase_number" ]; then
    if [ -f "$handoff_path_abs" ]; then
      phases_completed_for_mission=$(jq -r '.phases_completed // 0' "$handoff_path_abs" 2>/dev/null) || phases_completed_for_mission=0
      phases_total_for_mission=$(jq -r '.phases_total // 0' "$handoff_path_abs" 2>/dev/null) || phases_total_for_mission=0
    else
      phases_completed_for_mission=0
      phases_total_for_mission=0
    fi
  fi
fi

# ─── Stage 3.5 output 1: memory_context (repo-scoped Sapience vault retrieval), skipped when
# --clean ─────────────────────────────────────────────────────────────────────────────────────
memory_context=""
if [ "$clean_flag" != "true" ]; then
  memory_arg3=""
  [ "$phase" = "research" ] && memory_arg3="$focus_prompt"
  # sapience-retrieve.sh's exit-code split (see its own header): 1 is a BENIGN no-match (no
  # token, zero hits, ...) and degrades to empty exactly as before; 2 is a GENUINE
  # transport/HTTP failure, captured non-fatally into this task's issue log below. Capturing
  # stderr costs one mktemp and no second network call -- the status/body diagnostic is read
  # from the SAME request sapience-retrieve.sh already makes.
  _memory_stderr_file="$(mktemp 2>/dev/null)" || _memory_stderr_file=""
  memory_exit=0
  if [ -n "$_memory_stderr_file" ]; then
    memory_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/sapience-retrieve.sh" "$description" "$task_type" "$memory_arg3" 2>"$_memory_stderr_file") || memory_exit=$?
  else
    memory_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/sapience-retrieve.sh" "$description" "$task_type" "$memory_arg3" 2>/dev/null) || memory_exit=$?
  fi
  if [ "$memory_exit" -eq 2 ]; then
    _memory_stderr=""
    [ -n "$_memory_stderr_file" ] && _memory_stderr="$(cat "$_memory_stderr_file" 2>/dev/null || true)"
    bash "${SKILL_REPO_ROOT}/.claude/scripts/issue-record.sh" --task-dir "$TASK_DIR_ABS" \
      --kind issue --class "infrastructure/transport unavailable" --severity minor \
      --what-happened "${_memory_stderr:-sapience-retrieve.sh: genuine transport/HTTP failure}" \
      --phase "$phase" ${dispatch_seq:+--dispatch-seq "$dispatch_seq"} \
      --resolution worked_around ${session_id:+--session "$session_id"} \
      >/dev/null 2>&1 || true
  fi
  [ -n "$_memory_stderr_file" ] && rm -f "$_memory_stderr_file"
  [ "$memory_exit" -ne 0 ] && memory_context=""
  unset _memory_stderr_file _memory_stderr memory_exit
fi

# ─── Stage 3.5 output 1b: sapience_notes_instruction — a short emission-instruction block for
# the completing implementation agent, phase- and presence-gated (phase=implement AND the
# sapience extension's write-side script present), deliberately OUTSIDE the --clean suppression
# above: --clean suppresses memory *retrieval* (memory_context), never an agent's own obligation
# to report what it learned. Kept short by design: the field name, the 3-8 bound, a one-sentence
# capture framing, and a pointer to the full field spec — the agent's own Stage 6c in
# general-implementation-agent.md carries the detail. ───────────────────────────────────────────
sapience_notes_instruction=""
if [ "$phase" = "implement" ] && [ -f "${SKILL_REPO_ROOT}/.claude/scripts/sapience-remember.sh" ]; then
  sapience_notes_instruction="## Sapience Notes

Before returning, emit 3-8 durable, cross-session findings (a decision and its rationale, a
measured fact about an external system, a correction to an assumption this work disproved, a
non-obvious constraint) as the top-level \`sapience_notes\` array in \`.return-meta.json\` — a sibling field
to \`memory_candidates\`, targeting a different destination (the hosted Sapience vault), never
nested under \`completion_data\`. See \`context/formats/return-metadata-file.md\`'s \`###
sapience_notes (optional)\` section for the full per-object field spec. Fewer than 3 is recorded
as a visible gap; more than 8 is truncated — both enforced mechanically at the write site, not
by this instruction."
fi

# ─── Stage 3.5 output 1c: deploy_ordering_instruction — states the source-store-edit-before-
# final-deploy ordering rule for the implementing agent. Gated SOLELY on phase=implement, no
# other input whatsoever ($plan_path, file_scope, territory JSON, a flag, a filesystem probe):
# this is a correctness requirement, not a stylistic choice. Any additional input would make
# this block sensitive to exactly what test-orchestrate-build-dispatch.sh's Group 18
# hash-stability pin asserts the implement dispatch body ignores (see that group's own header
# comment for the pin's actual scope). The deploy-headless.sh reference below stays mid-sentence
# and quoted, matching deploy_freshness_context's shape above -- a line-start
# 'bash <path>/deploy-headless.sh' token is what test-lint-deploy-caller-wrap.sh classifies as a
# GENUINE deploy caller requiring a structural wrap this composer does not have. ───────────────
deploy_ordering_instruction=""
if [ "$phase" = "implement" ]; then
  deploy_ordering_instruction="## Deploy Ordering

Every edit to the source store (\`agent-system/extensions/**\`) must land BEFORE this
phase's final \`bash .claude/scripts/deploy-headless.sh\` run. No source-store edit may land
after that final run. If a further source-store edit becomes necessary, it is not a
trailing fix: re-run \`deploy-headless.sh\` afterwards as a genuinely new final step before
returning.

Why: postflight's completion-deploy gate refuses the completion write when this task's
\`modified_files\` overlap \`agent-system/extensions/**\` and the deployed tree is older than
the newest source-store edit, deferring the task to the next cycle's Inter-Cycle Redeploy
Checkpoint. A source edit landing after the deploy re-stales the tree and costs a whole
cycle."
fi

# ─── Stage 3.5 output 2: lit_context (headless — orchestrator_mode is always true here, so the
# two interactive directives (PROMPT_NEEDED's interactive branch, and any AskUserQuestion) are
# unreachable by construction; PROMPT_NEEDED itself is handled defensively below even though
# literature-lit-flag-resolve.sh never emits it when --orchestrator-mode true is passed) ────────
lit_context=""
if [ "$lit_flag" = "true" ]; then
  lit_rationale_file=$(mktemp)
  directive=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/literature-lit-flag-resolve.sh" \
    --lit-flag "true" \
    --orchestrator-mode "true" \
    --query "$description" 2>"$lit_rationale_file") || directive="GLOBAL_MISSING"
  lit_rationale="$(cat "$lit_rationale_file" 2>/dev/null || true)"
  rm -f "$lit_rationale_file"

  case "$directive" in
    LIT_DISABLED)
      lit_context=""
      ;;
    GLOBAL_MISSING)
      echo "[orchestrate-build-dispatch] No literature available this run: no per-repo sub-index and no global Literature index found. ($lit_rationale)" >&2
      lit_context=""
      ;;
    SUBINDEX_PRESENT)
      lit_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/literature-briefing-invoke.sh" --query "$description") || lit_context=""
      ;;
    AUTONOMOUS_GLOBAL|PROMPT_NEEDED)
      lit_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/literature-briefing-invoke.sh" --global "$description") || lit_context=""
      echo "[orchestrate-build-dispatch] [lit:auto] No per-repo sub-index found; autonomous context (orchestrator_mode=true) — running a global-corpus search instead of prompting. ($lit_rationale)" >&2
      ;;
    SPARSE_PROMPT_NEEDED)
      lit_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/literature-briefing-invoke.sh" --query "$description") || lit_context=""
      echo "[orchestrate-build-dispatch] [lit:auto] Per-repo sub-index is sparse or has a topic-scoped coverage delta; autonomous context (orchestrator_mode=true) — proceeding with the existing sub-index rather than prompting. ($lit_rationale)" >&2
      ;;
    *)
      echo "[orchestrate-build-dispatch] WARNING: unrecognized literature directive '$directive'; treating as GLOBAL_MISSING" >&2
      lit_context=""
      ;;
  esac
fi

# ─── Stage 3.5 output 3: effort_note ────────────────────────────────────────────────────────────
effort_note=""
if [ -n "$effort_flag" ]; then
  effort_note="Reasoning-depth guidance: this dispatch runs in --${effort_flag} mode."
fi

# ─── Stage 3.5 output 4: hard_contracts_block (gated on --hard) ────────────────────────────────
hard_contracts_block=""
if [ "$hard_mode" = "true" ]; then
  case "$phase" in
    research) core_contracts=(anti-analysis.md reference-grounding.md adversarial-verification.md) ;;
    plan)     core_contracts=(reference-grounding.md wrap-up.md anti-analysis.md) ;;
    implement)
      core_contracts=(anti-analysis.md wrap-up.md)
      [ -n "$territory" ] && core_contracts+=(territory.md)
      core_contracts+=(recovery.md phase-closure.md pre-edit-gate.md)
      ;;
  esac

  # shellcheck disable=SC1091
  source "${SCRIPT_DIR}/lib/manifest-routing-lib.sh"
  routing_lookup_flat "hard_contracts" "$task_type"
  if [ -n "$_ROUTE_LAST_VALUE" ]; then
    while IFS= read -r entry; do
      case "$entry" in
        replace:*)
          core_basename="${entry#replace:}"; core_basename="${core_basename%%:*}"
          override_path="${entry#replace:*:}"
          for i in "${!core_contracts[@]}"; do
            [ "${core_contracts[$i]}" = "$core_basename" ] && core_contracts[i]="$override_path"
          done
          ;;
        *)
          core_contracts+=("$entry")
          ;;
      esac
    done < <(echo "$_ROUTE_LAST_VALUE" | jq -r '.[]')
  fi

  hard_contracts_block="<hard-mode-contracts>"$'\n'
  for c in "${core_contracts[@]}"; do
    hard_contracts_block+="- context/contracts/${c}"$'\n'
  done
  hard_contracts_block+="</hard-mode-contracts>"
fi

# ─── Stage 3.5 output 5: deploy_freshness_context — surfaces the SAME per-extension, path-scoped
# staleness signal skill-base.sh's skill_preflight_update already emits to stderr at dispatch
# preflight (see that function's own comment block), but placed where the SPAWNED agent actually
# reads it: inside the dispatch file itself. Reuses skill_deploy_freshness_stale_names (defined
# by skill-base.sh, already sourced above at this script's own top) rather than re-deriving the
# deploy-freshness-lib.sh call a second time. Degrades to an empty string on every failure mode
# (library not resolvable, no .claude-extensions.json, missing jq/git, or a genuinely clean
# tree) exactly like that function's own contract, so a build with nothing stale produces a
# dispatch file byte-identical to one built before this feature existed — no block is emitted
# for an empty list, matching the memory_context/lit_context/hard_contracts_block precedent
# immediately above.
deploy_freshness_context=""
_stale_ext_names="$(skill_deploy_freshness_stale_names 2>/dev/null || true)"
if [ -n "$_stale_ext_names" ]; then
  _stale_ext_names_line="$(echo "$_stale_ext_names" | tr '\n' ' ' | sed 's/ *$//')"
  deploy_freshness_context="<deploy-freshness-context>"$'\n'
  deploy_freshness_context+="This repo's deployed .claude/ tree is STALE relative to the source store (agent-system/extensions/) for the following extension(s): ${_stale_ext_names_line}."$'\n'
  deploy_freshness_context+="Documented commands and instructions sourced from those extensions' deployed files may be out of date. Verify against the source store before relying on a command or instruction from a stale extension's deployed copy."$'\n'
  deploy_freshness_context+="A fresh-looking file elsewhere in this SAME deployed tree does NOT mean the tree is current — staleness here is per-extension, not whole-tree; a different extension can be stale even when the one you happened to check is not."$'\n'
  deploy_freshness_context+="Remedy: redeploy via 'bash .claude/scripts/deploy-headless.sh'. Do NOT hand-patch any file under .claude/** as a substitute — that would mask this divergence instead of fixing it. $(redeploy_remedy_fragment)"$'\n'
  deploy_freshness_context+="</deploy-freshness-context>"
fi

# ─── Stage 3.5 output 6: lean_readiness_context — the lean extension's language-server
# readiness probe (lean-mcp-preflight-check.sh --dispatch-block), called UNCONDITIONALLY here
# rather than gated on task_type. This is deliberate: a per-extension manifest hooks.preflight
# registration is resolved by task_type, so it structurally cannot reach a Lean project whose
# task_type is declared by a DIFFERENT extension (e.g. "formal") — the exact gap that let a
# dispatch proceed against an unreachable language server with no warning. The probe gates
# itself on its own lakefile detection (not on task_type), so calling it here reaches every
# Lean project regardless of which extension's task_type the task carries. Absent-safe (a
# deploy predating the lean extension, or a non-Lean repo, both produce empty output) and
# failure-degrades-to-empty exactly like memory_context/lit_context/deploy_freshness_context
# above, so a non-Lean dispatch build stays byte-identical to one built before this feature
# existed — no block is emitted for empty output.
#
# Measured added wall-clock cost of a dispatch build in THIS (non-Lean) repo, 5-run means,
# `date +%s%N` deltas around the whole script invocation: ~65ms before this call existed,
# ~65ms after (no measurable delta — the `[ -x ... ]` guard below short-circuits before any
# process is spawned when the probe script is absent, which is this repo's own case since it
# carries no lakefile).
lean_readiness_context=""
if [ -x "${SKILL_REPO_ROOT}/.claude/scripts/lean-mcp-preflight-check.sh" ]; then
  lean_readiness_context=$(bash "${SKILL_REPO_ROOT}/.claude/scripts/lean-mcp-preflight-check.sh" --dispatch-block 2>/dev/null) || lean_readiness_context=""
fi

# ─── Stage 3.5 output 7: solver_cloud_context — tells a dispatch of a DECLARED task type
# (gated via routing_lookup_flat "solver_cloud" "$task_type", the same flat one-level ladder
# hard_contracts_block above already uses -- never the two-level routing_lookup; see
# manifest-routing-lib.sh's own header warning against collapsing the two) that cloud offload
# exists for this build, what it is already authorized to spend, and what the default machine
# shape is. Reuses solver-offload-policy-lib.sh's absent-safe reader (solver extension,
# deployed at .claude/scripts/lib/ once that extension's manifest registers it): no policy file,
# no numeric ceiling, or a routing_lookup_flat miss all degrade to the SAME empty string, exactly
# like memory_context/lit_context/deploy_freshness_context/lean_readiness_context above -- a
# dispatch for an undeclared task type, or a declared one with no policy file, is byte-identical
# to a pre-change build. `--offload-ceiling N` (this invocation only, no sticky state) overrides
# the policy's standing ceiling when given; it never widens or replaces the default_shape.
#
# THREE BRANCHES, in descending precedence, once a ceiling has resolved:
#   1. `--solve-local` given -> solving stays on this machine BECAUSE IT WAS ASKED FOR, with an
#      instruction to say exactly that in the artifact. The flag wins over any policy site, the
#      same way --offload-ceiling wins over the standing ceiling, and never touches default_shape.
#   2. the policy's default_solve_site resolves (`cloud` or `local`) -> the dispatch is told where
#      solving BELONGS rather than that it may choose, and that a run solving in both places is a
#      failure. The `cloud` arm's over-ceiling case parks and asks; it explicitly does NOT fall
#      back to a local solve.
#   3. otherwise -> the site is UNRESOLVED (field absent, unrecognized value, or a deployed policy
#      lib predating the reader) and the render is BYTE-IDENTICAL to a pre-change build. This is
#      the degrade-to-today guarantee: an absent or malformed site field never silently mandates
#      a rent, and Group 31 asserts the byte-identity rather than a substring match.
#
# _render_sibling_cloud_advisory_lines <json> -- echoes zero or more advisory lines (trailing
# newline terminated) describing the sibling-declared cloud offload targets in <json> (the
# --sibling-cloud-targets flag value: a compact array of {"task_number","repo","package",
# "target"} objects, one per sibling-declared target), or the empty string when <json> is
# empty, absent, `[]`, or fails to parse as a non-empty JSON array -- the same empty-value-
# skips-flag / unparseable-value-degrades-to-nothing contract every other Stage 3.5 output
# already holds (see this script's own --sibling-cloud-targets header comment above). Never
# fails the build: a malformed value degrades silently to no advisory, never a dispatch-build
# error. Groups entries by task, then by (repo, package) within each task, and names which
# (repo, package) pair is shared by two or more DISTINCT sibling tasks -- the one case that can
# actually share a single rented machine's provision via solver-offload-run.sh's own repeated
# `--target` support.
_render_sibling_cloud_advisory_lines() {
  local json="$1"
  [ -z "$json" ] && { printf ''; return 0; }
  if ! echo "$json" | jq -e 'type == "array" and length > 0' >/dev/null 2>&1; then
    printf ''
    return 0
  fi

  local tasks_json
  tasks_json="$(echo "$json" | jq -c '
    group_by(.task_number) | map({
      task_number: .[0].task_number,
      groups: (group_by([.repo, .package]) | map({repo: .[0].repo, package: .[0].package,
        targets: ([.[].target] | unique)}))
    })
  ' 2>/dev/null)" || { printf ''; return 0; }
  [ -z "$tasks_json" ] && { printf ''; return 0; }

  local shared_pairs_json
  shared_pairs_json="$(echo "$json" | jq -c '
    group_by([.repo, .package])
    | map(select((map(.task_number) | unique | length) > 1) | [.[0].repo, .[0].package])
  ' 2>/dev/null)" || shared_pairs_json="[]"

  local out=""
  out+="Another task scheduled this same /orchestrate cycle has declared a cloud-sited solve."$'\n'
  out+="solver-offload-run.sh accepts several repeated --target flags, so one provision can carry several targets."$'\n'
  out+="Neither task is obliged to offload -- the choice remains the implementing agent's own, per the standing implicit-decision ruling (context/project/solver/domain/no-offload-command-decision.md)."$'\n'
  out+="Declared sibling cloud offload targets this cycle:"$'\n'

  local task_row task_number group repo package targets_csv shared
  while IFS= read -r task_row; do
    [ -z "$task_row" ] && continue
    task_number="$(echo "$task_row" | jq -r '.task_number')"
    while IFS= read -r group; do
      [ -z "$group" ] && continue
      repo="$(echo "$group" | jq -r '.repo')"
      package="$(echo "$group" | jq -r '.package')"
      targets_csv="$(echo "$group" | jq -r '.targets | join(", ")')"
      shared="$(echo "$shared_pairs_json" | jq --arg r "$repo" --arg p "$package" \
        'map(select(.[0] == $r and .[1] == $p)) | length > 0' 2>/dev/null)"
      if [ "$shared" = "true" ]; then
        out+="- task ${task_number}: repo ${repo}, package ${package}, targets: ${targets_csv} -- same repo and package as another sibling task; these could share a single provision"$'\n'
      else
        out+="- task ${task_number}: repo ${repo}, package ${package}, targets: ${targets_csv}"$'\n'
      fi
    done < <(echo "$task_row" | jq -c '.groups[]')
  done < <(echo "$tasks_json" | jq -c '.[]')

  printf '%s' "$out"
}

solver_cloud_context=""
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/manifest-routing-lib.sh"
routing_lookup_flat "solver_cloud" "$task_type"
if [ -n "$_ROUTE_LAST_VALUE" ]; then
  _solver_cloud_policy_lib="${SKILL_REPO_ROOT}/.claude/scripts/lib/solver-offload-policy-lib.sh"
  if [ -f "$_solver_cloud_policy_lib" ]; then
    # shellcheck disable=SC1090
    source "$_solver_cloud_policy_lib"
    _solver_cloud_ceiling=""
    _solver_cloud_ceiling_source=""
    if [ -n "${offload_ceiling_flag:-}" ]; then
      _solver_cloud_ceiling="$offload_ceiling_flag"
      _solver_cloud_ceiling_source="--offload-ceiling (this invocation only)"
    else
      _solver_cloud_ceiling="$(solver_offload_ceiling_usd 2>/dev/null)" || _solver_cloud_ceiling=""
      _solver_cloud_ceiling_source="the standing policy file"
    fi
    if [ -n "$_solver_cloud_ceiling" ]; then
      _solver_cloud_shape="$(solver_offload_default_shape 2>/dev/null)" || _solver_cloud_shape=""
      # The site is resolved ONLY through the policy lib's own independently-failing reader. A
      # lib that predates that reader (no such function) resolves to the unresolved branch, which
      # is byte-identical to a pre-change build -- the same degrade-to-today posture as an
      # absent field or an unrecognized value.
      _solver_cloud_site=""
      if declare -F solver_offload_default_solve_site >/dev/null 2>&1; then
        _solver_cloud_site="$(solver_offload_default_solve_site 2>/dev/null)" || _solver_cloud_site=""
      fi
      _solver_cloud_shape_line=""
      if [ -n "$_solver_cloud_shape" ]; then
        _solver_cloud_shape_line="Default shape: $(echo "$_solver_cloud_shape" | jq -r '"\(.provider) \(.server_type)/\(.location)"' 2>/dev/null)."
      fi
      solver_cloud_context="<solver-cloud-context>"$'\n'
      if [ "$solve_local_flag" = "true" ]; then
        # ─── Branch 3: local solving was EXPLICITLY ASKED FOR, this invocation only ───
        # Wins over a `cloud` site, exactly as --offload-ceiling wins over the standing ceiling.
        # The "say so in your artifact" instruction is load-bearing: it is what makes an
        # asked-for local solve distinguishable from a silent fallback by a later reader.
        solver_cloud_context+="Solving stays on THIS machine for this run, because a local solve was explicitly asked for (--solve-local, this invocation only, no sticky state)."$'\n'
        solver_cloud_context+="Do not offload. Say in your own artifact/summary that the local solve was ASKED FOR rather than fallen back to -- a reader must be able to tell the two apart."$'\n'
        solver_cloud_context+="Standing authorization, unused this run: up to \$${_solver_cloud_ceiling} for one run, from ${_solver_cloud_ceiling_source}."$'\n'
        if [ -n "$_solver_cloud_shape_line" ]; then
          solver_cloud_context+="${_solver_cloud_shape_line}"$'\n'
        fi
        solver_cloud_context+="See context/project/solver/domain/offload-authorization.md for the default solving site and this flag's place in the ladder."$'\n'
      elif [ "$_solver_cloud_site" = "cloud" ]; then
        # ─── Branch 2: the standing policy puts solving on the rented machine ───
        solver_cloud_context+="Solving for this build belongs on a rented machine, not this one. That is the standing policy's default solving site, not a choice to weigh."$'\n'
        solver_cloud_context+="Solving locally is the exception, taken only when it is asked for (--solve-local). A run that solves in BOTH places is a failure, not a safety margin."$'\n'
        solver_cloud_context+="Standing authorization: up to \$${_solver_cloud_ceiling} for one run, from ${_solver_cloud_ceiling_source}."$'\n'
        if [ -n "$_solver_cloud_shape_line" ]; then
          solver_cloud_context+="${_solver_cloud_shape_line}"$'\n'
        fi
        solver_cloud_context+="Under this ceiling: offload (solver-offload-run.sh) and report what it cost in your own artifact/summary -- an ordinary agent decision, no user_decision needed."$'\n'
        solver_cloud_context+="Over this ceiling: do NOT offload on your own say-so. Record the candidate (solver-offload-ledger.sh record-candidate), then either return a blocking user_decision naming the exact target and estimate -- it parks and surfaces at the next turn boundary -- or leave the solve owed and recorded in your own artifact where the rest of the phase does not depend on it. The same holds when the target cannot travel or the cloud is unavailable: you never choose a local solve. See context/project/solver/domain/offload-authorization.md for the full ladder."$'\n'
        solver_cloud_context+="A plan phase that sites its solving here has no effect under this default: solve it on the rented machine. That covers small checks, probes and checks of unknown size: commit them as modules, group them in one run with --batch-list, and judge the cost of the whole group, never of one check. A hook refuses a local solve; 'lake build --no-build' and the replay of returned artifacts are always allowed here."$'\n'
      elif [ "$_solver_cloud_site" = "local" ]; then
        # ─── Branch 2b: the standing policy puts solving on this machine ───
        solver_cloud_context+="Solving for this build belongs on THIS machine. That is the standing policy's default solving site."$'\n'
        solver_cloud_context+="Do not offload unless the task itself calls for it. A run that solves in BOTH places is a failure, not a safety margin."$'\n'
        solver_cloud_context+="Standing authorization, if an offload is nonetheless warranted: up to \$${_solver_cloud_ceiling} for one run, from ${_solver_cloud_ceiling_source}."$'\n'
        if [ -n "$_solver_cloud_shape_line" ]; then
          solver_cloud_context+="${_solver_cloud_shape_line}"$'\n'
        fi
        solver_cloud_context+="See context/project/solver/domain/offload-authorization.md for the full ladder."$'\n'
        solver_cloud_context+="A plan phase may override this resolved site for itself alone by stating its own site explicitly; silence or omission never overrides it."$'\n'
      else
        # ─── Branch 1: the site is UNRESOLVED (field absent, unrecognized, or the deployed
        # policy lib predates the reader) and no flag was given. This branch is BYTE-IDENTICAL
        # to the pre-change render -- do not reword it; test-orchestrate-build-dispatch.sh's
        # Group 31 asserts byte-identity of this whole block, not a substring match.
        solver_cloud_context+="Cloud offload exists for this build: a rented machine can run it instead of this one."$'\n'
        solver_cloud_context+="Standing authorization: up to \$${_solver_cloud_ceiling} for one run, from ${_solver_cloud_ceiling_source}."$'\n'
        if [ -n "$_solver_cloud_shape_line" ]; then
          solver_cloud_context+="${_solver_cloud_shape_line}"$'\n'
        fi
        solver_cloud_context+="Under this ceiling: offload (solver-offload-run.sh) and report what it cost in your own artifact/summary -- an ordinary agent decision, no user_decision needed."$'\n'
        solver_cloud_context+="Over this ceiling: do NOT offload. Record the candidate (solver-offload-ledger.sh record-candidate) and return a blocking user_decision naming the exact target and estimate -- it parks and surfaces at the next turn boundary. See context/project/solver/domain/offload-authorization.md for the full ladder."$'\n'
      fi
      _sibling_cloud_advisory="$(_render_sibling_cloud_advisory_lines "$sibling_cloud_targets_flag")"
      if [ -n "$_sibling_cloud_advisory" ]; then
        solver_cloud_context+="$_sibling_cloud_advisory"
      fi
      solver_cloud_context+="</solver-cloud-context>"
    fi
    # No numeric ceiling resolved (absent/malformed/ceiling-missing policy file, and no
    # --offload-ceiling override given) -- solver_cloud_context stays empty: an absent policy
    # file offloads nothing.
  fi
  # No policy-lib deployed at all (e.g. this repo has not loaded the solver extension) --
  # solver_cloud_context stays empty, same absent-safe posture.
fi

# ─── model resolution: pass-through, empty (never "null") when unset ───────────────────────────
model="$model_flag"

# ─── Prior decisions read path: specs/{NNN}_{slug}/.decisions.json (schema in
# docs/architecture/handoff-schema.md's "## Decisions File Schema (.decisions.json)" section) ───
# Byte-identical-when-absent: prior_decisions_block stays empty (and no section is emitted) when
# the file is absent or empty, matching the --compare flag's own no-flag-no-change precedent.
#
# Supersession detection (docs/architecture/orchestrate-state-machine.md's "Prior Decisions vs.
# Current Description: Precedence" section is the one authoritative statement of this rule):
# recompute the identical `printf '%s' | sha256sum` digest (orchestrate-record-decision.sh's
# writer-side shape) over the CURRENT description and compare it against each entry's recorded
# `description_fingerprint`. An entry with no fingerprint (predates the field, or was written on
# a host without sha256sum) is never marked -- absence means "cannot be verified", not
# "superseded". When sha256sum is unavailable here too, cur_fp stays empty, any_superseded stays
# false, and prior_decisions_block is built with the original, unconditional expression so the
# render is byte-identical to before this feature existed.
prior_decisions_block=""
decisions_file="${TASK_DIR_ABS}/.decisions.json"
cur_fp=""
any_superseded="false"
any_obligation="false"
if [ -f "$decisions_file" ]; then
  decisions_content=$(cat "$decisions_file" 2>/dev/null) || decisions_content="[]"
  decisions_count=$(echo "$decisions_content" | jq 'length' 2>/dev/null) || decisions_count=0
  if [ "$decisions_count" -gt 0 ]; then
    # any_obligation: independent of fingerprint/sha256sum availability -- obligation is a
    # separate optional field on the SAME entries, rendered by both branches below.
    any_obligation=$(echo "$decisions_content" | jq -r \
      'any(.[]; ((.obligation // "") == "") | not)' 2>/dev/null) || any_obligation="false"
    if command -v sha256sum >/dev/null 2>&1; then
      cur_fp="$(printf '%s' "$description" | sha256sum | awk '{print $1}')"
    fi
    if [ -n "$cur_fp" ]; then
      any_superseded=$(echo "$decisions_content" | jq -r --arg cur_fp "$cur_fp" \
        'any(.[]; (((.description_fingerprint // "") == "") | not) and ((.description_fingerprint == $cur_fp) | not))' 2>/dev/null) || any_superseded="false"
      prior_decisions_block=$(echo "$decisions_content" | jq -r --arg cur_fp "$cur_fp" \
        '.[] | "- Question: \(.question)\n  Answer: \(.answer)\n  Answered in cycle \(.cycle) at \(.timestamp)"
          + (if ((.obligation // "") == "") | not then "\n  Obligation: \(.obligation)" else "" end)
          + (if (((.description_fingerprint // "") == "") | not) and ((.description_fingerprint == $cur_fp) | not)
             then "\n  POTENTIALLY SUPERSEDED — the task description has changed since this answer was recorded; the current `## Description` above governs on conflict."
             else "" end)')
    else
      prior_decisions_block=$(echo "$decisions_content" | jq -r \
        '.[] | "- Question: \(.question)\n  Answer: \(.answer)\n  Answered in cycle \(.cycle) at \(.timestamp)"
          + (if ((.obligation // "") == "") | not then "\n  Obligation: \(.obligation)" else "" end)')
    fi
  fi
fi

# ─── Premise re-validation block (report-format.md's "## Carried-Figure Discipline" / "The
# premise a dispatch acts on" subsection -- Owner ruling: the composer EMITS, it never
# ADJUDICATES). Byte-identical-when-absent, matching the Prior Decisions block's own
# no-input-no-change precedent immediately above: emitted ONLY when this task directory already
# holds at least one prior dispatch's artifact (a report, plan, or summary file), because that is
# the only case where a prior artifact could possibly already have measured something the
# current description still asserts. On a task's first dispatch there is nothing to point at, so
# nothing is emitted and this obligation does no work -- the cost reasoning the same subsection
# records.
#
# This is lexical extraction only, bounded to the six Carried-Figure-Discipline trigger-class
# shapes' cheap lexical signatures (a numeric count/measurement; a command-output
# characterization; a file/line citation; a pass/fail/exit-status/gate-outcome claim; an "N of M"
# ratio; a hard always/never/cannot/is-required claim) -- it NEVER judges whether an extracted
# claim is true, stale, or contradicted by the prior artifact. That judgment is the receiving
# agent's to make (ADJUDICATES); deciding agreement/disagreement here would reproduce the
# semantic-contradiction-detection shape the general detector was rejected for (see
# report-format.md's "Internal consistency" paragraph).
premise_revalidation_block=""
prior_artifact_list=()
for _prior_subdir in reports plans summaries; do
  if [ -d "${TASK_DIR_ABS}/${_prior_subdir}" ]; then
    while IFS= read -r _prior_f; do
      [ -n "$_prior_f" ] && prior_artifact_list+=("$_prior_f")
    done < <(find "${TASK_DIR_ABS}/${_prior_subdir}" -maxdepth 1 -type f -name '*.md' 2>/dev/null | sort)
  fi
done

if [ "${#prior_artifact_list[@]}" -gt 0 ]; then
  premise_claims=$(printf '%s\n' "$description" | grep -nE \
    '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+|exit[[:space:]]+(status[[:space:]]+|code[[:space:]]+)?[0-9]+|\bPASS(ING)?\b|\bFAIL(ING)?\b|\bgate[0-9]+\b|\balways\b|\bnever\b|\bcannot\b|\bis required\b|[0-9]+[[:space:]]*(B|KB|MB|lines?|files?|suites?|cases?|tests?)\b' \
    2>/dev/null) || premise_claims=""
  if [ -n "$premise_claims" ]; then
    premise_revalidation_block="$premise_claims"
  fi
fi

# ─── Recorded Starting Position block (report-format.md's "## Carried-Figure Discipline" / "The
# premise a dispatch acts on" subsection -- the change request's own named fallback for exactly
# the case the Premise re-validation block above excludes on cost: a task's FIRST dispatch, where
# prior_artifact_list is empty and the lexical check above does no work at all). The carrier is
# `created` (read from the already-in-process $TASK_DATA, never a second specs/state.json read
# and never TASK_DATA_FILE) because it is the one description-adjacent timestamp that is NOT
# bumped by routine traffic: `last_updated` is rewritten by every preflight/postflight call on
# every phase, so it measures when a status transition was last recorded, not when the
# description's content was last written, and a commit SHA is barred outright because a squash
# landing orphans one reachable only from a work branch. Owner ruling unchanged: this gatherer
# EMITS an already-stored value and an elapsed interval; it never ADJUDICATES whether the age
# means any claim in `description` is still accurate -- that judgment stays the receiving agent's.
#
# Load-bearing for a future editor: the age's reference epoch is deliberately the per-RUN-stable
# epoch embedded in $session_id (common_session_id() mints sess_{epoch}_{rand}), NEVER
# $dispatch_start_ts. orchestrate-cycle-plan.sh's cycle_plan_dispatch_hash() carries a STANDING
# OBLIGATION that any new per-cycle-varying dispatch-body content must extend that normalizer's
# strip pattern in the same change, or the IDENTICAL DISPATCH HALT convergence guard silently
# goes inert -- dispatch_start_ts is one of the exact lines already stripped for being
# per-cycle-varying, so deriving from it here would trip that obligation. session_id is instead
# held constant across every cycle of one /orchestrate run, so a line derived from it is
# per-run-stable and never varies within a run, avoiding the obligation by construction rather
# than discharging it.
recorded_starting_position_block=""
rsp_created="$(echo "$TASK_DATA" | jq -r '.created // ""' 2>/dev/null)" || rsp_created=""
rsp_created_epoch=""
if [ -n "$rsp_created" ]; then
  rsp_created_epoch="$(date -u -d "$rsp_created" +%s 2>/dev/null || true)"
fi
if [ -n "$rsp_created_epoch" ]; then
  rsp_age_clause=""
  rsp_session_epoch="$(printf '%s\n' "$session_id" | awk -F'_' '{print $2}')"
  if printf '%s' "$rsp_session_epoch" | grep -qE '^[0-9]+$' && [ "$rsp_session_epoch" -gt 1500000000 ]; then
    rsp_delta=$(( rsp_session_epoch - rsp_created_epoch ))
    if [ "$rsp_delta" -ge 0 ]; then
      rsp_days=$(( rsp_delta / 86400 ))
      if [ "$rsp_days" -eq 0 ]; then
        rsp_age_clause="under 1 day"
      elif [ "$rsp_days" -eq 1 ]; then
        rsp_age_clause="1 day"
      else
        rsp_age_clause="${rsp_days} days"
      fi
    fi
  fi
  recorded_starting_position_block="recorded"
fi

# ─── Write specs/{NNN}_{slug}/.dispatch/{seq}.md ────────────────────────────────────────────────
dispatch_dir="${TASK_DIR_ABS}/.dispatch"
mkdir -p "$dispatch_dir"
dispatch_file="${dispatch_dir}/${dispatch_seq}.md"

{
  echo "# Dispatch Context: Task ${task_number}, phase=${phase}"
  echo ""
  echo "Generated by scripts/orchestrate-build-dispatch.sh — never hand-edit. Read this file in"
  echo "full before doing anything else; it names every input, output path, and contract this"
  echo "one dispatch carries."
  echo ""
  echo "## Identity"
  echo ""
  echo "- task_number: ${task_number}"
  echo "- phase: ${phase}"
  echo "- task_type: ${task_type}"
  echo "- session_id: ${session_id}"
  echo "- dispatch_seq: ${dispatch_seq}"
  if [ -n "$dispatch_start_ts" ]; then
    echo "- dispatch_start_ts: ${dispatch_start_ts}"
  fi
  if [ "$compare_flag" = "true" ]; then
    echo "- compare_flag: true"
  fi
  if [ "$gate_flag" = "true" ]; then
    echo "- gate_flag: true"
  fi
  if [ "$phase" = "plan" ] && [ -n "$plan_tier_flag" ]; then
    # Static per-dispatch value (the verdict that produced it), never per-cycle-varying -- no
    # extension to cycle_plan_dispatch_hash()'s strip pattern is needed for this line.
    echo "- plan_tier: ${plan_tier_flag}"
  fi
  echo ""
  # Unconditional (no flag gates this -- every composed dispatch carries it, research/plan/
  # implement alike): the consumption-time dispatch_seq freshness precheck. See
  # context/contracts/dispatch-freshness-precheck.md for the full verdict/sidecar contract this
  # section's receiving agent is obligated to follow (the "## Dispatch File" boilerplate's own
  # precheck paragraph points back here for the interpolated command, rather than reconstructing
  # it by hand). Placed immediately after "## Identity", beside the dispatch_seq value it is
  # about and ahead of every other contract section.
  #
  # FORWARD-POINTER: the interpolated command line below is per-cycle-varying (its
  # `${dispatch_seq}` argument changes every cycle), exactly like the "## Identity" block's own
  # `dispatch_seq`/`dispatch_start_ts` lines and the "## Issue Log" block's `--dispatch-seq`
  # boilerplate line above. orchestrate-cycle-plan.sh's cycle_plan_dispatch_hash() strips all
  # per-cycle-varying lines before hashing a composed dispatch file, so two genuinely identical
  # dispatches hash equal and the IDENTICAL DISPATCH HALT can fire; this line's strip pattern was
  # added to that function in the SAME change that added this section. Any future edit to this
  # line's shape MUST update that strip pattern too, or the halt goes inert again exactly as it
  # did for the Issue Log line before its own repair (see that function's header comment).
  echo "## Dispatch Freshness Precheck"
  echo ""
  echo "Before anything else — including this agent's own Stage 0 early-metadata write — run"
  echo "this exact command and act on its verdict; full contract:"
  echo "\`context/contracts/dispatch-freshness-precheck.md\`."
  echo ""
  echo "  bash .claude/scripts/orchestrate-check-dispatch-fresh.sh \"${TASK_DIR_ABS}\" ${dispatch_seq} ${task_number}"
  echo ""
  echo "\`FRESH\` and \`INDETERMINATE: <reason>\` both proceed normally. \`SUPERSEDED: <reason>\`"
  echo "means abort as a no-op: author no artifact, write no \`.return-meta.json\`, write no"
  echo "\`.orchestrator-handoff.json\`, make no status transition. Write"
  echo "\`.dispatch/<own_dispatch_seq>.superseded.json\` instead and record the abort via"
  echo "\`issue-record.sh\` (see the contract file above for the exact call)."
  echo ""
  echo "## Description"
  echo ""
  # Resolve-on-compose: a prior-art citation to a since-archived task's live specs/{NNN}_{SLUG}/
  # path is resolved to the location that actually exists (specs/archive/{NNN}_{SLUG}/...), or
  # annotated inline when it cannot be resolved at all -- see task-lookup-lib.sh's
  # task_lookup_resolve_text. Resolved into a SEPARATE variable: the raw `$description` remains
  # the sole input to description_fingerprint (sha256, below), sapience-retrieve.sh, and
  # literature-briefing-invoke.sh, none of which must see the resolved form.
  description_resolved="$(task_lookup_resolve_text "$description" "$SKILL_REPO_ROOT")"
  echo "${description_resolved}"
  if [ -n "$focus_prompt" ]; then
    echo ""
    focus_prompt_resolved="$(task_lookup_resolve_text "$focus_prompt" "$SKILL_REPO_ROOT")"
    echo "User focus: ${focus_prompt_resolved}"
  fi
  echo ""
  # Emitted here, immediately after Description (and its optional User focus: line), ahead of
  # every other section including the verification-scoping block below -- the change request's
  # own words ask that a receiving agent be told the snapshot's age "up front", and this is as
  # far up front as any optional section in this file gets. Phase-agnostic (research, plan, and
  # implement dispatches alike): the IDENTICAL DISPATCH HALT applies to every phase, and the
  # hash-safety argument in the gatherer's own header comment is phase-independent, so a phase
  # gate here would buy nothing.
  if [ -n "$recorded_starting_position_block" ]; then
    echo "## Recorded Starting Position"
    echo ""
    echo "- recorded_at: ${rsp_created} (epoch ${rsp_created_epoch})"
    if [ -n "$rsp_age_clause" ]; then
      echo "- age_at_run_start: ${rsp_age_clause}"
    fi
    echo ""
    echo "This task record's description was last written at the timestamp above. This line"
    echo "reports that record's own age and does not judge whether any claim inside the"
    echo "\`## Description\` below is still accurate. No part of that description has been"
    echo "independently re-verified against live code, a build, or an external repository's"
    echo "state at composition time -- re-derive any claim about external state before scoping"
    echo "work on it. See \`context/formats/report-format.md\`'s \"## Carried-Figure Discipline\""
    echo "section, \"The premise a dispatch acts on\" subsection, for the full obligation."
    echo ""
  fi
  # Emitted here, immediately after Description and ahead of the Plan/Continuation/Phase
  # Mission group, so a reader working the dispatch file top-down meets this
  # verification-scoping constraint before the plan body and phase mission it narrows. This
  # block previously sat nested inside the `[ "$phase" = "implement" ]` guard below
  # "## Phase Mission"; now that it is no longer nested there, the explicit
  # `[ "$phase" = "implement" ]` conjunct on the next line is what confines emission to
  # implement-phase dispatches only -- research- and plan-phase dispatches must still never
  # carry this section, even when --batch-gate-deferral is passed.
  if [ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]; then
    # Resolve the two narrowing-invocation paths across the deploy/source-store boundary,
    # using the SAME two-candidate, existence-checked pattern as hb_lib_candidates above: try
    # the deployed mirror first ("${SKILL_REPO_ROOT}/.claude/scripts/...", what a deploy-target
    # repository actually carries), fall back to the source-store path (for when this composer
    # runs inside the agent-system repo itself). Neither hardcoded "agent-system/..." path on
    # its own exists in a deploy-target repository -- see context/contracts/batch-gate-stage.md
    # for the contract this discharges.
    verify_touched_candidates=(
      "${SKILL_REPO_ROOT}/.claude/scripts/verify-touched.sh"
      "${SKILL_REPO_ROOT}/agent-system/extensions/core/scripts/verify-touched.sh"
    )
    verify_deploy_candidates=(
      "${SKILL_REPO_ROOT}/.claude/scripts/verify-deploy.sh"
      "${SKILL_REPO_ROOT}/agent-system/extensions/core/scripts/verify-deploy.sh"
    )
    resolved_verify_touched=""
    for _bgd_candidate in "${verify_touched_candidates[@]}"; do
      if [ -f "$_bgd_candidate" ]; then resolved_verify_touched="$_bgd_candidate"; break; fi
    done
    resolved_verify_deploy=""
    for _bgd_candidate in "${verify_deploy_candidates[@]}"; do
      if [ -f "$_bgd_candidate" ]; then resolved_verify_deploy="$_bgd_candidate"; break; fi
    done

    # Scan $plan_path (already resolved above for implement dispatches) for every phase section
    # declaring `**Verification Tier**: full`, regardless of that phase's own status marker --
    # content-derived, never status-derived, so the rendered text stays stable across cycles
    # while the plan itself is unchanged (see orchestrate-cycle-plan.sh's
    # cycle_plan_dispatch_hash() DECIDED AND RECORDED note for this section). Mirrors
    # validate-artifact.sh's own per-phase block-scan idiom (grep -nE "$PHASE_HEADING_ERE" |
    # cut -d: -f1, then a sed -n START,END slice per phase) so a reader of either script
    # recognizes the same pattern rather than a third hand-rolled variant.
    _bgd_full_tier_phases=()
    # Resolve the consumer repository's OWN declared project-specific gates (a Lean build, a
    # typst sync check, a module-invariant lint -- anything outside the deploy tree's own shell
    # suites) as a third narrowing form, and its declared closing_gate (for the
    # NO APPLICABLE NARROWING FORM clause's own wording below) -- same SCRIPT_DIR-relative,
    # existence-checked sourcing pattern as lib/phase-heading-patterns.sh just below. Resolved
    # from a repository-level declaration, never hardcoded into this agent system -- see
    # context/contracts/batch-gate-stage.md's "Narrowing-invocation paths are resolved, not
    # hardcoded" section.
    _bgd_vslib="${SCRIPT_DIR}/lib/verification-scope-lib.sh"
    _bgd_project_gates_lines=()
    _bgd_closing_gate=""
    if [ -f "$_bgd_vslib" ]; then
      # shellcheck disable=SC1090
      . "$_bgd_vslib"
      mapfile -t _bgd_project_gates_lines < <(verification_scope_project_gates "$SKILL_REPO_ROOT")
      _bgd_closing_gate="$(verification_scope_closing_gate "$SKILL_REPO_ROOT")"
    fi

    _bgd_phlib="${SCRIPT_DIR}/lib/phase-heading-patterns.sh"
    if [ -n "$plan_path" ] && [ -f "$plan_path" ] && [ -f "$_bgd_phlib" ]; then
      # shellcheck disable=SC1090
      . "$_bgd_phlib"
      mapfile -t _bgd_phase_lines < <(grep -nE "$PHASE_HEADING_ERE" "$plan_path" | cut -d: -f1)
      _bgd_total_lines=$(wc -l < "$plan_path")
      for _bgd_i in "${!_bgd_phase_lines[@]}"; do
        _bgd_start="${_bgd_phase_lines[$_bgd_i]}"
        _bgd_heading=$(sed -n "${_bgd_start}p" "$plan_path")
        _bgd_num=$(extract_phase_number "$_bgd_heading") || _bgd_num=""
        [ -z "$_bgd_num" ] && continue
        if [ $(( _bgd_i + 1 )) -lt "${#_bgd_phase_lines[@]}" ]; then
          _bgd_end=$(( _bgd_phase_lines[_bgd_i + 1] - 1 ))
        else
          _bgd_end="$_bgd_total_lines"
        fi
        _bgd_block=$(sed -n "${_bgd_start},${_bgd_end}p" "$plan_path")
        _bgd_tier=$(echo "$_bgd_block" | grep -oE '\*\*Verification Tier\*\*:[[:space:]]*[A-Za-z]+|\*\*Verification Tier:\*\*[[:space:]]*[A-Za-z]+' | head -1 | grep -oE '[A-Za-z]+$' || true)
        if [ "$_bgd_tier" = "full" ]; then
          _bgd_full_tier_phases+=("$_bgd_num")
        fi
      done
    fi
    _bgd_phase_list=""
    if [ "${#_bgd_full_tier_phases[@]}" -gt 0 ]; then
      # printf-join on ", " -- IFS-based `${arr[*]}` joining uses only IFS's FIRST character as
      # the separator, which would silently collapse ", " to "," and lose the space.
      _bgd_phase_list="$(printf '%s, ' "${_bgd_full_tier_phases[@]}")"
      _bgd_phase_list="${_bgd_phase_list%, }"
    fi

    echo "## Batch Gate Deferral"
    echo ""
    echo "This task is one of several \`implement\`-phase dispatches inside one multi-task"
    echo "/orchestrate batch invocation."
    if [ -n "$_bgd_phase_list" ]; then
      if [ "${#_bgd_full_tier_phases[@]}" -eq 1 ]; then
        _bgd_tier_subj="Phase ${_bgd_phase_list} of the plan declares"
      else
        _bgd_tier_subj="Phases ${_bgd_phase_list} of the plan declare"
      fi
      echo "${_bgd_tier_subj} \`**Verification Tier**: full\` — that field is NOT edited by"
      echo "this directive and stays exactly as written in the plan file."
      echo ""
      echo "This directive constrains each of those phases of the plan named under \`## Plan\`"
      echo "below — read the plan now, before reaching that plan body, so the constraint is"
      echo "already in hand when each such phase's own verification step runs."
    else
      echo "Every phase of the plan that declares \`**Verification Tier**: full\` — that field is"
      echo "NOT edited by this directive and stays exactly as written in the plan file."
      echo ""
      echo "This directive constrains every such phase of the plan named under \`## Plan\` below"
      echo "— read the plan now, before reaching that plan body, so the constraint is already in"
      echo "hand when each such phase's own verification step runs."
    fi
    echo ""
    if [ -n "$resolved_verify_touched" ] || [ -n "$resolved_verify_deploy" ]; then
      echo "THIS dispatch discharges that phase against a SCOPED tier instead of independently"
      echo "running the complete gate set: run the narrowing invocation that actually covers the"
      echo "files this phase touched in THIS repository —"
      if [ -n "$resolved_verify_touched" ]; then
        echo "\`bash ${resolved_verify_touched} --task-dir \"${TASK_DIR_ABS}\" <PATH...>\`,"
        echo "appending THIS PHASE'S OWN touched paths as explicit arguments and passing"
        echo "\`--task-dir\` so an OWED classification's durable record is written to this task's"
        echo "own \`records/full-sweep-owed.jsonl\` rather than falling back to an unset task"
        echo "directory — \`verify-touched.sh\` documents explicit \`PATH...\`"
        echo "arguments as overriding its own default derivation entirely, which is what makes"
        echo "this the narrowing form. Never invoke it with NO arguments under a multi-task"
        echo "batch: its undeclared default derivation is the union of the working tree plus"
        echo "everything committed since its own determined base, which on one shared tree is"
        echo "every sibling's edits too, not this phase's — that default-derivation union is"
        echo "exactly what produces an unrelated, branch-wide widened suite count. \"Narrow\""
        echo "means this one command, scoped to this phase's own paths, never a hand-assembled"
        echo "\`run-all.sh --only SUITE[,SUITE...]\` invocation"
      fi
      if [ -n "$resolved_verify_touched" ] && [ -n "$resolved_verify_deploy" ]; then
        echo "or"
      fi
      if [ -n "$resolved_verify_deploy" ]; then
        echo "\`bash ${resolved_verify_deploy} --only-gate N[,M...] --skip-unchanged\`"
      fi
      echo "— and record in this phase's own verification notes that the full"
      echo "set was deferred to the batch stage rather than independently run."
      echo ""
      if [ -n "$resolved_verify_deploy" ]; then
        echo "CHEAP PROBE: \`--skip-unchanged\` on the \`--only-gate\` form above returns"
        echo "\`[SKIP-CACHED]\` immediately for every gate whose declared input corpus this"
        echo "dispatch did not touch, making a repeat or exploratory re-check of an already green"
        echo "scoped tier cost seconds instead of a battery. This applies to every repeat check"
        echo "inside this dispatch, not only the first."
        echo ""
      fi
      echo "NO ADDITIONAL FULL SWEEP: running the complete gate set anyway — unflagged, or a"
      echo "second time — is the specific waste this directive exists to prevent. Under a"
      echo "multi-task batch, each such sweep queues single-file behind Gate 8's"
      echo "\`specs/.gate-lock\` mutex and stalls every sibling dispatch. The only sanctioned full"
      echo "sweep is the UNMAPPABLE CRITERION carve-out below, which requires naming the specific"
      echo "unreachable criterion in the phase's own verification notes."
      echo ""
      echo "UNMAPPABLE CRITERION: if the phase's own declared verification criterion names a"
      echo "repository-specific check that neither narrowing invocation above can express —"
      echo "\`verify-touched.sh\`'s own OWED-NOT-PAID fallback already covers an unmapped touched"
      echo "path, so this is now vanishingly rare on the suite side; it remains real on the gate"
      echo "side (no matching gate number for --only-gate) — run that named check directly"
      echo "instead — scoped to this phase's own touched files where the check itself supports"
      echo "scoping — and record THAT as the scoped discharge. An"
      echo "unmappable criterion is never waived, dropped, or treated as satisfied by a"
      echo "narrowing that does not actually reach it. If that named check cannot itself be"
      echo "scoped and so runs unscoped, run it DETACHED with a bounded \`kill -0\` wait per"
      echo "\`context/patterns/bounded-build-waiter.md\` rather than as a bare foreground call"
      echo "this dispatch's own tool-call ceiling can abandon mid-run."
      if [ "${#_bgd_project_gates_lines[@]}" -gt 0 ]; then
        echo ""
        echo "DECLARED PROJECT GATE(S): this repository's own \`.claude-extensions.json\`"
        echo "declares the following \`verification_scope.project_gates\` as ADDITIONAL scoped"
        echo "narrowing forms, resolved from the repository's own declaration rather than"
        echo "hardcoded into this agent system. Each is named with its own \`input_corpus\` so a"
        echo "reader can tell for itself whether it reaches what this phase touched; running one"
        echo "and recording the result is the scoped discharge for the paths it covers, exactly"
        echo "as for the two forms above."
        for _bgd_pg_line in "${_bgd_project_gates_lines[@]}"; do
          _bgd_pg_name="$(printf '%s' "$_bgd_pg_line" | jq -r '.name // ""' 2>/dev/null)"
          _bgd_pg_cmd="$(printf '%s' "$_bgd_pg_line" | jq -r '.command // ""' 2>/dev/null)"
          _bgd_pg_corpus="$(printf '%s' "$_bgd_pg_line" | jq -r '(.input_corpus // []) | join(", ")' 2>/dev/null)"
          _bgd_pg_accepts="$(printf '%s' "$_bgd_pg_line" | jq -r '.accepts_paths // false' 2>/dev/null)"
          echo ""
          echo "- \`${_bgd_pg_name}\`: \`${_bgd_pg_cmd}\` — covers: ${_bgd_pg_corpus}"
          if [ "$_bgd_pg_accepts" = "true" ]; then
            echo "  Accepts explicit path arguments: append this phase's own touched paths, the"
            echo "  same way as \`verify-touched.sh\` above."
          else
            echo "  Does not accept path arguments: run it DETACHED with a bounded \`kill -0\`"
            echo "  wait per \`context/patterns/bounded-build-waiter.md\` — scoped-now trades a"
            echo "  full invocation for immediacy, so this choice is stated explicitly rather"
            echo "  than taken silently."
          fi
        done
      fi
      echo ""
      echo "NO APPLICABLE NARROWING FORM: if a path this phase touched is reached by none of the"
      echo "forms above — including any declared project gate's own \`input_corpus\` — that is a"
      echo "DIFFERENT condition from UNMAPPABLE CRITERION above (a criterion no form can express;"
      echo "this is a touched path no form reaches), and it is never waived, dropped, or treated"
      echo "as satisfied by a narrowing that does not actually reach it."
      echo "\`verify-touched.sh\`'s own OWED-NOT-PAID classification already covers this case: the"
      echo "path is recorded as owed rather than met with silence. A direct \`verify-touched.sh\`"
      echo "invocation reaching zero real coverage (no resolved suite, no NO-SUITE-BY-CLASS lint,"
      echo "no project gate, with at least one owed path) refuses with a"
      echo "non-zero exit and a \`FINDING\`-prefixed verdict rather than printing a pass — read that"
      echo "exit as the expected signal for this exact condition, never as a suite failure. The"
      echo "owed record itself is still picked up by the once-per-invocation close —"
      if [ -n "$_bgd_closing_gate" ]; then
        echo "the declared \`verification_scope.closing_gate\` command (\`${_bgd_closing_gate}\`)"
      else
        echo "\`verify-deploy.sh\` (no \`closing_gate\` declared in this repository)"
      fi
      echo "— run exactly once for the whole batch. The recorded scoped discharge in this case:"
      echo "name which form(s) ran, over which paths, and state explicitly that the touched path"
      echo "outside all of them is deferred to that once-per-batch close, never forgiven."
    else
      # DEGRADATION: neither candidate exists at ${SKILL_REPO_ROOT} (no deployed .claude/
      # mirror and no agent-system/ source-store tree). Naming a path that cannot resolve
      # would be unfollowable, so this directive degrades to the dispatch's own sanctioned
      # alternative -- state the full gate set as such -- rather than printing a dead path.
      echo "THIS dispatch cannot resolve either narrowing invocation in this repository: neither"
      echo "a deployed \`.claude/scripts/...\` mirror nor an agent-system source-store tree was"
      echo "found under ${SKILL_REPO_ROOT}. Discharge this phase's declared"
      echo "\`full\` verification tier against the COMPLETE gate set instead, stating that choice as"
      echo "such in this phase's own verification notes — never silently narrowed to an invocation"
      echo "that cannot exist here. Run that complete gate set DETACHED with a bounded"
      echo "\`kill -0\` wait per \`context/patterns/bounded-build-waiter.md\`, never as a bare"
      echo "foreground call this dispatch's own tool-call ceiling can abandon mid-run."
    fi
    echo ""
    echo "The complete gate set still runs — exactly once, for the whole batch, at the end of"
    echo "this invocation — and its result is attributed back to this task by its own"
    echo "\`modified_files\`. The full gate is deferred here, never forgiven: see"
    echo "\`context/formats/plan-format.md\`'s \"Batch-aware deferral\" subsection and"
    echo "\`context/contracts/phase-closure.md\`'s no-promotion-without-evidence carve-out."
    echo ""
  fi
  echo "## Artifact Round"
  echo ""
  echo "- artifact_number: ${ARTIFACT_NUMBER}"
  echo "- artifact_padded: ${ARTIFACT_PADDED}"
  echo "- output_dir: ${TASK_DIR}/${artifact_dir}"
  echo ""
  if [ "$phase" = "plan" ]; then
    echo "## Research Artifact"
    echo ""
    echo "- research_artifact: ${research_artifact}"
    echo ""
    if [ -n "$existing_plan_path" ]; then
      echo "## Prior Plan"
      echo ""
      echo "- existing_plan_path: ${existing_plan_path}"
      echo "- revision_reason: forced --plan round"
      echo ""
    fi
    if [ -n "$probe_answer_flag" ]; then
      echo "## Probe Answer"
      echo ""
      echo "A previously accepted \`probe\` route verdict asked a single bounded question before"
      echo "this plan round could proceed. The answer below came back from that aux dispatch;"
      echo "treat it as settled input to this plan, not as something to re-research from scratch."
      echo ""
      echo "${probe_answer_flag}"
      echo ""
    fi
  fi
  if [ "$phase" = "implement" ] && [ "$spec_from_report_flag" = "true" ]; then
    # "## Spec (No Plan)" in place of "## Plan" -- an accepted implement_direct route verdict.
    # STATIC PROSE interpolating only the resolved report path, never a per-cycle-varying value
    # (no extension to cycle_plan_dispatch_hash()'s strip pattern is needed for this section).
    echo "## Spec (No Plan)"
    echo ""
    echo "- spec_report_path: ${spec_report_path}"
    echo ""
    echo "This dispatch carries NO plan artifact -- a route verdict accepted \`implement_direct\`"
    echo "for this task. The research report named above is the work list: its Recommendations"
    echo "section is what this implementation implements. The ordinary commit-per-green-sub-step"
    echo "mandate still applies exactly as it would under a plan. The implementer still owes a"
    echo "summary artifact at close. The \`full\` verification obligation this task owes is"
    echo "deferred to the orchestration close under /orchestrate, exactly as a plan-driven"
    echo "implement dispatch's own final phase would defer it."
    echo ""
    if [ -n "$deploy_ordering_instruction" ]; then
      echo "$deploy_ordering_instruction"
      echo ""
    fi
  elif [ "$phase" = "implement" ] && [ "$spec_from_description_flag" = "true" ]; then
    # "## Spec (No Plan — Description)" in place of "## Plan" -- an accepted CREATION-TIME
    # implement_direct route verdict. STATIC PROSE interpolating only the resolved description
    # text, never a per-cycle-varying value (no extension to cycle_plan_dispatch_hash()'s strip
    # pattern is needed for this section), mirroring the "## Spec (No Plan)" block above.
    echo "## Spec (No Plan — Description)"
    echo ""
    echo "${spec_description}"
    echo ""
    echo "This dispatch carries NO plan artifact and NO research report -- a route verdict"
    echo "accepted a CREATION-TIME \`implement_direct\` verdict for this task, before any research"
    echo "round ever ran. The task description above is the work list. NO RESEARCH ROUND"
    echo "VALIDATED ANY CLAIM THIS DESCRIPTION MAKES ABOUT CURRENT CODE -- the implementer owes"
    echo "premise re-validation against live state before acting on any such claim, per the"
    echo "Carried-Figure Discipline machinery that already exists for exactly this (see"
    echo "\`context/formats/report-format.md\`'s \"## Carried-Figure Discipline\" section). This is"
    echo "Decision 6's counterweight to a wrong creation-time estimate skipping research on"
    echo "something that needed it -- it is not optional framing. The ordinary"
    echo "commit-per-green-sub-step mandate still applies exactly as it would under a plan. The"
    echo "implementer still owes a summary artifact at close. The \`full\` verification obligation"
    echo "this task owes is deferred to the orchestration close under /orchestrate, exactly as a"
    echo "plan-driven implement dispatch's own final phase would defer it."
    echo ""
    if [ -n "$deploy_ordering_instruction" ]; then
      echo "$deploy_ordering_instruction"
      echo ""
    fi
  elif [ "$phase" = "implement" ]; then
    echo "## Plan"
    echo ""
    echo "- plan_path: ${plan_path}"
    # STATIC CONTENT ONLY below (revision_sentinel path + fixed pointer prose) -- never a value
    # derived from the plan file's content, modification time, size, or hash. See the
    # FORWARD-POINTER comment near this file's own "## Issue Log" block (further down this
    # function) and
    # orchestrate-cycle-plan.sh's cycle_plan_dispatch_hash(): that normalizer strips exactly three
    # known per-cycle-varying lines before hashing a composed dispatch file so the IDENTICAL
    # DISPATCH HALT can fire, and a new varying line added here without extending that strip
    # pattern in the SAME change would silently render the halt inert again, exactly as happened
    # once before (scripts/tests/test-orchestrate-cycle-plan.sh's "Group 27 Case F"). The reading
    # agent's own first read is the correct freshness baseline, not dispatch-build time, so this
    # line is a fixed interpolation of ${TASK_DIR_ABS} and nothing else varies it across cycles.
    echo "- revision_sentinel: ${TASK_DIR_ABS}/.plan-revised.json"
    echo ""
    echo "Before writing the first edit of a phase, re-read that phase's own section of this plan"
    echo "and check the sentinel above for a relevant hit (scope: that phase's section only, once"
    echo "per phase, never the full plan). See context/patterns/plan-revision-notification.md for"
    echo "the freshness rule and the full contract."
    echo ""
    if [ -n "$deploy_ordering_instruction" ]; then
      echo "$deploy_ordering_instruction"
      echo ""
    fi
  fi
  if [ "$phase" = "implement" ]; then
    # Continuation + (hard mode) Phase Mission are shared by both the "## Spec (No Plan)" and
    # "## Plan" branches above -- neither is plan-specific.
    echo "## Continuation"
    echo ""
    echo '```json'
    echo "${continuation}"
    echo '```'
    echo ""
    if [ -n "$phase_number" ]; then
      # Hard mode's per-phase dispatch (H1) — ported from single-task Stage 4's
      # build_hard_mode_phase_mission(). Deliberately does NOT restate anti-analysis, wrap-up,
      # recovery, phase-closure, or pre-edit-gate -- hard_contracts_block (below) already injects
      # all of those as <hard-mode-contracts> entries; this section carries only the genuinely
      # per-cycle residue (which phase, and the running phase count).
      echo "## Phase Mission"
      echo ""
      echo "HARD MODE DISPATCH — PHASE MISSION:"
      echo ""
      echo "1. Mission: Implement phase ${phase_number} only. Do not continue past this phase."
      echo "2. Settled Design Preamble: State the decided design before first tool call."
      echo ""
      echo "PHASES COMPLETED: ${phases_completed_for_mission} of ${phases_total_for_mission}"
      echo ""
    fi
  fi
  echo "## Handoff"
  echo ""
  echo "- handoff_path: ${handoff_path_abs}"
  echo "- task_dir: ${TASK_DIR_ABS}"
  echo ""
  # This "## Issue Log" section is the chosen upstream-contribution carrier for
  # context/contracts/conclusion-stage.md's three-channel derivation (research, plan, implement,
  # and aux dispatches alike) BECAUSE this one generated-dispatch-file section already reaches
  # every dispatch kind unconditionally -- no new per-kind injection point was needed. See
  # context/contracts/conclusion-stage.md's "The Evidence Base" section and
  # context/contracts/phase-closure.md's "Record issues and wins during the phase" section (the
  # MUST this wording below implements).
  echo "## Issue Log"
  echo ""
  echo "MUST: record issues and wins AS THEY ARISE during this phase, not reconstructed at the"
  echo "end — a deviation from plan, a blocker, a workaround, a gate collision, or an unusually"
  echo "smooth or time-saving result. This applies to every dispatch kind (research, plan,"
  echo "implement, aux) — a dispatch with genuinely nothing to record attests that explicitly"
  echo "in its own handoff or summary prose rather than silently recording nothing. Call,"
  echo "non-fatally:"
  echo ""
  # FORWARD-POINTER: the `[--dispatch-seq ${dispatch_seq}]` placeholder on the next line is
  # per-cycle-varying content, same as this file's own Identity-block `dispatch_seq`/
  # `dispatch_start_ts` lines above. orchestrate-cycle-plan.sh's cycle_plan_dispatch_hash()
  # strips all per-cycle-varying lines before hashing a composed dispatch file, so two
  # genuinely identical dispatches hash equal and the IDENTICAL DISPATCH HALT can fire. This
  # line was added here on 2026-10-03 (commit 21f282089) WITHOUT updating that strip pattern,
  # which left the halt silently inert until repaired — see
  # scripts/tests/test-orchestrate-cycle-plan.sh's "Group 27 Case F" for the regression
  # fixture. Any future addition of new per-cycle-varying interpolation anywhere in this
  # composed dispatch body MUST extend cycle_plan_dispatch_hash()'s strip pattern in the SAME
  # change, or the halt goes inert again exactly as it did here.
  echo "  bash .claude/scripts/issue-record.sh --task-dir \"${TASK_DIR_ABS}\" \\"
  echo "    --kind issue|win --class \"...\" --severity blocking|costly|minor|none \\"
  echo "    --what-happened \"...\" [--phase ${phase}] [--dispatch-seq ${dispatch_seq}] \\"
  echo "    [other optional fields] \\"
  echo "    >/dev/null 2>&1 || echo \"Note: issue recording failed (non-fatal)\" >&2"
  echo ""
  echo "If that fallback note fires, check the task's own issues.jsonl for a self-recorded refusal entry naming the mistyped flag (tags.issue_record_refusal) before assuming nothing was attempted, then re-run with corrected flags."
  echo ""
  echo "\`kind: win\` entries are recorded on equal footing with \`kind: issue\` — positive signal"
  echo "(something that worked well, saved time) has a home here too. A recording failure must"
  echo "never fail this dispatch. This log is CAPTURE ONLY: nothing here is surfaced mid-run or"
  echo "acted on. For the full field schema, the severity scale, and the 18-class seed enum, see"
  echo "\`context/formats/issue-log.md\`."
  echo ""
  if [ -n "$territory" ]; then
    echo "## Territory"
    echo ""
    echo '```json'
    echo "${territory}"
    echo '```'
    echo ""
    # Base-mode / non-implement-hard-mode contract pointer (the task that carries
    # concurrent-sibling territory into base-mode dispatch briefs): the ONLY case where the
    # territory contract is already pulled in elsewhere is hard_mode=true AND phase=implement --
    # the sole combination where hard_contracts_block's core_contracts list below conditionally
    # appends territory.md (see the `[ -n "$territory" ] && core_contracts+=(territory.md)` line
    # in the implement branch below). Every other case that reaches this block (base mode in any
    # phase, or hard mode's research/plan phases) never sees <hard-mode-contracts> at all, so
    # without this pointer a base-mode agent would receive the "## Territory" JSON with no
    # instruction to read the contract governing it. This is a separate branch, never a reuse of
    # core_contracts/<hard-mode-contracts> -- base mode must not be routed through hard mode's
    # contract machinery just to receive this one pointer line.
    if ! { [ "$hard_mode" = "true" ] && [ "$phase" = "implement" ]; }; then
      echo "Read context/contracts/territory.md (Cross-Task Territory section) before editing any file."
      echo ""
    fi
  fi
  if [ -n "$memory_context" ]; then
    echo "$memory_context"
    echo ""
  fi
  if [ -n "$sapience_notes_instruction" ]; then
    echo "$sapience_notes_instruction"
    echo ""
  fi
  if [ -n "$lit_context" ]; then
    echo "$lit_context"
    echo ""
  fi
  if [ -n "$effort_note" ]; then
    echo "$effort_note"
    echo ""
  fi
  if [ -n "$hard_contracts_block" ]; then
    echo "$hard_contracts_block"
    echo ""
  fi
  if [ -n "$deploy_freshness_context" ]; then
    echo "$deploy_freshness_context"
    echo ""
  fi
  if [ -n "$lean_readiness_context" ]; then
    echo "$lean_readiness_context"
    echo ""
  fi
  if [ -n "$solver_cloud_context" ]; then
    echo "$solver_cloud_context"
    echo ""
  fi
  if [ -n "$prior_decisions_block" ]; then
    echo "## Prior Decisions"
    echo ""
    echo "Answers relayed from a prior cycle's batched \`AskUserQuestion\` call (see"
    if [ "$any_superseded" = "true" ]; then
      echo "\`specs/${PADDED_NUM}_${PROJECT_NAME}/.decisions.json\`). Treat an **unmarked** answer as"
      echo "settled — do not re-ask a question already answered here. One or more answers below are"
      echo "marked POTENTIALLY SUPERSEDED because the task description has changed since they were"
      echo "recorded, so the current \`## Description\` governs on conflict — see"
      echo "\`docs/architecture/orchestrate-state-machine.md\`'s \"Prior Decisions vs. Current"
      echo "Description: Precedence\" section."
    else
      echo "\`specs/${PADDED_NUM}_${PROJECT_NAME}/.decisions.json\`). Treat these as settled — do not"
      echo "re-ask a question already answered here."
    fi
    echo ""
    echo "$prior_decisions_block"
    if [ "$any_obligation" = "true" ]; then
      echo ""
      echo "One or more answers above name an \`Obligation\` — the specific thing that recorded"
      echo "route is claimed to discharge. Before beginning phase work, verify the route actually"
      echo "discharges its named obligation against this phase's own artifacts. If it does, proceed"
      echo "normally. If it does not, do NOT re-ask the original question above — instead return a"
      echo "NEW, specific blocking \`user_decision\` naming the second obstruction this route leaves"
      echo "unaddressed."
    fi
    echo ""
  fi
  if [ -n "$premise_revalidation_block" ]; then
    echo "## Premise Re-Validation"
    echo ""
    echo "A prior dispatch's artifact already exists in this task directory:"
    for _prior_f in "${prior_artifact_list[@]}"; do
      echo "- ${_prior_f#"${SKILL_REPO_ROOT}/"}"
    done
    echo ""
    echo "The \`## Description\` above contains the following line(s) matching one of the"
    echo "Carried-Figure Discipline's six trigger-class shapes (a numeric count/measurement, a"
    echo "command-output characterization, a file/line citation, a pass/fail/exit-status/"
    echo "gate-outcome claim, an \"N of M\" ratio, or a hard always/never/cannot/is-required"
    echo "claim). This is lexical extraction only — it does not judge whether any line below is"
    echo "still accurate. Before acting on it, check each one against the prior artifact(s)"
    echo "listed above and against live state, and state the result explicitly even when it"
    echo "only confirms the description unchanged — see report-format.md's \"## Carried-Figure"
    echo "Discipline\" section, \"The premise a dispatch acts on\" subsection, for the full"
    echo "obligation."
    echo ""
    echo "$premise_revalidation_block"
    echo ""
  fi
  if [ -n "$pending_gate_finding" ]; then
    echo "## Outstanding Gate Finding"
    echo ""
    echo "This task was previously withheld from reconcile by the Inter-Cycle Redeploy"
    echo "Checkpoint's self-attribution screen: a verify-deploy finding that predates this"
    echo "redeploy was positively attributed to this task's own modified_files. That finding is"
    echo "named below verbatim. It must be closed before completion will be allowed -- do not"
    echo "report completion while it remains open, and do not simply re-report prior work as"
    echo "done without addressing it."
    echo ""
    echo '```'
    echo "$pending_gate_finding"
    echo '```'
    echo ""
  fi
  if [ -n "$dirty_warning" ] && [ "$dirty_warning" != "null" ]; then
    echo "## Dirty Tree Warning"
    echo ""
    batch_admission_dirty_warning_render "$dirty_warning" dispatch
    echo ""
  fi
  echo "## Wait Discipline"
  echo ""
  echo "Read context/patterns/external-process-wait.md before waiting on any long-running external"
  echo "or remote process (e.g. a CI run) — bounded polling only; never an unbounded watch, no-op"
  echo "filler calls, or a Monitor/background wait that wakes you on every unchanged poll."
  echo ""
  echo "For a detached local command instead (a build, gate, or test run you backgrounded), read"
  echo "context/patterns/bounded-build-waiter.md: a hard timeout, writer liveness via \`kill -0\`"
  echo "on the captured PID, never \`ps | grep\` or \`pgrep -f\`, and one waiter per log."
  echo ""
  echo "## User-Decision Contract"
  echo ""
  echo "See \`context/standards/user-decision-contract.md\` for the full contract — when to set"
  echo "\`user_decision\` on \`.return-meta.json\`, the blocking/non-blocking distinction, and how"
  echo "postflight relays it. Set it only when a choice genuinely requires the user's judgment"
  echo "(a preference the artifacts cannot infer, an external cost or risk the user must accept,"
  echo "or an ambiguity research cannot resolve) — never as a routine field."
} > "$dispatch_file"

jq -n -c --arg dispatch_file "$dispatch_file" --arg model "$model" \
  '{dispatch_file: $dispatch_file, model: $model}'
