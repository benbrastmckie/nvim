#!/usr/bin/env bash
# runtime-file-patterns.sh - Single source of truth for the "ephemeral orchestrator runtime
# state" file class: which small scratch files/directories under specs/ are gitignored and
# untracked, as distinct from the durable-provenance files (.orchestrator-handoff.json, the
# bare .return-meta.json) that MUST stay tracked and are deliberately NOT part of this class.
# specs/certificates/ (a consumer repo's persisted /approve review artifacts and sidecars, see
# the approvals extension's approval-artifact-convention.md) joins this same durable-provenance
# exclusion list: it is a deliberately-tracked directory, never gitignored, and is NOT emitted
# by runtime_specs_ignore_block() below -- no pattern in that function's output matches it today.
#
# Exports one canonical record per class member (32 total) consumed by BOTH mechanical
# consumers: the repo-wide lint (scripts/check-runtime-file-tracking.sh, Checks A and B) and the
# two deploy-harness test fixtures that seed a scratch repo's .gitignore
# (scripts/tests/test-deploy-orphans.sh, scripts/tests/test-deploy-propagation.sh). Neither
# consumer defines its own probe list, tracked-file regex list, or gitignore pattern list --
# this is the ONLY place any of them is defined. Modeled directly on the precedent already
# established in this repo for a lint/hook pattern pair: scripts/lib/task-reference-patterns.sh.
#
# The markdown policy document (context/standards/orchestrator-runtime-files.md's "Consumer
# Repo Setup" fenced block) cannot `source` a bash lib, so it is instead PINNED to this lib by a
# machine assertion in scripts/tests/test-runtime-file-tracking.sh (Case 3): that test extracts
# the fenced block from the markdown file and asserts it is byte-identical to this file's
# runtime_ignore_block() output. Editing the block in the markdown without updating this lib (or
# vice versa) fails that test. See that standards file's "Single source of truth" subsection for
# the full decision record.
#
# Usage: `source` this file, then read the parallel arrays directly (all indexed in lockstep by
# RUNTIME_FILE_IDS -- index i's id, pattern, probe, regex, and dir flag/basename all describe the
# SAME class member) or call the three accessor functions below.

