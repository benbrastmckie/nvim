# Implementation Plan: Task #733

- **Task**: 733 - Slice submission ergonomics and branch readiness
- **Status**: [IMPLEMENTING]
- **Effort**: 5.75 hours
- **Dependencies**: Task 723 (completed), Task 724 (completed)
- **Research Inputs**: specs/733_slice_submission_ergonomics_and_branch_readiness/reports/01_slice-submission-ergonomics-branch-readiness.md
- **Artifacts**: plans/01_slice-submission-ergonomics-readiness.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `eae164ced`

## Overview

This plan delivers the four owned surfaces — a body-visible open prompt, a selection surface over
built slices, an in-prompt revise path, and a maturity report with a route onward — by editing
exactly three source-store files plus their two suites, with no amendment to any landed decision.
The arrangement was chosen so that one-slice-at-a-time build/push stays untouched (only the
forge-calling open step is batched), the maturity predicate's own contract stays byte-identical
(the richer report is a new reporting-only sibling function, following the precedent
`milestone_maturity_member_file_scope` already set in that same library), and the no-model-on-the-
body-path criterion is preserved *structurally* by a new static assertion rather than by prose
alone. The judgment-bearing branch-delineation review is deliberately closed out of scope.

### Research Integration

The research report settles all six WHAT TO SETTLE items with direct code evidence, and this plan
adopts its findings as follows:

