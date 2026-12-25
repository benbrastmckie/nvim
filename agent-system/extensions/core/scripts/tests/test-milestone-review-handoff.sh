#!/usr/bin/env bash
# test-milestone-review-handoff.sh - Fixture-driven regression suite for
# milestone-review-handoff.sh: asserts the fires-once-on-transition behaviour, the per-task
# listing read from landing proofs (and its fallback for a task with no proof), the shared-paths
# flag, integration-branch resolution, the review field writes, the untouched progress.status,
# the literal-command output, and the absence of every push-shaped call.
#
# Follows the deployed-shape sandbox convention: deploy-root-guard.sh's default structural check
# requires the script's own directory to end in /.claude or /.opencode, so fixtures copy the
# script under test into a tree shaped that way.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
HANDOFF="$SCRIPT_DIR/../milestone-review-handoff.sh"
TASKLOCK="$SCRIPT_DIR/../task-lock.sh"
STATEWRITE="$SCRIPT_DIR/../state-write.sh"
GUARD="$SCRIPT_DIR/../deploy-root-guard.sh"

PASSED=0
FAILED=0

if [ ! -f "$HANDOFF" ]; then
  echo "ERROR: expected milestone-review-handoff.sh at $HANDOFF" >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

SESSION_ID="sess_test_milestone_review_handoff"
BRANCH="trunk"

# task-ref-ok:begin category 6-adjacent: the "931"/"932" fixture numbers and the numbered commit
# subjects from here to the matching end marker are synthetic fixture data. The script under
# test reads the literal commit-subject convention, so the fixtures must carry concrete digits.

