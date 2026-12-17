# Research Report: Task #871

**Task**: 871 - Never bill for an idle or ownerless rented machine: a standing sweep that fetches and destroys, and a cost limit that holds during a run
**Started**: 2026-12-17T00:46:00Z
**Completed**: 2026-12-17T02:30:00Z
**Effort**: 4 days
**Dependencies**: Task 870 (landed; see below)
**Sources/Inputs**: Codebase (`agent-system/extensions/solver/**`), the two evidence files named in the task description, `specs/state.json`/`TODO.md`, WebSearch (Hetzner Cloud official billing/API docs)
**Artifacts**: This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Evidence confirmed at HEAD, not stale.** `offload-policy.json`'s `ceiling_usd` is `5.00` —
  matching the task's "$5.00 ceiling" claim exactly — and direct reads of
  `solver-offload-run.sh`/`offload-authorization.md` confirm no code anywhere compares a running
  cost against `ceiling_usd`; the only code-level ceiling check in the whole transport is
  `campaign_ceiling_usd`, checked once, pre-rental. The task's "checked only before a rental and
  never during one" claim is literally true of `campaign_ceiling_usd` and not even true of
  `ceiling_usd`, which no code reads at all today (the comparison against it is purely an
  agent's own dispatch-text judgment call per `offload-authorization.md`'s Authorization Ladder).
- **Task 870 (landed just before this dispatch) supplies real prerequisites**, not just adjacent
  work: `host_ip`/`build_dispatched_at` run-record fields, the shared remote seam
  (`lib/solver-offload-remote-lib.sh`), per-batch `lake cache stage`, `reap --fetch`, and the
  bounded destroy retry in `dispose_owned_by_label`. 870's own Follow-ups section names "a
  standing orphan sweep" as deliberate out-of-scope work this task now picks up, explicitly
  citing Phases 1-2 as its prerequisites.
- **A concrete, verified defect matches work item (5) exactly.** `runstate_list_open()` (the
  function `solver-offload-reap.sh` enumerates open runs from) filters only on `closed_at ==
  null` and has no `candidate` exclusion; `record-candidate` writes its record into the SAME
  run-state root directory with `closed_at: null`. A candidate record is therefore currently
  enumerated as "open" by both a bare `reap` and `reap --all`, has no `.label` field, and so
  trips `reap_one_run`'s "no label recorded... skipping" `[WARN]` path and increments
  `UNDESTROYED` — the opposite of "skip them without a warning."
- **"The ceiling during a run" (item 2) needs new plumbing, not a bug fix.** `solver-offload-run.sh`
  accepts no `--offload-ceiling`/`--ceiling-usd` flag at all; that flag today is rendered only
  into dispatch *text* by `orchestrate-build-dispatch.sh`, never passed to the script that
  actually spends money. `cost_billed_hours()` (already in `solver-offload-cost-lib.sh`) is the
  exact primitive needed to decide "would the next poll tick cross a new billed hour," so the
  arithmetic exists; the call site inside the build-poll loop does not.
- **Hetzner's own documentation settles item (3)'s factual question**: a stopped (powered-off)
  Cloud server keeps billing until it is deleted; only deletion stops the charge. A remote
  shutdown timer saves nothing, confirming the task description's own suspicion. Hetzner API
  tokens are project-scoped (Read, or Read+Write to every resource in the project) with no
  per-server restriction, which sharpens — but does not resolve — the "narrowly scoped token on
  the machine" choice the task asks to be put to the owner as a question.
- **A notification precedent already exists and is directly reusable**: `claude-refresh.sh`'s
  `notify-send` pattern (capability probes that degrade to log-only, `-a <app> -u <urgency> -t
  <timeout>`) is a fire-and-forget shape, simpler than that script's own interactive
  detached-`systemd-run`-plus-`--wait` dance (which is for an actionable prompt, not needed here).
