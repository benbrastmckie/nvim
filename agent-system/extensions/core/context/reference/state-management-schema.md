# State Management Schema Reference

Complete schema reference for state.json, TODO.md, and artifact formats. For behavioral rules (transitions, update patterns), see `.claude/rules/state-management.md`.

## state.json Full Structure

```json
{
  "next_project_number": 346,
  "active_projects": [
    {
      "project_number": 334,
      "project_name": "task_slug_here",
      "status": "planned",
      "task_type": "general",
      "effort": "4 hours",
      "created": "2026-01-08T10:00:00Z",
      "last_updated": "2026-01-08T14:30:00Z",
      "dependencies": [332, 333],
      "artifacts": [
        {
          "type": "research",
          "path": "specs/334_task_slug_here/reports/01_research-findings.md",
          "summary": "Brief 1-sentence description of artifact"
        }
      ],
      "completion_summary": "1-3 sentence description of what was accomplished",
      "roadmap_items": ["Optional explicit roadmap item text to match"]
    }
  ],
  "repository_health": {
    "last_assessed": "2026-01-29T18:38:22Z",
    "status": "healthy"
  },
  "vault_count": 0,
  "vault_history": []
}
```

## TODO.md Entry Format

```markdown
### {NUMBER}. {TITLE}
- **Effort**: {estimate}
- **Status**: [{STATUS}]
- **Task Type**: {general|meta|markdown} or extension-provided type
- **Dependencies**: Task #{N}, Task #{N}  OR  None
- **Started**: {ISO timestamp}
- **Completed**: {ISO timestamp}
- **Research**: [{NNN}_{SLUG}/reports/01_slug.md]
- **Plan**: [{NNN}_{SLUG}/plans/01_slug.md]

**Description**: {full description}
```

## Field Reference

### Top-Level Fields

