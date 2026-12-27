# Implementation Plan: Task #929

- **Task**: 929 - Declare each extension's documentation layers in its manifest
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: 926 (COMPLETED -- schema, `doc-layers-lib.sh`, and Rule Y all landed and deployed)
- **Research Inputs**: specs/929_declare_each_extensions_documentation_layers_in_it/reports/01_declare_extension_documentation_layers.md
- **Artifacts**: plans/01_declare-extension-documentation-layers.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `7a62af846`

## Overview

Eleven extensions own a documentation surface governed by a standard that already exists in
their own source store; none of them declares it, so `doc_layers_resolve` sees only core's five
base layers. This plan adds a `documentation` block to each of those eleven `manifest.json`
files, authors the one standard document the `git` layer provably lacks (the only layer whose
required `standard` field cannot otherwise resolve), replaces the confirmed-fictional worked
example in `docs/guides/creating-extensions.md` with two real declarations, and redeploys so the
loaded-subset registry can be verified. Done when every declared block passes Rule Y, the
deployed registry lists exactly the loaded subset's layers plus core's, and the recorded gate
baselines below are no worse.

### Research Integration

The research report is integrated in full and its two corrections are adopted: `books`' named
checks are declared WITHOUT a `lint`/`lint_tier` pair (they are `external_scripts`, not
`provides.scripts`, and do not exist on disk), and `typst`'s one named layer is declared as TWO
layer keys because `lint` is a single basename, not an array. Its three high-confidence sweep
additions (`logos`, `nvim`, `approvals`) and both low-confidence additions (`present`, `cslib`)
are accepted -- see `## Decisions`. Its open `git` standard-document question is resolved in
favour of option (a), authoring the document. Its open `nvim` glob question is resolved by
plan-time measurement (see `## Decisions`).

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch extracted the description's WHAT paragraph as a carried figure. Checked against the
research report and against live state at `7a62af846`; three results, two of which correct the
description rather than confirm it:

1. **"every layer's paths, governing standard, lint with its tier, and trigger"** -- CONFIRMED as
   the schema's complete field vocabulary, re-derived at plan time from
   `agent-system/extensions/core/scripts/check-extension-docs.sh`'s `check_documentation_resolve`
   (lines 776-863) and `scripts/lib/doc-layers-lib.sh`'s header (lines 23-41). **Correction**: the
   enumeration is the field vocabulary, not a per-layer requirement. Only `paths`, `relative_to`
   and `standard` are required; `lint`/`lint_tier` are jointly optional; `trigger` is optional and
   defaults to `paths`. The description also omits `relative_to`, which is required.
2. **"Each declaration cites a standard and a check that ALREADY exist in that extension"** --
   CORRECTED on the "and a check" half, re-confirming the research's own correction by direct
   measurement at plan time. Of the thirteen layers this plan declares, only three carry a lint:
   `typst`'s two (`chapter-quality-check.sh`, `typst-element-lint.sh`) and `logos`' one
   (`logos-manual-lint.sh`), each verified present in that extension's own `provides.scripts`.
   `books`' two named checks are in `external_scripts` (a different manifest key, owned by the
   consuming book project) and exist nowhere under `agent-system/extensions/books/scripts/`.
   A cited standard with no mechanical check is a complete, well-formed layer.
3. **"a layer with no written standard is declared with the gap named, never with an invented
   one"** -- CONFIRMED and load-bearing, for exactly one layer (`git`). Because Rule Y makes
   `standard` REQUIRED, "declared with the gap named" is not expressible in the manifest at all;
   the gap is closed by authoring the one missing document rather than by citing an unrelated
   one. All fourteen OTHER cited standard paths were verified to exist on disk at plan time.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed. Work this plan defers (the per-extension
documentation-layer ownership boundary test the research recommends promoting into
`creating-extensions.md`) is recorded under `## Reasoned Exclusions` as a follow-up for
`/roadmap`, not written into any roadmap entry here.

## Goals & Non-Goals

**Goals**:
- Add a well-formed `documentation` block to each of the eleven extensions that own a
  documentation layer, with every `standard` path and every `lint` basename resolving.
- Close the one blocking gap: author `git`'s missing PR-body standard document and register it.
- Replace `creating-extensions.md`'s fictional worked example with real declarations.
- Verify, after redeploy, that this repository's deployed registry lists exactly the loaded
  extensions' layers plus core's -- with the three unloaded declaring extensions (`books`,
  `cslib`, `present`) serving as the built-in negative control.

**Non-Goals**:
- Rewriting any extension's existing standards or lints (barred by the task's own SCOPE).
- Adding any new lint script (barred by the task's own SCOPE).
- Replicating core's five generic structural layers (README/EXTENSION.md pair, `docs/**`,
  context tree, generated CLAUDE.md, `specs/**`) into every other extension -- see `## Decisions`.
