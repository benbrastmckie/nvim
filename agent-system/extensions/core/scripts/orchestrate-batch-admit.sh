#!/usr/bin/env bash
# orchestrate-batch-admit.sh — Cross-batch file_scope admission predicate for /orchestrate.
#
# Purpose: the three existing file_scope overlap checks (task-creation-time pairwise
# comparison, phase-level parallel-dispatch comparison, and task-lock.sh's currently-held-lock
# comparison) each scope their comparison to a fixed, already-collected set — a creation batch,
# a task's phase list, or the locks presently held. None of them compares a candidate task
# against every OTHER non-terminal task sitting idle in specs/state.json outside the current
# invocation's batch and outside any held lock. This script closes that gap: it is a read-only,
# blocking (defer-not-fail) predicate that, for each candidate task number, checks its declared
# file_scope against every non-terminal task in specs/state.json — not just the tasks in this
# invocation, and not just the tasks currently holding a lock.
#
# A FOURTH, orthogonal dimension is layered on top of the cross-batch collision check above: the
# self-modification hazard check. Before the collision scan runs at all, this script tests
# whether the candidate's OWN file_scope names a file on a fixed, declared list of
# orchestrator-critical paths (context/reference/orchestrator-critical-paths.json). If it does,
# and this invocation carries more than one CO-DISPATCHED candidate (see the `--invocation-count`
# contract below), the candidate is deferred out of the CURRENT wave/cycle — converging the same
# way a `file_scope_collision` defer already does — so orchestrator-machinery work never actually
# runs concurrently with another candidate. See context/patterns/batch-orchestration-guardrails.md's
# "Self-Modification Hazard: The Fourth Admission Dimension" section for the two-test rationale
# (reachability + decision-relevance) behind the declared list, and
# docs/architecture/batch-admit-schema.md for the full verdict schema this check adds.
#
# Canonical predicate: this script SPLICES, and never restates or forks, the directory-prefix
# overlap algorithm defined once in context/patterns/file-footprint-overlap.md and implemented
# once in scripts/lib/file-scope-overlap.sh ($FILE_SCOPE_OVERLAP_JQ_DEFS -- norm,
# scopes_overlap_first, self_mod_match, edge_connected_nums, session_contention). See that
# document for the normalization rule
# (rtrimstr("/")) and the three-way overlap test (exact match, or either path a directory-prefix
# ancestor of the other). This script is that document's fourth named consumer, alongside the
# task-level, phase-level, and lock-acquisition-level callers already listed there. It mirrors
# scripts/task-lock.sh's scopes_overlap() exactly because both splice the SAME shared defs, not
# because the two are independently kept in sync. The self-modification check above is a FURTHER
# APPLICATION of the same predicate — the candidate's own file_scope compared against a static
# declared list rather than against another task's file_scope — not a new matching rule.
#
# Usage:
#   orchestrate-batch-admit.sh [--invocation-count <N>] [--session-id <id>] [--phase-map <map>] [--failed-tasks <csv>] <task_number> [<task_number> ...]
#
# `--failed-tasks <csv>` (NEW): OPTIONAL, comma-separated non-negative integers -- the task
# numbers this invocation has charged to `failed_tasks` (same-invocation scheduling bookkeeping
# in `mt_state_file`, never `state.json`'s `.status` -- a failed task's status string is never
# rewritten to a terminal value, which is exactly why `is_terminal` alone cannot express this
# exclusion). Every member is excluded from the cross-task `$comparison_set` below, so it stops
# claiming its declared `file_scope` for the remainder of the invocation once nothing will ever
# execute it again. Omitting this flag preserves today's behavior byte-for-byte -- the exclusion
# applies to the comparison set only; a failed task named as a positional candidate is still
# handled by the existing branches unchanged, and no verdict field or schema version changes. A
# malformed value (anything not matching a non-negative-integer CSV list) is a usage error (exit
# 2), same posture as `--invocation-count` and `--phase-map`.
#
# `--session-id <id>` (D6): the CALLER's own session id (the same id registered via
# `task-lock.sh session-register`). When supplied, this script's session-registry contention
# input (the third bounded input, alongside held locks (consumed only by task-lock.sh acquire)
# and non-terminal state.json tasks) is active, with self-exclusion against this id. When
# OMITTED, the session input is SKIPPED entirely and one loud line goes to stderr naming the
# skip and its consequence -- this prevents a fatal self-block: Gap C wires this script's call
# immediately AFTER `session-register`, so a session covering the entire candidate set is already
# on disk by the time this script runs; without knowing its own session id it would see that
# session as foreign and defer every candidate against itself. Every call site this repo wires
# passes `--session-id`; see context/patterns/batch-orchestration-guardrails.md for the full
# degradation contract.
#
# `--invocation-count <N>` (D3): the number of candidates being CO-DISPATCHED IN THE SAME
# wave/cycle as the positional <task_number> arguments — not the whole invocation's total
# candidate count. Callers that pass a wave/cycle subset (wave_tasks, eligible_tasks) MUST pass
# that subset's own size here, not the invocation's full validated-candidate count, or the
# self-modification defer trigger over-fires against candidates that never actually co-occur in a
# dispatch batch (see the file-top paragraph above and the Precedence (D4) block below for why a
# whole-invocation count is wrong). Defaults to the number of positional <task_number> arguments
# when omitted (backward-compatible: correct for any caller that already passes its own
# co-dispatch set in one call). A non-integer value is a usage error, same as a non-integer
# task_number.
#
# Flag name retained (not renamed): `--invocation-count` keeps its original name even though its
# documented semantics narrowed from "whole invocation" to "same-cycle co-dispatch count", because
# two out-of-scope callers — scripts/orchestrate-cycle-plan.sh (both its live and --dry-run
# paths) and scripts/orchestrate-predispatch-review.sh — pass this flag BY NAME. Renaming it
# would make an unrecognized `--invocation-count` fall through those callers' argument scans into positional
# validation, aborting with exit 2. A `--codispatch-count` alias was considered and rejected: it
# would add a second flag name to orchestrator-critical machinery for a naming-clarity improvement
# only, with no behavioral benefit over documenting the narrowed meaning under the existing name.
#
# `--phase-map <task:group[,task:group...]>` (D-phase, NEW): OPTIONAL. Maps a subset of the
# positional <task_number> candidates to the dispatch phase group they would run under this
# cycle (e.g. "research", "plan", "implement") -- the same group vocabulary
# scripts/orchestrate-triage-classify.sh already emits. When a candidate named in the map is
# self-modifying AND its mapped group is "research" or "plan", the self-modification defer branch
# is skipped UNCONDITIONALLY for that candidate (regardless of --invocation-count and regardless
# of the tie-breaker below) -- a research or plan dispatch touches only the task's own reports/ or
# plans/ subdirectory plus its own .return-meta.json/.orchestrator-handoff.json, never
# orchestrator machinery, so gating it on the task's IMPLEMENTATION footprint is a pure false
# positive. `self_modifying: true` still appears on the verdict (the hazard stays visible even
# when not deferred, same "solo admit" convention already used below). A candidate ABSENT from
# the map, or mapped to any other group (including "implement"), is unaffected and falls through
# to the ordinary self-mod branch. Omitting `--phase-map` entirely preserves today's behavior
# exactly -- no candidate is phase-exempted, byte-for-byte identical to a pre-D-phase invocation.
# Malformed values (anything not matching `task:group[,task:group...]` with integer tasks and
# alphabetic-or-underscore group names) are a usage error (exit 2), same posture as
# `--invocation-count`.
#
# Self-modification tie-breaker (D-tiebreak, NEW): among THIS cycle's candidates, the LOWEST
# task number whose own file_scope matches a declared critical path is the DESIGNATED
# self-modifying candidate -- the same ascending-project_number-first-match determinism
# convention the `in_batch` deferral direction already uses (see "Determinism" below) and the
# same first-match convention the self-modification check itself already used for selecting
# WHICH critical-path entry matched. The designated candidate is never deferred by the
# self-modification branch, regardless of `--invocation-count`; every OTHER self-modifying
# candidate this cycle still defers when `--invocation-count` > 1, exactly as before. This
# converges N co-dispatched self-modifying candidates into a deterministic per-cycle sequence
# (lowest number first, then re-evaluated next cycle) instead of every one of them deferring
# forever because none is ever alone -- the prior deadlock this fixes. The verdict's `reason`
# string on a tie-breaker defer names the designated candidate and states this is a one-cycle
# ordering constraint that resolves once the designated candidate clears -- never an operator
# instruction to isolate the dispatch by itself.
#
# Output: NDJSON on stdout, one compact JSON object per candidate, in input order. Verdict
# schema (pinned as "orchestrate-batch-admit-v7"; field order is stable):
#
#   $schema                 string   Literal "orchestrate-batch-admit-v7".
#   task_number              int     The candidate task number, echoed back.
#   decision                 string  "admit" or "defer". Never "fail" — a candidate this script
#                                     cannot resolve (unknown task, terminal status, empty/null
#                                     file_scope) is admitted, not failed; only a usage error or
#                                     unavailable state.json aborts the whole invocation (exit 2,
#                                     no verdicts at all).
#   self_modifying            bool|null  Present on EVERY verdict, including "admit". `true` when
#                                     the candidate's own file_scope names a declared
#                                     orchestrator-critical path; `false` when it does not;
#                                     `null` when the critical-path data file is missing or
#                                     unparseable (degraded — see below). A solo admitted run of
#                                     a self-modifying candidate still carries `true` here, so
#                                     the hazard stays visible even when it is not deferred.
#   defer_reason              string  Present only when decision == "defer". Exactly one of
#                                     "self_modifying", "file_scope_collision", "session_active"
#                                     (NEW in v4), "absent_file_scope" (NEW in v6), or
#                                     "whole_tree_claim" (NEW in v7) — REQUIRED discriminator.
#                                     Existing consumers MUST branch on this field before falling
#                                     into any pre-v2 default handling. Every defer reason is
#                                     wave/cycle-scoped (none is a whole-invocation exclusion);
#                                     the discriminator exists to name the HAZARD behind the
#                                     defer and select the operator remedy (self_modifying's
#                                     remedy is the `--allow-self-modifying` override;
#                                     file_scope_collision, session_active, absent_file_scope, and
#                                     whole_tree_claim have none — see
#                                     docs/architecture/batch-admit-schema.md).
#   critical_path              string Present only when defer_reason == "self_modifying". The
#                                     matched declared critical path (post scope-root expansion).
#   critical_label              string Present only when defer_reason == "self_modifying". The
#                                     matched entry's short label, from the critical-paths data
#                                     file.
#   colliding_task_number     int    Present when defer_reason == "file_scope_collision" (the
#                                     other task's project_number, from state.json), defer_reason
#                                     == "session_active" (the lowest non-excluded task number
#                                     the contending session covers, per D4), OR defer_reason ==
#                                     "whole_tree_claim" (NEW in v7; the other task's
#                                     project_number, from state.json — same source as
#                                     file_scope_collision's own field).
#   colliding_task_status     string Present when defer_reason == "file_scope_collision" OR
#                                     defer_reason == "whole_tree_claim" (NEW in v7). The other
#                                     task's status string, verbatim from state.json.
#   overlapping_path          string Present when defer_reason == "file_scope_collision" (the
#                                     first overlapping path, taken from the COLLIDING task's
#                                     declared file_scope) OR defer_reason == "session_active"
#                                     (the first overlapping path from the contending session's
#                                     own precomputed file_scope) — first match, not an
#                                     exhaustive list, matching scopes_overlap()'s convention in
#                                     task-lock.sh. Deliberately ABSENT when defer_reason ==
#                                     "whole_tree_claim" — that verdict carries claim_sentinel
#                                     below instead, naming the reserved token rather than
#                                     overloading this field's "real declared path" meaning.
#   collision_scope            string Present when defer_reason == "file_scope_collision" OR
#                                     defer_reason == "whole_tree_claim" (NEW in v7). "in_batch"
#                                     (the colliding task is itself one of this invocation's
#                                     candidate arguments) or "cross_batch" (it is not).
#   claim_sentinel             string Present only when defer_reason == "whole_tree_claim" (NEW
#                                     in v7). The reserved, slashless token both this candidate
#                                     and the colliding task declared in their own file_scope
#                                     (see scripts/lib/file-scope-overlap.sh's
#                                     whole_tree_claim_sentinel def for the one literal spelling).
#   corroborated_by      array[string]  Present only when defer_reason == "file_scope_collision"
#                                     (NEW in v4). Always contains "non_terminal_status" (the
#                                     state.json signal that produced this verdict); additionally
#                                     contains "session_registry" when a live, non-caller session
#                                     independently covers the SAME colliding task number —
#                                     evidentiary corroboration, not a second detection path.
#   session_id                string Present only when defer_reason == "session_active" (NEW in
#                                     v4). The contending session's own session_id.
#   session_liveness_reason   string Present only when defer_reason == "session_active" (NEW in
#                                     v4). One of session_liveness()'s six reasons (task-lock.sh)
#                                     — always one of pid-alive / dead-pid-within-grace / corrupt /
#                                     undeterminable here, since dead-pid/stale-heartbeat sessions
#                                     are excluded by D4 before this verdict can fire.
#   designated_absent_candidate int   Present only when defer_reason == "absent_file_scope" (NEW
#                                     in v6). The lowest task number among this cycle's
#                                     absent-scope candidates — the peer that admits this cycle in
#                                     this candidate's place. Deliberately NO
#                                     colliding_task_number/colliding_task_status/overlapping_path/
#                                     collision_scope/corroborated_by on this defer: there is no
#                                     colliding task and no overlapping path (this is MISSING
#                                     information, not a detected conflict), so this value is its
#                                     own field rather than overloading file_scope_collision's
#                                     shape with fields that would all be present-but-empty.
#   reason                    string Present only when decision == "defer". Machine-templated
#                                     human-readable summary; never the sole carrier of any fact
#                                     already present as a structured field above.
#   idle_overlap_advisory     object Present on ANY post-scan verdict (the plain "admit", the
#                                     "session_active" defer, or the "file_scope_collision" defer)
#                                     (NEW in v5) whenever the collision scan found a cross_batch
#                                     overlap against a task with NO execution evidence (status not
#                                     in {researching, planning, implementing}) that this script
#                                     suppressed from blocking. Absent when no such idle overlap
#                                     exists, and structurally absent on the three early-exit admit
#                                     branches (unknown task / terminal status / empty file_scope)
#                                     and both self_modifying branches, none of which reach the
#                                     collision scan. Nested keys (first-match, ascending
#                                     project_number, same convention as the collision scan itself):
#                                     colliding_task_number (int), colliding_task_status (string,
#                                     verbatim from state.json), overlapping_path (string, first
#                                     overlapping path), collision_scope (string, always
#                                     "cross_batch" here — an idle in_batch overlap cannot occur,
#                                     see the narrowed deferral-direction rule below), and reason
#                                     (string, machine-templated, names the remedy: add a
#                                     dependencies[] edge if ordering between the two tasks
#                                     matters). See docs/architecture/batch-admit-schema.md for the
#                                     full field table and an example verdict.
#   absent_scope_advisory      object Present on EVERY verdict the absent-scope early-exit branch
#                                     produces (NEW), i.e. whenever a candidate's own file_scope
#                                     is absent (missing key, literal null, or empty array).
#                                     Carried regardless of decision — this field is purely
#                                     informational; see "Admission Posture for an ABSENT
#                                     file_scope" below for the full blocking-vs-advisory ruling
#                                     by scope kind. Absent on every other branch (unknown task,
#                                     terminal status, self-modifying, non-empty file_scope).
#                                     Nested keys: scope_state (string, one of "missing_key" |
#                                     "null_value" | "empty_array" — reuses
#                                     validate-state.sh Check 10's own vocabulary verbatim, never a
#                                     fourth spelling), codispatch_count (int, this invocation's
#                                     --invocation-count value), and reason (string,
#                                     machine-templated, names the remedy: declare a file_scope, or
#                                     run plan-file-scope-harvest.sh / backfill-file-scope.sh once a
#                                     plan exists).
#   cross_session_hazard       object Present on a self-modifying ADMIT verdict (NEW, additive,
#                                     no-bump sibling to the absent-scope ruling) when a live
#                                     registered foreign session's own precomputed file_scope
#                                     overlaps this candidate's. Absent on every other branch,
#                                     including the self_modifying DEFER branch (deliberately —
#                                     that verdict already carries its own reason and remedy;
#                                     adding this field there would wrongly suggest the defer is
#                                     caused by the session overlap rather than the tie-breaker).
#                                     NEVER changes decision — purely additive, closing the
#                                     absorbed cross-session-blindness gap where a solo
#                                     self-modifying candidate's verdict carried no cross-session
#                                     collision result at all. Nested keys, mirroring the existing
#                                     session_active defer payload so the two are diffable:
#                                     session_id (string), colliding_task_number (int, the lowest
#                                     non-excluded task number the contending session covers, per
#                                     D4), overlapping_path (string, first overlapping path),
#                                     session_liveness_reason (string, one of session_liveness()'s
#                                     six reasons), and reason (string, machine-templated).
#   whole_tree_claim            bool  Present (always `true`; NEVER `false` — absent instead) on
#                                     EVERY verdict for a candidate whose OWN file_scope declares
#                                     the reserved whole_tree_claim_sentinel token (NEW in v7),
#                                     regardless of decision or defer_reason — "the hazard stays
#                                     visible even when not deferred", the same convention
#                                     self_modifying already uses above. A FIFTH, orthogonal
#                                     admission dimension to the self-modification hazard: a plan
#                                     phase that invokes whole-tree regeneration is an implicit
#                                     scope claim over the ENTIRE deployed tree, which no
#                                     declared-path overlap can otherwise express (see
#                                     context/patterns/batch-orchestration-guardrails.md's
#                                     whole-tree-claim subsection). The decision-affecting half of
#                                     this dimension is NOT a new, separately-evaluated branch
#                                     appended after the existing ones -- a sentinel-vs-sentinel
#                                     match is detected by the SAME collision scan that produces
#                                     file_scope_collision (both sides declaring the identical
#                                     literal token is an ordinary exact match under
#                                     scopes_overlap_first), so this dimension instead RELABELS
#                                     that specific hit as defer_reason "whole_tree_claim" (with
#                                     its own colliding_task_number/colliding_task_status/
#                                     collision_scope/claim_sentinel fields, reusing the
#                                     collision scan's own admitted-set-only in_batch /
#                                     in_flight-cross_batch deferral direction verbatim) and
#                                     applies the SAME research/plan --phase-map exemption the
#                                     self-modification and absent-scope branches already use
#                                     (unlike plain file_scope_collision, which has no phase
#                                     exemption at all). Any OTHER real-path collision is
#                                     completely unaffected and still reports plain
#                                     file_scope_collision. A sentinel-shaped verdict (the
#                                     $hit.ov_path == whole_tree_claim_sentinel branch below)
#                                     fires only when the colliding pair has NO concrete-path
#                                     overlap: the collision scan's own per-peer overlap call
#                                     (scopes_overlap_first_preferring_concrete, in
#                                     file-scope-overlap.sh) compares each pair's real paths
#                                     first and reports a concrete overlap as plain
#                                     file_scope_collision with its real path, falling back to
#                                     the sentinel comparison only when the real-path comparison
#                                     finds nothing -- so a pair that overlaps on BOTH a real
#                                     path and the sentinel is never relabeled into a bare
#                                     whole-tree claim.
#   dirty_scope_advisory       object Present (NEW, additive, no-bump sibling to whole_tree_claim
#                                     above) on every verdict for a candidate whose OWN
#                                     file_scope intersects the currently dirty working tree
#                                     (`git diff --name-only HEAD` over $PROJECT_ROOT, covering
#                                     both staged and unstaged changes), regardless of decision
#                                     or defer_reason -- the hazard stays visible even when not
#                                     deferred, the same convention whole_tree_claim and
#                                     self_modifying already use. Depends only on the candidate's
#                                     own file_scope, like whole_tree_claim, so it applies
#                                     uniformly; structurally absent on the three early-exit
#                                     branches (unknown task, terminal status, absent
#                                     file_scope), where $c_scope does not exist or is empty by
#                                     construction, and absent whenever the intersection is
#                                     empty. NEVER changes decision, defer_reason, or exit code --
#                                     purely informational: it exists so an operator can commit a
#                                     foreign hunk separately before an implement dispatch's
#                                     whole-file staging sweeps it into that task's own commit.
#                                     Nested keys: dirty_paths (array of strings, every
#                                     intersecting path, not just the first) and reason (string,
#                                     machine-templated, names the remedy). See
#                                     docs/architecture/batch-admit-schema.md for the full field
#                                     table and an example verdict.
#
# Admission Posture for an ABSENT file_scope (ruling, measured 2026-09-29; this is a decision
# record, not a defect description — read alongside the defer_reason field above): an undeclared
# file_scope is NOT treated identically in every comparison direction. The posture is SPLIT by
# scope kind, decided by measurement rather than preference:
#
#   - cross_batch (the comparison task is NOT one of this invocation's candidate arguments):
#     ADVISORY ONLY, via the additive absent_scope_advisory field above — NEVER blocks admission
#     on absence alone. THE TRADEOFF (stated explicitly, per this codebase's own advisory-first
#     precedent — see plan-format.md's Verification Tier rollout): treating absence as a defer
#     reason closes the silent-passage hole this check exists to close, but risks blocking
#     legitimate work on legacy tasks that predate any file_scope discipline. The softer posture
#     is chosen here because that risk is NOT yet mitigated at the coverage level this script's
#     other blocking checks require (computable-from-on-disk-state AND low false-positive cost —
#     see "Why This Check Is Evidence-Gated..." below): a live coverage measurement
#     (`validate-state.sh --strict` Check 10's own missing_key/null_value finding count against
#     non-terminal, plan-bearing tasks, re-derivable with that same command) found the backfill
#     mitigation this ruling was gated behind has NOT landed uniformly across the repositories
#     this system deploys into, measured 2026-09-29: this repository 27/28 (96%), a second
#     deployment repository 32/33 (97%), but the THIRD deployment repository where the
#     motivating harm was observed live only 18/43 (42%) covered, with 24 of the 25 gaps being
#     plan-less tasks that backfill-file-scope.sh correctly, by design, leaves absent. Tightening
#     cross-batch absence to blocking today would silently stall legitimate legacy work in
#     exactly the repository the motivating harm came from.
#
#     PROMOTION CRITERION (recorded now; NOT performed by this version — mirrors
#     plan-format.md's Verification Tier rollout wording, "this task does NOT perform the
#     promotion"): promote cross-batch absence from absent_scope_advisory to a blocking
#     defer_reason (the same "absent_file_scope" value the in_batch case below already uses) once
#     `bash .claude/scripts/validate-state.sh --strict` reports ZERO Check 10
#     missing_key/null_value findings across every repository this system deploys into.
#     Re-derive that coverage measurement before ever flipping this ruling — do not promote on
#     elapsed time or on a single repository's local coverage alone.
#
#   - in_batch (the comparison task IS one of this invocation's candidate arguments): BLOCKING,
#     via the "absent_file_scope" defer_reason (see the defer_reason field above and the
#     Deferral-Direction Rule below for its full payload and override semantics). In-batch
#     absence is EXEMPT from the coverage reasoning above entirely: it only ever concerns
#     candidates being CO-DISPATCHED THIS CYCLE, so legacy-backlog coverage elsewhere in
#     specs/state.json is irrelevant to it. The cost/benefit is also inverted from the
#     cross-batch case: the cost of wrongly serializing an in-batch absent-scope candidate is one
#     extra cycle (identical in shape to this script's existing self_modifying tie-breaker cost),
#     while the cost of wrongly admitting all of them was, measured live, concurrent edits to a
#     shared orchestrator-critical gate script plus concurrent certificate-regenerating gate runs
#     across eight co-dispatched candidates with zero collision-guard coverage — the guard was
#     never consulted, not merely wrong, because an absent scope gave it nothing to compare. See
#     context/patterns/batch-orchestration-guardrails.md's absent-scope posture subsection for
#     the full incident narrative behind both halves of this ruling.
#
# Precedence (D4): self-modification runs FIRST and SHORT-CIRCUITS the rest — a self-modifying
# candidate never runs the collision scan or the session pass, regardless of whether it is
# deferred (co-dispatch count > 1) or admitted solo (co-dispatch count == 1). Rationale,
# unchanged since v3: self-mod is a pure single-candidate predicate (tests the candidate's own
# file_scope against a static list) that is cheaper to evaluate than the collision scan's set
# comparison against every other non-terminal task, and first-match determinism matches this
# script's existing "first hit wins, no exhaustive collection" convention. NEW in v4: when
# self-modification does not short-circuit, the state.json collision scan
# (`file_scope_collision`) runs SECOND and, only when IT finds no hit, the session-registry pass
# (`session_active`) runs THIRD. This ordering is the load-bearing non-regression invariant this
# convergence's plan calls out explicitly: every input that produced a `defer` verdict before v4
# produces the IDENTICAL defer verdict after v4, modulo the `$schema` string and the added
# `corroborated_by` field — the new `session_active` flavor fires strictly where the pre-v4
# predicate emitted `admit`.
#
# NEW in v6: the absent-scope branch (empty/null/missing file_scope) resolves BEFORE the
# self-modification check — it already did, structurally, since an empty file_scope can match no
# critical path — so `absent_file_scope` and `self_modifying` are MUTUALLY EXCLUSIVE BY
# CONSTRUCTION: no verdict ever carries both a `defer_reason: "absent_file_scope"` and
# `self_modifying: true`, and no candidate reaching the `absent_file_scope` branch ever also runs
# the collision scan or the session-registry pass this cycle (the absent-scope branch's own
# `if`/`elif`/`else` fully resolves the verdict without falling through to any of them). Stated
# explicitly here rather than left to be inferred from branch order alone.
#
# NEW additively (self-mod short-circuit now carries session-registry result ADVISORILY): the
# self-modification short-circuit above still bypasses the `session_active` DEFER pass entirely
# — that precedence is UNCHANGED — but a self-modifying ADMIT verdict (any of the three admit
# shapes: phase-exempt, tie-break-winner, or solo) now additionally runs `session_contention()`
# and, on a hit, attaches `cross_session_hazard` (see the field list above). This is the PRECISE
# gap the absorbed cross-session-blindness probe identified: a self-modifying candidate's verdict
# previously carried no cross-session collision result at ALL, solo or otherwise, because the
# short-circuit skipped the session pass unconditionally. The fix is additive rather than a
# precedence change — the `session_active` *defer* pass still never runs for a self-modifying
# candidate, only an ADVISORY probe does, and only on the admit shapes.
#
# Documented residual: the state.json collision scan (`file_scope_collision`) is deliberately NOT
# run inside the self-mod branch — only `session_contention()` is. The `in_batch` half of that
# scan depends on the admitted-set fold accumulator (see "Admitted-set-only in_batch narrowing"
# below), and running it out of order from inside the self-mod branch would produce an
# order-sensitive, unreliable advisory. The session registry alone satisfies the acceptance
# criterion this fix answers (naming a live cross-session hazard), so no state.json-collision
# probe was added here.
#
# Held-lock scan rejection (recorded, not the file's pre-existing D5 above — this convergence's
# OWN separate decision not to add a fourth contention input): `orchestrate-batch-admit.sh` does
# NOT gain a held-lock scan. Held locks supply no `file_scope` of their own (`holder.json`
# carries none — task-lock.sh's own overlap check always re-fetches the other side's scope from
# state.json), so a held-lock scan here could produce no detection the state.json/session-registry
# inputs do not already produce, at the cost of a repo-wide filesystem walk of every `.lock/`
# directory — directly contradicting this script's own "no repo-wide filesystem walk of any
# kind" invariant. Held locks stay a task-lock.sh-acquire-only input.
#
# A1 (dependency-edge exemption asymmetry) — explained, not remedied: the collision dimension
# excludes from its comparison set any task connected to the candidate by a dependencies[] edge in
# EITHER direction (see the "Comparison set for the collision scan" paragraph below). The
# self-modification dimension applies no equivalent exemption, and this is deliberate, not an
# oversight. Once `--invocation-count` is same-cycle-scoped (D3 above), an edge-connected pair can
# NEVER share that count in the first place — Stage MT-3 step 3's eligibility rule in
# skills/skill-orchestrate/SKILL.md makes it structurally impossible for a `dependencies[]`-edge
# predecessor/successor pair to occupy the same `eligible_tasks` batch, because the successor is
# never eligible until the predecessor leaves the non-terminal set. An explicit dependency-edge
# exemption in the self-mod branch would therefore be unreachable dead code: the condition it
# would guard against (an edge-connected pair sharing a co-dispatch count) cannot occur. The
# asymmetry between the two dimensions is real but load-bearing only on the collision side, whose
# comparison set spans every non-terminal task in state — including ones far outside the current
# wave/cycle — where an edge-connected pair CAN and does otherwise collide.
#
# Degradation (D5): a missing, unreadable, or unparseable critical-path data file does NOT exit
# non-zero and does NOT disable the rest of admission — it sets self_modifying: null on every
# verdict, prints one loud line to stderr, and falls through to the ordinary collision scan
# unaffected. Silent disablement (returning false as if no candidate were ever self-modifying) is
# the one behavior this script must never produce for a degraded data file.
#
# Degenerate candidates (self_modifying still computed per the rule above; decision resolves to a
# plain "admit" verdict with no collision fields in the FIRST two cases below, exactly as in v1
# — the THIRD case gained its own blocking posture in v6, see "Admission Posture for an ABSENT
# file_scope" above):
#   - task_number absent from active_projects (unknown task) — self_modifying: false (no
#     file_scope to test) unless degraded, then null.
#   - task_number's status is terminal (completed, abandoned, expanded — case-insensitive) — the
#     candidate's own file_scope is still tested against the critical-path list (so a terminal
#     candidate that WOULD be self-modifying is still visible in the verdict), but a terminal
#     candidate is never deferred by this script — it will not be dispatched regardless.
#   - task_number's file_scope is null, missing, or an empty array — self_modifying: false
#     (trivially no scope to match) unless degraded, then null; decision is "admit" carrying
#     absent_scope_advisory for a cross_batch comparison, or (NEW in v6) "defer" with
#     defer_reason "absent_file_scope" for an in_batch comparison when this candidate is not this
#     cycle's designated absent-scope candidate and is not phase-exempt — see the ruling above.
#
# Comparison set for the collision scan (per candidate, only reached when self_modifying is not
# true): every entry in active_projects whose status is NOT one of {completed, abandoned,
# expanded} (case-insensitive, so "PR READY" / "Completed" etc. are all handled), excluding the
# candidate itself, per rules/state-management.md's terminal-state list (Terminal states:
# [COMPLETED], [ABANDONED], [EXPANDED]) — every other status (not_started, researching,
# researched, planning, planned, implementing, partial, pr_ready/"PR READY", blocked) is
# compared. Any task connected to the candidate by a dependencies[] chain of ANY length, in
# EITHER direction, is excluded from the comparison set entirely (Phase 2 of the authored-batch
# width work, dep_closure() below — NOT direct-edge-only, as an earlier revision of this
# paragraph stated: a transitive chain serializes a pair just as truly as a direct edge would. If
# A depends on B and B depends on C, A can never dispatch before C regardless of whether any edge
# names C directly, so a shared file_scope path between A and C must not defer either one. A
# direct edge is simply the length-1 case of this same closure test, so the pre-existing
# direct-only behavior is subsumed, never narrowed.
#
# Deferral-direction rule for file_scope_collision (this is the load-bearing semantic, read
# carefully):
#   - in_batch (the colliding task is itself one of this invocation's <task_number> arguments):
#     the candidate defers ONLY against a task with a LOWER project_number that is ITSELF admitted
#     this cycle (NARROWED, still v5, no version bump -- see docs/architecture/batch-admit-schema.md's
#     Version History for the full record). A higher-numbered in-batch task defers instead only
#     when the lower-numbered peer actually admits; when the lower-numbered peer itself defers (for
#     any reason -- file_scope_collision, self_modifying, or session_active), it poses no
#     concurrent-write hazard (it never dispatches this cycle) and no longer blocks a
#     higher-numbered peer merely by sharing project_number ordering and file_scope overlap.
#   - cross_batch (the colliding task is NOT one of this invocation's arguments): the candidate
#     defers ONLY while the colliding task carries execution evidence — status in
#     {researching, planning, implementing} (case-insensitive; NARROWED in v5, was
#     "unconditionally, regardless of project_number ordering" through v4). An out-of-batch task
#     cannot itself be deferred by an invocation it is not part of, so there is still no symmetric
#     "the other one defers instead" outcome available — but a cross_batch task that is provably
#     IDLE (no execution evidence: not_started, blocked, partial, pr_ready, or any other
#     non-in-flight non-terminal status) is no longer able to permanently block a candidate merely
#     by sitting in state.json. An idle cross_batch overlap now ADMITS instead, carrying a loud
#     idle_overlap_advisory (see the field list above) rather than silently vanishing. This is
#     evidence-gating, not batch-size-gating: the check still runs the full comparison set at any
#     batch size, and an idle overlap discovered in a batch of one behaves identically to one
#     discovered in a batch of fifty.
#
# Deferral rule for absent_file_scope (NEW in v6 — a DIFFERENT kind of fact from
# file_scope_collision above, read carefully): an absent file_scope has NO colliding task and NO
# overlapping path to name — this is MISSING information, not a detected conflict — so it does
# not reuse file_scope_collision's payload shape (which would leave colliding_task_number,
# colliding_task_status, overlapping_path, collision_scope, and corroborated_by all
# present-but-empty, violating this schema's "present only when..." discipline). It is its own
# defer_reason with its own payload field, designated_absent_candidate (see the field list
# above):
#   - in_batch (co-dispatched this wave/cycle, `--invocation-count` > 1): the candidate defers
#     UNLESS it is this cycle's designated absent-scope candidate (the lowest task number among
#     this cycle's absent-scope candidates — the SAME ascending-first-match tie-breaker
#     convention `self_modifying` already uses) OR it is phase-exempt (mapped via --phase-map to
#     "research" or "plan" — a research/plan dispatch touches only the task's own reports/ or
#     plans/ subdirectory, never orchestrator machinery, so its IMPLEMENTATION footprint being
#     undeclared is a pure false positive, identical rationale to the self-mod branch's own
#     phase-aware gate). This is a one-cycle ORDERING CONSTRAINT, not an exclusion: the deferred
#     candidate resolves in a later cycle once the designated candidate clears (dispatches,
#     completes, or otherwise leaves this cycle's candidate set) — self-clearing, same as every
#     other defer_reason this script emits.
#   - cross_batch (not co-dispatched this cycle, or `--invocation-count` == 1): NEVER defers —
#     see "Admission Posture for an ABSENT file_scope" above for the full advisory-only ruling and
#     its recorded promotion criterion.
#   - Override semantics: NO override flag exists for absent_file_scope, unlike self_modifying's
#     consumer-side `--allow-self-modifying`. This is deliberate, not an oversight: the defer
#     self-clears next cycle via the same tie-breaker convergence self_modifying already relies
#     on, and the real remedy — declare a file_scope — is a one-line state.json edit available to
#     any operator immediately, so no bypass flag is needed to unblock a legitimately urgent
#     dispatch. absent_file_scope sits alongside file_scope_collision and session_active in this
#     respect (neither of those has an override flag either), not alongside self_modifying.
#
# Determinism: among the surviving comparison set (terminal-excluded, edge-excluded, and — for
# in_batch pairs only — direction-filtered), tasks are visited in ASCENDING project_number order;
# the FIRST task with an overlapping file_scope wins and its verdict is emitted. No exhaustive
# collection of all collisions is attempted or reported. The self-modification check is likewise
# first-match: the FIRST critical-path entry (in the data file's declared order, expanded across
# scope_roots) that overlaps any of the candidate's own file_scope entries wins.
#
# Admitted-set-only in_batch narrowing (candidate-level ordering, distinct from the
# within-comparison-set ordering above): candidates are folded in a PROGRESS-AWARE order
# ($fold_order, NEW in v8) -- in-flight candidates (status in {researching, planning,
# implementing}) FIRST, then every other candidate, ascending project_number WITHIN each of
# those two groups (so two in-flight candidates, or two non-in-flight candidates, still break
# ties by ascending project_number, preserving today's determinism for that case) -- into a
# running admitted-set lookup, and an in_batch collision blocks a candidate only when the PEER
# THAT PRECEDES IT IN $fold_order's OWN verdict, already decided by the time this candidate is
# folded, is itself "admit" -- not merely that the peer appears somewhere in this invocation's
# argument list, and NOT merely that the peer has a lower project_number (the plain-ascending
# rule this replaces). NDJSON is still emitted in the original caller-argument order regardless
# of this decision-computation order; see docs/architecture/batch-admit-schema.md for the full
# narrative.
#
# Why this check is evidence-gated between blocking and advisory (REWRITTEN in v5 — the pre-v5
# text asserted blanket blocking for the cross_batch case and is gone; it self-contradicted by
# arguing concurrent-write harm from a task it simultaneously conceded "is not running"): the
# criterion imported for the blocking-vs-advisory decision is "computable from on-disk state
# alone, and the harm of skipping it is silent and hard to detect later." An in_batch collision,
# and a cross_batch collision against a task carrying execution evidence (status in
# {researching, planning, implementing}), both satisfy that criterion in full — both are
# computable from a read of specs/state.json, and if skipped, two sessions can concurrently edit
# the same files with no lock contention and no visible symptom until a merge conflict or a
# silently overwritten edit turns up much later. Those stay BLOCKING. A cross_batch collision
# against a task with NO execution evidence satisfies neither half: there is no second session
# to concurrently edit anything — the colliding task simply is not running, and nothing is lost by
# not blocking on it today. The only real residual concern is ORDERING (should the candidate wait
# until the idle task eventually runs?), and ordering is exactly what dependencies[] exists to
# express; it is not a concurrent-write hazard and does not belong behind a defer that can never
# self-clear until the idle task changes status on its own. That case is ADVISORY: it admits, and
# surfaces the suppressed overlap loudly via idle_overlap_advisory (see the field list above)
# rather than silently. The self-modifying check is unaffected by this narrowing and keeps its own
# unconditional blocking profile: it is computable from the candidate's own on-disk file_scope
# alone, and the harm of skipping it — an unverifiable orchestrator-machinery fix bundled into a
# multi-task batch commit — is silent and hard to attribute later, regardless of what any other
# task's status is. A later maintainer who reads the general literature on false positives from
# coarse directory-prefix scope declarations and is tempted to relax either the in_batch check, the
# in-flight cross_batch check, or the self-modifying check to advisory should re-derive the
# criterion above first — the false-positive cost for all three of those is a deferred task, not
# silent data loss, so the two are not comparable and the advisory relaxation is not warranted by
# that literature alone. This narrowing is evidence-gating (does the colliding task carry proof of
# being in flight?), not batch-size-gating (how many candidates are in this invocation?) — the
# comparison set and its size are unchanged; only the disposition of a provably idle cross_batch
# member changed.
#
# Exit codes:
#   0 - verdicts were emitted successfully on stdout, REGARDLESS of how many are "defer".
#       Verdicts are data, not errors: this script never exits non-zero merely because a
#       candidate was deferred, and it never writes to state.json (pure predicate, read-only).
#   2 - usage error (zero <task_number> arguments, any argument that is not a non-negative
#       integer, or a non-integer --invocation-count value), or state unavailable (jq missing, or
#       STATE_FILE missing/unparseable). Nothing is printed on stdout in either case; a single
#       loud line naming the reason goes to stderr.
#
# Output-channel discipline — AUDITED CLEAN, no change needed (audited alongside the fd-3
# structural fix in orchestrate-cycle-plan.sh/orchestrate-cycle-postflight.sh): this script
# already emits exactly once at the end (`printf '%s\n' "$verdicts"`), and every diagnostic
# above that point is already `>&2`. There is no per-call-site stopgap to remove and no
# entry-point redirect needed here. Do not re-open this question without new evidence.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
# Degrade-safe guarded source (context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy
# Emission Sites" subsection, Decision 1(c)): a missing lib falls back to a no-op fragment rather
# than a source-time failure.
_RR_LIB="${SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
# shellcheck source=lib/redeploy-remedy-lib.sh
[ -f "$_RR_LIB" ] && . "$_RR_LIB"
# No local fallback FUNCTION here (unlike this pattern's other call sites): this file is on
# lint-json-channel-discipline.sh's EMIT_PERLINE_FILES list (a JSON-on-stdout script with no
# structural exec redirect), where a second unredirected printf/echo anywhere in the file --
# even one that only ever executes inside a captured command substitution, never reaching the
# script's real stdout -- is indistinguishable from a genuine leak to that lint's static
# per-line scan. Resolved into a plain variable assignment instead (no printf/echo token on
# either branch), computed once, at the single call site below.
if declare -F redeploy_remedy >/dev/null 2>&1; then
  _RR_REMEDY_TEXT="$(redeploy_remedy)"
