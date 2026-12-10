# Solver Python API Reference (z3, cvc5)

Both backends accept and emit **SMT-LIB2** as a shared, backend-neutral exchange format (see
`smt-patterns.md`'s SMT-LIB Format section) — a constraint set built in one backend's native
Python API can be handed to the other by round-tripping through SMT-LIB2 text, even though the
two Python APIs below are not interchangeable call-for-call.

## Installation

```bash
pip install z3-solver
pip install cvc5
```

## z3 Python API

### Variables

```python
from z3 import Int, Real, Bool, BitVec

x = Int('x')           # Integer
y = Real('y')          # Real number
b = Bool('b')          # Boolean
v = BitVec('v', 32)    # 32-bit bitvector
```

### Arrays and Functions

```python
from z3 import Array, IntSort, RealSort, Function

arr = Array('arr', IntSort(), IntSort())  # Int -> Int array
f = Function('f', IntSort(), IntSort())   # Function
```

### Solver API

```python
from z3 import Solver, sat, unsat

solver = Solver()
solver.add(x > 0)
solver.add(x < 10)

if solver.check() == sat:
    model = solver.model()
    print(model[x])  # e.g., 1
```

### Incremental Solving

```python
solver.push()           # Save state
solver.add(x == 5)
solver.check()
solver.pop()            # Restore state
```

### Optimization

```python
from z3 import Optimize

opt = Optimize()
opt.add(x >= 0)
opt.maximize(x)
opt.check()
```

### Bitvector Operations

```python
from z3 import BitVec, BitVecVal, ULT, ULE, Extract

a = BitVec('a', 32)
b = BitVec('b', 32)

# Bitwise operations
a & b           # AND
a | b           # OR
a ^ b           # XOR
~a              # NOT
a << 2          # Left shift
a >> 2          # Right shift

# Unsigned comparisons
ULT(a, b)       # a < b (unsigned)
ULE(a, b)       # a <= b (unsigned)

# Extract bits
Extract(7, 0, a)  # Get bits 0-7
```

### Tactics

```python
# Simplify expressions
simplify(expr)

# Apply tactics
from z3 import Tactic
t = Tactic('solve-eqs')
result = t(goal)
```

### Debugging

```python
# Get unsat core
solver.check()
core = solver.unsat_core()

# Statistics
solver.statistics()
```

## cvc5 Python API

cvc5 exposes two Python surfaces. The **native API** (`import cvc5`) is the full-featured,
idiomatic interface and is what the rest of this section uses. A separate **`cvc5.pythonic`
compatibility layer** mirrors z3's own call shapes (`Int`, `Real`, `Bool`, `BitVec`, `Solver`,
`sat`/`unsat`, `And`/`Or`/`Not`, `ForAll`/`Exists`, `simplify`) closely enough that most z3
snippets above port with import-line changes only — useful when porting existing z3 code rather
than writing cvc5-native code from scratch.

### Native API: Solver, Sorts, Terms

```python
import cvc5
from cvc5 import Kind

tm = cvc5.TermManager()
solver = cvc5.Solver()
solver.setLogic("ALL")  # or a specific logic, e.g. "QF_BV"

int_sort = tm.getIntegerSort()
x = tm.mkConst(int_sort, "x")
y = tm.mkConst(int_sort, "y")

solver.assertFormula(tm.mkTerm(Kind.GT, x, tm.mkInteger(0)))
solver.assertFormula(tm.mkTerm(Kind.LT, x, tm.mkInteger(10)))

result = solver.checkSat()
if result.isSat():
    model_x = solver.getValue(x)
    print(model_x)
```

### Incremental Solving

```python
solver.push()                                   # Save state
solver.assertFormula(tm.mkTerm(Kind.EQUAL, x, tm.mkInteger(5)))
solver.checkSat()
solver.pop()                                     # Restore state
```

### Optimization

cvc5's optimization support (`cvc5::Optimizer`, exposed via the `--opt-mode` command-line flag or
the lower-level C++/Python optimization API) is less uniformly wrapped across language bindings
than z3's `Optimize`; for a portable optimization workflow, prefer driving cvc5 via SMT-LIB2's
`(maximize ...)`/`(minimize ...)` commands when the binding in use does not expose a Python
optimization object directly.

### Bitvector Operations

```python
bv_sort = tm.getBitVectorSort(32)
a = tm.mkConst(bv_sort, "a")
b = tm.mkConst(bv_sort, "b")

tm.mkTerm(Kind.BITVECTOR_AND, a, b)   # AND
tm.mkTerm(Kind.BITVECTOR_OR, a, b)    # OR
tm.mkTerm(Kind.BITVECTOR_XOR, a, b)   # XOR
tm.mkTerm(Kind.BITVECTOR_NOT, a)      # NOT
tm.mkTerm(Kind.BITVECTOR_SHL, a, b)   # Left shift

# Unsigned comparisons
tm.mkTerm(Kind.BITVECTOR_ULT, a, b)   # a < b (unsigned)
tm.mkTerm(Kind.BITVECTOR_ULE, a, b)   # a <= b (unsigned)

# Extract bits
tm.mkTerm(tm.mkOp(Kind.BITVECTOR_EXTRACT, 7, 0), a)  # Get bits 0-7
```

### `cvc5.pythonic` Compatibility Layer

```python
from cvc5.pythonic import Int, Real, Bool, BitVec, Solver, sat, unsat, And, Or, If

x = Int('x')
solver = Solver()
solver.add(x > 0)
solver.add(x < 10)

if solver.check() == sat:
    model = solver.model()
    print(model[x])
```

This is the closest cvc5 counterpart to z3's top-level API shown above, and the recommended
starting point when a z3-authored constraint set is being ported rather than rewritten.

### Debugging

```python
# Get unsat core (requires producing unsat cores)
solver.setOption("produce-unsat-cores", "true")
solver.checkSat()
core = solver.getUnsatCore()

# Statistics
stats = solver.getStatistics()
```

## Choosing Between the Two APIs

See `backend-selection.md` for when to prefer z3 vs. cvc5 at the solver level; this file only
covers how to call each one from Python once a backend is chosen. See `resource-limits.md` for
each backend's resource-accounting API (`rlimit`/`tlimit` for cvc5; `rlimit` for z3) — do not use
wall-clock `timeout` values as a cross-backend comparison, since the two solvers' internal units
are not comparable to each other.
