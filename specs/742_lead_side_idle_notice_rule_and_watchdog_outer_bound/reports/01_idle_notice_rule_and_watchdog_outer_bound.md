# Research Report: Task #742

**Task**: 742 - Lead-side idle-notice rule and watchdog outer-bound fix
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: medium
**Dependencies**: None (concurrent siblings 570/577/740/510 touch adjacent orchestrate files on
non-overlapping line ranges — see Territory note below)
**Sources/Inputs**: - Codebase (agent-system/extensions/core source store), direct script reads
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Change (2) (watchdog silent exit at the outer bound) is **confirmed verbatim** against the live
  source: `orchestrate-dispatch-watchdog.sh` lines 258-264 print a diagnostic to stderr and
  `exit 0` with no alert row written whenever the inner sweep loop is killed by `timeout
  "$OUTER_BOUND"` (`rc -eq 124`), regardless of whether the dispatch is still open.
- Change (1) (a lead-side rule for an idle notification arriving while a task's
  `.orchestrator-handoff.json` still carries a stale `dispatch_seq`) has **no existing
  instruction anywhere in the source store** — a repo-wide grep for `idle notice`,
  `notify_when_idle`, `ListAgents`, and `SendMessage` inside `agent-system/` returns no hits in
  any orchestrate-related file. `skill-orchestrate/SKILL.md` and
  `docs/architecture/orchestrate-state-machine.md` model dispatch liveness entirely through
  `stall_suspected` (commit-gated) and `stranded_suspected` (heartbeat/probe-gated), both of which
  are computed by `orchestrate-cycle-postflight.sh` **after** a dispatched Agent call has already
  returned control to the lead — there is no documented path for a signal arriving while the
  Agent call is still outstanding.
- The primitive change (1) needs for "confirm no child process of the run is live" **already
  exists and needs no new code**: `dispatch-strand-probe.sh`'s measured three-term conjunction
  (heartbeat staleness AND artifact quiescence AND commit quiescence) is exactly the
  not-a-`ps`/`pgrep` liveness check the codebase's own conventions require
  (`bounded-build-waiter.md` Rule 2; the probe's own header explicitly rejects a
  process-descendant walk for the same reason). The only missing piece is a **call site** that
  invokes this probe from the new trigger (an idle notification), not a new detector.
- Recommended placement for change (1): a new subsection sibling to "Abandoned Wrap-Up" / "The
  Strand Variant: `stranded_suspected`" in `orchestrate-state-machine.md`, stating the rule, plus
  a short pointer in `skill-orchestrate/SKILL.md` near the existing watchdog-launch and Move 3
  code blocks. Recommended mechanism: route into the SAME `pending_stall_reprompt[]` /
  `stall_reprompted[]` relay the existing two signals already share, adding a third `signal`
  value (e.g. `"idle_notice"`) rather than inventing a parallel re-prompt path.
- Recommended placement for change (2): a code-level fix to `orchestrate-dispatch-watchdog.sh`'s
  `rc -eq 124` branch (lines 260-263), writing a new, **verdict-discriminated** alert row
  (e.g. `verdict: "outer_bound_reached"`) rather than silently returning. A design flag worth the
  planner's attention: `skill-orchestrate/SKILL.md`'s current alert-fold logic (lines 258-263)
  matches any alert row for `{task, dispatch_seq}` without inspecting `.verdict`, so an
  undifferentiated new row would be folded into `stranded_suspected=true` exactly like a real
  `stranded` verdict — this may be acceptable (reuse the same relay) or may need an explicit
  verdict check, and is a decision for the plan phase, not settled here.

## Context & Scope

Researched the mechanical basis for two lead/watchdog-side behavioral gaps named in the task
description, verifying each against live source rather than trusting the description's own
unverified recorded-at-2026-11-28 claims (per this dispatch's "Recorded Starting Position"
obligation):

1. A lead receiving a harness idle notification for a dispatched agent while that task's
   `.orchestrator-handoff.json` still carries an older `dispatch_seq` than the one minted for the
   current dispatch — what rule, if any, governs this, and what existing mechanism it should
   reuse.
2. `orchestrate-dispatch-watchdog.sh` reaching its `--outer-bound` with the dispatch still
   unresolved — what it currently does, and how it should instead keep watching or alert.