- Declaring a layer for any extension whose standards govern code style, agent reasoning, or a
  derived data schema rather than a reader-facing prose deliverable.
- Clearing the four pre-existing `check-extension-docs.sh` drift FAILs or the one pre-existing
  task-reference occurrence recorded below; both belong to other tasks' in-flight work.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Task 933 is `implementing` and holds `agent-system/extensions/git/README.md`, `git/index-entries.json`, `.claude-extensions.json` and `__WHOLE_TREE__` in its own `file_scope` -- a live four-way territory collision with Phases 2 and 4 | H | H | Phase 2 is isolated as its own phase precisely so it can be excluded independently (`[COMPLETED WITH EXCLUSIONS]`) without blocking Phases 1/3/4; re-read each contended file immediately before editing and stage only this task's own hunks, per the dispatch's concurrency note |
| Phase 4's `__WHOLE_TREE__` claim exactly matches 933's own, so `orchestrate-batch-admit.sh` will defer one of the two (`defer_reason: "whole_tree_claim"`) | M | H | This is the designed serialization, not a defect; Phase 4 declares the sentinel honestly and waits rather than regenerating concurrently |
| `verify-deploy.sh` returns DEFERRED (exit 3) unfiltered under this environment's live `batch-gate-pending` marker, so no full-battery baseline exists | M | H | Baselines recorded below are the scoped `--only-gate 3,4` figures plus the two underlying tools' own direct runs; Phase 4's criteria are phrased per-check against those, never against an unobtainable full-battery number |
| A declared `standard` path is moved or renamed by a sibling before Phase 1 runs, turning a verified citation into a Rule Y `fail()` | M | L | Each of the fifteen cited paths is listed verbatim in `## Decisions`; Phase 1's first step re-confirms all of them exist before any manifest edit |
| `present` and `cslib` declarations are judged out of scope at review | L | M | Both are declared in Phase 1 as independent sub-steps, each its own green commit, so either can be reverted without touching the other nine |
| `books`' `**/books/*/book.typ` glob matches nothing in a consumer repository that has no book | L | M | Correct and expected -- `paths` is a declaration of ownership, not an assertion that matching files exist; `doc_layers_resolve` performs no filesystem check on `paths` at all |

## Decisions

- **Thirteen layers across eleven extensions.** Final roster, with every cited path verified to
  exist on disk at `7a62af846`:

  | Extension | Layer id | `paths` | `relative_to` | `standard` | `lint` / `lint_tier` |
  |---|---|---|---|---|---|
  | books | `books-manual` | `**/books/*/book.typ` | repo | `rules/book-convention-record.md`, `rules/books.md` | none |
  | typst | `typst-chapter-quality` | `**/*.typ` | repo | `context/project/typst/standards/chapter-quality.md` | `chapter-quality-check.sh` / blocking |
  | typst | `typst-element-placement` | `**/*.typ` | repo | `context/project/typst/standards/semantic-element-usage.md` | `typst-element-lint.sh` / blocking |
  | lean | `lean-authorship-headers` | `**/*.lean` | repo | `rules/authorship-attribution.md` | none |
  | literature | `literature-sub-index` | `specs/literature-index.json`, `specs/literature/**` | repo | `context/project/literature/domain/literature-index.md` | none |
  | git | `slice-pr-body` | `specs/.orchestration/slices/**/*.md` | repo | `context/contracts/slice-pr-body-contract.md` (authored in Phase 2) | none |
  | sapience | `sapience-orientation` | `context/project/sapience/domain/**` | source_store | `context/project/sapience/README.md` | none |
  | logos | `logos-manual` | `typst/**/*.typ` | repo | `context/project/logos/README.md` | `logos-manual-lint.sh` / blocking |
  | nvim | `nvim-directory-readmes` | `lua/**/README.md`, `after/**/README.md` | repo | `context/project/neovim/standards/documentation-policy.md` | none |
  | approvals | `approval-review-records` | `specs/certificates/**` | repo | `context/project/approvals/standards/approval-artifact-convention.md` | none |
  | present | `grant-proposal-prose` | `grants/**` | repo | `context/project/present/standards/writing-standards.md`, `context/project/present/standards/character-limits.md` | none |
  | cslib | `cslib-pr-description` | `specs/*/pr-description.md` | repo | `context/project/cslib/standards/pr-description-format.md`, `context/project/cslib/standards/pr-conventions.md` | none |

- **`trigger` is omitted on every layer, matching core's own precedent exactly.**
  `agent-system/extensions/core/manifest.json`'s five base layers declare no `trigger` at all,
  relying on the documented default (`trigger` defaults to `paths`), and `doc_layers_resolve`
  populates the field from `paths` so the resolved row is never empty. Declaring a `trigger`
  identical to `paths` would be redundant noise; inventing a *differing* trigger set with no
  written basis is exactly what the task's own "never with an invented one" principle bars. The
  one defensible non-default case found -- `sapience`, where an edit to the governing
  `context/project/sapience/README.md` plausibly makes every `domain/**` file due for review --
  is deliberately NOT declared, because no sapience document actually states that reconciliation
  obligation; it is recorded under `## Reasoned Exclusions` instead.

