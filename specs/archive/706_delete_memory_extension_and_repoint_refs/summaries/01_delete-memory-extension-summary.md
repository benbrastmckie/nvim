# Implementation Summary: Task #706

- **Task**: 706 - Delete memory extension and repoint refs
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T02:17:00Z
- **Completed**: 2026-12-02T07:00:00Z
- **Effort**: ~5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_delete-memory-extension-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Deleted `agent-system/extensions/memory/` (32 files: both commands, both skills, bootstrap
scripts, sub-mode patterns, and the vault data templates) and repointed every surviving citation
outside that directory across eight phases: two pre-deletion specification migrations (email,
books), a core hook retirement (`memory-nudge.sh`), two core citation sweeps, a `memory_health`
schema retirement, the deletion itself, and a final redeploy plus independent-pattern residual
sweep. The deployed tree now carries no memory extension, and `memory_health` is gone from the
schema, the validator, the prose, and live `specs/state.json`.

## What Changed

- `agent-system/extensions/memory/` — deleted recursively (32 files).
- `agent-system/extensions/email/skills/skill-email-cleanup/SKILL.md`,
  `agent-system/extensions/email/context/project/email/design/email-to-memory-preferences.md` —
  Stage 7 harvest and its design doc made self-contained: migrated the near-miss overlap scoring
  algorithm and the Archive-scope tally sub-section shape; restated the two `skill-distill`
  provenance citations on their own terms; repointed every `skill-learn` citation at the design
  doc's own sections.
- `agent-system/extensions/books/skills/skill-books-review/SKILL.md`,
  `agent-system/extensions/books/context/project/books/patterns/books-revise-submode.md`,
  `agent-system/extensions/books/context/project/books/patterns/books-review-submode.md`,
  `agent-system/extensions/books/commands/books.md` — restated the hub shape, the watermark
  mechanism, and the review-log shape self-containedly, dropping every `skill-distill`/`/distill`
  provenance pointer.
- `agent-system/extensions/core/hooks/memory-nudge.sh` — deleted; deregistered from
  `manifest.json`, `merge-sources/settings-hooks.json`, `root-files/settings.json`; hook count
  corrected to the live 26 (not the plan's stale assumed 11/10) in `README.md`.
- `agent-system/extensions/core/hooks/events-log-lifecycle.sh`,
  `agent-system/extensions/core/context/standards/shell-strict-mode.md` — comments rewritten to
  not cite the deleted hook.
- `agent-system/extensions/core/commands/telemetry.md`,
  `.../context/patterns/telemetry-dream-submode.md`,
  `.../context/patterns/telemetry-review-submode.md`,
  `.../context/standards/telemetry-guardrails.md`,
  `.../context/patterns/context-discovery.md`, `.../index-entries.json` — every live routing
  recommendation naming `/distill`/`/learn` repointed at `--meta` or the hosted knowledge store's
  write path (`mcp__sapience__sapience_remember`), or stated plainly that no current command
  performs the capability.
- `agent-system/extensions/core/scripts/validate-context-budgets.sh`,
  `.../sweep-invalidated-claims.sh`, `.../context-reachability.sh`, `.../lib/task-reference-patterns.sh`,
  `.../context/standards/task-reference-exemptions.md`, `.../context/formats/return-metadata-file.md`,
  `.../context/reference/state-management-schema.md`, `.../context/guides/manifest-routing-schema.md`,
  `.../docs/guides/creating-extensions.md`, `.../context/config/orchestrator-context-budget.json`,
  `.../scripts/tests/test-validate-no-task-references.sh` — remaining structural citations
  repointed or corrected (the `.memory/**` write-coverage claim and the `/todo`-consumes-
  `memory_candidates` claim were corrected, not merely reworded).
- `agent-system/extensions/core/context/schemas/state-schema.json`,
  `.../scripts/validate-state.sh`, `.../context/reference/state-management-schema.md`,
  `.../scripts/assess-repo-health.sh`, `.../scripts/migrate-state-legacy-fields.sh`,
  `specs/state.json` — `memory_health` retired from the schema, the validator's
  `KNOWN_TOP_LEVEL_FIELDS`, the prose, and live state via an extension to the existing
  no-information-loss migration tool.
- `agent-system/extensions/README.md` — the `memory` row removed from the Available Extensions
  table.
- `agent-system/extensions/literature/agents/literature-agent.md`,
  `agent-system/extensions/cslib/skills/skill-pr-review-implementation/SKILL.md`,
  `agent-system/extensions/cslib/skills/skill-pr-review-research/SKILL.md` — three genuine
  residuals found by this task's own broader corpus-wide re-grep (outside any phase's declared
  file list) fixed: a dead `/distill` architectural citation, and two dead `/learn --task N`
  harvest-routing citations.
