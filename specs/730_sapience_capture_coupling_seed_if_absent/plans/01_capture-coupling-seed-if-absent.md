# Implementation Plan: Task #730

- **Task**: 730 - sapience capture coupling: seed-if-absent
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/730_sapience_capture_coupling_seed_if_absent/reports/01_capture-coupling-seed-if-absent.md
- **Artifacts**: plans/01_capture-coupling-seed-if-absent.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `3810cb078`

## Overview

`process_capture_set()` in the sapience extension's capture writer asserts `on` whenever the
exact-path `capture.projects[]` entry is anything other than `enabled`, so a deliberately
`disabled` entry is treated as drift and overwritten at every session start where the extension
is loaded. The vendor client's own `capture_sync()` is already bidirectional and
timestamp-arbitrated, so the hook's re-assertion is the sole mechanism making extension
activation outrank the app panel. This plan narrows the `on` branch to seed-if-absent, adds the
two test cases that actually pin the new semantics, amends the ruling the
`per-repo-scoping.md` subsection owns, and records the cross-repository correction that cannot be
made from here. Done when a `disabled` exact-path entry survives a session start in an active
repository, an entry-less repository still acquires one enabled, unloading still disables, the
suite passes, and the doc states the new precedence.

### Research Integration

The report verified the diagnosis by direct code read rather than re-deriving it, and its
findings are adopted wholesale: the single-condition fix at `setup-sapience-mcp.sh:359`, the
audit showing none of cases 56-61 or 66-71 exercises `before=disabled` with `value=on`, the
resulting net-new-case recommendation (73 writer-level, 74 hook-level), the
`index-entries.json` `line_count` coupling, and the amendment-phrasing constraint that keeps the
existing "no second writer" claim intact as a serialization claim rather than retracting it.

### Premise Re-Validation (Carried-Figure Discipline)

Both dispatch lines flagged for carried-figure checking were re-measured live at starting commit
`3810cb078`, and every figure the plan leans on was re-measured alongside them. All confirm the
description unchanged:

| Carried claim | Live measurement | Verdict |
|---|---|---|
| Edit target resolves to `agent-system/extensions/sapience/` | `jq -r '.extensions.sapience.source_dir' .claude-extensions.json` -> `/home/benjamin/.config/nvim/agent-system/extensions/sapience` | Confirmed |
| The asymmetric `on`-branch check sits at line 359 | `grep -n 'before" = "enabled"'` -> `359:    if [ "$value" = "on" ] && [ "$before" = "enabled" ]; then` | Confirmed |
| `capture_state_for_path` is exact-path, documented in the script's own header | Header comment at lines 308-318 states the exact-path-not-longest-prefix write-side idempotence decision verbatim | Confirmed |
| `index-entries.json` carries `line_count: 656` for `per-repo-scoping.md`, matching the live file | `wc -l` -> 656; index entry `line_count` -> 656 | Confirmed, still equal |
| Dispatch-named case ranges 56-61 and 66-71 exist; 72 cases total | Case-number inventory -> 1-23, 25-72 (24 unused); 73 and 74 are free | Confirmed |
| `~/.dotfiles/docs/sapience.md` carries the falsified claim | Present at line 250 | Confirmed |
| In-scope source-store files are unmodified at the starting commit | `git status --short -- agent-system/extensions/sapience/` -> empty | Confirmed clean |

### Measured Gate Baselines

Every gate this plan's criteria name was measured at starting commit `3810cb078` and is GREEN,
so all criteria below are phrased absolutely rather than baseline-relative:

| Gate / invocation | Measured result at `3810cb078` |
|---|---|
| `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-sapience-mcp-registration.sh,test-sapience-publish.sh` | source-store mode; 2 passed, 0 failed, 0 skipped |
| `bash agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` (direct) | Passed: 75, Failed: 0, exit 0 |
| The 8 suites the selector maps the doc + index path pair to (`--only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`) | 8 passed, 0 failed, 0 skipped |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, so no roadmap consultation was performed and no
roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- Make the `on` branch of `process_capture_set()` seed an entry only when the exact-path entry is
  `absent`, never overwrite an existing `enabled` or `disabled` entry.