else
  _RR_REMEDY_TEXT="regenerate via the picker's [Reload All]/[Regenerate] entries, or bash .claude/scripts/deploy-headless.sh."
fi
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
# Fail CLOSED (never fall back to an inline copy or skip the check) if the shared overlap-
# predicate lib is unsourceable. Deployed path: .claude/scripts/lib/file-scope-overlap.sh;
# source-store path: agent-system/extensions/core/scripts/lib/file-scope-overlap.sh. A missing
# copy at the deployed path most likely just means this repo's .claude/ predates this file's
# addition to the core manifest and has not been regenerated since -- the historical defect class
# where a subdirectory-declared scripts/hooks entry was silently dropped even on a resync (the
# retired glob+allow-list sync engine's top-path-segment allow-list bug) is fixed: the deploy tree
# is now driven by a single manifest-driven engine that addresses every declared entry by its
# manifest path. Remedy: regenerate via the picker's [Reload All]/[Regenerate] entries or
# bash .claude/scripts/deploy-headless.sh so the file reaches .claude/scripts/lib/.
if ! . "${SCRIPT_DIR}/lib/file-scope-overlap.sh" 2>/dev/null; then
  echo "ERROR: orchestrate-batch-admit.sh: could not source ${SCRIPT_DIR}/lib/file-scope-overlap.sh." >&2
  echo "  Source-store copy: agent-system/extensions/core/scripts/lib/file-scope-overlap.sh" >&2
  echo "  Remedy: $_RR_REMEDY_TEXT" >&2
  echo "  Failing CLOSED: no fallback overlap check will run; batch admission is blocked." >&2
  exit 2
