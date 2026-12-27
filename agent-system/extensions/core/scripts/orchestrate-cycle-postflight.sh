#!/usr/bin/env bash
# orchestrate-cycle-postflight.sh — Per-task postflight composer for /orchestrate (Stage A.4 of
# specs/ROADMAP.md, "The four moves per cycle"). ONE script performing everything the orchestrator
# lead does after a single dispatched agent returns, for BOTH engines (single-task Stage 5 and
# multi-task Stage MT-4 step 1 onward), emitting one compact JSON line. This is the third and
# last of the per-cycle scripts, alongside orchestrate-build-dispatch.sh (pre-dispatch) and
# orchestrate-cycle-plan.sh (dispatch-plan composition).
#
# WHY THIS SCRIPT EXISTS: single-task Stage 5 already applies two gates before trusting
# `.orchestrator-handoff.json` — an mtime staleness gate and a `dispatch_seq` identity gate (the
# only check that can discriminate a woken predecessor's late write, which always carries a
# NEWER mtime and so passes the mtime check looking exactly like an on-time report). Multi-task
# Stage MT-4 step 1 has NEITHER: it trusts the handoff whenever the file exists. Porting the gate
# pair verbatim would still leave two independently-maintained postflight bodies that can drift
# apart on everything else (status transition, artifact linking, completion-claim gating,
# defect recording). This script performs the WHOLE postflight body once, so both engines are
# structurally incapable of disagreeing.
#
# WORK performed, in order (each maps to a lettered item in this task's own dispatch WORK list):
#   (a.0) Stray-handoff sweep (Phase 7 addition — absorbed from the single-task-only
#       orchestrate-stage5-gates.sh so BOTH engines get it; see the "decide and record the
#       reasoning either way" note at this section's own call site for the decision record).
#   (a) Handoff read guarded by the mtime staleness gate (fail-closed 9999999999 default) and the
#       dispatch_seq identity gate.
#   (b) Return-meta recovery via orchestrate-recover-outcome.sh (now dispatch_seq-aware, D2).
#   (c) Phase-count corroboration via skill_corroborate_phase_counts (count-only greps).
#   (d) Dispatch-derived handoff-expectation recording (D1): an absent handoff, when this dispatch
#       expected one (the default — every caller today is a `dispatch[]` row per skill-orchestrate
#       Move 2/3, unless the caller passed `--handoff-expected false`), records one of two classes
#       discriminated on the declined return-meta recovery's `.reason`: HANDOFF_STALE_OR_ABSENT,
#       attributed to skill-orchestrate/SKILL.md, when nothing usable was produced at all
#       (META_MISSING/META_STALE/META_UNPARSEABLE, or the USAGE/exit-2 fall-through); or
#       RECOVERY_DECLINED, attributed to the dispatched agent's own file, when a
#       `.return-meta.json` exists and was read but carried a terminal marker the orchestrator
#       could not accept (STATUS_IN_PROGRESS/STATUS_NOT_SUCCESS/META_DISPATCH_SEQ_MISMATCH) — see
#       context/patterns/system-defect-discrimination.md's `RECOVERY_DECLINED` Signal A row for
#       the full rationale. A present-but-stale/mismatched handoff always records
#       HANDOFF_STALE_OR_ABSENT unconditionally, before this branch is ever reached, regardless of
#       expectation.
#       CONTEXT_EXHAUSTED bypass: a sibling arm, structurally ahead of (d)'s own discrimination
#       and modeled on the QUOTA_EXHAUSTED arm below, fires instead of (d) whenever
#       `--context-exhausted true` is passed (handoff_expected=true precondition unchanged) —
#       neither HANDOFF_STALE_OR_ABSENT nor RECOVERY_DECLINED is ever recorded for that cycle. A
#       dispatch that runs out of context mid-phase after committing most of its work has not
#       malfunctioned (context/patterns/checkpoint-before-overflow.md: exhaustion is an expected
#       event, not a failure); see that arm's own comment, below, for the full
#       bypass/divergence/disposition contract and
#       context/patterns/infra-failure-discrimination.md's new "Context-Exhaustion Class" section
#       for the discrimination this extends.
#   (e) user_decision relay: verdict=ask_user, payload relayed verbatim, status left as-is. This
#       script NEVER asks and NEVER writes .decisions.json.
#   (f) Status transition via skill_postflight_update, with the monotonic-max clamp for forced
#       phases threaded from --force-invoked. A "researched" dispatch_status additionally passes
#       a report-file gate first (report_missing/ARTIFACTS_MISSING_ON_SUCCESS, D3): a missing or
#       empty report file or .return-meta.json refuses the transition (research_gate_failed=true,
#       verdict="failed") instead of trusting the claimed success.
#       For an "implemented" dispatch whose phase-accounting gate passed, the order is: commit
#       leftover work (commit_leftover_work: reported modified_files outside the state territory
#       that still differ from HEAD), landing check, status write; the per-cycle commit at (i)
#       follows the write and carries the state files it changed. A leftover commit that did not
#       land (git-commit-scoped.sh exit 2 to 5) refuses the status write and leaves the task in
#       flight.
#   (g) Artifact link (same-type supersession) and the artifact-round advance (unconditional on
#       researched; additionally on a forced planned/implemented) — closing the multi-task gap.
#       Both skipped when the research report gate in (f) refused the transition.
#   (h) modified_files vs file_scope excursion advisory. The
#       dispatching task's own resolved task directory ($TASK_DIR, already archive-aware: it
#       resolves to specs/archive/{NNN}_{name}/ for a forced round dispatched against an archived
#       task, with no separate branching needed here) is an IMPLICIT, unconditional in-scope
#       member for this comparison only — for every task that already declares a non-empty
#       file_scope (the existing length>0 guard is untouched and still decides whether the check
#       runs at all; a task with no declared file_scope still gets no advisory). It is never
#       written back to state.json's declared file_scope.
#         RULING (whole directory, not an artifact-subdirectory allowlist): the exemption covers
#       the task's ENTIRE directory, not an enumerated reports/plans/summaries/.dispatch/dotfile
#       allowlist. Justification: parity with the commit pipeline (git-commit-scoped.sh's
#       per-phase commit), which already stages the whole task directory regardless of declared
#       file_scope — this advisory should not be stricter about a task's own tree than the thing
#       it is advising about.
#         RULING (enforcement level stays advisory, as a BLOCKING gate — a decision, not a
#       deferral): this channel is NOT promoted to a gate that REFUSES the commit, because a gate
#       sitting on a known-false-positive predicate would block correct work. PROMOTION CRITERION
#       (both halves must hold before promoting to a REFUSING gate): (a) this exemption has run
#       over the active task population for a bake-in period with zero recorded false-positive
#       advisories — coverage at the time of this ruling was ~96% of active non-abandoned tasks
#       already carrying a non-empty file_scope; AND (b) a schema check (e.g. in
#       validate-return-meta.sh) enforces that every modified_files entry is repo-relative,
#       closing the known counter-example of an agent self-reporting an ABSOLUTE modified_files
#       path, which this own-directory fix does not and cannot correct (an absolute path never
#       matches a repo-relative file_scope prefix, exemption or not — it is a distinct, deliberately
#       out-of-scope defect class). Until both (a) and (b) hold, false positives remain reachable
#       and a REFUSING gate would be unsound.
#         THIRD POSTURE, NOT GATED BY THE ABOVE CRITERION (added in a later change — see item (i)
#       below): this advisory's own verdict (excursions_json) is now ALSO consumed, unmodified, as
#       the input to item (i)'s staging filter, which DROPS a flagged path from the per-cycle
#       commit's staged set with a loud warning rather than committing it (drop-and-warn, never
#       refuse the whole commit). This is a distinct posture from the REFUSING gate the promotion
#       criterion above governs, and needs neither half of that criterion: an absolute-path
#       modified_files entry (the counter-example in (b) above) is simply dropped rather than
#       committed under "under-stage, never over-stage" (see
#       context/standards/git-staging-scope.md's "Fail-Safe Direction" section), leaving the path
#       on disk for manual review rather than blocking the dispatch. Item (h) itself remains
#       detection-only with respect to its own exit code and verdict (this comparison never
#       changes orchestrate-cycle-postflight.sh's own `verdict`/`halt` here in item (h)); it is
#       item (i), a separate downstream consumer, that acts on the verdict it computed.
#   (i) Per-task scoped commit via git-commit-scoped.sh (never a batch commit). Derives its staged
#       set from the modified_files array item (h) already parsed ($modified_files_json) rather
#       than re-reading the field independently, and checks each entry against item (h)'s own
#       excursions_json verdict.
#         RULING (drop-and-warn, never refuse): an entry item (h) flagged as an excursion is
#       DROPPED from stage_paths with a loud per-path warning rather than committed; the rest of
#       the commit proceeds unchanged. Reason: this is the only one of the three candidate
#       outcomes (drop-and-commit-the-rest / refuse the whole commit / widen file_scope) that
#       filters stage_paths upstream, inside THIS script, leaving git-commit-scoped.sh's own
#       exit-code contract (V2/V3/V5/V6/V7, exits 0/1/2/3/4) completely untouched — a dropped path
#       is simply never passed to it, so no gate there is exercised any differently than before
#       this change. It also matches git-staging-scope.md's own recorded "Under-stage, never
#       over-stage" fail-safe direction, and matches the ruling the sibling phase-commit surface
#       (general-implementation-agent.md's "Phase-Commit Containment Self-Check") independently
#       reached on the identical Containment predicate at its own layer. Refusing the whole commit
#       was rejected as converting a detection-only channel into a hard failure with no opt-out on
#       a predicate whose own promotion criterion (item (h) above) is not yet met, against every
#       fail-open precedent this codebase sets for scope/concurrency guards; widening file_scope is
#       a task-authoring decision, out of scope for this per-cycle commit step.
#         FAIL-OPEN: an absent or empty declared file_scope means item (h)'s length>0 guard never
#       runs, excursions_json stays at its '[]' default, and this filter drops nothing — a task
#       with no declared file_scope commits exactly as it did before this change existed.
#         ORDERING DEPENDENCY (load-bearing, not stylistic): this filter reads
#       $excursions_json with NO `:-` default fallback, so item (h) MUST keep running, and keep
#       setting both $modified_files_json and $excursions_json unconditionally at top level,
#       strictly BEFORE this point. A future refactor that reorders the two items, or wraps either
#       in a function without explicit threading (`declare -g` or an explicit parameter), breaks
#       this under `set -u` with a loud "unbound variable" abort rather than silently degrading to
#       "drop nothing" — deliberately, so the ordering dependency cannot regress quietly.
#         DECLINED: promoting this same filter into scripts/orchestrator-postflight.sh's Stage 9
#       (which assembles its own stage_paths the same way and has no excursion computation of its
#       own) was considered and declined — that script is confirmed ORPHANED (no live callers),
#       per skill-base.sh's own in-code notes and zero invocation sites repo-wide. A gate (or
#       filter) added to dead code is not worth the edit; recorded here as a declined work item,
#       not a silently skipped one.
#         DOES NOT COVER: an in-dispatch, mid-phase commit (general-implementation-agent.md's
#       "Phase-Commit Containment Self-Check" recipe) — this filter runs at PER-CYCLE POSTFLIGHT
#       and structurally cannot reach a phase commit, which has no postflight in scope at all. See
#       that heading for the sibling mechanism covering that surface.
#   (j) Multi-state update and per-task lock release.
#   (k) Hard-mode churn detection (originating plan's Decision 3, item 2 HARD): when --hard,
#       calls orchestrate-churn.sh with this cycle's dispatch_status/blockers/phases_completed and
#       persists an audit REQUEST (never a dispatch) to aux_pending[task] in the resolved state
#       store (`$defect_store` — the same loop-guard-file-or-multi-state-file resolution WORK (d)
#       already uses). Base-mode drift and blocker-research aux signals are recorded the same way,
#       on their own triggers, mutually exclusive with the churn signal by hard_mode. Informational
#       only: none of this changes `verdict`, `halt`, or `infra_exempt_cycle`. The NEXT cycle's
#       orchestrate-cycle-plan.sh turns a recorded aux_pending entry into an `aux_dispatch[]` row.
#   (l) Return-meta schema probe (warn-only): runs validate-return-meta.sh once against this
#       dispatch's own .return-meta.json, right after notice_prefix/attributed_path are set and
#       before (a.0), filtering its output to partial_progress-specific [FAIL] lines only — NEVER
#       gating on the validator's aggregate exit code (which would re-fire the status-vocabulary
#       check for every agent with an intentional non-canonical success vocabulary). Warns on
#       stderr and records RETURN_META_SCHEMA_VIOLATION, attributed to the dispatched agent via
#       --dispatched-agent, without touching dispatch_status/recovered/have_outcome or any
#       status-write/commit path.
#   (n) Post-task observer invocation (advisory, non-blocking): run-task-observers.sh, sited
#       AFTER (m)'s dispatch-metrics.sh call and after this script's own persisted_status read,
#       so an extension-registered observer matched on the task's topic and/or task_type (see
#       docs/guides/creating-extensions.md's Post-Task Observers section) can read this
#       dispatch's already-written issue-log and metrics records. Gated on is_live only (D5),
#       same posture as (m); the call itself is non-fatal and run-task-observers.sh always exits
#       0 and never mutates state.json, so a missing, crashing, or hanging observer can never
#       affect this script's own verdict or status transition.
#
# MUST NOT (Context Flatness Constraint and gate-integrity invariants):
#   - Read report, plan, summary, or handoff PROSE. Only named-field jq reads and count-only
#     greps against phase headings ever touch those files.
#   - Ever perform a batch commit — every commit is per-task and scoped.
#   - Weaken either the mtime gate or the dispatch_seq gate, or the fail-closed 9999999999
#     sentinel, for any caller.
#   - Ask the user (AskUserQuestion or any equivalent) — user_decision is RELAYED, never resolved
#     here. The lead asks; this script only detects and relays the payload.
#   - Move specs/state.json by any path other than update-task-status.sh / state-write.sh (both
#     reached only through the skill-base.sh helpers this script calls).
#
# Two-engine contract: single-task callers pass --loop-guard-file (the resolved defect/infra
# store is that file); multi-task callers omit it (the resolved store is the derived multi-state
# file, `<dirname STATE_FILE>/.orchestration/.orchestrator-multi-state-<session_id>.json` via the
# shared `runtime_mt_state_path()` resolver, matching orchestrate-cycle-plan.sh's own derivation
# exactly). Both stores carry `.detected_defects` with
# the identical entry shape (see skill_orchestrate_append_detected_defect's header in
# scripts/skill-base.sh), so one recording code path serves both.
#
# Dispatch-identity inputs (--dispatch-seq / --dispatch-start-ts): recorded scope decision, not
# in the originating plan's literal flag enumeration — the single-task engine has never persisted
# a per-cycle dispatch_seq/dispatch_start_ts anywhere (only the loop guard's cumulative
# dispatch_seq_counter survives across Bash invocations; the per-cycle minted value and the
# dispatch window start are threaded as orchestrator-turn-local shell variables the lead already
# holds from Stage 4, mint_dispatch_seq() and `date -u +%s`). Multi-task mode, by contrast, DOES
# persist both per-task in the multi-state file (`dispatch_seq[$t]` / `dispatch_start_ts[$t]`,
# Stage MT-1). This script therefore accepts both as OPTIONAL flags — the lead passes them
# explicitly for single-task (it already has the values in hand, exactly as it already does for
# --session/--state-file), and multi-task callers may omit them, in which case this script
# derives them from the multi-state file it already resolved. Whichever source wins, an unset
# dispatch_start_ts fails closed to 9999999999 (never trusts a handoff by default) and an unset
# dispatch_seq degrades to mtime-only discrimination with a named WARN (never a hard failure) —
# identical posture to the two gates' existing behavior and to orchestrate-recover-outcome.sh's
# own D2 addition.
#
# Usage:
#   orchestrate-cycle-postflight.sh <task_number> --session SID --state-file F --phase P \
#     --task-dir DIR --task-type TYPE --agent NAME \
#     [--plan-path PATH] [--cycle-count N] [--transport-error true|false] \
#     [--quota-exhausted true|false] [--quota-reset-hint TEXT] [--quota-model TEXT] \
#     [--quota-alternatives TEXT] [--context-exhausted true|false] \
#     [--force-invoked true|false] [--loop-guard-file PATH] [--dispatch-seq N] \
#     [--dispatch-start-ts N] [--command-suffix SUFFIX] [--handoff-expected true|false] \
#     [--alert-file PATH] [--max-infra-failures N] \
#     [--hard] [--dry-run]
#
# Output: one compact JSON line on stdout:
#   {task, phase, status, persisted_status, phases_completed, phases_total, verdict,
#    user_decision?, halt, infra_exempt_cycle, aux_signal, report_missing, note, quota_halt}
#   quota_halt: null, or {reset_hint, model, alternatives} when --quota-exhausted true fired the
#     quota classification arm this cycle (also written to mt_state_file under the same key, so
#     a multi-task caller can read it either way). See that arm's own comment for the full
#     infra-exempt, no-RECOVERY_DECLINED, pre-dispatch-status-restore contract.
#   `status` = the dispatch's own self-reported outcome, verbatim from the handoff or a recovered
#     .return-meta.json. Diagnostic and user_decision-relay use only — NEVER proof that a status
#     transition actually occurred, and may legitimately differ from `persisted_status` by design
#     (e.g. an empty-blocker "partial" that performs no transition, or a declined dispatch_seq-
#     mismatch recovery where have_outcome stayed false and this field only echoes the untrusted
#     diagnostic value).
#   `persisted_status` = state.json's actual current status for this task, read fresh at emit
#     time, independent of whether this cycle performed a transition. This is the field a
#     consumer should read when it needs the persisted truth rather than the agent's self-report.
#     Falls back to "unknown" (never an empty string) if the task row is absent or unreadable.
#   verdict ∈ ok|defer|blocked|failed|ask_user|needs_research
#   halt: true only when dispatch_status was off-schema (garbage/unrecognized) — the ONE case
#     that still means "stop the whole /orchestrate invocation" (mirrors the single-task engine's
#     historical `EXIT (partial)`). A genuine in-vocabulary verdict="failed"
#     (dispatch_status="failed") leaves halt=false — the task stays in-flight for the next cycle.
#     verdict="needs_research" (a planner-only outcome: the planner declined to write a plan and
#     is asking for a research phase, carrying `research_questions`) ALSO leaves halt=false —
#     it is a routing fork, not a failure, and must never reach the off-schema catch-all.
#   infra_exempt_cycle: true only when this cycle was exempted from the cycle_count budget by the
#     corroborated infra-failure discrimination (WORK (a)'s recovery-declined branch) — the ONE
#     case where the caller must NOT increment cycle_count. Every other verdict="defer" (partial
#     dispatch, or implemented with the completion-claim gate refused) charges a cycle normally.
#   aux_signal: null, or WORK (k)'s informational record of what (if anything) was persisted to
#     `aux_pending[task]` this cycle — {kind: "divergence-audit", target, verbatim_goal} |
#     {kind: "drift-inspection"} | {kind: "blocker-research", blocker_desc}. Never changes
#     verdict/halt/infra_exempt_cycle; the NEXT cycle's orchestrate-cycle-plan.sh is what actually
#     turns a recorded aux_pending entry into a dispatch.
#   stall_suspected: true only when phase is plan/implement AND no outcome was recovered AND this
#     task produced >=1 commit at/after dispatch_start_ts -- the abandoned-wrap-up signature. Pure
#     advisory: never changes verdict/status/failed_tasks on its own. Consumer: this script's own
#     WORK (o) block (below, after stranded_suspected) reads this field and, on a first occurrence
#     for the dispatch's current dispatch_seq, accumulates it to pending_stall_reprompt[] instead
#     of charging failed_tasks; skill-orchestrate/SKILL.md's Move 4 branch move then re-prompts
#     the dispatch once (foreground verification, close all phases, write all three artifacts)
#     before the verdict is ever accepted, so committed work is not discarded as a failure. A
#     dispatch that stalls before its first commit leaves the count at zero, so this field stays
#     false and the dispatch falls through to the ordinary no-outcome path -- correct, since a
#     dispatch with zero commits has no committed work at stake. The trigger is deliberately NOT
#     widened with an OR against a stale dispatch_seq (see docs/architecture/handoff-schema.md's
#     "Readers MUST check freshness" section): that would destroy the commit-gated conjunction's
#     only discrimination between an abandoned wrap-up and a dispatch that never did anything. See
#     the field's own block below.
#   stranded_suspected: true only when no outcome was recovered AND dispatch_start_ts is known
#     AND dispatch-strand-probe.sh's EARLY-captured verdict (captured before WORK (j) releases
#     this task's lock, since the probe reads the SAME lock state the release call clears) is
#     `stranded` -- the heartbeat-strand signature, never widened into stall_suspected's own
#     trigger (separate field, separate name, by deliberate, on-the-record ruling). NOT
#     commit-gated, unlike stall_suspected, and PHASE-AWARE (not phase-agnostic): the probe call
#     below passes `--phase "$phase"`, and for research/plan it declines the conjunction outright
#     (returns `unknown`, never `stranded`) -- both quiescence terms are structurally vacuous for
#     those two phases, so no threshold on the remaining heartbeat term could satisfy the
#     conjunction principle. A research dispatch with zero commits is therefore NOT caught HERE;
#     `orchestrate-dispatch-watchdog.sh`'s `outer_bound_reached` alert is the
#     documented fallback signal for that case instead. Pure advisory, same as
#     stall_suspected/report_missing -- this exact
#     JSON field is never rewritten by the fold-in below. Consumer: this script's own WORK (o)
#     block ORs a SEPARATE local copy of this field against the dispatch watchdog's own alert
#     file (never this field itself) into the same re-prompt predicate stall_suspected already
#     feeds, reusing the identical pending_stall_reprompt[]/stall_reprompted[] mechanism and
#     idempotency key. See context/patterns/task-lock.md's "`held-live` Interpretation Is
#     Context-Dependent, Not Universal" subsection for the full per-context contract this field's
#     producer implements.
#   report_missing: true only when phase="research" AND (no outcome was ever recovered, OR the
#     research report gate refused a claimed "researched" transition) AND no non-empty report
#     file exists for the round this dispatch was expected to produce. The lead
#     (skill-orchestrate/SKILL.md Move 3) reads this to decide whether to run
#     orchestrate-recover-message-findings.sh against this dispatch's own returned message text,
#     saving any findings the agent sent by message instead of writing its report file. Never
#     changes verdict/halt — a research report gate refusal already resolves verdict="failed" on
#     its own (see the research report gate above); this field only carries the recovery signal.
#
# Exit codes: 0 — a decision was printed on the process's original stdout (fd 3 from this
# script's own perspective after its entry-point `exec 3>&1 1>&2` — see that redirect's own
# comment below; unchanged from an ordinary caller's point of view), regardless of its verdict
# (verdicts are data, not errors — mirrors orchestrate-cycle-plan.sh's and
# orchestrate-batch-admit.sh's convention).
# 2 — usage error or a missing required collaborator (jq unavailable, skill-base.sh not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"
# Repo-declared, build-free derived-artifact staleness probe library (derived_probe_entries,
# derived_probe_output_prefixes, derived_probe_run_all) -- see
# context/standards/repo-level-declarations.md for the declaration point this backs, and this
# library's own header for the full fail-open contract. Consumed by WORK (h)'s derived-output
# exemption splice and WORK (f)'s pre-status-write blocking probe call, below.
source "${SCRIPT_DIR}/lib/derived-artifact-probe-lib.sh"
# Single canonical engine-written-state path set (engine_written_state_paths) -- see that
# library's own header for the full admission bar and consumer list. Consumed by WORK (h)'s
# engine-written-state-file splice, below; a call-site fallback there (not here) implements
# Decision 2 so a source/resolution failure never narrows today's admitted scope.
source "${SCRIPT_DIR}/lib/engine-written-state-paths-lib.sh"
# Shared, boundary-correct, trailing-slash-normalizing Containment predicate
# (containment_predicate_is_contained) -- see that library's own header for the full rule and
# consumer list. Consumed by WORK (h)'s compute_scope_excursions, below, in place of a bare
# jq startswith filter; a call-site fallback there (not here) reproduces that prior filter
# verbatim if this source fails, so a sourcing failure never narrows this site's admitted scope.
source "${SCRIPT_DIR}/lib/containment-predicate-lib.sh"
# Message-keyed attribution predicate (commit_attribution_count, commit_subject_is_attributed) --
# see that library's own header for the full contract. Consumed by the record-time `rd_stall_*`
# block and the canonical `stall_suspected` block, below.
source "${SCRIPT_DIR}/lib/commit-attribution-lib.sh"
# The state territory (BATCH_ADMISSION_STATE_TERRITORY), read by commit_leftover_work below.
# Guarded: with the library absent the territory degrades to the state directory alone.
# shellcheck source=lib/batch-admission-lib.sh disable=SC1091
[ -f "${SCRIPT_DIR}/lib/batch-admission-lib.sh" ] && source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
# OPTIONAL, same guarded-absence posture: lib/offload-run-probe-lib.sh is always co-located
# under this script's own lib/ (both core's own files), so a single `[ -f ]` guard is the
# correct form -- see that library's own header and orchestrate-dispatch-watchdog.sh's mirrored
# sourcing for the full rationale. Its absence leaves every open-offload-run append below
# silently inert (no entries appended, never a failure) -- core must not depend on the solver
# extension being loaded.
# shellcheck source=lib/offload-run-probe-lib.sh disable=SC1091
[ -f "${SCRIPT_DIR}/lib/offload-run-probe-lib.sh" ] && source "${SCRIPT_DIR}/lib/offload-run-probe-lib.sh"

# ── Structural output-channel discipline (emit direction) ──────────────────────────────────────
# Same fd-3 discipline as orchestrate-cycle-plan.sh (see that script's own header for the full
# rationale): fd 3 is dup'd from the original stdout once, here, at entry, and every subsequent
# stdout write (fd 1) — ours or any uncaptured callee's — lands on the original stderr instead.
# The sole intentional writes to fd 3 are the two final `jq -n -c` verdict emits below. This
# replaces the per-call-site `>&2` stopgaps previously carried by the four `skill_postflight_update`
# call sites, the `skill_orchestrate_propagate_completion` call, the `skill_link_artifacts` call,
# and the `git-commit-scoped.sh` call — all now redundant and removed. Command substitution
# ($(...)) is unaffected by this redirect.
exec 3>&1 1>&2

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

# ─── Shared status vocabulary library (deploy-tree-first / source-store-fallback) ──────────────
# Same dual-candidate resolution as orchestrate-recover-outcome.sh's own copy of this block (see
# that script's header for the full rationale) — a hard dependency, source-or-exit-2, never a
# silent fallback. Needed by the WORK (d) recovery-declined branch below to build a
# correctly-worded RECOVERY_DECLINED message from $RETURN_META_FORBIDDEN_STATUS(_MESSAGE) and
# $RETURN_META_SUCCESS_STATUSES rather than hand-rolling a second copy of the vocabulary.
_RETURN_META_STATUS_LIB_CANDIDATES=(
  "$PROJECT_ROOT/.claude/scripts/lib/return-meta-status-vocabulary.sh"
  "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh"
)
_RETURN_META_STATUS_LIB_FILE=""
for _candidate in "${_RETURN_META_STATUS_LIB_CANDIDATES[@]}"; do
  if [ -f "$_candidate" ]; then
    _RETURN_META_STATUS_LIB_FILE="$_candidate"
    break
  fi
done
if [ -z "$_RETURN_META_STATUS_LIB_FILE" ]; then
  echo "ERROR: orchestrate-cycle-postflight.sh: shared library return-meta-status-vocabulary.sh not found at any of:" >&2
  for _candidate in "${_RETURN_META_STATUS_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
# shellcheck disable=SC1090
. "$_RETURN_META_STATUS_LIB_FILE"

# _record_open_offload_runs <task_number> -- called at every one of this script's three
# death/stall/strand classification sites (quota-dead, stall-suspected, strand-suspected) to
# name a still-running rented machine in the conclusion (D5: advisory only, never a verdict
# input -- appends to `.open_offload_runs`, touches nothing else). A no-op (silent, zero
# appends) when the probe library never resolved, or this session owns no open run at all --
# core must not depend on the solver extension being loaded.
#
# takeover_command is computed HERE, at call time, rather than hardcoded: probed for a
# `--attach`/`--fetch` flag on solver-offload-run.sh/solver-offload-reap.sh via `grep -q --`,
# measured ABSENT in both scripts at plan-authoring time, so today this always resolves to the
# destructive `solver-offload-reap.sh <run_id>` form with an explicit caveat. Neither form is a
# permanent fixture string -- once #870 lands a non-destructive `--attach`/`--fetch` flag, this
# probe flips to naming it instead, with no further edit needed here.
_record_open_offload_runs() {
  local tnum="$1"
  command -v offload_probe_open_runs_owned >/dev/null 2>&1 || return 0
  local run_json
  while IFS= read -r run_json; do
    [ -n "$run_json" ] || continue
    local run_id provider server_type hourly_usd
    run_id="$(jq -r '.run_id // empty' <<<"$run_json" 2>/dev/null)"
    provider="$(jq -r '.provider // empty' <<<"$run_json" 2>/dev/null)"
    server_type="$(jq -r '.server_type // empty' <<<"$run_json" 2>/dev/null)"
    hourly_usd="$(jq -r 'if .hourly_usd == null then "" else (.hourly_usd | tostring) end' <<<"$run_json" 2>/dev/null)"
    [ -n "$run_id" ] || continue

    local run_sh="${SCRIPT_DIR}/solver-offload-run.sh" reap_sh="${SCRIPT_DIR}/solver-offload-reap.sh"
    local takeover_command
    if { [ -f "$run_sh" ] && grep -q -- '--attach' "$run_sh" 2>/dev/null; } \
       || { [ -f "$reap_sh" ] && grep -q -- '--fetch' "$reap_sh" 2>/dev/null; }; then
      takeover_command="bash .claude/scripts/solver-offload-run.sh --attach ${run_id}"
    else
      takeover_command="bash .claude/scripts/solver-offload-reap.sh ${run_id}  # DESTRUCTIVE: destroys whatever has not already been retrieved from this run"
    fi

    if is_live; then
      skill_orchestrate_append_open_offload_run "$defect_store" "$notice_prefix" "$tnum" \
        "$run_id" "$provider" "$server_type" "$hourly_usd" "$takeover_command"
    else
      echo "${notice_prefix} [dry-run] would record open_offload_runs entry for run '${run_id}' (task ${tnum}) -- no write performed." >&2
    fi
  done < <(offload_probe_open_runs_owned 2>/dev/null)
}

