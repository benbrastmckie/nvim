# Return Metadata File Schema

## Overview

Agents write structured metadata to files instead of returning JSON to the console. This enables reliable data exchange without console pollution and avoids the limitation where Claude treats JSON output as conversational text.

## File Location

```
specs/{NNN}_{SLUG}/.return-meta.json
```

Where:
- `{N}` = Task number (unpadded)
- `{SLUG}` = Task slug in snake_case

Example: `specs/1_setup_lsp_config/.return-meta.json`

## Schema

```json
{
  "status": "researched|planned|implemented|needs_research|partial|failed|blocked",
  "artifacts": [
    {
      "type": "report|plan|summary|implementation|handoff",
      "path": "specs/001_setup_lsp_config/reports/01_lsp-config-research.md",
      "summary": "Brief 1-sentence description of artifact"
    }
  ],
  "next_steps": "Run /orchestrate 1 to create implementation plan",
  "metadata": {
    "session_id": "sess_1736700000_abc123",
    "agent_type": "general-research-agent",
    "duration_seconds": 180,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "research", "general-research-agent"]
  },
  "memory_candidates": [
    {
      "content": "Description of reusable knowledge",
      "category": "TECHNIQUE|PATTERN|CONFIG|WORKFLOW|INSIGHT",
      "source_artifact": "specs/001_setup_lsp_config/reports/01_lsp-config-research.md",
      "confidence": 0.85,
      "suggested_keywords": ["keyword1", "keyword2"]
    }
  ],
  "modified_files": [
    "specs/001_setup_lsp_config/reports/01_lsp-config-research.md"
  ],
  "proposed_file_scope": [
    "agent-system/extensions/core/scripts/example-script.sh"
  ],
  "landing_target": {
    "resolved": true,
    "kind": "document-or-manual-section",
    "target": "context/formats/report-format.md#Metadata",
    "obstruction": null
  },
  "errors": [
    {
      "type": "validation|execution|timeout",
      "message": "Error description",
      "recoverable": true,
      "recommendation": "How to fix"
    }
  ]
}
```

### Multiple Sequential Writers

`.return-meta.json` may be written by more than one process within a single `/orchestrate`
invocation — e.g. an implementation agent writes the rich object first, then
`skill-orchestrate`'s own postflight stage writes again at full-loop termination to update
`status`/`metadata`. Any writer that runs after an earlier writer in the same invocation MUST
merge onto the existing file (read-modify-write) rather than overwrite wholesale, touching only
the fields it owns. `modified_files`, `completion_data`, `memory_candidates`,
`claim_invalidations`, and `artifacts` are producer-owned by the implementation agent and MUST
survive a later writer's update untouched. `proposed_file_scope` is producer-owned by whichever
process actually discovers the paths for the current operation — the research agent on the
`research` path, but `scripts/git-commit-phase.sh` itself (not the implementation agent) on the
`implement` path — and MUST survive a later writer's update untouched regardless of which
producer populated it; see its own field specification below for the full per-operation
producer table.

### Single-Read Invariant (Postflight)

The counterpart to Multiple Sequential Writers above, on the read side rather than the write
side: `skill_postflight_update` (and any other postflight consumer) reads `.return-meta.json`
exactly once, synchronously, as part of the single postflight call that acts on it — never
polled, never re-read later in the same invocation to pick up a subsequent change. Once that
read has happened and its result has been forwarded (e.g. into
`update-task-status.sh --route-verdict=...`, or used to populate `state.json`), any LATER write
to the same file by a resumed or woken predecessor dispatch is never re-ingested by that already-
completed postflight call. This is a direct instance of the general hazard class named in
`context/patterns/dispatch-report-not-termination.md` — "a dispatched agent reported a result" is
never equivalent to "that agent's process has terminated," and a still-live or woken writer can
continue mutating a file a consumer has already read and acted on. The existing, already-adopted
mitigation for this class is the Dispatch Freshness Precheck
(`context/contracts/dispatch-freshness-precheck.md`): every dispatch, including a resumed or
woken one, runs it before doing anything else and treats a `SUPERSEDED` verdict as a no-op that
writes nothing further. A late rewrite that bypassed this check is a compliance gap in that
existing mechanism, not evidence that postflight itself needs a second read.

## Field Specifications

### status (required)

**Type**: enum
**Values**: Contextual success values or error states

This table is the **normative** status vocabulary for `.return-meta.json`,
`specs/.orchestration/.return-meta-multi-{session_id}.json`, and — by reference — `.orchestrator-handoff.json`'s `status`
field (see `docs/architecture/handoff-schema.md`, which cross-references this table rather than
restating the enumeration independently). Any writer of one of those three files should draw its
`status` value from this table rather than re-deriving or restating it elsewhere.

| Value | Description |
|-------|-------------|
| `in_progress` | Work started but not finished (early metadata, see below) |
| `researched` | Research completed successfully |
| `planned` | Plan created successfully |
| `implemented` | Implementation completed successfully |
| `needs_research` | Planner-only outcome: the planner declined to write a plan and is asking for a research phase (see below) |
| `partial` | Partially completed, can resume |
| `failed` | Failed, cannot resume without fix |
| `blocked` | Blocked by external dependency |

**Note**: Never use `"completed"` - it triggers Claude stop behavior.

**`needs_research`**: written only by `planner-agent` (and, in principle, an extension planner
agent) when the task description plus what the agent can read in the codebase does not suffice to
write a plan meeting `plan-format.md`. It carries an empty `artifacts` array by design — no plan
is written on this path — and requires a populated `research_questions` array (a JSON array of
strings; see `context/reference/state-management-schema.md`) naming the focused questions a
research phase must answer. This is distinct from a normal `planned`/`researched` outcome and from
`user_decision` (a question only the user's judgment can answer, not an agent's).

**Early Metadata Pattern**: Agents should write metadata with `status: "in_progress"` at the START
of execution (Stage 0), then update to the final status on completion. This ensures metadata exists
even if the agent is interrupted. See `.opencode/context/patterns/early-metadata-pattern.md`.

### Two-tier status vocabulary: canonical + registered extension-local terminal statuses

The 8-value table above is **closed and normative for lifecycle-phase outcomes**, but several
extensions have a genuinely successful, genuinely terminal dispatch outcome that is not a
lifecycle-phase name (a file-conversion result, a legal-consultation result, a deck-assembly
result, a description-only plan update). DECIDED: such a value is never added to the 8-value
table above. Instead, the OWNING extension declares it in its own `manifest.json` under an
additive top-level `return_meta_terminal_statuses` key (an object mapping the value to a one-line
rationale string), and every consumer of `scripts/lib/return-meta-status-vocabulary.sh`
(`validate-return-meta.sh` Check 2, `orchestrate-recover-outcome.sh`'s success arm,
`lint-agent-contracts.sh`'s Check E Detector A) consults the UNION of the canonical 8 and every
declared registry value.

**The route a future value takes**: the owning extension adds one entry to its own
`manifest.json`'s `return_meta_terminal_statuses` object. Nothing else needs to change — no
script, library, or validator edit, since every consumer already reads the registry at call time.

**`"completed"` stays forbidden at both tiers, unconditionally.** The registry reader drops a
`"completed"` key at read time regardless of any manifest's declaration (no registration can ever
admit it), and `validate-return-meta.sh`'s existing forbidden-value check runs strictly ahead of
the two-tier union check. Two independent barriers.

**Currently registered** (confirmed via a full-corpus classification sweep; this list is
illustrative at the time of writing, not re-synchronized automatically — the registry
`manifest.json` files are the live source of truth):

