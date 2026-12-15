# Implementation Plan: Task #764

- **Task**: 764 - Carve out the two unprovable-landing cases in task-landing-verify.sh's V2 attribution and V4 blob-equality predicates
- **Status**: [IMPLEMENTING]
- **Effort**: 3.25 hours
- **Dependencies**: None (803 is landed; its ruling scopes this plan, it does not block it)
- **Research Inputs**: specs/764_landing_verify_gitignored_specs_exemption/reports/02_v4-blob-equality-exemption-and-v2-scope-conflict.md; blocker-research findings delivered inline to this revision dispatch (no separate report file was written)
- **Artifacts**: plans/02_v4-blob-equality-exemption.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Teach V4 to distinguish *satisfied by blob equality* from *satisfied by exemption*, granting the
exemption only when every one of the task's own net-added lines is present verbatim at the branch
tip for every mismatched path — so the divergence is attributable entirely to other tasks'
non-conflicting edits. The disposition is recorded on the landing proof and in a distinctly-worded
pass line; a genuinely clobbered path still refuses with exit 12, unchanged. Done when the
predicate carries the carve-out, its negative control is observed to bite, the change is
redeployed, and the suite-and-gate wall-clock cost task reaches completed through an ordinary
postflight run.

The predicate work (Phases 1-2) is complete, deployed, and independently verified. What this
revision changes is Phase 3's *mechanism*, not its goal: the original Phase 3 instructed a
dispatched implementer to execute the consumer task's own finalizing `postflight implement`
write, which `update-task-status.sh`'s PHASE 0.4 lead-call gate refuses unconditionally for any
caller that is not one of the four enumerated lead-side issuers. That instruction was
unexecutable by construction, not blocked by a defect; it is replaced below by a verified
precondition audit plus a terminating read-back that closes on either branch of the lead's
timing. **Plan Tier moves from `light` to `phased`** because the task's stored `route_verdict`
is `implement`, which maps to `phased` under the planner's tier mapping (`light_plan` is the
only value mapping to `light`); the previously-absent `Artifacts & Outputs` section is added
below to satisfy that tier's required-section set.

### Research Integration

Report 02 reproduced the defect live (`--check` on task 586 -> exit 12, 2 paths), independently
re-derived the carried 49-added-line figure (42 + 7, all present verbatim at tip, clean tree, no
prior proof), and designed the per-path net-added-line presence check implemented here. Both
downstream proof readers (`batch_admission_append_landing_proof`, `milestone-review-handoff.sh`)
tolerate an additive field with no change.

This revision additionally integrates blocker-research findings delivered inline (no report file
was produced for them): the consumer task's stall is **not** a defect in the predicate fix and
needs no code change. The V4 carve-out is verified working — `task-landing-verify.sh <N>
--session <SID> --check` exits 0, emitting `LANDING-EXEMPT ... [V4 blob equality]` for both
diverged paths (`tests/run-all.sh`, `verify-deploy.sh`) against end commit `8f8ea7b0e44a`,
followed by `LANDING-VERIFIED ... commits=16 end=8f8ea7b0e44a paths=5`. Every other gate on the
promotion path was independently checked and is clear: `reconcile-task-status.sh <N> --dry-run`
reports `Would promote: implementing -> completed via postflight implement`; the consumer plan
shows 5 of 5 phases closed (one `[COMPLETED WITH EXCLUSIONS]`) so `--phase-check=refuse` passes;
its summary artifact exists and is already linked; its handoff permits promotion; and PHASE 0.5's
deploy-freshness gate cannot fire because that task's own `.return-meta.json` `modified_files`
lists a single `specs/` path with no `agent-system/extensions/**` overlap. Only the lead-side
signal is missing, and it is missing by design.

### Prior Plan Reference

No prior plan — `plans/` was empty at authoring time.

### Roadmap Alignment

No roadmap context was provided to this dispatch (no `roadmap_path`, no `roadmap_flag`).

## Goals & Non-Goals

**Goals**: V4 reports which of blob equality or exemption satisfied it, on stderr and on the
proof; a task whose added content is verifiably intact at tip passes instead of exiting 12; a
genuinely clobbered path still exits 12, proven by a control observed to bite; the stuck
suite-and-gate wall-clock cost task reaches completed through an ordinary postflight *run by a
legitimate lead-side issuer*; the change lands in the core source store and survives a redeploy.

