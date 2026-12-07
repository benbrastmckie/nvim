# Implementation Plan: Task #782

- **Task**: 782 - Task creation entry route estimate
- **Status**: [IMPLEMENTING]
- **Effort**: 7.25 hours
- **Dependencies**: None live. Research flagged a territory overlap with sibling task 783 on
  `orchestrate-cycle-plan.sh` and `skills/skill-orchestrate/SKILL.md`; 783 has landed and
  redeployed (HEAD `40e26e4cf`), so no dependency edge is needed. See Decision 7 for the ruling
  that `skill-orchestrate/SKILL.md` is not touched by this plan at all.
- **Research Inputs**: specs/782_task_creation_entry_estimate/reports/01_entry-route-estimate.md
- **Artifacts**: plans/01_creation-entry-route-estimate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `40e26e4cf` (every baseline figure below measured at this commit)

## Overview

Three task-creation paths (`/task`, `/meta`, `/spawn`) gain the ability to record an initial
route estimate on each created task, in the existing `route_verdict` shape with `phase:
"creation"` and `dispatch_seq: 0`. The orchestrator's landed route policy already consumes
`route_verdict` with no phase gate, so three of the plumbing pieces need no change at all; the
work is a narrowed creation-time verdict vocabulary, one centralizing validated write primitive
on `state-write.sh`, the guidance and write clauses at the three creation sites, and the one
coupled fix that makes `implement_direct` actually reachable at creation time (an admission-gate
relaxation plus a description-as-spec source for the implement dispatch). Two DONE WHEN fixtures
and a redeploy close it.

### Research Integration

The report's seven recommendations are adopted with four substantive narrowings, each ruled on
in `## Decisions` below. The report's central finding — that `apply_route_verdict_policy` already
consumes a creation-time verdict correctly for `light_plan`/`phased_plan` and actively refuses
only `implement_direct` — was re-verified at HEAD by direct read of
`scripts/orchestrate-cycle-plan.sh` lines 2464-2600 after 783's edits landed, and holds.

Three report claims were checked and corrected at plan time:

- **The `dispatch_seq: 0` tolerance is real.** Measured directly:
  `echo '[{"dispatch_seq":0}]' | jq -r '(.[-1].dispatch_seq // "null")'` prints `0`, and the
  absent-key case prints `null`. The guard at `orchestrate-cycle-plan.sh:2484` compares against
  the strings `"null"` and empty, so `0` passes. Confirmed, and Decision 1 converts it from an
  accident into a pinned contract.
- **A creation-time `needs_more_research` is NOT a free no-op**, contrary to the report's
  "safe no-op" characterization. `orchestrate-cycle-plan.sh:2778-2793` bumps
  `route_verdict_usage.research_rounds` by 1 whenever the accepted verdict's `to_group` is
  `research`, and bumps `route_verdict_usage.overrides` by 1 for every accepted verdict. Writing
  it at creation would therefore consume one of the task's three default `effort_budget`
  research rounds and one of its six `depth_budget` overrides for zero behavioural change. This
  drives Decision 2 (the creation set is three accelerating values, not five).
- **`skill-orchestrate/SKILL.md` does not need touching.** The report cited
  `orchestrate-triage-classify.sh`'s four-site co-change constraint; read at HEAD
  (`scripts/orchestrate-triage-classify.sh:68-85`), that constraint governs the status-to-group
  TABLE only. A creation-time verdict is an override applied after triage classification inside
  `apply_route_verdict_policy`, and this plan adds no triage group and no status row. See
  Decision 7, which also removes a real Gate 20 hazard.