usage() {
  cat <<'USAGE'
Usage: orchestrate-cycle-postflight.sh <task_number> --session SID --state-file F --phase P \
         --task-dir DIR --task-type TYPE --agent NAME \
         [--plan-path PATH] [--cycle-count N] [--transport-error true|false] \
         [--quota-exhausted true|false] [--quota-reset-hint TEXT] [--quota-model TEXT] \
         [--quota-alternatives TEXT] \
         [--force-invoked true|false] [--loop-guard-file PATH] [--dispatch-seq N] \
         [--dispatch-start-ts N] [--command-suffix SUFFIX] [--handoff-expected true|false] \
         [--alert-file PATH] [--max-infra-failures N] \
         [--hard] [--dry-run]
USAGE
}

# ─── Flag parsing (shape copied from orchestrate-cycle-plan.sh) ────────────────────────────────
task_number=""
session_id=""
state_file_arg=""
phase=""
task_dir_arg=""
plan_path=""
task_type=""
agent_name=""
cycle_count="0"
transport_error="false"
quota_exhausted="false"
quota_reset_hint=""
quota_model=""
quota_alternatives=""
context_exhausted="false"
force_invoked="false"
loop_guard_file=""
dispatch_seq_flag=""
dispatch_start_ts_flag=""
command_suffix=""
hard_mode="false"
dry_run="false"
handoff_expected="true"
alert_file=""
max_infra_failures="3"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --state-file) state_file_arg="${2:-}"; shift 2 ;;
    --phase) phase="${2:-}"; shift 2 ;;
    --task-dir) task_dir_arg="${2:-}"; shift 2 ;;
    --plan-path) plan_path="${2:-}"; shift 2 ;;
    --task-type) task_type="${2:-}"; shift 2 ;;
    --agent) agent_name="${2:-}"; shift 2 ;;
    --cycle-count) cycle_count="${2:-0}"; shift 2 ;;
    --transport-error) transport_error="${2:-false}"; shift 2 ;;
    --quota-exhausted) quota_exhausted="${2:-false}"; shift 2 ;;
    --quota-reset-hint) quota_reset_hint="${2:-}"; shift 2 ;;
    --quota-model) quota_model="${2:-}"; shift 2 ;;
    --quota-alternatives) quota_alternatives="${2:-}"; shift 2 ;;
    --context-exhausted) context_exhausted="${2:-false}"; shift 2 ;;
    --force-invoked) force_invoked="${2:-false}"; shift 2 ;;
    --loop-guard-file) loop_guard_file="${2:-}"; shift 2 ;;
    --dispatch-seq) dispatch_seq_flag="${2:-}"; shift 2 ;;
    --dispatch-start-ts) dispatch_start_ts_flag="${2:-}"; shift 2 ;;
    --command-suffix) command_suffix="${2:-}"; shift 2 ;;
    --handoff-expected) handoff_expected="${2:-true}"; shift 2 ;;
    --alert-file) alert_file="${2:-}"; shift 2 ;;
    --max-infra-failures) max_infra_failures="${2:-3}"; shift 2 ;;
    --hard) hard_mode="true"; shift ;;
    --dry-run) dry_run="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    --*)
      echo "ERROR: orchestrate-cycle-postflight.sh: unrecognized flag: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -z "$task_number" ]; then
        task_number="$1"
      else
        echo "ERROR: orchestrate-cycle-postflight.sh: unexpected extra positional argument: $1" >&2
        usage >&2
        exit 2
      fi
      shift
      ;;
  esac
done

if [ -z "$task_number" ] || [ -z "$session_id" ] || [ -z "$state_file_arg" ] || \
   [ -z "$phase" ] || [ -z "$task_dir_arg" ] || [ -z "$task_type" ] || [ -z "$agent_name" ]; then
  echo "ERROR: orchestrate-cycle-postflight.sh: <task_number>, --session, --state-file, --phase, --task-dir, --task-type, and --agent are all required." >&2
  usage >&2
  exit 2
fi

case "$task_number" in
  ''|*[!0-9]*)
    echo "ERROR: orchestrate-cycle-postflight.sh: '$task_number' is not a non-negative integer task_number." >&2
    exit 2
    ;;
esac

case "$phase" in
  research|plan|implement) ;;
  *)
    echo "ERROR: orchestrate-cycle-postflight.sh: --phase must be one of research|plan|implement, got '$phase'." >&2
    exit 2
    ;;
esac

case "$handoff_expected" in
  true|false) ;;
  *)
    echo "ERROR: orchestrate-cycle-postflight.sh: --handoff-expected must be 'true' or 'false', got '$handoff_expected'." >&2
    exit 2
    ;;
esac

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: orchestrate-cycle-postflight.sh: jq is not available." >&2
  exit 2
fi

case "$state_file_arg" in
  /*) STATE_FILE="$state_file_arg" ;;
  *) STATE_FILE="$PROJECT_ROOT/$state_file_arg" ;;
esac

case "$task_dir_arg" in
  /*) TASK_DIR="$task_dir_arg" ;;
  *) TASK_DIR="$PROJECT_ROOT/$task_dir_arg" ;;
esac

# shellcheck disable=SC1090
if [ -f ".claude/scripts/skill-base.sh" ]; then
  . .claude/scripts/skill-base.sh
elif [ -f "${PROJECT_ROOT}/.claude/scripts/skill-base.sh" ]; then
  . "${PROJECT_ROOT}/.claude/scripts/skill-base.sh"
elif [ -f "${SCRIPT_DIR}/skill-base.sh" ]; then
  . "${SCRIPT_DIR}/skill-base.sh"
else
  echo "ERROR: orchestrate-cycle-postflight.sh: could not locate skill-base.sh." >&2
  exit 2
fi

# task_number/cycle_count are read AMBIENT by skill_orchestrate_append_detected_defect (matching
# orchestrate-stage5-gates.sh's own contract) — export them into this process's own scope.
export task_number cycle_count

# ─── Multi-state path derivation (byte-identical to orchestrate-cycle-plan.sh) ─────────────────
mt_state_file="$(runtime_mt_state_path "$(dirname "$STATE_FILE")" "$session_id")"
mkdir -p "$(dirname "$mt_state_file")"

# ─── Resolved defect/infra store: loop guard (single-task) or multi-state file (multi-task) ────
if [ -n "$loop_guard_file" ]; then
  defect_store="$loop_guard_file"
else
  defect_store="$mt_state_file"
fi

if [ ! -f "$defect_store" ]; then
  echo "ERROR: orchestrate-cycle-postflight.sh: resolved defect store not found at $defect_store (loop guard or multi-state file must already exist — it is initialized by the caller before this script ever runs)." >&2
  exit 2
fi

# ─── Dispatch-identity resolution (recorded scope decision — see header) ───────────────────────
if [ -n "$dispatch_start_ts_flag" ]; then
  dispatch_start_ts="$dispatch_start_ts_flag"
elif [ -z "$loop_guard_file" ] && [ -f "$mt_state_file" ]; then
  dispatch_start_ts=$(jq -r --arg t "$task_number" '.dispatch_start_ts[$t] // empty' "$mt_state_file" 2>/dev/null)
fi
dispatch_start_ts="${dispatch_start_ts:-9999999999}"

if [ -n "$dispatch_seq_flag" ]; then
  expected_dispatch_seq="$dispatch_seq_flag"
elif [ -z "$loop_guard_file" ] && [ -f "$mt_state_file" ]; then
  expected_dispatch_seq=$(jq -r --arg t "$task_number" '.dispatch_seq[$t] // empty' "$mt_state_file" 2>/dev/null)
fi
expected_dispatch_seq="${expected_dispatch_seq:-}"

# is_live: false under --dry-run. Gates EVERY mutating call in this script (defect recording,
# status transition, artifact link, round advance, commit, multi-state update, lock release) —
# per this script's own --dry-run contract ("identical decision output, zero side effects").
# Read-only calls (orchestrate-recover-outcome.sh, skill_corroborate_phase_counts' count-only
# greps) are NOT gated — they never mutate anything regardless of dry_run.
#
# KNOWN, DELIBERATE EXCEPTION: skill_gate_completion_claim (scripts/skill-base.sh) makes its own
# internal, non-fatal, best-effort system-defect-record.sh call in its Case 3/3 refuse branch.
# That call is NOT gated by is_live, because skill_gate_completion_claim is a shared decision
# function this script does not own or duplicate — skipping the call entirely under --dry-run
# would also lose the allow/refuse decision the output JSON's implemented_gate_passed field
# needs. This is a narrow, named, non-blocking side effect (a defect-log entry, not a state
# mutation) and is recorded here rather than silently overreaching into shared code.
is_live() { [ "$dry_run" != "true" ]; }

# ─── Dispatch-end heartbeat pulse (Piece 1, Phase 2 of the honest-session-liveness task) ──────
# Mirrors orchestrate-build-dispatch.sh's dispatch-start pulse at this always-run postflight
# boundary, labelled "dispatch-end" so the two pulse sources stay separable from real phase
# numbers and from each other in .agent-logs/heartbeat-trace.log. Gated by is_live, matching
# every other mutating call in this script (a heartbeat refresh is a side effect, not a
# decision input) -- --dry-run therefore produces zero pulse writes, consistent with its own
# documented contract. Never blocks, never writes to stdout, never affects this script's exit
# code -- see context/patterns/task-lock.md's "Heartbeat Coverage Is Per-Caller, Not Repo-Wide"
# section and scripts/lib/phase-heartbeat-lib.sh's own header comment.
if is_live; then
  hb_lib_candidates=(
    "${PROJECT_ROOT}/.claude/scripts/lib/phase-heartbeat-lib.sh"
    "${PROJECT_ROOT}/agent-system/extensions/core/scripts/lib/phase-heartbeat-lib.sh"
  )
  for _hb_candidate in "${hb_lib_candidates[@]}"; do
    if [ -f "$_hb_candidate" ]; then
      # shellcheck disable=SC1090
      . "$_hb_candidate"
      break
    fi
  done
  if [ -z "${PHASE_HEARTBEAT_DISABLE:-}" ] && declare -f phase_heartbeat_pulse >/dev/null 2>&1; then
    phase_heartbeat_pulse "$PROJECT_ROOT" "$TASK_DIR" "$task_number" "dispatch-end" "$session_id" >/dev/null || true
  fi
fi

handoff_file="${TASK_DIR}/.orchestrator-handoff.json"
notice_prefix="[orchestrate]"
attributed_path="agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"
detecting_site_prefix="skill-orchestrate/SKILL.md"

# ─── WORK (l): return-meta schema probe (warn-only, partial_progress-output-gated) ─────────────
# Runs once, early, unconditionally — not duplicated inside the handoff-present/handoff-absent
# branches below. Silent when this dispatch wrote nothing at all (a separate case handled
# elsewhere in this script). Uses a probe-local variable name (rm_meta_file) rather than
# meta_file, which is computed later in the absent-handoff branch — this does not disturb that
# hoisting.
#
# CRITICAL: filters to partial_progress-specific [FAIL] lines only. NEVER branches on the
# validator's aggregate exit code. The status-vocabulary false positive this filter used to guard
# against (every agent with an intentional non-canonical success vocabulary -- legal-analysis-
# agent's "consulted", slidev-assembly-agent's "assembled", every filetypes/* vocabulary --
# re-firing Check 2 and manufacturing continuous noise against agents behaving exactly as
# designed) is now RESOLVED: validate-return-meta.sh's Check 2 accepts any value an extension has
# registered in its own manifest.json under return_meta_terminal_statuses (the two-tier
# vocabulary in return-meta-status-vocabulary.sh), so those agents' aggregate exit code is clean
# on their own merit. This filter stays scoped to partial_progress regardless: broadening it to
# the aggregate exit code would newly surface every OTHER check's output as warn-noise here too,
# which is an independent reason this probe stays scoped to the one schema family it advertises
# (WORK (l): return-meta schema probe), not a status-vocabulary workaround.
rm_meta_file="${TASK_DIR}/.return-meta.json"
if [ -f "$rm_meta_file" ]; then
  rm_validate_output=$(bash "${SCRIPT_DIR}/validate-return-meta.sh" "$rm_meta_file" 2>&1 || true)
  rm_partial_progress_fails=$(echo "$rm_validate_output" | grep -E '\[FAIL\].*partial_progress' || true)
  if [ -n "$rm_partial_progress_fails" ]; then
    echo "${notice_prefix} WARN: .return-meta.json for agent '${agent_name}' violates the partial_progress schema — ${rm_partial_progress_fails} — the dispatch still completes; this is advisory only." >&2
    if is_live; then
      rm_schema_record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
        --defect-class RETURN_META_SCHEMA_VIOLATION \
        --detecting-site "${detecting_site_prefix}:cycle-postflight-return-meta-schema" \
        --task "$task_number" --session "$session_id" \
        --message "$rm_partial_progress_fails" \
        --dispatched-agent "$agent_name" \
        --attributed-path-fallback "$attributed_path" \
        ) || echo "Note: system-defect recording failed (non-fatal)" >&2
      # Local agent-name -> agent-file resolver, mirroring the RECOVERY_DECLINED block's own
      # nullglob verbatim, falling back to $attributed_path (skill-orchestrate/SKILL.md) when
      # unresolved.
      rm_schema_agent_path="$attributed_path"
      shopt -s nullglob
      _rm_schema_agent_matches=("$PROJECT_ROOT"/agent-system/extensions/*/agents/"${agent_name}.md")
      shopt -u nullglob
      if [ "${#_rm_schema_agent_matches[@]}" -gt 0 ] && [ -f "${_rm_schema_agent_matches[0]}" ]; then
        rm_schema_agent_path="${_rm_schema_agent_matches[0]#"$PROJECT_ROOT"/}"
      fi
      skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
        "RETURN_META_SCHEMA_VIOLATION" "$rm_schema_agent_path" \
        "${detecting_site_prefix}:cycle-postflight-return-meta-schema" \
        "$rm_partial_progress_fails" \
        "$rm_schema_record_result"
    else
      echo "${notice_prefix} [dry-run] would record RETURN_META_SCHEMA_VIOLATION (partial_progress schema violation) — no write performed." >&2
    fi
  fi
fi

# Quota status-restore pre-image: read BEFORE the unconditional pending_dispatch clear below,
# because --clear-pending's own output only ever returns the CLEARED value, never the prior one.
# Read-only; never mutates .orchestrator-loop-guard. Engine-agnostic by the same reasoning as the
# clear itself (targets the durable per-task file, not mt_state_file). Empty when absent (no
# dispatch was ever recorded pending) — the quota arm below (ahead of the decline_reason switch)
# treats an empty pending_prior_status as "no pre-image available" and leaves status untouched.
pending_loop_guard_file="${TASK_DIR}/.orchestrator-loop-guard"
pending_prior_status=""
pending_prior_last_updated=""
pending_prior_session_id=""
pending_dispatch_present="false"
if [ -f "$pending_loop_guard_file" ]; then
  _pending_dispatch_json=$(jq -c '.pending_dispatch // null' "$pending_loop_guard_file" 2>/dev/null) || _pending_dispatch_json="null"
  if [ "$_pending_dispatch_json" != "null" ] && [ -n "$_pending_dispatch_json" ]; then
    pending_dispatch_present="true"
    pending_prior_status=$(echo "$_pending_dispatch_json" | jq -r '.prior_status // ""' 2>/dev/null) || pending_prior_status=""
    pending_prior_last_updated=$(echo "$_pending_dispatch_json" | jq -r '.prior_last_updated // ""' 2>/dev/null) || pending_prior_last_updated=""
    pending_prior_session_id=$(echo "$_pending_dispatch_json" | jq -r '.prior_session_id // ""' 2>/dev/null) || pending_prior_session_id=""
  fi
fi

# Item (b), durable cross-invocation ledger: clear pending_dispatch unconditionally, on ANY
# postflight outcome (success, failure, defer, off-schema — all count), for BOTH engines
# uniformly (only orchestrate-cycle-plan.sh's multi-task path writes it today, via
# orchestrate-loop-guard-init.sh --record-pending, but clearing is engine-agnostic since it
# targets the durable per-task ${TASK_DIR}/.orchestrator-loop-guard file, not the ephemeral
# mt_state_file). Reaching postflight at all — this call, right now — is proof the composition
# that recorded it was consumed, so the NEXT orchestrate-cycle-plan.sh composition for this task
# can never mistake this now-consumed dispatch for an unconsumed one to replay. Run BEFORE any
# other write below, matching Decision (b)'s "first state write" placement in the multi-task
# `is_live` block for its plan_cache counterpart. `--clear-pending` is itself a safe no-op when
# nothing was ever recorded, so this never errors on an ordinary dispatch with no pending ledger
# entry. Gated on is_live: a --dry-run postflight performs no writes at all, matching every other
# mutation in this script.
if is_live; then
  bash "${SCRIPT_DIR}/orchestrate-loop-guard-init.sh" --clear-pending "$TASK_DIR" >/dev/null 2>&1 || true
fi

# ─── WORK (a.0): stray-handoff sweep (both engines, by construction) ───────────────────────────
# Historically single-task-only (orchestrate-stage5-gates.sh, called only from single-task
# Stage 5). A mechanism-agnostic backstop for a handoff written outside its task directory (the
# validate-handoff-location.sh PostToolUse hook cannot see a Bash-redirect write). Bounded to two
# exact paths (repo root, specs/), never a recursive find. Decided here, at Phase 7 cutover time
# (the originating dispatch left this as an open "decide and record the reasoning either way"
# question): absorbed into this ONE script rather than either (a) left single-task-only via a
# separate orchestrate-stage5-gates.sh call bolted onto both call sites, or (b) dropped
# entirely for multi-task's sake. Run unconditionally, every call, exactly like the pre-dedup
# inline code and the old orchestrate-stage5-gates.sh's own "always run" placement — never gated
# on handoff_stale, since a stray file sits OUTSIDE handoff_file and this check does not touch
# handoff_file at all.
for stray in "${PROJECT_ROOT}/.orchestrator-handoff.json" "${PROJECT_ROOT}/specs/.orchestrator-handoff.json"; do
  if [ -e "$stray" ]; then
    echo "${notice_prefix} ERROR: STRAY HANDOFF at $stray — a writer produced the handoff outside its task directory." >&2
    echo "${notice_prefix} The correct destination is $handoff_file." >&2
    if is_live; then
      record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
        --defect-class HANDOFF_MISLOCATED \
        --detecting-site "${detecting_site_prefix}:cycle-postflight-stray-handoff" \
        --task "$task_number" --session "$session_id" \
        --message "stray handoff found at $stray, outside its task directory" \
        --attributed-path "$attributed_path" \
        --extra-detail-json "$(jq -c -n --arg stray "$stray" '{stray_path: $stray}')" \
        ) || echo "Note: system-defect recording failed (non-fatal)" >&2
      skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
        "HANDOFF_MISLOCATED" "$attributed_path" \
        "${detecting_site_prefix}:cycle-postflight-stray-handoff" \
        "stray handoff found at $stray, outside its task directory" \
        "$record_result"
      mv "$stray" "${TASK_DIR}/.stray-handoff-$(date -u +%s).json" 2>/dev/null \
        && echo "${notice_prefix} Stray moved into ${TASK_DIR}/ for inspection." >&2 \
        || echo "${notice_prefix} WARNING: could not move stray aside; remove it manually before the next cycle." >&2
    else
      echo "${notice_prefix} [dry-run] would record HANDOFF_MISLOCATED and move the stray handoff aside — no write performed." >&2
    fi
  fi
done

# ─── WORK (a): Handoff read guarded by both gates ──────────────────────────────────────────────
# pending_defect_*: captures a stale-mtime or dispatch_seq-mismatch defect at DETECTION time
# without recording it yet. The record itself is deferred until WORK (b)'s recovery probe below
# has run: a `recovered=true` outcome clears these and emits a suppression NOTE instead (the
# leftover handoff is the expected inter-cycle state, not a writer fault — see this script's
# record-after-recovery principle, mirroring the absent-handoff arm's own long-standing
# discipline); a `recovered=false` outcome emits exactly this captured record, unchanged in
# class/site/message/path from what used to be recorded eagerly here. At most one of the two
# gates below can populate these (the mismatch gate is guarded by
# `[ "$handoff_stale" != "true" ]`, unreachable once the mtime gate has already fired).
pending_defect_class=""
pending_defect_site=""
pending_defect_message=""
pending_defect_attributed_path=""
handoff_stale=false
if [ -f "$handoff_file" ]; then
  handoff_mtime=$(stat -c %Y "$handoff_file" 2>/dev/null || stat -f %m "$handoff_file" 2>/dev/null || echo 0)
  if [ "$handoff_mtime" -lt "$dispatch_start_ts" ]; then
    handoff_stale=true
    echo "${notice_prefix} ERROR: STALE HANDOFF — $handoff_file has mtime $handoff_mtime, older than this dispatch window ($dispatch_start_ts)." >&2
    echo "${notice_prefix} This dispatch did not write it. Treating as a missing handoff, not a successful read." >&2
    # Captured, not recorded yet — see this block's own header comment above. Recording is
    # deferred until WORK (b)'s recovery probe below has run and declined; a recovered=true
    # outcome suppresses this entirely instead.
    pending_defect_class="HANDOFF_STALE_OR_ABSENT"
    pending_defect_site="${detecting_site_prefix}:cycle-postflight-stale-handoff"
    pending_defect_message="handoff mtime $handoff_mtime predates this dispatch window ($dispatch_start_ts)"
    pending_defect_attributed_path="$attributed_path"
  fi
fi

if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]; then
  handoff_dispatch_seq=$(jq -r '.dispatch_seq // empty' "$handoff_file" 2>/dev/null)
  if [ -z "$handoff_dispatch_seq" ]; then
    echo "${notice_prefix} WARN: handoff has no dispatch_seq field — writer predates or omits the dispatch_seq contract; degrading to mtime-only discrimination." >&2
  elif [ -n "$expected_dispatch_seq" ] && [ "$handoff_dispatch_seq" != "$expected_dispatch_seq" ]; then
    handoff_stale=true
    # Direction matters for attribution. "older" (handoff_dispatch_seq < expected_dispatch_seq)
    # is a still-live predecessor's late write or a stale copy — genuine staleness, and the
    # existing skill-orchestrate/SKILL.md attribution is correct because that skill only READS
    # the already-minted value back out (orchestrate-cycle-plan.sh:138-adjacent). "newer"
    # (handoff_dispatch_seq > expected_dispatch_seq) can only mean this dispatch was composed
    # with a seq this cycle's own mint never produced: a composition/minting-side authoring
    # fault at the sole minting site, orchestrate-cycle-plan.sh — not a stale predecessor
    # artifact, so it is attributed there instead. Guard both operands against non-numeric
    # input (the `case ... in ''|*[!0-9]*)` idiom already used for partial_blocker_count near
    # :949); default to "older" on any non-numeric input — never error, never misattribute.
    seq_direction="older"
    case "$handoff_dispatch_seq" in ''|*[!0-9]*) ;; *)
      case "$expected_dispatch_seq" in ''|*[!0-9]*) ;; *)
        [ "$handoff_dispatch_seq" -gt "$expected_dispatch_seq" ] && seq_direction="newer" ;;
      esac ;;
    esac
    if [ "$seq_direction" = "newer" ]; then
      # Branch-local only — :366's shared $attributed_path is never mutated, so the mtime arm
      # above is untouched.
      mismatch_attributed_path="agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"
      mismatch_site="${detecting_site_prefix}:cycle-postflight-dispatch-seq-mismatch-newer"
      mismatch_detail="handoff dispatch_seq=$handoff_dispatch_seq is NEWER than this cycle's minted dispatch_seq=${expected_dispatch_seq} — this dispatch was composed with a seq this cycle's own mint never produced: a composition/minting-side authoring fault, not a stale predecessor artifact"
      echo "${notice_prefix} ERROR: DISPATCH_SEQ MISMATCH (newer) — handoff carries dispatch_seq=$handoff_dispatch_seq, this cycle minted dispatch_seq=${expected_dispatch_seq}. The handoff is NEWER than what this cycle minted — a composition/minting-side authoring fault at orchestrate-cycle-plan.sh, not a stale predecessor write. Treating as missing." >&2
    else
      mismatch_attributed_path="$attributed_path"
      mismatch_site="${detecting_site_prefix}:cycle-postflight-dispatch-seq-mismatch"
      mismatch_detail="handoff dispatch_seq=$handoff_dispatch_seq does not match this cycle's minted dispatch_seq=${expected_dispatch_seq}"
      echo "${notice_prefix} ERROR: DISPATCH_SEQ MISMATCH (older) — handoff carries dispatch_seq=$handoff_dispatch_seq, this cycle minted dispatch_seq=${expected_dispatch_seq}. This handoff was NOT written by the current dispatch (a still-live predecessor's late write, or a stale copy) — treating as missing." >&2
    fi
    # Captured, not recorded yet — same deferral as the mtime gate above. This gate is
    # unreachable once the mtime gate has already set handoff_stale=true (guarded by
    # `[ "$handoff_stale" != "true" ]` on this whole block), so at most one of the two gates ever
    # populates pending_defect_*.
    pending_defect_class="HANDOFF_STALE_OR_ABSENT"
    pending_defect_site="$mismatch_site"
    pending_defect_message="$mismatch_detail"
    pending_defect_attributed_path="$mismatch_attributed_path"
  elif [ -n "$expected_dispatch_seq" ]; then
    echo "${notice_prefix} dispatch_seq match ($handoff_dispatch_seq) — handoff confirmed as this dispatch's own report." >&2
  fi
fi

# ─── D1: dispatch-derived handoff expectation (no agent-name list) ─────────────────────────────
# Writer expectation is derived from the DISPATCH, not from an agent-name allowlist. The default
# is `--handoff-expected true`: every caller of this script today is a `dispatch[]` row (never an
# `aux_dispatch[]` row — skill-orchestrate/SKILL.md Move 3 loops `dispatch[]` only), and Move 2
# supplies `handoff_path` to every such row, so every dispatch that reaches this script is, by
# construction, handoff-expected. `--handoff-expected false` is the explicit, narrow opt-out for
# a caller that knows its dispatch is not one (e.g. a future aux path that starts reaching
# postflight). There is no agent-name list to widen or fall behind the agent roster — this
# predicate is self-maintaining as agents and extensions are added.

have_outcome=false
recovered=false
dispatch_status=""
dispatch_summary=""
phases_completed=0
phases_total=0
plan_markers_verified=""
artifact_path=""
artifact_type=""
artifact_summary=""
infra_exempt_cycle=false
quota_halt_json="null"

