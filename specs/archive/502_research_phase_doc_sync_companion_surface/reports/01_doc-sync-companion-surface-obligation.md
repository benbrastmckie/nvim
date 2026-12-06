# Research Report: Require research reports to enumerate generated doc-sync surfaces

**Task**: 502 - Require research reports to enumerate generated doc-sync surfaces
**Started**: 2026-12-05T17:00:00Z
**Completed**: 2026-12-05T17:45:00Z
**Effort**: medium
**Dependencies**: None declared. Scope-adjacent open records (not owned here, not blocking):
backlog item owning the harvester's own augmentation SET and Scope-Hypothesis contingency
sourcing; the LEAN extension's plan-authoring-gate-collision prose record.
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` (full header + the
  generated-surface post-processing stage, lines ~61-140 and ~363-420)
- Codebase: `agent-system/extensions/core/context/standards/repo-level-declarations.md`
  (`coupled_generated_surfaces` entry schema section)
- Codebase: `agent-system/extensions/core/context/formats/plan-format.md` (Coupled-generated-
  surface declaration obligation; Enforcement level section)
- Codebase: `agent-system/extensions/core/scripts/validate-artifact.sh` (inline
  `coupled_generated_surfaces` reader/matcher)
- Codebase: `agent-system/extensions/core/context/processes/research-workflow.md` (full file)
- Codebase: `agent-system/extensions/core/agents/general-research-agent.md` (full file)
- Codebase: `agent-system/extensions/core/context/formats/report-format.md` (Structure, Required
  Section Headings, Carried-Figure Discipline, metadata schema)
- Codebase: `.claude-extensions.json` (this repository's own declarations — queried directly)
- Task record: this task's own `## Description` (migrated, carries two cited issue-log entries
  from a different repository, `{871, iss_1793913951546_jLdhm5}` and
  `{871, iss_1793927811619_YMJoHw}`, not independently re-verifiable from this repository since
  the cited `issues.jsonl` lives in `~/Projects/BimodalLogic/specs/`)
**Artifacts**:
- `specs/502_research_phase_doc_sync_companion_surface/reports/01_doc-sync-companion-surface-obligation.md` (this report)
**Standards**: report-format.md, subagent-return.md, task-creation-standard.md
**Landing Target**: a document/manual-section change (admissible kind 3) to the two files this
task's declared `file_scope` already names —
`agent-system/extensions/core/context/processes/research-workflow.md` and
`agent-system/extensions/core/agents/general-research-agent.md` — both source-store paths
confirmed to exist and, as of this research pass, byte-identical to their deployed `.claude/`
mirrors despite this repository's extension-wide core staleness warning (see Findings).

## Executive Summary

- The gap is real and the two candidate mechanisms named in the task description are not
  interchangeable: `plan-file-scope-harvest.sh`'s generated-surface stage cannot be invoked at
  research time at all (it parses a plan file's `Files to modify` blocks, which do not exist
  before the plan phase), and even where it is invocable it is hard-coded to one consumer
  repository's own Lean/typst generator toolchain, not a repo-agnostic probe.
- The repository-agnostic mechanism that already exists for this exact question —
  "which generated artifact goes stale when this source path is edited" — is
  `coupled_generated_surfaces` (`.claude-extensions.json`, documented in
  `repo-level-declarations.md`), currently consumed only by `validate-artifact.sh` at
  plan-acceptance time. Extending its readership to the research phase reuses an existing,
  fail-open, advisory-only schema rather than inventing a new one.
- Recommended approach is BOTH, asymmetrically weighted: a mandatory PROSE obligation (always
  applies, catches what no declaration schema can — e.g. a hand-authored region inside an
  otherwise-regenerated file) plus an OPTIONAL mechanized consult of `coupled_generated_surfaces`
  when a repository has declared it (a head start, never a substitute for the prose judgment
  call, and inert — zero effect — everywhere nothing is declared, including this repository
  today).
- The `coupled_generated_surfaces` schema cannot by itself capture the render_block
  Description-column-preservation fact (a hand-authored *region inside* a generated file,
  survives regeneration) — that class of fact has no field in the schema and must stay prose.
  Per this task's own scope boundary, a durable home for that specific Lean/typst fact belongs
  in the LEAN extension's plan-authoring-gate-collision record, proposed here, not implemented.
