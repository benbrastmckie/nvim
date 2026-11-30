#!/usr/bin/env bash
# commit-attribution-lib.sh - Single home of the question "how many of this task's commits since
# a given timestamp were plausibly made by the dispatch under judgement, rather than by some
# OTHER provenance (an earlier dispatch_seq's own phase commit, or this script's own per-cycle
# bookkeeping commit)?" Modelled structurally on scripts/lib/specs-ignore-lib.sh's header style: a
# contract statement, the fail-open posture, and an explicit enumeration of its consumers.
# Sourced, never executed; sets no shell options a caller inherits; never calls `exit`.
#
# Contract: `orchestrate-cycle-postflight.sh` has two sites (the record-time `rd_stall_*` block
# and the canonical `stall_suspected` block) that each ask "did a commit for this task land
# inside the dispatch window?" by counting `git log --since=... -- "$TASK_DIR"` with no
# attribution at all. Two distinct commit provenances satisfy that bare count without being the
# dispatched agent's own work: (1) an EARLIER dispatch_seq's own phase-closing commit, whose
# subject names a phase other than the one currently under judgement; (2) THIS SCRIPT's own
# per-cycle bookkeeping commits (`orchestration paused`, `orchestration dispatch`, `request
# research`), which are never agent work at all. This library answers the attribution question by
# keying on the commit MESSAGE's own subject convention (`task {N}: {action}` or
# `task {N} phase {P}[.{O}]: {name}`), never on the touched path -- which also closes a second,
# independent blind spot: in a repository whose `specs/` tree is wholly or partly gitignored, no
# commit ever touches `$TASK_DIR`, so a path-scoped probe is structurally zero there regardless of
# what actually happened. A message-keyed probe has no such blind spot.
#
# Fail-open posture, and WHICH DIRECTION "fail open" means here: a git failure or an
# indeterminate read yields `0` on stdout, never a nonzero exit propagated to a caller (mirrors
# `specs-ignore-lib.sh`'s rc-based fail-open shape, adapted to a counting function rather than a
# boolean predicate). Separately, and more load-bearing: the ATTRIBUTION decision itself is a
# DENY-LIST over a broad positive key, never an allow-list. Any commit whose subject carries this
# task's own `task {N}` marker COUNTS, UNLESS its subject is provably a DIFFERENT dispatch's
# (one of the two provenances named above). An unrecognized subject shape still counts. This
# direction is deliberate: under-counting would make a genuine abandoned wrap-up (the measured
# symptom `stall_suspected` exists to catch -- an agent that committed real work and then ended
# its turn on an unresolved background wait) silently stop firing, which the field's own hard
# constraint forbids. Over-counting (an unrecognized subject counting when it should not) is the
# tolerated failure direction, not under-counting.
#
# Residual, stated here because this library is where the limitation actually lives: a
# SAME-PHASE re-prompt at a LATER dispatch_seq, whose PRIOR seq produced an identically-shaped
# subject for the SAME phase, is NOT distinguishable by message alone -- both commits carry a
# `task {N} phase {P}: ...` subject with no seq-identifying token, because no commit in this
# codebase carries a dispatch_seq marker today (`git-commit-scoped.sh` appends only a
# `Session: {session_id}` trailer). Closing that residual needs a new dispatch_seq-bearing
# primitive in commit messages, which is a repo-wide blast radius change this library does not
# make. The ordering device each caller applies on top of this library (capturing the count
# BEFORE its own per-task commit exists) is what closes the one provenance (postflight's own
# commit) that CAN be closed without that new primitive.
#
# Two exported functions:
#
#   commit_attribution_count <repo_root> <task_number> <phase> <since_ts>
#     Prints an integer >= 0 to stdout: the number of commits in <repo_root>'s history since
#     <since_ts> (Unix epoch seconds) whose subject line carries this task's own marker and is
#     not deny-listed against <phase>. Always exits 0. NO `-- <pathspec>` is used, so the result
#     is independent of whether `specs/` is tracked in <repo_root>.
#
#   commit_subject_is_attributed <task_number> <phase> <subject>
#     Returns 0 if <subject> (one commit's subject line, already known to carry this task's own
#     `task {N}` marker) should COUNT toward attribution for <phase>, 1 if it is deny-listed as
#     provably belonging to a different dispatch. This is the per-subject predicate
#     `commit_attribution_count` applies to every candidate line; exported separately so a test
#     suite (or a future consumer, e.g. a branch-aware per-task commit attribution) can exercise
#     the deny-list in isolation from the `git log` call.
#
# Rejected candidates and why each fails to belong here:
#   - A dispatch_seq-keyed predicate - no commit in this codebase carries a dispatch_seq today;
#     see the Residual paragraph above. Building one here would be a new primitive smuggled into
#     a narrowing fix, not a reuse of anything that exists.
#   - An allow-list of "known-good" agent subjects - the failure direction this library commits
#     to is "an unrecognized subject counts", so an allow-list (which would make an unrecognized
#     subject NOT count) is the one shape this library must never become.
#   - Path-scoping as a fallback alongside the message key - defeats the entire point: the
#     gitignored-`specs/` blind spot exists exactly because path scoping is structurally zero
#     there, and OR-ing it back in would silently reopen that blind spot in a repo that happens
#     to track specs/ where the path scoping and the message key disagree.
#
# Consumers (each sources this file and calls one of the two functions above, never
# re-implementing the `git log --grep` call inline):
#   - scripts/orchestrate-cycle-postflight.sh (the record-time `rd_stall_*` block, and the
#     canonical `stall_suspected` block via an EARLY-captured count)

