#!/usr/bin/env bash
# test-postflight-sapience-notes.sh - Regression suite for postflight-sapience-notes.sh, the
# single mechanically-anchored site where a completing task's agent-authored sapience_notes
# array reaches the Sapience vault.
#
# Stub mechanism: sapience-remember.sh itself is stubbed (never curl), because
# postflight-sapience-notes.sh calls its sibling by `${SCRIPT_DIR}/`-qualified path, so
# PATH-shadowing would not reach it. Each scratch's `.claude/scripts/sapience-remember.sh` is
# REPLACED with a small recorder script (not a copy of the real one, and so it needs no
# deploy-root-guard.sh of its own): it appends every argv element, one per line, followed by a
# `===CALL-END===` sentinel, to a recorder file named by `STUB_RECORDER`; optionally fails with
# exit 1 (after printing a diagnostic to stderr) when `--subject` matches `STUB_FAIL_SUBJECT`;
# and echoes a `dry-run-output for <subject>` line to stdout when `--dry-run` is among its args.
# `stub_call_count <recorder>` counts `===CALL-END===` sentinels to assert exact call counts.
#
# Follows the core shell-test convention: common_test_pass/_fail/_info, PASSED/FAILED integer
# counters, a `mktemp -d` workdir with a trap EXIT cleanup, and the two-candidate lib/common.sh
# bootstrap test-sapience-capture.sh already establishes for a suite living under the sapience
# extension (whose scripts/ has no lib/ of its own pre-deploy). Repo root via
# common_test_repo_root, never a fixed-depth `cd ../../..` walk.
#
# Cases (see each case's own header comment for detail):
#   1. N == 0                         -> zero stub calls, one knowledge-capture gap row, exit 0
#   2. N == 1                         -> exactly 1 stub call, minted subject/value, no gap row
#   3. N == 8                         -> exactly 8 stub calls, minted subject/value, no gap row
#   4. N == 12                        -> exactly 8 stub calls, one tooling bug or gap row
#   5. one mid-run failure within N=4 -> one infrastructure/transport unavailable row, all 4 attempted
#   6. sibling sapience-remember.sh absent -> exit 0, zero stub calls, zero issue rows
#   7. value with a double quote and a newline -> arrives at the stub as one intact argument
#   8. --dry-run                      -> propagates --dry-run into every stub invocation
#   9. missing/malformed .return-meta.json -> treated as N == 0 (one gap row, exit 0)
#  10. (Phase 4) linked repo: binding + stubbed GET -> exactly one GET for a 3-note batch, all
#      3 calls carry the same resolved --project-key
#  11. (Phase 4) unlinked repo: no binding -> zero GETs, no --project-key flag at all (today's
#      shape, byte-identical)
#  12. (Phase 5) a failed live note is spooled with the right fields; git status --porcelain
#      never mentions the spool (self-ignoring .gitignore)
#  13. (Phase 5) a later run -- including one with zero new notes -- replays and removes a
#      spooled entry
#  14. (Phase 5) several queued entries -> a replay failure makes exactly ONE drain call and
#      leaves the attempted entry queued with _attempts incremented
#  15. (Phase 5) the same note reaching this script twice posts it exactly once, both after
#      recovery (15a) and while still failing/queued (15b)
#  16. (Phase 5) exit 2 parks immediately regardless of attempts (16a); exit 1 parks only once
#      BOTH attempts >= 5 AND staged_at is 24h+ old are met (16b)
#  17. (Phase 5) --dry-run never mutates the spool (no drain replay, no append on failure)
#  18. (Phase 5) a held .drain.lock skips the drain for this run; a new live failure is still
#      appended (a different lock)
#  19. (Phase 5) a project binding present with an unresolved key defers (skips) the drain
#  20. (Phase 5) lib/sapience-spool-lib.sh absent -> byte-identical to pre-spool behavior, no
#      spool directory ever created
#  21. (Phase 5) true end-to-end with the REAL sapience-remember.sh: a failing curl stub spools
#      the note, a succeeding one drains it
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (postflight-sapience-notes.sh, deploy-root-guard.sh, issue-record.sh, or a lib/ dependency not
# found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../lib/common.sh"
elif [ -f "$SCRIPT_DIR/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-postflight-sapience-notes.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "postflight-sapience-notes.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/postflight-sapience-notes.sh" \
  "$SCRIPT_DIR/../postflight-sapience-notes.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"

GUARD_CANDIDATE_DEPLOYED="$REPO_ROOT/.claude/scripts/deploy-root-guard.sh"
GUARD_CANDIDATE_SOURCE="$SCRIPT_DIR/../../../core/scripts/deploy-root-guard.sh"
if [ -f "$GUARD_CANDIDATE_DEPLOYED" ]; then
  GUARD_SCRIPT="$GUARD_CANDIDATE_DEPLOYED"
elif [ -f "$GUARD_CANDIDATE_SOURCE" ]; then
  GUARD_SCRIPT="$GUARD_CANDIDATE_SOURCE"
else
  echo "ERROR: deploy-root-guard.sh not found at $GUARD_CANDIDATE_DEPLOYED or $GUARD_CANDIDATE_SOURCE" >&2
  exit 2
fi
common_test_declare_subject "$GUARD_SCRIPT"

ISSUE_RECORD_CANDIDATE_DEPLOYED="$REPO_ROOT/.claude/scripts/issue-record.sh"
ISSUE_RECORD_CANDIDATE_SOURCE="$SCRIPT_DIR/../../../core/scripts/issue-record.sh"
if [ -f "$ISSUE_RECORD_CANDIDATE_DEPLOYED" ]; then
  ISSUE_RECORD_SCRIPT="$ISSUE_RECORD_CANDIDATE_DEPLOYED"
elif [ -f "$ISSUE_RECORD_CANDIDATE_SOURCE" ]; then
  ISSUE_RECORD_SCRIPT="$ISSUE_RECORD_CANDIDATE_SOURCE"
else
  echo "ERROR: issue-record.sh not found at $ISSUE_RECORD_CANDIDATE_DEPLOYED or $ISSUE_RECORD_CANDIDATE_SOURCE" >&2
  exit 2
fi
common_test_declare_subject "$ISSUE_RECORD_SCRIPT"

ISSUE_RECORD_DIR="$(dirname "$ISSUE_RECORD_SCRIPT")"
TASK_LOOKUP_LIB_CANDIDATE="$ISSUE_RECORD_DIR/lib/task-lookup-lib.sh"
if [ ! -f "$TASK_LOOKUP_LIB_CANDIDATE" ]; then
  echo "ERROR: lib/task-lookup-lib.sh not found at $TASK_LOOKUP_LIB_CANDIDATE" >&2
  exit 2
fi
CENTRAL_LOG_LIB_CANDIDATE="$ISSUE_RECORD_DIR/lib/central-log-lib.sh"
common_test_declare_subject "$COMMON_SH"

# --- Spool/replay subjects (same deploy-tree-first/source-store resolution as
#     SCRIPT_UNDER_TEST above, so CORE_TEST_SUBJECT_MODE=source-store exercises the freshly
#     edited source-store copies of both). ---
SPOOL_LIB_SCRIPT="$(common_test_resolve_subject "lib/sapience-spool-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/sapience-spool-lib.sh" \
  "$SCRIPT_DIR/../lib/sapience-spool-lib.sh")" || exit 2
common_test_declare_subject "$SPOOL_LIB_SCRIPT"

REMEMBER_SCRIPT="$(common_test_resolve_subject "sapience-remember.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/sapience-remember.sh" \
  "$SCRIPT_DIR/../sapience-remember.sh")" || exit 2
common_test_declare_subject "$REMEMBER_SCRIPT"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# DEMO_TASK_NUMBER -- the fixture's own --task CLI-flag value, kept in a variable rather than a
# literal so this suite's source text never carries an adjacent "task"+digit citation.
DEMO_TASK_NUMBER="7"
DEMO_TASK_DIR_NAME="demo-task-dir"

# --- stub_call_count <recorder_file> -- counts ===CALL-END=== sentinels. ---
stub_call_count() {
  local recorder="$1" n
  if [ -f "$recorder" ]; then
    n="$(grep -c '^===CALL-END===$' "$recorder" 2>/dev/null)" || true
    echo "${n:-0}"
  else
    echo 0
  fi
}

# --- build_scratch [--with-stub|--no-stub] [--with-spool-lib|--no-spool-lib] -- builds an
#     isolated <scratch>/.claude/scripts/{postflight-sapience-notes.sh, deploy-root-guard.sh,
#     issue-record.sh, lib/common.sh, lib/task-lookup-lib.sh, lib/central-log-lib.sh (if
#     present)} tree, a scratch git repo, and a demo task directory at
#     specs/<DEMO_TASK_DIR_NAME>/. With --with-stub (the default), also installs the
#     recorder-stub sapience-remember.sh, with STUB_RECORDER exported to point at a fresh
#     recorder file inside the scratch (echoed as the second output line). With --with-spool-lib
#     (the default), also installs lib/sapience-spool-lib.sh -- --no-spool-lib omits it, for
#     Case 20's "library absent matches current behavior" fixture. Echoes the scratch root on
#     the first line. ---
build_scratch() {
  local with_stub="${1:---with-stub}"
  local with_spool_lib="${2:---with-spool-lib}"
  local scratch recorder
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs/$DEMO_TASK_DIR_NAME"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/postflight-sapience-notes.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$ISSUE_RECORD_SCRIPT" "$scratch/.claude/scripts/issue-record.sh"
  cp "$COMMON_SH" "$scratch/.claude/scripts/lib/common.sh"
  cp "$TASK_LOOKUP_LIB_CANDIDATE" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  [ -f "$CENTRAL_LOG_LIB_CANDIDATE" ] && cp "$CENTRAL_LOG_LIB_CANDIDATE" "$scratch/.claude/scripts/lib/central-log-lib.sh"
  if [ "$with_spool_lib" = "--with-spool-lib" ]; then
    cp "$SPOOL_LIB_SCRIPT" "$scratch/.claude/scripts/lib/sapience-spool-lib.sh"
  fi
  chmod +x "$scratch/.claude/scripts/postflight-sapience-notes.sh" "$scratch/.claude/scripts/issue-record.sh"
  git -C "$scratch" init -q
  git -C "$scratch" config user.email "test@example.com"
  git -C "$scratch" config user.name "test"
  git -C "$scratch" commit -q --allow-empty -m "seed"

  if [ "$with_stub" = "--with-stub" ]; then
    recorder="$scratch/recorder.txt"
    : > "$recorder"
    cat > "$scratch/.claude/scripts/sapience-remember.sh" <<'STUB'
#!/usr/bin/env bash
recorder="${STUB_RECORDER:?STUB_RECORDER must be set}"
{
  for a in "$@"; do
    printf '%s\n' "$a"
  done
  printf '===CALL-END===\n'
} >> "$recorder"

subj=""
prev=""
is_dry_run="false"
for a in "$@"; do
  if [ "$prev" = "--subject" ]; then subj="$a"; fi
  [ "$a" = "--dry-run" ] && is_dry_run="true"
  prev="$a"
done

if [ "${STUB_FAIL_ALL:-false}" = "true" ] || { [ -n "${STUB_FAIL_SUBJECT:-}" ] && [ "$subj" = "$STUB_FAIL_SUBJECT" ]; }; then
  echo "stub: simulated sapience-remember.sh failure for subject '$subj'" >&2
  exit "${STUB_FAIL_SUBJECT_RC:-1}"
fi

if [ "$is_dry_run" = "true" ]; then
  printf 'dry-run-output for %s\n' "$subj"
fi
exit 0
STUB
    chmod +x "$scratch/.claude/scripts/sapience-remember.sh"
  fi

  echo "$scratch"
  [ -n "${recorder:-}" ] && echo "$recorder"
}

# --- mint_notes_json <count> -- echoes a JSON array of <count> objects, each with a freshly
#     minted, non-hardcoded subject/value pair (so an assertion against this output can never
#     pass vacuously on a hardcoded literal). ---
mint_notes_json() {
  local n="$1" i out
  out="[]"
  for ((i = 0; i < n; i++)); do
    out="$(printf '%s' "$out" | jq -c --arg s "mint-subject-$$-${i}-${RANDOM}" --arg v "mint-value-$$-${i}-${RANDOM}" \
      '. + [{"subject": $s, "value": $v}]')"
  done
  printf '%s' "$out"
}

# --- write_return_meta <scratch> <notes_json> -- writes {"sapience_notes": <notes_json>} to the
#     demo task's .return-meta.json. ---
write_return_meta() {
  local scratch="$1" notes_json="$2"
  jq -n --argjson notes "$notes_json" '{sapience_notes: $notes}' \
    > "$scratch/specs/$DEMO_TASK_DIR_NAME/.return-meta.json"
}

# --- run_psn <scratch> [args...] -- invokes postflight-sapience-notes.sh against the demo task
#     directory, forwarding any extra args (e.g. --dry-run) after the required --task-dir/--task
#     pair. ---
run_psn() {
  local scratch="$1"; shift
  bash "$scratch/.claude/scripts/postflight-sapience-notes.sh" \
    --task-dir "$scratch/specs/$DEMO_TASK_DIR_NAME" --task "$DEMO_TASK_NUMBER" "$@"
}

# --- issues_jsonl_classes <scratch> -- echoes one class value per line from the demo task's
#     issues.jsonl, or nothing if the file does not exist / is empty. ---
issues_jsonl_classes() {
  local scratch="$1"
  local f="$scratch/specs/$DEMO_TASK_DIR_NAME/issues.jsonl"
  [ -f "$f" ] || return 0
  jq -r '.class' "$f" 2>/dev/null
}

# =====================================================================================
# Phase 4 (resolve-once pass-through) fixtures and helpers.
# =====================================================================================

PSN_FIXTURE_CID="psn-cid-fixture-1"
PSN_FIXTURE_KEY="psn-key-fixture-1"
PSN_PROJECTS_FIXTURE='{"ok":true,"projects":[{"cid":"psn-cid-fixture-1","key":"psn-key-fixture-1","name":"PSN Fixture Project"}]}'

# --- write_binding <scratch> <cid> -- writes a minimal .sapience/project.json binding at the
#     scratch repo's toplevel. Mirrors test-sapience-remember.sh's own write_binding helper
#     (that script reads the same `.project` field as the binding's cid). ---
write_binding() {
  local scratch="$1" cid="$2"
  mkdir -p "$scratch/.sapience"
  jq -n --arg project "$cid" --arg name "PSN Fixture" --arg repo "$(basename "$scratch")" \
    '{project: $project, name: $name, repo: $repo}' > "$scratch/.sapience/project.json"
}

# --- build_curl_stub <stub_dir> <hit_dir> -- installs a curl stub dispatching on URL substring
#     (GET /v1/people/projects is the only call Phase 4's resolve_project_key_once ever makes),
#     driven by STUB_PROJECTS_BODY. Appends one "projects" line to <hit_dir>/branch_hits per
#     call, so a case can assert an exact GET count via curl_hit_count below. Mirrors
#     test-sapience-remember.sh's own build_curl_stub. Echoes the stub directory. ---
build_curl_stub() {
  local stub_dir="$1" hit_dir="$2"
  mkdir -p "$stub_dir" "$hit_dir"
  cat > "$stub_dir/curl" <<STUB
#!/usr/bin/env bash
url="\${!#}"
case "\$url" in
  *v1/people/projects*)
    echo "projects" >> "$hit_dir/branch_hits"
    printf '%s' "\${STUB_PROJECTS_BODY:-{\\}}"
    ;;
  *)
    echo "test stub: unrecognized URL: \$url" >&2
    exit 7
    ;;
esac
exit 0
STUB
  chmod +x "$stub_dir/curl"
  echo "$stub_dir"
}

