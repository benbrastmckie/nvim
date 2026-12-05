# Research Report: Task #609

**Task**: 609 - Stop a pending user question from charging its own task into failed_tasks and killing its dependents
**Started**: 2026-11-30T16:00:00Z
**Completed**: 2026-11-30T16:40:00Z
**Effort**: medium
**Dependencies**: 534, 543, 547, 577 (all resolved out of `active_projects` — no longer blocking)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`,
  `scripts/orchestrate-cycle-plan.sh`, `scripts/tests/test-orchestrate-cycle-postflight.sh`,
  `scripts/tests/test-orchestrate-cycle-plan.sh`, `skills/skill-orchestrate/SKILL.md`,
  `docs/architecture/orchestrate-state-machine.md`, `scripts/lib/phase-heading-patterns.sh`,
  `context/formats/plan-format.md`
- Git history: `git log` / `git show` on the above files and on `specs/609_.../`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Remedy (i) is already implemented and live in the source store.** Commit `9be017d79`
  ("task 609: stop a pending user question charging its own task into failed_tasks", session
  `sess_1794443741_dfbfd2`, 2026-11-11) added the exact gate the dispatch's remedy (i) describes
  to `orchestrate-cycle-postflight.sh`'s charge site, with off-schema preserved as an exemption
  from the exemption. This is the SAME task number (609) in an earlier round — the task record
  was later re-created with an identical description for a second round of "remaining
  hardening," per the dispatch's own NOTE.
- **Remedy (iii)'s safety net is confirmed to exist and has since been hardened further** by task
  577 (completed 2026-11-30, same day as this dispatch): `orchestrate-cycle-plan.sh`'s
  `needs_human` bucket arm charges `failed_tasks`, and now additionally withholds that charge for
  one cycle while an aux remedy (`aux_emit_kind[t]`) is in flight for the same task — a direct
  generalization of the `ask_user` non-charge reasoning to the "remedy in flight" case.
- **Remedy (ii) (clear-on-answer) was not adopted**, consistent with the dispatch's own caution
  about the decision-writer's single-responsibility contract. The chosen design is instead
  (i) + (iii): never charge while a question is pending or a remedy is in flight, and let the
  one safety-net site charge if it is genuinely never resolved.
- **Both documentation sites named in Acceptance already state the chosen rule.**
  `docs/architecture/orchestrate-state-machine.md`'s "What may be charged to `failed_tasks`, and
  by whom" section (under "Consolidated Output and Exit-Status Resolution") and
  `skills/skill-orchestrate/SKILL.md`'s Move 3 bookkeeping block both document the `ask_user`
  non-charge, the off-schema exemption-from-the-exemption, and the `needs_human` safety net —
  including the one-cycle aux-remedy withhold added by task 577.
- **Acceptance's first regression-test clause is already satisfied.** A test block in
  `test-orchestrate-cycle-postflight.sh` ("regression (ask_user charge)") covers exactly the
  three required cases: (a) `blocked` + `user_decision` → not charged, (b) `blocked` with no
  `user_decision` → still charged, (c) off-schema + `user_decision` → still charged.
- **Acceptance's second clause — a case proving a dependent is not declared unreachable while
  its predecessor's user question is pending — is NOT yet tested anywhere.** No fixture in
  `test-orchestrate-cycle-plan.sh` (or any other test file) exercises a predecessor with status
  `blocked` that is absent from `failed_tasks` as the DEPENDENCY of another task. This is the one
  concrete, unambiguous gap against the stated Acceptance criteria.
- **The phase-marker retraction half ("ALSO IN SCOPE") is confirmed unaddressed.** No file in
  `orchestrate-cycle-plan.sh`, `orchestrate-build-dispatch.sh`, `orchestrate-cycle-postflight.sh`,
  or `orchestrate-record-decision.sh` contains any `[BLOCKED]`-phase-heading handling. This
  remains an open design decision, not merely an untested path.
- **File-scope mismatch**: task 609's declared `file_scope` names only
  `orchestrate-cycle-postflight.sh`, its test file, `SKILL.md`, and the state-machine doc. The one
  concrete gap identified above (the dependent-propagation regression test) lives in
  `orchestrate-cycle-plan.sh` / `test-orchestrate-cycle-plan.sh`, which are OUTSIDE that
  `file_scope`. The plan phase needs to either request a `file_scope` amendment
  (`update-task-status.sh --file-scope-add`) or justify writing there under the existing scope.

## Context & Scope

This is a second research round on task number 609. The task directory's `reports/`, `plans/`,
and `summaries/` subdirectories are empty and `state.json`'s `artifacts: []` for this task
confirms a fresh round: the task record visible today (created in session
`sess_1796045385_4bb99d_609`, `last_updated: 2026-11-30T15:58:14Z`) has the identical
description text as the dispatch file, and is a re-creation of the same defect class the task
number 609 already closed one round of (session `sess_1794443741_dfbfd2`, committed
2026-11-11). `git log --all | grep -i "task 609"` shows two unrelated lineages sharing the
number 609: a May-2026 "context-protection" task (archived, irrelevant here) and the
November-2026 ASK_USER_CHARGED_TO_FAILED_TASKS lineage this report concerns.

The dispatch's own NOTE anticipates this: "the charge site was already corrected... This record
is about the REMAINING hardening." The scope of this research was therefore to re-derive,
file-by-file, exactly which parts of that remaining hardening are done and which are not —
rather than assume either the pre-fix or post-fix shape, per the dispatch's explicit instruction.

## Findings

### Codebase Patterns

**Verdict resolution (`orchestrate-cycle-postflight.sh`, "Verdict resolution" block, ~line
2062).** `ask_user` is resolved first, ahead of every dispatch_status-derived branch, whenever a
`user_decision` payload is found on the handoff or `.return-meta.json`. This part of the
mechanism was never broken — `ask_user` has always taken precedence for the *verdict* field; the
defect was always in the SEPARATE charge site below, as the dispatch's own write-up describes.

**The charge site itself** (WORK (j), ~line 2652) now reads:

```bash
if [ "$offschema_dispatch_status" = "true" ] \
   || { [ "$verdict" != "ask_user" ] \
        && { [ "$dispatch_status" = "failed" ] || [ "$dispatch_status" = "blocked" ]; }; }; then
  jq --argjson t "$task_number" '.failed_tasks = ((.failed_tasks // []) + [$t] | unique)' ...
