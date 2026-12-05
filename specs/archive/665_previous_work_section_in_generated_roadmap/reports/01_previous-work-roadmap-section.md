# Research Report: Task #665

**Task**: 665 - Record the last dispatching orchestration batch in a displaced "Previous work"
section of the generated roadmap
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: research only (no code changed)
**Dependencies**: None
**Sources/Inputs**: Codebase exploration only (`agent-system/extensions/core/**`); no web search
was needed or used -- this is a purely internal generation/write-site mechanism.
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The R1 gate predicate (write only on a dispatching invocation) already exists verbatim as a
  **local shell variable**, `forward_progress_violated`, computed in
  `skills/skill-orchestrate/SKILL.md`'s Move 4 Branch step (line 336):
  `(.task_numbers // [] | length) > 0 and (.dispatch_start_ts // {} | length) == 0`. **It is never
  written back into the multi-state file** -- it is persisted only into
  `.return-meta-multi-${session_id}.json` at Move 5 Step 6, which runs long after
  `orchestrate-conclusion-roadmap.sh` has already finished. The new writer therefore cannot read
  an existing field for this gate; it must re-derive the identical jq test directly against its
  own `--state-file`.
- **Task titles are not on the multi-state file.** `.descriptions[t]` holds the task's free-text
  `description` field, not `title`. `orchestrate-conclusion-roadmap.sh` already resolves
  `STATE_JSON_PATH` (`specs/state.json`) independently of the multi-state file (for its degrade
  loop), so the title-snapshot requirement (item D) is answered by reading
  `active_projects[] | select(.project_number == N) | (.title // .project_name // "")` from
  `specs/state.json` directly -- the exact fallback chain `roadmap-integration.sh`'s own
  `$titles` map already uses (line 322) for the identical "task may have left `active_projects`"
  problem.
- **Schema enforcement is real, not advisory-only at the data-modeling level.**
  `scripts/validate-state.sh` Check 3 hardcodes a `KNOWN_TOP_LEVEL_FIELDS` allowlist mirroring
  `context/schemas/state-schema.json`'s top-level `"additionalProperties": false`. A new
  top-level state key needs an entry in both places. Nesting instead inside `roadmap_context`
  does not avoid a schema edit either: that object's own schema also sets
  `"additionalProperties": false` over exactly its four existing properties
  (`overview`/`rules`/`conventions`/`output_path`), all prose arrays plus one path string. Both
  routes touch a schema file; only the top-level route avoids retrofitting a structured record
  into a block that is schema- and doc-described as prose-only.
- **Q2's vocabulary gap closes cleanly.** `.current_statuses[t]` is not a pre-dispatch snapshot:
  `orchestrate-cycle-postflight.sh`'s per-task postflight (the "WORK (j)" block) overwrites it,
  AFTER that task's own dispatch, with `fresh_status` read live from `specs/state.json` --
  i.e. by the time Move 4's finalize sequence (and therefore
  `orchestrate-conclusion-roadmap.sh`) runs, `.current_statuses[t]` already holds the task's
  ENDING status for this invocation. Combined with `.completed_tasks`/`.failed_tasks`, every
  dispatched task's outcome is fully determined: terminal-success, terminal-failure, or (via
  `.current_statuses[t]` alone) `partial`/`blocked`/anything else.
- **Q3's refusal detail, if wanted, already exists.** `.defer_ledger[]` carries
  `{"task": <int>, "defer_reason": <string>, "collision_scope": <string|null>, "cycle": <int>,
  "detail": <string>}` for every per-cycle defer/exclusion event this invocation produced --
  the natural source if planning rules that a refused candidate should appear in the record too.
- **M3's "confirm sort order" note resolves without new code.** `token_rank()`'s `done`/`missing`
  tokens already fall through to its unmatched default case (rank 7) today; a new outcome
  vocabulary (e.g. `completed`/`failed`/`partial`/`blocked`) can do the same and sort purely by
  task number within the block, with zero change to `token_rank`/`format_task_row`, unless
  planning wants one outcome to visually precede another (which would need new ranked cases).
- **R2's insertion point is pinned to an exact line range.** The new section slots into
  `roadmap-integration.sh`'s `MS_RENDER_JQ` emission block between the milestone table (closes
  at line ~381) and `($ms[] | msection($titles))` (line 395), alongside the optional "Dispatch
  order" sub-section (lines 382-393) and the "See also" link (line 394) -- all three compete for
  the same gap, and R2 explicitly leaves their relative order a presentation detail.
