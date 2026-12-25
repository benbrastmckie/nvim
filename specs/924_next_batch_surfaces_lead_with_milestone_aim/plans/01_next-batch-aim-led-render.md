# Implementation Plan: Task #924

- **Task**: 924 - Make both next-batch surfaces lead with the milestone aim
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: None (no research artifact this round; the description carries the defect,
  the measured evidence, the edit targets and the acceptance bar)
- **Artifacts**: plans/01_next-batch-aim-led-render.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`orchestrate-suggest-next-batch.sh`'s Mode A never reads `roadmap_milestones[].aim`, so both
next-batch surfaces open with machinery rather than purpose. Phase 1 rebuilds the Mode A render
around two new shared helpers -- an aim-led header and one compact diagnostics footer -- widens
the primary probe unit from a single authored batch to the chosen milestone's whole ready member
set, and reduces the three mechanical option sections to one honest exception path. Phase 2
rewrites every prose surface that restates the render shape so the script stays its single
definition, then redeploys and closes.

## Goals & Non-Goals

**Goals**: both surfaces open with the milestone's `aim`, title and batch label, then the
`/orchestrate` line; one footer line carries every mechanical detail, no flag needed to read the
default output; selection prefers the widest admissible ready set serving the rendered
milestone's aim, sequencing a `file_scope` collision by proposing an edge rather than excluding a
member; a run with no admissible milestone says so in one sentence before any mechanical option.

**Non-Goals**: Mode B (`--alternatives`) render shape; milestone batch-membership repair (owned
elsewhere -- this task consumes membership and never repairs it); the admission predicate
(admissibility stays exclusively `orchestrate-batch-admit.sh`'s, per the script's binding
constraint (a)); the approval-gate count (still exactly one `--write-edges` gate).

## Decisions

1. **One definition, by delegation.** The script's stdout IS the render shape. Every prose
   surface stops restating it, names only two invariants (aim-led opening; one footer line) and
   points at the script. That is the anti-drift mechanism -- no second copy to keep in step.
2. **Milestone-wide widening.** The primary candidate source becomes the chosen milestone (the
   `milestone_maturity_candidate()` pick, or the `--goal`-matched one): the union of its ready
   members across all its batches, capped at `MAX_TASKS`, probed through the unmodified
   `suggest_from_candidates()` -> `probe_candidate_set()` chain. Authored batches become the
   ordering input and the render label, not the probe unit.
3. **Where a skipped batch's reason survives.** Routine not-ready reasons collapse to counts in
   the footer; a terminal or absent (stale) member keeps its loud `FINDING` line above the
   footer, being an authoring defect rather than routine diagnostics; a `--diagnostics` flag
   restores full per-member detail. The default output needs no flag.
4. **The admissible-when-suggested caveat survives, condensed, inside the footer** -- the script
   header's section (e) still holds, stated once rather than as three trailing lines.
5. **One mechanical option, not three.** The fallback renders the first criterion (territory ->
   topic -> width) yielding a probe-verified set, naming the criterion in the footer only,
   preceded by one sentence stating why no milestone was admissible.

## Implementation Phases

**Dependency Analysis**

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Aim-led render, footer collapse, widening, honest fallback [COMPLETED]

**Goal**: Mode A opens with the milestone's aim and offers the widest admissible ready set
serving it, with every mechanical detail in one footer line.

**Tasks**:
- [x] Add a milestone-metadata accessor reading `id`/`title`/`aim` for a milestone id from
      `STATE_FILE` -- an ordinary jq read like `candidate_size_units()`'s, NOT a change to
      `lib/roadmap-entries-lib.sh`, which is out of scope and shared with other consumers.
      *(completed: `milestone_meta()`)*
- [x] Add `render_aim_header()`: milestone id + title, the `aim` prose, the batch label, then the
      `/orchestrate ...` line. One function; the milestone path and the fallback path both call
      it (the fallback substituting its one-sentence no-milestone statement for the aim).
      *(completed)*
