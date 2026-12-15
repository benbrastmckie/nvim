# Implementation Plan: Task #764

- **Task**: 764 - Carve out the two unprovable-landing cases in task-landing-verify.sh's V2 attribution and V4 blob-equality predicates
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None (803 is landed; its ruling scopes this plan, it does not block it)
- **Research Inputs**: specs/764_landing_verify_gitignored_specs_exemption/reports/02_v4-blob-equality-exemption-and-v2-scope-conflict.md
- **Artifacts**: plans/02_v4-blob-equality-exemption.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Teach V4 to distinguish *satisfied by blob equality* from *satisfied by exemption*, granting the
exemption only when every one of the task's own net-added lines is present verbatim at the branch
tip for every mismatched path — so the divergence is attributable entirely to other tasks'
non-conflicting edits. The disposition is recorded on the landing proof and in a distinctly-worded
pass line; a genuinely clobbered path still refuses with exit 12, unchanged. Done when the
predicate carries the carve-out, its negative control is observed to bite, the change is
redeployed, and the suite-and-gate wall-clock cost task reaches completed through an ordinary
postflight run.

### Research Integration

Report 02 reproduced the defect live (`--check` on task 586 -> exit 12, 2 paths), independently
re-derived the carried 49-added-line figure (42 + 7, all present verbatim at tip, clean tree, no
prior proof), and designed the per-path net-added-line presence check implemented here. Both
downstream proof readers (`batch_admission_append_landing_proof`, `milestone-review-handoff.sh`)
tolerate an additive field with no change.

### Prior Plan Reference

No prior plan — `plans/` was empty at authoring time.

### Roadmap Alignment

No roadmap context was provided to this dispatch (no `roadmap_path`, no `roadmap_flag`).

## Goals & Non-Goals

**Goals**: V4 reports which of blob equality or exemption satisfied it, on stderr and on the
proof; a task whose added content is verifiably intact at tip passes instead of exiting 12; a
genuinely clobbered path still exits 12, proven by a control observed to bite; the stuck
suite-and-gate wall-clock cost task reaches completed through an ordinary postflight; the change
lands in the core source store and survives a redeploy.

