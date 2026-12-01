# Implementation Plan: Task #475

- **Task**: 475 - Audit-evidence gate internal --argjson spill bypass
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: 435 (serializing-only file-territory edge; no content dependency)
- **Research Inputs**: specs/475_audit_evidence_gate_internal_argjson_spill_bypass/reports/01_argjson-spill-already-fixed.md
- **Artifacts**: plans/01_audit-verdict-regression-test.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

The defect this task was filed against is already fixed in the source store, so this plan
carries no change to `state-write.sh`. All three internal jq call sites in the audit-evidence
gate already bind the normalized verdict via `jq --slurpfile verdicts
"$AUDIT_VERDICT_NORMALIZED_FILE"`; the bash variable named in the task description exists only
inside an explanatory comment. What remains genuinely open is the regression-test gap: neither
spill suite exercises `--audit-verdict` at all, so the fix is unlocked by nothing. This plan adds
one regression case to `test-state-write-large-payload.sh` that drives an oversized
`--audit-verdict` file through both the dry-run and live halves of the gate, then redeploys.

### Premise Re-Validation

The dispatch's `## Premise Re-Validation` section flagged four description lines. Each was
checked against the research report AND independently against live state at this plan's starting
commit `19253550854a9cc40ded47f869819e29aa366343`:

| Description claim | Verdict | Evidence |
|---|---|---|
| Both internal gate jq call sites pass the verdict as `--argjson "$AUDIT_VERDICT_JSON"` | **FALSE at HEAD** (true when the description was recorded, 2026-11-04) | `grep -n 'argjson\|slurpfile\|AUDIT_VERDICT'` on the source store shows `--slurpfile verdicts "$AUDIT_VERDICT_NORMALIZED_FILE"` at lines 794 (dry-run), 926 (live coverage check) and 978 (live recording). `AUDIT_VERDICT_JSON` appears only in the comment at line 512-514. |
| Source store is the edit target, never a deployed `.claude/**` tree | **CONFIRMED, unchanged** | `.claude/scripts/test-state-write-large-payload.sh` exists as a deploy mirror; the edit target is `agent-system/extensions/core/scripts/test-state-write-large-payload.sh`. |
| Zero `audit-verdict` hits in both spill suites | **CONFIRMED, unchanged** | `grep -c audit` returns `0` for `test-state-write-large-payload.sh` and `0` for `test-state-write-spill-names.sh`. |
| A verdict comfortably over ~131KB must succeed on both a live write and `--dry-run`, failing before and passing after | **Half-invalid**: the "passing after" half stands as the test's assertion; the "failing before" half cannot be demonstrated against the live tree, because the live tree already passes (the report's own 833KB isolated-root run exited 0 on both paths) | Report Recommendation 3; independently corroborated by the `--slurpfile` reading above. |

Consequence for scope: the fix phase the description anticipated is dropped, and the sweep it
asked for is already closed by the research report's call-site table with no further findings.
The single remaining deliverable is the regression test.

### Research Integration

- Narrowed scope to test-only, per the report's Recommendations 1-2.
- Adopted the report's Recommendation 3 (do not revert or hand-break a copy of
  `state-write.sh` to stage a "fails before" demonstration): the case's value is as a durable
  forward guard, and it genuinely is one — a reintroduced `--argjson verdicts "$BASH_VAR"` makes
  the gate's own internal jq a fresh `execve` carrying an oversized argument, so the case's
  `exit 0` assertion fails loudly on reintroduction.
