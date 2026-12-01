# Implementation Plan: Task #399

- **Task**: 399 - Record three measured lean4 gotchas: IO-forced timing harnesses, docstring/set_option order, and shadowed decide
- **Status**: [IMPLEMENTING]
- **Effort**: 0.75 hours
- **Dependencies**: 398 (ordering constraint on `index-entries.json`; confirmed archived/complete)
- **Research Inputs**: specs/399_lean4_context_three_measured_gotchas/reports/01_three-measured-gotchas-status.md
- **Artifacts**: plans/01_profile-proof-pointer-index-sync.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: `0ef7433a3`

## Overview

Nearly everything this task was opened to do has already landed in the source store. The three
gotchas are recorded, correctly sited, and correctly indexed; the `index-entries.json`
reconciliation the dispatch's appended note flagged as outstanding was closed by an unrelated
housekeeping pass. What remains is the one item the dispatch left explicitly undecided: the
`mcp-tools-guide.md` staleness around `lean_profile_proof`. This plan discharges it in both
halves the research report recommends — a short, conservatively worded pointer added to
`patterns/measurement-harness-strictness.md`, and an explicit follow-up record for the broader
guide reconciliation, which stays out of scope. Phase 1 makes the edit and reconciles the derived
`line_count`; Phase 2 redeploys the tree, confirms consistency, and records the follow-up.

### Premise Re-Validation

The dispatch's `## Premise Re-Validation` section flagged two lines, and its Description carries
a "MEASURED" premise that its own 2026-10-13 addendum already contradicted. Every claim below was
re-derived against live state in this planning dispatch, not inherited from the dispatch prose or
from the research report:

| Claim re-checked | Verdict |
|---|---|
| "SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/lean/**`" | CONFIRMED. `.claude-extensions.json` is present at the project root, so `.claude/**` is a disposable deploy artifact; both files in this plan's scope live under `agent-system/extensions/lean/`. |
| "`load_when`'s allowed keys are only `agents`, `commands`, `task_types` and `always`" | CONFIRMED indirectly and not relied upon: `check-extension-docs.sh lean` passes clean, and this plan adds no `index-entries.json` entry and changes no `load_when` block, so the Rule T constraint is not exercised. |
| Description's "MEASURED" premise: no timing primitive anywhere in the lean extension; `lean4-syntax.md` contains no `set_option`/`maxHeartbeats`/`decide` | FALSE, as the dispatch's own addendum anticipated. `lean4-syntax.md` has 9 matches for `set_option`/`maxHeartbeats`; `tactic-patterns.md` carries the `_root_.decide` pitfall at lines 31-36; `measurement-harness-strictness.md` exists (50 lines) and uses `IO.monoMsNow`. All three gotchas are landed. |
| Addendum's "what remains genuinely undone": `index-entries.json` leg not updated, README `line_count` stale at 31 vs actual 32 | FALSE TODAY. Measured `wc -l` against recorded `line_count`: `lean4-syntax.md` 153/153, `tactic-patterns.md` 159/159, `measurement-harness-strictness.md` 50/50, `README.md` 33/33, `mcp-tools-guide.md` 207/207. Fully reconciled; no stale figure remains. |
| `lean_profile_proof` / `lean_run_code` absent from `mcp-tools-guide.md` | CONFIRMED STILL TRUE. `grep -c` returns 0 for both. This is the one live gap. |
| Gate baseline at starting commit `0ef7433a3` | `bash .claude/scripts/check-extension-docs.sh lean` -> `PASS: all extensions OK`. Green at the starting commit, so Phase 1's and Phase 2's criteria are phrased absolutely rather than baseline-relative. |

### Research Integration

