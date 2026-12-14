# Decision: Cross-Task Target Collection Lives in a Script, the Merged Value Is Advisory, and the Warm Lease Is Deferred

## Decision

Collecting cloud-sited solving targets declared across the several tasks one `/orchestrate`
cycle dispatches happens in a harvester script plus the dispatch composer — never in the
orchestrator lead's own turn loop. The merged result is injected into each solver-typed
dispatch's `<solver-cloud-context>` block as an advisory: it names what another task in this
same cycle has declared, and decides nothing. No live, attach/detach warm lease that lets a
rented machine outlive the process that created it is built. A machine's lifetime remains the
lifetime of the one run process that provisioned it, and that process's `EXIT` trap remains its
sole disposal owner.

## Premise Re-Check: Does Multi-Target-Per-Run Already Make This Unnecessary?

No — only partially. Multi-target-per-run (`solver-offload-run.sh` accepting one or several
repeated `--target` flags, see `cloud-offload.md`'s run-script section) solves *within-task*
target lists: many Lake targets named inside one task's own offload call, built and torn down
through a single provision. It does not reach *across* separately-dispatched tasks in the same
`/orchestrate` batch, because each task's offload call is still its own independent provision
and teardown, invoked from its own dispatch, with no visibility into any sibling task's own
declared targets. The two layers compose and the second is not pointless: cross-task collection
and advisory surfacing is the real remaining gap multi-target-per-run leaves open.

## Collection Site, Argued Against the Context Flatness Constraint

The Context Flatness Constraint (`skills/skill-orchestrate/SKILL.md`) binds the orchestrator
lead's own turn loop: the lead must never itself `Read`/`Grep` a `plans/*.md` file. It does not
bind a Bash script the lead invokes as a subprocess — the lead reads that script's emitted flat
value, never the plan file the script read to produce it. `scripts/plan-file-scope-harvest.sh`
is a working precedent of exactly this shape: it formalizes the `Files to modify` per-phase
field into a flat value the lead consumes via `orchestrate-cycle-plan.sh`, never reading a plan
itself. The cross-task collection added here is a second instance of the same pattern, reading a
new `Cloud Offload Target` per-phase field instead, via `plan-cloud-target-harvest.sh`. The
reading of the plan happens once, inside a dispatched subprocess, per sibling task, per cycle —
the lead's own context never holds plan text.

## Why the Merged Value Can Only Be Advisory

`no-offload-command-decision.md` records a standing ruling that the offload-vs-local choice is
reached implicitly and live, by whichever agent is already running the build, once it can observe
that build's own progress — never pre-decided at plan-composition or dispatch-composition time.
A plan-time declaration of an intended cloud-sited solve is therefore a statement of intent, not
a guarantee that either task will actually offload; the agent running the build at
implementation time retains the call. The advisory rendered into `<solver-cloud-context>` says
this explicitly: another task scheduled this same cycle has declared a cloud-sited solve, a
single provision can carry several `--target` flags, and neither task is obliged to offload.
Overriding or reopening the implicit-decision ruling itself is out of scope for this decision;
the advisory design is built to respect it, not to work around it.

## The Serial-Queue Premise

The account's own dedicated-vCPU limit is recorded at 19 (research report,
`specs/812_cross_task_warm_solving_queue/reports/01_cross-task-warm-solving-queue.md`), against
a `ccx43`'s 16 vCPU (`offload-pricing.json`). That leaves no room for two full-size dedicated
machines rented at once. The design problem this task solves is therefore a serial queue against
one machine — draining several cloud-sited targets through one continuous warm sequence instead
of one provision/teardown per target — never a parallel fleet scheduled across several machines.
This is stated as a premise here rather than rediscovered by a future reader.

## Warm-Machine Lifetime and Disposal Owner

A warm machine's lifetime is the lifetime of the one run process that created it. That process's
`EXIT` trap, routed through `dispose_owned_by_label` (`lib/solver-offload-dispose-lib.sh` — the
single disposal authority behind all three existing teardown sites: `solver-offload-run.sh`'s
`EXIT` trap, `solver-offload-snapshot.sh`'s `EXIT` trap, and `solver-offload-reap.sh`'s own
per-run loop), is its disposal owner. No flag pauses the run script's nine-step sequence before
`destroy`, and no mechanism introduced by this task extends a machine's lifetime past its
creating process's exit. Today's reality is unchanged: "every target is a server this same run
creates and destroys within the hour" (`cloud-offload.md`); `--run-id` resumption is crash
recovery for an interrupted run, not a mechanism for stacking several independent runs onto one
already-warm machine. Any future escape hatch that lets a machine outlive the process that
created it must name a disposal owner before it is added — see
`context/project/solver/domain/cloud-offload.md`'s lifetime/disposal-owner section for the
specification and its guarding test.

## What Is Deliberately Not Answered Now

Two questions the task description named are explicitly out of scope for this decision and
belong to the deferred live warm lease, not to the advisory built here:

- **A replay gate spanning several runs.** Today's replay gate runs per run, immediately after
  unstage, over that one run's own target list. A gate spanning several stacked runs on one
  still-warm machine needs a lease concept this task does not build.
- **Cross-run failure accounting.** Whether a machine stays warm for the rest of a sequence after
  one target fails, and how that changes the batch's own failure accounting, is a question about
  a live sequence of runs sharing one machine — again, the deferred lease's concern, not the
  advisory's.

## If This Decision Is Revisited

Re-open this decision, and consider building the full attach/detach warm lease, only once an
actual cross-task overlap is observed: two cloud-sited solving targets, declared by different
tasks in the same `/orchestrate` batch, whose windows would genuinely benefit from sharing one
still-warm machine rather than each paying its own provision and teardown. The overlap report
added to `solver-offload-ledger.sh`'s `view` subcommand (see
`context/project/solver/domain/cloud-offload.md`'s lifetime/disposal-owner section) is the
observability mechanism that would surface such a case. Until one is seen, the advisory built
here is the whole mechanism, and building the heavier lease speculatively would add real
disposal-liability surface — a leaked dedicated instance bills hourly — for a scenario that may
never occur.
