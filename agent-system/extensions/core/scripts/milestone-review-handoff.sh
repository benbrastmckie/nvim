#!/usr/bin/env bash
# milestone-review-handoff.sh - Prepares, and only prepares, the push and review request for a
# milestone whose derived batch-done count reaches its batch count.
#
# WHAT COMMITS specs/milestones/*.md: this script never commits its own output.
# `scripts/orchestrate-conclusion-roadmap.sh` parses this script's `PREPARED:` stdout lines (see
# the STDOUT CONTRACT below) and fires a SECOND, separate scoped commit (message
# "orchestrate conclusion: milestone review handoff") naming each prepared path plus
# specs/state.json -- never a widening of that same script's earlier roadmap-regenerate commit,
# since this script runs after that commit has already fired. See
# context/standards/working-tree-residue-disposition.md's Class B row.
#
# It records
# review.state="prepared", drafts a review summary, and prints one line, `/slice`, for the user
# to run themselves -- it NEVER pushes, NEVER creates a PR/MR, and NEVER mints a push grant. See
# specs/decisions/branch-topology-and-landing-strategy.md, ruling R8, for the ruling this
# implements, and rules/pr-prohibition.md for the prohibition it honors.
#
# GOAL_DERIVE_JQ's member review-readiness test below is a separate predicate from the other two
# maturity-shaped predicates over the same roadmap_milestones ids; see
# context/standards/repo-level-declarations.md's "## The Milestone Maturity Predicate Family"
# section for the comparison table and the forbidden substitutions between them.
#
# THIS SCRIPT NEVER CALLS: git push, git-push-granted.sh, gh, glab, or /merge, and never writes
# the push-grant store. Grepping this file for any of those (outside this header and this
# assertion's own strings) should return nothing; the test suite asserts it.
#
# WHAT IT REVIEWS
# ---------------
# The integration branch. A task's phase commits stay on it as they are made, interleaved with
# other tasks' commits and with bookkeeping commits, so a milestone is not a commit range and a
# task is not one commit there. The reviewable unit of a task is its LANDING PROOF: the record
# scripts/task-landing-verify.sh appends to the batch record when the task's completion status
# is written (context/standards/orchestrator-runtime-files.md, "The batch record"). This script
# reads those proofs; it builds no ref and squashes nothing.
#
# WHAT IT DOES, PER MILESTONE
# ----------------------------
# 1. Derives b_done/b the same way roadmap-integration.sh's MS_RENDER_JQ does: a batch's
#    task_ids member is "done" when it is terminal in active_projects, or absent from
#    active_projects and present in the sibling archive/state.json; a batch is done when every
#    member is done; a milestone's b_done/b is its done-batch count over its total batch count.
# 2. Acts ONLY on the none -> prepared transition: a milestone whose review.state is already
#    something other than "none" is left alone (this is also what makes "the milestone whose
#    completion became true during this invocation" require no separate bookkeeping -- the
#    transition is monotonic and fires at most once per milestone).
#
#    AXIS SPLIT (specs/931): `review.state` is the review-PREPARATION axis this script alone
#    writes; a disjoint LANDING axis, `landed[]`, is written only by slice-series.sh's
#    ss_cmd_reconcile (see context/formats/roadmap-entry-template.md). This script's own
#    `review.state != "none"` latch above reads the preparation axis ONLY and is wholly
#    unaffected by that split -- no behavioural change in this file. The residual gap this
#    leaves is OUT OF SCOPE for specs/931: a milestone needing review a second time, on a
#    second landing line, gets no second invitation from this script, since it fires once per
#    milestone on the none -> prepared transition regardless of how many lines exist.
# 3. Resolves the integration branch: the newest batch record listing one of the milestone's
#    tasks, else the declared `integration_branch`, else the branch HEAD names. With none of the
#    three (a detached HEAD and nothing declared) it emits a named warning and prepares nothing.
# 4. Lists, per done task: the subject of its completion commit, its attributed commit count and
#    its end commit, read from its landing proof. A task with no proof is attributed by the
#    commit-subject convention, bounded below by the task's `created` time (the bound keeps an
#    earlier holder of a reused task number out); a task with neither is listed as unattributed.
#    A task whose proof has a non-empty `shared_paths` is flagged: its work in those files
#    cannot be separated from another writer's by path.
# 5. Drafts specs/milestones/<id>-review-handoff.md from that list and writes
#    review.state="prepared", review.updated=<YYYY-MM-DD> via state-write.sh. Leaves
#    review.request empty (no PR exists yet) and leaves progress.status untouched.
# 6. Prints one line, `/slice`, for the user to run themselves, plus a line stating that this
#    system will not run any of these on its own.
#
# USAGE
# -----
#   milestone-review-handoff.sh --session SID [--dry-run]
#
# Exit codes: 0 always (this is an advisory, non-fatal step; a per-milestone problem is a named
# warning, never a fatal exit, so a caller invoking this non-fatally never needs special exit-
# code handling beyond "did it run").
#
# WHAT IT DOES, PER GOAL
# -----------------------
# A goal in `primary_goals` is invited the same way, on its own separate trigger predicate: GOAL
# REVIEW-READINESS, which is every member milestone named by `milestone_ids` being review-ready,
# where a milestone is review-ready when its `progress.status` is "closed" OR it declares at
# least one batch and every batch is done.
#
# THAT PREDICATE IS NOT THE GOAL MATURITY THE ROADMAP RENDERS, and must never be called
# maturity. The grounds: the roadmap closing convention empties a closed milestone's `batches`
# (every closed milestone in this repository's own state declares zero batches), so the rendered
# maturity predicate, which counts done batches, reports nothing for a closed milestone. A
# handoff keyed to it could list no task at all. The `closed` disjunct above is load-bearing for
# the same reason, not a convenience: without it a goal with any already-closed member could
# never become review-ready, because closing emptied that member's batches and the
# "at least one batch" test fails forever.
#
# The goal's own `review` object is the monotonic once-only marker, exactly as a milestone's is.
# It cannot be derived from the member milestones' own review states: a member may be prepared,
# in_review or merged for its own milestone-grain invitation without the goal-grain one ever
# having fired.
#
# A goal handoff COEXISTS with its member milestones' own handoffs and never replaces them --
# each is the reviewable record of its own grain. What is bounded is what gets PRINTED: see
# the one-printed-invitation-per-pass rule below.
#
# The handoff lands at specs/goals/<gid>-review-handoff.md, never
# specs/milestones/<gid>-review-handoff.md: goal ids and milestone ids carry no cross-layer
# uniqueness constraint, so a colliding id in the milestones directory would silently overwrite a
# milestone's own handoff.
#
# THE CARRIED GATE VERDICTS
# --------------------------
# The goal handoff RENDERS the gate-evidence check's verdict for the goal and for each member
# milestone, so the operator reads "every batch done, the gate reports unmet, here is the
# evidence" before running the invitation command. It GATES ON NONE OF IT: that check is advisory
# by its own record, and this consumer does not promote it to blocking. The non-gating property
# is structural, not prose-borne -- the verdict fetch sits after the LAST skip arm in the goal
# loop, so no branch can consume a verdict, and the test suite asserts that placement statically.
#
# DISCLOSED COST, not optimized away: the conclusion stage's own advisory gate-evidence block
# already runs every addressable entry's probes, and this block runs 1 + |milestone_ids| more --
# at most a handful in practice, each under the library's own 30-second per-probe bound. No
# shared verdict cache is introduced; the duplication is stated here rather than hidden.
#
# ONE PRINTED INVITATION PER PASS
# --------------------------------
# A goal maturing means every member milestone already matured, so an unbounded pass would print
# one invitation per member plus one for the goal -- several invitations for one body of work.
# The rule bounds what is PRINTED and nothing else: a milestone prepared in this pass that is a
# member of a goal prepared in this pass keeps its drafted file, its review-state write and its
# stdout line, and loses only its own printed invitation line, which is replaced by a pointer to
# the goal handoff carrying it.
#
# The milestone banners are therefore BUFFERED and flushed after the goal loop. A pre-pass
# predicate over state alone cannot do this: the integration-branch guard can still make a goal
# prepare nothing after its state-derived guards pass, so only what actually happened decides
# suppression. Running the goal loop first was rejected for a separate reason -- the goal
# handoff's `## Already Prepared` section must describe state as of its own write.
#
# An invitation printed by an EARLIER invocation cannot be un-printed; this rule is per-pass. The
# goal handoff's `## Already Prepared` section is the mitigation, citing each member's own
# handoff by path.
#
# STDOUT CONTRACT
# ----------------
# Every diagnostic above is written to STDERR; stdout carries only these machine-readable
# lines -- one per milestone, and one per goal, actually prepared, and ONLY on the real
# (non-`--dry-run`) path, immediately after that entry's review state="prepared" write succeeds:
#
#   PREPARED: specs/milestones/<mid>-review-handoff.md
#   PREPARED: specs/goals/<gid>-review-handoff.md
#
# The consumer's parse reads the `PREPARED: ` prefix alone and never the grain, so the goal line
# is committed by that existing parse with no change to it.
#
# This is the free channel the writer this script's output currently has no commit site for
# consumes: orchestrate-conclusion-roadmap.sh captures stdout separately from stderr, parses
# these lines, and fires a second scoped commit naming each prepared path (see that script's own
# header and context/standards/working-tree-residue-disposition.md's Class B row). A future edit
# MUST NOT repurpose stdout for any other output -- it is a parsed contract, not a free-form log.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

