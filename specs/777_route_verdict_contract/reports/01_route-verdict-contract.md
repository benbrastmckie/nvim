# Research Report: Route-Verdict Vocabulary, Storage and Validation Contract

**Task**: 777 - Route-verdict vocabulary, storage and validation contract
**Started**: 2026-12-06T16:52:08Z
**Completed**: 2026-12-06T18:00:00Z
**Effort**: medium (contract-definition task; no code yet)
**Dependencies**: None declared
**Sources/Inputs**: Codebase exploration (`agent-system/extensions/core/context/`, `scripts/`, `docs/`), `/home/benjamin/Projects/Sapience/sf1-engine` (vision/decisions, vision/design, kernel source read-only)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The move union, the `next` proposal key on `.return-meta.json`, and its validation-gate order
  (depth, effort, admission) are **already ruled** on the SF-1 side
  (`vision/design/adaptive-tasks.md` rulings AT1/AT2) and match this task's description exactly —
  this task's job is to define the Claude Code-side vocabulary and storage that maps onto that
  already-fixed SF-1 shape, not to invent a new shape.
- **No code implements any of this yet, on either side.** The SF-1 kernel's `model/task.ts` has
  no `next`/`done_when`/`Move` field; its `outcome/` module does not read a `next` key.
  Claude-Code-side, `.return-meta.json`'s schema has `next_steps` (free text) but no `next`
  (structured verdict); `state-schema.json` has no `audit_verdict`-style verdict-history field for
  a route verdict. This is genuinely greenfield work, not a port of an existing pattern.
- **"Verdict" is already a heavily overloaded word in this codebase** — at least three distinct,
  live senses exist before this task adds a fourth. The contract file must disambiguate
  explicitly, the way `return-metadata-file.md`'s "Three distinct vocabularies sharing the same
  words" section already does for "status"/"completed".
- The SF-1 compatibility contract (ruling EC1) already states `.return-meta.json` and
  `.orchestrator-handoff.json` "unknown keys are tolerated" — this is the load-bearing fact that
  makes adding an optional `next` key safe for cross-harness compatibility, and it should be
  cited directly rather than re-derived.
- Task 751 (`adaptive_task_orchestration_for_comparison`), which this series' description says
  "supersedes" and expects "the lead abandons ... separately," is **already abandoned** — that
  precondition is satisfied, nothing outstanding there.
- The SF-1 kernel has a real, runnable CLI (`sf1-v2/kernel/bin/sf1-kernel.ts`, via `bun`) with a
  `state-read` verb among its "dispatched child" verbs — the literal "SF-1 kernel's reader" the
  DONE WHEN criterion names. Whether it can be driven read-only against a copy of this repo's
  `specs/state.json` without a live `--server-url`/OpenCode runtime is unconfirmed and should be
  checked early in planning; if it cannot, the DONE WHEN's own documented-fixture fallback is the
  practical path, and it should be chosen deliberately rather than discovered as a fallback after
  time is spent chasing the primary option.

## Context & Scope