fi
```

This is remedy (i) verbatim: off-schema is checked first and unconditionally charges; otherwise a
`failed`/`blocked` `dispatch_status` charges UNLESS the verdict is `ask_user`. The surrounding
comment block (lines ~2633–2651) states the exact reasoning the dispatch gives: retraction
asymmetry (nothing on the answer-relay path ever un-charges an entry), and that the never-answered
case is deliberately left to the triage-classify/needs_human safety net rather than duplicated
here.

**The needs_human safety net (`orchestrate-cycle-plan.sh`, `needs_human)` bucket arm, ~line
2240).** Confirmed live: `orchestrate-triage-classify.sh` classifies a still-blocked,
still-unanswered task `needs_human` (its own documented Decision table, e.g. "blocked, handoff
blockers present … → needs_human"), and `orchestrate-cycle-plan.sh`'s bucketing loop charges
`failed_tasks` in that branch — UNLESS `aux_emit_kind[t]` is non-empty for this same task this
same cycle (an aux remedy — `blocker-research`/`drift-inspection`/`plan-revision` — was just
prepared), in which case the charge is withheld for exactly one cycle and a `blocked[]` row names
the in-flight remedy instead. This is task 577's own addition (completed 2026-11-30, same session
batch as this dispatch), explicitly built as "reuses the `ask_user` exemption's own reasoning" per
the comment at that call site and per `orchestrate-state-machine.md`'s own cross-reference.

**Dependency propagation (`compute_dependency_verdict()` in `orchestrate-cycle-plan.sh`, ~line
1687).** `has_failed_pred` is set `true` only when a predecessor is (a) terminal and not
`completed`, or (b) present in `failed_tasks_json`. `is_terminal_status()` deliberately excludes
`blocked` (only `completed|abandoned|expanded` are terminal). So a predecessor sitting at status
`blocked` with a pending, unanswered `ask_user` question — NOT yet in `failed_tasks` because of
the fix above — correctly falls through to the "predecessor is live and non-terminal" branch and
is classified `pending_preds_in_batch`/`pending_preds_out_of_batch`, never `has_failed_pred`. This
is the mechanism that makes the Acceptance's second clause true TODAY, as a logical consequence
of the charge-site fix — but no test exercises it directly (see below).

**Documentation.** `docs/architecture/orchestrate-state-machine.md`'s "What may be charged to
`failed_tasks`, and by whom" section (lines ~911–986, under "Consolidated Output and Exit-Status
Resolution" → "Dependency Gating Model") states the chosen rule in full: the `ask_user`
non-charge, the off-schema exemption-from-the-exemption, the `needs_human` safety net, the
one-cycle aux-remedy withhold, the per-cycle re-derivation of dependency-tagged charges, the
per-cycle reaffirmation of persisted exclusions, and the `file_scope` release on a charged task.
`skills/skill-orchestrate/SKILL.md`'s Move 3 code block carries an inline comment making the same
point at the call site (`"Not charged to failed_tasks even on a failed/blocked dispatch_status
... full rationale in orchestrate-state-machine.md's 'What may be charged to failed_tasks'
section"`). Both Acceptance-named documentation sites are current and accurate.

