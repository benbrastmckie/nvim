- **Task**: {N} - test
- **Status**: [NOT STARTED]
- **Effort**: 1 hour
- **Dependencies**: None
- **Research Inputs**: None
- **Artifacts**: plans/01_test.md
- **Standards**: plan-format.md
- **Type**: lean

## Goals & Non-Goals

**Goals**:

- `base_eq` and `applies_f` -- a shared `variable` binder sits between the two goals, and the
  second goal's own statement applies that binder as a function.

**Non-Goals**:

- None.

## Lean Challenge Statements

```lean
theorem base_eq (n : Nat) : n = n := sorry

variable (f : Nat -> Nat)

theorem applies_f (n : Nat) : f n = f n := sorry
```
