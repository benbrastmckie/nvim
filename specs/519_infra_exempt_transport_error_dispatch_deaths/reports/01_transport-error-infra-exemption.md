# Research Report: Infra-exempt transport-error dispatch deaths

**Task**: 519 - Infra exempt transport error dispatch deaths
**Started**: 2026-11-27T17:29:28Z
**Completed**: 2026-11-27T18:10:00Z
**Effort**: ~1.5 hours
**Dependencies**: None (no `dependencies` declared; overlapping-but-unordered file territory with
tasks 501, 472, 476, 448 per the dispatch's Territory block — admission-ordered, not blocking)
**Sources/Inputs**:
- Codebase: `scripts/orchestrate-cycle-postflight.sh`, `scripts/orchestrate-recover-outcome.sh`,
  `scripts/orchestrate-cycle-plan.sh`, `skills/skill-orchestrate/SKILL.md`,
  `agents/planner-agent.md`, `scripts/tests/test-orchestrate-cycle-postflight.sh`,
  `context/patterns/infra-failure-discrimination.md`
- Durable evidence: `specs/events.jsonl` (3 named event ids), 3 named `issues.jsonl` entries
  (tasks 408, 464, 478)
- Three closed records' artifacts (read in full, not re-derived from the task description):
  `specs/archive/426_recovery_declined_cannot_tell_stall_from_agent_fault/`,
  `specs/archive/428_enforce_planner_agent_terminal_write/`,
  `specs/archive/258_fix_postflight_recovery_decline_attribution/`
**Artifacts**: `reports/01_transport-error-infra-exemption.md` (this report)
**Standards**: report-format.md, source-store-deploy-boundary.md,
no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md

## Executive Summary

- The decline's premise is **refuted by durable evidence this report independently re-verified**:
  `specs/events.jsonl`/`issues.jsonl` for tasks 408, 464, 478 show `RECORD-TIME CORROBORATION:
  none found` at the moment the defect was recorded, yet all three dispatches reached
  `status: planned` within 2–8 minutes of that record on a plain retry — the opposite of "not
  evidence of recoverable, work-intact failure."
- The root cause is a code-level conjunction, not a documentation gap: the sole infra-exemption
  check (`orchestrate-cycle-postflight.sh`'s WORK (d) infra-failure-discrimination block,
  ~line 1214) requires `transport_error=true AND meta_touched=false`. Every agent's own Stage 0
  contract writes `.return-meta.json` with `status: "in_progress"` **before any substantive
  work**, so `meta_touched` is `true` for essentially every real transport death that occurs
  after the agent's first tool call — making the exemption nearly unreachable for exactly the
  failure mode this task's incident measured.
- This is a **documented, deliberate** tradeoff, not an oversight:
  `context/patterns/infra-failure-discrimination.md` names it explicitly as an "Accepted residual
  false-negative" and states the conservative rationale. Task 519's counter-evidence (3/3
  first-retry successes in one batch) is new information against that documented rationale, not
  a previously-unconsidered case.
- The two prior closed records this task's description names (426, 428) are each confirmed, by
  reading their artifacts, to have left the cycle-charge/`failed`-verdict trigger **untouched by
  design** — 426 narrowed the RECOVERY_DECLINED arm's *message and attribution*, 428 resolved
  documentation-only. Neither contradicts this report; both corroborate that this trigger has
  never actually been revisited.
- **Recommended remedy**: postflight-side only. Widen the infra-exemption's OR-clause with one
  new disjunct keyed on the *same* already-strict `transport_error` signal plus
  `decline_reason == STATUS_IN_PROGRESS` (the RECOVERY_DECLINED arm's own discriminator,
  already in scope at that line) plus absence of the record-time stall/strand corroboration
  task 426 already computes — never on `status=in_progress` alone, and never touching the
  handoff-staleness gate (a structurally separate code path). The agent-side option task 519's
  own Scope names (write a terminal status "earlier") is not viable by construction (see
  Decisions) and is not recommended.

## Context & Scope

