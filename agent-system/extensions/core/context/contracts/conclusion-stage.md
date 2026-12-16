# Orchestration Conclusion Stage (Move 5)

## Overview

The conclusion stage is a distinct stage of `/orchestrate`, running **exactly once per
invocation**, strictly **after** the batch's own Move 4 finalization sequence has emitted its
consolidated output and closed and committed its own state. It is not a per-task step and it is
not folded into any per-dispatch postflight — see
`context/standards/postflight-tool-restrictions.md`'s "Conclusion Stage (Move 5) Tool
Restrictions" section for the boundary that keeps it a separate actor from Move 3 postflight.

The stage proposes three channels of follow-on work, derived from evidence rather than composed
from the orchestrator's own recollection of the run:

- **(a) Direct fixes** to make now, executed by a dispatched implementation agent.
- **(b) Agent-system changes**, recorded as evidence for a later, deliberate consumer — never
  dispatched or executed by this stage.
- **(c) Follow-up tasks**, recorded as evidence for the same deliberate consumer — never created
  as task directories by this stage.

Only channel (a) executes anything. Channels (b) and (c) append their classified proposals,
with citations, to the evidence store under `specs/` (see "The Executable Stage Body" below) and
do nothing else — no dispatch, no task creation, no `specs/state.json` write. That store is
durable in the git-history-backed sense under the default tracked posture, and local-disk-only
under the whole-tree `specs/` gitignore opt-in; see Steps 4b/4c below for the exact guarantee
each posture provides. Channel (a) fires
**only** on its own separate, explicit user approval, and no channel may fire on another
channel's approval. This invariant is the stage's load-bearing acceptance claim and is proven
mechanically, not only stated in prose — see "The Approval Ledger" below and
`scripts/orchestrate-conclusion-aggregate.sh`'s `--record-approval` / `--check-approval` pair.

A task description or plan phase that names this stage as the filer of channel (b) or (c)
follow-on work is malformed — only channel (a) executes anything, as stated above. Such a
description must instead ask its dispatch for the evidence this stage consumes; see
`docs/reference/standards/multi-task-creation-standard.md`'s "Requesting a Proposal Packet, Not
Filing, From an Autonomous Dispatch" subsection.

This file's companion section, "## The Executable Stage Body" (added once the mechanical half of
the stage exists), is the verbatim-executed procedure. This half — the derivation contract — is
loaded first and describes *where the stage's content comes from* and *how an entry becomes a
proposal*, independent of the step-by-step execution mechanics.

## The Evidence Base

The stage's proposals are not composed from memory of the run. They are **derived from the
per-task issue logs** of every task the invocation touched: `specs/{NNN}_{SLUG}/issues.jsonl`,
written by `scripts/issue-record.sh` (see `context/formats/issue-log.md` for the full schema).
That log is the sole payload source for this stage's three channels.

`.return-meta.json`'s `metadata.detected_defects` field and the "System Defects Detected" output
table documented in `commands/orchestrate.md` are a **separate, unconditional, ungated
observation channel**. They are never merged into or subsumed by this stage, for a structural
reason: they are engine-written only — populated by the orchestrator's own mechanical defect
detection — never subagent-written, and they render unconditionally on every invocation rather
than being filtered, grouped, and gated behind a per-channel approval. A gated, evidence-cited
proposal mechanism and an unconditional, ungated detection table answer different questions and
must stay visibly distinct to a future reader; see
`context/standards/postflight-tool-restrictions.md`'s Move 4 section for where that table's own
contract lives. `commands/orchestrate.md`'s `## Output` section states this sibling relationship
explicitly, so a future reader does not attempt to merge them.

## The Filter Predicate

An `issues.jsonl` entry enters classification only when its `resolution` field is `open` or
`worked_around`. An entry with `resolution: "fixed_inline"` is already closed and generates no
channel item — nothing remains to propose. A null or omitted `resolution` is read identically to
`open`: `issue-record.sh` never requires the flag, so an entry written without it must still be
reachable here rather than silently dropped. Four field states are therefore possible —`open`,
`worked_around`, `fixed_inline`, and null/omitted — and the predicate above accounts for all
four, not three.

`kind: "win"` entries are an exception to the resolution filter in the opposite direction: they
are **summarised, never actioned**, regardless of `resolution`. A win is positive signal — what
the issue-log convention bought. It remains in `--aggregate`'s own output and in the source
`issues.jsonl` logs, and it feeds
`context/patterns/orchestrate-batch-results-template.md`'s leading why-account paragraph as a
deduplicating secondary source — which is where a win now surfaces to the operator, rather than
as its own rendered line in this stage's on-screen report — but it never becomes a fix, a task,
or a change request.

## The Exactly-One-Channel Rule

Every classified entry (every `open`/`worked_around`, non-win entry) lands in **exactly one** of
the three channels — (a) fix-now, (b) agent-system change, (c) follow-up task. An entry may not
appear in two channels. If an entry's nature seems to straddle two channels, the orchestrator
resolves it to the one channel where the proposed action actually executes, and may note the
secondary angle in that proposal's own text — but it is still cited from one channel only.

## The Hint-Versus-Decision Rule

