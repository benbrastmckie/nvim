# Implementation Plan: Task #632

- **Task**: 632 - Stop orchestrator-context-budget.json's derivation log from re-breaking the task-reference lint on every ceiling move
- **Status**: [IMPLEMENTING]
- **Effort**: 1.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/632_context_budget_derivation_task_reference_recurrence/reports/01_context-budget-derivation-decision.md
- **Artifacts**: plans/01_context-budget-derivation-house-style.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 97126623acbb5e6c956a8912071e205723828384

## Overview

The task asks for a decision between (a) exempting the budget config's `derivation`/`note`
ledgers from the task-reference lint and (b) changing the house style for those entries so they
cite durable anchors. **Option (b) is adopted**, with the research's refinement: no text scrub is
needed (the ledgers are already clean), so the actual deliverable is the *written convention*
that the one prior ad hoc fix never recorded. Implementation adds a house-style sentence to the
config's own top-level `_comment` (the place an editor reads immediately before appending a
dated entry), adds a one-line pointer to that convention in Gate 20's own over-ceiling
remediation output (the place an editor arrives *from*, at the exact moment a ceiling move is
triggered), then redeploys and re-verifies both acceptance clauses.

### Premise Re-Validation (dispatch's flagged claims, re-derived at plan time)

The dispatch's `## Premise Re-Validation` section flags the description as 15 days stale. Both
load-bearing claims were re-checked directly, at starting commit `97126623a`:

| Claim in the description | Re-derived result |
|---|---|
| "verify-deploy.sh gate 4 (check-task-references.sh) reports exactly ONE unexempted occurrence repo-wide" | **STALE / no longer true.** `bash .claude/scripts/check-task-references.sh` run at plan time prints `repo (excluding specs/): 0 occurrence(s)` / `PASS: 0 unexempted task-reference occurrences`, exit 0. Matches the research report's finding; the occurrence was already scrubbed ad hoc by an unrelated prior commit. |
| "SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**" | **CONFIRMED.** `.claude/` is gitignored (`.gitignore:6:/.claude/`), and `.claude/context/config/orchestrator-context-budget.json` is byte-identical to its source-store original. Every edit below targets `agent-system/extensions/core/**`, followed by a redeploy. |

Consequence for scoping: **acceptance clause 1 is already satisfied at the starting commit**, so
this task's real deliverable is clause 2 — that a *future* ceiling move, written in the chosen
style, keeps it at 0. Nothing in this plan scrubs existing ledger text.

### Research Integration

- The recurrence mechanism is mechanical, not merely cultural: the write-time guard
  (`validate-no-task-references.sh`) is registered with `"matcher": "Write|Edit"` only, and
  appending a clause to a ~10 KB single-line JSON string is naturally done via a Bash-tool
  `jq`/`sed`/`python` rewrite that the guard never sees. Gate 4 is therefore the only backstop,
  and it fires after the commit. Phase 1 turns this into a reason to mandate the `Edit` tool for
  this file (which *does* trip the guard) as part of the written convention.
- Option (a) is rejected on the taxonomy's own terms: the ledger is hand-appended, never
  wholesale-regenerated, so `.memory/**`'s "a marker cannot survive here" rationale does not
  transfer, and it is live non-illustrative deliverable prose, so none of the five
  marker-bearing categories fit either.
- All three ledger fields share one shape (`files["skills/skill-orchestrate/SKILL.md"].derivation`,
  `files["commands/orchestrate.md"].derivation`, `eager_load.note`), so the convention is stated
  once, at the file level, covering all three rather than one of them.
- Independent precedent found at plan time, not in the research report:
  `agent-system/extensions/core/scripts/tests/known-failures.txt`'s own header already states
  this exact convention for its own `owner` field ("owner is a durable anchor (never a bare task
  number -- this file lives under `agent-system/extensions/**`, not `specs/**`...)"). Phase 1's
  wording follows that in-repo model rather than inventing a new one.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so ROADMAP.md was
not consulted and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Adopt and *record* option (b): derivation/note ledger entries cite a date plus a short
  descriptive decision name, never a bare task number.
- Put the instruction where a future ceiling-mover actually reads it: in the config's own
  `_comment`, and in Gate 20's over-ceiling remediation line that sends them there.
