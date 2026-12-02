# Implementation Plan: Task #508

- **Task**: 508 - Where shared extension metadata (`index-entries.json`) belongs in the Containment model, and how the repo-wide `--write` sync tools stop sweeping a concurrent sibling's unrelated entries into one task's commit
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: manifest_registration_dropped_from_phase_commit (landed; archived at `specs/archive/486_manifest_registration_dropped_from_phase_commit/`, ruling re-derived in the research report and honored below)
- **Research Inputs**: specs/508_shared_extension_metadata_commit_containment/reports/01_shared-extension-metadata-containment.md
- **Artifacts**: plans/01_shared-extension-metadata-containment.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 0ab4bbdeb592ee8251679a80ea3b28400959341e

## Overview

Two independent fixes for two independent mechanisms, both reachable from strictly inside this
record's declared territory (the engine-written-state allowlist library plus the two repo-wide
sync tools). Half (1) lands ruling **(1a)**: widen `engine_written_state_paths()` to admit every
extension's `index-entries.json` as a literal, repo-root-relative member, and amend the library's
stated admission bar so the new members do not sit under a criterion that forbids them. Because
all three Containment sites already source that one library and call that one function, widening
its returned array widens admission at all three with **no edit to any site file** — the only
lever that reaches all three from inside this record's territory, since all three site files are
declared by other open records. Half (2) gives both repo-wide `--write` tools an **entry-level**
`--only` narrowing mode so a per-task invocation cannot rewrite, stage, or sweep a concurrent
sibling's unrelated entries; the unnarrowed whole-corpus `--write` and the whole-corpus `--check`
both survive unchanged.

The two halves are complementary, not alternatives: half (1) stops the **drop** at commit time,
half (2) stops the **sweep** at generation time. Neither closes the one residual found at plan
time (see Risks): `deploy-headless.sh` invokes the deployed regenerator with a bare,
unnarrowable whole-corpus `--write` on every redeploy, and that call site is not in this record's
territory.

### Research Integration

The research report's two rulings are adopted as written, with the implementation shape it
recommends. Key findings carried into the phase structure:

- **All three Containment sites consult the library with zero per-site logic** — so half (1a) is
  implementable without touching `git-commit-phase.sh`, `git-commit-scoped.sh`, or
  `orchestrate-cycle-postflight.sh` (all out of territory; two of them concurrently claimed this
  cycle). Confirmed again at plan time: `scope-excursion-record-lib.sh` and `specs-ignore-lib.sh`
  reference the library only in prose, with no hand-copied literal list, so the dispatch's
  "do not hand-copy the literal path list into any consumer" constraint is already satisfied and
  stays satisfied.
- **`manifest.json` is deliberately excluded** from the library. The manifest-half record landed
  it through a different mechanism — a local, per-site, structurally-derived splice keyed on a
  `files_touched` path under `agent-system/extensions/<ext>/scripts/**` — and adding it here as
  well would create two live, independently-editable rules for one path.
- **Entry-level, not extension-level, narrowing** for half (2). The citation that motivates half
  (2) was three files inside the SAME extension (`core`), so extension-level narrowing would not
  have prevented it.
- **Malformed `--only` is refused, never silently widened** — a deliberate inversion of the
  library's fail-open posture, because here "fail open" means "fail unsafe."

### Carried-Figure Re-Validation

Every trigger-class claim the dispatch's Premise Re-Validation section extracted, checked against
live state at plan time:

