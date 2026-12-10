# Implementation Plan: Task #790

- **Task**: 790 - Turn the z3 extension into a solver extension that both SMT backends are
  first-class in, shaped so that a task of another type can reach it
- **Status**: [NOT STARTED]
- **Effort**: 9.25 hours
- **Dependencies**: None (foundational; 791/792/793 depend on this one)
- **Research Inputs**: specs/790_solver_extension_identity_z3_cvc5/reports/01_solver-extension-identity.md
- **Artifacts**: plans/01_solver-extension-identity.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The `z3` extension becomes the `solver` extension: a hybrid that keeps a real `task_type` and its
two agents for work whose subject genuinely is a solver, and additionally states a non-routing
documentation route so a task of another type — the motivating case is `lean4` — can read the
solver context on demand. Its context tree widens so cvc5 stands beside z3 rather than behind it,
and every reference to the extension's IDENTITY across the source store is renamed while every
reference to the Z3 SOLVER LIBRARY is left demonstrably untouched. Done when the extension is
named `solver`, carries both backends, installs and uninstalls cleanly, the old `task_type` still
resolves, and the system's own gates hold at the baselines this plan records.

### Research Integration

The research report (`reports/01_solver-extension-identity.md`) supplies four findings this plan
builds directly on. (1) The 36 cross-referencing files split into **four** categories, not the
two the task description posed: identity, library, out-of-scope-identity, and a real third class
of coincidental string matches (`Z1`/`Z2`/`Z3`/`Z4` test-case labels) that a blind
rename-on-match would have corrupted. (2) `git` and `sapience` are both `routing_exempt: true`
with no `routing_agents` at all, so neither models this extension wholesale — the task
description requires KEEPING `task_type` and the two agents, and
`context/guides/extension-development.md` makes `keyword_overrides` on a routing-exempt
extension with no routing block a hard prohibition. The shape is therefore a hybrid. (3) The
"cheap alias" has two non-interchangeable mechanisms: `keyword_overrides.*.aliases` fires only
at `/task` creation (step 4e) and cannot rescue an already-persisted record, which needs a
duplicate `z3` key in the manifest's `routing_agents` blocks. (4) Migration is not greenfield —
`scripts/check-consumer-freshness.sh` detects digest staleness, but a rename additionally orphans
the consumer's `.claude-extensions.json` key, which no digest check repairs.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied with this dispatch; `specs/ROADMAP.md` was not consulted and no
roadmap phases are added.

## Premise Re-Validation (plan-time measurements)

Every figure below was measured at plan time against **starting commit `84274fbce`**, not carried
from the dispatch or the report.

| Claim | Source | Re-derived at plan time | Verdict |
|---|---|---|---|
| The extension is 14 files | dispatch GROUND | `find agent-system/extensions/z3 -type f \| wc -l` → **14** | CONFIRMED unchanged |
| `task_type` is `z3`; `routing_agents` are `z3-research-agent`, `planner-agent`, `z3-implementation-agent` | dispatch GROUND | read from `extensions/z3/manifest.json` | CONFIRMED unchanged |
| 36 files outside `extensions/z3/` carry the string `z3` | dispatch GROUND + report | case-SENSITIVE `grep -rl 'z3'` → **36**; case-INSENSITIVE `grep -rli` → **37** | **CORRECTED: 37** |
| The three `extensions/python/` files describe the ModelChecker's own Z3 use | dispatch WORK (1) | read each; plus `python/index-entries.json` carries `"z3"` as a keyword | CONFIRMED, and the report's 4th library file confirmed |
| `lint-agent-contracts.sh` carries `z3` entries in curated in-scope arrays | dispatch TERRITORY | six occurrences, lines 341/716/785/869/1265 (`z3-implementation-agent.md`) and 1525 (`z3-research-agent.md`) | CONFIRMED |
| `bounded-build-waiter.md` holds the derived count and is out of scope | dispatch TERRITORY | file carries the identity row; left entirely alone | CONFIRMED, honoured |
| `test-install-uninstall-extension.sh` is generic (no z3 coupling) | report rec. 5 | `grep -c 'z3'` → **0** | CONFIRMED |

**The 37th file.** `agent-system/extensions/core/scripts/assess-repo-health.sh:20` carries `Z3`
in a comment enumerating extension domains (`# Lean, Nix, LaTeX, Z3, web`). It is invisible to
the case-sensitive grep both the task description and the research report used. It is an
**identity** reference and joins the rename work list.

**One filename-only match, invisible to every content grep.**
`extensions/core/scripts/lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt`
carries `z3` in its FILENAME only; its body is generic boilerplate. The report flagged this;
plan-time `find extensions/ -iname '*z3*'` confirms it is the sole such file.

**A tracked parallel copy neither the dispatch nor the report names.**
`.opencode/extensions/z3/` exists and is **git-tracked** (14 files) — unlike `.claude/`, which is
gitignored. `diff -rq` against the source store shows **8 of 14 files differ**, so it is an
independently diverged copy, not a deploy mirror of `agent-system/extensions/z3/`. Only a
deprecated script references `.opencode/extensions`, and no gate's `input_corpus` in
`scripts/gate-registry.data` covers `.opencode/`. It is excluded, with grounds, under Non-Goals.

### Recorded gate baselines (measured at `84274fbce`)

| Gate / check | Command | Measured result | Criterion shape this licenses |
|---|---|---|---|
| Doc-lint, content-hash parity, orphan detection | `verify-deploy.sh --only-gate 3,5,13` | **PASS, 4 checks, 0 failures** | ABSOLUTE at/after the redeploy phase |
| Agent contracts, routing wiring, extension README table | `verify-deploy.sh --only-gate 6,7,26` | **PASS, 3 checks, 0 failures** | ABSOLUTE |
| Agent contracts lint, direct | `lint/lint-agent-contracts.sh` | **exit 0; Passed 541, Warnings 12, Failed 0** | ABSOLUTE on `exit 0` + `Failed 0`; the Passed/Warnings counts are NOT pinned |
| Task-reference lint | `check-task-references.sh` | **exit 0; 0 occurrences** | ABSOLUTE |
| Record-versioning lint | `check-record-versioning.sh` | **exit 1; 3 BLOCKING, 963 ADVISORY** | **BASELINE-RELATIVE only** |

The three BLOCKING record-versioning findings are all pre-existing V2/V3 document titles under
`lua/neotex/plugins/tools/himalaya/docs/` (`ARCHITECTURE_V2.md:1`, `ARCHITECTURE_V3.md:1`,
`DRAFT_SYSTEM_V2.md:1`) — outside this task's entire edit surface and not this plan's to fix. No
phase asserts `check-record-versioning.sh` exits 0. The 963 ADVISORY total is NOT pinned either:
renaming files legitimately moves advisory paths, so the advisory half of the criterion is
scoped to this task's own declared files rather than to the repo-wide total.

## Goals & Non-Goals

**Goals**:
- The extension is named `solver`, with `solver-research-agent`, `solver-implementation-agent`,
  `skill-solver-research`, `skill-solver-implementation`, and `context/project/solver/`.
- `task_type: "solver"` and its `routing_agents` are kept for work whose SUBJECT is a solver, and
  `EXTENSION.md` says plainly which work that is and which work instead consumes the extension as
  a capability.
