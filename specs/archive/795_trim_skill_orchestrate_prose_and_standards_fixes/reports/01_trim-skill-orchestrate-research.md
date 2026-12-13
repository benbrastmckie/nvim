# Research Report: Task #795

**Task**: 795 - Trim skill-orchestrate SKILL.md with prose-only edits and fix its standards violations
**Started**: 2026-12-09
**Completed**: 2026-12-09
**Effort**: light_plan (two files, several independent edit sites, one verification command)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`,
  `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`,
  `agent-system/extensions/core/docs/architecture/handoff-schema.md`,
  `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md`,
  `agent-system/extensions/core/context/contracts/batch-gate-stage.md`,
  `agent-system/extensions/core/context/config/orchestrator-context-budget.json`,
  `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`,
  `agent-system/extensions/core/scripts/git-commit-scoped.sh`,
  `.opencode/skills/skill-orchestrate/SKILL.md`
- Every `scripts/tests/*.sh` and `scripts/lint/*.sh` file that reads
  `skills/skill-orchestrate/SKILL.md` (grepped and read in full; see Appendix)
- `git log -p` on the file's own recent history (two commits isolated as the exact source of the
  live overage)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Re-measured at HEAD: the live file is **31,917 B** against the **31,500 B** ceiling (417 B
  over) — the task description's figure is confirmed current, not stale.
- The entire 813 B of growth since the budget file's last recorded measurement (31,104 B,
  2026-12-07) is attributable to exactly **two** automated "orchestrate conclusion: channel (a)
  direct fixes" commits (`5299b9c2e`, +330 B; `f8fa52954`, +483 B) — and both commits' additions
  are precisely the two passages this task's own Description already names for trimming (the
  Move 3 "V5 contention manifest" sentence and the Move 4 watchdog-reap paragraph). This is a
  fortunate coincidence, not a coordination mechanism: closing scope items (6)/(7) on those two
  passages recovers most of the file's own most-recent, least-necessary growth.
- The task description's claim that "the ceiling has been raised seven times since 2026-11-29"
  is **off by one** — the actual count, re-derived from `orchestrator-context-budget.json`'s own
  append-only derivation text, is **six** (28,000 → 28,500 → 29,000 → 29,500 → 30,500 →
  31,500 B). The 27,500 B move it might be conflated with landed 2026-11-19, ten days before the
  cutoff.
- `docs/architecture/orchestrate-state-machine.md`'s "Unwinding an Unconsumed Dispatch" section
  already carries both pieces scope item (4) asks to confirm (the `reconcile-task-status.sh`
  follow-up and the handoff-identity staleness caveat) — no addition is needed there; item (4) is
  a pure pointer-replacement in SKILL.md.
- `.opencode/skills/skill-orchestrate/SKILL.md` does **not** need the mirrored change: it is an
  independently authored, structurally divergent document (1,129 lines, a 10-state model with no
  "Move 1-5" structure at all) that shares no byte-identical lineage with the core file today —
  confirmed by `diff` and by grepping for every passage this task touches.
- Re-derived the pinned-string list by grepping every test/lint consumer rather than trusting the
  Description's list: it is accurate, but **incomplete** in two ways the implementer needs — see
  Findings.
- A rough per-passage byte-savings estimate (Recommendations) projects a landing zone of roughly
  **27.0–28.0 KB**, comfortably under the 31,500 B ceiling with real headroom, but likely short of
  the Description's "roughly 26.5 KB" aim without a further compaction pass — consistent with
  this file's own historical pattern of conceding ceiling moves only after several compaction
  passes find no further redistributable bloat.

## Context & Scope

Scope is a prose-only trim and standards-violation fix of
`agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (the source-store copy; the
deployed `.claude/skills/skill-orchestrate/SKILL.md` is currently byte-identical, confirmed via
`diff`), plus a companion append-only derivation entry in
`agent-system/extensions/core/context/config/orchestrator-context-budget.json`. No script, test,
or behavior change is in scope. The seven numbered sub-items in the task Description, plus the
record-versioning/opaque-label/orphan-sentence fixes, are treated below as hypotheses to confirm
(per the Description's own instruction, citing `specs/archive/786_...`'s overturned premise as
precedent), not as a pre-approved edit list.

## Findings

### Codebase Patterns

**Byte accounting, confirmed at HEAD.**
```
wc -c agent-system/extensions/core/skills/skill-orchestrate/SKILL.md  → 31,917
wc -c .claude/skills/skill-orchestrate/SKILL.md                        → 31,917  (identical; deploy is current)
```
`orchestrator-context-budget.json`'s own recorded `measured_bytes` for this file is 31,104 B
(`measured_at: "2026-12-07"`), against a `ceiling_bytes` of 31,500 B. The 813 B gap between that
recorded measurement and the live figure is fully explained by two commits, isolated via
`git log -p -- .../SKILL.md`:

| Commit | Date | Δ bytes | What it added |
|---|---|---|---|
| `5299b9c2e` | 2026-12-07 | +330 | Move 3's drain-loop paragraph: the "Pass ONLY the newly-eligible task(s) positionally…the flag only feeds the V5 contention manifest…Degrades to today's barrier…" sentences |
| `f8fa52954` | 2026-12-08 | +483 | Move 4's watchdog-reap paragraph: the "the launch site's `nohup setsid bash ... &` typically forks internally (the caller is already a process-group leader), so the pid recorded as `$!` at launch is frequently already dead by the time this reap runs" rationale clause, plus restated mechanics |

Both commit messages are `orchestrate conclusion: channel (a) direct fixes` — an automated
conclusion-stage pass, not a deliberate feature addition — and neither is reflected yet in
`orchestrator-context-budget.json`'s derivation history (whose last entry pre-dates both). The
budget file's next append entry (scope item in the Description's closing paragraph) needs to
account for this 813 B of post-12-07 drift explicitly, the same way its own 2026-11-26 and
2026-12-07 entries each named and attributed an unexplained or cross-attributed drift rather than
silently re-deriving `measured_bytes` without comment.

**Ceiling-raise count, re-derived.** The Description states "the ceiling has been raised seven
times since 2026-11-29." Walking `orchestrator-context-budget.json`'s own derivation string for
every `"...rounded up to the next 500 B = N B"` occurrence after the first `2026-11-19:` entry
(27,500 B, which pre-dates the 11-29 cutoff by ten days) finds exactly **six** subsequent moves:

```
2026-11-30 (hung-dispatch-classification...):        27,631 → 28,000
2026-11-30 (lead-side-idle-notice-rule...):           28,415 → 28,500
2026-11-30 (ask-user-charge-remaining-hardening...):  28,812 → 29,000
2026-12-06 (rolling-dispatch-and-shared-record-scope):29,359 → 29,500
2026-12-07 (...quota-watchdog, Phase 1):              30,217 → 30,500
2026-12-07 (...quota-watchdog, Phase 4):              31,104 → 31,500
```
One 2026-11-30 "Reconciliation" entry recorded a drift with no ceiling move. The description's
figure is a minor overcount; the correct number for the summary/report is **six**.

**Pinned-string re-derivation (grepped every `scripts/tests/*.sh` and `scripts/lint/*.sh`
consumer of `skill-orchestrate/SKILL.md`).** The Description's named pinned-string list is
accurate but **incomplete** in two ways:

1. **Missing heading.** `test-orchestrate-conclusion-roadmap.sh`'s Case B does
   `awk '/^### Move 4: Branch/,/^### Move 5: Conclusion/'` to isolate the Move 4 region, then
   asserts the `orchestrate-conclusion-roadmap.sh --session` invocation line has no `^\s*if `
   within 3 lines above it (`grep -B3`). **`### Move 5: Conclusion` must be added to the pinned
   heading list** — it is not in the Description's enumerated set (which names only Move 2/3/4
   headings and the Postflight Boundary heading).
2. **Under-specified jq-block pin.** The Description says "the literal `def reprompted:` jq
   program inside Move 3." `test-stall-reprompt-wiring.sh` extracts this program via
   `sed -n "/^      'def reprompted:/,/^       else \.failed_tasks/p"` — i.e. it is anchored on
   **exact leading whitespace**: the opening line must start with exactly 6 spaces then
   `'def reprompted:`, and the closing line must start with exactly 7 spaces then
   `else .failed_tasks`, ending in the literal sequence ` end' \` (space, `end'`, space,
   backslash) for the trailing `sed` substitution to strip the line continuation correctly.
   Verified against the live file (lines 350, 355) — both match exactly today. The implementer
   must preserve this exact indentation and trailing-character shape, not merely the jq text
   content, when touching anything inside the Move 3 `while` loop body.

Three further, lower-risk observations from the same grep sweep (none require an edit, but are
worth the implementer's awareness):
- `test-orchestrate-context-growth.sh` hand-reproduces Move 2's `# Agent tool:` comment block
  verbatim (the `Prompt: "You are dispatched..."` string and the `Context: {...}` field list) as
  its own hardcoded fixture string, not via extraction from SKILL.md. This task's scope never
  touches Move 2's comment block, so there is no collision — flagged only so a future editor of
  that specific block knows a hand-transcribed pin exists there too.
- `test-handoff-reader-parity.sh`'s own file-header prose says "`blockers` still lives in
  SKILL.md's own Stage 5," which is stale (SKILL.md has no "Stage 5" any more; the actual
  extraction in that test's code was already retargeted to `orchestrate-cycle-postflight.sh`).
  This is a pre-existing, unrelated staleness in a comment inside the TEST file, not something
  this task's scope touches or need fix.
- None of `Mechanism B`, `Decision 2`, `V5 contention manifest`, or `today's barrier` is grepped
  against SKILL.md's own text by any test or lint script — every hit for those phrases outside
  SKILL.md is a same-named internal label in a *different* file (`orchestrate-cycle-plan.sh`'s
  own header, `batch-gate-stage.md`'s own Overview, `git-commit-scoped.sh`'s own Verified
  Finding V5). Editing or removing these opaque labels from SKILL.md's prose is safe with respect
  to every mechanical consumer found.

**"Unwinding an Unconsumed Dispatch" section already carries both required pieces (scope item
4).** Confirmed by reading `orchestrate-state-machine.md`'s full section (lines 509–591): it
already states the `reconcile-task-status.sh` follow-up ("The correct replay path is
`reconcile-task-status.sh <task_number> <session_id>` … Run it right after the unwind…") and the
handoff-identity staleness caveat (the full "What to run afterwards" paragraph, including the
`ERROR: STALE HANDOFF` / `HANDOFF_STALE_OR_ABSENT` observed-symptom detail and the
older-vs-newer attribution split). **No addition to that doc is needed** — scope item (4) reduces
to a pure one-line pointer replacement inside SKILL.md.

**`.opencode/skills/skill-orchestrate/SKILL.md` does not need the mirrored change.** It is
42,608 B / 1,129 lines, `allowed-tools: Task, Bash, Read, Edit` (no `Agent`/`AskUserQuestion`),
and is built around an entirely different "10-state task lifecycle" model with no "Four-Move
Loop," no `Move 1`–`Move 5` headings, no rolling dispatch, no batch gate, no watchdog, and no
`task-lock.sh session-register`/`queue-register` pair. `diff` against the core file confirms
divergence starting at line 4; grepping the OpenCode file for every string this task's scope
touches (`Four-Move`, `Move 1`…`Move 5`, `V5 contention`, `forced round`, `session-register`,
`queue-register`) returns zero hits except a coincidentally-identically-named
`## Skill-to-Agent Mapping` heading, whose own table content (including the stray
`DRIFT_REVISION_THRESHOLD` symbol discussed below) differs from the core file's table in wording
though not in substance. There is no content in the OpenCode file that this task's edits would
leave out of sync.

**`DRIFT_REVISION_THRESHOLD` is a symbol that does not exist in the codebase.** Both the core
`SKILL.md`'s Skill-to-Agent Mapping table ("Triggered when `drift_pct > DRIFT_REVISION_THRESHOLD`")
and the OpenCode file's matching row use this name, but `grep -rn "DRIFT_REVISION_THRESHOLD"`
across the whole repository returns **only these two prose mentions** — no shell variable,
constant, or config key of that name exists anywhere. The actual live threshold, read directly
from `orchestrate-cycle-plan.sh:1902`, is a hardcoded literal: `awk ... 'BEGIN{ printf (p+0 > 0.30)
...}'` — i.e. `drift_pct > 0.30`. This is a pre-existing, independently-stale detail (not
introduced by this task) that collapsing the Skill-to-Agent Mapping table per scope item (2)
cleanly discharges rather than propagates; see Recommendations.

### External Resources

Not applicable — this is a pure internal-codebase prose/documentation task with no external
library or API surface.

### Generated/Derived Companion Surfaces

- **`.claude/skills/skill-orchestrate/SKILL.md`** (the deployed mirror) is mechanically
  regenerated from the source-store file by `deploy-headless.sh`; it carries no hand-authored
  region of its own. It is currently byte-identical to the source-store copy (confirmed by
  `diff`), so it will go stale the instant this task's source-store edits land, and must be
  refreshed by the task's own required redeploy step (per the Description: "then redeploy via
  deploy-headless.sh"). No special handling beyond the ordinary redeploy is needed.
- **`.opencode/skills/skill-orchestrate/SKILL.md`** is *not* a generated/derived companion of the
  core file — see Codebase Patterns above. It is independently authored and does not go stale as
  a result of this task's edits.
- **`agent-system/extensions/core/context/config/orchestrator-context-budget.json`** is not
  mechanically generated either; it is a hand-maintained, append-only companion ledger whose own
  house convention (stated in its `_comment` field) requires a new dated entry citing the causing
  decision by name, never a bare task number, whenever `measured_bytes`/`measured_at` are
  refreshed or `ceiling_bytes` moves. This task's scope explicitly includes adding that entry (a
  refresh of `measured_bytes`/`measured_at` only, per the Description's "ceiling_bytes NOT
  raised" goal) — see Recommendations for its required content.

## Recommendations

Per-passage disposition table (keep / shrink / relocate-rationale / delete), each with its
target anchor and a rough byte-savings estimate (measured via `wc -c` on the current line ranges;
estimates for the replacement text are judgment calls the implementer should re-verify with
`wc -c` after editing, not treated as committed figures):

| # | Passage (current location) | Disposition | Target anchor / notes | Est. bytes recovered |
|---|---|---|---|---|
| 1 | `## Context References` list (lines 14–29) | **shrink** drastically | Every script it names is already named inline at its own Move's point of use (Move 1: `orchestrate-cycle-plan.sh`/`orchestrate-build-dispatch.sh`; Move 2: `orchestrate-dispatch-watchdog.sh`; Move 3: `orchestrate-cycle-postflight.sh`, `orchestrate-recover-message-findings.sh`; Move 4: `orchestrate-batch-gate.sh`/`batch-gate-stage.md`; Move 5: `conclusion-stage.md`). Collapse to 1–2 sentences pointing at `orchestrate-state-machine.md` for the architecture and noting each script is introduced at its own Move. | ~840 B |
| 2 | `## Skill-to-Agent Mapping` table (lines 495–506) | **shrink** to 2 sentences | `agent` for a `dispatch[]` row already comes verbatim from that row (stated structurally, not a new claim); the aux-row fixed-agent mapping (`fork`/`fork`/`reviser-agent`/resolved research agent) is *already stated* in Move 2's own `MUST NOT` text (lines 191–196) today. Collapsing loses no unique fact except the stale `DRIFT_REVISION_THRESHOLD` symbol and the `.drift-inspection.json`/cache-inheritance detail, both of which are documented in full in `orchestrate-state-machine.md` (lines ~980–1041) already — verified present there. Drop the dead symbol name rather than relocate it (it names nothing real). | ~700 B |
| 3a | Move 1 inventory paragraph (lines 71–80) | **shrink** to what the lead acts on | The itemized internal inventory (admission gates, convergence guard, lock probe, redeploy checkpoint, etc.) is *internal to the script*, not something the orchestrator loop itself branches on inline — the loop only needs to know it is one call producing `plan_json`. Shrink to: one call, full contract pointer retained (`orchestrate-cycle-plan.sh`'s own header + `orchestrate-state-machine.md`), keep the `focus_prompt`/`## Prior Decisions` composition detail since Move 1's prose elsewhere (the array-building code) depends on `focus_prompt` being introduced. | ~500 B |
| 3b | `focus_prompt` paragraph + sub-case-3b rationale (lines 82–91) | **repair ordering, shrink** | The `focus_prompt` paragraph's own colon ("...safe under `set -u` when empty):") is currently followed by an *unrelated* sub-case-3b/timeout paragraph before the code block the colon promises. Merge the two paragraphs into one, sub-case-3b rationale first (bounded-wait justification), `focus_prompt` array-building instruction second, ending in the one colon that actually precedes the `focus_args=()` code block. | ~300 B (from merge + trim, not reordering alone) |
| 4 | "A prepared row that will never be issued" paragraph (lines 135–145) | **relocate-rationale** | `orchestrate-state-machine.md`'s "Unwinding an Unconsumed Dispatch" section (confirmed above, lines 509–591) already carries the refusal gate, by-hand-only rationale, AND both pieces this item asks to confirm. Replace with a one-line pointer: name the script, state it's by-hand-only, point at the section. No addition needed at the destination. | ~800 B |
| 5a | `task-lock.sh session-register`/`queue-register` blocks (lines 44–57) | **merge** into one block | Two near-identical bash blocks differing only in subcommand name. Merge into one block sharing a `csv=$(IFS=,; echo "${task_numbers[*]}")` variable, two `task-lock.sh` calls. | ~180 B |
| 5b | Forced-round paragraph (lines 129–134) | **shrink** | Keep the operative instruction (log and move on, never re-attempted this run); drop the restated mechanism explanation already implicit in the `blocked[]` reason string itself. | ~190 B |
| 6a | Move 3 "D4 message-findings recovery" comment + "per D4" tail (lines 309, 325) | **fix opaque label** | Both already sit beside (or point at) `"MUST NOT (Postflight Boundary)"` — drop the bare `(D4)`/`per D4` labels; the existing pointer already carries the anchor. | ~20 B |
| 6b | Move 4 AskUserQuestion relay's trailing two sentences (lines 401–403: "Unrelated to `detected_defects`..."; "Needs no postflight change...") | **delete** (design-history rationale tail) | Both justify *why no further change was needed*, not an instruction the lead acts on. Deleting them does not touch the `orchestrate-record-decision.sh` → `orchestrate-retract-blocked-phase.sh` → "Clear" ordering (lines 394/397/399), which is unaffected and must be preserved exactly (re-verified via `grep -n`: each string occurs exactly once, in that line order, today). | ~180 B |
| 6c | Move 4 watchdog-reap paragraph's rationale clause (lines 437–439: "typically forks internally…frequently already dead by the time this reap runs") | **delete** (design-history rationale tail; this is the exact text `f8fa52954` added) | Keep the operative "MUST NOT gate the inner-pid signal" clause (it is an ordering instruction, not history) and all mechanics; drop only the explanatory "why" clause. | ~300 B |
| 7a | Batch gate stage paragraph's "(Mechanism B of the batch-shared verify-deploy-gate design;" (line 411) | **fix opaque label** | `batch-gate-stage.md`'s own `## Overview` section already defines "Mechanism B" in full; SKILL.md's pointer to that file already carries the anchor. Drop the parenthetical's label clause, keep "(after `exit_status` resolution, before consolidated-output emission below)." | ~70 B |
| 7b | Move 2 `MUST NOT` text's "(Decision 2)" (line 195) | **fix opaque label** | Not a locatable heading anywhere; replace with a content description of what it points at: "see `orchestrate-cycle-plan.sh`'s header comment on `aux_dispatch[]` row composition" (file anchor, per the Description's own "named section or file anchor" instruction). | ~0 B (roughly a wash) |
| 7c | Move 3 drain-loop paragraph's "V5 contention manifest" (line 255) and "today's barrier" (line 257–258) | **fix opaque label + record-versioning language** | Add the file anchor: "`git-commit-scoped.sh`'s V5 contended-path manifest." Replace "Degrades to today's barrier" with a non-relative restatement: "Falls back to the synchronous all-at-once dispatch" (this is the exact text `5299b9c2e` added; see Codebase Patterns). | ~0 B (roughly a wash) |
| 7d | Move 1 stop-reason paragraph's "this corrects a stale listing here" (line 127) | **fix record-versioning language** | Drop the clause entirely — state the fact plainly: "`max_infra_failures` is NEVER a `stop_reason` -- it is only a per-task `blocked[]` reason." | ~35 B |
| 7e | Orphaned "Move 3 only; Move 5's table is separate." sentence (line 493) | **resolve** by merging into prior paragraph with a named anchor | Fold into the preceding `## MUST NOT (Postflight Boundary)` paragraph: "...This boundary and `postflight-tool-restrictions.md`'s Allowed/Prohibited tables govern Move 3 only; Move 5 (Conclusion Stage) has its own, separate tool-restriction table in that same file's `"Conclusion Stage (Move 5) Tool Restrictions"` section" — confirmed that exact section/heading exists in `postflight-tool-restrictions.md` (line 155) and explicitly states "nothing above governs Move 5" (line 165), so this is a correct, anchored restatement, not a new claim. | ~0 B (roughly a wash; this item is about correctness, not savings) |

**Projected total savings**: roughly 3.8–4.3 KB, landing the file at approximately
**27.6–28.1 KB** — comfortably under the 31,500 B ceiling (3.4–3.9 KB of headroom) but likely
short of the Description's "roughly 26.5 KB" aim by 1–1.5 KB. This is an estimate from current
`wc -c` measurements on the *current* passages, not a guarantee; the implementer should
`wc -c` after each edit (matching this file's own historical multi-pass compaction practice
recorded in `orchestrator-context-budget.json`) and attempt one further compaction pass if the
26.5 KB target is a hard requirement rather than a rough aim, before concluding the goal is
unreachable through prose trimming alone.

**`orchestrator-context-budget.json` companion entry.** Append one new dated entry to the
`skills/skill-orchestrate/SKILL.md` file's `derivation` string (via `Edit`, anchored on a unique
substring at the string's current end — never a whole-string rewrite, which would both reflow
the string and bypass the write-time guard), in the file's own established house style: name the
causing decision by a short descriptive name (not a task number, per
`no-record-versioning-in-deliverables.md`/`no-task-references-in-deliverables.md`, both of which
apply to this file since it lives under `agent-system/extensions/**`), state the pre-edit
measurement (31,917 B, attributing the 813 B of drift since 2026-12-07 to the two named
`orchestrate conclusion` commits, not to this task's own work, mirroring the 2026-11-26 entry's
own precedent for an attributed pre-existing drift), the post-trim measurement (re-derive via
`wc -c`, do not pre-commit to the 27.6–28.1 KB estimate above), and state explicitly that
`ceiling_bytes` is left unmoved at 31,500 B. Update `measured_bytes`/`measured_at` to match.

**Decide-and-verify items for the implement phase**:
- Confirm via `wc -c` after every edit, not just at the end, matching this file's own historical
  practice.
- Preserve the exact whitespace-anchored `def reprompted:`/`else .failed_tasks` jq-block shape
  (Findings) — do not reflow its indentation even if adjacent prose above it is edited.
- Preserve `### Move 5: Conclusion` verbatim (newly identified pin) in addition to the
  Description's named heading list.
- Re-run the full VERIFY list from the dispatch, plus `verify-deploy.sh --only-gate 20`'s
  per-file check, after landing.

## Decisions

- **No mirrored change to `.opencode/skills/skill-orchestrate/SKILL.md`.** It is an
  independently-authored document with no shared content at any of the touched passages;
  mirroring would mean inventing new content for an unrelated document, not porting a change.
- **No addition needed to `orchestrate-state-machine.md`'s "Unwinding an Unconsumed Dispatch"
  section.** Both pieces scope item (4) asks to confirm are already present there.
- **The `DRIFT_REVISION_THRESHOLD` symbol is dropped, not relocated**, when the Skill-to-Agent
  Mapping table collapses — it names no real variable or config key anywhere in the codebase, so
  there is nothing accurate to preserve by pointer; the real threshold (`0.30`, hardcoded) lives
  entirely inside `orchestrate-cycle-plan.sh` and needs no SKILL.md-level documentation for the
  lead to act on.
- **Report the ceiling-raise count as six, not seven**, in any summary or commit message
  touching this history, per the re-derivation above.

## Risks & Mitigations

- **Risk**: trimming prose near the whitespace-anchored `def reprompted:` jq block could
  accidentally shift its indentation or trailing characters, silently breaking
  `test-stall-reprompt-wiring.sh`'s extraction (Assertion 6). **Mitigation**: this task's scope
  does not plan to touch the jq block's own lines; the implementer should run
  `test-stall-reprompt-wiring.sh` after every edit to Move 3, not only once at the end.
- **Risk**: deleting the Move 4 AskUserQuestion relay's trailing sentences could accidentally
  also remove or reorder the `orchestrate-record-decision.sh`/`orchestrate-retract-blocked-phase.sh`/
  "Clear" sequence the line-ordering test depends on. **Mitigation**: the two sentences flagged
  for deletion (6b above) are strictly AFTER all three pinned mentions in reading order; deleting
  them cannot move the three earlier mentions relative to each other. Re-verify with
  `test-orchestrate-retract-blocked-phase.sh` Case 6 after editing.
- **Risk**: the ~26.5 KB goal may not be reachable through prose-only trimming given the
  3.8–4.3 KB estimate above lands at 27.6–28.1 KB. **Mitigation**: this is a goal stated as
  "roughly," and the file's own ceiling (31,500 B) stays green with real headroom either way;
  treat 26.5 KB as an aim to approach, not a hard gate, and say so plainly in the implementation
  summary rather than overstating the result.
- **Risk**: `orchestrator-context-budget.json` edits must use `Edit` against a unique anchor, not
  a whole-string rewrite — the file's own `_comment` states a jq/sed/whole-file rewrite both
  reflows the string and bypasses the write-time guard. **Mitigation**: already captured as an
  explicit instruction in Recommendations above.

## Context Extension Recommendations

- **Topic**: `orchestrator-context-budget.json`'s own `_comment` field attributes this file's
  1,317-byte ceiling as "ROADMAP.md 'Budgets' target ceiling," but `specs/ROADMAP.md` currently
  contains no "Budgets" heading or section of that name. **Gap**: no live, locatable
  ROADMAP.md target substantiates that claim today — it may be a stale reference to a section
  since removed or renamed during a roadmap-regeneration task. **Recommendation**: a future
  `/roadmap` or meta task should either restore a locatable "Budgets" item naming this ceiling,
  or correct `orchestrator-context-budget.json`'s own `_comment` to stop citing a non-existent
  section. Out of this task's scope (which only touches the one file's `derivation` entry, not
  its `_comment`).

## Appendix

**Search/grep queries used** (representative, not exhaustive):
- `wc -c agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` /
  `.claude/skills/skill-orchestrate/SKILL.md`
- `grep -rln "skill-orchestrate/SKILL.md\|skills/skill-orchestrate" agent-system/extensions/core/scripts/*.sh agent-system/extensions/core/scripts/lint/*.sh agent-system/extensions/core/scripts/tests/*.sh`
- Full reads of: `test-stall-reprompt-wiring.sh`, `test-routing-resolution.sh`,
  `test-orchestrate-retract-blocked-phase.sh`, `test-lint-postflight-boundary.sh`,
  `test-orchestrate-context-growth.sh`, `test-orchestrate-conclusion-roadmap.sh`,
  `test-handoff-reader-parity.sh`, `lint-postflight-boundary.sh`
- `grep -rn "D4\|Decision 2\|Mechanism B\|V5\b" agent-system/extensions/core/{scripts,docs,context}` to
  locate each opaque label's defining file
- `git log -p -- agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` /
  `git show <rev>:<path> | wc -c` to isolate the exact two commits and byte deltas responsible
  for the 2026-12-07→HEAD drift
- `python3` one-off scripts to walk `orchestrator-context-budget.json`'s `derivation` string and
  recount ceiling-raise entries by date

**References**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` lines 509–591
  ("Unwinding an Unconsumed Dispatch"), 1840–1941 ("Rolling Dispatch in Move 2/3")
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` lines 1190–1204
  ("Postflight Boundary," item 5's named exception)
- `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` lines 155–165
  ("Conclusion Stage (Move 5) Tool Restrictions")
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` lines 65, 144, 560–613 (Verified
  Finding V5)
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` lines 205–224 (aux_dispatch[]
  row composition, informally labeled "Decision 2"), 1901–1902 (the real `0.30` drift threshold)
- Prior art: `specs/archive/316_trim_skill_orchestrate_under_gate20_ceiling/summaries/01_trim-skill-orchestrate-gate20-summary.md`,
  `specs/archive/786_orchestration_simplification_pass/summaries/01_orchestration-simplification-pass-summary.md`