# --- curl_hit_count <hit_dir> -- counts "projects" lines recorded by the curl stub above, or 0
#     if the file does not exist. ---
curl_hit_count() {
  local hit_dir="$1" n
  if [ -f "$hit_dir/branch_hits" ]; then
    n="$(grep -c '^projects$' "$hit_dir/branch_hits" 2>/dev/null)" || true
    echo "${n:-0}"
  else
    echo 0
  fi
}

# --- run_psn_stubbed <scratch> <stub_dir> [args...] -- like run_psn, but prepends PATH with
#     <stub_dir> (the curl stub above) and runs with an isolated HOME + a fixture SAPIENCE_TOKEN,
#     mirroring test-sapience-remember.sh's own run_remember_stubbed convention, so this suite
#     never depends on (or risks reading) any real ~/.sapience/config.json on the host running
#     it. ---
run_psn_stubbed() {
  local scratch="$1" stub_dir="$2"; shift 2
  env PATH="$stub_dir:$PATH" HOME="$TOP_WORKDIR" SAPIENCE_TOKEN="test-token-fixture" \
    bash "$scratch/.claude/scripts/postflight-sapience-notes.sh" \
    --task-dir "$scratch/specs/$DEMO_TASK_DIR_NAME" --task "$DEMO_TASK_NUMBER" "$@"
}

