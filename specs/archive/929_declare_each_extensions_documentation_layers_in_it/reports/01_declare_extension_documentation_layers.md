# Research Report: Task #929

**Task**: 929 - Declare each extension's documentation layers in its manifest
**Started**: 2026-12-27T07:17:00Z
**Completed**: 2026-12-27T07:45:00Z
**Effort**: medium
**Dependencies**: Task 926 (COMPLETED — manifest `documentation` block + `doc-layers-lib.sh` +
`check-extension-docs.sh` Rule Y all landed and deployed)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/manifest.json`'s `documentation` block (the landed
  schema), `agent-system/extensions/core/docs/guides/creating-extensions.md`'s "Documentation
  Layers" section, `agent-system/extensions/core/scripts/check-extension-docs.sh`'s
  `check_documentation_resolve` (Rule Y, lines 767-863), and a full directory/manifest/standards
  sweep of all 26 extensions under `agent-system/extensions/`
- Task 926's own research report and implementation summary (schema precedent, Rule Y
  validation rules, deploy-timing semantics)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The schema and validator this task declares against are **already fully landed** (task 926,
  COMPLETED): `documentation` is a resolve-ALL manifest block (`paths` required array, `relative_to`
  required `repo`|`source_store` enum, `standard` required string-or-array that must resolve to an
  existing file under the **declaring extension's own source-store directory**, `lint`/`lint_tier`
  an optional paired fields where `lint`'s basename must appear in that same extension's
  `provides.scripts`, `trigger` optional defaulting to `paths`). `check-extension-docs.sh`'s Rule Y
  already validates this schema; no further schema or lint work is needed before declaring.
- Of the six layers named at filing, **two need correction, not confirmation**: `books`' cited
  checks (`docs-stage.sh`, `book-health.sh`) are confirmed **planned-only, not yet built**
  (`agent-system/extensions/books/README.md`'s own "Landed vs. Planned" section states this
  explicitly) — declaring them as `lint` would both invent a check that does not exist and fail
  Rule Y's `provides.scripts` membership test. `git`'s PR-body layer has **no existing written
  standard** anywhere in the git extension's own source store — the body's shape is defined only
  by a code comment in `scripts/slice-series.sh`, never promoted to a context/contract document.
- The sweep of the remaining ~20 extensions surfaces **three additional real layers the filer's
  "known at filing" list missed**: `logos` (a Typst manual, with a genuinely mechanical,
  already-deployed `logos-manual-lint.sh` — the strongest candidate in the whole sweep, directly
  analogous to `typst`'s own two layers), `nvim` (a per-directory `README.md` structural
  requirement, `context/project/neovim/standards/documentation-policy.md`, with no mechanical
  check), and `approvals` (the persisted `specs/certificates/**` review-record convention, with
  no mechanical check). Two weaker candidates (`present`'s grant-proposal writing standards,
  `cslib`'s PR title/description format) are real, cited, standard-backed layers with no lint;
  they fit the same shape the task's own `git` example already licenses (a `specs/**`-adjacent
  layer with no lint) and are recommended for inclusion, flagged as the two lowest-confidence
  additions in this sweep.
- Every OTHER extension inspected (`email`, `epidemiology`, `filetypes`, `formal`, `founder`,
  `latex`, `nix`, `python`, `rust`, `slidev`, `solver`, `translation`, `typescript`, `web`) owns
  only code-style guides, domain-reference material, or data schemas — none of which is a
  documentation-for-readers deliverable in the sense this task's own six examples establish.
  `latex`'s `EXTENSION.md` explicitly disclaims content-creation/presentation-quality ownership
  ("routes to `lean4`, `formal`, or `general`... not to `latex`"), the same boundary that
  distinguishes `typst` (which explicitly does claim that ownership) from every other
  document-formatting extension — this boundary is the operative test this research applied
  throughout the sweep, and it resolves `latex` as a clean exclusion rather than an open question.
- `docs/guides/creating-extensions.md`'s current "Example: An Extension-Owned Layer with No Lint"
  is **confirmed fictional**: `context/domain/books-manual.md` and
  `context/standards/books-house-style.md` do not exist anywhere in the `books` extension. The
  task's own DONE WHEN clause ("shows one worked declaration from a real extension") is
  therefore currently unmet and must be corrected during implementation — not optional polish.
- The `verify-deploy.sh` pre-change baseline could not be captured in this research pass (DEFERRED
  by a stale `batch-gate-pending` marker under this environment's heavy concurrent-sibling load,
  the same obstacle task 926's own research hit) — carried forward as a risk for implementation.

## Context & Scope

This research confirms, per extension, which of the six "known at filing" layers are real and
correctly described, corrects the two that are not, and sweeps the remaining 20 extensions in
`agent-system/extensions/` for any additional layer meeting the same bar: a documentation
surface governed by a standard that already exists in that extension's own source store, with an
optional mechanical check that is both already built and already registered in that extension's
own `provides.scripts`. Field-level values (exact `paths` globs, `relative_to`, `standard`
path(s), `lint`/`lint_tier` pair where applicable) are worked out below so that planning can
proceed directly to the manifest edits without re-deriving them. Out of scope for this research
round: the exact diff text for `docs/guides/creating-extensions.md`'s corrected worked example
(a planning/implementation decision about which real layer to feature), and resolving the two
named gaps (`books`' missing lint, `git`'s missing standard) — both are named explicitly below as
decisions for planning, per the task's own instruction to name a gap rather than invent a filler.

## Findings

### Codebase Patterns

**1. The landed schema (task 926), read directly from `core/manifest.json` and Rule Y
(`check-extension-docs.sh` lines 767-863).** Per layer entry:
- `paths` (required, non-empty array of globs/literals).
- `relative_to` (required, `"repo"` or `"source_store"`) — governs `paths`/`trigger` only.
- `standard` (required, string or array of strings) — **every element must resolve to an existing
  file under the DECLARING extension's own source-store directory**, independent of
  `relative_to`. This is the single most consequential constraint for this task: a layer cannot
  cite another extension's standard, however topically apt (e.g. `git` cannot cite core's
  `context/contracts/scribe-prose.md` for its PR-body layer even though that document is the
  closest existing match in spirit).
- `lint`/`lint_tier` (jointly optional) — `lint` is a basename that must appear in
  `provides.scripts` (else Rule Y `fail()`s with "will never deploy, regardless of regeneration");
  `lint_tier` is `"blocking"`|`"advisory"`. A script declared-but-not-yet-deployed is an
  `advisory()`, not a `fail()` (deploy-timing split, same as Rules W/X).
- `trigger` (optional, defaults to `paths`).
- Any other key: `fail()`.

**2. `books`' cited checks are confirmed planned-only, not built.** `grep` for `docs-stage.sh`/
`book-health.sh` across the repo finds them named only in prose (manifest `external_scripts`,
README, EXTENSION.md, commands, context docs) — never as an actual file under
`agent-system/extensions/books/scripts/`. `books/README.md`'s own "Landed vs. Planned (re-verify
before relying on either)" section states explicitly: "Planned-only as of this extension's
authoring: the certifier's docs stage, the guarantee-approval script, and the book-health script
— do not assume any of the three without re-checking the live tree." Separately, both scripts are
listed under the manifest's `external_scripts` key (tools the *consuming book project* is
expected to own), not `provides.scripts` — even once built, they would never satisfy Rule Y's
"basename declared in provides.scripts" requirement the way it is currently written, because they
are not this extension's own deployed scripts. **Conclusion**: the `books` layer must be declared
WITHOUT `lint`/`lint_tier` — the task's own "a layer with no written standard is declared with the
gap named, never with an invented one" principle applies here to the *check* half, not just the
*standard* half, and the correct action is identical: name the gap, do not invent the pair.
- `paths`: `["**/books/*/book.typ"]` (the flattened layout `rules/books.md` §3 states: `book.toml`,
  `book.cert.json`, `book.typ` sit side by side in `<package-dir>/books/<name>/`).
- `relative_to`: `"repo"` (the book lives in the consuming Lake package, not in this extension's
  own source store).
- `standard`: `["rules/book-convention-record.md", "rules/books.md"]` — both exist at
  `agent-system/extensions/books/rules/`, confirmed by direct read.

**3. `typst`'s single named layer is actually TWO layers — the schema has no array-valued `lint`
field.** The task description's "checked by `chapter-quality-check.sh` and
`typst-element-lint.sh`" cannot be expressed as one layer entry (`lint` is a single basename, not
an array, unlike `standard`). Both scripts are confirmed real, deployed, and registered in
`provides.scripts` (`agent-system/extensions/typst/manifest.json`), each governed by its own
distinct standard document (`chapter-quality.md`, `semantic-element-usage.md`), so two layer keys
are correct, not a workaround:
- `typst-chapter-quality`: `paths: ["**/*.typ"]`, `relative_to: "repo"`,
  `standard: "context/project/typst/standards/chapter-quality.md"`,
  `lint: "chapter-quality-check.sh"`, `lint_tier: "blocking"`.
