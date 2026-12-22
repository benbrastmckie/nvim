# Research Report: Task #846

**Task**: 846 - Create a `/fix` command and the `skill-fix` skill
**Started**: 2026-12-15T07:00:00Z
**Completed**: 2026-12-15T07:40:00Z
**Effort**: medium
**Dependencies**: None (verified: no sibling task in this cycle's territory list touches
  `commands/fix.md`, `skills/skill-fix/`, `manifest.json`, or `merge-sources/claudemd.md`)
**Sources/Inputs**: Codebase exploration only (no web search needed)
**Artifacts**: - `specs/846_fix_command_and_skill/reports/01_fix_command_and_skill_research.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The conclusion stage (`context/contracts/conclusion-stage.md`) already classifies a run's
  `issues.jsonl` entries into three channels, but only channel (a) executes, and only inside the
  same `/orchestrate` invocation, gated by its own `AskUserQuestion` + ledger approval. Channels
  (b)/(c) are durably recorded to `specs/events.jsonl` (`conclusion_proposal_recorded`) for later,
  separate, batched consumption by `/telemetry --meta` — never dispatched or filed by the stage
  itself. `/fix` is a *different*, later, user-invoked command that re-derives the same kind of
  evidence from durable sources so it also works from a fresh session; it does not touch, extend,
  or supersede the conclusion stage's own mechanics.
- `/fix` and `/fix-it` can safely coexist: Claude Code slash-command resolution is exact-name, not
  prefix-based, so there is no *routing* ambiguity. The only real hazard is human/completion-UI
  confusion, addressed by having each command's own description name the other.
- `### Needs Attention` needs no new durable carrier: the task's own GATHER design (re-deriving
  via `orchestrate-conclusion-aggregate.sh --aggregate`, the `.return-meta-multi-*.json` file, and
  `conclusion_proposal_recorded` events) already reconstructs equivalent evidence from durable
  state, which is exactly what makes `/fix` work from a fresh session in the first place.
