# Wrap-Up and Handoff Contract (H9)

This contract implements H9: Handoff and Commit Discipline. Every hard-mode implementation
dispatch ends with a complete handoff artifact and a set of green-build incremental commits.
The orchestrator relies on handoff JSON to drive the next dispatch cycle; incomplete handoffs
break the pipeline.

**`--hard`-only**: This entire contract is loaded exclusively via `skill-orchestrate`'s hard-mode
contract injection (implement dispatches, both core task types routed through this one engine's
H1 branch, and cslib's/lean's own hard-mode implementation agents); STANDARD mode never loads
this file.

## Orchestrator Handoff JSON Schema

Every hard-mode implementation dispatch MUST write the orchestrator handoff before
terminating. Maximum 400 tokens.

### Write location — absolute path, never a bare filename

Write to the ABSOLUTE path supplied in your delegation context as `handoff_path`. If
`handoff_path` is absent, use `{task_dir}/.orchestrator-handoff.json` with the absolute
`task_dir` from your delegation context. If BOTH are absent, STOP and report the missing
anchor in your final message — do not guess.

A bare `.orchestrator-handoff.json` filename resolves against whatever the ambient working
directory happens to be when the Write tool runs. The file then lands outside the task
directory, and the orchestrator either sees no handoff or reads the PREVIOUS cycle's leftover
and reports its status as this dispatch's result. That silent wrong-answer failure is worse
than a missing handoff.

A `PostToolUse` hook (`hooks/validate-handoff-location.sh`) performs two checks on every
Write/Edit of `.orchestrator-handoff.json`: it rejects a destination that is not
`specs/{NNN}_{SLUG}/.orchestrator-handoff.json`, and it separately rejects a write that fails
`validate-handoff.sh`'s required-field checks (e.g. missing `summary` or `blockers`). Treat
either rejection as a hard error: for the location check, delete the stray file and rewrite at
the correct absolute path; for the content check, rewrite the SAME path with the missing/
malformed field(s) corrected (do not delete it).

The machine-checkable authority for this shape is
`context/schemas/orchestrator-handoff-schema.json`; this section is the H9 prose contract and
must stay consistent with it.

Required fields:

```json
{
  "status": "implemented | partial | blocked",
  "summary": "One to two sentence summary of what this dispatch accomplished.",
  "artifacts": [
    {"type": "summary", "path": "specs/{NNN}_{SLUG}/summaries/{NN}_{slug}-summary.md", "summary": "One-line description"}
  ],
  "skeleton": false,
  "phases_completed": 2,
  "phases_total": 5,
  "dispatch_seq": 4,
  "sorry_inventory": [],
  "blockers": [
    {
      "phase": 3,
      "target": "exact description of what was attempted",
      "verbatim_goal": "exact text from plan checklist item",
      "what_was_tried": "one sentence",
      "why_it_failed": "one sentence"
    }
  ],
  "continuation_path": "specs/{NNN}_{SLUG}/handoffs/phase-{P}-handoff-{TS}.md"
}
```

**Field semantics**:
- `summary`: REQUIRED. What the orchestrator surfaces as the dispatch summary — both engines
  read `.summary` unconditionally.
- `artifacts`: REQUIRED array (may be `[]` only when `status` is `partial`/`blocked`/`failed`;
  non-empty required when `status` is `implemented`). This is what `skill_link_artifacts`
  consumes to link the produced file(s) into `state.json` — an absent or empty `artifacts` on an
  `implemented` handoff silently prevents the summary artifact from being linked. Name the
  implementation summary file with `type: "summary"`. Every element MUST be an object carrying
  `type` and `path` (`summary` optional) — a bare path string (`"artifacts": ["path/to/file.md"]`)
  is never an accepted shorthand, in any context. See `docs/architecture/handoff-schema.md`'s
  `### artifacts (required)` section for the normative shape; do not restate the field list here.
