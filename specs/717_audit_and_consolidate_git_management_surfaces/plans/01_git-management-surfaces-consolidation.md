# Implementation Plan: Task #717

- **Task**: 717 - Audit and consolidate the agent system's git-management surfaces
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: 501 (partial, serialization only), 704 (completed), 716 (completed)
- **Research Inputs**: specs/717_audit_and_consolidate_git_management_surfaces/reports/01_git-management-surfaces-audit.md
- **Artifacts**: plans/01_git-management-surfaces-consolidation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: bc9a68d3 ("orchestrate conclusion: channel (c) proposals recorded")

## Overview

The audit phase reached a negative verdict on the question it was asked (no script collapses, no
missing dependency edge) and a positive verdict on two narrow documentation defects. This plan
executes only those documentation fixes, inside the three source-store surfaces this record
declares and nothing else: it normalizes the mixed `.claude/`-prefixed vs. bare prose
cross-reference form, and it closes the one genuine gap where the consent-gated push wrapper's
fail-closed posture is documented nowhere in the eager rule file or its narrative companion.
It then redeploys so the deployed `.claude/` tree carries the edits. No script is touched, no
script change is proposed as warranted, and the landing-verification chain and phase-commit
boundary detector are not in this plan's edit set at all.

### Research Integration

The research report supplies all four of the task's requested deliverables, and this plan carries
them forward as follows:

- **Per-script verdict (deliverable 1)**: all seven stay separate. This plan does not merge, move,
  or edit any of them. It does make that conclusion durable where a future reader will find it, by
  recording the script-boundary map in the narrative companion (Phase 2) — otherwise the audit's
  main finding would live only in this task's own report and the next reader would re-run the
  audit.
- **Backlog reconciliation (deliverable 2)**: carried as-is; no action falls out of it. Four of the
  ten records are closed, one is open but unrelated, and the five that overlap this task's surfaces
  are already ordered after it, directly or transitively.
- **Dependency edges (deliverable 3)**: none strictly missing. The one optional legibility edge is
  a reasoned exclusion below, not a phase.
- **Doc consolidation (deliverable 4)**: Findings A and B become Phases 1 and 2.

**One research figure was re-derived at plan time and corrected.** Finding A's occurrence set was
measured again against the starting commit and is both larger and differently scoped than the
report states: the prefixed-vs-bare drift is not confined to `git-staging-scope.md` as a reference
*target*. Measured counts of prefixed prose doc cross-references, against bare ones, in the three
in-scope files: `rules/git-workflow.md` 4 prefixed / 12 bare; `context/standards/git-workflow-narrative.md`
3 / 7; `context/standards/git-staging-scope.md` 10 / 19. The bare form is the majority in every one
of the three, which settles which form is the drift. Phase 1 normalizes the 9 genuinely-drifted
prose occurrences and deliberately leaves the 8 inside `git-staging-scope.md`'s own
`## Related Documentation` list, which is internally consistent and mixes document and script
entries under one prefixed convention — see Reasoned Exclusions.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied to this dispatch (no `roadmap_path` in the delegation context), so
no roadmap item is claimed or advanced by name here.

## Goals & Non-Goals

**Goals**:
- Make the prose doc cross-reference form internally consistent within each of the three in-scope
  files, without changing a single reference's meaning or target.
- Give the consent-gated push wrapper positive documentation in the eager rule file and its
  narrative companion, specifically its fail-closed verification posture, which an agent reading
  only those two files would currently have no reason to expect.
- Record the seven-surface boundary map so the "why are there this many git scripts" question has a
  durable answer in the narrative layer rather than only in this task's report.
- Leave the deployed `.claude/` tree carrying the edits, with the coupled line-count index
  reconciled.

**Non-Goals**:
- Any edit to the seven audited scripts, to `skills/skill-git-workflow`, to `commands/please.md`,
  or to `commands/slice.md`. These are read-only subject matter.
- Any script change proposed as a successor record. The audit concluded none is warranted, so none
  is proposed; this is a finding, not an omission.
