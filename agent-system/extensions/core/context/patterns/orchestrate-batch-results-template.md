# Orchestrate Batch Results Template

This file holds the `## Batch Orchestrate Results` consolidated-output template.
`skill-orchestrate/SKILL.md` Move 4 renders and stages it after the lifecycle-cycling loop
exits, but Move 5's own Step 6 is the sole site that EMITS it — folded into that step's combined
report alongside the conclusion stage's own channels. It was extracted verbatim from
`commands/orchestrate.md`'s former inline fence, before batch-output ownership moved into the
four-move loop. The template MUST be followed exactly — it renders four `###`-level sections
(`ZERO DISPATCH`, `Needs Attention`, `Batch Gate Stage Result`, `Next Batch`), three of which
self-suppress on a clean run, and every "rendered only when X" / "populated from Y" gating rule
on the leading block and on each of those sections is part of the contract, not commentary. Read
this file at Move 4's render-and-stage step, and again at Move 5 Step 6's emission, before the
consolidated output is ever shown.

```markdown
## Batch Orchestrate Results

**Verdict**: {succeeded_count} succeeded, {failed_count} failed, {skipped_count} skipped
({cycles_used}/{max_cycles} cycles)
Succeeded: {succeeded_task_numbers}
Failed: {failed_task_numbers}
Skipped: {skipped_task_numbers}

{why_account_paragraph}

(The `**Verdict**:` line above, the three task-number lists, and the why-account paragraph are
composed and staged at Move 4 from `mt_state_file` (`completed_tasks`, `failed_tasks`,
`current_statuses`, `task_summaries`) and emitted here, unchanged, at Move 5 Step 6, exactly
like every other section in this template — never re-derived at emission time. This leading
block is ALWAYS rendered, never gated: the only section in this file with no "rendered only
when" condition, and it is placed first, strictly before `Session:`, so the report opens with it
before any table, channel output, ledger, or the `### System Defects Detected` block. It is
deliberately unheaded, not a thirteenth `###`-level section: it carries no `AskUserQuestion`
approval gate and makes no `specs/events.jsonl` write, unlike channel (a)'s approval gate and
channels (b)/(c)'s unconditional `specs/events.jsonl` writes elsewhere in this stage, and it is
unrelated to `### System Defects Detected`, which keeps its own position and its own visible
distinctness from the conclusion channels — this block changes neither. The three task-number
lists cap at 10 entries per bucket with an explicit `...and N more` remainder; the counts on the
`**Verdict**:` line still render in full even when a list below it is capped. The why-account
paragraph renders at most 5 per-task clauses drawn from `task_summaries`, each naming its task
and the one clause of "why" material that task's handoff `summary` carried, as at most two
sentences of plain prose rather than one sentence per clause — the operator's own stated
tolerance, "a single sentence or maybe two if it's a lot of work" (D4); beyond 5 clauses it
degrades to one explicit aggregate sentence pointing at the `**Verdict**:` line's own capped
task-number list above, rather than enumerating every task. This one-or-two-sentence bound is
prose-instruction-enforced, not mechanically checked (D3): the only mechanical prose-length
precedent in this system, the roadmap `description` field's <= 100-character bound, is checkable
because that string is persisted to `specs/state.json`, where `validate-state.sh` can read it
back; this paragraph is composed fresh at Move 4 and never persisted anywhere, so checking it
would need a new durable field, a new writer, and a render-time read-back that the Context
Flatness Constraint forbids. `issues.jsonl`'s `wins[]` folds into this paragraph only as a
deduplicating secondary source, where it would otherwise restate a clause `task_summaries`
already supplied — it never duplicates a clause verbatim. When `task_summaries` holds no entry
for any task this invocation touched, the paragraph renders the explicit sentence "no per-task
summaries captured this run" rather than being silently absent.)

Session: {batch_session_id}

(The `**Verdict**:` line above already carries every count — succeeded/failed/skipped and
cycles used; `Session:` is retained alone because `### Batch Gate Stage Result`'s pending branch
below names log paths keyed by it.)

