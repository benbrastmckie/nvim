# Research Report: Task #509

- **Task**: 509 - Make a redeploy phase declarable without polluting `file_scope`, and bar a
  pre-redeploy phase from asserting a deployed-vs-source drift gate
- **Started**: 2026-12-01T00:00:00Z
- **Completed**: 2026-12-01T00:00:00Z
- **Effort**: ~2 hours (research only)
- **Dependencies**: Task 446 (completed), Task 452 (completed), Task 575
- **Sources/Inputs**: Codebase read (source store under `agent-system/extensions/core/`),
  archived task artifacts (446, 452, 494), `issues.jsonl` entries cited by this task's
  description, `gate-registry.data`, `verify-deploy.sh`, `batch-orchestration-guardrails.md`
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Half (i) is already fully discharged** by the completed dependency task (446, "Close the
  plan-to-`file_scope` reconciliation gap"). `plan-file-scope-harvest.sh` now refuses any
  `.claude/**` entry out of the harvested array with a loud `>&2` warning (exit 0, never
  signalled through the exit code), `plan-format.md` carries a "Never name a deployed-tree path"
  paragraph plus the "Whole-tree-claim declaration rule" (`` `__WHOLE_TREE__` `` sentinel),
  `planner-agent.md` Stage 4 items 9-10 instruct authors accordingly, and
  `test-plan-file-scope-harvest.sh` Cases 22, 24, 25, and 29 pin exactly the shape this task's
  citing incident hit (a phase whose `Files to modify` names both a real source-store path and a
  deployed `.claude/**` path). No further plan-format or harvester work is needed for half (i);
  this report recommends closing it as a documentation-only confirmation, not a new change.
- **Half (ii) is genuinely open.** The completed `baseline_relative_gate_criteria` record (task
  452) added a baseline-relative-criterion rule to `plan-format.md`, but its own WHEN-clause
  binds only "a gate... not green at the task's starting commit" — the citing incident's gate
  (doc-lint, gate 3) is a *deployed-vs-source drift* gate that is typically green at the starting
  commit and goes red **because of the task's own in-flight, already-committed, not-yet-deployed
  edits**, a structurally different trigger the existing rule does not reach. No section of
  `plan-format.md`, `planner-agent.md`, or `plan-format-enforcement.md` names this case.
- A mechanically useful grounding fact for how to phrase the new rule: the orchestration engine
  already has a baseline-relative, pre/post-redeploy comparison mechanism at a different layer
  (`scripts/lib/deploy-baseline-lib.sh`'s three-branch (a)/(b)/(c) contract, documented as "The
  Inter-Cycle Redeploy Checkpoint" in `batch-orchestration-guardrails.md`, consumed by
  `command-gate-out.sh` and `orchestrate-cycle-plan.sh`). The citing incident's agent bypassed
  this entirely by running `verify-deploy.sh --only-gate 3,4` directly, as the plan's own phase
  criterion instructed. The recommended new rule should point authors at deferring to that
  existing engine checkpoint by name, not invent a second, plan-authored baseline convention for
  the same underlying fact.
- Recommended siting for the new rule: a third sibling subsection in `## Verification Tiers`,
  immediately after `### Baseline-relative criteria for a gate that is not green at the starting
  commit` (ends line 1063) and before `### Verification sweep independence` (line 1065), with the
  matching propagation sites already established by task 452's own precedent:
  `rules/plan-format-enforcement.md` (one echo paragraph after its existing baseline-relative
  paragraph) and `agents/planner-agent.md` Stage 4 item 8 (one `MUST`/`MUST NOT` bullet pair,
  immediately after the existing baseline-relative bullets at lines 250-258, since item 9 is
  reserved for the whole-tree-claim declaration and is a different concern).
- Mechanical enforcement for half (ii) is **more decidable than its sibling baseline-relative
  rule**, because the WHEN-condition's two load-bearing facts (whether a later phase in the same
  plan declares `` `__WHOLE_TREE__` ``, and whether an earlier phase's criterion text invokes
  `--only-gate` naming a drift gate without deferral language) are both syntactic facts about
  the plan text itself, not facts requiring a live measurement against HEAD the way the
  baseline-relative rule's "is this gate green at the starting commit" question does. A narrow,
  advisory-only `validate-artifact.sh` check therefore looks buildable with low false-positive
  risk; this report recommends the plan phase rule on whether to build it now, leaning toward
  **advisory prose only for this round** (matching both sibling rules' established posture,
  consistent with the HARD CONSTRAINTS' "An advisory rule is an acceptable outcome" permission,
  and proportionate to a `severity: minor` defect), with the mechanical check named as a
  plausible, scoped follow-up.

