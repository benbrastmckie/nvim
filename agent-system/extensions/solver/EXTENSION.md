## Solver Extension

SMT solver development support for both z3 and cvc5. A hybrid: a real `task_type` plus two
dispatchable agents, and a context tree any OTHER task type reaches via Context Pointers below.

### Task-Type Routing

For work whose deliverable IS the solver interaction itself (writing or debugging a constraint
encoding, choosing between backends, tuning an instantiation strategy):

| Task Type | Research Agent | Plan Agent | Implementation Agent |
|-----------|-----------------|------------|-----------------------|
| `solver` | solver-research-agent | planner-agent | solver-implementation-agent |

A `.claude-extensions.json` already registering a `z3` key keeps it dispatchable: the manifest
declares a duplicate `z3` entry under each `routing_agents` op, naming the same two agents. A
new description naming `z3` also resolves to `task_type: "solver"` via `keyword_overrides.solver.aliases`.

### Context Pointers

Read-on-demand, not eager-loaded. A task of ANY type — the motivating case is `lean4`, when a
proof task needs an SMT encoding for a sub-goal — reaches this context directly by `Read`ing the
paths below, without ever touching `task_type` or routing:

- `context/project/solver/README.md`
- `context/project/solver/domain/cloud-offload.md`
- `context/project/solver/domain/solver-apis.md`
- `context/project/solver/domain/backend-selection.md`
- `context/project/solver/domain/smt-patterns.md`
- `context/project/solver/patterns/constraint-generation.md`
- `context/project/solver/patterns/bitvector-operations.md`
- `context/project/solver/patterns/quantifier-instantiation.md`
- `context/project/solver/patterns/resource-limits.md`

**Which is which, concretely**: a `lean4` task needing an SMT encoding for one sub-goal reads
the pointers above and stays `task_type: "lean4"` — the solver content is a capability it
consumes, not a reason to re-type the task. A task whose own deliverable IS the solver
interaction takes `task_type: "solver"` and dispatches to the two agents above.

### Shape

Unlike `git`/`sapience` (pure capability extensions: `routing_exempt: true`, `task_type: null`,
no `routing_agents`), this is a **hybrid**: a real `task_type` and `routing_agents` block,
because a solver-interaction deliverable needs to dispatch somewhere. Provides: two agents, two
skills, a context tree, this merged `CLAUDE.md` section, and the Cloud Offload scripts below.
Deliberately does not provide: commands, hooks, a settings fragment.

### Cloud Offload

`solver-offload-{preflight,run,reap,snapshot}.sh` plus five `lib/solver-offload-*.sh` libraries
provision a rented machine, build one Lake target there, and bring its outputs home into the
local Lake cache — see `context/project/solver/domain/cloud-offload.md` for the adapter seam,
the two-sided guard, the fingerprint, and the warm image.

### Installation

A repository with an orphaned `z3` manifest key (pre-rename) should uninstall it and load
`solver` fresh (picker, or `bash .claude/scripts/deploy-headless.sh`); a task already carrying
`task_type: "z3"`, or a new description naming `z3`, both still resolve either way, via the
manifest's duplicate routing key and `keyword_overrides.solver.aliases` respectively.