- Both target files (`research-workflow.md`, `general-research-agent.md`) currently contain zero
  mentions of "generated", "companion surface", or "scope inventory" in any report-shaped
  section — confirmed by direct grep — so this is a genuine, unaddressed gap, not a
  documentation drift from an existing but stale instruction.

## Context & Scope

This is a meta task whose deliverable is a contract decision for the research phase, not a code
change: should the research-phase contract (`research-workflow.md` and
`general-research-agent.md`, both source-store files under
`agent-system/extensions/core/`) require a report's scope inventory to name the generated/
derived companion surface a source-file edit forces, and if so, how is that obligation
discharged (prose, a mechanized probe, or both)?

Two measured defects motivate the gap, both drawn from a different repository's issue log
(cited `{task 871, entry_id}` pairs, not independently re-verifiable here — see Sources/Inputs):
a research report that omitted a generated doc-sync surface entirely, later retrofitted at plan
time by running the harvester against a draft plan; and a Scope Hypothesis that predicted zero
README mentions of a renamed construct, contradicted by a grep hit inside a hand-authored region
of an otherwise-generated inventory block. Both are read as evidence for the underlying claim
(generated companion surfaces are a real, recurring blind spot for the research phase), not
re-verified as fresh measurements in this repository.

**Explicitly out of scope** (per the task's own SCOPE BOUNDARIES, binding):
- Changing `plan-file-scope-harvest.sh`'s augmentation set or trigger logic.
- Repairing `check-module-invariants.sh`, `typst-sync-check.sh`, or any inventory-block
  Description-column behavior — all correct as designed, to be documented, not changed. (None of
  these three scripts exist in this repository; they are the other repository's generator
  toolchain, referenced only as the worked example that motivated this task.)
- The LEAN extension's own plan-authoring-gate-collision prose record or file.
- This repository's own generators, if any — this repository currently declares neither
  `coupled_generated_surfaces` nor `derived_artifact_probes` in its `.claude-extensions.json`
  (both queried directly, both return the declared-absent "ABSENT" sentinel this report's own
  query used, confirming a `[]`/zero-effect fail-open state, not a missing feature).

## Findings

### The harvester's generated-surface stage is not invocable, and not repo-agnostic, at research time

`plan-file-scope-harvest.sh`'s usage line is `plan-file-scope-harvest.sh <plan-file-path>` — it
parses a plan file's per-phase `**Files to modify**:` blocks (grammar documented in its own
header, lines ~28-51). At research time, no plan file exists yet; there is nothing of that shape
to pass it. This alone rules out "invoke the harvester directly at research time" as a literal
mechanism, independent of the second problem below.

The script's own "Generated-surface appending" header subsection (lines ~73-128) documents a
post-processing stage, triggered when the harvested path array contains at least one `*.lean`
path, gated by two guards: Guard 1 (capability) requires both
`scripts/check-module-invariants.sh` and `scripts/typst-sync-check.sh` to exist as regular files
under the resolved repo root, or "the entire addition is skipped" (line ~99-101); Guard 2 (root
resolution) is fail-soft. The stage then appends a fixed set of paths the header names
explicitly: `typst/generated/status.typ` (unconditionally, once triggered and both guards pass),
every markdown README whose `<!-- BEGIN GENERATED: inventory -->` block covers a directory on
the edited `.lean` path's ancestor chain, and — narrowly, glob-gated —
`typst/generated/automation-module-map.typ` and `typst/generated/machine-appendix.{jsonl,typ}`.

This confirms the task description's own characterization of the CAPABILITY GUARD as "already
mechanized and already repo-agnostic" (it is: the guard is a plain file-existence check under a
fail-soft-resolved root, inert in any repository lacking those two named scripts, including this
one). It does **not** extend to the surfaces themselves: `status.typ`, the README-inventory scan
pattern, `automation-module-map.typ`, and `machine-appendix.{jsonl,typ}` are literal, hard-coded
path strings tied to one consumer repository's own Lean/typst generator toolchain, not read from
any repo-level declaration. A sibling repository with a different `.lean`-adjacent generator (or
a repository whose generated-surface trigger is not `.lean` at all, such as this one, which has
none) gets nothing from this stage regardless of whether it is "invoked" — there is no
generic hook inside it to extend.

### The generic, already-existing mechanism is `coupled_generated_surfaces`

