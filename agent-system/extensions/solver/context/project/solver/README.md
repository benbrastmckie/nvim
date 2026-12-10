# Solver Context

This directory contains context files for SMT solver development (both z3 and cvc5) and for the
cloud offload transport, a separate capability from backend choice. The backend-facing tree is
backend-neutral where content applies to both and names the backend explicitly where it does
not — see each file for which parts carry that distinction.

## Structure

- `domain/` - Solver API reference (z3 and cvc5), backend selection, SMT-LIB patterns and
  tactics, and the cloud offload transport
- `patterns/` - Constraint generation, bitvector operations, quantifier instantiation strategies,
  resource-unit measurement

## Key Files

- `domain/cloud-offload.md` - the cloud offload transport: provider adapter seam, two-sided
  root-package guard, native-building-set fingerprint, resumable run script, and warm image
- `domain/solver-apis.md` - z3 and cvc5 Python API reference, with SMT-LIB2 named as the shared
  backend-neutral exchange target
- `domain/backend-selection.md` - how to choose a backend when the host admits a choice, and why
  a benchmark figure from one backend does not transfer to the other
- `domain/smt-patterns.md` - SMT-LIB patterns and tactics, with cvc5 equivalents given where they
  exist and stated absent where they do not
- `patterns/constraint-generation.md` - Constraint building patterns, applicable to either backend
- `patterns/bitvector-operations.md` - BitVec state manipulation patterns, applicable to either
  backend
- `patterns/quantifier-instantiation.md` - E-matching, MBQI, CEGQI, enumerative instantiation,
  and finite model finding: what each is for
- `patterns/resource-limits.md` - resource-unit measurement (z3 `rlimit`; cvc5 `rlimit`/`tlimit`
  and their `-per` forms) preferred over wall time, with the two backends' units stated as
  non-comparable

## Quick Reference

### Solver

```python
# z3
from z3 import Solver, sat, unsat
solver = Solver()
solver.add(constraint)
if solver.check() == sat:
    model = solver.model()
```

```python
# cvc5 (cvc5.pythonic compatibility layer)
from cvc5.pythonic import Solver, sat
solver = Solver()
solver.add(constraint)
if solver.check() == sat:
    model = solver.model()
```

### Types (both backends, via `cvc5.pythonic` on the cvc5 side)

| Type | Description |
|------|-------------|
| `Int('x')` | Integer variable |
| `Real('x')` | Real number variable |
| `Bool('x')` | Boolean variable |
| `BitVec('x', 32)` | 32-bit bitvector |

### Operations

| Operation | Description |
|-----------|-------------|
| `And`, `Or`, `Not` | Boolean |
| `If(c, t, f)` | Conditional |
| `ForAll`, `Exists` | Quantifiers |

## For Research

Load: `domain/solver-apis.md`, `domain/backend-selection.md`, `domain/smt-patterns.md`

## For Implementation

Load: `patterns/constraint-generation.md`, `patterns/bitvector-operations.md`,
`patterns/quantifier-instantiation.md`, `patterns/resource-limits.md`
