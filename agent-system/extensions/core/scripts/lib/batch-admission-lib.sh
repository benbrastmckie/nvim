#!/usr/bin/env bash
# batch-admission-lib.sh - Single home of orchestration admission: the readers for the two
# repo-level declarations `integration_branch` and `worktree_isolation`, the admission predicate
# that decides whether an /orchestrate invocation may proceed, the writer of the one batch
# record an admitted invocation leaves under the primary tree's state directory, and the two
# record accessors the landing mechanism uses (lookup by member task, proof append). See
# context/standards/repo-level-declarations.md's "The integration_branch Declaration" and "The
# worktree_isolation Declaration" sections for the schema, and
# context/standards/orchestrator-runtime-files.md's "The batch record" section for the record.
#
# Sourced (never executed), safe under a caller's `set -euo pipefail`:
#   - Sets no shell options -- sourcing this file never changes the caller's error handling.
#   - Never calls `exit` -- every public function returns 0 and reports through stdout or the
#     BATCH_ADMISSION_* result variables. The caller decides what a refusal does.
#   - Internal helpers are prefixed `_bal_`; the public surface is `batch_admission_*` plus the
#     two constants below.
#
# Public surface:
#
#   BATCH_ADMISSION_STATE_TERRITORY  array constant: the repository-root-relative paths whose
#       tracked dirt never refuses an invocation.
#   BATCH_ADMISSION_ISOLATION_WORK   the name of the work that implements `worktree_isolation:
#       batch`, named in the refusal message.
#   BATCH_ADMISSION_DIRTY_WARNING    compact JSON warning object (or the empty string when there
#       is nothing to warn about), set by `batch_admission_evaluate`. See that function's own
#       doc block below for the object's shape and the first-cycle/replay distinction.
#
#   batch_admission_worktree_isolation <project_root>
#       Prints `off`, `batch`, or the raw unrecognised declared value (a string verbatim, any
#       other JSON type as its compact JSON text). Absent key, JSON null, missing `jq`, missing
#       or unparseable declarations file all print `off`.
#
#   batch_admission_integration_branch <project_root>
#       Prints the declared branch name, or nothing for undeclared, empty-string or non-string.
#
#   batch_admission_slice_plan_dir <project_root>
#       Prints the declared `slice_plan_dir` value (trailing slash stripped), or the documented
#       default `.slice-plans` for every absence/malformation case: no declarations file,
#       missing `jq`, key absent, key present but empty, or key present but not a string. Always
#       returns 0.
#
#   batch_admission_dirty_paths <project_root>
#       Prints, one per line, every tracked path outside the state territory that differs from
#       HEAD (staged or unstaged; untracked files never appear). Prints nothing when HEAD does
#       not resolve (an unborn branch) or the root is not a git work tree.
#
#   batch_admission_record_path <specs_dir> <session_id>
#       Prints the batch record's path (via runtime_batch_record_path when that resolver is
#       loaded, else the same string computed here).
#
#   batch_admission_evaluate <project_root> <specs_dir> <session_id> <dry_run> \
#                            [task_numbers_json] [orchestration_id]
#       The predicate. Sets:
#         BATCH_ADMISSION_VERDICT      `admit`, `skip` (not a git work tree), or `refuse`
#         BATCH_ADMISSION_REASON       on refuse: `isolation_unimplemented` or
#                                      `off_integration_branch`; else empty. `dirty_primary_tree`
#                                      is no longer a refusal reason -- see
#                                      BATCH_ADMISSION_DIRTY_WARNING below.
#         BATCH_ADMISSION_MESSAGE      on refuse: the operator-facing message; else empty
#         BATCH_ADMISSION_DIRTY_WARNING  on `admit`, when tracked dirt outside the state
#                                      territory is present: a compact JSON object
#                                      `{computed_at, first_cycle, replayed, count,
#                                      state_territory: [...], paths: [{path, cause}, ...]}`.
#                                      Empty string when there is nothing to warn about. Computed
#                                      fresh ONLY on the first cycle (no batch record yet for this
#                                      session) and persisted in that record's additive
#                                      `dirty_tree_warning` field; every later cycle reads it back
#                                      from the record verbatim, with `replayed` set to `true`,
#                                      and never re-reads the working tree for this purpose. The
#                                      per-path `cause` slot is populated by
#                                      `_bal_classify_path`/the known-writer table/the bounded git
#                                      lookup (layers 1-3); this function only allocates the slot.
#       On `admit` it writes the batch record when none exists for the session and <dry_run> is
#       not `true`. One named advisory goes to standard error when `integration_branch` is
#       undeclared, on the first cycle only. Nothing is ever written to standard output.
#
#   batch_admission_dirty_warning_render <warning_json> <audience>
#       The single home of the warning's prose, for `audience` in `{operator, dispatch}`. Prints
#       nothing for an empty or `null` <warning_json>. Otherwise prints the do-not-stage sentence
#       ("these paths were already modified before this dispatch began; this dispatch did not
#       create them; they must never be staged by this dispatch's own commits"), the
#       first-cycle-snapshot framing when `.replayed == true`, one line per dirty path (with its
#       layer 1/2/3 cause when Phase 3 has populated it), and a `/meta` follow-up suggestion for
#       any layer-2-attributed path. Composes with, never restates,
#       context/standards/git-staging-scope.md's under-stage direction and
#       rules/git-workflow.md's `git add -A` / glob-pathspec prohibitions, citing both by name.
#
#   batch_admission_present_verdict <project_root> <specs_dir> <session_id> [task_numbers_json]
#       Presentation-only wrapper for a batch-presenting surface (orchestrate-predispatch-
#       review.sh, orchestrate-suggest-next-batch.sh, lint-roadmap-batch-proposals.sh). Calls
#       batch_admission_evaluate with <dry_run> hardcoded "true" internally -- no `dry_run`
#       parameter exists, so no call site can write or pre-empt the live cycle's one batch
#       record. Prints the up-front refusal banner, or the warning render on an admit carrying
#       one, to STDOUT (this surface's own report channel); nothing on a clean admit.
#
#   _bal_refusal_message <project_root> <reason>
#       The single source of the `isolation_unimplemented` and `off_integration_branch` refusal
#       text, recomputing whatever state each reason needs from <project_root> rather than taking
#       it as arguments, so both the predicate (internal) and an early, session-free caller
#       (commands/orchestrate.md's pre-mint check) produce byte-identical wording.
#
#   batch_admission_record_for_task <specs_dir> <task_number> [all]
#       Prints the path of the batch record whose `task_numbers` lists <task_number>, the one
#       with the newest `admitted_at` when several do; with a third argument `all`, every such
#       record, newest first, one per line. Prints nothing when no record lists the task, the
#       batch directory is absent, or `jq` is missing. Unparseable records are passed over.
#
#   batch_admission_append_landing_proof <record_path> <proof_json>
#       Appends one element to the record's `landing_proofs` array, tmp-file-then-rename, and
#       prints `appended`. Prints nothing, with one named warning on standard error, when the
#       record is missing or unparseable, <proof_json> is not a JSON object, or the write
#       fails; the record is then byte-identical. Serialization is the caller's: the landing
#       mechanism calls this under the specs/.commit-lock mutex.
#
# Predicate order (each step only reached when the one before it did not decide):
#   1. `worktree_isolation` is neither absent nor `off`          -> refuse, isolation_unimplemented
#   2. <project_root> is not a git work tree                     -> skip
#   3. `integration_branch` undeclared                           -> advisory, admit
#   4. declared, and the checked-out branch differs or HEAD is
#      detached (tested every cycle)                             -> refuse, off_integration_branch
#   5. declared, no batch record for this session (the first
#      cycle), tracked dirt outside the state territory          -> admit, BATCH_ADMISSION_DIRTY_WARNING set
#   6. otherwise                                                 -> admit
#
# Step 5 is a WARNING, not a refusal: a dirty tree outside the state territory never refuses an
# invocation. It arms only where step 4 is reached (`integration_branch` declared) -- an
# undeclaring repository gets no dirty warning, matching the fail-open default it already gets
# for the branch test. The warning is computed once, on the first cycle, persisted in the batch
# record, and replayed verbatim (never re-derived from a fresh tree read) on every later cycle of
# the same invocation. See batch_admission_dirty_warning_render above.
#
# Step 1 is the one deliberate exception to the declarations surface's fail-open posture: a
# repository that declares a mode the system cannot honour is refused loudly, never run as if
# the mode were off. Absence stays fail-open at every step.
#
# The record's batch-branch name and absolute worktree path are not written here. They belong
# to the isolation-on path and arrive as one `isolation` object beside the fields this library
# writes -- an additive field write that changes no existing field.

