# Implementation Plan: Add /reconcile Command to the Books Extension

- **Task**: 383 - Add /reconcile command to books extension
- **Status**: [IMPLEMENTING]
- **Effort**: 3.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/383_add_reconcile_command_to_books_extension/reports/01_reconcile-command-books-extension.md
- **Artifacts**: plans/01_reconcile-command-books-extension.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Add a `/reconcile` command and a backing direct-execution skill (`skill-books-reconcile`) to the
`books` extension's source store, aggregating the two already-built, strictly read-only probes
(`books/tool/docs-stage.sh --json`, `books/tool/book-health.sh --json`) into one reconciliation
report, then interactively proposing follow-up tasks for the drift it surfaces. The edit target
is `agent-system/extensions/books/**` throughout; the deployed `.claude/**` tree is regenerated
at the end and is never hand-authored. Done when the command and skill exist, are registered in
every surface `check-extension-docs.sh` mechanically checks, a redeploy succeeds, and an
acceptance run in the consuming repository produces one aggregated report plus an interactive
task proposal with neither underlying probe writing a file.

### Research Integration

The research report (`reports/01_reconcile-command-books-extension.md`) is integrated as follows:

- **Scope item 4's path is corrected.** The dispatch names
  `agent-system/extensions/books/merge-sources/claudemd.md`; that file does not exist. Confirmed
  live at plan time: `ls agent-system/extensions/books/merge-sources` fails (no such directory),
  and `manifest.json`'s `merge_targets.claudemd.source` is `"EXTENSION.md"`. The Commands and
  Skill-Agent Mapping table edits land in `agent-system/extensions/books/EXTENSION.md`.
- **No watermark/cursor file.** Both probes report live, re-computed state with no append-only
  accumulation, so unlike `/books --revise`'s `revise-log.json` there is nothing to filter
  against a stored watermark. Each run reports the complete current drift picture.
- **No new agent, no `routing_agents`/`keyword_overrides`/`observers`/`hooks` entry.**
  `skill-books-reconcile` is direct-execution, following `skill-books-build`,
  `skill-books-certify`, and `skill-books-review`. The lifecycle-hook and write-guard questions
  are owned by the serialized successor task and are explicitly out of scope here.
- **Invocation shape settled (research Recommendation 3).** `/reconcile` defaults to corpus-wide
  with an optional `[ROOT]...` filter mirroring `book-health.sh`'s own convention: one
  `book-health.sh --json` call, plus one `docs-stage.sh --json` call per book directory the same
  `git ls-files` corpus-discovery recipe yields, so the two probes can never disagree about what
  the corpus is.
- **Report destination settled (research Recommendation 4).**
  `specs/books-evidence/reconciliations/{YYYYMMDD}-reconcile.md` in the *consuming* repository,
  mirroring `/books --review`'s own `specs/books-evidence/reviews/` precedent. Nothing is written
  under `agent-system/**` at runtime.
- **Single-mode skill, inlined (research Recommendation 2).** `/reconcile` has no sub-mode split,
  so its flow is inlined in `SKILL.md` rather than extracted to a second-level pattern file —
  matching `skill-books-build`/`skill-books-certify`'s own un-split shape.

Two couplings the research report did not name were found at plan time by reading
`check-extension-docs.sh` directly, and they drive the phase boundaries below:

- **Rule A** (`check_undeclared_skills`, line 505-518) calls `fail` for a skill directory present
  on disk but absent from `provides.skills`. Creating the skill directory in one phase and
  registering it in a later phase therefore leaves doc-lint red in between. Registration cannot
  be deferred.
- **The README-mention check** (line 1178-1185) calls `fail` when a command listed in
  `provides.commands` is not `grep -q "/$cmd_name"`-matchable in the declaring extension's own
  `README.md`. `agent-system/extensions/books/README.md` carries a *second* Commands table and a
  second Skill-Agent Mapping table — a surface the research report did not name — and both need
  the new rows.

Accordingly each authoring phase registers its own artifact in the same phase, rather than a
single trailing registration phase.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation was
performed and no roadmap phases are included.

## Premise Re-Validation

The dispatch's `## Premise Re-Validation` section extracted one trigger-class line (a hard
always/never claim). Checked against live state at plan time:

| Dispatch claim | Verdict | Evidence |
|----------------|---------|----------|
| Source store is `agent-system/extensions/books/**`; never a deployed `.claude/**` tree | **Confirmed unchanged** | `ls agent-system/extensions/books/` lists the live source store (agents, commands, context, EXTENSION.md, hooks, index-entries.json, manifest.json, opencode-agents.json, README.md, rules, scripts, settings-hooks.json, skills) |
| `commands/` contains exactly `book.md`, `books.md`, `certify.md`; no `reconcile.md` | **Confirmed unchanged** | `ls agent-system/extensions/books/commands/` returns exactly those three |
| `skills/` contains seven skills including two `-hard` variants | **Falsified in the source store** | `ls agent-system/extensions/books/skills/` returns exactly five: `skill-books-build`, `skill-books-certify`, `skill-books-implementation`, `skill-books-research`, `skill-books-review`. No `-hard` variants exist here. Consistent with the research report's own finding. Immaterial to this task, which touches none of them; there is no reconcile skill either way |
| Scope item 4's `merge-sources/claudemd.md` is the table-edit target | **Falsified** | The directory does not exist; `manifest.json` declares `merge_targets.claudemd.source = "EXTENSION.md"`. Retargeted to `EXTENSION.md` |
| `manifest.json`'s `provides.commands` / `provides.skills` are the two registration arrays | **Confirmed** | `provides.commands` = `["book.md","certify.md","books.md"]`; `provides.skills` = `["skill-books-research","skill-books-implementation","skill-books-build","skill-books-certify","skill-books-review"]` |
| `book.md` carries a stale "no definition file exists for it" note | **Confirmed present** | `agent-system/extensions/books/commands/book.md` lines 13-19 |

The two underlying probes' read-only/stdout-only/build-free headers were verified by the research
dispatch in the consuming repository (`/home/benjamin/Projects/Logos/Verification`) and are not
re-measured here; Phase 4's acceptance step re-confirms the no-write property empirically.

### Measured gate baseline

Measured at plan time against starting commit **192535508**:

```
bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim
  -> exit 0; "PASS -- 3 check(s), 0 failure(s)"
     [PASS] doc-lint reports no failures
     [PASS] STRICT_CORE_DEPLOY reports no undeployed event files
     [PASS] task-reference lint reports no findings
```

Gates 3 and 4 are green at the starting commit, so every phase criterion below is phrased
**absolutely**, not baseline-relative.

## Goals & Non-Goals

**Goals**:

- A `/reconcile` command definition at `agent-system/extensions/books/commands/reconcile.md`,
  modeled on `books.md`'s thin flag-parsing Layer-2 shape.
- A direct-execution `skill-books-reconcile` at
  `agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md`, carrying the aggregation
  rule, the `unknown`-handling discipline, the interactive proposal gate, and the report path.
- Both registered in `manifest.json`, `EXTENSION.md`, and `README.md` so
  `check-extension-docs.sh` passes at every phase boundary.
- `book.md`'s stale "no definition file exists" note corrected to point at the real command.
- A successful redeploy and an acceptance run in a repository that loads the `books` extension.

**Non-Goals**:

- No lifecycle postflight hook and no write guard. Those are owned by the serialized successor
  task's adjudication; `manifest.json` gains no `hooks` entry here.
- No write path added to either underlying probe, and no build or certifier run triggered.
- No committed reconciled record, and no implementation of the eight-clause `book.typ`
  reconciliation contract of the book convention's Decision 17 clause 9
  (`context/project/books/standards/reconciliation-contract.md`), which stays unbuilt.
