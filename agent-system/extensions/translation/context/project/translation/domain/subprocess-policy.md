# Subprocess Policy: Which Layer May Start a Process

The single highest-leverage idiom-mapping question a port must answer before any module lands:
which layer, if any, is allowed to start an external process. Answered wrong, every module ends
up shelling out to the same handful of programs the port was meant to retire, and the port
delivers a thinner wrapper over the same shell dependency rather than a native replacement.

## The Policy Shape

A per-program, per-module table naming each external program the shell-backed implementation
invoked, which module (if any) may still invoke it natively, and under what condition:

| Program | Permitted module(s) | Condition |
|---|---|---|
| `git` | the module owning VCS operations | unconditional within that module |
| a declared stage handler | the orchestration entry layer | never while holding a lease (see `flock-to-typed-lock.md`) |
| `ps` | the lock module | only to check a foreign lock holder past its heartbeat bound |
| `python3` | the entry layer, transitionally | explicitly time-boxed; named as debt, not a destination |
| `bash`, `sh`, `jq`, `flock`, `node`, `bun` | none | nowhere -- each has a typed replacement elsewhere in this mapping |

Adapt the specific program list and module names to the target repository; the *shape* --
program, permitted module, explicit condition -- is what a port must reproduce, not this
exact table's entries.

## Measured Motivation

A real port's process census found roughly half its external-process call sites (28 of 52)
starting `bash`, `jq`, or `flock` where a typed replacement already existed elsewhere in the
layering, and a single `jq` or `bash` start cost on the order of 1.6-2.2 ms before the invoked
program did any real work -- pure process-start overhead, paid on every call, for work a native
module could do in-process.

## Double Enforcement

State the policy once; enforce it twice, so a single missed review cannot let a violation land:

1. **An import lint** restricting which modules may import the child-process-spawning primitive
   (e.g. `node:child_process`) at all -- a module not in the table's permitted list cannot even
   import the capability.
2. **A process census at cutover** -- a point-in-time audit of every live subprocess-start call
   site against the table, run once the module set is believed complete, catching anything the
   import lint's static check could not (a permitted module using its allowance outside the
   table's stated condition).

## What a Case List Entry Looks Like

A dropped row citing this reason states "no owner in this module" -- the case exercised a
subprocess-starting behaviour that the table assigns to a different module entirely, or to no
module (the program is retired outright). This is a layer-reassignment-adjacent reason: the
underlying behaviour may still carry, just under the table's named owning module.
