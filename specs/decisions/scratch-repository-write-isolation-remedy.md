# Decision Record: Scratch-Repository Write Isolation Remedy

## The Reproduced Mechanism

A dispatched agent thread's working directory resets to its own starting directory (the primary
repository root) at the beginning of every new Bash tool invocation. A `cd` issued in one Bash
tool call has no effect on any later, separate Bash tool call. A bare relative-path write issued
in that later call silently resolves against the reset starting directory instead of whatever
scratch location an earlier call `cd`'d to, with no error reported anywhere — the only observable
evidence is `pwd`'s own output at the start of the later call, which an agent has no reason to
print defensively.

This was confirmed by direct reproduction, held against two distinct call shapes:

- **Same-call `cd` then relative write (safe).** A `cd` into a scratch directory followed by
  several relative-path writes, all inside one Bash tool call, landed every write correctly and
  exclusively inside the scratch location. No leak occurred.
- **Cross-call `cd` then relative write (the hazard).** A `cd` into a scratch directory in one
  Bash tool call, followed by a bare relative-path write in a separate, later call, resolved that
  write against the primary repository root — not the scratch directory the earlier call `cd`'d
  to. This reproduces the task's originating incident exactly.

This settles the originating task description's own framing. That description attributed the
incident to "relative-path writes issued after a mid-script `cd`... in the same Bash call." That
specific attribution is disproved by the same-call reproduction above: the same-call shape is
safe. The actual mechanism is cross-call, not same-call.

## The Three Options and Their Verdicts

The originating task named three candidate remedies and asked for a reasoned choice among them.

### Option A — Documented recipe change: CHOSEN

Every write destined for a disjoint scratch repository uses an absolute path, or a path explicitly
prefixed by the scratch repository's own path variable, in every Bash tool call used to build or
populate it — regardless of any `cd` issued earlier in the same call or in any prior call. This
directly closes the reproduced cross-call mechanism at the point where it actually occurs. It
costs nothing in false positives, because it is advisory documentation rather than a blocking
check, and it requires no new mechanism of any kind.

### Option B — Write-time guard hook refusing a relative-path write in a `cd`-bearing call: REJECTED

The hook shape the originating task named — refuse a relative-path write in a Bash call that also
contains a `cd` — targets the same-call shape, which was reproduced **safe**, not the cross-call
shape, which is the actual hazard. A hook built exactly as specified would fire on ordinary,
correct shell usage and provide zero protection against the real mechanism.

Measured basis for the false-positive cost: 22 of this repository's own test scripts under
`agent-system/extensions/core/scripts/tests/` use the same-call `cd`-then-relative-write idiom
safely, in routine, legitimate use (re-confirmed at starting commit `c990461c2` via
`grep -rlE '^\s*cd ' agent-system/extensions/core/scripts/tests/*.sh | wc -l`). A hook targeting
this shape would false-positive against all 22.

### Option B' — A correctly-targeted (cross-call) stateful guard hook: REJECTED, for now

Separately from the originating task's own hook specification, a hook that actually targeted the
cross-call mechanism was also considered and rejected for this round. In isolation, the dangerous
call — a bare relative-path write issued under the mistaken belief that an earlier call's `cd`
still applies — is textually identical to an ordinary, intentional relative-path write against the
real repository. No stateless, single-command PreToolUse hook can distinguish them; a correct hook
would need new cross-Bash-tool-call session state (tracking what a prior call in this session last
`cd`'d to, and whether a later write's relative path collides with it). That is a materially new,
stateful mechanism, disproportionate to the probability and consequence of this one mistake once
Option A already closes the hazard at zero false-positive cost.

### Both (A and B/B'): REJECTED

As a consequence of rejecting B and B' individually, the "both" combination is also rejected —
there is no remaining case for layering a hook on top of the recipe change.

## Deferral Condition

If a repeat incident of this same mechanism occurs despite the documented recipe change landing
and being reachable at the point of use, that repeat incident — not a hypothetical concern raised
in advance — is the signal to reconsider a stateful, cross-call guard hook (Option B'), with its
own measured false-positive evaluation performed at that time. This is not a retrofit of the
single-command hook shape rejected as Option B above, which remains closed regardless of any
future incident: Option B targets the wrong call shape and gains no additional merit from
recurrence.

## Non-Goals Preserved

This decision does not forbid scratch repositories or end-to-end demonstration against a deployed
tree. The demonstration that produced the originating incident was itself correct and valuable,
and caught two real defects in the same run. The remedy is a change to how a scratch-repository
write is addressed, never a prohibition on building one.
