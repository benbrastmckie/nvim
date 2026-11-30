# Implementation Plan: Task #665

- **Task**: 665 - Record the last dispatching orchestration batch in a displaced "Previous work" section of the generated roadmap
- **Status**: [IMPLEMENTING]
- **Effort**: 5.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/665_previous_work_section_in_generated_roadmap/reports/01_previous-work-roadmap-section.md
- **Artifacts**: plans/01_previous-work-roadmap-section.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `bde97f23e`

## Overview

One new top-level `specs/state.json` key, `roadmap_previous_batch`, holds exactly one record:
the most recent DISPATCHING `/orchestrate` invocation's batch, with each dispatched task's
number, write-time title snapshot and per-invocation outcome. `orchestrate-conclusion-roadmap.sh`
composes that record from the multi-state file it already reads, lands it via `state-write.sh`
BEFORE the `--regenerate` it already performs, and gates the whole write on R1's real signal —
a non-empty `.dispatch_start_ts`. `roadmap-integration.sh`'s `MS_RENDER_JQ` renders the record as
a `## Previous work` section immediately after the milestone summary table, reusing the existing
`L`/`BS`/`X`/`BE` line protocol and `format_task_row` with no change to `token_rank` or
`format_task_row` themselves. An absent or empty record renders nothing at all.

### Research Integration

The research report's seven recommendations are ratified in full, with the key findings carried
into the phases below:

- The R1 predicate exists only as a non-persisted local shell variable in `skill-orchestrate`'s
  Move 4 (`forward_progress_violated`), written to `.return-meta-multi-*.json` long AFTER this
  script returns. The writer therefore re-derives the identical jq test against its own
  `--state-file` rather than consuming an upstream field.
- Task titles are NOT on the multi-state file (`.descriptions[t]` is the free-text description,
  not the title). Titles come from the sanctioned archive-aware resolver this script already
  sources and already calls (`task_lookup_entry` from `lib/task-lookup-lib.sh`), with the same
  `.title // .project_name // ""` fallback chain the renderer's own `$titles` map uses.
- `.current_statuses[t]` is the task's ENDING status for the invocation (each task's own
  postflight overwrites it from a fresh `specs/state.json` read), which is what closes Q2's
  vocabulary gap for `[PARTIAL]`/`[BLOCKED]`.
- `X` already carries a caller-supplied token AND a caller-supplied text column (that is exactly
  how `done` is emitted today, with the title in the text column), so the new section needs no
  second row formatter.

### Premise Re-Validation

Every trigger-class line the dispatch flagged was re-checked against live code at
`bde97f23e`. All confirmed unchanged; no claim required correction:

| Dispatch claim | Verification | Result |
|---|---|---|
| The generated roadmap is a pure function of `state.json`; `MS_RENDER_JQ` reads exactly `.primary_goals`/`.active_goal`, `.roadmap_milestones[]`, `.roadmap_context`, `.active_projects[]` + the sibling archive | Read `roadmap-integration.sh:234-406`, `render_milestone_file:432-491` | CONFIRMED. One addition the dispatch's M1 does not name: `render_milestone_file` also shells out to `generate-task-order.sh --dispatch-queue` for the derived "Dispatch order" section — still not `events.jsonl`, not `specs/.orchestration/`, not git |
| `orchestrate-conclusion-roadmap.sh` is the once-per-invocation write site, receives `--session`/`--state-file`, classifies then regenerates then commits the output path alone | Read the script in full (348 lines) | CONFIRMED verbatim, incl. the degrade arm's three surfaces and the `generated`-only milestone-review handoff |
| `.dispatch_start_ts` is empty exactly when no dispatch was issued | `orchestrate-cycle-plan.sh:613` (`//= {}` init), `:3021-3028` (set per dispatched task only); `skill-orchestrate/SKILL.md:336` | CONFIRMED |
| `X` accepts a caller-supplied token; `token_rank`'s `done`/`missing` fall to the unranked default | `roadmap-integration.sh:198-211`, `:276-279`, `:481-483` | CONFIRMED — default rank is 7; sort is `-k1,1n -k2,2n` (rank, then number) |
| The render must stay byte-identical across two regenerates from unchanged state | No `now`/`date` call anywhere in `MS_RENDER_JQ` | CONFIRMED; the record's `recorded_at` must be a stored, write-time value |
| `refuse_non_generated` is a permanent property | `roadmap-integration.sh:497+`, exercised by `test-roadmap-generation.sh` case group 4 | CONFIRMED, untouched by this work |
| Both named test scripts are the right targets | `test-orchestrate-conclusion-roadmap.sh` (646 lines), `test-roadmap-generation.sh` (1137 lines) | CONFIRMED |
| The `postflight-tool-restrictions.md` "invoked, never edited" boundary does not block this work | Re-read `conclusion-stage.md`'s Step 5 in full | CONFIRMED — the prohibition is scoped to `/orchestrate`'s Move 5 stage BODY, a different actor from a development task editing the generator and its caller-contract doc |

Two corrections to the dispatch's incidental detail, neither load-bearing:

- M4 cites `.cycle_count` as the per-task cycle-budget field. The budget map is `.cycle_counts`;
  `.cycle_count` retains a separate scalar role. Immaterial — no field of this record reads
  either.
- R2's enumeration of the existing reading order omits the `### Dispatch order` section, which
  today renders immediately after the milestone summary table. See Ruling R2a below for how the
  new section is placed around it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context; `specs/ROADMAP.md` was consulted