An entry's own `suggested_channel` field (`fix_now` | `follow_up_task` | `agent_system`) is a
**hint**, written by whichever dispatch recorded the entry. The **orchestrator's judgment is the
decision**. When the orchestrator's classification disagrees with the hint, the override is
stated **visibly** in the proposal text — naming both the hint that was given and the channel
actually chosen, and why. A hint that is silently overridden defeats the purpose of recording it
at all.

A null or omitted `suggested_channel` is acceptable by design and is not a defect in the entry —
`issue-record.sh` never requires the flag. An entry written without one contributes nothing to
its proposal's `suggested_channel_hints` list, and a proposal whose hint list is empty carries no
override obligation: there is no hint to agree or disagree with, so the orchestrator states its
chosen channel plainly rather than framing it as an override. This is deliberately not the
posture the Filter Predicate takes toward a null `resolution` above, which is read as a positive
value (`open`) because dropping the entry would hide it — a missing hint hides nothing, and is
absorbed rather than defaulted.

## The Cross-Task Grouping Rule

When the same `class` of issue recurs across two or more tasks touched by this invocation, it
becomes **one proposal**, citing every contributing entry — never one proposal per task. This is
the central reason the derivation step is worth doing at all: a recurring class is invisible from
any single task's own issue log, and only becomes visible once the logs are aggregated across the
whole batch. `scripts/orchestrate-conclusion-aggregate.sh --aggregate` performs this grouping
mechanically, grouping by `class` across every touched task's log before the orchestrator applies
channel judgment on top of the grouped result.

## The Citation Requirement

Every proposal — in every channel — cites the issue-log entries it is built from, as a list of
`{task number, entry_id}` pairs. **A proposal with no citation is not presentable.** This lets the
user audit a proposal against its evidence before approving the channel that would act on it. A
proposal spanning three tasks' recurring class carries three citations, one per contributing
entry (or more, if a task logged the class more than once).

## The Unknown-Class Tally

`issue-record.sh`'s `class` field is deliberately open, not a closed enum (see
`context/formats/issue-log.md`'s "Extensibility Rule"). This stage is the consumer that discharges
the obligation that document already records: it tallies, across every touched task, every entry
whose `class` falls outside the 18-class seed enum in `context/formats/issue-log.md`, and carries
the tally (class name and per-class count) in `--aggregate`'s own JSON output, alongside the
three channels' own data, where it stays readable for a future reviewer to spot a promotion
candidate. The on-screen conclusion report keeps only R1's three elements and does not render
this tally. A class that recurs often enough across invocations is a
candidate for promotion into that document's seed list in a future revision — that promotion is
a documentation change there, never an enforcement change in the writer, and never a decision
this stage makes unilaterally.

## The Implicit-Open Tally

`--aggregate`'s output also carries `implicit_open_count`: the count of non-win candidates that
reached classification because their `resolution` was null or omitted, rather than an explicit
`"open"`. This is informational only — it preserves the provenance signal the null-to-`open`
coalescing in "The Filter Predicate" above would otherwise discard, so a reviewer reading
`--aggregate`'s own output directly can see how many of a batch's proposals rest on an author's
omission rather than an explicit mark. It is likewise computed and carried only; the on-screen
conclusion report does not render it. Like the unknown-class tally above, it is never a
decision this stage makes unilaterally — it carries no channel, gates nothing, and does not
change which channel a proposal lands in.

## Review Happens Only At This Stage

This is the explicit complement of `context/formats/issue-log.md`'s CAPTURE ONLY boundary: nothing
in `issues.jsonl` is surfaced, summarised, or acted on mid-run, by any dispatch, at any phase.
Review — reading the aggregated logs, classifying entries into channels, and presenting the three
gated proposals — happens exclusively here, once per invocation, after Move 4. If a mid-run
surface is ever judged necessary, it is added **by amending this contract**, never improvised
ad hoc inside `issue-record.sh`, a phase-closure dispatch, or any other writer. The two documents
(the capture-only boundary and this review-only boundary) must not drift apart.

## The Coexistence Boundary With the Skeleton-Plan Follow-Up Mechanism

This stage coexists with, and does not overturn, the existing skeleton-plan strategic-sorry
follow-up mechanism. That mechanism is narrowly scoped: it fires inside
`scripts/orchestrate-cycle-postflight.sh`'s `implemented)` case, triggers only when the final
implement handoff carries `skeleton: true` together with a non-empty `sorry_inventory[]`, and its
"the human files any follow-up with `/task`" clause is documented in
`context/standards/status-markers.md`'s `[COMPLETED]` section ("Skeleton-plan terminus"
subsection). Its payload — one entry per strategic sorry — is surfaced in the cycle's stderr
report and recorded append-only on the task's `skeleton_follow_ups` state.json array; it is never
auto-filed as a task.

This stage is a different mechanism on every one of those axes: it is task-type-agnostic (not
scoped to a skeleton Lean plan), it fires once per `/orchestrate` invocation rather than at one
task's own postflight, it derives its proposals from the aggregated `issues.jsonl` logs rather
than from a single handoff's `sorry_inventory[]`, and it gates creation behind an explicit
per-channel `AskUserQuestion` approval rather than leaving all filing to the human outside the
tool entirely.

