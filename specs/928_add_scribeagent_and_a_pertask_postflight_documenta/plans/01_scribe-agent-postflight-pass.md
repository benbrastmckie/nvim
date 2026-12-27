# Implementation Plan: Task #928

- **Task**: 928 - Add `scribe-agent` and a per-task postflight documentation pass
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: None
- **Research Inputs**: specs/928_add_scribeagent_and_a_pertask_postflight_documenta/reports/01_scribe-agent-postflight-pass.md
- **Artifacts**: plans/01_scribe-agent-postflight-pass.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Build the three missing consumers on top of infrastructure that already exists: `scribe-agent`,
`skill-scribe`, `/scribe`, plus one mechanically-anchored pre-check at the
`[IMPLEMENTING]` -> `[COMPLETED]` transition that matches a completing task's changed paths
against the doc-layer registry and queues exactly one scribe pass when a layer is due. The
registry (`scripts/lib/doc-layers-lib.sh`) and the prose contract
(`context/contracts/scribe-prose.md`) are complete and reused unchanged; no `git`-extension file
and no state-schema change is in scope. Done when the three artifacts exist and are registered,
a due task queues exactly one pass and a not-due task zero, a failing pass leaves the task
completed with a logged issue, tests cover the due/not-due pre-check and the failure path, and
`verify-deploy.sh` is no worse than the Phase 1 baseline.

### Premise Re-Validation

All three flagged description lines check out, with one correction and one clarification:

- **Owner design / 'comments' scope** — unchanged. `scribe-prose.md` exists and already owns
  PR/MR body (§2) and PR/review/issue comment prose (§3); core's `manifest.json` already declares
  five `documentation` layers.
- **"the same property `postflight-sapience-notes.sh` ... and `run-task-observers.sh` has"** —
  both scripts exist and the sapience call is wired at `orchestrate-cycle-postflight.sh`'s
  `postflight_rc -eq 0` branch, so the precedent is real. *Correction*:
  `postflight-sapience-notes.sh` lives in the **sapience** extension, so its core-side call is
  presence-guarded; the scribe pre-check, a core dimension, is called unguarded. *Clarification*:
  the pre-check can run synchronously in that transition, but no existing seam dispatches an
  agent synchronously from one — see Decisions.
- **Hard boundaries** — unchanged. `pr-prohibition.md` §4 states no grant authorizes altering
  already-published review or comment text, and `guard-gh-write.sh` is **core**-provided, so the
  block holds in every load state.

## Goals & Non-Goals

**Goals**: the three artifacts exist and are registered in core's `manifest.json` and
`merge-sources/claudemd.md`; a due task queues exactly one pass and a not-due task zero; drafts
land under `specs/{NNN}_{SLUG}/scribe/` and nothing is published; a failed pass leaves the task
completed with an `issue-record.sh` entry.

**Non-Goals**: any `git`-extension edit (the `ss_write_pr_body_if_absent()` consumption step is
follow-up work); any redesign of `doc-layers-lib.sh` or `scribe-prose.md`; any new `artifacts[]`
`type` enum member; any synchronous in-transition agent dispatch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `aux_pending` lives in a per-invocation runtime store, so a task completing on an invocation's last cycle never reaches its queued dispatch | H | H | Phase 3 writes a durable `.scribe-pending.json` task-directory carrier alongside it; `/scribe N` consumes it |
| Inheriting the `MAX_*` escalation/retry machinery the four existing aux kinds use | M | M | Phase 3's arm sets no counter and clears at emission; Phase 4 asserts the counters stay untouched |
| Sibling 933 holds adjacent `git`-extension territory; sibling 929 touches six non-core manifests | M | L | No phase touches a `git` path or a non-core manifest |
| Four source-store paths were dirty before this task began | M | H | Every commit stages this task's own explicit file list only, never a directory or glob pathspec |

## Decisions

