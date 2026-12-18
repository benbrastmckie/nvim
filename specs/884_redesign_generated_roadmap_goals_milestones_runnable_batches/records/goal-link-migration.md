# Goal-to-milestone links: this repository's assignments, and the other stores' instruction

The redesigned roadmap renders each goal with one line per milestone under it, drawn from that
goal's own `milestone_ids`. A milestone named by no goal renders under a plain "No goal" bullet,
so an unassigned milestone is visible rather than lost -- but it is unassigned, and assigning it
is a membership judgment no mechanism derives.

Measured in this repository before the write: 29 milestones, 15 named by no goal
(`M22 M31 M28 M12 M2 M7 M18 M21 M14 M29 M13 M20 M19 M16 M11`), and `G4` carrying no
`milestone_ids` and no `gate`.

## Assignments made

Eight of the fifteen were assigned. Each was placed under the goal whose own stated aim covers
the milestone's own stated aim -- not under the goal it is merely adjacent to.

| Goal | Milestone | Ground |
|---|---|---|
| G1 — `/slice` is the only review path, and dead surfaces are deleted | M22 | What `/slice` still owes its operator after the first real series. The goal's subject, directly. |
| G1 | M11 | The git surfaces (`/slice`, `/please`, `/tag`) leave core for a git extension. A deletion from core of the surfaces this goal is about. |
| G2 — `/orchestrate` is the only lifecycle entry point, and token-cheap | M31 | A run's account of its own effects: a write that escapes its scratch, a dispatch death reported as the wrong one. The lifecycle's own truthfulness about what it did. |
| G2 | M28 | A value the system was handed, silently discarded: a state write whose spilled binding reads null, a git guard permitting a discarding stash form. Both are lifecycle machinery every dispatch's postflight depends on. |
| G2 | M16 | A gate or validator that refuses conforming work, including a redeploy phase that cannot be declared without polluting its own file scope. These are the gates lifecycle work passes through. |
| G2 | M12 | The verification battery means what it says, and narrows to what an edit touched. Narrowing the battery to the touched set IS the token-cheapness half of this goal. |
| G3 — Counts and rosters are generated, never transcribed | M18 | What the system says about its own backlog and its own docs is true: a taxonomy that classifies rather than guesses, duplicate and stranded verdicts that hold. The goal is truthful generated self-description; this is its content. |
| G5 — Solve remotely, cache locally, and witness the proof here | M7 | Closes the build-guard stale-replay hole at both entry points. The goal's own rule is that a proof counts as checked only when the local replay gate passes; this milestone is where that gate is repaired. |

## Deliberately left unassigned

Seven milestones name a body of work no current goal's aim covers. No new goal was created --
creating one is `/roadmap`'s judgment, made against the operator's own direction, not a side
effect of a linking pass. Each renders under the "No goal" bullet, visible and honest.

| Milestone | Why no current goal covers it |
|---|---|
| M2 | Sapience linked projects, capture activation, collaborator access. No goal names the hosted vault or its collaboration surface. |
| M13 | The local email stack moves from Himalaya to notmuch. No goal names email. |
| M14 | Extension-owned gates and hooks: promote cslib, rule the books hook. Its subject is which layer OWNS a gate, which no goal states as an aim. |
| M19 | The extension loader trusts its project root. Loader correctness; no goal names the loader. |
| M20 | Literature retrieval reports what actually happened. No goal names literature. |
| M21 | The port off Bash as a translation extension emitting its work as tasks. No goal names the port. |
| M29 | An extension carries the house rules its consumers keep asking for by hand. Same ownership subject as M14; no goal states it. |

`G4` ("Rank work by what a defect costs") is left with no `milestone_ids`, deliberately. Its aim
is a RANKING PRINCIPLE the operator applies when ordering everything else, not a container of
work: by its own terms every milestone is rankable under it, so assigning members would classify
nothing. It also carries no `gate`, consistent with having no work of its own to close. A goal
with no `milestone_ids` renders its bullet alone, with nothing under it, which is the correct
rendering for a principle.

## Verification performed

Read back from `specs/state.json` directly with `jq` after the write:

- No milestone id appears in more than one goal's `milestone_ids`.
- No `milestone_ids` entry fails to resolve to a `roadmap_milestones` id.
- The unassigned set is exactly `M2 M21 M14 M29 M13 M20 M19` — the seven recorded above.

The write went through `scripts/state-write.sh` with per-element `+=` updates keyed on each
goal's own `id`, never a wholesale `.primary_goals = [...]` assignment, so no entry outside the
four updated goals was touched.

## Instruction for the four string-shaped stores

BimodalLogic, sapience-app, sf1-engine and `.dotfiles` each store every goal as a BARE STRING, not
an object. A bare string carries no `milestone_ids`, so in those repositories every milestone
renders under the "No goal" bullet until the goals become objects. That is honest and loses
nothing; it is also not useful, and closing it is a per-repository pass.

For each store, the pass is:

1. Read the store's own `primary_goals` strings and its `roadmap_milestones` ids, titles and
   aims. Do not work from this repository's goals — they are this repository's.
2. For each existing string, author one goal OBJECT preserving the string's own text: `title` (<=
   80 characters, the short name), `aim` (<= 500, the statement the string already carries, cut
   to the bound rather than rewritten), an `id` matching `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` and
   unique in that store, and `milestone_ids` naming the milestones whose own aims that goal's aim
   covers.
3. Leave unassigned, with a recorded reason, every milestone no goal's aim covers. Create no new
   goal to absorb a leftover.
4. Write through that repository's own `scripts/state-write.sh`, with per-element updates, never a
   wholesale `.primary_goals` assignment.
5. Run `bash .claude/scripts/validate-state.sh` in that repository and confirm the roadmap entry
   integrity check reports no new finding, then regenerate the roadmap and read the goal section.

`roadmap-agent` MUST NOT perform step 2 unprompted: a bare-string goal is a permanently valid
shape, and rewriting one into an object is an authored decision the operator asks for.

### The `sf1-engine` precondition

`sf1-engine`'s kernel reads `primary_goals` through a string-only filter
(`sf1-v2/kernel/src/dashboard-export/derive.ts`, with `src/check/roadmap.ts` reading the same
state fields). Migrating that store's goals to objects empties its dashboard export's goals array
until that reader accepts the object shape. The reader change lands FIRST, in that repository, and
it is that repository's call — step 2 is blocked there until it does.