Both are scoped to **lead-side and watchdog-side** behavior only; the task description explicitly
excludes the agent-side bounded-waiter contract (already covered by
`context/patterns/bounded-build-waiter.md` and the agent-contract bullet it generates) as
separate work, and this research respects that boundary.

All reads were taken against the **source store**
(`/home/benjamin/.config/nvim/agent-system/extensions/core`), not the deployed `.claude/` mirror,
per this dispatch's `<deploy-freshness-context>` (the deployed core extension is stale) and
`.claude/rules/source-store-deploy-boundary.md`.

## Findings

### Codebase Patterns

**Existing liveness/stall detectors (`orchestrate-state-machine.md`, "Abandoned Wrap-Up"
section, line ~1233 onward):**

- `stall_suspected` — computed by `orchestrate-cycle-postflight.sh`: phase is `plan` or
  `implement`, no outcome recovered, AND `git log --since=@<dispatch_start_ts>` over the task
  directory counts ≥1 commit. Commit-gated; blind to a dispatch that committed nothing at all.
- `stranded_suspected` — computed from `dispatch-strand-probe.sh`'s verdict, gated on
  `have_outcome != true` but NOT on commit count and NOT restricted to `plan`/`implement`. Closes
  `stall_suspected`'s blind spot (the historical motivating case: a research dispatch that wrote
  nothing and committed nothing, having ended its turn mid-wait on a Monitor notification that
  never arrived).
- Both route into the **identical** one-re-prompt relay: `skill-orchestrate/SKILL.md` Move 3
  accumulates a `{task, dispatch_seq, phase, agent, cycle, signal}` entry into
  `pending_stall_reprompt[]`/`stall_ledger[]` (via the `$susp or $strand` predicate, SKILL.md
  lines 301-310); Move 4's batched relay (sited beside the `AskUserQuestion` relay) drains it with
  one fresh `Agent` call per entry, re-running postflight afterward and moving the entry to
  `stall_reprompted[]` keyed on `{task, dispatch_seq}` — the idempotency key that bounds the
  obligation to exactly one re-prompt per dispatch.
- Both detectors are computed **only inside `orchestrate-cycle-postflight.sh`, run from Move 3,
  which itself runs "after ALL Agent calls from Move 2 complete"** (SKILL.md line 223). There is
  no code path today that evaluates liveness **before** a dispatched Agent call returns — which
  is exactly the gap an out-of-band harness idle notification would need to fill, since by
  definition it can arrive while the lead believes the dispatch is still outstanding.

**`dispatch-strand-probe.sh` — the reusable liveness primitive:**