fi
STATE_FILE="$PROJECT_ROOT/specs/state.json"
CRITICAL_PATHS_FILE="$SCRIPT_DIR/../context/reference/orchestrator-critical-paths.json"

# --- argument parsing: --invocation-count <N> (D3) and --session-id <id> (D6) ahead of
# positional task_number validation ---
invocation_count_arg=""
session_id_arg=""
phase_map_arg=""
failed_tasks_arg=""
task_args=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --invocation-count)
      invocation_count_arg="${2:-}"
      shift 2 2>/dev/null || shift
      ;;
    --invocation-count=*)
      invocation_count_arg="${1#--invocation-count=}"
      shift
      ;;
    --session-id)
      session_id_arg="${2:-}"
      shift 2 2>/dev/null || shift
      ;;
    --session-id=*)
      session_id_arg="${1#--session-id=}"
      shift
      ;;
    --phase-map)
      phase_map_arg="${2:-}"
      shift 2 2>/dev/null || shift
      ;;
    --phase-map=*)
      phase_map_arg="${1#--phase-map=}"
      shift
      ;;
    --failed-tasks)
      failed_tasks_arg="${2:-}"
      shift 2 2>/dev/null || shift
      ;;
    --failed-tasks=*)
      failed_tasks_arg="${1#--failed-tasks=}"
      shift
      ;;
    *)
      task_args+=("$1")
      shift
      ;;
  esac
