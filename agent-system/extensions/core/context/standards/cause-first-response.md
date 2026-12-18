# Cause-First Response

How a finding from a run becomes agent-system work. A surface that turns friction into a fix, a
task or a proposal cites this file by path and does not restate it.

## The Five Rules

1. **Learn from everything, act on causes.** Every finding is recorded. A finding becomes new
   standing work (a task, or a proposal to change the agent system) only when its cause is
   *actionable*: its severity is major, or its cause has recurred to the threshold. Everything
   else stays recorded and is counted, not itemised.
2. **One standing record per cause.** A new instance of a cause that an open task already covers
   attaches to that task as evidence. It never becomes a sibling task.
3. **Removal first.** A proposed response answers the ladder below in order. The first workable
   rung wins.
4. **A response states its standing cost.** The cost is stated beside the benefit, and the
   response names what it removes.
5. **Probe measured behaviour where it is needed.** A measured value (a count, a limit, a
   timing, a threshold) is read at the point of use from the script or store that owns it. It is
   not transcribed into prose as a constant.

Rule 1 gates new standing work. A local fix inside a run's own territory, approved by the
operator, is not held back for recurrence; it still answers the ladder and states its cost.

## Definitions

| Term | Meaning | Implemented by |
|---|---|---|
| Cause key | The delivery cause that a finding's cited ledger entries evidence, where one is assigned; otherwise the finding's canonical class | `scripts/lib/delivery-cause.jq` (the causes), `scripts/lib/class-fold.jq` (the canonical class), joined in `scripts/conclusion-promotion-candidates.sh` as `cause_key` and `cause_source` |
| Recurrence and threshold | Recurrence is the number of distinct runs in which a cause key was recorded (`run_count`). The threshold is the named value `RECURRENCE_THRESHOLD` | `scripts/conclusion-promotion-candidates.sh`, which states the rule the value is chosen by and the command that re-derives it |
| Major | A severity listed in the named value `MAJOR_SEVERITIES` | `scripts/conclusion-promotion-candidates.sh`; the scale is the Severity Scale section of `context/formats/issue-log.md` |

The reader emits the gate as one boolean per cause, `actionable`. A surface reads that field and
never recomputes it or writes either value into its own prose.

## The Ladder

Asked of the thing that failed (a check, a step, a paragraph, a script), in this order:

1. Can it be deleted?
2. Can it be simplified?
3. Can the harness's own mechanism replace it?
4. Only then: what would be added?

A response names the rung it stops at and says why each rung above it does not work.

Deleting a check is argued from that check's own record in the issue ledger: what it has caught
against what it has cost. A deletion is never the remedy for the finding being answered. A check
is not removed or loosened to turn a failing run green.

## The Cost Statement

A response that leaves anything standing states four fields, each as a figure or as "none":

- lines added to the source store
- suites or checks added
- seconds added to every run
- context loaded, and whether it loads eagerly or on demand

It then names what it removes, or says plainly that it removes nothing.

## Attaching

Whether an open task already covers a cause is decided by the backlog matcher,
`scripts/audit-task-proposals.sh`, not by comparing class spellings. When one does, the surface
records the new instance against that task, marks the finding so that it is not proposed again,
and offers no new task for it. Each surface names its own carrier for that record.