# =====================================================================================
# Case 1: N == 0 -> zero stub calls, exactly one knowledge-capture gap row, exit 0.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  write_return_meta "$scratch" "[]"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(1) N=0: exit 0"
  else
    common_test_fail "(1) N=0: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 0 ]; then
    common_test_pass "(1) N=0: zero stub calls"
  else
    common_test_fail "(1) N=0: zero stub calls" "count=$count"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'knowledge-capture gap')" -eq 1 ] && [ "$(printf '%s\n' "$classes" | grep -c .)" -eq 1 ]; then
    common_test_pass "(1) N=0: exactly one knowledge-capture gap row"
  else
    common_test_fail "(1) N=0: exactly one knowledge-capture gap row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 2: N == 1 -> exactly 1 stub call with the fixture's own minted subject/value, no gap row.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 1)"
  write_return_meta "$scratch" "$notes"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"
  val="$(printf '%s' "$notes" | jq -r '.[0].value')"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"
  rec_content="$(cat "$recorder" 2>/dev/null)"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(2) N=1: exit 0"
  else
    common_test_fail "(2) N=1: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 1 ]; then
    common_test_pass "(2) N=1: exactly 1 stub call"
  else
    common_test_fail "(2) N=1: exactly 1 stub call" "count=$count"
  fi
  if printf '%s' "$rec_content" | grep -qF "$subj" && printf '%s' "$rec_content" | grep -qF "$val"; then
    common_test_pass "(2) N=1: stub call carries the minted subject/value"
  else
    common_test_fail "(2) N=1: stub call carries the minted subject/value" "subj=$subj val=$val rec=$rec_content"
  fi
  if [ -z "$classes" ]; then
    common_test_pass "(2) N=1: no gap row"
  else
    common_test_fail "(2) N=1: no gap row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 3: N == 8 -> exactly 8 stub calls with the fixture's own minted subjects/values, no gap
# row.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 8)"
  write_return_meta "$scratch" "$notes"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"
  rec_content="$(cat "$recorder" 2>/dev/null)"
  all_present="true"
  for ((j = 0; j < 8; j++)); do
    subj="$(printf '%s' "$notes" | jq -r ".[$j].subject")"
    val="$(printf '%s' "$notes" | jq -r ".[$j].value")"
    if ! printf '%s' "$rec_content" | grep -qF "$subj" || ! printf '%s' "$rec_content" | grep -qF "$val"; then
      all_present="false"
    fi
  done

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(3) N=8: exit 0"
  else
    common_test_fail "(3) N=8: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 8 ]; then
    common_test_pass "(3) N=8: exactly 8 stub calls"
  else
    common_test_fail "(3) N=8: exactly 8 stub calls" "count=$count"
  fi
  if [ "$all_present" = "true" ]; then
    common_test_pass "(3) N=8: all 8 minted subject/value pairs present"
  else
    common_test_fail "(3) N=8: all 8 minted subject/value pairs present" "notes=$notes"
  fi
  if [ -z "$classes" ]; then
    common_test_pass "(3) N=8: no gap row"
  else
    common_test_fail "(3) N=8: no gap row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 4: N == 12 -> exactly 8 stub calls (ceiling), exactly one "tooling bug or gap" row.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 12)"
  write_return_meta "$scratch" "$notes"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(4) N=12: exit 0"
  else
    common_test_fail "(4) N=12: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 8 ]; then
    common_test_pass "(4) N=12: exactly 8 stub calls (ceiling honored)"
  else
    common_test_fail "(4) N=12: exactly 8 stub calls (ceiling honored)" "count=$count"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'tooling bug or gap')" -eq 1 ] && [ "$(printf '%s\n' "$classes" | grep -c .)" -eq 1 ]; then
    common_test_pass "(4) N=12: exactly one tooling bug or gap row"
  else
    common_test_fail "(4) N=12: exactly one tooling bug or gap row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 5: one stub call fails mid-run within N=4 -> exactly one infrastructure/transport
# unavailable row AND all 4 notes are still attempted (continue-on-failure, not
# abort-on-first-failure).
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 4)"
  write_return_meta "$scratch" "$notes"
  fail_subject="$(printf '%s' "$notes" | jq -r '.[1].subject')"
  out="$(STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$fail_subject" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(5) mid-run failure: exit 0 (degrade is non-fatal)"
  else
    common_test_fail "(5) mid-run failure: exit 0 (degrade is non-fatal)" "got rc=$rc"
  fi
  if [ "$count" -eq 4 ]; then
    common_test_pass "(5) mid-run failure: all 4 notes attempted (continue-on-failure)"
  else
    common_test_fail "(5) mid-run failure: all 4 notes attempted (continue-on-failure)" "count=$count"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'infrastructure/transport unavailable')" -eq 1 ] && [ "$(printf '%s\n' "$classes" | grep -c .)" -eq 1 ]; then
    common_test_pass "(5) mid-run failure: exactly one infrastructure/transport unavailable row"
  else
    common_test_fail "(5) mid-run failure: exactly one infrastructure/transport unavailable row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 6: sibling sapience-remember.sh absent -> exit 0, zero stub calls, zero issue rows. An
# unloaded extension is not a knowledge-capture gap.
# =====================================================================================
{
  read -r scratch < <(build_scratch --no-stub)
  notes="$(mint_notes_json 2)"
  write_return_meta "$scratch" "$notes"
  out="$(run_psn "$scratch" 2>/dev/null)"
  rc=$?
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(6) sibling absent: exit 0"
  else
    common_test_fail "(6) sibling absent: exit 0" "got rc=$rc"
  fi
  if [ -z "$classes" ]; then
    common_test_pass "(6) sibling absent: zero issue rows"
  else
    common_test_fail "(6) sibling absent: zero issue rows" "classes=$classes"
  fi
}

