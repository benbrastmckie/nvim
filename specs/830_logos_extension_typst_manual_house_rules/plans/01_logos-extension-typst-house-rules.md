# Implementation Plan: Task #830

- **Task**: 830 - Create the `logos` extension at `agent-system/extensions/logos/`
- **Status**: [IMPLEMENTING]
- **Effort**: 8.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/830_logos_extension_typst_manual_house_rules/reports/01_typst-house-rules-extension-survey.md
- **Artifacts**: plans/01_logos-extension-typst-house-rules.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: 6217b5fbc

## Overview

Build a `logos` extension in this repository's extension source store that carries the house
rules for Logos manuals written in Typst, taking its own `task_type: "logos"` routed to the
`typst` extension's existing research and implementation agents (settled by the owner in cycle 1)
and declaring no agents of its own. The work is substantially a **port**: the research located a
live, already-proven two-consumer house-style system in the consumer repository
(`/home/benjamin/Projects/Sapience/logos-frontend/typst/shared/`) whose `house.typ`,
`STYLE.md` rule table, and nine-lint `check-manual.sh` plus its `controls/` fixtures already pass
against a 20-chapter and a 16-chapter manual. Those nine mechanical rules are ported into the
extension's own lint script and test suite; the genuinely new content (reserved terminology, the
seven-pass revision protocol, the numbered override statement against the `typst` extension's own
standards) is authored fresh into the extension's context files. Wiring, registration, deploy,
and both named lints close the task.

### Research Integration

The research report's six Decisions and four Recommendations drive this plan directly:

- **Port, do not re-derive** (Decision 2, Recommendation 3). Phase 2 ports
  `typst/shared/scripts/check-manual.sh`'s nine lints and `lib/prose-stream.awk`'s filter rather
  than re-implementing detection logic from the task description's rule list. The port keeps the
  live diagnostic shape (`<lint-name>: <file>:<line>: <message>`), which is why Phase 2 carries no
  dependency on Phase 1's rule numbering.
- **The routing shape is already de-risked** (Finding F7, Recommendation 2). A draft manifest
  with `dependencies: ["core","typst"]` and `research`/`implement` pointed at
  `typst-research-agent`/`typst-implementation-agent` passed both `lint-routing-wiring.sh` and
  `check-extension-docs.sh` in a scratch-tree probe, with zero routing-related finding. Phase 4
  re-confirms it against the real tree rather than treating it as an open risk.
- **New content, not portable** (Decision 3): the reserved-terminology list and the seven-pass
  revision protocol exist only in the consumer repository's archived report
  `06_writing-style-specification.md` (its R24 and its "Revision protocol" section) and must be
  authored into Phase 1's context files.
- **Per-document choices stay per-document** (Decision 5). The two live manuals disagree on gloss
  placement scope, forward-reference exemption breadth, and the one quoted-question exception.
  The extension states the shared floor and the exemption *mechanism* (`#gloss`, a named-pointer
  escape), never one manual's particular list — otherwise the port breaks a currently-passing
  consumer.
- **Stale premise corrected** (Finding F1): the consumer path in the task description
  (`hackathon-frontend`) no longer exists; the live tree is
  `/home/benjamin/Projects/Sapience/logos-frontend/`. Every port-source reference in this plan
  uses the live path.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed.

## Decisions Recorded Here (the task's "OWNER DECISIONS" obligation)

The task description's DONE WHEN requires the owner decisions to be recorded. One was settled
interactively in cycle 1; the rest are ruled on here with stated rationale, and the single
highest-leverage open one is relayed to the user as a non-blocking `user_decision`.

