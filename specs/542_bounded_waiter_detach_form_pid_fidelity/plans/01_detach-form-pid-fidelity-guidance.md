# Implementation Plan: Task #542

- **Task**: 542 - Record the launch-side PID-fidelity condition on the bounded-waiter detach form
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: 439 (completed), 538 (implemented) — both confirmed satisfied by the research round
- **Research Inputs**: specs/542_bounded_waiter_detach_form_pid_fidelity/reports/01_detach-form-pid-fidelity-guidance.md
- **Artifacts**: plans/01_detach-form-pid-fidelity-guidance.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two additive guidance passages land in one source-store prose file, plus one mechanically
regenerated derived field, plus a redeploy. Passage A states the launch-side condition Rule 2
assumes: the detach form must be one whose `$!` is the writer process itself, with `setsid` named
as the concrete breaking instance (it forks to lead a new process group) and `nohup` as the
PID-transparent contrast (it `exec`s). Passage B states the PID-persistence mechanism for the
already-prescribed multi-call sequence in `### Sizing a Wait Near the Per-Call Ceiling`. Nothing
is rewritten: the canonical idiom, the two `nohup`-bearing passages, and the generated-copy
contract bullet are all untouched.

### Research Integration

Research confirmed every edit site, both do-not-touch passages, and the absence of launch-form
content in `external-process-wait.md`. It named the two mechanisms this plan adopts verbatim:
`generate-context-line-counts.sh --write --only <full repo-root-relative path>` for the derived
`line_count` (never a hand edit, never a whole-file `jq` rewrite), and a non-Bash write tool for
the prose, because a Bash heredoc carrying this subject matter supplies all three legs of
`validate-bounded-waiter.sh`'s conjunction and is blocked at write time.

One carried figure is corrected and must not be re-asserted: the record's "27 agent files"
carrying the contract bullet measured 24 across 14 extensions. The guidance cites no such count,
so the deliverable is unaffected; only the Phase 2 check's phrasing is — byte-identity of every
live carrier plus a passing Check H, never a count match.

No prior plan; no roadmap context supplied to this dispatch.

## Goals & Non-Goals

**Goals**: state the detach-form condition as a positive launch-side property with a test,
reachable from Rule 2, naming `setsid` and `nohup` with their differing mechanisms and the
failure's observable signature; state the PID-persistence step for the multi-call sequence, citing
`skills/skill-orchestrate/SKILL.md` Move 1 as the in-tree precedent and tying it once to the
launch-side condition; leave the derived `line_count` and the deployed mirror consistent with the
landed file.

**Non-Goals**:
- No edit to `## Canonical Agent-Contract Bullet (Generated-Copy Source)` or to any live
  agent-file carrier. The bullet already binds carriers to the canonical idiom VERBATIM and so
  inherits the amended rules without a text change. If it genuinely must change, that is raised,
  not executed here.
- No edit to `external-process-wait.md`. Its sub-case 3b and `## Local vs. Remote Waits`
  cross-references already resolve to the amended rules. This plan declines even the optional
  one-sentence pointer: marginal navigational value, and declining keeps the single-home principle
  intact and that file's derived `line_count` untouched. Acceptance (6) is satisfied by inaction.
- No threshold rule, and no gates-specific carve-out; the 3a/3b split stays the sole arbiter of
  when the multi-call sequence is warranted, and Passage B changes only how it is executed.
- No hook leg for the forking-wrapper shape — reported as a follow-up judgment instead.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Passage A read as anti-`nohup`, drawing an edit to a protected passage | H | M | Passage A names `nohup` as known-safe WITH its mechanism; Phase 2 diffs both passages |
| Contract bullet edited "for consistency", making this a synchronized multi-file edit | H | M | Explicit non-goal; Phase 2 runs Check H and diffs the bullet section |
| Bash heredoc write blocked by `validate-bounded-waiter.sh` | M | H | Use `Write`/`Edit` for this family; a block is a known false positive, not a malformed edit |
| Hand-typed `line_count`, or a whole-file `jq` rewrite reflowing unrelated entries | M | M | `generate-context-line-counts.sh --write --only <full path>` only; the bare `entry.path` form exits 2 |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Author both guidance passages and reconcile the derived line count [COMPLETED]