- **Premise correction carried forward**: 724 (per-slice greenness) is `[COMPLETED]` and already
  integrated into `commands/slice.md` (STEP 5 item 4, STEP 6's "Per-slice greenness" bullet). The
  dispatch description's "724 and 725 modify the same open prompt" framing is stale for 724. Only
  the reviewer-offering record (725) is still open, and `specs/TODO.md` records *it* as depending
  on 733 — so item 6 is a forward-compatibility obligation on this plan, not a concurrent
  co-design. This plan discharges it by leaving a named extension point, not by designing 725.
- **Item 1**: `push-grant-lib.sh` already binds a `push_branch` grant to the named ref's own
  commit (`refs/heads/<REF>`), not `HEAD`; STEP 7 is already the sole forge-calling step; STEP 6
  already batches the whole series for the greenness bullet. Batching only the open bullet
  therefore needs zero amendment to one-at-a-time.
- **Item 4**: `ss_write_pr_body_if_absent`'s own header comment carries the acceptance criterion
  verbatim ("no agent dispatch, no model call, no summarization") and its write-once guard
  (`[ -f "$path" ] && return 0`) is the already-existing, merely-invisible hand-edit affordance.
  The report's warning that STEP 4's existing model-interpreted `revise` must NOT be reused for
  the body is adopted as a hard design constraint below.
- **Item 5**: every live `.slices[].state` comparison in `slice-series.sh` tests only `"merged"`
  or `"proposed"`; no exhaustive `case` exists. Additive representation is safe.

### Carried-Figure Re-Validation (dispatch Premise Re-Validation section)

The dispatch flagged seven description lines as trigger-class shapes. Checked against the prior
research artifact and live state at plan time; results stated explicitly even where unchanged:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/\*\*"** — **confirmed live**.
   `.claude-extensions.json`'s `extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and all three target files exist
   at the mirrored paths under it.
2. **"/slice ... cannot ... show them what they are about to publish"** (the four measured
   observations a-d) — **confirmed by direct read**. STEP 7's `gh pr create` line passes
   `--body-file` with no preceding display; STEP 6's open bullet iterates per slice with no
   `multiSelect`; STEP 1's refusal prints `$MILESTONE_MATURITY_MESSAGE` and STOPs.
3. **"(d) ... sited BESIDE the maturity predicate, never inside it"** — **honored and sharpened**.
   `milestone-maturity-lib.sh` already contains a reporting-only sibling function
   (`milestone_maturity_member_file_scope`) that is not part of the predicate; Phase 1 follows
   that precedent exactly and changes no line of `milestone_maturity_evaluate`.
4. **"The maturity predicate is specified as computable entirely from specs/state.json"** —
   **confirmed** by the library's own header comment, which also exports
   `MILESTONE_MATURITY_CLAUSE`, making a per-clause report derivable without touching the
   predicate.
5. **"The series document's slice state vocabulary must distinguish ..."** — **confirmed
   additive**; see Item 5 above. This plan chooses a sibling field over a sixth `state` value;
   rationale in Decisions.
6. **"THE APPROVE GATE IS UNCHANGED, AND /slice REMAINS USER-ONLY"** — **honored**; no phase adds
   `Agent` or `Skill` to `commands/slice.md`'s `allowed-tools`, and every forge call still needs
   an explicit per-slice "yes".
7. **"slice-series.sh's static assertion ... must still pass"** — **confirmed present** at
   `scripts/tests/test-slice-series.sh:171-176` and **measured green at the starting commit**
   (see Plan-Time Baseline).

### Plan-Time Baseline

Measured at the starting commit `eae164ced`, before any edit. The suite set is the union of what
`suite_selection_select` returns for every path this plan touches — not just the two suites whose
names appear in the phase bodies — resolved against `scripts/lib/suite-selection-lib.sh`:

```
bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only \
  test-milestone-maturity-lib.sh,test-slice-series.sh,test-slice-greenness.sh,\
  test-migrate-roadmap-to-milestones.sh,test-orchestrate-conclusion-roadmap.sh,\
  test-roadmap-generation.sh,test-audit-task-proposals.sh,test-deploy-orphans.sh,\
  test-deploy-propagation.sh,test-handoff-dispatch-identity.sh,\
  test-runtime-file-tracking.sh,test-session-runtime-files.sh
-> [run-all] 12 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 12 total   (exit 0)
```

Every suite this plan's touched paths select is **green at the starting commit**, so Phases 1-3
may phrase their criteria absolutely. Phase 4's touched-path gate scope exceeds its own edit scope
(a deploy regenerates the whole tree), so its criterion is phrased baseline-relative against this
measured figure.

Note the entry point: the **source-store** `run-all.sh`
(`agent-system/extensions/core/scripts/tests/run-all.sh`), not the deployed
`.claude/scripts/tests/run-all.sh`. Phases 1-3 use the source-store entry point for the same
reason the task record names — a gate resolved from the deployed mirror before a redeploy silently
tests stale code.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` was set; no roadmap phases
are added and no roadmap file was consulted or modified.

## Goals & Non-Goals

**Goals**:
- The operator sees the request body, read from the file that will be published, before any forge
  call.
- One selection surface over the slices currently eligible to open, submitting exactly the chosen
  subset and leaving the rest built and explicitly deferred.
- A revise path reachable at the prompt, with the no-model-on-the-body-path criterion preserved by
  a mechanical assertion, not by prose alone.
- A maturity refusal that reports per declared member and names a per-clause route onward.
- The maturity predicate's inputs, verdicts, clauses, and messages unchanged.
- Forward compatibility: a future reviewer picker folds into the same open prompt without a second
  redesign of that territory.

**Non-Goals**:
- Any amendment to the one-slice-at-a-time build decision or to the one-live-push-grant model.
- A judgment-bearing branch-delineation review (closed out of scope — see Decisions).
- Automatic task creation, or any dispatch of `/spawn`, `skill-spawn`, or any agent from `/slice`.
- Designing the reviewer-offering surface itself.
- Resolving the `AskUserQuestion` option-ceiling convention inconsistency repo-wide (recorded as
  a follow-up).
- Any push, checkout, merge, or second forge call site.

## Decisions

These are the WHAT TO SETTLE items, settled. They are design choices made at plan time from the
research evidence, not research questions.

- **Item 1 — one-at-a-time stands, unamended.** Batch **only** STEP 6's "A request to open"
  bullet. STEP 5's `build --only` and the single printed `/please push` line are untouched. A
  forge call consumes no push grant, so batching the open decision crosses no grant invariant.
- **Item 2 — the judgment-bearing review is out of this record's scope.** The task record names
  that as a legitimate closing position. Surface (d) is discharged *mechanically*: a per-member
  report plus a per-clause route, derived from `MILESTONE_MATURITY_CLAUSE` and `specs/state.json`.
  Rationale for closing rather than building: the in-command-narration option would make a
  judgment claim with no mechanical check behind it at the one gate the command is most
  load-bearing at, and the dispatched-agent option requires adding `Agent` to a user-only
  command's `allowed-tools` — a visible widening of a deliberately narrow grant set for a surface
  this record does not own. The predicate's contract is unchanged either way.
- **Item 3 — printed guidance only.** The refusal report names, per clause, the route that
  actually applies: `member_partial_or_blocked` -> the `/spawn` decomposition line;
  `member_not_done` -> continue that member's own lifecycle; `milestone_not_dispatched` and
  `no_declared_members` -> `/roadmap`'s territory; `milestone_not_found` -> a data error to fix in
  the state layer. No hand-off is automatic, and no `Skill` grant is added.
- **Item 4 — two mechanically distinct revise verbs.** STEP 4's existing free-text,
  model-interpreted `revise` over the *candidate document* is untouched and is not reused. The
  body revise offers two arms: (a) print the body's path and stop, for an external edit that the
  write-once guard preserves across rebuilds; (b) accept the operator's literal replacement text
  and transcribe it byte-for-byte with `Write`, then re-read the file from disk and display it in
  full for a second approve-or-cancel. The structural guarantee is that the published bytes are
  always the bytes on disk at the body path, displayed from disk immediately before the call, and
  the forge arms always reference that path (`--body-file` / `$(cat ...)`) and never an inline
  body string — asserted mechanically in Phase 3.
- **Item 5 — a sibling field, not a sixth `state` value.** `slices[]` gains `open_deferred`
  (boolean) and `open_deferred_at` (ISO-8601 string). `state` stays the build/publication
  lifecycle axis; deferral is an orthogonal operator-intent axis. A sixth `state` value would have
  to overwrite `built`/`pushed`, losing the fact a deferred slice is still built, and would need a
  rewind on later open; a sibling field needs neither.
- **Item 6 — one prompt, one named extension point.** The open prompt's shape is fixed as:
  selection over eligible slices -> per selected slice, body display and approve/revise/skip ->
  the forge call. A future reviewer picker is a per-slice question inserted after body approval and
  before the forge call; the command body names that insertion point explicitly so the territory is
  not redesigned twice.
- **Option ceiling.** The selection surface uses `multiSelect: true` chunked to at most 4 options
  per question, honoring the documented 2-4 ceiling, with the full eligible set printed before the
  first chunk so the operator sees the whole picture regardless of chunking. The conflicting >20-
  candidate "Select all" precedent elsewhere in the convention set is **not** resolved here; it is
  recorded as a follow-up.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A body revise reintroduces a model call on the body path | H | M | Arm (b) is byte-for-byte transcription with a mandatory re-read-from-disk display before the call; Phase 3 adds a static assertion that both forge arms reference the body path and no inline body string |
| An edit to the maturity report leaks into the predicate | H | L | The report is a new sibling function; Phase 1 adds a regression case asserting evaluate's verdict/clause/message for all five clauses plus `ready` are unchanged |
| A new subcommand or field breaks the no-push/no-forge static assertion | H | L | `defer` performs only a jq read-modify-write on the series document; Phase 2's criteria re-run the existing static assertion explicitly |
| The eligible set exceeds the option ceiling on the measured nine-slice case | M | H | Chunked `multiSelect` with the full set printed first; chunking is specified, not left to the executing session |
| A deferred slice reads as an oversight on the next invocation | M | M | `open_deferred_at` plus a distinct printed line class in STEP 6; Phase 2 asserts `status` surfaces both fields |
| `orchestrator-runtime-files.md`'s subcommand row goes stale | L | H | Declared in Phase 2's own `Files to modify` and edited in the same phase |
| A pre-redeploy gate run silently tests the stale deployed mirror | M | H | Phases 1-3 run suite files directly against the source store; the deployed `run-all.sh` is used only in Phase 4, after redeploy |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files (Phase 1:
the maturity library and STEP 1 of the command; Phase 2: the series script and a context
standard), but both are sequenced ahead of Phase 3, which edits the same command file Phase 1
does.

---

### Phase 1: Maturity report and route onward, beside the predicate [COMPLETED]

**Goal**: A refused maturity evaluation produces a per-member report and a per-clause route onward
instead of one line, with `milestone_maturity_evaluate` byte-identical.

**Tasks**:
- [x] Read `scripts/lib/milestone-maturity-lib.sh` in full, in particular the header contract
      block and `milestone_maturity_member_file_scope` (the reporting-only sibling precedent this
      task follows). *(completed)*
- [x] Add `milestone_maturity_member_report <state_file> <archive_file> <milestone_id>` as a new
      sibling function placed immediately after `milestone_maturity_member_file_scope`. It emits
      one line per declared member (`project_number`, status, and title where resolvable) read
      from `active_projects` and the archive, reusing `MILESTONE_MATURITY_JQ_DEFS` and the same
      guard shape (`[ -f ... ] || return 0`, `jq -e 'type == "object"'`, `arch_arg="/dev/null"`
      fallback, `return 0` on every degrade path). Pure read; writes nothing; exports no new
      variable. *(completed)*
- [x] Add nothing to, and change no line of, `milestone_maturity_evaluate`,
      `milestone_maturity_candidate`, `MILESTONE_MATURITY_JQ_DEFS`'s existing definitions, or any
      of the five clause messages. *(completed)*
- [x] Extend the header comment block with the new function's contract, stating explicitly that it
      makes no verdict and is not consulted by the predicate. *(completed)*
- [x] In `commands/slice.md` STEP 1, replace the `On refuse:` branch's single-line-and-STOP body
      with: `$MILESTONE_MATURITY_MESSAGE` as the headline line (unchanged text), then the member
      report from the new function, then exactly one route line selected by
      `$MILESTONE_MATURITY_CLAUSE` per the Decisions table above. Still **STOP** — no partial
      proposal, no continuation to STEP 2. *(completed)*
- [x] Keep the route lines free of task-number references and of record-versioning language
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`): name commands and durable anchors, never
      "task N". *(completed)*