- Keep the writer's own header description of that branch truthful once the branch changes.
- Pin the new semantics with test coverage at both the writer layer and the hook layer, including
  the specific case the acceptance criterion is phrased at (an active repository whose exact
  entry is `disabled` is left untouched).
- State the new intent-level precedence plainly in the subsection that owns the ruling, without
  retracting the serialization-level claim that remains true.
- Keep `index-entries.json`'s `line_count` for the amended doc in step with the file.
- Record the `~/.dotfiles/docs/sapience.md` correction as a durable owner handover under this
  task.

**Non-Goals**:
- Changing the `off` branch. Owner decision (a): unloading the extension still asserts `off`,
  because unloading is an unambiguous stop and is the safe direction.
- Engineering around the consequence that a deliberately-disabled repository stays off across a
  reload of the extension. Owner decision (b): the entry still exists, so re-enabling becomes an
  explicit act (CLI, app panel, or companion keymap). This is documented, not worked around.
- Touching `capture_state_for_path`'s exact-path lookup. It is load-bearing for the
  child-under-enabled-parent-prefix case (case 60) and documented as such in its own header.
- Editing `~/.dotfiles/docs/sapience.md`. Different repository; handled by handover record.
- Editing any deployed `.claude/**` copy, and regenerating the deployed tree. No phase invokes
  whole-tree regeneration, so no phase declares `` `__WHOLE_TREE__` ``.
- Renumbering existing test cases 56-72.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A deployed-tree test pass is mistaken for evidence. `verify-touched.sh` resolves `run-all.sh` deployed-mirror-FIRST (its own `DUAL-MODE, PER-ROOT run-all.sh RESOLUTION` header), and `test-sapience-mcp-registration.sh` sets `WRITER_SRC="$SCRIPT_DIR/../setup-sapience-mcp.sh"` (line 175) — so a deployed-mode pass exercises the stale deployed writer against the stale deployed suite, carrying neither of this task's edits, and goes green either way | H | H | Phases 1 and 2 name the source-store `run-all.sh --only` form as the AUTHORITATIVE pass, and each phase's Verification block states that a deployed-mode pass is explicitly not evidence for it. This is true-read mechanism (ii) — invoking the source store's own edited copy directly — and needs no redeploy, because `WRITER_SRC` is resolved relative to the suite's own location |
| The fix does not take effect in this repository's own sessions until the deployed mirror is regenerated independently | M | H | Expected and already-documented behavior (the one-session-start lag caveat); out of scope by the Non-Goals above. No phase regenerates the tree, and no criterion claims deployed-tree behavior |
| The amendment reads as a retraction of the existing "no second writer exists to disagree with it" claim | M | M | Phase 3's wording requirement distinguishes byte-level serialization identity (unchanged, still one writer) from intent-level precedence (what this change settles), and keeps the existing sentence in place |
| The `index-entries.json` `line_count` for the amended doc is forgotten, being a non-code companion surface | M | M | Declared in the same phase that moves the line count (per the coupled-generated-surface obligation) and reconciled there via `generate-context-line-counts.sh --write`, with `wc -l`/index diff as the phase's own check |
| Record-versioning language leaks into the doc amendment, which sits outside the `specs/**` exemption | M | M | Phase 3 forbids "supersedes", "previously", "no longer", "formerly", and v1/v2 framing by name, and uses the permitted dated-amendment-note shape anchored on a durable filename rather than a draft lineage |

## Decisions