# ─── Canonical class membership (32 members) ───────────────────────────────────────────────────
# One entry per array, per member, in the exact order the "Consumer Repo Setup" gitignore block
# emits them: the 11 members already covered before this lib existed, then `.dispatch/` (already
# gitignored and already probed by the pre-existing Check A, but missing from the pre-existing
# Check B list and the standards block -- a live divergence this lib closes), then the four
# further gaps found by this task's sweep (`.deploy-lock/`, `.scope-lock/`, `.commit-lock/`,
# `.errors.lock`), then `tmp` (specs/init-consumer-specs task): the TTS/lifecycle notify hooks'
# log directory, and also where state-write.sh stages its own mktemp write-ahead files. Then
# `deploy-ledger` (the durable redeploy ledger task, `lib/deploy-ledger-lib.sh`'s
# `deploy_ledger_path` default `specs/.orchestrator-deploy-ledger.json`): unlike every other
# member here, this one is DURABLE, MACHINE-LOCAL cross-invocation state, not per-cycle scratch
# -- it is gitignored not because it is disposable, but because it describes THIS machine's own
# `.claude/` deploy state and would mislead on another clone; every read is hash-gated so a
# stale or git-restored copy can only ever cause an extra redeploy, never a wrong skip. See
# context/standards/orchestrator-runtime-files.md's Class Table for the full disposition note.
# Do not reorder without also re-checking runtime_ignore_block() callers that assume this is the
# documented block's order.
#
# `tmp` is deliberately ROOT-SCOPED (`/specs/tmp/`), not the `**/`-prefixed form every other
# member uses: its only writers (`hooks/tts-notify.sh`, `scripts/lifecycle-notify.sh`, and
# `scripts/state-write.sh`'s own staging/spill files) always write to the `specs/` top level,
# never to a per-task directory, so a `**/tmp/` pattern would be strictly wider than needed and
# would silently swallow a legitimate per-task `tmp/` some consumer repo might create for its
# own purposes. This repo's own root `.gitignore` already carries the root-relative `/specs/tmp`
# form as precedent.
#
# `decisions-lock` (20th member) is the lock file for `scripts/orchestrate-record-decision.sh`,
# the sanctioned writer for `specs/{NNN}_{slug}/.decisions.json`. Declared as a dedicated
# `**/.decisions.lock` file-class member -- mirroring `.errors.lock` exactly, never placed inside
# the task's existing `.lock/` directory, whose `rmdir`-based mutex release would fail permanently
# if a stray file were left inside it.
#
# `issues-lock` (21st member) is the lock file for `scripts/issue-record.sh`, the sanctioned
# writer for `specs/{NNN}_{slug}/issues.jsonl`. Declared immediately after `decisions-lock`,
# mirroring it exactly (a dedicated `**/.issues.lock` file-class member, never placed inside the
# task's existing `.lock/` directory). `issues.jsonl` ITSELF IS DELIBERATELY NOT ignored -- it is
# durable, freshness-gated provenance, the same class as `.orchestrator-handoff.json` and the
# bare `.return-meta.json` this file's own header already excludes. Only its lock file is
# ephemeral.
#
# `metrics-lock` (22nd member) is the lock file for `scripts/dispatch-metrics.sh`, the sanctioned
# writer for `specs/{NNN}_{slug}/metrics.jsonl`. Declared immediately after `issues-lock`,
# mirroring it exactly (a dedicated `**/.metrics.lock` file-class member, never placed inside the
# task's existing `.lock/` directory). As with `issues.jsonl`, `metrics.jsonl` ITSELF IS
# DELIBERATELY NOT ignored -- it is durable provenance; only its lock file is ephemeral. This
# member was omitted when `dispatch-metrics.sh` was first added, which left two real
# `.metrics.lock` files tracked in git until a follow-up registered the class here; the writer's
# own format doc already asserted the lock was gitignored, so the omission made that doc false.
#
# `orchestration` (19th member, added by the specs/-root relocation task) is a DIRECTORY-class
# member covering `specs/.orchestration/` — the relocation target for the two repo-level
# session-scoped singletons (`.orchestrator-multi-state-{session_id}.json`,
# `.return-meta-multi-{session_id}.json`) that used to sit directly at the `specs/` root. Its
# `**/.orchestration/` pattern is additive alongside (never a replacement for) the pre-existing
# `orchestrator-multi-state`/`return-meta-suffixed` file-class patterns above, which already
# match at any depth via their own `**/` prefix and therefore already cover files inside the new
# directory without modification. The directory-class pattern exists so `specs/.orchestration/`
# itself is never reported as an untracked directory in `git status`, mirroring the
# `.sessions/`/`.dispatch/`/`.deploy-lock/` precedent above.
#
# `runs-lock` and `observations-lock` (23rd and 24th members) are the lock files for the books
# extension's evidence writers -- `books/tool/evidence-run.sh`, the sole writer of
# `specs/books-evidence/runs.jsonl`, and `scripts/books-observe.sh`, the sole writer of
# `specs/books-evidence/observations.jsonl`. Both mirror `metrics-lock` exactly (a dedicated
# `**/.<name>.lock` file-class member, never placed inside a `.lock/` directory whose
# `rmdir`-based mutex release would fail permanently if a stray file were left inside it). As
# with `issues.jsonl` and `metrics.jsonl`, `runs.jsonl` and `observations.jsonl` THEMSELVES ARE
# DELIBERATELY NOT ignored -- they are durable, freshness-gated evidence that a consuming
# repository's evidence baseline reads back, so only the lock files are ephemeral. Unlike every
# per-task member above, these two sit at a FIXED repo-level path (`specs/books-evidence/`)
# rather than under `specs/{NNN}_{slug}/`; the `**/` prefix covers that without a root-scoped
# form, and the root-scoped `/specs/tmp/` precedent is deliberately not followed here, since
# nothing pins the evidence directory's name at the `specs/` top level the way `tmp` is pinned.
# These members were omitted when the evidence tooling landed, which left both lock files
# reported as untracked in `git status` in the consuming repository.
#
# `central-errors-lock` (25th member) is the lock file for `scripts/lib/central-log-lib.sh`'s
# `central_log_promote` function, guarding the `flock`-serialized append to the repository that
# owns the source store's `specs/central-errors.jsonl` cross-repo promotion log. Declared
# immediately after `metrics-lock`, mirroring `errors-lock`'s repo-root-scoped shape exactly (a
# dedicated `**/.central-errors.lock` file-class member at a FIXED repo-level path, not per-task).
# `specs/central-errors.jsonl` ITSELF IS DELIBERATELY NOT ignored -- it is durable, freshness-
# gated provenance, the same class as `issues.jsonl` and `metrics.jsonl`; only its lock file is
# ephemeral.
#
# `gate-cache` and `gate-lock` (26th and 27th members) are the gate layer's two machine-local
# runtime directories: `specs/.gate-cache/` (gate-cache-lib.sh's content-addressed, composite-key
# green-result store) and `specs/.gate-lock/` (task-lock.sh's `gate-acquire`/`gate-release`
# mutex). Both sit at a FIXED repo-level path rather than under `specs/{NNN}_{slug}/`, so they
# take the same `**/`-prefixed directory-class shape as `.deploy-lock/`/`.scope-lock/` above.
# They were omitted when the gate cache and gate mutex landed, which left `specs/.gate-cache/`
# reported as untracked in `git status` in a consuming repository after any gated run -- the
# cache is content-key-gated on read, so a git-restored copy is exactly the stale-state hazard
# this ephemeral class exists to prevent. A repository that had already hand-authored these two
# patterns into its own root `.gitignore` is unaffected: the managed block is additive.
#
# `untracked-backup` (28th member) is `git-snapshot.sh`'s own `--no-revert`-mode recovery
# artifact: `specs/{NNN}_{slug}/untracked-backup-{ts}/`, a per-invocation-timestamped directory
# holding copies of whatever untracked files were present at snapshot time. UNLIKE every other
# member above, its directory NAME itself varies per invocation (the `{ts}` suffix), not just
# its contents -- so its gitignore pattern and its `RUNTIME_FILE_B_REGEX` entry both use a glob/
# regex wildcard for that suffix rather than a fixed literal, and its `RUNTIME_FILE_DIR_BASENAME`
# entry is itself a glob (`untracked-backup-*`), which `runtime_file_dir_basename_for_hit()`
# below resolves against a real path segment at lookup time rather than treating as a literal
# name. It is ephemeral by construction for a narrower reason than most members here: it is a
# literal DUPLICATE of content that is ITSELF untracked, and its originals are never deleted by
# the `--no-revert` mode that writes it (that mode mutates nothing in the working tree) -- so
# making the copy ephemeral costs no real data. This class is deliberately NOT dot-prefixed,
# unlike most members above, matching `git-snapshot.sh`'s own on-disk naming. Its sibling
# artifact, `working-progress-{ts}.patch`, is deliberately NOT a member of this class: unlike the
# untracked-backup copy, the patch is the only record of a `--no-revert` snapshot's tracked-
# change diff, so it stays durable and tracked-eligible by that script's own documented design.
#
# `plan-revised` (29th member) is `orchestrate-build-aux-dispatch.sh`'s plan-revision sentinel,
# `specs/{NNN}_{slug}/.plan-revised.json`, read by every implementation agent under an explicit
# `revised_at >= dispatch_start_ts` freshness gate (see
# context/patterns/plan-revision-notification.md) -- the same structural shape as
# `drift-inspection` above: a per-dispatch scratch file with no freshness gate hazard on a
# git-restored copy (a stale sentinel is simply inert, never misread as fresh), no cross-cycle
# reader, and no dedicated cleanup site. It joins this class through the same mechanism every
# other member here does, found and closed by the working-tree-residue-disposition record (see
# context/standards/working-tree-residue-disposition.md).
#
# `progress` (30th member) is the per-task crash-recovery scratch directory,
# `specs/{NNN}_{slug}/progress/phase-{P}-progress.json`, written by every implementation-capable
# agent across every extension at phase start and updated per objective. Its one documented read
# site (`agents/general-implementation-agent.md`: "The progress file is the primary resume
# point") applies NO freshness check before trusting it, which is precisely the standard's own
# ephemeral test -- and `context/formats/issue-log.md` already states, independently, that a
# progress file "is itself overwritten across continuations" and routes anything worth keeping
# through `issue-record.sh` instead. This is the ONE member in this file whose CURRENT behaviour
# (thousands of already-tracked instances) and its CORRECT class disagree at scale: see
# context/standards/orchestrator-runtime-files.md's Class Table for the full ruling on what
# happens to the already-tracked history (left in git history; only the index entries are
# removed, via the existing generic `init-specs.sh` Step 6 mechanism -- no migration code).
# `IS_DIR=1`, directory-class, matching `.dispatch/`'s shape exactly.
#
# `blocker-research` (31st member) is `orchestrate-build-aux-dispatch.sh`'s blocker-research
# aux-dispatch output, `specs/{NNN}_{slug}/.blocker-research.json`, written unconditionally by
# that aux-dispatch arm every time it runs, read exactly once by the following cycle's
# `orchestrate-cycle-plan.sh` (which inlines `summary`/`root_cause`/`solution_path` into the next
# plan-revision hop), and then `rm -f` in that same consuming pass. Structurally identical to
# `drift-inspection` above: same aux-dispatch chain, consumed once then deleted, no freshness
# gate anywhere in it. `IS_DIR=0`, file-class.
#
# `spawn-return` (32nd member) is `spawn-agent`'s own return artifact,
# `specs/{NNN}_{slug}/.spawn-return.json`, read once by `skill-spawn`'s postflight to create the
# tasks it describes, then `rm -f` by that same skill. Added as a defense against the error path
# where that `rm -f` is skipped, not because an instance is tracked today (zero are at the time
# this member was added). `IS_DIR=0`, file-class, core-owned.

