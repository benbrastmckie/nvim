#!/usr/bin/env bash
# test-batch-admission-lib.sh - Regression suite for scripts/lib/batch-admission-lib.sh: the
# `integration_branch` and `worktree_isolation` readers, the admission predicate, and the batch
# record writer.
#
# Follows context/standards/shell-script-testing.md and this directory's house convention:
# common_test_pass/_fail/_info from lib/common.sh, PASSED/FAILED counters, a mktemp -d workdir
# with a trap EXIT cleanup, and assertions that read the verdict variables and the record file
# directly. Every fixture is a scratch git repository under the workdir; none is built with a
# command that discards working-tree changes.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED (or a required file is missing,
# reported loudly rather than silently skipped).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."

PASSED=0
FAILED=0

LIB_PATH="$SRC_SCRIPTS_DIR/lib/batch-admission-lib.sh"
PATTERNS_LIB="$SRC_SCRIPTS_DIR/lib/runtime-file-patterns.sh"
SCHEMA_DOC="$SRC_SCRIPTS_DIR/../context/standards/repo-level-declarations.md"
for required in "$LIB_PATH" "$PATTERNS_LIB"; do
  if [ ! -f "$required" ]; then
    echo "ERROR: test-batch-admission-lib.sh cannot run -- missing required file: $required" >&2
    exit 1
  fi
done
for tool in git jq; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: test-batch-admission-lib.sh cannot run -- missing required tool: $tool" >&2
    exit 1
  fi
done

# shellcheck disable=SC1090
source "$PATTERNS_LIB"
# shellcheck disable=SC1090
source "$LIB_PATH"

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

BRANCH="trunk"
SESSION="sess_fixture_1"
ERR="$TOP_WORKDIR/stderr.txt"
OUT="$TOP_WORKDIR/stdout.txt"

fgit() { git -c user.name=fixture -c user.email=fixture@example.invalid "$@"; }

# mkrepo [declarations_json] -- a scratch repository on $BRANCH with one commit carrying a file
# in each state-territory member and two files outside it. Echoes the repository root.
mkrepo() {
  local decl="${1:-}" root
  root="$(mktemp -d -p "$TOP_WORKDIR")"
  [ -n "$decl" ] || decl="{\"extensions\":{},\"version\":1,\"integration_branch\":\"$BRANCH\"}"
  fgit -C "$root" init -q -b "$BRANCH"
  mkdir -p "$root/specs" "$root/.memory" "$root/src"
  echo '{"active_projects":[]}' > "$root/specs/state.json"
  echo '{}' > "$root/.memory/memory-index.json"
  echo 'one' > "$root/src/a.txt"
  echo 'two' > "$root/src/b.txt"
  printf '%s\n' "$decl" > "$root/.claude-extensions.json"
  fgit -C "$root" add -- specs/state.json .memory/memory-index.json src/a.txt src/b.txt \
    .claude-extensions.json
  fgit -C "$root" commit -q -m "seed"
  echo "$root"
}

# evaluate <root> [dry_run] [session] -- runs the predicate in this shell; standard error lands
# in $ERR and standard output in $OUT.
evaluate() {
  local root="$1" dry="${2:-false}" session="${3:-$SESSION}"
  batch_admission_evaluate "$root" "$root/specs" "$session" "$dry" '[7,8]' "orch_fixture" \
    >"$OUT" 2>"$ERR"
}

record_of() { runtime_batch_record_path "$1/specs" "${2:-$SESSION}"; }