The research report's recommendation is adopted in full: both halves of the `mcp-tools-guide.md`
disposition (pointer + follow-up), and no re-opening of the siting question or the
`index-entries.json` reconciliation, both of which it verified complete. Its risk about phrasing
the pointer conservatively is carried directly into Phase 1's task list as a wording constraint,
since `lean_profile_proof` was never invoked in either dispatch — only its presence in the live
tool roster was confirmed.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` was set; no roadmap
consultation performed.

## Goals & Non-Goals

**Goals**:
- Add a short, conservatively worded pointer to `patterns/measurement-harness-strictness.md`
  recommending the lean-lsp MCP server's `lean_profile_proof` for per-theorem tactic profiling
  in preference to a hand-rolled IO timing harness.
- Keep `index-entries.json` consistent with the file whose length that edit moves.
- Record the broader `mcp-tools-guide.md` reconciliation as an explicit, named follow-up rather
  than silently dropping it.
- Land the change in the deployed tree via the sanctioned regeneration path.

**Non-Goals**:
- Any reconciliation of `mcp-tools-guide.md` against the live 19-tool lean-lsp roster. Explicitly
  out of scope per the dispatch; carried as the follow-up this plan records.
- Re-writing, re-siting, or re-litigating any of the three gotchas. All three are landed and
  correctly indexed; the siting decision (option (c) for the measurement gotcha, option (a) for
  the two syntax/elaboration ones) is settled.
- Any `index-entries.json` change beyond the one `line_count` field this plan's own edit moves.
  In particular, widening `measurement-harness-strictness.md`'s `load_when.agents` (today
  `["lean-implementation-agent"]` only, with no `lean-research-agent`) or adding a
  `lean_profile_proof` keyword are both defensible micro-improvements that nothing in this task's
  owed list asks for; they stay out.
- No new scripts, hooks, or linters. This record adds context, not enforcement.
- No change to `long-builds.md`, to heartbeat/recursion-depth limits, or to any policy about
  when raising them is acceptable.

## Decisions

- **The rejected sitings are recorded here, in `specs/**`, not in the deployed context files.**
  The dispatch's owed list asks that rejected siting options be recorded. Writing a
  rejected-alternatives narrative into the lean extension's own context files would violate
  `rules/no-record-versioning-in-deliverables.md`, which forbids a deliverable narrating its own
  draft history or carrying a supersession table. The decision record therefore lives in the
  task's `specs/**` artifacts, which are that rule's primary exemption. For the record: option
  (b) (folding the measurement gotcha into `operations/long-builds.md`) was rejected because that
  file owns the external detach-and-guard contract for wall-clock build management, a different
  responsibility from in-Lean measurement harnesses, and merging them would blur a file with one
  clean responsibility. Option (d) (one combined gotchas file) was rejected for weak cohesion:
  two of the three gotchas are syntax/elaboration and already have natural homes whose index
  entries reach the agents that can trip them.
- **The follow-up is carried by the task's summary artifact, not by an orchestration sidecar.**
  The implementation summary's `## Follow-ups` section is the durable record; a dispatch-created
  sidecar is not. Phase 2 names the summary explicitly as the carrier.
- **Both halves of the `mcp-tools-guide.md` disposition, not either/or.** The dispatch permits
  "either a one-line pointer or a follow-up"; the report recommends both, and both are cheap. The
  pointer serves `measurement-harness-strictness.md`'s own stated purpose directly; the follow-up
  covers the remaining roughly-half-undocumented roster that this task must not absorb.
- **The pointer does not mention the guide's staleness.** Naming "`lean_profile_proof` is not yet
  documented in `mcp-tools-guide.md`" inside the deliverable would be a cross-reference that goes
  stale the moment the follow-up lands, and reads as phrasing-relative-to-an-unstated-past. The
  staleness belongs in the follow-up record, not in the context file.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 2's whole-tree redeploy regenerates the deployed tree while sibling task 545 has in-flight edits under `agent-system/extensions/core/scripts/` | M | M | Phase 2 declares `` `__WHOLE_TREE__` `` so the admission dimension can serialize it. Before the deploy, re-read git state; treat any failure in a path outside this plan's `Files to modify` as possibly a sibling's in-flight edit, and STOP and report a foreign commit or foreign uncommitted modification rather than dismissing or "fixing" it. |
| The pointer asserts specifics about `lean_profile_proof`'s output shape that neither dispatch verified | M | M | Phase 1 constrains the wording to the dispatch's own conservative formulation ("prefer `lean_profile_proof` for per-theorem tactic profiling"); no claim about output format, flags, or measurement units. |
| An implementer re-derives the "three gotchas are missing" premise from the Description's pre-addendum text and rewrites content that already exists correctly | H | L | The Premise Re-Validation table above states the live, re-measured state; Non-Goals forbids re-writing or re-siting any gotcha. Phase 1 touches exactly one existing file by appending one section. |
| `line_count` is written from this plan's estimate rather than from the post-edit measurement | L | M | Phase 1's Scope Hypothesis requires the number be taken from `wc -l` after the edit; the plan deliberately states no exact target value. |
| The deployed tree is already stale for the `core` extension, so a redeploy pulls in unrelated drift | L | H (already true) | Expected and desirable — redeploy is the documented remedy for that staleness. Phase 2's verification is scoped to the lean extension's own consistency, not to asserting the whole tree was previously clean. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Add the `lean_profile_proof` pointer and reconcile the derived line count [COMPLETED]

**Goal**: `patterns/measurement-harness-strictness.md` carries a short pointer steering a future
agent toward `lean_profile_proof` for proof-cost questions instead of a hand-rolled IO timing
harness, and `index-entries.json`'s recorded `line_count` for that file matches its new length.

**Tasks**:
- [x] Re-read `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md`
      immediately before editing (sibling-concurrency rule 1), and confirm its current length is
      still the measured 50 lines. *(completed: confirmed 50 lines before editing)*
- [x] Append a short closing section (a `## See Also` heading, 2-4 lines of prose) stating: for
      per-theorem tactic profiling or proof-cost questions, prefer the lean-lsp MCP server's
      `lean_profile_proof` over a hand-rolled IO timing harness, which sidesteps this file's
      pitfall entirely. Wording constraints: no claim about the tool's output shape, flags, or
      units; no mention of `mcp-tools-guide.md`'s staleness; no task-number reference of any kind
      (`rules/no-task-references-in-deliverables.md` — this file lands under `agent-system/**`);
      no record-versioning or draft-history phrasing
      (`rules/no-record-versioning-in-deliverables.md`). *(completed)*
- [x] Measure the file's new length with `wc -l` and read that number off the output. *(completed: 57 lines)*
- [x] Re-read `agent-system/extensions/lean/index-entries.json` immediately before editing, then
      set the `line_count` field of the `project/lean4/patterns/measurement-harness-strictness.md`
      entry to exactly that measured number. Change no other field and no other entry.
      *(completed: 50 -> 57)*
- [x] Verify the JSON still parses (`python3 -I -c "import json;json.load(open(...))"` or
      equivalent) and that its formatting was not reflowed beyond the one edited field.
      *(completed: parses clean, diff shows single-line change)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md agent-system/extensions/lean/index-entries.json` covers this phase's whole touched set — run once over both paths, the selector returns `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh`, which are the suites that actually read `index-entries.json`.

**Scope Hypothesis**: the edit touches exactly two files and raises
`measurement-harness-strictness.md` from its measured 50 lines by roughly half a dozen. This plan
deliberately asserts no exact target `line_count`; the implementer confirms it with `wc -l` after
the edit and writes that measured number, never an estimate carried from this plan.

**Files to modify**:
- `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md` - append a short `## See Also` section with the `lean_profile_proof` pointer
- `agent-system/extensions/lean/index-entries.json` - update only the `line_count` of this file's own entry (the coupled generated surface this edit moves)

**Verification**:
- `wc -l` on the edited markdown file equals the `line_count` recorded in `index-entries.json`
  for its entry.
- `bash .claude/scripts/check-extension-docs.sh lean` reports `lean PASS` (measured green at the
  starting commit `0ef7433a3`, so this is an absolute criterion, not a baseline-relative one).
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` is green.
- Diff read-through confirms the markdown change is confined to the appended section, and the JSON
  change to the single `line_count` field.

---

### Phase 2: Redeploy, confirm consistency, and record the follow-up [COMPLETED]

**Goal**: the pointer is present in the deployed tree via the sanctioned regeneration path, the
lean extension's consistency checks are green afterwards, and the `mcp-tools-guide.md`
reconciliation is recorded as a named follow-up rather than dropped.

**Tasks**:
- [x] Before deploying, check `git status --short` and `git log --oneline -3`. If a foreign commit
      or a foreign uncommitted modification is present (anything outside this plan's `Files to
      modify`, after confirming via `git log` that it is not this task's own work), STOP and
      report it rather than proceeding — sibling task 545 is scheduled on this same tree this
      cycle, in `agent-system/extensions/core/scripts/`. *(completed: no foreign commits; only
      pre-existing, pre-dispatch uncommitted state and this task's own plan-marker edit)*
- [x] Redeploy with a bounded wait: `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked
      with the Bash tool's `timeout` parameter raised to 600000 (not its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1. *(completed: RESULT=landed_verify_clean)*
- [x] Confirm the deployed copy at
      `.claude/context/project/lean4/patterns/measurement-harness-strictness.md` carries the new
      `## See Also` section, and that its length matches the source-store file. Do NOT hand-patch
      anything under `.claude/**` if it does not — re-run the deploy and report the discrepancy.
      *(completed: diff identical, both 57 lines)*
- [x] Record the follow-up explicitly in the implementation summary's `## Follow-ups` section (the
      durable carrier; not an orchestration sidecar): reconcile
      `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md` against the
      live lean-lsp MCP tool roster declared in the extension's `settings-fragment.json`. Name the
      concrete findings already in hand: roughly half the live roster has no documented entry,
      `lean_profile_proof` and `lean_run_code` among them; two of the undocumented names are
      separately listed as blocked in `blocked-mcp-tools.md`, so the undocumented-and-usable count
      is smaller than the raw list; and `lean_minimal_hypotheses` is documented today but absent
      from the live roster, a discrepancy whoever takes the follow-up should resolve rather than
      leave unmentioned. Suggested shape: `task_type: meta`, edit target
      `.../tools/mcp-tools-guide.md`. *(completed: recorded in the implementation summary)*
- [x] Record at least one issue-log entry for this dispatch's own notable finding (that the task's
      stated remaining work was already closed by an unrelated commit before this dispatch ran),
      or attest explicitly in the handoff summary that nothing else arose. *(completed: a `win`
      issue-log entry recorded the already-closed-work finding; two additional `issue` entries
      recorded unrelated, load-induced test flakiness observed during verification)*

**Timing**: 0.25 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: this phase is expected to make no source-store content edit of its own —
`index-entries.json` is declared only because `deploy-headless.sh` auto-repairs `line_count` as a
side effect of regeneration, and Phase 1 should already have left it correct. The implementer
confirms by checking `git status --short` after the deploy: if `index-entries.json` shows a
modification, Phase 1's `line_count` was wrong and the repaired value is the correct one to keep.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the reserved sentinel declares that implicit claim over the entire deployed tree
- `agent-system/extensions/lean/index-entries.json` - no further edit expected; declared because `deploy-headless.sh` auto-repairs `line_count` as a side effect of regeneration and may touch this file

**Verification**:
- `bash .claude/scripts/check-extension-docs.sh lean` reports `lean PASS` after the deploy
  (absolute criterion; measured green at starting commit `0ef7433a3`).
- The deployed file at `.claude/context/project/lean4/patterns/measurement-harness-strictness.md`
  and its source-store counterpart agree in content and length.
- Scoped touched-path check as this phase's own in-dispatch obligation:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/lean/index-entries.json agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md`.
  The complete gate set is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently here and not forgiven. `` `__WHOLE_TREE__` `` is a declaration sentinel, not a
  real path, and no narrowing form reaches it — that is stated here explicitly and likewise
  deferred to that same close.
- The summary's `## Follow-ups` section names the `mcp-tools-guide.md` reconciliation.

## Testing & Validation

- [ ] `bash .claude/scripts/check-extension-docs.sh lean` -> `lean PASS` (baseline at `0ef7433a3`: `PASS: all extensions OK`).
- [ ] `index-entries.json` parses as JSON and its `line_count` for the edited file equals `wc -l`.
- [ ] `bash .claude/scripts/validate-artifact.sh specs/399_lean4_context_three_measured_gotchas/plans/01_profile-proof-pointer-index-sync.md plan` is clean.
- [ ] No task-number reference appears in either file under `agent-system/**` (gate 4 / `check-task-references.sh`).
- [ ] Deployed and source-store copies of the edited markdown file agree.

## Artifacts & Outputs

- Edited: `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md`
- Edited: `agent-system/extensions/lean/index-entries.json` (one `line_count` field)
- Regenerated: the deployed `.claude/**` tree (gitignored deploy artifact; not committed)
- Written: `specs/399_lean4_context_three_measured_gotchas/summaries/01_*-summary.md`, carrying the
  `mcp-tools-guide.md` follow-up record

## Rollback/Contingency

Both edits are small and additive. If Phase 1's edit proves wrong, revert the two files to their
state at `0ef7433a3` (`git checkout 0ef7433a3 -- <the two paths>`; note the tree may be dirty with
a sibling's work, so name the two paths explicitly and never a directory or glob) and re-run
`deploy-headless.sh`. If the deploy in Phase 2 fails, do not hand-patch `.claude/**`: report the
failure and leave the source store as the single truth, since `.claude/**` is a disposable deploy
artifact that the next successful regeneration rebuilds in full. Nothing in this plan changes
behavior, so there is no runtime state to unwind.