- Leave both acceptance clauses demonstrably satisfied: Gate 4 at 0 repo-wide, and a
  hypothetical new ledger entry written in the adopted style measured at 0 matches against the
  live `TASK_PATTERN`/`PHASE_PATTERN`.
- Redeploy so the deployed `.claude/` mirror matches the source store.

**Non-Goals**:
- **No scrub of existing ledger text.** All three fields are already clean; rewriting 10+ KB of
  historical commentary for a convention it already satisfies is unforced transcription risk with
  zero lint benefit.
- **No new Exemption Taxonomy category** and no change to `task-reference-exemptions.md`,
  `scripts/lib/task-reference-patterns.sh`, `check-task-references.sh`, or
  `hooks/validate-no-task-references.sh`. Option (a) is rejected, so the mechanical rule stays
  exactly as it is.
- **No broadening of `validate-no-task-references.sh`'s `Write|Edit` matcher** to cover Bash-tool
  mutations. That is a genuinely cross-cutting change affecting every deliverable file in the
  repo; it is a separate decision, not this task's.
- **No worked ledger example added to `task-reference-exemptions.md`.** The research flagged this
  as a low-cost opportunity, and it is declined deliberately: that document's job is to enumerate
  *exemptions*, and this task's outcome is that no exemption exists for this shape. The
  convention belongs where the editor reads it (the config and the gate), not in the exemption
  register.
- No change to any `ceiling_bytes`, `baseline_bytes`, `measured_bytes`, or `measured_at` value.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A `jq`/`sed` rewrite of the config reflows all 23 lines, producing a huge unrelated diff (and bypassing the write-time guard) | M | M | Phase 1 mandates the `Edit` tool against a verified-unique anchor; the plan names the anchor. See CLAUDE.md's "jq Rewrites Reflow Unrelated JSON Formatting". |
| The `_comment` edit breaks JSON validity, silently disabling Gate 20's `jq` reads | H | L | Phase 1 verifies with `jq -e . <file>` and re-runs `--only-gate 20`, which reads `ceiling_bytes`/`baseline_bytes` through `jq`. |
| The Gate 20 remediation-text edit perturbs `test-verify-deploy-context-budget.sh`'s assertions | M | L | The added text goes in `fail()`/`warn()`'s SECOND argument, which prints on its own indented line with no `[WARN]`/`[FAIL]` prefix and never enters `FINDINGS_LIST`; the suite asserts only the `[WARN] <path>` line count and that the FINDING text is digit-free. Phase 2 re-runs the suite baseline-relative anyway. |
| A future editor ignores the `_comment` instruction anyway and reintroduces a bare number via a Bash-tool rewrite | M | M | Accepted, bounded residual, exactly as the research concluded. Two legible instructions (config `_comment` + Gate 20 remediation line) replace zero; Gate 4 remains the backstop. Closing it structurally requires the out-of-scope hook-matcher change. |
| Eager-load headroom is thin (71,910 B of a 72,000 B baseline, 90 B spare) and a careless edit lands in an eagerly-loaded file | H | L | Neither touched file is in the eager set: `measure-eager-context.sh`'s four channels are parent_chain, claudemd, at_import, and `rules/*.md` — config JSON and scripts are not measured. Verified by reading the script's channel definitions; Gate 20 re-run in Phases 1 and 3 confirms the total is unmoved. |
| A sibling task's in-flight edits are misattributed to this task | M | M | Siblings 560 (whole-tree, 35 paths) and 629 (2 paths) are concurrent this cycle; neither declares either file this plan touches. Both target files were verified clean (`git status --porcelain` empty) at plan time. Re-read before editing; stage explicit file lists only; never `git-snapshot.sh` in reverting mode. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Record the derivation house style in the config's own `_comment` [COMPLETED]

**Goal**: The adopted option-(b) convention exists as a written instruction in the file a future
ceiling-mover is editing, covering all three ledger fields at once.

**Tasks**:
- [x] Re-run `bash .claude/scripts/check-task-references.sh` and confirm it still exits 0 with
      `0 occurrence(s)`. This confirms the no-scrub decision against live state rather than
      inheriting it from the report. *(completed: re-ran at dispatch 8, still PASS, 0 occurrence(s))*
