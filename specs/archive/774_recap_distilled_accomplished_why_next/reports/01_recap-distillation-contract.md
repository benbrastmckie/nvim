# Research Report: Task #774

**Task**: 774 - Distill the orchestration recap to accomplished, why, and next under a checked word bound
**Started**: 2026-12-06T04:30:00Z
**Completed**: 2026-12-06T05:10:00Z
**Effort**: ~1-2 hours implementation (small, well-scoped source-store edit set)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-recap.sh`,
  `context/contracts/conclusion-stage.md`, `context/patterns/orchestrate-batch-results-template.md`,
  `context/standards/postflight-tool-restrictions.md`, `skills/skill-orchestrate/SKILL.md`,
  `scripts/orchestrate-cycle-postflight.sh`, `scripts/validate-state.sh`,
  `scripts/tests/test-orchestrate-recap.sh`, `commands/recap.md`, `skills/skill-recap/SKILL.md`
- Archived task 644 summary (`specs/archive/644_orchestration_recap_spoken_on_demand/summaries/01_orchestration-recap-spoken-summary.md`)
- `specs/state.json`'s live task-774 record
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The four measured gaps in the task description are all independently confirmed against the
  live source store: Step 6's current prose asks for two elements (what landed, what failed,
  the next action) and never "why"; the tone language ("short, plainly worded, pleasant read
  aloud") states no bound and no forbidden-moves list; the mechanical fallback sentences in
  `recap_text_from_multi_meta()` are verbatim-status-restating and wordy as described; and
  `--write`'s failure contract is explicitly documented as non-fatal today.
- A structural fact not spelled out in the task description but load-bearing for gap 3: the
  `.return-meta-multi-{session_id}.json` file the recompose fallback reads from carries only
  `status` + count arrays (`tasks_completed`, `tasks_failed`, etc.) — it never carries
  `task_summaries`. The fallback path is therefore **structurally incapable** of composing a
  "why" clause without either a new persisted field (forbidden by D2) or widening what Move 4
  writes into that file (a larger, unscoped change). The honest-annotation disjunct the task
  description already offers ("or must say plainly that a mechanically recomposed recap cannot
  carry a why") is the only one available for this one fallback branch without expanding scope.
- The "why" source for the primary (--write) path already exists and needs no new plumbing:
  `mt_state_file.task_summaries[task_number]` (upserted unconditionally at
  `orchestrate-cycle-postflight.sh:2740-2744` from each dispatch's handoff `summary` string) is
  the exact same source the on-screen why-account paragraph already draws from
  (`orchestrate-batch-results-template.md` lines 40-41). Reusing it for the recap's "why" clause
  violates neither D2 (no second prose field — this is the same source, read a second way, not a
  new field) nor the Context Flatness Constraint (no artifact read is added).
- A direct, on-point mechanical-bound precedent already exists in this codebase:
  `scripts/validate-state.sh:1271` enforces `($b.description // "") | length) > 100` as a
  character-count refusal on the roadmap `description` field. `conclusion-stage.md`'s own D3
  cites this exact precedent as the reason a *character*-count check is feasible once a string is
  durably persisted and read back through one chokepoint — which is precisely task 774's own
  argument for why the recap text (unlike the why-account paragraph D3 covers) can finally be
  checked. The live task record's own title line, however, says "checked **word** bound," not
  character bound — both are mechanically trivial in bash (`wc -w`/`wc -m` against the `$text`
  variable `cmd_write()` already captures via `text="$(cat)"`), so this is a naming/precision
  question for the plan phase to settle explicitly, not a blocker.
- The non-fatal caller contract already in place (Step 6: "This call is non-fatal: a failure
  warns on stderr and the step proceeds... unchanged") is the simplest coherent fit for a
  "warn-and-refuse-to-store" posture: an over-bound `--write` call exiting non-zero needs no new
  caller-side logic at all — the conclusion stage already treats any `--write` failure this way.
  The alternative ("warn-and-store-anyway") requires no caller change either, but leaves an
  over-bound string durably persisted, defeating the point of a *mechanically enforced* bound.
  Both options and their tradeoffs are recorded below for the plan phase to settle.

## Context & Scope

Researched: the current Step 6 composition instruction and its three "standing disposition"
footnotes (D2-D5) in `context/contracts/conclusion-stage.md`; the `--write`/speak-mode
implementation and existing exit-code contract in `orchestrate-recap.sh`; the data available at
each of the two composition sites (`--write`-time prose composed by the orchestrate lead,
vs. the speak-mode mechanical recompose fallback); the existing regression suite's structure;
and the one directly relevant mechanical-bound precedent elsewhere in the codebase. Scope was
held to the question "what must the implementation respect, and what decisions does it still
need to make" — no design decision binding on the plan phase was made here beyond what the task
description itself already settled (three elements; mechanical check at `--write`; no new write
site; no artifact read; D2 untouched).

## Findings

### Codebase Patterns

- **Step 6's current composition instruction** (`conclusion-stage.md` lines 632-639): "Keep it
  short, plainly worded, and pleasant read aloud: name what landed, what failed if anything, and
  the single most useful next action." Confirms gap 1 and gap 2 verbatim — two elements named
  (landed, failed/next), no "why," no bound, no forbidden-moves list, no omission-over-negation
  instruction.
- **D2, D3, D5 standing dispositions** (lines 591-621) are the three guardrails this task must
  respect without reopening: D2 forbids a second durable why-account prose field (the recap's
  why must reuse `task_summaries`, not a new field); D3's refusal to mechanically check the
  on-screen why-account paragraph turns on that paragraph never being persisted — the task
  description's own framing ("the recap text IS durably persisted... and already passes through
  exactly one chokepoint") is the correct, narrow distinguishing argument and should be stated
  inline in whatever edit lands, exactly as the task description instructs, so a future reader
  does not read D3 as a blanket ban; D5 confirms the write/speak wiring itself is untouched —
  only composition-contract prose, the bound check, and fallback prose are in scope.
- **`task_summaries` write site** (`orchestrate-cycle-postflight.sh:2731-2744`): upserts
  `mt_state_file.task_summaries[$task_number] = $dispatch_summary` unconditionally on every
  dispatch with a non-empty handoff `summary`, overwrite semantics (latest dispatch per task
  wins). This is the one and only "why" source the Context Flatness Constraint permits reading
  at Move 4/5, and it is already read once, at Move 4's render-and-stage step
  (`skill-orchestrate/SKILL.md` line 410-411), to build the on-screen why-account paragraph. The
  recap's own why-clause composition at Step 6 can reuse this already-in-hand data (the
  why-account paragraph itself, or a re-rendering of the same `task_summaries` map) without any
  new read.
- **The two composition sites are asymmetric in what data they can see**:
  - `--write` time (primary path): the orchestrate lead composes prose with the full
    `mt_state_file` in hand (`task_summaries`, `completed_tasks`, `failed_tasks`,
    `current_statuses`), i.e. everything the why-account paragraph has. A genuine three-element
    (accomplished/why/next) recap is fully achievable here.
  - Speak-mode recompose fallback (`recap_text_from_multi_meta()`, lines 160-177): reads only
    `.return-meta-multi-{session_id}.json`, whose schema
    (`skill-orchestrate/SKILL.md` lines 417-422) is `status`, `session_id`, `metadata` with
    `tasks_completed`, `tasks_failed`, two deferred arrays, `forward_progress_violated`,
    `defer_ledger`, `idle_overlap_ledger`, `detected_defects`,
    `verify_deploy_baseline_notices`, `batch_gate`, `cycles_used` — **no `task_summaries` key
    anywhere in this schema**. This fallback fires only when no `.recap-*.json` file exists for
    the session (a `--write` call never ran, or failed and produced no file) — i.e., exactly the
    case a refusal posture (see Risks below) would produce. This path cannot compose a "why"
    clause without a scope-expanding change (widening the multi-meta schema or adding a second
    read), which the task's Binding Constraints forbid. It can still be word-trimmed and
    de-robotified (dropping "task or tasks", not restating `${status}` verbatim, ending on a
    next-action-shaped sentence instead of "check the written report") — this satisfies the
    task's own second disjunct ("or must say plainly that a mechanically recomposed recap cannot
    carry a why") rather than claiming three-element parity it cannot deliver.
- **Existing mechanical character-bound precedent**: `scripts/validate-state.sh:1235-1271`
  checks `roadmap_milestones[].description` (and a `batch.description` sibling) against a
  100-character cap via plain jq `length` arithmetic, refusing (adding a finding to a report,
  not silently passing) when over. `conclusion-stage.md`'s D3 explicitly names this as "the only
  mechanical prose-length precedent in this system" and the reason it was checkable (durable
  persistence + a read-back site) — which is exactly the structural argument task 774's own
  "ENFORCEMENT DECISION" section already applies to the recap text. No other prose-length
  mechanical check exists elsewhere in the source store (`grep` for "mechanically enforce" /
  "mechanically check" across `context/` and `scripts/` turns up only rhetorical references to
  this same precedent, not a second implementation to model from).
