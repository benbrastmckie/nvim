#!/usr/bin/env bash
# git-commit-phase.sh - Mechanized phase-commit wrapper: derives the stage list from a phase's
# own progress-file `files_touched` arrays instead of asking agent prose to hand-type it, commits
# unpiped through git-commit-scoped.sh, and verifies after the commit that every derived path is
# actually clean against HEAD.
#
# THE INCIDENT THIS CLOSES
# -------------------------
# A phase commit's `stage_paths` array was hand-typed by an agent rather than derived. Of ten
# regenerated Typst fragments, nine were named and one (zigzag.typ) was not. git-commit-scoped.sh
# committed exactly what it was given and exited 0 -- it behaved correctly throughout; the
# omission was entirely upstream, in how the caller built its own array. A stale copy of the
# missing file sat at HEAD until a manual follow-up commit caught it later.
#
# The data needed to catch the omission was already present in three places the caller itself had
# produced before the commit ran: the file was regenerated on disk, it was recorded in the
# caller's own progress-file `files_touched` array, and it was showing as modified in a `git
# status` check run immediately beforehand. Only the stage-list construction step lost it. This
# script removes that construction step from agent prose entirely -- the list is derived by this
# script from the progress file every caller already maintains, not retyped by hand at commit
# time.
#
# PRECEDENT FOR MECHANIZING OVER INSTRUCTING
# -------------------------------------------
# A prose heartbeat instruction once documented a few lines below an agent's own
# `update-phase-status.sh` call fired 0 times across 8 real phase transitions in one measured
# run. Moving the identical step INSIDE update-phase-status.sh itself -- the one script every
# caller must already invoke to move a phase heading -- made it fire 16/16 in the same class of
# run. This script applies the same move: a derivation and a completeness check that used to be
# prose instructions (hand-type the list; remember to check it afterwards) are instead mechanized
# inside the one script every phase-commit call site must already invoke.
#
# ARGUMENT INTERFACE
# -------------------
# Usage:
#   git-commit-phase.sh --task N --project SLUG --phase P --message MSG --session SID \
#       [--objective ID] [--plan-path PATH] [--dispatch-seq N]
#
#   --task N        Task number (unpadded). Required. Forwarded to git-commit-scoped.sh's own
#                   --task flag (V5 contended-path lease) and used to resolve the task directory
#                   and the state.json entry for the Containment Self-Check below.
#   --project SLUG  The task's project-name slug, exactly as it appears in
#                   specs/{NNN}_{SLUG}/. Required.
#   --phase P       Phase number (unpadded). Required. Selects
#                   specs/{NNN}_{SLUG}/progress/phase-{P}-progress.json as the derivation source.
#   --message MSG   Commit message body, forwarded verbatim to git-commit-scoped.sh. Required.
#   --session SID   Session id, forwarded verbatim to git-commit-scoped.sh. Required.
#   --objective ID  Optional. Narrows derivation to one objective's own `files_touched` array --
#                   the per-objective green-substep call site's shape. When absent, derivation
#                   unions every objective's `files_touched` array in the phase -- the per-phase
#                   closing-commit call site's shape.
#   --plan-path PATH
#                   Optional. The plan file path, staged alongside the task directory exactly as
#                   the `implement` scope in context/standards/git-staging-scope.md already
#                   specifies. Also the secondary signal for the Plan Linkage Self-Check below,
#                   when supplied.
#   --dispatch-seq N
#                   Optional. This committing dispatch's own `dispatch_seq`, used by the Plan
#                   Linkage Self-Check below to locate `{task_dir}/.dispatch/<N>.md` and read its
#                   own `dispatch_start_ts`. Absent means the primary signal is skipped entirely
#                   (fail-open) -- the pre-change behaviour exactly.
#
# DERIVATION
# ----------
# The fixed scope is always staged first, unconditionally: `specs/{NNN}_{SLUG}/`,
# `specs/TODO.md`, `specs/state.json`, and --plan-path if given. These four stay structurally
# outside the Containment Self-Check below, exactly as context/standards/git-staging-scope.md's
# Phase-Commit Containment Self-Check prose already specifies.
#
# The task-directory entry of that seed is then CONDITIONALLY NARROWED: both of
# git-snapshot.sh's own --no-revert recovery-artifact classes (a working-progress-{ts}.patch
# file and an untracked-backup-{ts}/ tree, which can itself hold a path belonging to an
# unrelated task) are subtracted via an explicit `:(exclude)` pathspec entry whenever a
# concrete on-disk hit for either glob is NOT already covered by `.gitignore`
# (`git check-ignore -q`) -- mirroring the identical conditional-injection idiom in
# git-commit-scoped.sh's own candidate_excludes splice rather than reinventing it. This keeps
# the fixed scope's own bare directory pathspec from silently sweeping either artifact into a
# phase commit the moment one happens to be sitting in the task directory.
#
# The `files_touched` set is then derived from the progress file with jq, deduplicated, and
# appended. Each surviving path is also the exact set the post-commit completeness check verifies
# against HEAD below -- derivation and verification share one source of truth.
#
# PHASE-COMMIT CONTAINMENT SELF-CHECK (ported from agent prose)
# ---------------------------------------------------------------
# This is a mechanical port of the Phase-Commit Containment Self-Check documented in
# agents/general-implementation-agent.md, preserved here verbatim rather than reinvented: read
# the task's declared `file_scope` from specs/state.json; carve out the four fixed paths above
# (never tested); for every remaining derived `files_touched` path, apply the Containment
# predicate (exact match to a file_scope entry, or either path a directory/glob ancestor of the
# other); drop an uncontained entry from the commit with a loud warning and a non-fatal
# `issue-record.sh --class "scope excursion"` call; and fail OPEN (proceed as if the check were
# absent) on any missing, empty, unreadable, or malformed `file_scope`, or any internal error.
# Never refuse the whole commit over this -- drop-and-warn only, the same "under-stage, never
# over-stage" fail-safe direction git-staging-scope.md already settles.
#
# A dropped path is additionally proposed back into the task's own declared `file_scope`: it is
# deposited into this task's `.return-meta.json` `proposed_file_scope` array (skip-if-absent,
# never create) so the next implement-postflight merge widens the declaration to match reality.
# This deposit is strictly additive to, and never a substitute for, the warn() and
# issue-record.sh calls immediately above it -- the warning and the issue row still fire on
# every drop, unconditionally. The deposit fails open exactly as this check itself does: every
# failure mode warns non-fatally and never touches the commit's exit code. See
# context/formats/return-metadata-file.md's `proposed_file_scope` field specification for the
# full producer/consumer contract on the implement path.
#
# PLAN LINKAGE SELF-CHECK (structurally mirrors the Containment Self-Check above)
# -----------------------------------------------------------------------------
# THE GAP THIS CLOSES: a plan revision can rewrite the plan a dispatch is reading WHILE that
# dispatch keeps working, because a `plan-revision` aux row and the same task's `implement` row
# are deliberately not mutually exclusive (see context/patterns/plan-revision-notification.md).
# The reviser's own sentinel is write-after-the-fact and the per-sub-step pre-write re-read is
# prose -- neither reaches a dispatch that began before the first revision and never re-reads
# mid-run. This check is the mechanized backstop: every phase and sub-step commit this script
# lands is the one place that work would otherwise go unchecked, so the check runs here rather
# than only at postflight (which runs once, long after every sub-step already landed in git).
#
# PRIMARY SIGNAL (sentinel freshness): read `{task_dir}/.dispatch/<dispatch_seq>.md` (the
# `--dispatch-seq` value) and extract its own `## Identity` block's `dispatch_start_ts`; read
# `{task_dir}/.plan-revised.json` (the sentinel `plan-revision-notification.md` already defines)
# and extract its `revised_at`. The check fires when `revised_at >= dispatch_start_ts` -- the
# identical freshness rule that pattern doc already specifies for the prose reader obligation,
# mechanized here rather than reinvented.
#
# SECONDARY SIGNAL (plan-path identity, only when `--plan-path` was supplied): compare it
# against `specs/state.json`'s current `type: "plan"` artifact path for this task. A mismatch
# fires the same outcome. This signal is demoted to secondary (never the primary key) because it
# was measured, at this check's own design time, to be unreliable on the one path that matters
# most: the aux-row `plan-revision` prompt supplies no `artifact_number`, so a revision on that
# path is not guaranteed to change the plan path at all, and `--plan-path` itself is passed at
# only one of this script's three real call sites. A caller that omits `--plan-path` simply
# skips this signal silently; the primary signal is unaffected either way.
#
# FAIL-OPEN: both signals fail open on every one of -- the relevant flag absent, the dispatch
# file absent or unparseable, the sentinel absent or malformed, either timestamp non-numeric, a
# missing/malformed/absent-plan-artifact state.json, or any internal error. Fail-open means
# proceed exactly as if the check were not present -- never warn and never refuse on an absent
# sentinel, since that is the overwhelmingly common normal case. This is the identical,
# already-accepted fail-open posture the Containment Self-Check above carries, not a new policy.
#
# ON A FIRE: `warn()` names the sentinel's own `revised_at`, `plan_path`, and `summary` fields
# (or the disagreeing state-linked plan path, for the secondary signal) and this dispatch's own
# `dispatch_start_ts`; a non-fatal `issue-record.sh --kind issue --class "stale plan"` row is
# recorded (the same direct-call shape the Repository Classification block below already uses
# for its own single-fire notices, not the batched Containment-Self-Check emitter, since this
# check fires at most once per signal per commit rather than once per dropped path); and the
# commit proceeds to completion completely unchanged -- this check never refuses a commit, for
# the identical reason the Containment Self-Check never does (Decision 3: the work is green by
# construction, and `git-workflow.md` bars a HEAD-moving reset or bare `--amend` while another
# writer may be live, so there is no safe way to retract it even if refusal were desired).
#
# EXIT STATUS 7: returned when either signal fired AND the underlying commit attempt did not
# genuinely fail (`commit_exit` from git-commit-scoped.sh is not its own documented genuine
# commit failure code, 10) AND this script's own post-commit completeness check (exit 6) did not
# also fire. Never masks a real failure: the completeness-check's own 6 and git-commit-scoped.sh's
# genuine-failure 10 both take precedence over 7. See "EXIT-CODE MAPPING" below.
#
# ACCEPTED LIMITATION: identical in kind to the Containment Self-Check's own -- a dispatch that
# never passes `--dispatch-seq` (or whose dispatch file/sentinel is missing or malformed) gets no
# coverage from the primary signal at all, silently. This is deliberate: an absent sentinel is
# the normal case for the overwhelming majority of commits, and refusing or warning on absence
# would be loud noise with no signal behind it. The per-sub-step pre-write re-read obligation
# remains the correctness guarantee for the race window before any sentinel could exist; this
# mechanized check is the awareness/latency layer on top of it, not a replacement -- see
# `plan-revision-notification.md`'s "Which remedy carries which guarantee" section.
#
# DEPLOYED-TREE REFUSAL
# ----------------------
# A deployed-tree path (`.claude`, `.claude/`, or anything prefixed `.claude/`) is never a
# legitimate `file_scope` member: `.claude/` is a gitignored, disposable deploy artifact
# regenerated from the source store (rules/source-store-deploy-boundary.md), so a declared claim
# on it is silently wiped by the next regeneration regardless of what `file_scope` says. This is
# enforced at the two points such a path can reach this script, both a pure structural prefix
# test on the string -- never a filesystem/existence check:
#   1. `propose_file_scope_addition()` refuses to deposit such a path at all, so a drop caused BY
#      the refusal below can never re-seed `state.json`'s `file_scope` through the implement
#      postflight's `--file-scope-add` union-merge. The warn()/issue-record.sh calls at the drop
#      call site fire unconditionally regardless of this refusal -- it changes only what, if
#      anything, gets deposited.
#   2. The Containment Self-Check's own `file_scope_arr`, once populated from `state.json` and
#      BEFORE the own-task-directory, engine-written-state, and derived-output-prefix splices
#      immediately below it, has every deployed-tree entry stripped, each with its own `warn()`.
#      This is the predicate's input -- `file_scope_arr` is NEVER widened by `proposed_file_scope`
#      (see the "Within-dispatch proposed_file_scope lookup" comment at the strip's call site for
#      why a true union was rejected), so a deployed-tree path can reach `file_scope_arr` only
#      through `state.json`'s own declared `file_scope`, exactly where this strip removes it.
#      Non-emptiness is re-tested immediately after the strip: if nothing survives, the existing
#      fail-open path (skip the whole check) fires exactly as it does for a missing/empty
#      `file_scope` today -- this is
#      why none of the three splices is relocated out of the non-empty guard.
# Refusing a deployed-tree path never changes the drop-and-warn guard's behavior for a genuine
# out-of-territory SOURCE path, and never touches the fail-open posture for an absent, empty,
# unreadable, or malformed `file_scope` -- both stay exactly as documented above.
#
# WITHIN-DISPATCH proposed_file_scope LOOKUP (PART B)
# -----------------------------------------------------
# A path dropped by this check gets `warn()`ed, `issue-record.sh`-ed, and deposited into
# `proposed_file_scope` EVERY time it recurs in a later phase's own commit within the same
# dispatch -- this is deliberately UNCHANGED, not suppressed. A design that instead admitted a
# `proposed_file_scope` entry into `file_scope_arr`/`is_contained()` (making this script stop
# dropping it) was built and then rejected: git-commit-scoped.sh carries its OWN, separate V10
# containment guard (Site 3 of the three documented sites) that re-reads the UNWIDENED
# `file_scope` straight from `specs/state.json` with no override once `--task` is passed
# (always is, here), so admitting the path here would not make it actually land -- it would
# instead make THIS script falsely report success (or trip its own post-commit completeness
# check) for a path that Site 3 silently vetoes regardless, which is strictly worse than today's
# honest, visible, repeatable drop. The only safe, in-scope improvement implemented: the warn()
# text is annotated (via `already_proposed()`, a read-only exact-string lookup against this
# task's own `proposed_file_scope`) to say a recurring drop is already known and should be
# landed with a scoped follow-up commit, rather than silently reading as a brand-new incident
# each time. See this task's own implementation summary for the Site-3 residual this leaves for
# a future task, and the regression this averts (test-git-commit-phase.sh's own idempotence
# fixture, which depends on `issue-record.sh`'s append-only log growing on every repeat drop to
# keep producing a committable diff at all -- an admit-on-union design starves that diff and
# either falsely succeeds or hard-fails depending on exactly how it is built).
#
# POST-COMMIT COMPLETENESS CHECK
# -------------------------------
# After git-commit-scoped.sh returns, every surviving (derived, not containment-dropped)
# `files_touched` path is checked with `git status --porcelain -- <path>`. Any non-empty result
# means that path is not clean against HEAD after the commit -- the exact silent-drop shape this
# script exists to catch, whatever the underlying mechanism (an unmatched pathspec, a dropped
# `git add`, or anything else that leaves a named path un-landed while the script itself exits
# without complaint). Every dirty path is named on stderr; nothing here attempts to guess why a
# path is dirty or to retry the commit.
#
# FAIL-OPEN PATH
# --------------
# A missing progress file, a progress file that is not valid JSON, or a derived `files_touched`
# set that is empty (nothing to check) each produce a loud stderr warning, fall back to
# committing the fixed scope alone, and skip the completeness check entirely -- there is nothing
# to verify a derivation that never ran. The commit itself is never blocked by a missing or
# malformed optional input; see context/standards/git-staging-scope.md's settled fail-safe
# direction.
#
# SECOND-REPOSITORY COMMIT (design option (b): the sanctioned route for a SOURCE_STORE path)
# ----------------------------------------------------------------------------------------------
# Runs immediately AFTER this script's own `git-commit-scoped.sh` invocation returns, once per
# `source_store_commits` entry the Repository Classification step above recorded. Invokes
# `commit-source-store-path.sh <source_toplevel> <rel_path> <message> <session_id>`, captures its
# exit code and output, and FAILS OPEN UNCONDITIONALLY: the result never propagates into this
# script's own exit code (0-6, documented below), never retries, and never widens into a second
# attempt with a different pathspec. Three outcomes, each reported and each recorded
# (`issue-record.sh`, win or loss alike) -- the Phase 3 drop warning's own repository-naming
# notice is made unconditional and outcome-aware by these three branches:
#   exit 0  -- committed. Named with the resulting revision (`kind: win`, severity `none`).
#   exit 1  -- nothing to commit there (the path may already be landed). Named, not recorded as
#              an issue (a benign, unremarkable outcome).
#   other   -- the second-repository commit did NOT happen. Named with the reason
#              `commit-source-store-path.sh` itself already printed, plus the exact manual
#              recovery command, and recorded (`kind: issue`, severity `minor`) for visibility.
# `commit-source-store-path.sh`'s own exit-code vocabulary (0/1/2-9) is DISTINCT from, and never
# collides with, this script's own (0-6) -- the two are never compared or forwarded to each
# other, only inspected by this wiring's own three-way case split above.
# When `commit-source-store-path.sh` is missing or not executable beside this script, none of the
# three branches runs; each `source_store_commits` entry is instead named on one SKIPPED line
# carrying the same manual recovery command, so the path is never left uncommitted silently.
#
# NON-BLOCKING DERIVED-ARTIFACT STALENESS BACKSTOP
# --------------------------------------------------
# Runs once, immediately AFTER the second-repository commit block above and BEFORE the
# post-commit completeness check below, so it reaches every path that gets as far as a commit
# attempt -- including the one that exits 6. Calls the SAME repo-declared, build-free staleness
# probe `scripts/lib/derived-artifact-probe-lib.sh`'s `derived_probe_run_all` already backs for
# its two existing consumers (`orchestrate-cycle-postflight.sh`, `command-gate-out.sh`), reused
# here rather than re-implemented, under the SAME fail-open contract: a repository declaring no
# `derived_artifact_probes` key executes zero probes and this block is a strict no-op, and every
# declared `check_command` is build-free by the repo's own declaration. On a non-zero result, one
# named `warn()` line is emitted pointing at the library's own `DERIVED-STALENESS:` line(s) just
# printed above it and stating the remedy (re-run that surface's own regeneration entry point and
# land it with a scoped follow-up commit), and a non-fatal `issue-record.sh` row is written under
# a `derived-surface staleness` class, outside the seed enum exactly as this script's own
# pre-existing `scope excursion` and `source store excursion` classes already are (see
# `context/formats/issue-log.md`'s extensibility rule). This is DETECTION ONLY: the probe's
# result is captured and never propagated into this script's own exit code (0-6, documented
# below) -- never a refusal, never a build.
#
# UNNAMED-TERRITORY ADVISORY SWEEP
# ---------------------------------
# Runs immediately AFTER the derived-artifact staleness backstop above and BEFORE the post-commit
# completeness check below, so it reaches every path that gets as far as a commit attempt --
# including the one that exits 6. Where the completeness check asks "is every path we NAMED now
# clean?", this sweep asks the converse: "is any path in the task's declared territory dirty that
# we never named AT ALL?" The two are complementary and neither subsumes the other; a path absent
# from `files_touched` is structurally invisible to the completeness check, because that check
# iterates `files_touched` itself.
#
# Scope is the task's DECLARED `file_scope`, re-read straight from specs/state.json rather than
# reusing `file_scope_arr` -- that array exists only inside the Containment Self-Check's own
# conditional and is deliberately widened there with the four unconditionally-staged fixed paths,
# which must not be swept. `specs/**` and `.claude/**` members are skipped for the same reason.
# Fails open and silent on any missing, empty, unreadable or malformed `file_scope`.
#
# DETECTION ONLY, in the same sense the derived-artifact backstop above is: on a hit it emits one
# named warn() line naming every offending path and writes a non-fatal `issue-record.sh` row under
# the script's existing `staging gap` class. It NEVER changes this script's exit code (0-10), never
# widens `stage_paths`, never retries the commit, and never stages anything -- a silently-short
# stage list is reported to its caller, not repaired behind the caller's back, because the correct
# repair is for the dispatch to record the path in `files_touched` and land a scoped follow-up
# commit. Widening the stage list here would over-stage exactly the way
# context/standards/git-staging-scope.md's fail-safe direction forbids.
#
# EXIT-CODE MAPPING
# ------------------
#   0-5  Passed through verbatim from git-commit-scoped.sh's own exit-code contract (see that
#        script's header) whenever the completeness check did not fail -- including the
#        fail-open path, which always exits with the inner code.
#   6    The completeness check failed: one or more derived `files_touched` paths are not clean
#        against HEAD after the commit. This is reserved and never collides with
#        git-commit-scoped.sh's own 0-5 vocabulary (8, 9, and 10 also never collide with it --
#        see the PASSTHROUGH notes below). Note explicitly: "nothing to commit" (inner code 1)
#        together with one or more dirty `files_touched` paths IS the silent-drop shape this
#        script exists to catch, and correctly yields 6 rather than 1 -- a caller that reads an
#        inner "nothing to commit" as benign would otherwise miss exactly the incident this
#        script closes.
#   2    Usage/argument error, before any commit is attempted.
#   7    The Plan Linkage Self-Check fired (either signal) AND the commit itself did not
#        genuinely fail (`commit_exit` is not git-commit-scoped.sh's own 10) AND this script's
#        own completeness check (6, above) did not also fire. Non-blocking, in the same sense 4
#        already is: the commit has already landed by the time 7 is returned; the caller's own
#        obligation is to re-brief from the now-linked plan before taking another sub-step, not
#        to retract anything. Allocated as the next free status in this script's own 0-6 range at
#        the time this code was added (re-grepped and confirmed unused by every `case "$rc"` call
#        site before allocation) -- see the PRE-EXISTING, UNFIXED AMBIGUITY note below for the
#        one collision this allocation knowingly joins rather than resolves.
#
# 8/9 PASSTHROUGH (git-commit-scoped.sh's V13 gate): inner codes 8 (all-ignored, nothing
# committed) and 9 (partial-ignore, commit landed alongside a dropped gitignored path) are ALSO
# passed through verbatim by the same "0-5 ... whenever the completeness check did not fail"
# rule above -- they are not a separate case. They do NOT collide with this script's own
# locally-reserved 6, because 8 and 9 land outside the 0-6 range this script reserves for its own
# completeness-check failure.
#
# 10 PASSTHROUGH (git-commit-scoped.sh's genuine-commit-failure code): inner code 10 (a refused
# or failed commit attempt; no commit created) is ALSO passed through verbatim by the same rule
# above, for the identical reason 8/9 are: it lands outside the 0-6 range this script reserves
# for its own completeness-check failure, so it does not collide with this script's locally
# reserved 6 either.
#
# PRE-EXISTING, UNFIXED AMBIGUITY (recorded, not fixed, out of scope here): inner codes 6
# (git-commit-scoped.sh's own V9 out-of-repository-drop-alongside-a-landed-commit code) and 7
# (that script's V10 out-of-file_scope-drop-alongside-a-landed-commit code) DO collide with this
# script's own locally-reserved 6 above -- a caller reading this script's bare exit code cannot
# tell "git-commit-scoped.sh reported its own inner 6 or 7" apart from "this script's own
# completeness check failed" without re-deriving which case actually applied. This is a
# pre-existing hazard a reader of this header should know about; fixing it would widen this
# change's surface into territory a separate, concurrently-scoped working-tree-residue
# disposition policy effort also edits, so it is named here rather than fixed. The Plan Linkage
# Self-Check's new local 7 (above) knowingly JOINS this same ambiguity class rather than
# resolving it: git-commit-scoped.sh's own inner 7 (V10) can reach this script's final `exit
# "$commit_exit"` line completely unmodified whenever neither override below fires, so a bare
# exit code of 7 from this script cannot, by itself, distinguish "the Plan Linkage Self-Check
# fired" from "git-commit-scoped.sh's own V10 passed through." This was weighed against inventing
# a disjoint, never-colliding code instead, and accepted as-is: the Phase 1 Scope Hypothesis
# required re-grepping only THIS script's own exit sites and the three real call sites' `case
# "$rc"` arms (0-6 observed, 7 unused by any of them) before allocating 7, and by that measured
# bar 7 was genuinely free -- the inner-passthrough collision is the identical, already-accepted
# shape the 6/6 and 7/6 collisions above already carry, not a new kind of hazard.
#
# Recovery from exit 6 is a follow-up commit of the named paths, never a widened pathspec --
# matching the Containment Self-Check's own existing recovery guidance.
#
# REPOSITORY CLASSIFICATION (ported from a different-repository-containment remedy)
# -------------------------------------------------------------------------------------
# A `files_touched` path can be a path this repository cannot hold AT ALL -- either it belongs
# to a DIFFERENT repository entirely (a genuine out-of-repository path, no extension's source
# store claims it), or it belongs to an EXTENSION'S SOURCE STORE, resolved via
# `.claude-extensions.json`'s per-extension `source_dir`, whose enclosing git toplevel differs
# from this repository's own root. Before this classification existed, both shapes reached the
# ordinary Containment Self-Check below and were reported with the SAME "not contained in this
# task's declared file_scope" wording a genuinely in-repository undeclared path gets -- the two
# causes were indistinguishable from the warning text alone.
#
# This classification runs BEFORE the Containment Self-Check below -- the same placement rule
# git-commit-scoped.sh's own V9 out-of-repository guard already documents for itself: an
# out-of-repository (or source-store) path must never be able to reach the scope test, because
# the scope test can only ever answer "declared or not", never "which repository". It sources
# `scripts/lib/source-store-path-lib.sh` with the same guarded, fail-soft `source … 2>/dev/null`
# posture the engine-written-state library below already uses -- an unavailable library skips
# this classification entirely and leaves the Containment Self-Check exactly as it was before
# this classification existed (today's behavior, byte for byte).
#
# Each classified entry is removed from `files_touched` -- and therefore from `stage_paths`, the
# post-commit completeness check, and the Containment Self-Check's own scope test, all of which
# consume `files_touched` downstream of this classification -- and reported with wording
# TEXTUALLY DISTINCT from the Containment Self-Check's own "not contained in this task's declared
# file_scope" message:
#   SOURCE_STORE: names the resolved extension, the source repository's toplevel, and the path's
#     location inside it. Recorded under `issue-record.sh --class "source store excursion"` (a
#     class distinct from the Containment Self-Check's own "scope excursion"), with its own
#     `--what-happened` wording so the two causes are separable in the issue log. A fail-open
#     attempt to commit this path in its OWN repository runs immediately after this script's own
#     commit returns, via `commit-source-store-path.sh` -- see the "SECOND-REPOSITORY COMMIT"
#     subsection below for the wiring's own exit-handling contract.
#   OUT_OF_REPO (no extension claims it): names the resolved parent directory and states plainly
#     that the path lies outside this repository. Recorded under the SAME "source store
#     excursion" class (both shapes share "this repository cannot hold it at all", distinct from
#     an ordinary declared-scope miss).
# Neither verdict's path is ever deposited into `proposed_file_scope`: re-seeding
# `specs/state.json`'s `file_scope` with a path this repository can never hold would guarantee an
# identical drop on every future phase. `propose_file_scope_addition()` itself additionally
# refuses such a path defensively (mirroring its existing deployed-tree refusal), in case a
# future call site ever reaches it for one.
#
# An `IN_REPO` verdict changes nothing: the path proceeds into the existing Containment
# Self-Check exactly as before this classification existed, including its existing "scope
# excursion" message, class, `--what-happened` string, and deposit for a genuinely undeclared
# in-repository path (acceptance-criterion-3 pin). In THIS repository, where the source store
# sits inside this repository's own root, every `agent-system/**` path classifies `IN_REPO`, so
# this classification is provably inert here.
#
# UNCOMMITTABLE-PATH CLASSIFICATION
# ----------------------------------
# A `files_touched` path can be genuinely IN this repository, truthfully touched (a gate
# rewrites it on every run), and STILL something that must never be staged: a run-output
# artifact whose content is a measurement of the run that produced it, never itself consumed as
# input by anything downstream. This is a DIFFERENT shape from a regenerated, checked-in derived
# surface declared via `derived_artifact_probes.derived_output_dirs` (that shape is content a
# gate consumes and must be kept fresh by staging it whenever it is stale -- see the
# `stage_regenerated_derived_files_in_phase_commits` ruling, NOT reversed here): a repository
# declaring a path under BOTH keys has said "probe it for staleness, never stage it", and this
# classification's drop wins.
#
# Declared via `.claude-extensions.json`'s `uncommittable_paths` sibling key (see
# `scripts/lib/uncommittable-path-lib.sh`'s own header for the full entry schema and fail-open
# posture) and read through that library's `uncommittable_match` function, sourced with the same
# guarded, fail-soft `source … 2>/dev/null` posture the other classification libraries above
# use -- an unavailable library skips this classification entirely and leaves `files_touched`
# exactly as it was before this classification existed (today's behavior, byte for byte).
#
# PLACEMENT: runs immediately after the Repository Classification block above and BEFORE the
# Containment Self-Check below -- in particular, before that check's own derived-output-prefix
# widening is ever consulted for a classified path -- so the drop always wins over that widening
# for a path declared under both keys. The classification cannot run any later than this: once a
# path reaches the Containment Self-Check, it may be ADMITTED by the widening, and an admitted
# path is staged.
#
# Each classified entry is removed from `files_touched` -- and therefore from `stage_paths`, the
# post-commit completeness check, and the Containment Self-Check's own scope test, all of which
# consume `files_touched` downstream of this classification -- and reported with wording
# TEXTUALLY DISTINCT from both the Repository Classification block's "source store excursion"
# message and the Containment Self-Check's own "not contained in this task's declared
# file_scope" message: it names the path, the declaring `component`, the declared `reason`, and
# states plainly that the path is generator-owned run output the repository has declared never
# to stage. Recorded under `issue-record.sh --class "uncommittable path"` (a class distinct from
# both "scope excursion" and "source store excursion"), severity `minor`, under the same
# `|| warn "issue-record.sh call failed (non-fatal)"` idiom the neighbouring drops use.
#
# NEVER DEPOSITED into `proposed_file_scope`, not merely by omission: this classification sits
# in the pre-Containment region whose dropped paths never reach `propose_file_scope_addition()`
# in the first place, and that function additionally carries its own third explicit refusal arm
# (mirroring its existing deployed-tree and repository-classification refusals) in case a future
# call site ever reaches it for a declared-uncommittable path. Re-seeding `specs/state.json`'s
# `file_scope` with a path that must never be staged would guarantee an identical drop on every
# future phase -- the opposite of the ordinary scope-excursion remedy, where the deposit widens
# the declaration to match reality.
#
# FAIL-SOFT LIMITATION (identical in kind to the Repository Classification block's own): a
# repository with no `uncommittable_paths` declaration, or whose `.claude-extensions.json`/`jq`
# is unavailable, gets no coverage from this classification at all, silently -- this is the
# correct default, since an absent declaration is the overwhelming common case and this
# classification must never refuse or warn over an absence that was never promised.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