| Claim | Verdict |
|---|---|
| Edit target is the source store `agent-system/extensions/core/**` | **Confirmed.** `.extensions.core.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| The library's admission bar requires BOTH (a) engine-written for every/many tasks AND (b) never legitimately declarable in one task's own `file_scope` | **Confirmed verbatim** by direct read; the rejected-candidates list does reject task-owned `specs/{NNN}_*/` paths on criterion (b)'s reasoning. |
| The library prints a three-member array, built with `printf`, no `jq`, no filesystem lookup | **Confirmed.** Live value: `["specs/TODO.md","specs/state.json","specs/events.jsonl"]`. |
| `index-entries.json` exists for 24 extensions | **Confirmed.** 24 files; `ls agent-system/extensions` shows 25 entries of which one is `README.md`, so **every** extension has one. Names: approvals, books, core, cslib, email, epidemiology, filetypes, formal, founder, git, latex, lean, literature, nix, nvim, present, python, rust, sapience, slidev, typescript, typst, web, z3. |
| `generate-context-line-counts.sh --write` rewrites each `index-entries.json` in place, iterating every extension, with no narrowing flag | **Confirmed**, and narrower than the description implies: argument parsing is a single `case "${1:-}"`, so `$2` onward is **silently ignored** today — a `--write --only X` call against an un-upgraded copy performs an unnarrowed whole-corpus write with no error. Phase 2 must restructure parsing, not merely add a branch. |
| `sync-manifest-scripts.sh --write` is surgical per-block but iterates every extension unnarrowed | **Confirmed**; same single-`case` parsing shape, same silent-`$2` consequence. |
| Fail-open posture must survive: every consumer falls back to the two-literal pair | **Confirmed** as a consumer-side property documented in the library header; this plan changes no consumer, so the posture is untouched by construction. |
| The library is sourced, never executed, and sets no shell options a caller inherits | **Confirmed.** No `set` line in the file; the existing suite already pins source-time silence and idempotence (Case (e)). |

Two live-state facts the dispatch did not carry, found at plan time and load-bearing for
sequencing:

1. **`test-engine-written-state-paths-lib.sh` resolves its subject `deploy-tree-first`** — so run
   against an edited-but-not-redeployed source store it exercises the **stale deployed** library.
   `common.sh`'s `CORE_TEST_SUBJECT_MODE=source-store` is the sanctioned override and is used in
   Phase 1's verification; the same suite is re-run in default mode after Phase 7's redeploy.
2. **`deploy-headless.sh` parses the regenerator's summary output** (`^Changed: [0-9]+` and
   `, [1-9][0-9]* changed$`). Phase 2 must leave those two lines byte-compatible on the
   unnarrowed path.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, so no roadmap consultation was performed and no
roadmap phases are included.

## Goals & Non-Goals

**Goals**:

- Land half (1) as ruling (1a): 24 literal `agent-system/extensions/<ext>/index-entries.json`
  members in `engine_written_state_paths()`, with criterion (b) amended to state why a
  sometimes-task-declared path still belongs, and with `manifest.json` explicitly listed as a
  rejected candidate citing the manifest-half record's own mechanism.
- Land half (2) as an entry-level `--only` narrowing mode on **both** repo-wide `--write` tools,
  under one shared flag name and separator convention, with a refuse-on-malformed posture.
- Keep `--check` whole-corpus and unnarrowed in both tools, unconditionally.
- Keep the unnarrowed whole-corpus `--write` available and behaviorally unchanged, including its
  summary-line output format.
- Pin every ruling with tests: the extended library suite, the extended manifest-sync suite, and
  a first-ever dedicated suite for `generate-context-line-counts.sh`.
- Record the new-extension registration obligation the literal list creates.

**Non-Goals**:

- Editing any Containment site (`git-commit-phase.sh`, `git-commit-scoped.sh`,
  `orchestrate-cycle-postflight.sh`) or their suites. Out of territory; two are concurrently
  claimed this cycle. No edge is filed because no ruling here requires them.
- Changing `engine_written_state_paths()`'s signature or adding an argument — that would require
  editing out-of-territory call sites.
- Adding `manifest.json` to the library (see Goals/Research Integration).
- Updating `context/standards/git-staging-scope.md`'s stale three-member statement. That file is
  in concurrent sibling 501's declared `file_scope` for this same cycle; no mechanical doc-sync
  pin asserts its member list against the library (verified at plan time), so the staleness is
  non-blocking. Excluded and recorded, not raced.
- Narrowing `deploy-headless.sh`'s own whole-corpus `--write` call. Not declared by this record.
- Removing or weakening drop-and-warn for a genuine out-of-territory source edit.
- Making any Containment check fatal, or altering the fail-open posture on a missing, empty, or
  malformed `file_scope`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| Half (1a) converts the deploy-driven whole-corpus `--write`'s foreign `line_count` corrections from a silent DROP into a SWEEP into the committing task's commit — the provenance imprecision half (2) exists to stop, at a call site half (2) cannot reach | M | H | Stated honestly rather than papered over: half (1) buys containment correctness, and this residual is the price. Recorded via `issue-record.sh` at plan time (class `scope excursion`) naming `deploy-headless.sh` as the unreached call site and its own territory as the reason. A follow-up record for narrowing that call site is the correct remedy, not an edit here. |
| Restructuring either tool's argument parsing breaks the bare `--write` / `--check` / no-argument invocations real callers use (`deploy-headless.sh`, `check-extension-docs.sh`'s remedy text, `audit-deletion-references.sh`) | H | M | Phase 2 and Phase 4 each keep the existing three invocation shapes as explicit, separately-asserted test cases before adding `--only`; Phase 2 additionally pins the two summary lines `deploy-headless.sh` greps. Phase 7's redeploy exercises the real `deploy-headless.sh` call path end to end. |
| A malformed `--only` silently falls through to an unnarrowed whole-corpus write — reproducing exactly the hazard being fixed | H | M | Refuse-on-malformed is a pinned test case in both suites, not a prose intention: empty value, unresolvable path, `--only` without `--write`, and `--only` paired with `--check` each exit 2 with no write performed. |
| The 24-member literal list silently goes stale when an extension is added | M | M | Degrades gracefully by construction: a stale member for a removed extension never matches a real path; a missing member for a new extension reproduces today's pre-ruling drop for that one extension only. Documented inline next to the amended bar, and Phase 6 adds the obligation to the extension-authoring guide's own `index-entries.json` section. |
| The amended criterion (b) reads as license to admit any sometimes-declared path, eroding the bar | M | M | The carve-out is keyed narrowly to "a repo-wide mechanical regeneration mutates entries beyond what any one task's declaration could describe in advance", never to "this path is sometimes declared" alone — and must not contradict the existing `specs/{NNN}_*/` rejection, which stays verbatim. |
| The two tools' `--only` flags drift apart in name or parsing | L | M | One convention is settled in this plan and is not an implementation choice: flag `--only`, comma-separated, repo-root-relative paths, in both tools. Phase 4 cites Phase 2's landed parser as its model. |
| A concurrent sibling edits `scripts/lib/common.sh` (declared by sibling 525 this cycle), which every suite here sources | M | M | No phase modifies `common.sh`; it is read-only here. Per the dispatch's concurrency note, an unexpected failure inside `common.sh` is treated as a possible sibling in-flight edit and reported, not assumed to be this task's regression. |
| Two suites named by Phase 1/2/3 criteria are already failing at the starting commit, so a `verify-touched.sh` nonzero exit there is ambiguous between "pre-existing" and "this task broke it" | M | H | Measured and tabulated at plan time rather than inherited from any dispatch or hand-off prose: the baseline table in Testing & Validation records each suite's state, and for the failing pair the exact failure shape to compare against. The affected criteria are phrased per-check, never as an exit code. `test-gate-cache-equivalence.sh`'s pre-existing failure also means it is not usable as evidence for Phase 2 at all — which is precisely why Phase 3 creates a dedicated suite, and why Phase 2's real verification is its four hand-run scratch-tree assertions. |
| Phase 1's suite passes against the stale deployed library and the pass is misread as green | H | L | Phase 1 verifies with `CORE_TEST_SUBJECT_MODE=source-store` explicitly, and the suite's own `[SUBJECT]` declaration line plus `common.sh`'s newer-source staleness warning make a stale resolution visible. Re-verified in default mode after Phase 7. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 4 | -- |
| 2 | 3, 5, 6 | 2 (for 3), 4 (for 5), 1 (for 6) |
| 3 | 7 | 1, 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Widen the engine-written-state allowlist and pin the new membership [COMPLETED]

**Goal**: Land half (1a) — admit every extension's `index-entries.json` to
`engine_written_state_paths()`, amend the admission bar so the new members are not governed by a
criterion that forbids them, record the `manifest.json` exclusion, and pin all of it in the
library's own suite so the phase closes green.

**Tasks**:

- [x] Re-read `scripts/lib/engine-written-state-paths-lib.sh` immediately before editing (a
      sibling may have touched it since this plan was written). *(completed)*
- [x] Extend the `printf` literal to add one member per extension, spelled
      `agent-system/extensions/<ext>/index-entries.json`, repo-root-relative, matching the
      existing members' convention. Keep the existing three first, then the 24 in the order
      `ls agent-system/extensions` yields. Build it the same way: a hand-written `printf`
      literal, **no** `jq`, **no** filesystem or `.claude-extensions.json` lookup, and **no**
      change to the function's signature or its `return 0`. *(completed: 27 total members)*
- [x] Update the function's own doc comment, which currently quotes the three-member array
      verbatim, so it no longer contradicts the body. *(completed)*
- [x] Amend the header's admission-bar criterion (b) with the carve-out, distinguishing two
      senses of "declarable": (i) a task's own deliberate, authored edit to one specific entry —
      still properly declared in that task's own `file_scope`, and unaffected, since allowlist
      admission is additive to a task's own declaration rather than exclusive with it; versus
      (ii) the mechanical, repo-wide `line_count` correction the regenerator performs on every
      entry of every extension on every redeploy, regardless of which extension the committing
      task touched — which no single task's declaration could describe in advance, because the
      set depends on which *other* context docs have drifted. Key the carve-out to that
      mechanical-regeneration condition only. Leave the existing `specs/{NNN}_*/` rejection
      verbatim and state that the carve-out does not reach it. *(completed)*
- [x] Add `agent-system/extensions/*/manifest.json` to the rejected-candidates list, naming the
      manifest-half record's own already-landed mechanism (a local, per-site, structurally-derived
      splice keyed on a `files_touched` path under that extension's `scripts/**`) as the reason,
      so a future reader does not helpfully add it a second time. *(completed)*
- [x] Add the staleness note beside the amended bar: a newly created extension owes a new literal
      here, a stale member for a removed extension is harmless, and a missing member reproduces
      the pre-ruling drop for that one extension only. *(completed)*
- [x] Confirm the file still sets no shell options and still only defines the function.
      *(completed: verified no `set` line, shellcheck clean)*
- [x] Update `scripts/tests/test-engine-written-state-paths-lib.sh`: change Case (b)'s exact-count
      assertion from `3` to the new total; add positive-presence cases for three representative
      extensions' `index-entries.json` paths (not all 24, to avoid a brittle fixture); add a
      membership-creep tripwire asserting at least one extension's `manifest.json` is **absent**;
      leave the `specs/CHANGE_LOG.md` / `specs/ROADMAP.md` tripwires, the array-of-strings shape
      case, and the source-time silence/idempotence case unmodified. *(completed)*
- [x] Verify, then commit. *(completed: 14/14 passed source-store mode; verify-touched.sh
      selection of 6 suites, 6 passed, 0 failed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` — selector run once over both paths at plan time returns exactly `test-engine-written-state-paths-lib.sh`, `test-git-commit-phase.sh`, `test-git-commit-scoped.sh`, `test-orchestrate-cycle-postflight.sh`, `test-specs-ignore-lib.sh`, which is the library's enumerated direct-dependent set and no wider.

**Scope Hypothesis**: 24 new members are owed, one per extension, because every one of the 24 extension directories carries an `index-entries.json` (verified at plan time: 24 files found, and `ls agent-system/extensions` yields 25 entries of which one is `README.md`). Confirm with `find agent-system/extensions -maxdepth 2 -name index-entries.json | wc -l` immediately before editing; if the count has moved, the member list follows the live count, not this number.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - add the 24
  literal members; amend criterion (b) with the mechanical-regeneration carve-out; add the
  `manifest.json` rejected-candidate entry; add the staleness note; update the function's own
  doc comment.
- `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` - update the
  exact-count assertion; add representative-membership cases; add the `manifest.json`
  membership-creep tripwire.

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh`
  exits 0, and its `[SUBJECT]` line names the **source-store** library path. The override is
  required: the suite resolves `deploy-tree-first` by default and would otherwise exercise the
  stale deployed copy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` is run and
  its verdict read **baseline-relative, not as an exit code**: the four suites in that selection
  beyond the library's own exceed this phase's edit scope, and one of them
  (`test-git-commit-scoped.sh`) is **already failing at the starting commit**, so the run is
  expected to exit nonzero. The criterion is per-check against the baseline table in Testing &
  Validation: `test-engine-written-state-paths-lib.sh`, `test-git-commit-phase.sh`,
  `test-orchestrate-cycle-postflight.sh`, and `test-specs-ignore-lib.sh` must each still PASS,
  and `test-git-commit-scoped.sh` must still show its baseline shape (92 passed, 1 failed, the
  same fixture-containment assertion) and no other failure.
- The deployed-vs-source drift this phase deliberately creates is **not** asserted clean here; it
  is deferred by name to Phase 7's redeploy.

---

### Phase 2: Add entry-level `--only` narrowing to `generate-context-line-counts.sh --write` [COMPLETED]

**Goal**: Land half (2) for the line_count regenerator: a `--write --only PATH[,PATH...]` mode
that corrects and writes only the entries the caller's own touched context-doc paths resolve to,
leaving every other entry — including other entries in the same extension's file — untouched.

**Tasks**:

- [x] Re-read the script immediately before editing. *(completed)*
- [x] Replace the single `case "${1:-}"` argument parse with a `while` loop over `"$@"`. This is
      required, not cosmetic: today `$2` onward is silently ignored, so a `--write --only X` call
      against the current parser performs an unnarrowed whole-corpus write with no error. Reject
      any unrecognized argument via the existing `Usage:`/exit-2 convention instead of ignoring
      it. *(completed)*
- [x] Add `--only PATH[,PATH...]`: comma-separated, repo-root-relative context-doc paths the
      caller itself touched. Resolve each to the one `(extension, entry)` pair it belongs to,
      reusing the existing `context_dir` / `entry.path` resolution (`<ext>/context/<entry.path>`)
      rather than a second resolver. *(completed)*
- [x] Narrow the write, not the scan: keep the per-extension iteration and the per-entry
      `wc -l` comparison as they are, and gate only the two `*_tsv` appends (and the
      `ext_changed` / `TOTAL_CHANGED` increments) on the entry being a member of the resolved
      narrowing set. An extension with no narrowed-set member must not reach the `awk` rewrite at
      all, so its file is never rewritten and never `mtime`-touched. *(completed)*
- [x] Preserve the `awk` rewrite mechanics verbatim — both the replace path and the
      insert-after-`"path"`-line path for an absent `line_count` key. Narrowing changes which
      entries enter the TSVs, never how a selected entry is rewritten. *(completed)*
- [x] Refuse a malformed `--only` with exit 2 and a `Usage:` line, performing **no write**:
      an empty or missing value; a value with no parseable path; a named path that resolves to no
      known entry in any extension; `--only` given without `--write`; and `--only` given with
      `--check`. *(completed: all five conditions hand-verified)*
- [x] Leave `--check` whole-corpus and unnarrowed, unconditionally. *(completed)*
- [x] Leave the unnarrowed `--write` path behaviorally identical, including the summary block's
      `Changed: N` line and the per-extension `..., N changed` line, both of which
      `deploy-headless.sh` greps. *(completed)*
- [x] Document the new mode in the script's `Usage:` header block alongside the existing two
      modes, and state there that `--check` is never narrowed and why. *(completed)*
- [x] Verify, then commit. *(completed: four hand-run scratch-tree assertions all passed;
      verify-touched.sh selection (test-gate-cache-equivalence.sh) matched its EXPECTED baseline
      failure exactly)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/generate-context-line-counts.sh` — selector run at plan time returns exactly `test-gate-cache-equivalence.sh`, the single suite covering this file; the edit is confined to this one script with no change to any externally visible signature, only an additive flag.

**Scope Hypothesis**: `deploy-headless.sh` is the only consumer that parses this script's stdout format, and it does so through two greps (`^Changed: [0-9]+` and `, [1-9][0-9]* changed$`) — hypothesis from a repo-wide `grep -rn "generate-context-line-counts" agent-system/` at plan time, which found one invoking caller plus prose references in `check-extension-docs.sh`, `audit-deletion-references.sh`, `validate-context-index.sh`, and two docs. Re-run that grep before touching the summary block and confirm no second output-parsing consumer has appeared.

**Files to modify**:

- `agent-system/extensions/core/scripts/generate-context-line-counts.sh` - restructure argument
  parsing into a loop; add `--only` with entry-level resolution and refuse-on-malformed; gate the
  TSV appends on narrowing-set membership; extend the `Usage:` header.

**Verification**:

- A hand-run narrowed `--write` against a scratch copy of the extension tree corrects only the
  named entry and leaves a deliberately-wrong sibling entry in the **same** extension and a
  deliberately-wrong entry in a **different** extension both unchanged (byte-compare both files).
- An unnarrowed `--write` on the same scratch tree still corrects every wrong entry, and its
  summary still emits a line matching `^Changed: [0-9]+` and a per-extension line matching
  `, [1-9][0-9]* changed$`.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` against the
  real tree reports the whole corpus and is unaffected by the new flag; `--check --only X` exits 2
  with no write.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/generate-context-line-counts.sh`
  is run and its verdict read **baseline-relative, not as an exit code**: its only selected suite,
  `test-gate-cache-equivalence.sh`, is **already failing (EXPECTED) at the starting commit**, so
  the run is expected to exit nonzero. The criterion is that that suite's failure shape is
  unchanged from the baseline table in Testing & Validation and no new failure appears. The
  substantive evidence for this phase is the four hand-run scratch-tree assertions above, which
  are this phase's real verification, not the selected-suite run.
- Deployed-vs-source drift is not asserted clean here; deferred by name to Phase 7.

---

### Phase 3: Create the first dedicated suite for `generate-context-line-counts.sh` and register it [COMPLETED]

**Goal**: Pin half (2)'s regenerator behavior in a new fixture-driven suite — the dispatch's
VERIFY section explicitly requires either a new suite or a named existing one, and this script has
no dedicated coverage today — and register the new file in its extension's manifest in the same
phase that creates it.

**Tasks**:

- [x] Create `scripts/tests/test-generate-context-line-counts.sh`, modeled structurally on
      `scripts/tests/test-manifest-scripts-sync.sh`: `common.sh`-sourced
      `common_test_pass`/`common_test_fail` counters, `common_test_workdir_init` with its
      `trap EXIT` cleanup, a synthetic `EXT_DIR` holding only fixture extensions,
      `REPO_ROOT`/`EXT_DIR` always passed explicitly, and `common_test_resolve_subject` in
      **`source-store`** mode (the same choice that suite documents, so the suite never silently
      validates stale deployed logic) followed by `common_test_declare_subject`. *(completed)*
- [x] Build a fixture with at least two extensions, each carrying an `index-entries.json` with
      several entries: one deliberately wrong `line_count`, one wrong entry that must stay
      untouched under narrowing, and one entry whose `line_count` key is entirely absent.
      *(completed: extA with three entries, extB with one)*
- [x] Pin the cases the dispatch's VERIFY section names: a narrowed `--write` corrects only the
      named entry and leaves a concurrently-wrong sibling entry untouched — asserted separately
      for a **same-extension** sibling and a **different-extension** sibling; an unnarrowed
      `--write` still corrects the whole corpus; `--check` is unchanged and whole-corpus under
      both a narrowed and an unnarrowed invocation; a malformed `--only` is refused with no write.
      *(completed: 22 cases, all passing)*
- [x] Add the absent-`line_count`-key insertion case under narrowing, confirming the
      insert-after-`"path"`-line path still fires for a narrowed entry. *(completed)*
- [x] Add a non-rewrite assertion: an extension with no narrowed-set member has a byte-identical
      and `mtime`-identical `index-entries.json` after a narrowed `--write`. *(completed)*
- [x] Register the new suite in `agent-system/extensions/core/manifest.json`'s `provides.scripts`
      array. Prefer `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write`
      (its surgical insertion places the entry at its alphabetical position) over a hand edit;
      confirm with `--check` afterwards. This registration belongs in **this** phase, not a later
      reconciliation phase: `check-extension-docs.sh`'s Rule Q fails on a disk-present,
      undeclared script. *(completed: inserted at its alphabetical position via `sync-manifest-scripts.sh
      --write --only`; `--check` green for `core`)*
- [x] Verify, then commit. *(completed: new suite 22/22; `sync-manifest-scripts.sh --check`
      green; scoped `verify-touched.sh --task-dir` selection of 44 suites surfaced two NEW
      failures that both reproduced as clean passes in isolation (load-induced flakes under
      concurrent sibling batches, not a regression) — recorded via issue-record.sh)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: full

**Tier Justification**: `agent-system/extensions/core/manifest.json` is global extension config — the routing tables, the deploy file map, and every extension-structural lint read it — and the selector run once over this phase's declared path set maps it to 44 suites spanning routing, deploy, gate-selection, lint, and schema surfaces, a cross-cutting blast radius no cheaper tier covers.

**Scope Hypothesis**: exactly one new `provides.scripts` entry is owed (the new suite's own path) and no other manifest key changes. Confirm by running `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` before the registration — it must name exactly that one path as missing — and again after, when it must be green for `core`.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-generate-context-line-counts.sh` - new
  fixture-driven suite covering narrowed `--write`, unnarrowed `--write`, unnarrowed `--check`,
  refuse-on-malformed, absent-key insertion, and the non-rewrite assertion.
- `agent-system/extensions/core/manifest.json` - register the new suite in `provides.scripts`
  (the coupled generated surface this phase's own new file moves).

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-generate-context-line-counts.sh` exits 0
  and declares a `[SUBJECT]` line naming the source-store script.
- `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` reports no missing
  entry for `core`.
- Under `/orchestrate`, this phase's own in-dispatch obligation for its `full` tier is the scoped
  touched-path check `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-generate-context-line-counts.sh agent-system/extensions/core/manifest.json`,
  read **baseline-relative, not as an exit code** — that 44-suite selection contains
  `test-gate-cache-equivalence.sh`, which is already failing (EXPECTED) at the starting commit,
  so the run is expected to exit nonzero. The criterion is per-check against the baseline table
  in Testing & Validation for the suites measured there, and a clean pass for every other suite
  in the selection (none of which was measured at plan time, so any failure among them must be
  investigated as this task's regression unless `run-all.sh` itself classifies it `EXPECTED`).
  The complete gate set is deferred to the orchestration close, not run here.
- Deployed-vs-source drift is not asserted clean here; deferred by name to Phase 7.

---

### Phase 4: Add entry-level `--only` narrowing to `sync-manifest-scripts.sh --write` [COMPLETED]

**Goal**: Land half (2) for the manifest-scripts sync tool under the same flag name and parsing
convention Phase 2 establishes, keeping its surgical line-oriented `awk` insertion mechanics
entirely intact.

**Tasks**:

- [x] Re-read the script immediately before editing. *(completed)*
- [x] Replace the single `case "${1:-}"` parse with the same `while`-loop shape Phase 2 landed,
      for the same reason (`$2` onward is silently ignored today), rejecting unrecognized
      arguments via `Usage:`/exit 2. *(completed)*
- [x] Add `--only PATH[,PATH...]` with the identical convention Phase 2 settled: comma-separated,
      repo-root-relative paths. Here each path is a script file the caller itself added, e.g.
      `agent-system/extensions/core/scripts/lib/foo.sh`. *(completed)*
- [x] Narrow only which missing entries are inserted: filter `missing_list` to the entries the
      named paths resolve to before `_sync_rewrite_scripts_array` is called, and skip the rewrite
      entirely for an extension with no surviving member. Do **not** narrow the `git ls-files` /
      `jq '.provides.scripts[]?'` diff itself — reporting stays whole-corpus so `--check` and the
      per-extension summary lines keep telling the truth. *(completed)*
- [x] Leave `_sync_rewrite_scripts_array` untouched: the alphabetical-position insertion, the
      verbatim reproduction of existing lines, and the previously-last-entry trailing-comma case
      all stay as they are. No `jq` round-trip is introduced. *(completed: function body
      byte-identical to its pre-Phase-4 form)*
- [x] A missing entry belonging to an extension named by no `--only` path is reported, never
      silently inserted — the same disposition today's unnarrowed `--check` gives it.
      *(completed)*
- [x] Refuse a malformed `--only` with exit 2 and no write, on the same five conditions Phase 2
      enumerates. *(completed: all five hand-verified)*
- [x] Leave `--check` whole-corpus and unnarrowed, unconditionally, including the
      declared-but-absent reporting direction, which is never auto-removed. *(completed)*
- [x] Document the new mode in the `Usage:` header block. *(completed)*
- [x] Verify, then commit. *(completed: hand-run scratch-tree narrowed/unnarrowed/check/malformed
      assertions all passed; verify-touched.sh exits 0, both selected suites PASS)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/sync-manifest-scripts.sh` — selector run at plan time returns exactly `test-git-commit-phase.sh` and `test-manifest-scripts-sync.sh`; the edit is confined to this one script and adds a flag without changing any externally visible signature.

**Files to modify**:

- `agent-system/extensions/core/scripts/sync-manifest-scripts.sh` - restructure argument parsing
  into a loop; add `--only` with script-path-to-entry resolution and refuse-on-malformed; filter
  `missing_list` before the rewrite; extend the `Usage:` header.

**Verification**:

- `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` against the real
  tree still reports the whole corpus in both directions and is unaffected by the new flag;
  `--check --only X` exits 2 with no write.
- A hand-run narrowed `--write` against a scratch extension tree inserts only the named entry and
  leaves a concurrently-missing entry in another extension uninserted and that manifest
  byte-identical.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/sync-manifest-scripts.sh`
  **exits 0**. Both suites in that selection (`test-git-commit-phase.sh`,
  `test-manifest-scripts-sync.sh`) are green at the starting commit per the baseline table, so an
  absolute clean pass is the correct criterion here.
- Deployed-vs-source drift is not asserted clean here; deferred by name to Phase 7.

---

### Phase 5: Pin the manifest-sync narrowing in its existing suite [COMPLETED]

**Goal**: Extend `test-manifest-scripts-sync.sh` — the "nearest existing suite" the dispatch's
VERIFY section asks for rather than a new file — to cover Phase 4's narrowing.

**Tasks**:

- [x] Re-read the suite immediately before editing. *(completed)*
- [x] Extend the fixture to a **second** extension carrying its own manifest and its own
      disk-present-but-undeclared script, so a cross-extension non-interference assertion is
      possible at all (today's fixture has one extension). *(completed: fixture2, kept fully
      declared through every pre-existing section, reopened only inside the new narrowing
      section)*
- [x] Extend the `run_sync` helper to accept extra arguments so a narrowed invocation can reuse
      it rather than duplicating the `REPO_ROOT`/`EXT_DIR` wiring. *(completed)*
- [x] Add the cases the dispatch's VERIFY section names: a narrowed `--write` inserts only the
      named missing script and leaves the second extension's concurrently-missing entry untouched
      and its manifest byte-identical; an unnarrowed `--write` still corrects every extension;
      `--check` unchanged and whole-corpus under both an absent and a present `--only` flag
      (`--check --only` refused, per Phase 4); a malformed `--only` refused with no write.
      *(completed)*
- [x] Add one assertion that the surgical insertion mechanics are unchanged under narrowing: the
      narrowed insertion still lands at the entry's alphabetical position and still adds the
      previously-last entry's trailing comma when appending at the end. *(completed: exact
      full-file EXPECTED_NARROWED_FIXTURE comparison)*
- [x] Leave the existing Rule Q fixture cases and the source-store-resolution case unmodified.
      *(completed: fixture2 restored to a clean declared state before those sections run)*
- [x] Verify, then commit. *(completed: 37/37 in the extended suite;
      verify-touched.sh exits 0, 4/4 PASS. Also found and fixed a missing executable bit on
      Phase 3's new test file, both source-store and deployed copies, surfaced by this phase's
      selector run actually executing suites rather than hand-invoking with `bash`)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` — selector run at plan time returns exactly `test-deploy-root-guard.sh`, `test-manifest-scripts-sync.sh`, `test-system-defect-record-signal-b.sh`; the edit is confined to this one test file and changes no production behavior.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` - add a second
  fixture extension; parameterize `run_sync`; add the narrowed-write, unnarrowed-write,
  `--check`-unnarrowed, refuse-on-malformed, and insertion-mechanics-unchanged cases.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` exits 0, with
  every pre-existing case still passing and the new cases reported.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh`
  **exits 0**. All three suites in that selection (`test-deploy-root-guard.sh`,
  `test-manifest-scripts-sync.sh`, `test-system-defect-record-signal-b.sh`) are green at the
  starting commit per the baseline table, so an absolute clean pass is the correct criterion here.
- Deployed-vs-source drift is not asserted clean here; deferred by name to Phase 7.

---

### Phase 6: Record the new-extension registration obligation in the extension-authoring guide [COMPLETED]

**Goal**: Close the staleness tradeoff Phase 1's literal list creates, so an author creating a new
extension has a signal that a new allowlist literal is owed rather than re-deriving the reasoning
from scratch.

**Tasks**:

- [x] Re-read the guide's `### index-entries.json (Recommended)` section immediately before
      editing. *(completed)*
- [x] Add one short paragraph there stating that a new extension's `index-entries.json` path must
      also be registered in `scripts/lib/engine-written-state-paths-lib.sh`, and why: without it,
      the repo-wide `line_count` regeneration that runs before every deploy produces a path the
      Containment sites drop as a scope excursion. *(completed)*
- [x] Add the same obligation as one line in the `### 2. Create Required Files` / Quick Start
      checklist, alongside the other one-time registration steps extension creation already
      requires. *(completed)*
- [x] Use no task-number reference and no record-versioning language (both forbidden under
      `agent-system/**`); cite the library by filename. *(completed: verified via
      check-task-references.sh and check-record-versioning.sh, both 0 findings)*
- [x] Verify, then commit. *(completed with a noted deviation -- see below)*

**Timing**: 0.25 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: the selector run at plan time over this phase's single declared path returns `__FULL_SWEEP__` as its entire output — no suite covers this file, which is the expected result for a pure-guidance markdown edit — so the covering check is the gate subset for a source-store non-`specs/**` markdown edit, `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`, run together with the `prose` row's diff read-through.

**Files to modify**:

- `agent-system/extensions/core/docs/guides/creating-extensions.md` - add the allowlist
  registration obligation to the `index-entries.json` section and to the required-files
  checklist.

**Verification**:

- Diff read-through confirming every changed hunk lies inside prose, with no code block or
  executable surface altered.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  **exits 0** with neither selected gate SKIPping. This gate subset was measured green at the
  starting commit (3 checks, 0 failures), so an absolute clean pass is the correct criterion. The
  `TARGET` is the repository root (the directory holding
  `.claude-extensions.json`), never the resolved `source_dir`, which has no `.claude/` subtree.
  *(deviation: the literal exit-0 criterion did not hold when actually run at this point in the
  wave ordering -- gate 3 (doc-lint) FAILed, but solely on "deployed script content drift
  (deployed != extension source): scripts/tests/test-manifest-scripts-sync.sh", a Phase 5
  residual already explicitly deferred to Phase 7's redeploy in Phase 5's own verification notes,
  the same way every earlier phase defers its own drift. Gate 3 scans ALL extensions' drift, not
  only this phase's own touched file, so an earlier phase's already-acknowledged deferred drift
  surfaces here. Gate 4 (task-reference lint) passed cleanly. This phase's OWN edit is
  independently confirmed clean: diff read-through is pure prose, and
  `check-task-references.sh`/`check-record-versioning.sh` both report 0 findings against
  `creating-extensions.md`. Recorded via `issue-record.sh`, class "plan deviation".)*
- This file is not an `index-entries.json` entry (verified at plan time: `core`'s 184 entry paths
  contain no `docs/` path), so no `line_count` coupling and no coupled generated surface arise
  from this edit.

---

### Phase 7: Redeploy and discharge the scoped touched-path check [COMPLETED]

**Goal**: Regenerate the deployed tree from the edited source store, re-verify every suite this
task touched in its default deploy-tree-first resolution mode, and discharge this task's own
in-dispatch verification obligation while deferring the complete gate set to the orchestration
close.

**Tasks**:

- [x] Confirm Phases 1-6 are all committed and the working tree holds no uncommitted source-store
      change from this task. *(completed: `git status --short -- agent-system/` empty before
      redeploy)*
- [x] Redeploy via `bash .claude/scripts/deploy-headless.sh` so the edited library, both edited
      sync tools, the new suite, the extended suites, and the edited guide reach the deployed
      tree. *(completed: `[deploy-headless] RESULT=landed_verify_clean`, 42 checks/0 failures)*
- [x] Read the deploy's own `[deploy-headless] line_count auto-repair:` report. Its whole-corpus
      `--write` may correct entries this task never touched — the residual named in Risks. Record
      what it reports rather than silently absorbing it, and check `git status --short` for
      foreign `index-entries.json` modifications before staging anything. *(completed: no
      `index-entries.json` appears in `git status --short` post-redeploy for ANY extension — the
      whole-corpus `line_count` recheck found nothing to correct, so the Risks residual did not
      materialize this run)*
- [x] Per the dispatch's concurrency note, stage and commit only this task's own hunks — never a
      directory or glob add. If a foreign uncommitted modification or a foreign commit appears,
      STOP and report it after checking `git log` to confirm the work is not this task's own.
      *(completed: post-redeploy `git status --short` shows only this task's own
      `.return-meta.json`/plan-file changes plus sibling 513's own already-known, untouched
      files; nothing staged or committed from outside this task's scope)*
- [x] Re-run `bash .claude/scripts/tests/test-engine-written-state-paths-lib.sh` in its **default**
      `deploy-tree-first` mode (no `CORE_TEST_SUBJECT_MODE` override) so the widened library is
      verified as deployed, and confirm no staleness warning fires. *(completed: 14/14, no
      staleness warning, `[SUBJECT]` names the deployed path)*
- [x] Re-run `bash .claude/scripts/tests/test-generate-context-line-counts.sh` and
      `bash .claude/scripts/tests/test-manifest-scripts-sync.sh` against the redeployed tree.
      *(completed: 22/22 and 37/37)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check` and
      `bash .claude/scripts/sync-manifest-scripts.sh --check` against the real tree to confirm
      both `--check` modes still report the whole corpus and are green. *(completed: both exit 0,
      604/604 entries exact and 0 missing/absent respectively)*
- [x] Commit. *(completed; scoped touched-path check over this task's full cumulative
      touched-path set surfaced two further NEW failures unrelated to this task's subject matter
      — test-orchestrate-recover-outcome.sh, test-stall-reprompt-wiring.sh — both reproduced clean
      in isolation (10/10, 24/24); recorded via issue-record.sh as the same load-induced-flake
      pattern Phase 3 already recorded)*

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`. The
  sentinel is declared for batch-admission serialization against another concurrent whole-tree
  claimant; because `.claude/` is gitignored in this repository it produces nothing to stage.

**Verification**:

- `bash .claude/scripts/tests/test-engine-written-state-paths-lib.sh` (default mode),
  `bash .claude/scripts/tests/test-generate-context-line-counts.sh`, and
  `bash .claude/scripts/tests/test-manifest-scripts-sync.sh` each exit 0 against the redeployed
  tree, with each suite's `[SUBJECT]` line naming the path it actually resolved.
- `bash .claude/scripts/generate-context-line-counts.sh --check` and
  `bash .claude/scripts/sync-manifest-scripts.sh --check` both exit 0 and both report the whole
  corpus.
- The deployed-vs-source drift gates every earlier phase deferred by name to this phase are
  discharged here, after the redeploy.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh` over this task's touched paths, read
  **baseline-relative** against the baseline table in Testing & Validation (two suites in that
  union are already failing at the starting commit, so a nonzero exit is expected and the verdict
  is per-check); **the complete gate set is
  deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`), not run
  independently here. On a standalone, non-orchestrated run with no orchestration close to defer
  to, `bash .claude/scripts/verify-deploy.sh` runs in full instead.

---

## Testing & Validation

**Measured baseline at the starting commit** (`0ab4bbdeb592ee8251679a80ea3b28400959341e`), for the
union of every suite this plan's phases name. Each phase's criteria above are phrased relative to
this baseline, because several named suites exceed their phase's own edit scope and two of them
(`test-git-commit-scoped.sh`, `test-orchestrate-cycle-postflight.sh`) have subject files
concurrently claimed by sibling 501 this same cycle, so their results are not attributable to this
task:

Measured with `bash .claude/scripts/tests/run-all.sh --only <the nine suites below>`:
**7 passed, 2 failed (1 expected, 1 NEW), 0 skipped, 9 total.**

| Suite | Baseline | Note |
|---|---|---|
| `test-engine-written-state-paths-lib.sh` | PASS | |
| `test-git-commit-phase.sh` | PASS | |
| `test-git-commit-scoped.sh` | **FAIL (NEW)** | 92 passed, 1 failed internally. The single failure is the suite's own fixture-containment self-check: `this repository's own specs/events.jsonl CHANGED during AA8/AA9/AA10`. That is a shared-working-tree artifact — a concurrent writer appended to `specs/events.jsonl` mid-run — not a code defect, and this suite's subject file is in concurrent sibling 501's declared `file_scope` this same cycle. **Held at baseline.** |
| `test-orchestrate-cycle-postflight.sh` | PASS | Subject also claimed by sibling 501; a later failure here is not presumed to be this task's. |
| `test-specs-ignore-lib.sh` | PASS | |
| `test-gate-cache-equivalence.sh` | **FAIL (EXPECTED)** | Classified `EXPECTED` by `run-all.sh` itself. This is the **only** suite covering `generate-context-line-counts.sh`, so Phase 2's and Phase 3's narrowed checks cannot assert an absolute clean pass. **Held at baseline.** |
| `test-manifest-scripts-sync.sh` | PASS | |
| `test-deploy-root-guard.sh` | PASS | |
| `test-system-defect-record-signal-b.sh` | PASS | |

`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
was measured separately and is **green** at the starting commit (3 checks, 0 failures), so
Phase 6's criterion is stated absolutely rather than baseline-relative.

**How the two non-green suites are handled**: Phases 1, 2, and 3 each name a `verify-touched.sh`
selection containing at least one of them, so a `verify-touched.sh` run in those phases is
**expected to exit nonzero** at the starting commit. Their verdict is therefore per-check:
every suite marked PASS above must still pass, the two marked FAIL are held at baseline and
their failure signatures must be unchanged (same suite, same count, same failing assertion
text). A new failure in any PASS suite, or a changed failure shape in either FAIL suite, is this
task's regression. Phases 4, 5, and 6 name only green-at-baseline checks and assert clean
passes outright.

- [x] Half (1a): the library returns the three original members plus one
      `agent-system/extensions/<ext>/index-entries.json` per extension, built with `printf` and no
      `jq`, with the function's signature unchanged. *(verified: Phase 1)*
- [x] Half (1a): the admission bar's criterion (b) carries the mechanical-regeneration carve-out,
      the `specs/{NNN}_*/` rejection survives verbatim, and `manifest.json` appears in the
      rejected-candidates list naming the manifest-half record's mechanism. *(verified: Phase 1)*
- [x] Half (1a): no `manifest.json` path is a member of the returned array (tripwire case).
      *(verified: Phase 1)*
- [x] Fail-open posture unchanged: no consumer is edited, and the two-literal fallback test in
      `test-engine-written-state-paths-lib.sh` still passes unmodified. *(verified: no Containment
      site file was edited by this task)*
- [x] The library still sets no shell options and still only defines its function (source-time
      silence and idempotence cases unmodified). *(verified: Phase 1)*
- [x] No literal path list is hand-copied into any consumer (re-confirm with
      `grep -rn "index-entries.json" agent-system/extensions/core/scripts/lib/` after Phase 1).
      *(re-confirmed at close: zero hits outside engine-written-state-paths-lib.sh itself)*
- [x] Half (2): a narrowed `--write` in each tool corrects/inserts only the named entry, with a
      concurrently-wrong same-extension sibling and a concurrently-wrong different-extension
      sibling both left byte-identical. *(verified: Phases 2-5)*
- [x] Half (2): an unnarrowed `--write` in each tool still corrects the whole corpus, and the
      regenerator's two `deploy-headless.sh`-parsed summary lines are unchanged. *(verified:
      Phases 2, 4, 7)*
- [x] Half (2): `--check` reports the whole corpus in both tools under every invocation shape, and
      `--check --only` is refused. *(verified: Phases 2-5, 7)*
- [x] Half (2): a malformed `--only` is refused with exit 2 and no write, in both tools, on all
      five enumerated conditions. *(verified: Phases 2-5)*
- [x] `sync-manifest-scripts.sh`'s surgical line-oriented insertion mechanics are unchanged under
      narrowing; no `jq` round-trip was introduced. *(verified: Phase 4's `_sync_rewrite_scripts_array`
      left byte-identical, Phase 5's exact full-file comparison)*
- [x] Drop-and-warn for a genuine out-of-territory source edit is untouched: no Containment site
      or its suite is edited, and no containment check is made fatal. *(verified: `git log`
      against this task's commits touches no Containment-site file)*
- [x] `agent-system/extensions/core/manifest.json` declares the new suite; `--check` green for
      `core`. *(verified: Phase 3, re-confirmed Phase 7)*
- [x] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**` (discharged by gate 4 in Phase 6's gate subset and by the orchestration
      close for the rest).

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - widened member
  set, amended admission bar, `manifest.json` exclusion, staleness note.