STATE_FILE="specs/state.json"
ARCHIVE_STATE_FILE="specs/archive/state.json"
SPECS_DIR="${PROJECT_ROOT}/specs"
STATE_WRITE="${SCRIPT_DIR}/state-write.sh"

session_id=""
dry_run="false"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --dry-run) dry_run="true"; shift ;;
    *) echo "Usage: $0 --session SID [--dry-run]" >&2; exit 0 ;;
  esac
done
if [ -z "$session_id" ]; then
  echo "Usage: $0 --session SID [--dry-run]" >&2
  exit 0
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "WARNING: [milestone-review-handoff] jq is required and is not on PATH; nothing prepared." >&2
  exit 0
fi

for lib in task-lookup-lib.sh runtime-file-patterns.sh batch-admission-lib.sh milestone-maturity-lib.sh gate-evidence-lib.sh; do
  if [ ! -f "${SCRIPT_DIR}/lib/${lib}" ]; then
    echo "WARNING: [milestone-review-handoff] required library lib/${lib} is missing; nothing prepared." >&2
    exit 0
  fi
done
# shellcheck source=lib/task-lookup-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck source=lib/runtime-file-patterns.sh disable=SC1091
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"
# shellcheck source=lib/batch-admission-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
# shellcheck source=lib/milestone-maturity-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"
# gate-evidence-lib.sh is SOURCED, never executed: it defines functions only, sets no shell
# options this caller inherits, and never calls `exit`, so it cannot terminate this script. Its
# verdicts are CARRIED into the goal handoff and gated on by nothing -- see the gate-verdict
# block in the goal loop below.
# shellcheck source=lib/gate-evidence-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/gate-evidence-lib.sh"