- `phase`: Optional, informational. Not required.
- `dispatch_seq`: Optional (but REQUIRED-TO-ECHO whenever present in your delegation context).
  Copy the delegation context's `dispatch_seq` value into this field UNCHANGED — never invent,
  increment, or recompute one; that minting happens only in the orchestrator, immediately before
  the `Agent` call. Omit this field when your delegation context omits it — do not fabricate a
  value. This is the orchestrator-minted per-dispatch identity Move 3 compares against the
  value it minted for the current cycle, to discriminate a
  still-live predecessor's late write from this dispatch's own report. See
  `context/patterns/dispatch-report-not-termination.md`.
- `skeleton`: Boolean, default `false`. `true` ONLY when `status == "implemented"` and
  completeness rests on one or more strategic sorries meeting the `anti-analysis.md`
  strategic-sorry policy — the "implemented (skeleton)" outcome. MUST be `false` or absent when
  `status` is `"partial"` or `"blocked"` (see the status/skeleton interaction table below).
- `sorry_inventory`: Array of entries, one per sorry introduced, with the canonical schema
  `{file, line, statement, strategic, assumption, why_deferred, follow_up_task}`:
  - `file`, `line`, `statement`: location and verbatim statement of the sorry (as before).
  - `strategic`: boolean — `true` if the sorry qualifies as strategic under `anti-analysis.md`'s
    five-condition test; `false` for an ordinary leaf sub-sorry.
  - `assumption`: what the sorry stands in for / assumes.
  - `why_deferred`: why it was deferred rather than completed in this dispatch.
  - `follow_up_task`: the owning follow-up task number or sub-phase that will discharge it.
    REQUIRED (non-null) when `strategic: true` — an untracked strategic sorry is a defect, not a
    skeleton success.