This task defines a new contract, `context/contracts/route-verdict.md`, in the source store
(`agent-system/extensions/core/**`), plus a documented-optional `next` key on `.return-meta.json`
and a documented-optional verdict/verdict-history field on `specs/state.json` task entries. It is
the first task of a ten-task orchestration route-policy series; later tasks (research agents
emitting the verdict, planner tiers, orchestrator route policy, divide/probe/hold moves, etc.)
consume the vocabulary this task fixes. Scope here is schema + validators + fixtures + the
contract document itself — no agent is wired to emit a verdict yet, and no orchestrator script
acts on one yet (those are later series tasks per the description's own "every later task in the
series consumes" framing).

Research was scoped to: (1) the exact shape SF-1 already rules for the `next` proposal and the
move union, since the description declares binding cross-harness compatibility with it; (2) every
existing "verdict"-shaped field or vocabulary in this codebase, to find collision risk; (3) the
schema surfaces named in the description (`state-schema.json`, `return-metadata-file.md`,
`handoff-schema.md`) to confirm none of them already has a conflicting partial implementation;
(4) the validator scripts that would need new checks; (5) whether the DONE WHEN's cross-harness
round-trip criterion is actually exercisable from this repository.

## Findings

### SF-1 side: the move union and the proposal are already ruled, not yet built

`/home/benjamin/Projects/Sapience/sf1-engine/vision/design/adaptive-tasks.md` is a twelve-ruling
design record, dated 2026-12-02, that fixes exactly the shape this task's description asserts:

- **Ruling AT1** (section 3): the move vocabulary is the closed seven-member union
  `research | plan | implement | pr | deliver | ask | split`, returned by a pure
  `policy(record, lastProposal): Move` function. This is a verbatim match to the description's
  "SUPERSET of that record's closed move union."
- **Ruling AT2** (section 3): the proposal is the optional `next` key on a dispatched child's
  return metadata, validated **in order** against the depth budget (AT10), the effort budget
  (AT3), and the admission module's scope-collision/dependency-readiness predicate, before
  reaching the policy function. A proposal that fails any gate is refused, the refusal is
  journaled with the gate name, and the default policy's own move is taken instead. This matches
  the description's "every proposal is validated against depth budget, effort budget and
  admission before being acted on, with refusals recorded and the default move taken" almost
  word for word — strong evidence the description's author already read this ruling record
  (or wrote both).
- **Ruling AT3**: a per-task cycle ceiling (the effort budget), defaulting to 5 — the same number
  Claude-Code-side `per_task_max_cycles` already carries (confirmed cross-referenced in the SF-1
  record itself, section 2).
- **Ruling AT5**: a separate, optional `done_when` field (not part of this task's two verdict
  sets) gates a new `deliver` arm in the status transition table — relevant background for the
  `hold_until` verdict's "machine-checkable condition" framing, since `done_when` is SF-1's own
  analogous mechanism for "what must be true to finish," but it is a distinct field for a
  distinct purpose (declaring a task's completion criterion, not gating a *resumption*). The
  contract file should **not** conflate `hold_until`'s condition with `done_when` — they answer
  different questions (when is this task finished vs. when should a plan-round pause resume) —
  but should note the structural kinship if a future task wants to unify the condition-schema
  shape.
- **Ruling EC1** (`vision/decisions/task-engine-architecture.md`, cited by AT7): the compatibility
  contract explicitly lists `.return-meta.json` and `.orchestrator-handoff.json` as **in the
  contract**, with "unknown keys are tolerated" as what compatible means. This is the direct
  textual backing for this task's "no field lost" requirement, and should be cited by file and
  ruling id in the new contract document rather than paraphrased.
- The task-level status vocabulary is confirmed **thirteen** values
  (`sf1-v2/kernel/src/model/status.ts`: `not_started, researching, researched, planning, planned,
  implementing, pr_ready, completed, blocked, abandoned, partial, expanded, hold`), with
  `completed`/`abandoned`/`expanded` terminal. Ruling AT7 is explicit that the adaptive-tasks
  design **adds no new value** to this vocabulary — a route verdict must similarly never be
  confused with or folded into task-level `status`.

### Nothing implements any of this yet, on either side

Grepping the SF-1 kernel source (`sf1-v2/kernel/src/model/task.ts`, `outcome/types.ts`,
`outcome/recover.ts`, `cycle-plan/`) found no `next` field, no `Move` type, and no `done_when`
field anywhere in code — only in the design-record prose above. The kernel's `package.json` under
`sf1-v2/kernel/` declares no scripts (bare `{"private": true, "type": "module"}`); there is a CLI
entrypoint at `sf1-v2/kernel/bin/sf1-kernel.ts`, runnable via `bun` (confirmed present on `PATH`),
exposing a `state-read` verb among nine "dispatched child" verbs
(`phase-status, plan-status, heartbeat, issue-record, return-meta, handoff, state-read, commit,
snapshot`) — this is almost certainly the literal "SF-1 kernel's reader" the DONE WHEN criterion
means. It was not invoked against real state in this research pass (it requires
`--dispatch-file PATH` and is part of a live engine, not a standalone linter); confirming whether
it can run read-only, offline, against an arbitrary `specs/state.json` copy — without a
`--server-url`/OpenCode runtime — is unresolved and should be the **first thing** the planning or
implementation phase checks, before committing to building the primary round-trip test over the
documented-fixture fallback.

Claude-Code-side, `return-metadata-file.md`'s schema (`context/formats/return-metadata-file.md`)
already has `next_steps` (free-text, line 240) but no `next` (structured verdict) key anywhere.
`context/schemas/state-schema.json` has no verdict-history-shaped field on a task entry; the
closest existing analogue, `audit_verdict` (see below), is not even in the schema yet despite
being live in `state-write.sh` and real state entries (confirmed: task 777's own `state.json`
entry carries one). `research_questions` (schema line ~470) is the closest existing precedent for
"a conditional, status-gated optional field with overwrite-on-write semantics, consumed by
`update-task-status.sh`" — a good template to follow for the new `next` key's own field
specification in `return-metadata-file.md`.

### "Verdict" is already overloaded — a real naming-collision risk

Before this task, the word "verdict" already denotes at least three distinct, live concepts in
this codebase:

1. **Gate verdict** (`scripts/lib/gate-verdict-extract-lib.sh`): the `[PASS]`/`[FAIL]`/
   `[VIOLATION]` line a verification gate emits, anchored and SGR-stripped to avoid false
   substring matches. Entirely about pass/fail of a mechanical check.
2. **Audit verdict** (`state-write.sh`'s `--audit-verdict`, the `audit_verdict` field on a task
   entry — confirmed live on task 777's own entry: `covered-by-closed` / `overlaps-open` /
   `scope-blind` counts against other proposals): a one-time, duplicate-detection classification
   made at task-creation time, summarized (not stored verbatim) onto the entry.
3. **The planner's informal "`needs_research` verdict"**: `return-metadata-file.md` itself uses
   the word "verdict" loosely for the planner's `needs_research` outcome (line ~113: "This is
   distinct from a normal `planned`/`researched` outcome"), and `state-schema.json`'s
   `research_questions` field description literally says "present only after a needs_research
   verdict."

This task adds a **fourth**: the route verdict (`needs_more_research | implement_direct |
light_plan | phased_plan | divide` for research; `research | probe | revise | divide |
hold_until | implement` for plan). Four senses of one word, used for different purposes by
different scripts/fields, is exactly the condition `return-metadata-file.md`'s own "Three
distinct vocabularies sharing the same words" section was written to pre-empt for "status". The
new `context/contracts/route-verdict.md` should name itself and its field consistently as "route
verdict" (never bare "verdict") in every identifier, section heading, and script/variable name it
introduces, and should include a short disambiguation table (mirroring the "Three distinct
vocabularies" table) listing all four senses so a future reader is not left to discover the
collision by grepping, the way this research pass had to.

### Mapping table candidates and the SF-1 superset claim

Checking the description's proposed mapping against the ruled SF-1 move union
(`research | plan | implement | pr | deliver | ask | split`):

| Route verdict | Set | Proposed SF-1 move | Qualifier |
|---|---|---|---|
| `needs_more_research` | research | `research` | (none — same phase repeats) |
| `implement_direct` | research | `implement` | `qualifier=no_plan` |
| `light_plan` | research | `plan` | `tier=light` |
| `phased_plan` | research | `plan` | `tier=phased` |
| `divide` | research | `split` | (none) |
| `research` | plan | `research` | (none) |
| `probe` | plan | `research` | `qualifier=probe` |
| `revise` | plan | `plan` | (implicit — same phase, new round) |
| `divide` | plan | `split` | (none) |
| `hold_until` | plan | `ask` (or a dedicated held qualifier, per SF-1's own record) | carries the condition |
| `implement` | plan | `implement` | (none) |

This is a clean, exhaustive mapping — every route verdict lands on exactly one SF-1 move, and the
union of route verdicts is indeed larger than SF-1's seven-member move set (11 distinct route
verdict values across both sets vs. 7 moves), consistent with "a SUPERSET of that record's closed
move union" **in vocabulary cardinality**, though note the superset relationship is really
*many-to-one onto* the move set (several route verdicts map to the same move with different
qualifiers), not a subset-superset relationship between flat sets. The contract file should state
the mapping this way explicitly (a table, one row per route verdict, naming its one move and its
qualifier) rather than asserting "superset" as a loose characterization that could be
misread as "every SF-1 move has at least one route verdict mapping to it" (true here, but not the
same claim).

One open question for the contract to resolve explicitly: `deliver` is an SF-1 move with no route
verdict mapping to it in the description's own list. That appears correct — `deliver` is SF-1's
mechanism for a non-code-producing task's completion gate (ruling AT5), not a research- or
plan-round outcome — but the contract document should say so affirmatively ("no route verdict
maps to `deliver`; it is reached only via the `done_when` gate, not via a dispatched child's `next`
proposal") rather than leaving the gap implicit.

### Generated/Derived Companion Surfaces

- `specs/TODO.md` is generated from `specs/state.json` by `generate-todo.sh`; if the verdict
  history is persisted as a new field on a task entry, `generate-todo.sh` is not expected to
  render it (no description text requests a TODO.md rendering), but the schema addition must stay
  compatible with whatever `generate-todo.sh` already iterates over task-entry keys — confirm at
  implementation time that adding an unrendered field does not trip any `additionalProperties:
  false`-style strictness in that script specifically (distinct from `validate-state.sh`'s own
  schema check, which the description already names as needing updates).
- `.claude/**` itself is the deployed, disposable mirror of `agent-system/extensions/core/**`;
  every file this task edits must land in the source store and then be redeployed via
  `deploy-headless.sh` — already stated in the dispatch description, restated here because it is
  the one companion-surface regeneration this task's DONE WHEN explicitly requires ("deploy-
  headless.sh redeploy is clean").
- No other generated/derived surface (e.g. a rendered index, a generated context-budget report)
  was found to depend on the specific fields this task adds; `context/config/orchestrator-
  context-budget.json` and `index.json` key off file *paths*, not task-entry field names, so a new
  optional field does not force their regeneration.

## Decisions

- Treat the SF-1 move union and the `next`-key proposal mechanism (rulings AT1/AT2) as **fixed
  upstream facts to map onto**, not as open design questions for this task — the description's
  own framing ("keeps cross-harness compatibility with sf1-engine's vision/design/adaptive-
  tasks.md") and the verbatim match found above both confirm this is the correct reading.
- Do not conflate the plan verdict `hold_until`'s machine-checkable condition with SF-1's
  `done_when` field — related in spirit (both are "a condition gates a transition"), but they
  answer different questions and belong to different task-record fields; the contract file should
  state this distinction rather than silently merging the two notions.
- Recommend the new contract explicitly address the four-way "verdict" naming collision via a
  disambiguation table, following the precedent `return-metadata-file.md` already set for
  "status"/"completed".

## Recommendations

1. **Name the field and every related identifier "route verdict," never bare "verdict,"** in the
   new contract file, in `return-metadata-file.md`'s new `### next (optional)` section, and in
   `state-schema.json`'s new field description — mirroring how `audit_verdict` already
   disambiguates itself by prefix. Open the contract document with the four-way disambiguation
   table from the Findings section above.
2. **Write the `### next (optional)` section in `return-metadata-file.md` using the
   `research_questions` section (line 750) as the structural template**: Type, Include-if
   (conditioned on `status`), the field's internal shape, producer ownership, and a named
   consumer chain (which script reads it, what it does with it, where it lands in `state.json`).
3. **Cite ruling EC1 by file and ruling id** ("`.return-meta.json`/`.orchestrator-handoff.json`:
   unknown keys are tolerated") rather than re-deriving the cross-harness-safety argument — it is
   already the authoritative ground for why an additive optional key is safe.
4. **Resolve the kernel-reader feasibility question before committing to the DONE WHEN's primary
   round-trip test.** Determine, read-only and without mutating the sf1-engine checkout or
   invoking any live OpenCode server, whether `sf1-v2/kernel/bin/sf1-kernel.ts`'s `state-read`
   verb can be driven against an isolated copy of a `specs/state.json` fixture carrying a verdict
   history. If yes, build the real round-trip test. If the verb requires a live dispatch file,
   session, or server dependency that cannot be satisfied offline, choose the documented-fixture
   fallback deliberately and say so in the plan, rather than discovering the blocker mid-
   implementation.
5. **State the `deliver`-move gap affirmatively** in the mapping table ("no route verdict maps to
   `deliver`") rather than leaving it to be inferred.
6. Follow the existing `--audit-verdict`/`state-write.sh` pattern (summarized object stored on the
   entry, not an unbounded verbatim append) as precedent for bounding the verdict history's size
   on `state.json`, since no other per-task history array precedent currently exists in
   `state-schema.json` to copy directly (see Risks below).

## Risks & Mitigations

- **Risk**: No existing precedent for an append-only *history array* on a `state.json` task entry
  (only `audit_verdict`, a single summarized object, and top-level `vault_history`/
  `deployment_history`, which are not per-task). An unbounded per-task `verdict_history[]` could
  grow `state.json` indefinitely across many research/plan rounds on a long-lived task.
  **Mitigation**: the planning phase should decide a bound (e.g. keep only the last N entries, or
  keep full history but note it is expected to stay small since most tasks cycle through
  research/plan only a handful of times — median figures in the description, 12 min research/plan
  rounds, suggest low per-task round counts in practice) and state the bound explicitly in the
  contract rather than leaving it open-ended.
- **Risk**: Task 598 (`v10_containment_remedy_for_coupled_pair_paths`, not_started, not a declared
  concurrent sibling this cycle) shares `update-task-status.sh` in its own likely file scope
  (mechanical overlap flagged at low semantic score 0.0135 in this task's own `audit_verdict`).
  **Mitigation**: no action needed now (it is not concurrently dispatched), but the plan phase
  should re-check territory before editing `update-task-status.sh` if 598 has started by then.
- **Risk**: The "SUPERSET" framing in the description could be misread as a strict superset of a
  flat set, when the actual relationship is many-route-verdicts-to-one-move with qualifiers.
  **Mitigation**: addressed in Findings/Recommendations above — state the mapping as a table, not
  as a set-containment claim.

## Context Extension Recommendations

- **Topic**: The "verdict" word-overload across the codebase (gate verdict, audit verdict,
  informal planner `needs_research` verdict, and now route verdict).
- **Gap**: No existing context file enumerates all senses in one place; a reader encountering any
  one of them has no pointer to the others.
- **Recommendation**: Once `context/contracts/route-verdict.md` exists with its disambiguation
  table (Recommendation 1 above), consider cross-linking it from
  `context/formats/return-metadata-file.md`'s "Three distinct vocabularies sharing the same
  words" section as a fourth example of the same general phenomenon — not required for this
  task's own DONE WHEN, but a natural, low-cost follow-up for whichever task actually writes the
  contract file.

## Appendix

### Search queries / commands used

- `jq '.active_projects[] | select(.project_number==777)'` / `==751` / `==598` against
  `specs/state.json` and `specs/archive/state.json`
- `grep -rn "verdict"` across `agent-system/extensions/core/{context,docs,scripts}` (file-list
  survey, not full-content read, of ~150 hits)
- `grep -n "audit_verdict"` across `scripts/state-write.sh`, `scripts/skill-base.sh`
- Full read of `vision/design/adaptive-tasks.md` (sf1-engine)
- `grep -n "EC1"` / targeted read of ruling EC1 in `vision/decisions/task-engine-architecture.md`
- `cat sf1-v2/kernel/src/model/status.ts` (thirteen-value status vocabulary, terminal set)
- `grep -rn '"next"\|Move\|ReturnMeta\|passthrough'` across `sf1-v2/kernel/src/model/task.ts` and
  outcome/cycle-plan modules (confirmed no implementation yet)
- `bun sf1-v2/kernel/bin/sf1-kernel.ts --help` (read-only; confirmed `state-read` verb exists;
  did not invoke against real state)
- Read of `context/formats/return-metadata-file.md` sections: schema overview, status enum,
  "Two-tier status vocabulary," "Three distinct vocabularies," `research_questions`,
  `landing_target`
- Read of `context/schemas/state-schema.json` task-entry optional-field region (~lines 400-500)

### References

- `/home/benjamin/Projects/Sapience/sf1-engine/vision/design/adaptive-tasks.md` (rulings AT1-AT12)
- `/home/benjamin/Projects/Sapience/sf1-engine/vision/decisions/task-engine-architecture.md`
  (ruling EC1, section 2.3/5.1)
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/kernel/src/model/status.ts`
- `agent-system/extensions/core/context/formats/return-metadata-file.md`
- `agent-system/extensions/core/context/schemas/state-schema.json`
- `agent-system/extensions/core/scripts/state-write.sh`, `scripts/lib/gate-verdict-extract-lib.sh`
