#!/usr/bin/env bash
# deploy-baseline-lib.sh - Single home of the pre/post verify-deploy.sh --findings snapshot and
# the new-findings set-difference algorithm that decides whether a redeploy's post-deploy
# verify-deploy.sh outcome is a genuinely NEW failure or a pre-existing one the redeploy did not
# introduce. Modelled structurally on lib/deploy-freshness-lib.sh: a header stating it is the
# single home of the algorithm, safe to source, sets no shell options a caller inherits, and
# exports nothing a caller must guess at.
#
# This is the three-branch (a)/(b)/(c) contract documented in
# context/patterns/batch-orchestration-guardrails.md's "### The Inter-Cycle Redeploy Checkpoint"
# subsection:
#   (a) deploy-headless.sh exit 1 or 2 (the deploy did not land) -- unconditional refuse, no
#       baseline consultation. NOT implemented here; each caller keeps that branch inline since
#       it precedes any need for a findings snapshot at all.
#   (b) deploy landed (exit 0 or 3) AND the post-redeploy findings set contains at least one line
#       absent from the pre-redeploy findings set -- refuse (a genuinely new failure).
#   (c) deploy landed AND every post-redeploy finding was already present pre-redeploy -- proceed,
#       loudly, recording a baseline notice.
#
# Before this library existed, TWO call sites independently implemented this exact algorithm --
# command-gate-out.sh's rc==6 handler (correctly, including the exit-2 sentinel fold) and
# orchestrate-cycle-plan.sh's inter-cycle redeploy checkpoint (which never reached its own
# baseline-tolerance branch on deploy-headless.sh exit 3, and lacked the exit-2 sentinel fold
# entirely) -- and had drifted apart. Both now source this file instead of carrying their own
# copy, so they cannot drift apart again.
#
# Exports SEVEN functions:
#
#   deploy_findings_census_record <site> <depth> <gate_selection> <wall_ms> <spawn_delta>
#     Battery-entry census instrumentation (gate-ceiling-fit invocation-cost-profile work). Called
#     internally by deploy_findings_snapshot around its own verify-deploy.sh invocation -- never
#     called directly by any caller outside this file except scripts/tests/test-battery-census.sh.
#     Appends exactly one JSON object line to <repo_root>/specs/.orchestration/census/
#     <session_id>.jsonl (session_id resolved from ${DEPLOY_SNAPSHOT_CENSUS_SESSION:-unknown};
#     see orchestrate-batch-gate.sh's export of that variable for why a plain, non-function
#     environment export is what crosses the `export -f`/`bash -c` child-shell boundary that
#     DEPLOY_SNAPSHOT_CENSUS_SITE's own sibling override exists to cross). Fields: ts, site,
#     depth, gate_selection, wall_ms, pid, ppid, spawn_delta, loadavg, session_id. `spawn_delta` is
#     SYSTEM-WIDE (sampled from /proc/stat's `processes` counter either side of the invocation,
#     which counts every fork on the whole host, not just this invocation's own descendants) --
#     never read as this one invocation's own attributable spawn count. Repo root is resolved via
#     `git rev-parse --show-toplevel` rather than any caller-supplied PROJECT_ROOT variable,
#     because this function must remain callable from inside the `export -f` + `bash -c` child
#     shell `_bg_bounded_snapshot` runs it in for the batch-gate call sites, where a caller-side
#     shell variable (never itself exported) is invisible. FAIL-OPEN AND SILENT on any failure
#     (missing git, unwritable directory, jq failure) -- never aborts, never raises, and NEVER
#     writes to stdout, which every call site captures as the snapshot's own findings text.
#
#   deploy_baseline_command_snapshot <command> <run_dir>
#     Usage: deploy_baseline_command_snapshot "$command" "$run_dir" -- the generic counterpart to
#     deploy_findings_snapshot, for a caller holding an arbitrary DECLARED command (e.g. a
#     repository's own `verification_scope.closing_gate`) rather than a `verify-deploy.sh`
#     invocation. `cd`s into <run_dir>, `eval`s <command>, captures its rc, filters its output to
#     `^FINDING ` lines, and `sort -u`'s them. Never aborts and never propagates the invoked
#     command's rc to its caller -- a snapshot is always produced, even when empty -- matching
#     deploy_findings_snapshot's own stated contract. Deliberately does NOT pass `--findings`,
#     `--quiet`, or `--override-batch-gate-deferral`: a declared command has its own CLI,
#     unrelated to verify-deploy.sh's, and those flags would be meaningless or actively wrong
#     against it. The one deliberate loud-failure exception: when the command's rc is nonzero AND
#     no parseable `^FINDING ` line is present in its output, this synthesizes exactly one
#     `FINDING gate0 [CLOSING-GATE-UNUSABLE] ...` line naming the rc and the command, so a
#     declared-but-unusable command can never read as a clean, empty result. A nonzero rc that
#     DOES carry at least one `^FINDING ` line is read normally (the command's own genuine
#     findings) -- the synthesis fires only in the no-findings-at-all case.
#
#     INDEPENDENT-COPY CROSS-REFERENCE (read before unifying): `orchestrate-batch-gate.sh`'s
#     private `_bg_closing_gate_snapshot` implements this exact same shape (declared-command,
#     named-run-dir, same CLOSING-GATE-UNUSABLE synthesis) but remains a DELIBERATE independent
#     copy rather than a caller of this function, because `orchestrate-batch-gate.sh`'s
#     `_bg_bounded_snapshot` dispatches its snapshot function through `export -f` into a `bash -c`
#     child shell, which requires a self-contained function with no sourced-library dependency --
#     a function that calls back into THIS sourced library would not be visible in that child
#     shell. The two must be kept in sync by hand; see the matching comment above
#     `_bg_closing_gate_snapshot` in that file, which points back here.
#
#   deploy_findings_snapshot <verify_deploy_path> [extra verify-deploy.sh args...]
#     Runs `<verify_deploy_path> --findings --quiet [extra args]`. If that invocation exits 2
#     ("cannot run"), prints exactly one synthesized sentinel line:
#       FINDING gate0 [SENTINEL] verify-deploy could not run (exit 2)
#     Otherwise prints every `^FINDING ` line from its output, `sort -u`'d. Never aborts, never
#     propagates the invoked script's exit code to its own caller -- a snapshot is always
#     produced, even when empty.
#
#   deploy_baseline_new_findings <pre_findings> <post_findings>
#     Usage: deploy_baseline_new_findings "$pre" "$post"  (both arguments are newline-separated
#     findings text, typically the captured stdout of two deploy_findings_snapshot calls).
#     Prints the `comm -13` set difference -- lines present in <post_findings> but absent from
#     <pre_findings> -- i.e. exactly the newly-introduced findings. Prints nothing when the two
#     sets are identical or when <post_findings> is a subset of <pre_findings>.
#
#   deploy_baseline_confirm_new_findings <candidate_new> <confirm_snapshot>
#     Usage: deploy_baseline_confirm_new_findings "$new_findings" "$confirm_findings" (the second
#     argument is a FRESH deploy_findings_snapshot re-run taken after <candidate_new> was first
#     computed). Prints the `comm -12` intersection -- lines present in BOTH sets -- i.e. exactly
#     the candidate-new findings that REPRODUCED on the confirmation run. A candidate finding
#     absent from <confirm_snapshot> did not reproduce and is dropped: it was flaky (see
#     load-sensitive-test note below), never a real regression. This is a pure CONFIRMATION
#     step -- it never introduces a finding <candidate_new> did not already contain, so it can
#     only shrink the candidate set, never grow it.
#
#   deploy_baseline_unattributable_findings <findings> <modified_files_json>
#     Usage: deploy_baseline_unattributable_findings "$findings" "$modified_files_json" (the
#     second argument is a JSON array of repo-relative path strings, typically
#     `cycle_modified_files`). Prints the subset of <findings> that POSITIVELY names a concrete
#     identifier -- a token containing `/` or a token ending in `.sh`/`.md`/`.lua`/`.json` -- for
#     which NO identifier in the line matches (by basename) any entry in <modified_files_json>.
#     Deliberately FAIL-SAFE TOWARD ATTRIBUTABLE (i.e. toward still blocking/deferring): a finding
#     line that names NO identifier at all is NEVER printed by this function -- absence of an
#     identifier can never be used to prove a finding unrelated, only a positively-non-matching
#     identifier can. This is what stops the filter from degrading into a blanket disable: a
#     finding this function cannot positively clear stays in the blocking set.
#
#     SECOND ATTRIBUTION SIGNAL (governing sources). Basename equality alone is not sufficient:
#     some gates report a finding against a GENERATED or SYNTHETIC-PROBE path rather than against
#     the source file that governs it. Such a finding can never match a modified source by
#     basename, so the equality test above would confidently -- and wrongly -- clear it as
#     unrelated. This was observed live: a batch that modified `runtime-file-patterns.sh` to
#     declare a new ephemeral file class produced the gate finding
#     `specs/000_probe/.decisions.lock is NOT ignored`, whose only identifier is a synthetic probe
#     path; it was cleared as unrelated even though the batch had caused it. The
#     DEPLOY_BASELINE_GOVERNED_GLOBS / DEPLOY_BASELINE_GOVERNING_SOURCES map below closes that
#     hole: when an identifier in the line matches a governed glob AND the batch modified any of
#     that glob's governing sources, the finding is treated as attributable and stays in the
#     blocking set. The map is additive and declarative -- adding a gate whose findings name
#     derived paths means adding one entry, never editing the matching logic.
#
# Callers combine these as a two-stage filter on a candidate new-finding set: confirm first
# (drops flaky), then subtract this function's unattributable output from what confirmed (drops
# unrelated). Both filters are ADDITIVE and used ONLY by the multi-task inter-cycle checkpoint
# (orchestrate-cycle-plan.sh) -- command-gate-out.sh's rc==6 handler deliberately does NOT apply
# either filter: it gates a single task's own completion, with the operator present to judge a
# flake or an unrelated red gate by hand, so no confirmation re-run or attribution narrowing is
# warranted there. The checkpoint gates an entire batch with no operator present, which is what
# makes an automatic confirmation/attribution pipeline necessary rather than optional. This
# asymmetry is intentional -- see the "Scope of the new lib functions" note in the originating
# plan and the matching comment at each call site.
#
# Load-sensitivity motivation (why deploy_baseline_confirm_new_findings exists at all): the
# checkpoint that consumes these functions runs a full deploy plus the entire shell test suite
# immediately before taking its post-redeploy findings snapshot. That is itself enough ambient
# load to flake a load-sensitive test in that same suite (observed: test-lake-build-guard.sh,
# known load-sensitive per its own "pressured fixture" and the isolation commit in its history).
# A gate that just self-inflicted memory pressure cannot trust a single post-load snapshot to
# tell flaky from real; re-running once on a now-idle machine can.
#
#   deploy_baseline_self_attributable_findings <findings> <modified_files_json>
#     Usage: deploy_baseline_self_attributable_findings "$findings" "$modified_files_json" -- the
#     NARROWING counterpart to deploy_baseline_unattributable_findings, sharing the identical
#     identifier-scanning and governing-source logic via the internal
#     _deploy_baseline_partition_findings helper (mode=attributable). Prints the subset of
#     <findings> that POSITIVELY names an identifier matching (by basename, or by the same
#     governed-glob/governing-source second signal) an entry in <modified_files_json>. This is
#     the primitive the self-attribution screen (see
#     context/patterns/batch-orchestration-guardrails.md's "### The Inter-Cycle Redeploy
#     Checkpoint" subsection) uses to stop a finding this task ITSELF caused from hiding behind
#     "it predates my own redeploy" on the temporally-pre-existing branch -- a disk-driven check
#     (e.g. check-extension-docs.sh's Rule Q) reaches its verdict from committed source-store
#     state, which does not change between a checkpoint's pre_findings and post_findings
#     snapshots, so "predates this redeploy" and "this task caused it" are otherwise
#     indistinguishable there.
#
#     DELIBERATE FAIL-SAFE ASYMMETRY (read before "fixing" either function to match the other):
#     deploy_baseline_unattributable_findings fail-safes toward BLOCKING -- an identifier-free
#     finding is NEVER printed (never cleared), because it is a NARROWING filter on an otherwise-
#     BLOCKING branch (candidate new findings default to blocking the whole batch; this filter
#     only shrinks that set). deploy_baseline_self_attributable_findings fail-safes toward
#     PROCEEDING -- an identifier-free finding is ALSO never printed, but here that means never
#     NEWLY BLOCKING, because this filter is a NARROWING filter newly added to an ALREADY-
#     PROCEEDING branch (the temporally-pre-existing branch defaults to proceeding; this filter
#     only shrinks the proceeding set by carving out self-caused findings). A false negative in
#     either function reproduces today's pre-existing behavior exactly; a false positive in the
#     second function would brick every completion whenever any identifier-free red finding
#     exists, which is precisely the batch-wide brick the pre-existing branch was designed to
#     avoid. The two functions read as mirror images of each other, but their SHARED fail-safe
#     direction (never report an identifier-free line) serves OPPOSITE purposes depending on
#     which branch's default behavior it is narrowing -- this is intentional, not an
#     inconsistency to resolve.
#
# None of the five functions ever exits non-zero or raises on a normal (findings-bearing or
# empty) run; all `sort -u` their findings-text inputs/outputs so caller-side ordering never
# matters for any comparison.
#
# SELF_ATTRIBUTION_GATE_MODE (consumed by BOTH call sites, command-gate-out.sh's rc==6 branch
# (c) and orchestrate-cycle-plan.sh's checkpoint branch (c) -- declared once here, in the shared
# library, so the two cannot drift to different defaults). Mirrors the ORPHAN_GATE_MODE /
# INDEX_TRUTH_GATE_MODE / STRICT_CORE_DEPLOY precedent in check-extension-docs.sh: "hard"
# (default) withholds the self-attributed task's completion; "advisory" prints the same notice
# and proceeds anyway; "off" skips the screen entirely, restoring the exact pre-this-library-
# addition branch-(c) behavior at both sites. Operator-only -- never set in committed config.
SELF_ATTRIBUTION_GATE_MODE="${SELF_ATTRIBUTION_GATE_MODE:-hard}"