**Non-Goals**: **DEFECT 1 (the V2 gitignored-specs exemption) is deliberately not implemented** —
the user's recorded answer this cycle scoped this task to DEFECT 2 only, so the DONE WHEN bullets
naming V2 are out of scope by that ruling, not unfinished. A repository stuck on V2's gitignore
case applies the already-documented reverse-opt-in remedy (untrack the whole-tree ignore rule,
`git add` the now-trackable durable files, commit under the task's subject convention). The
summary must record this exclusion explicitly. Also out of scope: any change to either downstream
proof reader; `git push` and PR creation (`rules/pr-prohibition.md`).

## Risks & Mitigations

- The harness's V4 `weaken` seam is a literal `sed` on `^    refuse 12 ` (impact H, likelihood M):
  keep that call at its current indent and prefix; the positive fixture asserts the seam still
  disables the refusal.
- A sibling's whitespace reflow of a line the task added reads as "lost" (M/M): accepted as the
  safe-failure direction — false refusal, never a false grant; the reconcile remedy stays available.
- Core's deployed tree is already stale, so the redeploy carries other pending core changes (M/H):
  Phase 2 enumerates what it actually carried and measures any failure outside this task's files at
  HEAD before calling it new.
- No batch record lists the stuck task, so the predicate passes but records no proof (M/L): Phase 3
  checks the batch record first and reports that plainly; never forges a proof.

## Decisions

- The exemption is keyed on content presence, not ignore status: a scoped `v4` object on the proof
  (`{disposition, reason}`), populated on both paths so a reader can tell them apart. Scoping it as
  `v4` leaves room for an independent `v2` object if a later ruling ever calls for one.
- Full-line exact matching (`grep -qxF`), never substring or fuzzy — a short added line must not
  match inside an unrelated longer line.
- An empty net-added-line set for a path passes vacuously (the task contributed nothing there to
  lose); say so in a comment at the check site.
- Nothing under `agent-system/**` may carry a task-number reference or record-versioning language
  (`rules/no-task-references-in-deliverables.md`, `rules/no-record-versioning-in-deliverables.md`).

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: V4 Content-Presence Exemption, Proof Disposition, and Controls [COMPLETED]

**Goal**: The predicate grants a V4 exemption exactly when every mismatched path's own net-added
lines are intact at tip, records the disposition on the proof, and still refuses 12 for a
genuinely clobbered path.

**Tasks**:
- [x] Re-derive the defect at HEAD before editing: run
      `bash .claude/scripts/task-landing-verify.sh 586 --session "$SESSION_ID" --check` (the
      pre-change deployed copy, read deliberately as the baseline) and record the observed exit
      code and mismatched-path list. The report's figures are carried, not given. *(completed:
      re-run confirmed exit 12 with the identical 2 paths -- run-all.sh and verify-deploy.sh --
      the report's carried figures still match live state)*
- [x] In the V4 block, before `refuse 12`: for each path in `mismatched`, compute that path's net
      added-line set — one two-dot `git diff` from the parent of the task's first owned commit
      touching the path through `$end_commit`, restricted to that path, keeping only `+`-prefixed
      lines (never `+++`) that are non-blank once the prefix is stripped — and require each line
      to be present as a full line in `git show "$tip:$p"` via `grep -qxF`. *(completed:
      `v4_path_intact` helper added, using `path_first_commit` tracked during V3)*
- [x] Grant the exemption only when every path in `mismatched` passes; a single failing path falls
      through to today's `refuse 12` with its message unchanged. Keep that call at its current
      4-space indent and `refuse 12 ` prefix so the `weaken` seam still matches. *(completed:
      verified via `grep -nE '^    refuse 12 '` match and the weaken-seam test still passing)*
- [x] Set a disposition/reason pair in both outcomes (`blob_equality` on a clean equality pass,
      `exemption` on the carve-out) and emit a distinctly-worded stderr line on the exemption path
      naming the exempted predicate, the paths, and that the task's own content was verified intact.
      *(completed: `LANDING-EXEMPT` stderr line added)*
- [x] Add `v4: {disposition, reason}` to the `jq -n` proof object, populated on every run.
      *(completed)*
- [x] Add a positive fixture to `tests/test-task-landing-verify.sh` beside the existing negative V4
      fixture, built the same way but *appending* a line to `src/a.txt` in a foreign, non-task
      commit instead of overwriting it: assert exit 0, the proof's exemption disposition, and the
      distinct stderr line. *(completed)*
- [x] Re-run the existing negative V4 fixture (full overwrite to `clobber`) unchanged and observe
      it still refuse 12 — the control must be seen to bite, not inspected. *(completed: observed
      passing, unchanged, in the full suite run)*
- [x] Add the `v4` row to the landing-proof field table in
      `context/standards/orchestrator-runtime-files.md` and update that file's `line_count` in
      `index-entries.json`. Read that entry's `summary` against the new content and state the
      conclusion (expected unchanged — it names the file's subject, not its field inventory); the
      extension `README.md` carries no row for this file. *(completed: line_count 873->874;
      summary "Runtime file inventory and cleanup contract for orchestrator-managed processes"
      confirmed unchanged -- it names the file's subject, not its field inventory)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-task-landing-verify.sh,test-postflight-landing-gate.sh,test-orchestrate-cycle-postflight.sh,test-runtime-file-tracking.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-manifest-scripts-sync.sh,test-handoff-dispatch-identity.sh,test-engine-written-state-paths-lib.sh,test-session-runtime-files.sh,test-init-specs.sh,test-install-uninstall-extension.sh,test-audit-task-proposals.sh,test-roadmap-command-registration.sh`
— the seventeen suites `suite_selection_select` returns over this phase's whole declared path set,
run against the source store directly because the edit is not yet redeployed.

**Scope Hypothesis**: the seventeen-suite selection above is a plan-time selector output, and the
two-mismatched-path / forty-nine-added-line figures are carried from
`reports/02_v4-blob-equality-exemption-and-v2-scope-conflict.md`; re-run the selector and the live
`--check` at HEAD and use what they report, not these numbers.

**Files to modify**:
- `agent-system/extensions/core/scripts/task-landing-verify.sh` - V4 exemption branch, disposition
  variables, distinct pass line, `v4` proof field
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` - positive exemption
  fixture beside the existing negative V4 fixture
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - `v4` row in the
  landing-proof field table
- `agent-system/extensions/core/index-entries.json` - updated `line_count` for that standards
  entry, plus the stated review conclusion on its `summary`

**Verification**:
- The seventeen-suite source-store run above passes, measured at HEAD first so a pre-existing
  failure is not read as a new one.
- The positive fixture passes and the negative fixture is observed to still refuse 12.
- Gate 5 (deployed-vs-source content-hash equality) is expected red for these paths until Phase 2
  redeploys and is deferred by name to Phase 2 — not asserted clean here.

---

### Phase 2: Redeploy and Confirm the Deployed Predicate Carries the Carve-Out [COMPLETED]

**Goal**: The deployed `.claude/scripts/task-landing-verify.sh` is regenerated from the edited
source store, so the postflight gate's own call site sees the carve-out.

**Tasks**:
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000, per `context/patterns/external-process-wait.md` Rule 1). *(completed:
      RESULT=landed_verify_clean, verify-deploy 43 check(s), 0 failure(s))*
- [x] Read the deployed file and confirm it carries the exemption branch and the `v4` proof field
      — never assume the deploy succeeded. *(completed: grep on `.claude/scripts/task-landing-verify.sh`
      confirms `v4_disposition`, `v4_path_intact`, `LANDING-EXEMPT`, and the `v4:` proof field)*
- [x] Enumerate which other pending core changes the redeploy carried alongside this one.
      *(completed: `.claude-extensions.json`'s core `source_git_head` moved from `8344e278d`
      to `54cbbd2ff` (this task's own Phase 1 commit); the only other core commit in that range
      is `4abf3486c core: add load-generator guard hook, tests, and pattern doc`)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: a redeploy regenerates the entire deployed `.claude/**` tree, including
every other loaded extension's files and the already-stale pending core changes — a cross-cutting
surface no suite subset reaches, whose blast radius is genuinely unknown until the deploy report
is read.

**Scope Hypothesis**: core is reported stale at this task's start, so the redeploy is expected to
carry changes beyond this task's own; enumerate what it actually carried from the deploy report
rather than assuming this edit is the only delta.

**Files to modify**:
- `__WHOLE_TREE__` - the deploy regenerates the entire deployed tree

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 5` passes, discharging the drift gate Phase 1
  deferred here by name.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/task-landing-verify.sh agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh`
  passes against the now-current deployed mirror.
- Under `/orchestrate` the complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run here.

---

### Phase 3: Drive the Stuck Task to Completed Through an Ordinary Postflight [PARTIAL]

**Goal**: The suite-and-gate wall-clock cost task reaches completed through the ordinary
postflight path against the fixed, deployed predicate, recording a real landing proof.

**Tasks**:
- [x] Re-run `bash .claude/scripts/task-landing-verify.sh 586 --session "$SESSION_ID" --check` and
      confirm it now passes with the exemption disposition, naming the same paths the pre-change
      run reported. *(completed: exit 0, `LANDING-EXEMPT task 586 [V4 blob equality]`, same 2
      paths -- run-all.sh and verify-deploy.sh -- and the same offending-commit lists as the
      pre-fix baseline)*
- [x] Confirm a batch record under `specs/.orchestration/batch/` lists task number 586; if none
      does, the predicate passes but records no proof — report that plainly rather than forging one.
      *(completed: `specs/.orchestration/batch/sess_1797281682_e118fa.json` lists task number 586)*
- [ ] Run the ordinary transition
      `bash .claude/scripts/update-task-status.sh postflight 586 implement "$SESSION_ID"` and
      confirm the landing gate admits it. Never hand-write a status. *(deviation: blocked --
      refused by the live lead-call-gate: "the finalizing postflight:implement write is
      lead-owned ... this invocation did not carry the lead-side signal." UPDATE_TASK_STATUS_LEAD_CALL=1
      is documented as set only by legitimate lead-side issuers (skill-base.sh,
      command-gate-out.sh, reconcile-task-status.sh, orchestrator-postflight.sh Stage 7), never
      by a dispatched implementer; this agent's own Critical Requirements independently forbid
      invoking postflight directly or setting either escape-hatch env var. No state.json write
      and no plan-file status stamp occurred -- clean refusal. Deferred to the orchestrator
      lead's own legitimate postflight pipeline, which will now succeed on its next pass for
      task 586 since the predicate itself is confirmed fixed.)*
- [ ] Read the recorded proof back (`task-landing-verify.sh 586 --print-body`, or the batch record
      directly) and confirm its `v4` object names the exemption and its reason. *(deviation:
      deferred -- depends on the status-write task immediately above, which did not occur in
      this dispatch)*
- [x] Confirm unchanged behaviour where the carve-out does not apply: a task with no divergence
      still takes the blob-equality path, recorded from the suite run rather than asserted.
      *(completed: Phase 1's new positive-V4 fixture asserts "an undiverged task's proof still
      records plain blob_equality" for the sibling task, observed PASS in the suite run)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `specs/state.json` - task 586's status transition, written by `update-task-status.sh`, never by
  hand
- `specs/TODO.md` - regenerated from state.json by the same writer

**Verification**:
- Task 586's status in `specs/state.json` is `completed` and its landing proof exists in the batch
  record with `v4` populated.
- Scoped touched-path check:
  `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md`.
- The complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`) under `/orchestrate`; a standalone run instead invokes
  `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [ ] Positive V4 fixture: a foreign commit appends to a task's path -> exit 0, exemption
      disposition on the proof, distinct stderr line emitted.
- [ ] Negative V4 control, observed to bite: a foreign commit overwrites the task's path -> still
      exit 12, refusal message and offender list unchanged, refs and batch record byte-identical.
- [ ] The `weaken "$d" V4` mutation seam still disables the refusal after the edit.
- [ ] Unchanged-behaviour check: a task with no divergence still passes via blob equality.
- [ ] The seventeen selected source-store suites pass in Phase 1; gate 5 passes in Phase 2.
- [ ] The stuck task reaches completed through `update-task-status.sh postflight`, with a real
      recorded proof.

## Rollback/Contingency

Each phase commits its own green sub-steps, so reverting means reverting this task's own commits on
the integration branch — no ref is ever rewritten. If the exemption grants too freely, the narrowing
fallback report 02 names (require the added line within N lines of where the task's own diff placed
it) tightens it without a redesign. For a rollback of uncommitted work, follow
`context/contracts/recovery.md`'s rollback rung, including its out-of-scope override flag; a routine
defensive checkpoint uses `git-snapshot.sh --no-revert`.