- A task of type `lean4` (or any other type) can reach the solver context by a route stated in
  `EXTENSION.md` that touches neither `task_type` nor routing.
- cvc5 stands beside z3 in the context tree: backend selection, the quantifier-instantiation
  strategies and what each is for, resource-unit measurement in preference to wall time, and the
  existing encoding patterns kept and generalised.
- Every one of the 37 cross-referencing files receives an explicit, recorded verdict; identity
  references are renamed and library references are demonstrably untouched.
- `keyword_overrides` detects the type from a description; the old `task_type` keeps resolving.
- A reader regenerating an old deploy meets the migration instruction where they will actually
  look for it.
- The extension installs and uninstalls cleanly; the gates hold at the baselines above.

**Non-Goals**:
- **`extensions/core/context/patterns/bounded-build-waiter.md` is not touched at all.** The task
  description places it out of scope because its derived surface count is contended by six other
  open records. Its identity row stays stale; a record that owns the file updates it.
- **The contract-BULLET content of `lint-agent-contracts.sh` is not restructured.** Two other open
  records own that content. This plan changes only the path VALUES inside the six curated arrays.
- **The three `extensions/python/` library files and `python/index-entries.json` are not edited.**
  They describe the ModelChecker's own use of the Z3 library.
- **`.opencode/extensions/z3/` receives no mirrored change**, on the grounds measured above: a
  tracked, independently diverged copy (8 of 14 files differ from the source store), reached by no
  live writer and covered by no gate corpus.
- **`extensions/approvals/README.md`'s underlying claim is not corrected.** Its characterization of
  the extension's shape as "no-task-type" is already inaccurate (the extension has both
  `task_type` and `routing_agents`). The identifier is renamed; correcting the claim is recorded
  as a follow-up, not silently carried forward as true either.
- All cloud-offload content, and the ModelChecker repository, per the task description's LEFT OUT.
- No new extension-rename guide is written. The report's Context Extension Recommendation (a named
  rename procedure in `docs/guides/creating-extensions.md`) is recorded as a follow-up.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| `lint-agent-contracts.sh` is edited concurrently by two other open records on different content | H | M | Phase 6 re-reads the file LIVE immediately before editing, locates the six entries by string rather than by the plan-time line numbers, and changes only array values |
| The two fixture test files drift out of lockstep with the lint script's arrays | H | M | Phase 6 treats lint + both tests as one unit; `test-lint-agent-contracts.sh` also SYNTHESIZES a fixture at the literal path, and `test-lint-agent-contracts-heartbeat.sh` carries an awk patch keyed on it — both enumerated as tasks |
| The three-part collapsed-blocks rename leaves a dangling reference | M | M | Phase 6 renames the physical `.txt`, `registry.tsv`'s row (columns 3 AND 4), and `core/manifest.json`'s `provides` entry as one atomic batch |
| A mechanical rename corrupts the `Z1`/`Z2`/`Z3`/`Z4` test-case labels in two unrelated suites | M | M | Phase 1's per-file verdict record names both files `unrelated`; no global substitution is ever run |
| `routing_agents` alias added to only some ops | H | L | `lint-routing-wiring.sh` Check A FAILs a `research` key with no `plan`/`implement` counterpart and Check B FAILs a value naming a non-existent agent file — Phase 2 adds the `z3` key to all three ops and gate 7 is asserted absolutely |
| Core-extension edits leave the deployed `.claude/` tree stale, turning gates 3/5/13 red mid-plan | M | H | Phases 5 and 6 defer those three gates BY NAME to Phase 7; Phase 7 redeploys and then asserts them absolutely |
| A migration note phrased as draft history adds record-versioning advisories | M | M | Phase 4 phrases migration in present/imperative terms, with an explicit prohibition on `previously`/`formerly`/`no longer`/`used to` |
| `on_demand: true` combined with a non-empty `load_when` is unprecedented | M | M | Measured: 156 `on_demand` entries exist and **none** has a non-empty `load_when.task_types`. The Decisions section below rejects that combination; discovery uses `topics` plus the `EXTENSION.md` pointer instead |

## Decisions

- **The extension keeps routing; it is a hybrid, not a pure capability extension.** `git` and
  `sapience` are `routing_exempt: true` with `task_type: null` and no `routing_agents`.
  Reproducing that wholesale would contradict the task description's explicit instruction to keep
  the task type and its two agents, and `extension-development.md` forbids `keyword_overrides` on
  a routing-exempt extension with no routing block. The extension therefore keeps
  `task_type: "solver"` with a full `routing_agents` block AND gains a documented non-routing
  route.
- **The non-routing route is an `EXTENSION.md` "Context Pointers" section, not an
  `index-entries.json` `load_when`/`on_demand` restructuring.** `EXTENSION.md` is merged into the
  root `CLAUDE.md`, which every agent reads at session start — the same mechanism every other
  extension's own Context Pointers list already uses, and sufficient for a route "stated in
  EXTENSION.md".
- **`on_demand: true` is NOT added to the solver context entries.** Measured across every
  extension's `index-entries.json`: 156 entries carry `on_demand: true` and not one of them has a
  non-empty `load_when.task_types`. Combining the two would be the first such entry in the
  codebase, with untested gating semantics, in exchange for a second discovery route the primary
  one already covers. `topics` (365 existing uses) is added instead for keyword/topic-query
  discovery.
- **Both alias mechanisms are implemented, because they cover different moments.**
  `keyword_overrides.solver.aliases: ["z3"]` is consumed by `task-type-detect.sh`'s
  `_dtd_alias_remap` at `/task` creation and cannot reach an already-persisted record; a duplicate
  `"z3"` key in all three `routing_agents` ops keeps an already-created `task_type: "z3"` record
  dispatchable. Neither substitutes for the other.
- **`generate-context-line-counts.sh` is invoked in its SOURCE-STORE form, not the deployed
  mirror.** Phase 5 edits that script's source copy, so naming the deployed
  `.claude/scripts/` copy before Phase 7's redeploy would resolve its content from a tree this
  plan has already made stale. The source-store form is a true read at every phase.
- **`generate-context-line-counts.sh`'s stale "six extensions" claim is corrected, not renamed
  through.** Its header comment asserts the `line_count` KEY is entirely absent from every entry
  for six extensions including this one; measured false — `project/z3/domain/z3-api.md` carries
  `line_count: 107`. Renaming the member would perpetuate a demonstrably wrong claim, so Phase 5
  drops the stale member and adjusts the count instead.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 5, 6 | 2 (5 and 6 also 1) |
| 4 | 4 | 3 |
| 5 | 7 | 4, 5, 6 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Census and the File-by-File Verdict Record [NOT STARTED]

**Goal**: Re-derive the cross-reference census at HEAD and write the authoritative per-file verdict
record that Phases 2, 5, and 6 execute against, so no phase ever runs a global substitution.

**Tasks**:

- [ ] Re-derive the census case-INSENSITIVELY:
      `git grep -li 'z3' -- 'agent-system/' | grep -v '^agent-system/extensions/z3/'`. Record the
      live count. A case-SENSITIVE grep under-reports by one and must not be used.
- [ ] Enumerate filename-only matches separately — they are invisible to every content grep:
      `git ls-files 'agent-system/*' | grep -i z3 | grep -v '^agent-system/extensions/z3/'`.
