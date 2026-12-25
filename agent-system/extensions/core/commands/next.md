---
description: Suggest the next batch to run, optionally scoped to a goal, and offer to land any proposed dependency edge
allowed-tools: Skill
argument-hint: "[goal]"
---

# Command: /next

**Purpose**: Answers "which batch should I run next?" from a cold start -- no orchestration in
flight, no sentence to retype. Wraps `orchestrate-suggest-next-batch.sh`'s existing Mode A,
which opens with the chosen milestone's own aim and offers the maximal dependency-closed
sequence batch as its primary suggestion whenever the graph is chain-shaped -- predecessors
always rendered ahead of their dependents, capped at `MAX_TASKS` -- with the ready-now pool (zero
unmet dependencies today) surviving alongside it as its own labelled, secondary line; falling
back to a single mechanical selection-doctrine option (shared territory, topic cohesion, or
graph width -- whichever yields a probe-verified set first, itself closure-widened the same way)
only when no milestone is admissible at all, read-only by default, ending in at most ONE approval
gate that offers to land a proposed dependency edge through the script's own `--write-edges`
path.
**Layer**: 1 (Direct execution)
**Delegates To**: skill-next (Direct execution skill)

---

## Usage

```
/next
/next <goal>
```

- **No argument**: suggest the next batch from the full ready-candidate pool.
- **`<goal>`**: scope the candidate pool to one `active_topics` entry or one
  `roadmap_milestones[].id` entry (exact, case-insensitive match against each roster in that
  order) before any probing. An unmatched goal renders one explicit line naming both rosters
  checked and probes nothing -- never a silent fall-through to the unscoped pool.

## Behavior

1. Invokes `orchestrate-suggest-next-batch.sh --next-batch`, passing `--goal "<goal>"` only when
   an argument was given, and renders its stdout verbatim. Every scoping and ranking decision
   (which candidate sets get probed, and the within-group `priority`-ranked ordering) lives in
   that script and in `scripts/lib/task-readiness-lib.sh` -- this command never re-derives either.
2. The rendered suggestion already states that the set was admissible WHEN SUGGESTED and is to
   be re-verified at actual dispatch time; this command adds no second copy of that caveat.
3. If the rendered output contains a `proposed edge:` line, asks exactly ONE `AskUserQuestion`
   showing only the proposed-edge / ordered-sequence lines (never the joint-batch option lines,
   which carry no edge to approve). Zero proposed edges means no question is asked at all.
4. On acceptance, re-invokes the same script with `--write-edges` added, which performs the
   write and re-probes the pair through the real admission check, then folds that re-probe
   evidence into the final render. On decline, or with zero proposed edges, this command ends
   having left `specs/state.json` untouched.
5. A non-interactive invocation (no genuine `AskUserQuestion` answer available) ends at the
   printed `--depends-on-add` command, never an assumed acceptance.

## Examples

### Cold-start suggestion, unscoped
```
/next
```

### Scoped to a topic
```
/next agent-system
```

### Scoped to a milestone
```
/next M31
```
