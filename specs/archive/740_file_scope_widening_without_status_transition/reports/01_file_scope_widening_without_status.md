# Research Report: Task #740

**Task**: 740 - file_scope widening without status transition
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: medium
**Dependencies**: None observed in this research pass
**Sources/Inputs**: - Codebase (agent-system/extensions/core source store: scripts/update-task-status.sh, scripts/skill-base.sh, scripts/git-commit-phase.sh, agents/general-implementation-agent.md, context/standards/git-staging-scope.md, context/formats/return-metadata-file.md, context/standards/postflight-tool-restrictions.md)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The exact mechanical cause of "no call widens `file_scope` on an implement task without also
  completing it" is confirmed: `update-task-status.sh`'s `--file-scope-add` validation gate
  (source store `scripts/update-task-status.sh:388-397`) accepts the flag only when
  `operation==postflight && target_status∈{research,plan,implement}`, and `map_status()`
  (line 522) unconditionally resolves `postflight:implement` to `STATE_STATUS="completed"`. There
  is no other accepted `operation:target_status` pair carrying `--file-scope-add` for an
  implement-phase task.
- The no-op-replay plumbing a non-finalizing scope-widening call would need **already exists** in
  the script, built for `--depends-on-add`'s `edge_only` precedent: `state_is_noop` (line 694,
  `current_state_status == STATE_STATUS`) and the no-op branch's own `FILE_SCOPE_ADD_LEN -gt 0`
  arm (lines 1193-1203) already perform the file_scope union-merge with **zero** status, plan-file,
  or completion-gate side effects, on *any* no-op replay — not just `postflight:implement`.
  Calling `preflight <N> implement <session_id> --file-scope-add='[...]'` while the task is
  already `implementing` resolves to exactly this no-op branch today, mechanically — the ONLY
  thing blocking it is the validation gate's allow-list, not any missing write-path logic.
- Minimal, precedent-following fix: widen the `--file-scope-add` restriction at
  `scripts/update-task-status.sh:394` to also accept `operation==preflight &&
  target_status==implement`. This requires no new target_status token (unlike `edge_only`, which
  needed one because `not_started` has no other no-op arm) — `preflight:implement` already
  carries a no-op arm when the task is already implementing, and remains a legitimate real
  transition when it is not yet implementing (file_scope is then set atomically with the
  transition, which is strictly beneficial, not a hazard).
- The upstream `proposed_file_scope` channel this closes a gap for is real and documented as
  end-of-task-only today: `context/formats/return-metadata-file.md`'s own `proposed_file_scope`
  spec states the `implement` path's only consumer is `update-task-status.sh --file-scope-add`
  "invoked ... at implement postflight ... via skill-base.sh's skill_postflight_update()" and "No
  second state.json writer exists for either operation" — i.e. a containment drop recorded by
  `scripts/git-commit-phase.sh` mid-dispatch is *never* consumed until the task's own final
  completing write, however many phases or dispatches intervene.
- The second half of the task description (refuse/record-defect a postflight-implement write
  issued by an implementer rather than the lead) has **no existing mechanical signal** to key
  off: every confirmed legitimate caller of `update-task-status.sh postflight ... implement` is
  lead-side script code (`skill-base.sh`'s `skill_postflight_update()`, called only from
  `orchestrate-cycle-postflight.sh`, `command-gate-out.sh`, `orchestrate-stage5-postflight.sh`,
  `orchestrate-triage-classify.sh`, `orchestrate-close-status-bind.sh`,
  `orchestrate-predispatch-review.sh`, `reconcile-task-status.sh`) — never an implementation
  agent's own dispatch instructions. No agent contract (`agents/general-implementation-agent.md`)
  or sanctioned recovery path tells an agent to invoke `update-task-status.sh` directly; the
  documented producer path for a mid-dispatch containment drop is purely a file write
  (`git-commit-phase.sh` deposits `proposed_file_scope` into `.return-meta.json`; the agent's only
  obligation is to preserve, never re-author, that field at its own final write). This means the
  observed incident described in the task record is very likely an agent's own improvised,
  undocumented direct invocation of the script (plausible once an agent reads the script's own
  usage/header comment while stuck on a repeat containment drop) rather than a sanctioned call
  path with a traceable origin — see Risks & Mitigations and Decisions below for what that implies
  for a caller-identity guard.