- Any restructuring of the three-file layered design (eager rule core / lazily-loaded narrative /
  deep staging-scope contract). The audit found that design sound.
- Any edit to `context/standards/git-staging-scope.md` beyond the two drifted prose occurrences in
  its `modified_files` paragraph. In particular its mirrored exit-code table stays as it is: that
  duplication is declared and deliberate.
- Any mutation of another record's `dependencies` array, or of `specs/state.json` generally.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A path-prefix normalization catches a `.claude/scripts/...` runtime invocation path, breaking a copy-pasteable command | H | L | Phase 1's task list restricts the edit to prose references naming a *document* (`context/`, `rules/`, `docs/`, `skills/`, `commands/`), and names the invocation-path exclusion explicitly. Verification greps for surviving `` `.claude/scripts/ `` occurrences and asserts the count is unchanged. |
| Scope creep into one of the seven scripts | M | L | The seven are absent from every phase's `Files to modify`. Phase 3's verification asserts `git status --short` shows no modification under `agent-system/extensions/*/scripts/`. |
| Phase 2's added prose lands task-number or record-versioning language under `agent-system/**` | M | M | Both are forbidden there. Phase 2's task list names the prohibition, and the task-reference lint (gate 4) plus doc-lint (gate 3) run in that phase's own verification; both are green at the starting commit, so any finding is new. |
| Phase 2 moves `git-workflow-narrative.md`'s line count, drifting its `index-entries.json` entry | L | H | `index-entries.json` is declared in Phase 2's own `Files to modify` as the coupled generated surface, and Phase 2 reconciles it itself with the narrowed `generate-context-line-counts.sh --write --only` run, which writes to the source store and needs no redeploy. Deferring this particular fix would be wrong even though the detecting check is not commit-blocking here. |
| A concurrent sibling dispatch edits a shared file or lands a foreign commit | M | M | One sibling (plan phase, three script paths under `agent-system/extensions/core/scripts/`) is scheduled this cycle with scope disjoint from all three of this plan's files. Every phase re-reads each file immediately before editing, stages explicit file lists only, and never runs the reverting snapshot form. A foreign commit or modification is reported, not absorbed. |
| Verification asserts something about the deployed copy of an edited doc before the redeploy runs | M | L | Phases 1 and 2 phrase every criterion over source-store paths only. The one post-redeploy assertion about deployed content is Phase 3's, which runs after the regeneration. |

## Decisions

- **The bare form is the target, not the prefixed form.** It is the majority in all three files
  (38 bare against 17 prefixed, measured at the starting commit) and matches the repository's own
  stated lazy-reference convention. No file is normalized toward the prefixed form.
- **Document references are normalized; invocation paths are not.** `.claude/scripts/foo.sh` inside
  a runnable command is the correct runtime path and stays. Only a prose reference whose target is
  a document is in scope.
- **The audit's stay-separate verdict is recorded in the narrative, not only in the report.** The
  narrative companion is the documented home for mechanism and rationale, and this is the one place
  where a future reader asking the audit's own question would look first.
- **The push wrapper's documentation gap is closed in both layers, not one.** The eager rule file
  gets a one-sentence named pointer because that is where an agent reads before acting; the
  narrative gets the mechanism paragraph because that is where mechanism belongs. Neither restates
  the `/please` usage documentation, which stays the command file's own.
- **No successor record is proposed.** The audit found no script change warranted, so proposing one
  for form's sake would misreport the finding.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Normalize Drifted Prose Cross-Reference Forms [COMPLETED]

**Goal**: Each of the three in-scope files refers to a document by one consistent form — the bare,
lazily-resolved path — with no reference's target changed and no runnable command touched.

**Tasks**:
- [x] Re-read all three files immediately before editing (a sibling dispatch is live this cycle on
      this shared tree). *(completed)*
- [x] Locate the occurrence set mechanically rather than by the line numbers quoted below:
      `grep -n '`\.claude/\(context\|rules\|agents\|docs\|skills\|commands\)/' agent-system/extensions/core/rules/git-workflow.md agent-system/extensions/core/context/standards/git-workflow-narrative.md agent-system/extensions/core/context/standards/git-staging-scope.md` *(completed: confirmed 4/3/10 split, matching the plan's stated scope hypothesis)*
- [x] In `rules/git-workflow.md`, strip the leading `.claude/` from all 4 prose document
      references (the three naming `context/standards/git-staging-scope.md` and the one naming
      `context/standards/git-safety.md`). *(completed)*
- [x] In `context/standards/git-workflow-narrative.md`, strip it from all 3 (two naming
      `context/standards/git-staging-scope.md`, one naming `context/formats/progress-file.md`). *(completed)*
- [x] In `context/standards/git-staging-scope.md`, strip it from exactly the 2 occurrences in the
      `modified_files` prose paragraph (`context/formats/return-metadata-file.md` and
      `context/formats/progress-file.md`). Leave every occurrence inside that file's
      `## Related Documentation` list untouched — see Reasoned Exclusions. *(completed)*
- [x] Do NOT touch any `` `.claude/scripts/...` `` path, any `.claude/settings.json` mention, or any
      sentence discussing the `.claude/` tree itself as an object rather than naming a document
      inside it. *(completed: invocation-path counts confirmed unchanged per-file)*
- [x] Do NOT re-wrap any edited line. The prefix removal shortens lines; leaving the wrap alone
      keeps each file's line count stable and keeps the diff reviewable. *(completed: line counts confirmed unchanged at 219/325/1361)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 9 prose occurrences are in scope (4 + 3 + 2 by file), out of 17 prefixed
occurrences total in these three files, measured at the starting commit bc9a68d3 by the grep above.
Confirm at implementation time by re-running that grep before editing and again afterwards: the
post-edit count must be exactly 8, all inside `git-staging-scope.md`'s `## Related Documentation`
list. A different pre-edit count means a sibling or an intervening commit moved the set — re-derive
rather than editing to the number quoted here.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/rules/git-workflow.md agent-system/extensions/core/context/standards/git-workflow-narrative.md agent-system/extensions/core/context/standards/git-staging-scope.md`
covers this phase's whole declared path set, selecting 7 suites (test-corroborate-phase-counts.sh,
test-git-commit-phase.sh, test-guard-destructive-git.sh, test-plan-file-scope-harvest.sh,
test-todo-move-pair-staging.sh, test-validate-no-task-references.sh, test-validate-wiring.sh), run
once over the whole set at plan time and observed green.

**Files to modify**:
- `agent-system/extensions/core/rules/git-workflow.md` - strip `.claude/` from 4 prose document references
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - strip it from 3
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - strip it from the 2 prose occurrences only

**Verification**:
- The locator grep returns exactly 8 remaining occurrences, all inside
  `git-staging-scope.md`'s `## Related Documentation` list.
- `grep -c '`\.claude/scripts/' ` over each of the three files returns the same count as before the
  edit (no runtime invocation path was caught).
- `wc -l` on each of the three files is unchanged from the starting commit (219 / 325 / 1361),
  confirming no re-wrap and therefore no movement of the line count
  `index-entries.json` derives. Should a count have moved anyway, Phase 2 declares
  `index-entries.json` and reconciles it with the narrowed line-count write, so the derived surface
  is reconciled either way.
- `git diff` read-through confirms every changed hunk is a prose reference, not a command.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the three declared paths: all
  7 selected suites pass (green at the starting commit, so any failure is new).

---

### Phase 2: Document the Push Wrapper and the Surface Boundary Map [COMPLETED]

**Goal**: An agent reading only the eager rule file knows the consent-gated push wrapper exists and
verifies more strictly than the commit path; a reader of the narrative companion can see why each
git surface is separate without re-deriving it from the scripts.

**Tasks**:
- [x] Re-read both target files immediately before editing. *(completed)*
- [x] In `rules/git-workflow.md`'s `### Never Run` section, extend the push bullet with one short
      sentence naming `git-push-granted.sh` as the wrapper the grant is consumed through, stating
      that it fails CLOSED on every verification step, and pointing at
      `context/standards/git-workflow-narrative.md` for the mechanism. Mirror the pointer shape the
      `git-snapshot.sh` bullet below it already uses. Do not restate `/please`'s usage. *(completed)*
- [x] In `context/standards/git-workflow-narrative.md`, add one section recording the surface
      boundary map: one short entry per git surface (the base scoped-commit primitive, the phase
      commit layered above it, the second-repository single-path commit with its fail-open-
      unconditionally contract, the consent-gated push wrapper, the pre-destructive snapshot and
      recovery mechanism, the after-the-fact landing verifier, and the slice-series ref builder in
      the git extension), each naming its trigger, its caller, and its failure posture — the three
      facts that make the separation legible. *(completed: "## Git Surface Boundary Map" section)*
- [x] Give the push wrapper its own paragraph in that section covering grant consumption, the
      fail-closed divergence from the scoped-commit path's fail-open mutex posture, revocation, and
      upstream-tracking repoint-and-report. Say explicitly why the divergence exists: an
      unauthorized push has no safe residual the way a commit race does. *(completed)*
- [x] State in that section that the separation is a design conclusion, not an accident, so a future
      reader does not re-open the question. *(completed)*
- [x] Use no task-number reference and no record-versioning language anywhere in the added prose
      (both are forbidden under `agent-system/**`). Cite durable anchors — a filename, a section
      heading — never a record number, and describe the current design without narrating any
      earlier draft of it. *(completed: confirmed by grep over the diff)*
- [x] Add nothing that duplicates `commands/please.md`'s usage documentation or
      `git-staging-scope.md`'s exit-code table. *(completed)*
- [x] Reconcile the source-store line count this phase's prose moves, in this phase, with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/standards/git-workflow-narrative.md`.
      The narrowed `--only` form is required: a bare `--write` would sweep a concurrent sibling's
      unrelated drift into this task's commit. This fix writes to the source store and needs only
      the already-deployed `scripts/` tree, so it does not wait for the redeploy. *(completed: exactly one entry changed, 325 -> 394)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds prose to two files and edits a third only through the
line-count generator; the only derived quantity it moves is `git-workflow-narrative.md`'s own
`line_count` entry in `index-entries.json` (325 at the starting commit, measured there directly).
Confirm at implementation time by diffing `git-workflow-narrative.md`'s `wc -l` against that
entry's value after the edit, expecting exactly one drifted entry, and confirming the narrowed
`--write --only` run rewrote that one entry and no other.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/rules/git-workflow.md agent-system/extensions/core/context/standards/git-workflow-narrative.md agent-system/extensions/core/index-entries.json`
covers this phase's whole declared path set, selecting 13 suites (test-context-reachability.sh,
test-corroborate-phase-counts.sh, test-deploy-orphans.sh, test-engine-written-state-paths-lib.sh,
test-generate-context-line-counts.sh, test-guard-destructive-git.sh, test-index-entries-schema.sh,
test-install-uninstall-extension.sh, test-manifest-scripts-sync.sh, test-plan-file-scope-harvest.sh,
test-roadmap-command-registration.sh, test-validate-no-task-references.sh, test-validate-wiring.sh),
run once over the whole set at plan time and observed green.

**Files to modify**:
- `agent-system/extensions/core/rules/git-workflow.md` - one sentence added to the push bullet in `### Never Run`
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - one new surface-boundary-map section, including the push wrapper's mechanism paragraph
- `agent-system/extensions/core/index-entries.json` - the coupled generated surface whose `line_count` entry for the narrative file this phase moves; reconciled in this same phase by the narrowed `generate-context-line-counts.sh --write --only` run

**Verification**:
- `grep -n 'git-push-granted.sh' agent-system/extensions/core/rules/git-workflow.md` returns at
  least one hit in the `### Never Run` push bullet, and the same grep over
  `git-workflow-narrative.md` returns the new positive treatment alongside the existing negative
  mention.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  passes. Gate 4's corpus is `@repo,!specs/**` — it compares nothing against the deployed tree, so
  an absolute verdict is legitimate here, and it was green at the starting commit.
- Gate 3 (doc-lint) is **deferred by name to Phase 3**, not asserted here. Its corpus names both
  `@extensions` and `.claude`, so it structurally compares source store against deployed tree, and
  this phase's own correct-but-undeployed edits are expected to turn it red until Phase 3's
  redeploy lands them. The one part of that drift this phase CAN fix — the source-store
  `line_count` staleness — it fixes itself via the generator run above rather than deferring.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no problem for
  `standards/git-workflow-narrative.md` (it reports the whole corpus by design, so an unrelated
  entry's drift belongs to another task and is reported, not fixed here).
- `git diff` read-through confirms no added sentence names a task number, narrates a draft history,
  or restates `/please`'s usage.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the three declared paths: all
  13 selected suites pass (green at the starting commit, so any failure is new).
- Every criterion above is asserted over source-store paths, not the deployed tree, which still
  carries the pre-edit content until Phase 3 runs.

---

### Phase 3: Redeploy and Verify [COMPLETED]

**Goal**: The deployed `.claude/` tree carries both phases' edits, the coupled line-count index is
reconciled, and nothing outside this plan's declared surfaces moved.

**Tasks**:
- [x] Confirm Phases 1 and 2 are committed and the working tree holds no uncommitted edit of this
      task's own under `agent-system/extensions/core/`. *(completed)*
- [x] Run the deploy under the bounded-wait idiom:
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` with the Bash tool
      timeout set to 600000. Default no-flag resync; never `--wipe`. *(completed: landed, RESULT=landed_verify_red -- see deviation note)*
- [x] Discharge the gate 3 doc-lint verdict Phase 2 deferred here:
      `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3 /home/benjamin/.config/nvim`.
      It is legitimately absolute at this point, because the redeploy has landed the source-store
      edits that made it red. *(completed: PASS -- 2 check(s), 0 failure(s))*
- [x] Confirm `index-entries.json`'s `line_count` entry for
      `standards/git-workflow-narrative.md` still matches that file's actual length after the
      deploy (Phase 2 already wrote it; the deploy's own repair should be a no-op here). *(completed: confirmed 394, no-op as expected)*
- [x] If the deploy regenerated `.claude-extensions.json` with an extension loadout this task never
      touched, treat it as a concurrent sibling's load state landing mid-run, report it, and do not
      stage it with this task's hunks. *(completed: regenerated with an identical extension set, formatting/ordering noise only; reported via issue-record.sh, not staged)*
- [x] Confirm the deployed `.claude/rules/git-workflow.md` and
      `.claude/context/standards/git-workflow-narrative.md` now carry both phases' content. This is
      the plan's one assertion about deployed-tree content, and it is made only here, after the
      regeneration. *(completed: both confirmed present in the deployed tree)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase is expected to change no tracked file at all — the deploy's output
is the gitignored `.claude/` tree, and `index-entries.json` was already reconciled in Phase 2, so
the deploy's own repair of it should be a no-op. Confirm at implementation time with
`git status --short -- agent-system/` after the deploy: a modification under
`agent-system/extensions/*/scripts/` belongs to a sibling or is a regression, and is reported
rather than staged. A moved `index-entries.json` here means Phase 2's narrowed write missed an
entry — correct it rather than assuming the deploy was wrong.

**Files to modify**:
- `__WHOLE_TREE__`
- `agent-system/extensions/core/index-entries.json` - re-declared because the deploy regenerates it as a side effect; expected to be a no-op given Phase 2's own reconciliation

**Verification**:
- `deploy-headless.sh` exits 0 within the bounded wait, and its own inline verification reports no
  failure.
- Gate 3 (doc-lint), deferred here by Phase 2, passes:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3 /home/benjamin/.config/nvim`.
- `git status --short -- agent-system/` shows no modification under
  `agent-system/extensions/*/scripts/` attributable to this task.
