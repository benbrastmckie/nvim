# Research Report: Task #830

- **Task**: 830 - Create the `logos` extension at `agent-system/extensions/logos/`
- **Started**: 2026-12-24T00:49:00Z
- **Completed**: 2026-12-24T01:40:00Z
- **Effort**: about 50 minutes: codebase survey, two cross-repo report reads, a live
  cross-repo filesystem survey, and two constructed-fixture probes of the named lints
- **Dependencies**: None
- **Sources/Inputs**:
  - This repository (`/home/benjamin/.config/nvim`, the agent-system source store):
    `agent-system/extensions/typst/**` (manifest, `EXTENSION.md`, `context/project/typst/standards/*`,
    `scripts/typst-element-lint.sh`), `agent-system/extensions/{formal,email}/manifest.json`,
    all 24 `agent-system/extensions/*/manifest.json` files, `agent-system/extensions/core/scripts/lint/lint-routing-wiring.sh`,
    `agent-system/extensions/core/scripts/check-extension-docs.sh`,
    `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh`
  - `/home/benjamin/Projects/Sapience/logos-frontend/` (the renamed consumer repository named
    in the task description as `hackathon-frontend`; see Findings F1):
    `.claude-extensions.json`, `typst/typst.toml`, `typst/shared/{STYLE.md,house.typ,notation/shared-notation.typ,scripts/{build.sh,check-manual.sh,lint.typ,lib/prose-stream.awk,controls/**}}`,
    `typst/logos-veil-manual/{STYLE.md,README.md,terms.typ,template.typ}`,
    `typst/sapience-logos/STYLE.md`, `git log`/`git show` over `typst/` and `typst/shared/`
  - Two research reports named by the dispatch, read in full (now archived in the consumer
    repository, see Findings F1): `specs/archive/019_logos_veil_manual_foundations/reports/05_typst-assets-and-extension-survey.md`
    and `.../06_writing-style-specification.md`
  - Three further archived task artifacts in the consumer repository, read for lineage: `specs/archive/019_logos_veil_manual_foundations/summaries/08_typst-manual-scaffold-summary.md`,
    `specs/archive/029_book_shared_house_assets/reports/01_seed-shared-house-assets.md`
  - Two constructed fixtures (not committed to either repository): a draft `logos` manifest run
    against `lint-routing-wiring.sh` and `check-extension-docs.sh` from a scratch copy of this
    repository's `agent-system/extensions/` tree, at `/tmp/claude-1000/s/836196373414/scratchpad/route-test/`
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: an implementation plan for this task (`/orchestrate 830`). No obstruction
  located; the extension is buildable directly from the materials below.

## Executive Summary

- The dispatch's two named research inputs sit at a path that no longer exists: the consumer
  repository was renamed from `hackathon-frontend` to `logos-frontend` after those reports were
  written, and the reports themselves moved into that repository's `specs/archive/`. Both were
  located and read in full (Sources/Inputs above); their content is otherwise current.
- The premise that `typst/` in the consumer repository is a blank scaffold target is stale. The
  task that produced the two named reports went on, in the same session, to build the full
  scaffold (task 019's plan 07 / summary 08), and a later task (029) promoted it into a
  **shared, two-consumer house-style system** at `typst/shared/`: `house.typ` (531 lines),
  `STYLE.md`, and a nine-lint `check-manual.sh` (598 lines) with a passing/failing fixture suite
  under `scripts/controls/`. Two manuals (`logos-veil-manual/`, 20 chapters, and `sapience-logos/`,
  16 chapters) already import it and already pass it in CI-equivalent local checks (Finding F1).
- Each manual's own `STYLE.md` already states, in its own words, that the house rules belong to
  the not-yet-built `logos` extension this task creates, and that `typst/shared/STYLE.md` is
  only a stand-in until that extension is deployed (Finding F2, quoted in full). This task is
  therefore substantially a **port** of already-proven content into extension form, not a
  design-from-scratch exercise — the opposite of what the stale scaffold premise suggested.
- A constructed draft manifest routing `logos`'s research/implement ops to `typst-research-agent`/
  `typst-implementation-agent` (agents owned by a different, non-core domain extension — a shape
  no live manifest currently uses) passes both `lint-routing-wiring.sh` and
  `check-extension-docs.sh` cleanly: the only failures reported are the expected "not yet
  authored" gaps (missing `README.md`, `EXTENSION.md`, the rule file, the scripts, the context
  directory), with zero routing-related finding (Finding F7). This derisks Recommendation R10 of
  the task-019 survey (own task type, routed to the typst agents) directly, by evidence rather
  than by citation.