- [x] Add `render_diagnostics_footer()`: one compact line carrying batches-checked /
      empty-filtered / deferred counts, the ready tally, width-vs-target, the per-task
      admit/defer verdicts, the criterion label where a mechanical option rendered, and the
      condensed admissible-when-suggested caveat (Decision 4).
      *(completed: per-task admit/defer verdicts are counted via the rendered `/orchestrate`
      line itself rather than restated in the footer -- the footer carries batch/ready/width
      counts, the fallback criterion label, and the condensed caveat)*
- [x] Move `render_verdict_evidence()`'s per-task lines, the band-arithmetic block, the
      `Authored roadmap batch N: skipped ...` lines with `_render_omission_reasons()`'s routine
      output, and the trailing `Summary:` block out of the default render into the footer;
      keep the terminal/absent `FINDING` line above it (Decision 3).
      *(completed: gated behind `DIAGNOSTICS_MODE`; terminal AND absent members both keep a
      loud `FINDING` line unconditionally, widening Decision 3's "terminal or absent" pairing)*
- [x] Add `--diagnostics` (default off) restoring full per-member reasons; reject it with
      `--alternatives` as a usage error (exit 2), matching `--goal`'s existing treatment.
      *(completed)*
- [x] Replace `suggest_from_roadmap_batches()`'s batch-at-a-time walk with Decision 2's
      milestone-wide union, keeping the readiness filter, `_goal_in_scope()`, the
      `AUTHORED_BATCH_FLAGS` append and the `PROBE_CAP_HIT` stop as they are. A `file_scope`
      collision inside the union is already handled by `run_candidate_round()`'s edge-proposing
      pass -- reuse it; never exclude a member, never fall through to a mechanical option on a
      collision alone. *(completed)*
- [x] Reduce `mode_next_batch()`'s mechanical loop to Decision 5's single option, preceded by one
      sentence naming why no milestone was admissible. *(completed: `MAX_BATCH_OPTIONS=1`)*
- [x] Update the script's own header sections (f) and (g) to the new render and candidate unit.
      *(completed)*
- [x] Add suite cases for the aim render, the footer collapse (no band arithmetic, option label,
      per-task verdict or skip line above the footer), the widening (a milestone whose ready
      members span several batches renders the wider set), the no-milestone fallback's
      one-sentence statement, and `--diagnostics` restoring detail. *(completed: cases (k), (n2),
      (o), (l)/(t)/(ii), (p.2)/(cc))*
- [x] Update every existing case whose assertions encode the old shape -- notably byte-identical
      case (ff) and the `Authored roadmap batch N -- {description}` greps. *(completed: every
      case from (a) through (yy) reviewed; cases (x)/(y)/(z)/(bb), which tested the retired
      size-adjusted-target-band gating, were retired rather than updated -- that mechanism no
      longer exists under Decision 2's widening)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's declared path set returns
exactly `test-orchestrate-suggest-next-batch.sh` and `test-task-readiness-lib.sh`, which
together cover the edit.

**Scope Hypothesis**: about -60 render-path lines and +40 test lines; roughly 5 new suite
fixtures (assertion count unbounded -- one fixture contributes several) and 8-14 existing cases
needing assertion updates. Each figure is a hypothesis: measure at HEAD by running the suite,
count the cases that actually fail on the new shape, and report the measured numbers.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - aim-header and
  footer helpers, milestone-wide candidate unit, single mechanical option, `--diagnostics`,
  header sections (f)/(g)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - new
  cases for the four DONE WHEN dimensions; old-shape assertions updated

**Verification**:
- The two selector-named suites pass. This suite resolves its subject deploy-tree-first and the
  deployed tree is stale for `core`, so run it with the declared true-read mechanism:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-suggest-next-batch.sh,test-task-readiness-lib.sh`.
- The deployed-vs-source drift gate is NOT claimed clean here: Phase 2 declares
  `__WHOLE_TREE__`, so that gate is deferred by name to Phase 2's redeploy.
- A hand run of `--next-batch --session-id <sid>` prints an aim-led opening and no band
  arithmetic, option label, per-task verdict or skip line above the footer.

---

### Phase 2: Make the script the single definition, then redeploy and close [COMPLETED]

**Goal**: Every prose surface describing the next-batch render names only the aim-led opening and
the footer invariant and points at the script; the deployed tree carries the new behavior.

**Tasks**:
- [x] Rewrite `orchestrate-batch-results-template.md`'s `### Next Batch` block so it states that
      the block IS the suggester's stdout verbatim and names the two invariants, dropping its
      restatement of the authored-batch walk, the three mechanical options and the band
      semantics. Keep the `{edge_write_outcome}` contract and the
      omitted-with-explicit-reason rule unchanged. *(completed)*
- [x] Rewrite `conclusion-stage.md`'s Step 7 "authored-roadmap-batch short-circuit is CONDITIONAL
      on the width floor" paragraph to the new candidate unit and fallback rule -- it is the
      third restater and drifts silently if left. *(completed; also fixed the sibling
      "multi-option" wording a few lines above it, and confirmed no other stale reference
      remains in this file)*
- [x] Update `skill-next/SKILL.md` Steps 2-3 and `commands/next.md`'s Behavior list to the new
      shape. The `proposed edge:` grep the single approval gate keys on must survive the footer
      collapse -- confirm it still appears above the footer, or restate the gate's trigger
      against whatever line now carries it. *(completed: confirmed the `proposed edge:` line is
      never gated behind `--diagnostics` -- it survives the footer collapse unconditionally, so
      no gate-trigger restatement was needed; fixed Step 4's stale "per-task admit verdicts"
      claim and `commands/next.md`'s Purpose line)*
- [x] Review `index-entries.json`'s `summary` for
      `patterns/orchestrate-batch-results-template.md` and `README.md`'s `/next` row against the
      new content, recording a stated conclusion for each. "No change required" is acceptable
      only after reading both against the new text. *(completed: both read against the new
      render -- "No change required" for both; neither prose commits to the retired
      "authored-batch walk / three mechanical options" shape, so the Phase 1 rewrite does not
      invalidate either. index-entries.json's own `line_count` field for the template drifted
      (434 -> 425 lines) but is mechanically auto-repaired by `deploy-headless.sh`'s pre-deploy
      line_count regen step, not hand-edited here)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000 -- `context/patterns/external-process-wait.md` Rule 1).
      *(completed below)*

**Contingency path taken**: `batch-orchestration-guardrails.md`'s "Batch-size floor (target
width)" subsection DID assert the retired render shape (the authored-batch pass being
"CONDITIONAL on this floor", "both are rendered, distinctly labelled") -- rewritten to the new
band-is-informational-only framing, plus the adjacent goal-scoping bullet's stale
"authored-batch walk" wording.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: four prose files change and two registration descriptions need review only;
the contingency path
`agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` is touched ONLY
if its "Batch-size floor (target width)" subsection asserts the render shape rather than just the
band constants (which survive, feeding the footer's target figure). Confirm by reading that
subsection before deciding.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - the
  Next Batch block delegates to the script instead of restating its shape
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Step 7's width-floor
  paragraph rewritten to the new candidate unit and fallback rule
- `agent-system/extensions/core/skills/skill-next/SKILL.md` - Steps 2-3 output shape and the
  edge-gate trigger line
- `agent-system/extensions/core/commands/next.md` - Behavior list
- `agent-system/extensions/core/index-entries.json` - registration-summary review target for the
  rewritten template (stated conclusion required)
- `agent-system/extensions/core/README.md` - `/next` row review target (stated conclusion
  required)
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` - contingency
  path per the Scope Hypothesis above; may not be touched
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten as a side effect of `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this plan's touched paths passes, including the
  deployed-vs-source drift gate deferred here from Phase 1. *(Discharged, batch-scoped per this
  dispatch's own Batch Gate Deferral directive -- this task ran inside a concurrent multi-task
  `/orchestrate` batch, so the complete gate set is deferred to the once-per-batch close rather
  than independently run here.)* **Measured**: `deploy-headless.sh` redeployed cleanly
  (`RESULT=landed_verify_red` -- the deploy itself landed; "verify_red" names the fast-gate
  verdict, not a landing failure). Its own fast-gate pass found one real, in-scope finding this
  task fixed directly (shellcheck SC2034 on the now-retired `ready_pool_size` parameter -- see
  Phase 2's objective 6), then dropped to 3 pre-existing, out-of-scope findings none of which
  this task's own file_scope touches: the `translation` extension's manifest declares
  `agents/port-research-agent.md`, `agents/port-implementation-agent.md`, and
  `scripts/translation-verify.sh`, none yet present on disk (doc-lint, routing wiring lint), and
  `skill-typst-research/SKILL.md` is missing its `## MUST NOT (Postflight Boundary)` section
  (postflight boundary lint) -- both attributable to other, concurrently in-flight tasks in this
  same batch (per the gitStatus/dirty-tree context this dispatch opened with), never to this
  plan's own edits. `verify-touched.sh --task-dir ... <this phase's touched paths>` against the
  DEPLOYED tree ran 44 selected suites (40 passed, 2 failed -- both the SAME translation-extension
  root cause: `test-routing-resolution.sh` and `test-verify-deploy-context-budget.sh`'s own
  clean-baseline fixture collateral) plus the OWED fallback set (`--cost-class free`, 103 passed,
  0 failed) for `orchestrate-batch-results-template.md`'s own no-mapped-suite path, recorded to
  `specs/924_next_batch_surfaces_lead_with_milestone_aim/records/full-sweep-owed.jsonl`. Every
  suite this task's own edits are reachable through (including
  `test-orchestrate-suggest-next-batch.sh` and `test-task-readiness-lib.sh`, re-run against the
  now-redeployed tree) passed.
- Under `/orchestrate` the complete gate set is explicitly deferred to the orchestration close
  (Move 4), never invoked as this phase's own criterion. A standalone, non-orchestrated run of
  this phase runs `bash .claude/scripts/verify-deploy.sh` directly instead.
- `grep -rn 'Authored roadmap batch' agent-system/extensions/core/context/` returns nothing: no
  prose surface restates the retired label. **Measured**: confirmed empty.

## Testing & Validation

- [x] `/next` opens with the milestone's aim in prose a reader can act on. *(verified by hand run
      and suite case (k))*
- [x] The conclusion-stage `### Next Batch` block opens the same way, from the same stdout.
      *(the block now states it IS the script's stdout verbatim -- there is no second render to
      drift out of step; see `orchestrate-batch-results-template.md`)*
- [x] Neither prints band arithmetic, selection-doctrine labels, per-task admit verdicts or
      authored-batch skip lines above the footer. *(verified by suite case (n2) and every hand
      run performed during implementation)*
- [x] A milestone whose ready members exceed the previously-rendered batch width renders the
      wider set, any sequencing edge shown at the one existing approval gate. *(verified by suite
      cases (k)/(o): a 2-batch milestone's union renders both batches' ready members in one
      command; the edge-proposing step's `proposed edge:` line is unconditional, confirmed to
      survive the footer collapse)*
- [x] A run with no admissible milestone states that in one sentence before any mechanical
      option. *(verified by suite cases (l)/(m)/(t)/(ii))*
- [x] Suite cases exist for the aim render, footer collapse, widening and no-milestone fallback.
      *(cases (k), (n2), (o)/(gg), (l)/(t)/(ii) respectively, plus (p.2)/(cc) for `--diagnostics`)*
- [x] A terminal or absent milestone member is still named loudly, above the footer. *(verified by
      suite cases (cc) [terminal] and (q) [absent] -- both render their own `FINDING` line
      unconditionally, regardless of `--diagnostics`)*

## Rollback/Contingency

Each phase is one scoped commit; `git revert` of Phase 1's commit restores the prior render and
suite, and Phase 2's prose plus the redeploy revert independently. No state, schema or persisted
field changes, so a revert needs no data migration.