# Repository classification library (see "REPOSITORY CLASSIFICATION" header subsection above).
# Sourced early, fail-soft, so it is available to both propose_file_scope_addition()'s defensive
# refusal and the classification block further down -- an unavailable library leaves every
# consumer of source_store_classify/source_store_unexpanded_variable behaving exactly as it did
# before this library existed (both consumers guard with `declare -F` before calling either
# function).
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/source-store-path-lib.sh" 2>/dev/null || true

# Batched scope-excursion record library (see scripts/lib/scope-excursion-record-lib.sh): one
# non-fatal issue-record.sh call per drop event, carrying every dropped path through
# --tags-json, rather than one call per dropped path. Sourced early, fail-soft, matching
# source-store-path-lib.sh's own posture immediately above -- an unavailable library leaves the
# Containment Self-Check below guarding on `declare -F scope_excursion_record_emit` before
# calling it.
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/scope-excursion-record-lib.sh" 2>/dev/null || true

# Declared-uncommittable-path library (see "UNCOMMITTABLE-PATH CLASSIFICATION" header subsection
# below). Sourced early, fail-soft, so it is available to both propose_file_scope_addition()'s
# defensive refusal arm and the classification block further down -- an unavailable library
# leaves every consumer of uncommittable_match behaving exactly as it did before this library
# existed (both consumers guard with `declare -F uncommittable_match` before calling it).
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/uncommittable-path-lib.sh" 2>/dev/null || true

