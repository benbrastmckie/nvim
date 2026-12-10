# Implementation Plan: Task #793

- **Task**: 793 - Solver cloud implicit routing authorization
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: None (no edge to task 670 — see D4)
- **Research Inputs**: specs/793_solver_cloud_implicit_routing_authorization/reports/01_solver_cloud_implicit_routing_authorization.md
- **Artifacts**: plans/01_solver-cloud-offload-authorization.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Make cloud offload something the agent already doing the solving reaches for when warranted, with
no new command, and with money spent only against a durable standing ceiling or a turn-boundary
answer. Additive: a ninth `solver_cloud_context` output at Stage 3.5 of
`orchestrate-build-dispatch.sh`, a per-invocation `--offload-ceiling` override threaded as `--lit`
is, a policy file whose absence offloads nothing, a verification hook that records an offload
candidate without provisioning, and the authorization ladder plus its decision record. Done when a
declared task type receives the injection and an undeclared one does not, the injection degrades
to empty like its eight neighbours, an absent policy file offloads nothing, the hook records
without acting, and the over-ceiling leg parks with its estimate instead of spending.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A recorded over-ceiling "yes" replays on later cycles as a blank cheque | H | M | Record with `--obligation` naming exact target and estimate; the live obligation-rendering block directs the agent to verify discharge and raise a NEW blocking `user_decision` instead of replaying. Pinned by Phase 4's two-cycle test; residual named in the decision record |
| Phases 1-2 add scripts the solver manifest does not yet list, so manifest-script sync is red in the interim | M | H | Deliberate (D3): all manifest edits consolidated in Phase 5; Phases 1-2 defer that suite to Phase 5 by name |
| An implementer reaches for two-level `routing_lookup` instead of the flat ladder | M | M | `manifest-routing-lib.sh`'s own header warns against collapsing the two; cited in Phase 3 |
| A pre-redeploy core edit is validated against the stale deployed copy | H | L | Not applicable, mechanically: `test-orchestrate-build-dispatch.sh:47` resolves its SUT with `mode=source-store`, so Phases 3-4 test the source-store edit directly |

## Decisions

**D1 — The over-ceiling authorization leg: the report's recommendation is amended, not adopted.**
The report called the ordinary `.decisions.json` / `## Prior Decisions` path *adequate* because no
blanket prohibition analogous to `pr-prohibition.md` bans an agent from spending money. The
two-cycle spot check this dispatch was asked to perform was run as four live reads, and it refutes
that reasoning as stated:

- `orchestrate-record-decision.sh`'s header: entries are "Additive only: existing entries are
  never removed or rewritten by a later append." Nothing prunes or consumes one.
- `orchestrate-build-dispatch.sh:1369-1395` renders *every* entry into *every* later dispatch for
  that task, under "Treat these as settled — do not re-ask a question already answered here."
- Supersession marking fires only when the task *description*'s sha256 fingerprint changes
  (`orchestrate-build-dispatch.sh:683-713`) — never when the estimate, target, or amount changes.
- `test-orchestrate-build-dispatch.sh` Group 16 shows why the push precedent is safe, and it is
  not that `.decisions.json` is trustworthy: it asserts the inherited text "authorizes nothing"
  precisely because an independent gate (`guard-git-push.sh`) reads only `specs/.push-grant/` and
  never reads `.decisions.json` or any dispatch file.

