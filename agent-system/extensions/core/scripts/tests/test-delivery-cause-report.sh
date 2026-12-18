#!/usr/bin/env bash
# test-delivery-cause-report.sh - Regression suite for delivery-cause-report.sh and its rule
# module scripts/lib/delivery-cause.jq, over a fixture ledger. It pins the load-bearing claims
# mechanically: classification is total and single-valued; spelling variants of one class reach
# one cause; one normalised class splits across causes by its text discriminator and the
# cross-tab says so; rule order and the reported rule name; a text-only rule never fires without
# a delivery-surface token; a row written by a script is never counted as recorded by an agent;
# an all-silent cause is undisposed, never fixed; incidents, events and rows are three different
# figures; every source is read and labelled; and a run changes no file in the tree it reads.
#
# Structural model: scripts/tests/test-conclusion-promotion-candidates.sh (set -uo pipefail,
# lib/common.sh pass/fail helpers and PASSED/FAILED counters, deploy-tree-first subject
# resolution with each subject declared, one mktemp -d scratch <scratch>/.claude/scripts/{...}
# plus <scratch>/specs/ tree per case).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# subject or a sibling dependency was not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "delivery-cause-report.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/delivery-cause-report.sh" \
  "$SCRIPT_DIR/../delivery-cause-report.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
CAUSE_MODULE="$(common_test_resolve_subject "lib/delivery-cause.jq" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/delivery-cause.jq" \
  "$SCRIPT_DIR/../lib/delivery-cause.jq")" || exit 2
common_test_declare_subject "$CAUSE_MODULE"
CLASS_FOLD_MODULE="$(common_test_resolve_subject "lib/class-fold.jq" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/class-fold.jq" \
  "$SCRIPT_DIR/../lib/class-fold.jq")" || exit 2
common_test_declare_subject "$CLASS_FOLD_MODULE"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# --- build_scratch -- an isolated <scratch>/.claude/scripts/{...} tree holding the subject and
#     everything it loads, plus an empty <scratch>/specs/. Echoes the scratch root. The reader
#     is run with no REPO_ROOT set, so it resolves the scratch root from its own location. ---
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/delivery-cause-report.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$CAUSE_MODULE" "$scratch/.claude/scripts/lib/delivery-cause.jq"
  cp "$CLASS_FOLD_MODULE" "$scratch/.claude/scripts/lib/class-fold.jq"
  chmod +x "$scratch/.claude/scripts/delivery-cause-report.sh"
  echo "$scratch"
}

# run_report <scratch> [args...] -- runs the scratch's own copy with REPO_ROOT unset.
run_report() {
  local scratch="$1"; shift
  env -u REPO_ROOT bash "$scratch/.claude/scripts/delivery-cause-report.sh" "$@"
}

FIXTURE_SEQ=0
next_id() { FIXTURE_SEQ=$((FIXTURE_SEQ + 1)); printf '%s_%04d' "$1" "$FIXTURE_SEQ"; }

# central_issue <scratch> <origin_repo> <task_dir> <class> <what_happened> [resolution]
#   [tags_json] [timestamp] [file] -- appends one issue-origin envelope line to the central log
#   (or to <file> under specs/ when given). An empty resolution writes null.
central_issue() {
  local scratch="$1" repo="$2" task_dir="$3" class="$4" what="$5"
  local resolution="${6:-}" tags="${7:-}" ts="${8:-2026-01-02T00:00:00Z}" file="${9:-central-errors.jsonl}"
  [ -n "$tags" ] || tags='{}'
  jq -c -n --arg cid "$(next_id cen)" --arg eid "$(next_id iss)" --arg repo "$repo" \
    --arg task_dir "$task_dir" --arg class "$class" --arg what "$what" --arg resolution "$resolution" \
    --argjson tags "$tags" --arg ts "$ts" \
    '{central_id: $cid, recorded_at: $ts, origin_repo: $repo, origin_store: "issues.jsonl",
      entry: {entry_id: $eid, timestamp: $ts, kind: "issue", class: $class, severity: "minor",
              phase: null, dispatch_seq: null, what_happened: $what, evidence_path: null,
              estimated_cost: null,
              resolution: (if $resolution == "" then null else $resolution end),
              suggested_channel: null, tags: $tags, task_dir: $task_dir, session_id: "sess_fixture"}}' \
    >> "$scratch/specs/$file"
}

# central_event <scratch> <origin_repo> <task_number> <message> -- one event-origin blocker line.
central_event() {
  local scratch="$1" repo="$2" task="$3" message="$4"
  jq -c -n --arg cid "$(next_id cen)" --arg eid "$(next_id evt)" --arg repo "$repo" \
    --argjson task "$task" --arg message "$message" \
    '{central_id: $cid, recorded_at: "2026-01-03T00:00:00Z", origin_repo: $repo,
      origin_store: "events.jsonl",
      entry: {event_id: $eid, event_type: "error", category: "blocker",
              timestamp: "2026-01-03T00:00:00.000Z", session_id: "sess_fixture", task: $task,
              message: $message, detail: {}}}' \
    >> "$scratch/specs/central-errors.jsonl"
}