# commit_subject_is_attributed <task_number> <phase> <subject>
# Returns 0 (count it) unless <subject> is provably a different dispatch's commit for the SAME
# task. Deny-list, exactly two members:
#   (a) postflight's own per-cycle bookkeeping subjects -- never agent work, independent of
#       ordering (defense-in-depth for the postflight-own-commit leak, alongside the caller's own
#       EARLY-capture ordering device).
#   (b) a phase-closing subject for a phase OTHER than <phase> -- the measured earlier-dispatch
#       leak (an earlier phase's own "task {N}: complete {phase}" / "create implementation plan"
#       landed inside this dispatch's window).
# An unrecognized subject (one carrying the task marker but matching neither member) returns 0
# (count it) -- the fail-open-toward-counting direction this library's header commits to.
commit_subject_is_attributed() {
  local task_number="$1"
  local phase="$2"
  local subject="$3"
  [ -n "$task_number" ] && [ -n "$phase" ] || return 0

  # (a) postflight's own bookkeeping subjects -- never the dispatched agent's own work.
  case "$subject" in
    "task ${task_number}: orchestration paused"*) return 1 ;;
    "task ${task_number}: orchestration dispatch"*) return 1 ;;
    "task ${task_number}: request research"*) return 1 ;;
  esac

  # (b) a phase-closing subject for a DIFFERENT phase than the one under judgement.
  if [ "$phase" != "research" ]; then
    case "$subject" in
      "task ${task_number}: complete research"*) return 1 ;;
    esac
  fi
  if [ "$phase" != "plan" ]; then
    case "$subject" in
      "task ${task_number}: create implementation plan"*) return 1 ;;
      "task ${task_number}: revise plan"*) return 1 ;;
    esac
  fi
  if [ "$phase" != "implement" ]; then
    case "$subject" in
      "task ${task_number}: complete implementation"*) return 1 ;;
    esac
  fi

  # Unrecognized shape (including a genuine agent sub-step/phase-close subject FOR this phase) --
  # counts. This is the fail-open-toward-counting direction.
  return 0
}

# commit_attribution_count <repo_root> <task_number> <phase> <since_ts>
# Prints an integer >= 0. Never fails the caller: a missing repo_root/task_number/phase/since_ts,
# a git failure, or any other indeterminate read yields `0`.
commit_attribution_count() {
  local repo_root="$1"
  local task_number="$2"
  local phase="$3"
  local since_ts="$4"
  if [ -z "$repo_root" ] || [ -z "$task_number" ] || [ -z "$phase" ] || [ -z "$since_ts" ]; then
    echo 0
    return 0
  fi

  local subjects
  # NO `-- <pathspec>`: the count must not depend on whether specs/ is tracked. The grep key
  # matches both sanctioned subject shapes at a word boundary after the task number:
  # "task {N}: {action}" and "task {N} phase {P}[.{O}]: {name}".
  subjects=$(git -C "$repo_root" log --since="@${since_ts}" --format='%s' \
    --extended-regexp --grep="^task ${task_number}([ :])" 2>/dev/null)
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    echo 0
    return 0
  fi
  [ -z "$subjects" ] && { echo 0; return 0; }

  local count=0
  local line
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    if commit_subject_is_attributed "$task_number" "$phase" "$line"; then
      count=$((count + 1))
    fi
  done <<< "$subjects"

  echo "$count"
  return 0
}