- Two of the task description's named rules are **not yet mechanically enforced anywhere in the
  live system**, and one element the task names for the decision procedure (`axiom`) **does not
  exist** in the live, two-consumer environment set at all (Finding F5) — these are genuine gaps
  for the plan to close, not facts the research can settle by more reading.

## Context & Scope

In scope: locating and reading the two research reports the dispatch names; surveying the
`typst` extension and the broader extension/manifest/routing machinery in this repository (the
source store this task edits, per `source-store-deploy-boundary.md`); surveying the live state
of the consumer repository's `typst/` tree to re-derive the task's premise against current
reality, as the dispatch's "Recorded Starting Position" section requires; and running the two
named lints (`lint-routing-wiring.sh`, `check-extension-docs.sh`) against a draft manifest, as
the dispatch's "OWNER DECISIONS" paragraph requires before planning.

Out of scope: writing any extension file, editing the consumer repository, and deciding the
seven-pass revision protocol's or terminology-reservation list's exact wording (these are
drafting work for the plan/implementation phases, not research).

Constraints observed: no edit was made to either repository. The draft manifest and its probe
tree live only under this session's scratchpad (`/tmp/claude-1000/s/836196373414/scratchpad/route-test/`),
which is not part of either repository's working tree.

## Findings

### F1. The task description's premise is stale: path, scaffold state, and consumer count

- The task description names `/home/benjamin/Projects/Sapience/hackathon-frontend/typst/` as
  the first consumer. That path does not exist. The directory was renamed to
  `/home/benjamin/Projects/Sapience/logos-frontend/`, confirmed by `git log` in that repository
  (most recent commits reference "task 84", "task 81" — an active, ongoing task lifecycle under
  this name, not a renamed-and-abandoned tree).
- The dispatch's own "Recorded Starting Position" section (age 11 days at run start) directed
  re-derivation of the description's premise before scoping work on it; this re-derivation
  found the premise wrong on two independent points, not just the path. First, the two named
  research reports are archived, at
  `logos-frontend/specs/archive/019_logos_veil_manual_foundations/reports/{05,06}_*.md` — read
  in full (see Sources/Inputs). Second, and materially more significant: the `typst/` directory
  those reports treated as a design target was, within the same originating task (019), built
  out in full (plan `07_typst-manual-scaffold.md`, summary `08_typst-manual-scaffold-summary.md`,
  eight phases, eight commits, "about 40 minutes of wall time"), then promoted by a follow-on
  task (029, "one set of house assets for both documents") into a shared location consumed by
  **two** manuals, not one:
  - `typst/logos-veil-manual/` — the Logos-over-Veil manual named in the task description, now
    20 chapters (`01-veil-systems.typ` through `20-rules-values.typ`) plus a 20-file appendix,
    `correspondence.typ` (Lean correspondence table), and a built PDF.
  - `typst/sapience-logos/` — a second manual, "Sapience and the Logos", 16 chapters, its own
    appendix, figures, and Python-based checker scripts, also built.
  - `typst/shared/` — the house-style tree both import: `house.typ` (document function,
    nine statement/definitional environments, the `proof-of`/`defterm`/`gloss` macros),
    `STYLE.md` (the mechanical-rule table reproduced in Finding F3), `notation/shared-notation.typ`,
    and `scripts/{build.sh,check-manual.sh,lint.typ,lib/prose-stream.awk,controls/}` — the last
    holding one passing fixture (`pass-base`) and ten failing fixtures, one per mechanical lint.
- `typst` (the agent-system extension) is confirmed still not loaded in this consumer
  repository's `.claude-extensions.json` (`literature`, `sapience`, `core`, `formal`, `git`,
  `lean` only) — this part of the task-019 survey's F7 finding still holds at current HEAD.

