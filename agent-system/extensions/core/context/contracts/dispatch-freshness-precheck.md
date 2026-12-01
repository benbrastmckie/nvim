# Dispatch Freshness Precheck (Canonical Fragment)

This file is the single authoritative source for the dispatch-freshness-precheck paragraph that
every dispatch_seq-receiving agent carries in its `## Dispatch File` section (or, for the one
receiver with no such section, a hand-placed equivalent). It exists so the paragraph has exactly
one place to edit, instead of drifting independently across 65 agent files.

## Generated-Copy Source, Not an `@`-Import

**This fragment is a generated-copy source, read by a human or a lint script — it is NOT
`@`-imported into agent bodies at spawn time.** The same constraint documented in
`no-task-references-bullet.md` applies here: `@`-references inside an agent body do not
auto-resolve when Claude Code spawns a subagent. An agent body carries a **literal copy** of the
paragraph below; `lint-agent-contracts.sh`'s dispatch-freshness check keeps every copy in sync by
comparing it against this file at runtime, not against a hardcoded string baked into the lint —
mirroring Checks C and F's own read-from-fragment mechanism.

## The Defect This Closes

A dispatch whose `dispatch_seq` has been superseded — a newer dispatch already minted for the
same task, or the task's own status already terminal — is still deliverable, and was observed
being delivered: a plan dispatch reached a planner-agent after its task had completed its entire
lifecycle, with every piece of state needed to recognise the supersession already on disk and
already consistent. The receiving agent happened to refuse on its own initiative because its
output path collided with work already done — a fortunate accident, not an enforced contract. A
dispatch whose output path did not collide would have proceeded and overwritten live state.
Freshness was checked only on the RETURN side (`orchestrate-cycle-postflight.sh`'s staleness and
identity gates, `orchestrate-recover-outcome.sh`'s `dispatch_seq` comparison); nothing validated
identity at dispatch CONSUMPTION time. This fragment, plus the generated dispatch-file section it
pairs with (`orchestrate-build-dispatch.sh`'s unconditional `## Dispatch Freshness Precheck`
emitter), closes that gap.

## The Precheck Paragraph

Copy this exact text (held on a single physical line, never wrapped across multiple lines —
`lint-agent-contracts.sh` matches it with `grep -qF` against one line, so a correctly-worded
paragraph that is line-wrapped still fails the check) into the target agent's `## Dispatch File`
section, as the final sentence (or, for the one agent with no such section, placed wherever that
file first reads its dispatch context):

```
Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.
```

## The Three Verdicts

`orchestrate-check-dispatch-fresh.sh` (the read-only verdict script this precheck invokes) prints
exactly one line on stdout:

- **`FRESH`** — neither the live `.orchestrator-loop-guard` `dispatch_seq_counter` nor the task's
  persisted status in `specs/state.json` found supersession. Proceed normally — this is the
  ordinary case for every dispatch that has not been superseded.
- **`SUPERSEDED: <reason>`** — this dispatch's own `dispatch_seq` is strictly less than the live
  counter (a newer dispatch has already been minted for this task), or the task's persisted
  status is `completed`, `abandoned`, `expanded`, or `hold`. Either signal alone is sufficient.
  **Abort as an explicit no-op**: author no artifact of any kind, write no `.return-meta.json`,
  write no `.orchestrator-handoff.json`, make no status transition. Write the sidecar described
  below instead, record the abort via `issue-record.sh` (see below), and end the turn — there is
  nothing further for this dispatch to do.
- **`INDETERMINATE: <reason>`** — the counter axis could not be evaluated cleanly (this
  dispatch's own `dispatch_seq` exceeds the live counter — a flush/ordering anomaly, unobserved
  but structurally possible — or the guard file is missing/unparseable), and the status axis
  alone did not find supersession. **Proceed normally.** This is not a license to abort or to
  retry the precheck; it is a degraded-but-safe signal, and the anomaly is recorded (the
  underlying script already emits a `WARN` to stderr), not acted on further by the agent.

A dispatch whose own `dispatch_seq` exactly equals the live counter is `FRESH`, never
`SUPERSEDED` — this is what protects the stall/strand re-prompt relay, which deliberately
re-dispatches at the SAME `dispatch_seq` without minting a new one. A legitimate same-seq retry
always reads back an EQUAL counter, never a greater one, so this predicate can never mistake it
for a superseded dispatch.

## The Sidecar Contract

On a `SUPERSEDED` verdict, write `<task_dir>/.dispatch/<own_dispatch_seq>.superseded.json` —
never `.return-meta.json` or `.orchestrator-handoff.json`, both of which are SHARED per-task
paths that may already hold a different, newer dispatch's authoritative record. A per-dispatch
sidecar, keyed by this dispatch's own `dispatch_seq`, cannot clobber anything. Fields:

```json
{
  "dispatch_seq": 2,
  "phase": "plan",
  "observed_counter": 3,
  "observed_status": "completed",
  "verdict_reason": "own_dispatch_seq=2 < dispatch_seq_counter=3",
  "agent_type": "planner-agent",
  "session_id": "sess_...",
  "aborted_at": "2026-01-01T00:00:00Z"
}
```

`phase`, `agent_type`, and `session_id` come from this dispatch's own delegation context — the
same values this agent would otherwise have echoed into `.return-meta.json`. `observed_counter`
and `observed_status` are whatever this dispatch itself just read (the live counter and persisted
status at the moment of the check), not re-derived. `verdict_reason` is the `<reason>` text the
verdict script printed after its colon.

## The `issue-record.sh` Call On Abort

Record the abort non-blockingly, exactly as every other dispatch's Issue Log obligation already
does:

```
bash .claude/scripts/issue-record.sh --task-dir "<task_dir_abs>" \
  --kind issue --class "superseded-dispatch-noop" --severity none \
  --what-happened "Dispatch aborted at the freshness precheck: <reason from the SUPERSEDED verdict>" \
  --phase <phase> --dispatch-seq <own_dispatch_seq> \
  >/dev/null 2>&1 || true
```

A failure here must never block the abort itself — the sidecar write is the durable record; this
call is best-effort visibility on top of it.

## The Dispatch File's Own Interpolated Command

Every generated dispatch file carries an unconditional `## Dispatch Freshness Precheck` section
(emitted by `orchestrate-build-dispatch.sh`, immediately after `## Identity`) with the full
`orchestrate-check-dispatch-fresh.sh` invocation already interpolated with this dispatch's own
`<task_dir_abs>`, `<own_dispatch_seq>`, and `<task_number>`. Run that command exactly as written
there — never reconstruct or re-derive its arguments by hand in this fragment or in the agent's
own body.

## Classification Rule: Which Agents Must Carry the Paragraph

An agent MUST carry this paragraph **if and only if it is a real receiver of an
orchestrator-minted `dispatch_seq`** — i.e. it is dispatched through `skill-orchestrate`'s
dispatch table (directly or via a domain research/plan/implement skill) and its own contract
already echoes `dispatch_seq` into `.return-meta.json`/`.orchestrator-handoff.json`. This is a
decision, stated explicitly, not an omission:

**In scope**: every agent carrying the `## Dispatch File` boilerplate section (the generated
dispatch-file route already reaches these, but the paragraph still belongs in each agent's own
contract to resolve the Stage-0 ordering ambiguity — see this fragment's placement note below),
plus `core/agents/reviser-agent.md`, which carries `dispatch_seq` but has no `## Dispatch File`
header at all and needs the paragraph hand-placed wherever it first reads its dispatch context.

**Out of scope (deliberate exclusions — never receive an orchestrator-minted `dispatch_seq`)**:
an agent dispatched directly by its own skill via the Agent tool rather than through
`skill-orchestrate`'s dispatch table, or one whose only output is a console-only text return with
no file-based metadata exchange at all. Confirmed by reading each file's full dispatch and
terminal-metadata behavior, not inferred from absence alone — the same discipline Check F's own
exclusion list already documents for the sibling `.return-meta.json` artifacts template.

## Placement

Insert the paragraph as the **last sentence** of the target agent's existing `## Dispatch File`
section, after its existing content — matching how the no-task-references bullet is placed as
the last numbered item of a MUST NOT list rather than interleaved with surrounding text. For
`reviser-agent.md` (no `## Dispatch File` header), place the equivalent paragraph wherever that
file first reads its dispatch context, as its own short paragraph. Do not renumber, reword, or
reflow any surrounding text in either case.

## Design Decisions: Why Two Carrier Routes, and Why No New Status Value

**Two carrier routes, for two different reasons, neither sufficient alone.** The precheck
obligation is carried by BOTH the generated `## Dispatch Freshness Precheck` section
(`orchestrate-build-dispatch.sh`, emitted unconditionally into every composed dispatch file,
immediately after `## Identity`) and this paragraph, placed in each agent's own `## Dispatch
File` section (or hand-placed equivalent). The two routes exist for genuinely different reasons:
- The generated dispatch-file section is the non-skippable carrier: every agent is contractually
  required to read its dispatch file in full before anything else, and this is one authoring
  site that reaches every current and future receiver automatically, with no per-agent file to
  remember to update.
- The agent-file paragraph resolves an ordering ambiguity the dispatch-file route alone cannot:
  each agent's own contract already says its Stage 0 early-metadata write happens "before any
  substantive work," and an agent reading only its own contract would have no way to know the
  precheck must run even earlier than that. It also makes the obligation visible in the agent's
  own system prompt, not only in a file it must remember to act on.

Lint coverage (Check P in `lint-agent-contracts.sh`) is what keeps the two routes from drifting
apart over time — it is not itself a third carrier, only the mechanism that proves the
agent-file half of the pair stays correct as agents are added or edited.

**No new canonical `.return-meta.json` status value.** The vocabulary
`scripts/lib/return-meta-status-vocabulary.sh` defines is deliberately a closed 8-value table,
and widening it would require touching roughly 8 separate literal `case` ladders across this
codebase (`validate-return-meta.sh`, `validate-handoff.sh`, `skill-base.sh`,
`reconcile-task-status.sh`, `orchestrate-cycle-postflight.sh` in two places,
`orchestrate-stage5-postflight.sh`, plus this schema's own prose documentation) for a case that
never writes `.return-meta.json` at all. The sidecar file plus `META_SUPERSEDED_NOOP` as a new
`orchestrate-recover-outcome.sh` reason / `orchestrate-cycle-postflight.sh` decline-reason value
buys the same outcome — a correct no-op, classified as such, never mistaken for a failure — at a
fraction of the cost, and it keeps every return-side staleness and identity gate not merely
preserved but entirely untouched, since the shared return-side files are never written on this
path at all.

## Normative Cross-Reference

This fragment records the copyable paragraph and the sidecar/verdict contract it refers to;
`context/standards/orchestrator-runtime-files.md` documents the `.dispatch/{seq}.superseded.json`
sidecar's full lifecycle (writer, readers, lifetime) alongside the other per-task runtime files,
and `orchestrate-recover-outcome.sh`'s own header documents how the return side classifies a
dispatch that aborted this way. Neither file is readable as the sole authority on its own.