# install_scripts <repo> -- the deployed-shape copies the script under test needs.
install_scripts() {
  local d="$1"
  mkdir -p "$d/specs" "$d/.claude/scripts/lib"
  cp -r "$SCRIPT_DIR/../lib/." "$d/.claude/scripts/lib/"
  cp "$TASKLOCK" "$d/.claude/scripts/task-lock.sh"
  cp "$GUARD" "$d/.claude/scripts/deploy-root-guard.sh"
  cp "$STATEWRITE" "$d/.claude/scripts/state-write.sh"
  cp "$HANDOFF" "$d/.claude/scripts/milestone-review-handoff.sh"
  chmod +x "$d"/.claude/scripts/*.sh
}

# make_fixture_repo <done:yes|no> [shared_paths_json] [primary_goals_json] [extra_milestones_json]
# -- a sandbox on $BRANCH with one milestone "M1" holding one batch of two tasks. The first task
# has two attributed commits, a completion commit and a landing proof in a batch record; the
# second has one attributed commit, a completion commit, a created time and no proof. "yes" marks
# both completed (b_done == b); "no" leaves the first implementing. The first task's end commit is
# its second phase commit.
#
# primary_goals_json, when given, is spliced in as the state's `primary_goals` array;
# extra_milestones_json, when given, is appended to `roadmap_milestones` after M1. Together they
# let a case pin a goal shape without a second fixture builder.
make_fixture_repo() {
  local done="$1" shared="${2:-[]}" goals="${3:-}" extra_ms="${4:-}"
  local d status_val c1 c2
  d="$(mktemp -d -p "$WORKDIR")"
  git -C "$d" init -q -b "$BRANCH"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"

  if [ "$done" = "yes" ]; then
    status_val="completed"
  else
    status_val="implementing"
  fi

  cat > "$d/specs/state.json" << EOF
{
  "version": "1.0",
  "next_project_number": 933,
  "active_projects": [
    {"project_number": 931, "project_name": "fixture", "title": "Fixture task", "status": "${status_val}", "task_type": "meta", "created": "2020-01-01T00:00:00Z", "file_scope": []},
    {"project_number": 932, "project_name": "second", "title": "Second fixture task", "status": "completed", "task_type": "meta", "created": "2020-01-01T00:00:00Z", "file_scope": []}
  ],
  "roadmap_milestones": [
    {"id": "M1", "title": "Fixture milestone", "progress": {"status": "active"}, "review": {"state": "none"}, "batches": [{"task_ids": [931, 932], "description": "fixture batch"}]}
  ]
}
EOF
  if [ -n "$goals" ]; then
    jq --argjson g "$goals" '.primary_goals = $g' "$d/specs/state.json" > "$d/specs/state.json.new" \
      && mv "$d/specs/state.json.new" "$d/specs/state.json"
  fi
  if [ -n "$extra_ms" ]; then
    jq --argjson m "$extra_ms" '.roadmap_milestones += $m' "$d/specs/state.json" > "$d/specs/state.json.new" \
      && mv "$d/specs/state.json.new" "$d/specs/state.json"
  fi
  printf '.claude/\n' > "$d/.gitignore"
  echo "seed" > "$d/README.md"
  git -C "$d" add .gitignore README.md specs/state.json >/dev/null 2>&1
  git -C "$d" commit -q -m "seed" >/dev/null 2>&1
  echo a1 > "$d/a.txt"; git -C "$d" add a.txt; git -C "$d" commit -q -m "task 931 phase 1: a"
  c1="$(git -C "$d" rev-parse HEAD)"
  echo b1 > "$d/b.txt"; git -C "$d" add b.txt; git -C "$d" commit -q -m "task 932 phase 1: b"
  echo a2 > "$d/a.txt"; git -C "$d" add a.txt; git -C "$d" commit -q -m "task 931 phase 2: a again"
  c2="$(git -C "$d" rev-parse HEAD)"
  git -C "$d" commit -q --allow-empty -m "task 931: complete implementation"
  git -C "$d" commit -q --allow-empty -m "task 932: complete implementation"

  mkdir -p "$d/specs/.orchestration/batch"
  jq -n --arg b "$BRANCH" --arg c1 "$c1" --arg c2 "$c2" --argjson shared "$shared" \
    '{schema: 1, session_id: "sess_batch", task_numbers: [931], admitted_at: "2026-01-01T00:00:00Z",
      integration_branch: $b, integration_branch_declared: false,
      landing_proofs: [{task_number: 931, session_id: "sess_batch", integration_branch: $b,
        commits: [$c1, $c2], end_commit: $c2, tip_at_verification: $c2, paths: ["a.txt"],
        shared_paths: $shared, phases: [{phase: "1", name: "Only phase"}],
        source_store_commits: []}]}' \
    > "$d/specs/.orchestration/batch/sess_batch.json"
  echo "$d"
}

LAST_OUTPUT=""
LAST_CODE=0
run_handoff() {
  local repo="$1"
  shift
  LAST_OUTPUT="$(cd "$repo" && bash .claude/scripts/milestone-review-handoff.sh --session "$SESSION_ID" "$@" 2>&1)"
  LAST_CODE=$?
}
review_of() { jq -c '.roadmap_milestones[0].review' "$1/specs/state.json"; }
summary_of() { cat "$1/specs/milestones/M1-review-handoff.md" 2>/dev/null; }
goal_review_of() { jq -c --arg g "$2" '.primary_goals[] | select(type == "object" and .id == $g) | .review // {}' "$1/specs/state.json"; }
goal_summary_of() { cat "$1/specs/goals/$2-review-handoff.md" 2>/dev/null; }

# =====================================================================
# Case 1: fires-once-on-transition -- a fully-done milestone transitions none -> prepared
# exactly once, with no review.ref written; a second invocation is a no-op.
# =====================================================================
fire_repo="$(make_fixture_repo "yes")"
fire_end="$(git -C "$fire_repo" log -1 --format=%H --grep='^task 931 phase 2')"
refs_before="$(git -C "$fire_repo" for-each-ref)"
run_handoff "$fire_repo"
first_code="$LAST_CODE"
first_output="$LAST_OUTPUT"
first_review="$(review_of "$fire_repo")"
first_summary="$(summary_of "$fire_repo")"
refs_after="$(git -C "$fire_repo" for-each-ref)"
echo "more" >> "$fire_repo/README.md"
git -C "$fire_repo" add README.md >/dev/null 2>&1
git -C "$fire_repo" commit -q -m "unrelated" >/dev/null 2>&1
run_handoff "$fire_repo"
second_code="$LAST_CODE"
second_review="$(review_of "$fire_repo")"
progress_status_after="$(jq -r '.roadmap_milestones[0].progress.status' "$fire_repo/specs/state.json")"
rm -rf "$fire_repo"
if [ "$first_code" -eq 0 ] && [ "$(echo "$first_review" | jq -r '.state')" = "prepared" ] \
   && [ "$(echo "$first_review" | jq -r '.ref // "absent"')" = "absent" ]; then
  common_test_pass "fires-once (1st call): review.state transitions none -> prepared, with no review.ref written"
else
  common_test_fail "fires-once (1st call): expected review.state=prepared with no review.ref -- got code=$first_code review=$first_review output=$first_output"
fi
if [ "$second_code" -eq 0 ] && [ "$second_review" = "$first_review" ]; then
  common_test_pass "fires-once (2nd call): a second invocation leaves the already-prepared review untouched (no re-fire)"
else
  common_test_fail "fires-once (2nd call): expected the review to remain unchanged -- got code=$second_code review=$second_review"
fi
if [ "$refs_before" = "$refs_after" ]; then
  common_test_pass "no ref is created, moved or deleted by the handoff"
else
  common_test_fail "the handoff changed the repository's refs: before=[$refs_before] after=[$refs_after]"
fi
if [ "$progress_status_after" = "active" ]; then
  common_test_pass "progress.status: left untouched by the handoff (stays 'active')"
else
  common_test_fail "progress.status: expected 'active' (untouched), got '$progress_status_after'"
fi

# =====================================================================
# Case 2: the per-task listing -- a task with a landing proof is listed from the proof; a task
# with no proof is attributed by commit subject, bounded by its created time.
# =====================================================================
if grep -qF -- "- task 931: complete implementation -- 2 attributed commit(s), end commit \`${fire_end}\`" <<< "$first_summary"; then
  common_test_pass "listing: a task with a landing proof shows its completion subject, commit count and end commit"
else
  common_test_fail "listing: expected the proof-backed line for the first task -- got: $first_summary"
fi
if grep -q -- "- task 932: complete implementation -- 2 attributed commit(s), last commit .* (no landing proof; attributed by commit subject since 2020-01-01T00:00:00Z)" <<< "$first_summary"; then
  common_test_pass "listing: a task with no proof is attributed by commit subject, with the created bound named"
else
  common_test_fail "listing: expected the no-proof fallback line for the second task -- got: $first_summary"
fi
if grep -q "It is not one commit per task" <<< "$first_summary" \
   && ! grep -q "SHARED PATHS" <<< "$first_summary"; then
  common_test_pass "listing: the summary states the review unit and flags no shared paths when there are none"
else
  common_test_fail "listing: expected the review-unit statement and no shared-paths flag -- got: $first_summary"
fi

# =====================================================================
# done_ids: the SAME fully-done milestone, but with both members already pruned by
# state-write.sh's own locked transform (task_ids empty, done_ids carries both) -- DERIVE_JQ's
# task_ids-union-done_ids fix must still resolve a branch and list every task, exactly as the
# unpruned fixture above does.
# =====================================================================
pruned_repo="$(make_fixture_repo "yes")"
# The two trailing "complete implementation" empty commits (see make_fixture_repo) land AFTER
# the fixture's own commit "c2" -- HEAD~2 names it without a commit-message grep, which would
# otherwise have to spell out the fixture's own synthetic task numbers as literal digits.
pruned_end="$(git -C "$pruned_repo" rev-parse HEAD~2)"
fixture_t1=931 fixture_t2=932
jq --argjson t1 "$fixture_t1" --argjson t2 "$fixture_t2" \
  '.roadmap_milestones[0].batches[0].task_ids = [] | .roadmap_milestones[0].batches[0].done_ids = [$t1, $t2]' \
  "$pruned_repo/specs/state.json" > "$pruned_repo/specs/state.json.new" \
  && mv "$pruned_repo/specs/state.json.new" "$pruned_repo/specs/state.json"
run_handoff "$pruned_repo"
pruned_code="$LAST_CODE"
pruned_review="$(review_of "$pruned_repo")"
pruned_summary="$(summary_of "$pruned_repo")"
rm -rf "$pruned_repo"
if [ "$pruned_code" -eq 0 ] && [ "$(echo "$pruned_review" | jq -r '.state')" = "prepared" ]; then
  common_test_pass "done_ids: a wholly-pruned milestone (task_ids empty, done_ids carries both members) still transitions none -> prepared"
else
  common_test_fail "done_ids: expected review.state=prepared -- got code=$pruned_code review=$pruned_review"
fi
if grep -qF -- "- task ${fixture_t1}: complete implementation -- 2 attributed commit(s), end commit \`${pruned_end}\`" <<< "$pruned_summary" \
   && grep -q -- "- task ${fixture_t2}: complete implementation -- 2 attributed commit(s), last commit .* (no landing proof; attributed by commit subject since 2020-01-01T00:00:00Z)" <<< "$pruned_summary"; then
  common_test_pass "done_ids: both done_ids members are still listed in the handoff summary, branch still resolved"
else
  common_test_fail "done_ids: expected both tasks listed despite being in done_ids -- got: $pruned_summary"
fi

# =====================================================================
# Case 3: single output contract -- every finished milestone prints exactly one actionable
# line, `/slice`, with no REFUSED: line, no /please line, and no /merge line anywhere in the
# output.
# =====================================================================
if grep -qE '^  */slice$' <<< "$first_output" \
   && ! grep -qE '^REFUSED:' <<< "$first_output" \
   && ! grep -q '/please' <<< "$first_output" \
   && ! grep -qE "^  ?/merge( |$)" <<< "$first_output"; then
  common_test_pass "single output contract: the one-line /slice recommendation, no REFUSED:, no /please, no /merge"
else
  common_test_fail "single output contract: expected an output line of /slice with no REFUSED:/\`/please\`/\`/merge\` text -- got: $first_output"
fi

# =====================================================================
# Case 4: a task whose proof has shared paths is flagged, in the summary and on output.
# =====================================================================
shared_repo="$(make_fixture_repo "yes" '["a.txt"]')"
run_handoff "$shared_repo"
shared_summary="$(summary_of "$shared_repo")"
shared_output="$LAST_OUTPUT"
rm -rf "$shared_repo"
if grep -q "SHARED PATHS: a.txt" <<< "$shared_summary" \
   && grep -q "Task(s) 931 share one or more files with another writer" <<< "$shared_summary" \
   && grep -q "NOTE: task(s) 931 share files with another writer" <<< "$shared_output"; then
  common_test_pass "shared paths: the task is flagged in its line, in the review-unit section and on output"
else
  common_test_fail "shared paths: expected the flag in three places -- summary: $shared_summary output: $shared_output"
fi

# =====================================================================
# Case 5: a task with neither a proof nor a created time is listed as unattributed.
# =====================================================================
bare_repo="$(make_fixture_repo "yes")"
jq '(.active_projects[] | select(.project_number == 932)) |= del(.created)' \
  "$bare_repo/specs/state.json" > "$bare_repo/specs/state.json.new" \
  && mv "$bare_repo/specs/state.json.new" "$bare_repo/specs/state.json"
run_handoff "$bare_repo"
bare_summary="$(summary_of "$bare_repo")"
rm -rf "$bare_repo"
if grep -q -- "- task 932: complete implementation -- unattributed: no landing proof, and no created time to bound attribution by" <<< "$bare_summary"; then
  common_test_pass "no proof and no created time: the task is listed as unattributed, never matched without a bound"
else
  common_test_fail "no proof and no created time: expected the unattributed line -- got: $bare_summary"
fi

# =====================================================================
# Case 6: integration-branch resolution -- the batch record's branch wins over the checked-out
# branch; with no record the declared branch is used; with nothing to resolve from, a named
# warning fires and nothing is prepared.
# =====================================================================
record_repo="$(make_fixture_repo "yes")"
git -C "$record_repo" switch -q -c elsewhere
run_handoff "$record_repo"
record_state="$(review_of "$record_repo" | jq -r '.state')"
record_summary="$(summary_of "$record_repo")"
rm -rf "$record_repo"
if [ "$record_state" = "prepared" ] && grep -q "review of \`${BRANCH}\`" <<< "$record_summary"; then
  common_test_pass "branch resolution: the batch record's integration branch wins over the checked-out branch"
else
  common_test_fail "branch resolution: expected review.state=prepared and the summary naming ${BRANCH} -- got state='$record_state' summary=$record_summary"
fi

declared_repo="$(make_fixture_repo "yes")"
rm -rf "$declared_repo/specs/.orchestration"
echo "{\"version\":\"1.0.0\",\"extensions\":{},\"integration_branch\":\"${BRANCH}\"}" > "$declared_repo/.claude-extensions.json"
git -C "$declared_repo" switch -q -c elsewhere
run_handoff "$declared_repo"
declared_state="$(review_of "$declared_repo" | jq -r '.state')"
declared_summary="$(summary_of "$declared_repo")"
rm -rf "$declared_repo"
if [ "$declared_state" = "prepared" ] && grep -q "review of \`${BRANCH}\`" <<< "$declared_summary"; then
  common_test_pass "branch resolution: with no batch record, the declared integration_branch is used"
else
  common_test_fail "branch resolution: expected review.state=prepared and the summary naming ${BRANCH} -- got state='$declared_state' summary=$declared_summary"
fi

detached_repo="$(make_fixture_repo "yes")"
rm -rf "$detached_repo/specs/.orchestration"
git -C "$detached_repo" checkout -q --detach
run_handoff "$detached_repo"
detached_code="$LAST_CODE"
detached_state="$(review_of "$detached_repo" | jq -r '.state')"
rm -rf "$detached_repo"
if [ "$detached_code" -eq 0 ] && [ "$detached_state" = "none" ] \
   && grep -q "WARNING:.*integration branch cannot be resolved" <<< "$LAST_OUTPUT"; then
  common_test_pass "branch resolution: a detached HEAD with no record and no declaration warns and prepares nothing"
else
  common_test_fail "branch resolution: expected code=0, review.state=none and a named warning -- got code=$detached_code state=$detached_state output=$LAST_OUTPUT"
fi

# =====================================================================
# Case 7: --dry-run writes no review fields.
# =====================================================================
dry_repo="$(make_fixture_repo "yes")"
run_handoff "$dry_repo" --dry-run
dry_state="$(review_of "$dry_repo" | jq -r '.state')"
rm -rf "$dry_repo"
if [ "$dry_state" = "none" ] && grep -q "\[dry-run\] would write review.state=prepared for milestone" <<< "$LAST_OUTPUT"; then
  common_test_pass "--dry-run: reports the write it would make and leaves review.state none"
else
  common_test_fail "--dry-run: expected review.state=none and a would-write line -- got state=$dry_state output=$LAST_OUTPUT"
fi
if grep -qE '^PREPARED: ' <<< "$LAST_OUTPUT"; then
  common_test_fail "--dry-run: a PREPARED: line must never be emitted under --dry-run -- got: $LAST_OUTPUT"
else
  common_test_pass "--dry-run: no PREPARED: line is emitted"
fi

# =====================================================================
# Case 7b: the STDOUT CONTRACT -- on the real (non-dry-run) path, a prepared milestone emits
# exactly one `PREPARED: specs/milestones/<mid>-review-handoff.md` line naming the file this
# script just wrote, so a caller (orchestrate-conclusion-roadmap.sh) can commit it.
# =====================================================================
prepared_repo="$(make_fixture_repo "yes")"
run_handoff "$prepared_repo"
rm -rf "$prepared_repo"
if grep -qxF "PREPARED: specs/milestones/M1-review-handoff.md" <<< "$LAST_OUTPUT"; then
  common_test_pass "STDOUT CONTRACT: PREPARED: specs/milestones/M1-review-handoff.md is emitted on the real path"
else
  common_test_fail "STDOUT CONTRACT: expected a PREPARED: specs/milestones/M1-review-handoff.md line -- got LAST_OUTPUT=$LAST_OUTPUT"
fi

# =====================================================================
# Case 8: not-yet-done milestone (b_done < b) prepares nothing.
# =====================================================================
notdone_repo="$(make_fixture_repo "no")"
run_handoff "$notdone_repo"
notdone_code="$LAST_CODE"
notdone_review_state="$(review_of "$notdone_repo" | jq -r '.state')"
notdone_summary_exists="no"
[ -e "$notdone_repo/specs/milestones/M1-review-handoff.md" ] && notdone_summary_exists="yes"
rm -rf "$notdone_repo"
if [ "$notdone_code" -eq 0 ] && [ "$notdone_review_state" = "none" ] && [ "$notdone_summary_exists" = "no" ]; then
  common_test_pass "not-yet-done milestone: prepares nothing, review.state stays none"
else
  common_test_fail "not-yet-done milestone: expected code=0, review.state=none, no summary -- got code=$notdone_code state=$notdone_review_state summary=$notdone_summary_exists"
fi
# task-ref-ok:end

# =====================================================================
# Case 9: no roadmap_milestones entries -- a clean no-op.
# =====================================================================
nomilestone_repo="$(mktemp -d -p "$WORKDIR")"
git -C "$nomilestone_repo" init -q -b "$BRANCH"
git -C "$nomilestone_repo" config user.email "test@example.com"
git -C "$nomilestone_repo" config user.name "Test Suite"
install_scripts "$nomilestone_repo"
echo '{"version":"1.0","next_project_number":2,"active_projects":[]}' > "$nomilestone_repo/specs/state.json"
git -C "$nomilestone_repo" add specs/state.json >/dev/null 2>&1
git -C "$nomilestone_repo" commit -q -m seed >/dev/null 2>&1
run_handoff "$nomilestone_repo"
nomilestone_code="$LAST_CODE"
rm -rf "$nomilestone_repo"
if [ "$nomilestone_code" -eq 0 ]; then
  common_test_pass "no roadmap_milestones: clean no-op (exit 0)"
else
  common_test_fail "no roadmap_milestones: expected exit 0, got $nomilestone_code"
fi

# =====================================================================
# Case 10: the script never invokes git push, git-push-granted.sh, gh, glab, or /merge, never
# writes the push-grant store, and never writes a ref.
# =====================================================================
forbidden_hits="$(grep -nE '\bgit[[:space:]]+push\b|git-push-granted\.sh|\bgh[[:space:]]+(pr|api)\b|\bglab[[:space:]]+mr\b' "$HANDOFF" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits" ]; then
  common_test_pass "static check: milestone-review-handoff.sh contains no git push/git-push-granted.sh/gh pr/glab mr invocation"
