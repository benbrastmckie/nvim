# Research Report: Task #522

**Task**: 522 - Fix report/summary heading-skeleton conformance across agents
**Started**: 2026-11-30T20:29:42Z
**Completed**: 2026-11-30T21:10:00Z
**Effort**: medium
**Dependencies**: None (parent: task 495, archived)
**Sources/Inputs**: - Codebase (`agent-system/extensions/core/scripts/validate-artifact.sh`, `report-format.md`, `summary-format.md`), a re-run of the archived sweep fixture against the live repository, direct reads of all four CONFIRMED-FAIL agent files and the fifteen domain-shaped agent files, `specs/archive/495_formal_research_agents_report_section_conformance/` fixtures and issues
**Artifacts**: - this report
**Standards**: report-format.md, summary-format.md, subagent-return.md

## Executive Summary

- The sweep-baseline enumeration this task's description cites is real, locatable, and — after
  a fresh re-run of its own fixture script against the live tree — still byte-identical for
  every `[FAIL]` entry: the four CONFIRMED FAILs and the fifteen domain-shaped FAILs are
  unchanged 23 days later. Nothing has drifted; this report's recommendations act on a
  re-verified premise, not a stale citation.
- A precedent, lower-risk remediation pattern for the domain-shaped ruling already exists and is
  shipped today: task 495's own four formal-cluster research agents (and, independently,
  `lean-implementation-agent.md`) carry the generic required headings verbatim as additive
  top-level sections alongside rich domain-specific structure, with a one-line "Copy source"
  pointer rather than a restated contract. No validator change, no new declaration schema. This
  report recommends the same pattern for the fifteen domain-shaped agents, not a new
  "declared domain shape" feature in `validate-artifact.sh` — see Decisions.
- The task description's own "NO SKELETON AT ALL" characterization ("seven agents across typst,
  z3, books, latex, python, rust and cslib") is a severe undercount of the authoritative
  sweep-baseline it claims to summarize: the live, freshly re-run count is **46 skeleton-less
  agent files across 14 extensions**, with `core` (8) and `filetypes` (7) — neither named in the
  dispatch text — larger than every named extension except `present`. This cluster is,
  correctly, outside this task's own file_scope and this task's own closing instruction ("resolve
  that ruling before editing fifteen files") never asks for it to be edited; the undercount
  matters only because it will mislead a reader into thinking the remaining backlog is small.
  See Findings and Follow-ups.
- `specs/state.json`'s `file_scope` for task 522 currently lists only the four CONFIRMED-FAIL
  paths, not the fifteen domain-shaped paths the task's own description calls for editing. This
  is a real scope/file_scope mismatch to resolve before implementation, not a research finding
  about external code — see Recommendations.

## Context & Scope

This is a follow-up to task 495 (archived), whose own Phase-1 sweep against
`validate-artifact.sh`'s live `REPORT_SECTIONS`/`SUMMARY_SECTIONS` arrays and its own
`^##+ {section}` regex found heading-contract gaps in agent files well beyond the four formal
research agents (`formal-research-agent.md`, `logic-research-agent.md`, `math-research-agent.md`,
`physics-research-agent.md`) task 495 itself remediated. That broader finding was recorded as
`iss_1793997449338_BjRvG0` (class `artifact-format-gap`) in task 495's own issue log, with an
explicit recommendation to split the domain-shaped cluster into "separate per-extension records."
Task 522 instead consolidates the four CONFIRMED FAILs and the fifteen-agent domain-shaped
cluster into one task, and explicitly defers a ruling on how to treat the domain-shaped cluster
rather than editing it uniformly.

Scope of this research pass:
1. Locate and re-verify the authoritative enumeration the task description cites.
2. Confirm the exact current heading content of the four CONFIRMED-FAIL files and the
   web-research-agent report-type FAIL, to scope the precise minimal edit each needs.
3. Examine the domain-shaped cluster's actual current skeletons (one representative file per
   sub-cluster: founder, present, epidemiology) to assess whether forcing the generic headings
   onto them is lossy or safely additive.
4. Locate and evaluate existing precedent for the "pointer-not-copy" remediation pattern the
   task description names as the template to follow.
5. Assess whether `validate-artifact.sh` has, or would need, a "declared domain shape" escape
   hatch, as the alternative ruling the description poses.
6. Reconcile the task description's "NO SKELETON AT ALL" characterization against a fresh
   re-run of the measurement, and determine whether that cluster belongs inside this task's edit
   scope.

