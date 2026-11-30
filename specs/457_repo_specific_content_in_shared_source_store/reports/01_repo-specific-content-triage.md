# Research Report: Repo-Specific Content in the Shared Source Store

**Task**: 457 - Repo-specific content in shared source store
**Started**: 2026-11-30T20:30:00Z
**Completed**: 2026-11-30T21:10:00Z
**Effort**: medium
**Dependencies**: None (adjacent records 401/390/391 explicitly not blocking)
**Sources/Inputs**:
- Codebase: `git ls-files agent-system/` sweep, direct file reads, `.claude-extensions.json`,
  `index-entries.json` for the `formal` and `lean` extensions
- `/home/benjamin/Projects/BimodalLogic/.syncprotect` (read-only, for Route A precedent)
**Artifacts**:
- This report: `specs/457_repo_specific_content_in_shared_source_store/reports/01_repo-specific-content-triage.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- The three originally-named substantive files, and the fourth 1-hit file, are unchanged since
  filing (hit counts confirmed identical by direct re-measurement). The route decision was not
  pre-made by this research pass; grounds are stated per file below.
- **Recommended routes**: `frame-constraint-landscape.md` and `ztime-no-finite-carrier-fmp.md` →
  **Route A (relocate)**; `sentence-translation-contract.md` and the newly-discovered
  `plan-authoring-gate-collisions.md` → **Route B (de-specialize)**; `ladder-counter-observables.md`
  and the newly-discovered `lean4.md` hit → **Route B, trivial** (single citation, not
  load-bearing).
- **New finding beyond the dispatch's four-file list**: `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
  (6 hits) carries the same class of coupling as the three substantive files — it is a lean4
  domain-pattern file (surfaced as a context pointer in `.claude/CLAUDE.md`'s Lean 4 Extension
  section) whose concrete script names (`check-module-invariants.sh`, `typst-sync-check.sh`,
  `check-metalogic-cycles.sh`) and paths (`FormalSystem/Metalogic/README.md`,
  `FormalSystem/Examples/TemporalStructures.lean`) do not exist for a non-BimodalLogic lean
  consumer. It was not in the dispatch's named inventory (filed 2026-11-02) and must be triaged
  alongside the three if acceptance criterion 3 (the whole-sweep grep) is to pass cleanly.
- **The inventory has drifted since filing** (28 days, HEAD `86b8fc759` → `bda545db2`): the
  tracked-file sweep now returns 30 files, not 24. Seven files are new since filing; one
  (`test-roadmap-generation.sh`, 1 hit at filing) has already dropped to zero hits and needs no
  further action. All details below.
- `ztime-no-finite-carrier-fmp.md` carries an independent, unrelated defect — two citations of
  BimodalLogic's own `specs/703_.../` and `specs/706_.../` task-numbered report paths — a
  violation of `no-task-references-in-deliverables.md` once the file ships in the shared store.
  This is outside this record's five-identifier scope; it is flagged in Risks & Mitigations, not
  fixed here.
- **Scope clarification needed for Route A**: this task's edit target is the source store only.
  "Relocate" inside this record's scope can only mean *remove the file from the shared store* (and
  its `index-entries.json` row); whether/how BimodalLogic preserves the content locally is that
  repository's own concern, already covered by its frozen-record tracker per this record's
  provenance note — not a write this dispatch, or any future dispatch in this task space, should
  perform against `~/Projects/BimodalLogic`.

## Context & Scope

Scope: the four files named in the dispatch, re-verified against the live tree at HEAD
`bda545db2` (2026-11-30), plus a fresh full sweep of the same five-identifier pattern
(`FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage`) over `git ls-files
agent-system/` to catch drift since the 2026-11-02 filing, per the dispatch's own standing
instruction to re-verify every path/line/count before citing it again. Out of scope (per the
dispatch): building a detection gate (explicitly declined), and the three adjacent open records
(401/390/391), none of which address content coupling.

This is a research pass: it records route recommendations and grounds, but does not itself edit
`agent-system/**` or redeploy. The per-file edits, the `index-entries.json` updates, and the
`deploy-headless.sh` redeploy to `landed_verify_clean` belong to this task's plan/implementation
phase.

## Findings

### Re-verification of the four named files (all confirmed unchanged)

