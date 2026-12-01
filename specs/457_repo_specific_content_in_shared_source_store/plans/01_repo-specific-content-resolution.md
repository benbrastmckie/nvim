# Implementation Plan: Task #457

- **Task**: 457 - Repo-specific content in shared source store
- **Status**: [IMPLEMENTING]
- **Effort**: 3.75 hours
- **Dependencies**: None (adjacent records 401/390/391 deliberately not blocking)
- **Research Inputs**: specs/457_repo_specific_content_in_shared_source_store/reports/01_repo-specific-content-triage.md
- **Artifacts**: plans/01_repo-specific-content-resolution.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: `192535508` (all plan-time measurements below were taken against this commit)

## Overview

Six files in the shared `agent-system/` source store carry content specific to one consuming Lean
project, and ship that content to every repository deploying the `formal` or `lean` extension.
This plan adopts the research pass's per-file route recommendations: two files are retired from
the shared store (Route A) because their value *is* one project's own named Lean witnesses, and
four are de-specialized in place (Route B) because their value is transferable guidance that
merely happens to be illustrated with one project's paths. Each route decision and its grounds
are recorded in the Route Decision Record below. A final phase confirms the whole-sweep
disposition against the live tree and redeploys.

### Research Integration

The research pass re-measured every figure in the task description and confirmed all four
dispatch-named files unchanged, then found **two files the description's inventory does not
name**: `lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md` (6 hits, a
CLAUDE.md-advertised lean context pointer coupled to one project's own repo-local gate scripts)
and `lean/rules/lean4.md` (1 hit, a "see also" citation in the universal lean rules file). Both
are the same defect class this record exists to resolve and are folded into scope rather than
deferred. The research pass also established that Route A inside this task's scope means *stop
shipping from the shared store* — never a write into the consuming repository's own tree.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch; no roadmap consultation performed.

## Premise Re-Validation (plan-time, against starting commit `192535508`)

The dispatch's Premise Re-Validation section flagged three lines; the research report's own
figures were also re-checked. Results, all re-measured directly rather than inherited:

| Claim | Source | Plan-time result |
|---|---|---|
| Edit target is the source store; `formal`/`lean` `source_dir` resolves under `agent-system/extensions/` | description | **Confirmed.** `.claude-extensions.json` gives `lean` -> `/home/benjamin/.config/nvim/agent-system/extensions/lean`. `formal` is **not loaded in this repository** (absent from `.extensions`), so its source store is edited by the same path convention and its content does not reach this repo's own deployed tree. |
| `frame-constraint-landscape.md` 37 hits | description + report | **Confirmed**, 37 hits / 241 lines. |
| `ztime-no-finite-carrier-fmp.md` 26 hits | description + report | **Confirmed**, 26 hits / 397 lines. |
| `sentence-translation-contract.md` 17 hits | description + report | **Confirmed**, 17 hits / 210 lines. |
| `ladder-counter-observables.md` 1 hit | description + report | **Confirmed**, 1 hit / 338 lines (line 10). |
| `plan-authoring-gate-collisions.md` 6 hits | report (new finding) | **Confirmed**, 6 hits / 272 lines (lines 19, 83, 122, 137, 224, 227). |
| `lean/rules/lean4.md` 1 hit | report (new finding) | **Confirmed**, 1 hit / 202 lines (line 182). |
| Sweep returns 30 tracked files (was 24 at filing) | report | **Confirmed**, 30 files. Full enumeration with counts recorded in the Disposition Inventory below. |
| Route A index rows present at `formal/index-entries.json` lines 927 / 1108 | report | **Confirmed** at both line numbers. |
| Route B index rows at `lean/index-entries.json` lines 179 / 940 / 964 | report | **Confirmed** at all three. |
| `agent-system/` working tree clean (the description's dirty-tree note is stale) | report | **Confirmed clean.** `git status --porcelain -- agent-system/` is empty. |
| Route A precedent: relocation means removal from the shared store only | report | **Adopted as a scope boundary, not re-derived.** No task in this plan reads or writes anything under `~/Projects/BimodalLogic`. |

**New finding at plan time, beyond the research report.** `agent-system/extensions/formal/context/project/logic/README.md`
lines 42-43 index both Route A files by name and one-line summary. The research report's Route A
mechanics subsection names only the file deletion and the `index-entries.json` row; it does not
name this README. A tracked-file grep for the two filenames returns exactly two non-`specs/`
carriers — this README and `formal/index-entries.json` — so the README is the one additional
bookkeeping surface Route A must update, and it is declared in Phase 1's `Files to modify`. The
README itself has **0** sweep-pattern hits, so this is a dangling-reference correction, not an
acceptance-criterion-3 matter. `formal/manifest.json` declares `provides.context` at *directory*
granularity (`project/logic`, not per-file), so no manifest change is owed.

## Route Decision Record

Acceptance criterion 1 requires a recorded route decision with the grounds that settled it, per
file. This section **is** that record; it is adopted from the research pass's recommendations,
which this plan has re-checked against each file's live content rather than accepting on sight.

The test that separates the two routes: does the file's value lie in **(a)** a specific result
about one project's own bespoke formalism, where the named Lean declarations *are* the content, so
de-specializing discards exactly what makes the file trustworthy — or **(b)** transferable
guidance illustrated with one project's concrete paths as the worked example, where the proper
nouns are replaceable without loss? Files carrying a single non-load-bearing citation are settled
on a separate, cost-based ground regardless of category.

| File | Route | Grounds that settled it |
|---|---|---|
| `formal/.../frame-constraint-landscape.md` | **A — retire from shared store** | Category (a). The subject is one project's own invented task-frame formalism; the file's promise is "which machine-checked witnesses pin each claim down", and 37 of 241 lines name specific fully-qualified Lean declarations in a tree no other consumer has. Its own line 5 announcement of the coupling is an **honest scope declaration, not a fixable framing** — there is no generic form of "which witness proves this specific claim about this specific formalism", so Route B would leave a file whose every remaining assertion is unverifiable by its reader. |
| `formal/.../ztime-no-finite-carrier-fmp.md` | **A — retire from shared store** | Category (a), same grounds. The file exists so one finding about Z-time semantics for one project's own L/L-plus logic is never re-derived; every section (machine-checked source, pumping argument, published counterpart, fidelity) is concrete grounding for that one result. Secondary, independent ground: the file also cites two task-numbered report paths of the consuming repository, a `no-task-references-in-deliverables.md` violation while it ships from the shared store; Route A removes that violation as a side effect rather than requiring a separate fix. |
| `lean/.../sentence-translation-contract.md` | **B — de-specialize in place** | Category (b). 9 of its 10 sections are framed as a contract between "a ModelChecker-style source language" and "a BimodalLogic-**style**" Lean development — a class description, reusable by any Lean project building an until/since-primitive translation layer. The coupling is structurally separable: 14 of the 17 hits sit in two late sections (the mechanical channel, and a closing file-location table), and the generic lessons above them (the elimination table, the lossy-channel direction, the covering-form derivation, the shift-closure caveat) survive intact. |
| `lean/.../plan-authoring-gate-collisions.md` | **B — de-specialize in place** | Category (b). The file's own stated purpose is a general checklist for a Lean plan author; its lessons (a generated surface can be commit-blocking while a sibling one is deferred; an equality-assertion gate fails on surplus as well as deficit; a repo-wide lint criterion must be a delta or touched-files scope; a sweep over retained-refutation paths must exclude them) are transferable Lean-tooling wisdom independent of which repo's scripts implement the check. The 6 hits are confined to the worked examples illustrating each lesson. |
| `lean/.../ladder-counter-observables.md` | **B — de-specialize, trivial** | Cost-based ground. The surrounding 338 lines are already parametrized abstractly over `Q`/`pend`; exactly one line (10) names a concrete module path. Retiring a large, otherwise-generic file over one incidental citation would discard transferable content for no gain. |
| `lean/rules/lean4.md` | **B — de-specialize, trivial** | Cost-based ground, same shape. The hit (line 182) is a "see also" pointer appended *after* the rule is already stated and justified in full; it is not load-bearing. This is the universal lean rules file applied to every `**/*.lean` in every consumer, so Route A is not even available for it. |

**Route A's scope boundary, stated explicitly because it constrains every task below.** Inside
this task space, Route A means: delete the file from the shared store, remove its
`index-entries.json` row, and remove its `README.md` index line. Whether the consuming repository
preserves the content locally under its own `context/repo/` is that repository's decision,
already covered by its own tracker per this record's provenance note. **No task in this plan reads
or writes any path under `~/Projects/BimodalLogic`.**

## Disposition Inventory (the whole sweep, measured at plan time against `192535508`)

Acceptance criterion 3 is stated over the whole sweep, and requires every remaining hit to be a
decision someone made. The live sweep
(`git ls-files agent-system/ | xargs grep -lE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'`)
returns **30** tracked files. Six are resolved by Phases 1-3; the remaining **24** are retained,
each with a disposition below. Phase 4 confirms the post-work sweep against exactly this list.

**RESOLVED by this plan (6):**

| Hits | Path (relative to `agent-system/extensions/`) | Action |
|---|---|---|
| 37 | `formal/context/project/logic/domain/frame-constraint-landscape.md` | deleted (Phase 1) |
| 26 | `formal/context/project/logic/domain/ztime-no-finite-carrier-fmp.md` | deleted (Phase 1) |
| 17 | `lean/context/project/lean4/domain/sentence-translation-contract.md` | de-specialized to 0 hits (Phase 2) |
| 6 | `lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md` | de-specialized to 0 hits (Phase 3) |
| 1 | `lean/context/project/lean4/domain/ladder-counter-observables.md` | de-specialized to 0 hits (Phase 3) |
| 1 | `lean/rules/lean4.md` | de-specialized to 0 hits (Phase 3) |

**RETAINED, with disposition (24):**

*Self-labelled fixtures — the repo-shaped name is the fixture's whole purpose:*

| Hits | Path | Disposition |
|---|---|---|
| 11 | `lean/scripts/tests/test-lean-src-roots.sh` | Retain. Builds a deliberately repo-shaped `lakefile.toml` fixture to exercise that shape. |
| 9 | `core/scripts/tests/test-verification-scope-lib.sh` | Retain. Stand-in `input_corpus` value in a `lean-build` project-gate fixture. |
| 2 | `core/scripts/tests/test-orchestrate-build-dispatch.sh` | Retain. Same fixture class. |

*Consumer registry — naming consumer repositories is the file's function:*

| Hits | Path | Disposition |
|---|---|---|
| 2 | `core/context/reference/known-consumer-repos.json` | Retain. |

*Consciously retained comments and illustrative examples — no behavioral coupling:*

| Hits | Path | Disposition |
|---|---|---|
| 49 | `core/scripts/tests/test-plan-file-scope-harvest.sh` | **Retain, decided.** Mirrors the harvest script's own comment examples inside `$FAKE_REPO_*` fixture construction. Its disposition follows the script's. |
| 8 | `literature/context/guides/literature-organization.md` | Retain. Example PDF/markdown filenames in a directory-layout illustration. |
| 7 | `core/scripts/plan-file-scope-harvest.sh` | **Retain, decided.** The description lists this as "cosmetic, decide separately whether it is worth touching at all". Decision: **not worth touching.** The names appear only in explanatory comments; the script does not branch on them. Editing them would force a rewrite of the 49-hit fixture set in its own test for zero functional gain, and the acceptance clause explicitly admits consciously retained comments. |
| 4 | `core/scripts/validate-state.sh` | Retain. Measurement provenance in comments. |
| 3 | `literature/context/project/literature/patterns/literature-rebuild-mode.md` | Retain. Illustrative example. |
| 3 | `core/scripts/tests/test-orchestrate-cycle-plan.sh` | Retain. Fixture value. |
| 2 | `literature/agents/literature-agent.md` | Retain. Same illustrative filename class as `literature-organization.md`. |
| 2 | `core/scripts/tests/test-orchestrate-batch-admit.sh` | Retain. Fixture value. |
| 2 | `core/scripts/lint/collapsed-blocks/literature-organization-complete-entry-literature-agent.txt` | Retain. A generated verbatim-fragment snapshot that byte-mirrors `literature-organization.md`'s retained example; inherits that classification and must not be hand-edited. |
| 2 | `core/context/patterns/mcp-server-ownership.md` | Retain. Illustrative example. |
| 2 | `core/context/patterns/batch-orchestration-guardrails.md` | Retain. Illustrative example. |
| 2 | `core/context/contracts/territory.md` | Retain. Illustrative `file_scope` example. |
| 1 | `typst/context/project/typst/standards/notation-conventions.md` | Retain. Illustrative repo-root-relative path. |
| 1 | `literature/scripts/literature-audit.sh` | Retain. Illustrative/provenance. |
| 1 | `core/scripts/check-extension-docs.sh` | Retain. Provenance comment. |
| 1 | `core/scripts/backfill-file-scope.sh` | Retain. Provenance comment. |
| 1 | `core/context/standards/repo-level-declarations.md` | Retain. Illustrative glob-matching example. |
| 1 | `core/context/patterns/external-process-wait.md` | Retain. Names a consumer repository as the provenance of a since-refuted hypothesis. |
| 1 | `core/context/guides/hard-mode-routing.md` | Retain. Illustrative example. |
| 1 | `core/context/contracts/anti-analysis.md` | Retain. Illustrative example. |

## Goals & Non-Goals

**Goals**:
- Retire the two Route A files from the shared store, with every bookkeeping surface that
  references them updated in the same phase.
- De-specialize the four Route B files to zero sweep hits while preserving the transferable
  guidance each carries.
- Leave the whole-sweep residue at exactly the 24 retained files above, each with a recorded
  disposition.
- Redeploy the source store and confirm the deploy lands with its touched-path verification green.

**Non-Goals**:
- Building a detection gate for repo-specific content entering the shared store — explicitly
  declined at filing, and this record must not grow one.
- Any read or write under `~/Projects/BimodalLogic`, including re-creating Route A content there.
- Touching the three adjacent open records (cross-repo gate blindness, mis-sited record
  migration, record siting / target-root resolution) or adding dependency edges to them.
- Editing `core/scripts/plan-file-scope-harvest.sh` or its test — retained by explicit decision
  above.
- Hand-editing anything under a deployed `.claude/**` tree.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Over-aggressive de-specialization strips the concrete grounding that makes a Route B file useful at all (the description's own stated Route B cost) | H | M | Replace proper nouns with generic roles while **keeping the shape of the worked example** — "a module-inventory regeneration script", "the source-language module", "your project's cycle-import linter". Never delete an illustrating structure; change only the names inside it. Each Route B phase's verification includes a read-through confirming every lesson still has an intact illustration. |
| Deleting a Route A file while leaving its `index-entries.json` row makes `generate-context-line-counts.sh` report a missing source file and `check-extension-docs.sh` (gate 3) fail | H | M | The row removal and the README line removal are declared in the **same phase** as the deletion, and that phase's verification runs the line-count check to exit 0. |
| A Route B content edit changes the file's line count, making its `index-entries.json` `line_count` stale and failing gate 3's index-truth check | M | H | Every Route B phase declares `lean/index-entries.json` in `Files to modify` and runs `generate-context-line-counts.sh --write` followed by `--check` in that same phase. |
| Six sibling tasks are dispatched this same `/orchestrate` cycle on this shared working tree; Phase 4's whole-tree deploy can report a verification red caused by a sibling's in-flight edit rather than this task's work | M | M | Phase 4 declares `__WHOLE_TREE__`, re-reads every file immediately before editing, stages only this task's own paths, and phrases its own verdict per-check with explicit attribution: a red attributable to a path outside this task's `Files to modify` is reported as a sibling-attributable observation, not silently absorbed or dismissed. No sibling's declared `file_scope` overlaps this task's. |
| `formal` is not loaded in this repository, so Phase 1's edits do not reach this repo's deployed tree and a deploy-level check cannot exercise them | M | H | Phase 1's verification is source-level, not deploy-level: `generate-context-line-counts.sh --check` and `check-extension-docs.sh` both cover **unloaded** extensions' source `index-entries.json` by design. This is stated in the phase rather than discovered. |
| The plan's recorded 30-file sweep is itself stale by implementation time | M | M | Phase 4 re-runs the sweep against the live tree and compares to the Disposition Inventory above; a file appearing in the live sweep but not in that table is reported as new drift with its own disposition, never silently folded in. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |

Phases within the same wave can execute in parallel. Phase 3 follows Phase 2 because both
rewrite `lean/index-entries.json` `line_count` values; Phase 1 is independent of both because it
touches only the `formal` extension.

---

### Phase 1: Retire the two Route A files from the shared store [COMPLETED]

**Goal**: The two `formal/context/project/logic/domain/` files whose value is one project's own
named Lean witnesses stop shipping from the shared store, with every surface that referenced them
updated in the same commit so no dangling index row or README line is left behind.

**Tasks**:
- [x] Re-read `agent-system/extensions/formal/context/project/logic/domain/frame-constraint-landscape.md`
      and `.../ztime-no-finite-carrier-fmp.md` and confirm each is still present and still matches
      the sweep pattern (a sibling may have changed the tree since plan time). *(completed: both confirmed present, 37 and 26 hits respectively, unchanged from plan time)*
- [x] `git rm` both files (never a plain `rm` — the row removal below must land in the same commit
      as the deletion). *(completed)*
- [x] Remove each file's entry object from `agent-system/extensions/formal/index-entries.json`
      (whole entry, not just the `path` line; located at the `"path"` lines measured at plan time
      as 927 and 1108 — re-locate by grep, do not trust the line numbers). *(completed: relocated at lines 1108/1107-1135 and 927/926-953; deleted higher range first)*
- [x] Remove the two index lines from `agent-system/extensions/formal/context/project/logic/README.md`
      (measured at plan time as lines 42-43, inside `### Domain Files`; re-locate by filename). *(completed: relocated at lines 42-43, unchanged)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check` and confirm it exits 0
      with no "missing source file" entry for the `formal` extension. *(completed: also required a --write pass for the README's own stale line_count, see Plan Deviations)*
- [x] Commit this phase's four paths only (`git add --` with the explicit file list, never a
      directory or glob). *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/formal/context/project/logic/domain/frame-constraint-landscape.md agent-system/extensions/formal/context/project/logic/domain/ztime-no-finite-carrier-fmp.md agent-system/extensions/formal/index-entries.json agent-system/extensions/formal/context/project/logic/README.md` covers the two enumerated dependents of the removed entities (the index row and the README index line), resolving at plan time to `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh` and `test-validate-state.sh`.

**Scope Hypothesis**: Exactly two files are deleted, exactly two bookkeeping surfaces reference them (`formal/index-entries.json` and `formal/context/project/logic/README.md`), and `formal/manifest.json` needs no change because it declares `provides.context` at directory granularity. Confirm by re-running `git ls-files | xargs grep -ln 'frame-constraint-landscape\|ztime-no-finite-carrier-fmp'` and checking that its only non-`specs/` hits are the two surfaces named here; any third carrier is handled in this same phase, not deferred.

**Files to modify**:
- `agent-system/extensions/formal/context/project/logic/domain/frame-constraint-landscape.md` - deleted
- `agent-system/extensions/formal/context/project/logic/domain/ztime-no-finite-carrier-fmp.md` - deleted
- `agent-system/extensions/formal/index-entries.json` - both entry objects removed (coupled surface: its `line_count` fields are checked against `wc -l` of each entry's source file, so a removed file with a retained row is a gate failure)
- `agent-system/extensions/formal/context/project/logic/README.md` - the two `### Domain Files` index lines removed

**Verification**:
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0. Absolute criterion:
  measured PASSING at starting commit `192535508` (613/613 entries exact, 0 mismatch, 0 null,
  0 missing source).
- `grep -rn 'frame-constraint-landscape\|ztime-no-finite-carrier-fmp' agent-system/` returns no
  hits.
- `bash .claude/scripts/verify-touched.sh` over this phase's four paths reports its narrowed pass
  green.

---

### Phase 2: De-specialize the source-sentence translation contract [COMPLETED]

**Goal**: `sentence-translation-contract.md` keeps its transferable contract guidance and loses
every repo-specific declaration path and module name, so a Lean consumer building a similar
until/since-primitive translation layer can use it.

**Tasks**:
- [x] Re-read the file in full and re-measure its hits
      (`grep -nE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'`). *(completed: 17 hits on 17 lines, unchanged from plan time)*
- [x] Rewrite the inline citations (plan-time lines 4, 29, 88, 104, 134, 135) to name the *role*
      rather than the path — e.g. "the source-language `Sentence` module", "the translation
      module's own non-injectivity result", "the semantics module's time-shift transport lemma".
      Keep each claim's structure and its assertion; replace only the proper noun. *(completed)*
- [x] Rewrite the `## The mechanical channel` section (plan-time lines 142-170) so the codec, the
      executable root, and the fixture-file acceptance rows are described by role
      ("the source-side JSON codec and its translation entry point", "the executable root", "the
      codec round-trip test fixture") rather than by one project's file names. *(completed)*
- [x] Rewrite the `## Where the Lean side lives` section (plan-time lines 194-210): replace the
      concrete path table with a generic role table (what each row *is*, with a placeholder path
      shape), and generalize the two closing operational sentences (the layer-registration rule
      and the `mk_all` re-run) to name the mechanism rather than one project's lib name. *(completed)*
- [x] Read the result end to end and confirm every section still carries an intact illustration —
      a worked example with its names generalized, not a lesson left bare. *(completed: confirmed)*
- [x] Confirm no record-versioning language was introduced (no "previously", "formerly", "no
      longer", "used to") — `rules/no-record-versioning-in-deliverables.md` binds here because
      the file lands under `agent-system/**`. State the current contract only. *(completed: confirmed via grep)*
- [x] Confirm no task-number reference was introduced
      (`rules/no-task-references-in-deliverables.md` binds under `agent-system/**`). *(completed: confirmed via grep)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`, to
      reconcile this file's `line_count` in `lean/index-entries.json`. *(completed: 210 -> 211)*
- [x] Review `git diff` for `lean/index-entries.json` and confirm only `line_count` values
      changed. *(completed: confirmed, single-field diff)*
- [x] Commit this phase's two paths only. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/context/project/lean4/domain/sentence-translation-contract.md agent-system/extensions/lean/index-entries.json` covers this single-file prose rewrite plus its one coupled index row, resolving at plan time to `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`.

**Scope Hypothesis**: The 17 hits sit on 14 lines, 11 of them inside the two late sections (`## The mechanical channel`, `## Where the Lean side lives`), and the other 9 of the file's 10 sections need no change because they are already written as a class description. Confirm by re-running the per-line grep before editing and by re-reading the untouched sections; if a section this hypothesis assumed generic turns out to depend on a removed name, generalize it in this same phase rather than deferring it.

**Files to modify**:
- `agent-system/extensions/lean/context/project/lean4/domain/sentence-translation-contract.md` - repo-specific declaration paths, module names and the closing file-location table generalized to roles
- `agent-system/extensions/lean/index-entries.json` - coupled generated surface: this entry's `line_count` is derived from the file's own `wc -l` and is checked by gate 3's index-truth lane, so it is regenerated in this phase, not deferred

**Verification**:
- `grep -cE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage' agent-system/extensions/lean/context/project/lean4/domain/sentence-translation-contract.md`
  returns 0.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (absolute criterion;
  measured PASSING at starting commit `192535508`).
- Diff read-through confirms every changed hunk lies inside prose or a markdown table, and that
  each surviving section still carries an illustration.
- `bash .claude/scripts/verify-touched.sh` over this phase's two paths reports its narrowed pass
  green.

---

### Phase 3: De-specialize the gate-collision checklist and the two single-citation files [COMPLETED]

**Goal**: The remaining three Route B files lose their repo-specific names. The gate-collision
checklist keeps all six of its procedural lessons with generalized worked examples; the two
single-citation files have one line each rephrased.

**Tasks**:
- [x] Re-read all three files and re-measure their hits. *(completed: 6/1/1 hits respectively, unchanged from plan time)*
- [x] In `plan-authoring-gate-collisions.md`, generalize the six hit sites (plan-time lines 19,
      83, 122, 137, 224, 227): replace the repo-local script names with role descriptions
      ("a module-inventory regeneration script and its `--emit-inventory` mode", "your project's
      typst-sync check", "your project's cycle-import linter", "the allowlist file for this
      permanent-exemption class"), and replace the concrete sweep roots and module paths with
      placeholder shapes. Preserve each lesson's own identity label so the checklist's internal
      cross-references still resolve. *(completed)*
- [x] Read `plan-authoring-gate-collisions.md` end to end and confirm each lesson still has a
      worked example — a generalized one, not a deleted one. *(completed: confirmed)*
- [x] In `ladder-counter-observables.md`, rephrase the single citation at plan-time line 10 so
      the admissible ladder carrier is attributed to a role ("your project's ladder-model
      module") rather than a concrete path. The surrounding 338 lines are already parametrized
      over `Q`/`pend` and need no change. *(completed)*
- [x] In `lean/rules/lean4.md`, generalize the "see also" pointer at plan-time line 182 to direct
      the reader to record such an instance in the affected module's own docstring, rather than
      citing one project's file. The rule above it is already stated and justified in full and
      needs no change. *(completed)*
- [x] Confirm no record-versioning language and no task-number reference was introduced in any of
      the three files. *(completed: confirmed via grep)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`. *(completed: plan-authoring-gate-collisions.md 272 -> 273; ladder-counter-observables.md unchanged; lean4.md is a rule, no line_count entry)*
- [x] Review `git diff` for `lean/index-entries.json` and confirm only `line_count` values
      changed. *(completed: confirmed, single-field diff)*
- [x] Commit this phase's four paths only. *(completed)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md agent-system/extensions/lean/context/project/lean4/domain/ladder-counter-observables.md agent-system/extensions/lean/rules/lean4.md agent-system/extensions/lean/index-entries.json` covers these three same-extension prose edits plus their coupled index rows, resolving at plan time to `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`.

**Scope Hypothesis**: `plan-authoring-gate-collisions.md` has 6 hits on 6 lines, and the two single-citation files have exactly 1 hit each on one line, so the two trivial edits are one-line rephrasings and do not reach their surrounding content. Confirm by re-running the per-file grep before editing; if a trivial file's single hit turns out to be load-bearing to its surrounding paragraph, generalize that paragraph here rather than reopening the Route B decision.

**Files to modify**:
- `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md` - six worked-example sites generalized from repo-local script names and paths to roles
- `agent-system/extensions/lean/context/project/lean4/domain/ladder-counter-observables.md` - the one concrete module-path citation generalized
- `agent-system/extensions/lean/rules/lean4.md` - the one "see also" citation generalized
- `agent-system/extensions/lean/index-entries.json` - coupled generated surface: the two context entries' `line_count` values are derived from each file's `wc -l` and checked by gate 3's index-truth lane, so they are regenerated in this phase (`lean/rules/lean4.md` is a rule, not a context entry, and carries no `line_count`)

**Verification**:
- `grep -cE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'` returns 0 for each
  of the three files.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (absolute criterion;
  measured PASSING at starting commit `192535508`).
- Diff read-through confirms every changed hunk lies inside prose, and that each of the
  checklist's lessons retains a worked example.
- `bash .claude/scripts/verify-touched.sh` over this phase's four paths reports its narrowed pass
  green.

---

### Phase 4: Confirm the whole-sweep disposition and redeploy [COMPLETED]

**Goal**: The live sweep's residue is confirmed to be exactly the 24 retained files of the
Disposition Inventory, and the source store is redeployed so the consuming trees stop receiving
the resolved content.

**Tasks**:
- [x] Re-run the sweep against the live tree:
      `git ls-files agent-system/ | xargs grep -lE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'`.
      Read the **live** result; do not substitute this plan's cached table for it. *(completed: live sweep returns exactly 24 files)*
- [x] Compare the live result to the Disposition Inventory's 24-file retained list. Report any
      file present live but absent from that table as new drift, with its own disposition stated
      explicitly; never fold an unlisted file in silently. *(completed: live 24 files match the Disposition Inventory's 24 retained files 1-for-1; zero new drift)*
- [x] Confirm none of the six resolved files appears in the live sweep. *(completed: confirmed absent)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` and capture its `RESULT=` line verbatim. *(completed: RESULT=landed_verify_clean)*
- [x] Record the per-check outcome: whether the deploy landed, and for any verification red,
      whether the implicated path lies inside or outside this task's own `Files to modify` set
      across Phases 1-3. Attribute an outside-scope red to the concurrent sibling condition and
      report it; do not absorb it as this task's own result and do not dismiss it without
      checking `git log` first. *(completed: no verification red at all -- 42/42 checks passed, exceeding the plan's own per-check criterion of gates 3,4 only)*
- [x] Run the scoped touched-path check over this task's own full modified-path set across all
      phases, and record in the phase's verification notes that the complete gate set is deferred
      to the orchestration close rather than independently run here. *(completed: verify-touched.sh over the full 9-path modified set -- SELECT 22/23 passed, 1 expected pre-existing timeout (test-gate-cache-equivalence.sh, same flake independently observed at Phase 1), 0 NEW; OWED fallback 102/102 clean. The complete gate set is deferred to the once-per-batch orchestration close per the Batch Gate Deferral directive, not independently run here.)*
- [x] Confirm the Route Decision Record and the Disposition Inventory are carried into the
      implementation summary, satisfying acceptance criteria 1 and 3's "a decision someone made"
      requirement. *(completed: see summaries/01_repo-specific-content-resolution-summary.md)*
- [x] Commit this task's own remaining paths only. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1, 3

**Verification Tier**: full

**Scope Hypothesis**: The post-work sweep returns exactly the 24 retained files enumerated in the Disposition Inventory, and `deploy-headless.sh` regenerates the whole deployed tree (hence the `__WHOLE_TREE__` claim). Confirm by diffing the live sweep output against that table rather than asserting the count, and by reading the deploy's own `RESULT=` line rather than inferring it.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, so this phase's
  claim is serialized against any sibling task making the same claim
- `specs/457_repo_specific_content_in_shared_source_store/summaries/01_repo-specific-content-resolution-summary.md` - carries the Route Decision Record and the Disposition Inventory forward as the task's durable record

**Verification**:
- The live sweep's file set equals the Disposition Inventory's 24 retained files; each of the six
  resolved files is absent from it.
- `deploy-headless.sh` reports a landed deploy. **Per-check criterion, not an absolute
  `RESULT=landed_verify_clean`**: the deploy must land, and gates 3 and 4 (doc-lint and
  task-reference lint) must PASS — both measured PASSING at starting commit `192535508` via
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  (3 checks, 0 failures). Any other verification red is reported with its implicated path and an
  explicit in-scope / out-of-scope attribution against this task's own modified paths, because six
  sibling tasks share this working tree in this same `/orchestrate` cycle and a shared
  budget-ceiling or sibling-attributable check can turn the aggregate red without any defect in
  this task's work.
- `bash .claude/scripts/verify-touched.sh` over this task's own modified paths across Phases 1-3
  reports its narrowed pass green, and the phase's notes state that the complete gate set is
  deferred to the orchestration close (`context/contracts/batch-gate-stage.md`) rather than run
  independently here.

---

## Testing & Validation

- [ ] `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 after every phase
      that touches an `index-entries.json`.
- [ ] `grep -rn 'frame-constraint-landscape\|ztime-no-finite-carrier-fmp' agent-system/` returns
      no hits.
- [ ] Each of the four Route B files returns 0 for the five-identifier sweep pattern.
- [ ] The live whole-sweep residue equals the Disposition Inventory's 24 retained files.
- [ ] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      reports 3 checks, 0 failures (baseline-matching, measured at `192535508`).
- [ ] `deploy-headless.sh` reports a landed deploy, with any verification red attributed in or out
      of this task's scope.
- [ ] No file landing under `agent-system/**` contains a task-number reference or
      record-versioning language.

## Artifacts & Outputs

- Two files removed from `agent-system/extensions/formal/context/project/logic/domain/`.
- `agent-system/extensions/formal/index-entries.json` and
  `agent-system/extensions/formal/context/project/logic/README.md` updated.
- Four de-specialized files under `agent-system/extensions/lean/`, with
  `agent-system/extensions/lean/index-entries.json` `line_count` values reconciled.
- A regenerated deployed `.claude/` tree.
- `specs/457_repo_specific_content_in_shared_source_store/summaries/01_repo-specific-content-resolution-summary.md`
  carrying the Route Decision Record and the Disposition Inventory.

## Rollback/Contingency

Each phase commits its own paths only, so any single phase reverts with `git revert` of that
phase's commit — a forward fix, never a history rewrite, since sibling tasks are live writers in
this repository this cycle. If a Route B rewrite proves to discard the grounding that made its
file useful (the risk the description itself names), the contingency is **not** to ship a hollowed
file: revert that phase's commit and re-decide that one file's route in a revision, recording the
new grounds in the Route Decision Record. Before any rollback that would otherwise be blocked by
the destructive-git guard, take a non-reverting checkpoint with
`bash .claude/scripts/git-snapshot.sh 457 --no-revert`; the default reverting form is reserved for
a genuine rollback and must not be used as a routine checkpoint here.
