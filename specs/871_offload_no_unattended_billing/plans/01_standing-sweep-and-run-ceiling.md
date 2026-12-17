# Implementation Plan: Task #871

- **Task**: 871 - Never bill for an idle or ownerless rented machine: a standing sweep that fetches and destroys, and a cost limit that holds during a run
- **Status**: [IMPLEMENTING]
- **Effort**: 15 hours
- **Dependencies**: 870 (landed; `host_ip`/`build_dispatched_at` run-record fields, `reap --fetch`, the shared remote seam, bounded destroy retry)
- **Research Inputs**: specs/871_offload_no_unattended_billing/reports/01_standing-sweep-and-run-ceiling.md
- **Artifacts**: plans/01_standing-sweep-and-run-ceiling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: `6cfa243d3`

## Overview

Bound what a rented machine can cost when nobody is watching it, by adding the two checks that
do not exist today: a standing sweep on the operator's machine that reconciles every open run
record against the remote machine's own state and takes a ruled action, and an in-run cost
ceiling that both the driver and the sweep compute and act on before the next billed hour
starts. The work lands in five dependency-ordered pieces: the durable record and policy fields
both mechanisms read, a notification helper, the driver-side ceiling, the sweep itself, and the
systemd user timer that runs it — then documents the model and the honestly-stated gap it does
not close.

The destroying action ships switched OFF. It is enabled by a policy-file field the owner edits,
never by a CLI flag an agent can pass.

### Research Integration

The research report settled four things this plan builds on directly, each re-verified at
`6cfa243d3` (see Premise Re-Validation below): no code anywhere compares a running cost against
`ceiling_usd`; `cost_billed_hours()` is the exact arithmetic primitive the in-run check needs;
`reap --fetch` already implements the fetch-then-destroy ordering invariant through the single
disposal authority; and a candidate record is enumerated as an open run today.

The report's Recommendation 2 reframing — build the sweep's ruled states from the remote
sentinel plus the record's own fields, never from a new liveness/heartbeat mechanism or from
age — is **confirmed and adopted**, with one amendment the report did not reach: the sweep needs
a fourth state for a run whose address it cannot resolve, because `reap --fetch` refuses to
resolve a host through a provider listing cheaply enough for a per-pass sweep and deliberately
destroys nothing on a fetch failure. Phase 4 rules that state explicitly rather than letting it
fall through either of the three.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied with this dispatch; `specs/ROADMAP.md` was not consulted and no
roadmap phases are included.

## Premise Re-Validation

Every trigger-class line the dispatch extracted from the task description was checked against
live code at `6cfa243d3`. Results, stated even where they only confirm the description:

1. **"every path below is under `agent-system/extensions/` in this repository, never a deployed
   `.claude/**` tree"** — CONFIRMED. `.claude-extensions.json` is present at the project root and
   the solver extension's source store resolves to
   `agent-system/extensions/solver/`. Every path in this plan is a source-store path.
2. **"the run passed the $5.00 ceiling without anything noticing. The ceiling is checked only
   before a rental and never during one"** — CONFIRMED, and sharper than stated.
   `offload-policy.json` carries `ceiling_usd: 5.00`. A grep for `ceiling` across
   `solver-offload-run.sh` returns only `campaign_ceiling_check()`, called once from the
   `preflight` step (line 592). `ceiling_usd` itself is read by **no code at all** — only by an
   agent's own judgment, exactly as `offload-authorization.md` states. The description's claim is
   therefore true of `campaign_ceiling_usd` and understated for `ceiling_usd`.
3. **"a shutdown timer on the remote saves nothing"** — CONFIRMED from the provider's own
   documentation during the research round: a Hetzner Cloud server bills for as long as the
   server object exists, including while powered off; only deletion stops the charge. Hetzner API
   tokens carry one of two permissions (Read, or Read+Write) scoped to one Cloud Project, with no
   per-server restriction.
4. **"the sweep and `reap --all` skip them without a warning"** (candidate records) — CONFIRMED
   as a defect, with one correction to the research report's own account of it.
   `runstate_list_open()` (`scripts/lib/solver-offload-runstate-lib.sh:434`) filters on
   `closed_at == null` only, with no `candidate` check; `cmd_record_candidate()`
   (`scripts/solver-offload-ledger.sh:181`) writes into the same run-state root with
   `candidate: true`, `closed_at: null`, and **no `label` and no `owner` field**. The report says
   a bare `reap` trips `reap_one_run`'s `[WARN] no label recorded` path; it does not. A bare
   `reap` filters by owner first (`solver-offload-reap.sh:482`), so an owner-less candidate lands
   in the "open run records not owned by this caller" report instead. `reap --all` and an
   explicit `reap <candidate_id>` DO reach `reap_one_run`, trip the `[WARN]` branch, and
   increment `UNDESTROYED` — under `--dry-run` that contributes to a non-zero exit. The
   description's wording (`reap --all`) is accurate; the report's generalization to a bare reap
   is not.
   Corollary verified: core's `offload-run-probe-lib.sh:181` also consumes `runstate_list_open`,
   but filters by owner-identity match, and a candidate record carries no owner — so that
   consumer is already unaffected and needs no edit.
5. **"tests with a stub provider show each state taking its ruled action"** (DONE WHEN) —
   the machinery exists: `SOLVER_OFFLOAD_PROVIDER` swaps the adapter for a stub,
   `SOLVER_OFFLOAD_REMOTE_DRY_RUN=1` stubs the remote seam, `SOLVER_OFFLOAD_POLICY_FILE`
   overrides the policy path for fixtures, and `XDG_STATE_HOME` relocates the run-state root.
   All four are already used by the existing suites.