- [x] Additionally confirm the three ledger fields directly:
      `source .claude/scripts/lib/task-reference-patterns.sh && grep -coE "$TASK_PATTERN" agent-system/extensions/core/context/config/orchestrator-context-budget.json`
      (and the same for `$PHASE_PATTERN`) — both must print `0`. If either is non-zero, STOP:
      the no-scrub premise has changed and the phase needs re-scoping before any edit.
      *(completed: both printed 0)*
- [x] Re-read `agent-system/extensions/core/context/config/orchestrator-context-budget.json`
      immediately before editing (concurrent siblings are live on this tree). *(completed)*
- [x] Append a house-style sentence to the END of the top-level `_comment` string, **using the
      `Edit` tool** with the verified-unique anchor `may be refreshed freely.` (confirmed to
      occur exactly once in the file at plan time). Do NOT use `jq`, `sed`, or a whole-file
      `python` rewrite: `jq` reflows all 23 lines, and only `Write`/`Edit` trip the
      `validate-no-task-references.sh` write-time guard — which is a feature here, since it
      validates the new text as it lands. *(completed via Edit tool against the named anchor)*
- [x] The sentence must state, at minimum: (i) that every `files.*.derivation` and
      `eager_load.note` entry is append-only dated commentary; (ii) that a new entry cites the
      causing record by date plus a short descriptive decision name — the de facto style every
      entry since the 2026-11-15 scrub already uses — and never a bare task number; (iii) why
      (task numbers are renumbered during vault operations and are meaningless to a future
      reader, including a maintainer of a different repository this system deploys into) and
      that this file is deliverable prose under `agent-system/extensions/**`, not an exempt
      `specs/**` artifact, so `check-task-references.sh` (Gate 4) fires on it; (iv) that a new
      entry is appended with the `Edit` tool, not a `jq`/`sed` rewrite. Model the wording on
      `agent-system/extensions/core/scripts/tests/known-failures.txt`'s own header, which
      already states this convention for its `owner` field. *(completed: all four points covered)*
- [x] Before committing, pipe the exact sentence as written through both live patterns and
      confirm zero matches (no file write needed):
      `printf '%s\n' "<the sentence>" | grep -coE "$TASK_PATTERN"` and the same for
      `$PHASE_PATTERN`. A draft of this wording was measured at plan time and returned `0`/`0`.
      *(completed: measured 0/0 on the exact landed sentence, both pre- and post-edit)*
- [x] Confirm JSON validity: `jq -e . agent-system/extensions/core/context/config/orchestrator-context-budget.json >/dev/null`. *(completed: valid)*
- [x] Confirm the file still has 23 lines (`wc -l`) — a changed line count means a reflow
      happened and the edit must be redone with `Edit`. *(completed: still 23 lines)*
- [x] Commit the single source-store file with an explicit one-file pathspec (never `git add -A`
      or a directory pathspec; `.claude/` is gitignored so the deployed mirror is never staged).
      *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/config/orchestrator-context-budget.json` is the covering check — the selector's output for this path, run at plan time over this phase's whole `Files to modify` set, is exactly the single suite `test-verify-deploy-context-budget.sh`, and the edit changes only a comment string in a config the gate reads through `jq` key lookups.

**Scope Hypothesis**: all three ledger fields are currently free of task-number citations (so no
scrub is in scope) and the `_comment` anchor `may be refreshed freely.` is unique — both measured
at starting commit `97126623a` (`check-task-references.sh` PASS / 0 occurrences; `grep -c` on the
anchor returned 1). The implementer confirms both with the first two tasks above before editing,
and re-scopes rather than proceeding if either has changed.

**Files to modify**:
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - append the
  house-style sentence to the top-level `_comment`; no other field touched.

**Verification**:
- `jq -e .` on the edited file succeeds and `wc -l` still reports 23 lines.
- `bash .claude/scripts/check-task-references.sh` exits 0 with `0 occurrence(s)`.
- `printf` of the new sentence through `$TASK_PATTERN` and `$PHASE_PATTERN` yields `0` and `0`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/config/orchestrator-context-budget.json`
  reports no NEW failure relative to the baseline recorded below.
