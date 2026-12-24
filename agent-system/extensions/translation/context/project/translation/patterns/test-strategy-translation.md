# Test Strategy for a Ported Module

Seven rules a module's test suite must satisfy, chiefly:

1. **Behaviour through the module's own entry point only.** Tests exercise the module's public
   `index.ts` (or equivalent single entry), never an internal implementation function directly.
   A test that reaches past the entry point couples itself to internal structure and cannot
   survive the module's own future refactors, defeating the point of having ported to a typed,
   refactor-safe module in the first place.
2. **A generated real-size fixture, never a copy.** Build the test fixture programmatically at a
   size representative of production data (a real port used a fixture on the order of tens of
   thousands of records), rather than checking in a static copy of one real dataset. A generated
   fixture can be regenerated at a new size as the module evolves and carries no risk of leaking
   real data into the test tree.
3. **No write inside the checkout.** A test that writes to the source tree itself (rather than to
   a scratch directory) risks corrupting the working copy and makes the test non-reentrant.
4. **Table-driven fault and kill-point matrices.** Failure-path coverage is a table of (fault
   condition, expected outcome) rows exercised mechanically, not a handful of ad hoc failure
   tests. A "kill point" row specifically covers what happens when the operation is interrupted
   partway through (a crash, a dropped process) at each of its meaningfully distinct stages.
5. **A negative control wherever a wrong check would pass silently.** Any test whose assertion
   could trivially be satisfied by a broken implementation (an empty result, a vacuously true
   predicate) must be paired with a case proving the check actually distinguishes correct from
   incorrect behaviour -- see `../domain/flock-to-typed-lock.md` for the canonical example (the
   lease-removed negative control).
6. **Carried cases are exercised against the native implementation unchanged.** A case carried
   from the reference revision is not rewritten to suit the new module's internals; the same
   assertion runs against the new entry point, proving genuine behavioural equivalence rather
   than a superficially similar replacement.
7. **A measured failure of the alternative motivates rule 1 specifically.** Tests that reach past
   a module's entry point for convenience have, in practice, let port-only defects through that
   an entry-point-level test would have caught -- this is the grounds for rule 1, not merely a
   style preference.

## Relationship to the Case List

This file states *how* a test proves a case is carried; the equivalence contract (a
`hard_contracts` entry, not a context file) states *what counts* as a carried case and requires
each carried row to name the specific test satisfying these seven rules.