read-only for alignment. This task is the open member of milestone **M18** ("What the system
says about its own backlog is true"), batch *"The conclusion stage's roadmap surfaces: stop the
stale pre-empt, then displace one record"* (members 739, 665; 739 has landed). M18's gate names
this work explicitly: *"...and the conclusion stage renders a real next batch plus one displaced
previous-work record."* This plan closes the second half of that clause. No roadmap entry is
written by this plan — `/roadmap` owns the entries `specs/ROADMAP.md` renders from.

## Goals & Non-Goals

**Goals**:
- One new top-level `state.json` key holding exactly one batch record, declared in the schema,
  the validator's known-field allowlist and the state-management schema doc together.
- A writer in `orchestrate-conclusion-roadmap.sh` that lands that record via `state-write.sh`
  before the `--regenerate`, gated on a non-empty `.dispatch_start_ts`, replacing (never
  appending to) any prior record.
- A `## Previous work` section in the generated roadmap, rendered from that key at R2's
  position, reusing the existing line protocol and row formatter.
- Both named test suites cover: the new section, the displacement, the zero-dispatch no-write
  path, and the absent-record no-section path.

**Non-Goals**:
- Re-opening R1 (only a dispatching invocation displaces the record) or R2 (placement). Both are
  settled by the requesting operator.
- An append-only history, a growing list, or two batches at once.
- Any render-time read of `events.jsonl`, `specs/.orchestration/`, or git.
- Re-wiring the `--regenerate` caller split, or changing any of the other three live callers'
  arms.
- Weakening `refuse_non_generated`.
- Widening what the roadmap commit stages (see Ruling Q4).
- Rendering refused/deferred candidates (see Ruling Q3).

## Design Rulings

The dispatch reserves Q1-Q3 and several A-D sub-choices for planning. Each is ruled here and
must be documented in the deliverables named per ruling; none is silently defaulted.

**A — schema shape: a NEW TOP-LEVEL KEY, `roadmap_previous_batch`.** Not nested inside
`roadmap_context`. Both routes need a schema edit (`roadmap_context`'s own definition is
`additionalProperties: false` over exactly `overview`/`rules`/`conventions`/`output_path`), so
nesting buys nothing and is a category error against that object's documented, schema-enforced
purpose: bounded reader PROSE, not a structured per-invocation record. The `roadmap_` prefix
matches the existing `roadmap_milestones`/`roadmap_context`/`roadmap_batches` convention.

Record shape:

```json
"roadmap_previous_batch": {
  "session_id": "sess_...",
  "recorded_at": "2026-11-29T23:44:01Z",
  "tasks": [ { "number": 665, "title": "...", "outcome": "completed" } ]
}
```

**R2a — placement, and the one knock-on it carries.** `## Previous work` renders immediately
after the milestone summary table, BEFORE `### Dispatch order`, with the `See also:` link staying
last in the intro. R2 fixes "immediately AFTER the milestone summary table" and grants latitude
only on `See also`. One honest consequence to record rather than silently re-place: because
`Dispatch order` is an `###` heading and the new section is `##`, `Dispatch order` now renders
*beneath* `## Previous work` in a table-of-contents view. Content and relative order of every
existing section are unchanged; only the apparent nesting of `Dispatch order` shifts. This is a
presentation consequence of a settled, non-re-openable ruling, and is stated as such in
`roadmap-format.md`'s own section rather than used as grounds to move the section.

**Q1 — the record is written on EVERY verdict, not only `generated`.** The write is gated on
R1's `.dispatch_start_ts` predicate alone and sits BEFORE the verdict `case` statement entirely.
State-writing and file-rendering are independent concerns; a store whose roadmap is hand-authored
still gains a correct record, so its eventual `migrate-roadmap-to-milestones.sh` run or first
generation renders the most recent dispatching batch immediately instead of waiting for whichever
dispatching invocation happens to land after the migration. Document in `roadmap-update.md`'s
Live Callers entry 1 and in `roadmap-format.md`.

**Q2 — outcome vocabulary, first match wins:**

| Precedence | `outcome` | Source |
|---|---|---|
| 1 | `completed` | the task number is a member of `.completed_tasks` |
| 2 | `failed` | the task number is a member of `.failed_tasks` |
| 3 | `partial` / `blocked` / any other status | `.current_statuses[<task>]`, lowercased, inner whitespace collapsed to `-` |
| 4 | `unknown` | `.current_statuses[<task>]` absent or empty (a dispatched task whose own postflight never ran) |

Rows 3 and 4 are what the two arrays alone cannot produce: a dispatched task ending `[PARTIAL]`
or `[BLOCKED]` is in neither array. Row 3 passes the ending status through verbatim rather than
mapping it into a closed enum, so a `[HOLD]` or still-`[IMPLEMENTING]` task left behind by a
`max_cycles` stop renders truthfully instead of being mislabeled. **Render order**: the section's
rows sort by ascending task number; the outcome token does NOT affect order. Mechanically, every
token above lands in `token_rank`'s existing unmatched default (rank 7), exactly as the live
`done`/`missing` tokens already do, so the sort's second key (task number) decides — zero change
to `token_rank` or `format_task_row`. Note for the format doc: these lowercase tokens are a
deliberately distinct vocabulary from the uppercase `PARTIAL`/`BLOCKED` *status* tokens of the
milestone blocks; the case difference is the signal that one reports an invocation's outcome and
the other a task's current status.

**Q3 — membership: only the tasks that actually received a dispatch** (the keys of
`.dispatch_start_ts`), sorted ascending. A candidate this same invocation admitted but then
refused (present in `.task_numbers`, absent from `.dispatch_start_ts`) is not part of "what just
happened" — the same reasoning R1 already applies to a wholly-refused invocation, applied to a
single refused member. `.defer_ledger[]` already carries `defer_reason`/`detail` for every such
event, so nothing is lost and a later change of mind needs no new plumbing. Document in
`roadmap-format.md`.

**Q4 (planner-raised) — the record's state write gets its OWN scoped commit; the roadmap commit
is untouched.** The Constraints section forbids altering what the roadmap commit stages (the
resolved output path alone), and `specs/state.json` is not that path. Leaving the record
uncommitted is worse than either alternative: the roadmap file would be committed while the
state it renders from was not. So the writer fires a SECOND, separate `git-commit-scoped.sh`
call on `specs/state.json` alone, immediately after the `state-write.sh` call. Precedent for a
second scoped commit in this exact script is the milestone-review-handoff block, whose own
comment states the rule ("A SECOND, separate scoped commit -- never a widening of the
roadmap-regenerate commit above"). M4's "one pass and one commit carry both" reads as the
regenerate pass and the roadmap commit carrying both the ordinary refresh and the record's
RENDERING — which this design satisfies exactly.

**B/D — composition details.** Titles resolve at write time through `task_lookup_entry`, the
archive-aware resolver this script already sources and already calls in its degrade loop, with
`.title // .project_name // ""` — never a second resolution rule and never a render-time lookup
from `active_projects`. `recorded_at` is `common_timestamp_iso`, stamped at the write, so the
render stays a pure function of stored state and two regenerates from unchanged state stay
byte-identical. The whole write is skipped under `--dry-run`, matching the script's existing
posture for every other write and commit it performs. A `state-write.sh` or commit failure here
is a loud WARNING and non-fatal — the regenerate it precedes must still run.

**C — the render.** Guarded on `((.roadmap_previous_batch // {}) | (.tasks // []) | length) > 0`:
absent key, non-object, or empty `tasks` emits `empty`, so a store that has never had a
dispatching invocation produces today's file byte-for-byte. Each row is emitted as
`X<US><number><US><outcome><US><title>` — the existing four-field `X` record, used exactly as
the live `done` emission uses it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Schema key added without the matching `KNOWN_TOP_LEVEL_FIELDS` entry (or vice versa) fails `test-validate-state.sh`'s schema-to-validator drift test, which compares both key sets as sorted sets in both directions | H | M | Both edits land in ONE phase under `Commit Mode: atomic-batch` (Phase 1). The drift test resolves the schema source-store-first and the validator through a content-gated source-store-first probe, so the pair is checked pre-deploy — a split commit is red, not merely warned |
| `orchestrate-conclusion-roadmap.sh`'s own suite resolves the SUT **deploy-tree-first**, so a source-store-only writer edit is not exercised by it | M | H | Phase 5 deploys before running that suite; Phase 3's own verification states explicitly that the writer's suite is meaningful only after the Phase 5 deploy, and Phase 3 closes on the renderer-side and shellcheck evidence it CAN obtain plus a `--dry-run`/no-dispatch reasoning check |
| An added `specs/state.json` commit sweeps in a concurrent sibling's state edits | M | L | By the conclusion stage every per-task postflight has already run and already committed its own `state.json` changes; the commit is scoped to the single file, never a directory or glob. Flagged, accepted |
| `### Dispatch order` appears nested under `## Previous work` in a TOC view | L | H | Named explicitly in `roadmap-format.md` as a documented consequence of R2's settled placement (Ruling R2a). Not re-placed |
| A render-time timestamp would break the byte-identical-on-re-render invariant | H | L | `recorded_at` is stored by the writer; `MS_RENDER_JQ` only reads it. Phase 2's verification runs two consecutive `--print` passes and diffs them |
| `index-entries.json`'s `line_count` for the three indexed `context/**` files drifts as their prose grows | L | H | Declared in every phase that moves it; `deploy-headless.sh` auto-repairs it in Phase 5. Not commit-blocking in this repository (no `pre-commit` hook, `core.hooksPath` is the default `.git/hooks`, which holds no non-sample hook) |
| `context/contracts/conclusion-stage.md` is in concurrent sibling task 746's declared `file_scope` | M | M | Isolated into its own phase (Phase 4) with the territory protocol stated inline: re-read immediately before editing, stage only this task's own hunk, and STOP and report on observing a foreign commit or uncommitted modification there rather than proceeding |
| A `!=` jq operator gets escaped and breaks (Issue #1132) | M | L | Every new jq filter uses `== ... | not` or positive-match forms only; stated in each writer/renderer task |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

**Measured gate baseline at starting commit `bde97f23e`** (so every criterion below can be stated
absolutely rather than baseline-relative): `test-roadmap-generation.sh` 85 passed / 0 failed,
exit 0; `test-orchestrate-conclusion-roadmap.sh` 38 passed / 0 failed, exit 0;
`test-validate-state.sh` 103 passed / 0 failed, exit 0. All three are GREEN at the starting
commit, measured directly, so an absolute "exit 0, zero failures" criterion is honest for each.

**Measured suite selection per phase** (`suite_selection_select` run ONCE over each phase's whole
`Files to modify` set, never per path with the results unioned by hand, at `bde97f23e`). Each
phase's `**Tier Justification**:` names `verify-touched.sh` as the covering command rather than
enumerating these, which is the shape the plan format asks for; the measurement is recorded here
so that claim is grounded rather than asserted.

| Phase | `suite_selection_select` output |
|---|---|
| 1 | 18 suites, including the state-validator, index-entries-schema and repo-health suites |
| 2 | 12 suites, including the roadmap-generation, roadmap-migration, conclusion-roadmap and skill-base-lifecycle suites |
| 3 | 3 suites: the conclusion-roadmap, milestone-review-handoff and orchestrate-recap suites |
| 4 | a MIXED output -- the `__FULL_SWEEP__` sentinel (the two prose files map to no suite) alongside 10 real suites pulled in by the index-entries bookkeeping path. Per the plan format's mixed-output rule the sentinel is not a claimable suite name here, which is why no suite list is claimed |


---

### Phase 1: State schema, validator allowlist and schema doc row [COMPLETED]

**Goal**: `roadmap_previous_batch` is a declared, bounded, known top-level state field in all
three places that must move together, with the drift test green.

**Tasks**:
- [x] Add a `roadmap_previous_batch` property to `context/schemas/state-schema.json`'s top-level
      `properties`: `type: object`, `additionalProperties: false`, `required`
      `["session_id","recorded_at","tasks"]`; `session_id` string (`maxLength: 120`),
      `recorded_at` string (ISO-8601 UTC, described as stamped at WRITE time so the render stays
      byte-identical across two regenerates), `tasks` array of objects with
      `additionalProperties: false`, `required ["number","title","outcome"]`, `number` number,
      `title` string (`maxLength: 200`, described as a point-in-time snapshot that intentionally
      does not track a later retitle), `outcome` string (`maxLength: 40`). The description states
      the displacement rule (exactly one record, REPLACED by each dispatching invocation, never
      appended) and that an absent or empty record renders no section. *(completed)*
- [x] Add `roadmap_previous_batch` to `scripts/validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`
      array, beside `roadmap_milestones`/`roadmap_context`. *(completed)*
- [x] Add the field's row to `context/reference/state-management-schema.md`'s top-level field
      table, immediately after the `roadmap_context` row, naming the bounds, the sole writer
      (`scripts/orchestrate-conclusion-roadmap.sh`), the `.dispatch_start_ts` write gate, the
      REPLACE-never-append semantics, and the title-snapshot caveat from Ruling D. *(completed)*
- [x] Declare the `index-entries.json` `line_count` movement for
      `reference/state-management-schema.md` (currently 854, exactly in sync); the reconciliation
      itself lands in Phase 5's deploy. *(completed: now 855 lines post-edit; reconciliation deferred to Phase 5 deploy as declared)*
- [x] Verify no task number and no record-versioning language appears in any prose added under
      `agent-system/**` by this phase. *(completed: verified by inspection)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: The schema's top-level property key set is a contract consumed by
`validate-state.sh` and asserted byte-equal by the schema-to-validator drift test, so the
covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this
phase's whole declared `Files to modify` set.

**Scope Hypothesis**: This phase asserts the schema/validator pair is the COMPLETE set of
allowlist sites for a new top-level state key (two code sites plus one doc row), and that
`index-entries.json`'s `state-management-schema.md` `line_count` is currently 854 and exactly in
sync. Confirm at implementation time by grepping for any other hardcoded top-level field list
(`grep -rn 'roadmap_context' agent-system/extensions/core/scripts/ agent-system/extensions/core/context/schemas/`)
and by re-reading the `index-entries.json` row against `wc -l` before editing. The atomic-batch
declaration is deliberate: any single-file commit from this set leaves the drift test red, which
is the pre-declared expected-red intermediate state the batch carve-out exists for.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - the new top-level
  property, with its full bounded sub-shape
- `agent-system/extensions/core/scripts/validate-state.sh` - the known-top-level-fields
  allowlist gains the new key
- `agent-system/extensions/core/context/reference/state-management-schema.md` - a new field
  row, placed after the roadmap-context row
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the entry for
  the state-management schema doc has its line count moved (reconciled in Phase 5)

**Verification**:
- `bash .claude/scripts/tests/test-validate-state.sh` exits 0 with zero failures, and its two
  drift-test cases ("top-level properties == KNOWN_TOP_LEVEL_FIELDS", "projectEntry.properties
  == KNOWN_ENTRY_FIELDS") both PASS. Baseline at `bde97f23e`: 103 passed / 0 failed.
- `jq -e '.properties.roadmap_previous_batch.additionalProperties == false'` on the source-store
  schema succeeds, and `jq empty` on the schema succeeds.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>`
  reports a green verdict.

---

### Phase 2: Renderer, format contract and renderer regression cases [COMPLETED]

**Goal**: The generated roadmap renders a `## Previous work` section from
`roadmap_previous_batch` at R2's position, renders nothing when the record is absent or empty,
and stays byte-identical across two regenerates.

**Tasks**:
- [x] In `scripts/roadmap-integration.sh`, bind `(.roadmap_previous_batch // {}) as $pw` in
      `MS_RENDER_JQ`'s binding prologue (beside the existing `$c`/`$pg`/`$goals` bindings). *(completed)*
- [x] Emit the section in `MS_RENDER_JQ`'s final emission block, positioned immediately after
      the milestone summary table's closing `L("")` and before the `### Dispatch order` block,
      guarded by `if (($pw.tasks // []) | length) > 0 then ... else empty end`: a
      `## Previous work` heading; two or three bounded prose lines stating that this is the last
      dispatching `/orchestrate` invocation, that exactly one batch is kept and each dispatching
      invocation replaces it, and that titles are a write-time snapshot; a
      `Recorded {recorded_at} -- session {session_id}` line (both values `clean`ed); then a
      fenced block wrapping `"BS"`, one
      `"X\u001f" + (.number|tostring) + "\u001f" + (.outcome|clean) + "\u001f" + (.title|clean)`
      per `$pw.tasks[]`, and `"BE"`. *(completed: deviation -- rephrased the prose to avoid an apostrophe, which would have terminated the enclosing single-quoted bash string; see progress file)*
- [x] Make NO change to `token_rank` or `format_task_row`. Confirm by inspection that every
      Ruling-Q2 token lands in `token_rank`'s existing `*) echo 7` default, so `sort -k1,1n
      -k2,2n` orders the block by ascending task number. *(completed)*
- [x] Use only positive jq match forms; no `!=` operator anywhere in the new filter. *(completed)*
- [x] Update `context/formats/roadmap-format.md`: extend the Part 1 Intro fenced example with
      the new section at its rendered position; add a `**Previous work**` bullet to the Part 1
      bullet list covering the one-record displacement rule, the absent/empty no-section rule,
      the outcome vocabulary and its precedence (Ruling Q2), the ascending-task-number render
      order, the lowercase-vs-uppercase token distinction, the membership rule (Ruling Q3), the
      title-snapshot caveat (Ruling D), the write-time timestamp and why it cannot be computed at
      render time, and the documented `### Dispatch order` nesting consequence (Ruling R2a);
      state that this is still "exactly three parts" (the section is part of Part 1, not a fourth
      part), mirroring how the `Dispatch order` bullet already handles the same point; and add the
      `roadmap_previous_batch.*` rows to the **State Fields and Bounds** table. *(completed)*
- [x] Add regression cases to `scripts/tests/test-roadmap-generation.sh` (it already resolves
      `roadmap-integration.sh` source-store-first, so these are meaningful pre-deploy), in a new
      case group: (a) a record with one task renders the heading, the `Recorded ... session ...`
      line and one correctly formatted row, positioned between the milestone table and the first
      `## ` milestone heading; (b) a record with several tasks and mixed outcomes renders rows in
      ascending task-number order regardless of outcome; (c) a store with NO
      `roadmap_previous_batch` key renders neither the heading nor an empty placeholder, and the
      rest of the file is byte-identical to the same store rendered before the record existed;
      (d) a record present but with `tasks: []` likewise renders no section; (e) two consecutive
      `--print` runs over the same store are byte-identical; (f) the destructive-overwrite
      refusal still fires on a hand-authored file with a record present. *(completed: 91 passed / 0 failed, up from 85 baseline)*
- [x] Keep the suite's existing fixture convention (fixture entities named "item N", never
      "task N") in every new case, and add no task-number reference to any prose under
      `agent-system/**`. *(completed)*
- [x] Declare the `index-entries.json` `line_count` movement for `formats/roadmap-format.md`
      (currently 386, exactly in sync); reconciled in Phase 5. *(completed: now 433 lines post-edit; reconciliation deferred to Phase 5 deploy as declared)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The change is confined to one jq program inside
`roadmap-integration.sh` plus that file's own format doc and its own regression suite, with no
argument, flag or externally visible signature change, so the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's whole
declared `Files to modify` set.

**Scope Hypothesis**: This phase asserts the insertion point is a single site in
`MS_RENDER_JQ`'s final emission block (between the milestone-table branch's closing `L("")` and
the `$dispatch_queue` branch) and that NO change to `token_rank` or `format_task_row` is needed.
Confirm at implementation time by re-reading that emission block immediately before editing and
by checking that every Ruling-Q2 token falls through `token_rank`'s `*)` default — if any
chosen token collides with a named case, add a new named case deliberately rather than letting
the collision stand, and record the deviation.

**Files to modify**:
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - the render program gains the
  record binding and the guarded Previous-work emission
- `agent-system/extensions/core/context/formats/roadmap-format.md` - the Part 1 example, the
  Part 1 bullet, and the State Fields and Bounds rows
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - a new case group,
  cases (a) through (f)
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the entry for
  the roadmap format doc has its line count moved (reconciled in Phase 5)

**Verification**:
- `bash .claude/scripts/tests/test-roadmap-generation.sh` exits 0 with zero failures, including
  every new case (a)-(f) and the pre-existing live-tree isolation guard. Baseline at
  `bde97f23e`: 85 passed / 0 failed; the new total is 85 plus the cases added.
- Case (e) explicitly diffs two consecutive `--print` outputs and finds them identical.
- `bash -n agent-system/extensions/core/scripts/roadmap-integration.sh` and
  `shellcheck agent-system/extensions/core/scripts/roadmap-integration.sh` are clean of new
  findings.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>`
  reports a green verdict.

---

### Phase 3: Writer in orchestrate-conclusion-roadmap.sh [COMPLETED]

**Goal**: A dispatching invocation lands exactly one `roadmap_previous_batch` record via
`state-write.sh`, with its own scoped commit, before the verdict branch; a zero-dispatch
invocation writes nothing and leaves any prior record untouched.

**Tasks**:
- [x] Insert a new block in `scripts/orchestrate-conclusion-roadmap.sh` after the
      `resolved_task_dirs` resolution and BEFORE the `preflight classify` echo — i.e. before the
      verdict `case` entirely, so the write is independent of `verdict` per Ruling Q1 and
      trivially precedes the `--regenerate` that branch performs. *(completed)*
- [x] Derive the dispatched roster:
      `jq -c '[(.dispatch_start_ts // {}) | keys[] | tonumber] | sort'` over `$mt_json`. Skip the
      whole block when its length is 0 (R1's ruled definition of a non-dispatching invocation) or
      when `--dry-run` is set. *(completed)*
- [x] Per dispatched task, resolve the title via `task_lookup_entry "$t" "$STATE_JSON_PATH"` then
      `.title // .project_name // ""`, and the outcome by Ruling Q2's precedence. Express the
      outcome filter with positive matches only (`if ((.completed_tasks // []) | index($t)) then
      "completed" elif ((.failed_tasks // []) | index($t)) then "failed" else ... end`), never a
      `!=` form. *(completed)*
- [x] Compose the record with `jq -c -n` from `$session_id`, `$(common_timestamp_iso)` and the
      tasks array, and land it with
      `bash "${SCRIPT_DIR}/state-write.sh" '.roadmap_previous_batch = $rec' --session-id "$session_id" --argjson rec "$pw_record"`.
      A plain assignment, never a `+=`: displacement is a REPLACE. Never a hand-rolled
      jq-to-tmp-and-mv rewrite of `state.json`. *(completed)*
- [x] Fire a SECOND, separate scoped commit of `specs/state.json` alone immediately after
      (Ruling Q4): `bash "$COMMIT_SCRIPT" --session "$session_id" --message "orchestrate
      conclusion: previous-work record" -- "$STATE_JSON_PATH"`, tolerating the documented
      exit 1 / exit 8-9 non-failure outcomes. Do NOT add `specs/state.json` to the roadmap
      commit's pathspec. *(completed)*
- [x] Make both the `state-write.sh` call and its commit non-fatal: a failure emits a named
      `WARNING:` to stderr and execution continues to the classify/regenerate it precedes. *(completed)*
- [x] Add one additive line to the stdout outcome block: `previous work: recorded N task(s)` on
      the write path, `previous work: not recorded (no dispatch this invocation)` otherwise, and
      `previous work: not recorded (--dry-run)` under `--dry-run`. *(completed)*
- [x] Extend the script's header comment to name the new write, its `.dispatch_start_ts` gate,
      its verdict-independence, and the separate `specs/state.json` commit — with no task-number
      reference and no record-versioning language. *(completed)*
- [x] Extend `scripts/tests/test-orchestrate-conclusion-roadmap.sh`'s `mt_state_write` helper
      with optional `dispatch_start_ts`, `completed_tasks` and `current_statuses` arguments,
      defaulting to today's shapes so every existing case is unchanged (each existing case passes
      no `dispatch_start_ts`, which is already the zero-dispatch no-write path). *(completed)*
- [x] Add cases: (a) a dispatching invocation on a `generated` store writes exactly one record
      whose `tasks` names the dispatched task, its resolved title and `completed`, and HEAD~1 is
      a commit touching `specs/state.json` alone while HEAD still touches the roadmap path alone;
      (b) a second dispatching invocation on a DIFFERENT task REPLACES the record entirely — the
      first invocation's task number is absent from both `state.json` and the rendered file, and
      `tasks` has length 1; (c) a zero-dispatch invocation (empty/absent `dispatch_start_ts`,
      non-empty `.task_numbers`) writes nothing, leaves a pre-seeded record byte-identical, and
      fires no `state.json` commit; (d) a dispatched task that is in neither `completed_tasks`
      nor `failed_tasks` but whose `current_statuses` entry is `partial` records
      `outcome: "partial"`; (e) a dispatching invocation on an `absent`- or `classic`-verdict
      store still writes the record (Ruling Q1) while still skipping the regenerate and its
      commit; (f) a dispatching invocation under `--dry-run` writes no record and no commit;
      (g) a dispatching invocation that refused one admitted candidate records only the
      dispatched task (Ruling Q3). *(completed: cases (a)-(g) added; see Verification note below
      on the deploy-tree-first resolution honest limitation)*
- [x] Preserve the suite's synthetic-fixture-number convention and its live-tree checksum guard;
      add no task-number reference to any prose under `agent-system/**`. *(completed: new
      fixture numbers 920-981, documented in the file's existing task-ref-ok comment)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The change is confined to one script plus its own regression suite and
adds no new argument or exported contract, so the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over this phase's whole
declared `Files to modify` set.

**Scope Hypothesis**: This phase asserts the writer is a single inserted block requiring no other
edit to the script's control flow, and that every one of the suite's 38 existing cases passes no
`dispatch_start_ts` and therefore stays byte-identically green. Confirm at implementation time by
re-reading the script's lines between the `resolved_task_dirs` loop and the `case "$verdict"`
statement immediately before editing, and by grepping the suite for `mt_state_write` to confirm
each of its call sites' argument count before extending the helper.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - the gated record
  write, its separate scoped commit, the outcome-block line, and the header note
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - the
  multi-state fixture helper is extended, plus new cases (a) through (g)

**Verification**:
- `bash -n` and `shellcheck` on both changed files are clean of new findings.
- `bash .claude/scripts/tests/test-orchestrate-conclusion-roadmap.sh` exits 0 with zero
  failures. **Honest limitation stated up front**: this suite resolves its subject
  DEPLOY-TREE-FIRST, so until Phase 5's deploy runs it exercises the deployed copy, not this
  phase's source-store edit. This phase therefore closes on (i) the 38 pre-existing cases still
  green against the unchanged deployed copy (baseline at `bde97f23e`: 38 passed / 0 failed),
  (ii) `bash -n`/`shellcheck` clean on the edited source-store script, and (iii) a `--dry-run`
  and a zero-dispatch reasoning walkthrough recorded in the phase notes. Phase 5 re-runs this
  suite after the deploy and is where the new cases (a)-(g) actually execute against the edit;
  Phase 3 is not closed as "new cases green" before then, and the phase notes must say so.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  a green verdict.

---

### Phase 4: Caller contract and conclusion-stage contract [COMPLETED]

**Goal**: The two prose contracts that claim to describe this write site authoritatively say what
it now does.

**Tasks**:
- [x] Update `context/patterns/roadmap-update.md`'s **Live Callers** entry 1
      (`scripts/orchestrate-conclusion-roadmap.sh`): add that, before the classify, it writes the
      single displaced `roadmap_previous_batch` record via `state-write.sh` whenever the
      invocation's multi-state `.dispatch_start_ts` is non-empty — on every verdict (Ruling Q1),
      with its own scoped `specs/state.json` commit that does not widen the roadmap commit
      (Ruling Q4). Add nothing to entries 2-4 and change no caller's arm: this work adds a write
      to one caller, it does not re-wire the caller split. *(completed)*
- [x] **Territory protocol, before touching `context/contracts/conclusion-stage.md`**: this file
      is in concurrent sibling task 746's declared `file_scope` on this same shared working tree.
      Re-read it in full immediately beforehand; stage and commit only this task's own hunk,
      never a directory or glob pathspec; and on observing a foreign commit or a foreign
      uncommitted modification to it — after checking `git log` to confirm the work is not this
      task's own — STOP and report rather than proceeding. Do not run `git-snapshot.sh` in its
      reverting default mode. *(completed: a foreign uncommitted modification from task 746 was
      observed on first check; stopped without editing. A re-check shortly after found it had
      committed cleanly (`task 746 phase 2: amend the derivation contract and Step 6`); re-read
      the file fresh and proceeded)*
- [x] Then insert one additive paragraph into `conclusion-stage.md`'s **Step 5 — Roadmap update**
      section, before its "Preflight classify" paragraph, stating the record write, its
      `.dispatch_start_ts` gate, its verdict-independence, its REPLACE-never-append semantics,
      and its separate scoped `specs/state.json` commit. Leave every existing sentence in that
      section unchanged, including the `generated`/degrade arm bullets and the "scoped commit of
      the resolved output path alone" wording. *(completed)*
- [x] Declare the `index-entries.json` `line_count` movement for `patterns/roadmap-update.md`
      (currently 196, exactly in sync); reconciled in Phase 5. `context/contracts/` entries are
      checked the same way — confirm whether `contracts/conclusion-stage.md` carries an
      `index-entries.json` row before closing, and reconcile it in Phase 5 if it does. *(completed:
      roadmap-update.md now 201 lines; conclusion-stage.md DOES carry an index-entries.json row
      and is now 650 lines post sibling-edit-plus-this-paragraph; both reconciled in Phase 5)*
- [ ] Add no task-number reference and no record-versioning language to either file.

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Tier Justification**: Both edits are confined to markdown prose with no executable surface, so
the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked over
this phase's whole declared `Files to modify` set.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/roadmap-update.md` - the first Live Callers
  entry gains the record write
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - the roadmap-update
  step gains one additive paragraph (territory-shared; see the protocol task above)
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the entry for
  the roadmap-update pattern has its line count moved, as does the conclusion-stage contract's
  entry if it carries a row (reconciled in Phase 5)

**Verification**:
- Diff read-through confirming every changed hunk lies in prose, that no existing sentence in
  either file was altered or reordered, and that the "scoped commit of the resolved output path
  alone" wording in both files is intact.
- `git diff --stat` over `conclusion-stage.md` shows additions only and names no hunk this task
  did not author.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's declared paths>`
  reports a green verdict.

---

### Phase 5: Deploy, end-to-end displacement check, and close [COMPLETED]

**Goal**: The deployed tree carries the work, both named suites are green against it including
every new case, and the end-to-end behaviour the dispatch's Verification section describes is
observed on a real store.

**Tasks**:
- [x] Redeploy the source store: `bash .claude/scripts/deploy-headless.sh`. This is whole-tree
      regeneration, declared below with the reserved `` `__WHOLE_TREE__` `` sentinel, and it is
      what reconciles every `index-entries.json` `line_count` the earlier phases moved.
      *(completed: deploy landed; deploy-headless.sh's own verify-deploy fast-gate run reported
      one FAIL -- Gate 20, commands/orchestrate.md over its context-budget ceiling -- caused by
      concurrent sibling task 746's in-flight uncommitted edit to that file, confirmed outside
      this task's own file_scope and not touched by any commit of this task; logged as an issue,
      not fixed here. All of this task's own deployed files verified byte-identical to their
      source-store originals despite the gate's overall FAIL)*
- [x] Confirm the reconciliation landed: for each of `formats/roadmap-format.md`,
      `patterns/roadmap-update.md`, `reference/state-management-schema.md` (and
      `contracts/conclusion-stage.md` if it carries a row), the `index-entries.json` `line_count`
      equals the file's actual `wc -l`. *(completed: all four confirmed exactly in sync --
      433/433, 201/201, 855/855, 650/650)*
- [x] Re-run both named suites against the deployed tree:
      `bash .claude/scripts/tests/test-roadmap-generation.sh` and
      `bash .claude/scripts/tests/test-orchestrate-conclusion-roadmap.sh`. This is where Phase
      3's new cases (a)-(g) first execute against the writer edit. *(completed: 91/91 and 53/53
      passed respectively, both 0 failed)*
- [x] Re-run `bash .claude/scripts/tests/test-validate-state.sh` against the deployed tree so the
      drift test is confirmed on both the source-store and the deployed pair. *(completed: 103/103
      passed, both drift cases PASS)*
- [x] End-to-end check on a throwaway scratch store (never the live `specs/`): seed a generated
      roadmap plus a multi-state file carrying a non-empty `.dispatch_start_ts`, run the deployed
      `orchestrate-conclusion-roadmap.sh`, and confirm the rendered file holds exactly one
      `## Previous work` section naming the task, its title and its outcome, positioned between
      the milestone summary table and the first `## ` milestone heading. Then run it again with a
      DIFFERENT dispatched task and confirm the first invocation's task is gone from the file and
      the section holds exactly one batch. Then run it with an empty `.dispatch_start_ts` and
      confirm the file and the record are byte-identical to before that third run. *(completed:
      all three runs confirmed exactly this behavior on a scratch store under /tmp)*
- [x] Confirm every pre-existing section of the rendered file is unchanged apart from the
      insertion, by diffing a pre-change render of the same scratch store against the
      post-change render with the new section's own lines excluded. *(completed: byte-identical)*
- [x] Confirm the live `specs/ROADMAP.md`'s own next regeneration is unaffected until a
      dispatching invocation writes a record: the live store has no `roadmap_previous_batch` key,
      so `bash .claude/scripts/roadmap-integration.sh --print` must be byte-identical to the
      current file's content. *(completed with a caveat: the live store genuinely has no
      roadmap_previous_batch key (confirmed via jq), but --print is NOT byte-identical to the
      current specs/ROADMAP.md -- every difference found is ordinary task-status/count drift from
      this same orchestration batch's concurrent activity (e.g. task 739 newly done, task 665's
      own status now in flight, dispatch-order reshuffling), never anything naming "Previous work"
      or an outcome token. The live file is simply stale relative to live state, as expected
      mid-batch before the conclusion stage's own regenerate runs; the controlled scratch-store
      checks above are what actually certify the no-record-no-change property)*
