# Constraint Generation Patterns

Patterns below are shown in z3's Python API, the one both existing callers used when this file
was z3-only. Each pattern is backend-neutral in shape: everywhere a z3 call is shown, the cvc5
native-API equivalent (see `../domain/solver-apis.md`) or the `cvc5.pythonic` compatibility layer
builds the identical constraint from the identical mathematical structure.

## Basic Constraint Patterns

### Equality Constraint
```python
solver.add(x == expected_value)
```

cvc5 (native): `solver.assertFormula(tm.mkTerm(Kind.EQUAL, x, expected_value))`.
cvc5 (`cvc5.pythonic`): `solver.add(x == expected_value)` — identical surface syntax to z3.

### Range Constraint
```python
solver.add(And(x >= lower, x <= upper))
```

cvc5 (native): `solver.assertFormula(tm.mkTerm(Kind.AND, tm.mkTerm(Kind.GEQ, x, lower), tm.mkTerm(Kind.LEQ, x, upper)))`.

### Conditional Constraint
```python
solver.add(If(condition, then_constraint, else_constraint))
```

cvc5 (native): `tm.mkTerm(Kind.ITE, condition, then_constraint, else_constraint)`.

## State-Based Patterns

### State Initialization
```python
initial_state = BitVecVal(0, 32)
solver.add(state == initial_state)
```

### State Transition
```python
def transition(current, action):
    return If(action == 1,
              current | mask,      # Set bits
              current & ~mask)     # Clear bits

solver.add(next_state == transition(current_state, action))
```

### State Invariant
```python
# Must always hold
solver.add(ForAll([state], state & required_mask == required_mask))
```

Both backends support `ForAll`/quantified invariants; see `../patterns/quantifier-instantiation.md`
for how each backend actually discharges a quantified invariant like this one once `check()`/
`checkSat()` is called.

## Bitvector Patterns

### Flag Checking
```python
def has_flag(state, flag_position):
    mask = BitVecVal(1 << flag_position, 32)
    return (state & mask) != 0
```

### Flag Setting
```python
def set_flag(state, flag_position):
    mask = BitVecVal(1 << flag_position, 32)
    return state | mask
```

### Flag Clearing
```python
def clear_flag(state, flag_position):
    mask = BitVecVal(1 << flag_position, 32)
    return state & ~mask
```

## Search Patterns

### Finding Satisfying Assignment
```python
solver = Solver()
solver.add(constraints)

if solver.check() == sat:
    model = solver.model()
    # Extract values from model
```

cvc5: `solver.checkSat().isSat()`, then `solver.getValue(term)` per term (see `../domain/solver-apis.md`
for why cvc5 has no single enumerable model object the way z3 does).

### Finding All Solutions
```python
solver = Solver()
solver.add(constraints)

while solver.check() == sat:
    model = solver.model()
    # Process solution

    # Block this solution
    block = Or([var != model[var] for var in variables])
    solver.add(block)
```

The "blocking clause" pattern is backend-neutral: on cvc5, replace `model[var]` with
`solver.getValue(var)` and `solver.add` with `solver.assertFormula`.

### Counterexample Generation
```python
solver = Solver()
solver.add(Not(property))  # Negate property
```

```python
if solver.check() == sat:
    # Found counterexample
    counterexample = solver.model()
```

## Optimization Patterns

### Minimize/Maximize
```python
opt = Optimize()
opt.add(constraints)
opt.minimize(cost_variable)
result = opt.check()
```

See `../domain/solver-apis.md`'s Optimization section: cvc5's optimization support is not
uniformly wrapped as a Python object across bindings the way z3's `Optimize` is — prefer driving
it via SMT-LIB2 `(minimize ...)`/`(maximize ...)` when the binding in use lacks a Python
optimization object.

### Soft Constraints
```python
opt = Optimize()
opt.add(hard_constraint)
opt.add_soft(preferred_constraint, weight=1)
```
