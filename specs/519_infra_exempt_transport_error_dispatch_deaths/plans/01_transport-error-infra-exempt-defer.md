# Implementation Plan: Task #519

- **Task**: 519 - Infra exempt transport error dispatch deaths
- **Status**: [IMPLEMENTING]
- **Effort**: 2.75 hours
- **Dependencies**: None (unordered file-territory overlap with open tasks 501, 472, 476, 448 on
  `orchestrate-cycle-postflight.sh` and its suite — admission-ordered, not blocking)
- **Research Inputs**: specs/519_infra_exempt_transport_error_dispatch_deaths/reports/01_transport-error-infra-exemption.md
- **Artifacts**: plans/01_transport-error-infra-exempt-defer.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md,
  source-store-deploy-boundary.md, no-task-references-in-deliverables.md,
  no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The infra-exemption in `orchestrate-cycle-postflight.sh`'s WORK (d) branch requires
`transport_error=true AND meta_touched=false`. Because every agent's Stage 0 contract writes
`.return-meta.json` with `status: "in_progress"` as its first action, `meta_touched` is `true` for
essentially every real transport death, so the exemption is unreachable for exactly the measured
failure mode. This plan widens that condition by **addition** — one new disjunct, computed inside
the RECOVERY_DECLINED arm where every discriminator is already measured — adds three regression
fixtures to the existing suite, and narrows the documentation paragraph that records the old
tradeoff. The agent side is deliberately untouched (research established it is not viable as
stated).

### Research Integration

Findings carried directly into this plan:

- The exact edit site is `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:1214`
  (re-verified live at this plan's authoring time, text unchanged from the report).
- `decline_reason` is computed at ~line 1022, structurally **before** the edit site, so it is in
  scope there. `rd_stall_corroborated` / `rd_strand_corroborated` / `rd_stall_commit_count` /
  `rd_strand_verdict` are assigned **only inside** the `case "$decline_reason" in
  STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH)` arm (~lines 1090-1117), which
  is itself nested inside `if [ ! -f "$handoff_file" ]` + `if [ "$handoff_expected" = "true" ]`.
- **The script runs `set -uo pipefail` (line 277).** Referencing any `rd_*` variable at line 1214
  on a path where that arm did not run is therefore a hard unbound-variable failure, not a
  silently-false read. This is the single most important implementation constraint in this plan and
  is why Phase 1 introduces one pre-initialized boolean rather than reading `rd_*` directly.
- `infra_exempt_cycle=true` maps to `verdict="defer"` in the verdict-resolution `elif` chain
  (~line 2044), reached only when `have_outcome != true` — confirmed live.
- The handoff-staleness gate (~lines 666-693) and the `dispatch_seq`-mismatch gate fire in a
  structurally separate branch, reachable only when `-f "$handoff_file"` is true.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch's two extracted trigger-class lines were each checked against live state, not
assumed:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED unchanged.
   `.claude-extensions.json` resolves `extensions.core.source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and all five candidate edit targets
   exist there on disk (`scripts/orchestrate-cycle-postflight.sh`,
   `scripts/orchestrate-recover-outcome.sh`, `scripts/tests/test-orchestrate-cycle-postflight.sh`,
   `context/patterns/infra-failure-discrimination.md`,
   `context/patterns/system-defect-discrimination.md`).
2. **"Any exemption must key on real transport-error evidence, never on `status=in_progress`
   alone"** — CONFIRMED still binding and satisfiable. The live condition at line 1214 retains
   `transport_error` as an outer `AND` term; this plan's Phase 1 change keeps it as the outer
   `AND` term and adds the new disjunct only inside the second operand. Phase 2 fixture (2) pins
   this mechanically.

Additional figures re-measured at this plan's authoring time rather than inherited:

- **Baseline, measured at starting commit `3623fc246`**: a full run of
  `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` reports
  **389 passed, 0 failed** — the suite is GREEN at the starting commit. Absolute (not
  baseline-relative) verification criteria are therefore permitted for this suite throughout.
- The report cites the existing corroborated-infra-failure fixture at "~line 2199"; it is live at
  lines ~2196-2228 (fixture number 706, `--transport-error true` with no `.return-meta.json` at
  all). Confirmed as the correct template for Phase 2.
- Gate 20's per-file context-budget ceilings cover only `skills/skill-orchestrate/SKILL.md`
  (27500 B) and `commands/orchestrate.md` (22000 B). Neither doc this plan edits is under a
  ceiling, so Phase 3's prose additions cannot trip a budget gate.
- No `project/**` context-index entry carries `plan-authoring` in its keywords for
  `task_type: meta` (only two `lean4`-scoped entries exist). Zero hits — the expected case.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` is set; no roadmap
consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Make the conjunction `transport_error=true` + declined recovery on `status=in_progress` + no
  record-time stall/strand corroboration + genuinely absent handoff resolve to an **uncharged,
  infra-exempt cycle with `verdict=defer`** instead of a charged work cycle with `verdict=failed`.
- Keep every presently-exempt case exempt (widening by addition, never replacement).
- Pin the Hard Constraint #2 boundary mechanically: `status=in_progress` with
  `transport_error=false` must still be charged and still report `failed`.
- Pin the "do not override the resume-and-finish remedy" boundary: a corroborated stall must keep
  its existing `verdict=failed` + `stall_suspected` reprompt routing.
- Record the resolution in the two context files that currently describe only the two older
  recoverable-failure kinds.
- Land the change in the deployed tree via an explicit redeploy.

**Non-Goals**:
- Any agent-side change (`planner-agent.md` Stage 0, incremental handoff writes). Research
  established this is not viable as stated and is redundant with the signal the fix keys on.
- Any change to the handoff-staleness gate or the `dispatch_seq`-mismatch gate.
- Any change to `stall_suspected` / `stranded_suspected` trigger expressions, to
  `orchestrate-recover-outcome.sh`'s reason vocabulary, or to the
  `infra_exempt_cycle -> verdict=defer` mapping.
- Changing `MAX_INFRA_FAILURES` or the `infra_failures` counter semantics.
- Adding prevention infrastructure (a `SubagentStop`-level terminal-write enforcement), which the
  closed `enforce_planner_agent_terminal_write` record explicitly left unfunded for its own task.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Referencing an `rd_*` variable at line 1214 on a path where the RECOVERY_DECLINED arm never ran aborts the script under `set -u` | H | H if implemented naively | Phase 1 introduces ONE new boolean, initialized `false` at a point that structurally dominates line 1214, and set `true` only inside that arm. No `rd_*` variable is read at line 1214 and no `${var:-default}` papering-over is used. |
| The new disjunct reaches a present-but-stale handoff and so weakens the staleness gate | H | L | The new boolean is set only inside `if [ ! -f "$handoff_file" ]`, so handoff absence is a structural precondition, not a re-checked one. Phase 1 verification greps the nesting explicitly. |
| The existing `INFRA FAILURE ... no subagent footprint` stderr line becomes factually wrong on the new path (a footprint — the Stage 0 write — demonstrably exists) | M | H if unaddressed | Phase 1 requires a branch-specific narration naming the new signature instead of reusing the no-footprint wording. |
| The new path increments the same `infra_failures` counter against `MAX_INFRA_FAILURES=3`, so three transport deaths in one run still halt | L | M | Accepted and unchanged: that cap is the deliberate loophole guard and is explicitly out of scope. Phase 3 records this so a future reader does not read the exemption as unbounded. |
| `transport_error` is a narrated LLM judgment and could be mis-set `true` | M | L | Pre-existing and orthogonal — it already governs today's exemption. The new disjunct adds one further guard (no stall/strand corroboration) beyond what today's exemption requires, narrowing rather than widening exposure. |
| A sibling task commits to `orchestrate-cycle-postflight.sh` or its suite mid-phase (501, 472, 476, 448 declare overlapping scope; 514/520/574/613 are dispatched this same cycle) | M | M | Re-read each file immediately before editing; stage only this task's own hunks with an explicit file list; never `git-snapshot.sh` in its reverting default mode; treat an out-of-scope failure as possibly a sibling's in-flight edit and report rather than "fix" it. |
| The suite's own source-store byte-identity invariant fails because an edit was made while the suite was running | M | L | Make all edits to a file before running the suite that copies it; never edit during a run. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Widen the infra-exemption with one measured disjunct [COMPLETED]

**Goal**: `orchestrate-cycle-postflight.sh` treats a transport-killed, work-intact,
handoff-absent dispatch whose `.return-meta.json` declined on `STATUS_IN_PROGRESS` as
infra-exempt, without reading any variable that may be unbound and without touching the
handoff-present branch.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` lines *(completed)*
      ~985-1245 immediately before editing (a sibling may have changed them this cycle).
- [x] Initialize a new boolean `rd_transport_recoverable=false` inside the WORK (d) `else` branch *(completed)*
      at a point that **structurally dominates** line 1214 — immediately after the existing
      `decline_reason=$(...)` assignment (~line 1022) is the correct site, since that line is
      already outside every `if [ ! -f "$handoff_file" ]` / `handoff_expected` nesting.
- [x] Inside the `STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH)` case arm, *(completed)*
      after the `rd_stall_corroborated` / `rd_strand_corroborated` computations and their
      three-branch `recovery_declined_detail` append (i.e. after ~line 1130), set
      `rd_transport_recoverable=true` under exactly this conjunction:
      `[ "$decline_reason" = "STATUS_IN_PROGRESS" ]` AND
      `[ "$rd_stall_corroborated" != "true" ]` AND `[ "$rd_strand_corroborated" != "true" ]`.
      Reaching that point already implies handoff-absent, `handoff_expected=true`, and
      `have_outcome != true` by construction — do NOT re-check them, and do NOT widen the arm's
      own `case` pattern list.
- [x] Change line 1214's condition from *(completed)*
      `[ "${transport_error:-false}" = "true" ] && [ "$meta_touched" = "false" ]` to
      `[ "${transport_error:-false}" = "true" ] && { [ "$meta_touched" = "false" ] || [ "$rd_transport_recoverable" = "true" ]; }`.
      `transport_error` stays the outer `AND` term; the `meta_touched=false` arm is kept verbatim
      as the other side of the new `OR`.
- [x] Split the exemption branch's stderr narration into two messages. Keep the existing *(completed)*
      `INFRA FAILURE ${infra_failures} — Agent tool transport/API failure with no subagent
      footprint. Not charged against the cycle budget.` wording verbatim for the
      `meta_touched=false` arm. Emit a distinct line for the new arm that names its actual
      signature (transport failure after the agent's early-metadata write landed; no commit inside
      the dispatch window and no stranded heartbeat; nothing to resume, so a fresh dispatch at the
      same `dispatch_seq` trivially re-does the lost work) and says it is not charged against the
      cycle budget. Do NOT claim "no subagent footprint" on the new arm.
- [x] Update the `else` branch's `Missing handoff charged as a genuine work cycle (...)` message to *(completed)*
      additionally report `rd_transport_recoverable`, so a charged cycle's own narration says which
      of the two disjuncts failed.
- [x] Add a comment block at the edited condition recording: that this is a widening by addition; *(completed)*
      that `rd_transport_recoverable` is pre-initialized specifically because `set -u` makes a bare
      `rd_*` read at this line a hard failure; that handoff-absence and `handoff_expected=true` are
      structural preconditions of the new boolean rather than re-checked ones; and that neither
      canonical signal's trigger expression (`stall_suspected`, `stranded_suspected`) is widened —
      this block adds a reader, mirroring the existing `rd_*` block's own DELIBERATE NON-WIDENING
      note.
- [x] Record any deviation, blocker, or unusually smooth result via `issue-record.sh` as it arises. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
is the only suite that exercises this file's branch logic and it covers both the exemption branch
and the verdict chain; it was measured 389 passed / 0 failed at starting commit `3623fc246`, so a
non-green result is attributable to this edit.

**Scope Hypothesis**: this phase is hypothesized to be a four-site edit in one file (one variable
initialization, one assignment inside the existing case arm, one condition rewrite, one stderr
branch split) with no change to any other script. The implementer confirms it by checking that
`git diff --stat` after the phase names exactly
`agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` and no other path; if a
second file turns out to need editing, record it via `issue-record.sh` and state it in the handoff
rather than silently absorbing it.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - new
  `rd_transport_recoverable` boolean, widened exemption condition, split exemption narration,
  enriched charged-cycle narration, explanatory comment block

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` exits 0.
- `grep -n 'rd_transport_recoverable' agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
  shows the initialization at a line number **lower** than both the assignment site and the
  condition site (the dominance check, read directly from the line numbers).
- `grep -n 'transport_error' ... | grep 1214`-equivalent read confirms `transport_error` is still
  the outer `AND` term and `meta_touched = false` is still present as a disjunct.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` reports
  **0 failed** (absolute criterion: the suite was measured green at starting commit `3623fc246`).
  The pass count may legitimately stay 389 at this phase — Phase 2 is what raises it.

---

### Phase 2: Pin the new behavior and both boundaries with three fixtures [COMPLETED]

**Goal**: the suite distinguishes the newly-exempt case from the two cases that must stay charged,
so a future edit cannot silently re-break or over-widen the exemption.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` *(completed)*
      lines ~2196-2240 immediately before editing, and re-read the fixture-numbering convention in
      its header (synthetic "candidate #N", never "task N").
- [x] Add fixture (1) — the newly-exempt shape, modelled on the existing fixture 706 block but with *(completed)*
      a **present, in-window** `.return-meta.json` carrying `{"status": "in_progress"}` and a
      matching `dispatch_seq`, no handoff, `--transport-error true`, `--phase plan`, no commit
      inside the dispatch window. Assert `.infra_exempt_cycle == "true"`, `.verdict == "defer"`,
      and `.halt == "false"`.
- [x] Add fixture (2) — the Hard Constraint #2 regression pin: byte-identical to fixture (1) except *(completed)*
      `--transport-error` is omitted (or passed `false`). Assert `.infra_exempt_cycle == "false"`
      and `.verdict == "failed"`.
- [x] Add fixture (3) — the resume-and-finish boundary pin: fixture (1)'s shape plus a real commit *(completed)*
      touching the fixture task directory landed inside the dispatch window, so
      `rd_stall_corroborated` computes `true`. Assert `.infra_exempt_cycle == "false"`,
      `.verdict == "failed"`, and that `.stall_suspected == "true"` so the separate reprompt relay
      stays eligible.
- [x] Use distinct synthetic fixture numbers not already present in the suite (check with *(completed)*
      `grep -o 'specs/[0-9]\+_candidate' | sort -u` before choosing).
- [x] Make every edit to the suite file before running it — the suite asserts the real source-store *(completed)*
      `orchestrate-cycle-postflight.sh` is byte-identical before and after its own run, and editing
      during a run is the one way to trip that invariant spuriously.
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the fixtures live in, and are run by, the one suite that covers the edited
script; nothing outside that suite reads either file.

**Scope Hypothesis**: three new fixture blocks in one file, hypothesized to raise the suite's
reported pass count from 389 to roughly 396-398 (each fixture contributes 2-3 assertions) with 0
failures. The implementer confirms by reading the suite's own `Results: N passed, M failed` line
rather than predicting it; a count outside that band with 0 failures is fine and merely means the
assertion split differed, but 0 failed is the binding part.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - three new
  fixture blocks covering the newly-exempt case and the two boundary cases

**Verification**:
- `bash -n agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
  exits 0.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` reports
  **0 failed** and a pass count **greater than 389** (absolute criteria: the suite was measured
  389 passed / 0 failed at starting commit `3623fc246`).
- The run's output contains a PASS line for each of the three new fixtures, named so that each is
  individually identifiable in the log.
- Deliberate negative check: temporarily reverting Phase 1's condition change makes fixture (1)
  FAIL while fixtures (2) and (3) still pass — confirming fixture (1) actually tests the new code
  rather than passing vacuously. Restore the change immediately afterward and re-run to green
  before committing.

---

### Phase 3: Narrow the recorded tradeoff and register the third failure kind [COMPLETED]

**Goal**: the two context files that currently describe only the abandoned-wrap-up and
heartbeat-strand kinds reflect the implemented behavior, and the paragraph asserting the now-refuted
premise is narrowed to the sub-cases the fix does not cover.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` *(completed)*
      lines ~60-80 immediately before editing.
- [x] Narrow the **Accepted residual false-negative** paragraph (lines ~68-71) rather than deleting *(completed)*
      it: the conservative rationale still holds for every `decline_reason` other than
      `STATUS_IN_PROGRESS`, for a present-but-stale or `dispatch_seq`-mismatched handoff, and for
      the corroborated-work sub-case. State plainly which conjunction is now exempt and which
      remain charged. Write it as the current design, with no narration of what the paragraph used
      to say — `rules/no-record-versioning-in-deliverables.md` forbids "previously" / "no longer" /
      "superseded" framing in anything landing under `agent-system/**`.
- [x] In the same file, state that the exemption is bounded by the unchanged `infra_failures` *(completed)*
      counter and its `MAX_INFRA_FAILURES=3` cap, so the new path is not an unbounded escape.
- [x] Add a short registry entry for the third recoverable-failure kind to *(completed)*
      `agent-system/extensions/core/context/patterns/system-defect-discrimination.md`, alongside
      the existing two kinds, naming its signature (`transport_error=true` +
      `decline_reason=STATUS_IN_PROGRESS` + handoff absent + no stall/strand corroboration), its
      remedy (a fresh dispatch at the same `dispatch_seq`; nothing to resume), and the fact that it
      resolves to an uncharged `verdict=defer`. Match the surrounding entries' heading depth and
      prose register rather than inventing a new section shape.
- [x] Use no task numbers in either file (`rules/no-task-references-in-deliverables.md`); cite the *(completed)*
      script, the condition, and the signal names as the durable anchors.
- [x] Record issues/wins via `issue-record.sh` as they arise. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: both edits are prose in non-eager-loaded context files that no suite
asserts on, and neither file is under a gate-20 per-file context-budget ceiling (the config names
only `skills/skill-orchestrate/SKILL.md` and `commands/orchestrate.md`), so no cheaper-than-prose
check exists and no mechanical check covers the content.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` - narrowed
  accepted-false-negative paragraph; the counter-cap bound stated
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` - registry entry
  for the third recoverable-failure kind

**Verification**:
- `bash .claude/scripts/check-task-references.sh` reports no new finding attributable to either
  touched file.
- `grep -niE 'no longer|previously|formerly|supersed|used to|withdrawn|\(v[0-9]\)'` over both
  touched files returns no hit introduced by this phase.
- A read-back of each edited region confirms the narrowed paragraph names the still-charged
  sub-cases explicitly, and the registry entry's named signature matches the condition Phase 1
  actually implemented (compare the two side by side, not from memory).

---

### Phase 4: Redeploy and verify in the deployed tree [COMPLETED]

**Goal**: the source-store change is present in the deployed `.claude/` tree, and the touched-path
checks pass against what is actually deployed.

**Tasks**:
- [x] Confirm Phases 1-3 are committed and the working tree holds no uncommitted hunks of this *(completed)*
      task's own files.
- [x] Run `bash .claude/scripts/deploy-headless.sh` from the repository root (non-destructive *(completed)*
      resync; never `--wipe`). This regenerates the entire deployed tree, which is why
      `__WHOLE_TREE__` is declared below.
- [x] Confirm the widened condition and the new boolean are present in the **deployed** copy *(completed)*
      `.claude/scripts/orchestrate-cycle-postflight.sh`, not only in the source store — a
      source-store-only edit is not sufficient for any check whose subject resolves deploy-tree-first.
- [x] Run the postflight suite once more after the redeploy. *(completed)*
- [x] Record issues/wins via `issue-record.sh` as they arise, and attest explicitly in the handoff *(completed)*
      if there is genuinely nothing to record.

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `.claude/scripts/orchestrate-cycle-postflight.sh` - regenerated from the source store (read-back
  target only; never hand-edited)

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` exits 0, and its inline `verify-deploy.sh` call reports
  no new failure.
- `grep -c 'rd_transport_recoverable' .claude/scripts/orchestrate-cycle-postflight.sh` returns a
  non-zero count, and `diff <(sed -n '/rd_transport_recoverable/p' agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh) <(sed -n '/rd_transport_recoverable/p' .claude/scripts/orchestrate-cycle-postflight.sh)`
  is empty — the deployed copy carries the change.
- Scoped touched-path check: `bash .claude/scripts/tests/run-all.sh --only test-orchestrate-cycle-postflight.sh`
  reports 0 failures (the one suite covering every script path this task touched).
- The complete gate battery is **explicitly deferred to the orchestration close** (Move 4), which
  owes it once per `/orchestrate` invocation. This phase does not invoke the full battery itself
  and does not treat its scoped check as a substitute for that obligation.

---

## Testing & Validation

- [x] `test-orchestrate-cycle-postflight.sh` reports 0 failed, with a pass count above the measured *(verified)*
      389 baseline at starting commit `3623fc246`.
- [x] Fixture (1) fails when Phase 1's condition change is temporarily reverted (the *(verified)*
      non-vacuousness check), and passes with it in place.
- [x] Fixture (2) confirms `status=in_progress` without `transport_error` is still charged and still *(verified)*
      reports `failed` (Hard Constraint #2).
- [x] Fixture (3) confirms a corroborated stall keeps `verdict=failed` and `stall_suspected=true`. *(verified)*
- [x] No fixture asserts anything about the handoff-present branch, and `grep` confirms no edit *(verified)*
      landed inside it (Hard Constraint #1).
- [x] `bash -n` passes for both edited shell files. *(verified)*
- [x] `check-task-references.sh` and the record-versioning grep report no new finding in either *(verified)*
      edited markdown file.
- [x] The deployed `.claude/scripts/orchestrate-cycle-postflight.sh` carries the change after *(verified)*
      redeploy.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (modified)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` (modified)
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` (modified)
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` (modified)
- Regenerated deployed `.claude/` tree
- `specs/519_infra_exempt_transport_error_dispatch_deaths/summaries/01_*-summary.md` (at completion)

## Rollback/Contingency

Each phase is a single-file, append-or-narrow edit committed on its own, so rollback is a targeted
`git revert` of that phase's commit followed by a redeploy — never a working-tree discard
(`rules/git-workflow.md`, "No Destructive Git on Uncommitted Work"). If Phase 1's condition change
turns out to interact badly with the verdict chain, reverting Phase 1 alone restores the current
behavior exactly, because the change is additive: the `meta_touched=false` disjunct and
`transport_error` outer term are preserved verbatim, so removing the new disjunct returns the
condition to its starting text. Phases 2 and 3 are independently revertible and carry no behavioral
risk of their own. If an ordinary defensive checkpoint is wanted before Phase 1, use
`bash .claude/scripts/git-snapshot.sh 519 --no-revert` — never the reverting default form, which
would discard concurrent siblings' in-flight work on this shared tree.
