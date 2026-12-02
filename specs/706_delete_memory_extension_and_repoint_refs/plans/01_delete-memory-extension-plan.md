# Implementation Plan: Task #706

- **Task**: 706 - Delete memory extension and repoint refs
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: None open. The sibling sweep `sweep_stale_command_and_submode_references` is
  completed and archived; its scope is settled below and deliberately not duplicated.
- **Research Inputs**: specs/706_delete_memory_extension_and_repoint_refs/reports/01_delete-memory-extension-research.md
- **Artifacts**: plans/01_delete-memory-extension-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Delete `agent-system/extensions/memory/` from the source store and repoint every surviving
citation to whatever actually owns each capability now. Two citation classes exist and need
different treatment: a *recommendation* ("run `/learn`") is repointed or dropped, while a
*specification borrow* (the email cleanup skill and the books review skill both cite
`skill-learn`/`skill-distill` as the spec they follow) must be migrated into the borrowing
extension before the deletion, or the borrowing procedure is left with an unresolvable pointer
mid-execution. Three disposition questions the dispatch demands rulings on — the stranded
`conclusion_proposal_recorded` backlog, the writer-less `memory_health` state field, and
(surfaced by research, not by the dispatch) the still-growing `memory_candidates` field — are
ruled in `## Decisions` below. Done means: the extension directory is gone, the deployed tree
carries no memory extension, and the three corpus-wide checks that would detect a residual
(`lint-dead-command-recommendations.sh`, `lint-extension-readme-table.sh`,
`context-reachability.sh`) are at their measured starting-commit baselines.

### Research Integration

The research report settled four things this plan builds on directly: the sibling sweep's scope
(already completed, already repointed all seven `/distill --meta` occurrences to
`/telemetry --meta` — this plan does not touch them); the `/learn` capability gap (real, with no
hosted-store successor for file/directory bulk ingestion); the email Stage 7 specification borrow
(load-bearing, migrate rather than repoint); and that `test-validate-state.sh` is the suite owning
`state-schema.json` validation via its schema-to-validator drift test.

Three of the report's figures were re-derived at plan time rather than carried, and one moved
materially — see `### Carried-figure re-derivation` below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap phases were requested, so no
roadmap consultation applies to this plan.

### Carried-figure re-derivation

Every count, citation, and gate-outcome claim this plan acts on was measured against the task's
starting commit `5f7454d2af827d50be07997cd6ee48019bf0ea86` on 2026-12-01, not carried from the
dispatch description or the research report.

| Claim | Source said | Measured at the starting commit |
|---|---|---|
| `conclusion_proposal_recorded` events in `specs/events.jsonl` | 320, as of 2026-11-24 | **637**, spanning 2026-11-12T00:39:55Z to 2026-12-01T21:45:47Z — still growing, not a closed set |
| memory extension file count | not stated | 32 files, including 2 commands, 2 skills, 4 bootstrap scripts, `index-entries.json`, `manifest.json` |
| memory absent from `.claude-extensions.json` | absent | confirmed absent; loaded set is `approvals, core, email, git, lean, literature, nix, nvim, sapience` |
| `dlc_direct_commands` carries `/learn` and `/distill` | around line 363 | confirmed, `validate-context-budgets.sh` line 367 |
| `sweep-invalidated-claims.sh` names `/distill --learn` | around line 27 | confirmed, line 27 |
| `memory_health` live in `specs/state.json` | last_distilled 2026-09-18, distill_count 3, total_memories 8 | confirmed exactly, plus `never_retrieved: 0`, `health_score: 100`, `status: healthy` |
| `memory_health` in schema / prose / validator | schema ~85, prose line 72 | `state-schema.json` line 83, `state-management-schema.md` lines 72 and 623, `validate-state.sh` line 857 `KNOWN_TOP_LEVEL_FIELDS`, plus `assess-repo-health.sh` line 51 (not previously named) |
| extensions README table row | line 40 | confirmed, line 40 |
| `/todo` consumes `memory_candidates` during archival | asserted in `return-metadata-file.md` lines 521, 548, 574 | **false**: `commands/todo.md`, `generate-todo.sh` and `todo-archival-reference.md` carry zero `memory_candidates` references; the only writers are `orchestrator-postflight.sh` Stage 7c and `skill-base.sh`'s `skill_propagate_memory_candidates` |
| surviving-citation file list | research enumerated ~12 files, explicitly not asserted exhaustive | **~24 files**; ten additional files found, listed in `## Decisions` under `### Scope correction` |

**Gate baselines, all measured green at the starting commit** via
`bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5,13,24,26 /home/benjamin/.config/nvim`
(result: `PASS -- 7 check(s), 0 failure(s)`) plus three direct lint runs:

| Gate / check | Measured verdict at `5f7454d2a` |
|---|---|
| Gate 3 doc-lint (`check-extension-docs.sh`) | PASS |
| Gate 4 task-reference lint (`check-task-references.sh`) | PASS, no findings |
| Gate 5 declared-vs-deployed parity + content-hash equality (`verify.lua`) | PASS |
| Gate 13 whole-tree orphan detection | PASS |
| Gate 24 `lint-dead-command-recommendations.sh` | 0 violations; 52 valid commands enumerated; 1 unrelated structural FINDING (`/sheet` resolves to 2 files, any-may-accept) |
| Gate 26 `lint-extension-readme-table.sh` | 0 violations; 24 directories, 24 table rows |
| `context-reachability.sh` | `zero_reference_count: 0`, `lazy_count: 628` |

Because every named gate is green at the starting commit, this plan's verification criteria are
phrased **absolutely**, not baseline-relative — `plan-format.md`'s
"Baseline-relative criteria for a gate that is not green at the starting commit" escape hatch
applies. The one figure held at baseline rather than driven to zero is Gate 24's unrelated
`/sheet` structural finding: **baseline-unchanged at 1 FINDING**, since it predates this task and
is not a violation.

## Goals & Non-Goals

**Goals**:
- `agent-system/extensions/memory/` does not exist, and the deployed tree carries no memory extension.
- Every surviving `/distill`, `/learn`, `skill-distill`, `skill-learn`, `learn-agent`, and
  "memory extension" citation outside that directory is repointed, migrated, or deliberately
  removed — with no dangling pointer into a deleted file.
- The two specification borrows (email cleanup Stage 7; books review skill) are self-contained
  in their own extensions before the deletion lands.
- `memory-nudge.sh`, a core hook whose sole function is advertising `/learn`, is removed and
  deregistered from every site.
- The three disposition questions (`conclusion_proposal_recorded` backlog, `memory_health`,
  `memory_candidates`) each carry an explicit, stated ruling.
- The `/learn` and `/distill --revise`/`--learn` capability losses are stated plainly rather
  than left implied by the extension README's "retargeted" framing.

**Non-Goals**:
- Rebuilding any deleted capability. Bulk file/directory ingestion into the hosted store,
  `--revise`'s event/OTel cluster-then-probe workflow, and `--learn`'s retroactive archived-task
  sweep are all accepted losses here; each would be new-feature work in its own record.
- Changing `/telemetry --meta`'s candidate-identification behaviour so it can consume the
  `conclusion_proposal_recorded` backlog. That is a behaviour change to a telemetry sub-mode,
  outside this record's deletion-plus-reference-hygiene scope — recommended as a follow-up in
  `## Decisions`.
- Retiring `memory_candidates` emission. That touches three agent contracts plus two core
  scripts plus the schema; recommended as a follow-up, with only the false `/todo`-consumption
  claim corrected here.
- Re-running the sibling sweep's generic `/distill --meta` -> `/telemetry --meta` pass or
  changing its lint. Both are already landed and verified green.
- Deleting or rewriting the `.memory/` data directory in any consuming repo. It is deployed
  data, not source-store code, and the email extension's Stage 7 still writes there.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Deleting the extension before the email/books specification borrows are self-contained leaves a live procedure citing a deleted file | H | H if unsequenced | Phases 1 and 2 land the migrations first; Phase 7 (the deletion) depends on both, so the ordering is enforced by the dependency graph, not by diligence |