## Context & Scope

This is a `meta` task against this repository's own agent-orchestration system
(`agent-system/extensions/core`, deployed into `.claude/`). The task record (recorded
2026-11-28T00:09:49Z, 2 days old at run start) describes an observed defect from "a
consumer-repo batch" — an external repository's run, not reproducible or independently
re-verifiable from this repository. Per `report-format.md`'s Carried-Figure Discipline, the
specific figures in the task description ("4 of 20 phases open", "a later implementer ... ran the
same call") are carried from that record verbatim and are **not** independently re-verified here;
this research instead verified the *mechanism* that would produce exactly that failure mode
against this repository's own live `update-task-status.sh`/`skill-base.sh` source, and that
mechanism checks out exactly as described.

Scope of this research: (1) confirm why no non-finalizing `--file-scope-add` call exists for an
implement-phase task today, and whether the fix requires new write-path logic or only a
validation-gate change; (2) identify which call sites legitimately drive
`postflight:implement` to `completed`, to ground a design for refusing/flagging an
illegitimate caller of that same call.

## Findings

### Codebase Patterns

- **Validation gate is the sole blocker.** `scripts/update-task-status.sh:383-397`: a malformed
  `--file-scope-add` value is a hard validation error (never silent); a well-formed value is
  rejected unless `operation==postflight && target_status∈{research,plan,implement}`
  (line 394). This is the only place the implement-phase scope-widening call is refused.
- **`map_status()` is a closed, unconditional case statement** (`scripts/update-task-status.sh:512-562`).
  `postflight:implement` always resolves to `STATE_STATUS="completed"` (line 522); there is no
  conditional variant. `preflight:implement` always resolves to `STATE_STATUS="implementing"`
  (line 519) — the SAME value the task already holds once it is genuinely mid-implementation.
- **`state_is_noop` already exists and is reused by three sibling flags.**
  `scripts/update-task-status.sh:693-695`: `state_is_noop=true` whenever
  `current_state_status == STATE_STATUS`. `--depends-on-add`'s own validation (lines 438-454,
  706-718) and the dedicated `preflight:edge_only` pair (lines 549-557, 487-490) were built
  SPECIFICALLY to give `--depends-on-add` a no-op-replay vehicle for the one status
  (`not_started`) that had no natural no-op arm. `--file-scope-add` and `--research-questions`
  already ALSO ride this exact `state_is_noop` branch (lines 1186-1232) for every
  operation/target_status pair their OWN validation gates currently allow — the branch itself is
  generic, not scoped to any one flag.
- **The no-op write branch for `--file-scope-add` performs only the union-merge, nothing else.**
  Lines 1193-1203: on a no-op replay, the script calls `state-write.sh` with a jq filter scoped
  to `.file_scope`, emits the `[file-scope]` stderr notice (`emit_file_scope_notice`,
  lines 1123-1129) when the merge is non-trivial, and `return 0` — no `status`/`last_updated`/
  `session_id` field write (those happen only in the non-noop branch, lines 1297-1317), and
  critically no `update_plan_file()` COMPLETED stamp: `update_plan_file()` (line 1380) sets
  `plan_status="COMPLETED"` only for `operation==postflight`; a `preflight` call (no-op or not)
  always resolves to `plan_status="IMPLEMENTING"` (line 1393), which is idempotent against a plan
  file that is already stamped `[IMPLEMENTING]`.
- **PHASE 0.5/0.6 gates (deploy-staleness refusal exit 6, landing-verify refusal exit 7) are both
  scoped to `operation==postflight && target_status==implement`** (confirmed by their own
  header-comment exit-code documentation, lines 39-56, and by PHASE 4's own guard at line 1471,
  `operation == postflight && target_status == implement`). A `preflight:implement` scope-widening
  call never reaches either gate — consistent with it being a pure in-flight, non-completing call.
