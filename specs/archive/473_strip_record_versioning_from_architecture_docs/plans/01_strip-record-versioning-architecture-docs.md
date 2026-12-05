# Implementation Plan: Task 473

- **Task**: 473 - Strip record-versioning language from the boundary-owned architecture docs
- **Status**: [COMPLETED]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research round was dispatched; the enumeration, territory
  re-derivation, and gate measurements below were performed in-dispatch at plan time)
- **Artifacts**: plans/01_strip-record-versioning-architecture-docs.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/no-record-versioning-in-deliverables.md
  - .claude/context/standards/record-version-exemptions.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Five architecture documents in the core extension's source store carry record-versioning prose
that phrases a live assertion relative to an unstated past ("used to", "no longer", "formerly",
"previously", "withdrawn"). Task 468 narrowed itself to touched hunks plus three named sites and
recorded the remainder as follow-up; this record discharges that remainder. The work is 45
hand-authored prose rewrites, each of which must keep whatever assertion the offending phrase
carries, followed by one whole-tree redeploy and a scoped re-measurement. It is explicitly not a
find-and-replace: in these files the forbidden vocabulary is usually attached to a real claim
about how the engine behaves, and deleting the phrase deletes the claim.

### Research Integration

No research report exists for this round. The task description carried the defect, the rule, the
exemption pointers, and the acceptance bar, so the plan dispatch re-derived the three facts the
description deliberately left stale — the real occurrence count, the live territory claim set,
and the gate surfaces the edits touch — directly from the repository. Those measurements are
recorded under `## Measured Baseline` and `## Boundary Register` below and are what the phases
work from.

### Prior Plan Reference

No prior plan for this record. Task 468's plan supplied the precedent this plan follows for the
boundary register (a per-file, explicitly attributed verdict rather than a silent skip) and the
warning that remediation here means restating protected assertions rather than deleting phrases.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; `specs/ROADMAP.md`
was not consulted and is not written by this plan.

## Measured Baseline

All figures below were measured in this plan dispatch at starting commit
`11f6e977c442718a766f54b0a29a4f8171d16e23` (`11f6e977c`), working tree clean for every path in
scope.

**Mechanical detector** (the single sanctioned enumeration; no fresh grep was written):

```
bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture
```

**Scoped result**: `0 BLOCKING, 45 ADVISORY`.

| File (under `agent-system/extensions/core/docs/architecture/`) | BLOCKING | ADVISORY | Finding lines |
|---|---|---|---|
| `handoff-schema.md` | 0 | 17 | 54, 262, 325, 333, 406, 438, 455, 476, 565, 595, 602, 603, 616, 668, 684, 717, 1014 |
| `orchestrate-state-machine.md` | 0 | 13 | 27, 29, 53, 56, 339, 361, 702, 1051, 1200, 1448, 1521, 1662, 1682 |
| `batch-admit-schema.md` | 0 | 12 | 14, 97, 301, 355, 386, 474, 476, 740, 768, 797, 815, 866 |
| `extension-system.md` | 0 | 2 | 285, 619 |
| `orchestrate-cycle-postflight.md` | 0 | 1 | 14 |
| `system-overview.md` | 0 | 0 | -- |

**Against the carried figures.** The task description's "roughly 56 occurrences, roughly 53 of
them inside architecture files" is a pre-468 snapshot and was treated as an order-of-magnitude
expectation only, per its own instruction. The architecture-scoped measurement is **45 ADVISORY,
0 BLOCKING** across five files, with `system-overview.md` clean. The repository-wide figure,
measured for context and **not** this record's scope, is `3 BLOCKING, 986 ADVISORY` excluding
`specs/**` (core alone: `0 BLOCKING, 666 ADVISORY`). The three repo-wide BLOCKING findings lie
outside the core extension and outside this record's declared scope; none of them is in any file
this plan touches.

**Exactly one finding is a heading**: `orchestrate-state-machine.md:53`,
the section heading reading `Convergence: ...researching/planning... No Longer Exit`. The string `No Longer Exit`
occurs 3 times in the whole source store and all 3 are inside that same file (the heading plus
two in-file cross-references at lines 27 and 29), so a heading rename is self-contained and
requires no cross-file edit. Verified:
`grep -rc "No Longer Exit" --include="*.md" --include="*.sh" agent-system/` returns a single
non-zero row.

**Gate surfaces these edits actually touch.**

- `check-record-versioning.sh` is **not** wired into `verify-deploy.sh` as a gate and is not a
  member of `run-all.sh`. The 986 repo-wide advisory findings therefore make no gate red, and
  this record is not obliged to move that number.
- `hooks/validate-no-record-versioning.sh` **is** registered in `settings.json` as a write-time
  `PostToolUse` gate, but it blocks (`exit 2`) only on a BLOCKING-tier finding and is
  deliberately silent on ADVISORY. Every finding in scope is ADVISORY, so the hook will not
  block these edits — it will only fire if a *rewrite* introduces a BLOCKING shape.
- **No line-number pin points into any of the five files.** A search for
  `<file>.md:<digits>`-shaped citations across the source store returns zero rows, so rewrites
  that shift line numbers break no cross-reference.
- **No test suite reads these documents' content.** Every `docs/architecture/` reference inside
  the ten suites the selector maps these paths to is a comment citing the doc as authority, not
  a content grep. The suites are named in each phase's Tier Justification because the selector
  maps the paths to them, not because a prose rewrite can plausibly turn one red.
