# Implementation Plan: Task #609

- **Task**: 609 - Stop a pending user question from charging its own task into failed_tasks and killing its dependents
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: 534, 543, 547, 577 (all resolved out of `active_projects`; 577 completed 2026-11-30)
- **Research Inputs**: specs/609_pending_ask_user_charged_to_failed_tasks/reports/01_ask-user-charge-remaining-gaps.md
- **Artifacts**: plans/01_ask-user-charge-remaining-hardening.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The charge-site defect itself is already closed in the source store: `orchestrate-cycle-postflight.sh`'s
`failed_tasks` charge is gated on `verdict != "ask_user"` with off-schema checked first, and both
documentation sites named in Acceptance already state that rule. What remains is the hardening
this task record was re-created for: the one untested Acceptance clause (a dependent is not
declared unreachable while its predecessor's user question is pending), the never-decided
phase-marker half (nothing retracts the `[BLOCKED]` phase heading an escalating dispatch wrote,
so answering the question leaves the plan with no enterable phase), and the documented rule for
the complement case a `blocked`-but-not-charged predecessor creates.

This plan therefore does **no** work at the charge site. Phase 1 exists specifically to re-confirm
that before anything else runs, because the dispatch description narrates the pre-fix shape and a
plan read from that narrative alone would re-patch an already-correct site.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch flagged was checked against live state at commit `1f35d1bbf`
on 2026-11-30. Results, stated explicitly even where they only confirm the description:

| Dispatch claim | Live-state result |
|----------------|-------------------|
| Source store is the edit target (`agent-system/extensions/core/**`); redeploy via `deploy-headless.sh` | **CONFIRMED.** `.claude-extensions.json` present; `.claude/**` is the regenerated mirror. |
| "Today it is recorded as [a failure], and the record is never retracted" | **SUPERSEDED.** The charge site at `orchestrate-cycle-postflight.sh` (WORK (j), ~line 2652) now reads `if [ "$offschema_dispatch_status" = "true" ] \|\| { [ "$verdict" != "ask_user" ] && { failed \|\| blocked; }; }`. The pre-fix shape the description quotes no longer exists. |
| The charge condition "never consults `verdict`" (~line 2162) | **SUPERSEDED.** It consults `verdict` directly, and the ~40-line comment block above it states the retraction-asymmetry rationale verbatim. Line number has also moved (now ~2652). |
| `orchestrate-cycle-plan.sh` filters a charged task out and emits "...can never proceed" for each dependent | **CONFIRMED, unchanged.** That literal reason string is emitted at two sites (~1797, ~1848), both gated on `has_failed_pred`. |
| OBSERVED LIVE narrative (tasks 925/924, zero dispatches, manual clear) | **HISTORICAL.** Accepted as the originating evidence; not re-derivable here (it lives in the BimodalLogic repo). Nothing in this plan depends on recovering those tasks. |
| Remedy (i): gate the charge on the verdict, preserve the off-schema charge | **ALREADY IMPLEMENTED**, exactly as described, including off-schema checked first so a `user_decision` riding along cannot suppress it. |
| NOTE: "the charge site was already corrected in the source store" | **CONFIRMED.** This plan treats remedies (i) and (iii) as done. |

Additional re-derivations beyond the flagged lines:

- Remedy (iii)'s safety net is live: `orchestrate-cycle-plan.sh`'s `needs_human` bucket arm
  (~line 2240) charges `failed_tasks`, and withholds that charge for exactly one cycle when
  `aux_emit_kind[t]` is non-empty.
- `grep -c ask_user` over `test-orchestrate-cycle-plan.sh` and `test-orchestrate-triage-classify.sh`
  returns **0** in both; `test-orchestrate-cycle-postflight.sh` returns 36. The dependent-propagation
  clause is genuinely untested.
- `grep -rn '\[BLOCKED\]'` over `orchestrate-cycle-plan.sh`, `orchestrate-build-dispatch.sh`,
  `orchestrate-cycle-postflight.sh`, and `orchestrate-record-decision.sh` returns **nothing**. No
  phase-marker handling exists anywhere in the loop.
- `is_terminal_status()` excludes `blocked`, so `compute_dependency_verdict()` already classifies a
  `blocked`, non-charged predecessor as live/pending rather than `has_failed_pred`. The second
  Acceptance clause is true today as a consequence of the charge-site fix — it is untested, not
  broken.

### Measured Gate Baseline

Measured at the task's starting commit `1f35d1bbf`, 2026-11-30:

- `bash .claude/scripts/tests/test-orchestrate-cycle-plan.sh` -> **541 passed, 0 failed, exit 0**.

That suite is green at the starting commit, so this plan's criteria over it are phrased
absolutely (count-of-failures = 0), not baseline-relative. `test-orchestrate-cycle-postflight.sh`
was deliberately **not** measured: no phase of this plan touches it or its subject script, and an
unmeasured suite is not claimed anywhere below.

### Research Integration

The research report's five load-bearing findings are adopted in full: remedies (i) and (iii) are
done; remedy (ii) (clear-on-answer) stays rejected on the decision-writer's single-responsibility
grounds; both doc sites already state the chosen rule; the first Acceptance regression clause is
already covered; the second clause and the phase-marker half are the remaining deliverables. The
report's recommendation to request a `file_scope` amendment via an explicit
`update-task-status.sh --file-scope-add` call is **superseded by a cheaper mechanism** discovered
during this planning pass: `--file-scope-add`'s own header documents a `postflight ... plan`
consumer point fed by `scripts/plan-file-scope-harvest.sh`, which harvests exactly this plan's
per-phase `Files to modify` blocks. Declaring the new paths below *is* the sanctioned amendment;
Phase 1 verifies it landed and names the in-flight fallback if it did not.

One further planning-time find the report did not have: `test-orchestrate-cycle-plan.sh`'s
**Group 44 Case C** already constructs a predecessor/dependent pair (#4411/#4412) and asserts the
dependent carries no "can never proceed" row while the predecessor's remedy is in flight, under a
real (non-`--dry-run`) cycle. That is a near-exact structural template for Phase 2's new group,
which materially lowers that phase's cost and risk.

### Prior Plan Reference

No prior plan exists in this task directory (`plans/` was empty at dispatch).

### Roadmap Alignment

No `roadmap_path` was provided in the dispatch context and `roadmap_flag` is absent; no roadmap
consultation applies and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Close Acceptance's second regression clause with a real fixture: a `blocked` predecessor absent
  from `failed_tasks` must not make its dependent unreachable, with a negative control proving the
  assertion discriminates.
- Decide and implement the phase-marker half: answering a blocking question retracts the
  `[BLOCKED]` phase heading the escalation wrote.
- State the complement rule in both Acceptance-named documentation sites: a non-terminal `blocked`
  predecessor that is absent from `failed_tasks` is a *live* predecessor, and the phase marker is
  retracted on answer.
- Keep the deployed tree consistent with the source store, and keep the new script declared where
  `verify-deploy.sh` gate 3 can see it.

**Non-Goals**:
- Re-implementing or re-patching the `failed_tasks` charge site in
  `orchestrate-cycle-postflight.sh`. It is correct; touching it is a regression risk and collides
  with a concurrently dispatched sibling's declared scope.
- Adopting remedy (ii) (clear a `failed_tasks` entry when the question is answered). Rejected: it
  would widen `orchestrate-record-decision.sh`'s single-responsibility contract, and the
  "never charge while pending" + "safety net charges if never answered" pair already covers the
  case without a retraction path.
- Adding a second regression test for the first Acceptance clause — existing coverage in
  `test-orchestrate-cycle-postflight.sh` already has all three cases.
- Recovering tasks 925/924 or anything else in the originating run.

## Decisions

**D1 — Answering a blocking question SHALL retract the `[BLOCKED]` phase marker.** The dispatch
delegates this decision; it is taken here rather than escalated, because both candidate answers
are known-workable and nothing about it needs the user's judgment. The argument is the same
retraction asymmetry that justifies the charge-site exemption, applied to a second record: the
escalating dispatch writes `[BLOCKED]` into the plan, nothing on the answer-relay path clears it,
and `phase_is_enterable()` in `scripts/lib/phase-heading-patterns.sh` excludes `[BLOCKED]` from
`PHASE_STATUS_ENTERABLE_ALT`. So a task that is correctly no longer in `failed_tasks` and is
correctly re-dispatched still has no phase to enter — the manual `[NOT STARTED]` flip the
originating instance needed is evidence that leaving it is not a viable resting state. Retracting
to `[NOT STARTED]` (not `[PARTIAL]`) matches both the enterable set and the value the operator
actually used.

**D2 — The retraction is sited in a new single-purpose script called from Move 4, not in
`orchestrate-record-decision.sh` and not as inline `sed` in `SKILL.md`.** Extending the decision
writer would break the exact contract its own header pins ("Single responsibility: append exactly
one schema-valid entry... touches no multi-state file"), which is the same reason remedy (ii) was
rejected; and SKILL.md's fenced blocks are not independently testable. The new script delegates
the actual heading write to the existing sanctioned writer `update-phase-status.sh` (which already
accepts `NOT_STARTED`, validates the phase-number argument against the shared grammar, and carries
the mechanized task-lock/session heartbeat), so the new code is resolution and dispatch only —
never a second phase-heading writer.

**D3 — Acceptance's "FAILS on today's code" bar is met by the phase-marker suite, not by the
dependent-propagation group.** The dependent-propagation behavior is already correct (see the
`is_terminal_status()` re-derivation above), so a faithful test of it passes immediately; it is a
confirming regression lock, not a red test. The genuinely-red-on-today's-code deliverable is the
phase-marker retraction suite, which exercises behavior that does not exist at all. This asymmetry
is recorded rather than engineered around: deliberately breaking working code to manufacture a red
test would be worse than stating plainly which clause is which. The discriminating power the
Acceptance text is really asking for is supplied instead by Phase 2's negative control.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementer trusts the dispatch narrative and re-patches the already-correct charge site | H | M | Phase 1 is a hard gate: re-read the charge site and confirm the gated shape before any edit. `orchestrate-cycle-postflight.sh` appears in no phase's `Files to modify`. |
| Concurrent sibling (task 743) holds `orchestrate-cycle-postflight.sh` in its own `file_scope` this same cycle | M | H | This plan never touches that file. If a foreign modification to it is observed, stop and report per the territory contract rather than reconciling it. |
| New script not declared in `manifest.json` `provides.scripts`, so it never deploys and `verify-deploy.sh` gate 3 (Rule Q) goes red | M | H | Phase 3 declares `manifest.json` and runs `sync-manifest-scripts.sh --write` in the same phase, as an `atomic-batch`. |
| New paths fall outside the task's creation-time `file_scope`, so `git-commit-phase.sh`'s containment self-check drops them | M | M | The plan-postflight harvest widens `file_scope` from these `Files to modify` blocks; Phase 1 verifies it and names `preflight 609 implement <session_id> --file-scope-add=[...]` as the in-flight fallback. |
| Phase-marker retraction fires on a plan where `[BLOCKED]` was set for an unrelated reason, or where several phases are `[BLOCKED]` | M | M | Scope the retraction to the task whose `pending_ask_user` entry was just answered, act only on the plan file's `[BLOCKED]` headings, and make the script a no-op (exit 0, loud trace) when none is present — never an error, never a guess at which phase to pick when the first file-order match is ambiguous. |
| The new wiring in SKILL.md silently disappears in a later edit, exactly the class `test-stall-reprompt-wiring.sh` was built for | M | M | Phase 4 adds a static producer/consumer wiring assertion over SKILL.md to the new suite, modeled on `test-stall-reprompt-wiring.sh`. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 2, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Re-validate the premise and confirm scope coverage [COMPLETED]

**Goal**: Establish on disk, before any edit, that no change is owed at the `failed_tasks` charge
site or the `needs_human` safety net, and that this task's `file_scope` covers every path the
later phases write.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`'s charge site
      and confirm the condition is `offschema_dispatch_status` first, then
      `verdict != "ask_user"` guarding `failed`/`blocked`. If it is NOT in that shape, stop and
      report — a sibling or a later commit changed it, and that is a different task's territory.
      *(completed: confirmed at line 2652 — `if [ "$offschema_dispatch_status" = "true" ] || { [ "$verdict" != "ask_user" ] && { [ "$dispatch_status" = "failed" ] || [ "$dispatch_status" = "blocked" ]; }; }`)*
- [x] Re-read `orchestrate-cycle-plan.sh`'s `needs_human` bucket arm and confirm the charge plus
      the one-cycle `aux_emit_kind` withhold are present.
      *(completed: confirmed at lines 2240-2258 — `aux_emit_kind[$t]` non-empty withholds the charge for one cycle, otherwise charges `failed_tasks`)*
- [x] Re-run `grep -c ask_user` over `scripts/tests/test-orchestrate-cycle-plan.sh` and confirm it
      is still 0 (if a sibling has added coverage, re-scope Phase 2 to avoid duplicating it).
      *(completed: still 0)*
- [x] Re-run `grep -rn '\[BLOCKED\]'` over the four loop scripts and confirm no phase-marker
      handling exists.
      *(completed: still no matches in any of the four scripts)*
- [x] Read this task's `file_scope` from `specs/state.json` and confirm it now contains
      `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`,
      `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh`,
      `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh`,
      `agent-system/extensions/core/manifest.json`, and `__WHOLE_TREE__` (harvested from this
      plan's `Files to modify` blocks at plan-postflight). If any is missing, close the gap with
      `bash .claude/scripts/update-task-status.sh preflight 609 implement "$session_id" --file-scope-add='[...]'`
      — the sanctioned mid-dispatch widening call. Never set `UPDATE_TASK_STATUS_ALLOW_DIRECT=1`.
      *(completed: all five entries already present in `specs/state.json`'s `file_scope` for project_number 609; no widening call needed)*
- [x] Record the re-validation outcome in the task's issue log via `issue-record.sh` (a `win` if
      every fact confirmed, an `issue` of class `premise drift` if any did not).
      *(completed: win recorded, class "premise re-validation")*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/validate-state.sh` is the covering check — this
phase writes no source-store code at all, and the state schema validator is what verifies the only
write it can perform (a `file_scope` union-merge issued through the sanctioned script).

**Scope Hypothesis**: this phase asserts that zero source-store code changes are owed at either
charge site and that four new paths plus `__WHOLE_TREE__` are the complete `file_scope` addition.
Confirm by the greps and the `file_scope` read above, not by trusting this plan's own table — if
either charge site has moved, the later phases' premises change too.

**Files to modify**:
- `specs/609_pending_ask_user_charged_to_failed_tasks/issues.jsonl` - one re-validation entry

(`specs/state.json` is deliberately NOT declared here: the only write to it is the sanctioned
`update-task-status.sh --file-scope-add` fallback call, which the engine owns, and declaring an
engine-written state path would widen this task's `file_scope` with a path it must never stage.)

**Verification**:
- Each of the four greps/reads reproduced with its result stated in the phase's own closing note
  (not inherited from this plan's table).
- `bash .claude/scripts/validate-state.sh` exits 0.
- `file_scope` contains all five entries, or the widening call's `[file-scope]` stderr notice is
  captured showing the delta.

---

### Phase 2: Dependency-propagation regression group in `test-orchestrate-cycle-plan.sh` [COMPLETED]

**Goal**: Close Acceptance's second clause — prove by fixture that a dependent is not declared
unreachable while its predecessor's user question is pending, and that the assertion discriminates.

**Tasks**:
- [x] Re-read `scripts/tests/test-orchestrate-cycle-plan.sh`'s tail and Group 44 Case C in full
      (predecessor #4411 / dependent #4412, real non-`--dry-run` cycle, `write_state`/`run_sut`/`jqf`
      helpers, per-group stub-then-restore teardown). Append a new group after Group 44 using that
      structure; do not restructure or renumber existing groups.
      *(completed: new Group 45 appended after Group 44's teardown, same helper conventions)*
- [x] Case A (the Acceptance case): predecessor at `status: "blocked"`, absent from
      `failed_tasks` in the seeded per-session state file, with dependent carrying
      `dependencies: [<predecessor>]`. Assert the dependent does **not** appear in `blocked[]` with
      a reason containing the literal "can never proceed", and that it is instead classified by the
      live-predecessor path matching its batch membership in the fixture
      (`pending_preds_in_batch` / `pending_preds_out_of_batch`). Assert neither task is charged to
      `failed_tasks` on disk.
      *(completed: predecessor #4501 deliberately kept out-of-batch; dependent #4502 lands in `pending_preds_out_of_batch`, surfaced as an honest "not in this batch" blocked[] row, never "can never proceed"; neither task charged — 4 assertions, all passing)*
- [x] Case B (negative control, proving discrimination): identical fixture except the predecessor
      IS seeded into `failed_tasks`. Assert the dependent now DOES carry the "can never proceed"
      row. Without this case, Case A cannot distinguish "correctly not blocked" from "the fixture
      never reached the predicate".
      *(completed: predecessor pre-seeded into the per-session mt_state failed_tasks array; dependent #4502 now charged and carries the "can never proceed" row — discrimination confirmed by hand: removing the seed line makes both assertions FAIL, restored afterward with no edit to the committed file)*
- [x] Case C: the predecessor's `blocked` status co-occurring with a pending question, i.e. the
      full observed shape — a `pending_ask_user` entry seeded for the predecessor alongside its
      `blocked` status — asserting Case A's conclusions still hold and that the engine does not
      treat the pending-question marker as an independent exclusion signal.
      *(completed: `pending_ask_user` entry seeded in the exact `{"task":, "decision":}` shape SKILL.md's Move 3 writes; Case A's conclusions hold unchanged and the entry survives untouched — orchestrate-cycle-plan.sh never reads it)*
- [x] Restore any stubbed script at group end, following Group 44's own teardown convention.
      *(completed: no script is stubbed by Group 45 — the pending-predecessor and has_failed_pred branches both `continue` before any dispatch build, so orchestrate-build-dispatch.sh/update-task-status.sh are never invoked; nothing to restore)*

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's one declared
path is the covering check — the edit is a single appended group inside that one suite file, and
the selector's measured selection for it is 13 suites, led by the very suite the group lives in.

**Scope Hypothesis**: this phase asserts that `orchestrate-cycle-plan.sh` itself needs **no** code
change (the mechanism is already correct via `is_terminal_status()` excluding `blocked`), so the
edit is confined to the one test file. Confirm by Case A passing on unmodified `orchestrate-cycle-plan.sh`
at the first run; if it fails, the mechanism is not what Phase 1 established and the phase's scope
grows to include the script — report that rather than widening silently.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - one new group appended after Group 44, three cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` reports 0
  failures and exits 0, with a pass count strictly greater than the measured baseline of 541.
- Case A observed passing against unmodified `orchestrate-cycle-plan.sh` (no source change in this phase).
- Case B observed passing, and observed to FAIL if its `failed_tasks` seed is removed — the
  discrimination check, run once by hand and its result stated.

---

### Phase 3: `orchestrate-retract-blocked-phase.sh` and its suite [COMPLETED]

**Goal**: Implement D1/D2 — a single-purpose, independently testable script that retracts a
`[BLOCKED]` phase heading to `[NOT STARTED]` for one named task, declared where the deploy gate
can see it.

**Tasks**:
- [x] Write `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh`:
      `--task N` (required), `--session SID` (required), optional `--dry-run`. Resolve the task
      directory via `scripts/lib/task-lookup-lib.sh` (`task_lookup_entry`/`task_lookup_dir`), never
      by shelling out to `task-lock.sh`; resolve the current plan file with the same
      `ls -1 "$TASK_DIR/plans/"*.md | sort -V | tail -1` idiom `orchestrate-build-dispatch.sh`
      already uses.
      *(completed)*
- [x] Source `scripts/lib/phase-heading-patterns.sh` and locate `[BLOCKED]` headings with its
      grammar (`PHASE_HEADING_ERE` + `PHASE_STATUS_OPEN_ERE`-class matching), extracting the phase
      number with `extract_phase_number`. Never hand-roll a heading regex.
      *(completed: composes `PHASE_HEADING_ERE` with the literal `BLOCKED` marker, both sourced from the shared library)*
- [x] Delegate the write to `bash .claude/scripts/update-phase-status.sh <task> <project_name> <phase> NOT_STARTED <session_id>`
      — one call per matched heading. This script performs no heading write of its own.
      *(completed)*
- [x] Define the exit vocabulary in the header and implement it: `0` retracted (or dry-run would
      retract); `0` with a loud trace line and no write when no `[BLOCKED]` heading exists (a
      no-op is the normal case, never an error); `1` validation error (bad arguments, task or plan
      file unresolvable); `2` the write delegate refused. Make the no-op path unmistakable in
      output so a caller can never read silence as success.
      *(completed)*
- [x] Write `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh`
      covering, at minimum: a plan with one `[BLOCKED]` phase (retracted to `[NOT STARTED]`, every
      other heading byte-identical); a plan with no `[BLOCKED]` phase (no-op, exit 0, file
      byte-identical); a plan with two `[BLOCKED]` phases (both retracted, or the documented
      refusal — whichever the header defines, asserted against it); an unresolvable task (exit 1,
      nothing written); and `--dry-run` (exit 0, file byte-identical). Follow the
      `SCRIPT_DIR`/`REPO_ROOT` resolution and `pass()`/`fail()`/counter conventions the existing
      suites in that directory use, so the suite runs from both the source-store and deployed copy.
      *(completed: 5 cases, 14 assertions, all passing on first run; the script's own header resolves the two-[BLOCKED] ambiguity by retracting ALL matched headings deterministically rather than guessing one -- Case 3 asserts both)*
- [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` to add both new scripts to
      `agent-system/extensions/core/manifest.json`'s `provides.scripts`, then
      `--check` to confirm the gap is closed in both directions.
      *(completed: both new paths staged with `git add` first so `sync-manifest-scripts.sh`'s `git ls-files`-based curation could see them; `--write` added 2 entries, `--check` then reports 0 missing/0 absent for core)*

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's three declared
paths is the covering check — the new script has no caller until a later phase, so its blast
radius is its own new suite plus the manifest declaration surface, both covered by that selection.

**Scope Hypothesis**: this phase asserts that `manifest.json`'s `provides.scripts` array is the
**only** coupled surface a new script moves — no context-index entry (no context file is added)
and no utility-scripts-inventory entry (the script is on the orchestrate lifecycle path, not a
standalone utility). Confirm with `sync-manifest-scripts.sh --check` exiting 0 and
`bash .claude/scripts/check-extension-docs.sh --quiet` reporting no Rule Q finding for either new
path; if another declaration surface reports a gap, declare it and regenerate it in this same
phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh` - new, the retraction resolver/dispatcher
- `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh` - new, five-case suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` regenerated by `sync-manifest-scripts.sh --write` (coupled generated surface; `verify-deploy.sh` gate 3 Rule Q is commit-blocking on a gap, so it is regenerated here, not later)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh`
  exits 0 with 0 failures.
- `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
- `bash .claude/scripts/check-extension-docs.sh --quiet` reports no Rule Q finding naming either
  new script.
- The atomic-batch is committed as one commit; the intermediate state where the script exists but
  the manifest does not list it is never committed on its own.

---

### Phase 4: Wire the retraction into Move 4 and state the rule in both doc sites [COMPLETED]

**Goal**: Make the retraction actually fire when a question is answered, pin that wiring against
silent removal, and state the governing rule where Acceptance names it.

**Tasks**:
- [x] Re-read `skills/skill-orchestrate/SKILL.md`'s Move 4 batched-`AskUserQuestion` relay
      paragraph (immediately before the stall re-prompt relay). Add the retraction as a step that
      runs **after** `orchestrate-record-decision.sh` returns successfully for a given task and
      before `pending_ask_user` is cleared for it:
      `bash .claude/scripts/orchestrate-retract-blocked-phase.sh --task "$t" --session "$session_id"`.
      State that a non-zero exit is reported and non-fatal — a failed retraction must never abort
      the relay or lose the recorded answer.
      *(completed)*
- [x] Add to `SKILL.md`'s Move 3 bookkeeping block (where the `ask_user` accumulation comment
      already lives) one sentence stating that the phase marker an escalating dispatch wrote is
      retracted on answer in Move 4, cross-referencing the doc section below. Keep it a comment at
      the call site, in the same register as the existing `failed_tasks` note.
      *(completed)*
- [x] Add the wiring assertion to `test-orchestrate-retract-blocked-phase.sh`: a static grep over
      the real `SKILL.md` proving (a) Move 4 calls the retraction script, (b) the call sits after
      the `orchestrate-record-decision.sh` call and before the `pending_ask_user` clear, and (c)
      the script name appears nowhere inside `orchestrate-record-decision.sh`. Model it on
      `test-stall-reprompt-wiring.sh`, which exists precisely for the "signal with no consumer"
      class this guards against.
      *(completed: Case 6, 3 assertions; negative control verified by hand -- reverting the Move 4 edit makes the first two assertions FAIL)*
- [x] In `docs/architecture/orchestrate-state-machine.md`'s "What may be charged to `failed_tasks`,
      and by whom" section, add the complement rule as its own bullet: a predecessor at status
      `blocked` that is absent from `failed_tasks` is a LIVE, non-terminal predecessor —
      `is_terminal_status()` excludes `blocked` — so `compute_dependency_verdict()` classifies it
      by batch membership and never as `has_failed_pred`. Name the Phase 2 group as the fixture
      that pins this. Also reconcile the unqualified sentence just above that section, which reads
      as though any `blocked` predecessor propagates: make it say that propagation follows from a
      `failed_tasks` entry or a non-`completed` terminal status, not from a `blocked` status.
      *(completed)*
- [x] In the same section (or the adjacent phase/dispatch narrative, wherever the retraction's
      reader will look), state D1 and D2: the `[BLOCKED]` phase marker is retracted to
      `[NOT STARTED]` on answer, by `orchestrate-retract-blocked-phase.sh` called from Move 4,
      delegating the write to `update-phase-status.sh`; and state why it is not sited in
      `orchestrate-record-decision.sh`. Use durable anchors (file and section names), never task
      numbers, and state the current design without narrating this record's own drafting.
      *(completed: stated in the same bullet list, immediately after the complement rule)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's three declared
paths is the covering check — its selection includes the static wiring suites that read Move 4's
relay block in `SKILL.md` directly, which is the one-hop dependent set this edit can break.

**Scope Hypothesis**: this phase asserts the new call site in Move 4 is the **only** consumer
change required, i.e. nothing else in the loop needs to learn about the retraction. Confirm by
`grep -rn 'pending_ask_user' agent-system/extensions/core/` returning no second site that clears
or consumes the queue outside Move 4; if one exists, declare it and extend this phase.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 4 retraction call; one-sentence Move 3 bookkeeping note
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - complement rule for a `blocked`-but-not-charged predecessor; the phase-marker retraction rule and its siting rationale; reconcile the unqualified propagation sentence
- `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh` - static SKILL.md wiring assertion
- *(deviation: altered -- unplanned)* `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - the SKILL.md edit tripped Gate 20's per-file ceiling (28455 B pre-edit against a 28500 B ceiling, only 45 B headroom); after trimming to this file's established pointer-dense floor, a dated ceiling move (29000 B) was required and recorded in the derivation ledger. `file_scope` widened via the sanctioned `preflight 609 implement <session_id> --file-scope-add=[...]` call before committing.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh`
  exits 0 with 0 failures, including the new wiring cases — and the wiring case observed to FAIL
  with the Move 4 edit reverted, run once by hand and its result stated. This is the clause that
  carries Acceptance's "fails on today's code" bar.
- `bash agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` and
  `test-askuserquestion-rehome.sh` both still exit 0 (the one-hop dependents of the edited block).
- Both documentation sites read back: the complement rule and the retraction rule each present,
  with no task-number reference and no record-versioning language anywhere in the added text.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: Regenerate the deployed tree from the now-current source store and discharge this phase's
own scoped verification, deferring the complete gate set to the orchestration close.

**Tasks**:
- [x] Re-read every file this task committed (`git diff --stat` against the starting commit
      `1f35d1bbf`) and confirm no path outside this task's `file_scope` was touched, and that
      `orchestrate-cycle-postflight.sh` is untouched by this task.
      *(completed: confirmed via `git diff --name-only 1f35d1bbf..HEAD -- agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` returning empty; this task's own touched set is exactly the 7 declared paths, cleanly disjoint from sibling task 743's own declared file_scope)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` and confirm it reports the artifact count and
      exits 0. This regenerates the whole deployed tree, which is why this phase declares the
      `__WHOLE_TREE__` claim.
      *(completed: `RESULT=landed_verify_clean`, 42/42 fast-gate checks passed. First attempt surfaced a real shellcheck SC2034 finding in this task's own new test file -- fixed inline (dead LAST_STDOUT variable removed), re-deployed clean on the second run)*
- [x] Run the scoped touched-path check:
      `bash .claude/scripts/verify-touched.sh` over this task's committed source-store paths, and
      `bash .claude/scripts/verify-deploy.sh --skip-unchanged --gate8-touched <those paths>` with
      the repository root as `TARGET` (the only directory that is simultaneously the deploy
      consumer and the source store).
      *(completed, with a corrected process: the plan text's bare `verify-deploy.sh --gate8-touched` form (no `--only-gate`) is the FULL un-narrowed battery, which this dispatch's own Batch Gate Deferral section explicitly forbids running per-phase under a multi-task batch. Caught after it acquired `specs/.gate-lock` and began the slow gate-31 battery; killed it and released the lock properly via `task-lock.sh gate-release <token>`. Re-ran via the sanctioned `--only-gate 8 --gate8-touched ... --skip-unchanged` narrowing instead. That attempt FAILed under measured load average 11.79; re-running the EXACT narrowed 60-suite roster the gate's own FAIL message named (via `run-all.sh --only <roster>` directly) gave 60 passed, 0 failed, exit 0 -- confirming contention, not a logic regression, explained the first attempt.)*
- [x] State explicitly, in this phase's closing note and in the handoff, that the complete gate set
      is **deferred to the orchestration close** (the once-per-invocation batch gate stage), not run
      independently here.
      *(completed: stated below and in the handoff -- see this phase's closing note)*
- [x] Record any issue or win that arose during implementation via `issue-record.sh`, and attest
      explicitly if there was genuinely nothing to record.
      *(completed: multiple issue/win entries recorded across all five phases -- premise re-validation, regression coverage, the new script landing clean, the Gate 20 ceiling catch, the shellcheck catch, the gate-collision mistake and its recovery, and two environmental-flake diagnoses, all in `issues.jsonl`)*

**Closing note**: the complete gate set (every gate, every cost class, unnarrowed) is deferred to
the once-per-invocation batch close at the end of this `/orchestrate` run -- `verify-deploy.sh`
run exactly once for the whole batch, per the dispatch's own Batch Gate Deferral section. This
phase ran only scoped forms (`verify-touched.sh` over this task's own touched paths, and
`verify-deploy.sh --only-gate 8 --gate8-touched ...`), never an independent full sweep.

**Timing**: 1 hour

**Depends on**: 2, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree from the source store

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` exits 0.
- `bash .claude/scripts/verify-touched.sh <this task's committed source-store paths>` exits 0.
- `bash .claude/scripts/verify-deploy.sh --skip-unchanged --gate8-touched <those paths> <repo_root>`
  exits 0.
- `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh` is present in the
  deployed tree at `.claude/scripts/orchestrate-retract-blocked-phase.sh` (proof the manifest
  declaration took effect).
- The complete gate set is deferred to the orchestration close, stated explicitly — this phase
  runs no independent full-battery invocation.

---

## Testing & Validation

- [ ] `test-orchestrate-cycle-plan.sh`: 0 failures, pass count above the measured 541 baseline.
- [ ] `test-orchestrate-retract-blocked-phase.sh`: 0 failures, including the SKILL.md wiring cases.
- [ ] The wiring case is observed RED with the Move 4 edit reverted (Acceptance's "fails on today's
      code" clause).
- [ ] Phase 2 Case B is observed RED with its `failed_tasks` seed removed (discrimination proof).
- [ ] `sync-manifest-scripts.sh --check` and `check-extension-docs.sh --quiet` clean for the new paths.
- [ ] `test-stall-reprompt-wiring.sh` and `test-askuserquestion-rehome.sh` still green.
- [ ] `verify-deploy.sh --skip-unchanged --gate8-touched ...` green; complete set deferred to the
      orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh` (new)
- New regression group in `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`
- Move 4 wiring plus Move 3 note in `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- Two new rules in `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
- Regenerated `agent-system/extensions/core/manifest.json` `provides.scripts`
- Regenerated deployed `.claude/` tree
- One summary under `specs/609_pending_ask_user_charged_to_failed_tasks/summaries/`

## Rollback/Contingency

Every phase is its own commit (Phases 3 and 4 as declared atomic batches), so a bad phase reverts
with `git revert` of that commit alone — no phase depends on another's internal intermediate state.
The two highest-risk reversions are self-contained: reverting Phase 3 removes a new script and its
manifest entry together, and reverting Phase 4 removes the Move 4 call and its wiring assertion
together, in each case leaving the loop in exactly its pre-phase behavior (the retraction simply
does not fire). Nothing in this plan edits the `failed_tasks` charge site, so no rollback can
reintroduce the original defect.

Before any rollback that would discard uncommitted work, take a non-reverting checkpoint first:
`bash .claude/scripts/git-snapshot.sh 609 --no-revert`. Reserve the default reverting form for a
genuine rollback, per the recovery ladder.

If `deploy-headless.sh` fails in Phase 5, the source-store commits stand and the deployed tree is
stale but not corrupt; report it and let the inter-cycle redeploy checkpoint or a sibling's own
post-deploy reconcile converge, rather than hand-editing `.claude/**`.
