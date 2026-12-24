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

- `doubled_eq` -- unfolds `Doubled` at a point, so the statement itself names a surviving
  model-layer fixture rather than merely sitting near one.

**Non-Goals**:

- None.

## Lean Challenge Statements

```lean
abbrev Doubled (n : Nat) : Nat := n + n

theorem doubled_eq (n : Nat) : Doubled n = n + n := sorry
```