- **`git`'s missing standard is closed by authoring one document, not by deferring the layer.**
  Research option (a) is adopted. `scripts/slice-series.sh`'s `ss_write_pr_body_if_absent` header
  comment already specifies the body's shape verbatim; the work is relocating an existing
  specification into a citable context document, not authoring new judgment, and so does not
  cross the task's SCOPE bar (which forbids *rewriting an existing standard* and *adding a new
  lint*, and is silent on authoring a first standard for a layer that provably has none). Option
  (b) -- leaving `git` undeclared -- would leave the task's own DONE WHEN unmet for the one
  example its description names most concretely.

- **`present` and `cslib` are INCLUDED.** The research asked for an explicit plan-time go/no-go.
  Both cite standards verified to exist, both are structurally identical to the `git` example the
  task's own description licenses (a `specs/**`-adjacent prose deliverable, standard-backed, no
  lint), and the DONE WHEN says *every* extension that owns a layer declares it. Both extensions
  are unloaded in this repository, so their declarations add nothing to this repo's deployed
  registry and are exercised only by `check-extension-docs.sh`, which iterates every source-store
  extension directory (`EXT_DIR` defaults to `agent-system/extensions`, confirmed at
  `check-extension-docs.sh:121,1825`) regardless of load state.

- **`nvim`'s glob is resolved by measurement, closing the research's open question.** At
  `7a62af846`, `git ls-files 'lua/**/README.md'` returns 47 tracked files and
  `git ls-files 'after/**/README.md'` returns 2. `documentation-policy.md`'s own broader wording
  ("Each subdirectory in the nvim configuration") is honoured by these two globs, which cover the
  49 real README files in the configuration's own module trees; a wider glob would additionally
  sweep `.claude/`, `.opencode/`, `.memory/` and `specs/`, none of which that policy governs.

- **Core's five generic structural layers are NOT replicated per-extension.** Adopted from the
  research's own interpretive decision and confirmed here: `check-extension-docs.sh` already
  enforces the README/EXTENSION.md pair, the context tree, and the generated CLAUDE.md section
  uniformly across every extension (`check_readme_vs_manifest`, `check_extension_md_length`,
  Rules R/S/T), independently of any manifest declaration. Core's declaration of them documents
  core's own dog-fooding of the registry mechanism, not a template every extension must clone.
  The task description's curated six-layer list contains no generic restatement for those same
  six extensions, which reads as confirming this interpretation.

- **`creating-extensions.md`'s example is replaced with TWO real declarations, not one.** The
  DONE WHEN asks for "one worked declaration from a real extension"; the existing section is
  titled "An Extension-Owned Layer with No Lint", so swapping in `logos` alone (which HAS a lint)
  would make the heading false. Featuring `logos` (real standard + real deployed blocking lint)
  and `lean` (real standard, deliberately no lint) keeps the no-lint teaching point while
  satisfying the DONE WHEN with real, verifiable declarations in both shapes.

- **Recorded gate baselines, measured at plan time against `7a62af846`.** Three gates whose scope
  exceeds any single phase's edit scope, none of them green at the starting commit:

  | Gate / tool | Baseline at `7a62af846` | Composition |
  |---|---|---|
  | `bash .claude/scripts/verify-deploy.sh` (unfiltered) | **exit 3, DEFERRED** -- no verdict obtainable | A live `batch-gate-pending` marker for this session; six further markers were stale and ignored. Six pre-existing stale markers plus one live one; not a failure |
  | `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 <repo_root>` | **exit 1 -- 2 of 3 checks failed** | gate 3 FAIL, gate 4 FAIL, `STRICT_CORE_DEPLOY` sub-check PASS |
  | `bash .claude/scripts/check-extension-docs.sh` (gate 3) | **exit 1, 4 FAILs, zero `documentation.*` failures** | All four are deployed-script content drift: core's `scripts/lib/push-grant-lib.sh` and `scripts/tests/test-guard-git-push.sh`; git's `scripts/tests/test-slice-series.sh` and `scripts/tests/test-please-grant.sh`. These are the dispatch's own declared per-extension staleness (core, git) and clear on redeploy |
  | `bash .claude/scripts/check-task-references.sh` (gate 4) | **exit 1, 1 occurrence** | `agent-system/extensions/git/scripts/tests/test-slice-series.sh:3691` -- a sibling task's uncommitted edit, outside this task's territory |

  Every phase criterion below that names one of these gates is therefore phrased per-check and
  baseline-relative, never as an absolute "exits 0".