Out of scope: writing or editing any agent file (this is the research phase); resolving the
backlog-reconciliation note about `reword_dead_lifecycle_command_prose_per_class` (already
disposed of in the dispatch's own BACKLOG RECONCILIATION section, which asserts no dependency
edge is needed because batch admission's file_scope overlap check serializes concurrent
dispatch if it ever occurs).

## Findings

### 1. The cited sweep-baseline exists, at a corrected path, and is still accurate today

The dispatch flagged `specs/495_formal_research_agents_report_section_conformance/fixtures/sweep-baseline.txt`
as `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]`. It exists at:

```
specs/archive/495_formal_research_agents_report_section_conformance/fixtures/sweep-baseline.txt
```

Task 495 is archived, which moved its directory under `specs/archive/`; the dispatch's path
search evidently did not check that prefix. The directory also carries the generating script,
`fixtures/sweep-skeletons.sh`, which re-derives `REPORT_SECTIONS`/`SUMMARY_SECTIONS` straight out
of `validate-artifact.sh` at run time (never a copy of the two arrays) and classifies every
`agent-system/extensions/*/agents/*.md` file's embedded fenced skeleton against them.

I re-ran that fixture script against the live tree (via a REPO_ROOT-pinned copy, since its
original relative path resolution assumed a pre-archive directory depth). Every `[FAIL]` line —
all 4 CONFIRMED FAILs and all 15 domain-shaped FAILs — is byte-identical to the 23-day-old
archived baseline, both in which files fail and in which specific headings each is reported
missing. The only differences between the archived baseline and a fresh run are agent-roster
churn unrelated to this task: `books-implementation-hard-agent.md`, `books-research-hard-agent.md`,
`cslib-implementation-hard-agent.md`, `cslib-research-hard-agent.md`,
`lean-implementation-hard-agent.md`, and `lean-research-hard-agent.md` no longer exist (consistent
with this repository's `--hard` mode no longer using a separate `-hard`-suffixed agent, per
`.claude/CLAUDE.md`'s Hard Mode section), while `core/agents/roadmap-agent.md`,
`core/agents/scout-agent.md`, and two new `typescript` agents have been added since — all four
skeleton-less. Net file count: 78 → 76; net skeleton-less count: unchanged at 46 (coincidental:
4 removed skeleton-less hard-agents, 4 added skeleton-less new agents); PASS count: 13 → 11 (the
two removed lean hard-agents were PASS, not skeleton-less). The premise this task's description
acts on is current, not stale.

### 2. The four CONFIRMED FAILs: precise, minimal, already-precedented fixes

Each confirmed-FAIL file's actual current heading set was read directly (not inferred from the
sweep message alone):

- **`agent-system/extensions/nix/agents/nix-implementation-agent.md`** — summary skeleton has
  `## Overview`, `## What Changed`, `## Decisions`, `## Plan Deviations`, `## Verification`,
  `## Notes`. Missing: `## Impacts`, `## Follow-ups`, `## References`.
- **`agent-system/extensions/nvim/agents/neovim-implementation-agent.md`** — identical shape and
  identical gap (`## Overview` … `## Notes`, missing the same three headings).
- **`agent-system/extensions/web/agents/web-implementation-agent.md`** — identical shape and
  identical gap.
- **`agent-system/extensions/web/agents/web-research-agent.md`** — report skeleton already has
  `## Executive Summary`, `## Findings`, `## Decisions`, and a nested `### Recommendations`
  (which satisfies the any-depth heading-prefix regex). The *only* defect is line 247:
  `## Context and Scope` — "and" instead of the required ampersand. `report-format.md`'s own
  "Required Section Headings (verbatim)" section states this match is exact-text, not fuzzy,
  with `## Context and Scope` not among the two previously-observed near-misses it names, but the
  same rule applies: this is a one-word rename, not a missing section.

### 3. A proven, shipped precedent for the "pointer-not-copy" remediation already covers both
   report-type and summary-type agents

`formal-research-agent.md` (one of the four agents task 495 remediated) embeds all five generic
report headings verbatim as top-level sections, interleaves one additive domain-only section
(`## Domain Analysis`) and per-domain subsections (`### {Domain 1} Findings`, `### Cross-Domain
Synthesis`) between `## Findings`'s header and `## Recommendations`, and closes with:

> **Copy source**: `general-research-agent.md`'s `### Stage 6: Create Research Report` is the
> canonical shape for the required metadata/sections above; the domain-specific fields and
> sections … are additive, not a replacement. The five required section headings … are verbatim
> and non-paraphrasable.

Independently, `lean-implementation-agent.md` (PASS, summary-type) does the identical thing for
the summary contract: all six required headings present verbatim (`## Overview` through
`## References`), with Lean-specific content folded into `## What Changed` and `## Verification`
rather than displacing any required heading, and its own closing instruction: "Place
lean-specific content … inside `## What Changed` and `## Verification` rather than as new
top-level sections, so the six required headings stay intact," plus its own "Copy source:
`general-implementation-agent.md`'s `### Stage 6: Create Implementation Summary`" line just above
the skeleton. This is an exact template for the three CONFIRMED-FAIL summary agents (nix/neovim/
web-implementation-agent.md): add `## Impacts`, `## Follow-ups`, `## References` after the
existing `## Notes` section, each with a short domain-flavored example line, plus the same
"Copy source" pointer sentence — no restated contract prose, consistent with the dispatch's own
instruction not to reintroduce per-agent verbatim copies.

### 4. The domain-shaped cluster's actual skeletons are genuinely richer, not merely relabeled

Read in full: `founder/agents/analyze-agent.md` (report), `present/agents/budget-agent.md`
(report), `epidemiology/agents/epi-research-agent.md` (report), and
`epidemiology/agents/epi-implement-agent.md` (summary).

- `analyze-agent.md`'s report has `## Summary` (not `## Executive Summary`), `## Findings`, then
  domain-only sections — `## Strategic Observations` (with `### Where You Can Win`, `### Where
  You Must Defend`, `### White Space Opportunities`), `## Inversion Analysis` (with
  `### Vulnerabilities Identified`), `## Recommendations`, `## Data Quality Assessment`, and
  `## Next Steps` — and no `## Context & Scope` or top-level `## Decisions` at all.
- `budget-agent.md`'s report has `## Summary`, `## Findings` (with `### Scope`, `### Personnel`,
  `### Equipment`, `### Travel`, `### Other Direct Costs`, `### Budget Summary`,
  `### Indirect Cost Calculation`, `### Data Quality Assessment`), `## Artifacts Generated`, and
  `## Next Steps` — no `## Context & Scope`, `## Decisions`, or `## Recommendations` at the
  generic position (note `### Scope` is a *nested* heading under `## Findings`, not the required
  `## Context & Scope`, and does not satisfy it: the required text is exact, "Context & Scope,"
  not "Scope").
- `epi-research-agent.md`'s "Study Design Report" skeleton has `## Executive Summary` (already
  conformant to that one heading) then an entirely domain-shaped structure: `## Study Overview`,
  `## Data Inventory`, `## Proposed Analysis Phases`, `## Statistical Approach`,
  `## Data Quality Issues`, `## R Package Recommendations`, `## Content Gaps`,
  `## Reporting Checklist` — missing `## Context & Scope`, `## Findings`, `## Decisions`,
  `## Recommendations` (note the existing `## R Package Recommendations` does not satisfy
  `## Recommendations`: the exact-text matching rule governing near-misses applies the same way
  here it does for `## Recommended Next Steps` elsewhere).
- `epi-implement-agent.md`'s "Implementation Summary" skeleton has `## Overview`,
  `## Scripts Created`, `## Key Results` (with `### Primary Analysis`, `### Sensitivity
  Analyses`), `## Data Quality Notes`, `## Outputs`, `## Reporting Checklist Status`,
  `## Next Steps` — missing `## What Changed`, `## Decisions`, `## Impacts`, `## Follow-ups`,
  `## References`.

These are genuinely different, purpose-built document shapes (a competitive-analysis report, a
budget report, an epidemiological study-design report) that happen to land in a `specs/*/reports`
or `specs/*/summaries` directory subject to the one universal, generic check. None of their
domain sections duplicate a required heading under different wording; the gap is real, not a
naming mismatch the validator over-strictly rejects.

### 5. No "declared domain shape" mechanism exists in `validate-artifact.sh` today

