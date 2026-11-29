# Dependency Edge Rationale

Canonical, single-source definition of the two mutually exclusive rationales a `dependencies[]`
edge can carry, the checkability requirement a semantic edge must meet at the point it is filed,
the asymmetry this convention runs opposite to `file_scope`'s own over-declare guidance, and the
`dependency_rationale` field that persists the distinction into `specs/state.json`. Every
authoring site that declares or adds a `dependencies[]` edge references this file by path and
never restates or re-derives any of the below.

## The Two Rationales

A `dependencies[]` edge carries EITHER of two mutually exclusive rationales, never a blend of
both:

- **Semantic**: this task consumes a declaration, a result, or a source that the predecessor
  produces. The successor cannot correctly start until the predecessor's output exists.
- **Serialization**: the two tasks have an unordered `file_scope` overlap (see
  `context/patterns/file-footprint-overlap.md`) and must not land in the same orchestration
  wave, with no semantic content at all — either task could have been written first; the edge
  exists only to keep them from being dispatched concurrently onto the same files.

The field has always expressed both with nothing recording which. The vocabulary already existed
in scattered form before this file: `docs/reference/standards/multi-task-creation-standard.md`'s
"Auto-Derived Dependency Annotation" rule requires a Component-4a-added edge to be annotated
`(auto: file overlap)`, but only in the Component 7 confirmation summary shown to the user for
that one turn — it never reaches `specs/state.json`. `context/patterns/multi-task-operations.md`'s
"File Footprint Overlap as a Serialization Edge" section states flatly that wave assignment
"treats any `dependencies[]` edge as a serialization constraint" — wave assignment is, and stays,
rationale-blind BY DESIGN, which is exactly why nothing ever forced the kind to be recorded: the
one consumer that reads `dependencies[]` for ordering purposes does not need to know which kind
an edge is, so nothing in the ordering path ever created pressure to record it. An edge reading
as semantic when it was filed on nothing but topical or lexical proximity is therefore invisible
to every mechanism except a human re-deriving the whole question from scratch.

## A Semantic Edge Must Be Checkable at the Point It Is Filed

A semantic edge is never asserted from topical or lexical proximity. It is filed only when the
author can name the SPECIFIC declaration, file, or source section the successor consumes from
the predecessor. "These two tasks are about the same area" is not a semantic rationale; neither
is "these two tasks share vocabulary." Both are exactly the shape of error this convention exists
to catch.

**The generalizable trap, from the case that motivated this file**: two probes shared surface
vocabulary — one task's live half was stab WITNESSING (an SH1 witness-direction predicate over a
chosen mosaic set), the other's was stab SELF-REFERENCE (a definability fixpoint obstruction on a
coprime-cycle object). Shared vocabulary, different objects, different fixtures, and neither one
fed the other. A semantic edge filed on the strength of the shared vocabulary alone would have
been — and, in the motivating incident, was — wrong. The check that would have caught it: name
the specific declaration, file, or source section actually consumed. There was none to name,
because nothing was actually consumed.

## The Asymmetry Runs the OTHER Way From `file_scope`

These two conventions are opposite in which error is cheap and which is expensive, and must
never be stated as one shared rule:

| Convention | Cheap error | Expensive error | Guidance |
|---|---|---|---|
| `file_scope` overlap (serialization) | A false collision — costs one orchestration wave. | A missed collision — serializes silently, with no visible symptom until two concurrent writers collide on the same file. | Over-declare `file_scope` (`multi-task-creation-standard.md` Component 4a: "remains strictly worse than over-declaring, because a missed collision serializes silently"). |
| Semantic dependency edge | Omitting a genuinely semantic edge — the successor fails fast when it tries to consume something that is not there yet, so the error surfaces immediately at the point of use. | A spurious semantic edge — see the `[HOLD]`-transitivity cost below for why this is expensive. | Under-assert: file a semantic edge only when the consumed declaration, file, or source section can be named. |

Over-declaring `file_scope` and under-asserting a semantic edge are not in tension — they are
the SAME underlying principle (favor the cheap error over the expensive one) applied to two
rationales whose expensive side points in opposite directions.