| Value | Extension | Emitting surface |
|-------|-----------|-------------------|
| `description_updated` | core | `reviser-agent.md`'s Description Update workflow (`skill-reviser/SKILL.md`'s "For Description Update" postflight branch) |
| `converted` | filetypes | `document-agent.md`, `filetypes-spreadsheet-agent.md`, `presentation-agent.md` (format-conversion outcome) |
| `created` | filetypes | `sheet-agent.md`, `docx-edit-agent.md` (new-file-creation outcome) |
| `edited` | filetypes | `sheet-agent.md`, `docx-edit-agent.md` (in-place edit outcome) |
| `analyzed` | filetypes | `sheet-agent.md` (read-only analysis outcome) |
| `scraped` | filetypes | `scrape-agent.md` (annotation-extraction outcome) |
| `empty` | filetypes | `scrape-agent.md` (extraction legitimately finds nothing) |
| `extracted` | filetypes | `document-agent.md` (text-only extraction, OCR/scanned-PDF path) |
| `consulted` | founder | `legal-analysis-agent.md` (contract/legal-review outcome) |
| `reviewed` | founder | `project-agent.md`'s Stage R4 timeline-review workflow |
| `assembled` | present | `pptx-assembly-agent.md`, `slidev-assembly-agent.md` (deck-assembly outcome) |

**Classification inventory (non-canonical values found by the full-corpus sweep, each with a
disposition)** — every `"status": "X"` occurrence across `agent-system/extensions/*/agents` and
`*/skills` for `X` outside the canonical 8, confirmed by reading each hit's surrounding context
(never inferred from the value's name alone):

| Value | Disposition | Reason |
|-------|-------------|--------|
| `description_updated`, `converted`, `created`, `edited`, `analyzed`, `scraped`, `empty`, `extracted`, `consulted`, `reviewed`, `assembled` | Registered (see table above) | Confirmed `.return-meta.json` terminal status of a dispatchable agent |
| `completed` | Forbidden, not registrable | See the forbidden-value rule above; a member of the unrelated task-level `scripts/lib/status-vocabulary.sh` enum, never of this one |
| `not_started` | Not registered | Task-level `state.json`/progress-file field (an illustrative `active_projects[]` entry shape, or `general-implementation-agent.md`'s progress-file `objectives[].status`), never a `.return-meta.json` status — a different vocabulary entirely (see "Three distinct vocabularies" below) |
| `tasks_created`, `cancelled` | Not registered | `meta-builder-agent.md`'s ("Stage 5: Return Structured JSON") and `skill-meta/SKILL.md`'s own CONSOLE-RETURN JSON block — the agent's final response text to its invoker, never written to `.return-meta.json` (that file is written only on this agent's `"blocked"` absent-key-refusal path) |
| `committed` | Not registered | `skill-git-workflow/SKILL.md`'s own commit-wrapper return JSON; a direct-execution skill, not a dispatched agent's `.return-meta.json` |
| `synced` | Not registered | `skill-status-sync/SKILL.md`'s own return JSON; a direct-execution skill, not a dispatched agent's `.return-meta.json` |
| `healthy` | Not registered | A member of `specs/state.json`'s `repository_health.status` enum — an unrelated field, not a `.return-meta.json` status at all |
| `skipped` | Not registered | `docx-edit-agent.md`'s nested per-file `{"changes": N, "status": "skipped"}` tracking object inside `per_file_results` — a different, unrelated field from the agent's own top-level status (which uses `"edited"`/`"created"`, both registered above) |

**`.orchestrator-handoff.json` remains canonical-only, unaffected by this two-tier model.** Its own
status enum (`docs/architecture/handoff-schema.md`) draws by reference on the canonical 8-value
table above, never on the registry — every dual-writer that produces both files already translates
a registered extension-local value down to a canonical one before writing the handoff. See the
pointer in `handoff-schema.md` itself.

### Three distinct vocabularies sharing the same words

The words "completed" and "implemented" appear in three separate, legitimately different
enumerations across the agent system. Conflating them is a recurring mistake — do not "fix" a
correct writer of one vocabulary by imposing another's rule.

| Vocabulary | Governs | `"completed"` valid? |
|------------|---------|----------------------|
| Skill-status vocabulary (this table) | `.return-meta.json`, `specs/.orchestration/.return-meta-multi-{session_id}.json`, and `.orchestrator-handoff.json`'s `status` field | No — forbidden, use `"implemented"` |
| state.json task status | `specs/state.json`'s `active_projects[].status` field and the corresponding TODO.md `[COMPLETED]` marker | Yes — this is the correct terminal value |
| Lifecycle/notification status | `orchestrator-postflight.sh`'s wezterm tab-color/TTS notification mapping | Yes — an unrelated vocabulary describing UI notification state, not skill or task status |

A writer that is correct for its own vocabulary should never be changed to match a different
vocabulary's rule just because the two files use an overlapping word.

The word "verdict" is a fourth instance of the same phenomenon, documented separately in
`context/contracts/route-verdict.md`'s own four-way disambiguation table (gate verdict, audit
verdict, the informal planner `needs_research` verdict above, and the route verdict this file's
own `### next (optional)` section carries) — see that table rather than re-deriving the
distinction here.

### artifacts (required)

**Type**: array of objects

Each artifact object:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `type` | string | Yes | `report`, `plan`, `summary`, `implementation`, `handoff` |
| `path` | string | Yes | Relative path from project root |
| `summary` | string | Yes | Brief 1-sentence description |

**A bare-string array element is never valid, in any context.** `"artifacts": ["path/to/file.md"]`
is not an accepted shorthand for the object shape above — every element MUST be an object carrying
non-empty `type`, `path`, and `summary`. This is enforced at four layers, none of which alone is
sufficient:

| Layer | Posture |
|-------|---------|
| This normative doc | Strict. A bare-string array is never valid, in any context. |
| `validate-return-meta.sh` | Strict. Bare strings FAIL (exit 1). `--fix` performs the unambiguous repair on request, never implicitly. |
| Consumer chokepoint (`skill_read_metadata` in `scripts/skill-base.sh`) | Normalizes so the artifact link is not lost, but emits a loud stderr notice AND records an `ARTIFACTS_SHAPE_MISMATCH` system defect. |
| Agent contracts | Strict. Every dispatchable agent that writes `.return-meta.json` carries a correct inline template; `lint-agent-contracts.sh` Check F fails the deploy if one does not. |

**Parallel but not identical to `.orchestrator-handoff.json`'s `artifacts` shape.**
`.orchestrator-handoff.json` has its own `artifacts` object shape, defined separately in
`handoff-schema.md`'s `### artifacts (required)` section. Both forbid bare-string elements, but
they differ in one field: `.return-meta.json` requires `summary`, while
`.orchestrator-handoff.json` treats `summary` as optional. A worked example from one file is not
directly transplantable to the other — check which file you are writing before copying a template.

The canonical copyable template every agent uses, the classification rule for which agents must
carry it, and the path-segment type-inference table are recorded in one place:
`context/contracts/return-meta-artifacts-template.md` (source:
`agent-system/extensions/core/context/contracts/return-meta-artifacts-template.md`). Copy the
template from that fragment, not from this schema document — this document states the rule, the
fragment holds the exact copyable text.

### next_steps (optional)

**Type**: string
**Description**: What the user/orchestrator should do next

### dispatch_seq (optional)

**Type**: integer
**Description**: Echoed verbatim from this dispatch's own identity — the delegation context's
`dispatch_seq` field, or (equivalently) the dispatch file's Identity section `dispatch_seq` line.
Producer-owned: the agent copies the value it was given, never invents or increments one.

