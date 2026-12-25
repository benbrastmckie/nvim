#!/usr/bin/env bash
# test-orchestrate-suggest-next-batch.sh - Regression suite for
# orchestrate-suggest-next-batch.sh, proving the acceptance criteria mechanically: a clean
# ready set admits wholesale (a); a file_scope-colliding pair never appears as an unordered
# joint suggestion, DOES appear as an ordered sequence with the --depends-on-add command, and
# flips to admit under --write-edges after a real re-probe (b); Mode B's alternatives search
# excludes tasks covered by a live queue entry and surfaces a disjoint set instead (c); the
# shipped absent-file_scope blocking-in-batch / advisory-cross-batch split is reflected rather
# than second-guessed (d); the batch-size truncation never splits a territory-mandatory group
# off the end (e); no copy of the admission predicate exists anywhere in the new script's
# source, and the real schema document's own Complete JSON Schema section stays untouched (f);
# and the alternatives search's probe-invocation cap is honored and rendered explicitly, never
# silently truncated (g). Decision 5's single mechanical option (never three) is covered by:
# a fixture shaped so territory, topic, and width would each select a different set renders
# exactly the first (territory), the others never tried (i); the shared probe cap exhausted
# within that one option's own shrink-and-retry rounds is rendered explicitly, and never
# reaches a second criterion (j).
#
# The aim-led, milestone-wide primary source (header section (f)) is covered by: the aim
# header (milestone id/title/aim prose, then the batch label) opens the render, and the
# mechanical fallback never also renders on success (k); the one-sentence no-milestone
# fallback precedes the single mechanical option when no milestone layer exists at all (l), a
# milestone exists but is batch-less (m), or every milestone is closed (ii); the footer names
# how many batches were checked/skipped when the whole union has zero ready member, and the
# mechanical option still renders over a separate ready task (n); the footer collapse itself --
# no band arithmetic, selection-doctrine option header, per-task verdict, or skip line above
# the footer by default (n2); Decision 2's widening -- the union draws from EVERY one of the
# milestone's own batches, never a batch-at-a-time walk, and the batch label names all of them
# even when only one contributed a ready member (o); a proper-subset union omits a not-ready
# member silently by default and restores its reason under --diagnostics (p); an absent
# (stale) member keeps a loud FINDING line regardless of --diagnostics (q); an internal
# file_scope collision inside the union is sequenced by the existing edge-proposing engine,
# never excluded and never a fallthrough to the mechanical option (r); the highest-numbered
# ready-pool-scan task having an unmet dependency on the last line build_ready_set() reads
# never silently aborts the whole script under set -e (s); a flat roadmap_batches store (no
# milestone layer) takes the SAME one-sentence fallback as the absent-key case, never a
# dedicated render of its own (t); a closed milestone is skipped in favor of the next open one
# (u); an authored batch's own `flags` render on its joint line when the milestone union
# succeeds alone (v); a DEFERRED milestone's own flags never leak into the mechanical
# fallback's command (w); a probed-but-nothing-rendered union states why explicitly (aa); a
# terminal member's FINDING line and a waiting member's own predecessor-naming detail (under
# --diagnostics) coexist with the ready members actually rendered (cc); and Decision 2's
# one-milestone-only pinning is covered by the milestone-completing-preference fixtures: the
# candidate milestone's own union renders, a different milestone's ready batch is never even
# walked (gg); a batch-less candidate milestone falls through to the GENERIC mechanical
# fallback over the whole ready pool, never to a different milestone's own batch (hh).
#
# Structural model: scripts/tests/test-orchestrate-conclusion-aggregate.sh (set -uo pipefail,
# pass()/fail()/info() helpers, PASSED/FAILED integer counters, exit 0 all-pass / 1 any-fail /
# 2 environment error, deploy-tree-first / source-store-fallback script resolution, mktemp -d
# scratch project root with a scratch specs/state.json and real scratch task directories).
# This suite's scratch tree additionally needs the real orchestrate-batch-admit.sh,
# orchestrate-triage-classify.sh, update-task-status.sh, task-lock.sh, validate-state.sh,
# deploy-root-guard.sh, the WHOLE scripts/lib/ directory (rather than cherry-picking individual
# libraries -- the admission/status/lock/validate chain's transitive dependencies are not all
# independently enumerated by this suite's own research, and a wholesale copy is the
# conservative, correct choice per the plan's own "copy list is a starting hypothesis, not a
# verified inventory" instruction), and context/reference/orchestrator-critical-paths.json --
# because the script under test shells out to every one of those, never re-deriving their
# logic itself (the whole point this suite exists to prove).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (a required script/library not found at any candidate path).

# task-ref-ok:begin inline, category 3: command-usage examples -- the script under test's own
# --session-id/--max-tasks flags and this suite's scratch task numbers are concrete integers
# used literally throughout, not references to this repository's own task-management metadata.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "orchestrate-suggest-next-batch.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-suggest-next-batch.sh" "$SCRIPT_DIR/../orchestrate-suggest-next-batch.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
ADMIT_SCRIPT="$(common_test_resolve_subject "orchestrate-batch-admit.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-batch-admit.sh" "$SCRIPT_DIR/../orchestrate-batch-admit.sh")" || exit 2
common_test_declare_subject "$ADMIT_SCRIPT"
TRIAGE_SCRIPT="$(common_test_resolve_subject "orchestrate-triage-classify.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-triage-classify.sh" "$SCRIPT_DIR/../orchestrate-triage-classify.sh")" || exit 2
common_test_declare_subject "$TRIAGE_SCRIPT"
UPDATE_STATUS_SCRIPT="$(common_test_resolve_subject "update-task-status.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/update-task-status.sh" "$SCRIPT_DIR/../update-task-status.sh")" || exit 2
common_test_declare_subject "$UPDATE_STATUS_SCRIPT"
TASK_LOCK_SCRIPT="$(common_test_resolve_subject "task-lock.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/task-lock.sh" "$SCRIPT_DIR/../task-lock.sh")" || exit 2
common_test_declare_subject "$TASK_LOCK_SCRIPT"
VALIDATE_STATE_SCRIPT="$(common_test_resolve_subject "validate-state.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/validate-state.sh" "$SCRIPT_DIR/../validate-state.sh")" || exit 2
common_test_declare_subject "$VALIDATE_STATE_SCRIPT"
STATE_WRITE_SCRIPT="$(common_test_resolve_subject "state-write.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/state-write.sh" "$SCRIPT_DIR/../state-write.sh")" || exit 2
common_test_declare_subject "$STATE_WRITE_SCRIPT"
GENERATE_TODO_SCRIPT="$(common_test_resolve_subject "generate-todo.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/generate-todo.sh" "$SCRIPT_DIR/../generate-todo.sh")" || exit 2
common_test_declare_subject "$GENERATE_TODO_SCRIPT"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"
# LIB_DIR is a directory, not a single-file subject -- common_test_resolve_subject
# resolves one named file via `[ -f ]`, so it cannot resolve a bare directory. Derived instead from
# GUARD_SCRIPT's own resolved directory: both GUARD_CANDIDATES and the old LIB_DIR_CANDIDATES
# shared the identical deploy-tree-first tree-pair order, so whichever tree GUARD_SCRIPT
# resolved from is the same tree this directory must come from.
LIB_DIR="$(dirname "$GUARD_SCRIPT")/lib"
CRITICAL_PATHS_FILE="$(common_test_resolve_subject "orchestrator-critical-paths.json" "deploy-tree-first" \
  "$REPO_ROOT/.claude/context/reference/orchestrator-critical-paths.json" "$SCRIPT_DIR/../../context/reference/orchestrator-critical-paths.json")" || exit 2
common_test_declare_subject "$CRITICAL_PATHS_FILE"
SCHEMA_DOC="$(common_test_resolve_subject "batch-admit-schema.md" "deploy-tree-first" \
  "$REPO_ROOT/.claude/docs/architecture/batch-admit-schema.md" "$SCRIPT_DIR/../../docs/architecture/batch-admit-schema.md")" || exit 2
common_test_declare_subject "$SCHEMA_DOC"

PASSED=0
FAILED=0


TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# --- build_scratch -- builds an isolated <scratch>/.claude/scripts/{...} +
#     <scratch>/.claude/context/reference/ + <scratch>/specs/ tree with every script/library
#     orchestrate-suggest-next-batch.sh shells out to, plus an empty active_projects state.json.
#     Echoes the scratch root on stdout. ---
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/.claude/context/reference" \
    "$scratch/specs/.orchestration/queue"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/orchestrate-suggest-next-batch.sh"
  cp "$ADMIT_SCRIPT" "$scratch/.claude/scripts/orchestrate-batch-admit.sh"
  cp "$TRIAGE_SCRIPT" "$scratch/.claude/scripts/orchestrate-triage-classify.sh"
  cp "$UPDATE_STATUS_SCRIPT" "$scratch/.claude/scripts/update-task-status.sh"
  cp "$TASK_LOCK_SCRIPT" "$scratch/.claude/scripts/task-lock.sh"
  cp "$VALIDATE_STATE_SCRIPT" "$scratch/.claude/scripts/validate-state.sh"
  cp "$STATE_WRITE_SCRIPT" "$scratch/.claude/scripts/state-write.sh"
  cp "$GENERATE_TODO_SCRIPT" "$scratch/.claude/scripts/generate-todo.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$LIB_DIR"/*.sh "$scratch/.claude/scripts/lib/"
  cp "$CRITICAL_PATHS_FILE" "$scratch/.claude/context/reference/orchestrator-critical-paths.json"
  chmod +x "$scratch/.claude/scripts/"*.sh
  echo '{"active_projects": []}' > "$scratch/specs/state.json"
  echo "$scratch"
}

# add_task <scratch> <number> <status> <file_scope_json> <dependencies_json> -- appends one
# active_projects entry (and creates its empty task directory, matching real layout) to the
# scratch state.json. file_scope_json is a JSON value (an array, or the literal null for an
# absent-scope fixture); dependencies_json is a JSON array (possibly empty).
add_task() {
  local scratch="$1" num="$2" status="$3" fs="$4" deps="$5"
  local dir tmp
  dir=$(printf '%03d' "$num")
  mkdir -p "$scratch/specs/${dir}_t${num}"
  tmp="$(mktemp)"
  jq --argjson n "$num" --arg st "$status" --argjson fs "$fs" --argjson deps "$deps" \
    '.active_projects += [{
      project_number: $n, project_name: ("t" + ($n|tostring)), status: $st,
      file_scope: $fs, dependencies: $deps, topic: null
    }]' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# add_task_topic <scratch> <number> <status> <file_scope_json> <dependencies_json> <topic_str>
# -- same as add_task(), but with an explicit non-null `topic` field, for Case (i)'s
# topic-cohesion-criterion fixture (every other case's tasks deliberately use add_task()'s
# topic: null, so this helper is scoped to Case (i) alone rather than widening add_task()).
add_task_topic() {
  local scratch="$1" num="$2" status="$3" fs="$4" deps="$5" topic="$6"
  local dir tmp
  dir=$(printf '%03d' "$num")
  mkdir -p "$scratch/specs/${dir}_t${num}"
  tmp="$(mktemp)"
  jq --argjson n "$num" --arg st "$status" --argjson fs "$fs" --argjson deps "$deps" --arg topic "$topic" \
    '.active_projects += [{
      project_number: $n, project_name: ("t" + ($n|tostring)), status: $st,
      file_scope: $fs, dependencies: $deps, topic: $topic
    }]' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# add_queue_entry <scratch> <orchestration_id> <task_numbers_json> <file_scope_json> -- writes
# one LIVE (pid=$$, fresh heartbeat) orchestration-queue entry, matching task-lock.sh's own
# queue-register schema closely enough for queue-list to parse and compute live=true.
add_queue_entry() {
  local scratch="$1" id="$2" nums="$3" fs="$4"
  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  jq -n --arg id "$id" --argjson pid "$$" --argjson nums "$nums" --argjson fs "$fs" --arg now "$now" \
    '{
      orchestration_id: $id, session_id: ("sess_" + $id), pid: $pid, pid_source: "test",
      command: "/orchestrate test", task_numbers: $nums, file_scope: $fs, state: "running",
      started_at: $now, heartbeat_at: $now, finished_at: null, archived_at: null,
      disposition_reason: null
    }' > "$scratch/specs/.orchestration/queue/${id}.json"
}

# set_roadmap_batches <scratch> <json> -- writes <json> as the batches of ONE active milestone
# ("M1") onto the scratch state.json's .roadmap_milestones, via jq (same tmp-file-then-mv
# convention as add_task()/add_task_topic()/add_queue_entry()). <json> is a JSON array of
# {task_ids: [...], description: "..."} objects, matching definitions.roadmapBatchEntry.
set_roadmap_batches() {
  local scratch="$1" json="$2"
  local tmp
  tmp="$(mktemp)"
  jq --argjson rb "$json" '.roadmap_milestones = [{id: "M1", title: "Fixture milestone",
      aim: "Fixture aim", progress: {status: "active"}, batches: $rb}]' \
    "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# set_flat_roadmap_batches <scratch> <json> -- writes <json> as the flat .roadmap_batches array,
# the shape of a store that carries no .roadmap_milestones key (the accessor's fallback case).
set_flat_roadmap_batches() {
  local scratch="$1" json="$2"
  local tmp
  tmp="$(mktemp)"
  jq --argjson rb "$json" '.roadmap_batches = $rb' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# set_roadmap_milestones <scratch> <json> -- writes <json> verbatim as .roadmap_milestones.
set_roadmap_milestones() {
  local scratch="$1" json="$2"
  local tmp
  tmp="$(mktemp)"
  jq --argjson ms "$json" '.roadmap_milestones = $ms' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# set_active_topics <scratch> <json_array> -- writes <json_array> verbatim as .active_topics,
# the roster resolve_goal() checks FIRST (Phase 2's --goal). build_scratch()'s own
# '{"active_projects": []}' carries no active_topics key at all, so Phase 2's goal-scoping
# cases need this to declare the roster a topic goal resolves against.
set_active_topics() {
  local scratch="$1" json="$2"
  local tmp
  tmp="$(mktemp)"
  jq --argjson t "$json" '.active_topics = $t' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# add_task_priority <scratch> <number> <status> <file_scope_json> <dependencies_json> <priority>
# -- same as add_task(), but with an explicit `priority` field, for Phase 2's within-group
# priority-reorder fixtures (every other case's tasks deliberately carry no `priority` field at
# all -- task_priority_rank()'s own absent/unset disposition -- so this helper is scoped to the
# priority-reorder cases alone rather than widening add_task()).
add_task_priority() {
  local scratch="$1" num="$2" status="$3" fs="$4" deps="$5" priority="$6"
  local dir tmp
  dir=$(printf '%03d' "$num")
  mkdir -p "$scratch/specs/${dir}_t${num}"
  tmp="$(mktemp)"
  jq --argjson n "$num" --arg st "$status" --argjson fs "$fs" --argjson deps "$deps" --arg pr "$priority" \
    '.active_projects += [{
      project_number: $n, project_name: ("t" + ($n|tostring)), status: $st,
      file_scope: $fs, dependencies: $deps, topic: null, priority: $pr
    }]' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# add_task_topic_priority <scratch> <number> <status> <file_scope_json> <dependencies_json>
# <topic> <priority> -- combines add_task_topic()'s explicit topic with add_task_priority()'s
# explicit priority, for the topic-group priority-reorder fixture.
add_task_topic_priority() {
  local scratch="$1" num="$2" status="$3" fs="$4" deps="$5" topic="$6" priority="$7"
  local dir tmp
  dir=$(printf '%03d' "$num")
  mkdir -p "$scratch/specs/${dir}_t${num}"
  tmp="$(mktemp)"
  jq --argjson n "$num" --arg st "$status" --argjson fs "$fs" --argjson deps "$deps" \
    --arg topic "$topic" --arg pr "$priority" \
    '.active_projects += [{
      project_number: $n, project_name: ("t" + ($n|tostring)), status: $st,
      file_scope: $fs, dependencies: $deps, topic: $topic, priority: $pr
    }]' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# add_task_external_prereq <scratch> <number> <status> <file_scope_json> <dependencies_json>
# <external_prerequisites_json> -- same as add_task(), but with an explicit
# `external_prerequisites` field, for the render_external_prerequisites() fixtures below.
# <external_prerequisites_json> is a JSON value verbatim (an array of {repo,anchor,note}
# objects, a malformed non-array scalar, etc.) -- every other case's tasks carry no such field
# at all, so this helper is scoped to those fixtures alone rather than widening add_task().
add_task_external_prereq() {
  local scratch="$1" num="$2" status="$3" fs="$4" deps="$5" ep="$6"
  local dir tmp
  dir=$(printf '%03d' "$num")
  mkdir -p "$scratch/specs/${dir}_t${num}"
  tmp="$(mktemp)"
  jq --argjson n "$num" --arg st "$status" --argjson fs "$fs" --argjson deps "$deps" --argjson ep "$ep" \
    '.active_projects += [{
      project_number: $n, project_name: ("t" + ($n|tostring)), status: $st,
      file_scope: $fs, dependencies: $deps, topic: null, external_prerequisites: $ep
    }]' "$scratch/specs/state.json" > "$tmp"
  mv "$tmp" "$scratch/specs/state.json"
}

# set_shared_record_paths <scratch> <path> -- declares <path> as an exempted shared-record
# path in the scratch tree's own context/reference/shared-record-paths.json (absent by
# default in build_scratch(), which is why every other case's exact-file_scope overlap defers
# as an ordinary file_scope_collision -- see the WARNING this suite's own output already
# prints). Used ONLY by the territory within-group priority-reorder fixture below, which needs
# a genuinely non-colliding (wholesale-admit) territory group of size 3 to observe emission
# order directly, rather than the forced-ascending-by-number rendering
# propose_edge_for_pair() always uses for an actual collision (Decision 1 -- this is why a
# colliding pair's own "X, then Y" text can never be used to observe priority order).
set_shared_record_paths() {
  local scratch="$1" path="$2"
  jq -n --arg p "$path" '{"$schema": "shared-record-paths-v1", scope_roots: [""],
    shared_record_paths: [{path: $p, label: "test fixture"}]}' \
    > "$scratch/.claude/context/reference/shared-record-paths.json"
}

# run_suggest <scratch> [args...] -- invokes orchestrate-suggest-next-batch.sh from the
# scratch's own .claude tree.
run_suggest() {
  local scratch="$1"; shift
  bash "$scratch/.claude/scripts/orchestrate-suggest-next-batch.sh" "$@"
}

SID="sess_test_$$_suggest"

# =====================================================================================
# Case (a): happy path -- a clean, disjoint ready set the real admission script admits
# wholesale. Every member appears in the Mode A suggestion with an admit verdict.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 1 not_started '["agent-system/extensions/core/a1"]' '[]'
  add_task "$scratch" 2 not_started '["agent-system/extensions/core/a2"]' '[]'
  add_task "$scratch" 3 not_started '["agent-system/extensions/core/a3"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 1,2,3$'; then
    common_test_pass "(a) happy path: a clean disjoint ready set admits wholesale, every member named in the rendered command"
  else
    common_test_fail "(a) happy path: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (b): the edge-proposing acceptance case -- two ready, EXACT-file_scope-colliding
# candidates with no existing edge. Pre-edge: no unordered joint suggestion. Post
# --write-edges: both verdicts flip to admit on a real re-probe.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 10 researched '["agent-system/extensions/core/shared-territory"]' '[]'
  add_task "$scratch" 11 researched '["agent-system/extensions/core/shared-territory"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  no_joint_pair=true
  echo "$out" | grep -E '^/orchestrate 1?0?,\s*1?1?$' >/dev/null 2>&1 && no_joint_pair=false
  if [ "$rc" -eq 0 ] && [ "$no_joint_pair" = true ] \
    && echo "$out" | grep -q '10, then 11' \
    && echo "$out" | grep -q -- '--depends-on-add=\[10\]'; then
    common_test_pass "(b.1) pre-edge: colliding pair renders as an ordered sequence with the --depends-on-add command, never an unordered joint line"
  else
    common_test_fail "(b.1) pre-edge: rc=$rc no_joint_pair=$no_joint_pair -- $out"
  fi
}
{
  scratch="$(build_scratch)"
  add_task "$scratch" 10 researched '["agent-system/extensions/core/shared-territory"]' '[]'
  add_task "$scratch" 11 researched '["agent-system/extensions/core/shared-territory"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --write-edges --diagnostics)"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q 'edge written' \
    && echo "$out" | grep -q 'task 10: admit' \
    && echo "$out" | grep -q 'task 11: admit'; then
    common_test_pass "(b.2) --write-edges: edge written and a real re-probe flips both members to admit"
  else
    common_test_fail "(b.2) --write-edges: rc=$rc -- $out"
  fi
  dep_check=$(jq -c '.active_projects[] | select(.project_number==11) | .dependencies' "$scratch/specs/state.json")
  if [ "$dep_check" = "[10]" ]; then
    common_test_pass "(b.3) --write-edges: the edge was actually written to scratch state.json (task 11 depends on [10])"
  else
    common_test_fail "(b.3) --write-edges: expected task 11 dependencies [10], got $dep_check"
  fi
}

# =====================================================================================
# Case (b-not-started): the SAME edge-proposing acceptance shape as case (b), but with BOTH
# colliding fixture tasks at status "not_started" -- the status update-task-status.sh's
# map_status() has no real-transition arm for, which used to force resolve_noop_token() to
# return 1 (no resolving token) and this script to fall back to propose-only. Now that
# update-task-status.sh carries a dedicated no-op-only `preflight:edge_only` pair for exactly
# this status, resolve_noop_token() resolves it and the edge gets written under --write-edges
# exactly as case (b) does for "researched".
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 20 not_started '["agent-system/extensions/core/shared-territory-ns"]' '[]'
  add_task "$scratch" 21 not_started '["agent-system/extensions/core/shared-territory-ns"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --write-edges --diagnostics)"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q 'edge written' \
    && echo "$out" | grep -q 'task 20: admit' \
    && echo "$out" | grep -q 'task 21: admit'; then
    common_test_pass "(b-not-started.1) --write-edges: both not_started members' edge is written and a real re-probe flips both to admit"
  else
    common_test_fail "(b-not-started.1) --write-edges: rc=$rc -- $out"
  fi
  dep_check=$(jq -c '.active_projects[] | select(.project_number==21) | .dependencies' "$scratch/specs/state.json")
  if [ "$dep_check" = "[20]" ]; then
    common_test_pass "(b-not-started.2) --write-edges: the edge was actually written to scratch state.json (task 21 depends on [20])"
  else
    common_test_fail "(b-not-started.2) --write-edges: expected task 21 dependencies [20], got $dep_check"
  fi
  st20=$(jq -r '.active_projects[] | select(.project_number==20) | .status' "$scratch/specs/state.json")
  st21=$(jq -r '.active_projects[] | select(.project_number==21) | .status' "$scratch/specs/state.json")
  if [ "$st20" = "not_started" ] && [ "$st21" = "not_started" ]; then
    common_test_pass "(b-not-started.3) neither member's status moved off 'not_started' after the edge-only write"
  else
    common_test_fail "(b-not-started.3) expected both statuses 'not_started', got 20='$st20' 21='$st21'"
  fi
}

# =====================================================================================
# Case (c): Mode B -- a live queue entry covering the obvious next batch forces the
# alternatives search to surface a different, disjoint set.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 30 not_started '["agent-system/extensions/core/c30"]' '[]'
  add_task "$scratch" 31 not_started '["agent-system/extensions/core/c31"]' '[]'
  add_task "$scratch" 32 not_started '["agent-system/extensions/core/c32"]' '[]'
  add_task "$scratch" 33 not_started '["agent-system/extensions/core/c33"]' '[]'
  add_queue_entry "$scratch" "orch_c" '[30,31]' '["agent-system/extensions/core/c30","agent-system/extensions/core/c31"]'

  out_a="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  out_b="$(run_suggest "$scratch" --alternatives --session-id "$SID")"
  if echo "$out_a" | grep -qE '^/orchestrate [0-9,]*\b30\b[0-9,]*$' && echo "$out_a" | grep -qE '^/orchestrate [0-9,]*\b31\b[0-9,]*$'; then
    common_test_pass "(c.1) Mode A (queue-unaware) proposes the obvious batch, which includes the queue-covered tasks"
  else
    common_test_fail "(c.1) Mode A did not propose tasks 30/31 as expected -- $out_a"
  fi
  if ! echo "$out_b" | grep -q 'task 30' && ! echo "$out_b" | grep -q 'task 31' \
    && echo "$out_b" | grep -qE '^/orchestrate (32,33|33,32)$'; then
    common_test_pass "(c.2) Mode B excludes the live-queue-covered tasks (30,31) and surfaces a disjoint set (32,33) instead"
  else
    common_test_fail "(c.2) Mode B did not surface the expected disjoint alternative -- $out_b"
  fi
}

# =====================================================================================
# Case (d): absent-file_scope candidates -- the shipped blocking-in-batch posture is
# reflected (the lower-numbered, designated candidate admits; the other defers and is
# dropped this round) rather than second-guessed or forced through as a joint pair.
# Status "planned" (-> phase group "implement", per orchestrate-triage-classify.sh's
# routing table) is used deliberately rather than "not_started": a research/plan-routed
# absent-scope candidate is UNCONDITIONALLY exempt from this blocking branch (the same
# D-phase rationale the self-modification branch uses), so "not_started" would admit both
# candidates regardless of the collision and never exercise the branch under test.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 20 planned 'null' '[]'
  add_task "$scratch" 21 planned 'null' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 20$' && ! echo "$out" | grep -qE '\b21\b'; then
    common_test_pass "(d) absent-file_scope: the designated (lowest-numbered) absent-scope candidate admits alone; the other defers and is dropped this round, not forced through"
  else
    common_test_fail "(d) absent-file_scope: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (e): truncation precedence -- a territory-mandatory pair (exact file_scope match)
# is never split off the end by --max-tasks; an unrelated singleton that would have been
# trimmed never appears in the output at all.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 40 researched '["agent-system/extensions/core/e-territory"]' '[]'
  add_task "$scratch" 41 researched '["agent-system/extensions/core/e-territory"]' '[]'
  add_task "$scratch" 42 researched '["agent-system/extensions/core/e-other"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --max-tasks 2)"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '40, then 41' && ! echo "$out" | grep -q 'task 42'; then
    common_test_pass "(e) truncation precedence: the territory-mandatory pair (40,41) is fully represented; the trimmed singleton (42) never appears"
  else
    common_test_fail "(e) truncation precedence: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (f): the no-forked-predicate regression -- the script's own source contains no
# overlap-library reference, no hand-rolled jq overlap defs, and no hand-rolled
# path-prefix comparison; and the real schema document's Complete JSON Schema section
# carries no reference to this task's new script (only the "Read by" consumer list may,
# and only once Phase 5 wires it -- this section itself must never grow).
# =====================================================================================
{
  forked_refs=$(grep -c 'file-scope-overlap\|scopes_overlap\|self_mod_match\|norm(' "$SCRIPT_UNDER_TEST" || true)
  forked_refs=${forked_refs:-0}
  path_prefix_hits=$(grep -cE 'dirname.*basename|startswith\(.*\)\s*and' "$SCRIPT_UNDER_TEST" || true)
  path_prefix_hits=${path_prefix_hits:-0}
  if [ "$forked_refs" = "0" ] && [ "$path_prefix_hits" = "0" ]; then
    common_test_pass "(f.1) no-forked-predicate: zero overlap-library/jq-def/path-prefix references in the new script's own source"
  else
    common_test_fail "(f.1) no-forked-predicate: forked_refs=$forked_refs path_prefix_hits=$path_prefix_hits"
  fi

  schema_section=$(awk '/^## Complete JSON Schema/{flag=1; next} /^## /{flag=0} flag' "$SCHEMA_DOC")
  if ! echo "$schema_section" | grep -q 'orchestrate-suggest-next-batch'; then
    common_test_pass "(f.2) no-forked-predicate: the real schema document's own Complete JSON Schema section carries no reference to the new script (consumer-list-only, never schema-widening)"
  else
    common_test_fail "(f.2) no-forked-predicate: Complete JSON Schema section unexpectedly references orchestrate-suggest-next-batch.sh"
  fi
}

# =====================================================================================
# Case (g): the probe-invocation cap -- never exceeded, and the cap-reached condition is
# rendered explicitly rather than silently truncating the search.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 50 not_started '["agent-system/extensions/core/g50"]' '[]'
  add_task "$scratch" 51 not_started '["agent-system/extensions/core/g51"]' '[]'
  sed -i 's/MAX_PROBE_INVOCATIONS=20/MAX_PROBE_INVOCATIONS=0/' "$scratch/.claude/scripts/orchestrate-suggest-next-batch.sh"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'probe-invocation cap'; then
    common_test_pass "(g) probe-invocation cap: reaching the cap is rendered explicitly and exits 0, never a silent truncation"
  else
    common_test_fail "(g) probe-invocation cap: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (h): Defect 1 acceptance -- a ready pool whose selected candidates are exactly four
# exact-file_scope-colliding pairs. Asserts four ordered-sequence lines AND at least one
# /orchestrate joint-batch line in the same output (never the measured defect's
# 4-sequences/0-joint-batches shape), with the joint line's members all admit, AND that the
# default (non---write-edges) run leaves specs/state.json byte-identical.
# =====================================================================================
{
  scratch="$(build_scratch)"
  for i in 1 2 3 4; do
    lo=$((i * 10)); hi=$((i * 10 + 1))
    add_task "$scratch" "$lo" not_started "[\"agent-system/extensions/core/h-pair${i}\"]" '[]'
    add_task "$scratch" "$hi" not_started "[\"agent-system/extensions/core/h-pair${i}\"]" '[]'
  done
  before_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  after_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  seq_count=$(echo "$out" | grep -cE ', then [0-9]+  \(ordered sequence -- file_scope collision\)')
  joint_count=$(echo "$out" | grep -cE '^/orchestrate [0-9]+(,[0-9]+)+$')
  if [ "$rc" -eq 0 ] && [ "$seq_count" -eq 4 ] && [ "$joint_count" -ge 1 ] \
    && ! echo "$out" | grep -qE 'task [0-9]+: defer'; then
    common_test_pass "(h.1) Defect 1: an all-collision-pairs pool renders all 4 ordered sequences AND at least one joint batch line, every rendered member admit"
  else
    common_test_fail "(h.1) Defect 1: rc=$rc seq_count=$seq_count joint_count=$joint_count -- $out"
  fi
  if [ "$before_sha" = "$after_sha" ]; then
    common_test_pass "(h.2) the default (non---write-edges) run leaves scratch state.json byte-identical"
  else
    common_test_fail "(h.2) scratch state.json changed under the default run: before=$before_sha after=$after_sha"
  fi
}

# =====================================================================================
# Case (i): Decision 5 acceptance -- "one mechanical option, not three". A ready pool shaped
# so the territory, topic, and width criteria would EACH select a different candidate set (the
# same fixture case (i) used before this task narrowed the fallback to one option) renders
# EXACTLY the first criterion in order (territory), never a second or third option for topic
# (62-64) or width (65) -- those members never appear anywhere in the output. The footer names
# the one criterion that rendered.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 60 not_started '["agent-system/extensions/core/i-territory"]' '[]'
  add_task "$scratch" 61 not_started '["agent-system/extensions/core/i-territory"]' '[]'
  add_task_topic "$scratch" 62 not_started '["agent-system/extensions/core/i-topic-62"]' '[]' 'topic-i'
  add_task_topic "$scratch" 63 not_started '["agent-system/extensions/core/i-topic-63"]' '[]' 'topic-i'
  add_task_topic "$scratch" 64 not_started '["agent-system/extensions/core/i-topic-64"]' '[]' 'topic-i'
  add_task "$scratch" 65 not_started '["agent-system/extensions/core/i-width-65"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  criterion_lines=$(echo "$out" | grep -cF 'fallback criterion:')
  if [ "$rc" -eq 0 ] && [ "$criterion_lines" -eq 1 ] \
    && echo "$out" | grep -qF 'fallback criterion: shared territory' \
    && echo "$out" | grep -q '60, then 61' \
    && ! echo "$out" | grep -q '62' && ! echo "$out" | grep -q '63' \
    && ! echo "$out" | grep -q '64' && ! echo "$out" | grep -q '65'; then
    common_test_pass "(i) Decision 5: exactly one mechanical option (shared territory) renders; the topic (62-64) and width (65) criteria are never tried"
  else
    common_test_fail "(i) Decision 5 one-option: rc=$rc criterion_lines=$criterion_lines -- $out"
  fi
}

# =====================================================================================
# Case (j): the shared probe-invocation cap, driven to exhaustion WITHIN the single mechanical
# option's own shrink-and-retry rounds, is rendered explicitly and never silently truncated --
# and, since Decision 5 tries only one criterion, no second criterion is ever reached once the
# cap fires (there is no "Option 2" left to try in the first place).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 70 not_started '["agent-system/extensions/core/j-territory"]' '[]'
  add_task "$scratch" 71 not_started '["agent-system/extensions/core/j-territory"]' '[]'
  add_task_topic "$scratch" 72 not_started '["agent-system/extensions/core/j-topic-72"]' '[]' 'topic-j'
  add_task_topic "$scratch" 73 not_started '["agent-system/extensions/core/j-topic-73"]' '[]' 'topic-j'
  sed -i 's/MAX_PROBE_INVOCATIONS=20/MAX_PROBE_INVOCATIONS=1/' "$scratch/.claude/scripts/orchestrate-suggest-next-batch.sh"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'probe-invocation cap' \
    && echo "$out" | grep -q 'Batch-option search stopped' \
    && echo "$out" | grep -q '70, then 71' \
    && ! echo "$out" | grep -q 'fallback criterion: topic'; then
    common_test_pass "(j) probe cap within the single mechanical option: rendered explicitly; the topic criterion is never reached"
  else
    common_test_fail "(j) probe cap budget: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (k): the aim-led render (DONE WHEN dimension 1) -- a clean authored batch, all members
# ready and disjoint. The aim header opens with the milestone id/title, the aim prose, and the
# batch label (naming the batch's own description); the joint command follows; and the
# mechanical fallback never renders on success (no "fallback criterion:" in the footer).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 100 not_started '["agent-system/extensions/core/k100"]' '[]'
  add_task "$scratch" 101 not_started '["agent-system/extensions/core/k101"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[100,101],"description":"Case k roadmap batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^M1: Fixture milestone$' \
    && echo "$out" | grep -q '^Fixture aim$' \
    && echo "$out" | grep -qF 'Next batch for M1 (batch 1: Case k roadmap batch)' \
    && echo "$out" | grep -q '^/orchestrate 100,101$' \
    && ! echo "$out" | grep -qF 'fallback criterion:'; then
    common_test_pass "(k) aim-led render: milestone id/title, aim prose, and batch label open the render; the joint command follows; the mechanical fallback never also renders"
  else
    common_test_fail "(k) aim-led render: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (l): the no-milestone fallback's one-sentence statement (DONE WHEN dimension 4) -- no
# roadmap key in either shape. The fallback states, in one sentence, why no milestone is
# admissible, BEFORE the single mechanical option renders; no "Next batch for" aim-header batch
# label (that is the milestone path's own text) ever appears.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 110 not_started '["agent-system/extensions/core/l110"]' '[]'
  add_task "$scratch" 111 not_started '["agent-system/extensions/core/l111"]' '[]'
  add_task "$scratch" 112 not_started '["agent-system/extensions/core/l112"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^No milestone admissible: ' \
    && echo "$out" | grep -q '^/orchestrate 110,111,112$' \
    && ! echo "$out" | grep -qF 'Next batch for'; then
    common_test_pass "(l) roadmap_milestones key absent: the one-sentence no-milestone statement precedes the single mechanical option"
  else
    common_test_fail "(l) roadmap_milestones key absent: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (m): an open (candidate) milestone with batches: [] -- a DIFFERENT no-milestone reason
# from case (l) (named batch-less, not absent-layer), same fallback shape.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 120 not_started '["agent-system/extensions/core/m120"]' '[]'
  set_roadmap_batches "$scratch" '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'No milestone admissible: milestone M1 has no authored batch at all.' \
    && echo "$out" | grep -q '^/orchestrate 120$'; then
    common_test_pass "(m) roadmap_milestones batches: []: the no-milestone reason names the batch-less milestone specifically"
  else
    common_test_fail "(m) roadmap_milestones batches: []: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (n): every authored batch's UNION has zero ready member (both members not ready) --
# the no-milestone reason names the milestone and how many batches were checked (footer:
# "2 batch(es) checked, 2 skipped"), and the mechanical option (over a SEPARATE ready task)
# then renders.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 130 implementing '["agent-system/extensions/core/n130"]' '[]'
  add_task "$scratch" 131 blocked '["agent-system/extensions/core/n131"]' '[]'
  add_task "$scratch" 132 not_started '["agent-system/extensions/core/n132"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[130],"description":"Case n batch one"},{"task_ids":[131],"description":"Case n batch two"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'No milestone admissible: milestone M1 has zero ready member across its 2 authored batch(es) this round.' \
    && echo "$out" | grep -qF '2 batch(es) checked, 2 skipped' \
    && echo "$out" | grep -q '^/orchestrate 132$'; then
    common_test_pass "(n) every authored batch unready: the reason names the milestone and the checked/skipped counts; the mechanical option then renders"
  else
    common_test_fail "(n) every authored batch unready: rc=$rc -- $out"
  fi
  # Footer collapse (DONE WHEN dimension 2): neither band arithmetic, a selection-doctrine
  # "Option N -- ..." header, a per-task admit/defer bullet, nor an "Authored roadmap batch N:
  # skipped ..." line appears anywhere in the default render -- every one of them is retired or
  # moved behind --diagnostics; the surviving information (the skipped-batch count) lives only
  # in the one compact footer line.
  if ! echo "$out" | grep -qE 'narrower than its|^Option [0-9]+ -- |  - task [0-9]+: (admit|defer)|Authored roadmap batch [0-9]+: skipped'; then
    common_test_pass "(n2) footer collapse: no band arithmetic, option header, per-task verdict, or skip line appears above the footer by default"
  else
    common_test_fail "(n2) footer collapse: unexpected mechanical detail leaked into the default render -- $out"
  fi
}

# =====================================================================================
# Case (o): the widening (DONE WHEN dimension 3) -- the first authored batch is empty-filtered,
# the second is ready. Decision 2's milestone-wide union draws from BOTH batches (never a
# batch-at-a-time walk): the rendered command carries only the second batch's ready member, the
# aim header's batch label names BOTH batches (the first contributed nothing, but is still
# named as ordering input), and the footer's "1 skipped" count makes the first batch's skip
# visible without a dedicated skip line above the footer.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 140 implementing '["agent-system/extensions/core/o140"]' '[]'
  add_task "$scratch" 141 not_started '["agent-system/extensions/core/o141"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[140],"description":"Case o batch one (unready)"},{"task_ids":[141],"description":"Case o batch two (ready)"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'Next batch for M1 (batch 1: Case o batch one (unready); batch 2: Case o batch two (ready))' \
    && echo "$out" | grep -q '^/orchestrate 141$' \
    && echo "$out" | grep -qF '2 batch(es) checked, 1 skipped, 0 deferred'; then
    common_test_pass "(o) widening: the union draws from both batches; the rendered command carries only the ready member; the skip is visible via the footer's count"
  else
    common_test_fail "(o) widening (first batch empty-filtered, second admissible): rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (p): a batch whose UNION-filtered set is a non-empty PROPER SUBSET of its authored
# task_ids (one member status "implementing", hence not ready). By default the omitted member
# is simply absent from the rendered command; --diagnostics restores the full per-member reason
# line (DONE WHEN dimension: --diagnostics restoring detail).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 150 not_started '["agent-system/extensions/core/p150"]' '[]'
  add_task "$scratch" 151 implementing '["agent-system/extensions/core/p151"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[150,151],"description":"Case p partial batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 150$' && ! echo "$out" | grep -q '151'; then
    common_test_pass "(p.1) proper-subset filtering, default render: the not-ready member (151) never appears in the rendered command or anywhere else"
  else
    common_test_fail "(p.1) proper-subset filtering, default render: rc=$rc -- $out"
  fi
  out_diag="$(run_suggest "$scratch" --next-batch --session-id "$SID" --diagnostics)"
  if echo "$out_diag" | grep -q -- '151: implementing -- not ready for a fresh dispatch'; then
    common_test_pass "(p.2) --diagnostics restores the omitted member's own readiness-reason line"
  else
    common_test_fail "(p.2) --diagnostics did not restore detail -- $out_diag"
  fi
}

# =====================================================================================
# Case (q): an authored batch names a task_id entirely absent from active_projects (stale
# authoring / vault renumbering) -- Decision 3: an absent (stale) member keeps its own loud
# FINDING line above the footer REGARDLESS of --diagnostics (an authoring defect, never
# routine diagnostics), and is never silently admitted.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 160 not_started '["agent-system/extensions/core/q160"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[160,9999],"description":"Case q batch with a stale member"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'FINDING: milestone M1 lists member(s) 9999 absent from active_projects (stale roadmap member(s)) -- roadmap authoring should drop them.' \
    && echo "$out" | grep -q '^/orchestrate 160$'; then
    common_test_pass "(q) stale task_id absent from active_projects: a loud FINDING line names it by default, never silently admitted"
  else
    common_test_fail "(q) stale task_id absent from active_projects: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (r): an authored batch whose members collide on file_scope -- Part 3's "sequenced by
# proposing a dependency edge, never excluded, never a fallthrough to the mechanical option" --
# the existing ordered-sequence + --depends-on-add rendering fires (via the unmodified
# suggest_from_candidates() engine) over the widened union, proving no new collision code path.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 170 researched '["agent-system/extensions/core/r-shared-territory"]' '[]'
  add_task "$scratch" 171 researched '["agent-system/extensions/core/r-shared-territory"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[170,171],"description":"Case r colliding batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'Next batch for M1 (batch 1: Case r colliding batch)' \
    && echo "$out" | grep -q '170, then 171' \
    && echo "$out" | grep -q -- '--depends-on-add=\[170\]'; then
    common_test_pass "(r) internal file_scope collision inside an authored batch's union: existing ordered-sequence rendering fires, no new collision code path, never a mechanical fallthrough"
  else
    common_test_fail "(r) internal file_scope collision inside an authored batch: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (s): the set -e footgun regression -- the HIGHEST-numbered task in the ready-pool
# scan order has all_ok=false (an unmet dependency), reaching build_ready_set()'s final
# `if [ "$all_ok" = true ]; then READY_SET[...]=1; fi` with the condition false on the LAST
# line read. A bare `[ cond ] && action` there would silently abort the whole script under
# `set -e` at exactly that point. Asserts the script still renders a suggestion and exits 0,
# never a silent exit 1 with no output.
#
# Updated for the dependency-closed closure (Decision 4 of the task that widened this -- one of
# only two fixtures in this file declaring a non-empty dependencies[], per that decision): 200
# is ready and 201 depends on it (unmet). The mechanical fallback's own width criterion selects
# {200} (the only ready member) as its seed, but the shared closure over that seed pulls 201 in
# too -- it is a genuine dependent of 200, which is already in-set -- so the closure {200,201}
# is strictly larger than the ready-only selection {200} and becomes the primary render,
# predecessor-first. This is the mechanical-fallback half of "both candidate sources" benefiting
# from the same widening Case (cc) already covers for the milestone-batch half.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 200 not_started '["agent-system/extensions/core/s200"]' '[]'
  add_task "$scratch" 201 not_started '["agent-system/extensions/core/s201"]' '[200]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && [ -n "$out" ] \
    && echo "$out" | grep -q '^/orchestrate 200,201$' \
    && echo "$out" | grep -qF '(ready-now pool, zero unmet dependencies today: 200)' \
    && echo "$out" | grep -qF 'dependency-closed sequence: 2 task(s) vs. 1 ready-now'; then
    common_test_pass "(s) set -e footgun regression: the highest-numbered ready-pool-scan task having an unmet dependency (all_ok=false) on the last line read does not silently abort the script; the closure now pulls its dependent in too, predecessor-first"
  else
    common_test_fail "(s) set -e footgun regression: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (t): flat-shape fallback -- a store with no roadmap_milestones key AND a flat
# roadmap_batches array has no milestone to lead with at all (Decision 2 pins the primary
# source to ONE milestone; the flat shape declares none), so it takes the SAME one-sentence
# no-milestone fallback path as case (l), never a dedicated "renders from its own batch
# description" path the flat shape used to get.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 300 not_started '["agent-system/extensions/core/t300"]' '[]'
  set_flat_roadmap_batches "$scratch" '[{"task_ids":[300],"description":"Case t flat batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^No milestone admissible: ' \
    && echo "$out" | grep -q '^/orchestrate 300$' \
    && ! echo "$out" | grep -qF 'Next batch for'; then
    common_test_pass "(t) flat-shape fallback: a store with no milestone layer takes the one-sentence no-milestone path, never its own dedicated render"
  else
    common_test_fail "(t) flat-shape fallback: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (u): a closed milestone is skipped -- its batch is never walked or probed even though
# its member is ready; the next open milestone (the maturity candidate) leads the render.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 310 not_started '["agent-system/extensions/core/u310"]' '[]'
  add_task "$scratch" 311 not_started '["agent-system/extensions/core/u311"]' '[]'
  set_roadmap_milestones "$scratch" '[
    {"id":"M1","title":"Done","aim":"a","progress":{"status":"closed","closed":"2026-01-01"},
     "batches":[{"task_ids":[310],"description":"Case u closed-milestone batch"}]},
    {"id":"M2","title":"Open","aim":"a","progress":{"status":"active"},
     "batches":[{"task_ids":[311],"description":"Case u open-milestone batch"}]}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^M2: Open$' \
    && echo "$out" | grep -qF 'Next batch for M2 (batch 1: Case u open-milestone batch)' \
    && echo "$out" | grep -q '^/orchestrate 311$' \
    && ! echo "$out" | grep -q 'Case u closed-milestone batch' \
    && ! echo "$out" | grep -q '310'; then
    common_test_pass "(u) closed milestone skipped: its ready member is never walked; the open milestone leads the render"
  else
    common_test_fail "(u) closed milestone skipped: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (v): an authored batch carrying `flags` renders them on its joint-`/orchestrate` line --
# the milestone-wide union succeeds alone; the mechanical fallback never also renders.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 400 not_started '["agent-system/extensions/core/v400"]' '[]'
  add_task "$scratch" 401 not_started '["agent-system/extensions/core/v401"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[400,401],"description":"Case v flags","flags":"--fable"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^/orchestrate 400,401 --fable$' \
    && ! echo "$out" | grep -qF 'fallback criterion:'; then
    common_test_pass "(v) authored batch flags: the batch's own 'flags' field is appended to its joint /orchestrate line; the mechanical fallback never also renders"
  else
    common_test_fail "(v) authored batch flags: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (w): the mechanical fallback never inherits a DEFERRED milestone's own `flags` --
# AUTHORED_BATCH_FLAGS must be reset before the fallback renders. 429's own batch (flags
# "--hard") permanently defers (cross-batch collision with the in-flight, non-ready 430,
# outside the milestone); the mechanical fallback then renders over the separate ready tasks
# 431-433, and that command carries no "--hard".
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 429 not_started '["shared/w-path"]' '[]'
  add_task "$scratch" 430 implementing '["shared/w-path"]' '[]'
  add_task "$scratch" 431 not_started '["agent-system/extensions/core/w431"]' '[]'
  add_task "$scratch" 432 not_started '["agent-system/extensions/core/w432"]' '[]'
  add_task "$scratch" 433 not_started '["agent-system/extensions/core/w433"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[429],"description":"Case w deferred batch","flags":"--hard"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF "milestone M1's ready union (1 task(s)) was probed but every candidate deferred this round" \
    && echo "$out" | grep -q '^/orchestrate 431,432,433$' \
    && ! echo "$out" | grep -q -- '--hard'; then
    common_test_pass "(w) flags not inherited: the deferred milestone's own --hard never leaks into the mechanical fallback's command"
  else
    common_test_fail "(w) flags not inherited: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (aa): a probed-but-nothing-rendered authored batch prints an explicit reason -- its
# sole ready member (229) shares a file_scope path with a non-terminal, in-flight
# (implementing) task OUTSIDE the batch (230), which real admission defers cross_batch on --
# every round therefore drops the only candidate without ever stabilizing on an admit, and the
# mechanical fallback then has nothing left to render either (the ready pool is exhausted).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 229 not_started '["shared/aa-path"]' '[]'
  add_task "$scratch" 230 implementing '["shared/aa-path"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[229],"description":"Case aa silent header"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'Next batch for M1 (batch 1: Case aa silent header)' \
    && echo "$out" | grep -q 'probed but not rendered' \
    && ! echo "$out" | grep -q '^/orchestrate 229'; then
    common_test_pass "(aa) probed-but-nothing-rendered batch prints an explicit reason rather than a bare header"
  else
    common_test_fail "(aa) silent-header case: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (cc): an authored batch presenting EXACTLY what it will run, per-omission -- updated for
# the dependency-closed closure (Decision 4 of the task that widened this): 501 is terminal
# (completed) -- flagged by name as a FINDING, by default, same as before. 502 depends on 503
# (not yet completed, same batch): the ready-only union would have excluded 502 and reported it
# "waiting... stays includable once that predecessor completes", but the closure over the WHOLE
# authored union (500,501,502,503) is strictly larger than the ready-only union (500,503) --
# 502's own predecessor 503 is itself in that same authored union and dispatchable, so the
# closure pulls 502 in too, predecessor-first: 500, 503, 502 (503 before its dependent 502; 500
# has no edges to either, so it sorts first on the ascending tie-break). 502 is now a member of
# the RENDERED set, not an omitted one -- the honesty requirement means it no longer gets an
# omission/diagnostics line at all (never a stale "stays includable once..." line, which would
# now be actively false: its predecessor is IN this very batch).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 500 not_started '["agent-system/extensions/core/cc500"]' '[]'
  add_task "$scratch" 501 completed '["agent-system/extensions/core/cc501"]' '[]'
  add_task "$scratch" 502 not_started '["agent-system/extensions/core/cc502"]' '[503]'
  add_task "$scratch" 503 not_started '["agent-system/extensions/core/cc503"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[500,501,502,503],"description":"Case cc batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --diagnostics)"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'Case cc batch' \
    && echo "$out" | grep -qE 'FINDING:.*terminal member\(s\) 501' \
    && echo "$out" | grep -q 'task 501: terminal (completed) -- never includable' \
    && echo "$out" | grep -q '^/orchestrate 500,503,502$' \
    && echo "$out" | grep -qF '(ready-now pool, zero unmet dependencies today: 500,503)' \
    && echo "$out" | grep -qF 'dependency-closed sequence: 3 task(s) vs. 2 ready-now'; then
    common_test_pass "(cc) terminal member flagged by name; the closure pulls in 502 predecessor-first after its own predecessor 503 and 502 gets no stale omission line; the ready-now pool survives as its own labelled line"
  else
    common_test_fail "(cc) terminal/waiting/in-batch-ordered omission reasons: rc=$rc -- $out"
  fi
}


# =====================================================================================
# Case (dd): a refusing whole-invocation verdict (off the declared branch) is stated up front;
# no "/orchestrate ..." command line is printed for a refusing verdict (deliverable (a);
# Phase 6's shared-verdict wiring, unaffected by this task's render changes).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 700 not_started '["agent-system/extensions/core/dd700"]' '[]'
  echo "{\"extensions\":{},\"version\":1,\"integration_branch\":\"dd-trunk\"}" > "$scratch/.claude-extensions.json"
  ( cd "$scratch" && git init -q -b dd-trunk && git config user.email t@t.invalid && git config user.name t \
      && git add -- specs/state.json .claude-extensions.json >/dev/null 2>&1 \
      && git commit -q -m seed >/dev/null 2>&1 && git checkout -q -b dd-side >/dev/null 2>&1 )
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF "ADMISSION WOULD REFUSE (off_integration_branch)" \
    && echo "$out" | grep -qF "No batch can be suggested" \
    && ! echo "$out" | grep -q '^/orchestrate'; then
    common_test_pass "(dd) a refusing whole-invocation verdict is stated up front, suppressing the command"
  else
    common_test_fail "(dd) refusal up front: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (ee): an admitting verdict carrying a dirty-tree warning renders BOTH the warning and the
# ordinary suggested command (Phase 6; neither suppressed).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 701 not_started '["agent-system/extensions/core/ee701"]' '[]'
  echo "{\"extensions\":{},\"version\":1,\"integration_branch\":\"ee-trunk\"}" > "$scratch/.claude-extensions.json"
  mkdir -p "$scratch/leftover"
  echo "x" > "$scratch/leftover/dirty.txt"
  ( cd "$scratch" && git init -q -b ee-trunk && git config user.email t@t.invalid && git config user.name t \
      && git add -- specs/state.json .claude-extensions.json leftover/dirty.txt >/dev/null 2>&1 \
      && git commit -q -m seed >/dev/null 2>&1 )
  echo "changed" >> "$scratch/leftover/dirty.txt"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF "leftover/dirty.txt" \
    && echo "$out" | grep -qi "WARNING:" \
    && echo "$out" | grep -q '^/orchestrate 701$'; then
    common_test_pass "(ee) an admit-plus-warning verdict renders both the warning and the ordinary suggested command"
  else
    common_test_fail "(ee) admit-plus-warning: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (ff): a clean, declared, record-free fixture's render carries no verdict-preamble noise
# at all -- the preamble adds nothing when there is nothing to add.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 702 not_started '["agent-system/extensions/core/ff702"]' '[]'
  echo "{\"extensions\":{},\"version\":1,\"integration_branch\":\"ff-trunk\"}" > "$scratch/.claude-extensions.json"
  ( cd "$scratch" && git init -q -b ff-trunk && git config user.email t@t.invalid && git config user.name t \
      && git add -- specs/state.json .claude-extensions.json >/dev/null 2>&1 \
      && git commit -q -m seed >/dev/null 2>&1 )
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 702$' \
    && ! echo "$out" | grep -qi "WARNING:" && ! echo "$out" | grep -qF "ADMISSION WOULD REFUSE"; then
    common_test_pass "(ff) a clean, declared fixture renders with no verdict-preamble noise at all"
  else
    common_test_fail "(ff) clean declared fixture: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Milestone-completing batch preference (read_roadmap_batches()'s stable partition) under the
# milestone-wide primary source.
# =====================================================================================

# Case (gg): the candidate milestone (first non-closed, "M-CAND") has an unready first batch
# and a ready second batch; a second milestone ("M-OTHER") has a ready batch too. The
# candidate's own ready union renders -- Decision 2 pins the primary source to ONE milestone
# (the maturity candidate), so M-OTHER's own batch is never even walked.
{
  scratch="$(build_scratch)"
  add_task "$scratch" 800 implementing '[]' '[]'
  add_task "$scratch" 801 not_started '["agent-system/extensions/core/gg801"]' '[]'
  add_task "$scratch" 802 not_started '["agent-system/extensions/core/gg802"]' '[]'
  set_roadmap_milestones "$scratch" '[
    {"id":"M-CAND","title":"Candidate","aim":"a","progress":{"status":"active"},
     "batches":[{"task_ids":[800],"description":"Case gg candidate unready batch"},
                {"task_ids":[801],"description":"Case gg candidate ready batch"}]},
    {"id":"M-OTHER","title":"Other","aim":"a","progress":{"status":"active"},
     "batches":[{"task_ids":[802],"description":"Case gg other ready batch"}]}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^M-CAND: Candidate$' \
    && echo "$out" | grep -q '^/orchestrate 801$' \
    && ! echo "$out" | grep -q '802' \
    && ! echo "$out" | grep -q 'Case gg other ready batch'; then
    common_test_pass "(gg) milestone-completing preference: the candidate milestone's own ready union renders; the other milestone's batch is never even walked"
  else
    common_test_fail "(gg) milestone-completing preference: rc=$rc -- $out"
  fi
}

# Case (hh): the candidate milestone ("M-EMPTY") has no batches at all -- Decision 2 pins the
# primary source to that ONE milestone, so when it has nothing, execution falls through to the
# generic mechanical fallback over the WHOLE ready pool, never to a DIFFERENT milestone's own
# batch (the pre-widening stable-partition behavior this retires: a deliberate narrowing to one
# milestone, per the plan's Decision 2).
{
  scratch="$(build_scratch)"
  add_task "$scratch" 803 not_started '["agent-system/extensions/core/hh803"]' '[]'
  set_roadmap_milestones "$scratch" '[
    {"id":"M-EMPTY","title":"Empty","aim":"a","progress":{"status":"active"},"batches":[]},
    {"id":"M-REAL","title":"Real","aim":"a","progress":{"status":"active"},
     "batches":[{"task_ids":[803],"description":"Case hh real batch"}]}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -qF 'No milestone admissible: milestone M-EMPTY has no authored batch at all.' \
    && echo "$out" | grep -q '^/orchestrate 803$' \
    && ! echo "$out" | grep -qF 'Case hh real batch'; then
    common_test_pass "(hh) candidate milestone batch-less: falls through to the generic mechanical fallback, never to M-REAL's own batch"
  else
    common_test_fail "(hh) candidate-milestone-empty case: rc=$rc -- $out"
  fi
}

# Case (ii): every milestone is closed -- milestone_maturity_candidate() returns empty, and the
# suggester falls straight through to the one-sentence no-milestone fallback (case (l)'s own
# shape), never walking the closed milestone's own batch.
{
  scratch="$(build_scratch)"
  add_task "$scratch" 804 not_started '["agent-system/extensions/core/ii804"]' '[]'
  set_roadmap_milestones "$scratch" '[
    {"id":"M-DONE1","title":"Done1","aim":"a","progress":{"status":"closed","closed":"2026-01-01"},
     "batches":[{"task_ids":[804],"description":"Case ii closed batch"}]}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] \
    && echo "$out" | grep -q '^No milestone admissible: ' \
    && ! echo "$out" | grep -q 'Case ii closed batch' \
    && echo "$out" | grep -q '^/orchestrate 804$'; then
    common_test_pass "(ii) every milestone closed: no candidate at all, falls through to the one-sentence fallback, the closed milestone's batch is never walked"
  else
    common_test_fail "(ii) every milestone closed: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Phase 2: --goal scoping and within-group priority ordering.
# =====================================================================================

# Case (jj): a topic goal intersects the ready pool with every task whose own `topic` matches,
# BEFORE either candidate source runs -- a ready task of a DIFFERENT topic never appears.
{
  scratch="$(build_scratch)"
  set_active_topics "$scratch" '["alpha","beta"]'
  add_task_topic "$scratch" 900 not_started '["agent-system/extensions/core/jj-alpha"]' '[]' 'alpha'
  add_task_topic "$scratch" 901 not_started '["agent-system/extensions/core/jj-beta"]' '[]' 'beta'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --goal alpha)"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 900$' && ! echo "$out" | grep -q '901'; then
    common_test_pass "(jj.1) topic goal: the matched topic's own member renders, a different-topic ready member never appears"
  else
    common_test_fail "(jj.1) topic goal: rc=$rc -- $out"
  fi
  # Case-insensitive match against the roster.
  out2="$(run_suggest "$scratch" --next-batch --session-id "$SID" --goal ALPHA)"
  if echo "$out2" | grep -q '^/orchestrate 900$' && ! echo "$out2" | grep -q '901'; then
    common_test_pass "(jj.2) topic goal: the roster match is case-insensitive"
  else
    common_test_fail "(jj.2) topic goal: case-insensitive match failed -- $out2"
  fi
}

# Case (kk): header section (g)'s guarantee -- "a milestone goal stays effective even when that
# milestone's whole ready union defers, never reverting to the unscoped pool." 910's own batch
# (M1) permanently defers (cross-batch collision with the in-flight, non-ready 911, outside the
# milestone); 912 is a separate, ready, OUTSIDE-the-milestone task. UNSCOPED, the mechanical
# fallback (over the whole ready pool) renders 912 once 910 is shrunk away as a stable defer.
# GOAL-SCOPED (--goal M1), the mechanical fallback's own pool is pinned to M1's own task_ids
# (910 only) -- 912 must never appear, even though it is ready and the milestone's own union
# never rendered anything at all.
{
  scratch="$(build_scratch)"
  add_task "$scratch" 910 not_started '["shared/kk-path"]' '[]'
  add_task "$scratch" 911 implementing '["shared/kk-path"]' '[]'
  add_task "$scratch" 912 not_started '["agent-system/extensions/core/kk-outside"]' '[]'
  set_roadmap_batches "$scratch" '[{"task_ids":[910],"description":"Case kk M1 batch"}]'
  out_unscoped="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc_unscoped=$?
  out_scoped="$(run_suggest "$scratch" --next-batch --session-id "$SID" --goal M1)"
  rc_scoped=$?
  if [ "$rc_unscoped" -eq 0 ] && echo "$out_unscoped" | grep -q '^/orchestrate 912$' && ! echo "$out_unscoped" | grep -q '^/orchestrate 910'; then
    common_test_pass "(kk.1) unscoped baseline: the outside-milestone ready task (912) renders via the mechanical fallback once the deferred milestone member (910) is shrunk away"
  else
    common_test_fail "(kk.1) unscoped baseline: rc=$rc_unscoped -- $out_unscoped"
  fi
  if [ "$rc_scoped" -eq 0 ] && ! echo "$out_scoped" | grep -q '912'; then
    common_test_pass "(kk.2) milestone goal: the outside-milestone ready member (912) never appears, even though the milestone's own union never rendered anything and 912 is itself ready -- the fallback stays scoped to M1's own task_ids, never reverting to the unscoped pool"
  else
    common_test_fail "(kk.2) milestone goal: rc=$rc_scoped -- $out_scoped"
  fi
}

# Case (ll): an unmatched goal -- one explicit line naming both rosters checked, exit 0, zero
# probes attempted (never a silent fall-through to the unscoped pool).
{
  scratch="$(build_scratch)"
  add_task "$scratch" 920 not_started '["agent-system/extensions/core/ll920"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --goal not-a-real-goal-xyz)"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q "matched neither" \
    && ! echo "$out" | grep -q '^/orchestrate' \
    && ! echo "$out" | grep -q 'task 920'; then
    common_test_pass "(ll) unmatched goal: one explicit line naming both rosters, exit 0, zero probes attempted"
  else
    common_test_fail "(ll) unmatched goal: rc=$rc -- $out"
  fi
}

# Case (mm): --goal is accepted for --next-batch only; supplying it with --alternatives is a
# usage error (exit 2).
{
  scratch="$(build_scratch)"
  out="$(run_suggest "$scratch" --alternatives --session-id "$SID" --goal alpha 2>&1)"
  rc=$?
  if [ "$rc" -eq 2 ] && echo "$out" | grep -q -- '--goal is accepted for --next-batch only'; then
    common_test_pass "(mm) --goal with --alternatives: usage error, exit 2"
  else
    common_test_fail "(mm) --goal with --alternatives: rc=$rc -- $out"
  fi
}

# Case (nn): territory-group member reorder under priority. Three members share ONE
# shared-record-exempted path (genuinely non-colliding, hence a clean wholesale-admit render
# rather than the forced-ascending-by-number ordered-sequence text a real collision always
# uses) with priorities low/critical/medium in task-number order 930/931/932 -- the rendered
# joint-batch line must read 931 (critical), then 932 (medium), then 930 (low): the group
# stays one contiguous, intact unit, just reordered within itself.
{
  scratch="$(build_scratch)"
  set_shared_record_paths "$scratch" "specs/nn-fixture-shared.jsonl"
  add_task_priority "$scratch" 930 not_started '["specs/nn-fixture-shared.jsonl"]' '[]' 'low'
  add_task_priority "$scratch" 931 not_started '["specs/nn-fixture-shared.jsonl"]' '[]' 'critical'
  add_task_priority "$scratch" 932 not_started '["specs/nn-fixture-shared.jsonl"]' '[]' 'medium'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 931,932,930$'; then
    common_test_pass "(nn) territory-group reorder: critical(931), medium(932), low(930) -- the group renders as one contiguous reordered unit"
  else
    common_test_fail "(nn) territory-group reorder: rc=$rc -- $out"
  fi
}

# Case (oo): topic-group member reorder. Three members share one `topic` (no file_scope
# overlap at all, so this is a clean topic-cohesion wholesale admit, unaffected by the
# collision-rendering caveat case (nn)'s own comment documents) with priorities
# low/critical/medium in task-number order 940/941/942 -- expect 941, 942, 940.
{
  scratch="$(build_scratch)"
  add_task_topic_priority "$scratch" 940 not_started '["agent-system/extensions/core/oo-940"]' '[]' 'oo-topic' 'low'
  add_task_topic_priority "$scratch" 941 not_started '["agent-system/extensions/core/oo-941"]' '[]' 'oo-topic' 'critical'
  add_task_topic_priority "$scratch" 942 not_started '["agent-system/extensions/core/oo-942"]' '[]' 'oo-topic' 'medium'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 941,942,940$'; then
    common_test_pass "(oo) topic-group reorder: critical(941), medium(942), low(940)"
  else
    common_test_fail "(oo) topic-group reorder: rc=$rc -- $out"
  fi
}

# Case (pp): width-list reorder. Three fully disjoint members (no shared file_scope, no
# shared topic -- so neither territory nor topic grouping forms, and the width doctrine is
# the only option rendered) with priorities low/critical/medium in task-number order
# 950/951/952 -- expect 951, 952, 950.
{
  scratch="$(build_scratch)"
  add_task_priority "$scratch" 950 not_started '["agent-system/extensions/core/pp-950"]' '[]' 'low'
  add_task_priority "$scratch" 951 not_started '["agent-system/extensions/core/pp-951"]' '[]' 'critical'
  add_task_priority "$scratch" 952 not_started '["agent-system/extensions/core/pp-952"]' '[]' 'medium'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 951,952,950$'; then
    common_test_pass "(pp) width-list reorder: critical(951), medium(952), low(950)"
  else
    common_test_fail "(pp) width-list reorder: rc=$rc -- $out"
  fi
}

# Case (qq): zero-disruption -- every candidate carries no `priority` field at all (unset,
# the SAME shape every other case in this suite already uses), so every member's rank ties at
# 3 and the rendered order is byte-identical to the pre-change tie-break (ascending task
# number): 960, 961, 962, never reordered.
{
  scratch="$(build_scratch)"
  add_task "$scratch" 960 not_started '["agent-system/extensions/core/qq-960"]' '[]'
  add_task "$scratch" 961 not_started '["agent-system/extensions/core/qq-961"]' '[]'
  add_task "$scratch" 962 not_started '["agent-system/extensions/core/qq-962"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 960,961,962$'; then
    common_test_pass "(qq) zero-disruption: an all-unset-priority pool renders in byte-identical (ascending) order to the pre-change behavior"
  else
    common_test_fail "(qq) zero-disruption: rc=$rc -- $out"
  fi
}

# Case (rr): extension of case (b.3)'s --write-edges shape -- the SAME exact-file_scope
# colliding-pair fixture, but with `priority` fields declared on both members, proving (1)
# priority fields coexist safely with the edge-proposing/--write-edges/re-probe mechanism and
# (2) Decision 1's ascending-by-project_number rendering for an actual collision is NOT
# disturbed by priority (the "X, then Y" text always names the lower-numbered task first,
# regardless of which one carries the higher priority -- this is exactly why case (nn) above
# needed the shared-record-exemption trick instead of a real collision to observe priority
# reordering).
{
  scratch="$(build_scratch)"
  add_task_priority "$scratch" 970 researched '["agent-system/extensions/core/rr-shared"]' '[]' 'low'
  add_task_priority "$scratch" 971 researched '["agent-system/extensions/core/rr-shared"]' '[]' 'critical'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --write-edges --diagnostics)"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '970, then 971' \
    && echo "$out" | grep -q 'edge written' \
    && echo "$out" | grep -q 'task 970: admit' \
    && echo "$out" | grep -q 'task 971: admit'; then
    common_test_pass "(rr.1) --write-edges with priority fields present: the ordered sequence still names the LOWER task number first (970, then 971) despite 971 carrying the higher priority, the edge is written, and the re-probe flips both to admit"
  else
    common_test_fail "(rr.1) --write-edges with priority fields present: rc=$rc -- $out"
  fi
  dep_check=$(jq -c '.active_projects[] | select(.project_number==971) | .dependencies' "$scratch/specs/state.json")
  if [ "$dep_check" = "[970]" ]; then
    common_test_pass "(rr.2) --write-edges with priority fields present: the edge was actually written to scratch state.json (task 971 depends on [970])"
  else
    common_test_fail "(rr.2) --write-edges with priority fields present: expected task 971 dependencies [970], got $dep_check"
  fi
}

# Case (ss): a default (non---write-edges) --next-batch run leaves scratch specs/state.json
# byte-identical BOTH with and without --goal (checksum before and after each run).
{
  scratch="$(build_scratch)"
  set_active_topics "$scratch" '["ss-topic"]'
  add_task_topic "$scratch" 980 not_started '["agent-system/extensions/core/ss-980"]' '[]' 'ss-topic'
  before_sha_unscoped="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  run_suggest "$scratch" --next-batch --session-id "$SID" > /dev/null
  after_sha_unscoped="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  before_sha_goal="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  run_suggest "$scratch" --next-batch --session-id "$SID" --goal ss-topic > /dev/null
  after_sha_goal="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  if [ "$before_sha_unscoped" = "$after_sha_unscoped" ] && [ "$before_sha_goal" = "$after_sha_goal" ]; then
    common_test_pass "(ss) default form leaves scratch state.json byte-identical, both with and without --goal"
  else
    common_test_fail "(ss) default form byte-identity failed: unscoped $before_sha_unscoped->$after_sha_unscoped goal $before_sha_goal->$after_sha_goal"
  fi
}

EXTERNAL_PREREQ_LABEL_TEST="external prerequisite (declared, not gated; status not checked)"

# =====================================================================================
# Case (tt): render_external_prerequisites() -- field present on an admitted task (the
# render_verdict_evidence() admit path). The rendered line is distinct from the "task N: admit"
# line and carries the pinned label, repo, anchor, and note.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task_external_prereq "$scratch" 990 not_started '["agent-system/extensions/core/tt-990"]' '[]' \
    '[{"repo":"sapience-hackathon","anchor":"offload-transport-proof","note":"waiting on the real-control proof there"}]'
  before_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  after_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 990$' \
      && echo "$out" | grep -qF "${EXTERNAL_PREREQ_LABEL_TEST}: sapience-hackathon / offload-transport-proof -- waiting on the real-control proof there"; then
    common_test_pass "(tt.1) field present: rendered once with the pinned label, repo, anchor, and note on an admitted task"
  else
    common_test_fail "(tt.1) field present: rc=$rc -- $out"
  fi
  if [ "$before_sha" = "$after_sha" ]; then
    common_test_pass "(tt.2) field present: scratch state.json is byte-identical (the renderer never writes)"
  else
    common_test_fail "(tt.2) scratch state.json changed: before=$before_sha after=$after_sha"
  fi
}

# =====================================================================================
# Case (uu): render_external_prerequisites() -- field absent. No external-prerequisite line
# appears anywhere in the output.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 991 not_started '["agent-system/extensions/core/uu-991"]' '[]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 991$' \
      && ! echo "$out" | grep -qF "${EXTERNAL_PREREQ_LABEL_TEST}"; then
    common_test_pass "(uu) field absent: no external-prerequisite line is rendered"
  else
    common_test_fail "(uu) field absent: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (vv): render_external_prerequisites() -- a malformed value prints one line pointing to
# validate-state.sh Check 17, never a jq error, never a crash, same exit status as (tt)/(uu).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task_external_prereq "$scratch" 992 not_started '["agent-system/extensions/core/vv-992"]' '[]' '"not-an-array"'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 992$' \
      && echo "$out" | grep -qF "${EXTERNAL_PREREQ_LABEL_TEST}: task 992 carries a malformed external_prerequisites value -- see validate-state.sh Check 17"; then
    common_test_pass "(vv) malformed value: names the defect and points to validate-state.sh Check 17, exit status unchanged"
  else
    common_test_fail "(vv) malformed value: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (ww): render_external_prerequisites() on the PROPOSE-ONLY path of
# propose_edge_for_pair() (Decision 4) -- both members of an exact-file_scope-colliding pair
# carry the field; without --write-edges, each is rendered exactly once WITHIN THIS PAIR'S OWN
# RENDERED BLOCK, distinct from the "proposed edge:" line and from the ordered-sequence
# "X, then Y" line. Scoped to the pair's own block (grep -A, not a whole-output count): Mode B's
# separate alternatives search may legitimately re-render one member again as part of a DIFFERENT
# disjoint option elsewhere in the same invocation (its own, equally correct, separate rendering
# occurrence) -- that is this suggester's pre-existing, unrelated-to-this-task behavior, not a
# double-render within one pair's own block, which is the property Decision 4 actually asserts.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task_external_prereq "$scratch" 993 researched '["agent-system/extensions/core/ww-shared"]' '[]' \
    '[{"repo":"repo-a","anchor":"anchor-a","note":"note-a"}]'
  add_task_external_prereq "$scratch" 994 researched '["agent-system/extensions/core/ww-shared"]' '[]' \
    '[{"repo":"repo-b","anchor":"anchor-b","note":"note-b"}]'
  before_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  after_sha="$(sha256sum "$scratch/specs/state.json" | awk '{print $1}')"
  pair_block="$(echo "$out" | grep -A6 -F '993, then 994')"
  count_a=$(echo "$pair_block" | grep -cF "repo-a / anchor-a -- note-a")
  count_b=$(echo "$pair_block" | grep -cF "repo-b / anchor-b -- note-b")
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '993, then 994' \
      && echo "$out" | grep -q -- '--depends-on-add=\[993\]' \
      && [ "$count_a" -eq 1 ] && [ "$count_b" -eq 1 ]; then
    common_test_pass "(ww.1) propose-only pair: each member's external prerequisite renders exactly once within this pair's own block, distinct from the proposed-edge and ordered-sequence lines"
  else
    common_test_fail "(ww.1) propose-only pair: rc=$rc count_a=$count_a count_b=$count_b -- $pair_block"
  fi
  if [ "$before_sha" = "$after_sha" ]; then
    common_test_pass "(ww.2) propose-only pair: scratch state.json is byte-identical"
  else
    common_test_fail "(ww.2) scratch state.json changed under the propose-only pair: before=$before_sha after=$after_sha"
  fi
}

# =====================================================================================
# Case (xx): render_external_prerequisites() on the --write-edges path of
# propose_edge_for_pair() -- both members are rendered exactly once EACH, WITHIN THIS PAIR'S OWN
# RENDERED BLOCK, via render_verdict_evidence()'s own post-reprobe call, never twice within that
# one block (Decision 4's "no pair is rendered twice" requirement -- see case (ww)'s own comment
# for why this is scoped to the block rather than the whole output).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task_external_prereq "$scratch" 995 researched '["agent-system/extensions/core/xx-shared"]' '[]' \
    '[{"repo":"repo-c","anchor":"anchor-c","note":"note-c"}]'
  add_task_external_prereq "$scratch" 996 researched '["agent-system/extensions/core/xx-shared"]' '[]' \
    '[{"repo":"repo-d","anchor":"anchor-d","note":"note-d"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID" --write-edges --diagnostics)"
  rc=$?
  pair_block="$(echo "$out" | grep -A10 -F '995, then 996')"
  count_c=$(echo "$pair_block" | grep -cF "repo-c / anchor-c -- note-c")
  count_d=$(echo "$pair_block" | grep -cF "repo-d / anchor-d -- note-d")
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'edge written' \
      && echo "$out" | grep -q 'task 995: admit' && echo "$out" | grep -q 'task 996: admit' \
      && [ "$count_c" -eq 1 ] && [ "$count_d" -eq 1 ]; then
    common_test_pass "(xx) --write-edges pair: each member's external prerequisite renders exactly once (never twice) within this pair's own block on the admitted re-probe path"
  else
    common_test_fail "(xx) --write-edges pair: rc=$rc count_c=$count_c count_d=$count_d -- $pair_block"
  fi
}

# =====================================================================================
# Case (yy): render_external_prerequisites() degradation -- `repo` naming a nonexistent path, an
# unreadable directory, or a directory holding a truncated specs/state.json each render the SAME
# line apart from the `repo` substring, exit status unchanged. This is the designed consequence
# of Decision 5/the render helper's own contract: `repo` is rendered as an opaque label, never
# resolved, opened, or read as a path -- so a degraded external repository changes nothing here.
# =====================================================================================
{
  scratch="$(build_scratch)"
  nonexistent_path="/nonexistent/sapience-hackathon-${RANDOM}${RANDOM}"
  unreadable_dir="$(mktemp -d)"
  chmod 000 "$unreadable_dir"
  truncated_dir="$(mktemp -d)"
  mkdir -p "$truncated_dir/specs"
  printf '{"active_projects": [' > "$truncated_dir/specs/state.json"
  add_task_external_prereq "$scratch" 997 not_started '["agent-system/extensions/core/yy-997"]' '[]' \
    "[{\"repo\":\"${nonexistent_path}\",\"anchor\":\"a997\",\"note\":\"n997\"}]"
  out_nonexistent="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc_nonexistent=$?

  scratch2="$(build_scratch)"
  add_task_external_prereq "$scratch2" 997 not_started '["agent-system/extensions/core/yy-997"]' '[]' \
    "[{\"repo\":\"${unreadable_dir}\",\"anchor\":\"a997\",\"note\":\"n997\"}]"
  out_unreadable="$(run_suggest "$scratch2" --next-batch --session-id "$SID")"
  rc_unreadable=$?

  scratch3="$(build_scratch)"
  add_task_external_prereq "$scratch3" 997 not_started '["agent-system/extensions/core/yy-997"]' '[]' \
    "[{\"repo\":\"${truncated_dir}\",\"anchor\":\"a997\",\"note\":\"n997\"}]"
  out_truncated="$(run_suggest "$scratch3" --next-batch --session-id "$SID")"
  rc_truncated=$?
  chmod 755 "$unreadable_dir"; rm -rf "$unreadable_dir" "$truncated_dir"

  line_nonexistent="$(echo "$out_nonexistent" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${nonexistent_path}|<PATH>|")"
  line_unreadable="$(echo "$out_unreadable" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${unreadable_dir}|<PATH>|")"
  line_truncated="$(echo "$out_truncated" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${truncated_dir}|<PATH>|")"
  if [ "$rc_nonexistent" -eq 0 ] && [ "$rc_unreadable" -eq 0 ] && [ "$rc_truncated" -eq 0 ] \
      && [ -n "$line_nonexistent" ] \
      && [ "$line_nonexistent" = "$line_unreadable" ] && [ "$line_unreadable" = "$line_truncated" ]; then
    common_test_pass "(yy) degraded repo (nonexistent path / unreadable dir / truncated state.json dir) renders the identical line apart from the path, same exit status 0"
  else
    common_test_fail "(yy) degradation case mismatch -- rc=$rc_nonexistent/$rc_unreadable/$rc_truncated nonexistent='$line_nonexistent' unreadable='$line_unreadable' truncated='$line_truncated'"
  fi
}

# =====================================================================================
# Case (zz1): the closure-preserving cap at the milestone-batch level (Phase 2 integration of
# Phase 1's dependency_closure_capped()) -- a nine-task chain (810-818) seeded by the milestone's
# own batch naming ONLY the last member (818); the upward pull reaches all the way back to 810,
# but MAX_TASKS=8 caps the render at the first 8 in predecessor-first order (810..817),
# trimming 818 off the tail rather than orphaning any rendered dependent.
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 810 not_started '["agent-system/extensions/core/zz1-810"]' '[]'
  for __zz1_n in 811 812 813 814 815 816 817 818; do
    add_task "$scratch" "$__zz1_n" not_started "[\"agent-system/extensions/core/zz1-${__zz1_n}\"]" "[$((__zz1_n - 1))]"
  done
  set_roadmap_batches "$scratch" '[{"task_ids":[818],"description":"Case zz1 tail-only batch"}]'
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 810,811,812,813,814,815,816,817$'; then
    common_test_pass "(zz1) a nine-task chain seeded by its own tail member caps at MAX_TASKS=8 over the predecessor-first order, never orphaning a rendered dependent"
  else
    common_test_fail "(zz1) closure-preserving cap at the milestone-batch level: rc=$rc -- $out"
  fi
}

# =====================================================================================
# Case (zz2): the closed-milestone exemption at the milestone-batch level -- 820 (implementing,
# covered by a CLOSED milestone's own batch) <- 821 (depends on 820, authored in the OPEN
# milestone M1's own batch alongside 820 itself). The closure must treat 820 as resolved (like a
# terminal task) rather than excluding 821 for depending on a non-terminal predecessor, and must
# never pull 820 itself into the render (it is done in substance per the closed-milestone rule).
# =====================================================================================
{
  scratch="$(build_scratch)"
  add_task "$scratch" 820 implementing '["agent-system/extensions/core/zz2-820"]' '[]'
  add_task "$scratch" 821 not_started '["agent-system/extensions/core/zz2-821"]' '[820]'
  jq '.roadmap_milestones = [
      {"id":"CLOSED1","title":"Done","aim":"a","progress":{"status":"closed","closed":"2026-01-01"},
       "batches":[{"task_ids":[820],"description":"zz2 closed-milestone batch"}]},
      {"id":"M1","title":"Fixture milestone","aim":"Fixture aim","progress":{"status":"active"},
       "batches":[{"task_ids":[821],"description":"zz2 open batch"}]}]' \
    "$scratch/specs/state.json" > "$scratch/specs/state.json.tmp"
  mv "$scratch/specs/state.json.tmp" "$scratch/specs/state.json"
  out="$(run_suggest "$scratch" --next-batch --session-id "$SID")"
  rc=$?
  if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^/orchestrate 821$' && ! echo "$out" | grep -qE '(^|[^0-9])820([^0-9]|$)'; then
    common_test_pass "(zz2) a predecessor covered by a closed milestone is exempted at the milestone-batch level: its dependent renders alone, the predecessor itself never appears"
  else
    common_test_fail "(zz2) closed-milestone exemption at the milestone-batch level: rc=$rc -- $out"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
# task-ref-ok:end
