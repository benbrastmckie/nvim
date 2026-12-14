# State-Claim Freshness

## Purpose

A dispatched agent reads `specs/state.json` (or any other shared mutable file) once, early in a
multi-turn dispatch, and is not required to re-read it before making a claim about its content
later in the same dispatch. Across a multi-turn dispatch the file legitimately changes
underneath it — the lead writes to it, a sibling dispatch writes to it, an operator writes to
it. Nothing in the return-metadata contract lets a reader tell a claim made from a fresh read
apart from one made from a now-stale, first-turn snapshot: both arrive as plain prose in the
same return. This file states the mechanism that makes that distinction visible
(`state_claim_reads`, `### state_claim_reads (optional)` in
`context/formats/return-metadata-file.md`) and the lead-side rule that holds independently of
whether the mechanism was used.

This is a **different mechanism from dispatch-identity freshness**
(`context/contracts/dispatch-freshness-precheck.md`). That contract answers whether *this
dispatch itself* is still the live one for its task — a `dispatch_seq` counter comparison,
checked once at dispatch *consumption* time, against supersession by a newer dispatch or a
terminal task status. This contract answers a narrower, later-arising question: whether a
*claim about a file's content*, made partway through a dispatch that is itself still perfectly
live, still matches that file's current state. A reader who finds this file while searching for
"freshness" and is actually looking for the dispatch-identity check should follow the pointer
above instead; the two never substitute for each other.

## The Mechanism: `state_claim_reads`

An agent that is about to assert something about the content of a shared mutable file may record
the read that assertion rests on as a `state_claim_reads[]` entry on `.return-meta.json` — see
`context/formats/return-metadata-file.md`'s `### state_claim_reads (optional)` section for the
full field shape (`path`, `read_mtime`, `read_at`, `claim`). The field is optional and cheap: one
`stat` call per claim, using the portable idiom already established in
`orchestrate-recover-outcome.sh` (`stat -c %Y "$path" 2>/dev/null || stat -f %m "$path"
2>/dev/null || echo 0`), not a new per-turn discipline. An agent that never asserts anything
about a shared mutable file's content never populates this field, and that is the unremarkable,
expected default.

## The Comparator's Contract

`scripts/skill-base.sh`'s `skill_read_metadata` — the one chokepoint every skill's postflight
already calls to read `.return-meta.json`, independent of task type or whether the caller is the
`/orchestrate` loop or a direct skill invocation — compares each `state_claim_reads[]` entry
whose `path` resolves to `specs/state.json` against that file's live mtime, using the same
portable idiom. When the live file is newer than the entry's recorded `read_mtime`, it emits a
loud, non-blocking `[skill-base] WARNING: STATE_CLAIM_STALE in <meta_file>: ...` line quoting the
entry's own `claim`, and calls `system-defect-record.sh --defect-class STATE_CLAIM_STALE` to
leave a durable record — mirroring the adjacent `ARTIFACTS_SHAPE_MISMATCH` block's exact idiom.

This is deliberately **advisory, never a refusal**: `SUBAGENT_STATUS` is never touched by this
check, and postflight never fails on it. A stale claim is usually still informative about what
the agent believed at read time — the goal is visibility, not prevention (matching this task's
own NON-GOAL: agents are never required to re-read state on every turn). The comparator's scope
is deliberately narrow: only an entry naming `specs/state.json` is mechanically checked.
`specs/state.json` is the one shared file postflight already has standing and access to
authoritatively re-check; an entry naming any other `path` is carried through, recorded but
unexamined, by design — not a gap to close later, a scoping decision this file documents on
behalf of that one.

`STATE_CLAIM_STALE` is registered in `context/patterns/system-defect-discrimination.md`'s
Signal A table (and its detection-point registry, Class (a), "loud but unactioned") — a
dispatched agent carrying a claim this check marked stale was still loud about it; it is
`system-defect-discrimination.md`'s job, not this file's, to say what does or does not count as
an agent-system defect warranting that registry's attention.

## The Lead-Side Rule (Holds Independently of the Field)

A returning agent's assertion about `specs/state.json` content is **unverified until re-read**,
and must never be relayed to a user or operator as settled fact. A `state_claim_reads` entry —
or its absence — is evidence of what the agent *believed* at read time, never a guarantee about
the file's *current* state: the entry can be honest and still stale, the same way an empty
`state_claim_reads` array can accompany a claim that happens to still be accurate. This rule
holds **whether or not the field above is populated**: a dispatch that never files a
`state_claim_reads` entry carries exactly the same obligation on the lead's side as one that
does, because the field is a convenience for making staleness visible, not a precondition for
the underlying risk. The one-sentence form of this rule lives in the always-loaded
`merge-sources/claudemd.md` surface (feeding `.claude/CLAUDE.md`), pointed at this file by name
for the full rationale.

## Related

- `context/contracts/dispatch-freshness-precheck.md` — the adjacent-but-distinct
  dispatch-*identity* freshness check; see "The Mechanism" section's opening paragraph for the
  full discrimination.
- `context/formats/return-metadata-file.md`'s `### state_claim_reads (optional)` section — the
  normative field shape.
- `context/patterns/system-defect-discrimination.md` — the `STATE_CLAIM_STALE` Signal A
  registration and detection-point registry entry.
- `scripts/skill-base.sh`'s `skill_read_metadata` — the comparator implementation, alongside the
  `ARTIFACTS_SHAPE_MISMATCH` block it mirrors.