6. **Task 870's reshaping** — CONFIRMED by direct read, not from 870's summary:
   `scripts/lib/solver-offload-remote-lib.sh` exists (49 lines, three functions);
   `reap --fetch <run_id> --package <root_pkg>` exists with the full
   guard/transfer/marker/unstage/dispose ordering; `_fetch_resolve_host`'s three rungs exist;
   `dispose_owned_by_label`'s bounded destroy retry exists
   (`SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS`, default 3); `host_ip` and `build_dispatched_at` are
   initialized null by `runstate_open` with their own setters.
7. **"The Guard" and the removed local-fallback arm** — CONFIRMED present at HEAD
   (`offload-authorization.md`'s `## The Guard` section, lines 79-115; the ladder's two outcomes
   are park-with-`user_decision` or leave-the-solve-owed, with no local-fallback arm). This plan
   preserves both. The one stale contradiction is a single message string at
   `scripts/solver-offload-ledger.sh:370`, fixed in Phase 1.

**Two load-bearing gaps the research report did not reach**, both verified here and both
designed around in this plan:

- **`reap --fetch` requires `--package <root_pkg>`, and the run record persists no package
  name.** `runstate_open` writes `run_id/label/provider/server_type/location/target_repo/target/
  targets/owner/opened_at/last_updated/phase_reached/closed_at/resources/steps/host_ip/
  build_dispatched_at` — no package field anywhere, and the reaper's own `--fetch` header says so
  explicitly ("the run record persists no package name... so this mode asks for it explicitly").
  An unattended sweep has no one to ask. Phase 1 adds `root_package` to the record; Phase 3
  stamps it.
- **`cloud-offload.md`'s Lifetime and Disposal-Owner Specification requires that any mechanism
  letting a machine outlive its creating process MUST name a disposal owner**, and
  `test-solver-offload-dispose.sh`'s S4 case guards that mechanically over exactly three scripts
  (`run`, `snapshot`, `reap`). The sweep is a fourth teardown site that S4 does not cover. Phase 4
  extends S4; Phase 6 names the sweep in the specification itself.

## Goals & Non-Goals

**Goals**:

- A standing sweep on the operator's machine, as a systemd **user** timer, that reads every open
  run record and decides each one's action from the remote sentinel and the record — never from
  age.
- An in-run per-run cost ceiling enforced in code, by the driver during a run and by the sweep
  between runs, acting before the next billed hour starts, reading `offload-policy.json`'s
  `ceiling_usd` with a `--offload-ceiling` per-invocation override.
- Desktop notification on three outcomes: a machine destroyed by the sweep, a machine left up,
  and a fetch that failed.
- A candidate record is never enumerated as an open run, by the sweep or by `reap --all`, with no
  warning.
- The destroying action ships off and is switched on only by the owner.
- Install, status and removal of the timer documented.

**Non-Goals**:

- **No remote self-destroy, deadman, or shutdown mechanism, and no deletion-capable Hetzner
  token placed on a rented machine.** The owner has decided to accept the gap (recorded in
  `specs/871_offload_no_unattended_billing/.decisions.json`): there is no cost backstop while
  the laptop is off or offline. The rejected option's reason is that a Hetzner token is
  project-scoped, so a token placed on one rented machine could also delete a concurrent sibling
  rental. Phase 6 documents the accepted residual honestly rather than implying the sweep bounds
  every case.
- No liveness, heartbeat, driver-PID, or attach/detach lease mechanism. The ruled states are
  decided from the remote sentinel and the record alone.
- No second disposal path. Every destroy in this work routes through `solver-offload-reap.sh`,
  which routes through `dispose_owned_by_label`.
- No change to the authorization ladder's two outcomes or to The Guard.
- No real rental and no live provider call in any test added here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The sweep races a live driver between "build ended" and "already destroyed" — both fetch, both unstage | M | M | `dispose_owned_by_label`'s already-gone path is idempotent (verified by read); both unstage sites take the SAME `flock`-protected lock file under the local Lake cache dir. Phase 4 adds an explicit concurrent-fetch test case rather than inheriting the assumption |
| The driver's ceiling and the sweep's ceiling disagree because the per-invocation override was never recorded | H | H if unaddressed | Phase 1 adds `ceiling_usd_in_force` to the run record; Phase 3 stamps whichever value was in force; Phase 4 reads that field, falling back to the policy value only when the field is null, and says which it used |
| Killing the remote build mid-`lake cache stage` leaves a partial staging directory that is then fetched | M | M | The existing remote guard check (`guard_check_staging_dir` + `guard_write_verified_marker`) runs before any transfer and refuses a bad directory, destroying nothing. Phase 4's stop step relies on that pre-existing refusal rather than adding its own validation |
| A sweep pass over-fires and destroys a working build | H | L | The destroying action is off by default (`sweep_destroy_enabled`); the under-ceiling-still-building state touches nothing; Phase 4's test asserts the untouched case directly |
| A new script lands without its `manifest.json` entry, failing the commit-blocking doc-lint gate | M | M | `provides.scripts` is a derived surface (`sync-manifest-scripts.sh --check/--write`, enforced by `check-extension-docs.sh` Rule Q at verify-deploy Gate 3). Every phase that adds a script declares `manifest.json` and regenerates in that same phase |
| A doc edit changes a note's line count and fails the commit-blocking `line_count` check | M | M | `index-entries.json` is declared in Phase 6 alongside the notes it indexes, with `generate-context-line-counts.sh --write` run in that same phase |
| File-territory collision with concurrently open tasks sharing `cloud-offload.md`, `offload-authorization.md`, `solver-offload-run.sh` | M | M | Declared here so admission can serialize rather than exclude; no path is narrowed to avoid the overlap |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 1, 2, 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 1 and 2 hold disjoint file
territory: Phase 1 edits existing record/policy/ledger files and their suites; Phase 2 adds two
new files and touches `manifest.json`, which Phase 1 does not.

