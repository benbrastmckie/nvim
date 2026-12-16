## Solver Extension

SMT solver development support for both z3 and cvc5. A hybrid: a real `task_type` plus two
dispatchable agents, and a context tree any OTHER task type reaches via Context Pointers below.

### Task-Type Routing

For work whose deliverable IS the solver interaction itself (writing or debugging a constraint
encoding, choosing between backends, tuning an instantiation strategy):

| Task Type | Research Agent | Plan Agent | Implementation Agent |
|-----------|-----------------|------------|-----------------------|
| `solver` | solver-research-agent | planner-agent | solver-implementation-agent |

A `.claude-extensions.json` already registering a `z3` key keeps it dispatchable (duplicate `z3`
routing entry, same two agents); a new description naming `z3` resolves to `task_type: "solver"`
via `keyword_overrides.solver.aliases`.

### Context Pointers

Read-on-demand, not eager-loaded. A task of ANY type — the motivating case is `lean4`, when a
proof task needs an SMT encoding for a sub-goal — reaches this context directly by `Read`ing the
paths below, without ever touching `task_type` or routing:

- `context/project/solver/README.md`
- `context/project/solver/domain/cloud-offload.md`
- `context/project/solver/domain/offload-pricing.md`
- `context/project/solver/domain/solver-apis.md`
- `context/project/solver/domain/backend-selection.md`
- `context/project/solver/domain/smt-patterns.md`
- `context/project/solver/patterns/constraint-generation.md`
- `context/project/solver/patterns/bitvector-operations.md`
- `context/project/solver/patterns/quantifier-instantiation.md`
- `context/project/solver/patterns/resource-limits.md`

**Which is which, concretely**: a `lean4` task needing an SMT encoding reads the pointers above
and stays `task_type: "lean4"`; a task whose own deliverable IS the solver interaction takes
`task_type: "solver"` and dispatches to the two agents above.

### Shape

A **hybrid**: a real `task_type` with `routing_agents`, two skills, a context tree, the Cloud
Offload scripts, and two hooks with their settings fragment. It provides no commands.

### Cloud Offload

**Solving runs on a rented machine, never here by an agent's choice**: `guard-local-solve.sh`
refuses it. Group small checks with `--batch-list`; replays run here. Only the operator lifts it
(`--solve-local`). See `domain/offload-authorization.md`, "The Guard", for `solve-targets.json` too.

`solver-offload-{preflight,run,reap,snapshot,ledger,estimate}.sh` plus six
`lib/solver-offload-*.sh` libraries provision a rented machine, build one Lake target, bring
outputs home, and model cost (price table, ledger, never-fabricated range estimate,
break-even) -- see `context/project/solver/domain/cloud-offload.md` (adapter seam, guard,
fingerprint, warm image, Cost Model section).

### Installation

A repository with an orphaned `z3` manifest key (pre-rename) should uninstall it and load
`solver` fresh (picker, or `bash .claude/scripts/deploy-headless.sh`); a task already carrying
`task_type: "z3"`, or a new description naming `z3`, still resolves either way via the
manifest's duplicate routing key / `keyword_overrides.solver.aliases`.