else
  common_test_fail "static check: found forbidden invocation(s): $forbidden_hits"
fi
ref_write_hits="$(grep -nE '\bgit[[:space:]]+(update-ref|commit-tree|branch|tag|checkout|switch)\b' "$HANDOFF" | grep -v '^[0-9]*:#' || true)"
if [ -z "$ref_write_hits" ]; then
  common_test_pass "static check: milestone-review-handoff.sh contains no ref-writing or branch-switching git call"
else
  common_test_fail "static check: found ref-writing call(s): $ref_write_hits"
fi

# =====================================================================
# Case 11: the handoff contains no occurrence of review-stack-prepare, review.ref, the literal
# /please push command, or the old /merge --stack command -- the task's own VERIFY BY search,
# mechanized.
# =====================================================================
retired_hits="$(grep -nE 'review-stack-prepare|review\.ref|/please push|/merge --stack' "$HANDOFF" || true)"
if [ -z "$retired_hits" ]; then
  common_test_pass "static check: milestone-review-handoff.sh contains no review-stack-prepare, review.ref, /please push, or /merge --stack occurrence"
else
  common_test_fail "static check: found retired string(s): $retired_hits"
fi

# task-ref-ok:begin category 6-adjacent: the "931"/"932" fixture numbers below are the same
# synthetic fixture data the cases above use.