declare -a RUNTIME_FILE_IDS=(
  "lock"
  "orchestrator-loop-guard"
  "continuation-loop-guard"
  "orchestrator-churn-state"
  "postflight-loop-guard"
  "orchestrator-multi-state"
  "drift-inspection"
  "return-meta-suffixed"
  "events-lock"
  "sessions"
  "freshness-warn-streak"
  "dispatch"
  "deploy-lock"
  "scope-lock"
  "commit-lock"
  "errors-lock"
  "decisions-lock"
  "issues-lock"
  "metrics-lock"
  "central-errors-lock"
  "tmp"
  "deploy-ledger"
  "orchestration"
  "runs-lock"
  "observations-lock"
  "gate-cache"
  "gate-lock"
  "untracked-backup"
  "plan-revised"
  "progress"
  "blocker-research"
  "spawn-return"
)

# Exact gitignore pattern line for each member, as emitted by runtime_ignore_block().
declare -a RUNTIME_FILE_PATTERNS=(
  "**/.lock/"
  "**/.orchestrator-loop-guard"
  "**/.continuation-loop-guard"
  "**/.orchestrator-churn-state.json"
  "**/.postflight-loop-guard"
  "**/.orchestrator-multi-state*.json"
  "**/.drift-inspection.json"
  "**/.return-meta-*.json"
  "**/.events.lock"
  "**/.sessions/"
  "**/.freshness-warn-streak.json"
  "**/.dispatch/"
  "**/.deploy-lock/"
  "**/.scope-lock/"
  "**/.commit-lock/"
  "**/.errors.lock"
  "**/.decisions.lock"
  "**/.issues.lock"
  "**/.metrics.lock"
  "**/.central-errors.lock"
  "/specs/tmp/"
  "**/.orchestrator-deploy-ledger.json"
  "**/.orchestration/"
  "**/.runs.lock"
  "**/.observations.lock"
  "**/.gate-cache/"
  "**/.gate-lock/"
  "**/untracked-backup-*/"
  "**/.plan-revised.json"
  "**/progress/"
  "**/.blocker-research.json"
  "**/.spawn-return.json"
)

