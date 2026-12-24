# Lean 4 Syntax

## Overview

This file covers advanced Lean 4 syntax relevant to expert users, focusing on metaprogramming, tactics, and custom notation.

## Key Syntactic Features

### Metaprogramming

Lean 4's metaprogramming framework allows for writing custom tactics and manipulating expressions at compile time.

- **`MetaM` Monad**: The core of Lean 4's metaprogramming, providing access to the compiler's internals.
- **`Expr`**: The data structure representing Lean 4 expressions.
- **`Lean.Elab`**: The namespace for elaboration, the process of converting surface syntax into `Expr`.

### Tactic Framework

The tactic framework is used to write custom proof automation.

- **`TacticM` Monad**: A specialized version of `MetaM` for writing tactics.
- **`Lean.Parser.Tactic`**: The namespace for parsing tactic syntax.
- **`liftM`**: Lifts a `MetaM` computation into `TacticM`.

### Custom Notation

Lean 4 allows for defining custom notation to make code more readable.

- **`notation`**: The command for defining new notation.
- **`infix`, `prefix`, `postfix`**: Keywords for defining the type of notation.

## Examples

### Basic Declarations

#### Definition

```lean
/-- Natural number addition -/
def add (n m : Nat) : Nat :=
  match m with
  | 0 => n
  | m' + 1 => (add n m') + 1
```

#### Theorem

```lean
/-- Addition is commutative -/
theorem add_comm (n m : Nat) : add n m = add m n := by
  induction m with
  | zero => simp [add]
  | succ m' ih => simp [add, ih]
```

### Structure Definitions

```lean
/-- A point in 2D space -/
structure Point where
  x : Float
  y : Float
  deriving Repr

-- Usage
def origin : Point := ⟨0.0, 0.0⟩
```

### Inductive Definitions

```lean
/-- Binary tree -/
inductive Tree (α : Type) where
  | leaf : α → Tree α
  | node : Tree α → Tree α → Tree α
  deriving Repr
```

### Tactic Proofs

#### Simple Tactic Proof

```lean
theorem imp_refl (φ : Formula) : Derivable [] (φ.imp φ) := by
  apply Derivable.axiom
  exact Axiom.identity φ
```

#### Proof with Induction

```lean
theorem list_length_append (xs ys : List α) :
    (xs ++ ys).length = xs.length + ys.length := by
  induction xs with
  | nil => simp
  | cons x xs' ih =>
    simp [List.length, List.append]
    rw [ih]
```

### Custom Tactic

```lean
import Lean

open Lean Elab Tactic

elab "my_tactic" : tactic => do
  let goal ← getMainGoal
  goal.withContext do
    let target ← getMainTarget
    logInfo m!"Current target: {target}"
```

### Custom Notation

```lean
-- Infix notation for implication
notation:50 φ " => " ψ => Formula.imp φ ψ

-- Prefix notation for box modality
prefix:75 "[]" => Formula.box

-- Postfix notation for complexity
postfix:max "+" => Formula.complexity
```

## Common Pitfalls

### `set_option ... in` Must Precede Any Docstring

A docstring placed before `set_option maxRecDepth <n> in` / `set_option maxHeartbeats <n> in` is
a parse error:

```
unexpected token set_option; expected lemma
```

The `set_option ... in` line(s) must come first, with the docstring (if any) immediately above
the declaration they guard:

```lean
set_option maxRecDepth 2000 in
set_option maxHeartbeats 400000 in -- explanation of why this declaration needs the budget
/-- Docstring for the theorem. -/
theorem foo : P := by
  ...
```

Chained `set_option ... in` lines are otherwise unproblematic. Separately, Mathlib's
`maxHeartbeats` style linter requires an explanatory comment between the `set_option
maxHeartbeats` line and the declaration it guards — omitting it triggers a style-lint failure
independent of the parse-order issue above.

**Axiom cost of `maxRecDepth` vs. `native_decide`**: raising this budget to let `decide` finish by
kernel reduction adds no axiom; `native_decide` does, via `Lean.ofReduceBool`. See
`patterns/tactic-patterns.md`'s `native_decide vs. set_option maxRecDepth` entry for the full
contrast and why a budget overrun and a search-space problem are distinct hazards.

### A Class at a Coerced Carrier Does Not Synthesize

Instance search runs at *reducible* transparency, so a class instance stated for a carrier reached
only through a non-reducible (or merely semireducible) coercion or `def` will not be found by
plain `inferInstance`, even when the instance genuinely exists for the underlying type. The
diagnostic shape is the generic "failed to synthesize instance" error — for an instance the reader
knows exists — which is the tell that the problem is transparency, not a missing instance.
Remedy: pass the instance positionally with `inferInstanceAs` at every application site
(`inferInstanceAs (SomeClass ActualCarrier)`), rather than relying on unification to unfold the
coercion during search.

### Structural Recursion Over a Multi-Index Inductive Does Not Reduce by `rfl`

A `def` compiled by structural recursion over an inductive family indexed by more than one
argument goes through the equation compiler's `brecOn` machinery rather than reducing directly, so
`rfl` does not close an equation about it — even though the definition is total and the equation
is true. The discriminating observation: a *non-recursive* sibling `def` over the same inductive
family still reduces by `rfl`, so the failure tracks the recursion, not the inductive's index
count by itself. Remedy: add one `@[simp]`-tagged equation lemma per constructor (the
auto-generated `.eq_n` lemmas, or a hand-stated and `simp`-tagged equivalent) and rewrite with
`simp` instead of reaching for `rfl`.