# ─── deploy_baseline_command_snapshot <command> <run_dir> ──────────────────────────────────────
# See this file's header for the full contract. `cd`s into <run_dir>, `eval`s <command>, and
# normalizes its output to a sorted, de-duplicated `^FINDING ` line set -- never aborting and
# never propagating the command's own rc. A missing or unreadable <run_dir> degrades to the same
# loud-failure branch as any other unusable command, rather than aborting this function or its
# caller.
deploy_baseline_command_snapshot() {
  local _dbcs_cmd="$1"
  local _dbcs_run_dir="$2"
  local _dbcs_rc=0
  local _dbcs_out
  # Safe-capture idiom: `rc` is pre-initialized to 0 above, and a routine nonzero return from the
  # declared command must never abort THIS function's caller, since this library is sourced into
  # the caller's own shell (not a subshell) and may run under the caller's `set -euo pipefail`.
  _dbcs_out="$(cd "$_dbcs_run_dir" 2>/dev/null && eval "$_dbcs_cmd" 2>/dev/null)" || _dbcs_rc=$?
  local _dbcs_findings
  _dbcs_findings="$(printf '%s\n' "$_dbcs_out" | grep '^FINDING ' | sort -u || true)"
  if [ "$_dbcs_rc" -ne 0 ] && [ -z "$_dbcs_findings" ]; then
    echo "FINDING gate0 [CLOSING-GATE-UNUSABLE] declared command exited ${_dbcs_rc} with no parseable FINDING line: ${_dbcs_cmd}"
    return 0
  fi
  printf '%s\n' "$_dbcs_findings"
  return 0
}

