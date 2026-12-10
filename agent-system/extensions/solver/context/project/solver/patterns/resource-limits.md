# Resource-Unit Measurement: Prefer It Over Wall Time

Prefer resource-unit measurement to wall-clock time when bounding, comparing, or reasoning about
solver effort. Wall time is sensitive to machine load, background processes, and hardware — the
same problem instance can report wildly different wall-clock durations across runs with no change
to the solver's actual work. A resource unit, in contrast, counts internal solver operations and
is deterministic for a fixed binary and fixed input.

## z3's `rlimit`

z3's `rlimit` counts internal operations (an implementation-defined unit tracking the solver's
own internal work, not wall-clock ticks) and is **deterministic for a fixed binary**: the same
input run twice against the same z3 binary reports the same `rlimit` consumption, independent of
machine load.

```python
solver.set('rlimit', 400000)   # Bound internal operations rather than wall time
result = solver.check()
```

**It is only loosely correlated with wall time.** A problem can consume almost no `rlimit` while
running for a very long wall-clock duration — a documented case consumed almost no `rlimit` over
60+ minutes of wall time, because the bottleneck was in a code path `rlimit` does not account for
heavily. This is exactly why `rlimit` and a wall-clock timeout are used **together** in practice:
`rlimit` catches the common case (runaway internal search) deterministically, while a wall-clock
timeout is still needed as a backstop against the rare case `rlimit` does not weight proportionally.

## cvc5's `rlimit`/`rlimit-per` and `tlimit`/`tlimit-per`

cvc5 exposes both a resource-unit limit (its own `rlimit`, analogous in purpose to z3's but **not
the same unit** — see Non-Comparability below) and a time-based limit (`tlimit`), each in two
forms:

- **`rlimit`** / **`tlimit`** (no `-per` suffix): bound the solver object's **whole lifetime** —
  cumulative resource consumption or cumulative wall time across every `checkSat()` call made on
  that solver instance.
- **`rlimit-per`** / **`tlimit-per`**: bound **each individual `checkSat()` call** independently,
  resetting for every call rather than accumulating across the solver's lifetime.

```python
solver.setOption("rlimit", "400000")       # Cumulative resource bound, whole solver lifetime
solver.setOption("rlimit-per", "50000")    # Resource bound, reset on every checkSat() call
solver.setOption("tlimit", "600000")       # Cumulative wall-time bound (ms), whole lifetime
solver.setOption("tlimit-per", "10000")    # Wall-time bound (ms), reset on every checkSat() call
```

Choose the whole-lifetime form when bounding a long incremental session overall, and the `-per`
form when each individual check within a push/pop loop needs its own independent bound (the
common case for a search loop that calls `checkSat()` many times and must not let one slow call
consume the entire remaining budget).

### `rweight`

When the correlation between cvc5's `rlimit` consumption and actual wall-clock cost drifts for a
particular workload (analogous to z3's loose-correlation case above), cvc5's `rweight` option is
available to reweight how specific internal operations contribute to the `rlimit` count, bringing
the resource unit back into closer alignment with observed wall time for that workload.

## Non-Comparability

**The two solvers' resource units are internally-consistent-per-binary proxies for work and are
NOT comparable to each other.** z3's `rlimit` and cvc5's `rlimit` count different internal
operations with different implementation-defined weightings; a z3 `rlimit` value of 400000 and a
cvc5 `rlimit` value of 400000 do not represent the same amount of solving work, and neither
number predicts the other. Do not:

- Set the "same" numeric `rlimit` value on both backends expecting equivalent effort bounds.
- Report a cross-backend speed comparison in `rlimit` units.
- Treat a resource-unit figure measured on one backend as applicable to the other without
  re-measuring.

A wall-clock timeout is the only unit that is directly comparable across the two backends (both
measure actual elapsed time the same way) — but see the `rlimit`/`tlimit` discussion above for
why a bare wall-clock bound is still the weaker choice for determinism, even though it is the
one unit safe to compare across backends.