- **No liveness/heartbeat concept exists anywhere in this transport today** — confirmed by the
  design doc's own words ("No ownership or liveness concept exists today to repurpose for a live
  attach/detach lease"). The research below argues the planned work does not need to invent one:
  the per-run ceiling backstop already bounds the cost of a driver that died mid-build without
  producing the remote sentinel, so the three-state rule in the task description can be
  implemented from the remote sentinel plus the record's own ceiling/cost fields alone — see
  Findings and Recommendations below for the reasoning and its one residual race-condition risk.
- **A stale, no-longer-accurate phrase sits inside the sweep's own file scope.**
  `solver-offload-ledger.sh:370`'s refusal message still says "...or announce a local fallback,"
  contradicting the current Authorization Ladder (`offload-authorization.md`'s own "The Guard"
  section and its ladder text), which removed the local-fallback arm entirely: an agent now
  parks a blocking `user_decision` or leaves the solve owed, never a local fallback. Since
  `solver-offload-ledger.sh` is already in this task's `file_scope`, this is a one-line fix this
  task's own plan should pick up rather than leave for a future accidental re-read.

## Context & Scope

This task bounds what a rented machine can cost when nobody is actively watching it, via two
largely independent mechanisms sharing some file territory:

1. A standing sweep (systemd user timer) that reconciles every open run record against the
   provider/remote machine's own state and takes a ruled action.
2. An in-run cost ceiling, enforced by both the driver (`solver-offload-run.sh`) and the sweep,
   that stops a run before it crosses into a new billed hour past its ceiling.

Plus three smaller, more self-contained requirements: a provider-documentation-grounded answer
to whether a shutdown-while-laptop-is-off strategy saves anything (it does not); a desktop
notification on three named sweep outcomes; and a fix so candidate (never-rented) records are
never mistaken for open runs by the sweep or `reap --all`.

`file_scope` for this task (from `specs/state.json`) is:
`solver-offload-reap.sh`, `solver-offload-ledger.sh`, `solver-offload-run.sh`, `tests/`,
`cloud-offload.md`, `offload-authorization.md`, `offload-policy.json`, `manifest.json` — all
under `agent-system/extensions/solver/`, the source store this task's edits must land in (never
the deployed `.claude/**` mirror), redeployed via `deploy-headless.sh` to this repository and to
`/home/benjamin/Projects/Sapience/sapience-hackathon`.

**Mid-batch concurrency note.** While this research round ran, another session landed "The
Guard" (`hooks/guard-local-solve.sh`, `hooks/solve-local-grant.sh`,
`scripts/lib/local-solve-detect.py`, `settings-hooks.json`) and removed the local-fallback arm
from the Authorization Ladder. Both files this task's `file_scope` shares with that change
(`manifest.json`, `offload-authorization.md`) were re-read at current HEAD for this report (see
Findings below); the Guard itself operates on local tool calls only and has no interaction with
the sweep or the driver's remote lifecycle management, since neither issues a local solve. Task
860 (`offload_first_batch_spend_gate`) and task 872 (`offload_batch_memory_and_time_limits`,
dependent on this task) also share `offload-authorization.md`/`run.sh`/`cloud-offload.md` — noted
for the plan phase's own coordination, not resolved here.

## Findings

### Codebase Patterns

**The ceiling is checked nowhere in code except `campaign_ceiling_usd`, and that check is
pre-rental only.** `solver_offload_ceiling_usd()` (`scripts/lib/solver-offload-policy-lib.sh`) is
a pure reader with exactly one caller family today — none inside `solver-offload-run.sh`. A
`grep` for `ceiling`/`CEILING` across `solver-offload-run.sh` turns up only
`campaign_ceiling_check()`, called once from the `preflight` step
(`solver-offload-run.sh:592`), which in turn calls `solver-offload-ledger.sh check-campaign` —
itself documented as covering the *cumulative*, cross-run ceiling, never the per-run one. Per
`offload-authorization.md`'s own text: "The per-run comparison is the agent's own, made from its
dispatch text: no code compares an estimate against `ceiling_usd`." This task's item (2) is
therefore introducing a genuinely new code path, not repairing a broken one — and the
`--offload-ceiling` per-invocation override is, today, plumbed only as far as
`orchestrate-build-dispatch.sh`'s dispatch-text rendering; `solver-offload-run.sh`'s own `--help`
lists no such flag at all.

