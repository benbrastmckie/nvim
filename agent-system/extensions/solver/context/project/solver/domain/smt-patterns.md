# SMT Patterns and Tactics

SMT-LIB patterns, z3 tactics and their cvc5 equivalents (where they exist), and debugging
techniques for both backends.

## SMT-LIB Format

Both z3 and cvc5 can read/write SMT-LIB2 format for constraint exchange — the backend-neutral
target named in `solver-apis.md`.

### Basic Structure

```smt2
; Declare sorts
(declare-sort MySort 0)

; Declare constants/functions
(declare-const x Int)
(declare-const y Int)
(declare-fun f (Int) Int)

; Assert constraints
(assert (> x 0))
(assert (< y 10))

; Check satisfiability
(check-sat)

; Get model
(get-model)
```

### Converting Python to SMT-LIB

```python
# z3
import z3

x = z3.Int('x')
y = z3.Int('y')
solver = z3.Solver()
solver.add(x > 0)
solver.add(y > x)

# Export to SMT-LIB2
print(solver.sexpr())
```

```python
# cvc5 (native API)
import cvc5
from cvc5 import Kind

tm = cvc5.TermManager()
solver = cvc5.Solver()
x = tm.mkConst(tm.getIntegerSort(), "x")
solver.assertFormula(tm.mkTerm(Kind.GT, x, tm.mkInteger(0)))

# Export the last assertion; cvc5 does not expose a single Solver.sexpr()
# dump the way z3 does -- print each assertion individually, or drive
# cvc5 directly from SMT-LIB2 text (see Loading SMT-LIB below) when a
# full-script round trip is needed.
for a in solver.getAssertions():
    print(a)
```

### Loading SMT-LIB

```python
# z3
solver = z3.Solver()
solver.from_string("""
(declare-const x Int)
(assert (> x 0))
""")
result = solver.check()
```

```python
# cvc5 -- parse via the InputParser API, which drives an existing Solver
# object from SMT-LIB2 text (there is no z3-style `Solver.from_string`)
import cvc5

solver = cvc5.Solver()
solver.setOption("input-language", "smt2")
parser = cvc5.InputParser(solver)
parser.setStringInput(cvc5.InputLanguage.SMT_LIB_2_6, """
(declare-const x Int)
(assert (> x 0))
(check-sat)
""", "inline")
sm = parser.getSymbolManager()
cmd = parser.nextCommand()
while not cmd.isNull():
    cmd.invoke(solver, sm)
    cmd = parser.nextCommand()
```

## Common Tactics

z3 exposes a composable `Tactic`/`Goal` object model in Python. **cvc5 has no equivalent
user-facing tactic-combinator API** — its preprocessing pipeline is a fixed sequence controlled
by solver options (`setOption`), not composable Python objects. Where a named z3 tactic has a
cvc5 option-level equivalent, it is given below; where it does not, that is stated rather than
implied.

### Simplification

```python
# z3 -- basic simplification
z3.simplify(expr)

# z3 -- tactic form
t = z3.Tactic('simplify')
goal = z3.Goal()
goal.add(expr)
result = t(goal)
```

```python
# cvc5 -- basic simplification (native API; the one direct equivalent)
simplified = solver.simplify(term)
```

**Simplify options** (z3-specific `Tactic('simplify')` parameters; cvc5's own simplification is
not parameterized the same way):
- `som`: Sum of monomials form
- `sort_sums`: Sort sums
- `flat`: Flatten nested And/Or
- `arith_lhs`: Move arithmetic to LHS

### Propagation

```python
# z3
t = z3.Tactic('propagate-values')     # Propagate values
t = z3.Tactic('propagate-ineqs')      # Propagate ineqs (bounds)
```

No cvc5 Python-level equivalent; value and bound propagation happen internally during
`checkSat()` with no separate user-invocable tactic.

### Solving Equations

```python
# z3 -- Gaussian elimination for linear equations
t = z3.Tactic('solve-eqs')
```