# local_entry <scratch> <dir under specs/> <kind> <class> <what_happened> [resolution] -- one
#   task-local issues.jsonl line.
local_entry() {
  local scratch="$1" dir="$2" kind="$3" class="$4" what="$5" resolution="${6:-}"
  mkdir -p "$scratch/specs/$dir"
  jq -c -n --arg eid "$(next_id iss)" --arg kind "$kind" --arg class "$class" --arg what "$what" \
    --arg resolution "$resolution" --arg task_dir "specs/${dir#archive/}" \
    '{entry_id: $eid, timestamp: "2026-01-04T00:00:00Z", kind: $kind, class: $class,
      severity: "minor", phase: null, dispatch_seq: null, what_happened: $what,
      evidence_path: null, estimated_cost: null,
      resolution: (if $resolution == "" then null else $resolution end),
      suggested_channel: null, tags: {}, task_dir: $task_dir, session_id: "sess_fixture"}' \
    >> "$scratch/specs/$dir/issues.jsonl"
}

# cause <json> <cause-id> <jq expr over the cause object> / residue likewise.
cause() { jq -r --arg id "$2" "[.causes[] | select(.id == \$id)][0] | $3" <<< "$1"; }
residue() { jq -r --arg id "$2" "[.residues[] | select(.id == \$id)][0] | $3" <<< "$1"; }

# tree_checksum <dir> -- one checksum over every file path and content under <dir>.
tree_checksum() {
  (cd "$1" && find . -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)
}

R1="/srv/alpha/app"
R2="/srv/beta/app"
# FIXTURE_N: the synthetic number the mechanical emitters interpolate into their own prose (a
# script-written row reads "... exited 8 for <word> <number>'s per-cycle commit"). Held in a
# variable so a fixture reproduces the emitter's shape without a literal reference in this file.
FIXTURE_N=1

# =====================================================================================
# Case (a): spelling variants of one class reach one cause, and every raw spelling is kept.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  central_issue "$scratch" "$R1" "specs/002_b" "scope-excursion" "an agent noted a path out of scope"
  central_issue "$scratch" "$R1" "specs/003_c" "Scope_Excursion" "an agent noted a path out of scope"
  out="$(run_report "$scratch")"
  rows="$(cause "$out" declaration-drift '.rows')"
  variants="$(cause "$out" declaration-drift '.class_variants | length')"
  if [ "$rows" = "3" ] && [ "$variants" = "3" ]; then
    common_test_pass "(a) spelling variants: three spellings reach declaration-drift, all three kept as class_variants"
  else
    common_test_fail "(a) spelling variants: rows=$rows variants=$variants"
  fi
}

# =====================================================================================
# Case (b): one normalised class splits across two causes by its text discriminator, and the
# class cross-tab marks that class as straddling.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "gate collision" "the task file_scope omits the generated index, so the commit dropped it"
  central_issue "$scratch" "$R1" "specs/002_b" "gate-collision" "a foreign uncommitted edit sat in the shared worktree during the gate run"
  central_issue "$scratch" "$R1" "specs/003_c" "gate collision" "two gates disagreed about a threshold"
  out="$(run_report "$scratch")"
  drift="$(cause "$out" declaration-drift '.rows')"
  territory="$(cause "$out" territory-contention '.rows')"
  straddling="$(jq -r '[.class_cross_tab[] | select(.canonical_class == "gate collision")][0] | "\(.straddling) \(.causes | length) \(.rows)"' <<< "$out")"
  if [ "$drift" = "1" ] && [ "$territory" = "1" ] && [ "$straddling" = "true 2 3" ]; then
    common_test_pass "(b) class split: 'gate collision' reaches two causes by discriminator and is marked straddling"
  else
    common_test_fail "(b) class split: drift=$drift territory=$territory cross_tab=[$straddling]"
  fi
}

# =====================================================================================
# Case (c): rule order and the reported rule name -- a named refusal outranks the class-wide
# rule its class would otherwise reach, and each entry carries the rule that assigned it.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "slice-series.sh refused with locked_slice_paths on the open request"
  central_issue "$scratch" "$R1" "specs/002_b" "scope excursion" "an agent noted a path out of scope"
  out="$(run_report "$scratch")"
  deadlock_rule="$(cause "$out" immutability-deadlock '.evidence[0].rule')"
  drift_rule="$(cause "$out" declaration-drift '.evidence[0].rule')"
  drift_rows="$(cause "$out" declaration-drift '.rows')"
  if [ "$deadlock_rule" = "immutability-named-refusal" ] \
    && [ "$drift_rule" = "declaration-scope-excursion-class" ] && [ "$drift_rows" = "1" ]; then
    common_test_pass "(c) rule order: the named refusal outranks the class rule, and each entry names its rule"
  else
    common_test_fail "(c) rule order: deadlock_rule=$deadlock_rule drift_rule=$drift_rule drift_rows=$drift_rows"
  fi
}

# =====================================================================================
# Case (d): a text-only rule does not fire without a delivery-surface token -- the same phrase
# reaches a cause only when the entry also names a delivery surface.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "observation" "a sibling task was busy at the time"
  central_issue "$scratch" "$R1" "specs/002_b" "observation" "a sibling task was busy in the same worktree"
  out="$(run_report "$scratch")"
  territory="$(cause "$out" territory-contention '.rows')"
  none="$(jq -r '.not_delivery_shaped.rows' <<< "$out")"
  rule="$(cause "$out" territory-contention '.evidence[0].rule')"
  if [ "$territory" = "1" ] && [ "$none" = "1" ] && [ "$rule" = "territory-text" ]; then
    common_test_pass "(d) surface token: a text-only rule fires only when a delivery surface is named"
  else
    common_test_fail "(d) surface token: territory=$territory not_delivery_shaped=$none rule=$rule"
  fi
}