- The locator grep from Phase 1 returns 8 remaining occurrences in the source store and the same
  count in the deployed tree, confirming the deploy propagated Phase 1's normalization.
- `grep -n 'git-push-granted.sh' .claude/rules/git-workflow.md` returns the new pointer, confirming
  the deploy propagated Phase 2's addition.
- In-dispatch obligation under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/rules/git-workflow.md agent-system/extensions/core/context/standards/git-workflow-narrative.md agent-system/extensions/core/context/standards/git-staging-scope.md agent-system/extensions/core/index-entries.json`
  passes over this task's own touched paths. The complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) is deferred by name to the once-per-invocation
  orchestration close, not independently run here and not forgiven.

---

## Reasoned Exclusions

- **`git-staging-scope.md`'s `## Related Documentation` list (8 prefixed occurrences).** That block
  is internally consistent: every entry carries the prefix, and the block deliberately mixes
  document and script targets under one convention, so normalizing only its document entries would
  leave it mixed — worse than leaving it alone. Changing the whole block's convention is a
  convention decision about how a deployed-path reference list is written, not the drift fix this
  record is scoped to.
- **The optional direct dependency edge from the held two-root contract record to this task.** It
  changes no admission outcome: that record is already ordered after this task through every
  resolvable path in its existing edges, and it is on hold regardless. Adding it would also mean
  mutating another record's `dependencies` array in `specs/state.json`, outside this record's
  declared surfaces. It belongs to whichever operator action next lifts or touches that hold.