- `blockers`: MUST include verbatim goal text (from the plan checklist) for each blocker.
  Paraphrasing is a defect -- the orchestrator uses verbatim text for re-dispatch prompts.
  **MIRROR obligation, now a MUST (this contract is `--hard`-only — see this file's own header —
  so this is a reinforcement at the hard-mode wrap-up moment, not the universal recording site;
  the universal one is `context/contracts/phase-closure.md`'s "Record issues and wins during the
  phase" section, loaded in both modes):** at the moment a `blockers[]` entry is about to be
  written here, this dispatch MUST ALSO call `scripts/issue-record.sh` (`--kind issue`,
  `--resolution open`, `--class` set to the concrete failure class) with the same blocker detail.
  This handoff file is overwritten on the next dispatch cycle; `issues.jsonl` is not — so the
  blocker's detail survives past this one handoff's lifetime. A recording failure here is
  non-fatal, exactly as everywhere else this writer is called, and must never block this handoff
  write or the dispatch's return.
- `dead_ends` (optional; canonical field definition and token-budget treatment:
  `docs/architecture/handoff-schema.md`'s `### dead_ends (optional)` section — not restated
  here): approaches tried but failed, passed to downstream delegation context to prevent
  repetition. **Same MIRROR-now-MUST pairing as `blockers` above, for the identical overwrite
  reason:** at the moment a `dead_ends` entry is about to be written here, this dispatch MUST
  ALSO call `scripts/issue-record.sh` (`--kind issue`, `--resolution worked_around` or `"open"`
  as fits, `--class` set to whatever concrete class the dead end actually was, e.g.
  `"tooling bug or gap"`) with the same dead-end detail — see
  `context/formats/issue-log.md`'s relation table, "Handoff `dead_ends`" row, for the canonical
  statement of this overwrite hazard. A recording failure here is non-fatal, exactly as for
  `blockers` above.
- `continuation_path`: Path to the handoff markdown artifact if `status != "implemented"`.
  Null when status is "implemented".

**status / skeleton interaction**:

| `status` | `skeleton` | Meaning |
|----------|------------|---------|
| `implemented` | `false` (or absent) | Fully complete, no outstanding sorries (unchanged baseline) |
| `implemented` | `true` | Build-green with only tracked strategic sorries — "implemented (skeleton)" |
| `partial` / `blocked` | `true` | **Invalid combination.** `skeleton: true` requires `status: "implemented"` |

### `blocked` vs. `partial`-with-`blockers`

The routing mechanism, stated plainly (see `scripts/orchestrate-triage-classify.sh`'s `partial`
branch): on a `partial` return, the engine tests the continuation pointer FIRST. If
`continuation_path` (or the deprecated nested `continuation_context.handoff_path`) is present,
the task routes to `implement` on the next cycle REGARDLESS of what `blockers[]` contains. Only
when the pointer is absent AND the effective blocker count is positive does the task route to
`needs_human` instead. **The pointer's absence, not `blockers[]`'s presence, is what causes the
human-escalation routing** — see `context/contracts/handoff-blockers-admission.md` for the full
statement of this asymmetry, authored there once because it is the surface a standard-mode
dispatch also reaches; this contract is `--hard`-only.

Use `blocked` when no further implementation effort of any kind can proceed on this task right
now (the task is stuck at the outset, or entirely).

Use `partial` with a populated `blockers[]` entry for the case where some phases completed
successfully but a specific remaining phase is blocked by a cause outside the agent's control —
for example, an external service or release asset that is unavailable — that no further attempt
on THAT phase can close right now. Do not report `failed` in this situation: `failed` implies
non-recoverable and discards credit for the phases that did complete.

This contract does not instruct withholding `continuation_path`: the field-list bullet above and
the `## Continuation Handoff Markdown` section both describe the ordinary case, where the agent
has a concrete next action to hand to a successor and writes the pointer and the markdown
artifact accordingly. The genuine external-blocker case differs only because there is no next
action on the blocked phase to point to right now — an absent continuation pointer in that case
is a consequence of what happened, not a shape to engineer. `validate-handoff.sh`'s Check 5
reports that absence as a non-fatal WARN precisely because it is legitimate on a
`partial`/`blocked` status (see `docs/architecture/handoff-schema.md`'s `### continuation_path`
field definition); this is a deliberate ruling and is not to be reopened.

A blocker-bearing `partial` with no continuation pointer stops same-run redispatch (the
orchestrator writes `status: "partial"` to state.json, which routes the task to a visible
human-escalation row instead of an immediate retry) and raises a blocker-research aux signal for
the next cycle — so returning it this way is the correct signal for this case, not a degraded
one.

**When the blocker is self-clearing, state the re-check as `clears_when` rather than leaving it
in prose.** A `partial` blocker that is a concurrency or territory stop — a sibling task holding
a shared script or file on the working tree, for example — is a condition the authoring agent
typically already knows how to re-check mechanically. Carrying that re-check only as free text in
`what_was_tried`/`why_it_failed` gives the classifier nothing to act on, so the condition clearing
has no effect on routing until a human notices and re-dispatches by hand. Write the entry's
`clears_when` array instead (see `docs/architecture/handoff-schema.md`'s `clears_when`
subsection for the two-kind predicate vocabulary), so `orchestrate-triage-classify.sh` can
withdraw the entry from the effective blocker count on its own once the condition is verifiably
false. Prefer omitting the field over guessing at a predicate: an absent `clears_when` keeps
today's `needs_human` routing, which is always the safe default when the re-check cannot be
stated precisely in the bounded vocabulary. Writing `continuation_path` as well remains correct
and is not mutually exclusive with `clears_when` — the two serve different cycle-latency
profiles, not alternatives to pick between.

## Continuation Handoff Markdown

When `status = "partial"` or `status = "blocked"`, the agent MUST also write a handoff
markdown artifact at `continuation_path`. Required sections:

1. **Immediate Next Action**: Exactly what the next agent should do first (1-3 sentences)
2. **Current State**: What files exist, what was completed, what is in an inconsistent state
3. **Key Decisions Made**: Architectural choices made during this dispatch that bind successors
4. **What NOT to Try**: Approaches attempted and failed, with brief failure reasons
5. **Remaining Goals** (verbatim from plan): Copy checklist items for incomplete work
6. **References**: Plan path, progress file path, key files

The handoff markdown is read by the successor agent, not the orchestrator. Write it for
an agent with no prior context about this task.

## Incremental Commit Discipline

Hard-mode agents commit at every green-build milestone. Never accumulate all changes into
a single end-of-dispatch commit.

**Commit triggers**:
- A new file is complete and syntactically valid
- A phase checklist item is verified done
- A test passes that previously failed
- Any other "green checkpoint"

**Commit format** — via `.claude/scripts/git-commit-scoped.sh`, the single sanctioned
implementation of path-scoped, mutex-serialized committing (never a bare `git add` plus a bare
`git commit`):
```bash
bash .claude/scripts/git-commit-scoped.sh \
  --message "task {N} phase {P}: {step description}" \
  --session "${session_id}" \
  -- {stage_paths}
```

**Before each commit**:
1. Verify the build is green (or explicitly note "no build applicable for task type")
2. Check that no previously-passing tests now fail
3. Verify no sorry was introduced without being in the sorry_inventory

## Ordering: Handoff Write Precedes Marker Promotion (Defect 6)

**A phase heading MUST NOT be promoted to `[COMPLETED]` before the handoff reflecting that phase
has been written.** Phase-heading `[COMPLETED]` promotion is one of the commit triggers listed
above ("A phase checklist item is verified done"), which happens as part of this dispatch's
ongoing Incremental Commit Discipline; the terminal `.orchestrator-handoff.json` write happens
once, at the very end, "before terminating." Left unstated, these two events have no ordering
relationship to each other.

**Rationale**: an agent that marks a phase heading `[COMPLETED]` and then dies (API limit, infra
failure, any unrecoverable interruption) before reaching its terminal handoff write leaves the
plan file AHEAD of the handoff by construction — the plan claims more progress than the handoff
can confirm. A successor reading the plan's own markers to decide what to dispatch next (see both
orchestrate engines' heading-scan cross-check) would then dispatch over unconfirmed work.

**The ordering constraint**: within a single dispatch, write (or update) the terminal handoff
BEFORE the corresponding phase heading is promoted to `[COMPLETED]` in the same commit — or, if
the handoff is written once at the very end of a multi-phase dispatch, ensure the handoff's own
`phases_completed` accounts for every phase heading already promoted, so the two are never
observed out of sync by a reader. Do not promote a phase heading and defer the handoff update to
a later, uncommitted step.

## Teardown Precedes the Terminal Handoff Write

**Any watcher, monitor, or background job an agent arms during its own dispatch MUST be torn
down BEFORE that agent writes the terminal `.orchestrator-handoff.json`.** This is an
operational obligation, not a suggestion: a backgrounded `Bash` invocation (`run_in_background`),
a file/process watcher, or a monitor loop started to observe some condition during this dispatch
is this agent's own responsibility to stop before it reports. Leaving one running past the
terminal handoff write is a defect — it leaves an artifact of this dispatch alive after the
dispatch has told the orchestrator it is done.

**Standing limitation**: this teardown obligation cannot prevent a resume-driven wake — an
operator or a later cycle restarting work that observes state this agent left behind. It
complements, and never replaces, the sound territory contract's ownership declaration and
STOP-and-report duty. See `context/patterns/dispatch-report-not-termination.md`.

## Build-Green Invariant

At every commit, the following invariants hold:

1. **No regressions**: Completed work (phases marked [COMPLETED]) continues to pass its
   verification criteria
2. **Syntactically valid**: All modified files are syntactically valid for their language
3. **No leftover scaffolding**: No TODO-stubs, placeholder functions, or half-written code
   blocks, EXCEPT — under `--hard` only — documented strategic sorries that meet the
   `anti-analysis.md` strategic-sorry policy (deliberate skeleton division point, tightly
   scoped, documented, tracked in `sorry_inventory` with `strategic: true` and a non-null
   `follow_up_task`, and still build-green). STANDARD mode's invariant is unchanged and
   absolute: it has no strategic-sorry exception, and no leftover scaffolding of any kind is
   acceptable outside `--hard`.

Violating the build-green invariant is a critical defect. Do not commit broken work and
"continue in the next dispatch." Fix the regression before committing.

## Domain Specialization

- **lean4**: sorry_inventory is mandatory and must be populated. Each sorry includes
  the statement (verbatim from source), the location (file:line), and the justification. Under
  `--hard`, a sorry additionally counted as a strategic skeleton division point requires
  `strategic: true` and a non-null `follow_up_task` in its `sorry_inventory` entry (see the
  canonical entry schema above and the five-condition test in `anti-analysis.md`).
- **solver**: handoff JSON includes `assertion_inventory` with any un-verified assertions
