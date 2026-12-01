# Research Report: Task #571

**Task**: 571 - Invalidate a superseded in-flight dispatch at consumption time
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: ~4-6 hours of implementation (one new read-only script or a prose-only addition
across 20+ agent files, plus one postflight classification branch)
**Dependencies**: None blocking (declared file-territory overlaps with #450 and #487 are both
already archived/completed and did not implement this mechanism — see "Overlapping Prior Work"
below)
**Sources/Inputs**: Codebase exploration only (`agent-system/extensions/core/**`, closed records
under `specs/archive/143_*` and `specs/archive/033_*`, and the two archived overlap tasks
`specs/archive/450_*`/`specs/archive/487_*`). No web search was used — this is a purely internal
orchestration-mechanism question with no external-library or best-practice dimension.
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The return-side identity gate (`dispatch_seq` minted by the orchestrator, echoed back by the
  agent, checked by `orchestrate-recover-outcome.sh`/`orchestrate-cycle-postflight.sh`) is mature,
  well-documented, and already distinguishes a stale report from a fresh one. It is a WAY-OUT
  gate only — it fires after the dispatched agent has already done whatever work it was going to
  do.
- Nothing currently checks dispatch identity on the WAY IN. A dispatched agent reads its own
  `dispatch_seq` from the Identity section and echoes it back unchanged at the end, but never
  compares it against anything live before starting work. The measured incident
  (`specs/893_.../issues.jsonl` in BimodalLogic) was caught only by luck — an output-path
  collision — not by any contract.
- The exact data needed for a consumption-time check already exists and is already kept fresh at
  every mint site, for both the single-task and multi-task orchestrate engines: the per-task
  `<task_dir>/.orchestrator-loop-guard` file's `dispatch_seq_counter` field. A read-only peek
  (`orchestrate-loop-guard-init.sh --seed <task_dir_abs>`) already exists, does no mutation, and
  is safe to call from inside a dispatched agent.
- `dispatch_seq_counter` is durably flushed (via `--flush-seq`) at every mint site in both
  engines — the main per-task dispatch loop and the aux-dispatch emission loop — and is seeded
  read-only on resume. A stale dispatch is therefore always one whose own `dispatch_seq` is
  **strictly less than** the counter it reads back; a legitimate same-`dispatch_seq` re-dispatch
  (the stall/strand re-prompt relay, which deliberately reuses the same seq) always reads back an
  **equal** value, never greater. This single inequality (`own_seq < counter` -> abort) is
  sufficient to satisfy the "MUST NOT make a legitimately re-dispatched same-seq retry look
  superseded" hard constraint by construction.
- Every research/plan/implement agent across core and every loaded extension (the actual
  receivers of an orchestrator-minted `dispatch_seq`) carries unrestricted tool access — no
  `tools:` frontmatter restriction at all — except `spawn-agent` (`Bash(jq:*)` only), which is
  never a target of this `dispatch_seq` mechanism in the first place (it is dispatched by the
  user-invoked `/spawn` command, outside the `/orchestrate` cycle). A script-side preflight check
  invoked via Bash is therefore callable from every real target of this mechanism.
- The harder open question is not detection but classification: today, a mismatched
  `dispatch_seq` observed on the *return* side (`META_DISPATCH_SEQ_MISMATCH`) is explicitly
  treated as an agent-side fault and recorded as a system defect attributed to the dispatched
  agent's own file. That framing is wrong for a *self-recognized, correct* abort — the new
  consumption-time check's whole point is that it is NOT a fault, it is the desired behavior.
  Reusing the existing mismatch machinery unmodified would misclassify a correct no-op as a
  defect. This needs either a new terminal status value or a new side-channel field; see
  Recommendations.

## Context & Scope

This is a meta task whose edit target is the source store
(`agent-system/extensions/core/**`), never the deployed, gitignored `.claude/**` tree — confirmed
via `.claude-extensions.json`'s `extensions.core.source_dir`. The research below cites every path
as its source-store location.

The scope, per the dispatch file, is to:
1. Add an identity check an agent performs **before doing any work**, comparing the dispatch
   file's own `dispatch_seq:` Identity-section value against the live
   `.orchestrator-loop-guard`'s `dispatch_seq_counter` AND the task's persisted status.
