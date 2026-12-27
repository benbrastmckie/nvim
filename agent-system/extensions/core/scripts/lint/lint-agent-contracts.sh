#!/usr/bin/env bash
# lint-agent-contracts.sh - Frontmatter and no-task-references contract checks for agent files
#
# Validates, across every dispatchable subagent file under agent-system/extensions/*/agents/**
# and agent-system/extensions/*/context/project/*/agents/**:
#   A. Frontmatter key validity -- no `allowed-tools:` or `mcp-servers:` (both are silent
#      no-ops on subagent frontmatter, not errors -- see
#      docs/reference/standards/agent-frontmatter-standard.md's Invalid on Agent Files section);
#      warn on any frontmatter key outside the documented supported-field set.
#   B. `model:` presence and validity (must be one of opus|sonnet|haiku) on every dispatchable
#      agent.
#   C. No-task-references MUST-NOT bullet presence, for the curated in-scope agent set defined by
#      the classification rule in context/contracts/no-task-references-bullet.md. The expected
#      bullet text is read from that fragment file at runtime, never hardcoded here, so the
#      fragment stays load-bearing rather than decorative. Collapsing, renaming, or templating
#      any fragment this script reads is governed by
#      context/standards/anchor-pointer-convention.md's exclusion-class section -- read it
#      before touching a fragment this script enforces.
#   F. Return-meta `artifacts` template presence: every dispatchable agent that writes
#      `.return-meta.json` must carry an object-shaped `artifacts` array (keys `type`, `path`,
#      `summary`) somewhere in its file -- a bare-string array or a missing template both FAIL.
#      The required key set is read from context/contracts/return-meta-artifacts-template.md's
#      fenced JSON template at runtime, never hardcoded here, mirroring Check C's own
#      read-from-fragment mechanism. A small, explicitly recorded exclusion list (agents that do
#      NOT write `.return-meta.json` at all -- see that fragment's classification rule) is
#      skipped, not failed.
#   E. Terminal-metadata status presence: every non-excluded dispatchable agent must carry a
#      fenced `"status": "<value>"` line for a value drawn from the TWO-TIER union --
#      scripts/lib/return-meta-status-vocabulary.sh's 8-value canonical enum (other than
#      `in_progress`, never a terminal outcome) OR a value an extension has registered in its own
#      manifest.json under `return_meta_terminal_statuses`. Independently, EVERY dispatchable
#      agent -- excluded or not -- fails if it carries a literal `"status": "completed"` key/value
#      pair anywhere in its body (the value the vocabulary explicitly forbids, at neither tier). A
#      recorded exclusion list (agents writing no canonical-OR-registered terminal status
#      anywhere) is skipped by the presence detector only, never by the completed-value
#      prohibition. A separate collision detector FAILs a manifest-declared registry value that
#      collides with a canonical member, with "completed", or with another extension's
#      declaration.
#   G. Plan-level-Status ownership bullet presence, for the curated in-scope agent set defined
#      by the classification rule in context/contracts/plan-status-ownership.md (an agent must
#      carry the bullet iff its contract instructs editing a `### Phase N: ... [MARKER]` heading
#      during plan execution). The expected bullet text is read from that fragment file at
#      runtime, never hardcoded here, mirroring Check C's own read-from-fragment mechanism.
#   J. Section-scoped handoff `artifacts` requirement presence: bounds the scan to each writer's
#      own `.orchestrator-handoff.json`/`Wrap-Up` handoff-writing section (never the whole file,
#      unlike Check F), so it can tell a correct `.return-meta.json` section apart from a broken
#      handoff section -- the exact blind spot that let a missing `artifacts` key reach a
#      dispatched agent undetected. See that check's own header comment below for the full
#      detection-predicate and heading-bounding rationale.
#   K. Detach-then-await-a-notification antipattern absence: FAILs a dispatchable agent contract
#      that pairs a backgrounding instruction with an explicit wait-for-the-completion-
#      notification instruction and no nearby prohibitive marker -- the exact antipattern
#      bounded-build-waiter.md's MUST NOT bullet forbids. Scoped to every dispatchable agent
#      contract, not only Check H's narrower bounded-wait in-scope list, since this check answers
#      absence of a contradicting instruction rather than Check H's presence-of-the-bullet
#      question. Anchors read at runtime from bounded-build-waiter.md's Forbidden-Shape Lint
#      Anchor subsection; two Lean contracts are curated exclusions (domain-adapted
#      lake-build-guard.sh background path).
#   L. modified_files MUST-DO bullet pair presence, for the curated in-scope agent set defined by
#      the classification rule in context/contracts/modified-files-bullet.md (the thirteen
#      implementation agents that never mentioned the `modified_files` field prior to this
#      check's rollout). Both the MUST-DO bullet and the track-on-write line are read from that
#      fragment file at runtime, never hardcoded here, mirroring Check C/G's own
#      read-from-fragment mechanism. Also FAILs if the file carries neither line but also lacks
#      any `"modified_files"` key at all in its metadata JSON example.
#
# Dispatchable-agent detector (shared, reusable): a file under an `agents/`-named path counts as
# a dispatchable agent only if its first line is `---` and its frontmatter block contains a
# `name:` key. This is deliberately frontmatter-gated, not path-gated -- three files sit under
# `agents/`-named directories without being real dispatchable agents (`core/agents/README.md`
# and the two `lean/context/project/lean4/agents/lean-{research,implementation}-flow.md` files,
# neither of which has a frontmatter block at all) and must be excluded. Both the deferred
# body-skeleton-drift lint (Check D) and the deferred terminal-metadata-presence lint (Check E)
# are expected to reuse `is_dispatchable_agent`/`enumerate_dispatchable_agents` rather than
# re-deriving the detector -- see the commented insertion point near the bottom of this file.
# Check F (implemented, unlike D/E) already reuses both, per the same instruction.
#
# Root resolution: uses `git rev-parse --show-toplevel` (falling back to a `REPO_ROOT` env
# override, then to a script-relative default) rather than the scripts/-depth-specific
# deploy-root-guard.sh convention used by scripts/*.sh -- this script lives two levels deeper, at
# scripts/lint/, and is designed to run identically from either the deployed
# .claude/scripts/lint/ copy or directly from the agent-system/extensions/core/scripts/lint/
# source-store copy (read-only, so there is no destructive-write risk `git rev-parse` would mask).
#
# Usage: lint-agent-contracts.sh [--verbose] [--help]
#
# Exit codes:
#   0 - all checks pass (warnings allowed)
#   1 - one or more checks failed
#   2 - environment/usage error (fragment file missing, unknown argument)

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

VERBOSE=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verbose|-v)
      VERBOSE=true
      shift
      ;;
    --help|-h)
      echo "Usage: lint-agent-contracts.sh [--verbose] [--help]"
      echo ""
      echo "Frontmatter and no-task-references contract checks for dispatchable agent files."
      echo ""
      echo "Checks:"
      echo "  A. Frontmatter key validity (allowed-tools:/mcp-servers: forbidden; unknown keys warned)"
      echo "  B. model: presence and validity (opus|sonnet|haiku)"
      echo "  C. No-task-references MUST-NOT bullet presence for the curated in-scope agent set"
      echo "  E. Terminal-metadata status presence (conformant inline status) + completed-value prohibition"
      echo "  F. Return-meta artifacts template presence (object-shaped, keys read from the fragment)"
      echo "  G. Plan-level-Status ownership bullet presence for the curated in-scope agent set"
      echo "  I. Heartbeat-mechanization adoption (advisory; WARN on inventoried gap, FAIL on new one)"
      echo "  J. Section-scoped handoff artifacts requirement presence (bounded to the writer's own"
      echo "     .orchestrator-handoff.json/Wrap-Up section, unlike Check F's whole-file scan)"
      echo "  K. Detach-then-await-a-notification antipattern absence (curated exclusions for the"
      echo "     two Lean domain-adapted background-build contracts)"
      echo "  L. modified_files MUST-DO bullet pair presence for the curated in-scope agent set"
      echo ""
      echo "Exit codes: 0 = all pass, 1 = failures found, 2 = environment/usage error"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1. Use --help for usage." >&2
      exit 2
      ;;
  esac
done

# ── Root resolution ──────────────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="${REPO_ROOT:-}"
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
fi
if [[ -z "$REPO_ROOT" ]]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
fi

AGENTS_ROOT="$REPO_ROOT/agent-system/extensions"
STANDARD_FILE="$REPO_ROOT/agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md"
FRAGMENT_FILE="$REPO_ROOT/agent-system/extensions/core/context/contracts/no-task-references-bullet.md"
ARTIFACTS_TEMPLATE_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/return-meta-artifacts-template.md"
PLAN_STATUS_OWNERSHIP_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/plan-status-ownership.md"
BOUNDED_WAIT_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/patterns/bounded-build-waiter.md"
MODIFIED_FILES_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/modified-files-bullet.md"
HANDOFF_BLOCKERS_ADMISSION_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/handoff-blockers-admission.md"
DISPATCH_FRESHNESS_PRECHECK_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md"
RESEARCH_ROUTE_RUBRIC_FRAGMENT="$REPO_ROOT/agent-system/extensions/core/context/contracts/research-route-rubric.md"

if [[ ! -d "$AGENTS_ROOT" ]]; then
  echo "ERROR: agents root not found at $AGENTS_ROOT" >&2
  exit 2
fi

# ── Shared status vocabulary library (deploy-tree-first / source-store-fallback) ────────────────
# Check E's accepted values are never hardcoded here, mirroring Check C/F's read-from-source
# discipline. Never scripts/lib/status-vocabulary.sh -- the unrelated 13-value TASK-LEVEL enum
# that legitimately contains "completed"; see return-meta-status-vocabulary.sh's own header.
STATUS_LIB_CANDIDATES=(
  "$REPO_ROOT/.claude/scripts/lib/return-meta-status-vocabulary.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh"
)
STATUS_LIB_FILE=""
for _candidate in "${STATUS_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    STATUS_LIB_FILE="$_candidate"
    break
  fi
done
if [[ -z "$STATUS_LIB_FILE" ]]; then
  echo "ERROR: shared library return-meta-status-vocabulary.sh not found at any of:" >&2
  for _candidate in "${STATUS_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$STATUS_LIB_FILE"

PASSED=0
FAILED=0
WARNINGS=0

log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASSED=$((PASSED + 1)); }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; FAILED=$((FAILED + 1)); }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; WARNINGS=$((WARNINGS + 1)); }
log_info() { $VERBOSE && echo -e "${BLUE}[INFO]${NC} $1" || true; }

# ── Shared dispatchable-agent detector ──────────────────────────────────────────────────────
# A file under an `agents/`-named path qualifies as a dispatchable agent only if its first line
# is `---` AND its frontmatter block contains a `name:` key. Excludes core/agents/README.md and
# the two lean4 flow files (neither has any frontmatter at all).
is_dispatchable_agent() {
  local f="$1"
  [[ -f "$f" ]] || return 1
  local first_line
  first_line="$(head -n1 "$f")"
  [[ "$first_line" == "---" ]] || return 1
  # Extract the frontmatter body: everything between the opening and closing `---` lines.
  local fm
  fm="$(awk 'NR==1{next} /^---$/{exit} {print}' "$f")"
  grep -qE '^name:' <<<"$fm" && return 0
  return 1
}

# Prints the frontmatter body (between the opening and closing `---` markers) of a dispatchable
# agent file. Caller is responsible for having already confirmed is_dispatchable_agent.
frontmatter_body() {
  local f="$1"
  awk 'NR==1{next} /^---$/{exit} {print}' "$f"
}

enumerate_dispatchable_agents() {
  find "$AGENTS_ROOT" -path "*/agents/*.md" -type f 2>/dev/null | sort | while IFS= read -r f; do
    if is_dispatchable_agent "$f"; then
      echo "$f"
    fi
  done
}

rel_path() {
  local f="$1"
  echo "${f#"$REPO_ROOT"/}"
}

# ── Check A: Frontmatter key validity ───────────────────────────────────────────────────────
# Documented supported-field set, per agent-frontmatter-standard.md's Supported Fields table.
declare -A SUPPORTED_KEYS=(
  ["name"]=1 ["description"]=1 ["tools"]=1 ["disallowedTools"]=1 ["model"]=1
  ["permissionMode"]=1 ["maxTurns"]=1 ["skills"]=1 ["mcpServers"]=1 ["hooks"]=1
  ["memory"]=1 ["background"]=1 ["effort"]=1 ["color"]=1 ["initialPrompt"]=1
)

