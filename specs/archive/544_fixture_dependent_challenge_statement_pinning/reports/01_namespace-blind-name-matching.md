# Report: Namespace-Blind Name Matching in `--check`

**Date**: 2026-12-08
**Type**: Finding folded in from a separate measurement
**Scope**: `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`

## Why this is filed here

This finding was measured independently and proposed as its own task. The backlog
reconciliation audit returned `subset-of-open` against this record, which already owns the
declaration-matching regex (`DECL_RE`) in the same script, and the operator chose to fold it in
rather than open a parallel record against the same function. It is a second measured symptom
of this record's territory, not a second task.

## The finding

`lean-challenge-snapshot.sh --check` exits 71 reporting drift on `of_isStateLocal` when the
conforming declaration is `StateLocal.of_isStateLocal`. The conformance file proves the
namespace-qualified name; the check compares against the bare one and sees a mismatch. The
verdict is a false negative: nothing had drifted.

Measured 2026-12-08 against a Lean project whose 23 pinned statements all conform. The
implementing dispatch predicted the exit-71 result in advance, worked around it, and recorded
the check as advisory-only in its own summary — so the practical effect is an advisory gate
that a reader has been taught to disregard, which is worse than an absent one.

## Relation to the locale fix in the same comparison

`specs/archive/246_snapshot_locale_independent_identifier_comparison/` fixed a different false
mismatch in this same identifier comparison: two identifier lists sorted under two different
collations were fed to `comm`, which silently corrupts its output when its inputs disagree on
order. That fix addressed ordering. This finding is about the *form of the name being compared*
— bare versus namespace-qualified — and is not covered by it.

Two false-negative classes in one comparison suggests the comparison wants a single explicit
normalization step (collation and namespace qualification settled in one place) rather than a
third point fix. Whether that is in scope here, or belongs with the `DECL_RE` work this record
already owns, is a planning decision for this task.

## What a fix must satisfy

- `--check` passes on a project whose conformance file proves a namespace-qualified declaration
  that the pinned list names bare, with no drift reported.
- A genuine drift is still caught: a pinned statement whose declaration is absent or whose
  statement changed must still exit non-zero.
- The two normalizations (collation, namespace qualification) are applied at one site, so a
  future reader can see what "the same identifier" means without reading two archived records.