| # | Decision | Ruling | Rationale |
|---|----------|--------|-----------|
| D1 | Own task type vs. `typst` routing | **Own `task_type: "logos"`**, routed to `typst-research-agent` / `typst-implementation-agent` / `planner-agent` | Settled by the owner in cycle 1 (`.decisions.json`); unlocks the extension's own `hooks.verification` at gate-out |
| D2 | Exact semicolon exception | **A semicolon in running text follows a colon in the same sentence**, separating members of the list the colon opens | Both live manuals already read it this way and the `semicolons` lint already enforces exactly this; porting is zero-risk |
| D3 | The size at which a table is large | **Default: a table with more than 6 body rows, or more than 4 columns, where every cell is prose, must be prose or displayed clauses instead** — advisory-only, no mechanical check in this task | `D-O2` has no corpus behind any number (research F5); an advisory rule records the owner's intent without a lint that would fire on the two passing manuals |
| D4 | Up to two sentences on why a result holds, after the statement | **Permitted**, as running prose outside any environment, provided no sentence of it is a proof step and no `#proof` call appears | The proofs-in-appendix rule exists to keep argument out of the body; a stated reason for interest is not argument. Mechanically unchecked (the live system already declares "whether a sentence in a chapter argues for a result" out of lint scope) |
| D5 | May an introduction describe later chapters | **Yes** — the introduction is the one file exempt from `term-order`, and a forward *description* without a reference is permitted there and nowhere else | Already the live behaviour of `check-manual.sh --intro FILE`; this records it as a rule rather than an accident of the script |
| D6 | Dashes and footnotes | **Em dash permitted, unspaced, at most one per paragraph; en dash only for ranges; no footnotes** — a footnote's content belongs in a `remark` environment or in the appendix | Keeps every aside addressable by a label, which the reference rules already require |
| D7 | Repair the `typst` extension's own stale entries, or only override them (`D-O10`) | **Override only.** `standards/typst-overrides.md` names each overridden `typst` standard by this extension's own rule number; the stale `package-usage.md` pins and the missing `proposition`/`axiom` entries in `semantic-element-usage.md` / `typst-element-lint.sh` are left untouched | Repairing them widens this task's `file_scope` into a second extension's territory for work that is independently filable; the research confirmed the staleness is unchanged since the first survey, so nothing is lost by filing it separately |
| D8 | `axiom` in the decision procedure | **Default: omit it**, matching the live two-manual, 36-chapter precedent where `axiom` appears nowhere — relayed to the user as a non-blocking `user_decision` | Research Decision 4: the task description's naming of `axiom` appears inherited from report 05/06's drafting rather than from a live consumer need, but the description does name it explicitly, so the omission is surfaced rather than made silently |

A follow-up for `/fix-it` or `/task`: repair the `typst` extension's stale package pins
(`thmbox 0.1.0` → `0.3.0`, `cetz 0.3.2` → `0.3.4`, `fletcher 0.5.5` → `0.5.8`) and add
`proposition` to `typst-element-lint.sh`'s `ELEMENTS_LIST`. This plan deliberately does not do it
(D7).

## Goals & Non-Goals

**Goals**:
- A loadable `logos` extension at `agent-system/extensions/logos/` with `task_type: "logos"`,
  `dependencies: ["core","typst"]`, and no agents or skills of its own.
- One path-scoped rule file (`paths: ["typst/**/*.typ"]`) that reaches a `typst` dispatch editing
  a `.typ` file with no discovery step.
- A numbered rule inventory covering every rule the task description enumerates, each with a
  rationale, a compliant example, a non-compliant example, and its check (mechanical or
  by-the-reader).
- A lint script porting the nine already-proven mechanical checks, with a self-contained test
  suite carrying a compliant and a non-compliant case per mechanical rule.
- A `hooks.verification` lifecycle hook, now that the extension takes its own task type.
- Both named lints (`lint-routing-wiring.sh`, `check-extension-docs.sh`) green for `logos`
  against the real tree.

**Non-Goals**:
- Editing the consumer repository (`logos-frontend`) in any way, including migrating its manuals
  onto the extension or retiring `typst/shared/STYLE.md`.
