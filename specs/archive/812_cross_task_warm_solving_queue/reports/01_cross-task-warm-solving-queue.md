# Research Report: Task #812

- **Task**: 812 - Cross task warm solving queue
- **Started**: 2026-12-13T15:47:00Z
- **Completed**: 2026-12-13T16:30:00Z
- **Effort**: ~45 minutes
- **Dependencies**: 810 (multi-target-per-run, completed), 827 (offload refuse-and-bound, completed)
- **Sources/Inputs**: Codebase (`agent-system/extensions/{core,solver}/`), archived task summaries
  for 810 and 827, live solver-offload run records under `~/.local/state/solver-offload/runs/`,
  `specs/state.json`, `specs/TODO.md`
- **Artifacts**: this report
- **Standards**: report-format.md, subagent-return.md

## Executive Summary

- Both named dependencies (810, 827) are already complete. Task 810's own summary explicitly
  instructs this task's research to re-check its premise against what 810 actually shipped — this
  round performs that check and finds the premise only **partially** holds: multi-target-per-run
  solves "many Lake targets inside one task's own offload call," not "targets named across
  separately-dispatched tasks in the same batch."
- A previously-undocumented-to-this-task constraint changes the design space:
  `no-offload-command-decision.md` records a standing, deliberate ruling that the offload-vs-local
  choice is reached **implicitly and live**, by whichever agent is already running a build, once
  it can observe that build's own progress — never pre-decided at plan-composition time. This
  means a plan file can name *which Lake target* a phase builds, but not *whether that build will
  be offloaded*; that call is data-dependent and made during implementation. A pre-dispatch
  collection design that assumes a harvestable "will-offload" list at plan time conflicts with
  this ruling and would need to either work around it or reopen it.
- The Context Flatness Constraint (`skill-orchestrate/SKILL.md`) binds the **orchestrator lead's
  own turn loop** — it must never itself `Read`/`Grep` `plans/*.md`. It does **not** bind a Bash
  script the lead invokes: `orchestrate-cycle-postflight.sh` already performs sanctioned reads "on
  this skill's behalf," and `plan-file-scope-harvest.sh` already formalizes a different
  plan-format.md field (`Files to modify`) into a flat, state.json-carried value the lead reads
  instead of the plan itself. The same pattern is available for a new, analogous field — there is
  no structural blocker to collection happening in a script, only the harder data-dependency issue
  above.
- Empirically: every historical cloud-sited solving target recorded on this machine (6 run
  records spanning tasks 808, 810, 826, 28, 39, plus ad hoc proof runs) targets the **same**
  consuming repository and root package (`LogosAgentSystems` in `~/Projects/Sapience/
  sapience-hackathon`), and no two runs' `opened_at`/`closed_at` windows overlap — there is no
  observed instance, yet, of two tasks needing the cloud transport at the same time. There are
  currently zero active `solver`-typed or `lean4`-typed tasks in `specs/state.json`.
- The account's own capacity ceiling (a dedicated-vCPU limit recorded at 19, against a `ccx43`'s
  16 vCPU per `offload-pricing.json`) leaves no room for two full-size rented machines at once
  regardless of what this task builds — the economic case here is about avoiding serial
  provision/teardown overhead across a sequence of calls, not about enabling parallelism.

## Context & Scope

The task asks to drain a whole orchestrate batch's cloud-sited solving work through one warm
rented machine instead of one provision/teardown per target, and names four open design
questions: (1) where cross-task collection happens given the Context Flatness Constraint, (2) how
a warm machine's lifetime is bounded and who disposes of it across several dispatches, (3) how the
replay gate works across a sequence, (4) what happens when one target in the sequence fails. It
also asks this round to establish, before building anything, whether 810's multi-target-per-run
already makes a scheduler unnecessary.