# =====================================================================================
# Case (e): a row matching an emitter signature is 'emitter-constant' whatever its resolution
# holds -- a constant the script always writes is never counted as recorded by an agent.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "repository configuration" \
    "git-commit-scoped.sh exited 8 for task ${FIXTURE_N}'s per-cycle commit -- this repository's own specs tree is wholly gitignored" "fixed_inline"
  central_issue "$scratch" "$R1" "specs/002_b" "scope excursion" \
    "git-commit-scoped.sh dropped 'docs/a.md' from the commit pathspec" ""
  central_issue "$scratch" "$R1" "specs/003_c" "scope excursion" "an agent noted a path out of scope" "fixed_inline"
  out="$(run_report "$scratch")"
  skip_basis="$(residue "$out" repository-configuration-skip '"\(.rows) \(.resolution_basis["emitter-constant"]) \(.resolution_basis.recorded) \(.ledger_record)"')"
  drift_basis="$(cause "$out" declaration-drift '"\(.rows) \(.resolution_basis["emitter-constant"]) \(.resolution_basis.recorded) \(.resolution_basis.silent)"')"
  skip_values="$(residue "$out" repository-configuration-skip '.resolution_basis.emitter_constant_values.fixed_inline')"
  if [ "$skip_basis" = "1 1 0 no-agent-rows" ] && [ "$drift_basis" = "2 1 1 0" ] && [ "$skip_values" = "1" ]; then
    common_test_pass "(e) emitter constant: a script-written row is emitter-constant even with a non-null resolution"
  else
    common_test_fail "(e) emitter constant: skip=[$skip_basis] drift=[$drift_basis] skip_values=$skip_values"
  fi
}

# =====================================================================================
# Case (f): a cause whose agent-written rows are all silent reports 'all-silent', and the text
# rendering says undisposed -- never fixed.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "cross-task ownership/territory" "two dispatches edited one file"
  central_issue "$scratch" "$R1" "specs/002_b" "concurrency" "a sibling commit landed mid-phase"
  out="$(run_report "$scratch")"
  record="$(cause "$out" territory-contention '.ledger_record')"
  text="$(run_report "$scratch" --format text)"
  block="$(awk '/^== Cause .*\[territory-contention\]/{f=1} f&&/^$/{exit} f' <<< "$text")"
  if [ "$record" = "all-silent" ] \
    && grep -q "undisposed in the ledger's own record" <<< "$block" \
    && ! grep -qi 'fixed' <<< "$block"; then
    common_test_pass "(f) all-silent: the cause is undisposed in the ledger's own record, never fixed"
  else
    common_test_fail "(f) all-silent: ledger_record=$record" "$block"
  fi
}

# =====================================================================================
# Case (g): incidents, events and rows are three figures -- occurrence weighting and distinct
# (origin_repo, task_dir) counting.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "git-commit-scoped.sh dropped 5 paths" "" \
    '{"occurrence":{"count":5,"first_seen":"2026-01-01T00:00:00Z","last_seen":"2026-01-01T00:01:00Z"}}' "2026-01-05T00:00:00Z"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "git-commit-scoped.sh dropped 'x'" "" '{}' "2026-01-07T00:00:00Z"
  central_issue "$scratch" "$R1" "specs/002_b" "scope excursion" "git-commit-scoped.sh dropped 'y'" "" '{}' "2026-01-06T00:00:00Z"
  out="$(run_report "$scratch")"
  figures="$(cause "$out" declaration-drift '"\(.incidents) \(.events) \(.rows) \(.window.first) \(.window.last)"')"
  if [ "$figures" = "2 7 3 2026-01-05T00:00:00Z 2026-01-07T00:00:00Z" ]; then
    common_test_pass "(g) counting units: 2 incidents, 7 events, 3 rows, and the window spans the entries"
  else
    common_test_fail "(g) counting units: [$figures]"
  fi
}

# =====================================================================================
# Case (h): each residue is reached, an event-origin row (no class) lands in 'no-class', a
# delivery-remote transport row reaches the transport cause, and the classification is total.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_event "$scratch" "$R1" 7 "Artifact metadata written with status 'blocked'"
  central_issue "$scratch" "$R1" "specs/001_a" "infrastructure/transport unavailable" \
    "sapience-remember.sh failed for note 1/3 of task ${FIXTURE_N} (subject: the pull request was already merged): HTTP 503" "worked_around"
  central_issue "$scratch" "$R1" "specs/002_b" "infrastructure/transport unavailable" "the MCP server connection died mid-run"
  central_issue "$scratch" "$R1" "specs/003_c" "infrastructure/transport unavailable" "git push timed out reaching the forge"
  central_issue "$scratch" "$R1" "specs/004_d" "tooling" "the commit pathspec was built in an odd order"
  central_issue "$scratch" "$R1" "specs/005_e" "repository configuration" "git-commit-scoped.sh exited 9 for task ${FIXTURE_N}'s per-cycle commit" "fixed_inline"
  central_issue "$scratch" "$R1" "specs/006_f" "environment" "a binary was missing from PATH"
  out="$(run_report "$scratch")"
  got="$(jq -r '[(.residues[] | "\(.id)=\(.rows)"), "transport=\([.causes[] | select(.id == "transport")][0].rows)", "none=\(.not_delivery_shaped.rows)"] | join(" ")' <<< "$out")"
  want="repository-configuration-skip=1 backing-service-transport=2 delivery-unassigned=1 no-class=1 transport=1 none=1"
  vault_rule="$(residue "$out" backing-service-transport '[.evidence[].rule] | sort | join(",")')"
  total="$(jq -r '.total_entries' <<< "$out")"
  sum="$(jq -r '([.causes[].rows] | add) + ([.residues[].rows] | add) + .not_delivery_shaped.rows' <<< "$out")"
  if [ "$got" = "$want" ] && [ "$total" = "7" ] && [ "$sum" = "7" ] \
    && [ "$vault_rule" = "backing-service-transport-class,backing-service-transport-emitter" ]; then
    common_test_pass "(h) residues and totality: every residue reached, a vault row quoting delivery prose stays a residue, 7 entries sum to 7"
  else
    common_test_fail "(h) residues and totality: got=[$got] total=$total sum=$sum vault_rule=$vault_rule"
  fi
}

