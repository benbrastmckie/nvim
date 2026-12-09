---
name: skill-orchestrate
description: Autonomous state machine that drives a task through its full lifecycle (research -> plan -> implement -> complete) without user confirmation between phases. Invoke for /orchestrate command.
allowed-tools: Agent, Bash, Read, Edit, AskUserQuestion
---

# Orchestrate Skill

Fire-and-forget autonomous loop implementing the task lifecycle state machine — one engine drives
every invocation; a single task number is a batch of size one through the SAME four-move loop, no
separate single-task code path. Full state table, transition diagram, design rationale:
`docs/architecture/orchestrate-state-machine.md`.

## Context References

- `.claude/scripts/orchestrate-cycle-plan.sh` — Move 1: per-cycle status refresh, eligibility,
  admission, routing, and dispatch-file composition
- `.claude/scripts/orchestrate-build-dispatch.sh` — Move 1's dispatch-file writer (called
  internally by `orchestrate-cycle-plan.sh` for every row)
- `.claude/scripts/orchestrate-dispatch-watchdog.sh` — launched beside Move 2 (never awaited);
  alerts Move 3 of a stall without waiting for every Agent call to return
- `.claude/scripts/orchestrate-cycle-postflight.sh` — Move 3: the shared per-task postflight body
- `.claude/scripts/orchestrate-recover-message-findings.sh` — Move 3's `report_missing=true`
  branch: saves a research dispatch's message-borne findings as a clearly-tagged recovered
  artifact (D4)
- `.claude/scripts/orchestrate-batch-gate.sh` and `context/contracts/batch-gate-stage.md` —
  Move 4's batch gate stage: the once-per-invocation shared `verify-deploy.sh` run, its per-task
  finding attribution, and the script's own contract
- `context/contracts/conclusion-stage.md` — Move 5

---

## The Four-Move Loop

**Setup (once per invocation, before the loop begins)** — from delegation context:
`task_numbers`, `dependency_graph`, `session_id`, `lit_flag` (Move 1's `--lit` passthrough runs
`context/patterns/lit-stage4a-flow.md`'s resolver directives inside `orchestrate-build-dispatch.sh`
for every per-task dispatch), `compare_flag`, `gate_flag` (advisory-only intermediate
verification tier; forwarded unchanged and never acted on by this skill),
`allow_self_modifying`, `allow_scope_collision`, `clean_flag`, `effort_flag`, `model_flag`,
`hard_mode` (`"true"` iff `effort_flag = "hard"`), `force_phases`,
`focus_prompt` (free-form `$2+` text after the task number(s) on the `/orchestrate` command line
— see `commands/orchestrate.md`; passed to Move 1 below, applied to every task in the batch).
Register the batch's in-flight session (best-effort, non-blocking):

```bash
bash .claude/scripts/task-lock.sh session-register "$session_id" "/orchestrate" \
  "$(IFS=,; echo "${task_numbers[*]}")" 2>/dev/null || true
```

Also `queue-register` (same posture; see `task-lock.md`'s Orchestration-Queue CLI section --
outlives the session entry, archived not deleted on finish):

```bash
bash .claude/scripts/task-lock.sh queue-register "$session_id" "/orchestrate" \
  "$(IFS=,; echo "${task_numbers[*]}")" 2>/dev/null || true
```

For each task in `task_numbers`, run the entry reconcile ONCE (never per-cycle — a later cycle's
call for a still-eligible task is fresh, not a repeat):

```bash
for task_number in "${task_numbers[@]}"; do
  recon_out=$(bash .claude/scripts/reconcile-task-status.sh "$task_number" "$session_id" 2>&1 || true)
  [ -n "$recon_out" ] && echo "$recon_out"
done
```

### Move 1: Plan the cycle