A repo-wide search for `domain.shape`, `domain-shape`, `domain-customis(ed)`, or any array named
like `REPORT_SECTIONS_DOMAIN` returns nothing. `validate-artifact.sh`'s `REPORT_SECTIONS`/
`SUMMARY_SECTIONS` are two fixed bash arrays with no per-file or per-extension override path; the
only existing extensibility precedent of this shape in the script is the unrelated
`coupled_generated_surfaces` / `verification_scope` declaration mechanism read from
`.claude-extensions.json`, which is itself a materially bigger piece of machinery (JSON schema,
fail-open reader, per-entry validation, warning-on-drop) built for a different problem (declaring
generated-file regeneration obligations and suite-selection roots), not a template that could be
trivially repurposed here.

## Decisions

- **Ruling on the domain-shaped cluster (the decision task 522's description asks be resolved
  before editing the fifteen files): conform, via the proven additive pointer-not-copy pattern —
  do not add a "declared domain shape" escape hatch to `validate-artifact.sh`.** Rationale: (a)
  the pattern is already shipped and working for four research agents and, independently, for an
  implementation agent, so it carries no new design risk; (b) Finding 4 shows the required
  headings can be added without removing or renaming a single existing domain section — this is
  additive, not lossy; (c) a validator feature would need a new declaration schema plus changes
  to a widely depended-on core script, for a benefit (saving roughly three to five headings per
  agent) that does not clear that bar; (d) it keeps exactly one validation path for every report/
  summary artifact in the repository, which is the same principle the dispatch's own
  "pointer-not-copy… do not reintroduce per-agent verbatim copies" instruction is already applying
  to the contract-description axis — applying it to the headings-shape axis too is the consistent
  reading, not a new one.
- The "NO SKELETON AT ALL" cluster (46 agents, 14 extensions per the fresh re-run) is **not**
  in this task's edit scope. The task description's own closing instruction gates only "editing
  fifteen files" on the ruling above; it never asks for the skeleton-less agents to be edited,
  and `specs/state.json`'s current `file_scope` for task 522 contains none of them. Treat this as
  confirmed out-of-scope context, matching task 495's own recorded recommendation
  (`iss_1793997449338_BjRvG0`) to split such work into separate per-extension records, rather than
  as an omission this task should absorb.

## Recommendations

1. For the four CONFIRMED FAILs, make the minimal, already-precedented edits:
   - `nix-implementation-agent.md`, `neovim-implementation-agent.md`,
     `web-implementation-agent.md`: add `## Impacts`, `## Follow-ups`, `## References` (each with
     one short domain-flavored example bullet) after the existing `## Notes` section, plus a
     one-line "Copy source: `general-implementation-agent.md`'s `### Stage 6: Create
     Implementation Summary`" pointer immediately above the skeleton, mirroring
     `lean-implementation-agent.md`'s exact wording pattern.
   - `web-research-agent.md`: rename line 247 from `## Context and Scope` to `## Context & Scope`
     (one-word/one-character fix). Consider also adding the equivalent "Copy source:
     `general-research-agent.md`'s `### Stage 6: Create Research Report`" pointer line for
     consistency with the other three fixes, though this file is otherwise already conformant.
2. For the fifteen domain-shaped agents, add the missing generic headings verbatim as additive
   top-level (or, where more natural given the surrounding structure, nested) sections, following
   `formal-research-agent.md`'s and `lean-implementation-agent.md`'s worked examples exactly:
   never rename or remove an existing domain section (e.g. keep `## Summary` as its own
   additional section if it serves a purpose distinct from a new `## Executive Summary`, or fold
   it into the new heading if it is purely duplicative — the plan phase should make this call
   per file, not uniformly); fold domain-specific narrative into the body of the new generic
   headings where that reads naturally (e.g. `epi-implement-agent.md`'s existing `## Key Results`
   content is a reasonable basis for `## What Changed`'s body) rather than leaving the new
   headings as bare duplicative stubs; close each with the same one-line "Copy source" pointer.
3. Before implementation starts, reconcile `specs/state.json`'s `file_scope` for task 522: it
   currently lists only the four CONFIRMED-FAIL paths. If the plan phase confirms the fifteen
   domain-shaped paths as in-scope edits (per the ruling above), expand `file_scope` to include
   them via the sanctioned status-sync path before those files are touched, so territory
   declarations stay accurate for any concurrent sibling dispatch.
4. Do not fix `core/agents/README.md`'s `[SKELETON-LESS]` classification as part of any future
   NO-SKELETON remediation task without first confirming it is a real agent definition file: it
   is very likely a sweep methodology false positive (a directory README, not an agent that ever
   writes a report/summary artifact), and a future sweep-consuming task should exclude it or
   verify it explicitly rather than carry it forward uncritically.

## Risks & Mitigations

- **Risk**: a plan author mechanically appends the three missing summary headings as bare, empty
  stub sections to satisfy the regex without writing real guidance, repeating the shape of defect
  this whole lineage (task 495 → this task) exists to fix at a higher level. **Mitigation**:
  the "Copy source" pointer plus one real example bullet per new heading (as
  `lean-implementation-agent.md` and `formal-research-agent.md` both do) is the standard this
  report recommends following, not a bare heading with no content.
- **Risk**: for the domain-shaped cluster, mechanically renaming an existing domain heading
  (e.g. `## Summary` → `## Executive Summary`) could silently drop a distinct, intentional
  section if the file actually uses both concepts separately. **Mitigation**: Decisions above
  defers the rename-vs-add call to a per-file judgment at plan/implementation time rather than
  prescribing one uniform transformation; Finding 4's per-file reads give the plan phase the
  concrete current heading set needed to make that call correctly for each of the fifteen files.
- **Risk**: a future sweep-based task over-trusts the 46-skeleton-less figure without re-deriving
  it, the same staleness class this report's own Context & Scope section exists to avoid.
  **Mitigation**: this report's Finding 1 shows the re-run procedure (a REPO_ROOT-pinned copy of
  `fixtures/sweep-skeletons.sh`) works cleanly against the live tree; a future task should re-run
  it rather than cite this report's count verbatim once more time has passed.