done

if [ -n "$invocation_count_arg" ]; then
  case "$invocation_count_arg" in
    ''|*[!0-9]*)
      echo "ERROR: orchestrate-batch-admit.sh: '--invocation-count $invocation_count_arg' is not a non-negative integer." >&2
      exit 2
      ;;
  esac
fi

# --phase-map <task:group[,task:group...]> (D-phase): OPTIONAL. Absent -> today's behavior
# exactly (no candidate is phase-exempted). Malformed-value rejection posture matches
# --invocation-count above: a value that does not match the closed grammar is a usage error, not
# a best-effort partial parse.
if [ -n "$phase_map_arg" ]; then
  if ! [[ "$phase_map_arg" =~ ^[0-9]+:[a-zA-Z_]+(,[0-9]+:[a-zA-Z_]+)*$ ]]; then
    echo "ERROR: orchestrate-batch-admit.sh: '--phase-map $phase_map_arg' is not a valid task:group[,task:group...] list." >&2
    exit 2
  fi
fi

# --failed-tasks <csv> (NEW): OPTIONAL. Absent -> today's behavior exactly (empty exclusion set).
# Malformed-value rejection posture matches --invocation-count/--phase-map above: a value that
# does not match a comma-separated non-negative-integer list is a usage error, not a best-effort
# partial parse. Converted to a JSON array for the jq program further below, after the jq
# availability check, so a missing jq binary is reported by that check's own clean message
# rather than a raw "command not found" from this conversion.
if [ -n "$failed_tasks_arg" ]; then
  if ! [[ "$failed_tasks_arg" =~ ^[0-9]+(,[0-9]+)*$ ]]; then
    echo "ERROR: orchestrate-batch-admit.sh: '--failed-tasks $failed_tasks_arg' is not a valid comma-separated list of non-negative integers." >&2
    exit 2
  fi