- `agent-system/extensions/core/scripts/tests/test-lint-hook-registration-paths.sh` — three of
  its four frozen external-repo fixture snapshots had their own stale `memory-nudge.sh`
  registration dropped (see Plan Deviations).
- `agent-system/extensions/core/context/formats/events-format.md` — the `reflection`
  producer-status note's "memory extension's query recipes still reference" claim corrected to
  name the actual live reader, `/telemetry --meta`.
- A regenerated deployed `.claude/` tree (via `deploy-headless.sh --wipe`, then a second
  `deploy-headless.sh` run after the test-fixture fix) carrying no memory extension.

## Decisions

### Division of labour with the sibling sweep

`sweep_stale_command_and_submode_references` already owned and completed the generic
`/distill --meta` → `/telemetry --meta` reference sweep and the corpus-wide
`lint-dead-command-recommendations.sh` lint. This task did not duplicate that work; it owned the
deletion itself plus every citation that survives only because the memory extension existed.

### Ruling on the stranded `conclusion_proposal_recorded` backlog

**(a) `/telemetry --meta` cannot yet ingest these events as candidates.** The mechanical read
path works (`events-query.sh --event-type conclusion_proposal_recorded`), but
`telemetry-meta-submode.md`'s own Candidate Identification criteria admit only a three-strikes
deviation/blocker event or a recurring `reflection`-event phrase — `conclusion_proposal_recorded`
is `category: milestone`, neither. Closing this gap is a behaviour change to a telemetry
sub-mode, out of this record's deletion-plus-reference-hygiene scope. **Recommended follow-up**:
a new record widening `/telemetry --meta`'s candidate identification to admit
`conclusion_proposal_recorded`.

**(b) The 637 accumulated events (2026-11-12 to 2026-12-01, growing at roughly 17/day) are
preserved, not consumed and not marked consumed-without-action.** `specs/events.jsonl` is
append-only, so they remain retrievable by the follow-up record at zero cost. No watermark was
set and nothing was deleted.

### Ruling on `memory_health`: removed, with a migration

Removed from `state-schema.json`, `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`,
`state-management-schema.md`, `assess-repo-health.sh`'s cross-reference, and live state — the
last via an extension to the existing `migrate-state-legacy-fields.sh` tool (now retiring a
fourth top-level field), never a hand edit. The dropped object's full value was printed to
stdout before the write (the no-information-loss record, reproduced below), the write routed
exclusively through a deployed `state-write.sh`, and a second migration run confirmed
idempotence (`exit 0`, "Nothing to migrate").

**No-information-loss record** (captured before the write):
```
RECORDING DROPPED VALUE BEFORE REMOVAL -- top-level `memory_health`:
  {"last_distilled":"2026-09-18T22:55:46Z","distill_count":3,"total_memories":8,"never_retrieved":0,"health_score":100,"status":"healthy"}
```

### Ruling on `memory_candidates`: false `/todo`-consumption claim corrected, retirement recommended separately