# ─── deploy_findings_census_record <site> <depth> <gate_selection> <wall_ms> <spawn_delta> ─────
# See this file's header for the full contract. Internal to this library -- called only from
# deploy_findings_snapshot below.
deploy_findings_census_record() {
  local _dfcr_site="$1" _dfcr_depth="$2" _dfcr_gate_selection="$3" _dfcr_wall_ms="$4" _dfcr_spawn_delta="$5"
  {
    local _dfcr_repo_root
    _dfcr_repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" || return 0
    [ -z "$_dfcr_repo_root" ] && return 0
    local _dfcr_session="${DEPLOY_SNAPSHOT_CENSUS_SESSION:-unknown}"
    local _dfcr_census_dir="${_dfcr_repo_root}/specs/.orchestration/census"
    mkdir -p "$_dfcr_census_dir" 2>/dev/null || return 0
    local _dfcr_census_file="${_dfcr_census_dir}/${_dfcr_session}.jsonl"
    local _dfcr_loadavg
    _dfcr_loadavg="$(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null)" || _dfcr_loadavg=""
    local _dfcr_ts
    _dfcr_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)" || _dfcr_ts=""
    case "$_dfcr_wall_ms" in ''|*[!0-9]*) _dfcr_wall_ms=0 ;; esac
    case "$_dfcr_spawn_delta" in ''|*[!0-9-]*) _dfcr_spawn_delta=0 ;; esac
    local _dfcr_row
    _dfcr_row="$(jq -n -c \
      --arg ts "$_dfcr_ts" --arg site "$_dfcr_site" --arg depth "$_dfcr_depth" \
      --arg gate_selection "$_dfcr_gate_selection" --argjson wall_ms "$_dfcr_wall_ms" \
      --argjson pid "$$" --argjson ppid "${PPID:-0}" --argjson spawn_delta "$_dfcr_spawn_delta" \
      --arg loadavg "$_dfcr_loadavg" --arg session_id "$_dfcr_session" \
      '{ts: $ts, site: $site, depth: $depth, gate_selection: $gate_selection, wall_ms: $wall_ms,
        pid: $pid, ppid: $ppid, spawn_delta: $spawn_delta, loadavg: $loadavg,
        session_id: $session_id}' 2>/dev/null)" || return 0
    [ -z "$_dfcr_row" ] && return 0
    printf '%s\n' "$_dfcr_row" >> "$_dfcr_census_file" 2>/dev/null
  } 2>/dev/null
  return 0
}

