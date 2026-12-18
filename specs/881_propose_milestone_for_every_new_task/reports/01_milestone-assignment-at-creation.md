# Research Report: Task #881

**Task**: 881 - Propose a milestone for every new task, with none as an explicit choice
**Started**: 2026-12-17T17:20:00Z
**Completed**: 2026-12-17T17:52:00Z
**Effort**: ~3-5h implementation across 5 creation surfaces + 1 new pattern file
**Dependencies**: 559 (serialization, shares `multi-task-creation-standard.md`)
**Sources/Inputs**: - Codebase (source store `agent-system/extensions/core/`), live `specs/state.json` in this repository and in `/home/benjamin/Projects/Sapience/sf1-engine`, no web search
**Artifacts**: - `specs/881_propose_milestone_for_every_new_task/reports/01_milestone-assignment-at-creation.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The premise is re-derived and holds, worse than recorded.** Measured 2026-12-17: **41 of 92**
  open tasks here are in no milestone (the record said 38 of 79), and **27 of 49** in
  `sf1-engine` (the record said 22 of 55). Every unplaced open task is unplaced with respect to
  every milestone, closed ones included — there is no "placed in a closed milestone" population.
- **The whole pattern can be built on evidence the creation surfaces already compute.** Every
  one of the five surfaces already runs `audit-task-proposals.sh` (Multi-Task Creation Standard
  Component 4b, Required), whose open-side verdicts carry `project_number` **and**
  `shared_paths`. That delivers ranking signal 2 (file_scope shared with members) for free —
  including on single-create `/task`, which declares no `file_scope` of its own but already
  derives an audit-only one by path extraction from the description.
- **Ranking signal 1 (dependency on a member) is absent on the `/task` single-create path** and
  present everywhere else; signal 3 (same topic) is the weakest and, measured here, is
  *ambiguous roughly half the time* — `agent-system` alone spans 8 open milestones.
- **Measured cascade yield** on the 41 currently-unplaced open tasks, ranking dependency ->
  file_scope -> topic and stopping at the first rank that is non-empty: **12 clear single
  candidate (29%)**, **16 ambiguous (39%)**, **13 no evidence at all (32%)**. So `/task`'s
  "state it, do not ask" path fires on under a third of creations and the none-first path on
  about a third — the design's three branches are all genuinely load-bearing.
- **Membership has exactly one home and it is not the task row.** `roadmap_milestones[].batches[].task_ids`
  is the sole store of membership, and `validate-state.sh` Check 13(b) forbids a task id in more
  than one batch. The task row should therefore record **only** the negative disposition (none),
  never a duplicate of the positive — a dual write would drift the moment roadmap-agent moves
  the task, which the task record explicitly permits it to do.
- **Two blockers the plan must resolve, neither in the declared file_scope**: a new
  `active_projects[]` field needs a `state-schema.json` edit (`additionalProperties: false`), and
  that file plus `state-management-schema.md` are in concurrent task 884's file_scope; and
  `/meta`'s proposal and confirmation live in `context/workflows/meta-interview.md` +
  `skills/skill-meta/SKILL.md`, not in `meta-builder-agent.md`.

## Context & Scope

Researched: where a milestone could be proposed and written at task-creation time on the five
named surfaces (`/task`, `/meta`, `/fix`, `/fix-it`, `/spawn`); what evidence each surface has in
hand at the moment it would propose; where membership and a "none" disposition can be stored;
which bounds and validators a creation-time write must satisfy; and which generated companion
surfaces a creation-time membership write makes stale.

Out of scope by the task record: placing the tasks that already exist (a `/roadmap` pass), and
any gate that refuses a task for having no milestone. `/review` also creates tasks and is **not**
in the DONE WHEN list — see Risks.

All edit targets are source-store paths under
`/home/benjamin/.config/nvim/agent-system/extensions/core/` (resolved from
`.claude-extensions.json`'s `.extensions.core.source_dir`), redeployed via `deploy-headless.sh`.

## Findings

### Codebase Patterns

**The model to follow — `context/patterns/topic-assignment-pattern.md`.** It is a single shared
pattern file with three named modes (A Interactive, B Inherit, C Suggest), a Mandatory
Assignment Guarantee, an explicit single carve-out for the one deferral affordance, an Autonomous
Context section with a deterministic default, and a State Update Reference table pointing at one
script (`manage-topics.sh`). Its callers reference it by path and restate nothing. The milestone
pattern should mirror this structure exactly, with modes mapping to the task record's own
numbered rules: Propose (1-3), Inherit (4), and a Non-Interactive deterministic default (6).

Three structural differences from topic assignment, all of which the new pattern must state:

1. **Milestone assignment is NOT mandatory.** Topic assignment has no bypass; milestone
   assignment has `none` as a first-class recorded answer. The new pattern must say this
   explicitly, or a reader will import the topic pattern's guarantee by analogy.
2. **There is no `manage-milestones.sh`.** Topic writes go through one small script;
   membership here goes through `state-write.sh` with a jq filter, per the task record.
3. **Proposal rests on evidence, never wording.** Topic Mode C infers from a path prefix table.
   The milestone proposal must name its evidence with the proposal.

**Where each surface creates a task, and what it holds at that moment:**

| Surface | Creation site (source store) | Confirmation already rendered? | `dependencies` at creation | `file_scope` at creation | Audit verdicts |
|---|---|---|---|---|---|
| `/task` create | `commands/task.md` Step 6 `state-write.sh` | No table; Steps 5.5/5.6 ask only conditionally; Step 8 prints an output block | **No** — Step 6 writes no `dependencies` field, stated explicitly in the file | **No** — Step 6 omits it; Step 5.5 derives an *audit-only* scope by path extraction from the description | Yes, Step 5.5 |
| `/meta` | proposal/confirm in `context/workflows/meta-interview.md` Stages 4.5-5 (foreground, in `skills/skill-meta/SKILL.md`); write in `agents/meta-builder-agent.md` Stage 6 | **Yes** — Stage 5 `ReviewAndConfirm` table | Yes (Stage 3 + 4a) | Yes (Stage 3 / Component 4a) | Yes, Stage 4.6 |
| `/fix` | delegates to `commands/task.md`'s own steps with `$backlog_audit` pre-set | Inherits `/task` | Inherits `/task` | Inherits `/task` | Yes, pre-set |
| `/fix-it` | `skills/skill-fix-it/SKILL.md` Step 9, `state-write.sh --allocate-into` | **Yes** — Step 8.2d / batch confirmation before Step 9 | Internal only (4a) | Yes (4a, from tag `file:line`) | Yes, Step 8.2d |
| `/spawn` | `skills/skill-spawn/SKILL.md` Stage 11 `state-write.sh` | Yes (its own proposal gate) | Yes (Stage 13 parent edges) | Partly (blocker research paths) | Yes |

Consequences the plan must act on:

- **`/task` single-create is the hard case and the only one that may need a new question.** It
  has neither `dependencies` nor a declared `file_scope`, matching the task record's own
  carve-out ("`/task` asks only when the evidence is ambiguous"). Its one usable file-overlap
  signal is the audit output described below.
- **`/fix` needs no pattern work of its own.** It runs `commands/task.md`'s steps verbatim with
  `$backlog_audit` pre-set, so it inherits `/task`'s milestone step and takes the
  non-interactive branch via the same escape-valve shape Steps 5.5/5.6 already use. The DONE
  WHEN clause for `/fix` is satisfied by a pointer, not by an edit — consistent with "no
  restated copy of it". (`/fix` can also create a task in a *different* repository; that path
  must read that repository's own `roadmap_milestones`, not this one's.)
- **`/meta`'s question cannot live in the agent.** `AskUserQuestion` is categorically withheld
  from dispatched subagents; `skill-meta` collects every answer in the foreground and
  `meta-builder-agent` writes without asking. Stages 4.6, 4.7 and 4.8 are the exact precedent to
  copy: each runs automatically with **no gate of its own** and renders one cell into Stage 5's
  existing table. A milestone stage should be a Stage 4.9 of that shape, adding a Milestone
  column to the Stage 5 table (which already carries nine columns).

**The audit output is the universal evidence source.** `scripts/audit-task-proposals.sh` emits,
per verdict, `{verdict, project_number, project_name, shared_paths, mechanical_class,
semantic_score}` for open-side verdicts (`overlaps-open`, `duplicate-of-open`, `subset-of-open`,
`superset-of-open`). Component 4b is **Required** of every surface in the table above, so every
surface already holds a list of open task numbers it shares paths with, with the shared paths
named. Mapping those `project_number`s through `roadmap_milestones[].batches[].task_ids` yields
ranked, showable evidence ("shares `<path>` with #559, a member of M22") with no new computation
on any surface. `/task` Step 5.5 even derives an audit-only `file_scope` for this purpose
already; an empty result there is documented as expected and correct.

**Where membership lives, and what constrains a write to it.**
`scripts/lib/roadmap-entries-lib.sh` is the one accessor; the milestone shape wins whenever the
`roadmap_milestones` key is present at all (empty array included), and the flat `roadmap_batches`
shape is the unmigrated fallback. A store carrying neither key resolves to `none` — which is
exactly the "a repository with no milestone layer behaves exactly as it does today" case, and it
is a cheap, already-written probe (`roadmap_entries_shape`).

Bounds a creation-time write must respect:

- `validate-state.sh` Check 13(b) (WARN): **a task id may appear in at most one batch across all
  milestones.** Creation-time placement must therefore be single-shot and idempotent.
- Check 13(c) (WARN): a batch `description` is **required, non-empty, <= 100 characters**. So
  *forming* a new batch forces the creation surface to author a description, even though
  roadmap-agent owns batch descriptions. Joining an existing batch avoids this.
- `lint/lint-roadmap-batch-proposals.sh` finding (c): **`MAX_TASKS = 8` per batch.** M22's first
  batch already holds exactly 8 ids, so "join an existing batch" is not always available.
- Check 13(a) (WARN): every `task_ids` member must resolve in `active_projects` or the archive.
  Since `state-write.sh` applies **one** jq filter under one mutex, the `active_projects` append
  and the `task_ids` append belong in the **same filter** — atomic, and never transiently
  invalid. This composes with `--allocate-into` (the allocated number is recorded in
  `active_projects`, satisfying that flag's recording assertion).
- `roadmap-entry-template.md`: array position is priority, for milestones and for batches alike.

**Where a "none" disposition can be recorded.** No existing field carries it.
`definitions.projectEntry` in `context/schemas/state-schema.json` has 41 properties and
`additionalProperties: false`; the three roadmap-adjacent ones are unsuitable — `roadmap_items`
is free ROADMAP.md item text, `roadmap_annotation` is a 140-char rendered suffix,
`roadmap_ext_blocked` is a render token. A new, documented-optional property is required, and
with it an entry in `context/reference/state-management-schema.md`'s Project Entry Fields table.
`validate-state.sh` Check 4 (unknown `active_projects[]` fields) is WARN-only, so an unschema'd
field would warn rather than fail — which is a reason to do the schema edit properly, not a
licence to skip it.

### Measurements (re-derived 2026-12-17 against live state)

Search patterns: unplaced = open (`status` not in completed/abandoned/expanded) and
`project_number` absent from every `roadmap_milestones[].batches[].task_ids`. Cross-checked by a
second, differently-shaped pass restricted to non-closed milestones only; both passes returned
the identical count, confirming no task is placed solely in a closed milestone.

| Repository | Open tasks | Unplaced | Milestones |
|---|---|---|---|
| `/home/benjamin/.config/nvim` | 92 | **41** | 29 |
| `/home/benjamin/Projects/Sapience/sf1-engine` | 49 | **27** | 10 |

Per-signal discriminating power over those 41 unplaced tasks (how many distinct open milestones
each signal resolves to):

| Signal | Resolves to exactly 1 | Resolves to 2+ | Silent |
|---|---|---|---|
| Dependency on a member | 8 | 0 | 33 |
| `file_scope` overlap with a member | 8 | 8 | 25 (5 of them declare no `file_scope`) |
| Same topic | 20 | 20 | 1 |

Topic is the widest but least discriminating signal. Nine topics map to exactly one open
milestone (`neovim` -> M13, `sapience` -> M2, `literature` -> M20, `nix-extension` -> M29,
`solver-extension` and `cloud-offload` -> M27, `agent-system-git-surface` and `git` -> M22,
`core-agent-system` -> M12). Three are ambiguous: `agent-system` spans **8** open milestones,
`extensions` 4, `orchestrator` 3.

Rank-ordered cascade (dependency -> file_scope -> topic, stop at the first non-empty rank),
applied to the same 41:

| Outcome | Count | Share |
|---|---|---|
| Clear single candidate (8 dependency, 3 file_scope, 1 topic) | 12 | 29% |
| Ambiguous at the first non-empty rank (6 file_scope, 10 topic) | 16 | 39% |
| No evidence at any rank -> none offered first | 13 | 32% |

Caveat: 36 of these 41 declare a `file_scope`, because most were created by a multi-task surface.
A genuine `/task` single-create has only the audit-derived extraction scope, so its file_scope
rank will fire less often and its share of ambiguous/none outcomes will be higher.

### Generated/Derived Companion Surfaces

The anticipated edits force three regenerations, with one owner each:

- **`.claude/context/index.json`** — regenerated wholly from each extension's
  `index-entries.json` by `scripts/deploy-headless.sh`. The new
  `context/patterns/milestone-assignment-pattern.md` needs an `index-entries.json` entry or
  `check-extension-docs.sh` Rule S reports it as a deployed-context orphan. No hand-authored
  region survives regeneration. (The manifest's `provides.context` lists the *directory*
  `patterns`, so no manifest edit is needed for a new file under it.)
- **`agent-system/extensions/core/index-entries.json`'s `line_count` field** — the one
  partly-hand-authored surface here. The entry's `path`/`domain`/`subdomain`/`summary`/
  `keywords`/`topics`/`load_when` are hand-authored and survive; **`line_count` alone is
  regenerated** by `scripts/generate-context-line-counts.sh`, and `check-extension-docs.sh`
  Rule R fails on a wrong/null/missing value. Use
  `generate-context-line-counts.sh --write --only <path>` — the narrowed form exists precisely so
  a task sharing a tree with concurrent siblings cannot sweep their drift into one commit.
- **`specs/ROADMAP.md`** — wholly generated from `specs/state.json` by
  `scripts/roadmap-integration.sh --regenerate`; no hand-authored region. **This is currently
  unaddressed**: `/task` Step 6 passes `--regen-todo` and Step 7 commits only
  `specs/TODO.md specs/state.json`, so a creation-time batch write leaves the rendered roadmap
  stale until the next `/roadmap` or orchestrate conclusion. Each surface that writes membership
  must also regenerate the roadmap and add `specs/ROADMAP.md` to its commit pathspec. (The output
  path is not hardcoded: read it via `roadmap_entries_output_path`, which honours
  `roadmap_context.output_path`.)

`specs/TODO.md` is likewise generated from state, but by `generate-todo.sh`, which every surface
already invokes (`--regen-todo` or an explicit call) — no change needed.

## Recommendations

1. **Store the positive in one place and only the negative on the task.** Write membership to
   `roadmap_milestones[].batches[].task_ids` and nothing else; add one documented-optional
   `active_projects[]` property recording *only* a deliberate `none` (and, for the honest count
   the task record asks for, when and by which surface it was decided). This keeps "decided
   none" distinguishable from "never asked" — absent means never asked — while leaving
   roadmap-agent free to move a placed task without any second field going stale. A `milestone`
   field holding the id would be a second source of truth for a fact Check 13(b) already makes
   unique, and would silently diverge on the first roadmap-agent move.
2. **Derive the proposal from the audit output, once, in the shared pattern.** Specify one
   `propose` procedure that takes `{dependencies, file_scope, audit verdicts, topic}` and the
   store's milestones, and returns `{candidates[], evidence[], verdict: clear|ambiguous|none}`.
   Rank: (a) a declared dependency on a member; (b) `shared_paths` with a member, taken from the
   audit verdicts already in hand (fall back to a direct `file_scope` overlap where the surface
   declares one); (c) the task's topic, where that topic maps to exactly one open milestone.
   Never propose on wording alone.
3. **Treat a non-unique topic as ambiguous, never as a clear candidate.** Measured here, a bare
   `agent-system` topic matches 8 open milestones; auto-placing on it would make the dominant
   case the wrongest one. The "clear" verdict requires the first non-empty rank to resolve to
   exactly one milestone. I checked this rule against the live corpus rather than asserting it:
   on the 41 unplaced tasks it yields the 12/16/13 split tabulated above.
4. **Add no new question anywhere but `/task`.** `/meta` gets a Stage 4.9 that runs
   automatically and renders a Milestone cell into the existing Stage 5 table (the precedent
   Stages 4.6/4.7/4.8 set verbatim); `/fix-it` and `/spawn` fold the proposal into their existing
   batch confirmations; `/fix` inherits `/task`. `/task` prints the assignment in its Step 8
   output with the way to change it on a `clear` verdict, and asks exactly one three-option
   question (proposed milestone / a different open one / none) only on `ambiguous` — within the
   2-4 option ceiling in `context/standards/interactive-selection.md`, with the "different open
   one" branch resolved by a free-text follow-up exactly as the topic pattern's
   "New topic..." branch already is.
5. **Prefer joining to forming, and form at the end.** Join an existing batch only when the
   evidence that produced the candidate points at that specific batch's members and the batch
   holds fewer than 8 ids (lint finding (c)); otherwise append a **new** batch at the end of the
   milestone's `batches` array, so creation-time placement can never widen the batch that is
   next up for dispatch. A newly formed batch needs a <= 100-character `description`; author a
   plain factual one naming the evidence, and say in the pattern that roadmap-agent owns
   replacing it.
6. **Write membership in the same `state-write.sh` filter that creates the task.** One jq
   filter, one mutex, one atomic result — no window in which `task_ids` names a task that does
   not exist. Follow each such write with `roadmap-integration.sh --regenerate` and add the
   resolved roadmap output path to the surface's commit pathspec.
7. **Probe for the milestone layer before doing anything.** Call
   `roadmap_entries_shape` (from `scripts/lib/roadmap-entries-lib.sh`); on `none`, skip the whole
   step silently — that is the "a repository with no milestone layer behaves exactly as it does
   today" clause, satisfied by one already-written accessor.
8. **Give non-interactive callers the topic pattern's deterministic-default shape.** Inherit the
   parent's milestone (rule 4); else take a `clear` candidate; else record `none`. Emit a
   visible notice on the none branch, exactly as the topic pattern's `[topic:auto]` sentinel does
   — never a silent no-op.
9. **Widen the declared `file_scope`.** Add, via `proposed_file_scope` in `.return-meta.json`:
   `context/workflows/meta-interview.md`, `skills/skill-meta/SKILL.md`,
   `context/schemas/state-schema.json`, `context/reference/state-management-schema.md`. The first
   two are where `/meta`'s proposal and confirmation actually live; the last two are forced by the
   new disposition property.

## Decisions

- **Re-derived the task record's measured figures rather than carrying them.** The dispatch's
  Recorded Starting Position obliges it; the figures had moved (38/79 -> 41/92 here; 22/55 ->
  27/49 in `sf1-engine`). The defect is confirmed and growing in this repository.
- **Ruled out a `milestone` id field on the task row** in favour of batch membership plus a
  negative-only disposition field, on the drift argument in Recommendation 1.
- **Ruled out a new `manage-milestones.sh` helper** for this pass. The topic pattern has one
  because its write is a two-array update repeated verbatim in six places; here the write is a
  single jq filter that must be *fused* with each surface's own creation filter to stay atomic,
  which a separate script cannot do.
- **Did not treat `/review` as in scope.** It creates tasks (topic Mode C) but is absent from the
  task record's DONE WHEN list. Recorded as a gap below rather than silently folded in.

## Risks & Mitigations

- **Territory collision with task 884 on the schema files (costly).** The new disposition
  property forces edits to `context/schemas/state-schema.json` and
  `context/reference/state-management-schema.md`; both are in 884's declared `file_scope`, 884 is
  in its plan phase this same cycle, and no dependency edge orders the two. *Mitigation*: add a
  serialization edge (`update-task-status.sh --depends-on-add`) so the two never share a wave —
  shared territory is a reason to batch and serialize, not to exclude. Failing that, confine the
  change to a single additive property insertion, re-read both files immediately before editing,
  and stage only this task's own hunks.
- **A creation-time join silently widens a batch that is about to dispatch.** *Mitigation*:
  Recommendation 5 (join only on batch-specific evidence and under the 8-id cap; otherwise append
  a new batch last).
- **The rendered roadmap goes stale on every creation.** *Mitigation*: Recommendation 6
  (regenerate and commit the roadmap output path alongside `state.json`/`TODO.md`).
- **The pattern gets restated instead of referenced**, which the DONE WHEN list forbids.
  *Mitigation*: follow the topic pattern's precedent — each surface carries a path reference and
  a capture variable, never a copy of the ranking rules; `/fix` carries nothing at all beyond its
  existing "run `commands/task.md`'s steps" sentence.
- **`/review` keeps creating unplaced tasks** after this lands, leaving a hole in the stated aim.
  *Mitigation*: out of scope here; file a follow-up so the exclusion is recorded rather than
  forgotten. Note `/review` is already the least Component-compliant surface in the standard's own
  compliance table (no Component 0, no 4a).
- **Topic-only placement would be actively harmful in a repository with one dominant topic.**
  *Mitigation*: Recommendation 3, verified against the live corpus rather than assumed.

## Context Extension Recommendations

Omitted — this is a `meta` task, and the Stage 4.5 gap census does not apply.

## Appendix

**Search patterns used (stated for the enumerations above):**
- Unplaced-task census: `active_projects[]` filtered on non-terminal `status`, differenced against
  the flattened `roadmap_milestones[].batches[].task_ids`. Cross-checked with a second pass
  restricted to `progress.status != "closed"` milestones; identical result.
- Creation-site census: `grep -n -i -E 'topic|state-write|AskUserQuestion|milestone|roadmap'` over
  each of `commands/task.md`, `skills/skill-spawn/SKILL.md`, `skills/skill-fix/SKILL.md`,
  `skills/skill-fix-it/SKILL.md`, `agents/meta-builder-agent.md`,
  `context/workflows/meta-interview.md`, cross-checked against
  `docs/reference/standards/multi-task-creation-standard.md`'s own Current Compliance Status
  table. The five surfaces are a closed set given by the task record, not a discovered one.
- Companion-surface census: `grep -rln 'index-entries.json'` and `grep -rln 'roadmap-integration.sh'`
  over `agent-system/extensions/core/scripts`, plus `.claude-extensions.json`, which declares no
  `coupled_generated_surfaces` array (the advisory consult is a no-op here).

**Files read (source store, `agent-system/extensions/core/`):**
`context/patterns/topic-assignment-pattern.md`, `context/formats/roadmap-entry-template.md`,
`context/schemas/state-schema.json`, `commands/task.md`, `skills/skill-spawn/SKILL.md`,
`skills/skill-fix/SKILL.md`, `skills/skill-fix-it/SKILL.md`, `skills/skill-meta/SKILL.md`,
`context/workflows/meta-interview.md`,
`docs/reference/standards/multi-task-creation-standard.md`,
`scripts/state-write.sh`, `scripts/validate-state.sh`, `scripts/audit-task-proposals.sh`,
`scripts/roadmap-integration.sh`, `scripts/generate-context-line-counts.sh`,
`scripts/lib/roadmap-entries-lib.sh`, `scripts/lib/milestone-maturity-lib.sh`,
`scripts/lint/lint-roadmap-batch-proposals.sh`, `scripts/orchestrate-suggest-next-batch.sh`,
`context/standards/interactive-selection.md`, `index-entries.json`, `manifest.json`.

**No web search was performed** — the question is wholly internal to this codebase.