### ZERO DISPATCH

(Rendered only when `forward_progress_violated` resolved true above. Placed immediately after the
`Session:` line and BEFORE `### Needs Attention` — never omitted, never demoted below the
ordinary report.)

[ZERO DISPATCH - 0 of {validated_count} validated candidates dispatched; forward-progress invariant violated]
<!-- forward-progress violated=true dispatched=0 validated={validated_count} -->

This is not a failure: no task was marked failed or blocked and `specs/state.json` was not
mutated (see `context/patterns/batch-orchestration-guardrails.md`'s
`### The Forward-Progress Invariant` subsection).

| Task | defer_reason | Detail |
|------|--------------|--------|
| #10 | self_modifying | matched critical path .claude/scripts/task-lock.sh (concurrency lock) |
| #11 | file_scope_collision | colliding out-of-batch task #{N} (status: implementing) |

Re-run sequence (dependency order; printed, not executed):
```
/orchestrate 10
/orchestrate 11
```

### Needs Attention

(Rendered only when at least one bullet class below has content; omitted entirely otherwise —
this is R1's `(ii)` half. Order: failed tasks, skipped tasks, still-deferred self-modifying
tasks, redeploy-checkpoint deferrals, pre-existing deploy-verify failures, System Defects
Detected, Open offload runs, Held on a Condition, the roadmap degrade arm, then the two D6
channel-failure carve-outs. A terminal-status
`self_modifying` deferral — one that was deferred at least one cycle but WENT ON TO COMPLETE
before loop exit — and every `file_scope_collision` deferral, whether an admitted idle-overlap
advisory or an "other admission exclusion", are deliberately ABSENT from this section: neither
mechanism can independently force `exit_status = "partial"`, so the omission is a decision, not
a slip.)

- **Failed tasks**: one bullet per entry in `{failed_task_numbers}`, each carrying its own
  re-run remedy inline: `#{N} — {error}. Re-run: /orchestrate {N}`.
- **Skipped tasks**: one bullet per entry in `{skipped_task_numbers}`, each naming why it was not
  dispatched: `#{N} — {reason}` (a failed predecessor, a terminal status such as `[ABANDONED]`,
  etc.).
- **Still-deferred self-modifying tasks**: one bullet per `tasks_deferred_self_modifying_json`
  entry whose final status is still pending at loop exit: `#{N} — deferred by the
  self-modification gate; remains eligible for a future /orchestrate run (solo or batched) or
  --allow-self-modifying`.