**Expected at the Stage-0 early write, not only the terminal write.** `early-metadata-pattern.md`'s
own Stage-0 worked examples ("Stage 0: Initial Metadata Creation" and the "Agent Integration
Template") carry this field for exactly this reason: a dispatch that dies before reaching its
terminal write still leaves a Stage-0 file behind, and a probe deciding whether THAT file belongs
to the current dispatch (vs. a stale leftover from an earlier one) needs `dispatch_seq` on it to
do so. A Stage-0 write that omits the field when the delegation context carried one is the exact
gap this subsection exists to close. An intermediate, mid-phase `partial_progress` overwrite
between Stage 0 and the terminal write is NOT held to this same expectation — the Stage-0 write
and the terminal write are the two reads a freshness probe actually depends on; a mid-run
snapshot that drops the field is not the gap this subsection closes, and a future contract change
widening that expectation should say so explicitly rather than assuming it already applies.

**Two consumers degrade differently on an absent value — worth knowing before changing either
side of this contract.** `dispatch-return-meta-probe.sh` (`:26-27`) folds a missing
`dispatch_seq`/`status` field into its `unknown` resolution value — one of five, never a sixth,
and never `resolved` on this path (fail-closed). `orchestrate-recover-outcome.sh` (`:262-270`)
instead logs a named `WARN` and degrades to mtime-only discrimination, continuing rather than
refusing. Neither consumer treats absence as a hard failure, but they do not degrade identically —
a future contract change should re-derive this from both scripts directly rather than assuming
either one speaks for both.

**Placement**: top-level, exactly like `.orchestrator-handoff.json`'s own `dispatch_seq` field
(`handoff-schema.md`) — the two files share this field's meaning and nesting so a single
identity-comparison consumer (e.g. `orchestrate-recover-outcome.sh`) can read either without a
file-specific special case. This is the ONE field this schema and the handoff schema agree to
nest identically; see the `phases_completed`/`phases_total` callout immediately below for a field
where they deliberately do not.

**Absent means**: the writer predates this contract, or is a call path (e.g. a non-`/orchestrate`
research/plan/implement dispatch) that never received a `dispatch_seq` to echo. A
consumer gating on this field MUST degrade gracefully on an absent value — emit a named `WARN`
and fall back to mtime-only discrimination — never treat absence as a hard failure. See
`orchestrate-recover-outcome.sh`'s own header for the consumer-side contract.

**A `SUPERSEDED` dispatch writes NO `.return-meta.json` at all — this is deliberate, not an
omission to "fix".** Before doing any work, a receiving agent runs the consumption-time
freshness precheck (`orchestrate-check-dispatch-fresh.sh`, per
`context/contracts/dispatch-freshness-precheck.md`). On a `SUPERSEDED` verdict it aborts as a
no-op and writes a per-dispatch sidecar (`.dispatch/{seq}.superseded.json`) instead — never this
file. The reason is the shared-path clobber hazard this precheck exists to close: by the time a
superseded dispatch runs, this task's single shared `.return-meta.json` path may already hold a
DIFFERENT, newer dispatch's authoritative record (a higher `dispatch_seq`, a later-stage
`status`). A stale dispatch writing its own terminal record here — even one that correctly names
its own supersession — would overwrite that newer record with stale content. A future reader
tempted to add a write here on this path (e.g. "record the no-op in `.return-meta.json` too, for
visibility") should read this paragraph first: the sidecar is not a workaround for a missing
write path, it is the fix for the exact corruption a write here would cause. See
`context/standards/orchestrator-runtime-files.md`'s sidecar row and
`orchestrate-recover-outcome.sh`'s own header for the full read-side contract.

### metadata (required)

**Type**: object

| Field | Required | Description |
|-------|----------|-------------|
| `session_id` | Yes | Session ID from delegation context |
| `agent_type` | Yes | Name of agent (e.g., `general-research-agent`) |
| `duration_seconds` | No | Execution time |
| `delegation_depth` | Yes | Nesting depth in delegation chain |
| `delegation_path` | Yes | Array of delegation steps |

Additional optional fields for specific agent types:
- `findings_count` - Number of research findings
- `phases_completed` - Implementation phases completed
- `phases_total` - Total implementation phases

### `phases_completed` / `phases_total` nesting collision (cross-file)

These same two field names appear in `.orchestrator-handoff.json` too, with the OPPOSITE nesting
rule. A writer instruction correct for one file is wrong for the other — this has caused real
off-schema writes (agents pattern-matching one file's worked example onto the other).

| File | Nesting |
|------|---------|
| `.return-meta.json` (this file) | Nested under `metadata` (or under `partial_progress` for a `partial`/interrupted return) — never top-level |
| `.orchestrator-handoff.json` | Always top-level — never nested under any object |

When writing either file, check which one you are writing before reusing a worked example from
the other.

### `metadata.batch_gate` (multi-task file only, legitimately absent)

Scoped to `specs/.orchestration/.return-meta-multi-{session_id}.json` only — the per-task
`.return-meta.json` this file otherwise documents never carries this key. `metadata.batch_gate`
mirrors the `batch_gate` record `scripts/orchestrate-batch-gate.sh` writes onto the multi-task
state file (see `context/contracts/batch-gate-stage.md` for the full record shape).

This file is written exactly once, at the end of Move 4, by exactly one writer — no second writer
against this filename pattern exists anywhere in this codebase, so it is never revisited to
backfill a field that was absent at that single write. Because the Batch Gate Stage's own battery
now launches detached and is never awaited, `metadata.batch_gate` is absent whenever the trigger
fired (at least one `implement`-phase dispatch occurred) but the detached battery had not written
its own `batch_gate` record back to the multi-task state file by the moment this file was
written. This is not a defect to fix — there is nothing wrong to fix, and nothing here to
backfill. The still-owed signal for that case is carried by the batch-gate-pending marker
(`specs/.orchestration/batch-gate-pending-<session_id>.json`) and its roster, which the NEXT
invocation's own startup scan surfaces as `close_battery_obligations` once the marker crosses
`BATCH_GATE_MARKER_STALE_SEC` (see `context/patterns/orchestrate-batch-results-template.md`'s
startup-scan sub-result). An absent `metadata.batch_gate` on this file is therefore read exactly
the same way as an absent `batch_gate` on the multi-task state file itself: check the marker
before concluding the trigger never fired at all.

### started_at (optional)

**Type**: string (ISO8601 timestamp)
**Include if**: status is `in_progress` (early metadata)

Timestamp when agent started execution. Used to calculate duration on completion or detect
long-running interrupted agents.

### partial_progress (optional)

**Type**: object
**Include if**: status is `in_progress` or `partial`

Tracks progress for interrupted or partially completed work:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `stage` | string | Yes | Current execution stage (e.g., "strategy_determined", "phase_2_completed") |
| `details` | string | Yes | Human-readable description of progress |
| `phases_completed` | number | No | For implementation agents: phases completed |
| `phases_total` | number | No | For implementation agents: total phases |
| `handoff_path` | string | No | Path to handoff artifact written before context exhaustion (see `handoff-artifact.md`) |

**Purpose**: Enables skill postflight to determine resume point and provide user guidance when
an agent is interrupted before completion.

**DELETE THIS KEY WHEN THE STATUS BECOMES TERMINAL-AND-NOT-`partial`.** Most agents write an
initial `.return-meta.json` carrying `status: "in_progress"` together with a `partial_progress`
stub, then UPDATE that same file in place at the end of the dispatch. Flipping `status` to
`researched`/`planned`/`implemented` without also removing `partial_progress` leaves the two
fields contradicting each other, and the validator FAILS it
(`RETURN_META_SCHEMA_VIOLATION`: "partial_progress is present but status='implemented'").
Setting `partial_progress.stage` to `"complete"` is NOT the fix — the key must be absent, not
re-worded. Either delete the key on the final write, or compose the final object fresh rather
than merging into the initial stub.

### completion_data (optional)

**Type**: object
**Include if**: status is `implemented` (required for successful implementations)

Contains fields needed for task completion processing. Skills extract this data during postflight to update state.json.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `completion_summary` | string | Yes | 1-3 sentence description of what was accomplished |
| `roadmap_items` | array of strings | No | Explicit ROADMAP.md item texts this task addresses (non-meta tasks only) |

**Notes**:
- `completion_summary` is mandatory for all `implemented` status returns
- `roadmap_items` is optional and only relevant for non-meta tasks
- Skills propagate these fields to state.json for use by `/todo` command
- These two fields live exclusively here — never in `.orchestrator-handoff.json` — and are
  written to state.json by exactly one shared function, `skill_propagate_completion_summary`
  in `scripts/skill-base.sh`. On the `/orchestrate` path they are read exclusively via
  `orchestrate-recover-outcome.sh`, regardless of whether a handoff is present for that dispatch.
  See `docs/architecture/handoff-schema.md`'s "Outcome Channels" section for the full rationale.

### comparator (optional)

**Type**: object
**Include if**: the task is a lean4 implementation dispatch AND `--compare` was passed
(`compare_flag == true`). Omitted entirely when `--compare` was not requested — there is no
`"ran": false` "not requested" record; `"ran": false` is reserved for a request that reached
preflight and stopped there without invoking the runner.

Carries the result of the advisory Comparator gate run by `lean-implementation-agent.md`'s
Final Verification Stage (the sole surviving lean4 implementation agent — its retired
`-hard`-suffixed counterpart ran the identical gate before `--hard` moved to `hard_contracts`
contract injection on this same agent) against the snapshot Challenge
and the implemented Solution, scoped to the plan's named theorems. This block is lean-only and
does not alter the pre-existing `verification` block's keys (`verification_passed`,
`sorry_count`, `vacuous_count`, `vacuous_justified_count`, `axiom_count`, `build_passed`).

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `ran` | boolean | Yes | Whether the Comparator runner was actually invoked. `false` means a preflight check stopped the gate before invocation. |
| `verdict` | string | Yes | The verdict value. Any value other than `verified` MUST be surfaced loudly by postflight. |
| `verdict_source` | string | Yes | `runner` or `preflight` — which vocabulary `verdict` is drawn from (see table below). |
| `reason_detail` | string | No | Human-readable detail explaining a non-`verified` verdict. |
| `underlying_verdict` | string | No | Present only when `verdict` is `definition_hole_needs_human`; carries the runner's underlying classification. |
| `theorem_names` | array of strings | Yes | The theorem names checked, read from the Challenge manifest. |
| `permitted_axioms` | array of strings | Yes | The axiom whitelist passed to the runner. |
| `solution_module` | string | No | The derived Solution module path (absent when preflight stopped before derivation). |
| `challenge_commit` | string | No | The Challenge commit recorded in the manifest. |
| `solution_commit` | string | No | The post-implementation `HEAD` commit checked against the Challenge. |
| `runtime_seconds` | number | Yes | Wall-clock elapsed seconds for the Comparator invocation (0 when `ran` is `false`). |

**Verdict vocabularies**:

| Source | Verdicts |
|--------|----------|
| `runner` (from `lean-comparator-run.sh`, unchanged, closed) | `verified`, `statement_mismatch`, `axiom_violation`, `kernel_rejected`, `definition_hole_needs_human`, `comparator_unavailable`, `timeout`, `config_error`, `unclassified_failure` |
| `preflight` (agent-side, run before the runner is invoked) | `challenge_missing`, `challenge_drift`, `solution_module_unresolved`, `solution_module_ambiguous` |

**Notes**:
- The gate is **advisory only**: a `comparator` block, whatever its `verdict`, MUST NOT cause
  `verification_passed` to be set `false`, MUST NOT downgrade `status` to `partial`, and MUST NOT
  block completion. This is a binding constraint restated here so a reader of this schema alone,
  without the design record, still gets it.
- A run where `--compare` was not passed records no `comparator` block at all — see the
  **Include if** line above.
- This section documents a lean-only block. It does not alter the `verification` block's keys.

### vacuous_justifications (optional)

**Type**: array of objects
**Include if**: `lean-implementation-agent.md`'s Final Verification Stage ran
`lean-vacuous-census.sh` and it reported at least one `typed_consumed` site. Omitted entirely
when the census reported zero `typed_consumed` sites — there is no empty-array "nothing to
justify" record, mirroring the `comparator` block's own omit-when-not-applicable convention
documented above.

Carries the per-site evidence for every trivial-bodied declaration the census classified
`typed_consumed`: a type ascription is present (the declaration inhabits a *stated* proposition
rather than introducing one) and at least one reference to the declaration exists elsewhere in
the resolved source roots. This is the NON-BLOCKING class in the census's three-way
classification (`untyped`, `typed_orphan`, and `unclassified` are all BLOCKING and are never
represented here — only the `verification.vacuous_count` key, which already excludes them,
reflects their presence). This block is lean-only and does not alter the pre-existing
`verification` block's keys (`verification_passed`, `sorry_count`, `vacuous_count`,
`vacuous_justified_count`, `axiom_count`, `build_passed`).

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `declaration` | string | Yes | The name of the declaration the census found `typed_consumed`. |
| `file` | string | Yes | Repo-relative path of the file declaring it. |
| `line` | number | Yes | 1-indexed line number of the declaration within `file`. |
| `class` | string | Yes | Always `typed_consumed` in this array — the other three census classes are blocking and never appear here. |
| `proposition` | string | Yes | The type ascription as written (the proposition the trivial body inhabits). |
| `consumers` | array of strings | Yes | Every `file:line` reference the census found to this declaration's name, outside its own defining line. At least one entry, by construction of the `typed_consumed` class. |