- **`cmd_write()`'s existing shape** (`orchestrate-recap.sh:111-149`): already captures the full
  stdin text into a single `text` shell variable (`text="$(cat)"`) before the empty-stdin
  refusal check and before the `jq -n` write. A bound check (word-count via `wc -w <<<`, or
  character-count via `${#text}`) slots in as one more guard clause in the same place, with the
  same `exit 1`-and-stderr-message shape the empty-stdin refusal already uses two lines above it
  — no structural change to the function, no new control flow needed beyond one more `if`.
- **Existing exit-code contract** (script header, lines 46-49): `0` = ran to completion (every
  speak-mode branch); `1` = `--write` usage error or empty-stdin refusal; `2` = unrecognized
  arguments. An over-bound refusal fits naturally into the existing `1` bucket (another
  `--write`-mode refusal) or could be split into its own code for test/caller distinguishability
  — behaviorally identical either way under the non-fatal caller contract, since the caller
  treats any nonzero `--write` exit the same way regardless of which specific code fired.
- **Allowed-tool surface already correct**: `postflight-tool-restrictions.md` line 175 already
  names `orchestrate-recap.sh`'s `--write` form in the Move 5 Allowed Bash row with no
  caveat on exit status, so a refusal-capable `--write` needs no new entry there — only an
  update if the posture decision changes the *caller's* described contract (e.g., if a new
  retry/truncate step were added at the call site, which the task's Binding Constraints do not
  ask for).
