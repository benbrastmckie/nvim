# Implementation Plan: Durable Lean Authorship Attribution Rule

- **Task**: 734 - Durable lean authorship attribution rule
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/734_durable_lean_authorship_attribution_rule/reports/01_lean_authorship_attribution_rule.md
- **Artifacts**: plans/01_authorship-attribution-rule.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Add a third `**/*.lean`-scoped rule to the lean extension's source store
(`agent-system/extensions/lean/rules/authorship-attribution.md`) stating the copyright-header
authorship convention — when a material `.lean` edit earns an `Authors:` entry, how the line is
extended, and that the `Copyright (c)` line is never rewritten — and register it in
`agent-system/extensions/lean/manifest.json`'s `provides.rules` array so the manifest-driven
descriptor copier actually deploys it into every consuming repository. The rule names no
contributor, no repository, and no copyright holder; illustrative headers use `<Original Author>`
and `<Contributor>` placeholders only. Done when the rule file exists with `paths: "**/*.lean"`
frontmatter, `provides.rules` lists it alongside `lean4.md` and `plan-compliance.md`, a name-leak
grep over the rule text returns nothing, and a headless deploy into a throwaway scratch
repository lands the file byte-for-byte at `.claude/rules/authorship-attribution.md`.

### Research Integration

The research report establishes four load-bearing facts this plan builds on directly:

1. **No deploy-pipeline change is needed.** `provides.rules` containing the new filename is the
   entire mechanism by which `loader.lua`'s `M.copy_category` (category `rules`) deploys it;
   `check-extension-docs.sh`'s own Rule H comment documents this, and the real
   `core/rules/pr-prohibition.md` incident (undeployed because it was absent from
   `provides.rules`) is the precedent for why the manifest line is load-bearing rather than
   bookkeeping.
2. **Rules are not indexed.** `agent-system/extensions/lean/index-entries.json` lists only
   `context/**` paths, so no index entry and no `line_count` reconciliation is owed for the new
   rule file. Re-confirmed live at plan authoring time.
3. **The header's structure is already documented** in
   `agent-system/extensions/lean/context/project/lean4/templates/new-file-template.md`. The rule
   cross-references that path for the full header block rather than re-deriving it, keeping one
   canonical definition.
4. **Rules H and I of `check-extension-docs.sh` already enforce the registration half
   mechanically** — Rule H fails on a rule file present on disk but absent from
   `provides.rules`; the companion `check_manifest_entries` loop fails the reverse direction.
   Rule I (deployed-vs-source content drift) is skipped when the deployed copy is absent (verified
   live at authoring time: `check_deployed_rule_drift` emits `info "rule not deployed, skipping
   drift check"` and `continue`s), so this task's source-store-only change does not turn Rule I
   red.