expect_verdict() {
  local label="$1" want_verdict="$2" want_reason="${3:-}"
  if [ "$BATCH_ADMISSION_VERDICT" = "$want_verdict" ] && [ "$BATCH_ADMISSION_REASON" = "$want_reason" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  want ${want_verdict}/${want_reason:-<none>}, got ${BATCH_ADMISSION_VERDICT}/${BATCH_ADMISSION_REASON:-<none>}: ${BATCH_ADMISSION_MESSAGE}"
  fi
}

expect_message_has() {
  local label="$1" needle="$2"
  if printf '%s' "$BATCH_ADMISSION_MESSAGE" | grep -qF -- "$needle"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  message lacks '${needle}': ${BATCH_ADMISSION_MESSAGE}"
  fi
}

expect_warning_names_path() {
  local label="$1" path="$2"
  if [ -n "$BATCH_ADMISSION_DIRTY_WARNING" ] \
     && printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e --arg p "$path" '
       (type == "object") and ((.paths // []) | map(.path) | index($p) != null)' >/dev/null 2>&1; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  warning: ${BATCH_ADMISSION_DIRTY_WARNING:-<empty>}"
  fi
}

expect_warning_empty() {
  local label="$1"
  if [ -z "$BATCH_ADMISSION_DIRTY_WARNING" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  warning: $BATCH_ADMISSION_DIRTY_WARNING"
  fi
}

expect_no_record() {
  local label="$1" root="$2"
  if [ ! -e "$root/specs/.orchestration" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "  unexpected: $(find "$root/specs/.orchestration" | tr '\n' ' ')"
  fi
}

# =====================================================================
common_test_info "=== Case 1: declared, on branch, clean -> admit, one record of the stated shape ==="
r="$(mkrepo)"
evaluate "$r"
expect_verdict "clean declared tree admits" "admit"
rec="$(record_of "$r")"
tip="$(git -C "$r" rev-parse HEAD)"
if [ -f "$rec" ] && jq -e --arg s "$SESSION" --arg b "$BRANCH" --arg tip "$tip" '
    .schema == 1 and .session_id == $s and .orchestration_id == "orch_fixture"
    and .task_numbers == [7,8] and (.admitted_at | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8}Z$"))
    and .integration_branch == $b and .integration_branch_declared == true
    and .integration_tip_at_cut == $tip and .worktree_isolation == "off"
    and .landing_proofs == []' "$rec" >/dev/null; then
  common_test_pass "record carries every stated field"
else
  common_test_fail "record carries every stated field" "  $(cat "$rec" 2>/dev/null || echo '<no record>')"
fi
if [ -f "$rec" ] && jq -e '(has("isolation") | not) and (keys | length == 11)' "$rec" >/dev/null; then
  common_test_pass "record has no isolation key and exactly eleven fields"
else
  common_test_fail "record has no isolation key and exactly eleven fields"
fi
if [ -f "$rec" ] && jq -e '.dirty_tree_warning == null' "$rec" >/dev/null; then
  common_test_pass "a clean tree's record carries a null dirty_tree_warning"
else
  common_test_fail "a clean tree's record carries a null dirty_tree_warning"
fi
expect_warning_empty "a clean tree's warning variable is empty, output unchanged"
if [ "$(find "$r/specs/.orchestration/batch" -type f | wc -l)" = "1" ]; then
  common_test_pass "exactly one file under batch/ (no tmp file left behind)"
else
  common_test_fail "exactly one file under batch/ (no tmp file left behind)"
fi
if [ ! -s "$OUT" ] && [ ! -s "$ERR" ]; then
  common_test_pass "a declared admit is silent on both streams"
else
  common_test_fail "a declared admit is silent on both streams" "  out=$(cat "$OUT") err=$(cat "$ERR")"
fi

# =====================================================================
common_test_info "=== Case 2: dirt only inside the state territory -> admit ==="
r="$(mkrepo)"
echo '{"active_projects":[1]}' > "$r/specs/state.json"
echo '{"n":1}' > "$r/.memory/memory-index.json"
echo "{\"extensions\":{\"x\":1},\"version\":1,\"integration_branch\":\"$BRANCH\"}" > "$r/.claude-extensions.json"
evaluate "$r"
expect_verdict "state-territory dirt admits" "admit"
expect_warning_empty "state-territory-only dirt produces no warning at all"
if [ -z "$(batch_admission_dirty_paths "$r")" ]; then
  common_test_pass "dirty-path listing is empty for state-territory dirt"
else
  common_test_fail "dirty-path listing is empty for state-territory dirt" "  $(batch_admission_dirty_paths "$r")"
fi

# =====================================================================
common_test_info "=== Case 3: untracked file outside the state territory -> admit ==="
r="$(mkrepo)"
echo 'new' > "$r/src/untracked.txt"
evaluate "$r"
expect_verdict "untracked file never refuses" "admit"

# =====================================================================
common_test_info "=== Case 4: staged new file outside the state territory -> admit, warning names it ==="
r="$(mkrepo)"
echo 'new' > "$r/src/staged.txt"
fgit -C "$r" add -- src/staged.txt
evaluate "$r"
expect_verdict "staged new file admits" "admit"
expect_warning_names_path "warning names the staged path" "src/staged.txt"

# =====================================================================
common_test_info "=== Case 5: staged rename -> admit, warning names the new path ==="
r="$(mkrepo)"
fgit -C "$r" mv src/a.txt src/renamed.txt
evaluate "$r"
expect_verdict "staged rename admits" "admit"
expect_warning_names_path "warning names the renamed path" "src/renamed.txt"

# =====================================================================
common_test_info "=== Case 6: working-tree deletion and modification -> admit, warning lists every path ==="
r="$(mkrepo)"
rm "$r/src/a.txt"
echo 'changed' >> "$r/src/b.txt"
evaluate "$r"
expect_verdict "deletion plus modification admits" "admit"
expect_warning_names_path "warning names the deleted path" "src/a.txt"
expect_warning_names_path "warning names the modified path" "src/b.txt"
if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e '.count == 2' >/dev/null 2>&1; then
  common_test_pass "warning counts both paths"
else
  common_test_fail "warning counts both paths" "  $BATCH_ADMISSION_DIRTY_WARNING"
fi
for member in "${BATCH_ADMISSION_STATE_TERRITORY[@]}"; do
  if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e --arg m "$member" '
      (.state_territory // []) | index($m) != null' >/dev/null 2>&1; then
    common_test_pass "warning's state_territory names member ${member}"
  else
    common_test_fail "warning's state_territory names member ${member}" "  $BATCH_ADMISSION_DIRTY_WARNING"
  fi
done
if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e '.first_cycle == true and .replayed == false' >/dev/null 2>&1; then
  common_test_pass "a fresh first-cycle warning carries first_cycle true, replayed false"
else
  common_test_fail "a fresh first-cycle warning carries first_cycle true, replayed false" "  $BATCH_ADMISSION_DIRTY_WARNING"
fi
rendered="$(batch_admission_dirty_warning_render "$BATCH_ADMISSION_DIRTY_WARNING" dispatch)"
if printf '%s' "$rendered" | grep -qF "src/a.txt" && printf '%s' "$rendered" | grep -qF "src/b.txt" \
   && printf '%s' "$rendered" | grep -qiF "did not create them" \
   && printf '%s' "$rendered" | grep -qiF "must never stage"; then
  common_test_pass "the dispatch-audience render names every path and carries the do-not-stage sentence"
else
  common_test_fail "the dispatch-audience render names every path and carries the do-not-stage sentence" "  $rendered"
fi

# =====================================================================
common_test_info "=== Case 7: on another branch -> refuse, naming both ==="
r="$(mkrepo)"
fgit -C "$r" checkout -q -b side
evaluate "$r"
expect_verdict "other branch refuses" "refuse" "off_integration_branch"
expect_message_has "refusal names the checked-out branch" "'side'"
expect_message_has "refusal names the declared branch" "'$BRANCH'"
expect_no_record "an off-branch refusal writes no record" "$r"

# =====================================================================
common_test_info "=== Case 8: detached HEAD -> refuse ==="
r="$(mkrepo)"
fgit -C "$r" checkout -q --detach
evaluate "$r"
expect_verdict "detached HEAD refuses" "refuse" "off_integration_branch"
expect_message_has "refusal says HEAD is detached" "detached HEAD"

# =====================================================================
common_test_info "=== Case 9: worktree_isolation batch -> loud refusal naming the implementing work ==="
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":\"batch\"}")"
evaluate "$r"
expect_verdict "batch refuses" "refuse" "isolation_unimplemented"
expect_message_has "refusal names the implementing work" "$BATCH_ADMISSION_ISOLATION_WORK"
expect_message_has "refusal names the declared value" '"batch"'
expect_message_has "refusal says not implemented" "not implemented"
if printf '%s' "$BATCH_ADMISSION_MESSAGE" | grep -qiE 'task #?[0-9]+'; then
  common_test_fail "refusal carries no task number" "  $BATCH_ADMISSION_MESSAGE"
else
  common_test_pass "refusal carries no task number"
fi
expect_no_record "a batch refusal writes no record" "$r"
[ "$(batch_admission_worktree_isolation "$r")" = "batch" ] \
  && common_test_pass "reader returns batch" || common_test_fail "reader returns batch"

nongit="$(mktemp -d -p "$TOP_WORKDIR")"
echo '{"worktree_isolation":"batch"}' > "$nongit/.claude-extensions.json"
evaluate "$nongit"
expect_verdict "batch refuses even outside a git work tree" "refuse" "isolation_unimplemented"

# =====================================================================
common_test_info "=== Case 10: unrecognised worktree_isolation values -> refuse like batch ==="
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":\"on\"}")"
evaluate "$r"
expect_verdict "unknown string value refuses" "refuse" "isolation_unimplemented"
expect_message_has "refusal names the bad value" ' "on",'
expect_message_has "unknown-value refusal names the implementing work" "$BATCH_ADMISSION_ISOLATION_WORK"
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":true}")"
evaluate "$r"
expect_verdict "non-string value refuses" "refuse" "isolation_unimplemented"
expect_message_has "refusal names the non-string value" " true,"
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":\"\"}")"
evaluate "$r"
expect_verdict "empty-string value refuses" "refuse" "isolation_unimplemented"
expect_message_has "refusal shows the empty string as a quoted value" ' "",'

# =====================================================================
common_test_info "=== Case 11: explicit off, JSON null, and absence all read as off ==="
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":\"off\"}")"
evaluate "$r"
expect_verdict "explicit off admits" "admit"
r2="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"worktree_isolation\":null}")"
empty="$(mktemp -d -p "$TOP_WORKDIR")"
broken="$(mktemp -d -p "$TOP_WORKDIR")"
echo 'not json {' > "$broken/.claude-extensions.json"
if [ "$(batch_admission_worktree_isolation "$r")" = "off" ] \
  && [ "$(batch_admission_worktree_isolation "$r2")" = "off" ] \
  && [ "$(batch_admission_worktree_isolation "$empty")" = "off" ] \
  && [ "$(batch_admission_worktree_isolation "$broken")" = "off" ]; then
  common_test_pass "off, null, missing file and unparseable file all read as off"
else
  common_test_fail "off, null, missing file and unparseable file all read as off"
fi