- **The true-read obligation does not bind on Phases 1-3's tool invocations.** Those phases
  invoke `check-extension-docs.sh`, `doc_layers_resolve` and
  `generate-context-line-counts.sh`; no phase of this plan edits any of their source-store
  mirrors, so the rule's own trigger condition (an earlier phase of the same plan having made the
  corresponding source-store edit) is not met. Measured anyway at plan time for belt and braces:
  `diff -q` reports the deployed `check-extension-docs.sh` and `lib/doc-layers-lib.sh` IN SYNC
  with their source-store copies at `7a62af846`. The obligation DOES bind on the registry
  listing, whose content resolves from the deployed `.claude/extensions/*/manifest.json` mirror
  that Phases 1-2 edit the originals of -- discharged by mechanism (i), running that check only
  in Phase 4 at/after the redeploy, with any pre-redeploy sanity read taken through mechanism
  (ii), `ROUTE_MANIFEST_ROOT=agent-system`.

- **The registration-description review obligation does not bind.** Phase 3 rewrites content in
  `agent-system/extensions/core/docs/guides/creating-extensions.md`. Reached as a conclusion, not
  assumed: that file has no `index-entries.json` entry in core's index (`jq` over
  `agent-system/extensions/core/index-entries.json` for a path matching `creating-extensions`
  returns nothing), is named nowhere in `agent-system/extensions/core/README.md`, and no `docs/`
  path appears anywhere in core's `manifest.json` `provides` -- so it carries neither a README
  row nor a `summary` field for a content rewrite to overturn. Phase 2 does create a registered
  note, but creating one is not rewriting one; its registrations are declared and written in that
  same phase as a matter of Rule T/R compliance rather than under this obligation.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Declare Every Uncontested Extension's Documentation Layers [COMPLETED]

**Goal**: Twelve of the thirteen layers declared, across ten `manifest.json` files whose
territory no in-flight sibling holds, each passing Rule Y on its own.