- **`proposed_file_scope`'s only consumer for `implement` is the task's own final completing
  write.** `context/formats/return-metadata-file.md`'s field spec (lines 663-713) states this
  explicitly: the `implement` consumer is `skill-base.sh`'s `skill_postflight_update()`, invoked
  "at implement postflight", and "No second state.json writer exists for either operation." The
  producer is `scripts/git-commit-phase.sh` itself, at containment-drop time, mid-dispatch
  (`propose_file_scope_addition()`, `scripts/git-commit-phase.sh:385-449`) — not the agent. The
  agent's documented obligation (`agents/general-implementation-agent.md:903`) is only to
  preserve this field, read-modify-write, when writing its own final `.return-meta.json` — never
  to re-author or forward it via a direct script call.
- **No agent contract or sanctioned recovery text instructs an agent to call
  `update-task-status.sh` directly.** A repository-wide grep for `update-task-status.sh` across
  every `agents/*.md` and `skills/*/SKILL.md` found exactly three literal call-site mentions:
  `agents/roadmap-agent.md` (the `edge_only`/`--depends-on-add` call, a different agent and a
  different purpose entirely), `skills/skill-reviser/SKILL.md` (a skill/lead-side plan-postflight
  call, not agent-side), and one prose mention in `agents/general-implementation-agent.md:1131`
  that only attributes ownership of the plan metadata `Status` field to `update-plan-status.sh`
  ("invoked from `update-task-status.sh postflight`") — it does not instruct the agent to invoke
  anything. `git-commit-phase.sh`'s and `git-commit-scoped.sh`'s own warning/recovery text
  (searched directly) names no `update-task-status.sh` remedy either. This grep is a single
  literal-string pattern over the full source store and should be treated as exhaustive for that
  exact string, not for every way an agent might reach the same script (e.g. via a generic
  `.claude/scripts/*.sh` reference it infers itself).