**`cost_billed_hours(wall_seconds)` is the exact primitive this needs.** It rounds up to the next
whole hour (`(wall_seconds + 3599) / 3600`), matching the hourly-postpaid billing model
(`offload-pricing.md`'s "Billing Model" section: "Hourly postpaid, stopping on delete"). A
mid-build poll that computes `cost_billed_hours(now - build_dispatched_at) * hourly_usd` against
the ceiling, checked on every poll tick (the build step already polls the remote sentinel in a
loop — `solver-offload-run.sh:1027`, "Bounded local poll for the remote sentinel"), can decide
"would the NEXT whole hour boundary put this run over its ceiling" without any new cost
arithmetic — only a new call site and a stop/fetch/destroy action wired to it.

**Task 870 supplies the concrete building blocks this task's own DONE WHEN criteria assume
exist**, confirmed by direct reads rather than taken from its summary alone:
- `solver-offload-reap.sh --fetch <run_id> --package <root_pkg>` already implements exactly the
  "stop (its own sense: destroy nothing on a fetch failure), fetch what is staged, then destroy"
  ordering invariant this task's item (1) and (2) both need, reusing the existing remote-guard /
  transfer / local-marker-check / `lake cache unstage` / `dispose_owned_by_label` sequence.
  `_fetch_resolve_host()`'s three-rung host resolution (the record's own `host_ip` first, no live
  call; then a known server id via `provider_wait_ready`; then the label-scoped listing) is
  reusable as-is for a sweep that needs to reach a run's machine without re-deriving an address.
- Per-batch `lake cache stage` (folded into one growing `outputs.jsonl` manifest, landed in
  response to 870's F2) is what makes a `--fetch` on a still-building, over-ceiling run bring
  home something non-empty rather than fetching an empty staging directory — the exact
  interaction the evidence base's own draft (F1/F2) called out as load-bearing.
- `dispose_owned_by_label`'s bounded destroy retry (`SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS`/
  `..._SLEEP_SECONDS`, landed by 870) is the one destroy path every teardown site (including any
  new sweep) already shares — this task should call it, never build a second disposal path.

**A verified defect confirms work item (5) precisely**: `runstate_list_open()`
(`scripts/lib/solver-offload-runstate-lib.sh:434`) iterates every directory under the run-state
root and lists a run_id whenever `closed_at == "null"`, with no check of a `candidate` field.
`cmd_record_candidate()` (`solver-offload-ledger.sh:181`) writes its record into
`"$(_runstate_root)/${candidate_id}"` — the SAME root `runstate_list_open` scans — with
`candidate: true`, `opened_at: null`, `closed_at: null`, and critically **no `label` field at
all**. Tracing the consequence into `solver-offload-reap.sh`'s own `reap_one_run()`: it calls
`runstate_get_label "$run_id"`, which returns empty for a candidate record (the field is simply
absent, not null-valued), triggering the `[WARN] run '${run_id}': no label recorded -- cannot
resolve owned resources, skipping (record left open for manual inspection)` branch and
incrementing `UNDESTROYED` — so today, a candidate record makes a bare `reap` or `reap --all`
print a confusing warning and inflates the "left undestroyed" count (and, under `--dry-run`,
contributes to a nonzero exit) for a record that was never a rental at all. The fix is a single
additional filter (skip `candidate: true` records) at the one place both `runstate_list_open`
(feeding the ordinary reap enumeration) and any new sweep enumeration would need it.