## Context Extension Recommendations

None. The existing `report-format.md`/`summary-format.md` "Required Section Headings (verbatim)"
sections and the `fixtures/sweep-skeletons.sh` re-run procedure already fully cover what this
task needs; no new context file is warranted.

## Appendix

Search/verification commands used (paths relative to repo root
`/home/benjamin/.config/nvim`):

```bash
# Locate the cited sweep baseline (resolves the dispatch's "UNRESOLVED PRIOR-ART PATH" note)
find specs -iname "sweep-baseline*"

# Re-run the archived sweep fixture against the live tree (REPO_ROOT patched to an absolute
# path, since the script's own relative "../../.." assumed the pre-archive directory depth)
bash /tmp/sweep-rerun/fixtures/sweep-skeletons.sh > /tmp/sweep-rerun/fresh-baseline.txt
diff <(sed -E 's/^[0-9]+\s+//' specs/archive/495_.../fixtures/sweep-baseline.txt) \
     /tmp/sweep-rerun/fresh-baseline.txt

# Per-extension skeleton-less breakdown (corrects the dispatch's "seven agents" claim)
grep "SKELETON-LESS" /tmp/sweep-rerun/fresh-baseline.txt \
  | sed -E 's#.*extensions/([a-z0-9_]+)/agents/.*#\1#' | sort | uniq -c | sort -rn

# Confirm no "declared domain shape" validator mechanism exists
grep -rn "domain.shape\|domain-shape\|domain customis" agent-system/extensions/
```

Files read in full or by targeted heading grep during this pass:
`agent-system/extensions/core/scripts/validate-artifact.sh`,
`agent-system/extensions/core/context/formats/report-format.md`,
`agent-system/extensions/core/context/formats/summary-format.md`,
`agent-system/extensions/nix/agents/nix-implementation-agent.md`,
`agent-system/extensions/nix/agents/nix-research-agent.md`,
`agent-system/extensions/nvim/agents/neovim-implementation-agent.md`,
`agent-system/extensions/web/agents/web-implementation-agent.md`,
`agent-system/extensions/web/agents/web-research-agent.md`,
`agent-system/extensions/formal/agents/formal-research-agent.md`,
`agent-system/extensions/lean/agents/lean-implementation-agent.md`,
`agent-system/extensions/core/agents/general-implementation-agent.md`,
`agent-system/extensions/founder/agents/analyze-agent.md`,
`agent-system/extensions/present/agents/budget-agent.md`,
`agent-system/extensions/epidemiology/agents/epi-research-agent.md`,
`agent-system/extensions/epidemiology/agents/epi-implement-agent.md`,
`specs/archive/495_formal_research_agents_report_section_conformance/fixtures/sweep-baseline.txt`,
`specs/archive/495_formal_research_agents_report_section_conformance/fixtures/sweep-skeletons.sh`,
`specs/archive/495_formal_research_agents_report_section_conformance/issues.jsonl`.