`return-metadata-file.md` carried three false assertions that `/todo` consumes
`memory_candidates` during archival; `commands/todo.md`, `generate-todo.sh`, and
`todo-archival-reference.md` carry zero references to the field. All three corrected to state
the field has no live consumer. Emission itself was NOT retired here (that touches three agent
contracts, two core scripts, and the schema — a contract change, not reference hygiene).
**Recommended follow-up**: a record retiring `memory_candidates` emission, or repointing it at
the hosted store's `sapience_notes` path, which already does the equivalent job. The historical
backlog (1,189 candidates across 504 archived task directories, per the research report's scan)
was not harvested; it is preserved on disk regardless.

## Capability Losses (accepted, stated plainly)

- **`/learn`'s file and directory input modes.** The hosted write path
  (`mcp__sapience__sapience_remember` plus `postflight-sapience-notes.sh`) accepts text only —
  no path/directory ingestion, no segmentation, no UPDATE/EXTEND/CREATE dedup classification.
  Seeding the hosted store from an existing file or directory has no automated successor.
- **`/distill --revise`'s** event-and-OTel-correlated review (cluster `events.jsonl` evidence,
  three-strikes recurrence threshold, probe the hosted store, classify
  corroborated/contradicted/gap). No `/telemetry` sub-mode performs this clustering-then-probe
  workflow.
- **`/distill --learn`'s** retroactive batch harvest across every already-archived task's
  unharvested `memory_candidates`. No successor exists; this is the reason the
  `memory_candidates` ruling above cannot point at one.
- **Non-loss, stated for completeness**: `--auto`'s local vault maintenance is not a loss — the
  research/plan/implement auto-retrieval path reads the hosted Sapience store, never the local
  `.memory/` vault `--auto` maintained, so nothing else ever read what it produced.

## Residual Sweep: Full Classification

Case-insensitive bare-token scan for `distill`, `skill-learn`, `learn-agent`, `memory-nudge`,
`memory_health` across `agent-system/**` (`*.md`/`*.json`/`*.sh`/`*.lua`), run post-redeploy,
deliberately using a different pattern family than the one that produced the phase file lists:

| Hit | Classification |
|---|---|
| `core/context/contracts/anti-analysis.md:4`, `core/context/formats/events-format.md:8`, `core/context/guides/hard-mode-routing.md:113`, `core/context/patterns/batch-drain-loop.md:6`, `core/merge-sources/claudemd.md:182`, `present/.../executive-summary.md:159` | False positive — generic English verb "distill[ed]", not the command |
| `email/.../email-to-memory-preferences.md:355,518` ("Retrieval/Distill Guardrails", "distill exemption") | False positive — generic English word in a section heading/label, pre-existing throughout the doc |
| `core/scripts/lint/lint-dead-command-recommendations.sh:575,694` | False positive — the lint's own worked examples, already exempted by the sibling sweep |
| `core/scripts/tests/test-lint-hook-registration-paths.sh` (4 `memory-nudge.sh` occurrences: 1 unused touch-list entry, 3 now-removed-and-commented fixture lines) | Repointed/fixed — see Plan Deviations; the touch-list entry is harmless and left alone |
| `core/scripts/migrate-state-legacy-fields.sh` (4 `memory_health` occurrences) | Not a residual — this is the retirement mechanism's own documentation of the field it retires |
| `founder/.../timeline-frameworks.md:323` | False positive — a `pmi.org/learning/...` URL |
| `core/skills/skill-fix-it/SKILL.md:369` | False positive — "learn-it task" is an unrelated task-type label |
| `core/context/formats/events-format.md:129` (reflection producer-status note) | **Genuine residual, fixed** — repointed "the memory extension's... still reference" to name `/telemetry --meta`, the actual live reader |
| `literature/agents/literature-agent.md:16` | **Genuine residual, fixed** — dropped `/distill` from a direct-execution-pattern example list |
| `cslib/skills/skill-pr-review-implementation/SKILL.md:242`, `cslib/skills/skill-pr-review-research/SKILL.md:209` | **Genuine residual, fixed** — both named `/learn --task N` as the harvest target for `memory_candidates`; restated as "no live consumer today" |

Zero unclassified hits. `skill-learn` and `learn-agent`: zero hits anywhere in the corpus.

## Plan Deviations

- **Phase 6**: `core/context/formats/return-metadata-file.md` was edited even though not
  declared in Phase 6's file list — this phase's own `memory_health` retirement left a
  Phase-5-edited citation pointing at a field that no longer exists; repointed at
  `repository_health.status` instead (also live, also carries `healthy`).
