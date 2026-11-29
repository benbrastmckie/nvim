# Research Report: Emit Deploy-Ordering Instruction in Implement Dispatch Body

**Task**: 520 - Emit deploy-ordering instruction in implement dispatch body
**Started**: 2026-11-27T17:29:49Z
**Completed**: 2026-11-27T17:34:46Z
**Effort**: small (single-function addition + one new test group)
**Dependencies**: None blocking. Overlapping-but-non-blocking file territory on
`orchestrate-build-dispatch.sh` with open tasks tracked elsewhere (see Risks & Mitigations).
**Sources/Inputs**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (full read of the
  implement-phase branch and the final composition block)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` (Groups 17-19)
- `agent-system/extensions/core/scripts/update-task-status.sh` (PHASE 0.5 completion-deploy gate,
  exit 6)
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (deploy-pending-refusal
  handling)
- `agent-system/extensions/core/agents/general-implementation-agent.md`
- `agent-system/extensions/core/context/standards/source-store-deploy-boundary-narrative.md`
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md`
- `specs/archive/487_identical_dispatch_halt_despite_phase_progress/` (plan, summary, issue log)
  — the sibling record cited in the dispatch's addendum
**Artifacts**:
- This report: `specs/520_emit_deploy_ordering_in_implement_dispatch_body/reports/01_deploy-ordering-instruction.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and precisely located: `orchestrate-build-dispatch.sh`'s implement-phase
  branch (around lines 325-347, 912-956 of the composition block) emits no instruction telling
  the implementing agent that every source-store edit must precede the phase's final
  `deploy-headless.sh` run. The only place this guidance has ever existed is a human-hand-patched
  paragraph in one batch's dispatch prompts — exactly what the dispatch record describes.
- The dispatch's own addendum raises a BLOCKING OBSTACLE (Group 18's plan-content hash-stability
  pin) that, after reading Group 18 and its sibling precedent (task 487), does **not** actually
  block this specific fix: Group 18 only proves the dispatch body is insensitive to **plan-file
  content**, and the instruction this task asks for is fully static with respect to the plan —
  it depends only on `$phase == "implement"`, a value Group 18 holds constant across its two
  comparison builds. A correctly-scoped, non-plan-derived instruction block does not trip Group
  18 at all, and needs no amendment to it.
- The real, narrower hazard is lexical, not structural: Group 18's second assertion greps the
  composed dispatch body for the literal substrings `mtime|sha256|date \+%s|stat `. Any wording
  of the new instruction must avoid those four substrings verbatim, independent of whether the
  content is otherwise static. The existing `deploy_freshness_context` block (already emitted
  unconditionally into every dispatch when an extension is stale) is the working precedent that
  this is achievable — it describes deploy staleness without using any of the four substrings.
- Recommendation: implement the instruction as a new, purely phase-gated (`[ "$phase" =
  "implement" ]`), non-plan-derived static block — the same shape as the existing
  `sapience_notes_instruction`/`hard_contracts_block`/`deploy_freshness_context` precedents —
  rather than scanning `$plan_path` for anything. This sidesteps the Group 18 obstacle entirely
  and avoids the heavier remedy (narrowing Group 18's pin plus a companion pin) that the sibling
  task 487 record anticipated but ultimately avoided taking by choosing a persisted side-channel
  instead — a path this task's own Scope has already foreclosed by naming the dispatch body as
  the delivery mechanism.

## Context & Scope

Task 520 asks for a deploy-ordering instruction to be added to the implement-phase dispatch body
`orchestrate-build-dispatch.sh` composes, so that an implementing agent is told, inline, that
every source-store (`agent-system/extensions/**`) edit must land before that phase's final
`deploy-headless.sh` run, and that no source-store edit may land after it. The instruction must
be emitted for implement-phase dispatches only (never research/plan), and must be covered by a
new test in `scripts/tests/test-orchestrate-build-dispatch.sh`. The completion-deploy gate itself
(`update-task-status.sh`'s PHASE 0.5, exit 6) is explicitly out of scope and must not change.

The dispatch record's own addendum names one further obstacle that this research phase was
responsible for verifying before planning proceeds: whether emitting this content collides with
an existing pinned test invariant (Group 18) and, if so, whether that pin must be amended as part
of this work or as a separate phase.

## Findings

### Codebase Patterns

**Where implement-phase-only content is already emitted.** The composer already has four
precedents for implement-phase-gated, non-byte-identical-breaking content, all following the same
shape: compute a `*_block`/`*_instruction`/`*_context` string, default it to `""`, and `echo`
it conditionally near the end of the composition `{ ... } > "$dispatch_file"` block
(`orchestrate-build-dispatch.sh:1026-1053`):
- `sapience_notes_instruction` (implement-only, gated also on a script's presence) — lines 389-401
- `hard_contracts_block` (hard-mode-only, phase-sensitive content) — lines 450-487
- `deploy_freshness_context` (repo-state-derived, phase-agnostic) — lines 500-510
- The existing `## Plan`/`## Continuation`/`## Phase Mission` group, nested inside
  `if [ "$phase" = "implement" ]` at lines 912-956

A new `deploy_ordering_instruction` variable following the same pattern — default `""`, set
unconditionally when `[ "$phase" = "implement" ]`, emitted via the same `if [ -n "$X" ]; then echo
"$X"; echo ""; fi` idiom — is the path of least deviation from established style, and is
guaranteed to be byte-identical across different `--compare`/`--gate`/`--batch-gate-deferral`
flag combinations as long as it does not itself read any of those flags (matching Groups 17 and
19's own "exactly N added lines" diff-count assertions, which depend on the new content being
absent from the baseline the diff is measured against, or present identically in both sides of
every other group's comparison — see below).

**The Group 18 obstacle, read directly.** `test-orchestrate-build-dispatch.sh`'s Group 18 (lines
~1395-1443) builds two implement dispatches that differ ONLY in `dispatch_seq`/
`dispatch_start_ts` and in one appended line in the plan file between the two builds, then asserts
(a) the two dispatch bodies hash equal under `cycle_plan_dispatch_hash()` (byte-extracted live
from `orchestrate-cycle-plan.sh`, which strips exactly the known per-cycle-varying lines before
hashing) and (b) the first dispatch body contains none of the literal substrings
`mtime|sha256|date \+%s|stat `. The stated premise is that the implement dispatch body is
**insensitive to plan-file content** — assertion (a) is a content-equality check across a plan
edit, not a check that no new section may ever be added.

A content block gated solely on `$phase` (which Group 18 holds fixed at `implement` across both of
its builds) is present, byte-identical, in both of Group 18's two dispatch bodies regardless of
the plan-file edit between them. It therefore contributes nothing to the diff `
cycle_plan_dispatch_hash()` would detect, and assertion (a) continues to pass. Only assertion (b)
constrains the new text's wording (no literal `mtime`/`sha256`/`date +%s`/`stat ` substrings).

**The sibling record, read directly (task 487).** The dispatch addendum references a "sibling
record [that] reached the same wall independently." That record is
`specs/archive/487_identical_dispatch_halt_despite_phase_progress`. Its own research-time issue
log entry (`iss_1794316250238_0MsPzs`, phase=plan, dispatch_seq=30) raised the identical Group 18
conflict for a **different** candidate feature — emitting `PHASES COMPLETED: N of M` (a
progress figure derived from the handoff's `phases_completed`/`phases_total`, which genuinely
changes as implementation proceeds) into every implement dispatch. That content is intrinsically
**progress-derived**, unlike a static deploy-ordering admonition, so the two cases are not
structurally identical even though they tripped the same test. Reading task 487's actual plan and
summary shows it did **not** resolve the conflict by amending Group 18 at all: it rejected the
in-body mechanism outright and instead persisted the phase-progress signal as a new side-channel
field (a per-task persisted completed-phase count, read without incrementing on a hash match),
explicitly reasoned as "drift-fragile" to rely on a dispatch-body line staying outside
`cycle_plan_dispatch_hash()`'s strip pattern (`plans/01_phase-progress-identical-dispatch-guard.md:51`,
`:237`, `:330`). That option is foreclosed here by this task's own Scope, which explicitly names
the **dispatch body** as the delivery mechanism and gives no side-channel alternative — the
addendum's warning is to avoid *silently* reproducing the same wall 487 hit, not a mandate to
reproduce 487's side-channel resolution.

**Mechanics of the defect this instruction targets.** `update-task-status.sh`'s PHASE 0.5 gate
(lines 878-1032) refuses (`exit 6`) the postflight `implement` status write only when the
completing task's own `.return-meta.json` `modified_files` overlaps `agent-system/extensions/**`
**and** `deploy_freshness_status()` reports at least one touched extension `STALE` — i.e. the
deployed `.claude/` tree's timestamp is provably older than a source-store edit under that
extension. This is exactly the sequence task 465 hit: source edit -> redeploy (tree now fresh) ->
a further source edit (a manifest.json registration) landing **after** that redeploy, re-staling
the tree with no further redeploy before postflight ran. `orchestrate-cycle-postflight.sh`
(~line 1632) defers such a refusal to the next cycle's Inter-Cycle Redeploy Checkpoint rather than
failing the task outright — which is the "lost two full orchestration cycles" cost the dispatch
record measures, not a hard failure.

**No duplicate or conflicting instruction exists today.** `general-implementation-agent.md` only
states *where* to edit (`rules/source-store-deploy-boundary.md`, lines 412 and 1105) — never
*when*, relative to a redeploy, a further edit is safe. `source-store-deploy-boundary-narrative.md`
and `batch-orchestration-guardrails.md` document the headless deploy mechanism and the gate's
existence respectively, but neither states the sequencing rule for an individual implement
dispatch. There is nothing to reconcile or supersede.

### External Resources

Not applicable — this is a pure in-repo shell/test change with no external library or API
surface.

## Decisions

- The deploy-ordering instruction will be designed as a **static, non-plan-derived** block gated
  solely on `[ "$phase" = "implement" ]`, following the existing
  `sapience_notes_instruction`/`hard_contracts_block`/`deploy_freshness_context` precedent shape.
  This is a decision about *how* to satisfy the Scope, made here because it is what avoids the
  addendum's named obstacle; it does not alter the Scope's own requirements (implement-only,
  states the precede/no-land-after rule, tested).
- Group 18 does **not** need amendment for this specific feature, provided the chosen wording
  contains none of the four literal substrings `mtime`, `sha256`, `date +%s`, `stat ` (case- and
  spacing-sensitive as the grep pattern is written). This narrows the addendum's blanket claim
  ("this record's ask cannot land without first amending Group 18") to the lexical constraint
  only — the planning phase should verify this directly against the actual drafted wording rather
  than carrying this report's conclusion forward unchecked (see Risks & Mitigations).
- The side-channel approach task 487 took is not adopted here: this task's Scope names the
  dispatch body as the delivery mechanism, and the static-block design makes a side-channel
  unnecessary for this feature.

## Recommendations

1. Add a new `deploy_ordering_instruction` variable to `orchestrate-build-dispatch.sh`, built
   unconditionally when `[ "$phase" = "implement" ]` (no other gate — in particular, do not gate
   it on whether the task's description/territory mentions `agent-system/extensions`, since that
   would make it description- or territory-derived rather than purely phase-derived; phase-only
   gating is what makes the Group 18 avoidance argument above hold). Emit it via the same
   `if [ -n "$deploy_ordering_instruction" ]; then echo "$deploy_ordering_instruction"; echo "";
   fi` idiom used for the other `*_instruction`/`*_block`/`*_context` variables, placed inside the
   existing `if [ "$phase" = "implement" ]` block (lines 912-956) — e.g. immediately after the
   `## Plan` section's `revision_sentinel` pointer paragraph (after line 932) and before `##
   Continuation` — so a reader meets it in the same pass as the plan-freshness instruction it is
   conceptually adjacent to.
2. Draft wording stating, at minimum: (a) every edit under `agent-system/extensions/**` in this
   phase must precede the phase's FINAL `deploy-headless.sh` run; (b) no source-store edit may
   land after that final run — if one becomes necessary, run `deploy-headless.sh` again as a
   genuinely new final step before returning; (c) a brief statement of the consequence (the
   postflight completion-deploy gate will refuse the completion write and defer the task to the
   next cycle) so the instruction is motivated, not just asserted. Run the exact drafted text
   through `grep -nE 'mtime|sha256|date \+%s|stat '` before finalizing — this is the one concrete,
   mechanical check the planning/implementation phase must perform, not merely re-trust this
   report's wording-avoidance claim.
3. Add a new test group to `test-orchestrate-build-dispatch.sh` (after Group 19, the last
   existing group found in this pass) asserting: the new heading/instruction text is present in
   an `implement`-phase dispatch; absent from `research`- and `plan`-phase dispatches built with
   the same flags; and — reusing Group 18's exact machinery — that a plan-content edit between
   two implement builds still yields an equal `cycle_plan_dispatch_hash()` digest (i.e. explicitly
   re-run Group 18's own hash-equality assertion with the new block present, as a regression guard
   proving the avoidance claim in this report rather than merely asserting it in prose).
4. Do not touch `update-task-status.sh`'s PHASE 0.5 gate or `orchestrate-cycle-postflight.sh`'s
   deploy-pending-refusal handling — both are confirmed correct and unrelated to this fix's
   mechanism (the gate stays exactly as-is; this task only removes the cause of its firing).

## Risks & Mitigations

- **Risk**: the planning/implementation phase drafts wording that inadvertently includes one of
  the four forbidden substrings (e.g. explaining staleness using the word "stale" is fine, but a
  parenthetical like "(checked via mtime)" would trip Group 18).
  **Mitigation**: Recommendation 2's mechanical grep check, run against the actual final text
  before considering the phase closed.
- **Risk**: a future contributor widens the gating condition (e.g. to skip the instruction when
  the task clearly does not touch `agent-system/**`) by consulting `$plan_path` or the task's
  `file_scope`/territory JSON, re-introducing exactly the plan-content sensitivity this report
  argues is avoidable.
  **Mitigation**: Decision 1 above and Recommendation 1's explicit "no other gate" instruction;
  the new test group's Group-18-style hash-equality re-assertion (Recommendation 3) will catch
  this mechanically if it regresses later.
- **Risk**: `orchestrate-build-dispatch.sh` is also in the declared or overlapping file_scope of
  several open tasks (487's descendants/siblings 360, 435, 449, 450, per this task's own dispatch
  record) and of no *currently concurrent* sibling in this cycle's territory block. No dependency
  edge is asserted by the dispatch record, and this research found no content-level conflict with
  any of those tasks' known scope (none touch the implement-phase composition block this task
  targets, based on the territory/overlap note already recorded in the dispatch file). This is a
  batch-admission-ordering concern, not a design concern, and is already flagged at the dispatch
  level — no new action needed from this research phase.

## Context Extension Recommendations

- **Topic**: Deploy-ordering sequencing within a single implement dispatch.
- **Gap**: Neither `general-implementation-agent.md` nor
  `context/standards/source-store-deploy-boundary-narrative.md` states the *when* rule (source
  edits must precede the final redeploy) — only the *where* rule (edit the source store, not the
  deployed tree). Once this task's dispatch-body instruction lands, consider whether the same
  sequencing rule should also be stated once, durably, in
  `context/standards/source-store-deploy-boundary-narrative.md` itself (as a cross-reference
  target the dispatch-body instruction can point to rather than restate), rather than living only
  in the per-dispatch generated text. This is a follow-on documentation question for the
  implementation phase to weigh, not something this research phase resolves.

## Appendix

Search/inspection commands used:
- `grep -n "phase.*implement\|implement.*phase" scripts/orchestrate-build-dispatch.sh`
- `grep -n "deploy_freshness_context\|sapience_notes_instruction\|hard_contracts_block" scripts/orchestrate-build-dispatch.sh`
- `grep -n "exit 6\|completion-deploy" scripts/update-task-status.sh scripts/lib/*.sh`
- `grep -n "0MsPzs" specs/archive/487_identical_dispatch_halt_despite_phase_progress/issues.jsonl`
- `grep -n "side-channel\|drift-fragile\|Group 18" specs/archive/487_.../plans/*.md specs/archive/487_.../summaries/*.md`
- `grep -n -i "deploy-headless\|redeploy\|source store" agents/general-implementation-agent.md`

References:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh:300-347,900-1053`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh:1395-1443` (Group 18)
- `agent-system/extensions/core/scripts/update-task-status.sh:878-1032` (PHASE 0.5 gate, exit 6)
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:~1620-1640` (deploy-pending deferral)
- `specs/archive/487_identical_dispatch_halt_despite_phase_progress/issues.jsonl:2` (iss_1794316250238_0MsPzs)
- `specs/archive/487_identical_dispatch_halt_despite_phase_progress/plans/01_phase-progress-identical-dispatch-guard.md:51,145,237,330`