check_a_frontmatter_key_validity() {
  echo ""
  echo "--- Check A: Frontmatter key validity ---"

  local any_agent=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    any_agent=true
    local rel
    rel="$(rel_path "$f")"
    log_info "Checking $rel"

    local fm
    fm="$(frontmatter_body "$f")"

    if grep -qE '^allowed-tools:' <<<"$fm"; then
      log_fail "$rel: declares invalid key 'allowed-tools:' (use 'tools:' -- see agent-frontmatter-standard.md)"
    fi
    if grep -qE '^mcp-servers:' <<<"$fm"; then
      log_fail "$rel: declares invalid key 'mcp-servers:' (hyphenated misspelling -- use 'mcpServers:')"
    fi

    while IFS= read -r key; do
      [[ -z "$key" ]] && continue
      if [[ -z "${SUPPORTED_KEYS[$key]:-}" ]]; then
        log_warn "$rel: frontmatter key '$key' is outside the documented supported-field set"
      fi
    done < <(grep -oE '^[A-Za-z_-]+:' <<<"$fm" | sed 's/:$//' | sort -u)
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_agent" == false ]]; then
    log_fail "Check A: no dispatchable agents found under $AGENTS_ROOT"
  else
    log_pass "Check A: scanned all dispatchable agents for invalid/unknown frontmatter keys"
  fi
}

# ── Check B: model presence and validity ────────────────────────────────────────────────────
check_b_model_presence() {
  echo ""
  echo "--- Check B: model presence and validity ---"

  local any_agent=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    any_agent=true
    local rel
    rel="$(rel_path "$f")"
    log_info "Checking $rel"

    local fm model_value
    fm="$(frontmatter_body "$f")"
    if ! grep -qE '^model:' <<<"$fm"; then
      log_fail "$rel: missing required 'model:' field"
      continue
    fi
    model_value="$(grep -E '^model:' <<<"$fm" | head -n1 | sed -E 's/^model:[[:space:]]*//')"
    case "$model_value" in
      opus|sonnet|haiku)
        : # valid
        ;;
      *)
        log_fail "$rel: 'model:' value '$model_value' is not one of opus|sonnet|haiku"
        ;;
    esac
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_agent" == false ]]; then
    log_fail "Check B: no dispatchable agents found under $AGENTS_ROOT"
  else
    log_pass "Check B: scanned all dispatchable agents for model: presence and validity"
  fi
}

# ── Check C: no-task-references bullet presence ─────────────────────────────────────────────
# In-scope set per context/contracts/no-task-references-bullet.md's classification rule (an
# agent must carry the bullet iff it authors deliverable files outside specs/**). This set is
# NOT mechanically derivable from a file's own content -- "does this agent write outside
# specs/**" is a judgment call made by reading each agent's body -- so it is enumerated here as
# a curated, path-relative list, confirmed against the fragment's rule as of this task's Phase 5
# rollout. A future agent addition that should carry the bullet must be added to this list by a
# human/agent applying the same classification rule; this check does not infer scope on its own.
IN_SCOPE_RELATIVE_PATHS=(
  "core/agents/general-implementation-agent.md"
  "books/agents/books-implementation-agent.md"
  "cslib/agents/cslib-implementation-agent.md"
  "cslib/agents/pr-review-implementation-agent.md"
  "email/agents/email-implementation-agent.md"
  "epidemiology/agents/epi-implement-agent.md"
  "founder/agents/founder-implement-agent.md"
  "latex/agents/latex-implementation-agent.md"
  "lean/agents/lean-implementation-agent.md"
  "nix/agents/nix-implementation-agent.md"
  "nvim/agents/neovim-implementation-agent.md"
  "python/agents/python-implementation-agent.md"
  "rust/agents/rust-implementation-agent.md"
  "solver/agents/solver-implementation-agent.md"
  "typescript/agents/typescript-implementation-agent.md"
  "typst/agents/typst-implementation-agent.md"
  "web/agents/web-implementation-agent.md"
  "core/agents/planner-agent.md"
  "core/agents/reviser-agent.md"
  "core/agents/meta-builder-agent.md"
  "filetypes/agents/document-agent.md"
  "filetypes/agents/docx-edit-agent.md"
  "filetypes/agents/filetypes-spreadsheet-agent.md"
  "filetypes/agents/presentation-agent.md"
  "filetypes/agents/scrape-agent.md"
  "filetypes/agents/sheet-agent.md"
  "founder/agents/deck-builder-agent.md"
  "founder/agents/meeting-agent.md"
  "present/agents/pptx-assembly-agent.md"
  "present/agents/slidev-assembly-agent.md"
  # translation/agents/port-implementation-agent.md: writes to the typed target's files and the
  # shared registration surfaces outside specs/** (composition site, barrel export, budget
  # registry); carries the bullet verbatim, copied from typescript-implementation-agent.md.
  "translation/agents/port-implementation-agent.md"
  # core/agents/scribe-agent.md: reconciles a due documentation layer's own declared `paths` --
  # README.md, docs/**, context/**, merge-sources/claudemd.md, and similar -- every one of which
  # lives outside specs/**, so it carries the bullet verbatim.
  "core/agents/scribe-agent.md"
)

check_c_no_task_references_bullet() {
  echo ""
  echo "--- Check C: no-task-references bullet presence ---"

  if [[ ! -f "$FRAGMENT_FILE" ]]; then
    log_fail "Check C: canonical fragment not found at ${FRAGMENT_FILE#"$REPO_ROOT"/} -- cannot verify bullet text"
    return
  fi

  # Extract the bullet text from the fragment's fenced code block (the line containing
  # 'Reference task numbers').
  local expected
  expected="$(grep -F 'Reference task numbers' "$FRAGMENT_FILE" | head -n1)"
  if [[ -z "$expected" ]]; then
    log_fail "Check C: could not extract bullet text from fragment file"
    return
  fi

  for rel in "${IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope agent file not found"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "$expected" "$f"; then
      log_pass "$rel: carries the no-task-references bullet"
    else
      log_fail "$rel: missing the no-task-references MUST-NOT bullet (expected text from $(rel_path "$FRAGMENT_FILE"))"
    fi
  done
}

# ── Check F: return-meta artifacts template presence ────────────────────────────────────────
# Recorded exclusions: dispatchable agents that do NOT write `.return-meta.json` at all, per
# context/contracts/return-meta-artifacts-template.md's classification rule ("An agent MUST
# carry this template if and only if it writes .return-meta.json"). Confirmed by reading each
# file's full terminal-metadata behavior, not inferred from absence alone:
#   - core/agents/code-reviewer-agent.md: console-only bullet-summary return, no file-based
#     metadata exchange anywhere in the file.
#   - literature/agents/literature-agent.md: zero occurrences of ".return-meta.json" anywhere.
#   - core/agents/roadmap-agent.md: dispatched directly by skill-roadmap via the Agent tool
#     (never through skill-orchestrate's dispatch table, never under orchestrator_mode), with no
#     task directory to write .return-meta.json into; reports via its own console-only text
#     return instead, same shape as code-reviewer-agent.md above.
#   - core/agents/scout-agent.md: console-only bullet-summary return, no file-based metadata
#     exchange anywhere in the file -- same justification as code-reviewer-agent.md above.
#   - core/agents/scribe-agent.md: dispatched only via the scribe-pass aux_dispatch[] row or
#     skill-scribe's own direct Agent-tool fork, both of which fix orchestrator_mode: false;
#     reports via its own console-only text return, same shape as scout-agent.md above.
EXCLUDED_ARTIFACTS_TEMPLATE_RELATIVE_PATHS=(
  "agent-system/extensions/core/agents/code-reviewer-agent.md"
  "agent-system/extensions/literature/agents/literature-agent.md"
  "agent-system/extensions/core/agents/roadmap-agent.md"
  "agent-system/extensions/core/agents/scout-agent.md"
  "agent-system/extensions/core/agents/scribe-agent.md"
)

is_excluded_from_artifacts_template() {
  local rel="$1"
  local ex
  for ex in "${EXCLUDED_ARTIFACTS_TEMPLATE_RELATIVE_PATHS[@]}"; do
    [[ "$rel" == "$ex" ]] && return 0
  done
  return 1
}

# Scans $1 for an "artifacts" occurrence whose following ~6 lines contain ALL of the required
# keys (passed as remaining args) as quoted-key patterns ("key":). This is the same
# window-and-key-set logic used to re-verify Phase 3/4's scope live during authoring -- a bare
# `"artifacts": []` or `"artifacts": ["path.md"]` never satisfies this (no `"type":`/`"path":`/
# `"summary":` keys appear together in its window), only a genuine object-shaped element does.
has_artifacts_object_shape() {
  local f="$1"
  shift
  local -a keys=("$@")
  local lines
  lines="$(grep -n '"artifacts"' "$f" 2>/dev/null | cut -d: -f1)"
  [[ -z "$lines" ]] && return 1
  local line window all_present k
  for line in $lines; do
    window="$(sed -n "${line},$((line + 6))p" "$f")"
    all_present=true
    for k in "${keys[@]}"; do
      if ! grep -qE "\"${k}\"[[:space:]]*:" <<<"$window"; then
        all_present=false
        break
      fi
    done
    [[ "$all_present" == "true" ]] && return 0
  done
  return 1
}

check_f_artifacts_template() {
  echo ""
  echo "--- Check F: return-meta artifacts template presence ---"

  if [[ ! -f "$ARTIFACTS_TEMPLATE_FRAGMENT" ]]; then
    log_fail "Check F: canonical fragment not found at ${ARTIFACTS_TEMPLATE_FRAGMENT#"$REPO_ROOT"/} -- cannot verify template shape"
    return
  fi

  # Extract the required key set from the fragment's fenced JSON block at runtime -- never
  # hardcoded here, mirroring Check C's read-from-fragment mechanism.
  local fragment_json
  fragment_json="$(awk '/^```json$/{flag=1;next} /^```$/{if(flag) exit} flag' "$ARTIFACTS_TEMPLATE_FRAGMENT")"
  if [[ -z "$fragment_json" ]]; then
    log_fail "Check F: could not extract fenced JSON template from fragment file"
    return
  fi
  local -a required_keys
  mapfile -t required_keys < <(grep -oE '"[a-zA-Z_]+":' <<<"$fragment_json" | tr -d '":' | sort -u)
  if [[ "${#required_keys[@]}" -eq 0 ]]; then
    log_fail "Check F: could not extract any keys from the fragment's fenced JSON template"
    return
  fi
  log_info "Check F: required keys from fragment: ${required_keys[*]}"

  local any_agent=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    any_agent=true
    local rel
    rel="$(rel_path "$f")"
    if is_excluded_from_artifacts_template "$rel"; then
      log_info "Check F: $rel is a recorded exclusion (does not write .return-meta.json) -- skipped"
      continue
    fi
    log_info "Checking $rel"
    if has_artifacts_object_shape "$f" "${required_keys[@]}"; then
      log_pass "$rel: carries an object-shaped artifacts template (keys: ${required_keys[*]})"
    else
      log_fail "$rel: missing an object-shaped artifacts array with keys (${required_keys[*]}) -- expected shape from $(rel_path "$ARTIFACTS_TEMPLATE_FRAGMENT")"
    fi
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_agent" == false ]]; then
    log_fail "Check F: no dispatchable agents found under $AGENTS_ROOT"
  else
    log_pass "Check F: scanned all dispatchable agents for the return-meta artifacts template"
  fi
}