# ─── deploy_findings_snapshot <verify_deploy_path> [extra args...] ─────────────────────────────
#
# --skip-unchanged ADJUDICATED PER CALL SITE (battery-invocation-cost-fix work; supersedes the
# prior unconditional rejection recorded here, which this per-site adjudication REPLACES rather
# than relaxes uniformly): this function backs all SEVEN pre/post findings comparison call sites
# in the codebase (see this file's own header). They split into two structurally different
# groups:
#
#   FIVE PRE/POST CALLERS keep the filter, UNCONDITIONALLY, and the reason is structural, not a
#   residual scope limit: command-gate-out.sh's rc==6 handler and orchestrate-cycle-plan.sh's own
#   pre/post redeploy snapshots each take their two snapshots on OPPOSITE SIDES of a genuine
#   `deploy-headless.sh` redeploy. If the pre-redeploy snapshot ran a gate for real and the
#   post-redeploy snapshot then cache-skipped that SAME gate (a warm cache left over from some
#   unrelated earlier run, now stale relative to what the redeploy just changed), a finding the
#   redeploy just introduced on that gate would silently disappear from the new-findings diff --
#   a skip landing on one side of a real before/after comparison and not the other is a
#   correctness hole, not a speedup. For these five, `--skip-unchanged` stays structurally
#   UNREACHABLE: a caller passing it bare gets the loud stderr warning and the flag is dropped,
#   exactly as before this adjudication.
#
#   TWO CAPTURE/CONFIRM CALLERS (orchestrate-batch-gate.sh's shared batch-gate stage) may now
#   REACH the cache-skip path via the `--allow-skip-unchanged` sentinel below, because the hazard
#   above cannot arise there: Capture and Confirm are two ABSOLUTE snapshots of ONE unchanged,
#   already-deployed tree, combined by `deploy_baseline_confirm_new_findings`'s `comm -12`
#   INTERSECTION (a flake filter -- keep what reproduced) rather than a `comm -13` DIFFERENCE
#   across a deploy boundary. No redeploy happens between Capture and Confirm, so a cache skip
#   landing on one snapshot cannot land asymmetrically relative to the other: both halves of a
#   flake-filter pair over an unchanged tree would cache IDENTICALLY. This is the affirmative
#   ruling the record that first raised this adjudication asked to have stated explicitly, so it
#   is never re-proposed on scope grounds again.
#
# MECHANISM: `--allow-skip-unchanged`, a caller-supplied SENTINEL (never forwarded to
# verify-deploy.sh; stripped before the passthrough array is built, same as `--skip-unchanged`
# itself). Its presence anywhere in the caller's own argument list -- order-independent, detected
# by a dedicated pre-scan below rather than relying on positional ordering -- flips this one
# call's own `--skip-unchanged` handling from "filter with a warning" to "pass through
# unmodified". Absent the sentinel, behavior is BYTE-IDENTICAL to before this adjudication: filter
# plus the loud stderr warning. The five pre/post callers never pass the sentinel, so they remain
# provably unaffected -- see test-deploy-baseline-lib.sh's own regression-guard case asserting
# byte-identical forwarded args and stderr text for a sentinel-absent call.
#
# CENSUS INSTRUMENTATION (gate-ceiling-fit invocation-cost-profile work): wraps the invocation
# below to derive `site` (from ${DEPLOY_SNAPSHOT_CENSUS_SITE:-} when the caller set it -- required
# for a caller that dispatches this function through an `export -f` + `bash -c` child shell, where
# ${BASH_SOURCE[1]} cannot see the real caller -- else derived from
# ${BASH_SOURCE[1]##*/}:${BASH_LINENO[0]}, which correctly attributes a caller that sources this
# library directly into its own shell), `depth` (full / skip-slow / only-gate:<list>, read from
# the filtered arg list), `gate_selection` (the --only-gate value, or "all"), `wall_ms` (measured
# around the invocation), and a system-wide `spawn_delta` (/proc/stat's `processes` counter,
# sampled either side) -- then calls deploy_findings_census_record. This never changes this
# function's own return value or stdout; the census call is wrapped fail-open at both this call
# site and inside the function itself.
deploy_findings_snapshot() {
  local verify_deploy_path="$1"
  shift || true
  # Pre-scan for the --allow-skip-unchanged sentinel -- order-independent (the sentinel may
  # appear before or after a literal --skip-unchanged in the caller's own argument list; a
  # single left-to-right filtering pass alone would be order-dependent, which this pre-scan
  # avoids). The sentinel itself is never added to the filtered/forwarded array below.
  local _dfs_allow_skip_unchanged=0
  local _dfs_scan_arg
  for _dfs_scan_arg in "$@"; do
    if [ "$_dfs_scan_arg" = "--allow-skip-unchanged" ]; then
      _dfs_allow_skip_unchanged=1
      break
    fi
  done
  local -a _dfs_filtered_args=()
  local _dfs_arg
  for _dfs_arg in "$@"; do
    case "$_dfs_arg" in
      --allow-skip-unchanged)
        continue
        ;;
      --skip-unchanged)
        if [ "$_dfs_allow_skip_unchanged" -eq 1 ]; then
          _dfs_filtered_args+=("$_dfs_arg")
        else
          echo "WARNING: deploy_findings_snapshot: ignoring --skip-unchanged passed by caller -- a findings snapshot always runs the full gate set, never the cache-skip fast path, unless the caller also passed --allow-skip-unchanged (see this function's header)" >&2
        fi
        continue
        ;;
    esac
    _dfs_filtered_args+=("$_dfs_arg")
  done
  # --override-batch-gate-deferral (gate-ceiling-fit Phase 5/8): added UNCONDITIONALLY, for
  # every caller, never only on explicit request. verify-deploy.sh's own entry guard refuses an
  # unfiltered invocation while a batch-gate-pending marker exists, aimed at the ACTUAL incident
  # this work traces to -- a DISPATCHED AGENT shelling out to verify-deploy.sh directly from
  # inside its own implement phase, ignoring the advisory deferral directive. Every real caller
  # of THIS function (command-gate-out.sh's Inter-Cycle Redeploy Checkpoint,
  # orchestrate-cycle-plan.sh's own pre/post redeploy snapshots, orchestrate-batch-gate.sh's
  # shared capture) is infrastructure-level before/after drift detection around a redeploy
  # action, categorically different from that incident and never itself "a task's own duplicate
  # full battery" -- so none of them should ever be deferred by this guard. Harmless if a
  # caller already passed the same flag (a boolean, idempotent either way).
  _dfs_filtered_args+=(--override-batch-gate-deferral)

  # ─── Census: derive site/depth/gate_selection before invoking (see header note above) ─────────
  # LEAK GUARD (found live during the before/after measurement this library's own instrumentation
  # was built for): DEPLOY_SNAPSHOT_CENSUS_SITE/_SESSION are read into LOCAL variables here, then
  # explicitly unset from the environment before the verify-deploy.sh subprocess below is
  # invoked. Without this, a caller-set override (a plain environment export, which crosses
  # process boundaries unlike `export -f`) would otherwise be inherited by every descendant of
  # that subprocess too -- including, concretely, Gate 8's own `run-all.sh` invocation and
  # whatever shell suite IT runs that itself calls deploy_findings_snapshot again (e.g.
  # test-deploy-baseline-lib.sh's own fixture cases), silently mislabeling that suite's entirely
  # unrelated internal calls with THIS invocation's own site/session. Observed live: dozens of
  # census rows attributed to one Capture/Confirm harness call that were actually
  # test-deploy-baseline-lib.sh's own nested fixture invocations. The local capture here preserves
  # the override's OWN value for this call's own census row even after the environment copy is
  # removed.
  local _dfs_site="${DEPLOY_SNAPSHOT_CENSUS_SITE:-}"
  local _dfs_session="${DEPLOY_SNAPSHOT_CENSUS_SESSION:-}"
  unset DEPLOY_SNAPSHOT_CENSUS_SITE DEPLOY_SNAPSHOT_CENSUS_SESSION 2>/dev/null || true
  [ -z "$_dfs_site" ] && _dfs_site="${BASH_SOURCE[1]##*/}:${BASH_LINENO[0]}"
  local _dfs_depth="full"
  local _dfs_gate_selection="all"
  local _dfs_i
  for (( _dfs_i=0; _dfs_i<${#_dfs_filtered_args[@]}; _dfs_i++ )); do
    case "${_dfs_filtered_args[$_dfs_i]}" in
      --skip-slow) _dfs_depth="skip-slow" ;;
      --only-gate)
        _dfs_gate_selection="${_dfs_filtered_args[$(( _dfs_i + 1 ))]:-}"
        _dfs_depth="only-gate:${_dfs_gate_selection}"
        ;;
    esac
  done
  local _dfs_spawn_before _dfs_spawn_after _dfs_spawn_delta=0
  _dfs_spawn_before="$(awk '/^processes/ {print $2}' /proc/stat 2>/dev/null)" || _dfs_spawn_before=""
  local _dfs_t0 _dfs_t1 _dfs_wall_ms=0
  _dfs_t0="$(date +%s%3N 2>/dev/null)" || _dfs_t0=""

  local rc=0
  local out
  out="$(bash "$verify_deploy_path" --findings --quiet "${_dfs_filtered_args[@]}" 2>/dev/null)" || rc=$?

  _dfs_t1="$(date +%s%3N 2>/dev/null)" || _dfs_t1=""
  _dfs_spawn_after="$(awk '/^processes/ {print $2}' /proc/stat 2>/dev/null)" || _dfs_spawn_after=""
  case "$_dfs_t0" in ''|*[!0-9]*) _dfs_t0="" ;; esac
  case "$_dfs_t1" in ''|*[!0-9]*) _dfs_t1="" ;; esac
  if [ -n "$_dfs_t0" ] && [ -n "$_dfs_t1" ]; then
    _dfs_wall_ms=$(( _dfs_t1 - _dfs_t0 ))
  fi
  case "$_dfs_spawn_before" in ''|*[!0-9]*) _dfs_spawn_before="" ;; esac
  case "$_dfs_spawn_after" in ''|*[!0-9]*) _dfs_spawn_after="" ;; esac
  if [ -n "$_dfs_spawn_before" ] && [ -n "$_dfs_spawn_after" ]; then
    _dfs_spawn_delta=$(( _dfs_spawn_after - _dfs_spawn_before ))
  fi
  DEPLOY_SNAPSHOT_CENSUS_SESSION="$_dfs_session" deploy_findings_census_record "$_dfs_site" "$_dfs_depth" "$_dfs_gate_selection" "$_dfs_wall_ms" "$_dfs_spawn_delta" 2>/dev/null || true

  if [ "$rc" -eq 2 ]; then
    echo "FINDING gate0 [SENTINEL] verify-deploy could not run (exit 2)"
  else
    # `|| true`: a clean verify-deploy run (no FINDING lines) makes `grep` return 1 (no match),
    # which -- under a caller's `set -e -o pipefail` (this function runs in the caller's own
    # shell, being sourced, not a subshell) -- would otherwise abort the CALLER's script the
    # moment it captures this function's output via `x=$(deploy_findings_snapshot ...)`. An
    # empty findings set is a normal, expected outcome here, never an error.
    printf '%s\n' "$out" | grep '^FINDING ' | sort -u || true
  fi
}

