# `flock` Becoming a Typed Lock

`flock`-based mutual exclusion becomes a typed lock module, placed at a low layer (below any
domain logic that needs to acquire it) so every higher-layer module shares the same lock
implementation rather than each reinventing its own wrapper.

## Budget

A real port measured the typed lock module at roughly 1 ms uncontended, against roughly 180 ms
for the equivalent shell-side liveness check. Liveness detection (is the holder of a stale lease
still alive) falls back to process-table inspection (`/proc`, or `ps` where `/proc` is
unavailable) only as a platform fallback, never as the primary mechanism -- the primary
mechanism is the lease's own heartbeat/expiry data.

## Required Test Shape

Concurrency correctness cannot be asserted from a single-process unit test, because the whole
point of a lock is contention between processes. The test strategy (see
`test-strategy-translation.md`) requires:

- **Real-process concurrency tests.** Spawn genuinely separate processes contending for the same
  lock; a same-process simulation of "two callers" does not exercise the actual mechanism (file
  descriptor semantics, OS-level advisory locking) the module depends on.
- **A negative control.** The suite must include a case that removes the lease and asserts the
  protection actually fails without it -- proving the test would have caught a regression, not
  merely that the happy path passes. A lock suite with no negative control cannot distinguish
  "the lock works" from "the test never exercised contention."

## What a Case List Entry Looks Like

A dropped row citing this reason is rare, because lock semantics are exactly the kind of
behaviour that must carry (a race condition and a correctness bug are the costliest kind of
regression for this class of module to reintroduce silently). Expect most `flock`-adjacent cases
to carry, restated against the typed lock module's own API, with the carried row naming the
negative-control test explicitly.