# =====================================================================================
# Case (i): two repositories sharing a basename stay distinct -- origin_repo is verbatim.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  central_issue "$scratch" "$R2" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  out="$(run_report "$scratch")"
  repos="$(cause "$out" declaration-drift '[.repositories[].origin_repo] | sort | join(" ")')"
  incidents="$(cause "$out" declaration-drift '.incidents')"
  if [ "$repos" = "$R1 $R2" ] && [ "$incidents" = "2" ]; then
    common_test_pass "(i) verbatim origin_repo: two repositories with one basename are two repositories and two incidents"
  else
    common_test_fail "(i) verbatim origin_repo: repos=[$repos] incidents=$incidents"
  fi
}

# =====================================================================================
# Case (j): every source is read and labelled -- the rotated generation, a task-local log and an
# archived task-local log -- and a 'kind: win' line is excluded, not classified.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  central_issue "$scratch" "$R1" "specs/002_b" "scope excursion" "an agent noted a path out of scope" "" '{}' \
    "2025-12-01T00:00:00Z" "central-errors.jsonl.1"
  local_entry "$scratch" "010_local" issue "scope excursion" "an agent noted a path out of scope"
  local_entry "$scratch" "010_local" win "reusable precedent" "the file_scope declaration was exactly right"
  local_entry "$scratch" "archive/011_old" issue "scope excursion" "an agent noted a path out of scope"
  out="$(run_report "$scratch")"
  by_source="$(cause "$out" declaration-drift '.by_source | "\(.central) \(.["central-rotated"]) \(.["task-local"]) \(.["task-local-archive"])"')"
  local_meta="$(jq -r '[.sources[] | select(.label == "task-local")][0] | "\(.present) \(.files) \(.lines) \(.excluded) \(.entries)"' <<< "$out")"
  own_repo="$(jq -r --arg root "$scratch" '[.causes[] | select(.id == "declaration-drift")][0].repositories | map(select(.origin_repo == $root))[0] | "\(.rows) \(.incidents)"' <<< "$out")"
  archive_task_dir="$(jq -r '[.causes[] | select(.id == "declaration-drift")][0].evidence | map(select(.source == "task-local-archive"))[0].task_dir' <<< "$out")"
  if [ "$by_source" = "1 1 1 1" ] \
    && [ "$local_meta" = "true 1 2 1 1" ] && [ "$own_repo" = "2 2" ] \
    && [ "$archive_task_dir" = "specs/011_old" ]; then
    common_test_pass "(j) sources: rotated, task-local and archived logs are read and labelled; a win line is excluded"
  else
    common_test_fail "(j) sources: by_source=[$by_source] local_meta=[$local_meta] own_repo=$own_repo archive_task_dir=$archive_task_dir"
  fi
}

# =====================================================================================
# Case (k): an absent ledger -- no central log, no task logs -- gives six zero-row causes, every
# one of them thin, and exit 0 in both formats.
# =====================================================================================
{
  scratch="$(build_scratch)"
  out="$(run_report "$scratch")"
  rc=$?
  shape="$(jq -r '"\(.causes | length) \([.causes[].rows] | add) \([.causes[] | select(.thin_evidence)] | length) \(.total_entries) \([.sources[] | select(.present)] | length)"' <<< "$out")"
  ids="$(jq -r '[.causes[].id] | join(" ")' <<< "$out")"
  run_report "$scratch" --format text >/dev/null
  rc_text=$?
  if [ "$rc" -eq 0 ] && [ "$rc_text" -eq 0 ] && [ "$shape" = "6 0 6 0 0" ] \
    && [ "$ids" = "declaration-drift authority-mismatch immutability-deadlock gate-ordering territory-contention transport" ]; then
    common_test_pass "(k) absent ledger: six zero-row causes in fixed order, exit 0 in both formats"
  else
    common_test_fail "(k) absent ledger: rc=$rc rc_text=$rc_text shape=[$shape] ids=[$ids]"
  fi
}

