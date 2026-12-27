#!/usr/bin/env bash
# orchestrate-build-aux-dispatch.sh — Per-aux-dispatch context file builder for the batch
# /orchestrate engine (originating plan's Decision 2, item 4 AUXILIARY DISPATCHES).
#
# Purpose: single-task Stage 5a (Drift Inspection), Stage 5b's H5 three-strikes divergence-audit
# dispatch, and Stage 6 (Blocker Escalation)'s research-fork/plan-revision steps each used to
# author their own inline Agent-tool prompt. This script is their batch-engine replacement for
# SIX fixed-agent, non-task-type-routed dispatch kinds (originally four; `probe` and
# `scribe-pass` were added later -- see each kind's own arm below): writes
# `specs/{NNN}_{slug}/.dispatch/{seq}-aux-{kind}.md` carrying the kind's prompt content and the
# same "read your dispatch file first" pointer convention orchestrate-build-dispatch.sh uses, and
# prints `{dispatch_file, agent, model}` so the caller (orchestrate-cycle-plan.sh) can build an
# `aux_dispatch[]` row without knowing any prompt text itself.
#
# Deliberately NEVER calls orchestrate-build-dispatch.sh, sapience-retrieve.sh,
# literature-lit-flag-resolve.sh/literature-briefing-invoke.sh, or command-route-agent.sh — an aux
# dispatch's agent is fixed by KIND, chosen by the emitting logic below, never task-type-resolved
# (Decision 2's own MUST NOT). `model` is read from the resolved agent's OWN frontmatter `model:`
# field (searched across every `agent-system/extensions/*/agents/<agent>.md`), never from
# `--model`/effort routing — empty (not the literal string "null") when the agent file is absent
# (e.g. "fork", a harness built-in with no agent file in this repo) or declares no `model:` line.
#
# Fixed agent per kind (never task-type-routed):
#   drift-inspection  -> fork
#   blocker-research  -> fork
#   plan-revision     -> reviser-agent
#   divergence-audit  -> the task's OWN research agent, passed in verbatim via --research-agent
#                        (the caller's own already-resolved mt_json.research_agents[t], or its
#                        "general-research-agent" default — never re-resolved here)
#   probe             -> fork (same single-question, carrier-file shape as drift-inspection and
#                        blocker-research)
#   scribe-pass       -> scribe-agent (fixed; the one per-task postflight documentation pass)
#
# Usage:
#   orchestrate-build-aux-dispatch.sh <task_number> <kind> --session SID --seq N
#     [--dispatch-start-ts TS]
#     # drift-inspection:
#     --plan-path PATH
#     # blocker-research:
#     --blocker-desc "..."
#     # plan-revision (exactly one reason):
#     --revision-reason blocker --blocker-desc "..." --findings-summary "..." --plan-path PATH
#     --revision-reason drift --drift-pct N --drift-summary "..." --plan-path PATH
#     # divergence-audit:
#     --target "..." --verbatim-goal "..." --research-agent NAME
#     # probe (required):
#     --probe-question "..."
#     # scribe-pass (required):
#     --due-layers "ext1:layer1,ext2:layer2,..."
#
# Output: a single line of compact JSON on stdout:
#   {"dispatch_file": "<absolute path>", "agent": "<fixed agent name>", "model": "<model|>"}
# `model` is empty (never the string "null") when the resolved agent declares none.
#
# Exit codes:
#   0 - dispatch file written successfully; JSON printed on stdout
#   1 - task not found in state.json, or task is in a terminal state (propagated from
#       skill_validate_input)
#   2 - usage error (missing/invalid arguments, unrecognized kind)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# EXT_ROOT candidates are resolved further below (after skill-base.sh is sourced, so
# lib/common.sh's common_test_repo_root/common_test_ext_root helpers are available), not here --
# see the "Model resolution" section.

usage() {
  cat <<'USAGE'
Usage: orchestrate-build-aux-dispatch.sh <task_number> <kind> --session SID --seq N
         [--dispatch-start-ts TS] [--plan-path PATH] [--blocker-desc "..."]
         [--revision-reason blocker|drift] [--findings-summary "..."]
         [--drift-pct N] [--drift-summary "..."] [--target "..."] [--verbatim-goal "..."]
         [--research-agent NAME] [--probe-question "..."] [--due-layers "..."]

<kind> is one of: drift-inspection | blocker-research | plan-revision | divergence-audit | probe | scribe-pass
USAGE
}

if [ "$#" -lt 2 ]; then
  usage >&2
  exit 2
fi

task_number="$1"; shift
kind="$1"; shift