**The two mechanisms are disjoint, not contradictory, and both stay exactly as written.** Nothing
in the skeleton-plan terminus paragraph is edited by this stage, and nothing in this stage reaches
into `orchestrate-cycle-postflight.sh`'s `implemented)` case. The alternative that was considered
and rejected — narrowly overturning the skeleton-plan mechanism's "the human files any follow-up"
clause so that channel (c) above absorbs it too — was rejected because: (1) the two mechanisms
already produce the same operational outcome by different, non-conflicting routes, so no user-
visible gap is closed by merging them; and (2) merging them would require rewriting an already-
implemented, already-documented, narrowly-scoped ruling for no behavioral gain, trading a settled
boundary for a speculative simplification. The cost this leaves standing — two adjacent mechanisms
producing follow-ups by two different routes — is accepted rather than paid for by a rewrite; a
future task may reconsider that trade once more operational experience with both exists, but this
stage does not pre-empt that reconsideration.

## Roadmap Generator Caller Status

The roadmap generator's caller split — including this stage as a `--regenerate` caller, and the
ruling on whether `/todo`/`/review` wire the generator's other modes — is documented in full in
`context/patterns/roadmap-update.md`. This stage's own roadmap-update step (see "## The
Executable Stage Body") is that contract's documented conclusion-stage caller.

## Relationship to the Approval Ledger

The per-channel approval gate described above is backed by a ledger, written and read by
`scripts/orchestrate-conclusion-aggregate.sh`'s `--record-approval` / `--check-approval` pair: one
record per channel per invocation, under `specs/.orchestration/`. That path is itself under
`specs/`, so the ledger carries the same two-class durability split as the evidence store above:
git-history-backed under the default tracked posture, local-disk-only under the whole-tree
`specs/` gitignore opt-in. Either way, within this working copy, `--check-approval` is the one
deliberate fail-closed guard in this codebase's otherwise fail-open posture — an absent record, a
`no`, or a malformed ledger all read as **not approved**, never as approved by default. See that
script's own header comment for the full CLI contract; this section exists only to state that the
ledger, not prose convention alone, is what makes "no channel fires on another's approval"
mechanically true rather than merely asserted.

Deriving a proposal from this evidence base is never, by itself, approval to fire it. The
per-channel explicit-approval contract stated in the Overview above is unconditional and is not
loosened by anything in this derivation half.

## The Executable Stage Body

Executed verbatim by the orchestrate lead, once per invocation, immediately after Move 4's full
finalization sequence (the STAGED consolidated output, residue check, session-registry release,
`.dispatch/` removal, and the multi-task `.return-meta.json` write) has completed — never
interleaved with it, never run for a per-task Move 3. This section follows the same
single-executable-block pattern as `context/patterns/lit-stage4a-flow.md`: every instruction
below is direct and executable, not commented-out pseudocode. Tool and commit surfaces are
governed by `context/standards/postflight-tool-restrictions.md`'s "Conclusion Stage (Move 5) Tool
Restrictions" section; nothing below expands that surface.

**Two rulings govern this stage's relationship to Move 4's finalize sequence.** (a) The
consolidated output is rendered and staged by Move 4 but its *emission* is deferred to this
body's own Step 6, so the user sees one combined report rather than two partial ones. (b) A
`Stop`-hook backstop (`hooks/orchestrate-conclusion-backstop.sh`) blocks a session's turn from
ending while this body has not yet run, mechanizing (a) as defense-in-depth rather than relying
on it alone — a session that somehow reaches a stop before Step 6 has deleted its own pending
marker (Step 5 below writes it; Step 6 deletes it) is blocked from ending there. Both were
adopted together, not as alternatives: see Step 5's own pointer immediately below for why the
regenerate itself already runs earlier, from Move 4, not from this body.

### Step 1 — Aggregate

Invoke the aggregator with this invocation's session id and the full list of tasks the
invocation touched this run:

```bash
aggregate_json=$(bash .claude/scripts/orchestrate-conclusion-aggregate.sh --aggregate \
  --session "$session_id" --tasks "${touched_tasks[*]}")
```

Parse `$aggregate_json` for `proposals[]` (each carrying `class`, `citations[] = [{task,
entry_id}]`, `citations_remainder` (an integer, `0` when nothing was withheld), `severity_max`,
`suggested_channel_hints[]`), `wins[]`, `unknown_classes[]`, `implicit_open_count`, and
`no_contribution_tasks[]`.

**Citation render cap**: `citations[]` renders at most the first 10 entries of a class's full
candidate set; `citations_remainder` names the exact count withheld (never a silent truncation —
when 10 or fewer candidates exist, `citations_remainder` is `0` and every one is rendered). This
is the read-side half of the general occurrence-collapse rule (`context/formats/issue-log.md`'s
"Occurrence Collapse" subsection is the write-side half): a long outage emitting scores of
same-class rows, or a single dispatch emitting dozens of same-path rows, produces a readable
proposal rather than an unbounded list. The full candidate set is never discarded — it remains
intact in the per-task `issues.jsonl` logs the aggregator itself read from; the cap narrows only
what this one render shows. A rendered proposal citing a capped class MUST surface the withheld
count (e.g. "...and 5 more") rather than silently rendering only the first 10.

### Step 2 — Classify (judgment, the lead's own)