**Standing constraints for every phase.** Every edit target is a source-store path under
`agent-system/extensions/`; never hand-author under `.claude/**`. No file landing under
`agent-system/**` may carry a task-number reference or record-versioning language (no "v2", no
"previously", no "no longer", no supersession framing) — state the current design only. Any count
or file list asserted in a phase below is a hypothesis to confirm at HEAD, never a fact.

---

### Phase 1: The record and policy fields both mechanisms read [COMPLETED]

**Goal**: Everything the driver and the sweep will read exists on the durable record and in the
policy file, the candidate-record enumeration defect is closed, and the one stale refusal message
contradicting the current authorization ladder is corrected.

**Tasks**:

- [x] Add a `candidate` exclusion to `runstate_list_open()`
      (`scripts/lib/solver-offload-runstate-lib.sh:434`): skip any record whose `.candidate` is
      `true`, matching `cmd_check_campaign`'s own existing skip
      (`scripts/solver-offload-ledger.sh:417`) rather than inventing a second predicate. Update
      that function's own header comment to state the two conditions it now filters on. *(completed)*
- [x] Add `root_package: null` to `runstate_open`'s initial record, and a
      `runstate_record_root_package <run_id> <pkg>` setter modelled byte-for-byte on
      `runstate_record_host_ip`'s posture (overwrite rather than append; non-fatal on a missing
      record; atomic write). Document in its header WHY it exists: `reap --fetch` requires
      `--package`, and an unattended sweep has no one to ask. *(completed)*
- [x] Add `ceiling_usd_in_force: null` to `runstate_open`'s initial record, and a
      `runstate_record_ceiling_in_force <run_id> <usd>` setter with the same posture. Document
      that a null value means no ceiling was recorded and a reader must fall back to the policy
      file and say so. *(completed)*
- [x] Add `solver_offload_sweep_destroy_enabled()` to `scripts/lib/solver-offload-policy-lib.sh`:
      echoes `true` only when the policy reads and its `sweep_destroy_enabled` is JSON `true`;
      echoes `false` for an absent field, a non-true value, and an unreadable policy. Fail-closed
      in both directions — an unreadable policy never enables destroying. *(completed)*
- [x] Add `"sweep_destroy_enabled": false` to
      `context/project/solver/domain/offload-policy.json` and one sentence to its `_header`
      stating what the field governs and that the owner is the only one who flips it. *(completed)*