# =====================================================================================
# Case 7: a note whose value contains a double quote and a newline arrives at the stub as one
# intact argument.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  tricky_value='line one with a "quote"
line two after a real newline'
  notes="$(jq -n --arg s "mint-subject-$$-tricky-${RANDOM}" --arg v "$tricky_value" '[{"subject": $s, "value": $v}]')"
  write_return_meta "$scratch" "$notes"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  rec_content="$(cat "$recorder" 2>/dev/null)"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(7) quote+newline value: exit 0"
  else
    common_test_fail "(7) quote+newline value: exit 0" "got rc=$rc"
  fi
  if printf '%s' "$rec_content" | grep -qF "$subj"; then
    common_test_pass "(7) quote+newline value: subject reached the stub"
  else
    common_test_fail "(7) quote+newline value: subject reached the stub" "rec=$rec_content"
  fi
  if printf '%s' "$rec_content" | grep -qF 'line one with a "quote"' \
    && printf '%s' "$rec_content" | grep -qF 'line two after a real newline'; then
    common_test_pass "(7) quote+newline value: both lines of the value reached the stub intact"
  else
    common_test_fail "(7) quote+newline value: both lines of the value reached the stub intact" "rec=$rec_content"
  fi
}

# =====================================================================================
# Case 8: --dry-run propagates --dry-run into every stub invocation.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 3)"
  write_return_meta "$scratch" "$notes"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" --dry-run 2>/dev/null)"
  rc=$?
  dry_run_flag_count="$(grep -cx -- '--dry-run' "$recorder" 2>/dev/null)" || true
  dry_run_flag_count="${dry_run_flag_count:-0}"
  dry_run_output_count="$(printf '%s\n' "$out" | grep -c '^dry-run-output for ')" || true
  dry_run_output_count="${dry_run_output_count:-0}"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(8) --dry-run: exit 0"
  else
    common_test_fail "(8) --dry-run: exit 0" "got rc=$rc"
  fi
  if [ "$dry_run_flag_count" -eq 3 ]; then
    common_test_pass "(8) --dry-run: propagated into all 3 stub invocations"
  else
    common_test_fail "(8) --dry-run: propagated into all 3 stub invocations" "count=$dry_run_flag_count"
  fi
  if [ "$dry_run_output_count" -eq 3 ]; then
    common_test_pass "(8) --dry-run: stub's dry-run output surfaced for all 3 notes"
  else
    common_test_fail "(8) --dry-run: stub's dry-run output surfaced for all 3 notes" "out=$out"
  fi
}

# =====================================================================================
# Case 9: a missing or malformed .return-meta.json is treated as N == 0 (one gap row, exit 0),
# not a crash.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  rm -f "$scratch/specs/$DEMO_TASK_DIR_NAME/.return-meta.json"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(9a) missing .return-meta.json: exit 0"
  else
    common_test_fail "(9a) missing .return-meta.json: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 0 ]; then
    common_test_pass "(9a) missing .return-meta.json: zero stub calls"
  else
    common_test_fail "(9a) missing .return-meta.json: zero stub calls" "count=$count"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'knowledge-capture gap')" -eq 1 ]; then
    common_test_pass "(9a) missing .return-meta.json: exactly one knowledge-capture gap row"
  else
    common_test_fail "(9a) missing .return-meta.json: exactly one knowledge-capture gap row" "classes=$classes"
  fi
}
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  printf '{not valid json' > "$scratch/specs/$DEMO_TASK_DIR_NAME/.return-meta.json"
  out="$(STUB_RECORDER="$recorder" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(9b) malformed .return-meta.json: exit 0"
  else
    common_test_fail "(9b) malformed .return-meta.json: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 0 ]; then
    common_test_pass "(9b) malformed .return-meta.json: zero stub calls"
  else
    common_test_fail "(9b) malformed .return-meta.json: zero stub calls" "count=$count"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'knowledge-capture gap')" -eq 1 ]; then
    common_test_pass "(9b) malformed .return-meta.json: exactly one knowledge-capture gap row"
  else
    common_test_fail "(9b) malformed .return-meta.json: exactly one knowledge-capture gap row" "classes=$classes"
  fi
}

# =====================================================================================
# Case 10 (Phase 4): linked fixture -- a .sapience/project.json binding plus a stubbed
# GET /v1/people/projects yields exactly ONE GET for a multi-note batch, and every note's
# sapience-remember.sh call carries the SAME resolved --project-key.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  write_binding "$scratch" "$PSN_FIXTURE_CID"
  hit_dir="$(mktemp -d -p "$TOP_WORKDIR")"
  stub_dir="$(build_curl_stub "$(mktemp -d -p "$TOP_WORKDIR")" "$hit_dir")"
  notes="$(mint_notes_json 3)"
  write_return_meta "$scratch" "$notes"

  out="$(STUB_RECORDER="$recorder" STUB_PROJECTS_BODY="$PSN_PROJECTS_FIXTURE" \
    run_psn_stubbed "$scratch" "$stub_dir" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"
  get_hits="$(curl_hit_count "$hit_dir")"
  key_flag_count="$(grep -cx -- '--project-key' "$recorder" 2>/dev/null)" || true
  key_flag_count="${key_flag_count:-0}"
  key_value_count="$(grep -cx -- "$PSN_FIXTURE_KEY" "$recorder" 2>/dev/null)" || true
  key_value_count="${key_value_count:-0}"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(10) linked: exit 0"
  else
    common_test_fail "(10) linked: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 3 ]; then
    common_test_pass "(10) linked: exactly 3 stub calls"
  else
    common_test_fail "(10) linked: exactly 3 stub calls" "count=$count"
  fi
  if [ "$get_hits" -eq 1 ]; then
    common_test_pass "(10) linked: exactly one GET /v1/people/projects observed"
  else
    common_test_fail "(10) linked: exactly one GET /v1/people/projects observed" "get_hits=$get_hits"
  fi
  if [ "$key_flag_count" -eq 3 ] && [ "$key_value_count" -eq 3 ]; then
    common_test_pass "(10) linked: all 3 calls carry the SAME resolved --project-key"
  else
    common_test_fail "(10) linked: all 3 calls carry the SAME resolved --project-key" \
      "key_flag_count=$key_flag_count key_value_count=$key_value_count rec=$(cat "$recorder" 2>/dev/null)"
  fi
  if [ -z "$classes" ]; then
    common_test_pass "(10) linked: no issue rows (resolution succeeded)"
  else
    common_test_fail "(10) linked: no issue rows (resolution succeeded)" "classes=$classes"
  fi
}

# =====================================================================================
# Case 11 (Phase 4): unlinked fixture (no .sapience/project.json) -- zero GETs issued, and
# every sapience-remember.sh call stays byte-identical in shape to pre-Phase-4 behavior (no
# --project-key flag at all).
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  hit_dir="$(mktemp -d -p "$TOP_WORKDIR")"
  stub_dir="$(build_curl_stub "$(mktemp -d -p "$TOP_WORKDIR")" "$hit_dir")"
  notes="$(mint_notes_json 2)"
  write_return_meta "$scratch" "$notes"

  out="$(STUB_RECORDER="$recorder" run_psn_stubbed "$scratch" "$stub_dir" 2>/dev/null)"
  rc=$?
  count="$(stub_call_count "$recorder")"
  classes="$(issues_jsonl_classes "$scratch")"
  get_hits="$(curl_hit_count "$hit_dir")"
  key_flag_count="$(grep -cx -- '--project-key' "$recorder" 2>/dev/null)" || true
  key_flag_count="${key_flag_count:-0}"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(11) unlinked: exit 0"
  else
    common_test_fail "(11) unlinked: exit 0" "got rc=$rc"
  fi
  if [ "$count" -eq 2 ]; then
    common_test_pass "(11) unlinked: exactly 2 stub calls"
  else
    common_test_fail "(11) unlinked: exactly 2 stub calls" "count=$count"
  fi
  if [ "$get_hits" -eq 0 ]; then
    common_test_pass "(11) unlinked: zero GETs issued"
  else
    common_test_fail "(11) unlinked: zero GETs issued" "get_hits=$get_hits"
  fi
  if [ "$key_flag_count" -eq 0 ]; then
    common_test_pass "(11) unlinked: no --project-key flag in any call (byte-identical to today)"
  else
    common_test_fail "(11) unlinked: no --project-key flag in any call (byte-identical to today)" "key_flag_count=$key_flag_count"
  fi
  if [ -z "$classes" ]; then
    common_test_pass "(11) unlinked: no issue rows"
  else
    common_test_fail "(11) unlinked: no issue rows" "classes=$classes"
  fi
}