**Notes**:
- **Advisory only**: this block, whatever it records, MUST NOT cause `verification_passed` to be
  set `false`, MUST NOT downgrade `status` to `partial`, and MUST NOT block completion — the
  mechanical verdict (typed, and referenced) already settled the disposition; this array is the
  evidence attached to that verdict, never a second gate on top of it. This is a binding
  constraint restated here so a reader of this schema alone, without the design record, still
  gets it.
- A run where the census reported zero `typed_consumed` sites records no `vacuous_justifications`
  block at all — see the **Include if** line above.
- This section documents a lean-only block. It does not alter the `verification` block's keys.

### gate (optional)

**Type**: object
**Include if**: the dispatch carried `gate_flag == true` (i.e. `--gate` was passed to
`/orchestrate`, which forwards it to implement-phase dispatches only). Omitted entirely
otherwise — a run where `--gate` was not passed records no `gate` block at all, and there is no
`"ran": false` "not requested" record; `"ran": false` is reserved for a request that reached the
agent and stopped before the wrapper was invoked.

Carries the result of the advisory intermediate verification tier run by
`books-implementation-agent.md`'s Final Verification Stage (the sole surviving books
implementation agent — its retired `-hard`-suffixed counterpart ran the identical gate before
`--hard` moved to `hard_contracts` contract injection on this same agent, though books declares
no `hard_contracts` block of its own) via `books-gate.sh --json`: the cheap regex layer lint
plus the `Books.Meta` import-closure
check. The tier sits between `lake build` (which invokes neither) and the fail-closed full gate.
This block does not alter the pre-existing `verification` block's keys
(`verification_passed`, `sorry_count`, `vacuous_count`, `vacuous_justified_count`, `axiom_count`, `build_passed`).

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `ran` | boolean | Yes | Whether the wrapper was actually invoked. `false` means the agent stopped before invocation. |
| `layer_lint` | object | Yes | The layer-lint leg (fields below). |
| `books_meta_closure` | object | Yes | The import-closure leg (fields below). |
| `runtime_seconds` | number | Yes | Wall-clock elapsed seconds for the wrapper invocation (0 when `ran` is `false`). |

**`layer_lint` fields**:

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `status` | string | Yes | One of the six values in the vocabulary table below. |
| `package_roots` | array of strings | Yes | The package roots actually linted, derived (never hardcoded) and recorded so a reader knows what was and was not covered. |
| `modules` | number | No | Module count reported by the lint, when it reported one. |
| `imports` | number | No | Import count reported by the lint, when it reported one. |
| `rules_matched` | number | Yes | How many of the real rule set's rules had a file-half matching at least one discovered `.lean` path. |
| `rules_total` | number | Yes | How many rules the real rule set contains. |
| `violations` | array of strings | Yes | The reported violation lines (empty when there are none). |
| `violation_count` | number | Yes | Length of `violations`. |
| `detail` | string | No | Human-readable detail for a non-`pass` status. |

**`layer_lint` status vocabulary** (closed):

| Status | Meaning |
|--------|---------|
| `pass` | The lint ran, matched at least one rule, and reported no violations. |
| `pass_vacuous` | The lint ran and reported no violations, but `rules_matched` is 0 — **nothing was actually checked**. Never collapse this into `pass`: a vacuous pass is the failure mode this tier exists to expose. |
| `violations` | The lint reported one or more violations. |
| `lint_unavailable` | The lint script is not present in the resolved repository root. |
| `rule_set_error` | The rule-set library failed while being sourced (it can `exit 1` during sourcing), so no rule set was available. Distinct from `violations`, which shares the same exit code. |
| `usage_error` | The lint rejected its arguments (for example a named package root that does not exist). |

**`books_meta_closure` fields**:

| Field | Type | Required | Description |
|-------|------|----------|--------------|
| `status` | string | Yes | `pass`, `violations`, or `provider_absent`. |
| `public_import_violations` | array of strings | Yes | Live `.lean` paths carrying a public import of the provider module (empty when there are none). |
| `public_import_violation_count` | number | Yes | Length of `public_import_violations`. |
| `private_import_sites` | number | Yes | Count of files carrying the sanctioned private import form — context, never a violation. |
| `provider_require_lines` | number | Yes | Count of `require` lines in the provider package's lakefile; the invariant is 0. |

**Notes**:
- The gate is **advisory only**: a `gate` block, whatever any of its statuses, MUST NOT cause
  `verification_passed` to be set `false`, MUST NOT downgrade `status` to `partial`, MUST NOT
  fail a dispatch, and MUST NOT block completion. This is a binding constraint restated here so
  a reader of this schema alone, without the design record, still gets it.
- The flag ADDS a cheap intermediate tier. It does not weaken, shortcut or quieten any existing
  gate, every one of which remains fail-closed by design.
- `lint_unavailable` and `provider_absent` are ordinary, expected outcomes in any repository
  without the books tooling. They are recorded, not escalated.
- The wrapper always exits 0 in its advisory role, so an exit code carries no verdict; every
  finding travels in this block's fields.

### memory_candidates (optional)

**Type**: array of objects (0-3 items)
**Include if**: Agent discovered reusable patterns, techniques, or insights during execution

Structured memory candidates emitted by agents for downstream processing. Candidates are stored in state.json task entries; the field has no live consumer today.

Each candidate object:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `content` | string | Yes | Description of the reusable knowledge (~300 tokens max) |
| `category` | string | Yes | One of: `TECHNIQUE`, `PATTERN`, `CONFIG`, `WORKFLOW`, `INSIGHT` |
| `source_artifact` | string | Yes | Path to the artifact that produced this candidate |
| `confidence` | number | Yes | Float 0-1 indicating reusability confidence |
| `suggested_keywords` | array of strings | Yes | Keywords for memory index retrieval |

**Category Definitions**:
- `TECHNIQUE` - A reusable debugging, testing, or problem-solving technique
- `PATTERN` - A code or architecture pattern discovered in the codebase
- `CONFIG` - A configuration discovery (tool settings, flags, options)
- `WORKFLOW` - A workflow or process insight (command sequences, operational patterns)
- `INSIGHT` - A general insight about the project, domain, or tooling

**Confidence Scoring Guidance**:
- >= 0.8: Clearly reusable patterns or configurations with broad applicability
- 0.5-0.8: Potentially useful techniques or workflows, context-dependent
- < 0.5: Speculative insights, may not generalize

**Notes**:
- Agents emit 0-3 candidates per execution; absence is valid behavior
- Skill postflight propagates candidates to state.json task entries with append semantics
- The field has no live consumer; candidates accumulate in state.json task entries
- The field uses `// []` fallback in all jq reads for backward compatibility

### sapience_notes (optional)

**Type**: array of objects (3-8 items) at the **top level** of `.return-meta.json` — a sibling
of `memory_candidates`, never nested under `completion_data`.

**Producer**: the completing implementation agent. **Consumer**: the sapience extension's
postflight write script (`scripts/postflight-sapience-notes.sh`), invoked at the
`[IMPLEMENTING]` -> `[COMPLETED]` transition on both the live and the deferred completion paths.

Each object maps 1:1 onto `sapience-remember.sh`'s own flags:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `subject` | string | Yes | Passed as `--subject`. |
| `value` | string | Yes | Passed as `--value`. |
| `predicate` | string | No | Passed as `--predicate` when present and non-null; script default `"finding is"` otherwise. |
| `ko_type` | string | No | Passed as `--ko-type` when present and non-null; script default `"insight"` otherwise. |
| `confidence` | number | No | Passed as `--confidence` when present and non-null; script default `0.8` otherwise. |
| `source_loc` | string | No | Passed as `--source-loc` when present and non-null. |

**Not interchangeable with `memory_candidates`**: the two fields share an identical shape
convention — an array of small structured objects an agent emits at completion — but target
different stores. `memory_candidates` is written to this repository's local `specs/state.json`
and has no live consumer today. `sapience_notes` is written to the hosted Sapience
vault via a tagged `POST /ingest-kos` call, is scoped to durable, cross-session findings rather
than in-repo reusable patterns, and every write is **permanent and unreviewed** — there is no
delete API on the vault — which is why the array is bounded.

**Notes**:
- Agents emit 3-8 notes per completion; the bound is enforced mechanically at the single write
  site as a pre-write length check — see `postflight-sapience-notes.sh`'s own contract. The floor
  (3) is agent-side guidance only, since there is no content to fabricate when an agent has
  nothing durable to report; the ceiling (8) is mechanical, truncating any excess before any
  write is issued.
- An empty array (zero notes) is a recorded, non-blocking `issue-record.sh` gap
  (`--class "knowledge-capture gap"`), never silent.
- The field uses `// []` fallback in the write script's own read for backward compatibility.

### modified_files (optional)

**Type**: optional `string[]` at the **top level** of `.return-meta.json` — a sibling of
`memory_candidates`, not nested under `completion_data`.

**Include if**: the operation is `implement` (populated by implementation agents). Unused and
absent for `research` and `plan` operations.

**Path form**: entries are **repo-relative** paths, relative to the repository root. This is
load-bearing and must not be left implied: the skill postflight commit pipeline
(`orchestrate-cycle-postflight.sh`, the live batch-engine consumer) passes these entries straight
to `git add`, invoked from the repo root, alongside other repo-relative literals in the same
invocation. Absolute paths are not permitted.

**Remit boundary — cross-repository edits**: a file edited OUTSIDE this repository (for example,
an agent-system source-store edit made while dispatched against a consumer repository) is
explicitly outside this field's remit. Do not list such a path here, repo-relative or absolute —
`modified_files` describes only paths within the repository this dispatch is running against.
Report a cross-repository edit instead in `completion_data.completion_summary` (prose, for a
human reader) or as an `issue-record.sh --class "cross-repo edit"` entry (durable, for the
`issues.jsonl` aggregator), so an operator can commit it by hand in its own repository. This is a
remit statement, not a new enforcement mechanism: `git-commit-scoped.sh`'s own V9
repository-containment gate (see
[Git Staging Scope Contract](../standards/git-staging-scope.md)) independently drops any
out-of-repository entry that reaches it anyway, so a violation of this remit is contained rather
than catastrophic, but it should not be relied upon as the primary mechanism — report it here
instead of depending on that gate to catch it.

**Granularity**: entries are **individual file paths**. Directory prefixes are **not**
permitted.

**Empty behavior**: if no files were touched, write `"modified_files": []` — **never omit the
field**. An empty or absent array is non-fatal: the consumer falls back to staging the fixed
task-directory scope and emits a loud stderr warning. It never escalates to `git add -A`.

**Provenance**: the flattened, deduplicated union of every phase's every objective's
`files_touched` array from that task's progress files. See
[Progress File Schema](progress-file.md) for the `files_touched` field this is summed from, and
[Git Staging Scope Contract](../standards/git-staging-scope.md) for the fullest narrative
description of the staging contract this field drives.

#### How Implementation Agents Populate modified_files

This is the single producer-side procedure every implementation agent follows to arrive at the
`modified_files` value above. It serves both agents that maintain a progress file
(`progress-file.md`) and agents that do not — the four-step shape is the same either way; only
step 2's accumulation site differs.

1. **Track on write** — at the moment of every `Write`/`Edit`, append that file's repo-relative
   path to the current accumulation site immediately. Do not attempt to reconstruct the list from
   memory at the end of a run; by then earlier edits are easy to forget.
2. **Accumulate** — agents with a progress file append the path to the current objective's
   `files_touched` array, additively (never overwriting paths recorded earlier for the same
   objective), per `progress-file.md`. Agents without a progress file keep a single flat list of
   touched paths for the run instead.
3. **Sum** — before writing final metadata, flatten every phase's every `objectives[].files_touched`
   array (or the flat run-list, for agents without a progress file) into one list and de-duplicate
   it.