# =====================================================================
common_test_info "=== Case 12: integration_branch undeclared -> one advisory, no refusal ==="
r="$(mkrepo '{"extensions":{},"version":1}')"
echo 'changed' >> "$r/src/b.txt"
evaluate "$r"
expect_verdict "undeclared admits even with dirt outside the state territory" "admit"
expect_warning_empty "an undeclared integration_branch over a dirty tree yields no warning at all (D1)"
if [ "$(grep -c '^ADVISORY:' "$ERR")" = "1" ] && grep -q 'integration_branch' "$ERR" \
  && grep -q '\.claude-extensions\.json' "$ERR" && grep -qF "'$BRANCH'" "$ERR"; then
  common_test_pass "one advisory names the key, the declarations file and the checked-out branch"
else
  common_test_fail "one advisory names the key, the declarations file and the checked-out branch" "  $(cat "$ERR")"
fi
[ ! -s "$OUT" ] && common_test_pass "the advisory never reaches standard output" \
  || common_test_fail "the advisory never reaches standard output"
rec="$(record_of "$r")"
if [ -f "$rec" ] && jq -e --arg b "$BRANCH" '.integration_branch == $b and .integration_branch_declared == false' "$rec" >/dev/null; then
  common_test_pass "undeclared record carries the checked-out branch, declared false"
else
  common_test_fail "undeclared record carries the checked-out branch, declared false"
fi
evaluate "$r"
expect_verdict "undeclared second cycle admits" "admit"
[ ! -s "$ERR" ] && common_test_pass "the advisory is printed on the first cycle only" \
  || common_test_fail "the advisory is printed on the first cycle only" "  $(cat "$ERR")"
for bad in '""' '42' '["trunk"]' 'null'; do
  r="$(mkrepo "{\"integration_branch\":$bad}")"
  if [ -z "$(batch_admission_integration_branch "$r")" ]; then
    common_test_pass "integration_branch $bad reads as undeclared"
  else
    common_test_fail "integration_branch $bad reads as undeclared"
  fi
done
r="$(mkrepo)"
[ "$(batch_admission_integration_branch "$r")" = "$BRANCH" ] \
  && common_test_pass "declared integration_branch is read back" \
  || common_test_fail "declared integration_branch is read back"

# =====================================================================
common_test_info "=== Case 13: unborn branch -> branch test passes, no dirty test, null tip ==="
r="$(mktemp -d -p "$TOP_WORKDIR")"
fgit -C "$r" init -q -b "$BRANCH"
mkdir -p "$r/specs" "$r/src"
echo "{\"integration_branch\":\"$BRANCH\"}" > "$r/.claude-extensions.json"
echo 'x' > "$r/src/a.txt"
fgit -C "$r" add -- src/a.txt
evaluate "$r"
expect_verdict "unborn branch admits" "admit"
rec="$(record_of "$r")"
if [ -f "$rec" ] && jq -e '.integration_tip_at_cut == null' "$rec" >/dev/null; then
  common_test_pass "unborn branch records a null tip"
else
  common_test_fail "unborn branch records a null tip"
fi

# =====================================================================
common_test_info "=== Case 14: project root is not a git work tree -> silent skip ==="
nongit="$(mktemp -d -p "$TOP_WORKDIR")"
mkdir -p "$nongit/specs"
echo "{\"integration_branch\":\"$BRANCH\"}" > "$nongit/.claude-extensions.json"
if [ "$(git -C "$nongit" rev-parse --is-inside-work-tree 2>/dev/null || true)" = "true" ]; then
  common_test_info "SKIP: the temporary directory is itself inside a git work tree; case 14 cannot be built here"
else
  evaluate "$nongit"
  expect_verdict "non-git root skips" "skip"
  expect_no_record "a skip writes no record" "$nongit"
  if [ ! -s "$OUT" ] && [ ! -s "$ERR" ]; then
    common_test_pass "a skip is silent on both streams"
  else
    common_test_fail "a skip is silent on both streams" "  $(cat "$ERR")"
  fi
fi

# =====================================================================
common_test_info "=== Case 15: later cycles skip the dirty test, keep the branch test, never rewrite ==="
r="$(mkrepo)"
evaluate "$r"
rec="$(record_of "$r")"
before="$(cat "$rec")"
echo 'changed by a dispatch' >> "$r/src/b.txt"
evaluate "$r"
expect_verdict "second cycle admits despite dirt outside the state territory" "admit"
if [ "$(cat "$rec")" = "$before" ]; then
  common_test_pass "second cycle leaves the record byte-identical"
else
  common_test_fail "second cycle leaves the record byte-identical"
fi
evaluate "$r" false "sess_fixture_other"
expect_verdict "a different session is a first cycle again and computes a fresh warning over the same dirt" "admit"
expect_warning_names_path "the fresh session's warning names the same dirty path" "src/b.txt"
if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e '.first_cycle == true and .replayed == false' >/dev/null 2>&1; then
  common_test_pass "the fresh session's warning is a fresh first-cycle computation, not a replay"
else
  common_test_fail "the fresh session's warning is a fresh first-cycle computation, not a replay" "  $BATCH_ADMISSION_DIRTY_WARNING"
fi
fgit -C "$r" checkout -q -b side
evaluate "$r"
expect_verdict "the branch test still runs on a later cycle" "refuse" "off_integration_branch"
if [ "$(cat "$rec")" = "$before" ] && [ "$(find "$r/specs/.orchestration/batch" -type f | wc -l)" = "2" ]; then
  common_test_pass "one record per session, untouched by later refusals"
else
  common_test_fail "one record per session, untouched by later refusals"
fi

# =====================================================================
common_test_info "=== Case 15b: a second cycle of the SAME session replays the recorded warning, never a fresh tree read ==="
r="$(mkrepo)"
echo 'dirty before the first cycle' >> "$r/src/b.txt"
evaluate "$r"
expect_verdict "first cycle over pre-existing dirt admits" "admit"
first_warning="$BATCH_ADMISSION_DIRTY_WARNING"
expect_warning_names_path "first-cycle warning names the dirty path" "src/b.txt"
rec="$(record_of "$r")"
if jq -e '.dirty_tree_warning != null and (.dirty_tree_warning.replayed == false)' "$rec" >/dev/null 2>&1; then
  common_test_pass "the persisted record carries the warning with replayed false"
else
  common_test_fail "the persisted record carries the warning with replayed false" "  $(cat "$rec")"
fi
# Make the tree dirtier still, to prove a second cycle does not re-read it.
echo 'dirty after the first cycle' >> "$r/src/a.txt"
evaluate "$r"
expect_verdict "second cycle of the same session admits" "admit"
if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e '.replayed == true' >/dev/null 2>&1; then
  common_test_pass "second cycle's warning is marked replayed"
else
  common_test_fail "second cycle's warning is marked replayed" "  $BATCH_ADMISSION_DIRTY_WARNING"
fi
expect_warning_names_path "second cycle's replayed warning still names the FIRST-cycle path" "src/b.txt"
if printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -e '
    (.paths | map(.path) | index("src/a.txt")) == null' >/dev/null 2>&1; then
  common_test_pass "second cycle's replayed warning does NOT name the path dirtied after the first cycle (no fresh tree read)"
else
  common_test_fail "second cycle's replayed warning does NOT name the path dirtied after the first cycle (no fresh tree read)" "  $BATCH_ADMISSION_DIRTY_WARNING"
fi
if [ "$(printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -c 'del(.replayed)')" \
     = "$(printf '%s' "$first_warning" | jq -c 'del(.replayed)')" ]; then
  common_test_pass "the replayed warning is byte-identical to the first-cycle warning but for the replayed flag"
else
  common_test_fail "the replayed warning is byte-identical to the first-cycle warning but for the replayed flag" "  first=$first_warning second=$BATCH_ADMISSION_DIRTY_WARNING"
