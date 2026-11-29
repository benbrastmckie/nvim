# Research Report: Task #646

**Task**: 646 - Return-meta terminal status vocabulary
**Started**: 2026-11-26T13:35:00Z
**Completed**: 2026-11-26T13:50:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase exploration only (`agent-system/extensions/**`, `.claude/scripts/**`, deployed mirror cross-checked for identity)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Four extension-local terminal `.return-meta.json` status values — `description_updated`
  (core), `converted` (filetypes), `consulted` (founder), `assembled` (present) — are genuine,
  intentional success outcomes that the closed 8-value
  `RETURN_META_STATUS_VALUES`/`RETURN_META_SUCCESS_STATUSES` enum in
  `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh` does not admit.
- Every one of these four values is BRANCHED ON by name, not just validated, at the consumer
  layer (`skill-reviser/SKILL.md` Stage 7, `skill-grant/SKILL.md` Stage 7, `skill-slides/SKILL.md`
  Stage 7, `grant-agent.md`'s status-by-workflow table) — this is live, in-production behavior
  under `/orchestrate` for at least `present:slides` (confirmed dispatched via the
  `implement`-phase manifest routing `"present:slides": "slidev-assembly-agent"`), not a
  theoretical edge case.
- The system has ALREADY engineered around the resulting validator false-positive at the
  orchestrator layer: `orchestrate-cycle-postflight.sh`'s WORK (l) return-meta schema probe
  deliberately filters `validate-return-meta.sh`'s output down to `partial_progress`-only
  failures specifically to avoid re-triggering Check 2 (status-vocabulary) for "legal-analysis-
  agent's 'consulted', slidev-assembly-agent's 'assembled', every filetypes/* vocabulary" — and
  `lint-agent-contracts.sh`'s Check E independently carries a parallel, file-named exclusion list
  (`EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS`) tolerating `pptx-assembly-agent.md` and
  `slidev-assembly-agent.md` as "legitimate extension-local terminal vocabulary". Three
  independent, differently-shaped workarounds for one undecided question is itself a symptom.
- `.orchestrator-handoff.json`'s own status enum is ALREADY canonical-only
  (`implemented|partial|blocked`/`researched|planned|implemented`): every emitting agent that
  writes BOTH files translates its extension-local `.return-meta.json` value down to a canonical
  handoff value before writing the handoff. This means `orchestrate-recover-outcome.sh`'s 3-value
  `RETURN_META_SUCCESS_STATUSES` subset is only exposed to the raw extension-local value on its
  no-handoff fallback path (research phase, which never writes a handoff; or a missing/
  unreadable handoff on any phase) — exactly the scenario that fallback exists to cover, and
  exactly where today's `is_return_meta_success_status` would misclassify a genuine success as
  `STATUS_NOT_SUCCESS`.
- Recommendation: **Option (b)** — a declared, per-extension terminal-status registration the
  validator and recovery script consult as a union with the core 8-value enum — not (a) flat
  widening or (c) field-splitting. See Recommendations for the full rationale; Decisions section
  records this as the research-phase recommendation for the plan phase to adopt or override.

## Context & Scope

This is a research-only dispatch (phase=research, artifact round 1). The dispatch names the
defect, cites a confirmed live failure (`/revise` against a task with no plan), and asks for a
decision among three named options plus an implementation covering: the vocabulary/validator
change itself, consistency of all five extensions' emitting surfaces, resolution of the deferred
follow-up note already recorded in `return-meta-status-vocabulary.sh`'s header, and a
`deploy-headless.sh`/`verify-deploy.sh` clean landing. This report performs the investigation and
makes a reasoned recommendation; it does not implement the change (that is plan/implement-phase
work). `agent-system/extensions/**` is the edit target per `rules/source-store-deploy-boundary.md`
(verified live: `.claude-extensions.json`'s `extensions.core.source_dir` resolves to
`agent-system/extensions/core`).

## Findings

### Codebase Patterns

**The canonical vocabulary and its two tiers.**
`agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh` defines two tiers,
not one:
- `RETURN_META_STATUS_VALUES` (8): `in_progress researched planned implemented needs_research
  partial failed blocked` — the full accepted `.return-meta.json` enum, validated by
  `validate-return-meta.sh` Check 2.
- `RETURN_META_SUCCESS_STATUSES` (3, a strict subset): `researched planned implemented` — the
  set `orchestrate-recover-outcome.sh`'s success arm (`is_return_meta_success_status`) treats as
  a recovered success when reading `.return-meta.json` directly (no-handoff fallback).

The file's own header already records a deferred follow-up on its success arm "asking whether it
should widen to admit intentional extension-local terminal vocabularies (consulted, converted,
assembled)" — three of the four values this task adds `description_updated` to. The task
description's framing ("already-deferred question... do not re-litigate whether the question is
real") is accurate: this is not a new observation, it is the fourth confirmed instance.

**Confirmed emitting surfaces, one per named value** (all read directly, not inferred):
| Value | Agent(s) | Skill(s) | Branches on it by name? |
|---|---|---|---|
| `description_updated` | `core/agents/reviser-agent.md:153` | `core/skills/skill-reviser/SKILL.md:358` | Yes — `skill-reviser` Stage 7 `**For Description Update** (status == "description_updated")` branches to a direct `state-write.sh` call, bypassing `update-task-status.sh` entirely |
| `converted` | `filetypes/agents/{document,filetypes-spreadsheet,presentation}-agent.md` | `filetypes/skills/{skill-filetypes,skill-filetypes-spreadsheet,skill-presentation}/SKILL.md` | No task-status branch found — these are direct-invocation command skills (no `## Stage 7 Postflight` task-lifecycle section at all), so `converted` is returned/propagated but never itself drives a state.json transition in the files read |
| `consulted` | `founder/agents/legal-analysis-agent.md:459` | (none found in `founder/skills/`) | Not found branching in skill files read; the agent's own body explicitly instructs (line 620) "Return 'completed' as status value (use 'consulted')" — i.e. the agent itself already treats `consulted` as the *correct* substitute for the forbidden value |
| `assembled` | `present/agents/{pptx-assembly-agent,slidev-assembly-agent}.md` | `present/skills/{skill-grant,skill-slides}/SKILL.md` | Yes — both skills' Stage 7 contain an explicit `if [ "$meta_status" = "assembled" ]` branch mapping to `state.json` status `completed`/`[COMPLETED]`, via a direct `state-write.sh` call (never `update-task-status.sh`) |

**`grant-agent.md` already documents and defers this exact question for a wider set.**
`present/agents/grant-agent.md:429-437` carries a status-by-workflow table whose non-canonical
members are `drafted`, `tracked`, `assembled` (not just `assembled`) and an explicit comment:
"`drafted`/`tracked`/`assembled` are agent-local values, outside the canonical 8-value
`.return-meta.json` status vocabulary... This is a recorded, deliberate choice, not an oversight:
promoting `drafted` (and, by the same reasoning, `tracked`/`assembled`) into the canonical
vocabulary, versus moving these workflow-conditioned outcomes to a distinct `workflow_status`
sub-field, versus leaving them exactly as they are today, is an open follow-up question — not
decided here." This is the SAME decision as this task's, framed independently, for a
superset of values (`drafted`, `tracked` are not in this task's named four). `skill-slides/
SKILL.md` additionally carries `scanned` (fix_it_scan workflow) in the same non-canonical
category. **These three (`drafted`, `tracked`, `scanned`) are out of this task's named scope**
(the dispatch names exactly four values) but are the same defect class and should be visible to
whichever mechanism this task picks, since `grant-agent.md`'s own text treats the two questions
as one and the same.

**Three independent, already-built workarounds for the same unresolved question**, confirming
the defect is both real and already costing engineering effort to suppress rather than solve:
1. `.claude/scripts/orchestrate-cycle-postflight.sh` WORK (l) (~line 556-583): runs
   `validate-return-meta.sh` on every dispatch's `.return-meta.json`, but filters its output to
   `grep -E '\[FAIL\].*partial_progress'` ONLY — explicitly, by comment, "NEVER branches on the
   validator's aggregate exit code: that would re-fire Check 2 (status vocabulary) for every
   agent with an intentional non-canonical success vocabulary... resurrecting the
   deliberately-deferred blocker... and manufacturing continuous false-positive noise against
   agents behaving exactly as designed."
2. `.claude/scripts/lint/lint-agent-contracts.sh` Check E (~line 487-591): a static per-file
   `EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS` array specifically carrying
   `present/agents/pptx-assembly-agent.md` and `present/agents/slidev-assembly-agent.md` (plus
   four unrelated console-only agents), with the comment "legitimate extension-local terminal
   vocabulary". Notably this list does NOT need to carry `legal-analysis-agent.md` or the
   `filetypes/*` agents, because Check E's Detector A only requires ANY canonical member present
   anywhere in the file, and those agents also carry a genuine `failed`/`partial` branch — so
   they already pass by happenstance, not by design.
3. `.claude/scripts/command-gate-out.sh`'s defensive-correction accept-list (~line 160-161) only
   fires on `skill_status` being exactly `implemented`/`researched`/`planned` — any of the four
   named values (or `drafted`/`tracked`/`assembled`/`scanned`) silently skips the correction
   entirely, which is harmless ONLY because every emitting surface that needs a task-status write
   for these values already performs it itself via a direct `state-write.sh` call, never through
   `update-task-status.sh`'s phase-shaped `target_status` argument (which only accepts
   `research|plan|implement|pr_ready|...` — none of which "converted" or "consulted" could ever
   validly mean).

**The handoff vocabulary is already canonical-only; the raw `.return-meta.json` is not.**
Confirmed by reading `slidev-assembly-agent.md`'s own handoff section: "`status` is one of
`implemented`, `partial`, `blocked`" for `.orchestrator-handoff.json`, while the same agent's
Stage S8 writes `"status": "assembled"` to `.return-meta.json`. `reviser-agent.md` documents the
identical asymmetry explicitly for `description_updated`: "The handoff's `status` enum
(`researched|planned|implemented|partial|failed|blocked`) has no `description_updated` member" —
on the Description Update path it writes `partial` (with a `blockers` entry) to the handoff
instead. This means:
- When a handoff IS written (the normal `orchestrator_mode: true` dispatch path),
  `orchestrate-cycle-postflight.sh` reads the handoff first and never sees the extension-local
  value at all — no live breakage there today.
- `orchestrate-recover-outcome.sh`'s `is_return_meta_success_status` check against the raw
  `.return-meta.json` is reached only on the NO-handoff fallback path: the research phase (which
  never writes a handoff, by design, in any mode) or a missing/unreadable handoff on any other
  phase. The research phase never emits any of these four values (they are plan/implement-phase
  outcomes), so the live risk is narrower than "every dispatch" — it is specifically "a dispatch
  whose agent crashed or was killed after writing `.return-meta.json` but before writing
  `.orchestrator-handoff.json`", for exactly the four (or seven, counting `drafted`/`tracked`/
  `scanned`) agents that emit a non-canonical success value. In that exact scenario, today's code
  reports `STATUS_NOT_SUCCESS` for a dispatch that actually succeeded.

**`validate-handoff.sh`'s Check 2c, cited by `reviser-agent.md`, independently rejects a plan
outcome with an empty `artifacts` array** — this is why the Description Update path on the
handoff side must map to `partial` with a `blockers` entry rather than any canonical success
value with empty artifacts; it is a hard constraint on how any widened-vocabulary handoff mapping
could legally represent "nothing was produced because this was a metadata-only update," distinct
from this task's `.return-meta.json`-only scope but relevant if a future task ever tried to carry
these values into the handoff vocabulary too (out of this task's scope; the task names
`.return-meta.json` and its validator specifically, not the handoff).

### External Resources

Not applicable — this is a closed, internal convention question with no external prior art to
consult; all investigation was codebase-internal per the Search Priority order.

## Recommendations

**Adopt Option (b): a declared extension-local terminal-status registration mechanism.**
Concretely (left for the plan phase to detail exactly, but shaped by what this research found):
- Each extension that needs a non-canonical terminal value declares it once (e.g. a
  `RETURN_META_EXTENSION_TERMINAL_STATUSES` registration — file-based, one entry per `(value,
  owning extension)` pair — living alongside or inside `return-meta-status-vocabulary.sh` or a
  sibling it sources, so `validate-return-meta.sh`, `orchestrate-recover-outcome.sh`, and
  `lint-agent-contracts.sh` Check E all read the SAME registry instead of three independently
  shaped workarounds (filtered grep, file-path exclusion list, and "doesn't matter because no
  branch reaches it").
- `validate-return-meta.sh` Check 2 accepts `status` iff it is in `RETURN_META_STATUS_VALUES` OR
  in the registered extension-local set — closing the false-positive that WORK (l)'s grep filter
  and Check E's exclusion list currently exist only to route around.
- `orchestrate-recover-outcome.sh`'s success arm is widened the same way: a registered
  extension-local value recovers as success on the no-handoff fallback path, closing the
  narrow-but-real misclassification risk identified above.
- `RETURN_META_FORBIDDEN_STATUS` (`completed`) stays a hard, registry-independent rejection
  regardless of any extension's registration — no registry entry can ever legalize it. This
  satisfies the dispatch's scope boundary directly and should be asserted by a dedicated test
  case (register a fake extension claiming `completed`; it must still be rejected).
- This resolves `description_updated`, `converted`, `consulted`, `assembled` as this task's named
  four, AND gives `drafted`/`tracked`/`scanned` (the `grant-agent.md`-documented, same-class, out-
  of-named-scope values) a defined route without this task having to touch them — satisfying the
  dispatch's "a fifth such value has a defined, documented route rather than a precedent to copy"
  acceptance criterion literally: the fifth value is already sitting there, named, in
  `grant-agent.md`'s own deferred-follow-up comment.

**Why not (a) flat widening**: every current emitter of a non-canonical value ALREADY bypasses
`update-task-status.sh`'s phase-shaped `target_status` enum and writes `state.json` directly
(confirmed for `skill-reviser`, `skill-grant`, `skill-slides` above) — because "converted" or
"consulted" is not a lifecycle phase name and cannot be coerced into one. Folding these into
`RETURN_META_STATUS_VALUES` flatly would make the core enum simultaneously mean "a lifecycle
phase" (for its original 8 members, several of which `update-task-status.sh` and
`command-gate-out.sh`'s `status_token` mapping key off of structurally) and "an arbitrary
extension outcome" (for the new members) — the exact conflation
`return-meta-status-vocabulary.sh`'s own header already warns against for the OTHER vocabulary
boundary (task-level vs. skill-level). It also does not scale: a future fifth value is "promote
it into the shared enum" again, the same per-caller-patch pattern the dispatch explicitly says
produced four instances of one question.

**Why not (c) field-splitting**: it is the most invasive by instruction-surface count (12+ files,
per the dispatch's own estimate) for the least gain, and it fights the `status` field's own
documented purpose (`return-metadata-file.md`: "Contextual success values or error states") by
moving the one piece of information every consumer currently reads (`skill_status`/`meta_status`
in the branches found above) into a second field every one of those same branches would have to
be rewritten to read instead — pure churn with no new capability over (b), and higher risk of
missing one of the 12+ sites during the rewrite (a risk (b) does not carry, since every
`"status": "<extension-local-value>"` site is left untouched, and the registry addition is
purely additive at the validator/recovery layer).

**Resolving the deferred header note**: once (b) lands, `return-meta-status-vocabulary.sh`'s
header comment currently posing the open question should be replaced with a statement of the
decision and a pointer to the registry mechanism and its own doc/test — satisfying acceptance
criterion 5 directly. The equivalent deferred-follow-up prose in `orchestrate-recover-outcome.sh`
(success arm), `orchestrate-cycle-postflight.sh` (WORK (l) comment), `lint-agent-contracts.sh`
(Check E's SCOPE comment), and `grant-agent.md` (status-by-workflow table note) should each be
updated in the same pass to point at the resolved mechanism rather than independently restate the
now-closed question four more times.

## Decisions

- **Recommended decision for the plan phase**: Option (b) (declared extension-local
  terminal-status registration, validator/recovery-script union-consulted), for the reasons in
  Recommendations above. This report does not implement the decision — it is a recommendation
  for the plan phase to adopt or override with its own stated rationale, per the dispatch's "do
  not implement a blend without saying why" instruction.
- `completed` remains forbidden absolutely; the registry design must make this non-overridable by
  any extension's registration, not merely non-overridden by current registrations.
- The three named out-of-scope-but-same-class values (`drafted`, `tracked`, `scanned` in
  `present/agents/grant-agent.md` and `skill-slides/SKILL.md`) are NOT part of this task's four
  named values and this report does not propose adding them now; they are flagged so the plan
  phase can decide whether the chosen mechanism's registry is populated with all seven at once
  (closing `grant-agent.md`'s own deferred question in the same pass) or left for a later task —
  a judgment call the plan phase should make explicitly rather than by omission.

## Risks & Mitigations

- **Risk**: widening `RETURN_META_SUCCESS_STATUSES`'s consulted set could resurrect the exact
  false-positive noise WORK (l) and Check E currently suppress, if the registry union is
  implemented incorrectly (e.g. consulted only by the validator, not by
  `orchestrate-recover-outcome.sh`). **Mitigation**: the acceptance criteria already requires both
  consumers to accept the four values; the plan phase should name both scripts explicitly as
  dual, not single, edit targets.
- **Risk**: a future extension registers a terminal value that collides with an existing
  canonical or already-registered value, or with `completed`. **Mitigation**: the registry
  mechanism's design (left to the plan phase) should reject a collision at registration-check
  time (likely surfaced via `lint-agent-contracts.sh` or a dedicated validation script), and a
  test case should cover the `completed`-collision rejection specifically, per acceptance
  criterion 1.
- **Risk**: resolving the deferred note in `return-meta-status-vocabulary.sh` without also
  updating the three other files that restate the same open question (`orchestrate-recover-
  outcome.sh`, `lint-agent-contracts.sh`, `grant-agent.md`) leaves three stale, contradictory
  "still open" comments beside one now-closed answer. **Mitigation**: explicitly listed above in
  Recommendations; the plan phase should treat all four comment sites as one edit, not just the
  one the dispatch names by file.

## Context Extension Recommendations

- **Topic**: Extension-local terminal-status registration (once decided/implemented).
- **Gap**: No existing context file documents the eventual registry mechanism, its consumers
  (`validate-return-meta.sh`, `orchestrate-recover-outcome.sh`, `lint-agent-contracts.sh`), or the
  distinction between `.return-meta.json`'s vocabulary (now two-tier: canonical + registered-
  extension-local) and `.orchestrator-handoff.json`'s vocabulary (canonical-only, unaffected by
  this task).
- **Recommendation**: once implemented, add a short section to
  `context/formats/return-metadata-file.md`'s existing status table (the normative source this
  report found and cited throughout) documenting the registration mechanism and a pointer from
  `docs/architecture/handoff-schema.md` clarifying that the handoff vocabulary is deliberately
  unaffected.

## Appendix

- Search queries used: direct `grep -rn`/`Read` traversal of
  `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh`,
  `.../scripts/validate-return-meta.sh`, `.../scripts/orchestrate-recover-outcome.sh`,
  `.../scripts/orchestrate-cycle-postflight.sh`, `.../scripts/command-gate-out.sh`,
  `.../scripts/lint/lint-agent-contracts.sh`, `.../scripts/update-task-status.sh`; per-extension
  greps for `description_updated`, `converted`, `consulted`, `assembled`, `drafted`, `tracked`,
  `scanned` across `agent-system/extensions/{core,filetypes,founder,present}/{agents,skills}/`.
- References: `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh`,
  `context/formats/return-metadata-file.md`, `agent-system/extensions/core/agents/
  reviser-agent.md`, `agent-system/extensions/core/skills/skill-reviser/SKILL.md`,
  `agent-system/extensions/present/agents/{pptx-assembly-agent,slidev-assembly-agent,
  grant-agent}.md`, `agent-system/extensions/present/skills/{skill-grant,skill-slides}/SKILL.md`,
  `agent-system/extensions/founder/agents/legal-analysis-agent.md`.
