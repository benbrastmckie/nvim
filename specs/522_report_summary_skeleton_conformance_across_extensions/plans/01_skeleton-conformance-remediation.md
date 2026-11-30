# Implementation Plan: Task #522

- **Task**: 522 - Fix report/summary heading-skeleton conformance across agents
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/522_report_summary_skeleton_conformance_across_extensions/reports/01_report-summary-skeleton-conformance.md
- **Artifacts**: plans/01_skeleton-conformance-remediation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Nineteen agent definition files carry an embedded report or summary skeleton that fails
`validate-artifact.sh`'s own `REPORT_SECTIONS`/`SUMMARY_SECTIONS` heading contract. Four are
straightforward omissions in otherwise-conformant skeletons; fifteen are domain-shaped skeletons
whose purpose-built structure never adopted the generic headings. The research phase resolved the
ruling the task description gated this work on: **conform via the already-shipped additive
pointer-not-copy pattern, not a new "declared domain shape" escape hatch in
`validate-artifact.sh`**. Each phase edits one cluster of source-store agent files, adding the
missing headings verbatim inside the skeleton fence the sweep harness actually reads, and closes
with a one-line "Copy source" pointer instead of a restated contract.

### Research Integration

The research report supplies four load-bearing inputs this plan builds on directly:

- The cited enumeration was located at `specs/archive/495_formal_research_agents_report_section_conformance/fixtures/sweep-baseline.txt` (the dispatch's `[UNRESOLVED PRIOR-ART PATH]` note was an archive-prefix miss, not a missing file), together with its generating harness `fixtures/sweep-skeletons.sh`, which re-derives both heading arrays out of `validate-artifact.sh` at run time rather than copying them.
- The ruling on the domain-shaped cluster (Decisions, item 1): conform additively. Rationale carried forward unchanged — the pattern is shipped and working in `formal-research-agent.md` and `lean-implementation-agent.md`, Finding 4 established the additions are non-lossy, and a validator feature would need a new declaration schema against a widely depended-on core script.
- Per-file current heading sets for one representative file per sub-cluster, extended during this planning pass to all nineteen files (see each phase's Scope Hypothesis).
- The `file_scope` mismatch (Recommendations, item 3): `specs/state.json` lists only the four CONFIRMED-FAIL paths. This plan declares all nineteen in `Files to modify`, so `plan-file-scope-harvest.sh` widens `file_scope` at plan postflight; Phase 1 verifies that widening landed rather than assuming it.

### Premise Re-Validation

The dispatch flagged two Carried-Figure trigger lines. Both were re-measured at starting commit
`19253550854a9cc40ded47f869819e29aa366343` by re-running the sweep harness against the live tree,
and both **confirm the description unchanged**:

- "CONFIRMED FAIL, summary skeleton missing Impacts, Follow-ups and References" — confirmed for all three named files (`nix-implementation-agent.md`, `neovim-implementation-agent.md`, `web-implementation-agent.md`), with exactly that three-heading gap and no other.
- "CONFIRMED FAIL, report skeleton missing Context and Scope" — confirmed for `web-research-agent.md`. The precise defect is line 247, `## Context and Scope`, where the contract requires the ampersand form `## Context & Scope`; every other required report heading is already present (`### Recommendations` satisfies at nested depth).

Additionally re-derived during this pass, since each bears on phase scoping:

- Fresh harness run: **76 files scanned, 30 with a skeleton (11 PASS, 19 FAIL), 46 skeleton-less** — every `[FAIL]` line byte-identical to the 23-day-old archived baseline.
- The domain-shaped cluster is **exactly fifteen** files, matching the description's "ten founder, three present, two epidemiology" breakdown.
- The description's "NO SKELETON AT ALL: seven agents" remains a severe undercount (46 across 14 extensions). Confirmed out of scope, consistent with the research report's Decisions item 2.
- The harness copy at `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh` was placed during this planning pass and **runs unpatched** from that depth: its `../../..` `REPO_ROOT` resolution is correct at `specs/{task_dir}/fixtures/`, and was broken only for the archived original because archiving inserted the extra `archive/` level. No `REPO_ROOT` patch or scratchpad copy is needed.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context, and no `roadmap_flag` was set; this is a
read-only consultation that did not occur and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- Bring all nineteen `[FAIL]` agent skeletons to `[PASS]` under the sweep harness, measured by a re-run of the same harness that produced the baseline.
- Add every required heading **verbatim** (`## Executive Summary`, `## Context & Scope`, `## Findings`, `## Decisions`, `## Recommendations` for reports; `## Overview`, `## What Changed`, `## Decisions`, `## Impacts`, `## Follow-ups`, `## References` for summaries), each carrying one real domain-flavored example line rather than a bare stub.
- Close each edited skeleton with a one-line "Copy source" pointer at `formal-research-agent.md`'s / `lean-implementation-agent.md`'s exact shape, pointing at the canonical contract instead of restating it.
- Preserve every existing domain section's content; rename an existing heading only where its content is wholly subsumed by the generic heading replacing it.

**Non-Goals**:

- Any change to `validate-artifact.sh`, `report-format.md`, or `summary-format.md`. The contract is correct; the agents are not conformant to it.
- The 46 skeleton-less agents across 14 extensions. Out of scope per the research report's Decisions item 2 and this task's own `file_scope`; the task description gates only "editing fifteen files" on the ruling.
- Normalizing non-required ampersand headings for cosmetic consistency (e.g. `web-research-agent.md`'s `## Risks and Mitigations` at line 278). Not in `REPORT_SECTIONS`, so not a conformance defect — recorded as a follow-up, not a task.
- Hand-authoring anything under `.claude/**`. Every edit lands in the source store under `agent-system/extensions/`; the deployed mirror is regenerated by the completion-deploy gate.
- Correcting the sweep harness's `core/agents/README.md` false positive (research Recommendations item 4). That is a future skeleton-less-cluster task's ground.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A required heading is added to a fence the harness does not classify, so the file still FAILs despite looking correct | H | H | The harness classifies a fenced block **only** when its first non-blank line matches `^#\s+.*Report` or `^#\s+.*Summary`. Three in-scope files carry a second, unclassified continuation fence (`strategy-agent.md` 259-324, `epi-research-agent.md` 318-350) whose headings are invisible to the check — `strategy-agent.md`'s existing `## Recommendations` at line 307 is exactly this trap and is why the sweep reports it missing. Every phase's tasks name the classified fence's line range explicitly; the per-file verification is the harness verdict, never a `grep` for the heading text |
| Headings are appended as bare, empty stubs that satisfy the regex without carrying guidance — the same defect class this lineage exists to fix | H | M | Each new heading carries one real domain-flavored example line, per `lean-implementation-agent.md`'s and `formal-research-agent.md`'s worked shape. A phase whose diff shows a heading with no body under it is not done |
| Renaming an existing domain heading silently drops a distinct, intentional section | M | M | Stated rule, applied per file, not uniformly: rename only when the existing section's content is **wholly subsumed** by the generic heading replacing it (e.g. `## Summary` -> `## Executive Summary`, `## Changes Made` -> `## What Changed`); otherwise add the generic heading alongside and leave the domain section intact. Each phase records the call it made per file |
| A sibling dispatch's in-flight edit to a shared file is mistaken for this task's own regression, or is captured by this task's staging | M | M | Six siblings are scheduled this cycle; none declares any path this plan touches (verified against the dispatch's `concurrent_siblings` territory). Re-read each file immediately before editing, stage explicit file lists only, and never run `git-snapshot.sh` in its reverting default mode |
| Adding ~20 lines to a large agent file (`founder-implement-agent.md` is 1685 lines) trips a per-file size or context-budget ceiling | L | L | Agent definition files are not eager context, and Gate 20's per-file ceilings apply to the eager set. Gates 3 and 4 were measured PASS at the starting commit; the orchestration-close full gate set is the backstop |
| The deployed `.claude/agents/` mirror is stale relative to a just-edited source-store file mid-batch | L | M | Not a verification hazard here: `lint-agent-contracts.sh` and the sweep harness both read the **source store** (`agent-system/extensions/*/agents/**`), not the deployed mirror, so an unregenerated mirror cannot mask or fake a verdict. Only `nix` and `nvim` are loaded extensions with a deployed mirror at all; `web`, `founder`, `present`, and `epidemiology` are not loaded in this repository and have no mirror to drift |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4, 5, 6 | 1 |
| 3 | 7 | 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel. Wave 2's five phases touch mutually disjoint
file sets, so they carry no ordering constraint among themselves.

**Plan-wide implementation rules** (apply to every editing phase; stated once here rather than
repeated per phase):

1. **Edit inside the classified fence.** Add every required heading within the fenced block whose first non-blank line matches `^#\s+.*Report` or `^#\s+.*Summary`. A heading placed in an unclassified continuation fence does not satisfy the check.
2. **Verbatim headings.** Exact text after the `##+ ` prefix, ampersand included. `## Context and Scope`, `## Per-Slide Findings`, `## R Package Recommendations`, `## Recommended Theme`, `## Executive Assessment`, and `## Summary Statistics` all fail; a nested `### Recommendations` at any depth passes.
3. **One real example line per new heading.** No bare stubs.
4. **Rename only when wholly subsumed** (see Risks). Otherwise add alongside.
5. **One "Copy source" pointer line** immediately above the skeleton's opening fence, at the precedent's exact shape: ``Copy source: `general-implementation-agent.md`'s `### Stage 6: Create Implementation Summary`.`` for a summary skeleton (see `agent-system/extensions/lean/agents/lean-implementation-agent.md:227`), or ``**Copy source**: `general-research-agent.md`'s `### Stage 6: Create Research Report` ...`` for a report skeleton (see `agent-system/extensions/formal/agents/formal-research-agent.md:202`). Never restate the contract text.
6. **Verify with the harness, not with grep.** `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/<ext>/agents/*.md'` accepts a glob argument for a cluster-scoped re-run.

---

### Phase 1: Establish the verification harness and confirm declared scope [COMPLETED]

**Goal**: A re-runnable, depth-correct harness copy in the task directory, a durable pre-edit
baseline every later phase measures against, and confirmation that `file_scope` covers all
nineteen paths before any source-store file is touched.

**Tasks**:

- [x] Confirm `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh` is present (it was placed during the plan dispatch). **If it is absent**, re-copy it from `specs/archive/495_formal_research_agents_report_section_conformance/fixtures/sweep-skeletons.sh` — the copy must sit at `specs/{task_dir}/fixtures/` exactly, because the script derives `REPO_ROOT` as `../../..` from its own location and any other depth resolves wrong. *(completed: present, depth-correct, exit 0)*
- [x] Run `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh > specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-pre-edit.txt` and confirm the trailing summary line reads `19 FAIL` with `11 PASS` and `46 skeleton-less`. A different FAIL count means the tree moved since planning — stop and reconcile against this plan's Scope Hypotheses before editing anything. *(completed: confirmed 19 FAIL, 11 PASS, 46 skeleton-less, 76 scanned, 19 [FAIL] lines)*
- [x] Read `specs/state.json`'s `file_scope` for this task (`jq -r '.active_projects[] | select(.project_number==522) | .file_scope'`). Confirm all nineteen paths are present — plan postflight's `plan-file-scope-harvest.sh` pass should have widened it from the creation-time four. *(completed: widened already, 22 entries — 19 agent files + 3 fixture files)*
- [x] If `file_scope` still lists only the four CONFIRMED-FAIL paths, widen it via the sanctioned path before Wave 2 starts: `bash .claude/scripts/update-task-status.sh preflight 522 implement "$session_id" --file-scope-add='[<the fifteen domain-shaped paths>]'`. Do not hand-edit `specs/state.json`. *(completed: not needed, already widened)*
- [x] Re-read the dispatch's `concurrent_siblings` territory and confirm no sibling declares any of the nineteen paths (none did at plan time). *(completed: confirmed, no overlap with tasks 563 or 338)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` over this phase's two `specs/**` paths returns `__FULL_SWEEP__` as its entire output — no suite covers a `specs/**` fixture — so under sub-case (a) the covering check is the `prose` row's diff read-through of the fixture copy, plus the harness's own exit-0 run and its asserted summary line; neither path is a report/plan/summary artifact, so `validate-artifact.sh` does not apply and `--only-gate 3,4` would be wrong (`specs/**` is the task-reference lint's own exempt tree).

**Scope Hypothesis**: the harness reports exactly 19 FAIL / 11 PASS / 46 skeleton-less at starting commit `19253550854a9cc40ded47f869819e29aa366343`, and `file_scope` needs widening from 4 paths to 19. Confirm both by the two reads above before Wave 2 begins; a mismatch invalidates the per-phase Scope Hypotheses downstream and is a stop condition, not a note.

**Files to modify**:

- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh` - harness copy; verify present and depth-correct, re-copy only if absent
- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-pre-edit.txt` - new; the durable pre-edit harness verdict

**Verification**:

- The harness exits 0 and its summary line reads `76 agent file(s) scanned, 30 with an embedded skeleton (11 PASS, 19 FAIL), 46 skeleton-less, 4 under extensions/formal/`.
- `baseline-pre-edit.txt` exists, is non-empty, and contains exactly 19 lines matching `^\[FAIL\]`.
- `specs/state.json`'s `file_scope` for this task contains all nineteen paths.

---

### Phase 2: Four confirmed-FAIL skeletons [COMPLETED]

**Goal**: The three near-conformant summary skeletons gain their missing three headings, and
`web-research-agent.md`'s one-character heading defect is corrected.

**Tasks**:

- [x] `nix-implementation-agent.md` (classified summary fence 310-346; `## Notes` at 343): insert `## Impacts`, `## Follow-ups`, `## References` after the `## Notes` body and before the closing fence, each with one nix-flavored example line (e.g. Impacts — a downstream effect such as a changed option now consumed by other modules; Follow-ups — a remaining item, `- None` when there are none; References — paths to the plan and reports informing the summary). Add the summary "Copy source" pointer line immediately above the opening fence at 310. *(completed)*
- [x] `neovim-implementation-agent.md` (classified summary fence 268-303; `## Notes` at 300): same three headings, same position, neovim-flavored example lines. Same pointer line above the fence at 268. *(completed)*
- [x] `web-implementation-agent.md` (classified summary fence 313-349; `## Notes` at 346): same three headings, same position, web-flavored example lines. Same pointer line above the fence at 313. *(completed)*
- [x] `web-research-agent.md` (classified report fence 230-284): change line 247 from `## Context and Scope` to `## Context & Scope`. Add the report "Copy source" pointer line immediately above the opening fence at 230. Leave `## Risks and Mitigations` at 278 untouched — it is not a required heading (recorded as a follow-up). *(completed)*
- [x] Re-read each file immediately before editing it (six sibling dispatches are live on this tree). *(completed: no sibling collisions observed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's four paths selects `test-lint-agent-contracts-heartbeat.sh` and `test-lint-agent-contracts.sh` — the two suites that actually lint these files' contracts — and both were measured PASS at starting commit `19253550854a9cc40ded47f869819e29aa366343`, so a narrowed pass is the cheapest check that covers a per-file markdown edit with no cross-cutting surface.

**Scope Hypothesis**: exactly four files; the three summary files are each missing exactly `Impacts`, `Follow-ups`, `References` and nothing else, and `web-research-agent.md` is missing only `Context & Scope`. Confirm per file against `baseline-pre-edit.txt`'s own `[FAIL]` line for that path before editing it, rather than from this plan's restatement.

**Files to modify**:

- `agent-system/extensions/nix/agents/nix-implementation-agent.md` - add three summary headings + Copy source pointer
- `agent-system/extensions/nvim/agents/neovim-implementation-agent.md` - add three summary headings + Copy source pointer
- `agent-system/extensions/web/agents/web-implementation-agent.md` - add three summary headings + Copy source pointer
- `agent-system/extensions/web/agents/web-research-agent.md` - ampersand correction at line 247 + Copy source pointer

**Verification**:

- `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/{nix,nvim,web}/agents/*.md'` reports `[PASS]` for all four files and no `[FAIL]`.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/nix/agents/nix-implementation-agent.md agent-system/extensions/nvim/agents/neovim-implementation-agent.md agent-system/extensions/web/agents/web-implementation-agent.md agent-system/extensions/web/agents/web-research-agent.md` passes (both selected suites green).
- Each new heading has a non-empty body line beneath it in the diff.

---

### Phase 3: Epidemiology and present clusters [COMPLETED]

**Goal**: Five domain-shaped skeletons across two extensions conform additively, with every
purpose-built section preserved.

**Tasks**:

- [x] `epi-implement-agent.md` (classified summary fence 359-407; has `## Overview` at 366): add `## What Changed`, `## Decisions`, `## Impacts`, `## Follow-ups`, `## References`. `## Key Results` (380) and `## Scripts Created` (370) are a reasonable basis for `## What Changed`'s body — summarize from them rather than leaving a stub, and keep both domain sections. Apply the rename rule to `## Next Steps` (404): if its content is wholly forward-looking remaining items, rename it `## Follow-ups`; if it carries something `## Follow-ups` does not, add `## Follow-ups` alongside and leave it. Record which call was made. *(completed: renamed `## Next Steps` to `## Follow-ups` — content was wholly forward-looking remaining items; kept Scripts Created and Key Results intact as basis for What Changed)*
- [x] `epi-research-agent.md` (classified report fence 251-310 only — the continuation fence at 318-350 is **not** read by the harness; has `## Executive Summary` at 260): add `## Context & Scope`, `## Findings`, `## Decisions`, `## Recommendations` inside 251-310. `## R Package Recommendations` (327, and in the unclassified fence besides) does not satisfy `## Recommendations` — keep it, add the generic heading. Use `## Findings` as a real section, not an empty umbrella. *(completed: all four added inside the classified fence, before the "Example:"/```r boundary that closes it)*
- [x] `budget-agent.md` (classified report fence 483-558; has `## Findings` at 496): rename `## Summary` (492) to `## Executive Summary` (wholly subsumed), then add `## Context & Scope`, `## Decisions`, `## Recommendations`. Note `### Scope` (498) is nested under `## Findings` and does **not** satisfy `## Context & Scope` — leave it in place. *(completed: `### Scope` left untouched under Findings)*
- [x] `slide-critic-agent.md` (classified report fence 246-313; has `## Recommendations` at 292): rename `## Summary` (284) to `## Executive Summary` if wholly subsumed, add `## Context & Scope`, add `## Decisions`, and satisfy `## Findings` — either by renaming `## Per-Slide Findings` (266) to `## Findings` with its slide subsections nested beneath, or by adding `## Findings` as a real section above it. `## Per-Slide Findings` does not satisfy the required heading as spelled. *(completed: renamed `## Summary` to `## Executive Summary` — wholly subsumed tally/strengths section; renamed `## Per-Slide Findings` to `## Findings` with Slide 1/2/General subsections kept nested)*
- [x] `slides-research-agent.md` (classified report fence 180-216; has `## Executive Summary` at 189): add `## Context & Scope`, `## Findings`, `## Decisions`, `## Recommendations`. `## Recommended Theme` (207) does not satisfy `## Recommendations` — keep it. *(completed: `## Recommended Theme` left intact alongside the new `## Recommendations`)*
- [x] Add the matching report or summary "Copy source" pointer line above each edited skeleton's opening fence. *(completed for all five)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's five paths returns `__FULL_SWEEP__` as its entire output — no test suite covers these source-store agent markdown files — so under sub-case (b) the covering check is `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` (repo root as `TARGET`, since it holds both a deployed `.claude/` tree and the source store), measured PASS at starting commit `19253550854a9cc40ded47f869819e29aa366343`.

**Scope Hypothesis**: exactly five files, with the per-file missing-heading sets named in the tasks above (epi-implement: 5 summary headings; epi-research: 4 report headings; budget: 4; slide-critic: 4; slides-research: 4). Confirm each against `baseline-pre-edit.txt`'s own `[FAIL]` line for that path before editing it.

**Files to modify**:

- `agent-system/extensions/epidemiology/agents/epi-implement-agent.md` - add five summary headings + Copy source pointer
- `agent-system/extensions/epidemiology/agents/epi-research-agent.md` - add four report headings inside the classified fence + Copy source pointer
- `agent-system/extensions/present/agents/budget-agent.md` - rename Summary, add three report headings + Copy source pointer
- `agent-system/extensions/present/agents/slide-critic-agent.md` - rename Summary, satisfy Findings, add two report headings + Copy source pointer
- `agent-system/extensions/present/agents/slides-research-agent.md` - add four report headings + Copy source pointer

**Verification**:

- `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/{epidemiology,present}/agents/*.md'` reports no `[FAIL]` for any of the five files.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` reports PASS with both gates actually running (neither SKIPped).
- Every existing domain section still present in the diff except where a rename was explicitly recorded as wholly subsumed.

---

### Phase 4: Founder report agents with Summary, Findings and Recommendations present [COMPLETED]

**Goal**: Four founder report skeletons that already carry `## Findings` and `## Recommendations`
gain the three headings they are missing, under one uniform treatment.

**Tasks**:

- [x] For each of `analyze-agent.md` (classified fence 195-268), `finance-agent.md` (359-446), `legal-council-agent.md` (200-272), `market-agent.md` (196-262): rename `## Summary` to `## Executive Summary` (wholly subsumed in all four — each file's `## Summary` is the report's opening precis and there is no separate executive-level section it would collide with), insert `## Context & Scope` immediately after it, and insert `## Decisions` after `## Findings` and before `## Recommendations`, matching the canonical contract order. *(completed for all four)*
- [x] Give each new `## Context & Scope` and `## Decisions` one real founder-flavored example line (scope boundary of the analysis; a methodology or source-selection decision made during the pass). Do not leave either as a stub. *(completed)*
- [x] Leave every domain section intact: `## Strategic Observations` / `## Inversion Analysis` (analyze), `## Mode-Specific Analysis` / `## Artifacts Generated` (finance), `## Mode-Specific Guidance` / `## Escalation Assessment` / `## Red Flags to Investigate` (legal-council), `## Methodology Recommendation` (market — note it does **not** satisfy `## Recommendations`, which already exists separately at 245), plus each file's `## Data Quality Assessment` and `## Next Steps`. *(completed: all domain sections preserved, none renamed)*
- [x] Add the report "Copy source" pointer line above each of the four skeletons' opening fences. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's four paths returns `__FULL_SWEEP__` as its entire output — no test suite covers these source-store agent markdown files — so under sub-case (b) the covering check is `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`, measured PASS at starting commit `19253550854a9cc40ded47f869819e29aa366343`.

**Scope Hypothesis**: exactly four files, each missing exactly `Executive Summary`, `Context & Scope`, `Decisions` and nothing else — the one sub-cluster in this task with a genuinely uniform gap. Confirm each against `baseline-pre-edit.txt`'s own `[FAIL]` line before editing; a file whose line names a fourth missing heading belongs in Phase 5, not here.

**Files to modify**:

- `agent-system/extensions/founder/agents/analyze-agent.md` - rename Summary, add Context & Scope and Decisions + Copy source pointer
- `agent-system/extensions/founder/agents/finance-agent.md` - same treatment
- `agent-system/extensions/founder/agents/legal-council-agent.md` - same treatment
- `agent-system/extensions/founder/agents/market-agent.md` - same treatment

**Verification**:

- `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/founder/agents/*.md'` reports `[PASS]` for all four (other founder files may still `[FAIL]` until Phases 5 and 6 land — check these four by name).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` reports PASS with both gates running.

---

### Phase 5: Founder report agents needing four headings [COMPLETED]

**Goal**: Four founder report skeletons with heterogeneous gaps conform, including the two whose
required headings must move into the fence the harness actually reads.

**Tasks**:

- [x] `founder-spreadsheet-agent.md` (classified fence 354-424; has `## Findings` at 366): rename `## Summary` (362) to `## Executive Summary`, add `## Context & Scope`, `## Decisions`, `## Recommendations`. *(completed)*
- [x] `strategy-agent.md` (classified fence **217-253 only**): rename `## Summary` (225) to `## Executive Summary`, add `## Context & Scope` and `## Decisions` inside 217-253, and add `## Recommendations` inside 217-253. **The existing `## Recommendations` at line 307 sits in the unclassified continuation fence 259-324 and is invisible to the harness** — this is why the sweep reports it missing. Either add the required heading inside the classified fence or merge the two fences into one classified block; do not assume line 307 counts. *(completed: merged the two fences into one classified block by converting the nested "Draft Positioning Statement" example's bare ``` delimiters to ~~~ tildes, which the harness's backtick-only fence regex does not toggle on — this makes the original ## Recommendations at line 307 count directly, confirmed by harness PASS verdict; also added Executive Summary, Context & Scope, and Decisions near the top of the merged block)*
- [x] `deck-research-agent.md` (classified fence 191-286; `### Recommendations` at 276 already satisfies at nested depth): rename `## Summary` (199) to `## Executive Summary`, add `## Context & Scope`, `## Findings`, `## Decisions`. `## Slide Content Analysis` (203) and `## Source Material Summary` (262) are a reasonable basis for `## Findings`'s body — summarize from them; keep both. *(completed)*
- [x] `project-agent.md` (classified fence 634-740; has `## Recommendations` at 720): add `## Executive Summary`, `## Context & Scope`, `## Findings`, `## Decisions`. Note `## Executive Assessment` (645) does **not** satisfy `## Executive Summary`, and `## Summary Statistics` (705) satisfies nothing — apply the rename rule to `## Executive Assessment` only if its content is wholly subsumed, otherwise add alongside. `### Key Findings (Top 3)` (651) does not satisfy `## Findings` either. *(completed: added Executive Summary alongside Executive Assessment rather than renaming — Executive Assessment's dashboard content (health/confidence/recommended action) is distinct from a narrative summary, not wholly subsumed; Executive Assessment and Key Findings (Top 3) both kept intact)*
- [x] Add the report "Copy source" pointer line above each of the four skeletons' opening fences. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's four paths returns `__FULL_SWEEP__` as its entire output — no test suite covers these source-store agent markdown files — so under sub-case (b) the covering check is `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`, measured PASS at starting commit `19253550854a9cc40ded47f869819e29aa366343`.

**Scope Hypothesis**: exactly four files, each missing four report headings, with per-file sets as named above (spreadsheet and strategy: Executive Summary / Context & Scope / Decisions / Recommendations; deck-research and project: Executive Summary / Context & Scope / Findings / Decisions). Confirm each against `baseline-pre-edit.txt`'s own `[FAIL]` line before editing.

**Files to modify**:

- `agent-system/extensions/founder/agents/founder-spreadsheet-agent.md` - rename Summary, add three report headings + Copy source pointer
- `agent-system/extensions/founder/agents/strategy-agent.md` - rename Summary, add three report headings inside the classified fence (or merge fences) + Copy source pointer
- `agent-system/extensions/founder/agents/deck-research-agent.md` - rename Summary, add Context & Scope, Findings, Decisions + Copy source pointer
- `agent-system/extensions/founder/agents/project-agent.md` - add four report headings + Copy source pointer

**Verification**:

- `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/founder/agents/*.md'` reports `[PASS]` for all four by name.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` reports PASS with both gates running.
- `strategy-agent.md`'s new `## Recommendations` is confirmed to lie inside the classified fence, verified by the harness verdict rather than by a `grep` for the heading.

---

### Phase 6: Founder summary agents [COMPLETED]

**Goal**: The two founder summary skeletons, which currently satisfy none of the six required
summary headings, conform in full.

**Tasks**:

- [x] `deck-builder-agent.md` (classified summary fence 364-405): rename `## Changes Made` (370) to `## What Changed` (wholly subsumed), add `## Overview` as the skeleton's first section, and add `## Decisions`, `## Impacts`, `## Follow-ups`, `## References`. Keep `## Files Created`, `## Slide Population`, `## Verification`, `## Notes` intact. *(completed)*
- [x] `founder-implement-agent.md` (classified summary fence 1016-1078): rename `## Changes Made` (1023) to `## What Changed`, add `## Overview` first, and add `## Decisions`, `## Impacts`, `## Follow-ups`, `## References`. Keep `## Files Created`, `## Research Integration`, `## Key Results`, `## Typst Output`, `## Verification`, `## Notes` intact. *(completed)*
- [x] Give each new heading one real founder-flavored example line — Impacts naming a downstream effect of the deliverable, Follow-ups a remaining item with `- None` as the canonical empty value, References the paths to the plan and reports informing the summary. *(completed)*
- [x] Add the summary "Copy source" pointer line above each of the two skeletons' opening fences. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's two paths selects `test-lint-agent-contracts-heartbeat.sh`, the suite that actually lints these files' contracts, measured PASS at starting commit `19253550854a9cc40ded47f869819e29aa366343`; `bash .claude/scripts/verify-touched.sh` over both paths is therefore the cheapest covering check for a per-file markdown edit with no cross-cutting surface.

**Scope Hypothesis**: exactly two files, each missing all six summary headings (`Overview`, `What Changed`, `Decisions`, `Impacts`, `Follow-ups`, `References`) — the widest per-file gap in this task. Confirm both against `baseline-pre-edit.txt`'s own `[FAIL]` lines before editing.

**Files to modify**:

- `agent-system/extensions/founder/agents/deck-builder-agent.md` - rename Changes Made, add five summary headings + Copy source pointer
- `agent-system/extensions/founder/agents/founder-implement-agent.md` - rename Changes Made, add five summary headings + Copy source pointer

**Verification**:

- `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh 'agent-system/extensions/founder/agents/*.md'` reports `[PASS]` for both files by name.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/founder/agents/deck-builder-agent.md agent-system/extensions/founder/agents/founder-implement-agent.md` passes.
- Each of the six required headings is present inside the classified fence of both files, with a non-empty body line beneath it.

---

### Phase 7: Whole-sweep conformance verification [COMPLETED]

**Goal**: One harness run over the whole agent corpus proves all nineteen `[FAIL]` entries are
gone with no new one introduced, and the scoped touched-path check over every file this task
edited is green.

**Tasks**:

- [x] Run `bash specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh > specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-post-edit.txt` over the full corpus (no glob argument). *(completed: exit 0, summary line reads 76 scanned, 30 with skeleton (30 PASS, 0 FAIL), 46 skeleton-less, 4 under formal/)*
- [x] Diff `baseline-post-edit.txt` against `baseline-pre-edit.txt` and confirm: every one of the 19 `[FAIL]` lines is gone, no new `[FAIL]` line appeared, the `PASS` count rose from 11 to 30, and the skeleton-less count is unchanged at 46 (this task adds no skeleton and removes none). *(completed: diff shows exactly the 19 FAIL->PASS transitions, no other line changed)*
- [x] Run `bash .claude/scripts/verify-touched.sh` over all nineteen edited source-store paths in one invocation and confirm it passes. *(completed: exit 0; 6 suites selected (test-lint-agent-contracts.sh, -heartbeat.sh, -handoff-section.sh, -await-notification.sh), 4 unique ran, all PASS, 0 owed, 14 non-blocking NO-SUITE-BY-CLASS notices)*
- [x] Confirm the two loaded extensions' deployed mirrors (`nix`, `nvim`) are left to the completion-deploy gate rather than hand-edited: no file under `.claude/agents/` appears in this task's own diff. `web`, `founder`, `present`, and `epidemiology` are not loaded in this repository and have no mirror. *(completed: confirmed via git diff --name-only across all six phase commits -- zero .claude/agents/ paths)*
- [x] Record, in the implementation summary, each per-file rename-vs-add call made under the Phase 3/4/5/6 rename rule, so a future reader can see which domain headings were subsumed and which were preserved alongside. *(completed: recorded in summary's Decisions section)*
- [x] State explicitly that the complete gate set is deferred to this `/orchestrate` invocation's own batch gate stage; do not invoke the full battery as this phase's own criterion. *(completed: stated in summary; this phase ran only the scoped verify-touched.sh check per the dispatch's Batch Gate Deferral directive, never a full verify-deploy.sh sweep)*

**Timing**: 0.5 hours

**Depends on**: 2, 3, 4, 5, 6

**Verification Tier**: full

**Scope Hypothesis**: the post-edit harness run reports 0 `[FAIL]`, 30 `[PASS]`, 46 skeleton-less across 76 scanned files, i.e. exactly 19 `[FAIL]` -> `[PASS]` transitions and no other verdict change. These figures are derived arithmetically from Phase 1's measured pre-edit baseline (19 FAIL + 11 PASS = 30), not independently observed — confirm them against the actual pre/post diff, and treat any other delta (a new `[FAIL]`, a changed skeleton-less count, a changed scan total) as a real finding to investigate rather than noise to absorb.

**Files to modify**:

- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-post-edit.txt` - new; the post-edit harness verdict, the artifact the pre/post diff is read from

**Verification**:

- The full-corpus harness run exits 0 and its summary line reports `0 FAIL` with `30 PASS` and `46 skeleton-less`.
- The pre/post diff shows exactly 19 `[FAIL]` -> `[PASS]` transitions and no other verdict change.
- `bash .claude/scripts/verify-touched.sh <all nineteen paths>` passes — this is this phase's own in-dispatch obligation for the `full` tier.
- **The complete gate set is explicitly deferred to the orchestration close** (`/orchestrate`'s once-per-invocation batch gate stage), not run independently here. Under a standalone, non-orchestrated run with no such close to defer to, this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [ ] Pre-edit baseline captured: 19 `[FAIL]`, 11 `[PASS]`, 46 skeleton-less, 76 scanned.
- [ ] Post-edit harness run: 0 `[FAIL]`, 30 `[PASS]`, 46 skeleton-less, 76 scanned.
- [ ] Every one of the 19 formerly-failing files now `[PASS]`, by name, not by aggregate count.
- [ ] No new `[FAIL]` and no change in the skeleton-less population.
- [ ] `test-lint-agent-contracts.sh` and `test-lint-agent-contracts-heartbeat.sh` green over the edited paths.
- [ ] Gates 3 (doc-lint) and 4 (task-reference lint) PASS with both gates actually running.
- [ ] Every added heading carries a non-empty body line; no bare stubs in any diff.
- [ ] Every added heading lies inside the fence the harness classifies, confirmed by harness verdict rather than by text search.
- [ ] No file under `.claude/**` was hand-edited.

## Artifacts & Outputs

- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/sweep-skeletons.sh` — depth-correct harness copy (placed during the plan dispatch; re-runnable with an optional glob argument for cluster-scoped runs).
- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-pre-edit.txt` — pre-edit harness verdict.
- `specs/522_report_summary_skeleton_conformance_across_extensions/fixtures/baseline-post-edit.txt` — post-edit harness verdict.
- Nineteen edited agent definition files under `agent-system/extensions/{nix,nvim,web,epidemiology,present,founder}/agents/`.
- Implementation summary recording the per-file rename-vs-add calls.

## Rollback/Contingency

Every edit is an additive markdown change inside a fenced skeleton in a single source-store file,
with no cross-file coupling and no generated surface derived from it. Reverting one file is
`git revert` of that file's own phase commit, or `git checkout <starting-commit> -- <path>` on a
clean tree; the phase granularity (one commit per verified-green sub-step) means a bad cluster can
be dropped without touching the others.

If a required heading cannot be placed without displacing a domain section whose content is
genuinely distinct — the one case the research report flagged as potentially lossy — stop on that
file, leave it `[FAIL]`, finish every other file in its phase, and record the specific collision
in the implementation summary as an explicit exclusion. Do not force a rename that drops content,
and do not reach for a `validate-artifact.sh` change: that alternative was considered and rejected
in the research phase's Decisions, and reopening it is a new task, not a contingency for this one.

Before any intentional rollback that a guard would otherwise block, run
`bash .claude/scripts/git-snapshot.sh 522` first. For an ordinary defensive checkpoint before a
large multi-file phase, use `bash .claude/scripts/git-snapshot.sh 522 --no-revert`, which is
durable without reverting the working tree — six sibling dispatches are live on this tree and the
reverting default mode would capture their in-flight edits.