usage() {
  echo "Usage: $0 --task N --project SLUG --phase P --message MSG --session SID [--objective ID] [--plan-path PATH] [--dispatch-seq N]" >&2
  exit 2
}

task_number=""
project_name=""
phase_number=""
message=""
session_id=""
objective_id=""
plan_path=""
dispatch_seq=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --task)
      [ "$#" -ge 2 ] || usage
      task_number="$2"
      shift 2
      ;;
    --project)
      [ "$#" -ge 2 ] || usage
      project_name="$2"
      shift 2
      ;;
    --phase)
      [ "$#" -ge 2 ] || usage
      phase_number="$2"
      shift 2
      ;;
    --message)
      [ "$#" -ge 2 ] || usage
      message="$2"
      shift 2
      ;;
    --session)
      [ "$#" -ge 2 ] || usage
      session_id="$2"
      shift 2
      ;;
    --objective)
      [ "$#" -ge 2 ] || usage
      objective_id="$2"
      shift 2
      ;;
    --plan-path)
      [ "$#" -ge 2 ] || usage
      plan_path="$2"
      shift 2
      ;;
    --dispatch-seq)
      [ "$#" -ge 2 ] || usage
      dispatch_seq="$2"
      shift 2
      ;;
    *)
      usage
      ;;
  esac