For each entry in `proposals[]`, assign it to exactly one of the three channels — (a) fix-now,
(b) agent-system change, (c) follow-up task — per `context/contracts/conclusion-stage.md`'s own
exactly-one-channel rule above. When the chosen channel differs from the proposal's
`suggested_channel_hints`, state the override visibly: name both the hint and the chosen channel
in that proposal's rendered text. Compose each channel's proposal text with its citations
(`task` + `entry_id` pairs, never omitted), and when `citations_remainder` is nonzero, append
the exact withheld count to that proposal's own text (e.g. "...and 5 more") — never a silent
truncation. Carry `wins[]` forward in this stage's own data (never actioned, and never rendered
as its own report line — it feeds the leading why-account paragraph as a deduplicating
secondary source at Step 6). Carry `unknown_classes[]`, `implicit_open_count`, and
`no_contribution_tasks[]` forward in this stage's own data as well: computed and available in
`--aggregate`'s output, not rendered on screen at Step 6.

### Step 3 — Channel (a)'s gate

Only channel (a) executes a consequence, so only channel (a) is gated by an `AskUserQuestion`.
When channel (a) ended up with at least one classified proposal, ask one `AskUserQuestion`
presenting its proposals and their citations only, and record the answer:

```bash
bash .claude/scripts/orchestrate-conclusion-aggregate.sh --record-approval \
  --session "$session_id" --channel a --answer yes   # or "no", per the answer given
```

Channel (a) with zero classified proposals is never asked about and is skipped entirely (no
ledger record, no Step 4a execution). **No channel may fire on another channel's approval, and
channel (a) may not fire without its own recorded "yes"** — this is enforced mechanically by
Step 4a's own `--check-approval` gate, not only by this prose. Channels (b) and (c) record their
proposals as evidence (Steps 4b/4c below) regardless of any approval state — recording has no
consequence to gate.

### Step 4a — Channel (a) execution: direct fixes

Gate:

```bash
if bash .claude/scripts/orchestrate-conclusion-aggregate.sh --check-approval \
     --session "$session_id" --channel a; then
  # proceed with channel (a) below
  :
fi
```