- No new agent, and no `routing_agents` / `keyword_overrides` / `observers` manifest entry.
- No new context file, therefore no `index-entries.json` change.
- No hand-authored file under any deployed `.claude/**` tree.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `EXTENSION.md` is 58 lines against Rule U's `(( actual > 60 ))` ceiling; the two new table rows consume the entire remaining headroom, landing at exactly 60 | M | H | Add exactly one line per phase and no more. If a third line is ever needed, trim existing prose in the same edit rather than overflowing. Phase 2's verification asserts `wc -l` is at most 60 |
| Naming collision with Decision 17's heavier, unbuilt `book.typ`-rewriting "reconciliation" contract | M | M | `reconcile.md` states the distinction explicitly near its Purpose (research Recommendation 7), and every task `/reconcile` proposes cites the specific probe signal that triggered it rather than bare "reconcile book X" language |
| Both probes report many `unknown` / `not_implemented` signals today, so a naive aggregation would propose spurious tasks against structurally-unbuilt machinery | H | H | `SKILL.md` treats `unknown` as a distinct, non-actionable state, never promoted to drift — mirroring both probes' own house convention ("an `unknown` is distinguishable from a zero"; "ABSENT DOCUMENTATION IS NOT A FINDING"). Phase 1's verification reads the relevant `SKILL.md` section back to confirm it |
| This repository does not load the `books` extension, so "Deploy succeeds" cannot be verified here | H | H | Phase 4 runs deploy and acceptance against a host that loads `books` (`/home/benjamin/Projects/Logos/Verification`, confirmed by the research dispatch to resolve `extensions.books.source_dir` back to this source store), not against this repository's own `.claude/` tree |
| `AskUserQuestion` is unreachable from a dispatched subagent on this harness (measured, per `skill-books-review`) | M | M | `skill-books-reconcile`'s frontmatter carries no `Agent` tool and its prose states that every interactive gate executes in the lead session that invoked the command |
| Six sibling tasks are dispatched this same cycle on this shared working tree | M | H | Per the dispatch's territory block: re-read each file immediately before editing, stage only this task's own hunks with an explicit file list, never run `git-snapshot.sh` in its reverting default mode, and stop and report any foreign commit or modification rather than dismissing it. No sibling's declared `file_scope` overlaps this plan's paths |

## Decisions

- **Registration is co-located with authoring, not deferred to a trailing phase.** Forced by
  `check-extension-docs.sh` Rule A and its README-mention check, both of which call `fail`
  (above). Each authoring phase is independently doc-lint-green at its own boundary.
- **`agent-system/extensions/books/README.md` is a first-class edit target.** It carries its own
  Commands table (lines 58-64) and Skill-Agent Mapping table (lines 66-74), and the
  README-mention check greps it for `/reconcile`. It is a commit-blocking coupled surface for the
  `provides.commands` edit, so it is declared in, and edited by, the same phase.
- **`/reconcile` becomes a fourth consuming site of the non-blocking convention-version staleness
  comparison** (research Recommendation 6). `context/project/books/README.md` currently says "the
  three consuming sites below" and enumerates three; adding the fourth moves that count, so that
  file is declared in the same phase that adds the pointer.
- **No `index-entries.json` edit**, because the single-mode flow is inlined in `SKILL.md` rather
  than extracted to a new `context/project/books/patterns/` file. Should a future second consumer
  of the aggregated signal set appear, extracting that file then is the right time to add the
  index entry.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: each phase
consumes a contract the prior phase settles, and Phases 1 and 2 both edit `manifest.json`,
`EXTENSION.md`, and `README.md` (different hunks), so they must not run concurrently.

---

### Phase 1: Author and Register `skill-books-reconcile` [COMPLETED]

**Goal**: The aggregation substance exists as a registered direct-execution skill, and the
extension is doc-lint-green with it present.

**Tasks**:

- [x] Re-read `agent-system/extensions/books/skills/skill-books-review/SKILL.md` immediately
      before authoring, to copy its live frontmatter contract rather than a remembered one. *(completed)*
- [x] Create `agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md` with
      frontmatter carrying `allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion` —
      deliberately **no `Agent` tool** — and prose stating that every interactive gate executes
      in the lead session that invoked the command. *(completed)*
- [x] Document the invocation shape: corpus-wide by default with an optional `[ROOT]...` filter;
      one `books/tool/book-health.sh --json` call; one `books/tool/docs-stage.sh --json` call per
      book directory yielded by the same `git ls-files` corpus-discovery recipe `book-health.sh`
      itself uses. *(completed)*
- [x] Document the aggregation rule over the two probes' combined signal set, naming the
      `{"status": "computed"|"unknown"|"struck"|"not_implemented"}` shape `book-health.sh`
      emits per signal and the `absent`/`unknown`/`notes` keys `docs-stage.sh` emits. *(completed)*
- [x] Document `unknown` as a distinct, non-actionable state that is never promoted to a drift
      finding, citing both probes' own house convention. *(completed)*
- [x] Document the write boundary explicitly: neither probe gains a write path, no build runs, no
      certifier runs, and the only file written is the aggregated report. *(completed)*
