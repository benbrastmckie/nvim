---
name: skill-fix
description: Fix a run's still-open items directly where possible, filing a task for anything that needs research first. Invoke for /fix command.
allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion, Agent
---

# Fix Skill (Direct Execution)

Direct-execution skill for the `/fix` command: gather a run's still-open items from durable
state, sort each into `fix_now` / `task` / `already_covered` / `no_action`, fix-verify-commit the
first bucket, file a task only for an actionable cause no open task covers, attach the rest to
the task that covers them, and report. Invoked synchronously by the session that ran `/fix` —
never dispatched as a subagent (the SORT and CREATE steps use `AskUserQuestion`-adjacent judgment
and `/task`'s own interactive escape valves, which a dispatched subagent cannot exercise
reliably).

What becomes work, what is attached, and what a response must state are governed by
`.claude/context/standards/cause-first-response.md`. READ it before SORT. This skill cites it and
restates none of it.

**Not the same job as `skill-fix-it`.** `skill-fix-it` scans source-file comment tags
(`FIX:`/`NOTE:`/`TODO:`/`QUESTION:`) and has no relationship to `issues.jsonl` or the conclusion
stage. `skill-fix` disposes of a run's own open issues instead. Each skill's own description
names the other.

**Relationship to the `/orchestrate` conclusion stage** (`context/contracts/conclusion-stage.md`):
`/fix` is a different, later, user-invoked actor over the same evidence, not a second
implementation of channel (a), and it does not change what the conclusion stage records. It runs
over whatever is *still* open — including items channel (a) never saw and items the operator
declined at channel (a)'s own gate. **Invoking `/fix` is itself the human approval for the direct
fixes it makes**; Rule 4 below still applies.

## Context References

Reference (do not load eagerly):
- Path: `@.claude/context/standards/cause-first-response.md` — the gate, the ladder, the cost
  statement and the attach rule (read at SORT)
- Path: `@.claude/context/formats/issue-log.md` — the field contract and severity scale for the
  evidence this skill gathers
- Path: `@.claude/context/contracts/conclusion-stage.md` — the three-channel classification this
  skill's SORT step draws on, and the Step 4a dispatch shape this skill's FIX step mirrors
- Path: `@.claude/docs/reference/standards/multi-task-creation-standard.md` — Component 0's
  phase-sizing bound, used as the direct-fix-vs-dispatch threshold
- Path: `@.claude/context/patterns/backlog-reconciliation.md` — the shared matcher and its
  verdict vocabulary

---

## RULES THE SKILL MUST CARRY

Each rule governs every step; they are stated once here and referenced by number.

1. **Fix-now needs an established cause and a local, verifiable remedy.** An item is fixed now
   only when its cause is established and the remedy is local and verifiable in one or two
   files; otherwise it leaves the `fix_now` bucket, even if SORT initially leaned toward it.
2. **A check is never weakened merely to make it pass.** A fix that touches a gate, lint, or
   test needs a case — shown failing against the real defect before the fix and passing after —
   proving the check still catches what it is meant to catch. A fix that would only loosen or
   disable a check is never applied as the remedy for the item being fixed. Deleting a check
   outright is a separate act: it is argued from that check's own record in the issue ledger
   (the issue and win rows that name it), never from the failing run in front of this skill,
   and it is confirmed under Rule 4.
3. **Files another live session has modified are neither edited nor committed.** Check
   `git status --porcelain` and any territory/concurrency evidence before touching a path; a
   path a concurrent session is already mid-edit on is skipped and reported, not fixed around.
4. **Anything destructive or outward-facing is still confirmed first.** A fix that deletes a
   file, rewrites history, or otherwise cannot be cheaply undone is confirmed via
   `AskUserQuestion` before it runs, even though ordinary fix-now items need no such gate.

Two natively-loaded rules also bind every step and are not restated here:
`.claude/rules/source-store-deploy-boundary.md` (where an agent-system edit lands, the redeploy
before its commit, and which repository a task is sited in) and `.claude/rules/pr-prohibition.md`.

---

## Execution

### Step 0: Parse Arguments

```bash
filter_text="$ARGUMENTS"   # optional free-text filter; empty means "everything open"
source .claude/scripts/lib/common.sh
session_id="$(common_session_id)"
```

### Step 1: GATHER

Re-derive the open-item set from durable state so this also works from a fresh session, never
relying solely on what the current conversation happens to remember:

1. **Live conversation** — if this session itself ran the triggering `/orchestrate` invocation,
   its own final report (per-task summaries, the conclusion stage's `### Needs Attention` list)
   is in context already; fold it in as candidate items, each still citing its own
   `{task, entry_id}` pair from `issues.jsonl` so item 4's filter applies to it identically.
2. **Per-task issue logs** — determine the set of tasks to cover (every task named in the
   current conversation's report, or — with no such report in context — every task touched in
   the most recent `/orchestrate` invocation, resolved from the newest
   `specs/.orchestration/.return-meta-multi-*.json`'s own task list when present) and run:
   ```bash
   bash .claude/scripts/orchestrate-conclusion-aggregate.sh --aggregate \
     --session "$session_id" --tasks "<touched tasks, space-separated>"
   ```
   This re-derives the grouped-proposal shape the conclusion stage itself produces:
   `proposals[]` (grouped `open`/`worked_around` entries by class, with `citations[]`) and a
   separate `wins[]` list. A `kind: "win"` entry is context for REPORT, never a candidate.
3. **Recorded proposals, one candidate per cause** — read every recorded channel (b) and (c)
   proposal through the promotion reader, which groups them by cause and applies the gate:
   ```bash
   causes_json="$(mktemp)"
   bash .claude/scripts/delivery-cause-report.sh --format json > "$causes_json"
   bash .claude/scripts/conclusion-promotion-candidates.sh --channel all --causes-json "$causes_json"
   ```
   Each group is one candidate carrying `cause_key`, `run_count`, `severity_max`, `actionable`
   and its merged `citations[]`. Fold an item-2 proposal into the group that shares one of its
   citations or lists its class in `class_variants`, so a cause appears once. An item the reader
   has no group for was never recorded as a proposal, so the gate has nothing to judge it by:
   treat it as actionable.
4. **Idempotence filter** — before SORTing, remove every citation whose `{task, entry_id}`
   already appears in a `tags.disposed_entry_ids` array on that same task's `issues.jsonl`
   (written by Step 3 or by an attach, below), and drop a candidate left with no citation:
   ```bash
   grep -h '"disposed_entry_ids"' "specs/${task_dir}/issues.jsonl" 2>/dev/null \
     | jq -r '.tags.disposed_entry_ids[]?' 2>/dev/null
   ```
5. **Apply `$filter_text`** (if non-empty) — keep only candidates whose `class` or
   `what_happened`/description text contains the filter substring (case-insensitive). This
   narrows the already-gathered set; it is never a separate discovery path of its own.

### Step 2: SORT

For each surviving candidate, classify into exactly one bucket, each with one stated reason. Test
the buckets in this order:

- **`fix_now`** — cause is established (the citation's own `what_happened` names a concrete
  defect, not just a symptom) and the remedy is local: one or two files, verifiable by running
  the affected check/test/script directly. A local fix is not held back for recurrence. Per
  Rule 1, re-check this at the start of Step 3 too.
- **`no_action`** — a candidate that is not `actionable` and has no local fix, with the reason
  "recorded, below threshold"; or one that is informational only (its own citation shows it was
  already resolved by a later event). It stays recorded and will be gated again on a later run.
- **`already_covered`** — an actionable candidate that an open task covers. Coverage is decided
  by the backlog matcher, not by class equality:
  ```bash
  backlog_audit=$(bash .claude/scripts/audit-task-proposals.sh \
    --title "{item summary}" --description "{item description + citations}" \
    --id "{slug}" --file-scope "{derived file_scope JSON, or []}")
  ```
  A `duplicate-of-open` or `subset-of-open` verdict names the covering task. Attach the
  candidate to it (see "Attaching" below) and file nothing. Any other prompt-worthy verdict
  (for example `covered-by-closed`) is shown beside the item in the sorted list, never
  silently overridden.
- **`task`** — an actionable candidate no open task covers, which needs research, spans more
  files than a local fix, or (per Rule 2) would require weakening a check to pass.

For every `fix_now` and `task` item, state the ladder rung the response stops at and its
standing cost, in the form the standard gives. Render the sorted list before acting on any
`fix_now` item, so REPORT's final shape is visible from the start of execution.

### Step 3: FIX, VERIFY, COMMIT

For each `fix_now` item, in order:

1. **Re-check Rule 1 and Rule 2** against the item's actual files (not just its citation text)
   before editing anything. Send it back through SORT's remaining buckets immediately if either
   check fails, with the reason recorded for REPORT.
2. **Check Rule 3** — `git status --porcelain` on the affected path(s), plus any
   `concurrent_siblings` territory evidence still in context from the triggering run. Skip
   (reason: "another live session holds this path") rather than edit or commit over a path a
   concurrent session has already modified.
3. **Resolve the edit target** per `.claude/rules/source-store-deploy-boundary.md`.
4. **Confirm first** (Rule 4) if this specific fix is itself destructive or outward-facing — a
   separate `AskUserQuestion` gate for THIS fix alone.
5. **Apply the fix**, stopping at the rung SORT stated:
   - **Directly** (`Edit`/`Write` in this skill's own turn) when the fix's own output is small —
     the default.
   - **Via dispatch** — `Agent` tool, `general-implementation-agent`, mirroring the conclusion
     stage's own Step 4a dispatch shape — only once the fix's anticipated output crosses the
     phase-sizing bound. Pass the dispatch a purpose-built body: the fix description verbatim,
     its citations (`{task, entry_id}`), its rung and standing cost, and an explicit restatement
     of the source-store boundary.
   - **A gate/check fix (Rule 2)**: before applying, write or run a case that reproduces the real
     defect failing against the check as it stands, then show that same case passing after the
     fix. Do not apply a gate fix without it.
6. **Verify**: run the affected check/test/script directly (its sanctioned entry point, not the
   bare underlying binary) and confirm the fix actually resolved the cited defect.
7. **Redeploy if the fix touched the source store**: `bash .claude/scripts/deploy-headless.sh`,
   before committing, so the deployed tree matches what is about to be committed.
8. **Commit**, scoped to exactly the paths this one fix touched:
   ```bash
   bash .claude/scripts/git-commit-scoped.sh --session "$session_id" \
     --message "fix: {one-line summary}" -- "${fix_paths[@]}"
   ```
9. **Close the durable record** — append the disposal row (see "The `tags.disposed_entry_ids`
   Convention" below), so GATHER's idempotence filter recognizes it on a future run.

### Step 4: CREATE

For each `task` item (after Step 3's own possible re-sorts):

1. **Enter `/task`'s own procedure through its pre-set-`backlog_audit` escape valve**, with the
   `$backlog_audit` SORT already computed: `commands/task.md` Step 5.5 skips its own internal
   audit and `AskUserQuestion` when that value is set and non-empty. Run the rest of that
   command's steps exactly as it specifies. Step 5.8's milestone assignment carries the same
   escape valve and is inherited, not re-implemented here.
2. **The task description states what the change removes and its standing cost**, and names the
   rung it stops at, so the builder receives the response and not just the symptom.
3. **Never `meta-builder-agent`** for this step — it hardcodes `task_type: "meta"`, which would
   mis-type a non-meta follow-up.
4. **Site the task in the repository that holds its own edit target.** When that is a different
   repository, Step 5.8 must read THAT repository's own `roadmap_milestones` and resolve ITS own
   `roadmap_entries_output_path` — never this one's.

### Step 5: REPORT

Render, in order:

```
## /fix Results

### Fixed ({count})
- {summary} — {files}, rung: {rung}, verified via {check/test}, committed {sha or message}

### Filed as tasks ({count})
- task {N}: {title} — removes {what}; standing cost {cost}

### Attached to an open task ({count})
- {summary} — attached to task {N}

### No action ({count})
- {summary} — {reason}

Recorded, below threshold: {count} causes.
```

Below-threshold candidates are counted on that one closing line and never itemised. A run with
nothing open after GATHER/SORT reports that plainly and changes nothing:

```
## /fix Results

Nothing open. No fixes applied, no tasks created.
```

---

## The `tags.disposed_entry_ids` Convention

`issue-record.sh` is strictly append-only — there is no "mark resolved" mode. The convention
lives in this skill's own procedure instead: after Step 3 fixes, verifies, and commits an item,
append a **new** `issue-record.sh` entry citing the original entry(ies) it closes:

```bash
bash .claude/scripts/issue-record.sh --task-dir "specs/${task_dir}" \
  --kind issue --class "{same class}" --severity none \
  --what-happened "Disposed via /fix: {one-line summary of the fix}" \
  --resolution fixed_inline \
  --tags-json "{\"disposed_entry_ids\": [\"${original_entry_id}\"]}" \
  --session "$session_id"
```

GATHER's idempotence filter reads these rows, which makes `/fix` idempotent across repeated runs
without any edit to `issue-record.sh`. The promotion reader itself does not cross-check this
convention, so a cause `/fix` has already disposed of still appears in that reader's own output
for other callers.

### Attaching

An `already_covered` candidate is attached with the same row, written once per originating
task's log, with the covering task's number in both the text and the tags:

```bash
bash .claude/scripts/issue-record.sh --task-dir "specs/${task_dir}" \
  --kind issue --class "{same class}" --severity none \
  --what-happened "Attached via /fix to task ${covering_task}: {one-line summary}" \
  --resolution fixed_inline \
  --tags-json "{\"disposed_entry_ids\": [\"${original_entry_id}\"], \"attached_to_task\": ${covering_task}}" \
  --session "$session_id"
```

`fixed_inline` is used because the conclusion stage's Filter Predicate reads it as "generates no
channel item", which is the behaviour an attach needs; the text and the tag say what happened.

## Standards Reference

This skill's CREATE step uses the multi-task creation pattern via `/task`'s own procedure. See
`.claude/docs/reference/standards/multi-task-creation-standard.md` for the complete standard and
`.claude/context/patterns/backlog-reconciliation.md` for the shared matcher.
