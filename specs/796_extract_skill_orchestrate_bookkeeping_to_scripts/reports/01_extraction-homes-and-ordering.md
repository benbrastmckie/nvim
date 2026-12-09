# Research Report: Task #796

**Task**: 796 - Move skill-orchestrate's inline loop bookkeeping into tested scripts
**Started**: 2026-12-09T18:35:00Z
**Completed**: 2026-12-09T19:05:00Z
**Effort**: ~3 hours (4 extraction phases + docs + ceiling)
**Dependencies**: None blocking; three open same-territory tasks create ordering risk (see Findings)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/`), `specs/state.json`, archived
  precedent summaries
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- GROUND RE-MEASURED AT HEAD: `skill-orchestrate/SKILL.md` is **28,716 B** today, not the
  31,917 B the task description cites. The gap is explained, not a contradiction: task 795
  (`complete`, same day) already ran a prose-only trim that reclaimed ~3,201 B. The two figures
  the description's sub-claims cite independently verified exactly: Move 3's own fenced region
  is **8,822 B** (description: "8.8 KB"), and `orchestrate-cycle-postflight.sh` is already
  **232,803 B** and already a direct writer of `mt_state_file.failed_tasks`/`.completed_tasks`
  (description: "already the postflight boundary's sole implementation and already a writer of
  mt_state_file's failed_tasks" — confirmed, line 2895).
- Extraction (A) (Move 3 bookkeeping) belongs **inside `orchestrate-cycle-postflight.sh`**, not a
  sibling script: that script already derives `mt_state_file` from `--session`/`--state-file`
  internally (`runtime_mt_state_path`), already reads it for `dispatch_seq`/`infra_failures`,
  and already writes `failed_tasks`/`completed_tasks` to it in the same invocation. A sibling
  script would need its own second read-modify-write pass against a file the postflight script
  already has open, duplicating the race-prone `jq ... > tmp && mv` idiom for no benefit.
- Extraction (B) (watchdog launch/reap) has a real second hardcoded consumer beyond the one named
  in the task description: `scripts/tests/test-orchestrate-dispatch-watchdog.sh` already
  re-implements "the fixed SKILL.md launch snippet" and "the fixed reap (SKILL.md Move 4 shape)"
  inline (its own comments, lines 25-29 and 239-270) to test today's bash. Both this test and
  `test-stall-reprompt-wiring.sh` must be re-pointed in the same phase as their extraction, not
  left asserting a now-absent inline shape.
- Extraction (C) (Move 4 finalization) maps exactly onto `orchestrate-state-machine.md`'s existing
  numbered "Consolidated Output and Exit-Status Resolution" sequence (items 1-9), which already
  documents two sibling scripts firing at the identical Move 4/5 boundary
  (`orchestrate-batch-gate.sh`, `orchestrate-conclusion-roadmap.sh`). A third sibling script
  implementing items 1-9 is the pattern-consistent home, not a change in architecture.
- Extraction (D) (Move 1 flag splicing) is **not worth doing**: the interface-change cost (adding
  a flags-file parameter to `orchestrate-cycle-plan.sh`, a 4,568-line script with its own
  extensive CLI parsing) is disproportionate to the ~0.7 KB the description itself estimates it
  saves, and the current per-flag `$( [ -n ... ] && echo --flag ... )` idiom is not itself
  duplicated anywhere else that a shared flags-file would also simplify.
- **Ordering risk, not previously surfaced**: four open tasks share file_scope with this one —
  `794` (SKILL.md + `orchestrate-cycle-plan.sh`, Move 1/planner territory), `655` (`orchestrate-
  cycle-postflight.sh` + commit-ordering rules — directly overlaps extraction A's chosen home and
  the "same commit and lock ordering" constraint), `769` (**`orchestrator-context-budget.json`
  directly** — "bring the orchestrator eager-load budget back under baseline, trim before bump" —
  a near-collision with this task's own ceiling-lowering step), and `789` (`partial`,
  `orchestrate-state-machine.md` + `orchestrate-cycle-plan.sh`, currently mid-flight). None are
  dispatched concurrently with this research round, but a planner sequencing this task's phases
  should check each is still `not_started`/`partial` (not newly dispatched) before each
  extraction phase that touches the same file, and `769` specifically before the ceiling-bytes
  edit.
- `.opencode/skills/skill-orchestrate/SKILL.md` (42,608 B) needs **no mirrored change**: it is a
  structurally different, already-diverged design (10-state Stage-based lifecycle, no Four-Move
  Loop, no `pending_stall_reprompt`/watchdog/stall_ledger mechanism at all) — mirroring one
  extraction into a file that never received the mechanism being extracted would be meaningless.
- The correct registry for new scripts is **`manifest.json`'s `provides.scripts`** (via
  `sync-manifest-scripts.sh --write`, the precedent `specs/archive/786_.../summaries/01_....md`
  used), not `docs/reference/utility-scripts-inventory.md` (scoped by its own CLAUDE.md
  definition to scripts *outside* the lifecycle) and not `index-entries.json` (which does not
  catalog scripts at all — grep across the live file found zero script entries).

## Context & Scope

Researched: the current byte/structural shape of `skill-orchestrate/SKILL.md`'s four Moves, the
existing shape and responsibilities of `orchestrate-cycle-postflight.sh` and `orchestrate-
dispatch-watchdog.sh`, every grep-discoverable consumer (test, lint, hook, doc) of the specific
fields/blocks the task names for extraction, the existing sibling-script pattern at the Move 4/5
boundary, the three archived precedent tasks named in the dispatch, and the file_scope overlap
of every other open task against this task's own declared file_scope.

Out of scope for this round (left for planning): writing the actual scripts, writing the
characterization tests, the exact CLI flag names/shapes for each new subcommand or script call,
and the precise wording of the doc updates.

## Findings

### Codebase Patterns

**Current SKILL.md structure** (28,716 B total; `wc -c` on file, re-measured at HEAD):

| Region | Lines | Bytes | Description claim | Match |
|---|---|---|---|---|
| Move 1 (`## Move 1`) | 52-125 | 4,643 | ~0.7 KB flag-splicing sub-block | sub-block only, see below |
| Move 2 (`## Move 2`) | 126-210 | 5,157 | ~2.2 KB watchdog sub-block (combined with Move 4) | sub-block only |
| Move 3 (`## Move 3`) | 211-338 | 8,822 | "Move 3 alone is 8.8 KB" | **exact match** |
| Move 4 (`## Move 4`) | 339-427 | 5,489 | ~1.5 KB finalization sub-block | sub-block only |