- `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` - updated
  count assertion, representative-membership cases, `manifest.json` tripwire.
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh` - loop-based argument
  parsing and entry-level `--only` narrowing for `--write`.
- `agent-system/extensions/core/scripts/tests/test-generate-context-line-counts.sh` - new
  fixture-driven suite (this script's first dedicated coverage).
- `agent-system/extensions/core/scripts/sync-manifest-scripts.sh` - loop-based argument parsing
  and entry-level `--only` narrowing for `--write`.
- `agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` - second fixture
  extension and the narrowing cases.
- `agent-system/extensions/core/manifest.json` - `provides.scripts` registration for the new
  suite.
- `agent-system/extensions/core/docs/guides/creating-extensions.md` - new-extension allowlist
  registration obligation.
- Regenerated deployed tree (Phase 7; gitignored, so not a committed artifact).
- Two follow-up records owed, both recorded via `issue-record.sh` during planning rather than
  scheduled here: the stale three-member statement in `context/standards/git-staging-scope.md`
  (concurrent sibling's territory), and narrowing `deploy-headless.sh`'s own whole-corpus
  `--write` call (not this record's territory).

## Rollback/Contingency

Every phase is its own commit, so a single `git revert` of that phase's commit restores the prior
state with no cross-phase coupling; Phases 1, 2, 4, and 6 are mutually independent and revert in
any order. Before any rollback that would discard uncommitted work, take a durable checkpoint
with `bash .claude/scripts/git-snapshot.sh 508 --no-revert` — never the default reverting form,
which the dispatch's concurrency note forbids on this shared working tree.

Per-phase contingencies:

- **Phase 1** — if the widened member set turns out to break a Containment-site suite in a way
  the baseline does not already show, do not edit the site or its suite (out of territory, and
  concurrently claimed). Stop, record the collision, and file the dependency edge the dispatch's
  TERRITORY note describes.
- **Phases 2 and 4** — if either argument-parser restructure cannot preserve a real caller's
  invocation shape, revert that phase and implement `--only` as an additive branch in the existing
  `case` with an explicit guard that rejects any unconsumed trailing argument, accepting the
  narrower parser rather than risking the deploy path.
- **Phase 3** — if the manifest registration cannot be made green (for instance because a
  concurrent sibling is mid-edit in `core/manifest.json`), the new suite file must not be
  committed alone: either complete the registration or hold both back together, since a
  disk-present undeclared script fails Rule Q.
- **Phase 7** — if the redeploy's whole-corpus `line_count` auto-repair dirties foreign
  `index-entries.json` files, do not stage them to make the tree clean. Report what it corrected
  and commit only this task's own hunks; the foreign corrections are the residual named in Risks,
  not this task's work.