# =====================================================================================
# Phase 5 (spool/replay) fixtures and helpers.
# =====================================================================================

SPOOL_SUBDIR="specs/.sapience-spool"

# --- spool_notes_file <scratch> -- echoes the scratch's spool notes.jsonl path (may not exist
#     yet). ---
spool_notes_file() {
  printf '%s/%s/notes.jsonl' "$1" "$SPOOL_SUBDIR"
}

# --- spool_entry_count <scratch> -- counts non-empty lines in the scratch's spool notes.jsonl,
#     or 0 if the spool does not exist yet. ---
spool_entry_count() {
  local f n
  f="$(spool_notes_file "$1")"
  if [ -f "$f" ]; then
    n="$(grep -c . "$f" 2>/dev/null)" || true
    echo "${n:-0}"
  else
    echo 0
  fi
}

# --- spool_has_subject <scratch> <subject> -- returns 0 if an entry with that subject exists
#     anywhere in the scratch's spool notes.jsonl (parked or not). ---
spool_has_subject() {
  local f; f="$(spool_notes_file "$1")"
  [ -f "$f" ] || return 1
  jq -e --arg s "$2" 'select(.subject == $s)' "$f" >/dev/null 2>&1
}

# --- spool_entry_field <scratch> <subject> <field> -- echoes the first entry matching
#     <subject>'s raw <field> value (jq -r), or nothing if no such entry/field exists. ---
spool_entry_field() {
  local f; f="$(spool_notes_file "$1")"
  [ -f "$f" ] || return 0
  jq -r --arg s "$2" --arg k "$3" 'select(.subject == $s) | .[$k]' "$f" 2>/dev/null | head -1
}

# --- spool_seed_entry <scratch> <subject> <value> -- TEST-ONLY direct seed: appends a
#     well-formed entry (matching sapience-spool-lib.sh's own schema, including a correctly
#     computed _hash) straight to the scratch's spool notes.jsonl, bypassing any live run_psn
#     call entirely. Used when a case needs several queued entries established WITHOUT any
#     drain happening along the way (a live run_psn call would also drain any already-queued
#     entry, contaminating a "several queued entries" fixture) -- production code never calls
#     this; only spool_append (inside the library) ever appends in production. ---
spool_seed_entry() {
  local scratch="$1" subject="$2" value="$3"
  local dir hash now
  dir="$scratch/$SPOOL_SUBDIR"
  mkdir -p "$dir"
  chmod 0700 "$dir" 2>/dev/null || true
  [ -f "$dir/notes.jsonl" ] || : > "$dir/notes.jsonl"
  [ -f "$dir/.gitignore" ] || printf '*\n' > "$dir/.gitignore"
  [ -f "$dir/.data.lock" ] || : > "$dir/.data.lock"
  [ -f "$dir/.drain.lock" ] || : > "$dir/.drain.lock"
  hash="$(jq -j -n --arg s "$subject" --arg p "finding is" --arg v "$value" \
    '$s + "\u001f" + $p + "\u001f" + $v' | sha256sum | cut -c1-16)"
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  jq -cn --arg subject "$subject" --arg value "$value" --arg hash "$hash" --arg staged "$now" \
    '{subject: $subject, value: $value, predicate: "finding is", ko_type: "insight",
      confidence: 0.8, _hash: $hash, _staged_at: $staged, _attempts: 0, _last_error: "",
      _parked: false, _task: ""}' >> "$dir/notes.jsonl"
}

# --- spool_set_field <scratch> <subject> <field> <json_value> -- TEST-ONLY mutation: rewrites
#     the entry matching <subject> in the scratch's spool notes.jsonl, setting <field> to
#     <json_value> (a jq-parseable JSON literal, e.g. "5" or a double-quoted JSON string). Used
#     to backdate _staged_at / force _attempts for the attempts+age parking case -- production
#     code never does this. ---
spool_set_field() {
  local scratch="$1" subject="$2" field="$3" json_value="$4"
  local f tmp
  f="$(spool_notes_file "$scratch")"
  [ -f "$f" ] || return 1
  tmp="$(mktemp)"
  jq -c --arg s "$subject" --argjson v "$json_value" --arg k "$field" \
    'if .subject == $s then (.[$k] = $v) else . end' "$f" > "$tmp" && mv "$tmp" "$f"
}

# --- build_ingest_curl_stub <stub_dir> <result> -- installs a curl stub for the REAL
#     sapience-remember.sh's own /ingest-kos POST (used only by Case 21, which runs the real
#     writer rather than the recorder stub). <result> is "fail" (exit 7, simulating a transport
#     outage) or "succeed" (prints {"ok":true,"written":1}, exit 0). Echoes the stub directory. ---
build_ingest_curl_stub() {
  local stub_dir="$1" result="$2"
  mkdir -p "$stub_dir"
  cat > "$stub_dir/curl" <<STUB
#!/usr/bin/env bash
url="\${!#}"
case "\$url" in
  *ingest-kos*)
    if [ "$result" = "fail" ]; then
      exit 7
    fi
    printf '%s' '{"ok":true,"written":1}'
    exit 0
    ;;
  *)
    echo "test stub: unrecognized URL: \$url" >&2
    exit 7
    ;;
esac
STUB
  chmod +x "$stub_dir/curl"
  echo "$stub_dir"
}

# --- build_scratch_real_writer -- like build_scratch, but installs the REAL
#     sapience-remember.sh (never the recorder stub) alongside the spool library, for Case 21's
#     true end-to-end check. Echoes the scratch root. ---
build_scratch_real_writer() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/specs/$DEMO_TASK_DIR_NAME"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/postflight-sapience-notes.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$ISSUE_RECORD_SCRIPT" "$scratch/.claude/scripts/issue-record.sh"
  cp "$COMMON_SH" "$scratch/.claude/scripts/lib/common.sh"
  cp "$TASK_LOOKUP_LIB_CANDIDATE" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  [ -f "$CENTRAL_LOG_LIB_CANDIDATE" ] && cp "$CENTRAL_LOG_LIB_CANDIDATE" "$scratch/.claude/scripts/lib/central-log-lib.sh"
  cp "$SPOOL_LIB_SCRIPT" "$scratch/.claude/scripts/lib/sapience-spool-lib.sh"
  cp "$REMEMBER_SCRIPT" "$scratch/.claude/scripts/sapience-remember.sh"
  chmod +x "$scratch/.claude/scripts/postflight-sapience-notes.sh" "$scratch/.claude/scripts/issue-record.sh" \
    "$scratch/.claude/scripts/sapience-remember.sh"
  git -C "$scratch" init -q
  git -C "$scratch" config user.email "test@example.com"
  git -C "$scratch" config user.name "test"
  git -C "$scratch" commit -q --allow-empty -m "seed"
  echo "$scratch"
}