# =====================================================================================
# Case (l): an unparseable line is counted per source and never fatal.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  printf '%s\n' '{"central_id": "cen_truncated", "entry": {"class": "scope exc' >> "$scratch/specs/central-errors.jsonl"
  printf '%s\n' 'not json at all' >> "$scratch/specs/central-errors.jsonl"
  central_issue "$scratch" "$R1" "specs/002_b" "scope excursion" "an agent noted a path out of scope"
  out="$(run_report "$scratch")"
  rc=$?
  meta="$(jq -r '[.sources[] | select(.label == "central")][0] | "\(.lines) \(.unparseable) \(.entries)"' <<< "$out")"
  if [ "$rc" -eq 0 ] && [ "$meta" = "4 2 2" ]; then
    common_test_pass "(l) unparseable lines: counted (2 of 4) and skipped, exit 0"
  else
    common_test_fail "(l) unparseable lines: rc=$rc meta=[$meta]"
  fi
}

# =====================================================================================
# Case (m): the reader writes nothing -- a checksum over every file in the tree it reads is
# identical before and after a run in each format.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  central_event "$scratch" "$R1" 3 "a blocker"
  local_entry "$scratch" "010_local" issue "concurrency" "a sibling commit landed mid-phase"
  before="$(tree_checksum "$scratch")"
  count_before="$(find "$scratch" -type f | wc -l)"
  run_report "$scratch" >/dev/null
  run_report "$scratch" --format text >/dev/null
  after="$(tree_checksum "$scratch")"
  count_after="$(find "$scratch" -type f | wc -l)"
  if [ "$before" = "$after" ] && [ "$count_before" = "$count_after" ]; then
    common_test_pass "(m) read-only: the tree's checksum and file count are unchanged by a json and a text run"
  else
    common_test_fail "(m) read-only: before=$before after=$after files $count_before -> $count_after"
  fi
}

# =====================================================================================
# Case (n): usage -- an unknown argument, an unknown --format value and --help each exit 1 and
# print nothing on stdout.
# =====================================================================================
{
  scratch="$(build_scratch)"
  out_unknown="$(run_report "$scratch" --bogus 2>/dev/null)"; rc_unknown=$?
  out_format="$(run_report "$scratch" --format yaml 2>/dev/null)"; rc_format=$?
  out_help="$(run_report "$scratch" --help 2>/dev/null)"; rc_help=$?
  if [ "$rc_unknown" -eq 1 ] && [ "$rc_format" -eq 1 ] && [ "$rc_help" -eq 1 ] \
    && [ -z "$out_unknown$out_format$out_help" ]; then
    common_test_pass "(n) usage: unknown argument, unknown --format value and --help exit 1 with empty stdout"
  else
    common_test_fail "(n) usage: rc_unknown=$rc_unknown rc_format=$rc_format rc_help=$rc_help"
  fi
}

# =====================================================================================
# Case (o): thin evidence -- a cause under the floor carries the note; a cause at the floor
# does not.
# =====================================================================================
{
  scratch="$(build_scratch)"
  floor="$(jq -n -r -L "$scratch/.claude/scripts/lib" 'import "delivery-cause" as dc; dc::thin_evidence_floor')"
  i=0
  while [ "$i" -lt "$floor" ]; do
    central_issue "$scratch" "$R1" "specs/$(printf '%03d' "$i")_t" "concurrency" "a sibling commit landed mid-phase"
    i=$((i + 1))
  done
  central_issue "$scratch" "$R1" "specs/900_x" "tooling" "slice-series.sh refused with abandon_open_request on the open request"
  out="$(run_report "$scratch")"
  thin="$(jq -r '[.causes[] | "\(.id)=\(.thin_evidence)/\(has("thin_evidence_note"))"] | join(" ")' <<< "$out")"
  want="declaration-drift=true/true authority-mismatch=true/true immutability-deadlock=true/true gate-ordering=true/true territory-contention=false/false transport=true/true"
  if [ "$thin" = "$want" ]; then
    common_test_pass "(o) thin evidence: a cause under the floor ($floor rows) carries the note, a cause at the floor does not"
  else
    common_test_fail "(o) thin evidence: [$thin]"
  fi
}

# =====================================================================================
# Case (p): a pre-set REPO_ROOT is honoured -- the reader reads the tree it is pointed at, not
# the tree its own file sits in.
# =====================================================================================
{
  scratch_a="$(build_scratch)"
  scratch_b="$(build_scratch)"
  central_issue "$scratch_a" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope"
  out="$(REPO_ROOT="$scratch_b" bash "$scratch_a/.claude/scripts/delivery-cause-report.sh")"
  seen="$(jq -r '"\(.repo_root) \(.total_entries)"' <<< "$out")"
  if [ "$seen" = "$scratch_b 0" ]; then
    common_test_pass "(p) REPO_ROOT: a pre-set root is honoured over the script's own location"
  else
    common_test_fail "(p) REPO_ROOT: [$seen]"
  fi
}

# =====================================================================================
# Case (q): the rule module missing -- the reader refuses loudly with exit 1 and prints no
# report, instead of emitting an unclassified one.
# =====================================================================================
{
  scratch="$(build_scratch)"
  rm -f "$scratch/.claude/scripts/lib/delivery-cause.jq"
  out="$(run_report "$scratch" 2>/dev/null)"; rc=$?
  err="$(run_report "$scratch" 2>&1 >/dev/null)"
  if [ "$rc" -eq 1 ] && [ -z "$out" ] && grep -q 'could not load the delivery-cause jq module' <<< "$err"; then
    common_test_pass "(q) module load: a missing rule module is refused loudly with exit 1 and no report"
  else
    common_test_fail "(q) module load: rc=$rc out=[$out] err=[$err]"
  fi
}