fi
rendered="$(batch_admission_dirty_warning_render "$BATCH_ADMISSION_DIRTY_WARNING" operator)"
if printf '%s' "$rendered" | grep -qiF "snapshot"; then
  common_test_pass "the operator-audience render frames a replayed warning as a snapshot"
else
  common_test_fail "the operator-audience render frames a replayed warning as a snapshot" "  $rendered"
fi

# =====================================================================
common_test_info "=== Case 16: dry-run evaluates and reports, writes nothing ==="
r="$(mkrepo)"
evaluate "$r" true
expect_verdict "dry-run admit" "admit"
expect_no_record "dry-run admit writes no record" "$r"
echo 'changed' >> "$r/src/b.txt"
evaluate "$r" true
expect_verdict "dry-run still reports an admit" "admit"
expect_warning_names_path "dry-run still reports the warning, naming the dirty path" "src/b.txt"
expect_no_record "dry-run admit-with-warning writes no record" "$r"

# =====================================================================
common_test_info "=== Case 17: safe under a caller's set -euo pipefail, and idempotent to source ==="
r="$(mkrepo)"
fgit -C "$r" checkout -q -b side
strict_out="$(bash -c '
  set -euo pipefail
  source "$1"; source "$2"; source "$2"
  batch_admission_evaluate "$3" "$3/specs" sess_strict false "[1]" ""
  echo "${BATCH_ADMISSION_VERDICT}/${BATCH_ADMISSION_REASON}"
  batch_admission_evaluate "$4" "$4/specs" sess_strict false
  echo "${BATCH_ADMISSION_VERDICT}/${BATCH_ADMISSION_REASON}"
' _ "$PATTERNS_LIB" "$LIB_PATH" "$r" "$TOP_WORKDIR/does-not-exist" 2>/dev/null)"
if [ "$strict_out" = "$(printf 'refuse/off_integration_branch\nskip/')" ]; then
  common_test_pass "a refusal and a missing root both return 0 under errexit"
else
  common_test_fail "a refusal and a missing root both return 0 under errexit" "  got: $strict_out"
fi

# =====================================================================
common_test_info "=== Case 18: record path resolver ==="
if [ "$(runtime_batch_record_path "some/specs" "sess_x")" = "some/specs/.orchestration/batch/sess_x.json" ] \
  && [ "$(batch_admission_record_path "some/specs" "sess_x")" = "some/specs/.orchestration/batch/sess_x.json" ]; then
  common_test_pass "both resolvers return the batch/ subdirectory path"
else
  common_test_fail "both resolvers return the batch/ subdirectory path"
fi
r="$(mkrepo)"
batch_admission_evaluate "$r" "$r/specs" "" false >/dev/null 2>&1
expect_verdict "an empty session identity still evaluates" "admit"
expect_no_record "an empty session identity writes no record" "$r"

# =====================================================================
common_test_info "=== Case 19: doc-sync -- state territory and the implementing work's name ==="
if [ ! -f "$SCHEMA_DOC" ]; then
  common_test_fail "schema document present" "  missing: $SCHEMA_DOC"
else
  [ "${#BATCH_ADMISSION_STATE_TERRITORY[@]}" = "3" ] \
    && common_test_pass "state territory has exactly three members" \
    || common_test_fail "state territory has exactly three members"
  for member in "${BATCH_ADMISSION_STATE_TERRITORY[@]}"; do
    if grep -qE "^- \`${member//./\\.}/?\`" "$SCHEMA_DOC"; then
      common_test_pass "schema document lists state-territory member ${member}"
    else
      common_test_fail "schema document lists state-territory member ${member}"
    fi
  done
  doc_members="$(sed -n '/^\*\*State territory\*\*/,/^A blanket clean-tree test/p' "$SCHEMA_DOC" | grep -c '^- `')"
  [ "$doc_members" = "3" ] \
    && common_test_pass "schema document lists exactly three state-territory members" \
    || common_test_fail "schema document lists exactly three state-territory members" "  found $doc_members"
  grep -qF "$BATCH_ADMISSION_ISOLATION_WORK" "$SCHEMA_DOC" \
    && common_test_pass "schema document names the implementing work" \
    || common_test_fail "schema document names the implementing work"
  for reason in isolation_unimplemented off_integration_branch; do
    grep -qF "\`$reason\`" "$SCHEMA_DOC" \
      && common_test_pass "schema document names stop reason $reason" \
      || common_test_fail "schema document names stop reason $reason"
  done
fi

# =====================================================================
# Record lookup by member task, and the landing-proof appender
# =====================================================================
echo ""
echo "--- record lookup by member task, landing-proof append ---"
root="$(mkrepo)"
specs="$root/specs"
[ -z "$(batch_admission_record_for_task "$specs" 7)" ] \
  && common_test_pass "lookup prints nothing when no batch directory exists" \
  || common_test_fail "lookup prints nothing when no batch directory exists"
mkdir -p "$specs/.orchestration/batch"
write_rec() { # <session> <admitted_at> <task_numbers_json>
  jq -n --arg s "$1" --arg a "$2" --argjson t "$3" \
    '{schema:1,session_id:$s,task_numbers:$t,admitted_at:$a,landing_proofs:[]}' \
    > "$(record_of "$root" "$1")"
}
write_rec sess_old "2026-01-01T00:00:00Z" '[7,8]'
write_rec sess_new "2026-02-01T00:00:00Z" '[7]'
write_rec sess_other "2026-03-01T00:00:00Z" '[70,17]'
echo 'not json' > "$specs/.orchestration/batch/sess_broken.json"
[ "$(batch_admission_record_for_task "$specs" 7)" = "$(record_of "$root" sess_new)" ] \
  && common_test_pass "lookup returns the newest record listing the task" \
  || common_test_fail "lookup returns the newest record listing the task" "  got $(batch_admission_record_for_task "$specs" 7)"
[ "$(batch_admission_record_for_task "$specs" 8)" = "$(record_of "$root" sess_old)" ] \
  && common_test_pass "lookup matches by membership, not by position" \
  || common_test_fail "lookup matches by membership, not by position"
want_all="$(record_of "$root" sess_new)"$'\n'"$(record_of "$root" sess_old)"
[ "$(batch_admission_record_for_task "$specs" 7 all)" = "$want_all" ] \
  && common_test_pass "lookup 'all' lists every record for the task, newest first" \
  || common_test_fail "lookup 'all' lists every record for the task, newest first"
[ -z "$(batch_admission_record_for_task "$specs" 9)" ] \
  && common_test_pass "lookup prints nothing for a task no record lists (7 does not match 70 or 17)" \
  || common_test_fail "lookup prints nothing for a task no record lists"
[ -z "$(batch_admission_record_for_task "$specs" "7x")" ] \
  && common_test_pass "lookup prints nothing for a non-numeric task" \
  || common_test_fail "lookup prints nothing for a non-numeric task"

rec="$(record_of "$root" sess_new)"
out="$(batch_admission_append_landing_proof "$rec" '{"task_number":7,"end_commit":"abc"}' 2>"$ERR")"
if [ "$out" = "appended" ] && [ "$(jq -c '.landing_proofs' "$rec")" = '[{"task_number":7,"end_commit":"abc"}]' ] \
   && [ "$(jq -r '.session_id' "$rec")" = "sess_new" ]; then
  common_test_pass "append adds one proof and keeps the record's other fields"
else
  common_test_fail "append adds one proof and keeps the record's other fields" "  out='$out' $(cat "$rec")"
fi
batch_admission_append_landing_proof "$rec" '{"task_number":7,"end_commit":"def"}' >/dev/null 2>&1
[ "$(jq -r '[.landing_proofs[].end_commit] | join(",")' "$rec")" = "abc,def" ] \
  && common_test_pass "append is append-only and ordered" \
  || common_test_fail "append is append-only and ordered"