# --- run_psn_real_writer <scratch> <stub_dir> [args...] -- like run_psn_stubbed, but against a
#     build_scratch_real_writer scratch (no STUB_RECORDER needed -- the real writer has no
#     recorder). ---
run_psn_real_writer() {
  local scratch="$1" stub_dir="$2"; shift 2
  env PATH="$stub_dir:$PATH" HOME="$TOP_WORKDIR" SAPIENCE_TOKEN="test-token-fixture" \
    bash "$scratch/.claude/scripts/postflight-sapience-notes.sh" \
    --task-dir "$scratch/specs/$DEMO_TASK_DIR_NAME" --task "$DEMO_TASK_NUMBER" "$@"
}

# =====================================================================================
# Case 12: a failed live note is spooled with the right fields; git status --porcelain never
# mentions the spool (self-ignoring .gitignore).
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 1)"
  write_return_meta "$scratch" "$notes"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"
  val="$(printf '%s' "$notes" | jq -r '.[0].value')"

  out="$(STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subj" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  entry_count="$(spool_entry_count "$scratch")"
  status_hits="$(git -C "$scratch" status --porcelain 2>/dev/null | grep -c 'sapience-spool')" || true
  status_hits="${status_hits:-0}"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(12) spool-on-failure: exit 0"
  else
    common_test_fail "(12) spool-on-failure: exit 0" "got rc=$rc"
  fi
  if [ "$entry_count" -eq 1 ]; then
    common_test_pass "(12) spool-on-failure: exactly one spooled entry"
  else
    common_test_fail "(12) spool-on-failure: exactly one spooled entry" "entry_count=$entry_count"
  fi
  if spool_has_subject "$scratch" "$subj" \
    && [ "$(spool_entry_field "$scratch" "$subj" "value")" = "$val" ] \
    && [ "$(spool_entry_field "$scratch" "$subj" "_attempts")" = "0" ] \
    && [ "$(spool_entry_field "$scratch" "$subj" "_parked")" = "false" ] \
    && [ -n "$(spool_entry_field "$scratch" "$subj" "_hash")" ]; then
    common_test_pass "(12) spool-on-failure: entry carries the right subject/value/_attempts/_parked/_hash"
  else
    common_test_fail "(12) spool-on-failure: entry carries the right subject/value/_attempts/_parked/_hash" \
      "$(cat "$(spool_notes_file "$scratch")" 2>/dev/null)"
  fi
  if [ "$status_hits" -eq 0 ]; then
    common_test_pass "(12) spool-on-failure: git status --porcelain never mentions the spool"
  else
    common_test_fail "(12) spool-on-failure: git status --porcelain never mentions the spool" "status_hits=$status_hits"
  fi
}

# =====================================================================================
# Case 13: a later run -- including one with zero new notes -- replays and removes a spooled
# entry.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 1)"
  write_return_meta "$scratch" "$notes"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"

  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subj" run_psn "$scratch" >/dev/null 2>&1
  pre_count="$(spool_entry_count "$scratch")"

  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "[]"
  out="$(STUB_RECORDER="$recorder2" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  post_count="$(spool_entry_count "$scratch")"
  replay_calls="$(stub_call_count "$recorder2")"

  if [ "$pre_count" -eq 1 ]; then
    common_test_pass "(13) replay: setup spooled exactly one entry"
  else
    common_test_fail "(13) replay: setup spooled exactly one entry" "pre_count=$pre_count"
  fi
  if [ "$rc" -eq 0 ]; then
    common_test_pass "(13) replay: a zero-new-notes run still exits 0"
  else
    common_test_fail "(13) replay: a zero-new-notes run still exits 0" "got rc=$rc"
  fi
  if [ "$replay_calls" -eq 1 ] && grep -qF "$subj" "$recorder2" 2>/dev/null; then
    common_test_pass "(13) replay: the drain replayed the spooled entry"
  else
    common_test_fail "(13) replay: the drain replayed the spooled entry" "replay_calls=$replay_calls"
  fi
  if [ "$post_count" -eq 0 ]; then
    common_test_pass "(13) replay: the entry was removed from the spool after a successful replay"
  else
    common_test_fail "(13) replay: the entry was removed from the spool after a successful replay" "post_count=$post_count"
  fi
}

# =====================================================================================
# Case 14: with several entries queued, a replay failure makes exactly ONE drain call and
# leaves the attempted (oldest) entry queued with _attempts incremented -- the rest untouched.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"

  notes3="$(mint_notes_json 3)"
  subj1="$(printf '%s' "$notes3" | jq -r '.[0].subject')"
  subj2="$(printf '%s' "$notes3" | jq -r '.[1].subject')"
  subj3="$(printf '%s' "$notes3" | jq -r '.[2].subject')"
  # Seeded DIRECTLY (spool_seed_entry), never via a live run_psn call -- a live run would also
  # drain whatever was already queued before appending the new failure, contaminating this
  # "several entries already queued" fixture.
  spool_seed_entry "$scratch" "$subj1" "$(printf '%s' "$notes3" | jq -r '.[0].value')"
  spool_seed_entry "$scratch" "$subj2" "$(printf '%s' "$notes3" | jq -r '.[1].value')"
  spool_seed_entry "$scratch" "$subj3" "$(printf '%s' "$notes3" | jq -r '.[2].value')"
  seeded_count="$(spool_entry_count "$scratch")"

  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "[]"
  out="$(STUB_RECORDER="$recorder2" STUB_FAIL_ALL="true" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  drain_calls="$(stub_call_count "$recorder2")"
  post_count="$(spool_entry_count "$scratch")"
  attempts1="$(spool_entry_field "$scratch" "$subj1" "_attempts")"
  attempts2="$(spool_entry_field "$scratch" "$subj2" "_attempts")"

  if [ "$seeded_count" -eq 3 ]; then
    common_test_pass "(14) halt-on-failure: setup queued exactly 3 entries"
  else
    common_test_fail "(14) halt-on-failure: setup queued exactly 3 entries" "seeded_count=$seeded_count"
  fi
  if [ "$rc" -eq 0 ]; then
    common_test_pass "(14) halt-on-failure: exit 0 (degrade is non-fatal)"
  else
    common_test_fail "(14) halt-on-failure: exit 0 (degrade is non-fatal)" "got rc=$rc"
  fi
  if [ "$drain_calls" -eq 1 ]; then
    common_test_pass "(14) halt-on-failure: exactly one drain call against 3 queued entries"
  else
    common_test_fail "(14) halt-on-failure: exactly one drain call against 3 queued entries" "drain_calls=$drain_calls"
  fi
  if [ "$post_count" -eq 3 ]; then
    common_test_pass "(14) halt-on-failure: all 3 entries remain queued"
  else
    common_test_fail "(14) halt-on-failure: all 3 entries remain queued" "post_count=$post_count"
  fi
  if [ "$attempts1" = "1" ] && [ "$attempts2" = "0" ]; then
    common_test_pass "(14) halt-on-failure: only the FIRST (oldest) entry's _attempts incremented"
  else
    common_test_fail "(14) halt-on-failure: only the FIRST (oldest) entry's _attempts incremented" \
      "attempts1=$attempts1 attempts2=$attempts2"
  fi
}