- Repairing the `typst` extension's own stale package pins or element inventory (D7).
- Authoring `logos`-specific agents, skills, or commands — routing reuses `typst`'s.
- Resolving the two manuals' divergent local choices into one (research Decision 5).
- An `opencode-agents.json` / `opencode_json` merge target: `logos` provides no agents of its own,
  so the file would only duplicate `typst`'s. Fifteen of the twenty-five live extensions already
  omit it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Concurrent collision with task 888 on `engine-written-state-paths-lib.sh` and its test (both tasks register a new extension's `index-entries.json` in the same literal array, and the test hardcodes the member count) | H | H | Phase 3 re-reads both files immediately before editing, adds exactly one literal, and sets the test's expected count to the observed `jq 'length'` of the array as edited, never to a number carried from this plan |
| Ported lint diverges silently from the live consumer scripts | H | M | Phase 2's test suite carries one failing and one passing case per mechanical rule, modelled on the live `controls/` fixtures; Phase 4 cross-checks the ported lint against the live `pass-base` fixture tree |
| Tightening a ported exemption list breaks a currently-passing consumer manual | H | M | Context files state the exemption *mechanism*, never a fixed list (research Decision 5); the lint's exemption inputs stay per-invocation flags, as in the live script |
| `index-entries.json` `line_count` drift (Rule R) | M | H | Phase 3 runs `generate-context-line-counts.sh --write` rather than hand-writing counts; Phase 4 re-checks via `check-extension-docs.sh` |
| EXTENSION.md exceeds the 60-line Rule U limit while covering a large rule inventory | M | M | EXTENSION.md stays a pointer surface (routing table, rule-file name, context pointers); the inventory lives in the context tree |
| `.claude-extensions.json` is already dirty at the starting commit from an unrelated prior deploy | M | H | It is loader-written, never hand-edited, and Phase 4's commit must not stage it (the branch rule forbids staging a pre-existing dirty path) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 own strictly disjoint file
territory (`context/project/logos/**` versus `scripts/**`) and carry no ordering edge between
them, because the ported lint emits the live diagnostic shape keyed on lint name
(`semicolons`, `term-order`, ...) rather than on this extension's rule numbers; Phase 1's
`context/project/logos/README.md` owns the rule-number-to-lint-name mapping table, so the lint
never needs to know a rule number.

---

### Phase 1: Context Tree — Numbered Rule Inventory, Decision Procedure, Revision Protocol [COMPLETED]

**Goal**: Author the extension's whole `context/project/logos/` tree: a numbered rule inventory
covering every rule the task description enumerates, the exact statement-environment decision
procedure, the seven-pass revision protocol, the reserved-terminology list, and the two templates
— with each rule carrying a rationale, a compliant example, a non-compliant example, and its
check.

**Tasks**:
- [x] Read the two port sources in full before writing: `/home/benjamin/Projects/Sapience/logos-frontend/typst/shared/STYLE.md`
      (146 lines, the mechanical-rule table, label scheme, and nine-environment decision
      procedure) and `/home/benjamin/Projects/Sapience/logos-frontend/typst/shared/house.typ`
      (531 lines, the environment/macro implementations).
- [x] Read the two new-content sources in the consumer repository's archive:
      `specs/archive/019_logos_veil_manual_foundations/reports/06_writing-style-specification.md`
      (its R24 reserved-terminology list and its "Revision protocol" section) and
      `.../05_typst-assets-and-extension-survey.md` (the 85-rule catalogue). Make no edit in that
      repository.
- [x] Write `context/project/logos/README.md`: the navigation index plus the **authoritative
      numbered rule inventory table** — one row per rule (`L1`...`Ln`), each naming the rule in
      one line, its owning context file, and its check (a lint name from Phase 2, or
      `by-the-reader`). This table is the numbering authority the rule file and
      `typst-overrides.md` both cite.
- [x] Write `context/project/logos/standards/writing-style.md`: the sentence, paragraph,
      punctuation, and economy rules, including D2 (semicolon), D6 (dashes and footnotes), and
      the direct-question rule — each with rationale, a compliant example, a non-compliant
      example, and its check.
- [x] Write `context/project/logos/standards/statement-environments.md`: the exact decision
      procedure over `definition`, `notation`, `convention`, `theorem`, `proposition`,
      `corollary`, `lemma`, `example`, `remark` — ported verbatim in structure from
      `typst/shared/STYLE.md`'s seven-question procedure — plus the label-prefix table, the
      one-counter numbering, and the title requirement. Per D8 the procedure OMITS `axiom`; state
      that omission explicitly in the file with its rationale rather than leaving it silent.
- [x] Write `context/project/logos/standards/proofs-in-appendix.md`: no proof, sketch, or lemma
      outside the appendix; the `proof-placement` and `missing-proofs` checks and what they do not
      see; D4 (up to two sentences on why a result holds, as prose, never a proof step).
- [x] Write `context/project/logos/standards/ordering-and-references.md`: no technical term
      before its one defining occurrence, no forward reference of any kind, the `#gloss` and
      named-pointer escape **mechanisms** (never a fixed exemption list), the reference-through-
      label rule, and D5 (the introduction's single exemption).
- [x] Write `context/project/logos/standards/tables-and-figures.md`: D3 (no large table where
      prose or displayed clauses serve, with the stated default threshold marked advisory), the
      figure/table label prefixes, and the no-reference-before-a-figure consequence.
- [x] Write `context/project/logos/standards/manual-structure.md`: chapter/section/appendix
      hierarchy, the one-`#import`-line rule for chapter and appendix files, the main-file and
      `terms.typ` conventions.
- [x] Write `context/project/logos/standards/notation.md`: one macro per notion, the
      `// introduced: <label>` convention, shared-versus-document notation files, and the
      `notation-order` check.
- [x] Write `context/project/logos/standards/terminology.md`: the reserved-terminology list
      ('interpretation', 'signature', 'first-order', 'refer', 'model') with, for each, the sense
      the owner's review comments reserve it to, a compliant and a non-compliant example, and the
      note that the reservation is by-the-reader, not lint-checked.
- [x] Write `context/project/logos/standards/lean-citation.md`: the `#leansrc`/`#leanref` forms,
      the `correspondence.typ` table convention, and the `lean-names` resolution check.
- [x] Write `context/project/logos/standards/revision-protocol.md`: the seven-pass revision
      protocol, one section per pass, each naming what the pass reads, what it changes, and the
      check that closes it.
- [x] Write `context/project/logos/standards/typst-overrides.md`: state **by this extension's own
      rule number** which `typst` extension standards `logos` overrides — proofs placed after
      statements, informal previews, required chapter outlines, required summaries, and required
      exercises — citing the overridden `typst` context file for each. Per D7 this file overrides;
      it repairs nothing in `agent-system/extensions/typst/`.
- [x] Write `context/project/logos/patterns/appendix-proof-pattern.md`: the `#proof-of` pattern,
      the `prf:` label convention, and the one-proof-per-statement invariant.
- [x] Write `context/project/logos/templates/chapter-template.md` and
      `context/project/logos/templates/appendix-template.md`: copy-ready skeletons that pass every
      mechanical rule as written.
- [x] Verify the tier's own in-phase check (diff read-through confirming every changed hunk is
      prose) and the gate subset named under Verification below.

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's fifteen declared paths>` covers this prose-only markdown edit, which has no executable
surface; the selector, run once over this phase's whole declared set, returns a MIXED output (the
`__FULL_SWEEP__` sentinel for the fourteen rule/template files, which the sentinel rule bars from
being claimed, alongside exactly these real suites driven by the new `README.md`:
test-audit-task-proposals.sh test-check-record-versioning.sh test-check-task-references.sh
test-gate3-parallel-equivalence.sh test-gate3-strict-equivalence.sh test-gate-cache-equivalence.sh
test-index-entries-schema.sh test-lean-src-roots.sh test-lint-agent-contracts.sh
test-lint-dead-command-recommendations.sh test-lint-extension-readme-table.sh
test-manifest-scripts-sync.sh test-milestone-review-handoff.sh test-orchestrate-batch-admit.sh
test-plan-file-scope-harvest.sh test-record-version-patterns.sh test-script-inventory.sh
test-slice-ci-tracker.sh test-slice-gate-forecast.sh test-slice-greenness.sh test-slice-series.sh
test-solver-offload-provider-seam.sh test-validate-state.sh).