Sub-block measurements (the fenced/prose regions the description actually targets, not the
whole Move):

- Move 1's flag-splicing fenced bash (lines 69-96): 1,577 B.
- Move 2's reap-before-launch block (lines 182-198, inside the watchdog-launch fence): ~0.6 KB of
  the 1,412 B watchdog fence (lines 172-199); Move 4's inner-pid/group-signal reap prose
  (lines 402-409): ~0.8 KB. Combined ≈ 1.4-2.2 KB depending on whether surrounding explanatory
  prose is counted — consistent with the description's "about 2.2 KB" for extraction (B).
- Move 3's bash fence alone (lines 232-325, content only): 6,800 B; the full Move 3 section
  including its prose header/footnotes is the 8,822 B figure above. The description's "about
  4-5 KB" for extraction (A) refers to the bookkeeping sub-portion only (alert fold-in,
  `pending_ask_user` accumulation, infra-failure charge, stall/strand jq) — the surrounding
  `postflight_json=$(bash orchestrate-cycle-postflight.sh ...)` call itself and its field-unpack
  (lines 232-262, ~1.9 KB) is explicitly named in the description as staying lead-side.
- Move 4's finalization prose (lines 410-427, residue check through `.return-meta-multi` write):
  1,271 B; its `exit_status` fenced bash (lines 348-356) is only 560 B — the "about 1.5 KB"
  figure spans both the code fence and the adjoining prose describing session-release,
  queue-finish, and `.dispatch/` removal, none of which is itself fenced code today.

**`orchestrate-cycle-postflight.sh` is already the natural home for extraction (A).** It is
232,803 B, already far the largest script in the extension, and (confirmed by reading lines
490-530 and 2860-2932) it:
- derives `mt_state_file` itself from `--session`/`--state-file` (`runtime_mt_state_path`), never
  requiring the caller to pass that path in;