### F2. Both consumer manuals already name the `logos` extension as their intended authority

Each manual's own `STYLE.md` carries an explicit pointer to the extension this task creates,
stating that the shared file is a stand-in only until it is deployed. From
`typst/logos-veil-manual/STYLE.md` (its "Authority" section, quoted in full):

> "The house rules for Logos documents belong to the `logos` extension of the agent system.
> Where that extension is deployed in a repository, its standards are the authority for how a
> chapter is written, and this file and the shared one add only what is particular to these
> directories. Where it is not deployed, the rules of `typst/shared/STYLE.md` are the ones in
> force, because they are the ones the scripts check."

`typst/sapience-logos/STYLE.md` opens with the same pointer in its first paragraph ("the house
rules for Logos documents, which belong to the `logos` extension of the agent system"). Neither
file was written by this task or by the two named research reports — they predate this
dispatch and were written by the consumer repository's own task lifecycle (tasks 019/028/029 and
later). This is independent, already-committed confirmation that the consumer side of this
design already expects a port, not a fresh design.

### F3. What the live house-style system already mechanically enforces (`typst/shared/`)

`typst/shared/STYLE.md`'s own rule table, current at HEAD, lists nine lints run by
`check-manual.sh --doc NAME`:

| Lint | Rule | Maps to a task-description rule? |
|---|---|---|
| `imports` | one `#import "../template.typ": *` line per chapter/appendix file, no other `#import`/`#let`/`#set`/`#show` | not named in the task description; an existing typst-extension-adjacent discipline |
| `semicolons` | a semicolon in running text follows a colon in the same sentence | matches "No semicolon unless it follows a colon in the same sentence" |
| `proof-placement` | no `#proof` call under `chapters/`; a proof stands in `appendix/` | matches "No proof ... outside the appendix" for the formal `#proof` call only (see Finding F5) |
| `lean-names` | every `#leansrc`/`#leanref` argument, and every row of an optional `correspondence.typ`, resolves against the Lean library | not named in the task description; a consumer-specific check this extension should still carry, since both manuals use it |
| `term-order` | no spelling of a registered term precedes its `#defterm`, in include order, with a `#gloss(...)` escape hatch for a named exception | matches "No technical term before its one defining occurrence" |
| `notation-order` | every notation macro's introducing `// introduced: <label>` comment exists and precedes the macro's first use | supports the same rule, for notation rather than prose terms |
| `forward-refs` | no reference precedes its target in the compiled document, with a per-document list of exempt pointer forms | matches "No forward reference of any kind," with the exemptions as the open design point (see Finding F4) |
| `missing-proofs` | every theorem/proposition/corollary/lemma has exactly one `#proof-of` | supports the proof-in-appendix rule from the other direction |
| `term-registry` | every `terms.typ` entry has exactly one `#defterm`, and that label sits on exactly one element | supports the one-defining-occurrence design of `term-order` |