- **A successor record for a script change.** The audit concluded no script change is warranted.
  Filing one anyway would misreport the finding.
- **The mirrored exit-code table in `git-staging-scope.md`.** A declared, deliberate
  duplication-for-reader-convenience with its own stated rationale; a real two-copy maintenance
  point, but an accepted design choice rather than drift this plan should close.

## Testing & Validation

- [ ] The cross-reference locator grep returns 8 occurrences in all three source-store files
      combined, all inside the one excluded list block.
- [ ] Per-file `grep -c '`\.claude/scripts/'` counts are unchanged from the starting commit.
- [ ] Task-reference lint passes from Phase 2 onward, and doc-lint passes once the redeploy has
      landed (`verify-deploy.sh --skip-slow --only-gate 4` then `--only-gate 3`, at the repository
      root, which is simultaneously the deploy consumer and the source store).
- [ ] `verify-touched.sh` passes over each phase's own declared path set.
- [ ] `index-entries.json`'s `line_count` for `standards/git-workflow-narrative.md` matches that
      file's actual length after the deploy.
- [ ] Neither `task-landing-verify.sh` nor `git-commit-phase.sh` appears in any diff this task
      produces.
- [ ] The complete gate set runs once at the orchestration close, per the batch gate stage.

## Artifacts & Outputs

- `agent-system/extensions/core/rules/git-workflow.md` — normalized references, plus the push
  wrapper pointer in `### Never Run`.
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` — normalized
  references, plus the surface boundary map section including the push wrapper's mechanism.
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — two normalized prose
  references.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` entry.
- The regenerated `.claude/` deploy tree (gitignored; not a committed artifact).
- `specs/717_audit_and_consolidate_git_management_surfaces/summaries/01_*-summary.md` at completion.

## Rollback/Contingency

Every phase is a documentation edit committed on its own, so the cheapest contingency is a forward
fix on the single file involved. If a whole-phase revert is genuinely needed and uncommitted work
would be discarded by it, take the backup first per `context/contracts/recovery.md`'s rollback rung,
using the invocation shape named there (including its out-of-scope override flag where the revert
must reach beyond this task's declared scope) — never a bare precautionary snapshot in the reverting
default mode, which this plan's phases do not call for at any point.

If the redeploy in Phase 3 fails or leaves the deployed tree inconsistent, the source store is the
truth and nothing is lost: re-run the default resync. Do not reach for the destructive `--wipe`
sequence to recover from a resync failure; report the failure instead, since a wipe's blast radius
far exceeds this plan's three-file edit.