**Non-Goals**: **DEFECT 1 (the V2 gitignored-specs exemption) is deliberately not implemented** —
the user's recorded answer this cycle scoped this task to DEFECT 2 only, so the DONE WHEN bullets
naming V2 are out of scope by that ruling, not unfinished. A repository stuck on V2's gitignore
case applies the already-documented reverse-opt-in remedy (untrack the whole-tree ignore rule,
`git add` the now-trackable durable files, commit under the task's subject convention). The
summary must record this exclusion explicitly. Also out of scope: any change to either downstream
proof reader; `git push` and PR creation (`rules/pr-prohibition.md`).

**Also a non-goal, newly and explicitly: performing the consumer task's finalizing
`postflight implement` state write from inside a dispatch of this task.** That write is
lead-owned by mechanical enforcement, not convention — see the Decisions entry below. This plan
owns making the write *succeed when a legitimate issuer runs it* and proving every other gate on
its path is clear; it does not own issuing it. Setting `UPDATE_TASK_STATUS_LEAD_CALL=1` or the
operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` by hand is prohibited, and hand-writing the
status or forging a proof remains prohibited by the task's own DONE WHEN wording.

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
- The lead's promotion of the consumer task has not landed by the time Phase 4 runs, so the real
  recorded proof cannot be read back (impact L, likelihood M): Phase 4 is written with two
  terminating branches so it closes either way and can never return `partial` on this account —
  the whole point of this revision. A dispatch that finds the task still `implementing` records
  that fact and closes; it never retries the refused call and never escalates it as a blocker.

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
- **The consumer task's finalizing status write is issued by a lead-side call site, never by a
  dispatch of this task.** `update-task-status.sh` PHASE 0.4 refuses `postflight <N> implement`
  unconditionally unless the invocation carries `UPDATE_TASK_STATUS_LEAD_CALL=1`, exported as a
  prefix assignment by exactly four legitimate issuers — `skill-base.sh`'s
  `skill_postflight_update()`, `command-gate-out.sh`, `reconcile-task-status.sh`, and
  `orchestrator-postflight.sh` Stage 7 — or the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`
  escape hatch an agent must not set. The refusal is clean by design (exit 8, no state write, no
  plan stamp) and it precedes every other gate, so it costs nothing. The ordinary mechanism that
  discharges this is the `/orchestrate` entry path's own live, non-dry-run
  `reconcile-task-status.sh <task> <session>` call (`skills/skill-orchestrate/SKILL.md`), which
  self-synthesizes the signal only after independently verifying the summary artifact, the
  phase-check, and the handoff's permission — the same three facts Phase 3 audited.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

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

### Phase 3: Verify the Fixed Predicate and Clear the Consumer Task's Promotion Path [COMPLETED WITH EXCLUSIONS]

**Goal**: Against the fixed, deployed predicate, the suite-and-gate wall-clock cost task's
landing check passes with the exemption disposition and every other gate on its ordinary
postflight path is independently verified clear — so the one remaining action is the lead-side
issuance itself, named and handed off rather than attempted here.

**Tasks**:
- [x] Re-run `bash .claude/scripts/task-landing-verify.sh 586 --session "$SESSION_ID" --check` and
      confirm it now passes with the exemption disposition, naming the same paths the pre-change
      run reported. *(completed: exit 0, `LANDING-EXEMPT task 586 [V4 blob equality]`, same 2
      paths -- run-all.sh and verify-deploy.sh -- and the same offending-commit lists as the
      pre-fix baseline)*
- [x] Confirm a batch record under `specs/.orchestration/batch/` lists task number 586; if none
      does, the predicate passes but records no proof — report that plainly rather than forging one.
      *(completed: `specs/.orchestration/batch/sess_1797281682_e118fa.json` lists task number 586)*
- [x] Audit every remaining gate on the consumer task's ordinary promotion path with read-only
      probes, and record each verdict. Run
      `bash .claude/scripts/reconcile-task-status.sh 586 "$SESSION_ID" --dry-run` (the `--dry-run`
      form only — it writes nothing) and read: the summary artifact's presence and linkage, the
      `--phase-check=refuse` precondition (all five consumer phases closed), the handoff's
      permission to promote, and PHASE 0.5's deploy-freshness gate against that task's own
      `.return-meta.json` `modified_files`. *(completed: dry-run reports "Would promote:
      implementing -> completed via postflight implement"; summary already linked; 5/5 consumer
      phases closed, one `[COMPLETED WITH EXCLUSIONS]`; handoff permits promotion; deploy-freshness
      gate cannot fire -- a single `specs/` path, no `agent-system/extensions/**` overlap)*
- [x] Record the one remaining lead-side action in the dispatch handoff, naming the call site that
      must issue it, so a lead reading the handoff can act without re-deriving the gate. Do not
      issue it here — see the Reasoned Exclusions record below. *(completed:
      `handoffs/phase-3-handoff-20261215T005830Z.md` names the action, the four legitimate
      issuers, and the clean-refusal evidence)*
- [x] Confirm unchanged behaviour where the carve-out does not apply: a task with no divergence
      still takes the blob-equality path, recorded from the suite run rather than asserted.
      *(completed: Phase 1's new positive-V4 fixture asserts "an undiverged task's proof still
      records plain blob_equality" for the sibling task, observed PASS in the suite run)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Issuing the consumer task's finalizing `update-task-status.sh postflight 586 implement` write from a dispatch of this task | The write is lead-owned by mechanical enforcement: PHASE 0.4 refuses it unconditionally for any caller not carrying `UPDATE_TASK_STATUS_LEAD_CALL=1`, a signal exported only by four enumerated lead-side issuers and never by a dispatched implementer; setting it, or the operator-only `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`, is prohibited. The decision is that this item is **not applicable to any dispatch of this task** -- not a stuck attempt. | Observed clean refusal (exit 8, stderr `[lead-call-gate] refusing postflight implement for task 586 ... did not carry the lead-side signal`, no `specs/state.json` write and no plan stamp), recorded in `handoffs/phase-3-handoff-20261215T005830Z.md`; gate source at `.claude/scripts/update-task-status.sh` PHASE 0.4, whose comment block enumerates the four legitimate issuers. |
| Reading back the *recorded* landing proof inside this phase | `--print-body` reads a proof that exists only after the lead's promotion runs, so the read-back cannot sit in a phase that deliberately does not perform that promotion. Moved, not dropped: it is Phase 4's entire content. | `.claude/scripts/task-landing-verify.sh`: `--print-body: read the recorded proof, evaluate nothing`; Phase 4 below. |

**No residual work for this phase**: every item above is either done or decided. The lead-side
issuance belongs to the consumer task's own lifecycle and is discharged by the ordinary
`/orchestrate` entry-path reconcile; no future dispatch of *this* task can or should attempt it.
The one remaining observable -- the recorded proof -- is the separate, terminating phase below.

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- (none) - every step in this phase is a read-only probe; the consumer task's `specs/state.json`
  and `specs/TODO.md` writes belong to the lead-side issuer, not to this phase

**Verification**:
- `task-landing-verify.sh 586 --session "$SESSION_ID" --check` exits 0 with the exemption
  disposition and the same path list as the pre-fix baseline.
- `reconcile-task-status.sh 586 "$SESSION_ID" --dry-run` reports it would promote
  `implementing -> completed via postflight implement`, with no write performed.
- The dispatch handoff names the one remaining lead-side action and its call site.
- The complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`) under `/orchestrate`; a standalone run instead invokes
  `bash .claude/scripts/verify-deploy.sh` directly.

---

### Phase 4: Read Back the Recorded Proof Once the Lead's Promotion Lands [COMPLETED WITH EXCLUSIONS]

**Goal**: Confirm from the durable record -- never by assertion -- that the consumer task's real
landing proof carries the `v4` exemption disposition and its reason; or, if the lead's promotion
has not yet run, record that and close without retrying a call this dispatch may not make.

**Tasks**:
- [x] Read the consumer task's current status:
      `jq -r '.active_projects[] | select(.project_number==586) | .status' specs/state.json`.
      Branch on the observed value and take exactly one of the two arms below -- never both,
      never neither. *(completed: observed status is `implementing` -> Arm B applies)*
- [ ] **Arm A, status is `completed`**: run
      `bash .claude/scripts/task-landing-verify.sh 586 --session "$SESSION_ID" --print-body` (or
      read the batch record under `specs/.orchestration/batch/` directly), confirm the proof's
      `v4` object names `exemption` as its disposition and carries a non-empty reason, and quote
      the object. Close this phase `[COMPLETED]`. *(not taken: observed status was `implementing`,
      not `completed` -- Arm B below applies instead)*
- [x] **Arm B, status is anything else**: record the observed status, re-confirm with
      `bash .claude/scripts/reconcile-task-status.sh 586 "$SESSION_ID" --dry-run` that the
      promotion is still admissible, and close this phase `[COMPLETED WITH EXCLUSIONS]` with a
      one-row `#### Reasoned Exclusions` table whose Item is the proof read-back, whose Reason is
      that the lead-side promotion has not yet run, and whose Evidence is that dry-run output plus
      Phase 3's exclusion record. **Do not** re-run the refused `postflight implement` call, set
      either escape-hatch environment variable, hand-write a status, forge a proof, or return this
      as a blocker -- the predicate fix, which is this task's actual deliverable, is already
      verified by Phases 1-3. *(completed: observed status `implementing`; re-confirmed via
      `reconcile-task-status.sh 586 "$SESSION_ID" --dry-run` -> "Would promote: implementing ->
      completed via postflight implement", no write performed; closed below with the
      Reasoned Exclusions table this task names)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Reading back the consumer task's *recorded* landing proof (`v4` disposition and reason) | The lead-side promotion that would populate the recorded proof has not yet run as of this dispatch; `--print-body` reads a proof that does not exist for a task still `implementing`. This is categorically not retriable from inside a dispatch of this task -- the decision is that the read-back cannot be performed here, not that the attempt failed. | `jq -r '.active_projects[] \| select(.project_number==586) \| .status' specs/state.json` -> `implementing`; `reconcile-task-status.sh 586 "$SESSION_ID" --dry-run` -> "Would promote: implementing -> completed via postflight implement" (no write); Phase 3's own `#### Reasoned Exclusions` record naming the same lead-call-gate boundary. |

**No residual work for this phase, or for this task**: the predicate fix (Phases 1-2) is complete,
deployed, and independently verified; every precondition on the consumer task's promotion path is
independently confirmed clear (Phase 3); only the lead-side issuance itself remains, and it is
discharged by the ordinary `/orchestrate` entry-path reconcile the next time it processes task 586
-- not by any future dispatch of this task's own plan.

**Timing**: 0.25 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: the phase reads two durable records (`specs/state.json`, then either the
recorded proof or the batch record) and writes nothing; no suite reaches a read-back, and the
predicate's own suites were discharged in Phase 1.

**Scope Hypothesis**: which arm runs depends on the lead's timing, which this plan does not
control and must not assert in advance; read the status and let the observed value pick the arm.

**Files to modify**:
- (none) - read-only

**Verification**:
- Exactly one arm ran, and the phase heading carries that arm's own terminal marker.
- Under Arm A, the quoted `v4` object comes from the recorded proof, not from a fixture or a
  `--check` run.
- Under Arm B, the dry-run output is quoted and no write of any kind occurred.

## Testing & Validation

- [ ] Positive V4 fixture: a foreign commit appends to a task's path -> exit 0, exemption
      disposition on the proof, distinct stderr line emitted.
- [ ] Negative V4 control, observed to bite: a foreign commit overwrites the task's path -> still
      exit 12, refusal message and offender list unchanged, refs and batch record byte-identical.
- [ ] The `weaken "$d" V4` mutation seam still disables the refusal after the edit.
- [ ] Unchanged-behaviour check: a task with no divergence still passes via blob equality.
- [ ] The seventeen selected source-store suites pass in Phase 1; gate 5 passes in Phase 2.
- [ ] Every gate on the stuck task's ordinary promotion path is verified clear by read-only probe
      (landing check, phase-check, summary linkage, handoff permission, deploy-freshness), and the
      one lead-owned action is named in the handoff rather than attempted.
- [ ] Phase 4 closes on exactly one of its two arms: the recorded proof's `v4` object quoted from
      the durable record, or the pending lead-side promotion recorded as a reasoned exclusion.

## Artifacts & Outputs

| Artifact | Path | Produced by |
|----------|------|-------------|
| Revised plan (this file) | `specs/764_landing_verify_gitignored_specs_exemption/plans/02_v4-blob-equality-exemption.md` | plan / revision rounds |
| Research report | `specs/764_landing_verify_gitignored_specs_exemption/reports/02_v4-blob-equality-exemption-and-v2-scope-conflict.md` | research round |
| Implementation summary | `specs/764_landing_verify_gitignored_specs_exemption/summaries/02_v4-blob-equality-exemption-summary.md` | implement round (updated as Phases 3-4 close) |
| Phase handoff | `specs/764_landing_verify_gitignored_specs_exemption/handoffs/phase-3-handoff-20261215T005830Z.md` | Phase 3 |
| Source-store predicate | `agent-system/extensions/core/scripts/task-landing-verify.sh` | Phase 1 |
| Source-store fixture | `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` | Phase 1 |
| Landing-proof field table | `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` | Phase 1 |
| Context index entry | `agent-system/extensions/core/index-entries.json` | Phase 1 |
| Regenerated deployed tree | `.claude/**` (gitignored deploy artifact) | Phase 2 |

The consumer task's own `specs/state.json` / `specs/TODO.md` transition and its recorded landing
proof are deliberately **not** outputs of this plan: they are written by the lead-side issuer, and
Phase 4 only reads them.

## Rollback/Contingency

Each phase commits its own green sub-steps, so reverting means reverting this task's own commits on
the integration branch — no ref is ever rewritten. If the exemption grants too freely, the narrowing
fallback report 02 names (require the added line within N lines of where the task's own diff placed
it) tightens it without a redesign. For a rollback of uncommitted work, follow
`context/contracts/recovery.md`'s rollback rung, including its out-of-scope override flag; a routine
defensive checkpoint uses `git-snapshot.sh --no-revert`.