before="$(cksum < "$rec")"
out="$(batch_admission_append_landing_proof "$rec" '[1,2]' 2>"$ERR")"
if [ -z "$out" ] && [ "$(cksum < "$rec")" = "$before" ] && grep -q 'not a JSON object' "$ERR"; then
  common_test_pass "append refuses a non-object proof with a named warning, record byte-identical"
else
  common_test_fail "append refuses a non-object proof with a named warning, record byte-identical"
fi
out="$(batch_admission_append_landing_proof "$specs/.orchestration/batch/absent.json" '{}' 2>"$ERR")"
if [ -z "$out" ] && grep -q 'no batch record' "$ERR"; then
  common_test_pass "append to a missing record warns and writes nothing"
else
  common_test_fail "append to a missing record warns and writes nothing"
fi
[ -z "$(find "$specs/.orchestration/batch" -name '*.tmp.*')" ] \
  && common_test_pass "append leaves no temporary file behind" \
  || common_test_fail "append leaves no temporary file behind"

# =====================================================================
common_test_info "=== Case 20: batch_admission_slice_plan_dir -- declared, default, malformed, normalization ==="
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"slice_plan_dir\":\"team-plans/slices\"}")"
got="$(batch_admission_slice_plan_dir "$r")"; rc=$?
[ "$got" = "team-plans/slices" ] && [ "$rc" = "0" ] \
  && common_test_pass "declared non-empty string is returned verbatim, rc 0" \
  || common_test_fail "declared non-empty string is returned verbatim, rc 0" "  got='$got' rc=$rc"

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\"}")"
got="$(batch_admission_slice_plan_dir "$r")"; rc=$?
[ "$got" = ".slice-plans" ] && [ "$rc" = "0" ] \
  && common_test_pass "key absent returns the documented default, rc 0" \
  || common_test_fail "key absent returns the documented default, rc 0" "  got='$got' rc=$rc"

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"slice_plan_dir\":\"\"}")"
got="$(batch_admission_slice_plan_dir "$r")"
[ "$got" = ".slice-plans" ] \
  && common_test_pass "key present but empty string returns the default" \
  || common_test_fail "key present but empty string returns the default" "  got='$got'"

for bad in '42' '["a"]' '{"x":1}' 'null'; do
  r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"slice_plan_dir\":$bad}")"
  got="$(batch_admission_slice_plan_dir "$r")"; rc=$?
  if [ "$got" = ".slice-plans" ] && [ "$rc" = "0" ]; then
    common_test_pass "slice_plan_dir $bad reads as the default, rc 0"
  else
    common_test_fail "slice_plan_dir $bad reads as the default, rc 0" "  got='$got' rc=$rc"
  fi
done

nodecl="$(mktemp -d -p "$TOP_WORKDIR")"
got="$(batch_admission_slice_plan_dir "$nodecl")"; rc=$?
[ "$got" = ".slice-plans" ] && [ "$rc" = "0" ] \
  && common_test_pass "no .claude-extensions.json file at all returns the default, rc 0" \
  || common_test_fail "no .claude-extensions.json file at all returns the default, rc 0" "  got='$got' rc=$rc"

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"slice_plan_dir\":\"plans/slices/\"}")"
got="$(batch_admission_slice_plan_dir "$r")"
[ "$got" = "plans/slices" ] \
  && common_test_pass "a declared value with a trailing slash normalizes" \
  || common_test_fail "a declared value with a trailing slash normalizes" "  got='$got'"

# =====================================================================
common_test_info "=== Case 21: three-layer cause guess and the /meta suggestion ==="

cause_of() { # <warning_json> <path> -- the .cause object for <path>, or "null"
  printf '%s' "$1" | jq -c --arg p "$2" '(.paths // []) | map(select(.path == $p)) | .[0].cause // null'
}

# --- (21a) layer 1: source-store classification ---
r="$(mkrepo)"
mkdir -p "$r/agent-system/extensions/core/scripts"
echo "{\"extensions\":{\"core\":{\"source_dir\":\"$r/agent-system/extensions/core\"}},\"version\":1,\"integration_branch\":\"$BRANCH\"}" > "$r/.claude-extensions.json"
echo 'x' > "$r/agent-system/extensions/core/scripts/foo.sh"
fgit -C "$r" add -- agent-system/extensions/core/scripts/foo.sh
fgit -C "$r" commit -q -m "seed agent-system path"
echo 'dirty' >> "$r/agent-system/extensions/core/scripts/foo.sh"
evaluate "$r"
expect_verdict "a source-store dirty path admits" "admit"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" "agent-system/extensions/core/scripts/foo.sh")"
if printf '%s' "$cause" | jq -e '.layer1 == "source-store" and (.layer1_remedy // "") != ""' >/dev/null 2>&1; then
  common_test_pass "(21a) a path under a declared source_dir classifies source-store with a remedy"
else
  common_test_fail "(21a) a path under a declared source_dir classifies source-store with a remedy" "  cause=$cause"
fi

# --- (21b) layer 1: slice-plan-dir classification (default dir, undeclared) ---
r="$(mkrepo)"
mkdir -p "$r/.slice-plans"
echo '{}' > "$r/.slice-plans/plan1.json"
fgit -C "$r" add -- .slice-plans/plan1.json
fgit -C "$r" commit -q -m "seed slice plan"
echo '{"changed":true}' > "$r/.slice-plans/plan1.json"
evaluate "$r"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" ".slice-plans/plan1.json")"
if printf '%s' "$cause" | jq -e '.layer1 == "slice-plan-dir"' >/dev/null 2>&1; then
  common_test_pass "(21b) a path under the declared slice_plan_dir classifies slice-plan-dir"
else
  common_test_fail "(21b) a path under the declared slice_plan_dir classifies slice-plan-dir" "  cause=$cause"
fi
if printf '%s' "$cause" | jq -e '(.layer2_writer // "") == "/slice"' >/dev/null 2>&1; then
  common_test_pass "(21b) layer 2 attributes the slice-plan-dir path to /slice"
else
  common_test_fail "(21b) layer 2 attributes the slice-plan-dir path to /slice" "  cause=$cause"
fi
if printf '%s' "$cause" | jq -e '(.layer2_suggestion // "") | contains("agent-system/extensions/git/commands/slice.md") and contains("/meta")' >/dev/null 2>&1; then
  common_test_pass "(21b) the /meta suggestion names the writer's source-store path"
else
  common_test_fail "(21b) the /meta suggestion names the writer's source-store path" "  cause=$cause"
fi
rendered="$(batch_admission_dirty_warning_render "$BATCH_ADMISSION_DIRTY_WARNING" operator)"
if printf '%s' "$rendered" | grep -qF "SUGGESTED FOLLOW-UP" && printf '%s' "$rendered" | grep -qF "/meta"; then
  common_test_pass "(21b) the renderer emits the suggestion block for a layer-2-attributed path"
else
  common_test_fail "(21b) the renderer emits the suggestion block for a layer-2-attributed path" "  $rendered"
fi

