# BitVector Operations

BitVec patterns for state representation and manipulation, shared across both SMT backends (z3
and cvc5). Examples below are shown in z3's Python API; see `../domain/solver-apis.md` for the
cvc5 native-API and `cvc5.pythonic` equivalents of each bitvector operation used here.

## Overview

BitVectors can represent sets where:
- N bits = N elements
- Bit i set = element i is in the set
- Set operations map to bitwise operations

This mapping is backend-neutral: both z3 and cvc5 implement the same bitvector theory
(`QF_BV`/`BV` in SMT-LIB terms), so every bitwise operation below has a direct cvc5 counterpart.

## Core Concepts

### State Space

```python
N = 16  # Configurable, typically 8, 16, or 32

# Full state (all elements)
FULL = (1 << N) - 1  # 0xFFFF for N=16

# Empty state
NULL = 0

# Number of possible states
total_states = 1 << N  # 2^N = 65536 for N=16
```

### Creating BitVectors

```python
import z3

# z3 variable
state = z3.BitVec('state', N)

# From integer
concrete = z3.BitVecVal(5, N)  # Binary: ...0101

# Named variables
x = z3.BitVec('x', N)
y = z3.BitVec('y', N)
```

cvc5 equivalent (native API): `tm.mkConst(tm.getBitVectorSort(N), 'state')` for the variable,
`tm.mkBitVector(N, 5)` for the concrete value; see `../domain/solver-apis.md`.

## Set Operations

### Containment (Subset)

```python
def is_subset(s1, s2):
    """s1 is a subset of s2."""
    # s1 is contained in s2 if their AND equals s1
    return (s1 & s2) == s1

# Examples:
# 0101 is subset of 0111 (true: 0101 & 0111 = 0101)
# 0101 is subset of 0100 (false: 0101 & 0100 = 0100)
```

### Proper Subset

```python
def proper_subset(s1, s2):
    """s1 is a proper subset of s2 (contained but smaller)."""
    return z3.And(is_subset(s1, s2), s1 != s2)
```

### Union

```python
def union(s1, s2):
    """Union of s1 and s2."""
    return s1 | s2

# Example: union(0101, 0011) = 0111
```

### Intersection

```python
def intersection(s1, s2):
    """Intersection of s1 and s2."""
    return s1 & s2

# Example: intersection(0111, 0011) = 0011
```

### Overlap

```python
def overlap(s1, s2):
    """s1 and s2 share at least one element."""
    return (s1 & s2) != 0

def disjoint(s1, s2):
    """s1 and s2 share no element."""
    return (s1 & s2) == 0
```

### Difference

```python
def difference(s1, s2):
    """Elements of s1 that are not in s2."""
    return s1 & ~s2

# Example: difference(0111, 0011) = 0100
```

### Complement

```python
def complement(s, N):
    """All elements except those in s."""
    FULL = (1 << N) - 1
    return ~s & FULL
```

## Utility Functions

These are plain Python helpers, independent of either solver's API — they operate on concrete
integers/bitvector values extracted from a model, not on solver terms.

### bitvec_to_set

```python
def bitvec_to_set(bitvec_val, N):
    """Convert integer/BitVec to set of element indices."""
    if hasattr(bitvec_val, 'as_long'):
        bitvec_val = bitvec_val.as_long()

    elements = set()
    for i in range(N):
        if bitvec_val & (1 << i):
            elements.add(i)
    return elements

# Example: bitvec_to_set(5, 4) -> {0, 2}  (binary 0101)
```

### set_to_bitvec

```python
def set_to_bitvec(element_set, N):
    """Convert set of indices to bitvector value."""
    value = 0
    for i in element_set:
        value |= (1 << i)
    return value

# Example: set_to_bitvec({0, 2}, 4) -> 5  (binary 0101)
```

### int_to_binary

```python
def int_to_binary(n, width):
    """Convert integer to binary string with fixed width."""
    return format(n, f'0{width}b')

# Example: int_to_binary(5, 8) -> "00000101"
```

### pretty_set_print

```python
def pretty_set_print(element_set):
    """Format set of elements for display."""
    if not element_set:
        return "{}"
    return "{" + ", ".join(str(s) for s in sorted(element_set)) + "}"

# Example: pretty_set_print({0, 2, 5}) -> "{0, 2, 5}"
```

## Constraint Patterns

### Non-Empty Sets

```python
# Set must have at least one element
non_empty = state != 0

# Set must have at least k elements (using popcount)
# See cardinality constraints below
```

### Cardinality Constraints

