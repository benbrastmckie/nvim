# Implementation Plan: Task #771

- **Task**: 771 - Rule on code-reviewer-agent's tool contract, prose versus frontmatter
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/771_code_reviewer_agent_tools_contract_ruling/reports/01_tools-contract-ruling.md
- **Artifacts**: plans/01_tools-contract-ruling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The ruling is **narrow the frontmatter, do not widen the body**: add `tools: Read, Glob, Grep`
to `agent-system/extensions/core/agents/code-reviewer-agent.md` so the declared grant matches the
three tools its own `## Allowed Tools` section already documents, and record the reasoning inside
that file so a future reader finds it there rather than only in a task artifact. Phase 1 makes
that single-file source-store edit and, additionally, closes a gap the research pass did not
surface: two items in the agent's own `## Review Checklist` ("Build passes", "TypeScript strict
mode compliant") require executing a build, which the narrowed grant cannot do and which the
agent cannot diagnose from the inside. Phase 2 redeploys the tree and discharges the full gate
set, including the three deployed-vs-source drift gates that Phase 1 deliberately defers.

### Research Integration

The report's ruling is adopted unchanged, together with its two load-bearing confirmations:
(1) `lint-agent-contracts.sh` Check A already lists `tools` in `SUPPORTED_KEYS` and constrains
only key names, never values, so the added line introduces no new failure mode; (2) four
independent, pre-existing sources converge on this agent being read-only and console-only
(its own `## Return Format`, `scout-agent.md`'s citation of that same console-only shape,
`git/commands/slice.md`'s name-only citation with no `Agent` grant, and
`lint-agent-contracts.sh`'s Check F exclusion comment). That convergence was made from OUTSIDE
the agent, which is exactly the recovery path `agent-frontmatter-standard.md`'s silent-drop note
prescribes, since `ToolSearch` is withheld from dispatched subagents.

One finding is ADDED to the report, not inherited from it: the report confirmed no *write*-surface
dependency but did not audit the agent's `## Review Checklist` against the proposed grant. Two
items there demand build execution. Phase 1 reconciles them statically rather than widening the
grant to `Bash`, because widening is the option this ruling rejects and because none of the four
convergent sources supports an execution surface for this agent.

The report's two deliberate scope boundaries are honored: `meta-builder-agent.md`'s analogous
mismatch and `merge-sources/claudemd.md`'s stale `/review` routing row are both left untouched,
and are carried into "Non-Goals" so a future reader sees they were weighed and excluded.

### Premise Re-Validation

Every carried claim in the dispatch's `## Description` was re-checked against live state at
starting commit `0762bfaf8`. Results, stated even where they only confirm the description:

- **CONFIRMED (live read)**: `agent-system/extensions/core/agents/code-reviewer-agent.md`
  frontmatter carries exactly `name`, `description`, `model: sonnet` across lines 1-5 and no
  `tools:` key; its `## Allowed Tools` section (lines 19-26) documents Read, Glob, Grep and
  nothing else. File is 116 lines.
- **CONFIRMED (live read)**: the three sibling declarations are verbatim as described --
  `scout-agent.md:4` `tools: Read, Grep, Glob, Bash`; `spawn-agent.md:5`
  `tools: Read, Write, Glob, Grep, Bash(jq:*)`; `roadmap-agent.md:5`
  `tools: Read, Write, Edit, Bash`. These are the only three `^tools:` lines in that directory.
- **CONFIRMED (live read)**: `agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched
  Subagents (Measured)" section states the `literature-agent` silent-drop result and the
  categorical `ToolSearch` withholding exactly as the dispatch's WEIGH HONESTLY paragraph reports.
  Its scope is `AskUserQuestion` specifically; the proposed value names only Read, Glob, Grep,
  none of which appears in that measured withholding table.
- **CONFIRMED (live read)**: Check A forbids `allowed-tools:` and accepts `tools:` --
  `SUPPORTED_KEYS` at `lint-agent-contracts.sh:235-239` includes `tools`.
- **CONFIRMED and NARROWED**: nothing dispatches this agent. No lint check pairs frontmatter
  `tools:` against the body `## Allowed Tools` section; the check that would (Check D) is an
  explicitly deferred stub at `lint-agent-contracts.sh:1695-1702`. So the dispatch's VERIFY clause
  ("both state the SAME contract afterward") is a human obligation this plan discharges by task,
  not something lint will catch if missed.
- **MEASURED BASELINE (not in the description)**: `bash .claude/scripts/lint/lint-agent-contracts.sh`
  exits 0 at `0762bfaf8` with `Passed: 522, Warnings: 12, Failed: 0`. All 12 warnings are
  `does not invoke update-phase-status.sh` on extension implementation agents; none concerns
  `code-reviewer-agent.md`. The gate IS green at the starting commit, so Phase 1's criterion on
  it is stated absolutely rather than baseline-relative.
- **MEASURED BASELINE (not in the description)**:
  `bash .claude/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh,test-lint-agent-contracts-handoff-section.sh`
  reports `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped` at `0762bfaf8`.
- **MEASURED, CONTRADICTS NOTHING BUT MATTERS**: the deployed tree is stale for extension `core`,
  and `verify-deploy.sh --findings --only-gate 5` shows the drift is exactly ONE file:
  `context/formats/plan-format.md`. The source-store copy of that file carries an authoring rule
  the deployed mirror lacks (the `**Verification Tier:**` value must be the bare word, unbackticked,
  because `validate-artifact.sh`'s regex requires `[A-Za-z]+` immediately after the colon). This
  plan is authored against the source-store copy for that reason.
- **CONFIRMED**: `lint-agent-contracts.sh` and both covering test suites are byte-identical
  between source store and deployed tree, so Phase 1's pre-redeploy invocations of the deployed
  copies are true reads and need no further mechanism.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, so no roadmap consultation was performed and no
roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Land the ruling: `code-reviewer-agent.md`'s frontmatter declares `tools: Read, Glob, Grep`,
  matching its own `## Allowed Tools` section exactly.
- Leave `## Allowed Tools` unwidened, and make the rest of the body consistent with it -- no
  instruction anywhere in the file may require a tool the declared grant withholds.
- Record the ruling's reasoning inside the agent file, cited by durable filename anchors, so a
  future reader of that file does not need this task's artifacts.
- Keep `lint-agent-contracts.sh` at its measured baseline (exit 0, `Failed: 0`, `Warnings: 12`).
- Redeploy, and clear the three deployed-vs-source drift gates.

**Non-Goals**:
- `meta-builder-agent.md`'s analogous frontmatter/body mismatch. Real, recorded in the research
  report's Findings, and deliberately out of scope: fixing it needs its own independent
  confirmation that its documented six-tool set is complete.
- The four broad-purpose core agents with no `tools:` key AND no `## Allowed Tools` section
  (`general-implementation-agent`, `general-research-agent`, `planner-agent`, `reviser-agent`).
  They carry no prose/frontmatter contradiction to resolve.
- `merge-sources/claudemd.md`'s `/review` routing row, which names `code-reviewer-agent` as
  dispatched by `/review` although `commands/review.md` dispatches only `scout-agent`. Separate
  documentation drift, unrelated to the tool contract.
- Implementing Check D (the deferred lint that would mechanically pair frontmatter `tools:`
  against the body section).
- Adding a `## Error Handling` section, which the file also lacks.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A narrowed allowlist silently drops a tool the agent needs, undiagnosable from inside (the measured `literature-agent` case) | H | L | The withholding is measured for `AskUserQuestion` only; the declared value names none of the withheld tools. Phase 1's final task is an explicit full-file sweep for any instruction requiring a tool outside the three, so sufficiency is confirmed from outside the agent before the narrowing lands. |
| The `## Review Checklist` keeps "Build passes" after narrowing, so the agent is told to do what its grant forbids | M | H if unaddressed | Phase 1 has a dedicated task for exactly these two items; Phase 1's verification requires a full-file sweep confirming zero residual execution-requiring instructions. |
| Sibling task 772 holds `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` -- one of this plan's own two covering suites -- in its declared `file_scope` this same cycle | M | M | Re-read that suite immediately before relying on it; if it fails, check `git log` and the territory block before treating the failure as this task's regression. Do not edit it: it is not in this plan's `Files to modify`. |
| Phase 2's redeploy is whole-tree and will carry whatever siblings 770/772/774 have committed into the deployed tree alongside this task's edit | M | H | Phase 2 declares the `__WHOLE_TREE__` sentinel, which `orchestrate-batch-admit.sh` reads to serialize against the three siblings that each declare it. Phase 2's verdict is stated as a drift-gate clearance, not as proof that only this task's edit deployed. |
| Frontmatter field ordering is not uniform across siblings (`scout-agent.md` puts `tools` before `model`; `spawn-agent.md` after) | L | H | Not functional -- frontmatter parses as a YAML mapping. Phase 1 matches `scout-agent.md`'s majority ordering without treating it as load-bearing. |
| A future caller changes `commands/review.md` or `slice.md` to dispatch this agent with a file-output requirement, re-opening the ruling | L | L | No action now. Such a change is a visible edit to both the frontmatter and the body together, not a silent drop; the in-file note Phase 1 writes states the read-only premise so the next author sees what they are changing. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Land the Narrowing Ruling in the Agent Contract [COMPLETED]

**Goal**: `code-reviewer-agent.md` declares `tools: Read, Glob, Grep`, every instruction in the
file is dischargeable with exactly those three tools, and the reasoning behind the ruling is
recorded in the file itself.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/agents/code-reviewer-agent.md` immediately before
      editing (three sibling tasks are live on this shared tree this cycle). *(completed)*
- [x] Insert `tools: Read, Glob, Grep` into the frontmatter between `description:` and `model:`,
      matching `scout-agent.md`'s field ordering. Use the `tools:` key, never `allowed-tools:`
      (Check A FAILs the latter at `lint-agent-contracts.sh:256-257`). *(completed)*
- [x] Leave the `## Allowed Tools` section's three-tool list exactly as written. It already states
      the correct contract; the frontmatter is what was wrong. *(completed)*
- [x] Add a short note under the existing `## Allowed Tools` heading recording WHY the grant is
      this narrow: this agent reads and returns prose, with no write surface and no execution
      surface anywhere in its specification, and that premise is independently stated in
      `agents/scout-agent.md` (which cites this file's console-only return shape),
      `extensions/git/commands/slice.md` (which cites this file by name while dispatching no
      subagent), and `scripts/lint/lint-agent-contracts.sh`'s Check F exclusion rationale. Note
      also that an explicit allowlist is the enforceable form and an omitted `tools:` key is not,
      per `docs/reference/standards/agent-frontmatter-standard.md`. Two to four sentences; cite by
      filename only -- no task numbers and no draft-history framing, since this file lands under
      `agent-system/**` (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). *(completed)*
- [x] Reconcile the two execution-requiring items under `## Review Checklist` ->
      `### Standards Compliance`: `- [ ] Build passes` and
      `- [ ] TypeScript strict mode compliant (if applicable)`. Neither is dischargeable with
      Read/Glob/Grep. Restate each as something this agent can actually do -- a static read
      (confirm the change is consistent with the project's declared build/type configuration) or
      an explicit hand-back (report the item as requiring a build the reviewer does not run, for
      the caller to discharge). Do NOT resolve this by adding `Bash` to the grant: that is the
      widening this ruling rejects, and no convergent source supports an execution surface here.
      *(completed: restated both items as static reads with explicit hand-back language)*
- [x] Sweep the whole 116-line file once more for any remaining instruction that would require a
      tool outside Read, Glob, Grep -- in particular any Write/Edit of a report file, any `Bash`
      invocation, and any `.return-meta.json` or artifact-file obligation. The `## Return Format`
      section is expected to stay console-only ("Return brief summary (3-5 bullet points)"); the
      `## Context References` entries are expected to stay Read-discharged (per
      `agent-frontmatter-standard.md`, `@`-references are NOT auto-expanded, so the agent Reads
      them itself, which the grant permits). Record the sweep's result in the phase notes.
      *(completed: zero residual instructions found requiring a tool outside Read/Glob/Grep;
      see phase-1-progress.json objective 5 note)*
- [x] Commit this phase's single file with `.claude/scripts/git-commit-scoped.sh`, staging only
      `agent-system/extensions/core/agents/code-reviewer-agent.md` -- never a directory or glob
      pathspec. *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts (a) exactly one file changes; (b) exactly two checklist
items require execution and need reconciling, both under `### Standards Compliance`; (c) no other
instruction in the file requires a tool outside Read/Glob/Grep. Confirm (a) with
`git status --short` before committing (exactly one path under `agent-system/`); confirm (b) and
(c) with the full-file sweep task above, and report any additional item found rather than editing
it silently -- a third execution-requiring item would mean the narrowing ruling itself needs
re-opening, not a quiet widening of the grant.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/agents/code-reviewer-agent.md`
is the cheapest covering check for this single-file contract edit; run once over this phase's whole
declared path set, `suite_selection_select` returns exactly `test-lint-agent-contracts.sh` and
`test-lint-agent-contracts-handoff-section.sh`, and no cross-cutting surface outside those two
suites and the lint script itself reads this file's frontmatter.

**Files to modify**:
- `agent-system/extensions/core/agents/code-reviewer-agent.md` - add `tools: Read, Glob, Grep` to frontmatter; add the ruling-rationale note under `## Allowed Tools`; reconcile the two execution-requiring `### Standards Compliance` checklist items

**Verification**:
- `grep -n '^tools:' agent-system/extensions/core/agents/code-reviewer-agent.md` prints exactly
  one line, `tools: Read, Glob, Grep`, and `grep -c '^allowed-tools:'` on the same file prints 0.
- The frontmatter value and the `## Allowed Tools` list name the identical three tools in the
  identical reading -- checked by eye against both regions in one read, since no lint check pairs
  them (Check D is a deferred stub).
- `bash .claude/scripts/lint/lint-agent-contracts.sh` exits 0 with `Failed: 0` and
  `Warnings: 12`, unchanged from the measured `0762bfaf8` baseline, and emits no new WARN or FAIL
  naming `code-reviewer-agent.md`. This gate is green at the starting commit, so the criterion is
  absolute, not baseline-relative.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/agents/code-reviewer-agent.md`
  reports both covering suites passing, matching the measured baseline of
  `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped`. Both suites are byte-identical between
  source store and deployed tree at the starting commit, so invoking the deployed copies here is a
  true read; re-confirm that identity if sibling 772 has landed a change to
  `test-lint-agent-contracts.sh` in the meantime.
- The full-file sweep found zero residual instructions requiring a tool outside Read, Glob, Grep.
- **Deferred by name to Phase 2**: the three deployed-vs-source drift gates --
  `verify-deploy.sh` gate 3 (doc-lint), gate 5 (manifest-driven category parity and content-hash
  equality), and gate 13 (whole-tree orphan detection), each identified by an `input_corpus` of
  `@extensions,.claude` in `scripts/gate-registry.data`. Gate 5 is already FAILing at the starting
  commit on an unrelated file (`context/formats/plan-format.md`), and this phase's own committed
  source-store edit adds a second undeployed difference. No absolute clean pass on gates 3, 5, or
  13 is asserted here; Phase 2 discharges them after the redeploy. A deferral stated up front is
  the correct shape for this phase, not a deviation to record.

---

### Phase 2: Redeploy and Confirm the Contract Holds End to End [COMPLETED]

**Goal**: the deployed `.claude/` tree matches the source store, the ruling is present in the
deployed mirror of the agent file, and the complete gate set is discharged.

**Tasks**:
- [x] Confirm Phase 1's commit is in place and the source-store file carries the three-tool
      declaration. *(completed)*
- [x] Redeploy with the bounded-wait idiom the dispatch's deploy-freshness block mandates:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool's own `timeout`
      parameter raised to 600000 (not its 120000 default) -- see
      `context/patterns/external-process-wait.md` Rule 1. *(completed: deploy landed;
      deploy-headless.sh's own internal fast-gate reported RESULT=landed_verify_red on an
      unrelated gate 20 "orchestrator context budget" finding -- see phase notes)*
- [x] Confirm `bash .claude/scripts/check-deploy-freshness.sh` no longer reports extension `core`
      as stale. *(completed: exit 0, no stale extension)*
- [x] Verify the deployed mirror: `grep -n '^tools:' .claude/agents/code-reviewer-agent.md`
      prints `tools: Read, Glob, Grep`. This read happens AT/AFTER the redeploy, which is the
      sanctioned discharge point for a deployed-tree subject whose source-store edit an earlier
      phase made. *(completed: confirmed, and deployed file is byte-identical to source store)*
- [x] Discharge the full gate set. Under `/orchestrate`, run the scoped touched-path check --
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/agents/code-reviewer-agent.md` --
      and record explicitly that the complete battery is deferred to the orchestration close
      (`context/contracts/batch-gate-stage.md`), not independently re-run here. On a standalone,
      non-orchestrated run with no close to defer to, run `bash .claude/scripts/verify-deploy.sh`
      in full instead. *(completed: scoped check 2 passed, 0 failed, 0 owed; drift gates 3,5,13
      passed via --only-gate; full unfiltered battery deferred to the once-per-batch close per
      this dispatch's Batch Gate Deferral directive)*
- [x] If the redeploy regenerated files belonging to sibling tasks 770, 772, or 774, say so
      plainly in the phase notes and do not commit the deployed tree -- `.claude/` is gitignored
      and disposable by design. *(completed: `.claude-extensions.json` and
      `agent-system/extensions/core/index-entries.json` were already dirty at session start,
      before this dispatch's own work -- foreign/pre-existing state, deliberately excluded from
      this phase's commit; the gitignored deployed `.claude/` tree itself is never committed)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; it edits no source-store file of its own

**Verification**:
- `bash .claude/scripts/check-deploy-freshness.sh` reports no stale extension, `core` included.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13` passes -- the three drift gates
  Phase 1 deferred by name. Gate 5's pre-existing `context/formats/plan-format.md` finding clears
  with this same redeploy; if any gate-5 finding survives, it names a file this task never
  touched and is reported as such rather than absorbed into this task's verdict.
- `.claude/agents/code-reviewer-agent.md` carries `tools: Read, Glob, Grep` and the
  ruling-rationale note, matching the source store byte for byte.
- `bash .claude/scripts/lint/lint-agent-contracts.sh` exits 0, `Failed: 0`, `Warnings: 12`.
- The scoped touched-path check passes, and the phase notes record the complete gate set as
  deferred to the orchestration close rather than independently run.

---

## Testing & Validation

- [ ] `grep -n '^tools:' agent-system/extensions/core/agents/code-reviewer-agent.md` -> exactly
      `tools: Read, Glob, Grep`; `grep -c '^allowed-tools:'` -> 0.
- [ ] Frontmatter grant and `## Allowed Tools` section state the identical three tools (manual
      pairing; no lint check covers it).
- [ ] No instruction anywhere in the agent file requires a tool outside Read, Glob, Grep.
- [ ] The ruling's rationale is recorded in the agent file, cited by durable filename anchors,
      with no task-number reference and no record-versioning language.
- [ ] `lint-agent-contracts.sh` exits 0 at `Failed: 0` / `Warnings: 12`.
- [ ] Both covering suites pass via `verify-touched.sh`.
- [ ] `check-deploy-freshness.sh` reports no stale extension after redeploy.
- [ ] `verify-deploy.sh --only-gate 3,5,13` passes after redeploy.

## Artifacts & Outputs

- `agent-system/extensions/core/agents/code-reviewer-agent.md` -- frontmatter `tools:`
  declaration, in-file ruling rationale, reconciled `### Standards Compliance` checklist items.
- A regenerated `.claude/` deploy tree (gitignored, not committed).
- `specs/771_code_reviewer_agent_tools_contract_ruling/summaries/01_tools-contract-ruling-summary.md`
  at implementation close.

## Rollback/Contingency

The entire source-store change is a single markdown file, so rollback is
`git revert` of Phase 1's commit followed by a redeploy. Phase 2 writes nothing durable -- the
deploy tree is disposable and regenerated from whatever the source store holds, so reverting
Phase 1 and redeploying restores the starting state exactly.

Contingency on the one finding that would re-open the ruling: if Phase 1's full-file sweep turns
up an instruction requiring a write or execution surface that the four convergent read-only
sources do not account for, STOP rather than widening the grant to cover it. The correct response
is to report the finding and let the ruling be re-decided with that evidence in hand -- a grant
widened quietly to fit an unexamined instruction is the "widen the body to match inherited
reality" option this ruling rejected, arrived at by accident instead of by decision.