**Goal**: Both passages land in the source store, and `index-entries.json` agrees with the file
as landed.

**Tasks**:
- [x] Re-read `## Required Rules` and `### Sizing a Wait Near the Per-Call Ceiling` at HEAD to
      confirm the anchors and the current rule text before writing. *(completed)*
- [x] Add Passage A as an indented continuation paragraph belonging to Rule 2, after Rule 2's
      existing body and before Rule 3, so a reader arriving at Rule 2 meets it without a jump.
      State it as a positive property with a test — the detach form must be one whose `$!` is the
      writer itself, and any wrapper that forks rather than `exec`s violates it — then name
      `setsid` (forks to lead a new process group) and `nohup` (`exec`s, PID-transparent), then
      the observable signature. *(completed)*
- [x] Add Passage B to `### Sizing a Wait Near the Per-Call Ceiling`, after the paragraph that
      prescribes the sequence: stdout to a log, `$!` written to a PID file in the same launching
      command, the PID re-read from that file before each following call's `kill -0` loop, with
      the reason (Bash-tool shell state does not survive a call boundary, so an in-shell `pid`
      variable is unavailable to the next call). Cite `skills/skill-orchestrate/SKILL.md` Move 1
      as the in-tree precedent. State once that the PID written must be the writer's own, since a
      forking wrapper makes a wrong PID durable across every subsequent call. *(completed)*
- [x] Read both passages against the deliverable-hygiene rules: no task numbers, no entry ids, no
      record-versioning language, no measured PID values and no probe count from any past run.
      State the condition as what a caller does and what the shell does. *(completed: grep for
      forbidden tokens over both passages returned no hits)*
- [x] Read `index-entries.json`'s `summary` for `patterns/bounded-build-waiter.md` against the
      landed content and record an explicit conclusion — whether it still describes the note now
      that a launch-side condition and a PID-persistence mechanism are in it, or needs amending.
      Do not record "no change required" without having read it against the new text. *(completed:
      summary "Bounded, PID-liveness, one-waiter-per-log idiom for blocking on a detached local
      command" still accurately covers the file; no amendment required)*
- [x] Regenerate the derived field:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/patterns/bounded-build-waiter.md`
      *(completed: ran via the deployed `.claude/scripts/` copy since the source-store script
      requires a deployed tree; `line_count` updated 516 -> 541, matching `wc -l`)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lake-build-guard.sh,test-lint-agent-contracts-await-notification.sh,test-lint-agent-contracts-blockers-admission.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-roadmap-command-registration.sh` covers this phase's declared path set, measured by one `suite_selection_select` call over both paths at authoring time; the source-store form is named rather than `verify-touched.sh` because no redeploy has landed yet, so a deployed-mirror run would prove nothing about this edit.

**Scope Hypothesis**: `bounded-build-waiter.md` is 516 lines at HEAD and its index entry's
`line_count` is 516; the core extension's `README.md` carries no row for this note, so the
registration-description review reduces to the `summary` field alone; both protected
`nohup`-bearing passages are present verbatim at their described locations. Confirm each by
reading at HEAD before editing — these are hypotheses from the research round, not measured facts
of the working tree.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` - Passage A under Rule 2; Passage B in the sizing subsection
- `agent-system/extensions/core/index-entries.json` - derived `line_count` regenerated; `summary` reviewed against the landed content, amended only if the review concludes it must be

**Verification**:
- Both passages present; Passage A reachable from Rule 2 without a jump.
- `jq empty agent-system/extensions/core/index-entries.json` succeeds, and the entry's
  `line_count` equals `wc -l` of the landed file.
- The named suite subset above passes, or any failure is confirmed pre-existing by measuring the
  same suite at the task's starting commit before it is dismissed.
- The deployed-vs-source drift gate is NOT asserted clean here: this phase edits the source store
  only, so that gate is deferred by name to Phase 2's redeploy.

---

### Phase 2: Verify the protected surfaces and redeploy [COMPLETED]

**Goal**: Nothing outside the two intended passages moved, and the deployed tree matches the
source store.

**Tasks**:
- [x] Diff the landed file against its pre-edit text and confirm the only changed hunks are
      Passages A and B. In particular confirm byte-identity of symptom 3's quoted incident command
      in `## The Defect`, the generic gate-script entry in `## Conforming Examples`, the whole
      `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section, and
      `## The Canonical Idiom`'s code block. *(completed: `git diff HEAD~1 HEAD` shows exactly
      two additive hunks, Passage A and Passage B; every other line byte-identical)*
