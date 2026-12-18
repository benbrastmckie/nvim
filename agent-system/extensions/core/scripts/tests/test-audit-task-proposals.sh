#!/usr/bin/env bash
# test-audit-task-proposals.sh - Hermetic fixture suite for scripts/audit-task-proposals.sh.
#
# Reproduces the motivating backlog-reconciliation incident (three proposals compared against a
# synthetic backlog standing in for the real 309/310/311-vs-272/302 episode) and the extended
# closed-record acceptance cases from context/patterns/backlog-reconciliation.md. Every fixture
# state/archive file here is synthetic and written to a `mktemp -d` workdir -- this suite never
# reads or writes the live specs/state.json or specs/archive/state.json.
#
# Structural model: test-lint-state-writer-boundary.sh (common_test_repo_root, the explicit
# mode-selectable subject resolver in lib/common.sh, common_test_workdir_init,
# common_test_pass/fail/info, PASSED/FAILED counters).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT_RESOLVED="$(common_test_repo_root "$SCRIPT_DIR")"
SCRIPT_UNDER_TEST="$(common_test_resolve_subject "audit-task-proposals.sh" "deploy-tree-first" \
  "$REPO_ROOT_RESOLVED/.claude/scripts/audit-task-proposals.sh" \
  "$SCRIPT_DIR/../audit-task-proposals.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"

# audit-task-proposals.sh sources lib/file-scope-overlap.sh via deploy-root-guard.sh unless
# REPO_ROOT is already set -- export it unconditionally (harmless for the deployed-path case,
# required for the source-store-fallback case) so this suite runs from either tree, matching
# audit-task-proposals.sh's own documented REPO_ROOT override convention.
export REPO_ROOT="$REPO_ROOT_RESOLVED"

PASSED=0
FAILED=0
common_test_workdir_init

# Snapshot specs/** BEFORE any fixture runs, so the "specs/** untouched" assertion near the end
# compares before/after rather than asserting the whole tree is pristine -- a concurrently
# dispatched task's own uncommitted specs/ work (including this very task's own in-flight
# progress files) must never make this suite report a false failure.
SPECS_STATUS_BEFORE="$(cd "$REPO_ROOT_RESOLVED" 2>/dev/null && git status --porcelain specs/ 2>/dev/null || true)"

run_audit() {
  # run_audit <proposals-file> <state-file> <archive-file>
  bash "$SCRIPT_UNDER_TEST" --proposals-file "$1" --state-file "$2" --archive-file "$3"
}

# --- Helpers for Fixtures F/G's numeric score assertions and the pre-Phase-1 red proof. ---
#
# record_verdict's open-side branch chain suppresses a record ENTIRELY (jq `empty`) when
# mechanical_class is "none"/"overlap" (not exact/subset/superset), the semantic score is below
# threshold, and the record is not scope-blind -- there is no output line to read a
# mechanical_class or semantic_score off of in that (correct, intended) case. probe_pair() below
# re-invokes the SAME real `record_verdict` def from a script blob (current source, or a
# materialized git-historical blob) with the threshold argument forced to 0, which only flips
# the emit-or-suppress decision (sem_score >= 0 is always true) and never touches the score
# computation itself -- this is how Fixtures F/G can assert the REAL mechanical_class/
# semantic_score numerically even for a pair the normal 0.4-threshold CLI path correctly
# suppresses to no verdict at all.

# extract_jq_defs_only <script_path>: print just the `def` chain inside <script_path>'s
# JQ_PROGRAM_BODY heredoc, stopping before that body's own trailing top-level pipeline (which
# begins at the `($live_arr[0]) as $live_doc |` line) -- callers append their OWN final
# expression instead of that one.
extract_jq_defs_only() {
  awk '
    /^read -r -d .. JQ_PROGRAM_BODY/ { flag=1; next }
    /^\(\$live_arr\[0\]\) as \$live_doc \|/ { exit }
    /^JQPROG$/ { exit }
    flag { print }
  ' "$1"
}

# probe_pair <script_path> <lib_dir> <state_file> <archive_file> <record_project_number>
#            <proposal_jq_literal> <record_verdict_call>
# <lib_dir> must contain file-scope-overlap.sh (the same one <script_path> itself sources, or --
# for a materialized git-historical blob with no adjacent lib/ -- a copy materialized from the
# same historical commit). <record_verdict_call> is literal jq text, e.g.
# 'record_verdict($p; $r; 0; $df; $N)' for a defs chain carrying document_frequency/idf, or
# 'record_verdict($p; $r; 0)' for a pre-Phase-1 chain that does not.
probe_pair() {
  local script_path="$1" lib_dir="$2" state_file="$3" archive_file="$4" record_num="$5" \
    proposal_lit="$6" rv_call="$7"
  local overlap_defs=""
  if [[ -r "$lib_dir/file-scope-overlap.sh" ]]; then
    overlap_defs="$(. "$lib_dir/file-scope-overlap.sh"; printf '%s' "$FILE_SCOPE_OVERLAP_JQ_DEFS")"
  fi
  local defs_only
  defs_only="$(extract_jq_defs_only "$script_path")"
  local df_bind=""
  if printf '%s' "$defs_only" | grep -q '^def document_frequency'; then
    df_bind='document_frequency($corpus) as $df | ($corpus|length) as $N |'
  fi
  local final_expr
  final_expr="
(\$live_arr[0]) as \$live_doc |
(\$archive_arr[0]) as \$archive_doc |
full_corpus(\$live_doc; \$archive_doc) as \$corpus |
${df_bind}
(\$corpus[] | select(.project_number == ${record_num})) as \$r |
(${proposal_lit}) as \$p |
${rv_call}
"
  jq -n \
    --slurpfile live_arr <(jq -c '.' "$state_file") \
    --slurpfile archive_arr <(jq -c '.' "$archive_file") \
    "$overlap_defs"$'\n'"$defs_only"$'\n'"$final_expr"
}