- **Queued synchronously, dispatched asynchronously, recoverable on demand.** The pre-check runs
  inside the transition itself (satisfying the mechanical-anchoring requirement); the dispatch
  lands via the `aux_pending`/`aux_dispatch` seam. That seam's store (`$defect_store` — the
  loop-guard file or per-session multi-state file, never `specs/state.json`) is per-invocation,
  so a durable `.scribe-pending.json` carrier is written at the same moment and `/scribe N`
  consumes it. A synchronous in-transition LLM call was rejected: it would block a task's
  completion on an agent dispatch, which no existing postflight script does.
- **Cost ceiling: a due-layer-count cap in the pre-check, not `maxTurns`.** The frontmatter
  standard marks `maxTurns` "Unverified", so a cap there has no measured behavior to rely on. The
  pre-check caps the forwarded due-layer list and logs the remainder — observable and testable.
- **No escalation-cap machinery for `scribe-pass`**: queued at most once per carrier write, never
  re-queued on failure.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

### Phase 1: Measure and Record the Pre-Change Gate Baseline [COMPLETED]

**Goal**: Establish, before any edit, what `verify-deploy.sh` reports at this task's starting
commit, so Phase 5's "no worse than baseline" criterion has a measured referent.

**Tasks**:
- [x] Record the starting commit (`git rev-parse HEAD`). *(completed: c252ebc5d)*
- [ ] Run `bash .claude/scripts/verify-deploy.sh`; capture exit status and per-gate summary verbatim. *(deviation: altered — unscoped run was DEFERRED, exit 3, by this session's own live batch-gate-pending marker; recorded the DEFERRED verdict and marker evidence instead of a per-gate summary — see records/verify-deploy-baseline.md)*
- [x] Write both to the record file, noting that the deployed tree is stale for `core` and `git`
      at measurement time so a later reader can tell staleness from a regression. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: Every touched path is under `specs/**`, where `suite_selection_select`
returns `__FULL_SWEEP__` as its entire output and no suite covers the file, and the file is not a
report/plan/summary artifact — so the covering check is the `prose` row's diff read-through.

**Files to modify**:
- `specs/928_add_scribeagent_and_a_pertask_postflight_documenta/records/verify-deploy-baseline.md` - create; measured baseline and starting commit

**Verification**:
- The record names the starting commit and the gate run's exit status.
- Diff read-through confirms every changed hunk is prose inside that one new file.

---

### Phase 2: The Three Registered Artifacts [COMPLETED]

**Goal**: `scribe-agent`, `skill-scribe`, and `/scribe` exist and are registered, so Phase 3's
aux kind can resolve `scribe-agent`'s own frontmatter `model:` and the command surface is real.

**Tasks**:
- [x] Write `agents/scribe-agent.md` with `model: sonnet`: reconcile each due layer against the
      standard the layer declares, run the layer's own lint, commit through
      `scripts/git-commit-scoped.sh`, write DRAFT PR-body and comment text under
      `scribe-prose.md`. State the boundaries inline — never publishes; writes only to the
      layer's declared paths; edits a `.claude/**`-resolving layer at its source store per
      `rules/source-store-deploy-boundary.md`. *(completed)*
- [x] Write `skills/skill-scribe/SKILL.md` as the direct-execution wrapper for both modes. *(completed)*
- [x] Write `commands/scribe.md`: `/scribe N` runs the pass for one task (consuming
      `.scribe-pending.json` where present); bare `/scribe` reports, read-only, which declared
      layers are stale against the working tree. *(completed)*
- [x] Register all three in core's `manifest.json` `provides.agents`/`skills`/`commands`, with no
      `routing_agents` entry — matching `roadmap-agent`/`spawn-agent`, dispatched by fixed role.
      *(deviation: altered — provides.scripts entries for postflight-scribe-pass.sh and its test
      file are deferred to Phase 3/Phase 4, which create those files, so manifest-sync
      verification stays self-consistent per phase)*
- [x] Add one `/scribe` row to `merge-sources/claudemd.md`'s Command Reference table and one
      `skill-scribe | scribe-agent` row to its Skill-to-Agent Mapping table. *(completed)*
- [x] Document the `specs/{NNN}_{SLUG}/scribe/` draft contract (`scribe/pr-body.md`,
      `scribe/comments/NN-{slug}.md`) in the agent file; record the `slice-series.sh` consumption
      step as follow-up work rather than implementing it. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: Three new files plus two registration edits (one `manifest.json`, two table
rows in one `merge-sources/claudemd.md`), and no `routing_agents` entry. Confirm at HEAD by
re-reading `jq '.provides' manifest.json` and both claudemd tables before editing — a sibling's
landed edit may have moved either.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's five declared paths covers the registration surface; the selector run over that exact set
returns real covering suites (manifest-sync, routing-resolution, agent-contract-lint,
command-registration) alongside unmapped markdown.

**Files to modify**:
- `agent-system/extensions/core/agents/scribe-agent.md` - create; the agent definition
- `agent-system/extensions/core/skills/skill-scribe/SKILL.md` - create; the direct-execution skill
- `agent-system/extensions/core/commands/scribe.md` - create; the two-mode command
- `agent-system/extensions/core/manifest.json` - add three `provides` entries
- `agent-system/extensions/core/merge-sources/claudemd.md` - add one command row and one skill-to-agent row

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-routing-resolution.sh,test-roadmap-command-registration.sh`
  passes against the source store directly — the direct run, not the deployed mirror, is the real
  evidence until Phase 5 redeploys.
- The deployed-vs-source drift gate is not asserted clean here; it is deferred by name to Phase 5,
  which declares `__WHOLE_TREE__`.

---

### Phase 3: The Pre-Check, the Durable Carrier, and the Sixth Aux Kind [COMPLETED]

**Goal**: A completing task whose changed paths make a layer due queues exactly one scribe pass,
durably; one that makes none due queues zero and costs no agent call.

**Tasks**:
- [x] Write `scripts/postflight-scribe-pass.sh`: resolve changed paths, run
      `doc_layers_resolve | doc_layers_match`, and on a non-empty result write both the durable
      `.scribe-pending.json` carrier and `aux_pending[task] = {kind: "scribe-pass", due_layers:
      [...]}`; on an empty result write neither and exit 0 silently. Apply the due-layer cap from
      Decisions, logging the remainder via `issue-record.sh`. Every failure path is non-fatal:
      log and exit 0. *(completed: changed-path source is .return-meta.json's modified_files;
      aux_pending write is conditional on an optional --defect-store argument since this script
      has no multi-task runtime-file access of its own — see Decisions/deviation note below)*
- [x] Wire the call into `orchestrate-cycle-postflight.sh` at the `postflight_rc -eq 0` branch,
      alongside the sapience-notes call and after the dispatch-metrics and observer writes,
      unguarded. *(completed; also wired into reconcile-task-status.sh's implementing-> and
      partial->completed arms, mirroring postflight-sapience-notes.sh's own two-call-site
      anchoring exactly, to satisfy the Description's "runs on both completion paths" —
      see deviation note below)*
- [x] Add `scribe-pass` as a sixth kind to `orchestrate-build-aux-dispatch.sh`: widen the kind
      validation and usage text, fix `agent="scribe-agent"`, forward the due-layers list the way
      `divergence-audit` forwards `--target`/`--verbatim-goal`. *(completed)*
- [x] Add the `scribe-pass` arm to `orchestrate-cycle-plan.sh`'s aux-decision `case`, clearing at
      emission and touching no counter; consume and remove `.scribe-pending.json` when the row is
      emitted, so the two consumers cannot double-dispatch. *(completed)*
- [ ] Contingency: if the one-shot-vs-re-triggered distinction needs a durable home, add
      `context/patterns/aux-dispatch-kind-taxonomy.md` and register it in `index-entries.json`
      with a `summary` written against that note's actual content.
      *(deviation: skipped — the `scribe-pass` arm's own inline comment in
      orchestrate-cycle-plan.sh carries the one-shot-vs-re-triggered distinction adequately, per
      this task's own stated skip condition)*

**Timing**: 2.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Scope Hypothesis**: One new script, three engine-script edits, and — only if the taxonomy note
is written — one new context file plus its `index-entries.json` registration. That note is
genuinely contingent: skip it if the `scribe-pass` arm's own inline comment carries the
distinction adequately. Whether the context edit moves the derived `line_count` is itself the
hypothesis; confirm by running `scripts/generate-context-line-counts.sh` afterward.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four script paths covers the aux-kind vocabulary change across its writer and both
readers; the selector run over that exact set returns real covering suites (aux-dispatch,
cycle-plan, cycle-postflight) alongside unmapped markdown.

**Files to modify**:
- `agent-system/extensions/core/scripts/postflight-scribe-pass.sh` - create; the pre-check and carrier writer
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - add the pre-check call at the completion branch
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` - add the `scribe-pass` kind with a fixed agent
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - add the emission arm and carrier consumption
- `agent-system/extensions/core/context/patterns/aux-dispatch-kind-taxonomy.md` - contingency; one-shot vs. re-triggered
- `agent-system/extensions/core/index-entries.json` - register the contingency note; reconcile its derived `line_count`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-aux-dispatch.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-doc-layers-lib.sh`
  passes against the source store directly.
- A hand-run over a path set matching no declared layer writes neither the carrier nor an
  `aux_pending` entry and exits 0.
- The drift gate is deferred by name to Phase 5; a contingency note's `line_count` is reconciled
  by Phase 5's regeneration, since `check-extension-docs.sh` Rule R is not commit-blocking here.

---

### Phase 4: Tests for the Due/Not-Due Pre-Check and the Failure Path [COMPLETED]

**Goal**: Both behaviors the DONE WHEN bar names are covered by tests that fail on regression.

**Tasks**:
- [x] Write `scripts/tests/test-postflight-scribe-pass.sh`: a fixture matching a declared layer
      queues exactly one carrier and one `aux_pending` entry; a fixture matching none queues zero
      of each; a forced failure exits 0, writes an `issue-record.sh` entry, and leaves completion
      unaffected; the due-layer cap truncates and logs the remainder. *(completed: 8 cases,
      including --defect-store aux_pending write, missing .return-meta.json, empty
      modified_files, and --dry-run)*
- [x] Extend `test-orchestrate-build-aux-dispatch.sh`: the `scribe-pass` kind resolves
      `scribe-agent` and writes its dispatch file. *(completed)*
- [x] Extend `test-orchestrate-cycle-postflight.sh`: the pre-check is called on the completion
      branch and not on the `postflight_rc -ne 0` paths. *(completed: structural source-level
      proof that the call sits inside the same `postflight_rc -eq 0` block as the sapience call
      and forwards --defect-store; a full behavioral postflight_rc-branch simulation was not
      added, matching the existing sapience/observer call sites' own precedent of no such
      simulation either)*
- [x] Assert that emitting a `scribe-pass` row moves no `*_escalation_count` or
      `*_inspection_count` counter. *(completed in test-orchestrate-cycle-plan.sh's own aux-case
      coverage, alongside a new Case L proving the scribe-pass row, dispatch-file due-layers
      content, immediate aux_pending clear, and .scribe-pending.json carrier consumption --
      deviation: this file was not named in this phase's own Files to modify, but is the correct
      home for this assertion since that is where the counters are read/written)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: One new suite plus two extended suites. Confirm at HEAD that both named
existing suites still exist and still carry the fixture helpers these additions assume.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's three suite paths covers them; they have no externally visible signature and are
exercised by their own direct run, which the selector maps to real covering suites.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-postflight-scribe-pass.sh` - create; due/not-due, failure path, cap
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh` - add `scribe-pass` kind coverage
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - add pre-check call-site coverage

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-postflight-scribe-pass.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-cycle-postflight.sh`
  passes against the source store directly — the direct run, not the deployed mirror, is the real
  evidence pre-redeploy.
- The drift gate is deferred by name to Phase 5.

---

### Phase 5: Redeploy and Close Against the Phase 1 Baseline [COMPLETED]

**Goal**: The deployed tree matches the source store and the full gate set is no worse than the
Phase 1 measurement.

**Tasks**:
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000), clearing both this task's edits and the `core`/`git` staleness it inherited.
      *(completed: 2 deploy runs -- the first landed clean but fast-gate verification found 3
      findings, all attributable to this task's own new content, see records/verify-deploy-
      baseline.md's Post-Change Measurement section; fixed each and re-ran, landed_verify_clean)*
- [x] Confirm the generated `.claude/CLAUDE.md` carries the two new rows, and
      `.claude/context/index.json` the contingency note's entry if Phase 3 wrote one.
      *(completed: both new rows confirmed present in the deployed .claude/CLAUDE.md; no
      contingency note was written in Phase 3, so index.json needs no corresponding entry)*
- [x] Record the post-change gate outcome beside the Phase 1 baseline in the same record file.
      *(completed; see records/verify-deploy-baseline.md's Post-Change Measurement section)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Scope Hypothesis**: `deploy-headless.sh` rewrites `.claude-extensions.json` and regenerates the
whole deployed tree; whether it also repairs an `index-entries.json` `line_count` depends on
whether Phase 3 took its contingency branch. Confirm from the deploy script's own output.

**Files to modify**:
- `__WHOLE_TREE__`
- `.claude-extensions.json` - rewritten as a side effect of regeneration
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation if Phase 3 wrote a context note
- `specs/928_add_scribeagent_and_a_pertask_postflight_documenta/records/verify-deploy-baseline.md` - append the post-change measurement

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this dispatch's own touched paths passes, and the
  complete gate set is explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`) rather than invoked independently here.
- At that close, `bash .claude/scripts/verify-deploy.sh` is no worse than the figure Phase 1
  recorded against this task's starting commit — compared per-check against that recorded
  baseline, never against an absolute clean pass and never against a baseline inherited from
  dispatch prose.

---

## Testing & Validation

- [ ] A due task queues exactly one scribe pass (one carrier, one `aux_pending` entry); a
      not-due task queues zero and makes no agent call.
- [ ] The pre-check fires on both completion paths, which funnel through the one
      `update-task-status.sh postflight` transition site.
- [ ] A forced pre-check or dispatch failure leaves the task `[COMPLETED]` with an
      `issue-record.sh` entry, blocking nothing.
- [ ] Emitting a `scribe-pass` row moves no escalation or inspection counter.
- [ ] Drafts land under `specs/{NNN}_{SLUG}/scribe/`; nothing reaches GitHub.
- [ ] `verify-deploy.sh` at the orchestration close is no worse than the Phase 1 record.

## Artifacts & Outputs

- `agent-system/extensions/core/agents/scribe-agent.md`
- `agent-system/extensions/core/skills/skill-scribe/SKILL.md`
- `agent-system/extensions/core/commands/scribe.md`
- `agent-system/extensions/core/scripts/postflight-scribe-pass.sh`
- `agent-system/extensions/core/scripts/tests/test-postflight-scribe-pass.sh`
- `specs/928_add_scribeagent_and_a_pertask_postflight_documenta/records/verify-deploy-baseline.md`
- Registration edits to core's `manifest.json` and `merge-sources/claudemd.md`

## Rollback/Contingency

Phases 2-4 are additive source-store edits committed per green sub-step, so reverting means
reverting those commits — no working-tree discard is required. For a defensive checkpoint before
Phase 3's engine-script edits, use `bash .claude/scripts/git-snapshot.sh 928 --no-revert`, which
is durable without reverting the working tree; a genuine rollback instead follows
`context/contracts/recovery.md`'s rollback rung for the correct invocation shape, including its
out-of-scope override flag. If Phase 3's seam proves unworkable, the Phase 2 artifacts stand on
their own: `/scribe N` runs the pass on demand with no postflight anchoring, a usable partial
outcome rather than a dead end.