**Scope Hypothesis**: fifteen context files as enumerated in `Files to modify`, and a rule
inventory on the order of 60-85 numbered rules (report 06 specifies sixty; report 05 catalogues
eighty-five with overlap). Confirm at implementation time by counting the rules actually
enumerated across the finished files against the `README.md` inventory table — the table and the
files must agree exactly, and the table is the authority if they do not.

**Files to modify**:
- `agent-system/extensions/logos/context/project/logos/README.md` - navigation index plus the
  authoritative numbered rule inventory table
- `agent-system/extensions/logos/context/project/logos/standards/writing-style.md` - sentence,
  paragraph, punctuation, economy rules
- `agent-system/extensions/logos/context/project/logos/standards/statement-environments.md` - the
  exact decision procedure and label scheme
- `agent-system/extensions/logos/context/project/logos/standards/proofs-in-appendix.md` - proofs,
  sketches, lemmas confined to the appendix
- `agent-system/extensions/logos/context/project/logos/standards/ordering-and-references.md` -
  term order, forward references, escape mechanisms
- `agent-system/extensions/logos/context/project/logos/standards/tables-and-figures.md` - table
  size, figure and table conventions
- `agent-system/extensions/logos/context/project/logos/standards/manual-structure.md` - chapter,
  section, appendix structure
- `agent-system/extensions/logos/context/project/logos/standards/notation.md` - notation macros
  and their introduction order
- `agent-system/extensions/logos/context/project/logos/standards/terminology.md` - the reserved
  terminology list
- `agent-system/extensions/logos/context/project/logos/standards/lean-citation.md` - Lean pointer
  and correspondence-table conventions
- `agent-system/extensions/logos/context/project/logos/standards/revision-protocol.md` - the
  seven-pass revision protocol
- `agent-system/extensions/logos/context/project/logos/standards/typst-overrides.md` - the
  overridden typst standards, named by this extension's own rule number
- `agent-system/extensions/logos/context/project/logos/patterns/appendix-proof-pattern.md` - the
  appendix proof pattern
- `agent-system/extensions/logos/context/project/logos/templates/chapter-template.md` - chapter
  skeleton
- `agent-system/extensions/logos/context/project/logos/templates/appendix-template.md` - appendix
  skeleton

**Verification**:
- Every file exists and is non-empty; the diff read-through confirms every hunk is prose.
- Every rule named in the task description's "RULES TO ENCODE" paragraph has a row in
  `README.md`'s inventory table, and every row names a rationale-bearing section in its owning
  file.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the fifteen paths above>`
  completes with no new failure.
- Gate subset for the unmapped markdown members (sub-case (b)): `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  — run from this repository's own root, which is simultaneously the deploy consumer and the
  source store, so neither gate skips.

---

### Phase 2: Lint Script, Test Suite, and Verification Hook [COMPLETED]