# num_lt <value> <threshold>: print "true"/"false" -- plain `[` numeric comparison mishandles
# jq's floating-point output, so route the comparison back through jq. (The pre-Phase-1 red
# proof's own ">= 0.4" check is a one-time implementation-phase step, recorded in
# .phase-notes/phase-2.md, never wired into this hermetic suite -- see the plan's Risks &
# Mitigations decision note on why this suite must not depend on git history -- so only the
# "below threshold" direction is needed here.)
num_lt() { jq -n --argjson v "$1" --argjson t "$2" '$v < $t'; }

# =====================================================================
# Fixture A: the motivating incident -- subset-of-open (302-analog), duplicate-of-open
# (272-analog, caught ONLY by the semantic pass with exactly one shared path), genuinely-new.
# =====================================================================
common_test_info "=== Fixture A: motivating incident (subset / duplicate-by-semantics / new) ==="

FXA_DIR="$WORKDIR/fixture-a"
mkdir -p "$FXA_DIR/archive"
cat > "$FXA_DIR/state.json" << 'EOF'
{
  "active_projects": [
    {"project_number": 302, "project_name": "widen_gate_cost_ledger_reconciliation",
     "status": "not_started",
     "title": "Reconcile the gate-cost ledger across three disagreeing line numbers",
     "description": "The gate-cost ledger disagrees with the live measurement at three specific line numbers in the cost table; reconcile all three and widen the ledger format to carry a measured-at timestamp.",
     "file_scope": ["scripts/gate-cost-ledger.sh", "docs/reference/gate-cost-table.md", "scripts/tests/test-gate-cost-ledger.sh"]},
    {"project_number": 272, "project_name": "fix_task_lock_heartbeat_never_fires",
     "status": "not_started",
     "title": "Task-lock heartbeat never fires, session registry goes stale",
     "description": "The session-registry heartbeat mechanism documented in task-lock.md and orchestrator-runtime-files.md never actually fires in practice, so session-registry contention checks observe stale data; also covers gaps in test-conflict-predicate.sh and test-session-registry.sh.",
     "file_scope": ["scripts/task-lock.sh", "context/standards/orchestrator-runtime-files.md", "context/patterns/task-lock.md", "scripts/tests/test-session-registry.sh", "scripts/tests/test-conflict-predicate.sh"]}
  ]
}
EOF
echo '{}' > "$FXA_DIR/archive/state.json"

cat > "$FXA_DIR/proposals.json" << 'EOF'
[
  {"id": "309-analog", "title": "Reconcile the gate-cost ledger at three line numbers",
   "description": "Three specific line numbers in the gate-cost table disagree with the live measurement; reconcile them.",
   "file_scope": ["docs/reference/gate-cost-table.md"]},
  {"id": "310-analog", "title": "Session heartbeat never fires for task-lock sessions",
   "description": "The heartbeat mechanism for session registry contention never fires in practice, causing stale session data for task-lock.sh contention checks.",
   "file_scope": ["scripts/task-lock.sh", "scripts/session-monitor.sh", "context/standards/session-registry-notes.md", "scripts/tests/test-heartbeat-liveness.sh"]},
  {"id": "311-analog", "title": "Introduce a BUILD_HEAVY weight classification for dispatch scheduling",
   "description": "No open record anywhere mentions BUILD_HEAVY or build-weight classification; this is new scheduling metadata.",
   "file_scope": ["scripts/lib/dispatch-weight.sh"]}
]
EOF

FXA_OUT="$WORKDIR/fixture-a-out.ndjson"
if run_audit "$FXA_DIR/proposals.json" "$FXA_DIR/state.json" "$FXA_DIR/archive/state.json" > "$FXA_OUT" 2>"$WORKDIR/fixture-a-err.txt"; then
  common_test_pass "Fixture A: audit ran to completion (exit 0)"
else
  common_test_fail "Fixture A: audit exited non-zero: $(cat "$WORKDIR/fixture-a-err.txt")"
fi

fxa_verdict() {
  jq -r --arg id "$1" --arg verdict "$2" --argjson pnum "$3" \
    'select(.proposal.id == $id) | .verdicts[] | select(.verdict == $verdict and .project_number == $pnum) | .verdict' \
    "$FXA_OUT"
}

if [[ "$(fxa_verdict "309-analog" "subset-of-open" 302)" == "subset-of-open" ]]; then
  common_test_pass "Fixture A: 309-analog yields subset-of-open naming 302"
else
  common_test_fail "Fixture A: 309-analog did not yield subset-of-open naming 302:
$(jq -c 'select(.proposal.id=="309-analog")' "$FXA_OUT")"
fi

if [[ "$(fxa_verdict "310-analog" "duplicate-of-open" 272)" == "duplicate-of-open" ]]; then
  common_test_pass "Fixture A: 310-analog yields duplicate-of-open naming 272"
else
  common_test_fail "Fixture A: 310-analog did not yield duplicate-of-open naming 272:
$(jq -c 'select(.proposal.id=="310-analog")' "$FXA_OUT")"
fi

# Prove the mechanical pass ALONE is insufficient for the 310-analog case: its mechanical_class
# must be "overlap" (weak, partial), never "exact"/"subset"/"superset" (which would mean the
# mechanical pass alone already conclusively caught it) -- and the shared path count must be 1.
fxa_310_mech="$(jq -r 'select(.proposal.id=="310-analog") | .verdicts[] | select(.project_number==272) | .mechanical_class' "$FXA_OUT")"
fxa_310_shared_count="$(jq -r '[select(.proposal.id=="310-analog") | .verdicts[] | select(.project_number==272) | .shared_paths[]?] | length' "$FXA_OUT" 2>/dev/null || echo "err")"
if [[ "$fxa_310_mech" == "overlap" ]]; then
  common_test_pass "Fixture A: 310-analog's mechanical pass alone found only a weak 'overlap' (not exact/subset/superset) -- the semantic pass did the real work"