## Why the Check Belongs at Filing Time: the `[HOLD]`-Transitivity Cost

An unchecked semantic edge onto a predecessor that later goes to `[HOLD]` silently converts
every transitive successor into a non-dispatchable task. This failure is invisible from any
single task's own record — reading the successor's task entry in isolation shows nothing wrong;
reading the predecessor's task entry in isolation shows nothing wrong. It surfaces only at a
batch run's conclusion stage, when the whole batch is examined together and the stranded
successors are finally noticed. This is the stated reason an author pays the naming check at
filing time rather than deferring it to a later audit: the cost of a spurious semantic edge is
not paid by the task that filed it, it is paid by every transitive successor, and it is paid
silently until a batch-level view exposes it.

## The `dependency_rationale` Field Contract

`dependencies[]`'s own array-of-integers shape is UNCHANGED and remains exactly what every
consumer script reads for ordering, wave computation, and dispatch eligibility. Nothing about
wave assignment or dispatch eligibility reads `dependency_rationale` — it is audit-facing only,
mirroring `parent_task`'s own stated posture (see
`context/reference/state-management-schema.md`'s "Parent Task Field" section).

`dependency_rationale` is an additive, optional object field on a `specs/state.json`
`active_projects[]` entry, sibling to `dependencies[]`. Each key is the STRINGIFIED task number
of a predecessor that appears in that same entry's `dependencies[]` array. Each value is an
object with:

- `kind` (required): one of two enum values, `semantic` or `serialization`.
- `consumes` (required when `kind` is `semantic`, absent otherwise): a string naming the
  specific declaration, file, or source section consumed from the predecessor — the same naming
  this file's checkability section requires.

Convention: omit the key entirely when a rationale is not recorded for a given predecessor,
never write `null` — mirroring `parent_task`'s own omit-when-absent convention.

## Absence Means `unlabelled`, Never `semantic`

An ABSENT `dependency_rationale` entry for a predecessor means `unlabelled`, never `semantic`.
This is what makes the field safely optional: every edge filed before this convention existed,
and every edge filed by a site that does not yet populate it, reads as unlabelled rather than as
a spurious semantic block. An unlabelled edge is not an error — it is simply undiagnosed.

**Disambiguation procedure for an unlabelled edge**: check `file_scope` overlap first (see
`context/patterns/file-footprint-overlap.md`'s Overlap Rule). A bare edge between two tasks
whose `file_scope` entries overlap, with no named consumed artifact anywhere in either task's
record, is a serialization edge. A bare edge between two tasks with no `file_scope` overlap
requires manually re-deriving whether a semantic consumption actually exists, using this file's
checkability requirement above as the bar.

## `update-task-status.sh --depends-on-add` Files Serialization Edges Only

`scripts/update-task-status.sh`'s `--depends-on-add` flag is documented, in its own header, as
the serializing-edge backfill primitive. It records `kind: serialization` for every edge it
adds — a CONSTANT, not a caller-supplied argument, because the flag IS the serializing-edge
primitive by its own contract and carries no path by which a caller could supply a consumed
artifact to name. A semantic edge is never filed through this flag; it is filed at task creation
or by a plan/revise path that records what is consumed, per the field contract above.

## Related Documentation

- `context/patterns/file-footprint-overlap.md` — the directory-prefix overlap algorithm that
  decides whether two tasks' `file_scope` entries collide, which is the mechanical half of the
  serialization rationale and the first step of the unlabelled-edge disambiguation procedure
  above.
- `context/patterns/multi-task-operations.md` — "File Footprint Overlap as a Serialization Edge"
  states that wave assignment treats any `dependencies[]` edge as a serialization constraint,
  i.e. that wave assignment stays rationale-blind by design.
- `context/reference/state-management-schema.md` — the `dependencies` field and (once plumbed)
  the `dependency_rationale` field's full schema documentation.
- `docs/reference/standards/multi-task-creation-standard.md` — Component 4 (the semantic
  interview path) and Component 4a (the automatic serialization path), and the "Auto-Derived
  Dependency Annotation" rule this file's persistence closes the gap on.