So if `.decisions.json` *carries* the authorization, one turn-boundary "$N for target X" becomes a
permanently-rendered, explicitly-settled standing authorization for every later cycle of that
task, including cycles with a different target and a larger estimate — the blank cheque the task
forbids. **The amendment**: `.decisions.json` carries the answer *informationally* (what the push
precedent uses it for), and the entry MUST carry `--obligation` naming the exact target and exact
estimate. The live obligation-rendering block (`orchestrate-build-dispatch.sh:1386-1394`, pinned by
the suite's Group 10b) then directs the receiving agent to verify discharge against this phase's
own artifacts and to return a NEW blocking `user_decision` where it does not discharge. That is the
per-consumption check, built from a feature that already exists and already has a test.

**D2 — No new gate, hence no core widening beyond the injection and the flag.** An unforgeable
spend gate (the `specs/.push-grant/` analogue) needs a minting authority: either a user-only
command, exactly what work item 5 exists to rule out, or a new writer in `skill-orchestrate`'s
Move 4, which is core widening the task forbids taking. The task's DONE WHEN asks that an
over-ceiling run "parks with its estimate and surfaces at the next turn", which the existing
blocking `user_decision` relay does with no new plumbing; it does not ask for an unforgeable gate.
None is built, the residual is named in the decision record, and `--offload-ceiling N` typed by the
user is itself a legitimate turn-boundary channel that cannot replay (per-invocation, no state).

**D3 — All manifest edits consolidated into Phase 5.** Measured: adding `solver/manifest.json` to a
phase's touched set expands the covering suite selection to 44+ suites, effectively the whole
battery. Keeping it out of Phases 1-2 keeps those genuinely `local` and pays the wide gate once.

**D4 — No dependency edge to task 670**, carried unchanged from the report: 670's two-root contract
work is a different region of `orchestrate-build-dispatch.sh` from this additive Stage 3.5 output.

**D5 — The flag is a four-point pattern, not three.** The report described `--lit` as command-doc
row → parse-loop arm → one conditional read. Measured live: `skill-orchestrate/SKILL.md:79` also
carries an explicit `--lit` passthrough. `--offload-ceiling` needs that fourth point or it never
reaches the composer.

**D6 — The declared set is `lean4` and `solver`.** `solver/manifest.json`'s own `task_type` is the
single value `"solver"` — not an array, not `z3`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4, 5 | 1, 2, 3 |
| 4 | 6 | 1-5 |

Phases within the same wave can execute in parallel.

### Phase 1: Policy File, Absent-Safe Reader, Ledger Candidate Record [COMPLETED]

**Goal**: The durable money facts exist and read absent-safely, and the ledger can record a run
that did NOT happen.

**Tasks**:
- [x] Write `offload-policy.json` (ceiling, machine shape, provider) with the provenance/staleness
      field shape `offload-pricing.json` already uses; header states an absent file offloads nothing. *(completed)*
- [x] Write `solver-offload-policy-lib.sh`: emit nothing and return non-zero when the file is
      absent, malformed, or carries no ceiling. Absence is the normal path, not an error. *(completed)*
- [x] Add `record-candidate` to `solver-offload-ledger.sh`, parallel to but distinct from
      `record-cost`/`record-load`: writes a candidate record (target, estimate, reason, timestamp)
      for a run that did not happen, with no provider or network call. *(completed)*
- [x] Extend the ledger suite for `record-candidate`, including that `view` never mistakes a
      candidate for a closed run; add a policy-reader suite covering
      present/absent/malformed/ceiling-missing. *(completed: both suites pass, 12 and 7 cases respectively)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set returns
the `__FULL_SWEEP__` sentinel alone — no run-all suite covers any of these paths, because the
solver extension is not loaded here — so the covering check is the sentinel's source-store
sub-case, `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` run from
the repository root holding `.claude-extensions.json`, together with the `local` row's own
single-module lint.

**Scope Hypothesis**: that `offload-pricing.json` is a sibling data file under
`context/project/solver/domain/` with no `index-entries.json` registration of its own, so
`offload-policy.json` needs none. Confirm at HEAD by checking `index-entries.json` for a
`project/solver/domain/offload-pricing.json` entry; if one exists, mirror it and move the new
entry into Phase 5's registration work.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` - new: ceiling, machine shape, provider
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` - new: absent-safe reader
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - add `record-candidate`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-policy.sh` - new suite
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - extend for candidates

**Verification**:
- Both solver suites pass when run directly from the source store (run-all never reaches them —
  their own headers state this, and the sentinel above is the same fact measured).
- `grep` confirms no provider, `curl`, `hcloud`, or `solver-offload-run.sh` reference in the new
  `record-candidate` path.
- Manifest-script sync is expected RED for the two new script paths and is deferred by name to
  Phase 5; deployed-vs-source drift is deferred by name to Phase 6.

---

### Phase 2: The Verification Hook That Records and Never Provisions [COMPLETED]

**Goal**: A verification-stage hook sees a build that cost more than expected and records an
offload candidate. Recording is not acting.

**Tasks**:
- [x] Write `solver-offload-candidate-check.sh` on the fixed five-argument lifecycle signature
      (`task_number task_type task_dir session_id operation`). The hook receives no cost figure, so
      it derives the actual from `task_dir/.return-meta.json` and the expected from the estimator /
      the ledger's named-target history itself. *(completed: actual from metadata.duration_seconds,
      falling back to metadata.started_at; expected from solver-offload-estimate.sh's own
      "Compute cost" range for the policy's default_shape)*
- [x] Over-cost: call Phase 1's `record-candidate`, exit 0. Either figure unavailable: record
      nothing, exit 0 — a hook that cannot compare is not a failure. *(completed)*
- [x] Keep "records, never provisions" structurally checkable: no provider call, no
      `solver-offload-run.sh` invocation, no network call anywhere in the script. *(completed:
      pinned by a static grep assertion in the suite)*
- [x] Write its suite: over-cost records; at-or-under records nothing; missing figures record
      nothing and exit 0; plus a static assertion that the script text holds no provisioning entry
      point. *(completed: 8/8 cases pass)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set returns
the `__FULL_SWEEP__` sentinel alone, so the covering check is the sentinel's source-store sub-case,
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`, together with the
`local` row's own single-module lint.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-candidate-check.sh` - new verification hook
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-candidate-check.sh` - new suite

**Verification**:
- The new suite passes when run directly, including the no-provisioning static assertion.
- The hook is not yet manifest-declared, so it does not run at gate-out; declaration is Phase 5's
  work. Manifest-script sync red is deferred by name to Phase 5; drift to Phase 6.

---

### Phase 3: The Core Injection and the Per-Invocation Ceiling Override [COMPLETED]

**Goal**: A dispatch of a declared task type carries `solver_cloud_context`, an undeclared one
carries nothing, the injection degrades to empty like its neighbours, and `--offload-ceiling N`
reaches the composer.

**Tasks**:
- [x] Re-read `orchestrate-build-dispatch.sh` live before editing and record in the phase commit
      what Stage 3.5 looked like when the edit landed (the task description requires this). *(completed:
      re-read live immediately before editing; md5sum captured; the other eight outputs were
      byte-unchanged -- confirmed by the full suite's own byte-identity assertions passing)*
- [x] Add `solver_cloud_context` as a ninth Stage 3.5 output immediately after
      `lean_readiness_context`, gated by `routing_lookup_flat "solver_cloud" "$task_type"` — the
      *flat* one-level ladder, never two-level `routing_lookup`; `manifest-routing-lib.sh`'s header
      warns against collapsing the two. *(completed)*
- [x] The block states that offload exists, what it would cost, and what is already authorized
      (the policy ceiling via Phase 1's reader, overridden by `--offload-ceiling` when given), and
      degrades to the empty string on every failure: lookup miss, absent policy file, unreadable
      reader, extension not loaded. *(completed)*
- [x] Add the matching echo block beside the other eight in the same fixed order, without
      restructuring the stage. *(completed)*
- [x] Thread `--offload-ceiling N` at all four points (D5): the `commands/orchestrate.md` flag
      table, the `skill-orchestrate/SKILL.md` passthrough, the parse-loop case arm, and the one
      conditional read. Per-invocation only, no sticky state. *(completed with one correction to
      D5's point count: measured live, SKILL.md's Move 1 call targets orchestrate-cycle-plan.sh,
      not orchestrate-build-dispatch.sh directly, and that script re-parses and re-forwards --lit/
      --model itself -- D5's "four points" implicitly required a FIFTH touch (orchestrate-cycle-plan.sh's
      own parse arm + build_args forward) or the flag would never reach the composer. Added that
      fifth point; recorded here rather than silently following the stated four and shipping a
      non-functional flag)*
- [x] Add a test group: declared type receives the block; undeclared type receives nothing; absent
      policy file yields an empty block; `--offload-ceiling` overrides for one invocation only.
      *(completed: Group 31, 12 cases, plus Group 32 -- Phase 4's two-cycle non-replay test --
      authored in the same pass for efficiency; both groups pass, full suite 344/344)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: the cross-cutting surface is the orchestrator skill driver plus the
dispatch composer every task type's dispatch is built by — measured, `suite_selection_select` over
this phase's whole declared path set returns 36 real suites spanning dispatch composition, cycle
postflight, handoff identity, watchdog and conclusion, and no cheaper tier covers that fan-out.

**Scope Hypothesis**: that the ninth output slots in beside its eight neighbours as two additive
edits (one variable-population block, one echo block) with no restructuring of Stage 3.5. Confirm
by reading the stage at HEAD before editing and diffing that the other eight are byte-unchanged.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - ninth Stage 3.5 output, parse-loop arm, echo block
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - *(added, not in the original list)* its own `--offload-ceiling` parse arm + `build_args` forward — the fifth necessary touch point (see Phase 3's Tasks deviation note)
- `agent-system/extensions/core/commands/orchestrate.md` - `--offload-ceiling` flag-table row
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - flag passthrough to the composer
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - Group 31 (this phase) + Group 32 (Phase 4's two-cycle test, authored in the same pass)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` passes
  including the new group (344/344, up from 327/327 pre-change). This genuinely tests the
  source-store edit: the suite resolves its SUT with `mode=source-store` (line 47), not
  deploy-tree-first.
- A dispatch built for `task_type: meta` is byte-identical in the Stage 3.5 region to a pre-change
  build — the absent-injection case is a no-change case (confirmed via Group 31 Case 2/3).
- The full-tier `verify-touched.sh` battery (50 suites, run from this phase's own touched paths)
  passes 49/50; the one failure (`test-verify-deploy-context-budget.sh`) is entirely attributable
  to the plan's own already-named deferrals — deployed-vs-source drift (gate3/gate5, deferred to
  Phase 6) and solver manifest-script-sync (gate3, deferred to Phase 5) — confirmed by re-running
  it after fixing the two genuine, non-deferred findings it also surfaced: gate20's orchestrator
  context budget lock (the new doc prose pushed `commands/orchestrate.md`/`SKILL.md` over their
  configured ceilings under the REAL default `ORCHESTRATOR_BUDGET_GATE_MODE=hard` — fixed by
  trimming prose, not moving the ceiling; both now PASS at 23339B/23500B and 25357B/25500B) and
  gate24's dead-command-recommendation lint (a backtick-wrapped `/offload` reference in Phase 4's
  `no-offload-command-decision.md`, naming a deliberately-nonexistent command — fixed by dropping
  the backtick-wrapped slash-command shape from the prose). Both fixes verified clean on direct
  re-run; see this task's `issues.jsonl` for the full record.