else
  common_test_fail "Fixture A: 310-analog's mechanical_class was '$fxa_310_mech', expected 'overlap' (proves mechanical pass alone is insufficient)"
fi

if jq -e 'select(.proposal.id=="310-analog") | .verdicts[] | select(.project_number==272) | (.shared_paths // []) | length == 1' "$FXA_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture A: 310-analog shares exactly ONE path with 272"
else
  common_test_fail "Fixture A: 310-analog's shared_paths count was not exactly 1 (got: $fxa_310_shared_count)"
fi

if jq -e 'select(.proposal.id=="311-analog") | .verdicts == [{"verdict":"genuinely-new"}]' "$FXA_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture A: 311-analog yields exactly genuinely-new (no corpus record declares a scope, so every corpus record also surfaces as scope-blind -- assert genuinely-new is still present among them)"
elif jq -e 'select(.proposal.id=="311-analog") | .verdicts[] | select(.verdict=="genuinely-new")' "$FXA_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture A: 311-analog's verdict list includes genuinely-new"
else
  common_test_fail "Fixture A: 311-analog did not yield genuinely-new:
$(jq -c 'select(.proposal.id=="311-analog")' "$FXA_OUT")"
fi

# =====================================================================
# Fixture B: closed record in the ARCHIVE -- covered-by-closed naming project_name + artifact.
# =====================================================================
common_test_info "=== Fixture B: closed record in the archive ==="

FXB_DIR="$WORKDIR/fixture-b"
mkdir -p "$FXB_DIR/archive"
echo '{"active_projects": []}' > "$FXB_DIR/state.json"
cat > "$FXB_DIR/archive/state.json" << 'EOF'
{
  "completed_projects": [
    {"project_number": 9001, "project_name": "archived_widget_doohickey_fix", "status": "completed",
     "title": "Fix the widget doohickey race condition",
     "description": "Resolved a race condition in the widget doohickey teardown path.",
     "file_scope": ["src/widget/doohickey.sh"],
     "artifacts": [{"type": "summary", "path": "specs/archive/old/01_doohickey-summary.md"}]}
  ],
  "archived_projects": [],
  "abandoned_projects": []
}
EOF
echo '[{"id": "fxb-1", "title": "Widget doohickey race condition", "description": "A race condition exists in widget doohickey teardown.", "file_scope": ["src/widget/doohickey.sh"]}]' > "$FXB_DIR/proposals.json"

FXB_OUT="$WORKDIR/fixture-b-out.ndjson"
run_audit "$FXB_DIR/proposals.json" "$FXB_DIR/state.json" "$FXB_DIR/archive/state.json" > "$FXB_OUT" 2>"$WORKDIR/fixture-b-err.txt"

if jq -e '.verdicts[] | select(.verdict == "covered-by-closed" and .project_number == 9001 and .project_name == "archived_widget_doohickey_fix" and (.discharging_artifact.path == "specs/archive/old/01_doohickey-summary.md"))' "$FXB_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture B: archived record yields covered-by-closed with project_name + discharging_artifact"
else
  common_test_fail "Fixture B: did not find the expected covered-by-closed verdict:
$(cat "$FXB_OUT")"
fi

# =====================================================================
# Fixture C: closed record still RESIDENT in the live state file (status: completed).
# =====================================================================
common_test_info "=== Fixture C: closed record still resident in the live state file ==="

FXC_DIR="$WORKDIR/fixture-c"
mkdir -p "$FXC_DIR/archive"
cat > "$FXC_DIR/state.json" << 'EOF'
{
  "active_projects": [
    {"project_number": 777, "project_name": "fix_widget_teardown_race_live", "status": "completed",
     "title": "Fix widget teardown race (live, not yet archived)",
     "description": "Resolved a race in widget teardown; still awaiting archival.",
     "file_scope": ["src/widget/teardown.sh"],
     "artifacts": [{"type": "summary", "path": "specs/777_fix_widget_teardown_race_live/summaries/01-summary.md"}]}
  ]
}
EOF
echo '{}' > "$FXC_DIR/archive/state.json"
echo '[{"id": "fxc-1", "title": "Widget teardown race", "description": "A race exists in widget teardown.", "file_scope": ["src/widget/teardown.sh"]}]' > "$FXC_DIR/proposals.json"

FXC_OUT="$WORKDIR/fixture-c-out.ndjson"
run_audit "$FXC_DIR/proposals.json" "$FXC_DIR/state.json" "$FXC_DIR/archive/state.json" > "$FXC_OUT" 2>"$WORKDIR/fixture-c-err.txt"

if jq -e '.verdicts[] | select(.verdict == "covered-by-closed" and .project_number == 777 and .project_name == "fix_widget_teardown_race_live" and (.discharging_artifact.path | test("777_fix_widget_teardown_race_live")))' "$FXC_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture C: live completed record yields covered-by-closed (proves the union is real, not archive-only)"
else
  common_test_fail "Fixture C: did not find the expected covered-by-closed verdict:
$(cat "$FXC_OUT")"
fi

# =====================================================================
# Fixture D: a corpus record with NO file_scope -- scope-blind, never silent non-overlap.
# =====================================================================
common_test_info "=== Fixture D: corpus record with no file_scope ==="

FXD_DIR="$WORKDIR/fixture-d"
mkdir -p "$FXD_DIR/archive"
cat > "$FXD_DIR/state.json" << 'EOF'
{
  "active_projects": [
    {"project_number": 555, "project_name": "no_scope_declared_task", "status": "not_started",
     "title": "A task that declares no file_scope at all",
     "description": "This record has no file_scope field."}
  ]
}
EOF
echo '{}' > "$FXD_DIR/archive/state.json"
echo '[{"id": "fxd-1", "title": "Unrelated proposal", "description": "Nothing to do with the above.", "file_scope": ["some/other/path.sh"]}]' > "$FXD_DIR/proposals.json"