# ─── deploy_baseline_new_findings <pre_findings> <post_findings> ───────────────────────────────
deploy_baseline_new_findings() {
  local pre="$1"
  local post="$2"
  comm -13 \
    <(printf '%s\n' "$pre" | sort -u) \
    <(printf '%s\n' "$post" | sort -u)
}

# ─── deploy_baseline_confirm_new_findings <candidate_new> <confirm_snapshot> ───────────────────
deploy_baseline_confirm_new_findings() {
  local candidate_new="$1"
  local confirm_snapshot="$2"
  # `comm -12`: lines common to both -- the candidate findings that reproduced on the
  # confirmation snapshot. A candidate absent from confirm_snapshot (flaky) is silently excluded
  # from the intersection; comm's own "not blank" behavior on an all-empty candidate_new input
  # (a caller error, since this is only ever called with a non-empty candidate) is not specially
  # guarded here -- see the header note that callers gate this call on non-empty candidate_new.
  comm -12 \
    <(printf '%s\n' "$candidate_new" | sort -u) \
    <(printf '%s\n' "$confirm_snapshot" | sort -u)
}

# ─── Governing-source map ───────────────────────────────────────────────────────────────────────
# Index i's glob and its governing-source list describe the SAME rule. The glob is matched (as a
# bash `case` pattern) against each punctuation-stripped identifier token in a finding line; the
# governing-source list is space-separated BASENAMES compared against the batch's modified files.
# A match on both halves makes the finding attributable. See the "SECOND ATTRIBUTION SIGNAL"
# paragraph in this file's header for why basename equality alone is insufficient.
declare -a DEPLOY_BASELINE_GOVERNED_GLOBS=(
  '*/000_probe/*'
  '*.lock'
  '*.gitignore'
)
declare -a DEPLOY_BASELINE_GOVERNING_SOURCES=(
  'runtime-file-patterns.sh init-specs.sh orchestrator-runtime-files.md check-runtime-file-tracking.sh'
  'runtime-file-patterns.sh init-specs.sh orchestrator-runtime-files.md check-runtime-file-tracking.sh'
  'runtime-file-patterns.sh init-specs.sh orchestrator-runtime-files.md check-runtime-file-tracking.sh'
)