**No liveness/heartbeat concept exists anywhere in this transport**, confirmed in the design
doc's own words (`cloud-offload.md`'s "Lifetime and Disposal-Owner Specification": "No ownership
or liveness concept exists today to repurpose for a live attach/detach lease"), and confirmed by
grep: no `driver_pid`, no heartbeat field, no remote PID file for the detached build process
(`solver-offload-run.sh:1026` launches it as `setsid nohup bash -c '...; echo $? > SENTINEL' ...
&` — a background job with no PID ever recorded anywhere). The hand-written rescue script used to
diagnose the evidence run (`poll.sh`) checked `kill -0 "$(cat "$E/pid")"` against a PID it had
itself written to a sidecar file outside the run-state system at launch time — a pattern that
does not transfer to a systemd-timer sweep, because the sweep did not launch the driver and the
driver may be a Claude agent session rather than a tracked shell PID. See Recommendations for why
the task's own three-state rule can likely be built without inventing a durable liveness signal
at all.

### Generated/Derived Companion Surfaces

None identified. The source-store/deploy-boundary mandate in this task's own description names
`deploy-headless.sh` as the redeploy step (to this repository and to
`/home/benjamin/Projects/Sapience/sapience-hackathon`), which is a deploy of the whole
`agent-system/extensions/**` tree to `.claude/**`, not a per-file generator with a hand-authored
sub-region. `manifest.json`'s `provides.scripts`/`provides.tests` arrays are themselves
hand-authored (confirmed by direct read: a plain JSON array of filenames, not derived from
scanning the directory), so a new sweep script and its test file need an explicit new entry in
each array — this is an edit this task's plan must make, not a regeneration any tool performs
automatically.

### External Resources