# =====================================================================================
# Case (r): the rule table's own invariants -- every rule names a known cause or residue, rule
# names are unique, and every rule with no class restriction requires a delivery-surface token.
# =====================================================================================
{
  scratch="$(build_scratch)"
  verdict="$(jq -n -r -L "$scratch/.claude/scripts/lib" '
    import "delivery-cause" as dc;
    ([dc::causes[].id]) as $causes
    | ([dc::residues[].id]) as $residues
    | dc::rules as $rules
    | {
        known: ($rules | all(if .kind == "cause" then (.id as $i | $causes | index($i)) else (.id as $i | $residues | index($i)) end | . == null | not)),
        unique: (($rules | map(.name) | unique | length) == ($rules | length)),
        guarded: ($rules | all(if (.classes == null and ((.class_pattern // null) == null)) then .surface == true else true end)),
        six: (($causes | length) == 6 and ($causes | unique | length) == 6),
        stated: (dc::causes | all((.statement | type) == "string" and (.statement | length) > 20))
      }
    | "\(.known) \(.unique) \(.guarded) \(.six) \(.stated)"')"
  if [ "$verdict" = "true true true true true" ]; then
    common_test_pass "(r) rule table: six stated causes, unique rule names, known targets, and no unguarded text-only rule"
  else
    common_test_fail "(r) rule table: known/unique/guarded/six/stated = [$verdict]"
  fi
}

# =====================================================================================
# Case (s): every count line of the text rendering carries all three provenance labels, and the
# rendering closes by saying it files nothing.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "scope excursion" "an agent noted a path out of scope" "open"
  central_issue "$scratch" "$R1" "specs/002_b" "concurrency" "a sibling commit landed mid-phase"
  text="$(run_report "$scratch" --format text)"
  count_lines="$(grep -c '^ *Counts: ' <<< "$text")"
  labelled="$(grep '^ *Counts: ' <<< "$text" | grep 'recorded by an agent' | grep 'constant written by the emitter' | grep -c 'silent')"
  if [ "$count_lines" = "11" ] && [ "$labelled" = "11" ] \
    && grep -q '^This report files nothing\.' <<< "$text"; then
    common_test_pass "(s) text rendering: all 11 count lines carry the three provenance labels, and the report says it files nothing"
  else
    common_test_fail "(s) text rendering: count_lines=$count_lines labelled=$labelled" "$text"
  fi
}

# --- write_task_records <scratch> -- a live task store and an archive holding the records the
#     disposition cases resolve against: number 11 open, 12 completed with a last_updated, 13
#     completed in the archive with only an archived_at, 14 abandoned in the archive, 15
#     completed with no timestamp at all, and 16 present twice in the archive (the later wins). ---
write_task_records() {
  local scratch="$1"
  mkdir -p "$scratch/specs/archive"
  jq -n '{next_project_number: 20, active_projects: [
      {project_number: 11, project_name: "open_answer", title: "Open answer", status: "not_started"},
      {project_number: 12, project_name: "done_answer", title: "Done answer", status: "completed",
       last_updated: "2026-01-05T12:00:00Z"},
      {project_number: 15, project_name: "undated_answer", title: "Undated answer", status: "completed"}
    ]}' > "$scratch/specs/state.json"
  jq -n '{completed_projects: [
      {project_number: 13, project_name: "archived_answer", title: "Archived answer", status: "completed",
       archived_at: "2026-01-01T00:00:00Z"},
      {project_number: 16, project_name: "earlier_holder", title: "Earlier holder", status: "abandoned",
       last_updated: "2025-06-01T00:00:00Z"}
    ], archived_projects: [
      {project_number: 14, project_name: "dropped_answer", title: "Dropped answer", status: "abandoned",
       last_updated: "2026-01-02T00:00:00Z"},
      {project_number: 16, project_name: "later_holder", title: "Later holder", status: "completed",
       last_updated: "2026-01-06T12:00:00Z"}
    ]}' > "$scratch/specs/archive/state.json"
}

# write_dispositions <scratch> <json> -- the hand-maintained record, written by the fixture only.
write_dispositions() {
  mkdir -p "$1/specs/telemetry"
  printf '%s\n' "$2" > "$1/specs/telemetry/cause-dispositions.json"
}

# disposition_ledger <scratch> -- territory rows on three days (one before and two after the
# completed answer's last_updated) and one declaration-drift row.
disposition_ledger() {
  local scratch="$1"
  central_issue "$scratch" "$R1" "specs/001_a" "concurrency" "a sibling commit landed mid-phase" "" '{}' "2026-01-04T00:00:00Z"
  central_issue "$scratch" "$R1" "specs/002_b" "concurrency" "a sibling commit landed mid-phase" "open" '{}' "2026-01-06T00:00:00Z"
  central_issue "$scratch" "$R1" "specs/003_c" "concurrency" "a sibling commit landed mid-phase" "" '{}' "2026-01-07T00:00:00Z"
  central_issue "$scratch" "$R1" "specs/004_d" "scope excursion" "an agent noted a path out of scope" "fixed_inline" '{}' "2026-01-07T00:00:00Z"
}

