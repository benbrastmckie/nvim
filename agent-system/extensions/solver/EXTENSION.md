## Solver Extension

SMT solver development support for both z3 and cvc5. The extension is a hybrid: it keeps a real
`task_type` and two dispatchable agents for solver-subject work, and additionally exposes its
context tree to a task of ANY OTHER type via Context Pointers below — neither `task_type` nor routing.

### Task-Type Routing

For work whose deliverable IS the solver interaction itself (writing or debugging a constraint
encoding, choosing between backends, tuning an instantiation strategy):

| Task Type | Research Agent | Plan Agent | Implementation Agent |
|-----------|-----------------|------------|-----------------------|
| `solver` | solver-research-agent | planner-agent | solver-implementation-agent |

A repository whose `.claude-extensions.json` already registers a `z3` key keeps that key
dispatchable: the manifest declares a duplicate `z3` entry under each of `routing_agents`'s
`research`/`plan`/`implement` ops, naming the same two agents. A new task description naming
`z3` also resolves to `task_type: "solver"` through `keyword_overrides.solver.aliases`.

### Context Pointers

Read-on-demand, not eager-loaded. A task of ANY type — the motivating case is `lean4`, when a
proof task needs an SMT encoding for a sub-goal — reaches this context directly by `Read`ing the
paths below, without ever touching `task_type` or routing:

- `context/project/solver/README.md`
- `context/project/solver/domain/solver-apis.md`
- `context/project/solver/domain/backend-selection.md`
- `context/project/solver/domain/smt-patterns.md`
- `context/project/solver/patterns/constraint-generation.md`
- `context/project/solver/patterns/bitvector-operations.md`
- `context/project/solver/patterns/quantifier-instantiation.md`
- `context/project/solver/patterns/resource-limits.md`

**Which is which, concretely**: a `lean4` task that needs an SMT encoding for one sub-goal reads
the pointers above and stays `task_type: "lean4"` throughout — the solver content is a
capability it consumes, not a reason to re-type the task. A task whose own deliverable IS the
solver interaction — a new constraint-generation pattern, a backend migration, a quantifier-
instantiation tuning pass — takes `task_type: "solver"` and dispatches to the two agents above.

### Shape

Modeled against the `git` and `sapience` extensions' own shape statements, with one structural
difference: `git` and `sapience` are pure capability extensions (`routing_exempt: true`,
`task_type: null`, no `routing_agents` block); this extension is a **hybrid** that keeps a real
`task_type` and a full `routing_agents` block, because the task whose deliverable IS a solver
interaction needs to dispatch somewhere. Provides: two agents, two skills, a context tree, this
merged `CLAUDE.md` section. Deliberately does not provide: commands, hooks, scripts, a settings
fragment.

### Installation

A repository whose `.claude-extensions.json` carries a `z3` key has an orphaned key once the
source directory is named `solver` — `scripts/check-consumer-freshness.sh` detects digest
staleness for a still-registered extension but has no repair path for a key resolving nowhere.
One-time action: uninstall the `z3` entry, then load `solver` (picker, or
`bash .claude/scripts/deploy-headless.sh`). A task already carrying `task_type: "z3"` stays
dispatchable through the manifest's duplicate `z3` routing key regardless of timing; a new
description naming `z3` resolves through `keyword_overrides.solver.aliases` either way.
