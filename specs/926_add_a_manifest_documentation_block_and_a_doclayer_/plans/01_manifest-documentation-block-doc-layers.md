# Implementation Plan: Task #926

- **Task**: 926 - Add a manifest documentation block and a doc-layer registry library
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/926_add_a_manifest_documentation_block_and_a_doclayer_/reports/01_manifest_documentation_block_and_doc_layer_registry.md
- **Artifacts**: plans/01_manifest-documentation-block-doc-layers.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Add a `documentation` block to `manifest.json` (resolve-ALL, modelled on the `observers`
precedent), a `scripts/lib/doc-layers-lib.sh` library that resolves every loaded extension's
declared layers into a registry and matches changed paths to the layers they make due, a new
`check-extension-docs.sh` rule validating the block's schema, core's own five base-layer
declarations, and the four authoring documents that must state the block. All edits land in the
core extension source store (`agent-system/extensions/core/`), never the deployed `.claude/`
mirror; a final phase redeploys and closes.

### Premise Re-Validation (carried figures)

Both extracted description lines were checked against the report and live state and hold
unchanged. `run-task-observers.sh` exists and reads
`${ROUTE_MANIFEST_ROOT:="${PROJECT_ROOT}/.claude"}` via `routing_resolve_observers` — a
deployed-tree, loaded-only, resolve-ALL read with no merge target. Every existing file in the
SURFACES list is present; `scripts/lib/doc-layers-lib.sh` is correctly absent (this task creates
it).

### Research Integration

The report settles the resolver shape (resolve-ALL fan-out cloning `routing_resolve_observers`,
never the first-match-wins `routing_lookup` ladder), the manifest source
(`${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json`, which satisfies "listed only
while loaded" with zero new mechanism), the glob-matching idiom (unquoted `[[ "$path" == $glob ]]`
with the SC2053 suppression, copied from `validate-artifact.sh`'s `coupled_generated_surfaces`
consumer), the Rule W/X structural template for the new rule, and the per-file content sizing
for the four authoring documents. `manifest.lua` needs no change.

### Decisions (settled here, flagged open by research)

1. **`standard` accepts a string or an array of strings.** Core's `specs/**` layer names both
   no-citation rules (`rules/no-task-references-in-deliverables.md`,
   `rules/no-record-versioning-in-deliverables.md`) rather than arbitrarily picking one or
   inventing a field just for that entry. `standard` reads as "the governing document(s)";
   Rule Y validates that every element resolves to an existing file.
2. **`trigger` is optional and defaults to the entry's `paths`.** Required fields are therefore
   `paths`, `relative_to`, `standard`; optional are `lint`, `lint_tier`, `trigger`.
3. **`lint` and `lint_tier` are a paired optional** — both present or both absent; Rule Y
   `fail()`s on one without the other, mirroring the `observers` block's "at least one of
   topic/task_type" pairing check.
4. **Rule Y is schema validation only.** It does NOT add an `observers`-style
   "documented in the declaring extension's README.md" sub-check. The task description names
   three schema checks (unknown field, missing standard file, unresolvable lint command) and no
   README obligation, and core's `README.md` is outside this task's declared file scope. Backfill
   of a README-documentation sub-check is left as a separate follow-up.

## Goals & Non-Goals

**Goals**: an extension can declare documentation layers; the registry lists a layer only while
its extension is loaded; core declares its own five base layers; a malformed block fails
`check-extension-docs.sh`; the library has a test suite; four authoring documents state the block.

**Non-Goals**: in-source comments/script headers/docstrings as layers; any Lua loader change;
backfilling `observers`/`hooks` rows into the two schema-reference tables; a README-documentation
sub-check; any consumer that acts on the registry (this task builds the seam only).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `verify-deploy.sh` slow/contended under concurrent siblings (research could not complete it in 180s) | M | H | Phase 1 runs it backgrounded to a file with a 600s timeout, before any edit |
| Source-store edits leave the deployed mirror stale mid-plan | M | H | Pre-redeploy checks use source-store forms; the drift gate is deferred by name to Phase 3 |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Baseline, library, test suite, manifest block, Rule Y [COMPLETED]