```python
# z3 -- built-in pseudo-boolean helpers
def has_exactly_n_elements(state, n, N):
    """State has exactly n elements."""
    # Create boolean for each bit
    bits = [z3.Extract(i, i, state) == 1 for i in range(N)]
    # Use PbEq for pseudo-boolean equality
    return z3.PbEq([(b, 1) for b in bits], n)
```

cvc5 has no `PbEq`-shaped built-in helper exposed in Python; express the same cardinality
constraint backend-neutrally as a sum of per-bit 0/1 terms compared against `n`:

```python
# Backend-neutral form (works unchanged against either solver's `And`/`==`
# once `bits` is built from that backend's own Extract-equivalent)
def has_exactly_n_elements_generic(bit_terms, n):
    """bit_terms: list of 0/1-valued terms, one per bit position."""
    total = bit_terms[0]
    for b in bit_terms[1:]:
        total = total + b
    return total == n
```

### At Least / At Most

```python
# z3
def has_at_least_n_elements(state, n, N):
    """State has at least n elements."""
    bits = [z3.Extract(i, i, state) == 1 for i in range(N)]
    return z3.PbGe([(b, 1) for b in bits], n)

def has_at_most_n_elements(state, n, N):
    """State has at most n elements."""
    bits = [z3.Extract(i, i, state) == 1 for i in range(N)]
    return z3.PbLe([(b, 1) for b in bits], n)
```

Same caveat as above: express `>= n` / `<= n` over the summed bit terms on cvc5 rather than
relying on a `PbGe`/`PbLe` built-in.

## Iteration Patterns

### Enumerate All States

```python
def enumerate_states(N):
    """Generator for all possible states."""
    for i in range(1 << N):
        yield i
```

### Enumerate Non-Empty States

```python
def enumerate_nonempty_states(N):
    """Generator for all non-empty states."""
    for i in range(1, 1 << N):
        yield i
```

### Enumerate Subsets

```python
def enumerate_subsets(state_val, N):
    """Generator for all subsets of a given state."""
    for i in range(1 << N):
        if (i & state_val) == i:
            yield i
```

## Model Extraction

```python
# z3
def extract_state_value(model, bitvec_var):
    """Extract concrete state value from a z3 model."""
    val = model[bitvec_var]
    if val is None:
        return None
    return val.as_long()
```

cvc5: `solver.getValue(bitvec_var)` after `checkSat().isSat()` returns the concrete term
directly, with no separate "model object" lookup — see `../domain/solver-apis.md`'s Model
Inspection comparison.

```python
def format_state(state_val, N):
    """Format state value for display."""
    elements = bitvec_to_set(state_val, N)
    binary = int_to_binary(state_val, N)
    return f"{elements} (binary: {binary})"
```

## Common Operations Matrix

| Operation | Python (both backends) | z3 term | cvc5 native `Kind` | Description |
|-----------|------------------------|---------|---------------------|-------------|
| Union | `\|` | `\|` | `BITVECTOR_OR` | Set union |
| Intersection | `&` | `&` | `BITVECTOR_AND` | Set intersection |
| Difference | `& ~` | `& ~` | `BITVECTOR_AND` of `a`, `BITVECTOR_NOT` of `b` | Set difference |
| Subset | `(a & b) == a` | Same | `EQUAL` of the `BITVECTOR_AND` term and `a` | Containment check |
| Overlap | `(a & b) != 0` | Same | `DISTINCT` of the `BITVECTOR_AND` term and `0` | Shared elements? |
| Disjoint | `(a & b) == 0` | Same | `EQUAL` of the `BITVECTOR_AND` term and `0` | No shared elements? |
| Complement | `~a & FULL` | Same | `BITVECTOR_NOT`, masked | All except a |
| Empty check | `a == 0` | Same | `EQUAL` | Empty set? |
| Full check | `a == FULL` | Same | `EQUAL` | Full set? |

## Performance Considerations

These apply to either backend; neither is z3-specific.

### Small N for Testing

```python
# Use small N (4-8) for unit tests
# Use larger N (16-32) for realistic examples
TEST_N = 4
PROD_N = 16
```

### Avoid Expensive Operations

```python
# Counting bits is expensive for either solver
# Use constraints instead of computing popcount

# Instead of: popcount(state) == k
# Use: the summed-bit-terms cardinality constraint above (more efficient
# on both z3 and cvc5 than materializing a popcount function)
```

### Cache State Conversions

```python
# For repeated conversions, cache results
_state_cache = {}

def cached_to_set(val, N):
    key = (val, N)
    if key not in _state_cache:
        _state_cache[key] = bitvec_to_set(val, N)
    return _state_cache[key]
```