- A genuine, scoped gap exists: `issue-record.sh` is append-only with no "mark resolved" mode, so
  neither the conclusion stage's own channel (a) execution today, nor a future `/fix` fix, leaves
  a durable trace that an entry has been disposed of. `/fix` must close this gap itself, entirely
  within its own new skill body (no edit to `issue-record.sh`, `orchestrate-conclusion-aggregate.sh`,
  or `issue-log.md` — all three are claimed this cycle by sibling task 852's territory).
- Task creation must go through `commands/task.md`'s own inline backlog-audit +
  landing-target-gate steps (`audit-task-proposals.sh`, `backlog-prompt-filter.sh`), not through
  `meta-builder-agent` — that agent hardcodes `task_type: "meta"`, which would mis-type every
  non-meta follow-up `/fix` needs to file.
- Recommended default: `skill-fix` executes most fixes directly (Edit/Write in its own turn,
  matching `skill-fix-it`/`skill-telemetry`'s existing direct-execution precedent, and the
  worked example's own all-inline narrative); it dispatches `general-implementation-agent` only
  when a fix's own scope crosses the existing H8 phase-sizing bound (~100-500 lines of output) —
  reusing that bound rather than inventing a new one.

## Context & Scope

Researched: how to name, scope, and wire a new `/fix` command + `skill-fix` skill that gathers a
run's open issues (from the live conversation and from durable per-task state), sorts each into
fix-now / task / already-covered / no-action, executes and commits direct fixes, files tasks for
the rest through `/task`'s own creation path, and reports the outcome — without duplicating or
mutating the existing conclusion-stage mechanism, and without touching files three concurrent
sibling tasks (847, 850, 852, 853, 854, 855) claim as their own territory this cycle.

Constraints carried into this research:
- Source store is the edit target (`agent-system/extensions/core/`, resolved via
  `.claude-extensions.json`'s `.extensions.core.source_dir`), never the deployed `.claude/**`
  tree directly.
- Territory this cycle excludes `scripts/issue-record.sh`, `scripts/orchestrate-conclusion-
  aggregate.sh`, `context/formats/issue-log.md` (task 852) and `context/contracts/conclusion-
  stage.md` (task 853) from this task's own edit set.
- No task-number references or record-versioning language in anything landing under
  `agent-system/**` (both are permitted in `specs/**` only).

## Findings

### Codebase Patterns

**Conclusion stage mechanics** (`context/contracts/conclusion-stage.md`, full contract read):
- Runs exactly once per `/orchestrate` invocation, strictly after Move 4's finalize sequence.
- Evidence base is exclusively `specs/{NNN}_{SLUG}/issues.jsonl` for every task the invocation
  touched. The filter predicate treats `resolution: null/omitted` identically to `"open"`;
  `"fixed_inline"` and `"worked_around"`-with-no-further-action are the only ways an entry stops
  generating a proposal (a `worked_around` entry *does* still enter classification — only
  `fixed_inline` fully closes it).
- Every classified entry lands in exactly one of three channels (a/b/c); a disagreement with an
  entry's own `suggested_channel` hint must be stated visibly, never silently overridden.
- Channel (a) (fix now) is the only channel that executes anything, and only after its own
  `AskUserQuestion` gate records `--channel a --answer yes` in a ledger
  (`orchestrate-conclusion-aggregate.sh --record-approval`/`--check-approval`, fail-closed).
  Execution dispatches `general-implementation-agent` (never a new agent type) with the approved
  fix list and citations, then commits via `git-commit-scoped.sh` scoped to exactly the paths the
  dispatched agent touched.
- Channels (b)/(c) never dispatch and never write `specs/state.json`; they only append one
  `events-append.sh` line per proposal (`event-type conclusion_proposal_recorded`) to
  `specs/events.jsonl`, for later, separate, batched consumption.
- **Mechanical tool restriction** (`context/standards/postflight-tool-restrictions.md`'s
  "Conclusion Stage (Move 5) Tool Restrictions" section): the stage's own body has no `Edit`/
  `Write` surface at all — `Edit`/`Write` on source files is allowed **only inside a
  channel-(a)-dispatched agent's own turn, never in the stage body itself**. This is *why*
  channel (a) always dispatches regardless of fix size — the lead literally cannot edit a file
  itself at that stage. `/fix` is a *different* actor (a direct-execution skill, not Move 5) and
  carries no such restriction — see "Direct execution vs. dispatch" below.
- `### Needs Attention` (Step 6(ii)) and the `conclusion_proposal_recorded` events are the
  **only** two render/record surfaces today; nothing else persists `issues.jsonl`'s derived
  shape across a session boundary.

**`/telemetry --meta`'s existing multi-task-creation precedent**
(`context/patterns/telemetry-meta-submode.md`, full read): already solves almost the identical
problem `/fix` needs to solve for its own "create tasks for the rest" step — gathering durable
evidence from two independent sources (one of which is exactly `conclusion_proposal_recorded`
events via `scripts/conclusion-promotion-candidates.sh`), running the shared backlog matcher
(`audit-task-proposals.sh` + `backlog-prompt-filter.sh`, mirroring `context/workflows/meta-
interview.md`'s Interview Stage 4.6 shape), gating on one `AskUserQuestion` + one confirmation,
then delegating creation to `meta-builder-agent`. **Caveat**: `meta-builder-agent` hardcodes
`task_type: "meta"` (`agents/meta-builder-agent.md:402,446`) — appropriate for `--meta`'s own
scope (agent-system changes only) but wrong for `/fix`, whose follow-up tasks can be any
`task_type`. `/fix` should therefore reuse the *backlog-audit/matcher* half of this pattern
(`audit-task-proposals.sh`, `backlog-prompt-filter.sh`) but route actual creation through
`commands/task.md`'s own generic inline steps (below), not through `meta-builder-agent`.

**`/task`'s own backlog-audit and landing-target gate** (`commands/task.md`, read in full around
the relevant steps): there is no separate `skill-task` — `commands/task.md` is itself the direct-
execution procedure (its own `allowed-tools` line declares `Read`, `Bash(jq/git/mv/date/bash)`,
`AskUserQuestion` directly). Its backlog-audit step: if `$backlog_audit` is already set and
non-empty when the step starts, skip the internal audit and reuse the pre-set value (an explicit
"non-interactive caller escape valve" already built for exactly this kind of caller) — surface
any Corroborated verdict via one `AskUserQuestion` ("Create this task anyway?" / fold into
existing). Its landing-target step: if the description's only declared deliverable looks like a
report/verdict/recommendation with no landing target, infer a candidate and ask before
proceeding. `/fix` should call into this escape valve directly: compute `backlog_audit` itself
(via `audit-task-proposals.sh`, exactly as `/telemetry --meta` already does) before invoking the
rest of `/task`'s steps, rather than re-deriving the audit a second way.

**Existing naming precedent — `/fix-it`** (`commands/fix-it.md`, `skills/skill-fix-it/SKILL.md`,
full read): scans *source comments* (`FIX:`/`NOTE:`/`TODO:`/`QUESTION:` tags) and creates tasks
interactively; it has no relationship to `issues.jsonl`, the conclusion stage, or a prior run's
evidence. It is itself registered as a direct-execution skill (`allowed-tools: Bash, Grep, Read,
Write, Edit, AskUserQuestion`) with no `Agent` dispatch at all — a clean existing precedent for a
direct-execution command/skill pair in `manifest.json`'s `provides.commands`/`provides.skills`
arrays and `merge-sources/claudemd.md`'s Command Reference / Skill-to-Agent Mapping tables.

**`skill-telemetry`'s direct-execution + occasional-dispatch precedent**
(`skills/skill-telemetry/SKILL.md` frontmatter): `allowed-tools: Bash, Grep, Read, Write, Edit,
AskUserQuestion, Agent` — a direct-execution skill that still dispatches an agent
(`meta-builder-agent`) for one of its sub-modes. This is the closest existing precedent for a
skill that is mostly self-executing but dispatches for a specific, larger sub-task, and is the
right tool-surface template for `skill-fix` (substituting `general-implementation-agent` as the
occasional dispatch target, per the task description's own D6 naming).

**Issue-log schema and its append-only limit** (`context/formats/issue-log.md`,
`scripts/issue-record.sh` header, full read): `issue-record.sh` is the **single sanctioned
writer**, strictly append-only — one validated JSON line per call, no update/resolve mode of any
kind. `resolution` (`fixed_inline`/`worked_around`/`open`/null) is set once, at write time, by
whichever dispatch recorded the entry; nothing in this codebase today flips an existing entry's
`resolution` after the fact. `tags` is documented as an open, mergeable "seam" (used today for
`tags.issue_record_dropped_flag` and `tags.issue_record_refusal`) — the established extension
point for a caller that needs to annotate without a schema change.

**`conclusion-promotion-candidates.sh` reads only `specs/events.jsonl`, never `issues.jsonl`
resolution state** (confirmed by reading the script): its ranking is pure event recurrence count
by class; it has no cross-check against whether the underlying issue was ever actually fixed
after the event was recorded. This is a pre-existing structural gap, not introduced by this task.

### External Resources

None consulted — the task is entirely internal to this codebase's own orchestration/task-
management conventions; no external library or API is involved.

### Generated/Derived Companion Surfaces

- `.claude/CLAUDE.md` is regenerated from `agent-system/extensions/core/merge-sources/
  claudemd.md` (plus every other loaded extension's own merge source) by the deploy pipeline;
  the Command Reference table and the Skill-to-Agent Mapping table both need a new row there,
  never hand-edited in the deployed `.claude/CLAUDE.md` directly (`.claude/rules/source-store-
  deploy-boundary.md`).
- `.claude/context/index.json` is regenerated from `agent-system/extensions/core/index-entries.json`
  (plus every other loaded extension's own index entries). No entry there is itself
  hand-authored per command; the task's own `load_when.commands` arrays on existing context
  files (e.g. `context/standards/interactive-selection.md`, which already lists `/meta`,
  `/fix-it`, `/review`) are plain additive edits — add `/fix` wherever `skill-fix`'s own
  procedure will load that file, following the exact existing pattern rather than inventing a
  new index shape.
- `.claude/docs/reference/utility-scripts-inventory.md` and `.claude/docs/docs-README.md` are
  hand-authored prose catalogues, not generated outputs — if `skill-fix`'s procedure introduces
  any new utility script (none identified as necessary; see Recommendations), it would need a
  manual row there. No existing generator owns these two files.
- No other coupled generated surface was identified for this task's anticipated edit set
  (`commands/fix.md`, `skills/skill-fix/SKILL.md`, `manifest.json`, `merge-sources/claudemd.md`,
  `index-entries.json`).

## Recommendations

1. **Command file** (`agent-system/extensions/core/commands/fix.md`): thin, `allowed-tools:
   Skill`, `argument-hint: "[free-text filter]"` — mirroring `commands/fix-it.md`'s shape exactly.
   Its own one-line description should name `/fix-it` explicitly ("fixes open run issues; see
   `/fix-it` for scanning source FIX:/NOTE:/TODO:/QUESTION: comment tags instead") to settle
   RESEARCH MUST SETTLE (i) — see Decisions below.

2. **Skill file** (`agent-system/extensions/core/skills/skill-fix/SKILL.md`): direct-execution,
   `allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion, Agent` (the `skill-telemetry`
   template). Procedure, in order:
   - **GATHER**: (a) whatever the current conversation already reported as open (if this session
     ran the triggering `/orchestrate` invocation itself); (b) for durable/fresh-session
     coverage, run `orchestrate-conclusion-aggregate.sh --aggregate --session <sid> --tasks
     "<touched tasks>"` to re-derive the same grouped proposal shape the conclusion stage itself
     produces; (c) read the invocation's `.return-meta-multi-*.json` under `specs/.orchestration/`
     when still present (session-scoped, gitignored — best-effort, never required); (d) query
     `conclusion_proposal_recorded` events via `events-query.sh` for channel (b)/(c) evidence not
     already covered by (b). A free-text argument (`$ARGUMENTS`) narrows the gathered set by
     simple substring/keyword match over `class`/`what_happened`, never a separate discovery
     path.
   - **SORT**: for each gathered item, emit exactly one of `fix_now` / `task` /
     `already_covered` / `no_action`, with one stated reason each — reusing the Exactly-One-
     Channel discipline's spirit (one bucket per item, visible reasoning) without re-implementing
     the conclusion stage's own channel machinery.
   - **FIX, VERIFY, COMMIT**: for each `fix_now` item, apply the fix directly (Edit/Write in this
     skill's own turn) when the remedy is local and verifiable in one or two files; dispatch
     `general-implementation-agent` with a purpose-built body (mirroring conclusion-stage Step
     4a's own dispatch shape: the approved fix list verbatim, its citations, and an explicit
     restatement of the source-store-deploy-boundary requirement) only when the fix's own scope
     crosses the existing H8 phase-sizing bound (~100-500 lines of output per phase, already
     named in `docs/reference/standards/multi-task-creation-standard.md`'s Component 0) — see
     Decisions (iv) below. Commit each fix via `git-commit-scoped.sh`, scoped to exactly the
     paths touched for that fix, never a wider pathspec. After a fix is verified and committed,
     **close the loop on the durable record** — see Decisions (iii) below for the mechanism, since
     `issue-record.sh` has no resolve mode and this task cannot edit it.
   - **CREATE** (for `task` items): compute `backlog_audit` via `audit-task-proposals.sh` and
     `backlog-prompt-filter.sh` exactly as `/telemetry --meta`'s own BacklogReconciliation
     component does, then invoke the rest of `commands/task.md`'s own procedure (its backlog-
     audit escape valve, its landing-target gate, its own `state-write.sh` call) per created
     task — never `meta-builder-agent` (wrong `task_type` default), and never a hand-rolled
     parallel write to `specs/state.json`.
   - **REPORT**: what was fixed (with its verification evidence and commit), what was filed
     (task numbers), what was left and why (`already_covered`/`no_action`, each with its reason).

3. **Registration**: add `fix.md` to `manifest.json`'s `provides.commands`, `skill-fix` to
   `provides.skills`; add a `/fix` row to `merge-sources/claudemd.md`'s Command Reference table
   (adjacent to `/fix-it`, cross-referencing it) and a `skill-fix | (direct execution)` row to
   the Skill-to-Agent Mapping table; add `/fix` to `load_when.commands` on whichever existing
   context files the finished procedure actually loads (at minimum `context/formats/issue-log.md`
   — read-only reference, never edited — and `docs/reference/standards/multi-task-creation-
   standard.md`, following the exact pattern `/fix-it`/`/meta`/`/review` already use on
   `context/standards/interactive-selection.md`).

## Decisions

Answers to the four RESEARCH MUST SETTLE questions, each grounded in the Findings above:

- **(i) Naming vs. `/fix-it`**: **keep both**, cross-referenced in each command's own
  description/frontmatter. Claude Code resolves slash commands by exact registered name, not by
  prefix, so `/fix` typed and entered never routes to `/fix-it` — there is no *invocation*
  ambiguity, only a human-recall/completion-list adjacency (`/fix` is a literal prefix of
  `/fix-it`). The mitigation is naming, not renaming: `/fix`'s own description states it is for
  disposing of a run's open issues (not for scanning source comment tags), and `/fix-it`'s
  description gets a matching one-line pointer back. No rename is warranted — the two commands do
  genuinely different jobs and both names are already accurate to their own job.

- **(ii) Does `### Needs Attention` need a durable carrier?** **No** — settled by the task's own
  WORK design, not by this research inventing a new mechanism. `### Needs Attention` is rendered
  once, on screen, at conclusion-stage Step 6, and is never otherwise persisted. But `/fix` does
  not need to read that rendered text at all: its own GATHER step re-derives the equivalent
  evidence directly from the three durable sources named in the task description (`issues.jsonl`
  via `--aggregate`, `.return-meta-multi-*.json`, and `conclusion_proposal_recorded` events) —
  the same underlying data `### Needs Attention` was itself rendered from. Adding a new persisted
  copy of the rendered text would be a second, redundant representation of data `/fix` can already
  reconstruct mechanically from the originals.

- **(iii) Relationship to channel (a)'s own approval**: **channel (a) does not defer to `/fix`,
  and this research does not propose changing it** — the task's own LEFT OUT section already
  excludes any change to what the conclusion stage records, and channel (a)'s dispatch-and-commit
  behavior is part of that same executable body, not merely its recording half. The two
  mechanisms are temporally disjoint in ordinary use: channel (a) fires (or is declined, or finds
  zero proposals) synchronously, inside the same `/orchestrate` invocation, immediately after
  Move 4; `/fix` is invoked later, by the operator, typically in a separate session, over
  whatever is *still* open — including anything channel (a) was never offered (items only
  visible from the live conversation, never logged via `issue-record.sh`) and anything the
  operator declined at channel (a)'s own gate. Read correctly, "typing `/fix` is itself the
  approval for direct fixes" means `/fix`'s own `fix_now`-bucket items need **no separate
  `AskUserQuestion` gate for the fix action itself** — the command invocation is the human
  decision that channel (a)'s own `AskUserQuestion` exists to collect, satisfied here through
  explicit invocation rather than a runtime question. This is consistent with, and does not
  relax, the RULES THE SKILL MUST CARRY's own separate requirement that anything destructive or
  outward-facing is still confirmed first (e.g. a fix that would delete a file, not merely edit
  one).

  **Keeping `/telemetry --meta` from re-proposing an item `/fix` already disposed of** is a real,
  separate problem this research surfaced and had to resolve within this task's own territory
  limits (sibling task 852 owns `issue-record.sh`/`orchestrate-conclusion-aggregate.sh`/`issue-
  log.md`; this task cannot add a resolve/update CLI mode to any of them). Two concrete findings
  shape the answer: `issue-record.sh` is strictly append-only (no update-in-place), and `tags` is
  the established open extension seam for exactly this kind of annotation (already used for
  `tags.issue_record_dropped_flag`). Recommended mechanism, entirely inside the new
  `skill-fix/SKILL.md` — no edit to any territory-claimed file: after a `fix_now` item is fixed,
  verified, and committed, `/fix` appends a **new** `issue-record.sh` entry (`--resolution
  fixed_inline`, `--tags-json '{"disposed_entry_ids": ["<original entry_id(s)>"]}'`) to the same
  task's `issues.jsonl`, citing the original entry(ies) it closes. `/fix`'s own GATHER step then
  filters its *own* candidate set by scanning for any later-timestamped
  `tags.disposed_entry_ids` entry before SORTing — making `/fix` idempotent across repeated runs
  without touching `orchestrate-conclusion-aggregate.sh`'s own grouping logic. This does **not**
  fully close the `/telemetry --meta` side of the gap:
  `scripts/conclusion-promotion-candidates.sh` (confirmed by reading it) ranks channel (b)
  recurrence purely from `specs/events.jsonl`, with no cross-check against `issues.jsonl`
  resolution state at all — so a class `/fix` has fixed can still resurface there if it was
  separately recorded as a channel (b) proposal in some invocation. Closing that residual fully
  would mean teaching `conclusion-promotion-candidates.sh` to cross-reference the disposing tag,
  which is out of this task's own scope and territory; it is recorded here as a genuine, named
  follow-up candidate (see Context Extension Recommendations) rather than silently left
  unaddressed.

- **(iv) Direct execution vs. dispatch, and the size threshold**: `skill-fix` **executes directly
  by default** (Edit/Write in its own turn), matching `skill-fix-it`/`skill-telemetry`'s existing
  direct-execution precedent and the worked example's own fully-inline narrative (a script fix
  with a regression case, a check fix, a lint repair — none dispatched). Unlike the conclusion
  stage's channel (a), `skill-fix` is **not** mechanically barred from `Edit`/`Write` — that
  restriction is scoped explicitly to `/orchestrate`'s own Move 5 body, a different actor. It
  dispatches `general-implementation-agent` (per the task's own D6: no new agent type) only when
  a fix's own scope crosses the existing H8 phase-sizing bound already named in
  `docs/reference/standards/multi-task-creation-standard.md`'s Component 0 (roughly 100-500 lines
  of output) — reusing that bound rather than defining a new threshold specifically for this
  skill.

## Risks & Mitigations

- **Risk**: a fix misclassified as `fix_now` turns out to need more than local, single-file
  verification mid-execution. **Mitigation**: the RULES already state the remedy — "an item is
  fixed now only when its cause is established and the remedy is local and verifiable, and
  otherwise it becomes a task"; `skill-fix`'s own SORT step must re-check this before FIX, and
  fall back to filing a task rather than committing a half-verified change.
- **Risk**: a check-weakening "fix" (disabling or loosening a gate to make it pass) silently
  regresses coverage. **Mitigation**: already stated in RULES — a change to a gate needs a case
  showing it still catches the real defect; `skill-fix`'s own VERIFY step for any gate-touching
  fix must include that case, matching the worked example's own check-fix narrative.
  Enforcement is currently policy, not a mechanical gate — a plausible future follow-up (see
  below), not required for this task's own DONE WHEN criteria.
- **Risk**: the `tags.disposed_entry_ids` closing-entry convention (Decision iii) is new and
  undocumented outside this report. **Mitigation**: document it in `skill-fix/SKILL.md` itself at
  minimum; a fuller documentation of the convention inside `context/formats/issue-log.md` is
  blocked this cycle by sibling task 852's territory claim and should be proposed to that task or
  filed as an explicit follow-up once 852 lands.
- **Risk**: concurrent sibling tasks (847, 850, 852, 853, 854, 855) are editing adjacent
  orchestration files this same cycle. **Mitigation**: none of this task's own anticipated edit
  paths (`commands/fix.md`, `skills/skill-fix/`, `manifest.json`, `merge-sources/claudemd.md`,
  `index-entries.json`) collide with any listed sibling `file_scope` entry — verified against the
  dispatch's own Territory block. Re-read each file immediately before editing/committing per the
  standing concurrency note regardless.

## Context Extension Recommendations

- **Topic**: issue disposition tracking across sessions.
- **Gap**: `context/formats/issue-log.md` documents `tags` as an open seam but does not yet
  document a `disposed_entry_ids` convention (proposed by this report) for marking an append-only
  entry's logical resolution after the fact; `scripts/conclusion-promotion-candidates.sh` has no
  cross-check against any such marker.
- **Recommendation**: once sibling task 852's territory claim on `issue-record.sh`/`issue-
  log.md`/`orchestrate-conclusion-aggregate.sh` is no longer live, file a follow-up task proposing
  (a) documenting the `tags.disposed_entry_ids` convention in `issue-log.md`, and (b) teaching
  `conclusion-promotion-candidates.sh` to discount a channel (b) class once every contributing
  citation has a later disposing entry. This is itself a textbook channel-(b)-shaped candidate —
  it should go through the normal conclusion-stage/`/telemetry --meta` evidence path once enough
  invocations have exercised the new `/fix` command, rather than being speculatively pre-filed
  now with no evidence behind it.

## Appendix

### Search Queries / Reads Used

- Full read: `context/contracts/conclusion-stage.md`, `context/standards/postflight-tool-
  restrictions.md` (Conclusion Stage (Move 5) Tool Restrictions section), `context/patterns/
  telemetry-meta-submode.md`, `commands/fix-it.md`, `skills/skill-fix-it/SKILL.md`,
  `context/formats/issue-log.md` (header/schema sections), `scripts/issue-record.sh` (header
  comment), `scripts/conclusion-promotion-candidates.sh` (grep for resolution/citation handling),
  `scripts/orchestrate-conclusion-aggregate.sh` (header comment), `manifest.json`,
  `merge-sources/claudemd.md` (excerpts), `commands/task.md` (backlog-audit + landing-target
  sections), `docs/reference/standards/multi-task-creation-standard.md` (Component 0),
  `skills/skill-telemetry/SKILL.md` (frontmatter), `agents/meta-builder-agent.md` (task_type
  grep), `index-entries.json` (two existing `/fix-it` entries).
- `.claude-extensions.json` read to resolve `core`'s `source_dir`.
- `specs/state.json` read to inspect sibling tasks 852/853's own descriptions (territory
  cross-check, confirming no overlap with this task's dedup-mechanism finding).