FXD_OUT="$WORKDIR/fixture-d-out.ndjson"
run_audit "$FXD_DIR/proposals.json" "$FXD_DIR/state.json" "$FXD_DIR/archive/state.json" > "$FXD_OUT" 2>"$WORKDIR/fixture-d-err.txt"

if jq -e '.verdicts[] | select(.verdict == "scope-blind" and .project_number == 555)' "$FXD_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture D: record with no file_scope yields scope-blind, not silent non-overlap"
else
  common_test_fail "Fixture D: did not find the expected scope-blind verdict:
$(cat "$FXD_OUT")"
fi

if jq -e '.degradations | any(. | test("scope-blind.*555"))' "$FXD_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture D: degradations array names the scope-blind record"
else
  common_test_fail "Fixture D: degradations array did not name the scope-blind record:
$(jq -c '.degradations' "$FXD_OUT")"
fi

# =====================================================================
# Fixture E: no-suppression -- a covered-by-closed match still carries the proposal, and no
# exit code or flag drops it.
# =====================================================================
common_test_info "=== Fixture E: no-suppression ==="

if jq -e '.proposal.id == "fxb-1"' "$FXB_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture E: a covered-by-closed match's output line still carries the proposal identity"
else
  common_test_fail "Fixture E: proposal identity missing from covered-by-closed output"
fi

# Re-run Fixture B with no special flag and confirm the exit code is still 0 (never a
# suppression-via-nonzero-exit path) and the verdict is present -- there is no flag this suite
# can pass to make the match disappear, because audit-task-proposals.sh defines none.
if bash "$SCRIPT_UNDER_TEST" --proposals-file "$FXB_DIR/proposals.json" --state-file "$FXB_DIR/state.json" --archive-file "$FXB_DIR/archive/state.json" > "$WORKDIR/fxe-rerun.ndjson" 2>"$WORKDIR/fxe-rerun-err.txt"; then
  if jq -e '.verdicts[] | select(.verdict=="covered-by-closed")' "$WORKDIR/fxe-rerun.ndjson" >/dev/null 2>&1; then
    common_test_pass "Fixture E: re-run with no special flags still surfaces the covered-by-closed verdict (no suppression path exists)"
  else
    common_test_fail "Fixture E: re-run lost the covered-by-closed verdict"
  fi
else
  common_test_fail "Fixture E: re-run exited non-zero unexpectedly"
fi

# lib/file-scope-overlap.sh sits alongside SCRIPT_UNDER_TEST regardless of CORE_TEST_SUBJECT_MODE
# (deploy-tree-first or source-store) -- probe_pair() below needs this path to source the SAME
# overlap defs the script under test itself uses.
CURRENT_LIB_DIR="$(dirname "$SCRIPT_UNDER_TEST")/lib"

# =====================================================================
# Fixture F: long verbose record, structural vocabulary only -- the measured false-positive
# shape (a short proposal vs. a long, unrelated record sharing only this repo's structural
# vocabulary) that motivated this task. Outcome 1 (verbosity-dependent normalization).
# =====================================================================
common_test_info "=== Fixture F: long verbose record, structural vocabulary only ==="

FXF_DIR="$WORKDIR/fixture-f"
mkdir -p "$FXF_DIR/archive"

# 280 distinct filler tokens standing in for a long, unrelated record's own subject-matter
# vocabulary -- tokenize() only needs distinct, non-stopword, length>2 alnum runs, and synthetic
# filler keeps this fixture's overlap-with-the-proposal exactly zero by construction (never by
# assumption).
FXF_FILLER="$(printf 'fxf601w%03d ' $(seq 1 280))"

cat > "$FXF_DIR/state.json" <<EOF
{
  "active_projects": [
    {"project_number": 601, "project_name": "rebuild_unrelated_subject_pipeline",
     "status": "not_started",
     "title": "Rebuild an unrelated reporting pipeline end to end",
     "description": "This record touches agent-system extensions core scripts specs state json source store deploy write operations extensively. $FXF_FILLER",
     "file_scope": ["src/greenhouse/irrigation-scheduler.sh"]}
  ]
}
EOF
echo '{}' > "$FXF_DIR/archive/state.json"

FXF_PROPOSAL_LIT='{id:"fxf-1", title:"Patch the PDF export formatter", description:"The agent-system extensions core scripts specs state json source store deploy write export formatter drops embedded hyperlinks. fxfprop001 fxfprop002 fxfprop003", file_scope:["scripts/pdf-export/formatter.sh"]}'
jq -n "[${FXF_PROPOSAL_LIT}]" > "$FXF_DIR/proposals.json"

FXF_OUT="$WORKDIR/fixture-f-out.ndjson"
if run_audit "$FXF_DIR/proposals.json" "$FXF_DIR/state.json" "$FXF_DIR/archive/state.json" > "$FXF_OUT" 2>"$WORKDIR/fixture-f-err.txt"; then
  common_test_pass "Fixture F: audit ran to completion (exit 0)"
else
  common_test_fail "Fixture F: audit exited non-zero: $(cat "$WORKDIR/fixture-f-err.txt")"
fi

if jq -e '.verdicts[] | select(.verdict == "duplicate-of-open" or .verdict == "covered-by-closed")' "$FXF_OUT" >/dev/null 2>&1; then
  common_test_fail "Fixture F: the long verbose record with only structural-vocabulary overlap wrongly cleared threshold:
$(cat "$FXF_OUT")"
else
  common_test_pass "Fixture F: the long verbose record with only structural-vocabulary overlap does NOT yield duplicate-of-open/covered-by-closed"
fi

FXF_PROBE="$(probe_pair "$SCRIPT_UNDER_TEST" "$CURRENT_LIB_DIR" "$FXF_DIR/state.json" "$FXF_DIR/archive/state.json" \
  601 "$FXF_PROPOSAL_LIT" 'record_verdict($p; $r; 0; $df; $N)')"