| File | Hits (filing) | Hits (now) | Lines | Status |
|---|---|---|---|---|
| `formal/.../frame-constraint-landscape.md` | 37 | 37 | 241 | unchanged |
| `formal/.../ztime-no-finite-carrier-fmp.md` | 26 | 26 | 397 | unchanged |
| `lean/.../sentence-translation-contract.md` | 17 | 17 | 210 | unchanged |
| `lean/.../ladder-counter-observables.md` | 1 | 1 | 338 | unchanged |

`git status --porcelain -- agent-system/` is now clean (the dirty-at-filing note in the dispatch
is stale; nothing in `agent-system/` is currently uncommitted).

### Full sweep drift since filing

Search pattern (verbatim): `grep -lE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'`
over `git ls-files agent-system/`. Second, differently-shaped cross-check pattern: the
case-insensitive form of the same literal alternation — identical 30-file result, confirming no
casing variant was missed. A third, structurally different pattern (hyphen/underscore-joined
forms: `bimodal[_-]logic`, `proof[_-]checker`, etc.) surfaced exactly one hit outside the 30,
`agent-system/extensions/latex/context/project/latex/standards/custom-macros.md` (lines 42, 53,
119: `\newcommand{\verifier}{Proof-Checker}`), confirmed to be an unrelated generic LaTeX
macro-naming example, not a leak of this coupling class — it does not reference the Lean tree,
any specific declaration, or any of the four named consumer-repo nouns. This enumeration is
therefore cross-checked by two independently-shaped patterns, not merely asserted.

Current count: **30 tracked files**, up from the 24 recorded at filing. Changes:

- **Resolved since filing** (no longer matches): `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh`
  (was 1 hit at filing; 0 now). No action needed.