# =====================================================================================
# Case 15: the same note reaching this script twice posts it exactly once -- both once recovery
# allows a successful drain (15a) and while it is still failing and stays queued (15b).
# =====================================================================================
{
  # 15a: note X fails once (spooled); a second run has X BOTH queued for replay AND present in
  # this run's own live notes -- the drain posts it once and the live-note loop skips the
  # now-replayed hash rather than posting it again.
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesX="$(mint_notes_json 1)"
  subjX="$(printf '%s' "$notesX" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesX"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjX" run_psn "$scratch" >/dev/null 2>&1

  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "$notesX"
  out="$(STUB_RECORDER="$recorder2" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  calls2="$(stub_call_count "$recorder2")"
  post_count="$(spool_entry_count "$scratch")"

  if [ "$rc" -eq 0 ] && [ "$calls2" -eq 1 ] && [ "$post_count" -eq 0 ]; then
    common_test_pass "(15a) post-recovery dedupe: posted exactly once (drain only, live loop skipped)"
  else
    common_test_fail "(15a) post-recovery dedupe: posted exactly once (drain only, live loop skipped)" \
      "rc=$rc calls2=$calls2 post_count=$post_count"
  fi
}
{
  # 15b: note Y fails twice in a row (still queued both times); it is present in BOTH runs'
  # live notes, and the live-note loop must skip it on the second run too (still queued), so
  # the second run's only sapience-remember.sh call is the drain's own retry.
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesY="$(mint_notes_json 1)"
  subjY="$(printf '%s' "$notesY" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesY"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjY" run_psn "$scratch" >/dev/null 2>&1

  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "$notesY"
  out="$(STUB_RECORDER="$recorder2" STUB_FAIL_SUBJECT="$subjY" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  calls2="$(stub_call_count "$recorder2")"
  post_count="$(spool_entry_count "$scratch")"
  attemptsY="$(spool_entry_field "$scratch" "$subjY" "_attempts")"

  if [ "$rc" -eq 0 ] && [ "$calls2" -eq 1 ] && [ "$post_count" -eq 1 ] && [ "$attemptsY" = "1" ]; then
    common_test_pass "(15b) still-queued dedupe: exactly one call (drain retry), live loop skipped"
  else
    common_test_fail "(15b) still-queued dedupe: exactly one call (drain retry), live loop skipped" \
      "rc=$rc calls2=$calls2 post_count=$post_count attemptsY=$attemptsY"
  fi
}

# =====================================================================================
# Case 16: exit 2 (durable verdict) parks immediately and is never auto-replayed (16a); exit 1
# (transport/server-error) only parks once BOTH the attempt count and the age threshold are
# met (16b).
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesZ="$(mint_notes_json 1)"
  subjZ="$(printf '%s' "$notesZ" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesZ"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjZ" STUB_FAIL_SUBJECT_RC="2" run_psn "$scratch" >/dev/null 2>&1
  parked_immediately="$(spool_entry_field "$scratch" "$subjZ" "_parked")"
  attempts_after_park="$(spool_entry_field "$scratch" "$subjZ" "_attempts")"

  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "[]"
  STUB_RECORDER="$recorder2" run_psn "$scratch" >/dev/null 2>&1
  replay_attempt_count="$(stub_call_count "$recorder2")"
  post_count="$(spool_entry_count "$scratch")"

  if [ "$parked_immediately" = "true" ] && [ "$attempts_after_park" = "0" ]; then
    common_test_pass "(16a) exit-2 parks immediately regardless of attempts"
  else
    common_test_fail "(16a) exit-2 parks immediately regardless of attempts" \
      "parked_immediately=$parked_immediately attempts_after_park=$attempts_after_park"
  fi
  if [ "$replay_attempt_count" -eq 0 ] && [ "$post_count" -eq 1 ]; then
    common_test_pass "(16a) a parked entry is never auto-replayed"
  else
    common_test_fail "(16a) a parked entry is never auto-replayed" \
      "replay_attempt_count=$replay_attempt_count post_count=$post_count"
  fi
}
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesW="$(mint_notes_json 1)"
  subjW="$(printf '%s' "$notesW" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesW"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjW" run_psn "$scratch" >/dev/null 2>&1

  # Force attempts to 4, staged_at stays fresh (NOT 24h old) -- the next failure hits attempts=5
  # but age is not yet met, so it must stay unparked.
  spool_set_field "$scratch" "$subjW" "_attempts" "4"
  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  write_return_meta "$scratch" "[]"
  STUB_RECORDER="$recorder2" STUB_FAIL_ALL="true" run_psn "$scratch" >/dev/null 2>&1
  parked_attempts_only="$(spool_entry_field "$scratch" "$subjW" "_parked")"
  attempts_after_5th="$(spool_entry_field "$scratch" "$subjW" "_attempts")"

  # Now backdate staged_at to 25h ago (attempts is already 5 from the run above) and fail once
  # more -- attempts becomes 6, age is now met too, so THIS failure must park it.
  backdated="$(date -u -d '25 hours ago' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-25H +%Y-%m-%dT%H:%M:%SZ)"
  spool_set_field "$scratch" "$subjW" "_staged_at" "\"$backdated\""
  recorder3="$scratch/recorder3.txt"; : > "$recorder3"
  STUB_RECORDER="$recorder3" STUB_FAIL_ALL="true" run_psn "$scratch" >/dev/null 2>&1
  parked_attempts_and_age="$(spool_entry_field "$scratch" "$subjW" "_parked")"

  if [ "$attempts_after_5th" = "5" ] && [ "$parked_attempts_only" = "false" ]; then
    common_test_pass "(16b) attempts alone (no age) does not park"
  else
    common_test_fail "(16b) attempts alone (no age) does not park" \
      "attempts_after_5th=$attempts_after_5th parked_attempts_only=$parked_attempts_only"
  fi
  if [ "$parked_attempts_and_age" = "true" ]; then
    common_test_pass "(16b) attempts >= 5 AND staged 24h+ ago parks on the next failure"
  else
    common_test_fail "(16b) attempts >= 5 AND staged 24h+ ago parks on the next failure" \
      "parked_attempts_and_age=$parked_attempts_and_age"
  fi
}

# =====================================================================================
# Case 17: --dry-run never mutates the spool -- not a drained replay, not a failed live note's
# append, byte-identical before and after.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesQ="$(mint_notes_json 1)"
  subjQ="$(printf '%s' "$notesQ" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesQ"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjQ" run_psn "$scratch" >/dev/null 2>&1
  before="$(cat "$(spool_notes_file "$scratch")" 2>/dev/null)"

  notesR="$(mint_notes_json 1)"
  subjR="$(printf '%s' "$notesR" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesR"
  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  out="$(STUB_RECORDER="$recorder2" STUB_FAIL_SUBJECT="$subjR" run_psn "$scratch" --dry-run 2>/dev/null)"
  rc=$?
  after="$(cat "$(spool_notes_file "$scratch")" 2>/dev/null)"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(17) --dry-run: exit 0"
  else
    common_test_fail "(17) --dry-run: exit 0" "got rc=$rc"
  fi
  if [ "$before" = "$after" ]; then
    common_test_pass "(17) --dry-run: spool left byte-identical"
  else
    common_test_fail "(17) --dry-run: spool left byte-identical" "before=[$before] after=[$after]"
  fi
}