Only when that gate passes: dispatch an implementation agent (`general-implementation-agent`,
per this task's D6 — no new agent type) with a purpose-built body naming the approved fix list
verbatim, its citations (`task` + `entry_id` per fix), and an explicit restatement of the
`source-store-deploy-boundary` requirement (fixes land in the source store, never hand-authored
under `.claude/**`). After the dispatch returns, commit via:

```bash
bash .claude/scripts/git-commit-scoped.sh --session "$session_id" \
  --message "orchestrate conclusion: channel (a) direct fixes" \
  -- "${channel_a_fix_paths[@]}"
```

where `channel_a_fix_paths` is exactly the set of paths the dispatched agent actually touched for
the approved fix list — never a wider pathspec.

### Step 4b — Channel (b) recording: agent-system change evidence

No gate: recording has no consequence to approve. When channel (b) ended up with at least one
classified proposal, append one `events-append.sh` line per proposal to the durable evidence
store, then commit that file alone:

```bash
bash .claude/scripts/events-append.sh \
  --event-type conclusion_proposal_recorded --category milestone --session "$session_id" \
  --message "conclusion channel (b) proposal: $class" \
  --detail-json "$(jq -c -n \
    --arg channel b --arg class "$class" --argjson citations "$citations_json" \
    --argjson citations_remainder "$citations_remainder" --arg severity_max "$severity_max" \
    --argjson suggested_channel_hints "$suggested_channel_hints_json" \
    --arg orchestrator_channel b --arg override_rationale "$override_rationale_or_null" \
    '{channel: $channel, class: $class, citations: $citations,
      citations_remainder: $citations_remainder, severity_max: $severity_max,
      suggested_channel_hints: $suggested_channel_hints, orchestrator_channel: $orchestrator_channel,
      override_rationale: ($override_rationale | if . == "" then null else . end)}')"

bash .claude/scripts/git-commit-scoped.sh --session "$session_id" \
  --message "orchestrate conclusion: channel (b) proposals recorded" -- specs/events.jsonl
```

A channel (b) with zero classified proposals is skipped entirely — no event line, no commit.
`override_rationale` is non-null only when the orchestrator's channel judgment visibly overrode
a proposal's `suggested_channel_hints` (the Hint-Versus-Decision Rule above). This evidence is
consumed later, deliberately and in batches, by `/telemetry --meta` — never dispatched or acted on
by this stage itself.

**What the `git-commit-scoped.sh` call above actually guarantees.** In a repository that keeps
`specs/` tracked (the default posture), that call lands a real commit and the evidence is
git-history-backed from that point on. In a repository that applies the whole-tree `specs/`
gitignore opt-in, the call above reliably exits 8 or 9 — every positive pathspec under `specs/`
is gitignored, so there is nothing to stage — and reports a correctly-classified no-op rather
than landing a commit. This is expected and benign, a direct consequence of that repository's
own posture choice, never a defect in this step. In that posture, the persistence this step
actually provides is the immediately-preceding, unconditional `events-append.sh` disk write:
the line is on disk and discoverable by `/telemetry --meta` from this same working copy, but it
is not preserved by git and does not survive the loss of this working copy. See
`context/standards/orchestrator-runtime-files.md`'s "Durability of an ignored `specs/` tree"
section for the full posture/durability account this paragraph summarizes.

### Step 4c — Channel (c) recording: follow-up-task evidence

No gate: recording has no consequence to approve. When channel (c) ended up with at least one
classified proposal, append one `events-append.sh` line per proposal, in the same shape as Step
4b but with `channel: "c"` (no `--channel` flag — the aggregator's ledger channel letter is
unrelated to this recording call), then commit that file alone:

```bash
bash .claude/scripts/events-append.sh \
  --event-type conclusion_proposal_recorded --category milestone --session "$session_id" \
  --message "conclusion channel (c) proposal: $class" \
  --detail-json "$(jq -c -n \
    --arg channel c --arg class "$class" --argjson citations "$citations_json" \
    --argjson citations_remainder "$citations_remainder" --arg severity_max "$severity_max" \
    --argjson suggested_channel_hints "$suggested_channel_hints_json" \
    --arg orchestrator_channel c --arg override_rationale "$override_rationale_or_null" \
    '{channel: $channel, class: $class, citations: $citations,
      citations_remainder: $citations_remainder, severity_max: $severity_max,
      suggested_channel_hints: $suggested_channel_hints, orchestrator_channel: $orchestrator_channel,
      override_rationale: ($override_rationale | if . == "" then null else . end)}')"

bash .claude/scripts/git-commit-scoped.sh --session "$session_id" \
  --message "orchestrate conclusion: channel (c) proposals recorded" -- specs/events.jsonl
```

A channel (c) with zero classified proposals is skipped entirely — no event line, no commit. No
task is created, no task directory is populated, and `specs/state.json` is not written. This
evidence is consumed later, deliberately and in batches, by `/telemetry --meta` — never created as
a child task by this stage itself.

**What the `git-commit-scoped.sh` call above actually guarantees.** In a repository that keeps
`specs/` tracked (the default posture), that call lands a real commit and the evidence is
git-history-backed from that point on. In a repository that applies the whole-tree `specs/`
gitignore opt-in, the call above reliably exits 8 or 9 — every positive pathspec under `specs/`
is gitignored, so there is nothing to stage — and reports a correctly-classified no-op rather
than landing a commit. This is expected and benign, a direct consequence of that repository's
own posture choice, never a defect in this step. In that posture, the persistence this step
actually provides is the immediately-preceding, unconditional `events-append.sh` disk write:
the line is on disk and discoverable by `/telemetry --meta` from this same working copy, but it
is not preserved by git and does not survive the loss of this working copy. See
`context/standards/orchestrator-runtime-files.md`'s "Durability of an ignored `specs/` tree"
section for the full posture/durability account this paragraph summarizes.

### Step 5 — Roadmap update

**Already run by the time this body begins.** The sole executor is
`scripts/orchestrate-conclusion-roadmap.sh`, invoked unconditionally from Move 4's finalize
sequence (`skills/skill-orchestrate/SKILL.md`'s Move 4, immediately after the Batch Gate Stage)
— never from this body, and never a second time. This is the ONE executable copy of the step;
this section states only what it does, as the authoritative description the script implements
against.

**Previous-work record, before the classify and before the verdict branch entirely**: the
script composes and lands the single displaced `roadmap_previous_batch` state.json record -- the
last DISPATCHING invocation's batch, each dispatched task's write-time title snapshot and
per-invocation outcome -- via `state-write.sh`, gated solely on a non-empty `.dispatch_start_ts`
in this invocation's own `--state-file` (the definition of "dispatching"). This runs on EVERY
verdict alike, independently of the classify below: an invocation that dispatched nothing leaves
any prior record untouched, and the write is skipped entirely under `--dry-run`. The write is a
plain REPLACE, never an append, so exactly one batch is kept at any time. It lands via its own
second, separate scoped commit of `specs/state.json` alone -- never widening the
roadmap-regenerate commit below -- immediately after `state-write.sh`.

**Preflight classify, before `--regenerate` is ever called**: this stage has no interactive
surface (it runs autonomously, with no confirmation gate between phases), so it cannot obtain
the approval that migrating a hand-authored roadmap needs. The script resolves the output path
(`roadmap_context.output_path` in `specs/state.json`, else `specs/ROADMAP.md`) and classifies it
via `lib/roadmap-preflight-lib.sh classify`.

- **`generated`** (the file's first line is the generated sentinel):
  `roadmap-integration.sh --regenerate`, then a scoped commit of the resolved output path alone
  via `git-commit-scoped.sh`. `--prune` is never called: it is a deprecated alias for
  `--regenerate`, since a file rendered from live state holds no terminal entry to remove.
- **`absent`/`classic`/`stage`/`unknown`**: `--regenerate` and its commit are skipped entirely
  and the path is left untouched. This call site NEVER scaffolds, migrates or auto-writes — it
  has no approver. The script degrades loudly instead of silently skipping, at three surfaces: a
  named structured warning in its own surfaced output (naming the verdict, the path and the
  remedy — for `absent`, that the next interactive `/roadmap` run creates the file; for a
  hand-authored file, `migrate-roadmap-to-milestones.sh`, which `/roadmap` offers behind one
  question); a durable `roadmap_regenerate_blocked` event recorded via `events-append.sh` FIRST,
  plus its own scoped commit of `specs/events.jsonl`; and a best-effort loop over
  `issue-record.sh`, once per task directory in this invocation's own already-resolved task
  list — additive, never a substitute for the events write, so an empty or unresolved task list
  degrades the evidence rather than losing it.

**Advisory lint, on both arms**: after the arm above, the script runs
`lint/lint-roadmap-batch-proposals.sh`. The lint reads the authored batch entries in
`specs/state.json` (`roadmap_milestones[].batches[]`), not the rendered file, so it runs on every
verdict. Its output is ADVISORY: the exit code is never acted on, and its findings are surfaced
verbatim with Step 5's own output. This is explicitly NOT a fourth channel — it carries no
`AskUserQuestion` gate, and the Exactly-One-Channel and Hint-Versus-Decision rules above do not
apply to it, the same posture Step 7's suggester carries. Findings (a) (territory
under-inclusion), (c) (`MAX_TASKS` overflow) and (f) (an unresolvable cited path) are
pre-existing; the authored-batch width work added three more, built on the same shared
readiness predicate the suggester uses (never a second copy): (g) zero-ready-member batch, (h)
non-dependency-closed batch (an out-of-batch, non-terminal predecessor — narrower than the
REJECTED-BY-DESIGN intra-batch-edge case the lint's own header still never flags), and (i) a
milestone ordered before a transitive-predecessor milestone. All six stay classify-only, never
scaffold, never propose a replacement batch or reordering — this posture is unchanged.

**Milestone push/review handoff, non-fatal, `generated`-verdict only**: immediately after a
successful regenerate (never on the degrade arm, never under `--dry-run`), the script invokes
`scripts/milestone-review-handoff.sh --session SID` and folds its output into Step 5's own
surfaced output, swallowing any failure (`|| true`) — a handoff failure must never fail this
step, since the regenerate it follows has already succeeded. The handoff script itself only
PREPARES: for each milestone whose derived batch-done count reaches its batch count on the
`none -> prepared` `review.state` transition, it resolves the integration branch (from the
newest batch record listing one of the milestone's tasks, else the declared `integration_branch`,
else the branch `HEAD` names), lists each done task by its own landing proof's attributed commit
count and end commit — see `../patterns/ref-plumbing-landing.md`'s "The Landing Mechanism"
section for how that proof is built and verified — drafts
`specs/milestones/<id>-review-handoff.md`, records `review.state: "prepared"` via
`state-write.sh`, and prints one line, `/slice`, for the user to run themselves. It never
pushes, never opens a PR/MR, and never mints a push grant — see
`specs/decisions/branch-topology-and-landing-strategy.md`, ruling R8, for the full ruling this
honors.

The script's own stdout outcome block (the verdict, the `OUTCOME:` line verbatim when the
regenerate branch ran, the commit sha or `none`, the advisory lint's findings, and the
milestone handoff's own output when it fired) folds into Step 6's combined report below. As its own last action (outside `--dry-run`), the script writes
this invocation's conclusion-stage pending marker
(`specs/.orchestration/.conclusion-pending-<session_id>.json`, carrying `session_id`,
`cc_session_id`, `continuation_count: 0`, and `created_ts`) — read by
`hooks/orchestrate-conclusion-backstop.sh` and deleted by Step 6 below as that step's own final
action.

### Step 7 — Suggest next batch, and gate the edge write

(Numbered 7, positioned here between Step 5 and Step 6 rather than after Step 6, because its
output must exist before Step 6's report renders it — the number is this step's stable
identity across this contract and its callers, not a claim about textual ordering.)

Invoke the next-batch suggester (Mode A) in its default, non-`--write-edges` form. This step
is itself still INFORMATIONAL: it derives from `specs/state.json`, never `issues.jsonl`, and is
therefore NOT a fourth channel — the Exactly-One-Channel and Hint-Versus-Decision rules above
do not apply to it. The `edges` approval key introduced below is likewise NOT a fourth channel:
it is an independent, non-channel approval key, gated and read through the exact same
fail-closed `orchestrate-conclusion-aggregate.sh --record-approval`/`--check-approval`
mechanism as a channel, under its own `edges` key — so no channel's approval ever satisfies
`edges`, and an `edges` approval never satisfies any channel's gate.

**The authored-roadmap-batch short-circuit is CONDITIONAL on the width floor** (authored-batch
width work, Decision 1): the suggester's Mode A walks the authored `roadmap_milestones[].
batches[]` before trying the mechanical selection-doctrine criteria, and stops on that batch
alone only when the width-floor check below is satisfied — not on any success alone. A rendered
authored batch
that reaches its own size-adjusted target width (or whose admissible pool was itself smaller
than the target floor — a justified narrow render) still exits with only that batch shown. A
rendered authored batch narrower than its own target, with a ready pool that is NOT itself that
narrow, is now followed by the labelled mechanical options in the SAME invocation, preceded by
one line stating why both are shown. See
`context/patterns/batch-orchestration-guardrails.md`'s "Batch-size floor (target width)"
subsection for the band itself. Every PRESERVE item below this paragraph is untouched by this
change: the `edges` gate, its fail-closed posture, the zero-proposed-edge skip, and the
declined-approval byte-identity invariant.

```bash
suggest_output=$(bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$session_id")
```

Its rendered output folds into Step 6's report below (the `**Suggested next batch**:` line in
the `### Next Batch` block) rather than forming a separate report section — see
`context/patterns/orchestrate-batch-results-template.md`'s Next Batch block for the exact
render shape, including the no-suggestible-batch, colliding-pair-sequence, multi-option, and
cap-reached cases.

**Edge-write gate.** When `$suggest_output` contains at least one line matching `proposed edge:`
(i.e. at least one colliding pair was found and an edge was proposed — see
`orchestrate-suggest-next-batch.sh`'s own `propose_edge_for_pair()`), gate the write behind one
explicit approval:

1. Ask one `AskUserQuestion` presenting the proposed edge(s) and their ordered-sequence line(s)
   only (never the joint-batch option lines, which carry no edge to approve), and record the
   answer under the dedicated `edges` key:

   ```bash
   bash .claude/scripts/orchestrate-conclusion-aggregate.sh --record-approval \
     --session "$session_id" --channel edges --answer yes   # or "no", per the answer given
   ```

2. Gate on that same key:

   ```bash
   if bash .claude/scripts/orchestrate-conclusion-aggregate.sh --check-approval \
        --session "$session_id" --channel edges; then
     # proceed with the write below
     :
   fi
   ```

3. Only when that gate passes, re-invoke the suggester with `--write-edges`, which performs the
   write and then RE-PROBES the same candidate set through the real admission check, showing
   both members flip to `admit`:

   ```bash
   bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$session_id" --write-edges
   ```

   Fold that re-probe evidence into Step 6's report alongside the original suggestion, so the
   report shows both the proposed edge and its confirmed post-write admission.

A run with ZERO proposed edges is never asked about and skips this gate entirely — no
`AskUserQuestion`, no ledger record for `edges`, no second invocation — mirroring channel (a)'s
own zero-proposal posture in Step 3 above. A DECLINED approval leaves `specs/state.json`
byte-identical: the default (non-`--write-edges`) invocation above never mutates state, and the
write exists only inside the gated, `--write-edges` second invocation that a declined approval
never reaches.

### Step 6 — Report

Emit the conclusion report, per `context/patterns/orchestrate-batch-results-template.md`: R1's
three elements and nothing else by default.

(i) The template's own leading `**Verdict**:` line, task-number lists, and why-account
paragraph were already composed and staged by Move 4 from `mt_state_file`
(`completed_tasks`/`failed_tasks`/`current_statuses`/`task_summaries`); this step emits that
block exactly as staged, the same relationship this step already holds to every other section
of the template — never re-derived here.

(ii) `### Needs Attention` gathers everything that failed or needs the operator: failed and
skipped tasks, still-deferred self-modifying tasks, redeploy-checkpoint deferrals, pre-existing
deploy-verify failures, System Defects Detected rows, Open offload runs rows, a degraded roadmap
verdict, and D6's two channel-failure carve-outs — a channel (a) fix that was approved but
failed to apply, and a failed channel (b)/(c) `specs/events.jsonl` write. It is omitted entirely
when none of those has content.

(iii) `### Next Batch` carries Step 7's suggester output (the `**Suggested next batch**:` and
`**Proposed edges and the edge-write approval outcome**:` lines) — always rendered, since Step 7
always runs.

Step 5's advisory batch-proposal-lint findings (if any) appear with Step 5's own output above,
not as a separate section of this report. Everything channels (b) and (c) classified is still
appended to `specs/events.jsonl` unconditionally at Steps 4b/4c above, for `/telemetry --meta`'s
later batched consumption, regardless of whether either channel needed an (ii) carve-out on
screen this run. The recap written below (`orchestrate-recap.sh --write`) is written on every
invocation that reaches this point; it is played only when the user separately runs `/recap`,
never surfaced on screen by this report.

**Standing disposition: the plan's `## Decisions` section is not a why-account source.** A
`plans/*.md` read was considered for the why-account paragraph above (a completed task's plan
often states the design reasoning a reader would want) and deliberately dropped, for three
reasons recorded here so a future change does not reintroduce it believing the omission was an
oversight: (a) `mt_state_file` is per-invocation, so a plan phase dispatched in an earlier
`/orchestrate` invocation leaves nothing in *this* invocation's file for a plan-time extractor to
have written — covering that case would need a new durable field on `specs/state.json`, a new
writer at the plan→planned transition, and a new truncation policy, none of which exist; (b) when
plan and implement run in one invocation, the implement dispatch's own handoff `summary` already
recaps the decision that mattered; (c) the handoff `summary` is itself where this kind of material
already lives — a plan's Decisions section is not needed as a second route to the same content.
Adding a `plans/*.md` (or `reports/*.md`/`summaries/*.md`/`handoffs/*.md`) read at this step, or
anywhere else in the loop, violates the Context Flatness Constraint
(`skills/skill-orchestrate/SKILL.md`'s `## MUST NOT (Context Flatness Constraint)` section) —
the per-task "why" material belongs on `mt_state_file.task_summaries`, written write-side at
`orchestrate-cycle-postflight.sh`'s existing handoff-summary read site, never re-derived from an
artifact read here.

**Standing disposition (D2): no second why-account prose field.** The preserved why-account
paragraph is the complete and only composition of R1(i); this contract does not add a second
prose field alongside it. It already composes per-task "why" clauses from
`mt_state_file.task_summaries`, which already serves the intuitive, single-glance interpretation
of the work accomplished that the on-screen report needs — a second composition would require a
second source this system does not have.

**Standing disposition (D3): the why-account's one-or-two-sentence bound is
prose-instruction-enforced, not mechanically checked.** The only mechanical prose-length
precedent in this system — the roadmap `description` field's <= 100-character bound — is
checkable because that string is persisted to `specs/state.json`, where `validate-state.sh` can
read it back. The why-account paragraph is composed fresh at Move 4 and never persisted
anywhere; checking it would need a new durable field, a new writer, and a render-time read-back
that the Context Flatness Constraint forbids. This is a deliberate choice, not an oversight: a
future change should not reintroduce a mechanical check without first solving that persistence
problem.

**D3 addendum (additive, not a reversal): the Step 6 spoken recap text IS mechanically bound.**
D3 above refused a mechanical check specifically because the why-account paragraph is composed
fresh at Move 4 and never persisted. The recap text Step 6 composes below is different: it IS
durably persisted, as the `text` field of `specs/.orchestration/.recap-*.json`, and it passes
through exactly one chokepoint — `orchestrate-recap.sh --write`, on stdin — which is what makes
checking it mechanically (decisions D-A/D-B below) feasible where D3's check was not. This
addendum is recorded here, next to D3 itself, so a future reader meets this distinction
alongside D3 rather than reading D3 as forbidding the Step 6 bound check.

**Standing disposition (D4): the existing >5-task clause cap is reused, retargeted and
resentenced, not re-solved.** The why-account already rendered at most 5 per-task clauses and
degraded beyond 5 to one aggregate line; that cap is unchanged. Two adjustments: the
<=5-clause render is at most two sentences of plain prose (the operator's own stated tolerance —
"a single sentence or maybe two if it's a lot of work"), and the >5 degrade line points at the
`**Verdict**:` line's own capped task-number list rather than the deleted `### Succeeded` table.

**Standing disposition (D5): `### Next Steps` is deleted, not conditionally gated.** It bundled
three things, none of which survives as a separate block: the failed-task re-run command now
lives inline on each failed task's own `### Needs Attention` bullet; the ZERO DISPATCH exception
line already lives inside the `### ZERO DISPATCH` section itself; and the unconditional `/recap`
reminder was narration under R1's test. The recap mechanism itself is untouched —
`orchestrate-recap.sh --write` still runs at Step 6 on every invocation, and `/recap` still plays
it; only the on-screen reminder line is gone.

After rendering the report above, and before the marker deletion below, compose a short
speech-shaped prose recap of this run and persist it:

```bash
orchestrate-recap.sh --write --session "$session_id" <<'RECAP_TEXT'
{the composed recap text}
RECAP_TEXT
```

The recap text is composed by the lead itself, from the wins/channel-outcome/next-batch data
already in hand at this point — the script only stores and plays, it never synthesizes prose.
Compose it as a distillation contract of exactly three elements, wasting no words: what was
accomplished, why it mattered, and the single most useful next action. The "why" element is
composed from `mt_state_file.task_summaries` — the same source R1(i)'s why-account paragraph
above already reads, read a second way: not a new persisted field (disposition D2 holds) and
not a new artifact read (the Context Flatness Constraint holds) (decision D-C). The whole text
is bounded at 60 words — the `RECAP_WORD_BOUND` that `orchestrate-recap.sh --write` enforces
mechanically, per the D3 addendum above (decision D-A) — and forbids filler, hedging, narration,
verbatim status restatement, and negating an empty element ("with no failures", "nothing
failed"): an element with nothing to report is omitted, never negated. No tables, no path
strings, no session ids, no command-line flags — all of that belongs in the written report
above, not the spoken text.

`--write` refuses (exit 3, nothing stored) when the composed text exceeds the bound (decision
D-B: warn-and-refuse-to-store). This call remains non-fatal from the conclusion stage's own
perspective, exactly as before: a refusal, like any other non-zero exit here, warns on stderr
and the step proceeds to the marker deletion below unchanged — a refusal leaves `/recap` on the
distilled mechanical fallback for that session rather than on the lead's own composed text.

Nothing in this step, or anywhere else on the orchestration path, ever speaks this text out loud
— that only happens when the user separately runs `/recap`. When `/recap` instead falls through
to the mechanically recomposed fallback (no recap file found, or this run's `--write` refused),
that fallback carries no "why" clause by construction: its only input,
`.return-meta-multi-*.json`, has no `task_summaries` key, so the fallback is
accomplished-and-next only — a structural limit of that path, not an oversight (decision D-D;
see `orchestrate-recap.sh`'s `recap_text_from_multi_meta()`).

After rendering the report above, delete this invocation's own conclusion-stage pending marker
(written by `orchestrate-conclusion-roadmap.sh` at Move 4; see Step 5 above and
`hooks/orchestrate-conclusion-backstop.sh`) as this step's own final action — the backstop hook
treats a live marker as proof Move 5 has not finished, so deleting it here is what releases that
hook's own `Stop`-event block for this session:

```bash
source .claude/scripts/lib/runtime-file-patterns.sh
rm -f "$(runtime_conclusion_pending_marker_path specs "$session_id")"
```
