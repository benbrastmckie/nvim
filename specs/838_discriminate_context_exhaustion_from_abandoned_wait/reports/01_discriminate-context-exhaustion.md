# Research Report: Task #838

**Task**: 838 - Discriminate context exhaustion from an abandoned wait
**Started**: 2026-12-15T17:00:00Z
**Completed**: 2026-12-15T17:29:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/**)
**Artifacts**: specs/838_discriminate_context_exhaustion_from_abandoned_wait/reports/01_discriminate-context-exhaustion.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The relay site that already reads a narrated `failureReason` string (the Quota Branch inside
  `skill-orchestrate/SKILL.md`'s Idle-notice rule, `orchestrate-state-machine.md`'s "Idle-Notice
  Variant", and `context/patterns/infra-failure-discrimination.md`'s "Quota Class" section) is
  the correct, minimal extension point for a context-exhaustion discrimination — exactly as the
  dispatch asserts. No new detection mechanism, no new probe, no new file format is needed.
- `orchestrate-cycle-postflight.sh` already carries the exact extension points this needs:
  (1) the quota arm's structural position — checked *before* the `case "$decline_reason" in`
  switch that emits `HANDOFF_STALE_OR_ABSENT`/`RECOVERY_DECLINED` — is where a context-exhaustion
  arm belongs, so it bypasses both defect classes entirely, by construction, rather than
  reclassifying after the fact; (2) the existing `mv3_extra_signals` OR-term (already carrying
  `"outer_bound"` and `"idle_notice"` without widening `stall_suspected`/`stranded_suspected`
  themselves) is the exact, already-built fold-in mechanism for a new `"context_exhaustion"`
  label feeding the same `pending_stall_reprompt[]`/`stall_reprompted[]` relay with its existing
  one-re-prompt idempotency; (3) `phases_completed`/`phases_total` are already corroborated
  (WORK c, `skill_corroborate_phase_counts`) *before* the absent-handoff branch runs and are
  already emitted in this script's own output JSON, so the open-phase-naming remedy text decision
  #2 asks about has a ready, mechanical (not lead-judgment) source — the entry shape just needs
  those two numbers added alongside `signal`.
- Recommended disposition: **non-defect classification**, in parity with the Quota Class's own
  stated posture ("A quota death is infrastructure, not a defect to attribute to anyone"). The
  new arm should skip `system-defect-record.sh`, `skill_orchestrate_append_detected_defect`, and
  the `RECOVERY_DECLINED`/`HANDOFF_STALE_OR_ABSENT` catch-all entirely — identical "MUST NOT" list
  to the Quota Class — but, unlike quota, it should still feed the one-re-prompt relay (context
  exhaustion is recoverable within the same run; quota is not, because it binds account-wide).
- One factual claim in the dispatch's own `## The defect` section could not be corroborated from
  the code as read, and should be verified empirically (not assumed) before the plan phase
  commits to a design that depends on it — see "Open Question" below.

## Context & Scope

Researched how `orchestrate-cycle-postflight.sh` and its two callers
(`skill-orchestrate/SKILL.md`, `docs/architecture/orchestrate-state-machine.md`) currently
discriminate a transport failure, a quota wall, a stalled/stranded background-wait dispatch, and
an absent/declined `.return-meta.json` recovery — to determine where and how a context-exhausted
dispatch (one that simply ran out of context mid-phase, observed via a `failureReason` string
such as `"Prompt is too long"`) should be classified so it is never folded into the
abandoned-wrap-up remedy (which prescribes a full foreground verification re-run — the single
most context-expensive instruction available, actively counterproductive for this cause).

Source-store paths read (all under `agent-system/extensions/core/`, the correct edit target per
`rules/source-store-deploy-boundary.md` — confirmed via `.claude-extensions.json`'s
`source_dir`):

- `scripts/orchestrate-cycle-postflight.sh` (3331 lines)
- `context/patterns/infra-failure-discrimination.md`
- `context/patterns/context-exhaustion-detection.md`
- `context/patterns/checkpoint-before-overflow.md`
- `context/patterns/system-defect-discrimination.md`
- `docs/architecture/orchestrate-state-machine.md` (Idle-Notice Variant, Abandoned Wrap-Up,
  Strand Variant sections)
- `skills/skill-orchestrate/SKILL.md` (Move 2/3/4)
- `scripts/system-defect-record.sh` (closed defect-class enum)
- `context/formats/issue-log.md` (open `class` vocabulary)
- `scripts/validate-return-meta.sh` (`partial_progress.stage` check)

No web search was needed or performed — this is a self-contained discrimination-logic design
question answerable entirely from the existing codebase's own documented conventions.

## Findings

### Codebase Patterns

**The relay site `failureReason` is already read at.** `failureReason` is a *narrated LLM
judgment* the lead makes immediately when a dispatched agent's Agent-tool call or idle
notification carries that field — never parsed by a bash regex (explicitly forbidden: "never
parsed by a bash regex (see this signal's own Non-Goals)", `infra-failure-discrimination.md`).
Today it feeds exactly one branch, the **Quota Branch** (`orchestrate-state-machine.md`'s
"Idle-Notice Variant" subsection, mirrored in `skill-orchestrate/SKILL.md`'s "Idle-notice rule"):
when `failureReason` names a usage/rate/quota limit, the lead sets `task_quota_exhausted=true`
(plus optional `task_quota_reset_hint`/`task_quota_model`/`task_quota_alternatives`) and threads
it through `orchestrate-cycle-postflight.sh --quota-exhausted true` — a flag this script already
parses (`--quota-exhausted`/`--quota-reset-hint`/`--quota-model`/`--quota-alternatives`, lines
~389-418).

**Where the quota arm sits, structurally.** Inside the `if [ ! -f "$handoff_file" ]` block, the
quota arm is checked *first* (`[ "$handoff_expected" = "true" ] && [ "$quota_exhausted" = "true"
]`), **ahead of** `elif [ "$handoff_expected" = "true" ]; then case "$decline_reason" in ...`
(lines ~1134-1387). That `case` is what emits `META_SUPERSEDED_NOOP` (no-op notice),
`RECOVERY_DECLINED` (attributed to the dispatched agent — `STATUS_IN_PROGRESS` /
`STATUS_NOT_SUCCESS` / `META_DISPATCH_SEQ_MISMATCH`), or the `*` catch-all
`HANDOFF_STALE_OR_ABSENT` (attributed to `skill-orchestrate/SKILL.md`, the measured occurrence
2's actual defect record). Because the quota arm is checked *before* this switch, a quota death
never reaches either defect class — it is a parallel bypass, not a reclassification after the
fact. **A context-exhaustion arm belongs at the identical structural position**, as a sibling
check alongside (not folded into) the quota arm, so it bypasses `HANDOFF_STALE_OR_ABSENT`/
`RECOVERY_DECLINED` the same way, by construction.

**What the quota arm explicitly does NOT do (its own documented MUST NOT list)**:
`system-defect-record.sh`, `skill_orchestrate_append_detected_defect`, `issue-record.sh`
"orchestration defect", artifact-round advancement, and any `rd_*` stall/strand corroboration
read/write are all skipped. `infra-failure-discrimination.md`'s own words: *"A quota death is
infrastructure, not a defect to attribute to anyone."*

**What the quota arm DOES do that a context-exhaustion arm should NOT copy**: it restores the
task's pre-dispatch status from the loop guard's `pending_dispatch` pre-image, and it halts the
*whole* `/orchestrate` invocation immediately (`quota_halt`), never waiting for
`MAX_INFRA_FAILURES`'s cap — because "a usage limit binds account-wide for the rest of the
session, so re-prompting would hit the identical wall." Context exhaustion is per-dispatch, not
account-wide, and the measured occurrence 2 shows it is recoverable with one re-prompt in the
same run. Copying quota's halt-the-run behavior would be a regression relative to what already
happened (successfully) in production.

**The already-built, never-widened fold-in mechanism for a new signal.** Separately from the
absent-handoff defect switch, `stall_suspected` (commit-gated: phase is plan/implement, no
outcome recovered, ≥1 commit landed in the dispatch window — line ~3062) and `stranded_suspected`
(heartbeat-based, via `dispatch-strand-probe.sh`'s three-term conjunction: stale heartbeat AND
artifact quiescence AND commit quiescence — line ~3072) are two *separate, never-merged* fields
feeding the identical `pending_stall_reprompt[]`/`stall_reprompted[]` relay. A third channel
already exists for exactly this "add a new trigger without touching the two canonical fields"
need: `mv3_extra_signals` (line ~3137), a free string already carrying `"outer_bound"` (watchdog
alert) and `"idle_notice"` (the Idle-Notice Variant's own bounded re-check), `"+"`-joined when
several fire. The jq filter that decides reprompt-vs-`failed_tasks` already treats
`$extra_signals != ""` as an equal-weight OR term alongside `$susp`/`$strand` (line ~3198), and
the `signal_label` composition already appends whatever `$extra_signals` carries (line ~3199).
**Adding `"context_exhaustion"` as a fourth value of this same free string, set from a new
`--context-exhausted true|false` flag mirroring `--quota-exhausted`'s plumbing, requires zero
changes to `stall_suspected`'s or `stranded_suspected`'s own trigger expressions** — directly
satisfying the dispatch's NON-GOALS ("do not weaken the existing stall conjunction").

**The remedy-text gap is real, and is NOT about detection — it's about Move 4's relay composing
one fixed instruction set regardless of which signal fired.** `orchestrate-state-machine.md`'s
"Abandoned Wrap-Up" section states five fixed instructions for every queued re-prompt
(`pending_stall_reprompt[]`), unconditionally: re-run verification in the foreground, treat any
inherited failure count as a non-exhaustive lower bound, attribute failures to recent edits vs.
pre-existing breakage, close every phase with an explicit verdict, write all three artifacts. The
`signal` field (`"stall"`, `"strand"`, `"outer_bound"`, `"idle_notice"`, `"+"`-joined) is
currently used *only* for an operator's own ledger legibility ("Routing is identical, labeling is
not") — it has no effect on which instructions Move 4 actually sends. This is the concrete
mechanism behind the dispatch's complaint: the fixed instruction set is correct for `stall`/
`strand` (the agent is idle, waiting on a notification that will never arrive, and genuinely needs
to re-verify from scratch) but wrong for context exhaustion (the agent died mid-work with 7 of 8
phases *already closed and committed* — re-verifying all of them is waste, not safety).

**`phases_completed`/`phases_total` are already available exactly where they're needed.**
`skill_corroborate_phase_counts` (WORK c) runs and sets `phases_completed`/`phases_total` at two
sites inside this same `if [ ! -f "$handoff_file" ]` branch — once right after the handoff-absent
check begins (line ~925-935, pre-dating the quota/decline-reason switch), and once inside the
return-meta-recovery path (line ~994-1026) — both strictly *before* the absent-handoff defect
switch at line ~1134 runs. The script's own output contract (header, line ~208) already emits
`phases_completed`/`phases_total` in its final JSON. `skill-orchestrate/SKILL.md`'s dispatch loop
already reads `postflight_json` into shell variables per task. So Move 4's batched re-prompt relay
(which runs after every task's Move 3 for the cycle) already has, or can trivially read, the exact
numbers decision #2 asks about — **this can be composed mechanically, not left to the lead's
judgment**, closing exactly the gap the dispatch names: "the re-prompt was issued with
hand-written scope narrowing that the contract's own remedy text does not ask for... luck, not
design." The one piece of new plumbing needed: `pending_stall_reprompt[]`/`stall_ledger[]`'s entry
shape (`{task, dispatch_seq, phase, agent, cycle, signal}`, line ~3199) does not currently carry
`phases_completed`/`phases_total` — those two fields need to be added to the entry so Move 4 can
read them back out at re-prompt-composition time without re-querying anything.

**The defect-class enum is closed (19 values) and does not need widening.**
`scripts/system-defect-record.sh` validates `--defect-class` against a closed `case` statement
(`OFF_SCHEMA_STATUS|ARTIFACTS_SHAPE_MISMATCH|...|STATE_CLAIM_STALE`), and
`system-defect-discrimination.md`'s own registry states new instances are "a closed, extensible
list — extending it is a future task's decision, not silently done by a detection site." Given
the quota precedent (a structurally identical "this is infrastructure, not a defect" case) never
needed a new enum value because it never calls `system-defect-record.sh` at all, a context-
exhaustion arm following the same non-defect posture similarly needs **no new enum value**.

**The issue-log `class` field is open, not a closed enum**, per `context/formats/issue-log.md`
("`class` is deliberately open, not a closed enum: `scripts/issue-record.sh` accepts any value").
A context-exhaustion arm can therefore still write a durable, non-"orchestration defect" issue
record (e.g. `--class "context-budget"` or similar, `--kind issue` or `--kind win` per the
Decisions section below) without any schema change, for operator visibility distinct from the
Signal A/B defect population.

**`validate-return-meta.sh`'s `partial_progress.stage` is free-text, not an allowlist.** The
dispatch's own `## The defect` section states `scripts/validate-return-meta.sh` "already accepts
a `context_exhaustion_handoff` partial-progress stage" — true in effect (any non-empty string
passes Check 6, lines ~360-389), but there is no dedicated allowlist entry naming that string;
the two places that string actually appears are `context/formats/handoff-artifact.md` and
`context/patterns/context-exhaustion-detection.md`'s own worked examples, not a validator-side
enum. Minor correction, not load-bearing for this task's design.

### External Resources

Not applicable — this is a self-contained internal design question with no external library,
API, or documentation dependency.

### Generated/Derived Companion Surfaces

None identified. `orchestrate-cycle-postflight.sh`, the `SKILL.md`/`orchestrate-state-machine.md`
pattern docs, and `infra-failure-discrimination.md`/`system-defect-discrimination.md` are all
hand-authored source-store files with no generator regenerating them from another source. The
`.claude/` deploy tree mirroring these paths is regenerated wholesale by `deploy-headless.sh`
from the whole source store on redeploy — not a partial/column-level regeneration with a
hand-authored sub-region, so there is no narrower coupling to flag here.

## Recommendations

1. **New narrated signal, mirrored plumbing.** Add `task_context_exhausted` (lead-narrated,
   same kind and same site as `task_quota_exhausted`, in `skill-orchestrate/SKILL.md`'s
   Idle-notice rule) and thread it through a new `--context-exhausted true|false` flag to
   `orchestrate-cycle-postflight.sh`, parsed exactly like `--quota-exhausted` (default `"false"`,
   so an un-updated caller's behavior is byte-identical to today — fail-safe by construction, the
   same "either signal alone defaults to charging/treating as before" posture
   `infra-failure-discrimination.md` already uses for its own two signals).
   **Positive indicators** (set `true`): `failureReason` naming context/prompt-length exhaustion
   — e.g. `"Prompt is too long"`, "context window", "maximum context length exceeded" — for the
   model the dispatch ran under. **Negative indicator** (set `false`): any `failureReason` not
   naming this cause, including a usage/quota string (routes through the existing Quota Branch
   instead) or a stale/absent `dispatch_seq` alone (routes through the ordinary Idle-Notice
   three-term trigger). Document this as a **third, independent signal** (mirroring
   `infra-failure-discrimination.md`'s own "Quota Class: A Third, Independent Signal" framing for
   consistency — this would literally become "A Fourth, Independent Signal" in that same file).

2. **Structural placement: sibling to the quota arm, not a widening of it.** Inside
   `orchestrate-cycle-postflight.sh`'s `if [ ! -f "$handoff_file" ]` block, add the
   context-exhaustion arm as its own `elif`/branch checked at the same structural position as the
   quota arm (ahead of the `case "$decline_reason" in` switch), so a context-exhausted dispatch
   never reaches `HANDOFF_STALE_OR_ABSENT` or `RECOVERY_DECLINED` at all — answering decision #1
   (non-defect classification) by construction rather than by reclassification. Mirror the
   quota arm's MUST NOT list exactly: no `system-defect-record.sh` call, no
   `skill_orchestrate_append_detected_defect` call, no artifact-round advancement, no `rd_*`
   stall/strand corroboration read/write.
   **Divergences from the quota arm, deliberate and necessary**: do **not** restore the task's
   pre-dispatch status (this dispatch's work is real and already committed — restoring status
   would misrepresent 7/8-phases-done as not-yet-started); do **not** halt the whole
   `/orchestrate` invocation (context exhaustion is per-dispatch and recoverable this run, unlike
   a usage limit that binds account-wide). Instead, set `mv3_extra_signals` to include
   `"context_exhaustion"` (new fourth value alongside `"outer_bound"`/`"idle_notice"`), feeding
   the existing `pending_stall_reprompt[]`/`stall_reprompted[]` relay with its existing one-
   re-prompt-per-`dispatch_seq` idempotency — this is explicitly the single sanctioned re-prompt
   the NON-GOALS permit, not a new budget.

3. **Make the remedy text signal-conditioned, not fixed.** Add `phases_completed`/`phases_total`
   to the `pending_stall_reprompt[]`/`stall_ledger[]` entry shape (alongside the existing `signal`
   field — both numbers are already corroborated and already in scope at that point in the
   script, per the Findings above; this is pure plumbing, not new computation). In Move 4's
   batched re-prompt relay (`orchestrate-state-machine.md`'s "Abandoned Wrap-Up" / "Loop
   obligation" subsection), branch the composed instruction text on whether `signal` contains
   `"context_exhaustion"`:
   - **If `signal` contains `"context_exhaustion"`** (alone, or combined with `stall` — a
     context-exhausted dispatch that also committed work typically satisfies `stall_suspected`'s
     own commit-gated trigger too, see Open Question below): compose "Resume at phase
     `{phases_completed + 1}` of `{phases_total}`. Phases 1–`{phases_completed}` are closed,
     already verified by their own phase commits, and MUST NOT be redone or re-verified. Do not
     re-run the full verification suite." — replacing instruction #1 of the fixed five
     ("re-run verification in the FOREGROUND") for this signal, while keeping instructions #2–5
     (treat inherited counts as unverified, attribute failures, close every phase with an
     explicit verdict, write all three artifacts) — those four are cause-agnostic and remain
     correct regardless of why the prior dispatch stopped.
   - **Otherwise** (`stall`/`strand`/`outer_bound`/`idle_notice` alone): keep the existing fixed
     five instructions unchanged — this is the genuine background-wait case, where a full
     foreground re-verification is the correct remedy, and NON-GOALS explicitly forbids weakening
     it.

4. **Record visibility without a defect.** Call `issue-record.sh` once per context-exhaustion
   arm occurrence with a free-text `--class` outside the Signal A/B vocabulary (e.g.
   `"context-budget"`) — `context/formats/issue-log.md` confirms `class` is open, not a closed
   enum, so this needs no schema change. See Decisions below for the `--kind issue` vs.
   `--kind win` choice, left as a disposition for the plan phase rather than settled here.

## Decisions

- **Decision #1 (defect class vs. non-defect outcome) — RESOLVED, recommend non-defect,
  structural bypass.** A context-exhausted dispatch that closed 7 of 8 phases with their own
  verified phase commits has not violated any schema the agent system owns (Signal A) — the
  checkpoint-before-overflow design's whole premise is that this state is recoverable, not
  broken. Recommend the Quota Class's own precedent exactly: no `system-defect-record.sh` call,
  attributed to no source-store path at all for this cause. This also resolves the task's own
  complaint about *misattribution* (the measured occurrence's `HANDOFF_STALE_OR_ABSENT` record
  named `skill-orchestrate/SKILL.md` as the fault, which is not the actual cause) — by placing the
  new arm ahead of the defect-recording switch, there is no attribution decision left to get
  wrong, because no attribution is made.

- **Decision #2 (remedy text: mechanical vs. lead judgment) — RESOLVED, recommend mechanical.**
  `phases_completed`/`phases_total` are already corroborated inside
  `orchestrate-cycle-postflight.sh` before the point a context-exhaustion arm would run, and
  already surface in this script's output JSON. Threading those two numbers into the
  `pending_stall_reprompt[]` entry lets Move 4 compose "resume at phase N+1 of M" without any new
  lead judgment call — directly closing the gap the dispatch names (the successful re-prompt in
  the measured occurrence depended on a human adding scope narrowing the contract's own text does
  not ask for).

- **Decision #3 (should the stall conjunction still fire) — NOT independently resolvable from
  code reading alone; see Open Question below.** The recommended design (Recommendation 2) does
  not require weakening or widening `stall_suspected`'s or `stranded_suspected`'s own trigger
  expressions either way — the new `mv3_extra_signals` value is additive, exactly like
  `"outer_bound"`/`"idle_notice"` already are, so NON-GOALS is satisfied regardless of how this
  question resolves. What *is* unresolved is which field(s) actually fired in the measured
  occurrence, which matters for `signal_label` composition (Recommendation 3's branch condition)
  and for writing an accurate test fixture. See Open Question.

## Risks & Mitigations

- **Risk**: a context-exhausted dispatch that is misclassified by the lead (failureReason judged
  incorrectly, or a harness that does not surface `failureReason` at all for this death mode)
  silently falls through to today's behavior. **Mitigation**: the new flag defaults to `false`,
  so a missed classification reproduces exactly today's (known-survivable, if misattributed)
  behavior — never a new, worse failure mode. This mirrors the "fail safe" posture
  `infra-failure-discrimination.md` already documents for its own two signals.
- **Risk**: `phases_completed`/`phases_total` corroboration could itself be stale or wrong (e.g.
  a plan with branched/gate-skipped phases) — the dispatch's remedy text would then name the
  wrong "next" phase. **Mitigation**: this corroboration mechanism is already trusted by WORK (f)'s
  completion-claim gate elsewhere in the same script; a context-exhaustion arm consuming the same
  numbers introduces no new trust surface. If corroboration structurally produced
  `phases_total=0` (never corroborated), the composed instruction should fall back to the generic
  five-instruction text rather than emit a nonsensical "resume at phase 1 of 0."
- **Risk**: conflating `"context_exhaustion"` with `"stall"` in `signal_label`'s `"+"`-joined
  string could make the two indistinguishable to Move 4's branch logic if both can fire together
  (see Open Question). **Mitigation**: Recommendation 3 explicitly branches on substring
  membership ("contains `context_exhaustion`"), not exact match, so a combined `"stall+
  context_exhaustion"` label still selects the phase-narrowed remedy — this is a deliberate
  precedence rule (context-exhaustion's remedy wins over stall's whenever both are present) that
  the plan phase should state explicitly rather than leave implicit in branch-ordering.

## Context Extension Recommendations

- **Topic**: Signal-conditioned re-prompt remedy composition.
- **Gap**: `orchestrate-state-machine.md`'s "Abandoned Wrap-Up" section documents exactly one
  fixed instruction set for every `pending_stall_reprompt[]` entry, with no mechanism or
  precedent for a signal-dependent remedy. This task is the first case requiring that the
  five-instruction text vary by which detector fired.
- **Recommendation**: once implemented, this pattern (signal-conditioned remedy composition keyed
  off a free-text `signal`/`mv3_extra_signals` label) is itself worth a short subsection in
  `orchestrate-state-machine.md`'s "Abandoned Wrap-Up" section — "Remedy text is now signal-
  conditioned, not fixed" — so a future fifth signal (should one arise) has a documented pattern
  to extend rather than needing to re-derive the branching convention from the context-exhaustion
  case alone.

## Open Question (for the plan phase to verify before committing to a fixture)

The dispatch's own `## What has to be decided, not just built`, item 3, asserts: *"In the
measured case the conjunction's artifact-quiescence and commit-quiescence terms were both
satisfied for innocent reasons (the dispatch had just committed, then died), and
`stall_suspected` was correctly false while the missing-handoff path fired instead."*

Reading `stall_suspected`'s own documented trigger (`phase` is `plan`/`implement`, AND no outcome
was recovered, AND ≥1 commit landed in the dispatch window — no artifact-quiescence or
commit-quiescence term at all; those two terms belong to `stranded_suspected`'s
`dispatch-strand-probe.sh` conjunction instead), the measured occurrence's own facts (phase=
implement, no outcome recovered, 7 of 8 phases closed **with their own phase commits**) appear to
satisfy `stall_suspected`'s trigger directly — which would make it `true`, not `false`, and would
also explain why the occurrence's emitted remedy text ("re-run verification in the FOREGROUND...")
matches `stall_suspected`'s own hardcoded stderr/remedy string verbatim (line ~3068 of
`orchestrate-cycle-postflight.sh`), rather than requiring a human to have improvised that specific
phrasing independently.

Per this dispatch file's own "Recorded Starting Position" caveat ("No part of that description
has been independently re-verified against live code, a build, or an external repository's state
at composition time — re-derive any claim about external state before scoping work on it"), this
discrepancy was **not resolved** within this research pass — doing so would require either the
original session's own transcript/log (not available to this agent) or a reconstructed fixture run
against the live script with the measured occurrence's exact shape (handoff absent, phase=
implement, `.return-meta.json` entirely missing or unparseable — i.e. `decline_reason` falling to
the `*` catch-all rather than `STATUS_IN_PROGRESS` — AND ≥1 commit landed in the dispatch window).
**Recommend the plan phase build and run exactly that fixture first**, before writing the
production code change, to settle definitively whether `stall_suspected` was true or false in
this shape — the answer changes whether Recommendation 3's `signal_label` in the measured case
would have read `"context_exhaustion"` alone or `"stall+context_exhaustion"`, and the plan's own
test-fixture acceptance criterion (LANDING TARGET's "a test fixture covering the context-
exhaustion branch alongside the existing stall and quota fixtures") should assert the correct one
rather than whichever was guessed.

## Appendix

- Search/read queries used: `grep -n "HANDOFF_STALE_OR_ABSENT\|stall_suspected\|failureReason\|
  RECOVERY_DECLINED\|not_terminal\|abandoned.wrap.up\|quota"` over
  `scripts/orchestrate-cycle-postflight.sh`; targeted `Read` passes over
  `scripts/orchestrate-cycle-postflight.sh` (lines 1-300, 1095-1400, 3120-3180, 3150-3210),
  `context/patterns/infra-failure-discrimination.md` (full), `context/patterns/context-
  exhaustion-detection.md` (full), `context/patterns/checkpoint-before-overflow.md` (full,
  excerpted), `docs/architecture/orchestrate-state-machine.md` (lines 1541-1900, Idle-Notice
  Variant and Abandoned Wrap-Up/Strand Variant sections), `skills/skill-orchestrate/SKILL.md`
  (lines 150-260, 303-392), `context/patterns/system-defect-discrimination.md` (lines 1-250),
  `scripts/system-defect-record.sh` (defect-class enum), `context/formats/issue-log.md` (seed
  class / open-vocabulary section); `grep -rn "Prompt is too long"`,
  `grep -rn "context_exhaustion"`, `grep -n "partial_progress" scripts/validate-return-meta.sh`
  repo-wide, to confirm the "Prompt is too long" failureReason string's historical precedent and
  check the dispatch's own factual claims against the validator's actual behavior.
- References: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`,
  `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md`,
  `agent-system/extensions/core/context/patterns/context-exhaustion-detection.md`,
  `agent-system/extensions/core/context/patterns/checkpoint-before-overflow.md`,
  `agent-system/extensions/core/context/patterns/system-defect-discrimination.md`,
  `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`,
  `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`,
  `agent-system/extensions/core/scripts/system-defect-record.sh`,
  `agent-system/extensions/core/context/formats/issue-log.md`,
  `agent-system/extensions/core/scripts/validate-return-meta.sh`.