| `memory_health` removed from the schema without updating `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS` fails `test-validate-state.sh`'s schema-to-validator drift test | H | M | Phase 6 lands schema, validator, prose cross-references and the live-state write in one phase, and names the drift test as its own verification |
| `memory_health` removed from the schema while other consuming repos' `state.json` still carry it makes their state fail validation | M | M | Phase 6 extends `migrate-state-legacy-fields.sh` (the existing consumer-runnable, no-information-loss migration) rather than hand-editing one repo's state and leaving others broken |
| Gates 3, 5 and 13 compare the deployed tree against the source store, so every core/email source-store edit turns them red until the redeploy | M | H, by construction | Phases 1 and 3-6 defer gates 3, 5 and 13 **by name to Phase 8**; none asserts a clean pass on them pre-redeploy (`plan-format.md`'s pre-redeploy drift-gate rule) |
| `verify-touched.sh` resolves `run-all.sh` from the deployed `.claude/` mirror in preference to the source store, so a pre-redeploy gate run silently tests stale code | H | H if ignored | Every pre-Phase-8 phase invokes the **source-store** form, `bash agent-system/extensions/core/scripts/verify-touched.sh`, explicitly; Phase 8 redeploys before any whole-gate assertion |
| The citation enumeration is still incomplete — the research report's was, and a grep pattern cannot be proven exhaustive | M | M | Phase 8 re-runs the sweep with a *different* pattern family from the one that produced the phase file lists, and Gate 24's lint provides an independent, pattern-independent residual detector for the recommendation half |
| A repointed sentence silently invents a successor mechanism that does not exist | M | M | Where research established there is no successor (`sweep-invalidated-claims.sh`'s positive-direction sweep; `memory-nudge.sh`'s nudge target), the instruction is to state plainly that nothing performs it, never to name a plausible-sounding replacement |

## Decisions

### Division of labour with the sibling sweep

Adopted as the dispatch proposed and as the research confirmed against the sibling's actual
completed scope: `sweep_stale_command_and_submode_references` owns the generic
`/distill --meta` -> `/telemetry --meta` reference sweep and the corpus-wide
`lint-dead-command-recommendations.sh` lint, both landed. This record owns the deletion itself
plus every citation that survives only because the memory extension existed — including
citations the sibling could not have touched, because `/distill --revise` was still a live
command when it landed. No file in this plan's phases carries an unrepointed `--meta`
occurrence, so no dependency edge against that record is needed; it is already archived.

### Ruling on the stranded `conclusion_proposal_recorded` backlog

**(a) Can `/telemetry --meta` ingest these events today? No, and the blocker is its criteria, not
its reader.** The mechanical access path already works: `events-query.sh` accepts
`--event-type conclusion_proposal_recorded` and `--since`, and `--meta`'s Tier 2 read is exactly
`events-query.sh --format summary-counts`. What excludes them is `telemetry-meta-submode.md`'s
own *Candidate Identification* section, which admits a candidate only from (i) a three-strikes
recurring **deviation or blocker** event pointing at a named skill/hook/rule/stage, or (ii) a
recurring `what_was_hard`/`what_was_missed` phrase across **reflection** events.
`conclusion_proposal_recorded` is `category: milestone` and is neither, so it is invisible to
candidate identification while being fully visible to the reader underneath.

The required change is therefore to `telemetry-meta-submode.md`'s candidate-identification
criteria — a behaviour change to a telemetry sub-mode, which is out of this record's
deletion-plus-reference-hygiene scope and which the sibling sweep already explicitly deferred to
"a fresh record against `/telemetry --meta`". **Recommended follow-up**: a new record widening
`--meta`'s candidate identification to admit `conclusion_proposal_recorded`. This plan repoints
the prose naming `/telemetry --meta` as the designated consumer (already done by the sibling) and
states the gap honestly; it does not close it.

**(b) Are the accumulated events worth consuming? Yes — and the correct action is preserve, not
consume and not mark-consumed.** Neither option the dispatch offered is right. "Consume now"
would require building the consumer this record is not building. "Mark consumed-without-action"
would be a false record: nothing consumed them, and writing a watermark asserting otherwise would
cost the follow-up record exactly the evidence it needs. The honest disposition is that
`specs/events.jsonl` is append-only, so the 637 events (2026-11-12 to 2026-12-01, growing at
roughly 17/day) are already preserved at zero cost and remain retrievable by the follow-up record
via `events-query.sh --event-type conclusion_proposal_recorded --since`. **This plan therefore
sets no watermark, deletes nothing, and records the date range and count above so the follow-up
record can distinguish the pre-existing backlog from anything accumulated after it.**

Explicitly not carried here: the abandoned record's `--meta`-consumer design (dedup against
already-open tasks, per-invocation proposal cap, consolidation channel). Its whole design cited a
specification file that does not exist, for a sub-mode that had already moved. If that substance
is still wanted it belongs in the fresh record recommended above.

### Ruling on `memory_health`: remove it, with a migration

**Decision: remove**, from `state-schema.json`, `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`,
`state-management-schema.md` (both the field's own row and line 623's cross-reference),
`assess-repo-health.sh` line 51's cross-reference, and live state — the last via an extension to
`migrate-state-legacy-fields.sh`, not a hand edit.

Grounds, specifically against the leave-as-inert alternative: leaving it costs the *same* file
surface, because the schema's and the prose's descriptions both assert the field is "maintained by
`/distill`" and would both have to be rewritten to say "historical, no writer" — so
leave-as-inert buys no reduction in blast radius while leaving a validated, schema-blessed field
that nothing can ever write again. The precedent for clean retirement already exists and is
consumer-runnable: `migrate-state-legacy-fields.sh` retired three dead top-level fields with a
hard no-information-loss constraint (every dropped value printed in full to stdout before the
write) through a deployed `state-write.sh`, and is idempotent. Extending it is cheaper and safer
than a one-repo hand edit, which would leave every other consuming repo's `state.json` failing
validation the moment the known-field entry disappears.

### Ruling on `memory_candidates`: correct the false claim here, recommend retirement separately

Research surfaced this and the dispatch does not name it. The field is written on every research
and implementation dispatch (`orchestrator-postflight.sh` Stage 7c; `skill-base.sh`'s
`skill_propagate_memory_candidates`) and, once `/distill --learn` is deleted, has **zero**
consumers — while continuing to grow. Its second documented consumer is fictitious: three
separate assertions in `return-metadata-file.md` (lines 521, 548, 574) claim `/todo` consumes it
during archival, and `commands/todo.md`, `generate-todo.sh` and `todo-archival-reference.md`
carry no reference to the field at all. So `/distill --learn` was always the only consumer, not
one of two.

Three-part ruling:
1. **Correct the false `/todo` claim in this record, unconditionally.** It is actively misleading
   independent of this deletion, and it is a one-file prose fix. Phase 5 owns it.
2. **Do not retire emission here.** That touches `general-research-agent.md`,
   `general-implementation-agent.md` and `planner-agent.md`'s Stage 5 contracts plus
   `skill-base.sh`, `orchestrator-postflight.sh`, `validate-state.sh` and the schema — a change
   of comparable size to this entire plan, and a contract change rather than reference hygiene.
   **Recommended follow-up**: a record retiring `memory_candidates` emission, or repointing it at
   the hosted store's `sapience_notes` path which already does the equivalent job.
3. **Do not harvest the historical backlog.** Same reasoning as the events ruling: the candidates
   sit in 504 of 600 archived task directories' own `.return-meta.json` files (1,189 candidates,
   per the research report's direct file scan — carried, not re-derived here, because re-scanning
   600 directories is not cheap at plan time and the figure drives no phase's work). They are
   preserved on disk regardless, so the follow-up record can harvest them if it chooses.

### Ruling on capability loss: state it plainly, accept it

The extension README's framing that `--revise` and `--learn` were "retargeted onto the hosted
Sapience knowledge store" describes where the *data* lives, not that the *behaviour* moved. Three
genuine capability losses are accepted by this deletion and must be stated as losses in the
implementation summary rather than papered over:

- **`/learn`'s file and directory input modes.** The hosted write path
  (`mcp__sapience__sapience_remember` plus `postflight-sapience-notes.sh`) accepts text only —
  there is no path or directory ingestion mode, no segmentation, and no UPDATE/EXTEND/CREATE
  dedup classification. Seeding the hosted store from an existing file or directory has no
  automated successor. `/learn "quoted text"` is the one mode with an informal successor (ask the
  agent to remember it, which calls `sapience_remember` conversationally).
- **`/distill --revise`'s** event-and-OTel-correlated review: cluster `events.jsonl` evidence,
  apply a three-strikes recurrence threshold, probe the hosted store once per surviving cluster,
  classify each as corroborated/contradicted/gap. No `/telemetry` sub-mode performs this
  clustering-then-probe workflow.
- **`/distill --learn`'s** retroactive batch harvest across every already-archived task whose
  `memory_candidates` were never harvested — the only mechanism in the system that swept that
  backlog, which is why the `memory_candidates` ruling above cannot point at a successor.