**Regression test coverage — first Acceptance clause.** `test-orchestrate-cycle-postflight.sh`
("Regression: a pending user_decision is not charged into failed_tasks (and off-schema still
is)", ~line 2778) has three cases: (a) `blocked` + `user_decision` → verdict `ask_user`, NOT
charged; (b) `blocked`, no `user_decision` → still charged; (c) off-schema status + `user_decision`
→ `halt=true`, still charged. This is exactly the first half of the Acceptance criterion,
already passing on today's code (i.e., it is a confirming test now, not a currently-failing
regression test — the defect it guards against was fixed in the earlier round).

**Regression test coverage — second Acceptance clause (GAP).** `grep -n "ask_user"
scripts/tests/test-orchestrate-cycle-plan.sh` and the same for
`test-orchestrate-triage-classify.sh` both return zero matches. No fixture anywhere constructs a
predecessor with status `blocked` (absent from `failed_tasks`) as the `dependencies[]` entry of
a second task, to confirm the second task is NOT routed to `blocked[]` with the
"predecessor...can never proceed" reason and instead waits normally. The nearest existing
fixtures (Group 38, Group 40 Case I) use a `blocked` status only for the task being classified
itself, never as another task's live predecessor. This is a genuine, concrete, currently-untested
path — not a defect (the code is almost certainly correct, by the `compute_dependency_verdict()`
read above), but exactly the kind of "proving" case the Acceptance text asks for and that does
not yet exist.

**Phase-marker retraction (ALSO IN SCOPE) — confirmed open.** `grep -rn "\[BLOCKED\]"` across
`orchestrate-cycle-plan.sh`, `orchestrate-build-dispatch.sh`, `orchestrate-cycle-postflight.sh`,
and `orchestrate-record-decision.sh` returns nothing. `plan-format.md` (lines ~1283–1340)
confirms a `[BLOCKED]` phase heading is something an implementation agent writes directly into
the plan file when escalating a blocking decision gate, and that a `[BLOCKED]` phase is excluded
from the hard-mode per-phase selector's enterability predicate. Nothing in the orchestrate loop
reads a plan file's phase headings at verdict/decision-record time, and nothing retracts a
`[BLOCKED]` heading once the question it was raised by is answered. This is a decision that has
not been made, not merely an unimplemented remedy for an already-made decision.

