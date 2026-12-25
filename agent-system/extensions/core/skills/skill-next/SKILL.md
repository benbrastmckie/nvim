---
name: skill-next
description: Suggest the next admissible batch (optionally scoped to a goal) and gate any proposed dependency edge behind one approval. Invoke for /next command.
allowed-tools: Bash, AskUserQuestion
---

# Next-Batch Suggestion Skill (Direct Execution)

Direct execution skill that wraps `orchestrate-suggest-next-batch.sh`'s existing Mode A --
read-only by default -- behind a cold-start entry point, then gates the script's own
`--write-edges` path behind exactly one `AskUserQuestion` when (and only when) the render
contains a proposed edge. This skill re-derives NOTHING the script and
`scripts/lib/task-readiness-lib.sh` already compute: no roster lookup, no priority mapping, and
no `--depends-on-add` invocation of its own. The only state-writing path from this skill is the
script's own `--write-edges` flag.

## Execution

### Step 1: Generate a Session ID

```bash
source .claude/scripts/lib/common.sh
sid="$(common_session_id)"
```

### Step 2: Render the Suggestion (Read-Only)

Invoke the suggester in its default, read-only form. Append `--goal "<goal>"` only when the
command received an argument (`$ARGUMENTS`).

```bash
if [ -n "${ARGUMENTS:-}" ]; then
  out="$(bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid" --goal "$ARGUMENTS")"
else
  out="$(bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid")"
fi
printf '%s\n' "$out"
```

Render `$out` verbatim. The script's own header section (e) already states that the set was
admissible WHEN SUGGESTED and is to be re-verified at dispatch time -- add no second copy of
that caveat here. All goal matching, priority ranking, and candidate scoping live in the script
and in `task-readiness-lib.sh`; never re-derive any of them in this skill.

### Step 3: The Edge-Write Gate

If and only if `$out` contains a `proposed edge:` line, ask exactly ONE `AskUserQuestion`,
showing only the proposed-edge / ordered-sequence lines from `$out` (the
`/orchestrate <lower>, then <higher>  (ordered sequence -- file_scope collision)` line, its
immediately following explanatory line, and the `proposed edge: ...` line itself) -- never the
plain joint-batch option lines (`/orchestrate <n>,<m>,...` with no `proposed edge:` under it),
which carry no edge to approve.

Zero `proposed edge:` lines in `$out` means no question is asked at all -- proceed directly to
reporting `$out` as the final result.

A non-interactive invocation (no genuine `AskUserQuestion` answer available in this context)
ends here, at the already-printed `--depends-on-add` command from Step 2 -- never an assumed
acceptance.

### Step 4: On Acceptance, Re-Invoke With `--write-edges`

On acceptance of the gate in Step 3, re-invoke the SAME script with the SAME arguments plus
`--write-edges`:

```bash
if [ -n "${ARGUMENTS:-}" ]; then
  out2="$(bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid" --goal "$ARGUMENTS" --write-edges)"
else
  out2="$(bash .claude/scripts/orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid" --write-edges)"
fi
printf '%s\n' "$out2"
```

The write and the re-probe both happen inside that one invocation -- never re-implement either
here. Report `$out2`'s own re-probe evidence (the `edge written; re-probing [...]` line, and
the rendered `/orchestrate ...` command line that follows it once both members flip to admit --
per-task admit/defer verdicts are collapsed into the footer by default; never add `--diagnostics`
here, since this skill's own confirmation only needs the command line itself) as the final
result.

On decline, report `$out` from Step 2 as the final result -- `specs/state.json` is left
untouched.

## Non-Goals

- No roster lookup (`active_topics` / `roadmap_milestones[].id`) -- the script owns goal
  resolution.
- No priority mapping -- `task-readiness-lib.sh` owns `READY_PRIORITY_RANK`.
- No closure derivation of its own -- `task-readiness-lib.sh`'s `compute_dependency_closure()` /
  `dependency_closure_capped()` own the dependency-closed sequence the script's Mode A renders
  as its primary suggestion; this skill renders `$out` verbatim, exactly as it always has.
- No `--depends-on-add` call of this skill's own -- `--write-edges` is the only write path.
- No second `AskUserQuestion` per invocation, even when the render carries more than one
  proposed edge -- all proposed edges in one render are shown together in the single gate.
