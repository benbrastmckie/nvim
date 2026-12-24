# `jq` Pipelines Becoming Typed Data

A `jq` pipeline's replacement is not a JSON library call bolted onto the old shape -- it is a
module with three layers:

1. **Schema layer** -- the typed shape of the data the pipeline was querying or transforming.
2. **Model layer** -- the operations over that shape (the pure decisions a `jq` filter expression
   was encoding).
3. **Store layer** -- the single owner of read-modify-write against the backing file, so no two
   call sites race to read-then-write the same document independently.

Collapsing these three into one function that "calls `jq` but in TypeScript" reproduces the
shell side's own failure mode: every call site re-reads and re-writes the whole document, and two
concurrent operations can race unless a lock (see `flock-to-typed-lock.md`) or the store's own
serialization prevents it.

## Why the Store Layer Specifically

A `jq`-based script typically reads the whole document, filters/transforms it, and writes the
whole document back, trusting that nothing else touched it in between (or defending against that
with a `flock` wrapper). The typed store layer either makes that same read-modify-write atomic
internally, or exposes narrower operations (`addEntry`, `updateStatus`) that never require a
caller to round-trip the whole document through its own hands.

## Measured Payoff

A real port measured whole-state update at a median of roughly 2 ms natively against roughly
46 ms for the equivalent shell-and-`jq` round trip, and a full-state consistency check at a 20 ms
budget against roughly 363 ms for the shell-based validator. These are the numbers that make a
benchmark-registration entry (see `patterns/shared-registration-census.md`) worth landing in the
same task as the module itself, rather than as an afterthought: the ratio is the result, not a
curiosity.

## What a Case List Entry Looks Like

A `jq`-filter case carries if its underlying query or transform is still exercised, now against
the typed model; it is restated, never silently matched to "the store module's tests cover this
somehow." A dropped row citing this reason names the specific filter expression's behavioural
content and states that structured data replaces the pipeline, not merely that `jq` is gone.