`build.sh` fails on any `typst compile` warning line, matching the task-019 survey's F4 finding
that `typst compile` has no own warnings-as-errors flag (still true: `typst compile --help`
offers no such flag in this environment's own `typst` either). `check-controls.sh` runs both
scripts over every fixture under `scripts/controls/` and compares all diagnostic lines against
a per-fixture `expect` file — this is the proven version of the "fixture per lint" design the
task-019 survey's R8 only proposed.

The environment/label scheme in `typst/shared/STYLE.md` is a near-verbatim match for the
`06_writing-style-specification.md` report's R34 decision procedure (reproduced in that report's
Decisions #5): nine environments on one counter — `definition`, `notation`, `convention`,
`theorem`, `proposition`, `corollary`, `example`, `remark`, `lemma` — chosen by the same
seven-question procedure, in the same order, with lemmas confined to the appendix. The label
prefixes (`ch:`, `sec:`, `app:`, `def:`, `not:`, `conv:`, `thm:`, `prop:`, `cor:`, `lem:`, `ex:`,
`rem:`, `fig:`/`tab:`/`eq:`, `prf:`) match the colon-separated scheme of the task-019 survey's R3
exactly, with `not:` (notation) and `conv:` (convention) added — environments R3 did not yet
carry prefixes for because report 05 had not yet reached report 06's R34 inventory.

### F4. What each manual decided locally, and where the two manuals disagree

Each manual's own `STYLE.md` records its own resolution of several items report 06 flagged as
open (`D-O1` through `D-O5`), and the two manuals do not always agree:

- **Semicolons (`D-O1`)**: both manuals read the rule the same way report 06 proposed — a
  semicolon only after a colon, separating list members.
- **Informal previews naming a term before its definition (`D-O3`)**: resolved by a shared
  mechanism, `#gloss("spelling")`, which prints the spelling as plain running text (no italics,
  no link) and is exempt from the `term-order` lint, but the two manuals license it in different
  places. `logos-veil-manual` allows it in four places (abstract, introduction, a chapter head,
  a section head); `sapience-logos` allows it in two (chapter head, section head only — it has
  no abstract and no introduction chapter).
- **Forward-reference exemptions (`D-O5`)**: `logos-veil-manual` exempts exactly two pointer
  forms (the proof-of link, the Lean pointer), matching report 06's R29 proposal precisely.
  `sapience-logos` exempts four forms through its own `#ahead(<label>)` macro (a figure/table
  lead-in, a pointer to its open-questions register, a pointer to an appendix reference table,
  and chapter-to-appendix-section pointers), a materially wider licence than report 06 proposed
  for a single document.
- **Direct questions**: `sapience-logos` permits one case report 06's R16 forbade outright —
  a directly quoted question, where the question itself is the object of study (a person's own
  words), with no other direct question permitted.

These per-document choices are explicitly local in both files (each `STYLE.md` opens by stating
it governs its own directory "and no other") and are not candidates for the extension's own
context files to pick one and discard the other; the extension's job is to state the shared
floor (Finding F3) plus the exemption *mechanism* (`#gloss`, `#ahead`-style pointer escapes),
leaving the per-document choice to each document's own `STYLE.md`, exactly as the two consumer
files already assume.

### F5. Two task-description rules, and one named element, are not yet live anywhere

- **"No large table where prose or displayed clauses serve"**: no lint in `check-manual.sh`
  measures table size, and neither manual's own `STYLE.md` records a chosen threshold. This is
  `D-O2` from report 05/06, and it remains genuinely open — no amount of further reading settles
  a number report 05 itself called "a proposal with no corpus behind it."
- **"No proof, sketch or lemma outside the appendix"**: the live `proof-placement` lint (Finding
  F3) catches only a literal `#proof` call under `chapters/`. It does not catch a `#lemma`
  environment placed in the body (there is no placement check keyed on the `lemma` keyword
  specifically), and `typst/shared/STYLE.md` says outright, in its own "what the lints do not
  see" list, that "whether a sentence in a chapter argues for a result" is left to the reader —
  only the formal `#proof` call is checked. The decision procedure (Finding F3) routes a
  body-ineligible `lemma` to the appendix by convention, not by a mechanical placement check.
- **`axiom`**: the task description asks for "an exact decision procedure for definition,
  notation, convention, **axiom**, theorem, proposition, corollary, lemma, example and remark."
  `axiom` does not appear anywhere in `typst/shared/house.typ`, `typst/shared/STYLE.md`, or
  either manual's own `STYLE.md` — not as an environment, not as a label prefix, not in either
  manual's 36 chapters of real content. Both report 05 (`F9.O6`) and report 06 (its R34
  decision procedure, its Decisions #5) also silently excluded `axiom` from the body-environment
  set — this appears to be a standing, cross-document design choice (Veil/Logos content treats
  assumptions as Lean-side declarations rather than Typst body axioms), not an oversight, but it
  directly conflicts with the task description's own enumeration and needs an explicit ruling
  rather than a silent port.
- The task description's **reserved-terminology list** ('interpretation', 'signature',
  'first-order', 'refer', 'model') and **seven-pass revision protocol** are fully specified in
  report 06 (its R24 and its "Revision protocol" section) but are not encoded anywhere in the
  live `typst/shared/` or per-manual `STYLE.md` files. These two items are genuine new-content
  deliverables for the `logos` extension's own context files — not a port job like Finding F3's
  nine lints, which already exist and only need relocating and adapting into extension form.