**Goal**: Port the nine already-proven mechanical checks into the extension's own lint script,
give it a self-contained test suite with a compliant and a non-compliant case per mechanical
rule, and add the `hooks.verification` lifecycle hook the extension's own task type unlocks.

**Tasks**:
- [x] Read the port sources in full:
      `/home/benjamin/Projects/Sapience/logos-frontend/typst/shared/scripts/check-manual.sh`
      (598 lines, the nine lints), `.../scripts/lib/prose-stream.awk` (110 lines, the
      running-text filter that excludes headings, mathematics, raw text, and code calls), and
      `.../scripts/lint.typ` (51 lines, the compiled-document query helper). Read the
      `controls/` fixture tree's `expect` files to learn each lint's exact diagnostic shape.
      Make no edit in that repository.
- [x] Write `scripts/logos-manual-lint.sh`: the nine ported lints — `imports`, `semicolons`,
      `proof-placement`, `lean-names`, `term-order`, `notation-order`, `forward-refs`,
      `missing-proofs`, `term-registry` — preserving the live diagnostic shape
      (`<lint-name>: <file>:<line>: <message>`) and the live per-invocation flags
      (`--doc NAME`, `--root DIR`, `--main FILE`, `--lean-root DIR`, `--intro FILE`,
      `--only LIST`, `--report`). Exemption inputs stay flags, never a hardcoded list
      (research Decision 5).