# Check A representative probe path: a concrete file this pattern must `git check-ignore -q`.
# Directory-class members are probed with a file inside the directory, since a gitignore
# pattern for a directory only matches paths under it, not the bare directory name in isolation.
# shellcheck disable=SC2034  # Exported public contract: consumed by check-runtime-file-tracking.sh,
# init-specs.sh, and test-runtime-file-tracking.sh (all source this file), not locally unused.
declare -a RUNTIME_FILE_PROBES=(
  "specs/000_probe/.lock/holder.json"
  "specs/000_probe/.orchestrator-loop-guard"
  "specs/000_probe/.continuation-loop-guard"
  "specs/000_probe/.orchestrator-churn-state.json"
  "specs/000_probe/.postflight-loop-guard"
  "specs/.orchestration/.orchestrator-multi-state-sess_0000000000_probe.json"
  "specs/000_probe/.drift-inspection.json"
  "specs/000_probe/.return-meta-orchestrate.json"
  "specs/.events.lock"
  "specs/.sessions/sess_0000000000_probe.json"
  "specs/.freshness-warn-streak.json"
  "specs/000_probe/.dispatch/1.md"
  "specs/.deploy-lock/owner"
  "specs/.scope-lock/owner"
  "specs/.commit-lock/owner"
  "specs/.errors.lock"
  "specs/000_probe/.decisions.lock"
  "specs/000_probe/.issues.lock"
  "specs/000_probe/.metrics.lock"
  "specs/.central-errors.lock"
  "specs/tmp/claude-tts-notify.log"
  "specs/.orchestrator-deploy-ledger.json"
  "specs/.orchestration/.orchestrator-multi-state-sess_0000000000_probe.json"
  "specs/books-evidence/.runs.lock"
  "specs/books-evidence/.observations.lock"
  "specs/.gate-cache/gate4.json"
  "specs/.gate-lock/owner"
  "specs/000_probe/untracked-backup-0/marker.txt"
  "specs/000_probe/.plan-revised.json"
  "specs/000_probe/progress/phase-1-progress.json"
  "specs/000_probe/.blocker-research.json"
  "specs/000_probe/.spawn-return.json"
)