2. On a superseded dispatch: abort as an explicit no-op — write a terminal `.return-meta.json`
   naming the supersession, author no artifact, make no status transition — and define how
   postflight classifies that outcome so it is not recorded as a work failure.
3. Decide, and justify, whether the check lives as prose in each dispatched agent's own file, or
   as a script-side preflight the dispatch body invokes.

Hard constraints repeated for traceability: must not weaken the existing return-side gates; must
not make a same-`dispatch_seq` re-dispatch (the stall/strand relay) look superseded; a superseded
dispatch must not write an artifact and must not rely on an output-path collision to stop itself.

## Findings

### Codebase Patterns

**1. The mint/flush mechanics (the data this check needs already exists and is already fresh).**

- `skill_orchestrate_mint_dispatch_seq()` (`agent-system/extensions/core/scripts/skill-base.sh`,
  ~line 1701) reads `.dispatch_seq_counter` from the per-task `.orchestrator-loop-guard` file,
  increments it, writes the new value back, and returns it. It is called immediately before
  every single-task `Agent` dispatch.
- The multi-task engine (`orchestrate-cycle-plan.sh`) does the equivalent inline for its main
  per-task dispatch loop (~line 3042: `mt_get '(.dispatch_seq_counter // 0) + 1'`, then
  `mt_set '... | .dispatch_seq_counter = $seq'`) and, separately, for its aux-dispatch emission
  loop (~line 1581). Both sites additionally call
  `orchestrate-loop-guard-init.sh --flush-seq "$task_dir_abs" "$seq"` to durably persist the SAME
  value into that task's own `.orchestrator-loop-guard` file — confirmed explicitly in
  `context/standards/orchestrator-runtime-files.md` (~line 495-502): "durably flushed ... at
  every dispatch_seq mint site in the batch engine — both the main per-task dispatch loop and the
  aux_dispatch[] emission loop."
- Critically, the per-task guard file's counter is **per-task**, not the batch-scoped
  `mt_json.dispatch_seq_counter` scalar shared by every task in a multi-task run
  (`orchestrate-cycle-plan.sh` ~line 3032-3035 states this distinction explicitly). A receiving
  agent must compare against its OWN task directory's guard file, never against any batch-wide
  value — which is exactly what the dispatch file's Identity section + the task's own `task_dir`
  already give it.
- A read-only peek already exists and is already the documented safe way to read this file
  without mutating it: `orchestrate-loop-guard-init.sh --seed <task_dir_abs>` — "no mutation, no
  `mkdir -p`, safe to call under `--dry-run`" — returning
  `{"cycle_count": <int>, "pending_dispatch": <object>|null, "dispatch_seq_counter": <int>}`.
  This is the natural mechanism for the new check to reuse rather than re-implementing its own
  jq read of the guard file.

**2. Why the inequality is safe against the stall/strand re-prompt relay.** The relay
(`docs/architecture/orchestrate-state-machine.md` ~line 1354-1385, 1686-1720) deliberately
re-prompts "the same dispatch once," keyed on `{task, dispatch_seq}` — it never mints a new
`dispatch_seq` for the retry. So at the moment of a legitimate retry, the guard file's counter is
still exactly equal to the dispatch's own seq (nothing else minted a new value for this task in
between). A superseded dispatch, by contrast, is stale precisely because some LATER dispatch for
the same task minted (and flushed) a strictly greater value before this one was finally consumed.
`own_seq < counter` therefore cleanly separates "stale" from "legitimate retry" (`own_seq ==
counter`) without any extra bookkeeping.

**3. The return-side gates are mature and already well-documented — useful as a mechanics
reference, but the wrong place to look for a classification precedent.**
`docs/architecture/handoff-schema.md`'s "Readers MUST check freshness" section and `dispatch_seq`
field definition (~lines 60-218) lay out the existing contract precisely: mtime-window check
first, `dispatch_seq` identity check second (the actual discriminator, since a woken predecessor
writing late always has a fresh mtime). On a mismatch: `handoff_stale=true`, rejected. On absent:
a loud WARN, never a rejection (so a pre-`dispatch_seq` writer degrades to mtime-only, never
errors). This same discrimination is echoed on the `.return-meta.json` side:
`orchestrate-recover-outcome.sh` emits `recovered=false, reason=META_DISPATCH_SEQ_MISMATCH` when
the file's own `dispatch_seq` doesn't match the value expected for the current cycle.