- already reads `mt_state_file.dispatch_seq[task]` and `.dispatch_start_ts[task]` for its own
  freshness logic;
- already writes `.task_summaries[task]`, `.completed_tasks`, and `.failed_tasks` (the exact
  `jq ... > tmp && mv` idiom Move 3's inline bash uses today) in the same invocation, at lines
  2865-2896, discriminating on `offschema_dispatch_status`/`dispatch_status`/`verdict` exactly as
  SKILL.md's inline Move 3 bash does for the infra-failure and stall/strand branches.
- already carries extensive header comments pre-naming the Move 3 relay mechanism it does NOT yet
  own (e.g. the `stall_suspected` comment at line 242: "Consumer: skill-orchestrate/SKILL.md's
  ... accumulates it to pending_stall_reprompt[] instead of charging failed_tasks") — these
  comments read naturally as forward pointers that would become stale (pointing at a mechanism
  the script now implements itself) once the move lands, which is a cheap signal the move is
  overdue rather than novel.

Pulling the stall/strand jq, the `pending_ask_user` accumulation, and the infra-failure charge
into this script means it needs three additional inputs it does not currently take as flags:
the watchdog `--alert-file` path (currently read ad hoc by the lead via `jq` against
`$alert_file`), the `MAX_INFRA_FAILURES` threshold (currently an inherited shell env var,
default 3), and the `user_decision` payload for the `ask_user` verdict (already computed
internally as `.user_decision` in the script's own JSON output — today thrown away by the lead
after being read back out of the same `postflight_json` the script just emitted). None of these
is a new capability; each is already either an input the lead already has in scope or a value
the script already computes and discards into its own stdout.

**Extraction (B): a second hardcoded consumer not named in the task description.**
`scripts/tests/test-orchestrate-dispatch-watchdog.sh` (345 lines) explicitly re-implements, in
its own test body, "the fixed SKILL.md launch snippet (`nohup setsid ...`)" (comment, line 25)
and "the fixed reap (SKILL.md Move 4 shape): group-signal the recorded launch pid ... [plus]
recorded inner pid" (comments, lines 239-270) in order to exercise the orphan/reap guarantees.
This is the same hazard class the task description already flags for
`test-stall-reprompt-wiring.sh`: a test that hand-transcribes today's inline bash will silently
keep testing the OLD shape (an absence, not a regression) once the real launch/reap logic moves
into the watchdog script's own subcommands. Both tests must be re-pointed in the extraction-B
phase.

There is no existing subcommand-dispatch convention inside `orchestrate-dispatch-watchdog.sh`
itself (it is purely positional: `--session`, `--alert-file`, `TASK:DISPATCH_SEQ...`), so adding
`reap`/`launch` subcommands would be a first for this specific script, though the broader
codebase does have a directly-analogous precedent: `task-lock.sh`'s own `reap` subcommand
(cited by `reap-session-runtime-files.sh`'s header comment as its own modeled-on precedent: "same
`--dry-run` contract, same report-then-delete-or-report shape"). A small sibling control script
(e.g. `orchestrate-watchdog-ctl.sh reap-before-launch` / `... reap`) is equally viable and avoids
reshaping the watchdog poller's own argument grammar; either choice satisfies the description's
"subcommands of `scripts/orchestrate-dispatch-watchdog.sh` or a small control script" framing.

**Extraction (C) maps exactly onto an already-documented numbered sequence.**
`docs/architecture/orchestrate-state-machine.md`'s "## Consolidated Output and Exit-Status
Resolution" section (lines 2067-2124) already enumerates, as a 9-item list, precisely the work
the description assigns to extraction (C): `forward_progress_violated` computation, the three-
branch `exit_status` precedence (including the two non-terminal-residue checks SKILL.md's own
comment at line 354 defers to this document — confirmed present at items 3-4), the consolidated-
output render-and-stage, the `.return-meta-multi` write, the residue check, session-release,
queue-finish, and the `completed_tasks`-only `.dispatch/` removal. The same document already
names two sibling scripts firing at this identical boundary: the "Batch Gate Stage" (`orchestrate-
batch-gate.sh`, trigger-gated on `.implement_agents`) and the "Roadmap-Update Stage"
(`orchestrate-conclusion-roadmap.sh`, unconditional). A third sibling script implementing items
1-9 — unconditional, like the roadmap stage, since `exit_status` resolution must run on every
exit path — is additive to an already-established pattern, not a new architectural shape.

**Extraction (D) cost/benefit does not clear the bar.** The Move 1 flag-splicing block
(lines 69-96, 1,577 B total; the actual per-flag `$( [ -n ... ] && echo --flag ... )` idiom is
roughly 0.7-0.9 KB of that) is the ONLY site in the file using this idiom — it is not duplicated
elsewhere in SKILL.md, so collapsing it into a flags-file does not remove duplication, only
relocates roughly 0.7 KB of prose into a new file-write-then-pass step, while adding a new
`--flags-file` parameter to `orchestrate-cycle-plan.sh` (4,568 lines, already the single busiest
script in the extension) and a corresponding read-and-parse step inside it. The savings is below
the file's own typical commit-sized overhead (a new script parameter needs its own usage-string
update, its own argument-parsing branch, and likely its own test-fixture coverage) for a bare
0.7 KB. Recommend dropping this sub-part, exactly as the description's own phrasing
("research decides... drop this part if it is not [worth it]") anticipates.

### Generated/Derived Companion Surfaces

- `context/config/orchestrator-context-budget.json`'s `files."skills/skill-orchestrate/SKILL.md"`
  entry carries `measured_bytes`/`ceiling_bytes`/a hand-authored, append-only `derivation` prose
  string. `measured_bytes` is overwritten wholesale by whatever process re-measures it (currently
  28,716, matching this report's own `wc -c`); `derivation` is NOT regenerated — it is a dated,
  append-only narrative column that must be extended with a new entry, never rewritten, matching
  every prior entry's own style (see the file's own `_comment` field, which states this
  explicitly: "a new entry cites the causing record by date plus a short descriptive decision
  name, never a bare task number"). This task's required ceiling-lowering step is a hand-authored
  edit to this column, not a generator run.
- `manifest.json`'s `provides.scripts`/`provides.tests` arrays are regenerated (not hand-edited)
  via `sync-manifest-scripts.sh --write`, per the precedent in
  `specs/archive/786_orchestration_simplification_pass/summaries/01_....md` ("declared both new
  files in `provides.scripts` via `sync-manifest-scripts.sh --write`"). Any new script this task
  creates must be registered this way, not by hand-editing the JSON array.
- No other generated/derived companion surface was identified as forced stale by this task's
  anticipated edits. `docs/reference/utility-scripts-inventory.md` and `index-entries.json` are
  both hand-authored prose/registry files, not generator outputs, and (per the Findings above)
  neither is actually the right registry for a new lifecycle script in any case.

## Decisions

- Extraction (A)'s home is `orchestrate-cycle-postflight.sh` itself, not a sibling script —
  decided on the evidence that the script already derives `mt_state_file` internally and already
  performs the identical read-modify-write idiom against the same fields this extraction would
  add.
- Extraction (B)'s home is new subcommands on `orchestrate-dispatch-watchdog.sh` (`reap-before-
  launch`, `reap`), not a new sibling control script — decided to avoid introducing a fourth file
  at the Move 2/4 boundary for a mechanism scoped entirely to this one script's own pidfiles.
- Extraction (C)'s home is a new third sibling script at the existing Move 4/5 boundary,
  alongside `orchestrate-batch-gate.sh` and `orchestrate-conclusion-roadmap.sh` — decided because
  `orchestrate-state-machine.md` already documents this boundary as a multi-script site and the
  work (items 1-9 of its "Consolidated Output and Exit-Status Resolution" section) is already
  itemized there.
- Extraction (D) (Move 1 flag splicing) is dropped — decided on cost/benefit: no duplication to
  remove, ~0.7-0.9 KB saved against a new script-interface change.
- `.opencode/skills/skill-orchestrate/SKILL.md` receives no mirrored change — decided because it
  is a structurally different, already-diverged design that never received the Four-Move Loop or
  any of the mechanisms this task extracts.
- The new-script registry is `manifest.json`'s `provides.scripts`/`provides.tests` via
  `sync-manifest-scripts.sh --write` — decided on the precedent in the 786 archive summary and
  on `utility-scripts-inventory.md`'s own scope definition excluding lifecycle-invoked scripts.

## Recommendations

1. **Extraction (A) lands inside `orchestrate-cycle-postflight.sh`** as new internal logic (not a
   sibling script), taking `--alert-file` (optional; absent when `.dispatch[]` was empty this
   cycle) and `--max-infra-failures` (optional, default 3, mirroring the existing
   `MAX_INFRA_FAILURES` env-var default) as new flags, and returning the fold-in result and the
   `pending_ask_user`/`pending_stall_reprompt`/`stall_ledger`/`failed_tasks` mutations as part of
   its own existing `mt_state_file` writes rather than a separate return field the lead would
   have to re-apply. The lead's own retained bash shrinks to: computing
   `task_transport_error`/the quota fields (already true today — no change), calling the script
   with the two new flags, and the message-findings recovery branch (`report_missing=true`)
   exactly as today, since that branch needs the Agent tool's own return text, which only the
   lead has.
2. **Extraction (B) lands as new subcommands on `orchestrate-dispatch-watchdog.sh`**
   (`reap-before-launch`, `reap`) rather than a new sibling control script, since the mechanism
   is tightly scoped to this one script's own pidfiles and a subcommand avoids introducing a
   fourth file at the Move 2/4 boundary. Re-point both `test-orchestrate-dispatch-watchdog.sh`
   (the launch/reap re-implementation) and confirm `test-stall-reprompt-wiring.sh` is unaffected
   by this specific extraction (it targets Move 3/4's jq routing, not the watchdog reap) in the
   same phase.
3. **Extraction (C) lands as a third sibling script** (name suggestion only, planner's call:
   `orchestrate-conclusion-finalize.sh`) at the identical Move 4/5 boundary as `orchestrate-
   batch-gate.sh` and `orchestrate-conclusion-roadmap.sh`, implementing the numbered items 1-9 of
   `orchestrate-state-machine.md`'s existing "Consolidated Output and Exit-Status Resolution"
   section verbatim, unconditional like the roadmap stage. Update that doc section to name the
   new script as this sequence's executable source of truth, mirroring how the Batch Gate Stage
   and Roadmap-Update Stage subsections already point at their own scripts.
4. **Drop extraction (D)** (Move 1 flag splicing) — cost disproportionate to the ~0.7-0.9 KB
   saved, no duplication removed, and it is the sole site of its own idiom.
5. **Register every new script via `sync-manifest-scripts.sh --write`** into `manifest.json`'s
   `provides.scripts`/`provides.tests`, not `utility-scripts-inventory.md` or `index-entries.json`.
6. **Sequence check before each extraction phase**: re-read `specs/state.json` for tasks `794`,
   `655`, `769`, and `789` immediately before the phase that touches their shared file(s) (see
   Findings). If any has moved to `researching`/`planning`/`implementing` since this report was
   written, re-derive the overlap before proceeding on that phase rather than trusting this
   snapshot.
7. **`.opencode/skills/skill-orchestrate/SKILL.md` needs no mirrored change** — confirm this in
   the implementation summary rather than silently skipping it, since the task description asks
   the question explicitly.
8. **Lower `ceiling_bytes`** for `skills/skill-orchestrate/SKILL.md` in `context/config/
   orchestrator-context-budget.json` only after re-measuring the post-extraction file (not from
   this report's pre-extraction 28,716 B figure), appending one dated derivation entry in the
   file's existing house style (named decision, no task number, per `no-record-versioning-in-
   deliverables.md` and `no-task-references-in-deliverables.md`).

## Risks & Mitigations

- **Behavior-preserving regression in the stall/strand jq program.** The exact jq filter text is
  extracted byte-for-byte by `test-stall-reprompt-wiring.sh` via a `sed` range keyed to specific
  leading-whitespace-sensitive anchor strings (`'def reprompted:` / `else .failed_tasks`). Moving
  this program into `orchestrate-cycle-postflight.sh` as a heredoc or inline `jq` call changes its
  surrounding indentation; the test's extraction command MUST be re-pointed at the new file/anchor
  in the same commit that moves the program, never left pointed at SKILL.md where the program no
  longer lives (which would make the test pass vacuously by extracting nothing, matching the
  "left asserting an absence" failure mode the task description explicitly warns against).
- **Watchdog reap race.** The description's "never-awaited and non-blocking-reap guarantees must
  hold" — moving the reap-before-launch logic into the watchdog script's own subcommand changes
  who holds the pidfile read/write lock window. Mitigation: keep the pidfile paths and the
  `kill -0`/`kill --`/plain-`kill` three-mechanism shape (process-group signal, recorded inner
  pid, plain kill as redundant fallback) byte-identical in behavior, only relocating which file
  issues the calls; the characterization test already covers orphan-detection for two
  consecutive launches (Case 8 and its siblings) and should be run against the new shape before
  and after without modification to its assertions (only to its invocation site).
- **File-scope collision with tasks 655/769/789/794.** All four are currently `not_started` or
  `partial`, none dispatched concurrently with this research round — but a planner should not
  treat that as a durable guarantee; see Recommendation 6.
- **`ceiling_bytes` lowered before the real post-move size is known.** Lowering the budget gate
  based on this report's pre-extraction 28,716 B figure (or the description's optimistic
  "landing near 18 KB" estimate) risks locking in a ceiling the post-move file cannot actually
  meet, re-triggering the exact revert-and-retry cycle `orchestrator-context-budget.json`'s own
  `_comment` records happened once already (2026-10-01). Mitigation: Recommendation 8 — measure
  the real post-move file, then lower, never the reverse.

## Context Extension Recommendations

- **Topic**: sibling-script-at-a-shared-boundary pattern. **Gap**: `orchestrate-state-machine.md`
  documents the Batch Gate Stage and Roadmap-Update Stage as two scripts sharing one boundary,
  but there is no single named pattern/convention file describing "when a new lifecycle
  responsibility should become a third sibling script at an existing boundary vs. folding into
  an existing script that already owns the shared state file" (the exact question this research
  round had to work out ad hoc for extractions A and C, landing on opposite answers for
  structurally similar reasons). **Recommendation**: after this task lands, consider adding a
  short decision-rule note to `context/patterns/` (or extending `orchestrate-state-machine.md`
  itself) capturing the rule this report applied: prefer folding into the script that already
  owns read-modify-write access to the shared state file over adding a sibling script, unless the
  new responsibility is itself independently triggerable/skippable (as the Batch Gate Stage is).

## Appendix

- Search queries/commands used: `wc -c`/`wc -l` on `SKILL.md`, `orchestrate-cycle-postflight.sh`,
  `orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-plan.sh`, `orchestrate-conclusion-
  roadmap.sh`, `orchestrate-batch-gate.sh`; `sed -n` line-range byte counts for each Move and each
  named sub-block; `grep -rl` sweeps for `pending_stall_reprompt`, `stall_ledger`,
  `stall_reprompted`, `MAX_INFRA_FAILURES`, `idle_notice_observed`, `watchdog_pidfile`,
  `watchdog_innerpidfile`, `orchestrate-dispatch-watchdog.sh`, `forward_progress_violated`,
  `exit_status`, `task_transport_error`, `orchestrate-cycle-postflight.sh` across
  `agent-system/extensions/core/`; `git log --oneline -- skill-orchestrate/SKILL.md` to locate
  task 795's trim commits; a Python read of `specs/state.json`'s `active_projects[].file_scope`
  for every task naming one of this task's own `file_scope` paths; a direct read of
  `.opencode/skills/skill-orchestrate/SKILL.md`'s heading structure.
- References: `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`;
  `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (lines 210-260, 490-530,
  2860-2932); `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` (full);
  `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` (full);
  `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` (lines
  1-30, 230-280); `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  (lines 2067-2160); `agent-system/extensions/core/context/config/orchestrator-context-budget.json`;
  `specs/archive/147_build_orchestrate_cycle_plan/summaries/01_....md`;
  `specs/archive/786_orchestration_simplification_pass/summaries/01_....md`; `specs/state.json`.