Task 519 asks this research to adjudicate one premise: does a transport-killed dispatch that
already wrote `.return-meta.json` with `status: "in_progress"` (but no handoff) deserve the same
charged, `failed`-verdict treatment as a dispatch with no transport evidence at all? The task
names three measured incidents (tasks 408, 464, 478, all `planner-agent` plan-phase dispatches
inside one 8-task `/orchestrate` batch, session `sess_1793993117_98582a`) and asks this phase to
verify the claim against durable records, read the three closed records it names first, and
decide — within two named hard constraints — whether the remedy belongs on the postflight side,
the agent side, or both. This report covers that adjudication; it does not implement the fix
(phase=research; the fix belongs to a planner/implementer dispatch downstream).

## Findings

### The current exemption, read at the exact line

`orchestrate-cycle-postflight.sh`'s WORK (d) branch (absent-handoff, handoff expected) reaches an
infra-failure-discrimination block only after `.return-meta.json` recovery has already declined
(`have_outcome=false`). At that point (~line 1214):

```
if [ "${transport_error:-false}" = "true" ] && [ "$meta_touched" = "false" ]; then
  ... infra_exempt_cycle=true   # -> verdict=defer, uncharged
else
  echo "... Missing handoff charged as a genuine work cycle ..."
fi
```

- `transport_error` is a **narrated LLM judgment**, set by the orchestrate-lead immediately
  after the Agent tool call returns, `true` only when the call itself failed at the
  transport/API layer with **no subagent-authored text at all**
  (`context/patterns/infra-failure-discrimination.md`). This is already the strict, conservative
  signal the task's Hard Constraint #2 asks for — it is not weakened by anything this report
  recommends.
- `meta_touched` is a **mechanical bash check**: `.return-meta.json` mtime `>=
  dispatch_start_ts`. Because every agent's own Stage 0 contract (e.g.
  `agents/planner-agent.md:33-35`, "Create `specs/{NNN}_{SLUG}/.return-meta.json` with
  `"status": "in_progress"` BEFORE any substantive work") writes that file as its own *first*
  action, `meta_touched` flips to `true` the moment the agent makes its first tool call — long
  before any committed work exists. A transport death at any point after that first write (which,
  per `infra-failure-discrimination.md`'s own description of how the signal is observed, can
  still register as `transport_error=true` if the final Agent-tool return itself carried no
  narration text, even though the subagent's own earlier tool calls — including the Stage 0
  write — did execute) lands in the `else` branch unconditionally.

### The documentation already states this is deliberate, and already states the opposite conclusion the evidence now supports

`context/patterns/infra-failure-discrimination.md`'s "Why `.return-meta.json` is the mechanical
probe" section states verbatim:

> **Accepted residual false-negative**: a subagent that writes early metadata and *then* dies to
> a transport failure is charged a genuine cycle. This is a deliberately conservative choice: it
> is safer to occasionally over-charge a rare edge case than to under-charge and let the
> exemption path become a loophole.

This is exactly the scenario task 519 measured — not a gap nobody considered, but a documented
tradeoff whose "rare edge case" framing this task's own counter-evidence now contradicts at a
3-for-3 rate within a single batch.

### Independent re-verification of the counter-evidence

This report re-read the durable anchors directly rather than trusting the task description's
restatement of them:

- `specs/events.jsonl` (`evt_1793996242895_2qx9GM`, `evt_1793996246440_SEHzq3`,
  `evt_1793996249954_Roptu4`, timestamps 2026-11-06T20:17:22–29Z) and the matching
  `issues.jsonl` entries in `specs/archive/408_gate_mathlib_lookup_on_lean_target/`,
  `specs/archive/464_plan_cross_phase_line_budget_consistency/`,
  `specs/archive/478_ungate_lint_check_j_handoff_contract/` confirm the `RECOVERY_DECLINED`
  defect fired for all three at `--phase plan`, `dispatch_seq` 7/8/9, with
  `tags: {stall_corroborated: false, stranded_corroborated: false, stall_commit_count: 0,
  strand_verdict: "live"}` — i.e. task 426's own record-time corroboration (added specifically
  to discriminate an abandoned-wrap-up from an uncorroborated fault) found **nothing** for any
  of the three at the moment of recording.
