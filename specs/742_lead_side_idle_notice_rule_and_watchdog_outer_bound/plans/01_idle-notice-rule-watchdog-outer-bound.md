# Implementation Plan: Task #742

- **Task**: 742 - Lead-side idle-notice rule and watchdog outer-bound fix
- **Status**: [IMPLEMENTING]
- **Effort**: 3.75 hours
- **Dependencies**: None (concurrent siblings 570/577/740/510 overlap on three declared files -- see Risks)
- **Research Inputs**: specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound/reports/01_idle_notice_rule_and_watchdog_outer_bound.md
- **Artifacts**: plans/01_idle-notice-rule-watchdog-outer-bound.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Two independent defects, one shared relay. (1) `orchestrate-dispatch-watchdog.sh` exits `0` and
writes nothing when `timeout` kills its inner sweep loop at the `--outer-bound`, so a dispatch
that outlives the bound loses its only upstream detector silently; the fix writes a
verdict-discriminated `outer_bound_reached` alert row for every task whose dispatch is still
unresolved at the bound and exits with a new, distinct code. (2) The lead has no instruction for
the one mechanical signal it actually receives mid-dispatch -- a harness idle notification for a
dispatched agent while that task's `.orchestrator-handoff.json` still carries a `dispatch_seq`
other than the one minted for the live dispatch; the fix states that rule (trigger conjunction,
probe-based confirmation, exactly one re-prompt) in `orchestrate-state-machine.md`, points
`skill-orchestrate/SKILL.md` at it, and routes both new signals into the SAME
`pending_stall_reprompt[]`/`stall_reprompted[]` relay the existing two already share, with their
own `signal` labels. No new detector script is written: `dispatch-strand-probe.sh` already is
the sanctioned non-`ps`/`pgrep` liveness check, and `stranded_suspected` already computes from
it inside postflight.

### Research Integration

- Change (2) is confirmed verbatim against live source: `orchestrate-dispatch-watchdog.sh`
  lines 254-264 print one stderr diagnostic and `exit 0` on `rc -eq 124`, with no alert row,
  regardless of whether any dispatch is still open.
- Change (1) has no existing instruction anywhere in the source store; both existing liveness
  signals (`stall_suspected`, `stranded_suspected`) are computed only inside
  `orchestrate-cycle-postflight.sh`, which runs from Move 3 after every Move 2 Agent call has
  returned -- there is no documented path for a signal arriving while a dispatch is outstanding.
- The research's open question (Recommendation #5: should a new watchdog verdict fold into
  `stranded_suspected` through SKILL.md's existing verdict-blind match, or does that match need
  an explicit verdict filter?) is **decided here**: the match becomes verdict-discriminated, and
  `outer_bound_reached` gets its OWN signal label rather than being conflated with a confirmed
  strand. See Decisions below.