done

[ -n "$task_number" ] || usage
[ -n "$project_name" ] || usage
[ -n "$phase_number" ] || usage
[ -n "$message" ] || usage
[ -n "$session_id" ] || usage

cd "$PROJECT_ROOT" || exit 2

warn() {
  echo "WARNING: git-commit-phase.sh: $1" >&2
}

# propose_file_scope_addition <path> -- deposits a containment-dropped path into the task's own
# .return-meta.json `proposed_file_scope` array at drop time, additively and idempotently, under
# flock. This is the implement-path producer side of the proposed_file_scope channel documented
# in context/formats/return-metadata-file.md -- additive to, and never a substitute for, the
# warn()/issue-record.sh calls at the call site below. Skip-if-absent, never create: a task
# directory with no .return-meta.json yet is left untouched, because the file's own required
# fields (status, a correctly shaped artifacts) cannot be synthesized by a commit wrapper -- see
# the Decisions section this helper implements. Every failure path warns non-fatally and returns
# 0; this function never returns non-zero and never writes to stdout, and nothing it does can
# change the calling commit's exit code.
propose_file_scope_addition() {
  local path="$1"
  local meta_file="${task_dir}/.return-meta.json"
  local lock_file="${task_dir}/.return-meta.lock"

  # Deployed-tree deposit refusal (see "Deployed-tree refusal" subsection below): a path dropped
  # by the Containment Self-Check specifically BECAUSE it is a deployed-tree path must never be
  # re-deposited here -- the whole point of the drop. Without this refusal, the deposit channel
  # would re-seed specs/state.json's file_scope through the implement postflight's
  # --file-scope-add union-merge, resurrecting the exact entry the drop just correctly removed.
  # The warn()/issue-record.sh calls at the drop call site are untouched and still fire
  # unconditionally on every drop -- this refusal only changes what, if anything, gets deposited.
  case "$path" in
    .claude|.claude/|.claude/*)
      warn "refusing to deposit '${path}' into proposed_file_scope: a deployed-tree (.claude/**) path is never a legitimate file_scope member (see rules/source-store-deploy-boundary.md)"
      return 0
      ;;
  esac

  # Repository-classification refusal (defense in depth): a path this repository cannot hold at
  # all -- a different repository entirely, or a different extension's source store -- is never
  # a legitimate file_scope member here either, for the identical reason the deployed-tree
  # refusal above exists: re-seeding specs/state.json's file_scope with it would guarantee an
  # identical drop on every future phase. The classification block below never calls this
  # function for such a path in the first place (see its own header subsection), so this is a
  # defensive refusal for any future call site, not the primary enforcement point.
  if declare -F source_store_classify >/dev/null 2>&1; then
    _fsa_classify_out="$(source_store_classify "$PROJECT_ROOT" "$path" 2>/dev/null || echo "IN_REPO")"
    case "${_fsa_classify_out%%$'\t'*}" in
      SOURCE_STORE|OUT_OF_REPO)
        warn "refusing to deposit '${path}' into proposed_file_scope: this path is not contained in this repository (classified ${_fsa_classify_out%%$'\t'*}) -- it can never become a legitimate file_scope member here"
        return 0
        ;;
    esac
  fi

  # Declared-uncommittable-path refusal (defense in depth, mirroring the two refusal arms
  # above): a path the repository has declared, via `uncommittable_paths`, as generator-owned
  # run output that must never be staged is never a legitimate file_scope member either -- the
  # whole point of the drop is that the path must never be committed, in this phase or any
  # future one, so re-seeding specs/state.json's file_scope with it would guarantee an identical
  # drop forever. The Uncommittable-Path Classification block below never calls this function for
  # such a path in the first place (it is removed from files_touched before this function could
  # ever be reached for it), so this is a defensive refusal for any future call site, not the
  # primary enforcement point.
  if declare -F uncommittable_match >/dev/null 2>&1; then
    if _fsa_ucp_out="$(uncommittable_match "$PROJECT_ROOT" "$path" 2>/dev/null)"; then
      _fsa_ucp_component="${_fsa_ucp_out%%$'\t'*}"
      warn "refusing to deposit '${path}' into proposed_file_scope: this path is declared uncommittable (component '${_fsa_ucp_component:-<unnamed>}') -- re-seeding file_scope with a path that must never be staged would guarantee the same drop forever"
      return 0
    fi
  fi

  if [ ! -f "$meta_file" ]; then
    warn "skipping proposed_file_scope deposit for '${path}': ${meta_file} not found (skip-if-absent, never create)"
    return 0
  fi
  if ! jq empty "$meta_file" >/dev/null 2>&1; then
    warn "skipping proposed_file_scope deposit for '${path}': ${meta_file} is not valid JSON"
    return 0
  fi

  (
    flock -x 200
    local tmp_file
    if ! tmp_file="$(mktemp "${meta_file}.XXXXXX" 2>/dev/null)"; then
      warn "skipping proposed_file_scope deposit for '${path}': mktemp failed"
      exit 0
    fi
    if jq --arg p "$path" \
        '.proposed_file_scope = (
           (((.proposed_file_scope // []) | if (type == "array") then . else [] end)) as $existing
           | if ($existing | index($p)) then $existing else ($existing + [$p]) end
         )' \
        "$meta_file" > "$tmp_file" 2>/dev/null \
      && mv "$tmp_file" "$meta_file" 2>/dev/null; then
      exit 0
    fi
    warn "skipping proposed_file_scope deposit for '${path}': jq update or atomic move failed"
    rm -f "$tmp_file" 2>/dev/null || true
    exit 0
  ) 200> "$lock_file" || warn "skipping proposed_file_scope deposit for '${path}': flock failed"

  return 0
}

padded_num=$(printf "%03d" "$task_number")
task_dir="specs/${padded_num}_${project_name}"
progress_file="${task_dir}/progress/phase-${phase_number}-progress.json"

# --- Plan Linkage Self-Check (see header "PLAN LINKAGE SELF-CHECK" subsection). Computed here,
# before any staging or the commit itself, because both signals are read-only and independent of
# what gets staged; the result (plan_linkage_fired) is only consumed later, after commit_exit is
# known, to decide whether to override the final exit code with 7. Never affects stage_paths,
# never refuses the commit. ---
plan_linkage_fired=false

# Primary signal: sentinel freshness (--dispatch-seq). Fails open on --dispatch-seq absent, the
# dispatch file absent/unparseable, the sentinel absent/malformed, or either timestamp
# non-numeric -- proceed exactly as if the check were not present.
if [ -n "$dispatch_seq" ]; then
  plan_dispatch_file="${task_dir}/.dispatch/${dispatch_seq}.md"
  plan_sentinel_file="${task_dir}/.plan-revised.json"
  if [ -f "$plan_dispatch_file" ] && [ -f "$plan_sentinel_file" ] && jq empty "$plan_sentinel_file" >/dev/null 2>&1; then
    plan_dispatch_start_ts="$(grep -m1 -E '^- dispatch_start_ts: ' "$plan_dispatch_file" 2>/dev/null | sed -E 's/^- dispatch_start_ts: *//')"
    plan_sentinel_revised_at="$(jq -r '.revised_at // empty' "$plan_sentinel_file" 2>/dev/null)"
    case "$plan_dispatch_start_ts" in
      ''|*[!0-9]*) plan_dispatch_start_ts="" ;;
    esac
    case "$plan_sentinel_revised_at" in
      ''|*[!0-9]*) plan_sentinel_revised_at="" ;;
    esac
    if [ -n "$plan_dispatch_start_ts" ] && [ -n "$plan_sentinel_revised_at" ] \
       && [ "$plan_sentinel_revised_at" -ge "$plan_dispatch_start_ts" ]; then
      plan_sentinel_plan_path="$(jq -r '.plan_path // "(unknown)"' "$plan_sentinel_file" 2>/dev/null)"
      plan_sentinel_summary="$(jq -r '.summary // "(no summary recorded)"' "$plan_sentinel_file" 2>/dev/null)"
      warn "plan linkage: a plan revision landed at revised_at=${plan_sentinel_revised_at} (plan_path='${plan_sentinel_plan_path}', summary: ${plan_sentinel_summary}), at or after this dispatch's own dispatch_start_ts=${plan_dispatch_start_ts} -- this commit's own work may be against a superseded plan excerpt. The commit still lands; re-read the now-linked plan before taking another sub-step."
      bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
        --class "stale plan" --severity costly \
        --what-happened "git-commit-phase.sh detected a plan revision (revised_at=${plan_sentinel_revised_at}, plan_path='${plan_sentinel_plan_path}', summary: ${plan_sentinel_summary}) at or after this dispatch's own dispatch_start_ts=${plan_dispatch_start_ts}; the commit proceeded, exit 7 signals re-brief." \
        --phase implement --dispatch-seq "$dispatch_seq" \
        >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
      plan_linkage_fired=true
    fi
  fi