## Context & Scope

This task researches two citing-incident-driven gaps in `agent-system/extensions/core/`'s plan
format and harvest contract, both surfaced by a single prior task (494) that hit both halves of
the defect inside one plan. The edit target for any landed fix is the source store
(`agent-system/extensions/core/**`), never a deployed `.claude/**` tree, per
`rules/source-store-deploy-boundary.md`. This report does not implement either half; it
establishes, for the planning phase, what remains open, what is already closed, where to site a
new rule, and what the mechanical-enforcement trade-offs are.

Scope boundaries respected during this research, per the dispatch's own TERRITORY section:
- `close_the_plan_to_file_scope_reconciliation_gap` (task 446) and
  `baseline_relative_gate_criteria` (task 452) both own files this task's fix would touch
  (`plan-file-scope-harvest.sh`/its test/`plan-format.md`, and `plan-format.md`/
  `planner-agent.md` respectively) — both are **already completed** (confirmed by direct read of
  `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/` and
  `specs/archive/452_baseline_relative_gate_criteria/`), so the filed dependency edges are
  satisfied and this task is free to extend the sections they landed.
- `hoist_batch_gate_deferral_directive` owns the third citation's other half (a plan's literal
  full-gate instruction vs. a dispatch-level deferral directive added after authoring) — not
  investigated further here; the dispatch text is explicit that it is corroborating evidence
  only, not this task's subject.
- The broad-prefix-declaration overlaps (`reword_dead_lifecycle_command_prose_per_class`,
  `contain_deliberate_break_source_mutations`) and the five plan-format.md co-declarers with no
  filed edge are a plan-time re-check concern per the dispatch text, not a research-time one.

## Findings

### Codebase Patterns

**Half (i) — the harvester, the format, and the agent contract all already treat a redeploy
phase's deployed-tree entries as refused-not-admitted, closing the honesty/pollution bind.**

- `scripts/plan-file-scope-harvest.sh` (lines 56-71, 427-437) implements a "Deployed-tree
  refusal" stage: any entry matching `^\.claude(/.*)?$` is dropped from the final merged array
  with a per-entry `WARNING:` on stderr naming the entry and pointing at
  `rules/source-store-deploy-boundary.md`; the exit code stays 0 even when every entry in a
  phase's block is refused (`[]` is a normal, not an error, outcome). This is chosen-option (3)
  from the dispatch's THE ASK list, in substance: the enumerated `.claude/**` paths are treated
  as redundant with (and subordinate to) the `` `__WHOLE_TREE__` `` sentinel, and the harvest
  drops them rather than admitting them.
