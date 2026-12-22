# Backlog-Reconciliation Audit Dispositions

- **Audited**: 2026-12-18T01:18:08Z
- **Raw verdicts**: `records/01_audit-verdicts.ndjson` (11 lines, one per proposal)
- **Matcher**: `.claude/scripts/audit-task-proposals.sh --proposals-file`, source-store sha `959ad3db1`
  -- unchanged from the sha this record's design baseline froze, so the invocation shape its usage
  header prescribes is the one used.
- **Corpus**: the open backlog (126 active entries) unioned with every closed record (live
  `completed` entries plus the archive).
- **Matcher exit status**: 0.

## How to read this file

One disposition per *proposal*, never one per verdict. `scope-blind` verdicts are collapsed to a
count rather than expanded per record -- the presentation posture the matcher's own usage header
prescribes for a calling surface, since `scope-blind` is emitted unconditionally for every corpus
record declaring no `file_scope` and says nothing about any particular proposal.

**Measured `scope-blind` volume**: 49 per proposal, identical across all eleven -- confirming it
is a property of the corpus (49 no-scope records in it), not of any proposal.

**Measured non-`scope-blind` volume**: 3 to 340 per proposal. The design's carried expectation,
taken from a prior record that ran this same matcher, was 200-300 non-`scope-blind` verdicts per
proposal. **That figure did not reproduce.** Observed here: a median of 13 and a mode of 3, with
only two proposals exceeding 100 (`load_aware_gate_verdicts` at 138 and
`translation_extension_load_and_verify` at 340). The driver is scope breadth, not corpus size: the
one proposal declaring the `__WHOLE_TREE__` sentinel overlaps every scoped record by construction,
and the one declaring `verify-deploy.sh` touches a file most core records touch. A narrowly scoped
proposal draws single-digit verdicts. The carried figure is corrected here against this
measurement rather than restated.

## Verdict totals

| Proposal | non-scope-blind | scope-blind | total | open-side verdicts |
|---|---:|---:|---:|---|
| `translation_extension_skeleton_and_routing` | 13 | 49 | 62 | none |
| `translation_idiom_mapping_context` | 3 | 49 | 52 | none |
| `translation_pipeline_and_seam_context` | 3 | 49 | 52 | none |
| `translation_equivalence_contract_and_validator` | 3 | 49 | 52 | none |
| `translation_module_layering_lint` | 3 | 49 | 52 | none |
| `translation_port_agents_and_skills` | 34 | 49 | 83 | `overlaps-open` 642 (0.136) |
| `translation_phase_sizing_and_verification_hook` | 3 | 49 | 52 | none |
| `translation_extension_load_and_verify` | 340 | 49 | 389 | `subset-of-open` 879 (0.094); `subset-of-open` 878 (0.109); `overlaps-open` 679 (0.064); `overlaps-open` 769 (0.080); `subset-of-open` 808 (0.049) |
| `reviewed_subtractive_file_scope_correction` | 28 | 49 | 77 | `subset-of-open` 845 (0.076); `subset-of-open` 798 (0.086); `subset-of-open` 884 (0.065) |
| `phase_aware_batch_collision_admission` | 26 | 49 | 75 | `overlaps-open` 877 (0.107) |
| `load_aware_gate_verdicts` | 138 | 49 | 187 | `overlaps-open` 655 (0.103) |

## Dispositions

### `translation_extension_skeleton_and_routing`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 13 non-`scope-blind`, 49 `scope-blind` (collapsed), 62 total.
- **Highest semantic score, any verdict**: 0.127.
- **Grounds**: No open-side verdict at all. Every non-`scope-blind` verdict is `covered-by-closed`, topping out at 0.127 against `phase_commit_task_own_artifact_scope_carveout` -- a commit-scope record that shares the core scripts directory, not the subject. No closed record creates an extension skeleton or registers an index-entries.json literal for an extension that does not exist.
- **Dependency edges declared onto a matched record**: none.

### `translation_idiom_mapping_context`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 3 non-`scope-blind`, 49 `scope-blind` (collapsed), 52 total.
- **Highest semantic score, any verdict**: 0.075.
- **Grounds**: No open-side verdict. The three `covered-by-closed` entries top out at 0.074 and are mechanical `subset` matches on the extension tree, not subject matches. No record in the corpus writes shell-to-typed idiom context.
- **Dependency edges declared onto a matched record**: none.

### `translation_pipeline_and_seam_context`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 3 non-`scope-blind`, 49 `scope-blind` (collapsed), 52 total.
- **Highest semantic score, any verdict**: 0.094.
- **Grounds**: No open-side verdict. Three `covered-by-closed` entries topping out at 0.093, all mechanical `subset` matches on the extension tree.
- **Dependency edges declared onto a matched record**: none.

### `translation_equivalence_contract_and_validator`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 3 non-`scope-blind`, 49 `scope-blind` (collapsed), 52 total.
- **Highest semantic score, any verdict**: 0.076.
- **Grounds**: No open-side verdict. Three `covered-by-closed` entries topping out at 0.076, all mechanical `subset` matches on the extension tree. No corpus record carries an equivalence case-list contract.
- **Dependency edges declared onto a matched record**: none.

### `translation_module_layering_lint`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 3 non-`scope-blind`, 49 `scope-blind` (collapsed), 52 total.
- **Highest semantic score, any verdict**: 0.065.
- **Grounds**: No open-side verdict. Three `covered-by-closed` entries topping out at 0.065, all mechanical `subset` matches on the extension tree.
- **Dependency edges declared onto a matched record**: none.