fi

# Secondary signal: plan-path identity, only when --plan-path was supplied. Fails open on a
# missing, malformed, or absent-plan-artifact state.json, and is skipped entirely when
# --plan-path was not passed.
if [ -n "$plan_path" ]; then
  plan_state_linked_path="$(jq -r --argjson n "$task_number" \
    '.active_projects[]? | select(.project_number == $n) | .artifacts[]? | select(.type == "plan") | .path' \
    specs/state.json 2>/dev/null | tail -1)"
  if [ -n "$plan_state_linked_path" ] && [ "$plan_state_linked_path" != "$plan_path" ]; then
    warn "plan linkage: --plan-path '${plan_path}' disagrees with specs/state.json's currently linked plan artifact '${plan_state_linked_path}' -- this commit's own work may be against a superseded plan path. The commit still lands; re-read the now-linked plan before taking another sub-step."
    bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
      --class "stale plan" --severity costly \
      --what-happened "git-commit-phase.sh detected --plan-path '${plan_path}' disagreeing with specs/state.json's linked plan artifact '${plan_state_linked_path}'; the commit proceeded, exit 7 signals re-brief." \
      --phase implement \
      >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
    plan_linkage_fired=true
  fi
fi

# --- Fixed scope: always staged, never tested by the Containment Self-Check below. This is a
# DIFFERENT construct from that check's own file_scope_arr engine-written-state splice further
# down -- this seed is unconditional and untested (these paths are staged regardless of any
# task's declared file_scope), while the splice below only widens what the Self-Check itself
# ADMITS when testing files_touched; the two are not duplicates of each other. ---
stage_paths=("${task_dir}/" "specs/TODO.md" "specs/state.json")
[ -n "$plan_path" ] && stage_paths+=("$plan_path")

# --- Conditional exclusion: git-snapshot.sh's --no-revert snapshot artifact classes ---
# The fixed scope above is a bare task-directory pathspec, so without this subtraction it
# unconditionally sweeps up BOTH of git-snapshot.sh's own --no-revert recovery artifacts
# (PATCH_PATH -- a working-progress-{ts}.patch file -- and UNTRACKED_BACKUP -- an
# untracked-backup-{ts}/ tree, which can itself hold a path belonging to an unrelated task) if
# either happens to be sitting in the task directory at commit time. Subtraction mirrors the
# conditional :(exclude) injection idiom already proven in git-commit-scoped.sh's own
# candidate_excludes splice (see that script's header) rather than reinventing it: naming an
# ALREADY-gitignored path in an explicit :(exclude) pathspec entry makes `git add` treat it as
# an explicitly-named ignored path and refuse the WHOLE add, so injection is conditional on
# `git check-ignore -q` NOT already reporting the concrete on-disk hit as covered. Candidate
# globs are expanded against the task directory ON DISK first (nullglob), so a glob with no
# on-disk hit needs no exclusion entry at all -- this subtraction never widens the pathspec
# with an entry naming a path that does not exist. Fall-through is deliberately SAFE: only a
# definitive exit 0 (already ignored) skips injection; exit 1 (not ignored) and exit 128
# (error, e.g. malformed pathspec) both fall through to injecting the entry, exactly as the
# idiom this mirrors documents.
shopt -s nullglob
for snapshot_artifact_hit in "${task_dir}"/working-progress-*.patch "${task_dir}"/untracked-backup-*; do
  [ -d "$snapshot_artifact_hit" ] && snapshot_artifact_hit="${snapshot_artifact_hit}/"
  if git check-ignore -q -- "$snapshot_artifact_hit"; then
    : # already covered by .gitignore -- injecting would only add an abort hazard, skip
  else
    stage_paths+=(":(exclude)${snapshot_artifact_hit}")
  fi
done
shopt -u nullglob

# --- Derivation: fail-open on a missing/malformed progress file or an empty derived set. ---
run_completeness_check=true
files_touched=()

if [ ! -f "$progress_file" ]; then
  warn "progress file not found: ${progress_file} -- falling back to the fixed task-directory scope; completeness check skipped"
  run_completeness_check=false
elif ! jq empty "$progress_file" >/dev/null 2>&1; then
  warn "progress file is not valid JSON: ${progress_file} -- falling back to the fixed task-directory scope; completeness check skipped"
  run_completeness_check=false
else
  if [ -n "$objective_id" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] && files_touched+=("$f")
    done < <(jq -r --arg oid "$objective_id" \
      '.objectives[] | select((.id|tostring) == $oid) | .files_touched[]? // empty' \
      "$progress_file" 2>/dev/null | sort -u)
  else
    while IFS= read -r f; do
      [ -n "$f" ] && files_touched+=("$f")
    done < <(jq -r '[.objectives[].files_touched[]?] | unique[]' "$progress_file" 2>/dev/null)
  fi

  if [ "${#files_touched[@]}" -eq 0 ]; then
    warn "no files_touched entries found in ${progress_file}$( [ -n "$objective_id" ] && echo " for objective ${objective_id}" ) -- nothing to derive; completeness check skipped"
    run_completeness_check=false
  fi
fi

# --- Repository Classification (see "REPOSITORY CLASSIFICATION" header subsection). Runs BEFORE
# the Containment Self-Check below so a source-store or out-of-repository path can never reach
# the scope test. Fail-soft on an unavailable library (declare -F guard): every files_touched
# entry is left untouched and the Containment Self-Check below runs exactly as it did before
# this classification existed. ---
# source_store_commits: one tab-joined record per SOURCE_STORE-classified path --
# "<extension><TAB><source_toplevel><TAB><rel_path><TAB><original_path>" -- consumed by Phase 4's
# wiring (added in a later change) to attempt a fail-open commit in that path's own repository.
# Declared unconditionally (even when empty) so a caller added later can rely on it existing.
source_store_commits=()
if [ "${#files_touched[@]}" -gt 0 ] && declare -F source_store_classify >/dev/null 2>&1; then
  _rc_kept=()
  for f in "${files_touched[@]}"; do
    _rc_out="$(source_store_classify "$PROJECT_ROOT" "$f" 2>/dev/null || echo "IN_REPO")"
    _rc_verdict="${_rc_out%%$'\t'*}"
    case "$_rc_verdict" in
      SOURCE_STORE)
        IFS=$'\t' read -r _ _rc_ext _rc_toplevel _rc_rel <<< "$_rc_out"
        warn "dropping '${f}' from this repository's commit — classified as belonging to extension '${_rc_ext}'s source store at ${_rc_toplevel} (path inside that repository: ${_rc_rel:-$f}); it must be committed there, not here"
        bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
          --class "source store excursion" --severity minor \
          --what-happened "git-commit-phase.sh dropped '${f}' from a phase commit pathspec: classified as belonging to extension '${_rc_ext}'s source store at ${_rc_toplevel}, not this repository." \
          --phase implement \
          >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
        source_store_commits+=("${_rc_ext}"$'\t'"${_rc_toplevel}"$'\t'"${_rc_rel}"$'\t'"${f}")
        ;;
      OUT_OF_REPO)
        IFS=$'\t' read -r _ _rc_parent <<< "$_rc_out"
        warn "dropping '${f}' from this repository's commit — this path lies outside this repository (resolves under ${_rc_parent}); no extension's source store claims it, so there is no repository this script can commit it in"
        bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
          --class "source store excursion" --severity minor \
          --what-happened "git-commit-phase.sh dropped '${f}' from a phase commit pathspec: path resolves outside this repository (${_rc_parent}); not a declared-scope issue." \
          --phase implement \
          >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
        ;;
      *)
        _rc_kept+=("$f")
        ;;
    esac
  done
  files_touched=("${_rc_kept[@]}")
  if [ "${#files_touched[@]}" -eq 0 ]; then
    run_completeness_check=false
  fi