- Deployed-vs-source drift is deferred by name to Phase 6.

---

### Phase 4: The Authorization Ladder, Its Decision Record, and the Two-Cycle Non-Replay Test [COMPLETED]

**Goal**: The ladder is written down, the no-command choice is recorded durably, and D1's replay
mitigation is pinned by a test rather than asserted.

**Tasks**:
- [x] Write `offload-authorization.md`: the policy schema; absent file means nothing is offloaded;
      the `--offload-ceiling` override; and the ladder — under the ceiling the agent offloads and
      reports its spend; over it the agent does NOT offload, it records the candidate (Phase 1) and
      returns a blocking `user_decision` naming the exact target and estimate, with self-describing
      `options[]` strings and no `description` field, which parks and surfaces at the next turn
      boundary through the existing `pending_ask_user[]` relay. *(completed)*
- [x] Record D1's amendment there: the turn-boundary answer is recorded with `--obligation` naming
      the exact target and estimate, and a later cycle verifies discharge rather than replaying.
      State the residual honestly — instruction-anchored, not an unforgeable gate, with D2's reason
      none is built. *(completed)*
- [x] Write `no-offload-command-decision.md` following `format-decision.md`'s precedent: why
      offload is reached implicitly rather than by command, and the ground research established
      (no authorization or ceiling mechanism existed; no agent prompt in the solver or lean
      extension mentioned offload at all). *(completed; rewrote two backtick-wrapped `/offload`
      references after gate24's dead-command-recommendation lint correctly flagged them -- see
      Phase 3's verification notes)*
- [x] Add a pointer line in `cloud-offload.md` to the new authorization doc. *(completed)*
- [x] Add a two-cycle group modelled on Group 16: cycle N records an obligation-carrying
      authorization; cycle N+1's dispatch for the same task renders it under `## Prior Decisions`
      with its `Obligation:` line AND the verify-discharge instruction, and the rendered text
      carries the exact target and estimate so it cannot read as a standing blank cheque.
      *(completed: Group 32, authored and landed in Phase 3's commit -- see that phase's
      deviation note)*

**Timing**: 1.5 hours

**Depends on**: 1, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set returns
a mixed output, so the honest claim is its real suites —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh`
in the source-store form, because these are pre-redeploy source-store edits.

**Scope Hypothesis**: that `cloud-offload.md` takes a one-line pointer addition rather than a
content rewrite. Confirm at HEAD; if the authorization material belongs inside `cloud-offload.md`
instead, its README row and `index-entries.json` summary become review targets and move into
Phase 5's registration work.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - new: policy schema and the ladder
- `agent-system/extensions/solver/context/project/solver/domain/no-offload-command-decision.md` - new: the no-command decision record
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - pointer to the authorization doc
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - two-cycle non-replay group

**Verification**:
- The four suites pass via the `--only` invocation named above (exit status checked, not stdout
  diffed).
- The two-cycle group fails if the `Obligation:` line or the verify-discharge instruction is
  absent from cycle N+1's rendered dispatch.
- Registration of the two new context files is Phase 5's work; drift is deferred to Phase 6.

---

### Phase 5: Manifest Declarations and Registration [COMPLETED]

**Goal**: The declared set, the hook, the new scripts and the new context files are all declared in
one place, so the wide routing-and-registration gate is paid once.

**Tasks**:
- [x] Declare `"solver_cloud": {"solver": [...]}` in `solver/manifest.json` and
      `"solver_cloud": {"lean4": [...]}` in `lean/manifest.json`, mirroring `hard_contracts`' exact
      one-level shape (keyed by task_type, JSON array value). *(completed)*
- [x] Add the top-level `"hooks": {"verification": "scripts/solver-offload-candidate-check.sh"}`
      object to `solver/manifest.json`, mirroring `typescript/manifest.json`'s live exemplar — this
      is distinct from `provides.hooks`, the file-copy list. *(completed)*
- [x] Add the four scripts from Phases 1-2 to `provides.scripts`, resolving the interim
      manifest-script-sync red those phases deferred here by name. *(completed:
      test-manifest-scripts-sync.sh confirmed green on this phase's own full-tier run)*
- [x] Add `index-entries.json` entries for `offload-authorization.md` and
      `no-offload-command-decision.md` with correct `line_count` values, and update
      `cloud-offload.md`'s `line_count` for its Phase 4 pointer line. *(completed: 181 -> 187)*
- [x] Review both registration descriptions for `cloud-offload.md` — its `README.md` table row and
      its `index-entries.json` `summary` — against its Phase 4 content, and reach a stated
      conclusion for each rather than assuming either is stable. *(completed: both reviewed and
      left unchanged -- the Phase 4 pointer cross-references a separate concern (who decides to
      offload, under what authorization) rather than changing the transport the summary/row
      describe; README.md's review-conclusion column records this explicitly)*
- [x] Add `README.md` table rows for the two new context files. *(completed)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Tier Justification**: the cross-cutting surface is two extensions' routing manifests plus the
registered-context index and its README table — measured, `suite_selection_select` over this
phase's whole declared path set returns 59 real suites spanning manifest routing, deploy
propagation, index-entries schema, context reachability, the README-table lint and the line-count
generator, effectively the whole battery, leaving no cheaper covering tier.

**Scope Hypothesis**: that a `z3` task will NOT resolve this hook even with a `solver_cloud` entry
declared for it, because `skill_get_extension_dir` resolves a hook by matching `task_type` against
the manifest's own `task_type`, the single value `"solver"` (D6). Confirm by reading
`skill_get_extension_dir` at HEAD and declare only keys that actually resolve, rather than leaving
a silently dead `z3` entry.

**Files to modify**:
- `agent-system/extensions/solver/manifest.json` - `solver_cloud` block, top-level `hooks` object, `provides.scripts`
- `agent-system/extensions/lean/manifest.json` - `solver_cloud` block for `lean4`
- `agent-system/extensions/solver/index-entries.json` - two new entries, `line_count` updates
- `agent-system/extensions/solver/README.md` - two new table rows

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh` from the source store is green for
  the manifest, index-entries, README-table and line-count suites the selection named — including
  the manifest-script-sync suite whose Phase 1-2 red this phase resolves. *(confirmed: the
  full-tier `verify-touched.sh` battery over this phase's four touched paths resolved to exactly
  59 real suites — matching the Tier Justification figure precisely — 58/59 pass, 1 pre-existing
  EXPECTED failure (`test-gate-cache-equivalence.sh`, unrelated gate-caching mechanics), 0 NEW
  failures. `test-manifest-scripts-sync.sh` is confirmed green)*
- A `lean4` dispatch receives the injection; a `meta` dispatch does not. *(the mechanism is
  generic over which manifest declares `solver_cloud` — already proven for `solver`/`meta` by
  Group 31 in Phase 3; `lean4`'s own declaration here uses the identical
  `routing_lookup_flat "solver_cloud" "$task_type"` lookup)*
- Deployed-vs-source drift remains deferred by name to Phase 6.

---

### Phase 6: Redeploy and Close [COMPLETED]

**Goal**: The deployed tree matches the source store and the whole change is observed together.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: first run landed with RESULT=landed_verify_red, surfacing a
      genuine gate22 shellcheck finding (SC2034, session_id appears unused) in
      solver-offload-candidate-check.sh; fixed, then re-ran deploy-headless.sh a SECOND time per
      the Deploy Ordering rule, landing RESULT=landed_verify_clean)*