# --- (21c) layer 1: test / deliverable / unknown classifications, and a .txt path (used by
#     every earlier case in this suite) classifying unknown, confirming nothing above was
#     accidentally relying on a narrower fallback ---
r="$(mkrepo)"
echo 'x' > "$r/test-sample.sh"
mkdir -p "$r/lua"
echo 'x' > "$r/lua/foo.lua"
echo 'x' > "$r/weirdfile"
fgit -C "$r" add -- test-sample.sh lua/foo.lua weirdfile
fgit -C "$r" commit -q -m "seed layer-1 shape fixtures"
echo y >> "$r/test-sample.sh"; echo y >> "$r/lua/foo.lua"; echo y >> "$r/weirdfile"
evaluate "$r"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" "test-sample.sh")"
[ "$(printf '%s' "$cause" | jq -r '.layer1')" = "test" ] \
  && common_test_pass "(21c) a test-*.sh basename classifies test" \
  || common_test_fail "(21c) a test-*.sh basename classifies test" "  cause=$cause"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" "lua/foo.lua")"
[ "$(printf '%s' "$cause" | jq -r '.layer1')" = "deliverable" ] \
  && common_test_pass "(21c) a lua/ path classifies deliverable" \
  || common_test_fail "(21c) a lua/ path classifies deliverable" "  cause=$cause"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" "weirdfile")"
[ "$(printf '%s' "$cause" | jq -r '.layer1')" = "unknown" ] \
  && common_test_pass "(21c) an unrecognised shape classifies unknown -- never an error" \
  || common_test_fail "(21c) an unrecognised shape classifies unknown -- never an error" "  cause=$cause"
[ "$(_bal_classify_path "$r" "src/a.txt" | cut -f1)" = "unknown" ] \
  && common_test_pass "(21c) a plain .txt path (used throughout this suite) classifies unknown directly" \
  || common_test_fail "(21c) a plain .txt path (used throughout this suite) classifies unknown directly"

