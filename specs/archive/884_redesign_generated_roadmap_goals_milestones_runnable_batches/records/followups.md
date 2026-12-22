# Follow-ups this work deliberately did not do

Each item below is out of scope by an explicit ruling, not an oversight. Where a ruling exists it
is named.

## 1. A mechanical writer for `review.state == "merged"`

A completed milestone leaves the roadmap entirely once its `review.state` is `merged`. Nothing
writes that value today, so a completed milestone stays at the top of the file until the operator
sets it by hand.

Measured in this repository at the close of this work: 18 milestones render as completed at the
top, and ZERO carry `review.state == "merged"` — every one reads `prepared` or `none`. So the
exit condition ships as specified and currently never fires here. The operator decides whether to
mark them by hand or schedule the writer.

The writer's natural home is the git extension's `scripts/slice-series.sh`, which is the declared
sole `file_scope` of a sibling task implementing on this same tree during this cycle. Touching it
here would collide with that task's territory. The operator ruled at creation that a completed
milestone leaves the top of the file once its pull request is MERGED, not when it is sliced, so
the writer belongs at the merge-observation point in that script, not at the slice point.

## 2. The four string-shaped stores' goal-object migrations

BimodalLogic, sapience-app, sf1-engine and `.dotfiles` each store every goal as a bare string. A
bare string carries no `milestone_ids`, so every milestone in those repositories renders under the
"No goal" bullet. Confirmed by rendering all four from this repository's deployed tree: each exits
0 and reads correctly, with every milestone present and none dropped.

The per-repository instruction, including the five-step pass and the authoring constraints, is in
this task's own `records/goal-link-migration.md`. `roadmap-agent` is forbidden from performing it
unprompted: a bare-string goal is a permanently valid shape.

## 3. The `sf1-engine` kernel reader change

`sf1-engine`'s kernel reads `primary_goals` through a string-only filter
(`sf1-v2/kernel/src/dashboard-export/derive.ts`; `src/check/roadmap.ts` reads the same state
fields). Migrating that store's goals to objects empties its dashboard export's goals array until
that reader accepts the object shape. The reader change lands first, in that repository, and it is
that repository's call. Item 2 is blocked there until it does.

## 4. Moving the still-in-force rules and conventions into this repository's own documents

The retired `roadmap_context` overview, rules and conventions are archived verbatim at
`specs/archive/roadmap-retained-prose-20261217.md`. This task's own
`records/retired-roadmap-context.md` lists which items still describe something in force and names
the document each would belong in. Moving any of them is each repository's own call and was
deliberately listed rather than done: a rule in an agent-system document is enforced by the loader
and the hooks, so relocating one changes behaviour.

## 5. Rolling the redeployed tree out to the other repositories

This work proves every repository's state renders without error FROM THIS REPOSITORY'S redeployed
tree. Deploying the new generator into those repositories is a separate operator action, and the
rollout order matters: once a repository's deployed scripts render the whole file, a hand-authored
roadmap there stops regenerating until the migration has run. Run the migration in the same
sitting as the deploy.

## 6. `roadmap_annotation` is now unread

The per-task `roadmap_annotation` field renders nothing: the redesign cuts annotation suffixes
along with annotation paragraphs. It remains a valid, writable, schema-declared field with no
reader. Removing it from the schema and from `roadmap-agent`'s write surface is a small cleanup
nobody is blocked on, and was not folded into this work because the field's removal touches the
schema's `projectEntry` definition and `validate-state.sh`'s known-field list — surfaces this task
had no other reason to edit.