# ── Check E: terminal-metadata status presence + completed-value prohibition ────────────────────
# Two independent detectors, both reusing enumerate_dispatchable_agents/is_dispatchable_agent
# above rather than re-deriving the frontmatter-gated detector:
#   Detector A (presence): FAILs a non-excluded dispatchable agent whose file carries no fenced
#     `"status": "<member>"` line for any RETURN_META_STATUS_VALUES member OTHER THAN
#     `in_progress` -- an in_progress-only file (the pre-fix `grant-agent`-style shape) does not
#     satisfy the terminal-status requirement, since in_progress is never a terminal outcome.
#   Detector B (prohibition): FAILs ANY dispatchable agent -- excluded or not -- that carries a
#     literal `"status": "completed"` key/value PAIR. Matches the quoted key/value pair only,
#     never the bare word `completed`, which appears legitimately inside the MUST-NOT bullet's
#     own prose (`Use status value "completed" (triggers Claude stop behavior)`) in ~30 agent
#     bodies -- that prose never matches this pattern because `"status"` is not immediately
#     followed by a colon and `"completed"` there. This mirrors Check F's window-and-key-set
#     precedent over a loose grep.
# The pipe-alternatives placeholder shape (`"implemented | partial | blocked"`) is rejected by
# construction: Detector A requires an EXACT match against a single enum member, so a
# pipe-joined string satisfies no single member and fails Detector A. This is the decided
# treatment (fail, then rewrite to a concrete value at the call site) -- not an accident of the
# regex.
#
# Recorded exclusions: dispatchable agents whose file carries NO canonical-OR-registered status
# anywhere (Detector A would otherwise FAIL them), confirmed by reading each file's full
# terminal-metadata behavior -- never inferred from `routing_agents` membership, which does NOT
# predict canonical-or-registered vocabulary use.
#
# SCOPE, RE-VERIFIED LIVE against the real source store while authoring this check (the plan's
# own "13 entries" scope hypothesis was WRONG -- do not trust it uncritically):
# `filetypes/agents/{filetypes-router,filetypes-spreadsheet,presentation,scrape,docx-edit,sheet,
# document}-agent.md` and `founder/agents/legal-analysis-agent.md` all use a non-canonical
# vocabulary for their SUCCESS branch (converted/edited/scraped/consulted/etc.), but every one of
# them ALSO carries a genuine `"status": "failed"` and/or `"status": "partial"` branch for their
# error path -- both of which ARE canonical members. Detector A does not distinguish a success
# branch from a failure branch; it only requires ANY non-`in_progress` canonical-or-registered
# member present anywhere. These 8 files therefore already PASS Detector A on their own merit and
# are deliberately NOT listed below -- adding them would be excluding a file that is not actually
# unfixed, contradicting the "a file that is merely unfixed gets fixed, never excluded" rule.
# The same reasoning keeps `founder/agents/project-agent.md` and `present/agents/grant-agent.md`
# off this list: both carry a passing `"researched"` example alongside their agent-local values.
#
# REGISTRY RULE (two-tier model -- see return-meta-status-vocabulary.sh's own header): a
# dispatchable agent whose only non-`in_progress` status is a value its OWNING extension has
# registered in manifest.json under `return_meta_terminal_statuses` passes Detector A on the
# registry tier alone, with no exclusion-list entry needed. This is why
# `present/agents/pptx-assembly-agent.md` and `slidev-assembly-agent.md` (both carry only
# `"status": "assembled"`, now registered by `present/manifest.json`) were REMOVED from the list
# below -- the registry closes the gap that used to require excluding them, on their own merit,
# not by broadening the exclusion mechanism.
#
# Only 5 files genuinely carry NO canonical-OR-registered status anywhere in the file (confirmed
# by a full `"status":` occurrence grep against each, not by routing-registration inference):
EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS=(
  "agent-system/extensions/core/agents/meta-builder-agent.md"
  "agent-system/extensions/core/agents/code-reviewer-agent.md"
  "agent-system/extensions/literature/agents/literature-agent.md"
  "agent-system/extensions/core/agents/roadmap-agent.md"
  # scout-agent.md: console-only, read-only agent that writes no terminal metadata at all --
  # same justification already recorded for code-reviewer-agent.md and roadmap-agent.md above.
  "agent-system/extensions/core/agents/scout-agent.md"
  # scribe-agent.md: writes no .return-meta.json at all on either of its two dispatch paths
  # (see Check F's matching exclusion entry above) -- same justification.
  "agent-system/extensions/core/agents/scribe-agent.md"
)

is_excluded_from_terminal_status() {
  local rel="$1"
  local ex
  for ex in "${EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS[@]}"; do
    [[ "$rel" == "$ex" ]] && return 0
  done
  return 1
}

check_e_terminal_metadata_presence() {
  echo ""
  echo "--- Check E: terminal-metadata status presence ---"

  local any_agent=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    any_agent=true
    local rel
    rel="$(rel_path "$f")"

    # Detector B runs unconditionally, before the exclusion check -- "completed" is forbidden
    # everywhere, regardless of an agent's vocabulary, at neither tier.
    if grep -qE '"status"[[:space:]]*:[[:space:]]*"completed"' "$f"; then
      log_fail "$rel: carries a literal \"status\": \"completed\" key/value pair -- forbidden (triggers Claude stop behavior); use \"implemented\" instead"
      continue
    fi

    if is_excluded_from_terminal_status "$rel"; then
      log_info "Check E: $rel is a recorded exclusion (legitimate extension-local terminal vocabulary) -- skipped"
      continue
    fi

    log_info "Checking $rel"
    local found=false member
    for member in "${RETURN_META_STATUS_VALUES[@]}"; do
      [[ "$member" == "in_progress" ]] && continue
      if grep -qE "\"status\"[[:space:]]*:[[:space:]]*\"${member}\"" "$f"; then
        found=true
        break
      fi
    done
    if [[ "$found" != "true" ]]; then
      # Registry tier: accept a status value an extension has registered in its own manifest.json
      # under return_meta_terminal_statuses -- the union half of is_return_meta_terminal_status,
      # inlined here (rather than calling that predicate per-member) so the FAIL/PASS message can
      # still name which concrete value matched.
      local reg_value
      while IFS= read -r reg_value; do
        [[ -z "$reg_value" ]] && continue
        if grep -qE "\"status\"[[:space:]]*:[[:space:]]*\"${reg_value}\"" "$f"; then
          found=true
          break
        fi
      done < <(return_meta_extension_terminal_statuses)
    fi
    if [[ "$found" == "true" ]]; then
      log_pass "$rel: carries a conformant terminal status"
    else
      log_fail "$rel: no conformant terminal status found (expected one of the canonical values: ${RETURN_META_STATUS_VALUES[*]}, excluding in_progress; or a value registered by an extension's manifest.json under return_meta_terminal_statuses) -- either add one, register a new value in the owning extension's manifest.json, or add a reasoned exclusion entry to EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS"
    fi
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_agent" == false ]]; then
    log_fail "Check E: no dispatchable agents found under $AGENTS_ROOT"
  else
    log_pass "Check E: scanned all dispatchable agents for terminal-metadata status presence"
  fi
}