# --- (21d) layers 2 and 3 both yielding nothing: still admits, warning still renders, no
#     suggestion block, no error. A freshly staged (never-before-committed) deliverable path has
#     no layer-2 row and no prior git history to find. ---
r="$(mkrepo)"
mkdir -p "$r/lua"
echo 'brand new' > "$r/lua/newfile.lua"
fgit -C "$r" add -- lua/newfile.lua
evaluate "$r"
expect_verdict "a never-committed staged file still admits" "admit"
expect_warning_names_path "the warning still names the never-committed path" "lua/newfile.lua"
cause="$(cause_of "$BATCH_ADMISSION_DIRTY_WARNING" "lua/newfile.lua")"
if printf '%s' "$cause" | jq -e '
    .layer1 == "deliverable" and ((.layer2_writer // "") == "") and ((.layer2_suggestion // "") == "")
    and ((.layer3_commit // "") == "")' >/dev/null 2>&1; then
  common_test_pass "(21d) layers 2 and 3 both yield nothing -- no error, no suggestion"
else
  common_test_fail "(21d) layers 2 and 3 both yield nothing -- no error, no suggestion" "  cause=$cause"
fi
rendered="$(batch_admission_dirty_warning_render "$BATCH_ADMISSION_DIRTY_WARNING" operator)"
if printf '%s' "$rendered" | grep -qF "lua/newfile.lua" && printf '%s' "$rendered" | grep -qF "(no attribution)" \
   && ! printf '%s' "$rendered" | grep -qF "SUGGESTED FOLLOW-UP"; then
  common_test_pass "(21d) the render shows '(no attribution)' and no suggestion block for this path"
else
  common_test_fail "(21d) the render shows '(no attribution)' and no suggestion block for this path" "  $rendered"
fi

# --- (21e) layer 3's subprocess count does not grow with the dirty-path count (R7) ---
#
# VERDICT (measured, not hypothesised): the guarantee IS made (batch-admission-lib.sh:473-478,
# :508-511, "exactly ONE git log invocation over the WHOLE dirty-path set") and the library DOES
# honour it -- a full 145-case run routed through an argv-logging shim on PATH shows 312 total
# git invocations, of which exactly 13 are the `log --max-count=50 --name-only
# --format=COMMIT:%H` call this case targets, each carrying every one of its pathspecs on a
# single command line. The defect was this case's OWN counting instrument, not the library:
# `real_git="$(command -v git)"` captured the bare string "git" rather than an absolute path,
# because `common.sh:682` defines a `git() { _common_test_git_guard "$@"; }` safety-guard
# FUNCTION whenever the top-level script's own basename matches `test-*.sh` (true for this
# suite), and `command -v` on a defined function returns only its name. The fakebin shim's
# `exec "$real_git" "$@"` then became `exec "git" "$@"`, which a freshly exec'd `#!/usr/bin/env
# bash` child (where the guard function is not defined, functions not being inherited across
# exec unless `export -f`) resolved via PATH straight back to this same fakebin/git script --
# a same-PID self-exec loop bounded only by the surrounding `timeout 5`, producing a few hundred
# to a few thousand counter lines depending on how fast the loop spun before the timeout fired
# (reproduced directly: instrumenting the shim showed one unchanging PID and one unchanging argv
# repeated for the whole inflated count). `type -P git` bypasses function/alias/builtin
# resolution and always returns the real absolute path, so it is immune to this guard
# regardless of which test file defines it. The assertion itself needed no change.
fakebin="$(mktemp -d -p "$TOP_WORKDIR")"
counter="$TOP_WORKDIR/git_call_count"
real_git="$(type -P git)"
cat > "$fakebin/git" <<FAKEEOF
#!/usr/bin/env bash
echo x >> "$counter"
exec "$real_git" "\$@"
FAKEEOF
chmod +x "$fakebin/git"
r="$(mkrepo)"
: > "$counter"
PATH="$fakebin:$PATH" _bal_layer3_last_commits "$r" "src/a.txt" >/dev/null
count_1=$(wc -l < "$counter" | tr -d ' ')
: > "$counter"
PATH="$fakebin:$PATH" _bal_layer3_last_commits "$r" \
  "p/1" "p/2" "p/3" "p/4" "p/5" "p/6" "p/7" "p/8" "p/9" "p/10" >/dev/null
count_10=$(wc -l < "$counter" | tr -d ' ')
if [ "$count_1" = "$count_10" ] && [ "$count_1" = "1" ]; then
  common_test_pass "(21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count (1 vs 10)"
else
  common_test_fail "(21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count (1 vs 10)" "  count_1=$count_1 count_10=$count_10"
fi

# --- (21f) a forced layer-3 failure (nonexistent root) renders as nothing, never an error ---
out3="$(_bal_layer3_last_commits "$TOP_WORKDIR/does-not-exist-at-all" "a.txt" 2>"$ERR")"
rc3=$?
if [ -z "$out3" ] && [ "$rc3" = "0" ]; then
  common_test_pass "(21f) layer 3 over a nonexistent root renders as nothing"
else
  common_test_fail "(21f) layer 3 over a nonexistent root renders as nothing" "  out='$out3' rc=$rc3"
fi

# =====================================================================
common_test_info "=== Case 22: batch_admission_present_verdict -- presentation-only, writes nothing (R1) ==="

# --- (22a) a clean, declared, record-free fixture: the wrapper admits silently and leaves the
# batch-record directory EMPTY -- the direct mechanical check on R1 (a presentation call must
# never write or pre-empt the live cycle's one batch record). ---
r="$(mkrepo)"
pv_out="$(batch_admission_present_verdict "$r" "$r/specs" sess_pv_clean '[1]')"
if [ -z "$pv_out" ]; then
  common_test_pass "(22a) a clean admit prints nothing"
else
  common_test_fail "(22a) a clean admit prints nothing" "  $pv_out"
fi
expect_no_record "(22a) a presentation call over a clean fixture leaves the batch-record directory empty" "$r"

# --- (22b) a refusing verdict (off branch) is stated up front, naming reason and remedy, and
# never prints "admit"/"verified admissible". ---
r="$(mkrepo)"
fgit -C "$r" checkout -q -b side
# Direct invocation (stdout redirected to a file, not a `$(...)` command substitution) so the
# BATCH_ADMISSION_* result variables the wrapper sets actually persist into THIS shell -- a
# command substitution would fork a subshell and discard them.
pv_tmp="$(mktemp)"
batch_admission_present_verdict "$r" "$r/specs" sess_pv_refuse '[1]' > "$pv_tmp"
pv_out="$(cat "$pv_tmp")"
rm -f "$pv_tmp"
if printf '%s' "$pv_out" | grep -qF "ADMISSION WOULD REFUSE (off_integration_branch)" \
   && printf '%s' "$pv_out" | grep -qF "'side'" && printf '%s' "$pv_out" | grep -qF "'$BRANCH'"; then
  common_test_pass "(22b) a refusing verdict is stated up front, naming the reason and both branches"
else
  common_test_fail "(22b) a refusing verdict is stated up front, naming the reason and both branches" "  $pv_out"
fi
if printf '%s' "$pv_out" | grep -qiE 'verified admissible'; then
  common_test_fail "(22b) a refusing verdict never prints 'verified admissible'" "  $pv_out"
else
  common_test_pass "(22b) a refusing verdict never prints 'verified admissible'"
fi
expect_no_record "(22b) a refusing presentation call writes no batch record" "$r"
[ "$BATCH_ADMISSION_VERDICT" = "refuse" ] && [ "$BATCH_ADMISSION_REASON" = "off_integration_branch" ] \
  && common_test_pass "(22b) the wrapper still sets BATCH_ADMISSION_VERDICT/REASON for the caller" \
  || common_test_fail "(22b) the wrapper still sets BATCH_ADMISSION_VERDICT/REASON for the caller"

# --- (22c) an admitting verdict carrying a dirty-tree warning renders the warning (not
# suppressed), and writes no record either. ---
r="$(mkrepo)"
echo 'new' > "$r/src/staged.txt"
fgit -C "$r" add -- src/staged.txt
pv_out="$(batch_admission_present_verdict "$r" "$r/specs" sess_pv_warn '[1]')"
if printf '%s' "$pv_out" | grep -qF "src/staged.txt" && printf '%s' "$pv_out" | grep -qiF "WARNING:"; then
  common_test_pass "(22c) an admit-with-warning verdict renders the warning, not suppressed"
else
  common_test_fail "(22c) an admit-with-warning verdict renders the warning, not suppressed" "  $pv_out"
fi
expect_no_record "(22c) an admit-with-warning presentation call writes no batch record" "$r"

# =====================================================================
common_test_info "=== Case 23: a warning larger than one argument string still admits, warns and records ==="
# =====================================================================
# The kernel caps a single argument string at 128 KiB on Linux; a warning object over that size
# must never be handed to jq as an argument, or the exec fails and takes the caller down with it.
r="$(mkrepo)"
big_pad="$(printf 'p%.0s' $(seq 1 120))"
big_files=()
for big_i in $(seq 1 700); do
  big_f="src/big/${big_pad}_${big_i}.txt"
  big_files+=("$big_f")
done
mkdir -p "$r/src/big"
for big_f in "${big_files[@]}"; do echo 'seed' > "$r/$big_f"; done
fgit -C "$r" add -- "${big_files[@]}"
fgit -C "$r" commit -q -m "seed many"
for big_f in "${big_files[@]}"; do echo 'dirty' > "$r/$big_f"; done
evaluate "$r"
expect_verdict "(23) an oversized dirty set still admits" admit
if [ "${#BATCH_ADMISSION_DIRTY_WARNING}" -gt 131072 ]; then
  common_test_pass "(23) the fixture's warning exceeds one argument string (${#BATCH_ADMISSION_DIRTY_WARNING} chars)"
else
  common_test_fail "(23) the fixture's warning exceeds one argument string" "  length: ${#BATCH_ADMISSION_DIRTY_WARNING}"
fi
if [ "$(printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -r '.count' 2>/dev/null)" = "700" ] \
   && [ "$(printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -r '.paths | length' 2>/dev/null)" = "700" ]; then
  common_test_pass "(23) the oversized warning names every dirty path"
else
  common_test_fail "(23) the oversized warning names every dirty path" "  count/paths: $(printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -c '[.count, (.paths | length)]' 2>/dev/null)"
fi
if [ "$(jq -r '.dirty_tree_warning.count' "$(record_of "$r")" 2>/dev/null)" = "700" ]; then
  common_test_pass "(23) the batch record persists the oversized warning"
else
  common_test_fail "(23) the batch record persists the oversized warning" "  record: $(record_of "$r")"
fi

# =====================================================================
common_test_info "=== Case 24: batch_admission_landing_lines -- well-formed, absence shapes, malformed entry ==="

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"dev\",\"remote\":\"origin\",\"branch\":\"dev\",\"mode\":\"squash\"},{\"id\":\"release\",\"remote\":\"origin\",\"branch\":\"release-1.2\",\"mode\":\"pr\"}]}")"
got="$(batch_admission_landing_lines "$r")"; rc=$?
if [ "$rc" = "0" ] \
  && [ "$(printf '%s' "$got" | jq -c 'map({id,remote,branch,mode}) | sort_by(.id)')" = '[{"id":"dev","remote":"origin","branch":"dev","mode":"squash"},{"id":"release","remote":"origin","branch":"release-1.2","mode":"pr"}]' ]; then
  common_test_pass "(24a) a well-formed two-line declaration is echoed back as compact JSON, rc 0"
else
  common_test_fail "(24a) a well-formed two-line declaration is echoed back as compact JSON, rc 0" "  got='$got' rc=$rc"
fi

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"stacked\",\"remote\":\"\",\"branch\":\"stackbranch\",\"mode\":\"stack\"}]}")"
got="$(batch_admission_landing_lines "$r")"
if [ "$(printf '%s' "$got" | jq -r '.[0].mode')" = "squash" ]; then
  common_test_pass "(24b) a declared 'stack' mode canonicalizes to 'squash', matching ss_check_landing_mode's own read canonicalization"
else
  common_test_fail "(24b) a declared 'stack' mode canonicalizes to 'squash'" "  got='$got'"
fi

# Absence shapes: no key, no file, no jq, an empty array -- every one resolves to nothing at
# all (never a refusal, never an empty-but-present JSON array), the fail-open table this
# function's own doc comment promises.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\"}")"
got="$(batch_admission_landing_lines "$r")"; rc=$?
[ -z "$got" ] && [ "$rc" = "0" ] \
  && common_test_pass "(24c) key absent echoes nothing, rc 0" \
  || common_test_fail "(24c) key absent echoes nothing, rc 0" "  got='$got' rc=$rc"

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[]}")"
got="$(batch_admission_landing_lines "$r")"; rc=$?
[ -z "$got" ] && [ "$rc" = "0" ] \
  && common_test_pass "(24d) an empty declared array echoes nothing, rc 0" \
  || common_test_fail "(24d) an empty declared array echoes nothing, rc 0" "  got='$got' rc=$rc"

nodecl24="$(mktemp -d -p "$TOP_WORKDIR")"
got="$(batch_admission_landing_lines "$nodecl24")"; rc=$?
[ -z "$got" ] && [ "$rc" = "0" ] \
  && common_test_pass "(24e) no .claude-extensions.json file at all echoes nothing, rc 0" \
  || common_test_fail "(24e) no .claude-extensions.json file at all echoes nothing, rc 0" "  got='$got' rc=$rc"

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"dev\",\"remote\":\"origin\",\"branch\":\"dev\",\"mode\":\"squash\"}]}")"
PATH_without_jq="$TOP_WORKDIR/no-jq-bin24"
mkdir -p "$PATH_without_jq"
for bin in bash git sed awk grep cat mkdir rm printf mktemp dirname basename sort head tr; do
  resolved="$(command -v "$bin" 2>/dev/null)" || continue
  ln -sf "$resolved" "$PATH_without_jq/$bin"