### External Resources

Not applicable — this is a closed-corpus, codebase-only investigation (meta/agent-system task
type); no external documentation or library research was relevant.

## Recommendations

1. **Treat remedy (i) and the `needs_human` safety net (remedy iii) as DONE; do not re-implement
   them.** Re-deriving and then re-patching an already-correct charge site risks introducing a
   regression or duplicate logic. The plan phase should open by confirming (as this report did)
   that the current source-store shape already matches the chosen design, and scope all new work
   to the two gaps below.
2. **Write the missing dependency-propagation regression test in `test-orchestrate-cycle-plan.sh`.**
   Construct a fixture: task A with `status: "blocked"`, a `user_decision`-shaped prior dispatch
   (or, more simply, a seeded `mt_state_file` where A is NOT in `failed_tasks` and is non-terminal),
   and task B with `dependencies: [A]`. Assert B does not appear in `blocked[]` with the
   `has_failed_pred` reason text, and instead appears in `deferred[]`/stays pending (in-batch) or
   gets a `pending_preds_out_of_batch`-style row (out-of-batch) — whichever matches B's batch
   membership in the fixture. A companion negative control (A genuinely IN `failed_tasks`) should
   confirm B IS blocked in that case, to prove the test discriminates.
3. **Request a `file_scope` amendment before writing that test**, since
   `orchestrate-cycle-plan.sh`/`test-orchestrate-cycle-plan.sh` are outside task 609's declared
   `file_scope`. `scripts/update-task-status.sh ... --file-scope-add '["agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh"]'`
   is the sanctioned mechanism (state-management.md). `orchestrate-cycle-plan.sh` itself likely
   needs no code change (the mechanism already works) — only its test file needs the addition,
   which narrows the scope amendment needed.