fi

# --- usage validation: zero positional args, or any non-integer positional arg, is a usage error ---
if [ "${#task_args[@]}" -eq 0 ]; then
  echo "ERROR: orchestrate-batch-admit.sh requires at least one <task_number> argument." >&2
  exit 2
fi

for arg in "${task_args[@]}"; do
  case "$arg" in
    ''|*[!0-9]*)
      echo "ERROR: orchestrate-batch-admit.sh: '$arg' is not a non-negative integer task_number." >&2
      exit 2
      ;;
  esac
done

if [ -z "$invocation_count_arg" ]; then
  invocation_count_arg=${#task_args[@]}
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: orchestrate-batch-admit.sh: jq is not available; cannot evaluate admission." >&2
  exit 2
fi

if [ -n "$failed_tasks_arg" ]; then
  failed_tasks_json=$(printf '%s' "$failed_tasks_arg" | tr ',' '\n' | jq -R 'tonumber' | jq -sc '.')
else
  failed_tasks_json='[]'
fi

if [ ! -f "$STATE_FILE" ]; then
  echo "ERROR: orchestrate-batch-admit.sh: state file not found at $STATE_FILE." >&2
  exit 2
fi

# --- load and expand the critical-path data file (D5: degrade visibly, never silently) ---
degraded="false"
critical_expanded_json='[]'
if [ ! -f "$CRITICAL_PATHS_FILE" ]; then
  echo "WARNING: orchestrate-batch-admit.sh: critical-path data file not found at $CRITICAL_PATHS_FILE; self-modification check DEGRADED (self_modifying will be null on every verdict)." >&2
  degraded="true"
else
  critical_raw_json=$(jq -c '.' "$CRITICAL_PATHS_FILE" 2>/dev/null) || true
  if [ -z "$critical_raw_json" ] || [ "$critical_raw_json" = "null" ]; then
    echo "WARNING: orchestrate-batch-admit.sh: critical-path data file at $CRITICAL_PATHS_FILE is unparseable; self-modification check DEGRADED (self_modifying will be null on every verdict)." >&2
    degraded="true"
  else
    critical_expanded_json=$(jq -c '
      (.scope_roots // []) as $roots |
      (.critical_paths // []) as $paths |
      [ $roots[] as $r | $paths[] as $p | {path: ($r + "/" + $p.path), label: $p.label} ]
    ' <<<"$critical_raw_json" 2>/dev/null) || true
    if [ -z "$critical_expanded_json" ]; then
      echo "WARNING: orchestrate-batch-admit.sh: critical-path data file at $CRITICAL_PATHS_FILE failed to expand (unexpected shape); self-modification check DEGRADED (self_modifying will be null on every verdict)." >&2
      degraded="true"
      critical_expanded_json='[]'
    fi
  fi
fi

# --- load and expand the shared-record data file (NEW, goal (b) of the rolling-dispatch-and-
# shared-record-scope decision): same scope_roots × entries expansion and the same loud-
# degradation-on-absence/unparseable posture as the critical-path loader immediately above --
# an absent or broken file degrades to an empty list with a named WARNING, never a silent empty.
# Unlike the critical-path loader, a degraded shared-record list has NO effect on
# `self_modifying` or on overall admission correctness: it only means a pair whose in_batch
# overlap would have been recognized as confined to a declared shared-record path instead falls
# through to the ordinary file_scope_collision defer -- today's pre-existing, safe behavior.
SHARED_RECORD_PATHS_FILE="$SCRIPT_DIR/../context/reference/shared-record-paths.json"
shared_record_expanded_json='[]'
if [ ! -f "$SHARED_RECORD_PATHS_FILE" ]; then
  echo "WARNING: orchestrate-batch-admit.sh: shared-record data file not found at $SHARED_RECORD_PATHS_FILE; shared-record admission advisory DEGRADED (no shared_record_admission_advisory will ever appear; an in_batch overlap confined to what would have been a declared shared-record path still defers as an ordinary file_scope_collision)." >&2
else
  shared_record_raw_json=$(jq -c '.' "$SHARED_RECORD_PATHS_FILE" 2>/dev/null) || true
  if [ -z "$shared_record_raw_json" ] || [ "$shared_record_raw_json" = "null" ]; then
    echo "WARNING: orchestrate-batch-admit.sh: shared-record data file at $SHARED_RECORD_PATHS_FILE is unparseable; shared-record admission advisory DEGRADED (same fallback as the not-found case above)." >&2
  else
    shared_record_expanded_json=$(jq -c '
      (.scope_roots // []) as $roots |
      (.shared_record_paths // []) as $paths |
      # An empty-string root is a no-op prefix (the bare path, unlike the critical-path loader
      # above, which always prepends $r + "/" because every one of its roots is a real
      # deploy-mirror directory). Shared-record paths are repo-root-relative singletons with no
      # mirror duplication, so "" is the correct (and expected) root value here -- see this data
      # file header comment for the full rationale.
      [ $roots[] as $r | $paths[] as $p |
        {path: (if $r == "" then $p.path else ($r + "/" + $p.path) end), label: $p.label} ]
    ' <<<"$shared_record_raw_json" 2>/dev/null) || true
    if [ -z "$shared_record_expanded_json" ]; then
      echo "WARNING: orchestrate-batch-admit.sh: shared-record data file at $SHARED_RECORD_PATHS_FILE failed to expand (unexpected shape); shared-record admission advisory DEGRADED (same fallback as the not-found case above)." >&2
      shared_record_expanded_json='[]'
    fi
  fi
fi

# --- resolve the session-registry input (D6: --session-id is required for it; omitting it
# degrades visibly, never silently) ---
sessions_json='[]'
if [ -n "$session_id_arg" ]; then
  sessions_json=$("$SCRIPT_DIR/task-lock.sh" session-list 2>/dev/null | jq -s -c '.' 2>/dev/null) || true
  if [ -z "$sessions_json" ]; then
    sessions_json='[]'
  fi
else
  echo "WARNING: orchestrate-batch-admit.sh: --session-id not supplied; the session-registry contention input is SKIPPED for this invocation (no defer_reason: \"session_active\" verdict can fire). Without a caller session id, a just-registered session covering this candidate set would be seen as foreign and every candidate would self-block. Pass --session-id \"\$batch_session_id\" to enable it." >&2
fi

# --- resolve the dirty-working-tree input (dirty_scope_advisory, NEW, additive, no-bump sibling
# to whole_tree_claim above): a plain `git diff --name-only HEAD` over $PROJECT_ROOT, mirroring
# sessions_json's degrade-safe shape verbatim -- any failure (not a git repository, git not on
# PATH, detached-HEAD edge case) degrades to an empty list rather than an error, since this field
# is purely informational and must never block admission. `git diff --name-only HEAD` already
# reports both staged and unstaged changes against HEAD, so no second `--cached` pass is needed.
dirty_paths_json=$(git -C "$PROJECT_ROOT" diff --name-only HEAD 2>/dev/null | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null) || true
if [ -z "$dirty_paths_json" ]; then
  dirty_paths_json='[]'
fi

# Build the candidates JSON array (preserves input order, including duplicates if given).
candidates_json="[$(printf '%s\n' "${task_args[@]}" | paste -sd, -)]" || true

# Single read of STATE_FILE via --slurpfile, feeding one jq program that computes every
# candidate's verdict and prints NDJSON in input order. No second read, no wildcard expansion,
# and no repo-wide filesystem walk of any kind.
# `if VAR=$(cmd); then jq_exit=0; else jq_exit=$?; fi` rather than a bare `VAR=$(cmd)` followed
# by `jq_exit=$?`: a jq failure here is a DOCUMENTED, routine outcome (exit 2, per this script's
# own header) -- under `set -e` a bare failing assignment would abort the script on this line,
# before jq_exit could ever be captured or the clean ERROR message below could print. Wrapping
# the assignment in the `if` test is `-e`-exempt and preserves the captured status exactly,
# mirroring the fix applied to state-write.sh, task-lock.sh, and git-commit-scoped.sh.
if verdicts=$(jq -n -c \
  --argjson candidates "$candidates_json" \
  --slurpfile state_arr "$STATE_FILE" \
  --argjson critical_expanded "$critical_expanded_json" \
  --argjson shared_expanded "$shared_record_expanded_json" \
  --argjson degraded "$degraded" \
  --argjson invocation_count "$invocation_count_arg" \
  --arg own_session_id "$session_id_arg" \
  --argjson sessions "$sessions_json" \
  --argjson dirty_paths "$dirty_paths_json" \
  --arg phase_map_raw "$phase_map_arg" \
  --argjson failed_tasks "$failed_tasks_json" \
  "$FILE_SCOPE_OVERLAP_JQ_DEFS"'

  def is_terminal: ascii_downcase as $s | ($s == "completed" or $s == "abandoned" or $s == "expanded");
  def is_in_flight: ascii_downcase as $s | ($s == "researching" or $s == "planning" or $s == "implementing");

  # dep_closure($all; $n): the set of every project_number TRANSITIVELY reachable from $n by
  # following dependencies[] edges through $all -- i.e. the full set of (in)direct predecessors
  # of $n, not only its direct dependencies[] entries. Used by the comparison-set exclusion below
  # to close the collision exemption over the whole dependency graph (Phase 2 of the
  # authored-batch width work): if A depends on B and B on C, A and C are already
  # serialized just as truly as a direct A-depends-on-C edge would serialize them, so a shared
  # file_scope path between A and C must not defer either one.
  #
  # The graph is a DAG by construction -- update-task-status.sh refuses a --depends-on-add that
  # would introduce a cycle, at write time -- but this walk still carries its own $visited set so
  # a malformed store
  # (hand-edited state.json, a fixture, or a future bug) cannot hang it: a node already visited
  # is never re-expanded, so the walk always terminates in at most (number of distinct
  # project_numbers in $all) steps regardless of what the dependencies[] data actually says.
  def dep_closure($all; $n):
    def expand($frontier; $visited):
      if ($frontier | length) == 0 then $visited
      else
        ($frontier[0]) as $cur |
        if ($visited | index($cur)) != null then
          expand($frontier[1:]; $visited)
        else
          ($visited + [$cur]) as $visited2 |
          (([$all[] | select(.project_number == $cur)] | first).dependencies // []) as $deps |
          expand(($frontier[1:] + $deps); $visited2)
        end
      end;
    (([$all[] | select(.project_number == $n)] | first).dependencies // []) as $start_deps |
    expand($start_deps; []);

  ($state_arr[0].active_projects // []) as $all |
  $candidates as $cands |
  $critical_expanded as $crit |
  $shared_expanded as $shared |
  $degraded as $is_degraded |
  $invocation_count as $inv_count |
  $own_session_id as $own_sid |
  $sessions as $sess_list |
  $dirty_paths as $dirty |
  $failed_tasks as $failed |
  ($phase_map_raw
   | if . == "" then {}
     else (split(",") | map(split(":")) | map({(.[0]): .[1]}) | add)
     end
  ) as $phase_map |
  # Designated self-modifying candidate (D-tiebreak, NEW): the LOWEST task number, among the
  # candidates in this cycle, whose own file_scope matches a critical path (non-degraded,
  # non-terminal, non-empty file_scope) -- same ascending-project_number-first-match determinism
  # convention already used by the in_batch deferral direction above. Computed once per
  # invocation, over the full $cands set, independent of any one candidate branch below, as a
  # `min` over $cands -- UNAFFECTED by the progress-aware $fold_order visit order below, since
  # it never folds and never reads $fold_order at all. null when no candidate in this cycle is
  # self-modifying.
  ($cands
   | map(. as $n |
       ([$all[] | select(.project_number == $n)] | first) as $e |
       (
         if ($e == null) then false
         elif $is_degraded then false
         elif (($e.status // "") | is_terminal) then false
         elif (($e.file_scope // []) | length) == 0 then false
         else (self_mod_match($e.file_scope; $crit) != null)
         end
       ) as $matches |
       if $matches then $n else null end
     )
   | map(select(. != null))
   | if length > 0 then min else null end
  ) as $designated_sm_candidate |

  # Designated absent-scope candidate (NEW, Phase-3-of-the-absent-scope-ruling): the LOWEST task
  # number, among the candidates in this cycle, that is known, non-terminal, and has an
  # absent/empty file_scope (missing key, literal null, or empty array) -- same
  # ascending-project_number-first-match determinism convention as $designated_sm_candidate
  # above. Computed once per invocation, over the full $cands set, independent of any one
  # candidate branch below, as a `min` over $cands -- likewise UNAFFECTED by the progress-aware
  # $fold_order visit order below. null when no candidate in this cycle has an absent
  # file_scope.
  ($cands
   | map(. as $n |
       ([$all[] | select(.project_number == $n)] | first) as $e |
       (
         if ($e == null) then false
         elif (($e.status // "") | is_terminal) then false
         else (($e.file_scope // []) | length) == 0
         end
       ) as $matches |
       if $matches then $n else null end
     )
   | map(select(. != null))
   | if length > 0 then min else null end
  ) as $designated_absent_candidate |

  # $fold_order (progress-aware fold order, NEW): the OUTER candidate-level visit order the fold
  # below folds in -- in-flight candidates (is_in_flight over each candidate own state.json
  # status) FIRST, then every other candidate, ascending project_number WITHIN each of those two
  # groups (so two in-flight candidates, or two non-in-flight candidates, break ties by ascending
  # project_number exactly as the whole fold used to). Computed ONCE, before the fold, exactly
  # like $designated_sm_candidate/$designated_absent_candidate above -- but this one single
  # ordering is read BY the fold direction predicate below, which those two designated-candidate
  # computations never are. This is the only code in this script whose output depends on fold
  # VISIT order; the final NDJSON emit stage (bottom of this program) iterates `$cands[]` -- the
  # caller own original argument order -- never `$fold_order[]`, so this reordering is invisible
  # to every consumer that reads verdicts positionally.
  (
    $cands
    | map(. as $n | {n: $n, inflight: ((([$all[] | select(.project_number == $n)] | first) | (.status // "")) | is_in_flight)})
    | ((map(select(.inflight)) | sort_by(.n) | map(.n)) + (map(select(.inflight | not)) | sort_by(.n) | map(.n)))
  ) as $fold_order |

  (
    reduce $fold_order[] as $c (
      {results: {}};
      . as $acc |
      (
    ([$all[] | select(.project_number == $c)] | first) as $entry |
    ($phase_map[($c|tostring)] // null) as $phase_group |

    if ($entry == null) then
      {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit",
       self_modifying: (if $is_degraded then null else false end)}
    elif (($entry.status // "") | is_terminal) then
      {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit",
       self_modifying: (if $is_degraded then null else (self_mod_match($entry.file_scope; $crit) != null) end)}
    elif (($entry.file_scope // []) | length) == 0 then
      # Admission Posture for an ABSENT file_scope (see the header ruling above): cross_batch
      # stays advisory-only (admit, carrying absent_scope_advisory); in_batch is BLOCKING via the
      # absent_file_scope defer_reason below, converging through the SAME designated-candidate
      # tie-breaker pattern self_modifying already uses (lowest task number among the
      # absent-scope candidates in this cycle admits; every other one defers this wave/cycle). A
      # research or plan dispatch is exempt unconditionally, for the identical D-phase rationale
      # the self-mod branch below already applies: it touches only the own reports/ or plans/
      # subdirectory of the task, never orchestrator machinery, so deferring it merely because its
      # IMPLEMENTATION footprint is undeclared would be a pure false positive. scope_state
      # distinguishes the three sub-states BEFORE the `// []` coalesce above erases the
      # difference between them -- same vocabulary validate-state.sh Check 10 and
      # orchestrate-predispatch-review.sh Class F already use.
      (if (($entry | has("file_scope")) | not) then "missing_key"
       elif ($entry.file_scope == null) then "null_value"
       else "empty_array"
       end) as $scope_state |
      {
        scope_state: $scope_state,
        codispatch_count: $inv_count,
        reason: ("file_scope is " + $scope_state + " for candidate #" + ($c|tostring) +
                 "; declare a file_scope, or run plan-file-scope-harvest.sh / backfill-file-scope.sh once a plan exists")
      } as $absent_advisory |
      if ($phase_group == "research" or $phase_group == "plan") then
        {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit",
         self_modifying: (if $is_degraded then null else false end),
         absent_scope_advisory: $absent_advisory}
      elif ($inv_count > 1 and $c != $designated_absent_candidate) then
        {
          "$schema": "orchestrate-batch-admit-v7",
          task_number: $c,
          decision: "defer",
          self_modifying: (if $is_degraded then null else false end),
          defer_reason: "absent_file_scope",
          designated_absent_candidate: $designated_absent_candidate,
          reason: ("candidate #" + ($c|tostring) + " has an absent file_scope (" + $scope_state +
                   "); deferred this wave/cycle in favor of designated absent-scope candidate #" +
                   ($designated_absent_candidate|tostring) + " (lowest task number among the absent-scope candidates in this cycle) -- this is a one-cycle ORDERING CONSTRAINT, not an exclusion: candidate #" + ($c|tostring) + " resolves in a later cycle, in sequence, once #" + ($designated_absent_candidate|tostring) + " clears; the real remedy is to declare a file_scope, which clears this defer immediately")
        } + {absent_scope_advisory: $absent_advisory}
      else
        {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit",
         self_modifying: (if $is_degraded then null else false end),
         absent_scope_advisory: $absent_advisory}
      end
    else
      ($entry.dependencies // []) as $c_deps |
      ($entry.file_scope) as $c_scope |
      (if $is_degraded then null else self_mod_match($c_scope; $crit) end) as $sm_hit |
      (if $is_degraded then null else ($sm_hit != null) end) as $sm_flag |
      # Cross-session hazard (NEW, additive, no-bump sibling to the absent-scope ruling above):
      # closes the absorbed cross-session-blindness gap where the verdict of a self-modifying
      # candidate carried no cross-session collision result at all, even when the covered scope
      # of a live foreign session overlapped it. All five session_contention() arguments are
      # already in lexical scope here ($c_scope bound above; $c, $own_sid, $all, $sess_list are
      # invocation-level). Computed once, reused by BOTH self-mod ADMIT branches below (the
      # phase-exempt admit and the tie-break-winner/solo admit) -- deliberately NEVER attached to
      # the self_modifying DEFER branch immediately below, which already carries its own reason
      # and remedy; adding a second hazard there would wrongly suggest the defer is CAUSED by the
      # session overlap when it is not. Never changes any decision -- purely additive.
      (session_contention($c_scope; $c; $own_sid; $all; $sess_list)) as $cross_sess_hit |
      (
        if $cross_sess_hit == null then {} else
          {
            cross_session_hazard: {
              session_id: $cross_sess_hit.session_id,
              colliding_task_number: $cross_sess_hit.covered_task_number,
              overlapping_path: $cross_sess_hit.overlapping_path,
              session_liveness_reason: $cross_sess_hit.liveness_reason,
              reason: ("live registered session " + $cross_sess_hit.session_id + " (liveness: " +
                       $cross_sess_hit.liveness_reason + ") covers non-terminal task #" +
                       ($cross_sess_hit.covered_task_number|tostring) +
                       " whose registered file_scope overlaps this self-modifying candidate at " +
                       $cross_sess_hit.overlapping_path +
                       "; concurrent orchestrator-critical edits are possible -- coordinate with that session before dispatching")
            }
          }
        end
      ) as $cross_session_hazard_frag |
      # Whole-tree-claim annotation (Part A, NEW, v7): a FIFTH, orthogonal dimension to the
      # self-modification hazard above -- a plan phase that invokes whole-tree regeneration
      # declares the reserved `whole_tree_claim_sentinel` token (spliced in from
      # lib/file-scope-overlap.sh) in its own file_scope, harvested there with zero parser
      # change. This fragment is PURELY ADDITIVE (merged into every verdict object this whole
      # branch returns, admit or defer, self-modifying or not) -- "the hazard stays visible even
      # when not deferred", the same convention self_modifying already uses. It never changes a
      # DECISION by itself; the decision-affecting half of this dimension lives below, where the
      # the collision scan above computes $hit, inspected for a sentinel-vs-sentinel match.
      ((($c_scope // []) | index(whole_tree_claim_sentinel)) != null) as $c_has_whole_tree_claim |
      (if $c_has_whole_tree_claim then {whole_tree_claim: true} else {} end) as $whole_tree_claim_frag |
      # dirty_scope_advisory (NEW, additive, no-bump sibling to whole_tree_claim above): fires
      # when this candidate own file_scope intersects the currently dirty working tree (the
      # `$dirty` list bound at invocation level above), so an operator can commit a foreign hunk
      # separately before an implement dispatch whole-file staging sweeps it into this task own
      # commit. Depends only on $c_scope, like whole_tree_claim -- not a cross-task or
      # cross-session comparison -- so it applies uniformly across every branch below, merged
      # wherever $whole_tree_claim_frag already is. Collects EVERY intersecting dirty path (not
      # just the first) via one scopes_overlap_first() call per dirty path: each call returns
      # that single path when it overlaps $c_scope, or contributes nothing (`empty`) when it does
      # not, so the surrounding array comprehension accumulates the full intersection in one pass.
      # Never changes decision, defer_reason, or exit code -- purely informational.
      ([ $dirty[] as $d | scopes_overlap_first($c_scope; [$d]) ]) as $dirty_scope_hits |
      (if ($dirty_scope_hits | length) > 0 then
         {
           dirty_scope_advisory: {
             dirty_paths: $dirty_scope_hits,
             reason: ("candidate #" + ($c|tostring) + " own file_scope intersects " +
                      ($dirty_scope_hits | length | tostring) +
                      " uncommitted path(s) in the working tree (" +
                      ($dirty_scope_hits | join(", ")) +
                      "); commit the listed path(s) separately before this task own implement dispatch sweeps them into its commit")
           }
         }
       else {} end
      ) as $dirty_scope_frag |
      if ($sm_flag == true) then
        if ($phase_group == "research" or $phase_group == "plan") then
          # Phase-aware gate (D-phase, NEW): a research or plan dispatch touches only the own
          # reports/ or plans/ subdirectory of the task, plus its own
          # .return-meta.json/.orchestrator-handoff.json -- never orchestrator machinery -- so
          # deferring it merely because the IMPLEMENTATION footprint of the task names a critical
          # path is a pure false positive. Exempt unconditionally from both
          # the tie-breaker and the raw inv_count check; self_modifying stays true (hazard visible).
          {
            "$schema": "orchestrate-batch-admit-v7",
            task_number: $c,
            decision: "admit",
            self_modifying: true
          } + $cross_session_hazard_frag + $whole_tree_claim_frag + $dirty_scope_frag
        elif ($inv_count > 1 and $c != $designated_sm_candidate) then
          {
            "$schema": "orchestrate-batch-admit-v7",
            task_number: $c,
            decision: "defer",
            self_modifying: true,
            defer_reason: "self_modifying",
            critical_path: $sm_hit.path,
            critical_label: $sm_hit.label,
            reason: ("candidate #" + ($c|tostring) + " file_scope names orchestrator-critical path \"" + $sm_hit.path + "\" (" + $sm_hit.label + "); deferred this wave/cycle in favor of designated self-modifying candidate #" + ($designated_sm_candidate|tostring) + " (lowest task number among the self-modifying candidates in this cycle) -- this is an ORDERING CONSTRAINT, not an exclusion: candidate #" + ($c|tostring) + " resolves in a later cycle, in sequence, once #" + ($designated_sm_candidate|tostring) + " clears, or pass --allow-self-modifying to override")
          } + $whole_tree_claim_frag + $dirty_scope_frag
        else
          {
            "$schema": "orchestrate-batch-admit-v7",
            task_number: $c,
            decision: "admit",
            self_modifying: true
          } + $cross_session_hazard_frag + $whole_tree_claim_frag + $dirty_scope_frag
        end
      else
        (dep_closure($all; $c)) as $c_closure |
        (
          [
            $all[] | . as $t | select(
              ($t.project_number != $c) and
              ((($t.status // "") | is_terminal) | not) and
              # A task charged to failed_tasks THIS invocation is excluded here too, alongside
              # the existing is_terminal exclusion. status alone cannot express this: failed_tasks
              # is same-invocation scheduling bookkeeping (mt_state_file), deliberately never
              # written back into the .status field in state.json, so a failed task status
              # string stays non-terminal even though nothing will execute it again for the rest
              # of this invocation -- without this exclusion it would keep claiming its declared
              # file_scope and stranding every sibling that overlaps it.
              (($failed | index($t.project_number)) == null) and
              # TRANSITIVE closure exclusion (Phase 2, authored-batch width work): excludes $t
              # when $c and $t are connected by a dependencies[] chain of ANY length in EITHER
              # direction, not only a direct edge. $c_closure (computed once per candidate,
              # above) is the full transitive-predecessor set of $c; dep_closure($all;
              # $t.project_number) is the same for $t. A direct edge is the length-1 case of this
              # closure test, so this subsumes (never narrows) the pre-existing direct-only
              # behavior.
              (($c_closure | index($t.project_number)) == null) and
              ((dep_closure($all; $t.project_number) | index($c)) == null)
            )
          ] | sort_by(.project_number)
        ) as $comparison_set |
        (
          [
            $comparison_set[] as $other |
            ($other.project_number) as $other_num |
            ($cands | index($other_num)) as $in_batch_idx |
            (if $in_batch_idx == null then "cross_batch" else "in_batch" end) as $scope_kind |
            # NARROWED (admitted-set-only in_batch deferral): an in_batch peer blocks the
            # candidate only when that peer is ITSELF admitted this cycle -- its already-folded
            # verdict (this fold visits $fold_order, the progress-aware order computed above, so
            # every in_batch peer that PRECEDES $c in that order has already been folded by the
            # time $c is reached) must read decision == "admit". "Precedes in $fold_order" (NOT
            # "has a lower project_number" any more) is what makes an in-flight peer win
            # regardless of its own project_number: PHASE 5 CHANGE, replacing the plain
            # project_number comparison this predicate used before. A lookup miss degrades to
            # "admit-the-peer" (does not block), matching the existing degrade-to-admit posture
            # used elsewhere in this script; it is unreachable
            # by construction here because $in_batch_idx != null is exactly the guard that reached
            # this branch. Duplicate positional task numbers (pre-existing edge case, deliberately
            # unchanged): a duplicate folded twice looks itself up and finds its own
            # first-occurrence verdict.
            select($scope_kind == "cross_batch" or ((($fold_order | index($other_num)) < ($fold_order | index($c))) and ((($acc.results[($other_num|tostring)].decision) // "admit") == "admit"))) |
            # shared-record filter-before-compare (NEW, goal (b)): both scopes are passed through
            # shared_record_filter BEFORE the overlap predicate runs -- filtering happens before
            # the comparison, never branched on after the hit -- so a pair whose ONLY overlap is
            # a declared shared-record path produces no $ov_path at all (admits), while a pair
            # ALSO sharing a real path still produces one (defers), because the real path
            # survives the filter on both sides.
            # whole_tree_claim_sentinel is NEVER filtered (a fixed contract of shared_record_filter
            # itself), so the whole-tree-claim admission dimension below is completely untouched.
            (shared_record_filter($c_scope; $shared)) as $c_scope_filtered |
            (shared_record_filter(($other.file_scope // []); $shared)) as $other_scope_filtered |
            # [...] | first (NOT a bare `as` binding): scopes_overlap_first_preferring_concrete
            # follows the same empty-on-no-hit convention as scopes_overlap_first above (see that
            # def header), so binding it directly via `as $ov_path` would short-circuit this
            # entire per-other-candidate branch to zero outputs on the no-real-collision case --
            # exactly the pitfall the self_mod_match header warns about, but reached here from the
            # OPPOSITE direction: this call site needs to keep going even on a no-hit, so the
            # hit is converted to `null` first via the same `[...] | first` idiom
            # scopes_overlap_first_preferring_concrete uses internally for its own $concrete_hit.
            (([scopes_overlap_first_preferring_concrete($c_scope_filtered; $other_scope_filtered)] | first)) as $ov_path |
            # shared_record_hits over EACH side separately, then INTERSECTED by path (NEW, goal
            # (b)): computed regardless of whether $ov_path above found a (real-path) hit, so the
            # advisory can still name which declared shared-record path(s) this pair shares even
            # in the admit case, where the filtered comparison just above found nothing.
            # Deliberately NOT shared_record_hits over the UNION of both scopes -- a union would
            # report a hit whenever EITHER side alone declares a shared-record path, even when
            # the other side does not touch it at all (a false advisory with no actual overlap
            # behind it); the intersection-by-path below requires BOTH sides to independently
            # match the same declared entry -- the same AND-shaped semantics the overlap
            # predicate itself uses (a real collision also requires both sides to touch the
            # same path).
            (shared_record_hits($c_scope; $shared)) as $shared_hits_own |
            (shared_record_hits(($other.file_scope // []); $shared)) as $shared_hits_other |
            ([$shared_hits_own[] | select(.path as $p | ($shared_hits_other | map(.path) | index($p)) != null)]) as $shared_hits_pair |
            select(($ov_path != null and $ov_path != "") or (($shared_hits_pair | length) > 0)) |
            {
              other_num: $other_num,
              other_status: ($other.status // ""),
              ov_path: $ov_path,
              scope_kind: $scope_kind,
              in_flight: (($other.status // "") | is_in_flight),
              shared_hits: $shared_hits_pair
            }
          ]
        ) as $overlaps |
        ($overlaps | map(select(.ov_path != null and .ov_path != ""))) as $real_overlaps |
        ($real_overlaps | map(select(.scope_kind == "in_batch" or .in_flight)) | first) as $hit |
        ($real_overlaps | map(select(.scope_kind == "cross_batch" and (.in_flight | not))) | first) as $idle_overlap |
        # shared_record_admission_advisory (NEW, additive, no-bump sibling to idle_overlap_advisory
        # above): fires whenever the pair the $hit/$idle_overlap selection above would have reached
        # (or, in the admit case, ANY comparison-set peer) shares at least one declared
        # shared-record path -- named loudly on every verdict it applies to, admit or defer alike,
        # the same never-silent convention dirty_scope_advisory and idle_overlap_advisory already
        # use. First match wins (same single-hit convention as $hit/$idle_overlap above), over
        # $overlaps (NOT $real_overlaps) so an admit-case shared-record-only pair (filtered out of
        # $real_overlaps entirely) is still visible here.
        ($overlaps | map(select((.shared_hits // []) | length > 0)) | first) as $shared_hit_entry |
        (
          if $shared_hit_entry == null then {} else
            {
              shared_record_admission_advisory: {
                shared_paths: $shared_hit_entry.shared_hits,
                colliding_task_number: $shared_hit_entry.other_num,
                collision_scope: $shared_hit_entry.scope_kind,
                reason: (
                  if ($shared_hit_entry.ov_path != null and $shared_hit_entry.ov_path != "") then
                    ("file_scope overlap with task #" + ($shared_hit_entry.other_num | tostring) +
                     " includes declared shared-record path(s) (" +
                     (($shared_hit_entry.shared_hits | map(.path)) | join(", ")) +
                     "), but a real path also overlaps -- the collision still defers on the real path")
                  else
                    ("file_scope overlap with task #" + ($shared_hit_entry.other_num | tostring) +
                     " is confined to declared shared-record path(s) (" +
                     (($shared_hit_entry.shared_hits | map(.path)) | join(", ")) +
                     "); admitted because the already-live commit-time first-claim lease in " +
                     "git-commit-scoped.sh serializes the actual write")
                  end
                )
              }
            }
          end
        ) as $shared_record_advisory_frag |
        (
          if $idle_overlap == null then {} else
            {
              idle_overlap_advisory: {
                colliding_task_number: $idle_overlap.other_num,
                colliding_task_status: $idle_overlap.other_status,
                overlapping_path: $idle_overlap.ov_path,
                collision_scope: $idle_overlap.scope_kind,
                reason: ("file_scope overlap with IDLE (not in-flight) task #" + ($idle_overlap.other_num | tostring) +
                         " (status \"" + $idle_overlap.other_status + "\", not in this batch) at " + $idle_overlap.ov_path +
                         "; admitted because no execution evidence exists — add a dependencies[] edge if ordering between them matters")
              }
            }
          end
        ) as $idle_advisory_frag |
        if $hit == null then
          # No state.json collision found -- the session-registry input (D3 precedence: reached
          # only here) gets its turn. Every input that defers via the branch above is UNCHANGED by
          # this addition; this new flavor fires strictly where the predicate used to admit.
          session_contention($c_scope; $c; $own_sid; $all; $sess_list) as $sess_hit |
          if $sess_hit == null then
            {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit", self_modifying: $sm_flag} + $idle_advisory_frag + $whole_tree_claim_frag + $dirty_scope_frag + $shared_record_advisory_frag
          else
            {
              "$schema": "orchestrate-batch-admit-v7",
              task_number: $c,
              decision: "defer",
              self_modifying: $sm_flag,
              defer_reason: "session_active",
              session_id: $sess_hit.session_id,
              colliding_task_number: $sess_hit.covered_task_number,
              overlapping_path: $sess_hit.overlapping_path,
              session_liveness_reason: $sess_hit.liveness_reason,
              reason: ("session " + $sess_hit.session_id + " (liveness: " + $sess_hit.liveness_reason +
                       ") covers non-terminal task #" + ($sess_hit.covered_task_number | tostring) +
                       " whose registered file_scope overlaps this candidate at " + $sess_hit.overlapping_path)
            } + $idle_advisory_frag + $whole_tree_claim_frag + $dirty_scope_frag + $shared_record_advisory_frag
          end
        elif ($hit.ov_path == whole_tree_claim_sentinel) then
          # Whole-tree-claim collision (Part A, NEW, v7): the deferral-direction selection logic
          # $hit already applied above (the admitted-set-only in_batch narrowing, the in_flight
          # cross_batch gate) is REUSED VERBATIM -- this branch only inspects WHICH path $hit
          # already matched on, it does not recompute $hit or widen/narrow its deferral
          # direction. A collision whose overlapping path is the reserved sentinel (both $c and
          # the colliding peer declared a whole-tree regeneration phase) is a DIFFERENT hazard
          # class from an ordinary declared real-path collision (see the whole-tree-claim
          # subsection in context/patterns/batch-orchestration-guardrails.md), so it gets its own
          # defer_reason/fields rather than
          # falling through to plain file_scope_collision below, and -- unlike that branch,
          # which never reads $phase_group at all -- the same research/plan phase exemption the
          # self-modification and absent-scope branches already apply: a research or plan
          # dispatch never actually regenerates the deployed tree, so deferring it merely because
          # ITS OWN plan ALSO carries the sentinel (for a LATER implement phase) would be a pure
          # false positive. self_modifying is UNCHANGED by this branch; `whole_tree_claim: true`
          # is already present via $whole_tree_claim_frag below (this hit is reachable only when
          # $c itself carries the sentinel, by the exact-match definition of scopes_overlap_first).
          if ($phase_group == "research" or $phase_group == "plan") then
            {"$schema": "orchestrate-batch-admit-v7", task_number: $c, decision: "admit", self_modifying: $sm_flag} + $idle_advisory_frag + $whole_tree_claim_frag + $dirty_scope_frag + $shared_record_advisory_frag
          else
            {
              "$schema": "orchestrate-batch-admit-v7",
              task_number: $c,
              decision: "defer",
              self_modifying: $sm_flag,
              defer_reason: "whole_tree_claim",
              colliding_task_number: $hit.other_num,
              colliding_task_status: $hit.other_status,
              collision_scope: $hit.scope_kind,
              claim_sentinel: $hit.ov_path,
              reason: ("candidate #" + ($c|tostring) + " and " + (if $hit.scope_kind == "in_batch" then "in-batch" else "cross-batch" end) +
                       " non-terminal task #" + ($hit.other_num | tostring) +
                       " each declare a whole-tree regeneration phase (the reserved " + $hit.ov_path + " sentinel in their own file_scope); deferred this wave/cycle -- this is an ORDERING CONSTRAINT, not an exclusion: candidate #" + ($c|tostring) + " resolves in a later cycle, in sequence, once #" + ($hit.other_num|tostring) + " clears")
            } + $idle_advisory_frag + $whole_tree_claim_frag + $dirty_scope_frag + $shared_record_advisory_frag
          end
        else
          # corroborated_by (D2/v4): always names the state.json signal that produced this verdict;
          # additionally names the session registry when a live, non-self session independently
          # covers the SAME colliding task number -- evidentiary corroboration, not a second
          # detection path (D4 contention-exclusion rules do not gate this check; the question
          # here is only "does independent live evidence exist", not "does this session contend").
          (
            [
              $sess_list[] | select(.live == true and .session_id != $own_sid) |
              select((.task_numbers // []) | index($hit.other_num) != null)
            ] | length > 0
          ) as $session_corroborates |
          (
            ["non_terminal_status"] + (if $session_corroborates then ["session_registry"] else [] end)
          ) as $corroborated_by |
          {
            "$schema": "orchestrate-batch-admit-v7",
            task_number: $c,
            decision: "defer",
            self_modifying: $sm_flag,
            defer_reason: "file_scope_collision",
            colliding_task_number: $hit.other_num,
            colliding_task_status: $hit.other_status,
            overlapping_path: $hit.ov_path,
            collision_scope: $hit.scope_kind,
            corroborated_by: $corroborated_by,
            reason: ("file_scope overlap with non-terminal task #" + ($hit.other_num | tostring) +
                     " (" + (if $hit.scope_kind == "in_batch" then "in this batch" else "not in this batch" end) +
                     ") at " + $hit.ov_path + "; no dependencies[] edge between them")
          } + $idle_advisory_frag + $whole_tree_claim_frag + $dirty_scope_frag + $shared_record_advisory_frag
        end
      end
    end
      ) as $v |
      $acc | .results[($c|tostring)] = $v
    )
  ) as $folded |

  $cands[] as $orig |
  ($folded.results[($orig|tostring)])
  ' 2>&1); then
  jq_exit=0
else
  jq_exit=$?
fi

if [ "$jq_exit" -ne 0 ]; then
  echo "ERROR: orchestrate-batch-admit.sh: failed to evaluate admission against $STATE_FILE (jq exit $jq_exit)." >&2
  exit 2
fi

printf '%s\n' "$verdicts"
exit 0
