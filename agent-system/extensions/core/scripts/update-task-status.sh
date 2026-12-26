#!/usr/bin/env bash
# update-task-status.sh - Centralized task status update script
#
# Updates task status atomically across:
#   1. state.json (status field, timestamps, session_id)
#   2. TODO.md (regenerated from state.json via generate-todo.sh)
#   3. Plan file (optional, via update-plan-status.sh)
#
# Usage:
#   .claude/scripts/update-task-status.sh <operation> <task_number> <target_status> <session_id> [--dry-run] [--allow-pr-ready] [--phase-check=warn|refuse] [--file-scope-add=<json-array>] [--file-scope-remove=<json-array> --file-scope-remove-reason=<string>] [--research-questions=<json-array>] [--hold-reason=<string>] [--depends-on-add=<json-array>] [--route-verdict=<json-object>] [--dispatch-seq=<int>] [--external-prereq-set=<json-array>] [--external-prereq-clear] [--state-file=<path>]
#
# Arguments:
#   operation     - "preflight" or "postflight"
#   task_number   - Task number (integer)
#   target_status - "research", "plan", "implement", "pr_ready", "needs_research", "partial",
#                    "blocked", "hold", "unhold", or "edge_only" (pr_ready is reserved for
#                    task_type == "pr" unless --allow-pr-ready is passed; needs_research/partial/
#                    blocked are postflight-only task-level termini -- see map_status() below for
#                    the preflight rejection; hold/unhold are PREFLIGHT-only -- see map_status()'s
#                    own comment for why a hold is the deliberate exception to that pattern;
#                    edge_only is PREFLIGHT-only and requires --depends-on-add,
#                    --external-prereq-set, or --external-prereq-clear -- see the
#                    `--depends-on-add` flag's own header-comment section above for the full
#                    `not_started` admission-gap rationale)
#   session_id    - Session identifier string
#
# Exit codes:
#   0 - Success or no-op (already at target status)
#   1 - Validation error (bad arguments)
#   2 - state.json update failed
#   3 - plan file update failed after state.json was written, on implement postflight only
#       (retry after fixing the plan file; the state.json write is idempotent and will no-op
#       on retry, so the plan/phase updates re-fire and the retry is genuinely effective).
#       Not reached by a task whose route verdict is implement_direct and which has neither a
#       recorded plan artifact nor a plan file: there is nothing to stamp, so the stamp is skipped.
#   4 - Phase-accounting backstop refused the transition (the task's plan file shows incomplete
#       phases); no state.json write and no plan-file status stamp occurred. Only reachable when
#       --phase-check=refuse is explicitly passed on a postflight implement call.
#   5 - Environment error: the shared library scripts/lib/phase-heading-patterns.sh could not be
#       found at any candidate path. Distinct from every other exit code so a missing dependency
#       is never mistaken for a phase-accounting refusal or a validation error.
#   6 - Postflight completion-deploy gate refused the transition: the task's own
#       .return-meta.json modified_files overlap agent-system/extensions/** AND the deploy is
#       provably behind (see the "PHASE 0.5" block below). No state.json write and no plan-file
#       status stamp occurred. This is an ORDERING constraint, not an exclusion -- the task stays
#       at its current status and the next postflight retry (after a deploy runs) converges
#       normally. Unlike --phase-check=refuse (exit 4), this backstop is UNCONDITIONAL --
#       always active on postflight/implement, no opt-in flag. It is CHECK-ONLY: it never invokes
#       the deploy/regeneration script or the deploy-verification script itself. See
#       context/patterns/batch-orchestration-guardrails.md's
#       "### The Postflight Completion-Deploy Gate" subsection for the full contract.
#   7 - Postflight landing gate refused the transition: scripts/task-landing-verify.sh found
#       that the task's work is not verifiably on the integration branch, or that work remains
#       in the working tree that no commit carries (see the "PHASE 0.6" block below, and that
#       script's own header for the predicate). No state.json write and no plan-file status
#       stamp occurred. Like exit 6 this gate is UNCONDITIONAL on postflight/implement; unlike
#       exit 6 it is not an ordering constraint that a later deploy clears -- the predicate's
#       own refusal line names the path or commit and the remedy, and the retry converges once
#       that is fixed.
#   8 - Lead-call gate refused the transition: `postflight <N> implement` is the finalizing,
#       lead-owned write that completes an implement-phase task, and this invocation carried
#       neither the cooperative `UPDATE_TASK_STATUS_LEAD_CALL=1` signal every legitimate
#       lead-side issuer exports nor the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`
#       escape hatch (see the "PHASE 0.4" block below). No state.json write and no plan-file
#       status stamp occurred, and a non-blocking `STATE_SYNC_DIVERGENCE` system-defect row is
#       recorded on specs/events.jsonl. A dispatched implementer that needs to widen file_scope
#       mid-dispatch uses `preflight <N> implement <session_id> --file-scope-add=[...]` instead
#       (see that flag's own header-comment section above) -- never this write, and never the
#       operator override.
#
# Environment variable: UPDATE_TASK_STATUS_LEAD_CALL=1
#   Internal, lead-side-only cooperative signal. Set as a prefix assignment (never a bare
#   `export`) on the single invocation it scopes, by every legitimate lead-side issuer of
#   `postflight <N> implement`: skill-base.sh's skill_postflight_update(),
#   command-gate-out.sh's two invocations, reconcile-task-status.sh's seven invocations, and
#   orchestrator-postflight.sh's Stage 7 invocation. Consulted only by the PHASE 0.4 gate below;
#   has no effect on any other operation/target_status pair. An agent authoring a NEW lead-side
#   call site must add this prefix assignment there too, or that site's postflight:implement
#   calls will be refused by PHASE 0.4.
#
# Environment variable: UPDATE_TASK_STATUS_ALLOW_DIRECT=1
#   OPERATOR-ONLY escape hatch for PHASE 0.4's lead-call gate, for a genuinely deliberate manual
#   invocation (e.g. a human operator fixing a stuck task from a terminal). Follows the
#   `GUARD_ALLOW_HISTORY_REWRITE=1` precedent in rules/git-workflow.md: named loudly in this
#   header, never silent, and an agent MUST NOT set it -- the sanctioned in-flight remedy for a
#   dispatched implementer is the `preflight <N> implement --file-scope-add` call above, never
#   this override.
#
# Optional flag: --phase-check=warn|refuse
#   Absent by default. When absent, this script behaves exactly as it did before the flag
#   existed. When present, and only when operation==postflight and target_status==implement,
#   the script independently counts the task plan file's own `### Phase N: ... [STATUS]`
#   headings (never a caller-supplied count) and acts on conclusive on-disk evidence of
#   incompleteness: `warn` logs loudly and proceeds, `refuse` exits 4 without writing anything.
#   Passing the flag with any other operation/target_status pair is silently ignored.
#
# Optional flag: --file-scope-add=<json-array>
#   Absent by default (byte-for-byte no-op). Additive-only union-merge of the given JSON array of
#   repo-relative path strings onto the target task's existing `file_scope` in specs/state.json --
#   never a replacement, never subtractive. Implements the "Unknown-Footprint Convention" from
#   docs/reference/standards/multi-task-creation-standard.md's Component 4a: research may discover
#   concrete files not covered by the task's creation-time file_scope, and proposes them via
#   `proposed_file_scope` in .return-meta.json (see context/formats/return-metadata-file.md); this
#   flag is the consumer that merges the proposal in.
#   VALUE must parse as a JSON array of strings (`jq -e 'type == "array" and (all(.[]; type ==
#   "string"))'`) -- a malformed value is a hard validation error (exit 1) with a named message,
#   never a silent no-op, so a typo cannot quietly drop coverage.
#   RESTRICTED to (operation==postflight && target_status in {research, plan, implement}) or
#   (operation==preflight && target_status==implement). The plan branch is the plan-postflight
#   consumer point: context/formats/plan-format.md's "Files to modify" per-phase field is
#   harvested via scripts/plan-file-scope-harvest.sh and forwarded here from every plan-postflight
#   call site (orchestrator-postflight.sh, reconcile-task-status.sh's two call sites, and
#   skill-reviser/SKILL.md, so /revise and reconciliation self-heal both re-harvest too). The
#   implement-postflight branch is the implement-postflight consumer point: skill-base.sh's
#   skill_postflight_update() reads `proposed_file_scope` off the task's `.return-meta.json` and
#   forwards it here -- but on this path the field was deposited not by the implementing agent,
#   but by scripts/git-commit-phase.sh itself, mid-dispatch, at the moment its own Containment
#   Self-Check dropped a `files_touched` path for not being in the declared `file_scope`; see
#   context/formats/return-metadata-file.md's `proposed_file_scope` field specification for the
#   full per-operation producer table. The FOURTH consumer point is preflight:implement: a
#   NO-STATUS-TRANSITION, additive-only mid-dispatch widening call an implementing agent may issue
#   directly while its own task stays in flight, so a scope gap discovered mid-implementation can
#   be closed without completing the task. On a task already at `implementing` this pair resolves
#   to the script's existing state_is_noop branch below, which performs ONLY the file_scope
#   union-merge: it carries none of the real transition's status, `last_updated`/`session_id`,
#   plan-file, or PHASE 0.5/0.6 gate side effects. If this pair is called against a task NOT
#   already at `implementing`, it still performs the real `planned -> implementing` transition in
#   the same write (Decision: allowed unrestricted rather than restricted to a status no-op, so
#   the genuinely useful atomic case -- set file_scope in the same write as a real transition --
#   stays available); such a call additionally emits the non-no-op NOTICE below so the status
#   change this call also performed is never silent. Any other operation/target_status combination
#   is a validation error naming all four permitted combinations.
#   The merge rides along inside update_state_json()'s existing single state-write.sh invocation
#   (`.file_scope = ((.file_scope // []) + $add | unique)`, scoped to the matching
#   active_projects[] entry) -- never a second write. An empty array, or an array whose members
#   are all already present, leaves file_scope byte-for-byte unchanged. Semantics are identical
#   across all four combinations: additive union, never a replacement, never subtractive.
#   A merge that actually widens file_scope is announced via emit_file_scope_notice(): a single
#   `[file-scope]` line on stderr naming the task number, the count of genuinely NEW paths (the
#   post-merge delta against the task's prior file_scope, never the raw forwarded array -- most
#   forwarded paths are usually already present after `unique`), and those paths. A forward whose
#   paths are all already present prints nothing. The notice is purely observational: no stdout
#   output, no exit-code effect, and it never fires unless the preceding state-write.sh call for
#   that site has already returned success.
#   A SEPARATE notice fires when preflight:implement with a non-empty --file-scope-add does NOT
#   resolve to a status no-op (i.e. the task was not already `implementing`): one stderr line
#   naming the task number, the status it transitioned from, and the status it transitioned to,
#   so a widening call that also moved status is never silent either. Like
#   emit_file_scope_notice(), this is purely observational: no stdout output and no exit-code
#   effect.
#
# Optional flag pair: --file-scope-remove=<json-array> / --file-scope-remove-reason=<string>
#   Absent by default (byte-for-byte no-op). The reviewed, recorded counterpart to
#   --file-scope-add: a genuine set-subtraction on the target task's `file_scope` in
#   specs/state.json, never an unreviewed drop. Unlike --file-scope-add, this pair is NEVER a
#   silent operation -- every removal is paired with a mandatory, non-empty
#   --file-scope-remove-reason and is permanently recorded in an append-only
#   `file_scope_removed` audit array on the same entry (one object per genuinely-removed path:
#   `{path, reason, session_id, dispatch_seq, removed_at}`, `dispatch_seq` null when this
#   invocation carried none), mirroring `audit_override`'s "never a silent bypass" posture. This
#   exists because the additive-only union-merge --file-scope-add performs guarantees no false
#   negatives but also means a wrong `file_scope` entry (e.g. a module directory guessed before
#   research) is honoured forever by admission collision, commit containment, and staging
#   derivation -- the only sanctioned correction is a reviewed, attributable removal, never a
#   bare subtraction.
#   VALUE must parse as a JSON array of strings, validated the same way --file-scope-add is (a
#   malformed value is a hard validation error, exit 1, never a silent no-op).
#   RESTRICTED to the identical four (operation, target_status) combinations as --file-scope-add
#   -- (operation==postflight && target_status in {research, plan, implement}) or
#   (operation==preflight && target_status==implement). Any other combination is a validation
#   error naming the restriction.
#   --file-scope-remove-reason is MANDATORY (non-empty) whenever --file-scope-remove is
#   non-empty -- an absent or empty reason is a hard validation error, mirroring
#   `preflight:hold`'s own `--hold-reason` requirement; this is the "a removal without that
#   record is refused" guarantee. --file-scope-remove-reason given without a non-empty
#   --file-scope-remove is itself a validation error (never a silent, unused flag).
#   --file-scope-remove is REFUSED when combined with --file-scope-add on the same invocation --
#   the two express opposite intents and a combined call would be ambiguous about ordering.
#   The subtraction rides along inside update_state_json()'s existing single state-write.sh
#   invocation (`.file_scope |= ((. // []) - $remove)`, scoped to the matching active_projects[]
#   entry) -- never a second write, exactly like --file-scope-add. Only the paths genuinely
#   PRESENT in the task's current file_scope (the intersection of the requested array and the
#   current array) are ever appended to `file_scope_removed` or counted in the removal notice --
#   a request naming an already-absent path is a byte-for-byte no-op on both fields, which is
#   what makes a repeated identical call idempotent. `.file_scope` itself is NEVER pruned or
#   overwritten beyond the requested subtraction, and `file_scope_removed` is NEVER pruned or
#   overwritten at all -- append-only, like `artifacts`.
#   A genuine removal is announced via emit_file_scope_removal_notice(): a single
#   `[file-scope-removed]` line on stderr naming the task number, the count of genuinely removed
#   paths, and those paths. Same no-stdout, no-exit-code-effect contract as
#   emit_file_scope_notice() above.
#
# Optional flag: --research-questions=<json-array>
#   Absent by default (byte-for-byte no-op). Structurally a sibling of --file-scope-add above,
#   with ONE deliberate difference: OVERWRITE-ON-WRITE, not additive union-merge. A planner that
#   returns `needs_research` a second time (e.g. after a research round that still left a gap)
#   fully replaces the task's `research_questions` field in specs/state.json rather than
#   accumulating stale questions from a prior round -- see context/formats/return-metadata-file.md's
#   `### research_questions (optional)` field spec for the producer/consumer narrative.
#   VALUE must parse as a JSON array of strings, validated the same way --file-scope-add is (a
#   malformed value is a hard validation error, exit 1, never a silent no-op).
#   RESTRICTED to operation==postflight && target_status==needs_research. Any other combination
#   is a validation error naming the restriction.
#   The write rides along inside update_state_json()'s existing single state-write.sh invocation,
#   scoped to the matching active_projects[] entry -- never a second write.
#
# Optional flag: --hold-reason=<string>
#   Required (non-empty) when operation==preflight && target_status==hold -- a malformed (empty)
#   value, or an absent flag when setting a hold, is a hard validation error (exit 1), never a
#   silent no-op, matching --file-scope-add/--research-questions's own shape. RESTRICTED to
#   operation==preflight && target_status==hold; passing it with any other combination is a
#   validation error naming the restriction (it is meaningless on `unhold`, which CLEARS
#   hold_reason rather than setting it).
#   Writing a hold sets THREE fields in the same state-write.sh invocation this flag rides along
#   in: hold_reason (this flag's value), held_at (today's date, YYYY-MM-DD, derived from the same
#   timestamp this call already computes for last_updated -- no second `date` call), and
#   prior_status (the task's status immediately before this write -- or, if the task is ALREADY
#   held and this is a reason update, the EXISTING prior_status is preserved rather than
#   overwritten with "hold" itself, which would otherwise break the eventual unhold). See
#   map_status()'s own preflight:hold arm and the unhold preamble immediately below it for the
#   reversal half of this field triple.
#
# Optional flag: --depends-on-add=<json-array>
#   Absent by default (byte-for-byte no-op). Adds a serializing `dependencies[]` edge between two
#   ALREADY-EXISTING tasks -- the edge-backfill primitive context/patterns/batch-orchestration-
#   guardrails.md's dominance rule (rule 1) and context/patterns/multi-task-operations.md's §13
#   both name as the default move on an unordered territory overlap. A TRUE EXACT SIBLING of
#   --file-scope-add / --research-questions / --hold-reason above: same JSON-array eager
#   validation shape, same byte-for-byte-no-op-when-absent-or-empty convention, same single
#   state-write.sh invocation this flag rides along inside (never a second write).
#
#   DIRECTION RULE (stated here as a rule, never left to the caller): the positional
#   `task_number` is always the task that GAINS the dependency (the dependent); the JSON array
#   lists the task numbers it now depends on (its predecessors) -- mirroring `dependencies[]`'s
#   own field semantics in specs/state.json exactly. Direction is NEVER inferred from task
#   numbering: an older, lower-numbered task routinely depends on a newer one (this repository's
#   own live graph falsifies "higher number depends on lower" -- see
#   context/patterns/multi-task-operations.md's direction-rule note for the general statement of
#   this mechanism).
#
#   VALUE must parse as a JSON array of NUMBERS (task numbers), not strings (`jq -e 'type ==
#   "array" and (all(.[]; type == "number"))'`) -- a malformed value is a hard validation error
#   (exit 1), never a silent no-op. Every listed predecessor MUST already exist in
#   active_projects (refused by number if not); the dependent's own number MUST NOT appear in the
#   list (self-edge refusal); a predecessor already present in `dependencies[]` is NOT an error --
#   the union-merge write below makes a repeated call idempotent by construction.
#
#   STATUS-NO-OP RESTRICTION: this flag is valid ONLY on a call whose operation:target_status
#   pair resolves to the task's own CURRENT status -- i.e. it only ever rides the existing
#   no-op-replay branch inside update_state_json() below, and NEVER also performs a real status
#   transition in the same call. A violating call is a hard validation error naming the required
#   condition, never a silent fallback to performing the transition anyway. WHY: an edge add
#   between two already-existing tasks is phase-independent (it has nothing to do with either
#   task's own lifecycle phase), so there is no natural operation:target_status pair that means
#   "just add this edge" -- replaying the task's own current status is the existing vehicle for
#   "touch this task's state.json entry without moving its lifecycle phase," and this flag reuses
#   it rather than inventing a second one.
#
#   MANDATORY WRITE-TIME CYCLE REFUSAL: before any write (and before a --dry-run preview returns),
#   this script builds a scratch copy of state.json with the candidate edge already applied and
#   runs validate-state.sh --deep against it, reusing that script's EXISTING Kahn-algorithm cycle
#   detector (Check D3) rather than transcribing a second one. See the dedicated block below
#   (search "write-time cycle refusal") for the full mechanics and the fail-closed guard. This is
#   a REUSE requirement, not a new algorithm: cycle detection already exists and is already
#   blocking under `validate-state.sh --deep`, but only as a separate validator reachable by
#   explicit invocation or at the next dispatch (skill-base.sh, orchestrate-batch-admit.sh,
#   orchestrate-predispatch-review.sh, the deploy-verification entry point, commands/task.md) --
#   so whether a hand-written edge was ever cycle-checked depended entirely on whether the writer
#   remembered to run it. For a primitive whose entire job is adding edges, the check belongs at
#   the point of write. (This script's name for the deploy-verification entry point is
#   deliberately not spelled out literally here -- a mechanical grep for it is part of
#   scripts/tests/test-postflight-deploy-gate.sh's own check-only contract coverage for this
#   file, same as the PHASE 0.5 block's existing comment below.)
#
#   DRAIN CONFIRMATION (caller's responsibility, not auto-invoked here): after adding an edge (or
#   several), confirm the resulting batch still drains with
#   `orchestrate-cycle-plan.sh --dry-run --state-file <F> <task_number>...`. This script does not
#   invoke that check itself because only the caller knows the full intended batch, which is
#   usually larger than the one pair just linked -- auto-invoking it here would see only a
#   two-task slice and could not speak to the batch the caller actually intends to run.
#
#   THE `not_started` GAP, AND ITS FIX -- `preflight:edge_only`: the STATUS-NO-OP RESTRICTION
#   above requires an operation:target_status pair that resolves to the task's own CURRENT
#   status, but map_status()'s case arms never resolve to `not_started` -- it is the
#   pre-lifecycle state, so no real transition produces it. That made `--depends-on-add`
#   structurally unreachable for a `not_started` task, which is the single most common status a
#   task carries when an edge needs to be backfilled onto it after the fact. `target_status`
#   value `edge_only`, paired as `preflight:edge_only`, closes this gap: it is a NO-OP-ONLY
#   pair whose resolved STATE_STATUS is the literal `not_started` -- never a settable lifecycle
#   target, never reachable via `postflight` (see the existing hold/unhold preflight-only guard,
#   which this pair joins), and HARD-REFUSED outright unless the SAME call also carries
#   `--depends-on-add` (mirroring the `preflight:hold` requires `--hold-reason` precedent). It
#   changes none of the six guarantees documented above: it rides the identical no-op-replay
#   branch, the identical mandatory write-time cycle refusal, and the identical value/self-edge/
#   missing-predecessor guards every other `--depends-on-add` call already goes through.
#
#   DEPENDENCY_RATIONALE RECORDING: this flag ALSO sets `dependency_rationale[pred] = {"kind":
#   "serialization"}` for every predecessor it adds, inside the SAME state-write.sh invocation
#   (never a second write) -- a CONSTANT, not a caller-supplied argument, because this flag IS
#   the serializing-edge primitive by its own documented contract above and carries no path by
#   which a caller could name a consumed artifact to justify a `semantic` label. An existing
#   `dependency_rationale` entry for a given predecessor is preserved rather than overwritten
#   (idempotent, mirroring the `dependencies[]` union-merge). A semantic edge is never filed
#   through this flag -- it is filed at task creation or by a plan/revise path that records what
#   is consumed. See context/patterns/dependency-edge-rationale.md for the full semantic/
#   serialization vocabulary; not restated here.
#
# Optional flag: --route-verdict=<json-object>
#   Absent by default (byte-for-byte no-op). Structurally a sibling of --research-questions
#   above, carrying the `next` object a research or plan round proposed on its own
#   `.return-meta.json` -- see context/formats/return-metadata-file.md's `### next (optional)`
#   section and context/contracts/route-verdict.md for the full vocabulary. VALUE must parse as
#   an object `{verdict, rationale, evidence[], condition?}`; a malformed value, an unrecognized
#   verdict, a verdict drawn from the wrong set for the resolved phase (see PHASE DERIVATION
#   below), or a `hold_until` verdict with a missing/malformed `condition` is each a hard
#   validation error (exit 1), never a silent no-op -- every membership/shape test is sourced
#   from scripts/lib/route-verdict-vocabulary.sh, never hardcoded here.
#
#   RESTRICTED to operation==postflight. Any other operation is a validation error naming the
#   restriction.
#
#   PHASE DERIVATION (what "the set matching the target phase" means operationally):
#   target_status=="research" resolves to the research-round set; target_status in
#   {"plan", "needs_research"} resolves to the plan-round set ("needs_research" is always a
#   plan-round outcome -- see map_status()'s own comment on that arm); any other target_status
#   combined with --route-verdict is a validation error naming the restriction.
#
#   REQUIRES --dispatch-seq=<int> ON THE SAME CALL (see that flag below) -- a
#   route_verdict_history entry with no dispatch_seq would violate its own schema
#   (state-schema.json's definitions.projectEntry.route_verdict_history item shape), so
#   --route-verdict without --dispatch-seq is a hard validation error, never a silent omission.
#
#   THE WRITE (inside update_state_json()'s existing single state-write.sh invocation, never a
#   second write): `route_verdict` is OVERWRITTEN (current-verdict semantics, exactly as
#   `research_questions` is overwritten); `route_verdict_history` is APPENDED TO and then
#   trimmed to the last 10 entries -- see context/contracts/route-verdict.md's Verdict-History
#   Bound section. The appended entry is `{verdict, phase, dispatch_seq, timestamp, disposition}`
#   where `verdict`/`phase` are derived from this call's own VALUE/PHASE DERIVATION above,
#   `dispatch_seq` is this flag's own value, `timestamp` is the same `$ts` this call already
#   computes for `last_updated`, and `disposition` is the CONSTANT `"accepted"` -- nothing in
#   this task's scope evaluates or refuses a verdict post-shape-validation (a `"refused"`
#   disposition is a later series task's scope; see context/contracts/route-verdict.md's
#   Non-Goals), so this writer can never produce one.
#
# Optional flag: --dispatch-seq=<int>
#   Absent by default. REQUIRED whenever --route-verdict is also given on the same call (see
#   above); a non-integer value is a hard validation error (exit 1). Carries the orchestrator-
#   minted per-dispatch identity (the same value context/patterns/dispatch-report-not-
#   termination.md and docs/architecture/handoff-schema.md's `dispatch_seq` field document) into
#   the `route_verdict_history` entry this call appends. Has no effect and is a validation error
#   if given without --route-verdict -- it exists solely as that flag's companion, not as a
#   general-purpose dispatch-identity carrier for this script.
#
# Optional flag: --external-prereq-set=<json-array>
#   Absent by default (byte-for-byte no-op). Wholesale OVERWRITE of the advisory
#   `external_prerequisites` field documented in context/schemas/state-schema.json: an array of
#   `{repo, anchor, note}` objects naming a prerequisite this record is waiting on that lives in
#   ANOTHER repository's own specs/state.json. This field is PURELY ADVISORY -- it is read by no
#   admission, defer-gate, or cycle-charge path, and a record carrying it admits and dispatches
#   identically to one without it (see that field's own schema description for the full
#   non-gating statement, and rules/state-management.md for the rule text). No consumer reads the
#   other repository: setting this field never triggers a read of, or write to, anything outside
#   this repository's own specs/state.json.
#
#   VALUE must parse as a non-empty JSON array of objects, each with non-empty string `repo`,
#   `anchor`, and `note` keys and no other keys -- a malformed value (wrong type, missing/empty
#   key, extra key, or an empty array) is a hard validation error (exit 1), never a silent no-op.
#   An empty array is refused rather than accepted as "clear": the error message names
#   --external-prereq-clear as the dedicated clearing vehicle, so "set to []" and "clear" are
#   never two spellings of the same write.
#
#   STATUS-NO-OP RESTRICTION: a TRUE SIBLING of --depends-on-add's own restriction above (not
#   --file-scope-add's unrestricted one) -- this flag is valid ONLY on a call whose
#   operation:target_status pair resolves to the task's own CURRENT status. WHY: exactly like
#   --depends-on-add, declaring (or clearing) an external prerequisite has nothing to do with the
#   task's own lifecycle phase, so there is no natural operation:target_status pair that means
#   "just touch this field" -- replaying the task's own current status is the existing vehicle,
#   and a `not_started` task uses the same `preflight edge_only` no-op-only vehicle
#   --depends-on-add's own header-comment section documents (see --depends-on-add's own
#   STATUS-NO-OP RESTRICTION paragraph above). A violating call is a hard validation error naming
#   the required condition, never a silent fallback to performing the transition anyway.
#
#   REFUSED ALONGSIDE any other field-setting flag on the same call (--file-scope-add,
#   --research-questions, --route-verdict, --hold-reason, --blocked-cause-kind/
#   --blocked-cause-detail, or --depends-on-add): the no-op write branch below is an if/elif
#   chain, so a combined call would silently drop one of the writes rather than performing both.
#
# Optional flag: --external-prereq-clear
#   Absent (false) by default. DELETES the `external_prerequisites` key entirely -- never writes
#   a literal `null` or `[]` in its place, so a cleared entry is indistinguishable from one that
#   never carried the field. Clearing an already-absent field succeeds (byte-for-byte no-op on
#   that key, matching this field's own documented default). Given together with
#   --external-prereq-set on the same call is a hard validation error (exit 1) -- set and clear
#   are mutually exclusive, never resolved by picking one. Subject to the SAME status-no-op
#   restriction and the SAME other-field-setting-flag refusal as --external-prereq-set above.
#
# Optional flag: --state-file=<path>
#   Absent by default (byte-for-byte no-op): $STATE_FILE keeps its hardcoded default
#   ($PROJECT_ROOT/specs/state.json). When given, overrides the GLOBAL $STATE_FILE this whole
#   script reads from for every lookup, precondition, and write -- not just the write call this
#   flag was added for -- so a status read and the write it informs can never target two
#   different files. A relative value resolves against $PROJECT_ROOT, matching
#   orchestrate-cycle-plan.sh's own `--state-file` resolution.
#
#   Threaded onto every state-write.sh call this script makes, which refuses --regen-todo
#   combined with a non-default --state-file (generate-todo.sh always regenerates
#   specs/TODO.md from the default live state.json, which would not reflect a write to a
#   different target). This script therefore drops --regen-todo on its own state-write.sh calls
#   whenever --state-file names a non-default target, rather than letting that refusal
#   bubble up as a call failure -- TODO.md regeneration for a non-default target is simply
#   skipped, not attempted and swallowed.
#
#   Exists so the caller that already carries its own non-default --state-file (orchestrate-
#   cycle-plan.sh under test, or any other script exercising an isolated state.json fixture) can
#   route a write THROUGH this script -- the single mutex-guarded specs/state.json writer every
#   other writer in this codebase shares -- without that write silently landing in the live
#   specs/state.json instead of the fixture it was actually pointed at.
#
# Phase-heading grammar: sourced from scripts/lib/phase-heading-patterns.sh, the single anchor
# for the canonical `### Phase N: {name} [STATUS]` shape, the closed status-marker enum, and
# non-conforming-heading detection -- see context/formats/plan-format.md's "Canonical
# phase-heading shape" subsection. This script never re-derives the grammar inline.