No cvc5 Python-level equivalent exposed as a standalone step.

### Bit-Blasting

For bitvector reasoning, z3 exposes bit-blasting as an explicit tactic:

```python
# z3
t = z3.Tactic('bit-blast')                       # Convert bitvector to SAT
combined = z3.Then('bit-blast', 'sat')            # Then solve with SAT
```

cvc5 bit-blasts bitvector constraints internally as part of its own BV theory solver with no
separate user-invocable step; the `bitblast` SMT-LIB solver option tunes *when* it happens
(eager vs. lazy) but does not expose it as a composable tactic.

### Quantifier Elimination

```python
# z3
t = z3.Tactic('qe')          # Eliminate quantifiers (when possible)
t = z3.Tactic('qe-light')    # Light version
```

cvc5 performs quantifier elimination through CEGQI (see `quantifier-instantiation.md`) rather
than a separate elimination tactic; there is no cvc5 Python tactic object for this.

## Tactic Combinators (z3-specific)

```python
# Sequential
combined = z3.Then('simplify', 'solve-eqs', 'sat')

# Parallel (first to succeed)
combined = z3.OrElse('tactic1', 'tactic2')

# Repeat until fixpoint
repeated = z3.Repeat('simplify')

# Try tactic, use default if fails
combined = z3.TryFor('tactic', 1000)  # timeout in ms

# With parameter
combined = z3.With('simplify', som=True)
```

cvc5 has no combinator-object equivalent of `Then`/`OrElse`/`Repeat`/`TryFor`/`With`. The nearest
cvc5 analogue of "try with a bound, fall back if it fails" is `tlimit-per`/`rlimit-per`
(bound one `checkSat()` call, catch `unknown`, retry with different options) — see
`resource-limits.md`.

## Built-in Solvers / Logics

```python
# z3
solver = z3.Solver()                 # Default solver
solver = z3.SolverFor('QF_BV')       # Quantifier-free bitvectors
solver = z3.SolverFor('QF_LIA')      # Quantifier-free linear integer arithmetic
```

```python
# cvc5 -- logic is set on the Solver object, not chosen via a factory function
solver = cvc5.Solver()
solver.setLogic('QF_BV')             # Quantifier-free bitvectors
solver.setLogic('QF_LIA')            # Quantifier-free linear integer arithmetic
solver.setLogic('ALL')               # No logic restriction (cvc5-specific convenience)
```

**Common logics** (shared SMT-LIB logic names; both backends accept the same strings):

| Logic | Description |
|-------|-------------|
| QF_BV | Quantifier-free bitvectors |
| QF_LIA | Quantifier-free linear integer arithmetic |
| QF_LRA | Quantifier-free linear real arithmetic |
| QF_NIA | Quantifier-free nonlinear integer arithmetic |
| LIA | Linear integer arithmetic with quantifiers |
| BV | Bitvectors with quantifiers |

## Debugging Techniques

### Unsat Core

Find minimal conflicting constraints.

```python
# z3
solver = z3.Solver()
solver.set('unsat_core', True)

a = z3.Bool('a')
b = z3.Bool('b')
solver.assert_and_track(x > 0, a)
solver.assert_and_track(x < 0, b)

if solver.check() == z3.unsat:
    core = solver.unsat_core()
    print(core)  # [a, b]
```

```python
# cvc5
solver.setOption("produce-unsat-cores", "true")
solver.assertFormula(x_gt_0)
solver.assertFormula(x_lt_0)

if solver.checkSat().isUnsat():
    core = solver.getUnsatCore()
    print(core)
```

### Proof Generation

```python
# z3
solver = z3.Solver()
solver.set('proof', True)
solver.add(constraints)

if solver.check() == z3.unsat:
    proof = solver.proof()
    print(proof)
```

```python
# cvc5
solver.setOption("produce-proofs", "true")
# ... assert constraints ...

if solver.checkSat().isUnsat():
    proof = solver.getProof()
    print(proof)
```

### Model Inspection