- **Phase 7**: three corpus-wide residuals (`literature/agents/literature-agent.md`,
  `cslib/skills/skill-pr-review-implementation/SKILL.md`,
  `cslib/skills/skill-pr-review-research/SKILL.md`) found during the pre-deletion safety check's
  broader re-grep were fixed immediately rather than deferred to Phase 8's sweep, since the fix
  was already in hand.
- **Phase 7/8**: `deploy-headless.sh`'s default non-destructive resync mode never removes
  deployed-but-undeclared files by design, so it left an orphaned `.claude/hooks/memory-nudge.sh`
  on disk; `--wipe` (the sanctioned destructive mode) was used instead.
- **Phase 8**: Phase 3's "leave the four fixture occurrences alone" assumption did not anticipate
  that three of `test-lint-hook-registration-paths.sh`'s four fixtures are frozen snapshots of
  real external repos' deployed `settings.json`, compared against THIS repo's own live declared
  hook set — after `memory-nudge.sh`'s removal they legitimately started failing. Fixed by
  dropping each snapshot's stale registration line with an explanatory comment; `deploy-headless.sh`
  was re-run as a genuinely new final step afterward per the Deploy Ordering contract.
- **Process note (minor, logged via `issue-record.sh`)**: Phases 1 and 2's `verify-touched.sh`
  invocations omitted `--task-dir`, so their OWED doc-only classifications were reported but not
  durably recorded to `records/full-sweep-owed.jsonl`. Corrected from Phase 3 onward.

## Verification

- Build: N/A
- Tests: All green — `test-validate-state.sh` 104/104 (including the schema-to-validator drift
  test), `test-assess-repo-health.sh` 24/24, `test-lint-hook-registration-paths.sh` 32/32,
  `test-task-reference-patterns-lib.sh`, `test-sweep-invalidated-claims.sh`,
  `test-check-task-references.sh`, `test-validate-no-task-references.sh` all passed.
- `deploy-headless.sh` (final run, post all source-store edits): `PASS -- 42 check(s), 0
  failure(s)`.
- `lint-dead-command-recommendations.sh`: 0 violations, valid-command enumeration 50 (down from
  52), `/sheet` structural finding baseline-unchanged at 1.
- `lint-extension-readme-table.sh`: 0 violations, 23 directories == 23 table rows.
- `lint-hook-registration-paths.sh`: 0 violations; `core/README.md`'s hook count (26) matches
  `ls core/hooks/*.sh | wc -l`.
- `context-reachability.sh`: `zero_reference_count: 0`.
- `agent-system/extensions/memory/` absent; deployed tree carries no memory extension anywhere.
- `migrate-state-legacy-fields.sh` idempotent: second run reports "Nothing to migrate", exit 0.
- `jq empty` succeeds on every JSON file this task edited.
- Files verified: Yes

## Impacts

- `/learn` and `/distill` (all sub-modes) no longer exist anywhere in the system.
- The email and books extensions' procedures are now fully self-contained, with no unresolvable
  pointer into a deleted directory.
- `specs/state.json` no longer carries `memory_health`; any other consuming repo's `state.json`
  still carrying it can run the same extended `migrate-state-legacy-fields.sh` to retire it
  cleanly.
- The core hook count and the extensions directory count are both now accurate against live
  measurement rather than carrying stale figures.

## Follow-ups

- A new record widening `/telemetry --meta`'s candidate identification to admit
  `conclusion_proposal_recorded` events (637 accumulated, 2026-11-12 to 2026-12-01, still
  growing at roughly 17/day).
- A record retiring `memory_candidates` emission entirely, or repointing it at the hosted
  store's `sapience_notes` path.

## References

- Plan: `specs/706_delete_memory_extension_and_repoint_refs/plans/01_delete-memory-extension-plan.md`
- Research: `specs/706_delete_memory_extension_and_repoint_refs/reports/01_delete-memory-extension-research.md`
- Progress files: `specs/706_delete_memory_extension_and_repoint_refs/progress/phase-{1..8}-progress.json`
- Handoffs: `specs/706_delete_memory_extension_and_repoint_refs/handoffs/`