set -euo pipefail

# Captured FIRST, before any argument parsing below reshapes or strips anything: the literal
# invocation text a `task_status_write` grant is bound to (PHASE 0.4/0.6 below), using this
# script's own conventional basename rather than $0 verbatim so the text is stable across the
# deployed (.claude/scripts/) and source-store (agent-system/extensions/core/scripts/) locations
# -- the same "basename, not path" convention `/please task-status <exact invocation>` mint text
# is written against. Never re-derived later from any parsed/normalized variable: the whole point
# of an argv-exact grant is that it binds to what was actually typed, not to this script's own
# post-parse interpretation of it.
UTS_ORIGINAL_ARGV_TEXT="$(basename "${BASH_SOURCE[0]}") $*"

# --- Configuration ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"
# Degrade-safe guarded source (context/patterns/regeneration-is-manual-only.md's "Redeploy-Remedy
# Emission Sites" subsection, Decision 1(c)): a missing lib falls back to a no-op fragment rather
# than a source-time failure.
_RR_LIB="${SCRIPT_DIR}/lib/redeploy-remedy-lib.sh"
# shellcheck source=lib/redeploy-remedy-lib.sh
[ -f "$_RR_LIB" ] && . "$_RR_LIB"
declare -F redeploy_remedy_fragment >/dev/null 2>&1 || redeploy_remedy_fragment() { printf '%s' ""; }
PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
STATE_FILE="$PROJECT_ROOT/specs/state.json"

# --- Shared phase-heading pattern library ---
# Deploy-tree-first / source-store-fallback candidate list, matching check-task-references.sh's
# resolution of task-reference-patterns.sh. Never falls through to an inline pattern: a missing
# library is a loud environment error (exit 5), not a silent degradation.
PHASE_LIB_CANDIDATES=(
  "$PROJECT_ROOT/.claude/scripts/lib/phase-heading-patterns.sh"
  "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/phase-heading-patterns.sh"
)
PHASE_LIB=""
for _candidate in "${PHASE_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    PHASE_LIB="$_candidate"
    break
  fi
done
if [[ -z "$PHASE_LIB" ]]; then
  echo "Error: shared library phase-heading-patterns.sh not found at any of:" >&2
  for _candidate in "${PHASE_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 5
fi
# shellcheck disable=SC1090
. "$PHASE_LIB"

# --- Shared status-vocabulary library ---
# Single sourced anchor for the closed 13-value task-status enum -- see
# context/schemas/state-schema.json's definitions.taskStatus and
# scripts/lib/status-vocabulary.sh's own header. Same deploy-tree-first / source-store-fallback
# resolution as the phase-heading library above; a missing library is a loud environment error
# (exit 5, matching the phase-heading library's own exit code for the same failure class), never
# a silent degradation.
VOCAB_LIB_CANDIDATES=(
  "$PROJECT_ROOT/.claude/scripts/lib/status-vocabulary.sh"
  "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/status-vocabulary.sh"
)
VOCAB_LIB=""
for _candidate in "${VOCAB_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    VOCAB_LIB="$_candidate"
    break
  fi
done
if [[ -z "$VOCAB_LIB" ]]; then
  echo "Error: shared library status-vocabulary.sh not found at any of:" >&2
  for _candidate in "${VOCAB_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 5
fi
# shellcheck disable=SC1090
. "$VOCAB_LIB"

# --- Shared route-verdict vocabulary library (deploy-tree-first / source-store-fallback) ---
# "route verdict" is the fourth, distinct sense of "verdict" -- see route-verdict-vocabulary.sh's
# own header. --route-verdict's eager validation below sources this rather than hardcoding
# either closed set.
ROUTE_VERDICT_LIB_CANDIDATES=(
  "$PROJECT_ROOT/.claude/scripts/lib/route-verdict-vocabulary.sh"
  "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh"
)
ROUTE_VERDICT_LIB=""
for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    ROUTE_VERDICT_LIB="$_candidate"
    break
  fi
done
if [[ -z "$ROUTE_VERDICT_LIB" ]]; then
  echo "Error: shared library route-verdict-vocabulary.sh not found at any of:" >&2
  for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 5
fi
# shellcheck disable=SC1090
. "$ROUTE_VERDICT_LIB"

# --- Push-grant library (optional, defensive) -------------------------------------------------
# Sourced DEFENSIVELY (never a loud environment error on absence, unlike the libraries above):
# this makes pg_grant_consume_argv_once available to PHASE 0.4 and PHASE 0.6 below, as the
# task_status_write grant class's one non-mint consumer. pg_grant_consume_argv_once is the
# process-scoped consume-once/check-many wrapper (see push-grant-lib.sh's own header): one
# minted grant now clears BOTH gates in a single invocation, memoized after the first real
# consume so the grant store is spent exactly once rather than twice. A repository with no
# `git` extension loaded has no mint path at all; a repository on an older deploy that has not
# yet regenerated this library simply has no grant primitives available -- both degrade to "no
# grant", the exact behaviour this script already has today for every caller that carries no
# grant, never a source-time failure. Same deploy-tree-first / source-store-fallback candidate
# order as every shared library above. Declares no function stub on miss: every call site below
# guards with `declare -F pg_grant_consume_argv_once >/dev/null 2>&1` before calling it.
PUSH_GRANT_LIB_CANDIDATES=(
  "$PROJECT_ROOT/.claude/scripts/lib/push-grant-lib.sh"
  "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/push-grant-lib.sh"
)
for _candidate in "${PUSH_GRANT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    # shellcheck disable=SC1090
    . "$_candidate" 2>/dev/null || true
    break
  fi
done

# --- specs/state.json read-modify-write + TODO.md regen below ---
# Routed through state-write.sh, the single mutex-guarded specs/state.json writer every other
# writer in this codebase shares (see scripts/state-write.sh's own header for the full
# acquire -> mktemp -> jq transform -> jq empty validate -> mv -> optional in-mutex TODO.md
# regen -> release sequence). This supersedes this script's own former acquire_state_mutex /
# release_state_mutex pair, which failed OPEN on a specs/.scope-lock acquire timeout (proceeding
# with the write despite being unable to serialize it) -- state-write.sh is fail-CLOSED instead
# (an ABORT on acquire timeout), the accepted trade-off for this codebase-wide conversion. The mutex is
# still NOT reentrant: state-write.sh itself honors SCOPE_MUTEX_HELD=1 as guest mode exactly as
# acquire_state_mutex did, so this script invoked as a Stage 7 child of
# orchestrator-postflight.sh (which acquires the same mutex before calling this script) still
# runs as a guest with no nested acquire.
#
# No staging-file cleanup trap is needed here any more: state-write.sh owns its own private
# mktemp path and EXIT trap internally, scoped to its own process.

# --- Parse arguments ---
DRY_RUN=false
ALLOW_PR_READY=false
PHASE_CHECK=""
FILE_SCOPE_ADD=""
FILE_SCOPE_REMOVE=""
FILE_SCOPE_REMOVE_REASON=""
RESEARCH_QUESTIONS=""
HOLD_REASON=""
DEPENDS_ON_ADD=""
ROUTE_VERDICT=""
DISPATCH_SEQ=""
ALLOW_PLANLESS_DIRECT=false
BLOCKED_CAUSE_KIND=""
BLOCKED_CAUSE_DETAIL=""
EXTERNAL_PREREQ_SET=""
EXTERNAL_PREREQ_CLEAR=false
STATE_FILE_ARG=""
POSITIONAL_ARGS=()

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --allow-pr-ready) ALLOW_PR_READY=true ;;
    --phase-check=*) PHASE_CHECK="${arg#--phase-check=}" ;;
    --file-scope-add=*) FILE_SCOPE_ADD="${arg#--file-scope-add=}" ;;
    --file-scope-remove=*) FILE_SCOPE_REMOVE="${arg#--file-scope-remove=}" ;;
    --file-scope-remove-reason=*) FILE_SCOPE_REMOVE_REASON="${arg#--file-scope-remove-reason=}" ;;
    --research-questions=*) RESEARCH_QUESTIONS="${arg#--research-questions=}" ;;
    --hold-reason=*) HOLD_REASON="${arg#--hold-reason=}" ;;
    --depends-on-add=*) DEPENDS_ON_ADD="${arg#--depends-on-add=}" ;;
    --route-verdict=*) ROUTE_VERDICT="${arg#--route-verdict=}" ;;
    --dispatch-seq=*) DISPATCH_SEQ="${arg#--dispatch-seq=}" ;;
    --allow-planless-direct) ALLOW_PLANLESS_DIRECT=true ;;
    --blocked-cause-kind=*) BLOCKED_CAUSE_KIND="${arg#--blocked-cause-kind=}" ;;
    --blocked-cause-detail=*) BLOCKED_CAUSE_DETAIL="${arg#--blocked-cause-detail=}" ;;
    --external-prereq-set=*) EXTERNAL_PREREQ_SET="${arg#--external-prereq-set=}" ;;
    --external-prereq-clear) EXTERNAL_PREREQ_CLEAR=true ;;
    --state-file=*) STATE_FILE_ARG="${arg#--state-file=}" ;;
    *) POSITIONAL_ARGS+=("$arg") ;;
  esac
done

