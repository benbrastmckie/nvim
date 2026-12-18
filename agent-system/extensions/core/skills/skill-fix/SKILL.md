---
name: skill-fix
description: Fix a run's still-open items directly where possible, filing a task for anything that needs research first. Invoke for /fix command.
allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion, Agent
---

# Fix Skill (Direct Execution)

Direct-execution skill for the `/fix` command: gather a run's still-open items from durable
state, sort each into `fix_now` / `task` / `already_covered` / `no_action`, fix-verify-commit the
first bucket, file the rest as tasks through `/task`'s own creation path, and report. Invoked
synchronously by the session that ran `/fix` — never dispatched as a subagent (the SORT and
CREATE steps use `AskUserQuestion`-adjacent judgment and `/task`'s own interactive escape valves,
which a dispatched subagent cannot exercise reliably).

**Not the same job as `skill-fix-it`.** `skill-fix-it` scans source-file comment tags
(`FIX:`/`NOTE:`/`TODO:`/`QUESTION:`) and has no relationship to `issues.jsonl` or the conclusion
stage. `skill-fix` disposes of a run's own open issues instead. Each skill's own description
names the other.

**Relationship to the `/orchestrate` conclusion stage** (`context/contracts/conclusion-stage.md`):
`/fix` is a different, later, user-invoked actor over the same evidence shape, not a second
implementation of channel (a). The conclusion stage's channel (a) fires synchronously inside the
same `/orchestrate` invocation, gated by its own `AskUserQuestion` + ledger approval, and only
for items that invocation itself classified; channel (a) does not defer to `/fix` and this skill
does not change what the conclusion stage records. `/fix` is typically invoked later, over
whatever is *still* open — including items channel (a) never saw (visible only in a live
conversation, never logged) and items the operator declined at channel (a)'s own gate.
**Invoking `/fix` is itself the human approval for the direct fixes it makes** — there is no
further `AskUserQuestion` gate for the fix action itself, satisfying the same approval
requirement channel (a)'s own gate exists to collect, through explicit invocation instead of a
runtime question. This does not relax Rule 7 below: a fix that is itself destructive or
outward-facing is still confirmed before it runs.

## Context References

Reference (do not load eagerly):
- Path: `@.claude/context/formats/issue-log.md` — the full field contract, severity scale, and
  18-class seed enum for the evidence this skill gathers
- Path: `@.claude/context/contracts/conclusion-stage.md` — the three-channel classification this
  skill's SORT step draws on, and the Step 4a dispatch shape this skill's FIX step mirrors
- Path: `@.claude/docs/reference/standards/multi-task-creation-standard.md` — Component 0's
  phase-sizing bound (H8, ~100-500 lines of output), used as the direct-fix-vs-dispatch threshold
- Path: `@.claude/context/patterns/backlog-reconciliation.md` — the shared matcher CREATE routes
  through via `/task`'s own Step 5.5

---

## RULES THE SKILL MUST CARRY

Every RULE below governs every step of this procedure; they are stated once here and referenced
by number rather than repeated per step.

1. **Fix-now needs an established cause and a local, verifiable remedy.** An item is fixed now
   only when its cause is established and the remedy is local and verifiable in one or two
   files; otherwise it becomes a `task` item, even if SORT initially leaned toward `fix_now`.
2. **A check is never weakened merely to make it pass.** A fix that touches a gate, lint, or
   test needs a case — shown failing against the real defect before the fix and passing after —
   proving the check still catches what it is meant to catch. A fix that would only loosen or
   disable a check is never applied as-is; it becomes a `task` item instead, with the reason
   stated.
3. **An agent-system edit lands in the source store and is then redeployed.** Never
   hand-authored under `.claude/**` directly — resolve `.extensions.<name>.source_dir` from
   `.claude-extensions.json` and edit there (`.claude/rules/source-store-deploy-boundary.md`).
   Redeploy (`bash .claude/scripts/deploy-headless.sh`) before committing a source-store fix so
   the deployed tree and the commit agree.
