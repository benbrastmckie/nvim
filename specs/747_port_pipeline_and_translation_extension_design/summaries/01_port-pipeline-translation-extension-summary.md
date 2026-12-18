# Implementation Summary: Task #747

- **Task**: 747 - Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T17:08:00Z
- **Completed**: 2026-12-17T18:30:00Z
- **Effort**: ~1.4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_port-pipeline-translation-extension.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The build work for the `translation` add-on extension is now eleven live task records in
`specs/state.json`, numbered 888-898, wired by seven dependency edges and backed by a committed
proposal packet, 1,133 backlog-reconciliation verdicts, a per-proposal disposition and a
foreground-executable creation runbook. Eight of the records (888-895) form one orchestrable
chain that builds the extension; three (896-898) are the core-only findings the research
surfaced, filed as independent records with no edge in either direction. This record wrote no
file under `agent-system/extensions/**`, as its scope boundary requires.

## What Changed

- `specs/747_.../records/01_design-baseline.json` — Created. The frozen measurement set every
  later phase reads instead of guessing: HEAD, `next_project_number`, the `typescript`
  extension's 21-file tree and full manifest, the `engine_written_state_paths()` member list,
  the four agent-contract lint arrays and their counts, sibling territory shas, and the live
  collision set.
- `specs/747_.../records/01_task-set-packet.json` — Created. Eleven proposals with full
  descriptions, `file_scope` derived from the design inventory, creation order, and seven
  explicit `(from_slug, to_slug)` edges.
- `specs/747_.../records/01_audit-verdicts.ndjson` — Created. Raw backlog-reconciliation output,
  one line per proposal, 1,133 verdicts.
- `specs/747_.../records/01_audit-dispositions.md` — Created. One reasoned disposition per
  proposal, `scope-blind` collapsed to a count.
- `specs/747_.../records/01_creation-runbook.md` — Created. Every creation and edge command with
  its recorded dry-run status, read-back verification, and the abort/rollback procedure.
- `specs/state.json` — Eleven new `active_projects` entries (888-898), each with an inline
  `file_scope`, an `audit_verdict`, a non-null title and `topic: core-agent-system`; seven
  `dependencies` edges with their `dependency_rationale`.
- `specs/TODO.md` — Regenerated.
- `specs/ROADMAP.md` — Regenerated; a coupled generated surface, since its generator reads
  `active_projects` directly.

## The Emitted Batch

| # | Slug | Depends on | file_scope size |
|---|---|---|---:|
| 888 | `translation_extension_skeleton_and_routing` | — | 6 |
| 889 | `translation_idiom_mapping_context` | 888 (semantic) | 10 |
| 890 | `translation_pipeline_and_seam_context` | 889 (serialization) | 8 |
| 891 | `translation_equivalence_contract_and_validator` | 890 (serialization) | 6 |
| 892 | `translation_module_layering_lint` | 891 (semantic) | 4 |
| 893 | `translation_port_agents_and_skills` | 892 (serialization) | 9 |
| 894 | `translation_phase_sizing_and_verification_hook` | 893 (serialization) | 6 |
| 895 | `translation_extension_load_and_verify` | 894 (semantic) | 2 |
| 896 | `reviewed_subtractive_file_scope_correction` | — | 1 |
| 897 | `phase_aware_batch_collision_admission` | — | 2 |
| 898 | `load_aware_gate_verdicts` | — | 2 |

888-895 are the orchestrable unit. 896-898 carry no edge in either direction, verified by
read-back, because they touch core surfaces an extension record may not reach.

## Decisions

- **The four semantic edges carry their rationale from the creation write, not from the edge
  write.** `--depends-on-add` writes `{"kind": "serialization"}` as a constant and preserves an
  existing entry rather than overwriting it. Setting `dependencies` and `dependency_rationale`
  inline at creation, then running the seven `preflight <N> edge_only --depends-on-add` calls as
  the sanctioned edge primitive, gives both correct labels and the write-time cycle refusal that
  primitive performs. Read back: 889, 892 and 895 carry `semantic`; 890, 891, 893 and 894 carry
  `serialization`.
- **The runbook was committed before any state write.** The eleven creations, the seven edges,
  the read-back commands and the rollback procedure were all on disk and in history before the
  first record was filed, so the batch survives an aborted or refused creation step under either
  reading of the Foreground Requirement.
- **`__WHOLE_TREE__` was kept on the load-and-verify record despite drawing 340 verdicts.** A
  redeploy does regenerate the whole deployed tree; the verdict volume is a mechanical
  consequence of a correct declaration, not a reason to under-declare.

## Plan Deviations

- **Task 3 (Scope Hypothesis)** altered: the carried expectation of 200-300 non-`scope-blind`
  audit verdicts per proposal did not reproduce. Measured: median 13, mode 3, range 3-340. The
  dispositions file corrects the figure against this measurement rather than restating it.