- **The dispatch asks to "update" cases 56-61 and 66-71; research found none of them needs
  editing.** Both are honored rather than one overriding the other: Phase 2's task list requires
  the implementer to re-walk those twelve cases against the changed branch case by case and
  record the per-case verdict, and to edit any case that does turn out to assert the old
  behavior. The predicted outcome — no edit required, because not one of the twelve sets up
  `before=disabled` with `value=on` — is carried as that phase's Scope Hypothesis, to be
  confirmed at implementation time rather than assumed. The dispatch's underlying requirement
  ("assert seed-if-absent semantics, including the specific case that an existing `disabled`
  entry is left untouched for an active repository") is discharged by the two net-new cases,
  which are the only place that assertion can live, since no existing case reaches the changed
  branch.
- **Append new case numbers rather than insert-and-renumber.** 73 and 74 are free. No
  cross-reference to a specific case number of this suite exists outside the file itself, so
  renumbering would cost a touch on every subsequent case for no benefit.
- **The handover carrier is a durable `records/` file, not an orchestration sidecar.** Per
  `plan-format.md`'s correction-target existence obligation, a route decision or withdrawn
  recommendation belongs in the task's own durable record. The research phase also logged the
  handover in `issues.jsonl`; that log is capture-only and surfaces nothing, so the durable
  `records/` file is what the owner actually reads.
- **No redeploy phase.** The dispatch does not ask for one, the deployed tree is regenerated
  independently, and adding a whole-tree-claim phase would serialize this task against every
  sibling for no in-scope benefit. Consequently the pre-redeploy drift-gate and true-read rules
  that bind only in the presence of a `` `__WHOLE_TREE__` `` phase do not bind here — but the
  underlying stale-read hazard they guard against is real for this task's own suite and is
  handled explicitly in Phases 1 and 2 (see the first Risks row).

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Seed-If-Absent in the Capture Writer [COMPLETED]

**Goal**: The `on` branch of `process_capture_set()` returns early for any existing exact-path
entry, seeding only when none exists, with the function's own header description kept truthful.

**Tasks**:
- [x] Re-read `agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` immediately before
      editing (a sibling task is dispatched this same cycle on this shared tree). *(completed)*
- [x] Confirm line 359 still reads `if [ "$value" = "on" ] && [ "$before" = "enabled" ]; then`.
      If it has moved or changed, locate the `on`-branch steady-state test by content rather than
      by line number and proceed against what is actually there. *(completed: confirmed at line 359)*
- [x] Change that condition's second clause from `[ "$before" = "enabled" ]` to
      `[ "$before" != "absent" ]`. *(completed)*
- [x] Update that branch's `log` text so an operator reading non-`--quiet` output learns the rule,
      not just the outcome — it must name the seed-if-absent behavior and report the entry's actual
      state (`enabled` or `disabled`), not assert "already enabled" for a `disabled` entry.
      *(completed)*
- [x] Update `process_capture_set`'s own header comment (immediately above the function,
      currently "exits silently when it already matches VALUE (steady state)"). That description
      is accurate for the `off` branch but becomes false for the `on` branch, which now exits
      silently whenever an entry EXISTS, matching or not. State the asymmetry explicitly, and
      state owner decision (b)'s consequence: a repository whose entry was deliberately turned
      off stays off across a reload of the extension, and re-enabling is an explicit act.
      *(completed)*
- [x] Leave `capture_state_for_path` and its header entirely untouched. *(completed: confirmed via git diff)*
- [x] Leave the `off` branch entirely untouched. *(completed: confirmed via git diff)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: The functional change is one condition clause at line 359, plus two text
changes (that branch's `log` string and the function's header comment), in one file — no other
file and no other function. Confirm by reading the full diff before committing: it must contain
no hunk outside `process_capture_set` and its immediately preceding header comment.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` is the covering check — the
selector maps this path to the single suite `test-sapience-mcp-registration.sh`, measured as that
invocation's entire output with no sentinel, so no cheaper tier is needed and no broader one buys
anything.

**Files to modify**:
- `agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` - `on`-branch steady-state condition, its `log` text, and `process_capture_set`'s header comment

**Verification**:
- The authoritative pass is the SOURCE-STORE invocation
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-sapience-mcp-registration.sh`,
  which must report source-store mode and `1 passed, 0 failed`. Baseline at `3810cb078`: green.
- A deployed-mode pass is explicitly NOT evidence for this phase. `verify-touched.sh` resolves
  `run-all.sh` deployed-mirror-first, and the deployed suite resolves `WRITER_SRC` to the deployed
  writer, so a deployed pass goes green whether or not this edit exists.
- `grep -n 'before" != "absent"' agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh`
  returns the changed line, and `grep -c 'before" = "enabled"'` on the same file returns 0.
- `git diff` on the file shows no hunk touching `capture_state_for_path` or the `off` branch.

---

### Phase 2: Pin Seed-If-Absent at Both Layers in the Test Suite [COMPLETED]

**Goal**: The suite fails if Phase 1's fix is reverted — closing the gap that currently lets all
existing cases stay green with or without the fix — and the dispatch-named case ranges are
walked case by case against the changed branch.

**Tasks**:
- [x] Re-read `agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh`
      immediately before editing. *(completed)*
