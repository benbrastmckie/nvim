#!/usr/bin/env bash
# validate-state.sh - Validate a specs/state.json-shaped file against
# context/schemas/state-schema.json.
#
# Follows the same hand-rolled bash+jq idiom used throughout this codebase: no runtime
# JSON-Schema-engine library or tool is shelled out to (a deliberate avoidance, not an
# oversight). Both subcommands are hand-validated in the events-append.sh
# idiom -- required-arg presence, closed-enum case checks, integer regex checks, and jq-shape
# checks. This script references context/schemas/state-schema.json and
# scripts/lib/status-vocabulary.sh in comments/sourcing only -- it never shells out to any
# external schema-validation engine or library. Structural model: scripts/validate-handoff.sh
# (argument parsing, --help, colored PASS/FAIL/WARN counters, hand-rolled checks).
#
# Deliberately argument-relative, not PROJECT_ROOT-relative: this script takes a state-file path
# directly (mirroring validate-handoff.sh, which takes a handoff-file path directly) rather than
# resolving a repo root via scripts/lib/common.sh + deploy-root-guard.sh. The sibling TODO.md and
# sibling archive/state.json used by the --deep checks below are located relative to STATE_FILE's
# own directory, not PROJECT_ROOT, so this script runs correctly from either the deployed tree
# (.claude/scripts/validate-state.sh) or the source store
# (agent-system/extensions/core/scripts/validate-state.sh) without deploy-root-guard.sh's
# deploy-tree-only restriction.
#
# Two different grains, do not conflate them: the BODY of this script stays argument-relative as
# described above (the sibling TODO.md, the sibling archive/state.json, and --fix's
# state-write.sh candidate search all key off STATE_FILE's own directory, never PROJECT_ROOT).
# Only the DEFAULT applied when STATE_FILE is OMITTED is script-anchored instead (see the
# "default-resolution: script-anchored" block below) -- because cross-repo invocation (shell CWD
# in one repository, this script loaded from a different repository's deploy) is normal in this
# architecture, and a CWD-relative default silently validated the wrong repository, reporting a
# false positive against it. That default resolution deliberately does NOT use
# scripts/lib/common.sh's common_repo_root(): its caller-supplied hop count cannot be correct for
# both of this script's live locations simultaneously, since .claude/scripts/ and
# agent-system/extensions/core/scripts/ sit at different depths below their repo roots.
#
# Usage:
#   validate-state.sh [--deep] [--allow-artifact-removal <project_number>[:<type>]]...
#                      [--fix] [--strict] [--archive] [--session-id SID] [STATE_FILE]
#   validate-state.sh --help
#
# --archive: opt-in only, never implicit (default behavior for every existing caller is
#   unchanged -- no caller passes an archive path today). Replaces Checks 2-12 (and the --deep
#   block) with a separate, parallel check set (Checks A1-A6 below) over archived_projects /
#   completed_projects -- specs/archive/state.json's real shape -- rather than relaxing the
#   active-mode checks to tolerate it. An explicit flag is used rather than shape auto-detection
#   because a genuinely corrupted *live* specs/state.json that lost its active_projects key must
#   keep FAILing Check 2, never be silently re-routed into the looser archive checks -- that
#   would mask a real defect in the file that matters most. Flag-combination posture:
#   `--archive --fix` refuses loudly (exit 2) since --fix repairs only active-mode Check 9
#   (exact-duplicate file_scope entries), which has no archive-mode analogue; `--archive --deep`
#   emits a named notice that no --deep checks exist in archive mode and continues (deep is
#   purely additive, so a loud notice is honest and a refusal would be gratuitous);
#   `--archive --strict` works unchanged (promotes archive-mode WARNs to exit-blocking, same
#   mechanism as base mode).
#
# --strict: opt-in only, never implicit (default behavior for every existing caller is
#   unchanged). Copies validate-artifact.sh's --strict semantics exactly: every WARN-level
#   finding joins FAIL-level findings in the exit-blocking total, so a WARN alone now causes
#   exit 1. D5: this makes Checks 3, 4, 8, 9, 10, AND 11 exit-blocking under --strict, not just
#   the two new checks introduced alongside D5 originally -- Check 8 and Check 9 were already
#   WARN-only before that task and gained no special exemption, and Checks 3 and 4 moved from
#   hard-FAIL to this same advisory-first posture afterward (unknown top-level/entry field --
#   see each check's own PROMOTION CRITERION below for the bar that moves them back to FAIL).
#   Check D6 (parentage integrity: self-parent, orphaned-parent, cyclic-parentage) joined this
#   same advisory-first/--strict-promotes list at introduction -- see its own PROMOTION CRITERION
#   comment at the check site for the specific bar that moves it to FAIL.
#   Documented here as a deliberate consequence, not hidden: no caller passes --strict against a
#   real repository store, so no existing invocation's behavior changes.
#
#   CALLER SET -- stated as a method plus a count, deliberately NOT as a hand-maintained
#   exhaustive list. An exhaustive list of this script's call sites goes stale on every new test
#   suite that copies it into a scratch deploy tree, and a reader cannot tell a stale list from a
#   complete one. Re-derive instead:
#       grep -rn 'validate-state\.sh' agent-system/extensions \
#         | grep -v '^agent-system/extensions/core/scripts/validate-state\.sh:'
#   then keep only lines where the path is a COMMAND WORD (preceded by `bash`/`exec`, or expanded
#   from a `*_SCRIPT` variable) or a `cp` into a scratch `.claude/scripts/` tree; discard the
#   large majority, which are prose mentions in markdown and comments.
#
#   What that method yields, by class rather than by name:
#     - PRODUCTION: 4 invocation sites. Two run base mode and grep one line out of the output
#       (`commands/task.md`'s `file_scope` advisory; `skills/skill-roadmap/SKILL.md` Stage 3
#       postflight). Two run `--deep`: `scripts/verify-deploy.sh` gate 10, and
#       `scripts/update-task-status.sh`'s `--depends-on-add` write-time cycle check -- the
#       latter's exit status is NEVER consulted, only the one cycle-verdict line is grepped out,
#       so a WARN there cannot block an edge add under any mode. None passes `--strict`.
#     - TEST: 7 suites reach it. Three call it directly (`test-init-specs.sh`,
#       `test-migrate-roadmap-to-milestones.sh`, and `test-validate-state.sh`, this script's own
#       suite); five copy it into a scratch deploy tree where the script under test calls it
#       (`test-orchestrate-suggest-next-batch.sh`, `test-orchestrate-cycle-plan.sh`,
#       `test-update-task-status.sh`, `test-migrate-roadmap-next-to-state.sh`,
#       `test-migrate-roadmap-to-milestones.sh`, which is in both classes). Of all of these,
#       `test-validate-state.sh` is the single caller anywhere that passes `--strict` -- and it
#       does so only against its own synthetic fixtures, never a live store.
#
#   So the conclusion is unconditional: no caller passes `--strict` against a real store.
#   BEHAVIOURAL CONSEQUENCE of Check 11's population (below), which scans TERMINAL tasks as well
#   as active ones: a store carrying glob-shaped file_scope entries on terminal tasks exits 1
#   under `--strict`. No caller in either class above is affected, since none passes `--strict`
#   against a live store; an opt-in `--strict` caller added later must expect this.
#
# STATE_FILE, when omitted, defaults to specs/state.json under the git toplevel of this SCRIPT's
# own directory (SCRIPT_DIR) -- independent of the caller's current working directory. When that
# toplevel cannot be determined (git unavailable, or SCRIPT_DIR not inside a git work tree), the
# script refuses loudly (exit 2) naming the probed SCRIPT_DIR, rather than guessing a repository
# to validate. Pass an explicit positional STATE_FILE to bypass this default entirely.
#
# --allow-artifact-removal <project_number>[:<type>] (repeatable): explicit, named opt-in for the
#   --deep per-type artifact-loss check below. `6` permits net artifact removal of any type for
#   project_number 6; `6:summary` permits it only for type "summary" on project_number 6. A
#   malformed value (non-integer project_number, or an empty type after ':') is a hard error,
#   exit 2 -- never a silent ignore.
#
# --fix: opt-in only, never implicit. Repairs Check 9 Class A (exact-duplicate) file_scope
#   entries, order-preservingly, then re-validates (repair-then-revalidate). Writes ONLY through a
#   DEPLOYED state-write.sh (a path matching */.claude/scripts/ or */.opencode/scripts/) --
#   candidates, in order: $SCRIPT_DIR/state-write.sh, $SCRIPT_DIR/../../.claude/scripts/, then the
#   git toplevel of STATE_FILE's own directory + /.claude/scripts/. Refuses loudly (exit 2, naming
#   every candidate checked) when none resolves; NEVER falls back to a hand-rolled write. Refuses
#   (exit 1) on unparseable JSON before attempting any repair. Class B (normalization-equivalent)
#   duplicates are never touched by --fix -- see Check 9 above. `--session-id SID` optionally
#   supplies the session id state-write.sh attributes the write to; a session id is
#   self-generated via lib/common.sh's common_session_id() when omitted.
#
# FILE_SCOPE_COARSE_MIN_OVERLAP (environment variable, optional, default 3): the minimum distinct
#   non-terminal-task blast radius (see Check 8 below) an entry must have, in addition to the
#   trailing-slash structural pre-filter, before it is flagged coarse. A non-integer value is a
#   hard error, exit 2 -- never a silent fallback to the default.
#
# Exit codes:
#   0 - valid (no FAIL-level finding; Checks 3, 4, 8, 9 and 11 below are WARN-only and never fail
#       the run in DEFAULT mode. Check 10 is split: its null_value sub-state FAILs in default mode
#       -- see Check 10 below -- while its missing_key and empty_array sub-states stay WARN-only)
#   1 - invalid (at least one FAIL-level finding), OR --fix given unparseable JSON, OR (under
#       --strict only) at least one WARN-level finding with zero FAIL-level findings
#   2 - environment error (file not found, jq unavailable, a required shared library could not be
#       found at any candidate path, a malformed --allow-artifact-removal value, a non-integer
#       FILE_SCOPE_COARSE_MIN_OVERLAP, a missing --session-id argument, or --fix unable to resolve
#       a deployed state-write.sh)
#
# Base-mode checks (always run):
#   - JSON is parsable
#   - required top-level fields present: next_project_number, active_projects
#   - Check 3 (WARN-only): no unknown top-level fields (mirrors the schema's
#     additionalProperties: false). Advisory-first, not hard-FAIL: the WARN message names the
#     field and the two remediations (model it in state-schema.json and mirror it into
#     KNOWN_TOP_LEVEL_FIELDS below, or run scripts/migrate-state-legacy-fields.sh if it is one of
#     the ruled-retired legacy fields). PROMOTION CRITERION (advisory-first, per
#     plan-format.md's "Enforcement level" subsection -- the same in-repo precedent Check 10 cites):
#     promote back to FAIL once (i) scripts/migrate-state-legacy-fields.sh has been run in every
#     consumer repo the maintainer runs this script in, and (ii) two consecutive schema additions
#     have landed with their KNOWN_TOP_LEVEL_FIELDS/KNOWN_ENTRY_FIELDS counterpart in the same
#     commit -- i.e. once the drift test in scripts/tests/test-validate-state.sh has demonstrably
#     held the schema/validator pair in sync twice. Until both hold, an unknown top-level field
#     stays advisory. --strict (see above) makes it exit-blocking today for an opt-in caller.
#   - Check 4 (WARN-only): no unknown active_projects[] entry fields (same mechanism, same
#     PROMOTION CRITERION as Check 3, scoped to definitions.projectEntry instead of the top level).
#   - every active_projects[].status value is a member of the closed 13-value enum
#     (scripts/lib/status-vocabulary.sh)
#   - every active_projects[].project_number is a number
#   - every active_projects[].task_type is a non-empty string
#   - Check 8 (WARN-only): coarse, whole-directory-root file_scope declarations. An entry is
#     flagged iff it is declared with a trailing slash (structural pre-filter) AND overlaps at
#     least FILE_SCOPE_COARSE_MIN_OVERLAP distinct OTHER non-terminal tasks, using the canonical
#     scopes_overlap_first predicate from scripts/lib/file-scope-overlap.sh. Non-terminal means
#     status not in {completed, abandoned, expanded}. Known, accepted limitation: a directory
#     declared WITHOUT a trailing slash is not flagged -- the alternative "no file extension"
#     heuristic produces false positives on every extensionless file, and this repo declares its
#     directories with trailing slashes in all observed live cases. Never blocking: this check
#     exists to surface declaration-quality issues at review/creation time, not to gate deploy.
#   - Check 9 (WARN-only): duplicate file_scope entries within a single task's own array, in two
#     labelled classes. Class A (exact duplicates -- the same string twice) is repairable via
#     --fix (see below). Class B (normalization-equivalent -- distinct strings that collapse
#     under the shared `norm` def, e.g. "a/" vs "a") is reported but never auto-repaired, since
#     choosing which spelling survives is a judgment call. Never blocking.
#   - Check 10 (SPLIT: null_value is FAIL, missing_key and empty_array stay WARN, in default
#     mode): missing / literal-null / empty-array file_scope, over the same non-terminal
#     population as Check 8/9. Absence is a property of the FIELD, not of an entry -- Checks 8/9
#     both silently skip it via the `// []` idiom, so this check exists specifically to make that
#     invisible-by-construction state visible. Reports three separately-labelled sub-states:
#     missing_key (the field is absent; WARN), null_value (a literal `null` -- a schema-default
#     violation; FAIL, promoted 2026-10-03 -- see PROMOTION below -- also
#     orchestrate-predispatch-review.sh's Class B territory, but that script only reviews a
#     caller-supplied batch, not the whole file, and its own repair rewrites a null to `[]` rather
#     than deleting the key, intentionally moving that one finding to the empty_array sub-state;
#     left untouched, out of scope here), and empty_array (an explicit `[]`, possibly a deliberate
#     "this task touches nothing" assertion; WARN). PROMOTION CRITERION (advisory-first, per
#     plan-format.md's "Enforcement level" subsection -- the in-repo precedent for this exact
#     rollout shape): promote missing_key and null_value from WARN to FAIL once no non-terminal
#     task under specs/ lacks a usable file_scope. PROMOTION PERFORMED 2026-10-03: null_value alone
#     was satisfiable on a live re-count (0 null_value findings, 28 missing_key findings) and was
#     promoted to FAIL in default mode; missing_key remains WARN because its own count is still
#     nonzero. empty_array stays advisory INDEFINITELY and is never a promotion candidate.
#     WRITER HISTORY: every historical literal-null `file_scope` traced to one commit
#     (BimodalLogic's c1e5f5c3d, 2026-07-27, a one-off path-reference repair that emptied some
#     file_scope arrays to `null` rather than omitting the key), remediated by a manual repair
#     (3f4599425, 2026-10-03). No live writer constructs this shape; `git log -S` additionally
#     surfaces archival/orchestration commits only because they REMOVED pre-existing nulls by
#     archiving the affected tasks, not because they wrote one. --strict (see below) makes all
#     three sub-states exit-blocking today for an opt-in caller, independent of this promotion.
#   - Check 11 (WARN-only): glob-shaped file_scope entries (containing `*`, `?`, or `[`), via the
#     canonical is_glob_entry predicate in scripts/lib/file-scope-overlap.sh. POPULATION: the FULL
#     active_projects array, terminal entries INCLUDED -- unlike Checks 8/9/10 above, which each
#     narrow to the non-terminal subset for a subject-specific reason this well-formedness check
#     does not share (see the check site's own comment for the evidence). Two WARN texts, keyed on
#     the finding's population, because the consequence differs: a NON-TERMINAL glob entry is
#     invisible to the symmetric Overlap predicate (Check 8 above) BY DESIGN -- see
#     context/patterns/file-footprint-overlap.md's Non-Goals -- so that WARN names the concrete
#     collision-detection consequence rather than calling the shape invalid; a TERMINAL glob entry
#     can no longer collide with any dispatch, so its WARN names the consequence that does still
#     apply (milestone-maturity rename resolution). A glob remains fully valid for the separate
#     Containment predicate (path_covered_by_scope(), consumed by git-snapshot.sh).
#     The PASS line NAMES the population it scanned (non-terminal and terminal entry counts) and
#     states that specs/archive/state.json's archived_projects/completed_projects are covered by
#     NO check here, so a PASS can never be read as a universal negative; the truncation line does
#     the same when findings exist, so the population travels with both verdicts.
#     PROMOTION CRITERION: advisory indefinitely -- globs remain legitimate for the Containment
#     consumer, so there is no promotion bar to reach; this is a deliberate permanent WARN, not an
#     oversight.
#   - Check 12 (FAIL-level, archive-aware, membership-based): next_project_number must be present,
#     numeric, and NOT already a number in use -- unioning active_projects with the sibling
#     archive/state.json's archived_projects / abandoned_projects / completed_projects, via the
#     shared lib/project-number-inuse.sh. Deliberately not "strictly greater than every
#     project_number in use": a counter sitting on a free number below some archive-held maximum
#     still PASSes, since the allocator this check guards never issues a number by comparing
#     against a maximum either. Closes the gap left by Check 2 (presence only) and the old
#     --deep-only uniqueness check below: a counter that already names an in-use number is now
#     detectable BEFORE an allocation from it can collide, not only after. specs/vault/** is
#     deliberately excluded (vault operations recycle that number space). Sibling expression that
#     must stay in sync: state-write.sh's `--allocate-into` bound, which sources the identical
#     shared library.
#   - active_projects[].project_number uniqueness (FAIL-level; promoted from --deep-only to base
#     mode, beside Check 12 -- formerly "Check D1" in the --deep block, which now only leaves a
#     pointer comment at its old site). An existing duplicate project_number is reported by a
#     plain run, not only under --deep; --deep still covers it, since base-mode checks run first.
#
# --archive mode checks (REPLACES Checks 2-12 and the --deep block entirely -- never runs them
# with relaxed arguments; this is what structurally prevents the "jq error -> zero lines ->
# false PASS" pattern the base-mode guard above also closes from recurring under --archive):
#   - Check A1: at least one of archived_projects / completed_projects is present, and each key
#     that IS present is an array. abandoned_projects is confirmed dead vocabulary (no writer
#     repo-wide) -- its presence, absence, or emptiness is a non-finding in all cases. No
#     next_project_number requirement (the archive has none).
#   - Check A2 (FAIL-level): every archived_projects[]/completed_projects[] project_number is a
#     number. Live-measured zero findings, so this stays FAIL-level from day one.
#   - Check A3 (WARN-only): project_name and task_type present and non-empty, per array.
#     WARN-level because a live measurement found 24 missing/empty task_type values in
#     completed_projects (project_name is already at zero). PROMOTION CRITERION: promote once a
#     live re-count reports zero missing/empty task_type findings too.
#   - Check A4 (WARN-only, permanent): status membership against a widened, archive-scoped
#     vocabulary -- the closed 13-value enum plus observed legacy values (orphan_archived at
#     minimum). No promotion bar: a value outside even the widened set stays WARN forever, so a
#     genuinely new value surfaces without ever regressing a clean archive.
#   - Check A5 (WARN-only): unknown per-entry fields, with TWO separate allowlists
#     (KNOWN_ARCHIVED_ENTRY_FIELDS / KNOWN_COMPLETED_ENTRY_FIELDS) since the two arrays have
#     materially different real field sets. Same PROMOTION CRITERION shape as Checks 3/4.
#   - Check A6 (WARN-only, permanent): duplicate project_number, within-array and cross-array.
#     Live-measured 24 cross-array duplicates on this repository's own archive -- promoting to
#     FAIL would immediately regress against real data, so this is a deliberate permanent WARN.
#   - Archive-mode unknown-top-level-key check (WARN-only): recognizes archived_projects /
#     completed_projects / abandoned_projects and nothing else.
#
# --deep mode additionally checks:
#   - TODO.md sync: regenerates TODO.md from STATE_FILE to a temp file via generate-todo.sh and
#     diffs it against STATE_FILE's sibling TODO.md (skipped with a note if no sibling TODO.md
#     exists, e.g. when validating an isolated fixture)
#   - dependency-graph integrity: dangling dependencies (a referenced project_number absent from
#     both active_projects and the sibling archive/state.json's archived/abandoned/completed
#     project arrays), self-references, and cycles
#   - parentage integrity (D6, WARN-level, advisory-first): self-referential parent_task
#     (parent_task == project_number), orphaned parent_task (absent from both active_projects and
#     the archive's terminal arrays -- an archived parent is expected, settled lineage, not a
#     finding), and cyclic parentage (a single-parent-pointer chain that revisits a node).
#     parent_task is a lineage pointer, NOT a dependency edge -- parent/child status combinations
#     are never examined
#   - terminal-status immutability (WARN-level, best-effort): compares each entry's current status
#     against the status recorded for the same project_number in the most recent git-committed
#     version of STATE_FILE, since state.json carries no previous-status field to diff against
#     in-place. Skipped with a WARN when STATE_FILE is not inside a git work tree or has no prior
#     committed version.
#   - per-type artifact-loss invariant (D5, FAIL-level): reusing the same prior git-committed
#     version fetched for the terminal-status check above, for every project_number present in
#     BOTH the prior and live active_projects, and for every distinct artifacts[].type (entries
#     with absent/null .type grouped under the sentinel "(untyped)"), the count of distinct paths
#     removed must not exceed the count of distinct paths added -- see
#     rules/state-management.md's "Artifacts Are Append-Only" subsection. A project_number present
#     in the prior version but absent from the live active_projects is skipped (archival, covered
#     elsewhere). Suppressible per (project_number[, type]) via --allow-artifact-removal; every
#     suppression is still logged, never silent. Skipped with the same style of warning as the
#     terminal-status check when the prior-commit fetch is unavailable.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
# Degrade-safe guarded source (context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy
# Emission Sites" subsection, Decision 1(c)): a missing lib falls back to a no-op fragment rather
# than a source-time failure.
_RR_LIB="${SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
# shellcheck source=lib/redeploy-remedy-lib.sh
[ -f "$_RR_LIB" ] && . "$_RR_LIB"
declare -F redeploy_remedy_fragment >/dev/null 2>&1 || redeploy_remedy_fragment() { printf '%s' ""; }

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