- Baseline-relative criterion (`test-verify-deploy-context-budget.sh` is NOT green at the
  starting commit): measured at `97126623a`, the suite reports **14 passed, 1 failed**, the one
  failure being `baseline fixture is not clean (rc=1, gate20 finding lines=0)` — a rostered
  known failure (`agent-system/extensions/core/scripts/tests/known-failures.txt`, category
  `real-defect`, caused by two Gate 24 `/ide has no definition file` findings owned elsewhere).
  Pass condition: that same single assertion remains the ONLY failing one; any additional
  failing assertion is a new regression owned by this phase.

---

### Phase 2: Point Gate 20's over-ceiling remediation at that convention [COMPLETED]

**Goal**: An editor who arrives at a ceiling move the normal way — Gate 20 failing — is told the
ledger convention at that moment, instead of having to notice the `_comment` on their own. This
is the one mitigation for the residual risk the research named (editor does not read the
`_comment`) that does not require the out-of-scope hook-matcher change.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/verify-deploy.sh` around Gate 20's
      per-file-ceiling sub-check (sub-check C, the `actual_bytes -gt ceiling` branch). *(completed)*
- [x] Extend the SECOND argument of both the `fail` (hard-mode) and `warn` (warn-mode) calls in
      that branch with a pointer of the shape: `-- when recording this ceiling move in the
      config's derivation ledger for $rel_path, follow the house style in its own _comment: a
      date plus a short descriptive decision name, never a bare task number`. Keep each call's
      existing text (`ORCHESTRATOR_BUDGET_GATE_MODE=hard` / the warn-mode promotion note) intact
      at the front of the string. *(completed, exact pointer text landed)*
- [x] Leave the FIRST and THIRD arguments of both calls byte-identical. The third argument is
      the normalized `--findings` text, which the suite asserts is digit-free and emitted exactly
      once per file; the first is the `[FAIL]`/`[WARN]`-prefixed line whose per-file count the
      suite also asserts. *(completed: only the second argument was touched)*
- [x] Add no digits and no task number to the new text; confirm with
      `bash .claude/scripts/check-task-references.sh`. *(completed: 0 occurrences, 0/0 pattern matches)*
- [x] Commit the single source-store file with an explicit one-file pathspec. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the edit is confined to two string literals inside one script with no
signature or control-flow change, and
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-deploy.sh`
is the covering check — it runs every suite the selector resolves for this phase's whole `Files
to modify` set, which when measured at plan time was the full 37-suite set this script maps to
(test-batch-gate-pending-marker.sh, test-check-task-references.sh, test-claude-refresh-matcher.sh,
test-deploy-baseline-lib.sh, test-deploy-orphans.sh, test-deploy-verify-overlap.sh,
test-deploy-verify-wiring.sh, test-gate3-strict-equivalence.sh,
test-gate8-expected-new-distinction.sh, test-gate8-suite-selection.sh,
test-gate-cache-equivalence.sh, test-gate-cache-lib.sh, test-gate-contention-tagging.sh,
test-gate-lock.sh, test-gate-out-self-attribution.sh, test-gate-registry-resolution.sh,
test-gate-slow-bucket-split.sh, test-lint-branch-gated-sections.sh,
test-lint-hook-registration-paths.sh, test-lint-json-channel-discipline.sh,
test-lint-shellcheck-parallel.sh, test-lint-task-lookup-adoption.sh,
test-lint-unit-integration-boundary.sh, test-lint-verdict-extraction-anchoring.sh,
test-measure-gate-costs.sh, test-option-render.sh, test-orchestrate-batch-gate.sh,
test-orchestrate-build-dispatch.sh, test-orchestrate-cycle-plan.sh,
test-run-all-failure-reporting.sh, test-run-all-parallel.sh, test-run-all-selection.sh,
test-slice-series.sh, test-validate-artifact.sh, test-verify-deploy-context-budget.sh,
test-verify-deploy-gate-selection-crash-net.sh, test-verify-deploy-gate-selection.sh), of which
`test-verify-deploy-context-budget.sh` holds the only assertions this edit could plausibly move
(the per-file `[WARN] <path>` line counts and the digit-free FINDING checks).

**Files to modify**:
- `agent-system/extensions/core/scripts/verify-deploy.sh` - Gate 20 sub-check C only: extend the
  remediation (second) argument of the over-ceiling `fail` and `warn` calls.

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 20 "$(pwd)"` passes. Baseline recorded at
  `97126623a`: **PASS, 4 checks, 0 failures** (eager load 71,910 B / baseline 72,000 B;
  `commands/orchestrate.md` 21,684 B / 22,000 B; `skills/skill-orchestrate/SKILL.md` 27,445 B /
  27,500 B), so an absolute PASS criterion is legitimate for this gate.