```python
# z3
model = solver.model()

for decl in model.decls():
    print(f"{decl.name()} = {model[decl]}")

val = model.eval(expr, model_completion=True)
```

```python
# cvc5 -- there is no single "model object" to enumerate; query each term's
# value directly via getValue()
val_x = solver.getValue(x)
print(val_x)
```

### Statistics

```python
# z3
result = solver.check()
stats = solver.statistics()
print(stats)
# Shows: time, memory, conflicts, etc.
```

```python
# cvc5
result = solver.checkSat()
stats = solver.getStatistics()
print(stats)
```

## Performance Patterns

### Incrementality

Both backends share the same push/pop model for reusing solver state across related checks.

```python
# z3
solver = z3.Solver()
solver.add(shared_constraints)

for specific in test_cases:
    solver.push()
    solver.add(specific)
    result = solver.check()
    solver.pop()
```

```python
# cvc5
for specific in test_cases:
    solver.push()
    solver.assertFormula(specific)
    result = solver.checkSat()
    solver.pop()
```

### Assumptions vs Push/Pop

```python
# z3 -- assumptions: for temporary constraints
solver.check([temp1, temp2])

# push/pop: for related subproblems
solver.push()
solver.add(subproblem_constraints)
solver.pop()
```

cvc5's analogue of z3's `check([assumptions])` is `checkSatAssuming(terms)`.

### Timeout / Resource Handling

See `resource-limits.md` for the full treatment: both backends offer a resource-unit mechanism
(z3's `rlimit`, cvc5's `rlimit`/`tlimit`) preferred over a bare wall-clock timeout, and the two
units are **not comparable to each other**.

```python
# z3
solver.set('timeout', 10000)  # 10 seconds (wall clock)
result = solver.check()

if result == z3.unknown:
    reason = solver.reason_unknown()
    print(f"Unknown: {reason}")
```

### Reducing Quantifiers

When possible, eliminate quantifiers (shared strategy across both backends; see
`quantifier-instantiation.md` for the instantiation strategies each backend uses when
quantifiers cannot be eliminated).

```python
# Instead of:
z3.ForAll([x], x > 0)

# Enumerate if finite:
z3.And([val > 0 for val in possible_values])
```

## Common Pitfalls

### Mixing Sorts

```python
# z3 -- wrong: mixing Int and BitVec
x = z3.Int('x')
bv = z3.BitVec('bv', 32)
# x + bv  # Error!

# Right: convert explicitly
x + z3.BV2Int(bv)
z3.Int2BV(x, 32) + bv
```

Both backends require explicit sort conversion between Int and BitVector terms; cvc5's
equivalent conversion operators are `Kind.BITVECTOR_TO_NAT` / `Kind.INT_TO_BITVECTOR` in the
native API.

### Quantifier Instantiation

Heavy quantifier use can cause timeout on either backend — see `quantifier-instantiation.md` for
what each instantiation strategy is for and when it helps.

```python
# Risky: unbounded quantifier
z3.ForAll([x], constraint(x))

# Better: bounded or use patterns (triggers)
z3.ForAll([x], constraint(x), patterns=[trigger(x)])
```

### Model Completion

```python
# z3 -- by default, model only has used variables
model.eval(expr)  # May return expr unchanged

# Force complete model
model.eval(expr, model_completion=True)
```

cvc5's `getValue()` always returns a concrete value for a well-sorted term once `checkSat()`
reports sat; there is no separate "completion" flag to pass.

## SMT-LIB Commands Reference

Shared across both backends (standard SMT-LIB2 commands):

| Command | Purpose |
|---------|---------|
| `(check-sat)` | Check satisfiability |
| `(get-model)` | Get satisfying assignment |
| `(get-unsat-core)` | Get conflict core |
| `(push N)` | Push N context levels |
| `(pop N)` | Pop N context levels |
| `(reset)` | Reset solver state |
| `(echo "msg")` | Print message |
| `(set-option :opt val)` | Set option |