- [x] Extend `scripts/tests/test-milestone-maturity-lib.sh` with: one case per emitted report shape
      (members resolvable from `active_projects`; members resolvable from the archive; a degrade
      path with no state file, asserting exit 0 and empty output), and a regression case that
      asserts `MILESTONE_MATURITY_VERDICT`, `MILESTONE_MATURITY_CLAUSE`, and
      `MILESTONE_MATURITY_MESSAGE` for each of the five refusal clauses and for `ready` are exactly
      what they are today. *(completed)*
- [x] Run the selector-returned suite set via the source-store `run-all.sh --only` (never the
      deployed mirror) and confirm clean. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: The predicate has exactly five refusal clauses (`milestone_not_found`,
`no_declared_members`, `member_partial_or_blocked`, `member_not_done`,
`milestone_not_dispatched`), each with one exported message, and the library exports
`MILESTONE_MATURITY_CLAUSE` so a per-clause route is derivable without touching the predicate.
Confirm at implementation time by re-reading the library's header block and grepping
`MILESTONE_MATURITY_CLAUSE=` assignment sites; if a sixth clause exists, the route table gains a
line rather than the phase changing shape. This hypothesis EXCLUDES nothing from the task list
above — every task is compatible with any clause count.

**Tier Justification**: the covering check is the full suite set `suite_selection_select` returns
for this phase's touched paths — `test-milestone-maturity-lib.sh` (which covers every line of the
edited library, including the predicate-unchanged regression case this phase adds) plus
`test-migrate-roadmap-to-milestones.sh`, `test-orchestrate-conclusion-roadmap.sh` and
`test-roadmap-generation.sh` — run in full via the source-store `run-all.sh --only`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - adds a new
  member-report sibling function and its header contract, leaving the predicate untouched