# =====================================================================
# Case 12: goal review-readiness -- a goal whose every member is review-ready prepares exactly
# one specs/goals/<gid>-review-handoff.md, writes its review state prepared with no ref key, and
# emits one PREPARED: line for it.
# =====================================================================
goal_repo="$(make_fixture_repo "yes" '[]' '[{"id":"G1","title":"Fixture goal","aim":"Fixture aim","milestone_ids":["M1"],"review":{"state":"none"}}]')"
run_handoff "$goal_repo"
goal_output="$LAST_OUTPUT"
goal_review="$(goal_review_of "$goal_repo" "G1")"
goal_summary="$(goal_summary_of "$goal_repo" "G1")"
goal_files="$(ls "$goal_repo/specs/goals" 2>/dev/null | tr '\n' ' ')"
rm -rf "$goal_repo"
if [ "$(echo "$goal_review" | jq -r '.state')" = "prepared" ] \
   && [ "$(echo "$goal_review" | jq -r '.ref // "absent"')" = "absent" ] \
   && [ "$goal_files" = "G1-review-handoff.md " ]; then
  common_test_pass "goal: an all-members-review-ready goal prepares exactly one goal handoff and writes its review state prepared with no ref key"
else
  common_test_fail "goal: expected one G1 handoff and review state prepared with no ref -- got review=$goal_review files='$goal_files' output=$goal_output"