FXF_MC="$(printf '%s' "$FXF_PROBE" | jq -r '.mechanical_class')"
FXF_SCORE="$(printf '%s' "$FXF_PROBE" | jq -r '.semantic_score')"
if [[ "$FXF_MC" == "none" ]]; then
  common_test_pass "Fixture F: mechanical_class is 'none' (disjoint file_scope -- the record declares a scope, so scope-blind is not the escape hatch)"
else
  common_test_fail "Fixture F: mechanical_class was '$FXF_MC', expected 'none'"
fi
if [[ "$(num_lt "${FXF_SCORE:-1}" 0.4)" == "true" ]]; then
  common_test_pass "Fixture F: semantic_score ($FXF_SCORE) is numerically below the 0.4 threshold"
else
  common_test_fail "Fixture F: semantic_score ($FXF_SCORE) is NOT below 0.4 -- the normalization is still verbosity-dependent"
fi
# The red proof against the pre-Phase-1 scorer blob (git history) is a one-time, recorded
# implementation-phase step -- see .phase-notes/phase-2.md -- deliberately NOT wired into this
# hermetic suite, which must not depend on git history (plan's Risks & Mitigations decision note).

# =====================================================================
# Fixture G: boilerplate-only sharing at comparable length -- the second, independent dimension
# plain (unweighted) Jaccard does not fix. Outcome 2 (boilerplate inflation), using a
# multi-document corpus (N=7) so document-frequency weighting has signal to suppress on -- a
# single-document corpus degenerates (every present token gets the same weight) per the plan's
# own risk analysis.
# =====================================================================
common_test_info "=== Fixture G: boilerplate-only sharing at comparable length ==="

FXG_DIR="$WORKDIR/fixture-g"
mkdir -p "$FXG_DIR/archive"

# The real house boilerplate paragraph this repo's own meta-task descriptions carry
# (rules/source-store-deploy-boundary.md's convention) -- not a stand-in, the actual text.
FXG_BOILERPLATE='SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000 -- context/patterns/external-process-wait.md Rule 1).'

FXG_RECORDS_JSON="$(jq -n --arg boiler "$FXG_BOILERPLATE" '
  [range(1;8) | (700 + .) as $n |
    { project_number: $n, project_name: ("unrelated_meta_cleanup_" + ($n|tostring)),
      status: "not_started",
      title: ("Housekeeping task " + ($n|tostring) + " carrying the standard boilerplate"),
      description: ($boiler + " " + ([range(1;21) | "fxg\($n)s" + (if . < 10 then "00" + (.|tostring) else "0" + (.|tostring) end)] | join(" "))),
      file_scope: ["docs/misc/record-" + ($n|tostring) + ".md"] } ]')"
jq -n --argjson ps "$FXG_RECORDS_JSON" '{active_projects: $ps}' > "$FXG_DIR/state.json"
echo '{}' > "$FXG_DIR/archive/state.json"

FXG_PROP_FILLER="$(jq -n '[range(1;21) | "fxgprops" + (if . < 10 then "00" + (.|tostring) else "0" + (.|tostring) end)] | join(" ")' -r)"
FXG_PROPOSAL_LIT="$(jq -n --arg boiler "$FXG_BOILERPLATE" --arg filler "$FXG_PROP_FILLER" \
  '{id:"fxg-1", title:"Short proposal sharing only the boilerplate", description: ($boiler + " " + $filler), file_scope: ["scripts/unrelated-proposal-scope.sh"]} | tojson' -r)"
jq -n "[${FXG_PROPOSAL_LIT}]" > "$FXG_DIR/proposals.json"

FXG_OUT="$WORKDIR/fixture-g-out.ndjson"
if run_audit "$FXG_DIR/proposals.json" "$FXG_DIR/state.json" "$FXG_DIR/archive/state.json" > "$FXG_OUT" 2>"$WORKDIR/fixture-g-err.txt"; then
  common_test_pass "Fixture G: audit ran to completion (exit 0)"
else
  common_test_fail "Fixture G: audit exited non-zero: $(cat "$WORKDIR/fixture-g-err.txt")"
fi

if jq -e '.verdicts[] | select(.verdict == "duplicate-of-open" or .verdict == "covered-by-closed")' "$FXG_OUT" >/dev/null 2>&1; then
  common_test_fail "Fixture G: a proposal sharing only house boilerplate with a 7-document corpus wrongly cleared threshold:
$(cat "$FXG_OUT")"
else
  common_test_pass "Fixture G: a proposal sharing only house boilerplate with a 7-document corpus does NOT yield duplicate-of-open/covered-by-closed"
fi

FXG_PROBE="$(probe_pair "$SCRIPT_UNDER_TEST" "$CURRENT_LIB_DIR" "$FXG_DIR/state.json" "$FXG_DIR/archive/state.json" \
  701 "$FXG_PROPOSAL_LIT" 'record_verdict($p; $r; 0; $df; $N)')"
FXG_MC="$(printf '%s' "$FXG_PROBE" | jq -r '.mechanical_class')"
FXG_SCORE="$(printf '%s' "$FXG_PROBE" | jq -r '.semantic_score')"
if [[ "$FXG_MC" == "none" ]]; then
  common_test_pass "Fixture G: mechanical_class is 'none' against record 701 (disjoint file_scope)"
else
  common_test_fail "Fixture G: mechanical_class was '$FXG_MC', expected 'none'"
fi
if [[ "$(num_lt "${FXG_SCORE:-1}" 0.4)" == "true" ]]; then
  common_test_pass "Fixture G: semantic_score ($FXG_SCORE) is numerically below the 0.4 threshold -- IDF weighting suppresses the shared boilerplate"
else
  common_test_fail "Fixture G: semantic_score ($FXG_SCORE) is NOT below 0.4 -- boilerplate inflation is not suppressed"
