# Disposition: Migration of Mis-Sited Agent-System Tasks

This record carries the cross-reference chain for this task's own number. The migration this
task's description directs was already executed, in full, through independently-numbered
records before this task reached implementation. This record exists so a future reader who
lands on this task's number finds the chain to where the work actually went, rather than
re-deriving it or re-performing a migration that would duplicate already-existing records.

## 1. Finding: the migration completed outside this task's own lifecycle

Each of the twelve BimodalLogic candidate records this task's description named (the seven
originally listed, the three leaked in afterward, and the two assessed-but-not-migrated cases)
was moved, retired, or correctly excluded through records filed under this repository's own
numbering, independent of this task's number. This task's own number tracks the migration; it
does not carry the migrated work itself.

## 2. Mapping: BimodalLogic original to this repository's counterpart

Re-derived against this repository's `specs/state.json` and `specs/archive/` on 2026-12-01
(this phase's own re-derivation date):

| BimodalLogic original (`project_name`) | Counterpart here | Status re-derived 2026-12-01 |
|---|---|---|
| `formal_logic_implement_routing_lean_capable_agent` | `529` | active, `not_started` (own future lifecycle) |
| `agent_system_context_extensions_cslib_survey` | `530` | active, `not_started` (own future lifecycle) |
| `lake_build_guard_stale_replay_env_lean_file` | `533` | active, `not_started` (own future lifecycle) |
| `roadmap_integration_regenerate_silent_abort` | `532` | archived at `specs/archive/532_roadmap_integration_regenerate_silent_abort` |
| `postflight_detail_free_blocking_partial_issue_entry` | `534` | archived at `specs/archive/534_postflight_detail_free_blocking_partial_issue_entry` |
| `phase_commit_drops_own_plan_artifact` | `535` | archived at `specs/archive/535_phase_commit_drops_own_plan_artifact` |
| `bounded_block_edit_index_and_assert` | `538` | archived at `specs/archive/538_bounded_block_edit_index_and_assert` |
| `conclusion_stage_drops_null_resolution_entries` (the transplant-and-abandon case) | `562` | archived at `specs/archive/562_conclusion_stage_drops_null_resolution_entries` |

Re-derived read-only against BimodalLogic's own `specs/state.json` on 2026-12-01, resolving by
`project_name` slug rather than by number (BimodalLogic reuses numbers after archival, so a
number lookup would resolve to an unrelated later task there): none of the twelve candidate
`project_name` slugs (`formal_logic_implement_routing_lean_capable_agent`,
`agent_system_context_extensions_cslib_survey`, `roadmap_integration_regenerate_silent_abort`,
`conclusion_stage_drops_null_resolution_entries`, `lake_build_guard_stale_replay_env_lean_file`,
`lean_challenge_snapshot_chunk_and_unicode_defects`, `plan_format_blocked_gate_and_status_ownership`,
`postflight_detail_free_blocking_partial_issue_entry`, `jq_rewrite_reserializes_json_record_files`,
`refuted_predicted_reason_recording`, `phase_commit_drops_own_plan_artifact`,
`bounded_block_edit_index_and_assert`) is present in BimodalLogic's `active_projects`. Each
reached a terminal disposition there (abandoned with a durable pointer, or completed directly),
consistent with this task's description and the research artifact that preceded this plan.

The two slugs missing from the eight-row table above —
`lean_challenge_snapshot_chunk_and_unicode_defects` and
`plan_format_blocked_gate_and_status_ownership` — together with
`jq_rewrite_reserializes_json_record_files`, `refuted_predicted_reason_recording`, and
`bounded_block_edit_index_and_assert`, were migrated as part of the same effort; this
repository's eight counterpart numbers above are the complete set of records this task's own
disposition depends on, and the remaining migrated slugs' counterparts are not independently
re-verified by this record beyond the BimodalLogic-side terminal check above, since this task's
own acceptance criteria are discharged by the eight-row table, not by every migrated slug
individually.

## 3. Durable anchor: the procedure document

The procedure this migration followed, and the procedure a future cross-repo migration should
follow, is documented at
`agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` (159 lines before
this task's own Phase 2 addition). That file, not this record, is the durable anchor a future
reader should consult for the mechanism; this record is the anchor for the outcome.

## 4. The duplicate-transplant fail-safe outcome

BimodalLogic's `conclusion_stage_drops_null_resolution_entries` (migrated here as `562`)
duplicated this repository's own `null_resolution_entries_unreachable_by_conclusion_stage`
(archived here at `specs/archive/373_null_resolution_entries_unreachable_by_conclusion_stage`).
The absorbing record (`373`) was already terminal (archived at an implemented disposition) by
the time the migration ran, so amendment of its description was correctly withheld per the
procedure document's own fail-safe for that case, and the migrated duplicate (`562`) was instead
kept open and closed on its own remaining item rather than abandoned outright.

`specs/archive/562_conclusion_stage_drops_null_resolution_entries/records/01_settled-disposition.md`
was read directly during this task's planning phase and again confirmed present during this
implementation phase. It corroborates the fail-safe outcome on every point: the original
null-`resolution` defect fixed and verified live in both the core-extension source store and the
deployed mirror; transplant item (i) — an independent second reproduction including one
`costly`-severity entry — re-derived fresh against
`specs/436_orient_command_with_scout_agent_retire_review/issues.jsonl` (12 entries, 1 `costly` /
8 `minor` issues, `implicit_open_count: 9`, 7 proposals, 3 wins); and transplant item (ii) — the
live `suggested_channel` disagreement — resolved by an explicit null-handling clause added to
both `context/contracts/conclusion-stage.md`'s Hint-Versus-Decision Rule section and
`context/formats/issue-log.md`'s `suggested_channel` field row.

## 5. Figures re-derived in this phase (2026-12-01)

All figures below were re-derived directly against live state during this implementation phase,
not carried forward from the research or plan artifacts without re-checking:

- `529`, `530`, `533` confirmed `active`, `not_started` in `specs/state.json`.
- `532`, `534`, `535`, `538`, `562`, and `391` (the dependency this plan names as
  archived/terminal) confirmed present as populated directories under `specs/archive/`, each
  carrying a full lifecycle set (`plans/`, `reports/`, `summaries/`, `handoffs/`, `progress/`,
  `issues.jsonl`, `metrics.jsonl`); `562` additionally carries `records/`.
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` confirmed present,
  159 lines, immediately before this task's Phase 2 edit.
- `specs/state.json`'s `active_projects` array confirmed to hold 113 entries with 113 distinct
  `project_number` values — no duplicates. `next_project_number` read as `752`, with the highest
  active `project_number` at `751` — consistent (this task allocates nothing, so this value is
  recorded for the audit trail, not advanced).
- All twelve BimodalLogic candidate `project_name` slugs confirmed absent from that repository's
  own `active_projects`, resolved by slug rather than by number, read directly from
  `/home/benjamin/Projects/BimodalLogic/specs/state.json` on 2026-12-01.

## 6. Three migrated records that remain this task's own future work, not this task's

`529` (`formal_logic_implement_routing_lean_capable_agent`), `530`
(`agent_system_context_extensions_cslib_survey`), and `533`
(`lake_build_guard_stale_replay_env_lean_file`) are legitimately `not_started` and own their own
future lifecycles independently of this task. This task does not advance them, and their
continued `not_started` status is not a defect of this migration — it is the expected state for
work that has been correctly filed but not yet dispatched.

## 7. Conclusion

The migration goal this task's description sets out is achieved. This record, together with the
eight counterpart records above, the procedure document, and the terminal BimodalLogic
dispositions, is the complete cross-reference chain. No further migration step is owed under
this task's number.