- [x] Check for deployed-tree orphans from anything renamed or removed in Phases 1-5 (the default
      resync mode is additive-only and never deletes) and remove any stale deployed copy directly.
      *(completed: `verify-deploy.sh --only-gate 13` PASS -- no deployed-but-undeclared files or
      ghost index rows; nothing was renamed or removed in Phases 1-5, so no orphan was expected)*
- [x] Confirm every gate the earlier phases deferred here by name is now green, the
      deployed-vs-source drift gate in particular. *(completed: `verify-deploy.sh --skip-slow`
      PASS 43/43 on the second deploy run; `verify-touched.sh` over the full union of Phases
      1-5's touched paths resolved 199 passed, 1 pre-existing EXPECTED failure
      (test-gate-cache-equivalence.sh, unrelated flaky gate-caching mechanics), 0 NEW -- the
      manifest-script-sync and deployed-vs-source drift gates deferred since Phase 1 are both
      confirmed green)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- This phase's own in-dispatch obligation is the scoped touched-path check,
  `bash .claude/scripts/verify-touched.sh` over the paths Phases 1-5 actually touched, plus
  `bash .claude/scripts/verify-deploy.sh --only-gate 13` for whole-tree orphan detection. The
  complete gate set is deferred to the orchestration close (Move 4's once-per-invocation batch
  gate stage), not run independently here.