fi
# The red proof against the pre-Phase-1 scorer blob (git history) is a one-time, recorded
# implementation-phase step -- see .phase-notes/phase-2.md -- deliberately NOT wired into this
# hermetic suite, which must not depend on git history (plan's Risks & Mitigations decision note).

# =====================================================================
# Fixture H: commands/task.md Step 5.5's candidate-extraction regex must match an absolute path
# from its leading `/`, so an existing absolute path named in a description reaches the
# mechanical audit pass. This is a producer-side fixture for the Step 5.5 regex itself (the
# producer of the file_scope the audit above consumes), not a run_audit() fixture.
#
# commands/task.md is resolved source-store-first (mode "source-store", a CORRECTNESS
# REQUIREMENT per common_test_resolve_subject's own mode vocabulary): the deployed
# .claude/commands/task.md mirror still holds the pre-fix regex until this task's own redeploy
# phase runs, so a deploy-tree-first read would test stale logic and pass vacuously.
# =====================================================================
common_test_info "=== Fixture H: absolute-path extraction in commands/task.md Step 5.5 ==="

TASK_MD_PATH="$(common_test_resolve_subject "commands/task.md" "source-store" \
  "$REPO_ROOT_RESOLVED/.claude/commands/task.md" \
  "$SCRIPT_DIR/../../commands/task.md")" || exit 2
common_test_declare_subject "$TASK_MD_PATH"

# Read the regex literal OUT of commands/task.md -- single source of truth, never a duplicated
# copy of the pattern (plan's own `## Decisions` requirement).
TASK_MD_EXTRACT_LINE="$(grep -oE "grep -oE '[^']*'" "$TASK_MD_PATH" | head -1)"
if [[ -z "$TASK_MD_EXTRACT_LINE" ]]; then
  common_test_fail "Fixture H: could not locate the Step 5.5 'grep -oE' extraction line in $TASK_MD_PATH"
else
  common_test_pass "Fixture H: located the Step 5.5 extraction line in $TASK_MD_PATH"
fi
TASK_MD_EXTRACT_REGEX="$(sed -E "s/^grep -oE '(.*)'\$/\1/" <<< "$TASK_MD_EXTRACT_LINE")"

# A frozen literal copy of the PRE-FIX pattern, kept here ONLY to prove the cases below actually
# discriminate old-vs-new behavior (the plan's own sanctioned alternative to reverting the hunk
# at test time) -- never read back into the live extraction assertions as a second regex of the
# same shape confirming the new one (plan-format.md's verification-sweep-independence rule).
TASK_MD_PRE_FIX_REGEX='`[^`]*/[^`]*`|[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+'

FXH_ABS_TARGET="$WORKDIR/fixture-h-abs-target.typ"
echo "synthetic fixture file" > "$FXH_ABS_TARGET"
FXH_DESC_ABS="Fix the typo in $FXH_ABS_TARGET please"

# (a) An absolute path named in a description yields a candidate retaining its leading slash.
FXH_CAND_ABS_NEW="$(printf '%s' "$FXH_DESC_ABS" | grep -oE "$TASK_MD_EXTRACT_REGEX" | tr -d '`' | sort -u)"
if [[ "$FXH_CAND_ABS_NEW" == "$FXH_ABS_TARGET" ]]; then
  common_test_pass "Fixture H(a): absolute path extracted with its leading slash intact ($FXH_CAND_ABS_NEW)"
else
  common_test_fail "Fixture H(a): expected candidate '$FXH_ABS_TARGET', got '$FXH_CAND_ABS_NEW'"
fi

# Binding proof: the SAME description against the frozen pre-fix pattern must NOT yield the
# leading-slash-intact candidate -- proving this case actually discriminates old vs. new.
FXH_CAND_ABS_OLD="$(printf '%s' "$FXH_DESC_ABS" | grep -oE "$TASK_MD_PRE_FIX_REGEX" | tr -d '`' | sort -u)"
if [[ "$FXH_CAND_ABS_OLD" != "$FXH_ABS_TARGET" ]]; then
  common_test_pass "Fixture H(a) binding proof: the pre-fix regex does NOT extract '$FXH_ABS_TARGET' intact (got '$FXH_CAND_ABS_OLD') -- the new case is not vacuously true"
else
  common_test_fail "Fixture H(a) binding proof: the pre-fix regex ALSO extracted the absolute path intact -- this case does not actually discriminate old vs. new"
fi

# (b) That candidate survives the Step 5.5 `[[ -e "$cand" ]]` exists-on-disk filter against a
# real file this fixture created.
if [[ -e "$FXH_CAND_ABS_NEW" ]]; then
  common_test_pass "Fixture H(b): the extracted absolute-path candidate survives the [[ -e ]] filter"
else
  common_test_fail "Fixture H(b): the extracted absolute-path candidate '$FXH_CAND_ABS_NEW' did not survive [[ -e ]]"
fi

# (c) No regression: a relative path and a backtick-quoted path still extract as before.
FXH_REL_TARGET="relative/fixture/path.lua"
FXH_DESC_REL="See relative/fixture/path.lua for the bug"
FXH_CAND_REL="$(printf '%s' "$FXH_DESC_REL" | grep -oE "$TASK_MD_EXTRACT_REGEX" | tr -d '`' | sort -u)"
if [[ "$FXH_CAND_REL" == "$FXH_REL_TARGET" ]]; then
  common_test_pass "Fixture H(c): relative path still extracts unchanged ($FXH_CAND_REL)"
else
  common_test_fail "Fixture H(c): expected relative candidate '$FXH_REL_TARGET', got '$FXH_CAND_REL'"
fi

