# Disposition: Migration of the Mis-Sited Agent-System Task Delta

This record carries the cross-reference chain for this task's own number. The per-record ruling
pass this task's description calls for (`=== PHASE 1 ===`) had, by the time this record was
written, already run to completion outside this task's own lifecycle, through a wholesale
migration batch and several smaller individual migrations and in-place completions. This record
names the full chain so a future reader who lands on this task's number finds where every
candidate record went, rather than re-deriving the mapping or re-performing a migration that
would duplicate records that already exist.

This record is REMEDIATION, not PREVENTION. It clears an accumulated backlog and does nothing to
stop the next one. Prevention of the authoring hole that files these records into the wrong
repository is owned by `agent_system_task_siting_and_target_root` (nvim #391); prevention of the
conclusion stage's own channel-(b) filing site, including its meta-builder audit step, is owned by
that same record together with `conclusion_channels_become_evidence_only` (nvim #402). Both are
cross-referenced here, not re-decided. nvim #391 and `cross_repo_source_store_gate_blindness`
(nvim #401) are both `[COMPLETED]` as of this record's writing — a materially changed precondition
from this task's own description, which assumed both were open — and that closure is why no
mixed-scope record below was left pending on #401's question. nvim #457
`repo_specific_content_in_shared_source_store` — the converse defect, repo-specific content
leaking INTO the shared store, cross-referenced by this task's description without being absorbed
— is also `[COMPLETED]`, re-confirmed directly rather than inherited.

## 1. Finding: the ruling pass completed outside this task's own lifecycle

Re-derived fresh against both repositories' live `specs/state.json`/`specs/archive/state.json` at
implementation time (not inherited from this task's research report, which measured the same
thing three weeks earlier): every one of the 58 distinct BimodalLogic record numbers this task's
description, its two amendments, and its own research report name is now terminal in BimodalLogic
— `abandoned` with a durable pointer, or `completed` directly. Querying BimodalLogic's live
`active_projects` for `task_type == "meta"` returns exactly one record (`#993
declare_integration_branch_admission_gate`), already `completed` and declaring only
BimodalLogic-local paths — not mis-sited. Zero non-terminal, `agent-system/**`-scoped `meta`
records remain in BimodalLogic.

**Re-derived count correction**: this task's own research report cited "44 distinct numbers."
Re-counted here: the description names 47 distinct numbers (the original 32-record delta,
including #835 and #858; the predecessor record nvim #390's own eight: 730, 741, 752, 753, 767,
768, 769, 770; and the 2026-11-05 amendment's seven new numbers: 863, 882, 883, 885, 886, 887,
888). The report's own further additions (891, 892, 904, and the eight individually-migrated
numbers 912-914 and 919-923) bring the total named-and-checked set to 58. All 58 are accounted for
below; the report's "44" is superseded by this 47/58 figure.

## 2. Mapping, by disposition class

### 2a. Migrated in the 2026-11-08 wholesale batch (35 records)

Every migrated nvim counterpart carries a `migrated_from: {repo: "BimodalLogic", project_number,
migrated: "2026-11-08", ...}` block, re-derived by a direct `jq` join across this repository's
`specs/state.json` and `specs/archive/state.json` rather than inherited from the report's table:

| BimodalLogic original | Counterpart here | Status re-derived at implementation time |
|---|---|---|
| 729 `state_json_title_fields_for_todo_readability` | 528 | archived, `completed` |
| 730 `formal_logic_implement_routing_lean_capable_agent` | 529 | active, `not_started` (own future lifecycle) |
| 741 `agent_system_context_extensions_cslib_survey` | 530 | active, `not_started` (own future lifecycle) |
| 751 `file_scope_declaration_hygiene_remediation` | 531 | archived, `completed` |
| 752 `roadmap_integration_regenerate_silent_abort` | 532 | archived, `completed` |
| 767 `lake_build_guard_stale_replay_env_lean_file` | 533 | active, `not_started` (own future lifecycle) |
| 770 `postflight_detail_free_blocking_partial_issue_entry` | 534 | archived, `completed` |
| 777 `phase_commit_drops_own_plan_artifact` | 535 | archived, `completed`; `non_source_scope_dropped: []` |
| 779 `source_store_commit_and_registration_review` | 536 | active, `not_started` (own future lifecycle) |
| 780 `plan_compliance_spotcheck_probe_scope` | 537 | archived, `completed` |
| 783 `bounded_block_edit_index_and_assert` | 538 | archived, `completed`; `non_source_scope_dropped: []` |
| 813 `lean_plan_challenge_block_authoring_contract` | 539 | active, `completed` |
| 814 `lean_decide_authoring_and_probe_guard_facts` | 540 | active, `not_started`; `non_source_scope_dropped: ["scripts/README.md"]` (the one genuine mixed-scope record of the five — see 2d) |
| 816 `snapshot_artifacts_contaminate_phase_commits` | 541 | archived, `completed`; `non_source_scope_dropped: []` |
| 822 `bounded_waiter_detach_form_pid_fidelity` | 542 | active, `not_started` (own future lifecycle) |
| 823 `stall_reprompt_distrust_inherited_error_count` | 543 | archived, `completed` |
| 824 `fixture_dependent_challenge_statement_pinning` | 544 | active, `not_started` (own future lifecycle) |
| 825 `validate_artifact_argument_order_fault` | 545 | active, `completed` |
| 826 `literature_search_zero_result_degraded_contract` | 546 | active, `not_started` — see Section 4, the one fold this phase executed |
| 834 `orchestrate_aux_carrier_and_implement_readmission` | 547 | archived, `completed` |
| 839 `plan_contingency_file_scope_and_containment_drop` | 548 | active, `not_started` (own future lifecycle) |
| 840 `lean_unusedarguments_narrow_remedy_route` | 549 | archived, `completed` |
| 841 `lean_lsp_index_state_probe_and_evidence_tier` | 550 | active, `not_started` (own future lifecycle) |
| 842 `orchestrate_stale_handoff_recurrence_and_missing_defect_record` | 551 | archived, `completed` |
| 843 `bounded_waiter_lint_beyond_rule_two` | 552 | active, `not_started` (own future lifecycle) |
| 845 `git_commit_scoped_gate_refusal_diagnostic` | 553 | active, `not_started` (own future lifecycle) |
| 847 `file_scope_external_source_store_containment` | 554 | archived, `completed` |
| 848 `test_sweep_external_source_store_failures` | 555 | archived, `completed` |
| 857 `validate_handoff_crash_and_blockers_shape` | 556 | active, `completed` — see Section 5, the #556/#472 spot-check |
| 863 `half_line_test_context_note` | 557 | archived, `completed` |
| 882 `conclusion_stage_filing_handoff_phrasing` | 558 | archived, `completed` |
| 883 `backlog_audit_duplicate_predicate_component7` | 559 | active, `not_started` (own future lifecycle) |
| 891 `nvim_deploy_standing_verify_findings` | 560 | archived, `completed` |
| 892 `bounded_waiter_load_sizing_and_output_capture` | 561 | active, `not_started` (own future lifecycle) |
| 753 `conclusion_stage_drops_null_resolution_entries` (transplant-then-abandon case) | 562 | archived, `completed` |

A `not_started` counterpart above is not a defect of this migration; it is the expected state for
work correctly filed but not yet dispatched, and owning its own future lifecycle independently of
this task (same finding nvim #390's own disposition record makes for its three analogous entries).

### 2b. Migrated individually afterward, by slug, 2026-11-09/11 (8 records)

Filed in BimodalLogic after the 2026-11-08 batch, each abandoned there with a "WHERE THE WORK
WENT" footer naming this repository and this record's own `project_name` slug as the anchor
(numbers are not durable across the two repositories' independent spaces). None of the eight
nvim counterparts carries a `migrated_from` block — re-confirmed directly, not inherited — which
is itself the documentation gap Phase 3 closes (see Section 6).

| BimodalLogic original | Counterpart here (resolved by slug) | Status |
|---|---|---|
| 912 `coupled_generated_surfaces_in_plan_authoring` | 597 | active, `completed` |
| 913 `v10_containment_remedy_for_coupled_pair_paths` | 598 | active, `not_started` (own future lifecycle) |
| 914 `batch_gate_deferral_narrowing_for_project_sources` | 599 | active, `completed` |
| 919 `dispatch_starting_position_reverification` | 592 | active, `completed` |
| 920 `pinned_lean_challenge_signature_measurement` | 593 | active, `not_started` (own future lifecycle) |
| 921 `symmetric_pair_phase_sizing_and_iteration` | 594 | active, `not_started` (own future lifecycle) |
| 922 `goal_polarity_conditional_decision_gate` | 595 | active, `not_started` (own future lifecycle) |
| 923 `generated_file_scope_vs_readonly_risk` | 596 | active, `not_started` (own future lifecycle) |

### 2c. Completed in place — the procedure document's own "Already complete" class (8 records)

A BimodalLogic-dispatched implementation agent reached across the absolute filesystem path into
`/home/benjamin/.config/nvim/agent-system/**`, edited and committed there directly, and closed its
own BimodalLogic record `completed` rather than relocating it. This is
`cross-repo-task-migration.md`'s own named non-movable class ("Already complete. ... The work is
done; only its siting was ever wrong"), previously undemonstrated in this task's description and
now observed in practice. No nvim counterpart exists for these eight, by design — there is nothing
to migrate.

| BimodalLogic original | Status | Evidence the work actually landed here |
|---|---|---|
| 768 `lean_challenge_snapshot_chunk_and_unicode_defects` | `completed` | no separate verification performed beyond the terminal-status check; covered by nvim #390's own disposition record, which names this slug among its eight |
| 769 `plan_format_blocked_gate_and_status_ownership` | `completed` | same as above |
| 772 `jq_rewrite_reserializes_json_record_files` | `completed` | same class; also the record this task's own description's Group B originally mis-filed as "mixed" (see Section 3) |
| 774 `refuted_predicted_reason_recording` | `completed` | same class |
| 785 `lean_plan_gate_collision_authoring_guidance` | `completed` | same class |
| 810 `agent_system_batch_defect_group` | `completed` | same class |
| 827 `plan_self_consistency_and_artifact_existence` | `completed` | same class |
| 904 `proof_wanted_trust_surface_and_external_library_dependency_assessment` | `completed` | re-verified directly at implementation time: its declared target file `context/project/lean4/patterns/external-library-dependency-assessment.md` exists in this repository's source store at `agent-system/extensions/lean/context/project/lean4/patterns/external-library-dependency-assessment.md`, and is listed as a context pointer in this repository's own `.claude/CLAUDE.md` (line 403 at implementation time) |

### 2d. Explicitly ruled and executed ahead of the batch, by the task description's own amendments (6 records)

| BimodalLogic original | Ruling | Counterpart / outcome | Status |
|---|---|---|---|
| 835 `plan_format_baseline_relative_gate_criteria` | fold (2026-11-04) | folded into nvim #452 `baseline_relative_gate_criteria` under a "FOLDED IN 2026-11-04" heading | nvim #452 `completed` |
| 858 `state_write_audit_verdict_argv_overflow` | abandon-as-covered (2026-11-05) | covered by nvim #475 `audit_evidence_gate_internal_argjson_spill_bypass` | nvim #475 `completed` — **correction to this task's own description**: its "TWO TOOLING CONSTRAINTS" paragraph calls this defect "nvim #858"; 858 is the BimodalLogic number, the record here is #475 |
| 885 `per_phase_generated_surface_gates_and_batch_defer` | fold (2026-11-05) | folded into nvim #449 `hoist_batch_gate_deferral_directive`, transplanting its citations and status.typ drift measurement first | nvim #449 `completed` |
| 886 `research_phase_doc_sync_companion_surface` | move (2026-11-05) | moved to nvim #502, same slug | nvim #502 active, `not_started` (own future lifecycle) |
| 887 `revise_unavailable_to_dispatched_agent` | move (2026-11-05) | moved to nvim #503, same slug | nvim #503 `completed` |
| 888 `lean_goals_block_harvest_contract` | move (2026-11-05) | moved to nvim #504, same slug | nvim #504 `completed` |

### 2e. Retire-side tracker, reconciled rather than migrated or duplicated (1 record)

BimodalLogic #784 `retire_migrated_source_store_bound_records` was itself a record ABOUT the
records this delta covers, not a record filing source-store work — migrating it would have left a
stray in this repository naming numbers that mean nothing here. Its own closing footer states the
reconciliation directly: "DISCHARGED BY THE MIGRATION — ABANDONED, NOT ABANDONED AS UNWANTED,"
naming the five of its own frozen numbers (730, 741, 752, 767, 770) that migrated and the two (768,
769) that had already completed in place, and clearing its 504-entry blockers array for the same
reason. It additionally names the condition it diagnosed as still live and owned by
`agent_system_task_siting_and_target_root` — the same #391 cross-referenced above.

## 3. Group-membership re-verification: which records moved, and why

This task's description classified the original 32-record delta into four groups by declared
`file_scope` alone, and warned explicitly that a re-read might move a record between groups. It
did:

- **#751** `file_scope_declaration_hygiene_remediation` was classified Group C ("candidate to
  stay") from a `file_scope` reading of `specs/state.json` and
  `.claude/scripts/validate-state.sh` as BimodalLogic-local. Reading the description itself, the
  actual edit target is `agent-system/extensions/core/scripts/validate-state.sh`;
  `specs/state.json` is cited only as the schema the script validates — an observed-case citation,
  not an edit target, exactly the class `cross-repo-task-migration.md` names explicitly as a
  filter that under-counts. #751 was in fact migrated (to nvim #531), confirming the Group C
  classification was wrong for this one record.
- **Group B's "mixed-scope, defer to #401" complexity mostly dissolved** on direct inspection of
  the five members' actual `file_scope` arrays, re-confirmed here via each migrated counterpart's
  own `migrated_from.non_source_scope_dropped` field: 777, 783, and 816 each show `[]` — their
  `.claude/**` entries were deploy-mirror duplicates of their own `agent-system/**` paths, the
  "deploy-mirror declarations" under-counting class the procedure document names, not genuine
  BimodalLogic-local scope. Only 814 shows a real dropped local path (`scripts/README.md`),
  correctly stripped per constraint (7) rather than needing #401's cross-repo question resolved at
  all. The fifth original Group B member, **772**, did not migrate at all — it completed in place
  (Section 2c) — so it never reached the mixed-scope question in practice.
- No other record in the 58-number set changed group membership under re-verification; the
  remaining Group A/C/D classifications in the description held.

## 4. The one outstanding fold this phase executed: BimodalLogic #826 / nvim #453 / nvim #546

The 2026-11-04 amendment ruled that BimodalLogic #826 and this repository's pre-existing #453
`degraded_retrieval_zero_result_directive` share the same originating entry_id
(`iss_1791766528048_mRmvAU`) and are the same defect, calling for a fold with #453 absorbing. The
2026-11-08 batch did not apply that ruling — it processed #826 as a uniform move, allocating it the
fresh number nvim #546, leaving #453 and #546 as a same-repository open duplicate.

This task's own Phase 1 ruled the fold direction **fresh rather than inherited**, and reversed the
2026-11-04 amendment's stated direction: #546 is the survivor, not #453. Both descriptions were
read in full. Grounds: #546's own three-site measurement of `literature-search.sh`'s
`degraded`/`fallback_tier` construction shows `fallback_tier` is unconditionally `'none'` — and
therefore `degraded` unconditionally `true` — on every empty result set, and that
`literature-briefing.sh`'s existing banner guard (requiring non-empty results before emitting a
banner) is exactly what prevents that tautology from firing a banner on every ordinary zero-result
query. #453's own proposed fix — add a fourth banner variant keyed directly on `degraded` for the
zero-result case — would reintroduce precisely that tautology, and its premise (the existing guard
is a defect) is directly contradicted by #546's richer measurement.

#453's unique content was transplanted into #546 before #453 was retired, per the predecessor
record's "Duplicates: transplant before abandoning" rule, including the live disagreement itself
(surfaced as open rather than discarded, per that same rule's explicit instruction): the three
named banner variants, the candidate zero-result-banner directive text (sequenced correctly as
applicable only once #546's own item 2 settles `degraded`'s contract), and the territory-edge
findings against #328 (now `completed`, so the edge is discharged) and #437 (checked, ruled
disjoint, still holds). #546's `file_scope` was unioned to the five source-store paths both
records' scopes name; its self-referential dependency on the now-merged #453 was dropped. #453 was
set `abandoned` with a durable pointer to #546's slug plus the shared entry_id.

A `validate-state.sh` Check 13 regression this fold caused — a `roadmap_milestones` M20 batch
still named the abandoned #453 — was fixed in the same phase: the batch was rewritten to
`[437, 546]`, restoring the starting-commit warning baseline exactly.

## 5. The #556/#472 spot-check: addressed, not dropped

The 2026-11-04 amendment deliberately left BimodalLogic #857 (migrated as nvim #556, title
"...and settle the canonical blockers shape") unruled against this repository's own #472
`handoff_validator_crash_and_defect_record_gap`, pending a full read of both. The batch migrated
#857 to #556 regardless, carrying the unresolved title forward. Both #556 and #472 are now
`completed`; this task's Phase 2 spot-checked, rather than re-litigated, whether #556's own
"canonical blockers shape" claim was in fact addressed.

**Addressed, not dropped.** #556's own completion summary states directly: "ruled the canonical
blockers[] shape to be the object `{phase, target, ...}`, and conformed the architecture doc,
schema description, and two in-territory agent instructions to that ruling." #556 settled its own
claim independently of #472 (whose own completion summary covers a disjoint half — a crash-as-
false-negative fix and a defect-recorder consumer-repo attribution gap). No follow-up record is
filed; the question is closed by this spot-check.

## 6. Durable anchor: the procedure document, and its one documented gap

`agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` is the durable anchor
for the migration mechanism; this record is the anchor for the outcome. Phase 3 of this task's own
plan adds a "Recording the migration" subsection there naming the `migrated_from` field shape
(`repo`/`project_number`/`project_name`, `migrated` date, `non_source_scope_dropped`,
`dropped_dependencies`, `scope_derived`) that every record in Section 2a already carries but that
the eight records in Section 2b do not — the gap this task's research identified and Phase 3
closes.

## 7. Figures re-derived at implementation time

All figures below were re-derived directly against live state during this phase, not carried
forward from the research report or the task description without re-checking:

- BimodalLogic's live `active_projects`, filtered to `task_type == "meta"`, returns exactly one
  record (#993), already `completed`, declaring only BimodalLogic-local paths.
- All 58 named BimodalLogic numbers individually checked across BimodalLogic's own
  `active_projects`/`archived_projects`/`completed_projects` buckets: 0 non-terminal, matching
  Section 1's finding exactly.
- The 35-record batch mapping in Section 2a was re-derived by a direct `migrated_from.repo ==
  "BimodalLogic"` join across this repository's own `specs/state.json` (17 entries) and
  `specs/archive/state.json` (18 entries), not copied from the research report's table.
- `non_source_scope_dropped` re-read directly for all five original Group B members' migrated
  counterparts (777→535, 783→538, 816→541, 814→540); 772 excluded as completed-in-place rather
  than migrated.
- nvim #904's claimed landed-file evidence re-verified directly: the file exists at
  `agent-system/extensions/lean/context/project/lean4/patterns/external-library-dependency-assessment.md`
  and is listed in `.claude/CLAUDE.md`'s context pointers.
- #556's and #472's completion summaries re-read directly from `specs/state.json` at
  implementation time for the Section 5 spot-check.

## 8. Conclusion

The ruling-and-migration goal this task's description sets out is achieved. 57 of the 58 named
BimodalLogic numbers required no action from this task beyond the citation-and-verification
performed here; the one genuine outstanding item — the #453/#546 same-repository duplicate — was
ruled fresh and executed in Phase 1 (Section 4). The #556/#472 scope question was spot-checked and
closed (Section 5). BimodalLogic #784 was reconciled rather than duplicated or blindly migrated
(Section 2e). This record, together with the procedure document and the terminal BimodalLogic
dispositions, is the complete cross-reference chain. No further migration or ruling step is owed
under this task's number; prevention of recurrence is #391's and #402's, not this task's.