fi
if grep -qxF "PREPARED: specs/goals/G1-review-handoff.md" <<< "$goal_output"; then
  common_test_pass "goal: the STDOUT CONTRACT emits PREPARED: specs/goals/G1-review-handoff.md"
else
  common_test_fail "goal: expected a PREPARED: specs/goals/G1-review-handoff.md line -- got: $goal_output"
fi
if grep -q "| M1 | 1/1 batch(es) done | none |" <<< "$goal_summary" \
   && grep -q "coexists with each member" <<< "$goal_summary" \
   && grep -q "resolves this goal directly at goal grain" <<< "$goal_summary"; then
  common_test_pass "goal: the handoff carries the member table, the coexist statement and the /slice goal-grain capability statement"
else
  common_test_fail "goal: expected the member table, coexist statement and goal-grain capability statement -- got: $goal_summary"
fi

# =====================================================================
# Case 13: the vacuity guard -- a goal declaring no milestone_ids prepares nothing.
# =====================================================================
vac_repo="$(make_fixture_repo "yes" '[]' '[{"id":"G4","title":"Vacuous goal","aim":"No members","review":{"state":"none"}}]')"
run_handoff "$vac_repo"
vac_code="$LAST_CODE"
vac_state="$(goal_review_of "$vac_repo" "G4" | jq -r '.state')"
vac_exists="no"
[ -e "$vac_repo/specs/goals/G4-review-handoff.md" ] && vac_exists="yes"
rm -rf "$vac_repo"
if [ "$vac_code" -eq 0 ] && [ "$vac_state" = "none" ] && [ "$vac_exists" = "no" ]; then
  common_test_pass "goal: a goal with no milestone_ids asserts no review-readiness and prepares nothing"