One hazard the report did not surface, found at plan time, drives Decision 4: 29 suites under
`scripts/tests/` reference `state-write.sh` and 8 copy it into a sandbox with a hand-maintained
dependency list that `lint-fixture-dependency-declaration.sh` checks. An eager
`source lib/route-verdict-vocabulary.sh` in `state-write.sh` would break every one of them at
run time.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` is not set on this dispatch and `specs/ROADMAP.md` was not loaded; no roadmap
phases are added. This task is a member of the orchestration route-policy series named in its
own description (route_verdict_contract, research_agents_emit_route_verdict,
planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, then this
one), and is sequenced after the five landed predecessors whose mechanisms it extends.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch extracted two description lines matching a trigger-class shape. Both were checked;
the result is stated here even where it only confirms the description unchanged.

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — **CONFIRMED at
   HEAD.** `.claude-extensions.json` resolves the `core` extension's `source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`; every `Files to modify` entry
   below is under that path; `deploy-headless.sh` exists at
   `.claude/scripts/deploy-headless.sh` and its line 353 invokes
   `generate-context-line-counts.sh`, which Phase 6 relies on.
2. **The sf1-engine evidence figures** (research median 12 min, plan median 12 min, implement
   median 58 min; 30%/p75 47% wall-clock share; plans median 44KB vs summaries 8KB; 30/150
   plan-drift; 65/150 premise catches; 3-of-5 / 2-of-5 latest batch) — **NOT re-verified.** These
   are measurements of an external repository's `specs/` history, not of this repository, and
   nothing in this repository can confirm or refute them. They are motivational evidence for the
   GOAL's direction. **No phase's verification criterion below depends on any of these figures**,
   so their possible staleness cannot make any criterion in this plan wrong. They are not
   restated as fact anywhere in the phases.

### Measured Baselines (starting commit `40e26e4cf`)

Every figure below was measured at plan time, after 783 landed. All green, so every criterion
below is phrased absolutely rather than baseline-relative.

| Subject | Invocation | Measured |
|---------|------------|----------|
| `test-orchestrate-cycle-plan.sh` | `CORE_TEST_SUBJECT_MODE=source-store` | 663 passed, 0 failed |
| `test-orchestrate-build-dispatch.sh` | `CORE_TEST_SUBJECT_MODE=source-store` | 313 passed, 0 failed |
| `test-route-verdict-vocabulary.sh` | `CORE_TEST_SUBJECT_MODE=source-store` | 79 passed, 0 failed |
| `test-orchestrate-triage-classify.sh` | `CORE_TEST_SUBJECT_MODE=source-store` | 92 passed, 0 failed |
| Gate 20 | `verify-deploy.sh --only-gate 20 <repo-root>` | PASS, 4 checks, 0 failures |
| Gate 20 eager-load total | same | 75545 B / baseline 75600 B (**55 B headroom**) |
| Gate 20 `commands/orchestrate.md` | same | 23020 B / ceiling 23500 B |
| Gate 20 `skills/skill-orchestrate/SKILL.md` | same | 29359 B / ceiling 29500 B (**141 B headroom**, mode `hard`) |

**Gate 20 headroom is a hard plan constraint.** The eager set measured via
`measure-eager-context.sh` is: the parent-chain `CLAUDE.md` files, the predicted assembled
`.claude/CLAUDE.md`, and nine eager rules. **No file this plan edits is in that eager set**, and
Decision 7 keeps `skills/skill-orchestrate/SKILL.md` out of scope entirely — so neither the 55 B
nor the 141 B headroom is spent by this plan. No phase may edit any extension's
`merge-sources/claudemd.md`, any file under `rules/`, or the repo-root `CLAUDE.md`; doing so
would spend headroom this plan has not budgeted for.

### Verification Mechanism: the Selector-Driven Narrowed Pass, and the true-read declaration

Every non-final phase's `**Tier Justification**:` names this one recipe rather than freezing a
suite list, because the selected set is recomputed from the corpus and drifts as suites land.
The measured suite count per phase is recorded in that phase's own justification line as the
plan-time figure; the command below is what actually discharges it.

```bash
cd /home/benjamin/.config/nvim
source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh
SEL=$(suite_selection_select <this phase's Files to modify paths> | paste -sd,)
CORE_TEST_SUBJECT_MODE=source-store \
  bash agent-system/extensions/core/scripts/tests/run-all.sh --only "$SEL"
```

Two properties of this shape are load-bearing, not incidental:

- **Run the selector ONCE over the phase's whole path set**, never once per path with the results
  unioned by hand — `suite_selection_select` composes over the set and the two methods diverge.
  Drop the `__WHOLE_TREE__` sentinel and `index-entries.json` from the argument list (the former
  is slashless and resolves to nothing; the latter is a generated surface, not a touched source).
- **`CORE_TEST_SUBJECT_MODE=source-store` is this plan's declared true-read mechanism for every
  pre-redeploy phase** — Phases 1 through 5 edit the source store while the deployed `.claude/**`
  tree still holds the pre-edit copy, so `verify-touched.sh`'s default `deploy-tree-first`
  resolution would run the STALE deployed subject and report a clean, silent, wrong green. The
  source-store mode names the edited copy directly, which is the second of the three permitted
  true-read mechanisms. Every deployed-vs-source drift gate is correspondingly **deferred by name
  to Phase 6**, the `` `__WHOLE_TREE__` ``-declaring redeploy phase, and is not asserted clean
  before it. From Phase 6 onward the deployed tree is fresh and `verify-touched.sh`'s default
  resolution is correct again.

## Goals & Non-Goals

**Goals**:

- A narrowed, named creation-time verdict vocabulary with its own membership predicate, defined
  once in `scripts/lib/route-verdict-vocabulary.sh`.
- One validated, centralizing write primitive for a creation-time verdict, reachable from all
  three creation sites (none of which calls `update-task-status.sh`).
- `/task`, `/meta` (both interview and prompt modes) and `/spawn` each derive and write the
  estimate; `/meta`'s per-task estimate is shown in its own Stage 5 confirmation table so the
  user can object before any task is created.
- `implement_direct` is genuinely reachable at creation time: the admission gate admits the
  creation case AND the implement dispatch has a real spec source (the task description) with an
  explicit unvalidated-premise warning in its prose.
- The `dispatch_seq: 0` tolerance becomes a pinned, tested contract rather than an incidental
  jq-semantics accident.
- Both DONE WHEN fixtures pass: a self-contained-spec fixture routes to plan or implement, a
  code-claim fixture routes to research.
- Existing suites stay green; redeploy clean.

**Non-Goals** (each a deliberate exclusion with its reason):

- **`needs_more_research` and `divide` as creation-time verdict values.** Excluded by Decision 2
  and Decision 3 respectively, and refused by name at the write primitive.
- **Loosening `update-task-status.sh --route-verdict`'s postflight-only restriction.** That
  restriction is deliberate per `state-management-schema.md`'s Route Verdict Field section; the
  creation path gets its own narrower primitive instead (Decision 4).
- **Editing `skills/skill-orchestrate/SKILL.md` or the triage status-to-group table.** Decision 7.
- **A new lint enforcing the canonical creation-facing paragraph verbatim across the three
  sites.** `lint-agent-contracts.sh` Check Q does this for research agents, but the three
  creation sites are heterogeneous (a command, a workflow doc plus an agent, a skill) and only
  one is an agent. The canonical paragraph plus the centralized write primitive already address
  the drift risk the report named; a fourth lint for three files is cost the DONE WHEN does not
  ask for.
- **Resolving the `report` vs `research` artifact-type split.** Found at plan time:
  `skills/skill-spawn/SKILL.md:509` writes `"type": "research"` while every consumer of a report
  artifact (`orchestrate-build-dispatch.sh`'s `--spec-from-report` resolution, the plan phase's
  `research_artifact` read) selects `.type == "report"`, and live `specs/state.json` carries
  only `report`/`plan`/`summary`. The split is system-wide, not local: `skills/skill-status-sync/SKILL.md:259`
  and `context/patterns/inline-status-update.md` also use `research`. Changing only skill-spawn
  would deepen the inconsistency. For this task's purposes the gap is already closed benignly —
  a `/spawn` child's accepted `implement_direct` falls to the description-as-spec source Phase 4
  adds, which is correct if suboptimal, never broken. Recorded as a follow-up, not fixed here.
- **Creation-time `divide` support in the policy.** No `apply_route_verdict_policy` divide-arm
  change; Decision 3 forbids the verdict at the write layer instead.

## Decisions

These are the rulings the dispatch asked for explicitly, plus the three the plan-time
measurements forced.

**Decision 1 — make the `dispatch_seq: 0` tolerance explicit; do not rely on it silently.**
The guard at `orchestrate-cycle-plan.sh:2484` admits `dispatch_seq: 0` because jq's `//`
substitutes only on `null`/`false` (measured, see Premise Re-Validation). That is a true fact
about jq, not a designed contract, and a future tidy-up — rewriting `// "null"` as a
`.dispatch_seq > 0` test, or normalizing the seq to a positive integer — would silently break
every creation-time verdict with no test failing. The guard's *logic* is left unchanged (it is
already correct); what Phase 4 adds is a comment at the guard naming `dispatch_seq: 0` as the
creation sentinel it deliberately admits, a pointer to the contract doc, and a regression case
in `test-orchestrate-cycle-plan.sh` that fails if the tolerance is ever removed. Cheap, no
behaviour change, and converts an accident into a contract. Relying on the accident without
pinning it is the real maintenance hazard worth naming.

**Decision 2 — the creation-time set is three accelerating values, not five.**
`ROUTE_VERDICT_CREATION_VALUES=(implement_direct light_plan phased_plan)`. A creation-time
estimate exists to propose starting *earlier* than the default; "start at research" IS the
default (`orchestrate-triage-classify.sh`'s `not_started` row), so recording it needs no field.
`needs_more_research` is excluded on measured grounds, not aesthetic ones: an accepted
creation-time `needs_more_research` costs one `effort_budget` research round and one
`depth_budget` override (`orchestrate-cycle-plan.sh:2778-2793`) to produce exactly the group the
task would have taken anyway. The write primitive refuses it by name with an error telling the
author to omit the field instead. **Absence of `route_verdict` on a created task means
"start at research", documented as such.** This deliberately avoids touching the budget-accounting
logic in a file 783 just edited.

**Decision 3 — `divide` is refused at creation time.** It is a member of the research-round set
and is therefore a legal history-entry value in general, but at creation the three sites are
already creating tasks: "divide this task" is expressible by creating the children directly.
Permitting it would let `apply_route_verdict_policy`'s divide arm set a task to live-`blocked`
with child dependencies seconds after it was created, for no gain over having created the
children. Refused by name at the write primitive. This is why the creation set is defined as its
own three-member array rather than as "the research set minus nothing".

**Decision 4 — one centralizing primitive on `state-write.sh`, binding rather than targeting,
with a lazy library source.** Three sub-rulings:

- *Adopt the primitive.* The report's three-divergent-inline-jq-filters risk is real; a
  `--route-verdict-creation=<json>` flag on `state-write.sh` centralizes validation and sentinel
  synthesis in one place. `update-task-status.sh --route-verdict` cannot be reused: it is
  postflight-restricted by design and none of the three creation sites calls it.
- *It BINDS, it does not TARGET.* The flag validates the payload, synthesizes
  `{verdict, phase: "creation", dispatch_seq: 0, timestamp, disposition: "accepted"}`, and binds
  two extra jq variables (`$route_verdict`, `$route_verdict_history_entry`) that the caller's own
  filter spends — exactly as `--allocate-into` binds `$new_num` rather than mutating an entry
  itself. This is required, not stylistic: `state-write.sh` is a filter executor with a binding
  surface, the three sites build their entry in three different shapes (`/task` prepends with a
  literal number, `/meta` and `/spawn` append under `--allocate-into`), and all three must stay
  **one** `state-write.sh` call. A targeting flag would need entry-identification logic that
  works across all three shapes; a binding flag needs none.
- *Close the binding hole with a recording assertion.* The weakness of binding is a caller that
  passes the flag and forgets to spend it. The flag therefore carries a post-write assertion in
  the same shape `--allocate-into` already uses: after the write, some `active_projects` entry
  must carry a `route_verdict_history` entry with `dispatch_seq: 0` and the given verdict, or the
  call fails loudly.
- *Source the vocabulary library LAZILY, inside the flag's own handling block.* Measured at plan
  time: 29 suites under `scripts/tests/` reference `state-write.sh` and 8 copy it into a sandbox
  with a hand-maintained dependency list `lint-fixture-dependency-declaration.sh` checks.
  `state-write.sh` today sources exactly `lib/common.sh`, `lib/project-number-inuse.sh` and
  `deploy-root-guard.sh`. An eager fourth `source` would break every sandbox fixture that copies
  the first three but not the fourth, at run time, with a bare "No such file or directory". A
  lazy source inside the flag block leaves every existing fixture byte-for-byte unaffected
  (none passes the flag), and must still fail CLOSED and loudly when the library is missing
  *and* the flag was passed.

**Decision 5 — `is_route_verdict_value_for_phase` learns a third phase, rather than the new flag
calling the research-set predicate directly.** Both work for the immediate need. Teaching the
wrapper makes `"creation"` a first-class member of the phase vocabulary, so a future consumer
that reads a history entry's `phase` field and checks the value against it — the obvious
tightening of `validate-state.sh` Check 15, which today checks union membership only and would
pass a bare `"implement"` written by creation-time mistake — gets the right answer instead of a
fail-closed `false`. The `creation` arm routes to `is_route_verdict_creation_value`, so the
three-member narrowing is expressed once.

**Decision 6 — enable `implement_direct` at creation, with a distinct spec-source flag and a
named second refusal gate.** The dispatch asked whether this is safe to enable at all. Ruling:
yes, with three guards that together make a wrong estimate recoverable rather than silent.

- *The gate relaxation is narrow and keyed on the sentinel.* `implement_direct_no_report` keeps
  its current behaviour for every non-creation verdict. When the history's last entry carries
  `phase == "creation"`, the report count is not the admissible spec source; the task's own
  `.description` is. If that description is absent or below a minimum substantive length, the
  verdict is refused under a **new, distinct** gate name
  (`route_verdict_policy:implement_direct_no_spec_source`) rather than the existing one — the two
  refusals have different remedies and must stay distinguishable in `route_verdict_history`'s
  `disposition` string and in the cycle's stderr line.
- *A sibling `--spec-from-description` flag, never a silent fallback inside
  `--spec-from-report`.* That flag's own header pins a BYTE-IDENTICAL-WHEN-ABSENT invariant and a
  documented two-step resolution, and its composed prose says in as many words "The research
  report named above is the work list". A hidden fallback would make that prose false with no
  flag-level signal and would leave `spec_report_path` rendered empty. A distinct flag keeps each
  flag's prose honest, keeps the report path byte-identical, and makes the cycle-plan forwarding
  explicit.
- *The counterweight to a wrong estimate is an explicit premise obligation in the dispatch
  prose.* The real risk the dispatch named — a wrong estimate skips research on something that
  needed it — is not eliminated by any gate, because no gate can read a description's truth. What
  closes it is that the implementer is told, in the composed "## Spec (No Plan — Description)"
  section, that **no research round validated any claim this description makes about current
  code**, and that it owes premise re-validation against live state before acting, per the
  Carried-Figure Discipline machinery that already exists for exactly this. The upside the task's
  evidence names (skipping a wasted research round on a self-contained spec) is preserved; the
  downside degrades to "the implementer checks the premises itself", which is strictly better
  than today's "the estimate is silently refused and nobody learns why".
- *The two sub-parts land in ONE phase.* The report's own Risk row says a gate relaxation
  shipped without the spec source is as broken as no relaxation. Phase 4 carries both.

**Decision 7 — `skills/skill-orchestrate/SKILL.md` is out of scope.** The four-site co-change
constraint in `orchestrate-triage-classify.sh:68-85` binds on the status-to-group table; this
plan adds no triage group and changes no status row, because a creation-time verdict is an
override applied after classification. Keeping that file out of scope also removes a measured
hazard: Gate 20 runs its per-file ceilings in `hard` mode and that file sits 141 B under its
29500 B ceiling, so any prose addition there would likely fail Gate 20 at redeploy.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An eager `source` of the vocabulary library in `state-write.sh` breaks sandbox fixtures (8 copy it; 29 reference it) | H | H if done eagerly | Decision 4's lazy source inside the flag block; Phase 2's criteria run the measured 8-suite copy set plus the fixture-dependency lint |
| Gate 20's 55 B eager-load headroom or 141 B `skill-orchestrate/SKILL.md` headroom is spent by a doc edit | H (Gate 20 sub-check B is `fail()` always; C is `fail()` in `hard` mode) | L given Decision 7 | No phase edits the eager set or `skill-orchestrate/SKILL.md`; Phase 6 re-runs Gate 20 and compares against the recorded 75545/29359 B figures |
| A creation-time `implement_direct` skips research on a description whose premises were wrong | M | M | Decision 6's three guards: narrow sentinel-keyed relaxation, substantive-description check with its own named refusal gate, and an explicit unvalidated-premise obligation in the composed dispatch prose |
| Gate relaxation lands without the spec source (or vice versa), leaving `spec_report_path` empty in a real dispatch | H | L | Both sub-parts are in Phase 4, with a Phase 4 criterion that asserts a composed dispatch file carries a non-empty description spec |
| A future refactor removes the `dispatch_seq: 0` tolerance with no test failing | M | M over time | Decision 1's comment plus the Phase 4 regression case |
| A new test suite lands unregistered and `lint-unit-integration-boundary.sh` or `test-manifest-scripts-sync.sh` fails | M | M (easy to forget) | Phase 2 declares `manifest.json` and `scripts/tests/suite-classification.data` in its own `Files to modify` and runs both lints in its criteria |
| `index-entries.json` `line_count` drifts for the edited `context/**` files | L | H (every `context/**` edit moves it) | Declared per phase; `deploy-headless.sh:353` auto-repairs via `generate-context-line-counts.sh` in Phase 6. Rule R is advisory, not commit-blocking — confirmed: no pre-commit hook and no `settings.json` hook invokes `check-extension-docs.sh` |
| Three creation sites' guidance drifts apart over time | M | M | One canonical creation-facing paragraph in the rubric, copied verbatim; validation and sentinel synthesis centralized in one flag (Decision 4) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 (Phase 3); 1 (Phase 4) |
| 4 | 5 | 3, 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 3 and 4 touch disjoint file sets
(creation-site markdown vs. orchestrate scripts) and may run concurrently.

---

### Phase 1: Creation-time verdict vocabulary and contract documentation [COMPLETED]

**Goal**: Define the three-member creation-time narrowing of the research-round set once, in the
sourced library every validator already consumes, and document it as a second producer in the
two contract files that today describe exactly one.

**Tasks**:

- [x] In `scripts/lib/route-verdict-vocabulary.sh`, add `ROUTE_VERDICT_CREATION_VALUES=(implement_direct light_plan phased_plan)`
      with the same `# shellcheck disable=SC2034  # Exported public contract` annotation the two
      existing arrays carry, and a header comment stating that this is a NARROWING of the
      research set (not a third independent set) and naming Decision 2's and Decision 3's reasons
      for the two exclusions. *(completed)*
- [x] Add `is_route_verdict_creation_value <value>`, in the same shape as the two existing
      membership predicates. *(completed)*
- [x] Extend `is_route_verdict_value_for_phase`'s `case` with a `creation)` arm routing to
      `is_route_verdict_creation_value`. Leave the `*) return 1` fail-closed default intact. *(completed)*
- [x] Extend the file's "Usage (after sourcing)" header block to document the new array, the new
      predicate, and the third accepted `<phase>` value. *(completed)*
- [x] Add cases to `scripts/tests/test-route-verdict-vocabulary.sh`: each of the three values
      accepted by `is_route_verdict_creation_value`; `needs_more_research` and `divide` REFUSED by
      it (the two Decision 2/3 exclusions, asserted explicitly so a future widening fails here);
      every plan-round-only value refused; `is_route_verdict_value_for_phase creation <v>` agreeing
      with the predicate for all eight research-plus-plan values; and an unknown phase string still
      failing closed. *(completed: 104 passed, 0 failed, up from baseline 79)*
- [x] In `context/contracts/route-verdict.md`, add a `### The creation-time narrowing of the research set`
      subsection under `## The Two Closed Sets`. Phrase it as a narrowing so the `## The Two
      Closed Sets` heading stays true — do NOT introduce a third set or retitle that heading.
      State the three members, the two exclusions with their reasons, and that absence of
      `route_verdict` on a created task means "start at research". *(completed)*
- [x] In the same file, extend `## Verdict-History Bound` to name the creation-time producer
      alongside `update-task-status.sh --route-verdict`, documenting `phase: "creation"` and
      `dispatch_seq: 0` as a fixed, deliberate sentinel pair rather than a real dispatch seq, and
      stating why `0` can never collide (every real `dispatch_seq` is minted from 1 upward). *(completed)*
- [x] In `context/reference/state-management-schema.md`'s `### Route Verdict Field` section, add
      the second-producer paragraph with the same sentinel documentation. *(completed)*
- [x] In `context/schemas/state-schema.json`, widen the `route_verdict_history.items.properties.phase`
      **description** from "research or plan" to include `creation`. Do NOT add an `enum` — the
      field has no enum today and adding one is a separate, wider decision. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: This phase changes a sourced library's public surface
(`is_route_verdict_value_for_phase` gains an arm; two new exported names) whose call sites span
`update-task-status.sh` and `validate-state.sh`, so the one-hop dependent set must build — the
covering check is the Selector-Driven Narrowed Pass recipe above, run over this phase's own
`Files to modify` paths, which the selector resolved to 21 suites when measured at plan time.

**Scope Hypothesis**: This phase asserts that `scripts/lib/route-verdict-vocabulary.sh` has
exactly two sourcing consumers in core (`scripts/update-task-status.sh:388-407`,
`scripts/validate-state.sh:585-604`), and that `state-schema.json`'s `phase` property carries a
description but no `enum`. Confirm both at HEAD with
`grep -rn "route-verdict-vocabulary.sh" agent-system/extensions/core/scripts/` and by reading
the schema property, before editing; a third consumer would widen this phase's dependent set.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` - add the creation array, its predicate, the third phase arm, and header docs
- `agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` - add the creation-set cases, including the two explicit exclusions
- `agent-system/extensions/core/context/contracts/route-verdict.md` - add the narrowing subsection and the second-producer paragraph
- `agent-system/extensions/core/context/reference/state-management-schema.md` - add the second-producer paragraph to Route Verdict Field
- `agent-system/extensions/core/context/schemas/state-schema.json` - widen the history `phase` description only
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the three edited `context/**` files each move their own `line_count` entry. Rule R is advisory, not commit-blocking (no pre-commit or `settings.json` hook invokes `check-extension-docs.sh`), so regeneration is deferred to Phase 6's `deploy-headless.sh` run, which calls `generate-context-line-counts.sh` at line 353; the declaration is owed here regardless

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` passes with 0 failed and a case count strictly greater than the measured baseline of 79.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` still reports 663 passed, 0 failed (unchanged — this phase adds no policy behaviour).
- The Selector-Driven Narrowed Pass over this phase's touched paths reports 0 failed.
- `python3 -c "import json; json.load(open('agent-system/extensions/core/context/schemas/state-schema.json'))"` exits 0.
- `grep -n '## The Two Closed Sets' agent-system/extensions/core/context/contracts/route-verdict.md` still matches — the heading was not retitled.

---

### Phase 2: The creation-safe write primitive on state-write.sh [COMPLETED]

**Goal**: Give the three creation sites one validated, single-call way to record a creation-time
verdict, with the sentinel synthesized in exactly one place and a recording assertion that
catches a caller who passes the flag but never spends the binding.

**Tasks**:

- [x] Add `--route-verdict-creation=<json>` to `state-write.sh`'s argument parser, following the
      `--audit-verdict`/`--allocate-into` precedent in the same `while`/`case` block. Extend
      `usage()`. *(completed)*
- [x] Inside the flag's own handling block — **not** at the top of the file — resolve and source
      `lib/route-verdict-vocabulary.sh`, using the same deploy-tree-first / source-store-fallback
      candidate-list idiom `update-task-status.sh:388-407` already uses. Fail CLOSED with a named
      error if the library cannot be found while the flag was passed. Do NOT add a fourth
      top-level `source` (Decision 4; measured: 8 sandbox fixtures copy `state-write.sh` with a
      hand-maintained three-entry dependency list). *(completed)*
- [x] Validate the payload: must parse as a JSON object; `.verdict` non-empty AND a member per
      `is_route_verdict_value_for_phase creation`; `.rationale` non-empty; `.evidence` present and
      an array. Mirror `update-task-status.sh:578-602`'s error-message shapes. *(completed)*
- [x] Refuse `needs_more_research` and `divide` with their own distinct, actionable messages:
      `needs_more_research` says to omit the field entirely because absence already means "start
      at research" and writing it would consume an `effort_budget` round and a `depth_budget`
      override for no behaviour change; `divide` says to create the children directly instead.
      These two messages are the user-facing form of Decisions 2 and 3 and must name the reason,
      not just the refusal. *(completed)*
- [x] Synthesize and bind: `$route_verdict` (the validated payload object) and
      `$route_verdict_history_entry` (`{verdict, phase: "creation", dispatch_seq: 0, timestamp,
      disposition: "accepted"}`), appended to `JQ_ARGS` via `--argjson` and registered in
      `ALL_BOUND_NAMES` exactly as the existing binding flags do. *(completed)*
- [x] Add the post-write recording assertion: after a successful (non-`--dry-run`) write, assert
      that some `active_projects` entry carries a `route_verdict_history` entry with
      `dispatch_seq == 0` and the given `verdict`; fail loudly, naming the unspent binding, when
      it does not. Model the failure shape on `--allocate-into`'s existing recording assertion.
      *(completed)*
- [x] Honour `--dry-run`: print what would be written and run no assertion, matching the script's
      existing dry-run posture. *(deviation: altered — the dry-run path DOES run the recording
      assertion, against the staged preview, exactly as `--allocate-into`'s own dry-run branch
      already does for its own recording assertion; "no write" is honoured, "no assertion" is
      not, because the established precedent this phase is told to follow for the assertion
      itself already runs it under dry-run, and doing otherwise would let a dry run silently miss
      the one failure mode this flag exists to catch)*
- [x] Create `scripts/tests/test-state-write-route-verdict-creation.sh` covering: each of the
      three accepted values written end-to-end and read back from a sandbox `state.json`;
      `needs_more_research` and `divide` each refused with a non-zero exit and the reason in
      stderr; a malformed payload (non-object, empty rationale, missing/non-array evidence) each
      refused; the synthesized history entry carrying exactly `dispatch_seq: 0` and
      `phase: "creation"`; the recording assertion firing when the filter does not spend the
      binding; composition with `--allocate-into` in one call; and `--dry-run` writing nothing.
      Declare `lib/route-verdict-vocabulary.sh` in the suite's `REQUIRED_*` dependency array
      alongside the three libs `state-write.sh` already needs. *(completed: 18 passed, 0 failed)*
- [x] Register the new suite: add `tests/test-state-write-route-verdict-creation.sh` to
      `manifest.json`'s `provides.scripts`, and add its classification row to
      `scripts/tests/suite-classification.data` (`lint-unit-integration-boundary.sh` fails loudly
      on an unclassified discovered suite). *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: `state-write.sh` is the repository's single state-writing primitive and
is referenced by 29 suites (8 of which copy it into a sandbox), so its blast radius is genuinely
cross-cutting — the selector resolved this phase's `Files to modify` paths to 77 suites when
measured at plan time, effectively the whole battery, which no tier below `full` covers; the
discharging check is the Selector-Driven Narrowed Pass recipe above over that same path set,
plus the new suite this phase creates (which the selector cannot yet return, since it does not
exist at selection time).

**Scope Hypothesis**: This phase asserts, from plan-time measurement, that `state-write.sh`
sources exactly three files (`lib/common.sh:209`, `lib/project-number-inuse.sh:214`,
`deploy-root-guard.sh:216`); that 8 suites copy `state-write.sh` into a sandbox and 29 reference
it; and that test suites are manifest-registered (209 `tests/` entries in
`provides.scripts`). Confirm each at HEAD before editing —
`grep -nE '^\s*(\.|source) ' agent-system/extensions/core/scripts/state-write.sh`,
`grep -rlE 'cp .*state-write\.sh|REQUIRED.*state-write' agent-system/extensions/core/scripts/tests/*.sh | wc -l`,
and the manifest read. A higher copy count widens this phase's criteria but not its design.

**Files to modify**:
- `agent-system/extensions/core/scripts/state-write.sh` - add the flag, its lazy library source, validation, the two named refusals, the two bindings, and the recording assertion
- `agent-system/extensions/core/scripts/tests/test-state-write-route-verdict-creation.sh` - new focused suite (created, not corrected)
- `agent-system/extensions/core/manifest.json` - register the new suite in `provides.scripts`
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - add the new suite's unit/integration row

**Verification**:
- The new suite `test-state-write-route-verdict-creation.sh` passes with 0 failed.
- The Selector-Driven Narrowed Pass over this phase's touched paths reports 0 failed; in
  particular `test-lint-fixture-dependency-declaration.sh`, `test-lint-unit-integration-boundary.sh`
  and `test-manifest-scripts-sync.sh` are green, proving the two registration obligations were met
  and the lazy source broke no fixture's dependency list. Under `/orchestrate` this scoped pass is
  this phase's own in-dispatch obligation and the complete gate battery is deferred to the
  orchestration close; a standalone run discharges the battery directly.
- `bash agent-system/extensions/core/scripts/state-write.sh '.' --session-id test --route-verdict-creation='{"verdict":"needs_more_research","rationale":"x","evidence":[]}'`
  exits non-zero with the omit-the-field reason in stderr; the same with `"divide"` exits non-zero
  with the create-children-directly reason.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` still reports 0 failed.

---

### Phase 3: Rubric guidance and the three creation-site writes [COMPLETED]

**Goal**: Each of the three creation paths derives an entry-route estimate from the cheap signals
available at creation — the description text alone — and records it through Phase 2's primitive in
the same single `state-write.sh` call that creates the task.

**Tasks**:

- [x] In `context/contracts/research-route-rubric.md`, add a `## Creation-Time Estimate (Cheap
      Signals Only)` section. State which of the five existing signals are even partially
      available before any round has run: Signal 1 is available only as "does this description
      ASSERT facts about current code?" (the assertion is visible; its truth is not checkable
      here), Signals 3 and 4 only as far as the description itself names files or independent
      pieces, Signal 2 and Signal 5 effectively not at all. Give the decision rule: a description
      asserting checkable facts about current code gets NO field (start at research); a
      self-contained spec gets `implement_direct` when it is itself a complete work list for a
      small single-area change, `light_plan` when it needs edit sites named, `phased_plan` when it
      has a real dependency order. State explicitly that omission is the default and the common
      case, and that `needs_more_research`/`divide` are refused at the write layer with reasons.
- [x] In the same file, add a `## Canonical Creation-Facing Paragraph` fenced block, in the same
      copy-character-for-character style the existing `## Canonical Agent-Facing Paragraph` uses,
      naming the three-member set, the omission default, and the `--route-verdict-creation` write
      path. Do not add a lint for it (recorded Non-Goal).
- [x] In `commands/task.md`, add a Step 5.7 (after 5.6's escape hatch, before Step 6) deriving
      `$entry_route_verdict` from `$improved_desc` per the rubric section, embedding the canonical
      paragraph verbatim, and defaulting to empty (omit). Extend Step 6's single
      `state-write.sh` call with `--route-verdict-creation` passed only when the derivation
      produced a value, and add the two conditional `route_verdict` / `route_verdict_history`
      clauses to its jq filter following the established set-then-`del`-when-absent pattern
      `topic` and `declared_abandon_*` already use. Keep it ONE call.
- [x] In `context/workflows/meta-interview.md`, add an Interview Stage 4.8 (after 4.7
      LandingTargetDeclaration, before Stage 5) deriving a per-task estimate into
      `entry_route_cells[]`. **No AskUserQuestion** — this is a derivation, not a prompt. Add an
      `Entry Route` column to Stage 5's `Tasks to Create` table and a column-legend paragraph in
      the same style the `Backlog Check` and `Landing Target` column legends use, so the user can
      object via the existing "Revise" option before any task is created. Mirror the derivation
      into Prompt Mode (Step 4.5/Step 5) so both modes write the field.
- [x] In `agents/meta-builder-agent.md`, extend the per-task `state-write.sh --allocate-into`
      loop with the conditional `--route-verdict-creation` argument and the matching filter
      clauses, and update the illustrative "state.json Entry shape" JSON block to show
      `route_verdict`/`route_verdict_history` as conditionally present. Keep it ONE call per task.
- [x] In `skills/skill-spawn/SKILL.md`, add a derivation step before Stage 11 and extend Stage
      11's per-task `state-write.sh` call the same way. State in that step what Recommendation 5
      of the research report established: a spawned child already starts at
      `status: "researched"`, so its estimate is asking whether the child can skip straight to
      `implement_direct` or to a specific plan tier, never whether it can skip research (already
      skipped). Do NOT change the `artifacts[].type` value (recorded Non-Goal).

**Timing**: 1.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: Every edit here is prose and embedded shell directives in five
independently lint-scanned markdown files, with no cross-file signature change and no new
executable surface — the covering check is the Selector-Driven Narrowed Pass recipe above over
this phase's own `Files to modify` paths, which the selector resolved to 40 suites when measured
at plan time, dominated by the corpus-wide markdown lints that own these five files.

**Scope Hypothesis**: This phase asserts that each of the three sites writes its task entry in
exactly ONE `state-write.sh` call today (`commands/task.md` Step 6,
`agents/meta-builder-agent.md`'s `--allocate-into` loop, `skills/skill-spawn/SKILL.md` Stage 11
at line ~496), and that `meta-interview.md` has no existing per-task route-estimate stage. Confirm
by reading each site before editing; if any site has gained a second write, the "keep it ONE call"
task becomes a refactor the phase must either absorb or report.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/research-route-rubric.md` - add the creation-time section and the canonical creation-facing paragraph
- `agent-system/extensions/core/commands/task.md` - add Step 5.7 and extend Step 6's single write
- `agent-system/extensions/core/context/workflows/meta-interview.md` - add Stage 4.8, the Stage 5 Entry Route column and its legend, and the Prompt Mode mirror
- `agent-system/extensions/core/agents/meta-builder-agent.md` - extend the per-task write loop and the illustrative entry shape
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` - add the derivation step and extend Stage 11's write
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `research-route-rubric.md` and `meta-interview.md` are indexed `context/**` files whose `line_count` entries move. Advisory (not commit-blocking) per Phase 1's note; regenerated in Phase 6

**Verification**:
- The Selector-Driven Narrowed Pass over this phase's touched paths reports 0 failed.
- Each of the three creation sites still contains exactly one `state-write.sh` invocation for the
  task entry: verified by reading each site's write block, not by a bare occurrence count (a
  count would also match the unrelated `next_project_number` write in skill-spawn).
- The canonical creation-facing paragraph appears character-for-character identical in the rubric
  and at each of the three sites, verified by `diff` against the fenced block rather than by eye.
- `grep -c 'AskUserQuestion' agent-system/extensions/core/context/workflows/meta-interview.md`
  is unchanged from its pre-edit value — Stage 4.8 added no prompt.

---

### Phase 4: Reachable creation-time implement_direct, and the sentinel made explicit [COMPLETED]

**Goal**: Close the one place the landed mechanism actively refuses a creation-time verdict, with
both halves of the coupled fix in this single phase, and pin the `dispatch_seq: 0` tolerance so a
future refactor cannot silently remove it.

**Tasks**:

- [x] In `scripts/orchestrate-cycle-plan.sh`, at the unresolvable-`verdict_seq` guard
      (currently ~line 2484), add a comment naming `dispatch_seq: 0` as the creation sentinel this
      guard deliberately admits, stating that jq's `//` substitutes only on `null`/`false` so `0`
      survives as the literal `"0"`, and pointing at `context/contracts/route-verdict.md`'s
      creation-narrowing subsection. Change no logic here — the guard is already correct.
- [x] In the same file's `implement_direct` admission gate (currently ~lines 2580-2595), branch on
      `rphase == "creation"`: in that branch the report count is not consulted at all; instead the
      task's own `.description` from `specs/state.json` must be present and above a minimum
      substantive length. Refuse under the NEW gate name
      `route_verdict_policy:implement_direct_no_spec_source` when it is not. Leave the
      non-creation path's `implement_direct_no_report` behaviour byte-identical. Preserve the
      existing `|| _rvp_report_count=0` `set -e`/`pipefail` guard idiom on whichever `find` call
      survives.
- [x] Declare `route_spec_from_description` alongside the existing `route_spec_from_report`
      associative array, set it on the accepted creation-time `implement_direct` path, and
      forward `--spec-from-description` from the `build_args` block (alongside the existing
      `--spec-from-report` line, ~line 3948) when the group is `implement`. The two flags are
      mutually exclusive per dispatch; assert that rather than letting both be forwarded.
- [x] In `scripts/orchestrate-build-dispatch.sh`, add a `--spec-from-description` flag: parse it,
      document it in the header block beside `--spec-from-report`'s own paragraph including the
      same BYTE-IDENTICAL-WHEN-ABSENT statement, resolve the task description from
      `specs/state.json` for this task number, and refuse loudly if both spec flags are given.
- [x] Emit a `## Spec (No Plan — Description)` section in place of `## Plan` when that flag is
      active, following the existing `## Spec (No Plan)` block's structure (static prose
      interpolating only resolved values, so `cycle_plan_dispatch_hash()`'s strip pattern needs no
      extension). The prose MUST state that no research round validated any claim this
      description makes about current code, and that the implementer owes premise re-validation
      against live state before acting on any such claim — this is Decision 6's counterweight, not
      optional framing. Carry forward the existing block's commit-per-green-sub-step mandate,
      summary obligation, and `full`-deferral sentences.
- [x] Add cases to `scripts/tests/test-orchestrate-cycle-plan.sh`: the `dispatch_seq: 0`
      regression case (a creation-phase history entry is NOT refused as unresolvable); a
      creation-phase `implement_direct` with a substantive description accepted and
      `route_spec_from_description` set; the same with an absent or trivial description refused
      under the new gate name, with that name appearing in the written `disposition` string; a
      NON-creation `implement_direct` with no report still refused under the original
      `implement_direct_no_report` name (the byte-identical assertion).
- [x] Add cases to `scripts/tests/test-orchestrate-build-dispatch.sh`: `--spec-from-description`
      renders the new section with a non-empty description and the unvalidated-premise sentences;
      absent, the composed file is byte-identical to a pre-flag build; both flags together exit
      non-zero.

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: The forwarded flag set in `orchestrate-cycle-plan.sh` and the accepted
flag set in `orchestrate-build-dispatch.sh` must agree across two files, so the one-hop dependent
set is the orchestrate dispatch chain — the covering check is the Selector-Driven Narrowed Pass
recipe above over this phase's own `Files to modify` paths, which the selector resolved to 30
suites when measured at plan time.

**Scope Hypothesis**: This phase asserts the current line neighbourhoods measured at plan time —
the unresolvable-seq guard at `orchestrate-cycle-plan.sh:2484`, the `implement_direct` gate at
2580-2595, the `route_spec_from_report` declaration at 2798 and its forwarding at 3948, and
`orchestrate-build-dispatch.sh`'s `--spec-from-report` resolution at 386-396 with its prose at
1140-1156. These are line numbers in files 783 edited this cycle; re-grep each anchor
(`grep -n 'implement_direct_no_report\|route_spec_from_report\|spec_from_report_flag'`) before
editing rather than trusting the numbers.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - sentinel comment, creation-branch admission gate with its new refusal name, the new forwarding array and build_args line
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - the `--spec-from-description` flag, its header paragraph, description resolution, and the composed section
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - the four policy cases above
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - the three composition cases above

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` reports 0 failed with a case count strictly greater than the measured baseline of 663.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` reports 0 failed with a case count strictly greater than the measured baseline of 313.
- The Selector-Driven Narrowed Pass over this phase's touched paths reports 0 failed; `test-orchestrate-triage-classify.sh` still reports 92 passed, 0 failed (this phase changes no triage group).
- A composed dispatch file built with `--spec-from-description` for a fixture task carries a
  non-empty description under `## Spec (No Plan — Description)` and contains the
  unvalidated-premise sentences; built without either spec flag, the output is byte-identical to a
  pre-edit build of the same fixture (`diff` against a captured pre-edit copy, not an eyeball).
- `bash -n` on both edited scripts exits 0.

---

### Phase 5: DONE WHEN fixtures and the state-machine narrative [COMPLETED]

**Goal**: Prove the end-to-end claim the task's DONE WHEN makes — a self-contained-spec fixture
routes straight to plan or implement, a code-claim fixture routes to research — and record the
creation-time producer in the architecture narrative that today names only the postflight one.

**Tasks**:

- [x] Add the self-contained-spec fixture to `scripts/tests/test-orchestrate-cycle-plan.sh`: a
      `not_started` task created with a creation-time `light_plan` verdict (history entry
      `phase: "creation"`, `dispatch_seq: 0`) is classified by triage to `research` and then
      overridden by `apply_route_verdict_policy` to `plan` with `route_plan_tier` set to `light`;
      and the `implement_direct` variant with a substantive description is overridden to
      `implement` with `route_spec_from_description` set.
- [x] Add the code-claim fixture: a `not_started` task with NO `route_verdict` field stays at the
      `research` group with `triage_group`/`triage_reason` untouched by the policy (the
      no-verdict short-circuit), asserting Decision 2's "absence means research" contract
      end-to-end rather than only in prose.
- [x] Assert in both fixtures that `route_verdict_usage.consumed_seq` is written so the verdict is
      not re-proposed on a second cycle, and that a second `apply_route_verdict_policy` pass over
      the same task is a no-op.
- [x] In `docs/architecture/orchestrate-state-machine.md`, extend the route-verdict section
      (currently ~lines 130-160, which names `update-task-status.sh --route-verdict` as the sole
      writer) to name the creation-time producer, the `phase: "creation"` / `dispatch_seq: 0`
      sentinel, the three-member creation set, and the two creation-specific admission outcomes
      (`implement_direct_no_spec_source`, and the description-as-spec path). Point at
      `context/contracts/route-verdict.md` rather than restating the vocabulary.

**Timing**: 1.25 hours

**Depends on**: 3, 4

**Verification Tier**: local

**Tier Justification**: This phase adds test cases and documentation prose only — no production
code path changes, so the blast radius is the suite that owns these fixtures plus the doc
lints — the covering check is the Selector-Driven Narrowed Pass recipe above over this phase's
own `Files to modify` paths, which the selector resolved to 20 suites when measured at plan time.

**Scope Hypothesis**: This phase asserts that `docs/architecture/orchestrate-state-machine.md`'s
route-verdict narrative sits at roughly lines 130-160 and names exactly one producer, and that
`test-orchestrate-cycle-plan.sh` already has a fixture harness capable of seeding a task entry
with arbitrary `route_verdict`/`route_verdict_history` fields (the 663-case suite exercises the
policy extensively, so this is likely but not confirmed). Confirm the harness shape before
writing the fixtures; if no such seeding helper exists, the fixture work grows and the phase
should report that rather than hand-rolling a parallel harness.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - the two DONE WHEN fixtures and the once-only-consumption assertions
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - name the creation-time producer and its sentinel

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` reports 0 failed, with a case count strictly greater than Phase 4's own closing count.
- The self-contained-spec fixture's assertions name `plan`/`light` and `implement`/description-spec explicitly; the code-claim fixture's assertions name `research` and an untouched `triage_reason`.
- The Selector-Driven Narrowed Pass over this phase's touched paths reports 0 failed.
- `grep -c 'update-task-status.sh --route-verdict' agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` is unchanged — the postflight producer was documented alongside, not replaced.

---

### Phase 6: Redeploy and close [COMPLETED WITH EXCLUSIONS]

**Goal**: Regenerate the deployed tree from the source store so every edit above is live, let the
deploy repair the coupled `index-entries.json` line counts, and confirm the deployed-vs-source
drift gates and Gate 20 are clean against the recorded baselines.

**Tasks**:

- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000 ms, foreground, per `context/patterns/external-process-wait.md` Rule 1). This is the
      step that regenerates the deployed `.claude/**` tree and invokes
      `generate-context-line-counts.sh` (`deploy-headless.sh:353`), repairing every
      `index-entries.json` `line_count` the earlier phases' `context/**` edits moved.
      *(completed: exit 0, RESULT=landed_verify_clean)*
- [x] Run `bash .claude/scripts/verify-deploy.sh /home/benjamin/.config/nvim` — the full gate set,
      now against a freshly deployed tree, so every deployed-vs-source drift gate deferred by name
      from Phases 1-5 is discharged here for the first time.
      *(completed with 2 pre-existing exclusions — see Reasoned Exclusions below)*
- [x] Compare Gate 20's live figures against the recorded baselines (eager-load total 75545 B /
      75600 B; `commands/orchestrate.md` 23020 B; `skills/skill-orchestrate/SKILL.md` 29359 B /
      29500 B). The eager total and the `skill-orchestrate/SKILL.md` figure MUST be unchanged — no
      phase above edits the eager set or that file. A change in either means a phase edited
      something this plan ruled out of scope (Decision 7); investigate rather than re-baseline.
      *(completed: exact match -- 75545/75600 B, 23020 B, 29359/29500 B, all unchanged)*
- [x] Run `bash .claude/scripts/verify-touched.sh` over the task's touched-path set. From this
      phase onward `verify-touched.sh` resolves a FRESH deployed SUT, so the source-store-mode
      substitution the earlier phases required no longer applies.
      *(completed: 108 passed, 2 failed -- the SAME 2 pre-existing exclusions, confirmed unrelated to this task's own touched paths)*

**Timing**: 0.5 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - regenerated here by `generate-context-line-counts.sh`, reconciling the `line_count` drift declared in Phases 1 and 3

**Verification**:
- `deploy-headless.sh` exits 0.
- `verify-deploy.sh` reports 0 failures across the full gate set, with every deployed-vs-source
  drift gate clean — this discharges the deferrals Phases 1-5 carried.
- Gate 20 reports PASS with the eager-load total and the `skill-orchestrate/SKILL.md` figure
  identical to the recorded baselines.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over the task's touched paths, reporting 0 failures)
  plus an explicit deferral of the complete gate battery to the orchestration close. A standalone,
  non-orchestrated run instead discharges the complete set directly via the `verify-deploy.sh`
  invocation above.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `test-lint-unit-integration-boundary.sh` (gate 8) | 3 suites (`test-battery-census.sh`, `test-full-sweep-cadence.sh`, `test-suite-selection-dual-copy.sh`) have no row in `suite-classification.data`. This gap pre-dates this task and belongs to unrelated prior tasks. | `suite-classification.data` at the plan's own starting commit `40e26e4cf` already lacks all three rows (`git show 40e26e4cf:...suite-classification.data \| grep -E '...'` returns nothing); `git log -1` on each of the 3 named suite files attributes them to tasks 770/776, not this one. This task's own Phase 2 addition (`test-state-write-route-verdict-creation.sh`) IS correctly classified and is never among the reported violations. |
| `test-validate-handoff-location.sh` (gate 8) | 4 of 14 cases fail (content-check accept/reject all return exit=1 with empty stderr). Confirmed unrelated: neither the suite nor its subject script is touched by this task. | `diff <(git show 40e26e4cf:agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh) agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh` and the same diff against `agent-system/extensions/core/hooks/validate-handoff-location.sh` both exit 0 (byte-identical to the plan's starting commit); this task's own `file_scope` names neither file. |
| `test-gate-cache-equivalence.sh` (gate 31, slow bucket) | Not a true gate failure: `run-all.sh --fail-on-new` certifies it as a DECLARED-EXPECTED failure (`1 expected, 0 NEW`), surfaced as a non-blocking `[WARN]`, never counted toward gate 31's own pass/fail tally. | `verify-deploy.sh`'s gate 31 output: `[WARN] run-all.sh: all failing slow-bucket suites are declared-expected (no NEW failure)`. |

Both gate-8 exclusions were newly SURFACED by this phase (deploy-headless.sh's own internal
verify call runs with `--skip-slow`, which skips gate 8 entirely — only this phase's explicit
direct `verify-deploy.sh` invocation, with no such flag, actually exercises it), but neither was
INTRODUCED by this task: both are confirmed, by direct byte-identical diff against the plan's own
starting commit, to predate every phase of this plan. Recorded via `issue-record.sh` (class
"pre-existing baseline defect") rather than fixed here — fixing either is a separate task's scope.

---

## Testing & Validation

- [ ] `test-route-verdict-vocabulary.sh`: 0 failed, count > 79.
- [ ] `test-state-write-route-verdict-creation.sh` (new): 0 failed; both named refusals and the
      recording assertion each covered.
- [ ] `test-orchestrate-cycle-plan.sh`: 0 failed, count > 663; both DONE WHEN fixtures present.
- [ ] `test-orchestrate-build-dispatch.sh`: 0 failed, count > 313; byte-identical-when-absent
      proven by diff against a captured pre-edit build.
- [ ] `test-orchestrate-triage-classify.sh`: 92 passed, 0 failed (unchanged — no triage change).
- [ ] `test-lint-fixture-dependency-declaration.sh` and `test-manifest-scripts-sync.sh`: 0 failed
      (registration obligations met; lazy source broke no fixture).
- [ ] Full `verify-deploy.sh`: 0 failures after redeploy.
- [ ] Gate 20: PASS with eager total and `skill-orchestrate/SKILL.md` figures unchanged from
      75545 B and 29359 B.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**` (the task's own description requires this; `check-task-references.sh` and
      the write-time hook cover the former).

## Artifacts & Outputs

- `scripts/lib/route-verdict-vocabulary.sh` with a three-member creation narrowing and its
  predicate, plus a third `is_route_verdict_value_for_phase` arm.
- `state-write.sh --route-verdict-creation=<json>`: one validated, lazily-sourced, binding
  creation-time write primitive with a recording assertion.
- Creation-time estimate derivation and write at all three creation paths, with `/meta`'s
  per-task estimate visible in its Stage 5 confirmation table.
- A reachable creation-time `implement_direct`: sentinel-keyed gate relaxation, a distinct
  `implement_direct_no_spec_source` refusal, and `--spec-from-description` with an
  unvalidated-premise obligation in its composed prose.
- The `dispatch_seq: 0` tolerance pinned by comment and regression test.
- Second-producer documentation in `route-verdict.md`, `state-management-schema.md`,
  `state-schema.json`'s phase description, and `orchestrate-state-machine.md`.
- A new focused test suite plus its two registration rows; new cases in four existing suites.
- A regenerated deployed `.claude/**` tree with repaired `index-entries.json` line counts.

## Rollback/Contingency

Every phase commits independently per the commit-per-green-sub-step mandate, so reverting is a
`git revert` of the offending phase's commit(s) — the phases are additive and the dependency
order means a later revert never strands an earlier phase.

Three phase-specific contingencies:

- **Phase 2's lazy source.** If the measured 8-suite copy set turns out larger, or a sandbox
  fixture breaks anyway, the fix is to extend that fixture's `REQUIRED_*` array — never to make
  the source eager, which is the failure Decision 4 exists to prevent.
- **Phase 4's coupled halves.** If only one half can be landed, land NEITHER: a gate relaxation
  without a spec source renders `spec_report_path` empty in a real dispatch, and a spec-source
  flag nothing forwards is dead code. Report the blocker rather than shipping half.
- **Phase 6's redeploy.** `deploy-headless.sh` regenerates `.claude/**` from the source store, so
  a failed deploy is recovered by fixing the source store and re-running it, never by
  hand-editing the deployed tree (`rules/source-store-deploy-boundary.md`). If Gate 20's eager
  total or `skill-orchestrate/SKILL.md` figure has moved, find and revert the out-of-scope edit;
  do not raise the ceiling.