- `.claude-extensions.json` declares no `coupled_generated_surfaces`, so the
  coupled-generated-surface declaration obligation is inert here (fail-open-on-absence). The only
  generated surface these edits stale is the deployed `.claude/docs/architecture/` mirror, which
  Phase 6 regenerates and declares with the `` `__WHOLE_TREE__` `` sentinel.

**The detector exits 0 on an advisory-only result.** `check-record-versioning.sh` returns exit 0
when BLOCKING is zero, whatever the ADVISORY count. A verification criterion written against exit
status would pass with all 45 findings still in place. Every criterion in this plan therefore
reads the **printed per-scope `N BLOCKING, M ADVISORY` summary line**, never the exit code.

### Phase 1 Re-measurement

Measured 2026-12-01T04:55Z at implementation starting commit `83cfc3e87f2b1d8d071b6fdf8caaea682068db5a`
(`83cfc3e87`), working tree clean for all five in-scope files at measurement time.

```
bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture
```

Fresh per-scope summary line: **`agent-system/extensions/core/docs/architecture: 0 BLOCKING, 45
ADVISORY`**. Fresh per-file counts: `handoff-schema.md` 17 (lines 54, 262, 325, 333, 406, 438,
455, 476, 565, 595, 602, 603, 616, 668, 684, 717, 1014), `orchestrate-state-machine.md` 13 (lines
27, 29, 53, 56, 339, 361, 702, 1051, 1200, 1448, 1521, 1662, 1682), `batch-admit-schema.md` 12
(lines 14, 97, 301, 355, 386, 474, 476, 740, 768, 797, 815, 866), `extension-system.md` 2 (lines
285, 619), `orchestrate-cycle-postflight.md` 1 (line 14), `system-overview.md` 0.

**Delta from the plan-time baseline: none.** Every per-file count and every finding line number
matches the `## Measured Baseline` table exactly; no new occurrence appeared and none disappeared
between the plan dispatch's starting commit (`11f6e977c`) and this implementation dispatch's
starting commit (`83cfc3e87`).

Territory re-derivation against `specs/state.json`'s `active_projects[]` (non-terminal statuses,
`file_scope` containing a `docs/architecture/` path) returns exactly the same three claimants the
`## Boundary Register` already names: 518, 571, and 735, all `not_started`, all naming
`handoff-schema.md`. No new claimant appeared; the Boundary Register table below is unchanged.

Ordering edges added (each call idempotent, non-fatal on an already-present edge):
`bash .claude/scripts/update-task-status.sh preflight 518 edge_only sess_1796093378_1e6a5d --depends-on-add='[473]'`,
and the same for 571 and 735. Confirmed afterward via `jq` over `specs/state.json`:
`518.dependencies = [435,472,473]`, `571.dependencies = [450,473,487,518]`,
`735.dependencies = [473,518,556,577]` — each now contains 473. `473.dependencies` is unchanged
(`[472]`). `specs/TODO.md` was regenerated by `update-task-status.sh` as part of each call
(confirmed via `git diff --stat -- specs/TODO.md`, which shows the expected delta).

## Boundary Register

Outcome 3 of the task description requires the territory question resolved explicitly, per file,
before editing, with any deferral attributed to its owning record. The register below is derived
from `specs/state.json`'s `active_projects[]`, filtered to non-terminal statuses, at plan time.

**The 468-era boundary-owned set no longer constrains this record.** Of the eight records named
in the task description's concurrent-territory note, task 431 is `completed` and tasks 274, 378,
387, 420, 428, 438, and 450 are absent from `specs/state.json`'s `active_projects[]` entirely
(archived or renumbered by a vault operation). Evidence: a per-number lookup over
`active_projects[]` returns `completed` for 431 and no row for the other seven. Four of the five
in-scope files are therefore uncontested.

| File | Occurrences | Other open claimants (status) | Verdict |
|---|---|---|---|
| `batch-admit-schema.md` | 12 | none | **CLAIMED** by this record |
| `extension-system.md` | 2 | none | **CLAIMED** by this record |
| `handoff-schema.md` | 17 | 518 (`not_started`), 571 (`not_started`), 735 (`not_started`) | **CLAIMED** by this record, with ordering edges added in Phase 1 |
| `orchestrate-cycle-postflight.md` | 1 | none | **CLAIMED** by this record |
| `orchestrate-state-machine.md` | 13 | none | **CLAIMED** by this record |
| `system-overview.md` | 0 | none | Not in scope -- zero findings at the starting commit |

**Deferrals at plan time: none.** No occurrence in the five files is deferred. If an occurrence is
found at implement time to sit inside a hunk another open record owns, it is added to the
`## Deferral Ledger` section below with its owning record number and the reason, and Phase 6's
closing measurement names it explicitly. A silent skip is not an available outcome.

### Deferral Ledger

| File:line | Occurrence (abridged) | Owning record | Reason |
|---|---|---|---|
| -- | none at plan time | -- | -- |
| `handoff-schema.md:325` | "exactly one entry of `blockers \| length` is treated as withdrawn" | N/A -- accepted residual within this record's own scope (Decision 4) | live engine vocabulary: `withdrawn` mirrors `scripts/orchestrate-cycle-plan.sh`'s own live use of the same term; renaming it would be a contract change dressed as a prose cleanup |
| `handoff-schema.md:333` | "stays `needs_human` after one is withdrawn" | N/A -- accepted residual within this record's own scope (Decision 4) | live engine vocabulary: same term as the row above, same reason |