- **Redeploy-checkpoint deferrals**: one bullet per `defer_ledger` entry whose `defer_reason` is
  `deploy_checkpoint`: `#{N} — inter-cycle redeploy checkpoint gate failed ({gate}, exit {code};
  {n} new finding(s) vs. pre-redeploy baseline); not dispatched for the remainder of this
  invocation`. Operator remedy (distinct from a self-modifying deferral): resolve the
  deploy/verify failure, redeploy manually, then re-run `/orchestrate` on the remaining task
  numbers. See `context/patterns/batch-orchestration-guardrails.md`'s `### The Inter-Cycle
  Redeploy Checkpoint` subsection for the full contract; not restated here.
- **Pre-existing deploy-verify failures (not deferred)** (rendered only when
  `verify_deploy_baseline_notices` is non-empty): renders on a SUCCEEDED (`"implemented"`) batch
  just as readily as a `"partial"` one — this operator-visible state is never omitted merely
  because the batch otherwise completed cleanly.

  [PRE-EXISTING VERIFY-DEPLOY FAILURE - N finding(s) predate this redeploy, 0 newly introduced;
  batch continuing]
  <!-- verify-deploy-baseline pre={pre_count} post={post_count} new=0 proceeded=true -->

  These findings are REAL problems not introduced by this batch's redeploy — the pre-redeploy
  baseline already contained every one of them. Operator remedy: fix the standing failure at
  your convenience, then re-run `bash .claude/scripts/verify-deploy.sh` manually to confirm.
  Unlike a redeploy-checkpoint deferral above, no task was excluded because of this. One bullet
  per cycle/gate pair: `cycle {cycle}, {gate} — {pre_count} pre-existing, {new_count} new;
  proceeded — pre-existing, batch continuing`. When `post_exit` is `2`, the bullet instead reads
  "verify-deploy could not run, before or after this redeploy — pre-existing condition" (the
  symmetric exit-2 case). See `context/patterns/batch-orchestration-guardrails.md`'s `### The
  Inter-Cycle Redeploy Checkpoint` subsection (Failure contract branch (c), Baseline mechanism,
  and Exit-2 resolution) for the full contract; not restated here.
- **System Defects Detected** (rendered only when `detected_defects` is non-empty): renders on a
  SUCCEEDED (`"implemented"`) batch just as readily as a `"partial"` one — a detection is an
  OBSERVATION about the agent system, never a failure signal about the batch, and is never
  omitted merely because the batch otherwise completed cleanly. One bullet per
  `detected_defects` / `specs/.orchestration/.return-meta-multi-{session_id}.json`'s
  `metadata.detected_defects` entry: `#{N} — {defect_class} at {attributed_source_path}
  (detected by {detecting_site}): {detail}`. These name a defect in the agent system itself, not
  in any task's work. Operator remedy: fix the named source-store path under
  `agent-system/extensions/**`; the durable record of each firing is already in
  `specs/events.jsonl`. **No task was excluded and no task status was mutated because of these
  rows** — unlike a Deferred bullet above, this one costs the batch nothing.
- **Open offload runs** (rendered only when `open_offload_runs` is non-empty): renders on a
  SUCCEEDED (`"implemented"`) batch just as readily as a `"partial"` one — a rented machine
  still billing is an OBSERVATION about the world, never a verdict input, and is never omitted
  merely because the batch otherwise completed cleanly. One bullet per `open_offload_runs` /
  `specs/.orchestration/.return-meta-multi-{session_id}.json`'s `open_offload_runs` entry: `#{task}
  — offload run {run_id} ({provider}/{server_type}) still open at dispatch death ({hourly_usd}/hr
  or "rate unknown" when null). Takeover: {takeover_command}`. Appended by
  `skill_orchestrate_append_open_offload_run` (`scripts/skill-base.sh`) at one of three
  classification sites in `orchestrate-cycle-postflight.sh` — quota-dead, stall-suspected, or
  strand-suspected — via the guarded `lib/offload-run-probe-lib.sh` reader; absent entirely when
  that library never resolved or this session owns no open run. `takeover_command` is computed at
  append time, never a permanent fixture string: today it is always the destructive
  `solver-offload-reap.sh <run_id>` form (with an explicit "destroys whatever has not already
  been retrieved" caveat), since neither `solver-offload-run.sh` nor `solver-offload-reap.sh`
  carries a non-destructive `--attach`/`--fetch` flag yet — once one lands, this bullet
  automatically names that form instead. **No task was excluded and no task status, verdict, or
  `infra_exempt_cycle` was mutated because of these rows.**
- **Held on a condition** (rendered only when `held_on_condition_notices` is non-empty): one
  bullet per entry — `#{task} — paused on a '{kind}' hold_until condition: {note}`. Every entry
  in this array is, by construction, a condition `evaluate_hold_until_conditions()`
  (`scripts/orchestrate-cycle-plan.sh`) could not auto-clear this cycle: either the condition
  kind is `human_only` (`note` carries the condition's own prose), or a `command_exits_zero`
  value failed allowlist validation (`note` names the rejected value and why). This bullet class
  is never populated for a machine-checkable condition that simply has not yet been met
  (`task_status_is`, `path_exists`, `date_after`, or a validated `command_exits_zero` still
  exiting non-zero) — those stay silently held, re-evaluated automatically every cycle, with no
  operator action implied. Operator remedy for a `human_only` entry: make the named decision,
  then lift the hold via `update-task-status.sh preflight <N> unhold <session_id>`. Operator
  remedy for an allowlist-rejected `command_exits_zero` entry: either correct the condition's
  `command` value to a real, allowlisted script name, or lift the hold manually the same way.
  See `context/patterns/hold-until-evaluation.md` for the full evaluator contract.
- **Roadmap update degraded** (rendered only when Step 5's roadmap classification verdict is
  `absent`/`classic`/`stage`/`unknown`; never when it is `generated`, which is the ordinary,
  silent case): `{roadmap_verdict}` — `specs/ROADMAP.md` (or the resolved
  `roadmap_context.output_path`) was left untouched this invocation; this call site never
  scaffolds, migrates or auto-writes a hand-authored file. Operator remedy: for `absent`, run
  `/roadmap` interactively to create the file; for a hand-authored file (`classic`/`stage`/
  `unknown`), run `migrate-roadmap-to-milestones.sh`, which `/roadmap` also offers behind one
  question.
- **Channel (a) fix approved but failed to apply** (D6): `{channel_a_failure_detail}` — the
  operator approved this fix at Step 4's gate and it did not land; this is a failure, not
  narration, so it is listed here rather than folded into the why-account prose above.
- **Channel (b)/(c) evidence write failed** (D6): `{channel_bc_write_failure_detail}` — the
  `specs/events.jsonl` append this stage normally makes unconditionally for a recorded proposal
  did not succeed; that proposal's evidence may be incomplete for `/telemetry --meta`'s later
  batched consumption.

### Batch Gate Stage Result

(Placed immediately after `### Needs Attention`, before `### Next Batch`. The Batch Gate Stage
now launches its battery detached and returns immediately — see
`context/contracts/batch-gate-stage.md`'s detachment-mechanics subsection — so this section's own
gating condition is a three-way read, never a plain "present or absent" binary, evaluated in this
precedence order:

(a) **`batch_gate` present on `mt_state_file`** — the detached battery already finished and
wrote back, whether because it ran fast enough to land before this render, or because a LATER
invocation is reading a finished prior session's own write. A NEW outer gate applies to this
branch only: render this whole section — the table below and all four sub-results — only when
the result is NOT CLEAN: `confirmed_count > 0`, or any of `owed_discharged_count`,
`owed_open_count`, `close_red_recorded_count`, `close_obligations_found_count`, or
`close_battery_obligations_count` is nonzero. When branch (a) applies and every one of those is
`0`, omit the whole section — every `[COMPLETED]` verdict rendered elsewhere in this report
needed no provisional caveat this time, because the battery that would have raised one already
ran clean.

(b) **`batch_gate` absent AND this session's own pending marker
(`specs/.orchestration/batch-gate-pending-<session_id>.json`) still exists** — the trigger fired
this invocation (at least one `implement`-phase dispatch occurred) but the detached battery has
not written back yet. Render the pending line below instead of the table branch, UNCHANGED by
the new outer gate above: a still-running battery is always worth surfacing regardless of what it
eventually finds.

(c) **Neither** — the trigger never fired this invocation (a research-only/plan-only run that
never dispatched an implementation agent). Omit this whole section, byte-identical to the
no-implement-dispatch case this template already specifies elsewhere.

These two conditions can never both be false while the battery is genuinely still live:
`orchestrate-cycle-plan.sh` writes this session's own marker under the exact same
`.implement_agents`-non-empty trigger `orchestrate-batch-gate.sh`'s own no-op check reads, and
the marker is removed only at the gate script's own discharge point, immediately after
`batch_gate` is written — so there is no window where a live battery has already removed the
marker but not yet written the key, nor one where it has written the key but left the marker
behind.)

**Branch (b) — pending render:**

```
[BATCH GATE: running detached — this invocation's own battery had not finished by report time.
Where the result lands: this session's own log at
specs/.orchestration/.batch-gate-<session_id>.log; a red close's per-task record at
records/close-battery-red.jsonl on the implicated task; a [COMPLETED]-to-[PARTIAL] demotion in
specs/state.json / TODO.md if that close implicates a task reported [COMPLETED] above; and, if
the battery never finishes, the next invocation's own Open Close Obligations startup scan below.]
```

Every `[COMPLETED]` verdict rendered elsewhere in THIS report, under this pending branch, is
**provisional** pending the detached battery's own close — `specs/state.json` (and the `TODO.md`
it generates) is the authoritative source from that point forward, never the already-emitted
report text. This is the visibility half of the decision that a task can be reported complete
and later demoted by a red close arriving after the report (see
`context/contracts/batch-gate-stage.md`'s own decisions subsection for the full reasoning) — it
belongs in this renderer's own text, not only in the contract.

A marker left live by a gate process that crashed rather than finishing renders exactly the same
as a genuinely still-running one — "running detached" — until it crosses
`BATCH_GATE_MARKER_STALE_SEC`, at which point the roster below (not this pending line) is what
reports it as still owed to a later invocation. This section does not and cannot distinguish the
two cases at render time; the roster below is where that distinction eventually surfaces.

**Branch (a) — table render, unchanged:**

[BATCH GATE: verify-deploy.sh ran once for this batch — {confirmed_count} confirmed finding(s), {attributed_count} attributed, {unattributed_count} unattributed]
<!-- batch-gate exit={gate_exit_code} confirmed={confirmed_count} unattributed={unattributed_count} -->

A finding attributed to a task below is this batch's own evidence that that task's work caused
it — review and fix as part of that task, same as any other result in this run. A finding in the
Unattributed row below is NOT pinned on any one task: it stays blocking at the batch level and is
never dropped or reported as though it were attributable to whichever task happens to be listed
nearby.

| Task | Attributed Finding(s) |
|------|------------------------|
| #42 | `FINDING gate8 test-foo.sh failure referencing agent-system/extensions/core/scripts/foo.sh` |
| Unattributed (batch-level) | `FINDING gate14 some advisory prose with no file identifier at all` |

This result is BATCH-attributed, never folded into one task's own bullet in `### Needs
Attention` above — a task whose own work is confirmed clean everywhere else can still appear
here if this shared run found something new, and conversely a task's absence from `### Needs
Attention` is never contradicted by this section (the two answer different questions: "did this
task's own dispatch succeed" vs. "did the complete gate set, run once for the whole batch, find
anything").

**Owed-sweep sub-result** (rendered only when `batch_gate.owed_discharged_count` or
`batch_gate.owed_open_count` is nonzero — both are 0, and this sub-result is omitted entirely,
when no task this invocation iterated ever wrote an owed record at all; see
`context/contracts/batch-gate-stage.md`'s "Owed-Sweep Discharge" section for the full discharge
contract this renders):

[OWED SWEEP: {owed_discharged_count} full-sweep-owed record(s) discharged this run, {owed_open_count} still open]

**Full-sweep cadence annotation** (appended to the OWED SWEEP line above ONLY when
`batch_gate.full_sweep_cadence_owed` is `true` — omitted entirely when `false`, so an unremarkable
cadence state never adds visible noise; see `context/contracts/batch-gate-stage.md`'s "Full-Sweep
Cadence" section for the recorder/discharger contract this renders):

[OWED SWEEP: {owed_discharged_count} full-sweep-owed record(s) discharged this run, {owed_open_count} still open; full-sweep cadence: OVERDUE -- the next close will run the complete gate set unnarrowed]

This is the suite-level signal's OWN staleness, distinct from the per-path owed roster above: it
answers "how long since Gate 8's own suite sweep last ran unnarrowed for the whole repository",
never "which task's touched path lacks a covering suite". A narrowed close is never silently
cheaper forever -- the cadence forces the next close back to full depth once this fires.

A still-open row is NEVER silently dropped from view — it stays in its task's own
`records/full-sweep-owed.jsonl` until a future clean batch-gate run discharges it, and is listed
below every time this template renders until then:

| Task | Owed Path |
|------|-----------|
| #42 | `agent-system/extensions/core/scripts/some-new-untracked-file.sh` |

An empty table with `{owed_open_count}` of 0 means every owed record this invocation could see
was just discharged (or none existed); it does NOT mean no task anywhere has an open owed record
— only tasks this invocation's own `.task_numbers` iterated are ever checked.

**Red-close sub-result** (rendered only when `batch_gate.close_red_recorded_count` is nonzero;
omitted entirely on a clean close or a `--dry-run` invocation, where it is always 0; see
`context/contracts/batch-gate-stage.md`'s "Red-Close Per-Task Record" section for the full write
contract this renders):

[RED CLOSE: {close_red_recorded_count} per-task record(s) written — the complete gate set found
an attributed break this invocation]

A row below names a task this invocation's own close battery found attributable evidence
against, with its own open `records/close-battery-red.jsonl` row and finding count. **Operator
remedy**: re-run the named scoped check (`scripts/verify-touched.sh` or `scripts/verify-deploy.sh
--only-gate N[,M...]`) for that task's own files, fix what it finds, then re-run the close so a
clean result discharges the row.

| Task | Record Path | Finding Count |
|------|-------------|----------------|
| #42 | `specs/042_some_task/records/close-battery-red.jsonl` | 2 |

A task appearing here that was also marked `[COMPLETED]` earlier in this run is the attributed
cause of a red close and does not stay `[COMPLETED]` on the strength of its own scoped check
alone — see `scripts/orchestrate-close-status-bind.sh`'s own contract and
`context/standards/status-markers.md`'s `[COMPLETED]` subsection for the demotion this produces,
rendered separately from this roster.

**Open close obligations sub-result** (rendered only when `batch_gate.close_obligations_found_count`
is nonzero; omitted entirely when this invocation found no stale foreign
batch-gate-pending marker, which is the ordinary case; see
`context/contracts/batch-gate-stage.md`'s "Open Close Obligations" section for the full
report/discharge contract this renders):

[OPEN CLOSE OBLIGATIONS: {close_obligations_found_count} stale marker(s) found this invocation —
{close_obligations_markers_discharged_count} discharged this run,
{close_obligations_red_rows_discharged_count} close-battery-red.jsonl row(s) paid alongside them]

A stale marker names a prior orchestration that dispatched an implement phase and never reached
this stage to discharge it (a stop verdict, a crash, an operator interrupt) — the complete gate
set it owed was still owed until this line. `close_obligations_markers_discharged_count` is 0 on
a red or `--dry-run` close: a failing or skipped run proves nothing about the obligation and
discharges nothing, so a nonzero `close_obligations_found_count` alongside a 0 discharged count
means the obligation is STILL open and will be reported again by the next invocation's own
startup scan (`orchestrate-cycle-plan.sh`), not silently dropped.

| Stale Marker Session | Age (sec) | Declared Task(s) |
|-----------------------|-----------|-------------------|
| sess_1700000000_abc123 | 9000 | 42, 43 |

**Open close obligations — startup scan sub-result** (rendered only when `mt_state_file`'s own
`close_battery_obligations` array is non-empty; distinct from the sub-result immediately above,
which is deliberately kept as-is. The two answer different questions and must never be
conflated: the sub-result above is **this invocation's own fresh computation and discharge** —
what THIS invocation's batch gate stage found and paid off, stamped onto `batch_gate.*` by
`orchestrate-batch-gate.sh` itself. This one is the **startup scan** — what was already owed
BEFORE this invocation's own gate ran at all, written by `orchestrate-cycle-plan.sh` at the very
start of this invocation from `batch_gate_marker_roster`, filtered to `stale == true`. It covers
in particular a prior session's own detached gate that never finished: that prior battery's own
marker crossed `BATCH_GATE_MARKER_STALE_SEC` before anything discharged it, and THIS field is
where a later invocation first reports it — the one case genuinely needing a render path, sized
exactly to that need. Read-only at this siting —
rendering it never removes or mutates a marker; only `orchestrate-batch-gate.sh`'s own discharge
logic on a clean close does that, exactly as the sub-result above already documents):

[OPEN CLOSE OBLIGATIONS (startup scan): {close_battery_obligations_count} stale marker(s) found
at this invocation's own startup, before this invocation's own gate ran]

| Stale Marker Session | Age (sec) | Declared Task(s) |
|-----------------------|-----------|-------------------|
| sess_1690000000_def456 | 14400 | 55 |

### Next Batch

(Rendered once per invocation, as part of Move 5's own Step 6 — the single site that EMITS this
entire template, including every section above. Move 4 renders and stages those other sections
but prints none of them; Step 6 is where this section is composed and where the whole combined
report (everything above, plus this section) is shown for the first and only time. See
`context/contracts/conclusion-stage.md`. ALWAYS placed last. Channels (b) and (c) still record
their classified proposals to `specs/events.jsonl` (`event_type:
"conclusion_proposal_recorded"`) unconditionally, for `/telemetry --meta`'s later batched,
dedup-aware consumption, even though no line in this section reports it on screen.)

**Suggested next batch**: from `orchestrate-suggest-next-batch.sh --next-batch`
(`context/contracts/conclusion-stage.md`'s Step 7). The suggester first walks
`specs/state.json`'s authored batches (those under every non-closed `roadmap_milestones` entry,
in milestone-then-batch order), in authored order: each batch's members
are readiness-filtered locally, an empty-filtered batch is skipped at zero probe cost, and the
first non-empty filtered batch is probed through the same admission chain every other candidate
source uses. On success, the render names the batch's authored position and `description`
(`Authored roadmap batch N -- {description}:`), notes any omitted not-ready member by name when
the filtered set is a proper subset of the authored `task_ids`, and the three mechanical options
below are NOT also rendered for that invocation. When no authored batch survives filtering and
probing — including when the store holds no authored batch at all, which is a silent,
zero-probe fallback with no extra line — and at least one authored batch WAS checked, one
explicit line states how many batches were checked, how many were skipped as empty-filtered, and
how many were probed but deferred, before falling through to the mechanical options.

Only once the roadmap walk yields nothing does Mode A fall back to up to `MAX_BATCH_OPTIONS` (3)
distinct, labelled, probe-verified mechanical options — one per selection-doctrine criterion
(shared territory / topic cohesion / graph width) — each under its own `Option N --
{criterion}:` header naming why it coheres, each carrying its own admission evidence
(`render_verdict_evidence()`'s `task N: admit`/`defer (reason)` lines). A criterion whose own
candidate pool is empty is skipped; an option whose task set duplicates an already-rendered
option's is skipped rather than printed twice.

A `file_scope`-colliding pair is ADDITIVE information alongside a probe-verified joint batch,
NEVER a replacement for one: it renders as its own ordered-sequence line
(`/orchestrate A, then B (ordered sequence -- file_scope collision)`) with the proposed
`--depends-on-add` command, in the SAME option's output as any joint batch line that option's
own conflict-free-subset second pass admits. Every suggestion states it was admissible when
suggested and should be re-verified at actual dispatch time.

**Proposed edges and the edge-write approval outcome**: `{edge_write_outcome}` — one of
`approved — written` (lists each written edge and its post-write re-probe evidence, both
members now `admit`), `declined` (`specs/state.json` is byte-identical to before this stage
ran), or `not asked — no proposed edges` (Step 7 found no colliding pair this invocation, so
the `edges` approval gate was never reached). The `edges` key is an independent, non-channel
approval key (`context/contracts/conclusion-stage.md`'s Step 7) — it is never satisfied by any
channel's own approval, and no channel is ever satisfied by it.

The shared probe-invocation cap (`MAX_PROBE_INVOCATIONS`) is honored across every option in one
invocation; reaching it mid-render is rendered EXPLICITLY (the suggester's own cap-reached
line, plus the stage's "cut short by the cap" line), retaining every option already rendered
rather than silently truncating the list. When the suggester finds nothing suggestible at all,
this whole block is OMITTED WITH AN EXPLICIT REASON (the suggester's own "no suggestible batch"
line, quoted here) rather than left blank.
```
