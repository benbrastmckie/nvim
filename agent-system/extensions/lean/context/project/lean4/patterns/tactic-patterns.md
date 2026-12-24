# Lean 4 Tactic Patterns

## Automation Tactics

### simp
Simplification using simp lemmas.
```lean
simp only [lemma1, lemma2]  -- Specific lemmas
simp [*]                     -- Include local hypotheses
simp_all                     -- Simplify everything
```

### omega
Linear arithmetic over integers and naturals.
```lean
omega  -- Closes goals like `n + m = m + n` for Nat/Int
```

### ring
Polynomial arithmetic.
```lean
ring  -- Closes `a * b + c * d = c * d + a * b`
```

### decide
Decidable propositions.
```lean
decide  -- For Bool, Nat comparisons, etc.
```

**Pitfall — a local `decide` definition shadows `Decidable.decide` as a term.** This is about
`decide` used as a *term* (i.e. `Decidable.decide`, the function the `decide` tactic reduces to),
not about the tactic keyword above. A local `def decide (...)` declared anywhere in a namespace
shadows core `Decidable.decide` for every term-level use of the bare name `decide` resolved under
that namespace. `_root_.decide` does not recover it: core `decide` is `Decidable.decide`, an
exported alias rather than a root-level declaration, so no `_root_.`-prefixed escape exists.
Use `==` (`BEq`) for the Boolean comparison instead — it is the same test, with no change to the
surrounding statement.

**Pitfall — nested `Finset`-quantified `Decidable` instances don't combine as a nested `iff`.** A
membership test stated as an `iff` against a further `Finset`-quantified test — for example
`a ∈ s ↔ (∃ x ∈ t, q x)` — will not synthesize a single `Decidable` instance for the whole `iff`
automatically, even though each side is independently decidable on its own. The failure surfaces
as a bare "failed to synthesize instance" on the whole `iff`, with nothing pointing at which side
is the problem. Decide each side to a `Bool` separately (`decide (a ∈ s)`, `decide (∃ x ∈ t, q
x)`) and compare the two resulting `Bool`s with `==` instead of asking `Decidable` to combine the
`iff` directly; factor each clause of a structure predicate built this way into its own named
helper rather than inlining the quantifier. Pin this in advance rather than discovering it
mid-proof — the two-`Bool`-comparison rewrite is a different proof shape from the one a
straight-line `iff` statement suggests, and discovering that only after the direct form fails to
elaborate costs a rewrite of every lemma already stated in the direct shape.

### native_decide vs. `set_option maxRecDepth`
`native_decide` closes a decidable goal by compiling and running native code, and its proof term
carries the `Lean.ofReduceBool` axiom as a result (visible under `#print axioms`) — in contrast
with plain `decide`, which stays axiom-free because it finishes by kernel reduction alone. Raising
`set_option maxRecDepth <n>` to let that kernel reduction finish adds no axiom either; it only
lifts an elaboration/kernel recursion-depth ceiling.

A `maxRecDepth` budget overrun is therefore a hazard distinct from the goal's search-space size: a
goal can be small enough to decide quickly once the ceiling is raised, or large enough that no
practical ceiling finishes it — raising the budget only ever addresses the first case. Treat a
`maxRecDepth` failure as "the ceiling was too low for a goal that was always going to finish" and
a search-space failure as "no ceiling will make this goal finish," and diagnose which one is in
front of you before reaching for either `native_decide` or a larger budget. See
`domain/lean4-syntax.md`'s `set_option ... in` ordering pitfall for the syntax this option must
follow when combined with a docstring.

### aesop
Automated proof search.
```lean
aesop  -- General automation, uses registered rules
```

## Structural Tactics

### intro
Introduce assumptions/arguments.
```lean
intro h      -- Single assumption
intro h1 h2  -- Multiple
intro        -- Let Lean name it
```

### apply
Apply a lemma or function.
```lean
apply lemma        -- Apply lemma, create subgoals
apply Nat.le_succ  -- Specific lemma
```

### exact
Provide exact term.
```lean
exact h      -- Exact hypothesis
exact rfl    -- Reflexivity
exact ⟨a, b⟩  -- Construct pair
```

### constructor
Split conjunctions/existentials.
```lean
constructor  -- For ∧, ∃, structures
```

### cases
Case analysis.
```lean
cases h with | left hl => ... | right hr => ...
cases h  -- Auto-generated names
```

### induction
Inductive proofs.
```lean
induction n with | zero => ... | succ n ih => ...
```

## Rewriting

### rw
Rewrite using equalities.
```lean
rw [h]       -- Apply equality h
rw [←h]      -- Backwards
rw [h1, h2]  -- Multiple
```

### conv
Targeted rewriting.
```lean
conv => lhs; rw [h]   -- Rewrite only left side
conv => rhs; simp     -- Simplify only right side
```

## Common Patterns

### Goal: `P ∧ Q`
```lean
constructor
· -- prove P
· -- prove Q
```

### Goal: `∃ x, P x`
```lean
use witness
-- prove P witness
```

### Goal: `P ∨ Q`
```lean
left   -- reduce to P
right  -- reduce to Q
```

### Goal: `P → Q`
```lean
intro hp
-- prove Q using hp : P
```

### Hypothesis: `h : P ∧ Q`
```lean
obtain ⟨hp, hq⟩ := h
-- now have hp : P and hq : Q
```

### Hypothesis: `h : P ∨ Q`
```lean
cases h with
| inl hp => -- use hp : P
| inr hq => -- use hq : Q
```

## Tool Integration

### lean_multi_attempt
Try multiple tactics efficiently:
```lean
lean_multi_attempt with snippets: ["simp", "ring", "omega", "aesop", "decide"]
```

### lean_state_search
When stuck, search for closing lemmas.

### lean_hammer_premise
Get hints for simp arguments.