else
  common_test_fail "goal: expected code=0, review state none, no handoff -- got code=$vac_code state=$vac_state exists=$vac_exists"
fi

# =====================================================================
# Case 14: a dangling member id prepares nothing and warns by name.
# =====================================================================
dangle_repo="$(make_fixture_repo "yes" '[]' '[{"id":"G2","title":"Dangling goal","aim":"One bad id","milestone_ids":["M1","MNOPE"],"review":{"state":"none"}}]')"
run_handoff "$dangle_repo"
dangle_state="$(goal_review_of "$dangle_repo" "G2" | jq -r '.state')"
dangle_exists="no"
[ -e "$dangle_repo/specs/goals/G2-review-handoff.md" ] && dangle_exists="yes"
dangle_output="$LAST_OUTPUT"
rm -rf "$dangle_repo"
if [ "$dangle_state" = "none" ] && [ "$dangle_exists" = "no" ] \
   && grep -q "WARNING:.*goal G2 names 2 milestone id(s) but only 1 resolve" <<< "$dangle_output"; then
  common_test_pass "goal: a dangling member id never counts -- nothing prepared, a named warning fires"
else
  common_test_fail "goal: expected review state none, no handoff and a named warning -- got state=$dangle_state exists=$dangle_exists output=$dangle_output"
fi

# =====================================================================
# Case 15: the monotonic once-only guard -- a goal already at prepared prepares nothing again.
# =====================================================================
once_repo="$(make_fixture_repo "yes" '[]' '[{"id":"G1","title":"Already prepared","aim":"Fixture aim","milestone_ids":["M1"],"review":{"state":"prepared","updated":"2020-01-01"}}]')"
run_handoff "$once_repo"
once_review="$(goal_review_of "$once_repo" "G1")"
once_exists="no"
[ -e "$once_repo/specs/goals/G1-review-handoff.md" ] && once_exists="yes"
rm -rf "$once_repo"
if [ "$(echo "$once_review" | jq -r '.updated')" = "2020-01-01" ] && [ "$once_exists" = "no" ]; then
  common_test_pass "goal: a goal already at prepared is left untouched on a second pass (monotonic, fires at most once)"
else
  common_test_fail "goal: expected the existing prepared review untouched and no handoff -- got review=$once_review exists=$once_exists"
fi

# =====================================================================
# Case 16: the `closed` disjunct -- a goal with one closed member whose batches were emptied by
# the closing convention, plus one all-batches-done member, is review-ready and prepares.
# =====================================================================
closed_repo="$(make_fixture_repo "yes" '[]' \
  '[{"id":"G3","title":"Mixed goal","aim":"Fixture aim","milestone_ids":["M1","M2"],"review":{"state":"none"}}]' \
  '[{"id":"M2","title":"Closed member","progress":{"status":"closed"},"review":{"state":"none"},"batches":[]}]')"