4. **Settle the phase-marker question explicitly, then implement the chosen answer.** The
   candidate owner is `skill-orchestrate/SKILL.md`'s Move 4 (where the answer is already recorded
   via `orchestrate-record-decision.sh`), not `orchestrate-record-decision.sh` itself — extending
   that script's write target would conflict with its documented single-responsibility contract
   in the same way remedy (ii) would have for `failed_tasks`. A plausible shape: after
   `orchestrate-record-decision.sh` succeeds for a given task, Move 4 greps that task's current
   plan file for a `[BLOCKED]` phase heading (`scripts/lib/phase-heading-patterns.sh`'s grammar)
   and, if found, rewrites it to `[NOT STARTED]` (the same recovery value an operator used by hand
   in the observed instance) via a small, single-purpose helper — not an inline sed in SKILL.md's
   fenced block, to keep the same testability discipline the rest of this mechanism has. This is a
   decision for the plan phase to make explicitly and record, not something this research report
   should pre-empt.
5. **Do not revisit remedy (ii).** The existing documentation's framing (asymmetry of retraction)
   is a sufficient recorded rationale for not extending `orchestrate-record-decision.sh`'s write
   target; no further record of rejecting it is needed beyond what already exists.

## Decisions

- **Remedies (i) and (iii) are confirmed already implemented** in the current source store
  (`agent-system/extensions/core/`), via commit `9be017d79` (task 609's own earlier round) and
  task 577 (completed the same day as this dispatch). No further code change is needed at either
  site.
- **Remedy (ii) (clear-on-answer) is confirmed NOT adopted**, and this research treats that as the
  settled design rather than an open question — the chosen combination is "never charge while
  pending/in-flight" (i, iii) plus "the safety net is the single eventual charge site," not
  "charge then retract."
- **The Acceptance criterion's first regression-test clause is satisfied by existing test
  coverage**; no new test is needed for the "blocked+user_decision not charged, off-schema still
  charged" case.
- **The Acceptance criterion's second regression-test clause (dependent not written off while
  pending) is the primary remaining code-adjacent deliverable** for this task's plan phase.
- **The phase-marker retraction question is unresolved and is this task's second remaining
  deliverable** — a decision plus its implementation, not merely a test.

## Risks & Mitigations

- **Risk**: a plan phase, trusting the dispatch's framing that "every blocking AskUserQuestion...
  kills its own task," could re-implement remedy (i) or (iii) from scratch, producing a duplicate
  or conflicting charge-site change. **Mitigation**: this report documents the exact current
  shape of both sites with line-anchored evidence; the plan should diff against that rather than
  re-deriving from the dispatch's narrative alone.
- **Risk**: writing the dependency-propagation test inside the declared `file_scope`'s four files
  only, to avoid a scope amendment, could produce an awkwardly-indirect test (e.g., asserting the
  postflight-level non-charge and reasoning informally about `compute_dependency_verdict()`
  instead of exercising it). **Mitigation**: request the narrow, single-file `file_scope`
  amendment (test file only) rather than contorting the test to fit the wrong file.
- **Risk**: the phase-marker remedy, if implemented inside `orchestrate-record-decision.sh`,
  would extend a script whose header comment explicitly states single-responsibility
  ("Single responsibility: append exactly one schema-valid entry to that task's
  .decisions.json... NEVER an object wrapper"). **Mitigation**: site the new behavior in Move 4
  of `skill-orchestrate/SKILL.md` (already in this task's `file_scope`) calling a new, separate
  helper script, rather than widening `orchestrate-record-decision.sh`'s contract.
- **Risk**: a future defect-detection pass (like the one that created today's task 609) could
  re-propose this same defect class a third time if it only searches OPEN tasks for duplicates —
  the audit_verdict on today's task record shows no duplicate-of-closed detection against the
  already-completed November round. This is a gap in the proposal-audit mechanism itself, out of
  this task's `file_scope`, but worth flagging for `/telemetry --meta` or a future task.

## Context Extension Recommendations

- **Topic**: none identified as missing. `docs/architecture/orchestrate-state-machine.md`'s
  "What may be charged to `failed_tasks`, and by whom" section already comprehensively documents
  this exact mechanism; no new context file is needed.

## Appendix

- Search queries / commands used:
  - `grep -n "failed_tasks" scripts/orchestrate-cycle-postflight.sh`
  - `grep -n "has_failed_pred\|pending_ask_user\|non-completed terminal status" scripts/orchestrate-cycle-plan.sh`
  - `grep -n "needs_human" scripts/orchestrate-cycle-plan.sh scripts/orchestrate-triage-classify.sh`
  - `grep -n "What may be charged to failed_tasks" docs/architecture/orchestrate-state-machine.md`
  - `grep -n "ask_user" scripts/tests/test-orchestrate-cycle-postflight.sh scripts/tests/test-orchestrate-cycle-plan.sh scripts/tests/test-orchestrate-triage-classify.sh`
  - `grep -rn "\[BLOCKED\]" scripts/orchestrate-cycle-plan.sh scripts/orchestrate-build-dispatch.sh scripts/orchestrate-cycle-postflight.sh skills/skill-orchestrate/SKILL.md`
  - `git log --oneline --all | grep -i "task 609"`; `git log -L 2648,2657:... ` on the charge site
  - `python3 -c "json.load(open('specs/state.json'))"` for task 609/577/534/543/547 status checks
- References:
  - `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (charge site, ~2633–2657)
  - `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` (`compute_dependency_verdict`, ~1687–1734; `needs_human` arm, ~2240–2261)
  - `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (~881–989)
  - `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (Move 3)
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` (~2766–2866)
  - `agent-system/extensions/core/context/formats/plan-format.md` (~1283–1340)
  - `specs/577_aux_revision_cannot_clear_handoff_blocker/summaries/01_aux-revision-handoff-blocker-supersession-summary.md`
  - Commit `9be017d793970fec941ff253d8d2666fcebe096c`