- [x] Confirm every live carrier of the contract bullet is unmodified in this task's diff, and run
      `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` to confirm Check H
      still passes. *(completed: 25 live carriers found via grep, none touched by this task's
      diff; lint run reports 541 passed, 0 failed, Check H section all PASS)*
- [x] Confirm `external-process-wait.md` is unmodified. *(completed: `git diff HEAD~1 HEAD --stat`
      for that path is empty)*
- [x] Re-read both passages for task-number references, entry ids, record-versioning language, and
      any fixed auto-background figure in seconds — in particular that no `180s` threshold appears.
      *(completed: targeted grep over both passages returns no hits)*
- [x] `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.
      *(completed: RESULT=landed_verify_clean)*
- [x] Decide and record, for the completion summary, whether a `validate-bounded-waiter.sh` leg for
      the forking-wrapper shape is worth proposing as a follow-up, with the safe-conjunction
      problem stated (a bare `setsid` is legitimate elsewhere, so a one-leg match would generate
      false positives). *(completed: judgment recorded in the implementation summary — not
      proposed, for lack of a safe discriminating conjunction)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the contract bullet's live carrier count is 24 agent files across 14
extensions (the record's "27" is stale), so the check is byte-identity of whatever carriers exist
at HEAD plus a passing Check H, never a count match. Derive the live set at HEAD with
`grep -rl "bounded-build-waiter.md's canonical idiom VERBATIM" agent-system --include="*.md"`.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` mirror
- `agent-system/extensions/core/index-entries.json` - only if the redeploy's own verification
  reports a residual derived-field mismatch

**Verification**:
- `lint-agent-contracts.sh` Check H passes; the diff touches no carrier file and no protected
  passage.
- `deploy-headless.sh` reports `RESULT=landed_verify_clean`, which is where the
  deployed-vs-source drift gate deferred from Phase 1 is discharged.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over the paths this task actually touched
  (`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/bounded-build-waiter.md agent-system/extensions/core/index-entries.json`,
  run after the redeploy so the deployed mirror it resolves against is current), plus explicit
  deferral of the complete gate set to the orchestration close. A standalone, non-orchestrated run
  of this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

The record's own 15 acceptance criteria are the gate; each is checked by name against the landed
result, grouped by where it is discharged:

- [ ] **Prose content, read against the landed file** — criteria 1-3 (positive launch-side
      property reachable from Rule 2; `setsid` and `nohup` each with their own mechanism; the
      observable signature), 11 and 14 (the PID-persistence step with its reason, and its single
      tie-back to the launch-side condition), 12-13 (no fixed threshold in seconds, `180s` absent,
      any tool-`timeout` figure is `120000`ms or `600000`ms; no gates-specific carve-out, the
      3a/3b split still the sole arbiter).
- [ ] **Byte-identity diffs** — criteria 4-6 (both protected `nohup`-bearing passages; the
      contract bullet plus every live carrier, with Check H passing; `external-process-wait.md`
      unmodified).
- [ ] **Mechanical** — criterion 7 (`jq empty` succeeds and `line_count` equals `wc -l` of the
      landed file), criterion 9 (`deploy-headless.sh` reports `RESULT=landed_verify_clean`).
- [ ] **Hygiene sweep** — criteria 8 and 15 (no task numbers, no entry ids, no record-versioning
      language, no measured PID or probe-count values anywhere in the added prose).
- [ ] **Completion summary** — criterion 10 (the hook-backstop follow-up judgment is stated).

## Rollback/Contingency

Both edits are additive and confined to two source-store files. To revert, restore both from the
task's starting commit and re-run `deploy-headless.sh`. Take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 542 --no-revert` before Phase 2's redeploy if the working
tree holds anything else uncommitted; the default reverting form is for a genuine rollback only.