**Hetzner Cloud billing: a stopped server keeps billing; only deletion stops it.** Per Hetzner's
own support/billing documentation (`docs.hetzner.com/cloud/billing/faq/` and the general billing
pages), a Cloud server is billed for as long as the server object exists, including while powered
off — powering off does not stop the charge, and the server must be deleted to stop billing.
Partial hours round up (matching `cost_billed_hours`'s own rounding). This directly answers the
task's item (3) factual question: a remote shutdown timer, armed on the rented machine itself,
saves nothing, exactly as the task description already suspected ("If it is, a shutdown timer on
the remote saves nothing").

**Hetzner API tokens are project-scoped, not resource-scoped.** Per Hetzner's own API
documentation and corroborating third-party guides, a token carries exactly one of two
permissions (Read, or Read+Write) and is bound to one Hetzner Cloud Project; there is no
fine-grained, per-server restriction. A "narrowly scoped token on a rented machine," per the
task's item (3), can therefore be scoped no finer than "Read+Write within whichever project this
extension's rentals use" — a token placed on one rented machine, if that project ever holds a
second concurrent rental (the cross-task advisory in `offload-authorization.md` names this as a
live possibility, not hypothetical), could delete a sibling rental it has no business touching.
This sharpens the choice the task asks to put to the owner rather than resolving it: see
Recommendations.

**Desktop notification precedent**: `agent-system/extensions/core/scripts/claude-refresh.sh`
already implements exactly the degrade-gracefully pattern item (4) needs — `have_notify_send()`
(`command -v notify-send`), paired with a plain, non-blocking call shaped
`notify-send -a <app-name> -u <urgency> -t <timeout_ms> "<title>" "<body>"`, logging to stderr
and returning success when the binary is absent rather than failing the caller. That same file's
interactive variant (detached `systemd-run --user` unit wrapping `notify-send ... --wait -A
default=<action>`) is for a notification the user must act on (kill or keep an idle process) and
is heavier machinery than item (4) needs — the sweep's three required notifications (destroyed,
left up, fetch failed) are all pure announcements, not action prompts, so the plain fire-and-forget
form is the right fit.

**`install-systemd-timer.sh` (`agent-system/extensions/core/scripts/`) is a real, working
precedent for "the timer's install, status and removal"** named in this task's DONE WHEN: a
user-level (not system-level — this environment categorically denies `sudo`) systemd timer with
`--uninstall`/`--status` flags, a generated `.service` + `.timer` pair under
`~/.config/systemd/user/`, and `systemctl --user` as the only privilege boundary it crosses. It
installs an HOURLY timer for an unrelated purpose (orphaned Claude process cleanup); the shape
(service+timer pair, install/status/uninstall CLI, `systemctl --user daemon-reload` after
writing) transfers directly to a new sweep timer, with its own schedule interval chosen in the
plan phase.

## Recommendations

1. **Fix the candidate-record enumeration bug first, independent of everything else.** Add a
   `candidate` exclusion to `runstate_list_open()` (or to the one call site that currently feeds
   both the ordinary `reap` enumeration and any new sweep enumeration) so a candidate record is
   never surfaced as an open run. This is a small, self-contained, low-risk fix with its own
   verifiable before/after (an existing candidate record tripping the `[WARN]`/`UNDESTROYED`
   path today, not tripping it after).
2. **Build the sweep's three-state rule from the remote sentinel plus the record's own
   ceiling/cost fields — do not build a new liveness/heartbeat mechanism to get there.** The
   per-run ceiling already bounds the cost of a driver that died mid-build without ever producing
   `/root/offload-build.done`: such a run either eventually produces the sentinel (treat as
   "build ended, reclaim") or never does, in which case its billed-hour cost keeps climbing until
   it crosses the ceiling and the over-ceiling rule reclaims it anyway — bounded, by
   construction, at the ceiling rather than at the 16-hour/$7.09 figure the evidence run actually
   reached. This reframing turns the task's three named states into two checks the sweep can run
   purely from existing primitives: (a) is `/root/offload-build.done` present on the remote (or,
   for a run with no `host_ip` yet, is it resolvable at all) — if present, fetch+destroy
   regardless of cost; (b) if absent, is the record's billed-hours-so-far times its shape's
   hourly rate over its ceiling (`ceiling_usd`, or a per-invocation override recorded on the
   record if this task threads one through) — if so, stop the remote build process, fetch what
   is staged, then destroy; otherwise report and leave alone. Recommend this exact reframing be
   confirmed (or revised) in the plan phase rather than re-litigated there from scratch.
3. **One residual race the plan must address explicitly, not silently inherit**: a sweep that
   fetches+destroys the moment it sees the build-done sentinel could race a live driver that is
   itself between "build ended" and "already destroyed" (the ordinary happy-path window). The
   existing primitives are idempotent against a resource already gone (`dispose_owned_by_label`'s
   "nothing found... already clear" path, confirmed by direct read), which bounds the damage to
   "the sweep's fetch and the driver's own fetch both ran," not to a corrupted destroy — but a
   concurrent `rsync`/`lake cache unstage` from both the sweep and a live driver against the SAME
   staging directory and the SAME local unstage lock file has not been checked and should be, in
   the plan or in its own test, before this ships.
4. **Thread `--offload-ceiling` (or an equivalent) into `solver-offload-run.sh` itself, not only
   into dispatch text.** Today the flag only ever reaches an agent as words in its dispatch; the
   driver-side half of item (2) requires the run script to actually receive and act on a ceiling
   value (reading `offload-policy.json`'s `ceiling_usd` by default, overridable by a new CLI
   flag), persisting whichever value was in force onto the run record so a stop/fetch/destroy
   decision made later by the sweep uses the SAME ceiling the driver itself was bound by.
5. **Treat the shutdown-timer-vs-token choice as a blocking `user_decision`, exactly as the task
   asks.** The factual question (does a stopped server still bill) is now settled — yes — so the
   two live choices are: accept the gap (no backstop when the laptop is off/asleep), or place a
   project-scoped Read+Write token on the rented machine, accepting that such a token could also
   delete any OTHER rental sharing the same Hetzner project in that window. Neither choice is an
   implementation detail an agent should pick unilaterally; park it with the exact tradeoff named
   above rather than defaulting to either.
6. **Fix the stale "local fallback" phrase in `solver-offload-ledger.sh:370`** while this task is
   already editing that file: replace "...then return a blocking user_decision or announce a
   local fallback" with language matching the current Authorization Ladder's two outcomes (park
   with a blocking `user_decision`, or leave the solve owed) — a one-line, zero-risk correction
   this task's own file_scope already covers.