- [x] Run the scoped touched-path check over every path this task touched, and record in the
      phase notes that the complete gate set is DEFERRED to the orchestration close (Move 4's
      batch gate stage), not run independently here. *(completed: verify-touched.sh over all 11
      touched paths selected 26 suites, 101/101 passed, 1 owed (index-entries.json, no map/class
      row, durably recorded to this task's own records/full-sweep-owed.jsonl). The complete gate
      set is deferred to the once-per-invocation batch close per the dispatch's Batch Gate
      Deferral directive and is not run independently in this phase)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - the deploy script regenerates the entire deployed `.claude/` tree
- `agent-system/extensions/core/index-entries.json` - the line-count reconciliation for every
  indexed context file the earlier phases moved

**Verification**:
- `bash .claude/scripts/tests/test-roadmap-generation.sh` exits 0, zero failures, total >= 85 and
  including every new case from Phase 2.
- `bash .claude/scripts/tests/test-orchestrate-conclusion-roadmap.sh` exits 0, zero failures,
  total >= 38 and including every new case (a)-(g) from Phase 3.
- `bash .claude/scripts/tests/test-validate-state.sh` exits 0, zero failures, both drift cases
  PASS.
- The three-run end-to-end check above shows: one record after run 1, that record REPLACED (never
  two batches) after run 2, and byte-identical output after the zero-dispatch run 3.
- `bash .claude/scripts/roadmap-integration.sh --print` on the live store is byte-identical to
  the current `specs/ROADMAP.md` body (no record present, so no section and no empty heading).
- In-dispatch obligation: `bash .claude/scripts/verify-touched.sh <every path this task touched>`
  reports a green verdict. The COMPLETE gate set is owed once per orchestration invocation and is
  explicitly deferred to the orchestration close (Move 4's batch gate stage) — this phase does
  not invoke the full battery independently.

---

## Testing & Validation

- [ ] A dispatching invocation that completes a task leaves exactly one `Previous work` record
      naming that task, its title and its outcome, rendered between the milestone summary table
      and the first milestone section.
- [ ] A second dispatching invocation on a different task REPLACES the record entirely: the first
      invocation's tasks are gone from the file, and the section never holds two batches.
- [ ] An invocation refused at admission with zero dispatches writes nothing and leaves the prior
      record byte-identical — verified against the real signal, an empty `.dispatch_start_ts`.
- [ ] A store with no record renders no section and no empty heading.
- [ ] Regenerating twice from unchanged state is byte-identical.
- [ ] The generator still refuses to overwrite a non-generated file.
- [ ] Every pre-existing rendered section is unchanged apart from the insertion.
- [ ] The roadmap commit still stages the resolved output path alone.
- [ ] Both named test scripts cover the new section, the displacement, the zero-dispatch no-write
      path, and the absent-record no-section path.
- [ ] `test-validate-state.sh`'s schema-to-validator drift test is green.
- [ ] No deliverable under `agent-system/**` contains a task-number reference or
      record-versioning language, and no deliverable contains a consumer-repo-specific path or
      literal.

## Artifacts & Outputs

- `agent-system/extensions/core/context/schemas/state-schema.json` (new top-level property)
- `agent-system/extensions/core/scripts/validate-state.sh` (allowlist entry)
- `agent-system/extensions/core/context/reference/state-management-schema.md` (field row)
- `agent-system/extensions/core/scripts/roadmap-integration.sh` (renderer)
- `agent-system/extensions/core/context/formats/roadmap-format.md` (format contract)
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` (writer)
- `agent-system/extensions/core/context/patterns/roadmap-update.md` (caller contract)
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` (Step 5 paragraph)
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` (renderer cases)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` (writer cases)
- `agent-system/extensions/core/index-entries.json` (reconciled `line_count` values)
- The regenerated deployed `.claude/` tree

## Rollback/Contingency

Every phase commits independently, and the whole change is additive: the renderer's new section
is behind a `(($pw.tasks // []) | length) > 0` guard and the writer's whole block is behind R1's
`.dispatch_start_ts` gate, so a store with no record behaves exactly as it does today. To revert,
`git revert` the phase commits in reverse order and redeploy — no state migration is needed,
since `roadmap_previous_batch` is a documented-optional key that every consumer tolerates as
absent. If the Phase 4 territory protocol fires (a foreign edit observed in
`conclusion-stage.md`), stop and report with Phases 1-3 already committed and green; the
contract paragraph can land in a follow-up dispatch without blocking the mechanism. If Phase 5's
end-to-end check reveals a placement problem, the fix is confined to the single emission site in
`MS_RENDER_JQ` — no state, writer, or schema change is implicated.