done
got="$(PATH="$PATH_without_jq" bash -c "source '$LIB_PATH'; batch_admission_landing_lines '$r'" 2>/dev/null)"; rc=$?
[ -z "$got" ] && [ "$rc" = "0" ] \
  && common_test_pass "(24f) jq unreachable on PATH echoes nothing, rc 0" \
  || common_test_fail "(24f) jq unreachable on PATH echoes nothing, rc 0" "  got='$got' rc=$rc"

# A malformed entry is dropped individually, by a named warning, without discarding the good
# entry alongside it in the same declared array.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"dev\",\"remote\":\"origin\",\"branch\":\"dev\",\"mode\":\"squash\"},{\"id\":\"bad\"},{\"id\":\"\",\"remote\":\"origin\",\"branch\":\"x\",\"mode\":\"pr\"},{\"id\":\"badmode\",\"remote\":\"origin\",\"branch\":\"y\",\"mode\":\"rebase\"}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq 'length')" = "1" ] && [ "$(printf '%s' "$got" | jq -r '.[0].id')" = "dev" ] \
  && grep -q 'dropping malformed landing_lines\[1\]' "$ERR" \
  && grep -q 'dropping malformed landing_lines\[2\]' "$ERR" \
  && grep -q 'dropping malformed landing_lines\[3\]' "$ERR"; then
  common_test_pass "(24g) a malformed entry is dropped individually with a named warning, keeping the well-formed entry in the same array"
else
  common_test_fail "(24g) a malformed entry is dropped individually with a named warning" "  got='$got' err=$(cat "$ERR")"
fi

# A `mode` list: every member canonicalized, declared order kept, duplicates removed; `mode`
# is the list's first member, so a consumer reading `.mode` alone keeps working.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"main\",\"remote\":\"origin\",\"branch\":\"main\",\"mode\":[\"stack\",\"pr\",\"squash\"]}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq -c '.[0].modes')" = '["squash","pr"]' ] \
  && [ "$(printf '%s' "$got" | jq -r '.[0].mode')" = "squash" ] \
  && [ "$(printf '%s' "$got" | jq 'length')" = "1" ] && [ ! -s "$ERR" ]; then
  common_test_pass "(24h) a list mode emits a canonical, de-duplicated modes list and its first member as mode"
else
  common_test_fail "(24h) a list mode emits a canonical, de-duplicated modes list and its first member as mode" "  got='$got' err=$(cat "$ERR")"
fi

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"release\",\"remote\":\"origin\",\"branch\":\"release-1.2\",\"mode\":\"pr\"}]}")"
got="$(batch_admission_landing_lines "$r")"
if [ "$(printf '%s' "$got" | jq -c '.[0] | [.mode, .modes]')" = '["pr",["pr"]]' ]; then
  common_test_pass "(24i) a single-string mode emits a one-member modes list"
else
  common_test_fail "(24i) a single-string mode emits a one-member modes list" "  got='$got'"
fi

# An empty list and a list with an unknown member are each dropped by name; the good entry
# beside them survives.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"empty\",\"remote\":\"origin\",\"branch\":\"a\",\"mode\":[]},{\"id\":\"unknown\",\"remote\":\"origin\",\"branch\":\"b\",\"mode\":[\"pr\",\"rebase\"]},{\"id\":\"good\",\"remote\":\"origin\",\"branch\":\"c\",\"mode\":[\"pr\"]}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq -c 'map(.id)')" = '["good"]' ] \
  && grep -q 'dropping malformed landing_lines\[0\] entry (mode is neither' "$ERR" \
  && grep -q 'dropping malformed landing_lines\[1\] entry (mode is neither' "$ERR"; then
  common_test_pass "(24j) an empty mode list and a list with an unknown member are each dropped by name"
else
  common_test_fail "(24j) an empty mode list and a list with an unknown member are each dropped by name" "  got='$got' err=$(cat "$ERR")"
fi

# `source` is passed through verbatim -- a string, and a non-string alike. The reader neither
# resolves nor validates it: a mistyped source must not drop its line from the closing
# quantifier, and must not read as "no source" either.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"dev\",\"remote\":\"origin\",\"branch\":\"dev\",\"mode\":\"stack\"},{\"id\":\"release\",\"remote\":\"origin\",\"branch\":\"release-1.2\",\"mode\":\"pr\",\"source\":\"dev\"},{\"id\":\"odd\",\"remote\":\"origin\",\"branch\":\"odd\",\"mode\":\"pr\",\"source\":7},{\"id\":\"stray\",\"remote\":\"origin\",\"branch\":\"stray\",\"mode\":\"pr\",\"source\":\"no-such-line\"}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq -c 'map(.source)')" = '[null,"dev",7,"no-such-line"]' ] \
  && [ "$(printf '%s' "$got" | jq -c '.[0] | has("source")')" = "false" ] && [ ! -s "$ERR" ]; then
  common_test_pass "(24k) source survives verbatim (a string, a non-string, an unknown id) and is absent where undeclared"
else
  common_test_fail "(24k) source survives verbatim (a string, a non-string, an unknown id) and is absent where undeclared" "  got='$got' err=$(cat "$ERR")"
fi

# One branch, one line: an entry repeating an earlier entry's id, or its (remote, branch) pair,
# is dropped by name and the FIRST entry survives.
r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"main\",\"remote\":\"origin\",\"branch\":\"main\",\"mode\":\"stack\"},{\"id\":\"main\",\"remote\":\"origin\",\"branch\":\"other\",\"mode\":\"pr\"}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq -c 'map([.id, .branch, .mode])')" = '[["main","main","squash"]]' ] \
  && grep -q "dropping malformed landing_lines\[1\] entry (repeats an earlier entry's id" "$ERR"; then
  common_test_pass "(24l) a repeated id is dropped by name; the first entry survives"
else
  common_test_fail "(24l) a repeated id is dropped by name; the first entry survives" "  got='$got' err=$(cat "$ERR")"
fi

r="$(mkrepo "{\"integration_branch\":\"$BRANCH\",\"landing_lines\":[{\"id\":\"main-stack\",\"remote\":\"origin\",\"branch\":\"main\",\"mode\":\"stack\"},{\"id\":\"main-pr\",\"remote\":\"origin\",\"branch\":\"main\",\"mode\":\"pr\"},{\"id\":\"fork-main\",\"remote\":\"fork\",\"branch\":\"main\",\"mode\":\"pr\"}]}")"
got="$(batch_admission_landing_lines "$r" 2>"$ERR")"
if [ "$(printf '%s' "$got" | jq -c 'map(.id)')" = '["main-stack","fork-main"]' ] \
  && grep -q "dropping malformed landing_lines\[1\] entry (repeats an earlier entry's (remote, branch)" "$ERR" \
  && [ "$(grep -c 'dropping malformed' "$ERR")" = "1" ]; then
  common_test_pass "(24m) a repeated (remote, branch) is dropped by name; the first entry and a same-named branch on another remote survive"
else
  common_test_fail "(24m) a repeated (remote, branch) is dropped by name; the first entry and a same-named branch on another remote survive" "  got='$got' err=$(cat "$ERR")"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