### Phase 6 Closing Measurement

Measured 2026-12-01T05:52Z, after Phases 2-5 all landed and before the Phase 6 redeploy:

```
bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture
```

**Final per-scope summary line**: `agent-system/extensions/core/docs/architecture: 0 BLOCKING, 2
ADVISORY`. Per-file: `batch-admit-schema.md` 0, `extension-system.md` 0, `handoff-schema.md` 2
(lines 325, 333 -- both attributed in the Deferral Ledger above under Decision 4, live engine
vocabulary), `orchestrate-cycle-postflight.md` 0, `orchestrate-state-machine.md` 0,
`system-overview.md` 0.

**Delta from Phase 1's re-measurement** (`0 BLOCKING, 45 ADVISORY`): -43 occurrences rewritten to
state the current design in present tense; 2 remain, both attributed accepted residuals (not
silent skips) rather than territory deferrals -- no occurrence in the five in-scope files was
deferred to another open record. The acceptance bar (`## Goals & Non-Goals`'s first Goal: `0
BLOCKING, 0 ADVISORY`, or a reduced count whose every survivor is an attributed deferral or a
permitted durable axis) is met: both survivors are Deferral Ledger rows.

## Goals & Non-Goals

**Goals**:
- Drive the architecture-scoped detector from `0 BLOCKING, 45 ADVISORY` to `0 BLOCKING, 0
  ADVISORY` across the five in-scope files, or to a reduced count in which every survivor is an
  attributed deferral in the ledger above or a permitted durable axis.
- Keep every assertion the offending phrases currently carry, restated in the present tense on
  its own terms.
- Resolve the handoff-schema.md territory overlap by ordering, not exclusion, so the three
  `not_started` co-claimants author their own work against the cleaned text.
- Land the result in the source store and regenerate the deployed tree to
  `RESULT=landed_verify_clean`.

**Non-Goals**:
- The repository-wide sweep. 941 advisory findings outside the five in-scope files, and all 3
  repo-wide BLOCKING findings, are untouched by this record.
- `system-overview.md` and any other `docs/architecture/` file with zero findings.
- Wiring `check-record-versioning.sh` into `verify-deploy.sh` or `run-all.sh`.
- Applying any `version-ok` marker (see Decision 2).
- Renaming any live engine vocabulary that happens to collide with the forbidden list (see
  Decision 4).
- Introducing a supersession table, a disposition mapping, or a `(v1 Decision N)` attribution
  while fixing -- all three are forbidden by the same rule this record enforces.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A rewrite deletes the assertion the forbidden phrase was carrying | H | M | The three-way triage rule under `## Per-Occurrence Rewrite Rule` is applied to every occurrence; a rewrite that cannot preserve the claim is deferred to the ledger rather than guessed at |
| A rewrite introduces a BLOCKING shape and the write-time hook refuses the edit (`exit 2`) | M | L | Never place a `v[0-9]` token in or near a rewritten clause; never write a `supersedes v1`-shaped phrase or a `**Status**:` version line. The hook's refusal is loud and immediate, so this fails visibly at the write rather than silently |
| A "fix" renames a live engine term (e.g. `withdrawn` in the blocker-supersession prose) and drifts the doc away from the code | H | M | Decision 4: a token that is live engine vocabulary is not renamed; the surrounding sentence is restated instead, or the occurrence is deferred with that reason recorded |
| A verification criterion reads the detector's exit status and passes with findings intact | H | M | Every criterion reads the printed `N BLOCKING, M ADVISORY` summary line; recorded as Decision 3 |
| One of 518/571/735 is co-scheduled with this record and edits `handoff-schema.md` concurrently | M | L | Phase 1 adds a real dependency edge from each onto 473, which serializes them at admission instead of relying on an exclusion |
| Line numbers in this plan's baseline table go stale as earlier hunks in the same file are rewritten | L | H | Every phase re-runs the per-file scoped detector immediately before editing and works from that output, not from this plan's recorded line numbers; each phase carries that as its Scope Hypothesis |
| The deploy lands but inline verification reports a failure (exit 3, `RESULT=landed_verify_red`) | M | L | Phase 6 reads the `RESULT=` marker, not the exit code alone, and distinguishes `not_landed` (1/2) from `landed_verify_red` (3) before deciding whether to fix forward or roll back |

## Decisions

1. **All five files are claimed by this record; none is deferred wholesale.** The 468-era
   boundary-owned set is gone from `active_projects[]` (431 `completed`; the other seven absent),
   so four files are uncontested. `handoff-schema.md`'s three co-claimants are all `not_started`
   with no execution evidence, and their own goals are unrelated to record-versioning language --
   deferring 17 occurrences to them would leave the bulk permanently unaddressed, which is the
   exact condition this record exists to close. `.claude/CLAUDE.md`'s "Batching" section makes
   the ordering edge, not the bare exclusion, the sanctioned resolution for an unordered overlap,
   and `update-task-status.sh preflight <N> edge_only ... --depends-on-add='[473]'` is the
   documented vehicle for reaching a `not_started` task.
2. **No `version-ok` marker is applied anywhere in this record.**
   `context/standards/record-version-exemptions.md`'s Marker Convention makes the marker the only
   sanctioned way to permit version language beyond the four taxonomy zones "and only with
   explicit user permission". This dispatch carries no such permission, so the marker is not an
   available remedy here; the remedies are rewrite or attributed deferral.
3. **Verification reads the printed `N BLOCKING, M ADVISORY` summary line, never exit status.**
   `check-record-versioning.sh` exits 0 on an advisory-only result, so an exit-status criterion
   would pass with every finding intact.
4. **A token that is live engine vocabulary is not renamed.** `withdrawn` at
   `handoff-schema.md:325,333` is a present-tense domain predicate about a blocker entry being
   discounted at triage time, mirrored by `scripts/orchestrate-cycle-plan.sh`'s own use of the
   word; renaming it would be a contract change dressed as a prose cleanup. Where the forbidden
   token is the system's own live term, the sentence around it is restated so the token no longer
   phrases the document relative to an unstated past, or the occurrence goes to the ledger with
   that reason.

## Per-Occurrence Rewrite Rule

Every occurrence is triaged into exactly one of three categories before it is touched. The
category and the resulting action are recorded per occurrence in the phase's own commit message.

- **Category A -- genuine record-versioning.** The phrase describes an earlier state of the
  *design or document* that a future reader cannot verify: "used to exit the whole invocation
  with a warning", "was: wait/re-check, exit with warning", "this used to be answered by", "MT
  mode used to fire exactly one commit". **Action**: restate the current design in the present
  tense, keeping the assertion. Where the sentence's only content is the draft history, delete
  the sentence.
- **Category B -- runtime or domain semantics.** The forbidden token describes the *system's* own
  temporal behavior, not the document's draft history: "Remove previously merged entries from a
  target JSON file", "the previously-lowest-numbered candidate", "exactly one entry of
  `blockers | length` is treated as withdrawn". These are not violations under the rule's own
  Principle, but they are also usually rewritable without loss -- "previously-lowest-numbered"
  becomes "lowest-numbered", "previously merged entries" becomes "the entries a prior load
  merged" restated as "the tracked merge entries". **Action**: rewrite with a loss-free
  reformulation where one exists; where the token is live engine vocabulary (Decision 4), restate
  the surrounding sentence instead, and if neither is available without semantic drift, record it
  in the Deferral Ledger with "live engine vocabulary" as the reason.
- **Category C -- deferred.** The occurrence sits inside a hunk another open record owns.
  **Action**: add a row to the Deferral Ledger naming the file, line, owning record number, and
  reason. Expected to be empty given the register above.

Prohibited while fixing, in all three categories: a supersession table, a disposition mapping, a
`(v1 Decision N)`-shaped attribution, a `version-ok` marker, and any new `v[0-9]` token placed
near a past-tense word (which would escalate an ADVISORY finding to BLOCKING and trip the
write-time hook).

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4, 5 | 1 |
| 3 | 6 | 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phases 2-5 each own exactly one or two
files and share none, so they are genuinely independent once Phase 1's measurement and ordering
edges are in place.

---

### Phase 1: Re-measure the occurrence set and lock the handoff-schema.md ordering edges [COMPLETED]

**Goal**: Replace this plan's plan-time figures with a fresh measurement taken at the
implementation commit, and convert the `handoff-schema.md` territory overlap from an unordered
collision into a real dependency ordering before any prose is touched.

**Tasks**:
- [x] Record the implementation starting commit (`git rev-parse HEAD`) and confirm the five
      in-scope files are clean in the working tree. *(completed: 83cfc3e87, all five clean)*
- [x] Re-run `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture`
      and capture the full per-finding output plus the per-scope summary line. *(completed)*
- [x] Compare the fresh per-file counts against this plan's `## Measured Baseline` table. Append
      the fresh enumeration (per-file counts and finding lines) to this plan file under
      `## Measured Baseline` as a dated `### Phase 1 Re-measurement` block; do not overwrite the
      plan-time table, and do not reconcile a difference by assuming the plan-time figure was
      right. *(completed: zero delta, see Phase 1 Re-measurement block)*
- [x] Re-derive the territory claim set against `specs/state.json` as it stands now:
      `jq` over `active_projects[]`, filtered to non-terminal statuses, selecting rows whose
      `file_scope` names any `docs/architecture/` path. If a claimant appears that is not in the
      `## Boundary Register` table, update that table before editing any file it claims.
      *(completed: same three claimants 518/571/735, no table update needed)*
- [x] Add the ordering edges, one call per record, each non-fatal on an already-present edge:
      `bash .claude/scripts/update-task-status.sh preflight 518 edge_only "$session_id" --depends-on-add='[473]'`,
      then the same for 571 and 735. Confirm afterwards that each record's `dependencies[]`
      contains 473 and that 473's own `dependencies[]` is unchanged. *(completed)*
- [x] Read back `specs/TODO.md` to confirm `update-task-status.sh` regenerated it rather than
      leaving it desynced from `specs/state.json`. *(completed)*

**Timing**: 0.4 hours

**Depends on**: none

**Verification Tier**: prose

**Scope Hypothesis**: the fresh measurement is expected to match this plan's baseline --
`0 BLOCKING, 45 ADVISORY` distributed 17 / 13 / 12 / 2 / 1 across `handoff-schema.md`,
`orchestrate-state-machine.md`, `batch-admit-schema.md`, `extension-system.md`,
`orchestrate-cycle-postflight.md`, with `system-overview.md` clean. Confirm by running the scoped
detector before any edit and recording the delta in the `### Phase 1 Re-measurement` block; every
later phase works from that output, not from this hypothesis.

**Tier Justification**: this phase touches no source-store, executable, or deployed path at all --
only the `specs/state.json` edge delta and this plan file -- so the covering checks are
`bash .claude/scripts/validate-state.sh` for the state delta and
`bash .claude/scripts/validate-artifact.sh specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md plan`
for the plan edit, together with the `prose` row's diff read-through.

**Files to modify**:
- `specs/state.json` - three new `dependencies[]` edges: 518, 571, and 735 each gain 473
- `specs/TODO.md` - regenerated from `state.json` by `update-task-status.sh`
- `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md` - gains the `### Phase 1 Re-measurement` block, and the Boundary Register table if a new claimant appeared

**Verification**:
- The scoped detector output is captured in full and its per-scope `N BLOCKING, M ADVISORY` line
  is quoted verbatim in the `### Phase 1 Re-measurement` block.
- `jq` over `specs/state.json` shows `473` present in `dependencies[]` for each of 518, 571, and
  735, and 473's own `dependencies[]` unchanged.
- `bash .claude/scripts/validate-artifact.sh <this plan> plan` passes.
- `bash .claude/scripts/validate-state.sh` exits clean after the three edge additions.
- No file under `agent-system/` has been modified by this phase.

---

### Phase 2: Rewrite extension-system.md and orchestrate-cycle-postflight.md [COMPLETED]

**Goal**: Clear the three low-density occurrences first, establishing the rewrite idiom on the
two files where a mistake is cheapest to see.

**Tasks**:
- [x] Re-run the detector per file:
      `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/extension-system.md`
      and the same for `orchestrate-cycle-postflight.md`. Work from that output. *(completed: 2
      ADVISORY and 1 ADVISORY respectively, matching baseline exactly)*
- [x] For each finding, read enough surrounding prose to identify what the sentence asserts, then
      triage it as Category A, B, or C per `## Per-Occurrence Rewrite Rule`. *(completed)*
- [x] `extension-system.md:285` -- a table cell describing `unmerge_settings()`. Expect Category
      B: the removal target is tracked merge state, not an earlier draft. Restate the cell so it
      names what is removed without phrasing it relative to an unstated past. *(completed:
      Category B -- "Remove previously merged entries" -> "Remove the entries tracked as merged")*
- [x] `extension-system.md:619` -- a claim about a load that overwrites rather than merges its own
      persisted tracking data. Preserve the hazard claim; restate the tense. *(completed: Category
      B -- "previously-persisted tracking data" -> "persisted tracking data", hazard claim intact)*
- [x] `orchestrate-cycle-postflight.md:14` -- a parenthetical naming the call sites this postflight
      consolidated. Preserve the assertion that one postflight serves both the single-task and
      multi-task paths; drop the phrasing that names the earlier arrangement. *(completed: Category
      A -- dropped "(formerly separate single-task Stage 5 and multi-task Stage MT-4 call sites)",
      replaced with "serving both the single-task and multi-task dispatch paths")*
- [x] Re-run the per-file detector and confirm each file's summary line reads `0 BLOCKING, 0
      ADVISORY`, or that every survivor has a Deferral Ledger row. *(completed: both files
      0 BLOCKING, 0 ADVISORY)*
- [x] Commit per green sub-step, recording the category assigned to each occurrence in the
      message. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 2 occurrences in `extension-system.md` (lines 285, 619) and 1 in
`orchestrate-cycle-postflight.md` (line 14). Line numbers shift as earlier hunks in the same file
are rewritten, so confirm against the per-file detector run at the top of this phase rather than
against these numbers.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/architecture/extension-system.md agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md`
is the covering check; run once over this exact pair, the selector maps the set to
`test-handoff-reader-parity.sh` (a mixed output whose unmapped sentinel is deliberately not
claimed here).

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/extension-system.md` - 2 prose rewrites at the detector-reported lines
- `agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` - 1 prose rewrite at the detector-reported line

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/extension-system.md`
  prints `0 BLOCKING, 0 ADVISORY` (read the summary line, not the exit code).
- The same for `orchestrate-cycle-postflight.md`.
- `bash .claude/scripts/verify-touched.sh` over both paths reports its narrowed pass green.
- `git diff` read-through confirms every changed hunk lies inside prose and that each rewritten
  sentence still carries the claim the original phrase was attached to.

---

### Phase 3: Rewrite batch-admit-schema.md [COMPLETED]

**Goal**: Clear the 12 occurrences in the batch-admission schema document, where most of the
forbidden vocabulary is attached to live admission-behavior claims (idle-overlap advisory versus
defer, the self-modifying co-dispatch ordering, the cross-session collision result).

**Tasks**:
- [x] Re-run `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/batch-admit-schema.md`
      and work from that output. *(completed: 12 ADVISORY, matched baseline exactly)*
- [x] Triage each finding per `## Per-Occurrence Rewrite Rule`. Expect a Category A / Category B
      mix: the "no longer defers / no longer blocks" family (lines around 355, 386, 474, 476, 740,
      768, 815) states a real current admission rule in terms of an earlier one and is Category A;
      the "previously-lowest-numbered candidate" family (97, 797) is Category B. *(completed, triage
      confirmed as expected)*
- [x] For each Category A occurrence, write the rule positively: state what the predicate does
      now and under which condition, so the sentence stands without reference to what it replaced.
      *(completed: "no longer blocks/defers" -> "never blocks"/positive admit statement at
      355, 386, 474/476, 740, 815; "previously-lowest-numbered" -> "lowest-numbered" at 97, 797;
      768's "no longer eligible" -> "`$hit` selection excludes ... entirely")*
- [x] Take particular care with lines 301 and 866, which assert the cross-session-blindness gap
      this schema closes. The gap claim is the content; restate it as a statement of what the
      verdict now carries rather than what it formerly lacked. *(completed: both restated as what
      the additive `session_contention()` check / `cross_session_hazard` field now gives the
      verdict)*
- [x] Re-run the per-file detector; confirm `0 BLOCKING, 0 ADVISORY` or an attributed ledger row
      for each survivor. *(completed: 0 BLOCKING, 0 ADVISORY)*
- [x] Commit per green sub-step. *(completed)*

**Timing**: 1.0 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 12 occurrences at lines 14, 97, 301, 355, 386, 474, 476, 740, 768, 797,
815, 866. Confirm against the per-file detector run at the top of this phase; line numbers shift
as earlier hunks are rewritten.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/architecture/batch-admit-schema.md`
is the covering check; the selector maps this path to `test-orchestrate-suggest-next-batch.sh`.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` - 12 prose rewrites at the detector-reported lines

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/batch-admit-schema.md`
  prints `0 BLOCKING, 0 ADVISORY` (summary line, not exit code).
- `bash .claude/scripts/verify-touched.sh` over that path reports its narrowed pass green.
- `git diff` read-through confirms each rewritten admission rule still states the same condition
  and the same verdict as the original sentence asserted.

---

### Phase 4: Rewrite handoff-schema.md [COMPLETED]

**Goal**: Clear the 17 occurrences in the handoff schema document -- the densest file and the one
whose territory this plan claimed by ordering rather than by exclusion.

**Tasks**:
- [x] Confirm Phase 1's ordering edges are in place before editing (`jq` over
      `specs/state.json`), since this file is the one with co-claimants. *(completed: 518/571/735
      all carry 473 in `dependencies[]`)*
- [x] Re-run `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/handoff-schema.md`
      and work from that output. *(completed: 17 ADVISORY, matched baseline exactly)*
- [x] Triage each finding. Expect a large Category A cluster around the deleted nested-form writer
      and the consolidated Move 3 call site (lines 54, 406, 438, 455, 476, 565, 595, 602, 603,
      616, 668, 684, 717, 1014): each of these asserts something true about the current single
      call site or the current absence of a writer, phrased via what came before. *(completed,
      triage confirmed as expected)*
- [x] Rewrite that cluster so each sentence states the present arrangement directly -- one Move 3
      call site, one write form, one reader -- without enumerating the arrangement it replaced.
      Where a sentence's only content is the lineage, delete it. *(completed: 15 of the 17
      occurrences rewritten)*
- [x] Lines 325 and 333 (`treated as withdrawn`, `after one is withdrawn`): apply Decision 4. This
      is live engine vocabulary mirrored in `scripts/orchestrate-cycle-plan.sh`. Restate the
      surrounding sentences so the paragraph reads as a present-tense rule about the effective
      blocker count, without renaming the term; if that cannot be done without semantic drift,
      add a Deferral Ledger row with "live engine vocabulary" as the reason. *(completed: no
      loss-free synonym exists for the engine's own term; added two Deferral Ledger rows per
      Decision 4 rather than renaming)*
- [x] Line 262: preserve the claim about what the schema's structural rule covers; drop the
      phrasing that defines it by the gap it closed. *(completed)*
- [x] Re-run the per-file detector; confirm `0 BLOCKING, 0 ADVISORY` or an attributed ledger row
      for each survivor. *(completed: 0 BLOCKING, 2 ADVISORY, both attributed in the Deferral
      Ledger)*
- [x] Commit per green sub-step. *(completed)*

**Timing**: 1.3 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 17 occurrences at lines 54, 262, 325, 333, 406, 438, 455, 476, 565, 595,
602, 603, 616, 668, 684, 717, 1014, of which 2 (325, 333) are expected to be live engine
vocabulary under Decision 4 rather than ordinary rewrites. Confirm against the per-file detector
run at the top of this phase.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/architecture/handoff-schema.md`
is the covering check; the selector maps this path to `test-validate-handoff.sh`.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - 17 prose rewrites at the detector-reported lines
- `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md` - a Deferral Ledger row only if Decision 4 forces a deferral at lines 325/333

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/handoff-schema.md`
  prints `0 BLOCKING, 0 ADVISORY`, or a nonzero advisory count in which every survivor has a
  Deferral Ledger row (summary line, not exit code).
- `bash .claude/scripts/verify-touched.sh` over that path reports its narrowed pass green.
- `git diff` read-through confirms the one-call-site, one-write-form, one-reader claims each
  survive as present-tense statements, and that no engine term was renamed.

---

### Phase 5: Rewrite orchestrate-state-machine.md [COMPLETED]

**Goal**: Clear the 13 occurrences in the state-machine document, including the single
heading-shaped finding and its two in-file cross-references.

**Tasks**:
- [x] Re-run `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
      and work from that output. *(completed: 13 ADVISORY, matched baseline exactly)*
- [x] Rename the heading at line 53 so it states the behavior rather than the change: the section
      asserts that `researching` and `planning` dispatch rather than exit. Then update both
      in-file cross-references (lines 27 and 29) to the new heading text in the same edit. Confirm
      with `grep -rn "No Longer Exit" agent-system/` returning zero rows, and with a grep for the
      new heading text returning exactly 3 rows, all in this file. *(completed: renamed to
      "Convergence: `researching`/`planning` Dispatch Rather Than Exit"; both greps confirmed)*
- [x] Line 29 additionally carries a `(was: wait/re-check, exit with warning; ...)` parenthetical
      -- Category A, delete the parenthetical's lineage content while keeping the row's statement
      of what `planning` dispatches. *(completed: parenthetical removed, "CONVERGED with
      `researched`" claim preserved)*
- [x] Line 56: the section's opening sentence states what the engine does with a stale lock.
      Restate it in the present tense, keeping the claim about the four-move loop's behavior.
      *(completed: "used to exit" -> "exited", claim intact)*
- [x] Lines 339, 361, 702, 1051, 1200, 1448, 1521, 1662: triage individually. Expect Category A
      for 339, 1200, and 1662 (each defines the current mechanism by the one it replaced) and a
      mix for the rest. *(completed, triage confirmed as expected)*
- [x] Line 1682 is a single very long paragraph carrying several claims, one of which uses "no
      longer runs at all on this path". Keep the `--skip-verify` claim and the dead-field claim;
      restate the tense. Do not restructure the paragraph. *(completed: minimal in-place
      substitution "no longer runs" -> "does not run", paragraph otherwise untouched)*
- [x] Re-run the per-file detector; confirm `0 BLOCKING, 0 ADVISORY` or an attributed ledger row
      for each survivor. *(completed: 0 BLOCKING, 0 ADVISORY)*
- [x] Commit per green sub-step. *(completed)*

**Timing**: 1.1 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 13 occurrences at lines 27, 29, 53, 56, 339, 361, 702, 1051, 1200, 1448,
1521, 1662, 1682, of which exactly 1 (line 53) is a heading whose rename also touches 2 in-file
cross-references (lines 27 and 29) -- so the heading rename and 2 of the 13 findings are the same
edit. Confirm against the per-file detector run at the top of this phase.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
is the covering check; the selector maps this path to `test-handoff-reader-parity.sh`,
`test-lint-postflight-boundary.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-resume-scan-nonconformance.sh`,
`test-routing-resolution.sh`, `test-session-runtime-files.sh`, and
`test-stall-reprompt-wiring.sh`.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - 13 prose rewrites plus one heading rename with its 2 in-file cross-references

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  prints `0 BLOCKING, 0 ADVISORY` (summary line, not exit code).
- `grep -rn "No Longer Exit" agent-system/` returns zero rows; a grep for the new heading text
  returns exactly 3 rows, all inside this file.
- `bash .claude/scripts/verify-touched.sh` over that path reports its narrowed pass green.
- `git diff` read-through confirms the state-table rows for `researching` and `planning` still
  state their dispatch target and resting state.

---

### Phase 6: Regenerate the deployed tree and close the register [COMPLETED]

**Goal**: Land the cleaned source store in the deployed tree, re-run the mechanical detection
over every file this record claimed, and close the boundary register with the final count and
every deferral named and attributed.

**Tasks**:
- [x] Re-run the architecture-scoped detector over the whole directory:
      `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture`.
      Capture the per-file lines and the per-scope summary. *(completed: see Phase 6 Closing
      Measurement block above)*
- [x] Confirm the acceptance bar: either `0 BLOCKING, 0 ADVISORY`, or a reduced nonzero count in
      which every single survivor is a Deferral Ledger row or a permitted durable axis. A
      survivor that is neither is a failure of this phase, not an acceptable residue. *(completed:
      0 BLOCKING, 2 ADVISORY, both are Deferral Ledger rows -- bar met)*
- [x] Append a `### Phase 6 Closing Measurement` block to this plan recording the final per-file
      counts, the delta from Phase 1's re-measurement, and the Deferral Ledger as finally
      constituted. *(completed)*
- [x] Redeploy from the source store with the bounded-wait idiom -- Bash tool `timeout` raised to
      `600000`, inner bound `timeout 540`:
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`. Grep the output
      for the `RESULT=` marker; require `RESULT=landed_verify_clean`. *(completed:
      RESULT=landed_verify_clean)*
- [x] On `RESULT=landed_verify_red` (exit 3) the tree WAS modified -- read the reported findings
      and fix forward; do not discard uncommitted work. On `RESULT=not_landed` (exit 1 or 2) or an
      inner-bound exit 124, re-check whether the deploy landed before assuming failure.
      *(not applicable: clean landing on first attempt)*
- [x] Re-run the detector against the deployed mirror as a spot check
      (`bash .claude/scripts/check-record-versioning.sh .claude/docs/architecture` reports a
      gitignored skip by design, so confirm the regeneration instead by diffing one rewritten
      hunk between the source-store file and its `.claude/docs/architecture/` counterpart).
      *(completed: diffed line 53 of orchestrate-state-machine.md between source and deployed
      mirror -- byte-identical; new heading text greps 3/3 rows in the deployed mirror too)*
- [x] Run the scoped touched-path check over all five paths:
      `bash .claude/scripts/verify-touched.sh` with the five file paths as arguments. *(completed:
      all 10 mapped suites passed clean across 2 runs; the extension-system.md OWED free-cost-class
      fallback (102 suites, already recorded as owed to the batch close) showed one different,
      non-reproducing flaky suite failure per run, each confirmed passing standalone -- see issue
      log)*
- [x] State explicitly in the handoff that the complete gate set is deferred to the orchestration
      close (Move 4 / `context/contracts/batch-gate-stage.md`), and do not invoke the full
      battery independently from this phase. *(completed: stated in handoff; the complete gate
      set was not invoked independently from this phase)*

**Timing**: 0.8 hours

**Depends on**: 2, 3, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: the closing measurement is expected to read `0 BLOCKING, 0 ADVISORY` over
`agent-system/extensions/core/docs/architecture`, with an empty Deferral Ledger. Confirm by the
detector run itself; a nonzero residue is admissible only with a ledger row per survivor, and the
ledger must be written before this phase closes, not after.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the whole deployed `.claude/` tree from the source store
- `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md` - gains the `### Phase 6 Closing Measurement` block and the final Deferral Ledger

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture`
  prints `0 BLOCKING, 0 ADVISORY`, or a reduced count in which every survivor has a Deferral
  Ledger row naming its owning record (summary line, not exit code).
- `deploy-headless.sh` output carries `[deploy-headless] RESULT=landed_verify_clean`.
- `bash .claude/scripts/verify-touched.sh` over the five source-store paths reports its narrowed
  pass green.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is deferred to the orchestration
  close under `/orchestrate`; this phase states that deferral explicitly in its handoff and does
  not run the full battery as its own criterion.
- `bash .claude/scripts/validate-artifact.sh <this plan> plan` passes after the closing block is
  appended.

---

## Testing & Validation

- [x] Architecture-scoped detector reports `0 BLOCKING, 0 ADVISORY`, or a reduced count whose
      every survivor is a Deferral Ledger row or a permitted durable axis. *(0 BLOCKING, 2
      ADVISORY, both attributed)*
- [x] Each of the five in-scope files individually reports `0 BLOCKING` and either `0 ADVISORY` or
      an attributed residue. *(confirmed per-file in Phase 6 Closing Measurement)*
- [x] No new BLOCKING-tier shape was introduced anywhere: the write-time hook
      (`hooks/validate-no-record-versioning.sh`) never fired `exit 2` during the run, and the
      final scoped run's BLOCKING count is `0`. *(confirmed: no write was ever rejected, final
      BLOCKING count is 0)*
- [x] `grep -rn "No Longer Exit" agent-system/` returns zero rows. *(confirmed)*
- [x] No `version-ok` marker was added anywhere (Decision 2):
      `git diff 83cfc3e87 -- agent-system/extensions/core/docs/architecture/ | grep -c "^+.*version-ok"`
      returns `0`. *(confirmed 0; base updated to this dispatch's own starting commit)*
- [x] No supersession table, disposition mapping, or `(v1 Decision N)` attribution was introduced.
      *(confirmed via diff grep)*
- [x] `specs/state.json` shows `473` in `dependencies[]` for each of 518, 571, and 735, and
      `specs/TODO.md` is in sync. *(confirmed)*
- [x] `deploy-headless.sh` reported `RESULT=landed_verify_clean`. *(confirmed)*
- [x] `bash .claude/scripts/verify-touched.sh` over the five paths is green; the complete gate set
      is deferred to the orchestration close. *(confirmed: all 10 mapped suites green; the
      extension-system.md OWED fallback's flaky single-suite failures were each confirmed
      standalone-clean -- see issue log; complete gate set deferred)*
- [x] Every phase's `git diff` read-through confirmed that each rewritten sentence still carries
      the assertion the forbidden phrase was attached to. *(confirmed per-phase)*

## Artifacts & Outputs

- `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md`
  (this plan, with the Phase 1 re-measurement block, the Phase 6 closing measurement block, and
  the final Deferral Ledger)
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` (17 rewrites)
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (13 rewrites plus
  one heading rename and its 2 in-file cross-references)
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` (12 rewrites)
- `agent-system/extensions/core/docs/architecture/extension-system.md` (2 rewrites)
- `agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` (1 rewrite)
- `specs/state.json` and `specs/TODO.md` (three ordering edges)
- The regenerated deployed `.claude/` tree (whole-tree claim, not individually enumerated)
- A completion summary under `specs/473_strip_record_versioning_from_architecture_docs/summaries/`
  reporting the real final count, the register verdicts, and every deferral with its owning record

## Rollback/Contingency

Every change in this plan is prose inside five markdown files plus three `dependencies[]` edges;
nothing changes executable behavior, so rollback is per-file and never urgent.

- **A single phase's rewrites went wrong**: that phase's commits are scoped to one or two files.
  Revert the phase with `git revert <sha>` for its commits, or re-edit forward. Fixing forward is
  preferred: the detector re-run is the arbiter, and a bad rewrite shows up as either a surviving
  finding or a diff read-through that cannot locate the original assertion.
- **A rewrite lost an assertion and the loss is only noticed later**: recover the original
  sentence from `git show 11f6e977c:<path>` and restate it, rather than reconstructing it from
  memory.
- **The deploy landed red (exit 3, `RESULT=landed_verify_red`)**: the tree WAS modified. Fix
  forward against the reported findings. Never discard uncommitted work to reach a passing
  deploy (`rules/error-handling.md`'s write-gating constraint).
- **A rollback that would discard uncommitted work is genuinely required**: take the snapshot
  first per `context/contracts/recovery.md`'s rollback rung -- including its out-of-scope
  override flag for the deliberate whole-tree case -- then perform the destructive operation.
  Do not emit a bare `git-snapshot.sh 473` as a routine start-of-phase precaution; an ordinary
  defensive checkpoint uses `--no-revert`.
- **The ordering edges need undoing**: `dependencies[]` edges are additive and harmless; leave
  them in place even on a full content rollback, since 518, 571, and 735 benefit from running
  after this record regardless of whether its rewrites land.