# Check B tracked-file regex: `grep -E` pattern matched against `git ls-files` output. Any hit
# means an ephemeral-class file is tracked and must be untracked (never deleted).
# shellcheck disable=SC2034  # Same exported public contract as RUNTIME_FILE_PROBES above.
declare -a RUNTIME_FILE_B_REGEX=(
  '/\.lock/'
  '\.orchestrator-loop-guard$'
  '\.continuation-loop-guard$'
  '\.orchestrator-churn-state\.json$'
  '\.postflight-loop-guard$'
  '\.orchestrator-multi-state(-[^/]+)?\.json$'
  '\.drift-inspection\.json$'
  '\.return-meta-[^/]*\.json$'
  '\.events\.lock$'
  '/\.sessions/[^/]+\.json$'
  '\.freshness-warn-streak\.json$'
  '/\.dispatch/'
  '/\.deploy-lock/'
  '/\.scope-lock/'
  '/\.commit-lock/'
  '\.errors\.lock$'
  '\.decisions\.lock$'
  '\.issues\.lock$'
  '\.metrics\.lock$'
  '\.central-errors\.lock$'
  '^specs/tmp/'
  '\.orchestrator-deploy-ledger\.json$'
  '/\.orchestration/'
  '\.runs\.lock$'
  '\.observations\.lock$'
  '/\.gate-cache/'
  '/\.gate-lock/'
  '/untracked-backup-[^/]+/'
  '\.plan-revised\.json$'
  '/progress/[^/]+\.json$'
  '\.blocker-research\.json$'
  '\.spawn-return\.json$'
)

