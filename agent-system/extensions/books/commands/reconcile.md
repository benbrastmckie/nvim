---
description: Aggregate docs-stage.sh and book-health.sh --json drift into one reconciliation report, then interactively propose follow-up tasks
---

# Command: /reconcile

**Purpose**: Aggregates the two already-built, strictly read-only probes
(`books/tool/docs-stage.sh --json`, `books/tool/book-health.sh --json`) into one reconciliation
report, then interactively proposes follow-up tasks for whatever drift the aggregation surfaces
— the same shape `/books --revise` and `/fix-it` already use. This file parses flags only; every
step's full behavior lives in `skill-books-reconcile`.

**Not the Decision 17 `book.typ` reconciliation contract.** `/reconcile` is a read-only-probe
aggregator plus an interactive task-proposer — it is not the book convention's eight-clause
`book.typ`-rewriting contract (`context/project/books/standards/reconciliation-contract.md`,
Decision 17 clause 9), which remains unbuilt. `/reconcile` does not rewrite `book.typ` and does
not write a committed reconciled record.

**Layer**: 2 (Command File - Argument Parsing Agent)
**Delegates To**: skill-books-reconcile (direct execution)

**Input**: $ARGUMENTS

---

## Argument Parsing

<argument_parsing>
  <step_1>
    Parse arguments. `/reconcile` has a single mode (no sub-mode split):

    **Flags**:
    - `[ROOT]...` -> Optional positional filter, mirroring `book-health.sh`'s own convention. When
      omitted, the corpus is every book `book-health.sh --json`'s own `git ls-files`-based
      discovery yields.

    ```
    roots = [positional arguments not starting with "--"]
    ```

    No `--review`/`--revise` dispatch and no bare-invocation usage-and-exit: `/reconcile` always
    runs the same single flow, with or without a `ROOT` filter.
  </step_1>
</argument_parsing>

---

## Read-Only vs. Mutating, At A Glance

| Step | Writes | Proposes |
|------|--------|----------|
| Probe aggregation | Nothing — both `book-health.sh --json` and `docs-stage.sh --json` are strictly read-only, stdout-only, build-free | Nothing yet |
| Report | The aggregated report under the consuming repository's `specs/books-evidence/reconciliations/` tree — its sole write | Nothing yet |
| Interactive proposal | Task entries (via `/task`), after a lead-session confirmation gate | Follow-up tasks, one per drift finding, each citing the specific probe signal that triggered it |

---

## Workflow Execution

<workflow_execution>
  <step_1>
    <action>Delegate to Books Reconcile Skill</action>
    <input>
      - skill: "skill-books-reconcile"
      - args: "roots={roots}"
    </input>
    <expected_return>
      {
        "status": "completed",
        "report_path": "specs/books-evidence/reconciliations/{YYYYMMDD}-reconcile.md",
        "proposals": { "surfaced": 0, "created_as_task": 0, "noted_only": 0, "skipped": 0, "task_numbers_created": [] }
      }
    </expected_return>
  </step_1>

  <step_2>
    <action>Present Results</action>
    <process>
      - Display the aggregated report's path and a short per-book summary of real drift findings
        (never an `unknown`/`not_implemented` signal, which is never promoted to drift)
      - Every multiSelect, per-candidate choice, and confirmation gate executes in THIS lead
        session (`skill-books-reconcile` carries no `Agent` tool; `AskUserQuestion` is not
        reachable from a dispatched subagent on this harness) -- never report these as having
        been delegated
      - Confirm each proposed task cites the specific probe signal that triggered it
    </process>
  </step_2>

  <step_3>
    <action>Update State and Log</action>
    <process>
      After the interactive proposal creates any task: those tasks' own TODO.md/state.json
      entries are written by the `/task` primitive during delegation, not by this command. Report
      the aggregated report's own write and git commit per the normal artifact-commit convention.
      There is no watermark/cursor file to advance: both probes report live, re-computed state.
    </process>
  </step_3>
</workflow_execution>

---

## Error Handling

<error_handling>
  <argument_errors>
    - Unknown flag -> "Unknown flag: {flag}. Usage: /reconcile [ROOT]..."
  </argument_errors>

  <execution_errors>
    - Zero books in the discovered corpus, or either probe's binary unresolvable -> the skill
      reports this as its own named early-return message; no report is written for an empty
      corpus
    - Skill failure -> Return error details
  </execution_errors>
</error_handling>

---

## State Management

<state_management>
  <reads>
    - `books/tool/book-health.sh --json [ROOT]...` (corpus-wide probe; read-only, stdout-only)
    - `books/tool/docs-stage.sh BOOK_DIR [--repo-root PATH]` (per-book probe; read-only, stdout-only, one call per book in the corpus `book-health.sh` reports)
  </reads>

  <writes>
    - The aggregated report under the consuming repository's `specs/books-evidence/reconciliations/` tree (its sole write)
    - Task entries, via delegation to the `/task` primitive (after the final confirmation gate)
  </writes>
</state_management>