This round re-read `context/project/solver/domain/cloud-offload.md` in full (both the deployed and
source-store copies, no diff found), the archived summaries for 810 and 827, the solver-offload
run-state records on disk, `no-offload-command-decision.md`, the Context Flatness Constraint and
aux_dispatch mechanics in `skill-orchestrate/SKILL.md` / `orchestrate-cycle-plan.sh`, the Stage 3.5
`solver_cloud_context` injection in `orchestrate-build-dispatch.sh`, and
`plan-file-scope-harvest.sh` as a working precedent for mechanically extracting a structured plan
field without the lead ever reading plan prose.

## Findings

### Codebase Patterns

- **Multi-target-per-run (810) is scoped to one run, one `--repo`, one `--package`.**
  `solver-offload-run.sh --repo DIR --package ROOTPKG --target T [--target T ...]` requires `--repo`
  and `--package` explicitly every call (`.claude/scripts/solver-offload-run.sh:63,102,117,135,203`)
  — there is no default and no notion of "whichever repo the caller happens to be in." One
  rented machine builds the whole `--target` list via a single `lake build --package <RootPkg>
  <targets...>` invocation; the verify step replays the same list and is all-or-nothing across it
  (`cloud-offload.md`'s "The Run Script" / "Several targets, one machine" sections). This is
  exactly the economy the operator wants, but only for a target list known to **one caller** at
  the time it invokes the script.
- **`--run-id` resumption is crash recovery, not stacking.** Re-invoking with the same `--run-id`
  resumes at the first *incomplete* step of the nine-step `preflight -> ... -> destroy` sequence
  (`cloud-offload.md` "The Run Script"). There is no flag to pause before `destroy` and accept a
  new target list against the still-live machine — the dispatch's own "WHAT ALREADY EXISTS" framing
  is accurate and confirmed by reading the script: no `--keep-warm`/`--no-destroy` option exists.
- **Disposal is already correctly unified, but per-call.** `dispose_owned_by_label` (
  `lib/solver-offload-dispose-lib.sh`) is the single disposal authority behind all three places
  this transport tears a resource down (run script's `EXIT` trap, snapshot script's `EXIT` trap,
  the reaper's per-run loop), with a label-scoped `provider_list_owned` query that treats an
  empty/unparseable cached id as "go verify," never as "nothing to destroy." This guarantee is
  sound **for the lifetime of one process**. Nothing in the transport extends it across several
  independent processes attaching to the same still-warm machine over time — if a design wants a
  machine to outlive the one call that created it, a *new* ownership/liveness concept is needed;
  none exists today to repurpose.
- **The offload decision is deliberately implicit and live, not plan-time.**
  `context/project/solver/domain/no-offload-command-decision.md`'s Decision section: "an agent
  already doing solver/Lean work receives `<solver-cloud-context>` in its own dispatch... and
  decides, in context, whether offloading the build it is about to run is warranted," specifically
  "once it is actually running the build and can see its own progress." This was a deliberate
  rejection of a dedicated offload command and of any pre-emptive, user- or plan-level decision.
  A plan phase can still *override* the resolved default site for itself (`orchestrate-build-
  dispatch.sh`'s `solver_cloud_context` Branch 2 text: "A plan phase may override this resolved
  site for itself alone by stating its own site explicitly"), so a plan CAN say "this phase solves
  in the cloud" — but whether a plan actually declares this, versus leaving it to the default
  ladder, is not guaranteed, and even when it does, the target names and the override are prose
  inside the plan file today, not a structured field anything mechanically harvests.
- **The Context Flatness Constraint binds the lead's own context, not every script it invokes.**
  `skill-orchestrate/SKILL.md`'s "MUST NOT (Context Flatness Constraint)" section: "Never read
  `reports/*.md`, `plans/*.md`... during the loop — `orchestrate-cycle-postflight.sh` performs
  every sanctioned read on this skill's behalf." This is an existing, working precedent: a
  deterministic script performs a read the lead itself must not, and returns only a derived,
  safe summary into the lead's context. `plan-file-scope-harvest.sh` is the second working
  precedent, of the same shape, for a different field: it "formalizes an already-universal
  convention (see `plan-format.md`'s 'Files to modify' per-phase field)... emitting a JSON array
  of strings," consumed via `state.json`'s `file_scope`, which `orchestrate-build-dispatch.sh`
  already flattens into each dispatch file's `Territory` JSON block (confirmed live in this very
  dispatch's own `## Territory` section, which lists three concurrent siblings' `file_scope`
  entries without the lead ever opening their plans). **There is no structural blocker to a new,
  analogous harvested field** (e.g. "Cloud Offload Target" per plan-format.md, harvested the same
  way) being read by `orchestrate-build-dispatch.sh` and merged across `concurrent_siblings` before
  dispatch, in the same way `file_scope` already is. The harder problem is the data-dependency one
  above, not this one.
- **The Stage 3.5 injection site (`orchestrate-build-dispatch.sh`'s `solver_cloud_context`, output
  7) already computes per-dispatch, policy-driven solver guidance and already threads
  `concurrent_siblings`-shaped data into other outputs (Territory) at the same composition point.**
  This is the natural seam for any cross-task advisory this task adds — it runs once per dispatch,
  already has the cycle's sibling-task list in scope, and already degrades byte-identically to
  today's render when nothing applies, matching every other Stage 3.5 output's "absent-safe"
  contract.
- **The orchestrator eager-load context budget is currently already over its own ceiling.**
  `specs/TODO.md` task 769 ("Bring the orchestrator eager-load budget back under baseline"):
  measured 75013 B against a 72700 B baseline, 2313 B over, unresolved. This budget governs static,
  eager-loaded `SKILL.md`/`commands/*.md`/`rules/*.md` prose — **not** the per-dispatch, dynamically
  computed Territory/`solver_cloud_context` JSON blocks, which are assembled fresh by
  `orchestrate-build-dispatch.sh` per call and never live in the eagerly-loaded set. A design that
  adds a new harvested field and merges it into the existing per-dispatch block (as above) does
  not touch this budget; a design that instead adds new *narrative* text to `SKILL.md` or a rule
  file to explain the new mechanism would, and should not, while task 769 remains open.
- **Account capacity forces near-total serialization regardless of what this task builds.** The
  dispatch's own stated constraint (dedicated-vCPU limit recorded at 19) and `offload-pricing.json`
  (`ccx43`: 16 vCPU, `hel1`, $0.4431/hr) agree that two full `ccx43`s (32 vCPU) do not fit under
  either figure. The existing `check-campaign`/headroom mechanism in `offload-authorization.md`'s
  Cumulative Ceiling section already charges an OPEN record's elapsed hours against a shared
  `owner`'s campaign rather than refusing outright, so two overlapping offload attempts under one
  identity are "ordinary," not blocked — but a *second, independent* identity's overlapping attempt
  would separately compete for the same small vCPU pool. Either way, the achievable win here is
  "one provision/teardown for a sequence of calls" rather than "N machines running at once."

### External Resources

None consulted — this is a self-contained codebase/architecture question; no external
documentation or tutorial informs the Context Flatness Constraint, the offload transport's own
shape, or this system's own prior design rulings, all of which are local decisions already
recorded in this repository.

### Generated/Derived Companion Surfaces

- **The deployed `.claude/` mirror vs. the source store.** This repository's `.claude-extensions.json`
  records `.claude/` as a disposable deploy artifact regenerated by `deploy-headless.sh` from
  `agent-system/extensions/{core,solver}/`. Any future implementation here touches **two**
  extensions' source trees at once (`core` for `orchestrate-cycle-plan.sh` /
  `orchestrate-build-dispatch.sh` / `skill-orchestrate/SKILL.md` / `plan-format.md`; `solver` for
  `solver-offload-run.sh` / `cloud-offload.md` / the dispose/runstate libraries), never the
  deployed mirror directly, then a redeploy to converge them — see
  `rules/source-store-deploy-boundary.md`.
- **`index-entries.json` / `README.md` line-count registrations in the solver extension.** Task
  810's own summary records these as a companion surface it had to regenerate twice during its own
  documentation phase whenever a registered file's line count changed. Any edit to
  `cloud-offload.md` or a touched script under the solver extension should expect the same
  regeneration step, not a hand-edited count.
- **`agent-system/extensions/core/context/config/orchestrator-context-budget.json`.** Not a
  machine-regenerated surface, but a hand-reviewed, currently-already-breached ceiling (task 769,
  open, unresolved) gating any NEW eager-loaded prose this task's plan might otherwise add to
  `SKILL.md`/`commands/orchestrate.md`/a rule file. As established above, the per-dispatch
  Territory/`solver_cloud_context` mechanism this report recommends extending is NOT eager-loaded
  and does not count against this ceiling; narrative additions to the always-loaded skill/command
  text would, and should route to a non-eager destination (mirroring task 769's own "route (a)
  relocation" ritual) rather than bump the baseline.
- No lint/registry coupling was found between `plan-format.md`'s field list and a generator that
  enumerates fields mechanically (`check-task-references.sh`/`validate-artifact.sh` check
  per-phase heading presence, not field content) — adding a new per-phase field to `plan-format.md`
  is additive prose plus a new harvester script, not a change to an existing generator's output
  shape.

## Recommendations

1. **Collection site**: resolve design question (1) by extending the already-proven
   `plan-file-scope-harvest.sh` pattern — a new, narrowly-scoped harvester script reading a new
   `plan-format.md` per-phase field (e.g. "Cloud Offload Target": repo, package, target name(s))
   — consumed by `orchestrate-build-dispatch.sh`'s existing Stage 3.5 `solver_cloud_context`
   output, merged across `concurrent_siblings` the same way `file_scope` already is. This keeps
   the orchestrator lead's own context flat (it never opens a plan), matching the Context
   Flatness Constraint's actual boundary (the lead's turn loop, not every script it calls).
2. **Scope the plan's ambition to what the implicit-decision ruling actually permits.** Because
   `no-offload-command-decision.md` keeps the offload-vs-local call live and implementation-time,
   the harvested plan-time field above can only ever be an *advisory* ("sibling task #N also
   builds a target against this same repo/package this cycle") — it cannot itself guarantee a
   merged single call, since whether either task actually offloads is still decided later, by each
   task's own implementing agent, independently. A full guarantee would require either reopening
   `no-offload-command-decision.md` (not recommended without new evidence that the implicit route
   is failing) or building a genuinely new live rendezvous mechanism (a shared, attach/detach
   warm-lease with its own idle-timeout and disposal owner, distinct from the per-call `EXIT`-trap
   guarantee that exists today). Recommend the plan phase treat the advisory version as the
   in-scope deliverable, and record the full lease mechanism as an explicitly deferred, evidence-
   gated follow-up rather than building it now.
3. **Gate the heavier mechanism on an observed, not hypothetical, collision.** No two solver-
   offload runs have ever overlapped in this system's own history, and no solver/lean4 task is
   currently active. Before investing in genuinely new warm-lease infrastructure (new ownership
   model, new idle-timeout disposal, new replay-gate-across-a-sequence semantics), recommend
   adding cheap observability — e.g. a note in the ledger or reaper output when two OPEN records
   share an overlapping window — and treating a real observed overlap (or an operator's explicit
   go-ahead) as the trigger to build the heavier mechanism, consistent with the task's own "DONE
   WHEN" clause allowing the honest outcome of recording why a scheduler is not yet justified.
4. Keep any new narrative explanation of this mechanism out of the eagerly-loaded
   `SKILL.md`/`commands/*.md`/rule-file set while task 769 (orchestrator budget overage) remains
   open; route it to a non-eager context file instead, following that task's own established
   relocation convention.

## Decisions

- The premise that "multi-target-per-run alone may already suffice" is **not fully true**: it
  solves within-task target lists, not cross-task collection, so this task is not pointless to
  pursue — but its realistic scope is narrower (an advisory merge) than the dispatch's original
  framing of a full warm-lease scheduler, for the implicit-decision reason found above.
- The collection site is a **script-level harvest feeding the existing Stage 3.5
  `solver_cloud_context` injection**, not a read performed by the orchestrator lead itself — this
  does not violate the Context Flatness Constraint, which scopes to the lead's own turn loop.
- The full persistent-warm-machine lifetime/disposal-ownership question (design items 2-4 in the
  original description) is **deferred pending an observed need**, not answered now: this research
  found no historical overlap and no currently active task that would exercise it, and the
  account's own vCPU ceiling bounds any real parallelism anyway.

## Risks & Mitigations

- **Risk**: a future plan reopens `no-offload-command-decision.md` casually to make pre-dispatch
  collection "simpler," discarding a deliberate prior ruling without new evidence.
  **Mitigation**: treat that decision as standing; scope 812 to the advisory-merge design that
  respects it, and require any reopening to follow that record's own "If This Decision Is
  Revisited" clause (state specifically what made the implicit route insufficient).
- **Risk**: territory collision. This cycle's own `concurrent_siblings` (tasks 809, 835, 836) touch
  `orchestrate-cycle-plan.sh`, `skill-orchestrate/SKILL.md`, and `orchestrate-cycle-postflight.sh`
  — all files a plan for 812 would also likely touch. **Mitigation**: re-read each file immediately
  before editing in a later phase (per this dispatch's own Territory concurrency note), and prefer
  `orchestrate-build-dispatch.sh` (not named in any sibling's `file_scope` above) as the primary
  edit site where the design allows it.
- **Risk**: building the heavier warm-lease mechanism speculatively, incurring real new disposal
  and billing-liability surface (a leaked dedicated instance bills hourly) for a scenario that may
  never occur at this system's actual task cadence. **Mitigation**: recommendation 3 above — gate
  on observed need.

## Context Extension Recommendations

- **Topic**: cross-task / cross-dispatch coordination patterns.
- **Gap**: `context/patterns/` has no existing document describing the "harvest a plan-time field
  into a flat, lead-safe value" pattern as a *named, reusable* technique — it currently exists only
  as two independent instances (`file_scope`/`plan-file-scope-harvest.sh` and the postflight
  handoff read) without a shared write-up a future task could find by name.
- **Recommendation**: if a plan for 812 adds a second instance of this pattern (the cloud-target
  harvester), consider extracting a short `context/patterns/plan-time-field-harvest.md` at that
  point, naming the shared shape (script formalizes an existing or new per-phase plan-format.md
  field; lead reads only the harvested, flattened value) so a third future consumer does not
  reinvent it independently.

## Appendix

- Searches/reads performed: `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  (Context Flatness Constraint, aux_dispatch mechanics), `orchestrate-cycle-plan.sh` (batch_width,
  aux_dispatch, Territory merge), `orchestrate-build-dispatch.sh` (Stage 3.5 outputs, Territory,
  `solver_cloud_context`), `.claude/context/project/solver/domain/cloud-offload.md` (full file,
  both pages), `no-offload-command-decision.md`, `plan-file-scope-harvest.sh`, archived summaries
  `specs/archive/810_multi_target_offload_run_one_warm_machine/summaries/01_...md` and
  `specs/archive/827_offload_run_refuse_and_bound/summaries/01_...md`, `specs/state.json` /
  `specs/TODO.md` (task 769 budget overage, zero active solver/lean4 tasks), live run records
  under `~/.local/state/solver-offload/runs/*/run.json` (`owner`, `target(s)`, `opened_at`,
  `closed_at` across 6 sampled records).
- Dispatch file: `specs/812_cross_task_warm_solving_queue/.dispatch/2.md`.