fi

# --- Uncommittable-Path Classification (see "UNCOMMITTABLE-PATH CLASSIFICATION" header
# subsection). Runs BEFORE the Containment Self-Check below -- and therefore also before its own
# derived-output-prefix widening is ever consulted for a classified path -- the same placement
# rule the Repository Classification block above already follows, so a declared-uncommittable
# path can never reach either the scope test or the widening that would otherwise admit it.
# Fail-soft on an unavailable library (declare -F guard): every files_touched entry is left
# untouched and the Containment Self-Check below runs exactly as it did before this
# classification existed. ---
if [ "${#files_touched[@]}" -gt 0 ] && declare -F uncommittable_match >/dev/null 2>&1; then
  _ucp_kept=()
  for f in "${files_touched[@]}"; do
    if _ucp_out="$(uncommittable_match "$PROJECT_ROOT" "$f" 2>/dev/null)"; then
      _ucp_component="${_ucp_out%%$'\t'*}"
      _ucp_reason="${_ucp_out#*$'\t'}"
      warn "dropping '${f}' from this repository's commit — declared uncommittable by component '${_ucp_component:-<unnamed>}' (reason: ${_ucp_reason:-<none given>}); this is generator-owned run output the repository has declared never to stage"
      bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
        --class "uncommittable path" --severity minor \
        --what-happened "git-commit-phase.sh dropped '${f}' from a phase commit pathspec: declared uncommittable by component '${_ucp_component:-<unnamed>}' (reason: ${_ucp_reason:-<none given>})." \
        --phase implement \
        >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
      # Deliberately NOT deposited into proposed_file_scope: re-seeding file_scope with a path
      # that must never be staged would guarantee the same drop forever (see the Decisions
      # section this implements, and propose_file_scope_addition()'s own third refusal arm,
      # which would refuse the deposit anyway if this call site ever changed).
    else
      _ucp_kept+=("$f")
    fi
  done
  files_touched=("${_ucp_kept[@]}")
  if [ "${#files_touched[@]}" -eq 0 ]; then
    run_completeness_check=false
  fi
fi

