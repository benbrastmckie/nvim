# The Known-Failing Ledger: Comparison-Only Verdict Discipline

A port's full verification battery frequently cannot be made fully green by a single module
task -- some failures are committed, out-of-scope debt belonging to a different module's own
closing work, not a regression this task introduced. The sanctioned answer is a known-failing
ledger plus a comparison-only verdict script, never a verification step that silently treats an
expected failure as a pass.

## The Discipline

The verdict script owns exactly one thing: a *comparison* between the battery's live run and a
committed `known-failing.json` (or equivalent) recording exactly which checks are expected to
fail right now, and why. It re-derives no count, no corpus, and no baseline arithmetic of its
own -- it cannot drift from the battery's own semantics, because it never recomputes anything the
battery already computed.

It exits non-zero on either of two conditions, both load-bearing:

1. **A stale entry** -- something the ledger records as failing that the live run now passes.
   This is deliberately a failure, not a silent pass-through: a stale entry means the ledger
   itself is now wrong and must be updated (by removing the entry), not left to quietly
   legitimize a debt that no longer exists.
2. **Any guard note** -- an annotation on a ledger entry marking it as requiring human attention
   before it can be trusted as still-accurate. A guard-noted entry fails the verdict until the
   note is resolved, regardless of whether the underlying check's pass/fail status matches the
   ledger.

## Why This, and Not a Looser Mechanism

A verification step that simply ignores known-broken checks has no way to notice when "known
broken" becomes stale, and provides no forcing function to ever fix the debt -- the checks stay
broken indefinitely because nothing re-examines them. The ledger's header states the discipline
plainly: a known-failing entry records committed, out-of-scope debt, and appearing in the ledger
never legitimizes that debt -- it is a tracked IOU, not a waiver.

## Guarding Against Misuse

The ledger can become a place to park real regressions if nothing checks that it stays honest.
Both guards above exist specifically to prevent that: the stale-entry check catches an entry that
should have been removed, and the guard-note mechanism lets a reviewer flag an entry as needing a
second look without having to silently trust it. Ship both guards with the ledger in the same
task that lands it -- a ledger without them is not this pattern, just a looser mechanism wearing
its name.