**4. The existing `META_DISPATCH_SEQ_MISMATCH` return-side case is explicitly framed as an
agent-side FAULT, not a benign no-op — this is the key classification gap for this task.**
`orchestrate-cycle-postflight.sh` (~lines 1079-1096) handles `META_DISPATCH_SEQ_MISMATCH` inside
the same case arm as `STATUS_IN_PROGRESS`/`STATUS_NOT_SUCCESS`, under an explicit comment: "The
real fault is agent-side, so attribution goes to the dispatched agent's own file via
`--dispatched-agent`, never to `skill-orchestrate/SKILL.md`'s `$attributed_path`." The rendered
detail string is: `"agent '${agent_name}' produced no orchestrator handoff and its
.return-meta.json carries a mismatched dispatch_seq — not this dispatch's own report (a still-live
predecessor, or a git-restored file)"`. This is correct framing for the scenario it was built
for — an UNEXPECTED stale write from a predecessor that doesn't know it's stale. It is the wrong
framing for the NEW scenario this task adds: an agent that correctly, deliberately recognizes its
own staleness before doing any work and writes a terminal no-op report on purpose. Reusing this
exact machinery unmodified would record the new task's intended, correct behavior as a system
defect — precisely the "work failure" misclassification the dispatch file's own Scope section
warns against.

