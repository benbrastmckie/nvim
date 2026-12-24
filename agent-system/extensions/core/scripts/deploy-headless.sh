#!/usr/bin/env bash
# deploy-headless.sh - Regenerate a repo's .claude/ deploy tree without an interactive picker.
#
# Drives the manifest-driven extension loader (neotex.plugins.ai.shared.extensions.init's
# `manager`) headlessly -- the single deploy engine, reachable both interactively (the picker's
# entries) and from here. This is the ONLY engine as of the deploy-engine consolidation: the
# former glob+allow-list `load_all_globally` path (and the picker's separate "Reload All"
# unload-all/load-all reimplementation) have been retired onto `manager.resync_all` /
# `manager.wipe`, both of which this script now calls.
#
# Two modes:
#   (default, no flag)  Resync, plus a bounded post-regeneration orphan prune. Force-loads `core`
#                        (bootstrapping it if this is the first deploy into TARGET_REPO, since a
#                        target that has only ever used the retired glob-based engine has no
#                        `core` entry in its project-root extension state yet -- see the
#                        "Bootstrap safety" note below), then force-resyncs every other
#                        currently-active extension via `manager.resync_all` -- itself still
#                        additive-only, never destructive to anything it writes. AFTER that
#                        resync lands, this mode also calls `manager.find_orphans()` (the same
#                        detection path verify-deploy.sh gate 13 already uses) and removes every
#                        path it returns: a deployed file no currently-loaded extension's manifest
#                        declares. `find_orphans()` already excludes runtime artifacts, every
#                        merged/generated path (including settings.json/settings.local.json), and
#                        every `.syncprotect`-listed path before returning its result, so this
#                        prune step adds no exclusion logic of its own -- see
#                        context/patterns/deploy-orphan-detection.md for the full exclusion
#                        contract. This is the one way this default mode removes anything.
#   --minimal-init DIR   Opt-in escape hatch for CI/container environments with no user nvim
#                        config: injects `--clean --cmd "set rtp+=DIR"` into the nvim invocation
#                        instead of the default `nvim --headless` (which loads init.lua and pays
#                        a full lazy.nvim plugin bootstrap). DIR is the nvim CONFIG directory
#                        (the directory init.lua would normally live in) -- for a consumer repo
#                        this is NOT the same as the deploy TARGET, so it is always explicit and
#                        never derived from TARGET; in CI, where the checkout IS the nvim config
#                        repo, the two coincide and DIR == TARGET. Default OFF: absent this flag,
#                        behavior is byte-for-byte unchanged (plain `nvim --headless`, same as
#                        before this flag existed). The extension manager has no plugin
#                        dependency, so `manager.load`/`manager.resync_all` need nothing from
#                        init.lua or lazy.nvim -- confirmed by a direct probe into a scratch
#                        clone before this flag was added. DIR is ALSO threaded through to the
#                        extension manager's own `ext_config.claude(global_dir)` call at both of
#                        this script's nvim invocations below: absent the flag, `global_dir` is
#                        omitted and the manager falls back to its own `~/.config/nvim` default,
#                        which only coincides with an arbitrary checkout when `$HOME` happens to
#                        match -- exactly the gap this flag closes when it IS supplied. This flag
#                        is threaded through to the inline `verify-deploy.sh` call below (its own
#                        `--minimal-init DIR` -- see that script's header for its two nvim call
#                        sites, which receive the identical `global_dir` treatment).
#   --wipe               Full destructive sequence via `manager.wipe`: snapshot
#                        settings.json/settings.local.json/.syncprotect-listed paths -> `rm -rf
#                        .claude` -> reload every formerly-active extension -> restore the
#                        snapshot as the merge base before re-applying settings fragments ->
#                        clear the snapshot staging directory. Refuses (exits 2, .claude left
#                        untouched) if the pre-wipe snapshot itself fails.
#   --consumer-report    Opt-in additive report: after verification, walk the known-consumer
#                        registry via check-consumer-freshness.sh --stale-only and print any
#                        STALE/CANNOTVERIFY rows plus a CONSUMERS_STALE=<n> marker (see below).
#                        Always explicit, never derived. Default OFF: absent this flag, the
#                        post-deploy consumer walk does not run at all -- no rows, no marker,
#                        and the redeploy checkpoint pays none of its wall-clock cost. This is a
#                        report step only; it was never part of verification and passing or
#                        failing this flag never changes verify_rc or the exit code.
#   --skip-verify        Opt-in: suppress this script's inline `verify-deploy.sh --skip-slow`
#                        pass entirely. For callers that already take their own independent,
#                        full-depth (no --skip-slow) verify-deploy.sh findings snapshot around
#                        this call -- on that path the inline pass is wholly redundant cost,
#                        never additional information. A suppressed verify is NOT a passed
#                        verify: exits 4 / `RESULT=landed_verify_skipped` (see below), never 0.
#                        Default OFF: absent this flag, behavior is byte-for-byte unchanged.
#
# Bootstrap safety (why the default mode is NOT a bare `manager.resync_all` call): the
# now-retired `load_all_globally` engine never wrote to a project's extension state file
# (`.claude-extensions.json`) -- it was a stateless glob+copy, not `manager`-driven. Every repo
# that has only ever been deployed via that engine (or via this very script, historically) has
# NO "core" entry in its `.claude-extensions.json`, so `manager.resync_all` alone -- which only
# resyncs extensions the state file already marks active -- would silently deploy nothing on
# such a repo's first post-consolidation run. Force-loading `core` unconditionally first closes
# this gap: it is a no-op-safe re-copy on a repo where core is already active, and a genuine
# bootstrap on one where it isn't.
#
# SAFETY: this overwrites deployed files under .claude/ with their source-store versions (and,
# under --wipe, deletes .claude/ entirely before rebuilding it). It must always be invoked
# deliberately -- never as a silent side effect of an unrelated operation. Files listed in
# .syncprotect are honored by the underlying copy engine and (--wipe only) additionally
# snapshotted/restored across the deletion. Exactly one automated caller is sanctioned to invoke
# this script as part of a larger operation: `skill-orchestrate`'s Stage MT-3 step 7 (the
# inter-cycle redeploy checkpoint) -- see context/patterns/regeneration-is-manual-only.md's
# `## Automated Exception` subsection for the full justification and its explicit "does not
# license any other automated caller" boundary. That subsection also documents this script's
# entry points, which were rewritten as part of the same consolidation this header describes.
#
# SELF-OVERWRITE HAZARD: bash reads a script incrementally by byte offset as it executes it, not
# by loading the whole file into memory upfront. The copy engine's write path overwrites an
# existing target file in place -- with no temp-then-rename indirection. When this script is
# invoked as `bash .claude/scripts/deploy-headless.sh` from inside the very repo it targets (the
# default: TARGET defaults to $(pwd)), the nvim subprocess it launches will overwrite this
# on-disk file mid-execution. A script whose top-level statements are read one at a time would
# resume reading at a stale byte offset into the NEW file content after that overwrite --
# undefined behavior, not merely "the rest of the old script still runs." The fix: this file's
# entire executable body is a single `main()` function, defined in full (and therefore fully
# parsed by bash) BEFORE any of it runs, invoked as the file's last physical command with
# nothing following it. Every exit path inside `main` calls `exit` explicitly -- never `return`
# followed by further top-level reads -- so no code path depends on bytes read after the
# overwrite could occur. Do not undo this structure by moving logic back to top level.
#
# Usage:
#   deploy-headless.sh [TARGET_REPO]         # resync (default): bootstrap-safe, non-destructive
#   deploy-headless.sh --wipe [TARGET_REPO]  # full destructive wipe+regenerate (see above)
#   deploy-headless.sh --dry-run [...]       # report what would run; deploy nothing
#   deploy-headless.sh --minimal-init DIR [TARGET_REPO]  # skip the lazy.nvim/init.lua bootstrap
#   deploy-headless.sh --consumer-report [...]           # additionally run the post-deploy
#                                                         # consumer-freshness walk (default OFF)
#
# Exit codes:
#   0  deploy completed (artifact count reported) and verification (fast gates) passed
#   1  usage error, target is not a git repository, or nvim unavailable
#   2  the headless Neovim invocation failed, reported no result, or (--wipe only) the pre-wipe
#      snapshot was refused
#   3  the deploy itself landed, but the inline `verify-deploy.sh --skip-slow` run reported one
#      or more failures -- unlike 1 and 2, exit 3 means the tree WAS modified. See
#      context/patterns/regeneration-is-manual-only.md's
#      `### deploy-headless.sh's Inline Verification and Exit Code 3` subsection for the
#      fast-vs-full gate split and the current orchestrator-consumer interaction with this code.
#      Not emitted under --dry-run, which returns 0 before verification ever runs.
#   4  the deploy itself landed, but inline verification was SUPPRESSED by --skip-verify --
#      like 3, the tree WAS modified; unlike 0, this is NOT "verified clean" (verify never ran).
#      Reachable ONLY when --skip-verify is passed; never emitted otherwise. See
#      context/patterns/regeneration-is-manual-only.md's `### deploy-headless.sh's Inline
#      Verification and Exit Code 3` subsection for the suppression contract.
#
# Expected runtime and the required Bash-tool timeout at the point of use: measured on this
# host, a `--skip-verify` run (the independent-verification-snapshot case, as above) lands in
# roughly 10 seconds; a default run with inline verification included runs several minutes
# longer. Either way, the caller's Bash tool `timeout` parameter MUST be raised to `600000`
# (600s, its ceiling) rather than left at its `120000`ms default, paired with an inner
# `timeout 540` on the invocation itself -- see context/patterns/external-process-wait.md Rule 1
# for the full pairing and why the inner bound alone is inert at the default tool-parameter
# value. On an inner-bound exit `124`, the bound fired mid-run -- re-check whether the deploy
# landed (RESULT= marker, or verify-deploy.sh) before assuming failure, per that same Rule 1's
# exit-124 step. Separately, for a `verify-deploy.sh` full-gate run specifically that hits this
# same exit-124 case, the sanctioned fallback is one re-run at `--skip-slow` depth with the
# baseline explicitly recorded as `--skip-slow` depth -- never silently compared against a
# full-depth baseline (this is a `verify-deploy.sh`-specific gate-depth property, not part of
# Rule 1's own caller-agnostic idiom).
#
# Machine-readable marker vocabulary (the caller-facing contract, stdout, one line each):
#   [deploy-headless] RESULT=not_landed            -- exit 1 or 2. Always printed by a
#                                                     non-dry-run, non---help invocation.
#   [deploy-headless] RESULT=landed_verify_clean   -- exit 0. Always printed by a
#                                                     non-dry-run, non---help invocation.
#   [deploy-headless] RESULT=landed_verify_red     -- exit 3. Always printed by a
#                                                     non-dry-run, non---help invocation.
#   [deploy-headless] RESULT=landed_verify_skipped -- exit 4. Printed ONLY when --skip-verify
#                                                     was passed on a non-dry-run, non---help
#                                                     invocation. A suppressed verify is not a
#                                                     passed verify -- never read this as clean.
#   [deploy-headless] CONSUMERS_STALE=<n>          -- count of stale/cannot-verify consumer rows
#                                                     from the post-deploy consumer-freshness
#                                                     report. Opt-in only: printed ONLY when
#                                                     --consumer-report is passed (and, as
#                                                     before, only when the deployed checker
#                                                     exists -- 0 if none stale, or if that
#                                                     report never ran, e.g. a too-stale deployed
#                                                     tree). Absent --consumer-report this line
#                                                     is never printed at all. Report-only; NEVER
#                                                     folded into RESULT= or the exit code -- see
#                                                     the confound paragraph below.
#
# THREE CONFOUNDS THAT ARE NOT THE SAME THING, made distinguishable below (this script's own
# RESULT= marker) and NEVER conflated in the exit code: "the deploy did not land" (1/2),
# "the deploy landed but a gate is red -- possibly pre-existing, this script does not know"
# (3), and "one or more OTHER, already-known consumer repos are behind the source store". The
# third is REPORT-ONLY, opt-in via --consumer-report (default OFF -- the walk does not run at
# all absent that flag), and structurally CANNOT influence the exit code above: when it does
# run, the post-deploy consumer-freshness check (via check-consumer-freshness.sh --stale-only)
# runs strictly after $verify_rc is already fixed, and its own result is unconditionally
# discarded with `|| true` -- confirmed at runtime, not merely by reading the code (see the
# inline comment at that block). A caller that wants the consumer-staleness signal on its own
# passes --consumer-report and reads the CONSUMERS_STALE=<n> marker; it is never folded into
# 0/1/2/3/4.
set -euo pipefail

