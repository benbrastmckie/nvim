---
description: Surface cross-repo agent-system improvement proposals, speculative themes from prompt history, ad hoc telemetry inquiries, and a per-cause report over the issue ledger
---

# Command: /telemetry

**Purpose**: Hosts the four vault-independent telemetry sub-modes -- `--meta` (cross-repo
agent-system improvement proposals, delegated to `meta-builder-agent`), `--review` (read-only ad
hoc inquiry over all four telemetry source tiers), `--dream` (speculative direction-finding
over the user's own prompt history), and `--causes` (a read-only report that assigns every
issue-ledger entry to a delivery cause and shows each cause as answered, grounded or the gap).
None of these four touches the memory vault. The first three read `specs/events.jsonl`,
`~/.claude/history.jsonl`, session transcripts, and Claude Code OTel (when enabled), and either
report or propose; `--causes` reads the issue ledger instead, and only reports.
**Layer**: 2 (Command File - Argument Parsing Agent)
**Delegates To**: skill-telemetry (direct execution)

**Input**: $ARGUMENTS

---

## Argument Parsing

<argument_parsing>
  <step_1>
    Parse arguments with sub-mode priority:

    **Sub-Mode Dispatch** (first match wins):
    1. No arguments (bare invocation) -> Error: a sub-mode flag is required (see Error Handling)
    2. `--meta` -> Cross-repo agent-system improvement proposals, delegated to `meta-builder-agent`
    3. `--review "<question>"` -> Read-only ad hoc inquiry over all four telemetry source tiers
    4. `--dream` -> Speculative direction-finding over `history.jsonl`'s recurring themes
    5. `--causes` -> Read-only per-cause report over the issue ledger

    **Additional Flags**:
    - `--dry-run` -> Show what would happen without making changes (no-op for `--review` and
      `--causes`, which never write)
    - `--verbose` -> Show detailed evidence breakdown (for `--causes`: the class cross-tab and
      every evidencing entry id)
    - `--local` -> `--meta` only: scope to the invoking repo instead of `$GLOBAL_ROOT`'s
      cross-repo default

    ```
    sub_mode = null  # no default; a bare invocation is an error for this command

    if "--meta" in $ARGUMENTS:
      sub_mode = "meta"
    elif "--review" in $ARGUMENTS:
      sub_mode = "review"
      question = {text following --review, quoted}
    elif "--dream" in $ARGUMENTS:
      sub_mode = "dream"
    elif "--causes" in $ARGUMENTS:
      sub_mode = "causes"

    dry_run = "--dry-run" in $ARGUMENTS
    verbose = "--verbose" in $ARGUMENTS
    local_scope = "--local" in $ARGUMENTS   # --meta only
    ```
  </step_1>
</argument_parsing>

---

## Workflow Execution

<workflow_execution>
  <step_1>
    <action>Delegate to Telemetry Skill</action>
    <input>
      - skill: "skill-telemetry"
      - args: "sub_mode={sub_mode}, question={question or null}, dry_run={dry_run}, verbose={verbose}, local_scope={local_scope}"
    </input>
    <expected_return>
      {
        "status": "completed",
        "sub_mode": "meta",
        "candidates": [ ... ],
        "task_numbers_created": [ ... ]
      }
    </expected_return>
  </step_1>

  <step_2>
    <action>Present Results and Update Log</action>
    <process>
      Present what the skill returns. What each sub-mode displays, gates and logs is stated once,
      in its own specification, `context/patterns/telemetry-<sub_mode>-submode.md`, which
      `skill-telemetry/SKILL.md`'s `### Sub-Mode: <sub_mode>` pointer loads. `--meta` itemises
      only the causes that pass the gate of `context/standards/cause-first-response.md`, and is
      the only sub-mode that can create a task. `--review`, `--dream` and `--causes` mutate
      nothing and say so in their output.

      Commit the log entry where the sub-mode wrote one (`--meta`, `--dream`, and `--review` only
      when it opts into its audit log). `--causes` writes nothing.
    </process>
  </step_2>
</workflow_execution>

---

## Error Handling

<error_handling>
  <argument_errors>
    - No sub-mode flag given -> "Usage: /telemetry --meta | --review \"<question>\" | --dream | --causes"
    - Unknown flag -> "Unknown flag: {flag}. Available: --meta, --review, --dream, --causes, --dry-run, --verbose, --local"
    - `--review` with no question text -> "Usage: /telemetry --review \"<question>\""
  </argument_errors>

  <execution_errors>
    - `--meta`: both discovery sources empty at target_root -> the early-return message of
      `context/patterns/telemetry-meta-submode.md`'s Edge Case Checks
    - `--dream`: zero prompts for this repo -> "No prompt history found for this repo in
      history.jsonl. Nothing to dream over yet."
    - `--review`: a tier is unavailable -> display that tier's own stated degraded-path message
      (see `context/patterns/telemetry-review-submode.md`'s per-tier table) rather than failing
      the whole inquiry
    - `--causes`: the reader exits non-zero (a usage error, or its rule module could not be
      loaded) -> display its stderr verbatim. An absent or empty issue ledger is not an error:
      it renders six causes with zero rows.
    - Skill failure -> Return error details
  </execution_errors>
</error_handling>

---

## State Management

<state_management>
  <reads>
    - specs/events.jsonl (via events-query.sh exclusively -- never hand-rolled jq)
    - ~/.claude/history.jsonl (dream and review modes, global, sliced via each line's project field)
    - Session transcripts and `.meta.json` sidecars (review mode, 30-day replay window)
    - Claude Code OTel outcome records, when `CLAUDE_CODE_ENABLE_TELEMETRY=1` (review mode; meta
      and dream do not use OTel)
    - specs/TODO.md (dream mode, existing-coverage check, unconditional)
    - the memory vault's own index, when present (dream mode, existing-coverage check -- see
      `context/patterns/telemetry-dream-submode.md` for the exact conditional path)
    - specs/telemetry/meta-log.json (meta mode, prior run history)
    - specs/telemetry/dream-log.json (dream mode, prior run history -- this log is dream's sole
      `--since` cursor)
    - The issue ledger (causes mode only, via delivery-cause-report.sh exclusively):
      specs/central-errors.jsonl, its rotated generation, and specs/*/issues.jsonl plus
      specs/archive/*/issues.jsonl
    - specs/telemetry/cause-dispositions.json (causes mode, the hand-maintained dispositions
      record), with specs/state.json and specs/archive/state.json to resolve the task numbers it
      lists
  </reads>

  <writes>
    - specs/telemetry/meta-log.json (meta mode only, operation log entries)
    - specs/telemetry/dream-log.json (dream mode only, operation log entries)
    - specs/telemetry/review-log.json (review mode only, optional audit log)
    - specs/{NNN}_{SLUG}/ task directories (meta mode only, delegated to meta-builder-agent --
      this command never writes them directly)
  </writes>
</state_management>