**Tasks**:
- [x] Re-confirm all fourteen cited `standard` paths in the `## Decisions` roster still exist
      (every path except `git`'s, which Phase 2 authors), before editing any manifest. A path
      that has moved is a plan-time citation gone stale, not a Rule Y bug: name the new path in
      the commit message rather than silently substituting a different document. *(completed:
      all 14 confirmed present on disk, unchanged since plan time)*
- [x] Re-confirm `books`' two named checks are still absent from `provides.scripts` and still
      absent from disk, so the no-lint declaration stays correct rather than merely inherited.
      *(completed: `docs-stage.sh`/`book-health.sh` confirmed absent from both)*
- [x] Add the `documentation` block to `agent-system/extensions/books/manifest.json`
      (`books-manual`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/typst/manifest.json` as TWO
      layer keys (`typst-chapter-quality`, `typst-element-placement`), each with its own
      `lint`/`lint_tier: blocking` pair. *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/lean/manifest.json`
      (`lean-authorship-headers`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/literature/manifest.json`
      (`literature-sub-index`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/sapience/manifest.json`
      (`sapience-orientation`, `relative_to: source_store`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/logos/manifest.json`
      (`logos-manual`, `lint: logos-manual-lint.sh`, `lint_tier: blocking`). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/nvim/manifest.json`
      (`nvim-directory-readmes`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/approvals/manifest.json`
      (`approval-review-records`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/present/manifest.json`
      (`grant-proposal-prose`, array `standard`, no lint). *(completed)*
- [x] Add the `documentation` block to `agent-system/extensions/cslib/manifest.json`
      (`cslib-pr-description`, array `standard`, no lint). *(completed)*
- [x] After each extension's edit, confirm the manifest still parses
      (`jq empty <manifest>`) and that `jq '.documentation' <manifest>` renders the intended
      block; this is each sub-step's own green criterion. *(completed: all ten manifests parse
      and render the intended keys)*
- [x] Run the schema validator once over the whole set and confirm zero `documentation.*`
      findings. *(completed: zero `documentation.*` findings; overall exit 0, which is better
      than the recorded baseline of exit 1/4 drift FAILs -- those cleared via a sibling's
      redeploy between plan time and this dispatch, not a regression)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edits are additive JSON declarations in ten mutually independent
manifests with no executable surface, covered in full by
`bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's ten manifest paths>`,
which runs exactly the suite set `suite_selection_select` returned when run once over the whole
ten-path set at plan time (50 real basenames, no `__FULL_SWEEP__` sentinel).

**Scope Hypothesis**: Twelve layers across ten manifests, each citing one or two standard paths
all verified present at `7a62af846` (the roster table under `## Decisions` carries the figures;
the research report this plan integrates is where the roster originates). Confirm at
implementation time by re-running the existence check in the phase's first task, and by
`ROUTE_MANIFEST_ROOT=agent-system` registry resolution reporting 12 new rows beyond core's 5
once every manifest edit has landed. A count that comes out lower means a cited standard moved,
not that a declaration was dropped.

**Files to modify**:
- `agent-system/extensions/books/manifest.json` - add `documentation.books-manual`
- `agent-system/extensions/typst/manifest.json` - add `documentation.typst-chapter-quality` and `documentation.typst-element-placement`
- `agent-system/extensions/lean/manifest.json` - add `documentation.lean-authorship-headers`
- `agent-system/extensions/literature/manifest.json` - add `documentation.literature-sub-index`
- `agent-system/extensions/sapience/manifest.json` - add `documentation.sapience-orientation`
- `agent-system/extensions/logos/manifest.json` - add `documentation.logos-manual`
- `agent-system/extensions/nvim/manifest.json` - add `documentation.nvim-directory-readmes`
- `agent-system/extensions/approvals/manifest.json` - add `documentation.approval-review-records`
- `agent-system/extensions/present/manifest.json` - add `documentation.grant-proposal-prose`
- `agent-system/extensions/cslib/manifest.json` - add `documentation.cslib-pr-description`

**Verification**:
- `jq empty` succeeds on all ten manifests, and `jq -r '.documentation | keys[]'` on each prints
  exactly the layer ids this phase declared for it.
- `bash .claude/scripts/check-extension-docs.sh` reports **zero** findings whose text begins
  `documentation.` -- an absolute criterion, correct here because this sub-check has no standing
  findings at the starting commit.
- The same script's overall exit status is held **baseline-unchanged at exit 1 with 4 FAILs**,
  all four being the deployed-script content drift recorded under `## Decisions`. The gate's
  deployed-vs-source drift half is deferred **by name to Phase 4**, the redeploy phase: it cannot
  be green while this phase's own correct source-store edits sit undeployed, and asserting a
  clean pass here would be asserting something the phase has no power to produce. A NEW drift
  FAIL naming a file this phase edited is a real regression and is not covered by that deferral.
- `ROUTE_MANIFEST_ROOT=agent-system` + `doc_layers_resolve` lists every newly declared layer
  (the source-store read, mechanism (ii) -- never the default deployed-tree read, which cannot
  see these edits until Phase 4).

---

### Phase 2: Author and Register `git`'s PR-Body Standard, Then Declare the Layer [COMPLETED]

**Goal**: The one layer whose required `standard` has no existing document gets one, registered
in all three places the git extension registers a context file, and declared.

**Tasks**:
- [x] Re-read `agent-system/extensions/git/README.md` and
      `agent-system/extensions/git/index-entries.json` immediately before editing either. Task
      933 is `implementing` and declares both in its own `file_scope`; if either carries a
      foreign uncommitted modification, STOP and report it rather than proceeding (per the
      dispatch's concurrency note), and close this phase `[COMPLETED WITH EXCLUSIONS]` naming
      the contended file rather than editing over a sibling. *(completed: task 933 is now
      `status: completed`, not `implementing` -- re-confirmed at dispatch time; both files clean
      against HEAD; no contention, no exclusion needed)*
- [x] Read `scripts/slice-series.sh`'s `ss_write_pr_body_if_absent` header comment and the four
      body-file call sites in `commands/slice.md` as the source material. *(completed)*
- [x] Author `agent-system/extensions/git/context/contracts/slice-pr-body-contract.md`: the
      body file's path convention, the fields `ss_write_pr_body_if_absent` assembles and from
      where, and the mechanical-assembly guarantee its header states ("no agent dispatch, no
      model call, no summarization"). Relocate the existing specification; do not author new
      judgment about what the body ought to contain. *(completed: 88-line document)*
- [x] Add `contracts/slice-pr-body-contract.md` to `provides.context` in
      `agent-system/extensions/git/manifest.json`. *(completed, together with
      `documentation.slice-pr-body`)*
- [x] Add the matching entry to `agent-system/extensions/git/index-entries.json`, with every
      field the sibling `contracts/slice-landing-modes.md` entry carries: `path`, `domain`,
      `subdomain`, `summary`, `line_count`, `keywords`, `topics`, `load_when`, `on_demand: true`.
      *(completed)*
- [x] Add the new contract to `agent-system/extensions/git/README.md`'s context-contract list
      (currently lines 20-21, naming the three existing contracts). *(completed)*
- [x] Reconcile the derived `line_count` in the same phase via
      `bash .claude/scripts/generate-context-line-counts.sh --write`, which writes to the source
      store and needs only the already-deployed `scripts/` tree, not a redeploy of this phase's
      own edits. *(completed: used the narrowed `--only` form; 88 already matched `wc -l`, 0
      changed)*
- [x] Add `documentation.slice-pr-body` to `agent-system/extensions/git/manifest.json`, citing
      the document just authored. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Tier Justification**: The whole batch is one extension's own prose-plus-registration set, whose
blast radius is covered in full by
`bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>`, which
runs exactly the suite set `suite_selection_select` returned when run once over the whole
four-path set at plan time (65 real basenames, plus a sentinel for the not-yet-existing contract
file that is not a claimable suite name and is deliberately not claimed).

**Scope Hypothesis**: One new context document plus three registration surfaces, and no fourth
-- the hypothesis is that `provides.context`, `index-entries.json` and `README.md` are the
complete registration set for a git-extension context file, inferred from the existing
`contracts/slice-landing-modes.md` entry appearing in exactly those three places and nowhere
else. Confirm at implementation time by running `bash .claude/scripts/check-extension-docs.sh`
and checking the `[git]` block for any *additional* undeclared-file or missing-registration
finding beyond the four baseline drift FAILs; such a finding names the fourth surface.

**Files to modify**:
- `agent-system/extensions/git/context/contracts/slice-pr-body-contract.md` - CREATE; the PR-body content contract promoted from `slice-series.sh`'s own header comment
- `agent-system/extensions/git/manifest.json` - add the new path to `provides.context`, and add `documentation.slice-pr-body`
- `agent-system/extensions/git/index-entries.json` - CORRECT (exists; verified at plan time): add the new entry, then regenerate its `line_count`. If task 933 has left it mid-edit, exclude per the phase's first task rather than editing over it
- `agent-system/extensions/git/README.md` - CORRECT (exists; verified at plan time): add the new contract to the context-contract list at lines 20-21. If task 933 has left it mid-edit, exclude per the phase's first task rather than editing over it

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh`'s `[git]` block shows zero findings whose text
  begins `documentation.`, and no NEW undeclared-context, missing-`summary`, or
  `line_count`-mismatch finding for the new file.
- The script's overall exit status is held **baseline-unchanged at exit 1 with 4 FAILs** (the
  recorded drift set); the deployed-vs-source drift half is deferred **by name to Phase 4**, for
  the same reason Phase 1 states.
- `jq -r '.provides.context[]' agent-system/extensions/git/manifest.json` includes
  `contracts/slice-pr-body-contract.md`, and
  `jq -r '.entries[] | select(.path=="contracts/slice-pr-body-contract.md") | .line_count'` over
  `index-entries.json` matches `wc -l` on the authored file.
- `git status --short` confirms the commit stages only this phase's four paths -- never a
  directory or glob pathspec, and never a sibling's modification to the two contended files.

---

### Phase 3: Replace the Fictional Worked Example With Real Declarations [COMPLETED]

**Goal**: `docs/guides/creating-extensions.md` shows real, verifiable declarations in both
shapes (with a lint and without), satisfying the DONE WHEN clause that is currently unmet.

**Tasks**:
- [x] Confirm the fictional citations are still fictional: neither
      `agent-system/extensions/books/context/domain/books-manual.md` nor
      `agent-system/extensions/books/context/standards/books-house-style.md` exists. If either has
      appeared in the interim, the example is no longer fictional and this phase's goal is
      reduced to adding the with-lint shape only; say so in the commit message rather than
      deleting a now-valid example. *(completed: both confirmed absent)*
- [x] Replace the `### Example: An Extension-Owned Layer with No Lint` block with two real
      declarations copied verbatim from the manifests Phase 1 landed: `logos`'s `logos-manual`
      (real standard plus real deployed blocking lint) and `lean`'s `lean-authorship-headers`
      (real standard, deliberately no lint), retitling the heading so it no longer promises a
      no-lint example only. *(completed: retitled to "Two Real Declarations, With and Without a
      Lint")*
- [x] Keep the existing teaching point that `lint`/`lint_tier` are optional and their absence is
      never a schema violation, now carried by the `lean` half rather than by a fabricated one.
      *(completed)*
- [x] Leave the `### Adding a Documentation Block to Your Extension` walkthrough's illustrative
      skeleton as-is -- it is a fill-in-the-blank template, not a claim that any named file
      exists. *(completed: left unchanged)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: The edit is confined to a markdown guide with no executable surface --
`suite_selection_select`, run over this phase's single path at plan time, returned
`__FULL_SWEEP__` as its entire output, so no suite covers this file and none is claimed; the
covering check is the source-store markdown sub-case, `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`,
run alongside the `prose` row's diff read-through.

**Files to modify**:
- `agent-system/extensions/core/docs/guides/creating-extensions.md` - CORRECT (exists; verified at plan time, with the fictional example at the `### Example: An Extension-Owned Layer with No Lint` heading): replace the fictional `books` example with the real `logos` and `lean` declarations

**Verification**:
- Every path named in the rewritten example resolves: each JSON `standard` value exists under
  the extension directory the example names, and each `lint` basename appears in that
  extension's `provides.scripts`.
- Diff read-through confirms every changed hunk lies inside the guide's prose and fenced JSON
  blocks, with no change outside them.
- `verify-deploy.sh --only-gate 3,4 <repo_root>` is phrased per-check against the recorded
  baseline: gate 3's `documentation.*` findings stay at zero and its drift half is deferred by
  name to Phase 4; gate 4 is held **baseline-unchanged at 1 occurrence** (the sibling's
  `test-slice-series.sh:3691`), with any second occurrence treated as a real new finding.

---

### Phase 4: Redeploy, Verify the Loaded-Subset Registry, and Close [COMPLETED]

**Goal**: The deployed registry lists exactly the loaded subset's layers plus core's, the four
baseline drift FAILs are cleared by the regeneration, and the complete gate set is discharged or
explicitly deferred.

**Tasks**:
- [x] Check whether task 933 still holds a live `__WHOLE_TREE__` claim. If
      `orchestrate-batch-admit.sh` defers this phase on `whole_tree_claim`, wait for that
      serialization rather than regenerating concurrently -- the deferral is the designed
      behaviour, not a blocker to work around. *(completed: task 933 is now `status: completed`;
      no live `__WHOLE_TREE__` claim; only this task's own lock held)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1).
      *(completed: `RESULT=landed_verify_clean`, `verify-deploy.sh` PASS -- 43 check(s), 0
      failure(s))*
- [x] Verify the loaded-subset registry: source `.claude/scripts/lib/doc-layers-lib.sh` and run
      `doc_layers_resolve` with `ROUTE_MANIFEST_ROOT` **unset**, so it resolves against the
      deployed, loaded-only tree. Confirm the extension-name column contains exactly `core` plus
      the loaded declaring extensions (`approvals`, `git`, `lean`, `literature`, `logos`, `nvim`,
      `sapience`, `typst`), and contains **no** row for `books`, `cslib` or `present` -- the
      three declaring extensions this repository does not load, which are the built-in negative
      control for this DONE WHEN clause. *(completed: exact match, confirmed by grep)*
- [x] Re-run `doc_layers_resolve` with `ROUTE_MANIFEST_ROOT=agent-system` and confirm the three
      unloaded extensions DO appear there, proving the absence above is load-state scoping and
      not a dropped declaration. *(completed: all three appear)*
- [x] Confirm every declared `lint` resolves to a deployed, executable script (Rule Y's advisory
      half): `chapter-quality-check.sh`, `typst-element-lint.sh`, `logos-manual-lint.sh`.
      *(completed: all three present and executable under `.claude/scripts/`)*
- [x] Re-run `bash .claude/scripts/check-extension-docs.sh` and compare against the recorded
      baseline, expecting the four drift FAILs to have cleared. *(completed: exit 0, 0 FAILs --
      cleared as expected; `check-task-references.sh` also improved to exit 0/0 occurrences)*
- [x] Discharge the scoped touched-path check, then record the deferral of the complete set.
      *(completed: `verify-touched.sh --task-dir` over `.claude-extensions.json` -- 49 suites
      selected, 49 passed, 0 failed, 0 owed; recorded in `records/registry-verification.md`)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: The four recorded `check-extension-docs.sh` drift FAILs clear on redeploy,
because all four are deployed-vs-source content drift in `core` and `git` -- precisely the
per-extension staleness this dispatch's own deploy-freshness context declares, and precisely what
regeneration repairs. Confirm by diffing the post-redeploy run against
`specs/929_declare_each_extensions_documentation_layers_in_it/records/` -- if any of the four
persists, it is not staleness but a real source/deploy mismatch, and the phase closes
`[COMPLETED WITH EXCLUSIONS]` naming it rather than reporting a clean pass.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim; `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `specs/929_declare_each_extensions_documentation_layers_in_it/records/registry-verification.md` - CREATE; the recorded registry listing and post-redeploy gate comparison this phase's criteria cite

**Verification**:
- `doc_layers_resolve` with `ROUTE_MANIFEST_ROOT` unset lists core's 5 layers plus the 8 loaded
  declaring extensions' layers, and zero rows for `books`, `cslib` or `present`; with
  `ROUTE_MANIFEST_ROOT=agent-system` it additionally lists those three.
- `bash .claude/scripts/check-extension-docs.sh` exits 0, or -- if a sibling's own in-flight
  staleness has introduced new drift -- exits 1 with **zero** `documentation.*` findings and
  **zero** drift FAILs naming any file this task edited. The four baseline FAILs are expected to
  be gone, since this phase is the redeploy the Phase 1-3 criteria deferred them to.
- `bash .claude/scripts/check-task-references.sh` held **baseline-unchanged at 1 occurrence**
  (the sibling's `test-slice-series.sh:3691`), or 0 if that sibling has landed.
- **In-dispatch obligation under `/orchestrate`**: `bash .claude/scripts/verify-touched.sh <every path this task touched>`
  -- the scoped touched-path check -- plus an explicit statement in the phase's own notes that
  the complete gate set is **deferred to the orchestration close** (the once-per-invocation
  batch-gate stage), not independently run here. The unfiltered
  `bash .claude/scripts/verify-deploy.sh` baseline is DEFERRED (exit 3) at the starting commit
  precisely because that close already owns it; re-running it unfiltered here would return the
  same DEFERRED verdict and attest to nothing.

---

## Testing & Validation

- [x] `jq empty` parses all eleven edited `manifest.json` files. *(verified across Phases 1-2)*
- [x] `bash .claude/scripts/check-extension-docs.sh` reports zero findings beginning
      `documentation.` across all thirteen declared layers. *(verified in Phase 4: exit 0, 0
      findings)*
- [x] Every declared `standard` path resolves to an existing file under its own declaring
      extension's source-store directory (Rule Y's hardest constraint). *(verified in Phase 1
      for the fourteen pre-existing paths, Phase 2 for `git`'s authored document)*
- [x] Every declared `lint` basename appears in its own extension's `provides.scripts` and
      resolves to a deployed, executable script after Phase 4. *(verified in Phase 4: all three
      present and executable under `.claude/scripts/`)*
- [x] `doc_layers_resolve` with the default root lists exactly the loaded subset's layers plus
      core's; the same call with `ROUTE_MANIFEST_ROOT=agent-system` lists all of them.
      *(verified in Phase 4)*
- [x] `docs/guides/creating-extensions.md`'s worked example cites only paths that exist.
      *(verified in Phase 3)*
- [x] Gate 3 and gate 4 are no worse than their recorded baselines (4 drift FAILs, 1
      task-reference occurrence, both at `7a62af846`). *(both IMPROVED to 0/0 by Phase 4 --
      the four drift FAILs cleared on redeploy and the sibling's task-reference occurrence
      cleared once task 933 landed its own commit)*

## Artifacts & Outputs

- `agent-system/extensions/{books,typst,lean,literature,sapience,logos,nvim,approvals,present,cslib}/manifest.json` -- twelve new `documentation` layer declarations
- `agent-system/extensions/git/manifest.json` -- the thirteenth declaration plus one new `provides.context` entry
- `agent-system/extensions/git/context/contracts/slice-pr-body-contract.md` -- new standard document
- `agent-system/extensions/git/index-entries.json`, `agent-system/extensions/git/README.md` -- its registrations
- `agent-system/extensions/core/docs/guides/creating-extensions.md` -- corrected worked example
- `specs/929_declare_each_extensions_documentation_layers_in_it/records/registry-verification.md` -- recorded registry listing and post-redeploy gate comparison
- A regenerated `.claude/` tree and `.claude-extensions.json` (Phase 4)

## Reasoned Exclusions

- **`sapience`'s non-default `trigger`.** Declaring
  `trigger: ["context/project/sapience/domain/**", "context/project/sapience/README.md"]` would
  express a real reconciliation relationship (an edit to the governing README makes every domain
  file due for review), but no sapience document actually states that obligation, so declaring it
  would be inventing a field value the task's own WHAT clause forbids. Excluded; a follow-up that
  first writes that obligation down could then declare it.
- **The documentation-layer ownership boundary test.** The research recommends promoting the
  "owns a prose deliverable's presentation quality" test -- currently implicit in `typst`'s
  scope-claim versus `latex`'s scope-disclaimer -- into `creating-extensions.md`'s
  "Documentation Layers" section, so a future extension author has an explicit test rather than
  re-deriving it. Excluded here: the task's SCOPE is declarations only, and this is new guidance.
  Recorded as a follow-up for `/roadmap`.
- **Core's five generic structural layers, per-extension.** See `## Decisions`; a ~20x scope
  increase the task's own curated list does not ask for.
- **The fourteen extensions that own no documentation layer** (`email`, `epidemiology`,
  `filetypes`, `formal`, `founder`, `latex`, `nix`, `python`, `rust`, `slidev`, `solver`,
  `translation`, `typescript`, `web`). Each owns code-style guides, agent-facing domain
  reference material, or derived-data schemas; `latex`'s `EXTENSION.md` explicitly disclaims the
  presentation-quality ownership `typst` claims. An extension that owns none declares nothing.

## Rollback/Contingency

Every phase's edits are additive and independently revertible at file granularity. Phases 1-3
touch only committed source-store text; reverting one extension's declaration is a single-file
revert of its `manifest.json` with no cross-file coupling, and Phase 2's four-file batch reverts
together as the one `atomic-batch` objective it was committed as. Phase 4 is a pure regeneration
of a gitignored tree: re-running `deploy-headless.sh` after any revert restores the deployed tree
to match whatever the source store then holds.

If a working-tree rollback is genuinely needed before a commit has landed -- as opposed to the
ordinary file-level reverts above -- take a snapshot first per `context/contracts/recovery.md`'s
rollback rung, which names the exact invocation shape including its out-of-scope override flag.
Do not take a bare precautionary snapshot in its reverting default mode at the start of any phase
here; nothing in this plan needs one, and a defensive checkpoint before risky work uses
`--no-revert` instead.