EXT_CONFIG_MODULE="neotex.plugins.ai.shared.extensions.config"
EXT_INIT_MODULE="neotex.plugins.ai.shared.extensions.init"

# specs/.deploy-lock/ fail-open mutex, mirroring the acquire/warn-and-proceed shape of
# specs/.commit-lock/ (see scripts/git-commit-scoped.sh). Implemented inline, WITHOUT sourcing
# scripts/task-lock.sh: this script is about to overwrite the deployed copy of task-lock.sh
# itself, so depending on it here would mean depending on the very file being replaced.
DEPLOY_LOCK_STALE_SEC="${DEPLOY_LOCK_STALE_SEC:-120}"

main() {
  local DRY_RUN=false
  local WIPE=false
  local TARGET=""
  local MINIMAL_INIT_DIR=""
  local CONSUMER_REPORT=false
  local SKIP_VERIFY=false

  # _dh_result_and_exit <RESULT_token> <exit_code> - the single machine-readable outcome marker
  # this script emits before every exit path that follows a real deploy ATTEMPT (i.e. every
  # exit 1/2 below --dry-run's own early exit, and the three exit 0/3/4 paths at the very end).
  # A caller greps stdout/stderr for `RESULT=` rather than inferring the distinction from an exit
  # code plus log prose:
  #   RESULT=not_landed          -- exit 1 or 2: the deploy did not land (usage/environment
  #                                 error, or the headless nvim invocation itself failed).
  #   RESULT=landed_verify_clean -- exit 0: the deploy landed and verify-deploy.sh is clean.
  #   RESULT=landed_verify_red   -- exit 3: the deploy landed but verify-deploy.sh reported one
  #                                 or more findings (may be pre-existing; this script does not
  #                                 distinguish that -- see command-gate-out.sh / the inter-cycle
  #                                 redeploy checkpoint for the baseline-relative comparison that
  #   RESULT=landed_verify_skipped -- exit 4: the deploy landed but --skip-verify suppressed the
  #                                 inline verify-deploy.sh pass entirely. Not a passed verify.
  #                                 does).
  # NOT emitted under --dry-run (which returns 0 before any deploy is attempted) or --help
  # (which performs no deploy at all) -- consistent with this script's existing documented
  # "Not emitted under --dry-run" carve-out for exit 3.
  _dh_result_and_exit() {
    echo "[deploy-headless] RESULT=$1"
    exit "$2"
  }

  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) DRY_RUN=true; shift ;;
      --wipe) WIPE=true; shift ;;
      --consumer-report) CONSUMER_REPORT=true; shift ;;
      --skip-verify) SKIP_VERIFY=true; shift ;;
      --minimal-init)
        if [ $# -lt 2 ] || [ -z "$2" ]; then
          echo "ERROR: --minimal-init requires a DIR argument (the nvim config directory)" >&2
          _dh_result_and_exit not_landed 1
        fi
        MINIMAL_INIT_DIR="$2"; shift 2
        ;;
      -h|--help)
        sed -n '2,149p' "$0" | sed 's/^# \{0,1\}//'
        exit 0
        ;;
      -*)
        echo "ERROR: unknown flag: $1" >&2
        echo "Usage: deploy-headless.sh [--dry-run] [--wipe] [--minimal-init DIR] [--consumer-report] [--skip-verify] [TARGET_REPO]" >&2
        _dh_result_and_exit not_landed 1
        ;;
      *)
        if [ -n "$TARGET" ]; then
          echo "ERROR: more than one target given: '$TARGET' and '$1'" >&2
          _dh_result_and_exit not_landed 1
        fi
        TARGET="$1"; shift
        ;;
    esac
  done

  if [ -n "$MINIMAL_INIT_DIR" ] && [ ! -d "$MINIMAL_INIT_DIR" ]; then
    echo "ERROR: --minimal-init directory does not exist: $MINIMAL_INIT_DIR" >&2
    _dh_result_and_exit not_landed 1
  fi

  TARGET="${TARGET:-$(pwd)}"

  if [ ! -d "$TARGET" ]; then
    echo "ERROR: target is not a directory: $TARGET" >&2
    _dh_result_and_exit not_landed 1
  fi

  TARGET="$(cd "$TARGET" && pwd)"

  # Refuse to deploy into a non-repository. The deploy tree is gitignored-but-repo-scoped; running
  # this in an arbitrary directory would scatter 200+ files somewhere the user did not intend.
  if ! git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
    echo "ERROR: not a git repository: $TARGET" >&2
    echo "Refusing to deploy the extension tree outside a repository." >&2
    _dh_result_and_exit not_landed 1
  fi

  if ! command -v nvim >/dev/null 2>&1; then
    echo "ERROR: nvim not found on PATH; cannot run the headless deploy." >&2
    _dh_result_and_exit not_landed 1
  fi

  # --- Mutex acquisition (attempted for both --dry-run and a live deploy; fail-open, non-blocking) ---
  # Ensure the parent specs/ directory exists first (non-atomic, harmless if it races with another
  # mkdir -p) so the leaf directory create below is the sole atomic-on-creation mutex primitive.
  mkdir -p "$TARGET/specs" 2>/dev/null || true
  local deploy_lock_dir="$TARGET/specs/.deploy-lock"
  local mutex_owned_here=false
  local mutex_status=""

  release_deploy_mutex() {
    if [ "$mutex_owned_here" = "true" ]; then
      rm -rf "$deploy_lock_dir" 2>/dev/null || true
      mutex_owned_here=false
    fi
  }
  trap release_deploy_mutex EXIT

  if mkdir "$deploy_lock_dir" 2>/dev/null; then
    { echo "pid=$$"; echo "claimed_at=$(date +%s)"; echo "session=${DEPLOY_SESSION:-unknown}"; } \
      > "$deploy_lock_dir/owner" 2>/dev/null || true
    mutex_owned_here=true
    mutex_status="acquired (this invocation, pid $$)"
  else
    local claimed_at="" age=999999
    claimed_at="$(grep -o 'claimed_at=[0-9]*' "$deploy_lock_dir/owner" 2>/dev/null | cut -d= -f2)" || true
    if [ -n "$claimed_at" ]; then
      age=$(( $(date +%s) - claimed_at ))
    fi
    if [ "$age" -gt "$DEPLOY_LOCK_STALE_SEC" ]; then
      echo "WARN: reclaiming stale specs/.deploy-lock mutex (age ${age}s > ${DEPLOY_LOCK_STALE_SEC}s threshold)." >&2
      rm -rf "$deploy_lock_dir" 2>/dev/null || true
      if mkdir "$deploy_lock_dir" 2>/dev/null; then
        { echo "pid=$$"; echo "claimed_at=$(date +%s)"; echo "session=${DEPLOY_SESSION:-unknown}"; } \
          > "$deploy_lock_dir/owner" 2>/dev/null || true
        mutex_owned_here=true
        mutex_status="acquired (reclaimed stale lock, age ${age}s)"
      else
        echo "WARNING: failed to acquire specs/.deploy-lock mutex even after stale reclaim attempt; proceeding unserialized (non-blocking, fail-open). A concurrent redeploy racing this one could corrupt the .claude/ tree." >&2
        mutex_status="not acquired (reclaim race lost); proceeding unserialized (fail-open)"
      fi
    else
      echo "WARNING: failed to acquire specs/.deploy-lock mutex (held, age ${age}s <= ${DEPLOY_LOCK_STALE_SEC}s threshold -- another session's deploy appears in progress); proceeding unserialized (non-blocking, fail-open). A concurrent redeploy racing this one could corrupt the .claude/ tree." >&2
      mutex_status="not acquired (held by other, age ${age}s); proceeding unserialized (fail-open)"
    fi
  fi

  if [ "$DRY_RUN" = "true" ]; then
    echo "[deploy-headless] DRY RUN -- nothing will be written."
    echo "  target repo : $TARGET"
    echo "  deploy tree : $TARGET/.claude"
    if [ -d "$TARGET/.claude" ]; then
      echo "  tree exists : yes ($(find "$TARGET/.claude" -type f 2>/dev/null | wc -l) files present)"
    else
      echo "  tree exists : no (would be created)"
    fi
    echo "  deploy-lock : $mutex_status"
    if [ "$WIPE" = "true" ]; then
      echo "  would run   : nvim --headless -> manager.wipe() [DESTRUCTIVE: snapshot -> rm -rf .claude -> regenerate -> restore]"
    else
      echo "  would run   : nvim --headless -> manager.load('core', {force=true}) -> manager.resync_all() -> manager.find_orphans() + prune"
    fi
    exit 0
  fi

  # --- Pre-deploy line_count auto-repair (runs BEFORE the nvim deploy invocation below, so the
  # corrected SOURCE agent-system/extensions/*/index-entries.json is what gets copied into
  # .claude/context/index.json in THIS SAME run -- check-extension-docs.sh's Rule R never sees
  # drift in the inline verify-deploy.sh call that follows). Stops line_count from being a
  # hand-maintained, silently-driftable declaration: every deploy repairs it from `wc -l` first.
  #
  # Guarded on BOTH agent-system/extensions/ existing (a source-store checkout; a repo that has
  # only ever received a deployed .claude/ tree -- an ordinary consumer -- has no such directory)
  # AND the deployed regenerator itself existing (a tree too stale to carry it yet is a silent
  # no-op, matching check-consumer-freshness.sh's own guard convention a few lines below). This
  # call runs the DEPLOYED copy ($TARGET/.claude/scripts/...), not the source-store copy: the
  # regenerator's own deploy-root-guard.sh refuses to run from the source store (its "../.."
  # root computation is only valid two levels under a deployed scripts/ tree), and for a
  # self-deploy (TARGET == this repo) the deployed copy resolves REPO_ROOT back to $TARGET,
  # which correctly contains agent-system/extensions/ as a sibling of .claude/.
  #
  # Every repair is reported, never silent -- the validate-artifact.sh --fix / D-A
  # auto-repair-reporting precedent -- on BOTH the repaired and the clean path.
  local line_count_regen="$TARGET/.claude/scripts/generate-context-line-counts.sh"
  if [ -d "$TARGET/agent-system/extensions" ] && [ -f "$line_count_regen" ]; then
    local line_count_output line_count_rc=0
    line_count_output="$(bash "$line_count_regen" --write 2>&1)" || line_count_rc=$?

    local line_count_changed
    line_count_changed=$(printf '%s\n' "$line_count_output" | grep -oE '^Changed: [0-9]+' | grep -oE '[0-9]+' | head -1) || true
    line_count_changed="${line_count_changed:-0}"

    local line_count_exts
    line_count_exts=$(printf '%s\n' "$line_count_output" | grep -E ', [1-9][0-9]* changed$' | cut -d: -f1 | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null) || true
    line_count_exts="${line_count_exts:-[]}"

    echo "[deploy-headless] line_count auto-repair: ${line_count_changed} entry/entries corrected from wc -l (extensions: $(echo "$line_count_exts" | jq -r 'join(", ")' 2>/dev/null || echo "$line_count_exts"))."

    if [ "$line_count_rc" -ne 0 ]; then
      echo "[deploy-headless] WARNING: line_count auto-repair exited ${line_count_rc} -- a source file may be missing (this cannot be auto-repaired):" >&2
      printf '%s\n' "$line_count_output" | grep -i 'missing source' >&2 || true
    fi

    # A durable specs/events.jsonl row was considered here (event type
    # index_line_count_auto_repair) but deliberately dropped, per this task's own risk-table
    # contingency: events-append.sh requires --session, and deploy-headless.sh has no natural
    # source for one -- it never sources scripts/lib/common.sh (the single canonical session-ID
    # generator; see test-common-lib.sh's single-source assertion) for the same self-overwrite
    # reason it never sources scripts/task-lock.sh (see the header's "specs/.deploy-lock/
    # fail-open mutex" comment above main()). Synthesizing an ad hoc id inline was tried and
    # reverted: it tripped that exact single-source lint. The console report two lines above is
    # the durable, unconditional record; dropping the event row keeps the report, never the
    # reverse.
  fi

  echo "[deploy-headless] Deploying extension tree into $TARGET/.claude ..."
  echo "[deploy-headless] deploy-lock: $mutex_status"

  # `manager` derives project_dir from the explicit project_dir option below, never from
  # vim.fn.getcwd() implicitly -- cwd is still set to TARGET for module resolution consistency
  # with the rest of the headless invocation. stderr is kept: a require failure or Lua error
  # must remain visible rather than be swallowed.
  #
  # NVIM_ARGS: the base nvim invocation, extended by --minimal-init to `--clean --cmd "set
  # rtp+=DIR"` instead of the default plain `nvim --headless` (which loads init.lua and pays the
  # full lazy.nvim plugin bootstrap). Absent --minimal-init this array is unchanged from before
  # the flag existed, so default-mode behavior stays byte-for-byte identical.
  local -a NVIM_ARGS=(nvim --headless)
  if [ -n "$MINIMAL_INIT_DIR" ]; then
    NVIM_ARGS+=(--clean --cmd "set rtp+=${MINIMAL_INIT_DIR}")
  fi

  # GLOBAL_DIR_ARG: the Lua argument spliced into ext_config.claude(...) below. Empty when
  # MINIMAL_INIT_DIR is empty, so the emitted call is the bare `ext_config.claude()` -- NEVER an
  # empty Lua string literal (`''`), since config.lua's `global_dir or vim.fn.expand(...)` treats
  # `''` as truthy and would silently redirect discovery to the process's cwd-relative root.
  # Otherwise a complete single-quoted Lua string literal naming MINIMAL_INIT_DIR, mirroring the
  # existing `project_dir = '${TARGET}'` splice convention already used in both calls below.
  local GLOBAL_DIR_ARG=""
  if [ -n "$MINIMAL_INIT_DIR" ]; then
    GLOBAL_DIR_ARG="'${MINIMAL_INIT_DIR}'"
  fi

  local output
  if [ "$WIPE" = "true" ]; then
    output=$(cd "$TARGET" && "${NVIM_ARGS[@]}" \
      -c "lua local ok1, ext_config = pcall(require, '${EXT_CONFIG_MODULE}'); local ok2, ext_init = pcall(require, '${EXT_INIT_MODULE}'); if not (ok1 and ok2) then print('DEPLOY_ERROR require: ' .. tostring(ok1 and ext_init or ext_config)) else local manager = ext_init.create(ext_config.claude(${GLOBAL_DIR_ARG})); local pok, wok, result = pcall(manager.wipe, {project_dir = '${TARGET}'}); if not pok then print('DEPLOY_ERROR call: ' .. tostring(wok)) elseif not wok then print('DEPLOY_ERROR wipe-refused: ' .. tostring(result)) elseif #result.failed > 0 then local msgs = {}; for _, f in ipairs(result.failed) do table.insert(msgs, f.name .. ': ' .. tostring(f.error)) end; print('DEPLOY_ERROR wipe-partial: ' .. table.concat(msgs, '; ')) else print('DEPLOY_COUNT=' .. tostring(#result.loaded)) end end" \
      -c "qa!" 2>&1) || true
  else
    output=$(cd "$TARGET" && "${NVIM_ARGS[@]}" \
      -c "lua local ok1, ext_config = pcall(require, '${EXT_CONFIG_MODULE}'); local ok2, ext_init = pcall(require, '${EXT_INIT_MODULE}'); if not (ok1 and ok2) then print('DEPLOY_ERROR require: ' .. tostring(ok1 and ext_init or ext_config)) else local manager = ext_init.create(ext_config.claude(${GLOBAL_DIR_ARG})); local bok, bsucc, berr = pcall(manager.load, 'core', {confirm = false, force = true, project_dir = '${TARGET}'}); if not bok then print('DEPLOY_ERROR bootstrap-call: ' .. tostring(bsucc)) elseif not bsucc then print('DEPLOY_ERROR bootstrap: ' .. tostring(berr)) else local rok, result = pcall(manager.resync_all, {project_dir = '${TARGET}'}); if not rok then print('DEPLOY_ERROR resync-call: ' .. tostring(result)) elseif #result.failed > 0 then local msgs = {}; for _, f in ipairs(result.failed) do table.insert(msgs, f.name .. ': ' .. tostring(f.error)) end; print('DEPLOY_ERROR resync-partial: ' .. table.concat(msgs, '; ')) else print('DEPLOY_COUNT=' .. tostring(#result.succeeded)) end end end" \
      -c "qa!" 2>&1) || true
  fi

  if echo "$output" | grep -q 'DEPLOY_ERROR'; then
    echo "ERROR: headless deploy failed." >&2
    echo "$output" | grep 'DEPLOY_ERROR' >&2
    _dh_result_and_exit not_landed 2
  fi

  local count
  count=$(echo "$output" | grep -o 'DEPLOY_COUNT=[0-9]*' | head -1 | cut -d= -f2) || true

  if [ -z "$count" ]; then
    echo "ERROR: headless deploy produced no result count; treating as failure." >&2
    echo "--- nvim output ---" >&2
    echo "$output" >&2
    _dh_result_and_exit not_landed 2
  fi

  if [ "$WIPE" = "true" ]; then
    echo "[deploy-headless] Wiped and regenerated $count extension(s) into $TARGET/.claude"
  else
    echo "[deploy-headless] Resynced $count extension(s) into $TARGET/.claude"

    # Post-regeneration orphan prune (default/resync mode only -- --wipe's own rm-rf-then-
    # regenerate sequence structurally cannot leave an orphan behind, since it starts every
    # active extension's copy from a clean tree). The copy engine (loader.copy_category) is
    # additive-only by design -- a file whose source-store owner was deleted, or whose owning
    # extension was unloaded, is never removed by an ordinary resync on its own. This reuses
    # manager.find_orphans unchanged (the SAME detection path verify-deploy.sh gate 13 and
    # test-deploy-orphans.sh already exercise): it already excludes every documented class
    # (runtime artifacts, merged/generated paths including settings.json/settings.local.json,
    # and every .syncprotect-listed path) before returning `orphans`, so this step adds no new
    # exclusion logic of its own -- it only acts on exactly what that function already classifies
    # as unowned.
    local prune_output prune_count
    prune_output=$(cd "$TARGET" && "${NVIM_ARGS[@]}" \
      -c "lua local ok1, ext_config = pcall(require, '${EXT_CONFIG_MODULE}'); local ok2, ext_init = pcall(require, '${EXT_INIT_MODULE}'); if not (ok1 and ok2) then print('PRUNE_ERROR require: ' .. tostring(ok1 and ext_init or ext_config)) else local manager = ext_init.create(ext_config.claude(${GLOBAL_DIR_ARG})); local fok, result = pcall(manager.find_orphans, '${TARGET}'); if not fok then print('PRUNE_ERROR find_orphans-call: ' .. tostring(result)) else local target_dir = '${TARGET}/.claude'; local removed = {}; for _, rel in ipairs(result.orphans) do local full = target_dir .. '/' .. rel; local ok3 = pcall(vim.fn.delete, full, 'rf'); if ok3 then table.insert(removed, rel) end end; print('PRUNE_REMOVED_COUNT=' .. tostring(#removed)); for _, rel in ipairs(removed) do print('PRUNE_REMOVED: ' .. rel) end end end" \
      -c "qa!" 2>&1) || true

    if echo "$prune_output" | grep -q 'PRUNE_ERROR'; then
      echo "WARNING: deploy-headless.sh: orphan prune step failed (non-fatal; the resync above already landed):" >&2
      echo "$prune_output" | grep 'PRUNE_ERROR' >&2
    else
      prune_count=$(echo "$prune_output" | grep -o 'PRUNE_REMOVED_COUNT=[0-9]*' | head -1 | cut -d= -f2) || true
      if [ -n "$prune_count" ] && [ "$prune_count" -gt 0 ]; then
        echo "[deploy-headless] Pruned $prune_count orphaned deployed file(s) no loaded extension owns:"
        echo "$prune_output" | grep '^PRUNE_REMOVED: ' | sed 's/^PRUNE_REMOVED: /[deploy-headless]   removed: /'
      fi
    fi
  fi

  # verify_rc now carries a fourth value, 4, for the --skip-verify path (landed_verify_skipped).
  # It is a LANDED outcome, like 0 and 3 -- the tree WAS modified in all three cases -- but is
  # neither 0 (would misrepresent "verified clean" to a human or a future caller that does
  # distinguish) nor 3 (means "verify ran and found something", false here: verify never ran). A
  # suppressed verify is not a passed verify. --skip-verify is for callers that take their own
  # independent, full-depth verify-deploy.sh findings snapshot around this call (see
  # context/patterns/regeneration-is-manual-only.md's `### deploy-headless.sh's Inline
  # Verification and Exit Code 3` subsection) and would otherwise pay this inline
  # `--skip-slow` pass as pure redundant cost.
  local verify_rc=0
  if [ "$SKIP_VERIFY" = "true" ]; then
    echo "[deploy-headless] Verification SUPPRESSED by --skip-verify (caller takes its own independent verification snapshot; this is NOT the same as a passed verify)."
    verify_rc=4
  else
    echo "[deploy-headless] Verifying deploy (fast gates; shell test suite deferred) ..."
    # Verify outcome is captured into a variable rather than exiting directly from each branch,
    # so the guarded post-deploy consumer report below (both branches: it must run after the
    # tree WAS modified, whether verification passed or reported findings) can run before the
    # script's single final exit. Each branch below still exits with EXACTLY the same code it
    # always did -- 0 or 3 -- this restructuring changes nothing about deploy-headless.sh's
    # documented exit-code contract (see the header's `# Exit codes:` block).
    # --override-batch-gate-deferral (gate-ceiling-fit Phase 5/8): this inline check is a
    # routine, fast (--skip-slow) per-deploy sanity pass, not a task's own duplicative full
    # battery -- without this flag, verify-deploy.sh's own entry guard would refuse this call
    # (exit 3, DEFERRED) whenever a batch-gate-pending marker happens to be pending, which this
    # deploy-headless.sh invocation would then collapse into "fails verification" below,
    # misreporting a deferral as a real drift finding. See
    # lib/deploy-baseline-lib.sh's deploy_findings_snapshot for the identical fix applied to
    # every OTHER infrastructure-level snapshot caller in this codebase.
    local -a VERIFY_ARGS=(--skip-slow --override-batch-gate-deferral)
    if [ -n "$MINIMAL_INIT_DIR" ]; then
      VERIFY_ARGS+=(--minimal-init "$MINIMAL_INIT_DIR")
    fi
    if bash "$TARGET/.claude/scripts/verify-deploy.sh" "${VERIFY_ARGS[@]}" "$TARGET"; then
      echo "[deploy-headless] Verification passed."
      verify_rc=0
    else
      echo "[deploy-headless] ERROR: the deploy itself landed, but the tree fails verification (fast gates)." >&2
      echo "[deploy-headless] Re-run the full gate set for detail: bash $TARGET/.claude/scripts/verify-deploy.sh" >&2
      verify_rc=3
    fi
  fi

  # --- Post-deploy stale-consumer report (TIER 3, additive output only) -----------------------
  # This block reports only and MUST NOT deploy into, write to, or otherwise mutate any named
  # consumer repo -- see context/patterns/regeneration-is-manual-only.md's pull-only design,
  # which this call preserves intact (every consumer interaction below is a read of that
  # consumer's OWN .claude-extensions.json via check-consumer-freshness.sh). Opt-in and fully
  # guarded: only runs when --consumer-report was passed AND the deployed checker exists (a tree
  # too stale to carry it yet is a silent no-op, matching check-deploy-freshness.sh's own guard
  # convention), and its own exit code can never propagate into this script's exit code --
  # `|| true` below. Default OFF: absent --consumer-report, this entire block -- the ~50-repo
  # walk, its wall-clock cost, and the CONSUMERS_STALE= line -- is skipped outright; it was pure
  # cost on the blocking `/orchestrate` inter-cycle redeploy checkpoint path, which reads only
  # this script's exit code and RESULT= marker, never CONSUMERS_STALE=.
  #
  # CONFIRMED AT RUNTIME (not merely by static reading) that this block can never influence
  # $verify_rc or this script's exit code: $verify_rc is set above, BEFORE this block runs, and
  # is never reassigned below; consumer_report's own exit code is unconditionally absorbed by
  # `|| true`. A scratch-target run against this repo's own real (populated, several genuinely
  # STALE) consumer registry -- traced with `bash -x` -- showed `verify_rc` unchanged by this
  # block and the final `exit "$verify_rc"` firing with the value set above. Consumer staleness
  # is report-only and can NEVER change this script's exit code; CONSUMERS_STALE= below is the
  # machine-readable form of that same report, never a second vote on the exit code.
  local consumer_checker="$TARGET/.claude/scripts/check-consumer-freshness.sh"
  # Own-directory resolution, added for the sole purpose of locating the sibling redeploy-remedy
  # helper -- NOT a repo-root computation (this file has none; per
  # context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy Emission Sites"
  # subsection, Decision 1(d), it MUST NOT gain a "${_DH_SCRIPT_DIR}/../.." expression, which
  # would newly incur the Root-Resolution Guard obligation for no benefit this script needs).
  # Scoped locally inside main() per this file's own "entire body defined before any of it runs"
  # safety structure -- a plain data assignment, not a top-level statement moved back out.
  local _DH_SCRIPT_DIR
  _DH_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  local _RR_LIB="${_DH_SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
  # shellcheck source=lib/redeploy-remedy-lib.sh
  [ -f "$_RR_LIB" ] && . "$_RR_LIB"
  declare -F redeploy_remedy_fragment >/dev/null 2>&1 || redeploy_remedy_fragment() { printf '%s' ""; }
  if [ "$CONSUMER_REPORT" = "true" ] && [ -f "$consumer_checker" ]; then
    local consumer_report
    consumer_report="$(bash "$consumer_checker" --stale-only 2>&1)" || true
    local consumer_stale_count=0
    if [ -n "$consumer_report" ]; then
      consumer_stale_count=$(printf '%s\n' "$consumer_report" | grep -c .)
      echo ""
      echo "[deploy-headless] Known consumer repos now stale relative to the source store:"
      echo "$consumer_report"
      echo "[deploy-headless] Remedy: run 'bash .claude/scripts/deploy-headless.sh' IN EACH stale repo (this script never redeploys into a consumer). $(redeploy_remedy_fragment)"
    fi
    echo "[deploy-headless] CONSUMERS_STALE=${consumer_stale_count}"
  fi

  if [ "$verify_rc" -eq 0 ]; then
    _dh_result_and_exit landed_verify_clean 0
  elif [ "$verify_rc" -eq 4 ]; then
    _dh_result_and_exit landed_verify_skipped 4
  else
    _dh_result_and_exit landed_verify_red 3
  fi
}

main "$@"