DEEP=false
STATE_FILE=""
ALLOW_ARTIFACT_REMOVAL=()
FIX_MODE=false
FIX_SESSION_ID=""
STRICT_MODE=false
ARCHIVE_MODE=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --deep)
      DEEP=true
      shift
      ;;
    --fix)
      FIX_MODE=true
      shift
      ;;
    --strict)
      STRICT_MODE=true
      shift
      ;;
    --archive)
      ARCHIVE_MODE=true
      shift
      ;;
    --session-id)
      if [[ $# -lt 2 ]]; then
        echo "ERROR: --session-id requires an argument" >&2
        exit 2
      fi
      FIX_SESSION_ID="$2"
      shift 2
      ;;
    --allow-artifact-removal)
      if [[ $# -lt 2 ]]; then
        echo "ERROR: --allow-artifact-removal requires an argument: <project_number>[:<type>]" >&2
        exit 2
      fi
      _aar_val="$2"
      _aar_proj="${_aar_val%%:*}"
      if [[ "$_aar_val" == *:* ]]; then
        _aar_type="${_aar_val#*:}"
        if [[ -z "$_aar_type" ]]; then
          echo "ERROR: --allow-artifact-removal: empty type after ':' in '$_aar_val'" >&2
          exit 2
        fi
      fi
      if ! [[ "$_aar_proj" =~ ^[0-9]+$ ]]; then
        echo "ERROR: --allow-artifact-removal: invalid project_number in '$_aar_val' (must be an integer)" >&2
        exit 2
      fi
      ALLOW_ARTIFACT_REMOVAL+=("$_aar_val")
      shift 2
      ;;
    --help|-h)
      # Dynamic range (never a hardcoded line count): prints every leading `#`-comment line
      # starting at line 2, stopping at the first non-`#` line (the blank line before
      # `set -uo pipefail`). A hardcoded `sed -n 'START,ENDp'` range went stale and silently
      # truncated --help output the moment Check 10/11 grew this header past its old end line --
      # this form cannot go stale again as the header grows.
      awk 'NR==1{next} /^#/{print; next} {exit}' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      STATE_FILE="$1"
      shift
      ;;
  esac
done

# ─── --archive flag-combination posture ────────────────────────────────────────────────────────
# Each combination gets an explicit, stated posture (see the --archive header paragraph above for
# the full rationale) rather than silently doing something meaningless.
if [[ "$ARCHIVE_MODE" == "true" && "$FIX_MODE" == "true" ]]; then
  echo "ERROR: --archive --fix is not supported -- --fix repairs only active-mode Check 9 (exact-duplicate file_scope entries), which has no archive-mode analogue." >&2
  exit 2
fi
if [[ "$ARCHIVE_MODE" == "true" && "$DEEP" == "true" ]]; then
  echo "NOTE: --archive --deep: no --deep checks exist in archive mode -- --deep is a no-op here."
fi

# Returns success (0) iff a prior (project_number, type) artifact-loss finding is covered by an
# --allow-artifact-removal entry. An entry without a ':type' suffix matches any type for that
# project_number; an entry with a ':type' suffix matches only that exact type.
allow_artifact_removal_matches() {
  local pnum="$1" ptype="$2" entry proj etype
  for entry in "${ALLOW_ARTIFACT_REMOVAL[@]:-}"; do
    [[ -z "$entry" ]] && continue
    proj="${entry%%:*}"
    if [[ "$entry" == *:* ]]; then
      etype="${entry#*:}"
    else
      etype=""
    fi
    if [[ "$proj" == "$pnum" ]] && { [[ -z "$etype" ]] || [[ "$etype" == "$ptype" ]]; }; then
      return 0
    fi
  done
  return 1
}

# default-resolution: script-anchored
# The omitted-argument default must name the repository this script was deployed into / loaded
# from, never the caller's ambient CWD. Cross-repo invocation (shell CWD in one repository,
# script loaded from a different repository's deploy) is normal in this architecture, and a
# CWD-relative default would silently validate the wrong repository, reporting a false positive
# against it. Resolution is depth-independent upward git-toplevel discovery from SCRIPT_DIR --
# deliberately NOT common_repo_root()'s caller-supplied hop count, because a single hop count
# cannot be correct for both of this script's live locations simultaneously (.claude/scripts/
# and agent-system/extensions/core/scripts/ sit at different depths below their repo roots).
# No silent fixed-hop fallback: when the script's own directory is not inside a git work tree,
# this refuses loudly (exit 2) rather than guessing -- that guess is exactly the fragility under
# repair. The explicit-positional-argument override is completely unaffected by any of this.
if [[ -z "$STATE_FILE" ]]; then
  if ! command -v git >/dev/null 2>&1; then
    echo -e "${RED}[FAIL]${NC} Cannot resolve the omitted-argument STATE_FILE default: git is not available to determine the script's own repository root (probed SCRIPT_DIR: $SCRIPT_DIR). Pass an explicit positional STATE_FILE instead." >&2
    exit 2
  fi
  _default_root="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
  if [[ -z "$_default_root" ]]; then
    echo -e "${RED}[FAIL]${NC} Cannot resolve the omitted-argument STATE_FILE default: SCRIPT_DIR ($SCRIPT_DIR) is not inside a git work tree. Pass an explicit positional STATE_FILE instead." >&2
    exit 2
  fi
  STATE_FILE="$_default_root/specs/state.json"
  echo "Default STATE_FILE resolved from the script's own location (not the caller's CWD): $STATE_FILE"
  _cwd_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
  if [[ -n "$_cwd_root" ]] && [[ "$_cwd_root" != "$_default_root" ]]; then
    echo "NOTE: the invoking CWD's git toplevel ($_cwd_root) differs from the script-anchored toplevel ($_default_root) -- using the script-anchored one: $STATE_FILE" >&2
  fi
fi

if [[ ! -f "$STATE_FILE" ]]; then
  echo -e "${RED}[FAIL]${NC} File not found: $STATE_FILE"
  exit 2
fi

# Canonicalize to an absolute path, strictly on the success path (the "File not found" message
# above is byte-unchanged because this runs only after that check passes): both the defaulted and
# explicit-argument STATE_FILE values are normalized identically, so the "Validating state file"
# banner below is self-diagnosing -- a false finding must name the repository it actually came
# from. Reuses this file's own existing cd/pwd idiom (already used by the --deep state_dir
# computation) rather than introducing a second normalization style.
STATE_FILE="$(cd "$(dirname "$STATE_FILE")" && pwd)/$(basename "$STATE_FILE")"

if ! command -v jq >/dev/null 2>&1; then
  echo -e "${RED}[FAIL]${NC} jq not available" >&2
  exit 2
fi

# ─── --fix: opt-in-only repair of exact-duplicate (Check 9 Class A) file_scope entries ─────────
# D3: writes ONLY through a DEPLOYED state-write.sh (matched against */.claude/scripts/ or
# */.opencode/scripts/) -- never a hand-rolled `jq > tmp && mv` sequence, which would reopen the
# two corruption channels state-write.sh's own header says it exists to close. Refuses loudly
# (exit 2) when no deployed copy resolves; never falls back to an in-script write. Class B
# (normalization-equivalent) entries are NEVER touched by --fix -- see D2. Repair-then-revalidate:
# this block does not exit early on success: execution falls through into the normal Checks 1-9
# (and --deep, if requested) below, re-reading $STATE_FILE fresh from disk.
if [[ "$FIX_MODE" == "true" ]]; then
  if ! jq empty "$STATE_FILE" 2>/dev/null; then
    echo -e "${RED}[FAIL]${NC} --fix refuses: unparseable JSON in $STATE_FILE"
    exit 1
  fi

  # Candidate order (D3): $SCRIPT_DIR/state-write.sh, then $SCRIPT_DIR/../../.claude/scripts/,
  # then the git toplevel of STATE_FILE's own directory + /.claude/scripts/. A candidate is only
  # accepted if it BOTH exists AND its own path matches a deployed-tree shape -- this is what
  # correctly excludes the source-store copy of state-write.sh (which sits right next to this
  # script and would otherwise satisfy the first candidate purely by existing).
  _fix_state_dir="$(cd "$(dirname "$STATE_FILE")" && pwd)"
  _fix_toplevel="$(git -C "$_fix_state_dir" rev-parse --show-toplevel 2>/dev/null || true)"
  FIX_STATE_WRITE_CANDIDATES=(
    "$SCRIPT_DIR/state-write.sh"
    "$SCRIPT_DIR/../../.claude/scripts/state-write.sh"
  )
  if [[ -n "$_fix_toplevel" ]]; then
    FIX_STATE_WRITE_CANDIDATES+=("$_fix_toplevel/.claude/scripts/state-write.sh")
  fi
  FIX_STATE_WRITE=""
  for _candidate in "${FIX_STATE_WRITE_CANDIDATES[@]}"; do
    if [[ -f "$_candidate" ]] && [[ "$_candidate" == *"/.claude/scripts/"* || "$_candidate" == *"/.opencode/scripts/"* ]]; then
      FIX_STATE_WRITE="$_candidate"
      break
    fi
  done
  if [[ -z "$FIX_STATE_WRITE" ]]; then
    echo "ERROR: --fix requires a DEPLOYED state-write.sh (path matching */.claude/scripts/ or */.opencode/scripts/); none found at any of:" >&2
    for _candidate in "${FIX_STATE_WRITE_CANDIDATES[@]}"; do
      echo "  $_candidate" >&2
    done
    echo "Deploy first (bash .claude/scripts/deploy-headless.sh), then re-run --fix. $(redeploy_remedy_fragment)" >&2
    exit 2
  fi

  # Order-preserving dedup filter (D3): `unique` sorts and must not be used. Only entries whose
  # file_scope is actually an array are touched
  # (`if (.file_scope|type) == "array" then ... else . end`). A type test is required rather than
  # a `has("file_scope")` presence test: `has()` returns true for a literal-null file_scope (the
  # key is present, so the reduce below would try to iterate over null and jq would abort),
  # whereas the type test only enters the reduce when there is actually an array to dedup. This
  # also satisfies the "never introduces a file_scope: [] field on an entry that never had one"
  # invariant for free -- a null-valued entry keeps its null and a key-absent entry stays absent,
  # both failing the type test and falling through to `else . end` -- and an entry whose
  # file_scope already has no duplicates is left byte-identical (the filter is idempotent there).
  _fix_report=$(jq -c '
    [ .active_projects[] | . as $t |
      select(has("file_scope")) |
      ($t.file_scope // []) as $fs |
      ($fs | reduce .[] as $x ([]; if index($x) then . else . + [$x] end)) as $dedup |
      select(($fs | length) != ($dedup | length)) |
      {project_number: $t.project_number, removed: (($fs | length) - ($dedup | length))}
    ]' "$STATE_FILE")
  _fix_count=$(jq 'length' <<< "${_fix_report:-[]}" 2>/dev/null || echo 0)
  if [[ -z "$_fix_count" || "$_fix_count" -eq 0 ]]; then
    echo "--fix: nothing to repair (no exact-duplicate file_scope entries found in $STATE_FILE)."
  else
    while IFS=$'\t' read -r _fp _fr; do
      [[ -z "$_fp" ]] && continue
      echo "--fix: project_number $_fp: removing $_fr exact-duplicate file_scope entry(ies)"
    done < <(jq -r '.[] | [(.project_number|tostring), (.removed|tostring)] | @tsv' <<< "$_fix_report")
    _fix_session="${FIX_SESSION_ID:-$(common_session_id)}"
    _fix_state_abs="$_fix_state_dir/$(basename "$STATE_FILE")"
    bash "$FIX_STATE_WRITE" \
      '.active_projects = [.active_projects[] | if (.file_scope|type) == "array" then .file_scope |= (reduce .[] as $x ([]; if index($x) then . else . + [$x] end)) else . end]' \
      --state-file "$_fix_state_abs" \
      --session-id "$_fix_session"
    _fix_rc=$?
    if [[ "$_fix_rc" -ne 0 ]]; then
      echo -e "${RED}[FAIL]${NC} --fix: state-write.sh failed (exit $_fix_rc); re-validating current on-disk state" >&2
    else
      echo "--fix applied via $FIX_STATE_WRITE."
    fi
  fi
  echo "Re-validating..."
  echo ""
fi

# --- Shared status-vocabulary library (deploy-tree-first / source-store-fallback) ---
VOCAB_LIB_CANDIDATES=(
  "$SCRIPT_DIR/lib/status-vocabulary.sh"
  "$SCRIPT_DIR/../../.claude/scripts/lib/status-vocabulary.sh"
)
VOCAB_LIB=""
for _candidate in "${VOCAB_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    VOCAB_LIB="$_candidate"
    break
  fi
done
if [[ -z "$VOCAB_LIB" ]]; then
  echo "ERROR: shared library status-vocabulary.sh not found at any of:" >&2
  for _candidate in "${VOCAB_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$VOCAB_LIB"

# --- Shared file-scope-overlap library (deploy-tree-first / source-store-fallback) ---
# Exports FILE_SCOPE_OVERLAP_JQ_DEFS -- the canonical, single-source-of-truth jq def text for the
# overlap predicate (norm / scopes_overlap_first). Check 8 below splices this text into its own
# jq -n program rather than re-deriving the algorithm locally -- see that library's own header.
FSO_LIB_CANDIDATES=(
  "$SCRIPT_DIR/lib/file-scope-overlap.sh"
  "$SCRIPT_DIR/../../.claude/scripts/lib/file-scope-overlap.sh"
)
FSO_LIB=""
for _candidate in "${FSO_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    FSO_LIB="$_candidate"
    break
  fi
done
if [[ -z "$FSO_LIB" ]]; then
  echo "ERROR: shared library file-scope-overlap.sh not found at any of:" >&2
  for _candidate in "${FSO_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$FSO_LIB"

# --- Shared project-number-inuse library (deploy-tree-first / source-store-fallback) ---
# Exports PNUM_INUSE_JQ_DEFS -- the canonical, single-source-of-truth jq def text for "a
# project_number is in use", the maximum active project_number, the next free number, and a
# number's location. Check 12 below splices this text into its own jq program rather than
# re-deriving the bound locally -- see that library's own header. Sibling expression that must
# stay in sync: scripts/state-write.sh's `--allocate-into` allocation prefix sources the same file.
PNUM_LIB_CANDIDATES=(
  "$SCRIPT_DIR/lib/project-number-inuse.sh"
  "$SCRIPT_DIR/../../.claude/scripts/lib/project-number-inuse.sh"
)
PNUM_LIB=""
for _candidate in "${PNUM_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    PNUM_LIB="$_candidate"
    break
  fi
done
if [[ -z "$PNUM_LIB" ]]; then
  echo "ERROR: shared library project-number-inuse.sh not found at any of:" >&2
  for _candidate in "${PNUM_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$PNUM_LIB"

# --- Shared route-verdict vocabulary library (deploy-tree-first / source-store-fallback) ---
# "route verdict" is the fourth, distinct sense of "verdict" -- see route-verdict-vocabulary.sh's
# own header. Check 15 below sources this rather than hardcoding either closed set.
ROUTE_VERDICT_LIB_CANDIDATES=(
  "$SCRIPT_DIR/lib/route-verdict-vocabulary.sh"
  "$SCRIPT_DIR/../../.claude/scripts/lib/route-verdict-vocabulary.sh"
)
ROUTE_VERDICT_LIB=""
for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    ROUTE_VERDICT_LIB="$_candidate"
    break
  fi
done
if [[ -z "$ROUTE_VERDICT_LIB" ]]; then
  echo "ERROR: shared library route-verdict-vocabulary.sh not found at any of:" >&2
  for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$ROUTE_VERDICT_LIB"

# --- FILE_SCOPE_COARSE_MIN_OVERLAP: default 3, hard error (exit 2) on a non-integer override ---
if [[ -n "${FILE_SCOPE_COARSE_MIN_OVERLAP:-}" ]]; then
  if ! [[ "$FILE_SCOPE_COARSE_MIN_OVERLAP" =~ ^[0-9]+$ ]]; then
    echo "ERROR: FILE_SCOPE_COARSE_MIN_OVERLAP must be a non-negative integer, got '$FILE_SCOPE_COARSE_MIN_OVERLAP'" >&2
    exit 2
  fi
  COARSE_MIN_OVERLAP="$FILE_SCOPE_COARSE_MIN_OVERLAP"
else
  COARSE_MIN_OVERLAP=3
fi

PASSED=0
FAILED=0
WARNINGS=0
# Base-mode unvalidatable-shape guard state, initialized here (not inside the ARCHIVE_MODE
# else-branch below) so it is always a bound variable under `set -u` -- the --deep block's own
# guard condition references it regardless of which mode branch actually ran.
_base_shape_ok=true

log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASSED=$((PASSED + 1)); }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; FAILED=$((FAILED + 1)); }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; WARNINGS=$((WARNINGS + 1)); }

echo "Validating state file: $STATE_FILE"
if [[ "$ARCHIVE_MODE" == "true" ]]; then
  echo "Mode: --archive"
else
  [[ "$DEEP" == "true" ]] && echo "Mode: base + --deep"
fi
echo ""

# ─── Check 1: JSON parsability ─────────────────────────────────────────────────────────────────
if jq empty "$STATE_FILE" 2>/dev/null; then
  log_pass "JSON is valid and parsable"
else
  echo -e "${RED}[FAIL]${NC} Invalid JSON: $(jq empty "$STATE_FILE" 2>&1)"
  echo ""
  echo "VALIDATION FAILED (invalid JSON)"
  exit 1
fi

if [[ "$ARCHIVE_MODE" == "true" ]]; then
  # ═══════════════════════════════════════════════════════════════════════════════════════════
  # --archive mode: a separate, parallel check set over archived_projects / completed_projects
  # (specs/archive/state.json's real shape). Routes around Checks 2-12 entirely -- never falls
  # through to the active-mode jq pipelines below, which is what structurally prevents the
  # "jq error -> zero lines -> false PASS" pattern (this task's defect) from recurring for this
  # file shape. See the --archive header paragraph for the full rationale.
  # ═══════════════════════════════════════════════════════════════════════════════════════════

  # ─── Check A1: top-level archive shape ───────────────────────────────────────────────────────
  # At least one of archived_projects / completed_projects must be present, and each key that IS
  # present must be an array. abandoned_projects is confirmed dead vocabulary (no writer
  # repo-wide, per research) -- its presence, absence, or emptiness is a non-finding in all three
  # cases; do not "helpfully" require it. No next_project_number requirement (the archive has
  # none).
  _a1_has_archived=false
  _a1_has_completed=false
  jq -e 'has("archived_projects")' "$STATE_FILE" >/dev/null 2>&1 && _a1_has_archived=true
  jq -e 'has("completed_projects")' "$STATE_FILE" >/dev/null 2>&1 && _a1_has_completed=true
  if [[ "$_a1_has_archived" == "false" && "$_a1_has_completed" == "false" ]]; then
    log_fail "Check A1: neither archived_projects nor completed_projects is present -- not a recognizable archive shape"
  else
    _a1_bad=""
    if [[ "$_a1_has_archived" == "true" ]]; then
      jq -e '(.archived_projects | type) == "array"' "$STATE_FILE" >/dev/null 2>&1 || _a1_bad="${_a1_bad}archived_projects "
    fi
    if [[ "$_a1_has_completed" == "true" ]]; then
      jq -e '(.completed_projects | type) == "array"' "$STATE_FILE" >/dev/null 2>&1 || _a1_bad="${_a1_bad}completed_projects "
    fi
    if [[ -n "$_a1_bad" ]]; then
      log_fail "Check A1: present but not an array: $_a1_bad"
    else
      log_pass "Check A1: at least one of archived_projects/completed_projects is present, and each present key is an array"
    fi
  fi

  # ─── Check A2: project_number is a number (per array) ──────────────────────────────────────
  # FAIL-level: a live measurement against this repository's own specs/archive/state.json found
  # zero non-numeric project_number values in either array, so this check does not collide with
  # existing data the way A3-A6 below do.
  _a2_bad_archived=$(jq -r '[(.archived_projects // [])[] | select((.project_number | type) != "number") | (.project_name // "unknown")] | join(",")' "$STATE_FILE")
  _a2_bad_completed=$(jq -r '[(.completed_projects // [])[] | select((.project_number | type) != "number") | (.project_name // "unknown")] | join(",")' "$STATE_FILE")
  if [[ -z "$_a2_bad_archived" && -z "$_a2_bad_completed" ]]; then
    log_pass "Check A2: all archived_projects[]/completed_projects[] project_number values are numbers"
  else
    [[ -n "$_a2_bad_archived" ]] && log_fail "Check A2: non-numeric project_number in archived_projects on entries: $_a2_bad_archived"
    [[ -n "$_a2_bad_completed" ]] && log_fail "Check A2: non-numeric project_number in completed_projects on entries: $_a2_bad_completed"
  fi

  # ─── Check A3: project_name and task_type present and non-empty (per array) ────────────────
  # WARN-level (not FAIL): a live measurement found zero missing/empty project_name values in
  # either array, but 24 missing/empty task_type values in completed_projects (all on entries
  # that also appear in archived_projects -- a historical reconciliation artifact, not an active
  # defect). Since the measured task_type count is nonzero, this check starts WARN-only for both
  # fields, per this script's established advisory-first idiom (see Checks 3/4/8/9/10/11 above).
  # PROMOTION CRITERION: promote to FAIL once a live re-count against every archive this script
  # validates reports zero missing/empty task_type findings (project_name is already at zero).
  _a3_bad_name_archived=$(jq -r '[(.archived_projects // [])[] | select((.project_name // "") == "") | (.project_number|tostring)] | join(",")' "$STATE_FILE")
  _a3_bad_name_completed=$(jq -r '[(.completed_projects // [])[] | select((.project_name // "") == "") | (.project_number|tostring)] | join(",")' "$STATE_FILE")
  _a3_bad_type_archived=$(jq -r '[(.archived_projects // [])[] | select((.task_type // "") == "") | (.project_number|tostring)] | join(",")' "$STATE_FILE")
  _a3_bad_type_completed=$(jq -r '[(.completed_projects // [])[] | select((.task_type // "") == "") | (.project_number|tostring)] | join(",")' "$STATE_FILE")
  if [[ -z "$_a3_bad_name_archived" && -z "$_a3_bad_name_completed" && -z "$_a3_bad_type_archived" && -z "$_a3_bad_type_completed" ]]; then
    log_pass "Check A3: all archived_projects[]/completed_projects[] entries have non-empty project_name and task_type"
  else
    [[ -n "$_a3_bad_name_archived" ]] && log_warn "Check A3: missing/empty project_name in archived_projects on project_number(s): $_a3_bad_name_archived"
    [[ -n "$_a3_bad_name_completed" ]] && log_warn "Check A3: missing/empty project_name in completed_projects on project_number(s): $_a3_bad_name_completed"
    [[ -n "$_a3_bad_type_archived" ]] && log_warn "Check A3: missing/empty task_type in archived_projects on project_number(s): $_a3_bad_type_archived"
    [[ -n "$_a3_bad_type_completed" ]] && log_warn "Check A3: missing/empty task_type in completed_projects on project_number(s): $_a3_bad_type_completed"
  fi

  # ─── Check A4: status enum membership (widened, archive-scoped vocabulary) ─────────────────
  # WARN-only, ALWAYS (never promoted to FAIL -- unlike A2/A3 above, this has no promotion bar):
  # the widened vocabulary is the closed 13-value enum (scripts/lib/status-vocabulary.sh, sourced
  # above, never re-listed) PLUS the observed terminal/legacy archive value(s) measured live
  # against this repository's own archive. A value outside even this widened set still only
  # WARNs, so a genuinely new/unexpected value surfaces without ever regressing a clean archive.
  ARCHIVE_LEGACY_STATUS_VALUES=(orphan_archived)
  _a4_bad=$(jq -r '[(.archived_projects // [])[], (.completed_projects // [])[] | select(.status != null) | .status] | unique | .[]' "$STATE_FILE" 2>/dev/null | while IFS= read -r st; do
    [[ -z "$st" ]] && continue
    status_vocabulary_is_valid "$st" && continue
    _known_legacy=0
    for _lv in "${ARCHIVE_LEGACY_STATUS_VALUES[@]}"; do
      [[ "$st" == "$_lv" ]] && _known_legacy=1 && break
    done
    [[ "$_known_legacy" -eq 1 ]] && continue
    printf '%s\n' "$st"
  done)
  if [[ -z "$_a4_bad" ]]; then
    log_pass "Check A4: all archive status values are members of the widened (13-value enum + legacy) vocabulary"
  else
    while IFS= read -r _a4_st; do
      [[ -z "$_a4_st" ]] && continue
      log_warn "Check A4: off-vocabulary archive status '$_a4_st' (not in the closed 13-value enum or the widened legacy set: ${ARCHIVE_LEGACY_STATUS_VALUES[*]})"
    done <<< "$_a4_bad"
  fi

  # ─── Check A5: unknown per-entry fields (two separate allowlists, one per array) ────────────
  # WARN-only: archived_projects[] and completed_projects[] have materially different real field
  # sets (measured live against this repository's own archive) -- merging them into one
  # allowlist would hide drift in both. The archive's field set has already drifted once (see
  # state-schema.json's header note) and will likely drift again, so this starts advisory, same
  # as Checks 3/4 above. PROMOTION CRITERION: identical shape to Checks 3/4's (see above).
  KNOWN_ARCHIVED_ENTRY_FIELDS=(
    abandon_reason archived_at artifacts created dependencies description effort file_scope
    last_updated next_artifact_number priority project_name project_number session_id status
    task_type title topic
  )
  # created_at (distinct from created above) added per Phase 5's live-writer verification: a
  # sparse archive entry shape carries this exact field name (not "created") with no "task_type"
  # field, present in historical archive data regardless of which implementation once produced
  # it -- a genuine known field shape, not yet present in this repository's own live archive, so
  # the Phase 3 measurement (which only inspected the live file) missed it. Modeled here rather
  # than left as a permanent WARN, since the field is real and documented, not evidence of drift.
  KNOWN_COMPLETED_ENTRY_FIELDS=(
    abandoned archived archived_at artifacts blockers blocks_note completion_summary created
    created_at dependencies description detected_artifacts effort file_scope last_updated
    memory_candidates next_artifact_number parent_task priority project_name project_number
    session_id source status subtasks task_type title topic
  )
  _a5_unknown_archived=$(jq -r '[(.archived_projects // [])[] | keys[]] | unique | .[]' "$STATE_FILE" 2>/dev/null | while IFS= read -r k; do
    known=0
    for kf in "${KNOWN_ARCHIVED_ENTRY_FIELDS[@]}"; do
      [[ "$k" == "$kf" ]] && known=1 && break
    done
    [[ "$known" -eq 0 ]] && printf '%s\n' "$k"
  done)
  _a5_unknown_completed=$(jq -r '[(.completed_projects // [])[] | keys[]] | unique | .[]' "$STATE_FILE" 2>/dev/null | while IFS= read -r k; do
    known=0
    for kf in "${KNOWN_COMPLETED_ENTRY_FIELDS[@]}"; do
      [[ "$k" == "$kf" ]] && known=1 && break
    done
    [[ "$known" -eq 0 ]] && printf '%s\n' "$k"
  done)
  if [[ -z "$_a5_unknown_archived" && -z "$_a5_unknown_completed" ]]; then
    log_pass "Check A5: no unknown archived_projects[]/completed_projects[] entry fields"
  else
    while IFS= read -r k; do
      [[ -z "$k" ]] && continue
      log_warn "Check A5: unknown entry field in archived_projects: $k (model it in KNOWN_ARCHIVED_ENTRY_FIELDS above)"
    done <<< "$_a5_unknown_archived"
    while IFS= read -r k; do
      [[ -z "$k" ]] && continue
      log_warn "Check A5: unknown entry field in completed_projects: $k (model it in KNOWN_COMPLETED_ENTRY_FIELDS above)"
    done <<< "$_a5_unknown_completed"
  fi

  # ─── Check A6: duplicate project_number (within-array and cross-array) ─────────────────────
  # WARN-only, NEVER FAIL: a live measurement against this repository's own archive found 0
  # within-array duplicates but 24 cross-array duplicates (the same project_number appearing in
  # both archived_projects and completed_projects -- historical reconciliation noise, not an
  # active defect). Promoting this to FAIL would immediately regress against this repository's
  # own current, real data, so it carries no promotion bar at all -- a deliberate permanent WARN.
  _a6_within_archived=$(jq -r '[.archived_projects[]?.project_number] | group_by(.) | map(select(length > 1) | .[0]) | map(tostring) | join(",")' "$STATE_FILE")
  _a6_within_completed=$(jq -r '[.completed_projects[]?.project_number] | group_by(.) | map(select(length > 1) | .[0]) | map(tostring) | join(",")' "$STATE_FILE")
  _a6_cross=$(jq -r '
    ([(.archived_projects // [])[].project_number]) as $a |
    ([(.completed_projects // [])[].project_number]) as $c |
    [$a[] | select(. as $x | $c | index($x) != null)] | unique | map(tostring) | join(",")
  ' "$STATE_FILE")
  if [[ -z "$_a6_within_archived" && -z "$_a6_within_completed" && -z "$_a6_cross" ]]; then
    log_pass "Check A6: no duplicate project_number values (within-array or cross-array)"
  else
    [[ -n "$_a6_within_archived" ]] && log_warn "Check A6: duplicate project_number within archived_projects: $_a6_within_archived"
    [[ -n "$_a6_within_completed" ]] && log_warn "Check A6: duplicate project_number within completed_projects: $_a6_within_completed"
    [[ -n "$_a6_cross" ]] && log_warn "Check A6: duplicate project_number across archived_projects and completed_projects (measured live count on this repository's own archive: 24): $_a6_cross"
  fi

  # ─── Archive-mode unknown-top-level-key check ───────────────────────────────────────────────
  # WARN-only. Recognizes archived_projects / completed_projects / abandoned_projects (the latter
  # confirmed dead vocabulary -- tolerated, never required) and nothing else.
  KNOWN_ARCHIVE_TOP_LEVEL_FIELDS=(archived_projects completed_projects abandoned_projects)
  _a_top_unknown=$(jq -r 'keys[]' "$STATE_FILE" 2>/dev/null | while IFS= read -r k; do
    known=0
    for kf in "${KNOWN_ARCHIVE_TOP_LEVEL_FIELDS[@]}"; do
      [[ "$k" == "$kf" ]] && known=1 && break
    done
    [[ "$known" -eq 0 ]] && printf '%s\n' "$k"
  done)
  if [[ -z "$_a_top_unknown" ]]; then
    log_pass "Check A1b: no unknown top-level fields (archived_projects/completed_projects/abandoned_projects only)"
  else
    while IFS= read -r k; do
      [[ -z "$k" ]] && continue
      log_warn "Check A1b: unknown top-level field in archive mode: $k"
    done <<< "$_a_top_unknown"
  fi

else
# ─── Check 2: Required top-level fields ────────────────────────────────────────────────────────
for field in next_project_number active_projects; do
  if jq -e --arg f "$field" 'has($f)' "$STATE_FILE" >/dev/null 2>&1; then
    log_pass "Required top-level field present: $field"
  else
    log_fail "Required top-level field missing: $field"
  fi
done

# ─── Base-mode unvalidatable-shape guard (evaluated once, after Check 2) ───────────────────────
# Checks 4-12 below are every one keyed off `.active_projects[]`; when that key is absent or not
# an array, jq's array-iteration operator raises a runtime error ("Cannot iterate over null")
# that each of those checks' own stderr handling turns into "zero bad entries found" -- Checks
# 8-11 (and Check 4) redirect that error to /dev/null and silently report PASS; Checks 5-7 leave
# it unredirected (so the raw jq error is visible on stderr) but still compute zero bad entries
# and PASS on the verdict itself. Either way, the result is misreported as "verified clean" when
# it is really "could not check" -- this is the concrete false-PASS failure mode the dispatch's
# requirement 2 names, confirmed by classifying every emitted line from a pre-fix run against
# specs/archive/state.json: all of Checks 4-11 false-PASS this way, not only 5-7 (the 3-check
# figure in the research report undercounted -- it only measured the VISIBLE jq-error lines,
# missing the 2>/dev/null-suppressed checks' SILENT false PASSes, which are the same defect).
# This guard closes the failure mode structurally: when it trips, Checks 4-12 (and --deep, which
# is equally dependent on active_projects) are skipped entirely rather than run with a condition
# their own jq pipelines cannot handle.
#
# FAIL-level, not WARN: an inability to validate the live state file is a hard defect in its own
# right, and the only file that legitimately has this shape is the archive, which now has its own
# explicit --archive mode (Phase 1). No legitimate live specs/state.json can trip this guard --
# the schema requires active_projects and every writer maintains it -- so no existing caller's
# behavior changes.
jq -e '(has("active_projects")) and ((.active_projects | type) == "array")' "$STATE_FILE" >/dev/null 2>&1 || _base_shape_ok=false
if [[ "$_base_shape_ok" == "false" ]]; then
  log_fail "Cannot validate: active_projects is absent or not an array -- Checks 4-12 (and --deep) were not run. This is an inability to validate, not a clean result. If the target is specs/archive/state.json (or another archive-shaped file), use --archive instead."
fi

# ─── Check 3: No unknown top-level fields ──────────────────────────────────────────────────────
# Mirrors context/schemas/state-schema.json's top-level additionalProperties: false. Hardcoded
# here (not parsed from the schema at runtime) matching validate-handoff.sh's own precedent of
# hand-coded required-field lists.
# RULED-RETIRED, deliberately NOT in this list: `artifacts`, `metadata`, top-level `last_updated`.
# These are pre-agent-system generator-era bookkeeping with no writer or reader anywhere in
# agent-system/ -- see context/reference/state-management-schema.md's "Retired Top-Level Fields"
# subsection for the per-field last-known-value record and scripts/migrate-state-legacy-fields.sh
# for the consumer-runnable removal tool. Do not "helpfully" re-admit them here.
KNOWN_TOP_LEVEL_FIELDS=(
  next_project_number default_task_type active_projects active_topics completed_projects
  repository_health version vault_count vault_history
  deployment_versions active_goal roadmap_batches roadmap_notes
  primary_goals roadmap_milestones roadmap_context roadmap_previous_batch
)
unknown_top=$(jq -r 'keys[]' "$STATE_FILE" 2>/dev/null | while IFS= read -r k; do
  known=0
  for kf in "${KNOWN_TOP_LEVEL_FIELDS[@]}"; do
    [[ "$k" == "$kf" ]] && known=1 && break
  done
  [[ "$known" -eq 0 ]] && printf '%s\n' "$k"
done)
# PROMOTION CRITERION (advisory-first, per plan-format.md's "Enforcement level" subsection --
# the same in-repo precedent Check 10 cites): promote this check back to FAIL once (i)
# scripts/migrate-state-legacy-fields.sh has been run in every consumer repo the maintainer runs
# this script in, and (ii) two consecutive schema additions have landed with their
# KNOWN_TOP_LEVEL_FIELDS counterpart in the same commit -- i.e. once the drift test in
# scripts/tests/test-validate-state.sh has demonstrably held the schema/validator pair in sync
# twice. Until both hold, an unknown top-level field is advisory, not blocking. --strict promotes
# it to exit-blocking today for an opt-in caller.
if [[ -z "$unknown_top" ]]; then
  log_pass "No unknown top-level fields (matches state-schema.json's additionalProperties: false)"
else
  while IFS= read -r k; do
    [[ -z "$k" ]] && continue
    log_warn "Unknown top-level field: $k (not in state-schema.json -- model it there and in KNOWN_TOP_LEVEL_FIELDS above, or run scripts/migrate-state-legacy-fields.sh if it is a known-retired legacy field)"
  done <<< "$unknown_top"
fi

if [[ "$_base_shape_ok" == "true" ]]; then
# ─── Check 4: No unknown per-entry fields ──────────────────────────────────────────────────────
# NOTE: this list duplicates context/schemas/state-schema.json's project-object properties and
# is kept in sync by hand. The pair IS drift-tested: scripts/tests/test-validate-state.sh asserts
# set equality in both directions between this array and the schema's
# definitions.projectEntry.properties, just as scripts/tests/test-status-vocabulary.sh guards the
# status enum. A one-sided edit therefore fails that suite outright; adding a field here without
# adding it to the schema, or vice versa, produces a validator that disagrees with the schema it
# enforces.
KNOWN_ENTRY_FIELDS=(
  project_number project_name status task_type title topic description session_id effort
  priority created last_updated dependencies dependency_rationale parent_task file_scope file_scope_removed artifacts next_artifact_number
  completion_summary roadmap_items memory_candidates
  hold_reason held_at prior_status research_questions
  blockers previous_status resume_phase researched migrated_from
  roadmap_annotation roadmap_ext_blocked milestone_disposition
  declared_abandon_on_completion declared_abandon_reason
  route_verdict route_verdict_history
  effort_budget depth_budget route_verdict_usage
  split_depth hold_until_condition
  blocked_cause
  audit_verdict audit_override
  external_prerequisites
)
unknown_entry=$(jq -r '.active_projects[] | keys[]' "$STATE_FILE" 2>/dev/null | sort -u | while IFS= read -r k; do
  known=0
  for kf in "${KNOWN_ENTRY_FIELDS[@]}"; do
    [[ "$k" == "$kf" ]] && known=1 && break
  done
  [[ "$known" -eq 0 ]] && printf '%s\n' "$k"
done)
# PROMOTION CRITERION: identical to Check 3's (see above), scoped to
# definitions.projectEntry/KNOWN_ENTRY_FIELDS instead of the top level.
if [[ -z "$unknown_entry" ]]; then
  log_pass "No unknown active_projects[] entry fields"
else
  while IFS= read -r k; do
    [[ -z "$k" ]] && continue
    bad_entries=$(jq -r --arg f "$k" '[.active_projects[] | select(has($f)) | .project_number] | join(",")' "$STATE_FILE")
    log_warn "Unknown entry field: $k (on project_number(s): $bad_entries -- model it in state-schema.json's definitions.projectEntry and in KNOWN_ENTRY_FIELDS above, or run scripts/migrate-state-legacy-fields.sh if applicable)"
  done <<< "$unknown_entry"
fi

# ─── Check 5: status enum membership ───────────────────────────────────────────────────────────
bad_status_count=0
while IFS=$'\t' read -r pnum status; do
  [[ -z "$pnum" ]] && continue
  if status_vocabulary_is_valid "$status"; then
    :
  else
    log_fail "project_number $pnum has off-schema status '$status' (not in the closed 13-value enum)"
    bad_status_count=$((bad_status_count + 1))
  fi
done < <(jq -r '.active_projects[] | [(.project_number|tostring), (.status // "__MISSING__")] | @tsv' "$STATE_FILE")
if [[ "$bad_status_count" -eq 0 ]]; then
  log_pass "All active_projects[].status values are members of the closed enum"
fi

# ─── Check 6: project_number is a number ───────────────────────────────────────────────────────
bad_pnum=$(jq -r '[.active_projects[] | select((.project_number | type) != "number") | (.project_name // "unknown")] | join(",")' "$STATE_FILE")
if [[ -z "$bad_pnum" ]]; then
  log_pass "All active_projects[].project_number values are numbers"
else
  log_fail "Non-numeric project_number on entries: $bad_pnum"
fi

# ─── Check 7: task_type is a non-empty string ──────────────────────────────────────────────────
bad_ttype=$(jq -r '[.active_projects[] | select(((.task_type | type) != "string") or (.task_type | length) == 0) | (.project_number|tostring)] | join(",")' "$STATE_FILE")
if [[ -z "$bad_ttype" ]]; then
  log_pass "All active_projects[].task_type values are non-empty strings"
else
  log_fail "Missing/empty task_type on project_number(s): $bad_ttype"
fi

# ─── Check 8: coarse (blast-radius) file_scope declarations (WARN-only, base mode) ─────────────
# D1: flagged iff the entry, as declared (pre-normalization), ends with "/" AND overlaps at least
# COARSE_MIN_OVERLAP distinct OTHER non-terminal tasks, via the canonical scopes_overlap_first
# predicate spliced from file-scope-overlap.sh (never re-derived locally). Non-terminal means
# status not in {completed, abandoned, expanded}; both sides of the comparison are filtered to
# non-terminal. WARN-only, always -- see the header note on why log_fail here would turn today's
# live declarations into deploy blockers.
_check8_prog="${FILE_SCOPE_OVERLAP_JQ_DEFS}
def is_terminal: . == \"completed\" or . == \"abandoned\" or . == \"expanded\";
(.active_projects) as \$all |
[ \$all[] | select(((.status // \"\") | is_terminal) | not) ] as \$nonterm |
[
  \$nonterm[] as \$task |
  (\$task.file_scope // [])[] as \$entry |
  select(\$entry | endswith(\"/\")) |
  (
    [
      \$nonterm[] as \$other |
      select(\$other.project_number != \$task.project_number) |
      select( scopes_overlap_first([\$entry]; (\$other.file_scope // [])) ) |
      \$other.project_number
    ] | unique
  ) as \$overlaps |
  select((\$overlaps | length) >= \$min) |
  {project_number: \$task.project_number, entry: \$entry, count: (\$overlaps | length), overlaps: \$overlaps}
] | sort_by(-.count, .project_number, .entry)"
coarse_findings=$(jq -c --argjson min "$COARSE_MIN_OVERLAP" "$_check8_prog" "$STATE_FILE" 2>/dev/null)
coarse_count=$(jq 'length' <<< "${coarse_findings:-[]}" 2>/dev/null || echo 0)
if [[ -z "$coarse_count" || "$coarse_count" -eq 0 ]]; then
  log_pass "No coarse (blast radius >= $COARSE_MIN_OVERLAP) file_scope declarations found"
else
  while IFS=$'\t' read -r _c8_pnum _c8_entry _c8_count _c8_overlaps; do
    [[ -z "$_c8_pnum" ]] && continue
    log_warn "Coarse file_scope declaration: project_number $_c8_pnum, entry '$_c8_entry' overlaps $_c8_count distinct non-terminal task(s): $_c8_overlaps"
  done < <(jq -r '.[:10][] | [(.project_number|tostring), .entry, (.count|tostring), (.overlaps | map(tostring) | join(","))] | @tsv' <<< "$coarse_findings")
  if [[ "$coarse_count" -gt 10 ]]; then
    _c8_remaining=$((coarse_count - 10))
    log_warn "... and $_c8_remaining more coarse file_scope declaration(s) not shown (see FILE_SCOPE_COARSE_MIN_OVERLAP to narrow)"
  fi
fi

# ─── Check 9: duplicate file_scope entries (WARN-only, base mode) ──────────────────────────────
# D2: two distinct, separately-labelled classes, computed per task's own file_scope array (no
# cross-task comparison, unlike Check 8). Class A (exact duplicates -- the same string appears
# twice) is repairable by --fix (Phase 4); Class B (normalization-equivalent -- distinct strings
# that collapse to the same value under the canonical `norm` def, e.g. "a/" vs "a") is reported
# but never auto-repaired, since choosing which spelling survives is a judgment call. `norm` is
# reused from the spliced $FILE_SCOPE_OVERLAP_JQ_DEFS, never re-derived locally. WARN-only, always.
_check9_prog="${FILE_SCOPE_OVERLAP_JQ_DEFS}
[
  .active_projects[] | . as \$task |
  (\$task.file_scope // []) as \$fs |
  (\$fs | group_by(.) | map(select(length > 1) | {value: .[0], count: length})) as \$classA |
  (
    (\$fs | unique) as \$uniq |
    [
      range(0; \$uniq | length) as \$i |
      range(\$i + 1; \$uniq | length) as \$j |
      (\$uniq[\$i]) as \$a | (\$uniq[\$j]) as \$b |
      select((\$a | norm) == (\$b | norm)) |
      {a: \$a, b: \$b}
    ]
  ) as \$classB |
  select((\$classA | length) > 0 or (\$classB | length) > 0) |
  {project_number: \$task.project_number, classA: \$classA, classB: \$classB}
]"
dup_findings=$(jq -c "$_check9_prog" "$STATE_FILE" 2>/dev/null)
dup_count=$(jq 'length' <<< "${dup_findings:-[]}" 2>/dev/null || echo 0)
if [[ -z "$dup_count" || "$dup_count" -eq 0 ]]; then
  log_pass "No duplicate file_scope entries found (exact or normalization-equivalent)"
else
  while IFS=$'\t' read -r _c9_pnum _c9_value _c9_count; do
    [[ -z "$_c9_pnum" ]] && continue
    log_warn "Duplicate file_scope entry (Class A, exact -- repairable by --fix): project_number $_c9_pnum, entry '$_c9_value' appears $_c9_count times"
  done < <(jq -r '.[] | .project_number as $p | .classA[] | [($p|tostring), .value, (.count|tostring)] | @tsv' <<< "$dup_findings")
  while IFS=$'\t' read -r _c9_pnum _c9_a _c9_b; do
    [[ -z "$_c9_pnum" ]] && continue
    log_warn "Duplicate file_scope entry (Class B, normalization-equivalent -- NOT auto-repaired): project_number $_c9_pnum, entries '$_c9_a' and '$_c9_b' collide after normalization"
  done < <(jq -r '.[] | .project_number as $p | .classB[] | [($p|tostring), .a, .b] | @tsv' <<< "$dup_findings")
fi

# ─── Check 10: missing / null / empty file_scope (SPLIT: null_value FAILs, others WARN) ────────
# D1: file_scope ABSENCE is a property of the FIELD, not of an entry -- a different question from
# Check 8 (blast radius) and Check 9 (intra-array duplication), both of which legitimately operate
# on an entry LIST and are silently skipped (via the `// []` idiom) whenever file_scope is absent,
# null, or empty. This check makes that invisible-by-construction state visible, over the same
# non-terminal population as Check 8/9 (status not in {completed, abandoned, expanded}).
#
# D2: reports THREE separately-labelled sub-states, never one merged count:
#   - missing_key  -- the field is absent entirely (an omission). WARN.
#   - null_value   -- a literal `null` (a schema-default violation). FAIL, promoted 2026-10-03 --
#                     see PROMOTION below. Also orchestrate-predispatch-review.sh's Class B
#                     territory, but that script only reviews a caller-supplied batch, never the
#                     whole state file, and its own repair rewrites a null to `[]` (moving that one
#                     finding to the empty_array sub-state) rather than deleting the key --
#                     intentional, pre-existing, and out of scope here.
#   - empty_array  -- an explicit `[]` (possibly a deliberate "this task touches nothing"
#                     assertion, not necessarily an omission). WARN, advisory indefinitely.
# Labelled separately so a promotion can bind to a subset, as the null_value promotion below does.
# Supporting data point: a historical BimodalLogic measurement of "22 lacking a usable value"
# tallied missing-key plus literal-null and EXCLUDED empty-array -- i.e. that original measurement
# already treated empty-array as the lesser concern.
#
# PROMOTION CRITERION (advisory-first, per plan-format.md's "Enforcement level" subsection -- the
# in-repo precedent for this exact rollout shape: a missing field warns, never fails, until usage
# converges). Promote missing_key and null_value from WARN to FAIL once no non-terminal task under
# specs/ lacks a usable file_scope. The empty_array sub-state stays advisory INDEFINITELY and is
# never a promotion candidate -- an explicit `[]` may be a deliberate assertion.
#
# PROMOTION PERFORMED 2026-10-03 (null_value only): a live re-count over BimodalLogic's
# specs/state.json gave null_value: 0, missing_key: 28, empty_array: 0 across 56 non-terminal
# tasks -- null_value alone satisfies the criterion even though missing_key does not (28 remaining,
# all on never-planned tasks, the correct by-design state for a task that has never been planned,
# never a defect). null_value is promoted to FAIL below; missing_key and empty_array are
# unaffected and remain WARN.
#
# WRITER HISTORY: every historical literal-null file_scope traced to one BimodalLogic commit
# (c1e5f5c3d, 2026-07-27, a one-off path-reference repair that emptied some file_scope arrays to
# `null` rather than omitting the key), remediated by a manual repair (3f4599425, 2026-10-03). No
# live writer constructs this shape; `git log -S` additionally surfaces archival/orchestration
# commits only because they REMOVED pre-existing nulls by archiving the affected tasks, not
# because they wrote one.
#
# `--strict` (the flag -- see the `--strict:` section in this file's header usage block, NOT a
# check named "Check 11"; the former parenthetical here misread the flag as a check) makes
# missing_key and empty_array exit-blocking today for an opt-in caller, same as before the
# promotion; it is orthogonal to the null_value FAIL added here and cannot double-count (FAILED
# and WARNINGS are disjoint counters). That header section also carries the re-verified caller
# enumeration and the one behavioural consequence of Check 11's widened population below.
_check10_prog="
def is_terminal: . == \"completed\" or . == \"abandoned\" or . == \"expanded\";
(.active_projects) as \$all |
[ \$all[] | select(((.status // \"\") | is_terminal) | not) ] as \$nonterm |
{
  denominator: (\$nonterm | length),
  findings: [
    \$nonterm[] |
    (if (has(\"file_scope\") | not) then \"missing_key\"
     elif (.file_scope == null) then \"null_value\"
     elif (.file_scope == []) then \"empty_array\"
     else empty end) as \$sub_state |
    {project_number: .project_number, project_name: (.project_name // \"\"), sub_state: \$sub_state}
  ] | sort_by(.project_number)
}"
_check10_result=$(jq -c "$_check10_prog" "$STATE_FILE" 2>/dev/null)
scope_denominator=$(jq -r '.denominator // 0' <<< "${_check10_result:-null}" 2>/dev/null || echo 0)
scope_findings=$(jq -c '.findings // []' <<< "${_check10_result:-null}" 2>/dev/null || echo '[]')
scope_count=$(jq 'length' <<< "${scope_findings:-[]}" 2>/dev/null || echo 0)
scope_missing=$(jq '[.[] | select(.sub_state == "missing_key")] | length' <<< "$scope_findings" 2>/dev/null || echo 0)
scope_null=$(jq '[.[] | select(.sub_state == "null_value")] | length' <<< "$scope_findings" 2>/dev/null || echo 0)
scope_empty=$(jq '[.[] | select(.sub_state == "empty_array")] | length' <<< "$scope_findings" 2>/dev/null || echo 0)
if [[ -z "$scope_count" || "$scope_count" -eq 0 ]]; then
  log_pass "No missing/null/empty file_scope found among $scope_denominator non-terminal task(s)"
else
  log_warn "file_scope visibility: $scope_missing missing-key, $scope_null literal-null, $scope_empty empty-array, out of $scope_denominator non-terminal task(s)"
  if [[ "$scope_null" -gt 0 ]]; then
    log_fail "file_scope literal-null: $scope_null finding(s) -- a literal null violates the schema default; the key must be OMITTED when no scope is known (matching Create Task Mode's shape), never written as null"
  fi
  # null_value findings are FAIL-level and reported untruncated, independent of the WARN display
  # cap below -- a cap that excluded them would make the promotion cosmetic once missing_key/
  # empty_array findings outnumber 10 (see the PROMOTION PERFORMED comment above).
  while IFS=$'\t' read -r _c10_pnum _c10_sub _c10_name; do
    [[ -z "$_c10_pnum" ]] && continue
    log_fail "file_scope $_c10_sub: project_number $_c10_pnum ($_c10_name)"
  done < <(jq -r '[.[] | select(.sub_state == "null_value")][] | [(.project_number|tostring), .sub_state, .project_name] | @tsv' <<< "$scope_findings")
  # missing_key/empty_array findings stay WARN, capped at the first 10 sorted by project_number --
  # the pre-promotion display behavior, unchanged except that the cap now applies to the WARN
  # population only, so the "N more" arithmetic below stays truthful.
  _c10_warn_findings=$(jq -c '[.[] | select(.sub_state != "null_value")]' <<< "$scope_findings")
  _c10_warn_count=$((scope_missing + scope_empty))
  while IFS=$'\t' read -r _c10_pnum _c10_sub _c10_name; do
    [[ -z "$_c10_pnum" ]] && continue
    log_warn "file_scope $_c10_sub: project_number $_c10_pnum ($_c10_name)"
  done < <(jq -r '.[:10][] | [(.project_number|tostring), .sub_state, .project_name] | @tsv' <<< "$_c10_warn_findings")
  if [[ "$_c10_warn_count" -gt 10 ]]; then
    _c10_remaining=$((_c10_warn_count - 10))
    log_warn "... and $_c10_remaining more file_scope visibility finding(s) not shown"
  fi
fi

# ─── Check 11: glob-shaped file_scope entries (WARN-only, base mode) ───────────────────────────
# D7: uses the canonical is_glob_entry predicate spliced from FILE_SCOPE_OVERLAP_JQ_DEFS (never a
# locally re-derived regex) -- same character class as path_covered_by_scope()'s and
# orchestrate-cycle-plan.sh's _sibling_territory_classify_entry()'s existing bash transcriptions.
# D6: a glob entry is invisible to the symmetric Overlap predicate (Check 8 above) BY DESIGN --
# context/patterns/file-footprint-overlap.md's Non-Goals section excludes glob matching from
# Overlap deliberately -- so the WARN below states that concrete consequence, never that the
# shape is invalid: a glob remains fully legitimate for the separate Containment predicate
# (path_covered_by_scope() below, consumed by git-snapshot.sh), which already matches it
# correctly.
#
# POPULATION: the FULL active_projects array, terminal entries INCLUDED -- deliberately NOT the
# non-terminal narrowing Checks 8/9/10 use. Those three narrowings are not transferable here:
# Check 8's subject is collision-time blast radius and Checks 9/10's is scope presence AT DISPATCH
# TIME, each of which is meaningless for a task no dispatch will ever touch again; this check's
# subject is entry WELL-FORMEDNESS, which does not expire when a task finishes. A terminal task
# keeps whatever file_scope it carried and that scope is still read by live consumers, so scanning
# only the non-terminal subset made every terminal entry structurally invisible to the one check
# whose job is to find malformed ones -- and made its PASS line assert a universal negative it had
# never tested.
#
# MEASURED COST of the widened population (the reason this is nearly free rather than a trade):
# across 27 deployed stores on one machine (779 active_projects entries, 278 terminal), widening
# produced 5 new WARN findings in total, every one a legitimate glob; 25 of the 27 stores,
# including this one, produced none. Runtime: +4 ms on a 1.3 MB store, +2 ms on a synthetic 9.7 MB
# store (776 projects, 752 terminal, 7,027 entries) -- the delta does not grow with the terminal
# population because jq's parse of the file dominates both.
#
# TWO WARN TEXTS, keyed on the finding's own population, because the consequence genuinely
# differs. The non-terminal text is kept VERBATIM (the fixture greps it literally and it is
# deliberately parallel to orchestrate-predispatch-review.sh's Class G message). A terminal entry
# cannot collide with any dispatch, so emitting that same text over one would trade a false PASS
# for a false explanation; the terminal text names the consequence that does still apply --
# lib/milestone-maturity-lib.sh's milestone_maturity_member_file_scope reads the entry and
# _mml_resolve_renames's exact-match substitution leaves it unrewritten.
#
# SCOPE STATEMENT on both exits: the PASS line and the truncation line each name the populations
# actually scanned and state that specs/archive/state.json's archived_projects/completed_projects
# are reached by NO check here (that store carries 7,027 scope entries, 28 of them glob-shaped --
# a Check A7 over the archive arrays is a separate change against a parallel check set, not
# something this check can quietly absorb). It rides log_pass and never a new log_warn: there is
# no info channel in this script, every log_warn increments WARNINGS, and a scope statement
# emitted as a WARN would make `--strict` exit 1 against every store unconditionally.
_check11_prog="${FILE_SCOPE_OVERLAP_JQ_DEFS}
def is_terminal: . == \"completed\" or . == \"abandoned\" or . == \"expanded\";
(.active_projects) as \$all |
{
  nonterm_entries: ([ \$all[] | select(((.status // \"\") | is_terminal) | not) | (.file_scope // [])[] ] | length),
  term_entries: ([ \$all[] | select((.status // \"\") | is_terminal) | (.file_scope // [])[] ] | length),
  findings: ([
    \$all[] as \$task |
    (\$task.file_scope // [])[] as \$entry |
    select(\$entry | is_glob_entry) |
    {project_number: \$task.project_number, entry: \$entry, terminal: ((\$task.status // \"\") | is_terminal)}
  ] | sort_by(.project_number, .entry))
}"
_check11_result=$(jq -c "$_check11_prog" "$STATE_FILE" 2>/dev/null)
_c11_nonterm_entries=$(jq -r '.nonterm_entries // 0' <<< "${_check11_result:-null}" 2>/dev/null || echo 0)
_c11_term_entries=$(jq -r '.term_entries // 0' <<< "${_check11_result:-null}" 2>/dev/null || echo 0)
glob_findings=$(jq -c '.findings // []' <<< "${_check11_result:-null}" 2>/dev/null || echo '[]')
glob_count=$(jq 'length' <<< "${glob_findings:-[]}" 2>/dev/null || echo 0)
[[ -z "$_c11_nonterm_entries" ]] && _c11_nonterm_entries=0
[[ -z "$_c11_term_entries" ]] && _c11_term_entries=0
[[ -z "$glob_count" ]] && glob_count=0
# The scope statement is built once and appended to BOTH exits, so a reader can never see a
# Check 11 verdict without seeing which population produced it.
_c11_scope_statement="scanned $_c11_nonterm_entries non-terminal and $_c11_term_entries terminal active_projects file_scope entry(ies); specs/archive/state.json's archived_projects/completed_projects are covered by no check"
if [[ "$glob_count" -eq 0 ]]; then
  log_pass "No glob-shaped file_scope entries found -- $_c11_scope_statement"
else
  _c11_term_count=$(jq '[.[] | select(.terminal)] | length' <<< "$glob_findings" 2>/dev/null || echo 0)
  [[ -z "$_c11_term_count" ]] && _c11_term_count=0
  _c11_nonterm_count=$((glob_count - _c11_term_count))
  # Leading summary line, modelled on Check 10's own -- it carries the scope statement on a
  # findings-present verdict REGARDLESS of whether the 10-item display cap is reached, so the
  # population travels with every Check 11 verdict rather than only with PASS and truncation.
  log_warn "Glob-shaped file_scope entries: $_c11_nonterm_count non-terminal, $_c11_term_count terminal -- $_c11_scope_statement"
  while IFS=$'\t' read -r _c11_pnum _c11_term _c11_entry; do
    [[ -z "$_c11_pnum" ]] && continue
    if [[ "$_c11_term" == "true" ]]; then
      log_warn "Glob-shaped file_scope entry on a terminal task: project_number $_c11_pnum, entry '$_c11_entry' -- the task is finished, so no dispatch can collide with it; what still applies is that lib/milestone-maturity-lib.sh's milestone_maturity_member_file_scope reads this entry and _mml_resolve_renames's exact-match substitution leaves it unrewritten, so a renamed path never resolves. Correct the entry in place (a trailing '*' left by an \`ls -F\` capture is the common cause) rather than declaring a directory entry"
    else
      log_warn "Glob-shaped file_scope entry: project_number $_c11_pnum, entry '$_c11_entry' -- invisible to overlap-based collision detection (Check 8 above, and orchestrate-predispatch-review.sh Classes C/D/E); declare a directory or file entry instead if collision detection must see it"
    fi
  done < <(jq -r '.[:10][] | [(.project_number|tostring), (.terminal|tostring), .entry] | @tsv' <<< "$glob_findings")
  if [[ "$glob_count" -gt 10 ]]; then
    _c11_remaining=$((glob_count - 10))
    log_warn "... and $_c11_remaining more glob-shaped file_scope entry(ies) not shown ($_c11_nonterm_count non-terminal, $_c11_term_count terminal; $_c11_scope_statement)"
  fi
fi

# ─── Check 12: next_project_number membership against the in-use set (archive-aware) ───────────
# Base-mode, archive-aware counter-staleness check. Closes the detection gap Check 2 (presence
# only) and Check D1 (--deep-only uniqueness) leave open: nothing before this check ever compared
# next_project_number against the numbers actually in use, so a counter that had fallen behind was
# reportable only AFTER a collision already existed, and only under --deep. This check fires in
# base mode, before any number is allocated from the stale counter.
#
# Membership-based, not max-based: FAILs only when the counter is absent, non-numeric, or itself
# already a number IN USE (unioning active_projects with the sibling archive/state.json's
# archived_projects / abandoned_projects / completed_projects) -- never merely because it falls
# short of some combined maximum. A counter sitting on a free number below that maximum PASSes:
# an archive-held number above the counter does not make the counter stale, since the allocator
# that consumes this check never issues a number by comparing against a maximum either (it
# derives the smallest free number above the active max instead -- see
# lib/project-number-inuse.sh's pnum_next_free).
#
# specs/vault/** is deliberately excluded from this bound: a vault operation (commands/todo.md
# Step 5.7) moves specs/archive/ into specs/vault/{NN-vault}/, renumbers active tasks down, and
# resets the counter to max_active + 1 -- recycling the vacated number space is the point of that
# operation, and counting vaulted numbers here would make every post-vault state permanently FAIL.
#
# Sibling expression that must stay in sync: scripts/state-write.sh's `--allocate-into` allocation
# prefix sources the identical shared lib/project-number-inuse.sh under the specs/.scope-lock
# mutex. A change to the bound here without a matching change there is exactly the drift both
# scripts' comments warn against, and scripts/tests/test-validate-state.sh fixture (g) asserts
# the two agree.
#
# A single jq invocation over the live file, with the archive supplied as a slurped argument (an
# empty object when no sibling archive exists) -- down from the former two separate invocations,
# since lib/project-number-inuse.sh's own defs compute everything (in-use set, active max, next
# free number, and this counter's location) in one pass. state_dir is not assigned until ~line
# 1147 inside the --deep block, so the archive sibling is resolved locally here under its own
# name.
_c12_state_dir="$(cd "$(dirname "$STATE_FILE")" && pwd)"
_c12_archive="$_c12_state_dir/archive/state.json"
if [[ -f "$_c12_archive" ]]; then
  _c12_archive_args=(--slurpfile __c12_archive_raw "$_c12_archive")
else
  _c12_archive_args=(--argjson __c12_archive_raw '[]')
fi
IFS=$'\t' read -r _c12_status _c12_counter _c12_loc _c12_next_free < <(jq -r "${_c12_archive_args[@]}" \
  "${PNUM_INUSE_JQ_DEFS}"'
  ($__c12_archive_raw[0] // {}) as $pnum_archive_doc |
  (if has("next_project_number") then
     (.next_project_number | if type == "number" then {status: "OK", ctr: .} else {status: "NOT_A_NUMBER", ctr: null} end)
   else {status: "MISSING", ctr: null} end) as $c |
  (pnum_next_free($pnum_archive_doc)) as $free |
  (if $c.ctr == null then null else pnum_location($c.ctr; $pnum_archive_doc) end) as $loc |
  [$c.status, ($c.ctr | tostring), ($loc // "FREE"), ($free | tostring)] | @tsv
  ' "$STATE_FILE" 2>/dev/null)
_c12_repair="bash agent-system/extensions/core/scripts/state-write.sh '.next_project_number = $_c12_next_free' --session-id SID '$STATE_FILE'"
if [[ "$_c12_status" == "MISSING" || "$_c12_status" == "NOT_A_NUMBER" ]]; then
  log_fail "Check 12: next_project_number is absent or not a number (Check 2 above only tests presence, not value) -- cannot confirm it names a free number. The correct value is $_c12_next_free. Repair: $_c12_repair"
elif [[ "$_c12_loc" != "FREE" ]]; then
  log_fail "Check 12: next_project_number ($_c12_counter) is already in use in $_c12_loc -- a counter naming an in-use number can issue a DUPLICATE project_number. The correct value is $_c12_next_free. Repair: $_c12_repair"
else
  log_pass "Check 12: next_project_number ($_c12_counter) names a free number"
fi

# ─── Check 13: roadmap entry integrity (WARN-only, base mode) ──────────────────────────────────
# PROMOTION CRITERION: identical shape to Checks 8-11's (see above) -- promote to FAIL once
# roadmap-agent/skill-roadmap has been the sole writer of the roadmap entries across two
# consecutive /roadmap runs with zero WARN-level findings from this check. --strict promotes it
# to exit-blocking today for an opt-in caller, same as Checks 8-11.
#
# Two shapes are checked, each under its own path prefix:
#
# Milestone shape -- roadmap_milestones[i].batches[j]:
#   (a) task_ids and done_ids together non-empty (task_ids alone MAY be empty once state-
#       write.sh has pruned every member into done_ids -- that is a wholly-done
#       batch, not an empty one, and is never a finding); every task_ids member resolvable in
#       active_projects or the sibling archive/state.json. A member that is abandoned or
#       expanded WARNs; any terminal member of a CLOSED milestone WARNs; a completed member of
#       an open milestone does NOT (it stays in its batch so the milestone's derived progress
#       counts it) -- in practice this arm now fires only on a store predating the write-layer
#       prune, since the prune itself moves a terminal member into done_ids before this check
#       ever runs. A member recorded in done_ids is a recorded completion, never a batch member
#       awaiting dispatch, so it is checked by its OWN clause (a2) below, never re-checked here.
#   (a2) done_ids, when present, is an array; every member resolvable the same way a task_ids
#        member is (active_projects or the archive); and no id appears in both task_ids and
#        done_ids of the same batch (the write layer treats the two as disjoint by
#        construction, and a store carrying both is corrupt, not merely stale).
#   (b) no task id appears in more than one batch across all milestones
#   (c) batch description present, non-empty, and <= 100 characters; batch flags (optional)
#       <= 60 characters
#   (d) milestone id unique; title and aim non-empty and within their bounds (80 / 300)
#   (e) progress.closed, when present, requires progress.status == "closed". Its PRESENCE is
#       not required: no consumer reads the field (roadmap-format.md records it as not
#       rendered, and a closed milestone renders "completed, ready to slice" with no date),
#       so demanding it only invited a guessed date into a durable record.
#   (o) progress.status == "active" together with review.state == "merged" WARNs -- the stale
#       combination state-write.sh's own reset now clears on a reopen or a member
#       add; a store already carrying it either predates that write-layer reset or was hand-
#       edited around it, and the remedy is a single write through state-write.sh (which
#       clears it as an unconditional side effect of its own locked transform), never a hand
#       edit of the review key.
#   (o-landed) landed-aware successor (specs/931), gated on at least one declared landing_lines
#       id existing at all: a CLOSED milestone whose landed[] does not cover every declared
#       line WARNs, naming the missing line(s); and a landed[] entry whose line is neither a
#       currently-declared id nor equal to its own target (the legitimate D4 free-entry shape)
#       WARNs as a likely stale declaration rename/removal or a hand edit. Both are additive to
#       clause (o) above, which keeps its own legacy warning for a store with no landed[] at
#       all.
#
# Flat shape -- roadmap_batches[i], the shape of a store that has not run
# scripts/migrate-roadmap-to-milestones.sh:
#   (f) task_ids non-empty and every member an existing, non-terminal project_number
#   (g) no task id appears in more than one batch
#   (h) description present, non-empty, and <= 100 characters; flags (optional) <= 60 characters
#   (i) a named WARN whenever a flat key (roadmap_batches / roadmap_notes) is present, naming
#       the migration script -- reported separately from the entry findings above.
#
# Goal shape -- primary_goals[i]:
#   Every clause below is gated on `select(type == "object")`: a bare string item (the
#   unmigrated shape every store before this one carries) is deliberately UNCHECKED and
#   contributes zero findings, which is what keeps an unmigrated store's reported findings
#   byte-identical to its pre-goal-shape findings. These clauses inherit Check 13's own
#   PROMOTION CRITERION above and are NOT promoted now.
#   (j) id missing/empty, or duplicated within primary_goals
#   (k) title missing/empty or over 80 characters; aim missing/empty or over 500 characters
#   (l) gate over 400 characters (optional field; absence is not a finding)
#   (m) milestone_ids present but not an array
#   (n) a milestone_ids[] member that resolves to no roadmap_milestones[].id (D5: a dangling id
#       is reported here, but it never counts toward a goal's derived maturity at render time)
_c13_state_dir="$(cd "$(dirname "$STATE_FILE")" && pwd)"
_c13_archive="$_c13_state_dir/archive/state.json"
if [[ -f "$_c13_archive" ]]; then
  _c13_archive_args=(--slurpfile __c13_archive_raw "$_c13_archive")
else
  _c13_archive_args=(--argjson __c13_archive_raw '[]')
fi
# _c13_declared_lines -- this repository's own declared landing_lines ids (specs/931), resolved
# once here for the landed-aware clause-(o) successor below. batch-admission-lib.sh is sourced
# lazily, scoped to this one check, rather than promoted to this script's top-level source list,
# since no other check in this file needs it. Fails open to "[]" on every absence shape, which
# is what keeps the clause's two new WARN conditions silent in an undeclaring repository.
_c13_declared_lines='[]'
if [[ -f "${SCRIPT_DIR}/lib/batch-admission-lib.sh" ]]; then
  # shellcheck source=lib/batch-admission-lib.sh disable=SC1091
  . "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
  # .claude-extensions.json lives at repo root -- one level ABOVE specs/, never inside it --
  # so the declaration root is specs/'s own parent, not $_c13_state_dir itself.
  _c13_decl_root="$(dirname "$_c13_state_dir")"
  _c13_raw_lines="$(batch_admission_landing_lines "$_c13_decl_root")"
  if [[ -n "$_c13_raw_lines" ]]; then
    _c13_declared_lines="$(printf '%s' "$_c13_raw_lines" | jq -c '[.[].id]' 2>/dev/null)"
    [[ -n "$_c13_declared_lines" ]] || _c13_declared_lines='[]'
  fi
fi
_check13_prog='
def is_terminal: . == "completed" or . == "abandoned" or . == "expanded";
def is_dropped: . == "abandoned" or . == "expanded";
def desc_findings($p; $b):
  (if (($b.description // "") | length) == 0 then ["\($p).description is missing or empty"]
   elif (($b.description // "") | length) > 100 then ["\($p).description is \((($b.description // "") | length)) characters, over the 100-character bound"]
   else [] end)
  +
  # flags is the one authored string the rendered /orchestrate line carries besides the member
  # ids themselves, and it was the only rendered authored field with no bound. 60 characters
  # fits every flag segment the dispatcher accepts several times over; a value past it is prose
  # in a field that is not for prose. Absence and "" are not findings -- the field is optional.
  (if (($b.flags // "") | length) > 60
   then ["\($p).flags is \((($b.flags // "") | length)) characters, over the 60-character bound"]
   else [] end);
(.active_projects) as $all |
([$all[] | .project_number]) as $all_ids |
([$all[] | select((.status // "") | is_terminal) | .project_number]) as $terminal_ids |
(($__c13_archive_raw[0] // {}) as $ad |
  [ (($ad.archived_projects // []), ($ad.completed_projects // []), ($ad.abandoned_projects // []))
    | if type == "array" then .[] else empty end
    | select(type == "object" and (.project_number | type) == "number")
    | {key: (.project_number | tostring), value: (.status // "completed")} ]
  | from_entries) as $arch |
([$all[] | {key: (.project_number | tostring), value: (.status // "")}] | from_entries) as $act |
def member_status($id): ($act[$id | tostring] // $arch[$id | tostring] // null);
# ---- flat shape ----
(.roadmap_batches // []) as $batches |
([
  range(0; $batches | length) as $i |
  ($batches[$i]) as $b |
  (($b.task_ids // [])) as $ids |
  (
    (if ($ids | length) == 0 then ["roadmap_batches[\($i)] has an empty or missing task_ids array"] else [] end)
    +
    [ $ids[] | select((. as $id | ($all_ids | index($id))) == null) | "roadmap_batches[\($i)] names task_ids member \(.), which is not an existing project_number" ]
    +
    [ $ids[] | select(. as $id | $terminal_ids | index($id) != null) | "roadmap_batches[\($i)] names task_ids member \(.), which is already terminal (completed/abandoned/expanded)" ]
    +
    desc_findings("roadmap_batches[\($i)]"; $b)
  )
] | add // []) as $flat_direct |
([$batches[] | (.task_ids // [])[]] | group_by(.) | map(select(length > 1) | .[0])) as $flat_dup |
# ---- milestone shape ----
(.roadmap_milestones // []) as $ms |
([
  range(0; $ms | length) as $i |
  ($ms[$i]) as $m |
  "roadmap_milestones[\($i)]" as $mp |
  (($m.progress.status // "") == "closed") as $closed |
  (
    (if (($m.title // "") | length) == 0 then ["\($mp).title is missing or empty"]
     elif (($m.title // "") | length) > 80 then ["\($mp).title is \(($m.title | length)) characters, over the 80-character bound"]
     else [] end)
    +
    (if (($m.aim // "") | length) == 0 then ["\($mp).aim is missing or empty"]
     elif (($m.aim // "") | length) > 300 then ["\($mp).aim is \(($m.aim | length)) characters, over the 300-character bound"]
     else [] end)
    +
    (if ($closed | not) and (($m.progress // {}) | has("closed")) then ["\($mp).progress.closed is present but progress.status is not closed"]
     else [] end)
    +
    (if (($m.progress.status // "") == "active") and (($m.review.state // "") == "merged")
     then ["\($mp).progress.status is active but review.state is merged (state-write.sh resets this on a reopen or a member add; this store needs one write through it to clear the stale combination)"]
     else [] end)
    +
    # Landed-aware successor to clause (o) (specs/931): a CLOSED milestone whose landed[] does
    # not cover every declared landing_lines id is stale -- either closed by code that predates
    # this mechanism, or closed while a declaration changed underneath it. Gated on at least one
    # declared line existing at all: with none declared the per-line conjunct never applied to
    # this close in the first place, so there is nothing to compare landed[] against.
    (if $closed and (($__c13_declared_lines | length) > 0)
        and (($__c13_declared_lines - (($m.landed // []) | map(.line))) | length > 0)
     then ["\($mp).progress.status is closed but landed[] does not cover every declared landing line (missing: \(($__c13_declared_lines - (($m.landed // []) | map(.line))) | join(", ")))"]
     else [] end)
    +
    # A landed[] entry whose line is NEITHER a currently-declared landing_lines id NOR equal to
    # its own target is not the ordinary free-entry case (D4: a free-entry target legitimately
    # has line == target) -- it is a stale reference, most likely a declaration later renamed or
    # removed out from under an existing recorded landing, or a hand edit.
    ([ ($m.landed // [])[]
       | select((.line as $ln | ($__c13_declared_lines | index($ln)) == null) and (.line != .target))
       | "\($mp).landed[] names line \"\(.line)\" (target \(.target)), which is neither a declared landing_lines id nor the literal target -- likely a renamed/removed declaration or a hand edit"
     ])
    +
    ([
      range(0; ($m.batches // []) | length) as $j |
      ($m.batches[$j]) as $b |
      "\($mp).batches[\($j)]" as $bp |
      (($b.task_ids // [])) as $ids |
      (($b.done_ids // [])) as $dids |
      (
        (if ($ids | length) == 0 and ($dids | length) == 0 then ["\($bp) has an empty or missing task_ids array"] else [] end)
        +
        [ $ids[] | . as $id | member_status($id) as $st |
          if $st == null then "\($bp) names task_ids member \($id), which is in neither active_projects nor the archive"
          elif ($st | is_dropped) then "\($bp) names task_ids member \($id), which is \($st)"
          elif $closed and ($st | is_terminal) then "\($bp) names task_ids member \($id), a terminal member of a closed milestone (drop done members when closing a milestone)"
          else empty end ]
        +
        # (a2) done_ids shape: present-and-array, every member resolvable, and disjoint from
        # task_ids on the same batch.
        (if ($b | has("done_ids")) and (($b.done_ids | type) != "array")
         then ["\($bp).done_ids is present but not an array"]
         else
           [ $dids[] | . as $id | member_status($id) as $st |
             if $st == null then "\($bp) names done_ids member \($id), which is in neither active_projects nor the archive"
             else empty end ]
           +
           [ $ids[] | select(. as $id | $dids | index($id) != null)
             | "\($bp) names \(.) in both task_ids and done_ids" ]
         end)
        +
        desc_findings($bp; $b)
      )
    ] | add // [])
  )
] | add // []) as $nested_direct |
([$ms[] | (.batches // [])[] | (.task_ids // [])[]] | group_by(.) | map(select(length > 1) | .[0])) as $nested_dup |
([$ms[] | (.id // "")] | group_by(.) | map(select(length > 1) | .[0])) as $dup_mids |
# ---- goal shape -- primary_goals[i], gated on select(type == "object") so a bare string item
# (the unmigrated shape) contributes zero findings and renders byte-identical behavior ----
([$ms[] | (.id // "")]) as $ms_ids |
(.primary_goals // []) as $pg |
([
  range(0; $pg | length) as $i |
  ($pg[$i]) as $g |
  select($g | type == "object") |
  "primary_goals[\($i)]" as $gp |
  (
    (if (($g.id // "") | length) == 0 then ["\($gp).id is missing or empty"] else [] end)
    +
    (if (($g.title // "") | length) == 0 then ["\($gp).title is missing or empty"]
     elif (($g.title // "") | length) > 80 then ["\($gp).title is \(($g.title | length)) characters, over the 80-character bound"]
     else [] end)
    +
    (if (($g.aim // "") | length) == 0 then ["\($gp).aim is missing or empty"]
     elif (($g.aim // "") | length) > 500 then ["\($gp).aim is \(($g.aim | length)) characters, over the 500-character bound"]
     else [] end)
    +
    (if (($g.gate // "") | length) > 400 then ["\($gp).gate is \(($g.gate | length)) characters, over the 400-character bound"] else [] end)
    +
    (if ($g | has("milestone_ids")) and (($g.milestone_ids | type) != "array")
     then ["\($gp).milestone_ids is present but not an array"]
     else [] end)
    +
    (if ($g | has("milestone_ids")) and (($g.milestone_ids | type) == "array")
     then [ $g.milestone_ids[]
            | select(. as $mid | ($ms_ids | index($mid)) == null)
            | "\($gp).milestone_ids names \(.), which is not an existing roadmap_milestones[].id" ]
     else [] end)
  )
] | add // []) as $goal_direct |
([$pg[] | select(type == "object") | (.id // "")] | group_by(.) | map(select(length > 1) | .[0])) as $dup_gids |
(
  $flat_direct
  + ($flat_dup | map("task id \(.) appears in more than one roadmap_batches entry"))
  + $nested_direct
  + ($nested_dup | map("task id \(.) appears in more than one roadmap_milestones batch"))
  + ($dup_mids | map("milestone id \"\(.)\" appears in more than one roadmap_milestones entry"))
  + $goal_direct
  + ($dup_gids | map("goal id \"\(.)\" appears in more than one primary_goals entry"))
)[]'
check13_findings=$(jq -r "${_c13_archive_args[@]}" --argjson __c13_declared_lines "$_c13_declared_lines" "$_check13_prog" "$STATE_FILE" 2>/dev/null)
if [[ -z "$check13_findings" ]]; then
  log_pass "Check 13: roadmap entries are well-formed (or absent/empty)"
else
  while IFS= read -r _c13_msg; do
    [[ -z "$_c13_msg" ]] && continue
    log_warn "Check 13: $_c13_msg"
  done <<< "$check13_findings"
fi
_c13_flat_keys=$(jq -r '[("roadmap_batches", "roadmap_notes") as $k | select(has($k)) | $k] | join(" and ")' "$STATE_FILE" 2>/dev/null)
if [[ -n "$_c13_flat_keys" ]]; then
  log_warn "Check 13: flat roadmap key(s) present ($_c13_flat_keys) -- this store has not adopted the milestone layer; run scripts/migrate-roadmap-to-milestones.sh to nest its batches under roadmap_milestones"
fi

# ─── project_number uniqueness (promoted from --deep-only Check D1 to base mode) ───────────────
# Formerly --deep-only (see the former Check D1 site below, in the --deep block, which now only
# leaves a pointer comment). Promoted to base mode so an existing duplicate project_number is
# reported by a plain validate-state.sh run, not only under --deep -- base-mode checks run before
# the --deep block in a --deep invocation, so this loses no --deep coverage and cannot
# double-report. log_fail text is kept byte-identical to the former Check D1 ("Duplicate
# project_number: $p") so the pre-existing --deep fixture at test-validate-state.sh:269-305 keeps
# passing unchanged.
dup_pnums=$(jq -r '[.active_projects[]] | group_by(.project_number) | map(select(length > 1) | .[0].project_number) | .[]' "$STATE_FILE" 2>/dev/null)
if [[ -z "$dup_pnums" ]]; then
  log_pass "All active_projects[].project_number values are unique"
else
  while IFS= read -r p; do
    [[ -z "$p" ]] && continue
    log_fail "Duplicate project_number: $p"
  done <<< "$dup_pnums"
fi

# ─── Check 14: dependency_rationale key consistency (WARN-only, base mode) ─────────────────────
# The one mechanical thing that keeps a hand-written dependency_rationale honest. Reports, per
# active_projects[] entry:
#   (a) a dependency_rationale key that is not a member of that SAME entry's own dependencies[]
#       -- an orphaned rationale, exactly what a missed vault renumber (commands/todo.md Step
#       5.7.7 item 5) would produce;
#   (b) a kind value outside the two-value enum (semantic | serialization);
#   (c) a kind: "semantic" entry with an absent or empty consumes string -- the mechanical half
#       of the filing-time checkability requirement in
#       context/patterns/dependency-edge-rationale.md.
# Deliberately does NOT report a dependencies[] member with no dependency_rationale entry at
# all -- absence means unlabelled by design (see that same canonical file's "Absence Means
# unlabelled" section); flagging it would fire on every pre-existing edge in every repository
# and would contradict the field's own documented optionality.
#
# PROMOTION CRITERION (advisory-first, per plan-format.md's "Enforcement level" subsection, same
# shape as Checks 3/4/8-11/13 above): promote to FAIL once every live repository's
# active_projects[] carries a complete, orphan-free dependency_rationale for every
# dependencies[] member -- i.e. once the field is populated widely enough that a violation is
# certainly an authoring mistake rather than routine, expected sparsity. --strict promotes this
# WARN to exit-blocking today for an opt-in caller, same as Checks 3/4/8-11/13.
# Type guard: $raw is bound BEFORE the `// {}` fallback and BEFORE the `keys`-based
# comprehension below. A non-null, non-object $raw (a string, number, array, or bool -- the
# malformed shape observed in a consuming repository was a bare string) would otherwise reach
# `keys[]`/`has()` inside the comprehension and crash the whole jq program; `// {}` does NOT
# admit a non-null value, so without this guard that crash is the only outcome, and the call
# site below used to read the resulting empty stdout as a clean PASS (see the hardened call
# site's own comment). An absent or null dependency_rationale remains legitimate (by design --
# see this check's own header comment) and falls through to the existing comprehension
# unchanged, exactly as before this guard was added.
_check14_prog='
[
  .active_projects[] |
  . as $entry |
  ($entry.project_number) as $pn |
  (($entry.dependencies // []) | map(tostring)) as $dep_strs |
  ($entry.dependency_rationale) as $raw |
  (
    if ($raw != null) and (($raw | type) != "object") then
      ["project_number \($pn): dependency_rationale is a JSON \($raw | type), not an object keyed by predecessor task number (expected absent, null, or {\"<pred>\": {\"kind\": \"semantic\"|\"serialization\", ...}})"]
    else
      ($raw // {}) as $dr |
      [
        ($dr | keys[]) as $k |
        ($dr[$k]) as $v |
        (
          (if ($dep_strs | index($k)) == null then
             ["project_number \($pn): dependency_rationale key \"\($k)\" is not a member of this entry dependencies[] (orphaned rationale)"]
           else [] end)
          +
          (if (($v.kind // "") as $kind | ($kind != "semantic" and $kind != "serialization")) then
             ["project_number \($pn): dependency_rationale[\"\($k)\"].kind is \"\($v.kind // "<absent>")\", not a member of the semantic|serialization enum"]
           else [] end)
          +
          (if ($v.kind == "semantic") and (($v.consumes // "") | length) == 0 then
             ["project_number \($pn): dependency_rationale[\"\($k)\"] has kind semantic but an absent or empty consumes"]
           else [] end)
        )[]
      ]
    end
  )[]
]
| .[]
'
# Hardened call site: capture jq's own exit status and stderr rather than letting a crashed
# program's empty stdout reach the `[[ -z ]]` branch below and read as a clean PASS -- the exact
# footgun the type guard above closes for THIS program, but which would otherwise remain live
# for any future change to this program that reintroduces a crash. A nonzero jq exit WARNs by
# name instead of silently passing; it never FAILs, matching this check's own WARN-only tier.
_check14_stderr_file="$(mktemp)"
check14_findings=$(jq -r "$_check14_prog" "$STATE_FILE" 2>"$_check14_stderr_file")
check14_rc=$?
if [[ "$check14_rc" -ne 0 ]]; then
  log_warn "Check 14: dependency_rationale jq program exited $check14_rc (treated as inconclusive, not PASS) -- $(tr '\n' ' ' < "$_check14_stderr_file")"
elif [[ -z "$check14_findings" ]]; then
  log_pass "Check 14: dependency_rationale key consistency (no orphaned key, off-enum kind, or empty-consumes semantic entry)"
else
  while IFS= read -r _c14_msg; do
    [[ -z "$_c14_msg" ]] && continue
    log_warn "Check 14: $_c14_msg"
  done <<< "$check14_findings"
fi
rm -f "$_check14_stderr_file"

# ─── Check 15: route_verdict / route_verdict_history shape (WARN-only, base mode) ──────────────
# Advisory-first, matching every neighbouring entry-field check on this page (Checks 8, 11, 13,
# 14 above): a route_verdict whose value is outside BOTH closed sets, a hold_until carrying no
# condition, or a route_verdict_history entry missing a required key each WARNS and names the
# offending project_number. "Outside both sets" (the union), not a wrong-set-for-phase check --
# validate-state.sh has no dispatch-phase signal on a state entry the way
# validate-return-meta.sh does via metadata.delegation_path; the wrong-set rule is enforced
# there, not here. Sources route-verdict-vocabulary.sh; neither set is hardcoded.
_check15_findings=0
while IFS=$'\t' read -r _c15_pnum _c15_verdict; do
  [[ -z "$_c15_pnum" ]] && continue
  if ! is_route_verdict_research_value "$_c15_verdict" && ! is_route_verdict_plan_value "$_c15_verdict"; then
    log_warn "Check 15: project_number $_c15_pnum: route_verdict.verdict '$_c15_verdict' is not a member of either closed set (see context/contracts/route-verdict.md)"
    _check15_findings=$((_check15_findings + 1))
    continue
  fi
  if [[ "$_c15_verdict" == "hold_until" ]]; then
    _c15_has_condition=$(jq -r --arg pn "$_c15_pnum" '(.active_projects[] | select((.project_number|tostring) == $pn) | .route_verdict.condition // null) != null' "$STATE_FILE" 2>/dev/null)
    if [[ "$_c15_has_condition" != "true" ]]; then
      log_warn "Check 15: project_number $_c15_pnum: route_verdict.verdict is 'hold_until' but carries no condition"
      _check15_findings=$((_check15_findings + 1))
    fi
  fi
done < <(jq -r '.active_projects[] | select(.route_verdict != null) | [(.project_number|tostring), (.route_verdict.verdict // "__MISSING__")] | @tsv' "$STATE_FILE" 2>/dev/null)

while IFS=$'\t' read -r _c15h_pnum _c15h_missing; do
  [[ -z "$_c15h_pnum" ]] && continue
  log_warn "Check 15: project_number $_c15h_pnum: a route_verdict_history entry is missing required key(s): $_c15h_missing"
  _check15_findings=$((_check15_findings + 1))
done < <(jq -r '
  .active_projects[]
  | select(.route_verdict_history != null)
  | . as $entry
  | ($entry.route_verdict_history // [])[]
  | ([ "verdict","phase","dispatch_seq","timestamp","disposition" ] - (keys)) as $missing
  | select(($missing | length) > 0)
  | [($entry.project_number|tostring), ($missing | join(","))]
  | @tsv
' "$STATE_FILE" 2>/dev/null)

if [[ "$_check15_findings" -eq 0 ]]; then
  log_pass "Check 15: route_verdict / route_verdict_history shape (no off-enum verdict, conditionless hold_until, or malformed history entry)"
fi

# ─── Check 16: blocked_cause shape (WARN-only, base mode) ──────────────────────────────────────
# Sibling to Check 15, same advisory-first posture: a blocked_cause present on an entry whose
# status is NOT "blocked" (orphaned -- the re-derived-every-cycle dependency cause must never
# produce a durable write at all, so an orphaned cause here is always a defect, never that
# legitimate case), an off-enum kind, or an empty detail, each WARNs and names the offending
# project_number. The closed kind enum (needs_human, offschema_failed_blocked,
# max_infra_failures, failed) is sourced from context/schemas/state-schema.json's own
# blocked_cause.properties.kind.enum rather than hardcoded twice.
_check16_findings=0
_c16_kind_enum='["needs_human","offschema_failed_blocked","max_infra_failures","failed"]'
while IFS=$'\t' read -r _c16_pnum _c16_status _c16_kind _c16_detail; do
  [[ -z "$_c16_pnum" ]] && continue
  if [[ "$_c16_status" != "blocked" ]]; then
    log_warn "Check 16: project_number $_c16_pnum: blocked_cause is present but status is '$_c16_status', not 'blocked' (orphaned cause)"
    _check16_findings=$((_check16_findings + 1))
    continue
  fi
  if ! jq -e --arg k "$_c16_kind" '. as $enum | $enum | index($k) != null' <<<"$_c16_kind_enum" >/dev/null 2>&1; then
    log_warn "Check 16: project_number $_c16_pnum: blocked_cause.kind '$_c16_kind' is not a member of the closed enum (needs_human, offschema_failed_blocked, max_infra_failures, failed)"
    _check16_findings=$((_check16_findings + 1))
  fi
  if [[ -z "$_c16_detail" || "$_c16_detail" == "__MISSING__" ]]; then
    log_warn "Check 16: project_number $_c16_pnum: blocked_cause.detail is empty or missing"
    _check16_findings=$((_check16_findings + 1))
  fi
done < <(jq -r '.active_projects[] | select(.blocked_cause != null) | [(.project_number|tostring), (.status // "__MISSING__"), (.blocked_cause.kind // "__MISSING__"), (.blocked_cause.detail // "__MISSING__")] | @tsv' "$STATE_FILE" 2>/dev/null)

if [[ "$_check16_findings" -eq 0 ]]; then
  log_pass "Check 16: blocked_cause shape (no orphaned cause, off-enum kind, or empty detail)"
fi

# ─── Check 17: external_prerequisites shape (WARN-only, base mode) ─────────────────────────────
# Advisory-first, same posture as Checks 14-16 above: a non-array value, a non-object entry, or
# an entry missing (or carrying an empty/non-string) repo, anchor, or note each WARNs and names
# the offending project_number -- never a jq error and never a silent false PASS. This field is
# purely advisory (context/schemas/state-schema.json's external_prerequisites description): it
# MUST NOT affect dispatch eligibility, dependency waves, or admission, so a malformed value is
# a documentation-quality defect, never a reason to fail the run. The jq program below is
# type-safe throughout -- every field access goes through `// ` fallbacks and explicit `type`
# checks before anything is compared or indexed, so a field holding a string, number, or bool in
# place of the expected array/object never crashes the program (the same hazard Check 14's own
# comment documents for dependency_rationale).
# PROMOTION CRITERION: identical shape to Checks 14-16's own criterion -- promote to FAIL once a
# default-mode sweep of every repository carrying this field shows zero malformed entries.
_check17_prog='
[
  .active_projects[] |
  . as $entry |
  ($entry.project_number) as $pn |
  ($entry.external_prerequisites) as $raw |
  if ($raw == null) then empty
  elif (($raw | type) != "array") then
    "project_number \($pn): external_prerequisites is a JSON \($raw | type), not an array (see context/schemas/state-schema.json, validated by scripts/validate-state.sh Check 17)"
  else
    range(0; $raw | length) as $i |
    ($raw[$i]) as $entry_v |
    if (($entry_v | type) != "object") then
      "project_number \($pn): external_prerequisites[\($i)] is a JSON \($entry_v | type), not an object (expected {\"repo\":...,\"anchor\":...,\"note\":...})"
    else
      ["repo", "anchor", "note"][] as $key |
      ($entry_v[$key]) as $kv |
      (($kv // "")) as $val |
      if ($kv != null) and (($kv | type) != "string") then
        "project_number \($pn): external_prerequisites[\($i)].\($key) is a JSON \($kv | type), not a string"
      elif ($val | length) == 0 then
        "project_number \($pn): external_prerequisites[\($i)].\($key) is missing or empty"
      else empty end
    end
  end
]
| .[]
'
_check17_stderr_file="$(mktemp)"
check17_findings=$(jq -r "$_check17_prog" "$STATE_FILE" 2>"$_check17_stderr_file")
check17_rc=$?
if [[ "$check17_rc" -ne 0 ]]; then
  log_warn "Check 17: external_prerequisites jq program exited $check17_rc (treated as inconclusive, not PASS) -- $(tr '\n' ' ' < "$_check17_stderr_file")"
elif [[ -z "$check17_findings" ]]; then
  log_pass "Check 17: external_prerequisites shape (no non-array value, non-object entry, or missing/empty key)"
else
  while IFS= read -r _c17_msg; do
    [[ -z "$_c17_msg" ]] && continue
    log_warn "Check 17: $_c17_msg"
  done <<< "$check17_findings"
fi
rm -f "$_check17_stderr_file"

fi  # end of: if _base_shape_ok (Checks 4-12, plus the base-mode-promoted uniqueness check) ... fi

fi  # end of: if ARCHIVE_MODE ... else (Checks 2-12) ... fi

# ══════════════════════════════════════════════════════════════════════════════════════════════
# --deep checks
# ══════════════════════════════════════════════════════════════════════════════════════════════
# ARCHIVE_MODE never reaches here with DEEP still true in a way that runs this block -- the
# flag-combination posture above already emits a named notice and continues for --archive --deep
# without ever setting DEEP here; this guard is the structural enforcement of that posture (no
# --deep check exists in archive mode, by design -- see the --archive header paragraph). The
# `_base_shape_ok` guard is equally required: --deep's own checks (D1-D6) are just as dependent
# on `.active_projects[]` as Checks 4-12 above, so a base-mode run against an unvalidatable
# shape must skip --deep too, per the same Phase 2 guard.
if [[ "$DEEP" == "true" && "$ARCHIVE_MODE" == "false" && "$_base_shape_ok" == "true" ]]; then
  echo ""
  echo "--- --deep checks ---"

  # --- Check D1: project_number uniqueness -- MOVED to base mode ---
  # project_number uniqueness is now a base-mode check (see the base-mode block above, just
  # before the `fi  # end of: if _base_shape_ok` close) -- a --deep run still covers it, since
  # base-mode checks run first in a --deep invocation. Nothing was dropped; this is a pointer,
  # not a removal.

  # --- Check D2: TODO.md sync ---
  state_dir="$(cd "$(dirname "$STATE_FILE")" && pwd)"
  sibling_todo="$state_dir/TODO.md"
  gen_todo_script="$SCRIPT_DIR/generate-todo.sh"
  if [[ ! -f "$sibling_todo" ]]; then
    log_warn "No sibling TODO.md next to $STATE_FILE -- skipping TODO.md sync check"
  elif [[ ! -x "$gen_todo_script" && ! -f "$gen_todo_script" ]]; then
    log_warn "generate-todo.sh not found next to validate-state.sh -- skipping TODO.md sync check"
  else
    tmp_todo="$(mktemp)"
    if bash "$gen_todo_script" --state "$STATE_FILE" --todo "$tmp_todo" --no-log >/dev/null 2>&1; then
      if diff -q "$tmp_todo" "$sibling_todo" >/dev/null 2>&1; then
        log_pass "TODO.md is in sync with $STATE_FILE (regenerated content is byte-identical)"
      else
        log_fail "TODO.md is OUT OF SYNC with $STATE_FILE (regenerated content differs)" \
                  "diff -u '$sibling_todo' '$tmp_todo' for detail"
      fi
    else
      log_fail "generate-todo.sh failed while regenerating TODO.md for the sync check"
    fi
    rm -f "$tmp_todo"
  fi

  # --- Check D3: dependency-graph integrity ---
  self_refs=$(jq -r '[.active_projects[] | . as $e | select(($e.dependencies // []) | index($e.project_number)) | $e.project_number] | join(",")' "$STATE_FILE")
  if [[ -z "$self_refs" ]]; then
    log_pass "No self-referential dependencies"
  else
    log_fail "Self-referential dependencies on project_number(s): $self_refs"
  fi

  # Known project numbers: active_projects union sibling archive/state.json's terminal arrays
  # (archived_projects / abandoned_projects / completed_projects -- archive's own, looser shape;
  # see state-schema.json's header note on why archive is not itself schema-validated here).
  archive_file="$state_dir/archive/state.json"
  known_pnums_file="$(mktemp)"
  jq -r '[.active_projects[].project_number] | .[]' "$STATE_FILE" > "$known_pnums_file"
  if [[ -f "$archive_file" ]]; then
    jq -r '[(.archived_projects // [])[], (.abandoned_projects // [])[], (.completed_projects // [])[] | .project_number] | .[]' \
      "$archive_file" 2>/dev/null >> "$known_pnums_file" || true
  fi

  dangling=$(jq -r '[.active_projects[] | . as $e | ($e.dependencies // [])[] | {from: $e.project_number, to: .}] | .[] | "\(.from)\t\(.to)"' "$STATE_FILE" \
    | while IFS=$'\t' read -r from to; do
        [[ -z "$to" ]] && continue
        if ! grep -qxF "$to" "$known_pnums_file"; then
          printf '%s -> %s\n' "$from" "$to"
        fi
      done)
  if [[ -z "$dangling" ]]; then
    log_pass "No dangling dependency references"
  else
    while IFS= read -r d; do
      [[ -z "$d" ]] && continue
      log_fail "Dangling dependency reference: $d (target project_number not found in active_projects or archive)"
    done <<< "$dangling"
  fi
  rm -f "$known_pnums_file"

  # Cycle detection over active_projects' dependency edges only (archive entries are terminal and
  # cannot participate in an active cycle). Kahn's algorithm: repeatedly remove nodes whose
  # entire dependency list points only at already-removed (or external/non-active) nodes; any
  # node left unremoved after the loop converges is part of a cycle. Adjacency is built directly
  # from jq TSV output (task \t dependency) into bash associative arrays.
  declare -A _adj_count
  declare -A _adj_list
  while IFS=$'\t' read -r from to; do
    [[ -z "$from" ]] && continue
    _adj_count["$from"]=${_adj_count["$from"]:-0}
    if [[ -n "$to" ]]; then
      _adj_list["$from"]="${_adj_list[$from]:-} $to"
      _adj_count["$from"]=$(( ${_adj_count["$from"]} + 1 ))
    fi
  done < <(jq -r '.active_projects[] | . as $e | if ($e.dependencies // [] | length) == 0 then "\($e.project_number)\t" else ($e.dependencies[] | "\($e.project_number)\t\(.)") end' "$STATE_FILE")

  # Kahn's algorithm over the "depends on" edges: a node's in-degree here is its OWN outgoing
  # dependency count (edge direction: task -> dependency). Cycles are detected by repeatedly
  # removing nodes whose entire dependency list points only at already-removed (or external,
  # non-active) nodes; whatever remains once no further removal is possible is the cycle set.
  # Tracked via an associative "still remaining" set rather than a newline-joined string, so
  # membership tests never depend on delimiter-matching (a newline-joined string compared with a
  # space-delimited `*" $d "*` glob silently mismatches whenever a candidate sits at a string
  # boundary next to a newline instead of a space).
  declare -A _still_remaining
  for _node in "${!_adj_count[@]}"; do
    _still_remaining["$_node"]=1
  done
  changed=1
  while [[ "$changed" -eq 1 && "${#_still_remaining[@]}" -gt 0 ]]; do
    changed=0
    for node in "${!_still_remaining[@]}"; do
      deps="${_adj_list[$node]:-}"
      all_resolved=1
      for d in $deps; do
        if [[ -n "${_still_remaining[$d]:-}" ]]; then
          all_resolved=0
          break
        fi
      done
      if [[ "$all_resolved" -eq 1 ]]; then
        unset '_still_remaining[$node]'
        changed=1
      fi
    done
  done
  if [[ "${#_still_remaining[@]}" -eq 0 ]]; then
    log_pass "No dependency cycles detected among active_projects"
  else
    cyc_list=$(printf '%s,' "${!_still_remaining[@]}" | sed 's/,$//')
    log_fail "Dependency cycle detected among project_number(s): $cyc_list"
  fi
  unset _adj_count _adj_list _still_remaining

  # --- Check D6: parentage integrity (self-parent, orphaned-parent, cyclic-parentage) ---
  # parent_task is a lineage pointer, explicitly NOT a dependency edge (see
  # context/reference/state-management-schema.md's "### Parent Task Field" section) -- these
  # three findings exist purely to catch dangling/self-referential/cyclic lineage data, and must
  # never be confused with Check D3's dependency-graph checks above. Deliberately a single-
  # parent-pointer chain walk with a seen-set, NOT a port of D3's array-adjacency Kahn sweep:
  # parent_task holds at most one value per entry (a scalar, not an array), so a Kahn sweep over
  # array adjacency would be type confusion for this field.
  #
  # PROMOTION CRITERION (advisory-first, per plan-format.md's "Enforcement level" subsection):
  # promote all three parentage findings (self-parent, orphaned-parent, cyclic-parentage) from
  # WARN to FAIL once (i) two consecutive live measurements across the repos this script is run
  # in report zero orphaned and zero cyclic parentage findings, and (ii) the renumber sub-step
  # added to the live vault-operation checklist (commands/todo.md Step 5.7.7) has survived one
  # real vault operation without dangling a parentage edge. Until both hold, all three findings
  # stay advisory; --strict makes them exit-blocking today for an opt-in caller.
  #
  # Status combinations are never examined here: a not_started or blocked child under a
  # still-active parent is ordinary mid-lifecycle parentage, not a finding.

  # Self-parent: parent_task == project_number.
  d6_self_parents=$(jq -r '[.active_projects[] | select(.parent_task != null) | select(.parent_task == .project_number) | .project_number] | join(",")' "$STATE_FILE")
  if [[ -z "$d6_self_parents" ]]; then
    log_pass "No self-referential parent_task values"
  else
    log_warn "Self-referential parent_task on project_number(s): $d6_self_parents"
  fi

  # Known project numbers for parentage: active_projects union sibling archive/state.json's
  # terminal arrays. Rebuilt here (not shared with Check D3's already-removed temp file) per
  # this file's one-check-one-temp-file idiom.
  d6_known_pnums_file="$(mktemp)"
  jq -r '[.active_projects[].project_number] | .[]' "$STATE_FILE" > "$d6_known_pnums_file"
  if [[ -f "$archive_file" ]]; then
    jq -r '[(.archived_projects // [])[], (.abandoned_projects // [])[], (.completed_projects // [])[] | .project_number] | .[]' \
      "$archive_file" 2>/dev/null >> "$d6_known_pnums_file" || true
  fi

  # Orphaned parent: parent_task present but absent from both active_projects and the archive's
  # terminal arrays. An archived parent is expected, settled lineage -- not a finding (Ruling 3).
  d6_orphans=$(jq -r '[.active_projects[] | select(.parent_task != null) | {child: .project_number, parent: .parent_task}] | .[] | "\(.child)\t\(.parent)"' "$STATE_FILE" \
    | while IFS=$'\t' read -r d6_child d6_parent; do
        [[ -z "$d6_parent" ]] && continue
        if ! grep -qxF "$d6_parent" "$d6_known_pnums_file"; then
          printf '%s -> %s\n' "$d6_child" "$d6_parent"
        fi
      done)
  if [[ -z "$d6_orphans" ]]; then
    log_pass "No orphaned parent_task references"
  else
    while IFS= read -r d6_o; do
      [[ -z "$d6_o" ]] && continue
      log_warn "Orphaned parent_task reference: $d6_o (parent project_number not found in active_projects or archive)"
    done <<< "$d6_orphans"
  fi
  rm -f "$d6_known_pnums_file"

  # Cyclic parentage: walk the single-parent chain from each entry carrying a non-self parent_task,
  # with a per-walk seen-set. Revisiting a node means a cycle. Self-parent edges are excluded from
  # this map entirely (handled by the self-parent check above) so a self-parent never
  # double-reports as a degenerate 1-node cycle. Stops cleanly at an unknown/archived/absent
  # parent -- that is the chain's end, not a cycle.
  # NOTE: both associative arrays below are initialized with an explicit "=()" rather than a
  # bare `declare -A`. Under this script's `set -uo pipefail` (shell-strict-mode.md Class B), a
  # bare-declared associative array that NEVER receives an element (e.g. zero entries carry
  # parent_task, as in a repo with no parentage yet) is not considered "set" by bash, and a later
  # "${#arr[@]}" reference throws "unbound variable" -- confirmed empirically against this
  # script's own bash 5.3 during implementation. "${!arr[@]}" iteration does not trigger it, only
  # "${#arr[@]}", which this block relies on below. The explicit "=()" marks the array assigned
  # (even while empty) from declaration, independent of whether the loop below ever populates it.
  declare -A _d6_parent_of=()
  while IFS=$'\t' read -r d6_child d6_parent; do
    [[ -z "$d6_child" ]] && continue
    [[ -n "$d6_parent" ]] && _d6_parent_of["$d6_child"]="$d6_parent"
  done < <(jq -r '.active_projects[] | select(.parent_task != null) | select(.parent_task != .project_number) | "\(.project_number)\t\(.parent_task)"' "$STATE_FILE")

  declare -A _d6_cycle_members=()
  for _d6_start in "${!_d6_parent_of[@]}"; do
    declare -A _d6_seen=()
    _d6_cur="$_d6_start"
    while [[ -n "${_d6_parent_of[$_d6_cur]:-}" ]]; do
      if [[ -n "${_d6_seen[$_d6_cur]:-}" ]]; then
        _d6_cycle_members["$_d6_cur"]=1
        break
      fi
      _d6_seen["$_d6_cur"]=1
      _d6_cur="${_d6_parent_of[$_d6_cur]}"
    done
    unset _d6_seen
  done
  if [[ "${#_d6_cycle_members[@]}" -eq 0 ]]; then
    log_pass "No parentage cycles detected among active_projects"
  else
    d6_cyc_list=$(printf '%s\n' "${!_d6_cycle_members[@]}" | sort -n | paste -sd, -)
    log_warn "Parentage cycle detected among project_number(s): $d6_cyc_list"
  fi
  unset _d6_parent_of _d6_cycle_members

  # --- Check D4: terminal-status immutability (WARN-level, best-effort) ---
  if command -v git >/dev/null 2>&1 && git -C "$state_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    # Deliberately WITHOUT --full-name: every git call below is scoped via `-C "$state_dir"`, so
    # rel_path must stay relative to state_dir (git's cwd for these calls), not repo-root-relative
    # -- mixing the two produced a spurious "no history" result during development.
    rel_path=$(git -C "$state_dir" ls-files "$(basename "$STATE_FILE")" 2>/dev/null | head -1)
    prior_commit=""
    if [[ -n "$rel_path" ]]; then
      prior_commit=$(git -C "$state_dir" log -1 --format=%H -- "$rel_path" 2>/dev/null || echo "")
    fi
    if [[ -z "$prior_commit" ]]; then
      log_warn "No git history found for $STATE_FILE -- skipping terminal-status immutability check"
      log_warn "No git history found for $STATE_FILE -- skipping per-type artifact-loss check (D5)"
    else
      # `git show <sha>:<path>` requires a "./"-prefixed (or repo-root-relative) path even under
      # `-C`; a bare relative path that resolves fine for `git log -- <path>` is rejected here
      # with "path 'X' exists, but not '<path>'" -- confirmed empirically during implementation.
      prior_json="$(git -C "$state_dir" show "${prior_commit}:./${rel_path}" 2>/dev/null || echo "")"
      if [[ -z "$prior_json" ]]; then
        log_warn "Could not read prior committed version of $STATE_FILE -- skipping terminal-status immutability check"
        log_warn "Could not read prior committed version of $STATE_FILE -- skipping per-type artifact-loss check (D5)"
      else
        violations=0
        while IFS=$'\t' read -r pnum prior_status; do
          [[ -z "$pnum" ]] && continue
          case "$prior_status" in
            completed|abandoned|expanded)
              cur_status=$(jq -r --arg n "$pnum" '.active_projects[] | select((.project_number|tostring) == $n) | .status // ""' "$STATE_FILE")
              if [[ -n "$cur_status" && "$cur_status" != "$prior_status" ]]; then
                log_warn "project_number $pnum was terminal ('$prior_status') in the prior commit but is now '$cur_status' -- terminal-status immutability violation"
                violations=$((violations + 1))
              fi
              ;;
          esac
        done < <(jq -r '.active_projects[] | [(.project_number|tostring), (.status // "")] | @tsv' <<< "$prior_json" 2>/dev/null)
        if [[ "$violations" -eq 0 ]]; then
          log_pass "No terminal-status immutability violations found against prior git history"
        fi

        # --- Check D5: per-type artifact-loss invariant (FAIL-level) ---
        # Reuses the same $prior_json fetched above rather than issuing a second `git show`. For
        # every project_number present in BOTH prior_json and the live active_projects, compute
        # per-type distinct-path sets and require removed(T) <= added(T). Entries with absent/null
        # .type are grouped under the sentinel key "(untyped)" so they participate in the
        # invariant rather than being silently dropped. A project_number present in prior_json but
        # absent from the live active_projects is skipped -- archival is covered by other checks,
        # not this one.
        d5_unsuppressed=0
        # One jq pass over both documents emits a row only for a (project_number, type) pair
        # whose removed count exceeds its added count -- a per-project, per-type jq invocation
        # scales with the task count and pushes this check past its caller's timeout.
        d5_rows=$(jq -r --slurpfile prior <(printf '%s' "$prior_json") '
          def by_type: reduce ((.artifacts // [])[]) as $a ({};
            .[($a.type // "(untyped)")] += [($a.path | if type == "string" then . else tojson end)]);
          (reduce .active_projects[] as $t ({}; .[($t.project_number|tostring)] //= ($t | by_type))) as $live
          | $prior[0].active_projects[]
          | (.project_number|tostring) as $n
          | select($live | has($n))
          | by_type as $pt | $live[$n] as $lt
          | (($pt | keys) + ($lt | keys) | unique)[] as $ty
          | (($pt[$ty] // []) | unique) as $pp | (($lt[$ty] // []) | unique) as $lp
          | ($pp - $lp) as $removed | ($lp - $pp) as $added
          | select(($removed | length) > ($added | length))
          | [$n, $ty, ($removed | length), ($added | length), ($removed | join(", "))] | @tsv
        ' "$STATE_FILE" 2>/dev/null)
        while IFS=$'\t' read -r d5_pnum d5_type d5_removed_count d5_added_count d5_dropped; do
          [[ -z "$d5_pnum" ]] && continue
          if allow_artifact_removal_matches "$d5_pnum" "$d5_type"; then
            log_warn "Artifact removal ALLOWED by --allow-artifact-removal opt-in: project_number $d5_pnum, type '$d5_type' (removed=$d5_removed_count added=$d5_added_count)"
          else
            log_fail "Artifact loss: project_number $d5_pnum, type '$d5_type' -- removed=$d5_removed_count added=$d5_added_count, dropped path(s): $d5_dropped (opt in with --allow-artifact-removal $d5_pnum:$d5_type if intentional)"
            d5_unsuppressed=$((d5_unsuppressed + 1))
          fi
        done <<< "$d5_rows"
        if [[ "$d5_unsuppressed" -eq 0 ]]; then
          log_pass "No unsuppressed per-type artifact-loss violations found against prior git history"
        fi
      fi
    fi
  else
    log_warn "Not inside a git work tree -- skipping terminal-status immutability check"
    log_warn "Not inside a git work tree -- skipping per-type artifact-loss check (D5)"
  fi
fi

# ─── Summary ────────────────────────────────────────────────────────────────────────────────────
echo ""
echo "========================================"
echo "Validation Summary"
echo "========================================"
echo -e "Passed:   ${GREEN}$PASSED${NC}"
echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
echo -e "Failed:   ${RED}$FAILED${NC}"
echo ""

# D5: --strict copies validate-artifact.sh's --strict semantics exactly -- WARNINGS joins FAILED
# in the exit-blocking total. Default mode (STRICT_MODE=false) is completely unchanged: only
# FAILED gates the exit code, matching every existing caller's expectation.
if [[ "$STRICT_MODE" == "true" ]]; then
  total_issues=$((FAILED + WARNINGS))
else
  total_issues=$FAILED
fi

if [[ "$FAILED" -gt 0 ]]; then
  echo -e "${RED}STATE VALIDATION FAILED${NC}"
  exit 1
elif [[ "$total_issues" -gt 0 ]]; then
  echo -e "${RED}STATE VALIDATION FAILED (--strict: $WARNINGS warning(s) promoted to exit-blocking)${NC}"
  exit 1
elif [[ "$WARNINGS" -gt 0 ]]; then
  echo -e "${YELLOW}STATE VALIDATION PASSED WITH WARNINGS${NC}"
  exit 0
else
  echo -e "${GREEN}STATE VALIDATION PASSED${NC}"
  exit 0
fi