FXH_BACKTICK_TARGET="src/foo bar/baz.ext"
FXH_DESC_BACKTICK='See `src/foo bar/baz.ext` for the bug'
FXH_CAND_BACKTICK="$(printf '%s' "$FXH_DESC_BACKTICK" | grep -oE "$TASK_MD_EXTRACT_REGEX" | tr -d '`' | sort -u)"
if [[ "$FXH_CAND_BACKTICK" == "$FXH_BACKTICK_TARGET" ]]; then
  common_test_pass "Fixture H(c): backtick-quoted path (with an embedded space) still extracts unchanged ($FXH_CAND_BACKTICK)"
else
  common_test_fail "Fixture H(c): expected backtick-quoted candidate '$FXH_BACKTICK_TARGET', got '$FXH_CAND_BACKTICK'"
fi

# =====================================================================
# Fixture I: ONE low-specificity shared path, sub-threshold semantics -- the lone catch-all
# README overlap must yield `overlaps-open`, NEVER `duplicate-of-open`. This is the inverse of
# Fixture A's 310-analog case, which clears the semantic threshold on exactly one shared path and
# so is correctly labelled `duplicate-of-open`; the pair pins both sides of record_verdict's
# open-side `$sem_score >= $threshold` / `$mc == "overlap"` branch boundary. Modelled on the
# measured `oriented_forest_saturation`-vs-`open_modal_invariance_ray_agreement_lifting` pair,
# whose entire mechanical overlap was a single directory-level README.
#
# The proposal must remain VISIBLE with a weaker verdict, never suppressed: the Corroboration Bar
# demotes an uncorroborated pair to a count, it does not silence it (backlog-reconciliation.md's
# no-suppression guarantee).
#
# Corpus file deliberately named hermetic_corpus.json, NOT `*state.json`:
# hooks/validate-task-creation-audit.sh refuses a heredoc writing an `active_projects`-bearing
# document to a state.json-shaped path, and this fixture's corpus is exactly that shape.
# =====================================================================
common_test_info "=== Fixture I: one low-specificity shared path, sub-threshold semantics ==="

FXI_DIR="$WORKDIR/fixture-i"
mkdir -p "$FXI_DIR"

# Distinct synthetic filler on each side keeps the subject-matter overlap exactly zero by
# construction rather than by assumption (Fixture F's convention). Four extra records with
# pairwise-disjoint declared scopes give document-frequency weighting a real N>1 corpus to
# suppress on, and each is itself correctly suppressed (mechanical_class "none", sub-threshold,
# scope declared) -- so the proposal's verdict list isolates the 869-analog pair alone.
FXI_RECORD_FILLER="$(printf 'fxi869w%03d ' $(seq 1 40))"
FXI_PROP_FILLER="$(printf 'fxiprop%03d ' $(seq 1 40))"

FXI_OTHERS_JSON="$(jq -n '
  [range(1;5) | (900 + .) as $n |
    { project_number: $n, project_name: ("fxi_unrelated_record_" + ($n|tostring)),
      status: "not_started",
      title: ("Unrelated corpus filler record " + ($n|tostring)),
      description: ([range(1;41) | "fxi\($n)f" + (if . < 10 then "00" + (.|tostring) else "0" + (.|tostring) end)] | join(" ")),
      file_scope: ["src/fxi-unrelated/module-" + ($n|tostring) + ".ext"] } ]')"

jq -n --arg filler "$FXI_RECORD_FILLER" --argjson others "$FXI_OTHERS_JSON" '
  {active_projects: ([
    {project_number: 869, project_name: "open_modal_invariance_ray_agreement_lifting",
     status: "not_started",
     title: "Open-future and open-past modal invariance along ray agreement, and its lifting",
     description: ("Modal invariance of the open-future and open-past operators under ray agreement, plus the lifting of that invariance through the agreement relation. " + $filler),
     file_scope: ["FormalSystem/Semantics/README.md", "FormalSystem/Semantics/ModalInvariance.lean", "FormalSystem/Semantics/RayAgreement.lean"]}
  ] + $others)}' > "$FXI_DIR/hermetic_corpus.json"
echo '{}' > "$FXI_DIR/hermetic_archive.json"

# shared_paths is exactly {README.md}: the proposal carries TaskFrame.lean (absent from the
# record) and the record carries two Lean files (absent from the proposal), so the mechanical
# class is the WEAK "overlap", never subset/superset/exact.
jq -n --arg filler "$FXI_PROP_FILLER" '
  [{id: "oriented-forest-analog",
    title: "Saturation lemma for oriented forests",
    description: ("Prove the Saturation lemma for oriented forests over the task frame construction. " + $filler),
    file_scope: ["FormalSystem/Semantics/README.md", "FormalSystem/Semantics/TaskFrame.lean"]}]' \
  > "$FXI_DIR/proposals.json"

FXI_OUT="$WORKDIR/fixture-i-out.ndjson"
if run_audit "$FXI_DIR/proposals.json" "$FXI_DIR/hermetic_corpus.json" "$FXI_DIR/hermetic_archive.json" \
    > "$FXI_OUT" 2>"$WORKDIR/fixture-i-err.txt"; then
  common_test_pass "Fixture I: audit ran to completion (exit 0)"
else
  common_test_fail "Fixture I: audit exited non-zero: $(cat "$WORKDIR/fixture-i-err.txt")"
fi

# (a) The verdict is overlaps-open naming the 869-analog -- the demoted label, not the strong one.
if jq -e '.verdicts[] | select(.project_number == 869 and .verdict == "overlaps-open")' "$FXI_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture I(a): the lone low-specificity shared path yields overlaps-open naming the 869-analog"
else
  common_test_fail "Fixture I(a): expected overlaps-open naming 869, got:
$(cat "$FXI_OUT")"
fi

# (b) duplicate-of-open is NOT emitted for the pair -- the defect this fixture exists to pin.
if jq -e '.verdicts[] | select(.verdict == "duplicate-of-open")' "$FXI_OUT" >/dev/null 2>&1; then
  common_test_fail "Fixture I(b): duplicate-of-open was emitted for a pair sharing only one catch-all README at a sub-threshold semantic score:
$(cat "$FXI_OUT")"
else
  common_test_pass "Fixture I(b): duplicate-of-open is NOT emitted for the one-catch-all-path, sub-threshold pair"
fi

# (c) mechanical_class is the weak "overlap" with exactly one shared path -- proving the demotion
# is driven by the uncorroborated-overlap branch, not by an accidental disjoint scope.
FXI_MC="$(jq -r '.verdicts[] | select(.project_number == 869) | .mechanical_class' "$FXI_OUT")"
if [[ "$FXI_MC" == "overlap" ]]; then
  common_test_pass "Fixture I(c): mechanical_class is the weak 'overlap' (not exact/subset/superset, not 'none')"
else
  common_test_fail "Fixture I(c): mechanical_class was '$FXI_MC', expected 'overlap'"
fi

if jq -e '.verdicts[] | select(.project_number == 869) | (.shared_paths // []) == ["FormalSystem/Semantics/README.md"]' "$FXI_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture I(c): shared_paths is exactly the one catch-all README"
else
  common_test_fail "Fixture I(c): shared_paths was not exactly [FormalSystem/Semantics/README.md]:
$(jq -c '.verdicts[] | select(.project_number == 869) | .shared_paths' "$FXI_OUT")"
fi

# (d) The semantic score really is below the 0.4 threshold -- without this the case would pass
# vacuously for the wrong reason (a cleared threshold reaching a different branch).
FXI_SCORE="$(jq -r '.verdicts[] | select(.project_number == 869) | .semantic_score' "$FXI_OUT")"
if [[ "$(num_lt "${FXI_SCORE:-1}" 0.4)" == "true" ]]; then
  common_test_pass "Fixture I(d): semantic_score ($FXI_SCORE) is numerically below the 0.4 threshold -- the overlap is genuinely uncorroborated"
else
  common_test_fail "Fixture I(d): semantic_score ($FXI_SCORE) is NOT below 0.4 -- this case reaches the semantic branch and pins nothing"
fi

# (e) No-suppression: the record still appears in the output. The demotion weakens the label, it
# never removes the pair from the caller's view.
if jq -e '[.verdicts[] | select(.project_number == 869)] | length == 1' "$FXI_OUT" >/dev/null 2>&1; then
  common_test_pass "Fixture I(e): the 869-analog still appears with exactly one verdict -- demoted, never suppressed"
else
  common_test_fail "Fixture I(e): the 869-analog did not appear with exactly one verdict:
$(cat "$FXI_OUT")"
fi

# =====================================================================
# Closed-record durable-anchor assertion: no verdict anywhere identifies a closed record by a
# bare number alone -- every covered-by-closed / closed-side scope-blind verdict carries
# project_name (and covered-by-closed also carries discharging_artifact).
# =====================================================================
common_test_info "=== Durable-anchor assertion: no bare-number closed citation ==="

bare_number_violation=false
for out in "$FXA_OUT" "$FXB_OUT" "$FXC_OUT" "$FXD_OUT"; do
  if jq -e '.verdicts[] | select(.verdict == "covered-by-closed") | select((.project_name // "") == "" or (.discharging_artifact // null) == null)' "$out" >/dev/null 2>&1; then
    bare_number_violation=true
  fi
done
if [[ "$bare_number_violation" == false ]]; then
  common_test_pass "No covered-by-closed verdict identifies a closed record by bare number alone"
else
  common_test_fail "Found a covered-by-closed verdict missing project_name or discharging_artifact"
fi

# =====================================================================
# D4 call-shape assertion: --proposals-file / stdin mode works standalone, no project_number,
# no task directory, enforcement hook nowhere in this call path (this script never invokes one).
# =====================================================================
common_test_info "=== D4: standalone proposal-time set-mode call shape ==="

if jq -e '.proposal.project_number == null' "$FXA_OUT" >/dev/null 2>&1; then
  common_test_pass "Set-mode proposals carry no project_number in their output identity"
else
  common_test_fail "Set-mode output unexpectedly carried a project_number"
fi

# The script's header is permitted to DOCUMENT that the enforcement hook is not in this call
# path (D4) -- what must never exist is an actual INVOCATION of (or dependency on) the hook.
if ! grep -Eq '(^|[^#[:alnum:]_.-])(bash|source|\.)[[:space:]]+.*validate-task-creation-audit' "$SCRIPT_UNDER_TEST"; then
  common_test_pass "audit-task-proposals.sh never INVOKES the enforcement hook -- fully standalone (D4)"
else
  common_test_fail "audit-task-proposals.sh appears to invoke the enforcement hook; it must be callable with no hook in the path"
fi

# Corroborate standalone-callability directly: the hook does not exist on disk at all yet
# (Phase 7 creates it), and every fixture above already ran this script to completion without
# it -- the strongest possible proof that the hook is nowhere in this call path.
if [[ ! -e "$REPO_ROOT_RESOLVED/agent-system/extensions/core/hooks/validate-task-creation-audit.sh" ]]; then
  common_test_pass "Corroboration: the enforcement hook does not exist on disk, and every fixture above still ran to completion"
else
  common_test_info "Enforcement hook already exists on disk (Phase 7 landed) -- the grep-based check above remains the live assertion"
fi

# =====================================================================
# No specs/** touched by this suite.
# =====================================================================
common_test_info "=== specs/** untouched ==="
SPECS_STATUS_AFTER="$(cd "$REPO_ROOT_RESOLVED" 2>/dev/null && git status --porcelain specs/ 2>/dev/null || true)"
if [[ "$SPECS_STATUS_AFTER" == "$SPECS_STATUS_BEFORE" ]]; then
  common_test_pass "specs/** is unchanged (before/after this suite's fixtures) -- no live specs/ write"
else
  common_test_fail "specs/** status changed across this suite's run (before vs after differ):
BEFORE:
$SPECS_STATUS_BEFORE
AFTER:
$SPECS_STATUS_AFTER"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0