Confirmed against a live property-union scan of `specs/state.json` (see
`context/schemas/state-schema.json`, whose `additionalProperties: false` top-level shape is the
authoritative source this table glosses).

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `next_project_number` | number | Yes | A regenerated CACHE of the next free task number, not an allocation authority. `state-write.sh`'s `--allocate-into` primitive derives the number it actually issues from the in-use set (every `active_projects[].project_number` unioned with the sibling archive's terminal arrays, excluding `specs/vault/**`) -- the smallest number absent from that set and strictly greater than the maximum active `project_number` -- and rewrites this field to the freshly-derived next free value after each allocation. A plain reader may still treat this field as "the number the next allocation will issue," since the allocator keeps it accurate; it is never read as the allocation's own source of truth |
| `active_projects` | array | Yes | In-flight task entries (see Project Entry Fields below) |
| `default_task_type` | string or null | No | Documented-optional. Overrides the `/task` keyword-routing table for new tasks in this project when set to a non-null string (see the root CLAUDE.md's Task-Type-Based Routing section). Absent in the current live snapshot, but a real, consumed field (`commands/task.md`) |
| `active_topics` | array of strings | No | Documented-optional, confirmed live. Distinct topic strings currently in use across `active_projects[].topic` |
| `completed_projects` | array | No | Documented-optional, confirmed live (currently empty, `[]`). Reserved for a possible future completed-but-not-yet-archived staging array; completion today moves an entry through `active_projects[].status`, not into this array |
| `repository_health` | object | No | See Repository Health Fields below |
| `version` | string | No | Documented-optional, confirmed live. State-store schema/version marker string (e.g. `"1.1.0"`) |
| `vault_count` | number | No | See Vault Fields below |
| `vault_history` | array | No | See Vault Fields below |
| `deployment_versions` | object | No | Documented-optional, confirmed live. Semantic-version deployment record written by `skill-tag` (the `/tag` command): `last_deployed`, `last_deployed_at`, and a `deployment_history` array of `{version, deployed_at, commit_sha}` capped at ten most-recent-first entries. Modelled because the agent system writes it itself -- until it was added here, `additionalProperties: false` rejected a field one of its own skills produces, so every repo that had run `/tag` failed the unknown-top-level-field check |
| `active_goal` | string | No | Documented-optional. Free-prose statement of the repository's current overall aim, for human orientation. Authored by a repo owner or by whichever task owns the repository's framing, written via `/review`'s goal-update flow, and read by `generate-task-order.sh`'s Goal-line resolution (non-empty `active_goal` takes precedence over an existing TODO.md Goal line). Modelled rather than retired so a repo holding a real goal string does not fail validation for it; omitting it is equally valid |
| `primary_goals` | array | No | Documented-optional. The repository's primary goals, rendered as the intro bullets of `specs/ROADMAP.md`. Absent or empty: the renderer falls back to `active_goal`. Maintained by the `/roadmap` command. Each entry is EITHER a bare string (`maxLength: 500`, rendered verbatim, deriving no maturity) OR a goal object: `id` (required, `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$`, unique across `primary_goals`), `title` (required, `maxLength: 80`), `aim` (required, `maxLength: 500` -- the operator's own ranking and reasoning, the same prose role a bare-string entry holds; a separate property from `roadmap_milestones[].aim`, not a `$ref` onto it, because the bound differs), `gate` (optional, `maxLength: 400` -- the criterion that marks the goal met, never a dated measurement against it), `milestone_ids` (optional array of strings naming member `roadmap_milestones[].id` values), and `gate_evidence` (optional, `maxItems: 12` -- authored, executable evidence for `gate`; see the milestone row below for the shared element shape and the decision record). Goal maturity is NEVER stored: it is derived at render time inside `roadmap-integration.sh`'s `MS_RENDER_JQ`, from the member milestones' own already-bound done-ness (`roadmap_milestones[].progress.status == "closed"`), over the already-bound `$ms` -- no second derivation, no second jq pass, no `lib/milestone-maturity-lib.sh` call. See `context/standards/repo-level-declarations.md`'s "## The Milestone Maturity Predicate Family" section for how this predicate compares to the other two maturity-shaped predicates over the same ids, and the forbidden substitutions between them. `milestone_ids` absent or empty means the goal asserts no maturity (the vacuity guard); a `milestone_ids[]` entry that resolves to no `roadmap_milestones[].id` counts in the denominator and never in the numerator, so a goal naming a dangling id is never mature. Validated by `validate-state.sh` Check 13 (WARN-only, every clause gated on `select(type == "object")` so a bare-string entry draws zero findings). Maintained by the `/roadmap` command: `roadmap-agent` decides membership, `roadmap-integration.sh` renders |
| `roadmap_milestones` | array | No | Documented-optional. Ordered milestones; with `primary_goals` it is the whole source of `specs/ROADMAP.md`. **Array position IS milestone order.** Each entry: `id` (required, `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$`, unique), `title` (required, `maxLength: 80`), `aim` (required, `maxLength: 300`), `gate` (optional, `maxLength: 400` -- the closing criterion, never a dated measurement), `gate_evidence` (optional array, `maxItems: 12` -- authored, executable evidence for `gate`: each element an object with required `clause` (non-empty, `maxLength: 200`, naming which part of the gate the probe evidences) and required `check_command` (non-empty -- one build-free shell command run at repo root under a bounded timeout, exit 0 meaning the clause holds), `additionalProperties: false`. The same field and shape exist on a `primary_goals` goal object. Absent is a valid and honestly-reported state: an entry carrying no evidence reports `cannot-determine`, never a pass. Read by `scripts/check-gate-evidence.sh` via `scripts/lib/gate-evidence-lib.sh` as an advisory surface affecting no exit code and no status; see `context/standards/repo-level-declarations.md`'s "The Gate-Evidence Check" for the evidence model, its rejected alternatives, and the named promotion criterion), `progress` (required object: `status` in `planned`/`active`/`closed`, `closed` date present iff closed, `note` `maxLength: 140`), `review` (optional object: `state` in `none`/`prepared`/`in_review`/`changes_requested`/`approved`/`merged`, plus optional `ref`, `request`, `updated` -- a stored decision, never fetched at render time), and `batches` (required array, see the nested batch shape below). Batch and task done-counts are derived at render time and never stored. Validated by `validate-state.sh` Check 13. See `context/formats/roadmap-entry-template.md`. Maintained by the `/roadmap` command: `roadmap-agent` decides, `roadmap-integration.sh` renders |
| `roadmap_context` | object | No | Documented-optional. Holds exactly one field the system reads: `output_path` (optional repository-relative path the roadmap is rendered to; absolute paths and `..` are refused; absent means `specs/ROADMAP.md`). The `overview`, `rules` and `conventions` arrays are RETIRED: the roadmap renders no repository-context section and `roadmap-agent` writes none, so a rule or convention still in force belongs in the repository's own documents rather than an unbounded authored list beside the task state. A store that still carries them is valid and unvalidated; nothing reads them |
| `roadmap_previous_batch` | object | No | Documented-optional. Exactly one displaced record of the most recent DISPATCHING `/orchestrate` invocation's batch, rendered as the `## Previous work` section of `specs/ROADMAP.md` immediately after the milestone summary table. `session_id` (required string, `maxLength: 120`), `recorded_at` (required ISO-8601 UTC string, stamped at WRITE time -- never computed at render time, so two regenerates from unchanged state stay byte-identical), `tasks` (required array of objects, each `number` (number), `title` (required string, `maxLength: 200`, a point-in-time snapshot that intentionally does not track a later retitle), `outcome` (required string, `maxLength: 40`, a lowercase per-invocation token distinct from the uppercase task-status tokens rendered elsewhere)). Sole writer: `scripts/orchestrate-conclusion-roadmap.sh`, gated on a non-empty `.dispatch_start_ts` in its own multi-state file -- an invocation that dispatches nothing leaves the prior record untouched. Each new dispatching invocation REPLACES the record wholly, never appends to it. Absent or an empty `tasks` array renders no section at all |
| `roadmap_batches` | array | No | The unmigrated-store shape: a flat, milestone-less list of batch entries (same entry shape as a nested batch) held by a store that has not run `scripts/migrate-roadmap-to-milestones.sh`. Read only as a fallback by `scripts/lib/roadmap-entries-lib.sh` when the `roadmap_milestones` key is absent; `validate-state.sh` Check 13 warns and names the migration whenever this key is present. A migrated store does not carry it |
| `roadmap_notes` | object | No | The unmigrated-store shape: free prose (`next_preamble`, `next_postamble`, `open_work_trailer`, each an array of strings). It is not rendered; the migration moves every string verbatim to the retained-prose file and deletes the key |

### Archive Numbers Above next_project_number

An archive `project_number` greater than the live `next_project_number` is a correct, expected
steady state, not a counter defect. `scripts/lib/project-number-inuse.sh` defines the allocation
bound both `state-write.sh`'s `--allocate-into` prefix and `validate-state.sh`'s Check 12
consume: the allocator searches upward from the maximum *active* `project_number` for the
smallest number absent from the in-use set (the union of `active_projects[].project_number` with
the sibling archive's terminal arrays, excluding `specs/vault/**`), and issues that number
regardless of how high any individual archived or completed row's own number happens to sit.
Check 12 passes deliberately whenever `next_project_number` names a number not already in that
in-use set — it never requires the counter to exceed every archived number.

A handful of isolated archive rows sitting well above a dense, continuously-occupied range below
them does not mean the counter "lost track of" that higher range: the allocator was never
required to occupy it continuously, and nothing in the invariant depends on continuity. Raising
`next_project_number` past the highest archived number, to "repair" this appearance, strands the
dense free range still sitting below it (every number the allocator would otherwise have issued
there) without satisfying any invariant the allocator actually enforces — the membership bound,
not a maximum bound, is what Check 12 and `--allocate-into` both check against.

### Retired Top-Level Fields

These three top-level fields are **deliberately NOT modelled** in `state-schema.json` and are
**deliberately NOT in** `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`. All three are
pre-agent-system, generator-era bookkeeping: no script, command, or skill anywhere in
`agent-system/` writes or reads any of them. A consumer repo carrying one of them from before the
agent system's schema existed gets an advisory WARN (not a hard FAIL -- see "Unknown-field
enforcement posture" below) and can retire it permanently by running
`scripts/migrate-state-legacy-fields.sh`, which prints each value before deleting it.

This is the written, no-information-loss record the retirement ruling requires: each field's last
known value, observed in a real consumer repo at the time of the ruling, is recorded here
verbatim so the information survives independently of any task artifact or migration run's own
stdout.

| Field | Type | Last known value (consumer repo, observed at ruling time) | Why retired |
|-------|------|-------------------------------------------------------------|-------------|
| `artifacts` | array | `[{"path": "specs/636_fix_sorries_temporalproofstrategies_examples/plans/implementation-001.md", "type": "plan", "summary": "2-phase plan: attempt proof completion first, remove incomplete exercises as fallback"}]` <!-- task-ref-ok quoted legacy consumer-repo data value, not a task citation; the directory name is orphaned residue from a reused task number, already absent from that repo's working tree --> | Orphaned residue from an earlier, since-recycled task number (a vault/renumbering collision); the target path no longer exists in the consumer repo's working tree or git history. No agent-system writer or reader for a top-level `.artifacts` (every `.artifacts[0].path` hit elsewhere operates on `.return-meta.json` or a per-entry `active_projects[]` object, never the top level) |
| `metadata` | object | `{"generated_at": "2026-08-24T21:34:14.522352", "total_tasks": 44, "last_sync": "2026-08-24T21:34:14Z"}` | Stale, manually-reconciled legacy bookkeeping; the consumer repo's own review artifacts already flagged these exact values as wrong (`total_tasks` undercounted, `last_sync` many weeks stale). A sibling field in the same family (`task_counts`) was already hand-retired by that repo's maintainer before this ruling. No agent-system writer or reader |
| `last_updated` (top-level) | string (ISO8601) | `"2026-09-29T05:45:37Z"` | Same legacy-generator family as `metadata`; moves irregularly with no single canonical script or command owning it. Not to be confused with, and not a reason to touch, the well-modelled, load-bearing **entry-level** `last_updated` field above, which is unaffected |

### Unknown-field enforcement posture

`state-schema.json` keeps `additionalProperties: false` at both the top level and on
`definitions.projectEntry` -- this is unchanged and deliberate; JSON Schema draft-07 has no native
"warn" severity, so a schema-level posture split is not expressible in the schema file itself.
The advisory/strict split instead lives entirely in `scripts/validate-state.sh`: Checks 3
(unknown top-level field) and 4 (unknown entry field) are WARN-by-default, joining Checks 8-11 in
that posture, with `--strict` promoting every WARN to exit-blocking for an opt-in caller. A schema
and its validator **disagreeing on severity** is therefore deliberate and documented, not a defect
-- but the two **disagreeing on the field set** (a field the schema models that the validator's
hand-copied `KNOWN_TOP_LEVEL_FIELDS`/`KNOWN_ENTRY_FIELDS` arrays omit, or vice versa) remains a
real defect, caught by the schema-to-validator drift test in
`scripts/tests/test-validate-state.sh`. See each check's own PROMOTION CRITERION comment block in
`validate-state.sh` for the concrete bar that moves Checks 3/4 back to hard-FAIL.

### Project Entry Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `project_number` | number | Yes | Unique task identifier |
| `project_name` | string | Yes | Snake_case slug from title |
| `status` | string | Yes | Current status (see Status Values) |
| `task_type` | string | Yes | Task type for routing (see Task Type Values). Bare values (`meta`, `general`) or compound `extension:subtype` (`present:grant`, `founder:deck`) |
| `title` | string | No | Documented-optional. Human-readable task title; genuinely absent on some entries, each covered by a documented fallback -- `generate-todo.sh` derives a heading from `project_name`, `generate-task-order.sh` falls back `(.title // .description // .project_name)` |
| `topic` | string | No | Documented-optional. Free-text topic label, aggregated into the top-level `active_topics` array. Also a BINDING, dispatch-matching key as of the manifest `observers` block: matched prefix-aware by a loaded extension's declared observer to select a post-task script to run under `/orchestrate` -- see `docs/guides/creating-extensions.md`'s Post-Task Observers section for the full matching contract. Genuinely absent on some entries; an absent `topic` renders under the generator's "Uncategorized" bucket rather than failing |
| `description` | string | No | Documented-optional, confirmed live on all current entries. Full task description |
| `session_id` | string | No | Documented-optional. Session ID of the most recent status-changing command invocation (`sess_{timestamp}_{random}`); genuinely absent on many entries, since it is written only as a side effect of a status-changing command, not at task creation |
| `effort` | string | No | Estimated effort. Zero occurrences in the current active snapshot, but this is a lifecycle-timing artifact, not evidence of disuse -- 276 occurrences in `specs/archive/state.json` (populates once a task completes) |
| `priority` | string (enum: `critical`, `high`, `medium`, `low`) | No | Documented-optional. Relative urgency, independent of dependency order: a wave-1 task may be `low` and a wave-3 task `high`. Written by `/review`'s severity mapping and by task-creation paths carrying an explicit urgency signal; absent means unranked, NOT `low`. **Ruling: kept as-is and never read for roadmap batch ordering** -- a batch's position in its milestone's `batches` array (above) carries batch priority instead; this field and that one are deliberately two independent axes, not one reused for the other. `orchestrate-suggest-next-batch.sh` is the sole, narrow consumer: its three mechanical selection doctrines (shared territory, topic cohesion, graph width, via `scripts/lib/task-readiness-lib.sh`'s `READY_PRIORITY_RANK`) order a doctrine's own members by `(priority, task_number)` strictly WITHIN that doctrine's existing groups -- never across doctrines, and never for roadmap batch ordering, which stays this row's own preserved ruling above |
| `created` | string | Yes | ISO8601 creation timestamp |
| `last_updated` | string | Yes | ISO8601 last update timestamp |
| `dependencies` | array | No | Array of task numbers this depends on |
| `dependency_rationale` | object | No | Documented-optional, audit-facing only. Per-predecessor `{kind, consumes}` discriminator for a `dependencies[]` edge's rationale; absent means unlabelled, never `semantic`. See [Dependency Rationale Field](#dependency-rationale-field) |
| `file_scope` | array of strings | No | Anticipated repo-relative paths/prefixes this task expects to touch (default: `[]`) |
| `research_questions` | array of strings | No | Planner-issued focused question list, present only after a `needs_research` verdict; overwrite-on-write, see [Research Questions Field](#research-questions-field) |
| `route_verdict` | object | No | Documented-optional; absence means no verdict. The current route verdict carried from a research or plan round's `.return-meta.json` `next` key; overwrite-on-write, see [Route Verdict Field](#route-verdict-field) |
| `route_verdict_history` | array of objects | No | Documented-optional; absence means no verdict history. Append-only, trimmed to the last 10 entries; see [Route Verdict Field](#route-verdict-field) |
| `effort_budget` | integer | No | Documented-optional; absence means the default, 3. See [Route Verdict Budget Fields](#route-verdict-budget-fields) |
| `depth_budget` | integer | No | Documented-optional; absence means the default, 6. See [Route Verdict Budget Fields](#route-verdict-budget-fields) |
| `route_verdict_usage` | object | No | Documented-optional; absence means all counters zero/unset. See [Route Verdict Budget Fields](#route-verdict-budget-fields) |
| `split_depth` | integer | No | Documented-optional; absence means `0`. Divide-lineage depth, inherited as `parent.split_depth + 1` on each child a `divide` verdict creates. See [Divide Lineage Field](#divide-lineage-field) |
| `hold_reason` | string | No | Documented-optional; present only while status is `hold`. Why the task is paused. See [Hold Fields](#hold-fields) |
| `held_at` | string | No | Documented-optional; present only while status is `hold`. YYYY-MM-DD date the hold was set -- the state.json twin of TODO.md's `- **Held**: YYYY-MM-DD` line. See [Hold Fields](#hold-fields) |
| `prior_status` | string | No | Documented-optional; present only while status is `hold`. The status the task returns to when the hold lifts -- the field that makes a hold reversible. See [Hold Fields](#hold-fields) |
| `hold_until_condition` | object | No | Documented-optional; present only while status is `hold` and the hold was set by an accepted `hold_until` verdict (never on a bare operator hold). See [Hold Fields](#hold-fields) |
| `artifacts` | array | No | Array of artifact objects |
| `next_artifact_number` | number | No | Next artifact sequence number (default: 1). Zero occurrences in the current active snapshot -- same lifecycle-timing sparsity as `effort`, 308 occurrences in `specs/archive/state.json` |
| `blockers` | array of strings | No | Documented-optional. Free-text, human/session-authored annotation naming what is blocking the task. No canonical script writer -- composed ad hoc by whoever marks the task `blocked`/`partial` -- but read by `scripts/orchestrate-cycle-postflight.sh`'s blocked-verdict branch to surface the blocker-research aux signal. Canonical shape is array of strings; a legacy scalar-string value is tolerated by that reader through the migration window (`scripts/migrate-state-legacy-fields.sh` normalizes it) |
| `previous_status` | string (`taskStatus` enum) | No | Documented-optional, **load-bearing, not bookkeeping**. Written by `/spawn`'s preflight status update (`skills/skill-spawn/SKILL.md`) before it overwrites `status` to `blocked`, recording the status the task was in beforehand. Read by `scripts/orchestrate-triage-classify.sh`'s blocked-task discharge routing: a discharged candidate with no recorded `previous_status` cannot determine its discharge phase and falls back to `needs_human` |
| `resume_phase` | integer | No | Documented-optional, **legacy/secondary**. Predates and is not consumed by the live `continuation_context`-based resume mechanism (see `agents/general-implementation-agent.md`); no current writer or reader in the agent system. Retained rather than retired because a live value on a blocked task is exactly the kind of resume-point information whose loss would be invisible until someone tries to resume. Reconciling this field with `continuation_context` is a separate, out-of-scope concern |
| `researched` | string (ISO8601 timestamp) | No | Documented-optional, **informational-only**. A phase-completion TIMESTAMP -- not a boolean, and not to be confused with the unrelated `status: "researched"` enum value. No current writer (the template that minted it predates `skill-status-sync`'s actual `postflight_update` operation, which sets only `status` and `last_updated`) and no current reader. Retained because entry-level `last_updated` is overwritten by every subsequent status change, so this is the only remaining record of when research completed for a task that has since moved on |
| `roadmap_annotation` | string | No | Documented-optional. A short annotation rendered by `roadmap-integration.sh` as a `<- {text}` suffix on this task's member line in `specs/ROADMAP.md` |
| `roadmap_ext_blocked` | boolean | No | Documented-optional. When `true`, `roadmap-integration.sh` renders the `EXT-BLOCKED` status token for this task at its position-5 precedence, ahead of the dependency-derived token |
| `milestone_disposition` | object | No | Documented-optional. `{disposition: "none", decided_at, decided_by, rationale?}`. Records ONLY a deliberate decision that this task belongs to no milestone, never a positive membership (which lives in `roadmap_milestones[].batches[].task_ids`). ABSENT means never asked; present means decided. Written at creation time per `context/patterns/milestone-assignment-pattern.md` |
| `external_prerequisites` | array of objects | No | Documented-optional, purely advisory. Array of `{repo, anchor, note}` objects naming a prerequisite this task is waiting on that lives in ANOTHER repository's own `specs/state.json`. MUST NEVER affect dispatch eligibility, dependency waves, or admission -- no admission, defer-gate, or cycle-charge path reads it, and no consumer ever reads the named repository. See [External Prerequisites Field](#external-prerequisites-field) |

**Nested batch shape.** Each `roadmap_milestones[].batches[]` entry: `task_ids` (array of
integers, required, non-empty, in rendered order), `description` (string, required,
`maxLength: 100` -- the anti-fluff bound), `rationale` (string, optional, unbounded -- kept for
`roadmap-agent`'s next pass and never rendered), `flags` (string, optional, an authored CLI flag
segment such as `--hard`). Array position IS the batch's priority within its milestone. A member
that is terminal, or archived, counts as done in the rendered progress counts; Check 13 reports
an abandoned, expanded or unresolvable member, and a terminal member of a closed milestone.

**Residual: vault renumbering and completed members.** No script rewrites a batch's `task_ids`
when a vault operation renumbers tasks. A batch keeps its completed members so a milestone can
show progress, which means a number reassigned to a new task could make a done member read as
open. The exposure is bounded by convention, not mechanism: `roadmap-agent` drops done members
when it closes a milestone, so only open milestones carry them, and a vault operation should be
followed by a `/roadmap` pass.

**Field ruling: `roadmap_items` is a dead field, and is NOT the batch carrier.** `roadmap_items`
(array of strings, documented-optional) has zero live entries, no writer, and no reader anywhere
in `agent-system/`. It is explicitly ruled **not** the batch carrier: a batch's membership,
order, and description live in `roadmap_milestones[].batches[]`, never in `roadmap_items`.
Retiring the field itself is out of scope here -- field retirement in this
codebase goes through `scripts/migrate-state-legacy-fields.sh`'s no-information-loss migration
path, a separate mechanism with its own consumer-repo rollout obligation; this ruling only
settles that `roadmap_items` is dead and uninvolved, not that it is removed.

### task_type Field

The `task_type` field is the unified routing field for all tasks. It replaces the former `language` field and the former secondary `task_type` field.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `task_type` | string | Yes | - | Routing key: bare value or compound `extension:subtype` |

**Values**:
- **Bare values**: `meta`, `general`, `markdown`, plus extension-provided types (e.g., `lean4`, `latex`, etc.)
- **Compound values**: `present:grant`, `founder:deck`, `present:slides`, etc.
- Compound format: `{extension}:{subtype}` -- the extension prefix is used for routing to the correct extension, the subtype for sub-routing within the extension.

**Routing Behavior**: When a command is invoked on a task:
1. Read `task_type` from the task entry
2. If compound (contains `:`), split into base key and subtype
3. Route to extension matching base key, then to skill matching subtype
4. If bare value, route directly to matching extension or core skill

**Format Conversion**:

| state.json | TODO.md |
|------------|---------|
| `"meta"` | `- **Task Type**: meta` |
| `"general"` | `- **Task Type**: general` |
| `"present:grant"` | `- **Task Type**: present:grant` |

### Task Type Values

**Core Task Types** (always available):

| Task Type | Description |
|-----------|-------------|
| `general` | General programming, web research |
| `meta` | System building, .claude/ modifications |
| `markdown` | Documentation tasks |

**Extension Task Types** (when extensions loaded): See `.claude/extensions/*/manifest.json`.

### Unified Artifact Numbering (next_artifact_number)

The `next_artifact_number` field enables unified artifact numbering where all artifact types (reports, plans, summaries) share a single sequence number per task within a "round" of work.

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `next_artifact_number` | number | 1 | Next artifact sequence number to use |

**Semantics**:
- **Research advances the sequence**: Research reads `next_artifact_number`, uses it for artifact naming, then increments it in postflight
- **Plan/Summary reuse current**: Plan and summary skills use `(next_artifact_number - 1)` since they're completing the current round started by research
- **Round concept**: A research report starts a new "round", and the corresponding plan and summary share that round's number

**Example Flow**:
```
Round 1:
  research-phase dispatch for 309  -> reads 1, creates 01_report.md, increments to 2
  plan-phase dispatch for 309      -> reads 2, uses (2-1)=1, creates 01_plan.md
  implement-phase dispatch for 309 -> reads 2, uses (2-1)=1, creates 01_summary.md

Round 2 (after blocker):
  research-phase dispatch for 309  -> reads 2, creates 02_report.md, increments to 3
  plan-phase dispatch for 309      -> reads 3, uses (3-1)=2, creates 02_plan.md
  implement-phase dispatch for 309 -> reads 3, uses (3-1)=2, creates 02_summary.md
```

**Normalization Against Disk**:
`skill_read_artifact_number()` in `scripts/skill-base.sh` resolves the round unconditionally as
`max(stored next_artifact_number, highest on-disk MM prefix across reports/, plans/, and
summaries/ + 1)`, applying the `current`/`prev` mode distinction above to that single normalized
value. This is a max-prefix scan, not a file count: a gap in the sequence (`01`, `03` present,
`02` absent) resolves `4`, not `3` (a count would collapse two rounds onto one number). A missing
`next_artifact_number` resolves purely from disk — a task created with a pre-supplied
`reports/01_*.md` and no stored counter resolves round `2` for research and round `1` for
plan/implement, not round `1` for both. A stored counter that has fallen behind what is actually
on disk self-heals at read time; a counter at or ahead of disk resolves unchanged. `skills/skill-
reviser/SKILL.md` Stage 3a applies the same max-prefix reconciliation for plan revisions, so the
two are one concept rather than two independently-maintained scans.

### Artifact Object Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `type` | string | Yes | Artifact type: `research`, `plan`, `summary`, `implementation` |
| `path` | string | Yes | Relative path from project root |
| `summary` | string | Yes | Brief 1-sentence description |

### Completion Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `completion_summary` | string | Yes (when completed) | 1-3 sentence summary of accomplishment |
| `roadmap_items` | array | No | Explicit ROADMAP.md item texts (non-meta only) |
| `memory_candidates` | array | No | Structured memory candidates emitted by agents (see below) |
| `skeleton_follow_ups` | array | No | Strategic-sorry follow-ups from a skeleton completion (see below) |

### Memory Candidates Field

The `memory_candidates` array on task entries accumulates structured memory candidates emitted by agents during research and implementation. Candidates are appended (not overwritten) so research and implementation candidates coexist.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `content` | string | Yes | Description of reusable knowledge (~300 tokens max) |
| `category` | string | Yes | One of: `TECHNIQUE`, `PATTERN`, `CONFIG`, `WORKFLOW`, `INSIGHT` |
| `source_artifact` | string | Yes | Path to the artifact that produced this candidate |
| `confidence` | number | Yes | Float 0-1 indicating reusability confidence |
| `suggested_keywords` | array of strings | Yes | Keywords for memory index retrieval |

**Lifecycle**:
- **Producer**: Skill postflight extracts `memory_candidates` from `.return-meta.json` and appends to the task entry
- **Consumer**: `/todo` processes candidates during task archival (writes memory files, updates index)
- **Semantics**: Append-only during task lifecycle; consumed and removed during archival

**Responsibility Split**:
- **The implement phase (Producer)**: Reports what was changed factually
- **`/todo` (Consumer)**: Evaluates content and decides what warrants CLAUDE.md updates

### Skeleton Follow-Ups Field

The `skeleton_follow_ups` array on task entries accumulates strategic-sorry follow-up entries
surfaced when a strategic-sorry skeleton plan (handoff `skeleton: true` — see
`handoff-schema.md`'s `skeleton` field) reaches `[COMPLETED]`. Entries are appended (not
overwritten), the same convention `memory_candidates` above uses, so follow-ups from more than
one skeleton completion on the same task coexist. Each entry is the corresponding
`sorry_inventory` entry (filtered to `strategic == true`) plus two fields recording when and by
whom it was recorded.

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `file` | string | Yes | Path to the file containing the strategic sorry |
| `line` | integer | Yes | Line number of the sorry |
| `statement` | string | Yes | The statement the sorry stands in for |
| `strategic` | boolean | Yes | Always `true` on a recorded entry — the non-strategic filter already ran |
| `assumption` | string | Yes | The assumption the sorry rests on |
| `why_deferred` | string | Yes | Why the sorry was deferred rather than closed |
| `follow_up_task` | string | Yes | Human-readable description of the follow-up work |
| `recorded_cycle` | integer | Yes | The `/orchestrate` cycle count at which this entry was recorded |
| `session_id` | string | Yes | The session that recorded this entry |

**Lifecycle**:
- **Producer**: `orchestrate-cycle-postflight.sh`'s `implemented)` case, via
  `skill_propagate_skeleton_follow_ups` (`scripts/skill-base.sh`) — fires only when the final
  implement handoff carries `skeleton: true` and a non-empty strategic `sorry_inventory[]`
- **Consumer**: The human, via `/task` — no auto-creation of follow-up tasks (deliberately; see
  `status-markers.md`'s `[COMPLETED]` subsection)
- **Semantics**: Append-only; never auto-filed as tasks; no archival-time (`/todo`) consumer today

### Reflection Field (retired)

**Historical note**: a `reflection` object field on task entries (structured completion-time
reflection, overwrite-not-append semantics) was documented here but never had a live writer —
its only writer, `scripts/orchestrator-postflight.sh`, had no live callers, and it had zero
occurrences in `specs/state.json` or `specs/archive/state.json` across multiple measured repos.
Retired end-to-end (schema, validator, writer, this document) rather than left dead. The live
home for the same signal is now `issues.jsonl`'s `kind: "win"` (positive) and `kind: "issue"`
(negative) — see `context/formats/issue-log.md`. The `reflection`-typed **event** in the unified
event store is a separate, still-live surface `/telemetry --meta` queries — see
`context/formats/events-format.md`'s producer-status note for that type.

### Dependencies Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `dependencies` | array of integers | No | `[]` | Task numbers that must complete before this task can start |

**Validation**:
- All task numbers must exist in `active_projects`
- No circular dependencies allowed
- No self-reference allowed

**Format Conversion**:

| state.json | TODO.md |
|------------|---------|
| `[]` | `None` |
| `[{N}]` | `Task #{N}` |
| `[{N}, {M}]` | `Task #{N}, Task #{M}` |

**This field's own entries carry no rationale.** Whether an edge is semantic or a serialization
constraint is recorded separately, in the sibling `dependency_rationale` field below — see
`context/patterns/dependency-edge-rationale.md` for the two-rationale vocabulary.

### Dependency Rationale Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `dependency_rationale` | object | No | absent | Per-predecessor audit-facing discriminator for a `dependencies[]` edge's rationale |

**Audit-facing only.** Like `parent_task`, this field must never affect dispatch eligibility or
the Kahn-algorithm dependency waves; wave assignment stays rationale-blind by design (see
`context/patterns/multi-task-operations.md`'s "File Footprint Overlap as a Serialization Edge"
section). For the semantic/serialization vocabulary itself, the filing-time checkability
requirement, and the `[HOLD]`-transitivity cost that justifies the check, see
`context/patterns/dependency-edge-rationale.md` — not restated here.

**Shape.** Each key is the stringified task number of a predecessor appearing in this same
entry's own `dependencies[]`. Each value is an object: `kind` (required, enum `semantic` |
`serialization`) and `consumes` (a string naming the consumed declaration, file, or source
section — required when `kind` is `semantic`, absent otherwise).

**Absence means `unlabelled`, never `semantic`.** Convention is omit-the-key when absent, never
write `dependency_rationale: null` or an empty-string `consumes` (mirrors `parent_task`'s
omit-the-key convention). An entry with no recorded rationale for a given predecessor is simply
undiagnosed, not an error.

**Renumber survival.** `commands/todo.md`'s Step 5.7.7 vault-renumbering checklist rewrites this
field's KEYS alongside `dependencies` and `parent_task`: any key whose integer value exceeds
1000 has 1000 subtracted, exactly as `dependencies[]`'s own integer members are rewritten; a key
pointing at a task NOT being renumbered is left untouched. This is its own checklist item
because the keys are object keys, not array members — the same reason `parent_task` carries its
own item rather than being folded into the `dependencies[]` item.

**Validated advisory-first.** `scripts/validate-state.sh` WARNs (never FAILs) on an orphaned
key (not a member of the same entry's `dependencies[]`), an off-enum `kind`, or a `kind:
"semantic"` entry with an absent or empty `consumes`. See `scripts/validate-state.sh`'s own
PROMOTION CRITERION comment for the bar that would move this to hard-FAIL.

### Parent Task Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `parent_task` | integer | No | absent | The task this one was spawned from or created as a follow-up to |

**Not a dependency edge.** `parent_task` is a lineage pointer, explicitly distinct from
`dependencies[]`. A parent may reach a terminal status before any or all of its children do; a
child's dispatch eligibility never consults its parent; and `parent_task` is absent from the
Kahn-algorithm dependency-wave computation entirely. Contrast with `dependencies`, which encodes
*ordering* (what must finish before this can start) — `parent_task` encodes *lineage* (what this
was split or spawned from), and the two relations may point in opposite directions for the same
pair of tasks without contradiction.

**Validation** (advisory-first via `scripts/validate-state.sh --deep`; see that script's Check
D6):
- The value must exist in `active_projects` **or** in the sibling `archive/state.json`'s
  terminal arrays — an archived parent is expected, settled lineage, not a finding. Only a
  parent absent from **both** is an orphan (WARN).
- No self-reference: `parent_task == project_number` is a WARN.
- No parentage cycles: walking the single-parent chain must not revisit a node (WARN).
- Parent/child *status* combinations are never examined — a `not_started` or `blocked` child
  under a still-active parent is ordinary mid-lifecycle parentage and must never be flagged.
- Convention is omit-the-key when absent; never write `parent_task: null` (mirrors the
  `topic`/`priority` `del(.topic)` idiom already used by `state-write.sh` callers).
- All three findings are advisory (`WARN`) by default; `--strict` promotes them to exit-blocking
  for an opt-in caller. See `scripts/validate-state.sh`'s Check D6 header comment for the written
  PROMOTION CRITERION.

**Format Conversion**:

| state.json | TODO.md |
|------------|---------|
| absent | (nothing rendered) |
| `{N}` | `- **Parent**: Task {N}` |

**Deliberately NOT rendered in the Task Order tree.** `scripts/generate-task-order.sh`'s
indentation channel is already pre-committed to *dependency* semantics by its own display
strings ("Grouped by Topic (indented = depends on parent)" and "Dependency Tree (indented =
depends on parent)"). Putting a second, different relation into the same visual channel would
make every indent ambiguous between "depends on" and "descends from", and the word "parent" in
those strings already means the dependency-graph parent. Parentage therefore renders only in the
per-task TODO.md entry (immediately after `- **Dependencies**:`), never in the Task Order tree.

**Renumber survival.** A vault operation's live renumbering path is `commands/todo.md`'s Step
5.7.7, whose checklist rewrites `parent_task` alongside `dependencies`: any `parent_task` value
greater than 1000 has 1000 subtracted, the same transform already applied to `project_number`
and `dependencies`; a `parent_task` pointing at a task NOT being renumbered (an already-archived
parent, or an active parent whose own number stays below 1000) is left untouched.
`scripts/deprecated/vault-operation.sh` -- an OLDER, quarantined renumbering script -- is NOT
reactivated to carry this logic: that script's own `scripts/deprecated/README.md` records zero
live callers and an unmutexed-`state.json`-write reactivation hazard, so reactivating it would be
wrong independent of parentage. Parentage stability under renumbering therefore rests on the
live `commands/todo.md` checklist above, not on task numbers never being rewritten.

### File Scope Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `file_scope` | array of strings | No | `[]` | Anticipated repo-relative paths or directory-prefixes this task expects to create or modify; used at task-creation time to detect same-file overlap with sibling tasks and derive serializing `dependencies[]` edges |

**Validation**:
- Paths need not exist yet (prospective, not filesystem-validated)
- Not a graph edge itself, so no cycle/self-reference checks apply (unlike `dependencies`)
- state.json-only: no TODO.md rendering (mirrors `next_artifact_number`; no
  `generate-todo.sh`/template change is needed)

**Contrast with `modified_files`/`files_touched`**: `file_scope` is prospective and set at
task-creation time (an anticipation of what the task will touch, used to detect same-file
overlap between sibling tasks and to auto-derive a serializing `dependencies[]` edge before any
work starts). `modified_files`/`files_touched` are retrospective and set during/after
implementation (the actual paths touched, self-reported by implementation agents for targeted
git staging — see `.claude/context/standards/git-staging-scope.md`). The two fields are
complementary and are never merged or reconciled against each other.

**Generated-surface entries are ordinary, not provenance-tagged.** `scripts/plan-file-scope-harvest.sh`
appends the generated derived surfaces a `.lean` edit mechanically forces (this repository's
`typst/generated/status.typ`, every generated-inventory README on the edited path's
ancestor-directory chain, and two narrow-glob typst surfaces) to a harvested `file_scope` whenever
the harvest contains a `.lean` path and the repository carries the generators the harvester
mirrors. These appended paths are plain `file_scope` entries like any other — the schema above
has no per-entry kind or provenance field, so there is no way to mark one "shared" or
"non-exclusive." Consequence: two concurrent `.lean`-touching tasks will now both carry e.g.
`typst/generated/status.typ`, and will collide in `orchestrate-batch-admit.sh`'s
`file_scope_collision` check and in `task-lock.sh` (both consumers of
`scripts/lib/file-scope-overlap.sh`). This is expected and genuine, not a false positive: both
tasks really do force regeneration of the same shared surface and really do contend for the same
pre-commit gate over it, so serializing them is the correct resolution rather than a bug to
suppress.

**Widening is additive and announced.** `file_scope` is widened additively at research and plan
postflight by `update-task-status.sh`'s `--file-scope-add` flag (`.file_scope = ((.file_scope //
[]) + $add | unique)` — never a replacement, never subtractive). A merge that actually adds a
path is announced via `emit_file_scope_notice()`: a single `[file-scope]` line on stderr naming
the task number and the count of genuinely new paths (the post-merge delta against the task's
prior `file_scope`, never the raw forwarded array — most forwarded paths are usually already
present after `unique`). A forward whose paths are all already present writes nothing and prints
nothing. The notice is purely observational: no stdout output, no exit-code effect, and it only
fires once the underlying write has already succeeded.

**Removal is subtractive, reviewed, and recorded.** A `file_scope` entry naming the wrong path is
removed through `update-task-status.sh`'s `--file-scope-remove=<json-array>` /
`--file-scope-remove-reason=<string>` flag pair, restricted to the same call sites as
`--file-scope-add` (`postflight {research, plan, implement}` or `preflight implement`) and
refused combined with `--file-scope-add` on one invocation — a removal and a widening are opposite
intents, expressed as two calls, never one. `--file-scope-remove-reason` is mandatory and
non-empty whenever `--file-scope-remove` is non-empty; an absent or empty reason is a hard `exit
1` naming the requirement, the same "a removal without that record is refused" guarantee
`preflight:hold`'s `--hold-reason` enforces for a hold. The write performs a genuine set
subtraction on `.file_scope` itself (`.file_scope |= ((. // []) - $remove)`) and, in the SAME
`state-write.sh` call, appends one object per genuinely-present removed path to an append-only
`file_scope_removed` audit array on the same entry — `{path, reason, session_id, dispatch_seq,
removed_at}` — mirroring `state-write.sh --audit-override`'s "never a silent bypass" shape.
`file_scope_removed` is itself never pruned or overwritten: a repeated identical removal is
idempotent on `.file_scope` (a path already absent subtracts to nothing) and adds no further
audit record, but the trail already recorded stays permanent. Because every consumer of
`file_scope` (`orchestrate-batch-admit.sh`'s `file_scope_collision` check, `task-lock.sh`,
commit-containment, and staging derivation) reads `.file_scope` fresh as a flat string array with
no secondary lookup, a genuine subtraction is honoured by every consumer with zero consumer-side
code change — a removed entry simply stops being in the array those checks read. A removal is
announced via `emit_file_scope_removal_notice()`, the subtractive mirror of
`emit_file_scope_notice()` above: a single `[file-scope-removed]` line on stderr naming the task
number and the count of genuinely removed paths (the intersection of the requested array and the
task's prior `file_scope`, never the raw requested list), purely observational with no stdout
output and no exit-code effect.

**Deploy-path entries alongside a source-store path are legitimate, not a field overload.** A
task whose declared edit target is a source-store path (`agent-system/extensions/<ext>/**` or
equivalent) may additionally declare that path's deployed `.claude/**` mirror in the same
`file_scope` array. This is a true statement about what the task's own execution touches, because
the mandated redeploy step genuinely rewrites the mirror as part of landing the change — it is not
an overload of the field's "expects to create or modify" contract quoted in the table above, since
both paths really are touched.

The two repository shapes resolve this asymmetrically:
- The repository that **owns** the source store may declare the source path alone. Its own
  `.claude/**` is disposable and wholly regenerated by the deploy, so a mirror-versus-mirror
  collision there carries no information `orchestrate-batch-admit.sh`'s `file_scope_collision`
  check or `task-lock.sh` could act on.
- A **deploy-only** repository (one with no local `agent-system/**` tree of its own) should
  declare both the source-store path and its deployed mirror, because its overlap gate can only
  see paths that physically exist on disk in that repository — the source-store path alone would
  make the task invisible to that gate.

**No second field and no per-entry marker is added for this.** The two readings a deploy-path
entry could carry — "the literal edit target" and "a declared collision surface for gate
visibility" — are never in tension here, because in every case described above both paths are
genuinely touched by the task's own execution; a marker distinguishing them would have nothing to
distinguish. The revisit condition is a future consumer that actually needs to tell the two
readings apart for some purpose neither overlap detection nor redeploy verification serves today —
no such consumer exists at the time of this writing.

The siting rule recorded in `rules/source-store-deploy-boundary.md`'s "Task Siting (Where a
Source-Store Task Is Created)" subsection is expected to make the deploy-only-repository case
exceptional going forward, by keeping a source-store-targeting task out of a deploy-only
repository in the first place — but it does not dissolve this question, since a deliberate local
run from a deploy-only repository remains possible and the written asymmetry above still answers
how such a task should declare its `file_scope` when that happens.

### Research Questions Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `research_questions` | array of strings | No | absent | The focused question list a planner issues alongside a `needs_research` verdict (see `context/formats/return-metadata-file.md`'s `### research_questions (optional)` section), naming the facts a research phase must establish before a plan meeting `plan-format.md` can be written |

**Producer**: `scripts/update-task-status.sh`'s `--research-questions=<json-array>` flag, invoked
at postflight when `operation == postflight && target_status == needs_research` (i.e.
`skill-base.sh`'s `skill_postflight_update()` `needs_research)` case arm, forwarding the value it
reads off the planner's own `.return-meta.json`).

**Semantics: OVERWRITE-ON-WRITE, not additive.** This is the one deliberate contrast with
`file_scope` above (which is additive-only, union-merged, never subtractive): each
`needs_research` postflight call fully REPLACES `research_questions` with the value it carries,
because a planner returning `needs_research` a second time (after a research round that still
left a gap) is issuing a fresh, complete question list, not appending to a stale one. There is no
merge target and no accumulation across cycles.

**Consumer**: read at research-dispatch build time and joined into a single string, passed as
`--focus "<joined>"` to `orchestrate-build-dispatch.sh` -- the same already-built, already
phase-gated `--focus` flag `orchestrate-build-dispatch.sh` uses for the memory-retrieve
hand-off, requiring no change inside that script.

**Validation**: same shape as `--file-scope-add` -- a malformed value (non-array, or an array
containing a non-string element) is a hard validation error (exit 1) at `update-task-status.sh`,
never a silent no-op.

**state.json-only**: no TODO.md rendering, matching `file_scope`'s own convention.

### Route Verdict Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `route_verdict` | object | No | absent | The current route verdict: `{verdict, rationale, evidence[], condition?}` -- see `context/contracts/route-verdict.md` for the two closed verdict sets and the `hold_until` condition vocabulary |
| `route_verdict_history` | array of objects | No | absent (or `[]`) | Append-only history of every accepted or refused verdict: `{verdict, phase, dispatch_seq, timestamp, disposition}` per entry |

**Producer**: `scripts/update-task-status.sh`'s `--route-verdict=<json-object>` flag, restricted
to `operation==postflight`, forwarding the value `skill-base.sh`'s `skill_postflight_update()`
(and `orchestrate-cycle-postflight.sh`'s parallel arm) reads off the dispatching agent's own
`.return-meta.json` `next` key (see `context/formats/return-metadata-file.md`'s `### next
(optional)` section).

**Semantics: an OVERWRITE/APPEND ASYMMETRY on the same write, unlike `research_questions`'
single overwrite-on-write field above.** Each accepted `--route-verdict=` call performs both of
the following inside the same `state-write.sh` invocation, never a second write:
- `route_verdict` is OVERWRITTEN (current-verdict semantics, exactly as `research_questions` is
  overwritten) -- the latest verdict always replaces the prior one.
- `route_verdict_history` is APPENDED TO, then trimmed by the writer to the last 10 entries (see
  `context/contracts/route-verdict.md`'s Verdict-History Bound section for why a bound exists at
  all: no per-task history-array precedent existed on a `specs/state.json` entry before this
  field, so an unbounded array on a long-lived task would otherwise grow the file indefinitely).

**Validation**: eagerly validated against `scripts/lib/route-verdict-vocabulary.sh` before any
write is attempted -- verdict membership in the set matching the target phase (the wrong-set
rule), and `condition` presence and shape when and only when `verdict` is `hold_until`. A
malformed value is a hard validation error (exit 1), never a silent no-op, matching
`research_questions`' own validation posture.

**Absent is a byte-for-byte no-op.** An `update-task-status.sh postflight` invocation with no
`--route-verdict` flag produces a state file identical to the same invocation before this field
existed -- every existing consumer and every existing test fixture is unaffected.

**Consumer**: no orchestrator script acts on the landed `route_verdict` value yet; that wiring is
a later series task's scope (`context/contracts/route-verdict.md`'s Non-Goals). This task's own
scope ends at the field existing, being validated, and round-tripping through the SF-1 kernel's
reader with no field lost.

**A second producer: creation-time writes.** `scripts/state-write.sh`'s own
`--route-verdict-creation=<json>` flag writes a `route_verdict_history` entry at task-creation
time (`/task`, `/meta`, `/spawn`), before any research or plan round runs. It validates against
the narrower three-member creation set (`is_route_verdict_value_for_phase creation <value>` in
`scripts/lib/route-verdict-vocabulary.sh`) and synthesizes a fixed sentinel pair rather than a
real dispatch sequence number: `phase: "creation"` and `dispatch_seq: 0`. The sentinel cannot
collide with a real round's history entry because every real `dispatch_seq` is minted starting
from 1, never 0. See `context/contracts/route-verdict.md`'s creation-time narrowing subsection
for the full vocabulary and the two excluded values' reasons.

**state.json-only**: no TODO.md rendering, matching `file_scope`'s own convention.

### Route Verdict Budget Fields

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `effort_budget` | integer | No | `3` | The maximum number of accepted back-to-research route-verdict overrides (`needs_more_research`, or the plan-round `research` verdict) for this task |
| `depth_budget` | integer | No | `6` | The maximum number of accepted route-verdict overrides of any kind for this task |
| `route_verdict_usage` | object | No | absent | The route-verdict policy's own durable per-task counters: `{research_rounds, overrides, consumed_seq}` |

**Rule: absence never means exhausted.** An absent `effort_budget` or `depth_budget` is read as
its stated default (`3` or `6` respectively), never as zero -- a pre-existing task entry that
predates these fields has full budget, not none. An absent `route_verdict_usage` is read as all
three counters unset/zero.

**Producer / consumer**: both fields and `route_verdict_usage` are read and written by
`orchestrate-cycle-plan.sh`'s route-verdict policy function (see
`docs/architecture/orchestrate-state-machine.md`'s Route-Verdict Policy section). `research_rounds`
is charged on every accepted back-to-research override and compared against `effort_budget`;
`overrides` is charged on every accepted override of any kind and compared against
`depth_budget`; `consumed_seq` records the `dispatch_seq` of the last `route_verdict_history`
entry already acted on (accepted or refused), so a verdict is never re-proposed twice.

**state.json-only**: no TODO.md rendering, matching `route_verdict`'s own convention.

### Divide Lineage Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `split_depth` | integer | No | `0` | Divide-lineage depth: `parent.split_depth + 1` on each child a `divide` verdict creates |

**Not `depth_budget`/`route_verdict_usage.overrides`.** Those budget fields count accepted
route-verdict overrides for one task, incremented per-task; a task with zero overrides of its
own can still be an arbitrarily deep grandchild of grandchildren, so neither counts divide
lineage. `split_depth` is its own top-level field rather than a member of `route_verdict_usage`,
because it measures a lineage property, not budget consumption -- see
`context/contracts/route-verdict.md`'s "Divide lineage depth" subsection.

**Not derived by walking `parent_task`.** `parent_task` is also written by `/spawn` and
`/task --expand` for non-divide lineages, so a walk of that chain would over-count; an archived
parent also leaves `active_projects` entirely, breaking the walk. `split_depth` is written
directly at divide-creation time instead.

**Producer / consumer**: written by `scripts/orchestrate-cycle-plan.sh`'s `divide` route-verdict
policy arm on each child it creates; read by the same arm to refuse a `divide` verdict against a
parent already at `MAX_SPLIT_DEPTH` (named refusal `route_verdict_policy:split_depth_exhausted`).

**state.json-only**: no TODO.md rendering, matching `route_verdict`'s own convention.

### Hold Fields

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|--------------|
| `hold_reason` | string | No | absent | Why the task is paused. Required (non-empty) whenever `status == "hold"` -- `scripts/update-task-status.sh`'s `--hold-reason=<string>` flag hard-fails rather than setting a hold with no recorded reason |
| `held_at` | string | No | absent | YYYY-MM-DD date the hold was set -- the state.json twin of TODO.md's `- **Held**: YYYY-MM-DD` line (rendered by `scripts/generate-todo.sh`) |
| `prior_status` | string | No | absent | The status the task returns to when the hold lifts |
| `hold_until_condition` | object | No | absent | Present only when the hold was set by an accepted `hold_until` verdict (never on a bare operator hold). One of the five closed condition kinds in `context/contracts/route-verdict.md`'s hold_until Condition Vocabulary, plus `{proposed_at, dispatch_seq}` provenance |

**Producer**: `scripts/update-task-status.sh`'s `preflight:hold` arm, invoked via
`update-task-status.sh preflight <N> hold <session_id> --hold-reason=<string>`. All three fields
are written in the SAME `state-write.sh` invocation as the `status` field itself -- never a
second write. `prior_status` is captured from the task's REAL current status, read before the
overwrite -- EXCEPT when the task is already held (a `hold_reason` update, not a fresh hold), in
which case the EXISTING `prior_status` is preserved rather than overwritten with `"hold"` itself,
which would otherwise permanently break the eventual lift.

**`prior_status` is what makes a hold reversible** -- the single field that distinguishes a hold
from a one-way archival. Every other postflight-only terminus in this enum (`partial`, `blocked`,
`abandoned`) either resumes via the permissive "any non-terminal status -> any command" model or
is terminal outright; `hold` is the one status that is both non-resumable by ordinary commands
AND explicitly reversible, and `prior_status` is the mechanism that makes the reversal exact
rather than a guess.

**Lift surface (Decision 5)**: `preflight:unhold` -- `update-task-status.sh preflight <N> unhold
<session_id>`. Unlike every other `map_status()` arm (a closed `case` literal), `unhold`'s
resolved resting state is DYNAMIC: a preamble reads the task's own `prior_status`, validates it
against the closed status enum (`status_vocabulary_is_valid`), and uses it as the write target --
a missing, empty, or off-enum `prior_status` fails loudly, never falling back to `not_started` or
any other default. The three hold fields are removed via `del(.hold_reason, .held_at,
.prior_status)` -- field OMISSION, not nulling, matching this codebase's convention for
present-only-in-one-state fields (`completion_summary`).

**Sticky across a forced dispatch**: an ordinary preflight/postflight status write (research,
plan, implement, etc.) on an ALREADY-held task is downgraded to a no-op on the status field alone
by a dedicated hold-sticky guard in `update-task-status.sh` -- the actual mechanism (not the
rank-based `monotonic-max` clamp, which does not protect an unranked status) that lets an
explicit `/orchestrate --research|--plan|--implement` forcing-flag override admit a held task for
one dispatch while `status` stays `"hold"` afterward. See
`context/standards/status-markers.md`'s `[HOLD]` section for the full decision record.

**`hold_until_condition` is a narrow, additive carve-out on top of the bare-hold mechanism
above, never a replacement for it.** A bare operator hold (`preflight:hold` with no
`hold_until_condition`) is lifted only by a human, exactly as described above. A `hold_until`
route verdict is accepted onto the SAME `status: "hold"` / `prior_status` mechanism, but also
writes `hold_until_condition` (the condition object from
`context/contracts/route-verdict.md`'s hold_until Condition Vocabulary, plus `{proposed_at,
dispatch_seq}` provenance) in the same write. `scripts/orchestrate-cycle-plan.sh`'s
`evaluate_hold_until_conditions()`, called once per cycle, is the only writer that ever lifts a
hold without a human acting -- and it does so ONLY for a task carrying `hold_until_condition`. A
task evaluates `task_status_is`, `path_exists`, and `date_after` read-only; `command_exits_zero`
executes a fixed allowlisted script (never an arbitrary string); `human_only` is never
auto-cleared and instead surfaces in Needs Attention. On a pass, the evaluator clears
`hold_until_condition` and `hold_reason` and restores `status` from `prior_status`, the identical
restore `preflight:unhold` performs. A hold carrying no `hold_until_condition` is never touched
by this evaluator and remains human-lift-only.

### External Prerequisites Field

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `external_prerequisites` | array of `{repo, anchor, note}` objects | No | absent | Names a prerequisite living in ANOTHER repository's own `specs/state.json`. `repo` is the other repository's name or path; `anchor` prefers that record's durable `project_name` (task numbers are renumbered by vault operations and are not stable across repositories) and falls back to a title; `note` is one sentence stating what is waited on. All three keys are required, non-empty strings, and no other key is admitted |

**Purely advisory -- never gating.** This field MUST NEVER affect dispatch eligibility,
dependency waves, or admission: no admission, defer-gate, or cycle-charge path reads it anywhere
in this codebase, and a record carrying it admits and dispatches identically to one without it.
This is the same non-gating guarantee `rules/state-management.md`'s own section on this field
states; the two are kept deliberately in sync.

**No external read, no external write, no synchronization.** No consumer ever opens, reads, or
resolves `repo` as a path, and nothing here writes to, or reads the state.json of, another
repository. `repo` is rendered as an opaque label on both surfaces below -- an absent, unreadable,
or mid-write other repository changes neither rendered output nor exit status, by construction
(there is nothing to read in the first place).

**Writer**: `scripts/update-task-status.sh`'s `--external-prereq-set=<json-array>` (wholesale
overwrite; a malformed value, including an empty array, is a hard error -- use the clear flag
instead) and `--external-prereq-clear` (deletes the key entirely, never writing `null` or `[]`).
Both flags are restricted to a call whose `operation:target_status` pair resolves to the task's
own CURRENT status -- a TRUE SIBLING of `--depends-on-add`'s own restriction, never
`--file-scope-add`'s unrestricted one -- using the same `preflight edge_only` no-op-only vehicle
for a `not_started` task. Refused alongside any other field-setting flag on the same call.

**Two rendering surfaces, no TODO.md rendering.** `scripts/orchestrate-suggest-next-batch.sh`
renders one line per entry, after every task line in `render_verdict_evidence()` and for both
members of a colliding pair in `propose_edge_for_pair()`. `scripts/orchestrate-predispatch-review.sh`
renders the same per-entry line as Class L, in its own fail-soft jq pass. Both use the identical
label: `external prerequisite (declared, not gated; status not checked)`. Neither
`generate-todo.sh` nor any other TODO.md renderer surfaces this field.

**Shape check**: `scripts/validate-state.sh` Check 17, WARN-only in base mode (promotable under
`--strict`) -- a non-array value, a non-object entry, or a missing/empty/non-string `repo`,
`anchor`, or `note` each WARN, never a hard failure and never a crash.

### Repository Health Fields

| Field | Type | Description |
|-------|------|-------------|
| `last_assessed` | string | ISO8601 timestamp of last metrics update |
| `status` | string | `healthy`, `manageable`, `concerning`, `critical`, or `unknown`. Derived solely from `build_errors`: `null` -> `unknown` (not measured), `0` -> `healthy`, `>0` -> `critical`. `manageable` and `concerning` are reserved for a future graded metric and are not currently emitted by any producer |
| `todo_count` | number | Documented-optional, confirmed live. Count of TODO: tags found by the last scan |
| `fixme_count` | number | Documented-optional, confirmed live. Count of FIXME:/FIX: tags found by the last scan |
| `build_errors` | number or null | Documented-optional, confirmed live. Count of build/lint errors found by the last scan. `null` means no applicable structural probe found -- not measured (same nullable-field pattern as `default_task_type`), distinct from both `0` and any positive count |
| `phantom_paths` | number | Count of git-index entries among the last scan's structural (`*.sh`/`*.json`) candidates that were absent from the worktree at assessment time (e.g. a tracked file moved or deleted but not yet staged). Always an integer, never `null` -- excluded from both `build_errors` and the candidate total it is derived from |
| `stranded_research_count` | number | Advisory, never-blocking count of backlog tasks resting at `[RESEARCHED]` whose only artifacts are vehicle-only (`report`/`probe`) and which name no usable `landing_target` (see `context/standards/task-creation-standard.md`'s Definition and Research-Phase Completion Contract sections). Produced by `scripts/check-stranded-research.sh` and merged verbatim by `scripts/assess-repo-health.sh`; never affects `status`, which stays derived solely from `build_errors`. Always an integer, never `null` |
| `stranded_research_tasks` | array | The concrete per-task detail backing `stranded_research_count`: one entry per flagged task (`project_number`, `project_name`, `vehicle_artifact_paths` -- the report/probe paths that task's archival would discard). Empty array in the healthy case |

### Vault Fields

The vault system manages task number cycling when `next_project_number` exceeds 1000.

**Sparsity note**: `vault_count`/`vault_history` are 0/`[]` everywhere (both the active snapshot
and archive) as of this writing -- this is expected, not dead code: the vault trigger
(`next_project_number > 1000`) has simply never fired yet.

| Field | Type | Description |
|-------|------|-------------|
| `vault_count` | number | Number of completed vault archival operations (0 initially) |
| `vault_history` | array | History of vault operations with metadata |

**Vault History Entry Fields**:

| Field | Type | Description |
|-------|------|-------------|
| `vault_number` | number | Sequential vault number (1-indexed) |
| `vault_dir` | string | Path to vault directory (e.g., `specs/vault/01-vault/`) |
| `created_at` | string | ISO8601 timestamp when vault was created |
| `task_range` | string | Range of task numbers archived (e.g., `1-999`) |
| `archived_count` | number | Number of tasks archived to vault |
| `final_task_number` | number | Last task number before reset |

**Vault Trigger Condition**: When `next_project_number > 1000`, the /todo command initiates vault operation.

**Vault Operation Steps**:
1. Move `specs/archive/` to `specs/vault/{NN-vault}/archive/`
2. Create `specs/vault/{NN-vault}/meta.json` with vault metadata
3. Reinitialize empty `specs/archive/` with fresh state.json
4. Renumber active tasks > 1000 by subtracting 1000
5. Rename task directories from 4-digit to 3-digit format
6. Update all artifact paths and dependencies
7. Reset `next_project_number` to max(renumbered tasks) + 1
8. Increment `vault_count` and add entry to `vault_history`

## Status Values Mapping

**Single source**: the authoritative status enum is `context/schemas/state-schema.json`'s
`definitions.taskStatus.enum`, mirrored as a sourced shell array in
`scripts/lib/status-vocabulary.sh` (the two are kept byte-equal by
`scripts/tests/test-status-vocabulary.sh`). The table below is a human-readable gloss over that
pair, not an independent authority -- if this table and the schema/library ever disagree, the
schema/library wins. See also `context/standards/status-markers.md` for full per-marker prose
definitions, transition rules, and required fields.

| TODO.md Marker | state.json status |
|----------------|-------------------|
| [NOT STARTED] | not_started |
| [RESEARCHING] | researching |
| [RESEARCHED] | researched |
| [PLANNING] | planning |
| [PLANNED] | planned |
| [IMPLEMENTING] | implementing |
| [PR READY] | pr_ready |
| [COMPLETED] | completed |
| [BLOCKED] | blocked |
| [ABANDONED] | abandoned |
| [PARTIAL] | partial |
| [EXPANDED] | expanded |

## Artifact Linking Formats

Links use bracket-only format `[path]` (not markdown `[text](url)` format).

### Research Completion
```markdown
- **Status**: [RESEARCHED]
- **Research**: [{NNN}_{SLUG}/reports/01_research-findings.md]
```

### Plan Completion
```markdown
- **Status**: [PLANNED]
- **Plan**: [{NNN}_{SLUG}/plans/02_implementation-plan.md]
```

### Implementation Completion
```markdown
- **Status**: [COMPLETED]
- **Completed**: 2026-01-08
- **Summary**: [{NNN}_{SLUG}/summaries/03_execution-summary.md]
```

### Count-Aware Linking

**Rule**: Use inline format for 1 artifact, multi-line list for 2+ artifacts.

**Single artifact**:
```markdown
- **Research**: [{NNN}_{SLUG}/reports/01_research-findings.md]
```

**Multiple artifacts**:
```markdown
- **Research**:
  - [{NNN}_{SLUG}/reports/01_research-findings.md]
  - [{NNN}_{SLUG}/reports/02_supplemental.md]
```

**Detection Patterns**:
- **No existing line**: `- **{Type}**:` not found in task entry
- **Existing inline**: Line matches `- **{Type}**: \[.*\]` (has link on same line)
- **Existing multi-line**: Line matches `- **{Type}**:$` (ends with colon, no link)

**Implementation Reference**: For the full four-case Edit tool logic used by skills during postflight, see `.claude/context/patterns/artifact-linking-todo.md`.

## Directory Creation

### Lazy Directory Creation Rule

Create task directories **lazily** - only when the first artifact is written:
```
specs/{NNN}_{SLUG}/
|- reports/      # Created when research agent writes first report
|- plans/        # Created when planner agent writes first plan
|- summaries/    # Created when implementation agent writes summary
```

**Note**: Directory numbers use 3-digit zero-padding (e.g., `014_task_name`). Use `printf "%03d" $task_num` for path construction.

**System-specific naming**: Claude Code uses `specs/{NNN}_{SLUG}/` (no prefix). OpenCode uses `specs/OC_{NNN}_{SLUG}/` (OC_ prefix).

**Correct Pattern**:
```bash
padded_num=$(printf "%03d" "$task_num")
mkdir -p "specs/${padded_num}_${slug}/reports"
write "specs/${padded_num}_${slug}/reports/01_research-findings.md"
```

## Examples

### New Task Entry
```json
{
  "project_number": 500,
  "project_name": "implement_new_feature",
  "status": "not_started",
  "task_type": "general",
  "created": "2026-02-25T10:00:00Z",
  "last_updated": "2026-02-25T10:00:00Z",
  "artifacts": []
}
```

### Task with Dependencies
```json
{
  "project_number": 502,
  "project_name": "integrate_feature",
  "status": "not_started",
  "task_type": "general",
  "dependencies": [500, 501],
  "created": "2026-02-25T10:30:00Z",
  "last_updated": "2026-02-25T10:30:00Z",
  "artifacts": []
}
```

### Completed Meta Task
```json
{
  "project_number": 510,
  "project_name": "add_merge_command",
  "status": "completed",
  "task_type": "meta",
  "created": "2026-02-26T09:00:00Z",
  "last_updated": "2026-02-26T12:00:00Z",
  "artifacts": [
    {
      "type": "implementation",
      "path": ".claude/commands/merge.md",
      "summary": "Unified /slice command with GitHub/GitLab detection"
    }
  ],
  "completion_summary": "Created /slice command with platform auto-detection."
}
```

## Enforcement and Update-Pattern Narrative

This section is the lazily-loaded elaboration for `rules/state-management.md`'s eager core. The
rule's core keeps the "Artifacts Are Append-Only" prohibition and the State-First Update Pattern's
two commands eager (an agent must know the prohibition and the commands before writing state); the
mechanism detail behind them lives here.

### Artifacts Are Append-Only — Enforcement Mechanism and Known Limitation

**Enforcement mechanism**: `validate-state.sh --deep` checks, per `project_number` and per
artifact `type`, that the count of paths removed relative to the prior git-committed version does
not exceed the count of paths added — a FAIL-level finding on any pair that violates this. A
genuine, intentional deletion is expressible via the repeatable
`--allow-artifact-removal <project_number>[:<type>]` opt-in flag on the validator; every
suppressed finding is still logged, never silent.

**Known limitation**: enforcement is periodic, not write-time. It runs only when
`validate-state.sh --deep` is invoked (currently via `verify-deploy.sh`'s gate 10), so a lossy
direct-`jq` write can still land between validation passes, and a subsequent legitimate commit
moves the comparison baseline forward, potentially hiding an earlier loss from a later diff. This
trade-off is accepted rather than closed by this rule; closing it fully would require a
synchronous (write-time) enforcement path, which is out of scope here.

### State-First Update Pattern — Explanation

When updating task status:

1. **Write state.json** via `jq` (machine state is the sole source of truth)
2. **Regenerate TODO.md** by calling `bash .claude/scripts/generate-todo.sh`

`update-task-status.sh` performs both steps automatically. Agents must not Edit TODO.md directly
for status or artifact changes — `generate-todo.sh` handles all TODO.md rendering from state.json.

### Error Handling

#### On Write Failure
1. Do not update either file partially
2. Log error with context
3. Preserve original state
4. Return error to caller

#### On Inconsistency Detection
1. Log the inconsistency
2. Use git blame to determine latest
3. Sync to latest version
4. Use git for recovery of overwritten versions

## Related Documentation

- [State Management Rule](../../../rules/state-management.md) - Behavioral constraints and update patterns
- [Artifact Formats Rule](../../../rules/artifact-formats.md) - Artifact naming conventions