- [x] Add writer-level **Case 73**, immediately after Case 61's block (which ends near line 792,
      before the Case 62 comment banner). Fixture: `capture.projects` holds one exact-path entry
      at `enabled: false` for the project path; invoke
      `--capture-set on --project "$PROJ73" --quiet`. Assert all three: the stub call count is
      `0`, `--quiet` output is empty, and the entry's `enabled` is still `false` afterward. Mirror
      Case 58's structure, substituting `enabled: false` for `true` in the fixture, and reuse the
      existing `build_sapience_stub` / `sapience_stub_call_count` helpers — no new harness.
      *(completed)*
- [x] Add hook-level **Case 74**, immediately after Case 71's block (ending near line 1137) and
      INSIDE the enclosing `if [ -f "$HOOK_SRC" ]` guard — a case placed outside that guard would
      dereference `$HOOK_SRC` unconditionally. Fixture: the repo's `.claude-extensions.json` shows
      sapience `status: active`, and `capture.projects` already holds an exact entry at
      `enabled: false` for the checkout. Run the hook. Assert: no additional stub invocation, the
      entry stays `enabled: false`, and the hook prints `{}` — matching Case 68's assertion shape.
      *(completed: a settling first invocation was added before the asserted second invocation,
      since the hook's own MCP-registration half also prints a one-time "registered/repaired"
      notice on a cold fixture — otherwise the assertion would fail on an unrelated notice rather
      than on capture state. See Case 69's existing two-invocation idiom, which this mirrors.)*
- [x] Walk cases 56, 57, 58, 59, 60, 61, 66, 67, 68, 69, 70 and 71 one at a time against the
      changed branch and record the per-case verdict in the implementation summary. For each,
      state its fixture's `before` state and the `value` it drives. Edit any case that asserts the
      old overwrite-`disabled` behavior. Do not edit a case merely because the dispatch named its
      range. *(completed: walk recorded in the implementation summary; no existing case edited —
      none sets up before=disabled with value=on)*
- [x] Do not renumber any existing case. *(completed: confirmed via git diff)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Two net-new cases (73, 74) and zero edits to existing cases, because not one
of the twelve dispatch-named cases sets up `before=disabled` with `value=on`. Confirm by the
case-by-case walk above, not by assumption; the walk's own output is the confirmation. If any case
does need editing, edit it — the file is already declared below either way. Independently confirm
73 and 74 are still free before writing them
(`grep -oE 'Case [0-9]+' <file> | grep -oE '[0-9]+' | sort -n | uniq`); the inventory measured
1-23 and 25-72 at the starting commit.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` is the covering
check — the selector maps this path to `test-sapience-mcp-registration.sh` and
`test-sapience-publish.sh`, measured as that invocation's entire output with no sentinel.

**Files to modify**:
- `agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` - new Cases 73 and 74; any case the walk shows asserts the old behavior

**Verification**:
- The authoritative pass is
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-sapience-mcp-registration.sh,test-sapience-publish.sh`,
  reporting source-store mode and `2 passed, 0 failed`. Baseline at `3810cb078`: green.
- A deployed-mode pass is explicitly NOT evidence for this phase, for the same deployed-first
  resolution reason stated in Phase 1 — compounded here, since the deployed suite copy does not
  contain Cases 73 or 74 at all.
- **Falsification check, the one that proves the new cases bite**: temporarily restore the old
  condition in a scratch copy of the writer (never in the tracked file) and confirm Cases 73 and
  74 FAIL against it; then confirm they pass against the real Phase 1 writer. A new case that
  passes under both conditions has not pinned anything.
- The direct source-store run
  `bash agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` reports
  `Failed: 0` and exits 0, with a `Passed:` count of at least 77 (baseline 75 plus the two new
  cases).

---

### Phase 3: Amend the Reconciliation Ruling and Its Line-Count Surface [COMPLETED]

**Goal**: The subsection that owns the capture/activation reconciliation ruling states the new
intent-level precedence plainly, without retracting its serialization-level claim, and the index
entry that derives that file's line count is back in step.

**Tasks**:
- [x] Re-read
      `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md`
      immediately before editing, and re-confirm the `### Capture/Activation Reconciliation`
      heading is still at line 459. *(completed)*
- [x] Add a dated amendment note to that subsection, in the permitted
      `**Amended by** <durable anchor>, <date>:` shape, anchored on
      `scripts/setup-sapience-mcp.sh`'s `process_capture_set()` seed-if-absent rule — a filename
      and function, never a task number and never a draft lineage. *(completed)*
- [x] The note must state three things: (i) an existing `enabled` or `disabled` exact-path entry
      is never overwritten by session-start re-assertion, and only an `absent` entry is seeded;
      (ii) the existing "no second writer exists to disagree with it" claim holds for byte-level
      serialization — the vendor client remains the sole writer under its own lock — and the
      conflict this amendment resolves is one of INTENT, which that claim is silent about; and
      (iii) owner decision (b)'s consequence, that a repository whose entry was deliberately
      turned off stays off across a reload of the extension, so re-enabling is an explicit act via
      the CLI, the app panel, or the companion keymap. *(completed)*
- [x] Leave the existing "no second writer" sentence in place. Do not delete it, walk it back, or
      frame it as an error. *(completed: confirmed via git diff, a pure insertion)*
- [x] Use none of: "supersedes", "previously", "no longer", "formerly", "used to", "withdrawn",
      or any v1/v2 framing. This file is a deliverable outside the `specs/**` exemption, so
      `no-record-versioning-in-deliverables.md` binds in full. *(completed: confirmed via grep)*
- [x] Reconcile the derived line count:
      `bash .claude/scripts/generate-context-line-counts.sh --write`. Naming the deployed copy is
      correct and safe here — it writes to the source store, needs only a pre-existing deployed
      `scripts/` tree rather than a redeploy, and this task touches none of its logic, so there is
      no stale-read hazard in invoking it. *(completed)*
- [x] Confirm the reconciliation landed: `wc -l` on the amended file equals the
      `line_count` the index entry for `project/sapience/domain/per-repo-scoping.md` now carries.
      If `--write` did not update it, set it by hand to the measured value. *(completed: both 671)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Two files move — the doc gains one amendment note inside one subsection, and
the index gains a new `line_count` integer for exactly one entry. The `line_count` was 656 and
equal to the live file at the starting commit, so it will move by exactly the number of lines the
note adds. Confirm by `git diff --stat` showing only these two paths, and by the `wc -l`/index
equality check above rather than by arithmetic on the predicted note length.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md
agent-system/extensions/sapience/index-entries.json` is the covering check — run once over both
paths, the selector maps the pair to `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`, which no cheaper tier
reaches.

**Files to modify**:
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md` - dated amendment note in the `Capture/Activation Reconciliation` subsection
- `agent-system/extensions/sapience/index-entries.json` - `line_count` for the `project/sapience/domain/per-repo-scoping.md` entry, the surface that derives the quantity this phase moves

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
  reports `8 passed, 0 failed`. Baseline at `3810cb078`: green, so an absolute pass is owed here,
  not a baseline-relative verdict.
- `wc -l` on the amended doc equals its `index-entries.json` `line_count`, checked by reading both
  values, not by assuming `--write` succeeded.
- Diff read-through of the amendment confirms the existing "no second writer" sentence is present
  and unmodified, and that none of the forbidden record-versioning words appears in the added
  text.

---

### Phase 4: Record the Cross-Repository Handover and Close the Task's Verification [COMPLETED]

**Goal**: The owner has a durable record of the `~/.dotfiles/docs/sapience.md` correction this
change makes necessary, and this task's touched-path verification is discharged with the complete
gate set explicitly deferred to the orchestration close.

**Tasks**:
- [x] Create `specs/730_sapience_capture_coupling_seed_if_absent/records/` if absent. *(completed)*
- [x] Write `dotfiles-capture-precedence-handover.md` there. It must name: the target file
      `~/.dotfiles/docs/sapience.md`, its "Adding a repository" section, the sentence this change
      falsifies ("Turning capture off for a repository whose extension stays loaded therefore does
      not hold — unload the extension instead", confirmed present at line 250 at starting commit
      `3810cb078`), the replacement statement the owner should make there (turning capture off for
      a loaded repository now holds, because session-start re-assertion seeds only an absent
      entry; unloading remains the way to assert `off`), why it was not edited here (different
      repository), and the durable anchor for the behavior —
      `scripts/setup-sapience-mcp.sh`'s `process_capture_set()` plus the amended
      `Capture/Activation Reconciliation` subsection. *(completed: re-confirmed present at line 250
      live, not just at starting commit)*
- [x] State in the record what the owner should do if line 250 no longer carries that sentence by
      the time they act on it: re-locate the claim by content within the "Adding a repository"
      section, and if it is already gone, treat the handover as discharged. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Scope Hypothesis**: One net-new file under this task's own `records/` directory, and no edit to
any file outside `specs/730_sapience_capture_coupling_seed_if_absent/`. Confirm with
`git status --short` scoped to the task directory before committing. In particular, nothing under
`~/.dotfiles/` is touched; the handover is a record, not an edit.

**Files to modify**:
- `specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md` - new owner handover record for the cross-repository correction

**Verification**:
- This phase's own in-dispatch obligation is the scoped touched-path check:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md agent-system/extensions/sapience/index-entries.json specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md`
  run once over the whole set.
- Because `verify-touched.sh` resolves `run-all.sh` deployed-mirror-first, that invocation does not
  by itself exercise this task's source-store suite edits. The source-store pass is therefore also
  owed here and is the authoritative one for the two code paths:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-sapience-mcp-registration.sh,test-sapience-publish.sh`
  reporting source-store mode and `2 passed, 0 failed`.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch
  gate stage), not run independently as this phase's own criterion. Under a standalone,
  non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` from the repository root directly instead.
- The handover record exists, is non-empty, and names the target file, the falsified sentence, and
  the replacement statement.
- `bash .claude/scripts/check-task-references.sh` is not owed over the record: `specs/**` is that
  lint's own exempt tree by design, so the record's verification is the diff read-through above.

---

## Testing & Validation

Mapped directly to the dispatch's "Done when" criteria:

- [x] An active repository with a `disabled` exact-path entry is left untouched across a session
      start — pinned by new hook-level Case 74, and falsified against the old condition per
      Phase 2's falsification check. *(completed)*
- [x] A repository with no entry still acquires one enabled — existing Case 56 (writer) and
      Case 66 (hook), confirmed still passing. *(completed)*
- [x] Unloading still disables — existing Case 57 (writer, `off` against `enabled`) and Case 67
      (hook, inactive branch), confirmed still passing with the `off` branch untouched. *(completed)*
- [x] A writer-level `disabled` entry is left untouched under `--capture-set on` — new Case 73.
      *(completed)*
- [x] The test suite passes: `bash agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh`
      reports `Failed: 0` and exits 0. *(completed: Passed 77, Failed 0, exit 0)*
- [x] `per-repo-scoping.md` states the new precedence, in a dated amendment that leaves the
      serialization claim intact. *(completed)*
- [x] `index-entries.json`'s `line_count` for that file equals its live `wc -l`. *(completed: 671 == 671)*
- [x] The owner handover record for `~/.dotfiles/docs/sapience.md` exists under this task's
      `records/`. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` (modified)
- `agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` (modified)
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md` (modified)
- `agent-system/extensions/sapience/index-entries.json` (modified)
- `specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md` (new)
- `specs/730_sapience_capture_coupling_seed_if_absent/summaries/01_capture-coupling-seed-if-absent-summary.md` (new, at implementation close)

## Rollback/Contingency

Each phase commits separately, so reverting is per-phase via `git revert` of that phase's commit —
no working-tree discard is needed, and none should be used.

If a phase must be abandoned mid-edit with uncommitted changes present, take a durable
non-reverting checkpoint first — `bash .claude/scripts/git-snapshot.sh 730 --no-revert` — rather
than the default reverting form, which the territory block for this cycle prohibits outright while
a sibling task shares this working tree. Only a genuine rollback uses the reverting form, per
`context/contracts/recovery.md`'s rollback rung.

Phase-specific contingencies:
- Phase 1 alone is safe to revert in isolation; the suite returns to its measured baseline of
  75 passing cases.
- Reverting Phase 1 while keeping Phase 2 leaves Cases 73 and 74 failing, which is the correct and
  intended signal, not a defect to suppress.
- Phase 3's line-count reconciliation is re-derivable at any time by re-running
  `bash .claude/scripts/generate-context-line-counts.sh --write`.
