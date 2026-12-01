# Handoff Blockers Admission Criterion (Canonical Fragment)

This file is the single authoritative source for the `blockers[]` admission criterion and the
continuation-on-partial statement that every handoff-authoring agent carries immediately after
its existing `summary`/`blockers` boilerplate paragraph. It exists so the wording has exactly
one place to edit, instead of drifting independently across the handoff-writing corpus.

## Generated-Copy Source, Not an `@`-Import

**This fragment is a generated-copy source, read by a human or a lint script — it is NOT
`@`-imported into agent bodies at spawn time.** `@`-references inside an agent body do not
auto-resolve when Claude Code spawns a subagent — see
`context/contracts/no-task-references-bullet.md`'s "Generated-Copy Source, Not an `@`-Import"
section for the empirical finding this fragment reuses rather than re-proves. An agent body
carries a **literal copy** of the paragraph below; `lint-agent-contracts.sh`'s admission-prose
presence check keeps every copy in sync by comparing it against this file at runtime, never
against a hardcoded string baked into the lint.

This is the same generated-copy-plus-lint shape `no-task-references-bullet.md` and
`modified-files-bullet.md` already established (Checks C/G/H/L), applied here to a third
constraint.

## The Canonical Paragraph

Copy this exact paragraph into the target agent's handoff-writing section, immediately after the
existing `summary`/`blockers`-are-both-required boilerplate paragraph, followed by a blank line:

```
The engine that routes a `partial` return reads only `blockers | length`; it never reads what
any entry says. An entry in `blockers[]` therefore asserts that progress on this task is
PREVENTED right now — it is not a place for a resolved or informational retrospective note. A
note about something that already resolved (a transient failure that was worked around, an
observation with no open consequence) belongs in `summary`, which the engine does not count
toward routing. On `status: "partial"`, set `continuation_path` to this dispatch's own handoff
markdown artifact — see `docs/architecture/handoff-schema.md`'s `### continuation_path` field
definition. The two omissions are independently sufficient to strand the task: a continuation
pointer present routes a blocker-bearing `partial` to `implement` regardless of `blockers[]`;
its absence routes the task to human escalation instead, whether or not anything in `blockers[]`
is still a live blocker.
```

The anchor substring the lint extracts at runtime, taken verbatim from the opening of the fenced
paragraph above, is: `The engine that routes a \`partial\` return reads only \`blockers | length\``.

Any lint reading this fragment MUST extract this exact substring with `grep -F` from the fenced
block above, never a hardcoded copy baked into the lint script itself — the same mechanism
Check C and Check L already use against their own fragments.

## Classification Rule: Which Agents Must Carry the Paragraph

An agent MUST carry this paragraph **if and only if it is a handoff writer**, using the same
derivation `lint-agent-contracts.sh` Check J already applies
(`enumerate_dispatchable_agents` plus `_check_j_locate_handoff_section`). The population is
**derived, not curated**: there is no separate enumerated array of file paths maintained in this
fragment or in the lint for this check, and Check N's curated-array nets need no extension for
it (Check N's two nets cover only Check G's and Check M's curated arrays, neither of which this
check introduces). A file that Check J treats as a non-writer (the "never write one" contract
case) is correspondingly out of scope for this paragraph too.

## Placement

The paragraph goes immediately after the agent's existing `summary`/`blockers`-are-both-required
boilerplate paragraph, inside the same bounded handoff-writing section Check J already locates.
It must land strictly before whatever heading follows that boilerplate paragraph in the
unmodified file — a copy that lands after the section boundary is not visible to a
section-scoped lint and does not satisfy the Classification Rule above.

## Acceptance Item 4: Why No Mechanical Admission Guard Is Added

No mechanical check inspects a `blockers[]` entry's own content to decide whether it is actually
blocking. The reason is that blocking-ness is a **semantic** property of what the entry claims,
not a **syntactic** property of its text. The worked counterexample that motivated this fragment
was a well-formed, correctly-shaped `blockers[]` entry whose own prose ended "No blocker prevents
resuming phases 4-8 in a normal dispatch" — a textbook example of a resolved note, carrying no
textual marker that would let a keyed predicate distinguish it from a genuine, still-open
blocker. Any text-keyed guard would either miss entries phrased like this one, or
false-positive on a genuine blocker whose text happens to mention a partial resolution. A guard
that instead forced a `continuation_path` whenever `blockers[]` is non-empty would break the
legitimate external-blocker case, where routing to `needs_human` (no continuation pointer, a
populated `blockers[]`) is the intended outcome, not a defect.

The lint this fragment's propagation adds (see `lint-agent-contracts.sh`'s admission-prose
presence check) is therefore a **prose-presence guard**, not an admission guard: it fails when a
derived handoff writer's bounded handoff-writing section does not carry this paragraph, and it
makes no judgment whatsoever about what any actual `blockers[]` entry on any actual handoff
asserts. Conflating the two is a category error this fragment exists partly to prevent.

## `validate-handoff.sh` Check 5's Non-Fatal WARN Is Deliberate, Not an Oversight

`validate-handoff.sh`'s Check 5 — the check that would otherwise require a `continuation_path`
whenever `status: "partial"` — is a deliberate non-fatal `log_warn`, not a gap left to be closed
later. Promoting it to a hard failure would reject the handoff outright and discard real,
already-completed work recorded elsewhere in the same artifact. A future reader encountering the
WARN should not treat it as an unfinished check to strengthen; the ruling already stands.

## What the Lint Verifies Mechanically vs. Reads as Guidance

`lint-agent-contracts.sh`'s admission-prose presence check mechanically verifies, per derived
handoff writer:
- The paragraph's anchor substring above is present, verbatim (read from this fragment at
  runtime via `grep -F` — never a hardcoded copy in the lint).
- The anchor is found inside the writer's bounded handoff-writing section, located by the same
  mechanism Check J uses — a copy of the paragraph elsewhere in the file does not satisfy the
  check.

Everything else in this fragment — the admission criterion's reasoning, the acceptance-item-4
record, and the Check 5 rationale — is human-read guidance; the lint does not and cannot verify
that an agent's actual `blockers[]` usage conforms to the criterion, only that the agent's own
authoring prose states it.