[ -n "${_BATCH_ADMISSION_LIB_LOADED:-}" ] && return 0
_BATCH_ADMISSION_LIB_LOADED=1

# The state territory, exactly. Pinned against repo-level-declarations.md by
# tests/test-batch-admission-lib.sh; change both together.
BATCH_ADMISSION_STATE_TERRITORY=("specs" ".claude-extensions.json" ".memory")

BATCH_ADMISSION_ISOLATION_WORK="batch_worktree_creation_when_isolation_on"

BATCH_ADMISSION_VERDICT=""
BATCH_ADMISSION_REASON=""
BATCH_ADMISSION_MESSAGE=""
BATCH_ADMISSION_DIRTY_WARNING=""

# _bal_declared <project_root> <jq_filter> -- stdout: the filter's raw output over
# <project_root>/.claude-extensions.json, or nothing for every absence/cannot-parse case.
_bal_declared() {
  local root="$1" filter="$2" file
  file="${root}/.claude-extensions.json"
  [ -f "$file" ] || return 0
  command -v jq >/dev/null 2>&1 || return 0
  jq -r "$filter" "$file" 2>/dev/null || true
  return 0
}

batch_admission_worktree_isolation() {
  local root="${1:-.}" raw
  raw="$(_bal_declared "$root" '
    if (type == "object") and has("worktree_isolation") and (.worktree_isolation != null)
    then (.worktree_isolation | if type == "string" then "s:" + . else "j:" + tojson end)
    else "absent" end')"
  case "$raw" in
    ""|absent|s:off) echo "off" ;;
    s:batch) echo "batch" ;;
    s:*) printf '%s\n' "${raw#s:}" ;;
    j:*) printf '%s\n' "${raw#j:}" ;;
    *) echo "off" ;;
  esac
  return 0
}

batch_admission_integration_branch() {
  local root="${1:-.}"
  _bal_declared "$root" '
    if (type == "object") and ((.integration_branch | type) == "string")
       and (.integration_branch != "")
    then .integration_branch else empty end'
  return 0
}