- The same `events.jsonl` file shows all three tasks reaching `artifact_write` with
  `status 'planned'` shortly after: task 478 at 20:22:20Z (~4m51s later), task 408 at 20:23:41Z
  (~6m19s later), task 464's postflight completing at 20:25:09Z. Each succeeded on what the task
  description calls the "FIRST retry" — this report did not re-derive the retry mechanism's
  exact identity (batched `pending_stall_reprompt` replay vs. a later `/orchestrate` cycle
  picking the still-non-terminal task back up; both are consistent with the timestamps and
  neither changes this report's conclusion), but the timestamps independently confirm the
  outcome the task description asserts: fast, first-attempt recovery with no second failure.

The combination — zero record-time corroboration of *either* existing recoverability signal, yet
immediate, uncomplicated success on retry — shows the defect class this task targets is a
**third kind of recoverable failure**, distinct from the two task 426 already built detectors
for:

| Kind | Signature | Existing detector | Remedy |
|---|---|---|---|
| Abandoned wrap-up | Commit(s) landed in the dispatch window, no terminal write | `stall_suspected` / `rd_stall_corroborated` | Re-prompt same dispatch to finish |
| Heartbeat strand | Stale heartbeat, live holder pid, artifact+commit quiescence | `stranded_suspected` / `rd_strand_corroborated` | Re-prompt same dispatch |
| **Transport death with nothing lost** | `transport_error=true`, only the Stage 0 write landed, no commit, no stranded heartbeat | **none** | A fresh dispatch at the same `dispatch_seq` trivially re-does the (near-zero) lost work |

The third row is exactly task 519's measured incident, and it is *more* trivially recoverable
than the other two (nothing to resume, just redo), yet it is the one row with no detector and the
one row currently charged as a genuine work cycle and reported `failed`.

### What the three named closed records actually settled (re-verified by reading their artifacts, not assumed)

- **Task 426** (`recovery_declined_cannot_tell_stall_from_agent_fault`, summary at
  `specs/archive/426_.../summaries/01_recovery-declined-stall-strand-discrimination-summary.md`):
  fixed two recording bugs in the RECOVERY_DECLINED arm's `issue-record.sh` call
  (`--phase`/`--dispatch-seq`) and added the `rd_stall_corroborated`/`rd_strand_corroborated`
  record-time consultation this report relies on above. Its own summary states the change was
  made "without touching either canonical signal's own trigger expression" — i.e. it explicitly
  left `verdict`/cycle-charge computation alone. This task's subject (the trigger itself) is
  exactly what that record did not touch.
- **Task 428** (`enforce_planner_agent_terminal_write`, summary at
  `specs/archive/428_.../summaries/01_terminal-write-enforcement-scope-summary.md`): found both
  named fix locations (the planner-agent contract, the postflight detector) already correct, and
  resolved by documenting — in `docs/architecture/handoff-schema.md`'s "No Preventive Enforcement
  of the Terminal Write (Direct-Dispatch Path)" subsection — that `RECOVERY_DECLINED` detection is
  the *sole* enforcement of the terminal write on the `/orchestrate` direct-dispatch path, with no
  `SubagentStop`-level prevention. Its Follow-ups section explicitly leaves "genuine prevention"
  unfunded, deferring it to "its own task with its own plan" — this task is not that task (it
  does not add prevention infrastructure; see Decisions), but the precedent that a documentation-
  only resolution was the right call for the *enforcement* question is directly relevant to why
  this report does not recommend new agent-side write machinery either.
- **Task 258** (`fix_postflight_recovery_decline_attribution`, summary at
  `specs/archive/258_.../summaries/01_recovery-decline-attribution-summary.md`): fixed *who* a
  declined-recovery defect is attributed to (the dispatched agent's own file, not
  `skill-orchestrate/SKILL.md`) and introduced the `RECOVERY_DECLINED` defect class itself. It
  did not touch *whether* the cycle is charged or the verdict computed — orthogonal to this task.

### The handoff-staleness gate is a structurally separate code path

The hard constraint "MUST NOT weaken the handoff-staleness gate" is satisfiable without any risk
of accidental overlap: the staleness gate (handoff file *present* but its mtime predates the
dispatch window, ~lines 666–693) and the dispatch_seq-mismatch gate fire in an entirely different
branch (reachable only when `-f "$handoff_file"` is true) from the infra-failure-discrimination
block this report's recommendation touches (reachable only inside the `else` of
`[ -f "$handoff_file" ]`, i.e. only when the handoff is genuinely *absent*). No edit scoped to the
infra-exemption condition can reach the staleness gate's code.