- [x] Correct `scripts/solver-offload-ledger.sh:370`: replace
      "...then return a blocking user_decision or announce a local fallback" with the ladder's
      actual two outcomes (park with a blocking `user_decision`, or leave the solve owed). Do not
      reintroduce a local-fallback arm anywhere. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-runstate.sh`: a `candidate: true` record written
      into the run-state root is NOT listed by `runstate_list_open` and produces no warning; an
      ordinary open record still is; both new setters round-trip a value and are non-fatal on a
      missing record; `runstate_open` initializes `root_package` and `ceiling_usd_in_force` to
      null. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-policy.sh`: the new reader returns `false` for an
      absent field, `false` for `false`, `true` for `true`, and `false` for an absent or malformed
      policy file. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-ledger.sh`: the `_campaign_refuse` message names
      both ladder outcomes and contains no "local fallback" phrasing. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the suite selector, called once over this phase's whole declared path
set, resolved 13 named suites with no `__FULL_SWEEP__` sentinel; `run-all.sh --only` runs all 13
locally against the source store with no deploy, and nothing in this phase touches a
deployed-tree-resolved subject or a cross-extension surface.

**Scope Hypothesis**: `runstate_list_open` is asserted here to be the ONLY enumeration site
lacking a candidate filter — confirm by `grep -rn 'closed_at' agent-system/extensions/solver/scripts/`
plus `grep -rn 'runstate_list_open' agent-system/` at HEAD before editing. Core's
`offload-run-probe-lib.sh` was verified at `6cfa243d3` to need no edit (it filters by owner, and a
candidate record carries none); re-confirm that owner-absence still holds rather than assuming it.
The two new record fields are asserted to need no change to `runstate_open`'s positional
signature — confirm by reading its callers before choosing a setter over a signature change.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - candidate filter in `runstate_list_open`; two new fields in `runstate_open`; two new setters
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` - `solver_offload_sweep_destroy_enabled()` reader
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - the stale refusal message at line 370
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` - `sweep_destroy_enabled` field and its `_header` sentence
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - candidate-exclusion and new-setter cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-policy.sh` - new-reader cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - refusal-message case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-offload-run-probe-lib.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-policy.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh` passes with 0 failed. Measured baseline at `6cfa243d3`: all 13 green (10 of them measured as part of a 10-suite solver run, the remaining 3 as part of a separate 12-suite run, both 0 failed), so this criterion is stated absolutely rather than baseline-relative.
- `bash agent-system/extensions/core/scripts/lint-shellcheck.sh --verbose` reports no new finding for the two edited libraries and `solver-offload-ledger.sh`.
- `grep -rn "local fallback" agent-system/extensions/solver/` returns nothing.
- Gates 5 (deployed-vs-source parity) and 13 (whole-tree orphan detection) are NOT dischargeable here and are deferred by name to Phase 6's redeploy.

---

### Phase 2: The notification helper [COMPLETED]

**Goal**: One fire-and-forget desktop-notification seam the sweep can call, which degrades to a
log line when `notify-send` is unavailable and can never fail its caller.

**Tasks**:

- [x] Create `scripts/lib/solver-offload-notify-lib.sh` with a single public function
      `offload_notify <urgency> <title> <body>`: probes `command -v notify-send` (the
      `have_notify_send` pattern from `agent-system/extensions/core/scripts/claude-refresh.sh`),
      and when absent writes one explanatory line to stderr and returns 0. When present, calls
      `notify-send -a solver-offload -u <urgency> -t <timeout_ms> "<title>" "<body>"` and returns
      0 regardless of its exit status. Deliberately the plain fire-and-forget form, not
      `claude-refresh.sh`'s detached `systemd-run ... --wait -A` variant: all three required
      notifications are announcements, not action prompts. *(completed)*
- [x] Follow the sibling-library discipline the other `scripts/lib/*.sh` files declare in their
      own headers: sourced only, never executed; sets no shell options; never calls `exit`;
      internal names prefixed and unset before return. *(completed)*
- [x] Create `scripts/tests/test-solver-offload-notify.sh`: a PATH-stubbed `notify-send` captures
      the exact argv (app name, urgency, timeout, title, body); an empty PATH exercises the
      degrade path and asserts return 0 plus a non-empty stderr line; a stub that exits non-zero
      still yields return 0. *(completed)*
- [x] Register both new files in `manifest.json`'s `provides.scripts` by running
      `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write --only agent-system/extensions/solver/scripts/lib/solver-offload-notify-lib.sh,agent-system/extensions/solver/scripts/tests/test-solver-offload-notify.sh`,
      then `--check` to confirm the array matches the tree exactly. *(completed)*
- [x] Run `bash .claude/scripts/check-extension-docs.sh --quiet` and, only if a rule fires on the
      new files, add the row it asks for to `agent-system/extensions/solver/README.md`. Record
      the conclusion either way. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the selector, called once over this phase's whole declared path set,
resolved it to 60 named suites (plus a `__FULL_SWEEP__` sentinel the two brand-new, still-unmapped
paths contribute, and which the named 60 already dominate); the fan-out is driven by
`manifest.json`, which this phase must touch because `provides.scripts` is a derived,
commit-blocking surface. Sixty of 283 suites is a fifth of the corpus, so a selected
`run-all.sh --only` pass over exactly that set is the cheapest tier that covers this edit and
`full` would over-tier it. The measured set is: test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh.

**Scope Hypothesis**: this phase is asserted to add exactly two new files and to need no change
to any existing script. `README.md` is declared below as a contingency target reached only if
`check-extension-docs.sh --quiet` fires a rule on the new files; it may legitimately end
untouched.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-notify-lib.sh` - new: the notification seam
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-notify.sh` - new: its suite
- `agent-system/extensions/solver/manifest.json` - `provides.scripts` entries, regenerated by `sync-manifest-scripts.sh --write --only` (a derived surface whose drift is commit-blocking via verify-deploy Gate 3 / Rule Q)
- `agent-system/extensions/solver/README.md` - contingency only: a row, if and only if the doc-lint fires one

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-solver-offload-notify.sh,test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh` exits 0 with 0 failed. This is the selector's own measured set for this phase's declared paths plus the suite the phase adds. Measured baseline at `6cfa243d3` for the subset spot-checked during planning (`test-manifest-scripts-sync.sh`, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-index-entries-schema.sh`, `test-lint-extension-readme-table.sh`, `test-deploy-orphans.sh`, `test-context-reachability.sh`, `test-generate-context-line-counts.sh`, `test-solver-offload-fingerprint.sh`): 0 failed. The remainder of the set was not measured at the starting commit — re-measure it at HEAD before this phase's first edit and, if any suite is already red there, phrase that suite's assertion baseline-relative ("no new failure relative to the HEAD measurement") rather than absolutely.
- `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` reports 0 missing and 0 absent. Measured baseline at `6cfa243d3`: CHECK PASSED, 0/0.
- `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver PASS`. Measured baseline at `6cfa243d3`: PASS for every extension.
- Gates 5 and 13 are deferred by name to Phase 6's redeploy.

---

### Phase 3: The ceiling during a run, driver side [COMPLETED]

**Goal**: `solver-offload-run.sh` receives a ceiling, records which value was in force, records
the root package, and acts on the ceiling from inside its own build poll loops before the next
billed hour starts.

**Tasks**:

- [x] Add `--offload-ceiling N` to the argument parser and the `usage()` block, spelled exactly as
      the `/orchestrate`-level flag is (`agent-system/extensions/core/commands/orchestrate.md`,
      `parse-command-args.sh`), so one name means one thing. The override REPLACES the standing
      `solver_offload_ceiling_usd()` value, never merges with it — the posture
      `solver-offload-policy-lib.sh`'s own header already states. *(completed)*
- [x] Resolve the in-force ceiling once, at the `preflight` step: the flag when given, otherwise
      `solver_offload_ceiling_usd()`. Stamp it with `runstate_record_ceiling_in_force`, and stamp
      `--package`'s value with `runstate_record_root_package`, both in the same step. *(completed)*
- [x] Add ONE helper — `inrun_ceiling_exceeded()` — that answers "would the NEXT whole billed hour
      put this run over its in-force ceiling": elapsed from `build_dispatched_at` (falling back to
      `opened_at` when null), `cost_billed_hours(elapsed) + 1` whole hours, times the shape's
      `hourly_usd` from `cost_lookup_shape "$PROVIDER" "$SERVER_TYPE" "$LOCATION"`. On a
      price-table miss, report loudly and return "not exceeded", matching
      `campaign_ceiling_check`'s own documented stance that a ceiling which cannot be checked has
      not been met — never abort a build on a missing price row, and never pass silently. *(completed)*
- [x] Call that one helper from the body of ALL THREE existing poll loops — the first build
      dispatch, the first-batch predicate, and the second dispatch — never three copies of the
      arithmetic. Each loop's `sleep 15` tick is the natural check cadence; a 15-second tick
      against an hourly boundary leaves ample margin to act before it. *(completed)*
- [x] On a positive verdict: print an explicit `[FAIL] build: the in-run ceiling ...` line naming
      the ceiling, the elapsed billed hours, the projected next-hour cost, and whether the value
      came from the flag or the policy file; then break the poll loop in the over-ceiling sense so
      the ordinary `stage` -> `return` -> `unstage` steps run against whatever the per-batch
      staging has accumulated, and the existing EXIT-trap teardown destroys. Reuse that ordering
      invariant; do not add a second destroy path and do not skip straight to destroy, which would
      throw away what the run already paid for. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh`: `--offload-ceiling` is parsed and
      an out-of-range or non-numeric value is refused with exit 2; both new stamps land on the run
      record at preflight; a synthetic over-ceiling clock aborts the build before the projected
      next billed hour and still reaches the destroy step with the staging sequence attempted
      first; a working build under its ceiling runs to completion untouched. *(completed)*

**Timing**: 3 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the selector, called once over this phase's whole declared path set,
resolved 10 named suites with no `__FULL_SWEEP__` sentinel, all runnable by `run-all.sh --only`
against the source store; the driver edit touches no deployed-tree-resolved subject and no file
outside the solver extension.

**Scope Hypothesis**: three poll loops are asserted to exist in `solver-offload-run.sh` (first
build dispatch near line 1033, first-batch predicate near line 1068, second dispatch near line
1096) and to be the complete set of places a ceiling check belongs — confirm at HEAD with
`grep -n 'while \[ "\$(date +%s)" -lt "\$deadline" \]' agent-system/extensions/solver/scripts/solver-offload-run.sh`
and insert into every loop that command finds, not only the three named here. The task
description's `$5.00` figure is `offload-policy.json`'s current `ceiling_usd`; read it from the
file, never hard-code it.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - `--offload-ceiling`, the two preflight stamps, the shared in-run ceiling helper and its three call sites
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - flag parsing, stamping, over-ceiling abort, untouched-under-ceiling cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-guard-local-solve.sh,test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh` passes with 0 failed. Measured baseline at `6cfa243d3`: all 10 green across the two baseline runs recorded above.
- A run invoked with `--dry-run --offload-ceiling 0.01` reaches the over-ceiling abort; the same run with the policy default does not.
- `bash agent-system/extensions/core/scripts/lint-shellcheck.sh --verbose` reports no new finding for `solver-offload-run.sh`.
- Gates 5 and 13 are deferred by name to Phase 6's redeploy.

---

### Phase 4: The standing sweep [COMPLETED]

**Goal**: One script that reads every open run record, decides its state from the remote sentinel
and the record, takes that state's ruled action, notifies the owner, and destroys nothing at all
until the owner switches the destroying action on.

**Tasks**:

- [x] Create `scripts/solver-offload-sweep.sh`. It enumerates `runstate_list_open` (candidate-free
      after Phase 1) and additionally skips a `candidate: true` record defensively and silently,
      so the no-warning promise holds even against a record written by an older path. *(completed)*
- [x] Host resolution, deliberately cheap: read `host_ip` straight off the record (the reaper's
      rung 1 — no live call). A null `host_ip` is NOT escalated to a provider listing per record;
      it resolves to the address-unknown state below. A sweep that pays for a label-scoped listing
      per open record on every pass is a cost of its own. *(completed)*
- [x] Rule four states, each decided from the remote sentinel and the record, never from age:
      - **Build ended** — `/root/offload-build.done` exists on the remote. Action:
        `solver-offload-reap.sh --fetch <run_id> --package <root_package>`. On success, notify
        "destroyed". On a fetch failure, notify "fetch failed", leave the record open and the
        machine up, and say so: the build's output is the whole of what the run paid for, and a
        later pass reclassifies the run as over-ceiling once it crosses, which escalates.
      - **Over its ceiling** — sentinel absent and the next whole billed hour would cross the
        in-force ceiling (`ceiling_usd_in_force` from the record; the policy `ceiling_usd` only
        when that field is null, stating which was used). Action: stop the remote build
        (`_remote_exec "$host" "pkill -TERM -f 'lake build' || true"`, then settle), then
        `reap --fetch`. On a fetch failure here ONLY, escalate to a plain
        `solver-offload-reap.sh <run_id>` so the billing stops regardless, and notify both
        "fetch failed" and "destroyed".
      - **Still building, under its ceiling** — sentinel absent, under the ceiling. Action:
        report, notify "left up", touch nothing.
      - **Address unknown or unreachable** — `host_ip` null, SSH fails, or `root_package` is
        absent from the record so no fetch is possible. Action: report by name and notify "left
        up"; when the run is also over its ceiling, take the plain `reap <run_id>` arm, since a
        machine nobody can reach still bills. *(completed)*
- [x] Gate every fetching and destroying action above on
      `solver_offload_sweep_destroy_enabled()`. When it is false — the shipped default — the sweep
      performs every read, classification, notification and report, destroys nothing, and prints
      the exact command it would have run. Provide `--report-only` to force report mode and
      `--once` for a single pass; provide NO flag that turns destroying on. The policy field the
      owner edits is the only switch, so no agent can enable it from a command line. *(completed)*
- [x] Route every destroy through `solver-offload-reap.sh`. The sweep must never call
      `provider_destroy` or redefine `dispose_owned_by_label` — one disposal authority, as
      `cloud-offload.md`'s Lifetime and Disposal-Owner Specification requires. *(completed)*
- [x] Register the new script and its suite in `manifest.json`'s `provides.scripts` via
      `sync-manifest-scripts.sh --write --only <the two paths>`, then `--check`. *(completed)*
- [x] Create `scripts/tests/test-solver-offload-sweep.sh` using the four existing hermetic seams
      (`SOLVER_OFFLOAD_PROVIDER` stub, `SOLVER_OFFLOAD_REMOTE_DRY_RUN=1`,
      `SOLVER_OFFLOAD_POLICY_FILE` fixture, `XDG_STATE_HOME` relocation) — no live provider call
      and no real machine. One case per ruled state; plus: a working build under its ceiling is
      never touched; an over-ceiling run is stopped before the projected next billed hour; a
      candidate record is skipped and produces no warning on stdout or stderr; with
      `sweep_destroy_enabled` absent, no destroying or fetching action is taken and the would-run
      command is printed; the three notification outcomes each fire exactly once through the
      Phase 2 seam. *(completed)*
- [x] Add the concurrency case the research named as unchecked: the sweep sees the build-done
      sentinel while a driver is mid-fetch. Assert that both unstage attempts serialize on the
      same `flock` lock file under the local Lake cache directory and that the second destroy
      lands on `dispose_owned_by_label`'s already-gone path cleanly, with no leak reported. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-dispose.sh`'s S4 case to cover the sweep as a
      fourth teardown site: it grants no `keep-warm`/`no-destroy`/`skip-destroy` escape, it never
      calls `provider_destroy` directly, it does not redefine `dispose_owned_by_label`, and it
      routes its destroys through `solver-offload-reap.sh`. Extend the existing loop rather than
      writing a parallel assertion block. *(completed)*

**Timing**: 5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: local

**Tier Justification**: the selector, called once over this phase's whole declared path set,
resolved it to 61 named suites (plus a `__FULL_SWEEP__` sentinel contributed by the brand-new,
still-unmapped sweep script and suite), again driven by `manifest.json`'s derived,
commit-blocking `provides.scripts` array. A selected `run-all.sh --only` pass over exactly that
set — which includes the disposal-owner invariant suite this phase extends — is the cheapest tier
covering this edit. The measured set is: test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-dispose.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh.

**Scope Hypothesis**: this phase is asserted to add exactly two new files and to need no edit to
`solver-offload-reap.sh` itself, because `--fetch` and the plain reap path already provide
everything the sweep delegates to. Confirm by reading `do_fetch`'s own failure contract at HEAD
before writing the escalation arm: if `--fetch` has gained or lost its "destroys nothing on
failure" posture, the over-ceiling escalation changes shape and `solver-offload-reap.sh` joins
this phase's file list. `README.md` is declared below as a contingency target reached only if
`check-extension-docs.sh --quiet` fires a rule on the new script, and may end untouched.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-sweep.sh` - new: the sweep and its four ruled states
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep.sh` - new: stub-provider suite, one case per state plus the concurrency case
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - S4 extended to the fourth teardown site
- `agent-system/extensions/solver/manifest.json` - `provides.scripts` entries, regenerated by `sync-manifest-scripts.sh --write --only` (derived surface, commit-blocking via Gate 3 / Rule Q)
- `agent-system/extensions/solver/README.md` - contingency only: a row, if and only if the doc-lint fires one

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-solver-offload-sweep.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-dispose.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh` exits 0 with 0 failed. This is the selector's own measured set for this phase's declared paths, plus the suite the phase adds and the two solver suites whose behaviour it depends on. Baseline handling is identical to Phase 2's: the solver suites and the planning spot-check subset were green at `6cfa243d3`; re-measure the remainder at HEAD and phrase any already-red suite baseline-relative.
- `bash agent-system/extensions/solver/scripts/solver-offload-sweep.sh --once --report-only` against an empty run-state root exits 0 and reports no open run.
- `grep -nE 'provider_destroy|^dispose_owned_by_label\(\)' agent-system/extensions/solver/scripts/solver-offload-sweep.sh` returns nothing.
- `bash agent-system/extensions/core/scripts/lint-shellcheck.sh --verbose` reports no new finding for the new script.
- Gates 5 and 13 are deferred by name to Phase 6's redeploy.

---

### Phase 5: The timer — install, status, removal [COMPLETED]

**Goal**: The sweep runs unattended on the operator's own machine as a user-level systemd timer,
with install, status and removal as one documented CLI.

**Tasks**:

- [x] Create `systemd/solver-offload-sweep.timer`: `OnCalendar=*:0/15` with
      `RandomizedDelaySec=120` and `Persistent=true`, `WantedBy=timers.target`. Fifteen minutes,
      not hourly: billing rounds up to the whole hour, so a quarter-hour cadence gives four
      chances to act inside each billed hour, and a pass with no open run costs one directory
      scan. `Persistent=true` is load-bearing for the accepted gap — a pass missed while the
      laptop was off fires on the next boot or resume, which is the only thing bounding how long
      an orphan left at suspend keeps billing. *(completed)*
- [x] Create `systemd/solver-offload-sweep.service`: `Type=oneshot`, `StandardOutput=journal`,
      `StandardError=journal`, `SyslogIdentifier=solver-offload-sweep`, and a comment stating that
      the destroying action is governed by the policy field and not by this unit. *(completed)*
- [x] Create `scripts/install-solver-offload-sweep-timer.sh` with `--uninstall`, `--status` and
      `--help`, modelled on `agent-system/extensions/core/scripts/install-systemd-timer.sh`:
      user-level only (`systemctl --user`, never `sudo` — this environment denies it), generating
      the `.service` with the resolved sweep-script path, copying the `.timer` from the
      extension's own `systemd/` directory, `systemctl --user daemon-reload` after writing, and an
      idempotent `--uninstall`. *(completed)*
- [x] Add a `provides.systemd` array to `manifest.json` naming both unit files. This is a
      manifest-driven loader category, not a new mechanism:
      `lua/neotex/plugins/ai/shared/extensions/loader.lua`'s `systemd` entry maps
      `source_subdir`/`target_subdir` both to `systemd` and `manifest.lua` lists `systemd` among
      the recognized `provides` keys — verified at HEAD, with core's own
      `systemd/claude-refresh.{service,timer}` as the working precedent. *(completed)*
- [x] Register the installer and its suite in `provides.scripts` via
      `sync-manifest-scripts.sh --write --only <the two paths>`, then `--check`. Note that
      `sync-manifest-scripts.sh` derives `provides.scripts` only; the `provides.systemd` array is
      hand-authored and must be added by hand. *(completed)*
- [x] Create `scripts/tests/test-solver-offload-sweep-timer.sh`: `--help` and `--status` exit
      cleanly with no active user systemd session; the generated `.service` names the sweep script
      and does NOT bake in `--report-only` (the policy field is the switch, and baking a flag into
      the unit would create a second one); both unit files parse as INI and carry the expected
      keys; `--uninstall` is idempotent. No case ever calls `systemctl --user enable` or `start`. *(completed)*

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: the selector, called once over this phase's whole declared path set,
resolved it to 60 named suites (plus a `__FULL_SWEEP__` sentinel from the four brand-new,
still-unmapped paths), driven by `manifest.json` — which this phase must touch both for the
derived `provides.scripts` array and for the hand-authored `provides.systemd` array. The named
set already includes the two suites that exercise a `provides` category reaching a deployed tree,
so a selected `run-all.sh --only` pass over exactly that set is the cheapest covering tier. The
measured set is: test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh.

**Scope Hypothesis**: `provides.systemd` is asserted to be a fully-supported loader category
needing no change to the loader, the manifest schema, or `verify.lua` — confirm at HEAD by
re-reading `loader.lua`'s category table and `manifest.lua`'s recognized-key list before relying
on it; if the category turns out to be core-only in practice, the fallback is to deploy the two
unit files under `provides.scripts` and have the installer resolve them from the deployed scripts
directory, which changes this phase's file list but no other phase's.

**Files to modify**:
- `agent-system/extensions/solver/systemd/solver-offload-sweep.timer` - new: the 15-minute, `Persistent=true` timer
- `agent-system/extensions/solver/systemd/solver-offload-sweep.service` - new: the oneshot unit
- `agent-system/extensions/solver/scripts/install-solver-offload-sweep-timer.sh` - new: install/status/uninstall CLI
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep-timer.sh` - new: its suite
- `agent-system/extensions/solver/manifest.json` - new `provides.systemd` array (hand-authored) plus `provides.scripts` entries (regenerated; derived surface, commit-blocking via Gate 3 / Rule Q)
- `agent-system/extensions/solver/README.md` - contingency only: a row, if and only if the doc-lint fires one

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-solver-offload-sweep-timer.sh,test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-common-lib.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-validate-state.sh,test-verify-deploy-gate-selection.sh` exits 0 with 0 failed. This is the selector's own measured set for this phase's declared paths plus the suite the phase adds. Baseline handling is identical to Phase 2's: re-measure at HEAD and phrase any already-red suite baseline-relative.
- `bash agent-system/extensions/solver/scripts/install-solver-offload-sweep-timer.sh --help` and `--status` both exit 0.
- `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` reports 0 missing and 0 absent.
- `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver PASS`.
- Gates 5 and 13 are deferred by name to Phase 6's redeploy — the two unit files' arrival in the deployed tree is exactly what those gates check, and they cannot be dischargeable before the redeploy runs.

---

### Phase 6: Document the model and the gap, then redeploy [COMPLETED]

**Goal**: The sweep's ruled states, the in-run ceiling, the owner's switch, the timer's install /
status / removal, and the honestly-stated residual risk are written down where a future reader
finds them, and both consuming repositories carry the result.

**Tasks**:

- [x] Add a named subsection to
      `context/project/solver/domain/cloud-offload.md`, placed next to its existing "Lifetime and
      Disposal-Owner Specification", covering: the sweep as a **named disposal owner** (which that
      specification's own standing requirement demands of any mechanism letting a machine outlive
      its creating process); the four ruled states and the exact rule each is decided by — the
      remote sentinel and the record, never age; the cheap host resolution and why a per-record
      provider listing is not paid for; the default-off destroying switch and that the owner's
      policy-file edit is its only enabler; and the timer's install, status and removal commands. *(completed)*
- [x] In that same subsection, state the accepted residual **honestly, without implying the sweep
      bounds every case**: there is no cost backstop while the laptop is off or offline, and a
      machine orphaned just as the laptop closes bills until the laptop returns — bounded only by
      `Persistent=true` firing the missed pass on the next boot or resume. Record the two facts
      that make it the accepted outcome rather than an oversight: a powered-off Hetzner Cloud
      server keeps billing until it is deleted, so no remote shutdown timer saves anything; and a
      Hetzner API token is project-scoped with no per-server restriction, so a deletion-capable
      credential placed on a rented machine could also delete a concurrent sibling rental in the
      same project. Do not design, describe as planned, or leave a hook for a remote self-destroy
      mechanism. *(completed)*
- [x] Add a short subsection to
      `context/project/solver/domain/offload-authorization.md` under the ladder: the per-run
      ceiling is now enforced in code by the driver during a run and by the sweep between runs,
      so the ladder's pre-rental comparison is no longer the only check; `ceiling_usd_in_force` is
      the recorded value both read; `sweep_destroy_enabled` is the owner's own switch. Leave The
      Guard and the ladder's two outcomes exactly as they stand — add, never rewrite. *(completed)*
- [x] **Registration-description review** for both rewritten notes. Read
      `agent-system/extensions/solver/README.md`'s table row and
      `agent-system/extensions/solver/index-entries.json`'s `summary` field for
      `project/solver/domain/cloud-offload.md` and for
      `project/solver/domain/offload-authorization.md` against their new content, and reach a
      stated conclusion for each of the four: amend it, or record "no registration change
      required" with the reason it is still accurate. Do not record the latter without having
      read both descriptions against the new content. *(completed)*
- [x] Regenerate the derived `line_count` for both notes:
      `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      — the source-store invocation that script's own header sanctions (the deployed copy refuses
      a source-store repo root, and `--write` rewrites only the source `index-entries.json`) —
      then `--check` from the deployed copy to confirm every value is exact. *(completed)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` in this repository, then
      the same in `/home/benjamin/Projects/Sapience/sapience-hackathon`, which is the consumer.
      Use the bounded-wait idiom (Bash tool `timeout` raised to 600000, not its default). *(completed)*
- [x] Confirm the two drift gates every earlier phase deferred by name — Gate 5 (manifest-driven
      category parity and content-hash equality) and Gate 13 (whole-tree orphan detection),
      including the new `systemd/` category's two files — are green, and that they are green only
      now. *(completed)*
- [x] Record in the completion summary that the destroying action ships OFF and that enabling it
      is the owner's own act, naming the exact field and file to edit. The task's DONE WHEN gates
      the destroying action behind the owner's confirmation; shipping it default-off with a
      documented switch is how that gate is discharged, and the summary should say so plainly
      rather than leaving the reader to infer the switch is already on. *(completed)*

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: exactly two context notes are asserted to need a new subsection, and exactly
four registration descriptions (two `README.md` rows, two `index-entries.json` summaries) to need
review. Confirm the registration set at HEAD with
`jq -r '(.entries//[])[] | select((.path//"")|test("cloud-offload|offload-authorization")) | .path' agent-system/extensions/solver/index-entries.json`
and by grepping `README.md` for both note paths before concluding the review is complete — if
either note has gained a second registration surface, this phase's file list grows. The two
`line_count` values are asserted to be the only derived figures this phase moves; confirm with
`--check` after the write rather than assuming.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the sweep subsection, the named disposal owner, and the accepted residual
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - the in-run-ceiling subsection
- `agent-system/extensions/solver/README.md` - registration-description review for both notes; amend if the new content outgrew either row
- `agent-system/extensions/solver/index-entries.json` - registration `summary` review for both notes, plus the regenerated `line_count` values (a derived surface, commit-blocking via `generate-context-line-counts.sh --check` / doc-lint Rule R)
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire deployed tree in both repositories

**Verification**:
- Scoped touched-path check: `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-solver-offload-dispose.sh,test-solver-offload-ledger.sh` passes with 0 failed. Measured baseline at `6cfa243d3`: every one of these suites green (0 failed across the two baseline runs recorded above).
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports CHECK PASSED with 0 mismatch and 0 null. Measured baseline at `6cfa243d3`: PASSED, 621 exact, 0 mismatch.
- `bash .claude/scripts/check-task-references.sh --quiet` and `check-record-versioning` report no finding under `agent-system/**` for any file this task touched.
- `deploy-headless.sh` completes with `RESULT=landed` in both repositories, and the Gate 5 / Gate 13 deferrals from Phases 1-5 are discharged by that run's own verification pass (the deploy script runs the complete `verify-deploy.sh` battery as a side effect of the redeploy step itself; this is not an additional independent full sweep).
- The complete gate battery is otherwise explicitly deferred to the orchestration close, per this repository's one-full-sweep-per-invocation discipline; this phase runs no independent full battery of its own.

---

## Testing & Validation

- [ ] A stub-provider test exists for each of the sweep's four ruled states, and each shows that
      state taking its ruled action.
- [ ] A run over its ceiling is stopped before the next billed hour — proven twice, once driver-side
      (Phase 3) and once sweep-side (Phase 4).
- [ ] A working build under its ceiling is never touched, by the driver or by the sweep.
- [ ] A candidate record is enumerated by nothing and warns about nothing, under a bare `reap`,
      `reap --all`, an explicit `reap <candidate_id>`, and the sweep.
- [ ] With `sweep_destroy_enabled` absent or false, the sweep destroys and fetches nothing and
      prints the command it would have run.
- [ ] The timer's install, status and removal each work and are documented.
- [ ] No test in this work makes a live provider call, rents a machine, or calls
      `systemctl --user enable`/`start`.

## Artifacts & Outputs

- `scripts/solver-offload-sweep.sh` and `scripts/install-solver-offload-sweep-timer.sh`
- `scripts/lib/solver-offload-notify-lib.sh`
- `systemd/solver-offload-sweep.{service,timer}`
- Four new or extended suites under `scripts/tests/`
- Three new fields on the durable run record (`root_package`, `ceiling_usd_in_force`) and in the
  policy file (`sweep_destroy_enabled`)
- `--offload-ceiling` on `solver-offload-run.sh`
- The sweep's ruled-state model and the accepted residual, documented in `cloud-offload.md`
- A redeployed `.claude/` tree in this repository and in the consumer repository
- A completion summary naming the field the owner edits to switch the destroying action on

## Rollback/Contingency

Every phase is a separate commit on the checked-out branch, so a phase can be reverted
individually with `git revert`. Nothing in Phases 1-5 changes runtime behaviour on its own: the
two new record fields are additive and null-initialized, the policy field defaults to false, the
sweep script is inert until its timer is installed, and the timer is installed only by an
explicit manual invocation that this work never performs. The in-run ceiling check in Phase 3 is
the one behaviour change to an existing path; reverting that single commit restores the prior
build-poll behaviour exactly.

If Phase 6's redeploy fails in either repository, the source store is already correct and the
deploy is re-runnable — re-run `deploy-headless.sh` rather than hand-editing anything under
`.claude/**`, which the next regeneration would silently discard.
