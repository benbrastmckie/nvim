# Quantifier Instantiation Strategies

When a constraint set contains a quantifier (`ForAll`/`Exists`) that cannot be eliminated outright
(see `../domain/smt-patterns.md`'s Reducing Quantifiers section), the solver must decide how to
instantiate it with concrete terms before the ground decision procedures can run. Both z3 and
cvc5 implement several instantiation strategies; this file states what each is FOR, not merely
what it is, so a caller can pick deliberately rather than accept whatever the default heuristic
chooses.

## E-matching

The oldest and most common strategy, shared by both backends. E-matching drives instantiation
from **triggers** (also called patterns): a sub-term of the quantified formula that, when it
matches a ground term already present in the solver's state, fires an instantiation of the
quantifier with the matching substitution.

**What it's for**: quantified formulas with a natural "shape" to match against — the common case
in verification and constraint encoding, where a quantified axiom's body contains a function
application or term shape that recurs in the ground problem. E-matching is efficient when
triggers are well chosen and can fail to make progress (or instantiate far more than necessary)
when they are not.

**User-supplied triggers sharpen precision.** Both z3 (`patterns=[...]` on `ForAll`/`Exists`) and
cvc5 (`:pattern` annotations via the native API or SMT-LIB2's `(! formula :pattern (...))`) let a
caller supply the trigger explicitly rather than rely on the solver's automatic trigger
inference. A hand-picked trigger is worth it whenever automatic inference produces either no
usable trigger or a trigger that matches far too broadly.

## MBQI (Model-Based Quantifier Instantiation)

Rather than matching syntactic patterns, MBQI builds a candidate model for the ground part of the
problem, checks whether the quantified formula holds in that candidate model, and if not,
extracts a counterexample instance to add as a new ground instantiation — iterating until either
the quantified formula is satisfied by the candidate model or the ground part becomes
unsatisfiable.

**What it's for**: quantified formulas where no good E-matching trigger exists, or where the
quantifier ranges over a theory (e.g. arrays, some arithmetic fragments) where model-based
counterexample search converges faster than syntactic matching.

cvc5 offers a specific variant, **MBQI-Enum**, which combines model-based instantiation with
enumerative search over the candidate counterexample space rather than pure model extraction.

**Documented caveat**: combining MBQI with higher-order E-matching can cause the solver to give
up early (report `unknown`) on some problem classes — the two instantiation strategies' internal
bookkeeping can interact in ways that abandon a search that either strategy alone would have
continued. When a quantified problem produces an unexpected `unknown` under a combined
configuration, trying MBQI and E-matching independently (rather than together) is a reasonable
first diagnostic step.

## CEGQI (Counterexample-Guided Quantifier Instantiation)

CEGQI targets a restricted but important shape: problems that are effectively
**syntax-guided-synthesis**-shaped, where the quantifier structure is close to "find a term `t`
such that for all valid inputs, a property holds" (the classic exists-forall synthesis pattern).
It alternates between a synthesizer proposing a candidate and a verifier checking it against all
counterexamples found so far, refining the candidate each round.

**What it's for**: synthesis-shaped problems specifically — not a general-purpose replacement for
E-matching or MBQI. cvc5 performs quantifier elimination (see `../domain/smt-patterns.md`'s
Quantifier Elimination entry) through CEGQI-style reasoning in cases where z3 would use a
dedicated QE tactic.

## Enumerative Instantiation

A completeness-oriented strategy: systematically enumerate ground terms (up to some bound or
ordering) and instantiate the quantifier with each, rather than relying on matching or
counterexample extraction to decide which terms to try.

**What it's for**: situations where completeness matters more than speed and the domain of
plausible instantiating terms is small enough to enumerate practically. It is impractical as the
domain grows — the term space to enumerate grows combinatorially — so it is usually pruned to the
smallest sufficient instance set and combined with E-matching (enumerate a seed set, then let
E-matching extend from there) rather than used as the sole strategy on an unbounded domain.

## Finite Model Finding

Also completeness-oriented: rather than enumerating ground terms, finite model finding searches
for a model whose domain (for each sort) is restricted to some finite cardinality, incrementally
growing the cardinality bound until either a model is found or a configured limit is reached.

**What it's for**: proving satisfiability when a genuinely finite model exists (common in
specification/verification problems with small configuration spaces), or as a falsification tool
— a small finite counter-model disproving a conjectured universal statement is often found fast
even when a general proof would be hard. Like enumerative instantiation, it does not scale well
as the relevant domain's natural size grows, and in practice is pruned and combined with
E-matching rather than relied on alone for large domains.

## Summary: What To Reach For

| Strategy | Reach for it when | Both backends? |
|---|---|---|
| E-matching | A quantified formula has a natural syntactic trigger shape; the default starting point | Yes |
| MBQI (incl. cvc5's MBQI-Enum) | No good trigger exists; the quantifier ranges over a theory where model-based search converges well | Yes (cvc5 adds MBQI-Enum) |
| CEGQI | The problem is synthesis-shaped (exists-forall, "find a term such that for all inputs...") | Yes, more central to cvc5's quantifier-elimination path |
| Enumerative instantiation | Completeness matters and the instantiating-term domain is small; usually pruned + combined with E-matching | Yes |
| Finite model finding | Completeness matters and the sort domains are small, or falsifying a universal statement with a small counter-model | Yes |

No strategy here is backend-exclusive in principle, but default heuristics and relative maturity
differ between z3 and cvc5 — see `backend-selection.md`'s note on quantifier-heavy problems with
no obvious instantiation pattern.