- `typst-element-placement`: `paths: ["**/*.typ"]`, `relative_to: "repo"`,
  `standard: "context/project/typst/standards/semantic-element-usage.md"`,
  `lint: "typst-element-lint.sh"`, `lint_tier: "blocking"`.
  (Both scripts mix BLOCKING and ADVISORY findings internally per their own standards' "Rule
  Classification" sections, but each script's own exit code already encodes the blocking
  distinction — `lint_tier: "blocking"` describes the script's exit-code contract, not "every
  finding it can report," consistent with how `check-extension-docs.sh` itself uses `fail()`
  alongside its own internal `advisory()` lane.)
- The glob is `**/*.typ` project-wide, not confined to `books/**`, confirmed from
  `typst-implementation-agent.md`'s own instructions ("run ... against every `.typ` file created
  or edited by this task") and the scripts' own `PATH...` CLI contract — there is no narrower
  fixed directory convention to cite.

**4. `lean`'s layer has no mechanical check, by design — not a gap to fill.** The full text of
`rules/authorship-attribution.md` was read: the attribution threshold ("a change EARNS an
attribution entry when it alters: a declaration['s] statement or implementation, a proof, or the
substance of a docstring... does NOT earn one when it is an import-list edit, a mechanical
rename... a lint or whitespace repair, a typo fix...") requires judging what a diff's *substance*
changed, which is not grep-checkable. No script in `lean`'s `provides.scripts` (searched for
`author`/`attribut`/`copyright`/`spdx`/`header` — no hits) exists or is named as checking this.
- `paths`: `["**/*.lean"]` (matches the rule file's own frontmatter `paths` pattern exactly).
- `relative_to`: `"repo"`.
- `standard`: `"rules/authorship-attribution.md"` (confirmed to exist at
  `agent-system/extensions/lean/rules/authorship-attribution.md`).
- No `lint`/`lint_tier` — correctly declared as judgment-only.

**5. `literature`'s sub-index layer has no mechanical pass/fail check either.** `/cite` delegates
to `skill-cite` ("(direct execution)" per the manifest and CLAUDE.md's skill-agent table), which
performs agent-judgment verification against Zotero/the literature index — it is not a
deterministic gate. The one candidate script, `cite-extract.sh` (registered in
`provides.scripts`), was read in full: it is a **citation-claim extraction** tool (nine regex
pattern families -> JSON), not a verifier of the sub-index's own correctness or completeness —
it has no pass/fail exit-code contract over the sub-index at all.
- `paths`: `["specs/literature-index.json", "specs/literature/**"]`, `relative_to: "repo"`
  (the per-repo sub-index and its converted/indexed corpus, per
  `context/project/literature/domain/literature-index.md`).
- `standard`: `"context/project/literature/domain/literature-index.md"` (confirmed to exist;
  this is the schema document for the sub-index itself).
- No `lint`/`lint_tier`.

**6. `git`'s PR-body layer has a real, confirmed path but NO existing written standard anywhere
in this extension's own source store — the clearest gap in the whole sweep.** The body file's
path is confirmed from `commands/slice.md` (`specs/.orchestration/slices/<series_id>/<id>.md`,
cited at four call sites) and from `scripts/slice-series.sh`'s `ss_write_pr_body_if_absent`
function (lines 2239-2310), which *mechanically assembles* the body (`jq` reads plus `printf`;
explicitly "no agent dispatch, no model call, no summarization," per its own header comment) from
the roadmap milestone the slice id names. That header comment IS the de facto specification of
the body's shape — but it is a code comment inside a `.sh` file, not a context/contract document,
and none of git's three declared context files (`slice-greenness-check.md`,
`slice-ci-tracker.md`, `slice-landing-modes.md`) states the body's content contract (confirmed by
targeted `grep` for `milestone`/`aim`/`gate`/`body` across all three — no hits describing content
shape). Rule Y's `standard` field is **required**, so this cannot simply be omitted the way `lint`
was omitted for `books`/`lean`/`literature` above. **This is a genuine open decision for
planning**, not a research-resolvable item: either (a) promote the existing code comment into a
short new context/contract document (a net-new file, not a rewrite of an existing standard — the
task's SCOPE bars rewriting an *existing* standard and bars a *new lint*, but is silent on
authoring a new standard document for a layer that provably has none), or (b) leave the `git`
layer undeclared pending that document's creation, revisiting the task's own instruction that
"an extension that owns none declares nothing" is not quite the right frame here (git plainly
does own this layer in substance; it merely lacks the one required citation).
- `paths`: `["specs/.orchestration/slices/**/*.md"]`, `relative_to: "repo"`.
- `standard`: **unresolved — see Risks & Mitigations and Decisions below.**

**7. `sapience`'s orientation-documents layer has a real standard (its own navigation README) and
no mechanical check.** `context/project/sapience/README.md` is itself the governing document: it
is the file that states what every file under `domain/` is for, its on-demand/never-eager-loaded
loading policy, and the index-entries invariant (`on_demand: true`, empty `load_when`) each entry
must carry — this is exactly the shape of a "standard document governing a set of files," not a
stretch citation. No sapience-owned script checks these files' content or the README's own
accuracy against them (the available scripts — `sapience-remember.sh`, `sapience-retrieve.sh`,
`verify-sapience-context-scoping.sh`, etc. — are about vault I/O and context-injection scoping,
none about documentation-content lint).
- `paths`: `["context/project/sapience/domain/**"]`, `relative_to: "source_store"` (these files
  ship with the extension itself, unlike the repo-relative layers above).
- `standard`: `"context/project/sapience/README.md"` (confirmed to exist at that path).
- No `lint`/`lint_tier`.

**8. Three additional real layers surfaced by the sweep of the remaining ~20 extensions, found
by cross-referencing each extension's `context/**/standards/*.md` and `rules/*.md` against its
own `provides.scripts`:**

- **`logos`** (strongest addition — a genuinely mechanical, already-deployed lint, directly
  analogous to `typst`'s own two layers): the Logos manual's `.typ` files
  (`rules/logos-manual.md`'s own frontmatter: `paths: ["typst/**/*.typ"]`) are governed by the
  numbered rule inventory at `context/project/logos/README.md` ("the authoritative rule
  inventory," per that file's own text and the merged CLAUDE.md's Logos Extension section), and
  checked by `scripts/logos-manual-lint.sh` — confirmed registered in `provides.scripts`, and
  its own header states it "fails if any of them finds a violation" (nine mechanical lints; not a
  report-only tool by default). Declaration: `paths: ["typst/**/*.typ"]`, `relative_to: "repo"`,
  `standard: "context/project/logos/README.md"`, `lint: "logos-manual-lint.sh"`,
  `lint_tier: "blocking"`.
- **`nvim`** (clear match, no lint): `context/project/neovim/standards/documentation-policy.md`
  requires every subdirectory of the consuming Neovim config repository to carry a structured
  `README.md` (purpose, module docs, navigation links) — this is precisely the shape of core's own
  `readme-extension-md` layer, but scoped to the *consuming repository's own* directories rather
  than to the `nvim` extension's own two files. No script in `nvim`'s `provides.scripts`
  (`nvim-context.sh` only) checks this. Declaration: `paths: ["lua/**/README.md",
  "after/**/README.md"]`, `relative_to: "repo"`,
  `standard: "context/project/neovim/standards/documentation-policy.md"`, no `lint`/`lint_tier`.
  (The exact glob is a planning-time refinement opportunity: `documentation-policy.md`'s own text
  says "Each subdirectory in the nvim configuration," which is broader than just `lua/**`/
  `after/**` — confirm against this repo's actual directory layout before finalizing.)
- **`approvals`** (clear match, no lint): `context/project/approvals/standards/
  approval-artifact-convention.md` is an explicit, decided ruling that every persisted
  `/approve --review` artifact lives at a predictable, tracked path under
  `specs/certificates/<component>/` in the *consumer repository*. `approve-paths.sh` (in
  `provides.scripts`) computes this path but does not validate an already-written review's
  conformance — it is a path-computation helper, not a checker, so no `lint`/`lint_tier` applies.
  Declaration: `paths: ["specs/certificates/**"]`, `relative_to: "repo"`,
  `standard: "context/project/approvals/standards/approval-artifact-convention.md"`.

**9. Two further real but lower-confidence candidates, both layers whose shape mirrors the
task's own `git` example (a `specs/**`-adjacent prose deliverable, standard-backed, no lint) —
recommended for inclusion but flagged as the weakest two in this sweep:**

- **`present`** (the `present:grant` sub-route): `context/project/present/standards/
  writing-standards.md` and `character-limits.md` govern grant-proposal prose; `commands/grant.md`
  confirms the output directory (`grants/${task_number}_${slug}/`, line 411). `present` has no
  `scripts/` directory at all, so no lint is possible. Declaration: `paths: ["grants/**"]`,
  `relative_to: "repo"`, `standard: ["context/project/present/standards/writing-standards.md",
  "context/project/present/standards/character-limits.md"]`.
- **`cslib`**: `context/project/cslib/standards/pr-description-format.md` (required section order
  for a CSLib PR body) and `pr-conventions.md` (title-prefix format) both govern the content of
  `commands/pr.md`'s staged `pr_desc_path="$task_dir/pr-description.md"` (confirmed at line 1054).
  `cslib` has no `scripts/` directory either. Declaration: `paths: ["specs/*/pr-description.md"]`,
  `relative_to: "repo"`, `standard: ["context/project/cslib/standards/pr-description-format.md",
  "context/project/cslib/standards/pr-conventions.md"]`.
  (`cslib`'s separate `citation-conventions.md` governs bibliographic references *inside Lean
  docstrings* — explicitly excluded by the same reasoning the task's own `lean` example states:
  "docstrings stay out of scope.")

**10. Every other extension inspected owns no documentation layer in this sense.** Checked
`email`, `epidemiology`, `filetypes`, `formal`, `founder`, `latex`, `nix`, `python`, `rust`,
`slidev`, `solver`, `translation`, `typescript`, `web` — each extension's `context/**/standards/`
and `rules/*.md` content was read or sampled and is one of: a **code-style guide** for the
language the extension targets (`lua-style-guide.md`, `nix-style-guide.md`, `mathlib-style.md`,
`typescript-style-guide.md`, `web-style-guide.md`, `performance-standards.md`,
`accessibility-standards.md`, `code-style.md`) — governing how source code is written, not a
documentation deliverable; a **domain-reference corpus** for agents (`epidemiology`'s R-workflow/
causal-inference files, `founder`'s legal/business-framework files, `solver`'s backend-selection/
SMT-pattern files) — read-on-demand research material, never itself the governed surface; or a
**data schema** for a generated/derived artifact (`translation`'s `module-map-schema.md`) rather
than reader-facing prose. The operative distinguishing test, applied consistently: does the
extension's own stated scope claim ownership of a *prose deliverable's presentation quality*, the
way `typst`'s `EXTENSION.md`/CLAUDE.md section explicitly does ("the presentation quality of that
content... chapter/manual prose review")? `latex`'s own `EXTENSION.md` is the clean negative
control: "This extension covers formatting, compilation, styling, and structural concerns for
existing document content. Content-creation work... routes to `lean4`, `formal`, or `general`...
not to `latex`" — an explicit disclaimer of the exact ownership `typst` claims. `latex`'s three
content-adjacent standards (`document-structure.md`, `notation-conventions.md`,
`custom-macros.md`) are therefore formatting/macro conventions, not a documentation layer, and
`latex` correctly declares nothing.

### Generated/Derived Companion Surfaces

- `index-entries.json` is NOT touched by this task's own edits (no new context files are added to
  any extension by this task's manifest-only declarations), so no `index-entries.json`
  regeneration is owed by the manifest edits themselves.
- `docs/guides/creating-extensions.md`'s worked example IS a companion surface this task's own
  DONE WHEN clause requires touching (see Finding below) — this is an authoring edit the task's
  own done-when names explicitly, not an incidental regeneration.
- The deployed `.claude/extensions/*/manifest.json` mirror is the standard deploy-pipeline output
  of each source-store `manifest.json` edit — not a second, independently-generated artifact
  requiring its own reconciliation step, consistent with task 926's own finding on this question.

### External Resources

No external (non-codebase) research was needed — this is a self-contained, in-repo manifest-
declaration sweep with every relevant document and script already in the source store.

## Recommendations

1. **Declare the six named layers with the corrections above**: `books` (no lint — the cited
   checks are planned-only), `typst` (as TWO layer keys, not one — `lint` is not an array field),
   `lean` (no lint), `literature` (no lint), `sapience` (standard = its own navigation README, no
   lint), and `git` **pending the standard-document decision** (see Decisions below).
2. **Add the three high-confidence sweep findings**: `logos` (with its real, deployed, blocking
   `logos-manual-lint.sh`), `nvim` (documentation-policy.md, no lint — confirm the exact glob
   against this repo's actual directory layout at plan/implementation time), and `approvals`
   (`specs/certificates/**`, no lint).
3. **Add the two lower-confidence sweep findings** (`present`'s grant-proposal standards,
   `cslib`'s PR-description/conventions pair), both no-lint, both citing real existing standards —
   recommended for inclusion on the same basis the task's own `git` example already establishes
   (a cited standard with no mechanical check is a complete, valid layer), but flagged for an
   explicit go/no-go at plan time given their comparatively indirect fit to the task's six
   original examples.
4. **Resolve `git`'s missing-standard gap before implementation can declare that layer.** Two
   concrete options, neither of which is "invent a citation": (a) author one short new context
   document (e.g. `agent-system/extensions/git/context/contracts/slice-pr-body-contract.md`)
   that promotes `ss_write_pr_body_if_absent`'s own header comment into a citable standard — a
   net-new file for a layer with no prior standard, not a rewrite of an existing one, and
   therefore consistent with the task's own SCOPE bar on rewriting *existing* standards; or
   (b) defer the `git` layer's declaration to a follow-up task once such a document exists,
   explicitly noting in this task's own summary that `git` is the one named example left
   undeclared and why. Recommendation: option (a) — the content to promote already exists
   verbatim in the code comment; the work is relocation, not authorship of new judgment.
5. **Correct `docs/guides/creating-extensions.md`'s fictional worked example** (confirmed: neither
   `context/domain/books-manual.md` nor `context/standards/books-house-style.md` exists anywhere
   in the `books` extension) to a real declaration — `logos`'s layer is the strongest candidate
   to feature (it has both a real standard AND a real, already-deployed, blocking lint, making it
   a more complete worked example than any no-lint layer would be).
6. **Capture the `verify-deploy.sh` pre-change baseline at the START of the implementation
   dispatch**, before this environment's concurrent-sibling load changes further, and record
   whatever the run reports (a clean pass, or a DEFERRED-with-reason like this research pass hit)
   rather than treating a DEFERRED outcome as a research-phase blocker — task 926 already
   established this same pattern and resolution.

## Decisions

- **`typst`'s one named layer is declared as two manifest keys** (`typst-chapter-quality`,
  `typst-element-placement`), because the schema's `lint` field is a single basename, not an
  array like `standard`, and the two scripts are genuinely independent checks against two
  independent standards.
- **`books`' `lint`/`lint_tier` pair is omitted, not filled with the planned-only scripts named at
  filing.** Declaring a not-yet-built, not-even-`provides.scripts`-eligible script as `lint` would
  both invent a check (barred by the task's own WHAT clause) and fail Rule Y outright (the
  basename would never resolve against `provides.scripts`, since `book-health.sh`/`docs-stage.sh`
  are `external_scripts`, a different manifest key entirely, owned by the consuming book project
  rather than this extension).
- **The sweep's inclusion bar is "owns a prose deliverable's presentation quality," not "has any
  standards file."** This is why `latex`, `python`, `rust`, `typescript`, `web`, `nix`, `nvim`'s
  own Lua style guide, and `formal`'s proof/notation conventions are excluded despite each having
  a `standards/` directory — those standards govern how *code* is written, or (for `formal`'s
  `literature-fidelity-policy.md`) how an agent should *reason*, not a documentation surface a
  reader consumes. `typst`'s own explicit scope-claim (CLAUDE.md's Typst Extension section) versus
  `latex`'s explicit scope-disclaimer (`EXTENSION.md`'s own words) is the clearest textual evidence
  this distinction is already recognized by the system's own design, not an invented research
  heuristic.
- **Generic structural layers (README/EXTENSION.md pair, `docs/**`, context tree, generated
  CLAUDE.md section) are NOT replicated per-extension.** Core's own five base layers document
  infrastructure `check-extension-docs.sh` already enforces uniformly across every extension
  regardless of manifest declaration (`check_readme_vs_manifest`, `check_extension_md_length`,
  Rules R/S/T, etc.); core's declaration of them is core documenting its own dog-fooding of the
  mechanism, not a template every other extension must also clone. The task's own curated
  "KNOWN LAYERS AT FILING" list — six *distinctive* layers, none of which is a generic README/
  context-tree restatement for those same six extensions — is read as confirming this
  interpretation, not as an oversight. This is flagged explicitly as an interpretive decision
  for planning to confirm or revise, since the alternative reading (every extension declares its
  own four generic layers too) is a ~20x larger scope this research did not attempt.

## Risks & Mitigations

- **Risk**: `git`'s PR-body layer has no existing standard document to cite, and Rule Y's
  `standard` field is required (not optional like `lint`). **Mitigation**: named explicitly above
  (Finding 6, Recommendation 4) as a planning-time decision with a concrete minimal remedy
  (promote the existing code comment into one short new context document) rather than silently
  omitting the layer or inventing a citation to an unrelated document.
- **Risk**: the two lower-confidence additions (`present`, `cslib`) extend the sweep's inclusion
  bar slightly past the task's six literal examples, risking scope disagreement at review time.
  **Mitigation**: both are presented separately from the three high-confidence additions, with
  their own explicit "flagged as lowest-confidence" framing, so planning can accept or defer them
  independently of the rest of this task's declarations.
- **Risk**: `nvim`'s exact `paths` glob (`lua/**/README.md`, `after/**/README.md`) is a
  reasonable first approximation of `documentation-policy.md`'s broader "each subdirectory in the
  nvim configuration" language, not a verified exact match against every directory this repo
  actually expects a README in. **Mitigation**: flagged explicitly in Finding 8 for a plan-time
  glob review against this repo's live directory layout before the manifest edit lands.
- **Risk**: `bash .claude/scripts/verify-deploy.sh` returned `DEFERRED` (exit 3, stale
  `batch-gate-pending` markers under this dispatch's heavy concurrent-sibling load) rather than a
  clean pass/fail baseline — the same obstacle task 926's own research hit. **Mitigation**:
  Recommendation 6 above; this is a known, previously-resolved-the-same-way environmental
  condition, not a new blocker specific to this task.

## Context Extension Recommendations

- **Topic**: Per-extension documentation-layer ownership boundary.
- **Gap**: there is no single context document stating the "owns a prose deliverable's
  presentation quality" test this research applied to separate `typst`/`logos`/`present` from
  `latex`/`python`/`web` — it currently exists only as two independent, extension-local
  scope-statements (`typst`'s CLAUDE.md section, `latex`'s `EXTENSION.md`) that happen to be
  textually opposite.
- **Recommendation**: once this task's declarations land and are reviewed, a small follow-up
  could promote this boundary test into `docs/guides/creating-extensions.md`'s "Documentation
  Layers" section itself, so a future extension author has an explicit test to apply rather than
  re-deriving it the way this research pass had to.

## Appendix

### Search Queries / Commands Used

- `jq -r '.provides.scripts[]?' agent-system/extensions/<ext>/manifest.json` and
  `jq '.documentation'`/`.provides` against `core`, `books`, `typst`, `lean`, `literature`, `git`,
  `sapience`, `logos`, `nvim`, `approvals`, `present`, `cslib` manifests
- `grep -rl "docs-stage\.sh\|book-health\.sh"`, `grep -rn "convention record"`,
  `grep -n "milestone\|aim\|gate\b"` (git context contracts, no content-shape hits)
- `find agent-system/extensions/<ext> -path "*/standards/*" -o -path "*/rules/*.md"` across all 26
  extension directories
- Full reads: `rules/books.md`, `rules/authorship-attribution.md`,
  `context/project/typst/standards/chapter-quality.md` and `semantic-element-usage.md` (headers),
  `context/project/sapience/README.md`, `context/project/logos/README.md` pointer,
  `rules/logos-manual.md`, `scripts/logos-manual-lint.sh` header,
  `context/project/approvals/standards/approval-artifact-convention.md`,
  `scripts/approve-paths.sh` header, `commands/slice.md` (body-file call sites),
  `scripts/slice-series.sh`'s `ss_write_pr_body_if_absent` (lines 2239-2310),
  `context/project/cslib/standards/pr-description-format.md`, `pr-conventions.md`,
  `citation-conventions.md`, `context/project/present/standards/writing-standards.md`,
  `character-limits.md`, `commands/grant.md` (output-path line), `EXTENSION.md` for `latex` and
  `typst`, `books/README.md`'s "Landed vs. Planned" section
- `timeout 60 bash .claude/scripts/verify-deploy.sh` (DEFERRED, exit 3; see Risks)

### References

- `agent-system/extensions/core/manifest.json` (`documentation` block, landed schema)
- `agent-system/extensions/core/scripts/check-extension-docs.sh` (lines 767-863, Rule Y)
- `agent-system/extensions/core/docs/guides/creating-extensions.md` (lines 1110-1239,
  "Documentation Layers" section, including the fictional worked example at lines 1192-1210)
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/reports/01_manifest_documentation_block_and_doc_layer_registry.md`
  and `.../summaries/01_manifest-documentation-block-doc-layers-summary.md`
- `agent-system/extensions/books/README.md`, `rules/books.md`, `rules/book-convention-record.md`,
  `manifest.json`
- `agent-system/extensions/typst/manifest.json`,
  `context/project/typst/standards/chapter-quality.md`, `semantic-element-usage.md`
- `agent-system/extensions/lean/rules/authorship-attribution.md`
- `agent-system/extensions/literature/context/project/literature/domain/literature-index.md`,
  `scripts/cite-extract.sh`
- `agent-system/extensions/git/commands/slice.md`, `scripts/slice-series.sh`,
  `context/contracts/slice-greenness-check.md`, `slice-ci-tracker.md`, `slice-landing-modes.md`
- `agent-system/extensions/sapience/context/project/sapience/README.md`
- `agent-system/extensions/logos/rules/logos-manual.md`,
  `context/project/logos/README.md`, `scripts/logos-manual-lint.sh`, `manifest.json`
- `agent-system/extensions/nvim/context/project/neovim/standards/documentation-policy.md`
- `agent-system/extensions/approvals/context/project/approvals/standards/approval-artifact-convention.md`,
  `scripts/approve-paths.sh`
- `agent-system/extensions/present/context/project/present/standards/writing-standards.md`,
  `character-limits.md`, `commands/grant.md`
- `agent-system/extensions/cslib/context/project/cslib/standards/pr-description-format.md`,
  `pr-conventions.md`, `citation-conventions.md`
- `agent-system/extensions/latex/EXTENSION.md`