# _bal_refusal_message <project_root> <reason> -- the single source of the
# `isolation_unimplemented` and `off_integration_branch` refusal text. Recomputes whatever each
# reason needs from <project_root> rather than taking it as arguments, so the predicate
# (internal) and an early, session-free caller produce byte-identical wording. Prints nothing
# for an unrecognised <reason>.
_bal_refusal_message() {
  local root="${1:-.}" reason="${2:-}" isolation shown declared_branch current_branch
  case "$reason" in
    isolation_unimplemented)
      isolation="$(batch_admission_worktree_isolation "$root")"
      if [ "$isolation" = "batch" ]; then
        echo "Admission refused: .claude-extensions.json declares worktree_isolation \"batch\", which is declared but not implemented. No worktree machinery exists; it is built by ${BATCH_ADMISSION_ISOLATION_WORK}. Remove the key or declare \"off\" to run in the primary working tree."
      else
        shown="$(_bal_declared "$root" '.worktree_isolation | tojson')"
        echo "Admission refused: .claude-extensions.json declares worktree_isolation ${shown:-$isolation}, which is not a recognised value. The live value is \"off\"; \"batch\" is declared but not implemented, pending ${BATCH_ADMISSION_ISOLATION_WORK}. Remove the key or declare \"off\" to run in the primary working tree."
      fi
      ;;
    off_integration_branch)
      declared_branch="$(batch_admission_integration_branch "$root")"
      current_branch="$(git -C "$root" symbolic-ref -q --short HEAD 2>/dev/null || true)"
      if [ -n "$current_branch" ]; then
        echo "Admission refused: the primary working tree is on branch '${current_branch}', but .claude-extensions.json declares integration_branch '${declared_branch}'. Switch the primary tree to '${declared_branch}' before invoking /orchestrate."
      else
        echo "Admission refused: the primary working tree has a detached HEAD, but .claude-extensions.json declares integration_branch '${declared_branch}'. Switch the primary tree to '${declared_branch}' before invoking /orchestrate."
      fi
      ;;
  esac
  return 0
}