- [x] Fold `prose-stream.awk`'s running-text filter into the script (a here-doc'd `awk` program
      or a sibling under `scripts/lib/`), so the extension's lint has no dependency on the
      consumer repository. *(completed: shipped as `scripts/lib/logos-prose-stream.awk`;
      additionally ported the consumer's `lint.typ` compiled-document query harness as
      `scripts/lib/logos-lint-harness.typ` and the consumer's `lean-source.awk`/
      `lean-decl-index.awk` pair as a single self-contained `scripts/lib/logos-lean-index.awk`
      -- neither named explicitly in this task list but required for the three
      compile-dependent lints and `lean-names` to have no consumer-repository dependency
      either; see progress/phase-2-progress.json's deviations array)*
- [x] Degrade cleanly where a dependency is absent: a lint needing a compiled document or a Lean
      root reports SKIP with its reason and does not fail, so the hook is usable in a repository
      that has neither.
- [x] Write `scripts/tests/test-logos-manual-lint.sh`: a Class B PASSED/FAILED-counter harness
      (`set -uo pipefail`) building every fixture inline via heredocs into a `mktemp -d` workdir
      with a `trap ... EXIT` cleanup, modelled structurally on
      `agent-system/extensions/typst/scripts/tests/test-typst-element-lint.sh`. One passing and
      one failing case per mechanical lint, each asserting both the exit code and the expected
      diagnostic substring. No dependency on the consumer repository or on any real `specs/` tree.
- [x] Write `scripts/logos-verify.sh`: the `hooks.verification` entry point. It locates the
      repository's Typst document directories, runs `logos-manual-lint.sh` over each, and reports
      per-document counts; it exits non-zero only on a real lint failure, and reports a clean
      no-op (exit 0) in a repository with no `typst/` tree.
- [x] Make all three scripts executable (`chmod +x`).
- [x] Run the new suite directly and confirm it is green.

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's three declared script paths>` — the selector, run once over this phase's
whole declared set, returns `__FULL_SWEEP__` and nothing else (every path unmapped, because
`logos` is not yet a loaded extension and its own suite is therefore outside the source-store
union), so no existing suite covers these files and none is claimed here; the covering check is
this phase's own new suite, run directly from its source-store path — see the Verification block
below for the exact invocation — which exercises every branch of the only new executable surface
this phase adds.

**Scope Hypothesis**: three scripts, and nine mechanical lints with eighteen test cases (one
compliant, one non-compliant each). Confirm at implementation time by counting the lints the
ported script actually implements against the nine rows of `typst/shared/STYLE.md`'s rule table
read at HEAD of the consumer repository, and by counting the suite's reported case total.

**Files to modify**:
- `agent-system/extensions/logos/scripts/logos-manual-lint.sh` - the nine ported mechanical lints
- `agent-system/extensions/logos/scripts/tests/test-logos-manual-lint.sh` - one compliant and one
  non-compliant case per mechanical lint, fixtures built inline
- `agent-system/extensions/logos/scripts/logos-verify.sh` - the `hooks.verification` entry point

**Verification**:
- `bash agent-system/extensions/logos/scripts/tests/test-logos-manual-lint.sh` reports
  `0 failed` with at least two cases per mechanical lint.
- `bash -n` parses all three scripts; all three are executable.
- `bash agent-system/extensions/logos/scripts/logos-verify.sh` exits 0 in this repository (which
  has no `typst/` tree) with an explicit no-op message.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the three paths above>` completes
  with no new failure.

---

### Phase 3: Manifest, Rule File, Docs, and Registration [COMPLETED]

**Goal**: Wire the extension: the manifest with its validated routing shape, the path-scoped rule
file, `EXTENSION.md`, `README.md`, the row in `agent-system/extensions/README.md`,
`index-entries.json` with accurate line counts, and the new-extension literal in
`engine-written-state-paths-lib.sh`.

**Tasks**:
- [x] Write `manifest.json`: `name: "logos"`, `version: "1.0.0"`, `task_type: "logos"`,
      `dependencies: ["core", "typst"]`; `provides.agents: []`, `provides.skills: []`,
      `provides.commands: []`, `provides.rules: ["logos-manual.md"]`,
      `provides.context: ["project/logos"]`, `provides.scripts` listing all three Phase 2 scripts
      explicitly (including the `tests/` suite — `provides.scripts` is hand-maintained and a
      missing entry is invisible locally), `provides.hooks: []`;
      `routing_agents` = `{research: {logos: "typst-research-agent"}, plan: {logos:
      "planner-agent"}, implement: {logos: "typst-implementation-agent"}}`; a top-level
      `hooks: {verification: "scripts/logos-verify.sh"}`; `keyword_overrides.logos` with the
      Logos-manual keyword set; `merge_targets` with `claudemd`
      (`section_id: "extension_logos"`) and `index` only — no `opencode_json`.
- [x] Write `rules/logos-manual.md` with YAML frontmatter `paths: ["typst/**/*.typ"]` and a
      condensed, numbered restatement of Phase 1's inventory, each entry pointing at its owning
      context file. This is the only channel that reaches a `typst` dispatch without a discovery
      step, so it must be self-sufficient for the rules an agent must not break while editing.
- [x] Write `EXTENSION.md` as a pointer surface under the 60-line Rule U limit: the task-type
      routing table, the rule file's name and glob, and the context pointers. Confirm with
      `wc -l` before moving on.
- [x] Write `README.md`: purpose, the rule inventory's location, the lint and hook entry points,
      the `typst` dependency and why the routing points at another extension's agents, and the
      per-document-`STYLE.md` boundary (research Decision 5). Mention every declared script by
      basename — `check-extension-docs.sh` checks declared observers against README mentions.
- [x] Add the `logos` row to `agent-system/extensions/README.md`'s "Available Extensions" table,
      in the position the existing `typst` row's neighbourhood suggests, with the `[README](logos/README.md)`
      docs link in the established shape.
- [x] Write `index-entries.json` with one entry per Phase 1 context file: canonical `project/logos/...`
      paths (never a `.claude/` or `context/` prefix), `domain: "project"`,
      `subdomain: "logos"`, a `summary`, a `line_count`, and `load_when` using only the allowed
      keys (`agents`, `commands`, `task_types`, `always`). Set `load_when.task_types` to
      `["logos", "typst"]` and `load_when.agents` to the two `typst` agents. Do NOT add
      `planner-agent` to any entry's `load_when.agents` — the adaptive query ORs its dimensions,
      so naming the shared planner would load this domain's content into every other domain's
      plan dispatch.
- [x] Fill `line_count` by running
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, never
      by hand.
- [x] **Immediately before editing, re-read both of the following** (task 888 is making the
      identical registration for `translation` on this same working tree this same cycle):
      `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` and
      `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh`.
- [x] Add exactly one literal, `"agent-system/extensions/logos/index-entries.json"`, to
      `engine_written_state_paths()`'s array in alphabetical position (between `literature` and
      `nix`), changing no other member.
- [x] Update the test's hardcoded expected member count (28 at the starting commit) to the
      **observed** length of the array as it stands after the edit —
      `bash -c 'source agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh; engine_written_state_paths | jq "length"'`
      — never to a number carried from this plan. If 888 has already landed its own literal, the
      observed length will be 30, not 29.
- [x] Review the one registered context note whose content this phase touches: `logos`'s own
      `index-entries.json` `summary` fields are authored here together with the context files, and
      `agent-system/extensions/README.md`'s new row is this extension's registration description.
      Reach and record a stated conclusion that each `summary` matches the file it describes,
      rather than assuming it.

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Tier Justification**: `engine_written_state_paths()` is global config read by every
status-changing commit path in the system — the cross-cutting surface no cheaper tier covers —
and the selector, run once over this phase's whole declared set, returns a mixed output of the
sentinel alongside sixty-eight real suites, effectively the entire Gate 8 battery, so narrowing
would buy nothing here.

**Scope Hypothesis**: eight files, and an `index-entries.json` whose entry count equals Phase 1's
context-file count (hypothesised at fifteen). Confirm at implementation time by comparing
`jq '.entries | length' agent-system/extensions/logos/index-entries.json` against
`find agent-system/extensions/logos/context -type f -name '*.md' | wc -l`; the two must be equal,
because `index-entries.json` is a wholesale-directory convention.

**Files to modify**:
- `agent-system/extensions/logos/manifest.json` - name, task type, dependencies, provides,
  routing, hooks, keyword overrides, merge targets
- `agent-system/extensions/logos/rules/logos-manual.md` - the path-scoped rule file
  (`paths: ["typst/**/*.typ"]`)
- `agent-system/extensions/logos/EXTENSION.md` - CLAUDE.md merge source, under 60 lines
- `agent-system/extensions/logos/README.md` - extension documentation
- `agent-system/extensions/logos/index-entries.json` - one context-index entry per Phase 1 file
- `agent-system/extensions/README.md` - the `logos` row in the Available Extensions table
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - one new literal
  registering `logos/index-entries.json` (SHARED with task 888 this cycle; re-read first)
- `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` - expected
  member count updated to the observed array length (SHARED with task 888 this cycle; re-read
  first)

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-routing-wiring.sh` reports **0 failures**
  and a passed count of at least 267 — the measured baseline at starting commit `6217b5fbc` was
  267 passed / 0 failed, so this criterion is absolute on failures and monotone on passes.
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports `logos  PASS`, and
  the overall issue count does not exceed the measured baseline of **2 issues** at starting commit
  `6217b5fbc` — both of which belong to task 888's in-flight `translation` extension and are not
  this task's to fix. The criterion is baseline-relative for exactly that reason: an absolute
  "clean pass" would be unsatisfiable here through no fault of this task.
- `wc -l agent-system/extensions/logos/EXTENSION.md` is at most 60.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-engine-written-state-paths-lib.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-context-reachability.sh`
  reports `0 failed` — all five were measured green at the starting commit, so this criterion is
  absolute.
- In-dispatch obligation for this `full` tier under `/orchestrate`: the scoped touched-path check
  `bash agent-system/extensions/core/scripts/verify-touched.sh <the eight paths above>`, plus an
  explicit deferral of the complete gate set to the orchestration close (the once-per-invocation
  batch gate stage). This phase does not run an independent full battery.

---

### Phase 4: Load, Deploy, and Confirm the Rule Reaches a Typst Dispatch [COMPLETED]

**Goal**: Load the extension into this repository, regenerate the deployed tree, and confirm end
to end that the extension loads, both named lints pass, the lint suite is green from its deployed
location, and the rule file reaches a `typst` dispatch editing a `.typ` file.

**Tasks**:
- [x] Load `logos` via `bash .claude/scripts/deploy-headless.sh` (or the extension picker),
      confirming `typst` is auto-loaded as a declared dependency if it is not already loaded.
- [x] Confirm the deploy landed every declared file: `.claude/rules/logos-manual.md`,
      `.claude/scripts/logos-manual-lint.sh`, `.claude/scripts/logos-verify.sh`,
      `.claude/scripts/tests/test-logos-manual-lint.sh`, and
      `.claude/context/project/logos/**` — a missing script is the signature of a missing
      `provides.scripts` entry, which is invisible before a deploy.
- [x] Confirm the merge targets took: an `extension_logos` section in `.claude/CLAUDE.md`, and
      every `logos` entry present in `.claude/context/index.json`.
- [x] Re-run `lint-routing-wiring.sh` and `check-extension-docs.sh` against the real (not
      scratch-copied) tree, closing out research Recommendation 2.
- [x] Confirm the rule file reaches a `typst` dispatch: verify the deployed
      `.claude/rules/logos-manual.md` carries the `paths: ["typst/**/*.typ"]` frontmatter the
      harness auto-loads on, and that the rule is reachable with no discovery step (it is not
      listed in CLAUDE.md's curated Rules References subset, which is a curated subset and not
      the sole loading path).
- [x] Cross-check the ported lint against the live consumer fixtures: run the deployed
      `logos-manual-lint.sh` over
      `/home/benjamin/Projects/Sapience/logos-frontend/typst/shared/scripts/controls/pass-base/`
      and over at least two `fail-*` fixtures, read-only, and confirm the pass/fail verdicts match
      each fixture's own `expect` file. Make no edit in that repository.
- [x] Record the owner decisions table of this plan into the task's summary at implementation
      close, satisfying the task description's "the owner decisions are recorded" clause.

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration (`deploy-headless.sh` or the
  picker's reload/regenerate entries), so the reserved sentinel is declared alongside the real
  paths below
- `.claude-extensions.json` - loader-written registration of the newly loaded extension. This file
  is never hand-edited, and it is already dirty at the starting commit from an unrelated prior
  deploy, so this phase's commit MUST NOT stage it

**Verification**:
- The extension loads: `jq '.extensions.logos' .claude-extensions.json` is non-null and lists the
  deployed files.
- `bash agent-system/extensions/core/scripts/lint/lint-routing-wiring.sh` reports 0 failures.
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports `logos  PASS` with
  the overall issue count not exceeding the starting-commit baseline of 2 (both `translation`'s,
  per Phase 3's baseline note).
- `bash .claude/scripts/tests/run-all.sh --only test-logos-manual-lint.sh` reports `0 failed`
  from the deployed location — this is the first point at which the suite is reachable through
  `run-all.sh` at all, since discovery is by filesystem glob over the deployed tree.
- The deployed `.claude/rules/logos-manual.md` exists and its first non-blank lines are the
  `paths: ["typst/**/*.typ"]` frontmatter block.
- The ported lint's verdicts over the live `controls/` fixtures match each fixture's `expect`
  file.
- In-dispatch obligation for this final `full` phase under `/orchestrate`: the scoped
  touched-path check `bash .claude/scripts/verify-touched.sh` over this phase's touched paths,
  plus an explicit deferral of the complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) to the orchestration close at the
  once-per-invocation batch gate stage. The deployed-vs-source drift gate is discharged at or
  after this redeploy, never before it. Under a standalone, non-orchestrated run with no
  orchestration close to defer to, this phase runs `bash .claude/scripts/verify-deploy.sh`
  directly.

---

## Testing & Validation

- [x] `bash agent-system/extensions/logos/scripts/tests/test-logos-manual-lint.sh` — `0 failed`,
      with a compliant and a non-compliant case per mechanical rule. *(completed: 42 passed, 0
      failed)*
- [x] `bash .claude/scripts/tests/run-all.sh --only test-logos-manual-lint.sh` — green from the
      deployed location after Phase 4's redeploy. *(completed: 1 passed, 0 failed)*
- [x] `bash agent-system/extensions/core/scripts/lint/lint-routing-wiring.sh` — 0 failures,
      passes at least 267. *(completed with a caveat: 275 passed (>= 267); overall 2 failures
      remain, both belonging to task 888's concurrent, in-flight translation extension, unrelated
      to this task -- logos's own 5 routing checks all PASS; see the summary's Verification
      section)*
- [x] `bash agent-system/extensions/core/scripts/check-extension-docs.sh` — `logos  PASS`, overall
      issue count at most the starting-commit baseline of 2. *(completed with a caveat: `logos
      PASS` as required; overall count is 3 at close, all three belonging to task 888's
      translation extension -- the plan's carried baseline of 2 had already drifted to 3 for that
      extension by Phase 1, independent of this task; see the summary's Verification section)*
- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-engine-written-state-paths-lib.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-context-reachability.sh`
      — `0 failed`. *(completed: 5 passed, 0 failed, verified against the source store with
      `CORE_TEST_SUBJECT_MODE=source-store` before Phase 4's redeploy and against the deployed
      copy after)*
- [x] `wc -l agent-system/extensions/logos/EXTENSION.md` — at most 60. *(completed: 38 lines)*
- [x] The ported lint's verdicts over the live consumer `controls/` fixtures match each fixture's
      `expect` file. *(completed: pass-base plus four fail-* cases, every diagnostic line
      matched exactly)*
- [x] Complete gate set (`bash .claude/scripts/verify-deploy.sh`) — deferred to the orchestration
      close, owed once per invocation, never forgiven. *(deferred as declared; not run
      independently in this dispatch per the Batch Gate Deferral directive)*

## Artifacts & Outputs

- `agent-system/extensions/logos/` — the new extension: `manifest.json`, `EXTENSION.md`,
  `README.md`, `index-entries.json`, `rules/logos-manual.md`, fifteen files under
  `context/project/logos/`, and three scripts under `scripts/`.
- An updated `agent-system/extensions/README.md` (the `logos` row) and an updated
  `engine-written-state-paths-lib.sh` plus its test.
- A deployed `.claude/` tree carrying the rule, the scripts, the context, and the
  `extension_logos` CLAUDE.md section.
- This plan's Decisions table, carried into the implementation summary as the task's record of
  the owner decisions.

## Rollback/Contingency

- The extension is additive: unloading it via the extension picker (or
  `deploy-headless.sh` without `logos` in `.claude-extensions.json`) removes every deployed file
  and reverses both merge targets, leaving `typst` and core untouched.
- The two shared core files are the only edits outside the new extension's own directory. If
  either collides with task 888's concurrent edit, resolve by keeping BOTH literals (the array is
  a union, not an either/or) and setting the test's count to the observed array length.
- If a phase fails mid-way, take a defensive checkpoint with
  `bash .claude/scripts/git-snapshot.sh 830 --no-revert` — never the default reverting form, and
  never while a sibling task is mid-edit on this shared tree.
- The consumer repository is read-only throughout. No rollback there is possible or needed.
