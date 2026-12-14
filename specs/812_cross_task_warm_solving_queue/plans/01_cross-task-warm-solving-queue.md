# Implementation Plan: Task #812 - Cross task warm solving queue

- **Task**: 812 - Cross task warm solving queue
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: 810 (multi-target-per-run, completed), 827 (offload refuse-and-bound, completed)
- **Research Inputs**: specs/812_cross_task_warm_solving_queue/reports/01_cross-task-warm-solving-queue.md
- **Artifacts**: plans/01_cross-task-warm-solving-queue.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: 1fe6a49b98ea2224fd2253ef7df0d20ff6715e86

## Overview

Collect every cloud-sited solving target declared across the tasks of one `/orchestrate` batch
and surface them to each dispatch as one advisory, so a solver-intensive batch can be drained
through a single rented machine instead of one provision/teardown per task. The collection
happens entirely inside scripts the orchestrator lead invokes — never a plan read by the lead
itself — and the merged value is advisory, because the offload-vs-local choice is a standing,
deliberately implementation-time decision that a plan-time field cannot pre-empt. Done when the
collection site is decided and recorded, the warm-machine lifetime and disposal owner are
specified with a test that needs no rental, and a declared cross-task target set demonstrably
reaches a dispatch as a single merged advisory.

### Research Integration

Findings carried from `reports/01_cross-task-warm-solving-queue.md` and acted on here:

- The premise re-check demanded by the dependency task's own summary came back **partially
  false**: multi-target-per-run solves within-task target lists (one `--repo`, one `--package`,
  many `--target`), not cross-task collection. So this task is not pointless, but its realistic
  scope is narrower than a full warm-lease scheduler.
- The Context Flatness Constraint binds the orchestrator lead's own turn loop, not a Bash script
  the lead invokes. `plan-file-scope-harvest.sh` is a working precedent of exactly the shape
  needed: a script formalizes a per-phase `plan-format.md` field into a flat value the lead reads
  instead of the plan. This plan adds a second instance of that pattern.
- `no-offload-command-decision.md` records a standing ruling that the offload decision is reached
  implicitly and live, by whichever agent is already running the build. A harvested plan-time
  field can therefore only ever be an advisory; it cannot guarantee a merged call. That ruling is
  treated as standing and is not reopened.
- No two solver-offload runs have ever overlapped on this machine, and no `solver`/`lean4` task is
  currently active, so the heavier attach/detach warm-lease is gated on an observed collision
  rather than built speculatively.
- The orchestrator eager-load budget is over its own ceiling, so every narrative addition here
  routes to a non-eager `context/project/solver/**` destination, never to `SKILL.md`,
  `commands/*.md`, or a rule file.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch context, so no roadmap consultation was performed
and no roadmap phases are included.

### Recorded Gate Baseline

Measured at plan time against the starting commit named above, via
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
and `bash .claude/scripts/check-extension-docs.sh`:

| Gate | Verdict at starting commit | Baseline |
|------|---------------------------|----------|
| 3 — doc-lint (`check-extension-docs.sh`) | FAIL | exactly **1** issue: `deployed script content drift (deployed != extension source): scripts/orchestrate-triage-classify.sh` |
| 4 — task-reference lint (`check-task-references.sh`) | PASS | 0 findings (green; an absolute criterion is correct for this gate) |

The single gate-3 finding names a path this task never touches. Every criterion below that
invokes gate 3 is therefore phrased baseline-relative against this measured figure, never as an
absolute clean pass.

## Goals & Non-Goals

**Goals**:

- Decide, and record durably, where cross-task collection of cloud-sited solving targets happens,
  argued against the Context Flatness Constraint's actual boundary.
- Give a plan phase a structured, machine-harvestable way to declare the cloud-sited solve it
  intends (repository, root package, target names), parallel to `Files to modify`.
- Merge those declarations across the tasks one `/orchestrate` cycle dispatches, and deliver the
  merged set into each solver-typed dispatch's existing `<solver-cloud-context>` block.
- Specify a warm machine's lifetime and its disposal owner, and test that specification without
  renting anything.
- Make an actual cross-task overlap observable, so the heavier warm-lease mechanism is triggered
  by evidence rather than speculation.

**Non-Goals**:

- A live attach/detach warm lease that lets a machine outlive the process that created it. No
  ownership or liveness concept exists today to repurpose for it, and a leaked dedicated instance
  bills hourly. Explicitly deferred, gated on an observed overlap.
- Reopening the implicit-decision ruling in `no-offload-command-decision.md`. The advisory design
  here respects it; reopening it needs new evidence that the implicit route is failing.