FULL_RECORD='{"schema": 1, "operator_reviewed": false, "causes": {
  "declaration-drift": {"tasks": [{"number": 11, "basis": "addresses the declaration"}]},
  "territory-contention": {"tasks": [{"number": 12, "basis": "isolates the runs"}], "note": "a note for the reader"},
  "authority-mismatch": {"ground": "accepted: the forge is consulted by hand at this step"},
  "immutability-deadlock": {"tasks": [{"number": 14, "basis": "was meant to"}, {"number": 999, "basis": "never filed"}]},
  "gate-ordering": {"tasks": [{"number": 13, "basis": "reorders the gate"}, {"number": 15, "basis": "undated"}, {"number": 16, "basis": "recurring number"}]}
}}'

# =====================================================================================
# Case (t): dispositions -- answered by an open task, answered by a completed task with its rows
# after completion, grounded, gap with listed tasks that do not answer (abandoned, unresolved),
# a task resolved from the archive, and gap by omission.
# =====================================================================================
{
  scratch="$(build_scratch)"
  disposition_ledger "$scratch"
  write_task_records "$scratch"
  write_dispositions "$scratch" "$FULL_RECORD"
  out="$(run_report "$scratch")"
  dispositions="$(jq -r '[.causes[] | "\(.id)=\(.disposition)"] | join(" ")' <<< "$out")"
  want="declaration-drift=answered authority-mismatch=grounded immutability-deadlock=gap gate-ordering=answered territory-contention=answered transport=gap"
  open_task="$(cause "$out" declaration-drift '.disposition_detail.tasks[0] | "\(.number) \(.status) \(.title) \(.answers) \(.where) \(has("completed_at"))"')"
  done_task="$(cause "$out" territory-contention '.disposition_detail.tasks[0] | "\(.status) \(.completed_at) \(.rows_after_completion) \(.rows_after_completion_basis.recorded) \(.rows_after_completion_basis.silent)"')"
  ground="$(cause "$out" authority-mismatch '.disposition_detail.ground')"
  dead="$(cause "$out" immutability-deadlock '.disposition_detail | "\(.tasks[0].resolved)/\(.tasks[0].answers)/\(.tasks[0].why_not) \(.tasks[1].resolved)/\(.tasks[1].answers) \(.gap_reason)"')"
  archived="$(cause "$out" gate-ordering '.disposition_detail.tasks | "\(.[0].where) \(.[0].status) \(.[0].completed_at) | \(.[1].rows_after_completion) \(.[1] | has("rows_after_completion_reason")) | \(.[2].title) \(.[2].status)"')"
  omitted="$(cause "$out" transport '.disposition_detail.gap_reason')"
  if [ "$dispositions" = "$want" ] \
    && [ "$open_task" = "11 not_started Open answer true active false" ] \
    && [ "$done_task" = "completed 2026-01-05T12:00:00Z 2 1 1" ] \
    && [ "$ground" = "accepted: the forge is consulted by hand at this step" ] \
    && [ "$dead" = "true/false/abandoned false/false no listed task answers this cause and no ground is stated" ] \
    && [ "$archived" = "archive completed 2026-01-01T00:00:00Z | null true | Later holder completed" ] \
    && [ "$omitted" = "the dispositions record has no entry for this cause" ]; then
    common_test_pass "(t) dispositions: answered (open, completed with rows after completion, archive-resolved), grounded, and gap (non-answering tasks, omission)"
  else
    common_test_fail "(t) dispositions: [$dispositions] open=[$open_task] done=[$done_task] ground=[$ground] dead=[$dead] archived=[$archived] omitted=[$omitted]"
  fi
}

# =====================================================================================
# Case (u): a disposition is never derived from resolution -- a cause whose only row is recorded
# fixed_inline is still the gap when the record does not name it, and a cause with no rows at
# all is still answered when the record names a task for it.
# =====================================================================================
{
  scratch="$(build_scratch)"
  central_issue "$scratch" "$R1" "specs/001_a" "infrastructure/transport unavailable" "git push timed out reaching the forge" "fixed_inline"
  write_task_records "$scratch"
  write_dispositions "$scratch" '{"schema": 1, "operator_reviewed": true, "causes": {"gate-ordering": {"tasks": [{"number": 11, "basis": "b"}]}}}'
  out="$(run_report "$scratch")"
  transport="$(cause "$out" transport '"\(.rows) \(.resolution_basis.recorded) \(.disposition)"')"
  ordering="$(cause "$out" gate-ordering '"\(.rows) \(.disposition)"')"
  if [ "$transport" = "1 1 gap" ] && [ "$ordering" = "0 answered" ]; then
    common_test_pass "(u) disposition source: a recorded resolution does not dispose a cause, and the record alone does"
  else
    common_test_fail "(u) disposition source: transport=[$transport] gate-ordering=[$ordering]"
  fi
}