case "$kind" in
  drift-inspection|blocker-research|plan-revision|divergence-audit|probe|scribe-pass) ;;
  *)
    echo "ERROR: orchestrate-build-aux-dispatch.sh: kind must be drift-inspection|blocker-research|plan-revision|divergence-audit|probe|scribe-pass, got '$kind'" >&2
    usage >&2
    exit 2
    ;;
esac

session_id=""
dispatch_seq=""
dispatch_start_ts=""
plan_path=""
blocker_desc=""
revision_reason=""
findings_summary=""
drift_pct=""
drift_summary=""
target=""
verbatim_goal=""
research_agent=""
probe_question=""
due_layers=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --seq) dispatch_seq="${2:-}"; shift 2 ;;
    --dispatch-start-ts) dispatch_start_ts="${2:-}"; shift 2 ;;
    --plan-path) plan_path="${2:-}"; shift 2 ;;
    --blocker-desc) blocker_desc="${2:-}"; shift 2 ;;
    --revision-reason) revision_reason="${2:-}"; shift 2 ;;
    --findings-summary) findings_summary="${2:-}"; shift 2 ;;
    --drift-pct) drift_pct="${2:-}"; shift 2 ;;
    --drift-summary) drift_summary="${2:-}"; shift 2 ;;
    --target) target="${2:-}"; shift 2 ;;
    --verbatim-goal) verbatim_goal="${2:-}"; shift 2 ;;
    --research-agent) research_agent="${2:-}"; shift 2 ;;
    --probe-question) probe_question="${2:-}"; shift 2 ;;
    --due-layers) due_layers="${2:-}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *)
      echo "ERROR: orchestrate-build-aux-dispatch.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ "$kind" = "probe" ] && [ -z "$probe_question" ]; then
  echo "ERROR: orchestrate-build-aux-dispatch.sh: kind=probe requires --probe-question" >&2
  usage >&2
  exit 2
fi

if [ "$kind" = "scribe-pass" ] && [ -z "$due_layers" ]; then
  echo "ERROR: orchestrate-build-aux-dispatch.sh: kind=scribe-pass requires --due-layers" >&2
  usage >&2
  exit 2
fi

if [ -z "$session_id" ] || [ -z "$dispatch_seq" ]; then
  echo "ERROR: orchestrate-build-aux-dispatch.sh: --session and --seq are required" >&2
  usage >&2
  exit 2
fi

if ! [[ "$task_number" =~ ^[0-9]+$ ]]; then
  echo "ERROR: orchestrate-build-aux-dispatch.sh: task_number must be numeric, got '$task_number'" >&2
  exit 2
fi

if [ "$kind" = "plan-revision" ]; then
  case "$revision_reason" in
    blocker|drift) ;;
    *)
      echo "ERROR: orchestrate-build-aux-dispatch.sh: kind=plan-revision requires --revision-reason blocker|drift, got '$revision_reason'" >&2
      exit 2
      ;;
  esac
fi

# ─── Task identity: skill-base.sh's skill_validate_input is the single source, mirroring
# orchestrate-build-dispatch.sh's own precedent exactly ────────────────────────────────────────
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/skill-base.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
cd "$SKILL_REPO_ROOT"

skill_validate_input "$task_number"
description="$DESCRIPTION"

# ─── Fixed agent per kind (never task-type-routed — Decision 2's own MUST NOT) ──────────────────
case "$kind" in
  drift-inspection|blocker-research|probe) agent="fork" ;;
  plan-revision) agent="reviser-agent" ;;
  divergence-audit) agent="${research_agent:-general-research-agent}" ;;
  scribe-pass) agent="scribe-agent" ;;
esac

# ─── Model resolution: the resolved agent's OWN frontmatter `model:` line, never --model/effort
# routing. "fork" is a harness built-in with no agent file anywhere in this repo, so it correctly
# falls through to empty (never the literal string "null"). ────────────────────────────────────
#
# EXT_ROOT is an ordered candidate list, not a single value, because this script's own location
# is invocation-path dependent: `$SCRIPT_DIR/../..` resolves to the real agent-system/extensions/
# only when $SCRIPT_DIR is the source-store tree (.../core/scripts); from a deployed location
# (.claude/scripts) it resolves to the repo root instead, and `*` never matches a leading dot, so
# the glob below would silently match nothing there. Candidate 1 (source-store layout) stays
# FIRST and unchanged so the cases already driven by it keep the identical resolution path;
# candidates 2 and 3 are additive fallbacks, never consulted when candidate 1 already matches.
EXT_ROOT_CANDIDATES=(
  "$SCRIPT_DIR/../.."
)
_aux_dispatch_ext_root="$(common_test_ext_root "$(common_test_repo_root "$SCRIPT_DIR")" 2>/dev/null || true)"
if [ -n "$_aux_dispatch_ext_root" ]; then
  EXT_ROOT_CANDIDATES+=("$_aux_dispatch_ext_root")
