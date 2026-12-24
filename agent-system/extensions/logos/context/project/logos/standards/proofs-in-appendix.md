# Proofs confined to the appendix

Rules L18 to L20.

## L18. No proof, sketch, or lemma outside the appendix

No line of a chapter file starts with a proof call (`#proof-of(...)`). A `lemma` environment
never appears in a chapter file either — by the decision procedure (`statement-environments.md`
L14), a `lemma` is used only where only proofs rely on the result, and the appendix is where
proofs live.

- Why: the body is read for its claims, not their justification; moving every proof to one place
  lets a reader choose whether to read the argument at all.
- Compliant: a chapter stating `#theorem("Perpetuity")[...] <thm:perpetuity>` with no proof call
  nearby; the appendix carries `#proof-of(<thm:perpetuity>)[...]`.
- Non-compliant: a chapter file containing a line that starts with `#proof-of` or `#proof`, or a
  `#lemma(...)` call anywhere under `chapters/`.
- Check: `proof-placement` (mechanical). The check sees only the literal call at the start of a
  line; it does not see an argument written as ordinary prose with no proof call (L20 bounds
  that case instead) and it does not distinguish a `lemma` call from any other environment call,
  so a stray `lemma` in a chapter file is caught by `by-the-reader`, not by this lint.

## L19. Missing proofs

Every `theorem`, `proposition`, `corollary`, and `lemma` carries a label and exactly one
`#proof-of` call naming that label. A statement of one of these four kinds with no label, or
with more than one proof, or with zero proofs, is a violation.

- Why: a reader who follows a result's proof pointer must land on exactly one proof, and a
  provable statement that never receives a proof is an unfinished manual masquerading as a
  finished one.
- Compliant: `#theorem("Perpetuity")[...] <thm:perpetuity>` in the body, and
  `#proof-of(<thm:perpetuity>)[...]` once in the appendix.
- Non-compliant: a `#corollary[...]` with no label, so it can carry no `#proof-of` call at all; or
  a `#theorem(...) <thm:slug>` with two `#proof-of(<thm:slug>)` calls in the appendix.
- Check: `missing-proofs` (mechanical; queries the compiled document for the `<missing-proof>`
  metadata every unlabelled or multiply-/zero-proved provable statement emits).

## L20. A stated reason, never an argument

After a `theorem`, `proposition`, or `corollary` in the body, at most two sentences of running
prose may say why the result holds, provided no sentence is a proof step and no `#proof-of` or
`#proof` call appears. A sentence that assumes a hypothesis, constructs a witness, or concludes
with a closing formula is a proof step, not a reason.

- Why: the ban on body proofs (L18) exists to keep argument out of the body, but a one-sentence
  statement of *what feature of the definitions the result turns on* is insight, not argument,
  and the live consumer manuals already carry this distinction informally.
- Compliant: "The proposition turns on two facts: the time-shift of a history is a history, and
  the truth of a sentence letter depends only on the world state."
- Non-compliant: "Assume `□φ` is true in `τ` at `x`. Let `y` be any time. Define `σ(z) = τ(z − x +
  y)`. Then `σ` is a history, so `φ` is true in `τ` at `y`, as required." — this is a proof
  sketch, not a reason, and it belongs in the appendix.
- Check: by-the-reader; `proof-placement` and `missing-proofs` cannot see the difference between
  a stated reason and a smuggled proof sketch, because neither lint reads sentence content, only
  call placement.