4. **Emit** — write the deduped list as the top-level `modified_files` field in
   `.return-meta.json`, as a sibling of `memory_candidates`.

**Field constraints** (restated here so an agent following this section alone cannot get them
wrong — see the field specification above for the authoritative statement):
- **Repo-relative**, never absolute.
- **Individual file paths**, never directory prefixes.
- **`[]` when nothing was touched — never omit the field.**
- **Within this repository only** — a cross-repository edit (e.g. an agent-system source-store
  edit made from a consumer-repo dispatch) is outside this field's remit; report it in
  `completion_data.completion_summary` or an `issue-record.sh --class "cross-repo edit"` entry
  instead, never here.

**Paths under the task directory are harmless if listed** — the fixed task-directory scope
already stages `specs/{NNN}_{SLUG}/` regardless. The load-bearing case this procedure exists for
is every repo-tracked file touched **outside** the task directory: those are staged only if this
procedure reports them here.

**Wrapper-only or non-file-editing agents**: emitting `modified_files: []` is correct schema
behavior for an agent whose work does not touch repo-tracked files (for example, a mailbox
triage run that only mutates IMAP/maildir state) — not a defect to be engineered around. Such an
agent has no use for the progress-file/objectives machinery in step 2 and should not adopt it
solely to populate this field.

**Retrospective vs. prospective**: `modified_files` (and the `files_touched` it is summed from)
is **retrospective** — what an agent actually touched, self-reported at implementation time, for
git staging. This is a distinct concept from `state.json`'s `file_scope`, which is
**prospective** — what a task is declared to touch, set at creation time, for lock-overlap
detection. The two are complementary and are never merged or reconciled against each other. See
[State Management Schema](../reference/state-management-schema.md), section "File Scope Field",
for the `file_scope` side of this contrast.

### proposed_file_scope (optional)

**Type**: optional `string[]` at the **top level** of `.return-meta.json` — a sibling of
`modified_files` and `memory_candidates`, not nested under `completion_data`.

**Include if**: the operation is `research` or `implement` and that operation discovered
concrete file targets not already covered by the task's declared `file_scope`. Unused and
absent for `plan` operations. What triggers the field differs by permitted operation:

- `research` — a report discovered concrete file targets not already declared.
- `implement` — `scripts/git-commit-phase.sh`'s own containment check dropped a
  `files_touched` path from a phase commit because that path was not contained in the task's
  declared `file_scope`.

Research agents populate this field when research discovers concrete files the implementation
will need to touch, but which the task's `file_scope` (declared at creation time, per
`docs/reference/standards/multi-task-creation-standard.md` Component 4a's "Unknown-Footprint
Convention") does not yet name. It is a proposal of **additions only** — the consumer
union-merges it into `active_projects[].file_scope` and never removes an existing entry. An
absent, `null`, or empty (`[]`) value is a valid no-op: it means the operation found nothing
beyond what was already declared. This additions-only, never-remove semantics is unchanged by
the operation that populates the field.

**Consumer**: `agent-system/extensions/core/scripts/update-task-status.sh`'s `--file-scope-add`
flag, invoked at research postflight (`operation == postflight && target_status == research`)
and, identically, at implement postflight (`operation == postflight && target_status ==
implement`), the latter via `skill-base.sh`'s `skill_postflight_update()`. Both paths merge
inside that script's one existing single mutex-guarded `state-write.sh` write — see Component
4a's "Unknown-Footprint Convention" subsection (cross-referenced above) for the full
producer/consumer narrative.

For the `implement` operation specifically, a THIRD, mid-dispatch consumer point is
complementary to the end-of-task implement-postflight path above, not a second independent
writer of the field's semantics: the same `--file-scope-add` flag is also accepted on
`operation == preflight && target_status == implement`, letting the dispatched implementer
consume its own `git-commit-phase.sh`-deposited `proposed_file_scope` entry directly, in the
same dispatch, before the task ever reaches postflight:
`bash .claude/scripts/update-task-status.sh preflight <N> implement <session_id> --file-scope-add='["<path>"]'`.
On a task already at `implementing`
this call resolves to the script's own status-no-op branch and performs ONLY the `file_scope`
union-merge — no status, `last_updated`/`session_id`, plan-file, or PHASE 0.5/0.6 gate side
effects ride along. Both the mid-dispatch and the end-of-task paths still merge inside the
same single mutex-guarded `state-write.sh` write per invocation; the field still has only one
write SHAPE (additive union-merge via `--file-scope-add`), never two. This mid-dispatch path
exists because `git-commit-scoped.sh`'s own V10 containment guard reads the task's
currently-declared `file_scope`, so a scoped follow-up commit of the dropped path is itself
vetoed until the widening lands — see `context/standards/git-staging-scope.md`'s site-2
narrative and `agents/general-implementation-agent.md`'s Mechanical follow-up-commit trigger
for the full two-step remedy this consumer point enables.

**Producer, per operation**: consistent with the "Multiple Sequential Writers" section above,
`proposed_file_scope` is producer-owned by whichever process discovers the paths for a given
operation, and MUST survive any later writer's read-modify-write update to this file untouched:

- `research` — produced by the research agent itself, as the original design intended.
- `implement` — produced by `scripts/git-commit-phase.sh` **at drop time**, mid-dispatch,
  **not** by the implementing agent. This reverses the producer direction relative to
  `research` for this one operation: the implementing agent is a *later writer* of its own
  `.return-meta.json` (notably at its own Stage 7 final write), not this field's originator, and
  must carry forward untouched whatever the script already deposited rather than overwriting it
  from a freshly built object.

On the `implement` path, the producer skips the deposit — and never creates the file — when
`.return-meta.json` is absent for the task at drop time: the file's own required fields
(`status`, a correctly shaped `artifacts`) cannot be synthesized by a commit wrapper, and a bare
`{"proposed_file_scope": [...]}` would be schema-invalid against
`scripts/validate-return-meta.sh`. In practice the file already exists by drop time, because
`agents/general-implementation-agent.md`'s Stage 0 mandates creating it before any substantive
work, which necessarily precedes any phase commit.

**`scripts/orchestrator-postflight.sh` deliberately gains no `implement` arm.** That script has
no live caller (its own header comment says so), so an `implement`-path edit there would be
cosmetic only; this is a deliberate omission, not an oversight left behind by this widening.

**Path form**: entries are repo-relative paths, matching `modified_files`'s path convention.

### research_questions (optional)

**Type**: optional `string[]` at the **top level** of `.return-meta.json` — a sibling of
`proposed_file_scope` and `modified_files`.

**Include if**: `status` is `needs_research`. Required and non-empty on that path; absent
otherwise.

`planner-agent` (and, in principle, an extension planner agent) populates this field with a
focused list of the questions a research phase must answer before a plan meeting
`plan-format.md` can be written. It is producer-owned by the planner, consistent with the
"Multiple Sequential Writers" section above.

**Consumer**: `agent-system/extensions/core/scripts/skill-base.sh`'s `skill_postflight_update()`
reads this field off the planner's `.return-meta.json` and forwards it as
`agent-system/extensions/core/scripts/update-task-status.sh --research-questions=<json-array>`,
which persists it to the task's `research_questions` field in `state.json` with
overwrite-on-write (not append) semantics — see
`context/reference/state-management-schema.md`. It is later read back at research-dispatch
build time and joined into a single string passed as `--focus` to
`orchestrate-build-dispatch.sh`.

### next (optional)

**Type**: optional object at the **top level** of `.return-meta.json` — a sibling of
`proposed_file_scope`, `research_questions`, and `modified_files`.

**Include if**: the dispatch's own `phase` is `research`, `plan`, or `revise` (conditioned on
phase, never on `status`) and the agent has a genuine route verdict to propose. A `revise`-phase
dispatch (`reviser-agent`) carries a plan-round verdict, matching `validate-return-meta.sh`
Check 7's normalization of `delegation_path[1] == "revise"` to the plan-round phase. Absent
means no verdict was proposed — every existing consumer behaves exactly as it does today when
this key is missing.