fi
unset _aux_dispatch_ext_root
EXT_ROOT_DEPLOYED_AGENTS_DIR="$SCRIPT_DIR/../agents"

model=""
agent_file=""
for ext_root_candidate in "${EXT_ROOT_CANDIDATES[@]}"; do
  for candidate in "$ext_root_candidate"/*/agents/"${agent}.md"; do
    if [ -f "$candidate" ]; then
      agent_file="$candidate"
      break 2
    fi
  done
done
if [ -z "$agent_file" ] && [ -f "$EXT_ROOT_DEPLOYED_AGENTS_DIR/${agent}.md" ]; then
  # Candidate 3: the deployed sibling agents/ tree directly -- a non-globbed form, since the
  # deployed layout has no per-extension subdirectory level to glob over. Needs no source store
  # to be reachable at all.
  agent_file="$EXT_ROOT_DEPLOYED_AGENTS_DIR/${agent}.md"
fi
if [ -n "$agent_file" ]; then
  model=$(grep -m1 -E '^model:[[:space:]]*' "$agent_file" 2>/dev/null | sed -E 's/^model:[[:space:]]*//; s/[[:space:]]+$//') || model=""
fi

# ─── Build the kind-specific prompt, ported verbatim from single-task Stage 5a/5b/6's own prose
# (see skill-orchestrate/SKILL.md), with ONE deliberate departure per Decision 2: blocker-research
# instructs the fork to WRITE ${TASK_DIR}/.blocker-research.json rather than relying on the fork's
# own returned text (single-task Stage 6 Step 3's channel), since the thin lead here never reads
# prose — it only reads a JSON file back, mirroring Stage 5a's own .drift-inspection.json
# convention. ─────────────────────────────────────────────────────────────────────────────────
prompt=""
case "$kind" in
  drift-inspection)
    prompt="Read the plan file at '${plan_path}'. Count: (1) total checklist items matching '- [ ]' or '- [x]', (2) completed items matching '- [x]', (3) deviation annotations matching '*(deviation:'. Calculate drift_pct as: deviation_count / max(total_items, 1). Write compact JSON to '${TASK_DIR_ABS}/.drift-inspection.json' with fields: drift_pct (float), deviation_count (int), total_items (int), completed_items (int), summary (string, one sentence). Return a brief summary of findings."
    ;;
  blocker-research)
    # Insistence clause, in spirit (not verbatim) of the plan-revision prompt's own unconditional
    # clause below: the chain's follow-on plan-revision hop reads only this carrier file, never
    # this fork's own returned text, so a response that describes findings without writing the
    # file leaves nothing for a later cycle to act on and the obligation is retried rather than
    # dropped (confirm-then-clear).
    prompt="Research this specific blocker for task ${task_number}: ${blocker_desc}. Find the root cause and a concrete solution path. Write compact JSON to '${TASK_DIR_ABS}/.blocker-research.json' with fields: summary (string), root_cause (string), solution_path (string). Write this file every time, unconditionally, regardless of what you also report in your own returned text — it is the ONLY carrier the chain reads, and a response that describes findings without writing it leaves nothing for a later cycle to act on. Note for the plan-revision hop that consumes this: the file is read ONCE, by the next cycle's orchestrate-cycle-plan.sh, which inlines its summary into that hop's own dispatch prompt and then DELETES it. The plan-revision agent therefore finds no .blocker-research.json on disk and must not read the absence as a broken chain — its dispatch prompt already carries the findings."
    ;;
  plan-revision)
    if [ "$revision_reason" = "blocker" ]; then
      prompt="Revise the implementation plan for task ${task_number} to address this blocker: ${blocker_desc}. Research findings: ${findings_summary}"
    else
      prompt="Revise the implementation plan for task ${task_number} to address plan drift (drift_pct=${drift_pct}). Summary: ${drift_summary}"
    fi
    # Unconditional landed-revision signal (both branches above share this one clause so they
    # cannot drift apart): a plan-revision aux row can be co-dispatched in the same cycle as this
    # same task's own implement row, and nothing else makes a live implement dispatch aware the
    # plan file it is reading just changed underneath it. The instruction is inert whenever no
    # implement dispatch for this task is live this cycle — see
    # context/patterns/plan-revision-notification.md for the sentinel's full field list, the
    # revised_at >= dispatch_start_ts freshness rule, and why no consume-and-clear step is needed.
    prompt="${prompt} After writing the revised plan, write compact JSON to '${TASK_DIR_ABS}/.plan-revised.json' with fields: revised_at (int, epoch seconds), dispatch_seq (${dispatch_seq}), reason ('${revision_reason}'), plan_path (string, the revised plan's path), summary (string, one sentence naming what changed). Do this every time, unconditionally, even if you cannot tell whether an implement dispatch for this task is live this cycle. See context/patterns/plan-revision-notification.md for the full contract."
    ;;
  divergence-audit)
    prompt="DIVERGENCE AUDIT for task ${task_number}. Target: '${target}'. Verbatim goal: '${verbatim_goal}'. This target has failed 3 times. Identify root cause of repeated failure. Write a divergence table, postmortem, and corrected target definition."
    ;;
  probe)
    # Same unconditional-write insistence clause blocker-research uses above: the following
    # plan dispatch reads only this carrier file, never this fork's own returned text.
    prompt="Answer this single bounded question for task ${task_number}: ${probe_question}. Research only as much as needed to answer it directly -- this is a cheap, bounded probe, not an open-ended research round, and it produces no plan artifact. Write compact JSON to '${TASK_DIR_ABS}/.probe-result.json' with fields: verdict (string, one of 'answered' or 'inconclusive'), answer (string, the direct answer), evidence (array of strings, the signals that produced the answer). Write this file every time, unconditionally, regardless of what you also report in your own returned text — it is the ONLY carrier the next cycle's plan dispatch reads, and a response that describes findings without writing it leaves nothing for that dispatch to act on. The file is read ONCE, by the next cycle's orchestrate-cycle-plan.sh, which inlines the answer into that plan dispatch's own prompt and then DELETES it."
    ;;
  scribe-pass)
    prompt="SCRIBE PASS for task ${task_number}, already [COMPLETED]. Due documentation layer(s) (ext_name:layer_id pairs, re-resolve each fresh via doc_layers_resolve rather than trusting this list as still current): ${due_layers}. For each due layer: reconcile its declared paths against the standard it names, run its own lint, commit any resulting edits through scripts/git-commit-scoped.sh, then draft (never publish) PR-body and comment prose under specs/{NNN}_{SLUG}/scribe/ per context/contracts/scribe-prose.md. Read your own agent file (agents/scribe-agent.md) for the full execution flow and hard boundaries before doing anything else."
    ;;