- `agent-system/extensions/core/commands/slice.md` - STEP 1's `On refuse:` branch becomes a report
  plus one route line, still terminating in STOP
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - report cases plus
  the predicate-unchanged regression case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-milestone-maturity-lib.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-conclusion-roadmap.sh,test-roadmap-generation.sh`
  exits 0 with all 4 suites passing (all 4 green at the starting commit per the Plan-Time
  Baseline).
- `git diff` on `scripts/lib/milestone-maturity-lib.sh` shows additions only within the new
  function and the header block — zero changed lines inside `milestone_maturity_evaluate`.
- The five clause messages and the `ready` path are asserted unchanged by the new regression case,
  not merely inspected.

---

### Phase 2: Deferred-slice representation in the series document [COMPLETED]

**Goal**: The series document can record "built and deliberately held back" distinctly from "built
and not yet considered", written by a subcommand and surfaced by `status`, with `state` untouched.

**Tasks**:
- [x] Read `scripts/slice-series.sh`'s schema comment block, `USAGE` block, `ss_usage`,
      `ss_cmd_status`, and `ss_main`. *(completed)*
- [x] Add `open_deferred` (boolean, default absent/false) and `open_deferred_at` (ISO-8601 string)
      to the `slices[]` schema comment block, documented as an operator-intent axis orthogonal to
      `state`. *(completed)*
- [x] Add `ss_cmd_defer <document-path> <id> [--clear]`: a jq read-modify-write over the named
      slice only, setting both fields (or removing them under `--clear`), refusing with the
      existing `ss_refuse` idiom for an unknown id or a missing document. It must not read or write
      `state`, must not touch any other slice, and must perform no git ref operation. *(completed)*
- [x] Wire `defer` into `ss_main`'s `case`, into `ss_usage`, into the `USAGE` comment block, and
      into both the empty-subcommand and unknown-subcommand refusal messages' "expected one of"
      lists. *(completed)*
- [x] Add `open_deferred=` and `open_deferred_at=` to `ss_cmd_status`'s per-slice `STATUS` line,
      appended after the existing fields so no existing field position moves. *(completed)*
- [x] Update `context/standards/orchestrator-runtime-files.md`'s series-document row: the
      subcommand list gains `defer`, and the written-fields description gains the two new fields. *(completed)*
- [x] Extend `scripts/tests/test-slice-series.sh` with cases for: `defer` setting both fields;
      `status` surfacing them; `defer --clear` removing them; `state` unchanged across a
      defer/clear round trip; `defer` on an unknown id refusing with the documented exit code and
      writing nothing; and the existing static no-push/no-checkout/no-switch/no-merge/no-rebase/
      no-replay/no-forge assertion still passing over the extended script. *(completed)*
- [x] Run the selector-returned suite set via the source-store `run-all.sh --only` (never the deployed mirror) and confirm clean. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: `.slices[].state` is a documented-but-unenforced five-value field whose only
live comparisons in `slice-series.sh` test the literals `"merged"` and `"proposed"`, so adding
sibling fields collides with no existing branch. Confirm at implementation time by re-running
`grep -nE '"(proposed|built|pushed|open|merged)"' agent-system/extensions/core/scripts/slice-series.sh`
and checking that every hit is one of those two literals or a comment; if an exhaustive `case` has
appeared, extend it rather than proceeding. This hypothesis EXCLUDES editing `state`'s own
semantics — and no task above requires that.

**Tier Justification**: the covering check is the full suite set `suite_selection_select` returns
for this phase's touched paths — `test-slice-series.sh` (which covers every edited function,
including the static no-push/no-forge assertion this phase must keep passing) plus
`test-slice-greenness.sh`, `test-audit-task-proposals.sh`, `test-deploy-orphans.sh`,
`test-deploy-propagation.sh`, `test-handoff-dispatch-identity.sh`,
`test-runtime-file-tracking.sh` and `test-session-runtime-files.sh` (the runtime-file and deploy
suites the edited context standard selects) — run in full via the source-store
`run-all.sh --only`.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - the schema comment block, the usage
  text, the new defer command, the main dispatch case, and the status line's fields
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - the
  series-document row's subcommand list and written-fields description
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - defer, clear, status,
  state-unchanged and unknown-id cases plus the re-asserted static check

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-slice-series.sh,test-slice-greenness.sh,test-audit-task-proposals.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-handoff-dispatch-identity.sh,test-runtime-file-tracking.sh,test-session-runtime-files.sh`
  exits 0 with all 8 suites passing (all 8 green at the starting commit per the Plan-Time
  Baseline).