- **Task 4.5** altered: the plan required all eighteen runbook commands to dry-run green before
  any real write. The seven edge commands structurally cannot — `--depends-on-add` refuses a
  nonexistent predecessor by number (measured: exit 1, "references nonexistent task number(s):
  888"), and no predecessor exists before creation. The eleven creation dry-runs all returned 0
  pre-write; the seven edge dry-runs were relocated into the creation sequence, each immediately
  before its own real call, and all seven returned 0 there.
- **Task 5.7** altered: `specs/state.json` and `specs/TODO.md` were staged and committed by a
  concurrent sibling dispatch between this phase's writes and its own commit (see Impacts). This
  phase's commit therefore carries `specs/ROADMAP.md` and this task's own directory.

## Verification

- Build: N/A
- Tests: 107 suites selected by scoped `verify-touched.sh` over `specs/state.json`,
  `specs/TODO.md`, `specs/ROADMAP.md` — **103 passed, 2 failed, 2 skipped**. Both failures
  attributed by name and neither is this task's regression: `test-gate-cache-equivalence.sh` is
  marked EXPECTED on the known-failing roster, and `test-batch-admission-lib.sh` fails only on
  case `(21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count (1 vs
  10)` — the already-tracked non-deterministic subprocess-count assertion open under record 877.
  This task changed no script code at all.
- `validate-state.sh --deep`: **23 passed, 19 warnings, 0 failed** — byte-identical to the
  baseline measured at the plan's starting commit. Eleven new entries and seven edges added
  exactly zero warnings. No delta to attribute.
- Dependency graph: acyclic, confirmed by the deep validator's own Kahn check and by a
  topological walk over the packet before any write.
- Read-back: all eleven records present with non-null title, non-empty `file_scope`, an
  `audit_verdict` field and the expected `dependencies` array — read from the file, not inferred
  from a write's exit code.
- Files verified: Yes.

## Premise Re-Validation

Every carried figure the dispatch flagged was checked at HEAD, and the result is stated whether
or not it moved:

- `next_project_number` 888 and 126 `active_projects` — **unchanged** from the plan's
  measurement.
- The `typescript` extension at 21 files with the recorded manifest shape — **unchanged**.
- The three records the description named as admission collisions
  (`migrate_mis_sited_agent_system_tasks`, `migrate_mis_sited_agent_system_task_delta`,
  `delete_memory_extension_and_repoint_refs`) — **confirmed absent** from `active_projects`; the
  do-not-batch instruction is moot for those three. The only other live record declaring
  `specs/state.json` scope is 749, which is `not_started` and was not scheduled this invocation.
- `engine_written_state_paths()` — measured at **27 members**, with no `translation` entry, so
  the registration edit the skeleton record owns is genuinely still owed. The plan's own
  narrative had put this at 29; corrected here against the function's actual return value.
- The sf1-engine checkout was not read or written at all this phase; every figure it supplies
  was already reconciled in the research round.

## Impacts

- Eleven records are now live and `not_started`. 888 is immediately admissible; 889-895 render
  `[BLOCKED]` by derivation until their predecessors discharge; 896-898 are independently
  admissible.
- A **concurrent-write collision was observed and recorded**: sibling dispatch task 879 phase 1
  (commit `f7d421eb0`) staged and committed `specs/state.json` (+590 lines) and `specs/TODO.md`
  (+393 lines), sweeping in all eleven of this task's records and their seven edges under a
  commit message that names neither. Nothing is lost — the records are intact in history and
  verified by read-back — but the state provenance is attributed to the wrong task. This is a
  live, in-repository reproduction of precisely the undeclared-shared-registration-file failure
  mode this record was commissioned to study.
- `specs/ROADMAP.md` gained rows and nothing else: no milestone membership was proposed for any
  new record.

## Follow-ups

- The three core-only findings are filed as records 896-898 and additionally recorded in this
  task's issue log with `suggested_channel: agent_system`. A core-only ruling is a finding, not a
  deferral; each record names its own core surface and the constraint its remedy must preserve.
- Record 888's closing criterion is a measured routing probe for the compound task_type through
  both ladder rungs and the hook gate. The bare-`port` fallback is written into its description
  in full, so a negative probe needs no new design round.
- `test-batch-admission-lib.sh` case `(21e)` remains non-deterministic; open under record 877.
- `run-all.sh` emitted a DANGLING ROSTER CITATION advisory: `test-gate-cache-equivalence.sh`'s
  known-failing reason cites a report path under `specs/170_...` that resolves only under
  `specs/archive/170_...`. Advisory only; it does not affect exit status.

## References

- `specs/747_port_pipeline_and_translation_extension_design/plans/01_port-pipeline-translation-extension.md`
- `specs/747_port_pipeline_and_translation_extension_design/reports/01_port-pipeline-translation-extension.md`
- `specs/747_port_pipeline_and_translation_extension_design/records/01_design-baseline.json`
- `specs/747_port_pipeline_and_translation_extension_design/records/01_task-set-packet.json`
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-verdicts.ndjson`
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-dispositions.md`
- `specs/747_port_pipeline_and_translation_extension_design/records/01_creation-runbook.md`
- `specs/747_port_pipeline_and_translation_extension_design/issues.jsonl`
