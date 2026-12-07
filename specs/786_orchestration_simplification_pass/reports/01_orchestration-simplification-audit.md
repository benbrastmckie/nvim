# Research Report: Orchestration Simplification Pass

**Task**: 786 - Simplify the orchestration layer after the route policy lands
**Started**: 2026-12-07
**Completed**: 2026-12-07
**Effort**: large (multi-phase; premise correction changes scope)
**Dependencies**: 778, 779, 780, 781, 782, 783, 784, 785 (all completed)
**Sources/Inputs**: Codebase (agent-system/extensions/core source store), specs/state.json route-verdict history, git log
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The task's central premise is stale.** The description (recorded 2026-12-06, before any
  of 778–785 landed) assumes the route-verdict policy (780) *supersedes* the `needs_research`
  fork and the `--fast` plan-first triage row. Task 780's own landed implementation explicitly
  decided the opposite and documented why: both mechanisms are **deliberately retained**, each
  answering a question route-verdict policy structurally cannot (routing a task that has no
  stored verdict yet). This is not a leftover cleanup item — it is a closed decision in
  `docs/architecture/orchestrate-state-machine.md`'s "The `--fast` Decision" section, with a
  named, checkable removal condition.
- **That removal condition is not yet met.** `--fast`'s plan-first row is retired "only once a
  research agent actually emits `implement_direct` in practice." Live evidence in
  `specs/state.json` shows exactly 4 tasks with a recorded `route_verdict_history` so far (778,
  781, 782, 785), and every one of them resolved its research round to `phased_plan` — zero
  observed `implement_direct` emissions. Removing the row now would act on evidence that does
  not exist yet, and would directly contradict 780's own documented rationale and its pinned
  "no-verdict invariance" fixture.
- **"Forced-phase special cases" are a different, unrelated mechanism** (`--force-phases`
  CLI forcing, `task_has_forced_phase()`), independent of route-verdict policy by design — it
  is a user-explicit override, not an automated default the policy's verdict mapping could ever
  "cover." No evidence found that it was intended to merge with route-verdict policy.
- **No second "redundant recovery path" was found.** `orchestrate-recover-outcome.sh` is itself
  a *consolidation* (three previously-separate recovery rules merged into one), not duplicate
  logic route-verdict policy makes redundant.