- [x] Document the report destination:
      `specs/books-evidence/reconciliations/{YYYYMMDD}-reconcile.md` in the consuming repository. *(completed)*
- [x] Document the interactive proposal step, requiring each proposed task to cite the specific
      probe signal that triggered it (never bare "reconcile book X" phrasing). *(completed)*
- [x] Add the one-line pointer to the non-blocking convention-version staleness comparison in
      `context/project/books/README.md`, rather than a second copy of the five-step procedure. *(completed)*
- [x] Correct `context/project/books/README.md`'s "the three consuming sites below" count to four
      and add `skills/skill-books-reconcile/SKILL.md` to its `**Consuming sites**` enumeration. *(completed)*
- [x] Add `"skill-books-reconcile"` to `manifest.json`'s `provides.skills` array. *(completed: also added "book-health.sh" and "docs-stage.sh" to manifest.json's external_scripts array, forced by check-extension-docs.sh Rule E once the new SKILL.md named those consumer-repo-only scripts -- see phase notes below)*
- [x] Add the skill row to `EXTENSION.md`'s Skill-Agent Mapping table, following the existing
      three-column convention — **exactly one added line**. *(completed: 58 -> 59 lines)*
- [x] Add the skill row to `README.md`'s Skill-Agent Mapping table, following its existing
      three-column convention. *(completed)*
- [x] Confirm no file in this phase contains a task-number reference
      (`rules/no-task-references-in-deliverables.md`) or record-versioning language
      (`rules/no-record-versioning-in-deliverables.md`). *(completed: grep confirmed clean)*