- `context/formats/plan-format.md` lines 145-151 states the rule where a plan author reads it
  before writing a redeploy phase: "**Never name a deployed-tree (`.claude/**`) path directly in
  this list.**... A phase whose steps touch the deployed tree only by *invoking* whole-tree
  regeneration declares that honestly with the `` `__WHOLE_TREE__` `` sentinel instead." The
  "Whole-tree-claim declaration rule" subsection (lines 242-263) gives the full mechanism: the
  sentinel is harvested verbatim with zero parser change, is deliberately slashless so it stays
  inert against the Overlap and Containment predicates while still producing an exact-match
  collision signal between two plans that both declare it (the detection signal
  `orchestrate-batch-admit.sh`'s `whole_tree_claim` admission dimension reads).
- `agents/planner-agent.md` Stage 4 items 9-10 (lines 260-294) instruct the plan author
  accordingly: item 9 is "Declare a Whole-Tree-Claim Phase Honestly" (MUST add the sentinel
  alongside real files; MUST NOT substitute a real wide path for it); item 10 covers naming a
  source-store file by its on-disk path rather than an unexpanded shell variable.
- `scripts/tests/test-plan-file-scope-harvest.sh` pins the exact shapes this task's citing
  incident describes: Case 22 (the sentinel harvests verbatim alongside a real path — the
  intended redeploy-phase rendering), Case 24 (a real source-store path survives while a sibling
  `.claude/**` path in the SAME block is refused, with the stderr warning asserted), Case 25 (a
  bare `.claude/` entry refused, exit 0, `[]` result), and Case 29 (the deployed-tree refusal and
  the separate unexpanded-variable refusal compose in one run without interference). A
  non-redeploy plan's harvest is unaffected because the refusal is a pure structural
  prefix/shape test applied only to entries that actually match; every other existing case in the
  39-case suite is untouched by this logic path.
- `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_close-plan-file-scope-gap-summary.md`
  confirms the scope of what landed: the harvester refusal plus mirrored refusals at the deposit
  site (`git-commit-phase.sh`'s `propose_file_scope_addition()`) and the Containment Self-Check
  (stripped before the own-task-directory/engine-written-state splices), an authoring-shape
  advisory in `validate-artifact.sh`, and the agent-contract update in
  `general-implementation-agent.md`. A known, explicitly out-of-scope residual remains at
  `git-commit-scoped.sh`'s separate V10 containment guard (not in task 446's declared
  `file_scope`), unrelated to this task's two halves.
- Grepping `plan-format.md`, `planner-agent.md`, `plan-file-scope-harvest.sh`, and its test suite
  for the literal word "redeploy" returns no hits — the landed rule is phrased generically
  ("whole-tree regeneration") rather than naming "redeploy" specifically, which is a deliberate
  generalization (it also covers the extension picker's reload/regenerate entries), not a gap
  against this task's description.

**Half (ii) — the self-defeating pre-redeploy drift-gate criterion is a genuinely different,
still-unaddressed defect from the one `baseline_relative_gate_criteria` (task 452) already
closed.**

- `context/formats/plan-format.md`'s landed `### Baseline-relative criteria for a gate that is
  not green at the starting commit` (lines 999-1063) states its own binding condition precisely:
  "**WHEN this rule binds**: a phase's verification criterion invokes a gate whose scope exceeds
  the phase's own edit scope... AND that gate is not green at the task's starting commit." Its
  own "**Escape hatch**" paragraph (lines 1047-1050) explicitly affirms the opposite case as
  correct: "an absolute criterion remains correct and preferred when the named gate IS green at
  the starting commit." The citing incident's gate (gate 3, doc-lint) typically IS green at the
  task's starting commit — it goes red specifically because of the SAME task's own in-flight,
  correctly-committed, not-yet-deployed earlier-phase edits. This is the trigger task 452's own
  summary and this task's description both independently confirm the existing rule does not
  reach (confirmed here by direct re-read of the landed section, not merely by description).
- The worked example is task 494's own plan (`specs/archive/494_phase_commit_task_own_artifact_scope_carveout/plans/01_*.md`,
  lines 270-369): Phase 3's Verification Tier `local`/Tier Justification named
  `verify-deploy.sh --skip-slow --only-gate 3,4` as its covering check and its Verification
  bullet demanded the gate "passes, with neither gate reported as SKIP" — an absolute criterion.
  At implementation time, gate 4 (task-reference lint; `requires_source_store: false`,
  `input_corpus: @repo,!specs/**`) passed cleanly, but gate 3 (doc-lint;
  `requires_source_store: true`, `input_corpus: @extensions,.claude`) failed for two reasons
  entirely outside Phase 3's own edit: deployed-vs-source content drift for Phase 1/2's
  already-committed script changes, and an `index-entries.json` line-count mismatch whose fix
  script (`generate-context-line-counts.sh --write`) refuses to run outside a deployed tree. Both
  are structurally unresolvable until Phase 4 (the plan's own redeploy phase, which correctly
  declared `` `__WHOLE_TREE__` `` per the already-closed half-(i) convention) ran. The phase-3
  progress file recorded this as a deviation, even though Phase 3 passed every check actually
  within its own power — exactly the mislabeling this task's description names as the second
  defect.
- `scripts/gate-registry.data`'s declared `input_corpus` column, cross-checked against each
  candidate gate's own runtime SKIP message in `scripts/verify-deploy.sh` (two independently
  derived signals, not one), identifies the gates that are structurally deployed-vs-source
  **drift** comparisons rather than merely source-store-only or deployed-tree-only scans: gate 3
  (doc-lint, `@extensions,.claude`), gate 5 (manifest-driven category parity + content-hash
  equality, `@extensions,.claude`), and gate 13 (whole-tree orphan detection,
  `@extensions,.claude`). All three gate bodies' own `[SKIP]` branch states verbatim "this gate
  compares against the source store and does not apply here" when `$TARGET` is a deploy consumer
  rather than the source store — confirming by a second, independent textual signal (not only the
  declared corpus field) that these three, and only these three among the 32 registered gates,
  are the drift-comparison class this task's half (ii) is about. (This is a derived enumeration
  presented as complete over the registry as it stands today; it is not a claim that the set is
  closed for all time — a future gate could join it, and the registry file itself is the
  authoritative, re-checkable source.) Gate 9 (postflight boundary lint) was a plausible-looking
  candidate by name but its declared corpus (`.claude/skills,.claude/extensions`) is
  deployed-tree-only, not a source/deployed pair, so it was excluded by the same mechanical test.
- A second, orthogonal mechanism already exists at the orchestration-ENGINE layer (not the
  plan-authoring layer) for exactly this pre/post-redeploy baseline comparison:
  `scripts/lib/deploy-baseline-lib.sh` is "the single home of the pre/post `verify-deploy.sh
  --findings` snapshot and the new-findings set-difference algorithm," implementing the
  three-branch contract documented in `batch-orchestration-guardrails.md`'s "### The Inter-Cycle
  Redeploy Checkpoint" subsection: (a) deploy did not land — unconditional refuse; (b) deploy
  landed AND a genuinely new post-redeploy finding exists — refuse; (c) deploy landed AND every
  post-redeploy finding was already present pre-redeploy — proceed, recording a baseline notice.
  This is consumed by `command-gate-out.sh`'s rc==6 handler and `orchestrate-cycle-plan.sh`'s own
  inter-cycle checkpoint — i.e., the orchestration engine, independent of anything a plan's own
  phase text says, already does a correct baseline-relative comparison around its own
  engine-triggered redeploys. The citing incident's agent did not go through this mechanism at
  all: the plan's own Phase 3 criterion instructed it to invoke `verify-deploy.sh --only-gate 3,4`
  directly and demand a clean pass, bypassing the already-baseline-aware engine checkpoint
  entirely. This is a strong signal for HOW to phrase the new rule (see Recommendations).
- A related but DISTINCT, already-closed incident lives in `batch-orchestration-guardrails.md`'s
  "## Whole-Tree Regeneration Hazard: The Sixth Admission Dimension" section: two
  CO-DISPATCHED SIBLING tasks with disjoint `file_scope` both ending in a redeploy phase, where
  "an earlier phase's gate run failed doc-lint on files outside its own declared scope, caused by
  the sibling's already-committed-but-not-yet-redeployed work." This is the same underlying
  gate-collision shape as half (ii) but at CROSS-TASK scope (a sibling's undeployed work hurting
  this task's gate run) rather than a single task's OWN earlier phase hurting its OWN later
  phase's gate run. It was fixed at the batch-admission layer (a new admission dimension,
  `whole_tree_claim`), not at the plan-format layer, and does not by itself discharge half (ii)'s
  WITHIN-one-task case.
- `validate-artifact.sh`'s existing Tier Justification measurement check (lines 887-1019)
  explicitly states its own scope boundary: "a phase whose Tier Justification names neither a
  suite nor the sentinel (the `full`-tier or `--only-gate` gate-subset shape) is out of this
  check's scope and is passed over silently." Confirms no existing mechanism parses `--only-gate`
  mentions at all today — any mechanical check for half (ii) is new logic, not an extension of an
  existing parse path.
- Cross-phase scanning IS an established pattern in this codebase's validator, giving
  architectural precedent for a half-(ii) check that must look across phases rather than one
  phase in isolation: the already-landed `### Cross-phase ceiling consistency obligation`
  (`plan-format.md` lines 759-813) and its paired `validate-artifact.sh` enforcement sum a
  quantity across every phase's `**Scope Hypothesis**:` against a plan-cited ceiling. A half-(ii)
  check (scan every phase for a `` `__WHOLE_TREE__` `` declaration's phase number, then flag an
  EARLIER phase's absolute drift-gate criterion) is the same shape of cross-phase scan, not a
  novel validator architecture.

### External Resources

Not applicable — this is an internal documentation/policy-contract task with no external
library, API, or tutorial dependency. All research was codebase-internal (archived task
artifacts, source-store files, the gate registry).

## Decisions

- **Half (i) requires no further plan-format.md, harvester, or planner-agent.md change.** The
  already-completed task 446 discharged it in substance (option (3) from this task's own THE ASK
  list), with the rule stated where a plan author reads it (plan-format.md's "Files to modify"
  field definition and "Whole-tree-claim declaration rule" subsection) and where the planner's
  own contract reads it (Stage 4 items 9-10), plus a dry-run-equivalent pinned test (Cases 22,
  24, 25, 29). This report treats half (i) as CLOSED and recommends the plan phase record that
  conclusion rather than re-implement it.
- **Half (ii) requires one new `plan-format.md` subsection**, sited as a third sibling of `###
  Naming a tool's entry point in verification criteria` and `### Baseline-relative criteria for a
  gate that is not green at the starting commit` (both inside `## Verification Tiers`), plus the
  matching propagation to `rules/plan-format-enforcement.md` (one echo paragraph) and
  `agents/planner-agent.md` Stage 4 item 8 (one new MUST/MUST NOT bullet pair, sited immediately
  after the existing baseline-relative bullets at lines 250-258 — NOT folded into item 9, which
  is reserved for the whole-tree-claim declaration and is a disjoint concern per this task's own
  description).
- **The new rule should name the existing Inter-Cycle Redeploy Checkpoint mechanism
  (`deploy-baseline-lib.sh` / `batch-orchestration-guardrails.md`) as the legitimate discharge
  point for a deployed-vs-source drift gate**, rather than asking plan authors to invent their
  own baseline-relative phrasing for this specific gate class the way the sibling
  baseline-relative rule does for a standing-finding-count gate. The two cases differ in kind: a
  standing-finding gate's baseline must be MEASURED (a number, recorded in the plan, because
  nothing else tracks it); a deployed-vs-source drift gate's "pre-redeploy vs post-redeploy"
  comparison is already tracked by a sourced library the orchestration engine runs automatically
  at every engine-triggered redeploy. The new rule's "WHAT the criterion must say instead"
  should therefore read as a DEFERRAL BY NAME to that existing mechanism (and/or to the plan's
  own later redeploy phase, scoped suites in the meantime), not as a new ad hoc wording
  convention.
- **Mechanical enforcement for half (ii): lean advisory-prose-only for this round**, matching
  both existing sibling rules' posture ("Naming a tool's entry point" and "Baseline-relative
  criteria" are both advisory-only with no `validate-artifact.sh` check), proportionate to this
  defect's recorded `severity: minor`, and consistent with the dispatch's own HARD CONSTRAINTS
  explicitly permitting an advisory-only outcome. This report records, for the plan phase's own
  ruling, that unlike the baseline-relative sibling's genuine undecidability (whether a gate is
  green at HEAD is not a fact in the plan text), half (ii)'s WHEN-condition is substantially
  MORE decidable from plan text alone (phase ordering plus `` `__WHOLE_TREE__` `` presence are
  syntactic facts) — so if a future record wants to mechanize it, the approach is: for each
  non-final phase, extract any `--only-gate` gate-number mentions in its Verification/Tier
  Justification text; if any named gate is in the drift-gate set (3, 5, 13 today, re-derived from
  `gate-registry.data` rather than hardcoded) AND a LATER phase in the same plan declares
  `` `__WHOLE_TREE__` `` AND the phase's own criterion text reads as an absolute pass (no
  deferral language) — warn. This is the plan phase's ruling to make, not this report's; it is
  recorded here so the plan author does not have to re-derive the decidability analysis.

## Recommendations

1. **Half (i)**: no code or doc change. Record in the plan (or directly in this task's
   disposition) that half (i) was already discharged by task 446's landed work, citing
   `plan-format.md` lines 145-151 and 242-263, `planner-agent.md` Stage 4 items 9-10, and
   `test-plan-file-scope-harvest.sh` Cases 22/24/25/29 as the closing evidence. If the plan phase
   wants an extra margin of assurance beyond what Case 24 already provides, one optional,
   low-cost addition is a single COMBINED fixture (a phase declaring `` `__WHOLE_TREE__` ``
   alongside a real source-store path AND an explicitly-named deployed `.claude/**` triple in the
   same block) to pin the exact three-entry shape task 494's own incident hit — but this is a
   nice-to-have, not a defect; the existing cases already cover the governing behavior
   (refusal + sentinel-survives + non-redeploy-plan-unaffected).
2. **Half (ii)**: add one new `### `-level subsection to `plan-format.md`'s `## Verification
   Tiers`, sited immediately after `### Baseline-relative criteria for a gate that is not green
   at the starting commit` (current end at line 1063) and before `### Verification sweep
   independence` (line 1065). Content per this task's own ASK, informed by this report's
   findings:
   - **WHEN**: a phase's verification criterion invokes a gate that structurally compares the
     deployed tree against the source store (today: gates 3, 5, 13 per `gate-registry.data`'s
     `input_corpus` field and each gate's own SKIP-message text — re-derive at authoring/lint
     time rather than hardcoding the list, since the registry is the living source), where the
     SAME plan contains a later phase declaring `` `__WHOLE_TREE__` ``.
   - **WHAT**: the criterion must name a verdict the phase can actually discharge — its own
     scoped suites/lints, plus an explicit, named deferral of the drift gate to the later
     redeploy phase (by phase number) and/or to the orchestration engine's own Inter-Cycle
     Redeploy Checkpoint (`deploy-baseline-lib.sh`'s three-branch contract, already consumed by
     `command-gate-out.sh` and `orchestrate-cycle-plan.sh`) — never an absolute "exits 0"/"passes
     cleanly" claim on the drift gate itself before that redeploy phase runs.
   - **WHERE**: the drift gate is legitimately asserted absolutely at or after the plan's own
     redeploy phase (which is also the phase that can run a fix script requiring a deployed
     tree, e.g. `generate-context-line-counts.sh --write`).
   - **Not a deviation**: a deferral stated up front in the plan's own Tier Justification/
     Verification text is the correct, intended shape — not a deviation to record at
     implementation time. A phase that passes every check within its own power should not be
     made to look partial because its plan asked for something structurally impossible.
   - Preserve the sibling rule's own escape hatch framing: the drift gate IS legitimately
     asserted absolutely in any phase at or after the redeploy phase, and this rule does not
     relax gate 3/5/13's own findings — it only fixes which phase is allowed to demand a clean
     result.
3. Propagate the new subsection, mirroring task 452's own three-site propagation pattern exactly:
   - `rules/plan-format-enforcement.md`: one new paragraph after the existing baseline-relative
     paragraph (current lines 59-68), pointing at the new subsection by name, with its own
     "**Current enforcement level**: advisory prose only" line.
   - `agents/planner-agent.md` Stage 4 item 8: one new `MUST` bullet and one `MUST NOT` bullet,
     sited directly after the existing baseline-relative bullets (lines 250-258) and before item
     9 (lines 260-276), which stays untouched (it already fully covers half (i) and is a
     disjoint concern).
4. Rule explicitly on mechanical enforcement (per the HARD CONSTRAINTS' "ruling to make, not an
   assumption" requirement) and record the ruling in the new subsection's own
   "**Enforcement level**" line, mirroring the two sibling rules' phrasing. This report's lean is
   advisory-only for this round (see Decisions); a future record may revisit mechanization using
   the approach sketched there.
5. Do not weaken gate 3 (or 5/13): no change to any gate's own pass/fail logic. The fix is
   entirely in which phase is allowed to assert an absolute result, never in what the gate itself
   reports.

## Risks & Mitigations

- **Risk**: the new rule's drift-gate list (3, 5, 13) could drift from `gate-registry.data` if
  hardcoded into prose. **Mitigation**: phrase the rule to point at the registry's
  `requires_source_store` + `input_corpus` fields as the living source ("a gate whose own SKIP
  branch states it compares against the source store"), not a fixed gate-number list frozen in
  documentation prose — the same posture `plan-format.md` already takes toward
  `scripts/check-task-references.sh`'s `PATH_SCOPE` and `verify-deploy.sh --only-gate`
  elsewhere in the same section.
- **Risk**: a future plan-format change could narrow or rename `` `__WHOLE_TREE__` `` or the
  gate-registry schema, silently stranding the new rule's phrasing. **Mitigation**: the
  recommended rule points at both by name/section-heading rather than restating their mechanics,
  matching this document's own established cross-reference convention (see the existing
  baseline-relative section's own "Both sections are pointed at by name here; neither is
  restated" sentence) — a rename surfaces as a dangling reference, not a silent drift.
  Half (i)'s side of this risk is the plan-format-enforcement.md gap noted in Context Extension
  Recommendations below: the whole-tree-claim rule's two propagation sites (plan-format.md,
  planner-agent.md) are both current, but the third checklist file was never updated for it,
  which is pre-existing and outside this task's declared ASK (half i needs no new content;
  listed in Context Extension Recommendations as a documentation completeness note, not a
  blocking gap).
- **Risk**: a mechanical `validate-artifact.sh` check for half (ii), if built later, could
  false-positive on a phase whose own edits (and every earlier phase's) never touch the source
  store at all, in a plan that nonetheless later declares `` `__WHOLE_TREE__` `` for an unrelated
  reason. **Mitigation**: this is a narrow, rare edge case (a plan mixing a pure
  `specs/**`-only phase with an unrelated whole-tree-regeneration phase) and, per this task's
  own HARD CONSTRAINTS, an advisory (warn, never block) posture absorbs it without blocking a
  legitimate plan — consistent with every other advisory check in this document.
- **Risk**: scope creep into `hoist_batch_gate_deferral_directive`'s territory (the dispatch-level
  gate-deferral-directive conflict) while writing the new rule's "deferral" language.
  **Mitigation**: the new rule's deferral language is PLAN-AUTHORED (what the plan itself says a
  phase may defer), not DISPATCH-LEVEL (a directive injected after plan authoring) — the two
  remain textually and conceptually distinct; this report does not read or depend on that
  record's own content, per the dispatch's own instruction that it is out of scope here.

## Context Extension Recommendations

- **Topic**: whole-tree-claim declaration coverage in `rules/plan-format-enforcement.md`.
- **Gap**: `rules/plan-format-enforcement.md` (the `specs/**/plans/**`-scoped checklist) echoes
  the "Naming a tool's entry point" and "Baseline-relative criteria" rules with their own
  paragraphs and enforcement-level lines, but has no corresponding paragraph for the
  "Whole-tree-claim declaration rule" or the "Never name a deployed-tree path" rule that task 446
  landed in `plan-format.md` and `planner-agent.md`. This is pre-existing (predates this task),
  not something this task's ASK requires fixing, and is noted here only as a documentation
  completeness observation for a future record, not a defect this task's two halves name.
- **Recommendation**: a future minor record could add the matching echo paragraph to
  `plan-format-enforcement.md` for symmetry with how `baseline_relative_gate_criteria` propagated
  its own rule to all three sites. Not required for this task's own two halves.

## Appendix

- Search queries used: direct file reads (no WebSearch/WebFetch — this is an internal
  documentation/contract task); `grep -rn` and `jq` over `specs/state.json`, `specs/TODO.md`,
  and archived task directories for `redeploy`, `WHOLE_TREE`, `deployed-tree`,
  `baseline_relative_gate_criteria`, `close_the_plan_to_file_scope_reconciliation_gap`,
  `hoist_batch_gate_deferral_directive`, `pre-redeploy`, `drift gate`.
- Key files read in full or substantial part: `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh`,
  `agent-system/extensions/core/context/formats/plan-format.md` (lines 95-370, 759-1065),
  `agent-system/extensions/core/agents/planner-agent.md` (lines 176-300),
  `agent-system/extensions/core/rules/plan-format-enforcement.md`,
  `agent-system/extensions/core/scripts/validate-artifact.sh` (lines 880-1020),
  `agent-system/extensions/core/scripts/gate-registry.data`,
  `agent-system/extensions/core/scripts/verify-deploy.sh` (gate5_run, gate13_run bodies),
  `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` (header),
  `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` (Whole-Tree
  Regeneration Hazard section, Inter-Cycle Redeploy Checkpoint references),
  `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_*.md`,
  `specs/archive/452_baseline_relative_gate_criteria/summaries/01_*.md`,
  `specs/archive/494_phase_commit_task_own_artifact_scope_carveout/plans/01_*.md` (Phase 3/4),
  `specs/archive/494_phase_commit_task_own_artifact_scope_carveout/issues.jsonl` (all seven
  entries, including the three cited by this task's description).
- Required-heading self-check: ran `grep -qE "^##+ {section}"` for each of Executive Summary,
  Context & Scope, Findings, Decisions, Recommendations against this file before finalizing —
  all five present.
