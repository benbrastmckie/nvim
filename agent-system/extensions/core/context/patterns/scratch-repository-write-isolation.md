# Scratch-Repository Write Isolation

**Purpose**: State the write-path rule for building or populating a disjoint scratch repository
(for example, a throwaway git repository under the session scratchpad used to demonstrate a
mechanism end-to-end), and the reproduced mechanism it closes.
**Audience**: Any dispatched agent constructing a scratch repository separate from the primary
repository it is working in.
**Related**: `../standards/shared-worktree-discipline.md`.

---

## The Rule

Every write destined for a disjoint scratch repository uses an absolute path, or a path
explicitly prefixed by the scratch repository's own path variable — for example
`"$DEMO/specs/TODO.md"`, never a bare `specs/TODO.md` — in every single Bash tool call used to
build or populate it, regardless of any `cd` issued earlier in the same call or in any prior
call.

## What This Rule Is Not About

A `cd` into a scratch directory followed by one or more relative-path writes, all inside the same
Bash tool call, is safe and is a common, legitimate idiom. This rule does not apply to that case.
Reproduction confirmed that same-call `cd`-then-relative-write lands every write correctly and
exclusively inside the scratch location, with no leak into the primary repository. Do not
over-apply this rule to that case, and do not propose a guard against it — that call shape is not
the hazard.

## The Hazard This Rule Closes

The hazard is cross-call: a `cd` issued in one Bash tool call, relied upon by a bare relative-path
write issued in a separate, later Bash tool call. Reproduction confirmed this exactly: `pwd` at
the start of the later call reported the agent's own starting directory (the primary repository
root), not the directory an earlier call `cd`'d to. The relative write in that later call landed
at the primary repository root, silently, with no error reported in either call. The only
observable evidence was `pwd`'s own output — an agent has no reason to print it defensively on
every call, and the write's apparent success gives no signal that anything went wrong.

This is why a dispatch's own successful-looking scratch-repository build (correct content
confirmed to have landed inside the scratch repository) does not by itself rule out a second,
leaked copy at the primary repository root: both writes can land from the exact same line of a
later call, one correctly inside the scratch repository via an absolute path and one incorrectly
at the primary repository root via a bare relative path that no longer resolves where the agent
expects.

## The Underlying Cause

A dispatched agent thread's working directory resets to its own starting directory at the
beginning of every new Bash tool invocation. Working directory does not persist across Bash tool
call boundaries for a dispatched agent thread. This is a property of the harness that dispatches
agent threads, not a sandboxing defect or a path-resolution bug in any script this repository
owns — do not chase it as one.

## Why No Guard Hook Exists For This

A write-time guard hook that refuses a relative-path write in a Bash call that also contains a
`cd` targets the safe, same-call case above, not the cross-call hazard, and would false-positive
against routine, legitimate shell usage throughout this codebase's own test suite. A hook that
correctly targeted the cross-call case would need new cross-Bash-tool-call session state (what did
an earlier call in this session last `cd` to, and does a later write's relative path collide with
it), which is a materially new, stateful mechanism disproportionate to the hazard once this rule
closes it at zero cost. See `specs/decisions/scratch-repository-write-isolation-remedy.md` for the
full reasoning and the rejected alternatives.