- `bash agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh` remains
  baseline-relative at the same measured baseline as Phase 1 (14 passed / 1 failed, the failure
  being exactly the rostered `baseline fixture is not clean` assertion); no additional failing
  assertion.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-deploy.sh`
  reports no NEW failure relative to `known-failures.txt`'s roster. Any failure it reports in a
  suite unrelated to Gate 20 is cross-checked against `git status` and the dispatch's Territory
  block before being attributed to this phase — concurrent sibling 560 is live on this tree with
  a whole-tree scope.
- `bash .claude/scripts/lint/lint-shellcheck.sh --verbose agent-system/extensions/core/scripts/verify-deploy.sh`
  (or Gate 22 via `--only-gate 22`) reports no new finding against the file.
- `bash .claude/scripts/check-task-references.sh` exits 0.

---

### Phase 3: Redeploy and prove the recurrence is closed [COMPLETED]

**Goal**: The deployed `.claude/` tree carries both edits, and both acceptance clauses are
demonstrated post-change rather than inherited from the research report.

**Tasks**:
- [x] Redeploy the source store: `bash .claude/scripts/deploy-headless.sh` (default
      non-destructive resync; never `--wipe`). This regenerates the whole deployed tree, hence
      the `__WHOLE_TREE__` declaration below. *(completed: RESULT=landed_verify_clean, 42 checks, 0 failures)*
- [x] Confirm propagation: `diff agent-system/extensions/core/context/config/orchestrator-context-budget.json .claude/context/config/orchestrator-context-budget.json`
      and the same for `scripts/verify-deploy.sh` — both must be byte-identical. *(completed: both diffs empty)*
- [x] **Acceptance clause 1**: `bash .claude/scripts/check-task-references.sh` exits 0 with
      `0 occurrence(s)` repo-wide. *(completed: PASS, 0 occurrence(s))*
- [x] **Acceptance clause 2** (the clause this task actually exists for): compose a hypothetical
      NEW dated ledger entry in the adopted style — a date, a short descriptive decision name for
      the causing record, the byte figures, the compaction passes, and the reviewed new ceiling —
      and measure it:
      `source .claude/scripts/lib/task-reference-patterns.sh; printf '%s\n' "<entry>" | grep -coE "$TASK_PATTERN"` and the same for `$PHASE_PATTERN`. Both must print `0`.
      Then run a **negative control** on the same harness — the same entry with the descriptive
      name replaced by a bare `task <digits>` citation — and confirm it prints a non-zero count,
      proving the measurement has power rather than silently matching nothing. Use `printf`
      pipelines only; write neither variant to a file inside the repo. *(completed: compliant entry 0/0; negative control with bare "task 632" citation measured 1/0, proving power)*
- [x] Record both measurements verbatim in the implementation summary: a clause-2 claim is only
      as good as the run that produced it. *(completed, recorded in the summary)*
- [x] `bash .claude/scripts/verify-deploy.sh --only-gate 20 "$(pwd)"` passes (gate 20 reads the
      edited config through `jq`, so this is the direct post-deploy sanity check). *(completed: PASS, 4 checks, 0 failures)*
- [x] Scoped touched-path discharge for this phase:
      `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/config/orchestrator-context-budget.json agent-system/extensions/core/scripts/verify-deploy.sh`
      — explicit paths, never the no-argument form (which would sweep concurrent siblings' edits
      on this shared tree). *(completed, via the batch-gate-deferral directive's --task-dir form: 34 passed, 3 failed -- 1 rostered EXPECTED (test-gate-cache-equivalence.sh) plus 2 pre-existing NEW failures (test-gate-slow-bucket-split.sh, test-lint-unit-integration-boundary.sh) already cross-checked and attributed to standing, unrelated structural gaps in Phase 2's handoff/issue log, not this task's edits. test-verify-deploy-context-budget.sh itself: fully green.)*
- [x] Record explicitly, in the handoff and summary, that the COMPLETE gate set is deferred to
      the orchestration close (Move 4 / the once-per-invocation batch gate stage), not run
      independently by this phase. *(completed, recorded below and in the summary)*
- [x] Commit the final state (source-store paths only; the deployed tree is gitignored and is
      never staged). *(completed)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree; the
  reserved sentinel declares that whole-tree claim so the batch admitter can serialize this
  against another whole-tree-regenerating task (concurrent sibling 560 declares the same
  sentinel this cycle). No real file is edited in this phase.

**Verification**:
- `deploy-headless.sh` completes without error and its inline verification reports no NEW failure
  relative to `known-failures.txt`'s roster. It is NOT read as a full-battery discharge: it is
  the deploy mechanism's own check.
- Both `diff`s (config and `verify-deploy.sh`, source vs. deployed) produce no output.
- `check-task-references.sh` exits 0 repo-wide (acceptance clause 1).
- The hypothetical compliant entry measures `0`/`0` against `$TASK_PATTERN`/`$PHASE_PATTERN`, and
  the bare-number negative control measures non-zero (acceptance clause 2, with its power
  demonstrated).
- `verify-deploy.sh --only-gate 20 "$(pwd)"` passes, with eager-load total still within the
  72,000 B baseline (71,910 B at the starting commit; neither touched file is in any of
  `measure-eager-context.sh`'s four eager channels, so this figure is expected unmoved).
- `verify-touched.sh` over this task's two source-store paths reports no NEW failure relative to
  the roster.
- The complete gate set is explicitly deferred to the orchestration close under `/orchestrate`;
  this phase does not invoke the full battery itself. On a standalone, non-orchestrated run with
  no close to defer to, run `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [ ] `check-task-references.sh` exits 0 repo-wide (acceptance clause 1).