- A parallel fleet or any scheduler across several machines. The account's dedicated-vCPU ceiling
  leaves no room for two full-size machines at once; this is a serial queue on one machine, stated
  as a premise rather than rediscovered.
- A replay gate spanning several runs, and cross-run failure accounting. Both belong to the
  deferred lease mechanism, not to the advisory.
- Any new eagerly-loaded prose in `SKILL.md`, `commands/*.md`, or a rule file.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Territory collision: this cycle's concurrent siblings touch `orchestrate-cycle-plan.sh` and `skill-orchestrate/SKILL.md` | H | H | Re-read each file immediately before editing; prefer `orchestrate-build-dispatch.sh` as the primary edit site; this plan touches no `SKILL.md` at all |
| `agent-system/extensions/core/manifest.json` already carries foreign uncommitted hunks from a sibling task | M | H | Phase 3 checks for foreign hunks before editing and, if any remain, lands the registration in the working tree but reports the deferred commit rather than staging another task's work |
| A new `--territory` payload key would perturb the sibling-territory byte-identity fixture | M | M | Deliberately avoided: the advisory travels on its own new flag, leaving `build_sibling_territory`'s output and `context/contracts/territory.md` untouched |
| The advisory is mistaken for a mandate to offload, contradicting the implicit-decision ruling | H | M | The rendered text says explicitly that it decides nothing and that neither task is obliged to offload; the decision record states the same |
| Harvesting a sibling's plan on every cycle adds per-cycle cost | L | M | One `ls` plus one bash parse per sibling, only for siblings dispatched to `implement`; empty result skips the flag entirely |
| Building the warm lease speculatively incurs real billing-liability surface for a scenario that may never occur | H | L | Not built; specified and gated on the overlap report added in Phase 5 |

## Decisions

1. **Collection happens in a script, not in the lead's turn loop.** The Context Flatness
   Constraint in `skills/skill-orchestrate/SKILL.md` forbids the lead reading `plans/*.md` during
   its loop; it does not bind a Bash script the lead invokes.
   `scripts/plan-file-scope-harvest.sh` already formalizes a different per-phase
   `context/formats/plan-format.md` field into a flat value the lead reads instead of the plan.
   This plan adds a second instance of that same shape rather than inventing a mechanism.
2. **The harvested value is read fresh at dispatch-composition time, not persisted to
   `specs/state.json`.** `file_scope` is persisted because the admission gate needs it before
   dispatch planning and across invocations; the cloud advisory is needed only at composition
   time, where the sibling's own plan file is readable. This removes a state-schema field, a new
   `update-task-status.sh` flag, and two postflight write-back sites from the design.
3. **The merged value is advisory, never a guarantee.** The decision recorded in
   `context/project/solver/domain/no-offload-command-decision.md` keeps the offload-vs-local
   choice live and implementation-time. A plan-time declaration therefore cannot promise that
   either task will actually offload, so the rendered text informs and never instructs.
4. **A warm machine's lifetime is the lifetime of the one run process that created it, and that
   process's `EXIT` trap is its disposal owner.** `dispose_owned_by_label` in
   `lib/solver-offload-dispose-lib.sh` is the single disposal authority behind all three teardown
   sites, and that guarantee holds per process only. No mechanism extends it, and this plan
   introduces none; the specification is written down and tested so that any future escape hatch
   has to name a disposal owner to pass.
5. **The advisory travels on its own dispatch flag rather than inside the `--territory`
   payload.** Extending the sibling-territory payload would perturb a documented shape in
   `context/contracts/territory.md` and the byte-identity regression fixture guarding it, for no
   gain; a dedicated empty-value-skips-flag parameter is strictly additive.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 5 | 2 (for 3), 1 (for 5) |
| 3 | 4 | 3 |
| 4 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Record the Collection-Site and Deferral Decisions [COMPLETED]

**Goal**: Write the durable decision record that answers the task's central design question —
where cross-task collection happens, why that does not violate the Context Flatness Constraint,
why the merged value can only be advisory, and what is deferred — so the reasoning survives
independently of whether the mechanism is later extended.

**Tasks**:

- [ ] Author `agent-system/extensions/solver/context/project/solver/domain/warm-queue-collection-decision.md`,
      modelled on the shape of the sibling record `domain/no-offload-command-decision.md`
      (a decision record, not a how-to), covering: the premise re-check verdict
      (multi-target-per-run covers within-task target lists only, so cross-task collection is a
      real remaining gap); the collection site (a harvester script plus the dispatch composer,
      never the lead's own turn loop) with the Context Flatness Constraint argued explicitly by
      quoting its actual boundary; why the merged value is advisory and not a mandate, citing the
      implicit-decision record by filename; the serial-queue premise (the account's
      dedicated-vCPU ceiling leaves no room for two full-size machines, so there is no fleet to
      schedule across); the warm-machine lifetime and disposal-owner specification from Decision 4
      above; and an "If This Decision Is Revisited" clause naming what observed evidence would
      justify building the full attach/detach lease. *(completed)*
- [x] State in that record what is deliberately NOT answered now: a replay gate spanning several
      runs, and cross-run failure accounting, both of which belong to the deferred lease. *(completed)*
- [x] Add the new file's registration entry to `agent-system/extensions/solver/index-entries.json`
      (path, `line_count`, `summary`, and the `load_when`/`keywords` shape the neighbouring domain
      entries use). *(completed)*
- [x] Add the corresponding row to `agent-system/extensions/solver/README.md`'s `## Context Tree`
      table, matching the existing three-column `File | Registration description | Review
      conclusion` shape. *(completed)*
- [x] Read `agent-system/extensions/solver/context/project/solver/README.md`'s own `domain/`
      list against the new file and reach a stated conclusion in the commit body about whether a
      line is owed there — that index enumerates some but not all domain files today, so neither
      "add it" nor "leave it" may be assumed. *(completed: conclusion is no line owed -- decision/policy records are not listed in that README's Key Files/domain list, matching the sibling no-offload-command-decision.md, offload-authorization.md, and offload-pricing.md, none of which are listed there either)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile the source
      store's own `line_count` fields for the files this phase touched. *(completed: 0 changed across all extensions)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole declared `Files to modify` path set covers its registration and reachability surface; the phase adds one new prose file plus its registration rows and changes no executable code path.

**Scope Hypothesis**: this phase assumes `agent-system/extensions/solver/README.md` carries a
`## Context Tree` table with a row per registered context file, that
`agent-system/extensions/solver/index-entries.json` carries one entry per such file, and that
`context/project/solver/README.md` enumerates only some domain files (confirmed at plan time:
`no-offload-command-decision.md` is registered in `index-entries.json` and in the README table but
is absent from the context README's `domain/` list). Confirm all three at implementation time by
reading each file before editing it, and record the conclusion about the context README either
way; the solver extension's `provides.context` is the directory `project/solver`, so no
`manifest.json` edit is expected — confirm with
`jq -r '.provides.context' agent-system/extensions/solver/manifest.json`.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/warm-queue-collection-decision.md` - new decision record (create)
- `agent-system/extensions/solver/index-entries.json` - new registration entry; `line_count` reconciliation for every file this phase touches
- `agent-system/extensions/solver/README.md` - new `## Context Tree` row (exists; confirmed at plan time)
- `agent-system/extensions/solver/context/project/solver/README.md` - review target for the `domain/` list; edit only if the stated conclusion says a line is owed (exists; confirmed at plan time)

**Verification**:

- The new record exists, names the Context Flatness Constraint's boundary explicitly, cites
  `no-offload-command-decision.md` by filename, and carries the lifetime/disposal-owner
  specification and the revisit clause.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-context-reachability.sh,test-check-task-references.sh,test-check-record-versioning.sh`
  passes (direct source-store run — the real evidence for a source-store edit that has not yet
  been redeployed).
- Gate 3's deployed-vs-source drift comparison is deferred by name to Phase 6, the redeploy
  phase; it is not asserted clean here.
- The record cites no task numbers and narrates no draft history (`rules/no-task-references-in-deliverables.md`,
  `rules/no-record-versioning-in-deliverables.md`).

---

### Phase 2: Define the Per-Phase Cloud Offload Target Field [COMPLETED]

**Goal**: Give `plan-format.md` a structured per-phase field a plan uses to declare the
cloud-sited solve it intends, specified precisely enough that a harvester and a plan author read
the same grammar.

**Tasks**:

- [x] Add a `**Cloud Offload Target:**` per-phase field to
      `agent-system/extensions/core/context/formats/plan-format.md`'s
      `## Implementation Phases (format)` field list, marked optional (a phase that declares no
      cloud-sited solve omits it entirely, which must stay the overwhelming common case). *(completed)*
- [x] Specify its grammar in the same style the `Files to modify` field uses: a block header in
      either punctuation form, optionally list-marker-prefixed, with one entry per line of the
      form `` - `<repo-dir> | <root-package> | <target-name>` `` — a single backtick-delimited
      token holding three pipe-separated components, so the harvester can reuse the existing
      backtick-entry extraction shape rather than inventing a second grammar. *(completed)*
- [x] State explicitly that an entry in this field is NOT a file path and never contributes to
      `file_scope`: the two fields are keyed on different headers and read by different
      harvesters, and `plan-file-scope-harvest.sh` gains no new parsing. *(completed)*
- [x] State that the field is a DECLARATION of intent, not a decision: whether the build is
      actually offloaded stays an implementation-time call by the agent running it, per the
      standing implicit-decision ruling — cite that record by filename. *(completed)*
- [x] Add a short "Consumers of this field" note naming the harvester created in Phase 3 and the
      dispatch composer wired in Phase 4, mirroring how the `Files to modify` field documents its
      own consumers. *(completed)*
- [x] Read `agent-system/extensions/core/README.md`'s row for `context/formats/plan-format.md` and
      that file's `index-entries.json` `summary` against the new content, and reach a stated
      conclusion about each — "no registration change required" is a conclusion to be reached
      after reading both, never assumed. *(completed: core/README.md has no per-file Context Tree table and no row naming plan-format.md specifically -- no edit owed; index-entries.json's generic summary remains accurate)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile the source
      store's `line_count` for `plan-format.md`. *(completed: 1673 -> 1696)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole declared `Files to modify` path set covers the artifact-validator and registration surface this phase touches; the new field is additive and optional, so no existing plan's validation outcome changes.

**Scope Hypothesis**: this phase assumes `plan-format.md` is registered both as a row in
`agent-system/extensions/core/README.md` and as an `index-entries.json` entry carrying a `summary`
(carried from this round's research report, which names `index-entries.json`/`README.md` line-count
and summary registrations as a companion surface in this repository). Confirm at implementation
time with `grep -n 'plan-format' agent-system/extensions/core/README.md` and
`jq -r '.entries[] | select(.path=="formats/plan-format.md")' agent-system/extensions/core/index-entries.json`,
and record the conclusion about each description against the new section.

**Files to modify**:

- `agent-system/extensions/core/context/formats/plan-format.md` - new optional per-phase `Cloud Offload Target` field, its grammar, its non-contribution to `file_scope`, and its consumers note
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation; `summary` review target for `formats/plan-format.md`
- `agent-system/extensions/core/README.md` - registration-description review target for `context/formats/plan-format.md`

**Verification**:

- The new field is documented as optional, with a grammar a reader can implement from the text
  alone, and with the explicit statement that it never feeds `file_scope`.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-artifact.sh,test-plan-file-scope-harvest.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-context-reachability.sh`
  passes (direct source-store run; the deployed mirror still predates this edit).
- A plan carrying no `Cloud Offload Target` field anywhere validates exactly as before — confirm
  by running `bash agent-system/extensions/core/scripts/validate-artifact.sh` against this plan
  file itself, which declares no such field.
- Gate 3's deployed-vs-source drift comparison is deferred by name to Phase 6.

---

### Phase 3: Build the Cloud Target Harvester [COMPLETED]

**Goal**: A standalone script that reads one plan file and emits that plan's declared cloud
offload targets as compact JSON, with the same absent-safe, never-fatal posture
`plan-file-scope-harvest.sh` already establishes.

**Tasks**:

- [x] Create `agent-system/extensions/core/scripts/plan-cloud-target-harvest.sh`: takes one plan
      file path, emits a compact JSON array of `{"repo","package","target"}` objects on stdout,
      deduplicated and sorted; emits `[]` (exit 0) when the plan declares no cloud offload target,
      which is the normal case and never an error; reserves non-zero exit for genuine usage errors
      (missing argument, unreadable file) only. *(completed)*
- [x] Mirror `plan-file-scope-harvest.sh`'s header-and-grammar documentation block so the two
      harvesters are readable side by side, and cross-reference the `plan-format.md` field
      definition from Phase 2 by name so the grammar has one owner. *(completed)*
- [x] Accept both punctuation forms of the block header and the optional single leading list
      marker on both the header and each entry line, exactly as the existing harvester does. *(completed)*
- [x] Drop, with a loud non-fatal `>&2` warning, any entry that does not split into exactly three
      non-empty pipe-separated components — malformed declarations must be visible, never silently
      half-parsed. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-plan-cloud-target-harvest.sh`
      covering: no field at all (`[]`, exit 0); one entry; several entries across several phases
      with deduplication; both header punctuation forms; the list-marker-wrapped form; a malformed
      entry (warned and dropped, exit still 0); a missing file (non-zero exit); and the
      independence property — a plan declaring both `Files to modify` and `Cloud Offload Target`
      harvests each field with the correct harvester and no cross-contamination in either
      direction. *(completed: 12/12 cases pass)*
- [x] Before editing `agent-system/extensions/core/manifest.json`, run
      `git diff --stat agent-system/extensions/core/manifest.json`. If foreign uncommitted hunks
      are present, add the two new entries in the working tree so the deploy in Phase 6 still
      picks them up, record the collision via `issue-record.sh`, and report in the handoff that
      the manifest commit was deferred rather than staging another task's hunks. *(completed: foreign hunk present (test-validate-load-generator.sh), recorded via issue-record.sh, not staged/committed by this task)*
- [x] Register `plan-cloud-target-harvest.sh` and `tests/test-plan-cloud-target-harvest.sh` in
      `agent-system/extensions/core/manifest.json`'s `provides.scripts` array, in the existing
      alphabetical positions. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole declared `Files to modify` path set covers the new script, its own suite, and the manifest-sync and inventory checks; the script is a new standalone reader with no caller until Phase 4, so nothing existing can regress through it.

**Scope Hypothesis**: this phase assumes `provides.scripts` in
`agent-system/extensions/core/manifest.json` is an explicit per-file list requiring two new entries
(measured at plan time: 504 entries, with `plan-file-scope-harvest.sh` and
`tests/test-plan-file-scope-harvest.sh` both listed individually), and that
`scripts/tests/run-all.sh` discovers suites by glob so no separate suite registration is needed
(measured at plan time: `SUITES` is populated from a `tests/test-*.sh` glob). It further assumes
foreign uncommitted hunks are present in that manifest (measured at plan time: 2 added lines from
a sibling task). Confirm each with `jq`, a read of `run-all.sh`'s discovery block, and
`git diff --stat` respectively, immediately before editing.

**Files to modify**:

- `agent-system/extensions/core/scripts/plan-cloud-target-harvest.sh` - new harvester (create)
- `agent-system/extensions/core/scripts/tests/test-plan-cloud-target-harvest.sh` - new suite (create)
- `agent-system/extensions/core/manifest.json` - register both new scripts in `provides.scripts` (exists; confirmed at plan time, carrying foreign uncommitted hunks)

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-plan-cloud-target-harvest.sh,test-manifest-scripts-sync.sh,test-script-inventory.sh,test-plan-file-scope-harvest.sh`
  passes (direct source-store run; the harvester is not yet in the deployed mirror, so a
  deployed-tree-first check would prove nothing about it).
- `bash agent-system/extensions/core/scripts/plan-cloud-target-harvest.sh` run against this plan
  file itself emits `[]` with exit 0 — this plan declares no cloud offload target.
- Gate 3's deployed-vs-source drift comparison is deferred by name to Phase 6.

---

### Phase 4: Merge Across Siblings and Render the Advisory [COMPLETED]

**Goal**: Collect the harvested targets from every task the current cycle dispatches to
`implement`, and deliver the merged set into each solver-typed dispatch's existing
`<solver-cloud-context>` block as an advisory — with a byte-identical render whenever nothing
applies.

**Tasks**:

- [x] In `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`, add a helper that, for
      the task currently being composed, walks the other tasks this same cycle dispatches to
      `implement`, resolves each one's directory via the existing `task_lookup_dir` helper, picks
      its version-ordered latest `plans/*.md`, and calls
      `plan-cloud-target-harvest.sh` on it — reusing the harvester as a subprocess, never
      re-implementing extraction. *(completed: build_sibling_cloud_targets)*
- [x] Emit the merged result as a new `--sibling-cloud-targets <json>` argument on the
      `orchestrate-build-dispatch.sh` invocation, following the empty-value-skips-flag convention
      every other flag in that block already uses, so a single-task cycle and a cycle with no
      declared cloud targets both pass no flag at all. *(completed)*
- [x] Deliberately leave `build_sibling_territory` in
      `agent-system/extensions/core/scripts/lib/territory-contention-lib.sh` and the payload shape
      in `context/contracts/territory.md` untouched — per Decision 5, the advisory travels on its
      own flag rather than inside a documented payload guarded by a byte-identity fixture. *(completed: confirmed via git diff --stat, zero changes)*
- [x] In `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`, parse the new flag
      and append advisory lines to Stage 3.5 output 7 (`solver_cloud_context`) inside the existing
      `<solver-cloud-context>` element, naming each sibling task, its declared repository and root
      package, and its target names — with emphasis on the same-repo-and-package case, which is
      the one that can actually share a machine. *(completed)*
- [x] Word the advisory so it decides nothing: it states that another task scheduled this same
      cycle has declared a cloud-sited solve, notes that `solver-offload-run.sh` accepts several
      repeated `--target` flags so one provision can carry several targets, and says explicitly
      that neither task is obliged to offload and that the choice remains the implementing agent's
      own, per the standing implicit-decision ruling. *(completed)*
- [x] Preserve the existing absent-safe posture exactly: no flag, an empty array, or an
      unparseable value all leave `solver_cloud_context` byte-identical to a pre-change build — the
      same degrade-to-today guarantee the block's three existing branches already carry. *(completed: Group 31 Case 6 byte-identity + new Case 12)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` with
      cases for: the flag absent (byte-identity with the pre-change render, asserted the same way
      the existing unresolved-site group asserts it); the flag present with one sibling target; the
      flag present with several; a same-repo/same-package pair rendering the shared-machine
      emphasis; and a different-repo pair rendering without it. *(completed: Cases 9-12; full suite 381/381)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` with a
      `--dry-run` case asserting the flag is composed for a multi-task cycle whose sibling plan
      declares a target, and is absent for a single-task cycle and for a sibling plan that declares
      none. *(completed: Group 55, Cases A/B/C, using the suite's own established stub+argv-inspection mechanism for a composed dispatch flag -- the same mechanism Group 25 uses for --territory, since --dry-run's own row builder never surfaces either flag; see progress file deviation note. Full suite 719/719)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole declared `Files to modify` path set covers both sides of the new flag's producer/consumer interface and the two suites guarding their rendered output.

**Scope Hypothesis**: this phase assumes `test-orchestrate-build-dispatch.sh` contains a group
asserting byte-identity (not substring match) of the `solver_cloud_context` unresolved-site render
— named "Group 31" in that script's own in-file comment, carried here from
`orchestrate-build-dispatch.sh`'s header comment rather than re-derived. Confirm at implementation
time with `grep -n 'Group 31' agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`
and extend that group rather than adding a parallel one; if the group is numbered differently,
follow the file's actual numbering.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - sibling-target collection helper and the new `--sibling-cloud-targets` flag composition
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - parse the new flag; append advisory lines inside the existing `<solver-cloud-context>` block
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - render cases including the byte-identity regression
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - `--dry-run` flag-composition cases

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-plan.sh`
  passes (direct source-store run; both edited scripts are source-store copies whose deployed
  mirrors still predate this phase).
- A dispatch built with no `--sibling-cloud-targets` flag renders byte-identically to one built
  before this phase — asserted by the extended byte-identity group, not by inspection.
- The orchestrator lead never reads a plan file: the only reader is the harvester subprocess
  invoked from `orchestrate-cycle-plan.sh`. Confirm no `Read`/`Grep` of `plans/*.md` was added to
  any skill or command surface — this phase touches none.
- Gate 3's deployed-vs-source drift comparison is deferred by name to Phase 6.

---

### Phase 5: Specify Warm-Machine Lifetime, Test It Without Renting, and Make Overlap Visible [COMPLETED]

**Goal**: Write down what bounds a warm machine's lifetime and who disposes of it, guard that
specification with a test that rents nothing, and make an actual cross-task overlap observable so
the deferred lease mechanism is triggered by evidence.

**Tasks**:

- [x] Add a section to
      `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` stating the
      lifetime and disposal-owner specification: a machine's lifetime is the lifetime of the one
      run process that created it; that process's `EXIT` trap, via `dispose_owned_by_label`, is
      its disposal owner; no flag pauses the nine-step sequence before `destroy`; and any future
      escape hatch that lets a machine outlive its creating process must name a disposal owner
      before it is added. Cross-reference the Phase 1 decision record by filename. *(completed)*
- [x] Note in `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`
      where the cross-task advisory sits in the existing ladder — informational input to the
      implementing agent's own decision, below the default-site resolution and above nothing; it
      never raises a ceiling, never mandates a rental, and never substitutes for the
      over-ceiling park-and-ask step. *(completed)*
- [x] Extend `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` with a
      no-rent invariant case asserting that no run-script option grants a no-destroy or keep-warm
      escape, and that `dispose_owned_by_label` remains the single disposal authority behind every
      teardown site — a source-text assertion over the scripts, requiring no provider call. *(completed: S4, 7 new cases, 27/27 total pass)*
- [x] Add an overlap report to `agent-system/extensions/solver/scripts/solver-offload-ledger.sh`'s
      `view` subcommand: when two or more OPEN records have overlapping `opened_at`/`closed_at`
      windows, print an explicit overlap section naming the run ids, owners, and windows. This is
      the observability that gates the deferred lease: an observed overlap is the trigger to build
      it, and until one is seen the advisory is the whole mechanism. *(completed: _ledger_report_overlaps, unscoped-view only -- see deviation note)*
- [x] Extend `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` with
      fixture-driven cases: no overlap (no section printed); two overlapping open records (section
      printed, both named); and a closed record whose window overlaps an open one (reported, since
      the overlap is real, with each record's state stated). *(completed: 4 new cases plus a candidate-exclusion case, 30/30 total pass)*
- [x] Reconcile the registration surfaces for the two edited context files: review
      `agent-system/extensions/solver/README.md`'s rows and the matching `index-entries.json`
      `summary` fields for `cloud-offload.md` and `offload-authorization.md` against the new
      content, reaching a stated conclusion about each, then run
      `bash .claude/scripts/generate-context-line-counts.sh --write`. *(completed: both summaries and README rows amended; 2 line counts reconciled)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run over this phase's whole declared `Files to modify` path set covers the ledger and dispose suites plus the registration surface; the ledger change is additive output on one read-only subcommand and touches no provider call path.

**Scope Hypothesis**: this phase assumes `solver-offload-ledger.sh`'s `view` subcommand today
prints a one-row-per-run view with no overlap section, that `solver-offload-run.sh` exposes no
`--keep-warm`/no-destroy option, and that `dispose_owned_by_label` is the single disposal
authority behind the run script's `EXIT` trap, the snapshot script's `EXIT` trap, and the reaper's
per-run loop (all three carried from this round's research report, which read those scripts
directly). Confirm by reading `solver-offload-ledger.sh`'s `view` implementation and grepping the
run and snapshot scripts for a no-destroy flag and for `dispose_owned_by_label` call sites before
writing either the specification or the invariant test. Both edited test files already exist, so
no solver `manifest.json` edit is expected — confirm with
`jq -r '.provides.scripts[]' agent-system/extensions/solver/manifest.json | grep -E 'dispose|ledger'`.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - lifetime and disposal-owner specification section (exists; confirmed at plan time)
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - the advisory's place in the existing ladder (exists; confirmed at plan time)
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - overlapping-open-record report in `view` (exists; confirmed at plan time)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - overlap-report cases (exists; confirmed at plan time)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - no-rent lifetime/disposal-owner invariant case (exists; confirmed at plan time)
- `agent-system/extensions/solver/index-entries.json` - `line_count` reconciliation and `summary` review for both edited context files
- `agent-system/extensions/solver/README.md` - registration-description review rows for both edited context files

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-ledger.sh,test-solver-offload-dispose.sh,test-solver-offload-runstate.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh`
  passes (direct source-store run).
- No provider call, no network access, and no rental occurs in any added test — assert by reading
  the added cases, which operate on run-record fixtures and script source text only.
- The lifetime specification and the invariant test agree: the test fails if a no-destroy escape
  is added without a named disposal owner.
- Gate 3's deployed-vs-source drift comparison is deferred by name to Phase 6.

---

### Phase 6: Redeploy and Close [IN PROGRESS]

**Goal**: Converge the deployed tree with every source-store edit above, confirm the whole
mechanism end to end against the freshly deployed copies, and close the task.

**Tasks**:

- [x] Re-read each file this task touched immediately before the deploy, in case a concurrent
      sibling has changed it. *(completed: git status/log check across all 21 declared paths;
      a concurrent sibling (task 820) had touched orchestrate-cycle-plan.sh,
      test-orchestrate-cycle-plan.sh, and core manifest.json after this task's own commits, but
      `build_sibling_cloud_targets`, the `--sibling-cloud-targets` flag wiring, Group 55's test
      cases, and the two harvester manifest registrations were all confirmed intact by direct
      grep after the sibling's edits landed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. *(completed: RESULT=landed_verify_clean, 43 checks, 0 failures)*
- [x] Confirm end to end against the deployed copies: compose a dispatch for a fixture task whose
      sibling's plan declares a cloud offload target, and verify the advisory appears inside
      `<solver-cloud-context>` naming that sibling, its repository and root package, and its
      targets — this is the demonstration the task's own completion condition asks for, performed
      against deployed code rather than source-store code. *(completed: deployed
      `plan-cloud-target-harvest.sh` harvested a fixture sibling plan's declared target, and the
      deployed `orchestrate-build-dispatch.sh`, invoked directly with `--sibling-cloud-targets`
      carrying that harvested row, rendered the advisory naming "task 808: repo
      sapience-hackathon, package LogosAgentSystems, targets: ControlsReach" inside
      `<solver-cloud-context>`)*
- [x] Confirm the degrade case against the deployed copies too: a dispatch composed for a cycle
      with no declared cloud target renders byte-identically to one composed before this task.
      *(completed: the same deployed `orchestrate-build-dispatch.sh` invoked with no
      `--sibling-cloud-targets` flag rendered `<solver-cloud-context>` with the base
      ceiling/shape/ladder lines only — no sibling-advisory lines — identical to the flagged
      run's own block minus its additive sibling section)*
- [x] Read gate 3's output per check rather than by the aggregator's exit code, and compare
      against the baseline recorded in this plan's `### Recorded Gate Baseline` section.
      *(completed: `check-extension-docs.sh` now reports "PASS: all extensions OK" for all 25
      extensions including solver and core — improved from the recorded baseline of exactly 1
      issue to 0, so no new gate-3 finding exists and none names a path this task touched;
      `check-task-references.sh` reports "PASS: 0 unexempted task-reference occurrences",
      matching gate 4's absolute baseline)*

**Timing**: 45 minutes

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:

- In-dispatch obligation under `/orchestrate`: the scoped touched-path check over this task's own
  paths — `bash .claude/scripts/verify-touched.sh` with this phase's and the prior phases'
  touched paths given explicitly as `PATH...` arguments — plus the explicit statement that the
  complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run here. A standalone,
  non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` directly.
- Read per check, not by exit code: gate 4 (task-reference lint) PASSes absolutely — it was green
  at the starting commit. Gate 3 (doc-lint) is held **baseline-relative at the recorded baseline
  of exactly 1 issue** (`deployed script content drift: scripts/orchestrate-triage-classify.sh`);
  no NEW gate-3 finding may appear, and a finding naming any path this task touched is a new
  failure, never pre-existing. The gate must RUN at full scope with its exit status checked — a
  stdout diff alone would make "no new findings" vacuously true.
- The end-to-end advisory demonstration above produced the expected rendered block, and the
  no-sibling case produced a byte-identical render.
- `git status --short` shows no unintended path staged, and the three pre-existing dirty
  source-store paths named in this dispatch's own warning were never staged by this task's
  commits.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-plan-cloud-target-harvest.sh` — the new harvester's own suite passes, including the empty-plan, malformed-entry, and field-independence cases.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-plan.sh` — the producer/consumer pair and the byte-identity regression pass.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-ledger.sh,test-solver-offload-dispose.sh` — the overlap report and the no-rent lifetime invariant pass.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-manifest-scripts-sync.sh,test-script-inventory.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-context-reachability.sh` — registration surfaces are consistent.
- [ ] `bash .claude/scripts/validate-artifact.sh` against this plan file — a plan declaring no `Cloud Offload Target` field validates unchanged.
- [ ] No test added anywhere in this task performs a provider call, a network request, or a rental.
- [ ] Gate 3 read per check against the recorded baseline; gate 4 absolute.

## Artifacts & Outputs

- `agent-system/extensions/solver/context/project/solver/domain/warm-queue-collection-decision.md` — the decision record answering the collection-site question, the advisory-only scope, the serial-queue premise, the lifetime/disposal specification, and the revisit clause.
- `agent-system/extensions/core/context/formats/plan-format.md` — the new optional per-phase `Cloud Offload Target` field and its grammar.
- `agent-system/extensions/core/scripts/plan-cloud-target-harvest.sh` and its suite — the second instance of the plan-time-field-harvest pattern.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` / `orchestrate-build-dispatch.sh` — cross-task collection and the rendered advisory, with their suites extended.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` / `offload-authorization.md` — the lifetime/disposal specification and the advisory's place in the ladder.
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — the overlapping-open-record report gating the deferred lease.
- A regenerated deployed `.claude/` tree converging all of the above.

## Rollback/Contingency

Every phase's edits are additive and absent-safe: the new plan-format field is optional, the new
harvester has no caller until Phase 4, and the advisory render degrades to a byte-identical
pre-change output whenever no flag is passed. Reverting any single phase therefore returns the
system to its prior behavior without touching the others.

If a revert of uncommitted work is genuinely required, take a snapshot first using the rollback
invocation shape in `context/contracts/recovery.md`'s rollback rung (including its out-of-scope
override flag for a deliberate whole-tree revert), then perform the revert. Do not emit a bare
reverting snapshot as a routine start-of-phase checkpoint; for an ordinary defensive checkpoint
before risky work, use `bash .claude/scripts/git-snapshot.sh 812 --no-revert`, which is durable
without reverting the working tree.

If Phase 6's deploy surfaces a new gate-3 finding naming a path this task touched, fix forward in
the source store and redeploy rather than reverting — the deployed tree is a disposable artifact
and is never the correct place to repair drift.