**5. The two-tier `.return-meta.json` status vocabulary is the natural extension point, but it
does not fit this case without a decision.** `context/formats/return-metadata-file.md` (~lines
87-205) defines a closed, canonical 8-value table (`in_progress|researched|planned|implemented|
needs_research|partial|failed|blocked`) for lifecycle-phase outcomes, plus a two-tier registry
(`manifest.json`'s `return_meta_terminal_statuses`) for extension-OWNED, domain-specific terminal
outcomes (`converted`, `assembled`, `consulted`, etc.). Neither tier is a clean fit:
   - The canonical 8 are deliberately closed and lifecycle-phase-named; "superseded" is not a
     lifecycle-phase outcome, it is a cross-cutting non-outcome applicable identically to every
     research/plan/implement dispatch across every extension.
   - The per-extension registry is explicitly scoped to ONE owning extension's domain-specific
     result. A cross-cutting, identically-detected condition that applies to core AND every
     extension's research/plan/implement agents alike does not have a single "owning extension"
     to register it under — registering it once per extension (15+ manifests) would defeat the
     registry's own purpose (one declaration per genuinely domain-specific outcome).
   - None of `partial`/`failed`/`blocked` fit semantically either: the dispatch did not fail, is
     not blocked by an external dependency, and has nothing to resume (a `partial` status implies
     a continuation handoff and resumable work, neither of which a superseded dispatch has or
     should produce).

**6. Every real receiver of this mechanism has unrestricted tool access.** Checked every
`agents/*.md` frontmatter across core and all loaded extensions (`grep -n '^tools:'`): no
`research`/`plan`/`implement` agent in the routing table carries a `tools:` restriction at all
(full tool access, Bash included) — `general-research-agent`, `planner-agent`,
`general-implementation-agent`, and every domain counterpart (`lean-*`, `nix-*`, `neovim-*`,
`cslib-*`, `email-implementation-agent`, `literature-agent` (`Bash, Read, Write, Edit` — Bash
present), etc.). The only agents with a narrowed `tools:` line are `spawn-agent`
(`Read, Write, Glob, Grep, Bash(jq:*)`), `scout-agent` (`Read, Grep, Glob, Bash` — Bash present),
and `roadmap-agent` (`Read, Write, Edit, Bash` — Bash present). Of these three, `spawn-agent` is
the only one with a NARROWED Bash grant (`Bash(jq:*)` only, not arbitrary script invocation), and
`spawn-agent` is dispatched by the user-invoked `/spawn` command, never by `/orchestrate`'s
per-phase `dispatch_seq` mechanism (confirmed by the skill-to-agent mapping table and by
`dispatch_seq` echo instructions existing only in the core/cslib/lean research/plan/implement
agent files per the #33 and #143 summaries, never in `spawn-agent.md`). **Conclusion: a
script-side preflight invoked via a plain `bash .claude/scripts/<name>.sh ...` call is callable
from every agent file that actually receives an Identity-section `dispatch_seq`.** This removes
the main objection to the "stronger route" the dispatch file itself names.

**7. "Aux" dispatches (drift-inspection, blocker-research, plan-revision, divergence-audit) also
mint and flush a `dispatch_seq` through the identical per-task guard file
(`orchestrate-cycle-plan.sh` ~line 1581), targeting `fork` (for drift-inspection/blocker-research
— a fork of the orchestrator's own session, not a separate dispatched agent file),
`reviser-agent`, or whichever research agent the task is already using (divergence-audit). A
consumption-time check authored once, in a shared script, covers these uniformly as well,
provided `reviser-agent`'s own dispatch-file-reading contract is given the same first-step
instruction (it already echoes `dispatch_seq` per the #33 summary, so it is already a confirmed
receiver of the Identity section).

**8. The agent-side entry point for this check is already named precisely by the existing
"Dispatch File" contract section.** Every research/plan/implement agent's own file opens with an
identical "Dispatch File" section (verified in `general-implementation-agent.md`,
`general-research-agent.md`, `planner-agent.md`): *"Read it in full before anything else -- it is
the authoritative dispatch context, naming every input, output path, and contract for this one
dispatch."* This is the one point in every agent's contract that structurally precedes Stage 0
(early `.return-meta.json` write) and everything after it. It is the correct, and only
non-skippable, insertion point for a check that must run "before doing any work."

### External Resources

Not applicable — this is a closed, internal orchestration-mechanism question with no external
library, API, or published best-practice to consult. No web search was performed.

## Recommendations

**A. Placement: script-side preflight, invoked from prose, not prose-only duplication.** The
dispatch file's own Scope section frames this as a choice ("prose... is the cheapest route...; a
script-side preflight... is the stronger route. Decide which, and say why"). Given Finding 6
(every real receiver has unrestricted Bash) and Finding 1 (the exact read-only primitive already
exists), the stronger route is strictly better here and costs almost nothing extra: one new
script (or one new subcommand on an existing script — see below) that every agent's "Dispatch
File" section instructs the agent to run as its literal first action, before Stage 0. Prose-only
duplication across 2 core agents + ~15 extension research/plan/implement agent pairs (confirmed
distinct `agents/*-research-agent.md`/`*-implementation-agent.md` files per extension in Finding
6's directory survey) would mean the exact same jq comparison logic hand-copied 30+ times, with
the attendant drift risk the `return-meta-status-vocabulary.sh` registry pattern (Finding 5) was
explicitly built to avoid for a structurally similar problem. A thin, single script call matches
how `dispatch_seq` ECHOING is already specified (one normative field spec the agent files all
point back to, per `context/contracts/return-meta-artifacts-template.md`), and this check is the
natural companion of that same echo contract, not a new pattern.

Suggested shape: a new script, e.g. `orchestrate-check-dispatch-fresh.sh <task_dir_abs>
<own_dispatch_seq> <task_number>`, built on top of the existing `orchestrate-loop-guard-init.sh
--seed` read (for the counter) plus a `jq` read of `specs/state.json`'s
`active_projects[] | select(.project_number == <task_number>) | .status` (for the persisted
status), printing a single verdict line (e.g. `FRESH` or `SUPERSEDED: <reason>`) that the agent's
prose can branch on without re-deriving any comparison logic itself. This mirrors
`orchestrate-recover-outcome.sh`'s own shape (a small, single-purpose, read-only script emitting
one machine-parseable verdict) rather than inventing a new idiom.

**B. Comparison semantics.**
- Counter check: abort if `own_dispatch_seq < dispatch_seq_counter` (strictly less). Equal is
  fresh (covers both a genuinely new dispatch and the same-seq re-dispatch retry, satisfying the
  hard constraint by construction — see Finding 2). `own_dispatch_seq` greater than the counter
  should never happen (the mint always flushes before the `Agent` call) and, if observed, is a
  distinct anomaly worth logging via `issue-record.sh` but should NOT be treated as "fresh" by
  default — recommend treating it the same as absent/unreadable (degrade to the status check
  alone, loud warning, never a silent pass), mirroring the handoff-schema precedent of "absent
  degrades, never errors."
- Status check: abort if the task's persisted `state.json` status is a terminal state
  (`[COMPLETED]`, `[ABANDONED]`, `[EXPANDED]`) or `[HOLD]` (non-resumable by an ordinary
  dispatch per `state-management.md`'s status-markers section) — independent of the counter
  result, since a terminal/hold transition is not guaranteed to have advanced
  `dispatch_seq_counter` (e.g. a direct `/task --abandon`, a vault operation, or an operator
  `unhold`/hold toggle do not necessarily mint a new dispatch).
- Either condition alone is sufficient to abort; neither is required to be redundantly re-derived
  by the agent itself beyond reading the script's one verdict line.

**C. No-op classification (the open decision for the plan phase).** Two viable shapes, both
compatible with the hard constraints; this report does not pick one, since the dispatch file
marks this "to be settled during the work":

1. **Add one new, cross-cutting canonical status value** (e.g. `"superseded"`) to the closed
   8-value table in `return-metadata-file.md`, alongside a corresponding addition to
   `.orchestrator-handoff.json`'s schema-by-reference enum (it draws on the same table). Cheapest
   conceptually (one value, one place), but it widens a table explicitly documented as "closed
   and normative," which is a real cost — every consumer that enumerates the 8 values
   exhaustively (`validate-return-meta.sh`, `lint-agent-contracts.sh` Check E, etc.) needs a
   deliberate, audited 9th-value addition, not a drop-in extension-registry entry.
2. **Reuse an existing status (`"blocked"` reads closest in spirit — "blocked by external
   dependency," which a superseded dispatch arguably is, by a newer dispatch) plus a new boolean
   side-channel field** (e.g. `superseded: true`) that `orchestrate-cycle-postflight.sh` checks
   FIRST, before falling into the ordinary `blocked`-handling path, to take a dedicated "no
   failure charge, no artifact-round advance, no status transition, no infra-failure count, log
   as a win/non-event" branch. This keeps the canonical 8 untouched and is a smaller, more
   surgical change to the postflight case ladder, at the cost of one more special-cased field for
   a future reader to learn.

Whichever shape is chosen, the postflight-side change must land in
`orchestrate-cycle-postflight.sh`'s existing decline-reason case ladder (the same block examined
in Finding 4, ~lines 1076-1110) as a NEW, explicitly separate arm — never folded into the existing
`META_DISPATCH_SEQ_MISMATCH` arm, whose attribution language ("the real fault is agent-side") is
specifically wrong for this case. The new arm's own detail string should say the opposite: this
was NOT a fault, it is the dispatch correctly recognizing its own supersession.

**D. Logging.** The agent's self-abort is exactly the kind of event the dispatch file's own Issue
Log section asks to be captured "as it arises": a single `issue-record.sh --kind win --class
stale-dispatch-self-abort --severity none` (or `--kind issue --severity minor` if a `none`
severity reads oddly for an aborted dispatch) call, naming the observed `dispatch_seq` vs.
counter (or the terminal status observed), gives durable, structured evidence of the mechanism
actually firing in production — closing exactly the gap the originating incident's own report
(an ad hoc markdown file, not a structured record) left behind.

## Decisions

- The counter-vs-counter comparison is `own_seq < counter` (strict), never `<=` or any windowed
  tolerance — this is the only form that both catches every observed-stale case and never catches
  a legitimate same-seq retry, per Finding 2's analysis of the stall/strand relay's own
  "same dispatch_seq, no new mint" contract.
- The check belongs in a shared, read-only script invoked from each agent's existing "Dispatch
  File" first-step instruction, not duplicated as free-standing prose in 30+ files — see
  Recommendation A. This is the single substantive judgment call this report makes on the
  dispatch file's own open "decide which, and say why" question.
- The exact no-op classification mechanism (new canonical status vs. reused status plus a
  side-channel field) is left open for the plan phase, per the dispatch file's own framing
  ("Shape, to be settled during the work"); both options are laid out with their concrete costs
  in Recommendation C rather than this report picking one unilaterally.

## Risks & Mitigations

- **Risk**: a new script call added to 30+ agent files' first-step prose is itself a
  non-trivial, fan-out-shaped change, touching every research/plan/implement agent across core and
  every loaded extension. **Mitigation**: the echo-`dispatch_seq` precedent (#33, #143) already
  proved this exact fan-out pattern is tractable and lintable (`lint-agent-contracts.sh` already
  has a Check for a related contract); the plan phase should budget a phase per agent-file group
  (core, then cslib, then lean, then the remaining extensions) rather than one undifferentiated
  phase, mirroring how #33's plan was phased.
- **Risk**: `own_seq` greater than the live counter (an ordering/flush-timing anomaly) is
  currently unobserved but structurally possible if a future caller ever calls the `Agent` tool
  before its own `--flush-seq`/mint call completes. **Mitigation**: treat it as a loud,
  non-silent anomaly (Recommendation B) rather than either "fresh" (could mask a real race) or
  "stale" (could wrongly abort a legitimate dispatch) — this matches the existing "absent degrades
  loudly, never silently" posture documented for the return-side gate.
- **Risk**: choosing to widen the canonical 8-value status table (Recommendation C, option 1) is
  a structural change with multiple exhaustive-enumeration consumers (`validate-return-meta.sh`,
  `lint-agent-contracts.sh` Check E, `.orchestrator-handoff.json`'s schema). **Mitigation**: the
  plan phase should grep every exhaustive enumeration of the 8-value table before committing to
  this option, and budget an explicit phase for each; option 2 (reused status + side-channel
  field) avoids this risk entirely at the cost noted in Recommendation C.
- **Risk**: `specs/state.json`'s persisted status read could itself race with a concurrent
  postflight write in multi-task mode. **Mitigation**: this is an existing, already-accepted
  class of benign read race elsewhere in the codebase (e.g. the territory contract's own
  concurrency guidance for sibling tasks); a stale-by-one-read status check is a false negative
  (fails to catch a just-now-terminal task), never a false positive, and the counter check
  remains the primary, more timing-robust signal.

## Context Extension Recommendations

- **Topic**: consumption-time dispatch identity checking.
- **Gap**: `context/patterns/dispatch-report-not-termination.md` documents the "report is not
  proof of termination" model and its two return-side instances (handoff identity, loop-guard
  staleness) but has no section describing a consumption-time counterpart at all — a future
  reader following that pattern file's own "two named instances" framing would not discover this
  mechanism once implemented.
- **Recommendation**: once this task's implementation lands, add a third named instance to that
  pattern file (or a clearly cross-referenced sibling section) describing the consumption-time
  check, so the pattern file's own self-description ("the shared report-vs-termination model...
  and its two named instances") stays accurate rather than silently becoming stale itself.

## Appendix

- Search queries used: `grep -n "dispatch_seq"` across `orchestrate-build-dispatch.sh`,
  `orchestrate-cycle-postflight.sh`, `orchestrate-cycle-plan.sh`, `orchestrate-recover-outcome.sh`,
  `skill-base.sh`, `orchestrate-loop-guard-init.sh`, `handoff-schema.md`,
  `orchestrator-runtime-files.md`, every `agents/*.md` across core and all loaded extensions
  (`^tools:`/`^name:` frontmatter survey).
- Read in full: `docs/architecture/handoff-schema.md` (lines 1-284),
  `context/formats/return-metadata-file.md` (lines 1-230),
  `context/standards/orchestrator-runtime-files.md` (lines 485-575),
  `orchestrate-cycle-postflight.sh` (lines 1000-1110), `orchestrate-cycle-plan.sh` (lines
  1550-1600, 3020-3079), `orchestrate-loop-guard-init.sh` (header/usage comments).
- Prior-art summaries read: `specs/archive/143_mt_handoff_staleness_and_dispatch_seq_gates/
  summaries/01_cycle-postflight-script-summary.md`,
  `specs/archive/033_fix_handoff_identity_and_loop_guard_resume_deadlock/summaries/
  01_handoff-identity-loop-guard-fix-summary.md`,
  `specs/archive/450_validate_settled_route_before_dispatch/summaries/
  01_validate-settled-route-before-dispatch-summary.md`,
  `specs/archive/487_identical_dispatch_halt_despite_phase_progress/summaries/
  01_phase-progress-identical-dispatch-guard-summary.md`.
- The two durable-evidence anchors named in the dispatch file
  (`specs/893_.../issues.jsonl#iss_1794254863132_W2Q6md` and
  `specs/893_.../stale-dispatch-2-plan-report.md`, both in the separate BimodalLogic repository)
  were not reachable from this repository and are marked `[UNRESOLVED PRIOR-ART PATH]` in the
  dispatch file itself; this report relies instead on the dispatch file's own prose account of
  the measured incident plus the closed #143/#33 records in THIS repository, which fully cover
  the mechanism this incident exposed a gap in.