Read in full (`agent-system/extensions/core/scripts/dispatch-strand-probe.sh`). Its measured
conjunction for a `stranded` verdict: (1) `task-lock.sh check`'s heartbeat is stale
(`held-live`/`held-stale`), AND (2) no file under the task directory (excluding `.lock/` and
`.dispatch/`) has an mtime inside the staleness window, AND (3) zero commits touching the task
directory in that same window. Two signals are *deliberately* rejected by its own header
docstring: a process-descendant walk (the recorded holder pid is commonly a shared ancestor
`claude` process, so descendants can't be attributed to one dispatch — and `ps | grep`/`pgrep -f`
are forbidden outright by `bounded-build-waiter.md` Rule 2) and system load (not task-attributable).
This is precisely the shape "confirm no child process of the run is live" needs to resolve to in
this codebase's own conventions — a literal child-process check is the exact forbidden shape; the
probe's quiescence conjunction is the sanctioned substitute already built, tested
(`scripts/tests/test-orchestrate-dispatch-watchdog.sh` exercises it indirectly via the watchdog;
the probe itself likely has its own fixture suite not read in this pass), and wired into two other
consumers (`orchestrate-cycle-postflight.sh`, `reconcile-task-status.sh`'s demotion gate).

**Watchdog outer-bound behavior — confirmed verbatim (`orchestrate-dispatch-watchdog.sh`):**

```bash
# lines 254-264
export _WATCHDOG_INTERNAL_SWEEP_LOOP=1
timeout "$OUTER_BOUND" bash "${BASH_SOURCE[0]}" --session "$SESSION_ID" --alert-file "$ALERT_FILE" \
  --poll-interval "$POLL_INTERVAL" --outer-bound "$OUTER_BOUND" --repo-root "$PROJECT_ROOT" \
  "${TASK_PAIRS[@]}"
rc=$?

if [ "$rc" -eq 124 ]; then
  echo "orchestrate-dispatch-watchdog.sh: outer bound (${OUTER_BOUND}s) reached with no stranded verdict observed; exiting clean." >&2
  exit 0
fi
exit "$rc"
```

The header docstring (lines 73-76) states this as intended behavior: "0 - outer bound reached...
with no alert written." Default `--outer-bound` is 3000s (50 minutes) — the task description's
"86 minutes" eighth-dispatch scenario would indeed blow straight through this bound with the
watchdog exiting silently partway through, matching the description's claim exactly. The
corresponding fixture test (`scripts/tests/test-orchestrate-dispatch-watchdog.sh`, "Case 4: the
outer bound itself terminates the loop within a bounded wall-clock") currently *asserts* the
clean, no-alert exit as correct — this test will need updating alongside any fix.

**How a watchdog alert is currently consumed (`skill-orchestrate/SKILL.md` Move 3, lines
258-263):**

```bash
if [ -n "${alert_file:-}" ] && [ -f "$alert_file" ]; then
  watchdog_alert_hit=$(jq -r --argjson tn "$t" --argjson ds "${dispatch_seq_for_row:-null}" \
    'select(.task == $tn and .dispatch_seq == $ds) | true' "$alert_file" 2>/dev/null | head -n1)
  [ "$watchdog_alert_hit" = "true" ] && stranded_suspected="true"
fi
```

This match is **not discriminated by `.verdict`** — any row in the alert file for the
`{task, dispatch_seq}` pair sets `stranded_suspected=true`. Today that is harmless because
`write_alert` is only ever called from inside the `verdict == "stranded"` branch of the sweep
loop (watchdog script lines 241-247), so every row in the file is in fact a `stranded` verdict.
A fix for change (2) that writes a *new*, differently-meant verdict (e.g.
`"outer_bound_reached"`, meaning "we stopped watching, not that we observed stranding") into the
SAME alert file would, under this unchanged matching code, also be folded into
`stranded_suspected=true` — which may be the intended, simplest reuse of the existing relay, or
may be too strong a claim for weaker evidence. This is called out explicitly in Risks below as a
decision the plan phase must make, not resolved by this research.

**`.orchestrator-handoff.json`'s `dispatch_seq` field and its documented limits
(`docs/architecture/handoff-schema.md`, "Readers MUST check freshness" and `dispatch_seq` field
sections):**

- `dispatch_seq` is the orchestrator-minted, unforgeable per-dispatch identity, embedded in the
  delegation context before the `Agent` call and echoed back in the handoff.
- The schema doc already states explicitly: "a stale `dispatch_seq` is also the cheapest, most
  direct stranded-dispatch signal... Its weakness is equally plain though: a stale seq cannot by
  itself distinguish an abandoned wrap-up... from a dispatch that died before doing anything at
  all... For that reason it is used here for rejection and recovery attribution only, **never as
  the trigger for a re-prompt**" — `stall_suspected`'s commit-gated conjunction is what the schema
  doc names as the actual discriminator today.
- Change (1)'s proposed rule effectively proposes a **third**, new way a stale `dispatch_seq`
  observation becomes actionable: not as the sole trigger (which the schema doc rules out), but
  as a trigger **conjoined with an idle notification plus a live-process check** — closer in
  shape to `stranded_suspected`'s "heartbeat staleness AND quiescence" conjunction than to a bare
  `dispatch_seq` check alone. The plan phase should be explicit that this conjunction, not a bare
  `dispatch_seq` mismatch, is what fires the new rule — otherwise it would directly contradict the
  schema doc's existing "never as the trigger for a re-prompt" ruling on `dispatch_seq` alone.

**No existing modeling of the harness's background-agent/idle-notification mechanism:**

A repo-wide search (`grep -rln "notify_when_idle\|idle notice\|idle notification\|Cross-session
idle\|ListAgents\|SendMessage"` across `agent-system/`) returns no hits in any
orchestrate-related file. The entire `orchestrate-state-machine.md`/`SKILL.md` model treats a
dispatch as a synchronous `Agent` tool call that returns control to the lead when done (Move 2
"never interleaved with dispatch", Move 3 "After ALL Agent calls from Move 2 complete"). The only
other "cross-session" concept documented anywhere in the source store
(`context/patterns/task-lock.md`, `scripts/orchestrate-batch-admit.sh`) refers to **separate
concurrent `/orchestrate` invocations** racing over the same task via `task-lock.sh`'s session
registry — a different axis entirely from one lead session's own dispatched-agent idle
notification, and not a usable precedent for this rule's wording.

## Recommendations

1. **Document the rule as a third input to the existing Abandoned-Wrap-Up relay, not a new relay.**
   Add a subsection to `orchestrate-state-machine.md` sibling to "The Strand Variant:
   `stranded_suspected`" (e.g. "The Idle-Notice Variant"), stating:
   - Trigger: an idle notification arrives for a dispatched agent AND that task's
     `.orchestrator-handoff.json` (or absence thereof) carries a `dispatch_seq` other than the
     one minted for the live dispatch (mirrors the "mismatch"/"absent" cases
     `handoff-schema.md`'s `dispatch_seq` field definition already names).
   - Confirmation step: before queuing a re-prompt, confirm no child process of the run is live —
     call `dispatch-strand-probe.sh` (not a `ps`/`pgrep` scan) and require its quiescence
     conjunction, mirroring `stranded_suspected`'s own gating logic rather than duplicating it.
   - Action: queue exactly one re-prompt, via the SAME `pending_stall_reprompt[]`/
     `stall_reprompted[]` idempotency key and batched-relay mechanism `stranded_suspected`
     already uses — extend the `signal` enum (`"stall"`/`"strand"`/`"stall+strand"`) with a new
     value for this path rather than inventing a parallel bookkeeping structure.
2. **Add a short, explicit pointer in `skill-orchestrate/SKILL.md`** near the watchdog-launch
   block (around line 200) and/or Move 3 (around line 220), naming the new rule and pointing at
   the `orchestrate-state-machine.md` subsection, so a lead reading SKILL.md's compact form is not
   left to improvise — this directly answers the task description's stated complaint
   ("SKILL.md gives no instruction for it").
3. **Fix the watchdog's outer-bound branch** (`orchestrate-dispatch-watchdog.sh` lines 260-263) to
   write an alert row instead of silently exiting 0, with a verdict value distinct from
   `"stranded"` (e.g. `"outer_bound_reached"`) so a reader of the alert file (human or the Move 3
   fold-in logic) can tell "we definitively observed stranding" apart from "we stopped watching
   with the dispatch still open." Update `scripts/tests/test-orchestrate-dispatch-watchdog.sh`'s
   "Case 4" fixture accordingly (it currently asserts the opposite, soon-to-be-stale behavior).
4. **"Keep watching" is the less-consistent alternative and should be the fallback, not the
   default.** The codebase's conventions (`bounded-build-waiter.md`, `external-process-wait.md`)
   consistently prefer a hard, bounded wait over an open-ended one; an unbounded or
   self-relaunching watchdog would be the one process in this whole mechanism that never
   terminates on its own, which cuts against that convention. If "keep watching" is chosen anyway,
   it should still be internally bounded (e.g. a capped number of outer-bound re-arms, each
   writing its own alert row) rather than truly unbounded.
5. **Decide, at plan time, whether the new watchdog verdict should fold into `stranded_suspected`
   via the unchanged generic match, or whether `SKILL.md`'s Move 3 fold-in logic (lines 258-263)
   needs an explicit `.verdict == "stranded"` filter** to keep the two signals from being silently
   conflated. This is a one-line but consequential choice flagged in Findings above; this research
   does not resolve it.

## Decisions

- Scoped this research strictly to lead-side (skill-orchestrate/orchestrate-state-machine.md) and
  watchdog-side (orchestrate-dispatch-watchdog.sh) behavior, per the task description's explicit
  exclusion of the agent-side bounded-waiter contract as separate work.
- Verified both halves of the task description's claim directly against live source rather than
  accepting the 2-day-old recorded description at face value (per this dispatch's Recorded
  Starting Position obligation): change (2)'s claim is confirmed verbatim; change (1)'s "no
  instruction exists" claim is confirmed by direct repo-wide grep showing zero hits.
- Identified that no new liveness-detection code is needed for change (1) — `dispatch-strand-probe.sh`
  already is the sanctioned non-`ps`/`pgrep` child-process-liveness check — narrowing the
  implementation work to a documentation addition plus a new call site/trigger wiring, not a new
  detector script.

## Risks & Mitigations

- **Risk**: folding a new, weaker-evidence watchdog verdict (`outer_bound_reached`) into the
  existing `stranded_suspected` boolean via SKILL.md's unchanged, verdict-blind match could
  overstate confidence (treating "we stopped watching" as "we confirmed stranding"), triggering a
  re-prompt relay on weaker grounds than the mechanism's existing two signals.
  **Mitigation**: flagged explicitly in Recommendations #5 above as a plan-time decision; either
  add a verdict filter or deliberately accept the fold-in with that caveat documented.
- **Risk**: the new idle-notice rule, if worded as "a stale `dispatch_seq` alone triggers a
  re-prompt," would directly contradict `handoff-schema.md`'s existing, on-the-record ruling that
  a stale `dispatch_seq` is "never" the re-prompt trigger by itself.
  **Mitigation**: worded the recommended rule (Recommendation #1) as a conjunction — idle
  notification AND stale/absent `dispatch_seq` AND confirmed-no-live-child-process — never a bare
  `dispatch_seq` check, so it adds a new conjunction rather than overriding the existing ruling.
- **Risk**: extending the `signal` enum with a new value is a change to a documented, tested field
  shape (`pending_stall_reprompt[]`/`stall_ledger[]` entries); any consumer or test asserting the
  closed three-value enum (`"stall"`/`"strand"`/`"stall+strand"`) will need updating.
  **Mitigation**: named explicitly in Recommendation #1 so the plan phase scopes this file-by-file
  rather than discovering it mid-implementation.

## Context Extension Recommendations

- **Topic**: the harness's cross-session/background-agent idle-notification mechanism
  (`notify_when_idle`, `[Cross-session idle notice]`) as it relates to `/orchestrate`'s own
  dispatch model.
- **Gap**: no context file in `agent-system/extensions/core/context/` documents this mechanism at
  all, despite `skill-orchestrate`'s real operational substrate apparently relying on it for
  dispatches that run as addressable background sessions (observed directly in this research
  agent's own runtime environment, which lists numerous sibling `research-*`/`plan-*`/`impl-*`
  named agents addressable via `SendMessage`) rather than purely as synchronous, in-turn `Agent`
  tool calls as `orchestrate-state-machine.md`'s prose implies.
- **Recommendation**: once change (1) lands, consider a short context file (e.g.
  `context/patterns/idle-notice-handling.md`) documenting the mechanism generally, so future
  mechanisms needing the same signal (not just the Abandoned-Wrap-Up relay) have one canonical
  place to point at, mirroring how `task-lock.md` centralizes `session_liveness()`.

## Appendix

Search queries / reads used:
- `jq -r '.extensions.core.source_dir'` against `.claude-extensions.json` to resolve the source
  store per `source-store-deploy-boundary.md`.
- `find . -iname "*watchdog*" -o -iname "*handoff-schema*"` in the core extension source.
- Full read: `scripts/orchestrate-dispatch-watchdog.sh`.
- Full read: `scripts/dispatch-strand-probe.sh`.
- Targeted reads: `skills/skill-orchestrate/SKILL.md` (watchdog launch block, Move 3 block, grep
  hits for `stall_suspected`/`Abandoned Wrap-Up`/`idle`/`stranded_suspected`/`dispatch_seq`).
- Targeted read: `docs/architecture/orchestrate-state-machine.md` lines 1233-1632 ("Abandoned
  Wrap-Up" through "Loop-Owned Runtime State" sections).
- Targeted read: `docs/architecture/handoff-schema.md` lines 1-230 (dispatch_seq field,
  freshness-check narrative).
- Repo-wide grep for `idle`/`notify_when_idle`/`ListAgents`/`SendMessage`/`cross-session` across
  `agent-system/` to confirm absence of existing coverage.
- Grep of `scripts/tests/test-orchestrate-dispatch-watchdog.sh` for existing outer-bound test
  coverage ("Case 4").