- [ ] Write `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md`
      with one row per file: path, the exact occurrence(s) quoted, the verdict, and — for an
      `identity` row — the replacement string.
- [ ] Assign every file one of exactly four verdicts, and justify each non-`identity` verdict in
      one line:
      - `library` — leave untouched: `extensions/python/context/project/python/domain/model-checker-api.md`,
        `.../domain/theory-lib-patterns.md`, `.../patterns/semantic-evaluation.md`, and
        `extensions/python/index-entries.json` (whose `"z3"` is a keyword describing
        `model-checker-api.md`'s subject matter).
      - `unrelated` — leave untouched: `extensions/core/scripts/tests/test-git-commit-scoped.sh`
        and `extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`, where `Z1`/`Z2`/`Z3`/
        `Z4` are each suite's own sequential case labels, not the solver.
      - `out-of-scope-identity` — a genuine identity reference deliberately excluded:
        `extensions/core/context/patterns/bounded-build-waiter.md`.
      - `identity` — everything else, including `extensions/core/scripts/assess-repo-health.sh`
        (the file the case-sensitive grep missed).
- [ ] Record the `.opencode/extensions/z3/` exclusion in the same record with its grounds: tracked,
      14 files, 8 of 14 differing from the source store under `diff -rq`, no live writer, no gate
      corpus coverage.
- [ ] Record, as a follow-up rather than work: `extensions/approvals/README.md`'s "no-task-type"
      characterization is already inaccurate, and the report's recommendation to document a named
      extension-rename procedure in `docs/guides/creating-extensions.md`.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: the phase writes one new `specs/**` markdown record with no executable
surface, and the selector — run once over that single path — returned `__FULL_SWEEP__` as its
entire output, which under sub-case (a) (`specs/**`, not a report/plan/summary artifact) makes the
`prose` row's diff read-through the honest covering check.

**Scope Hypothesis**: the census is **37** content-matching files plus **1** filename-only match,
measured at plan time against starting commit `84274fbce`. The research report
(`reports/01_solver-extension-identity.md`) and the task description both carry **36** from a
case-SENSITIVE grep; the 37th is `extensions/core/scripts/assess-repo-health.sh`. Confirm by
re-running both enumeration commands above at HEAD; if either count differs, the record states the
live count and names each added or removed file rather than silently adopting this figure.

**Files to modify**:

- `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md` - new; the
  per-file verdict table, the four-category justifications, and the two recorded follow-ups

**Verification**:

- The record contains exactly as many rows as the live census enumerates, with no file
  unverdicted — check by diffing the record's path column against the enumeration output.
- Each of the four category totals is stated in the record and sums to the live count.
- Diff read-through confirming every changed hunk lies inside this one new `specs/**` file
  (`git status --short` shows no other path touched).

---

### Phase 2: Rename the Extension in Place and Rewire Its Manifest [NOT STARTED]

**Goal**: `agent-system/extensions/z3/` becomes `agent-system/extensions/solver/` with renamed
agents, skills, and context root; `task_type: "solver"` is declared alongside a working `z3`
routing alias; and `keyword_overrides` detects the type from a description.

**Tasks**:

- [ ] `git mv agent-system/extensions/z3 agent-system/extensions/solver`.
- [ ] `git mv` the two agent files to `agents/solver-research-agent.md` and
      `agents/solver-implementation-agent.md`; the two skill directories to
      `skills/skill-solver-research/` and `skills/skill-solver-implementation/`; and
      `context/project/z3/` to `context/project/solver/`.
- [ ] `manifest.json`: set `name`, `task_type` to `solver`; rewrite `description` to name both
      backends; update `provides.agents`, `provides.skills`, and `provides.context`
      (`project/solver`).
- [ ] `manifest.json` `routing_agents`: declare a `solver` key under each of `research`, `plan`,
      and `implement`, AND a duplicate `z3` key under each of the same three ops, every value
      naming the renamed agent files (`solver-research-agent`, `planner-agent`,
      `solver-implementation-agent`). Both constraints are enforced: `lint-routing-wiring.sh`
      Check A FAILs a `research` key with no `plan`/`implement` counterpart, and Check B FAILs any
      value naming an agent file that does not exist in the source store.
- [ ] `manifest.json` `merge_targets.claudemd.section_id`: `extension_z3` becomes
      `extension_solver`.
- [ ] `manifest.json`: add a `keyword_overrides.solver` block with MULTI-WORD phrases only — e.g.
      `"smt solver"`, `"z3 constraint"`, `"cvc5 proof"`, `"smt encoding"`, `"quantifier
      instantiation"`, `"bitvector constraint"` — and `aliases: ["z3"]`. Single bare words are the
      false-positive risk `extension-development.md` warns about explicitly.
- [ ] `index-entries.json`: rewrite every `path` from `project/z3/**` to `project/solver/**`,
      every `load_when.agents` entry to the renamed agents, and `load_when.task_types` to
      `["solver", "z3"]` so an already-persisted record of the old type still loads the context.
- [ ] `opencode-agents.json`: rename the agent keys/values.
- [ ] Inside the renamed agent and skill bodies, rename every IDENTITY string (the agent's own
      `name:` frontmatter, skill names, routing references, `task_type` values, and
      `context/project/z3/` paths). Leave every reference to the Z3 SOLVER LIBRARY itself (its
      Python API, its options, its tactics) exactly as written — those are legitimate subject
      matter, and the Phase 1 record is the authority for which is which.
- [ ] Re-read the Phase 1 record before starting, and tick off each identity row it assigns to
      this phase.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths is the covering check — the selector, run once over the whole declared set,
returned a MIXED output (real suite basenames alongside the sentinel, so no sentinel claim is
made), and the renamed routing keys and agent filenames are call sites spanning multiple files,
which is exactly the `interface` row.

**Scope Hypothesis**: the extension is **14 files** and its `routing_agents` name exactly
`z3-research-agent`, `planner-agent`, and `z3-implementation-agent` — both figures re-derived at
plan time against starting commit `84274fbce` (see this plan's Premise Re-Validation table), where
they confirmed the task description's own GROUND paragraph unchanged. Confirm with
`find agent-system/extensions/z3 -type f | wc -l` and
`jq '.routing_agents' agent-system/extensions/z3/manifest.json` before the `git mv`; if the tree
has gained or lost a file, every added file gets its own identity verdict before the move rather
than being swept along by the directory rename.

**Files to modify**:

- `agent-system/extensions/z3/` - the removed source tree; every file moves out of it under `git mv`
- `agent-system/extensions/solver/manifest.json` - name, description, `task_type`, `provides`, `routing_agents` (both `solver` and `z3` keys in all three ops), `section_id`, new `keyword_overrides.solver`
- `agent-system/extensions/solver/index-entries.json` - entry paths, `load_when.agents`, `load_when.task_types`
- `agent-system/extensions/solver/opencode-agents.json` - agent keys and values
- `agent-system/extensions/solver/agents/solver-research-agent.md` - renamed; identity strings inside the body
- `agent-system/extensions/solver/agents/solver-implementation-agent.md` - renamed; identity strings inside the body
- `agent-system/extensions/solver/skills/skill-solver-research/SKILL.md` - renamed directory; identity strings inside the body
- `agent-system/extensions/solver/skills/skill-solver-implementation/SKILL.md` - renamed directory; identity strings inside the body

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --only-gate 6,7,26 "$(pwd)"`: PASS, 3 checks, 0 failures
  — ABSOLUTE, because all three were measured green at starting commit `84274fbce`.
- Direct SOURCE-STORE suite run, not the deployed mirror (the solver extension's source is edited
  and nothing is redeployed until Phase 7):
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-routing-resolution.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh`,
  exit status checked.
- `jq -e '.routing_agents | to_entries | all(.value | has("solver") and has("z3"))' agent-system/extensions/solver/manifest.json`
  exits 0, and every value names a file that exists under
  `agent-system/extensions/*/agents/`.
- Drift gates 3, 5, and 13 are legitimately ASSERTED here rather than deferred: the solver
  extension is not loaded in this repository (`.claude-extensions.json` lists approvals, core,
  email, git, lean, literature, nix, nvim, sapience), so renaming its source creates no
  deployed-vs-source drift. Confirm with
  `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 "$(pwd)"`: PASS, 4 checks, 0 failures.

---

### Phase 3: Widen the Context Tree So cvc5 Stands Beside z3 [NOT STARTED]

**Goal**: the five existing context files are generalised to both backends, three new files cover
backend selection, quantifier instantiation, and resource-unit measurement, and every rewritten
note's registration descriptions are reviewed against the new content.

**Tasks**:

- [ ] `context/project/solver/README.md`: index both backends and every file below; state that the
      tree is backend-neutral where it can be and names the backend explicitly where it cannot.
- [ ] `git mv` `domain/z3-api.md` to `domain/solver-apis.md`. KEEP the existing z3 Python API
      content — it is legitimate subject matter — and add the cvc5 counterpart alongside it, with
      SMT-LIB2 named as the backend-neutral target both accept.
- [ ] `domain/smt-patterns.md`: keep the existing z3 tactics content and generalise, adding the
      cvc5 equivalents where they exist and saying so where they do not.
- [ ] `patterns/constraint-generation.md` and `patterns/bitvector-operations.md`: keep the encoding
      patterns the files already carry and generalise them to both backends. These are the patterns
      the task description asks to be "kept and generalised", not replaced.
- [ ] New `domain/backend-selection.md`: how to choose when the host admits a choice, what each
      backend is stronger at, and the fact that a benchmark figure from one does not transfer to
      the other.
- [ ] New `patterns/quantifier-instantiation.md`: E-matching (trigger/pattern-driven, the oldest
      and most common, shared by both; user-supplied triggers sharpen precision); MBQI, including
      cvc5's MBQI-Enum and the documented caveat that MBQI combined with higher-order E-matching
      can cause early solver give-up on some problem classes; CEGQI for the restricted
      syntax-guided-synthesis-shaped problems it suits; enumerative instantiation and finite model
      finding, both completeness-oriented, both impractical as the domain grows, both usually
      pruned to the smallest sufficient instance set and combined with E-matching. Say what each is
      FOR, not merely what it is.
- [ ] New `patterns/resource-limits.md`: prefer resource-unit measurement to wall time. z3's
      `rlimit` counts internal operations and is deterministic for a fixed binary but only loosely
      correlated with wall time (a reported case consumed almost no rlimit over 60+ minutes, which
      is why rlimit and a timeout are used together in practice). cvc5 exposes
      `rlimit`/`rlimit-per` and `tlimit`/`tlimit-per`, the non-`-per` forms bounding the solver
      object's whole lifetime and the `-per` forms each individual check, with `rweight` available
      when the correlation drifts. State plainly that the two solvers' units are
      internally-consistent-per-binary proxies for work and are **not comparable to each other** —
      do not imply a shared metric.
- [ ] REGISTRATION-DESCRIPTION REVIEW, per rewritten note, reaching a stated conclusion for each
      rather than assuming either is stable: read that note's `index-entries.json` `summary`
      against the new content, and read its row in `agent-system/extensions/solver/README.md`
      against the new content. Record "updated" or "no change required, because ..." for every
      note. Note that `domain/z3-api.md`'s existing summary ("Z3 Python API reference and
      examples") and `domain/smt-patterns.md`'s ("SMT-LIB patterns and Z3 tactics") are both
      single-backend by construction and will not survive the widening unchanged.
- [ ] `index-entries.json`: add entries for the three new files; keep
      `load_when.task_types: ["solver", "z3"]`; add `topics` to every solver context entry so a
      keyword/topic query from a task of another type finds them. Do NOT add `on_demand: true` —
      see Decisions.
- [ ] Reconcile the derived `line_count` field from the SOURCE STORE, never the deployed mirror:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` and then
      `--write` if it reports drift.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths is the covering check — the selector, run once over the whole declared set,
returned a MIXED output (real suite basenames alongside the sentinel, so no sentinel claim is
made), and the edits are confined to one extension's own context tree and its own registry,
changing no externally visible routing key or agent filename.

**Scope Hypothesis**: the tree is expected to land at **8 files** (the 5 existing, with
`domain/z3-api.md` renamed to `domain/solver-apis.md`, plus 3 new). If the cvc5 material for
backend selection and resource limits reads better merged into one file than split across two, the
implementer merges and says so — the content obligations above are what must land, not the file
count. Confirm the final set with
`find agent-system/extensions/solver/context -type f | sort` and check it against
`jq -r '.entries[].path' agent-system/extensions/solver/index-entries.json | sort`; the two must
agree exactly.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/README.md` - indexes both backends and every file below
- `agent-system/extensions/solver/context/project/solver/domain/solver-apis.md` - renamed from `domain/z3-api.md`; z3 Python API kept, cvc5 counterpart and SMT-LIB2 added
- `agent-system/extensions/solver/context/project/solver/domain/smt-patterns.md` - generalised; cvc5 equivalents added
- `agent-system/extensions/solver/context/project/solver/domain/backend-selection.md` - new
- `agent-system/extensions/solver/context/project/solver/patterns/constraint-generation.md` - encoding patterns kept and generalised
- `agent-system/extensions/solver/context/project/solver/patterns/bitvector-operations.md` - encoding patterns kept and generalised
- `agent-system/extensions/solver/context/project/solver/patterns/quantifier-instantiation.md` - new
- `agent-system/extensions/solver/context/project/solver/patterns/resource-limits.md` - new
- `agent-system/extensions/solver/index-entries.json` - three new entries, `topics` added, `summary` reviewed per note, and the derived `line_count` field this phase moves for every edited note
- `agent-system/extensions/solver/README.md` - registration-description review target: the per-note rows read against the new content, with a stated conclusion for each

**Verification**:

- Direct SOURCE-STORE suite run:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-context-reachability.sh,test-lint-extension-readme-table.sh`,
  exit status checked.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  drift for any `agent-system/extensions/solver/**` entry.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,26 "$(pwd)"`: PASS, 0 failures — ABSOLUTE,
  both green at `84274fbce` and the solver extension is not deployed here, so no
  deployed-vs-source comparison is in play for its files.
- Every rewritten note has a recorded registration-description conclusion; a note with none is an
  incomplete phase, not a passing one.
- Content check, read not grepped: each of the four named obligations (backend selection, the five
  quantifier-instantiation strategies with what each is for, resource units preferred over wall
  time with the non-comparability stated, and the existing encoding patterns kept) is present.

---

### Phase 4: EXTENSION.md Capability Shape, README, and the Migration Note [NOT STARTED]

**Goal**: `EXTENSION.md` states, as merged `CLAUDE.md` text, how a task of another type reaches the
solver context without routing, which work is genuinely solver-subject and which is capability
consumption, and what a repository holding the old extension key must do.

**Tasks**:

- [ ] `EXTENSION.md`: write a `## Solver Extension` section carrying a Task-Type Routing table
      (`solver` → `solver-research-agent` / `planner-agent` / `solver-implementation-agent`),
      introduced explicitly as the route for work whose SUBJECT is a solver.
- [ ] `EXTENSION.md`: add a `### Context Pointers` subsection listing every
      `context/project/solver/**` path in plain backticks (the read-on-demand convention every
      other extension's own Context Pointers section already uses). State explicitly that this
      route touches neither `task_type` nor routing, and that a task of ANY type — the motivating
      case being `lean4` — reaches the context through it by `Read`ing the paths directly.
- [ ] `EXTENSION.md`: say which is which, concretely. A `lean4` task that needs an SMT encoding
      consumes the pointers. A task whose deliverable IS the solver interaction gets
      `task_type: solver` and the two agents.
- [ ] `EXTENSION.md`: state the shape against the `git`/`sapience` model — what this extension
      provides (agents, skills, context, a merged `CLAUDE.md` section) and what it deliberately
      does not (no commands, no hooks, no scripts, no settings fragment) — and that it is a hybrid
      rather than a pure capability extension precisely because it keeps routing, unlike those two.
- [ ] `EXTENSION.md`: state the migration. A repository holding a `z3` key in
      `.claude-extensions.json` has an ORPHANED key once the source directory is named `solver`;
      `scripts/check-consumer-freshness.sh` detects digest staleness for a still-registered
      extension and cannot repair a key that resolves nowhere. Give the one-time per-repository
      action: uninstall the `z3` entry, then load `solver` via the extension picker or
      `bash .claude/scripts/deploy-headless.sh`. Say that a record already carrying
      `task_type: "z3"` stays dispatchable through the manifest's duplicate `z3` routing key, and a
      new description mentioning the old name still resolves through
      `keyword_overrides.solver.aliases`.
- [ ] `README.md`: carry the same migration instruction in the Installation section, where a reader
      regenerating an old deploy will actually meet it, and bring the extension's own doc rows in
      line with Phase 3's final file set.
- [ ] PHRASING CONSTRAINT, both files: write the migration in present/imperative terms. Do NOT
      write `previously`, `formerly`, `no longer`, `used to`, `renamed from`, or `supersedes` —
      `.claude/rules/no-record-versioning-in-deliverables.md` applies to these files and
      `check-record-versioning.sh` flags that phrasing. Name the old key as a condition to check
      for (`a repository whose .claude-extensions.json carries a z3 key`), not as a past state.
- [ ] PHRASING CONSTRAINT, both files: no task-number references, per
      `.claude/rules/no-task-references-in-deliverables.md`. Cite durable anchors only.
- [ ] Re-read `agent-system/extensions/solver/README.md` as Phase 3 left it before editing, so the
      registration-description conclusions Phase 3 recorded are preserved rather than overwritten.

**Timing**: 1.25 hours

**Depends on**: 3

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/solver/EXTENSION.md agent-system/extensions/solver/README.md` is the
covering check — the selector, run once over both paths, returned real suite basenames with no
sentinel at all, and both files are prose with no executable surface.

**Files to modify**:

- `agent-system/extensions/solver/EXTENSION.md` - the merged `CLAUDE.md` section: routing table, Context Pointers route, solver-subject vs. capability-consumption distinction, shape statement against the git/sapience model, migration instruction
- `agent-system/extensions/solver/README.md` - Installation-section migration instruction; doc rows aligned to Phase 3's final file set

**Verification**:

- `bash .claude/scripts/check-record-versioning.sh`, exit status checked: BLOCKING
  **baseline-unchanged at 3** against the baseline measured at starting commit `84274fbce`, AND
  zero ADVISORY occurrences whose path is either of this phase's two declared files. The repo-wide
  963 ADVISORY total is NOT pinned (renaming files legitimately moves advisory paths), and an
  absolute "exits 0" is not asserted — the 3 BLOCKING findings are pre-existing `lua/**` document
  titles outside this task's edit surface.
- `bash .claude/scripts/check-task-references.sh`: PASS, 0 occurrences — ABSOLUTE, green at
  `84274fbce`.
- `bash .claude/scripts/verify-deploy.sh --only-gate 26 "$(pwd)"`: PASS — ABSOLUTE.
- Read-through check, not a grep: `EXTENSION.md` answers, in its own text, "how does a `lean4`
  task reach this context?" and "which work gets `task_type: solver`?" without a reader having to
  consult another file.
- Diff read-through confirming every changed hunk lies inside the two declared prose files.

---

### Phase 5: Cross-Extension Identity References [NOT STARTED]

**Goal**: every identity reference to this extension outside its own directory — routing-table
rows, catalog rows, curated path arrays, index `load_when.agents`, prose enumerations, and script
usage examples — carries the new name, with each library and unrelated reference demonstrably
untouched.

**Tasks**:

- [ ] Work from the Phase 1 verdict record, file by file. Never run a global substitution across
      the tree: two files in the census use `Z3` as a test-case label and four describe the Z3
      library.
- [ ] `extensions/README.md`: the catalog row (`| z3 | z3 | Z3 SMT solver | ... |`) becomes the
      solver row, with the description naming both backends and the link pointing at
      `solver/README.md`.
- [ ] `extensions/core/context/routing.md`: the routing-table row
      (`z3 | skill-z3-research | skill-z3-implementation`).
- [ ] `extensions/core/scripts/lib/task-type-detect.sh`: the weak-signal table row
      `"z3|z3,smt,solver,constraint"`. Note the row already lists `solver` among its own detection
      keywords, so the keyword list needs reconsidering alongside the key, not just the key.
- [ ] `extensions/core/index-entries.json`: the `z3-implementation-agent` entry in a
      `load_when.agents` array.
- [ ] `extensions/core/merge-sources/claudemd.md`: the Extension Task Types prose enumeration.
- [ ] `extensions/core/docs/docs-README.md`, `extensions/core/docs/guides/creating-extensions.md`
      (two sites: the "specialized tool" example list and the README-template simple-extension
      classification), and `extensions/core/templates/extension-readme-template.md`.
- [ ] `extensions/core/agents/roadmap-agent.md` and
      `extensions/core/context/guides/hard-mode-routing.md`: the `(lean4, z3)`
      formal-verification-type lists.
- [ ] `extensions/core/context/contracts/anti-analysis.md` and `.../wrap-up.md`: the `z3:`
      domain-specialization bullets.
- [ ] `extensions/core/context/contracts/modified-files-bullet.md` and
      `.../plan-status-ownership.md`: the literal agent paths.
- [ ] `extensions/core/context/contracts/no-task-references-bullet.md`,
      `extensions/core/context/patterns/skill-lifecycle.md`,
      `extensions/core/context/patterns/telemetry-meta-submode.md`, and
      `extensions/core/context/standards/git-staging-scope.md`: the prose enumerations.
- [ ] `extensions/core/scripts/install-extension.sh`,
      `extensions/core/scripts/uninstall-extension.sh`, and
      `extensions/core/scripts/lib/extension-install-lib.sh`: the `.claude/extensions/z3` usage
      examples.
- [ ] `extensions/core/scripts/lib/engine-written-state-paths-lib.sh`: the
      `agent-system/extensions/z3/index-entries.json` path literal.
- [ ] `extensions/core/scripts/assess-repo-health.sh`: the `Z3` entry in the domain enumeration
      comment at line 20 — the file the case-sensitive census missed.
- [ ] `extensions/core/scripts/generate-context-line-counts.sh`: the header comment claims the
      `line_count` KEY is entirely absent from every entry for six extensions including this one.
      Measured false — `project/z3/domain/z3-api.md` carries `line_count: 107`. DROP the stale
      member and adjust the stated count rather than renaming a demonstrably wrong claim through.
- [ ] `extensions/approvals/README.md`: rename the identifier in the "minimal shape" sentence.
      Do NOT correct the underlying claim (the shape it describes is already inaccurate); the
      Phase 1 record carries it as a follow-up.
- [ ] Reconcile the derived `line_count` field from the SOURCE STORE, never the deployed mirror:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check`, then
      `--write` if it reports drift for any `extensions/core/context/**` file this phase edited.
- [ ] Do NOT touch `extensions/core/context/patterns/bounded-build-waiter.md`,
      `extensions/core/scripts/tests/test-git-commit-scoped.sh`,
      `extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh`, or any file under
      `extensions/python/`.

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths is the covering check — the selector, run once over the whole declared set,
returned a MIXED output (real suite basenames alongside the sentinel, so no sentinel claim is
made), and the renamed routing keys, agent filenames, and path literals are call sites spanning 25
files in three extensions.

**Scope Hypothesis**: **25 files** are edited in this phase — the live census minus the extension's
own 14 files, minus the 4 library files, the 2 unrelated files, the 1 out-of-scope file, and the 6
files Phase 6 owns. The per-file figure is carried from the plan-time census of 37 recorded above
(itself a correction of the 36 in `reports/01_solver-extension-identity.md`). Confirm against the
Phase 1 verdict record's own identity rows before starting; if the record assigns a different set,
the record governs and this count is wrong.

**Files to modify**:

- `agent-system/extensions/README.md` - the catalog row
- `agent-system/extensions/approvals/README.md` - the identifier in the "minimal shape" sentence; the underlying claim deliberately left
- `agent-system/extensions/core/agents/roadmap-agent.md` - the formal-verification-type list
- `agent-system/extensions/core/context/contracts/anti-analysis.md` - the domain-specialization bullet
- `agent-system/extensions/core/context/contracts/modified-files-bullet.md` - the literal agent path
- `agent-system/extensions/core/context/contracts/no-task-references-bullet.md` - the prose enumeration
- `agent-system/extensions/core/context/contracts/plan-status-ownership.md` - the literal agent path
- `agent-system/extensions/core/context/contracts/wrap-up.md` - the domain-specialization bullet
- `agent-system/extensions/core/context/guides/hard-mode-routing.md` - the formal-verification-type list
- `agent-system/extensions/core/context/patterns/skill-lifecycle.md` - the naming-convention enumeration
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` - the extension-directory enumeration
- `agent-system/extensions/core/context/routing.md` - the routing-table row
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - the enumeration of extensions sharing the template
- `agent-system/extensions/core/docs/docs-README.md` - the domain-extension list
- `agent-system/extensions/core/docs/guides/creating-extensions.md` - two sites: the specialized-tool example list and the simple-extension classification
- `agent-system/extensions/core/index-entries.json` - the `load_when.agents` entry, plus the derived `line_count` for every `context/**` file this phase edits
- `agent-system/extensions/core/merge-sources/claudemd.md` - the Extension Task Types enumeration
- `agent-system/extensions/core/scripts/assess-repo-health.sh` - the domain enumeration comment at line 20
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh` - the stale "six extensions" null-`line_count` claim: member dropped, count adjusted
- `agent-system/extensions/core/scripts/install-extension.sh` - the usage example
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - the `index-entries.json` path literal
- `agent-system/extensions/core/scripts/lib/extension-install-lib.sh` - the usage example
- `agent-system/extensions/core/scripts/lib/task-type-detect.sh` - the weak-signal table row key and its keyword list
- `agent-system/extensions/core/scripts/uninstall-extension.sh` - the usage example
- `agent-system/extensions/core/templates/extension-readme-template.md` - the simple-extension classification example

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --only-gate 6,7,26 "$(pwd)"`: PASS, 3 checks, 0 failures
  — ABSOLUTE, all three measured green at `84274fbce`.
- `bash .claude/scripts/check-task-references.sh`, exit status checked: PASS, 0 occurrences —
  ABSOLUTE.
- `bash .claude/scripts/check-record-versioning.sh`, exit status checked: BLOCKING
  **baseline-unchanged at 3** against `84274fbce`, AND zero ADVISORY occurrences whose path is one
  of this phase's 25 declared files. An absolute "exits 0" is not asserted and the repo-wide 963
  ADVISORY total is not pinned.
- Direct SOURCE-STORE suite run:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-task-type-detect.sh,test-assess-repo-health.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh`,
  exit status checked.
- `git diff --stat` touches none of: `bounded-build-waiter.md`, `test-git-commit-scoped.sh`,
  `test-lean-challenge-snapshot.sh`, any `extensions/python/` path.
- **Drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 7, the redeploy phase.** This phase
  commits correct source-store edits to the `core` extension, which IS loaded in this repository,
  so the deployed `.claude/` mirror goes stale until Phase 7 regenerates it. An absolute pass on
  those three before Phase 7 runs is not asserted. The source `index-entries.json` `line_count`
  staleness this phase's own doc edits cause is NOT deferred — it is fixed in this phase via the
  source-store `generate-context-line-counts.sh --write` task above.

---

### Phase 6: Agent-Contract Lint Triad and the Collapsed-Blocks Rename [NOT STARTED]

**Goal**: the six curated in-scope arrays, the two fixture test files that assert against them in
lockstep, and the three-part collapsed-blocks rename all carry the new paths — a value-only edit
that does not restructure territory other open records own.

**Tasks**:

- [ ] RE-READ `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` LIVE immediately
      before editing. Two other open records edit this file on its contract-BULLET content; this
      phase changes only the path VALUES inside the six curated arrays and must not restructure
      what they own. Locate each occurrence by STRING, not by the plan-time line numbers (341,
      716, 785, 869, 1265 for `z3/agents/z3-implementation-agent.md`; 1525 for
      `z3/agents/z3-research-agent.md`) — those drift on every edit.
- [ ] Edit each of the six array entries to the renamed agent path.
- [ ] `test-lint-agent-contracts.sh`, every site: the fixture-creation `mkdir -p
      "$WORKDIR/agent-system/extensions/z3/agents"`, the heredoc that WRITES a fixture file at
      that path, the fixture's own `name:`/`description:` frontmatter, the array near line 1556,
      and every `grep -qF` assertion and `common_test_pass`/`common_test_fail` message naming the
      literal path.
- [ ] `test-lint-agent-contracts-heartbeat.sh`, every site: the array entry near line 79, the awk
      patch regex keyed on the literal path near line 193, the two post-patch guard `grep`s, and
      every assertion message. Note the array is
      `HEARTBEAT_ADOPTION_MIGRATION_INVENTORY_DATED_20261008`: despite the dated name, its entries
      are LIVE path keys Check I loops over, not a frozen record of file content — so the path must
      track the rename or Check I silently stops covering the file.
- [ ] Three-part atomic rename, treated as one unit: `git mv` the fixture
      `row7-z3-skills-skill-z3-implementation-SKILL.txt` to its solver-named counterpart; update
      `registry.tsv`'s row (BOTH column 3, the source path, AND column 4, the fixture filename);
      and update `extensions/core/manifest.json`'s `provides` entry naming the fixture. The
      fixture's BODY is generic boilerplate and needs no content change — confirmed by reading it.
- [ ] Confirm no dangling reference remains:
      `grep -rn 'row7-z3' agent-system/` returns nothing, and every path named in `registry.tsv`
      exists on disk.

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths is the covering check — the selector, run once over the whole declared set,
returned a MIXED output (real suite basenames alongside the sentinel, so no sentinel claim is
made), and the renamed path literal is a call site spanning six files that must move in lockstep.

**Commit Mode**: atomic-batch

**Scope Hypothesis**: six files are edited and the collapsed-blocks rename is a three-part unit
(physical `.txt`, `registry.tsv` row columns 3 and 4, `core/manifest.json` `provides` entry). The
six `lint-agent-contracts.sh` occurrences and the per-test site counts are carried from the
plan-time measurement recorded in this plan's Premise Re-Validation table; re-derive with
`grep -n 'z3' agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-heartbeat.sh`
immediately before editing, since a concurrent record's landed edit can move or add sites. The
`atomic-batch` commit mode is declared because the lint script's arrays, the two test files'
assertions, and the three-part fixture rename are red at every intermediate per-file state and
green only together.

**Files to modify**:

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - six curated-array path values only; the contract-bullet content left untouched
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - fixture creation path, fixture frontmatter, the in-scope array, and every assertion/message naming the literal path
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-heartbeat.sh` - the array entry, the awk patch regex and its two guard greps, and every assertion/message
- `agent-system/extensions/core/scripts/lint/collapsed-blocks/registry.tsv` - the row's column 3 source path and column 4 fixture filename
- `agent-system/extensions/core/scripts/lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt` - the removed fixture filename (`git mv` source); body unchanged
- `agent-system/extensions/core/scripts/lint/collapsed-blocks/row7-solver-skills-skill-solver-implementation-SKILL.txt` - the renamed fixture (`git mv` target); body unchanged
- `agent-system/extensions/core/manifest.json` - the `provides` entry naming the collapsed-blocks fixture

**Verification**:

- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`, exit status checked:
  **exit 0 with `Failed: 0`** — ABSOLUTE. Measured at `84274fbce`: exit 0, Passed 541, Warnings 12,
  Failed 0. Only the exit status and `Failed: 0` are pinned; the Passed and Warnings counts are
  not, since the rename legitimately moves them.
- Direct SOURCE-STORE suite run:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-blockers-admission.sh,test-lint-agent-contracts-handoff-section.sh,test-manifest-scripts-sync.sh,test-script-inventory.sh`,
  exit status checked.
- `bash .claude/scripts/verify-deploy.sh --only-gate 6 "$(pwd)"`: PASS — ABSOLUTE, green at
  `84274fbce`.
- `grep -rn 'row7-z3' agent-system/` returns nothing, and every path `registry.tsv` names exists.
- `git diff` on `lint-agent-contracts.sh` shows changed lines ONLY inside the six curated arrays —
  no contract-bullet text altered.
- **Drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 7**, for the same reason Phase 5 states:
  this phase's correct source-store edits to the loaded `core` extension leave the deployed mirror
  stale until Phase 7 regenerates it.

---

### Phase 7: Install/Uninstall Rehearsal, Redeploy, and Closing Verification [NOT STARTED]

**Goal**: the renamed extension installs and uninstalls cleanly, the deployed tree is regenerated
so the drift gates Phases 5 and 6 deferred discharge absolutely, the census is confirmed fully
spent, and the complete gate set is handed to the orchestration close.

**Tasks**:

- [ ] Confirm the census is discharged, using an INDEPENDENT enumeration rather than the Phase 1
      record's own list (so the sweep cannot confirm itself):
      `git grep -li 'z3' -- 'agent-system/'`. Every remaining hit must fall in exactly one of four
      buckets, each identified by reading the hit: the 4 library files; the 2 unrelated
      test-case-label files; `bounded-build-waiter.md`; or a legitimate reference to the Z3 SOLVER
      LIBRARY inside `agent-system/extensions/solver/**` (its Python API, options, or tactics). Any
      other hit is an unfinished rename and is fixed before this phase closes.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-install-uninstall-extension.sh`,
      exit status checked. Confirmed z3-free and fixture-based at plan time (`grep -c 'z3'` → 0),
      so it exercises install/uninstall mechanics without the solver extension needing to be
      loaded anywhere.
- [ ] Rehearse the REAL extension as well, since the harness above runs on a synthetic fixture
      tree: install `solver` into a fresh scratch git repository under the scratchpad with
      `bash agent-system/extensions/core/scripts/install-extension.sh`, confirm the declared
      artifacts (both agents, both skills, the context tree, the merged `CLAUDE.md` section, the
      merged index entries) appear, then uninstall and confirm the tree is clean. Record what was
      observed, including anything that did not round-trip.
- [ ] **REDEPLOY, AND DO IT BEFORE ANY STEP BELOW THAT RESOLVES FROM `.claude/**`**:
      `bash agent-system/extensions/core/scripts/deploy-headless.sh "$(pwd)"`. Every task above
      this line uses the source-store form of each script deliberately — Phase 5 edits
      `generate-context-line-counts.sh`'s source, so a deployed-tree invocation before this point
      would resolve stale logic and overwrite the edit silently. Every task and criterion below
      this line may legitimately resolve the deployed tree.
- [ ] Reconcile the derived `line_count` field against the regenerated tree:
      `bash .claude/scripts/generate-context-line-counts.sh --check`, and `--write` if it reports
      drift for any `agent-system/extensions/solver/**` or `agent-system/extensions/core/**` entry.
- [ ] Confirm `.opencode/extensions/z3/` receives no mirrored change, and record the conclusion
      with its grounds (tracked, 14 files, 8 of 14 differing from the source store under
      `diff -rq`, reached by no live writer, covered by no gate's `input_corpus`) in the summary.
      The task description does not ask about it, so the conclusion is stated rather than left as
      a silent omission.
- [ ] Confirm the two deliberate carry-forwards are recorded, not silently absorbed, in the
      summary: `extensions/approvals/README.md`'s inaccurate shape characterization, and
      `bounded-build-waiter.md`'s now-stale identity row left to the record that owns the file.

**Timing**: 1.25 hours

**Depends on**: 4, 5, 6

**Verification Tier**: full

**Scope Hypothesis**: the post-rename census residue is expected to be the 4 library files, the 2
unrelated test-label files, `bounded-build-waiter.md`, and some number of legitimate Z3-library
references inside `agent-system/extensions/solver/**` — the last of which has no predicted count,
because Phase 3 decides how much z3-specific API material the widened tree keeps. The three fixed
buckets are carried from this plan's Premise Re-Validation table; the independent `git grep -li`
enumeration above is what actually decides, and a hit outside all four buckets is an unfinished
rename regardless of this prediction. If the `line_count` reconciliation reports drift,
`agent-system/extensions/solver/index-entries.json` and
`agent-system/extensions/core/index-entries.json` are rewritten by `--write` — both declared below
as contingency paths even though neither may change.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/solver/index-entries.json` - contingency: `line_count` reconciliation if `generate-context-line-counts.sh --check` reports drift after the redeploy
- `agent-system/extensions/core/index-entries.json` - contingency: the same reconciliation for core's own entries

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 "$(pwd)"`: PASS, 4 checks, 0 failures
  — **ABSOLUTE**, because all three were measured green at starting commit `84274fbce` and the
  redeploy has now landed. This is the discharge point for the drift-gate deferrals Phases 5 and 6
  stated.
- `bash .claude/scripts/verify-deploy.sh --only-gate 6,7,26 "$(pwd)"`: PASS, 3 checks, 0 failures
  — ABSOLUTE.
- `bash .claude/scripts/check-task-references.sh`, exit status checked: PASS, 0 occurrences —
  ABSOLUTE, green at `84274fbce`.
- `bash .claude/scripts/check-record-versioning.sh`, exit status checked: BLOCKING
  **baseline-unchanged at 3** against `84274fbce` (the three pre-existing `lua/**` V2/V3 document
  titles, outside this task's edit surface), AND zero ADVISORY occurrences whose path lies under
  `agent-system/extensions/solver/` or is one of the files Phases 5 and 6 declared. An absolute
  "exits 0" is not asserted; the repo-wide 963 ADVISORY total is not pinned.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-install-uninstall-extension.sh`,
  exit status checked: PASS.
- The scratch-repository install/uninstall rehearsal is recorded with what was observed on both
  legs, not merely asserted to have passed.
- `git grep -li 'z3' -- 'agent-system/'` produces no hit outside the four buckets named in the
  tasks above.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over this phase's own touched paths as explicit
  arguments — legitimate here, and only here, because the redeploy has landed so the deployed
  mirror it resolves against is current) plus the gate selections above; the COMPLETE gate set is
  explicitly **DEFERRED to the orchestration close** (the once-per-invocation batch-gate stage),
  never forgiven. Under a standalone, non-orchestrated run with no Move 4 to defer to, run
  `bash .claude/scripts/verify-deploy.sh "$(pwd)"` directly instead.

---

## Testing & Validation

- [ ] The live census is re-derived case-insensitively and every file carries an explicit recorded
      verdict in one of the four categories.
- [ ] `agent-system/extensions/solver/` exists with both agents, both skills, and
      `context/project/solver/`; `agent-system/extensions/z3/` no longer exists.
- [ ] `manifest.json` declares `task_type: "solver"` and carries BOTH a `solver` and a `z3` key
      under each of `routing_agents.research`, `.plan`, and `.implement`, every value naming an
      existing agent file.
- [ ] `keyword_overrides.solver` carries multi-word phrases and `aliases: ["z3"]`.
- [ ] The context tree covers backend selection, all five quantifier-instantiation strategies with
      what each is for, resource-unit measurement in preference to wall time with the
      non-comparability of the two solvers' units stated explicitly, and the existing encoding
      patterns kept and generalised.
- [ ] `EXTENSION.md` states a route by which a `lean4`-typed task reaches the solver context
      without touching `task_type` or routing, and says which work is solver-subject and which is
      capability consumption.
- [ ] Both `EXTENSION.md` and `README.md` carry the migration instruction, in present/imperative
      phrasing, naming the orphaned-key problem and the uninstall-then-load action.
- [ ] Every rewritten context note has a recorded registration-description conclusion covering both
      its `index-entries.json` `summary` and its `README.md` row.
- [ ] `verify-deploy.sh --only-gate 3,5,6,7,13,26` PASSES absolutely after the redeploy.
- [ ] `check-task-references.sh` PASSES absolutely.
- [ ] `check-record-versioning.sh` is baseline-unchanged at 3 BLOCKING with no advisory
      attributable to a file this task declared.
- [ ] `lint-agent-contracts.sh` exits 0 with `Failed: 0`.
- [ ] `test-install-uninstall-extension.sh` passes, and the real extension round-trips through a
      scratch-repository install and uninstall.
- [ ] No file under `extensions/python/`, `bounded-build-waiter.md`,
      `test-git-commit-scoped.sh`, or `test-lean-challenge-snapshot.sh` is modified.
- [ ] **Operator-run, deferred by necessity**: a live end-to-end `/orchestrate` run of a
      `task_type: solver` record, and of an already-persisted `task_type: z3` record, to confirm
      both dispatch. An implementation agent dispatched BY `/orchestrate` cannot invoke
      `/orchestrate` (a nested invocation would mint a second session against the same
      `specs/state.json` and in-flight session registry this dispatch already holds). Phase 2's
      gate-7 assertion and `test-routing-resolution.sh` cover the static resolution; the live run
      is named here as a post-landing operator step and reported as such in the summary rather
      than silently dropped.

## Artifacts & Outputs

- `specs/790_solver_extension_identity_z3_cvc5/records/identity-reference-verdicts.md` — the
  per-file verdict record for the full census, the four-category justifications, and the recorded
  follow-ups.
- `agent-system/extensions/solver/` — the renamed extension: `manifest.json`,
  `index-entries.json`, `opencode-agents.json`, `EXTENSION.md`, `README.md`, two agents, two
  skills, and the widened `context/project/solver/` tree.
- 25 edited identity references across `extensions/README.md`, `extensions/approvals/`, and
  `extensions/core/`.
- The agent-contract lint triad and the three-part collapsed-blocks rename.
- A regenerated `.claude/` deploy tree (gitignored; not an artifact in version control).
- `specs/790_solver_extension_identity_z3_cvc5/summaries/01_*-summary.md` — the completion summary,
  carrying the install/uninstall rehearsal observations, the `.opencode/` exclusion conclusion, the
  two deliberate carry-forwards, and the operator-run deferral.

## Rollback/Contingency

The whole change is confined to `agent-system/extensions/**` plus `specs/790_*/` and a regenerated
gitignored `.claude/` tree, so reverting is ordinary git history work rather than a data-migration
problem. Per-phase commits (`per-substep` everywhere except Phase 6's declared `atomic-batch`) make
each phase independently revertible with `git revert`, which is the preferred route and needs no
snapshot.

If a revert must instead discard UNCOMMITTED work mid-phase, that is a genuine rollback: take the
snapshot first per `context/contracts/recovery.md`'s rollback rung, using the invocation shape and
out-of-scope override flag documented there, and only then run the destructive command. Do not
reach for a bare precautionary checkpoint — an ordinary defensive checkpoint before risky work uses
`git-snapshot.sh --no-revert`, which is durable without reverting the working tree.

Two contingencies are worth naming specifically. If a concurrent record lands a conflicting edit to
`lint-agent-contracts.sh` while Phase 6 is open, revert only Phase 6's atomic batch, re-read the
file live, and redo the value-only edit against the new content — the other five phases are
unaffected. If the redeploy in Phase 7 produces an unexpected tree, the deploy is idempotent and
re-runnable: `deploy-headless.sh --wipe "$(pwd)"` rebuilds from scratch while preserving
`settings.local.json` and every `.syncprotect`-listed path.
