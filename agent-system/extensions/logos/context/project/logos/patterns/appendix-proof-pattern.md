# The appendix proof pattern

This pattern file is referenced by `../standards/proofs-in-appendix.md` (L18–L19) and
`../standards/statement-environments.md` (L15); it is not itself a numbered rule, but the
concrete shape every proof in a manual under this house style takes.

## The `#proof-of` call

A result stated in a chapter —

```typst
#theorem("Perpetuity")[Every instance of `□φ → Gφ` is valid.] <thm:perpetuity>
```

— is proved once, in the appendix, by one `#proof-of` call naming the statement's own label:

```typst
#proof-of(<thm:perpetuity>)[
  By Seriality, every world state has a successor...
]
```

The call does three things at once: it prints "Proof of Theorem 2.2." with a link back to the
statement, it attaches the label `<prf:thm:perpetuity>` to the proof (the `prf:` prefix plus the
statement's own label, per `statement-environments.md` L15 — never written by hand), and it is
what the statement's own back-link (printed under the statement in the body) resolves to.

## The `prf:` label convention

A proof's label is always `prf:` followed by the exact label of the statement it proves — never
a label chosen independently. This is what lets the mechanical `missing-proofs` check
(`../standards/proofs-in-appendix.md` L19) resolve a statement to its proof (or to the absence of
one) by a single string operation, with no separate bookkeeping of which proof belongs to which
statement.

## The one-proof-per-statement invariant

Each of the four provable kinds (`theorem`, `proposition`, `corollary`, `lemma`) carries exactly
one `#proof-of` call naming its label, found anywhere in the appendix. Zero proofs, or more than
one, is a violation that `missing-proofs` reports by name (either "has no label, so it can have
no proof" for an unlabelled provable statement, or "does not have exactly one `#proof-of`" for a
labelled one with the wrong count).

- Why: the back-link under a statement is meaningful only if it resolves to exactly one proof; a
  statement with two proofs leaves a reader uncertain which one the back-link follows, and a
  statement with zero is an unfinished result printed as if it were finished.
- Compliant: one `#theorem(...) <thm:perpetuity>` in a chapter, one `#proof-of(<thm:perpetuity>)`
  in the appendix.
- Non-compliant: two `#proof-of(<thm:perpetuity>)` calls in the appendix, or a `#corollary[...]`
  with no label at all (so it can carry no proof call, and the body can never link to one).
- Check: `missing-proofs` (mechanical).
