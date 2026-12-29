# Slice PR-Body Contract

**Purpose**: State, once and in one place, the shape and provenance of the pull-request body
file `/slice` writes beside each series document — the path convention, the fields assembled
into it, where each field is read from, and the mechanical-assembly guarantee that governs how
the body is produced. Before this note the specification lived only inside
`scripts/slice-series.sh`'s own `ss_write_pr_body_if_absent` header comment and its function
body; this document relocates that specification into a citable context file rather than
restating new judgment about what the body ought to contain.
**Audience**: anyone changing `/slice`'s open/retarget flow, `ss_write_pr_body_if_absent`, or a
roadmap milestone's `title`/`aim`/`gate` fields (each of which this body quotes verbatim).
**Related**: `slice-landing-modes.md` (the landing model this body is opened under),
`../../../core/rules/pr-prohibition.md` (`/slice` is the only sanctioned opener of the forge
request this body becomes), `../../../commands/slice.md` (STEP 6/7, the two read-and-display
call sites that print this body to the operator before any forge call).

---

## Path Convention

The body file lives beside its series document, at:

```
specs/.orchestration/slices/<series-id>/<slice-id>.md
```

`ss_write_pr_body_if_absent` writes exactly this path, derived from the same `<series-id>` and
`<slice-id>` the series document itself is keyed by — never a path the body's own content
determines.

## Write-Once Guarantee

The write is guarded by file presence alone: `ss_write_pr_body_if_absent` returns immediately,
writing nothing, when the path already exists. An already-written body is left untouched and
stays editable by hand until the request is opened — nothing in `/slice` overwrites it on a
later invocation, including a later invocation over the same slice with a changed milestone.

## Mechanical Assembly, No Judgment

The body is assembled mechanically — `jq` reads over `specs/state.json` (and, for a member id
no longer active, `specs/archive/state.json`) plus `printf` — with **no agent dispatch, no model
call, and no summarization**. Every field below is a direct quote or a direct derivation from
already-recorded state; nothing in the assembly path paraphrases, condenses, or editorializes.

## Fields and Their Sources

When the slice id resolves to a `roadmap_milestones` entry in `specs/state.json` (the normal
case for a milestone-cut slice), the body carries:

| Field | Source |
|-------|--------|
| Heading | The milestone's own `title` |
| Opening paragraph | The milestone's own `aim` |
| "Gate this request claims to satisfy" | The milestone's own `gate` |
| "What this request carries" list | One bullet per member task's own `title` — **title only, never `description`**, because a task's description is long, unfiltered prose not safe to quote into a deliverable read outside `specs/**`. Members are listed in the milestone's own declared `batches[].task_ids`-then-`done_ids` order, de-duplicated without re-sorting — never an alphabetized union — and a member id resolving to nothing (neither active nor archived) is skipped rather than rendered as a bare number |
| "How to check it" | The repository's declared closing-gate command, read the same way `verification_scope_closing_gate` reads it (`.claude-extensions.json`'s `verification_scope.closing_gate`), falling back to that function's own documented default (`bash .claude/scripts/verify-deploy.sh`) when the declaration is absent, empty, or not a string |
| Trailing provenance line | `Slice <slice-id> of series <series-id>` — the slice id and series id collapse to this one line rather than being the body's only content |

A fixed disclosure line always follows the gate-check line: "No per-slice check ran: this
request's commit was not built or tested in isolation." — stating plainly that the body's own
assembly performs no verification of its own.

**A member with no title is omitted.** A member id that resolves to an entry carrying no `title`
(an archived entry can) is skipped rather than rendered as a bare dash. A milestone left with no
titled member at all takes the degrade path below.

**The promoted variant.** In a promoted series (`slice-landing-modes.md`, "Promoted Series") the
request's head is a commit the source line already holds, so that disclosure line would be
false. Two lines take its place, in this order:

```
This request's head is <sha>, a commit already on <source branch>; nothing was rebuilt for it.
Merge with a merge commit. A squash or rebase merge lands this content but not this commit.
```

| Field | Source |
|-------|--------|
| `<sha>` | The slice's own `cut_commit`, resolved to a full commit id |
| `<source branch>` | The series document's `source.branch` |

The second line is the one statement of the merge-method constraint a reviewer reads at the
moment of merging: only a merge commit keeps the promoted commit in the target's ancestry.

## The Degrade Path

When no milestone resolves for the slice id — a missing or unparseable `specs/state.json`, no
`roadmap_milestones` entry matching the id, or a matched milestone with no resolvable members —
the body degrades to the original three-line stub, byte-identical:

```
# <title>

Slice: <slice-id>
Series: <series-id>
```

A promoted slice's stub carries the same two promoted lines between the heading and the
provenance lines, since a promoted slice whose id is derived from its commit has no milestone
and would otherwise say nothing about how it must be merged:

```
# <title>

This request's head is <sha>, a commit already on <source branch>; nothing was rebuilt for it.
Merge with a merge commit. A squash or rebase merge lands this content but not this commit.

Slice: <slice-id>
Series: <series-id>
```

This keeps a legacy letter-id series, and the test suite's own base fixture (whose ids can never
match a milestone), working unchanged. `<title>` here is the slice's own title argument, read
only on this degrade path — the milestone-backed body above never uses it, since the milestone
carries its own richer title.

## Where It Is Read Back

`commands/slice.md` re-`Read`s this file from disk and prints it in full at two points, both
immediately before a forge call and never cached from an earlier read: once in STEP 6 when the
operator selects a slice to open (the print IS the approval — no further question follows it),
and once more in STEP 7 immediately before the `gh pr create --body-file`/`glab mr create
--description "$(cat ...)"` call itself. Both reads target the identical path this document
names above.