esac

# ─── Write specs/{NNN}_{slug}/.dispatch/{seq}-aux-{kind}.md ────────────────────────────────────
dispatch_dir="${TASK_DIR_ABS}/.dispatch"
mkdir -p "$dispatch_dir"
dispatch_file="${dispatch_dir}/${dispatch_seq}-aux-${kind}.md"

{
  echo "# Aux Dispatch Context: Task ${task_number}, kind=${kind}"
  echo ""
  echo "Generated by scripts/orchestrate-build-aux-dispatch.sh — never hand-edit. Read this file"
  echo "in full before doing anything else; it names every input, output path, and contract this"
  echo "one dispatch carries."
  echo ""
  echo "This is an AUXILIARY dispatch: it is never postflighted by"
  echo "orchestrate-cycle-postflight.sh and never contributes to failed_tasks. It runs with"
  echo "orchestrator_mode: false — write no \`.orchestrator-handoff.json\`; return findings as your"
  echo "own text, or as the specific JSON file this dispatch names below, per its own kind."
  echo ""
  echo "## Identity"
  echo ""
  echo "- task_number: ${task_number}"
  echo "- kind: ${kind}"
  echo "- agent: ${agent}"
  echo "- session_id: ${session_id}"
  echo "- dispatch_seq: ${dispatch_seq}"
  if [ -n "$dispatch_start_ts" ]; then
    echo "- dispatch_start_ts: ${dispatch_start_ts}"
  fi
  echo ""
  echo "## Description"
  echo ""
  # Resolve-on-compose: see task-lookup-lib.sh's task_lookup_resolve_text. Resolved into
  # separate variables so the raw $description/$prompt stay the input to every other consumer
  # (there is no fingerprint/memory/literature consumer of either in this aux composer, but the
  # separation matches orchestrate-build-dispatch.sh's own precedent exactly).
  description_resolved="$(task_lookup_resolve_text "$description" "$SKILL_REPO_ROOT")"
  echo "${description_resolved}"
  echo ""
  echo "## Prompt"
  echo ""
  prompt_resolved="$(task_lookup_resolve_text "$prompt" "$SKILL_REPO_ROOT")"
  echo "${prompt_resolved}"
  echo ""
  echo "## Task Directory"
  echo ""
  echo "- task_dir: ${TASK_DIR_ABS}"
  if [ -n "$plan_path" ]; then
    echo "- plan_path: ${plan_path}"
  fi
  echo ""
} > "$dispatch_file"

jq -n -c --arg dispatch_file "$dispatch_file" --arg agent "$agent" --arg model "$model" \
  '{dispatch_file: $dispatch_file, agent: $agent, model: $model}'