# batch_admission_dirty_warning_render <warning_json> <audience> -- see the function's own doc
# block near the top of this file. Prints nothing for an empty or "null" <warning_json>.
batch_admission_dirty_warning_render() {
  local warning="${1:-}" audience="${2:-operator}" count computed_at replayed lead snap
  [ -n "$warning" ] && [ "$warning" != "null" ] || return 0
  command -v jq >/dev/null 2>&1 || return 0
  count="$(printf '%s' "$warning" | jq -r '.count // 0' 2>/dev/null)"
  computed_at="$(printf '%s' "$warning" | jq -r '.computed_at // ""' 2>/dev/null)"
  replayed="$(printf '%s' "$warning" | jq -r '.replayed // false' 2>/dev/null)"
  if [ "$audience" = "dispatch" ]; then
    lead="WARNING: ${count} tracked path(s) outside the state territory were already modified before this dispatch began. This dispatch did not create them, and this dispatch's own commits must never stage them -- see context/standards/git-staging-scope.md's under-stage-not-over-stage direction and rules/git-workflow.md's \`git add -A\` / glob-pathspec prohibitions."
  else
    lead="WARNING: ${count} tracked path(s) outside the state territory were already modified before this invocation began. This invocation did not create them, and no dispatch it composes may stage them in its own commits -- see context/standards/git-staging-scope.md's under-stage-not-over-stage direction and rules/git-workflow.md's \`git add -A\` / glob-pathspec prohibitions."
  fi
  if [ "$replayed" = "true" ]; then
    snap=" This is the snapshot computed at the start of this invocation's first cycle (${computed_at}); it is replayed verbatim on this later cycle, not re-derived from a fresh tree read."
  else
    snap=""
  fi
  echo "${lead}${snap}"
  printf '%s' "$warning" | jq -r '.paths[]? |
    "  - " + .path +
    " [" + (.cause.layer1 // "unknown") + "]" +
    (if (.cause.layer1_remedy // "") != "" then " -- " + .cause.layer1_remedy else "" end) +
    (
      if (.cause.layer2_writer // "") != "" then " (written by " + .cause.layer2_writer + ")"
      elif (.cause.layer3_commit // "") != "" then " (last touched by commit " + .cause.layer3_commit + ")"
      else " (no attribution)"
      end
    )
  ' 2>/dev/null
  printf '%s' "$warning" | jq -r '.paths[]? | select((.cause.layer2_suggestion // "") != "") | .cause.layer2_suggestion' 2>/dev/null
  return 0
}

# The documented default for the slice_plan_dir declaration (D2 of the task record that added
# it): repo-root-relative, outside specs/ entirely, so it is discoverable even in a repository
# where specs/ is wholly or partly gitignored.
_BAL_SLICE_PLAN_DIR_DEFAULT=".slice-plans"

batch_admission_slice_plan_dir() {
  local root="${1:-.}" raw
  raw="$(_bal_declared "$root" '
    if (type == "object") and ((.slice_plan_dir | type) == "string")
       and (.slice_plan_dir != "")
    then .slice_plan_dir else empty end')"
  if [ -z "$raw" ]; then
    raw="$_BAL_SLICE_PLAN_DIR_DEFAULT"
  fi
  raw="${raw%/}"
  printf '%s\n' "$raw"
  return 0
}

# batch_admission_landing_lines <root> -- the landing_lines repo-level declaration reader.
# Echoes the declared array as compact JSON on ONE line when at least one entry survives
# validation; echoes NOTHING for every absence shape -- no `landing_lines` key, no file, no
# `jq`, an empty array -- and for a declaration that validates no entry at all. Every downstream
# per-line conjunct (milestone-maturity-lib.sh's milestone_landed_on_every_line) treats "nothing
# echoed" as SKIPPED, never as an empty set evaluated vacuously true or false -- this is what
# keeps an undeclaring repository's close/render behaviour unaffected, matching
# batch_admission_slice_plan_dir's own fail-open posture just above (default value, never a
# refusal) and _bal_declared's own absence handling (missing file, missing jq, unparsable JSON
# all fall through to empty) at the base of every reader in this file.
#
# ENTRY SHAPE, as declared:
#   { "id", "remote", "branch", "mode": <mode> | [<mode>, ...], "source"?: <another line's id> }
# where <mode> is `pr`, `squash` or `stack`. A line is a BRANCH: `mode` lists every mode this
# branch is the declared target of, so one branch serving both modes is ONE entry with ONE `id`,
# and counts once in the closing quantifier.
#
# ENTRY SHAPE, as echoed: the declared entry with two keys normalized --
#   `modes`  the canonical list: each member canonicalized "stack" -> "squash" (the same
#            canonicalization ss_check_landing_mode applies on read), declared order kept,
#            duplicates removed. A single-string `mode` yields a one-member list.
#   `mode`   the first member of `modes` -- the mode a bare `/slice` resolves for this line, and
#            the one key every consumer that predates `modes` reads.
# Every other key, `source` included, is passed through VERBATIM. `source` is neither resolved
# nor validated here: a mistyped source must not drop its line from the closing quantifier, and
# must not silently read as "no source" either, so the refusal belongs to the one consumer that
# acts on it (`/slice`'s target resolution).
#
# A DROPPED ENTRY -- missing/empty `id` or `branch`, a non-string `remote`, a `mode` that is
# neither one of the three modes nor a non-empty list of them, or an entry repeating an earlier
# surviving entry's `id` or its `(remote, branch)` pair -- is dropped on its own with a named
# stderr warning, never discarding the whole declared array for one bad entry (a repository with
# one good line and one typo'd line keeps the good line working). The repeat rule is what
# enforces "one branch, one line": the FIRST entry naming an id or a branch is the line.
batch_admission_landing_lines() {
  local root="${1:-.}" raw count idx entry verdict
  local kept='[]'
  raw="$(_bal_declared "$root" '
    if (type == "object") and has("landing_lines") and ((.landing_lines | type) == "array")
    then (.landing_lines | tojson) else empty end')"
  [ -n "$raw" ] || return 0

  count="$(printf '%s' "$raw" | jq 'length' 2>/dev/null)"
  case "$count" in
  '' | *[!0-9]*) return 0 ;;
  esac
  [ "$count" -gt 0 ] || return 0

  idx=0
  while [ "$idx" -lt "$count" ]; do
    entry="$(printf '%s' "$raw" | jq -c ".[$idx]" 2>/dev/null)"
    # One jq pass names the verdict: "ok", or the reason this entry is dropped.
    verdict="$(printf '%s' "$entry" | jq -r --argjson kept "$kept" '
      def is_mode: (type == "string") and (. == "pr" or . == "squash" or . == "stack");
      if (type != "object") then "not an object"
      elif (((.id? // "") | type) != "string") or ((.id? // "") == "") then "id missing or empty"
      elif (((.remote? // "") | type) != "string") then "remote is not a string"
      elif (((.branch? // "") | type) != "string") or ((.branch? // "") == "")
      then "branch missing or empty"
      elif ((.mode? | is_mode)
            or (((.mode? | type) == "array") and ((.mode | length) > 0) and (.mode | all(is_mode)))
            | not)
      then "mode is neither pr/squash/stack nor a non-empty list of them"
      elif (.id as $i | $kept | any(.id == $i)) then "repeats an earlier entry'"'"'s id"
      elif ((.remote? // "") as $r | .branch as $b
            | $kept | any((.remote // "") == $r and .branch == $b))
      then "repeats an earlier entry'"'"'s (remote, branch)"
      else "ok" end' 2>/dev/null)"
    if [ "$verdict" = "ok" ]; then
      kept="$(printf '%s' "$entry" | jq -c --argjson kept "$kept" '
        ((if (.mode | type) == "array" then .mode else [.mode] end)
         | map(if . == "stack" then "squash" else . end)
         | reduce .[] as $m ([]; if index($m) == null then . + [$m] else . end)) as $modes
        | $kept + [. + {mode: $modes[0], modes: $modes}]')"
    else
      echo "WARNING: batch_admission_landing_lines: dropping malformed landing_lines[${idx}] entry (${verdict:-unreadable}; an entry requires a non-empty string id and branch, a string remote, a mode that is pr/squash/stack or a non-empty list of them, and an id and (remote, branch) pair no earlier entry carries): ${entry}" >&2
    fi
    idx=$((idx + 1))
  done

  [ "$kept" != "[]" ] || return 0
  printf '%s\n' "$kept"
  return 0
}

_bal_is_work_tree() {
  local root="$1"
  command -v git >/dev/null 2>&1 || return 1
  [ "$(git -C "$root" rev-parse --is-inside-work-tree 2>/dev/null || true)" = "true" ]
}

batch_admission_dirty_paths() {
  local root="${1:-.}" member
  local -a spec=(".")
  _bal_is_work_tree "$root" || return 0
  git -C "$root" rev-parse -q --verify 'HEAD^{commit}' >/dev/null 2>&1 || return 0
  for member in "${BATCH_ADMISSION_STATE_TERRITORY[@]}"; do
    spec+=(":(exclude)${member}")
  done
  git -C "$root" diff --name-only -z HEAD -- "${spec[@]}" 2>/dev/null | tr '\0' '\n' || true
  return 0
}

batch_admission_record_path() {
  local specs_dir="$1" session_id="$2"
  if declare -F runtime_batch_record_path >/dev/null 2>&1; then
    runtime_batch_record_path "$specs_dir" "$session_id"
  else
    echo "${specs_dir}/.orchestration/batch/${session_id}.json"
  fi
  return 0
}

batch_admission_record_for_task() {
  local specs_dir="${1:-}" task_number="${2:-}" mode="${3:-}" dir file listing
  [ -n "$specs_dir" ] || return 0
  case "$task_number" in ''|*[!0-9]*) return 0 ;; esac
  command -v jq >/dev/null 2>&1 || return 0
  dir="$(dirname "$(batch_admission_record_path "$specs_dir" "x")")"
  [ -d "$dir" ] || return 0
  listing="$(
    for file in "$dir"/*.json; do
      [ -f "$file" ] || continue
      jq -r --argjson n "$task_number" --arg f "$file" '
        if (type == "object") and ((.task_numbers // []) | type == "array")
           and ((.task_numbers // []) | index($n) != null)
        then "\(.admitted_at // "")\t\($f)" else empty end' "$file" 2>/dev/null || true
    done | LC_ALL=C sort -r | cut -f2-
  )"
  [ -n "$listing" ] || return 0
  if [ "$mode" = "all" ]; then
    printf '%s\n' "$listing"
  else
    printf '%s\n' "$listing" | head -n 1
  fi
  return 0
}

batch_admission_append_landing_proof() {
  local record="${1:-}" proof="${2:-}" tmp
  command -v jq >/dev/null 2>&1 || return 0
  if [ -z "$record" ] || [ ! -f "$record" ]; then
    echo "WARNING: batch-admission-lib.sh: no batch record at '${record}'; no landing proof appended." >&2
    return 0
  fi
  if ! printf '%s' "$proof" | jq -e 'type == "object"' >/dev/null 2>&1; then
    echo "WARNING: batch-admission-lib.sh: landing proof is not a JSON object; nothing appended to ${record}." >&2
    return 0
  fi
  tmp="${record}.tmp.$$"
  if jq --argjson proof "$proof" \
      'if type == "object" then .landing_proofs = ((.landing_proofs // []) + [$proof])
       else error("not an object") end' "$record" > "$tmp" 2>/dev/null \
     && mv -f "$tmp" "$record" 2>/dev/null; then
    echo "appended"
    return 0
  fi
  rm -f "$tmp" 2>/dev/null || true
  echo "WARNING: batch-admission-lib.sh: could not append a landing proof to ${record}." >&2
  return 0
}

# _bal_write_record <project_root> <record_path> <session_id> <task_numbers_json>
#                   <orchestration_id> <branch> <declared: true|false> <isolation>
#                   <dirty_tree_warning_json: object|empty>
# Tmp-file-then-rename; creates the record's directory on demand. A failure to write is a named
# warning on standard error, never a refusal. <dirty_tree_warning_json> is persisted verbatim as
# the additive `dirty_tree_warning` field (null when empty) -- the first-cycle-computed warning
# that every later cycle of this session replays rather than re-derives.
_bal_write_record() {
  local root="$1" record="$2" session_id="$3" tasks_json="$4" orch_id="$5"
  local branch="$6" declared="$7" isolation="$8" dirty_warning_json="${9:-}"
  local tip dir tmp now
  command -v jq >/dev/null 2>&1 || return 0
  if [ -n "$branch" ] && [ "$declared" = "true" ]; then
    tip="$(git -C "$root" rev-parse -q --verify "refs/heads/${branch}^{commit}" 2>/dev/null || true)"
  else
    tip="$(git -C "$root" rev-parse -q --verify 'HEAD^{commit}' 2>/dev/null || true)"
  fi
  printf '%s' "$tasks_json" | jq -e 'type == "array"' >/dev/null 2>&1 || tasks_json="[]"
  if [ -z "$dirty_warning_json" ] || ! printf '%s' "$dirty_warning_json" | jq -e '.' >/dev/null 2>&1; then
    dirty_warning_json="null"
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  dir="$(dirname "$record")"
  if ! mkdir -p "$dir" 2>/dev/null; then
    echo "WARNING: batch-admission-lib.sh: could not create ${dir}; no batch record written." >&2
    return 0
  fi
  tmp="${record}.tmp.$$"
  # The warning object arrives on stdin, never as an argument: it grows with the number of dirty
  # paths, and a single argument over the kernel's per-string limit (128 KiB on Linux) makes the
  # exec itself fail.
  if printf '%s' "$dirty_warning_json" | jq \
      --arg session_id "$session_id" --arg orch_id "$orch_id" --argjson tasks "$tasks_json" \
      --arg admitted_at "$now" --arg branch "$branch" --arg declared "$declared" \
      --arg tip "$tip" --arg isolation "$isolation" \
      '. as $dirty_tree_warning | {
        schema: 1,
        session_id: $session_id,
        orchestration_id: (if $orch_id == "" then null else $orch_id end),
        task_numbers: $tasks,
        admitted_at: $admitted_at,
        integration_branch: (if $branch == "" then null else $branch end),
        integration_branch_declared: ($declared == "true"),
        integration_tip_at_cut: (if $tip == "" then null else $tip end),
        worktree_isolation: $isolation,
        dirty_tree_warning: $dirty_tree_warning,
        landing_proofs: []
      }' > "$tmp" 2>/dev/null && mv -f "$tmp" "$record" 2>/dev/null; then
    return 0
  fi
  rm -f "$tmp" 2>/dev/null || true
  echo "WARNING: batch-admission-lib.sh: could not write batch record ${record}." >&2
  return 0
}

# ── Three-layer cause guess for the dirty-tree warning ────────────────────────────────────────
# Layer 1 (_bal_classify_path): always runs, never fails, pure string work against already-
# loaded declarations. Prints TAB-separated `<class>\t<generic remedy>` for exactly one of
# `source-store`, `slice-plan-dir`, `repo-declaration`, `test`, `deliverable`, `unknown`.
_bal_classify_path() {
  local root="${1:-.}" path="${2:-}" slice_dir ext_dir rel base
  if [ "$(basename -- "$path")" = ".claude-extensions.json" ]; then
    printf 'repo-declaration\tA repo-level declaration file is dirty; review and commit the change, or revert it, before relying on any declaration it reads.\n'
    return 0
  fi
  slice_dir="$(batch_admission_slice_plan_dir "$root")"
  case "$path" in
    "${slice_dir}"/*)
      printf 'slice-plan-dir\tThis is the declared slice_plan_dir; commit the division plan here, or discard it, before relying on a clean primary tree.\n'
      return 0
      ;;
  esac
  while IFS= read -r ext_dir; do
    [ -n "$ext_dir" ] || continue
    rel="${ext_dir#"${root}"/}"
    [ -n "$rel" ] || continue
    case "$path" in
      "${rel}"/*)
        printf 'source-store\tAn uncommitted source-store edit under %s; commit it there, or discard it, before relying on a clean primary tree.\n' "$rel"
        return 0
        ;;
    esac
  done < <(_bal_declared "$root" '(.extensions // {}) | to_entries | map(.value.source_dir) | map(select(type=="string")) | .[]')
  base="$(basename -- "$path")"
  case "$base" in
    test-*.sh|test_*.lua|*_test.lua|*_spec.lua|*.spec.*)
      printf 'test\tAn uncommitted edit to a test file; commit it, or discard it, before relying on a clean primary tree.\n'
      return 0
      ;;
  esac
  case "$path" in
    */tests/*|*/test/*)
      printf 'test\tAn uncommitted edit under a tests directory; commit it, or discard it, before relying on a clean primary tree.\n'
      return 0
      ;;
  esac
  case "$path" in
    lua/*|after/*|ftplugin/*|docs/*|README.md|*.lua|*.vim|*.md|*.sh|*.nix|*.py)
      printf 'deliverable\tAn uncommitted edit to ordinary deliverable/source content; commit it, or discard it, before relying on a clean primary tree.\n'
      return 0
      ;;
  esac
  printf 'unknown\tNo specific shape matched this path; inspect it directly before relying on any automatic remedy.\n'
  return 0
}

# Layer 2 (_bal_known_writer_lookup): cheap, static, one-row lookup from a layer-1 classification
# to the agent-system surface that writes that shape without committing it. Prints TAB-separated
# `<writer label>\t<writer's source-store path>` for a match, nothing for a miss. A miss is
# normal, not an error -- the table's value is that it stays correct when empty, never that it
# stays complete. No scan, no discovery mechanism, no registration convention.
_bal_known_writer_lookup() {
  local class="${1:-}"
  case "$class" in
    slice-plan-dir)
      printf '/slice\tagent-system/extensions/git/commands/slice.md\n'
      ;;
    *) : ;;
  esac
  return 0
}

# Layer 3 (_bal_layer3_last_commits): strictly bounded, strictly optional. Exactly ONE `git log`
# invocation over the WHOLE dirty-path set -- never one call per path, never a retry, never an
# unbounded walk -- wrapped in `timeout` with a hard `--max-count`. Prints TAB-separated
# `<path>\t<commit sha>` for every path with a hit, in no particular order; a path with no hit
# (including every path, on a `timeout`/non-zero-exit/empty-output outcome) prints nothing for
# that path -- the normal empty result, never an error.
_bal_layer3_last_commits() {
  local root="${1:-.}"; shift
  [ "$#" -gt 0 ] || return 0
  command -v git >/dev/null 2>&1 || return 0
  command -v timeout >/dev/null 2>&1 || return 0
  local raw current="" line p
  raw="$(timeout 5 git -C "$root" log --max-count=50 --name-only --format='COMMIT:%H' -- "$@" 2>/dev/null)" || true
  [ -n "$raw" ] || return 0
  local -A seen=()
  while IFS= read -r line; do
    case "$line" in
      COMMIT:*) current="${line#COMMIT:}" ;;
      "") : ;;
      *)
        for p in "$@"; do
          if [ "$line" = "$p" ] && [ -z "${seen[$p]:-}" ]; then
            printf '%s\t%s\n' "$p" "$current"
            seen["$p"]=1
          fi
        done
        ;;
    esac
  done <<< "$raw"
  return 0
}

# _bal_compose_dirty_paths_json <root> <path...> -- runs all three layers over <path...> and
# returns the finished `paths` array for the warning object: one
# `{path, cause: {layer1, layer1_remedy, layer2_writer, layer2_suggestion, layer3_commit}}`
# element per path, in the given order. Exactly one `_bal_layer3_last_commits` call (hence
# exactly one `git log` subprocess) for the whole set, regardless of how many paths are given
# (R7). layer2_suggestion is populated ONLY when layer 2 matched (deliverable (d)): a path with
# no layer-2 attribution produces no suggestion at all.
_bal_compose_dirty_paths_json() {
  local root="${1:-.}"; shift
  [ "$#" -gt 0 ] || { echo "[]"; return 0; }
  local path class remedy writer writer_path l3row l3_commit suggestion rows=""
  local -A layer3_by_path=()
  while IFS=$'\t' read -r l3row l3_commit; do
    [ -n "$l3row" ] || continue
    layer3_by_path["$l3row"]="$l3_commit"
  done < <(_bal_layer3_last_commits "$root" "$@")
  for path in "$@"; do
    IFS=$'\t' read -r class remedy < <(_bal_classify_path "$root" "$path")
    writer=""; writer_path=""; suggestion=""
    IFS=$'\t' read -r writer writer_path < <(_bal_known_writer_lookup "$class")
    if [ -n "$writer" ]; then
      suggestion="SUGGESTED FOLLOW-UP: file a /meta task in the global source store (\$CLAUDE_AGENT_GLOBAL_ROOT, default ~/.config/nvim) so ${writer} commits its own output at ${writer_path} instead of leaving it uncommitted."
    fi
    rows="${rows}${path}"$'\t'"${class}"$'\t'"${remedy}"$'\t'"${writer}"$'\t'"${suggestion}"$'\t'"${layer3_by_path[$path]:-}"$'\n'
  done
  printf '%s' "$rows" | jq -R -s -c '
    split("\n") | map(select(length > 0)) | map(split("\t")) | map({
      path: .[0],
      cause: {
        layer1: .[1],
        layer1_remedy: .[2],
        layer2_writer: (.[3] // ""),
        layer2_suggestion: (.[4] // ""),
        layer3_commit: (.[5] // "")
      }
    })' 2>/dev/null || echo "[]"
  return 0
}

batch_admission_evaluate() {
  local root="${1:-.}" specs_dir="${2:-}" session_id="${3:-}" dry_run="${4:-false}"
  local tasks_json="${5:-[]}" orch_id="${6:-}"
  local isolation declared_branch current_branch record="" first_cycle="true"
  local dirty count computed_at territory_json paths_json

  BATCH_ADMISSION_VERDICT="admit"
  BATCH_ADMISSION_REASON=""
  BATCH_ADMISSION_MESSAGE=""
  BATCH_ADMISSION_DIRTY_WARNING=""

  # 1. Isolation mode. Needs no git; runs every cycle.
  isolation="$(batch_admission_worktree_isolation "$root")"
  if [ "$isolation" != "off" ]; then
    BATCH_ADMISSION_VERDICT="refuse"
    BATCH_ADMISSION_REASON="isolation_unimplemented"
    BATCH_ADMISSION_MESSAGE="$(_bal_refusal_message "$root" isolation_unimplemented)"
    return 0
  fi

  # 2. Not a git work tree: nothing below can be tested, and no record is written.
  if ! _bal_is_work_tree "$root"; then
    BATCH_ADMISSION_VERDICT="skip"
    return 0
  fi

  if [ -n "$specs_dir" ] && [ -n "$session_id" ]; then
    record="$(batch_admission_record_path "$specs_dir" "$session_id")"
    [ -f "$record" ] && first_cycle="false"
  fi

  declared_branch="$(batch_admission_integration_branch "$root")"
  current_branch="$(git -C "$root" symbolic-ref -q --short HEAD 2>/dev/null || true)"

  if [ -z "$declared_branch" ]; then
    # 3. Undeclared: one named advisory on the first cycle, neither refusal armed.
    if [ "$first_cycle" = "true" ]; then
      if [ -n "$current_branch" ]; then
        echo "ADVISORY: integration_branch is not declared in .claude-extensions.json; admission falls back to the checked-out branch '${current_branch}' and tests neither the branch nor the tree. Declare integration_branch to arm admission (see context/standards/repo-level-declarations.md)." >&2
      else
        echo "ADVISORY: integration_branch is not declared in .claude-extensions.json and HEAD is detached; admission tests neither the branch nor the tree. Declare integration_branch to arm admission (see context/standards/repo-level-declarations.md)." >&2
      fi
    fi
  else
    # 4. Branch test, every cycle. symbolic-ref (not rev-parse --abbrev-ref) so a detached HEAD
    #    reads as no branch rather than as the literal string "HEAD".
    if [ "$current_branch" != "$declared_branch" ]; then
      # shellcheck disable=SC2034  # result variable, read by the sourcing caller
      BATCH_ADMISSION_VERDICT="refuse"
      # shellcheck disable=SC2034  # result variable, read by the sourcing caller
      BATCH_ADMISSION_REASON="off_integration_branch"
      # shellcheck disable=SC2034  # result variable, read by the sourcing caller
      BATCH_ADMISSION_MESSAGE="$(_bal_refusal_message "$root" off_integration_branch)"
      return 0
    fi

    # 5. Dirty WARNING (never a refusal), first cycle only: computed fresh when no batch record
    #    exists yet for this session, then persisted; every later cycle of the same session
    #    reads it back from the record verbatim (never re-reading the working tree) and marks it
    #    replayed. A later cycle legitimately sees this invocation's own uncommitted work, which
    #    is exactly why the computation window stays first-cycle-only.
    if [ "$first_cycle" = "true" ]; then
      dirty="$(batch_admission_dirty_paths "$root")"
      if [ -n "$dirty" ]; then
        count="$(printf '%s\n' "$dirty" | grep -c . || true)"
        computed_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        territory_json="$(printf '%s\n' "${BATCH_ADMISSION_STATE_TERRITORY[@]}" | jq -R -s -c 'split("\n") | map(select(length>0))' 2>/dev/null)"
        local _dp
        local -a _dirty_arr=()
        while IFS= read -r _dp; do
          [ -n "$_dp" ] && _dirty_arr+=("$_dp")
        done <<< "$dirty"
        paths_json="$(_bal_compose_dirty_paths_json "$root" "${_dirty_arr[@]}")"
        if [ -n "$territory_json" ] && [ -n "$paths_json" ]; then
          # shellcheck disable=SC2034  # result variable, read by the sourcing caller
          # The paths array arrives on stdin, never as an argument: it grows with the number
          # of dirty paths, and a single argument over the kernel's per-string limit (128 KiB
          # on Linux) makes the exec itself fail. A failed composition degrades to a named
          # advisory -- this step is a warning, never a refusal, so it must not end the caller.
          BATCH_ADMISSION_DIRTY_WARNING="$(printf '%s' "$paths_json" | jq -c \
            --arg computed_at "$computed_at" --argjson count "$count" \
            --argjson territory "$territory_json" \
            '{computed_at: $computed_at, first_cycle: true, replayed: false, count: $count,
              state_territory: $territory, paths: .}' 2>/dev/null || true)"
          if [ -z "$BATCH_ADMISSION_DIRTY_WARNING" ]; then
            echo "ADVISORY: batch-admission-lib.sh: could not compose the dirty-tree warning for ${count} dirty path(s); admission proceeds without it. Dispatch commits must still never stage a path they did not write." >&2
          fi
        fi
      fi
    elif [ -n "$record" ] && [ -f "$record" ]; then
      # Replay: read the first-cycle snapshot back from the record, never the tree.
      BATCH_ADMISSION_DIRTY_WARNING="$(jq -c '.dirty_tree_warning // empty' "$record" 2>/dev/null || true)"
      if [ -n "$BATCH_ADMISSION_DIRTY_WARNING" ] && [ "$BATCH_ADMISSION_DIRTY_WARNING" != "null" ]; then
        # shellcheck disable=SC2034  # result variable, read by the sourcing caller
        BATCH_ADMISSION_DIRTY_WARNING="$(printf '%s' "$BATCH_ADMISSION_DIRTY_WARNING" | jq -c '.replayed = true' 2>/dev/null)"
      else
        BATCH_ADMISSION_DIRTY_WARNING=""
      fi
    fi
  fi

  # 6. Admit. One record per invocation: written only when none exists for this session. The
  #    dirty-tree warning (first cycle only; empty on every later cycle, which never rewrites
  #    the record) is persisted as the record's additive `dirty_tree_warning` field.
  if [ "$first_cycle" = "true" ] && [ "$dry_run" != "true" ] && [ -n "$record" ]; then
    if [ -n "$declared_branch" ]; then
      _bal_write_record "$root" "$record" "$session_id" "$tasks_json" "$orch_id" \
        "$declared_branch" "true" "$isolation" "${BATCH_ADMISSION_DIRTY_WARNING:-}"
    else
      _bal_write_record "$root" "$record" "$session_id" "$tasks_json" "$orch_id" \
        "$current_branch" "false" "$isolation" "${BATCH_ADMISSION_DIRTY_WARNING:-}"
    fi
  fi
  return 0
}

# batch_admission_present_verdict <project_root> <specs_dir> <session_id> [task_numbers_json]
#     Presentation-only wrapper around batch_admission_evaluate for a batch-presenting surface
#     (orchestrate-predispatch-review.sh, orchestrate-suggest-next-batch.sh,
#     lint-roadmap-batch-proposals.sh). Calls batch_admission_evaluate with <dry_run> hardcoded
#     "true" INTERNALLY -- this function takes no dry_run parameter at all, so no call site can
#     get it wrong (R1): a presentation call never writes or pre-empts the one per-session batch
#     record the live cycle owns. On refuse, prints the up-front banner (reason + remedy) to
#     STDOUT (this is a presentation surface's own report channel, not the live cycle's
#     stdout-is-JSON contract). On admit with a non-empty warning, prints the warning render
#     (operator audience) to STDOUT. On a clean admit, prints nothing -- byte-identical to a
#     call site that never wired this wrapper in. Sets the same BATCH_ADMISSION_* result
#     variables batch_admission_evaluate itself sets, for a caller that wants the raw verdict
#     too (e.g. to gate its own further rendering).
batch_admission_present_verdict() {
  local root="${1:-.}" specs_dir="${2:-}" session_id="${3:-}" tasks_json="${4:-[]}"
  batch_admission_evaluate "$root" "$specs_dir" "$session_id" "true" "$tasks_json" ""
  if [ "$BATCH_ADMISSION_VERDICT" = "refuse" ]; then
    echo "ADMISSION WOULD REFUSE (${BATCH_ADMISSION_REASON}): ${BATCH_ADMISSION_MESSAGE}"
    return 0
  fi
  if [ -n "${BATCH_ADMISSION_DIRTY_WARNING:-}" ] && [ "${BATCH_ADMISSION_DIRTY_WARNING}" != "null" ]; then
    batch_admission_dirty_warning_render "$BATCH_ADMISSION_DIRTY_WARNING" operator
  fi
  return 0
}