# Directory-class flag ("1" or "0"): governs which `git rm` remediation form Check B prints for
# a hit at this index. A "1" member's directory basename is given in RUNTIME_FILE_DIR_BASENAME
# at the same index (empty string for "0" members, where it is unused). That basename is
# normally a fixed literal, matched and returned verbatim by runtime_file_dir_basename_for_hit()
# below; the `untracked-backup` member (28th) is the one exception -- its basename is itself a
# glob (`untracked-backup-*`), since the real directory name carries a per-invocation timestamp
# suffix that cannot be a fixed literal -- see that function's own header for how it resolves a
# glob-style basename against the hit's actual path segments.
declare -a RUNTIME_FILE_IS_DIR=(
  "1" "0" "0" "0" "0" "0" "0" "0" "0" "1" "0" "1" "1" "1" "1" "0" "0" "0" "0" "0" "1" "0" "1" "0" "0" "1" "1" "1" "0" "1" "0" "0"
)
declare -a RUNTIME_FILE_DIR_BASENAME=(
  ".lock" "" "" "" "" "" "" "" "" ".sessions" "" ".dispatch" ".deploy-lock" ".scope-lock" ".commit-lock" "" "" "" "" "" "tmp" "" ".orchestration" "" "" ".gate-cache" ".gate-lock" "untracked-backup-*" "" "progress" "" ""
)

# ─── Accessors ──────────────────────────────────────────────────────────────────────────────────

# runtime_ignore_block
# Emits the exact fenced gitignore body (comment header + every RUNTIME_FILE_PATTERNS member, in
# array order) that context/standards/orchestrator-runtime-files.md's "Consumer Repo Setup" block
# and both deploy-harness test fixtures (test-deploy-orphans.sh, test-deploy-propagation.sh) must
# carry verbatim. Callers write this to a `.gitignore` file or embed it in a fenced markdown block
# -- never hand-copy it; a hand-copy is exactly the drift this lib exists to prevent.
#
# MECHANICALLY DERIVED from RUNTIME_FILE_PATTERNS, exactly as runtime_specs_ignore_block() below
# is, and for the same reason: this body used to be a hand-written heredoc literal duplicating the
# array, and it drifted the moment a class member was appended to the array without the literal
# being updated to match -- the array, the probes, the Check B regexes, the IS_DIR/BASENAME
# parallels and the standards doc all carried the new members while this one list silently did
# not, so the generated repo-root block stopped covering them. Every member passes through
# unchanged here (unlike the specs/-relative variant below, which rewrites the one root-scoped
# member), because the array is already written repo-root-relative. Do NOT reintroduce a literal
# list in this function: the duplication is the defect, not the count.
runtime_ignore_block() {
  cat <<'HEADER_EOF'
# Ephemeral orchestrator runtime state: per-dispatch scratch, mutex directories, and loop
# guards. Ignored because these have no freshness gate on read — a git-restored copy would
# silently corrupt in-flight cycle/churn state. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the full
# two-class policy and rationale. Deliberately does NOT include .orchestrator-handoff.json or
# .return-meta.json — those are durable, freshness-gated provenance and MUST stay tracked.
# Canonical source: agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh
# (runtime_ignore_block()) -- this block is generated from that lib and pinned to it by
# tests/test-runtime-file-tracking.sh Case 3; do not hand-edit the pattern list here.
HEADER_EOF
  printf '%s\n' "${RUNTIME_FILE_PATTERNS[@]}"
}