`--auto`'s local vault maintenance is a genuine non-loss: the auto-retrieval path used by
research/plan/implement dispatches reads the hosted store, not the local `.memory/` vault that
`--auto` maintained, so nothing else read what it produced.

### Scope correction: ten files beyond the research enumeration

The research report's citation enumeration explicitly disclaimed exhaustiveness. A fresh
corpus-wide grep at plan time (different anchors: no trailing-space/quote requirement, plus
`distill-revise-submode`, `distill-learn-submode` and `learn-agent` added as patterns) found ten
files it missed, two of which are structurally significant rather than cosmetic:

- **`books/skills/skill-books-review/SKILL.md`** cites `skill-distill/SKILL.md` four times
  (lines 10, 50, 74, 83) as the specification model it reproduces — the same specification-borrow
  class as the email dependency, though lighter: the shape itself is already stated in the books
  file, so the fix is making those four citations self-contained rather than migrating content.
- **`core/commands/telemetry.md` (lines 111, 118), `telemetry-dream-submode.md` (13, 20, 91, 103,
  136), `telemetry-review-submode.md` (11, 13, 70, 72)** are *live routing recommendations* in a
  loaded command's own specification — they instruct a user or agent to run `/learn` or
  `/distill --revise` as the next step. These are the highest-severity residuals in the corpus:
  not stale prose but an executable instruction to invoke a deleted command.

Also newly found: `core/context/standards/telemetry-guardrails.md` (4, 175),
`core/context/patterns/context-discovery.md` (357, a prose allowlist entry — doc-only, not
code-enforced), `core/context/reference/state-management-schema.md` (352),
`core/index-entries.json` (two generated summaries naming `/distill`),
`core/scripts/assess-repo-health.sh` (51), `books/commands/books.md` (7, 25), and
`books/context/project/books/patterns/books-review-submode.md` (253). The `memory-nudge.sh`
footprint is likewise wider than the three registration sites research named: add
`core/README.md` (the hook listing and its "11 lifecycle hooks" count),
`core/hooks/events-log-lifecycle.sh` (comments at 7 and 34 citing it as a sibling pattern), and
`core/context/standards/shell-strict-mode.md` (98).

Three grep hits were classified as **false positives, no action**:
`founder/.../timeline-frameworks.md:323` (a `pmi.org/learning/library/...` URL),
`core/skills/skill-fix-it/SKILL.md` ("learn-it task", an unrelated task-type label), and
`lint-dead-command-recommendations.sh` lines 575/694 (the lint's own worked examples, already
classified and exempted by the sibling sweep). `test-validate-no-task-references.sh` lines
204/206 are a self-contained test fixture exercising generic `--task N` handling; it passes
regardless of whether `/learn` exists, so it is an optional cosmetic swap, scheduled in Phase 5
as a low-priority item rather than a correctness requirement.

### Why `index-entries.json` is declared but never hand-edited

Each extension's `index-entries.json` carries a per-file `line_count` that this plan's prose
edits move. Per `plan-format.md`'s coupled-generated-surface obligation, that file's path is
declared in every phase that moves a line count — but the check that detects the drift
(`check-extension-docs.sh` Rule R) is **not commit-blocking in this repository** (no pre-commit
hook is installed), so the obligation's deferral permission applies: reconciliation happens once
in Phase 8 via the regeneration that `deploy-headless.sh` performs as a side effect, never by
hand. The two `core/index-entries.json` *summary* strings naming `/distill` (lines 4169, 4223) are
a different matter — hand-authored content, not a derived count — and are edited directly in
Phase 4 alongside the files they summarize.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3, 4, 5 | -- |
| 2 | 6 | 5 |
| 3 | 7 | 1, 2, 3, 4, 6 |
| 4 | 8 | 7 |

Phases within the same wave can execute in parallel.

### Phase 1:11 Make the email extension's borrowed specification self-contained [COMPLETED]

**Goal**: The email cleanup skill's Stage 7 harvest and its design doc state everything they need
on their own terms, so deleting `skill-learn`/`skill-distill` leaves no unresolvable pointer in a
live (opt-in but built and script-backed) procedure.

**Tasks**:
- [x] Re-read `email/skills/skill-email-cleanup/SKILL.md` Stage 7 and
      `email/context/project/email/design/email-to-memory-preferences.md` in full, and confirm
      which of the 12 measured citations (SKILL.md lines 232, 239, 249, 255, 257; design doc
      lines 23, 213, 283, 293, 314, 331, 419) are genuine content borrows versus provenance
      pointers whose substance the design doc already restates. *(completed: live grep found a
      wider surface than the 12 measured citations — SKILL.md 273, design doc 239/329 also cited
      a deleted path/command; all handled in this phase)*
- [x] Migrate `skill-learn/SKILL.md`'s **Key Term Extraction** (lines 145-158) and **Overlap
      Scoring** (188-199) algorithm detail into the email design doc, as the specification its
      §4.2 near-miss-suggestion step currently cites by reference without restating. This is the
      one genuine orphan the research identified. *(completed: added as a new "Near-miss overlap
      scoring algorithm" subsection under design §4.2)*
- [x] Migrate `skill-learn/SKILL.md`'s **Namespace-Scoped Tally-Arithmetic UPDATE/EXTEND
      (`email/preferences/*` only)** section (233-280) into the email extension. This content is
      email-specific and belongs there regardless of the deletion. *(completed: the operation
      mapping and body template were already self-contained in design §3.5/§4.3; added the one
      missing piece — the Archive-scope tally sub-section shape — as new design §3.6)*
- [x] Resolve the two `skill-distill` provenance citations in the design doc by restating their
      substance on its own terms: line 331's Scoring-Engine "Component 2: Zero-Retrieval Penalty"
      analogy, and line 419's "Purge Sub-Mode 'Tombstone Application'" pointer — note that the
      latter is *already* partly stale, since the tombstone content lives in
      `skill-distill/README.md`'s "Tombstone Field (historical)" section, not in a Purge sub-mode
      of `SKILL.md`. *(completed: both restated inline without naming skill-distill)*
- [x] Rewrite the remaining SKILL.md and design-doc citations so none names a path under
      `agent-system/extensions/memory/`. Keep `/learn` out of the "never a `skill-learn`//`learn`
      dispatch" clause at SKILL.md line 255 only by rephrasing what Stage 7 *does* (direct
      Bash/jq writes), not by naming a deleted command it avoids. *(completed)*
- [x] State the rewrites on their own merits. No "previously", "formerly", "migrated from", or
      other framing relative to an unstated past — `rules/no-record-versioning-in-deliverables.md`
      applies to everything landing under `agent-system/**`. *(completed: confirmed no such
      framing was introduced)*

**Timing**: 1.5-2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts 12 citation occurrences across two email files (SKILL.md lines 232, 239, 249, 255, 257; design doc lines 23, 213, 283, 293, 314, 331, 419), measured at plan time at starting commit `5f7454d2a` by `grep -n 'skill-learn\|/learn\|skill-distill'`. Confirm by re-running that grep over both files before editing; reconcile against live content, not against this number, if it has moved.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set (the source-store form, because `verify-touched.sh` otherwise resolves `run-all.sh` from the stale deployed mirror pre-redeploy); the edits are markdown confined to the email extension with no executable surface, and that one invocation resolves, classifies and runs the narrowed suite pass itself.

**Files to modify**:
- `agent-system/extensions/email/context/project/email/design/email-to-memory-preferences.md` - absorb the Key Term Extraction and Overlap Scoring algorithm detail; restate the two `skill-distill` provenance citations self-containedly; repoint the five remaining `skill-learn` references
- `agent-system/extensions/email/skills/skill-email-cleanup/SKILL.md` - Stage 7: repoint all five `skill-learn` specification citations at the email design doc's own sections
- `agent-system/extensions/email/index-entries.json` - declared per the coupled-generated-surface obligation (this phase's prose edits move the design doc's `line_count`); regenerated in Phase 8, never hand-edited here