run_handoff "$closed_repo"
closed_state="$(goal_review_of "$closed_repo" "G3" | jq -r '.state')"
closed_summary="$(goal_summary_of "$closed_repo" "G3")"
rm -rf "$closed_repo"
if [ "$closed_state" = "prepared" ] \
   && grep -q "| M2 | progress.status is closed | none |" <<< "$closed_summary"; then
  common_test_pass "goal: the closed disjunct holds -- a closed member with emptied batches still counts as review-ready"
else
  common_test_fail "goal: expected review state prepared and the closed-reason row for M2 -- got state=$closed_state summary=$closed_summary"
fi
if grep -q "M2: CLOSED with review state .none. and no handoff file" <<< "$closed_summary"; then
  common_test_pass "goal: the Already Prepared section states the unlistable-and-uncitable gap for a closed member with no handoff"
else
  common_test_fail "goal: expected the named gap line for M2 -- got: $closed_summary"
fi
# task-ref-ok:end

# =====================================================================
# Case 17: the carried verdict is structurally incapable of becoming a gate -- no skip-shaped or
# early-leave token appears anywhere between the verdict fetch and the end of the goal loop body.
# A `continue` there would let an advisory verdict suppress a handoff, which is the single
# failure this placement exists to prevent.
# =====================================================================
fetch_line="$(grep -n 'gate_entries="\$(gate_evidence_entries' "$HANDOFF" | head -1 | cut -d: -f1)"
loop_end_line="$(grep -n 'GOAL-LOOP-END-MARKER' "$HANDOFF" | head -1 | cut -d: -f1)"
if [ -n "$fetch_line" ] && [ -n "$loop_end_line" ] && [ "$loop_end_line" -gt "$fetch_line" ]; then
  branch_hits="$(sed -n "${fetch_line},${loop_end_line}p" "$HANDOFF" | grep -nE '\b(continue|return|exit)\b' || true)"
  if [ -z "$branch_hits" ]; then
    common_test_pass "static check: no continue/return/exit token between the gate-verdict fetch and the end of the goal loop body (the verdict cannot gate)"
  else
    common_test_fail "static check: a skip-shaped token appears after the gate-verdict fetch, so a verdict could suppress a handoff: $branch_hits"
  fi
else
  common_test_fail "static check: could not locate the gate-verdict fetch and the GOAL-LOOP-END-MARKER in $HANDOFF (fetch='$fetch_line' end='$loop_end_line')"
fi

# =====================================================================
# Cases 18-20: all three verdicts prepare the handoff. A fixture asserting a refusal on `unmet`
# or `cannot-determine` would mean the advisory check had been promoted to blocking.
# =====================================================================
# verdict_case <label> <goal_json_extra> <expected_verdict> -- builds a goal naming M1, runs the
# handoff, and asserts the handoff IS prepared with the expected verdict string rendered.
verdict_case() {
  local label="$1" extra="$2" want="$3"
  local repo state summary
  repo="$(make_fixture_repo "yes" '[]' "[{\"id\":\"GV\",\"title\":\"Verdict goal\",\"aim\":\"Fixture aim\",\"milestone_ids\":[\"M1\"],\"review\":{\"state\":\"none\"}${extra}}]")"
  run_handoff "$repo"
  state="$(goal_review_of "$repo" "GV" | jq -r '.state')"
  summary="$(goal_summary_of "$repo" "GV")"
  rm -rf "$repo"
  if [ "$state" = "prepared" ] && grep -qF -- "- Verdict: \`${want}\`" <<< "$summary"; then
    common_test_pass "gate verdict ${label}: the handoff IS prepared and renders verdict ${want}"
  else
    common_test_fail "gate verdict ${label}: expected review state prepared and verdict ${want} rendered -- got state='$state' summary=$summary"
  fi
  if grep -q "PREPARED REGARDLESS OF IT" <<< "$summary" \
     && grep -q "advisory by its" <<< "$summary"; then
    common_test_pass "gate verdict ${label}: the non-gating statement is rendered beside the verdict"
  else
    common_test_fail "gate verdict ${label}: expected the explicit non-gating statement -- got: $summary"
  fi
}

verdict_case "met" ',"gate":"Fixture gate prose","gate_evidence":[{"clause":"always holds","check_command":"true"}]' "met"
verdict_case "unmet" ',"gate":"Fixture gate prose","gate_evidence":[{"clause":"never holds","check_command":"false"}]' "unmet"
# A gate with gate_evidence OMITTED pins `no_authored_evidence`. Omitting the gate as well would
# pin `no_gate` instead, which is a different reason; the gate is present deliberately.
verdict_case "cannot-determine" ',"gate":"Fixture gate prose with no authored evidence"' "cannot-determine"

cd_repo="$(make_fixture_repo "yes" '[]' '[{"id":"GV","title":"Verdict goal","aim":"Fixture aim","milestone_ids":["M1"],"review":{"state":"none"},"gate":"Fixture gate prose with no authored evidence"}]')"
run_handoff "$cd_repo"
cd_summary="$(goal_summary_of "$cd_repo" "GV")"
rm -rf "$cd_repo"
if grep -q 'reason `no_authored_evidence`' <<< "$cd_summary"; then
  common_test_pass "gate verdict cannot-determine: the named reason no_authored_evidence is rendered, never an unnamed undecided state"
else
  common_test_fail "gate verdict cannot-determine: expected the no_authored_evidence reason rendered -- got: $cd_summary"
fi
if grep -q "| M1 | 1/1 batch(es) done | none | \`cannot-determine\` (no_gate) |" <<< "$cd_summary"; then
  common_test_pass "gate verdict: the member table carries a per-member verdict column with its named reason"
else
  common_test_fail "gate verdict: expected the member verdict column for M1 -- got: $cd_summary"
fi

# =====================================================================
# Case 21: a milestone maturing alone, with no goal naming it, prints its banner and its own
# invitation line exactly as before -- the common live path, not the exception.
# =====================================================================
alone_repo="$(make_fixture_repo "yes")"
run_handoff "$alone_repo"
alone_output="$LAST_OUTPUT"
rm -rf "$alone_repo"
alone_slice_n="$(grep -cE '^  /slice$' <<< "$alone_output")"
if [ "$alone_slice_n" -eq 1 ] \
   && grep -q "MILESTONE REVIEW READY: milestone M1" <<< "$alone_output" \
   && grep -q "This system will not run any of these on its own." <<< "$alone_output" \
   && ! grep -q "Its invitation is carried by the goal handoff" <<< "$alone_output"; then
  common_test_pass "one invitation per pass: a milestone with no goal naming it prints its own banner and invitation line, unchanged"
else
  common_test_fail "one invitation per pass: expected one /slice line and no goal pointer -- got count=$alone_slice_n output=$alone_output"
fi

# =====================================================================
# Case 22: a mixed pass -- one milestone and one goal both prepare in the same invocation.
# Exactly ONE invitation line is printed; BOTH files are written and BOTH stdout lines appear.
# The rule governs printing, never writing: that asymmetry is what this case pins.
# =====================================================================
mixed_repo="$(make_fixture_repo "yes" '[]' '[{"id":"GM","title":"Mixed goal","aim":"Fixture aim","milestone_ids":["M1"],"review":{"state":"none"}}]')"
run_handoff "$mixed_repo"
mixed_output="$LAST_OUTPUT"
mixed_ms_state="$(review_of "$mixed_repo" | jq -r '.state')"
mixed_goal_state="$(goal_review_of "$mixed_repo" "GM" | jq -r '.state')"
mixed_ms_exists="no"; [ -s "$mixed_repo/specs/milestones/M1-review-handoff.md" ] && mixed_ms_exists="yes"
mixed_goal_exists="no"; [ -s "$mixed_repo/specs/goals/GM-review-handoff.md" ] && mixed_goal_exists="yes"
rm -rf "$mixed_repo"
mixed_slice_n="$(grep -cE '^  /slice$' <<< "$mixed_output")"
mixed_prepared_n="$(grep -cE '^PREPARED: ' <<< "$mixed_output")"
if [ "$mixed_slice_n" -eq 1 ]; then
  common_test_pass "mixed pass: exactly one invitation line is printed for one body of work"
else
  common_test_fail "mixed pass: expected exactly one /slice line, got $mixed_slice_n -- output=$mixed_output"
fi
if [ "$mixed_prepared_n" -eq 2 ] \
   && grep -qxF "PREPARED: specs/milestones/M1-review-handoff.md" <<< "$mixed_output" \
   && grep -qxF "PREPARED: specs/goals/GM-review-handoff.md" <<< "$mixed_output"; then
  common_test_pass "mixed pass: both stdout PREPARED: lines appear -- the rule bounds printing, never writing"
else
  common_test_fail "mixed pass: expected two PREPARED: lines (milestone and goal), got $mixed_prepared_n -- output=$mixed_output"
fi
if [ "$mixed_ms_exists" = "yes" ] && [ "$mixed_goal_exists" = "yes" ] \
   && [ "$mixed_ms_state" = "prepared" ] && [ "$mixed_goal_state" = "prepared" ]; then
  common_test_pass "mixed pass: both files are written and both review states are prepared -- the milestone handoff is not suppressed, only its printed invitation"
else
  common_test_fail "mixed pass: expected both files written and both states prepared -- ms_exists=$mixed_ms_exists goal_exists=$mixed_goal_exists ms_state=$mixed_ms_state goal_state=$mixed_goal_state"
fi
if grep -q "Its invitation is carried by the goal handoff specs/goals/GM-review-handoff.md" <<< "$mixed_output"; then
  common_test_pass "mixed pass: the suppressed milestone names the goal handoff that carries its invitation"
else
  common_test_fail "mixed pass: expected the milestone banner to point at the goal handoff -- got: $mixed_output"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