**Phase Notes**: Two gate collisions surfaced and were resolved in-phase, both recorded to the
issue log: (1) naming `book-health.sh`/`docs-stage.sh` by bare name in the new `SKILL.md` tripped
`check-extension-docs.sh` Rule E (script referenced in docs/skills/agents but not declared);
remedied by adding both to `manifest.json`'s `external_scripts` array, following the existing
`approve.sh` precedent for a consumer-repository-only script. (2) The one-line edit to
`context/project/books/README.md` staled its `index-entries.json` `line_count` entry (Rule R);
remedied by running the deployed `bash .claude/scripts/generate-context-line-counts.sh --write`
regenerator (source-store copy refuses to run outside a deployed tree). Both remedies confirmed
by a green `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
/home/benjamin/.config/nvim` re-run.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: This phase asserts it adds exactly one line to `EXTENSION.md` (58 lines at
the starting commit, against Rule U's `(( actual > 60 ))` ceiling). The implementer confirms with
`wc -l < agent-system/extensions/books/EXTENSION.md` before and after, expecting 58 then 59.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md
agent-system/extensions/books/manifest.json agent-system/extensions/books/EXTENSION.md
agent-system/extensions/books/README.md
agent-system/extensions/books/context/project/books/README.md` covers this phase — the selector,
run once over this whole set at plan time, mapped every one of its touched paths to real suites
(74 of them, none unmapped), so a narrowed run is a genuine covering check here.

**Files to modify**:
- `agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md` - new file: the direct-execution skill carrying the aggregation rule, unknown-handling, write boundary, report path, and interactive proposal gate
- `agent-system/extensions/books/manifest.json` - add `"skill-books-reconcile"` to `provides.skills`
- `agent-system/extensions/books/EXTENSION.md` - add one skill row to the Skill-Agent Mapping table
- `agent-system/extensions/books/README.md` - add one skill row to its Skill-Agent Mapping table
- `agent-system/extensions/books/context/project/books/README.md` - exists (verified at plan time, lines 118-133); add the fourth consuming-site pointer and correct the "three consuming sites" count to four. If the `**Consuming sites**` paragraph or its count is no longer present when this phase runs, add the pointer in whatever shape the live file then uses and record the divergence in the phase notes rather than inventing a target

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 with zero failures — this is the check that proves Rule A is satisfied (the new skill
  directory is registered) and that the task-reference lint finds nothing.
- `wc -l < agent-system/extensions/books/EXTENSION.md` reports at most 59.
- `jq -e '.provides.skills | index("skill-books-reconcile")'
  agent-system/extensions/books/manifest.json` succeeds.
- Read back `SKILL.md`'s `unknown`-handling section and confirm it states `unknown` is
  non-actionable and never promoted to a drift finding.
- Read back `SKILL.md`'s frontmatter and confirm `Agent` is absent from `allowed-tools`.

---

### Phase 2: Author and Register the `/reconcile` Command [COMPLETED]

**Goal**: `/reconcile` exists as a thin, registered Layer-2 command delegating to
`skill-books-reconcile`, with every mechanically-checked registration surface updated.

**Tasks**:

- [x] Re-read `agent-system/extensions/books/commands/books.md` immediately before authoring, to
      copy its live skeleton. *(completed)*
- [x] Create `agent-system/extensions/books/commands/reconcile.md` on `books.md`'s skeleton:
      frontmatter with a `description:` line only (no `argument-hint`/`allowed-tools`, matching
      `books.md`), a Purpose / Layer / Delegates-To block naming
      `skill-books-reconcile (direct execution)`, an argument-parsing step for the optional
      `[ROOT]...` filter, a single-mode `<workflow_execution>` block, an `<error_handling>`
      block, and a `<state_management>` block with its own Reads/Writes table. *(completed)*
- [x] Include the Read-Only-vs-Mutating-at-a-glance table `books.md` carries, stating that both
      probes are read-only and that the only write is the aggregated report. *(completed)*
- [x] State the Decision 17 distinction in one or two sentences near the Purpose: this is not the
      eight-clause `book.typ` reconciliation contract
      (`context/project/books/standards/reconciliation-contract.md`), which remains unbuilt. *(completed)*
- [x] Do **not** adopt the generic `command-template.md` GATE IN / session-ID machinery —
      `/reconcile` is not task-scoped, and `/book`, `/certify`, and `/books` all omit it. *(completed)*
- [x] Add `"reconcile.md"` to `manifest.json`'s `provides.commands` array. *(completed)*
- [x] Add the command row to `EXTENSION.md`'s Commands table — **exactly one added line**. *(completed: 59 -> 60 lines, exactly the Rule U ceiling)*
- [x] Add the command row to `README.md`'s Commands table, following its longer-description
      convention, and confirm the literal string `/reconcile` is `grep`-matchable there (the
      README-mention check's exact predicate). *(completed)*
- [x] Confirm no task-number reference and no record-versioning language in either new or edited
      file. *(completed: grep confirmed clean)*

**Phase Notes**: `verify-touched.sh` correctly classified `reconcile.md` itself as unmapped
(`NO-SUITE-BY-CLASS`) and substituted its declared cost-class fallback suite set, including
`test-lint-dead-command-recommendations.sh` — which, before this phase, would have failed: Phase
1 alone left `/reconcile` mentioned in several files with no `reconcile.md` yet on disk, a real
(not fixture-only) gate 24 dead-command-recommendation violation, confirmed via
`bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh --verbose`
both before (7 VIOLATION lines) and after (0) this phase's edit landed. One further suite in the
resolved battery, `test-lint-state-writer-boundary.sh`, reported a NEW failure; re-run in
isolation it passed 28/0, attributed to the six-sibling-task concurrent batch per the plan's own
risk table, not to this phase's edits (recorded to the issue log).

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: This phase asserts it adds exactly one line to `EXTENSION.md`, taking it
from 59 to exactly 60 — the Rule U ceiling, with zero headroom left. The implementer confirms
with `wc -l` before and after; if the before-count is not 59, stop and reconcile against Phase
1's notes rather than adding the line blind.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/books/commands/reconcile.md agent-system/extensions/books/manifest.json
agent-system/extensions/books/EXTENSION.md agent-system/extensions/books/README.md` covers this
phase — the selector, run once over this whole set at plan time, returned a mixed output
(`reconcile.md` unmapped alongside 55 real suites), and per `plan-format.md` the honest claim
names those real suites, which that one narrowed invocation runs.

**Files to modify**:
- `agent-system/extensions/books/commands/reconcile.md` - new file: thin Layer-2 flag-parsing command delegating to `skill-books-reconcile`
- `agent-system/extensions/books/manifest.json` - add `"reconcile.md"` to `provides.commands`
- `agent-system/extensions/books/EXTENSION.md` - add one command row to the Commands table
- `agent-system/extensions/books/README.md` - add one command row to its Commands table; this edit is what satisfies the README-mention check that the `provides.commands` edit above would otherwise fail

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 with zero failures — this is the check that proves the README-mention coupling is
  satisfied.
- `wc -l < agent-system/extensions/books/EXTENSION.md` reports at most 60.
- `grep -q "/reconcile" agent-system/extensions/books/README.md` succeeds.
- `jq -e '.provides.commands | index("reconcile.md")'
  agent-system/extensions/books/manifest.json` succeeds.
- `reconcile.md` contains the Decision 17 distinction sentence and a Reads/Writes table naming
  both probes as read-only.

---

### Phase 3: Correct `book.md`'s Stale Out-of-Scope Note [COMPLETED]

**Goal**: `book.md` no longer asserts that no definition file exists for the reconciliation
command.

**Tasks**:

- [x] Re-read `agent-system/extensions/books/commands/book.md` lines 13-19 immediately before
      editing. *(completed: text was at the same lines)*
- [x] Rewrite the **Out of scope** note so it points at the real `/reconcile` command and
      `skill-books-reconcile`, replacing the assertion "no definition file exists for it and none
      should be created to satisfy this mention". *(completed)*
- [x] Keep the lifecycle-hook and write-guard half of the sentence, restated as scoped-but-not-
      yet-adjudicated rather than unbuilt-and-unscoped, and without any task-number reference. *(completed)*
- [x] Keep the existing final sentence ("If this command's output surfaces a drifted-docs signal,
      it is reported, never silently skipped or 'fixed' inline") unchanged. *(completed)*

**Timing**: 0.25 hours

**Depends on**: 2

**Verification Tier**: prose

**Scope Hypothesis**: This phase asserts the stale note occupies `book.md` lines 13-19. Verified
present at plan time by reading that range. If the text has moved or changed when this phase runs,
locate it by its distinctive string "no definition file exists for it" rather than by line number,
and record the divergence in the phase notes.

**Tier Justification**: The edit is confined to one markdown prose block with no executable
surface, and the selector returned `__FULL_SWEEP__` for `book.md` alone (no suite covers it), so
per `plan-format.md`'s sub-case (b) the covering check is
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
/home/benjamin/.config/nvim` alongside the `prose` tier's diff read-through.

**Files to modify**:
- `agent-system/extensions/books/commands/book.md` - exists (verified at plan time; the stale note is at lines 13-19). Rewrite the Out-of-scope note to point at the real `/reconcile` command and skill

**Verification**:
- Diff read-through confirming every changed hunk lies inside the Out-of-scope prose block.
- `grep -c "no definition file exists" agent-system/extensions/books/commands/book.md` reports 0.
- `grep -q "/reconcile" agent-system/extensions/books/commands/book.md` succeeds.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 with zero failures.

---

### Phase 4: Redeploy and Acceptance Run [COMPLETED]

**Goal**: The new command and skill reach a deployed tree and are proven to work end to end
against a book with known drift, with neither probe writing a file.

**Tasks**:

- [x] Resolve a host repository that loads the `books` extension by reading its
      `.claude-extensions.json` and confirming `extensions.books.source_dir` points back at this
      source store. The research dispatch confirmed `/home/benjamin/Projects/Logos/Verification`
      does; re-confirm rather than assume, and stop and report if no such host resolves.
      *(completed: re-confirmed live, resolves to this exact source store)*
- [x] Redeploy the `books` extension into that host. *(completed; see phase notes for the
      unrelated gate-14 finding)*
- [x] Confirm `/reconcile` appears in the host's generated `.claude/CLAUDE.md` Commands table and
      `skill-books-reconcile` in its Skill-Agent Mapping table. *(completed)*
- [x] Confirm the host's deployed tree carries `.claude/commands/reconcile.md` and
      `.claude/skills/skill-books-reconcile/SKILL.md`. *(completed)*
- [x] Record a `git status --porcelain` snapshot of the host repository, then run `/reconcile`
      against a book with known drift. *(completed: ran book-health.sh --json corpus-wide plus
      docs-stage.sh per book, found real per-book drift -- 8 of 33 books have no documentation
      file at all, e.g. Bracha's declared book.typ names no file that exists -- and wrote
      specs/books-evidence/reconciliations/20261130-reconcile.md)*
- [x] Confirm one aggregated report is produced and one interactive task proposal is offered.
      *(partially completed -- see phase notes: the report is produced and names exactly what
      the proposal would offer, but the interactive AskUserQuestion gate itself could not be
      fired from this dispatched-agent context, the same documented harness limitation
      skill-books-reconcile's own prose states)*
- [x] Re-run `git status --porcelain` in the host and confirm the only new or modified path is the
      aggregated report under `specs/books-evidence/reconciliations/` — no certificate, no
      evidence log, no `book.typ`, no build artifact. This is the empirical proof that neither
      probe wrote anything. *(completed: diff of before/after git status --porcelain shows
      exactly one new line, the reconciliations/ directory)*
- [x] Confirm each proposed task cites the specific probe signal that triggered it, and that no
      signal reported `unknown` was promoted to a drift finding. *(completed: the report's
      Interactive Proposal section names each would-be task by its exact docs-stage.sh absent/
      notes finding; the corpus-wide book_record absence and every unknown/struck signal are
      explicitly excluded from the finding set)*
- [x] Run the scoped touched-path check over this task's own paths and record the result.
      *(completed: verify-touched.sh over all 7 touched source-store paths -- 75 passed, 1 failed
      [EXPECTED, test-gate-cache-equivalence.sh], 0 NEW)*
- [x] Record in the phase notes that the complete gate set is deferred to the orchestration close
      rather than independently run in this dispatch. *(completed; see phase notes)*

**Phase Notes**:

1. **Deploy landed; host's own full verify-deploy reported one unrelated FAIL.**
   `deploy-headless.sh` returned `RESULT=landed_verify_red`: the deploy itself landed correctly
   (confirmed directly -- `.claude/commands/reconcile.md`, `.claude/skills/skill-books-reconcile/
   SKILL.md`, and both CLAUDE.md table rows are all present), but the host's own fast-gate sweep
   failed gate 14 (`check-runtime-file-tracking.sh`) over dozens of tracked ephemeral progress
   files under `specs/archive/**`, entirely unrelated to books/`/reconcile`. Confirmed pre-
   existing and out of this task's scope: those files were committed in an old `todo: archive`
   commit (`fff25540`) long before this deploy, and `deploy-headless.sh` never touches
   `specs/archive/**`. Every other gate in that sweep passed or correctly skipped (deploy-
   consumer skips).
2. **The interactive proposal gate could not be exercised from this dispatch.** `AskUserQuestion`
   is unavailable to this dispatched implementation agent, identically to the documented
   constraint `skill-books-reconcile`'s own `SKILL.md` states for itself (and `skill-books-
   review` before it). The acceptance run therefore produced the aggregated report and named,
   in prose, exactly what the proposal step would offer -- one task per drifted book, each citing
   its own `docs-stage.sh` finding -- without firing the actual `AskUserQuestion` call. This
   mirrors the plan's own Risk table entry for this exact limitation.
3. **Full gate-set deferral**: per the dispatch's Batch Gate Deferral directive, the complete
   gate set for this multi-task batch is deferred to the once-per-invocation orchestration close
   (`verify-deploy.sh`, no `closing_gate` declared in this repository), never independently run
   in this dispatch. This phase's own scoped discharge is the `verify-touched.sh` run named above
   plus the targeted `lint-dead-command-recommendations.sh` and gate 3/4 checks already run in
   Phases 1-3.

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: This phase asserts the host repository
`/home/benjamin/Projects/Logos/Verification` loads the `books` extension with `source_dir`
resolving to this source store. That is a research-dispatch finding about another repository's
state, not a fact this plan controls; the implementer re-reads that host's
`.claude-extensions.json` before deploying and, if it no longer resolves, reports the blocker
rather than deploying into a host that does not load `books`.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration (the deploy), an implicit scope claim over the entire deployed tree that no real declared path can express
- `agent-system/extensions/books/commands/book.md` - no content change expected; declared because the deploy reads it and a drift finding here would be corrected in this phase

**Verification**:
- The deploy completes without error, and the host's generated `.claude/CLAUDE.md` Commands table
  contains `/reconcile` while its Skill-Agent Mapping table contains `skill-books-reconcile`.
- `git status --porcelain` in the host repository, compared before and after the `/reconcile` run,
  differs only by the aggregated report path under `specs/books-evidence/reconciliations/`.
- The run produced exactly one aggregated report and one interactive task proposal.
- Scoped in-dispatch obligation, per `plan-format.md`'s `## Verification Tiers` section:
  `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/books/commands/reconcile.md
  agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md
  agent-system/extensions/books/manifest.json agent-system/extensions/books/EXTENSION.md
  agent-system/extensions/books/README.md
  agent-system/extensions/books/context/project/books/README.md
  agent-system/extensions/books/commands/book.md`
  exits 0 (source-store form:
  `bash agent-system/extensions/core/scripts/verify-touched.sh <same paths>`; use whichever
  resolves in the repository the dispatch is running in).
- Under `/orchestrate`, the complete gate set is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently invoked as this phase's own
  criterion. On a standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [x] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
      /home/benjamin/.config/nvim` exits 0 with zero failures at every phase boundary (green at
      starting commit 192535508, so an absolute criterion). *(confirmed at every phase boundary,
      Phases 1-3)*
- [x] `check-extension-docs.sh` Rule A is satisfied: the new skill directory is in
      `provides.skills`. *(confirmed)*
- [x] The README-mention check is satisfied: `/reconcile` is `grep`-matchable in
      `agent-system/extensions/books/README.md`. *(confirmed)*
- [x] `wc -l < agent-system/extensions/books/EXTENSION.md` is at most 60 (Rule U ceiling).
      *(confirmed: exactly 60)*
- [x] `jq -e '.provides.commands | index("reconcile.md")'` and
      `jq -e '.provides.skills | index("skill-books-reconcile")'` both succeed. *(confirmed)*
- [x] `manifest.json` gained no `hooks`, `routing_agents`, `keyword_overrides`, or `observers`
      entry *(confirmed)*; `index-entries.json` **did change** -- a one-line
      `line_count` regeneration for `context/project/books/README.md` after Phase 1's one-line
      edit there, via the sanctioned `generate-context-line-counts.sh --write` regenerator
      (check-extension-docs.sh Rule R forced this; recorded in the Phase 1 issue log and phase
      notes). This is a necessary, mechanical consequence of the plan's own Decision to add the
      fourth consuming-site pointer, not a scope excursion.
- [x] No file under `agent-system/**` contains a task-number reference or record-versioning
      language. *(confirmed via grep at every phase)*
- [x] No file was hand-authored under any deployed `.claude/**` tree. *(confirmed: every edit
      landed under agent-system/extensions/books/**, deployed via deploy-headless.sh)*
- [x] Acceptance: a `/reconcile` run against a book with known drift produces one aggregated
      report plus an interactive task proposal, and the host repository's working tree shows no
      write other than that report. *(confirmed for the report and the write-boundary; the
      interactive proposal step itself could not be fired from this dispatched-agent context --
      see Phase 4 notes -- so the report instead states in prose exactly what it would offer)*

## Artifacts & Outputs

- `agent-system/extensions/books/commands/reconcile.md` (new)
- `agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md` (new)
- `agent-system/extensions/books/manifest.json` (two array entries added)
- `agent-system/extensions/books/EXTENSION.md` (two table rows added)
- `agent-system/extensions/books/README.md` (two table rows added)
- `agent-system/extensions/books/context/project/books/README.md` (fourth consuming-site pointer; count corrected)
- `agent-system/extensions/books/commands/book.md` (stale Out-of-scope note corrected)
- A regenerated `.claude/**` tree in the host repository that loads the `books` extension
- One aggregated reconciliation report produced by the acceptance run, under the host's
  `specs/books-evidence/reconciliations/`

## Rollback/Contingency

Every phase's edits are either a new file or a one-line table/array addition, so reverting is
cheap and surgical: delete the two new files and revert the single hunk in each of
`manifest.json`, `EXTENSION.md`, `README.md`, `context/project/books/README.md`, and `book.md`.

Prefer fixing forward (`rules/error-handling.md`'s write-gating constraint) over any operation
that discards uncommitted work. If a genuine whole-tree rollback becomes necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag — and note that this dispatch runs under
concurrency with six sibling tasks on a shared tree, so a reverting snapshot would discard their
in-flight work too. For an ordinary defensive checkpoint before Phase 4's deploy, use
`bash .claude/scripts/git-snapshot.sh 383 --no-revert`, which is durable without reverting the
working tree.

A failed deploy or acceptance run leaves the source store intact and correct; re-running the
deploy after correcting the host's resolution is the recovery path, not reverting the authored
files.