- **New since filing** (7 files not in the original inventory):
  - `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md` (6 hits) — **substantive, see below**.
  - `agent-system/extensions/lean/rules/lean4.md` (1 hit) — **trivial, see below**.
  - `agent-system/extensions/core/context/patterns/external-process-wait.md` (1 hit, line 101) —
    names "a consumer repository named `BimodalLogic`" as the provenance of a since-refuted
    stall-diagnosis hypothesis. Same class as the dispatch's already-accepted
    `validate-state.sh` category ("measurement provenance in comments"). No action needed.
  - `agent-system/extensions/core/context/standards/repo-level-declarations.md` (1 hit, line 102) —
    `FormalSystem/**/*.lean` used as an illustrative glob-matching example, directly analogous to
    the dispatch's already-accepted `territory.md` category ("illustrative file_scope example").
    No action needed.
  - `agent-system/extensions/core/scripts/lint/collapsed-blocks/literature-organization-complete-entry-literature-agent.txt` (2 hits) —
    a generated verbatim-fragment snapshot (owned by task 431's gate-enforced-duplication record,
    which claims `__WHOLE_TREE__` as a concurrent sibling this same cycle; see Territory) that
    byte-mirrors `literature-organization.md`'s own already-accepted "Brastmckie_2024_BimodalLogic"
    illustrative filename example. Inherits that file's classification; not independently
    coupled, and not a file this record should touch given the sibling's whole-tree claim.
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` (2 hits) and
    `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` (9 hits) — both
    use `"FormalSystem"` as a stand-in `input_corpus` value in a `lean-build` project-gate test
    fixture, directly analogous to the dispatch's already-accepted
    `test-lean-src-roots.sh` category ("the fixture's whole purpose is to exercise that shape").
    No action needed.
- **Unchanged counts, re-confirmed content** (count matched filing exactly, spot-checked where
  the dispatch's note implied a prior assumption rather than a confirmed read):
  `literature-rebuild-mode.md` (3), `test-orchestrate-cycle-plan.sh` (3),
  `test-orchestrate-batch-admit.sh` (2), `mcp-server-ownership.md` (2),
  `batch-orchestration-guardrails.md` (2), `check-extension-docs.sh` (1),
  `backfill-file-scope.sh` (1), `hard-mode-routing.md` (1), `anti-analysis.md` (1),
  `literature-audit.sh` (1), `validate-state.sh` (4), `territory.md` (2),
  `notation-conventions.md` (1), `literature-organization.md` (8),
  `test-lean-src-roots.sh` (11, legitimate fixture), `known-consumer-repos.json` (2, legitimate
  registry).
- **Count changed but classification holds**: `literature-agent.md` dropped from 4 hits to 2;
  both remaining hits are the same "Brastmckie_2024_BimodalLogic" illustrative directory-example
  class already accepted for `literature-organization.md`.
- **Grew but classification holds**: `test-plan-file-scope-harvest.sh` grew from 36 to 49 hits;
  spot-checked a sample of the new hits — all are inside `$FAKE_REPO_*` fixture construction in
  the harvest script's own test, the same "mirrors the script's comments" class already accepted,
  and its disposition continues to follow whatever is decided for
  `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` itself (7 hits, unchanged,
  comment-only, no behavioral coupling).

### The newly-discovered substantive file: `plan-authoring-gate-collisions.md`

6 hits (lines 19, 83, 122, 137, 224, 227). This file is listed as a context pointer in
`.claude/CLAUDE.md`'s Lean 4 Extension section ("Gate collisions for plan authoring") — it ships
to, and is advertised to, every lean consumer repo exactly like the four dispatch-named files. Its
coupling is to BimodalLogic's own build/gate tooling, not merely to declaration paths:
`check-module-invariants.sh --emit-inventory`, `scripts/typst-sync-check.sh`,
`scripts/check-metalogic-cycles.sh`, `scripts/module-invariants-allowlist.txt`, and
`lake exe mk_all --lib FormalSystem` are all specific to one project's own repo-local scripts
(none of these script names appear under `agent-system/extensions/*/scripts/`). A lean consumer
without these exact scripts receives operational instructions ("run `check-metalogic-cycles.sh`",
"regenerate via `--emit-inventory`") that point at nothing in its own tree.

Unlike the three dispatch-named files, this file's own stated purpose is explicitly a
general **checklist for a Lean plan author** ("A checklist for a Lean plan author to run through
before writing a verification criterion") — the lessons it teaches (a generated-surface check can
be commit-blocking while a sibling one is deferred; an equality-assertion gate fails on surplus,
not only deficit; a repo-wide lint criterion must be a delta or touched-files scope, never a
hard-coded absolute zero; a sweep over retained-refutation paths must exclude them) are
genuinely transferable Lean-tooling wisdom, independent of which repo's scripts happen to
implement the check. The coupling is confined to the worked examples illustrating each lesson,
not to the lessons themselves.

### The newly-discovered trivial file: `lean4.md` (core lean rules)

1 hit (line 182), in the universal lean rules file applied to every `**/*.lean` across every
lean consumer. The citation — `FormalSystem/Metalogic/Expressiveness/OpenFutureElimination.lean`'s
module docstring, as "a worked instance of this trap" for a vacuous-noncomputable-`Decidable`
pattern — is a single illustrative pointer, not load-bearing to the rule itself (the rule is
stated and justified in full above the citation; the citation is a "see also"). Same shape as
`ladder-counter-observables.md`'s single hit.

### Per-file route grounds (the dispatch's own decision, not pre-made)

A single test separates the two high-hit-count substantive files from the other two: does the
file's value lie in (a) a specific mathematical result about one project's own bespoke formalism
— where the named Lean witnesses ARE the content, so de-specializing discards exactly what makes
the file trustworthy — or (b) a generalizable methodology/lesson illustrated with one project's
concrete paths as the worked example — where the paths are replaceable without loss. The two
1-hit files are decided on a separate, cost-based ground regardless of category: a single
non-load-bearing citation is always cheap to generalize.

- **`frame-constraint-landscape.md`** — category (a). The subject (task-frame constraints,
  the independence matrix, the carrier-hypothesis pattern) is BimodalLogic's own invented
  "task frame" formalism; the file's own title promises "which machine-checked witnesses pin
  each claim down," and the witnesses are specific named Lean declarations throughout 241 lines,
  not an occasional citation. Its own line 5 announcement ("Every Lean name below is fully
  qualified and lives in the ProofChecker (BimodalLogic) tree") is an honest scope declaration,
  not a fixable framing — there is no generic version of "which witness proves this specific
  claim about this specific formalism." **Recommend Route A.**
- **`ztime-no-finite-carrier-fmp.md`** — category (a), same grounds: the file exists
  specifically so one finding about ℤ-time semantics for BimodalLogic's own L/L⁺ logic is never
  re-derived a third time; every section (machine-checked source, pumping argument, published
  counterpart, sources and fidelity) is concrete grounding for one project's own result, not
  transferable methodology. **Recommend Route A.** (Carries the independent task-reference defect
  noted in Risks & Mitigations — out of scope for this record's fix.)
- **`sentence-translation-contract.md`** — category (b). Despite "Where the Lean side lives"
  hardcoding a concrete file/script table, the bulk of the file (9 of 10 sections: operator
  surface, elimination table, lossy-translation warning, the mechanical-channel pattern, scope
  caveats) is explicitly framed as a cross-repository contract between "a ModelChecker-style
  source language" and "a BimodalLogic-**style**" Lean development — a class description, not a
  proper-noun-only account — and is reusable guidance for any Lean project implementing a similar
  until/since-primitive translation layer. The concrete table is structurally separable (one
  final section) from the generic contract it documents. **Recommend Route B**: strip/replace the
  concrete path table and inline citations with placeholder naming; keep the contract guidance.
- **`plan-authoring-gate-collisions.md`** (newly discovered) — category (b), same grounds as
  `sentence-translation-contract.md`: the checklist's lessons are general: the concrete script
  names are the worked examples, not the content. **Recommend Route B**: replace concrete script
  names/paths with generic descriptions ("a module-inventory regeneration script," "your
  project's cycle-import linter," "the allowlist file for this permanent-exemption class") while
  preserving the procedural lessons (Conditions 1, 3, 4, 5, C15, C33).
- **`ladder-counter-observables.md`** — 1 hit, not load-bearing (the surrounding 338 lines are
  already parametrized abstractly over `Q`/`pend`; only the one citation names a concrete file).
  **Recommend Route B, trivial**: rephrase the one line to not hardcode the path (e.g., "lives in
  your project's ladder-model module" or drop the parenthetical).
- **`lean4.md`** (newly discovered) — 1 hit, not load-bearing (a "see also" pointer after the
  rule is already stated in full). **Recommend Route B, trivial**: generalize to "record such an
  instance in the affected module's own docstring" rather than naming one project's file.

### Route A mechanics are scoped to the shared store, not to BimodalLogic's own repo

This dispatch's edit target is `agent-system/extensions/{formal,lean}/**` only (per the
dispatch's own instruction and `source-store-deploy-boundary.md`). For a Route A file, the only
action inside this task's scope is: remove the file from the shared store (`git rm`), remove its
corresponding row from that extension's `index-entries.json`
(`formal/index-entries.json:927` for `frame-constraint-landscape.md`, `:1108` for
`ztime-no-finite-carrier-fmp.md` — both confirmed present by direct grep), and redeploy. Whether
BimodalLogic subsequently preserves the content as its own repo-local
`context/repo/` file is that repository's decision, not a write this task space should perform:
the dispatch's own provenance note states BimodalLogic's agent-system defects are already tracked
by its own frozen-record tracker, and `~/Projects/BimodalLogic/.syncprotect` already documents a
precedent for exactly this shape of split — its `rules/authorship-attribution.md` entry reads
"Repo-local authorship-attribution rule (Route A). Names specific contributors of THIS
repository, so it is deliberately not carried in the shared source store" — confirming Route A in
this ecosystem has always meant "stop shipping from the shared store," with the consumer's own
local recreation (if wanted) handled entirely on the consumer side.

### Index-entries registrations needing attention per route

- Route A files need their `index-entries.json` row removed (confirmed present:
  `formal/index-entries.json` lines 927 and 1108).
- Route B files need no `index-entries.json` change — only the file content changes in place.
  Confirmed present at `lean/index-entries.json` lines 179 (`plan-authoring-gate-collisions.md`),
  940 (`sentence-translation-contract.md`), 964 (`ladder-counter-observables.md`).

## Decisions

- This research pass does not itself relocate, de-specialize, or redeploy anything — those are
  implementation-phase actions. The route *recommendations* above, with their grounds, are this
  pass's decision-relevant output for the plan phase to adopt or override.
- The newly-discovered `plan-authoring-gate-collisions.md` and the `lean4.md` single hit are
  folded into this record's own per-file route-decision scope rather than deferred to a new task:
  both are the same class of defect this record exists to resolve (repo-specific content shipping
  from the shared store to every consumer), discovered only because the standing instruction to
  re-verify was followed; they are not a scope expansion beyond the record's stated goal.
- The seven other newly-appeared sweep hits (external-process-wait.md, repo-level-declarations.md,
  the collapsed-blocks snapshot, and the two gate-fixture test scripts) are classified into the
  dispatch's own existing "plausibly legitimate" / "explicitly legitimate" categories by direct
  analogy, not left untriaged.

## Recommendations

1. **Plan phase**: adopt Route A for `frame-constraint-landscape.md` and
   `ztime-no-finite-carrier-fmp.md` (delete from shared store + remove their
   `formal/index-entries.json` rows); adopt Route B for `sentence-translation-contract.md` and
   `plan-authoring-gate-collisions.md` (de-specialize in place, no index change); adopt Route B
   for the two trivial 1-hit files (`ladder-counter-observables.md`, `lean4.md`).
2. **Plan phase**: schedule the acceptance-criterion-3 grep
   (`grep -lE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'` over
   `git ls-files agent-system/`) as a verification step reading the live tree at implementation
   time, not this report's 30-file snapshot — the standing instruction's drift warning applies to
   the next phase just as it did to this one.
3. **Do not** attempt to write BimodalLogic's own `context/repo/` or any file under
   `~/Projects/BimodalLogic/` from this task space, even for the two Route A files — see Findings'
   "Route A mechanics" subsection.
4. **Out of scope, flag only**: the `specs/703_.../`, `specs/706_.../` task-number citations
   inside `ztime-no-finite-carrier-fmp.md` (line 4) are a `no-task-references-in-deliverables.md`
   violation independent of this record's five-identifier scope. If Route A is adopted for this
   file, the citations move out of the shared store with it and stop being this ecosystem's
   problem; if Route A is for any reason not adopted, a follow-up note (not a new task, per this
   record's own "do not grow a detection gate" instruction) should flag it to whoever next touches
   the file.

## Risks & Mitigations

- **Risk**: de-specializing `sentence-translation-contract.md` or
  `plan-authoring-gate-collisions.md` too aggressively could strip the concrete grounding that
  makes either file useful at all (the dispatch's own stated Route B cost). **Mitigation**:
  replace concrete names with generic placeholders/roles (e.g., "the source-language module",
  "a module-inventory regeneration script") rather than deleting the illustrating structure —
  keep the shape of a worked example, change only the proper nouns.
- **Risk**: a plan/implementation phase might re-run the acceptance-3 grep against this report's
  cached 30-file list rather than the live tree at its own run time, reintroducing exactly the
  staleness this report was commissioned to catch. **Mitigation**: Recommendation 2 above states
  this explicitly.
- **Risk**: `agent-system/extensions/core/scripts/lint/collapsed-blocks/literature-organization-complete-entry-literature-agent.txt`
  sits inside task 431's declared `__WHOLE_TREE__` territory claim for this same orchestrate
  cycle (see Territory in the dispatch). **Mitigation**: this record's own findings explicitly
  classify it as "no action needed" rather than proposing an edit, so no conflict is expected;
  if a future phase does need to touch it, re-check task 431's status first per the Territory
  contract.
- **Risk (independent, not this record's to fix)**: `ztime-no-finite-carrier-fmp.md` cites
  BimodalLogic's own task-numbered report paths (`specs/703_.../`, `specs/706_.../`), which is a
  `no-task-references-in-deliverables.md` violation once shipped from the shared store. See
  Recommendation 4.

## Context Extension Recommendations

- **Topic**: Route A vs. Route B decision criteria for shared-store content review.
- **Gap**: no existing context file states the "proprietary math result vs. generalizable
  methodology" test used above, or the cost-based "a single non-load-bearing citation is always
  cheap to de-specialize" shortcut for low-hit-count files. The dispatch for this record had to
  restate the two routes and their costs from scratch.
- **Recommendation**: once this record's implementation phase lands, consider folding the
  criteria used here into `context/standards/source-store-deploy-boundary-narrative.md` (which
  already documents the source-store/deploy boundary this problem is adjacent to) as a short
  "content-coupling triage" subsection — documentation only, not a mechanical gate, consistent
  with this record's own instruction not to grow a detection gate.

## Appendix

- Search queries used:
  - `git ls-files agent-system/ | xargs grep -lE 'FormalSystem|BimodalLogic|BimodalTools|ProofChecker|PlusLanguage'`
  - Case-insensitive cross-check: same alternation with `-i` (identical 30-file result)
  - Structurally different cross-check: `grep -liE 'bimodal[_-]logic|bimodal[_-]tools|proof[_-]checker|plus[_-]language|formal[_-]system'`
    (surfaced one unrelated LaTeX macro-naming example, confirmed not a leak)
  - Per-file: `grep -nE '<same alternation>' <path>` for line-level confirmation
- `.claude-extensions.json`: `lean` extension `source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/lean`; `formal` is not loaded into this
  particular deployed repo but its source_dir is the same `agent-system/extensions/formal` path
  by the same convention.
- `index-entries.json` line references confirmed by direct grep (see Findings).