# =====================================================================================
# Case 18: a held .drain.lock skips the drain entirely for this run, but a NEW live note's own
# append (a different lock) still succeeds.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesA="$(mint_notes_json 1)"
  subjA="$(printf '%s' "$notesA" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesA"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjA" run_psn "$scratch" >/dev/null 2>&1
  attemptsA_before="$(spool_entry_field "$scratch" "$subjA" "_attempts")"

  lock_file="$scratch/$SPOOL_SUBDIR/.drain.lock"
  exec 9>"$lock_file"
  flock -n -x 9

  notesB="$(mint_notes_json 1)"
  subjB="$(printf '%s' "$notesB" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesB"
  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  out="$(STUB_RECORDER="$recorder2" STUB_FAIL_SUBJECT="$subjB" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  calls2="$(stub_call_count "$recorder2")"

  exec 9>&-

  attemptsA_after="$(spool_entry_field "$scratch" "$subjA" "_attempts")"
  post_count="$(spool_entry_count "$scratch")"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(18) held drain lock: exit 0"
  else
    common_test_fail "(18) held drain lock: exit 0" "got rc=$rc"
  fi
  if [ "$calls2" -eq 1 ]; then
    common_test_pass "(18) held drain lock: drain skipped (only the new live note's own call happens)"
  else
    common_test_fail "(18) held drain lock: drain skipped (only the new live note's own call happens)" "calls2=$calls2"
  fi
  if [ "$attemptsA_before" = "$attemptsA_after" ]; then
    common_test_pass "(18) held drain lock: the queued entry is untouched"
  else
    common_test_fail "(18) held drain lock: the queued entry is untouched" \
      "before=$attemptsA_before after=$attemptsA_after"
  fi
  if [ "$post_count" -eq 2 ]; then
    common_test_pass "(18) held drain lock: the new failure is still appended to the spool"
  else
    common_test_fail "(18) held drain lock: the new failure is still appended to the spool" "post_count=$post_count"
  fi
}

# =====================================================================================
# Case 19: a project binding present but an unresolved key defers (skips) the drain for this
# run -- a queued note can wait, but a write through /ingest-kos is permanent.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notesA="$(mint_notes_json 1)"
  subjA="$(printf '%s' "$notesA" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notesA"
  STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subjA" run_psn "$scratch" >/dev/null 2>&1
  pre_count="$(spool_entry_count "$scratch")"

  write_binding "$scratch" "$PSN_FIXTURE_CID"
  hit_dir="$(mktemp -d -p "$TOP_WORKDIR")"
  stub_dir="$(build_curl_stub "$(mktemp -d -p "$TOP_WORKDIR")" "$hit_dir")"
  write_return_meta "$scratch" "[]"
  recorder2="$scratch/recorder2.txt"; : > "$recorder2"
  out="$(STUB_RECORDER="$recorder2" STUB_PROJECTS_BODY='{"ok":true,"projects":[]}' \
    run_psn_stubbed "$scratch" "$stub_dir" 2>/dev/null)"
  rc=$?
  calls2="$(stub_call_count "$recorder2")"
  post_count="$(spool_entry_count "$scratch")"
  get_hits="$(curl_hit_count "$hit_dir")"
  classes="$(issues_jsonl_classes "$scratch")"

  if [ "$pre_count" -eq 1 ]; then
    common_test_pass "(19) unresolved key: setup queued exactly one entry"
  else
    common_test_fail "(19) unresolved key: setup queued exactly one entry" "pre_count=$pre_count"
  fi
  if [ "$rc" -eq 0 ]; then
    common_test_pass "(19) unresolved key: exit 0 (degrade, never a refusal)"
  else
    common_test_fail "(19) unresolved key: exit 0 (degrade, never a refusal)" "got rc=$rc"
  fi
  if [ "$get_hits" -eq 1 ]; then
    common_test_pass "(19) unresolved key: exactly one GET attempted"
  else
    common_test_fail "(19) unresolved key: exactly one GET attempted" "get_hits=$get_hits"
  fi
  if [ "$calls2" -eq 0 ] && [ "$post_count" -eq 1 ]; then
    common_test_pass "(19) unresolved key: the drain is skipped; the queued entry is untouched"
  else
    common_test_fail "(19) unresolved key: the drain is skipped; the queued entry is untouched" \
      "calls2=$calls2 post_count=$post_count"
  fi
  if printf '%s\n' "$classes" | grep -qx 'infrastructure/transport unavailable'; then
    common_test_pass "(19) unresolved key: an infrastructure/transport unavailable row is recorded"
  else
    common_test_fail "(19) unresolved key: an infrastructure/transport unavailable row is recorded" "classes=$classes"
  fi
}

# =====================================================================================
# Case 20: lib/sapience-spool-lib.sh absent (a partial deploy) -- byte-identical to before the
# spool existed: a failed note is reported and dropped, no spool directory is ever created.
# =====================================================================================
{
  mapfile -t _bs < <(build_scratch --with-stub --no-spool-lib)
  scratch="${_bs[0]}"
  recorder="${_bs[1]}"
  notes="$(mint_notes_json 1)"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notes"
  out="$(STUB_RECORDER="$recorder" STUB_FAIL_SUBJECT="$subj" run_psn "$scratch" 2>/dev/null)"
  rc=$?
  classes="$(issues_jsonl_classes "$scratch")"
  what_happened="$(jq -r '.what_happened' "$scratch/specs/$DEMO_TASK_DIR_NAME/issues.jsonl" 2>/dev/null | tail -1)"

  if [ "$rc" -eq 0 ]; then
    common_test_pass "(20) library absent: exit 0"
  else
    common_test_fail "(20) library absent: exit 0" "got rc=$rc"
  fi
  if [ ! -d "$scratch/$SPOOL_SUBDIR" ]; then
    common_test_pass "(20) library absent: no spool directory is ever created"
  else
    common_test_fail "(20) library absent: no spool directory is ever created" "dir exists"
  fi
  if [ "$(printf '%s\n' "$classes" | grep -cx 'infrastructure/transport unavailable')" -eq 1 ] \
    && [ "$(printf '%s\n' "$classes" | grep -c .)" -eq 1 ]; then
    common_test_pass "(20) library absent: exactly one infrastructure/transport unavailable row (today's shape)"
  else
    common_test_fail "(20) library absent: exactly one infrastructure/transport unavailable row (today's shape)" "classes=$classes"
  fi
  case "$what_happened" in
    *spooled*|*parked*)
      common_test_fail "(20) library absent: issue text has no spool/park language" "what_happened=$what_happened" ;;
    *)
      common_test_pass "(20) library absent: issue text has no spool/park language" ;;
  esac
}

# =====================================================================================
# Case 21: true end-to-end with the REAL sapience-remember.sh (never the recorder stub) -- a
# failing curl stub spools the note, a succeeding one drains it.
# =====================================================================================
{
  scratch="$(build_scratch_real_writer)"
  notes="$(mint_notes_json 1)"
  subj="$(printf '%s' "$notes" | jq -r '.[0].subject')"
  write_return_meta "$scratch" "$notes"

  fail_stub="$(build_ingest_curl_stub "$(mktemp -d -p "$TOP_WORKDIR")" "fail")"
  out1="$(run_psn_real_writer "$scratch" "$fail_stub" 2>/dev/null)"
  rc1=$?
  mid_count="$(spool_entry_count "$scratch")"
  mid_has_subject="false"
  spool_has_subject "$scratch" "$subj" && mid_has_subject="true"

  write_return_meta "$scratch" "[]"
  succeed_stub="$(build_ingest_curl_stub "$(mktemp -d -p "$TOP_WORKDIR")" "succeed")"
  out2="$(run_psn_real_writer "$scratch" "$succeed_stub" 2>/dev/null)"
  rc2=$?
  post_count="$(spool_entry_count "$scratch")"

  if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ]; then
    common_test_pass "(21) real writer end-to-end: both runs exit 0"
  else
    common_test_fail "(21) real writer end-to-end: both runs exit 0" "rc1=$rc1 rc2=$rc2"
  fi
  if [ "$mid_count" -eq 1 ] && [ "$mid_has_subject" = "true" ]; then
    common_test_pass "(21) real writer end-to-end: a failing /ingest-kos spools the note"
  else
    common_test_fail "(21) real writer end-to-end: a failing /ingest-kos spools the note" "mid_count=$mid_count"
  fi
  if [ "$post_count" -eq 0 ]; then
    common_test_pass "(21) real writer end-to-end: a succeeding /ingest-kos drains it"
  else
    common_test_fail "(21) real writer end-to-end: a succeeding /ingest-kos drains it" "post_count=$post_count"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