**Verification**:
- `grep -rn 'skill-learn\|skill-distill\|/distill\|/learn' agent-system/extensions/email/` returns zero hits.
- The email design doc's §4.2 near-miss-suggestion step resolves to an algorithm stated in a file that will still exist after Phase 7 — confirmed by following the citation to its target heading.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths passes.
- Gates 3, 5 and 13 (the deployed-vs-source drift gates, identified from `gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are **deferred by name to Phase 8**, which performs the redeploy. This phase asserts nothing about them: `email` is a loaded extension, so a committed source-store edit here turns gate 5's content-hash equality red by construction until the redeploy.

---

### Phase 2:22 Make the books extension's `skill-distill` citations self-contained [COMPLETED]

**Goal**: The books review/revise skill and its two sub-mode pattern files state their own shape
without citing a file being deleted.

**Tasks**:
- [x] Rewrite `books/skills/skill-books-review/SKILL.md`'s four `skill-distill` citations
      (lines 10, 50, 74, 83) to state the hub shape, the shared sub-mode skeleton, the
      Watermark-Advance batching rule, and the non-mutating-sub-mode gate deviation on their own
      terms. The books file already states each shape — only the provenance pointer needs to go.
      *(completed)*
- [x] Rewrite `books/context/project/books/patterns/books-revise-submode.md` lines 13 and 23:
      line 13 cites `distill-revise-submode.md` "in the memory extension's own pattern directory"
      as the watermark-mechanism model; line 23 cites `/distill --revise` as co-governed by the
      same rule. State the watermark rule directly and drop `/distill --revise` from the
      co-governed list, leaving `/telemetry --meta` (which the sibling sweep already corrected
      there). *(completed)*
- [x] Rewrite `books/context/project/books/patterns/books-review-submode.md` line 253's
      `.memory/distill-log.json` shape citation to describe the shape itself rather than pointing
      at a log file whose writer is gone. *(completed)*
- [x] Rewrite `books/commands/books.md` lines 7 and 25, both of which position `/books`'s
      sub-mode flag parsing relative to `/distill`'s. *(completed)*
- [x] No record-versioning language, per the same rule named in Phase 1. *(completed: confirmed)*

**Timing**: 1-1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts 8 citation occurrences across four books files (skill-books-review/SKILL.md 10, 50, 74, 83; books-revise-submode.md 13, 23; books-review-submode.md 253; books.md 7, 25), measured at plan time at starting commit `5f7454d2a` by the same grep. Confirm by re-running it over these four files before editing.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set; the edits are markdown confined to the books extension, which is not in this repository's loaded set, so nothing outside that extension's own prose changes.

**Files to modify**:
- `agent-system/extensions/books/skills/skill-books-review/SKILL.md` - restate the four cited shapes self-containedly
- `agent-system/extensions/books/context/project/books/patterns/books-revise-submode.md` - state the watermark rule directly; drop `/distill --revise` from the co-governed list
- `agent-system/extensions/books/context/project/books/patterns/books-review-submode.md` - describe the review-log shape without citing `.memory/distill-log.json`
- `agent-system/extensions/books/commands/books.md` - describe the sub-mode flag-parsing split without reference to `/distill`
- `agent-system/extensions/books/index-entries.json` - declared per the coupled-generated-surface obligation; regenerated in Phase 8, never hand-edited here

**Verification**:
- `grep -rn 'skill-distill\|skill-learn\|/distill\|/learn\|distill-revise-submode\|distill-log' agent-system/extensions/books/` returns zero hits.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's five declared paths passes.
- No drift-gate deferral is owed by this phase specifically: `books` is not in this repository's
  `.claude-extensions.json` loaded set, so these edits do not themselves move the deployed tree.
  Gates 3, 5 and 13 are nonetheless deferred to Phase 8 in aggregate, because Phases 1 and 3-6
  do move it.

---

### Phase 3:33 Retire `memory-nudge.sh` and deregister it everywhere [COMPLETED]

**Goal**: A core-provided, unconditionally registered Stop hook whose entire function is emitting
`Consider: /learn --task N` no longer exists and is named by no registration or inventory.

**Tasks**:
- [x] Confirm the hook's sole function before removing it: read
      `core/hooks/memory-nudge.sh` end to end and verify it does nothing but pattern-match
      lifecycle-completion messages and emit a `/learn` suggestion. If it carries any other
      behaviour, stop and report rather than deleting. *(completed: confirmed, no other
      behaviour)*
- [x] Delete `core/hooks/memory-nudge.sh`. *(completed)*
- [x] Remove its entry from `core/manifest.json`'s `hooks` array (measured at line 573).
      *(completed)*
- [x] Remove its registration from `core/merge-sources/settings-hooks.json` (line 47) and
      `core/root-files/settings.json` (line 132), keeping the surrounding Stop-event hook
      entries intact. *(completed)*
- [x] Update `core/README.md`'s hook listing (line 131) and the hook count on line 129, which
      reads "11 lifecycle hooks" and becomes 10. Confirm the new count by counting
      `core/hooks/*.sh` after the deletion rather than by arithmetic on the old number.
      *(completed with a scope correction: the live pre-deletion count was already 27, not 11 --
      the "11" figure was stale independent of this task. Set both the tree-diagram count and
      the stats-table count to the live post-deletion count, 26, per the plan's own instruction
      to confirm by counting rather than by arithmetic on the old number; also dropped the stats
      table's "memory nudging" phrase from the Hooks row description)*
- [x] Rewrite `core/hooks/events-log-lifecycle.sh`'s two comments (lines 7 and 34) that cite
      `memory-nudge.sh` as the sibling whose subagent-stop discrimination and `task [0-9]+`
      matching this hook mirrors. State the mechanism directly instead. *(completed)*
- [x] Remove `hooks/memory-nudge.sh` from `core/context/standards/shell-strict-mode.md`'s
      Phase 7 remainder classification list (line 98). *(completed)*
- [x] Leave `core/scripts/tests/test-lint-hook-registration-paths.sh`'s four fixture occurrences
      alone: each is a self-contained heredoc plus a `touch`ed fixture file, so the suite passes
      independently of whether the real hook exists. Confirm this by running that suite, not by
      assumption. *(completed: fixtures left untouched; the suite's two non-fixture-related
      findings observed when run via verify-touched.sh were the expected pre-redeploy
      deployed-vs-source drift (deferred to Phase 8) and a one-off unrelated flake in a
      different suite, test-lint-state-writer-boundary.sh, that passed clean on immediate
      re-run and does not touch any file this phase edited)*

**Timing**: 1-1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that `memory-nudge.sh` has exactly four non-fixture citation sites outside the hook itself (`manifest.json` 573, `merge-sources/settings-hooks.json` 47, `root-files/settings.json` 132, `README.md` 131) plus two comment references in `events-log-lifecycle.sh` (7, 34) and one classification-list entry in `shell-strict-mode.md` (98), with four further occurrences confined to `test-lint-hook-registration-paths.sh` fixtures, measured at plan time at starting commit `5f7454d2a` via `grep -rn 'memory-nudge' agent-system/extensions/`. Confirm by re-running that grep before deleting the hook. This hypothesis deliberately EXCLUDES editing the four test fixtures; no task in this phase requires editing them -- the phase's instruction is to run that suite and confirm it passes unchanged.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set, together with `bash agent-system/extensions/core/scripts/lint/lint-hook-registration-paths.sh`, which is the specific check that asserts every hook registered in the deployed settings resolves to a real file -- the enumerated one-hop dependent set of a hook deregistration being exactly the manifest plus both settings surfaces.

**Files to modify**:
- `agent-system/extensions/core/hooks/memory-nudge.sh` - delete (exists at the starting commit; confirmed)
- `agent-system/extensions/core/manifest.json` - remove the `memory-nudge.sh` entry from the `hooks` array
- `agent-system/extensions/core/merge-sources/settings-hooks.json` - remove the Stop-event registration
- `agent-system/extensions/core/root-files/settings.json` - remove the Stop-event registration
- `agent-system/extensions/core/README.md` - hook listing and hook count
- `agent-system/extensions/core/hooks/events-log-lifecycle.sh` - rewrite the two comments citing the deleted hook
- `agent-system/extensions/core/context/standards/shell-strict-mode.md` - remove the deleted hook from the Phase 7 remainder list
- `agent-system/extensions/core/index-entries.json` - declared per the coupled-generated-surface obligation (this phase moves `shell-strict-mode.md`'s `line_count`); regenerated in Phase 8, never hand-edited here

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-hook-registration-paths.sh` passes, and
  `bash agent-system/extensions/core/scripts/tests/test-lint-hook-registration-paths.sh` passes.
- `grep -rn 'memory-nudge' agent-system/extensions/` returns only the four
  `test-lint-hook-registration-paths.sh` fixture occurrences, and that suite passes.
- `core/README.md`'s stated hook count equals `ls agent-system/extensions/core/hooks/*.sh | wc -l`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's eight declared paths passes.
- Gates 3, 5 and 13 are **deferred by name to Phase 8**: `core` is loaded, so this phase's
  committed edits turn gate 5's content-hash equality and gate 13's orphan detection red by
  construction until the redeploy. No clean pass is asserted on them here.

---

### Phase 4:44 Repoint core's live `/distill` and `/learn` routing recommendations [COMPLETED]

**Goal**: No loaded command's own specification instructs a user or an agent to invoke a deleted
command. This is the highest-severity residual class in the corpus — an executable instruction,
not stale prose.

**Tasks**:
- [x] `core/commands/telemetry.md` lines 111 and 118: both "Funnel any actionable finding to..."
      lists name `/distill --revise` and/or `/learn` as funnel targets. Rewrite each to name only
      targets that exist. Where the only honest remaining target for a memory-capture finding is
      the hosted store's own write path, say so by naming that path
      (`mcp__sapience__sapience_remember`, or the postflight note mechanism in
      `scripts/postflight-sapience-notes.sh`), never by inventing a command. *(completed)*
- [x] `core/context/patterns/telemetry-dream-submode.md` lines 13, 20, 91, 103, 136: rewrite the
      charter boundary (13), the funnel targets (20), the on-screen suggested-next-step string
      (91), the index-regeneration ownership claim (103), and the classification-ownership
      disclaimer (136). Line 91 is user-visible output text, so it must name a real next step.
      *(completed)*
- [x] `core/context/patterns/telemetry-review-submode.md` lines 11, 13, 70, 72: rewrite the
      distinction from `/distill`'s `report` sub-mode (11), the funnel-target list (13), and the
      two on-screen recommendation strings (70, 72). Lines 70 and 72 are user-visible output.
      *(completed)*
- [x] `core/context/standards/telemetry-guardrails.md` lines 4 and 175: line 4 declares the
      file's scope as governing `/telemetry` **and** `/distill`; narrow it to `/telemetry` alone
      plus any other still-live consumer. Line 175 names the memory extension's distillation
      skill as a citing consumer; remove that consumer from the list. *(completed: no other
      still-live consumer found, so line 4 narrows to /telemetry alone)*
- [x] `core/context/patterns/context-discovery.md` line 357: remove `/learn` from the
      "Domain-specific commands (OK in `project/*` entries)" prose allowlist. Confirmed
      doc-only — no code-level counterpart array enforces this list, so no script change pairs
      with it. *(completed)*
- [x] `core/index-entries.json` lines 4169 and 4223: both are hand-authored `summary` strings
      (for `telemetry-guardrails.md` and `telemetry-review-submode.md`) that name `/distill`.
      Edit the summary text directly here; this is authored content, distinct from the derived
      `line_count` reconciliation deferred to Phase 8. Confirm the file still parses as JSON
      after the edit. *(completed, confirmed valid JSON)*
- [x] No record-versioning language, per the rule named in Phase 1. *(completed: confirmed)*

**Timing**: 1.5-2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts exactly 15 citation occurrences across 6 files (telemetry.md 2, telemetry-dream-submode.md 5, telemetry-review-submode.md 4, telemetry-guardrails.md 2, context-discovery.md 1, index-entries.json 2), measured at plan time at starting commit `5f7454d2a` by `grep -rnE '(/distill|/learn|skill-distill|skill-learn|memory extension)'`. Confirm by re-running that same grep over these six files before editing; if the count has moved, reconcile against live content rather than against this number.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set; every edit is prose or an authored JSON `summary` string in core context files with no executable surface, and no symbol, signature or registration changes.

**Files to modify**:
- `agent-system/extensions/core/commands/telemetry.md` - rewrite both funnel-target lists
- `agent-system/extensions/core/context/patterns/telemetry-dream-submode.md` - charter boundary, funnel targets, user-visible next-step string, index-regeneration ownership, classification-ownership disclaimer
- `agent-system/extensions/core/context/patterns/telemetry-review-submode.md` - sub-mode distinction, funnel-target list, two user-visible recommendation strings
- `agent-system/extensions/core/context/standards/telemetry-guardrails.md` - narrow the scope declaration; drop the deleted citing consumer
- `agent-system/extensions/core/context/patterns/context-discovery.md` - remove `/learn` from the domain-specific command allowlist prose
- `agent-system/extensions/core/index-entries.json` - edit the two authored `summary` strings naming `/distill`; the derived `line_count` fields this phase also moves are reconciled in Phase 8, never hand-edited here

**Verification**:
- `grep -rnE '/distill|/learn' agent-system/extensions/core/commands/telemetry.md agent-system/extensions/core/context/patterns/telemetry-dream-submode.md agent-system/extensions/core/context/patterns/telemetry-review-submode.md agent-system/extensions/core/context/standards/telemetry-guardrails.md agent-system/extensions/core/context/patterns/context-discovery.md` returns zero hits.
- `jq empty agent-system/extensions/core/index-entries.json` succeeds, and no `summary` field in it names `/distill` or `/learn`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's six declared paths passes.
- Gates 3, 5 and 13 are **deferred by name to Phase 8** for the same construction reason given in Phase 3.

---

### Phase 5:55 Repoint core's remaining structural citations [COMPLETED]

**Goal**: Core's scripts, schemas, formats and guides carry no citation into the memory extension,
and the two actively-wrong claims among them (the `.memory/**` write-coverage claim and the
`/todo` consumption claim) are corrected rather than merely reworded.

**Tasks**:
- [x] `core/scripts/validate-context-budgets.sh` line 367: remove `"/learn"` and `"/distill"`
      from the `dlc_direct_commands` JSON array, leaving the remaining ten entries and the array's
      JSON validity intact. *(completed)*
- [x] `core/scripts/sweep-invalidated-claims.sh` line 27: the header comment names
      `/distill --learn`'s retroactive batch sweep as the mechanism performing the positive
      direction (a recorded finding reaching the next task that would otherwise rediscover it).
      Research established there is **no successor anywhere**, so **state plainly that nothing
      currently performs this positive-direction propagation** — do not name a plausible
      replacement. *(completed)*
- [x] `core/scripts/context-reachability.sh` line 125: reword the comment so it does not
      attribute `history.jsonl`'s prompt-level granularity to "the memory extension". *(completed)*
- [x] `core/scripts/lib/task-reference-patterns.sh` lines 60 and 66: line 60 attributes
      `.memory/**` provenance-field writes to `/learn`; line 66 calls `.memory/` "the vault root
      the memory extension declares in its manifest". Both must be restated: `.memory/` survives
      as deployed data with the email extension's Stage 7 as its remaining writer, and that is
      what the path-level exemption is actually keyed on now. *(completed)*
- [x] `core/context/standards/task-reference-exemptions.md` lines 59, 68, 102-103: **correct, do
      not reword.** Line 102's "`.memory/**` coverage, empirically verified" claim rests on
      `skill-learn` writing through the `Write` tool, so the `validate-no-task-references.sh`
      PreToolUse gate covered it. The remaining writer (email Stage 7) uses Bash/jq explicitly,
      which that gate does **not** intercept — so the claim becomes false, not stale. Either
      state the Bash/jq path's actual non-coverage, or drop the "empirically verified" framing
      because it can no longer be verified against any live writer. Lines 59 and 68 carry the
      same `/learn`/manifest attributions and need the same correction. *(completed: stated the
      actual Bash/jq non-coverage)*
- [x] `core/context/formats/return-metadata-file.md`: four edits. Line 178 cites
      `skill-distill/SKILL.md` as where `memory_health`'s `healthy` value lives; line 181 cites
      `memory/skills/skill-learn/SKILL.md`'s four `"status": "completed"` occurrences. Lines 521,
      548 and 574 each assert `/todo` consumes `memory_candidates` during archival — **correct
      all three to state the field has no live consumer**, per the `memory_candidates` ruling in
      `## Decisions`. Confirm the false claim before correcting it by grepping `commands/todo.md`,
      `scripts/generate-todo.sh` and `context/reference/todo-archival-reference.md` for
      `memory_candidates`; all three carried zero hits at plan time. *(completed: zero hits
      reconfirmed; line 178's citation dropped, line 181's now-moot forensic paragraph removed
      entirely since it has no ongoing documentation value once the file it disambiguates no
      longer exists; all three /todo claims corrected)*
- [x] `core/context/reference/state-management-schema.md` line 352: reword the claim that the
      event store is "a separate, still-live surface the memory extension's `/distill --revise`/
      `--meta`" consumes. Only `/telemetry --meta` remains, and per the events ruling in
      `## Decisions` it does not yet admit `conclusion_proposal_recorded` as a candidate — state
      that honestly rather than implying a live consumer. *(completed)*
- [x] `core/context/guides/manifest-routing-schema.md` line 240: the routing-table worked example
      row `| memory | skill-learn | learn-agent | ... |` uses the memory extension as its
      illustration. Replace the row with a still-live extension exhibiting the same
      direct-execution shape, or remove it if another row already demonstrates that shape.
      *(completed: removed — no other still-live task_type cleanly exhibits the identical
      no-dedicated-agent shape, and the plan named removal as an acceptable alternative; the
      table's remaining two rows still adequately illustrate the sed-derivation hazard)*
- [x] `core/docs/guides/creating-extensions.md` line 1026: reword the topic-taxonomy example so
      it does not derive from "the memory extension's" memory-index `topic` field. *(completed)*
- [x] `core/context/config/orchestrator-context-budget.json` line 21: the `note` field's
      byte-recovery provenance cites `memory/EXTENSION.md` and
      `context/project/memory/distill-usage.md`, both being deleted. Reword the note so it cites
      no deleted path. Confirm the file still parses as JSON. The `baseline_bytes` figure itself
      needs no change: the deletion can only reduce measured eager context, and the regression
      check fails only **above** baseline. *(completed, confirmed valid JSON, baseline_bytes
      unchanged)*
- [x] Low priority, cosmetic only: `core/scripts/tests/test-validate-no-task-references.sh`
      lines 204/206 use `/learn --task 142` as a category-6 fixture. The lint does not verify
      command existence, so the suite passes either way. Swap to a still-live command only if it
      costs nothing; skip it otherwise and say so. *(completed: swapped to `/spawn --task 142`,
      cost-free since the lint does not verify command existence)*
- [x] No record-versioning language, per the rule named in Phase 1. *(completed: confirmed; two
      historical-account mentions of "the now-deleted memory extension" were kept as deliberate,
      clearly-marked historical accounts per the exemption, not as unmarked draft-versioning
      narration)*

**Timing**: 2-2.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts 11 files carrying citations, two of which (`task-reference-exemptions.md` lines 59/68/102-103 and `return-metadata-file.md` lines 178/181/521/548/574) need correction rather than rewording, measured at plan time at starting commit `5f7454d2a`. The `/todo`-consumes-`memory_candidates` claim was separately falsified by a zero-hit grep for `memory_candidates` across `commands/todo.md`, `scripts/generate-todo.sh` and `context/reference/todo-archival-reference.md`. Re-confirm both the citation set and that zero-hit grep before editing.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set, which reaches `task-reference-patterns.sh`'s own suite and the suites of its two consuming scripts -- the enumerated direct dependents of the one sourced library this phase edits.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-context-budgets.sh` - drop `/learn` and `/distill` from `dlc_direct_commands`
- `agent-system/extensions/core/scripts/sweep-invalidated-claims.sh` - header comment: state plainly that nothing performs the positive-direction sweep
- `agent-system/extensions/core/scripts/context-reachability.sh` - reword the `history.jsonl` granularity comment
- `agent-system/extensions/core/scripts/lib/task-reference-patterns.sh` - restate the `.memory/**` exemption's basis on its surviving writer
- `agent-system/extensions/core/context/standards/task-reference-exemptions.md` - correct the `.memory/**` write-coverage claim, which becomes false rather than stale
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - two `skill-distill`/`skill-learn` citations plus three false `/todo`-consumes-`memory_candidates` assertions
- `agent-system/extensions/core/context/reference/state-management-schema.md` - line 352's event-store consumer claim (the `memory_health` rows at lines 72 and 623 belong to Phase 6)
- `agent-system/extensions/core/context/guides/manifest-routing-schema.md` - replace or remove the `memory` routing-table worked-example row
- `agent-system/extensions/core/docs/guides/creating-extensions.md` - reword the topic-taxonomy example
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - reword the `note` field's byte-recovery provenance so it cites no deleted path
- `agent-system/extensions/core/scripts/tests/test-validate-no-task-references.sh` - optional cosmetic fixture swap; skip if not free
- `agent-system/extensions/core/index-entries.json` - declared per the coupled-generated-surface obligation (this phase moves four indexed files' `line_count`); regenerated in Phase 8, never hand-edited here

**Verification**:
- `bash agent-system/extensions/core/scripts/validate-context-budgets.sh` passes, and its
  `dlc_direct_commands` array parses with exactly ten entries, neither of them `/learn` or
  `/distill`.
- `jq empty agent-system/extensions/core/context/config/orchestrator-context-budget.json` succeeds.
- `bash agent-system/extensions/core/scripts/tests/test-task-reference-patterns-lib.sh`,
  `test-sweep-invalidated-claims.sh`, `test-check-task-references.sh` and
  `test-validate-no-task-references.sh` all pass.
- No file in this phase's declared set contains `/distill`, `/learn`, `skill-distill`,
  `skill-learn`, `learn-agent` or "memory extension", except the deliberately-retained
  `test-validate-no-task-references.sh` fixture if the cosmetic swap was skipped — in which case
  the skip is recorded explicitly.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths passes.
- Gates 3, 5 and 13 are **deferred by name to Phase 8** for the same construction reason given in Phase 3.

---

### Phase 6:66 Retire `memory_health` from the schema, the validator, and live state [COMPLETED]

**Goal**: A state field documented as maintained by a command that no longer exists is removed
from the schema, the validator's known-field set, the prose reference and live state, in one
coherent change that cannot leave the schema and the validator in drift.

**Tasks**:
- [x] Remove the `memory_health` object property from
      `core/context/schemas/state-schema.json` (measured at line 83, description at line 85).
      *(completed)*
- [x] Remove `memory_health` from `core/scripts/validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS`
      array (line 857). This MUST land in the same commit as the schema edit:
      `test-validate-state.sh`'s schema-to-validator drift test asserts the two key sets are
      byte-equal as sorted sets in both directions, so either edit alone fails it. *(completed;
      confirmed both edits land in the same phase commit)*
- [x] Remove `core/context/reference/state-management-schema.md`'s `memory_health` row (line 72)
      and rewrite line 623's `build_errors` description, which cites
      `memory_health.last_distilled` as its nullable-field-pattern analogy. Pick a surviving
      nullable field as the analogy, or state the pattern without one. *(completed: retargeted
      the analogy at the surviving `default_task_type` nullable field, in both this file and
      state-schema.json's own identical build_errors description)*
- [x] Rewrite `core/scripts/assess-repo-health.sh` line 51's comment, which cites the same
      `memory_health.last_distilled` nullable-field pattern. *(completed, same retargeted
      analogy)*
- [x] Extend `core/scripts/migrate-state-legacy-fields.sh` to retire `memory_health` alongside
      the three top-level fields it already retires. Preserve its existing hard constraints
      exactly: every dropped value printed to stdout in full under an explicit heading **before**
      the write; the write routed exclusively through a deployed `state-write.sh`; idempotent on a
      second run; `--dry-run` writes nothing. Update its header comment block to describe the
      fourth retired field. *(completed)*
- [x] Run the extended migration against this repository's `specs/state.json`, `--dry-run` first,
      then for real, and keep the stdout no-information-loss record. The live values at plan time
      were `last_distilled: 2026-09-18T22:55:46Z`, `distill_count: 3`, `total_memories: 8`,
      `never_retrieved: 0`, `health_score: 100`, `status: healthy`; confirm against live state
      before the write rather than trusting these. *(completed: live values confirmed identical
      to the plan's carried figures before the write; dry-run then real run both captured in
      this phase's progress notes)*
- [x] Re-run the migration a second time and confirm it reports nothing to migrate and exits 0,
      proving idempotence survived the extension. *(completed: second run reported "Nothing to
      migrate" and exited 0)*
- [x] *(deviation, recorded)* `core/context/formats/return-metadata-file.md`'s `healthy` row
      (edited in Phase 5 to drop its `skill-distill/SKILL.md` citation) still pointed at
      `memory_health` as the colliding field. Since this phase retires `memory_health` entirely,
      that citation would now name a nonexistent field; repointed it at `repository_health.status`
      instead, which also carries `healthy` as an enum member and is still live.

**Timing**: 1.5-2 hours

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts 5 `memory_health` citation sites (`state-schema.json` 83/85, `validate-state.sh` 857, `state-management-schema.md` 72 and 623, `assess-repo-health.sh` 51) plus the live object in `specs/state.json`, measured at plan time at starting commit `5f7454d2a` via `grep -rn 'memory_health' agent-system/extensions/ specs/state.json`. Re-run that grep before editing; a sixth site means the drift test's blast radius is wider than assumed and must be inspected first.

**Tier Justification**: this phase changes the global `state.json` schema contract and the
validator that every lifecycle script's state read is gated by, and writes live state — a
cross-cutting surface that no module-local or one-hop-dependent build covers, since a schema
property removal that leaves `KNOWN_TOP_LEVEL_FIELDS` or any consuming repo's live state out of
step breaks state validation system-wide rather than in an enumerable dependent set.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - remove the `memory_health` property
- `agent-system/extensions/core/scripts/validate-state.sh` - remove `memory_health` from `KNOWN_TOP_LEVEL_FIELDS`
- `agent-system/extensions/core/context/reference/state-management-schema.md` - remove the field's row; rewrite line 623's nullable-field cross-reference (also declared by Phase 5 for its line 352 edit, which is why this phase depends on 5)
- `agent-system/extensions/core/scripts/assess-repo-health.sh` - rewrite the nullable-field-pattern comment
- `agent-system/extensions/core/scripts/migrate-state-legacy-fields.sh` - extend to retire a fourth top-level field, preserving the no-information-loss, deployed-`state-write.sh`, idempotence and `--dry-run` constraints
- `specs/state.json` - remove the live `memory_health` object, written only via the extended migration through a deployed `state-write.sh`, never by hand
- `agent-system/extensions/core/index-entries.json` - declared per the coupled-generated-surface obligation; regenerated in Phase 8, never hand-edited here

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` passes, **including**
  its schema-to-validator drift test asserting `state-schema.json`'s top-level property key set
  equals `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS` as sorted sets in both directions.
- `bash .claude/scripts/validate-state.sh` passes against the migrated `specs/state.json` with no
  unknown-top-level-field finding.
- `bash agent-system/extensions/core/scripts/tests/test-assess-repo-health.sh` passes.
- A second run of the extended migration reports nothing to migrate and exits 0.
- The migration's stdout no-information-loss record for the dropped `memory_health` object is
  captured in the phase's own notes.
- `grep -rn 'memory_health' agent-system/extensions/ specs/state.json` returns zero hits.
- Under `/orchestrate` this phase's `full` declaration is discharged in-dispatch by
  `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths,
  with the complete gate set explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run here. Gates 3, 5 and 13 are
  additionally **deferred by name to Phase 8**, which performs the redeploy.

---

### Phase 7:77 Delete the memory extension and its inventory row [COMPLETED]

**Goal**: `agent-system/extensions/memory/` does not exist, and the extension inventory no longer
lists it.

**Tasks**:
- [x] Re-confirm, immediately before deleting, that the four safety conditions still hold:
      `memory` is absent from `.claude-extensions.json`'s loaded set; no other extension's
      `manifest.json` names `memory` in its `dependencies` array; no file under
      `agent-system/extensions/` outside `memory/` still cites a path inside it; and Phases 1-6
      have landed. If any condition fails, stop and report rather than deleting. *(completed:
      all four confirmed; condition 3 initially failed on one hit -- the email design doc's
      §1.3 rejected-alternatives bullet citing the live memory/manifest.json path -- fixed
      in-place before proceeding, recorded as a deviation below)*
- [x] Delete `agent-system/extensions/memory/` recursively — 32 files at plan time, including
      `commands/{distill,learn}.md`, `skills/skill-{distill,learn}/`, the two `patterns/`
      sub-mode specifications, four `scripts/bootstrap-harvest*.sh`, the `data/.memory/`
      templates, `index-entries.json`, `manifest.json`, `EXTENSION.md` and `README.md`.
      *(completed: 32 files reconfirmed immediately before deleting, matching exactly)*
- [x] Remove the `| memory | - | Learning and knowledge management | ... |` row from
      `agent-system/extensions/README.md`'s Available Extensions table (measured at line 40,
      confirmed present at the starting commit). *(completed)*
- [x] Confirm the extension's own `index-entries.json` went with the directory, so no separate
      index-row removal is needed — the context index rows for `project/memory/**` are declared
      by that file alone. *(completed: confirmed, no stray project/memory rows in any other
      extension's index-entries.json)*
- [x] *(deviation, recorded)* A corpus-wide re-grep beyond condition 3's literal path-citation
      scope (the three `/distill`/`/learn` command-name residuals flagged during the Phase 7
      safety check -- see Phase 7's own handoff) was fixed here rather than deferred to Phase 8,
      since the fix was already in hand: `literature/agents/literature-agent.md`,
      `cslib/skills/skill-pr-review-implementation/SKILL.md`, and
      `cslib/skills/skill-pr-review-research/SKILL.md`. `lint-dead-command-recommendations.sh`
      now reports 0 violations (was 2 before this fix).

**Timing**: 0.5-1 hour

**Depends on**: 1, 2, 3, 4, 6

**Verification Tier**: interface

**Scope Hypothesis**: the extension comprises exactly 32 files, measured at plan time at starting commit `5f7454d2a` via `find agent-system/extensions/memory -type f | wc -l`. Confirm by re-running that count immediately before deleting; a different count means something was added or removed since plan time and must be inspected rather than deleted blind. This hypothesis excludes any file outside `agent-system/extensions/memory/`, and no task in this phase requires touching one other than `agent-system/extensions/README.md`, which is declared separately below.

**Tier Justification**: the covering check is `bash agent-system/extensions/core/scripts/verify-touched.sh` invoked once over this phase's whole declared `Files to modify` path set, together with `lint-extension-readme-table.sh`, `lint-dead-command-recommendations.sh` and `context-reachability.sh` run directly -- the three repository-specific checks that assert on the extension-directory set, the README table and the valid-command enumeration, and which `verify-touched.sh` cannot itself name for a whole-directory deletion.

**Files to modify**:
- `agent-system/extensions/memory/` - delete recursively (exists at the starting commit; 32 files confirmed)
- `agent-system/extensions/README.md` - remove the `memory` row from the Available Extensions table (row confirmed present at line 40 at the starting commit; if it is absent when this phase runs, record that and skip the edit rather than inventing a target)

**Verification**:
- `test ! -e agent-system/extensions/memory` succeeds.
- `bash agent-system/extensions/core/scripts/lint/lint-extension-readme-table.sh` reports 0
  violations, with the directory count and table-row count equal and each one lower than the
  starting-commit baseline of 24.
- `bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` reports
  **Total violations: 0** with its valid-command enumeration dropped from 52 to 50. The unrelated
  `/sheet` structural FINDING stays **baseline-unchanged at 1**.
- `bash agent-system/extensions/core/scripts/context-reachability.sh` reports
  `zero_reference_count: 0`, matching the starting-commit baseline.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths passes.
- Gates 3, 5 and 13 remain **deferred by name to Phase 8**.

---

### Phase 8:88 Redeploy, sweep for residuals, and close out [COMPLETED]

**Goal**: The deployed tree carries no memory extension, every generated surface this task moved
is reconciled, and the residual sweep is run with a pattern family independent of the one that
produced the phase file lists.

**Tasks**:
- [x] Redeploy via `deploy-headless.sh` using the bounded-wait idiom:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool timeout set to
      600000 (`context/patterns/external-process-wait.md` Rule 1). This regeneration also repairs
      every `index-entries.json` `line_count` the earlier phases moved — the deferred
      reconciliation those phases declared. *(completed with a scope correction: the default
      non-destructive resync mode left an orphaned, undeclared `.claude/hooks/memory-nudge.sh`
      on disk -- it never removes anything by design -- so `deploy-headless.sh --wipe` was used
      instead, the sanctioned destructive mode that snapshots settings, `rm -rf .claude`,
      reloads every active extension, and restores settings. Verification: PASS -- 42 check(s),
      0 failure(s))*
- [x] Confirm the deployed tree no longer carries a memory extension: no
      `.claude/commands/{distill,learn}.md`, no `.claude/skills/skill-{distill,learn}/`, no
      `.claude/context/project/memory/`, no `.claude/hooks/memory-nudge.sh`, and no
      `project/memory/**` or `memory-nudge` row in `.claude/context/index.json` or
      `.claude/settings.json`. *(completed, all confirmed absent)*
- [x] Run the residual sweep with a **different pattern family** from the one that produced the
      phase file lists: a case-insensitive bare-token scan for `distill`, `skill-learn`,
      `learn-agent`, `memory-nudge` and `memory_health` across
      `agent-system/** --include=*.md --include=*.json --include=*.sh --include=*.lua`, with no
      leading-slash or trailing-delimiter anchors. Classify **every** hit explicitly — repointed,
      false positive with the reason, or a deliberate historical account marked as such — and
      record the full residual classification in the implementation summary. Zero unclassified
      hits is the bar; a non-empty but fully-typed residual is an acceptable outcome, silence is
      not. *(completed: full classification recorded in the implementation summary; one genuine
      residual found and fixed -- events-format.md's reflection producer-status note still
      attributed a live "still reference" claim to the deleted memory extension's query
      recipes; repointed to /telemetry --meta, the actual live reader)*
- [x] Record the three disposition rulings and the three capability losses from `## Decisions` in
      the implementation summary, and surface the two recommended follow-up records: widening
      `/telemetry --meta`'s candidate identification to admit `conclusion_proposal_recorded`
      (637 events, 2026-11-12 to 2026-12-01, growing), and retiring or repointing
      `memory_candidates` emission. *(completed, see the summary)*
- [x] Run the verification set below. *(completed with one process note: `deploy-headless.sh`'s
      own mandatory inline `verify-deploy.sh --skip-slow` pass already ran the complete 42-check
      gate battery as an unavoidable side effect of the redeploy step above, landing
      `PASS -- 42 check(s), 0 failure(s)` -- this already covers gates 3/5/13 (now green
      post-redeploy) and 4/24/26 at or below their starting-commit baselines. Per the dispatch's
      Batch Gate Deferral directive's "NO ADDITIONAL FULL SWEEP" rule, a second, separate
      `verify-deploy.sh --only-gate ...` invocation was not issued; the already-obtained clean
      result is cited below instead of re-running the same battery)*
- [x] *(deviation, recorded)* The named test suite `test-task-reference-patterns-lib.sh`,
      `test-sweep-invalidated-claims.sh`, `test-check-task-references.sh`,
      `test-validate-no-task-references.sh`, and `test-assess-repo-health.sh` checks all passed
      cleanly, but `test-lint-hook-registration-paths.sh` surfaced a genuine regression Phase 3's
      "leave the four fixture occurrences alone" assumption did not anticipate: three of its four
      fixtures (case 20's shape-(b), case 21/SPSDemo's shape-(c), and case 23b's
      theorem_proving_in_lean4 measured-clean exemplar) are frozen snapshots of real external
      repos' deployed `settings.json` compared against THIS repo's own LIVE declared hook set,
      not fixtures independent of it -- after `memory-nudge.sh`'s removal they legitimately
      started failing. Fixed by dropping each snapshot's own stale `memory-nudge.sh` Stop-hook
      line with an explanatory comment; the fourth (harmless, unused touch-list entry) was left
      alone. `deploy-headless.sh` was re-run as a genuinely new final step afterward, per the
      Deploy Ordering contract, since this was a source-store edit landing after the first
      redeploy. Suite now passes 32/32.

**Timing**: 1-1.5 hours

**Depends on**: 7

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, declared with the reserved sentinel per `plan-format.md`'s whole-tree-claim declaration rule
- `agent-system/extensions/email/index-entries.json` - `line_count` reconciliation, written by the regeneration, never by hand
- `agent-system/extensions/books/index-entries.json` - `line_count` reconciliation, written by the regeneration, never by hand
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation, written by the regeneration, never by hand

**Verification**:
- `deploy-headless.sh` completes with its own verification clean.
- Gates 3, 5 and 13 — the deployed-vs-source drift gates deferred by name from Phases 1 and 3-6 —
  now pass: `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13` reports no failures. This
  is the plan's single legitimate assertion point for those three gates.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4,24,26` reports no failures, matching the
  starting-commit baselines (gate 4 no findings; gate 24 zero violations with the `/sheet`
  structural finding baseline-unchanged at 1; gate 26 zero violations).
- `bash .claude/scripts/context-reachability.sh` reports `zero_reference_count: 0`.
- The residual sweep's classification is complete: every hit typed, none unclassified.
- As the plan's final phase under `/orchestrate`, this phase's own in-dispatch obligation is
  `bash .claude/scripts/verify-touched.sh` over this task's touched paths, plus an explicit
  deferral of the complete gate set to the orchestration close
  (`context/contracts/batch-gate-stage.md`) — not an independent full-battery invocation here.

---

## Testing & Validation

- [x] `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5,13,24,26` passes, matching every
      starting-commit baseline recorded in `### Carried-figure re-derivation`. *(discharged by
      deploy-headless.sh's own inline verify-deploy.sh --skip-slow pass: PASS -- 42 check(s),
      0 failure(s), covering all six named gates; a separate --only-gate invocation was not
      issued per the Batch Gate Deferral directive's NO ADDITIONAL FULL SWEEP rule)*
- [x] `lint-dead-command-recommendations.sh`: 0 violations, valid-command enumeration 50 (down
      from 52), `/sheet` structural finding baseline-unchanged at 1. *(confirmed)*
- [x] `lint-extension-readme-table.sh`: 0 violations, directory count equals table-row count.
      *(confirmed: 23 == 23)*
- [x] `lint-hook-registration-paths.sh` passes, and `core/README.md`'s stated hook count matches
      `ls agent-system/extensions/core/hooks/*.sh | wc -l`. *(confirmed: 0 violations; 26 == 26)*
- [x] `context-reachability.sh`: `zero_reference_count: 0`. *(confirmed)*
- [x] `test-validate-state.sh` passes including the schema-to-validator drift test;
      `validate-state.sh` passes against the migrated `specs/state.json`. *(confirmed: 104/104;
      0 failed checks against live state)*
- [x] `test-task-reference-patterns-lib.sh`, `test-sweep-invalidated-claims.sh`,
      `test-check-task-references.sh`, `test-validate-no-task-references.sh`,
      `test-lint-hook-registration-paths.sh`, `test-assess-repo-health.sh` all pass. *(confirmed,
      all green; `test-lint-hook-registration-paths.sh` required the fixture fix recorded as a
      Phase 8 deviation above before reaching 32/32)*
- [x] `agent-system/extensions/memory/` does not exist; the deployed tree carries no memory
      extension in `commands/`, `skills/`, `context/project/`, `hooks/`, `context/index.json` or
      `settings.json`. *(confirmed)*
- [x] The extended `migrate-state-legacy-fields.sh` is idempotent: a second run reports nothing
      to migrate and exits 0. *(confirmed, re-checked again at Phase 8 close)*
- [x] `jq empty` succeeds on every JSON file this task edited. *(confirmed across all edited
      JSON files)*
- [x] The residual sweep's independent-pattern classification is complete, with every hit typed.
      *(completed, see the summary's full classification table)*

## Artifacts & Outputs

- `specs/706_delete_memory_extension_and_repoint_refs/plans/01_delete-memory-extension-plan.md` (this file)
- `specs/706_delete_memory_extension_and_repoint_refs/summaries/01_delete-memory-extension-summary.md` — must record: the full residual classification from Phase 8, the three disposition rulings, the three accepted capability losses, the `migrate-state-legacy-fields.sh` no-information-loss stdout record for the dropped `memory_health` object, and the two recommended follow-up records.
- `agent-system/extensions/memory/` removed (32 files)
- `agent-system/extensions/core/hooks/memory-nudge.sh` removed
- `agent-system/extensions/core/scripts/migrate-state-legacy-fields.sh` extended to a fourth retired field
- Content migrated into the email extension: Key Term Extraction, Overlap Scoring, and the email-specific Namespace-Scoped Tally-Arithmetic specification
- A regenerated deployed `.claude/` tree carrying no memory extension

## Rollback/Contingency

The task's work is committed per phase, so the ordinary contingency is a forward fix on the
phase that failed rather than a tree-wide revert. Two phases warrant a named fallback:

- **Phase 6** is the only phase that writes live state. If the extended migration misbehaves, the
  no-information-loss stdout record it prints *before* writing contains the full dropped
  `memory_health` object, so the field can be restored by hand from that record through a
  deployed `state-write.sh`. `--dry-run` is run first precisely so this never becomes necessary.
- **Phase 7** is irreversible within the working tree but fully recoverable from git: the
  deletion is one commit, so `git revert` of that commit restores all 32 files. Because Phase 7
  depends on Phases 1-6, a revert of Phase 7 alone leaves the repointed citations in place and
  the extension restored — a consistent, if redundant, state.

If a genuine working-tree rollback that would discard uncommitted work is needed at any phase,
take the snapshot first per `context/contracts/recovery.md`'s rollback rung, using the
invocation shape documented there (including its out-of-scope override flag), then retry the
destructive command. Do not emit a bare precautionary snapshot as a routine start-of-phase step;
for an ordinary defensive checkpoint before risky work, use the durable non-reverting
`--no-revert` form instead.