`repo-level-declarations.md`'s "The `coupled_generated_surfaces` Entry Schema" section documents
exactly the question this task asks the research phase to answer per source-file class:
`trigger_glob` (bash-glob-matched source paths) -> `generated_paths` (artifacts that go stale) +
`commit_blocking` + a free-text `note`. It is read, today, by exactly one consumer —
`validate-artifact.sh`'s inline per-phase "Files to modify" loop — at PLAN-ACCEPTANCE time, as an
ADVISORY (never commit-blocking itself) check: "did the plan author declare this derived
artifact?" The schema is fail-open on every absence case (no `.claude-extensions.json`, no
`jq`, absent key, empty array, malformed entry — each yields `[]`, zero effect, per
`repo-level-declarations.md`'s own fail-open table), and "No repository declares this key as of
this check's introduction" per `plan-format.md`'s Enforcement-level section — confirmed still
true for this repository by direct query (`jq -c '.coupled_generated_surfaces // "ABSENT"'
.claude-extensions.json` → `"ABSENT"`).

Because this schema answers the identical question ("what generated path goes stale when a
source path matching this glob is touched") the task asks the research phase to surface, and
because it already carries the fail-open-everywhere-undeclared guarantee a cross-repository
contract addition needs, it is the natural mechanized assist for a research-time consult — not
the harvester's hard-coded stage. Its one acknowledged limitation (by its own documentation,
`repo-level-declarations.md`'s "Why the two schemas are not unified" paragraph and the schema
table itself) is that `generated_paths` names whole files, never a sub-region or column within
one — so it cannot by itself capture the render_block fact below.

### The hand-authored-region fact has no schema home and must stay prose