- Reused the report's finding that `test-state-write-large-payload.sh` already supplies every
  mechanical piece needed: the `$TMPROOT` fixture, `reset_state_json`, `gen_payload`, and the
  `(cd "$TMPROOT" || exit 1; "$SW" ...; echo $? > ...)` subshell-capture idiom.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` and no `roadmap_flag` in the delegation context; no roadmap phases added.

## Goals & Non-Goals

**Goals**:
- Close the regression-test gap with one new case in `test-state-write-large-payload.sh` that
  drives an over-ceiling `--audit-verdict` file through both the `--dry-run` and the live-write
  halves of the audit-evidence gate, asserting exit 0 and correct `audit_verdict` recording.
- Keep the whole suite green, and redeploy so the deployed `.claude/scripts/` mirror carries the
  new case.

**Non-Goals**:
- Any change to `agent-system/extensions/core/scripts/state-write.sh`. The gate is already
  correct; the task's premise about it is stale.
- Weakening, bypassing, or adding testability hooks to the audit-evidence gate. The suite copies
  `state-write.sh` byte-for-byte and never tells it that it is under test.
- Reproducing the pre-fix failure (reverting the script, hand-breaking a copy, or asserting a
  non-zero exit anywhere in the new case).
- Re-sweeping the remaining internal `--argjson` call sites: the research report's table closes
  that, and every surviving site passes a value bounded by live task count or a literal
  constant.
- Mutating this task's `file_scope` in `specs/state.json`. The narrowing is expressed by this
  plan's own `Files to modify` blocks, which the harvest pipeline reads.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The new case's verdict fixture fails to satisfy the gate's coverage predicate, so the write exits 5 instead of 0 and the case looks like a spill failure | M | M | The predicate is exact-match `.proposal.id == .project_name` over the new entry. Phase 1 builds the fixture with the proposal id and the inserted `project_name` from one shared shell variable, and on an exit-5 failure the implementer prints the gate's own `Uncovered:` line before changing fixture size. |
| A sibling task edits `core/scripts/` concurrently (tasks 338, 410, 457 all declare paths there this cycle) | M | M | Re-read the target file immediately before editing; stage only this task's own hunks by explicit file list, never a directory or glob add; never run `git-snapshot.sh` in its reverting default form. |
| Record-versioning language leaks into the new case's comments ("previously", "no longer", "used to") while explaining what the case guards | M | M | `no-record-versioning-in-deliverables.md` applies to everything landing under `agent-system/**`. Phase 1 states the guard in present tense over the current binding (`--slurpfile` against a private temp file) and names no earlier draft; same for task-number references, which are likewise barred there. |
| `gen_payload` synthesizes a flat array, not the nested `{proposal, verdicts[]}` shape the gate reads, so a naive reuse produces a file with no `.proposal.id` | L | M | Phase 1 writes a purpose-built NDJSON generator for this case rather than reusing `gen_payload`, modeled on the real emission shape: one record whose `.verdicts` array is padded until the file exceeds the ceiling. |
| Redeploy in Phase 2 regenerates the whole deployed tree and collides with a sibling's own redeploy | M | L | Phase 2 declares `__WHOLE_TREE__` so batch admission serializes it against another whole-tree claimant; it also re-reads the deployed mirror afterward to confirm the new case landed. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Add the oversized `--audit-verdict` regression case [COMPLETED]

**Goal**: One new case in `test-state-write-large-payload.sh` proves that an `--audit-verdict`
file far above the 131,072-byte per-argument ceiling is accepted by both the dry-run and the
live-write halves of the audit-evidence gate, with the matched verdict recorded on the new entry.

**Tasks**:
- [x] Re-read the three gate call sites in the source store
      (`agent-system/extensions/core/scripts/state-write.sh`, around lines 790-805, 920-940,
      975-1005) and confirm each still binds `--slurpfile verdicts
      "$AUDIT_VERDICT_NORMALIZED_FILE"`. If any has reverted to `--argjson`, STOP and report:
      the scope narrowing this plan rests on would no longer hold. *(completed: confirmed at
      lines 794, 926, 978 — all three still bind via --slurpfile)*
- [x] Re-read the current `test-state-write-large-payload.sh` immediately before editing (a
      sibling may have touched `core/scripts/` this cycle), and confirm Case F's closing block
      and the `Summary` section are where this plan expects them. *(completed: confirmed
      unchanged)*
- [x] Add a verdict-fixture generator local to the new case (do not extend `gen_payload`, whose
      flat-array output carries no `.proposal`). Emit NDJSON in the shape the gate reads: one
      record with `.proposal.id` set to the new entry's `project_name`, plus a `.verdicts` array
      of plausible rows (mixed `verdict` values drawn from the actionable set
      `duplicate-of-open`/`subset-of-open`/`overlaps-open` and the informational set
      `covered-by-closed`/`genuinely-new`, each row padded) grown until the file exceeds 200,000
      bytes. Measure the serialized byte length rather than guessing the row count, the way
      `gen_payload` already does. *(completed: gen_audit_verdict_file)*
- [x] Add the case after Case F and before the `Summary` block, following the file's established
      shape exactly: a banner comment, `reset_state_json`, the
      `(cd "$TMPROOT" || exit 1; "$SW" ...; echo $? > ...)` subshell capture, an `info` line
      reporting the fixture's measured byte size, and a single `pass`/`fail` call. *(completed:
      Case G)*
- [x] Drive the dry-run half: a filter appending one new `active_projects` entry whose
      `project_name` matches the fixture's `.proposal.id`, invoked with `--audit-verdict
      "$VERDICT_FILE" --dry-run`. Assert exit 0 and that `specs/state.json` is unchanged.
      *(completed)*
- [x] Drive the live half: the identical filter and `--audit-verdict` file without `--dry-run`.
      Assert exit 0, that the new entry exists, that it carries an `audit_verdict` field, and
      that `audit_verdict.proposal.id` equals the expected id (confirming the slurped verdict was
      matched, not merely tolerated). Assert the entry carries no `audit_override`. *(completed)*
- [x] On a non-zero exit from either half, surface the captured stderr in the `info` line before
      the `fail` call, so an exit 5 (coverage miss) is distinguishable from an exit 3 (jq/argv
      failure) without a re-run. *(completed)*
- [x] Write the case's banner comment in present tense about the current binding: it guards that
      the gate reads the verdict from a file via `--slurpfile`, so an oversized verdict never
      becomes a single process argument. Name no earlier draft of the script and no task number
      — `no-record-versioning-in-deliverables.md` and `no-task-references-in-deliverables.md`
      both apply under `agent-system/**`. *(completed)*
- [x] Run the whole suite from the source store and confirm it is green with the new case
      included. *(completed: 8 passed, 0 failed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase edits exactly one file
(`agent-system/extensions/core/scripts/test-state-write-large-payload.sh`) and adds exactly one
new case, with no change to `state-write.sh` and no change to any other suite. The implementer
confirms it by the first task above (re-reading the three gate call sites: if any binds
`--argjson` for the verdict, the hypothesis is void and the phase stops) and by
`git status --short` showing exactly one modified path before committing.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/test-state-write-large-payload.sh` covers this edit — the
suite selector maps that path to `test-state-write-large-payload.sh` and
`test-state-write-spill-names.sh`, the only two suites a test-file-only change can break.

**Files to modify**:
- `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` - add one regression
  case (after Case F, before the `Summary` block) exercising an over-ceiling `--audit-verdict`
  file through the gate's dry-run and live halves, plus a case-local NDJSON verdict-fixture
  generator.

**Verification**:
- `bash agent-system/extensions/core/scripts/test-state-write-large-payload.sh` exits 0 and
  reports `8 passed, 0 failed` — one more passing case than the 7-passed/0-failed baseline
  measured at starting commit `19253550854a9cc40ded47f869819e29aa366343`.
- The new case's `info` line reports a fixture size above 200,000 bytes, i.e. comfortably over
  the 131,072-byte per-argument ceiling and above the originally observed 150KB failure.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/test-state-write-large-payload.sh` prints a green verdict
  for the narrowed pass.
- `grep -c 'audit' agent-system/extensions/core/scripts/test-state-write-large-payload.sh`
  returns a non-zero count (the gap this plan exists to close).
- `git diff` shows no hunk in `state-write.sh`.

---

### Phase 2: Redeploy and confirm the deployed mirror [COMPLETED]

**Goal**: The deployed `.claude/scripts/` tree carries the new case, and the task closes with
the gate set discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: RESULT=landed_verify_clean)*
- [x] Confirm the deployed mirror matches the source store byte-for-byte:
      `diff agent-system/extensions/core/scripts/test-state-write-large-payload.sh
      .claude/scripts/test-state-write-large-payload.sh` is empty. *(completed: diff empty)*
- [x] Run the deployed copy of the suite once
      (`bash .claude/scripts/test-state-write-large-payload.sh`) to confirm the new case passes
      from the deploy target as well as from the source store. *(completed: 8 passed, 0 failed)*
- [x] Run the scoped touched-path check over this task's own touched paths, and defer the
      complete gate set to the orchestration close. *(completed: verify-touched.sh selected
      test-state-write-large-payload.sh and test-state-write-spill-names.sh, 2 passed, 0 failed;
      full gate set deferred to the batch close per the dispatch's Batch Gate Deferral
      directive)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree, so
this phase's effective write surface is the whole tree even though the only source-store change
is one file. The implementer confirms the intended content landed via the `diff` task above
rather than by inspecting the regenerated tree as a whole.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the whole deployed tree from the source
  store; declared so batch admission serializes this phase against any other whole-tree
  claimant.

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` exits 0.
- `diff agent-system/extensions/core/scripts/test-state-write-large-payload.sh
  .claude/scripts/test-state-write-large-payload.sh` produces no output.
- `bash .claude/scripts/test-state-write-large-payload.sh` exits 0 and reports
  `8 passed, 0 failed`.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/test-state-write-large-payload.sh`) plus an explicit
  deferral of the complete gate set to the orchestration close. On a standalone,
  non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [ ] The new case asserts exit 0 on the `--dry-run` half with an over-ceiling
      `--audit-verdict` file.
- [ ] The new case asserts exit 0 on the live-write half with the same file.
- [ ] The new case asserts the resulting `active_projects` entry carries an `audit_verdict` whose
      `proposal.id` is the expected id, and carries no `audit_override`.
- [ ] The dry-run half leaves `specs/state.json` unchanged.
- [ ] The full suite is green from both the source store and the deployed tree
      (`8 passed, 0 failed`, exit 0), against the 7-passed/0-failed baseline measured at
      `19253550854a9cc40ded47f869819e29aa366343`.
- [ ] No hunk lands in `state-write.sh`.
- [ ] No task-number reference and no record-versioning language in the added text (both barred
      under `agent-system/**`).

## Artifacts & Outputs

- Modified: `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` (one new
  regression case plus a case-local verdict-fixture generator).
- Regenerated: the deployed `.claude/**` tree, carrying the new case at
  `.claude/scripts/test-state-write-large-payload.sh`.
- A completion summary under
  `specs/475_audit_evidence_gate_internal_argjson_spill_bypass/summaries/`.

## Rollback/Contingency

The only source-store change is additive and confined to one test file, so rollback is
`git checkout <starting-commit> -- agent-system/extensions/core/scripts/test-state-write-large-payload.sh`
followed by a redeploy. Take a `bash .claude/scripts/git-snapshot.sh 475 --no-revert` checkpoint
before the redeploy in Phase 2 if the working tree holds anything else at that moment; do not use
the reverting default form, which would discard concurrent sibling work on this shared tree.

If Phase 1's first task finds a gate call site that binds `--argjson` for the verdict, this
plan's scope narrowing is void: stop, report the finding, and treat the source-store fix the task
description describes as back in scope.

## Decisions

- **No `state-write.sh` change.** The task's premise is stale (see Premise Re-Validation).
  Editing a correct script to satisfy a stale description would be churn, so the plan carries a
  stop-and-report trigger instead, in case the verification reading disagrees at implement time.
- **No "fails before" demonstration.** Research Recommendation 3, adopted: the live tree already
  passes, and staging a failure would require reverting the script or hand-breaking a copy, both
  of which violate the suite's own byte-for-byte-copy discipline.
- **A purpose-built fixture generator rather than `gen_payload`.** The gate reads `.proposal.id`
  out of each normalized record; a flat array of `{i, text}` elements carries none, so reuse
  would produce a file the gate cannot match.
- **This task's `file_scope` in `specs/state.json` still names `state-write.sh`.** Narrowing it
  is a state mutation outside a planner's remit; the narrowing is carried by this plan's own
  `Files to modify` blocks, which the harvest pipeline reads. Flagged for the operator rather
  than acted on.