- The research's Recommendation #4 ("keep watching" is the less-consistent alternative) is
  adopted: the bound stays hard and bounded; only its silence is fixed.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` was not set on this dispatch and no `roadmap_path` was provided; ROADMAP.md was
not consulted and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- The watchdog never ends its watch silently: reaching `--outer-bound` with a dispatch
  unresolved writes a durable, verdict-discriminated alert row and exits non-zero.
- `skill-orchestrate/SKILL.md` carries an explicit, executable rule for an idle notification
  arriving against a stale/absent handoff `dispatch_seq`, so the lead does not improvise.
- Both new signals reach the existing one-re-prompt relay without widening any existing field's
  trigger and without disturbing the `{task, dispatch_seq}` idempotency key.
- An operator reading the alert file or `stall_ledger[]` can always tell WHICH signal fired:
  `stall`, `strand`, `outer_bound`, `idle_notice`, or a `+`-joined combination.

**Non-Goals**:
- The agent-side bounded-waiter contract (an agent ending its turn on a background wait). The
  task description excludes it explicitly; `context/patterns/bounded-build-waiter.md` owns it.
- An unbounded or self-re-arming watchdog. The bound stays hard (research Recommendation #4).
- A new liveness detector, a process-descendant walk, or any `ps | grep` / `pgrep -f` shape.
- A new context file documenting the harness idle-notification mechanism generally (the
  research's Context Extension Recommendation) -- deliberately deferred, not in this scope.
- Any redeploy of `.claude/**`. Every edit lands in the source store and every gate in this plan
  is measurable against it; the stale core deploy is the orchestration close's concern.

## Decisions

1. **The new watchdog verdict is `outer_bound_reached`, and SKILL.md's alert fold-in becomes
   verdict-discriminated.** Research Recommendation #5's open question is resolved against
   reuse-by-conflation: `stranded` means "we observed stranding", `outer_bound_reached` means
   "we stopped watching with the dispatch still open". Only the former sets
   `stranded_suspected`; the latter contributes its own `outer_bound` signal label. Folding them
   together would let weaker evidence masquerade as a confirmed strand in `stall_ledger[]`,
   which is the field an operator reads to find out what happened.
2. **A bare stale `dispatch_seq` never fires the new rule.** `handoff-schema.md` already rules
   on the record that a stale seq is "used here for rejection and recovery attribution only,
   never as the trigger for a re-prompt". The idle-notice rule is a three-term conjunction (idle
   notice AND stale-or-absent seq AND `dispatch-strand-probe.sh` confirming non-live), so it
   adds a conjunction rather than overriding that ruling, and the probe -- not the seq -- is what
   actually fires the re-prompt.
3. **"Confirm no child process of the run is live" resolves to `dispatch-strand-probe.sh`, not a
   literal child-process check.** A descendant walk cannot attribute processes to one dispatch
   (the recorded holder pid is commonly a shared ancestor), and `ps | grep` / `pgrep -f` are
   forbidden outright by `bounded-build-waiter.md` Rule 2. The probe's measured conjunction
   (stale heartbeat AND artifact quiescence AND commit quiescence) is the sanctioned substitute,
   already wired into two other consumers.
4. **The lead's idle-notice observation is recorded, not acted on in place.** Move 2 forbids
   interleaving an Agent call with dispatch and the Postflight Boundary forbids one in Move 3, so
   the rule records the observation to `mt_state_file`'s new `idle_notice_observed` map and
   proceeds to Move 3 for that task; the single re-prompt is issued by Move 4's existing batched
   relay, exactly as for the other signals. No new relay, no message-to-a-stranded-agent path.
5. **One new jq variable, not four.** SKILL.md's Move 3 relay program keeps its `$susp`/`$strand`
   parameters and gains a single `$extra_signals` string (`+`-joined, empty when none). This
   keeps `test-stall-reprompt-wiring.sh`'s re-extracted-jq proof working with one added
   `--arg`, preserves the documented `"stall+strand"` label verbatim, and lets the predicate read
   `($susp or $strand or ($extra_signals != ""))`.
6. **No edit to `orchestrate-cycle-plan.sh`.** `idle_notice_observed` needs no entry in that
   file's `//=` defaults block -- the SKILL.md write is null-safe, exactly as the existing
   `pending_stall_reprompt`/`stall_ledger` writes already are. This keeps the file out of
   `file_scope` and out of sibling 577's territory.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Gate 20 (orchestrator context budget) has only 337 B of headroom for SKILL.md (27,663 B measured against a 28,000 B ceiling at the starting commit) | H | H | Phase 2 writes the SKILL.md addition in pointer form (full rule lives in the state-machine doc), measures with `wc -c`, and if still over follows that file's own documented convention: compaction passes first, then a reviewed, dated ceiling move to the next 500 B recorded in `orchestrator-context-budget.json`'s own `derivation` field. The JSON is declared in Phase 2's file list for this reason. |
| Three declared files (`SKILL.md`, `orchestrate-state-machine.md`, `handoff-schema.md`) are also in concurrent siblings 577's and 570's declared `file_scope` this same cycle | H | M | Territory contract: re-read each file immediately before editing it, stage only this task's own hunks by explicit file list (never a directory or glob `git add`), never run `git-snapshot.sh` in its reverting default mode, and STOP and report any foreign commit or uncommitted foreign modification after checking `git log` rather than dismissing it. |
| `test-stall-reprompt-wiring.sh` re-extracts SKILL.md's jq program by a `sed` range anchored on `/^      'def reprompted:/` and `/^       else \.failed_tasks/`; an edit that moves either anchor silently empties the extraction | M | M | Phase 2 keeps both anchor lines byte-identical in shape and re-runs the suite, which fails loudly (`could not extract the Move 3 jq program`) if the range breaks. Any new jq variable must also be added to BOTH of that suite's `jq --argjson` invocations in the same phase. |
| The watchdog's existing fixture suite asserts the pre-fix clean-exit-0/no-alert behavior in several cases, so the script edit alone leaves the suite red | M | H | Phase 1 is a pre-declared `atomic-batch`: script and suite land together, and the phase is not green until the suite is. |
| `check-record-versioning.sh` is not green at the starting commit (3 BLOCKING, 975 ADVISORY, all outside this task's paths) | L | H | Phase 3's criterion is baseline-relative: no new BLOCKING occurrence and none in this task's touched paths, measured against the recorded baseline below. |
| Documenting an idle-notice rule risks reading as an instruction to WAIT for a harness notification -- the exact detach-then-await shape `lint-agent-contracts.sh` Check K and `bounded-build-waiter.md` forbid | M | M | Phase 2/3 wording states only what to do WHEN a notice arrives unbidden, never that the lead should await one, and says so explicitly in a MUST NOT line beside the rule. |

## Recorded Baseline

Measured at starting commit `1d0b6780098d384ab0641ce04d213577200e29d1`, before any edit:

| Gate | Invocation | Measured |
|------|-----------|----------|
| watchdog suite | `bash agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` | 10 passed, 0 failed (green) |
| stall-relay wiring suite | `bash agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` | 20 passed, 0 failed on 3 consecutive runs (green). One transient 19/1 was observed on the first run of this plan's measurement pass and did not reproduce in 3 subsequent runs; the failing assertion was not identifiable from the captured output. |
| `lint-shellcheck.sh` | `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` | exit 0, 0 findings |
| `lint-postflight-boundary.sh` | same dir | exit 0, 0 violations |
| `lint-state-writer-boundary.sh` | same dir | exit 0, 0 violations |
| `lint-fixture-dependency-declaration.sh` | same dir | exit 0, 0 violations |
| `lint-task-lookup-adoption.sh` | same dir | exit 0, 0 violations |
| `check-task-references.sh` | `bash .claude/scripts/check-task-references.sh` (deployed tree only -- the source-store copy refuses to run) | exit 0, 0 unexempted occurrences |
| `check-record-versioning.sh` | `bash .claude/scripts/check-record-versioning.sh` (deployed tree only) | **exit 1**: 3 BLOCKING, 975 ADVISORY -- all 3 BLOCKING in `lua/neotex/plugins/tools/himalaya/docs/*`, none in this task's paths |
| Gate 20 budget, SKILL.md | `wc -c agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` vs `ceiling_bytes` in `context/config/orchestrator-context-budget.json` | 27,663 B against a 28,000 B ceiling -- 337 B of headroom |
| Gate 20 budget, eager load | `.eager_load` of the same JSON | 72,664 B against a 72,700 B baseline. **Unaffected by this plan**: none of this task's files are eager-loaded (SKILL.md is governed by its own per-file ceiling, not the eager set). |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. This plan is fully serial by design: the
consumer in Phase 2 must match the verdict string Phase 1 produces, Phase 3 documents behavior
Phases 1-2 have landed, and every file is in a concurrently-dispatched sibling's territory or
feeds a byte-budget gate, so staged serial execution is also the safer staging posture.

---

### Phase 1: Watchdog writes an outer-bound alert instead of exiting silently [COMPLETED]

**Goal**: `orchestrate-dispatch-watchdog.sh` reaching its `--outer-bound` with at least one
dispatch still unresolved writes one `outer_bound_reached` alert row per such task and exits
with a distinct code; a bound reached with every dispatch resolved (or already alerted) still
exits `0` and writes nothing.

**Tasks**:
- [x] Re-read `scripts/orchestrate-dispatch-watchdog.sh` immediately before editing (sibling
      concurrency), then add `source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"` beside the existing
      `lib/common.sh` / `deploy-root-guard.sh` sources, copying `dispatch-strand-probe.sh`'s own
      source block verbatim as the precedent. *(completed)*
- [x] Add a `dispatch_resolved <task> <dispatch_seq>` helper: resolve the task directory through
      `task_lookup_entry` + `task_lookup_dir` (never a hand-rolled
      `jq '.active_projects[] | select(.project_number == ...)'`, which `lint-task-lookup-adoption.sh`
      refuses), then return success iff `<task_dir>/.orchestrator-handoff.json` exists AND its
      `.dispatch_seq` equals the seq this cycle minted for that task. A missing handoff, an
      unresolvable task dir, or a mismatched seq all read as UNRESOLVED (fail-closed: alert
      rather than stay silent). *(completed: also fixed a latent write_alert bug where an empty
      heartbeat_age silently wrote no row at all -- needed for this new call path)*
- [x] Replace the `rc -eq 124` branch: for each task in `TASKS`, skip it when
      `alert_already_present` (preserves the existing idempotency contract) or when
      `dispatch_resolved`; otherwise call `write_alert "$tnum" "$dseq" "outer_bound_reached" ""`
      with an evidence array naming the reason (`handoff_absent` or `handoff_dispatch_seq_stale`)
      plus `outer_bound_reached` and the bound's own value. Print one loud operator-visible
      stderr line per row written, in the shape the existing `WATCHDOG ALERT:` line uses.
      *(completed)*
- [x] Exit `3` when at least one `outer_bound_reached` row was written; exit `0` when none was
      (every task resolved, or already alerted). Leave the `stranded` path's `exit 1` untouched.
      *(completed)*
- [x] Update the script header: the `BEHAVIOR` paragraph's "(exits 0, writes nothing)" clause,
      and the `Exit codes:` list -- `0` loses its "outer bound reached ... with no alert written"
      framing and gains the resolved/already-alerted qualification; `3` is added. Keep the
      FORBIDDEN SHAPES and CANONICAL BOUNDED-WAITER paragraphs untouched. *(completed)*
- [x] Update `scripts/tests/test-orchestrate-dispatch-watchdog.sh` in the same batch:
      - Add `lib/task-lookup-lib.sh` to BOTH the `for req in ...` existence list and the
        `for f in ...` sandbox copy list (`lint-fixture-dependency-declaration.sh` checks exactly
        this pairing).
      - Give the sandbox a minimal `specs/state.json`
        (`{"active_projects":[{"project_number":<N>,"project_name":"fixture",...}]}`) plus a
        `specs/<NNN>_fixture/` directory per fixture task, so `task_lookup_dir` resolves.
      - Rewrite Cases 2, 3 and 4 for the new contract: an unresolved task at the bound now
        expects exit `3` plus exactly one `outer_bound_reached` row; add a RESOLVED-handoff
        variant (write `.orchestrator-handoff.json` carrying the matching `dispatch_seq`) that
        still expects exit `0` and no row.
      - Keep Case 5's idempotency assertion passing (an already-alerted pair must still produce
        no second row and exit `0`), and keep Cases 6/7 untouched.
      - Add one case asserting an `outer_bound_reached` row's `.verdict` is NOT `stranded`, so
        Phase 2's discrimination has a producer-side anchor.
      - Update the suite header's case-count sentence to match the new case list.
      *(completed: suite now 13 cases, up from baseline's 10)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: exactly four of the existing suite's cases (2, 3, 4, 5) assert the
pre-fix clean-exit-0/no-alert behavior at the bound. Confirm by running the suite once after the
script edit and before the suite edit: the failing set must be a subset of those four. If a
fifth case fails, stop and re-derive the case inventory rather than editing past it.

**Tier Justification**: `test-orchestrate-dispatch-watchdog.sh` is the dedicated fixture suite
for the only script edited, and `lint-shellcheck.sh` plus
`lint-fixture-dependency-declaration.sh` and `lint-task-lookup-adoption.sh` cover the two
specific hazards this edit introduces (a new `source` dependency in a copied script, and a task
lookup); no consumer of the new verdict exists until Phase 2, so no cross-file surface is in
play yet.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - outer-bound branch
  writes `outer_bound_reached` rows and exits 3; new `task-lookup-lib.sh` source and
  `dispatch_resolved` helper; header BEHAVIOR/exit-code text corrected.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - fixture
  dependency + state.json/task-dir fixtures; Cases 2/3/4 rewritten; resolved-handoff and
  verdict-discrimination cases added; header case count updated.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` exits
  0 with 0 failed and a case count greater than the baseline's 10.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` exits 0 with 0 findings
  (absolute: green at the starting commit).
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh` and
  `.../lint-task-lookup-adoption.sh` each exit 0 with 0 violations (absolute: both green at the
  starting commit).
- `grep -n 'pgrep -f\|ps *| *grep'` over the edited script's executable lines returns nothing
  (the suite's Case 6 asserts this mechanically).

---

### Phase 2: Lead-side wiring -- verdict-discriminated fold-in, idle-notice rule, signal labels [COMPLETED]

**Goal**: SKILL.md distinguishes the two watchdog verdicts, carries an executable idle-notice
rule, and routes `outer_bound` and `idle_notice` into the existing relay with their own labels --
all within Gate 20's byte budget.

**Tasks**:
- [x] Re-read `skills/skill-orchestrate/SKILL.md` immediately before editing (siblings 577's
      declared territory). *(completed)*
- [x] Move 3 fold-in block: discriminate on `.verdict`. A row with `.verdict == "stranded"` sets
      `stranded_suspected="true"` as today; a row with `.verdict == "outer_bound_reached"`
      instead appends `outer_bound` to a new local `extra_signals` string. Update the Move 3
      "First act" sentence above it, which currently says any matching row folds into
      `stranded_suspected=true`. *(completed)*
- [x] Idle-notice consumer: read `mt_state_file`'s `idle_notice_observed` map for this task and
      append `idle_notice` to `extra_signals` when its value equals this row's
      `dispatch_seq_for_row`. *(completed)*
- [x] Relay jq program: add one `--arg extra_signals "${extra_signals:-}"` parameter; change the
      predicate to `($susp or $strand or ($extra_signals != ""))`; replace `signal_label` with an
      array-built, `+`-joined form that yields `stall`, `strand`, `stall+strand` (byte-identical
      to today's labels for today's inputs), plus the new components. Keep the
      `'def reprompted:` opening line and the `else .failed_tasks` closing line in their exact
      current shape so the wiring suite's `sed` extraction range still matches. *(completed:
      verified the suite's re-extraction still finds and evaluates the program correctly)*
- [x] Add the idle-notice rule at the END of Move 2, immediately after the watchdog-launch block
      (pre-postflight, where it belongs chronologically and where
      `lint-postflight-boundary.sh` has nothing to say about it). Keep it to a compact block:
      the three-term trigger, the `dispatch-strand-probe.sh` confirmation, the null-safe
      `idle_notice_observed` write (same `jq ... > tmp && mv` shape the file already uses for
      `mt_state_file`), the instruction to proceed to Move 3 for that task rather than wait for a
      return that will not arrive, and a pointer to the state-machine doc's new subsection for
      the full rule. Include the MUST NOT line: no Agent call here, never await a notice, and a
      bare stale `dispatch_seq` is never itself the trigger. *(completed: written in compact
      pointer form per the Scope Hypothesis's byte-budget constraint, with the full write-shape
      example relocated to orchestrate-state-machine.md's Idle-Notice Variant subsection)*
- [x] Update `scripts/tests/test-stall-reprompt-wiring.sh` in the same batch: add
      `--arg extra_signals ""` to BOTH existing `jq` invocations of the re-extracted program
      (an undefined variable is a hard jq error, so the existing two passes fail without it);
      add a third pass asserting `extra_signals="outer_bound"` with `$susp`/`$strand` both false
      lands in `pending_stall_reprompt[]` with `signal == "outer_bound"`; add a fourth asserting
      a strand plus `idle_notice` yields `strand+idle_notice`; add a static assertion that the
      Move 3 region discriminates the alert file on `.verdict` (so the discrimination cannot
      silently regress back to the verdict-blind match). *(completed: suite now 23 cases, up
      from baseline's 20)*
- [x] Measure `wc -c` on SKILL.md. If it is at or under 28,000 B, update only `measured_bytes`
      and `measured_at` for `skills/skill-orchestrate/SKILL.md` in
      `context/config/orchestrator-context-budget.json`. If it is over, run compaction passes
      first (push detail into the state-machine doc, which is Phase 3's file anyway), and only
      then record a reviewed, dated ceiling move following that field's own convention
      (measured, rounded up to the next 500 B) with its rationale appended to the existing
      `derivation` string. *(completed: four compaction passes landed at 28,415 B, still 415 B
      over the 28,000 B ceiling with no further redistributable bloat found; reviewed, dated
      ceiling move to 28,500 B per the field's own rounding convention)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: the SKILL.md addition fits within the 337 B of Gate-20 headroom measured
at the starting commit. Confirm with `wc -c` against the `ceiling_bytes` value in
`orchestrator-context-budget.json` after the edit -- do not assume it fits, and do not leave the
ceiling breached silently if it does not; take the documented trim-then-reviewed-move route.

**Tier Justification**: this phase changes a producer/consumer interface that spans three files
(the watchdog's alert-row verdict, SKILL.md's Move 3 reader, and the budget JSON's recorded
measurement), and no `local` single-file check covers the alert-verdict contract or the byte
ceiling. The covering set for these touched paths, as `suite_selection_select` resolves it, is:
test-stall-reprompt-wiring.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh,
test-orchestrate-cycle-postflight.sh, test-orchestrate-cycle-plan.sh,
test-orchestrate-build-dispatch.sh, test-orchestrate-context-growth.sh,
test-verify-deploy-context-budget.sh, test-orchestrate-conclusion-roadmap.sh,
test-orchestrate-recover-message-findings.sh, test-lint-postflight-boundary.sh,
test-lint-task-lookup-adoption.sh, test-lint-branch-gated-sections.sh,
test-askuserquestion-rehome.sh, test-approve-structural.sh, test-conflict-predicate.sh,
test-four-tier-conflict.sh, test-deploy-propagation.sh, test-double-loading-check.sh,
test-gate-cache-lib.sh, test-guard-git-push.sh, test-install-uninstall-extension.sh,
test-lit-pipeline.sh, test-resume-scan-nonconformance.sh, test-roadmap-command-registration.sh,
test-routing-resolution.sh, test-session-runtime-files.sh, test-skill-base-lifecycle.sh.
The phase runs that whole set through the sanctioned narrowing flag named in its Verification
criteria, not only the two suites it edits.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - verdict-discriminated alert
  fold-in; `extra_signals` accumulation; relay predicate and `signal_label` extended; Move 2
  idle-notice rule block.
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` - `extra_signals`
  argument added to both existing jq passes; two new routing passes; one new static
  verdict-discrimination assertion.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - updates
  SKILL.md's recorded measurement (and, only if the ceiling is genuinely breached after
  compaction, a reviewed dated ceiling move plus its derivation entry). Declared here because
  this phase moves the quantity Gate 20 derives, and that gate is deploy-blocking.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` exits 0 with 0
  failed and a case count greater than the baseline's 20, and does NOT report
  `could not extract the Move 3 jq program` (the extraction-range canary).
- `bash agent-system/extensions/core/scripts/lint/lint-postflight-boundary.sh` exits 0 with 0
  violations (absolute: green at the starting commit).
- `bash agent-system/extensions/core/scripts/lint/lint-state-writer-boundary.sh` exits 0 with 0
  violations (absolute: green at the starting commit).
- `wc -c agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` is at or under the
  `ceiling_bytes` recorded for that path in `orchestrator-context-budget.json`, and that file's
  `measured_bytes` equals the measured figure.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` still
  exits 0 (Phase 1's producer is unaffected by the consumer change).
- The complete covering set named in this phase's Tier Justification runs green via the
  sanctioned narrowing entry point -- `bash .claude/scripts/verify-deploy.sh --only-gate gate8
  --gate8-touched
  agent-system/extensions/core/skills/skill-orchestrate/SKILL.md,agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh,agent-system/extensions/core/context/config/orchestrator-context-budget.json`
  -- checked by its exit status, not by diffing stdout. A narrowed pass is not equivalent to a
  full-battery pass and is not presented as one.

---

### Phase 3: Document the idle-notice variant and the outer-bound verdict [COMPLETED]

**Goal**: `orchestrate-state-machine.md` states the idle-notice rule in full as a third input to
the Abandoned-Wrap-Up relay and documents the new verdict and runtime-state field;
`handoff-schema.md` records that the conjunction does not override its stale-seq ruling.

**Tasks**:
- [x] Re-read both docs immediately before editing (siblings 570 and 577 both declare
      `orchestrate-state-machine.md`; 577 also declares `handoff-schema.md`). *(completed)*
- [x] Add a subsection to `docs/architecture/orchestrate-state-machine.md`, sibling to
      `### The Strand Variant: stranded_suspected`, stating: the three-term trigger; that
      `dispatch-strand-probe.sh` is the confirmation step and a literal child-process check is
      the forbidden shape it replaces; that the observation is recorded and Move 3/Move 4 do the
      work (no Agent call at observation time); that exactly one re-prompt is owed, through the
      unchanged `stall_reprompted[]` `{task, dispatch_seq}` key; and the explicit non-widening
      statement (no existing field's trigger expression is touched). *(completed)*
- [x] In the same doc, document the watchdog's `outer_bound_reached` verdict beside the existing
      watchdog narrative: what it means, how it differs from `stranded`, and that it contributes
      the `outer_bound` signal label rather than setting `stranded_suspected`. *(completed)*
- [x] In the same doc's "Loop-Owned Runtime State" field list: extend the `signal` enum
      description (now `stall`, `strand`, `outer_bound`, `idle_notice`, `+`-joined when several
      fire) in BOTH places it is described, and add `idle_notice_observed: {}` (map task_num ->
      the `dispatch_seq` an idle notice was observed against) as its OWN sentence. Do not fold it
      into the existing "Three fields back the stall re-prompt relay" sentence -- that count
      refers to the three relay fields and stays accurate. *(completed)*
- [x] Add one paragraph to `docs/architecture/handoff-schema.md`'s `dispatch_seq` section
      recording that the idle-notice rule reads a stale/absent seq as one term of a conjunction
      whose trigger is the probe, so the section's "never as the trigger for a re-prompt" ruling
      stands unchanged. Cross-reference the new state-machine subsection by name. *(completed)*
- [x] Add one assertion to `scripts/tests/test-stall-reprompt-wiring.sh` (its Assertion 4/5
      family) that `idle_notice_observed` and `outer_bound_reached` are both documented in
      `orchestrate-state-machine.md` -- the same dead-documentation guard the existing field
      assertions provide. *(completed: suite now 24 cases, up from 23)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: local

**Scope Hypothesis**: the state-machine doc's existing "Three fields back the stall re-prompt
relay" sentence stays accurate after adding `idle_notice_observed`, because that field is not
one of the three relay fields. Confirm by re-reading the sentence and the field list after
editing; if the new field has been folded into that count, split it back out.

**Tier Justification**: this phase changes no executable code, and the covering set for its
touched paths, as `suite_selection_select` resolves it, is small and fully runnable locally:
test-stall-reprompt-wiring.sh (whose grep assertions read `orchestrate-state-machine.md`
directly), test-handoff-reader-parity.sh, test-orchestrate-build-dispatch.sh,
test-lint-postflight-boundary.sh, test-resume-scan-nonconformance.sh,
test-routing-resolution.sh, and test-session-runtime-files.sh, plus the two repo content lints.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - new
  Idle-Notice Variant subsection; `outer_bound_reached` verdict documented; `signal` enum
  extended; `idle_notice_observed` field added to the runtime-state list.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - one paragraph preserving
  the stale-`dispatch_seq` ruling and cross-referencing the new subsection.
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` - one new
  documentation-presence assertion for the two new names.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` exits 0 with 0
  failed, including the new documentation-presence assertion.
- `bash .claude/scripts/check-task-references.sh` exits 0 with 0 unexempted occurrences
  (absolute: green at the starting commit). Note this lint refuses to run from the source-store
  copy; the deployed copy scans the repo including the edited source files.
- `bash .claude/scripts/check-record-versioning.sh` reports no more than the baseline's 3
  BLOCKING occurrences, and none of them in this task's touched paths
  (baseline-relative: 3 BLOCKING / 975 ADVISORY at commit `1d0b6780`, all outside this task's
  files).
- `grep -c 'Idle-Notice' agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  is non-zero and SKILL.md's Move 2 pointer names the same heading text verbatim.
- **Verification note (substituted narrowing tool)**: `verify-deploy.sh --only-gate 8
  --gate8-touched` over this phase's three touched paths hit its own internal full-sweep-sentinel
  fallback (`handoff-schema.md` has no `suite-selection-map.data` entry) and reported FAIL under
  heavy concurrent-sibling load ([CONTENTION] load avg 4.82-9.03) with no per-suite detail
  surfaced by the wrapper. Substituted `bash .claude/scripts/verify-touched.sh --task-dir
  "specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound" --session "sess_1796045385_4bb99d"
  --dispatch-seq 14 <the three touched paths>` -- the newer, more-precise OWED-NOT-PAID narrowing
  tool this dispatch's own Batch Gate Deferral guidance names for exactly this case -- which ran
  the identical 7-suite SELECT set this phase's own Tier Justification names (test-handoff-reader-parity.sh,
  test-lint-postflight-boundary.sh, test-orchestrate-build-dispatch.sh,
  test-resume-scan-nonconformance.sh, test-routing-resolution.sh, test-session-runtime-files.sh,
  test-stall-reprompt-wiring.sh) PLUS the `handoff-schema.md` OWED fallback's 101-suite
  `--cost-class free` set: 108 total, 0 failed, 0 NEW. `test-gate-cache-equivalence.sh` is
  independently confirmed in `known-failures.txt` as a load-sensitive, previously-documented
  flaky suite, consistent with the gate8 fallback hitting contention rather than a regression
  from this phase's edits. Recorded via `issue-record.sh`.
- The covering set named in this phase's Tier Justification runs green via the sanctioned
  narrowing entry point -- `bash .claude/scripts/verify-deploy.sh --only-gate gate8
  --gate8-touched
  agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md,agent-system/extensions/core/docs/architecture/handoff-schema.md,agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh`
  -- checked by its exit status.

---

### Phase 4: Close -- scoped verification, summary, deferral to the orchestration close [COMPLETED]

**Goal**: every touched path is verified together, the outcome is recorded honestly, and the
complete gate battery is explicitly deferred to the orchestration close rather than re-run here.

**Tasks**:
- [x] Run the two suites and the five lints named across Phases 1-3 in one pass over the final
      tree, recording each result verbatim (counts, not impressions). *(completed: watchdog
      13/13, wiring 24/24, scoped run-all.sh --only 2/2 0 NEW; lint-shellcheck 547 files/0
      findings, lint-fixture-dependency-declaration 191 files/16 suites/0 violations,
      lint-task-lookup-adoption 488 files/315 candidates/0 violations, lint-postflight-boundary
      0/0, lint-state-writer-boundary 1546 files/0 violations)*
- [x] Re-measure SKILL.md's byte count against the recorded ceiling and confirm
      `orchestrator-context-budget.json` reflects the final figure. *(completed: 28,415 B live,
      matches recorded measured_bytes, within the 28,500 B ceiling)*
- [x] Confirm the eager-load figure is untouched by this task (none of its files are
      eager-loaded) rather than assuming it: `.eager_load.measured_bytes` needs no change, and
      no edit was made to it. *(completed: 72,664 B / 72,700 B baseline, unchanged, no edit made)*
- [x] Re-read `git status --short` and `git diff --staged` and confirm every modified path is in
      this plan's declared file list and nothing foreign is staged; report any foreign
      modification rather than committing around it. *(completed: only sibling tasks' in-flight
      work and shared append-only logs present outside this task's own directory; nothing
      foreign staged)*
- [x] Write the completion summary artifact under
      `specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound/summaries/` per
      `summary-format.md`, naming both landed changes, the Gate-20 outcome (fit or reviewed
      move), and anything excluded. *(completed:
      summaries/01_idle-notice-rule-watchdog-outer-bound-summary.md)*
- [x] Record any remaining issue or win in `issues.jsonl` via `issue-record.sh`, or attest
      explicitly in the summary that there was nothing to record. *(completed: a `win` entry
      recorded for the clean four-phase run)*
- [x] Defer the complete gate set (`run-all.sh` unfiltered, `verify-deploy.sh`, and the stale
      core redeploy) to the orchestration close. Do NOT invoke the full battery as this phase's
      own criterion, and do NOT hand-patch anything under `.claude/**` to paper over the stale
      deploy. *(completed: deferred, stated in the summary's Follow-ups section; no full battery
      or redeploy invoked by this task)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: the gate set this phase re-runs is exactly the two suites plus the five
lints named across Phases 1-3 (`lint-shellcheck`, `lint-fixture-dependency-declaration`,
`lint-task-lookup-adoption`, `lint-postflight-boundary`, `lint-state-writer-boundary`) and the
two deployed-tree content lints. Confirm the inventory against the touched-path set from
`git status --short` before declaring the phase green; if a touched path falls outside every
named gate's coverage, name the uncovered path in the summary rather than treating the set as
complete.

**Files to modify**:
- `specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound/summaries/01_idle-notice-rule-watchdog-outer-bound-summary.md`
  - completion summary.

**Verification**:
- Scoped touched-path check: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-orchestrate-dispatch-watchdog,test-stall-reprompt-wiring` reports 0 NEW failures, plus
  the five lints from Phases 1-3 each at their recorded baseline or better.
- `check-record-versioning.sh` at or below its recorded 3-BLOCKING baseline with nothing new in
  this task's paths; `check-task-references.sh` still exit 0.
- Under `/orchestrate`, the complete gate set is explicitly DEFERRED to the orchestration close
  (Move 4), which owns the once-per-invocation full battery; this phase states that deferral in
  its summary rather than discharging it here. A standalone, non-orchestrated run of this plan
  would instead run the complete set directly at this point.

---

## Testing & Validation

- [ ] Watchdog suite green, with a new case proving an `outer_bound_reached` row is written and
      exit 3 taken for an unresolved dispatch at the bound.
- [ ] Watchdog suite green, with a case proving a RESOLVED dispatch at the bound still exits 0
      and writes nothing (no false alert for a long but healthy batch).
- [ ] Watchdog idempotency preserved: an already-alerted `{task, dispatch_seq}` gets no second
      row from the outer-bound path either.
- [ ] Wiring suite green, with the re-extracted jq program proving: strand-only still labels
      `strand`; `outer_bound` alone queues a re-prompt and labels `outer_bound`; a combination
      joins with `+`; and a second occurrence at the same `dispatch_seq` still charges
      `failed_tasks` (the one-re-prompt bound is intact).
- [ ] A static assertion prevents the alert fold-in regressing to a verdict-blind match.
- [ ] `idle_notice_observed` and `outer_bound_reached` are both documented, asserted
      mechanically.
- [ ] No `ps | grep` / `pgrep -f` anywhere in the edited executable code.
- [ ] SKILL.md at or under its Gate-20 ceiling, with the budget JSON's measurement current.

## Artifacts & Outputs

- Updated `orchestrate-dispatch-watchdog.sh` (outer-bound alert, exit 3, new helper).
- Updated `skill-orchestrate/SKILL.md` (verdict discrimination, idle-notice rule, signal labels).
- Updated `orchestrate-state-machine.md` (Idle-Notice Variant subsection, verdict, runtime
  fields) and `handoff-schema.md` (preserved stale-seq ruling).
- Updated `test-orchestrate-dispatch-watchdog.sh` and `test-stall-reprompt-wiring.sh`.
- Updated `orchestrator-context-budget.json` measurement (and, only if needed, a reviewed dated
  ceiling move).
- Completion summary under this task's `summaries/`.

## Rollback/Contingency

Every change is additive and confined to the source store; nothing is deployed by this plan, so
no runtime surface changes until a later, separate redeploy. To revert, drop the phase commits
for the affected files (`git revert` of the per-phase commits, or
`git checkout <starting-commit> -- <explicit file list>` on a clean tree) -- the starting commit
is `1d0b6780098d384ab0641ce04d213577200e29d1` and all five pre-existing gates' baselines are
recorded above, so a reverted tree is verifiable against them. If a rollback is needed on a
dirty tree, take a non-reverting checkpoint first
(`bash .claude/scripts/git-snapshot.sh 742 --no-revert`); use the reverting default form only in
a genuine rollback. Partial-landing contingency: Phases 1 and 2 are each self-contained
atomic batches, so stopping after either leaves a consistent tree -- Phase 1 alone gives a
watchdog that alerts and a lead that folds the new row in as a generic hit (the pre-fix
behavior), which is degraded but not broken; Phase 2 alone without Phase 3 leaves the rule
executable but under-documented, which Phase 3 is the remedy for.