- The static no-push/no-checkout/no-switch/no-merge/no-rebase/no-replay/no-forge assertion reports
  pass (it is the suite's first case and prints its own pass line).
- A defer/clear round trip against a fixture leaves `state` byte-identical, asserted by the new
  case rather than by inspection.

---

### Phase 3: The combined open prompt — selection, body display, revise [COMPLETED]

**Goal**: One open prompt that selects a subset over the eligible built slices, displays each
selected slice's request body from the file that will be published, offers approve/revise/skip,
and defers the rest explicitly — with the no-model-on-the-body-path criterion asserted
mechanically.

**Tasks**:
- [x] Read `commands/slice.md` STEP 6 and STEP 7 in full, including Phase 1's STEP 1 edit, before
      editing. *(completed)*
- [x] Replace STEP 6's "A request to open" bullet with the selection surface: print the full
      eligible set first (every slice with `remote_matches_recorded=yes` and no `request_url`),
      each line naming id, title, derived base, head, and whether it carries `open_deferred` from a
      previous round ("deferred last round") or not ("not yet considered"); then ask with
      `multiSelect: true`, chunked to at most 4 options per question, until every eligible slice
      has been offered exactly once. *(completed)*
- [x] Specify the disposition of every eligible slice: selected -> proceed to the per-slice body
      gate; not selected -> run
      `bash .claude/scripts/slice-series.sh defer <document> <id>` so the deferral is durable, and
      print one line per deferred slice saying it stays built and held back. Selecting a
      previously-deferred slice runs `defer <document> <id> --clear` before proceeding. *(completed)*
- [x] For each selected slice, in order: `Read` the body file at
      `specs/.orchestration/slices/<series_id>/<id>.md`, print it in full, then ask approve /
      revise / skip. `approve` -> STEP 7's open action. `skip` -> `defer` as above. `revise` ->
      the two arms below. *(completed)*
- [x] Specify revise arm (a): print the body's own path and state that an edit made there survives
      every subsequent rebuild (the write-once guard), then stop for that slice without deferring
      or opening it, so a re-run picks it up as still eligible. *(completed)*
- [x] Specify revise arm (b): accept the operator's literal replacement text, transcribe it
      byte-for-byte to the body path with `Write`, re-`Read` the file from disk, print it in full,
      and ask approve-or-cancel a second time before any forge call. State explicitly, in the
      command body, that no paraphrasing, summarizing, re-wording, re-formatting, or
      model-authored filling-in of the operator's text is permitted, and that STEP 4's free-text
      `revise` mechanism is not reused here. *(completed)*
- [x] In STEP 7, add a mandatory re-read-and-display of the body file from disk immediately before
      the forge invocation, and leave both forge arms referencing the body path exactly as they do
      now (`--body-file <path>` for GitHub, `$(cat <path>)` for GitLab) — no inline body string on
      either arm. *(completed)*
- [x] Add a named extension point in STEP 6/7's prose marking where a future per-slice reviewer
      question is inserted (after body approval, before the forge call), phrased with durable
      anchors only — no task numbers, no record-versioning language. *(completed)*
- [x] Leave STEP 5, the `/please push` line, the approve gate, the per-slice greenness bullet, the
      merged-marking bullet, the rebuild-due bullet, the base-retarget bullet, the stale-target
      bullet, and the `allowed-tools` frontmatter line unchanged. In particular, add neither
      `Agent` nor `Skill` to `allowed-tools`. *(completed)*
- [x] Add a static assertion to `scripts/tests/test-slice-series.sh`, beside its existing static
      check, over `agent-system/extensions/core/commands/slice.md`: every forge invocation line
      references the body path via `--body-file` or `$(cat ...)`, and no line passes an inline
      `--body ` / `--description "` literal body. Assert also that the command's `allowed-tools`
      line contains neither `Agent` nor `Skill`. *(completed)*
- [x] Run the selector-returned suite set via the source-store `run-all.sh --only` (never the deployed mirror) and confirm clean. *(completed)*

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Scope Hypothesis**: STEP 7 is the only forge-calling site in the command, the script, or
anywhere in this record, and the command's `allowed-tools` currently grants
`Bash(git:*), Bash(gh:*), Bash(glab:*), Bash(.claude/scripts/slice-series.sh:*), AskUserQuestion,
Read, Write, Glob` — so the body display, the transcription, and the `defer` calls all need no new
grant. Confirm at implementation time by grepping the command for `gh pr`/`glab mr` occurrences
and re-reading the frontmatter; if a second forge site exists, the new static assertion must cover
it too. This hypothesis EXCLUDES adding any tool grant — and no task above requires one.

**Tier Justification**: the covering check is the full suite set `suite_selection_select` returns
for this phase's touched paths — `test-slice-series.sh`, which this phase extends with the new
static assertion over `commands/slice.md` and is therefore the covering check for the command-file
edits as well, plus `test-slice-greenness.sh` — run in full via the source-store
`run-all.sh --only`.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - STEP 6's open bullet becomes the selection
  surface and per-slice body gate; STEP 7 gains the pre-call re-read-and-display and the named
  reviewer-picker extension point
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - the new static assertion over
  the command's forge lines and `allowed-tools`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-slice-series.sh,test-slice-greenness.sh` exits 0 with both suites passing, including the new
  static assertion over `commands/slice.md` and the pre-existing no-push/no-forge assertion (both
  green at the starting commit per the Plan-Time Baseline).
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-milestone-maturity-lib.sh` exits 0 (Phase 1's work is not disturbed by this phase's edits to
  the same command file).
- `git diff` on `commands/slice.md` shows the `allowed-tools` frontmatter line unchanged, and
  STEP 5's build/push bullets unchanged.
- `grep -n 'gh pr create\|glab mr create' agent-system/extensions/core/commands/slice.md` shows
  both arms still referencing the body path and no inline body literal.

---

### Phase 4: Redeploy and verify [COMPLETED]

**Goal**: The source-store edits are deployed to the live `.claude/` mirror, the deploy reports a
clean verify, and the touched-path gate shows no new failure against the plan-time baseline.

**Tasks**:
- [x] Re-read `context/patterns/external-process-wait.md` Rule 1 before invoking the deploy. *(completed)*
- [x] Run the redeploy with the bounded-wait idiom: `timeout 540 bash
      .claude/scripts/deploy-headless.sh` with the Bash tool timeout set to 600000, and confirm it
      reports a clean verify. *(deviation: altered — the deploy itself landed (all three edited
      files verified byte-identical between the source store and the deployed mirror), but the
      run's own internal fast-gate verify reported RESULT=landed_verify_red: 2 of 41 checks
      (gate17 lint-scoped-commit-boundary.sh, gate24 lint-dead-command-recommendations.sh) were
      killed on their own timeout, both self-flagged [CONTENTION] under measured system load
      ~35 on a 24-core box, from concurrent sibling dispatches in this multi-task batch. Neither
      gate's input_corpus touches this task's edited paths. Not retried, per the dispatch's NO
      ADDITIONAL FULL SWEEP guidance; the scoped touched-path check below is this phase's actual
      verification criterion and ran clean. See the task's issue log for the full record.)*
- [x] Confirm the three edited source files are present in the regenerated mirror at their
      deployed paths (`.claude/commands/slice.md`, `.claude/scripts/slice-series.sh`,
      `.claude/scripts/lib/milestone-maturity-lib.sh`) with the new content. *(completed)*
- [x] Run the scoped touched-path check for this task's touched paths, now against the
      post-redeploy mirror, and compare per-check against the Plan-Time Baseline recorded above. *(completed)*
- [x] Defer the complete gate battery to the orchestration close (Move 4); do not invoke an
      independent full battery as this phase's own criterion. *(completed)*
- [x] Record any gate collision, deviation, or unusually smooth result in the task's issue log as
      it arises. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: `deploy-headless.sh` regenerates the entire deployed `.claude/` tree, so this
phase's blast radius is the whole mirror regardless of how few source files changed; and
`verify-touched.sh` resolves `run-all.sh` from the deployed mirror in preference to the source
store, which is why the redeploy precedes the gate run here and why Phases 1-3 ran their suites
directly against the source store instead. Confirm at implementation time from the deploy's own
reported file count and verify line.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree from the source
  store
- (no source-store file is edited in this phase)

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes within the bound and reports a
  clean verify.
- The scoped touched-path check over this task's touched paths shows **no NEW failure relative to
  the Plan-Time Baseline** recorded above (all 12 selector-returned suites green at `eae164ced`,
  `12 passed, 0 failed (0 expected, 0 NEW)`); any failure present at that baseline is reported as
  pre-existing, and any failure absent from it is new and blocking. Because that baseline is
  wholly green, any failure here is new by construction.
- The complete gate battery is explicitly deferred to the orchestration close, named in the
  handoff rather than claimed here.

---

## Testing & Validation

- [ ] An open prompt displays the request body it is about to publish, demonstrated against a real
      built slice (Phase 3).
- [ ] A selection over a multi-slice series submits exactly the chosen subset and leaves the rest
      built, with the next invocation distinguishing "deferred last round" from "not yet
      considered" (Phases 2 and 3).
- [ ] A revise at the prompt produces a changed published body, and the revised body survives a
      subsequent rebuild via the write-once guard (Phase 3).
- [ ] A refused maturity evaluation produces a per-member report plus a per-clause route onward
      rather than one line (Phase 1).
- [ ] The maturity predicate's own contract is demonstrably unchanged — same inputs, same
      verdicts, clauses, and messages — asserted by the Phase 1 regression case.
- [ ] `slice-series.sh`'s static no-push/no-checkout/no-switch/no-merge/no-rebase/no-replay/
      no-forge assertion still passes (Phases 2 and 3).
- [ ] `scripts/tests/test-slice-series.sh` clean (Phases 2 and 3).
- [ ] `scripts/tests/test-milestone-maturity-lib.sh` clean (Phases 1 and 3).
- [ ] `deploy-headless.sh` reports a clean verify (Phase 4).
- [ ] `commands/slice.md`'s `allowed-tools` gains neither `Agent` nor `Skill`, asserted
      mechanically (Phase 3).
- [ ] No file landing under `agent-system/**` contains a task-number reference or
      record-versioning language.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (new sibling report
  function)
- `agent-system/extensions/core/scripts/slice-series.sh` (new `defer` subcommand, two new schema
  fields, extended `status` line)
- `agent-system/extensions/core/commands/slice.md` (STEP 1 report and route; STEP 6 selection and
  body gate; STEP 7 pre-call display)
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` (updated
  series-document row)
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-slice-series.sh` (new cases and the new static
  assertion)
- A regenerated deployed `.claude/` tree

## Follow-Ups (not this record's work)

- The `AskUserQuestion` option-ceiling inconsistency between the documented 2-4 ceiling and the
  >20-candidate `multiSelect` "Select all" precedent elsewhere in the convention set. This plan
  honors the stated ceiling by chunking; a short standard reconciling the two patterns would keep
  the reviewer-offering surface from having to answer it independently.
- The reviewer-offering surface itself, which folds into the extension point Phase 3 names.

## Rollback/Contingency

Every edit in Phases 1-3 is confined to five source-store files under
`agent-system/extensions/core/`, each committed per green sub-step, so any phase can be reverted
by reverting its own commit without disturbing the others. Phase 2's additions are schema-additive
and backward compatible: a series document written before this change has neither new field, and
`status` reports them as absent rather than failing. Phase 4 writes no source-store file at all —
it only regenerates the disposable deployed `.claude/` mirror, which is recoverable at any time by
re-running `deploy-headless.sh` against whatever the source store then holds. If a phase must be
abandoned mid-way, take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 733 --no-revert` before any corrective action, and reserve
the default reverting invocation for a genuine rollback.