7. **Register the new sweep script (and its test file) in `manifest.json`'s `provides.scripts`
   array explicitly** — confirmed by direct read that this array is hand-authored, not derived —
   and document install/status/removal in `cloud-offload.md` alongside the existing
   `install-systemd-timer.sh` precedent reference already named in the task description.

## Risks & Mitigations

- **Risk**: the sweep and the driver both try to act on the same run at the same moment (the
  race noted in Recommendation 3). **Mitigation**: lean on the existing idempotent-destroy
  primitive and the existing per-run flock-protected unstage lock; add an explicit stub-provider
  test exercising "sweep sees build-done while a live driver is mid-fetch" before shipping the
  destroying action, per the task's own "destroying action is switched on only after the owner
  has confirmed it" gate.
- **Risk**: a narrowly-scoped-as-possible token placed on a rented machine is still project-wide,
  not server-specific, so a compromised or buggy remote script could delete a concurrent sibling
  rental. **Mitigation**: surface this explicitly in the `user_decision` (Recommendation 5) rather
  than let the plan phase choose quietly; consider recommending a dedicated, offload-only Hetzner
  project (isolating the blast radius to offload rentals only) as part of that question, since
  this was not the task's own ask but emerged from the token-scoping research above.
  Verification note: this dedicated-project framing is a researched observation, not confirmed
  against the account's own current project layout — the plan phase should check whether the
  offload rentals already use a dedicated project before relying on this mitigation.
- **Risk**: the in-run ceiling check and the sweep's mirror of the same check could disagree if
  `--offload-ceiling` is not durably recorded on the run record (Recommendation 4's "persisting
  whichever value was in force"). **Mitigation**: make the ceiling-in-force a written run-record
  field (parallel to `host_ip`/`build_dispatched_at`'s own precedent from task 870), read by both
  the driver's own poll loop and the sweep, rather than each re-deriving it independently from
  the policy file (which could change between the run's start and the sweep's later pass).

## Context Extension Recommendations

- **Topic**: standing-sweep liveness model
- **Gap**: `cloud-offload.md` documents the absence of a liveness concept but, prior to this
  task, names no replacement model. Once the plan phase settles Recommendation 2's reframing (or
  a revision of it), `cloud-offload.md` should gain a named subsection (parallel to its existing
  "Lifetime and Disposal-Owner Specification") describing exactly how the sweep decides each of
  its three ruled states, so a future reader does not have to re-derive the reasoning in this
  report from the primitives alone.

## Appendix

- Search queries used: `grep -n "ceiling" ...`, `grep -n "candidate" ...`, `grep -n
  "driver_pid|host_ip|offload-build.done|..."`, WebSearch "Hetzner Cloud stopped server still
  billed documentation", WebSearch "Hetzner Cloud API token scope per project read-write only
  one server self-destroy".
- Files read in full or in substantial part: `solver-offload-run.sh`, `solver-offload-reap.sh`,
  `solver-offload-ledger.sh`, `lib/solver-offload-policy-lib.sh`, `lib/solver-offload-cost-lib.sh`,
  `lib/solver-offload-runstate-lib.sh`, `lib/solver-offload-provider.sh`,
  `lib/solver-offload-dispose-lib.sh` (partial), `hooks/guard-local-solve.sh`,
  `offload-authorization.md`, `offload-pricing.md`, `cloud-offload.md` (partial, targeted
  sections), `offload-policy.json`, `manifest.json`, task 870's own summary artifact, and both
  evidence files named in the task description
  (`offload-observations.md`, `solver-offload-resilience-draft.md`).
- External sources: `docs.hetzner.com/cloud/billing/faq/`,
  `docs.hetzner.com/general/billing-and-account-management/billing-at-hetzner/billing-system-hetzner/`,
  `docs.hetzner.com/cloud/api/getting-started/generating-api-token`.
