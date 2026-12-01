# Research Report: Task #735

**Task**: 735 - Distinguish a transient blocker from a permanent one instead of length-counting both
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: medium
**Dependencies**: Task 473 (completed), Task 518 (completed), Task 556 (completed), Task 577 (completed)
**Sources/Inputs**: Codebase (agent-system/extensions/core/**), specs/735 dispatch, specs/518 and specs/556 artifacts, specs/archive/707 issues.jsonl, specs/events.jsonl
**Artifacts**: specs/735_transient_blocker_class_and_reevaluation/reports/01_transient-blocker-reevaluation.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All three serializing predecessors (`518`, `556`, `577`) are `[COMPLETED]`, so the shape this
  record's discriminator must be described in terms of is already settled and the triage
  classifier this record edits already carries machinery adjacent to, but materially different
  from, what this record is asked to add.
- Task `577` already shipped a **supersession** mechanism in `orchestrate-triage-classify.sh`
  (`blocker_supersession` / `handoff_state: "superseded"`): a `.plan-revised.json` sentinel with
  `reason == "blocker"`, fresher than the handoff, withdraws exactly one blocker from the
  effective count. This is real prior art for "re-evaluate a blocker and route to `implement`
  instead of `needs_human`," but it is a **heavyweight, multi-cycle path**: it requires a
  `blocker-research` aux fork dispatch (a research-grade investigation, `MAX_BLOCKER_ESCALATIONS
  = 2`) followed by a `plan-revision` aux dispatch, each consuming a separate `/orchestrate`
  cycle, before the supersession fires. It is designed for a blocker whose resolution is
  genuinely uncertain and needs investigating -- not for a blocker whose authoring agent already
  knows the exact, cheap re-check (the measured symptom's own observed entry proves this: it
  carried a complete git-status/lock-holder/.return-meta.json re-check procedure in prose at
  write time).
- Task `556` settled the canonical `blockers[]` element shape as the object
  `{phase, target, verbatim_goal?, what_was_tried?, why_it_failed?}`, with `.description` and
  `.severity` explicitly retired as dead fields. Any new discriminator field is additive to this
  object, not a shape change.
- Task `518` shipped the admission-criterion fragment
  (`context/contracts/handoff-blockers-admission.md`) and its own "Acceptance Item 4" ruling that
  **no mechanical check inspects a blocker's prose content to decide blocking-ness**, because
  blocking-ness is semantic, not syntactic. This ruling constrains but does not foreclose this
  record: a *structured, author-asserted* discriminator field (Candidate A) or a *bounded,
  enumerated, read-only* predicate (Candidate B) are both categorically different from the
  prose-content-sniffing guard Item 4 rejected -- neither inspects free text to infer meaning.
- Recommended framing for the plan: Candidate B (a bounded, enumerated predicate vocabulary,
  not arbitrary shell) is the strongest fit to `orchestrate-triage-classify.sh`'s own stated
  charter (read-only; the script's header already forbids any call that mutates state) and to
  the measured symptom (the four conditions it named -- lock-holder liveness, sibling
  `.return-meta.json` status, git log, working-tree cleanliness -- are all cheap, already-read-
  elsewhere, structured facts, not shell text). Candidate A is cheaper to ship and fits `518`'s
  own precedent of trusting author-asserted structured fields with lint-level presence checking
  rather than content verification, but inherits exactly the honesty-dependency risk the dispatch
  names. Candidate C requires no classifier change at all (continuation-pointer presence already
  overrides `blockers[]` content at triage), but depends on a new authoring-guidance addendum
  this record would have to write (interacts with, without reopening, `518`'s shipped fragment).
  The three are not mutually exclusive; see Recommendations.

## Context & Scope

This is a `meta` task editing `agent-system/extensions/core/**` (never the deployed `.claude/**`
mirror). The record's own stated subject is narrow and explicit: NOT re-litigating `518`'s closed
decision to reject a blunt mechanical admission guard, NOT re-doing `556`'s shape ruling, and NOT
re-building `577`'s aux-dispatch chain -- but adding the missing **discriminator** that would let
`orchestrate-triage-classify.sh`'s partial branch (or a predecessor probe) tell a transient,
self-clearing blocker from a permanent one, something none of the three predecessors added.

Research here is scoped to: (1) confirming what each predecessor actually shipped (not what the
dispatch summarizes, since dispatches can lag), (2) mapping the four candidate approaches named
in the dispatch against that shipped state, and (3) surfacing the one piece of prior art
(`577`'s supersession path) the dispatch does not mention, because any discriminator design must
state how it relates to that existing mechanism rather than silently duplicating or conflicting
with it.

## Findings

### Codebase Patterns

**`orchestrate-triage-classify.sh`'s actual partial branch (post-`577`)**, transcribed from the
live script (`scripts/orchestrate-triage-classify.sh` lines ~488-511), is materially richer than
the dispatch's own simplified transcription:

```
elif $status == "partial" then
  ($hinfo.blocker_count // 0) as $bc |
  ($hinfo.continuation // false) as $cont |
  ($hinfo.revision_supersedes // false) as $sup |
  (if $sup then max($bc - 1, 0) else $bc end) as $eff_bc |
  if $cont then                      -> implement   (handoff_state: "continuation")
  elif ($eff_bc > 0) then            -> needs_human  (handoff_state: "blockers")
  elif $sup then                     -> implement   (handoff_state: "superseded")
  else                                -> implement   (handoff_state: "absent"/"empty")
```

Three facts from this:

1. **Continuation already wins over blockers unconditionally.** If a `continuation_path` is
   present, the task routes to `implement` *regardless of `blockers | length`*. This is the
   mechanism Candidate C would lean on.
2. **A supersession path already exists** (`$sup` / `revision_supersedes`), computed from a
   `.plan-revised.json` sentinel: `reason == "blocker"` and `revised_at` (an integer) strictly
   greater than the handoff file's own mtime. It discharges *exactly one* blocker from the
   effective count, never more. This is the system's one existing answer to "how does a blocker
   get re-evaluated and cleared without human intervention" -- but see below, it is slow.
3. The per-candidate read is explicitly widened to also serve the `blocked` status arm
   (discriminator 3 in the `blocked`-discharge logic), and the script's own header states a hard
   charter: it is **read-only** and explicitly forbids calling `task-lock.sh`, `update-task-
   status.sh`, `generate-todo.sh`, any `skill_base` write function, `reconcile-task-status.sh`
   (without `--dry-run`), or dispatching an Agent/Skill. Any discriminator-evaluation logic added
   here (Candidate B) must stay inside this charter: reading more files is fine (the script
   already reads `state.json`, the archive mirror, handoff files, and `.plan-revised.json`);
   executing arbitrary content is not, and was never done anywhere in this script.

**How the existing supersession chain actually gets triggered** (`orchestrate-cycle-postflight.sh`
WORK (k), `orchestrate-cycle-plan.sh` lines ~1420-1650, `orchestrate-build-aux-dispatch.sh`):

- Postflight on a blocker-bearing `partial` records `aux_pending[t] = {kind: "blocker-research",
  blocker_desc}`.
- A later cycle forks a `blocker-research` aux dispatch whose prompt is literally "Research this
  specific blocker ... Find the root cause and a concrete solution path," writing
  `.blocker-research.json` (`summary`, `root_cause`, `solution_path`).
- The cycle after THAT consumes `.blocker-research.json`, deletes it, and dispatches a
  `plan-revision` aux task (`reason: "blocker"`) that re-derives the plan; if it concludes the
  blocker is resolved, it writes `.plan-revised.json`, which is what `orchestrate-triage-
  classify.sh` reads above.
- `MAX_BLOCKER_ESCALATIONS = 2` bounds the number of `blocker-research` escalations before the
  task is reported `needs_human` with a named reason ("no confirmed carrier").

This is **two full `/orchestrate` cycles minimum**, each potentially far apart in wall-clock
time, plus a research-grade agent dispatch whose own prompt asks it to find a "root cause and
solution path" -- language that fits a genuinely uncertain blocker, not a concurrency stop whose
exact re-check the authoring agent already wrote out in full (per the measured symptom). This
machinery is real, shipped, and already handles *a* class of blocker re-evaluation; it does not
handle the class this record targets, which needs to resolve same-cycle, with no aux dispatch at
all, specifically because the re-check is already fully known and cheap.

**The canonical `blockers[]` element shape** (settled by `556`, `context/schemas/orchestrator-
handoff-schema.json`):

```json
{
  "phase": 3,
  "target": "exact description of what was attempted",
  "verbatim_goal": "optional",
  "what_was_tried": "optional",
  "why_it_failed": "optional"
}
```

`phase` and `target` are the only `required` fields; everything else is additive. `.description`
and `.severity`/`.resolution` are explicitly named dead fields (read nowhere), which directly
confirms the dispatch's "compounding observation": the measured symptom's own `resolution` field
(carrying the exact re-check procedure) landed in a field that was already known-dead before this
record existed, and is the design signal the dispatch asks this record to act on, not fix
directly.

**The admission-criterion fragment** (`518`,
`context/contracts/handoff-blockers-admission.md`), "Acceptance Item 4," rules out *only* a
mechanical check that inspects a blocker's own free-text content to decide blocking-ness --
motivated by a counterexample entry whose text read "No blocker prevents resuming phases 4-8,"
textually indistinguishable from a live blocker to any keyed predicate. This ruling is about
**prose-content sniffing**, not about structured fields in general: the fragment's own lint
(Check O) *does* mechanically verify the **presence** of a required paragraph/shape, just not
its *content's truthfulness*. A `kind: "transient"` discriminator (Candidate A) or a structured
predicate object (Candidate B, e.g. `{"check": "sibling_task_completed", "task": 707}` rather
than a shell string) is the same register as Check O's presence-only verification, not the
content-sniffing register Item 4 rejected. This matters because the dispatch's SCOPE DISCIPLINE
section says `518`'s ruling "stands and must not be re-argued" -- confirmed: neither A nor B
re-opens it, since both are new, author-asserted structured facts, not inference from the
blocker's own prose.

**`wrap-up.md`'s `blocked` vs. `partial`-with-`blockers` subsection** (rewritten by `518`) states
the routing mechanism plainly and gives the two use cases as currently mutually-exclusive:
`blocked` for "no further implementation of any kind can proceed," `partial`+`blockers` for "some
phases completed ... a specific remaining phase is blocked by a cause outside the agent's
control ... that no further attempt on THAT phase can close right now." Neither case currently
tells an authoring agent: "if the blocker is a transient concurrency/territory stop and the
remaining work is otherwise fully specified, write `continuation_path` anyway, since the engine
already treats its presence as controlling over `blockers[]` content." This gap is exactly what
Candidate C would need to close, and it is new authoring guidance this record (or a sibling) would
have to add -- `518`'s shipped text does not yet say this, though nothing bars editing a
completed task's file output going forward (the task record is closed; the file it produced is
not frozen).

**The measured symptom's actual historical entry** (`specs/archive/707_please_confirm_remote_ref_probe/issues.jsonl`,
entries `iss_1795655567178_hUvW0x` and `iss_1795659475795_9AA0wP`) confirms the dispatch's
transcription and additionally shows the entry was rendered through `orchestrate-cycle-
postflight.sh`'s retired-shape fallback (`"phase": "[retired {description} shape, no target]"`)
-- i.e. the actual occurrence predates `556`'s shape ruling and used the now-retired
`{description, resolution}` form. A new occurrence today would already be in canonical
`{phase, target}` object shape; the retired-shape rendering is a historical artifact of timing,
not a live concern for a discriminator's design.

### External Resources

Not applicable -- this is a self-contained orchestrator-mechanism design question internal to
this repository's `.claude`/`agent-system` lifecycle machinery; no external library or
documentation applies.

## Recommendations

1. **State explicitly how the chosen discriminator relates to `577`'s existing supersession
   path**, rather than treating it as unrelated prior art. A clean framing: `577`'s path handles
   "uncertain blocker, needs investigation, tolerate 1-2 cycles of latency"; this record's
   discriminator handles "self-evidently transient blocker, re-check is already fully known,
   should resolve same-cycle with no aux dispatch." Both can coexist as two routes to the same
   `implement` outcome; neither should be removed or weakened by adding the other.
2. **Candidate B's predicate language, if chosen, should be a small enumerated/structured
   vocabulary** (e.g. `sibling_task_status_is`, `path_absent`, `git_worktree_clean_at_path`) that
   the classifier (or a dedicated pre-triage probe script, kept separate from
   `orchestrate-triage-classify.sh` if the plan prefers to preserve that script's narrowly-read-
   only charter unchanged) evaluates against already-available, already-read data -- never a
   literal shell string. This stays inside the script's own documented "read-only, no mutation,
   no execution" charter and directly answers the dispatch's own flagged risk ("what a classifier
   may safely execute").
3. **Candidate A is the cheapest and most precedent-consistent** if the plan accepts the
   honesty-dependency risk the dispatch names: it mirrors `518`'s own established pattern of a
   structured, author-asserted fact checked for *presence*, not *truthfulness*, by a lint/
   classifier. If chosen, the schema addition (`"kind": "transient" | "permanent"`, or a boolean
   `"transient": true`) should default an absent field to the CURRENT `needs_human` routing
   (dispatch's own explicit requirement), never to "transient."
4. **Candidate C needs zero classifier change** (continuation-presence already overrides
   `blockers[]` content) but needs new authoring guidance stating when to write
   `continuation_path` alongside a transient blocker entry; this is additive text, not a reopening
   of `518`'s ruling, and could be layered under any of A/B as well (a transient-labelled or
   predicate-bearing blocker could ALSO get a continuation pointer as a belt-and-suspenders
   write, rather than being an alternative to A/B).
5. **Candidate D (age/expiry) is not recommended as a standalone mechanism**, per the dispatch's
   own correct objection (elapsed time is not evidence of resolution), but an age ceiling could
   still be a useful SECONDARY bound on Candidate B's predicate re-checking (e.g. stop
   re-evaluating a predicate past some age, falling back to `needs_human`) -- worth floating in
   the plan as a bounded refinement, not a replacement.
6. **Whatever shape is chosen, extend (never replace) `scripts/tests/test-orchestrate-triage-
   classify.sh`'s existing `check_fixture`/`check_fixture_full` pattern** (already used for the
   `577` supersession fixtures) with three new cases in the same run: transient-labelled (or
   predicate-discharged) -> `implement`; unlabelled -> `needs_human` (unchanged default); labelled
   permanent -> `needs_human`. This directly satisfies the dispatch's VERIFY BY section and
   reuses machinery already proven in this exact file.
7. **Conform `context/schemas/orchestrator-handoff-schema.json`, `docs/architecture/handoff-
   schema.md`'s `### blockers` section, and `context/contracts/wrap-up.md` to whatever shape is
   picked**, in that order, mirroring exactly how `556` sequenced its own schema-then-doc-then-
   agent-prose updates -- do not let the schema and the doc diverge the way the pre-`556` state
   did.

## Decisions

- No implementation decisions are made at this research stage; the dispatch itself defers the
  A/B/C/D choice to the plan phase ("weigh and choose in the plan, do not assume"), and this
  report's role is to supply the missing context (the `577` supersession mechanism, the settled
  `556` shape, and `518`'s Item 4 scope) that the plan needs to make that choice correctly.

## Risks & Mitigations

- **Risk**: designing a discriminator in ignorance of `577`'s supersession path could produce two
  independently-maintained "a blocker got cleared" code paths that silently diverge.
  **Mitigation**: Recommendation 1 above; the plan should state explicitly whether the new
  discriminator is a fast-path alternative to, or feeds into, the existing `revision_supersedes`
  computation.
- **Risk**: a predicate-evaluation mechanism (Candidate B) could be read as reopening `orchestrate-
  triage-classify.sh`'s "read-only, never executes mutating calls" charter.
  **Mitigation**: Recommendation 2; keep the predicate vocabulary enumerated and read-only, and
  consider siting its evaluation in a separate probe script if the plan wants to keep this
  script's charter textually unchanged.
- **Risk**: a discriminator field with no migration story could silently reclassify a pre-existing
  handoff written before this change shipped.
  **Mitigation**: the dispatch already states this requirement explicitly (absent discriminator
  keeps current `needs_human` routing); this report reaffirms it as a hard constraint on
  whichever candidate is chosen.

## Context Extension Recommendations

None -- this is a `meta` task; the relevant context (`docs/architecture/handoff-schema.md`,
`context/contracts/wrap-up.md`, `context/contracts/handoff-blockers-admission.md`) is already
current post-`518`/`556`/`577` and this record's own future plan/implementation will update it
further as needed. No standing context-documentation gap was found independent of this record's
own subject.

## Appendix

- Searches/reads performed: `specs/TODO.md` entries for 735, 473, 518, 556, 577, 519, 571, 472;
  `specs/518.../summaries/01_*-summary.md`; `specs/556.../summaries/01_*-summary.md`;
  `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` (full read);
  `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` (`.properties.
  blockers`); `agent-system/extensions/core/docs/architecture/handoff-schema.md` (`### blockers`
  section); `agent-system/extensions/core/context/contracts/wrap-up.md` (blocked-vs-partial
  subsection); `agent-system/extensions/core/context/contracts/handoff-blockers-admission.md`
  (full read); `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and
  `orchestrate-cycle-postflight.sh` (`blocker-research`/`plan-revision` aux-chain greps);
  `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` (`blocker-research`
  prompt text); `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh`
  (fixture pattern); `specs/archive/707_please_confirm_remote_ref_probe/issues.jsonl` (measured
  symptom's original entries); `specs/events.jsonl` (provenance confirmation).
- No web search was used; this is an internal-mechanism question with no external documentation
  surface.
