#!/usr/bin/env bash
# task-landing-verify.sh - The landing verification for one task: decide whether the task's work
# is on the integration branch and nothing of it was left behind, and record one landing proof
# in the batch record that lists the task.
#
# Phase commits stay on the integration branch as they are made; nothing is picked, squashed or
# rewritten there. "Landing" is this verification plus the recorded proof. It reads refs and the
# working tree, changes no ref, and writes exactly one thing on a pass: one element appended to
# the batch record's `landing_proofs` array (context/standards/orchestrator-runtime-files.md,
# "The batch record"). A refusal writes nothing.
#
# USAGE
# -----
#   task-landing-verify.sh <task_number> --session SID
#       [--check] [--modified-files-from FILE] [--print-body]
#
#   --session SID   The invocation's session identity: recorded in the proof and used as the
#                   identity for the specs/.commit-lock mutex. Required.
#   --check         Read-only: evaluate the predicate, write no proof, take no mutex.
#   --modified-files-from FILE
#                   A return-metadata JSON file. Its `modified_files` array widens V5, is the
#                   sole basis of V2's attribution exemption below, and its `source_store_commits`
#                   array, when present, is copied into the proof. A missing or unparseable file
#                   contributes nothing (and denies the V2 exemption).
#   --print-body    Print, on standard output, the commit-body block built from the task's
#                   recorded proof (phases, attributed commits oldest first, the end commit,
#                   second-repository commits) and exit 0. Prints nothing when the task has no
#                   proof. Evaluates nothing and writes nothing.
#
# Every diagnostic (the pass line, a refusal, an inconclusive notice) goes to standard error;
# standard output carries only the --print-body block.
#
# THE PREDICATE
# -------------
#   V1  branch       HEAD is a symbolic ref to the integration branch. The branch is resolved
#                    from the newest batch record listing the task, else the declared
#                    `integration_branch`, else the branch HEAD names. A detached HEAD, or a
#                    branch other than the resolved one, refuses.
#   V2  attribution  The task's commits are the non-merge commits on that branch whose subject
#                    starts `task {N}:` or `task {N} phase `, committed at or after the task's
#                    `created` timestamp (specs/state.json, else specs/archive/state.json). The
#                    time bound is what keeps a reused task number's earlier commits out. A task
#                    entry with no `created` is bounded by the oldest `admitted_at` among the
#                    batch records listing it. An empty set refuses UNLESS it passes by a narrow,
#                    recorded EXEMPTION: the repository's specs/ tree is gitignored
#                    (`specs_tree_is_gitignored` in lib/specs-ignore-lib.sh), the metadata's
#                    `modified_files` list is non-empty, every normalized entry is `specs` or a
#                    path under `specs/`, and no entry was dropped during normalization. A task
#                    whose entire deliverable lies under a wholly-ignored specs/ tree can produce
#                    no commit of any kind, on any subject, so this exemption is ATTESTED from the
#                    dispatch's own report rather than observed -- see V5's entry below for the
#                    residual this leaves. Missing/unparseable metadata, an empty list, any entry
#                    outside `specs/`, a dropped entry, or an indeterminate ignore answer all keep
#                    today's refusal unchanged. The proof's `v2` field records which disposition
#                    (`attributed` or `exemption`) applied and why.
#   V3  path set     The union of the paths those commits touched, less the state territory
#                    (BATCH_ADMISSION_STATE_TERRITORY in lib/batch-admission-lib.sh).
#   V4  blob equality  For every path of the set, the blob at the branch tip equals the blob at
#                    the task's end commit. A mismatch refuses and names the commits that
#                    touched the path after the end commit UNLESS the diverged path is forgiven
#                    by one of three dispositions, tried in this order per path:
#                      1. EXEMPTION -- every net-added line of the task's own diff over that path
#                         survives verbatim at the tip, so the divergence is attributable
#                         entirely to other tasks' non-conflicting edits.
#                      2. PINNED ANCHOR -- the task's own specs/{NNN}_{SLUG}/ tree records a pin
#                         for that path (one JSON object carrying `commit`, `content_sha256`,
#                         and some key whose string value is the path), and `git show
#                         <commit>:<path>` STILL hashes to the recorded `content_sha256`. The
#                         hash is recomputed here, never trusted: an anchor that no longer
#                         retrieves, or whose bytes no longer hash, forgives nothing. No path
#                         name is named by this disposition -- it reads a task-local record and
#                         takes the path from it, so a repository with no such record behaves
#                         exactly as it did before this disposition existed. This is what makes a
#                         wholesale-replaced snapshot artifact, whose immutable anchor is the
#                         pinned commit rather than the tip copy, verifiable rather than lost.
#                      3. GENERATED PATH -- BOTH of: the path matches a glob of the repository's
#                         own `generator_owned_paths` declaration in `.claude-extensions.json`
#                         (context/standards/repo-level-declarations.md), AND the path parses as
#                         JSON at both the end commit and the tip with every structural leaf
#                         POINTER of the task's version still present at the tip. Leaf-pointer
#                         presence, never leaf-value equality: a regeneration that legitimately
#                         moves a value (a self-digest, a timestamp) while dropping no pointer is
#                         forgiven, where a truncated or emptied artifact loses pointers and is
#                         refused. The declaration alone forgives nothing, and every absence
#                         condition (no declaration file, no key, an empty array, a path that
#                         does not parse as JSON at both ends) resolves to "not declared", which
#                         keeps today's refusal.
#                    A path forgiven by none of the three refuses. The proof's `v4` field records
#                    which disposition applied (`blob_equality`, `exemption`, `pinned_anchor`,
#                    `generated_path`) and why, plus a `path_dispositions` object naming the
#                    disposition each diverged path took.
#   V5  nothing left behind  No path of the set, and no reported modified path inside the
#                    repository and outside the state territory, differs between the working
#                    tree and the tip (untracked reported files included). Reported paths can
#                    only add a refusal; they never establish that work landed -- WITH ONE
#                    CARVE-OUT: the V2 exemption above makes the reported list part of a pass,
#                    not merely a possible refusal. That exemption is attested, not observed, and
#                    carries one residual: a dishonest or buggy report that under-states what a
#                    dispatch touched outside `specs/` is the only way it can be granted wrongly
#                    -- the same trust `source_store_commits` already carries elsewhere in this
#                    proof (recorded, never independently verified). A whole-tree corroboration
#                    (checking the working tree for uncommitted changes outside `specs/`) was
#                    weighed and rejected: in a shared tree, another task's own dirty files would
#                    produce false refusals for a task that touched nothing outside `specs/`
#                    itself. A task's declared `file_scope` was weighed and rejected too, since a
#                    task may declare source paths it never modifies.
#
# The END COMMIT is the task's last attributed commit that touches at least one path outside
# the state territory. A commit carrying state files only (the completion commit) never becomes
# the end commit, so a re-run after it sees the same end commit. A task whose commits touch
# only the state territory has an empty path set; its end commit is its last attributed commit,
# V4 holds vacuously, and V5 reads the reported paths alone. A task that passes V2 by EXEMPTION
# has no attributed commit at all: its path set is empty and its end commit is the empty string
# (printed as `end=none` on the pass line and `none (V2 attribution exemption)` by
# --print-body), exactly like the commits-touch-only-state-territory case above.
#
# IDEMPOTENCE: a recorded proof for the task whose `end_commit` equals the current end commit
# (or, for an empty path set, any recorded proof with an empty path set) makes the run a passing
# no-op that appends nothing. V4 and V5 are not re-evaluated then: a later task that edits the
# same file would otherwise fail a task that landed correctly. An exempt task's path set is
# always empty, so a re-run against an existing exempt proof is a passing no-op by the same rule.
#
# INCONCLUSIVE cases print one named line and exit 0: the project root is not a git work tree,
# `git` or `jq` is missing, the task is in neither state file, or the task carries neither a
# `created` timestamp nor a batch record to bound attribution by (an unbounded match would
# attribute an earlier holder of the number). NO BATCH RECORD lists the task: the predicate runs
# all the same and decides the exit status; one notice says no proof was recorded.
#
# The verify-and-record mode runs under the existing specs/.commit-lock mutex (task-lock.sh
# commit-acquire): a guest when COMMIT_MUTEX_HELD is set, and fail-open with a named warning
# when the mutex cannot be acquired. No new lock.
#
# EXIT CODES
# ----------
#   0   pass (including the idempotent no-op and every inconclusive case), or --print-body
#   2   usage error
#   10  V1 refused: HEAD is not on the integration branch
#   11  V2 refused: no commit on the integration branch is attributable to the task
#   12  V4 refused: a path of the task changed after the task's end commit
#   13  V5 refused: work in the working tree that no commit carries

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"