### F6. The `typst` extension's own state in this repository, verified at current HEAD

- `agent-system/extensions/typst/manifest.json`: `dependencies: ["core"]` only, `provides.rules:
  []` (no rule file), two agents (`typst-research-agent`, `typst-implementation-agent`),
  `routing_agents` mapping `typst` to those two plus `planner-agent` for `plan`. All as the
  task-019 survey's F6 recorded.
- `context/project/typst/standards/package-usage.md` still pins `thmbox 0.1.0`, `fletcher
  0.5.5`, `cetz 0.3.2` — stale against what both this repository's typst standard and the
  consumer's own `template.typ` (promoted from task 019's scaffold) actually pin: `thmbox 0.3.0`,
  `cetz 0.3.4`, `fletcher 0.5.8` (confirmed in the task-019 summary's "What Changed" list).
- `context/project/typst/context/project/typst/standards/semantic-element-usage.md` and
  `scripts/typst-element-lint.sh`'s `ELEMENTS_LIST` still have no `proposition` or `axiom` entry,
  exactly as the task-019 survey's F6/F8 recorded (`ELEMENTS_LIST="definition,theorem,lemma,corollary,example,proof,remark,rule-block,rule-list"`).
- This confirms `D-O10` (whether this task should repair the `typst` extension's own stale
  package-pin and element-inventory entries, versus leaving them and overriding them in `logos`)
  is still live and unresolved — neither entry has been touched since the task-019 survey was
  written.

### F7. The novel routing shape survives both named lints, verified by direct probe

The task description requires research to run `lint-routing-wiring.sh` and
`check-extension-docs.sh` against a draft manifest before planning, because routing one domain
extension's tasks to a *different*, non-core domain extension's own agents (as the task-019
survey's R10 proposes: `logos`'s `research`/`implement` ops routed to `typst-research-agent`/
`typst-implementation-agent`) has no precedent among this repository's 24 live manifests. A
sweep of every `routing_agents` value against the owning extension of every file under
`agent-system/extensions/*/agents/` confirms the "no precedent" claim still holds at current
HEAD: every cross-extension routing target in every live manifest resolves to a **core** agent
(`planner-agent`, `general-research-agent`, `general-implementation-agent`); none resolves to
another domain extension's own agent. `formal`'s and `email`'s routing to `general-*` agents
(cited by the task-019 survey as precedent) is real but is not the same shape — those are core
agents, not a peer domain extension's own.

A draft `logos/manifest.json` was constructed (dependencies `["core", "typst"]`, `routing_agents`
pointing `research`/`implement` at `typst-research-agent`/`typst-implementation-agent` and `plan`
at `planner-agent`, per the task-019 survey's R11 sketch) and placed in a scratch copy of this
repository's full `agent-system/extensions/` tree (not the live tree). Running both named lints
against it:

- `lint-routing-wiring.sh --verbose`: Check A (research/plan/implement counterpart completeness)
  passes. Check B (every routing value names an agent file that exists somewhere under
  `agent-system/extensions/*/agents/`) **passes** for all three of `logos`'s routing targets,
  including the two cross-extension ones — the check only verifies the named file exists
  anywhere in the source store, not that the declaring extension owns it. Check D (report-only,
  `general-*` targets) does not fire for `logos` at all, since neither routing target is a
  `general-*` agent — the novel shape is accepted silently, not specially flagged.
- `check-extension-docs.sh`: the only failures reported for `logos` are the expected
  not-yet-authored gaps — missing `README.md`, missing `EXTENSION.md`, the declared rule file
  (`rules/logos-manual.md`), the three declared scripts, and the declared `context/project/logos`
  directory, plus one advisory that the declared `hooks.verification` script is not yet
  deployed. **No routing-consistency finding (the script's own Rules B/C) fired for `logos` at
  all.**

Both results are exactly what Recommendation R10 needed to de-risk the "own task type, routed to
the typst agents" design before planning: the shape is genuinely novel, but neither gate rejects
it, and the only real failures are the ordinary, expected consequence of the extension's own
files not existing yet.

## Decisions

1. The task-019 survey's Recommendation R9 (task siting) is re-confirmed at current HEAD: this
   repository (`/home/benjamin/.config/nvim`) is still the correct `source_dir`-resolvable
   repository for the `logos` extension, per `source-store-deploy-boundary.md`'s Task Siting
   rule, independent of the consumer repository's rename (Finding F1).
2. The plan should treat the `typst/shared/` tree (Finding F3) as the primary source to **port**,
   not as prior art to re-derive from scratch: `house.typ`'s nine environments and their label
   scheme, `STYLE.md`'s rule table, and `check-manual.sh`/`lint.typ`/`prose-stream.awk`'s nine
   lints (plus their `controls/` fixtures) are already proven against two independent, large
   (20- and 16-chapter) manuals. Adapting proven content into extension form is materially lower
   risk than authoring the ~14-lint inventory the task-019 survey's R13 only sketched.
3. The reserved-terminology list and the seven-pass revision protocol (Finding F5, both fully
   specified in report 06) are new content this extension's context files must still supply —
   they are not already live anywhere and cannot be ported.
4. The `axiom` conflict (Finding F5) and the "big table" threshold (`D-O2`, Finding F5) are
   explicit open items for the plan to resolve with a stated assumption, not blockers to
   planning: given the live system's own two-manual, 36-chapter precedent omits `axiom`
   entirely, the default assumption should be to omit it from the `logos` extension's own
   decision procedure too, with the task description's naming of `axiom` treated as inherited
   from report 05/06's drafting rather than as a live consumer need — subject to the user's
   confirmation (see `user_decision` below).
5. Per-document choices that differ between the two live manuals (Finding F4: gloss placement
   scope, forward-reference exemption breadth, the one quoted-question exception) belong in each
   consumer's own `STYLE.md`, not in the `logos` extension's shared context files. The extension
   should state the shared floor and the exemption *mechanisms* (`#gloss`, a named-pointer
   escape macro), not pick one manual's particular configuration of either.
6. `D-O10` (whether to repair the `typst` extension's own stale package pins and missing
   `proposition`/`axiom` lint-inventory entries as part of this task) remains open, confirmed
   still live at current HEAD (Finding F6). This is a scope decision for the plan, not something
   further research resolves.

## Recommendations

1. **Plan as a port-plus-new-content task**, phased by dependency order: (a) relocate/adapt
   `typst/shared/house.typ`, `STYLE.md`'s rule table, and the nine `check-manual.sh` lints plus
   their `prose-stream.awk` filter and `controls/` fixtures into `agent-system/extensions/logos/`
   context files, a rule file (`paths: ["typst/**/*.typ"]`), and a lint script with its own test
   suite under `scripts/tests/`; (b) author the genuinely new content (reserved terminology,
   seven-pass revision protocol, the table-size threshold once decided, the `axiom` ruling once
   decided) directly into the context files; (c) wire the manifest (`dependencies: ["core",
   "typst"]`, the routing shape validated in Finding F7, `keyword_overrides`), `EXTENSION.md`,
   `README.md`, `index-entries.json` plus its `engine-written-state-paths-lib.sh` registration,
   and the `agent-system/extensions/README.md` row; (d) re-run `lint-routing-wiring.sh` and
   `check-extension-docs.sh` against the real (not scratch-copied) tree as a verification gate.
2. **Carry the Finding F7 probe result into the plan directly** rather than re-running it from
   scratch: the routing shape is validated; the plan's own verification phase should re-confirm
   it against the finished manifest rather than treat it as still an open risk.
3. **Do not re-derive the nine lints' detection logic from the task description's rule list.**
   Map each task-description rule to its existing `typst/shared/scripts/check-manual.sh`
   implementation (Finding F3's table) and port the implementation, adjusting only what the
   path layout change (consumer `typst/<doc>/` directories versus this extension's
   `agent-system/extensions/logos/scripts/` home) requires.
4. **Resolve `D-O10` explicitly in the plan**, stating which stale `typst` extension entries (if
   any) this task repairs versus which it only overrides in `logos`'s own context files, rather
   than leaving the question implicit.

## Risks & Mitigations

- **Divergence between the port and the live consumer scripts.** Porting `check-manual.sh`'s
  logic rather than vendoring the file verbatim risks a silent behavior difference. Mitigation:
  the plan should port with the `controls/` fixture set (or an equivalent constructed for the
  extension's own test suite) run against both the original and the ported version before and
  after, per Recommendation 1's "own test suite" deliverable.
- **The two manuals' local `STYLE.md` choices drift out of sync with the ported shared floor.**
  Once `logos` is deployed, each manual's `STYLE.md` says its own rules become subordinate to
  it (Finding F2); a port that silently changes behavior (for example, tightening
  `forward-refs`'s exemption list to `logos-veil-manual`'s two forms instead of `sapience-logos`'s
  four) would break a currently-passing consumer. Mitigation: the ported context files should
  state the exemption **mechanism**, never a fixed list, per Decision 5.
- **A plan that treats `axiom` as a that-task's-problem gap rather than resolving it** risks
  silently dropping a rule the task description explicitly asked for. Mitigation: Decision 4's
  default (omit `axiom`, matching live consumer precedent) is stated as a default, not a silent
  omission, and is flagged to the user below.

## Context Extension Recommendations

- **Topic**: cross-repository task lineage for a consumer whose research predates a rename.
  **Gap**: nothing in this repository's context documents the pattern (seen here) where a
  dispatch's named research-input path goes stale because the *consumer* repository renamed
  itself, as distinct from the more commonly documented case of a task being archived in place.
  **Recommendation**: not urgent enough to justify a new context file on the strength of one
  occurrence; worth revisiting if it recurs.

## Appendix

### Search patterns and commands behind the findings

- Consumer repository location: `find /home/benjamin/Projects/Sapience -iname "*019_logos*"` and
  `-iname "05_typst-assets*"` located the archived path after the task-description path 404'd.
- Cross-manifest routing-ownership sweep (Finding F7's "no precedent" re-confirmation): a Python
  script built an `agents/*.md` basename to owning-extension map across
  `agent-system/extensions/*/agents/`, then compared every `routing_agents.*.*` value in every
  `agent-system/extensions/*/manifest.json` against it, printing only cross-extension
  (non-core-owned) mismatches. Zero printed for any routing target other than core agents.
- Draft-manifest lint probe: a scratch copy of `agent-system/extensions/` (via `cp -r`, not
  symlinks — an initial symlinked version produced spurious Check-B failures because
  `lint-routing-wiring.sh`'s agent-existence `find ... -type f` does not follow a directory
  symlink) plus a hand-written `logos/manifest.json`, with `REPO_ROOT` (and, for the second
  script, `EXT_DIR`) pointed at the scratch tree.
- `axiom` absence check: `grep -n "axiom" typst/shared/house.typ typst/shared/STYLE.md
  typst/logos-veil-manual/template.typ` in the consumer repository returned no match.
- Package-pin staleness re-check: `grep -n "thmbox\|fletcher\|cetz"
  agent-system/extensions/typst/context/project/typst/standards/package-usage.md` in this
  repository, compared against the task-019 scaffold summary's "What Changed" pins.

### Not read

- `typst/sapience-logos/`'s own chapters, appendix, and Python checker scripts
  (`scripts/frame-check.py`, `scripts/label-index-check.py`, `scripts/status-table.py`) beyond
  confirming their existence and that `sapience-logos/STYLE.md` names the same `logos` extension
  authority as `logos-veil-manual/STYLE.md` does.
- `typst/logos-veil-manual/correspondence.typ` and the Lean library
  (`FirstOrderBimodalLogic/**/*.lean`) the `lean-names` lint resolves against.
- The consumer repository's tasks 028, 064, 081, and 084 beyond their commit-message titles and
  (for 029) its seed report's header — read only far enough to confirm the shared-house-asset
  lineage claim in Finding F1, not for their own content.
- `typst/shared/scripts/check-manual.sh`'s and `lint.typ`'s full line-by-line logic; Finding F3's
  table is drawn from `typst/shared/STYLE.md`'s own rule table plus targeted `grep` checks
  (table-size, lemma-placement, axiom), not from reading the 598-line script start to finish.