One call. Status refresh, all-terminal check, eligibility, classification, admission (the four
defer gates and their overrides), the self-modification tie-breaker, the convergence guard, the
idle cross-batch overlap advisory, `force_phases` consumption (STOP-not-fall-through once a
task's own forced round completes for this run), artifact-keyed forced-plan/forced-implement
admission, task-directory creation, the lock probe, the PER-RUN work-cycle budget (resets every
invocation; no `--continue-budget` override), the inter-cycle redeploy checkpoint, and
dispatch-file composition (via `orchestrate-build-dispatch.sh`, incl. a `## Prior Decisions`
section from `.decisions.json` and, when `focus_prompt` is non-empty, a `User focus:` block
composed with `research_questions`) all happen inside this one script call — full contract in
its own header comment and in `orchestrate-state-machine.md`.

`focus_prompt` is free-form text (may contain spaces/quotes), so it is NOT threaded through the
`$( [ -n ... ] && echo --flag "$v" )` idiom below — that re-splits on whitespace via the
surrounding unquoted command substitution, safe only for single-token values. Build it as an
explicit array above the call, splicing with `${arr[@]+"${arr[@]}"}` (safe under `set -u` when
empty):

Sub-case-3b, not 3a (`external-process-wait.md` Rule 1; full rationale in
`orchestrate-state-machine.md`'s "Move 1's `orchestrate-cycle-plan.sh` Call" section) — can
exceed 600s even at max `timeout`, and a bare `$(bash ...)` loses stdout if backgrounded. Redirect
to a log and read the JSON back:

```bash
focus_args=()
[ -n "${focus_prompt:-}" ] && focus_args=(--focus "$focus_prompt")
cycle_log="specs/.orchestration/.cycle-plan-${session_id}.log"
mkdir -p "$(dirname "$cycle_log")"
nohup bash .claude/scripts/orchestrate-cycle-plan.sh \
  --session "$session_id" --state-file specs/state.json \
  $( [ -n "${force_phases:-}" ] && echo --force-phases "$force_phases" ) \
  $( [ -n "${model_flag:-}" ] && echo --model "$model_flag" ) \
  $( [ "${clean_flag:-false}" = "true" ] && echo --clean ) \
  $( [ "${lit_flag:-false}" = "true" ] && echo --lit ) \
  $( [ "${compare_flag:-false}" = "true" ] && echo --compare ) \
  $( [ "${gate_flag:-false}" = "true" ] && echo --gate ) \
  $( [ "${hard_mode:-false}" = "true" ] && echo --hard ) \
  $( [ "${effort_flag:-}" = "fast" ] && echo --fast ) \
  $( [ "${allow_self_modifying:-false}" = "true" ] && echo --allow-self-modifying ) \
  $( [ "${allow_scope_collision:-false}" = "true" ] && echo --allow-scope-collision ) \
  "${focus_args[@]+"${focus_args[@]}"}" \
  "${task_numbers[@]}" >"$cycle_log" & echo $! > "$cycle_log.pid"
pid=$(cat "$cycle_log.pid")
timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"
# STILL RUNNING at deadline: repeat the bounded kill-0 wait (tool timeout 600000), re-reading
# pid from "$cycle_log.pid"; never end the turn unresolved. WRITER DEAD: read the log ONCE:
plan_json="$(cat "$cycle_log")"
stop_json=$(echo "$plan_json" | jq -c '.stop')
mt_state_file="specs/.orchestration/.orchestrator-multi-state-${session_id}.json"
mkdir -p "$(dirname "$mt_state_file")"
```

One Bash tool call, `timeout` parameter `600000` (`bounded-build-waiter.md`'s canonical idiom).

If `stop_json` is non-null: log `.reason`/`.message`, skip to Move 4 (`all_terminal` is a success
exit; `max_cycles`/`no_eligible_stuck`/`convergence_guard`/`quota_exhausted` are partial exits.
`max_infra_failures` is NEVER a `stop_reason` -- it is only a per-task `blocked[]` reason; this
corrects a stale listing here). Otherwise continue with this cycle's
`plan_json.dispatch[]`/`plan_json.aux_dispatch[]`.
A task whose forced round has completed for this run (every phase its own
`--research`/`--plan`/`--implement` flag named has already been dispatched) appears in
`plan_json.blocked[]` with a `"forced round complete"` reason instead — this task's own
terminal-for-this-run verdict (not a batch-wide `stop`), treated like any other `blocked[]` row:
log and move on, never re-attempted this run even if a later cycle repeats the forcing flag.

**A prepared row that will never be issued** (this cycle's own dispatch[] row, once Move 1 just
built it, is abandoned before Move 2 ever calls it — e.g. the operator asks to stop after seeing
the plan, or this process is about to be killed): `scripts/orchestrate-unwind-dispatch.sh
<task_number> --session SID [--dry-run] [--commit]` is the sanctioned hand-recovery path, never
called automatically from this loop — see `docs/architecture/orchestrate-state-machine.md`'s
"Unwinding an Unconsumed Dispatch" subsection for what it reverses, the refusal gate, the
by-hand-only rationale, and what to run afterwards. If the unwind was run because the underlying work was already complete
(a `summaries/*.md` exists), follow it with `reconcile-task-status.sh <task_number> <session_id>`
— NOT a direct re-run of `orchestrate-cycle-postflight.sh` or `/orchestrate`, which opens a fresh
dispatch window the existing handoff predates and trips the (working-as-designed) handoff-
identity staleness gate.

**MUST NOT**: never re-invoke `orchestrate-cycle-plan.sh` LIVE just to inspect state — a live
call mutates (task lock, `dispatch_seq`, preflight status, a real dispatch file). `--dry-run`
(mutates nothing; see `commands/orchestrate.md`'s dry-run short-circuit) or reading
`mt_state_file` directly are the only sanctioned ways to check status mid-run. This loop stops
only on the plan's own stop verdict or a per-task `forced_round_complete` blocked row.

**Hard-mode burnout gate (`--hard` only, every cycle, before Move 2)**: on any of the three
self-check signals (re-reading a path with no new dispatch, a second consecutive no-dispatch
turn, reversing a decision without a fresh finding), call `bash
.claude/scripts/orchestrate-churn.sh --burnout-signal "$task_dir_abs"` for the task the signal
fired on. Full self-check text: `context/contracts/orchestrator-discipline.md`.

### Move 2: Dispatch

Issue every Agent call named by `dispatch[]` AND `aux_dispatch[]` in **one message** (multiple
messages force sequential execution). Each row already carries every field
`orchestrate-build-dispatch.sh` (or its aux counterpart) resolved; the prompt is a fixed pointer.

```bash
echo "$plan_json" | jq -c '.dispatch[]' | while IFS= read -r row; do
  t=$(jq -r .task <<<"$row"); phase=$(jq -r .phase <<<"$row"); agent=$(jq -r .agent <<<"$row")
  model=$(jq -r '.model // empty' <<<"$row"); dispatch_file=$(jq -r .dispatch_file <<<"$row")
  task_dir_abs="${SKILL_REPO_ROOT:-$(pwd)}/$(jq -r --arg t "$t" '.task_dirs[$t]' "$mt_state_file")"
  dispatch_seq=$(jq -r --arg t "$t" '.dispatch_seq[$t]' "$mt_state_file")
  ctx_sid="$session_id"; [ "$phase" != "implement" ] && ctx_sid="${session_id}_${t}"
  # Agent tool: subagent_type: agent (model param if non-empty), run_in_background: true,
  # name: "t${t}_ds${dispatch_seq}" (rolling dispatch: state-machine.md). Prompt: "You are
  # dispatched by /orchestrate for task $t, phase $phase. Read $dispatch_file first and execute
  # it exactly; it names every input, output path and contract." Context: { task_number: t,
  # orchestrator_mode: true, session_id: ctx_sid, task_dir: task_dir_abs,
  # handoff_path: "${task_dir_abs}/.orchestrator-handoff.json", dispatch_seq }
  jq --arg t "$t" --arg n "t${t}_ds${dispatch_seq}" '.dispatch_agent_names[$t]=$n' "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
done
echo "$plan_json" | jq -c '.aux_dispatch[]' | while IFS= read -r row; do
  t=$(jq -r .task <<<"$row"); kind=$(jq -r .kind <<<"$row"); agent=$(jq -r .agent <<<"$row")
  dispatch_file=$(jq -r .dispatch_file <<<"$row")
  task_dir_abs="${SKILL_REPO_ROOT:-$(pwd)}/$(jq -r --arg t "$t" '.task_dirs[$t]' "$mt_state_file")"
  # Agent tool: subagent_type: agent. Prompt: "You are dispatched by /orchestrate for task $t
  # (auxiliary: $kind). Read $dispatch_file first and execute it exactly." Context: { task_number:
  # t, orchestrator_mode: false, session_id: session_id, task_dir: task_dir_abs } — NO
  # handoff_path key at all: an aux dispatch never writes .orchestrator-handoff.json.
done
```

**MUST NOT**: an `aux_dispatch[]` row never reaches Move 3 or contributes to `failed_tasks` —
its only effect is a written file, or a revision via `.plan-revised.json` (handoff-schema.md's
`blockers` section). `agent` is FIXED by
`kind` (`fork`/`fork`/`reviser-agent`/the resolved research agent), never task-type-routed — see
`orchestrate-cycle-plan.sh`'s header (Decision 2).

Log every `plan_json.deferred[]`/`plan_json.blocked[]` row's `reason` verbatim — informational;
deferred tasks become eligible again later.

**MUST NOT**: no field of a `dispatch[]` or `aux_dispatch[]` row is ever forwarded as an
Agent-tool argument unless this section names it as one — today that is `agent`
(-> `subagent_type`) and `model` only; the `Context: {...}` fields above are prompt text handed
to the dispatched agent, never Agent-tool arguments themselves.

**Dispatch watchdog launch** (same message, one Bash call, only when `.dispatch[]` non-empty;
see the script's own header for the full contract):

```bash
if [ "$(echo "$plan_json" | jq '.dispatch | length')" -gt 0 ]; then
  pairs=$(echo "$plan_json" | jq -r --slurpfile mt "$mt_state_file" \
    '[.dispatch[] | "\(.task):\($mt[0].dispatch_seq[.task|tostring])"] | join(" ")')
  alert_file="specs/.orchestration/dispatch-watchdog-alerts-${session_id}.jsonl"
  watchdog_pidfile="specs/.orchestration/.watchdog-pid-${session_id}"
  watchdog_innerpidfile="specs/.orchestration/.watchdog-inner-pid-${session_id}"
  # Reap-before-launch: reap the prior cycle's watchdog/inner pid before this launch overwrites
  # the shared pidfile, or it orphans rather than merely goes unawaited.
  if [ -f "$watchdog_pidfile" ]; then
    old_pid=$(cat "$watchdog_pidfile" 2>/dev/null)
    [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null && kill -- "-$old_pid" 2>/dev/null
    rm -f "$watchdog_pidfile"
  fi
  if [ -f "$watchdog_innerpidfile" ]; then
    kill "$(cat "$watchdog_innerpidfile" 2>/dev/null)" 2>/dev/null
    rm -f "$watchdog_innerpidfile"
  fi
  nohup setsid bash .claude/scripts/orchestrate-dispatch-watchdog.sh --session "$session_id" \
    --alert-file "$alert_file" $pairs \
    >"specs/.orchestration/.watchdog-${session_id}.log" 2>&1 &
  watchdog_pid=$!
  echo "$watchdog_pid" > "$watchdog_pidfile"
fi
```

**Never awaited** (Move 3 reads its alert file; Move 4 does a non-blocking reap).

**Idle-notice rule**: a stale/absent `dispatch_seq` alone never triggers it -- confirm via
`dispatch-strand-probe.sh`, write `idle_notice_observed[t]=dispatch_seq`, proceed (no Agent
call, no awaiting). **Quota branch**: a `failureReason` naming a usage/rate/quota limit instead
bypasses this relay entirely (no `idle_notice_observed`, no probe wait) and sets
`task_quota_exhausted=true` plus the narrated `task_quota_reset_hint`/`task_quota_model`/
`task_quota_alternatives` (any may stay empty). Full rule: `orchestrate-state-machine.md`'s
Idle-Notice Variant.

### Move 3: Postflight

**First act**: read `$alert_file`; a matching row's `.verdict` discriminates the fold-in --
`stranded` sets `stranded_suspected=true`, `outer_bound_reached` feeds `extra_signals` (same
`stall_reprompted[]` key).

**Drain-loop entry condition** (rolling dispatch; mechanism + degrade rule:
orchestrate-state-machine.md's "Rolling Dispatch in Move 2/3"): on EACH completion, not after all
of them, run the body below for that row, re-derive eligibility, then dispatch any newly-eligible
task via `orchestrate-cycle-plan.sh --in-flight-tasks <csv> <new N...>` before waiting again. Pass
ONLY the newly-eligible task(s) positionally and every still-in-flight sibling in the csv: the
flag only feeds the V5 contention manifest and never gates eligibility, so a positional in-flight
sibling is re-admitted and its `dispatch_seq` re-minted, invalidating the `.return-meta.json`
echo it is about to write. Degrades to today's barrier if `run_in_background`/`name` are
rejected/dropped. Run the body once per row:

A lead-stopped hang routes through `stranded_suspected`, never `failed_tasks` directly; keep
`task_transport_error=false` (never `--transport-error true`; see
`infra-failure-discrimination.md`'s negative indicators).

```bash
echo "$plan_json" | jq -c '.dispatch[]' | while IFS= read -r row; do
  t=$(jq -r .task <<<"$row"); phase=$(jq -r .phase <<<"$row"); agent=$(jq -r .agent <<<"$row")
  force=$(jq -r .force <<<"$row")
  task_dir_rel=$(jq -r --arg t "$t" '.task_dirs[$t]' "$mt_state_file")
  task_type=$(jq -r --argjson n "$t" \
    '.active_projects[] | select(.project_number == $n) | .task_type // "general"' specs/state.json)
  plan_path_for_task=$(ls -1 "${task_dir_rel}/plans/"*.md 2>/dev/null | sort -V | tail -1)
  # task_transport_error: true only when THIS task's own Agent call returned a transport/API
  # error with no subagent-authored text at all (context/patterns/infra-failure-discrimination.md)
  # task_quota_exhausted: set by the Idle-notice rule's quota branch above; same judgment class.
  postflight_json=$(bash .claude/scripts/orchestrate-cycle-postflight.sh "$t" \
    --session "$session_id" --state-file specs/state.json --phase "$phase" \
    --task-dir "$task_dir_rel" --task-type "$task_type" --agent "$agent" \
    --plan-path "$plan_path_for_task" --cycle-count "${cycle_count:-0}" \
    --transport-error "${task_transport_error:-false}" --force-invoked "$force" \
    --quota-exhausted "${task_quota_exhausted:-false}" \
    --quota-reset-hint "${task_quota_reset_hint:-}" --quota-model "${task_quota_model:-}" \
    --quota-alternatives "${task_quota_alternatives:-}" \
    $( [ "${hard_mode:-false}" = "true" ] && echo --hard ))
  dispatch_status=$(echo "$postflight_json" | jq -r '.status')
  persisted_status=$(echo "$postflight_json" | jq -r '.persisted_status // "unknown"')
  verdict=$(echo "$postflight_json" | jq -r '.verdict')
  halt=$(echo "$postflight_json" | jq -r '.halt')
  infra_exempt_cycle=$(echo "$postflight_json" | jq -r '.infra_exempt_cycle')
  report_missing=$(echo "$postflight_json" | jq -r '.report_missing // false')
  stall_suspected=$(echo "$postflight_json" | jq -r '.stall_suspected // false')
  stranded_suspected=$(echo "$postflight_json" | jq -r '.stranded_suspected // false')
  quota_halt=$(echo "$postflight_json" | jq -c '.quota_halt // null')
  echo "[orchestrate] Task #${t}: dispatch result: $dispatch_status (verdict=$verdict, persisted=$persisted_status)" >&2
  [ "$quota_halt" != "null" ] && echo "[orchestrate] Task #${t}: quota_halt: $quota_halt" >&2

  dispatch_seq_for_row=$(jq -r --arg t "$t" '.dispatch_seq[$t] // empty' "$mt_state_file")

  extra_signals=""  # watchdog/idle fold-in, verdict-discriminated (never verdict-blind)
  if [ -n "${alert_file:-}" ] && [ -f "$alert_file" ]; then
    watchdog_verdict=$(jq -r --argjson tn "$t" --argjson ds "${dispatch_seq_for_row:-null}" \
      'select(.task==$tn and .dispatch_seq==$ds)|.verdict' "$alert_file" 2>/dev/null | head -n1)
    [ "$watchdog_verdict" = stranded ] && stranded_suspected="true"
    [ "$watchdog_verdict" = outer_bound_reached ] && extra_signals="outer_bound"
  fi
  idle_hit=$(jq -r --arg t "$t" --argjson ds "${dispatch_seq_for_row:-null}" \
    '.idle_notice_observed[$t]//empty|select(.==$ds)' "$mt_state_file" 2>/dev/null)
  [ -n "$idle_hit" ] && extra_signals="${extra_signals:+${extra_signals}+}idle_notice"

  # D4 message-findings recovery (research phase only; full rationale in "MUST NOT (Postflight
  # Boundary)" below): report_missing=true means no usable report file/outcome was recovered, so
  # the lead writes this row's own Agent-tool return text VERBATIM to
  # "${task_dir_rel}/.dispatch/${dispatch_seq}.agent-message.md", then runs:
  if [ "$report_missing" = "true" ]; then
    recover_json=$(bash .claude/scripts/orchestrate-recover-message-findings.sh \
      --task-dir "$task_dir_rel" --dispatch-seq "$dispatch_seq_for_row" \
      --message-file "${task_dir_rel}/.dispatch/${dispatch_seq_for_row}.agent-message.md" \
      --agent "$agent" --session "$session_id")
    echo "[orchestrate] Task #${t}: message-findings recovery: $recover_json" >&2
  fi
  # Never changes verdict/dispatch_status/failed_tasks — best-effort save only, per D4.

  # ask_user verdicts accumulate for Move 4's batched relay — never asked here, never per-task.
  # Not charged to failed_tasks even on a failed/blocked dispatch_status (halt stays charged) --
  # full rationale in orchestrate-state-machine.md's "What may be charged to failed_tasks" section.
  # The `[BLOCKED]` phase marker is retracted by Move 4 on answer (same doc section above).
  if [ "$verdict" = "ask_user" ]; then
    jq --argjson tn "$t" --argjson q "$(echo "$postflight_json" | jq -c '.user_decision')" \
      '.pending_ask_user = ((.pending_ask_user // []) + [{"task": $tn, "decision": $q}])' \
      "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
  fi
  if [ "$halt" = "true" ]; then
    echo "[orchestrate] Task #${t}: OFF-SCHEMA — charged to failed_tasks inside the script's own postflight. Sibling tasks unaffected." >&2
  fi

  # Two cases the script does not itself resolve (loop-control, not outcome bookkeeping):
  if [ "$verdict" = "defer" ] && [ "$infra_exempt_cycle" = "true" ]; then
    task_infra=$(jq -r --arg t "$t" '.infra_failures[$t] // 0' "$mt_state_file" 2>/dev/null) || task_infra=0
    if [ "$task_infra" -ge "${MAX_INFRA_FAILURES:-3}" ]; then
      jq --argjson tn "$t" '.failed_tasks = ((.failed_tasks // []) + [$tn] | unique)' \
        "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
    fi
  elif [ "$verdict" = "failed" ] && [ "$halt" != "true" ]; then
    # Abandoned-Wrap-Up guard (orchestrate-state-machine.md); no Agent call here -- Move 4's job.
    [ "$stall_suspected" = "true" ] && echo "[orchestrate] #${t} STALL SUSPECTED (dispatch_seq=${dispatch_seq_for_row})." >&2
    [ "$stranded_suspected" = "true" ] && echo "[orchestrate] #${t} STRAND SUSPECTED (dispatch_seq=${dispatch_seq_for_row})." >&2
    jq --argjson tn "$t" --argjson ds "${dispatch_seq_for_row:-null}" --arg ph "$phase" \
      --arg ag "$agent" --argjson c "${cycle_count:-0}" \
      --argjson susp "$stall_suspected" --argjson strand "$stranded_suspected" \
      --arg extra_signals "${extra_signals:-}" \
      'def reprompted: .stall_reprompted // [] | any(.task == $tn and .dispatch_seq == $ds);
       def signal_label: [(if $susp then "stall" else empty end),(if $strand then "strand" else empty end),($extra_signals|select(.!=""))]|join("+")|select(.!="")//null;
       if ($susp or $strand or ($extra_signals != "")) and (reprompted | not) then
         {task: $tn, dispatch_seq: $ds, phase: $ph, agent: $ag, cycle: $c, signal: signal_label} as $e
         | .pending_stall_reprompt += [$e] | .stall_ledger += [$e]
       else .failed_tasks = ((.failed_tasks // []) + [$tn] | unique) end' \
      "$mt_state_file" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"
  fi
done
```

**`.status` vs. `.persisted_status`**: `.status` above is the dispatched agent's own
self-report (diagnostic only — never used for loop-control); `.persisted_status` is
`state.json`'s actual post-postflight status. They legitimately diverge by design (e.g. an
empty-blocker `partial`). Full contract: `docs/architecture/orchestrate-state-machine.md`'s
"Context Flatness Guarantee" section.

`MAX_CYCLES_MT` increments once per wave regardless of outcome; a task can be infra-deferred at
most `MAX_INFRA_FAILURES` times before landing in `failed_tasks`. Per-task commits (inside the
script's own postflight) serialize in program order; `specs/.commit-lock/` guards only against a
concurrent, separate dispatch.

### Move 4: Branch

**Loop condition**: if `stop_json` was null and at least one task remains non-terminal, go back
to Move 1 for the next cycle. Otherwise (or once `stop_json` fired) resolve this invocation's
final state — the full branch reasoning (forward-progress invariant, `exit_status` precedence
table, each deferred/observation category's rendering) is documented once in
`orchestrate-state-machine.md`'s "Consolidated Output and Exit-Status Resolution" section; this
step only executes it:

```bash
forward_progress_violated=$(jq -r 'if (.task_numbers // [] | length) > 0 and (.dispatch_start_ts // {} | length) == 0 then true else false end' "$mt_state_file")
exit_status="implemented"
[ "$forward_progress_violated" = "true" ] && exit_status="partial"
failed_count=$(jq -r '.failed_tasks // [] | length' "$mt_state_file")
[ "$failed_count" -gt 0 ] && exit_status="partial"
# ... plus the deferred_self_modifying/deferred_deploy_checkpoint non-terminal-residue checks —
# see orchestrate-state-machine.md for the exact three-branch precedence.
```

**Batched `AskUserQuestion` relay (after every task's Move 3 has run this cycle)**: if
`mt_state_file`'s `pending_ask_user[]` is non-empty, call `AskUserQuestion` once per entry
(question/options/recommended from `.decision`), batched together — never mid-cycle, never one
call per task. Per answer, call `bash .claude/scripts/orchestrate-record-decision.sh` (see its usage for
flags); never hand-author this file. Pass `.decision.obligation`, when present (see
user-decision-contract.md), to the writer's `--obligation` argument; omit when absent. Then call
`bash .claude/scripts/orchestrate-retract-blocked-phase.sh --task "$t" --session "$session_id"` to
retract any `[BLOCKED]` phase marker (orchestrate-state-machine.md's "What may be charged to
`failed_tasks`" section) -- non-zero exit reported, non-fatal. Clear `pending_ask_user` for that
task. A non-blocking decision proceeds on the agent's own recommendation instead of asking, and
is surfaced in the consolidated output. Unrelated to `detected_defects` (accumulate-and-render
only, never prompted). Needs no postflight change: it already relays `user_decision` verbatim, so
`obligation` arrives here already present.

**Batched stall re-prompt relay** (same siting as `AskUserQuestion` above; full instructions in
orchestrate-state-machine.md's "Abandoned Wrap-Up"): one Agent call per
`pending_stall_reprompt[]` entry (`subagent_type` = its `agent`; same `dispatch_seq`), batched
with the calls above. Afterward, re-run postflight for that task, apply ordinary verdict
handling, and move the entry to `stall_reprompted[]` keyed on `{task, dispatch_seq}`.

**Batch gate stage** (Mechanism B of the batch-shared verify-deploy-gate design; after
`exit_status` resolution, before consolidated-output emission below). Contract:
`context/contracts/batch-gate-stage.md` (Trigger, Detachment Mechanics, Coexistence Boundary).

Fire-and-forget launch, never awaited:

```bash
bg_log="specs/.orchestration/.batch-gate-${session_id}.log"
nohup bash .claude/scripts/orchestrate-batch-gate.sh --session "$session_id" \
  --state-file "$mt_state_file" >"$bg_log" 2>&1 &
echo "$!" > "specs/.orchestration/.batch-gate-pid-${session_id}"
```

`batch_gate` lands on `$mt_state_file` whenever the tail finishes (three-way discriminator:
`orchestrate-batch-results-template.md`).

**Roadmap-update stage** (sibling script, same site; executes `conclusion-stage.md`'s Step 5;
unconditional, unlike the batch gate's `.implement_agents` gate; foreground, sub-second):

```bash
bash .claude/scripts/orchestrate-conclusion-roadmap.sh --session "$session_id" --state-file "$mt_state_file"
```

Writes `specs/ROADMAP.md`'s scoped commit (or the loud degrade) and the marker Move 5 Step 6
deletes.

**Dispatch watchdog reap** (non-blocking): the launch site's `nohup setsid bash ... &` typically
forks internally (the caller is already a process-group leader), so the pid recorded as `$!` at
launch is frequently already dead by the time this reap runs — the group-signal below is
best-effort only and MUST NOT gate the inner-pid signal. Unconditionally signal the recorded
inner pid at `specs/.orchestration/.watchdog-inner-pid-${session_id}` if present
(`kill "$(cat ...)"` — this is the pid the script itself recorded for its real, live poll-loop
child, independent of whatever happened to the outer pid). Separately, if the pidfile at
`specs/.orchestration/.watchdog-pid-${session_id}` names a still-live pid, also group-signal it
(`kill -- "-$pid"`) as a redundant best-effort reach for the `timeout` child. Then remove both
files — one liveness check per pid, never a wait.

Then: render the consolidated output (read
`context/patterns/orchestrate-batch-results-template.md` and render exactly, including this
stage's `batch_gate` result when present) and hold it — never print it here; Move 5 Step 6 is
the sole emission site. Also reads `mt_state_file.task_summaries` to compose the template's
leading `**Verdict**:`/why-account block, held with the rest of the output, not printed here.
Run the residue check (`git status --porcelain --
specs/` — warn only, never commits), release the session registry (`task-lock.sh
session-release "$session_id"`) AND archive the queue record (`task-lock.sh queue-finish
"$session_id"` -- moves it into `specs/.orchestration/archive/`, never `rm -f`), remove
`.dispatch/` for every task in `completed_tasks` only, and write
`specs/.orchestration/.return-meta-multi-${session_id}.json` (creating `specs/.orchestration/`
first via `mkdir -p` if it does not already exist) with `status`, `session_id`, and `metadata`
(`tasks_completed`, `tasks_failed`, the two deferred arrays, `forward_progress_violated`,
`defer_ledger`, `idle_overlap_ledger`, `detected_defects`, `verify_deploy_baseline_notices`,
`batch_gate`, `cycles_used`) — `jq -n` shape documented in
`context/formats/return-metadata-file.md`.

### Move 5: Conclusion

Non-repeating; runs once, immediately after Move 4 finalizes (the roadmap-update stage above has
already run). Body executed verbatim from `context/contracts/conclusion-stage.md`'s "## The
Executable Stage Body", including that body's Step 7 (next-batch suggestion). Tool/commit
surface: `postflight-tool-restrictions.md`'s Conclusion Stage section.

---

## MUST NOT (Context Flatness Constraint)

Never read `reports/*.md`, `plans/*.md`, `summaries/*.md`, or `handoffs/*.md` during the loop —
`orchestrate-cycle-postflight.sh` performs every sanctioned read on this skill's behalf (the
handoff, gated by mtime/`dispatch_seq`; the bounded recovery fallbacks). Full accounting and the
measured 995 B/cycle/task growth figure: `docs/architecture/orchestrate-cycle-postflight.md` and
`orchestrate-state-machine.md`'s `## Context Flatness Guarantee`.

## MUST NOT (Postflight Boundary)

Full contract (the five prohibited operations, the D4 verbatim-recovery exception, and why
`orchestrate-cycle-postflight.sh` is this boundary's sole implementation): see
`docs/architecture/handoff-schema.md`'s "Postflight Boundary" section and
`context/standards/postflight-tool-restrictions.md`. After a dispatch returns (Move 3), this
skill only reads the handoff, drives the state transition, and cleans up temp/marker files.

Also: never hardcode a phase order (dispatch whatever phase `orchestrate-cycle-plan.sh` names);
the `detected_defects` constraint above (Move 4) applies here too.

Move 3 only; Move 5's table is separate.

## Skill-to-Agent Mapping

| Operation | `subagent_type` | Notes |
|-----------|----------------|-------|
| Research / Plan / Implement dispatch | `$RESEARCH_AGENT` / `$PLANNER_AGENT` / `$IMPLEMENT_AGENT` (all resolved by task type inside `orchestrate-cycle-plan.sh`, via `command-route-agent.sh`) | Fresh context; `orchestrator_mode: true` (Plan resolves to `planner-agent` or `reviser-agent` via artifact-based admission -- same `orchestrator_mode: true`/`handoff_path` either way, unlike the `aux_dispatch[]` Plan-revision rows below) |
| Blocker research | `"fork"` | Inherits parent cache; fast blocker research |
| Plan revision (blocker) | `"reviser-agent"` | Fresh context; `orchestrator_mode: false` |
| Drift inspection | `"fork"` | Inherits parent cache; reads plan file, writes `.drift-inspection.json` |
| Plan revision (drift) | `"reviser-agent"` | Triggered when `drift_pct > DRIFT_REVISION_THRESHOLD` |

Default agents: `general-research-agent`, `planner-agent`, `general-implementation-agent`.