# ─── _deploy_baseline_partition_findings <findings> <modified_files_json> <mode> ───────────────
# Internal, unexported helper carrying the identifier-scanning loop shared by both polarities.
# <mode> is one of:
#   attributable    -- print lines where has_ident=1 AND at least one identifier matched
#   unattributable  -- print lines where has_ident=1 AND no identifier matched (today's
#                       deploy_baseline_unattributable_findings contract, unchanged)
# An identifier-free line (has_ident=0) is NEVER printed by either mode -- see the "DELIBERATE
# FAIL-SAFE ASYMMETRY" paragraph in this file's header for why that single shared rule serves
# opposite purposes depending on which polarity is asking.
_deploy_baseline_partition_findings() {
  local findings="$1"
  local modified_files_json="$2"
  local mode="$3"
  local mod_basenames
  # `2>/dev/null || true`: a malformed/empty modified_files_json must never abort the caller --
  # it degrades to "no modified files", under which every identifier-bearing finding is
  # unattributable (mode=unattributable still reports it; mode=attributable still does not).
  mod_basenames="$(printf '%s' "$modified_files_json" | jq -r '(. // [])[]?' 2>/dev/null | xargs -r -n1 basename 2>/dev/null)" || true

  local line word token has_ident matched_local gi gsrc
  printf '%s\n' "$findings" | while IFS= read -r line; do
    [ -z "$line" ] && continue
    has_ident=0
    matched_local=0
    for word in $line; do
      # Strip common surrounding punctuation (parens, brackets, colons, commas, trailing
      # periods) so a token embedded in prose (e.g. "(test-lake-build-guard.sh)," or
      # "gate8:") still matches its bare path/basename form.
      token="$(printf '%s' "$word" | sed -e 's/^[][(),:;]*//' -e 's/[][(),:;]*$//' -e 's/\.$//')"
      case "$token" in
        */*|*.sh|*.md|*.lua|*.json)
          has_ident=1
          if [ -n "$mod_basenames" ] && printf '%s\n' "$mod_basenames" | grep -qxF "$(basename "$token")"; then
            matched_local=1
          fi
          # Second signal: a derived/probe path the batch cannot match by basename, but whose
          # governing source the batch DID modify, is attributable. See the header's "SECOND
          # ATTRIBUTION SIGNAL" paragraph.
          if [ "$matched_local" -eq 0 ] && [ -n "$mod_basenames" ]; then
            for gi in "${!DEPLOY_BASELINE_GOVERNED_GLOBS[@]}"; do
              # shellcheck disable=SC2254
              case "$token" in
                ${DEPLOY_BASELINE_GOVERNED_GLOBS[$gi]})
                  for gsrc in ${DEPLOY_BASELINE_GOVERNING_SOURCES[$gi]}; do
                    if printf '%s\n' "$mod_basenames" | grep -qxF "$gsrc"; then
                      matched_local=1
                      break
                    fi
                  done
                  ;;
              esac
              [ "$matched_local" -eq 1 ] && break
            done
          fi
          ;;
      esac
    done
    if [ "$mode" = "attributable" ]; then
      if [ "$has_ident" -eq 1 ] && [ "$matched_local" -eq 1 ]; then
        printf '%s\n' "$line"
      fi
    else
      if [ "$has_ident" -eq 1 ] && [ "$matched_local" -eq 0 ]; then
        printf '%s\n' "$line"
      fi
    fi
  done
}

# ─── deploy_baseline_unattributable_findings <findings> <modified_files_json> ──────────────────
# Thin wrapper (mode=unattributable) over _deploy_baseline_partition_findings. Contract
# unchanged byte-for-byte: existing test-deploy-baseline-lib.sh cases pass with no edits -- that
# is this refactor's own regression proof.
deploy_baseline_unattributable_findings() {
  _deploy_baseline_partition_findings "$1" "$2" unattributable
}

# ─── deploy_baseline_self_attributable_findings <findings> <modified_files_json> ──────────────
# Thin wrapper (mode=attributable) over _deploy_baseline_partition_findings. See this file's
# header for the full contract and the deliberate fail-safe-direction asymmetry with its sibling.
deploy_baseline_self_attributable_findings() {
  _deploy_baseline_partition_findings "$1" "$2" attributable
}