ME="task-landing-verify"

usage() {
  echo "Usage: $0 <task_number> --session SID [--check] [--modified-files-from FILE] [--print-body]" >&2
  exit 2
}

task_number=""
session_id=""
check_only="false"
print_body="false"
meta_file=""
while [ $# -gt 0 ]; do
  case "$1" in
    --session) [ $# -ge 2 ] || usage; session_id="$2"; shift 2 ;;
    --check) check_only="true"; shift ;;
    --print-body) print_body="true"; shift ;;
    --modified-files-from) [ $# -ge 2 ] || usage; meta_file="$2"; shift 2 ;;
    -*) usage ;;
    *) [ -z "$task_number" ] || usage; task_number="$1"; shift ;;
  esac
done
case "$task_number" in ''|*[!0-9]*) usage ;; esac
[ -n "$session_id" ] || usage

inconclusive() {
  echo "LANDING-INCONCLUSIVE task ${task_number}: $1; the landing verification did not run." >&2
  exit 0
}

for tool in git jq; do
  command -v "$tool" >/dev/null 2>&1 || inconclusive "${tool} is not available"
done
[ "$(git -C "$PROJECT_ROOT" rev-parse --is-inside-work-tree 2>/dev/null || true)" = "true" ] \
  || inconclusive "the project root is not a git work tree"
cd "$PROJECT_ROOT" || inconclusive "the project root cannot be entered"

# shellcheck source=lib/task-lookup-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck source=lib/runtime-file-patterns.sh disable=SC1091
[ -f "${SCRIPT_DIR}/lib/runtime-file-patterns.sh" ] && source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"
# shellcheck source=lib/batch-admission-lib.sh disable=SC1091
source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
# shellcheck source=lib/phase-heading-patterns.sh disable=SC1091
source "${SCRIPT_DIR}/lib/phase-heading-patterns.sh"
# Guarded source of the shared ignore-posture predicate (same guarded pattern as
# git-commit-scoped.sh's own call site): specs_ignore_lib_available records whether
# specs_tree_is_gitignored is usable; a failed source leaves it empty, and the V2 exemption
# attempt below is a no-op whenever it is empty -- fail-open onto today's unconditional refusal.
specs_ignore_lib_available=""
# shellcheck disable=SC1091
if source "${SCRIPT_DIR}/lib/specs-ignore-lib.sh" 2>/dev/null; then
  specs_ignore_lib_available="1"