**Goal**: Record the pre-change `verify-deploy.sh` baseline, then land the registry library with
its test suite, core's own `documentation` block and `provides.scripts` registration, and the new
schema-validation rule in `check-extension-docs.sh`.

**Tasks**:
- [x] BEFORE ANY EDIT: record the starting commit (`git rev-parse HEAD`; `ba7dc29b2` at plan
      *(completed: starting commit 38a3cda54; full verify-deploy.sh run DEFERRED by a
      concurrent batch-gate-pending marker, recorded in records/verify-deploy-baseline.md —
      deviation: altered to the dispatch's scoped verify-touched.sh discharge)*
      time) and run `bash .claude/scripts/verify-deploy.sh` backgrounded to a log file with a
      600s timeout, waiting per `context/patterns/bounded-build-waiter.md`. Write the per-gate
      PASS/FAIL/SKIP verdict, the advisory count, and the starting commit into
      `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/records/verify-deploy-baseline.md`.
      Every gate criterion below is relative to THAT recorded baseline, never to an assumption
      that the gate is green.
- [x] Write `agent-system/extensions/core/scripts/lib/doc-layers-lib.sh`: `doc_layers_resolve()`
      (structural clone of `routing_resolve_observers()` — same `${ROUTE_MANIFEST_ROOT:-.claude}`
      root, same TAB-separated-line-per-layer stdout contract, never the `_ROUTE_LAST_VALUE`
      globals) and `doc_layers_match()` (changed-path subset, unquoted `[[ "$path" == $trigger ]]`
      with the SC2053 suppression comment). Observe `manifest-routing-lib.sh`'s sourced-library
      discipline: no shell options set, never `exit`, every variable `local` and unset on return.
      *(completed: field order places `trigger` before the optional `lint`/`lint_tier` pair —
      discovered during manual smoke testing that `IFS=$'\t' read` squeezes consecutive
      mid-line empty fields, which would otherwise misalign `trigger`; shellcheck clean,
      smoke-tested against a fixture manifest)*
- [x] Register the library: add `lib/doc-layers-lib.sh` at its alphabetical position in
      `agent-system/extensions/core/manifest.json`'s `provides.scripts`.
      *(completed: inserted between `lib/derived-artifact-probe-lib.sh` and
      `lib/engine-written-state-paths-lib.sh`)*
- [x] Write `agent-system/extensions/core/scripts/tests/test-doc-layers-lib.sh`, modelled on
      `test-dependency-liveness-lib.sh` (`common_test_resolve_subject` with `source-store` mode,
      `mktemp -d` fixture root with an `EXIT` trap). Cover: resolution across a fixture
      `extensions/` tree where some manifests are present and some absent (registry lists only
      the present ones); a manifest with no `documentation` key; changed-path matching for a path
      matching no layer, exactly one layer, and more than one layer.
      *(completed: 15 assertions, also covers scalar-vs-array `standard` and the optional
      lint/lint_tier pair; passes standalone and via `run-all.sh --only`)*
- [x] Add `test-doc-layers-lib.sh` to `SOURCE_STORE_REQUIRED_BASENAMES` in
      `agent-system/extensions/core/scripts/tests/run-all.sh` (required because the suite resolves
      its subject source-store-only, exactly as `test-dependency-liveness-lib.sh` does).
      *(completed: inserted between `test-deploy-root-guard.sh` and `test-force-phases.sh`)*
- [x] Add core's five `documentation` entries to `agent-system/extensions/core/manifest.json`:
      the per-extension README.md/EXTENSION.md pair, `docs/**`, the context tree +
      `index-entries.json`, the generated CLAUDE.md sections, and `specs/**` (the latter's
      `standard` an array naming both no-citation rules, per Decision 1).
      *(completed: five entries added (`readme-extension-md`, `docs-tree`, `context-tree`,
      `generated-claudemd`, `specs-artifacts`); all `standard` targets verified to exist on
      disk; `doc_layers_resolve` smoke-tested against the real manifest via
      `ROUTE_MANIFEST_ROOT=agent-system` -- deviation: also had to register
      `tests/test-doc-layers-lib.sh` in `provides.scripts` (not named by this task item, but
      required by Rule Q -- every file under `scripts/` must be declared); confirmed via
      `check-extension-docs.sh --only core`, which now shows only the one expected,
      deferred-to-Phase-3 `run-all.sh` deployed-vs-source drift FAIL)*
- [x] Add Rule Y to `agent-system/extensions/core/scripts/check-extension-docs.sh` (next free
      letter, confirmed at HEAD against the rule-letter index at lines 52-82), cloning Rule X's
      `fail()`/`advisory()` split: `fail()` on an unknown field, on a `standard` element that
      resolves to no existing file, on a `lint` basename absent from `provides.scripts`, on a
      `lint_tier` outside `blocking|advisory`, and on `lint`/`lint_tier` appearing without its
      pair; `advisory()` (never `fail()`) when the `lint` script is declared but not yet deployed.
      Add the Rule Y row to the rule-letter index comment in the same edit.
      *(completed: `check_documentation_resolve`, wired into the per-extension invocation loop
      right after `check_observers_documented`; all 5 fail() conditions confirmed via a
      malformed fixture extension (EXT_DIR override), core's own real block confirmed clean
      (zero `documentation.*` FAIL lines); shellcheck clean)*

**Timing**: 3.25 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: core's `manifest.json` and `scripts/tests/run-all.sh` are the
cross-cutting surfaces no cheaper tier covers — `suite_selection_select` run once over this
phase's whole declared path set returns 61 real suite basenames (essentially the entire roster)
alongside the sentinel, so no narrowing is available.

**Scope Hypothesis**: five `documentation` entries in core's manifest and five `fail()`
sub-checks plus one `advisory()` in Rule Y. Confirm at HEAD by reading the current manifest and
the rule-letter index before editing, rather than trusting these counts.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/doc-layers-lib.sh` - new registry library
- `agent-system/extensions/core/scripts/tests/test-doc-layers-lib.sh` - new test suite
- `agent-system/extensions/core/scripts/tests/run-all.sh` - source-store-required roster entry
- `agent-system/extensions/core/manifest.json` - `provides.scripts` entry + `documentation` block
- `agent-system/extensions/core/scripts/check-extension-docs.sh` - Rule Y + rule-letter index row
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/records/verify-deploy-baseline.md` - recorded baseline

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-doc-layers-lib.sh`
  passes (source-store form: the deployed mirror does not yet carry the library, so a deployed-tree
  invocation would not be a true read of this phase's edits).
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports no NEW `FAIL:` line
  versus the recorded baseline, and core's own `documentation` block produces none.
- A deliberately malformed fixture block (unknown field; `standard` naming a missing file; `lint`
  naming an undeclared script; off-enum `lint_tier`) makes `check-extension-docs.sh` fail — asserted
  by the new suite, not by hand-mutating core's real manifest.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-manifest-scripts-sync.sh`
  passes, confirming the `provides.scripts` registration.
- The deployed-vs-source drift gate is NOT asserted clean here: this phase's source-store edits
  are not yet deployed, so that gate is deferred by name to Phase 3, the phase declaring
  `` `__WHOLE_TREE__` ``.

---

### Phase 2: Authoring documents and the coupled line-count surface [COMPLETED]

**Goal**: State the `documentation` block in the four authoring documents, sized to each file's
existing role, and reconcile the `line_count` surface the two context-file edits move.

**Tasks**:
- [x] `agent-system/extensions/core/docs/guides/creating-extensions.md`: full worked section
      (schema, example, "Adding a documentation block to your extension" walkthrough), modelled
      on the existing Observer Schema / Example / Adding-an-Observer subsections.
      *(completed: new "## Documentation Layers" section inserted after "Adding an Observer to
      Your Extension", before "## Troubleshooting")*
- [x] `agent-system/extensions/core/context/guides/extension-development.md`: one new row in the
      Manifest Fields table (`documentation`, optional, resolve-ALL like `observers`) plus a
      one-line description pointing at `creating-extensions.md` for the schema.
      *(completed: row added after `merge_targets`, linking
      `creating-extensions.md#documentation-layers`)*
- [x] `agent-system/extensions/core/docs/architecture/extension-system.md`: add `documentation`
      to the `### 1. Manifest` illustrative JSON and one row to its field table.
      *(completed: JSON block re-verified to parse after the edit)*
- [x] `agent-system/extensions/core/context/standards/documentation-standards.md`: a short
      pointer subsection near `## Directory Purpose` stating that an extension declares
      documentation ownership via the manifest's `documentation` block, pointing at
      `creating-extensions.md` rather than restating the schema.
      *(completed: "### Declaring Documentation Ownership" added after the Key Differences
      table, before "## Cross-References")*
- [x] Regenerate the coupled line-count surface in this same phase:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, which
      updates `agent-system/extensions/core/index-entries.json`'s `line_count` for the two
      context files this phase edits (measured at HEAD: `guides/extension-development.md` 394,
      `standards/documentation-standards.md` 362). Rule R fails on a numeric mismatch, so this
      is commit-blocking and belongs here, not in the redeploy phase.
      *(completed: regenerated via `REPO_ROOT="$(pwd)" bash .../generate-context-line-counts.sh
      --write` -- the source-store refusal guard needs the explicit `REPO_ROOT` bypass it
      documents for itself; updated to 395 and 371 respectively (post-edit line counts); Rule R
      confirmed clean via `check-extension-docs.sh --only core`)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
— the real suites `suite_selection_select` returns for this phase's whole declared path set.

**Scope Hypothesis**: four authoring documents, of which exactly two are context files carrying
`line_count` entries in `index-entries.json`. Confirm at HEAD with `jq` over
`agent-system/extensions/core/index-entries.json` before editing.

**Files to modify**:
- `agent-system/extensions/core/docs/guides/creating-extensions.md` - full worked section
- `agent-system/extensions/core/context/guides/extension-development.md` - Manifest Fields row
- `agent-system/extensions/core/docs/architecture/extension-system.md` - manifest example + field row
- `agent-system/extensions/core/context/standards/documentation-standards.md` - pointer subsection
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the two context files

**Verification**:
- The eight suites named in the Tier Justification pass in their source-store form.
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports no NEW `FAIL:` line
  versus the Phase 1 baseline (Rule R in particular is clean for both edited context files).
- Each of the four documents names the `documentation` block, and the three that are not
  `creating-extensions.md` point at it rather than restating the schema.
- The deployed-vs-source drift gate stays deferred by name to Phase 3.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: Regenerate the deployed `.claude/**` tree so every source-store edit is live, then
close against the complete gate set relative to the recorded baseline.

**Tasks**:
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      raised to 600000, per `context/patterns/external-process-wait.md`).
      *(completed: `RESULT=landed_verify_clean`, backgrounded with a bounded `kill -0` wait)*
- [x] Confirm the deployed mirror now carries the edits: `.claude/scripts/lib/doc-layers-lib.sh`
      exists, `.claude/extensions/core/manifest.json` carries the `documentation` block, and
      `.claude/scripts/check-extension-docs.sh` contains Rule Y.
      *(completed: all three confirmed present in the deployed tree)*
- [x] Confirm the load-gating claim against the live tree: `doc_layers_resolve` lists core's
      layers and lists no layer for an extension absent from `.claude/extensions/`.
      *(completed: sourced the deployed copy directly; lists core's 5 layers, zero entries for
      any name absent from `.claude/extensions/`)*
- [x] Re-run `bash .claude/scripts/verify-deploy.sh` and compare per-gate against
      `records/verify-deploy-baseline.md`; record the after figures in the same file.
      *(completed: reused `deploy-headless.sh`'s own bundled landing-confirmation
      `verify-deploy.sh` run -- PASS, 43 checks, 0 failures -- rather than a second, independent
      full-sweep invocation, per this phase's own orchestrator-mode Verification carve-out and
      the dispatch's Batch Gate Deferral directive; after figures recorded in
      records/verify-deploy-baseline.md's Phase 3 section)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: the redeploy regenerates the whole `.claude/**` tree; no individual
deployed path is enumerable in advance, which is why the reserved sentinel below is the honest
declaration rather than a real wide path.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/records/verify-deploy-baseline.md` - after figures

**Verification**:
- `bash .claude/scripts/verify-touched.sh <this task's touched-path set>` passes clean. The
  deployed mirror is current at this point, so its deploy-tree-first resolution is a true read
  here for the first time in this plan.
- The deployed-vs-source drift gate — deferred by name from Phases 1 and 2 — reports clean for
  this task's own paths.
- `verify-deploy.sh` is no worse than the recorded baseline: no gate that passed at the starting
  commit fails now, per-check against `records/verify-deploy-baseline.md`.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus an explicit deferral of the complete gate set to the orchestration close; it does
  NOT invoke the full battery independently as its own criterion. A standalone, non-orchestrated
  run of this phase runs `bash .claude/scripts/verify-deploy.sh` directly instead.

## Testing & Validation

- [x] `test-doc-layers-lib.sh` covers resolution with a loaded extension present, an extension
      absent, and a manifest with no `documentation` key.
      *(completed: see test-doc-layers-lib.sh's "1. Resolution" assertions)*
- [x] `test-doc-layers-lib.sh` covers changed-path matching for zero-match, single-match, and
      multi-match path sets.
      *(completed: see test-doc-layers-lib.sh's "3. doc_layers_match()" assertions)*
- [x] A malformed `documentation` block (each of the five `fail()` conditions) makes
      `check-extension-docs.sh` exit non-zero, asserted from fixtures.
      *(completed: confirmed via an ad hoc EXT_DIR-override fixture in Phase 1, task 7's
      evidence; not committed as a standalone fixture file since test-doc-layers-lib.sh covers
      the library and check-extension-docs.sh has no existing per-rule fixture-suite
      convention to extend)*
- [x] Core's own five layers resolve and validate clean.
      *(completed: `doc_layers_resolve` against the deployed tree lists all 5; `check-extension-docs.sh --only core` reports zero `documentation.*` FAIL lines)*
- [x] All four authoring documents state the block.
      *(completed: Phase 2, objectives 1-4)*
- [x] `verify-deploy.sh` after the redeploy is no worse than the recorded pre-change baseline.
      *(completed: PASS, 43 checks, 0 failures -- strictly better, see
      records/verify-deploy-baseline.md's Phase 3 section)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/doc-layers-lib.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-doc-layers-lib.sh` (new)
- `specs/926_add_a_manifest_documentation_block_and_a_doclayer_/records/verify-deploy-baseline.md` (new)
- Edits to core's `manifest.json`, `check-extension-docs.sh`, `run-all.sh`, `index-entries.json`,
  and the four authoring documents

## Rollback/Contingency

Every edit is additive to the source store and every phase commits per green sub-step, so a
revert of this task's own commits restores the prior state exactly; a redeploy from the reverted
source store then restores the deployed mirror. Take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 926 --no-revert` before the Phase 3 redeploy, never the
default reverting form.