- [ ] A hypothetical new ledger entry in the adopted style measures 0 matches against both live
      patterns, and a bare-task-number control measures non-zero (acceptance clause 2).
- [ ] `jq -e .` valid and line count unchanged (23) for the edited config.
- [ ] `--only-gate 20` passes; eager-load total within the 72,000 B baseline.
- [ ] `test-verify-deploy-context-budget.sh` shows no failing assertion beyond the one rostered
      in `known-failures.txt` (baseline: 14 passed / 1 failed at `97126623a`).
- [ ] Gate 22 / `lint-shellcheck.sh` clean on `verify-deploy.sh`.
- [ ] Source store and deployed mirror byte-identical for both touched files.

## Artifacts & Outputs

- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — `_comment`
  carries the written derivation/note house style.
- `agent-system/extensions/core/scripts/verify-deploy.sh` — Gate 20's over-ceiling remediation
  line points an editor at that house style.
- Regenerated `.claude/` deploy tree (gitignored, not committed).
- Implementation summary recording both acceptance measurements verbatim, the adopted decision
  (option (b)) and the explicit rejection of option (a).

## Rollback/Contingency

Both edits are additive and confined to two files, each committed separately, so reverting is a
per-file `git revert`/`git checkout <sha>^ -- <path>` of the relevant commit followed by a
`deploy-headless.sh` resync. No ceiling, baseline, or measured value is touched, so no Gate 20
threshold can be left in a half-moved state. If `jq -e .` fails after the Phase 1 edit, restore
the file from HEAD (`git checkout HEAD -- <path>`, safe here because the file is otherwise clean)
and redo the edit with the `Edit` tool against the named unique anchor. If the Phase 2 edit
perturbs `test-verify-deploy-context-budget.sh` in any way, revert Phase 2 alone — Phase 1 is
independently sufficient for both acceptance clauses, and the Gate 20 pointer is an additive
mitigation, not a requirement of the acceptance criterion.