# runtime_specs_ignore_block
# Emits the same 32-member class as runtime_ignore_block() above, but with every pattern
# rewritten relative to `specs/` instead of the repo root, for a `specs/.gitignore` file (whose
# patterns are matched relative to the directory the .gitignore file lives in, not the repo
# root). MECHANICALLY DERIVED from RUNTIME_FILE_PATTERNS -- never a second hand-written literal
# list. The `**/`-prefixed members pass through unchanged (a `**/` pattern matches at any depth
# regardless of which directory its .gitignore lives in); the one root-scoped member
# (`/specs/tmp/`) has its leading `specs/` path segment dropped, becoming `/tmp/`. Canonical
# writer: scripts/init-specs.sh, which writes this block into a managed section of
# `specs/.gitignore`.
runtime_specs_ignore_block() {
  cat <<'HEADER_EOF'
# Ephemeral orchestrator runtime state: per-dispatch scratch, mutex directories, and loop
# guards. Ignored because these have no freshness gate on read — a git-restored copy would
# silently corrupt in-flight cycle/churn state. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the full
# two-class policy and rationale. Deliberately does NOT include .orchestrator-handoff.json or
# .return-meta.json — those are durable, freshness-gated provenance and MUST stay tracked.
# Canonical source: agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh
# (runtime_specs_ignore_block()) -- this block is generated by scripts/init-specs.sh from that
# lib; do not hand-edit the pattern list here.
HEADER_EOF
  local pattern
  for pattern in "${RUNTIME_FILE_PATTERNS[@]}"; do
    case "$pattern" in
      /specs/*)
        echo "/${pattern#/specs/}"
        ;;
      *)
        echo "$pattern"
        ;;
    esac
  done
}

# specs_tree_ignore_block
# Emits the fenced gitignore body for the repo-root-level managed block that
# scripts/init-specs.sh writes when, and only when, nothing is tracked under `specs/` yet
# (`git ls-files -- specs/` is empty). Unlike runtime_ignore_block() and
# runtime_specs_ignore_block() above, this is not the 32-member ephemeral class: it is exactly
# one pattern line, `/specs/`, that ignores the whole tree.
#
# WHY THE REPO ROOT: a `.gitignore` rule confined to `specs/.gitignore` cannot make
# `git check-ignore -q -- specs` succeed for the `specs` directory itself -- a `.gitignore` only
# ever governs paths at or below the directory it lives in, never its own parent. Only a rule at
# or above the repo root can do that, and `specs_tree_is_gitignored()` in
# scripts/lib/specs-ignore-lib.sh (the predicate the commit-path tracked/ignored gate depends on)
# consults exactly that check. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the posture
# split and the manual opt-in runbook for a consumer that already tracks `specs/`.
#
# WHO WRITES THIS: scripts/init-specs.sh, and only for a repository with nothing tracked under
# `specs/` yet. A repository that already tracks `specs/` is never written to at the repo root
# by this or any other block in this lib -- see orchestrator-runtime-files.md's posture-split
# subsection for the full guarantee.
specs_tree_ignore_block() {
  cat <<'HEADER_EOF'
# Whole specs/ tree ignored by default: a freshly initialized repository keeps its task
# management state local to the working copy, shared by every branch checked out in it, and
# never appears in a pull request. Written only when nothing was tracked under specs/ at
# init time -- a repository that already tracks specs/ is never touched here. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the posture
# split and the manual opt-in runbook for switching an already-tracked consumer over.
# Canonical source: agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh
# (specs_tree_ignore_block()) -- this block is generated by scripts/init-specs.sh from that
# lib; do not hand-edit the pattern line here.
HEADER_EOF
  echo "/specs/"
}

# runtime_file_dir_basename_for_hit <tracked-file-path>
# Prints (on stdout) the directory-class basename (e.g. ".lock") whose pattern matches the given
# tracked-file hit, and returns 0. Returns 1 and prints nothing if the hit belongs to a
# file-class member (or no member at all). Used by check-runtime-file-tracking.sh's Check B to
# print the correct `git rm -r --cached <dir>` remediation for ANY directory-class member, not
# just `.lock/` (the pre-existing, narrower hardcoded form this generalizes).
#
# Two basename shapes: a FIXED literal (e.g. ".lock", ".dispatch") is matched and returned
# verbatim, exactly as before. A GLOB-style basename (e.g. "untracked-backup-*", whose
# per-invocation timestamp suffix cannot be a fixed literal) is matched against each of the
# hit's own path segments in turn, and the function returns the REAL matched segment (e.g.
# "untracked-backup-1700000000"), never the glob pattern itself -- the caller builds a `git rm
# -r --cached <dir>` path from this return value, which needs an actual directory name, not the
# pattern that matched it.
runtime_file_dir_basename_for_hit() {
  local hit="$1"
  local i basename segment
  for i in "${!RUNTIME_FILE_IDS[@]}"; do
    [ "${RUNTIME_FILE_IS_DIR[$i]}" = "1" ] || continue
    basename="${RUNTIME_FILE_DIR_BASENAME[$i]}"
    case "$basename" in
      *[\*\?\[]*)
        while IFS= read -r segment; do
          [ -z "$segment" ] && continue
          # shellcheck disable=SC2053  # $basename IS the glob pattern here, deliberately unquoted
          if [[ "$segment" == $basename ]]; then
            echo "$segment"
            return 0
          fi
        done <<< "${hit//\//$'\n'}"
        ;;
      *)
        case "$hit" in
          */"$basename"/*)
            echo "$basename"
            return 0
            ;;
        esac
        ;;
    esac
  done
  return 1
}

# runtime_mt_state_path <specs_dir> <session_id>
# Single shared resolver for the session-scoped multi-task batch-orchestration state file's
# path, so a future rename of its location touches this one site rather than every writer/reader
# independently re-deriving the same string. `<specs_dir>` is the caller's own resolved `specs/`
# directory (e.g. `"$(dirname "$STATE_FILE")"` or a literal `specs`); the file lives under
# `<specs_dir>/.orchestration/`, created on demand by the caller before first write — this
# function only computes the path, it never creates the directory itself.
runtime_mt_state_path() {
  local specs_dir="$1" session_id="$2"
  echo "${specs_dir}/.orchestration/.orchestrator-multi-state-${session_id}.json"
}

# runtime_return_meta_multi_path <specs_dir> <session_id>
# Sibling resolver for the session-scoped multi-task batch return-metadata file's path. Same
# contract as runtime_mt_state_path() above: caller supplies its own resolved `specs/` directory
# and ensures `.orchestration/` exists before writing; this function only computes the path.
runtime_return_meta_multi_path() {
  local specs_dir="$1" session_id="$2"
  echo "${specs_dir}/.orchestration/.return-meta-multi-${session_id}.json"
}

# runtime_conclusion_pending_marker_path <specs_dir> <session_id>
# Sibling resolver for the conclusion-stage pending marker: written by
# scripts/orchestrate-conclusion-roadmap.sh as its own last action (outside --dry-run) at Move 4,
# read and deleted by hooks/orchestrate-conclusion-backstop.sh, and deleted as Move 5 Step 6's
# own final action once the rest of the conclusion stage has run (see
# context/contracts/conclusion-stage.md). Same contract as the two resolvers above: caller
# supplies its own resolved `specs/` directory and ensures `.orchestration/` exists before
# writing; this function only computes the path. No new runtime-file-pattern class member is
# needed for this path -- `specs/.orchestration/` is already covered, directory-class, by this
# file's own class membership.
runtime_conclusion_pending_marker_path() {
  local specs_dir="$1" session_id="$2"
  echo "${specs_dir}/.orchestration/.conclusion-pending-${session_id}.json"
}

# runtime_recap_path <specs_dir> <session_id>
# Fourth per-session resolver: the spoken-recap file written by
# scripts/orchestrate-recap.sh's `--write` mode (called at Move 5 Step 6, after the combined
# report is rendered) and read back by that same script's default speak mode. Same contract as
# the three resolvers above: caller supplies its own resolved `specs/` directory and ensures
# `.orchestration/` exists before writing; this function only computes the path. No new
# runtime-file-pattern class member is needed for this path -- `specs/.orchestration/` is
# already covered, directory-class, by this file's own class membership, the same reasoning the
# conclusion-stage pending marker above already relies on.
runtime_recap_path() {
  local specs_dir="$1" session_id="$2"
  echo "${specs_dir}/.orchestration/.recap-${session_id}.json"
}

# runtime_batch_record_path <specs_dir> <session_id>
# Fifth per-session resolver: the batch record orchestration admission writes once per
# invocation (scripts/lib/batch-admission-lib.sh, called from scripts/orchestrate-cycle-plan.sh)
# and the landing and cleanup mechanisms read. Unlike the four resolvers above it lives in its
# own `batch/` subdirectory, which keeps it out of scripts/reap-session-runtime-files.sh's
# literal, non-recursive candidate globs: the record is durable per-invocation provenance, never
# reaped. Same compute-only contract as the resolvers above: caller supplies its own resolved
# `specs/` directory and creates `.orchestration/batch/` before writing; this function only
# computes the path. No new runtime-file-pattern class member is needed -- `specs/.orchestration/`
# is already covered, directory-class, by this file's own class membership. See
# context/standards/orchestrator-runtime-files.md's "The batch record" section for the fields.
runtime_batch_record_path() {
  local specs_dir="$1" session_id="$2"
  echo "${specs_dir}/.orchestration/batch/${session_id}.json"
}