### The agent-side option is not viable by construction

Task 519's Scope section names an agent-side alternative: "have planner-agent write a
terminal-status `.return-meta.json` earlier, or write the handoff incrementally." Reading
`agents/planner-agent.md`'s Stage 0 contract shows this is not a gap to close but the *cause* of
the defect: Stage 0 already writes `.return-meta.json` with `status: "in_progress"` as the
agent's first action, deliberately *before* any substantive work (this is what makes
`meta_touched` flip `true` almost immediately). An agent cannot write a *terminal* status
"earlier" for a transport death it has not yet encountered — by the time any death occurs, either
the agent is still running (nothing to write yet) or it has already died (nothing left to write
anything with). "Write the handoff incrementally" would mean building new infrastructure to
persist partial progress markers throughout a dispatch, which: (a) duplicates information the
existing `transport_error` signal already supplies at zero additional engineering cost for
exactly this failure mode, (b) was the category of fix task 428 already considered and
deliberately left unfunded ("genuine prevention ... remains unfunded and would need its own task
with its own plan"), and (c) does nothing to address the actual defect, which is a postflight-side
*classification* error, not a missing data point.

## Decisions

- **The remedy is postflight-side only.** The agent-side option is not recommended — it is not
  viable as literally stated (an agent cannot pre-write a terminal status for a death it has not
  yet suffered), and the incremental-write variant would add infrastructure to work around a
  classification bug the postflight side can fix directly and far more cheaply. This follows the
  precedent task 428 already set (documentation-only, no new write machinery) rather than
  reopening that question.
- **The new exemption disjunct should be narrow, not a blanket drop of `meta_touched`.** Widening
  the existing `AND` to `transport_error=true AND (meta_touched=false OR decline_reason =
  STATUS_IN_PROGRESS)` keys the new disjunct on `decline_reason` — the RECOVERY_DECLINED arm's own
  discriminator, already computed and in scope at the exact line the exemption check lives
  (`orchestrate-recover-outcome.sh`'s `.reason` field; `STATUS_IN_PROGRESS` means the recovered
  `.return-meta.json`'s `status` field is literally `"in_progress"`, never any other value). This
  satisfies Hard Constraint #2 literally: the new path still requires `transport_error=true` (the
  strict, no-subagent-text narrated signal) — `status=in_progress` alone, with
  `transport_error=false`, still falls through to the unchanged `else` branch and is still
  charged. A genuinely-stalled dispatch (one that ran long enough to narrate its own reasoning,
  i.e. produced subagent-authored text) sets `transport_error=false` on the existing signal's own
  terms, so it is never eligible for this disjunct either.
- **The new disjunct should additionally require no record-time stall/strand corroboration**
  (`rd_stall_corroborated != true AND rd_strand_corroborated != true`, both already computed by
  task 426's prior work at exactly this point in the RECOVERY_DECLINED arm). This is not required
  by either of task 519's hard constraints, but is recommended because it cleanly routes the three
  recoverable-failure kinds in the Findings table to their best-fit remedy rather than letting the
  new, cheaper "just redispatch, nothing was lost" path silently override the existing, more
  targeted "resume and finish" reprompt path when real work genuinely did land. All three measured
  incidents satisfy this additional condition (`stall_commit_count: 0`, `strand_verdict: "live"`
  for all three), so it does not weaken the fix against the measured evidence.
- **Scope boundary**: this report does not adjudicate the exact multi-task-engine mechanics of
  how `infra_exempt_cycle=true` interacts with `cycle_counts[t]` (which is charged at *dispatch*
  time in `orchestrate-cycle-plan.sh`'s multi-task engine, before postflight ever runs, per that
  script's own "(a2) Per-run cycle-budget contract" comments) versus the single-task engine's
  `cycle_count` (which `infra-failure-discrimination.md` states is *not* incremented on an
  infra-exempt iteration). Both engines route `infra_exempt_cycle=true` to `verdict=defer`
  (`orchestrate-cycle-postflight.sh`'s verdict-resolution block, ~line 2042) and keep the task out
  of `failed_tasks` (`skill-orchestrate/SKILL.md`'s Move 3 branch, ~line 287), which is the benefit
  task 519's origin measures ("it cost cycles" — avoided re-dispatch via a fresh `/orchestrate`
  invocation after a `partial` batch exit, not necessarily a literal per-task counter decrement).
  Verifying the precise multi-task `cycle_counts[t]` interaction is better owed to the planning
  phase, which can trace it against the live script rather than this report's necessarily
  secondary reading.

## Recommendations

- Change the infra-failure-discrimination condition in `orchestrate-cycle-postflight.sh`'s WORK
  (d) branch (currently ~line 1214) from
  `[ "${transport_error:-false}" = "true" ] && [ "$meta_touched" = "false" ]` to a disjunctive
  form that ORs in exactly: `decline_reason = "STATUS_IN_PROGRESS"` AND
  `rd_stall_corroborated != true` AND `rd_strand_corroborated != true`, joined by `AND` (never
  `OR`) with the unchanged, still-required `transport_error=true` outer condition. Keep the
  existing `meta_touched=false` arm exactly as-is as the other side of the new OR — this is a
  widening by addition, not a replacement, so every presently-exempt case stays exempt.
- Leave `orchestrate-recover-outcome.sh`'s `STATUS_IN_PROGRESS` emission, the handoff-staleness
  gate (~lines 666–693), the `dispatch_seq`-mismatch gate, and the verdict-resolution block's
  `infra_exempt_cycle -> defer` mapping (~line 2042) untouched — all four are either the correct
  existing behavior this fix reuses or are structurally unreachable from the edited line.
- Do not pursue the agent-side option (incremental/earlier terminal-status writes in
  `planner-agent.md` or elsewhere) — not viable as stated, and redundant with the signal this
  fix already keys on (see Decisions).
- Add new fixtures to `scripts/tests/test-orchestrate-cycle-postflight.sh` mirroring the existing
  "corroborated infra failure" invariant test (~line 2199, `--transport-error true` with a
  structurally-absent `.return-meta.json`) but with a *present*, in-window
  `.return-meta.json` carrying `{"status": "in_progress"}`:
  1. `transport_error=true`, decline_reason=STATUS_IN_PROGRESS, no record-time corroboration ->
     expect `infra_exempt_cycle=true`, `verdict=defer` (the new, previously-uncovered case; this
     is the shape of all three measured incidents).
  2. Same fixture with `transport_error=false` -> expect `infra_exempt_cycle=false`,
     `verdict=failed` (regression pin for Hard Constraint #2: `status=in_progress` alone must
     never exempt).
  3. Same fixture as (1) but with a commit landed in the dispatch window (so
     `rd_stall_corroborated=true`) -> expect the *existing* behavior (verdict=failed,
     `stall_suspected` eligible for the separate reprompt relay), unchanged by this fix — pins the
     "do not override the resume-and-finish remedy when real work exists" boundary from Decisions.
- Record task 519's resolution as a line added to `context/patterns/infra-failure-discrimination.md`'s
  "Accepted residual false-negative" paragraph (or a sibling paragraph immediately after it),
  narrowing that paragraph's scope to the sub-cases this fix does *not* cover (any `decline_reason`
  other than `STATUS_IN_PROGRESS`, and the corroborated-work sub-case carved out above) rather than
  deleting it outright — the conservative rationale still holds for those remaining sub-cases.

## Risks & Mitigations

- **Risk**: the `transport_error` signal itself (narrated LLM judgment, no mechanical proof per
  `infra-failure-discrimination.md`'s own "Why there is no single mechanical signal" section) could
  be mis-set `true` for a dispatch that actually ran substantively. **Mitigation**: this risk is
  pre-existing and orthogonal to this task — it already governs the existing `meta_touched=false`
  exemption today and is unchanged by this recommendation. The new disjunct adds exactly one
  further guard (no stall/strand corroboration) beyond what the existing exemption requires, which
  narrows rather than widens exposure to a mis-set signal.
- **Risk**: scope creep into rewriting the whole infra-failure-discrimination document or the
  stall-reprompt mechanism. **Mitigation**: Decisions above explicitly bounds this task to the one
  named conjunction; the document edit recommended is additive (a narrowing clause on an existing
  paragraph), not a rewrite.
- **Risk**: the exact `cycle_counts[t]` multi-task-engine interaction (see Decisions' Scope
  boundary) turns out to not fully deliver an "uncharged cycle" in the literal per-counter sense.
  **Mitigation**: flagged explicitly for the planning phase to verify against the live script
  before committing to language that promises a specific counter effect; the `verdict=defer` +
  "kept out of `failed_tasks`" effect is independently confirmed and is the effect task 519's
  origin text actually describes (avoided re-invocation, not a literal decrement).

## Context Extension Recommendations

- **Topic**: the third recoverable-failure kind identified in this report's Findings table
  ("transport death with nothing lost").
- **Gap**: `infra-failure-discrimination.md` and `system-defect-discrimination.md` both describe
  the abandoned-wrap-up and heartbeat-strand kinds in detail but have no equivalent named entry for
  this third kind.
- **Recommendation**: once implemented, add a short registry entry for this kind alongside the
  other two in `system-defect-discrimination.md`, naming the `decline_reason=STATUS_IN_PROGRESS`
  + no-corroboration + `transport_error=true` conjunction as its signature, so a future reader
  does not have to re-derive this report's Findings table from scratch.

## Appendix

### Search queries / commands used

- `jq -r '.active_projects[] | select(.project_number==519)' specs/state.json`
- `grep -n "transport_error" scripts/orchestrate-cycle-postflight.sh`
- `grep -n "evt_1793996242895_2qx9GM\|evt_1793996246440_SEHzq3\|evt_1793996249954_Roptu4" specs/events.jsonl`
- `grep -i "iss_1793996242954_ouf9ST\|iss_1793996246495_y5MWCS\|iss_1793996250009_5hs0ww" specs/archive/{408,464,478}_*/issues.jsonl`
- `grep -n "STATUS_IN_PROGRESS\|STATUS_NOT_SUCCESS\|META_DISPATCH_SEQ_MISMATCH" scripts/orchestrate-recover-outcome.sh`
- `grep -n "cycle_counts\[" scripts/orchestrate-cycle-plan.sh`

### References

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (WORK (d),
  ~lines 985–1260; verdict resolution, ~lines 2002–2048)
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` (reason vocabulary,
  ~lines 84–337)
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (Move 3, ~lines 220–307)
- `agent-system/extensions/core/agents/planner-agent.md` (Stage 0, ~lines 33–35)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
  (~lines 2196–2222, existing corroborated-infra-failure fixture)
- `specs/events.jsonl`, `specs/archive/408_gate_mathlib_lookup_on_lean_target/issues.jsonl`,
  `specs/archive/464_plan_cross_phase_line_budget_consistency/issues.jsonl`,
  `specs/archive/478_ungate_lint_check_j_handoff_contract/issues.jsonl`