4. **A task is created in the repository that holds its own edit target.** Per
   `.claude/rules/source-store-deploy-boundary.md`'s Task Siting subsection — never in a
   repository that only receives a deployed mirror of the path the task names.
5. **Files another live session has modified are neither edited nor committed.** Check
   `git status --porcelain` and any territory/concurrency evidence before touching a path; a
   path a concurrent session is already mid-edit on is skipped and reported, not fixed around.
6. **Nothing is pushed and no pull request is opened.** Every commit this skill makes stays
   local — `.claude/rules/pr-prohibition.md` applies to this skill exactly as to any other.
7. **Anything destructive or outward-facing is still confirmed first.** A fix that deletes a
   file, rewrites history, or otherwise cannot be cheaply undone is confirmed via
   `AskUserQuestion` before it runs, even though ordinary fix-now items need no such gate (see
   the Conclusion Stage Relationship note above).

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
   `{task, entry_id}` pair from `issues.jsonl` so GATHER's own idempotence filter (step 1d below)
   can apply to it identically to a durably-rediscovered item.
2. **Per-task issue logs** — determine the set of tasks to cover (every task named in the
   current conversation's report, or — with no such report in context — every task touched in
   the most recent `/orchestrate` invocation, resolved from the newest
   `specs/.orchestration/.return-meta-multi-*.json`'s own task list when present) and run:
   ```bash
   bash .claude/scripts/orchestrate-conclusion-aggregate.sh --aggregate \
     --session "$session_id" --tasks "<touched tasks, space-separated>"
   ```
   This re-derives the same grouped-proposal shape the conclusion stage itself produces:
   `proposals[]` (grouped `open`/`worked_around` entries by class, with `citations[]`), a
   separate `wins[]` list, and `implicit_open_count`. Treat `kind: "win"` entries as evidence of
   what went well (useful context for REPORT) but never as a `fix_now`/`task` candidate.
3. **Channel (b)/(c) durable evidence** — query `conclusion_proposal_recorded` events not already
   covered by step 2 (e.g. from an earlier invocation than the one `--tasks` above covers):
   ```bash
   bash .claude/scripts/events-query.sh --event-type conclusion_proposal_recorded \
     --format json-array
   ```
   Each such event's `detail_json` carries the same `{channel, class, citations, severity_max}`
   shape `--aggregate` produces, so it folds into the same candidate list without a second shape.
4. **Idempotence filter** — before SORTing, drop any candidate whose `{task, entry_id}` citation
   already appears in a later-timestamped `tags.disposed_entry_ids` array on that same task's
   `issues.jsonl` (written by this skill's own FIX step, below). Grep each covered task's
   `issues.jsonl` for `disposed_entry_ids` and build the disposed-id set before filtering:
   ```bash
   grep -h '"disposed_entry_ids"' "specs/${task_dir}/issues.jsonl" 2>/dev/null \
     | jq -r '.tags.disposed_entry_ids[]?' 2>/dev/null
   ```
5. **Apply `$filter_text`** (if non-empty) — keep only candidates whose `class` or
   `what_happened`/description text contains the filter substring (case-insensitive). This
   narrows the already-gathered set; it is never a separate discovery path of its own.

### Step 2: SORT

For each surviving candidate, classify into exactly one bucket, each with one stated reason:

- **`fix_now`** — cause is established (the citation's own `what_happened` names a concrete
  defect, not just a symptom) and the remedy is local: one or two files, verifiable by running
  the affected check/test/script directly. Per Rule 1, re-check this at the start of Step 3 too —
  a candidate that looked `fix_now` here can still fall through to `task` once its real scope is
  seen.
- **`task`** — needs research, spans more files than a local fix, or (per Rule 2) would require
  weakening a check to pass.
- **`already_covered`** — an open task (checked via `grep`/`jq` over `specs/state.json`'s
  `active_projects[].description`/`file_scope`, or more precisely via the same
  `audit-task-proposals.sh` matcher Step 4 runs for real candidates) already names this same
  class/target. State which task number covers it.
- **`no_action`** — informational only, no remedy and no task warranted (e.g. a `win` entry, or
  an item whose own citation shows it was already resolved by a later event).

Render the sorted list before acting on any `fix_now` item, so REPORT's final shape is visible
from the start of execution, not reconstructed after the fact.

### Step 3: FIX, VERIFY, COMMIT

For each `fix_now` item, in order:

1. **Re-check Rule 1 and Rule 2** against the item's actual files (not just its citation text)
   before editing anything. Demote to `task` immediately if either check fails, with the reason
   recorded for REPORT.
2. **Check Rule 5** — `git status --porcelain` on the affected path(s), plus any
   `concurrent_siblings` territory evidence still in context from the triggering run. Skip (demote
   to `task`, reason: "another live session holds this path") rather than edit or commit over a
   path a concurrent session has already modified.
3. **Resolve the edit target** (Rule 3/4) — an agent-system fix resolves
   `.extensions.<name>.source_dir` from `.claude-extensions.json` and edits there, never under
   `.claude/**` directly.
4. **Apply the fix**:
   - **Directly** (`Edit`/`Write` in this skill's own turn) when the fix's own output is small —
     the default, matching `skill-fix-it`/`skill-telemetry`'s existing direct-execution
     precedent.
   - **Via dispatch** — `Agent` tool, `general-implementation-agent` (never a new agent type,
     mirroring the conclusion stage's own Step 4a dispatch shape exactly) — only once the fix's
     own anticipated output crosses the H8 phase-sizing bound (~100-500 lines). Pass the
     dispatch a purpose-built body: the fix description verbatim, its citations
     (`{task, entry_id}`), and an explicit restatement of Rule 3 (source-store-deploy-boundary).
   - **A gate/check fix (Rule 2)**: before applying, write or run a case that reproduces the real
     defect failing against the check as it stands, then show that same case passing after the
     fix — this case is the evidence Rule 2 and REPORT both need; do not apply a gate fix without
     it.
5. **Verify**: run the affected check/test/script directly (its sanctioned entry point, not the
   bare underlying binary — the repository's general invocation discipline) and confirm the fix
   actually resolved the cited defect.
6. **Redeploy if the fix touched the source store** (Rule 3):
   `bash .claude/scripts/deploy-headless.sh`, before committing, so the deployed tree matches
   what is about to be committed.
7. **Commit**, scoped to exactly the paths this one fix touched:
   ```bash
   bash .claude/scripts/git-commit-scoped.sh --session "$session_id" \
     --message "fix: {one-line summary}" -- "${fix_paths[@]}"
   ```
8. **Close the durable record** — append a new `issue-record.sh` entry citing what this fix
   disposed of (see "The `tags.disposed_entry_ids` Convention" below), so GATHER's idempotence
   filter (Step 1d) recognizes it on a future run.
9. **Confirm first** (Rule 7) if this specific fix is itself destructive (deletes a file,
   rewrites history) or outward-facing — a separate `AskUserQuestion` gate for THIS fix alone,
   distinct from the whole-command approval `/fix`'s own invocation already constitutes.

### Step 4: CREATE

For each `task` item (after Step 3's own possible demotions):

1. Compute `backlog_audit` exactly as `/telemetry --meta`'s BacklogReconciliation component does:
   ```bash
   backlog_audit=$(bash .claude/scripts/audit-task-proposals.sh \
     --title "{item summary}" --description "{item description + citations}" \
     --id "{slug}" --file-scope "{derived file_scope JSON, or []}")
   ```
2. **Enter `/task`'s own procedure through its pre-set-`backlog_audit` escape valve** —
   `commands/task.md` Step 5.5 skips its own internal audit and `AskUserQuestion` entirely when
   `$backlog_audit` is already set and non-empty, using the pre-set value as-is for its Step 6
   `--audit-verdict` write. This is the one documented path that keeps task creation
   non-interactive from a programmatic caller; run the rest of `commands/task.md`'s steps
   (slug, topic, Step 5.6's landing-target gate, Step 5.7's route estimate, Step 5.8's milestone
   assignment, Step 6's `state-write.sh` call) exactly as that command specifies, with
   `$backlog_audit` pre-set.

   **Milestone assignment is inherited, not re-implemented.** Step 5.8 carries the same
   non-interactive caller escape valve Steps 5.5 and 5.6 already carry — a pre-set
   `$milestone_choice` or `$milestone_disposition_json` binding skips its judgment and its
   question outright — so a `/fix`-driven creation resolves the milestone through that one step
   and completes without a prompt; this skill carries no second copy of it. The judgment lives at
   `.claude/context/patterns/milestone-assignment-pattern.md`.

   **The one caveat the inheritance does not cover**: when Rule 4 below sites the task in a
   DIFFERENT repository, Step 5.8 must read THAT repository's own `roadmap_milestones` and
   resolve ITS own `roadmap_entries_output_path` — never this one's. A milestone id from the
   executing repository is meaningless in the target repository, and a roadmap regenerated here
   would render the wrong store.
3. **Never `meta-builder-agent`** for this step — it hardcodes `task_type: "meta"`, which would
   mis-type a non-meta follow-up. `/task`'s own generic procedure has no such hardcoding.
4. Per Rule 4, site the task in the repository that holds its own edit target — if the fix's
   edit target resolves to a different repository's source store than the one this `/fix` run is
   executing in, create the task there instead (cross-repo task creation, same mechanics as any
   other cross-repo-sited task in this codebase), not in the current repository.
5. If the matcher's verdict is `covered-by-closed`/`duplicate-of-open`/etc. and prompt-worthy,
   surface it exactly as `/task`'s own Step 5.5 would — this is `already_covered`, already
   decided at Step 2, but a second corroborating signal here is still worth showing rather than
   silently overriding Step 2's own verdict.

### Step 5: REPORT

Render, in order:

```
## /fix Results

### Fixed ({count})
- {summary} — {files}, verified via {check/test}, committed {sha or message}

### Filed as tasks ({count})
- task {N}: {title}

### Already covered ({count})
- {summary} — already covered by task {N}

### No action ({count})
- {summary} — {reason}
```

A run with nothing open after GATHER/SORT reports that plainly and changes nothing:

```
## /fix Results

Nothing open. No fixes applied, no tasks created.
```

---

## The `tags.disposed_entry_ids` Convention

`issue-record.sh` is strictly append-only — there is no "mark resolved" mode, and this skill
cannot add one to `issue-record.sh`, `orchestrate-conclusion-aggregate.sh`, or
`context/formats/issue-log.md` (sibling territory). The convention lives entirely in this skill's
own procedure instead: after Step 3 fixes, verifies, and commits an item, append a **new**
`issue-record.sh` entry citing the original entry(ies) it closes:

```bash
bash .claude/scripts/issue-record.sh --task-dir "specs/${task_dir}" \
  --kind issue --class "{same class}" --severity none \
  --what-happened "Disposed via /fix: {one-line summary of the fix}" \
  --resolution fixed_inline \
  --tags-json "{\"disposed_entry_ids\": [\"${original_entry_id}\"]}" \
  --session "$session_id"
```

GATHER's Step 1d then filters its own candidate set by scanning for any later-timestamped
`tags.disposed_entry_ids` entry before SORTing, making `/fix` idempotent across repeated runs
without any edit to `issue-record.sh` itself. This does not close the full gap:
`conclusion-promotion-candidates.sh` ranks channel (b) recurrence purely from
`specs/events.jsonl`, with no cross-check against this convention, so a class `/fix` has already
fixed can still resurface there if it was separately recorded as a channel (b) proposal. That
residual is a named, out-of-territory follow-up (see the research report's Context Extension
Recommendations), not something this skill can close.

## Standards Reference

This skill's CREATE step uses the multi-task creation pattern via `/task`'s own procedure. See
`.claude/docs/reference/standards/multi-task-creation-standard.md` for the complete standard and
`.claude/context/patterns/backlog-reconciliation.md` for the shared matcher.
