# Research Report: Task #790

**Task**: 790 - Turn the z3 extension into a solver extension that both SMT backends are
first-class in, shaped so that a task of another type can reach it.
**Started**: 2026-12-10
**Completed**: 2026-12-10
**Effort**: medium
**Dependencies**: None (foundational; 791/792/793 depend on this one)
**Sources/Inputs**: - Codebase (`agent-system/extensions/**`), WebSearch (cvc5/z3 quantifier
instantiation and resource-limit documentation)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The z3 extension is NOT currently loaded in this repository (`.claude-extensions.json` loads
  only approvals, core, email, git, lean, literature, nix, nvim, sapience). This task's entire
  edit target lives in the source-store monorepo (`agent-system/extensions/z3/` and the 36
  cross-referencing files), never under this repo's own `.claude/`.
- The 36-file cross-reference count from the dispatch's GROUND paragraph **re-derives exactly**
  (`grep -rl 'z3' agent-system/extensions/ | grep -v '^extensions/z3/'` → 36 files). Each file is
  discriminated below into four categories: **identity** (rename), **library** (leave alone, the
  three python files plus `python/index-entries.json`), **out-of-scope-identity** (identity
  reference that exists but is explicitly carved out of this task by the dispatch's own
  TERRITORY ALREADY CLAIMED section), and **unrelated** (a coincidental string match that has
  nothing to do with the z3 extension or the Z3 library at all — a real third category, not
  anticipated by the dispatch's binary framing).
- **Capability shape**: both `git` and `sapience` are `routing_exempt: true` with no
  `routing_agents` block at all — pure capability extensions reached by a documented pointer, not
  by task-type routing. The new solver extension cannot be shaped that way wholesale, because
  the dispatch also requires it to **keep** `task_type`/`routing_agents` for genuine
  solver-subject work. The correct shape is therefore a hybrid neither git/sapience nor old-z3
  alone fully models: keep `task_type: "solver"` + two agents for solver-subject tasks, **and**
  add a documented, non-routing pointer (the same plain-backtick-path convention every other
  extension's "Context Pointers" section already uses) so a task of another type — the
  motivating case is `lean4` — can `Read` the solver context on demand without ever touching
  routing or `task_type`.
- `keyword_overrides` (WORK item 4) is legal here precisely because the extension keeps
  `routing_agents` — `extension-development.md` explicitly forbids `keyword_overrides` on a
  `routing_exempt: true` extension with no routing block, which is why `git`/`sapience` don't
  have one and the new solver extension can.
- The "cheap alias so the old task_type keeps resolving" (WORK item 5) has two distinct,
  non-interchangeable mechanisms and the dispatch's phrasing matches only one of them — see
  Findings below. The literal `aliases` field inside `keyword_overrides` only fires at `/task`
  creation time (step 4e) and cannot rescue a task already persisted with `task_type: "z3"`;
  rescuing that requires keeping a duplicate `"z3"` key in the new manifest's `routing_agents`
  blocks pointing at the same (renamed) agent names.
- Resource-unit measurement (WORK item 3) has solid grounding: both z3 (`rlimit`) and cvc5
  (`rlimit`/`rlimit-per`/`tlimit`/`tlimit-per`) expose a deterministic, non-wall-clock resource
  counter intended to scale with actual work rather than CPU speed or machine load — the two
  solvers' units are not directly comparable to each other, only internally consistent per
  solver/binary.
- Migration (WORK item 5) is not a greenfield problem: `context/patterns/regeneration-is-manual-
  only.md` already documents the registry-driven freshness-check mechanism
  (`scripts/check-consumer-freshness.sh`) that detects when a consumer repo's deployed extension
  digest has gone stale relative to the source store. A rename is exactly the kind of change that
  mechanism is built to surface; the work here is a documentation note pointing a reader at it,
  not new machinery — qualified by the fact that a rename also orphans the `.claude-extensions.json`
  key itself (see Findings), which a plain digest-staleness check does not by itself fix.

## Context & Scope

Researched: (1) the full file-by-file discrimination the dispatch's WORK item (1) demands,
re-deriving the 36-file count live rather than trusting the dispatch's carried figure; (2) the
capability-extension precedent (`git`, `sapience`) versus the task-type-routed precedent
(current `z3`, `formal`) to determine the new extension's shape; (3) the `keyword_overrides` /
`aliases` mechanism and its `routing_exempt` interaction, for WORK items 4 and 5; (4) cvc5's
quantifier-instantiation vocabulary and resource-limit semantics against z3's, for WORK item 3;
(5) the existing migration/regeneration-detection mechanism, for WORK item 5's "say so where a
reader will meet it."

Out of scope (per the dispatch's LEFT OUT and TERRITORY ALREADY CLAIMED sections, and not
researched further here): cloud-offload content (tasks 791-793), the three `extensions/python/`
library-reference files' own content, the ModelChecker repository, `lint-agent-contracts.sh`'s
curated-array *content* (owned by tasks 642/439 — this task only touches the one array value the
rename makes wrong), and `bounded-build-waiter.md`'s derived-surface count.

## Findings

### Codebase Patterns

**z3 extension's current shape** (`agent-system/extensions/z3/`, 14 files): `manifest.json`
declares `"task_type": "z3"`, `dependencies: ["core"]`, `routing_agents` for research/plan/
implement, and three `merge_targets` (`claudemd` → `.claude/CLAUDE.md` section
`extension_z3`, `index` → `.claude/context/index.json`, `opencode_json` → `opencode.json`). Five
context files under `context/project/z3/` (`README.md`, `domain/z3-api.md`, `domain/smt-
patterns.md`, `patterns/constraint-generation.md`, `patterns/bitvector-operations.md`) are all
written against z3's **Python API** specifically (`import z3`, `z3.Solver()`, `z3.sexpr()`,
etc.) — none of them mention cvc5, SMT-LIB2 as a backend-neutral target, or any backend-selection
concept. `index-entries.json`'s five entries all gate `load_when.task_types: ["z3"]` and
`load_when.agents` to the two z3 agents — fully eager, task-type-scoped, nothing `on_demand`.

**Capability-extension precedent (`git`, `sapience`)**: both declare `"routing_exempt": true`
and have **no** `"task_type"` key and **no** `routing_agents` block at all in their manifests.
Both are reached purely through documentation: their `EXTENSION.md` (merged into root
`CLAUDE.md`) states commands/hooks/scripts directly, and their context entries use
`"load_when": {}` (or `{"agents": [], "task_types": []}`) plus `"on_demand": true` —
registered in the merged index so a keyword/topic query (context-discovery.md's "Query by Topic
or Keyword" pattern) can find them, but never auto-loaded for any task type. Example
(`git/context/contracts/slice-greenness-check.md`'s index entry):
```json
"load_when": { "agents": [], "task_types": [] },
"on_demand": true
```

**Why the new extension can't simply copy that shape wholesale**: the dispatch's WORK item (2)
explicitly says "Keep the task_type and its two agents for work whose subject really is a
solver." A `routing_exempt: true` extension with no `routing_agents` cannot carry a `task_type`
that `command-route-agent.sh` can dispatch to — per `extension-development.md`'s own
documented constraint (quoted verbatim below), this is a hard prohibition, not a style
preference:

> An extension declaring `routing_exempt: true` with no `.routing_agents` block therefore MUST
> NOT declare `keyword_overrides` at all: the key would resolve to a task_type the sole routing
> consumer (`command-route-agent.sh`) CANNOT dispatch, which is a worse failure than not matching
> early and falling through to the step 4d table or `general`.

So the shape is a **hybrid**: keep `task_type: "solver"` (or whatever name planning settles on)
with its two agents and a real `routing_agents` block for genuinely solver-subject tasks, **and**
separately document — via a plain backtick pointer in `EXTENSION.md`'s merged section, the exact
mechanism every other extension's "Context Pointers" section already uses for read-on-demand
material — how a task of a *different* type (the motivating case: `lean4`) reaches the same
context tree without going through routing at all. This is cheaper and lower-risk than
restructuring `index-entries.json`'s `load_when`/`on_demand` shape: a documentation pointer in
the merged `CLAUDE.md` text is already read by every agent at session start (it's how the
existing Lean 4 Extension section's own "Context Pointers" list works), so no index-gating change
is strictly required to satisfy "a task of another type can reach it by a route stated in
EXTENSION.md" — though planning should still decide whether any of the five context files should
additionally gain `on_demand: true` + keyword/topic tags for keyword-query discovery as a second,
complementary route.

### The 36-File Discrimination (re-derived)

Re-running `grep -rl 'z3' agent-system/extensions/ | grep -v '^extensions/z3/'` returns exactly
36 files — the dispatch's GROUND count holds. Full classification:

**Identity references — rename `z3`/the extension's identity when the rename happens** (30
files; all are either a listing of the extension by name, a routing-table row, a
curated agent-path array entry, a keyword-detection entry, or a usage-example path):

| File | What couples it to z3's identity |
|---|---|
| `extensions/README.md` | Top-level extension catalog row (`\| z3 \| z3 \| Z3 SMT solver \| ...`) |
| `extensions/approvals/README.md` | Cites z3/formal as the "no-task-type... minimal shape" precedent — **note**: this characterization is already inaccurate today (z3 *does* have task_type + routing_agents), a pre-existing content issue independent of this rename; flag for the planner rather than silently copy-rename it |
| `extensions/core/agents/roadmap-agent.md` | `(lean4, z3)` in the hard-mode-batch formal-verification-type list |
| `extensions/core/context/contracts/anti-analysis.md` | `z3:` domain-specialization override bullet (H2 bar) |
| `extensions/core/context/contracts/modified-files-bullet.md` | Literal path `agent-system/extensions/z3/agents/z3-implementation-agent.md` |
| `extensions/core/context/contracts/no-task-references-bullet.md` | z3 listed among extension names in a prose enumeration |
| `extensions/core/context/contracts/plan-status-ownership.md` | `z3/agents/z3-implementation-agent.md` path |
| `extensions/core/context/contracts/wrap-up.md` | `z3:` domain-specialization bullet (handoff JSON shape) |
| `extensions/core/context/guides/hard-mode-routing.md` | `(lean4, z3)` formal-verification list |
| `extensions/core/context/patterns/skill-lifecycle.md` | z3 listed among domain skills using the `skill-{domain}-research/-implementation` naming convention |
| `extensions/core/context/patterns/telemetry-meta-submode.md` | z3 listed in the full extension-directory enumeration |
| `extensions/core/context/routing.md` | Routing table row `z3 \| skill-z3-research \| skill-z3-implementation` |
| `extensions/core/context/standards/git-staging-scope.md` | z3 listed among extensions sharing the copied Phase Checkpoint Protocol template |
| `extensions/core/docs/docs-README.md` | z3 listed among domain extensions in the architecture overview |
| `extensions/core/docs/guides/creating-extensions.md` | Two sites: "specialized tool (Lean, Z3, Typst)" example list, and the README-template "simple extensions (latex, python, typst, z3)" classification |
| `extensions/core/index-entries.json` | `z3-implementation-agent` in a `load_when.agents` array |
| `extensions/core/manifest.json` | `lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt` path (see note below — the referenced file itself doesn't contain "z3" in its body, only its filename, so it was invisible to the content grep but is still identity-coupled) |
| `extensions/core/merge-sources/claudemd.md` | z3 listed in the "Extension Task Types" prose enumeration |
| `extensions/core/scripts/generate-context-line-counts.sh` | z3 listed among six extensions with the "null `line_count`" characteristic |
| `extensions/core/scripts/install-extension.sh` | `install-extension.sh .claude/extensions/z3` usage example |
| `extensions/core/scripts/lib/engine-written-state-paths-lib.sh` | `agent-system/extensions/z3/index-entries.json` path literal |
| `extensions/core/scripts/lib/extension-install-lib.sh` | `.claude/extensions/z3` usage example |
| `extensions/core/scripts/lib/task-type-detect.sh` | weak-signal table row `"z3\|z3,smt,solver,constraint"` — note this table already lists "solver" as one of z3's OWN detection keywords today |
| `extensions/core/scripts/lint/collapsed-blocks/registry.tsv` | Row naming `agent-system/extensions/z3/skills/skill-z3-implementation/SKILL.md` |
| `extensions/core/scripts/lint/lint-agent-contracts.sh` | **Out-of-scope-identity** — see dedicated subsection below |
| `extensions/core/scripts/tests/test-git-commit-scoped.sh` | **Unrelated** — see dedicated subsection below |
| `extensions/core/scripts/tests/test-lint-agent-contracts-heartbeat.sh` | Fixture mirroring `lint-agent-contracts.sh`'s curated arrays — same out-of-scope-identity caveat applies (test must track the lint script's array content in lockstep) |
| `extensions/core/scripts/tests/test-lint-agent-contracts.sh` | Same — builds a literal `z3-implementation-agent.md` fixture file and asserts against `z3/agents/...` path strings |
| `extensions/core/scripts/uninstall-extension.sh` | `.claude/extensions/z3` usage example |
| `extensions/core/templates/extension-readme-template.md` | "Simple extensions (e.g., latex, python, typst, z3)" classification example |
| `extensions/core/context/patterns/bounded-build-waiter.md` | **Out-of-scope-identity**, explicitly carved out by the dispatch — see below |

**Library references — leave untouched** (4 files; describe the ModelChecker's own code use of
the Python `z3` package, unrelated to this extension's identity):
- `extensions/python/context/project/python/domain/model-checker-api.md` — `z3_helpers.py`
  module name, `ForAll`/`Exists` as wrappers for `z3.ForAll`/`z3.Exists`, `Z3Constraint` type
  alias for `z3.BoolRef`.
- `extensions/python/context/project/python/domain/theory-lib-patterns.md` — `import z3`.
- `extensions/python/context/project/python/patterns/semantic-evaluation.md` — a full Z3-backed
  symbolic-evaluation code example (`z3.Solver()`, `z3.sat`, `z3.ExprRef`, etc.).
- `extensions/python/index-entries.json` — `"z3"` is one keyword in `model-checker-api.md`'s own
  index-entry `keywords` array, describing that file's subject matter, not this extension.

**Out-of-scope-identity — an identity reference that exists but is deliberately excluded by the
dispatch's own TERRITORY ALREADY CLAIMED section** (2 files, 1 already counted above as a
distinct row for clarity):
- `extensions/core/context/patterns/bounded-build-waiter.md` — line 346's table row
  (`` `z3/agents/z3-research-agent.md` \| `pytest -k "z3" -v` ... ``) is a genuine identity
  reference, but the dispatch explicitly states this file is "NOT in this task's scope" because
  of the contended derived-surface count ("z3 2") six other open tasks (439, 454, 542, 552, 561,
  641) already depend on. **Leave this file entirely alone** even though its content is
  identity-coupled; a future task that owns the file should update the row when it next touches
  it.
- `extensions/core/scripts/lint/lint-agent-contracts.sh` — six curated in-scope path arrays
  (lines ~341, ~716, ~785, ~869, ~1265, ~1525) each carry a `"z3/agents/z3-implementation-agent.md"`
  or `"z3/agents/z3-research-agent.md"` entry. The dispatch's TERRITORY ALREADY CLAIMED section
  says tasks 642 (blocked behind 641) and 439 (researched) also edit this file, but **on the
  contract-bullet content**, not the array *value*. This task's edit here is narrow and
  different in kind from theirs: change only the literal string `z3/agents/z3-...-agent.md` to
  the renamed path in each of the six arrays, re-reading the file live immediately before editing
  (per the dispatch's own instruction) since 439/642 may have already landed unrelated changes to
  the surrounding bullet text. The two matching test files
  (`test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`) must track this
  rename in lockstep — they assert against the literal `z3/agents/z3-implementation-agent.md`
  string the lint script's own arrays carry, including a synthesized fixture file at that exact
  path. **This is the single highest-coordination-risk file in the whole set** given three
  separate open/researched tasks touch it; the planner should consider whether a dependency edge
  (`update-task-status.sh --depends-on-add`) against 439/642 is warranted, or whether the
  narrow, value-only nature of this task's edit is safe to interleave freely. Re-checked:
  `issues.jsonl` for both 439 and 521 (open in this repo's working tree per gitStatus) were
  skimmed and neither currently touches this file's z3 array entries, but that is a live-tree
  snapshot, not a guarantee against a later cycle of either task landing first.

**Unrelated — a coincidental string match, not an identity reference, not a library reference**
(2 files; the string "z3"/"Z3" appears purely as an alphabetic test-case label, with zero
connection to either the z3 extension or the Z3 SMT library):
- `extensions/core/scripts/tests/test-git-commit-scoped.sh` — variables `repo_z3`, `rc_z3`,
  `before_z3`, `after_z3`, `show_z3`, and messages `"Z3 probe commit"` / `"Z3: partial
  Containment drop..."` are simply this test file's own sequential case-naming scheme (same
  pattern as its sibling `Z1`/`Z2` cases elsewhere in the suite) — "Z3" here is a label index,
  not the solver. **Do not touch.**
- `extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — same pattern: `Z1`/`Z2`/`Z3`/
  `Z4` are this suite's own case labels (`z3_rc`, `"Z3: a present, block-free, marker-free
  section..."`). **Do not touch.**

  This third category is the one deviation from the dispatch's own framing worth flagging
  explicitly: the dispatch poses the discrimination as binary ("A reference to the extension's
  IDENTITY ... is renamed. A reference to the Z3 SOLVER LIBRARY is not"), but two of the 36 files
  are neither — a blind rename-on-match script would have corrupted both test suites' case-label
  variables and messages for no reason. The dispatch's own file-by-file verdict-recording
  instruction already guards against this if followed literally (each of the 36 files gets its
  own explicit decision rather than a global substitution), so this finding is a confirmation
  that per-file judgment is the right process, not evidence the dispatch under-scoped the count.

### External Resources

**cvc5 vs. z3 quantifier instantiation vocabulary**: E-matching (early, heuristic,
trigger/pattern-driven — matches selected terms in a quantified formula against ground terms
elsewhere in the problem; user-supplied triggers sharpen precision) is the oldest and most common
strategy, shared by both solvers. Enumerative instantiation and finite-model-finding both aim for
completeness by enumerating ground instances over a quantifier's (finite) domain, which becomes
impractical as domain size grows — the practical fix both solvers use is pruning the instance set
to the smallest subset still sufficient to decide satisfiability, frequently combined with
E-matching to accelerate the search. CEGQI (counterexample-guided quantifier instantiation) is
used for restricted-but-useful syntax-guided-synthesis-shaped problems. cvc5 additionally has a
documented MBQI-Enum strategy (model-based instantiation extended with syntax-guided-synthesis
techniques); the same source notes MBQI combined with higher-order E-matching can cause early
solver give-up on some problem classes — a concrete caveat worth carrying into the generalized
context file rather than presenting MBQI as uniformly safe.
[ReyEtAl CADE-13](https://homepage.cs.uiowa.edu/~tinelli/papers/ReyEtAl-CADE-13.pdf),
[NiemetzPreinerReynoldsBarrettTinelli TACAS21](https://cs.stanford.edu/~niemetz/publications/2021/NiemetzPreinerReynoldsBarrettTinelli-TACAS21.pdf),
[Quantifier Instantiation Techniques for Finite Model Finding (book chapter)](https://iro.uiowa.edu/esploro/outputs/bookChapter/Quantifier-Instantiation-Techniques-for-Finite-Model/9984259412202771).

**Resource-unit measurement vs. wall time**: z3 exposes `rlimit`, a count of internal operations
(e.g. allocations) that a z3 developer confirms is deterministic for a fixed binary but only
loosely correlated with wall time — one reported case showed a 60+-minute query consuming almost
no rlimit, motivating combined rlimit+timeout use in practice. cvc5 exposes a richer pair:
`rlimit`/`rlimit-per` (resource units) and `tlimit`/`tlimit-per` (wall time), where the
non-`-per` forms bound the whole solver-object lifetime and the `-per` forms bound each
individual check; cvc5's own documentation states the intent of its resource counter is to be "a
deterministic measure that grows (linearly, if possible) with actual running time," tunable via
`rweight` when the correlation drifts. Neither solver's unit is comparable to the other's — both
are internally-consistent-per-binary proxies for work, not a shared metric, and that
non-comparability is itself a fact the generalized context file should state rather than imply a
false equivalence. [cvc5 Resource limits docs](https://cvc5.github.io/docs/latest/resource-limits.html),
[rlimits wiki (FStarLang/FStar)](https://github-wiki-see.page/m/FStarLang/FStar/wiki/rlimits:-Machine-Independent-Resource-Limits-for-Deterministic-Execution),
[Taming Z3 query times (LLVM analyzer RFC)](https://discourse.llvm.org/t/analyzer-rfc-taming-z3-query-times/79520).

### Generated/Derived Companion Surfaces

- `extensions/core/index-entries.json` (and the analogous `extensions/core/manifest.json`
  `lint/collapsed-blocks/` file list) is a **hand-maintained registry that mirrors live source
  content** rather than a generator output in the usual sense — there is no single script that
  regenerates it from the extension tree; each extension author edits it by hand when adding
  context files. Renaming z3 → solver therefore requires a hand edit of the matching entry
  (`z3-implementation-agent` in a `load_when.agents` array), not a regeneration step.
- `extensions/core/scripts/lint/collapsed-blocks/registry.tsv` and its paired per-row `.txt`
  fixture files (e.g. `row7-z3-skills-skill-z3-implementation-SKILL.txt`) ARE a derived-surface
  pair in the stricter sense: the row's *content* is a captured snapshot used by
  `lint-agent-contracts.sh`'s collapsed-block check, keyed by a filename that embeds the z3
  identity. Renaming the extension renames the row's filename (and the row's path column in
  `registry.tsv`), but — confirmed by reading the `.txt` file's own body — the file's *content*
  itself is generic boilerplate unrelated to z3 and needs no content change, only the filename
  and the registry row that names it.
- `.claude/context/index.json` and `.claude/CLAUDE.md` in every **consuming** repository (not
  this one, since z3 isn't loaded here) are generated/merged outputs of the extension loader
  reading `index-entries.json`/`EXTENSION.md`. These are regenerated by `[Reload All]`/
  `[Regenerate]` or `scripts/deploy-headless.sh`, never hand-edited — this is the WORK item (5)
  migration surface; see Recommendations.
- No companion surface in this set was found to carry a hand-authored sub-region that survives
  regeneration (the usual reason a generated-surface edit needs special care); each is either a
  hand-maintained registry edited directly, or a fully mechanical merge output regenerated
  wholesale.

## Recommendations

1. **Shape**: give the new extension a real `task_type` (e.g. `"solver"`) with
   `routing_agents` for research/plan/implement, kept for genuinely solver-subject tasks — do
   not make it `routing_exempt: true`. Separately, add an `EXTENSION.md` section (merged into
   root `CLAUDE.md`) with a plain backtick-path "Context Pointers" line that a `lean4`-routed
   agent can read and act on directly — mirroring how every other extension's own "Context
   Pointers" section works today — rather than restructuring `index-entries.json`'s
   `load_when`/`on_demand` gating, which is a larger, riskier change the git/sapience precedent
   does not actually require for *this* dispatch's DONE WHEN bar ("a route stated in
   EXTENSION.md"). Planning may still choose to add `on_demand: true` + `topics`/`keywords` to
   the five context files as a second, complementary keyword-query discovery path — that is an
   enhancement, not a requirement, for this dispatch's own done-when text.
2. **`keyword_overrides`**: add a `keyword_overrides.solver` block (schema confirmed against
   `typst`/`latex`/`cslib`/`books`/`rust`/`email`/`typescript` manifests, documented in
   `extension-development.md`) with multi-word phrases (`"z3 constraint"`, `"cvc5 proof"`, `"smt
   solver"`, etc.) to avoid the blunt single-word false-positive risk the guide warns about
   explicitly.
3. **Old-task_type survival (WORK item 5's alias)**: distinguish the two mechanisms rather than
   conflating them. (a) `keyword_overrides.solver.aliases: ["z3"]` fires only at `/task` creation
   time (step 4e) when a *resolved* task_type string happens to be the literal `"z3"` — it never
   touches an already-persisted task record. (b) To keep an **already-created** task whose
   `state.json` entry still reads `task_type: "z3"` dispatchable after the rename, the new
   manifest's `routing_agents` blocks need a literal duplicate `"z3"` key pointing at the same
   (renamed) agent names alongside the new `"solver"` key — this is the actual "cheap alias"
   the dispatch is asking for, and it is cheap: a few duplicated JSON keys, not new script logic.
   Recommend doing both (a) and (b), since they cover different moments (new-task detection vs.
   already-existing-task dispatch).
4. **Migration note placement**: point readers at the existing
   `scripts/check-consumer-freshness.sh` / `regeneration-is-manual-only.md` mechanism rather than
   inventing a new one, but call out explicitly that a directory rename is a sharper case than
   ordinary content drift: `check-consumer-freshness.sh` detects *digest* staleness for an
   extension a consumer repo still has *registered*, but a consumer's `.claude-extensions.json`
   key is literally `"z3"` today — after the source-store directory becomes `agent-system/
   extensions/solver/`, that key points nowhere. The practical migration step for an affected
   consumer repo is: uninstall the orphaned `z3` entry, then load `solver` via the extension
   picker (or the headless equivalent) — a one-time, per-repo manual action, not something a
   digest check alone resolves. State this plainly in the new `README.md`'s "Installation"
   section and/or `EXTENSION.md`, where a reader regenerating an old deploy will actually meet
   it.
5. **Install/uninstall-clean DONE WHEN criterion**: reuse
   `extensions/core/scripts/tests/test-install-uninstall-extension.sh` — confirmed generic (no
   z3-specific coupling), built on a synthetic fixture tree rather than any real extension's
   files, so it needs no changes to also exercise the renamed `solver` extension; the
   implementation phase should run it as-is as part of verifying clean install/uninstall rather
   than writing a new harness.
6. **Content-accuracy flag, not this task's job to fix**: `extensions/approvals/README.md`'s
   characterization of "z3/formal's minimal shape" as "no-task-type" is already inaccurate today
   (z3 has both `task_type` and `routing_agents`) — rename the identifier when this task touches
   the line, but do not treat correcting the underlying claim as in scope unless the planner
   decides otherwise; flagging it here so it isn't silently carried forward uncorrected by a
   mechanical rename either.

## Decisions

- Classified all 36 cross-referencing files into four categories (identity / library /
  out-of-scope-identity / unrelated) rather than the dispatch's originally-posed two, because two
  files (`test-git-commit-scoped.sh`, `test-lean-challenge-snapshot.sh`) use "z3"/"Z3" purely as
  an alphabetic test-case label unconnected to either the extension or the library — a real third
  case that must not be rewritten.
- Treated `lint-agent-contracts.sh`'s six curated-array `z3/agents/...` entries as in scope for
  this task (value-only edit) per the dispatch's own carve-out language, distinguishing that from
  `bounded-build-waiter.md`'s derived-surface count, which the dispatch explicitly places out of
  scope entirely.
- Recommended a documentation-pointer route (EXTENSION.md backtick path) over an
  `index-entries.json` `load_when`/`on_demand` restructuring as the primary mechanism for
  "a task of another type can reach it," since the former is the convention every other
  extension's own "Context Pointers" section already uses and is sufficient for this dispatch's
  stated DONE WHEN bar.

## Risks & Mitigations

- **Risk**: `lint-agent-contracts.sh` and its two fixture test files are touched by this task and
  potentially by tasks 439/642 in an overlapping window. **Mitigation**: re-read the file live
  immediately before editing (per the dispatch's own instruction), change only the array
  *values*, and have the planner weigh a `--depends-on-add` edge against 439/642 if those tasks'
  own cycles are expected to land concurrently.
- **Risk**: a rename that touches `core/manifest.json`'s `lint/collapsed-blocks/row7-z3-...`
  filename reference without also renaming the actual `.txt` file on disk (and the
  `registry.tsv` row pointing at it) leaves a dangling reference. **Mitigation**: treat the
  manifest entry, the registry row, and the physical filename as one atomic three-part rename,
  verified by `generate-context-line-counts.sh`'s own consumer of these paths after the change.
- **Risk**: migrating consumer repos is unverifiable from here — this repo is not itself a
  consumer of the z3 extension, so there is no live example to test the uninstall-old/install-new
  migration path against locally. **Mitigation**: the generic
  `test-install-uninstall-extension.sh` harness (confirmed above) exercises install/uninstall
  mechanics against a synthetic fixture tree regardless of real consumer state, which is the
  closest available substitute for an end-to-end migration rehearsal.

## Context Extension Recommendations

- **Topic**: extension renaming/migration.
- **Gap**: no existing guide documents the specific sequence for renaming a loaded extension
  (directory move + manifest `.name` change + `.claude-extensions.json` key orphaning +
  consumer-repo uninstall/reinstall), only the separate, narrower mechanisms (`keyword_overrides`
  aliasing, `check-consumer-freshness.sh` digest staleness) that this task had to compose by
  hand.
- **Recommendation**: after this task lands, consider a short addition to
  `docs/guides/creating-extensions.md` (which already has a "Routing Not Working After Load"
  troubleshooting section) documenting the rename sequence as a named procedure, so a future
  extension rename doesn't have to re-derive it from first principles the way this report did.

## Appendix

- Search queries used (WebSearch): "cvc5 quantifier instantiation strategies E-matching CEGQI
  enumerative finite model finding --rlimit"; "z3 rlimit resource limit option vs timeout cvc5
  --rlimit resource units deterministic".
- Codebase commands used: `grep -rl 'z3' agent-system/extensions/` (and per-file `grep -n -i
  'z3'` passes with context); `jq -r '.extensions | keys[]' .claude-extensions.json`; `ls
  agent-system/extensions/`; inspection of `z3/manifest.json`, `git/manifest.json`,
  `sapience/manifest.json`, `git/index-entries.json`, `sapience/index-entries.json`,
  `core/context/guides/extension-development.md`, `core/context/patterns/regeneration-is-
  manual-only.md`, `core/scripts/lib/manifest-routing-lib.sh`, `core/scripts/lib/task-type-
  detect.sh`, `core/scripts/tests/test-install-uninstall-extension.sh`.