**Shape**: `{verdict, rationale, evidence[], condition?, question?, children?}` — see
`context/contracts/route-verdict.md` for the full per-field definition, the two closed verdict
sets (five research-round values, six plan-round values), and the `hold_until` condition
vocabulary. `condition` is required when and only when `verdict` is `hold_until`. `question`
(string) is documented-optional, permitted only when `verdict` is `probe` — see "The probe
question field" subsection. `children` (array of `{title, description, task_type?, effort?}`
objects) is documented-optional, permitted only when `verdict` is `divide` — see "The divide
children field" subsection. `scripts/lib/route-verdict-vocabulary.sh` is the sole executable
anchor for both sets, the wrong-set predicate, and both shape checks
(`route_verdict_hold_condition_shape_ok`, `route_verdict_children_shape_ok`); no consumer holds
a private copy.

**Producer**: any research or plan agent (`general-research-agent`, `planner-agent`,
`reviser-agent`, and, in principle, an extension-specific research or plan agent) that has
evaluated its own round and reached a verdict. Plan-round emission is wired (`planner-agent`,
`reviser-agent`).

**Consumer chain**, modeled step for step on `research_questions`' own producer/consumer chain
above: `agent-system/extensions/core/scripts/skill-base.sh`'s `skill_postflight_update()` reads
`next` off the agent's `.return-meta.json` and forwards it as
`agent-system/extensions/core/scripts/update-task-status.sh --route-verdict=<json-object>`,
restricted to `operation==postflight`, which validates it against the Phase 2 vocabulary library
and persists it to the task's own `route_verdict` (overwritten) and `route_verdict_history`
(appended, trimmed to the last 10 entries) fields in `specs/state.json` — see
`context/reference/state-management-schema.md`'s Route Verdict Field section.
`scripts/orchestrate-cycle-plan.sh`'s `apply_route_verdict_policy()` then acts on the landed
value: every verdict in both sets has a named accept-or-refuse arm.

### landing_target (optional)

**Type**: optional object at the **top level** of `.return-meta.json` — a sibling of
`proposed_file_scope`.

**Include if**: `status` is `researched`. Required on that path per
`context/standards/task-creation-standard.md`'s Research-Phase Completion Contract; absent for
every other `status` value.

| Field | Type | Description |
|-------|------|-------------|
| `resolved` | boolean | `true` when a landing target was named; `false` for a located obstruction. |
| `kind` | string or `null` | One of the four admissible kinds `context/standards/task-creation-standard.md`'s Definition section names, or `null` when `resolved` is `false`. |
| `target` | string or `null` | The target's path or description, or `null` when `resolved` is `false`. |
| `obstruction` | object or `null` | Required (non-`null`) when `resolved` is `false`; carries the located obstruction's content per that same standard's Located Obstruction subsection — what was sought, which candidate destinations were examined and why each was rejected, what would resolve the obstruction, and who or what would resolve it. `null` when `resolved` is `true`. |

A located obstruction (`resolved: false`) is a **complete** research outcome: `status` stays
`researched`, never `partial`, `blocked`, or `failed` — explicitly analogous to
`needs_research`, already a complete non-failure planner outcome in the same status vocabulary.

**Consumer**: the planner reads this field to plan toward the named target, or to plan the work
that would resolve a located obstruction. `stranded_research_task_detector` is this field's
retrospective consumer, by its durable slug — a periodic check over the backlog for a
`[RESEARCHED]` task carrying no declared landing target.

### claim_invalidations (optional)

**Type**: optional array of objects at the **top level** of `.return-meta.json` — a sibling of
`proposed_file_scope` and `memory_candidates`, never nested under `completion_data`.

**Include if**: this dispatch machine-checked a refutation or closed a question by supersession.
Absent in every other case — this is not a routine field, in the same sense `user_decision`'s
section states for itself just below.

Each entry carries four keys:

| Field | Type | Description |
|-------|------|-------------|
| `declaration_names` | `string[]` | The sharp, grep-able keys the sweep below matches on |
| `kind` | string | `"refutation"` or `"supersession"` |
| `claim` | string | One sentence stating what was falsified or closed |
| `evidence_path` | string | Repo-relative path to the probe or artifact substantiating it — the key name deliberately matches `issue-log.md`'s field of the same name |

**False-negative posture, stated plainly**: the field's consumer (below) matches declaration
names literally — word-boundary, case-sensitive — against other tasks' `title`/`description`. It
will miss a refutation referenced only by paraphrase, and an entry whose `declaration_names`
array is empty surfaces nothing. This is a deliberate precision-over-recall trade, not an
oversight: see the consumer's own header for the same statement.

**Consumer**: `agent-system/extensions/core/scripts/sweep-invalidated-claims.sh`, a read-only,
advisory-only matcher. **No call site invokes it yet** — the integration point is
`scripts/orchestrate-cycle-postflight.sh`, deliberately deferred as its own follow-up task rather
than wired here (see that script's own header for the full rationale). A reader of this spec
should not mistake the field for a live, already-acted-on signal.

**Producer ownership**: consistent with the "Multiple Sequential Writers" section above,
`claim_invalidations` is producer-owned by the research agent that populates it, and MUST survive
any later writer's read-modify-write update to this file untouched.

### state_claim_reads (optional)

**Type**: optional array of objects at the **top level** of `.return-meta.json` — a sibling of
`proposed_file_scope` and `memory_candidates`, never nested under `completion_data`.

**Include if**: this dispatch's own report or return text asserts something about the *content*
of a shared mutable file (most concretely `specs/state.json`, but the shape is generic, not
hardcoded to that one path). Absent otherwise — zero entries is the unremarkable default, and
this is not a new per-turn discipline: an agent that never makes such a claim never populates
this field.

Each entry carries four keys:

| Field | Type | Description |
|-------|------|-------------|
| `path` | string | Repo-relative path to the file the claim is about |
| `read_mtime` | integer | Epoch mtime of `path` at the moment of the read the `claim` rests on, captured via the portable idiom `stat -c %Y "$path" 2>/dev/null \|\| stat -f %m "$path" 2>/dev/null \|\| echo 0` |
| `read_at` | string | ISO8601 companion timestamp; human-readable only, not load-bearing for the comparison |
| `claim` | string | The one-sentence assertion this read is evidence for, so a downstream warning can quote it directly — mirrors `claim_invalidations.claim`'s role |

**Consumer**: `agent-system/extensions/core/scripts/skill-base.sh`'s `skill_read_metadata`,
which compares every entry whose `path` resolves to `specs/state.json` against that file's live
mtime and emits a non-blocking `STATE_CLAIM_STALE` warning plus defect record when the live file
is newer than `read_mtime`. An entry naming any other `path` is carried through unexamined — the
mechanical comparator is scoped to `specs/state.json` only; see
`context/contracts/state-claim-freshness.md` for the full comparator contract and the
complementary lead-side rule (a `state_claim_reads` entry, or its absence, is evidence of what
the agent believed at read time, never a guarantee about current state).

**Producer ownership**: consistent with the "Multiple Sequential Writers" section above,
`state_claim_reads` is producer-owned by the dispatched agent that populates it, and MUST survive
any later writer's read-modify-write update to this file untouched.

### user_decision (optional)

**Type**: object at the **top level** of `.return-meta.json` — a sibling of `modified_files` and
`memory_candidates`, not nested under `completion_data`.

**Include if**: the agent hit a choice that genuinely requires the user's judgment (a preference
the artifacts cannot infer, an external cost or risk the user must accept, or an ambiguity
research cannot resolve). Absent in every other case — this is not a routine field.

Shape: `{question, options: [...], recommended, blocking: true|false, obligation}` (`obligation`
optional, required for a ROUTE decision). See
`context/standards/user-decision-contract.md` for the full contract — when to set it, when NOT
to, the blocking/non-blocking distinction, and how postflight relays it as an `ask_user` verdict.
This subsection does not restate that contract. For the git-push-consent specialization of this
field (always `blocking: true`, a dispatched agent that cannot call `AskUserQuestion`), see
`context/standards/push-consent-relay.md`.

**Producer ownership**: consistent with the "Multiple Sequential Writers" section above,
`user_decision` is producer-owned by the agent that sets it, and MUST survive any later writer's
read-modify-write update to this file untouched.

### errors (optional)