# ── Check E (collision detector): registry-declared value collisions ───────────────────────────
# FAILs a manifest.json's `return_meta_terminal_statuses` declaration that collides with a
# canonical RETURN_META_STATUS_VALUES member, with "completed", or with another extension's own
# declaration of the identical value. "completed" is unconditionally forbidden at every tier
# (D5); a value already legal as a canonical member needs no registration and registering it is
# a FAIL, not a no-op; a value declared by two different extensions is ambiguous about which
# extension "owns" it and is a FAIL for the second declaration encountered (glob order). Scans
# every `agent-system/extensions/*/manifest.json` under this script's own $AGENTS_ROOT
# (source-store scope, consistent with the rest of this script).
check_e_registry_collisions() {
  echo ""
  echo "--- Check E: registry-declared terminal-status collisions ---"

  local any_declaration=false
  declare -A _lac_owner=()
  local manifest ext_name keys value is_canonical member

  for manifest in "$AGENTS_ROOT"/*/manifest.json; do
    [[ -f "$manifest" ]] || continue
    ext_name=$(jq -r '.name // empty' "$manifest" 2>/dev/null) || continue
    [[ -z "$ext_name" ]] && ext_name="$(basename "$(dirname "$manifest")")"
    keys=$(jq -r 'if (.return_meta_terminal_statuses | type) == "object" then (.return_meta_terminal_statuses | keys[]) else empty end' "$manifest" 2>/dev/null) || continue
    [[ -z "$keys" ]] && continue
    while IFS= read -r value; do
      [[ -z "$value" ]] && continue
      any_declaration=true

      if [[ "$value" == "completed" ]]; then
        log_fail "${ext_name}/manifest.json: return_meta_terminal_statuses declares 'completed', which is forbidden at every tier (D5) -- remove it"
        continue
      fi

      is_canonical=false
      for member in "${RETURN_META_STATUS_VALUES[@]}"; do
        [[ "$value" == "$member" ]] && { is_canonical=true; break; }
      done
      if [[ "$is_canonical" == "true" ]]; then
        log_fail "${ext_name}/manifest.json: return_meta_terminal_statuses declares '${value}', which collides with a canonical RETURN_META_STATUS_VALUES member -- remove it (already legal without registration)"
        continue
      fi

      if [[ -n "${_lac_owner[$value]:-}" ]] && [[ "${_lac_owner[$value]}" != "$ext_name" ]]; then
        log_fail "${ext_name}/manifest.json: return_meta_terminal_statuses declares '${value}', already registered by ${_lac_owner[$value]}/manifest.json -- cross-extension duplicate"
        continue
      fi

      _lac_owner["$value"]="$ext_name"
      log_pass "${ext_name}/manifest.json: return_meta_terminal_statuses declares '${value}' with no collision"
    done <<< "$keys"
  done

  if [[ "$any_declaration" == "false" ]]; then
    log_info "Check E: no extension declares return_meta_terminal_statuses -- nothing to check for collisions"
  fi
  unset _lac_owner
}

# ── Check G: plan-level-Status ownership bullet presence ────────────────────────────────────
# In-scope set per context/contracts/plan-status-ownership.md's classification rule (an agent
# must carry the bullet iff its contract instructs editing a `### Phase N: ... [MARKER]` heading
# during plan execution). This set is derived by a predicate sweep over every
# agent-system/extensions/*/agents/*.md file (never a filename glob), NOT mechanically re-derived
# by this lint at runtime -- the sweep itself requires reading each candidate's body for the
# marker-editing instruction, which is not a single grep pattern. It is recorded here as a
# curated, path-relative list, exactly as Check C's IN_SCOPE_RELATIVE_PATHS is recorded. A future
# agent addition that should carry the bullet must be added to this list by a human/agent
# applying the same classification rule; this check does not infer scope on its own.
#
# The set is 13 files. founder/agents/founder-implement-agent.md was re-swept at implementation
# time and found to genuinely instruct editing `### Phase N: {Phase Name} [MARKER]` headings via
# the Edit tool -- see plan-status-ownership.md's own "Sweep result diverges..." note for that
# evidence. books/agents/books-implementation-agent.md was added by a later sweep: it instructs
# phase-heading marker edits via the Edit tool, identically to the other confirmed agents. Its
# `-hard`-suffixed counterpart, added alongside it by that same sweep, is since retired along
# with the rest of the per-domain `-hard` agent files (routing_agents_hard -> hard_contracts
# migration).
OWNERSHIP_IN_SCOPE_RELATIVE_PATHS=(
  "core/agents/general-implementation-agent.md"
  "books/agents/books-implementation-agent.md"
  "cslib/agents/cslib-implementation-agent.md"
  "founder/agents/founder-implement-agent.md"
  "latex/agents/latex-implementation-agent.md"
  "lean/agents/lean-implementation-agent.md"
  "nix/agents/nix-implementation-agent.md"
  "nvim/agents/neovim-implementation-agent.md"
  "python/agents/python-implementation-agent.md"
  "rust/agents/rust-implementation-agent.md"
  "solver/agents/solver-implementation-agent.md"
  "translation/agents/port-implementation-agent.md"
  "typescript/agents/typescript-implementation-agent.md"
  "typst/agents/typst-implementation-agent.md"
  "web/agents/web-implementation-agent.md"
)

check_g_plan_status_ownership_bullet() {
  echo ""
  echo "--- Check G: plan-level-Status ownership bullet presence ---"

  if [[ ! -f "$PLAN_STATUS_OWNERSHIP_FRAGMENT" ]]; then
    log_fail "Check G: canonical fragment not found at ${PLAN_STATUS_OWNERSHIP_FRAGMENT#"$REPO_ROOT"/} -- cannot verify bullet text"
    return
  fi

  # Extract the bullet text from the fragment's fenced code block (the line containing
  # 'Hand-edit the plan METADATA').
  local expected
  expected="$(grep -F 'Hand-edit the plan METADATA' "$PLAN_STATUS_OWNERSHIP_FRAGMENT" | head -n1)"
  if [[ -z "$expected" ]]; then
    log_fail "Check G: could not extract bullet text from fragment file"
    return
  fi

  for rel in "${OWNERSHIP_IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope agent file not found"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "$expected" "$f"; then
      log_pass "$rel: carries the plan-level-Status ownership bullet"
    else
      log_fail "$rel: missing the plan-level-Status ownership MUST-NOT bullet (expected text from $(rel_path "$PLAN_STATUS_OWNERSHIP_FRAGMENT"))"
    fi
  done
}

# ── Check H: bounded-wait contract bullet presence ──────────────────────────────────────────
# (a) Curated, not a filename glob: files matching `*implementation*agent.md` are added to the
# in-scope set below by applying bounded-build-waiter.md's "Classification Rule" subsection, not
# inferred from the filename pattern -- exactly as Check C's IN_SCOPE_RELATIVE_PATHS and Check
# G's OWNERSHIP_IN_SCOPE_RELATIVE_PATHS already work.
# (b) The one recorded exclusion and its reason: core/agents/general-implementation-agent.md --
#   the contract's authoritative home: the full prose block the bullet pair below is condensed
#   from. Deliberately not edited to carry the condensed copy of its own source text.
#   lean/agents/lean-implementation-agent.md now carries the canonical bullet pair verbatim and
#   is IN this in-scope array below -- it is no longer excluded. Its prior exclusion reason ("a
#   different legitimate mechanism") no longer applies once it uses the canonical idiom. Its
#   `-hard`-suffixed counterpart is since retired (routing_agents_hard -> hard_contracts
#   migration) and was never itself a separate roster member.
# (c) Re-audit reproduce command (verbatim, so a future auditor can re-derive the set):
#   cd agent-system/extensions && for f in $(find . -name '*implementation*agent.md' | sort); do
#     echo "$(grep -c run_in_background "$f") $(grep -c bounded-build-waiter "$f") $f"; done
# (d) A future agent addition must be added here by applying
#   bounded-build-waiter.md's "Classification Rule" subsection -- this check does not infer scope
#   on its own.
BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS=(
  "books/agents/books-implementation-agent.md"
  "cslib/agents/cslib-implementation-agent.md"
  "cslib/agents/pr-review-implementation-agent.md"
  "email/agents/email-implementation-agent.md"
  "latex/agents/latex-implementation-agent.md"
  "lean/agents/lean-implementation-agent.md"
  "nix/agents/nix-implementation-agent.md"
  "nvim/agents/neovim-implementation-agent.md"
  "python/agents/python-implementation-agent.md"
  "rust/agents/rust-implementation-agent.md"
  "solver/agents/solver-implementation-agent.md"
  "translation/agents/port-implementation-agent.md"
  "typescript/agents/typescript-implementation-agent.md"
  "typst/agents/typst-implementation-agent.md"
  "web/agents/web-implementation-agent.md"
)

check_h_bounded_wait_contract_bullet() {
  echo ""
  echo "--- Check H: bounded-wait contract bullet presence ---"

  if [[ ! -f "$BOUNDED_WAIT_FRAGMENT" ]]; then
    log_fail "Check H: canonical fragment not found at ${BOUNDED_WAIT_FRAGMENT#"$REPO_ROOT"/} -- cannot verify bullet text"
    return
  fi

  # Extract both anchors from the fragment's fenced "Copy this exact pointer text" block.
  local expected_must expected_mustnot
  expected_must="$(grep -F 'the MUST half: canonical idiom, foreground preference' "$BOUNDED_WAIT_FRAGMENT" | head -n1)"
  expected_mustnot="$(grep -F 'the MUST NOT half: no background/Monitor wait, no ending the turn unresolved' "$BOUNDED_WAIT_FRAGMENT" | head -n1)"
  if [[ -z "$expected_must" || -z "$expected_mustnot" ]]; then
    log_fail "Check H: could not extract bullet text from fragment file"
    return
  fi

  for rel in "${BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope agent file not found"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "$expected_must" "$f" && grep -qF "$expected_mustnot" "$f"; then
      log_pass "$rel: carries the bounded-wait contract bullet pair"
    else
      log_fail "$rel: missing the bounded-wait MUST/MUST-NOT bullet pair (expected text from $(rel_path "$BOUNDED_WAIT_FRAGMENT"))"
    fi
  done
}

# ── Check I: heartbeat-mechanization adoption (advisory) ────────────────────────────────────
# Piece 1 of the honest-session-liveness task diagnosed the per-task heartbeat mechanism
# (heartbeat_after_phase_transition()/phase_heartbeat_pulse() -- see
# context/patterns/task-lock.md's "Heartbeat Coverage Is Per-Caller, Not Repo-Wide" section) as
# correctly wired but reached only when update-phase-status.sh is actually invoked. That gap is
# now closed SYSTEM-WIDE by a dispatch-boundary pulse (orchestrate-build-dispatch.sh /
# orchestrate-cycle-postflight.sh), independent of any individual agent's own prose -- so a
# FAIL here would be about regressing visibility of a per-agent adoption gap, never about an
# actual liveness blind spot (that blind spot is already closed). This check exists purely to
# keep the residual per-agent gap VISIBLE and NON-REGRESSING without turning Gate 6 (this
# script) red for the 13 known offenders recorded below.
#
# Reuses Check G's already-curated OWNERSHIP_IN_SCOPE_RELATIVE_PATHS (the authoritative set of
# phase-heading-owning agent contracts) rather than re-deriving the agent set -- exactly as this
# file's own Check G/H headers instruct future checks to do.
#
# MIGRATION INVENTORY (dated; re-derive via the Check G reproduce command in
# context/patterns/task-lock.md's "Heartbeat Coverage Is Per-Caller, Not Repo-Wide" section:
#   cd agent-system/extensions && for rel in "${OWNERSHIP_IN_SCOPE_RELATIVE_PATHS[@]}"; do
#     printf '%s %s\n' "$(grep -c update-phase-status.sh "$rel" 2>/dev/null || echo 0)" "$rel"
#   done
# ). Recorded 2026-10-08: 13 of the 14 in-scope agents do not invoke update-phase-status.sh.
# PROMOTION CONDITION: once an inventoried agent's own file is migrated to call
# update-phase-status.sh (or is otherwise removed from OWNERSHIP_IN_SCOPE_RELATIVE_PATHS), drop
# it from this list -- a dated entry remaining here after its own migration lands would mask a
# regression (a re-introduced gap in that specific file) behind a stale WARN instead of a FAIL.
#
# books/agents/books-implementation-agent.md was appended to this inventory, not to the
# 2026-10-08 dated set, when a later curated-array coverage-gap closure registered it in
# OWNERSHIP_IN_SCOPE_RELATIVE_PATHS for Check G: it uses the same raw Edit-tool phase-heading
# mechanics the other inventoried agents use (grep for "update-phase-status.sh" is 0), and the
# same dispatch-boundary pulse (orchestrate-build-dispatch.sh/orchestrate-cycle-postflight.sh)
# already covers its heartbeat independently of this per-agent invocation. This is the identical
# pre-existing shape as the other 13 entries, not a new gap introduced by the registration --
# hence WARN via this inventory, not FAIL. Its `-hard`-suffixed counterpart, appended alongside
# it by that same closure, is since retired (routing_agents_hard -> hard_contracts migration).
HEARTBEAT_ADOPTION_MIGRATION_INVENTORY_DATED_20261008=(
  "cslib/agents/cslib-implementation-agent.md"
  "founder/agents/founder-implement-agent.md"
  "latex/agents/latex-implementation-agent.md"
  "lean/agents/lean-implementation-agent.md"
  "nix/agents/nix-implementation-agent.md"
  "nvim/agents/neovim-implementation-agent.md"
  "python/agents/python-implementation-agent.md"
  "rust/agents/rust-implementation-agent.md"
  "solver/agents/solver-implementation-agent.md"
  "typst/agents/typst-implementation-agent.md"
  "web/agents/web-implementation-agent.md"
  "books/agents/books-implementation-agent.md"
)

_heartbeat_adoption_is_inventoried() {
  local rel="$1" entry
  for entry in "${HEARTBEAT_ADOPTION_MIGRATION_INVENTORY_DATED_20261008[@]}"; do
    [[ "$entry" == "$rel" ]] && return 0
  done
  return 1
}

check_i_heartbeat_mechanization_adoption() {
  echo ""
  echo "--- Check I: heartbeat-mechanization adoption (advisory) ---"

  for rel in "${OWNERSHIP_IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope agent file not found"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "update-phase-status.sh" "$f"; then
      log_pass "$rel: invokes update-phase-status.sh (mechanized heartbeat directly reachable)"
    elif _heartbeat_adoption_is_inventoried "$rel"; then
      log_warn "$rel: does not invoke update-phase-status.sh (recorded migration inventory, dated 2026-10-08 -- dispatch-boundary pulse in orchestrate-build-dispatch.sh/orchestrate-cycle-postflight.sh already covers this agent's heartbeat; see context/patterns/task-lock.md)"
    else
      log_fail "$rel: missing update-phase-status.sh invocation and NOT on the recorded migration inventory -- a newly added phase-heading-owning agent has reintroduced the heartbeat-adoption gap this check exists to catch"
    fi
  done
}

# ── Check J: section-scoped handoff `artifacts` requirement presence ───────────────────────
# Check F (above) is WHOLE-FILE: has_artifacts_object_shape greps the entire file for an
# "artifacts" occurrence, so it cannot distinguish a correct `.return-meta.json` Stage 7 section
# from a broken `.orchestrator-handoff.json` Stage 5 section -- a file can carry a perfect
# Check-F-passing `.return-meta.json` artifacts template while its separate handoff-writing
# section omits `artifacts` entirely. This is exactly the measured incident this check exists to
# catch: lean-implementation-hard-agent.md passed Check F (its Stage 7 .return-meta.json section
# is correct) while its Stage 5 .orchestrator-handoff.json section had no `artifacts` key at all.
#
# Section bounding: locates the first heading (any `#+` level) matching either live heading
# form -- a quoted `` `.orchestrator-handoff.json` `` filename, or `Wrap-Up` -- and bounds the
# section to the next heading of the SAME OR HIGHER level (fewer-or-equal `#` characters), or
# end of file. A heading containing "never write one" marks a research-agent non-writer
# contract and is skipped (not failed) -- these files are never expected to carry the
# requirement at all; see context/contracts/wrap-up.md's Outcome Channels section.
#
# Detection predicate accepts EITHER statement form actually in use (measured during planning:
# 44 of 45 writers state the requirement in prose; only cslib-implementation-hard-agent.md
# carries a literal JSON `artifacts` block) -- never an exact-sentence match, and never
# has_artifacts_object_shape unmodified (it requires the quoted `"artifacts"` KEY, which the
# dominant prose form never has):
#   - prose shape triple: `{type, path, summary}` (comma/space-tolerant)
#   - quoted JSON object keys: `"type":`, `"path":`, AND `"summary":` all present in the window
#
# A writer whose file mentions `.orchestrator-handoff.json` but has no heading matching either
# live form is a HEADING-DRIFT case and FAILS loudly -- never silently skipped -- so a future
# writer that introduces a third heading phrasing surfaces as a failure instead of a silent pass.

# Locates the bounded handoff-writing section of $1. On a recognized writer heading, sets the
# globals CHECK_J_START/CHECK_J_END (1-indexed, inclusive line range of the section BODY,
# excluding the heading line itself) and returns 0. Returns 1 if no heading matching either live
# form exists at all (heading drift). Returns 2 if the matching heading is a "never write one"
# non-writer heading (skip, not fail). Always called inside an `if`, per this file's existing
# has_artifacts_object_shape precedent, so a non-zero return never trips `set -e`.
_check_j_locate_handoff_section() {
  local f="$1"
  local heading_line heading_text heading_level total next_line

  heading_line="$(grep -nE '^#+.*(`\.orchestrator-handoff\.json`|Wrap-Up)' "$f" | head -n1 | cut -d: -f1)"
  if [[ -z "$heading_line" ]]; then
    return 1
  fi

  heading_text="$(sed -n "${heading_line}p" "$f")"
  if grep -qF 'never write one' <<<"$heading_text"; then
    return 2
  fi

  heading_level="$(grep -oE '^#+' <<<"$heading_text" | head -n1 | tr -d '\n' | wc -c)"
  total="$(wc -l < "$f")"
  next_line="$(awk -v s="$heading_line" -v lvl="$heading_level" '
    NR > s && /^#+/ {
      match($0, /^#+/)
      if (RLENGTH <= lvl) { print NR; exit }
    }
  ' "$f")"

  CHECK_J_START=$((heading_line + 1))
  if [[ -z "$next_line" ]]; then
    CHECK_J_END="$total"
  else
    CHECK_J_END=$((next_line - 1))
  fi
  return 0
}

# Returns 0 if the bounded window $2-$3 of file $1 states the artifacts requirement (either
# accepted form), 1 otherwise.
_check_j_section_has_artifacts_requirement() {
  local f="$1" start="$2" end="$3"
  local window
  window="$(sed -n "${start},${end}p" "$f")"
  grep -qF 'artifacts' <<<"$window" || return 1
  if grep -qE '\{[[:space:]]*type,[[:space:]]*path,[[:space:]]*summary[[:space:]]*\}' <<<"$window"; then
    return 0
  fi
  if grep -qE '"type"[[:space:]]*:' <<<"$window" \
     && grep -qE '"path"[[:space:]]*:' <<<"$window" \
     && grep -qE '"summary"[[:space:]]*:' <<<"$window"; then
    return 0
  fi
  return 1
}

# Derivation criterion (what makes the handoff-writing section NECESSARY, not what the file
# happens to mention today): an agent that writes, or is contractually expected to write,
# `.orchestrator-handoff.json` under `orchestrator_mode`. Check J now iterates EVERY
# dispatchable agent with no content pre-filter and FAILs by name on any file that is neither a
# recognized writer (_check_j_locate_handoff_section returns 0 or 1), nor a "never write one"
# research-agent contract (return 2), nor listed below. This array records the EXCLUDED-style
# exceptions -- never the inclusions -- matching this file's own established precedent
# (EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS, EXCLUDED_ARTIFACTS_TEMPLATE_RELATIVE_PATHS,
# CHECK_G_EXCLUDED_RELATIVE_PATHS/CHECK_M_EXCLUDED_RELATIVE_PATHS) over a frontmatter-declared
# opt-in or a separate registry file, neither of which has precedent in this file.
#
# Re-audit reproduce command (verbatim, so a future auditor can re-derive the set): confirm each
# entry below is invoked ONLY via the forked-subagent pattern from inside another skill or agent
# and never reaches a `skill-orchestrate` `dispatch[]`/`aux_dispatch[]` row (grep the skills/
# agents tree for the file's own agent name used as a Task-tool/Agent-tool `subagent_type`
# rather than as a `routing_agents`/dispatch-table entry), AND that the file carries zero
# `.orchestrator-handoff.json` mentions and zero recognized writer heading:
#   for f in "${CHECK_J_EXCLUDED_RELATIVE_PATHS[@]}"; do
#     echo "$(grep -c '.orchestrator-handoff.json' "$AGENTS_ROOT/../../${f#agent-system/extensions/}" 2>/dev/null) $f"
#   done
#
# MUST NOT: do not derive this set from docs/architecture/handoff-schema.md's role-named
# "Handoff Writers" table -- the founder/present extensions route additional per-task-type
# terminal and plan agents through the same orchestrator_mode-gated writer contract via other
# paths, and those files are correctly IN scope (not listed here). MUST NOT: do not introduce a
# filename glob as this check's universe -- enumerate_dispatchable_agents() stays the sole
# source of the population.
CHECK_J_EXCLUDED_RELATIVE_PATHS=(
  # Invoked only via the forked-subagent pattern (Task/Agent-tool dispatch from inside another
  # skill or agent); never reached through a skill-orchestrate dispatch[]/aux_dispatch[] row, so
  # orchestrator_mode never applies and no handoff-writing section is ever required.
  "agent-system/extensions/core/agents/code-reviewer-agent.md"
  "agent-system/extensions/core/agents/meta-builder-agent.md"
  "agent-system/extensions/core/agents/spawn-agent.md"
  "agent-system/extensions/cslib/agents/cslib-vet-agent.md"
  "agent-system/extensions/filetypes/agents/document-agent.md"
  "agent-system/extensions/literature/agents/literature-agent.md"
  "agent-system/extensions/present/agents/pptx-assembly-agent.md"
  "agent-system/extensions/present/agents/slide-critic-agent.md"
  # core/agents/scout-agent.md: dispatched directly from /review's own command body via the
  # Agent tool; never reached through a skill-orchestrate dispatch[]/aux_dispatch[] row, so
  # orchestrator_mode never applies and no handoff-writing section is ever required.
  "agent-system/extensions/core/agents/scout-agent.md"
  # core/agents/scribe-agent.md: the one entry in this array actually reached via an
  # aux_dispatch[] row (kind=scribe-pass), not the pure forked-subagent pattern the other
  # entries above use -- a genuine departure from this array's stated re-audit test ("never
  # reaches a dispatch[]/aux_dispatch[] row"). It is still correctly excluded because EVERY
  # aux_dispatch[] row of EVERY kind (drift-inspection, blocker-research, plan-revision,
  # divergence-audit, probe, and now scribe-pass) fixes orchestrator_mode: false
  # unconditionally at construction (see orchestrate-cycle-plan.sh's aux-emission section,
  # both the dry-run and live row-building blocks) -- so the underlying property this array
  # exists to record ("orchestrator_mode never applies to this file") holds here by a different
  # mechanism than its siblings, not a weaker one. scribe-agent's other dispatch path
  # (skill-scribe's own direct Agent-tool fork for /scribe N) is the ordinary forked-subagent
  # pattern its siblings use.
  "agent-system/extensions/core/agents/scribe-agent.md"
)

is_excluded_from_check_j() {
  local rel="$1"
  local ex
  for ex in "${CHECK_J_EXCLUDED_RELATIVE_PATHS[@]}"; do
    [[ "$rel" == "$ex" ]] && return 0
  done
  return 1
}

# Closes the exclusion array's OWN inverted drift direction: an entry that goes stale (the file
# is renamed/deleted, or the agent later becomes a real handoff writer) must be a FAIL, not a
# silent permanent skip -- the complementary half of the drift hazard to Phase 1's "unregistered
# qualifying agent fails loudly by construction" half.
#
# Two staleness conditions, both FAIL:
#   (a) the entry names a path that does not exist under $REPO_ROOT;
#   (b) the file exists and now carries a recognized (non-"never write one") handoff-writing
#       heading -- the recorded exception is no longer true, and the file must be removed from
#       the array so Check J's main loop checks it on its merits.
#
# SCOPING, to avoid firing spuriously inside a narrow fixture/test $REPO_ROOT tree that
# legitimately contains only a subset of the real agent files (e.g.
# test-lint-agent-contracts-handoff-section.sh's scratch tree, which creates only
# core/{context,docs,scripts} and fixture/agents/, never core/agents/ itself): an entry is only
# evaluated if its extension's own `agents/` directory exists in THIS tree
# ($AGENTS_ROOT/<ext>/agents). If that directory is absent, this tree simply does not model that
# extension's agent population at all, and the entry is silently not evaluated here -- not
# treated as stale. This is a per-extension-directory presence guard, not a per-file one: once
# an extension's `agents/` directory exists in a tree (as Phase 3's case (c) fixture does for
# `core/agents/`), every entry under that extension IS evaluated on its merits.
_check_j_sweep_stale_exclusions() {
  local ex rest ext agents_dir full
  for ex in "${CHECK_J_EXCLUDED_RELATIVE_PATHS[@]}"; do
    rest="${ex#agent-system/extensions/}"
    ext="${rest%%/*}"
    agents_dir="$AGENTS_ROOT/$ext/agents"
    [[ -d "$agents_dir" ]] || continue
    full="$REPO_ROOT/$ex"
    if [[ ! -f "$full" ]]; then
      log_fail "Check J: CHECK_J_EXCLUDED_RELATIVE_PATHS entry '$ex' names a path that no longer exists under \$REPO_ROOT -- correct or remove this entry"
      continue
    fi
    if _check_j_locate_handoff_section "$full"; then
      log_fail "Check J: CHECK_J_EXCLUDED_RELATIVE_PATHS entry '$ex' now carries a recognized handoff-writing section heading -- the recorded exception no longer holds; remove this entry from CHECK_J_EXCLUDED_RELATIVE_PATHS so the file is checked on its merits"
    fi
  done
}

check_j_handoff_section_artifacts() {
  echo ""
  echo "--- Check J: section-scoped handoff artifacts requirement presence ---"

  _check_j_sweep_stale_exclusions

  local any_writer=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    local rel
    rel="$(rel_path "$f")"

    if is_excluded_from_check_j "$rel"; then
      log_info "Check J: $rel is a recorded exclusion in CHECK_J_EXCLUDED_RELATIVE_PATHS (invoked only via the forked-subagent pattern, never reaches a skill-orchestrate dispatch row) -- skipped"
      continue
    fi

    log_info "Checking $rel"

    if _check_j_locate_handoff_section "$f"; then
      any_writer=true
      if _check_j_section_has_artifacts_requirement "$f" "$CHECK_J_START" "$CHECK_J_END"; then
        log_pass "$rel: handoff-writing section states the artifacts requirement"
      else
        log_fail "$rel: handoff-writing section (lines ${CHECK_J_START}-${CHECK_J_END}) does not state the artifacts requirement (neither the {type, path, summary} prose shape nor quoted JSON type/path/summary keys found) -- a dispatched agent reading only this section would not learn the requirement before writing"
      fi
    else
      local loc_status=$?
      if [[ "$loc_status" -eq 2 ]]; then
        log_info "Check J: $rel is a 'never write one' non-writer contract -- skipped"
      else
        any_writer=true
        if grep -qF '.orchestrator-handoff.json' "$f"; then
          log_fail "$rel: mentions .orchestrator-handoff.json but has no heading matching either recognized handoff-writing section form (quoted \`.orchestrator-handoff.json\` or 'Wrap-Up') -- heading drift, cannot verify the artifacts requirement reaches this writer"
        else
          log_fail "$rel: is a required handoff writer (dispatchable agent, not a recorded exclusion, not a 'never write one' research-agent contract) with no handoff-writing section at all -- add the section, or if this agent genuinely never writes .orchestrator-handoff.json under orchestrator_mode, record a justified exception in CHECK_J_EXCLUDED_RELATIVE_PATHS"
        fi
      fi
    fi
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_writer" == false ]]; then
    log_fail "Check J: no handoff-writing agents found under $AGENTS_ROOT"
  else
    log_pass "Check J: scanned all handoff-writing agent sections for the artifacts requirement"
  fi
}

# ── Check K: detach-then-await-a-notification antipattern (absence check) ──────────────────
# Check H (above) verifies PRESENCE of the canonical bounded-wait bullet pair, scoped to its own
# curated in-scope list. This check answers a different question: ABSENCE of a contradicting
# instruction, across every dispatchable agent contract (not Check H's narrower list) -- the gap
# Check H's presence-only design leaves open. A file can pass Check H while still instructing a
# dispatched agent to background a build and then wait for the harness's completion
# notification, which is the exact antipattern the MUST NOT bullet forbids, written down as a
# literal instruction rather than merely left unforbidden.
#
# All four anchor values (the notification phrase, the two backgrounding phrases, and the
# prohibitive-marker pattern) are read from
# context/patterns/bounded-build-waiter.md's "Forbidden-Shape Lint Anchor" subsection at
# runtime, never hardcoded here -- the same read-from-fragment discipline Checks C, F, G, and H
# already follow.
#
# PREDICATE: FAIL a file iff the notification phrase and either backgrounding phrase occur
# within a small window of each other (wide enough to span one word-wrapped markdown sentence or
# list-item paragraph) AND that same window carries none of the prohibitive-marker pattern. A
# window carrying a prohibitive marker ("MUST NOT", "never ", "forbidden", "prohibited") PASSes
# regardless of proximity -- this is what keeps the canonical prose homes (this pattern
# document's own anchor block, and general-implementation-agent.md's MUST/MUST NOT prose) from
# self-tripping: both carry the notification phrase and a background phrase in the same file,
# always inside a sentence stating the prohibition, never an instruction to perform it.
#
# CURATED EXCLUSIONS, not a widened predicate: this array is currently EMPTY. The two Lean
# implementation-agent contracts previously recorded here (lean-implementation-agent.md,
# lean-implementation-hard-agent.md) instructed this shape as a domain-adapted,
# already-owned mechanism routed through lake-build-guard.sh; that time-boxed exclusion's own
# REMOVAL CONDITION has been discharged -- both files now use the foreground/bounded-wait idiom
# instead of a background-then-await-notification instruction, so Check K evaluates them on
# their own merits like every other dispatchable agent contract. The
# `is_excluded_from_await_notification` helper and this (now empty) array stay in place so a
# future, differently-reasoned exclusion has a home; a stale exclusion left in place after its
# own migration would mask a reintroduced violation behind a silent skip instead of a FAIL, which
# is exactly what discharging it on schedule prevents. Reproduce the occurrence set before adding
# a new entry:
#   grep -rc 'completion notification' agent-system/extensions/*/agents/*.md
CHECK_K_EXCLUDED_RELATIVE_PATHS=(
)

is_excluded_from_await_notification() {
  local rel="$1"
  local ex
  for ex in "${CHECK_K_EXCLUDED_RELATIVE_PATHS[@]}"; do
    [[ "$rel" == "$ex" ]] && return 0
  done
  return 1
}

# Returns 0 (violation found) if file $1 pairs a backgrounding phrase with the notification
# phrase inside a shared window and that window carries no prohibitive marker; 1 otherwise.
# Scans only the (few) lines actually matching a backgrounding phrase, not every line, since a
# violation always anchors on an instruction to background something.
_check_k_file_has_violation() {
  local f="$1" notif="$2" bg1="$3" bg2="$4" prohibitive="$5"
  local window_after=6 window_before=2
  local total bg_lines i start end window
  total="$(wc -l < "$f")"
  bg_lines="$(grep -nF -e "$bg1" -e "$bg2" "$f" 2>/dev/null | cut -d: -f1)"
  [[ -z "$bg_lines" ]] && return 1
  while IFS= read -r i; do
    [[ -z "$i" ]] && continue
    start=$(( i - window_before ))
    [[ "$start" -lt 1 ]] && start=1
    end=$(( i + window_after ))
    [[ "$end" -gt "$total" ]] && end="$total"
    # Join with spaces, not newlines (the notification phrase is routinely word-wrapped across
    # two physical markdown lines, "...completion\nnotification before...", and grep -F never
    # matches a literal string across an embedded newline), then squeeze runs of whitespace down
    # to one space -- the continuation line's own leading indentation would otherwise leave
    # several spaces between the two joined words where the literal phrase expects exactly one.
    window="$(sed -n "${start},${end}p" "$f" | tr '\n' ' ' | tr -s '[:space:]' ' ')"
    if grep -qF "$notif" <<<"$window" && ! grep -qE "$prohibitive" <<<"$window"; then
      return 0
    fi
  done <<<"$bg_lines"
  return 1
}

check_k_await_notification_antipattern() {
  echo ""
  echo "--- Check K: detach-then-await-a-notification antipattern (absence check) ---"

  if [[ ! -f "$BOUNDED_WAIT_FRAGMENT" ]]; then
    log_fail "Check K: canonical fragment not found at ${BOUNDED_WAIT_FRAGMENT#"$REPO_ROOT"/} -- cannot verify forbidden-shape anchors"
    return
  fi

  local notif_phrase bg_phrase_1 bg_phrase_2 prohibitive_pattern
  notif_phrase="$(grep '^NOTIFICATION_PHRASE: ' "$BOUNDED_WAIT_FRAGMENT" | head -n1 | sed 's/^NOTIFICATION_PHRASE: //')"
  bg_phrase_1="$(grep '^BACKGROUND_PHRASE_1: ' "$BOUNDED_WAIT_FRAGMENT" | head -n1 | sed 's/^BACKGROUND_PHRASE_1: //')"
  bg_phrase_2="$(grep '^BACKGROUND_PHRASE_2: ' "$BOUNDED_WAIT_FRAGMENT" | head -n1 | sed 's/^BACKGROUND_PHRASE_2: //')"
  prohibitive_pattern="$(grep '^PROHIBITIVE_MARKER_PATTERN: ' "$BOUNDED_WAIT_FRAGMENT" | head -n1 | sed 's/^PROHIBITIVE_MARKER_PATTERN: //')"

  if [[ -z "$notif_phrase" || -z "$bg_phrase_1" || -z "$bg_phrase_2" || -z "$prohibitive_pattern" ]]; then
    log_fail "Check K: could not extract one or more anchor lines from $(rel_path "$BOUNDED_WAIT_FRAGMENT")"
    return
  fi

  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    local rel
    rel="$(rel_path "$f")"
    if is_excluded_from_await_notification "$rel"; then
      log_info "Check K: $rel is a recorded exclusion (domain-adapted lake-build-guard.sh background path) -- skipped"
      continue
    fi
    log_info "Checking $rel"
    if _check_k_file_has_violation "$f" "$notif_phrase" "$bg_phrase_1" "$bg_phrase_2" "$prohibitive_pattern"; then
      log_fail "$rel: pairs a backgrounding instruction with a wait-for-notification instruction, with no prohibitive marker nearby -- this is the detach-then-await-a-notification antipattern bounded-build-waiter.md forbids (see its Forbidden-Shape Lint Anchor subsection)"
    else
      log_pass "$rel: no unguarded detach-then-await-a-notification pairing found"
    fi
  done < <(enumerate_dispatchable_agents)
}

# ── Check L: modified_files MUST-DO bullet pair presence ───────────────────────────────────
# In-scope set per context/contracts/modified-files-bullet.md's classification rule (the
# thirteen implementation agents that never mentioned `modified_files` prior to this check's
# rollout). This is a curated, path-relative list, exactly as Check C's IN_SCOPE_RELATIVE_PATHS
# and Check G's OWNERSHIP_IN_SCOPE_RELATIVE_PATHS are curated. The four already-compliant agents
# (general, email, nix, neovim) are deliberately absent -- they document the constraint in their
# own pointer-style or progress-file-sum wording, authored before this fragment existed, and
# converting that wording to this fragment's literal form is a uniformity decision with no
# defect behind it (see the fragment's own Classification Rule section). A future agent addition
# that should carry both lines must be added to this list by a human/agent applying the same
# classification rule; this check does not infer scope on its own.
MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS=(
  "books/agents/books-implementation-agent.md"
  "cslib/agents/cslib-implementation-agent.md"
  "cslib/agents/pr-review-implementation-agent.md"
  "latex/agents/latex-implementation-agent.md"
  "lean/agents/lean-implementation-agent.md"
  "python/agents/python-implementation-agent.md"
  "rust/agents/rust-implementation-agent.md"
  "solver/agents/solver-implementation-agent.md"
  "translation/agents/port-implementation-agent.md"
  "typescript/agents/typescript-implementation-agent.md"
  "typst/agents/typst-implementation-agent.md"
  "web/agents/web-implementation-agent.md"
)

check_l_modified_files_bullet() {
  echo ""
  echo "--- Check L: modified_files MUST-DO bullet pair presence ---"

  if [[ ! -f "$MODIFIED_FILES_FRAGMENT" ]]; then
    log_fail "Check L: canonical fragment not found at ${MODIFIED_FILES_FRAGMENT#"$REPO_ROOT"/} -- cannot verify bullet text"
    return
  fi

  # Extract both canonical lines from the fragment's fenced code blocks, each identified by a
  # distinctive anchor substring, never hardcoded independently of the fragment.
  local expected_bullet expected_track
  expected_bullet="$(grep -F 'Emit the top-level `modified_files` field' "$MODIFIED_FILES_FRAGMENT" | head -n1)"
  expected_track="$(grep -F 'Track on write: at the moment of every' "$MODIFIED_FILES_FRAGMENT" | head -n1)"
  if [[ -z "$expected_bullet" || -z "$expected_track" ]]; then
    log_fail "Check L: could not extract one or both canonical lines from fragment file"
    return
  fi

  for rel in "${MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope agent file not found"
      continue
    fi
    log_info "Checking $rel"
    local has_bullet=false has_track=false has_json_key=false
    grep -qF "$expected_bullet" "$f" && has_bullet=true
    grep -qF "$expected_track" "$f" && has_track=true
    grep -qE '"modified_files"[[:space:]]*:' "$f" && has_json_key=true

    if [[ "$has_bullet" == false || "$has_track" == false ]]; then
      log_fail "$rel: missing the modified_files MUST-DO bullet pair"
    elif [[ "$has_json_key" == false ]]; then
      log_fail "$rel: missing a \"modified_files\" key"
    else
      log_pass "$rel: carries the modified_files bullet pair"
    fi
  done
}

# ── Check P: dispatch-freshness-precheck paragraph presence ────────────────────────────────
# Scans EVERY dispatchable agent (enumerate_dispatchable_agents, same universal scan as Check F),
# not a curated in-scope list -- the classification rule in
# context/contracts/dispatch-freshness-precheck.md is "every real receiver of an
# orchestrator-minted dispatch_seq", which is everything EXCEPT the small recorded exclusion set
# below, mirroring Check F's own "recorded exclusion" mechanism rather than inventing a new skip
# shape. Recorded exclusions: dispatchable agents that never receive an orchestrator-minted
# dispatch_seq at all, confirmed by reading each file's full dispatch and terminal-metadata
# behavior (zero occurrences of "dispatch_seq" anywhere in the file), not inferred from the
# absence of a "## Dispatch File" header alone:
#   - core/agents/code-reviewer-agent.md, core/agents/roadmap-agent.md, core/agents/scout-agent.md:
#     console-only bullet-summary return, no file-based metadata exchange at all (same
#     justification Check F's own exclusion list already gives these three).
#   - core/agents/meta-builder-agent.md, core/agents/spawn-agent.md,
#     cslib/agents/cslib-vet-agent.md, filetypes/agents/document-agent.md,
#     literature/agents/literature-agent.md, present/agents/pptx-assembly-agent.md,
#     present/agents/slide-critic-agent.md: dispatched directly by their own skill via the Agent
#     tool rather than through skill-orchestrate's dispatch table, so no orchestrator-minted
#     dispatch_seq ever reaches them.
# core/agents/reviser-agent.md is NOT excluded -- it is the one receiver with no "## Dispatch
# File" header, carrying the paragraph hand-placed elsewhere in its own body (see that fragment's
# Placement section); this check's whole-file grep finds it there identically to every other
# in-scope agent.
EXCLUDED_DISPATCH_FRESHNESS_PRECHECK_RELATIVE_PATHS=(
  "agent-system/extensions/core/agents/code-reviewer-agent.md"
  "agent-system/extensions/core/agents/roadmap-agent.md"
  "agent-system/extensions/core/agents/scout-agent.md"
  "agent-system/extensions/core/agents/meta-builder-agent.md"
  "agent-system/extensions/core/agents/spawn-agent.md"
  "agent-system/extensions/cslib/agents/cslib-vet-agent.md"
  "agent-system/extensions/filetypes/agents/document-agent.md"
  "agent-system/extensions/literature/agents/literature-agent.md"
  "agent-system/extensions/present/agents/pptx-assembly-agent.md"
  "agent-system/extensions/present/agents/slide-critic-agent.md"
  # core/agents/scribe-agent.md: never reaches the orchestrator's main per-task dispatch file
  # (no dispatch_start_ts-anchored freshness precheck obligation applies to either of its two
  # dispatch paths -- see its own matching Check J exclusion entry above for why).
  "agent-system/extensions/core/agents/scribe-agent.md"
)

is_excluded_from_dispatch_freshness_precheck() {
  local rel="$1"
  local ex
  for ex in "${EXCLUDED_DISPATCH_FRESHNESS_PRECHECK_RELATIVE_PATHS[@]}"; do
    [[ "$rel" == "$ex" ]] && return 0
  done
  return 1
}

check_p_dispatch_freshness_precheck() {
  echo ""
  echo "--- Check P: dispatch-freshness-precheck paragraph presence ---"

  if [[ ! -f "$DISPATCH_FRESHNESS_PRECHECK_FRAGMENT" ]]; then
    log_fail "Check P: canonical fragment not found at ${DISPATCH_FRESHNESS_PRECHECK_FRAGMENT#"$REPO_ROOT"/} -- cannot verify paragraph text"
    return
  fi

  # Extract the paragraph from the fragment's fenced code block at runtime -- never hardcoded
  # here, mirroring Check C/G/L's own read-from-fragment mechanism.
  local expected
  expected="$(grep -F 'Before anything else -- including this agent' "$DISPATCH_FRESHNESS_PRECHECK_FRAGMENT" | head -n1)"
  if [[ -z "$expected" ]]; then
    log_fail "Check P: could not extract the precheck paragraph from fragment file"
    return
  fi

  local any_agent=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    any_agent=true
    local rel
    rel="$(rel_path "$f")"
    if is_excluded_from_dispatch_freshness_precheck "$rel"; then
      log_info "Check P: $rel is a recorded exclusion (never receives an orchestrator-minted dispatch_seq) -- skipped"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "$expected" "$f"; then
      log_pass "$rel: carries the dispatch-freshness-precheck paragraph"
    else
      log_fail "$rel: missing the dispatch-freshness-precheck paragraph (expected text from $(rel_path "$DISPATCH_FRESHNESS_PRECHECK_FRAGMENT"))"
    fi
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_agent" == false ]]; then
    log_fail "Check P: no dispatchable agents found under $AGENTS_ROOT"
  else
    log_pass "Check P: scanned all dispatchable agents for the dispatch-freshness-precheck paragraph"
  fi
}

# ── Check Q: research-route-rubric reference presence ──────────────────────────────────────
# WHAT THIS VERIFIES: that every in-scope `*research*agent.md` carries the verbatim canonical
# agent-facing paragraph from context/contracts/research-route-rubric.md (the one defining the
# `next` route-verdict emission requirement on a completed research round).
#
# The population is DERIVED from the glob (`_check_n_enumerate '*research*agent.md'`), never a
# second, hand-curated in-scope array independent of it -- unlike Check M's
# BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS, which is curated because bounded-wait scope
# depends on a per-file tool-grant judgment call the filename alone cannot encode. The
# route-verdict requirement has no such judgment call: it applies to every research-round agent
# uniformly, with exactly two structural exceptions (below), so a derived population cannot
# drift out of sync with itself -- the same reasoning Check O's own header already records for
# itself. Consequently Check N's completeness net needs no fourth net for this check: deriving
# from the same glob both checks already enumerate makes a parallel hand-curated array
# redundant, not merely risky.
#
# Recorded exclusions (both structural, not a judgment call): `deck-research-agent.md` and
# `slides-research-agent.md` each document a `delegation_path` whose `[1]` element is
# `deck`/`slides`, never `research` -- validate-return-meta.sh's Check 8 (research-round `next`
# presence requirement) structurally never fires for either, and a `next` either one emitted
# anyway would already be rejected by that validator's Check 7 wrong-phase rule, independently
# of this lint. See context/contracts/research-route-rubric.md's "Scope and Recorded
# Exclusions" section for the same reasoning stated from the contract's own side.
CHECK_Q_EXCLUDED_RELATIVE_PATHS=(
  # Documented delegation_path[1] is "deck", not "research" -- validate-return-meta.sh's
  # research-round gate never fires for this file; a next it emitted would be rejected by that
  # validator's existing wrong-phase rule regardless.
  "founder/agents/deck-research-agent.md"
  # Documented delegation_path[1] is "slides", not "research" -- same reasoning as above.
  "present/agents/slides-research-agent.md"
)

check_q_research_route_rubric_reference() {
  echo ""
  echo "--- Check Q: research-route-rubric reference presence ---"

  if [[ ! -f "$RESEARCH_ROUTE_RUBRIC_FRAGMENT" ]]; then
    log_fail "Check Q: canonical fragment not found at ${RESEARCH_ROUTE_RUBRIC_FRAGMENT#"$REPO_ROOT"/} -- cannot verify paragraph text"
    return
  fi

  # Extract the anchor substring from the fragment's fenced paragraph at runtime, exactly as
  # Check C/G/L/O/P already do -- never a hardcoded copy independent of the fragment. The
  # trailing `|| true` is load-bearing under this script's `set -euo pipefail`: without it, a
  # fragment that genuinely lacks the anchor makes `grep -F` exit non-zero, `pipefail`
  # propagates that through `| head -n1` (which itself exits 0), and `set -e` would abort the
  # whole script on the assignment instead of letting the very next `if [[ -z "$expected" ]]`
  # guard handle it -- the identical rationale Check O's own comment records.
  local expected
  expected="$(grep -F 'Research Route Verdict: on every completed research round' "$RESEARCH_ROUTE_RUBRIC_FRAGMENT" | head -n1 || true)"
  if [[ -z "$expected" ]]; then
    log_fail "Check Q: could not extract the canonical paragraph anchor from $(rel_path "$RESEARCH_ROUTE_RUBRIC_FRAGMENT")"
    return
  fi

  # Stale-exclusion guard, mirroring Check J's own: each exclusion entry must still name an
  # existing file, and must NOT carry the anchor -- if it now does, the recorded exception no
  # longer holds and the entry must be removed so the file is checked on its merits.
  local ex
  for ex in "${CHECK_Q_EXCLUDED_RELATIVE_PATHS[@]}"; do
    local exf="$AGENTS_ROOT/$ex"
    if [[ ! -f "$exf" ]]; then
      log_fail "Check Q: CHECK_Q_EXCLUDED_RELATIVE_PATHS entry '$ex' names a path that no longer exists under \$AGENTS_ROOT -- correct or remove this entry"
      continue
    fi
    if grep -qF "$expected" "$exf"; then
      log_fail "Check Q: CHECK_Q_EXCLUDED_RELATIVE_PATHS entry '$ex' now carries the research-route-rubric anchor -- the recorded structural exclusion no longer holds; remove this entry so the file is checked on its merits"
    fi
  done

  local any_agent=false
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    any_agent=true
    if _check_n_in_array "$rel" "${CHECK_Q_EXCLUDED_RELATIVE_PATHS[@]}"; then
      log_info "Check Q: $rel is a recorded structural exclusion (delegation_path[1] is not 'research') -- skipped"
      continue
    fi
    local f="$AGENTS_ROOT/$rel"
    log_info "Checking $rel"
    if grep -qF "$expected" "$f"; then
      log_pass "$rel: carries the research-route-rubric canonical paragraph"
    else
      log_fail "$rel: missing the research-route-rubric canonical paragraph (expected text from $(rel_path "$RESEARCH_ROUTE_RUBRIC_FRAGMENT")) -- add the verbatim paragraph plus a next-emission requirement, or if structurally excluded (delegation_path[1] is not 'research'), add to CHECK_Q_EXCLUDED_RELATIVE_PATHS with its own reason"
    fi
  done < <(_check_n_enumerate '*research*agent.md')

  if [[ "$any_agent" == false ]]; then
    log_fail "Check Q: no research agents found under $AGENTS_ROOT"
  fi
}

# ── Check M: bounded-wait research-agent contract bullet presence ──────────────────────────
# (a) Curated, not a filename glob: files matching `*research*agent.md` are added to the
# in-scope set below by applying bounded-build-waiter.md's "Research-Agent Bounded-Wait Scope
# (Measured)" section's classification, not inferred from the filename pattern -- exactly as
# Check H's BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS already works for implementation agents.
# (b) Recorded exclusions and their reasons (12 of the 23 `*research*agent.md` files, all in
# agent-system/extensions/core/context/patterns/bounded-build-waiter.md's "Research-Agent
# Bounded-Wait Scope (Measured)" section, not repeated here):
#   - lean/agents/lean-research-agent.md: the separate sanctioned bounded single-call idiom
#     documented in ../../lean/context/project/lean4/operations/long-builds.md, not an instance
#     of the defect. (Its `-hard`-suffixed counterpart, never itself a member of either this
#     array or the in-scope array below, is since retired -- routing_agents_hard ->
#     hard_contracts migration.)
#   - cslib/agents/pr-review-research-agent.md, epidemiology/agents/epi-research-agent.md,
#     founder/agents/deck-research-agent.md, latex/agents/latex-research-agent.md,
#     present/agents/slides-research-agent.md, typst/agents/typst-research-agent.md,
#     formal/agents/formal-research-agent.md, formal/agents/logic-research-agent.md,
#     formal/agents/math-research-agent.md, formal/agents/physics-research-agent.md: Bash grant
#     is narrowly non-build-shaped (remote-only, file-operations-only, or unrealized boilerplate
#     with zero build/test command actually invoked anywhere in the file).
# (c) Re-audit reproduce command (verbatim, so a future auditor can re-derive the set):
#   cd agent-system/extensions && for f in $(find . -path '*/agents/*research*agent.md' | sort); do
#     echo "$(grep -c 'canonical idiom VERBATIM' "$f") $f"; done
# (d) A future research-agent addition must be classified by bounded-build-waiter.md's
# "Research-Agent Bounded-Wait Scope (Measured)" section's method (tool-grant read plus a
# full-file build-command grep) and added here explicitly -- this check does not infer scope on
# its own.
BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS=(
  "books/agents/books-research-agent.md"
  "core/agents/general-research-agent.md"
  "cslib/agents/cslib-research-agent.md"
  "nix/agents/nix-research-agent.md"
  "nvim/agents/neovim-research-agent.md"
  "python/agents/python-research-agent.md"
  "rust/agents/rust-research-agent.md"
  "solver/agents/solver-research-agent.md"
  "web/agents/web-research-agent.md"
)

check_m_bounded_wait_research_contract_bullet() {
  echo ""
  echo "--- Check M: bounded-wait research-agent contract bullet presence ---"

  if [[ ! -f "$BOUNDED_WAIT_FRAGMENT" ]]; then
    log_fail "Check M: canonical fragment not found at ${BOUNDED_WAIT_FRAGMENT#"$REPO_ROOT"/} -- cannot verify bullet text"
    return
  fi

  # Reuses the identical two fragment anchors Check H extracts -- the research-agent propagation
  # is the same bullet pair, never a second, divergent copy.
  local expected_must expected_mustnot
  expected_must="$(grep -F 'the MUST half: canonical idiom, foreground preference' "$BOUNDED_WAIT_FRAGMENT" | head -n1)"
  expected_mustnot="$(grep -F 'the MUST NOT half: no background/Monitor wait, no ending the turn unresolved' "$BOUNDED_WAIT_FRAGMENT" | head -n1)"
  if [[ -z "$expected_must" || -z "$expected_mustnot" ]]; then
    log_fail "Check M: could not extract bullet text from fragment file"
    return
  fi

  for rel in "${BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS[@]}"; do
    local f="$AGENTS_ROOT/$rel"
    if [[ ! -f "$f" ]]; then
      log_fail "$rel: in-scope research agent file not found"
      continue
    fi
    log_info "Checking $rel"
    if grep -qF "$expected_must" "$f" && grep -qF "$expected_mustnot" "$f"; then
      log_pass "$rel: carries the bounded-wait research-agent contract bullet pair"
    else
      log_fail "$rel: missing the bounded-wait research-agent MUST/MUST-NOT bullet pair (expected text from $(rel_path "$BOUNDED_WAIT_FRAGMENT"))"
    fi
  done
}

# ── Check N: curated-array completeness net ─────────────────────────────────────────────────
# Closes the structural gap both measured drifts in this task shared: nothing previously
# asserted that EVERY agent file matching a curated check's relevant shape is accounted for in
# *some* list (in-scope, or a recorded exclusion with a reason) -- a drift could only ever be
# discovered by manual measurement, never caught by the lint itself. This check is presence-
# only over a FIXED GLOB SUBSET of each curated check's actual scope -- it never replaces
# curation with a glob (see bounded-build-waiter.md's/the research report's rationale for why a
# glob alone would misclassify real, already-correctly-excluded files), it only asserts that
# every glob match is in the in-scope array or a recorded exclusion array.
#
# Check G's exclusions, promoted from plan-status-ownership.md's prose into an array (the same
# treatment Check F's EXCLUDED_ARTIFACTS_TEMPLATE_RELATIVE_PATHS already gets), each carrying
# the fragment's own "confirmed out of scope" reason as a comment:
CHECK_G_EXCLUDED_RELATIVE_PATHS=(
  # epi-implement-agent.md: no phase-heading marker edit instructions anywhere in the file.
  "epidemiology/agents/epi-implement-agent.md"
  # pr-review-implementation-agent.md: no phase-heading marker edit instructions anywhere in
  # the file.
  "cslib/agents/pr-review-implementation-agent.md"
  # email-implementation-agent.md: no phase-heading marker edit instructions anywhere in the
  # file.
  "email/agents/email-implementation-agent.md"
)

# Check M's research-agent exclusions, from bounded-build-waiter.md's "Research-Agent
# Bounded-Wait Scope (Measured)" section (12 of the 23 `*research*agent.md` files), each
# carrying its own per-file reason as a comment -- never "see above" as the whole justification:
CHECK_M_EXCLUDED_RELATIVE_PATHS=(
  # Separate sanctioned mechanism (the bounded single-call idiom in
  # ../../lean/context/project/lean4/operations/long-builds.md), not an instance of the defect.
  "lean/agents/lean-research-agent.md"
  # Bash scoped only to gh api (remote) and a python3 Zulip client -- no local build/test surface.
  "cslib/agents/pr-review-research-agent.md"
  # Bash scoped only to file operations/data inspection -- no build/test words anywhere.
  "epidemiology/agents/epi-research-agent.md"
  # Bash scoped only to "Verify file operations, read task data" -- same shape.
  "founder/agents/deck-research-agent.md"
  # Bash grant reads only "Run verification commands" with zero concrete realization
  # (no latexmk/pdflatex/make mention anywhere in the file).
  "latex/agents/latex-research-agent.md"
  # Explicitly format-agnostic by its own overview -- assembly agents build the deck later;
  # this research stage never builds it itself.
  "present/agents/slides-research-agent.md"
  # Bash grant reads only "Run verification commands"; its one concrete script mention is named
  # only as what a later implementation stage will be checked against, never invoked here.
  "typst/agents/typst-research-agent.md"
  # Identical boilerplate grant ("Run verification commands, build scripts, tests") across all
  # four formal-family agents, but a full-file grep for lake build/lean/cargo/pytest/.sh finds
  # zero realizations in any of the four -- lookup-only Mathlib-search coordination agents.
  "formal/agents/formal-research-agent.md"
  "formal/agents/logic-research-agent.md"
  "formal/agents/math-research-agent.md"
  "formal/agents/physics-research-agent.md"
  # Bash grant is explicitly "read-shaped probes only" (tsc --version, npm ls / pnpm ls, jq
  # over package.json/tsconfig.json) -- no build/test command actually invoked anywhere in the
  # file.
  "typescript/agents/typescript-research-agent.md"
  # Bash grant is scoped to git show <rev>:<path> (read-only reference-revision reads), git log
  # / git grep for revision discovery, and the reference suite's own test runner invoked
  # read-only (bats --list, bash -n) to enumerate cases -- no build/test command actually
  # invoked anywhere in the file.
  "translation/agents/port-research-agent.md"
)

_check_n_in_array() {
  local needle="$1"; shift
  local -a haystack=("$@")
  local item
  for item in "${haystack[@]}"; do
    [[ "$needle" == "$item" ]] && return 0
  done
  return 1
}

# Single named constant for Check N's implementation-net glob (Net 1 and Net 2 below). Both
# enumeration call sites and both nets' FAIL messages reference this constant rather than a
# literal, so the enumeration and the FAIL-message prose cannot drift apart again. Matches
# both the `*-implementation-agent.md` and `*-implement-agent.md` naming variants; Net 3's
# research-agent glob is intentionally separate and untouched.
readonly CHECK_N_IMPLEMENT_GLOB='*implement*agent.md'

# Enumerates $AGENTS_ROOT/*/agents/<glob> and prints each match as an AGENTS_ROOT-relative path
# (the same convention IN_SCOPE_RELATIVE_PATHS/OWNERSHIP_IN_SCOPE_RELATIVE_PATHS/
# BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS already use), one per line, sorted.
_check_n_enumerate() {
  local glob="$1"
  find "$AGENTS_ROOT" -path "*/agents/$glob" -type f 2>/dev/null \
    | sed "s|^$AGENTS_ROOT/||" \
    | sort
}

check_n_curated_array_completeness() {
  echo ""
  echo "--- Check N: curated-array completeness net ---"

  local rel found_any=false

  # Net 1: every file matching CHECK_N_IMPLEMENT_GLOB must be in Check G's
  # OWNERSHIP_IN_SCOPE_RELATIVE_PATHS or the newly-promoted CHECK_G_EXCLUDED_RELATIVE_PATHS.
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    found_any=true
    if _check_n_in_array "$rel" "${OWNERSHIP_IN_SCOPE_RELATIVE_PATHS[@]}"; then
      log_pass "$rel: accounted for in Check G's in-scope array"
    elif _check_n_in_array "$rel" "${CHECK_G_EXCLUDED_RELATIVE_PATHS[@]}"; then
      log_pass "$rel: accounted for in Check G's recorded exclusions"
    else
      log_fail "$rel: matches $CHECK_N_IMPLEMENT_GLOB but is in neither Check G's in-scope array nor its recorded exclusions -- classify it explicitly"
    fi
  done < <(_check_n_enumerate "$CHECK_N_IMPLEMENT_GLOB")

  # Net 2: the CHECK_N_IMPLEMENT_GLOB subset of Check C's scope is unconditional per
  # no-task-references-bullet.md's own classification rule ("Every dispatchable implementation
  # agent ... and any future addition") -- no exclusion array exists or is needed for this
  # subset, so a glob match not in IN_SCOPE_RELATIVE_PATHS is a straight FAIL.
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    if _check_n_in_array "$rel" "${IN_SCOPE_RELATIVE_PATHS[@]}"; then
      log_pass "$rel: accounted for in Check C's in-scope array"
    else
      log_fail "$rel: matches $CHECK_N_IMPLEMENT_GLOB but is not in Check C's in-scope array -- this subset is unconditional, add it"
    fi
  done < <(_check_n_enumerate "$CHECK_N_IMPLEMENT_GLOB")

  # Net 3: every *research*agent.md must be in Check M's BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS
  # or CHECK_M_EXCLUDED_RELATIVE_PATHS.
  while IFS= read -r rel; do
    [[ -z "$rel" ]] && continue
    found_any=true
    if _check_n_in_array "$rel" "${BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS[@]}"; then
      log_pass "$rel: accounted for in Check M's in-scope array"
    elif _check_n_in_array "$rel" "${CHECK_M_EXCLUDED_RELATIVE_PATHS[@]}"; then
      log_pass "$rel: accounted for in Check M's recorded exclusions"
    else
      log_fail "$rel: matches *research*agent.md but is in neither Check M's in-scope array nor its recorded exclusions -- classify it explicitly"
    fi
  done < <(_check_n_enumerate '*research*agent.md')

  if [[ "$found_any" == false ]]; then
    log_fail "Check N: no agent files found under $AGENTS_ROOT -- enumeration glob produced nothing"
  fi
}

# ── Check O: handoff-blockers admission-prose presence ──────────────────────────────────────
# WHAT THIS VERIFIES: that every derived handoff writer's bounded handoff-writing section
# carries the canonical admission paragraph from
# context/contracts/handoff-blockers-admission.md -- the paragraph stating that the engine
# length-counts `blockers[]` and never reads entry content, that an entry therefore asserts
# progress is PREVENTED (a resolved/informational note belongs in `summary` instead), and the
# continuation-pointer asymmetry. It reuses Check J's population derivation
# (enumerate_dispatchable_agents, CHECK_J_EXCLUDED_RELATIVE_PATHS,
# _check_j_locate_handoff_section) rather than reimplementing section location or population
# enumeration -- the same writer population Check J already verifies carries the artifacts
# requirement is the population this check verifies also carries the admission paragraph, in
# the SAME bounded section.
#
# WHAT THIS DELIBERATELY DOES NOT VERIFY: it makes no judgment whatsoever about what any actual
# `blockers[]` entry on any actual handoff asserts -- that is a semantic property of the entry's
# own text, not a syntactic property checkable at lint time (see the fragment's own "Acceptance
# Item 4" section for the full reasoning and the worked counterexample). This check is a
# prose-presence guard on the AUTHORING CONTRACT, never an admission guard on a handoff artifact.
#
# WHY THE POPULATION IS DERIVED, NOT CURATED: per the fragment's own Classification Rule, a file
# carries the admission paragraph if and only if it is a handoff writer as Check J's derivation
# already determines. No separate 44-entry array exists here or in the fragment, and Check N's
# two completeness nets need no extension for this check -- they cover only Check G's and Check
# M's curated arrays, and this check curates no in-scope array of its own (it reuses Check J's
# exclusion array verbatim rather than introducing a second one).
check_o_handoff_blockers_admission_presence() {
  echo ""
  echo "--- Check O: handoff-blockers admission-prose presence ---"

  if [[ ! -f "$HANDOFF_BLOCKERS_ADMISSION_FRAGMENT" ]]; then
    log_fail "Check O: canonical fragment not found at ${HANDOFF_BLOCKERS_ADMISSION_FRAGMENT#"$REPO_ROOT"/} -- cannot verify admission-paragraph anchor"
    return
  fi

  # Extract the anchor substring from the fragment's fenced paragraph at runtime, exactly as
  # Check C and Check L do -- never a hardcoded copy independent of the fragment. The trailing
  # `|| true` is load-bearing under this script's `set -euo pipefail`: without it, a fragment
  # that genuinely lacks the anchor makes `grep -F` exit non-zero, `pipefail` propagates that
  # through `| head -n1` (which itself exits 0), and `set -e` would abort the whole script on
  # the assignment instead of letting the very next `if [[ -z "$expected" ]]` guard handle it.
  local expected
  expected="$(grep -F 'The engine that routes a' "$HANDOFF_BLOCKERS_ADMISSION_FRAGMENT" | head -n1 || true)"
  if [[ -z "$expected" ]]; then
    log_fail "Check O: could not extract the admission-paragraph anchor from $(rel_path "$HANDOFF_BLOCKERS_ADMISSION_FRAGMENT")"
    return
  fi

  local any_writer=false
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    local rel
    rel="$(rel_path "$f")"

    if is_excluded_from_check_j "$rel"; then
      log_info "Check O: $rel is a recorded exclusion in CHECK_J_EXCLUDED_RELATIVE_PATHS (never a handoff writer) -- skipped"
      continue
    fi

    log_info "Checking $rel"

    if _check_j_locate_handoff_section "$f"; then
      any_writer=true
      local window
      window="$(sed -n "${CHECK_J_START},${CHECK_J_END}p" "$f")"
      if grep -qF "$expected" <<<"$window"; then
        log_pass "$rel: handoff-writing section carries the admission-prose paragraph"
      else
        log_fail "$rel: handoff-writing section (lines ${CHECK_J_START}-${CHECK_J_END}) does not carry the admission-prose paragraph -- a dispatched agent reading only this section would not learn that \`blockers[]\` is length-counted and admits no non-blocking entry (see $(rel_path "$HANDOFF_BLOCKERS_ADMISSION_FRAGMENT"))"
      fi
    else
      local loc_status=$?
      if [[ "$loc_status" -eq 2 ]]; then
        log_info "Check O: $rel is a 'never write one' non-writer contract -- skipped"
      else
        any_writer=true
        log_fail "$rel: has no heading matching either recognized handoff-writing section form -- heading drift, cannot verify the admission paragraph reaches this writer (Check J already fails this file on the same grounds)"
      fi
    fi
  done < <(enumerate_dispatchable_agents)

  if [[ "$any_writer" == false ]]; then
    log_fail "Check O: no handoff-writing agents found under $AGENTS_ROOT"
  else
    log_pass "Check O: scanned all handoff-writing agent sections for the admission-prose paragraph"
  fi
}

# ── Deferred follow-up insertion point ──────────────────────────────────────────────────────
# Check D (required body sections -- ## Agent Metadata, ## Allowed Tools, ## Error Handling) is
# STILL DEFERRED follow-up work -- see the inline-terminal-status-contracts plan's "Deferred
# Follow-Up Tasks" section. Check D is expected to call
# enumerate_dispatchable_agents/is_dispatchable_agent above rather than re-deriving the
# frontmatter-gated detector.
#
# check_d_required_body_sections() { ... }
#
# Check E (terminal-metadata status presence + completed-value prohibition) IS IMPLEMENTED,
# above -- it is no longer part of this deferral. It is a STATIC lint over agent-body examples
# only: it prevents the WORKED EXAMPLE an agent reads from drifting, but cannot by itself stop
# an agent that writes "completed" anyway despite a correct example in front of it. Two related
# questions this check's existence does not by itself answer are now DECIDED, not deferred:
#   1. RUNTIME VALIDATION AT THE DISPATCH READ PATH. validate-return-meta.sh's Check 2 now accepts
#      the two-tier union (canonical 8 OR a value registered in an extension's manifest.json
#      under return_meta_terminal_statuses -- see return-meta-status-vocabulary.sh's own header),
#      so wiring it into a runtime read path no longer breaks any registered agent's intentional
#      non-canonical vocabulary (legal-analysis-agent's "consulted", slidev-assembly-agent's
#      "assembled", every filetypes/* vocabulary) -- that blocker is closed. Actually wiring
#      validate-return-meta.sh into orchestrate-recover-outcome.sh's read or skill-base.sh's
#      skill_read_metadata() chokepoint remains a separate, not-yet-scheduled piece of work; this
#      comment records only that the PRECONDITION for doing so safely now holds.
#   2. orchestrate-recover-outcome.sh's SUCCESS-OUTCOME ACCEPTANCE SET. Resolved: its
#      success-arm guard now calls is_return_meta_recovered_success_status (canonical-3 OR
#      registered), not the 3-value-only is_return_meta_success_status -- see that script's own
#      success-arm comment for detail. RETURN_META_SUCCESS_STATUSES itself stays exactly 3 values.

# ── Main ─────────────────────────────────────────────────────────────────────────────────────
main() {
  echo "========================================"
  echo "Agent Contracts Lint"
  echo "========================================"
  echo "Repo root:   $REPO_ROOT"
  echo "Agents root: $AGENTS_ROOT"

  check_a_frontmatter_key_validity
  check_b_model_presence
  check_c_no_task_references_bullet
  check_f_artifacts_template
  check_e_terminal_metadata_presence
  check_e_registry_collisions
  check_g_plan_status_ownership_bullet
  check_h_bounded_wait_contract_bullet
  check_i_heartbeat_mechanization_adoption
  check_j_handoff_section_artifacts
  check_k_await_notification_antipattern
  check_l_modified_files_bullet
  check_m_bounded_wait_research_contract_bullet
  check_n_curated_array_completeness
  check_o_handoff_blockers_admission_presence
  check_p_dispatch_freshness_precheck
  check_q_research_route_rubric_reference

  echo ""
  echo "========================================"
  echo "Summary"
  echo "========================================"
  echo -e "Passed:   ${GREEN}$PASSED${NC}"
  echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
  echo -e "Failed:   ${RED}$FAILED${NC}"
  echo ""

  if [[ "$FAILED" -gt 0 ]]; then
    echo -e "${RED}AGENT CONTRACTS LINT FAILED ($FAILED failures)${NC}"
    echo ""
    echo "Reference: $STANDARD_FILE"
    exit 1
  elif [[ "$WARNINGS" -gt 0 ]]; then
    echo -e "${YELLOW}AGENT CONTRACTS LINT PASSED WITH WARNINGS${NC}"
    exit 0
  else
    echo -e "${GREEN}AGENT CONTRACTS LINT PASSED${NC}"
    exit 0
  fi
}

main "$@"