if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]; then
  # ─── Handoff-present path ─────────────────────────────────────────────────────────────────────
  handoff=$(cat "$handoff_file")
  dispatch_status=$(echo "$handoff" | jq -r '.status // ""')
  dispatch_summary=$(echo "$handoff" | jq -r '.summary // ""')
  phases_completed=$(echo "$handoff" | jq -r '.phases_completed // 0')
  phases_total=$(echo "$handoff" | jq -r '.phases_total // 0')
  plan_markers_verified=$(echo "$handoff" | jq -r '.plan_markers_verified // "absent"')
  artifact_path=$(echo "$handoff" | jq -r '.artifacts[0].path // ""')
  artifact_type=$(echo "$handoff" | jq -r '.artifacts[0].type // ""')
  artifact_summary=$(echo "$handoff" | jq -r '.artifacts[0].summary // ""')
  echo "${notice_prefix} Dispatch result: $dispatch_status — $dispatch_summary" >&2
  [ "$phases_total" -gt 0 ] && echo "${notice_prefix} Phase progress: $phases_completed/$phases_total" >&2

  # ── WORK: handoff schema validation, durable trace (handoff-present branch, every phase) ──────
  # Replaces the discarded `|| true` call formerly inside skill_corroborate_phase_counts (see that
  # function's own header comment) -- runs here instead so EVERY handoff-writing phase is covered,
  # not only dispatch_status == "implemented". Resolution mirrors
  # skill_corroborate_phase_counts's own _cpc_lib_candidates idiom (deploy-tree-first cwd-relative
  # candidate, then a source-store-fallback sibling of this script's own location) rather than
  # hardcoding .claude/scripts/validate-handoff.sh, so a source-store-only checkout does not
  # record a false failure from exit 127.
  #
  # NON-GATING, by construction: this block never assigns dispatch_status, never sets
  # handoff_stale, and never influences this script's own exit code or the completion-claim gate
  # (skill_gate_completion_claim, called later, reads none of this block's locals). It is a
  # recorder, not a gate -- independent of the completion-deploy gate elsewhere in the cycle.
  _hv_candidates=(
    ".claude/scripts/validate-handoff.sh"
    "${SCRIPT_DIR}/validate-handoff.sh"
  )
  _hv_validator=""
  for _hv_candidate in "${_hv_candidates[@]}"; do
    if [ -f "$_hv_candidate" ]; then
      _hv_validator="$_hv_candidate"
      break
    fi
  done
  if [ -n "$_hv_validator" ]; then
    hv_output=$(bash "$_hv_validator" "$handoff_file" 2>&1)
    hv_exit=$?
    echo "$hv_output" >&2
    if [ "$hv_exit" -ne 0 ]; then
      echo "${notice_prefix} ERROR: HANDOFF VALIDATION FAILED — $handoff_file fails validate-handoff.sh's required-field checks; see the validator output above." >&2
      # Cheap to derive: strip ANSI color codes, then the [FAIL] lines' own text. Omit the flag
      # (never guess) when nothing parses out.
      hv_fail_fields=$(printf '%s\n' "$hv_output" | sed -E 's/\x1b\[[0-9;]*m//g' \
        | grep -E '^\[FAIL\]' | sed -E 's/^\[FAIL\] //' \
        | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null)
      hv_extra_detail_args=()
      if [ -n "$hv_fail_fields" ] && [ "$hv_fail_fields" != "[]" ]; then
        hv_extra_detail_args=(--extra-detail-json "{\"failing_fields\":${hv_fail_fields}}")
      fi
      if is_live; then
        hv_record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
          --defect-class HANDOFF_VALIDATION_FAILED \
          --detecting-site "${detecting_site_prefix}:cycle-postflight-handoff-validation" \
          --task "$task_number" --session "$session_id" \
          --message "handoff at $handoff_file failed validate-handoff.sh's required-field checks" \
          --dispatched-agent "$agent_name" \
          --attributed-path-fallback "$attributed_path" \
          "${hv_extra_detail_args[@]}" \
          ) || echo "Note: system-defect recording failed (non-fatal)" >&2
        # Local agent-name -> agent-file resolver, mirroring the return-meta schema probe block's
        # own nullglob verbatim, falling back to $attributed_path (skill-orchestrate/SKILL.md)
        # when unresolved.
        hv_agent_path="$attributed_path"
        shopt -s nullglob
        _hv_agent_matches=("$PROJECT_ROOT"/agent-system/extensions/*/agents/"${agent_name}.md")
        shopt -u nullglob
        if [ "${#_hv_agent_matches[@]}" -gt 0 ] && [ -f "${_hv_agent_matches[0]}" ]; then
          hv_agent_path="${_hv_agent_matches[0]#"$PROJECT_ROOT"/}"
        fi
        skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
          "HANDOFF_VALIDATION_FAILED" "$hv_agent_path" \
          "${detecting_site_prefix}:cycle-postflight-handoff-validation" \
          "handoff at $handoff_file failed validate-handoff.sh's required-field checks" \
          "$hv_record_result"
      else
        echo "${notice_prefix} [dry-run] would record HANDOFF_VALIDATION_FAILED — no write performed." >&2
      fi
    fi
  fi

  # ── WORK (c): evidence corroboration (handoff-present branch), D3/D4 precondition ─────────────
  # Widened from the original `phases_total -eq 0` ALONE (the Case 3 shape) to
  # `dispatch_status = "implemented"` alone, so a Case 1 shape (phases_total > 0 but
  # phases_completed < phases_total -- e.g. a branched plan whose gate-skipped phases are marked
  # `[COMPLETED WITH EXCLUSIONS]` but whose handoff still reports a bare shortfall like 4/7) also
  # reaches skill_corroborate_phase_counts, not only the original phases_total==0 shape. This is
  # what lets a plan's own markers supply completion evidence the handoff understated -- see
  # context/standards/status-markers.md's "Decision gates and contingency branches" subsection.
  #
  # The overwrite below is gated on plan_markers_verified == "true", never unconditional: parse
  # cpc_line into locals FIRST, then only assign phases_completed/phases_total/
  # plan_markers_verified when corroboration actually succeeded. skill_corroborate_phase_counts
  # returns phases_completed=0 phases_total=0 on EVERY non-corroborating branch (missing plan,
  # unreadable plan, disputed heading, etc.) -- an unconditional overwrite under this widened
  # trigger would zero a genuinely-nonzero phases_total, silently reclassifying an ordinary Case 1
  # refusal (explicitly documented as NOT a defect) into a Case 3 refusal that records
  # META_MISSING_AFTER_NARRATION at ~803-812 below. Gating on the corroboration outcome keeps the
  # fail-closed posture: a bare shortfall whose plan ALSO shows the phases open leaves the
  # handoff's own (accurate) counters untouched, so the refusal remains a Case 1 refusal.
  if [ "$dispatch_status" = "implemented" ]; then
    corroboration_plan_path="${plan_path:-}"
    if [ -z "$corroboration_plan_path" ]; then
      corroboration_plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1)
    fi
    cpc_line=$(skill_corroborate_phase_counts "$task_number" "$corroboration_plan_path" "$notice_prefix" "$handoff_file")
    IFS=' ' read -r cpc_a cpc_b cpc_c <<< "$cpc_line"
    cpc_phases_completed="${cpc_a#phases_completed=}"
    cpc_phases_total="${cpc_b#phases_total=}"
    cpc_plan_markers_verified="${cpc_c#plan_markers_verified=}"
    if [ "$cpc_plan_markers_verified" = "true" ]; then
      phases_completed="$cpc_phases_completed"
      phases_total="$cpc_phases_total"
    fi
    plan_markers_verified="$cpc_plan_markers_verified"
  fi

  # ── Advisory ARTIFACTS_SHAPE_MISMATCH probe (handoff-present path) ─────────────────────────────
  artifacts_probe_json=$(bash "${SCRIPT_DIR}/orchestrate-recover-outcome.sh" "$TASK_DIR" "$dispatch_start_ts" 2>/dev/null)
  artifacts_probe_exit=$?
  if [ "$artifacts_probe_exit" -eq 0 ]; then
    artifacts_probe_suspect=$(echo "$artifacts_probe_json" | jq -r '.evidence_suspect // false' 2>/dev/null) || artifacts_probe_suspect=false
    artifacts_probe_reason=$(echo "$artifacts_probe_json" | jq -r '.evidence_reason // "NONE"' 2>/dev/null) || artifacts_probe_reason="NONE"
    if [ "$artifacts_probe_suspect" = "true" ] && [ "$artifacts_probe_reason" = "ARTIFACTS_SHAPE_MISMATCH" ]; then
      echo "${notice_prefix} EVIDENCE: advisory probe over this dispatch's .return-meta.json (handoff-present path) reports a non-empty artifacts array yielding no resolvable path (evidence_reason=ARTIFACTS_SHAPE_MISMATCH) — advisory only; the handoff-derived outcome above is unaffected." >&2
      if is_live; then
        probe_record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
          --defect-class ARTIFACTS_SHAPE_MISMATCH \
          --detecting-site "${detecting_site_prefix}:cycle-postflight-handoff-present-probe" \
          --task "$task_number" --session "$session_id" \
          --message "advisory probe over .return-meta.json on the handoff-present path found a non-empty artifacts array yielding no path" \
          --attributed-path "$attributed_path" \
          ) || echo "Note: system-defect recording failed (non-fatal)" >&2
        skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
          "ARTIFACTS_SHAPE_MISMATCH" "$attributed_path" \
          "${detecting_site_prefix}:cycle-postflight-handoff-present-probe" \
          "advisory probe over .return-meta.json on the handoff-present path found a non-empty artifacts array yielding no path" \
          "$probe_record_result"
      else
        echo "${notice_prefix} [dry-run] would record ARTIFACTS_SHAPE_MISMATCH (handoff-present probe) — no write performed." >&2
      fi
    fi
  fi

  have_outcome=true
else
  # ─── WORK (b): return-meta recovery (handoff missing or gated stale) ───────────────────────────
  recover_json=$(bash "${SCRIPT_DIR}/orchestrate-recover-outcome.sh" "$TASK_DIR" "$dispatch_start_ts" "$expected_dispatch_seq" 2>/dev/null)
  recover_exit=$?
  if [ "$recover_exit" -eq 0 ]; then
    recovered=$(echo "$recover_json" | jq -r '.recovered // false' 2>/dev/null) || recovered=false
  else
    recovered=false
  fi

  if [ "$recovered" = "true" ]; then
    # Record-after-recovery: a pending stale-mtime or dispatch_seq-mismatch defect captured above
    # is SUPPRESSED here, never recorded — a clean, in-window, dispatch_seq-matched
    # .return-meta.json was just read, so the leftover/mismatched handoff this cycle found was the
    # NORMAL inter-cycle state (it is deliberately never deleted — see orchestrate-build-dispatch.sh
    # and orchestrate-cycle-plan.sh, both of which read it forward across cycles), not evidence of
    # a broken writer. Nothing is written either way (dry-run or live) — suppression has no side
    # effect to gate on is_live.
    if [ -n "$pending_defect_class" ]; then
      echo "${notice_prefix} NOTE: a stale/mismatched handoff (${pending_defect_class} at ${pending_defect_site}) was superseded by a clean outcome recovered from this dispatch's own .return-meta.json — the leftover handoff is the expected inter-cycle state, not a writer fault. No defect recorded." >&2
      pending_defect_class=""
      pending_defect_site=""
      pending_defect_message=""
      pending_defect_attributed_path=""
    fi
    dispatch_status=$(echo "$recover_json" | jq -r '.status')
    phases_completed=$(echo "$recover_json" | jq -r '.phases_completed // 0')
    phases_total=$(echo "$recover_json" | jq -r '.phases_total // 0')
    plan_markers_verified="absent"
    artifact_path=$(echo "$recover_json" | jq -r '.artifact_path // ""')
    artifact_type=$(echo "$recover_json" | jq -r '.artifact_type // ""')
    artifact_summary=$(echo "$recover_json" | jq -r '.artifact_summary // ""')
    # Severity split by $phase (validated and in scope since :289-291 above): research never
    # writes a handoff, in any mode -- an ordinary, expected fallback, so it is tagged NOTE, not
    # RECOVERY. plan and implement are each contractually required to write one on every
    # orchestrator_mode: true dispatch, so a missing handoff there is a genuine, unexpected
    # degradation and keeps the RECOVERY label and its prominence. Source of truth: every
    # agents/*research*.md's own ".orchestrator-handoff.json -- research agents never write one"
    # subsection, and every agents/*implement*.md / planner-agent.md's own
    # ".orchestrator-handoff.json (orchestrator-mode dispatches)" MUST-write subsection -- re-check
    # there, not here, if this predicate ever needs re-deriving.
    if [ "$phase" = "research" ]; then
      echo "${notice_prefix} NOTE: no handoff written for this dispatch — expected for the research phase, which never writes .orchestrator-handoff.json in any mode. .return-meta.json (fresh, within this dispatch window) reports status=${dispatch_status}; recovering the dispatch outcome from it." >&2
    else
      echo "${notice_prefix} RECOVERY: no handoff written for this ${phase} dispatch — this is UNEXPECTED: the ${phase} phase's writer is contractually required to write .orchestrator-handoff.json on every orchestrator_mode: true dispatch. .return-meta.json (fresh, within this dispatch window) reports status=${dispatch_status}; recovering the dispatch outcome from it." >&2
    fi
    have_outcome=true

    evidence_suspect=$(echo "$recover_json" | jq -r '.evidence_suspect // false' 2>/dev/null) || evidence_suspect=false
    evidence_reason=$(echo "$recover_json" | jq -r '.evidence_reason // "NONE"' 2>/dev/null) || evidence_reason="NONE"
    if [ "$evidence_suspect" = "true" ] && [ "$evidence_reason" = "PHASES_ZERO_ON_SUCCESS" ] && [ "$dispatch_status" = "implemented" ]; then
      corroboration_plan_path="${plan_path:-}"
      if [ -z "$corroboration_plan_path" ]; then
        corroboration_plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1)
      fi
      cpc_line=$(skill_corroborate_phase_counts "$task_number" "$corroboration_plan_path" "$notice_prefix")
      IFS=' ' read -r cpc_a cpc_b cpc_c <<< "$cpc_line"
      phases_completed="${cpc_a#phases_completed=}"
      phases_total="${cpc_b#phases_total=}"
      plan_markers_verified="${cpc_c#plan_markers_verified=}"
    elif [ "$evidence_suspect" = "true" ] && [ "$evidence_reason" = "ARTIFACTS_SHAPE_MISMATCH" ]; then
      echo "${notice_prefix} EVIDENCE: recovered .return-meta.json reports status=${dispatch_status} with a non-empty artifacts array yielding no resolvable path (evidence_reason=ARTIFACTS_SHAPE_MISMATCH) — this is proof of a shape mismatch (e.g. a bare-string artifacts array), not proof of \"no artifacts\"." >&2
      if is_live; then
        record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
          --defect-class ARTIFACTS_SHAPE_MISMATCH \
          --detecting-site "${detecting_site_prefix}:cycle-postflight-recovered" \
          --task "$task_number" --session "$session_id" \
          --message "recovered return-meta carried a non-empty artifacts array yielding no path" \
          --attributed-path "$attributed_path" \
          ) || echo "Note: system-defect recording failed (non-fatal)" >&2
        skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
          "ARTIFACTS_SHAPE_MISMATCH" "$attributed_path" \
          "${detecting_site_prefix}:cycle-postflight-recovered" \
          "recovered return-meta carried a non-empty artifacts array yielding no path" \
          "$record_result"
      else
        echo "${notice_prefix} [dry-run] would record ARTIFACTS_SHAPE_MISMATCH (recovered path) — no write performed." >&2
      fi
    fi
  else
    # ─── WORK (d): dispatch-derived handoff-expectation recording for an ABSENT handoff ──────────
    # Only reachable here when the handoff was genuinely ABSENT (never for a present-but-stale or
    # present-but-mismatched handoff — those already recorded unconditionally above, before this
    # branch is ever reached, per D1's narrowing).
    #
    # meta_touched is HOISTED here from the infra-failure discrimination block further below
    # (same computation, same value, only moved earlier) so the absent-handoff defect message can
    # carry it alongside transport_error, per D2. The later block reuses this same variable rather
    # than recomputing it.
    meta_file="${TASK_DIR}/.return-meta.json"
    meta_mtime=$(stat -c %Y "$meta_file" 2>/dev/null || stat -f %m "$meta_file" 2>/dev/null || echo 0)
    if [ "$meta_mtime" -ge "$dispatch_start_ts" ]; then
      meta_touched=true
    else
      meta_touched=false
    fi

    # NOTE: default via `[ -z ] && recover_json_for_status='{}'`, never `"${recover_json:-{}}"` —
    # bash parameter-expansion default-word matching stops at the FIRST unescaped `}`, so that
    # inline idiom silently appends a stray trailing `}` to any non-empty value, corrupting the
    # JSON and forcing this read to fail closed to "unknown" via `2>/dev/null` even when
    # recover_json correctly carried a real status. See skill_orchestrate_propagate_completion's
    # own header comment in scripts/skill-base.sh for the same landmine, documented once there.
    #
    # HOISTED above the WORK (d) absent-handoff record block below (it used to sit after it) so
    # decline_reason/out_recovered_reported_status are in scope where the recovery-declined
    # message is built — see the RECOVERY_DECLINED case arm below.
    recover_json_for_status="$recover_json"
    [ -z "$recover_json_for_status" ] && recover_json_for_status='{}'
    out_recovered_reported_status=$(echo "$recover_json_for_status" | jq -r '.status // "unknown"' 2>/dev/null) || out_recovered_reported_status="unknown"
    # decline_reason is orchestrate-recover-outcome.sh's `.reason` field: NONE (recovered=true,
    # unreachable here), META_MISSING|META_STALE|META_UNPARSEABLE|META_DISPATCH_SEQ_MISMATCH|
    # STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS (recovered=false), or "NONE" as the fallback default
    # when recover_json itself is empty (the USAGE/exit-2 fall-through, where orchestrate-recover-
    # outcome.sh never reached its own `emit` call at all). Never `evidence_reason`, which is
    # hardcoded to the literal string "NONE" on every recovered=false path and cannot discriminate
    # anything here — see this task's own research report.
    decline_reason=$(echo "$recover_json_for_status" | jq -r '.reason // "NONE"' 2>/dev/null) || decline_reason="NONE"
    # rd_transport_recoverable: pre-initialized here, at a point that structurally dominates the
    # infra-exemption condition further below (~line 1214), because the script runs
    # `set -uo pipefail` and that site cannot safely read an `rd_*` variable that may never be
    # assigned on this path. Set true only inside the STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|
    # META_DISPATCH_SEQ_MISMATCH case arm below, once the record-time stall/strand corroboration
    # is known. Reaching that assignment site already implies handoff-absent and
    # handoff_expected=true by construction (the arm is nested under both), so those are
    # structural preconditions of this boolean, never re-checked by it.
    rd_transport_recoverable=false
    if [ "$out_recovered_reported_status" != "unknown" ]; then
      # Diagnostic only — this does NOT make the outcome "recovered" (have_outcome stays false,
      # so no status transition is ever attempted on the strength of this value alone). It only
      # lets the final output JSON's own `status` field echo what the agent actually reported
      # (e.g. "partial") instead of an uninformative empty string — most useful for WORK (e)'s
      # user_decision relay, where "leave status exactly as the agent left it" reads best as the
      # agent's own reported status, not blank. A consumer that needs the PERSISTED truth
      # instead of this self-report should read the emitted JSON's `persisted_status` field
      # (added below, read fresh from state.json immediately before the emit) — `status` here
      # can legitimately diverge from it, by design, on exactly this declined-recovery path.
      dispatch_status="$out_recovered_reported_status"
      echo "${notice_prefix} .return-meta.json reports status=${out_recovered_reported_status} (not recovered as a successful outcome)." >&2
    fi

    # Record-after-recovery: recovery just declined (recovered != true), so a pending stale-mtime
    # or dispatch_seq-mismatch defect captured above is emitted now, exactly as it would have been
    # recorded eagerly before this deferral — same class/site/message/attributed-path, same
    # non-fatal call shape. Unreachable for a present-but-stale/mismatched handoff that was never
    # captured (pending_defect_class empty) — i.e. ordinary handoff-absent dispatches never reach
    # this branch at all, since they never populate pending_defect_* in WORK (a) above.
    if [ -n "$pending_defect_class" ]; then
      if [ "$handoff_expected" = "true" ] \
         && { [ "$quota_exhausted" = "true" ] || [ "$context_exhausted" = "true" ]; }; then
        # Suppressed, not recorded: a stale/mismatched handoff captured above is about to be
        # absorbed by the quota/context-exhaustion infrastructure arm immediately below (now
        # reachable for a present-but-stale handoff via that block's own widened `-f` gate). That
        # arm's own MUST NOT list is explicit — no system-defect-record.sh call, no
        # skill_orchestrate_append_detected_defect call — so this capture must not pre-empt it by
        # recording first. Mirrors the "superseded by a clean outcome" suppression above
        # (recovered=true branch) for the recovered=false branch this code sits in.
        echo "${notice_prefix} NOTE: a stale/mismatched handoff (${pending_defect_class} at ${pending_defect_site}) is being superseded by the quota/context-exhaustion infrastructure classification below — the leftover handoff is expected inter-cycle state, not a writer fault. No defect recorded." >&2
        pending_defect_class=""
      elif is_live; then
        record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
          --defect-class "$pending_defect_class" \
          --detecting-site "$pending_defect_site" \
          --task "$task_number" --session "$session_id" \
          --message "$pending_defect_message" \
          --attributed-path "$pending_defect_attributed_path" \
          ) || echo "Note: system-defect recording failed (non-fatal)" >&2
        skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
          "$pending_defect_class" "$pending_defect_attributed_path" \
          "$pending_defect_site" \
          "$pending_defect_message" \
          "$record_result"
      else
        echo "${notice_prefix} [dry-run] would record ${pending_defect_class} (deferred from gate ${pending_defect_site}, attributed_path=${pending_defect_attributed_path}: ${pending_defect_message}) — no write performed." >&2
      fi
    fi

    # A handoff belonging to another dispatch is treated as absent here: `handoff_stale` is
    # already the single source of truth for "is this handoff usable" (set at the mtime gate
    # above, :745-759, and at the dispatch_seq-mismatch gate above, :761-807), so this widening
    # reuses that signal rather than adding a second, independently-driftable staleness check. A
    # death on a model usage limit (or on context exhaustion) is a fact about the infrastructure
    # whether or not an older dispatch's handoff happens to be sitting on disk.
    if [ ! -f "$handoff_file" ] || [ "$handoff_stale" = "true" ]; then
      if [ "$handoff_expected" = "true" ] && [ "$quota_exhausted" = "true" ]; then
        # ─── QUOTA_EXHAUSTED: a SEPARATE case arm from the `case "$decline_reason"` switch below
        # -- modeled on META_SUPERSEDED_NOOP's shape, reached structurally AHEAD of (and instead
        # of) that switch, never folded into RECOVERY_DECLINED. A quota death legitimately has
        # subagent-authored evidence (the Stage-0 .return-meta.json), so transport_error=false is
        # correct here and every transport-gated exemption below is deliberately skipped — this
        # is an orthogonal, independent narrated signal (see this task's own Decisions record).
        #
        # MUST NOT in this arm: no system-defect-record.sh call, no
        # skill_orchestrate_append_detected_defect call, no issue-record.sh "orchestration
        # defect" call, no artifact-round advancement, and no read/write of any rd_* stall/strand
        # corroboration variable. This is a pure, loud, benign notice plus a status restore and
        # an infra-exempt accounting entry -- never a defect record.
        echo "${notice_prefix} NOTE: dispatch ${expected_dispatch_seq:-<unknown>} (phase=${phase}) hit a model usage-limit/quota wall -- classified INFRASTRUCTURE, not a stranded or failed dispatch. No RECOVERY_DECLINED defect, no stall re-prompt." >&2
        if [ "$pending_dispatch_present" = "true" ] && [ -n "$pending_prior_status" ]; then
          _qh_restore_filter='(.active_projects[] | select(.project_number == $num)) |= (
            .status = $status
            | (if $lu == "" then del(.last_updated) else .last_updated = $lu end)
            | (if $sid == "" then del(.session_id) else .session_id = $sid end)
          )'
          if is_live; then
            bash "${SCRIPT_DIR}/state-write.sh" "$_qh_restore_filter" \
              --session-id "$session_id" \
              --argjson num "$task_number" \
              --arg status "$pending_prior_status" \
              --arg lu "$pending_prior_last_updated" \
              --arg sid "$pending_prior_session_id" \
              --regen-todo || echo "WARN: orchestrate-cycle-postflight.sh: quota arm could not restore task #${task_number}'s pre-dispatch status (non-fatal; infra-exempt classification still applies)." >&2
          else
            echo "${notice_prefix} [dry-run] would restore task #${task_number}'s pre-dispatch status to '${pending_prior_status}' — no write performed." >&2
          fi
        else
          echo "${notice_prefix} NOTE: quota_exhausted=true but no pending_dispatch pre-image was found at ${pending_loop_guard_file} -- leaving status untouched rather than guessing a prior value." >&2
        fi
        # infra_failures increment: a standalone copy of the two-shape write the transport_error
        # exemption below uses (single-task loop_guard_file scalar vs. multi-task per-task map),
        # orthogonal to and never folded into that condition.
        if is_live; then
          if [ -n "$loop_guard_file" ]; then
            infra_failures=$(jq -r '.infra_failures // 0' "$defect_store" 2>/dev/null) || infra_failures=0
            infra_failures=$((infra_failures + 1))
            jq --argjson infra "$infra_failures" --arg updated "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
              '.infra_failures = $infra | .last_updated = $updated' \
              "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
          else
            infra_failures=$(jq -r --arg t "$task_number" '.infra_failures[$t] // 0' "$defect_store" 2>/dev/null) || infra_failures=0
            infra_failures=$((infra_failures + 1))
            jq --arg t "$task_number" --argjson infra "$infra_failures" \
              '.infra_failures[$t] = $infra' \
              "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
          fi
        else
          infra_failures="<dry-run, not incremented>"
        fi
        infra_exempt_cycle=true
        echo "${notice_prefix} INFRA FAILURE ${infra_failures} — model usage-limit/quota wall; classified INFRASTRUCTURE. Not charged against the cycle budget; this run stops cleanly (see quota_halt)." >&2
        # quota_halt: {reset_hint, model, alternatives} -- the orchestrator's own narrated
        # reading of the idle notification (same judgment class as --transport-error, never a
        # bash-regex parse of failureReason); empty fields degrade gracefully downstream
        # (orchestrate-cycle-plan.sh's resume-line composition) rather than printing blanks.
        # Written to mt_state_file (multi-task engine only) AND to this script's own JSON emit
        # below, so Move 3 can read it either way.
        quota_halt_json=$(jq -n -c --arg rh "$quota_reset_hint" --arg m "$quota_model" --arg alt "$quota_alternatives" \
          '{reset_hint: $rh, model: $m, alternatives: $alt}')
        if is_live && [ -z "$loop_guard_file" ] && [ -f "$mt_state_file" ]; then
          jq --argjson qh "$quota_halt_json" '.quota_halt = $qh' "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
        fi
        # Name a still-running rented machine in the conclusion (D5, advisory only) -- a usage-
        # limit death is one of the three classification sites this appends from.
        _record_open_offload_runs "$task_number"
      elif [ "$handoff_expected" = "true" ] && [ "$context_exhausted" = "true" ]; then
        # ─── CONTEXT_EXHAUSTED: a SEPARATE case arm from the `case "$decline_reason"` switch
        # below -- modeled structurally on the QUOTA_EXHAUSTED arm immediately above (same
        # position: a sibling checked AHEAD of, and instead of, that switch, never folded into
        # RECOVERY_DECLINED or the `*` catch-all's HANDOFF_STALE_OR_ABSENT). PRECEDENCE: this
        # `elif` is reached only when the quota arm's own `if` above did not match, so when BOTH
        # flags are true, quota wins -- a usage limit binds account-wide and halts the whole run,
        # which dominates a per-dispatch, this-run-recoverable context exhaustion.
        #
        # A context-exhausted dispatch legitimately has subagent-authored evidence (the Stage-0
        # .return-meta.json write, and very often several phase commits beyond it -- the measured
        # occurrence closed seven of eight phases with their own commits before dying), so this
        # is the same "no defect to attribute" posture the quota arm already established, applied
        # to a different cause: the agent did not malfunction, it ran out of context mid-phase.
        # See context/patterns/checkpoint-before-overflow.md ("exhaustion is an expected event,
        # not a failure") and context/patterns/infra-failure-discrimination.md's new
        # "Context-Exhaustion Class" section for the full classification this extends.
        #
        # MUST NOT in this arm (mirrors QUOTA_EXHAUSTED's own list verbatim): no
        # system-defect-record.sh call, no skill_orchestrate_append_detected_defect call, no
        # issue-record.sh "orchestration defect" call, no artifact-round advancement, and no
        # read/write of any rd_* stall/strand corroboration variable. This is a pure, loud,
        # benign notice -- never a defect record.
        #
        # DIVERGES from quota, each with its own reason: no pre-dispatch status restore (the
        # committed work is real and the task should stay in-flight at its current status, not
        # revert to a pre-dispatch snapshot that would discard the phases already landed); no
        # `quota_halt` (nothing for Move 3/4 to relay -- there is no reset hint, model, or
        # alternatives to narrate for a per-dispatch context limit); no run halt (a usage-limit
        # wall binds the whole account for the rest of the session, but running out of context on
        # ONE dispatch is per-dispatch and trivially recoverable by a fresh dispatch THIS run, via
        # the existing one-re-prompt relay below -- halting the run would be strictly worse than
        # just re-prompting).
        echo "${notice_prefix} NOTE: dispatch ${expected_dispatch_seq:-<unknown>} (phase=${phase}) ran out of context mid-phase -- classified a NON-DEFECT, expected event (checkpoint-before-overflow.md), not a stranded or failed dispatch. No RECOVERY_DECLINED/HANDOFF_STALE_OR_ABSENT defect; routed into the existing stall/strand re-prompt relay instead via the context_exhaustion signal (see mv3_extra_signals below), so the resume names the open phase rather than prescribing a full verification re-run." >&2
        # DISPOSITION (stated explicitly, per this phase's own task list): charged as a genuine
        # work cycle, NOT infra-exempt -- infra_exempt_cycle is deliberately left at its default
        # `false` here. Rationale: unlike a transport death (nothing ran) or a quota wall
        # (account-wide, uncontrollable), a context-exhausted dispatch did real, committed work
        # and consumed a real dispatch; it is the identical "resume-and-finish" shape
        # `stall_suspected` already charges as an ordinary work cycle while still granting one
        # free re-prompt (fixture 1000 in test-orchestrate-cycle-postflight.sh pins that this
        # never becomes infra-exempt). Treating it as infra-exempt instead would let an agent that
        # ran out of context on every dispatch escape the cycle budget entirely, which is not the
        # failure mode this classification exists to excuse.
        #
        # GUARD EXTENSION DECISION: the infra-failure-discrimination block below extends its own
        # `[ "$quota_exhausted" != "true" ]` guard to also exclude `context_exhausted = true` (see
        # that block's own comment). This is extended, not left alone, purely for a cleaner log:
        # `dispatch_was_transport_error` is already `false` for a context-exhausted dispatch by
        # construction (subagent-authored text/commits exist -- the negative indicator
        # infra-failure-discrimination.md already states), so that block's own condition would
        # already be false here regardless; excluding it only suppresses a redundant "charged as a
        # genuine work cycle" echo this arm's own notice above already said, never changes which
        # branch is taken.
      elif [ "$handoff_expected" = "true" ] && [ ! -f "$handoff_file" ]; then
        # Restricted to genuine absence (`! -f`), not merely reachable via this block's own
        # widened outer gate (`! -f || handoff_stale`): this arm's own case-arm messages say
        # "produced no handoff" and its detecting_site literally ends `-absent-expected-writer`
        # -- both false when the handoff is PRESENT-but-stale. A present-but-stale handoff that is
        # neither quota- nor context-exempt already had its defect captured and recorded at the
        # mtime/dispatch_seq-mismatch gates above (pending_defect_class, recorded a few dozen
        # lines above this whole block); falling through to here too would double-record it under
        # the wrong site/message. See the final `else` below for that present-but-stale,
        # non-exempt case's own (deliberate no-op) fallthrough.
        case "$decline_reason" in
          META_SUPERSEDED_NOOP)
            # ─── META_SUPERSEDED_NOOP: a SEPARATE case arm from STATUS_IN_PROGRESS|
            # STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH below -- MUST NOT be folded into it.
            # That arm's own comment reads "The real fault is agent-side"; here the attribution is
            # the opposite. orchestrate-recover-outcome.sh found a per-dispatch sidecar
            # (`.dispatch/<seq>.superseded.json`) proving THIS dispatch recognized its own
            # supersession at the consumption-time freshness precheck (per
            # context/contracts/dispatch-freshness-precheck.md) and correctly aborted before
            # writing anything shared -- no handoff, no .return-meta.json, no status transition.
            # There is nothing to recover, nothing stale, and nothing to retry.
            #
            # MUST NOT in this arm: no system-defect-record.sh call, no
            # skill_orchestrate_append_detected_defect call, no issue-record.sh "orchestration
            # defect" call, no artifact-round advancement, and no read/write of any rd_* stall or
            # strand corroboration variable (rd_transport_recoverable keeps its pre-initialized
            # `false`, exactly as every other decline_reason not matched by the case arm below
            # already leaves it). This is a pure, loud, benign notice -- the sidecar itself is the
            # durable record; this is only visibility for the cycle's own stderr trace.
            echo "${notice_prefix} NOTE: dispatch ${expected_dispatch_seq:-<unknown>} (phase=${phase}) correctly recognized its own supersession at the freshness precheck and aborted as a no-op before doing any work -- no defect, no infra-failure charge, and no status transition result from this." >&2
            ;;
          STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH)
            # ─── RECOVERY_DECLINED: a .return-meta.json exists, was read, and recovery declined
            # because the reported status could not be accepted as a terminal outcome — this is
            # NOT "the skill did not write a handoff" (this phase's writer may be contractually
            # forbidden to write one at all; an absent handoff here is expected, not a defect).
            # The real fault is agent-side, so attribution goes to the dispatched agent's own
            # file via --dispatched-agent, never to skill-orchestrate/SKILL.md's $attributed_path.
            # The sibling META_MISSING/META_STALE/META_UNPARSEABLE reasons (nothing usable was
            # produced at all) fall through to the unchanged HANDOFF_STALE_OR_ABSENT arm below.
            if [ "$decline_reason" = "STATUS_IN_PROGRESS" ]; then
              recovery_declined_detail="agent '${agent_name}' wrote a .return-meta.json but its terminal write never happened (status=${out_recovered_reported_status}) and produced no orchestrator handoff"
            elif [ "$decline_reason" = "META_DISPATCH_SEQ_MISMATCH" ]; then
              recovery_declined_detail="agent '${agent_name}' produced no orchestrator handoff and its .return-meta.json carries a mismatched dispatch_seq — not this dispatch's own report (a still-live predecessor, or a git-restored file)"
            elif [ "$out_recovered_reported_status" = "$RETURN_META_FORBIDDEN_STATUS" ]; then
              recovery_declined_detail="agent '${agent_name}' produced no orchestrator handoff; its .return-meta.json ${RETURN_META_FORBIDDEN_STATUS_MESSAGE}"
            else
              recovery_declined_detail="agent '${agent_name}' produced no orchestrator handoff; its .return-meta.json reports status='${out_recovered_reported_status}', which is not in the accepted ${RETURN_META_SUCCESS_STATUSES[*]} vocabulary"
            fi
            # ─── rd_stall_*/rd_strand_*: RECORD-TIME corroboration, consulted ONLY here ──────────
            # These are a record-time SNAPSHOT, deliberately separate from and lexically distinct
            # from the canonical `stall_suspected`/`stranded_suspected` fields computed unchanged
            # at their own sites (~2727 and ~2770 below). The record-time reading can legitimately
            # differ from the later-emitted field: WORK (i)'s own per-task commit (~line 2371)
            # lands strictly between this point and that later computation, so a commit this block
            # sees here is necessarily the DISPATCHED AGENT's own work, never postflight's. This
            # block is a CONSUMER of both signals, never a widening of either trigger expression —
            # see stall_suspected's own "DELIBERATE NON-WIDENING" comment (commit-gated, never
            # ORed against a stale dispatch_seq) and stranded_suspected's own
            # "DELIBERATE NON-WIDENING of stall_suspected" comment (a lexically separate field,
            # never an added disjunct) — both rulings stand unchanged; this block adds a reader,
            # not a new producer.
            #
            # rd_stall_commit_count is now MESSAGE-ATTRIBUTED via commit_attribution_count
            # (lib/commit-attribution-lib.sh), not path-scoped: the prior `-- "$TASK_DIR"` pathspec
            # made this count structurally zero in a repository whose `specs/` tree is wholly or
            # partly gitignored (no commit ever touches TASK_DIR there), and it also counted any
            # commit touching TASK_DIR with no attribution to the dispatch under judgement. The
            # library's deny-list closes the latter; dropping the pathspec closes the former. This
            # site is ALREADY ordering-safe on its own (it runs before WORK (i)'s own commit, per
            # the comment above), so it needs no EARLY-capture device of its own — only the
            # canonical site (further below) needs that, since it runs AFTER WORK (i).
            rd_stall_corroborated=false
            rd_stall_commit_count=0
            if { [ "$phase" = "implement" ] || [ "$phase" = "plan" ]; } \
               && [ "$have_outcome" != "true" ] && [ "$dispatch_start_ts" != "9999999999" ]; then
              rd_stall_commit_count=$(commit_attribution_count "${SKILL_REPO_ROOT:-.}" \
                "$task_number" "$phase" "$dispatch_start_ts") || rd_stall_commit_count=0
              [ "${rd_stall_commit_count:-0}" -gt 0 ] && rd_stall_corroborated=true
            fi
            rd_strand_verdict="unknown"
            rd_strand_corroborated=false
            if [ "$have_outcome" != "true" ] && [ "$dispatch_start_ts" != "9999999999" ]; then
              if [ -x "${SCRIPT_DIR}/dispatch-strand-probe.sh" ]; then
                rd_strand_probe_json=$(bash "${SCRIPT_DIR}/dispatch-strand-probe.sh" "$task_number" \
                  --phase "$phase" --task-dir "$TASK_DIR" --repo-root "$PROJECT_ROOT" 2>/dev/null) || rd_strand_probe_json=""
                if [ -n "$rd_strand_probe_json" ]; then
                  rd_strand_verdict=$(echo "$rd_strand_probe_json" | jq -r '.verdict // "unknown"' 2>/dev/null) || rd_strand_verdict="unknown"
                fi
              fi
              [ -z "$rd_strand_verdict" ] && rd_strand_verdict="unknown"
              [ "$rd_strand_verdict" = "stranded" ] && rd_strand_corroborated=true
            fi
            # Three mutually exclusive branches, appended to recovery_declined_detail so the
            # corroboration reaches the stderr notice below, system-defect-record.sh --message,
            # the loop-guard detected_defects[] row, and issue-record.sh --what-happened with no
            # further plumbing. The defect classification and --severity blocking stay unchanged
            # in every branch — this discriminates the reading, it never reclassifies the defect.
            if [ "$rd_stall_corroborated" = "true" ]; then
              recovery_declined_detail="${recovery_declined_detail} — RECORD-TIME CORROBORATION: ${rd_stall_commit_count} commit(s) for this task landed inside the dispatch window, the abandoned-wrap-up signature (bounded-build-waiter.md symptom 2); the committed work is intact and only the wrap-up is missing. REMEDY: one re-prompt, foreground verification with the failure inventory derived solely from that re-run -- any inherited count is unverified and non-exhaustive -- do NOT charge to failed_tasks without that re-prompt."
            elif [ "$rd_strand_corroborated" = "true" ]; then
              recovery_declined_detail="${recovery_declined_detail} — RECORD-TIME CORROBORATION: dispatch-strand-probe.sh reports a stale heartbeat with a live holder pid, artifact quiescence, and commit quiescence — the signature of a dispatch that ended its turn awaiting a harness notification that will never arrive, not a healthy long final phase. REMEDY: one re-prompt at the same dispatch_seq, with the failure inventory derived solely from that re-run -- any inherited count is unverified and non-exhaustive -- do NOT charge to failed_tasks without that re-prompt."
            else
              recovery_declined_detail="${recovery_declined_detail} — RECORD-TIME CORROBORATION: none found (no commit landed inside the dispatch window and dispatch-strand-probe.sh did not report a stranded heartbeat); this occurrence is not evidence of recoverable, work-intact failure."
            fi
            # rd_transport_recoverable: the newly-exempt case is exactly "declined on
            # STATUS_IN_PROGRESS, with neither corroboration found" -- a transport death that hit
            # after the agent's own early-metadata write landed but before any commit or stranded
            # heartbeat. A corroborated stall or strand case is deliberately EXCLUDED here: those
            # already have their own resume-and-finish remedy (one re-prompt) and must keep
            # reporting verdict=failed + stall_suspected/stranded_suspected, never infra-exempt.
            if [ "$decline_reason" = "STATUS_IN_PROGRESS" ] \
               && [ "$rd_stall_corroborated" != "true" ] && [ "$rd_strand_corroborated" != "true" ]; then
              rd_transport_recoverable=true
            fi
            echo "${notice_prefix} ERROR: return-meta recovery declined (${decline_reason}): ${recovery_declined_detail}." >&2
            # Local agent-name -> agent-file resolver, mirroring system-defect-record.sh's own
            # --dispatched-agent glob (agent-system/extensions/*/agents/NAME.md) verbatim, so the
            # loop-guard-side detected_defects[] row carries the same resolved source-store path
            # the recorder itself attributes to. $attributed_path (skill-orchestrate/SKILL.md) is
            # deliberately NOT used as the row's path here — only as the unresolved fallback.
            recovery_declined_agent_path="$attributed_path"
            shopt -s nullglob
            _rd_agent_matches=("$PROJECT_ROOT"/agent-system/extensions/*/agents/"${agent_name}.md")
            shopt -u nullglob
            if [ "${#_rd_agent_matches[@]}" -gt 0 ] && [ -f "${_rd_agent_matches[0]}" ]; then
              recovery_declined_agent_path="${_rd_agent_matches[0]#"$PROJECT_ROOT"/}"
            fi
            if is_live; then
              record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
                --defect-class RECOVERY_DECLINED \
                --detecting-site "${detecting_site_prefix}:cycle-postflight-recovery-declined" \
                --task "$task_number" --session "$session_id" \
                --message "$recovery_declined_detail" \
                --dispatched-agent "$agent_name" \
                --attributed-path-fallback "$attributed_path" \
                ) || echo "Note: system-defect recording failed (non-fatal)" >&2
              skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
                "RECOVERY_DECLINED" "$recovery_declined_agent_path" \
                "${detecting_site_prefix}:cycle-postflight-recovery-declined" \
                "$recovery_declined_detail" \
                "$record_result"
              # Adjacent issue-record.sh call: same event, a second log in its own vocabulary --
              # intended overlap with the system_defect call above, not duplication (see
              # context/formats/issue-log.md's system_defect relation verdict).
              # --phase: the real dispatch phase ($phase), never a literal -- this arm fires on
              # any phase, and the cited incident was a planner (plan-phase) dispatch.
              # --dispatch-seq: $expected_dispatch_seq, this cycle's own minted seq, mirroring
              # the dispatch-metrics.sh call site's identical reasoning above (~line 1828):
              # $handoff_dispatch_seq is assigned only inside the handoff-PRESENT branch and is
              # therefore structurally always empty on this absent-handoff recovery path.
              issue_args=(--task-dir "$TASK_DIR" --kind issue --class "orchestration defect" \
                --severity blocking --phase "$phase" --what-happened "$recovery_declined_detail" \
                --resolution open --suggested-channel agent_system --session "$session_id")
              [ -n "${expected_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$expected_dispatch_seq")
              # --tags-json: machine-readable mirror of the record-time corroboration above, built
              # with jq -n --argjson (never string interpolation) so a malformed value cannot
              # corrupt the entry.
              rd_tags_json=$(jq -n --argjson stall_corroborated "$rd_stall_corroborated" \
                --argjson stranded_corroborated "$rd_strand_corroborated" \
                --argjson stall_commit_count "$rd_stall_commit_count" \
                --arg strand_verdict "$rd_strand_verdict" \
                '{stall_corroborated: $stall_corroborated, stranded_corroborated: $stranded_corroborated, stall_commit_count: $stall_commit_count, strand_verdict: $strand_verdict}') \
                || rd_tags_json=""
              [ -n "$rd_tags_json" ] && issue_args+=(--tags-json "$rd_tags_json")
              bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
                >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
            else
              echo "${notice_prefix} [dry-run] would record RECOVERY_DECLINED (${decline_reason}): ${recovery_declined_detail} — no write performed." >&2
            fi
            ;;
          *)
            echo "${notice_prefix} ERROR: Skill did not write orchestrator handoff (agent '${agent_name}', dispatch expected a handoff)." >&2
            if is_live; then
              record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
                --defect-class HANDOFF_STALE_OR_ABSENT \
                --detecting-site "${detecting_site_prefix}:cycle-postflight-absent-expected-writer" \
                --task "$task_number" --session "$session_id" \
                --message "agent '${agent_name}' produced no handoff and return-meta recovery also declined (transport_error=${transport_error:-false}, meta_touched=${meta_touched})" \
                --attributed-path "$attributed_path" \
                ) || echo "Note: system-defect recording failed (non-fatal)" >&2
              skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
                "HANDOFF_STALE_OR_ABSENT" "$attributed_path" \
                "${detecting_site_prefix}:cycle-postflight-absent-expected-writer" \
                "agent '${agent_name}' produced no handoff and return-meta recovery also declined (transport_error=${transport_error:-false}, meta_touched=${meta_touched})" \
                "$record_result"
            else
              echo "${notice_prefix} [dry-run] would record HANDOFF_STALE_OR_ABSENT (absent, handoff expected) — no write performed." >&2
            fi
            ;;
        esac
      elif [ ! -f "$handoff_file" ]; then
        echo "${notice_prefix} handoff not expected for this dispatch (--handoff-expected false); no defect recorded." >&2
      else
        # Present-but-stale, reached only via this block's own widened outer gate, but NOT
        # quota-exempt, NOT context-exempt, and not genuinely absent either (so neither elif
        # above fired). Deliberate no-op: the mtime/dispatch_seq-mismatch gates above already
        # captured and recorded this (or suppressed it, if a sibling cause applies) before this
        # block was ever reached -- nothing further to do here, preserving this block's
        # pre-widening behavior for the ordinary (non-exempt) declined-recovery case.
        :
      fi
    fi

    # ── Infra-failure discrimination (single-task: scalar; multi-task: per-task map) ─────────────
    # meta_file/meta_mtime/meta_touched already computed above (hoisted for the absent-handoff
    # defect message) — reused here unchanged.
    #
    # WIDENING BY ADDITION: the original exemption was `transport_error=true AND
    # meta_touched=false`. That second operand is now one side of an OR whose other side is
    # `rd_transport_recoverable=true` (set above, only inside the STATUS_IN_PROGRESS-declined,
    # record-time-uncorroborated case). `transport_error` stays the sole outer AND term, unchanged
    # and unweakened — a genuinely-stalled dispatch (transport_error=false) is never exempted by
    # this disjunct alone, since `rd_transport_recoverable` is never read without that outer AND.
    # `rd_transport_recoverable` is read here, never at an earlier structural point, specifically
    # because it is pre-initialized `false` above (this script runs `set -uo pipefail`, so a bare
    # `rd_*` read at a point where the assigning case arm never ran would abort) — handoff-absence
    # and handoff_expected=true are therefore structural preconditions of the new disjunct, never
    # re-checked here, and the handoff-staleness gate (a structurally separate branch, reachable
    # only when the handoff file exists) is untouched by this condition. Neither canonical signal's
    # own trigger expression (`stall_suspected`, `stranded_suspected`) is widened by this block —
    # it only adds a reader of the already-computed `rd_stall_corroborated`/`rd_strand_corroborated`
    # snapshot, mirroring that snapshot's own DELIBERATE NON-WIDENING comment above.
    # Skipped entirely when the QUOTA_EXHAUSTED arm above already ran (its own infra_failures
    # increment and infra_exempt_cycle=true are independent and already applied) -- otherwise
    # this block's else-branch would print a contradictory "charged as a genuine work cycle"
    # notice over a cycle the quota arm already exempted.
    #
    # ALSO skipped when the CONTEXT_EXHAUSTED arm above already ran -- extended deliberately, not
    # left alone (see that arm's own "GUARD EXTENSION DECISION" comment): `transport_error` is
    # already `false` for a context-exhausted dispatch by construction (subagent-authored
    # evidence exists, the negative indicator infra-failure-discrimination.md already states), so
    # this block's own condition would already evaluate false either way; excluding it here only
    # suppresses a redundant echo of a disposition the context-exhausted arm's own notice already
    # stated, never changes which branch is taken.
    if [ "$quota_exhausted" != "true" ] && [ "$context_exhausted" != "true" ]; then
    if [ "${transport_error:-false}" = "true" ] \
       && { [ "$meta_touched" = "false" ] || [ "$rd_transport_recoverable" = "true" ]; }; then
      if is_live; then
        if [ -n "$loop_guard_file" ]; then
          infra_failures=$(jq -r '.infra_failures // 0' "$defect_store" 2>/dev/null) || infra_failures=0
          infra_failures=$((infra_failures + 1))
          jq --argjson infra "$infra_failures" --arg updated "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
            '.infra_failures = $infra | .last_updated = $updated' \
            "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
        else
          infra_failures=$(jq -r --arg t "$task_number" '.infra_failures[$t] // 0' "$defect_store" 2>/dev/null) || infra_failures=0
          infra_failures=$((infra_failures + 1))
          jq --arg t "$task_number" --argjson infra "$infra_failures" \
            '.infra_failures[$t] = $infra' \
            "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
        fi
      else
        infra_failures="<dry-run, not incremented>"
      fi
      if [ "$meta_touched" = "false" ]; then
        echo "${notice_prefix} INFRA FAILURE ${infra_failures} — Agent tool transport/API failure with no subagent footprint. Not charged against the cycle budget." >&2
      else
        echo "${notice_prefix} INFRA FAILURE ${infra_failures} — Agent tool transport/API failure after the agent's early-metadata write landed (status=in_progress); no commit inside the dispatch window and no stranded heartbeat, so there is nothing to resume -- a fresh dispatch at the same dispatch_seq trivially re-does the lost work. Not charged against the cycle budget. This is unlike the other infra-exempt arm: a subagent footprint DOES exist here (the Stage 0 .return-meta.json write)." >&2
      fi
      infra_exempt_cycle=true
    else
      echo "${notice_prefix} Missing handoff charged as a genuine work cycle (transport_error=${transport_error:-false}, meta_touched=${meta_touched}, rd_transport_recoverable=${rd_transport_recoverable})." >&2
    fi
    fi

    # ── Phase-marker recovery grep (sanctioned narrow exception, diagnostic only) ─────────────────
    recovery_plan_path="${plan_path:-}"
    if [ -z "$recovery_plan_path" ]; then
      recovery_plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1)
    fi
    if [ -n "$recovery_plan_path" ] && [ -f "$recovery_plan_path" ]; then
      if [ -f ".claude/scripts/lib/phase-heading-patterns.sh" ]; then
        . .claude/scripts/lib/phase-heading-patterns.sh
      else
        . "${SCRIPT_DIR}/lib/phase-heading-patterns.sh"
      fi
      recovered_completed=$(grep -cE "$PHASE_HEADING_DONE_ERE" "$recovery_plan_path" 2>/dev/null) || recovered_completed=0
      recovered_total=$(grep -cE "$PHASE_HEADING_ERE" "$recovery_plan_path" 2>/dev/null) || recovered_total=0
      if has_nonconforming_phase_headings "$recovery_plan_path"; then
        warn_nonconforming "$recovery_plan_path" "orchestrate-cycle-postflight" || true
        echo "${notice_prefix} RECOVERY: non-conforming phase heading(s) in ${recovery_plan_path} — recovered phase count is unreliable (treated as unknown, not refused)." >&2
      fi
      echo "${notice_prefix} RECOVERY: handoff unusable — plan headings show ${recovered_completed}/${recovered_total} phases closed (COMPLETED or COMPLETED WITH EXCLUSIONS) in ${recovery_plan_path}." >&2
    elif [ -d "${TASK_DIR}/plans" ]; then
      echo "${notice_prefix} RECOVERY: no plan file available — phase progress cannot be recovered this cycle." >&2
    else
      echo "${notice_prefix} RECOVERY: no plans/ directory yet (normal after a research-phase dispatch) — phase progress recovery does not apply this cycle." >&2
    fi
  fi
fi

# compute_scope_excursions [quiet] -- WORK (h)'s comparison, as a function so it can also run
# ahead of WORK (f)'s completion write (commit_leftover_work below). Sets, as GLOBALS (no
# `local` on any of them, deliberately): meta_file, modified_files_json, file_scope_json,
# task_dir_rel and excursions_json. WORK (i) reads $modified_files_json and $excursions_json
# with no default fallback, so the unconditional top-level call at WORK (h) must stay ahead of
# WORK (i). Detection only: no exit code and no verdict effect. With `quiet`, the three
# diagnostic lines are suppressed so a second call in one run does not print them twice; the
# values set are identical either way.
compute_scope_excursions() {
  local excursion_quiet="${1:-}"
  meta_file="${TASK_DIR}/.return-meta.json"
  modified_files_json=$(jq -c '.modified_files // []' "$meta_file" 2>/dev/null) || modified_files_json='[]'
  file_scope_json=$(jq -c --argjson num "$task_number" \
    '.active_projects[] | select(.project_number == $num) | .file_scope // []' "$STATE_FILE" 2>/dev/null) || file_scope_json='[]'
  # Implicit own-task-directory file_scope member (comparison-only — never written back to
  # state.json's declared file_scope): the lifecycle REQUIRES every task to write into its own
  # resolved task directory (reports/, plans/, summaries/, .return-meta.json, etc.), so that
  # directory is treated as an unconditional in-scope prefix for THIS comparison, for every task
  # that already declares a non-empty file_scope (the length>0 guard below is left untouched and
  # still decides whether the check runs at all — a task with no declared file_scope still gets no
  # advisory, exactly as before). $TASK_DIR is already archive-aware (resolved upstream by
  # task_lookup_dir(), landing under specs/archive/{NNN}_{name}/ for a forced round dispatched
  # against an archived task), so no separate active-vs-archive branch is needed here. See this
  # script's own header, WORK (h), for the whole-directory and stay-advisory rulings plus the
  # two-part promotion criterion.
  task_dir_rel="${TASK_DIR#"$PROJECT_ROOT"/}"
  excursions_json='[]'
  if [ "$(echo "$file_scope_json" | jq 'length')" -gt 0 ] 2>/dev/null; then
    effective_file_scope_json="$file_scope_json"
    if [ -n "$task_dir_rel" ] && [ "$task_dir_rel" != "$TASK_DIR" ]; then
      spliced_fsj=$(echo "$file_scope_json" | jq -c --arg d "${task_dir_rel}/" '. + [$d]' 2>/dev/null) && effective_file_scope_json="$spliced_fsj"
    else
      [ "$excursion_quiet" = "quiet" ] || echo "${notice_prefix} WARNING: TASK_DIR ('${TASK_DIR}') is not PROJECT_ROOT-relative as expected — skipping the implicit own-task-directory file_scope member for this advisory only (declared file_scope is still compared as-is)." >&2
    fi
    # Derived-output exemption splice (GOAL (2) half): a regenerated file under a repo-declared
    # derived-output prefix (scripts/lib/derived-artifact-probe-lib.sh's
    # derived_probe_output_prefixes) is never classified as a file_scope excursion below, so it is
    # staged with the change that caused it at WORK (i) instead of being silently dropped. Second,
    # symmetrical splice alongside the implicit own-task-directory member above -- no source-to-
    # output cross-referencing, exactly as the research found unnecessary for this half. A repo
    # declaring nothing (derived_probe_output_prefixes returns "[]") leaves effective_file_scope_json
    # untouched, so this is a strict no-op for every repo that declares no probes, this repo
    # included.
    derived_output_prefixes_json="$(derived_probe_output_prefixes "$PROJECT_ROOT")"
    derived_output_prefix_count=$(echo "$derived_output_prefixes_json" | jq 'length' 2>/dev/null) || derived_output_prefix_count=0
    if [ "$derived_output_prefix_count" -gt 0 ] 2>/dev/null; then
      spliced_derived_fsj=$(echo "$effective_file_scope_json" | jq -c --argjson d "$derived_output_prefixes_json" '. + $d' 2>/dev/null) && effective_file_scope_json="$spliced_derived_fsj"
      [ "$excursion_quiet" = "quiet" ] || echo "${notice_prefix} DERIVED-OUTPUT EXEMPTION: widening task ${task_number}'s file_scope excursion comparison with ${derived_output_prefix_count} repo-declared derived-output prefix(es): $(echo "$derived_output_prefixes_json" | jq -c '.')." >&2
    fi
    # Engine-written state-file allowlist (one of three Containment sites — see
    # git-staging-scope.md's "Three Containment sites, not one"): the shared source
    # scripts/lib/engine-written-state-paths-lib.sh defines the fixed set of paths written by the
    # engine on behalf of EVERY task (currently specs/TODO.md, specs/state.json,
    # specs/events.jsonl), never declarable in any one task's own file_scope,
    # so none of them is ever a genuine excursion no matter which task reports it in
    # modified_files. All three Containment sites now consult this same shared source rather than
    # each hand-copying the list. Decision 2's fallback: a source/resolution failure splices the
    # hardcoded two-literal pair instead, so a library failure reproduces today's admitted scope
    # exactly and never narrows it. Deliberately not derived from $STATE_FILE itself: if
    # $STATE_FILE is ever relocated, review this splice together with WORK (i)'s independent
    # stage_paths seed below, which this allowlist does not replace.
    engine_written_paths_json="$(engine_written_state_paths 2>/dev/null)" || engine_written_paths_json=""
    if [ -n "$engine_written_paths_json" ] \
       && echo "$engine_written_paths_json" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
      spliced_state_fsj=$(echo "$effective_file_scope_json" | jq -c --argjson d "$engine_written_paths_json" '. + $d' 2>/dev/null) && effective_file_scope_json="$spliced_state_fsj"
    else
      spliced_state_fsj=$(echo "$effective_file_scope_json" | jq -c '. + ["specs/TODO.md", "specs/state.json"]' 2>/dev/null) && effective_file_scope_json="$spliced_state_fsj"
    fi
    # Extension-manifest widening (one of three Containment sites -- see
    # git-staging-scope.md's "Three Containment sites, not one"): widens
    # effective_file_scope_json, for THIS comparison only, with a touched extension's own
    # manifest.json whenever modified_files_json also names a path under that same extension's
    # scripts/ tree (scripts/deprecated/ excluded). Mirrors git-commit-phase.sh's own
    # Containment Self-Check splice of the same name (Site 2) verbatim: full relative path
    # under scripts/ (not basename), scripts/deprecated/* excluded, extension prefix taken from
    # the matching entry itself (never a hardcoded "agent-system/" literal). Local-only, exactly
    # like the three splices above: mutates effective_file_scope_json for this comparison alone
    # and is NEVER written back to specs/state.json's declared file_scope, so the
    # batch-admission gate's conflict-detection input is untouched. Derivation is a pure string
    # operation over modified_files_json entries already in hand -- no filesystem, git, or
    # external lookup -- so fail-open here is structural, not conditional: an entry matching
    # nothing contributes nothing, and nothing in this loop can introduce a new failure mode.
    _cse_ext_manifests=()
    while IFS= read -r _cse_ext_entry; do
      [ -n "$_cse_ext_entry" ] || continue
      case "$_cse_ext_entry" in
        */extensions/*/scripts/deprecated/* | extensions/*/scripts/deprecated/*)
          ;;
        */extensions/*/scripts/* | extensions/*/scripts/*)
          _cse_ext_prefix="${_cse_ext_entry%%/scripts/*}"
          _cse_ext_manifests+=("${_cse_ext_prefix}/manifest.json")
          ;;
      esac
    done < <(echo "$modified_files_json" | jq -r '.[]? // empty' 2>/dev/null)
    if [ "${#_cse_ext_manifests[@]}" -gt 0 ]; then
      _cse_ext_manifests_json=$(jq -c -n --args '$ARGS.positional' "${_cse_ext_manifests[@]}" 2>/dev/null) || _cse_ext_manifests_json='[]'
      spliced_ext_fsj=$(echo "$effective_file_scope_json" | jq -c --argjson d "$_cse_ext_manifests_json" '. + $d' 2>/dev/null) && effective_file_scope_json="$spliced_ext_fsj"
    fi
    # Containment classification -- scripts/lib/containment-predicate-lib.sh's shared,
    # boundary-correct, trailing-slash-normalizing predicate (containment_predicate_is_contained),
    # consumed here instead of the bare jq `startswith` filter this replaces. That filter had no
    # path-boundary check (a declared entry that is a string PREFIX of a non-child sibling path
    # was wrongly admitted) and no trailing-slash normalization; the shared predicate closes both
    # gaps while remaining a strict superset of every input the old filter classified correctly
    # (see the library's own header for the full rule).
    #   MALFORMED-SCOPE GUARD (deliberate, not a side effect): the `length > 0` guard this
    # function preserves unchanged above can pass for a non-array JSON value too -- jq's
    # `length` on a bare JSON string counts characters, not array members -- so a non-array
    # effective_file_scope_json (or an array holding a non-string member, which survives every
    # splice above unchanged) can reach this point. This explicit type check, mirroring the
    # validate-before-use convention every other splice in this function already follows (see
    # the engine-written-state and derived-output splices above), is the DELIBERATE fail-open
    # path for that case: nothing is classified as an excursion. The bare jq filter this
    # replaces reached the same fail-open outcome on the same malformed input, but only by
    # accident -- `$fs[]`/`startswith($f)` throws a jq type error on a non-array or
    # non-string member, and that error's own `|| excursions_json='[]'` fallback is what
    # produced "nothing dropped". This check makes that same posture explicit and tested
    # instead of relying on a jq runtime error to produce it.
    if echo "$effective_file_scope_json" | jq -e 'type == "array" and (all(.[]?; type == "string"))' >/dev/null 2>&1; then
      # Read effective_file_scope_json into a bash array once, classify each modified_files
      # entry with the shared predicate, and re-serialize the non-members into excursions_json
      # via `jq --args` (positional string args, so an entry needing no further escaping
      # round-trips byte-for-byte).
      #   FAIL-OPEN: if the shared predicate function never became available (library failed to
      # source above), this falls back to the EXACT prior jq filter, reproducing today's admitted
      # scope exactly rather than narrowing it or aborting -- Decision 2's precedent, mirrored
      # here rather than re-derived.
      effective_file_scope_arr=()
      while IFS= read -r _cse_entry; do
        [ -n "$_cse_entry" ] && effective_file_scope_arr+=("$_cse_entry")
      done < <(echo "$effective_file_scope_json" | jq -r '.[]?' 2>/dev/null)
      if command -v containment_predicate_is_contained >/dev/null 2>&1; then
        _cse_excursions=()
        while IFS= read -r _cse_mf; do
          [ -n "$_cse_mf" ] || continue
          if ! containment_predicate_is_contained "$_cse_mf" effective_file_scope_arr; then
            _cse_excursions+=("$_cse_mf")
          fi
        done < <(echo "$modified_files_json" | jq -r '.[]? // empty' 2>/dev/null)
        if [ "${#_cse_excursions[@]}" -gt 0 ]; then
          excursions_json=$(jq -c -n --args '$ARGS.positional' "${_cse_excursions[@]}" 2>/dev/null) || excursions_json='[]'
        else
          excursions_json='[]'
        fi
      else
        # NOTE: the `any($fs[]; . as $f | ...)` re-binding is load-bearing, not stylistic —
        # piping `$p` into `startswith(.)` directly (`$p | startswith(.)`) rebinds `.` to `$p`
        # itself for the argument's own evaluation (jq evaluates a builtin's argument against
        # ITS OWN input, i.e. the value just piped in), making `startswith(.)` degenerate to
        # `startswith($p)` — always true. Capturing the generator's value into `$f` before
        # touching `.` sidesteps this entirely.
        excursions_json=$(jq -c -n --argjson mf "$modified_files_json" --argjson fs "$effective_file_scope_json" \
          '[$mf[] | select(. as $p | any($fs[]; . as $f | $p == $f or ($p | startswith($f))) | not)]' 2>/dev/null) || excursions_json='[]'
      fi
    else
      excursions_json='[]'
    fi
    excursion_count=$(echo "$excursions_json" | jq 'length' 2>/dev/null) || excursion_count=0
    if [ "$excursion_count" -gt 0 ]; then
      [ "$excursion_quiet" = "quiet" ] || echo "${notice_prefix} ADVISORY: task ${task_number} reported modified_files outside its declared file_scope: $(echo "$excursions_json" | jq -c '.')  (detection only — no gate, no exit-code, no verdict effect)." >&2
    fi
  fi
}

# commit_leftover_work -- for a just-implemented task whose phase-accounting gate passed:
# commit the reported modified_files that still differ from HEAD, BEFORE the landing check and
# the completion status write. The landing verification refuses a completion while work sits in
# the working tree that no commit carries, so this commit has to come first; the per-cycle
# commit at WORK (i) then carries the state files the status write changed.
#   - Scope first: `proposed_file_scope` from the return metadata is union-merged into the
#     task's file_scope here, the same additive merge the completion write performs, so a path
#     an in-dispatch phase commit dropped as an excursion and proposed can be staged now.
#   - Excursions: compute_scope_excursions decides them; a flagged path is dropped
#     (drop-and-warn, never refuse) and WORK (i) prints its EXCURSION DROPPED line.
#   - Paths under the state territory (BATCH_ADMISSION_STATE_TERRITORY: the task directory, the
#     state files) are left to the per-cycle commit at WORK (i), which stages them with the
#     status the completion write produces. The landing verification does not read them.
#   - Only a path with a pending change is passed on, so a dispatch that committed all of its own
#     work makes no commit call at all.
#   - The subject follows the task's commit convention and never reads "complete implementation".
# Exit handling, per context/standards/git-staging-scope.md's exit-code table: 0 a commit
# landed; 1 nothing to commit; 2, 3, 4 and 5 mean the leftover work did not land, so
# landing_refusal is set and the caller skips the status write, leaving the task in flight;
# every other code (6, 7, 8, 9, or an unrecognized one) proceeds, and the landing verification
# decides.
commit_leftover_work() {
  local proposed f rel member in_territory rc=0 note
  local -a leftover=()
  proposed=$(jq -c '(.proposed_file_scope // []) | if type == "array" then map(select(type == "string")) else [] end' \
    "${TASK_DIR}/.return-meta.json" 2>/dev/null) || proposed='[]'
  if [ -n "$proposed" ] && [ "$proposed" != "[]" ]; then
    bash "${SCRIPT_DIR}/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)).file_scope =
        ((((.active_projects[] | select(.project_number == $num)).file_scope // []) + $add) | unique)' \
      --session-id "$session_id" \
      --argjson num "$task_number" --argjson add "$proposed" \
      || echo "${notice_prefix} WARNING: Failed to merge proposed_file_scope ahead of the leftover commit (non-blocking)" >&2
  fi
  compute_scope_excursions quiet
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    # An excursion is dropped here without a line of its own: WORK (i) reports the same path
    # with its EXCURSION DROPPED line later in this run.
    jq -e --arg p "$f" 'any(.[]; . == $p)' <<<"$excursions_json" >/dev/null 2>&1 && continue
    rel="${f#"$PROJECT_ROOT"/}"
    rel="${rel#./}"
    in_territory=false
    for member in "${BATCH_ADMISSION_STATE_TERRITORY[@]:-specs}"; do
      case "$rel" in "$member"|"$member"/*) in_territory=true ;; esac
    done
    [ "$in_territory" = "true" ] && continue
    [ -n "$(git -C "$PROJECT_ROOT" status --porcelain --untracked-files=all -- "$f" 2>/dev/null)" ] || continue
    leftover+=("$f")
  done < <(jq -r '.[]? // empty' <<<"$modified_files_json")
  [ "${#leftover[@]}" -gt 0 ] || return 0

  bash "${SCRIPT_DIR}/git-commit-scoped.sh" \
    --message "task ${task_number}: land leftover implementation work" \
    --session "$session_id" \
    --task "$task_number" \
    -- "${leftover[@]}" || rc=$?
  case "$rc" in
    0) echo "${notice_prefix} LEFTOVER COMMITTED: ${#leftover[@]} reported path(s) of task ${task_number} that no commit carried were committed ahead of the completion write." >&2 ;;
    2|3|4|5)
      # shellcheck disable=SC2034  # read by the caller and by every completion-gating site
      landing_refusal=true
      note="git-commit-scoped.sh exited ${rc} for task ${task_number}'s leftover-work commit (see context/standards/git-staging-scope.md's exit-code table for this code's meaning). The work is on disk, UNCOMMITTED, so the completion status write is refused this cycle and the task is left at its current in-flight status. Commit the named path(s) under the task's subject convention, then re-run."
      echo "${notice_prefix} ERROR: ${note}" >&2
      bash "${SCRIPT_DIR}/issue-record.sh" --task-dir "$TASK_DIR" \
        --kind issue --class "landing verification" --severity costly \
        --phase implement --resolution open --suggested-channel fix_now \
        --what-happened "$note" \
        ${handoff_dispatch_seq:+--dispatch-seq "$handoff_dispatch_seq"} \
        --session "$session_id" \
        >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
      ;;
    *) : ;;
  esac
  return 0
}

# ─── WORK (f): status transition, completion-claim gate, completion propagation ────────────────
offschema_dispatch_status=false
implemented_gate_passed="null"
inferred_phase=""
# Four now-adjacent, independent questions, each with its own flag:
#   implemented_gate_passed  -- phase accounting: "is the plan actually done".
#   deploy_pending_refusal   -- "did the status WRITE itself get refused by the completion-deploy
#                                gate (update-task-status.sh's exit 6)".
#   derived_staleness_refusal -- "did a repo-declared, build-free derived-artifact probe
#                                (scripts/lib/derived-artifact-probe-lib.sh) fail for this
#                                implement-phase dispatch". See
#                                context/standards/repo-level-declarations.md for the declaration
#                                point and context/standards/postflight-tool-restrictions.md for
#                                why this Bash invocation is a sanctioned exception.
#   landing_refusal -- "did the task's work fail to land: the leftover-work commit ahead of the
#                                completion write did not land, or the landing verification
#                                refused the status write itself (update-task-status.sh's exit
#                                7), for this implement-phase dispatch". Set
#                                only inside the `implemented)` case below (the one place a
#                                completion status write is attempted); initialized false here so
#                                every downstream read sees a bound value regardless of which
#                                dispatch_status branch actually ran.
# A phase-accounting pass with any refusal flag true must not read as verdict=ok / "complete
# implementation": the task is still, in fact, sitting at its current in-flight status in
# state.json. See the postflight_rc capture and the pre-case probe call below.
deploy_pending_refusal="false"
derived_staleness_refusal="false"
landing_refusal="false"

if [ "$force_invoked" = "true" ]; then
  clamp_mode="monotonic-max"
else
  clamp_mode=""
fi

research_gate_failed=false
if [ "$have_outcome" = "true" ]; then
  # ─── Blocking derived-artifact staleness probe (GOAL (1) half) ───────────────────────────────
  # Scoped to phase=implement only (dispatch_status-independent -- a failed/partial/blocked
  # implement dispatch gets no benefit from this check, but it costs nothing to skip it there
  # either way). Runs under BOTH live and --dry-run (a read-only check, matching
  # skill_gate_completion_claim's own posture) -- no status write is attempted under --dry-run
  # regardless, so there is nothing to gate there. See
  # scripts/lib/derived-artifact-probe-lib.sh's header for the full fail-open/bounded-execution
  # contract; a repo declaring no `derived_artifact_probes` key executes zero probes here and
  # this block is a strict no-op.
  if [ "$phase" = "implement" ]; then
    if ! derived_probe_run_all "$PROJECT_ROOT" "$notice_prefix"; then
      derived_staleness_refusal=true
      echo "${notice_prefix} DERIVED-STALENESS: task ${task_number}'s declared derived-artifact probe(s) failed (see failure line(s) above) -- the implemented/completed transition will be refused this cycle and the task left at its current in-flight status." >&2
    fi
  fi
  case "$dispatch_status" in
    researched)
      # ─── Research report-file gate ────────────────────────────────────────────────────────────
      # A "researched" dispatch_status is trusted only when BOTH (i) artifact_path is non-empty
      # and resolves to an existing, non-empty file, resolved against the repo root the same way
      # TASK_DIR/STATE_FILE are resolved at the top of this script (relative paths are the
      # documented convention for artifacts[0].path), and (ii) .return-meta.json itself exists
      # and is non-empty. Neither check ever reads report/return-meta PROSE — both are existence
      # and non-emptiness probes only, preserving the Context Flatness constraint.
      report_gate_ok=false
      resolved_report_path=""
      if [ -n "$artifact_path" ] && [ "$artifact_path" != "null" ]; then
        case "$artifact_path" in
          /*) resolved_report_path="$artifact_path" ;;
          *)  resolved_report_path="${PROJECT_ROOT}/${artifact_path}" ;;
        esac
        if [ -s "$resolved_report_path" ] && [ -s "${TASK_DIR}/.return-meta.json" ]; then
          report_gate_ok=true
        fi
      fi
      if [ "$report_gate_ok" = "true" ]; then
        if is_live; then
          # No per-call-site >&2: the entry-point exec 3>&1 1>&2 redirect above already routes
          # this call's stdout to the diagnostic stream structurally.
          skill_postflight_update "$task_number" "research" "$session_id" "$dispatch_status" "" "$TASK_DIR" "$clamp_mode"
        else
          echo "${notice_prefix} [dry-run] would transition task ${task_number} to researched — no write performed." >&2
        fi
      else
        research_gate_failed=true
        echo "${notice_prefix} ERROR: research dispatch reported status=researched but the report file or .return-meta.json is missing or empty (artifact_path='${artifact_path:-<empty>}', resolved='${resolved_report_path:-<none>}') — refusing the researched transition; task status is left unchanged." >&2
        if is_live; then
          record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
            --defect-class ARTIFACTS_MISSING_ON_SUCCESS \
            --detecting-site "${detecting_site_prefix}:cycle-postflight-research-report-gate" \
            --task "$task_number" --session "$session_id" \
            --message "researched dispatch reported success but report file or .return-meta.json is missing or empty (artifact_path='${artifact_path:-<empty>}')" \
            --attributed-path "$attributed_path" \
            ) || echo "Note: system-defect recording failed (non-fatal)" >&2
          skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
            "ARTIFACTS_MISSING_ON_SUCCESS" "$attributed_path" \
            "${detecting_site_prefix}:cycle-postflight-research-report-gate" \
            "researched dispatch reported success but report file or .return-meta.json is missing or empty (artifact_path='${artifact_path:-<empty>}')" \
            "$record_result"
        else
          echo "${notice_prefix} [dry-run] would record ARTIFACTS_MISSING_ON_SUCCESS (research report gate) — no write performed." >&2
        fi
      fi
      ;;
    planned)
      if is_live; then
        # No per-call-site >&2: the entry-point exec 3>&1 1>&2 redirect above already routes
        # this call's stdout to the diagnostic stream structurally.
        skill_postflight_update "$task_number" "plan" "$session_id" "$dispatch_status" "" "$TASK_DIR" "$clamp_mode"
      else
        echo "${notice_prefix} [dry-run] would transition task ${task_number} to planned — no write performed." >&2
      fi
      ;;
    implemented)
      # skill_gate_completion_claim is a pure decision function (see is_live()'s own header
      # comment for its one KNOWN, DELIBERATE non-gated internal side effect) — always called,
      # even under --dry-run, so implemented_gate_passed is always a real decision in the output.
      if skill_gate_completion_claim "$task_number" "$phases_completed" "$phases_total" \
           "$plan_markers_verified" "$notice_prefix"; then
        implemented_gate_passed=true

        # ─── Skeleton follow-up reporting (report-only; never auto-files tasks) ─────────────────
        # A strategic-sorry skeleton plan (handoff.skeleton == true) still reaches [COMPLETED]
        # through this ordinary completion-claim gate above -- see
        # context/standards/status-markers.md's [COMPLETED] subsection. The single-task engine's
        # deleted skeleton-exhaustion branch did three things (route via pr_ready, propagate a
        # summary, report sorry_inventory[] follow-ups); the first is moot under the batch engine
        # (pr_ready is type=pr-only) and the second is already owned by
        # skill_orchestrate_propagate_completion below. Only the third was lost, so this block
        # restores ONLY the reporting -- stderr, completion_summary, and the append-only
        # skeleton_follow_ups state.json field -- without touching skill_gate_completion_claim.
        #
        # `handoff` is set ONLY on the handoff-present path (never on the recovery/return-meta
        # path, where `skeleton`/`sorry_inventory` cannot appear -- those are handoff-only
        # fields), so read via "${handoff:-null}": an unset `handoff` degrades to a harmless
        # `null` read rather than an unbound-variable error. No $hard_mode gate is applied: a
        # base-mode handoff never populates these fields, so the read is a no-op there -- the
        # same unconditional-read posture already used for phases_completed/phases_total above.
        skeleton_flag=$(echo "${handoff:-null}" | jq -r '.skeleton // false' 2>/dev/null) || skeleton_flag=false
        skeleton_follow_ups=$(echo "${handoff:-null}" | jq -c \
          --argjson cycle "${cycle_count:-0}" --arg sid "$session_id" \
          '[(.sorry_inventory // [])[] | select(.strategic == true) |
            . + {recorded_cycle: $cycle, session_id: $sid}]' 2>/dev/null) || skeleton_follow_ups='[]'
        [ -z "$skeleton_flag" ] && skeleton_flag=false
        [ -z "$skeleton_follow_ups" ] && skeleton_follow_ups='[]'
        skeleton_active=false
        if [ "$skeleton_flag" = "true" ] && [ "$skeleton_follow_ups" != "[]" ]; then
          skeleton_active=true
          # Read-only stderr report -- runs under both live and --dry-run, matching every other
          # diagnostic-only echo in this script. Iterated via `while read`, never a word-split
          # `for`, so an assumption/follow_up_task containing spaces is not mis-split.
          while IFS= read -r skel_line; do
            echo "${notice_prefix} SKELETON FOLLOW-UP: ${skel_line}" >&2
          done < <(echo "$skeleton_follow_ups" | jq -r '.[] | "\(.file):\(.line) — \(.assumption) (owner: \(.follow_up_task))"' 2>/dev/null)
        fi

        if is_live; then
          # ─── Leftover work, committed ahead of the landing check and the status write ──────────
          # See commit_leftover_work's own header. A failure there (exit 2 to 5) sets
          # landing_refusal, which every completion-gating site below reads.
          landing_refusal="false"
          commit_leftover_work
          # The landing verification itself runs inside the status write below:
          # update-task-status.sh calls task-landing-verify.sh ahead of its state write and
          # exits 7, writing nothing, when the task's work is not verifiably on the integration
          # branch. The exit-7 arm after the write turns that into landing_refusal.

          # ─── Derived-artifact staleness gate (GOAL (1) half) ──────────────────────────────────
          # A refusal computed above, before this case statement, overrides this otherwise-
          # passing phase-accounting gate exactly the way deploy_pending_refusal overrides it
          # below (postflight_rc==6): skip the status write entirely, leaving state.json at its
          # current in-flight status, rather than claiming completion the repo's own declared
          # probe says is not yet earned. A leftover-commit refusal computed immediately above
          # joins this same gating condition, so either refusal alone is sufficient to skip the
          # write.
          if [ "$derived_staleness_refusal" = "true" ]; then
            echo "${notice_prefix} DERIVED-STALENESS: skipping task ${task_number}'s completion status write — the task remains at its current in-flight status (see DERIVED-STALENESS failure line(s) above). Fix the declared probe's underlying cause and re-run." >&2
            issue_args=(--task-dir "$TASK_DIR" --kind issue --class "derived artifact staleness" \
              --severity costly --phase implement \
              --what-happened "Task ${task_number}'s declared derived-artifact probe(s) failed at implement postflight; the completion status write was skipped and the task was left at its current in-flight status." \
              --resolution worked_around --suggested-channel fix_now --session "$session_id")
            [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
            bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
              >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
          elif [ "$landing_refusal" = "true" ]; then
            : # Already reported and recorded above; nothing further to do here but skip the write.
          else
          # No per-call-site >&2 on either call below: the entry-point exec 3>&1 1>&2 redirect
          # above already routes their stdout to the diagnostic stream structurally.
          #
          # Capture skill_postflight_update's own return code (it already returns
          # update-task-status.sh's rc verbatim — see that function's header comment in
          # skill-base.sh) rather than discarding it. postflight_rc==6 means the postflight
          # completion-deploy gate refused this transition: state.json was NOT updated to
          # "completed", so verdict/commit-message below must not claim it was.
          #
          # NO RETRY HERE, DELIBERATELY: unlike command-gate-out.sh:211 (the single-task
          # completion path, which triggers an automated redeploy and retries the status write
          # exactly once after it), this per-cycle batch postflight adds NO redeploy trigger of
          # its own -- see the Concurrency Posture recorded at WORK (j) below and in
          # context/patterns/batch-orchestration-guardrails.md's completion-deploy-gate
          # subsection. Convergence is deferred to the Inter-Cycle Redeploy Checkpoint in
          # orchestrate-cycle-plan.sh, which runs at the one point in the batch loop with no
          # dispatch in flight. There is therefore nothing to retry at this call site.
          postflight_rc=0
          skill_postflight_update "$task_number" "implement" "$session_id" "$dispatch_status" "warn" "$TASK_DIR" "$clamp_mode" || postflight_rc=$?
          # Deploying earlier in the cycle (ahead of this sweep) to avoid the exit-6 refusal
          # below was evaluated and intentionally not built -- see
          # context/patterns/batch-orchestration-guardrails.md's "A Pre-Postflight-Sweep Deploy
          # Trigger: Evaluated, Intentionally Not Built" subsection for the full reasoning.
          if [ "$postflight_rc" -eq 6 ]; then
            deploy_pending_refusal=true
            echo "${notice_prefix} DEPLOY-PENDING: task ${task_number}'s postflight completion write was refused by the completion-deploy gate (exit 6). The task remains at its current in-flight status; the next cycle's Inter-Cycle Redeploy Checkpoint (orchestrate-cycle-plan.sh) deploys and then automatically reconciles this task's status -- no manual action needed unless that deploy or its post-deploy verify fails, in which case the checkpoint emits its own named WARNING there and states the remedy." >&2
            # Record ONLY this sub-path (a genuine anomaly: the status write itself did not
            # land) -- the ordinary partial)/infra_exempt_cycle "defer" verdicts below are
            # healthy in-flight continuations and are deliberately left unrecorded; recording
            # them would flood the log with non-anomalous routine volume.
            issue_args=(--task-dir "$TASK_DIR" --kind issue --class "stale deploy or source-store boundary" \
              --severity costly --phase implement \
              --what-happened "Task ${task_number}'s postflight completion write was refused by the completion-deploy gate (exit 6): the deployed .claude/ tree was stale relative to the source store at completion time. Deferred to the next cycle's Inter-Cycle Redeploy Checkpoint to deploy and reconcile." \
              --resolution worked_around --suggested-channel fix_now --session "$session_id")
            [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
            bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
              >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
          fi
          # postflight_rc==7: the landing verification inside update-task-status.sh refused
          # the completion write (scripts/task-landing-verify.sh printed its own LANDING-REFUSED
          # line naming the check, the path or commit, and the remedy). No state was written and
          # no plan file was stamped, so nothing a completed task gets happens below: no
          # completion propagation, no sapience notes, and landing_refusal keeps the verdict and
          # the commit subject from claiming completion.
          if [ "$postflight_rc" -eq 7 ]; then
            landing_refusal=true
            echo "${notice_prefix} LANDING-REFUSED: task ${task_number}'s completion status write was refused by the landing verification (exit 7) — see the LANDING-REFUSED line from task-landing-verify.sh above for the check, the offending path or commit, and the remedy. No state was written; the task remains at its current in-flight status." >&2
            issue_args=(--task-dir "$TASK_DIR" --kind issue --class "landing verification" \
              --severity costly --phase implement \
              --what-happened "Task ${task_number}'s completion status write was refused by the landing verification (update-task-status.sh exit 7) at implement postflight; no state was written and the task was left at its current in-flight status." \
              --resolution open --suggested-channel fix_now --session "$session_id")
            [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
            bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
              >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
          elif [ "$skeleton_active" = "true" ]; then
            # Resolve the completion JSON once and augment it with a "Skeleton follow-ups" block
            # before handing it to skill_orchestrate_propagate_completion, preserving that
            # helper's documented single-read property (it is passed as precomputed_json rather
            # than left to re-read .return-meta.json itself). `recover_json` is set ONLY on the
            # recovery/return-meta path (the `else` arm far above, ~line 677) -- on this
            # handoff-present path it is reliably empty, so this is effectively always the fresh
            # read, done once here rather than left to this call site's normal argument. This
            # branch is kept entirely separate from the non-skeleton call below (rather than
            # folded into one call via a shared precomputed-json variable) so that call's own
            # line stays byte-for-byte unchanged for every non-skeleton completion.
            skel_completion_json="${recover_json:-}"
            if [ -z "$skel_completion_json" ]; then
              skel_completion_json=$(bash "${SCRIPT_DIR}/orchestrate-recover-outcome.sh" "$TASK_DIR" "$dispatch_start_ts" "$expected_dispatch_seq" 2>/dev/null)
            fi
            [ -z "$skel_completion_json" ] && skel_completion_json='{}'
            skel_pre_summary=$(echo "$skel_completion_json" | jq -r '.completion_summary // ""' 2>/dev/null) || skel_pre_summary=""
            skel_bullets=$(echo "$skeleton_follow_ups" | jq -r '.[] | "- \(.file):\(.line) — \(.assumption) (owner: \(.follow_up_task))"' 2>/dev/null)
            skel_augmented_json=$(echo "$skel_completion_json" | jq --arg block "Skeleton follow-ups (not auto-filed; file with /task):
${skel_bullets}" \
              '.completion_summary = (((.completion_summary // "") + "\n\n" + $block) | ltrimstr("\n\n"))' 2>/dev/null)
            if [ -z "$skel_augmented_json" ]; then
              echo "${notice_prefix} WARNING: failed to augment completion_summary with skeleton follow-ups (jq error) — propagating the unaugmented completion JSON instead." >&2
              skel_augmented_json="$skel_completion_json"
            fi
            if [ -z "$skel_pre_summary" ]; then
              echo "${notice_prefix} WARNING: task completed with empty completion_summary prior to skeleton follow-up augmentation (skeleton=true)" >&2
            fi
            skill_propagate_skeleton_follow_ups "$task_number" "$skeleton_follow_ups" "$session_id"
            skill_orchestrate_propagate_completion "$task_number" "$task_type" "$TASK_DIR" \
              "$dispatch_start_ts" "${skel_augmented_json:-}" "$notice_prefix"
          else
            skill_orchestrate_propagate_completion "$task_number" "$task_type" "$TASK_DIR" \
              "$dispatch_start_ts" "${recover_json:-}" "$notice_prefix"
          fi
          # Sapience postflight note write: gated on postflight_rc==0 specifically, not merely
          # on reaching this point. postflight_rc==6 above means the completion-deploy gate
          # refused the transition and state.json was NOT updated to "completed" -- writing
          # notes here would be a permanent vault write for a task that is still in flight. The
          # deferred/reconcile path wires the matching calls for the task this defers to.
          if [ "$postflight_rc" -eq 0 ]; then
            [ -f "${SKILL_REPO_ROOT}/.claude/scripts/postflight-sapience-notes.sh" ] && bash \
              "${SKILL_REPO_ROOT}/.claude/scripts/postflight-sapience-notes.sh" --task-dir "$TASK_DIR" \
              --task "$task_number" --session-id "$session_id" --phase implement \
              ${handoff_dispatch_seq:+--dispatch-seq "$handoff_dispatch_seq"} || echo "Note: postflight sapience note write failed (non-fatal)" >&2
            # Scribe-pass pre-check (core dimension, always on -- never presence-guarded the way
            # the sapience call above is, since scribe-agent/postflight-scribe-pass.sh ship with
            # core itself rather than an optional extension). Same gating as the sapience call
            # (postflight_rc==0 only -- see that call's own comment immediately above for why),
            # and the same two-call-site anchoring shape: this script's own $defect_store is
            # passed through so a due layer can be emitted as an aux_dispatch[] row THIS SAME
            # invocation, in addition to the durable .scribe-pending.json carrier
            # postflight-scribe-pass.sh always writes regardless.
            bash "${SCRIPT_DIR}/postflight-scribe-pass.sh" --task-dir "$TASK_DIR" \
              --task "$task_number" --session-id "$session_id" --phase implement \
              --defect-store "$defect_store" \
              ${handoff_dispatch_seq:+--dispatch-seq "$handoff_dispatch_seq"} || echo "Note: scribe-pass pre-check failed (non-fatal)" >&2
          fi
          fi
        else
          echo "${notice_prefix} [dry-run] would transition task ${task_number} to completed and propagate completion_summary/roadmap_items — no write performed." >&2
          if [ "$skeleton_active" = "true" ]; then
            skel_count=$(echo "$skeleton_follow_ups" | jq 'length' 2>/dev/null) || skel_count=0
            echo "${notice_prefix} [dry-run] would record ${skel_count} skeleton follow-up(s) and augment completion_summary — no write performed." >&2
          fi
          echo "${notice_prefix} [dry-run] would also attempt a postflight sapience note write — no write performed." >&2
        fi
      else
        implemented_gate_passed=false
        # Case 3/3 (phases_total==0 AND plan_markers_verified != "true") already recorded inside
        # the gate; re-derive that case here for the caller-side observation log. Case 1 (phases
        # accounting present, incomplete) is an ordinary refuse and is NOT a defect.
        if [ "${phases_total:-0}" -eq 0 ] && [ "${plan_markers_verified:-}" != "true" ]; then
          if is_live; then
            skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
              "META_MISSING_AFTER_NARRATION" "$attributed_path" \
              "scripts/skill-base.sh:skill_gate_completion_claim" \
              "completion claimed with phases_total=0 and unverified plan markers" ""
          else
            echo "${notice_prefix} [dry-run] would record META_MISSING_AFTER_NARRATION — no write performed." >&2
          fi
        fi
      fi
      ;;
    partial)
      # Blocker-gated status write: a `partial` outcome carrying a non-empty handoff `blockers[]`
      # (no continuation pointer) writes status="partial" to state.json, which is what makes
      # orchestrate-triage-classify.sh's "partial + blockers, no continuation -> needs_human"
      # table row reachable (see that script's table, currently ~line 79). An ordinary
      # in-progress partial (empty blockers[]) writes nothing, preserving today's defer/immediate
      # -retry behavior byte-for-byte.
      partial_blocker_count=$(echo "${handoff:-null}" | jq -r '(.blockers // []) | length' 2>/dev/null)
      case "$partial_blocker_count" in ''|*[!0-9]*) partial_blocker_count=0 ;; esac
      if [ "$partial_blocker_count" -gt 0 ]; then
        if is_live; then
          # No per-call-site >&2: the entry-point exec 3>&1 1>&2 redirect above already routes
          # this call's stdout to the diagnostic stream structurally.
          skill_postflight_update "$task_number" "implement" "$session_id" "$dispatch_status" "" "$TASK_DIR" "$clamp_mode"
          # MIRROR obligation (context/formats/issue-log.md's handoff blockers[] relation
          # verdict): the handoff's blockers[] is overwritten on the next dispatch; this log is
          # not. Co-located with the state.json transition it mirrors, same arm.
          #
          # Rendering format, decided explicitly rather than left implicit in the jq expression:
          # one semicolon-separated clause per blocker entry; within a clause, pipe-separated
          # segments in this fixed order: phase/target (always rendered, each falling back to
          # the empty string when absent -- the only two subfields validate-handoff.sh
          # requires), then goal: (verbatim_goal -- placed first among the optional segments
          # because it is the highest-value field this render was dropping), then tried:
          # (what_was_tried), then failed: (why_it_failed). Each of goal:/tried:/failed: is
          # omitted in its entirety -- separator included -- when its subfield is absent or
          # empty.
          #
          # This one substitution deliberately carries no 2>/dev/null, unlike every other jq
          # redirect in this script (including the partial_blocker_count substitution a few
          # lines above, whose numeric-sanitizing `case` idiom depends on a quiet empty result):
          # a jq failure here now surfaces on this script's own diagnostic stream instead of
          # being silently swallowed into the generic fallback below. The `[ -z ... ]` fallback
          # still fires identically on an empty result either way -- only the visibility of
          # *why* the result came back empty changes.
          # RETIRED-SHAPE RECOVERY: `target` is the canonical field (handoff-schema.md), but an
          # entry carrying the retired `{phase, description}` shape instead rendered as the bare
          # non-empty string "phase N: " under the previous expression -- non-empty, so the
          # `[ -z ... ]` fallback below could not fire, and the entry's whole description was
          # discarded on a path where nothing downstream could recover it (the orchestrator then
          # propagates "Unspecified blocker" into the aux chain). Recover `.description`
          # (and `.resume_hint`) when `target` is absent, and LABEL the recovery inline so the
          # schema violation stays visible rather than being silently normalised away: the
          # validator's own missing-`target` warning remains the place it is reported as a defect.
          partial_blockers_detail=$(echo "${handoff:-null}" | jq -r '(.blockers // []) | map(if type == "object" then "phase \(.phase // ""): " + (if (.target // "") != "" then (.target) elif (.description // "") != "" then ("[retired {description} shape, no target] " + .description) else "" end) + (if (.verbatim_goal // "") != "" then " | goal: \(.verbatim_goal)" else "" end) + (if (.what_was_tried // "") != "" then " | tried: \(.what_was_tried)" else "" end) + (if (.why_it_failed // "") != "" then " | failed: \(.why_it_failed)" else "" end) + (if (.target // "") == "" and (.resume_hint // "") != "" then " | resume: \(.resume_hint)" else "" end) else tostring end) | join("; ")')
          # Also fires when every entry rendered to just "phase N: " with no recoverable text.
          case "$partial_blockers_detail" in
            ""|phase*:\ ) partial_blockers_detail="partial outcome with ${partial_blocker_count} blocker(s) (detail unavailable)" ;;
          esac
          # Identity-keyed dedup: collapses N near-duplicate blocking entries from N partial
          # dispatches against the same unresolved blocker into one. Computed from the
          # schema-guaranteed subfields only (phase, target) -- verbatim_goal/what_was_tried/
          # why_it_failed are present-by-convention, not schema-enforced, and are free text an
          # agent may reword between dispatches, which would make them a fragile key. Reduced to
          # a short stable digest and carried on the recorded entry via tags.blocker_identity
          # (the open `tags` seam issue-log.md documents), so the skip predicate below is an
          # exact JSON field comparison rather than a substring search over what_happened --
          # which this same arm is simultaneously reformatting. No 2>/dev/null on the identity
          # computation itself; a safe empty-string fallback covers a jq failure here.
          # `.description` participates in the key ONLY as a fallback for an absent `target`
          # (same retired-shape recovery as the renderer above): without it, two distinct
          # retired-shape blockers on one phase both key as "N|" and collide, so the second
          # would be silently deduped against the first as a recurrence of the same blocker.
          # A blocker element may be a plain STRING, not an object -- validate-handoff.sh accepts
          # that shorthand explicitly ("String-form blocker: a valid shorthand with no
          # phase/target fields to check"), so indexing `.target` on it unguarded aborts the whole
          # filter with `Cannot index string with string ("target")`. The renderer above already
          # guards with `if type == "object"`; this identity computation must too, and a string
          # blocker keys on its own text (there is no phase to prefix it with).
          partial_blocker_identity_raw=$(echo "${handoff:-null}" | jq -r '[.blockers[]? | if type == "object" then "\(.phase // "")|\(if (.target // "") != "" then .target else (.description // "") end)" else "|" + tostring end] | sort | join(",")')
          partial_blocker_identity=""
          [ -n "$partial_blocker_identity_raw" ] && partial_blocker_identity=$(printf '%s' "$partial_blocker_identity_raw" | sha256sum | awk '{print substr($1,1,16)}')
          # Skip predicate: any read failure, missing issues.jsonl, or unparseable line degrades
          # to "write" -- today's behavior, never a hard failure. No existing line is
          # read-merged or rewritten (the append-only-by-line invariant is honored); the
          # recurrence stays visible in the run log via the diagnostic line below instead of a
          # second issues.jsonl entry. issue-log.md's Occurrence Collapse convention
          # (tags.occurrence) is not used here -- it serves a caller that already knows a repeat
          # count before its first call, which this call site does not.
          partial_matched_entry_id=""
          if [ -n "$partial_blocker_identity" ] && [ -f "$TASK_DIR/issues.jsonl" ]; then
            partial_matched_entry_id=$(jq -r --arg id "$partial_blocker_identity" \
              'select(.resolution == "open" and (.tags.blocker_identity // "") == $id) | .entry_id' \
              "$TASK_DIR/issues.jsonl" 2>/dev/null | tail -n 1)
          fi
          if [ -n "$partial_matched_entry_id" ]; then
            echo "${notice_prefix} blocker-bearing partial: skipping a duplicate issues.jsonl write -- an already-open entry (${partial_matched_entry_id}) carries this same blocker identity." >&2
          else
            # --class: "environment"'s own admission test (issue-log.md's Seed Class Enum) names
            # the local or CI environment (missing binary, version mismatch, permissions) as the
            # cost's cause, which a blocker-bearing partial almost never is. The actual class is
            # not knowable from this postflight's own vantage point, so the value states that
            # honestly rather than guessing; no field in the blockers[] object schema names a
            # class, and inferring one from free-text why_it_failed would be pattern-matching
            # dressed as classification. issue-log.md's Extensibility Rule sanctions recording a
            # new, as-yet-unseeded literal here.
            #
            # --severity: this arm is reachable only inside the `partial_blocker_count -gt 0`
            # guard above, which is a direct instance of the Severity Scale's `blocking` rung
            # (work "could not proceed at all ... the dispatch stalled or had to hand off
            # because of it"), so the value is exact rather than merely defensible and is not
            # moved to reduce downstream channel volume.
            #
            # Suppression on `user_decision` presence was considered and dropped: at this arm's
            # vantage point the relay (this script's own later WORK (e) block) has not yet run,
            # and user-decision-contract.md documents the payload as producer-owned and
            # relayed-never-resolved, so presence here means "being asked now", not "answered"
            # -- no mechanical test for "answered" exists at this vantage point. issues.jsonl is
            # also capture-only and never reaches the user mid-run (the ask_user verdict is a
            # structurally separate channel with a different reader), so there is no
            # user-visible duplicate for a suppression to remove.
            issue_args=(--task-dir "$TASK_DIR" --kind issue --class "unresolved task-domain blocker" \
              --severity blocking --phase implement --what-happened "$partial_blockers_detail" \
              --resolution open --suggested-channel follow_up_task --session "$session_id")
            [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
            if [ -n "$partial_blocker_identity" ]; then
              issue_args+=(--tags-json "$(jq -c -n --arg id "$partial_blocker_identity" '{blocker_identity: $id}')")
            fi
            bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
              >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
          fi
        else
          echo "${notice_prefix} [dry-run] would transition task ${task_number} to partial (blocker-bearing) — no write performed." >&2
        fi
      else
        echo "${notice_prefix} Dispatch status '$dispatch_status' — recognized exception outcome. No state.json transition performed; the task remains at its current in-flight status." >&2
      fi
      ;;
    failed|blocked)
      echo "${notice_prefix} Dispatch status '$dispatch_status' — recognized exception outcome. No state.json transition performed; the task remains at its current in-flight status." >&2
      # This is the clearest case where, before this log existed, the only durable trace of a
      # failed/blocked dispatch was the commit subject line -- the handoff/.return-meta.json
      # that carried the real detail is overwritten by the next dispatch. Record it here.
      if is_live; then
        failed_blocked_detail="${dispatch_summary:-}"
        [ -z "$failed_blocked_detail" ] && failed_blocked_detail="dispatch_status '${dispatch_status}' — no further detail available in the handoff summary"
        issue_args=(--task-dir "$TASK_DIR" --kind issue --class "orchestration defect" \
          --severity blocking --phase implement --what-happened "$failed_blocked_detail" \
          --resolution open --suggested-channel agent_system --session "$session_id")
        [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
        bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
          >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
      else
        echo "${notice_prefix} [dry-run] would record a ${dispatch_status} issue-record.sh entry — no write performed." >&2
      fi
      ;;
    needs_research)
      # Planner-only verdict: the planner declined to write a plan and is asking for a research
      # phase. This is always a plan-phase dispatch outcome, so operation="plan" here (matching
      # the "planned)" arm above) -- but skill_postflight_update's own needs_research case arm
      # (see skill-base.sh) resolves the STATE_STATUS to "researching", not "planned", and calls
      # update-task-status.sh with the literal target_status "needs_research" rather than
      # $operation. It also reads research_questions off this dispatch's .return-meta.json and
      # persists it (overwrite-on-write) via --research-questions. Never shares the
      # researched|planned|implemented arms' logic above, and never falls into the off-schema
      # catch-all below: this arm must not set offschema_dispatch_status=true and must not reach
      # system-defect-record.sh.
      #
      # ROUTE-VERDICT PARALLEL ARM (live-inspection finding, not a second implementation): every
      # status-transition arm in THIS file -- researched/planned/implemented/needs_research --
      # delegates its actual state.json write to skill_postflight_update (skill-base.sh); this
      # file never calls update-task-status.sh directly. skill_postflight_update's own
      # researched|planned|implemented and needs_research case arms already read `next` off
      # this dispatch's .return-meta.json and forward it as --route-verdict=/--dispatch-seq= --
      # see skill-base.sh's own comment at that read site. There is therefore no SEPARATE
      # route-verdict persistence to add at this call site: the single skill-base.sh
      # implementation already covers every arm below, exactly as it already covers
      # research_questions here. This note documents that finding rather than re-implementing
      # the same read a second time.
      if is_live; then
        # No per-call-site >&2: the entry-point exec 3>&1 1>&2 redirect above already routes
        # this call's stdout to the diagnostic stream structurally.
        skill_postflight_update "$task_number" "plan" "$session_id" "$dispatch_status" "" "$TASK_DIR" "$clamp_mode"
      else
        echo "${notice_prefix} [dry-run] would transition task ${task_number} to researching (needs_research verdict) and persist research_questions — no write performed." >&2
      fi
      ;;
    *)
      offschema_dispatch_status=true
      case "$artifact_type" in
        report)  inferred_phase="research" ;;
        plan)    inferred_phase="plan" ;;
        summary) inferred_phase="implement" ;;
        *)       inferred_phase="unknown" ;;
      esac
      offschema_display="${dispatch_status:-<empty>}"
      echo "[OFF-SCHEMA DISPATCH STATUS - '${offschema_display}' is not in the handoff status vocabulary (researched|planned|implemented|needs_research|partial|failed|blocked); the dispatch may have SUCCEEDED but its outcome cannot be trusted or applied]" >&2
      echo "${notice_prefix} ERROR: task ${task_number} outcome carries an off-schema dispatch_status. Inferred phase (from artifacts[0].type, naming only — not a success signal): ${inferred_phase}. Remedy: inspect the handoff/.return-meta.json by hand, then re-run /orchestrate ${task_number}${command_suffix}." >&2
      if is_live; then
        record_result=$(bash "${SCRIPT_DIR}/system-defect-record.sh" \
          --defect-class OFF_SCHEMA_STATUS \
          --detecting-site "${detecting_site_prefix}:cycle-postflight-tier-c" \
          --task "$task_number" --session "$session_id" \
          --message "dispatch_status '${offschema_display}' is off-schema" \
          --attributed-path "$attributed_path" \
          ) || echo "Note: system-defect recording failed (non-fatal)" >&2
        skill_orchestrate_append_detected_defect "$defect_store" "$notice_prefix" \
          "OFF_SCHEMA_STATUS" "$attributed_path" "${detecting_site_prefix}:cycle-postflight-tier-c" \
          "dispatch_status '${offschema_display}' is off-schema" "$record_result"
        # Adjacent issue-record.sh call: same event, a second log in its own vocabulary --
        # intended overlap with the system_defect call above, not duplication (see
        # context/formats/issue-log.md's system_defect relation verdict). inferred_phase's
        # "unknown" value maps to issue-record.sh's "other" -- its closed --phase set has no
        # "unknown" member.
        case "$inferred_phase" in
          research|plan|implement) issue_phase_arg="$inferred_phase" ;;
          *) issue_phase_arg="other" ;;
        esac
        issue_args=(--task-dir "$TASK_DIR" --kind issue --class "orchestration defect" \
          --severity costly --phase "$issue_phase_arg" \
          --what-happened "dispatch_status '${offschema_display}' is off-schema (not in the handoff status vocabulary researched|planned|implemented|needs_research|partial|failed|blocked)" \
          --resolution open --suggested-channel agent_system --session "$session_id")
        [ -n "${handoff_dispatch_seq:-}" ] && issue_args+=(--dispatch-seq "$handoff_dispatch_seq")
        bash "${SCRIPT_DIR}/issue-record.sh" "${issue_args[@]}" \
          >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
      else
        echo "${notice_prefix} [dry-run] would record OFF_SCHEMA_STATUS — no write performed." >&2
      fi
      ;;
  esac
fi

# ─── WORK (g): artifact link + artifact-round advance ──────────────────────────────────────────
# Both skipped when the research report gate refused the transition (research_gate_failed=true):
# linking a report/return-meta pair the gate itself just judged missing-or-empty, or advancing
# the artifact round on the strength of that same refused outcome, would contradict the refusal.
if [ "$research_gate_failed" != "true" ] && [ -n "$artifact_path" ] && [ "$artifact_path" != "null" ]; then
  case "$artifact_type" in
    report)  field_name='**Research**'; next_field='**Plan**' ;;
    plan)    field_name='**Plan**';     next_field='**Description**' ;;
    summary) field_name='**Summary**';  next_field='**Description**' ;;
    *)       field_name='**Summary**';  next_field='**Description**' ;;
  esac
  if is_live; then
    # No per-call-site >&2: the entry-point exec 3>&1 1>&2 redirect above already routes this
    # call's stdout to the diagnostic stream structurally.
    skill_link_artifacts "$task_number" "$artifact_path" "$artifact_type" \
      "$artifact_summary" "$field_name" "$next_field" "$session_id"
  else
    echo "${notice_prefix} [dry-run] would link artifact ${artifact_path} (type=${artifact_type}) — no write performed." >&2
  fi
fi

do_artifact_round_advance=false
if [ "$dispatch_status" = "researched" ] && [ "$research_gate_failed" != "true" ]; then
  do_artifact_round_advance=true
elif [ "$force_invoked" = "true" ] && { [ "$dispatch_status" = "planned" ] || [ "$dispatch_status" = "implemented" ]; }; then
  do_artifact_round_advance=true
fi
if [ "$do_artifact_round_advance" = "true" ]; then
  if is_live; then
    echo "${notice_prefix} Advancing next_artifact_number (dispatch_status=${dispatch_status}, force_invoked=${force_invoked})..." >&2
    bash "${SCRIPT_DIR}/state-write.sh" \
      '(.active_projects[] | select(.project_number == $num)).next_artifact_number =
        ((.active_projects[] | select(.project_number == $num)).next_artifact_number // 1) + 1' \
      --session-id "$session_id" \
      --argjson num "$task_number" \
      || echo "${notice_prefix} WARNING: Failed to advance next_artifact_number (non-blocking)" >&2
  else
    echo "${notice_prefix} [dry-run] would advance next_artifact_number (dispatch_status=${dispatch_status}, force_invoked=${force_invoked}) — no write performed." >&2
  fi
fi

# ─── WORK (h): modified_files vs file_scope excursion advisory (detection only) ────────────────
# The comparison itself lives in compute_scope_excursions, defined above WORK (f), because the
# leftover-work commit ahead of the completion write needs its verdict too. This unconditional
# top-level call is the one WORK (i) depends on.
compute_scope_excursions

# ─── WORK (e): user_decision relay ──────────────────────────────────────────────────────────────
# Relayed VERBATIM from whichever source carries it, never re-derived or rephrased. Checked here
# (not earlier) so it reflects the SAME .return-meta.json this run already resolved outcome
# fields from — a fresh read would risk a second file open racing a concurrent writer for no
# benefit, since nothing above this point could have changed the file's own user_decision field.
user_decision_json="null"
if [ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]; then
  hd_ud=$(jq -c '.user_decision // empty' "$handoff_file" 2>/dev/null)
  [ -n "$hd_ud" ] && user_decision_json="$hd_ud"
fi
if [ "$user_decision_json" = "null" ] && [ -f "${TASK_DIR}/.return-meta.json" ]; then
  rm_ud=$(jq -c '.user_decision // empty' "${TASK_DIR}/.return-meta.json" 2>/dev/null)
  [ -n "$rm_ud" ] && user_decision_json="$rm_ud"
fi
if [ "$user_decision_json" != "null" ]; then
  echo "${notice_prefix} USER_DECISION payload present for task ${task_number} — relaying verbatim as verdict=ask_user. Status is left exactly as the agent reported it (${dispatch_status:-<empty>}); this script never asks and never writes .decisions.json." >&2
fi

# ─── Verdict resolution ──────────────────────────────────────────────────────────────────────────
# ask_user takes precedence over every other signal — a pending question is always surfaced,
# regardless of what the status ladder above did with the underlying dispatch_status.
if [ "$user_decision_json" != "null" ]; then
  verdict="ask_user"
elif [ "$offschema_dispatch_status" = "true" ]; then
  verdict="failed"
elif [ "$have_outcome" = "true" ]; then
  case "$dispatch_status" in
    researched)
      # The research report gate (above) always wins here — a refused researched transition is
      # verdict=failed unconditionally, never "defer" or "ok", regardless of what any other
      # signal (e.g. a transport-exempt path) might otherwise suggest. halt stays false: this is
      # an in-vocabulary dispatch_status, not an off-schema one.
      if [ "$research_gate_failed" = "true" ]; then verdict="failed"; else verdict="ok"; fi
      ;;
    planned) verdict="ok" ;;
    implemented)
      # A deploy-pending refusal (postflight_rc==6, see WORK (f) above) OR a derived-staleness
      # refusal (a declared probe failed, see the pre-case probe call above) overrides an
      # otherwise-passing phase-accounting gate: the status write itself did not land, so this is
      # exactly the "in-flight, retry the same phase next cycle" case "defer" already means
      # everywhere else in this script -- reusing that vocabulary rather than inventing a new
      # verdict value.
      if [ "$implemented_gate_passed" = "true" ] && [ "$deploy_pending_refusal" != "true" ] && [ "$derived_staleness_refusal" != "true" ] && [ "$landing_refusal" != "true" ]; then
        verdict="ok"
      else
        verdict="defer"
      fi
      ;;
    partial) verdict="defer" ;;
    failed)  verdict="failed" ;;
    blocked) verdict="blocked" ;;
    # needs_research is its own verdict, deliberately NOT "defer": "defer" means "in-flight,
    # retry the SAME phase next cycle" (its established meaning throughout this script), which is
    # semantically wrong here -- the phase actually changes from plan to research. halt stays
    # false (see the halt-decision comment block below), matching every other non-halting verdict.
    needs_research) verdict="needs_research" ;;
    *)       verdict="failed" ;;
  esac
elif [ "$infra_exempt_cycle" = "true" ]; then
  verdict="defer"
elif [ "$decline_reason" = "META_SUPERSEDED_NOOP" ]; then
  # This dispatch correctly recognized its own supersession at the freshness precheck and
  # aborted before doing any work -- see the META_SUPERSEDED_NOOP case arm above. "defer" (this
  # script's own established "in-flight, retry the SAME phase next cycle" meaning) is the
  # correct verdict, not "failed": nothing went wrong, there is nothing to charge, and a fresh
  # dispatch at a NEW (non-superseded) dispatch_seq trivially supersedes this one in turn. MUST
  # NOT fall through to the final else branch below, which exists specifically for the
  # genuinely-failed case and feeds the historical "Add to failed_tasks" fallback.
  verdict="defer"
else
  # Genuinely missing handoff, recovery also declined, not an infra-exempt cycle — the historical
  # multi-task fallback ("Add to failed_tasks") applies uniformly to both engines here.
  verdict="failed"
fi

# ─── WORK (k): hard-mode churn detection; base-mode drift and blocker-research aux signals ─────
# Informational only — none of this ever changes verdict/halt/infra_exempt_cycle, and every write
# below targets `$defect_store` (the same loop-guard-file-or-multi-state-file resolution WORK (d)
# already uses), never state.json. `aux_pending[task]` is read and cleared by the NEXT cycle's
# orchestrate-cycle-plan.sh, which turns it into an `aux_dispatch[]` row (Decision 2) — this
# script never dispatches anything itself.
churn_verdict_json="null"
aux_signal_json="null"
if [ "$hard_mode" = "true" ] && [ "$have_outcome" = "true" ] && [ -n "${handoff:-}" ]; then
  # H6/H5 (Decision 3): the churn signature and three-strikes threshold require a genuine
  # handoff (blockers is a handoff-only field) — mirrors single-task Stage 5b's own
  # `[ -n "${handoff:-}" ]` presence gate exactly, never applied on the return-meta recovery path.
  churn_blockers_json=$(echo "$handoff" | jq -c '.blockers // []' 2>/dev/null) || churn_blockers_json="[]"
  if is_live; then
    churn_verdict_json=$(bash "${SCRIPT_DIR}/orchestrate-churn.sh" \
      --task-dir "$TASK_DIR" --dispatch-status "$dispatch_status" \
      --blockers "$churn_blockers_json" --phases-completed "$phases_completed" \
      --session "$session_id") || churn_verdict_json="null"
    churn_audit_requested=$(echo "${churn_verdict_json:-null}" | jq -r '.audit_requested // false' 2>/dev/null) || churn_audit_requested="false"
    if [ "$churn_audit_requested" = "true" ]; then
      churn_target=$(echo "$churn_verdict_json" | jq -r '.target')
      churn_goal=$(echo "$churn_verdict_json" | jq -r '.verbatim_goal')
      jq --arg t "$task_number" --arg target "$churn_target" --arg goal "$churn_goal" \
        '.aux_pending[$t] = {kind: "divergence-audit", target: $target, verbatim_goal: $goal}' \
        "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
      aux_signal_json=$(jq -n -c --arg target "$churn_target" --arg goal "$churn_goal" \
        '{kind: "divergence-audit", target: $target, verbatim_goal: $goal}')
      echo "${notice_prefix} H5: divergence-audit REQUESTED for task ${task_number} target '${churn_target}' — the next cycle's orchestrate-cycle-plan.sh will emit the aux_dispatch[] row." >&2
    fi
  else
    echo "${notice_prefix} [dry-run] would call orchestrate-churn.sh for task ${task_number} — no write performed." >&2
  fi
elif [ "$hard_mode" != "true" ] && [ "$dispatch_status" = "partial" ] && [ "$phases_total" -gt 0 ]; then
  # Base-mode drift signal (Decision 2): mutually exclusive with the divergence-audit branch
  # above by construction (hard_mode is a single flag for the whole cycle-plan invocation, so
  # exactly one of the two `if`/`elif` arms above can ever fire for a given cycle).
  drift_pct_x100=$(( phases_completed * 10000 / phases_total ))
  if [ "$drift_pct_x100" -lt 7000 ]; then
    if is_live; then
      jq --arg t "$task_number" \
        '.aux_pending[$t] = {kind: "drift-inspection"}' \
        "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
      aux_signal_json='{"kind":"drift-inspection"}'
      echo "${notice_prefix} Drift signal recorded for task ${task_number} (${phases_completed}/${phases_total} phases, below the 70% threshold) — the next cycle's orchestrate-cycle-plan.sh will emit the aux_dispatch[] row." >&2
    else
      echo "${notice_prefix} [dry-run] would record a drift-inspection aux signal for task ${task_number} — no write performed." >&2
    fi
  fi
fi

# Widened gate (was `verdict = "blocked"` only): also admits a `partial` outcome whose handoff
# carries a non-empty `blockers[]` -- the same blocker-bearing-partial case the `partial)` status-
# transition arm above gates on (reuses that arm's `partial_blocker_count`, defaulting to 0 when
# this dispatch_status never entered that arm at all, e.g. blocked/failed/researched/...). The two
# admission paths are no longer disjoint by construction the way a literal `blocked` outcome was
# with a literal `partial` one — both can independently admit here — so `blocker_desc` is derived
# per-path below rather than assuming a single shared source.
#
# base-mode only, mirroring the drift-inspection `elif hard_mode != true` sibling immediately
# above: hard mode already has its own escalation for a recurring blocker-bearing partial (the
# WORK (k) churn/divergence-audit three-strikes mechanism, which consumes the same
# dispatch_status=partial + blockers[] shape). Admitting this gate unconditionally would fight
# that mechanism for the single-slot aux_pending write on every hard-mode cycle, masking the
# churn counter's own signal.
partial_with_blockers=false
if [ "$hard_mode" != "true" ] && [ "$dispatch_status" = "partial" ] && [ "${partial_blocker_count:-0}" -gt 0 ]; then
  partial_with_blockers=true
fi
if [ "$verdict" = "blocked" ] || [ "$partial_with_blockers" = "true" ]; then
  # Blocker-research aux signal: unconditional on hard_mode (single-task Stage 6's own Blocker
  # Escalation handler applies in either mode).
  if [ "$verdict" = "blocked" ]; then
    # `.active_projects[].blockers` IS populated in practice (a free-text, human/session-authored
    # annotation with no canonical script writer -- see context/reference/state-management-schema.md)
    # and has two live shapes: a plain string (legacy) and an array of strings (canonical, per
    # state-schema.json's definitions.projectEntry.blockers). Tolerate both through the migration
    # window (scripts/migrate-state-legacy-fields.sh normalizes legacy scalars to arrays) rather
    # than emitting raw JSON for an array value.
    blocker_desc=$(jq -r --argjson num "$task_number" \
      '.active_projects[] | select(.project_number == $num) | (.blockers // ["Unspecified blocker"]) | if type == "array" then join("; ") else . end' \
      "$STATE_FILE" 2>/dev/null) || blocker_desc="Unspecified blocker"
  else
    # partial + blockers[]: this is the HANDOFF file's own structured, object-shaped blockers[]
    # array (see validate-handoff.sh / orchestrate-triage-classify.sh:348) -- a different document
    # from the active_projects[] entry field read in the `blocked` branch above, which is why this
    # branch derives its description from the handoff instead. Derive the description from the
    # handoff's own blockers[0]: target, plus why_it_failed when present.
    # blockers[0] may be a plain STRING rather than an object -- validate-handoff.sh accepts that
    # shorthand explicitly, so `.target` on it aborts the filter with `Cannot index string with
    # string ("target")` and (because of the `|| blocker_desc=...` fallback) silently degrades the
    # aux blocker-research signal to "Unspecified blocker", dropping the very text that signal
    # exists to carry. A string blocker IS the description, so use it verbatim.
    blocker_desc=$(echo "${handoff:-null}" | jq -r '
      (.blockers[0] // {}) as $b
      | if ($b | type) == "string" then $b
        elif ($b | type) != "object" then "Unspecified blocker"
        elif ($b.target // "") == "" then "Unspecified blocker"
        elif ($b.why_it_failed // "") == "" then $b.target
        else ($b.target + ": " + $b.why_it_failed)
        end' 2>/dev/null) || blocker_desc="Unspecified blocker"
    [ -z "$blocker_desc" ] && blocker_desc="Unspecified blocker"
  fi
  if is_live; then
    jq --arg t "$task_number" --arg d "$blocker_desc" \
      '.aux_pending[$t] = {kind: "blocker-research", blocker_desc: $d}' \
      "$defect_store" > "${defect_store}.tmp" && mv "${defect_store}.tmp" "$defect_store"
    aux_signal_json=$(jq -n -c --arg d "$blocker_desc" '{kind: "blocker-research", blocker_desc: $d}')
    echo "${notice_prefix} Blocker-research signal recorded for task ${task_number} — the next cycle's orchestrate-cycle-plan.sh will emit the aux_dispatch[] row." >&2
  else
    echo "${notice_prefix} [dry-run] would record a blocker-research aux signal for task ${task_number} — no write performed." >&2
  fi
fi

# ─── WORK (m): per-dispatch metrics record ─────────────────────────────────────────────────────
# One non-fatal dispatch-metrics.sh call per dispatch -- covering every outcome, INCLUDING the
# no-outcome (have_outcome=false) case, which is precisely the one whose cost is most worth
# knowing. This is ONE call site, not three arm-local ones, by deliberate design (Decision D2 in
# the implementation plan this section was built against): the dispatch_status case above has
# seven arms and sits inside `if [ "$have_outcome" = "true" ]`, and the partial) arm's own
# issue-record.sh call is gated on partial_blocker_count -gt 0 -- any arm-local metrics call
# would inherit one of those gates and silently miss research/plan dispatches, the no-outcome
# path, or an ordinary blocker-free partial. Deliberately NOT gated on have_outcome,
# research_gate_failed, or dispatch_status -- only on is_live, matching the existing
# issue-record.sh call sites' dry-run posture. Sited AFTER WORK (k) and BEFORE WORK (i)'s
# per-task commit below so the appended metrics.jsonl line is staged and committed with the work
# it describes: `commits` inside that record therefore deliberately EXCLUDES this very
# postflight bookkeeping commit (Decision D3), capturing only the commits the dispatched agent
# itself produced between dispatch_start_ts and this postflight run.
if is_live; then
  case "$dispatch_status" in
    implemented|researched|planned) metrics_outcome_arg="completed" ;;
    partial) metrics_outcome_arg="partial" ;;
    blocked) metrics_outcome_arg="blocked" ;;
    failed) metrics_outcome_arg="failed" ;;
    needs_research) metrics_outcome_arg="deferred" ;;
    *) metrics_outcome_arg="failed" ;;
  esac

  # --phase: the already-computed, validated $phase (research|plan|implement) in the ordinary
  # case; for an off-schema dispatch_status, fall back to the off-schema arm's own inferred_phase
  # (naming only, set a few hundred lines above), mapping its "unknown" to dispatch-metrics.sh's
  # closed-enum "other" member.
  metrics_phase_arg="$phase"
  if [ "${offschema_dispatch_status:-false}" = "true" ]; then
    case "${inferred_phase:-}" in
      research|plan|implement) metrics_phase_arg="$inferred_phase" ;;
      *) metrics_phase_arg="other" ;;
    esac
  fi

  # --cc-session-id: the live environment variable, passed explicitly (D5 in the implementation
  # plan) rather than left for the child process to re-derive -- already in-process at zero I/O
  # cost. --dispatch-seq: $expected_dispatch_seq, this cycle's own minted seq (always populated
  # on a real dispatch) -- deliberately NOT $handoff_dispatch_seq, which is empty on the
  # recovery path.
  metrics_args=(--task-dir "$TASK_DIR" --phase "$metrics_phase_arg" --agent "$agent_name" \
    --outcome "$metrics_outcome_arg" --session "$session_id" \
    --dispatch-seq "$expected_dispatch_seq" --dispatch-start-ts "$dispatch_start_ts" \
    --cc-session-id "${CLAUDE_CODE_SESSION_ID:-}" \
    --phases-completed "$phases_completed" --phases-total "$phases_total")

  bash "${SCRIPT_DIR}/dispatch-metrics.sh" "${metrics_args[@]}" \
    >/dev/null 2>&1 || echo "Note: dispatch-metrics recording failed (non-fatal)" >&2
else
  echo "${notice_prefix} [dry-run] would record a dispatch-metrics.sh entry for task ${task_number} — no write performed." >&2
fi

# ─── EARLY capture: stall_suspected's commit term, captured BEFORE WORK (i)'s own commit ──────
# WHY this site is early: WORK (i) (immediately below) is this script's own per-task scoped
# commit via git-commit-scoped.sh. The canonical `stall_suspected` block (further below, beside
# stranded_suspected) runs AFTER WORK (i) has already landed that commit. A commit count taken
# AT the canonical site would therefore see WORK (i)'s own commit as if it were the dispatched
# agent's work -- the measured postflight-own-commit leak (Provenance 2) this field exists to
# close. Capturing the count HERE, strictly before WORK (i), is the only way the canonical block
# can avoid counting a commit that is necessarily postflight's own. Moving this capture below
# WORK (i) reintroduces the defect -- this is the same ordering device the record-time
# `rd_stall_*` block (above) already gets "free" by simply running earlier in the script, and the
# same shape `strand_probe_verdict`'s own EARLY-capture block (further below) uses for a
# different release-ordering hazard.
#
# The count is MESSAGE-ATTRIBUTED via commit_attribution_count (lib/commit-attribution-lib.sh),
# never path-scoped: this also closes the independent blind spot where a repository's `specs/`
# tree is wholly or partly gitignored, under which a path-scoped probe is structurally zero
# regardless of what actually happened. The library's own deny-list is the defense against the
# OTHER measured leak (Provenance 1, an earlier dispatch_seq's own phase-closing commit landing
# inside this window) -- ordering alone cannot close that one, since it is not postflight's own
# commit, so the deny-list and this EARLY-capture ordering device are both required, each closing
# a different provenance.
#
# RESIDUAL, accepted and documented rather than silently left unmentioned (see
# lib/commit-attribution-lib.sh's own header for the full statement): a same-phase re-prompt at a
# LATER dispatch_seq, whose PRIOR seq produced an identically-shaped subject for the SAME phase,
# is not distinguishable by message alone. No commit in this codebase carries a dispatch_seq
# marker today, so closing that residual is a new primitive this task does not introduce.
#
# Guard is byte-identical to the canonical block's own guard below, by design: the canonical
# block consumes this value only when its own guard would have computed it anyway.
early_stall_commit_count=0
if { [ "$phase" = "implement" ] || [ "$phase" = "plan" ]; } && [ "$have_outcome" != "true" ] \
   && [ "$dispatch_start_ts" != "9999999999" ]; then
  early_stall_commit_count=$(commit_attribution_count "${SKILL_REPO_ROOT:-.}" \
    "$task_number" "$phase" "$dispatch_start_ts") || early_stall_commit_count=0
fi

# ─── WORK (i): per-task scoped commit ───────────────────────────────────────────────────────────
# Skipped entirely when the research report gate refused the transition (research_gate_failed) --
# nothing legitimately advanced this cycle (no status transition, no artifact link, no round
# advance), so there is nothing green to commit; the defect-store write is picked up by whichever
# cycle's commit runs next.
# commit_attribution_note is declared here, UNCONDITIONALLY, before the `if` below that may or
# may not execute (dry-run, or research_gate_failed) -- both final `jq -n` emits read it
# unconditionally, and this script runs under `set -u`, so a declaration only inside the `if`
# body would abort with "unbound variable" on any path that skips this block entirely.
commit_attribution_note=""
if is_live && [ "$research_gate_failed" != "true" ]; then
  # Independent second layer, reinforced by — not superseded by — WORK (h)'s engine-written
  # state-file allowlist above: removing this unconditional seed would reintroduce genuine
  # commit-time loss of specs/TODO.md and specs/state.json.
  stage_paths=("${TASK_DIR}/" "$(dirname "$STATE_FILE")/TODO.md" "$STATE_FILE")
  [ -n "${plan_path:-}" ] && [ "$phase" = "implement" ] && stage_paths+=("$plan_path")
  # Derives its staged set from the SAME array WORK (h) already parsed from the SAME
  # .return-meta.json earlier in this run ($modified_files_json) -- no second independent read of
  # the field. Each entry is checked against WORK (h)'s own verdict ($excursions_json): a member
  # is DROPPED from the staged set with a loud per-path warning rather than committed
  # (drop-and-warn, never refuse -- see this script's header, WORK (i), for the ruling and its
  # reason). $excursions_json is read with NO `:-` default fallback: this makes WORK (i) load-
  # bearingly ORDER-DEPENDENT on WORK (h) running first and setting it unconditionally -- a future
  # refactor that reorders or functionally wraps either site breaks this under `set -u` with a
  # loud "unbound variable" abort, never a silent empty-default no-op.
  modified_count=0
  excursion_dropped_count=0
  while IFS= read -r f; do
    if [ -n "$f" ]; then
      modified_count=$((modified_count + 1))
      if jq -e --arg p "$f" 'any(.[]; . == $p)' <<<"$excursions_json" >/dev/null 2>&1; then
        excursion_dropped_count=$((excursion_dropped_count + 1))
        echo "${notice_prefix} EXCURSION DROPPED: '${f}' is outside task ${task_number}'s declared file_scope — not staged for this cycle's commit (left uncommitted on disk for review). Containment predicate: drop-and-warn, never refuse." >&2
        continue
      fi
      stage_paths+=("$f")
    fi
  done < <(jq -r '.[]? // empty' <<<"$modified_files_json")

  if [ "$modified_count" -eq 0 ]; then
    echo "[postflight] WARNING: no modified_files reported for task #${task_number}; source-file changes NOT committed automatically. Review and commit manually." >&2
  fi
  if [ "$excursion_dropped_count" -gt 0 ]; then
    echo "${notice_prefix} ${excursion_dropped_count} of ${modified_count} reported modified_files entries were dropped from this cycle's commit as file_scope excursions (see EXCURSION DROPPED lines above)." >&2
  fi

  commit_body=""
  if [ "${decline_reason:-}" = "META_SUPERSEDED_NOOP" ]; then
    # A dispatch that correctly recognized its own supersession at the freshness precheck and
    # aborted before doing any work (per context/contracts/dispatch-freshness-precheck.md) never
    # assigns $dispatch_status -- it stays at its "" initialization, because recovery declines
    # before the `dispatch_status="$out_recovered_reported_status"` assignment. Without this arm
    # the case switch below falls through every named branch to the `*)` off-schema catch-all,
    # mischarging a benign no-op as "orchestration dispatch off-schema". Prefer the discriminator
    # already in scope here (decline_reason) over inventing a new signal; this mirrors the
    # verdict resolution's own `elif [ "$decline_reason" = "META_SUPERSEDED_NOOP" ]` arm above,
    # which already resolves verdict="defer" for the exact same case.
    commit_message="task ${task_number}: dispatch ${expected_dispatch_seq:-<unknown>} correctly declined as superseded (cycle ${cycle_count})"
  else
  case "$dispatch_status" in
    researched) commit_message="task ${task_number}: complete research" ;;
    planned)    commit_message="task ${task_number}: create implementation plan" ;;
    implemented)
      # Mirrors the verdict computation above: a deploy-pending refusal OR a derived-staleness
      # refusal must not produce a "complete implementation" commit message for a task that is
      # still, in fact, implementing.
      if [ "$implemented_gate_passed" = "true" ] && [ "$deploy_pending_refusal" != "true" ] && [ "$derived_staleness_refusal" != "true" ] && [ "$landing_refusal" != "true" ]; then
        commit_message="task ${task_number}: complete implementation"
        # The completion commit's body states the task's reviewable unit from its landing proof:
        # the phase list, the attributed commits oldest first, the end commit, and any
        # second-repository commits. With no proof recorded the body is empty and the commit
        # carries the session line alone.
        if [ -f "${SCRIPT_DIR}/task-landing-verify.sh" ]; then
          commit_body="$(bash "${SCRIPT_DIR}/task-landing-verify.sh" "$task_number" --session "$session_id" --print-body 2>/dev/null)" || commit_body=""
        fi
      else
        commit_message="task ${task_number}: orchestration paused (cycle ${cycle_count})"
      fi
      ;;
    partial) commit_message="task ${task_number}: orchestration paused (cycle ${cycle_count})" ;;
    failed|blocked) commit_message="task ${task_number}: orchestration dispatch ${dispatch_status}" ;;
    needs_research) commit_message="task ${task_number}: request research (needs_research)" ;;
    *) commit_message="task ${task_number}: orchestration dispatch off-schema" ;;
  esac
  fi

  # No per-call-site >&2: git-commit-scoped.sh prints its own commit summary to STDOUT, which
  # would otherwise corrupt this script's own single-JSON-line stdout contract (every caller of
  # this script parses stdout as exactly one JSON object) -- but the entry-point exec 3>&1 1>&2
  # redirect above already routes it to the diagnostic stream structurally, so no redirect is
  # needed at this call site any more.
  # --task wires this per-cycle commit into the V5 contended-path refusal (git-commit-scoped.sh,
  # working-tree/build isolation posture decision record's Option 3(ii)) -- the shared-tree half
  # of the split verdict. A refusal (exit 3) falls through to the SAME non-blocking WARNING path
  # as any other commit failure below: state.json's own transition already took effect on disk
  # (WORK (f) above wrote it before this call), it is simply left uncommitted for a later cycle's
  # commit to pick up once the holding task's own commit lands or its claim goes stale -- no new
  # hazard class versus an ordinary git-commit failure, just a new, rarer trigger for the same
  # already-non-blocking fallback.
  # Exit-code branch (replaces a bare `|| echo ... (non-blocking)`): bash's `A || B` collapses
  # EVERY nonzero exit from git-commit-scoped.sh to success for this script's own control flow,
  # which is the same "the task still reports success" shape this change exists to close for a
  # second route (the first being V9's own repository-containment fix inside the script itself).
  # `commit_rc` is captured explicitly so each code can be classified rather than swallowed.
  commit_full_message="$commit_message"
  [ -n "$commit_body" ] && commit_full_message+=$'\n\n'"$commit_body"
  commit_rc=0
  bash "${SCRIPT_DIR}/git-commit-scoped.sh" \
    --message "$commit_full_message" \
    --session "$session_id" \
    --honest-index-rows "$task_number" \
    --task "$task_number" \
    -- "${stage_paths[@]}" || commit_rc=$?

  # commit_attribution_note feeds the emitted verdict JSON's own `note` field below (both jq -n
  # branches) — populated here, empty otherwise.
  commit_attribution_note=""
  case "$commit_rc" in
    0) : ;; # clean commit; no output change
    1) : ;; # benign "nothing to commit" no-op (git-commit-scoped.sh's exit 1 is reserved
             # exclusively for this shape) — every phase-commit for this task already landed,
             # so this is the ordinary, silent, fully-expected case. No output.
    10)
      # Genuine commit failure (git-commit-scoped.sh's exit 10): a refused or failed commit
      # attempt, no commit created. Distinct from exit 1's benign no-op above — this is the
      # shape that actually warrants a loud, non-blocking notice.
      echo "${notice_prefix} WARNING: commit failed for task ${task_number} (non-blocking) — proceeding to lock release." >&2
      ;;
    2|3|4|5|6)
      # A loud, named, attributable ERROR naming the task, the exit code, and this script's own
      # remedy — never silently swallowed. See context/standards/git-staging-scope.md's
      # exit-code table for what each code means (2: usage/V3 refusal/git-add failure; 3: V5
      # contended-path refusal; 4: V6 all-dropped-and-nothing-committed; 5: V8 post-commit
      # integrity mismatch; 6: V9 out-of-repository drop alongside a commit that still landed).
      commit_attribution_note="git-commit-scoped.sh exited ${commit_rc} for task ${task_number}'s per-cycle commit (see context/standards/git-staging-scope.md's exit-code table for this code's meaning). The work is on disk, UNCOMMITTED — commit it by hand, or let a later cycle's commit pick it up."
      echo "${notice_prefix} ERROR: ${commit_attribution_note}" >&2
      bash "${SCRIPT_DIR}/issue-record.sh" --task-dir "$TASK_DIR" \
        --kind issue --class "orchestration defect" --severity costly \
        --phase "$phase" --resolution open --suggested-channel fix_now \
        --what-happened "git-commit-scoped.sh exited ${commit_rc} for task ${task_number}'s per-cycle commit (message: \"${commit_message}\")." \
        ${dispatch_seq_flag:+--dispatch-seq "$dispatch_seq_flag"} \
        --session "$session_id" \
        >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
      ;;
    8|9)
      # V13 (git-commit-scoped.sh's gitignored-specs-path gate): the target repository's own
      # `specs` tree is wholly (8) or partly (9) gitignored. This is the repository's OWN
      # configuration, never an orchestration defect, so this arm is deliberately NOTE-level
      # (never ERROR) and deliberately leaves commit_attribution_note empty — the emitted verdict
      # JSON must carry no failure attribution for either code. For 9, the commit itself already
      # landed (see context/standards/git-staging-scope.md's exit-code table); for 8, nothing
      # survived to commit, but that absence is equally benign. The skip is still recorded as
      # evidence (never a failure, never status-bearing) via a deduped issue-record.sh call
      # below — see context/standards/absent-specs-git-history.md for the recording contract.
      if [ "$commit_rc" -eq 8 ]; then
        echo "${notice_prefix} NOTE: git-commit-scoped.sh exited 8 for task ${task_number}'s per-cycle commit — this repository's own specs tree is wholly gitignored (Verified Finding V13), so nothing was committed this cycle. Not an orchestration defect." >&2
      else
        echo "${notice_prefix} NOTE: git-commit-scoped.sh exited 9 for task ${task_number}'s per-cycle commit — this repository's own specs tree is partly gitignored (Verified Finding V13); the trackable paths already committed successfully. Not an orchestration defect." >&2
      fi
      # Durable record of the skip, deduped per /orchestrate invocation (per session_id), not
      # per cycle -- a wholly-ignored-specs repository hits this arm on every completing cycle,
      # and an unconditional write would flood issues.jsonl. The identity is keyed on
      # session_id + the V13 marker + the exact exit code so codes 8 and 9 never collide and a
      # later invocation (a new session_id) always gets its own entry. Deliberately NOT filtered
      # on `.resolution == "open"` below (unlike the blocker-identity precedent above): this
      # entry is written with --resolution fixed_inline, so an open-only lookup would never match
      # its own prior write and the dedup would silently never fire.
      v13_skip_identity_raw="${session_id}|v13-skip|${commit_rc}"
      v13_skip_identity=$(printf '%s' "$v13_skip_identity_raw" | sha256sum | awk '{print substr($1,1,16)}')
      v13_skip_matched_entry_id=""
      if [ -f "$TASK_DIR/issues.jsonl" ]; then
        v13_skip_matched_entry_id=$(jq -r --arg id "$v13_skip_identity" \
          'select((.tags.v13_skip_identity // "") == $id) | .entry_id' \
          "$TASK_DIR/issues.jsonl" 2>/dev/null | tail -n 1)
      fi
      if [ -n "$v13_skip_matched_entry_id" ]; then
        echo "${notice_prefix} V13 skip: skipping a duplicate issues.jsonl write -- an already-recorded entry (${v13_skip_matched_entry_id}) carries this same v13_skip_identity for this invocation." >&2
      else
        # --severity minor (not none): issue-log.md's severity scale reserves the `none` rung
        # for kind: "win" entries, and this is a kind: "issue" entry (a routine
        # repository-configuration fact, not an achievement) -- minor is the closest fit on a
        # closed scale rather than widening it.
        v13_skip_what_happened="git-commit-scoped.sh exited ${commit_rc} for task ${task_number}'s per-cycle commit — this repository's own specs tree is $( [ "$commit_rc" -eq 8 ] && echo "wholly" || echo "partly" ) gitignored (Verified Finding V13); not an orchestration defect."
        bash "${SCRIPT_DIR}/issue-record.sh" --task-dir "$TASK_DIR" \
          --kind issue --class "repository configuration" --severity minor \
          --phase "$phase" --resolution fixed_inline \
          --what-happened "$v13_skip_what_happened" \
          --tags-json "$(jq -c -n --arg id "$v13_skip_identity" '{v13_skip_identity: $id}')" \
          ${dispatch_seq_flag:+--dispatch-seq "$dispatch_seq_flag"} \
          --session "$session_id" \
          >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
      fi
      ;;
    *)
      # An unrecognized future exit code from git-commit-scoped.sh — treated like 2-6 (loud,
      # attributable, never silently swallowed) rather than falling through unclassified.
      commit_attribution_note="git-commit-scoped.sh exited ${commit_rc} (unrecognized code) for task ${task_number}'s per-cycle commit. The work is on disk, UNCOMMITTED — commit it by hand, or let a later cycle's commit pick it up."
      echo "${notice_prefix} ERROR: ${commit_attribution_note}" >&2
      ;;
  esac
  # ─── Commit-landing status correction (sanctioned terminal-state exception) ──────────────────
  # Separate, subsequent block — never a split of the `2|3|4|5|6)` arm above, whose body stays
  # byte-for-byte unchanged. Gate is the EXACT conjunction under which WORK (f) wrote `completed`
  # and the verdict resolver above chose `ok` for an `implemented` dispatch: narrowing this gate
  # can never widen the demotion without also widening that same conjunction. Exit 1 (benign
  # no-op) and exit 6 (V9: a commit still landed alongside a dropped out-of-repository path) are
  # deliberately excluded — see context/standards/git-staging-scope.md's exit-code table. An
  # unrecognized future code (the `*)` catch-all above) is excluded too: whether a commit landed
  # is unknown there, and fail-open means "do not demote on uncertainty". Exit 8 and exit 9
  # (V13: the target repository's own specs tree is wholly or partly gitignored) are two further
  # deliberate exclusions, for the same reason as exit 6: a task whose only "failure" is that its
  # target repository ignores `specs/` must never be demoted to `partial` — that is the
  # repository's own configuration, not evidence the task's work failed to land.
  case "$commit_rc" in
    2|3|4|5)
      if [ "$dispatch_status" = "implemented" ] && [ "$implemented_gate_passed" = "true" ] \
         && [ "$deploy_pending_refusal" != "true" ] && [ "$derived_staleness_refusal" != "true" ] && [ "$landing_refusal" != "true" ]; then
        # This same dispatch window's per-cycle commit for a just-completed implement dispatch
        # demonstrably did not land — the honest outcome is `partial` with a named blocker, never
        # `completed`. Call shape mirrors the `partial)` status-write arm above verbatim; empty
        # phase-check and clamp arguments because a clamp is a forced-dispatch concept and is a
        # provable no-op for `partial` (unranked in STATUS_VOCABULARY_LIFECYCLE_RANK).
        skill_postflight_update "$task_number" "implement" "$session_id" "partial" "" "$TASK_DIR" ""
        verdict="defer"
        if [ -s "$handoff_file" ] && jq -e . "$handoff_file" >/dev/null 2>&1; then
          # Both accepted continuation forms are cleared (flat continuation_path is canonical;
          # continuation_context.handoff_path is the deprecated nested form, still read by the
          # triage classifier) — orchestrate-triage-classify.sh checks continuation BEFORE
          # blockers, so a bare demotion with neither cleared would wastefully re-dispatch a
          # finished task instead of routing to needs_human. Write via temp file + mv, only on jq
          # success; on failure, leave the original file untouched and say so loudly.
          if jq --arg phase "$phase" \
                --arg target "WORK (i) per-cycle scoped commit (git-commit-scoped.sh)" \
                --arg tried "git-commit-scoped.sh was invoked for this cycle's per-task commit (message: \"${commit_message}\")." \
                --arg why "$commit_attribution_note" \
                '.status = "partial"
                 | .continuation_path = null
                 | (if has("continuation_context") then .continuation_context.handoff_path = null else . end)
                 | .blockers = ((.blockers // []) + [{phase: $phase, target: $target, what_was_tried: $tried, why_it_failed: $why}])' \
                "$handoff_file" > "${handoff_file}.tmp"; then
            mv "${handoff_file}.tmp" "$handoff_file"
            echo "${notice_prefix} STATUS DEMOTED: task ${task_number} completed -> partial (git-commit-scoped.sh exited ${commit_rc} for WORK (i)'s per-cycle commit — this dispatch window's commit for a just-completed implement dispatch did not land; see context/standards/git-staging-scope.md's exit-code table). Handoff amended with a blocker and no continuation pointer — this task now routes to needs_human next cycle. Remedy: commit the task's changes by hand and reconcile state.json, or let a later cycle's commit pick them up." >&2
          else
            rm -f "${handoff_file}.tmp"
            echo "${notice_prefix} WARNING: failed to amend ${handoff_file} with the commit-failure blocker (jq error) — task ${task_number} was still demoted to partial in state.json, but the handoff was left untouched; the next cycle may re-dispatch implement instead of routing to needs_human." >&2
          fi
        else
          echo "${notice_prefix} WARNING: ${handoff_file} missing or unparseable — task ${task_number} was still demoted to partial in state.json, but no handoff blocker could be recorded; the next cycle may re-dispatch implement instead of routing to needs_human." >&2
        fi
      fi
      ;;
    *) : ;; # exit 1, exit 6, exit 8/9, and any unrecognized code: no demotion — see rationale above.
  esac
  # HARD CONSTRAINT: `halt` and `infra_exempt_cycle` are never touched here, in either branch
  # above. `verdict` and the `completed`/`partial` status write ARE narrowly reassignable here —
  # but ONLY inside the exact gated conjunction immediately above (exit 2-5, an `implemented`
  # dispatch, `implemented_gate_passed`, no deploy-pending or derived-staleness refusal). Outside
  # that conjunction (exit 1, exit 6, exit 7/`*)`, exit 8/9 (V13, its own dedicated NOTE arm in
  # the first `case "$commit_rc"` statement above), any non-implement dispatch_status, or a gate
  # that did not pass) this call site changes nothing, exactly as before this block existed. See
  # context/standards/status-markers.md's [COMPLETED] subsection for the one sanctioned exception
  # this implements, and context/standards/git-staging-scope.md's caller-escalation residual
  # paragraph for what this replaces.
elif [ "$research_gate_failed" = "true" ]; then
  echo "${notice_prefix} Research report gate refused this cycle's transition — skipping the per-task commit (nothing advanced)." >&2
else
  echo "${notice_prefix} [dry-run] would commit task ${task_number}'s changes — no commit performed." >&2
fi

# ─── strand_probe_verdict: EARLY capture, before WORK (j) releases the per-task lock ───────────
# dispatch-strand-probe.sh reads task-lock.sh check's live holder-pid/heartbeat state, which
# WORK (j)'s own `task-lock.sh release` call (below) clears for THIS task's lock before the
# stranded_suspected computation block (further below, beside stall_suspected) would otherwise
# run. Capturing the verdict here, before that release, is the only way stranded_suspected can
# ever see anything but `free` -- see the plan's Decision 6 for the ordering rationale.
#
# Sited unconditionally (both single-task and multi-task engines, --dry-run included): the probe
# is read-only, so a dry run reporting the true current lock/quiescence state is exactly correct,
# never a mutation risk. Every failure mode -- a missing dispatch-strand-probe.sh, a nonzero
# exit, or unparseable output -- degrades to `unknown`, never aborts this script; this call adds
# no new hard dependency to the postflight hot path.
strand_probe_verdict="unknown"
if [ -x "${SCRIPT_DIR}/dispatch-strand-probe.sh" ]; then
  strand_probe_json=$(bash "${SCRIPT_DIR}/dispatch-strand-probe.sh" "$task_number" \
    --phase "$phase" --task-dir "$TASK_DIR" --repo-root "$PROJECT_ROOT" 2>/dev/null) || strand_probe_json=""
  if [ -n "$strand_probe_json" ]; then
    strand_probe_verdict=$(echo "$strand_probe_json" | jq -r '.verdict // "unknown"' 2>/dev/null) || strand_probe_verdict="unknown"
  fi
fi
[ -z "$strand_probe_verdict" ] && strand_probe_verdict="unknown"

# ─── WORK (j): multi-state update and per-task lock release (multi-task engine only) ───────────
# Single-task callers (--loop-guard-file given) hold the task lock across the WHOLE invocation,
# releasing it once at the outer command-gate-out.sh boundary this per-cycle script does not
# own, and have no "multi-state" bookkeeping at all (current_statuses/completed_tasks/failed_tasks
# are inherently multi-task concepts — there is only ever one task in single-task mode). Both
# steps below are therefore scoped to the multi-task engine (loop_guard_file empty) only.
if [ -z "$loop_guard_file" ]; then
  if is_live; then
    # Item (b) — plan-cache invalidation, FIRST state write in this branch: any postflight at
    # all (this call itself, right now) is proof the plan orchestrate-cycle-plan.sh most
    # recently composed for this session WAS consumed -- a dispatch happened, and this is that
    # dispatch's own postflight. Clearing plan_cache here (deliberately unconditional on
    # dispatch_status/verdict -- success, failure, defer, off-schema, all count as "consumed")
    # means the NEXT orchestrate-cycle-plan.sh call for this session can never mistake a real,
    # already-consumed dispatch for an unconsumed one to replay. `del()` on an already-absent
    # key (a pre-plan_cache-schema multi-state file, or a second postflight in the same cycle)
    # is a safe no-op, so no existence guard is needed.
    jq 'del(.plan_cache)' \
      "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"

    fresh_status=$(jq -r --argjson num "$task_number" \
      '.active_projects[] | select(.project_number == $num) | .status // ""' "$STATE_FILE" 2>/dev/null)
    jq --arg t "$task_number" --arg fs "${fresh_status:-}" \
      '.current_statuses[$t] = $fs' \
      "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"

    # task_summaries: upsert the handoff `summary` string already read above (dispatch_summary,
    # line 762) for the conclusion report's why-account block. Deliberately unconditional on
    # dispatch_status/verdict — every status's summary is material, not only failed/blocked's.
    # This is a disk write inside this script's own process, never echoed into postflight_json,
    # so it is Context-Flatness-neutral by construction (see
    # docs/architecture/orchestrate-state-machine.md's Context Flatness Guarantee). It is read
    # exactly once, at Move 4's terminal render step, never per-cycle. Overwrite semantics (latest
    # dispatch per task wins), mirroring current_statuses' map convention — no append, no
    # accumulation. Guarded on non-empty so an absent/empty summary writes no entry at all.
    if [ -n "${dispatch_summary:-}" ]; then
      jq --arg t "$task_number" --arg s "$dispatch_summary" \
        '.task_summaries[$t] = $s' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    fi

    if [ "$fresh_status" = "completed" ]; then
      jq --argjson t "$task_number" '.completed_tasks = ((.completed_tasks // []) + [$t] | unique)' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    fi
    # A PENDING USER QUESTION IS NOT A FAILURE. The verdict resolution above resolves `ask_user`
    # whenever a user_decision payload is present, and that verdict deliberately takes precedence
    # over every other signal -- including the very dispatch_status this charge reads. Charging
    # such a task here is wrong twice over: the loop's own Move 4 is about to relay the question
    # and record the answer, and NOTHING on that path ever retracts a failed_tasks entry (the
    # decision writer is single-responsibility and touches no multi-state file). The entry
    # therefore outlives the question it was raised by, and the next cycle filters the task out as
    # failed and declares every dependent unreachable -- so answering a blocking question is what
    # kills the task that asked it, together with everything downstream.
    #
    # A question that is never answered still gets charged, one cycle later and by the right
    # actor: orchestrate-triage-classify.sh classifies a still-blocked task `needs_human` and
    # orchestrate-cycle-plan.sh charges failed_tasks in that branch. This site is not the safety
    # net, so declining to charge here loses nothing.
    #
    # OFF-SCHEMA IS EXEMPT FROM THIS EXEMPTION, and is checked first precisely so a user_decision
    # riding along cannot suppress it: offschema_dispatch_status IS `halt` (see the return-shape
    # block below), meaning the dispatch reported something outside the status vocabulary and its
    # outcome cannot be trusted at all. That is a protocol violation, not a resumable question.
    if [ "$offschema_dispatch_status" = "true" ] \
       || { [ "$verdict" != "ask_user" ] \
            && { [ "$dispatch_status" = "failed" ] || [ "$dispatch_status" = "blocked" ]; }; }; then
      jq --argjson t "$task_number" '.failed_tasks = ((.failed_tasks // []) + [$t] | unique)' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
      # Durable charge-site write (docs/architecture/task-status-model.md): an off-schema/
      # failed/blocked dispatch verdict is now recorded durably in the task's own `status`
      # (blocked + a structured cause), not only in this session-ephemeral failed_tasks[] array.
      # Guarded on the task not already being persisted `blocked`, so a repeat charge within the
      # same invocation never re-stamps it.
      _bc_already_has_cause=$(jq -r --argjson num "$task_number" '.active_projects[] | select(.project_number == $num) | has("blocked_cause")' "$STATE_FILE" 2>/dev/null)
      if is_live && [ "$_bc_already_has_cause" != "true" ]; then
        _bc_detail="task #${task_number} (${phase}) charged failed_tasks: offschema_dispatch_status=${offschema_dispatch_status}, dispatch_status='${dispatch_status:-<empty>}', verdict='${verdict}'"
        _bc_out=$(bash "${SCRIPT_DIR}/update-task-status.sh" postflight "$task_number" blocked "$session_id" \
          --blocked-cause-kind=offschema_failed_blocked --blocked-cause-detail="$_bc_detail" 2>&1) || \
          echo "${notice_prefix} WARNING: durable blocked_cause write FAILED for task #${task_number} (kind=offschema_failed_blocked): $_bc_out" >&2
      fi
    fi

    # Accumulate modified_files into cycle_modified_files HERE (not re-read later) — the
    # scoped commit above may have already cleaned up ephemeral per-task files, and cleanup can
    # remove .return-meta.json before Stage MT-3 step 7's overlap computation would otherwise run.
    #
    # REGRESSION ANCHOR: this block is gated ONLY by `[ -z "$loop_guard_file" ]` (WORK (j)'s own
    # outer `if`, above) and `is_live` — deliberately NOT by dispatch_status, verdict, or
    # skill_postflight_update's return code. It must keep running even when the `implemented)`
    # arm's status write was refused by the completion-deploy gate (update-task-status.sh's
    # exit 6) — that refusal is exactly when the Inter-Cycle Redeploy Checkpoint most needs a
    # non-empty cycle_modified_files to re-arm on the following cycle. Characterized end-to-end
    # (a real exit-6 refusal via a stale-extension fixture, not a stub) by
    # scripts/tests/test-orchestrate-cycle-postflight.sh's "Characterization: cycle_modified_files
    # accumulates across a real exit-6 deploy-pending postflight refusal" case, which also proves
    # itself live via a regression-anchor self-check (temporarily re-gating this exact block
    # flips the case red). Do not add a dispatch_status/verdict/rc guard here without updating
    # that test.
    while IFS= read -r f; do
      [ -n "$f" ] && jq --arg f "$f" '.cycle_modified_files = ((.cycle_modified_files // []) + [$f] | unique)' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    done < <(jq -r '.modified_files[]? // empty' "${TASK_DIR}/.return-meta.json" 2>/dev/null)

    # invocation_modified_files: the invocation-scoped companion to cycle_modified_files above,
    # keyed by task number as a STRING key (jq object keys always are), unioned per task. This
    # field is deliberately NEVER reset anywhere in this codebase (unlike cycle_modified_files,
    # which the Inter-Cycle Redeploy Checkpoint resets every cycle via
    # `redeploy-checkpoint-lib.sh`'s `mt_set '.cycle_modified_files = []'`) — cycle_modified_files
    # could not be reused for the shared batch-gate stage's per-task attribution because a batch
    # spanning multiple cycles would lose every earlier cycle's entries by the time the
    # once-per-invocation stage reads it.
    while IFS= read -r f; do
      [ -n "$f" ] && jq --arg t "$task_number" --arg f "$f" \
        '.invocation_modified_files[$t] = ((.invocation_modified_files[$t] // []) + [$f] | unique)' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    done < <(jq -r '.modified_files[]? // empty' "${TASK_DIR}/.return-meta.json" 2>/dev/null)

    bash "${SCRIPT_DIR}/task-lock.sh" release "$task_number" "$session_id"
  else
    echo "${notice_prefix} [dry-run] would update multi-state bookkeeping and release the per-task lock for task ${task_number} — no write, no release performed." >&2
  fi
fi

# ─── report_missing: message-recovery signal for the research phase (D4) ───────────────────────
# True exactly when: this is a research-phase dispatch, AND either no outcome was ever recovered
# (the WORK (d) double-miss branch) or the research report gate above refused a claimed
# "researched" transition, AND no non-empty report file exists for the round THIS dispatch was
# expected to produce (state.json's next_artifact_number, not yet advanced in either failure
# case above). The round-number check (rather than "any file under reports/") is deliberate: a
# leftover file from an earlier, already-succeeded round must never mask a genuine miss on the
# CURRENT round. This is an existence/size probe only (`find -size +0c`), never a prose read —
# Context Flatness is preserved. The lead (skill-orchestrate Move 3) reads this field to decide
# whether to run orchestrate-recover-message-findings.sh against this dispatch's own returned
# message text.
report_missing=false
if [ "$phase" = "research" ] && { [ "$have_outcome" != "true" ] || [ "$research_gate_failed" = "true" ]; }; then
  expected_artifact_num=$(jq -r --argjson num "$task_number" \
    '.active_projects[] | select(.project_number == $num) | .next_artifact_number // 1' \
    "$STATE_FILE" 2>/dev/null)
  expected_padded=$(printf "%02d" "${expected_artifact_num:-1}" 2>/dev/null) || expected_padded="01"
  report_present=false
  if [ -d "${TASK_DIR}/reports" ] && \
     find "${TASK_DIR}/reports" -maxdepth 1 -type f -name "${expected_padded}_*" -size +0c 2>/dev/null | grep -q .; then
    report_present=true
  fi
  [ "$report_present" != "true" ] && report_missing=true
fi

# ─── stall_suspected: abandoned-wrap-up signal (distinct from a dead dispatch) ─────────────────
# True exactly when NO usable outcome was recovered for a plan/implement dispatch, YET this task
# produced at least one commit at or after dispatch_start_ts. That conjunction is the signature of
# an agent that did real work and then ended its turn on an unresolved local background wait --
# detaching a build/test sweep and stopping for a harness completion notification instead of
# finishing in the foreground. bounded-build-waiter.md calls this symptom 2, and
# agents/general-implementation-agent.md's "Local Long-Running Command Discipline" already
# forbids it ("MUST NOT end the turn on an unresolved local background wait"); this field is the
# MECHANICAL detection the loop previously lacked, observed live when two dispatches in one batch
# each stalled this way and had to be re-prompted by hand before postflight could run at all.
#
# Why it matters for loop control: "no outcome" alone cannot distinguish an abandoned wrap-up from
# a dispatch that never did anything (transport death, immediate refusal). The former is
# RE-PROMPTABLE -- the work is on disk and committed, only the closing artifacts are missing, so
# one foreground re-prompt recovers it -- while the latter is a genuine failure. Charging the
# former to failed_tasks discards completed, committed work. This field is ADVISORY: it never
# changes verdict, status, or failed_tasks bookkeeping, exactly like report_missing above. The
# lead reads it to decide whether to re-prompt the same dispatch once before accepting the
# verdict. An existence/count probe via git only -- no artifact prose is read, so Context
# Flatness is preserved.
#
# THE REAL CONSUMER (named here so this comment cannot drift back to describing an obligation
# nothing executes): this script's own WORK (o) block (below, after stranded_suspected) extracts
# this field and, on its first occurrence for the dispatch's current dispatch_seq, accumulates it
# to pending_stall_reprompt[] instead of charging failed_tasks; skill-orchestrate/SKILL.md's Move
# 4 branch move drains that queue with a batched relay (beside its AskUserQuestion relay), issuing
# exactly one re-prompt per dispatch_seq (stall_reprompted[] is the idempotency key). This script
# computes, routes AND emits the signal -- it never dispatches an Agent call itself; see
# context/standards/postflight-tool-restrictions.md and docs/architecture/handoff-schema.md's
# "Postflight Boundary" section for that division of labour.
#
# BOUNDARY: a stall occurring before this task's first commit leaves stall_commit_count at zero,
# so this field stays false and the dispatch falls through to the ordinary no-outcome/failed
# path -- correctly, since a dispatch with zero commits has no committed work at stake to lose.
#
# DELIBERATE NON-WIDENING: the trigger below is NOT ORed against a stale dispatch_seq (the
# "handoff/.return-meta.json still carries the prior dispatch_seq" signal docs/architecture/
# handoff-schema.md's "Readers MUST check freshness" section also names). A stale seq cannot
# distinguish an abandoned wrap-up from a dispatch that died instantly; ORing it in here would
# destroy this field's only discrimination, the commit-gated conjunction below.
#
# ORDERING DEPENDENCY on WORK (i) (the per-task scoped commit, above): this block consumes
# `early_stall_commit_count`, captured in the "EARLY capture" block strictly BEFORE WORK (i)'s
# own commit exists -- see that block's own comment for the full rationale. If WORK (i) is ever
# reordered to run before that EARLY-capture site, this block would start counting postflight's
# own commit again, reopening the exact leak this ordering device exists to close; a future
# reorder must move the EARLY-capture block (or this consumption) along with it, not leave this
# comment to drift into describing an invariant nothing enforces.
#
# MESSAGE-ATTRIBUTED, not path-scoped: the count is `commit_attribution_count`'s result
# (lib/commit-attribution-lib.sh), so this block's result no longer depends on `specs/` being
# tracked in this repository -- see that library's header for the full attribution contract and
# its stated RESIDUAL (a same-phase re-prompt at a later dispatch_seq, indistinguishable from an
# earlier one by message alone, is not covered -- accepted, not silently dropped).
stall_suspected=false
if { [ "$phase" = "implement" ] || [ "$phase" = "plan" ]; } && [ "$have_outcome" != "true" ] \
   && [ "$dispatch_start_ts" != "9999999999" ]; then
  stall_commit_count="${early_stall_commit_count:-0}"
  if [ "${stall_commit_count:-0}" -gt 0 ]; then
    stall_suspected=true
    echo "${notice_prefix} STALL SUSPECTED for task ${task_number} (${phase}): no usable outcome was recovered, yet ${stall_commit_count} commit(s) for this task landed during this dispatch window. This is the abandoned-wrap-up signature (bounded-build-waiter.md symptom 2): the agent did the work, then ended its turn on an unresolved background wait instead of writing its summary/.return-meta.json/.orchestrator-handoff.json. REMEDY: re-prompt this same dispatch ONCE, instructing it to re-run its verification in the FOREGROUND (bounded timeout, redirect to a file, grep the file -- never await a harness notification), to derive its failure inventory solely from that re-run's own output -- treating any error count or list carried over from the interrupting context as unverified and non-exhaustive, a lower bound at best and never a stopping condition -- and to close every phase and write all three artifacts before returning. Do NOT charge this to failed_tasks without that re-prompt: the committed work is intact and only the wrap-up is missing." >&2
    # Name a still-running rented machine in the conclusion (D5, advisory only).
    _record_open_offload_runs "$task_number"
  fi
fi

# ─── stranded_suspected: heartbeat-based strand signal (distinct from stall_suspected) ────────
# True exactly when: no usable outcome was recovered (`have_outcome != true`), `dispatch_start_ts`
# is known (not the 9999999999 sentinel), and the EARLY-captured `strand_probe_verdict` (above,
# captured before WORK (j) released this task's lock) is `stranded`. The probe itself already
# implements the measured conjunction (stale heartbeat AND artifact quiescence AND commit
# quiescence) -- this block only gates that verdict on the same "no outcome" precondition
# stall_suspected uses, never re-deriving staleness of its own.
#
# DELIBERATELY NOT stall_suspected's commit-gated trigger: stall_suspected requires at least one
# commit inside the dispatch window, which is exactly the signature of an abandoned wrap-up
# AFTER real work landed. A heartbeat-based detector has no such blind spot: the stale heartbeat
# itself is the signal, not a side effect of work already landing. HOWEVER, this IS PHASE-AWARE,
# not phase-agnostic: the EARLY-capture probe call above passes `--phase "$phase"`, and
# dispatch-strand-probe.sh declines the conjunction for research/plan (returns `unknown`, never
# `stranded`) -- both quiescence terms are vacuous for those two phases (neither writes an
# artifact or commits until it finishes), so a stale heartbeat alone cannot discriminate a
# genuinely stranded dispatch from a healthy long round. A RESEARCH dispatch with ZERO commits
# (one sentence of returned text, no report, no commit -- a true total loss, not the Gap-B false
# alarm this suppression exists to prevent) is consequently NOT detectable through THIS field for
# research/plan; `orchestrate-dispatch-watchdog.sh`'s `outer_bound_reached` alert (resolving via
# `.return-meta.json` rather than the handoff-only read that produced its own research-only
# false-alarm path) is the honest fallback for those two phases.
#
# DELIBERATE NON-WIDENING of stall_suspected: this is a SEPARATE field, never an added disjunct
# to stall_suspected's own trigger expression (see that field's own comment for the prior,
# on-the-record ruling this restates). The two fields are lexically distinct (`stall_suspected`
# vs. `stranded_suspected`) specifically so a reader cannot conflate the abandoned-wrap-up
# signature with the heartbeat-strand signature -- they are different observations with
# different remedies, routed through the same one-re-prompt relay, never merged here.
#
# ADVISORY, exactly like stall_suspected and report_missing: never changes verdict,
# persisted_status, or failed_tasks bookkeeping on its own -- this exact JSON field is never
# rewritten below. THE REAL CONSUMER (named here so this comment cannot drift back to describing
# an obligation nothing executes): this script's own WORK (o) block (immediately below) ORs a
# SEPARATE local copy of this field, further folded against the dispatch watchdog's own alert
# file, into the same re-prompt predicate stall_suspected already feeds, keeping the existing
# stall_reprompted[] `{task, dispatch_seq}` idempotency key unchanged -- exactly one re-prompt per
# dispatch_seq regardless of which signal fired. See context/patterns/task-lock.md's "`held-live`
# Interpretation Is Context-Dependent, Not Universal" subsection for the full per-context
# `held-live` contract this field's producer (dispatch-strand-probe.sh) implements.
stranded_suspected=false
if [ "$have_outcome" != "true" ] && [ "$dispatch_start_ts" != "9999999999" ] \
   && [ "$strand_probe_verdict" = "stranded" ]; then
  stranded_suspected=true
  echo "${notice_prefix} STRAND SUSPECTED for task ${task_number} (${phase}): no usable outcome was recovered, and dispatch-strand-probe.sh reports a stale heartbeat with a live holder pid, artifact quiescence, and commit quiescence -- the signature of a dispatch that ended its turn awaiting a harness notification that will never arrive (bounded-build-waiter.md symptom 2), not a healthy long final phase. REMEDY: the lead routes this into the existing one-re-prompt relay (same mechanism as stall_suspected) -- stop this dispatch, run postflight, then issue a fresh dispatch at the same dispatch_seq. Do NOT charge this to failed_tasks without that re-prompt." >&2
  # Name a still-running rented machine in the conclusion (D5, advisory only).
  _record_open_offload_runs "$task_number"
fi

# ─── WORK (o): Move-3 bookkeeping fold-in and routing (folded in from skill-orchestrate/SKILL.md's
# former Move 3 inline bash; see docs/architecture/orchestrate-cycle-postflight.md's "What The
# Script Owns vs. What The Callers Own" section) -- watchdog-alert/idle-notice fold-in,
# pending_ask_user accumulation, the infra-failure charge against max_infra_failures, and the
# stall/strand re-prompt routing. Scoped to the multi-task engine only (loop_guard_file empty),
# same as WORK (j) above -- these are all mt_state_file-keyed accumulations with no single-task
# analogue. is_live-gated: a --dry-run reports the fold-in/charge/routing it WOULD apply without
# writing anything, mirroring WORK (j)'s own dry-run posture.
#
# The fold-in below never rewrites `stranded_suspected` itself -- that variable (and the JSON
# output field it feeds, below) stays exactly the strand-probe-only signal computed above. The
# watchdog-alert fold is kept in a separate local copy (`mv3_stranded_suspected`) consumed ONLY
# by this block's own stall/strand routing, matching the former lead-side bash's own separation
# between the trusted postflight_json field and its own further-OR'd local variable.
# ─── BEGIN MOVE3-BOOKKEEPING-REGION ───
if [ -z "$loop_guard_file" ]; then
  if is_live; then
    mv3_stranded_suspected="$stranded_suspected"
    # mv3_extra_signals: a fourth value, `context_exhaustion`, joins the existing
    # `outer_bound`/`idle_notice` vocabulary -- set FIRST (before the other two, which already
    # use the additive `${mv3_extra_signals:+${mv3_extra_signals}+}` join) so it combines with
    # either or both of them exactly as outer_bound/idle_notice already combine with each other.
    # Reads the top-level `$context_exhausted` flag directly (set by `--context-exhausted`,
    # parsed at the argument loop) -- this is the SAME flag the CONTEXT_EXHAUSTED arm above
    # tested, never re-derived. Neither `stall_suspected` nor `stranded_suspected`'s own trigger
    # expression is widened by this: `mv3_extra_signals` is an additive OR term in the relay
    # predicate below, never folded into either canonical field.
    mv3_extra_signals=""
    [ "${context_exhausted:-false}" = "true" ] && mv3_extra_signals="context_exhaustion"
    if [ -n "${alert_file:-}" ] && [ -f "$alert_file" ]; then
      mv3_watchdog_verdict=$(jq -r --argjson tn "$task_number" --argjson ds "${expected_dispatch_seq:-null}" \
        'select(.task==$tn and .dispatch_seq==$ds)|.verdict' "$alert_file" 2>/dev/null | head -n1)
      [ "$mv3_watchdog_verdict" = "stranded" ] && mv3_stranded_suspected="true"
      # Load-aware gate-verdict shape, already in place here (no change needed): the watchdog's
      # fixed 3000s `outer_bound_reached` alert is a load-insensitive criterion -- it has no
      # wall-clock-free correctness term, so a host-contended dispatch could trip it exactly as
      # readily as a genuinely hung one. It is deliberately consumed ONLY as an additive OR term
      # into `mv3_extra_signals`, which feeds nothing but the advisory re-prompt relay below
      # (never `verdict`, `status`, or `failed_tasks` -- see this block's own header paragraph
      # above and `stall_suspected`'s/`stranded_suspected`'s own "DELIBERATE NON-WIDENING"
      # comments). That is exactly the decline-and-report-indeterminate shape chosen for every
      # content-correctness gate verdict in verify-deploy.sh's emission loop: this fixed bound is
      # annotated and routed to a human-facing relay, never charged as a hard failure. See
      # `specs/decisions/suite-cost-delete-keep-verdict.md` for the full per-gate shape record
      # this cross-references.
      [ "$mv3_watchdog_verdict" = "outer_bound_reached" ] && mv3_extra_signals="${mv3_extra_signals:+${mv3_extra_signals}+}outer_bound"
    fi
    mv3_idle_hit=$(jq -r --arg t "$task_number" --argjson ds "${expected_dispatch_seq:-null}" \
      '.idle_notice_observed[$t]//empty|select(.==$ds)' "$mt_state_file" 2>/dev/null)
    [ -n "$mv3_idle_hit" ] && mv3_extra_signals="${mv3_extra_signals:+${mv3_extra_signals}+}idle_notice"

    # pending_ask_user accumulation -- never asked here, never per-task; Move 4's batched
    # AskUserQuestion relay drains this. Not charged to failed_tasks even on a failed/blocked
    # dispatch_status (an off-schema halt is charged separately, by WORK (j) above) -- full
    # rationale in orchestrate-state-machine.md's "What may be charged to failed_tasks" section.
    if [ "$verdict" = "ask_user" ]; then
      jq --argjson tn "$task_number" --argjson q "$user_decision_json" \
        '.pending_ask_user = ((.pending_ask_user // []) + [{"task": $tn, "decision": $q}])' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    fi

    # Two cases this script's own verdict resolution does not itself resolve (loop-control
    # accumulation, not outcome bookkeeping): an infra-exempt defer charges failed_tasks only
    # once max_infra_failures is reached; a genuine failed verdict (not an off-schema halt)
    # routes through the stall/strand re-prompt relay instead of an unconditional failed_tasks
    # charge.
    if [ "$verdict" = "defer" ] && [ "$infra_exempt_cycle" = "true" ]; then
      mv3_task_infra=$(jq -r --arg t "$task_number" '.infra_failures[$t] // 0' "$mt_state_file" 2>/dev/null) || mv3_task_infra=0
      if [ "$mv3_task_infra" -ge "${max_infra_failures:-3}" ]; then
        jq --argjson tn "$task_number" '.failed_tasks = ((.failed_tasks // []) + [$tn] | unique)' \
          "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
        # Durable charge-site write: the MAX_INFRA_FAILURES cap is now recorded durably in the
        # task's own `status` (blocked + a structured cause).
        _bc_already_has_cause=$(jq -r --argjson num "$task_number" '.active_projects[] | select(.project_number == $num) | has("blocked_cause")' "$STATE_FILE" 2>/dev/null)
        if is_live && [ "$_bc_already_has_cause" != "true" ]; then
          _bc_detail="task #${task_number} (${phase}) reached MAX_INFRA_FAILURES (${mv3_task_infra}/${max_infra_failures:-3} corroborated infrastructure failures)"
          _bc_out=$(bash "${SCRIPT_DIR}/update-task-status.sh" postflight "$task_number" blocked "$session_id" \
            --blocked-cause-kind=max_infra_failures --blocked-cause-detail="$_bc_detail" 2>&1) || \
            echo "${notice_prefix} WARNING: durable blocked_cause write FAILED for task #${task_number} (kind=max_infra_failures): $_bc_out" >&2
        fi
      fi
    elif [ "$verdict" = "failed" ] && [ "$offschema_dispatch_status" != "true" ]; then
      [ "$stall_suspected" = "true" ] && echo "${notice_prefix} #${task_number} STALL SUSPECTED (dispatch_seq=${expected_dispatch_seq})." >&2
      [ "$mv3_stranded_suspected" = "true" ] && echo "${notice_prefix} #${task_number} STRAND SUSPECTED (dispatch_seq=${expected_dispatch_seq})." >&2
      # Mirrors the jq filter's own `reprompted`/signal predicate BEFORE the write below, so the
      # durable charge below fires in exactly the same case the jq filter's `else` arm (the one
      # that actually charges failed_tasks) does -- never when a stall/strand reprompt is queued
      # instead.
      mv3_already_reprompted=$(jq -r --argjson tn "$task_number" --argjson ds "${expected_dispatch_seq:-null}" \
        '(.stall_reprompted // []) | any(.task == $tn and .dispatch_seq == $ds)' "$mt_state_file" 2>/dev/null) || mv3_already_reprompted=false
      mv3_will_reprompt=false
      if { [ "$stall_suspected" = "true" ] || [ "$mv3_stranded_suspected" = "true" ] || [ -n "${mv3_extra_signals:-}" ]; } \
         && [ "$mv3_already_reprompted" != "true" ]; then
        mv3_will_reprompt=true
      fi
      # phases_completed/phases_total on the entry: sourced from `recovered_completed`/
      # `recovered_total` (the "Phase-marker recovery grep" block above, which greps this task's
      # plan headings whenever recovery was declined -- the SAME corroboration every no-outcome
      # path above already computes, not a fresh read). Defensive `${...:-0}` defaults: that
      # block only assigns them when a plan file exists and is readable, which is not guaranteed
      # this early in a task's lifecycle (e.g. a research or first-ever plan-phase dispatch).
      # This is what lets Move 4's remedy composition name the open phase mechanically, per this
      # task's own decision #2, rather than leaving the narrowing to the lead's own judgment.
      jq --argjson tn "$task_number" --argjson ds "${expected_dispatch_seq:-null}" --arg ph "$phase" \
        --arg ag "$agent_name" --argjson c "${cycle_count:-0}" \
        --argjson susp "$stall_suspected" --argjson strand "$mv3_stranded_suspected" \
        --arg extra_signals "${mv3_extra_signals:-}" \
        --argjson pc "${recovered_completed:-0}" --argjson pt "${recovered_total:-0}" \
        'def reprompted: .stall_reprompted // [] | any(.task == $tn and .dispatch_seq == $ds);
         def signal_label: [(if $susp then "stall" else empty end),(if $strand then "strand" else empty end),($extra_signals|select(.!=""))]|join("+")|select(.!="")//null;
         if ($susp or $strand or ($extra_signals != "")) and (reprompted | not) then
           {task: $tn, dispatch_seq: $ds, phase: $ph, agent: $ag, cycle: $c, signal: signal_label,
            phases_completed: $pc, phases_total: $pt} as $e
           | .pending_stall_reprompt += [$e] | .stall_ledger += [$e]
         else .failed_tasks = ((.failed_tasks // []) + [$tn] | unique) end' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
      # Durable charge-site write: a generic failed verdict (not off-schema, not a queued
      # stall/strand reprompt) is now recorded durably in the task's own `status` (blocked + a
      # structured cause).
      _bc_already_has_cause=$(jq -r --argjson num "$task_number" '.active_projects[] | select(.project_number == $num) | has("blocked_cause")' "$STATE_FILE" 2>/dev/null)
      if is_live && [ "$mv3_will_reprompt" != "true" ] && [ "$_bc_already_has_cause" != "true" ]; then
        _bc_detail="task #${task_number} (${phase}) dispatch reported verdict=failed (dispatch_seq=${expected_dispatch_seq:-<unknown>})"
        _bc_out=$(bash "${SCRIPT_DIR}/update-task-status.sh" postflight "$task_number" blocked "$session_id" \
          --blocked-cause-kind=failed --blocked-cause-detail="$_bc_detail" 2>&1) || \
          echo "${notice_prefix} WARNING: durable blocked_cause write FAILED for task #${task_number} (kind=failed): $_bc_out" >&2
      fi
    fi
  else
    echo "${notice_prefix} [dry-run] would fold the watchdog-alert/idle-notice signals, accumulate pending_ask_user, and charge/route the infra-failure and stall/strand signals for task ${task_number} -- no write performed." >&2
  fi
fi
# ─── END MOVE3-BOOKKEEPING-REGION ───

# ─── persisted_status: state.json's actual current status, read fresh at emit time ─────────────
# Deliberately UNCONDITIONAL and deliberately SEPARATE from the `fresh_status` read inside WORK
# (j) above (:1363-1364): that read is multi-task-engine-only (`[ -z "$loop_guard_file" ]`) and
# `is_live`-only, so it cannot populate this field for the single-task engine or for a --dry-run
# invocation (research D4) — this is a second, independent read, not a refactor of that one; the
# two serve different purposes (multi-state bookkeeping vs. this script's own output contract)
# and both are left in place. A plain read, never a mutation, so it is correct under --dry-run
# too: it reports the unchanged persisted value, which is the truth for a dry run (nothing was
# written). Falls back to "unknown" — never an empty string a consumer cannot interpret — on any
# read failure or when the task row is absent from state.json.
persisted_status=$(jq -r --argjson num "$task_number" \
  '.active_projects[] | select(.project_number == $num) | .status // ""' \
  "$STATE_FILE" 2>/dev/null) || persisted_status=""
[ -z "$persisted_status" ] && persisted_status="unknown"

# ─── WORK (n): post-task observer invocation (advisory, non-blocking) ──────────────────────────
# ORDERING GUARANTEE: this call is deliberately sited AFTER WORK (m)'s dispatch-metrics.sh call
# and after every issue-record.sh call site in the dispatch_status case arm above (WORK (f),
# 931-1256), and after this very persisted_status read -- an observer that ran before those
# per-dispatch records were written would see an incomplete record and the whole seam would be
# worthless (see docs/guides/creating-extensions.md's Post-Task Observers section). Do not move
# this block earlier than WORK (m) or above the persisted_status assignment for any reason.
#
# ADVISORY AND NON-BLOCKING: run-task-observers.sh always exits 0 and never mutates task status
# or state.json; the call below is itself non-fatal (`|| echo ... non-fatal`) so a missing or
# crashing run-task-observers.sh can never fail this postflight script either. Gated on
# `is_live` ONLY (D5), matching WORK (m)'s own dry-run posture -- deliberately NOT gated on
# dispatch_status/have_outcome/research_gate_failed, since the `blocked)` and ordinary
# blocker-free `partial)` arms perform no state.json transition at all yet are exactly the
# outcomes an observer may care about; $persisted_status is passed verbatim and the observer
# author decides what is interesting.
#
# `topic` is read fresh here (plain, never a mutation, correct under --dry-run) -- this script
# reads it NOWHERE else; it is a new read, not a reuse of an existing variable.
topic=$(jq -r --argjson num "$task_number" \
  '.active_projects[] | select(.project_number == $num) | .topic // ""' \
  "$STATE_FILE" 2>/dev/null) || topic=""

if is_live; then
  bash "${SCRIPT_DIR}/run-task-observers.sh" \
    --task "$task_number" --task-type "$task_type" --topic "$topic" \
    --task-dir "$TASK_DIR" --session "$session_id" --status "$persisted_status" \
    >/dev/null 2>&1 || echo "Note: task-observer invocation failed (non-fatal)" >&2
else
  echo "${notice_prefix} [dry-run] would invoke run-task-observers.sh for task ${task_number} (topic=${topic:-<none>}, task_type=${task_type:-<none>}) — no observer invoked." >&2
fi

# ─── Final output ────────────────────────────────────────────────────────────────────────────────
# `halt` and `infra_exempt_cycle` are caller-side loop-control signals a bare `verdict` string
# cannot carry unambiguously: verdict="failed" is produced BOTH by a genuine in-vocabulary
# dispatch_status="failed" (no halt — the task stays in-flight, the next cycle re-evaluates it)
# AND by an off-schema dispatch_status (halt — the outcome cannot be trusted at all), and
# verdict="defer" is produced both by a corroborated infra-exempt cycle (do not charge
# cycle_count) and by ordinary in-budget outcomes (partial dispatch, or implemented with the
# completion-claim gate refused — both DO charge cycle_count). Exposing the two underlying
# booleans directly, rather than asking every caller to re-derive them from `verdict`, is what
# lets both engines apply the identical loop-control decision this script does not own (see the
# file header's MUST NOT list — this script never applies EXIT/cycle_count itself).
if [ "$user_decision_json" != "null" ]; then
  jq -n -c \
    --argjson task "$task_number" \
    --arg phase "$phase" \
    --arg status "$dispatch_status" \
    --arg persisted_status "$persisted_status" \
    --argjson phases_completed "$phases_completed" \
    --argjson phases_total "$phases_total" \
    --arg verdict "$verdict" \
    --argjson user_decision "$user_decision_json" \
    --argjson halt "$offschema_dispatch_status" \
    --argjson infra_exempt_cycle "$infra_exempt_cycle" \
    --argjson aux_signal "$aux_signal_json" \
    --argjson report_missing "$report_missing" \
    --argjson stall_suspected "$stall_suspected" \
    --argjson stranded_suspected "$stranded_suspected" \
    --arg note "$commit_attribution_note" \
    --argjson derived_staleness "$derived_staleness_refusal" \
    --argjson landing "$landing_refusal" \
    --argjson quota_halt "$quota_halt_json" \
    '{task: $task, phase: $phase, status: $status, persisted_status: $persisted_status,
      phases_completed: $phases_completed, phases_total: $phases_total, verdict: $verdict,
      user_decision: $user_decision, halt: $halt, infra_exempt_cycle: $infra_exempt_cycle,
      aux_signal: $aux_signal, report_missing: $report_missing,
      stall_suspected: $stall_suspected, stranded_suspected: $stranded_suspected, note: $note,
      derived_staleness: $derived_staleness, landing: $landing, quota_halt: $quota_halt}' >&3
else
  jq -n -c \
    --argjson task "$task_number" \
    --arg phase "$phase" \
    --arg status "$dispatch_status" \
    --arg persisted_status "$persisted_status" \
    --argjson phases_completed "$phases_completed" \
    --argjson phases_total "$phases_total" \
    --arg verdict "$verdict" \
    --argjson halt "$offschema_dispatch_status" \
    --argjson infra_exempt_cycle "$infra_exempt_cycle" \
    --argjson aux_signal "$aux_signal_json" \
    --argjson report_missing "$report_missing" \
    --argjson stall_suspected "$stall_suspected" \
    --argjson stranded_suspected "$stranded_suspected" \
    --arg note "$commit_attribution_note" \
    --argjson derived_staleness "$derived_staleness_refusal" \
    --argjson landing "$landing_refusal" \
    --argjson quota_halt "$quota_halt_json" \
    '{task: $task, phase: $phase, status: $status, persisted_status: $persisted_status,
      phases_completed: $phases_completed, phases_total: $phases_total, verdict: $verdict,
      halt: $halt, infra_exempt_cycle: $infra_exempt_cycle, aux_signal: $aux_signal,
      report_missing: $report_missing, stall_suspected: $stall_suspected,
      stranded_suspected: $stranded_suspected, note: $note,
      derived_staleness: $derived_staleness, landing: $landing, quota_halt: $quota_halt}' >&3
fi

exit 0