- **Regression suite's existing shape** (`scripts/tests/test-orchestrate-recap.sh`): nine cases,
  isolated-sandbox-per-case, already exercising write round-trip (Case 1), speak-with-file
  (Case 2), recompose (Case 3), generic fallback (Case 4), malformed input (Case 5), and three
  TTS-environment branches (Cases 6, 7, 9) plus a quoting round-trip (Case 8). The harness
  (`build_sandbox`, `run_recap`) already supports piping arbitrary stdin text into `--write` and
  reading its exit code and stderr — an at-bound-pass case and an over-bound-refusal case both
  fit this existing harness with no new infrastructure.
- **Companion surfaces also in `file_scope`**: `commands/recap.md` (Behavior steps 1-2) and
  `skills/skill-recap/SKILL.md` both restate the current two-element framing ("what landed, what
  failed if anything, and the single most useful next action") in their own prose — both need
  the same three-element update as `conclusion-stage.md` Step 6 to stay consistent, since they
  describe the same recap text to a human reader.
- **Backlog reconciliation re-verified**: the task description's claim that archived task 644
  "settled no three-element contract and no length bound" is confirmed by 644's own summary
  Decisions section — it states explicitly "The orchestrate lead composes the recap prose at
  Step 6... the script only stores and plays," with no bound or element-count language anywhere
  in that record. Task 774 is additive to 644's mechanism, not a reversal.

### External Resources

- None consulted. This is a closed, source-store-internal composition/validation question with
  no external API, library, or third-party documentation surface — codebase exploration was
  sufficient and WebSearch/WebFetch were not needed.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/core/index-entries.json` carries per-file line counts regenerated by
  `scripts/generate-context-line-counts.sh`, invoked as part of `deploy-headless.sh`'s redeploy
  sequence (confirmed by task 644's own summary, which lists this file's line-count entries as
  regenerated at its Phase 5 redeploy). Every file this task's `file_scope` names
  (`conclusion-stage.md`, `orchestrate-recap.sh`, `test-orchestrate-recap.sh`, `commands/recap.md`,
  `skills/skill-recap/SKILL.md`, `postflight-tool-restrictions.md`) will change line count once
  edited, so this surface goes stale and must be regenerated by the task's own required redeploy
  verification step — no hand-authored region of it survives regeneration; it is a pure
  mechanical derivative with no manual edit needed or permitted.
- `agent-system/extensions/core/manifest.json` already registers
  `tests/test-orchestrate-recap.sh` (line 480) and `scripts/tests/suite-classification.data`
  already classifies it (`unit`, line 185) — neither needs a new entry since this task adds test
  *cases* to an existing, already-registered file rather than a new file. No other manifest-level
  registration is implicated.
- No other generated/derived surface was identified as coupled to this task's edits.
  `.claude-extensions.json`'s `coupled_generated_surfaces` declares nothing for this repository
  (query returned `none`), consistent with a fail-open advisory consult finding no declared
  baseline here.

## Recommendations

- **Reuse `task_summaries` for the recap's why-clause, not a new field.** Compose the recap's
  "why" element from the same per-task summary strings the why-account paragraph already draws
  from (D2-compliant, no new read). A one-or-two-clause rendering mirroring the why-account's own
  D4 degrade-beyond-5 shape is a reasonable starting point for the plan phase, though the recap's
  bound and the why-account's bound need not be identical, since the recap also carries
  "accomplished" and "next" in the same breath.
- **State the D3-distinction explicitly in the edited text**, exactly as the task description
  instructs: the why-account paragraph is unchecked because it is never persisted; the recap text
  is checkable because it durably persists to `.recap-*.json` and passes through exactly one
  chokepoint (`--write`). Put this sentence inline near wherever the new bound check is described
  (contract and/or script), so a future reader does not misread D3 as a blanket prohibition this
  task violates.
- **Settle word-count vs. character-count explicitly** — the task's own description frames the
  enforcement question generically ("a bound on the recap text"), but the live task-record title
  says "checked word bound." Recommend following the title's own word-count framing (`wc -w`
  against the captured `$text`) both because it is the more natural unit for "wasting no words"
  and because it is what the task's own title already commits to; a character-count twin
  (mirroring the `validate-state.sh` precedent exactly) is the fallback if the plan phase finds
  word-counting multi-line prose awkward in practice. This is a plan-phase decision, not
  rederived here.
- **Prefer "warn-and-refuse-to-store" as the failure posture**, for three reasons: (a) it needs
  zero new caller-side logic — Step 6's non-fatal contract already warns-and-proceeds on any
  `--write` failure; (b) it keeps `specs/.orchestration/.recap-*.json` free of exactly the
  over-length text the mechanical bound exists to prevent, which "warn-and-store-anyway" would
  not; (c) because this same task is also distilling the speak-mode fallback sentences (gap 3),
  the fallback a refusal falls through to on the next `/recap` call will itself be short — a
  refusal no longer means "the user hears something worse," the way it would have before this
  task's own fallback-distillation half. Record this reasoning in whichever file documents the
  posture decision, since gap 4 explicitly asks for it to be "settled and recorded," not merely
  implemented silently.
- **Annotate the speak-mode recompose fallback honestly rather than papering over it.** Given the
  `.return-meta-multi-*.json` schema structurally lacks `task_summaries` (confirmed above), the
  fallback sentences in `recap_text_from_multi_meta()` should be distilled for brevity and
  de-roboticized (no "task or tasks," no verbatim status echo, end on an action rather than "check
  the written report") but should not claim a "why" clause they cannot support — a short
  code comment or doc sentence stating this limitation explicitly discharges the task's own
  second disjunct for gap 3.
- **Extend the existing test file in place**, following its established per-case
  `build_sandbox`/`run_recap` idiom: one case piping an at-or-under-bound string through
  `--write` (expect exit 0, file written, text preserved) and one piping an over-bound string
  (expect the refusal exit code and stderr message, and — if "warn-and-refuse-to-store" is
  chosen — no `.recap-*.json` file written for that session). No new harness infrastructure is
  needed.
- **Update `commands/recap.md` and `skills/skill-recap/SKILL.md`'s own prose** to the same
  three-element framing as the contract, since both currently restate the pre-existing two-element
  description of what the spoken text contains.

## Decisions

- No binding design decision was made in this research pass beyond re-confirming the task
  description's own already-settled scope (three elements; mechanical check at the `--write`
  chokepoint only; no new write site; `task_summaries` as the sole why-source; D2/D5 untouched).
  The word-vs-character bound unit and the exact numeric bound and failure-posture choice are
  left for the plan phase, per the task's own "ACCEPTANCE SHAPE (for the plan phase to sharpen)"
  framing — this report provides the grounding (existing precedent, data availability, caller
  contract) rather than pre-deciding them.
- Confirmed: no artifact read needs to be added anywhere in this change (the why-source already
  exists on `mt_state_file.task_summaries`), discharging the Context Flatness Constraint
  obligation named in the task's Binding Constraints before any implementation begins.

## Risks & Mitigations

- **Risk**: a refusal posture ("warn-and-refuse-to-store") means a too-long recap silently
  degrades to the (even after distillation) less-informative speak-mode fallback, with only a
  stderr warning the user is unlikely to see live (the orchestrate lead runs non-interactively at
  Step 6). **Mitigation**: record the refusal as an `issue-record.sh` win/issue entry if it fires
  during this task's own implementation testing, and consider (as a plan-phase option, not
  mandated here) having the lead log the stderr warning into the written on-screen report's
  `### Needs Attention` section if that section's own gating conditions are judged to already
  cover it — out of this research's scope to decide, flagged for the plan phase to weigh.
- **Risk**: a numeric word/character bound chosen too tightly could force the orchestrate lead to
  drop the "why" element under pressure to fit "accomplished" and "next" in the same budget,
  reintroducing gap 1 in spirit even after the prose contract is rewritten. **Mitigation**: size
  the bound generously enough to fit three short clauses (existing fallback sentences run
  ~150-170 characters per the script's current source; a bound in the same order of magnitude or
  somewhat larger, stated as a concrete number by the plan phase, should comfortably fit three
  short clauses without inviting padding).
- **Risk**: editing `commands/recap.md`/`skill-recap/SKILL.md` prose without also touching
  `conclusion-stage.md` (or vice versa) leaves the three files describing the same recap
  inconsistently. **Mitigation**: treat all three as one edit set in the plan, exactly as their
  shared presence in the task's own declared `file_scope` already implies.

## Context Extension Recommendations

- None. This is a meta/core-agent-system task operating entirely within existing, well-documented
  contract and script files; no project-context gap was surfaced by this research that would
  benefit a future task.

## Appendix

- Search/read queries used: `grep -n "Step 6\|D1\|D2\|D3\|D4\|D5\|recap"` against
  `conclusion-stage.md`; `grep -rn "task_summaries"` across `scripts/*.sh` and `scripts/lib/*.sh`;
  `grep -n "100\|length\|char"` and `grep -n "description.*100"` against `validate-state.sh`;
  `grep -rln "mechanically enforce\|mechanically check"` across `context/` and `scripts/`;
  `grep -rn "return-meta-multi"` across `scripts/*.sh`; direct `Read` of
  `orchestrate-recap.sh`, `conclusion-stage.md` (lines 540-650),
  `orchestrate-batch-results-template.md`, `test-orchestrate-recap.sh`,
  `orchestrate-cycle-postflight.sh` (lines 2700-2760), `skill-orchestrate/SKILL.md` (lines
  395-435), `commands/recap.md`, 644's archived summary, and the live `specs/state.json` task-774
  record.
- No WebSearch/WebFetch calls were made (purely internal, closed-codebase question).