archive_arg="specs/archive/state.json"
[ -f "$ARCHIVE_STATE_FILE" ] || archive_arg="/dev/null"

# DERIVE_JQ: the same "done" definition roadmap-integration.sh's MS_RENDER_JQ uses (now
# lib/milestone-maturity-lib.sh's `milestone_maturity_done_open`, called rather than restated),
# restricted to the fields this script needs (milestone id, review.state, and each batch's
# done/open split). This script's own per-batch `open` ("ids not in done") is a narrower,
# deliberately different quantity from the renderer's `open` and is NOT replaced by the shared
# def's `open` field. Per-batch `$ids` is the FULL authored membership (task_ids union
# done_ids), matching roadmap-integration.sh's own `$members` -- `t_ids`, the `open` split,
# `b_done` and the integration-branch resolution below all keep their present meanings once a
# terminal member moves out of task_ids into done_ids.
DERIVE_JQ="${MILESTONE_MATURITY_JQ_DEFS}"'
def terminal: ["completed","abandoned","expanded"];
($arch[0] // {}) as $a
| (.active_projects // []) as $ap
| milestone_maturity_done_open($a; $ap; terminal) as $mm
| $mm.done as $done
| [ (.roadmap_milestones // [])[]
    | . as $m
    | [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // [])) as $ids
        | { ids: $ids, open: [$ids[] | select(IN($done[]) | not)] } ] as $bs
    | { id: ($m.id | tostring),
        review_state: ($m.review.state // "none"),
        b: ($bs | length),
        b_done: ([$bs[] | select((.open | length) == 0)] | length),
        t_ids: ([$bs[].ids[]] | unique) } ]
'

milestones_json="$(jq -c --slurpfile arch "$archive_arg" "$DERIVE_JQ" "$STATE_FILE" 2>/dev/null)"
if [ -z "$milestones_json" ] || [ "$milestones_json" = "null" ]; then
  echo "NOTE: [milestone-review-handoff] no roadmap_milestones entries; nothing to prepare." >&2
  exit 0
fi

# GOAL_DERIVE_JQ: the goal-grain companion to DERIVE_JQ above, calling the SAME
# `milestone_maturity_done_open` done-ness definition so the two loops cannot diverge on what
# "done" means. Per `primary_goals` OBJECT entry (a bare-string entry derives nothing and is
# filtered out here) it emits the goal's id, its own review state, its declared milestone_ids,
# and one `members` element per id that RESOLVES to a roadmap_milestones entry. An id resolving
# to no entry contributes no member element, which is what makes a dangling id detectable as
# `members | length` short of `milestone_ids | length` rather than silently counting.
GOAL_DERIVE_JQ="${MILESTONE_MATURITY_JQ_DEFS}"'
def terminal: ["completed","abandoned","expanded"];
($arch[0] // {}) as $a
| (.active_projects // []) as $ap
| milestone_maturity_done_open($a; $ap; terminal) as $mm
| $mm.done as $done
| (.roadmap_milestones // []) as $ms
| [ (.primary_goals // [])[]
    | select(type == "object")
    | . as $g
    | { id: ($g.id | tostring),
        review_state: ($g.review.state // "none"),
        milestone_ids: [ ($g.milestone_ids // [])[] | tostring ],
        members: [ ($g.milestone_ids // [])[]
                   | tostring as $mid
                   | ($ms[] | select((.id | tostring) == $mid)) as $m
                   | [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // [])) as $ids
                       | { ids: $ids, open: [$ids[] | select(IN($done[]) | not)] } ] as $bs
                   | { id: $mid,
                       status: ($m.progress.status // "none"),
                       b: ($bs | length),
                       b_done: ([$bs[] | select((.open | length) == 0)] | length),
                       t_ids: ([$bs[].ids[]] | unique),
                       review_state: ($m.review.state // "none") } ] } ]
'

goals_json="$(jq -c --slurpfile arch "$archive_arg" "$GOAL_DERIVE_JQ" "$STATE_FILE" 2>/dev/null)"
[ -n "$goals_json" ] && [ "$goals_json" != "null" ] || goals_json="[]"

# proof_for_task <task_number> -- stdout: the newest landing proof recorded for the task across
# every batch record listing it (compact JSON), or nothing.
proof_for_task() {
  local task="$1" rec
  while IFS= read -r rec; do
    [ -n "$rec" ] && [ -f "$rec" ] || continue
    jq -c --argjson n "$task" \
      '[(.landing_proofs // [])[] | select(.task_number == $n)] | last // empty' \
      "$rec" 2>/dev/null || true
  done < <(batch_admission_record_for_task "$SPECS_DIR" "$task" all) | head -n 1
}

# resolve_integration_branch <task_ids...> -- stdout: the branch name, or nothing.
resolve_integration_branch() {
  local task rec newest="" newest_at="" at branch=""
  for task in "$@"; do
    rec="$(batch_admission_record_for_task "$SPECS_DIR" "$task")"
    [ -n "$rec" ] || continue
    at="$(jq -r '.admitted_at // ""' "$rec" 2>/dev/null || true)"
    if [ -z "$newest" ] || [[ "$at" > "$newest_at" ]]; then
      newest="$rec"
      newest_at="$at"
    fi
  done
  [ -n "$newest" ] && branch="$(jq -r '.integration_branch // empty' "$newest" 2>/dev/null || true)"
  [ -n "$branch" ] || branch="$(batch_admission_integration_branch "$PROJECT_ROOT")"
  [ -n "$branch" ] || branch="$(git symbolic-ref -q --short HEAD 2>/dev/null || true)"
  printf '%s' "$branch"
}

# task_review_line <task_number> <branch> -- stdout: one markdown bullet for the task.
# shellcheck disable=SC2016  # the backticks in the printf formats below are markdown, not shell
task_review_line() {
  local task="$1" branch="$2" proof subject count end shared entry created created_epoch
  local subject_re sha ct subj
  local -a own=()
  subject="$(git log -1 --format=%s -E --grep="^task ${task}: complete implementation" "$branch" 2>/dev/null || true)"
  [ -n "$subject" ] || subject="task ${task} (no completion commit found on ${branch})"
  proof="$(proof_for_task "$task")"
  if [ -n "$proof" ]; then
    count="$(printf '%s' "$proof" | jq -r '(.commits // []) | length')"
    end="$(printf '%s' "$proof" | jq -r '.end_commit // ""')"
    shared="$(printf '%s' "$proof" | jq -r '(.shared_paths // []) | join(", ")')"
    printf -- '- %s -- %s attributed commit(s), end commit `%s`' "$subject" "$count" "$end"
    [ -n "$shared" ] && printf ' -- SHARED PATHS: %s' "$shared"
    printf '\n'
    return 0
  fi
  entry="$(task_lookup_entry "$task" "$STATE_FILE" 2>/dev/null || true)"
  created="$(printf '%s' "$entry" | jq -r '.created // empty' 2>/dev/null || true)"
  created_epoch=""
  [ -n "$created" ] && created_epoch="$(date -u -d "$created" +%s 2>/dev/null || true)"
  if [ -z "$created_epoch" ]; then
    printf -- '- %s -- unattributed: no landing proof, and no created time to bound attribution by\n' "$subject"
    return 0
  fi
  subject_re="^task ${task}(:| phase )"
  while read -r sha ct subj; do
    [ -n "$sha" ] || continue
    [[ "$subj" =~ $subject_re ]] || continue
    [ "$ct" -ge "$created_epoch" ] 2>/dev/null && own+=("$sha")
  done < <(git log --no-merges --reverse --format='%H %ct %s' -E --grep="$subject_re" "$branch" 2>/dev/null)
  if [ "${#own[@]}" -eq 0 ]; then
    printf -- '- %s -- no landing proof and no commit attributable since %s\n' "$subject" "$created"
  else
    printf -- '- %s -- %s attributed commit(s), last commit `%s` (no landing proof; attributed by commit subject since %s)\n' \
      "$subject" "${#own[@]}" "${own[-1]}" "$created"
  fi
  return 0
}

mkdir -p specs/milestones
mkdir -p specs/goals

# Buffers for the deferred milestone-banner flush (see the milestone loop's tail and the flush
# block after the goal loop).
declare -a prepared_milestone_order=()
declare -A prepared_milestone_batches=()
declare -A prepared_milestone_shared=()
declare -A prepared_milestone_path=()
# Goal coverage, filled by the goal loop: member milestone id -> the goal handoff path that
# carries the invitation for it.
declare -A goal_covered_member=()

count="$(echo "$milestones_json" | jq 'length')"
i=0
while [ "$i" -lt "$count" ]; do
  m="$(echo "$milestones_json" | jq -c ".[$i]")"
  i=$((i + 1))
  mid="$(echo "$m" | jq -r '.id')"
  review_state="$(echo "$m" | jq -r '.review_state')"
  b="$(echo "$m" | jq -r '.b')"
  b_done="$(echo "$m" | jq -r '.b_done')"

  if [ "$b" -eq 0 ] || [ "$b_done" -ne "$b" ]; then
    continue
  fi
  if [ "$review_state" != "none" ]; then
    continue
  fi

  mapfile -t task_ids < <(echo "$m" | jq -r '.t_ids[]')
  integration_branch="$(resolve_integration_branch "${task_ids[@]}")"
  if [ -z "$integration_branch" ] \
     || ! git rev-parse --verify --quiet "refs/heads/${integration_branch}^{commit}" >/dev/null; then
    echo "WARNING: [milestone-review-handoff] milestone ${mid} reports all batches done but its integration branch cannot be resolved to a commit (resolved name: '${integration_branch:-none}'); preparing nothing for this milestone." >&2
    continue
  fi

  task_lines=""
  shared_tasks=""
  for task in "${task_ids[@]}"; do
    task_lines+="$(task_review_line "$task" "$integration_branch")"$'\n'
    if [ -n "$(proof_for_task "$task" | jq -r '(.shared_paths // []) | join(",")' 2>/dev/null)" ]; then
      shared_tasks="${shared_tasks:+${shared_tasks}, }${task}"
    fi
  done

  summary_path="specs/milestones/${mid}-review-handoff.md"
  {
    echo "# Milestone ${mid} Review Handoff"
    echo ""
    echo "Prepared $(common_timestamp_date) for review of \`${integration_branch}\`."
    echo ""
    echo "## Tasks"
    echo ""
    printf '%s' "$task_lines"
    echo ""
    echo "## Review Unit"
    echo ""
    echo "\`${integration_branch}\` carries each task's phase commits as they were made, interleaved"
    echo "with other tasks and with bookkeeping commits. It is not one commit per task. Each task's"
    echo "reviewable unit is the commit list of its landing proof, recorded in the batch record"
    echo "under \`specs/.orchestration/batch/\`."
    if [ -n "$shared_tasks" ]; then
      echo ""
      echo "Task(s) ${shared_tasks} share one or more files with another writer between their first"
      echo "and end commits (SHARED PATHS above). Their work in those files cannot be separated by"
      echo "path: accept the co-landed lines, name them in the review, or review those tasks as one"
      echo "unit."
    fi
    echo ""
    echo "## Next Step"
    echo ""
    echo "This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened."
    echo ""
    echo "Run the command below yourself when ready:"
    echo ""
    echo '```'
    echo "/slice"
    echo '```'
  } > "$summary_path"

  if [ "$dry_run" = "true" ]; then
    echo "NOTE: [milestone-review-handoff] [dry-run] would write review.state=prepared for milestone ${mid}; would write ${summary_path}." >&2
  else
    today="$(common_timestamp_date)"
    if bash "$STATE_WRITE" \
      '(.roadmap_milestones[] | select(.id == $mid)).review = {"state": "prepared", "updated": $today}' \
      --session-id "$session_id" \
      --arg mid "$mid" --arg today "$today" \
      >/dev/null 2>&1; then
      # STDOUT CONTRACT (see header): the one machine-readable line a caller parses to learn
      # which milestone(s) this invocation prepared, so it can commit the file this script just
      # wrote above (summary_path) alongside the state.json write. Only on success, and only
      # here -- never on the dry-run branch or on a failed state-write.sh call.
      echo "PREPARED: ${summary_path}"
    else
      echo "WARNING: [milestone-review-handoff] state-write.sh failed for milestone ${mid}; review fields not persisted this invocation." >&2
    fi
  fi

  # The milestone banner is BUFFERED here rather than printed inline, and flushed after the goal
  # loop below. See "ONE PRINTED INVITATION PER PASS" in the header for why the flush is deferred
  # rather than decided by a pre-pass predicate.
  prepared_milestone_order+=("$mid")
  prepared_milestone_batches["$mid"]="$b"
  prepared_milestone_shared["$mid"]="$shared_tasks"
  prepared_milestone_path["$mid"]="$summary_path"
done

# =====================================================================================
# THE GOAL LOOP -- goal review-readiness, the second and separately named trigger predicate.
# See "WHAT IT DOES, PER GOAL" in the header for the predicate and the grounds for its being a
# second predicate rather than the rendered maturity one.
# =====================================================================================
goal_count="$(echo "$goals_json" | jq 'length')"
gi=0
while [ "$gi" -lt "$goal_count" ]; do
  g="$(echo "$goals_json" | jq -c ".[$gi]")"
  gi=$((gi + 1))
  gid="$(echo "$g" | jq -r '.id')"
  g_review_state="$(echo "$g" | jq -r '.review_state')"
  declared_n="$(echo "$g" | jq -r '.milestone_ids | length')"
  resolved_n="$(echo "$g" | jq -r '.members | length')"

  # Guard (a) -- the vacuity guard: a goal naming no member asserts no review-readiness.
  if [ "$declared_n" -eq 0 ]; then
    continue
  fi
  # Guard (b) -- a declared member id that resolves to no roadmap_milestones entry never counts.
  if [ "$resolved_n" -ne "$declared_n" ]; then
    echo "WARNING: [milestone-review-handoff] goal ${gid} names ${declared_n} milestone id(s) but only ${resolved_n} resolve to a roadmap_milestones entry; a dangling id never counts, so preparing nothing for this goal." >&2
    continue
  fi
  # Guard (c) -- every member must be review-ready: progress.status "closed", OR at least one
  # batch with every batch done. The "closed" disjunct is load-bearing; see the header.
  not_ready="$(echo "$g" | jq -r '[.members[] | select((.status == "closed") or (.b >= 1 and .b_done == .b) | not) | .id] | join(", ")')"
  if [ -n "$not_ready" ]; then
    continue
  fi
  # Guard (d) -- the monotonic once-only guard, the goal-grain twin of the milestone one.
  if [ "$g_review_state" != "none" ]; then
    continue
  fi

  mapfile -t g_task_ids < <(echo "$g" | jq -r '[.members[].t_ids[]] | unique | .[]')
  g_integration_branch="$(resolve_integration_branch ${g_task_ids[@]+"${g_task_ids[@]}"})"
  if [ -z "$g_integration_branch" ] \
     || ! git rev-parse --verify --quiet "refs/heads/${g_integration_branch}^{commit}" >/dev/null; then
    echo "WARNING: [milestone-review-handoff] goal ${gid} reports every member milestone review-ready but its integration branch cannot be resolved to a commit (resolved name: '${g_integration_branch:-none}'); preparing nothing for this goal." >&2
    continue
  fi

  # ================================ CARRIED GATE VERDICTS ================================
  # PLACEMENT IS THE REQUIREMENT, not an implementation note. Everything from here to the end of
  # this loop body is structurally downstream of EVERY skip arm above -- the four guard arms and
  # the integration-branch resolution alike -- so no branch can consume a verdict and quietly
  # promote this advisory check to a gate. The suite asserts statically that no skip-shaped or
  # early-leave token appears anywhere in this region.
  gate_entries="$(gate_evidence_entries "$STATE_FILE")"
  g_goal_entry="$(echo "$gate_entries" | jq -c --arg id "$gid" \
    '[.[] | select(.kind == "goal" and (.id | tostring) == $id)] | (.[0] // {id: $id, kind: "goal"})')"
  gate_evidence_evaluate "$PROJECT_ROOT" "$STATE_FILE" "$g_goal_entry"
  g_verdict="$GATE_EVIDENCE_VERDICT"
  g_verdict_reason="$GATE_EVIDENCE_REASON"
  g_verdict_run="$GATE_EVIDENCE_PROBES_RUN"
  g_verdict_failed="$GATE_EVIDENCE_PROBES_FAILED"
  g_verdict_failing="$GATE_EVIDENCE_FAILING_CLAUSES"
  g_verdict_gate="$(echo "$g_goal_entry" | jq -r '.gate // ""')"

  declare -A g_member_verdict=()
  declare -A g_member_reason=()
  declare -A g_member_failing=()
  declare -A g_member_counts=()
  while IFS= read -r mem_id; do
    [ -n "$mem_id" ] && {
      mem_entry="$(echo "$gate_entries" | jq -c --arg id "$mem_id" \
        '[.[] | select(.kind == "milestone" and (.id | tostring) == $id)] | (.[0] // {id: $id, kind: "milestone"})')"
      gate_evidence_evaluate "$PROJECT_ROOT" "$STATE_FILE" "$mem_entry"
      g_member_verdict["$mem_id"]="$GATE_EVIDENCE_VERDICT"
      g_member_reason["$mem_id"]="$GATE_EVIDENCE_REASON"
      g_member_failing["$mem_id"]="$GATE_EVIDENCE_FAILING_CLAUSES"
      g_member_counts["$mem_id"]="${GATE_EVIDENCE_PROBES_FAILED} of ${GATE_EVIDENCE_PROBES_RUN}"
    }
  done < <(echo "$g" | jq -r '.members[].id')

  g_task_lines=""
  g_shared_tasks=""
  for task in ${g_task_ids[@]+"${g_task_ids[@]}"}; do
    g_task_lines+="$(task_review_line "$task" "$g_integration_branch")"$'\n'
    if [ -n "$(proof_for_task "$task" | jq -r '(.shared_paths // []) | join(",")' 2>/dev/null)" ]; then
      g_shared_tasks="${g_shared_tasks:+${g_shared_tasks}, }${task}"
    fi
  done
  [ -n "$g_task_lines" ] || g_task_lines="- No task is listed by any live member milestone: every member closed, and the roadmap closing convention emptied its batches. The member handoffs cited below are the record of that work."$'\n'

  g_summary_path="specs/goals/${gid}-review-handoff.md"
  {
    echo "# Goal ${gid} Review Handoff"
    echo ""
    echo "Prepared $(common_timestamp_date) for review of \`${g_integration_branch}\`."
    echo ""
    echo "Every member milestone named by this goal is review-ready. This invitation is at GOAL"
    echo "grain and coexists with each member's own milestone-grain handoff; it replaces none of"
    echo "them."
    echo ""
    echo "## Tasks"
    echo ""
    printf '%s' "$g_task_lines"
    echo ""
    echo "## Member Milestones"
    echo ""
    echo "| Member | Review-ready because | Its own review state | Gate verdict |"
    echo "|---|---|---|---|"
    while IFS=$'\t' read -r row_id row_reason row_rev; do
      [ -n "$row_id" ] && {
        row_verdict="${g_member_verdict[$row_id]:-cannot-determine}"
        row_why="${g_member_reason[$row_id]:-}"
        echo "| ${row_id} | ${row_reason} | ${row_rev} | \`${row_verdict}\`${row_why:+ (${row_why})} |"
      }
    done < <(echo "$g" | jq -r '.members[] | [.id, (if .status == "closed" then "progress.status is closed" else "\(.b_done)/\(.b) batch(es) done" end), .review_state] | @tsv')
    echo ""
    echo "## Already Prepared"
    echo ""
    while IFS=$'\t' read -r mem_id mem_status mem_rev; do
      [ -n "$mem_id" ] && {
      mem_path="specs/milestones/${mem_id}-review-handoff.md"
      if [ -f "$mem_path" ]; then
        echo "- \`${mem_path}\` -- ${mem_id}'s own handoff, prepared earlier (its review state: ${mem_rev})."
      elif [ "$mem_status" = "closed" ] && [ "$mem_rev" = "none" ]; then
        echo "- ${mem_id}: CLOSED with review state \`none\` and no handoff file. Its work is neither"
        echo "  listed above (closing emptied its batches) nor citable here. This gap is stated, not"
        echo "  hidden: read ${mem_id}'s own roadmap entry for its scope."
      else
        echo "- ${mem_id}: no handoff file prepared (its review state: ${mem_rev})."
      fi
      }
    done < <(echo "$g" | jq -r '.members[] | [.id, .status, .review_state] | @tsv')
    echo ""
    echo "## Gate Verdicts"
    echo ""
    echo "Every batch of every member milestone is done. The gate-evidence check reports the"
    echo "following, and THIS HANDOFF WAS PREPARED REGARDLESS OF IT: that check is advisory by its"
    echo "own record, and this consumer does not promote it to blocking. Read the verdict as"
    echo "evidence to weigh before running the command in \`## Next Step\`, never as a permission"
    echo "to do so."
    echo ""
    echo "### Goal ${gid}"
    echo ""
    echo "- Verdict: \`${g_verdict}\`${g_verdict_reason:+ -- reason \`${g_verdict_reason}\`}"
    echo "- Probes: ${g_verdict_failed} of ${g_verdict_run} failed"
    if [ -n "$g_verdict_failing" ]; then
      echo "- Failing clause(s):"
      printf '%s' "$g_verdict_failing" | while IFS= read -r fc; do
        [ -n "$fc" ] && echo "  - ${fc}"
      done
    else
      echo "- Failing clause(s): none reported"
    fi
    if [ -n "$g_verdict_gate" ]; then
      echo "- Gate: ${g_verdict_gate}"
    else
      echo "- Gate: none declared on this goal"
    fi
    echo ""
    echo "### Member milestones"
    echo ""
    while IFS= read -r mv_id; do
      [ -n "$mv_id" ] && {
        mv_v="${g_member_verdict[$mv_id]:-cannot-determine}"
        mv_r="${g_member_reason[$mv_id]:-}"
        mv_c="${g_member_counts[$mv_id]:-0 of 0}"
        mv_f="${g_member_failing[$mv_id]:-}"
        echo "- ${mv_id}: \`${mv_v}\`${mv_r:+ -- reason \`${mv_r}\`}; ${mv_c} probe(s) failed"
        if [ -n "$mv_f" ]; then
          printf '%s' "$mv_f" | while IFS= read -r fc; do
            [ -n "$fc" ] && echo "  - failing clause: ${fc}"
          done
        fi
      }
    done < <(echo "$g" | jq -r '.members[].id')
    echo ""
    echo "## Review Unit"
    echo ""
    echo "\`${g_integration_branch}\` carries each task's phase commits as they were made, interleaved"
    echo "with other tasks and with bookkeeping commits. It is not one commit per task. Each task's"
    echo "reviewable unit is the commit list of its landing proof, recorded in the batch record"
    echo "under \`specs/.orchestration/batch/\`."
    if [ -n "$g_shared_tasks" ]; then
      echo ""
      echo "Task(s) ${g_shared_tasks} share one or more files with another writer between their first"
      echo "and end commits (SHARED PATHS above). Their work in those files cannot be separated by"
      echo "path: accept the co-landed lines, name them in the review, or review those tasks as one"
      echo "unit."
    fi
    echo ""
    echo "## Next Step"
    echo ""
    echo "This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened."
    echo ""
    echo "Run the command below yourself when ready:"
    echo ""
    echo '```'
    echo "/slice"
    echo '```'
    echo ""
    echo "Running \`/slice ${gid}\` resolves this goal directly at goal grain: it drafts one"
    echo "slice, or an ordered stack of slices merged wherever two members' file_scope sets"
    echo "overlap, covering this goal's own declared members end to end."
  } > "$g_summary_path"

  # Record what this goal covers, for the one-printed-invitation-per-pass rule. Recorded on both
  # the real and the dry-run path, because the goal handoff file is written on both and the rule
  # governs PRINTING, which happens on both.
  while IFS= read -r cov_id; do
    [ -n "$cov_id" ] && goal_covered_member["$cov_id"]="$g_summary_path"
  done < <(echo "$g" | jq -r '.members[].id')

  if [ "$dry_run" = "true" ]; then
    echo "NOTE: [milestone-review-handoff] [dry-run] would write review state=prepared for goal ${gid}; would write ${g_summary_path}." >&2
  else
    today="$(common_timestamp_date)"
    # The `type == "object"` guard is required, not defensive: primary_goals legitimately holds
    # bare strings, and `select(.id == ...)` against a string aborts the whole jq program.
    if bash "$STATE_WRITE" \
      '(.primary_goals[] | select(type == "object" and .id == $gid)).review = {"state": "prepared", "updated": $today}' \
      --session-id "$session_id" \
      --arg gid "$gid" --arg today "$today" \
      >/dev/null 2>&1; then
      # STDOUT CONTRACT (see header): the goal-grain line, in the same form the milestone line
      # uses, so the existing consumer parse commits it with no change.
      echo "PREPARED: ${g_summary_path}"
    else
      echo "WARNING: [milestone-review-handoff] state-write.sh failed for goal ${gid}; review fields not persisted this invocation." >&2
    fi
  fi

  echo "" >&2
  echo "GOAL REVIEW READY: goal ${gid} -- every member milestone (${declared_n}) is review-ready. Prepared, not pushed." >&2
  if [ -n "$g_shared_tasks" ]; then
    echo "NOTE: task(s) ${g_shared_tasks} share files with another writer; see ${g_summary_path}." >&2
  fi
  echo "Run the command below yourself when ready:" >&2
  echo "  /slice" >&2
  echo "This system will not run any of these on its own." >&2
done
# GOAL-LOOP-END-MARKER -- the gate-verdict non-gating region ends on this line. The suite locates
# it by this exact token rather than by "the last `done` in the file", which the flush loop below
# would otherwise displace.

# ============================= DEFERRED MILESTONE-BANNER FLUSH =============================
# ONE PRINTED INVITATION PER PASS. Every milestone prepared above still has its own drafted file,
# its own review-state write and its own stdout line; what this block bounds is only what is
# PRINTED. A milestone prepared in this pass that is a member of a goal prepared in this pass has
# its invitation line replaced by a pointer to the goal handoff that carries the invitation, so
# one body of work draws one invitation.
for mid in ${prepared_milestone_order[@]+"${prepared_milestone_order[@]}"}; do
  flush_b="${prepared_milestone_batches[$mid]}"
  flush_shared="${prepared_milestone_shared[$mid]}"
  flush_path="${prepared_milestone_path[$mid]}"
  flush_goal="${goal_covered_member[$mid]:-}"

  echo "" >&2
  echo "MILESTONE REVIEW READY: milestone ${mid} -- all ${flush_b} batch(es) done. Prepared, not pushed." >&2
  if [ -n "$flush_shared" ]; then
    echo "NOTE: task(s) ${flush_shared} share files with another writer; see ${flush_path}." >&2
  fi
  if [ -n "$flush_goal" ]; then
    echo "Its invitation is carried by the goal handoff ${flush_goal}, prepared in this same pass; see that file." >&2
  else
    echo "Run the command below yourself when ready:" >&2
    echo "  /slice" >&2
    echo "This system will not run any of these on its own." >&2
  fi
done

exit 0