The report's drafted rule text is adopted as the implementation's starting content. It already
satisfies the HARD CONSTRAINT (placeholders only) and already states the threshold inline, so no
further drafting research is needed.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch's `## Premise Re-Validation` section flagged one line — the HARD CONSTRAINT
("names no contributor, no repository, and no specific copyright holder... A working-copy-local
precedent exists that names two specific people"). Checked against the research report and
against live state at plan-authoring time:

- **The constraint itself stands unchanged** and is carried into this plan as a hard acceptance
  criterion (Phase 3's name-leak grep).
- **The "working-copy-local precedent naming two specific people" is NOT in this repository.**
  Re-verified live: no file under `agent-system/*/rules/` has an authorship- or
  attribution-shaped name, and no rule file anywhere in the tree contains the string `Authors:`.
  This matches the research report's finding. The practical consequence: there is no local file
  an implementer could accidentally copy names from, so the only live leak vector is an agent
  reproducing such a precedent from session memory. Mitigation is the placeholder-only drafted
  text plus Phase 3's mechanical grep, not a "do not copy that file" instruction, because the
  file is not here to copy.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context and no `roadmap_flag` is set, so
`specs/ROADMAP.md` was not consulted and no roadmap review/regeneration phases are added.

## Goals & Non-Goals

**Goals**:
- A `**/*.lean`-scoped rule file in the lean extension's source store that puts the
  authorship-attribution convention into an implementation agent's context mid-dispatch, in every
  repository the lean extension deploys into.
- The qualifying/non-qualifying threshold stated inline in the rule body, not delegated to a
  pointer, so the rule cannot produce over-attribution on a rename sweep.
- Manifest registration in `provides.rules` so the rule actually reaches consuming repositories.
- Mechanical confirmation that the rule text names no human, repository, or copyright holder.
- Mechanical confirmation that a deploy lands the file under `.claude/rules/`.

**Non-Goals**:
- No gate script, no waiver-baseline mechanism, no per-repository contributor list — per the
  dispatch's SCOPE BOUNDARY, those are per-repository concerns and one consuming repository
  already implements them.
- No hand-authored edit to any deployed `.claude/**` tree (the deploy in Phase 3 targets a
  throwaway scratch repository, never this repository's own tree).
- No change to how a NEW `.lean` file's header is first written — the rule governs only how an
  existing file's `Authors:` line is maintained; `new-file-template.md` keeps that job.
- No new context file; the one piece of supporting context (`new-file-template.md`) already
  exists.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementer reproduces the two-named-people precedent from session memory, leaking real names into every consuming repo | H | M | Phase 1 adopts the placeholder-only drafted text verbatim; Phase 3's grep is a mechanical, independent name-leak check that must return nothing |
| Rule file and manifest line land in separate commits, leaving `check-extension-docs.sh` Rule H red in between | M | M | Phase 1 is declared `Commit Mode: atomic-batch` — both files are one objective, intermediate per-file states are expected red and are not committed |
| Scope creep into a gate/waiver mechanism | M | L | Named as an explicit Non-Goal above; no phase touches a script |
| Sibling task 702 is editing `agent-system/extensions/core/**` on this same working tree during this cycle | M | M | Zero path overlap with this task's three lean-extension files; re-read each file immediately before editing, stage only this task's explicit file list, never a directory or glob add, never the reverting form of `git-snapshot.sh`; a failure in a core-extension file is possibly a sibling's in-flight edit, not this task's regression |
| The scratch-repo deploy does not activate the lean extension in a fresh target, so the acceptance check cannot observe the file | M | M | Phase 3 carries a Scope Hypothesis with a stated fallback: if the fresh target activates no lean extension, assert the parity differently (manifest-declared entry present in the deployed `.claude/rules/` set after explicitly loading the lean extension into the scratch target) and record the deviation rather than declaring the criterion met or silently dropping it |
| `EXTENSION.md`'s edit leaves the generated `.claude/CLAUDE.md` stale until the next regeneration | L | H | Accepted and stated (see Decisions): no commit-blocking check exists for this pair in this repository, and the deployed tree is regenerated from source by ordinary means |

## Decisions

- **`EXTENSION.md`'s Rules line is corrected, as a deliberate and minimal scope exception.** The
  line currently reads "Rules (**both** apply to `**/*.lean`): `lean4.md` ...;
  `plan-compliance.md` ...". Once a third rule exists, the word "both" is factually false in a
  deliverable file, which is a stale-claim defect rather than a discoverability preference. The
  dispatch's SCOPE BOUNDARY enumerates what must not be ADDED (a gate script, a waiver-baseline
  mechanism, a contributor list, a deployed-tree edit) and none of those is this; the research
  report explicitly deferred the call to the plan phase. It is isolated in its own phase (Phase
  2) so it can be dropped or reverted independently of the atomic Phase 1 batch if the operator
  judges the exception unwanted.
- **The coupled generated surface for Phase 2 is named but not declarable.** `EXTENSION.md` is
  this extension's `merge_targets.claudemd` source, so editing it moves content the generated
  `.claude/CLAUDE.md` derives. That generated path cannot be declared in `Files to modify` —
  `.claude/**` is a gitignored, disposable deploy artifact and a deployed-tree entry is refused
  at harvest time and flagged at plan-acceptance time. The `` `__WHOLE_TREE__` `` sentinel does
  not apply either, because Phase 2's steps invoke no regeneration. Verified at authoring time
  that the drift is not commit-blocking in this repository: `.claude-extensions.json` declares no
  `coupled_generated_surfaces` key, `check-extension-docs.sh` has no deployed-`CLAUDE.md`-vs-merge-source
  drift check (only Rule V's byte-size budget, which applies to shape-(a) merge sources, not to
  an `EXTENSION.md`-shaped one), and no `pre-commit` hook is installed. The surface therefore
  reconciles on the next ordinary regeneration, and this plan says so rather than omitting the
  obligation silently.
- **The rule follows `plan-compliance.md`'s fuller shape** (frontmatter, then a `## Path Pattern`
  body section, then `## Core Principle`) rather than `lean4.md`'s terser reference-sheet shape,
  because it is a procedural behavior rule, not a tool cheat-sheet.
- **Header structure is cross-referenced, not duplicated**, pointing at
  `context/project/lean4/templates/new-file-template.md` so the two documents cannot drift on
  what a Lean copyright header looks like.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Author and Register the Rule [COMPLETED]

**Goal**: The rule file exists in the lean extension's source store with `**/*.lean` frontmatter,
states the threshold and the header-mutation procedure inline using placeholders only, and is
declared in `provides.rules` — both halves landing together so `check-extension-docs.sh` Rule H
is never observed red at a commit boundary.

**Tasks**:
- [x] Re-read `agent-system/extensions/lean/rules/plan-compliance.md` to confirm the live
      frontmatter and `## Path Pattern` body-section convention before authoring (a sibling task
      is active on this tree this cycle). *(completed)*
- [x] Create `agent-system/extensions/lean/rules/authorship-attribution.md` with: `---` /
      `paths: "**/*.lean"` / `---` frontmatter; an H1 title; `## Path Pattern` ("Applies to:
      `**/*.lean`"); `## Core Principle` (the `Authors:` line records contribution, the
      `Copyright (c)` line records the original copyright and is never rewritten by a later
      contribution), with a cross-reference to
      `context/project/lean4/templates/new-file-template.md` for the full header block. *(completed)*
- [x] In the same file, write `## When an Edit Earns an Attribution` stating the threshold
      INLINE: a change EARNS an entry when it alters a declaration, a proof, or the substance of
      a docstring; it does NOT when it is an import-list edit, a mechanical rename or
      naming-convention propagation, a lint or whitespace repair, a typo fix, a generated-file
      regeneration, or a merge of someone else's pull request. Include the one-sentence reason
      (without the threshold, a rename sweep over-attributes every file it touches, which is as
      wrong as omission and harder to notice because it looks like diligence). *(completed)*
- [x] In the same file, write `## How to Update the Line`: leave the
      `Copyright (c) <Year> <Original Author>. All rights reserved.` line untouched; append the
      contributor to `Authors:` comma-separated with the original author first
      (`Authors: <Original Author>, <Contributor>`); make no change when the line already names
      the current contributor. *(completed)*
- [x] In the same file, write `## Example` with a before/after `lean`-fenced header block using
      `<Original Author>` and `<Contributor>` placeholders and a placeholder year only. *(completed)*
- [x] Self-check before the manifest edit: the file contains no real human name, no repository
      name, and no real copyright holder — every person-or-org slot is angle-bracketed.
      *(completed: grep for capitalized two-word tokens found only placeholder/heading text)*
- [x] Re-read `agent-system/extensions/lean/manifest.json`, then add
      `"authorship-attribution.md"` to `provides.rules` (currently
      `["lean4.md", "plan-compliance.md"]`), preserving the file's existing JSON formatting and
      editing only that array. *(completed)*
- [x] Confirm the JSON still parses (`jq . agent-system/extensions/lean/manifest.json
      >/dev/null`) and that `provides.rules` now has exactly three entries. *(completed: jq parse
      clean, three entries confirmed)*
- [x] Commit both files together as one objective (atomic batch), staging the two paths
      explicitly by name — never a directory or glob pathspec. *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: This phase asserts an enumerated two-file scope and that
`provides.rules` currently holds exactly the two entries `["lean4.md", "plan-compliance.md"]`
(carried from the research report at
`specs/734_durable_lean_authorship_attribution_rule/reports/01_lean_authorship_attribution_rule.md`
and re-derived live at plan-authoring time). Confirm at implementation time by re-reading the
manifest before editing: if the array already holds a third entry, or holds different entries, do
not overwrite — reconcile to a three-entry array containing `authorship-attribution.md` and
record the deviation.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
agent-system/extensions/lean/rules/authorship-attribution.md
agent-system/extensions/lean/manifest.json` is the covering narrowed check for this two-file,
no-executable-surface edit, run together with `bash
agent-system/extensions/core/scripts/check-extension-docs.sh`, whose Rules H/I and
`check_manifest_entries` loop are the specific checks that cover the file-plus-registration pair.

**Files to modify**:
- `agent-system/extensions/lean/rules/authorship-attribution.md` - new file: the rule, carrying
  the `**/*.lean` paths frontmatter, the inline threshold, the header-mutation procedure, and a
  placeholder-only example
- `agent-system/extensions/lean/manifest.json` - add the new rule's filename to the
  provides.rules array

**Verification**:
- `agent-system/extensions/lean/rules/authorship-attribution.md` exists and its first three
  lines are `---`, `paths: "**/*.lean"`, `---`.
- `jq -r '.provides.rules[]' agent-system/extensions/lean/manifest.json` prints exactly these
  three entries: lean4.md, plan-compliance.md, authorship-attribution.md (order within the array
  is not constrained; all three present is).
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` exits 0 with no FAIL line
  naming `rules/authorship-attribution.md` (exit status checked, not only output inspected).
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/lean/rules/authorship-attribution.md
  agent-system/extensions/lean/manifest.json` reports a green verdict.
- Diff read-through confirms every changed hunk is either the new markdown file or the single
  provides.rules array line.

---

### Phase 2: Correct the Extension's Rules Summary Line [COMPLETED]

**Goal**: `agent-system/extensions/lean/EXTENSION.md`'s Rules line stops asserting that two
rules exist and lists all three, so the merge source for the root `CLAUDE.md`'s
`## Lean 4 Extension` section is not stating something false.

**Tasks**:
- [x] Re-read `agent-system/extensions/lean/EXTENSION.md`'s Rules line immediately before
      editing. *(completed)*
- [x] Replace the "Rules (both apply to `**/*.lean`)" sentence with a three-item form that drops
      the count word and adds `authorship-attribution.md` with a short gloss (copyright-header
      `Authors:` maintenance), preserving the existing semicolon-separated shape, the existing
      `--hard` routing pointer that trails the sentence, and the file's ~100-character line
      width. *(completed: "Rules (all apply to `**/*.lean`)" with all three files listed)*
- [x] Confirm no other line in `EXTENSION.md` asserts a rule count. *(completed: grep for "Rules
      (" and "both apply" returns only the one corrected line)*
- [x] Commit this single file by explicit path. *(completed)*

**Timing**: 15 minutes

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
agent-system/extensions/lean/EXTENSION.md` is the covering narrowed check — the selector, run at
plan-authoring time over this phase's single `Files to modify` entry, returns exactly
`test-index-entries-schema.sh`, `test-manifest-scripts-sync.sh`, and `test-sapience-capture.sh`
with no sentinel — and the edit is one prose sentence with no compile or elaboration surface, so
the `prose` row's diff read-through covers the rest.

**Files to modify**:
- `agent-system/extensions/lean/EXTENSION.md` - correct the Rules summary line: drop "both",
  list all three rule files. Confirmed present at plan-authoring time with the "Rules (both
  apply to `**/*.lean`)" wording; if the line has since changed or been removed, do not
  reintroduce it — adjust whatever live wording asserts the rule inventory, or skip the phase
  and record the deviation if no such wording remains.

**Verification**:
- `grep -n "both apply" agent-system/extensions/lean/EXTENSION.md` returns nothing.
- The Rules line names all three of `lean4.md`, `plan-compliance.md`,
  `authorship-attribution.md`.
- Diff read-through confirms exactly one prose region changed and the trailing `--hard` routing
  pointer survives.

---

### Phase 3: Acceptance — Name-Leak Grep and Scratch-Repo Deploy [COMPLETED]

**Goal**: Every acceptance criterion in the task description is mechanically confirmed: the rule
text names no human or repository, the registration is consistent, and a real deploy lands the
file under `.claude/rules/` in a throwaway target.

**Tasks**:
- [x] Name-leak check: grep the rule file for capitalized multi-word tokens outside the fenced
      code blocks and confirm every person-or-org slot is angle-bracketed
      (`<Original Author>` / `<Contributor>`); confirm no repository name and no real copyright
      holder appears anywhere in the file, including inside the fences. *(completed: only
      headings and angle-bracketed placeholders matched; no name/repo heuristic hit)*
- [x] Create a throwaway scratch target: `mktemp -d`, `git init` inside it. Never this
      repository's own `.claude/` tree. *(completed)*
- [x] Run the real headless deploy against that scratch target with the source store threaded
      explicitly: `bash .claude/scripts/deploy-headless.sh --minimal-init
      /home/benjamin/.config/nvim <scratch-target>`. Do not pass `--wipe`. *(completed: landed,
      verify-deploy reported one unrelated FAIL -- runtime-file tracking policy, a pre-existing
      specs/.gitignore-managed-block gap in a brand-new scratch target, not caused by this
      task's files)*
- [x] Assert `<scratch-target>/.claude/rules/authorship-attribution.md` exists and
      `cmp -s` matches `agent-system/extensions/lean/rules/authorship-attribution.md`
      byte-for-byte. *(deviation: altered -- see Scope Hypothesis fallback below)*
- [x] If the scratch target activates no lean extension (so the file legitimately never deploys
      there), apply the Scope Hypothesis fallback below rather than declaring the criterion met.
      *(deviation: altered -- the default/--minimal-init deploy activated only 'core'; applied
      the fallback by explicitly loading the lean extension via the same manager.load Lua call
      deploy-headless.sh uses to bootstrap 'core', then re-asserted byte-for-byte parity, which
      succeeded)*
- [x] Remove the scratch target. *(completed)*
- [x] Run the scoped touched-path check over this task's own three paths and record its verdict.
      *(completed: 40/41 passed, the one failure is test-gate-cache-equivalence.sh timing out at
      its 600s per-suite bound -- run-all.sh's own accounting marks it "1 expected, 0 NEW",
      confirming it is a pre-existing known failure unrelated to this task's edits, independently
      reproduced twice standalone in Phase 1. The companion OWED-fallback battery, 98 suites
      covering the new rule file directly, passed 98/98)*
- [x] Record any issue or win for this phase via `issue-record.sh` as it arises. *(completed: two
      issue entries and one win entry recorded)*

**Timing**: 30 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: This phase assumes a fresh `git init` scratch target receives the lean
extension's rules from a `--minimal-init`-threaded `deploy-headless.sh` run, which is an
assumption about the loader's fresh-target activation set, not an established fact — the existing
`test-deploy-propagation.sh` harness proves only the CORE manifest's declared entries land that
way (its `MANIFEST` variable resolves to `core/manifest.json`; its `check_flat_category "rules"`
iterates core's `provides.rules`, never lean's). Confirm by inspecting the deploy's own output
for the lean extension and by listing `<scratch-target>/.claude/rules/`. Fallback if the fresh
target activates no lean extension: load the lean extension into the scratch target explicitly
and re-assert, or, failing that, assert parity against this repository's own already-deployed
`.claude/rules/` set without regenerating it — and record the deviation and which form of the
criterion was actually discharged, rather than reporting the original criterion as met.

**Files to modify**:
- `__WHOLE_TREE__` - this phase's steps invoke the deploy script (whole-tree regeneration),
  declared with the reserved sentinel rather than any real wide path; the regeneration targets a
  throwaway scratch repository, never this repository's own deployed tree
- `agent-system/extensions/lean/rules/authorship-attribution.md` - no content change; read for
  the name-leak grep and the byte-for-byte deploy comparison

**Verification**:
- The name-leak grep over `agent-system/extensions/lean/rules/authorship-attribution.md` returns
  no human name, no repository name, and no real copyright holder; every such slot is
  angle-bracketed.
- `<scratch-target>/.claude/rules/authorship-attribution.md` exists after the deploy and `cmp -s`
  matches the source file (or the Scope Hypothesis fallback was applied and the deviation
  recorded).
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/lean/rules/authorship-attribution.md
  agent-system/extensions/lean/manifest.json agent-system/extensions/lean/EXTENSION.md` reports a
  green verdict — this scoped touched-path check is this phase's own in-dispatch obligation.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch
  gate stage), not run independently by this phase, per plan-format.md's `## Verification Tiers`
  batch-aware deferral. Under a standalone, non-orchestrated run with no orchestration close to
  defer to, this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [ ] `agent-system/extensions/lean/rules/authorship-attribution.md` exists with
      `paths: "**/*.lean"` frontmatter.
- [ ] `jq -r '.provides.rules[]' agent-system/extensions/lean/manifest.json` lists
      `authorship-attribution.md` alongside `lean4.md` and `plan-compliance.md`.
- [ ] `bash agent-system/extensions/core/scripts/check-extension-docs.sh` exits 0 (Rules H, I,
      and `check_manifest_entries` all clean for the lean extension's rules).
- [ ] The rule's threshold is stated inline in the rule body — both the qualifying case and all
      six non-qualifying cases — not delegated to a pointer.
- [ ] Name-leak grep over the rule text returns nothing: no contributor, no repository, no real
      copyright holder.
- [ ] A headless deploy into a throwaway scratch repository lands
      `.claude/rules/authorship-attribution.md` byte-for-byte identical to the source.
- [ ] No file under any `.claude/**` tree was hand-edited by this task.

## Artifacts & Outputs

- `agent-system/extensions/lean/rules/authorship-attribution.md` (new) — the rule.
- `agent-system/extensions/lean/manifest.json` (modified) — `provides.rules` gains one entry.
- `agent-system/extensions/lean/EXTENSION.md` (modified) — Rules summary line lists three rules.
- `specs/734_durable_lean_authorship_attribution_rule/summaries/01_*-summary.md` — implementation
  summary at completion.

## Rollback/Contingency

All three files are small and independently revertible, and each phase commits by explicit path,
so rollback is per-file: `git revert` the phase commit, or delete the new rule file and remove
its `provides.rules` entry together (never one without the other — a half-revert leaves
`check-extension-docs.sh` Rule H or `check_manifest_entries` red). Phase 2 is independently
revertible without touching Phase 1's pair.

If a genuine working-tree rollback is needed while uncommitted changes exist, take a durable
checkpoint first — see `context/contracts/recovery.md`'s rollback rung for the exact invocation
shape, including its out-of-scope override flag. An ordinary defensive checkpoint before risky
work uses the non-reverting `--no-revert` form instead; this task's edits are three small files
and need no precautionary snapshot.

Contingency if the scratch-repo deploy cannot be made to activate the lean extension: the
registration half is still independently confirmed by `check-extension-docs.sh` Rule H plus the
manifest's own three-entry state, and Phase 3's Scope Hypothesis names the substitute assertion.
Report which form of the deploy criterion was discharged rather than reporting the original.