- **Every confirmed legitimate caller of the finalizing `postflight:implement` write is lead-side
  script code.** A repository-wide grep for the symbol `skill_postflight_update` (the sole
  function that ever issues `update-task-status.sh postflight ... implement`, per
  `scripts/skill-base.sh:1010-1126`) matches only: `orchestrate-cycle-postflight.sh`,
  `orchestrate-recover-outcome.sh`, `orchestrate-close-status-bind.sh`,
  `orchestrate-triage-classify.sh`, `command-gate-out.sh`, `orchestrate-predispatch-review.sh`,
  `orchestrate-stage5-postflight.sh`, `reconcile-task-status.sh`, and `skill-base.sh` itself
  (plus test files). None of these is agent-dispatched code; all run in the lead's/orchestrator's
  own turn, after a dispatched agent's Agent-tool call has already returned. This grep is a
  single exact-symbol pattern and is a reasonably complete enumeration of this one call path, but
  it cannot rule out an agent bypassing the function entirely with its own raw
  `bash .claude/scripts/update-task-status.sh postflight ...` invocation (which is exactly the
  failure mode the task record describes, and which no lint or hook currently detects —
  `scripts/lint/lint-postflight-boundary.sh` only statically greps `SKILL.md` postflight
  *sections* for prohibited patterns; it has no rule about, and cannot see into, an
  *agent's own* Bash tool calls at runtime).
- **No runtime signal currently distinguishes "the lead's own postflight call" from "an agent's
  direct Bash call" to `update-task-status.sh`.** Searched for any existing caller-identity
  mechanism in this codebase (env-var gates like `GUARD_ALLOW_HISTORY_REWRITE=1` or
  `DEPLOY_ROOT_GUARD_SELF_CORRECT=1`, hook-stdin fields like `isSidechain`, or a marker file akin
  to `.postflight-pending`'s `cc_session_id` correlation) that any script or hook uses to tell
  "lead" and "agent" Bash calls apart. None exists for this purpose today. The closest analogue,
  `subagent-postflight.sh`'s `cc_session_id` correlation (`context/patterns/postflight-control.md`),
  correlates *markers across concurrent sessions*, not *caller identity within one call* — it is
  not reusable for this without modification, and even its own doc notes a session can hold
  "two markers simultaneously" it cannot disambiguate.

## Recommendations

- **Add `preflight:implement` to the `--file-scope-add` allow-list** at
  `scripts/update-task-status.sh:394` (and update that flag's header-comment documentation,
  lines 66-102, to add this as a fourth, NO-STATUS-TRANSITION consumer point). This is the
  requested "scope-widening invocation that performs no status transition and is usable while a
  task is in flight": `bash .claude/scripts/update-task-status.sh preflight <N> implement
  <session_id> --file-scope-add='[...]'`, called while the task is already `implementing`,
  resolves `state_is_noop=true` and performs only the `file_scope` union-merge — confirmed by
  the write-path trace above. No change to `map_status()`, `state_is_noop`, or the no-op write
  branch is required; this is a one-line (plus doc) change to the existing allow-list check.
  Calling it on a task that is NOT yet `implementing` performs the ordinary real
  `preflight:implement` transition with `file_scope` set atomically in the same write — a
  strict improvement over today's separate calls, not a new hazard.
- **Retarget the `implement`-path `proposed_file_scope` consumer earlier.** Once the call above
  exists, `scripts/git-commit-phase.sh`'s own containment-drop path
  (`propose_file_scope_addition()`) is the natural place to ALSO invoke the new no-op call
  immediately at drop time (mid-dispatch), rather than only depositing to `.return-meta.json` for
  a same-task final-postflight pickup that, per the Findings above, may be phases or whole
  dispatches away. This is the actual fix for "so git-commit-scoped.sh's containment check will
  stage it" in the task description — depositing to `proposed_file_scope` alone never re-admits
  a file into THIS phase's own commit; only a file_scope write before the NEXT commit attempt
  does. This is a design decision for the planning phase, not performed here: it changes
  `git-commit-phase.sh`'s own behavior (today file-write-only) to also shell out to
  `update-task-status.sh`, which needs its own containment/idempotency/failure-mode review.
- **Update `agents/general-implementation-agent.md`'s contract** to name the new
  `preflight:implement --file-scope-add` call explicitly as the sanctioned way to request a
  mid-dispatch scope widening (whether called directly by the agent, by
  `git-commit-phase.sh` on the agent's behalf per the recommendation above, or both), closing the
  gap that currently leaves an agent with no documented remedy and only the finalizing
  `postflight:implement` call to reach for by reading the script's own header.
- **For the refusal/defect-recording half, prefer an explicit cooperative signal over any form of
  implicit process/session detection**, since Findings established no such signal exists today.
  Concretely: have `skill-base.sh`'s `skill_postflight_update()` (and no other call site, since
  it is the sole function that ever issues the finalizing call) export a fixed, narrowly-named
  environment variable (e.g. `UPDATE_TASK_STATUS_LEAD_CALL=1`) immediately before its
  `postflight ... implement` invocation at `scripts/skill-base.sh:1124`. `update-task-status.sh`
  then checks for this variable specifically on `operation==postflight &&
  target_status==implement` (never on the new `preflight:implement` scope-widening pair, which
  must stay callable by anyone) and, when absent, either refuses (new distinct exit code, per
  this script's own existing convention of one code per refusal class) or proceeds while calling
  `scripts/system-defect-record.sh` non-blockingly — the task description explicitly leaves this
  choice open ("refuse (or be ignored with a recorded defect)"). This is a new mechanism for
  this script (no existing precedent inside `update-task-status.sh` itself), though the
  env-var-gated-behavior shape has a direct precedent elsewhere in this codebase
  (`DEPLOY_ROOT_GUARD_SELF_CORRECT=1`, `GUARD_ALLOW_HISTORY_REWRITE=1`) for a planner to point to.
  Scoping it to the fixed env var (not to `orchestrator_mode`, which is a dispatch-prompt-level
  concept the script has no way to read) also covers the non-orchestrator path for free, since
  every confirmed legitimate caller funnels through the same one function regardless of mode.

## Decisions

- Treat the scope-widening fix (Recommendation 1) as the minimal, low-risk, immediately
  actionable half of this task: it is a validation-gate change over already-proven write-path
  logic, with a direct structural precedent (`edge_only`/`--depends-on-add`).
- Treat the caller-identity refusal/defect-recording fix (Recommendation 4) as needing a planning
  decision on exact mechanism (env-var name, refuse-vs-record-defect default, new exit code
  value) before implementation, since no existing mechanical signal or precedent inside
  `update-task-status.sh` itself resolves this automatically, and a wrong choice here (e.g. an
  overly strict refusal with no override) risks breaking a legitimate manual/test invocation that
  does not go through `skill_postflight_update()`.
- Did not implement `git-commit-phase.sh`'s own call-site wiring (Recommendation 2) in this
  research pass — it is a behavior change to a script whose current contract is file-write-only,
  and belongs in the plan/implementation phase with its own review of containment, idempotency,
  and failure-mode implications, not asserted here as already-safe.

## Risks & Mitigations

- **Risk**: widening `preflight:implement` to accept `--file-scope-add` could be misread as
  licensing an implementer to ALSO start treating `preflight:implement` as a scope-widening
  shortcut for other purposes (e.g. silently re-stamping `last_updated`/`session_id` on a no-op
  replay has no such risk today, since the no-op branch at lines 1193-1203 writes neither field —
  confirmed above — but a future edit to that branch could reintroduce one). *Mitigation*:
  the recommended header-comment update should state explicitly, alongside the existing
  `edge_only` precedent's own framing, that this pair is additive-only and carries none of the
  real transition's status/plan/gate side effects when it is a no-op replay.
- **Risk**: the observed incident's precise origin (an agent's direct Bash call) is inferred,
  not confirmed by any log or artifact available to this research pass — the task record is an
  external-repo observation, 2 days old, not independently re-verified (per the Carried-Figure
  Discipline note in Context & Scope). *Mitigation*: Recommendation 4's env-var-gated design does
  not depend on that provenance being exactly right — it closes the gap for ANY direct caller of
  the finalizing write, regardless of how it got there, including the one documented path this
  research found with certainty (none) and any undocumented one (the inferred path).
- **Risk**: an env-var-gated refusal (Recommendation 4) could silently break a legitimate
  standalone/manual invocation of `update-task-status.sh postflight ... implement` outside the
  orchestrator (e.g. direct operator use, or a test harness) if the default is hard refusal with
  no override. *Mitigation*: this is exactly why Decisions above defers the refuse-vs-defect
  choice to planning; a record-defect-and-proceed default is the safer starting point precisely
  because it cannot regress an existing legitimate path, at the cost of not preventing the
  original incident outright — a planning-time tradeoff, not resolved here.

## Context Extension Recommendations

- **Topic**: mid-dispatch `file_scope` widening (the `preflight:implement --file-scope-add`
  pair, once added).
- **Gap**: `context/formats/return-metadata-file.md`'s `proposed_file_scope` spec documents only
  the end-of-task consumer; it does not yet document a mid-dispatch consumer because none exists
  yet. `context/standards/git-staging-scope.md`'s Containment Self-Check narrative likewise
  documents only the deposit side, not any mid-dispatch resolution.
- **Recommendation**: once Recommendations 1-2 are implemented, update both files' own
  `proposed_file_scope` narratives to describe the new mid-dispatch consumer point alongside the
  existing end-of-task one, so a future reader does not re-derive "No second state.json writer
  exists for either operation" as still true after this task lands.

## Appendix

- Search queries/commands used: `grep -n "file-scope-add\|file_scope\|map_status\|postflight)"
  scripts/update-task-status.sh`; full reads of `scripts/update-task-status.sh` lines 1-230,
  375-509, 505-563, 1131-1470; `grep -n "skill_postflight_update"` repo-wide;
  `grep -n "proposed_file_scope|Containment|file-scope-add|file_scope"
  scripts/git-commit-phase.sh`; `grep -n "### proposed_file_scope" -A 40
  context/formats/return-metadata-file.md`; `grep -n "update-task-status.sh postflight|preflight"
  agents/*.md skills/*/SKILL.md`; `grep -n "isSidechain|is_sidechain"` repo-wide (no hits);
  `grep -n "INTERNAL_CALL|_CALLER_|CALLER_TOKEN"` repo-wide (no hits).
- References: `agent-system/extensions/core/scripts/update-task-status.sh`,
  `agent-system/extensions/core/scripts/skill-base.sh`,
  `agent-system/extensions/core/scripts/git-commit-phase.sh`,
  `agent-system/extensions/core/agents/general-implementation-agent.md`,
  `agent-system/extensions/core/context/standards/git-staging-scope.md`,
  `agent-system/extensions/core/context/formats/return-metadata-file.md`,
  `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md`,
  `agent-system/extensions/core/context/patterns/postflight-control.md`.