# --- Phase-Commit Containment Self-Check (ported from agent prose; see header). ---
# Fails open (leaves files_touched untouched) on any missing/empty/unreadable/malformed
# file_scope, or any internal error below -- never block a commit over a guard defect.
if [ "${#files_touched[@]}" -gt 0 ]; then
  file_scope_json="$(jq -r --argjson n "$task_number" \
    '.active_projects[]? | select(.project_number == $n) | .file_scope // empty' \
    specs/state.json 2>/dev/null || true)"

  if [ -n "$file_scope_json" ] && [ "$file_scope_json" != "null" ] && [ "$file_scope_json" != "[]" ]; then
    file_scope_arr=()
    while IFS= read -r s; do
      [ -n "$s" ] && file_scope_arr+=("$s")
    done < <(printf '%s' "$file_scope_json" | jq -r '.[]?' 2>/dev/null || true)

    # Within-dispatch proposed_file_scope lookup (read-only; NOT unioned into file_scope_arr):
    # closes PART B's within-dispatch window -- a path containment-dropped by an earlier phase's
    # own commit in THIS SAME dispatch must not be treated as a FRESH drop incident by a later
    # phase's commit -- without changing what actually gets staged. Reads THIS task's own
    # currently-deposited `proposed_file_scope` array from its own `.return-meta.json`, resolved
    # exactly as `propose_file_scope_addition()` resolves it (`${task_dir}/.return-meta.json`),
    # with the same skip-if-absent, skip-if-malformed posture -- never a cross-task read.
    #
    # Deliberately NOT unioned into `file_scope_arr`/`is_contained()`: doing so would make THIS
    # script admit the path into `kept_files_touched`/`stage_paths`, which are then handed to
    # git-commit-scoped.sh -- but that script carries its OWN, separate V10 containment guard
    # (context/standards/git-staging-scope.md's "Three Containment sites, not one", Site 3),
    # which re-reads the UNWIDENED `file_scope` straight from `specs/state.json` and has no
    # override channel once `--task` is passed (always is, here). A path admitted here but still
    # vetoed by Site 3 would make this script report a false success while the path silently
    # never lands -- worse than today's honest, visible drop. `proposed_file_scope_lookup` is
    # therefore consulted ONLY to suppress a repeat `warn()`/`issue-record.sh` call for a drop
    # already recorded earlier in this dispatch; the admit/reject decision below is unchanged,
    # `propose_file_scope_addition()` is still called (harmless: it is itself idempotent), and
    # the path is still excluded from staging exactly as before Phase 3. See this task's own
    # implementation summary for the full citation of why a true within-dispatch union was
    # rejected, and for the recorded Site-3 residual this leaves for a future task to close.
    proposed_file_scope_lookup=()
    _fsa_meta_file="${task_dir}/.return-meta.json"
    if [ -f "$_fsa_meta_file" ] && jq empty "$_fsa_meta_file" >/dev/null 2>&1; then
      while IFS= read -r _fsa_proposed; do
        # Exclude a deployed-tree entry from the lookup even if one somehow reached
        # proposed_file_scope (hand-edited, or a future bug in propose_file_scope_addition()'s
        # own refusal): the lookup's only purpose is to annotate a warning as "already known,
        # land it with a follow-up commit", and a deployed-tree path must never be annotated
        # that way -- it is never legitimate to land, follow-up or otherwise.
        case "$_fsa_proposed" in
          .claude|.claude/|.claude/*) continue ;;
        esac
        [ -n "$_fsa_proposed" ] && proposed_file_scope_lookup+=("$_fsa_proposed")
      done < <(jq -r 'if (.proposed_file_scope? // [] | type) == "array" then (.proposed_file_scope // [])[] else empty end' "$_fsa_meta_file" 2>/dev/null || true)
    fi

    # Deployed-tree strip (see "Deployed-tree refusal" subsection below): drop every entry
    # equal to `.claude`/`.claude/` or prefixed `.claude/` from the task's own declared
    # file_scope BEFORE the own-task-directory, engine-written-state, and derived-output-prefix
    # splices below -- a deployed-tree path is never a legitimate file_scope member (Hard Constraint:
    # rules/source-store-deploy-boundary.md), and residue from an older, un-refused declaration
    # must not re-admit a deployed-tree path into this Containment check. A pure structural
    # prefix test on the string, never a filesystem/existence check. Non-emptiness is re-tested
    # by the very next guard below: if nothing survives the strip, the existing fail-open path
    # (skip the whole Containment check) fires exactly as it does for a missing/empty
    # file_scope today -- this ordering (strip, then test) is why the splices are never
    # relocated out of the non-empty guard.
    _fsa_stripped=()
    for _fsa_entry in "${file_scope_arr[@]}"; do
      case "$_fsa_entry" in
        .claude|.claude/|.claude/*)
          warn "stripped deployed-tree file_scope entry '${_fsa_entry}': never a legitimate file_scope member (see rules/source-store-deploy-boundary.md); declare a whole-deployed-tree claim with the \`__WHOLE_TREE__\` sentinel instead"
          ;;
        *)
          _fsa_stripped+=("$_fsa_entry")
          ;;
      esac
    done
    file_scope_arr=("${_fsa_stripped[@]}")

    if [ "${#file_scope_arr[@]}" -gt 0 ]; then
      # Own-task-directory member: the committing task's own resolved artifact directory is an
      # implicit, unconditional in-scope member of this Self-Check, mirroring the per-site
      # splices Sites 1 (orchestrate-cycle-postflight.sh) and 3 (git-commit-scoped.sh's V10) each
      # already carry -- see git-staging-scope.md's "Three Containment sites, not one". This is
      # deliberately NOT a member of the shared scripts/lib/engine-written-state-paths-lib.sh
      # allowlist spliced in immediately below: that library's own header rejects any task-owned
      # specs/{NNN}_*/ path, because a per-task directory is authored by one task's own dispatch
      # rather than engine-written on behalf of every/many tasks, failing the library's admission
      # bar. Placed INSIDE this non-empty guard -- exactly where the engine-written-state splice
      # sits -- so the fail-open posture above is unchanged: a task with no declared file_scope
      # still skips this whole check, never acquiring a scope member it never declared.
      file_scope_arr+=("${task_dir}/")

      # Engine-written-state allowlist (the third of three Containment sites -- see
      # git-staging-scope.md's "Three Containment sites, not one"): widen file_scope_arr from
      # the shared source scripts/lib/engine-written-state-paths-lib.sh, the same library Sites
      # 1 (orchestrate-cycle-postflight.sh) and 3 (git-commit-scoped.sh) already consult, rather
      # than hand-copying the literal list a third time. Placed INSIDE this non-empty guard so
      # the fail-open posture above is unchanged: a task with no declared file_scope still skips
      # this whole check, never acquiring a four-member scope it never declared. Decision 2's
      # fallback: a source/resolution failure splices the hardcoded two-literal pair instead, so
      # a library failure reproduces today's (zero-allowlist) behavior's nearest safe neighbor
      # rather than silently widening or narrowing in an unreviewed way.
      engine_written_paths_json=""
      # shellcheck disable=SC1091
      if source "${SCRIPT_DIR}/lib/engine-written-state-paths-lib.sh" 2>/dev/null; then
        engine_written_paths_json="$(engine_written_state_paths 2>/dev/null)" || engine_written_paths_json=""
      fi
      if [ -n "$engine_written_paths_json" ] \
         && echo "$engine_written_paths_json" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
        while IFS= read -r ewp; do
          [ -n "$ewp" ] && file_scope_arr+=("$ewp")
        done < <(echo "$engine_written_paths_json" | jq -r '.[]?' 2>/dev/null)
      else
        file_scope_arr+=("specs/TODO.md" "specs/state.json")
      fi

      # Derived-output-prefix widening (the third Containment site to carry it -- see
      # git-staging-scope.md's "Three Containment sites, not one"): widen file_scope_arr from
      # every repo-DECLARED derived_artifact_probes.derived_output_dirs prefix, via the same
      # shared scripts/lib/derived-artifact-probe-lib.sh Site 1
      # (orchestrate-cycle-postflight.sh's WORK (h)) and Site 3 (git-commit-scoped.sh's V10)
      # already consult. A regenerated declared surface then survives this Self-Check instead
      # of being dropped before the commit ever sees it. Placed INSIDE this non-empty guard, so
      # a task with no declared file_scope still skips the whole check and never acquires a
      # scope member it never declared. Fails open on every failure mode (missing library,
      # missing `jq`, malformed output) by adding nothing -- never by widening and never by
      # refusing: a source/resolution/validation failure leaves file_scope_arr exactly as the
      # splices above already left it.
      derived_output_prefixes_json=""
      # shellcheck disable=SC1091
      if source "${SCRIPT_DIR}/lib/derived-artifact-probe-lib.sh" 2>/dev/null; then
        derived_output_prefixes_json="$(derived_probe_output_prefixes "$PROJECT_ROOT" 2>/dev/null)" || derived_output_prefixes_json=""
      fi
      if [ -n "$derived_output_prefixes_json" ] \
         && echo "$derived_output_prefixes_json" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
        while IFS= read -r dop; do
          [ -n "$dop" ] && file_scope_arr+=("$dop")
        done < <(echo "$derived_output_prefixes_json" | jq -r '.[]?' 2>/dev/null)
      fi

      # Extension-manifest widening (the fourth Containment site -- see
      # git-staging-scope.md's "Three Containment sites, not one"): widen file_scope_arr, for
      # THIS check only, with a touched extension's own manifest.json whenever this phase's
      # files_touched also names a path under that same extension's scripts/ tree (deprecated/
      # excluded). Mirrors sync-manifest-scripts.sh's own MATCHING rule verbatim ("full relative
      # path under scripts/ (not basename), deprecated/* excluded"): that script and Rule Q
      # (check_undeclared_scripts in check-extension-docs.sh) enforce the scripts/<->manifest.json
      # pairing mechanically, so a phase that adds or removes a script under an extension owes
      # that extension's manifest.json registration as a STRUCTURALLY DERIVABLE obligation, not
      # an unforeseeable newly-discovered path. Local-only, exactly like the three splices above:
      # mutates file_scope_arr for this check alone and is NEVER written back to
      # specs/state.json's declared file_scope, so the batch-admission gate's conflict-detection
      # input is untouched. A pre-commit nag surfacing a MISSING registration before the commit
      # fires, and relying solely on the general declaration-staleness follow-up-commit
      # mechanism, were both considered and rejected: the former duplicates
      # sync-manifest-scripts.sh/Rule Q's own post-redeploy enforcement of the same pairing, and
      # the latter only mechanizes recovery after a drop rather than preventing the first one.
      # Derivation is a pure string operation over files_touched entries already in hand -- no
      # filesystem, git, or jq lookup -- so fail-open here is structural, not conditional: an
      # entry that matches nothing contributes nothing, and nothing in this loop can introduce a
      # new failure mode. The extension prefix is taken verbatim from the matching entry (never
      # a hardcoded "agent-system/" literal), so a source store rooted elsewhere is handled
      # identically.
      for _fsa_ext_entry in "${files_touched[@]}"; do
        case "$_fsa_ext_entry" in
          */extensions/*/scripts/deprecated/* | extensions/*/scripts/deprecated/*)
            ;;
          */extensions/*/scripts/* | extensions/*/scripts/*)
            _fsa_ext_prefix="${_fsa_ext_entry%%/scripts/*}"
            _fsa_ext_manifest="${_fsa_ext_prefix}/manifest.json"
            case " ${file_scope_arr[*]} " in
              *" ${_fsa_ext_manifest} "*) ;;
              *) file_scope_arr+=("$_fsa_ext_manifest") ;;
            esac
            ;;
        esac
      done

      # is_contained <path> -- exact match, directory/glob ancestor in either direction, or a
      # literal trailing-/** entry's deep-glob prefix (the base directory itself, its direct
      # children, and every deeper descendant -- nothing outside it).
      is_contained() {
        local path="$1" entry entry_base
        for entry in "${file_scope_arr[@]}"; do
          # Normalize a trailing-slash directory entry ("dir/", or "dir//") down to "dir"
          # before composing any glob below. Left un-normalized, "$entry/*" on an entry that
          # already ends in "/" composes a doubled "//*" suffix, which never matches a real
          # single-slash child path in bash case-pattern matching -- every file under that
          # scope entry is then wrongly judged out-of-scope and dropped. A literal "/**"
          # suffix is untouched here (it never ends in a bare "/"), and the lone "/" entry is
          # left alone rather than reduced to an empty string.
          while [ "${entry%/}" != "$entry" ] && [ -n "${entry%/}" ]; do
            entry="${entry%/}"
          done
          [ "$path" = "$entry" ] && return 0
          # Entry ends in a literal "/**": the quoted case pattern below can never match it, so
          # strip the literal suffix and test prefix containment against the stripped base.
          entry_base="${entry%/\*\*}"
          if [ "$entry_base" != "$entry" ]; then
            case "$path" in
              "$entry_base"|"$entry_base"/*) return 0 ;;
            esac
          fi
          case "$path" in
            "$entry"/*) return 0 ;;
          esac
          case "$entry" in
            "$path"/*) return 0 ;;
          esac
        done
        return 1
      }

      # already_proposed <path> -- true if <path> is already a member of this dispatch's own
      # within-dispatch proposed_file_scope_lookup (an exact-string test: deposited entries are
      # always literal files_touched strings, never a directory/glob form). Used only to
      # suppress a repeat warn()/issue-record.sh call below for a drop already recorded earlier
      # in this same dispatch -- see the "Within-dispatch proposed_file_scope lookup" comment
      # above for why this never changes the admit/reject decision itself.
      already_proposed() {
        local path="$1" entry
        for entry in "${proposed_file_scope_lookup[@]}"; do
          [ "$path" = "$entry" ] && return 0
        done
        return 1
      }

      # scope_excursion_dropped accumulates every path this loop drops, so one collapsed
      # issue-record.sh call can fire AFTER the loop closes (via scope_excursion_record_emit)
      # instead of one call per dropped path. first_seen/last_seen are measured from the actual
      # drop timestamps, never invented: first_seen is stamped on the FIRST append, last_seen is
      # re-stamped on every append (so it always holds the most recent drop's timestamp once the
      # loop closes). The per-path warn() and propose_file_scope_addition() calls are untouched
      # below -- this phase changes recording only.
      kept_files_touched=()
      scope_excursion_dropped=()
      scope_excursion_first_seen=""
      scope_excursion_last_seen=""
      for f in "${files_touched[@]}"; do
        if is_contained "$f"; then
          kept_files_touched+=("$f")
        else
          # already_proposed() never changes this drop's outcome or suppresses the warn()/
          # collapsed-record/propose_file_scope_addition() calls -- all three still fire
          # unconditionally, exactly as before this phase, so every pre-existing fixture's
          # assumption that a repeated drop keeps producing a fresh, git-visible issues.jsonl
          # row stays intact. It ONLY annotates the warning text with a pointer to the
          # already-known-and-recorded status, so a within-dispatch repeat of a drop already
          # seen earlier reads as "still open, go land it" rather than appearing identical to a
          # brand-new incident -- the one piece of this phase's "within-dispatch window" goal
          # achievable without admitting the path into `kept_files_touched`/staging (see the
          # "Within-dispatch proposed_file_scope lookup" comment above for why admitting it
          # there was rejected).
          if already_proposed "$f"; then
            warn "dropping out-of-scope path '${f}' from phase commit — not in task ${task_number}'s declared file_scope (already recorded in proposed_file_scope earlier in this dispatch -- land it with a scoped follow-up commit rather than a widened pathspec)"
          else
            warn "dropping out-of-scope path '${f}' from phase commit — not in task ${task_number}'s declared file_scope"
          fi
          scope_excursion_dropped+=("$f")
          _ser_now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
          [ -z "$scope_excursion_first_seen" ] && scope_excursion_first_seen="$_ser_now"
          scope_excursion_last_seen="$_ser_now"
          unset _ser_now
          propose_file_scope_addition "$f"
        fi
      done
      if [ "${#scope_excursion_dropped[@]}" -gt 0 ] && declare -F scope_excursion_record_emit >/dev/null 2>&1; then
        scope_excursion_record_emit "$SCRIPT_DIR" "$task_number" \
          "git-commit-phase.sh dropped ${#scope_excursion_dropped[@]} path(s) from a phase commit pathspec: not contained in this task's declared file_scope. See tags.dropped_paths for the full list." \
          "$scope_excursion_first_seen" "$scope_excursion_last_seen" \
          --phase implement -- "${scope_excursion_dropped[@]}"
      fi
      files_touched=("${kept_files_touched[@]}")
      if [ "${#files_touched[@]}" -eq 0 ]; then
        run_completeness_check=false
      fi
    fi
  fi
fi

stage_paths+=("${files_touched[@]}")

# --- Invoke git-commit-scoped.sh unpiped; capture its real exit code directly. ---
set +e
bash "${SCRIPT_DIR}/git-commit-scoped.sh" \
  --message "$message" \
  --session "$session_id" \
  --task "$task_number" \
  -- "${stage_paths[@]}"
commit_exit=$?
set -e

# --- Second-repository commit for every SOURCE_STORE-classified path (see "REPOSITORY
# CLASSIFICATION" header subsection). Invoked once per source_store_commits entry, AFTER this
# script's own commit above has already returned, so a second-repository failure can never
# affect this repository's own commit or exit code. FAIL-OPEN UNCONDITIONALLY: the result is
# captured, never propagated -- this script's own exit-code vocabulary (0-6) is unchanged by
# this block, matching commit-source-store-path.sh's own documented "no caller may treat a
# non-zero result as fatal" contract. The Phase 3 drop warning above is made outcome-aware here:
# it now also states whether the second-repository commit succeeded (naming the resulting
# revision) or did not (naming why and the exact manual command, already printed by
# commit-source-store-path.sh itself on stderr). Each outcome is additionally recorded via a
# non-fatal issue-record.sh call, win or loss alike. ---
if [ "${#source_store_commits[@]}" -gt 0 ] && [ -x "${SCRIPT_DIR}/commit-source-store-path.sh" ]; then
  for _ssc_record in "${source_store_commits[@]}"; do
    IFS=$'\t' read -r _ssc_ext _ssc_toplevel _ssc_rel _ssc_orig <<< "$_ssc_record"
    set +e
    _ssc_out="$(bash "${SCRIPT_DIR}/commit-source-store-path.sh" "$_ssc_toplevel" "$_ssc_rel" "$message" "$session_id" 2>&1)"
    _ssc_rc=$?
    set -e
    case "$_ssc_rc" in
      0)
        _ssc_sha="$(echo "$_ssc_out" | tail -1)"
        warn "second-repository commit SUCCEEDED for '${_ssc_orig}' (extension '${_ssc_ext}') in ${_ssc_toplevel} at revision ${_ssc_sha}"
        bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind win \
          --class "source store excursion" --severity none \
          --what-happened "commit-source-store-path.sh committed '${_ssc_orig}' in extension '${_ssc_ext}'s source store (${_ssc_toplevel}) at revision ${_ssc_sha}." \
          --phase implement \
          >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
        ;;
      1)
        warn "second-repository commit for '${_ssc_orig}' (extension '${_ssc_ext}') found nothing to commit in ${_ssc_toplevel} -- it may already be landed there"
        ;;
      *)
        warn "second-repository commit FAILED for '${_ssc_orig}' (extension '${_ssc_ext}') in ${_ssc_toplevel} (exit ${_ssc_rc}) -- it was NOT committed there. Run it by hand: bash '${SCRIPT_DIR}/commit-source-store-path.sh' '${_ssc_toplevel}' '${_ssc_rel}' '<message>' '${session_id}'. Detail: ${_ssc_out}"
        bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
          --class "source store excursion" --severity minor \
          --what-happened "commit-source-store-path.sh did NOT commit '${_ssc_orig}' in extension '${_ssc_ext}'s source store (${_ssc_toplevel}): exit ${_ssc_rc}. Manual follow-up required." \
          --phase implement \
          >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
        ;;
    esac
  done
elif [ "${#source_store_commits[@]}" -gt 0 ]; then
  for _ssc_record in "${source_store_commits[@]}"; do
    IFS=$'\t' read -r _ssc_ext _ssc_toplevel _ssc_rel _ssc_orig <<< "$_ssc_record"
    warn "second-repository commit SKIPPED for '${_ssc_orig}' (extension '${_ssc_ext}') in ${_ssc_toplevel}: '${SCRIPT_DIR}/commit-source-store-path.sh' is missing or not executable -- it was NOT committed there. Run it by hand: bash '${SCRIPT_DIR}/commit-source-store-path.sh' '${_ssc_toplevel}' '${_ssc_rel}' '<message>' '${session_id}'"
  done
fi

# --- Non-blocking derived-artifact staleness backstop (see header subsection of the same name
# above). Reuses whatever `source` Phase 2's Containment Self-Check splice already performed
# rather than sourcing the library twice; falls back to sourcing it itself when that splice never
# ran (e.g. the task declared no file_scope at all, which skips the whole Containment Self-Check
# including its source), so this backstop still reaches every path that gets as far as a commit
# attempt regardless of whether file_scope was declared. ---
if ! declare -F derived_probe_run_all >/dev/null 2>&1; then
  # shellcheck disable=SC1091
  source "${SCRIPT_DIR}/lib/derived-artifact-probe-lib.sh" 2>/dev/null || true
fi
if declare -F derived_probe_run_all >/dev/null 2>&1; then
  set +e
  derived_probe_run_all "$PROJECT_ROOT" "git-commit-phase.sh:"
  derived_probe_rc=$?
  set -e
  if [ "$derived_probe_rc" -ne 0 ]; then
    warn "a declared derived-artifact probe is stale at this phase commit (see the DERIVED-STALENESS line(s) just printed above) -- re-run that surface's own regeneration entry point and land it with a scoped follow-up commit"
    bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
      --class "derived-surface staleness" --severity minor \
      --what-happened "derived_probe_run_all reported a stale declared derived-artifact surface at this phase commit (see the DERIVED-STALENESS line(s) on stderr naming the failing component, check_command, and exit code)." \
      --phase implement \
      >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
  fi
fi

# --- Unnamed-territory advisory sweep (DETECTION ONLY; never affects this script's exit code).
# The post-commit completeness check below iterates `files_touched` and therefore cannot see the
# converse shape: a path inside the task's own declared territory that is dirty after the commit
# because `files_touched` NEVER NAMED IT. That omission makes the derived stage list silently
# short, and the commit reports success with the edit still in the working tree. Two measured
# instances motivate this sweep: a `git mv` whose destination alone was recorded, leaving the
# rename's old-path deletions unstaged, and a companion-surface edit that no objective recorded
# at all. Sited BEFORE the completeness check so it still reports on the path that exits 6,
# matching the derived-artifact backstop's own siting rationale above.
#
# Scope is the task's DECLARED `file_scope`, re-read here straight from specs/state.json rather
# than reusing `file_scope_arr` -- that array is populated only inside the Containment
# Self-Check's own conditional and is deliberately widened there with the four fixed paths, which
# are staged unconditionally and must not be swept. Fails open and silent on any missing, empty,
# unreadable or malformed `file_scope`, exactly as the Containment Self-Check does. ---
sweep_scope_json="$(jq -r --argjson n "$task_number" \
  '.active_projects[]? | select(.project_number == $n) | .file_scope // empty' \
  specs/state.json 2>/dev/null || true)"
if [ -n "$sweep_scope_json" ] && [ "$sweep_scope_json" != "null" ] && [ "$sweep_scope_json" != "[]" ]; then
  unnamed_dirty=()
  while IFS= read -r _sw; do
    [ -n "$_sw" ] || continue
    case "$_sw" in
      specs/*|.claude/*) continue ;;
    esac
    _already_named=false
    for _ft in ${files_touched[@]+"${files_touched[@]}"}; do
      [ "$_ft" = "$_sw" ] && { _already_named=true; break; }
    done
    $_already_named && continue
    _sw_status="$(git status --porcelain -- "$_sw" 2>/dev/null || true)"
    [ -n "$_sw_status" ] && unnamed_dirty+=("$_sw")
  done < <(printf '%s' "$sweep_scope_json" | jq -r '.[]?' 2>/dev/null || true)

  if [ "${#unnamed_dirty[@]}" -gt 0 ]; then
    warn "the following declared file_scope path(s) are dirty after this phase commit but were never named in any objective's files_touched, so the derived stage list omitted them -- record them and land them with a scoped follow-up commit:"
    for _sw in "${unnamed_dirty[@]}"; do
      echo "  ${_sw}" >&2
    done
    bash "${SCRIPT_DIR}/issue-record.sh" --task "$task_number" --kind issue \
      --class "staging gap" --severity minor \
      --what-happened "After this phase commit, ${#unnamed_dirty[@]} declared file_scope path(s) remained dirty while absent from every objective's files_touched, so git-commit-phase.sh's derived stage list omitted them: ${unnamed_dirty[*]}. Detection only -- the commit itself already landed and this sweep never changes the exit code." \
      --phase implement \
      >/dev/null 2>&1 || warn "issue-record.sh call failed (non-fatal)"
  fi
fi

# --- Post-commit completeness check ---
if $run_completeness_check; then
  dirty_paths=()
  for f in "${files_touched[@]}"; do
    status_out="$(git status --porcelain -- "$f" 2>/dev/null || true)"
    [ -n "$status_out" ] && dirty_paths+=("$f")
  done

  if [ "${#dirty_paths[@]}" -gt 0 ]; then
    echo "ERROR: phase commit completeness check failed — the following files_touched path(s) are not clean against HEAD after the commit:" >&2
    for f in "${dirty_paths[@]}"; do
      echo "  ${f}" >&2
    done
    exit 6
  fi
fi

# --- Plan Linkage Self-Check exit-code override (see header "PLAN LINKAGE SELF-CHECK"
# subsection and the "EXIT-CODE MAPPING" entry for 7). Reached only when the completeness check
# above did not already exit 6 -- that exit always wins, never masked. commit_exit == 10 is
# git-commit-scoped.sh's own documented genuine-failure code; that also always wins, never
# masked. Otherwise, if either Plan Linkage signal fired, override the ordinary passthrough with
# 7; the commit itself is untouched either way -- this is observability only. ---
if $plan_linkage_fired && [ "$commit_exit" -ne 10 ]; then
  exit 7
fi

exit "$commit_exit"