# --state-file=PATH: absent by default (byte-for-byte no-op -- STATE_FILE keeps its hardcoded
# default above). When given, overrides the GLOBAL $STATE_FILE this whole script reads from for
# every lookup, precondition, and write below -- never just the one write call a narrower
# passthrough would touch -- so a status read and the write it informs never target two
# different files. `=`-joined (not space-separated like orchestrate-cycle-plan.sh's and
# state-write.sh's own `--state-file PATH` forms) because this script's arg loop is a single-token
# `for arg in "$@"` with no lookahead/shift, the same reason every other flag here uses `=`.
# Relative/absolute resolution mirrors orchestrate-cycle-plan.sh's own `--state-file` handling.
if [ -n "$STATE_FILE_ARG" ]; then
  case "$STATE_FILE_ARG" in
    /*) STATE_FILE="$STATE_FILE_ARG" ;;
    *) STATE_FILE="$PROJECT_ROOT/$STATE_FILE_ARG" ;;
  esac
fi
# STATE_FILE_IS_DEFAULT gates --regen-todo on every state-write.sh call below: state-write.sh
# hard-refuses --regen-todo combined with a non-default --state-file (generate-todo.sh always
# regenerates specs/TODO.md from the default live state.json, which would not reflect a write to
# a different target) -- see state-write.sh's own REGEN_TODO/IS_DEFAULT_TARGET guard. Normalized
# via realpath -m, mirroring state-write.sh's own DEFAULT_STATE_FILE_NORMALIZED comparison, so a
# relative/absolute spelling of the same path never falsely reads as non-default.
STATE_FILE_IS_DEFAULT="true"
if [ "$(realpath -m "$STATE_FILE" 2>/dev/null)" != "$(realpath -m "$PROJECT_ROOT/specs/state.json" 2>/dev/null)" ]; then
  STATE_FILE_IS_DEFAULT="false"
fi
REGEN_TODO_ARGS=()
[ "$STATE_FILE_IS_DEFAULT" = "true" ] && REGEN_TODO_ARGS=(--regen-todo)

operation="${POSITIONAL_ARGS[0]:-}"
task_number="${POSITIONAL_ARGS[1]:-}"
target_status="${POSITIONAL_ARGS[2]:-}"
session_id="${POSITIONAL_ARGS[3]:-}"

# --- Validation ---
if [[ -z "$operation" || -z "$task_number" || -z "$target_status" || -z "$session_id" ]]; then
  echo "Usage: $0 <operation> <task_number> <target_status> <session_id> [--dry-run] [--allow-pr-ready] [--phase-check=warn|refuse] [--file-scope-add=<json-array>] [--file-scope-remove=<json-array> --file-scope-remove-reason=<string>] [--research-questions=<json-array>] [--hold-reason=<string>] [--depends-on-add=<json-array>] [--route-verdict=<json-object>] [--dispatch-seq=<int>] [--allow-planless-direct] [--external-prereq-set=<json-array>] [--external-prereq-clear] [--state-file=<path>]" >&2
  echo "  operation:     preflight | postflight" >&2
  echo "  target_status: research | plan | implement | pr_ready | needs_research | partial | blocked | hold | unhold | edge_only (pr_ready requires task_type==pr unless --allow-pr-ready; needs_research/partial/blocked are postflight-only; hold/unhold/edge_only are preflight-only; edge_only is preflight-only and requires --depends-on-add, --external-prereq-set, or --external-prereq-clear)" >&2
  exit 1
fi

if [[ "$operation" != "preflight" && "$operation" != "postflight" ]]; then
  echo "Error: operation must be 'preflight' or 'postflight', got '$operation'" >&2
  exit 1
fi

if [[ "$target_status" != "research" && "$target_status" != "plan" && "$target_status" != "implement" && "$target_status" != "pr_ready" && "$target_status" != "needs_research" && "$target_status" != "partial" && "$target_status" != "blocked" && "$target_status" != "hold" && "$target_status" != "unhold" && "$target_status" != "edge_only" ]]; then
  echo "Error: target_status must be 'research', 'plan', 'implement', 'pr_ready', 'needs_research', 'partial', 'blocked', 'hold', 'unhold', or 'edge_only', got '$target_status'" >&2
  exit 1
fi

# hold/unhold/edge_only are PREFLIGHT-only (Decision 5: a hold is human-initiated, not derived
# from a dispatch outcome -- see map_status()'s own preflight:hold comment for the full
# reasoning. edge_only joins this guard for the same shape of reason: it is operator/tooling-
# initiated, never a dispatch outcome -- see the `--depends-on-add` flag's own header-comment
# section above). None of the three is meaningful as a postflight target: there is no dispatch
# outcome that resolves to "pause this task", "resume this task", or "backfill an edge without
# moving this task's lifecycle phase", so postflight:hold/postflight:unhold/postflight:edge_only
# are hard validation errors rather than silently accepted and misinterpreted.
if [[ ( "$target_status" == "hold" || "$target_status" == "unhold" || "$target_status" == "edge_only" ) && "$operation" != "preflight" ]]; then
  echo "Error: target_status '$target_status' is only valid with operation=preflight (got operation='$operation')." >&2
  exit 1
fi

if ! [[ "$task_number" =~ ^[0-9]+$ ]]; then
  echo "Error: task_number must be a positive integer, got '$task_number'" >&2
  exit 1
fi

# A typo'd --phase-check value must never SILENTLY disable the very protection the caller
# intended to enable, so a bad value is a hard validation error rather than a fallback to no-op.
if [[ -n "$PHASE_CHECK" && "$PHASE_CHECK" != "warn" && "$PHASE_CHECK" != "refuse" ]]; then
  echo "Error: --phase-check must be 'warn' or 'refuse', got '$PHASE_CHECK'" >&2
  exit 1
fi

# --file-scope-add validation: a malformed value is a hard validation error, never a silent
# no-op, so a typo cannot quietly drop coverage (same precedent as --phase-check above). Follows
# --phase-check's own guard shape: only validate when the flag was actually passed.
if [[ -n "$FILE_SCOPE_ADD" ]]; then
  if ! echo "$FILE_SCOPE_ADD" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
    echo "Error: --file-scope-add value must be a JSON array of strings, got: $FILE_SCOPE_ADD" >&2
    exit 1
  fi
  # Restricted to operation==postflight && target_status in {research, plan, implement} (the
  # research-postflight write-back consumer point, the plan-postflight harvest consumer point,
  # and the implement-postflight write-back consumer point -- the latter forwarding a path
  # git-commit-phase.sh deposited at containment-drop time, via skill-base.sh's
  # skill_postflight_update()), PLUS operation==preflight && target_status==implement (the
  # mid-dispatch, agent-initiated scope-widening consumer point -- the sanctioned remedy for an
  # implementer that needs to admit a file its plan did not name while the task stays in flight;
  # see this flag's own header-comment section's fourth bullet). Any other combination is a
  # validation error naming all four permitted combinations, never a silent no-op.
  if [[ ! ( "$operation" == "postflight" && ( "$target_status" == "research" || "$target_status" == "plan" || "$target_status" == "implement" ) ) \
        && ! ( "$operation" == "preflight" && "$target_status" == "implement" ) ]]; then
    echo "Error: --file-scope-add is only valid with (operation=postflight and target_status in {research, plan, implement}) or (operation=preflight and target_status=implement) (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi
fi

# --file-scope-remove / --file-scope-remove-reason validation: a malformed value is a hard
# validation error, never a silent no-op, same precedent as --file-scope-add above. Restricted
# to the identical four (operation, target_status) combinations as --file-scope-add -- see this
# flag pair's own header-comment section for the full rationale.
if [[ -n "$FILE_SCOPE_REMOVE" ]]; then
  if ! echo "$FILE_SCOPE_REMOVE" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
    echo "Error: --file-scope-remove value must be a JSON array of strings, got: $FILE_SCOPE_REMOVE" >&2
    exit 1
  fi
  if [[ ! ( "$operation" == "postflight" && ( "$target_status" == "research" || "$target_status" == "plan" || "$target_status" == "implement" ) ) \
        && ! ( "$operation" == "preflight" && "$target_status" == "implement" ) ]]; then
    echo "Error: --file-scope-remove is only valid with (operation=postflight and target_status in {research, plan, implement}) or (operation=preflight and target_status=implement) (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi
  # A removal without a recorded reason is never acceptable -- mirrors preflight:hold's own
  # --hold-reason requirement (see this flag pair's header-comment section).
  if [[ -z "$FILE_SCOPE_REMOVE_REASON" ]]; then
    echo "Error: --file-scope-remove-reason=<string> is required and non-empty when --file-scope-remove is non-empty (a removal with no recorded reason is never acceptable)." >&2
    exit 1
  fi
  # --file-scope-remove and --file-scope-add express opposite intents; refusing a combined call
  # avoids any ambiguity about which mutation the caller actually meant, or in which order the
  # two would apply.
  if [[ -n "$FILE_SCOPE_ADD" ]]; then
    echo "Error: --file-scope-remove cannot be combined with --file-scope-add on the same invocation (two calls instead)." >&2
    exit 1
  fi
fi

# A --file-scope-remove-reason given without a non-empty --file-scope-remove is itself a
# validation error, never a silent, unused flag (same "never a silent no-op" precedent as every
# sibling flag in this script).
if [[ -n "$FILE_SCOPE_REMOVE_REASON" && -z "$FILE_SCOPE_REMOVE" ]]; then
  echo "Error: --file-scope-remove-reason is only valid alongside a non-empty --file-scope-remove on the same invocation." >&2
  exit 1
fi

# --research-questions validation: same malformed-value-is-a-hard-error shape as --file-scope-add
# above (a typo must never silently drop the planner's question list).
if [[ -n "$RESEARCH_QUESTIONS" ]]; then
  if ! echo "$RESEARCH_QUESTIONS" | jq -e 'type == "array" and (all(.[]; type == "string"))' >/dev/null 2>&1; then
    echo "Error: --research-questions value must be a JSON array of strings, got: $RESEARCH_QUESTIONS" >&2
    exit 1
  fi
  # Restricted to operation==postflight && target_status==needs_research (the planner-postflight
  # write-back consumer point). Any other combination is a validation error naming the
  # restriction, never a silent no-op.
  if [[ "$operation" != "postflight" || "$target_status" != "needs_research" ]]; then
    echo "Error: --research-questions is only valid with operation=postflight and target_status=needs_research (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi
fi

# --dispatch-seq validation: companion-only flag -- a validation error if given without
# --route-verdict (see that flag's own header comment). The integer-shape check happens here
# unconditionally so a malformed value is caught even on this companion-only refusal path.
if [[ -n "$DISPATCH_SEQ" ]]; then
  if [[ ! "$DISPATCH_SEQ" =~ ^-?[0-9]+$ ]]; then
    echo "Error: --dispatch-seq value must be an integer, got: $DISPATCH_SEQ" >&2
    exit 1
  fi
  if [[ -z "$ROUTE_VERDICT" ]]; then
    echo "Error: --dispatch-seq is only valid alongside --route-verdict on the same call -- it exists solely as that flag's companion, not as a general-purpose dispatch-identity carrier for this script." >&2
    exit 1
  fi
fi

# --route-verdict validation: same malformed-value-is-a-hard-error shape as --research-questions
# above, plus the wrong-set rule and the hold_until condition shape, all sourced from
# route-verdict-vocabulary.sh (never hardcoded here). See this flag's own header comment for the
# full PHASE DERIVATION and THE WRITE narrative.
ROUTE_VERDICT_PHASE=""
if [[ -n "$ROUTE_VERDICT" ]]; then
  if [[ "$operation" != "postflight" ]]; then
    echo "Error: --route-verdict is only valid with operation=postflight (got operation='$operation')." >&2
    exit 1
  fi
  if [[ -z "$DISPATCH_SEQ" ]]; then
    echo "Error: --route-verdict requires --dispatch-seq=<int> on the same call -- a route_verdict_history entry with no dispatch_seq would violate its own schema." >&2
    exit 1
  fi

  case "$target_status" in
    research) ROUTE_VERDICT_PHASE="research" ;;
    plan|needs_research) ROUTE_VERDICT_PHASE="plan" ;;
    *)
      echo "Error: --route-verdict is only valid with target_status in {research, plan, needs_research} (got target_status='$target_status')." >&2
      exit 1
      ;;
  esac

  if ! echo "$ROUTE_VERDICT" | jq -e 'type == "object"' >/dev/null 2>&1; then
    echo "Error: --route-verdict value must be a JSON object, got: $ROUTE_VERDICT" >&2
    exit 1
  fi

  _rv_verdict="$(echo "$ROUTE_VERDICT" | jq -r '.verdict // ""')"
  _rv_rationale="$(echo "$ROUTE_VERDICT" | jq -r '.rationale // ""')"
  _rv_evidence_type="$(echo "$ROUTE_VERDICT" | jq -r '(.evidence // null) | type')"

  if [[ -z "$_rv_verdict" ]]; then
    echo "Error: --route-verdict.verdict is missing or empty." >&2
    exit 1
  fi
  if ! is_route_verdict_value_for_phase "$ROUTE_VERDICT_PHASE" "$_rv_verdict"; then
    echo "Error: --route-verdict.verdict '$_rv_verdict' is not a member of the $ROUTE_VERDICT_PHASE-round verdict set (wrong-set rule; see context/contracts/route-verdict.md)." >&2
    exit 1
  fi
  if [[ -z "$_rv_rationale" ]]; then
    echo "Error: --route-verdict.rationale is missing or empty." >&2
    exit 1
  fi
  if [[ "$_rv_evidence_type" != "array" ]]; then
    echo "Error: --route-verdict.evidence must be a JSON array (present, may be empty), got: $_rv_evidence_type" >&2
    exit 1
  fi

  _rv_condition_json="$(echo "$ROUTE_VERDICT" | jq -c '.condition // null')"
  if [[ "$_rv_verdict" == "hold_until" ]]; then
    if [[ "$_rv_condition_json" == "null" ]]; then
      echo "Error: --route-verdict.verdict is 'hold_until' but condition is missing -- hold_until requires a condition." >&2
      exit 1
    fi
    if ! route_verdict_hold_condition_shape_ok "$_rv_condition_json"; then
      echo "Error: --route-verdict.condition is malformed for a hold_until verdict: $_rv_condition_json" >&2
      exit 1
    fi
  elif [[ "$_rv_condition_json" != "null" ]]; then
    echo "Error: --route-verdict.condition is present but verdict is '$_rv_verdict', not 'hold_until' -- condition is only permitted on a hold_until verdict." >&2
    exit 1
  fi
fi

# --hold-reason validation: RESTRICTED to operation==preflight && target_status==hold -- it is
# meaningless on `unhold` (which CLEARS hold_reason, never sets it) and on every other
# operation/target_status combination, so passing it anywhere else is a validation error naming
# the restriction, never a silent no-op (same precedent as --file-scope-add/--research-questions
# above).
if [[ -n "$HOLD_REASON" ]]; then
  if [[ "$operation" != "preflight" || "$target_status" != "hold" ]]; then
    echo "Error: --hold-reason is only valid with operation=preflight and target_status=hold (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi
fi

# A malformed (empty) --hold-reason, or an absent flag, is a hard validation error on
# preflight:hold specifically -- a hold with no recorded reason is never acceptable, matching the
# "a typo/omission cannot quietly drop coverage" precedent the other optional flags establish
# above. This check is unconditional on HOLD_REASON being set (unlike the restriction check
# above) because it must also catch the "flag never passed at all" case.
if [[ "$operation" == "preflight" && "$target_status" == "hold" && -z "$HOLD_REASON" ]]; then
  echo "Error: --hold-reason=<string> is required when setting target_status=hold (a hold with no recorded reason is never acceptable)." >&2
  exit 1
fi

# --blocked-cause-kind / --blocked-cause-detail: RESTRICTED to operation==postflight &&
# target_status==blocked, and ALWAYS required together (never one without the other) -- a
# structured cause with no detail, or a detail with no kind, is never acceptable. Unlike
# --hold-reason, this pair is NOT required on every postflight:blocked call: a blocked write with
# neither flag set is a byte-for-byte no-op on this field, which is what keeps every PRE-EXISTING
# blocked-status writer (none of which name a cause) unaffected by this addition. The closed kind
# enum deliberately excludes "dependency" -- that cause is re-derived fresh from the live
# dependency graph every cycle (docs/architecture/task-status-model.md) and must never be written
# durably here.
if [[ -n "$BLOCKED_CAUSE_KIND" || -n "$BLOCKED_CAUSE_DETAIL" ]]; then
  if [[ "$operation" != "postflight" || "$target_status" != "blocked" ]]; then
    echo "Error: --blocked-cause-kind/--blocked-cause-detail are only valid with operation=postflight and target_status=blocked (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi
  if [[ -z "$BLOCKED_CAUSE_KIND" || -z "$BLOCKED_CAUSE_DETAIL" ]]; then
    echo "Error: --blocked-cause-kind and --blocked-cause-detail must be given together (got kind='${BLOCKED_CAUSE_KIND}' detail='${BLOCKED_CAUSE_DETAIL}')." >&2
    exit 1
  fi
  case "$BLOCKED_CAUSE_KIND" in
    needs_human|offschema_failed_blocked|max_infra_failures|failed) ;;
    *)
      echo "Error: --blocked-cause-kind='${BLOCKED_CAUSE_KIND}' is not one of the closed enum values: needs_human, offschema_failed_blocked, max_infra_failures, failed." >&2
      exit 1
      ;;
  esac
fi
BLOCKED_CAUSE_SET=false
[[ -n "$BLOCKED_CAUSE_KIND" ]] && BLOCKED_CAUSE_SET=true

# --depends-on-add validation: same malformed-value-is-a-hard-error shape as the three siblings
# above (a typo must never silently create a wrong edge). Unlike those three, this flag carries
# NO operation/target_status restriction of its own -- it is restricted instead to calls that
# resolve to a status NO-OP, which is checked further below once state_is_noop is known (that
# check needs current_state_status/STATE_STATUS, not yet resolved at this point in the script).
if [[ -n "$DEPENDS_ON_ADD" ]]; then
  if ! echo "$DEPENDS_ON_ADD" | jq -e 'type == "array" and (all(.[]; type == "number"))' >/dev/null 2>&1; then
    echo "Error: --depends-on-add value must be a JSON array of numbers (task numbers), got: $DEPENDS_ON_ADD" >&2
    exit 1
  fi
  # Self-edge refusal: the dependent (positional task_number) must never appear in its own
  # predecessor list -- a hard error, never a silent drop.
  if echo "$DEPENDS_ON_ADD" | jq -e --argjson n "$task_number" 'any(.[]; . == $n)' >/dev/null 2>&1; then
    echo "Error: --depends-on-add value $DEPENDS_ON_ADD includes task $task_number itself (a self-edge is never valid)." >&2
    exit 1
  fi
fi

# --external-prereq-set validation: a malformed value (wrong type, a non-object entry, a missing/
# empty/non-string key, an unexpected extra key, or an empty array) is a hard validation error,
# never a silent no-op -- same "a typo must never silently drop coverage" precedent as every
# sibling flag above. An empty array is refused outright (never treated as "clear"): the message
# names --external-prereq-clear as the dedicated vehicle for that, so the two writes never
# collapse into one spelling.
if [[ -n "$EXTERNAL_PREREQ_SET" ]]; then
  if ! echo "$EXTERNAL_PREREQ_SET" | jq -e '
      type == "array" and length > 0 and
      all(.[]; type == "object"
        and ((keys | sort) == ["anchor", "note", "repo"])
        and (.repo | type == "string" and length > 0)
        and (.anchor | type == "string" and length > 0)
        and (.note | type == "string" and length > 0))
    ' >/dev/null 2>&1; then
    echo "Error: --external-prereq-set value must be a non-empty JSON array of objects, each with exactly the non-empty string keys repo, anchor, and note, got: $EXTERNAL_PREREQ_SET" >&2
    echo "       (an empty array is refused -- use --external-prereq-clear to clear the field instead)." >&2
    exit 1
  fi
fi

# --external-prereq-set / --external-prereq-clear are mutually exclusive on the same call -- never
# resolved by silently picking one.
if [[ -n "$EXTERNAL_PREREQ_SET" && "$EXTERNAL_PREREQ_CLEAR" == "true" ]]; then
  echo "Error: --external-prereq-set and --external-prereq-clear cannot both be given on the same call (set and clear are mutually exclusive)." >&2
  exit 1
fi

# Decision 2: --external-prereq-set/--external-prereq-clear are refused alongside ANY other
# field-setting flag on the same call -- the no-op write branch below (search "state_is_noop")
# is an if/elif chain, so a combined call would silently drop one of the two writes rather than
# performing both.
if [[ ( -n "$EXTERNAL_PREREQ_SET" || "$EXTERNAL_PREREQ_CLEAR" == "true" ) && ( -n "$FILE_SCOPE_ADD" || -n "$FILE_SCOPE_REMOVE" || -n "$RESEARCH_QUESTIONS" || -n "$ROUTE_VERDICT" || -n "$HOLD_REASON" || -n "$BLOCKED_CAUSE_KIND" || -n "$BLOCKED_CAUSE_DETAIL" || -n "$DEPENDS_ON_ADD" ) ]]; then
  echo "Error: --external-prereq-set/--external-prereq-clear cannot be combined with --file-scope-add, --file-scope-remove, --research-questions, --route-verdict, --hold-reason, --blocked-cause-kind/--blocked-cause-detail, or --depends-on-add on the same call (the no-op write branch is an if/elif chain; a combined call would silently drop one of the writes)." >&2
  exit 1
fi

# Only a genuinely non-empty array triggers the merge clause below -- an empty array (or an
# absent flag) skips the jq file_scope clause entirely rather than running `unique` over an
# unchanged array, so the empty/absent case is a byte-for-byte no-op (including array element
# order), not merely a content-equal one.
FILE_SCOPE_ADD_LEN=0
if [[ -n "$FILE_SCOPE_ADD" ]]; then
  FILE_SCOPE_ADD_LEN=$(echo "$FILE_SCOPE_ADD" | jq 'length')
fi

# Same "only a genuinely non-empty array triggers the write clause" shape as FILE_SCOPE_ADD_LEN
# above, applied to the subtractive sibling flag.
FILE_SCOPE_REMOVE_LEN=0
if [[ -n "$FILE_SCOPE_REMOVE" ]]; then
  FILE_SCOPE_REMOVE_LEN=$(echo "$FILE_SCOPE_REMOVE" | jq 'length')
fi

# Same "only a genuinely non-empty array triggers the write clause" shape as FILE_SCOPE_ADD_LEN
# above, except the clause below OVERWRITES research_questions rather than union-merging it (see
# the --research-questions flag's own header comment for why).
RESEARCH_QUESTIONS_LEN=0
if [[ -n "$RESEARCH_QUESTIONS" ]]; then
  RESEARCH_QUESTIONS_LEN=$(echo "$RESEARCH_QUESTIONS" | jq 'length')
fi

# Same "only a genuinely non-empty array triggers the write clause" shape as the two LEN
# variables above. Existence of every listed predecessor is checked once STATE_FILE's existence
# is confirmed, immediately below.
DEPENDS_ON_ADD_LEN=0
if [[ -n "$DEPENDS_ON_ADD" ]]; then
  DEPENDS_ON_ADD_LEN=$(echo "$DEPENDS_ON_ADD" | jq 'length')
fi

# Same "only a genuinely non-empty value triggers the write clause" shape as the LEN variables
# above, except ROUTE_VERDICT is an object (not an array), so this is a presence flag (0 or 1),
# never a jq 'length' call over the object itself.
ROUTE_VERDICT_LEN=0
if [[ -n "$ROUTE_VERDICT" ]]; then
  ROUTE_VERDICT_LEN=1
fi

# edge_only refusal guard: mirrors the --hold-reason-is-required-on-preflight:hold precedent
# immediately above. preflight:edge_only exists SOLELY as the --depends-on-add /
# --external-prereq-set / --external-prereq-clear vehicle for a `not_started` task (see each
# flag's own header-comment section for the full rationale), so a call naming it without any of
# the three is never a legitimate use -- it is refused outright, with a named error distinct from
# the pre-existing status-no-op-restriction message below, so the new token can never be read or
# act as a settable "reset to not_started" lifecycle target.
if [[ "$operation" == "preflight" && "$target_status" == "edge_only" && "$DEPENDS_ON_ADD_LEN" -eq 0 && -z "$EXTERNAL_PREREQ_SET" && "$EXTERNAL_PREREQ_CLEAR" != "true" ]]; then
  echo "Error: target_status=edge_only requires --depends-on-add=<json-array> on the same call -- edge_only exists solely as the --depends-on-add vehicle for a 'not_started' task and is never a settable lifecycle target on its own. (Also accepts --external-prereq-set=<json-array> or --external-prereq-clear in place of --depends-on-add, for the same no-op-only vehicle.)" >&2
  exit 1
fi

if [[ ! -f "$STATE_FILE" ]]; then
  echo "Error: state.json not found at $STATE_FILE" >&2
  exit 1
fi

# --depends-on-add existence refusal: every listed predecessor must already exist in
# active_projects, named individually (array difference) rather than as a generic failure. A
# predecessor already present in this task's OWN dependencies[] is NOT an error -- idempotence is
# handled by the union-merge write itself (`unique`), never by refusing a repeat call here.
if [[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]; then
  _depends_missing_preds="$(jq -r --argjson preds "$DEPENDS_ON_ADD" \
    '($preds - [.active_projects[].project_number]) | .[]' \
    "$STATE_FILE" 2>/dev/null)"
  if [[ -n "$_depends_missing_preds" ]]; then
    echo "Error: --depends-on-add references nonexistent task number(s): $(echo "$_depends_missing_preds" | tr '\n' ' ')" >&2
    exit 1
  fi

  # --depends-on-add pre-existing dependency_rationale validation: same malformed-value-is-a-
  # hard-error shape as --file-scope-add/--research-questions/--route-verdict above, applied to
  # a value already STORED on this task rather than one passed as a flag argument. Schema
  # requires dependency_rationale to be absent, null, or an object keyed by predecessor task
  # number (never a bare string or other scalar/array) -- a non-object value reaching the no-op
  # merge filter's `has($k)` call below, or the dry-run preview's identical `// {}` read further
  # down, crashes jq deep inside a transform instead of failing loudly here. task_number's own
  # existence in active_projects is confirmed later (search "Validate task exists"); if the task
  # does not exist this lookup yields nothing and is silently skipped, letting that later check
  # report the real error.
  _depends_rationale_type="$(jq -r --arg num "$task_number" \
    '(.active_projects[] | select(.project_number == ($num | tonumber)) | .dependency_rationale) as $dr
     | if $dr == null then "null" else ($dr | type) end' \
    "$STATE_FILE" 2>/dev/null)"
  if [[ -n "$_depends_rationale_type" && "$_depends_rationale_type" != "null" && "$_depends_rationale_type" != "object" ]]; then
    echo "Error: task $task_number's existing dependency_rationale is a JSON $_depends_rationale_type, not an object -- --depends-on-add requires dependency_rationale to be absent, null, or an object keyed by predecessor task number." >&2
    exit 1
  fi
fi

# --- Status mapping ---
map_status() {
  local op="$1"
  local target="$2"

  case "${op}:${target}" in
    preflight:research)   STATE_STATUS="researching";   TODO_STATUS="RESEARCHING" ;;
    preflight:plan)       STATE_STATUS="planning";      TODO_STATUS="PLANNING" ;;
    preflight:implement)  STATE_STATUS="implementing";  TODO_STATUS="IMPLEMENTING" ;;
    postflight:research)  STATE_STATUS="researched";    TODO_STATUS="RESEARCHED" ;;
    postflight:plan)      STATE_STATUS="planned";       TODO_STATUS="PLANNED" ;;
    postflight:implement) STATE_STATUS="completed";     TODO_STATUS="COMPLETED" ;;
    preflight:pr_ready)  STATE_STATUS="pr_ready";      TODO_STATUS="PR READY" ;;
    postflight:pr_ready) STATE_STATUS="completed";     TODO_STATUS="COMPLETED" ;;
    # partial/blocked/needs_research are postflight-only task-level termini (state-management.md's
    # permissive transition model admits partial/blocked from [IMPLEMENTING] on timeout/error).
    # There is deliberately no preflight:partial, preflight:blocked, or preflight:needs_research
    # case here -- the catch-all below rejects that nonsensical combination with exit 1, which is
    # the desired fail-loud behavior. `hold` BREAKS this pattern, deliberately: every other
    # postflight-only status above is DERIVED from a dispatch outcome (a timeout, an error, a
    # planner's own needs_research verdict) -- there is no human sitting at a keyboard choosing to
    # set them. A hold is the opposite: it is ALWAYS human-initiated (an operator deciding to pause
    # a task), never a dispatch outcome, so `preflight:hold` is the sensible combination and a
    # postflight-only hold would be unsettable by an operator in the first place. See the
    # preflight:hold arm immediately below, and the `unhold` preamble ahead of the map_status()
    # call further down this file for the reversal half.
    preflight:hold)      STATE_STATUS="hold";          TODO_STATUS="HOLD" ;;
    postflight:partial)  STATE_STATUS="partial";       TODO_STATUS="PARTIAL" ;;
    postflight:blocked)  STATE_STATUS="blocked";       TODO_STATUS="BLOCKED" ;;
    # needs_research is a planner-only outcome: the planner declined to write a plan and is
    # asking for a research phase. It resolves to the SAME resting state (STATE_STATUS
    # "researching") that preflight:research produces, deliberately reusing the existing
    # researching -> research classifier row rather than minting a new state.json status value --
    # see context/reference/state-management-schema.md's research_questions field doc and
    # context/formats/return-metadata-file.md's needs_research status note. The token name
    # ("postflight:needs_research") stays distinct from "preflight:research" so `git blame` and
    # grep self-document which producer wrote the "researching" state.
    postflight:needs_research) STATE_STATUS="researching"; TODO_STATUS="RESEARCHING" ;;
    # edge_only is NO-OP-ONLY: its resolved STATE_STATUS is the literal "not_started", which
    # exists solely so --depends-on-add (or --external-prereq-set/--external-prereq-clear) can
    # reach a task that has never left the pre-lifecycle state (map_status() has no other arm
    # that resolves to "not_started" -- it is not a real transition target produced by any
    # dispatch outcome). The refusal guard above (search "edge_only refusal guard") already
    # rejects any call naming this pair without one of those three flags, so by the time this arm
    # is reached the call is known to be an edge-only (or external-prerequisite) backfill against
    # a task whose CURRENT status must already be "not_started" for the status-no-op restriction
    # (checked further below) to accept it.
    preflight:edge_only) STATE_STATUS="not_started"; TODO_STATUS="NOT STARTED" ;;
    *)
      echo "Error: unknown operation:target_status combination '${op}:${target}'" >&2
      exit 1
      ;;
  esac
}

# --- unhold: a DYNAMIC resting state, unlike every other map_status() arm ---
# Decision 5: `preflight:unhold`'s resolved STATE_STATUS is whatever `prior_status` this task's
# own hold recorded -- not a fixed literal map_status()'s closed case statement could express.
# Resolved and validated HERE, ahead of the map_status() call, so the SAME post-map_status() enum
# backstop a few lines below still re-validates this resolved value exactly as it does for every
# other arm (never bypassed for this one dynamic case).
if [[ "$operation" == "preflight" && "$target_status" == "unhold" ]]; then
  _unhold_prior_status=$(jq -r --argjson num "$task_number" \
    '.active_projects[] | select(.project_number == ($num | tonumber)) | .prior_status // ""' \
    "$STATE_FILE")
  if [[ -z "$_unhold_prior_status" ]]; then
    echo "Error: cannot unhold task $task_number -- no prior_status recorded on this entry (never falls back to 'not_started' or any other default; fix the entry manually, or confirm the task is actually held)." >&2
    exit 1
  fi
  if ! status_vocabulary_is_valid "$_unhold_prior_status"; then
    echo "Error: cannot unhold task $task_number -- recorded prior_status '$_unhold_prior_status' is not a member of the closed task-status enum (never falls back to a default; fix the entry manually)." >&2
    exit 1
  fi
  STATE_STATUS="$_unhold_prior_status"
  TODO_STATUS="$(status_vocabulary_todo_marker "$STATE_STATUS")"
else
  map_status "$operation" "$target_status"
fi

# --- Validate the resolved resting state against the closed enum ---
# map_status()'s own case statement is closed (no `revise` case -- revising/revised stay
# unreachable by design, per the research/plan decision documented in status-vocabulary.sh's
# header), so STATE_STATUS should always already be a member of the enum. This is a defensive
# backstop against future drift (e.g. a new case arm added to map_status() without a matching
# schema/library update), not a behavior change for any of the ten combinations above -- every
# one of them resolves to a value status_vocabulary_is_valid already accepts.
if ! status_vocabulary_is_valid "$STATE_STATUS"; then
  echo "Error: map_status() resolved an off-schema resting state '${STATE_STATUS}' for '${operation}:${target_status}' (not a member of the closed task-status enum in scripts/lib/status-vocabulary.sh / context/schemas/state-schema.json). This indicates map_status() has drifted from the schema -- fix map_status() or the schema, do not bypass this check." >&2
  exit 1
fi

# --- Validate task exists in state.json ---
task_exists=$(jq -r --arg num "$task_number" \
  '[.active_projects[] | select(.project_number == ($num | tonumber))] | length' \
  "$STATE_FILE")

if [[ "$task_exists" == "0" ]]; then
  echo "Error: task $task_number not found in state.json" >&2
  exit 1
fi

# --- task_type lookup (mirrors the project_name lookup pattern used below) ---
task_type=$(jq -r --arg num "$task_number" \
  '.active_projects[] | select(.project_number == ($num | tonumber)) | .task_type // "general"' \
  "$STATE_FILE")

# --- Guard: pr_ready is reserved for task_type == "pr" unless explicitly overridden ---
if [[ "$target_status" == "pr_ready" && "$task_type" == "pr" ]]; then
  : # allowed: pr-type task transitioning to pr_ready
elif [[ "$target_status" == "pr_ready" && "$ALLOW_PR_READY" == "true" ]]; then
  : # allowed: explicit override flag passed (e.g. skeleton-exhaustion routing in skill-orchestrate's hard-mode branch)
elif [[ "$target_status" == "pr_ready" ]]; then
  echo "Error: 'pr_ready' is reserved for task_type == 'pr' (task $task_number has task_type '$task_type')." >&2
  echo "       Pass --allow-pr-ready to override this guard." >&2
  exit 1
fi

# --- Idempotency check (scoped to state.json only) ---
# When state.json is already at the target status, the state.json write itself is skipped
# (state_is_noop=true) but PHASE 2 (TODO.md regen) and PHASE 3 (plan/phase file updates) below
# still run unconditionally -- both downstream scripts have their own idempotency checks, so a
# redundant call is a safe no-op. This makes plan/phase updates self-healing on retry instead of
# being silently suppressed by an unrelated state.json no-op.
current_state_status=$(jq -r --arg num "$task_number" \
  '.active_projects[] | select(.project_number == ($num | tonumber)) | .status' \
  "$STATE_FILE")

# --- unhold sanity guard: nothing to lift if the task is not actually held ---
if [[ "$target_status" == "unhold" && "$current_state_status" != "hold" ]]; then
  echo "Error: task $task_number is not held (current status: '$current_state_status') -- nothing to unhold." >&2
  exit 1
fi

# --- Hold field resolution (preflight:hold only) ---
# prior_status to persist: if the task is not already held, capture its REAL current status; if
# it IS already held (this call is a hold-reason update, not a fresh hold), preserve the
# EXISTING prior_status rather than overwriting it with "hold" itself, which would otherwise
# permanently break the eventual unhold (prior_status must never itself be "hold").
HOLD_SET=false
UNHOLD_SET=false
if [[ "$operation" == "preflight" && "$target_status" == "hold" ]]; then
  HOLD_SET=true
  if [[ "$current_state_status" == "hold" ]]; then
    HOLD_PRIOR_STATUS=$(jq -r --arg num "$task_number" \
      '.active_projects[] | select(.project_number == ($num | tonumber)) | .prior_status // ""' \
      "$STATE_FILE")
    if [[ -z "$HOLD_PRIOR_STATUS" ]]; then
      echo "Error: task $task_number is already held but carries no prior_status -- refusing to re-hold a corrupted entry; fix it manually." >&2
      exit 1
    fi
  else
    HOLD_PRIOR_STATUS="$current_state_status"
  fi
elif [[ "$target_status" == "unhold" ]]; then
  UNHOLD_SET=true
fi

# --- Hold sticky guard ---
# A hold is a deliberate, human-set pause; an ordinary preflight/postflight status write must
# never silently clear it. Only preflight:hold (above) and preflight:unhold (the explicit lift)
# may move a task OFF status=="hold" -- every OTHER operation:target_status pair, when the
# task's CURRENT status is already "hold", downgrades to a no-op on the status field alone:
# STATE_STATUS/TODO_STATUS are overridden back to hold/HOLD so the idempotency check immediately
# below makes the state.json status write a true no-op, while every other side effect (TODO.md
# regen, plan/phase file updates, hooks, events) still runs exactly as on any other path. THIS
# guard -- not the rank-based monotonic-max clamp in skill-base.sh/orchestrate-cycle-plan.sh --
# is the actual mechanism that lets an explicit /orchestrate --research/--plan/--implement
# forcing-flag override admit a held task for one dispatch while leaving status == "hold"
# afterward: "hold" is deliberately UNRANKED in status-vocabulary.sh's
# STATUS_VOCABULARY_LIFECYCLE_RANK, so status_vocabulary_would_regress(hold, implementing)
# returns false ("no regression") and that clamp alone would let the write through unguarded.
if [[ "$current_state_status" == "hold" && "$HOLD_SET" != "true" && "$UNHOLD_SET" != "true" ]]; then
  echo "NOTICE: task $task_number is held; ${operation}:${target_status} does not clear the hold -- status write skipped (status stays 'hold'). Lift the hold with 'preflight unhold' to resume ordinary status transitions." >&2
  STATE_STATUS="hold"
  # shellcheck disable=SC2034  # TODO_STATUS is maintained in lockstep with STATE_STATUS at every
  # assignment site in this script (map_status's case arms, the unhold branch, and here), but is
  # not read anywhere in this file or elsewhere -- TODO.md's own status text is derived straight
  # from state.json's status field by generate-todo.sh today. Kept rather than deleted: removing
  # only this one flagged occurrence while leaving the other ~12 unflagged sites intact would
  # make the pairing inconsistent; a full removal is a separate, larger cleanup.
  TODO_STATUS="HOLD"
fi

state_is_noop=false
if [[ "$current_state_status" == "$STATE_STATUS" ]]; then
  state_is_noop=true
  if [[ "$DRY_RUN" == "true" ]]; then
    echo "[dry-run] Task $task_number already at status '$STATE_STATUS' -- state.json no-op"
  fi
fi

# --depends-on-add status-no-op restriction: this flag is valid ONLY on a call that resolves to
# a status no-op (see the flag's own header-comment section above for the full rationale -- an
# edge add is phase-independent, so replaying the task's own current status is the vehicle, and
# a call that would ALSO perform a real status transition is refused rather than silently
# allowed to ride along).
if [[ "$DEPENDS_ON_ADD_LEN" -gt 0 && "$state_is_noop" != "true" ]]; then
  _depends_noop_msg="Error: --depends-on-add requires operation:target_status to resolve to task $task_number's CURRENT status (a no-op replay) -- got current='$current_state_status', resolved target='$STATE_STATUS'. Call with the task's own current status (e.g. 'postflight $task_number research <session_id>' if the task is already 'researched') to add the edge without also performing a status transition."
  # D4: this hint sentence is appended ONLY when the task's CURRENT status is "not_started" --
  # every other status's refusal message stays byte-identical to its pre-change form. A
  # `not_started` task has no "own current status" operation:target_status pair to replay
  # (map_status() has no arm resolving to "not_started"), so the generic "call with the task's
  # own current status" advice above is actively wrong for exactly this one status; this
  # sentence names the one call that actually works instead.
  if [[ "$current_state_status" == "not_started" ]]; then
    _depends_noop_msg+=" For a 'not_started' task specifically, use 'preflight $task_number edge_only <session_id> --depends-on-add=[...]' instead -- the dedicated no-op-only vehicle for this status."
  fi
  echo "$_depends_noop_msg" >&2
  exit 1
fi

# --external-prereq-set / --external-prereq-clear status-no-op restriction: a TRUE SIBLING of the
# --depends-on-add restriction immediately above, same rationale (declaring or clearing an
# external prerequisite is phase-independent, so replaying the task's own current status is the
# vehicle) and same "not_started" hint shape.
if [[ ( -n "$EXTERNAL_PREREQ_SET" || "$EXTERNAL_PREREQ_CLEAR" == "true" ) && "$state_is_noop" != "true" ]]; then
  _extprereq_flag_name="--external-prereq-set"
  [[ "$EXTERNAL_PREREQ_CLEAR" == "true" ]] && _extprereq_flag_name="--external-prereq-clear"
  _extprereq_noop_msg="Error: ${_extprereq_flag_name} requires operation:target_status to resolve to task $task_number's CURRENT status (a no-op replay) -- got current='$current_state_status', resolved target='$STATE_STATUS'. Call with the task's own current status (e.g. 'postflight $task_number research <session_id>' if the task is already 'researched') to set/clear the field without also performing a status transition."
  if [[ "$current_state_status" == "not_started" ]]; then
    _extprereq_noop_msg+=" For a 'not_started' task specifically, use 'preflight $task_number edge_only <session_id> ${_extprereq_flag_name}...' instead -- the dedicated no-op-only vehicle for this status."
  fi
  echo "$_extprereq_noop_msg" >&2
  exit 1
fi

# ============================================================
# --depends-on-add: mandatory write-time cycle refusal (fires on --dry-run too)
# ============================================================
# Reuses validate-state.sh's EXISTING Kahn-algorithm cycle detector (Check D3, --deep mode)
# against a SCRATCH COPY of state.json with the candidate edge already applied -- never a second
# cycle detector written in this script. See the flag's own header-comment section above for the
# full "why write-time" rationale. Fail-closed: if validate-state.sh cannot be found or is not
# executable, the edge is refused rather than written unchecked, because the whole point of this
# flag is that the check is not optional.
if [[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]; then
  DEPENDS_VALIDATE_STATE_SCRIPT="$SCRIPT_DIR/validate-state.sh"
  if [[ ! -x "$DEPENDS_VALIDATE_STATE_SCRIPT" ]]; then
    echo "Error: --depends-on-add refused: validate-state.sh not found or not executable at $DEPENDS_VALIDATE_STATE_SCRIPT -- the write-time cycle check is mandatory and fails closed when it cannot run (fail-closed is deliberate here, not a bug)." >&2
    exit 1
  fi
  _depends_scratch_dir="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$_depends_scratch_dir'" EXIT
  _depends_scratch_state="$_depends_scratch_dir/state.json"
  if ! jq --arg num "$task_number" --argjson dep "$DEPENDS_ON_ADD" \
      '(.active_projects[] | select(.project_number == ($num | tonumber)) | .dependencies) |= ((. // []) + $dep | unique)' \
      "$STATE_FILE" > "$_depends_scratch_state"; then
    echo "Error: --depends-on-add refused: failed to build the scratch state copy for the cycle check." >&2
    exit 1
  fi
  # The scratch copy's own exit status is NEVER consulted -- a real state.json can carry
  # unrelated pre-existing WARN/FAIL findings that must not block an otherwise-valid edge add.
  # Only the one cycle-verdict line is meaningful here. The scratch copy needs no sibling
  # archive/state.json: this grep targets only the cycle-verdict line, so a missing-archive
  # finding elsewhere in the output is irrelevant by construction.
  _depends_cycle_output="$("$DEPENDS_VALIDATE_STATE_SCRIPT" --deep "$_depends_scratch_state" 2>&1 || true)"
  _depends_cycle_line="$(echo "$_depends_cycle_output" | grep -E 'Dependency cycle detected among project_number\(s\):' || true)"
  if [[ -n "$_depends_cycle_line" ]]; then
    echo "Error: --depends-on-add refused -- the candidate edge (task $task_number depends on ${DEPENDS_ON_ADD}) would close a dependency cycle:" >&2
    echo "       $_depends_cycle_line" >&2
    echo "       No state.json write occurred." >&2
    exit 1
  fi
fi

# ============================================================
# PHASE 0: Phase-accounting backstop (opt-in via --phase-check)
# ============================================================
# Independent, script-side evidence gathering: this NEVER trusts a caller-supplied phase count.
# Accepting one would reproduce the exact fragility being fixed (a caller can pass wrong numbers
# just as easily as a handoff can omit them), so the only caller-supplied decision is the MODE.
#
# Evidence source is the plan file's own `### Phase N: {name} [STATUS]` headings -- the same
# single-line-per-phase contract plan-format.md fixes and update-phase-status.sh already treats
# as authoritative. Deliberately NOT `- [ ]`/`- [x]` checkbox counting: checkboxes are sub-phase
# task items whose granularity is unrelated to phase count, and they also appear in non-phase
# sections (e.g. "Testing & Validation"), so a whole-file checkbox ratio is not a phase signal.
#
# Plan-file resolution reuses update_plan_file()'s existing project_name -> plan_dir ->
# version-ordered-ls chain, so NO new argument is required: task_number (already a required
# positional) is sufficient.
#
# Conclusiveness convention: only "conforming phase headings exist AND at least one is not
# [COMPLETED]" is conclusive evidence of incompleteness. No plan file, no plan dir, or zero
# conforming phase headings is INCONCLUSIVE and always passes through -- deliberately mirroring
# the SKILL-layer gate's own `phases_total == 0` pass-through so the two layers never disagree
# on the meaning of "no data".
PHASE_CHECK_PLAN_FILE=""
PHASE_CHECK_TOTAL=0
PHASE_CHECK_DONE=0

resolve_plan_file_for_phase_check() {
  local project_name padded_num plan_dir plan_file
  project_name=$(jq -r --arg num "$task_number" \
    '.active_projects[] | select(.project_number == ($num | tonumber)) | .project_name' \
    "$STATE_FILE")
  if [[ -z "$project_name" || "$project_name" == "null" ]]; then
    return 0
  fi
  padded_num=$(printf "%03d" "$task_number")
  plan_dir="$PROJECT_ROOT/specs/${padded_num}_${project_name}/plans"
  if [[ ! -d "$plan_dir" ]]; then
    plan_dir="$PROJECT_ROOT/specs/${task_number}_${project_name}/plans"
  fi
  [[ -d "$plan_dir" ]] || return 0
  # Version-ordered selection (not mtime-ordered), the same two-tier rule used by
  # update_plan_file()'s preflight branch, update-plan-status.sh, and update-phase-status.sh.
  plan_file=$(ls "$plan_dir"/[0-9][0-9]_*.md 2>/dev/null | sort | tail -1 || echo "")
  if [[ -z "$plan_file" ]]; then
    plan_file=$(ls "$plan_dir"/*.md 2>/dev/null | sort | tail -1 || echo "")
  fi
  [[ -n "$plan_file" && -f "$plan_file" ]] || return 0
  PHASE_CHECK_PLAN_FILE="$plan_file"
  return 0
}

count_plan_phases() {
  # Sourced from scripts/lib/phase-heading-patterns.sh's PHASE_HEADING_TOTAL_ERE /
  # PHASE_HEADING_DONE_ERE forms rather than re-derived inline -- see that library's header and
  # context/formats/plan-format.md's "Canonical phase-heading shape" subsection. Deliberately
  # migrated from BRE to ERE (`grep -E`) here so one regex family is authoritative repo-wide; the
  # library's BRE aliases remain available as documented compatibility forms only.
  #
  # A heading is counted toward TOTAL only when it matches the exact conforming shape
  # `### Phase <N>: ... [<UPPERCASE STATUS>]` (trailing whitespace tolerated). This is necessary
  # but NOT sufficient for true conformance -- see the non-conforming-heading guard at this
  # function's call site below, which additionally rejects an out-of-enum marker (e.g.
  # `[DESCOPED]`) that still satisfies this bracket shape.
  #
  # The `VAR=$(grep -c ...) || VAR=0` form is required, not cosmetic: `grep -c` exits 1 when it
  # matches nothing (which `set -e` would otherwise treat as fatal), and the tempting
  # `$(grep -c ... || echo 0)` form emits TWO lines ("0" from grep plus "0" from echo).
  PHASE_CHECK_TOTAL=$(grep -cE "$PHASE_HEADING_TOTAL_ERE" \
    "$PHASE_CHECK_PLAN_FILE" 2>/dev/null) || PHASE_CHECK_TOTAL=0
  PHASE_CHECK_DONE=$(grep -cE "$PHASE_HEADING_DONE_ERE" \
    "$PHASE_CHECK_PLAN_FILE" 2>/dev/null) || PHASE_CHECK_DONE=0
}

# The gate runs BEFORE update_state_json below (which now owns its own mutex acquisition via
# state-write.sh), so a refusal costs no mutex acquisition and no jq write. Because PHASE 1
# (state.json flip) and PHASE 3 (update_plan_file's [COMPLETED] stamp)
# are both downstream of this point and both reachable only via this one
# operation=postflight/target_status=implement code path, this single gate blocks both of the
# defect's two effects at once.
#
# `state_is_noop == true` is excluded: a task already at 'completed' replaying postflight has
# nothing left to refuse.
if [[ -n "$PHASE_CHECK" && "$operation" == "postflight" && "$target_status" == "implement" \
      && "$state_is_noop" != "true" ]]; then
  resolve_plan_file_for_phase_check
  PHASE_CHECK_NONCONFORMING=0
  if [[ -n "$PHASE_CHECK_PLAN_FILE" ]]; then
    count_plan_phases
    # D3: a heading that looks like a phase heading but whose number token or status marker
    # falls outside the canonical vocabulary (e.g. `[DESCOPED]`, `3a`) makes the WHOLE count
    # INCONCLUSIVE, never a verdict derived from a partial match -- this is the fix for the
    # `[DESCOPED]` TOTAL-inflation defect: such a heading previously satisfied the TOTAL bracket
    # shape but never DONE, producing a permanent under-100% refusal.
    if has_nonconforming_phase_headings "$PHASE_CHECK_PLAN_FILE"; then
      PHASE_CHECK_NONCONFORMING=1
    fi
  fi

  if [[ -z "$PHASE_CHECK_PLAN_FILE" ]]; then
    echo "[phase-check] Task $task_number: no plan file resolved -- inconclusive, passing through." >&2
  elif [[ "$PHASE_CHECK_NONCONFORMING" -eq 1 ]]; then
    # Distinguishable from the "zero conforming headings" branch below: this plan HAS phase
    # headings, but at least one is non-conforming, so the count is refused rather than trusted.
    warn_nonconforming "$PHASE_CHECK_PLAN_FILE" "update-task-status" || true
    echo "[phase-check] Task $task_number: non-conforming phase heading(s) found in $(basename "$PHASE_CHECK_PLAN_FILE") -- INCONCLUSIVE (this plan HAS phase headings, but at least one falls outside the canonical vocabulary; see the warning above), passing through." >&2
  elif [[ "$PHASE_CHECK_TOTAL" -eq 0 ]]; then
    echo "[phase-check] Task $task_number: no conforming '### Phase N: ... [STATUS]' headings in $(basename "$PHASE_CHECK_PLAN_FILE") -- inconclusive, passing through." >&2
  elif [[ "$PHASE_CHECK_DONE" -ge "$PHASE_CHECK_TOTAL" ]]; then
    echo "[phase-check] Task $task_number: ${PHASE_CHECK_DONE}/${PHASE_CHECK_TOTAL} phases closed (COMPLETED or COMPLETED WITH EXCLUSIONS) in $(basename "$PHASE_CHECK_PLAN_FILE") -- proceeding." >&2
  else
    # Conclusive on-disk evidence of incompleteness.
    if [[ "$DRY_RUN" == "true" ]]; then
      # --dry-run is preview-only and never itself a failure signal, so it always exits 0 and
      # continues previewing the rest of the pipeline even under --phase-check=refuse. This lets
      # a caller preview a refusal without it looking like a script bug in a dry-run harness.
      echo "[dry-run] Phase-check (mode=${PHASE_CHECK}) would block this transition: ${PHASE_CHECK_DONE}/${PHASE_CHECK_TOTAL} phases complete in ${PHASE_CHECK_PLAN_FILE}"
    elif [[ "$PHASE_CHECK" == "refuse" ]]; then
      echo "Error: [phase-check] refusing postflight implement for task $task_number: only ${PHASE_CHECK_DONE}/${PHASE_CHECK_TOTAL} phases are closed (COMPLETED or COMPLETED WITH EXCLUSIONS) in ${PHASE_CHECK_PLAN_FILE}." >&2
      echo "       No state.json write and no plan-file status stamp occurred." >&2
      echo "       Finish the remaining phases, or correct the plan file's phase headings, and re-run." >&2
      exit 4
    else
      echo "WARNING: [phase-check] task $task_number is being marked completed with only ${PHASE_CHECK_DONE}/${PHASE_CHECK_TOTAL} phases closed (COMPLETED or COMPLETED WITH EXCLUSIONS) in ${PHASE_CHECK_PLAN_FILE}." >&2
    fi
  fi
fi

# ============================================================
# PHASE 0.3.5: --allow-planless-direct -- a sanctioned direct-completion transition for a
# planless, never-dispatched task (a task completed directly: no plan artifact, no dispatch,
# nothing in flight). Both preconditions below are checked BY THIS SCRIPT, never trusted from
# the caller, and a failure refuses loudly naming which precondition failed -- no default
# fallback, no degrading to the cooperative signal on a precondition miss. This is an ADDITION
# alongside the operator-only UPDATE_TASK_STATUS_ALLOW_DIRECT escape hatch (PHASE 0.4 below),
# not a replacement for it: that escape hatch stays in place, unchanged, operator-only.
# ============================================================
if [[ "$ALLOW_PLANLESS_DIRECT" == "true" ]]; then
  if [[ "$operation" != "postflight" || "$target_status" != "implement" ]]; then
    echo "Error: --allow-planless-direct is only valid with (operation=postflight and target_status=implement) (got operation='$operation', target_status='$target_status')." >&2
    exit 1
  fi

  _apd_project_name=$(jq -r --arg num "$task_number" \
    '.active_projects[] | select(.project_number == ($num | tonumber)) | .project_name' \
    "$STATE_FILE" 2>/dev/null)
  if [[ -z "$_apd_project_name" || "$_apd_project_name" == "null" ]]; then
    echo "Error: [allow-planless-direct] task $task_number not found in state.json's active_projects -- cannot verify preconditions, refusing." >&2
    exit 8
  fi
  _apd_padded=$(printf "%03d" "$task_number")
  _apd_task_dir="$PROJECT_ROOT/specs/${_apd_padded}_${_apd_project_name}"
  if [[ ! -d "$_apd_task_dir" ]]; then
    _apd_task_dir="$PROJECT_ROOT/specs/${task_number}_${_apd_project_name}"
  fi

  # Precondition (a): no artifacts[] entry of type=="plan" AND no file under plans/.
  _apd_has_plan_artifact=$(jq -r --arg num "$task_number" \
    '[.active_projects[] | select(.project_number == ($num | tonumber)) | (.artifacts // [])[] | select(.type == "plan")] | length > 0' \
    "$STATE_FILE" 2>/dev/null)
  _apd_plan_files_exist=false
  if [[ -d "$_apd_task_dir/plans" ]] && find "$_apd_task_dir/plans" -maxdepth 1 -name '*.md' -print -quit 2>/dev/null | grep -q .; then
    _apd_plan_files_exist=true
  fi
  if [[ "$_apd_has_plan_artifact" == "true" || "$_apd_plan_files_exist" == "true" ]]; then
    echo "Error: [allow-planless-direct] refusing postflight implement for task $task_number: precondition (a) failed -- a plan artifact exists (state.json artifacts[] type=plan: ${_apd_has_plan_artifact}; .md file(s) under ${_apd_task_dir}/plans: ${_apd_plan_files_exist}). --allow-planless-direct is for a planless, never-dispatched task only; no state.json write and no plan-file status stamp occurred." >&2
    exit 8
  fi

  # Precondition (b): the task's durable dispatch_seq_counter is absent or zero -- read through
  # the same orchestrate-loop-guard-init.sh --seed primitive the freshness precheck already uses,
  # never a re-implemented direct read of the guard file.
  _apd_loop_guard_init="$SCRIPT_DIR/orchestrate-loop-guard-init.sh"
  _apd_counter_json=""
  if [[ -f "$_apd_loop_guard_init" ]]; then
    _apd_counter_json=$(bash "$_apd_loop_guard_init" --seed "$_apd_task_dir" 2>/dev/null) || _apd_counter_json=""
  fi
  _apd_dispatch_seq_counter=0
  if [[ -n "$_apd_counter_json" ]] && echo "$_apd_counter_json" | jq empty >/dev/null 2>&1; then
    _apd_dispatch_seq_counter=$(echo "$_apd_counter_json" | jq -r '.dispatch_seq_counter // 0' 2>/dev/null)
    case "$_apd_dispatch_seq_counter" in ''|*[!0-9]*) _apd_dispatch_seq_counter=0 ;; esac
  fi
  if [[ "$_apd_dispatch_seq_counter" -ne 0 ]]; then
    echo "Error: [allow-planless-direct] refusing postflight implement for task $task_number: precondition (b) failed -- dispatch_seq_counter=${_apd_dispatch_seq_counter} is nonzero (at least one dispatch was minted for this task; an implement_direct planless dispatch is excluded by this precondition specifically). --allow-planless-direct is for a never-dispatched task only; no state.json write and no plan-file status stamp occurred." >&2
    exit 8
  fi

  echo "NOTE: [allow-planless-direct] task $task_number: both preconditions held (no plan artifact; dispatch_seq_counter absent/zero) -- admitting this call as the sanctioned direct-completion transition." >&2
  # Self-synthesized, never caller-supplied: the cooperative signal is set HERE, by this script,
  # only after both preconditions above were independently verified -- this is NOT a widening of
  # the lead-call gate's own acceptance criteria, and it never degrades to trusting the flag alone.
  UPDATE_TASK_STATUS_LEAD_CALL=1
fi

# ============================================================
# PHASE 0.4: Lead-call gate on the finalizing postflight:implement write (unconditional, exit 8)
# ============================================================
# The finalizing `postflight <N> implement` write is LEAD-OWNED: it is the call that completes
# an implement-phase task, and a dispatched implementer calling it directly (rather than through
# one of the enumerated lead-side call sites) was observed to complete a task mid-flight with
# phases still open. Refuses UNCONDITIONALLY -- no opt-in flag, same posture as PHASE 0.5/0.6
# below -- unless the caller carries the cooperative signal every legitimate lead-side issuer now
# exports (skill-base.sh's skill_postflight_update(), command-gate-out.sh's two invocations,
# reconcile-task-status.sh's seven invocations, and orchestrator-postflight.sh's Stage 7
# invocation all set `UPDATE_TASK_STATUS_LEAD_CALL=1` as a prefix assignment on this script's own
# invocation), or the operator escape hatch `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` is set.
# `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` is OPERATOR-ONLY, loud rather than silent, following the
# `GUARD_ALLOW_HISTORY_REWRITE=1` precedent in rules/git-workflow.md -- an agent MUST NOT set it;
# the sanctioned in-flight remedy for a dispatched implementer is
# `preflight <N> implement <session_id> --file-scope-add='["path"]'` (the no-status-transition
# scope-widening call PHASE 1's own --file-scope-add widening above provides), never this
# override.
#
# Runs BEFORE any state write and before PHASE 0.5/0.6 below, so a refusal is strictly cheaper
# than the gates it precedes: no mutex acquisition, no jq write, no deploy-freshness lookup, no
# landing-verify subprocess. Writes NOTHING on refusal: no state-write.sh call, no plan-file
# stamp.
#
# task_status_write grant alternative: attempted as a THIRD alternative alongside -- never a
# replacement for -- the two signals above, and never under --dry-run (a dry run must not spend
# a single-use grant). `declare -F` guards against push-grant-lib.sh being unavailable (see this
# file's defensive-sourcing comment above): on that library's absence, this block is a no-op and
# the gate behaves exactly as it did before this grant class existed. On a match, this is treated
# identically to the cooperative `UPDATE_TASK_STATUS_LEAD_CALL=1` signal -- it authorizes THIS
# ONE invocation only. Calls pg_grant_consume_argv_once, not pg_grant_consume_argv directly: the
# process-scoped consume-once/check-many wrapper, so that if PHASE 0.6 below also needs to check
# this same grant later in this same invocation, it gets a memoized pass (PG_CONSUME_ONCE_REUSED=1)
# rather than finding the grant file already deleted-on-use and refusing for an unrelated reason.
# UTS_TSW_CONSUMED_AT (below) records which gate performed the one real consume, so a later
# memo-hit NOTE can name it rather than merely asserting "earlier" with nothing to point at.
if [[ "$operation" == "postflight" && "$target_status" == "implement" \
      && "${UPDATE_TASK_STATUS_LEAD_CALL:-}" != "1" \
      && "${UPDATE_TASK_STATUS_ALLOW_DIRECT:-}" != "1" \
      && "$DRY_RUN" != "true" ]] && declare -F pg_grant_consume_argv_once >/dev/null 2>&1; then
  if pg_grant_consume_argv_once "$UTS_ORIGINAL_ARGV_TEXT" "update-task-status.sh" "task_status_write"; then
    UTS_P04_SHA="$(git rev-parse --short HEAD 2>/dev/null)" || UTS_P04_SHA=""
    if [[ "${PG_CONSUME_ONCE_REUSED:-0}" == "1" ]]; then
      echo "NOTE: [grant-consumed] task_status_write grant was consumed EARLIER IN THIS INVOCATION (${UTS_TSW_CONSUMED_AT:-an earlier gate in this invocation}), not freshly at PHASE 0.4, for task $task_number, HEAD ${UTS_P04_SHA} -- authorizes this one invocation only." >&2
    else
      echo "NOTE: [grant-consumed] task_status_write grant consumed at PHASE 0.4 (lead-call gate) for task $task_number, HEAD ${UTS_P04_SHA} -- authorizes this one invocation only." >&2
      UTS_TSW_CONSUMED_AT="PHASE 0.4 (lead-call gate)"
    fi
    UPDATE_TASK_STATUS_LEAD_CALL=1
  fi
fi

if [[ "$operation" == "postflight" && "$target_status" == "implement" \
      && "${UPDATE_TASK_STATUS_LEAD_CALL:-}" != "1" \
      && "${UPDATE_TASK_STATUS_ALLOW_DIRECT:-}" != "1" ]]; then
  echo "Error: [lead-call-gate] refusing postflight implement for task $task_number: the finalizing postflight:implement write is lead-owned (it completes an implement-phase task) and this invocation did not carry the lead-side signal." >&2
  echo "       No state.json write and no plan-file status stamp occurred." >&2
  echo "       1. Route the write through a legitimate lead-side issuer, which carries UPDATE_TASK_STATUS_LEAD_CALL=1 itself: skill-base.sh's skill_postflight_update(), command-gate-out.sh, or orchestrator-postflight.sh's Stage 7 -- or remedy 2 below, which is also one. Never set the variable directly on your own invocation: an agent doing so is laundering the signal, not carrying it." >&2
  echo "       2. 'bash .claude/scripts/reconcile-task-status.sh $task_number <session_id>' -- reaches a status=implementing task only when a summary artifact already exists for it (its own trigger is 'status=implementing but summary exists, replaying postflight'); it applies its own phase-accounting, deploy-overlap and landing-proof checks before writing. A task with phases closed but no summary written yet is NOT reached by this route." >&2
  echo "       3. A human can type '/please task-status $UTS_ORIGINAL_ARGV_TEXT' to mint a single-use task_status_write grant and have it run for them after one confirmation -- no terminal command of their own, and one grant now covers this whole invocation's gate sequence (PHASE 0.4 and PHASE 0.6). See context/standards/push-consent-relay.md." >&2
  echo "       4. If you are a dispatched implementer that needs to widen file_scope mid-dispatch (admit a path your plan did not name), use the sanctioned no-status-transition call instead: 'preflight $task_number implement <session_id> --file-scope-add=[\"<path>\"]'. That call performs no status transition when the task is already 'implementing'." >&2
  echo "       5. An operator performing a genuinely deliberate manual invocation may set UPDATE_TASK_STATUS_ALLOW_DIRECT=1 -- this escape hatch is OPERATOR-ONLY; an agent MUST NOT set it." >&2
  if [[ -x "$SCRIPT_DIR/system-defect-record.sh" ]]; then
    bash "$SCRIPT_DIR/system-defect-record.sh" \
      --defect-class STATE_SYNC_DIVERGENCE \
      --detecting-site "update-task-status.sh:postflight-implement-lead-call-gate" \
      --message "postflight implement for task $task_number refused: invocation did not carry UPDATE_TASK_STATUS_LEAD_CALL=1" \
      --attributed-path ".claude/scripts/update-task-status.sh" \
      --task "$task_number" --session "$session_id" \
      >/dev/null 2>&1 || true
  fi
  exit 8
fi

# ============================================================
# PHASE 0.5: Postflight completion-deploy gate (unconditional, check-only, exit 6)
# ============================================================
# Refuses the postflight/implement transition when this task's OWN .return-meta.json
# `modified_files` overlap `agent-system/extensions/**` (the directory-prefix rule in
# context/patterns/file-footprint-overlap.md, via scopes_overlap()) AND at least one touched
# extension is PROVABLY stale (scripts/lib/deploy-freshness-lib.sh's
# `deploy_freshness_status`). Unlike --phase-check above, this gate is UNCONDITIONAL -- no
# opt-in flag, always active on postflight/implement -- because "completed" must mean "in
# effect" for every source-store-touching task, not only ones whose caller remembered to opt in.
#
# CHECK-ONLY BY CONTRACT: this block never invokes the deploy/regeneration script or the
# deploy-verification script (their names are deliberately not spelled out literally anywhere
# in this file -- a mechanical `grep -c` for either name is part of this contract's own test
# coverage, see scripts/tests/test-postflight-deploy-gate.sh). The
# actual redeploy trigger lives exclusively at the two already-serialized call sites named in
# context/patterns/regeneration-is-manual-only.md's carve-out (command-gate-out.sh's rc==6
# branch for the single-task path; skill-orchestrate/SKILL.md's Stage MT-3 step 7 inter-cycle
# redeploy checkpoint for the multi-task batch path) --
# never here, where a multi-task batch's parallel per-task implement dispatch would race the
# fail-open specs/.deploy-lock mutex.
#
# Conclusiveness convention (mirrors the --phase-check block's own INCONCLUSIVE-passes-through
# posture): only "overlap AND provably stale" is conclusive evidence this transition must wait.
# Every other case -- no .return-meta.json, no/empty modified_files, no overlap, or freshness
# that cannot be established -- passes through unconditionally. This is the D4-mandated default
# permissive posture: since this gate is unconditional (not opt-in), a hard failure on ANY
# ambiguous or environment-error case would risk blocking completion system-wide.
#
# NOT a task_status_write consume point, deliberately. Unlike PHASE 0.4 (an agent-prohibited
# hatch) and PHASE 0.6 (a doorless gate), this gate's own remedy -- running the deploy/
# regeneration step -- is already agent-reachable through the two serialized call sites named
# above, with no grant needed. Wiring a grant into this gate too would blur the stale-deploy/
# design-gap distinction the privileged-operation grant class exists to draw: a stale deploy is
# a timing/ordering fact a redeploy fixes outright, not a privileged action requiring a human's
# one-time approval. See the task's own research report for the full stale-deploy/design-gap
# separation this decision rests on.
if [[ "$operation" == "postflight" && "$target_status" == "implement" \
      && "$state_is_noop" != "true" ]]; then

  DEPLOY_CHECK_META_FILE=""
  resolve_return_meta_for_deploy_check() {
    local project_name padded_num task_dir_candidate meta_candidate
    project_name=$(jq -r --arg num "$task_number" \
      '.active_projects[] | select(.project_number == ($num | tonumber)) | .project_name' \
      "$STATE_FILE")
    if [[ -z "$project_name" || "$project_name" == "null" ]]; then
      return 0
    fi
    padded_num=$(printf "%03d" "$task_number")
    task_dir_candidate="$PROJECT_ROOT/specs/${padded_num}_${project_name}"
    if [[ ! -d "$task_dir_candidate" ]]; then
      task_dir_candidate="$PROJECT_ROOT/specs/${task_number}_${project_name}"
    fi
    meta_candidate="${task_dir_candidate}/.return-meta.json"
    [[ -f "$meta_candidate" ]] || return 0
    DEPLOY_CHECK_META_FILE="$meta_candidate"
    return 0
  }
  resolve_return_meta_for_deploy_check

  if [[ -z "$DEPLOY_CHECK_META_FILE" ]]; then
    echo "[deploy-check] Task $task_number: no .return-meta.json resolved -- inconclusive, passing through." >&2
  else
    DEPLOY_CHECK_MODIFIED_FILES="$(jq -c '.modified_files // []' "$DEPLOY_CHECK_META_FILE" 2>/dev/null)"
    if [[ -z "$DEPLOY_CHECK_MODIFIED_FILES" || "$DEPLOY_CHECK_MODIFIED_FILES" == "null" ]]; then
      DEPLOY_CHECK_MODIFIED_FILES="[]"
    fi
    DEPLOY_CHECK_MODIFIED_COUNT="$(echo "$DEPLOY_CHECK_MODIFIED_FILES" | jq 'length' 2>/dev/null)"
    [[ "$DEPLOY_CHECK_MODIFIED_COUNT" =~ ^[0-9]+$ ]] || DEPLOY_CHECK_MODIFIED_COUNT=0

    if [[ "$DEPLOY_CHECK_MODIFIED_COUNT" -eq 0 ]]; then
      echo "[deploy-check] Task $task_number: empty or absent modified_files in $(basename "$DEPLOY_CHECK_META_FILE") -- inconclusive, passing through." >&2
    else
      # --- Shared overlap predicate library (deploy-tree-first / source-store-fallback, same
      # resolution pattern as the phase-heading library above). A missing library here is
      # INCONCLUSIVE pass-through (per D4's reasoning applied uniformly across this whole
      # unconditional block), never the loud exit-5 the phase-heading/status-vocabulary
      # libraries use above -- those are pre-existing, always-sourced dependencies; this one is
      # new and local to an unconditional gate that must never system-wide-block on an
      # environment accident.
      OVERLAP_LIB_CANDIDATES=(
        "$PROJECT_ROOT/.claude/scripts/lib/file-scope-overlap.sh"
        "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/file-scope-overlap.sh"
      )
      OVERLAP_LIB=""
      for _ov_candidate in "${OVERLAP_LIB_CANDIDATES[@]}"; do
        if [[ -f "$_ov_candidate" ]]; then
          OVERLAP_LIB="$_ov_candidate"
          break
        fi
      done

      # shellcheck disable=SC1090  # OVERLAP_LIB is resolved at runtime from the candidate list
      # above (source-store vs deployed path); not a constant shellcheck can follow.
      if [[ -z "$OVERLAP_LIB" ]]; then
        echo "[deploy-check] Task $task_number: shared library file-scope-overlap.sh not found -- inconclusive, passing through." >&2
      # `if ! . "$OVERLAP_LIB" ...; then` (not a bare `. "$OVERLAP_LIB"`) is required, not
      # stylistic: file-scope-overlap.sh's own FILE_SCOPE_OVERLAP_JQ_DEFS assignment uses
      # `read -r -d '' ... <<'JQDEFS'`, which returns exit 1 at heredoc EOF even on a fully
      # successful read (a documented bash `read -d ''` quirk) -- under this script's own
      # `set -e`, a bare source would abort the whole script right here. task-lock.sh's own
      # `ensure_file_scope_overlap_lib` sources this same file with the identical
      # `if ! . ... ; then` guard for the identical reason; this mirrors that precedent rather
      # than inventing a new one.
      elif ! . "$OVERLAP_LIB" 2>/dev/null; then
        echo "[deploy-check] Task $task_number: shared library file-scope-overlap.sh failed to source -- inconclusive, passing through." >&2
      else
        DEPLOY_CHECK_OVERLAP_HIT="$(scopes_overlap "$DEPLOY_CHECK_MODIFIED_FILES" '["agent-system/extensions"]')"

        if [[ -z "$DEPLOY_CHECK_OVERLAP_HIT" ]]; then
          echo "[deploy-check] Task $task_number: modified_files do not overlap agent-system/extensions/** -- not applicable, passing through." >&2
        else
          # --- Shared freshness library (same deploy-tree-first / source-store-fallback
          # resolution). Missing here is likewise INCONCLUSIVE pass-through (D4), never exit 5.
          FRESHNESS_LIB_CANDIDATES=(
            "$PROJECT_ROOT/.claude/scripts/lib/deploy-freshness-lib.sh"
            "$PROJECT_ROOT/agent-system/extensions/core/scripts/lib/deploy-freshness-lib.sh"
          )
          DEPLOY_FRESHNESS_LIB=""
          for _df_candidate in "${FRESHNESS_LIB_CANDIDATES[@]}"; do
            if [[ -f "$_df_candidate" ]]; then
              DEPLOY_FRESHNESS_LIB="$_df_candidate"
              break
            fi
          done

          if [[ -z "$DEPLOY_FRESHNESS_LIB" ]]; then
            echo "[deploy-check] Task $task_number: shared library deploy-freshness-lib.sh not found -- inconclusive, passing through." >&2
          else
            # shellcheck disable=SC1090
            . "$DEPLOY_FRESHNESS_LIB"

            # Derive the distinct set of touched extension names from modified_files entries
            # under agent-system/extensions/<name>/... (the 3rd path segment). Stale-wins over
            # cannot-verify over fresh: refuse if ANY touched extension is provably stale;
            # otherwise inconclusive-pass-through if ANY cannot be verified; otherwise proceed.
            DEPLOY_CHECK_EXT_NAMES="$(echo "$DEPLOY_CHECK_MODIFIED_FILES" | jq -r '
              .[] | select(startswith("agent-system/extensions/")) |
              split("/") | .[2]
            ' 2>/dev/null | sort -u)"

            DEPLOY_CHECK_ANY_STALE=""
            DEPLOY_CHECK_ANY_CANNOTVERIFY=""
            while IFS= read -r _ext_name; do
              [[ -n "$_ext_name" ]] || continue
              _ext_status="$(deploy_freshness_status "$PROJECT_ROOT" "$_ext_name")"
              case "$_ext_status" in
                STALE) DEPLOY_CHECK_ANY_STALE="$_ext_name" ;;
                CANNOTVERIFY) DEPLOY_CHECK_ANY_CANNOTVERIFY="$_ext_name" ;;
              esac
            done <<< "$DEPLOY_CHECK_EXT_NAMES"

            if [[ -n "$DEPLOY_CHECK_ANY_STALE" ]]; then
              if [[ "$DRY_RUN" == "true" ]]; then
                echo "[dry-run] Deploy-check would block this transition: extension '${DEPLOY_CHECK_ANY_STALE}' is stale (task $task_number touches ${DEPLOY_CHECK_OVERLAP_HIT})."
              else
                echo "Error: [deploy-check] refusing postflight implement for task $task_number: extension '${DEPLOY_CHECK_ANY_STALE}' is stale relative to its source store (touched path: ${DEPLOY_CHECK_OVERLAP_HIT})." >&2
                echo "       No state.json write and no plan-file status stamp occurred." >&2
                echo "       Remedy: run the deploy/regeneration step (or the picker's [Reload All] / 'Regenerate'), then re-run. See context/patterns/regeneration-is-manual-only.md." >&2
                echo "       $(redeploy_remedy_fragment)" >&2
                exit 6
              fi
            elif [[ -n "$DEPLOY_CHECK_ANY_CANNOTVERIFY" ]]; then
              echo "[deploy-check] Task $task_number: freshness of extension '${DEPLOY_CHECK_ANY_CANNOTVERIFY}' cannot be verified -- inconclusive, passing through." >&2
            else
              echo "[deploy-check] Task $task_number: touched extension(s) verified fresh -- proceeding." >&2
            fi
          fi
        fi
      fi
    fi
  fi
fi

# ============================================================
# PHASE 0.6: Postflight landing gate (unconditional, exit 7)
# ============================================================
# Refuses the postflight/implement transition when scripts/task-landing-verify.sh refuses: HEAD
# is not on the integration branch, no commit there is attributable to the task, a path of the
# task changed after the task's end commit, or work sits in the working tree that no commit
# carries. That script's header states the predicate; this block only wires it ahead of the
# state write. It sits here, and not at any one caller, because this script is the one site
# every completion path reaches -- the cycle postflight, the reconcile promotion, the single-task
# gate-out and the post-deploy checkpoint all end in this call.
#
# On a pass the predicate appends the task's landing proof to the batch record that lists the
# task, under the specs/.commit-lock mutex, which it takes and releases itself before this
# script reaches its own state write below: the commit mutex is never held across the state
# mutex here. Under --dry-run the predicate runs read-only (--check): no proof, no mutex.
#
# Conclusiveness convention, the same as PHASE 0.5's: only the predicate's own refusal codes
# (10 to 13) are conclusive. A predicate script absent beside this one, its usage or environment
# error, and every case it reports as inconclusive itself (not a git work tree, a missing tool,
# a task it cannot bound) pass through with one named line. `state_is_noop == true` is excluded
# as above: a task already at its target status has nothing left to gate.
if [[ "$operation" == "postflight" && "$target_status" == "implement" \
      && "$state_is_noop" != "true" ]]; then
  LANDING_VERIFY_SCRIPT="$SCRIPT_DIR/task-landing-verify.sh"
  if [[ ! -f "$LANDING_VERIFY_SCRIPT" ]]; then
    echo "[landing-check] Task $task_number: task-landing-verify.sh is not present beside this script -- inconclusive, passing through." >&2
  else
    LANDING_VERIFY_ARGS=("$task_number" --session "$session_id")
    if [[ -n "${DEPLOY_CHECK_META_FILE:-}" && -f "${DEPLOY_CHECK_META_FILE:-}" ]]; then
      LANDING_VERIFY_ARGS+=(--modified-files-from "$DEPLOY_CHECK_META_FILE")
    fi
    [[ "$DRY_RUN" == "true" ]] && LANDING_VERIFY_ARGS+=(--check)
    LANDING_VERIFY_RC=0
    bash "$LANDING_VERIFY_SCRIPT" "${LANDING_VERIFY_ARGS[@]}" || LANDING_VERIFY_RC=$?
    case "$LANDING_VERIFY_RC" in
      0) : ;;
      10|11|12|13)
        if [[ "$DRY_RUN" == "true" ]]; then
          echo "[dry-run] Landing-check would block this transition: task-landing-verify.sh refused task $task_number (exit ${LANDING_VERIFY_RC}; see its LANDING-REFUSED line above)."
        else
          # task_status_write grant alternative: attempted ONLY here, AFTER the predicate above
          # has already run to completion and returned a conclusive refusal code -- a grant must
          # never suppress the predicate's own run or its LANDING-REFUSED output, both of which
          # already happened by this point. `declare -F` guards against push-grant-lib.sh being
          # unavailable (no-op, same posture as PHASE 0.4). This gate has no existing hatch at
          # all today -- doorless -- so a grant match here is the first authorized bypass this
          # gate has ever had. Calls pg_grant_consume_argv_once, not pg_grant_consume_argv
          # directly: when PHASE 0.4 above already consumed this exact grant earlier in this
          # same invocation, this call is a memoized check (PG_CONSUME_ONCE_REUSED=1), never a
          # second real spend of a grant file PHASE 0.4 already deleted -- one minted grant
          # clears BOTH gates, spent exactly once.
          UTS_P06_GRANTED=0
          if declare -F pg_grant_consume_argv_once >/dev/null 2>&1 \
            && pg_grant_consume_argv_once "$UTS_ORIGINAL_ARGV_TEXT" "update-task-status.sh" "task_status_write"; then
            UTS_P06_GRANTED=1
          fi
          if [[ "$UTS_P06_GRANTED" -eq 1 ]]; then
            UTS_P06_SHA="$(git rev-parse --short HEAD 2>/dev/null)" || UTS_P06_SHA=""
            if [[ "${PG_CONSUME_ONCE_REUSED:-0}" == "1" ]]; then
              echo "NOTE: [grant-consumed] task_status_write grant was consumed EARLIER IN THIS INVOCATION (${UTS_TSW_CONSUMED_AT:-an earlier gate in this invocation}), not freshly at PHASE 0.6, for task $task_number, HEAD ${UTS_P06_SHA} -- authorizes this one invocation only; task-landing-verify.sh's own refusal (exit ${LANDING_VERIFY_RC}) and its LANDING-REFUSED output above were not suppressed." >&2
            else
              echo "NOTE: [grant-consumed] task_status_write grant consumed at PHASE 0.6 (landing gate) for task $task_number, HEAD ${UTS_P06_SHA} -- authorizes this one invocation only; task-landing-verify.sh's own refusal (exit ${LANDING_VERIFY_RC}) and its LANDING-REFUSED output above were not suppressed." >&2
              UTS_TSW_CONSUMED_AT="PHASE 0.6 (landing gate)"
            fi
          else
            echo "Error: [landing-check] refusing postflight implement for task $task_number: the landing verification refused (task-landing-verify.sh exit ${LANDING_VERIFY_RC}; see its LANDING-REFUSED line above for the check, the path or commit, and the remedy)." >&2
            echo "       No state.json write and no plan-file status stamp occurred." >&2
            echo "       Alternatively, a human can type '/please task-status $UTS_ORIGINAL_ARGV_TEXT' to mint a single-use task_status_write grant that authorizes exactly this invocation -- see context/standards/push-consent-relay.md." >&2
            exit 7
          fi
        fi
        ;;
      *)
        echo "[landing-check] Task $task_number: task-landing-verify.sh exited ${LANDING_VERIFY_RC} -- inconclusive, passing through." >&2
        ;;
    esac
  fi
fi

# ============================================================
# PHASE 1+2 (combined): Update state.json (machine state first) and regenerate TODO.md, both
# via ONE state-write.sh call with --regen-todo so TODO.md regeneration happens INSIDE the same
# critical section as the write that triggered it, rather than as a separate step after release.
# PHASE 1 is skipped (a `.` identity filter is written instead) when state_is_noop -- but PHASE 2
# (TODO.md regen) still runs unconditionally, protected by the SAME mutex a real write would use,
# preserving the pre-existing "self-healing on retry" property (PHASE 3's plan/phase updates
# below re-fire on retry even when state.json itself is already converged).
# ============================================================
# Emits a non-blocking, stderr-only notice when a --file-scope-add merge genuinely widened a
# task's file_scope. Takes the POST-MERGE DELTA (never the raw forwarded list): `unique` means
# most forwarded paths are usually already present, so a notice printing the input would cry
# wolf on every postflight -- worse than silence, because it trains operators to ignore it. A
# zero-length delta prints nothing. Always returns 0 and never touches a variable the caller's
# control flow depends on: this notice must never affect update-task-status.sh's exit status,
# and it must never be printed to stdout (no consumer of this script's stdout exists today, but
# none should ever have to filter this line out).
emit_file_scope_notice() {
  local num="$1" delta_json="$2" delta_len="$3"
  if [[ "$delta_len" -gt 0 ]]; then
    echo "[file-scope] Task ${num}: file_scope widened by ${delta_len} new path(s) via --file-scope-add: ${delta_json} -- proceeding." >&2
  fi
  return 0
}

# Emits a non-blocking, stderr-only notice when a `preflight <N> implement --file-scope-add` call
# did NOT resolve to a status no-op -- i.e. the task was not already `implementing`, so this call
# performed a real status transition in the same write as the file_scope widening (Decision 1:
# the pair is allowed unrestricted rather than restricted to a status no-op, so this notice is
# what keeps the rode-along transition from being silent). Fires only from the real (non-noop)
# write branch, which is the only place a transition can have happened; the no-op branch never
# calls this. Same no-stdout, no-exit-code-effect contract as emit_file_scope_notice() above.
emit_preflight_implement_transition_notice() {
  local num="$1" from_status="$2" to_status="$3"
  echo "NOTICE: Task ${num}: preflight implement --file-scope-add also performed a status transition ('${from_status}' -> '${to_status}') -- this call was not a no-op replay. The widened file_scope rode along in the same write." >&2
  return 0
}

# Emits a non-blocking, stderr-only notice when a --file-scope-remove call genuinely removed one
# or more paths. Takes the INTERSECTION of the requested array and the task's prior file_scope
# (never the raw requested list): a request naming an already-absent path removes nothing, so a
# notice printing the raw input would cry wolf exactly like emit_file_scope_notice() guards
# against on the add side. A zero-length delta prints nothing. Same no-stdout,
# no-exit-code-effect contract as emit_file_scope_notice() above.
emit_file_scope_removal_notice() {
  local num="$1" delta_json="$2" delta_len="$3"
  if [[ "$delta_len" -gt 0 ]]; then
    echo "[file-scope-removed] Task ${num}: file_scope reduced by ${delta_len} path(s) via --file-scope-remove: ${delta_json} -- proceeding." >&2
  fi
  return 0
}

update_state_json() {
  local ts
  ts="$(common_timestamp_iso)"

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "[dry-run] state.json: task $task_number status '$current_state_status' -> '$STATE_STATUS'"
    echo "[dry-run] state.json: last_updated -> '$ts', session_id -> '$session_id'"
    if [[ "$FILE_SCOPE_ADD_LEN" -gt 0 ]]; then
      echo "[dry-run] state.json: file_scope union-merge -> add ${FILE_SCOPE_ADD}"
    fi
    if [[ "$FILE_SCOPE_REMOVE_LEN" -gt 0 ]]; then
      echo "[dry-run] state.json: file_scope set-subtraction -> remove ${FILE_SCOPE_REMOVE} (reason: '${FILE_SCOPE_REMOVE_REASON}')"
      echo "[dry-run] state.json: file_scope_removed append -> one record per genuinely-present removed path"
    fi
    if [[ "$RESEARCH_QUESTIONS_LEN" -gt 0 ]]; then
      echo "[dry-run] state.json: research_questions overwrite -> ${RESEARCH_QUESTIONS}"
    fi
    if [[ "$ROUTE_VERDICT_LEN" -gt 0 ]]; then
      echo "[dry-run] state.json: route_verdict overwrite -> ${ROUTE_VERDICT}; route_verdict_history append (phase=${ROUTE_VERDICT_PHASE}, dispatch_seq=${DISPATCH_SEQ}, disposition=accepted), trimmed to last 10"
    fi
    if [[ "$HOLD_SET" == "true" ]]; then
      echo "[dry-run] state.json: hold_reason -> '${HOLD_REASON}', held_at -> '${ts:0:10}', prior_status -> '${HOLD_PRIOR_STATUS}'"
    fi
    if [[ "$UNHOLD_SET" == "true" ]]; then
      echo "[dry-run] state.json: clearing hold_reason/held_at/prior_status (unhold -> '${STATE_STATUS}')"
    fi
    if [[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]; then
      _depends_current_deps="$(jq -c --arg num "$task_number" \
        '.active_projects[] | select(.project_number == ($num | tonumber)) | (.dependencies // [])' \
        "$STATE_FILE")"
      _depends_resulting_deps="$(jq -c --argjson cur "$_depends_current_deps" --argjson dep "$DEPENDS_ON_ADD" \
        -n '($cur + $dep | unique)')"
      echo "[dry-run] state.json: dependencies union-merge -> ${_depends_current_deps} -> ${_depends_resulting_deps}"
      _depends_current_rationale="$(jq -c --arg num "$task_number" \
        '.active_projects[] | select(.project_number == ($num | tonumber)) | (.dependency_rationale // {})' \
        "$STATE_FILE")"
      _depends_resulting_rationale="$(jq -c --argjson base "$_depends_current_rationale" --argjson dep "$DEPENDS_ON_ADD" \
        -n 'reduce ($dep[] | tostring) as $k ($base; if ($base | has($k)) then . else . + {($k): {"kind": "serialization"}} end)')"
      echo "[dry-run] state.json: dependency_rationale merge (kind: serialization, existing entries preserved) -> ${_depends_current_rationale} -> ${_depends_resulting_rationale}"
    fi
    if [[ -n "$EXTERNAL_PREREQ_SET" ]]; then
      echo "[dry-run] state.json: external_prerequisites overwrite -> ${EXTERNAL_PREREQ_SET}"
    fi
    if [[ "$EXTERNAL_PREREQ_CLEAR" == "true" ]]; then
      echo "[dry-run] state.json: external_prerequisites cleared (key deleted, never written as null or [])"
    fi
    echo "[dry-run] TODO.md: regenerate from state.json via generate-todo.sh"
    return 0
  fi

  # Pre-write delta computation for the notice emitted below: compares the forwarded array
  # against the task's CURRENT file_scope (the same keyed jq lookup shape the --depends-on-add
  # dry-run preview above uses) to isolate the genuinely new paths. Computed ONCE here, ahead of
  # the state_is_noop branch, so both write sites below share the same delta rather than each
  # recomputing it. A stale pre-read can only ever UNDERCOUNT a concurrent widening -- the merge
  # itself is additive-only inside state-write.sh's own mutex, so this can never turn a real
  # change into a false "nothing changed" report, only (rarely) miss a race it did not cause.
  local _file_scope_delta_json="[]" _file_scope_delta_len=0
  if [[ "$FILE_SCOPE_ADD_LEN" -gt 0 ]]; then
    local _file_scope_current
    _file_scope_current="$(jq -c --arg num "$task_number" \
      '.active_projects[] | select(.project_number == ($num | tonumber)) | (.file_scope // [])' \
      "$STATE_FILE")"
    _file_scope_delta_json="$(jq -c --argjson cur "$_file_scope_current" --argjson add "$FILE_SCOPE_ADD" \
      -n '($add - $cur | unique)')"
    _file_scope_delta_len="$(echo "$_file_scope_delta_json" | jq 'length')"
  fi

  # Same pre-write delta computation shape as --file-scope-add's above, mirrored for the
  # subtractive sibling flag: isolates the INTERSECTION of the requested removal array and the
  # task's CURRENT file_scope (the paths genuinely present and therefore genuinely about to be
  # removed) ahead of the state_is_noop branch, so both write sites below share one computation.
  # Also assembles the append-only audit record array for those same genuinely-present paths --
  # a request naming an already-absent path produces neither a notice nor a record, which is
  # what makes a repeated identical removal call idempotent on both `file_scope` and
  # `file_scope_removed`.
  local _file_scope_removal_delta_json="[]" _file_scope_removal_delta_len=0 _file_scope_removal_records_json="[]"
  if [[ "$FILE_SCOPE_REMOVE_LEN" -gt 0 ]]; then
    local _file_scope_current_for_remove
    _file_scope_current_for_remove="$(jq -c --arg num "$task_number" \
      '.active_projects[] | select(.project_number == ($num | tonumber)) | (.file_scope // [])' \
      "$STATE_FILE")"
    _file_scope_removal_delta_json="$(jq -c --argjson cur "$_file_scope_current_for_remove" --argjson remove "$FILE_SCOPE_REMOVE" \
      -n '($remove - ($remove - $cur) | unique)')"
    _file_scope_removal_delta_len="$(echo "$_file_scope_removal_delta_json" | jq 'length')"
    _file_scope_removal_records_json="$(jq -c -n --argjson paths "$_file_scope_removal_delta_json" \
      --arg reason "$FILE_SCOPE_REMOVE_REASON" --arg session_id "$session_id" --arg removed_at "$ts" \
      --argjson dispatch_seq "${DISPATCH_SEQ:-null}" \
      '[ $paths[] | {path: ., reason: $reason, session_id: $session_id, dispatch_seq: $dispatch_seq, removed_at: $removed_at} ]')"
  fi

  if [[ "$state_is_noop" == "true" ]]; then
    # RECURRENCE GUARD: every conditional state-write.sh call in this branch that carries a
    # caller-requested mutation MUST, on failure, print a named `Error:` line stating which
    # mutation did not land and `exit 2` directly -- never fall through to the branch's own
    # `return 0` below, which would make the write's failure indistinguishable (in both exit
    # status and final stdout line) from its success. The discriminator for a NEW site added
    # here: a swallowed failure (`Warning: ... (non-fatal)`, no exit) is acceptable ONLY where
    # the failed thing is not what the caller asked for (see the two out-of-scope `non-fatal`
    # sites outside this branch -- the plan-file update and the deploy_pending marker clear --
    # which are genuinely advisory side effects, not the caller's requested mutation). Every
    # site below carries a caller-requested mutation, so every site follows the named-Error-
    # then-exit-2 shape, not the swallow shape.
    #
    # Preserves the original guard exactly: the workflow-active marker write below is scoped to
    # the REAL (non-noop) write path only, matching pre-conversion behavior byte-for-byte -- a
    # noop preflight replay does not refresh the marker. A pending --file-scope-add still rides
    # along even on a status no-op (e.g. a research postflight re-run against an already
    # "researched" task proposing further paths) -- status is unaffected either way, so this
    # merge is independent of the noop/real-write branch.
    if [[ "$FILE_SCOPE_ADD_LEN" -gt 0 ]]; then
      if "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope) |= ((. // []) + $add | unique)' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --argjson add "$FILE_SCOPE_ADD" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}"; then
        emit_file_scope_notice "$task_number" "$_file_scope_delta_json" "$_file_scope_delta_len"
      else
        echo "Warning: state-write.sh failed during no-op file_scope merge (non-fatal)" >&2
        echo "Error: task $task_number: file_scope merge did not land (state-write.sh failed)" >&2
        exit 2
      fi
    elif [[ "$FILE_SCOPE_REMOVE_LEN" -gt 0 ]]; then
      # Mirrors the file_scope add no-op branch exactly, but subtracts rather than unions and
      # additionally appends the mandatory, append-only audit record for every genuinely-present
      # removed path (computed once above as _file_scope_removal_records_json) -- never pruned or
      # overwritten, same "a removal without that record is refused" guarantee as the real-write
      # branch below.
      if "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope) |= ((. // []) - $remove)
         | (.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope_removed) |= ((. // []) + $records)' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --argjson remove "$FILE_SCOPE_REMOVE" \
        --argjson records "$_file_scope_removal_records_json" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}"; then
        emit_file_scope_removal_notice "$task_number" "$_file_scope_removal_delta_json" "$_file_scope_removal_delta_len"
      else
        echo "Warning: state-write.sh failed during no-op file_scope removal (non-fatal)" >&2
        echo "Error: task $task_number: file_scope removal did not land (state-write.sh failed)" >&2
        exit 2
      fi
    elif [[ "$RESEARCH_QUESTIONS_LEN" -gt 0 || "$ROUTE_VERDICT_LEN" -gt 0 ]]; then
      # COMBINED branch, unlike every other branch in this chain: research_questions and
      # route_verdict are NOT mutually exclusive by the flags' own restrictions -- the
      # needs_research arm legitimately carries BOTH on the same call (a planner declining to
      # plan can also propose a route verdict on the same .return-meta.json). Composing them
      # into one filter/args pair, conditionally, is what keeps this a single state-write.sh
      # invocation rather than two separate writes (never a second write, per this function's
      # own contract). research_questions is OVERWRITE (`= $rq`) -- a status no-op (e.g. a
      # needs_research postflight re-run against a task already at 'researching') still fully
      # replaces the question list. route_verdict is likewise OVERWRITTEN while
      # route_verdict_history is APPENDED-AND-TRIMMED (last 10) -- disposition is the CONSTANT
      # "accepted" -- see that flag's own header comment for why a "refused" disposition is
      # never reachable here.
      _noop_rq_filter='.'
      _noop_rq_args=(--session-id "$session_id" --arg num "$task_number")
      if [[ "$RESEARCH_QUESTIONS_LEN" -gt 0 ]]; then
        _noop_rq_filter="$_noop_rq_filter"' | (.active_projects[] | select(.project_number == ($num | tonumber)) | .research_questions) = $rq'
        _noop_rq_args+=(--argjson rq "$RESEARCH_QUESTIONS")
      fi
      if [[ "$ROUTE_VERDICT_LEN" -gt 0 ]]; then
        _rv_hist_entry="$(jq -n --arg verdict "$_rv_verdict" --arg phase "$ROUTE_VERDICT_PHASE" \
          --argjson dispatch_seq "$DISPATCH_SEQ" --arg timestamp "$ts" --arg disposition "accepted" \
          '{verdict: $verdict, phase: $phase, dispatch_seq: $dispatch_seq, timestamp: $timestamp, disposition: $disposition}')"
        _noop_rq_filter="$_noop_rq_filter"' | (.active_projects[] | select(.project_number == ($num | tonumber)) | .route_verdict) = $rv
          | (.active_projects[] | select(.project_number == ($num | tonumber)) | .route_verdict_history) |= ((. // []) + [$hist] | .[-10:])'
        _noop_rq_args+=(--argjson rv "$ROUTE_VERDICT" --argjson hist "$_rv_hist_entry")
      fi
      "$SCRIPT_DIR/state-write.sh" \
        "$_noop_rq_filter" \
        "${_noop_rq_args[@]}" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op research_questions/route_verdict write (non-fatal)" >&2
        echo "Error: task $task_number: research_questions/route_verdict write did not land (state-write.sh failed)" >&2
        exit 2
      }
    elif [[ "$HOLD_SET" == "true" ]]; then
      # Reached only when the task was ALREADY held (STATE_STATUS="hold" == current_state_status
      # made this a status no-op) -- i.e. this preflight:hold call is updating an existing hold's
      # reason, not setting a fresh one. prior_status was already resolved as the EXISTING
      # recorded value above (never overwritten with "hold" itself).
      "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber)) | .hold_reason) = $hold_reason
         | (.active_projects[] | select(.project_number == ($num | tonumber)) | .held_at) = $held_at
         | (.active_projects[] | select(.project_number == ($num | tonumber)) | .prior_status) = $prior_status' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --arg hold_reason "$HOLD_REASON" \
        --arg held_at "${ts:0:10}" \
        --arg prior_status "$HOLD_PRIOR_STATUS" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op hold-reason update (non-fatal)" >&2
        echo "Error: task $task_number: hold-reason update did not land (state-write.sh failed)" >&2
        exit 2
      }
    elif [[ "$BLOCKED_CAUSE_SET" == "true" ]]; then
      # Reached when the task is ALREADY persisted `blocked` (the exact, expected shape for the
      # needs_human charge site, whose own classification requires status=="blocked" with empty
      # dependencies[] in the first place -- without this arm, the structured cause could never
      # be written for that case at all, since the real-write branch above is unreachable on a
      # status no-op). OVERWRITE (`= {...}`, not merge): a blocked_cause write always states the
      # current cause in full, never accreting fields from a stale prior cause.
      "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber)) | .blocked_cause) = {kind: $bc_kind, detail: $bc_detail}' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --arg bc_kind "$BLOCKED_CAUSE_KIND" \
        --arg bc_detail "$BLOCKED_CAUSE_DETAIL" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op blocked_cause update (non-fatal)" >&2
        echo "Error: task $task_number: blocked_cause update did not land (state-write.sh failed)" >&2
        exit 2
      }
    elif [[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]; then
      # Mirrors the file_scope no-op branch's union-merge shape exactly (`unique`, not overwrite)
      # -- a repeated call with the same predecessor array is therefore a byte-for-byte no-op,
      # which is what makes this primitive idempotent. The write-time cycle refusal above has
      # already run and exited before this point if the candidate edge would close a cycle, so
      # reaching here means the edge is cycle-safe.
      #
      # This flag IS the serializing-edge primitive by its own documented contract (see the
      # flag's own header-comment section), so it also records dependency_rationale[pred] =
      # {"kind": "serialization"} for every predecessor it adds -- a CONSTANT, never a caller
      # argument, because this flag carries no path by which a caller could name a consumed
      # artifact. See context/patterns/dependency-edge-rationale.md for the full
      # semantic/serialization vocabulary; a semantic edge is filed elsewhere, never through this
      # flag. An existing dependency_rationale entry for a given predecessor is preserved rather
      # than overwritten, so the merge stays idempotent exactly like the dependencies union-merge
      # above, and never clobbers a semantic label a different site already recorded for the same
      # predecessor.
      "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber))) |= (
            .dependencies |= ((. // []) + $dep | unique)
          | ((.dependency_rationale // {}) as $base
             | .dependency_rationale = reduce ($dep[] | tostring) as $k
                 ($base; if ($base | has($k)) then . else . + {($k): {"kind": "serialization"}} end))
         )' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --argjson dep "$DEPENDS_ON_ADD" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op dependencies merge (non-fatal)" >&2
        echo "Error: task $task_number: dependencies merge did not land (state-write.sh failed)" >&2
        exit 2
      }
    elif [[ -n "$EXTERNAL_PREREQ_SET" ]]; then
      # Wholesale OVERWRITE (`= $ep`, not merge) -- a set call always states the full declared
      # list, never accreting entries from a stale prior value. Mutually exclusive with
      # EXTERNAL_PREREQ_CLEAR by the earlier validation, so only one of this arm / the next arm
      # is ever reached.
      "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber)) | .external_prerequisites) = $ep' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --argjson ep "$EXTERNAL_PREREQ_SET" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op external_prerequisites set (non-fatal)" >&2
        echo "Error: task $task_number: external_prerequisites set did not land (state-write.sh failed)" >&2
        exit 2
      }
    elif [[ "$EXTERNAL_PREREQ_CLEAR" == "true" ]]; then
      # `del(...)` -- removes the key entirely, never writes a literal null or [] in its place
      # (this flag's own header-comment section's documented contract). Clearing an
      # already-absent key is itself a byte-for-byte no-op on that key, so a repeated clear call
      # is idempotent.
      "$SCRIPT_DIR/state-write.sh" \
        '(.active_projects[] | select(.project_number == ($num | tonumber))) |= del(.external_prerequisites)' \
        --session-id "$session_id" \
        --arg num "$task_number" \
        --state-file "$STATE_FILE" \
        "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op external_prerequisites clear (non-fatal)" >&2
        echo "Error: task $task_number: external_prerequisites clear did not land (state-write.sh failed)" >&2
        exit 2
      }
    else
      "$SCRIPT_DIR/state-write.sh" '.' --session-id "$session_id" --state-file "$STATE_FILE" "${REGEN_TODO_ARGS[@]}" || {
        echo "Warning: state-write.sh failed during no-op TODO.md regen (non-fatal)" >&2
        echo "Error: task $task_number: TODO.md regen did not land (state-write.sh failed)" >&2
        exit 2
      }
    fi
    return 0
  fi

  # Write workflow-active marker on preflight so the Stop hook can suppress mid-workflow fires
  # (a plain file write, unrelated to the specs/state.json mutex).
  #
  # Per-session form: suffixed by Claude Code's OWN native session UUID
  # ($CLAUDE_CODE_SESSION_ID, exported into every Bash tool invocation -- the SAME id space
  # hook stdin's top-level `.session_id` field carries, captured as CC_SESSION_ID by every
  # consumer hook; see events-log-lifecycle.sh's header comment for the two-id-spaces
  # explanation). This is a DIFFERENT id space from this script's own `$session_id` positional
  # argument (the agent-system `sess_...` id, finer-grained -- regenerated per command
  # invocation within one Claude Code session), which is why the marker is keyed by the native
  # UUID rather than by `$session_id`: one Claude Code session's Stop-hook lifecycle spans
  # potentially several agent-system sessions, and the marker exists to answer "is THIS Claude
  # Code session mid-workflow", not "is this one command invocation mid-workflow". Falls back to
  # the agent-system `$session_id` when the native UUID is unavailable (e.g. a manual/test
  # invocation outside Claude Code), so the marker is always still per-invocation-unique rather
  # than silently reverting to the old shared fixed path.
  if [[ "$operation" == "preflight" ]]; then
    local marker_session_key="${CLAUDE_CODE_SESSION_ID:-$session_id}"
    mkdir -p "$SCRIPT_DIR/../tmp"
    echo "$task_number $(common_timestamp_iso)" > "$SCRIPT_DIR/../tmp/workflow-active-${marker_session_key}"
  fi

  # The --file-scope-add union-merge rides along inside this SAME state-write.sh invocation's jq
  # filter, scoped to the matching active_projects[] entry -- never a second write. Only a
  # genuinely non-empty array extends the filter; an absent flag or an empty array leaves the
  # base filter untouched (see FILE_SCOPE_ADD_LEN's byte-for-byte no-op comment above).
  local jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid
    }'
  local jq_args=(
    --session-id "$session_id"
    --arg num "$task_number"
    --arg status "$STATE_STATUS"
    --arg ts "$ts"
    --arg sid "$session_id"
  )

  if [[ "$FILE_SCOPE_ADD_LEN" -gt 0 ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid
    } | (.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope) |= ((. // []) + $add | unique)'
    jq_args+=(--argjson add "$FILE_SCOPE_ADD")
  fi

  # The --file-scope-remove set-subtraction rides along the same way, mutually exclusive with
  # the --file-scope-add clause above (refused combined by validation) and with every other
  # clause below by their own operation/target_status restrictions. Also appends the mandatory
  # append-only audit record for every genuinely-present removed path -- computed once above as
  # _file_scope_removal_records_json, shared with the no-op branch.
  if [[ "$FILE_SCOPE_REMOVE_LEN" -gt 0 ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid
    } | (.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope) |= ((. // []) - $remove)
      | (.active_projects[] | select(.project_number == ($num | tonumber)) | .file_scope_removed) |= ((. // []) + $records)'
    jq_args+=(--argjson remove "$FILE_SCOPE_REMOVE" --argjson records "$_file_scope_removal_records_json")
  fi

  # The --research-questions overwrite rides along the same way, mutually exclusive with the
  # file_scope clause above by the flags' own operation/target_status restrictions (never both
  # non-zero on the same invocation). OVERWRITE (`= $rq`), not union-merge -- see the flag's own
  # header comment for why.
  if [[ "$RESEARCH_QUESTIONS_LEN" -gt 0 ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid
    } | (.active_projects[] | select(.project_number == ($num | tonumber)) | .research_questions) = $rq'
    jq_args+=(--argjson rq "$RESEARCH_QUESTIONS")
  fi

  # The --route-verdict overwrite-plus-append rides along too, but UNLIKE every clause above,
  # it is NOT mutually exclusive with --research-questions: the needs_research arm legitimately
  # carries BOTH on the same call (a planner declining to plan can also propose a route verdict
  # on the same .return-meta.json). This clause therefore APPENDS onto whatever $jq_filter
  # already is (the base status-only filter, or the base plus the research_questions clause
  # just above) via " | ", rather than wholesale-reassigning it the way the mutually-exclusive
  # clauses above do -- reassigning here would silently discard a just-added research_questions
  # clause. OVERWRITE for route_verdict (`= $rv`, exactly as research_questions is overwritten),
  # APPEND-AND-TRIM for route_verdict_history (`|=`, last 10 entries) -- see this flag's own
  # header comment for the full THE WRITE narrative. $rv_hist is assembled from this call's own
  # PHASE DERIVATION, --dispatch-seq, $ts (the same timestamp this call already computes for
  # last_updated), and the CONSTANT disposition "accepted".
  if [[ "$ROUTE_VERDICT_LEN" -gt 0 ]]; then
    _rv_hist_entry="$(jq -n --arg verdict "$_rv_verdict" --arg phase "$ROUTE_VERDICT_PHASE" \
      --argjson dispatch_seq "$DISPATCH_SEQ" --arg timestamp "$ts" --arg disposition "accepted" \
      '{verdict: $verdict, phase: $phase, dispatch_seq: $dispatch_seq, timestamp: $timestamp, disposition: $disposition}')"
    jq_filter="$jq_filter"' | (.active_projects[] | select(.project_number == ($num | tonumber)) | .route_verdict) = $rv
      | (.active_projects[] | select(.project_number == ($num | tonumber)) | .route_verdict_history) |= ((. // []) + [$hist] | .[-10:])'
    jq_args+=(--argjson rv "$ROUTE_VERDICT" --argjson hist "$_rv_hist_entry")
  fi

  # preflight:hold -- sets the three new fields in the SAME state-write.sh invocation as the
  # status write (never a second write). Mutually exclusive with FILE_SCOPE_ADD/RESEARCH_QUESTIONS
  # above by the flags' own operation/target_status restrictions.
  if [[ "$HOLD_SET" == "true" ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid,
      hold_reason: $hold_reason,
      held_at: $held_at,
      prior_status: $prior_status
    }'
    jq_args+=(--arg hold_reason "$HOLD_REASON" --arg held_at "${ts:0:10}" --arg prior_status "$HOLD_PRIOR_STATUS")
  fi

  # postflight:blocked --blocked-cause-kind/--blocked-cause-detail -- sets the structured cause
  # field in the SAME state-write.sh invocation as the status write (never a second write).
  # Mutually exclusive with FILE_SCOPE_ADD/RESEARCH_QUESTIONS/HOLD_SET by the flags' own
  # operation/target_status restrictions (postflight:blocked can never also be preflight:hold or
  # carry --file-scope-add, which is restricted to postflight research/plan/implement or
  # preflight:implement).
  if [[ "$BLOCKED_CAUSE_SET" == "true" ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= . + {
      status: $status,
      last_updated: $ts,
      session_id: $sid,
      blocked_cause: {kind: $bc_kind, detail: $bc_detail}
    }'
    jq_args+=(--arg bc_kind "$BLOCKED_CAUSE_KIND" --arg bc_detail "$BLOCKED_CAUSE_DETAIL")
  fi

  # preflight:unhold -- restores STATE_STATUS (resolved to the recorded prior_status above, ahead
  # of map_status()) and clears the three hold fields via del(...) -- field OMISSION, not nulling,
  # matching this codebase's convention for present-only-in-one-state fields (completion_summary).
  if [[ "$UNHOLD_SET" == "true" ]]; then
    jq_filter='(.active_projects[] | select(.project_number == ($num | tonumber))) |= (. + {
      status: $status,
      last_updated: $ts,
      session_id: $sid
    } | del(.hold_reason, .held_at, .prior_status))'
  fi

  if ! "$SCRIPT_DIR/state-write.sh" \
    "$jq_filter" \
    "${jq_args[@]}" \
    --state-file "$STATE_FILE" \
    "${REGEN_TODO_ARGS[@]}"; then
    return 1
  fi

  # Fires only when FILE_SCOPE_ADD_LEN was non-zero on THIS invocation (the only way
  # _file_scope_delta_len can be non-zero); the helper itself stays silent otherwise, so this
  # call is a no-op for every other target_status/operation combination riding this same
  # closing state-write.sh call (research_questions, hold, unhold, depends-on-add).
  emit_file_scope_notice "$task_number" "$_file_scope_delta_json" "$_file_scope_delta_len"

  # Mirrors the call above for the subtractive sibling flag -- fires only when
  # FILE_SCOPE_REMOVE_LEN was non-zero on THIS invocation; silent otherwise.
  emit_file_scope_removal_notice "$task_number" "$_file_scope_removal_delta_json" "$_file_scope_removal_delta_len"

  # Decision 1's non-no-op NOTICE: only reachable here (the real write branch), only for the
  # preflight:implement + --file-scope-add pair, and only because reaching this function body at
  # all already means state_is_noop was false (the no-op branch returns earlier and never calls
  # this function).
  if [[ "$operation" == "preflight" && "$target_status" == "implement" && "$FILE_SCOPE_ADD_LEN" -gt 0 ]]; then
    emit_preflight_implement_transition_notice "$task_number" "$current_state_status" "$STATE_STATUS"
  fi
}

if ! update_state_json; then
  echo "Error: failed to update state.json for task $task_number" >&2
  exit 2
fi

# ============================================================
# PHASE 3: Plan file status (optional, implement only)
# ============================================================
update_plan_file() {
  # This guard is the sole bound on every plan-file side effect below: research and plan
  # operations never reach the plan-level [STATUS] write, because target_status is never
  # "implement" for those operations. This function no longer touches any per-phase marker
  # (no "first NOT STARTED phase" convenience) -- the dispatched implementation agent owns
  # every per-phase [IN PROGRESS]/[COMPLETED] transition directly, via its own explicit
  # phase-status calls. Only update plan file for implement operations.
  if [[ "$target_status" != "implement" ]]; then
    return 0
  fi

  # --allow-planless-direct's own precondition (a) already PROVED no plan artifact exists for
  # this task (no artifacts[] entry of type=="plan" and no file under plans/) before this
  # function is ever reached -- calling update-plan-status.sh here would only rediscover that
  # same absence as a "No plan file found" exit 1, which the postflight branch below treats as
  # FATAL (exit 3). Skip the plan-file stamp entirely for this path: there is nothing to stamp.
  if [[ "$ALLOW_PLANLESS_DIRECT" == "true" ]]; then
    echo "NOTE: [allow-planless-direct] task $task_number: skipping the plan-file [COMPLETED] stamp -- precondition (a) already proved no plan file exists for this task." >&2
    return 0
  fi

  local plan_status
  case "$operation" in
    preflight)  plan_status="IMPLEMENTING" ;;
    postflight) plan_status="COMPLETED" ;;
  esac

  # Look up project_name from state.json
  local project_name
  project_name=$(jq -r --arg num "$task_number" \
    '.active_projects[] | select(.project_number == ($num | tonumber)) | .project_name' \
    "$STATE_FILE")

  if [[ -z "$project_name" || "$project_name" == "null" ]]; then
    echo "Warning: could not determine project_name for task $task_number" >&2
    return 0
  fi

  # A dispatched task on an accepted implement_direct route verdict is planless by design, so
  # there is nothing to stamp. The verdict alone is not enough: a plan artifact recorded in
  # state.json, or any plan file on disk, means a plan DOES exist, and a failure to stamp it must
  # still reach the fatal branch below.
  local planless_direct
  planless_direct=$(jq -r --arg num "$task_number" \
    '.active_projects[] | select(.project_number == ($num | tonumber)) | (.route_verdict.verdict? == "implement_direct")
       and ([(.artifacts // [])[] | select(.type == "plan")] | length == 0)' \
    "$STATE_FILE" 2>/dev/null) || planless_direct=false
  if [[ "$planless_direct" == "true" ]]; then
    local padded_number plan_candidate
    padded_number=$(printf "%03d" "$task_number")
    for plan_candidate in "$PROJECT_ROOT/specs/${padded_number}_${project_name}/plans"/*.md \
                          "$PROJECT_ROOT/specs/${task_number}_${project_name}/plans"/*.md; do
      if [[ -e "$plan_candidate" ]]; then
        planless_direct=false
        break
      fi
    done
  fi
  if [[ "$planless_direct" == "true" ]]; then
    echo "NOTE: [planless-dispatch] task $task_number: skipping the plan-file [$plan_status] stamp -- its route verdict is implement_direct and no plan artifact or plan file exists." >&2
    return 0
  fi

  local plan_script="$SCRIPT_DIR/update-plan-status.sh"
  if [[ ! -x "$plan_script" ]]; then
    echo "Warning: update-plan-status.sh not found or not executable" >&2
    return 0
  fi

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "[dry-run] Plan file: status -> [$plan_status] (via update-plan-status.sh)"
    return 0
  fi

  # Call existing script. It is already fail-loud on its own diagnostic ("Failed to update
  # status in $plan_file"); do not discard its stderr here. Branch fatal-vs-warn on operation:
  # a failed [COMPLETED] write on implement postflight leaves state.json and the plan file in
  # permanent, externally-invisible disagreement -- generate-todo.sh reads only state.json,
  # never plan files, so no other surface reveals the divergence -- making that path fatal. A
  # failed [IMPLEMENTING] write on preflight is advisory (work is starting either way), so it
  # stays a non-fatal warning.
  cd "$PROJECT_ROOT"
  if ! "$plan_script" "$task_number" "$project_name" "$plan_status"; then
    if [[ "$operation" == "postflight" ]]; then
      echo "Error: failed to update plan file status to [$plan_status] for task $task_number." >&2
      echo "       state.json was already written to '$STATE_STATUS'; this is retryable -- the" >&2
      echo "       state.json write is idempotent and will no-op on retry, while the plan/phase" >&2
      echo "       updates below re-fire until they converge." >&2
      exit 3
    else
      echo "Warning: plan file update failed (non-fatal)" >&2
      echo "         Task $task_number ($project_name): the line-numbered diagnostic from" >&2
      echo "         update-plan-status.sh above names the malformed plan-level Status line." >&2
      echo "         This is the leading indicator of a fatal failure at implement postflight" >&2
      echo "         (exit 3) if the plan file is not fixed before then." >&2
    fi
  fi
}

# state.json write + TODO.md regen already happened together, inside state-write.sh's own
# mutex-guarded critical section, via the single update_state_json call above. PHASE 3's
# plan-file update below is explicitly outside that critical section -- it does not touch
# state.json or TODO.md.

# Execute plan file update
update_plan_file

# ============================================================
# PHASE 4: Clear the deploy_pending marker at the completion chokepoint
# ============================================================
# skill-base.sh's skill_postflight_update sets `deploy_pending` / `deploy_pending_reason` on
# this task's OWN .return-meta.json when PHASE 0.5 above refuses with exit 6. Nothing ever
# cleared it, which left the identical-dispatch streak-freeze (orchestrate-cycle-plan.sh)
# permanently armed for any task that was ever deploy-pending, even long after the extension
# became fresh again. This is the single chokepoint for clearing it: both the ordinary
# `skill_postflight_update` path (skill-base.sh) and `reconcile-task-status.sh`'s direct
# `update-task-status.sh postflight <n> implement <sid>` call funnel through this same script,
# so clearing it here covers both callers without either needing its own copy. Only fires once
# the completion write for this exact transition (postflight/implement, non-noop, non-dry-run)
# has already succeeded -- by this point in the script, PHASE 0.5's exit 6 (stale extension) and
# update_state_json's/update_plan_file's own fatal exits have already returned control here, so
# reaching this line means the write went through. A noop replay (state_is_noop == true, e.g. a
# retry against an already-completed task) skips this: PHASE 0.5 does not run on that path
# either, so DEPLOY_CHECK_META_FILE is never resolved, and the marker (if any) was already
# cleared by the original successful write.
if [[ "$operation" == "postflight" && "$target_status" == "implement" \
      && "$state_is_noop" != "true" && "$DRY_RUN" != "true" ]]; then
  if [[ -n "${DEPLOY_CHECK_META_FILE:-}" ]]; then
    _dp_clear_tmp="$(mktemp)"
    if jq 'del(.deploy_pending, .deploy_pending_reason)' "$DEPLOY_CHECK_META_FILE" > "$_dp_clear_tmp" 2>/dev/null; then
      mv "$_dp_clear_tmp" "$DEPLOY_CHECK_META_FILE"
    else
      rm -f "$_dp_clear_tmp" 2>/dev/null
      echo "WARNING: [deploy-check] failed to clear deploy_pending marker in $(basename "$DEPLOY_CHECK_META_FILE") for task $task_number (non-fatal)" >&2
    fi
  fi
fi

if [[ "$DRY_RUN" != "true" ]]; then
  if [[ "$state_is_noop" == "true" ]]; then
    echo "OK: task $task_number state.json already at '$STATE_STATUS' (no-op); plan/phase updates re-applied"
  else
    echo "OK: task $task_number status -> $STATE_STATUS"
  fi
fi

exit 0