- **The postflight-tool-restrictions.md "invoked, never edited" prohibition does not block this
  task.** That prohibition is scoped to `/orchestrate`'s own Move 5 conclusion-stage BODY
  (`skill-orchestrate/SKILL.md`'s execution of the stage), a distinct actor from an
  agent-system-development task editing the generator script and its caller-contract doc
  directly. Confirmed by reading the full table: its "Prohibited" bullet names
  `scripts/git-commit-scoped.sh` and `context/patterns/roadmap-update.md` as things the stage
  body invokes but never edits -- it says nothing about a development task that edits those
  files' own content, which is squarely what A/B/C/D below require.

## Context & Scope

Task 665 asks for a displaced (never appended, never two-at-once) "Previous work" section in the
generated `specs/ROADMAP.md`, recording the most recent **dispatching** `/orchestrate` batch:
which tasks, their titles (snapshotted, since a task can later migrate to the archive or be
renumbered), and each task's outcome. The edit target is the source store
(`agent-system/extensions/core/**`, resolved via `.claude-extensions.json`'s
`.extensions.core.source_dir`), never the deployed `.claude/**` mirror.

This research phase did not write any code. It traced, with file/line precision, every
mechanism the "WHAT TO BUILD" and "DESIGN QUESTIONS" sections of the dispatch name, so planning
can rule on A-D and Q1-Q3 against measured fact rather than re-deriving them. No web search was
needed: this is a self-contained internal generation pipeline with no external dependency.

## Findings

### Codebase Patterns

**The renderer (`scripts/roadmap-integration.sh`, 611 lines).** `MS_RENDER_JQ` (lines 234-406)
computes the whole file in one jq pass and emits a line-protocol stream
(`L`/`BS`/`O`/`X`/`BE`, unit-separator-delimited) that `render_milestone_file()` (lines 432-491)
consumes with a `while IFS=$'\x1f' read` dispatcher, formatting each task row through
`format_task_row()` (lines 410-429: `{num} {token}` padded to a 20-column prefix, description
truncated to stay at/under 100 total characters, optional `   <- {annotation}` suffix).
`token_rank()` (lines 198-211) ranks `HOLD`(0) > `IN FLIGHT`(1) > `BLOCKED`(2) > `PARTIAL`(3) >
`EXT-BLOCKED`(4) > `blocked:*`(5) > `ready`(6), with every other token (including the existing
`done`/`missing` tokens `X` already emits) falling to the unranked default, 7. Sort is
`sort -t"$us" -k1,1n -k2,2n` -- rank first, task number second.

The intro emission (lines 365-394) is, in order: sentinel, `# Roadmap`, primary-goals bullets,
the milestone status table (or `_No milestones recorded._`), the optional "Dispatch order"
sub-section (derived from `generate-task-order.sh --dispatch-queue`, omitted when empty), then
`See also: [Rules, conventions and repo context](#roadmap-context)`. Line 395 is
`($ms[] | msection($titles))` -- the first milestone section. R2's "between the table and the
first milestone" therefore names the gap spanning lines 382-394 today; the new section can be
emitted anywhere inside that gap (R2 leaves the exact sub-ordering, relative to "Dispatch order"
and "See also", as a presentation detail).

`$titles` (line 320-322) is built once, from `reduce ($ap[], $archived[])`, with fallback
`.title // .project_name // ""` per task number -- the exact pattern needed for item D's
point-in-time snapshot requirement (a task that later migrates to the archive, or is renumbered,
must not lose a renderable label).

**The writer (`scripts/orchestrate-conclusion-roadmap.sh`, 348 lines).** Already resolves
`STATE_JSON_PATH="${PROJECT_ROOT}/specs/state.json"` independently of `--state-file` (used today
only for the degrade-loop's `task_lookup_entry`/`task_lookup_dir` calls). `verdict` is computed
via `roadmap_preflight_lib classify` before any write. The `generated` arm runs
`roadmap-integration.sh --regenerate`, then `git-commit-scoped.sh` on the resolved roadmap path
alone. The `absent`/`classic`/`stage`/`unknown` arm skips `--regenerate` and the commit entirely,
and instead writes a `roadmap_regenerate_blocked` event, commits `events.jsonl`, and runs a
best-effort `issue-record.sh` loop over the invocation's own resolved task directories. Per
item B, the new record write belongs **before** this verdict `case` statement, gated only on the
R1 predicate re-derived from `--state-file` -- not nested inside the `generated` arm, since Q1
(below) turns on whether the file-render and the state-write are coupled.

**Multi-state file (`mt_state_file`) field inventory, confirmed by grep against
`orchestrate-cycle-plan.sh`/`orchestrate-cycle-postflight.sh`:**

| Field | Shape | Confirmed behavior relevant to this task |
|---|---|---|
| `.task_numbers` | array of int | This invocation's full admitted-candidate roster |
| `.dispatch_start_ts` | object, task(str) -> epoch int | Set ONLY for a task that actually got a dispatch this invocation (`orchestrate-cycle-plan.sh:3021-3028`); empty object means zero dispatches -- the exact R1 signal |
| `.completed_tasks` | array of int | Terminal-success tasks this invocation |
| `.failed_tasks` | array of int | Terminal-failure tasks this invocation (plus `.failed_tasks_cause`) |
| `.current_statuses` | object, task(str) -> status string | Set at EACH task's OWN postflight from a fresh read of live `specs/state.json`, i.e. holds the task's status AFTER that cycle's dispatch, not before (`orchestrate-cycle-postflight.sh:2538-2545`) |
| `.descriptions` | object, task(str) -> description string | The task's `description` field, NOT its `title` -- confirmed by `task_descriptions[$t]=$(echo "$entry" \| jq -r '.description // ""')` at `orchestrate-cycle-plan.sh:1347` |
| `.defer_ledger` | array of `{task, defer_reason, collision_scope, cycle, detail}` | Per-cycle defer/exclusion events; the source for a refused candidate's reason if Q3 wants one |
| `.cycle_count` | scalar int | Retained for a pre-existing non-budget role only; **not** the per-task budget mechanism any more (that is `.cycle_counts`, a map) -- the dispatch's M4 citation of `.cycle_count` is imprecise on this point, though immaterial here since no field in this task's record needs it |

**`forward_progress_violated` is computed but not persisted to `mt_state_file`.**
`skills/skill-orchestrate/SKILL.md:336` computes it as a local shell variable immediately before
the Batch Gate Stage and the Roadmap-update stage both fire (`SKILL.md:369,381`); it is written
only into `.return-meta-multi-${session_id}.json`'s `metadata.forward_progress_violated` at Move
5 Step 6 (`docs/architecture/orchestrate-state-machine.md:1621`), which executes after
`orchestrate-conclusion-roadmap.sh` has already returned. The writer script must therefore
compute its own copy of the identical test, not consume an upstream field.

**Schema enforcement.** `scripts/validate-state.sh` Check 3 (lines 846-875) hardcodes
`KNOWN_TOP_LEVEL_FIELDS`, explicitly commented as mirroring
`context/schemas/state-schema.json`'s top-level `additionalProperties: false`; both must gain
the new key together. `context/schemas/state-schema.json`'s `roadmap_context` property definition
(confirmed by direct read) is itself `"additionalProperties": false` over exactly `overview`,
`rules`, `conventions`, `output_path` -- nesting the new record there is not schema-free either,
and additionally contradicts `roadmap_context`'s own documented purpose (bounded prose arrays
for reader context, not a structured per-invocation record). Check 3's current enforcement is
WARN-only (an explicit, dated promotion criterion gates its future move to FAIL), so a missed
schema update would not block today -- but should still be done for correctness, per the Check's
own stated repair instruction ("model it there and in `KNOWN_TOP_LEVEL_FIELDS`").

**Format/caller-contract docs (`roadmap-format.md`, `roadmap-update.md`).** Both are
comprehensive, current, and already describe the exact three-part section order, the
`generated`/`absent`/`classic`/`stage`/`unknown` verdict table, the four live `--regenerate`
callers, and the destructive-overwrite refusal as a permanent property. Both will need a new
subsection (format: the new section's render spec and field bounds; update: noting the new
write this task adds to caller 1, `orchestrate-conclusion-roadmap.sh`, without touching the
other three callers or the caller split itself, per the dispatch's own constraint).

**Existing tests.** `scripts/tests/test-orchestrate-conclusion-roadmap.sh` (646 lines) and
`scripts/tests/test-roadmap-generation.sh` (1137 lines) are the two named test scripts the
dispatch's Verification section expects to be extended -- confirmed as the only test files
exercising either script (`find -iname '*roadmap*'` turned up no sibling test file for either).

### External Resources

None consulted. This is a closed, internal generation/write-site mechanism with no external
library, API, or documentation dependency; a web search would not have added information beyond
what the codebase itself states.

## Recommendations

These are recommendations for the planning phase to ratify or override -- the dispatch
explicitly reserves Q1-Q3 and several A/B/C/D sub-choices for planning's own ruling, not
research's.

1. **A (schema shape): a new top-level key**, sibling to `roadmap_milestones`/`roadmap_context`
   (e.g. `roadmap_previous_batch` or similar, named consistently with the existing `roadmap_`
   prefix convention), never nested inside `roadmap_context`. Both routes need a schema edit;
   only the top-level route avoids a category error against `roadmap_context`'s documented,
   schema-enforced prose-only shape. Update `context/schemas/state-schema.json`'s top-level
   `additionalProperties` set, `scripts/validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`, and
   `context/reference/state-management-schema.md`'s field table together, in the same change,
   mirroring Check 3's own stated promotion precondition ("two consecutive schema additions
   land with their `KNOWN_TOP_LEVEL_FIELDS` counterpart in the same commit").
2. **B (write site and gate): compute the R1 predicate once, early in
   `orchestrate-conclusion-roadmap.sh`, before the verdict `case` statement** --
   `jq -e '(.dispatch_start_ts // {} | length) > 0' "$state_file"` (or equivalent) -- and gate
   the whole record write on it, independent of `verdict`. This both matches B's "before
   `--regenerate`" requirement trivially (it runs before the `case` that contains the
   `--regenerate` call) and keeps the gate as a single, readable predicate rather than
   duplicated per verdict arm.
3. **C (renderer): reuse `X` exactly as the existing `done`/`missing` emission does**, giving
   each recorded task a caller-supplied outcome token, and let it fall through `token_rank`'s
   existing unmatched-default case (rank 7) -- no new `token_rank`/`format_task_row` code is
   needed unless planning wants a specific cross-outcome visual order, in which case add new
   named cases (mirroring `HOLD`/`IN FLIGHT`/etc.) rather than overloading the default.
4. **D (title/outcome carrying): resolve titles from `specs/state.json` at write time**, via
   `active_projects[] | select(.project_number == N) | (.title // .project_name // "")` --
   the identical fallback chain the renderer's own `$titles` map already uses -- rather than
   inventing a second resolution rule.
5. **Q1 (write on a non-`generated` verdict): yes, write unconditionally on R1's predicate,
   decoupled from the verdict branch.** The state write and the file render are independent
   concerns (per the dispatch's own framing); writing the record regardless of verdict means a
   hand-authored-roadmap store's eventual migration (`migrate-roadmap-to-milestones.sh`) or
   first generation picks up the most recent dispatching batch immediately, rather than only
   from whichever dispatching invocation happens to land after the migration.
6. **Q2 (outcome vocabulary): derive per task, in this order** -- `completed` (member of
   `.completed_tasks`), else `failed` (member of `.failed_tasks`), else pass `.current_statuses[t]`
   through verbatim when it is `blocked` or `partial` (the two non-terminal exception states
   that land in neither array), else a residual fallback (e.g. the raw `.current_statuses[t]`
   value) for any other case `[HOLD]`/still-`[IMPLEMENTING]`/empty) a max-cycles or similar stop
   can leave behind.
7. **Q3 (membership): record only the tasks that actually received a dispatch this
   invocation** (i.e. members of `.dispatch_start_ts`'s keys) rather than the whole
   `.task_numbers` roster. R1 already establishes that a wholly-refused invocation writes
   nothing; by the same logic, a task that this SAME dispatching invocation refused (present in
   `.task_numbers` but absent from `.dispatch_start_ts`) did not become part of "what just
   happened" either, and the section's own stated purpose (R2: "what just happened" vs. "what is
   planned") reads more naturally without a refused task mixed into a batch of completed/failed
   work. If planning instead wants refused candidates visible, `.defer_ledger[]` already carries
   enough detail (`defer_reason`, `detail`) to render them distinctly.

## Decisions

- Scoped this phase to measured-fact research only, per the dispatch's `phase: research`
  designation; Q1-Q3 and the A-item sub-choices are presented above as recommendations for
  planning to rule on, not as rulings made here, matching the dispatch's own explicit framing
  ("DESIGN QUESTIONS TO RULE ON DURING PLANNING").
- Did not attempt a prototype edit or diff of any source-store file; this report cites exact
  file/line locations instead, so planning can navigate directly rather than re-searching.
- Verified the `postflight-tool-restrictions.md` "invoked, never edited" boundary question the
  dispatch itself flagged, by reading the full Conclusion Stage table rather than assuming either
  reading; confirmed it governs the Move 5 stage body only, not a development task editing the
  generator and its caller-contract doc.

## Risks & Mitigations

- **Idempotence risk**: the record's timestamp must come from the WRITE (the moment
  `orchestrate-conclusion-roadmap.sh` runs), never computed inside `MS_RENDER_JQ` at render time
  -- a render-time `now` would break the "regenerating twice from unchanged state is
  byte-identical" invariant the dispatch's Constraints section states. Mitigation: stamp the
  timestamp into the new state field itself (via `state-write.sh`'s `--arg`), and have the
  renderer only ever read that stored value, never compute one.
- **Schema-allowlist drift**: Check 3 is WARN-only today, so a missed
  `KNOWN_TOP_LEVEL_FIELDS`/`state-schema.json` update would not fail CI, only warn -- easy to
  overlook. Mitigation: treat both edits as part of the same commit as the new state field,
  per Check 3's own stated promotion precondition, and add a test asserting the pairing (the
  dispatch's "Both named test scripts cover the new section" requirement is a natural home for
  this, or a small addition to `scripts/tests/test-validate-state.sh` if that is the drift test
  Check 3's comment refers to).
- **Territory**: task 746 is a concurrent sibling this same `/orchestrate` cycle, touching
  `context/contracts/conclusion-stage.md`, `skills/skill-orchestrate/SKILL.md`,
  `scripts/orchestrate-conclusion-aggregate.sh`, `context/patterns/orchestrate-batch-results-template.md`,
  `commands/orchestrate.md`, and `docs/architecture/orchestrate-state-machine.md`. None of those
  paths overlap this task's likely edit set (`scripts/orchestrate-conclusion-roadmap.sh`,
  `scripts/roadmap-integration.sh`, `context/formats/roadmap-format.md`,
  `context/patterns/roadmap-update.md`, `context/reference/state-management-schema.md`,
  `context/schemas/state-schema.json`, `scripts/validate-state.sh`, and the two named test
  files) -- but both tasks touch the same conclusion-stage narrative conceptually. Mitigation:
  re-read `conclusion-stage.md`'s Step 5 section immediately before editing it (even though this
  task's planned edit to it, if any, is additive-only), per `context/contracts/territory.md`'s
  standing re-read-before-edit rule.
- **Insertion-point ambiguity**: R2 deliberately leaves the "Dispatch order"/"See also"/new
  section sub-ordering unresolved. Mitigation: whichever order planning picks, verify by diffing
  a store with a milestone, an open task in no batch, AND a previous-work record all present at
  once, so no existing line's position silently shifts beyond the one documented insertion.

## Context Extension Recommendations

None. `context/formats/roadmap-format.md` and `context/patterns/roadmap-update.md` already own,
respectively, the full generation contract and the full caller contract for this mechanism; the
correct home for documenting the new section and field is a new subsection within each of those
two existing files (as the dispatch's own Constraints section already directs), not a new
context file. `context/reference/state-management-schema.md` is the correct home for the new
field's schema row, beside the existing `roadmap_milestones`/`roadmap_context` rows, per the
dispatch's own "WHAT TO BUILD" item A.

## Appendix

- Commands used: `jq -r '.extensions.core.source_dir' .claude-extensions.json`; `find . -iname
  '*roadmap*' -type f`; targeted `grep -n` passes over
  `skills/skill-orchestrate/SKILL.md`, `scripts/orchestrate-cycle-plan.sh`,
  `scripts/orchestrate-cycle-postflight.sh`, `scripts/validate-state.sh`,
  `docs/architecture/orchestrate-state-machine.md` for `dispatch_start_ts`,
  `forward_progress_violated`, `current_statuses`, `descriptions`, `defer_ledger`,
  `KNOWN_TOP_LEVEL_FIELDS`; full reads of `scripts/roadmap-integration.sh`,
  `scripts/orchestrate-conclusion-roadmap.sh`, `scripts/lib/roadmap-entries-lib.sh`,
  `context/formats/roadmap-format.md`, `context/patterns/roadmap-update.md`, and
  `context/standards/postflight-tool-restrictions.md`'s Conclusion Stage table; a direct Python
  read of `context/schemas/state-schema.json`'s `roadmap_context` property.
- Files read in full: `agent-system/extensions/core/scripts/roadmap-integration.sh` (611 lines),
  `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` (348 lines),
  `agent-system/extensions/core/scripts/lib/roadmap-entries-lib.sh`,
  `agent-system/extensions/core/context/formats/roadmap-format.md`,
  `agent-system/extensions/core/context/patterns/roadmap-update.md`.
- No web search performed (not applicable to this internal mechanism).