fi

SPECS_DIR="${PROJECT_ROOT}/specs"
STATE_FILE="${SPECS_DIR}/state.json"

g() { git -c core.quotePath=false --literal-pathspecs "$@"; }

# The canonical empty-tree object: used as the "parent" of a root commit when computing a
# path's net-added-line set for the V4 exemption below.
EMPTY_TREE="4b825dc642cb6eb9a060e54bf8d69288fbee4904"

# in_territory <path> -- 0 when <path> is a state-territory member or lies under one.
in_territory() {
  local p="$1" member
  for member in "${BATCH_ADMISSION_STATE_TERRITORY[@]}"; do
    case "$p" in "$member"|"$member"/*) return 0 ;; esac
  done
  return 1
}

# landing_parse_meta -- memoized parse of $meta_file's `modified_files` array into the globals
# below. Safe to call from both call sites (V2's exemption attempt and V5); only the first call
# does any work, so the ordinary pass path (where V2 never calls this) still pays the parse
# exactly once, at V5, same as before this function existed (Decision D1).
#
# The list below is the NORMALIZED-BUT-UNFILTERED list: repo-relative, with an outside-the-repo
# absolute path, a `../`-escaping entry, and a non-string entry each dropped (normalization
# matches V5's own, pre-existing per-entry rules below byte for byte) -- but, unlike V5's own
# filtering pass, NOT further filtered by `in_territory` or `path_seen`. V5 needs that further
# filtering (BATCH_ADMISSION_STATE_TERRITORY contains "specs", so filtering it here would discard
# every `specs/` path -- precisely the paths the V2 exemption must see); V5 applies its own
# filtering pass over this same list below (Decision D2).
LANDING_META_PARSED="false"
LANDING_META_LIST=()
LANDING_META_PARSE_OK="false"
LANDING_META_DROPPED="false"
landing_parse_meta() {
  [ "$LANDING_META_PARSED" = "true" ] && return 0
  LANDING_META_PARSED="true"
  [ -n "$meta_file" ] && [ -f "$meta_file" ] || return 0
  local mf_type nonstring_count p
  mf_type="$(jq -r '(.modified_files // null) | type' "$meta_file" 2>/dev/null)" || return 0
  [ "$mf_type" = "array" ] || return 0
  LANDING_META_PARSE_OK="true"
  nonstring_count="$(jq -r '[.modified_files[] | select(type != "string")] | length' "$meta_file" 2>/dev/null || echo 0)"
  case "$nonstring_count" in ''|0) ;; *) LANDING_META_DROPPED="true" ;; esac
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in
      "$PROJECT_ROOT"/*) p="${p#"$PROJECT_ROOT"/}" ;;
      /*) LANDING_META_DROPPED="true"; continue ;;
    esac
    p="${p#./}"
    case "/$p/" in */../*) LANDING_META_DROPPED="true"; continue ;; esac
    LANDING_META_LIST+=("$p")
  done < <(jq -r '.modified_files[] | select(type == "string")' "$meta_file" 2>/dev/null || true)
}

# proof_for_task -- stdout: the newest recorded proof for the task across every batch record
# that lists it (compact JSON), or nothing.
proof_for_task() {
  local rec
  while IFS= read -r rec; do
    [ -n "$rec" ] && [ -f "$rec" ] || continue
    jq -c --argjson n "$task_number" \
      '[(.landing_proofs // [])[] | select(.task_number == $n)] | last // empty' \
      "$rec" 2>/dev/null || true
  done < <(batch_admission_record_for_task "$SPECS_DIR" "$task_number" all) | head -n 1
}

# --- --print-body: read the recorded proof, evaluate nothing ---------------------------------
if [ "$print_body" = "true" ]; then
  proof="$(proof_for_task)"
  [ -n "$proof" ] || exit 0
  printf '%s' "$proof" | jq -r '
    "Landing verified on \(.integration_branch // "the integration branch") at \(.tip_at_verification // "")",
    "",
    "Phases:",
    (if ((.phases // []) | length) == 0 then "- none recorded"
     else (.phases[] | "- Phase \(.phase): \(.name)") end),
    "",
    "Commits:",
    (if (.v2.disposition // "") == "exemption"
     then "- none (no attributed commit; V2 attribution exemption)"
     else (.commits // [])[] | "- \(.)" end),
    "",
    "End commit: " + (if (.v2.disposition // "") == "exemption"
                       then "none (V2 attribution exemption)" else (.end_commit // "") end),
    (if ((.source_store_commits // []) | length) == 0 then empty
     else "", "Source-store commits (second repository, recorded, not verified here):",
          (.source_store_commits[] | "- \(.repository // "unknown") \(.commit // "")") end)'
  exit 0
fi

# --- The task and its attribution bound ------------------------------------------------------
entry=""
[ -f "$STATE_FILE" ] && entry="$(task_lookup_entry "$task_number" "$STATE_FILE" 2>/dev/null || true)"
[ -n "$entry" ] || inconclusive "the task is in neither specs/state.json nor specs/archive/state.json"
created="$(printf '%s' "$entry" | jq -r '.created // empty' 2>/dev/null || true)"
created_epoch=""
[ -n "$created" ] && created_epoch="$(date -u -d "$created" +%s 2>/dev/null || true)"
if [ -z "$created_epoch" ]; then
  # No created timestamp: bound by the oldest admission among the records listing the task.
  created="$(
    while IFS= read -r rec; do
      [ -n "$rec" ] && [ -f "$rec" ] && jq -r '.admitted_at // empty' "$rec" 2>/dev/null
    done < <(batch_admission_record_for_task "$SPECS_DIR" "$task_number" all) | LC_ALL=C sort | head -n 1
  )"
  [ -n "$created" ] && created_epoch="$(date -u -d "$created" +%s 2>/dev/null || true)"
fi
[ -n "$created_epoch" ] || inconclusive "the task carries no readable created timestamp and no batch record lists it, so attribution has no time bound"
project_name="$(printf '%s' "$entry" | jq -r '.project_name // empty' 2>/dev/null || true)"

# --- Serialize under the existing commit mutex (verify-and-record mode only) -----------------
commit_token=""
commit_mutex_owned="false"
# shellcheck disable=SC2329  # invoked through the EXIT trap
release_mutex() {
  if [ "$commit_mutex_owned" = "true" ]; then
    bash "$SCRIPT_DIR/task-lock.sh" commit-release "$commit_token" >&2 || true
    commit_mutex_owned="false"
  fi
}
trap release_mutex EXIT
if [ "$check_only" != "true" ] && [ -z "${COMMIT_MUTEX_HELD:-}" ]; then
  if commit_token="$(bash "$SCRIPT_DIR/task-lock.sh" commit-acquire "$session_id" 2>/dev/null)"; then
    commit_mutex_owned="true"
  else
    echo "WARNING: [${ME}] failed to acquire specs/.commit-lock mutex (session=${session_id}); proceeding unserialized (non-blocking, fail-open)." >&2
  fi
fi

refuse() { # <exit_code> <check> <message>
  echo "LANDING-REFUSED task ${task_number} [$2]: $3" >&2
  exit "$1"
}

# --- V1: branch ------------------------------------------------------------------------------
record="$(batch_admission_record_for_task "$SPECS_DIR" "$task_number")"
integration_branch=""
[ -n "$record" ] && integration_branch="$(jq -r '.integration_branch // empty' "$record" 2>/dev/null || true)"
[ -n "$integration_branch" ] || integration_branch="$(batch_admission_integration_branch "$PROJECT_ROOT")"
current_branch="$(git symbolic-ref -q --short HEAD 2>/dev/null || true)"
[ -n "$integration_branch" ] || integration_branch="$current_branch"
if [ -z "$current_branch" ]; then
  named=""
  [ -n "$integration_branch" ] && named=" (the integration branch is '${integration_branch}')"
  refuse 10 "V1 branch" "HEAD is detached, so commits made here are on no branch${named}. Remedy: switch the primary tree to the integration branch and bring the task's commits onto it, then re-run."
fi
if [ "$current_branch" != "$integration_branch" ]; then
  refuse 10 "V1 branch" "HEAD is on '${current_branch}', not the integration branch '${integration_branch}'. Remedy: switch the primary tree to '${integration_branch}' and bring the task's commits onto it, then re-run."
fi
tip="$(git rev-parse -q --verify "refs/heads/${integration_branch}^{commit}" 2>/dev/null || true)"
[ -n "$tip" ] || refuse 10 "V1 branch" "the integration branch '${integration_branch}' has no commit. Remedy: commit the task's work on it, then re-run."

# --- V2: attribution -------------------------------------------------------------------------
# --grep matches any line of the message, so the subject is re-tested here.
subject_re="^task ${task_number}(:| phase )"
own=()
while read -r sha ct subject; do
  [ -n "$sha" ] || continue
  [[ "$subject" =~ $subject_re ]] || continue
  [ "$ct" -ge "$created_epoch" ] 2>/dev/null && own+=("$sha")
done < <(git log --no-merges --reverse --format='%H %ct %s' -E \
           --grep="$subject_re" "$tip" 2>/dev/null)
v2_disposition="attributed"
v2_reason="${#own[@]} non-merge commit(s) on '${integration_branch}' made at or after ${created} match the task's subject convention."
if [ "${#own[@]}" -eq 0 ]; then
  v2_exempt="false"
  if [ -n "$specs_ignore_lib_available" ] && specs_tree_is_gitignored "$PROJECT_ROOT" 2>/dev/null; then
    landing_parse_meta
    if [ "$LANDING_META_PARSE_OK" = "true" ] && [ "${#LANDING_META_LIST[@]}" -gt 0 ] \
       && [ "$LANDING_META_DROPPED" != "true" ]; then
      all_specs="true"
      for p in "${LANDING_META_LIST[@]}"; do
        case "$p" in
          specs|specs/*) ;;
          *) all_specs="false"; break ;;
        esac
      done
      [ "$all_specs" = "true" ] && v2_exempt="true"
    fi
  fi
  if [ "$v2_exempt" = "true" ]; then
    v2_disposition="exemption"
    v2_reason="no non-merge commit on '${integration_branch}' is attributable to the task, but the repository's specs/ tree is gitignored and all ${#LANDING_META_LIST[@]} reported path(s) lie under specs/, so no commit of any kind could ever carry this task's work; granted by attestation from the dispatch's own report, not by observation."
    echo "LANDING-EXEMPT task ${task_number} [V2 attribution]: ${v2_reason}" >&2
  else
    refuse 11 "V2 attribution" "no non-merge commit on '${integration_branch}' made at or after ${created} has a subject starting 'task ${task_number}:' or 'task ${task_number} phase '. Remedy: commit the task's work on '${integration_branch}' under the task's subject convention, then re-run."
  fi
fi

# --- V3: path set, and the end commit --------------------------------------------------------
declare -A path_seen=()
declare -A path_first_commit=()
paths=()
end_commit=""
for sha in "${own[@]}"; do
  touched_outside="false"
  while IFS= read -r -d '' p; do
    [ -n "$p" ] || continue
    in_territory "$p" && continue
    touched_outside="true"
    if [ -z "${path_seen[$p]:-}" ]; then
      path_seen[$p]=1
      path_first_commit[$p]="$sha"
      paths+=("$p")
    fi
  done < <(git diff-tree --root --no-commit-id --name-only -r -z "$sha" 2>/dev/null)
  [ "$touched_outside" = "true" ] && end_commit="$sha"
done
# Guarded fallback: own[-1] is a bad-subscript/unbound-variable error under `set -u` when own is
# empty (the V2 EXEMPTION path). end_commit correctly stays the empty string there (D5).
[ -n "$end_commit" ] || { [ "${#own[@]}" -gt 0 ] && end_commit="${own[-1]}"; }
if [ "${#paths[@]}" -gt 0 ]; then
  mapfile -t paths < <(printf '%s\n' "${paths[@]}" | LC_ALL=C sort)
fi

pass() { # <suffix>
  local end_display="${end_commit:0:12}"
  [ -n "$end_commit" ] || end_display="none"
  echo "LANDING-VERIFIED task ${task_number}: commits=${#own[@]} end=${end_display} paths=${#paths[@]} branch=${integration_branch}; $1" >&2
  exit 0
}

# --- Idempotence -----------------------------------------------------------------------------
existing="$(proof_for_task)"
if [ -n "$existing" ]; then
  existing_end="$(printf '%s' "$existing" | jq -r '.end_commit // empty' 2>/dev/null || true)"
  existing_paths="$(printf '%s' "$existing" | jq -r '(.paths // []) | length' 2>/dev/null || echo 1)"
  if [ "$existing_end" = "$end_commit" ] \
     || { [ "${#paths[@]}" -eq 0 ] && [ "$existing_paths" = "0" ]; }; then
    pass "a landing proof is already recorded for this end commit (no-op)."
  fi
fi

# --- V4: blob equality between the tip and the end commit ------------------------------------
v4_disposition="blob_equality"
v4_path_dispositions="{}"
if [ "${#paths[@]}" -eq 0 ]; then
  v4_reason="the task's path set is empty, so V4 holds vacuously."
else
  v4_reason="every path of the task's set is blob-identical between the tip of '${integration_branch}' and the task's end commit ${end_commit:0:12}."
fi
# v4_path_intact <path> -- 0 when every net-added line of the task's own diff over <path>, from
# the parent of the task's first commit touching it through $end_commit, is present verbatim in
# the blob at $tip (grep -qxF: full-line match only). An empty net-added-line set is vacuously
# intact -- the task contributed nothing there to lose.
#
# NO BLOB CONTENT IS EVER PASSED AS AN ARGV ELEMENT. An earlier form tested each added line with
# `grep -qxF -- "$added"`, which dies with "Argument list too long" for any line longer than
# Linux's per-argument MAX_ARG_STRLEN (measured 131,072 bytes on this machine, independent of
# ARG_MAX), and whose nonzero status was then silently read as "not intact". A single-line
# generated artifact -- the motivating case was one line of 789,386 bytes -- was therefore
# reported as having lost the task's content for a reason with nothing to do with its content.
# Both sides now go through files: one `grep -qxFvf <tip> <added>` pass prints a line (exit 0)
# exactly when some added line has NO full-line match at the tip, so the verdict inverts to this
# function's own return. That verdict is identical to the per-line loop's for every input; only
# the long-line failure mode is gone.
v4_path_intact() {
  local p="$1" first_sha parent_sha line added tip_file added_file rc
  first_sha="${path_first_commit[$p]:-}"
  [ -n "$first_sha" ] || return 1
  parent_sha="$(g rev-parse -q --verify "${first_sha}^" 2>/dev/null || true)"
  [ -n "$parent_sha" ] || parent_sha="$EMPTY_TREE"
  tip_file="$(mktemp)" || return 1
  added_file="$(mktemp)" || { rm -f "$tip_file"; return 1; }
  g show "${tip}:${p}" > "$tip_file" 2>/dev/null || true
  while IFS= read -r line; do
    case "$line" in
      '+++'*) continue ;;
      '+'*) added="${line#+}" ;;
      *) continue ;;
    esac
    [ -n "$added" ] || continue
    printf '%s\n' "$added" >> "$added_file"
  done < <(g diff --no-renames "$parent_sha" "$end_commit" -- "$p" 2>/dev/null)
  if grep -qxFvf "$tip_file" "$added_file" 2>/dev/null; then
    rc=1
  else
    rc=0
  fi
  rm -f "$tip_file" "$added_file"
  return "$rc"
}

# landing_task_dir -- memoized: the task's own specs/{NNN}_{SLUG}/ directory, or the empty string
# when it cannot be resolved. Called first by V4's pinned-anchor disposition below and again by
# the proof's phase block; only the first call does any work.
LANDING_TASK_DIR_RESOLVED="false"
LANDING_TASK_DIR=""
landing_task_dir() {
  if [ "$LANDING_TASK_DIR_RESOLVED" != "true" ]; then
    LANDING_TASK_DIR_RESOLVED="true"
    [ -n "$project_name" ] && LANDING_TASK_DIR="$(task_lookup_dir "$task_number" "$project_name" "$PROJECT_ROOT" 2>/dev/null || true)"
  fi
  printf '%s' "$LANDING_TASK_DIR"
}

# v4_pinned_anchor <path> -- 0 when the task's OWN recorded pin for <path> still verifies. Scans
# every JSON file under the task's own specs/{NNN}_{SLUG}/ tree for an object carrying ALL THREE
# of `commit`, `content_sha256`, and some key whose string value equals <path>; for each match,
# re-retrieves `git show <commit>:<path>` and requires its sha256 to equal the recorded
# `content_sha256`. Requiring all three in ONE object is what keeps an unrelated JSON object in
# the task's directory from matching, and recomputing the hash is what keeps the pin checked
# rather than trusted. An ordinary clobbered file has no pin, so this disposition cannot forgive
# one. `sha256sum` missing fails the predicate, which forgives nothing.
v4_pinned_anchor() {
  local p="$1" td jf pin pin_commit pin_hash actual tmpf
  command -v sha256sum >/dev/null 2>&1 || return 1
  td="$(landing_task_dir)"
  [ -n "$td" ] && [ -d "$td" ] || return 1
  while IFS= read -r jf; do
    [ -n "$jf" ] && [ -f "$jf" ] || continue
    while IFS= read -r pin; do
      [ -n "$pin" ] || continue
      pin_commit="$(printf '%s' "$pin" | jq -r '.commit // empty' 2>/dev/null || true)"
      pin_hash="$(printf '%s' "$pin" | jq -r '.content_sha256 // empty' 2>/dev/null || true)"
      [ -n "$pin_commit" ] && [ -n "$pin_hash" ] || continue
      tmpf="$(mktemp)" || continue
      if g show "${pin_commit}:${p}" > "$tmpf" 2>/dev/null; then
        actual="$(sha256sum "$tmpf" 2>/dev/null | awk '{print $1}')"
        if [ -n "$actual" ] && [ "$actual" = "$pin_hash" ]; then
          rm -f "$tmpf"
          return 0
        fi
      fi
      rm -f "$tmpf"
    done < <(jq -c --arg p "$p" '
      [.. | objects
       | select(has("commit") and has("content_sha256"))
       | select([to_entries[] | select(.value == $p)] | length > 0)][]' "$jf" 2>/dev/null || true)
  done < <(find "$td" -type f -name '*.json' 2>/dev/null)
  return 1
}

# landing_load_generator_owned -- memoized, fail-open read of the repository's own
# `generator_owned_paths` declaration from `.claude-extensions.json` (project root, outside
# `.claude/**`; see context/standards/repo-level-declarations.md). Every absence condition -- no
# file, unparseable JSON, an absent key, a non-array value, a non-string or empty member --
# contributes nothing, so a repository that declares nothing behaves exactly as it did before
# this reader existed. The reader is inline here rather than in a library because this is its one
# consumer; the declaration itself is shared, the reader is not.
LANDING_GOP_LOADED="false"
LANDING_GOP=()
landing_load_generator_owned() {
  [ "$LANDING_GOP_LOADED" = "true" ] && return 0
  LANDING_GOP_LOADED="true"
  local decl_file="${PROJECT_ROOT}/.claude-extensions.json" glob
  [ -f "$decl_file" ] || return 0
  jq -e . "$decl_file" >/dev/null 2>&1 || return 0
  while IFS= read -r glob; do
    [ -n "$glob" ] && LANDING_GOP+=("$glob")
  done < <(jq -r '
    (.generator_owned_paths // [])
    | (if (type == "array") then . else [] end)
    | .[] | select(type == "string") | select(length > 0)' "$decl_file" 2>/dev/null || true)
  return 0
}

# v4_generator_owned <path> -- 0 when <path> matches a glob of the repository's declared
# `generator_owned_paths`. This establishes only that the repository has SAID a generator owns
# the path; on its own it forgives nothing, and the caller pairs it with v4_structure_survived
# below. The declaration is a statement of fact about the repository, recomputed from the
# repository's own file at verification time -- not a grant, and not keyed on a path name inside
# this script.
v4_generator_owned() {
  local p="$1" glob
  landing_load_generator_owned
  [ "${#LANDING_GOP[@]}" -gt 0 ] || return 1
  for glob in "${LANDING_GOP[@]}"; do
    # shellcheck disable=SC2254  # the declared value IS a glob; matching it is the point
    case "$p" in $glob) return 0 ;; esac
  done
  return 1
}

# v4_structure_survived <path> -- 0 when <path> parses as JSON at BOTH $end_commit and $tip and
# every structural leaf POINTER present in the task's version is still present at the tip.
# Leaf-POINTER presence, never leaf-VALUE equality: measured against the motivating corpus, a
# library-wide regeneration moved exactly one value (a certificate's own self-digest) while
# dropping zero of 11,866 pointers, so a value-equality rule would still have refused a
# regeneration that lost nothing. A truncated or emptied artifact loses pointers and is refused.
# A path that does not parse as JSON at both ends fails this predicate: the structural rule
# covers JSON only, and widening it to further structured formats waits for a path that needs it.
v4_structure_survived() {
  local p="$1" a b rc
  command -v python3 >/dev/null 2>&1 || return 1
  a="$(mktemp)" || return 1
  b="$(mktemp)" || { rm -f "$a"; return 1; }
  if g show "${end_commit}:${p}" > "$a" 2>/dev/null && g show "${tip}:${p}" > "$b" 2>/dev/null; then
    python3 -I - "$a" "$b" <<'PYEOF'
import json
import sys


def leaves(node, prefix, out):
    """Every structural leaf pointer of `node`, in RFC-6901-ish form.

    An empty object and an empty list are leaves themselves: dropping their contents entirely
    must be visible as a lost pointer rather than silently equal.
    """
    if isinstance(node, dict):
        if not node:
            out.add(prefix + "/{}")
            return
        for k, v in node.items():
            token = str(k).replace("~", "~0").replace("/", "~1")
            leaves(v, prefix + "/" + token, out)
    elif isinstance(node, list):
        if not node:
            out.add(prefix + "/[]")
            return
        for i, v in enumerate(node):
            leaves(v, prefix + "/" + str(i), out)
    else:
        out.add(prefix)


try:
    with open(sys.argv[1], encoding="utf-8") as f:
        old = json.load(f)
    with open(sys.argv[2], encoding="utf-8") as f:
        new = json.load(f)
except Exception:
    sys.exit(1)

old_leaves = set()
new_leaves = set()
leaves(old, "", old_leaves)
leaves(new, "", new_leaves)
sys.exit(0 if old_leaves <= new_leaves else 1)
PYEOF
    rc=$?
  else
    rc=1
  fi
  rm -f "$a" "$b"
  return "$rc"
}

# v4_disposition_for <path> -- the name of the disposition that forgives <path>'s divergence, or
# nothing when none does. The precedence is fixed and ordered weakest-forgiveness-first: the
# existing line-survival exemption, then the task's own verified pin, then the repository's own
# declaration corroborated by structural survival.
v4_disposition_for() {
  local p="$1"
  if v4_path_intact "$p"; then printf 'exemption'; return 0; fi
  if v4_pinned_anchor "$p"; then printf 'pinned_anchor'; return 0; fi
  if v4_generator_owned "$p" && v4_structure_survived "$p"; then
    printf 'generated_path'
    return 0
  fi
  return 1
}
if [ "${#paths[@]}" -gt 0 ]; then
  mismatched=()
  while IFS= read -r -d '' p; do
    [ -n "$p" ] && mismatched+=("$p")
  done < <(g diff --no-renames --name-only -z "$end_commit" "$tip" -- "${paths[@]}" 2>/dev/null)
  if [ "${#mismatched[@]}" -gt 0 ]; then
    detail=""
    intact="true"
    unforgiven=""
    # RANK: the weakest (most forgiving) disposition any diverged path needed. The recorded
    # `v4.disposition` is that one, because it is the strongest claim the proof can honestly
    # make about the whole set; `v4.path_dispositions` carries the per-path detail beside it.
    v4_rank=0
    v4_path_dispositions="{}"
    for p in "${mismatched[@]}"; do
      offenders="$(g log --format='%h %s' "${end_commit}..${tip}" -- "$p" 2>/dev/null | paste -sd';' - | sed 's/;/; /g')"
      detail="${detail:+${detail} | }${p} <- ${offenders:-no commit found}"
      if p_disp="$(v4_disposition_for "$p")"; then
        case "$p_disp" in
          exemption) [ "$v4_rank" -ge 1 ] || v4_rank=1 ;;
          pinned_anchor) [ "$v4_rank" -ge 2 ] || v4_rank=2 ;;
          generated_path) v4_rank=3 ;;
        esac
        v4_path_dispositions="$(jq -c --arg k "$p" --arg v "$p_disp" '. + {($k): $v}' \
          <<<"$v4_path_dispositions" 2>/dev/null || printf '%s' "$v4_path_dispositions")"
      else
        intact="false"
        unforgiven="${unforgiven:+${unforgiven}, }${p}"
      fi
    done
    if [ "$intact" = "true" ]; then
      case "$v4_rank" in
        3) v4_disposition="generated_path" ;;
        2) v4_disposition="pinned_anchor" ;;
        *) v4_disposition="exemption" ;;
      esac
      v4_reason="${#mismatched[@]} path(s) differ from the task's end commit ${end_commit:0:12}, and each is forgiven by a V4 disposition recomputed at verification time (per-path: $(printf '%s' "$v4_path_dispositions")): ${detail}"
      echo "LANDING-EXEMPT task ${task_number} [V4 blob equality]: ${#mismatched[@]} path(s) of the task differ between the tip of '${integration_branch}' and the task's end commit ${end_commit:0:12}, but each was verified represented at the tip by disposition $(printf '%s' "$v4_path_dispositions"): ${detail}." >&2
    fi
    [ "$intact" = "true" ] ||
    refuse 12 "V4 blob equality" "${#mismatched[@]} path(s) of the task differ between the tip of '${integration_branch}' and the task's end commit ${end_commit:0:12}, changed afterwards by: ${detail}. Of those, no V4 disposition covers: ${unforgiven}. No ref was changed. Remedy: reconcile the named commit(s) with the task's work in a new commit under the task's subject convention, then re-run."
  fi
fi

# --- V5: nothing left behind -----------------------------------------------------------------
reported=()
source_store_commits="[]"
if [ -n "$meta_file" ] && [ -f "$meta_file" ]; then
  # landing_parse_meta is memoized: this is its first call on the ordinary (non-exempt) path,
  # and a cheap no-op here when V2's exemption attempt above already called it. V5 filters the
  # same normalized-but-unfiltered list by in_territory and path_seen -- its own filtering pass,
  # unchanged from before this function existed (Decision D2).
  landing_parse_meta
  for p in "${LANDING_META_LIST[@]}"; do
    in_territory "$p" && continue
    [ -n "${path_seen[$p]:-}" ] && continue
    reported+=("$p")
  done
  source_store_commits="$(jq -c '
    [(.source_store_commits // [])[]? | select(type == "object")
     | {repository: (.repository // null), commit: (.commit // null)}]' "$meta_file" 2>/dev/null || echo '[]')"
  [ -n "$source_store_commits" ] || source_store_commits="[]"
fi
v5_spec=()
[ "${#paths[@]}" -gt 0 ] && v5_spec+=("${paths[@]}")
[ "${#reported[@]}" -gt 0 ] && v5_spec+=("${reported[@]}")
if [ "${#v5_spec[@]}" -gt 0 ]; then
  left="$(g status --porcelain --untracked-files=all -- "${v5_spec[@]}" 2>/dev/null || true)"
  if [ -n "$left" ]; then
    count="$(printf '%s\n' "$left" | grep -c . || true)"
    listed="$(printf '%s\n' "$left" | sed 's/^...//' | paste -sd, - | sed 's/,/, /g')"
    refuse 13 "V5 nothing left behind" "${count} path(s) differ between the working tree and the tip of '${integration_branch}': ${listed}. That work is on disk and in no commit. Remedy: commit each path under the task's subject convention ('task ${task_number}: ...'), or revert it, then re-run."
  fi
fi

[ "$check_only" = "true" ] && pass "check only, no proof written."

# --- The proof -------------------------------------------------------------------------------
if [ -z "$record" ]; then
  pass "no batch record lists this task, so no landing proof was recorded."
fi

# shared_paths: paths of the set that a commit outside the task also touched between the
# task's first attributed commit and its end commit.
declare -A own_set=()
for sha in "${own[@]}"; do own_set[$sha]=1; done
shared=()
if [ "${#paths[@]}" -gt 0 ]; then
  declare -A shared_seen=()
  current=""
  while IFS= read -r line; do
    case "$line" in
      @*) current="${line#@}" ;;
      "") ;;
      *)
        if [ -n "$current" ] && [ -z "${own_set[$current]:-}" ] && [ -z "${shared_seen[$line]:-}" ]; then
          shared_seen[$line]=1
          shared+=("$line")
        fi
        ;;
    esac
  done < <(g log --no-merges --no-renames --format='@%H' --name-only "${own[0]}..${end_commit}" -- "${paths[@]}" 2>/dev/null)
fi

# phases: the completed phase headings of the task's newest plan file.
phases="[]"
task_dir="$(landing_task_dir)"
plan_file=""
if [ -n "$task_dir" ] && [ -d "${task_dir}/plans" ]; then
  plan_file="$(find "${task_dir}/plans" -maxdepth 1 -type f -name '*.md' 2>/dev/null | LC_ALL=C sort | tail -n 1)"
fi
if [ -n "$plan_file" ] && [ -f "$plan_file" ]; then
  phases="$(grep -E "$PHASE_HEADING_DONE_ERE" "$plan_file" 2>/dev/null \
    | sed -E 's/^### Phase ([0-9]+(\.[0-9]+)?): (.*)[[:space:]]\[[A-Z ]+\][[:space:]]*$/\1\t\3/' \
    | jq -R -s -c 'split("\n") | map(select(length > 0) | split("\t") | {phase: .[0], name: (.[1] // "")})' \
      2>/dev/null || echo '[]')"
  [ -n "$phases" ] || phases="[]"
fi

json_array() { # <items...> -- a JSON array of strings
  if [ $# -eq 0 ]; then echo '[]'; else printf '%s\n' "$@" | jq -R . | jq -s -c .; fi
}

proof="$(jq -n -c \
  --argjson task "$task_number" --arg session "$session_id" \
  --arg landed "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg branch "$integration_branch" \
  --argjson commits "$(json_array "${own[@]}")" --arg end "$end_commit" --arg tip "$tip" \
  --argjson paths "$(json_array "${paths[@]}")" --argjson shared "$(json_array "${shared[@]}")" \
  --argjson phases "$phases" --argjson ssc "$source_store_commits" \
  --arg v2d "$v2_disposition" --arg v2r "$v2_reason" \
  --arg v4d "$v4_disposition" --arg v4r "$v4_reason" --argjson v4p "$v4_path_dispositions" \
  '{task_number: $task, session_id: $session, landed_at: $landed, integration_branch: $branch,
    commits: $commits, end_commit: $end, tip_at_verification: $tip, paths: $paths,
    shared_paths: $shared, phases: $phases, source_store_commits: $ssc,
    v2: {disposition: $v2d, reason: $v2r},
    v4: {disposition: $v4d, reason: $v4r, path_dispositions: $v4p}}' 2>/dev/null || true)"

appended=""
[ -n "$proof" ] && appended="$(batch_admission_append_landing_proof "$record" "$proof")"
if [ "$appended" = "appended" ]; then
  pass "landing proof recorded in ${record#"$PROJECT_ROOT"/}."
fi
echo "WARNING: [${ME}] the predicate passed for task ${task_number} but its landing proof could not be written to ${record#"$PROJECT_ROOT"/}." >&2
pass "no landing proof was recorded."