- **The files did not shrink — they grew.** `orchestrate-cycle-plan.sh` is 4438 lines (the
  description's own recorded baseline was "~3.5k"); `orchestrate-cycle-postflight.sh` is 3178
  lines (recorded baseline "~3k"). The growth is almost entirely the new route-verdict-policy
  machinery itself (`apply_route_verdict_policy`, `route_verdict_policy_refuse`, the divide/
  probe/hold_until arms, the rolling-dispatch and quota/watchdog work) — i.e., it is the thing
  786 was framed as cleaning up *after*, not dead weight left behind by it.
- **Real, actionable simplification opportunities do exist**, just narrower than the
  description's four-item list: (1) the Move 5 conclusion-stage step numbering has drifted
  (Step 7 is sequenced before Step 6 in the executable body), worth a cosmetic renumber at
  minimum, and the three-channel approval-gate design is a legitimate candidate for a scoped
  "fewer steps" pass *if* the mechanically-proven channel-separation invariant is preserved;
  (2) the measurement instrumentation the task's own MEASUREMENT section asks for does not yet
  exist in a form that could answer the question — only 4 data points exist, all from
  route-policy-series meta-infrastructure tasks, not a representative batch.
- **Recommended route verdict: `phased_plan`.** This is not a mechanical "delete superseded
  code" task; it requires a plan that (a) corrects the stale premise explicitly, (b) narrows
  DONE WHEN to what is actually actionable today, and (c) sequences conclusion-stage slimming,
  a doc/no-record-language pass, and a line-count audit as separate phases, while explicitly
  deferring `needs_research`/`--fast` removal behind the named, still-unmet condition — possibly
  adding the instrumentation needed to *detect* when that condition is met, rather than acting as
  if it already is.

## Context & Scope

This is a `meta` task whose edit target is the source store
(`agent-system/extensions/core/**`, resolved via `.claude-extensions.json`'s
`.extensions.core.source_dir`), never the deployed `.claude/**` tree. The task is the last in a
ten-task "orchestration route-policy series" (777–786); all eight of its direct dependencies
(778–785) are `completed`. The task's own GOAL asks to delete/merge mechanisms the just-landed
series "supersedes," slim the Move 4/5 conclusion stage, shrink two named scripts, rewrite three
docs, and record measurement figures from "the next real batch." The research question this
report answers is: *which of these are actually true/actionable given what 778–785 actually
built, and what should the plan do about the parts that are not.*

## Findings

### Codebase Patterns

**1. The `needs_research` fork and `--fast` are deliberately retained, not superseded — confirmed in the source's own design record.**

`docs/architecture/orchestrate-state-machine.md` (lines ~264–281, "### The `--fast` Decision")
states this as a closed decision made *during* task 780's implementation:

- `--fast` "survives" as an alias that only lowers reasoning effort. Its `not_started`
  plan-first routing row is "deliberately RETAINED by this policy: removing it would change the
  behavior the orchestration suites pin, in direct conflict with the no-verdict invariance...
  and no research agent emits `implement_direct` yet, so removing it would leave an
  un-researched task with no fast path at all. The row is removed only once a research agent
  actually emits `implement_direct` in practice — a condition on live agent behavior, not a
  point in this document's own history."
- "The `needs_research` fork stays live and compatible. A plan round's `research` verdict
  reaches the research group through this SAME policy function... the fork's own mechanism...
  is not removed or altered by this policy — the two mechanisms converge on the same `research`
  group through two different entry points... never conflicting."

This is not stale documentation lagging behind a since-completed removal — it is the *current*,
load-bearing state. `apply_route_verdict_policy()` only fires when a task already carries a
persisted `route_verdict` (`specs/state.json`); a genuinely fresh (`not_started`) task has no
prior round and therefore no verdict to act on at all. The research-first default / `--fast`
inversion is the bootstrap mechanism for exactly that gap — route-verdict policy structurally
cannot replace it, because the two answer different questions (what to do about an *existing*
verdict vs. what to do when none exists yet).

Tracing the series' own originating task descriptions confirms this was explicitly flagged as an
open question, not an assumed outcome. Task 780's own description (`specs/state.json`) reads:
"REPLACES: the needs_research fork and the `--fast` research skip... **Decide and document
whether `--fast` survives as an alias that only lowers reasoning effort or is removed.**" Task
780 decided: it survives. Task 786's description was written on 2026-12-06 — the same day task
780 was created but before any of 778–785, including 780 itself, had been implemented — so it
inherited the *question* rather than 780's eventual *answer*.

**2. The named removal condition is checkable and is not currently met.**

Querying `specs/state.json` for every task carrying `route_verdict_history` (the durable,
per-task record `apply_route_verdict_policy`/`route_verdict_policy_refuse` write to) returns
exactly four entries, all from the route-policy series itself:

| Task | Research-round verdict | Plan-round verdict |
|------|------------------------|---------------------|
| 778 | `phased_plan` | (no plan-round entry recorded) |
| 781 | `phased_plan` | `implement` |
| 782 | `phased_plan` | `implement` |
| 785 | `phased_plan` | `implement` |

Zero `implement_direct` emissions. The sample is small (4 tasks) and selection-biased (all are
large, infrastructure-shaped meta tasks in the same series — exactly the profile the
research-route-rubric's own calibration examples predict should resolve to `phased_plan`, not
`implement_direct`). Neither fact supports removing `--fast`'s plan-first row today: the
evidence the removal condition demands simply does not exist yet.

**3. "Forced-phase special cases" is a distinct, unrelated, user-explicit mechanism — not something route-verdict policy "covers."**

`scripts/lib/task-classification-lib.sh`'s `task_has_forced_phase()` and
`orchestrate-cycle-plan.sh`'s `canonical_force_phases_json`/`force_phases_remaining[]` implement
`--force-phases`/`--research`/`--plan`/`--implement` — an explicit, one-off user override that
structurally bypasses the triage classifier (and therefore `apply_route_verdict_policy` too) by
design: "an explicit forcing flag still admits one dispatch past this override... logged as an
audible bypass rather than granted silently." Nothing in the 778–785 series documentation
proposes merging or retiring this mechanism; it answers a different need (user wants phase X
right now) than route-verdict policy (the system's own default next move). No evidence supports
treating it as superseded.

**4. No second "redundant recovery path" was found.**

`orchestrate-recover-outcome.sh`'s own header states its purpose directly: it *replaced* three
separately-maintained recovery rules (single-task base/hard Stage 5, multi-task Stage MT-4) with
one shared reader of `.return-meta.json` outcomes — a consolidation that predates and is
independent of the route-verdict series. It is not duplicate logic the new policy makes
redundant; it is already the de-duplicated form. A grep across both target scripts and the
state-machine doc for other "deliberately retained," "superseded," or "stays live" language
(scanning for anything else in the same shape as findings #1–2 above) surfaced no additional
candidate — the `needs_research`/`--fast` pair appears to be the only mechanism the series
itself flagged as a live supersession question.

**5. The two target scripts grew during 778–785, they did not shrink.**

| Script | Description's recorded baseline | Measured now |
|--------|----------------------------------|---------------|
| `scripts/orchestrate-cycle-plan.sh` | ~3.5k lines | 4438 lines |
| `scripts/orchestrate-cycle-postflight.sh` | ~3k lines | 3178 lines |

`git log` confirms the growth is attributable to the route-policy series itself: recent commits
titled `task 785 phase 3: whole-run quota_exhausted stop in the cycle planner`, `task 782 phase
4: reachable creation-time implement_direct...`, `task 783 phase 6: integrated fixture batch and
redeploy`, `task 783 phase 4: rolling dispatch in Move 2/3`, etc. — all additive. The 4438-line
`orchestrate-cycle-plan.sh` now *contains* `apply_route_verdict_policy()`,
`route_verdict_policy_refuse()`, and the probe/divide/hold_until accept arms as its single
largest recent addition. A "shrink this script" plan item executed naively, without first
settling findings #1–4, risks measuring success by a line count that the very feature this task
exists to build on top of is responsible for growing.

**6. The Move 5 conclusion-stage body has a real, narrow, actionable defect: step numbering has drifted.**

`context/contracts/conclusion-stage.md`'s "## The Executable Stage Body" section is sequenced
Step 1, Step 2, Step 3, Step 4a, Step 4b, Step 4c, Step 5, **Step 7**, **Step 6** — Step 7
("Suggest next batch, and gate the edge write") is written before Step 6 ("Report") in file
order. This is consistent with accretion-without-renumbering (a later step inserted and numbered
for its own logical position rather than its file position) — exactly the kind of drift a
simplification pass should fix. Separately from the numbering, the stage is architecturally
substantial by design: three channels (direct fixes / agent-system-change evidence /
follow-up-task evidence), a mechanically-proven "Exactly-One-Channel Rule" (channel (a) may
fire only on its own approval, never another channel's), and two approval gates (channel (a)'s
own gate at Step 3, and Step 7's "gate the edge write"). The file's own text frames this
precision as load-bearing: "This invariant is the stage's load-bearing acceptance claim and is
proven mechanically, not only stated in prose." A "fewer steps, fewer approval gates" pass is a
real, legitimate design option, but it trades directly against that proven invariant and should
be scoped as a deliberate plan decision (which steps merge, which gate if any is dropped and
why that is still safe), not an incidental line-count reduction.

**7. The docs targeted for rewrite are not obviously carrying record-versioning language today.**

A scan of `docs/architecture/orchestrate-state-machine.md` for record-versioning markers
(`previously`, `no longer`, `used to`, `formerly`, `supersedes`, `withdrawn`, `(v1`/`(v2`) found
one match, and it is a *negative* instance written to deliberately avoid the pattern: "...a
condition on live agent behavior, not a point in this document's own history." This doc already
appears to have been authored with `no-record-versioning-in-deliverables.md` in mind. The rewrite
item in the task description may be substantially already satisfied for this file; `commands/
orchestrate.md` and `skills/skill-orchestrate/SKILL.md` were not scanned to the same depth in
this pass and should get the same check before a rewrite is scoped as new work rather than a
light verification pass.

### Generated/Derived Companion Surfaces

None identified. The target files (two scripts, three docs, one contract) are all hand-authored
source-store files with no generator regenerating them from another source.

## Recommendations

- **Correct the task description's premise before planning proceeds.** The plan should state,
  up front, that `needs_research`/`--fast` are deliberately retained per 780's own documented
  decision and that the named removal condition is not yet met — not attempt to silently narrow
  scope without saying why, and not attempt the removal anyway.
- **Do not remove the `needs_research` fork or `--fast`'s plan-first row in this task.** Removing
  them now would (a) act against evidence (zero observed `implement_direct` emissions in 4
  samples), (b) break the "no-verdict invariance" fixture `orchestrate-cycle-plan.sh`'s own test
  suite pins, and (c) strand a never-researched task with no fast path, exactly the failure mode
  780's decision was written to avoid.
- **Consider adding the missing piece instead: instrumentation to detect when the removal
  condition is met.** Rather than removing the row speculatively, a cheap, well-scoped addition
  (e.g., a count or flag the next simplification pass can check — "has any research round ever
  emitted `implement_direct`") would let a *future* task act on real evidence rather than
  re-deriving this same finding from scratch. This is optional, not required by DONE WHEN as
  currently written.
- **Do not treat `--force-phases` as in scope for merging into route-verdict policy.** It is a
  distinct, intentional user-override mechanism.
- **Scope the Move 5 slimming narrowly and safely**: fix the Step 6/Step 7 ordering drift
  (cosmetic, low-risk, clearly worth doing); treat any reduction in approval-gate count as a
  deliberate, separately-justified design decision that explicitly re-proves (or consciously
  relaxes) the "Exactly-One-Channel Rule" invariant, not an incidental trim.
- **Re-derive the line-count-reduction DONE WHEN criterion.** "Line counts of
  orchestrate-cycle-plan.sh and orchestrate-cycle-postflight.sh drop materially" is not
  achievable by removing superseded code (findings #1–5 above: there is little to none to
  remove) without either (a) accepting that the measurement is premature until a future task's
  removal condition is met, or (b) finding genuine, independent simplification inside these
  files unrelated to the four named mechanisms (not investigated in this pass; a follow-up
  research question if the plan wants to pursue this).
- **Defer the MEASUREMENT section's wall-clock/plan-size figures to an actual future batch.**
  Only 4 route-verdict-history-bearing tasks exist today, all meta-infrastructure tasks from this
  same series — not a representative sample for comparing against the 150-task sf1-engine
  baseline. Recording a number now would be measuring the wrong population.
- **Re-check `commands/orchestrate.md` and `skills/skill-orchestrate/SKILL.md` for
  record-versioning language** before scoping their rewrite as substantial new work; they may,
  like `orchestrate-state-machine.md`, already be close to compliant.

## Decisions

- This report treats the task's four-item GOAL list as a hypothesis to verify, not a work order
  to execute verbatim — consistent with the series' own stated purpose (catching stale
  description premises) and with the explicit, documented decision inside the very dependency
  (780) this task's premise rests on.
- Verdict rationale favors `phased_plan` over `divide`: the remaining actionable work (premise
  correction + narrowed DONE WHEN, Move 5 numbering/gate-count decision, doc-rewrite
  verification, deferred-measurement documentation) is cross-cutting and sequenced rather than
  cleanly independent — the doc rewrite depends on what, if anything, is actually changed
  mechanically, so splitting into parallel children risks the same kind of premise drift this
  report is correcting.

## Risks & Mitigations

- **Risk**: a plan drafted from the original description's four-item list, without reading this
  report, re-derives the same false premise and attempts to remove `needs_research`/`--fast`.
  **Mitigation**: this report's Executive Summary and Recommendations state the correction
  explicitly and point to the exact doc section (`orchestrate-state-machine.md`'s "The `--fast`
  Decision") carrying the authoritative, already-landed decision.
- **Risk**: Move 5 slimming reduces approval gates without re-proving the channel-separation
  invariant, silently reopening the cross-channel-approval hazard `conclusion-stage.md` was
  written to prevent. **Mitigation**: scope any gate reduction as an explicit, separately
  justified plan phase with its own verification criterion naming the invariant.
- **Risk**: the line-count DONE WHEN criterion is kept as originally written and treated as a
  pass/fail bar despite there being little genuinely removable code today. **Mitigation**:
  re-derive the criterion in the plan rather than carrying it forward unchanged.

## Context Extension Recommendations

- **Topic**: Route-verdict-policy removal conditions.
- **Gap**: `docs/architecture/orchestrate-state-machine.md` names the `implement_direct`
  emission condition for `--fast` row removal in prose, but nothing in the codebase currently
  tracks or surfaces whether that condition has been met — a future task (or this one) has to
  re-derive it by hand from `route_verdict_history` each time, as this report did.
  **Recommendation**: if a future task adds the instrumentation suggested above, document the
  check site in `context/architecture/system-overview.md` or alongside the existing route-verdict
  contract so it is discoverable without re-running this research.

## Appendix

- Search queries/commands used: `grep -rln "needs_research"`, `grep -n "needs_research|
  research-first|forced_phase|forced-phase|apply_route_verdict_policy"` over
  `orchestrate-cycle-plan.sh`, `jq` queries over `specs/state.json` for dependency statuses,
  completion summaries, and `route_verdict_history` entries, `git log --oneline`/`git log -p`
  over `orchestrate-cycle-plan.sh`, `wc -l` over the six file-scope targets.
- References: `docs/architecture/orchestrate-state-machine.md` ("The `--fast` Decision", "The
  `needs_research` Fork" sections), `context/contracts/route-verdict.md`, `context/contracts/
  conclusion-stage.md`, `agents/planner-agent.md` (Stage 1.5, Stage 6c), `scripts/
  orchestrate-cycle-plan.sh`, `scripts/orchestrate-cycle-postflight.sh`, `scripts/lib/
  task-classification-lib.sh`, `scripts/orchestrate-recover-outcome.sh`.
