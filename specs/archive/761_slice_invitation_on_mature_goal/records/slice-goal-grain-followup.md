# Follow-up: a goal-grain entry point for `/slice`

## Status

Named as a route, deliberately not built in this task.

## What exists today

`scripts/milestone-review-handoff.sh` prepares a review invitation at goal grain, drafting
`specs/goals/<gid>-review-handoff.md` and printing one invitation line. That line invites a
MILESTONE-grain cut, because `/slice` has no goal-grain entry point: `commands/slice.md`'s
STEP 1 resolves its candidate through `milestone_maturity_candidate`, STEP 4 drafts one slice
per ready milestone, and nothing in that file reads `primary_goals` anywhere. The goal handoff
states this limit in its own `## Next Step` section rather than leaving the operator to infer it.

## What a goal-grain path would need

1. A `goal_maturity_*` sibling in `scripts/lib/milestone-maturity-lib.sh` — a goal-grain
   candidate resolver and predicate, built the way the milestone-grain pair is built, reusing the
   same member done-ness rule rather than restating it.
2. Goal branches in `commands/slice.md`'s STEP 1 (candidate resolution) and STEP 4 (slice
   drafting), so a goal resolves to a slice or an ordered stack of slices.
3. A goal-level `file_scope` union across every member milestone's tasks. This is the part with
   no existing analogue: a milestone-grain slice unions one milestone's members' scopes, and a
   goal spans several milestones whose scopes may overlap or conflict.

## Why it is not built here

`/slice` lives in the git extension, not in core. This task's whole edit surface is core's own
source store plus the one standards section recording the decision, and nothing in the task's
completion criteria requires a goal-grain cut — only that the goal-grain INVITATION exists and
that its grain is stated honestly.

## Separate observation, measured during this work

`scripts/tests/test-check-working-tree-residue.sh` carries no exec bit in either the source store
or the deployed tree, so `scripts/tests/run-all.sh` SKIPS it with its own
`not executable (exec-bit regression?)` notice. The suite itself is green when invoked explicitly
as `bash <path>` (16 passed, 0 failed). This is pre-existing and unrelated to the goal-grain
invitation work; it is recorded here so the skip is not mistaken for an absent suite. Fixing the
exec bit was explicitly out of scope.