### `translation_port_agents_and_skills`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 34 non-`scope-blind`, 49 `scope-blind` (collapsed), 83 total.
- **Highest semantic score, any verdict**: 0.136.
- **Grounds**: One open-side verdict: `overlaps-open` against 642 `repropagate_bounded_wait_agent_bullets` at 0.136, shared path `lint-agent-contracts.sh` only -- a shared-registration artifact, exactly the class the design named explicitly so it would not surface at admission time. No dependency edge is declared onto 642; the two records edit different curated-array members and the lint's arrays are append-structured. The closest closed record, 359 `close_lint_curated_array_coverage_gaps` at 0.120, closed those gaps for records that existed then; a new agent classified after it closed is not covered by it.
- **Dependency edges declared onto a matched record**: none.

### `translation_phase_sizing_and_verification_hook`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 3 non-`scope-blind`, 49 `scope-blind` (collapsed), 52 total.
- **Highest semantic score, any verdict**: 0.080.
- **Grounds**: No open-side verdict. Three `covered-by-closed` entries topping out at 0.079, all mechanical `subset` matches on the extension tree.
- **Dependency edges declared onto a matched record**: none.

### `translation_extension_load_and_verify`

- **Ruling**: PROCEED AS NEW, WITH THE SENTINEL NOTED
- **Verdict volume**: 340 non-`scope-blind`, 49 `scope-blind` (collapsed), 389 total.
- **Highest semantic score, any verdict**: 0.148.
- **Grounds**: Five open-side verdicts (879, 878, 808 `subset-of-open`; 679, 769 `overlaps-open`), every one of them resting on the `__WHOLE_TREE__` sentinel and `.claude-extensions.json`, at 0.049-0.109. This proposal's 340 non-`scope-blind` verdicts -- thirty times any sibling's -- are a direct, expected consequence of declaring `__WHOLE_TREE__`: that sentinel overlaps every scoped record in the corpus by construction. These are mechanical sentinel artifacts, not subject-matter conflicts. The sentinel is nonetheless the correct declaration, because a redeploy does regenerate the whole deployed tree. No dependency edge is declared onto any of the five.
- **Dependency edges declared onto a matched record**: none.

### `reviewed_subtractive_file_scope_correction`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 28 non-`scope-blind`, 49 `scope-blind` (collapsed), 77 total.
- **Highest semantic score, any verdict**: 0.093.
- **Grounds**: Three `subset-of-open` verdicts (845, 798, 884) at 0.064-0.086, all resting on the single shared path `update-task-status.sh` -- a file nearly every core record touches. The topically nearest record in the whole corpus is 430 `feed_undeclared_implement_paths_into_file_scope` (CLOSED, `covered-by-closed`, 0.091), which BUILT the additive union-merge feedback path this proposal extends with a reviewed subtractive one. That is a successor relationship, not coverage: 430 established the no-false-negative additive guarantee, and this record's own constraint is to preserve it rather than reverse it. Named here explicitly so the relationship is on the record and the successor record reads 430 first.
- **Dependency edges declared onto a matched record**: none.

### `phase_aware_batch_collision_admission`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 26 non-`scope-blind`, 49 `scope-blind` (collapsed), 75 total.
- **Highest semantic score, any verdict**: 0.142.
- **Grounds**: One `overlaps-open` verdict against 877 `fix_two_red_core_suites_subprocess_and_fixture` at 0.107, shared path `batch-admission-lib.sh` -- a test-repair record, not an admission-semantics record. The topically nearest closed record is 245 `batch_admit_defer_against_admitted_set_only` (0.099), which narrowed deferral to the ADMITTED SET; this proposal adds PHASE-awareness, an orthogonal axis on the same predicate. Distinct, and named here so the successor reads 245 first.
- **Dependency edges declared onto a matched record**: none.

### `load_aware_gate_verdicts`

- **Ruling**: PROCEED AS NEW
- **Verdict volume**: 138 non-`scope-blind`, 49 `scope-blind` (collapsed), 187 total.
- **Highest semantic score, any verdict**: 0.134.
- **Grounds**: One `overlaps-open` verdict against 655 `branch_aware_orchestration_and_squash_landing` at 0.103, shared path `orchestrate-cycle-postflight.sh` -- a landing-semantics record, not a gate-verdict record. 137 `covered-by-closed` entries topping out at 0.133 against 708 `ci_absolute_source_dir_breaks_deploy`, a deploy-path record sharing `verify-deploy.sh` and nothing else. No record in the corpus makes a gate's verdict load-aware.
- **Dependency edges declared onto a matched record**: none.

## Standing conclusion

No proposal is a duplicate of, a subset of, or covered by any corpus record. The highest semantic
score across all eleven proposals and all 1,133 emitted verdicts is 0.148. Every open-side verdict
rests on a shared path -- `lint-agent-contracts.sh`, `update-task-status.sh`,
`batch-admission-lib.sh`, `orchestrate-cycle-postflight.sh`, `.claude-extensions.json`, or the
`__WHOLE_TREE__` sentinel -- and none on subject matter. This is the same mechanical shared-path
artifact the design record's own scope boundary anticipated, at the same order of semantic score.

Two relationships are recorded as genuine prior art rather than as coverage, and the successor
records are directed to read them first: `feed_undeclared_implement_paths_into_file_scope` for the
reviewed subtractive file-scope correction, and `batch_admit_defer_against_admitted_set_only` for
phase-aware collision admission.