**Type**: array of objects
**Include if**: status is `partial`, `failed`, or `blocked`

Each error object:

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `type` | string | Yes | Error category |
| `message` | string | Yes | Human-readable error message |
| `recoverable` | boolean | Yes | Whether retry may succeed |
| `recommendation` | string | Yes | How to fix or proceed |

**Relation to `issues.jsonl`**: **MIRROR** (see `context/formats/issue-log.md`'s relation table).
`errors[]` keeps its current shape, its four required fields above, its per-dispatch-overwritten
lifetime, and its structural consumers unchanged — this is not a semantic change to this field.
Every call site that builds an `errors[]` entry should also call `scripts/issue-record.sh` with
the same `message`/`recommendation` content, so the detail survives the next dispatch's overwrite
of this file without `errors[]` itself changing at all.

### issue_log_contribution (optional)

**Type**: integer (nested under `metadata.issue_log_contribution`)
**Include if**: the dispatch wants to attest its own issue-log recording activity for this phase

A count of `issues.jsonl` entries this dispatch recorded via `scripts/issue-record.sh` during
this phase. `0` is a valid, meaningful value — it asserts "considered recording, found genuinely
nothing worth recording" (the attestation `context/contracts/phase-closure.md`'s "Record issues
and wins during the phase" section now requires as a MUST for every dispatch kind), which is
distinct from the field's absence (the dispatch never attempted the attestation at all). This
field is **advisory observability only, never a gate** — nothing refuses a dispatch for omitting
it, and nothing blocks on its value. See the `errors[]` field's **MIRROR** note just above for
the same overwrite-survival rationale: `.return-meta.json` is overwritten on every dispatch,
while `issues.jsonl` is append-only, so this field is a per-dispatch pointer into that durable
log, not a substitute for it.

## Agent Instructions

### Writing Metadata

At the end of execution, agents MUST:

1. Create the metadata file:
```bash
mkdir -p "specs/${padded_num}_${task_slug}"
```

2. Write the JSON:
```json
// Write to specs/{NNN}_{SLUG}/.return-meta.json
{
  "status": "researched",
  "artifacts": [...],
  "metadata": {...}
}
```

3. Return a brief summary (NOT JSON) to the console:
```
Research completed for task {N}:
- Found 5 relevant implementation patterns
- Identified configuration strategy using modular approach
- Created report at specs/001_setup_lsp_config/reports/01_lsp-config-research.md
```

### Reading Metadata (Skill Postflight)

Skills read the metadata file during postflight:

```bash
# Read metadata file
metadata_file="specs/${padded_num}_${task_slug}/.return-meta.json"
if [ -f "$metadata_file" ]; then
    status=$(jq -r '.status' "$metadata_file")
    artifact_path=$(jq -r '.artifacts[0].path' "$metadata_file")
    artifact_summary=$(jq -r '.artifacts[0].summary' "$metadata_file")
fi
```

### Cleanup

After postflight, delete the metadata file:

```bash
rm -f "specs/${padded_num}_${task_slug}/.return-meta.json"
```

## Examples

### Research Success

```json
{
  "status": "researched",
  "artifacts": [
    {
      "type": "report",
      "path": "specs/001_setup_lsp_config/reports/01_lsp-config-research.md",
      "summary": "Research report with 5 plugin patterns and configuration strategy"
    }
  ],
  "next_steps": "Run /orchestrate 1 to create implementation plan",
  "proposed_file_scope": [
    "lua/neotex/plugins/lsp/servers/example-server.lua"
  ],
  "landing_target": {
    "resolved": true,
    "kind": "library-module",
    "target": "lua/neotex/plugins/lsp/servers/example-server.lua",
    "obstruction": null
  },
  "metadata": {
    "session_id": "sess_1736700000_abc123",
    "agent_type": "general-research-agent",
    "duration_seconds": 180,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "research", "general-research-agent"],
    "findings_count": 5
  }
}
```

### Implementation Success (Non-Meta)

```json
{
  "status": "implemented",
  "artifacts": [
    {
      "type": "implementation",
      "path": "src/config/server-setup.ext",
      "summary": "Server configuration with 4 integrations"
    },
    {
      "type": "summary",
      "path": "specs/1_setup_lsp_config/summaries/01_lsp-config-summary.md",
      "summary": "Implementation summary with verification results"
    }
  ],
  "completion_data": {
    "completion_summary": "Configured 4 server integrations with automated installation. Implemented keybindings for common actions.",
    "roadmap_items": ["Configure server integrations"]
  },
  "memory_candidates": [
    {
      "content": "When configuring multiple server integrations, use a shared base config table and merge per-server overrides with vim.tbl_deep_extend. This avoids duplication and makes adding new servers trivial.",
      "category": "PATTERN",
      "source_artifact": "specs/001_setup_lsp_config/summaries/01_lsp-config-summary.md",
      "confidence": 0.85,
      "suggested_keywords": ["lsp", "server-config", "vim.tbl_deep_extend", "merge"]
    }
  ],
  "modified_files": [
    "src/config/server-setup.ext",
    "src/config/keybindings.ext"
  ],
  "next_steps": "Review implementation and verify with the project's own test suite",
  "metadata": {
    "session_id": "sess_1736700000_def456",
    "agent_type": "general-implementation-agent",
    "duration_seconds": 3600,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "implement", "general-implementation-agent"],
    "phases_completed": 4,
    "phases_total": 4
  }
}
```

### Early Metadata (In Progress)

Written at Stage 0, before substantive work begins:

```json
{
  "status": "in_progress",
  "started_at": "2026-01-28T10:30:00Z",
  "artifacts": [],
  "partial_progress": {
    "stage": "initializing",
    "details": "Agent started, parsing delegation context"
  },
  "metadata": {
    "session_id": "sess_1736700000_abc123",
    "agent_type": "general-research-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "research", "general-research-agent"]
  }
}
```

### Planning Success

Written by planner-agent after successful plan creation:

```json
{
  "status": "planned",
  "artifacts": [
    {
      "type": "plan",
      "path": "specs/001_setup_lsp_config/plans/01_lsp-config-plan.md",
      "summary": "Implementation plan with 4 phases and dependency analysis"
    }
  ],
  "next_steps": "Run /orchestrate 1 to execute the plan",
  "metadata": {
    "session_id": "sess_1736700000_abc123",
    "agent_type": "planner-agent",
    "duration_seconds": 240,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "plan", "planner-agent"]
  }
}
```

### Implementation Partial

Written when implementation is interrupted or fails mid-execution:

```json
{
  "status": "partial",
  "artifacts": [
    {
      "type": "summary",
      "path": "specs/001_setup_lsp_config/summaries/01_lsp-config-summary.md",
      "summary": "Partial implementation summary with 2 of 4 phases completed"
    }
  ],
  "partial_progress": {
    "stage": "phase_2_completed",
    "details": "Phases 1-2 completed, phase 3 failed due to build error",
    "phases_completed": 2,
    "phases_total": 4
  },
  "errors": [
    {
      "type": "execution",
      "message": "Build failed: missing dependency in configuration",
      "recoverable": true,
      "recommendation": "Install dependency and resume the implement dispatch via /orchestrate 1 --implement (phase 3)"
    }
  ],
  "metadata": {
    "session_id": "sess_1736700000_ghi789",
    "agent_type": "general-implementation-agent",
    "duration_seconds": 1800,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "implement", "general-implementation-agent"],
    "phases_completed": 2,
    "phases_total": 4
  }
}
```

For other scenarios (meta tasks, blocked), combine the schema fields above.

**Note**: The file-based metadata format supersedes the earlier console-based `subagent-return.md` pattern. See that file for historical context only.

## Related Documentation

- `.opencode/context/formats/subagent-return.md` - Original console-based format
- `.opencode/context/patterns/postflight-control.md` - Marker file protocol
- `.opencode/context/patterns/file-metadata-exchange.md` - File I/O patterns
- `.opencode/context/patterns/early-metadata-pattern.md` - Early metadata creation pattern
- `.opencode/rules/state-management.md` - State update patterns
- `.opencode/rules/error-handling.md` - Error types including mcp_abort_error and delegation_interrupted