# =====================================================================================
# Case (v): every cause is the gap when the record is absent, when it does not parse, and when
# it parses to an unexpected shape -- and dispositions_file says which.
# =====================================================================================
{
  scratch="$(build_scratch)"
  disposition_ledger "$scratch"
  write_task_records "$scratch"
  absent="$(run_report "$scratch" | jq -r '"\([.causes[] | select(.disposition == "gap")] | length) \(.dispositions_file.present) \(.dispositions_file.parse_ok) \(.dispositions_file.operator_reviewed)"')"
  write_dispositions "$scratch" '{"schema": 1, "causes": {"transport": {"tasks": [{"number": 11'
  out="$(run_report "$scratch")"; rc=$?
  broken="$(jq -r '"\([.causes[] | select(.disposition == "gap")] | length) \(.dispositions_file.present) \(.dispositions_file.parse_ok)"' <<< "$out")"
  broken_reason="$(cause "$out" transport '.disposition_detail.gap_reason')"
  broken_text="$(run_report "$scratch" --format text | grep -c '^Dispositions record: .* present but unparseable, so every cause below is rendered as the gap$')"
  write_dispositions "$scratch" '{"schema": 1, "causes": ["transport"]}'
  misshapen="$(run_report "$scratch" | jq -r '"\([.causes[] | select(.disposition == "gap")] | length) \(.dispositions_file.parse_ok)"')"
  if [ "$absent" = "6 false false false" ] && [ "$rc" -eq 0 ] && [ "$broken" = "6 true false" ] \
    && [ "$broken_text" = "1" ] && [ "$misshapen" = "6 false" ] \
    && [ "$broken_reason" = "the dispositions record at specs/telemetry/cause-dispositions.json could not be parsed" ]; then
    common_test_pass "(v) record absent, unparseable or misshapen: all six causes are the gap, stated, exit 0"
  else
    common_test_fail "(v) record states: absent=[$absent] rc=$rc broken=[$broken] broken_text=$broken_text misshapen=[$misshapen] reason=[$broken_reason]"
  fi
}

# =====================================================================================
# Case (w): the text rendering of dispositions -- the record's review status in the header, one
# disposition line per cause, the answering task with its live status, the non-answering tasks
# named as such, the note, and every count line still carrying its provenance labels.
# =====================================================================================
{
  scratch="$(build_scratch)"
  disposition_ledger "$scratch"
  write_task_records "$scratch"
  write_dispositions "$scratch" "$FULL_RECORD"
  text="$(run_report "$scratch" --format text)"
  disposition_lines="$(grep -c '^   Disposition: \(answered\|grounded\|gap\) -- ' <<< "$text")"
  count_lines="$(grep -c '^ *Counts: ' <<< "$text")"
  labelled="$(grep '^ *Counts: ' <<< "$text" | grep 'recorded by an agent' | grep 'constant written by the emitter' | grep -c 'silent')"
  ok=true
  grep -q '^Dispositions record: specs/telemetry/cause-dispositions.json -- present, operator_reviewed: false (its links are a proposal not yet confirmed by the operator)$' <<< "$text" || ok=false
  grep -q '\[not_started\] Open answer -- basis: addresses the declaration$' <<< "$text" || ok=false
  grep -q '\[completed\] Done answer -- basis: isolates the runs -- 2 rows recorded after its completion at 2026-01-05T12:00:00Z (1 recorded by an agent, 0 constant written by the emitter, 1 silent); Another repository receives a fix only on its next redeploy' <<< "$text" || ok=false
  grep -q '\[abandoned\] Dropped answer -- does not answer (abandoned)' <<< "$text" || ok=false
  grep -q ' 999 -- does not answer (unresolved: not found in specs/state.json or specs/archive/state.json)' <<< "$text" || ok=false
  grep -q '^   Disposition: grounded -- accepted as it stands on this ground: accepted: the forge is consulted by hand at this step$' <<< "$text" || ok=false
  grep -q 'rows after completion: unknown (the task record carries neither last_updated nor archived_at)' <<< "$text" || ok=false
  grep -q '^     Note: a note for the reader$' <<< "$text" || ok=false
  write_dispositions "$scratch" '{"schema": 1, "operator_reviewed": true, "causes": {}}'
  reviewed="$(run_report "$scratch" --format text | grep -c '^Dispositions record: .* -- present, operator_reviewed: true$')"
  if [ "$ok" = true ] && [ "$disposition_lines" = "6" ] && [ "$count_lines" = "11" ] && [ "$labelled" = "11" ] \
    && [ "$reviewed" = "1" ]; then
    common_test_pass "(w) disposition rendering: review status in the header, six disposition lines, tasks with live status, labelled counts"
  else
    common_test_fail "(w) disposition rendering: ok=$ok disposition_lines=$disposition_lines count_lines=$count_lines labelled=$labelled reviewed=$reviewed" "$text"
  fi
}

# =====================================================================================
# Case (x): the reader never writes the dispositions record or a task record -- with all of them
# present, the tree's checksum is unchanged by a run in each format.
# =====================================================================================
{
  scratch="$(build_scratch)"
  disposition_ledger "$scratch"
  write_task_records "$scratch"
  write_dispositions "$scratch" "$FULL_RECORD"
  record_before="$(sha256sum "$scratch/specs/telemetry/cause-dispositions.json" | cut -d' ' -f1)"
  before="$(tree_checksum "$scratch")"
  run_report "$scratch" >/dev/null
  run_report "$scratch" --format text >/dev/null
  record_after="$(sha256sum "$scratch/specs/telemetry/cause-dispositions.json" | cut -d' ' -f1)"
  after="$(tree_checksum "$scratch")"
  if [ "$record_before" = "$record_after" ] && [ "$before" = "$after" ]; then
    common_test_pass "(x) read-only with dispositions: the record's checksum and the whole tree's are unchanged"
  else
    common_test_fail "(x) read-only with dispositions: record $record_before -> $record_after, tree $before -> $after"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