The second measured defect (a hand-authored Description column surviving regeneration inside an
otherwise-generated README inventory block, discovered by reading
`check-module-invariants.sh`'s `render_block`) is a fact about a *sub-region* of a generated
file, not about the file's path. Neither `coupled_generated_surfaces` (names whole
`generated_paths` strings) nor the harvester's stage (appends whole paths) has a field or
behavior that could express "this file is generated, but this one column inside it survives
regeneration and is hand-authored." This class of fact is intrinsically something an agent
discovers by reading the generator's own source, not something a declared or harvested path list
can carry — it has to remain a prose instruction to the research agent ("investigate, don't just
enumerate paths") rather than a schema field to populate.

The task's own SCOPE BOUNDARIES direct that if this specific fact needs a durable home outside
the core research contract, it belongs in the LEAN extension's plan-authoring-gate-collision
prose record, not in a file this task's `file_scope` declares, and not implemented here — see
Recommendations.

### Both in-scope files currently contain zero relevant language, and are not stale relative to each other

Direct grep of `report-format.md`, `research-workflow.md`, and `general-research-agent.md` for
"generated", "companion surface", and "scope inventory" (case-insensitive) returns no hits in any
report-shaped section of any of the three files — the gap is genuinely unaddressed, not a
previously-written instruction that drifted out of sync.

This repository's deploy-freshness context flags the `core` extension as stale overall
(deployed `.claude/` lagging the source store). A direct `diff` between the deployed and
source-store copies of both files this task's `file_scope` names —
`.claude/agents/general-research-agent.md` vs.
`agent-system/extensions/core/agents/general-research-agent.md`, and the `research-workflow.md`
pair — found **zero** difference in either case (both diffs exit clean). The staleness warning
is real at the extension level but these two specific files happen not to be among the stale
members; a plan/implement phase should not assume this immunity extends to any other `core`
file without checking it directly, per the staleness note's own "per-extension, not whole-tree"
caveat.

One self-referential observation worth recording plainly: `general-research-agent.md` is this
dispatch's own operating contract. The agent executing this research dispatch is, right now,
bound by the pre-change version of the exact file this task proposes to amend.

## Decisions

- **Discharge mechanism: prose-first, mechanized-assist-second (both, asymmetrically weighted)**.
  The research-phase contract will require a prose-authored inventory of generated/derived
  companion surfaces for every anticipated source-file class, in all cases — this is the primary
  obligation and the only one that can catch a sub-region fact like the Description-column case.
  Where `.claude-extensions.json` declares a non-empty `coupled_generated_surfaces` array, the
  research agent additionally consults it (matching anticipated file classes against each
  entry's `trigger_glob`, the same bash-glob semantics `validate-artifact.sh` already uses) as a
  starting baseline for that inventory — advisory, never a substitute for the prose judgment
  call, and a no-op everywhere nothing is declared (every repository as of this research pass,
  including this one).
- **Rejected: invoking `plan-file-scope-harvest.sh`'s generated-surface stage directly at
  research time.** Two independent, sufficient reasons, both established directly against the
  script's own text (see Findings): (1) it requires a plan-file argument that does not exist
  before the plan phase — there is no artifact of the right shape to hand it; (2) the surfaces it
  knows how to name (`status.typ`, the README-inventory-block scan, `automation-module-map.typ`,
  `machine-appendix.{jsonl,typ}`) are hard-coded to one consumer repository's Lean/typst
  toolchain and `.lean` trigger, not derived from any generic declaration — so even setting aside
  reason (1), reusing it at research time would be repo-agnostic only in its capability guard
  (fail-soft-off everywhere the two named scripts are absent), never in its actual output.
- **Placement**: the new obligation is structural guidance inside the existing `## Findings`
  heading (e.g., a named `### Generated/Derived Companion Surfaces` subsection when the inventory
  is non-empty, or an explicit "none identified" note when the researcher's investigation finds
  no coupling) rather than a new top-level required heading. `report-format.md`'s five required
  headings are outside this task's declared `file_scope` and outside its SCOPE BOUNDARIES; a
  nested heading under `## Findings` already satisfies `validate-artifact.sh`'s any-depth
  heading-prefix match without touching that file.
- **No new mechanical gate.** This task adds a documentation/judgment obligation to an agent's
  own working contract, not a new `validate-artifact.sh` check or any other automated,
  corpus-wide pass/fail rule. Promoting the mechanized-assist half (the `coupled_generated_surfaces`
  consult) into an enforced research-phase check is explicitly left for a future record to
  propose, once at least one repository has populated the declaration and there is a real corpus
  of research reports to measure against — mirroring the exact promotion criterion
  `plan-format.md`'s own Enforcement-level section already states for the plan-phase consumer of
  the same schema.
- **The render_block Description-column fact is not written into the core contract.** It is a
  single, Lean/typst-specific worked example; generalizing it into universal contract prose would
  misrepresent a narrow fact as a general rule. It is recommended, not performed, as an addition
  to the LEAN extension's own plan-authoring-gate-collision record (see Recommendations) — that
  record is outside this task's `file_scope` and SCOPE BOUNDARIES explicitly exclude it.

## Recommendations

1. **Amend `context/processes/research-workflow.md`** (source store): under "Step 2: Conduct
   Research" -> "For General Research" -> "Synthesize findings", add a bullet instructing the
   agent to identify generated/derived companion surfaces forced by the task's anticipated edits,
   naming each surface's owning generator and any known hand-authored sub-region; under "Step 3:
   Create Research Report" -> "Write report sections" -> **Findings**, note that this inventory
   belongs there; and add one line to "Report Quality Standards" (e.g. "Generated/derived
   companion-surface coverage documented, or explicitly recorded as none identified").
2. **Amend `agents/general-research-agent.md`** (source store): add a research question to
   Stage 2's "Identify Research Questions" list (e.g. "What generated/derived companion surfaces
   will the anticipated edits force regeneration of, and who owns each?"); add a step to Stage 3
   "Step 2: Context File Review" instructing the agent to read `.claude-extensions.json`'s
   `coupled_generated_surfaces` array (fail-open per `repo-level-declarations.md`) and match
   anticipated file classes against declared `trigger_glob` entries as a starting baseline; and
   add a line to the Stage 6 report skeleton's `## Findings` guidance naming the expected
   subsection.
3. **Do not touch** `plan-file-scope-harvest.sh`, `repo-level-declarations.md`'s schema itself, or
   `validate-artifact.sh` — all three are correct and out of this task's scope; the plan phase
   amendment is strictly "read what already exists," never "change what the harvester or the
   schema do."
4. **Propose, do not implement**, carrying the render_block Description-column-preservation fact
   into the LEAN extension's plan-authoring-gate-collision prose record (the task's own SCOPE
   BOUNDARIES name it as the candidate owner) as a worked example of a hand-authored-region
   caveat a research/plan agent should watch for when a generated surface has mixed-provenance
   content — a decision for that record's own owner, not asserted here.
5. **Leave `report-format.md` untouched.** The recommended placement (a nested subsection under
   the existing `## Findings` heading) requires no change to the five required verbatim headings
   or to `validate-artifact.sh`'s heading check. If a future record later wants a dedicated named
   required heading for this inventory, that is a separate decision with its own corpus-impact
   analysis, not bundled into this one.

## Risks & Mitigations

- **Risk**: a research agent cannot discover every repository-specific generator from prose
  instruction alone when no `coupled_generated_surfaces` declaration exists and no analogous
  convention is otherwise documented. **Mitigation**: the obligation is best-effort and explicit
  — "none identified" is an acceptable, required-to-state answer; this mirrors the fail-open
  posture every other consumer of repo-level declarations already accepts, and does not block
  report completion on omniscience the contract cannot demand.
- **Risk**: conflating the mechanized-assist consult with a new blocking gate, drifting this
  change from "advisory contract addition" into "new validator rule" without the corpus-impact
  measurement that kind of change needs. **Mitigation**: explicitly decided against in this
  report (see Decisions); the plan/implement phases should not add any `validate-artifact.sh`
  logic as part of this task.
- **Risk**: scope creep into the harvester's augmentation set, the LEAN extension's own record, or
  this repository's generators (none of which exist here). **Mitigation**: SCOPE BOUNDARIES
  restated verbatim in Context & Scope above; Decisions section names the three files/records
  explicitly NOT touched.
- **Risk**: self-referential staleness — amending `general-research-agent.md` changes the
  contract a future dispatch of this same agent type operates under, including a dispatch that
  might itself need to apply the new obligation to its own research. **Mitigation**: none
  needed beyond normal deploy-then-redeploy discipline; this is an ordinary property of any
  contract-file change to an agent's own instructions, not a hazard specific to this task.

## Context Extension Recommendations

- **Topic**: generated/derived companion-surface awareness at research time.
- **Gap**: prior to this task, no context file (and no agent contract) names the question "what
  generated surface does this anticipated edit force stale" as something the research phase
  should ask; `coupled_generated_surfaces` existed as a plan-acceptance-time check only.
- **Recommendation**: covered by this task's own Recommendations above (amend
  `research-workflow.md` and `general-research-agent.md`); no additional, separate context file
  is proposed — the existing `repo-level-declarations.md` and `plan-format.md` sections already
  carry the schema and plan-side obligation this task's amendment cross-references rather than
  duplicates.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh <task_dir> 10 502` → `FRESH`
- `jq -c '.active_projects[] | select(.project_number==502)' specs/state.json`
- `jq -r '.extensions.core.source_dir' .claude-extensions.json`
- `grep -n -i "generated-surface\|generated surface\|\.lean\|typst\|module-invariants\|status\.typ" agent-system/extensions/core/scripts/plan-file-scope-harvest.sh`
- `grep -n "coupled_generated_surfaces\|^##\|^###" agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `grep -n "Coupled-generated-surface\|coupled_generated_surfaces\|generated.surface" agent-system/extensions/core/context/formats/plan-format.md`
- `grep -n "coupled_generated_surfaces" agent-system/extensions/core/scripts/validate-artifact.sh`
- `jq -c '.coupled_generated_surfaces // "ABSENT"' .claude-extensions.json` → `"ABSENT"`
- `jq -c '.derived_artifact_probes // "ABSENT"' .claude-extensions.json` → `"ABSENT"`
- `diff .claude/agents/general-research-agent.md agent-system/extensions/core/agents/general-research-agent.md` → clean (exit 0)
- `diff .claude/context/processes/research-workflow.md agent-system/extensions/core/context/processes/research-workflow.md` → clean (exit 0)
- `find /home/benjamin/.config/nvim -name 'check-module-invariants.sh' -o -name 'typst-sync-check.sh'` → no results in this repository (confirms these are the OTHER repository's generators, absent here)

### References

- `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` (header, "Generated-surface
  appending" subsection and the gated post-processing stage)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (`coupled_generated_surfaces`
  Entry Schema section, fail-open table, "Why the two schemas are not unified")
- `agent-system/extensions/core/context/formats/plan-format.md` ("Coupled-generated-surface
  declaration obligation", "Enforcement level (Coupled generated surfaces)")
- `agent-system/extensions/core/scripts/validate-artifact.sh` (inline `coupled_generated_surfaces`
  reader/matcher)
- `agent-system/extensions/core/context/processes/research-workflow.md`,
  `agent-system/extensions/core/agents/general-research-agent.md` (the two in-scope files, read
  in full)