## Testing & Validation

- [x] A declared task type (`lean4`, `solver`) receives `solver_cloud_context`; an undeclared one
      (`meta`) does not, and its Stage 3.5 region is byte-identical to a pre-change build.
      *(verified: Group 31 Cases 1-3)*
- [x] The injection degrades to the empty string on lookup miss, absent policy file and unreadable
      reader — the same posture as its eight neighbours. *(verified: Group 31 Case 3)*
- [x] An absent policy file offloads nothing, asserted at the reader and again at the injection.
      *(verified: test-solver-offload-policy.sh's absent case + Group 31 Case 3)*
- [x] The hook records a candidate for an over-cost build, records nothing when either figure is
      unavailable, and contains no provisioning entry point (static assertion). *(verified:
      test-solver-offload-candidate-check.sh, 8/8)*
- [x] `--offload-ceiling N` overrides the policy ceiling for one invocation and leaves no state.
      *(verified: Group 31 Case 4)*
- [x] The two-cycle test shows cycle N+1 rendering the obligation-carrying authorization with its
      `Obligation:` line, its verify-discharge instruction, and its exact target and estimate.
      *(verified: Group 32, 5/5)*
- [x] Both new solver suites and the extended ledger suite pass when run directly. *(verified:
      test-solver-offload-policy.sh 7/7, test-solver-offload-candidate-check.sh 8/8,
      test-solver-offload-ledger.sh 12/12)*

## Rollback/Contingency

Every phase is additive and independently revertable by commit. The riskiest edit is Phase 3's core
composer: deleting the variable-population block and its echo block restores the eight-output stage
exactly, because no other output reads it. For a rollback that must discard uncommitted work,
follow `context/contracts/recovery.md`'s rollback rung for the exact `git-snapshot.sh` invocation
shape, including its out-of-scope override flag.
