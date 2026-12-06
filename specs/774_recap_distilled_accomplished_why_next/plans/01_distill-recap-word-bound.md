# Implementation Plan: Task #774

- **Task**: 774 - Distill the orchestration recap to accomplished, why, and next under a checked word bound
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/774_recap_distilled_accomplished_why_next/reports/01_recap-distillation-contract.md
- **Artifacts**: plans/01_distill-recap-word-bound.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The spoken recap written at `/orchestrate`'s conclusion stage (Move 5 Step 6) is asked today for
two elements under a tone hint, and its mechanical fallback sentences are wordy and shapeless.
This plan rewrites that composition instruction as a three-element distillation contract
(accomplished, why, next) with an explicit bound and a forbidden-moves list, enforces the bound
mechanically at `orchestrate-recap.sh --write` — the one chokepoint the recap text durably passes
through — and distills the script's fallback prose on the same contract while annotating honestly
the one branch that cannot carry a "why". Done means: the contract states three elements plus a
bound plus forbidden moves; `--write` refuses an over-bound text with a settled, documented
posture; the fallback sentences are distilled; the regression suite covers both the at-bound pass
and the over-bound refusal; nothing was written under `.claude/**`; no artifact read and no new
recap write site were added.

### Research Integration

The research report (`reports/01_recap-distillation-contract.md`) is integrated throughout. Three
of its findings are load-bearing and were independently re-measured at plan time (see
`## Premise Re-Validation` below):

- The why-source already exists and needs no new plumbing: `mt_state_file.task_summaries`, the
  same map the on-screen why-account paragraph already draws from. Reusing it satisfies
  disposition D2 (no second durable prose field) and the Context Flatness Constraint (no artifact
  read added) simultaneously.
- `.return-meta-multi-{session_id}.json` — the only input the speak-mode recompose fallback reads
  — carries no `task_summaries` key anywhere in its schema. That branch is therefore
  *structurally* incapable of a "why" clause, and the honest-annotation disjunct the task
  description already offers is the only one available for it without widening scope.
- The one mechanical prose-length precedent in this system is `validate-state.sh`'s 100-character
  cap on the roadmap `description` field — the same precedent disposition D3 itself cites as the
  reason a check becomes feasible once a string is durably persisted and read back through one
  chokepoint. That is exactly the recap text's situation, and exactly why checking it is not a
  reversal of D3.

Two of the report's own claims needed correction at plan time, and the corrections are carried
into the phases below rather than the report's versions:

- The report states that `commands/recap.md` **and** `skills/skill-recap/SKILL.md` both restate
  the two-element framing. Only `commands/recap.md` does. `skills/skill-recap/SKILL.md` carries no
  element-count framing at all and is an expected no-op.
- The report does not flag that `scripts/tests/test-orchestrate-recap.sh` resolves its subject in
  `deploy-tree-first` mode, nor that its existing Case 3 asserts the literal status word
  `partial`. Both facts materially shape the phase decomposition below (see decisions D-E and
  D-G).

### Prior Plan Reference

No prior plan. This is the task's first planning round (`artifact_number: 1`).

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` was
set, so the roadmap was not consulted and no roadmap phases are added.

## Premise Re-Validation

Every trigger-class line the dispatch extracted was re-checked against the live source store at
the starting commit. Results, stated explicitly even where they only confirm the description:

| Claim from the description | Verdict at plan time |
|---|---|
| Edit target is `agent-system/extensions/core/` (resolved from `.claude-extensions.json`'s `.extensions.core.source_dir`) | **CONFIRMED.** Resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| `file_scope` declares `__WHOLE_TREE__` alongside six real source paths | **CONFIRMED.** `specs/state.json`'s task-774 record carries exactly six real paths plus the sentinel. |
| Gap 1: Step 6's instruction names what landed / what failed / the next action, never a why | **CONFIRMED verbatim** at `context/contracts/conclusion-stage.md`: "Keep it short, plainly worded, and pleasant read aloud: name what landed, what failed if anything, and the single most useful next action." |
| Gap 2: no bound, no forbidden-moves list, no omission-over-negation instruction | **CONFIRMED.** The quoted sentence above is the whole of the tone guidance; the surrounding paragraph forbids only tables, path strings, session ids, and command-line flags. |
| Gap 3: the exact fallback sentences and `GENERIC_SENTENCE` | **CONFIRMED verbatim** in `recap_text_from_multi_meta()` and at the `GENERIC_SENTENCE` assignment. |
| Gap 4: `--write`'s caller contract is non-fatal by design | **CONFIRMED** in both places named: the script header's BINDING CONSTRAINT paragraph and Step 6's body ("This call is non-fatal: a failure warns on stderr and the step proceeds to the marker deletion below unchanged"). |
| D3 refused a check on the on-screen why-account because that paragraph is never persisted | **CONFIRMED verbatim.** D3's text turns on exactly that distinction, which is why this task's check is additive to D3 rather than a reversal of it. |
| The recap text is durably persisted as the `text` field of `specs/.orchestration/.recap-*.json` and passes through exactly one chokepoint | **CONFIRMED.** `cmd_write()` captures stdin into a single `text` variable and is the sole writer of that field. |
| `postflight-tool-restrictions.md` already names `--write` in the Move 5 Allowed Bash row | **CONFIRMED**, with no exit-status caveat in the row's text. |
| The regression suite covers write round-trip, speak-with-file, recompose, generic fallback, malformed input | **CONFIRMED.** Nine cases; all five named behaviours present. |
| Archived task 644 built the mechanism and settled no three-element contract or bound | **CONFIRMED** against 644's own summary. This task is additive, not a reversal. |

## Recorded Baselines

Measured at plan time against the task's starting commit
`0762bfaf826f41afe6dc6b57bc20bf804ba8799e`. These are this plan's fixed comparison points; the
implementer compares against the numbers below rather than against a figure discovered mid-phase.

| Gate / check | Baseline at starting commit |
|---|---|
| Gate 3 — doc-lint (`check-extension-docs.sh`) | **FAIL, exactly 1 issue**: Rule R, `index-entries.json` entry `formats/plan-format.md` line_count mismatch (declared 1541, actual 1547). The `STRICT_CORE_DEPLOY` sub-check PASSES. |
| Gate 4 — task-reference lint (`check-task-references.sh`) | **PASS, 0 findings.** |
| Gate 5 — manifest category parity + content-hash equality (`verify.lua`) | **FAIL, exactly 1 finding**: `core: Content differs from source: context/formats/plan-format.md`. |
| Gate 13 — whole-tree orphan detection | **PASS.** |
| `verify-deploy.sh --only-gate 3,4,5,13` aggregate | **FAIL — 2 of 5 checks failed.** |
| `generate-context-line-counts.sh --check` (deployed copy) | **exit 1**: 604 entries, 603 exact, **exactly 1 numeric mismatch** (`formats/plan-format.md`). |
| `test-orchestrate-recap.sh` standalone | **exit 0 — 9 passed, 0 failed.** GREEN. |

Both pre-existing gate failures trace to one root cause: `context/formats/plan-format.md` was
edited in the source store and never redeployed, leaving its content hash and its `line_count`
entry both stale. `plan-format.md` and `index-entries.json` are both committed-clean in the
working tree, so this is pre-existing repository state, not a concurrent sibling's in-flight
edit. Phase 4's redeploy is expected to clear both as a side effect, since `deploy-headless.sh`
runs `generate-context-line-counts.sh --write` before every deploy.

## Goals & Non-Goals

**Goals**:

- Step 6's composition instruction states three elements (accomplished, why, next), one explicit
  bound, a forbidden-moves list, and omission-over-negation.
- `orchestrate-recap.sh --write` mechanically enforces that bound, with a settled failure posture
  documented in both the script and the contract.
- The script's mechanical fallback sentences are distilled on the same contract, with the one
  branch that cannot carry a "why" annotated honestly rather than papered over.
- The regression suite covers the bound at both edges: an at-bound pass and an over-bound refusal.
- The D3 distinction is stated inline where the check lands, so D3 is not later read as
  forbidding it.

**Non-Goals**:

- A recap write site for non-orchestrate sessions. Settled out of scope by the operator at the
  clarification gate; not to be reintroduced.
- A staleness guard on the speak path. Same.
- Any change to the recap mechanism's wiring (disposition D5): `--write` still runs at Step 6 on
  every invocation and `/recap` still plays it.
- A second durable why-account prose field (disposition D2).
- Any artifact read (`reports/`, `plans/`, `summaries/`, `handoffs/`) at the conclusion stage.
- Widening `.return-meta-multi-*.json`'s schema to carry `task_summaries` so the fallback could
  compose a why. Considered and rejected as scope expansion; the honest annotation is used instead.
- Any write under `.claude/**`. Every edit lands in the source store.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy test run exercises the stale deployed script instead of the Phase 1/2 source-store edit, passing vacuously | H | H | Every pre-redeploy suite invocation in this plan carries `CORE_TEST_SUBJECT_MODE=source-store` (decision D-E). The suite resolves through `common_test_resolve_subject` in `deploy-tree-first` mode, which honors that variable. |
| Distilling the fallback breaks the existing Case 3, which asserts the literal status word `partial` | M | H (certain) | The distillation and Case 3's update are placed in the SAME phase (Phase 2), so no phase boundary carries an expected-red state (decision D-G). |
| A bound chosen too tightly forces the lead to drop the "why" to fit the other two elements, reinstating gap 1 in spirit | M | M | 60 words, sized against a measured worked example (decision D-A): a realistic four-task three-element recap runs ~33 words, a five-task-with-failure variant ~45. |
| An over-bound refusal silently degrades `/recap` to the fallback, with only a stderr warning the non-interactive lead will not see | M | L | Accepted deliberately, and materially cheaper after this same task's own fallback distillation: the text a refusal falls through to is now short and shaped. Recorded as decision D-B with its reasoning, per gap 4's demand that the posture be settled AND recorded. |
| Concurrent siblings (770, 771, 772) share this working tree and all declare `__WHOLE_TREE__` | M | H | Re-read every file immediately before editing; stage only this task's own hunks, never a directory or glob add; never run `git-snapshot.sh` in its reverting default mode; use `generate-context-line-counts.sh --write --only` so the narrowed write cannot sweep a sibling's drift into this task's commit. |
| `generate-context-line-counts.sh --check` is never narrowable, so Phase 3 cannot assert a clean whole-corpus pass | L | H (certain) | Phase 3's criterion is baseline-relative against the recorded 1-mismatch baseline, not absolute. |

## Decisions

- **D-A — The bound is 60 words, counted with `wc -w`.** The unit follows the task record's own
  title ("checked **word** bound") and is the natural unit for "wasting no words"; the
  `validate-state.sh` precedent's character form remains available as a fallback if word-counting
  multi-line prose proves awkward in practice. The number is sized against measurement, not
  taste: the existing no-failure fallback sentence is 29 words, a realistic four-task
  three-element recap composes in ~33 words, and a five-task-with-failure variant in ~45 — so 60
  leaves genuine headroom for all three elements while still forbidding rambling. Implement as
  `word_count="$(printf '%s' "$text" | wc -w | tr -d '[:space:]')"`, which avoids the here-string
  form's trailing-newline surprise.
- **D-B — The failure posture is warn-and-refuse-to-store, on a new exit code 3.** Three grounds,
  recorded here because gap 4 asks for the posture to be settled AND recorded: (a) it needs zero
  caller-side change — Step 6's existing contract already warns on stderr and proceeds on any
  non-zero `--write` exit; (b) it keeps `specs/.orchestration/.recap-*.json` free of exactly the
  over-length text the bound exists to exclude, which warn-and-store-anyway would not; (c) the
  text a refusal falls through to is itself distilled by this same task, so a refusal no longer
  trades a long recap for a worse one. A new code 3 (rather than overloading the existing 1) is
  chosen so the regression suite and any future caller can distinguish a bound refusal from a
  usage error; behaviourally the caller treats every non-zero exit alike, so the new code changes
  nothing about the caller contract.
- **D-C — The "why" is composed from `mt_state_file.task_summaries`.** The same source the
  on-screen why-account already reads, read a second way — not a second persisted field (D2 holds)
  and not a new read (the Context Flatness Constraint holds).
- **D-D — The speak-mode recompose fallback is distilled but annotated, not given a why.**
  `.return-meta-multi-*.json` carries no `task_summaries` key, so that branch cannot compose a why
  without widening the schema. It gets shorter, de-robotified prose (no "task or tasks", no
  verbatim status echo, closing on an action rather than on "check the written report") plus an
  explicit statement — in the function's own comment and in the contract — that a mechanically
  recomposed recap carries no why by construction. This takes the second disjunct the task
  description already offers for gap 3.
- **D-E — Pre-redeploy test runs use `CORE_TEST_SUBJECT_MODE=source-store`.** The suite resolves
  its subject through `common_test_resolve_subject` with `deploy-tree-first` mode, which consults
  that variable; without it, Phases 1-3 would verify the stale deployed copy. This is permitted
  mechanism (ii) of plan-format.md's True-read obligation ("sourcing or invoking the source store's
  own edited copy directly, `source-store` mode, never `deployed`").
- **D-F — `index-entries.json` is reconciled in Phase 3 via the DEPLOYED script, narrowed with
  `--write --only`.** The source-store copy refuses to run (it requires a deployed `scripts/`
  tree); the deployed copy writes to the source store, which is what is wanted, and needs no
  redeploy of this task's own edits to do so. `--only` is used rather than a bare `--write` so the
  narrowed write cannot sweep the pre-existing `plan-format.md` correction — or a sibling's drift —
  into this task's commit.
- **D-G — The bound check and the fallback distillation are separate phases, each paired with its
  own test coverage.** Distilling the fallback necessarily breaks the existing Case 3 (which
  asserts the literal word `partial`), so splitting script-work from test-work along file lines
  would leave a phase boundary in a committed red state, which the Commit-Per-Green-Substep
  Mandate forbids. Splitting along *behaviour* lines instead — bound check plus its cases, then
  fallback distillation plus its case update — leaves every phase green at its own boundary with
  no `atomic-batch` declaration needed.
- **D-H — `postflight-tool-restrictions.md` is expected to need no edit.** Its Move 5 Allowed Bash
  row names `orchestrate-recap.sh`'s `--write` form with no exit-status caveat, and D-B leaves the
  caller contract unchanged, so the row stays accurate. The dispatch's instruction ("if not, leave
  it untouched") is honored by checking and recording, not by editing pre-emptively.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel. Phase 4 is this plan's final phase: it is
the highest-numbered phase, a terminal node of the dependency graph, and depends transitively on
every other phase.

---

### Phase 1: Mechanically Checked Word Bound at the `--write` Chokepoint [COMPLETED]

**Goal**: `orchestrate-recap.sh --write` refuses a recap text over 60 words with a loud,
distinguishable, non-zero exit and writes no file, and the regression suite pins both edges of
that bound.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-recap.sh` immediately before
      editing (concurrent siblings share this tree). *(completed)*
- [x] Add a `RECAP_WORD_BOUND=60` constant near `GENERIC_SENTENCE`, so the number has exactly one
      home in the script. *(completed)*
- [x] In `cmd_write()`, directly after the existing empty-stdin refusal, add the bound guard:
      count with `word_count="$(printf '%s' "$text" | wc -w | tr -d '[:space:]')"`, and when it
      exceeds `RECAP_WORD_BOUND`, emit a stderr refusal naming the actual count and the bound and
      `exit 3`. The guard precedes the `runtime_recap_path`/`mkdir -p`/`jq -n`/`mv` sequence, so a
      refusal writes no file and creates no directory. *(completed)*
- [x] Add the exit code to the header's `Exit codes:` block:
      `3 - --write refused: the recap text exceeds the word bound`. *(completed)*
- [x] Record the D3 distinction inline, as a comment on the new guard: the on-screen why-account
      paragraph is prose-enforced because it is composed fresh at Move 4 and never persisted,
      whereas this text IS durably persisted as the `text` field of
      `specs/.orchestration/.recap-*.json` and passes through this one chokepoint — so checking it
      is additive to disposition D3, not a reversal of it. *(completed)*
- [x] Update `usage()`'s `--write mode:` paragraph to state the bound and the refusal, keeping its
      existing non-fatal caller-contract sentence intact. *(completed)*
- [x] Re-read `agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh`, then append
      two cases in the established `build_sandbox`/`run_recap` idiom: one piping a text at exactly
      60 words (expect exit 0, the recap file present, `.text` byte-identical to stdin), one
      piping a text over 60 words (expect exit 3, a non-empty stderr refusal, and **no**
      `.recap-*.json` written for that session). *(completed: suite now 11 passed, 0 failed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds exactly two test cases (bringing the suite from 9 to 11) and
one new exit code, and edits exactly the two declared files. Confirm by running the suite and
reading its `Results:` line, and by `grep -c` on the suite's `Case ` markers; if the at-bound case
turns out to need a companion just-over-bound-by-one case to pin the boundary unambiguously, add
it and say so rather than leaving the boundary untested.

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-recap.sh agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh`
covers this edit — the selector, run once over both declared paths, returns the single suite
`test-orchestrate-recap.sh`, which is the dedicated regression suite for the only file whose
behaviour changes.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-recap.sh` - add `RECAP_WORD_BOUND`, the `cmd_write()` bound guard with its D3-distinction comment, the exit-code 3 header entry, and the `usage()` update
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh` - append the at-bound pass case and the over-bound refusal case

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh`
  exits 0 with `Results: 11 passed, 0 failed`. The environment variable is mandatory, not
  optional: without it the suite resolves the stale deployed `.claude/scripts/orchestrate-recap.sh`
  and the two new cases cannot exercise the guard at all (decision D-E).
- The suite's `[SUBJECT]` lines name the `agent-system/extensions/core/scripts/...` paths, not
  `.claude/scripts/...` — this is the positive confirmation that the true-read mechanism engaged.
- `bash -n agent-system/extensions/core/scripts/orchestrate-recap.sh` parses cleanly, and
  `shellcheck` reports no new finding relative to the file's pre-edit output.
- Gates 3, 5, and 13 (the deployed-vs-source drift gates, identified from
  `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are
  **deferred by name to Phase 4**, this plan's redeploy phase. Committing a correct-but-undeployed
  source-store edit turns them red by construction, so no clean pass on them is asserted here.
  Their recorded starting-commit baselines are in `## Recorded Baselines` above.

---

### Phase 2: Distill the Mechanical Fallback Prose [COMPLETED]

**Goal**: the speak-mode recompose sentences and `GENERIC_SENTENCE` are short and shaped on the
same contract, the branch that cannot carry a "why" says so plainly, and the existing Case 3 is
updated to assert the new shape instead of the status word it no longer echoes.

**Tasks**:

- [x] Re-read both declared files immediately before editing. *(completed)*
- [x] Rewrite `recap_text_from_multi_meta()`'s two sentences: drop the `"${N} task or tasks"`
      construction, stop restating `${status}` verbatim, and close on a named next action rather
      than on "Check the written report for the next recommended step". Keep the existing
      `failed_n = 0` / non-zero branch split and the existing jq key guard untouched. *(completed:
      no-failure branch is "Completed N tasks, no failures. Run /orchestrate again to continue."
      (10 words); failure branch is "Completed N tasks, M failed. Review the failures, then run
      /orchestrate again." (12 words); `$status` is no longer read at all)*
- [x] Shorten `GENERIC_SENTENCE` on the same contract. *(completed: "No recap is available yet.",
      5 words, down from 9)*
- [x] Add a function-header comment stating plainly that this branch reads only
      `.return-meta-multi-*.json`, whose schema carries no `task_summaries` key, and therefore
      **cannot** carry a "why" clause — a mechanically recomposed recap is accomplished-and-next
      only, by construction, not by oversight (decision D-D). *(completed)*
- [x] Update Case 3's assertion. It currently requires the literal substring `partial`, which the
      distilled text no longer contains; re-point it at the new shape (for example, that the text
      is non-empty, mentions the completed and failed counts, and does **not** contain the raw
      status token). Update the case's own description string to match what it now asserts.
      *(completed: asserts presence of "2" and "1" (the fixture's completed/failed counts) and
      absence of "partial")*
- [x] Re-check Cases 4 and 5, which assert only non-emptiness and exit 0 on the generic sentence —
      expected to pass unchanged; if either in fact asserts on the old wording, update it the same
      way and note it. *(completed: confirmed via grep both assert only non-emptiness/exit 0; no
      edit needed, matching the plan's own expectation)*

**Timing**: 40 minutes

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: exactly one existing case (Case 3) asserts on wording this phase changes;
Cases 4 and 5 assert only non-emptiness and exit status. Confirm by `grep -n '=='` and
`grep -n '\*"'` across the suite's case bodies before editing, not by assumption — if a second
case turns out to assert on the old wording, update it and record the correction rather than
silently widening this phase.

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-recap.sh agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh`
covers this edit — the selector, run once over both declared paths, returns the single suite
`test-orchestrate-recap.sh`, and the changed prose is reachable only through that suite's
recompose and generic-fallback cases.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-recap.sh` - distill `recap_text_from_multi_meta()`'s two sentences and `GENERIC_SENTENCE`; add the no-why-by-construction header comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh` - re-point Case 3's assertion and description at the distilled shape

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh`
  exits 0 with `Results: 11 passed, 0 failed` — the same count Phase 1 reached, since this phase
  re-points a case rather than adding one. The environment variable is mandatory for the same
  reason as in Phase 1 (decision D-E).
- Each distilled sentence is itself at or under the 60-word bound when read aloud as a whole
  recap — verified by piping each branch's output through `wc -w`. A fallback that could not pass
  its own contract's bound would be incoherent.
- `bash -n` parses cleanly and `shellcheck` reports no new finding relative to Phase 1's output.
- Gates 3, 5, and 13 are **deferred by name to Phase 4**, for the same reason as in Phase 1.

---

### Phase 3: Three-Element Composition Contract and Companion Prose [COMPLETED]

**Goal**: Step 6's composition instruction states three elements, the bound, a forbidden-moves
list, and omission-over-negation; the posture decision and the D3 distinction are recorded in the
contract; the companion surfaces that describe the same recap text agree with it; and
`index-entries.json`'s `line_count` entries for the two indexed files this phase edits are
reconciled in this same phase.

**Tasks**:

- [x] Re-read `context/contracts/conclusion-stage.md` immediately before editing. *(completed)*
- [x] Replace Step 6's composition sentence ("Keep it short, plainly worded, and pleasant read
      aloud: name what landed, what failed if anything, and the single most useful next action.")
      with the distillation contract: **three elements** — what was accomplished, why it mattered,
      and the single most useful next action; an **explicit bound** of 60 words, stated as the
      number the script enforces; a **forbidden-moves list** (filler, hedging, narration,
      verbatim status restatement, negated empty elements); and **omission over negation** — an
      element with nothing to report is dropped, never negated ("with no failures", "nothing
      failed"). Keep the existing prohibition on tables, path strings, session ids, and
      command-line flags. *(completed)*
- [x] State in Step 6 that the "why" element is composed from `mt_state_file.task_summaries` —
      the same source R1(i)'s why-account already reads, read a second way — and that no artifact
      read and no new persisted field is involved, so dispositions D2 and the Context Flatness
      Constraint both hold (decision D-C). *(completed)*
- [x] Record the failure posture in Step 6 (decision D-B): `--write` refuses an over-bound text
      with exit 3 and stores nothing; the step's own non-fatal posture is unchanged, so the lead
      warns on stderr and proceeds to the marker deletion exactly as before. Note that a refusal
      therefore leaves `/recap` on the distilled mechanical fallback for that session. *(completed)*
- [x] Record the D3 distinction in the contract, adjacent to D3 itself so a future reader meets
      both together: D3's refusal turns on the why-account paragraph never being persisted; the
      recap text is durably persisted and passes through exactly one chokepoint, so a mechanical
      check on it is additive to D3, not a reversal. *(completed: added as a "D3 addendum"
      paragraph immediately following D3's own disposition paragraph)*
- [x] State in Step 6 that a mechanically recomposed recap (the speak-mode fallback) carries no
      "why" by construction, since its only input carries no `task_summaries` (decision D-D).
      *(completed)*
- [x] Update `commands/recap.md`'s Purpose line, which restates the two-element framing ("what
      landed, what failed if anything, and the single most useful next action"), to the
      three-element framing. Leave its Behavior list, Never Autonomous section, and Agent
      Restrictions untouched — none of them states an element count. *(completed)*
- [x] Check `skills/skill-recap/SKILL.md` for any element-count framing. As measured at plan time
      it carries none, so the expected outcome is **no edit**; if that measurement no longer holds
      when the phase runs, update the framing and record that the expectation moved. *(completed:
      confirmed no element-count framing; no edit, as expected)*
- [x] Check `context/standards/postflight-tool-restrictions.md`'s Move 5 Allowed Bash row. Per
      decision D-H the caller contract is unchanged, so the expected outcome is **no edit**; edit
      only if the row turns out to describe an exit-status expectation that decision D-B
      contradicts, and record the reason if so. *(completed: row names `--write` with no
      exit-status caveat and D-B keeps the caller contract non-fatal exactly as before; no edit,
      as expected)*
- [x] Reconcile the coupled generated surface in this same phase (decision D-F):
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/contracts/conclusion-stage.md,agent-system/extensions/core/context/standards/postflight-tool-restrictions.md`
      — the deployed copy (the source-store copy refuses to run outside a deployed `scripts/`
      tree), narrowed with `--only` so it cannot sweep the pre-existing `plan-format.md`
      correction or a sibling's drift into this task's commit. Drop
      `postflight-tool-restrictions.md` from the `--only` list if that file ended up unedited.
      *(completed: dropped postflight-tool-restrictions.md from the --only list since it was
      confirmed unedited; ran with only conclusion-stage.md named — its line_count entry moved
      from 650 to 678, and `git diff --stat` on index-entries.json shows exactly that one-line
      change)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: of the five paths declared below, two are expected no-ops
(`skills/skill-recap/SKILL.md` and `context/standards/postflight-tool-restrictions.md`), two are
expected edits (`context/contracts/conclusion-stage.md` and `commands/recap.md`), and one is
mechanically regenerated (`index-entries.json`). This corrects the research report, which claimed
`skill-recap/SKILL.md` restates the element framing; re-measured at plan time, it carries no
element-count framing at all. Confirm per file by grepping each for the two-element phrasing
before editing; `git status --porcelain` on the five paths afterwards should show exactly the
files actually changed. Every path stays declared whether or not it is edited — a declared no-op
is honest, a dropped declaration is not. The task list above is consistent with this hypothesis:
it instructs a *check* on the two expected no-ops, not an edit, and says what to do if the
expectation has moved by the time the phase runs.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/conclusion-stage.md agent-system/extensions/core/context/standards/postflight-tool-restrictions.md agent-system/extensions/core/commands/recap.md agent-system/extensions/core/skills/skill-recap/SKILL.md agent-system/extensions/core/index-entries.json`
covers this edit — the selector, run once over the whole declared set, returns a mixed output
(real suite basenames alongside the unmapped-path sentinel), so `verify-touched.sh` over that set
is named as the covering command rather than any hand-assembled suite subset.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - rewrite Step 6's composition instruction as the three-element contract; record the posture decision, the `task_summaries` why-source, the D3 distinction, and the fallback's no-why-by-construction limit. Exists as of plan time (650 lines); if Step 6's quoted sentence is no longer present when this phase runs, stop and report rather than inventing a replacement target
- `agent-system/extensions/core/commands/recap.md` - update the Purpose line's two-element framing to three elements. Exists as of plan time (51 lines)
- `agent-system/extensions/core/skills/skill-recap/SKILL.md` - check for element-count framing; expected no-op. Exists as of plan time (42 lines)
- `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` - check the Move 5 Allowed Bash row against decision D-B; expected no-op. Exists as of plan time (352 lines)
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the `line_count` entries for the two indexed context files above move with this phase's edits, and are regenerated in this same phase via the narrowed `--write --only` call

**Verification**:

- `context/contracts/conclusion-stage.md`'s Step 6 names all four required elements of the
  contract — three content elements, the numeric bound, the forbidden-moves list, and
  omission-over-negation — confirmed by reading the rewritten block, and the old two-element
  sentence no longer appears anywhere in the file.
- **Cross-surface number consistency**: the bound stated in `conclusion-stage.md` equals
  `RECAP_WORD_BOUND`'s value in `agent-system/extensions/core/scripts/orchestrate-recap.sh`, and
  the refusal exit code the contract documents equals the code the script's guard actually exits
  with. Confirmed by grepping both files, not by recollection. This cross-check is why this phase
  depends on Phase 1.
- `grep` confirms that `conclusion-stage.md` gained no `reports/`, `plans/`, `summaries/`, or
  `handoffs/` read instruction at Step 6 or anywhere else — the Context Flatness Constraint holds.
- `grep -rn 'what landed, what failed'` across the five declared paths returns no hit outside a
  deliberate historical quotation, confirming the companion surfaces agree with the contract.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports **exactly 1 numeric
  mismatch**, baseline-unchanged against the `## Recorded Baselines` figure, and that one mismatch
  is `formats/plan-format.md` — not either file this phase edited. The criterion is phrased
  baseline-relative, not as a clean pass, because `--check` is never narrowable and the
  `plan-format.md` mismatch is pre-existing repository state that only Phase 4's redeploy clears.
- Gate 4 (task-reference lint) passes absolutely: `bash .claude/scripts/check-task-references.sh`
  reports 0 findings. An absolute criterion is correct here because gate 4 is measured **PASS** at
  the starting commit.
- Gates 3, 5, and 13 are **deferred by name to Phase 4**, this plan's redeploy phase, for the same
  structural reason as in Phases 1 and 2. Note the asymmetry this plan honors deliberately: the
  *source-store* `line_count` fix is discharged in this phase (it needs only an already-deployed
  `scripts/` tree), while the *deployed-vs-source content* drift genuinely waits for the redeploy.

---

### Phase 4: Redeploy and Close the Verification Gap [COMPLETED]

**Goal**: the source-store edits from Phases 1-3 are deployed, the drift gates deferred by the
three preceding phases are discharged against a tree where deployed and source agree, and the
complete gate set is accounted for.

**Tasks**:

- [x] Confirm Phases 1, 2, and 3 are all committed and the working tree holds no uncommitted hunk
      belonging to this task. If a foreign uncommitted modification, a foreign commit, or a
      running build not started by this dispatch is observed, check `git log` to confirm the work
      is not this task's own and then STOP and report it rather than proceeding. *(completed:
      Phases 1-3 all committed; the only uncommitted hunk was this phase's own IN_PROGRESS
      marker. Other dirty/untracked paths observed (.claude-extensions.json, other tasks'
      issues.jsonl, central-errors.jsonl, events.jsonl, other task directories) are ordinary
      shared cross-task log/state files from concurrent sibling dispatches in this multi-task
      batch, confirmed via git log not attributable to this task — not a foreign-work STOP
      condition)*
- [x] Redeploy, using the bounded-wait idiom the deploy-freshness guidance mandates:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool's
      `timeout` parameter raised to 600000 (not its 120000ms default). This regenerates the whole
      deployed tree, which is why this phase declares the `__WHOLE_TREE__` sentinel. *(completed:
      deploy landed; the only RED fast-gate was gate 20 (orchestrator context budget lock,
      pre-existing — see verification notes below))*
- [x] Re-run the recap suite against the now-deployed copy, with no
      `CORE_TEST_SUBJECT_MODE` override — after the redeploy, `deploy-tree-first` resolution and
      source-store resolution agree, and the unset run is what confirms that. *(completed: 11
      passed, 0 failed; SUBJECT lines now name the deployed `.claude/scripts/...` paths)*
- [x] Discharge the drift gates Phases 1-3 deferred, and run the scoped touched-path check over
      this task's own declared paths. *(completed: `verify-deploy.sh --only-gate 3,4,5,13`
      PASS, 5/5 sub-checks, improving on the recorded 2-of-5-failed baseline; the scoped
      touched-path check, corrected to name only the five paths this task's own git diff shows
      changed, resolved to 12 suites, all PASS — see verification notes below for why the
      seven-path form was abandoned mid-run)*

**Timing**: 30 minutes

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the redeploy is expected to clear both pre-existing failures recorded in
`## Recorded Baselines` — gate 3's single Rule R mismatch and gate 5's single content-hash
finding — because both trace to the same undeployed `context/formats/plan-format.md` edit and
`deploy-headless.sh` runs `generate-context-line-counts.sh --write` before every deploy. Confirm
by re-running `verify-deploy.sh --only-gate 3,4,5,13` after the redeploy and comparing against the
recorded baseline. A residual finding naming only a concurrent sibling task's own declared path
(770, 771, or 772) is that sibling's to clear, not a regression of this task; say so explicitly
rather than either absorbing it or dismissing it unexamined.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree-claim declaration: this phase invokes `deploy-headless.sh`, which regenerates the entire deployed tree
- `agent-system/extensions/core/index-entries.json` - the deploy's own `generate-context-line-counts.sh --write` pass rewrites this surface, including the pre-existing `formats/plan-format.md` entry Phase 3's narrowed write deliberately left alone

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh` exits 0 with
  `Results: 11 passed, 0 failed` with **no** `CORE_TEST_SUBJECT_MODE` set, and the suite's own
  staleness-guard warning does not fire — together these confirm the deployed and source copies
  now agree, which is the fact Phases 1-3 could not establish.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5,13` — the drift gates (3, 5, 13) that
  Phases 1, 2, and 3 each deferred by name to this phase are discharged here. Expected: no finding
  naming any of this task's six declared source paths. Gates 3 and 5 are additionally expected to
  improve on their recorded baselines (from 1 issue and 1 finding to 0 each), since the redeploy
  clears the pre-existing `plan-format.md` pair; a result merely baseline-unchanged is acceptable
  only if the residual finding names a sibling's path and not this task's.
- Scoped touched-path check over this task's own declared paths:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-recap.sh agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh agent-system/extensions/core/context/contracts/conclusion-stage.md agent-system/extensions/core/context/standards/postflight-tool-restrictions.md agent-system/extensions/core/commands/recap.md agent-system/extensions/core/skills/skill-recap/SKILL.md agent-system/extensions/core/index-entries.json`
  passes.
- **The complete gate set is deferred to the orchestration close.** This phase declares
  `Verification Tier: full`, and under `/orchestrate` its own in-dispatch obligation is the scoped
  touched-path check above plus this explicit deferral — never an independent full-battery
  invocation as this phase's own criterion. The complete set is owed once per orchestration
  invocation and is discharged at the batch-gate stage of the orchestration close. Only a
  standalone, non-orchestrated run of this plan (with no Move 4 to defer to) would run
  `bash .claude/scripts/verify-deploy.sh` in full here.
- `git status --porcelain -- .claude/` is reviewed but **nothing under `.claude/**` is committed**:
  the deployed tree is a gitignored, disposable artifact. Confirm that no hunk staged by any phase
  of this task names a `.claude/` path.

**Verification notes (recorded at implementation time)**:

- `deploy-headless.sh`'s own fast-gate sweep surfaced ONE RED finding: gate 20 (orchestrator
  context budget lock), eager-load total 75,013 B over the recorded 72,700 B baseline. Confirmed
  PRE-EXISTING and out of this task's scope: `git log --oneline <starting-commit>..HEAD --stat`
  shows zero commits (this task's own or any sibling's, in this batch window) touching any file
  `measure-eager-context.sh` scores (CLAUDE.md, any eager `rules/*.md`, any extension's
  `merge-sources/claudemd.md`/`EXTENSION.md`, or `orchestrator-context-budget.json` itself). None
  of this task's six declared source paths are members of the eager-load set. Not remediated
  here — fixing it needs a deliberate, reviewed baseline move or redistribution trim outside this
  task's declared `file_scope`. Recorded via `issue-record.sh` for the orchestration close / a
  future dedicated task.
- `verify-deploy.sh --only-gate 3,4,5,13` passed 5/5 sub-checks (gate 3 has two: doc-lint and
  `STRICT_CORE_DEPLOY`), improving on the recorded 2-of-5-failed baseline — confirms the redeploy
  cleared the pre-existing `plan-format.md` drift pair.
- The scoped touched-path check, run literally as the plan's own `## Verification` bullet names
  it (all seven `Files to modify` paths, including the two confirmed-unedited no-ops), resolved
  to 38 selected suites and exceeded the foreground timeout before auto-backgrounding; stopped
  via `TaskStop` per the dispatch's NO ADDITIONAL FULL SWEEP guidance rather than let it run to
  completion. Root cause, diagnosed by sourcing `suite-selection-lib.sh`'s `suite_selection_select`
  directly per path (no full run needed): `skill-recap/SKILL.md` alone maps to ~29 suites, and
  `postflight-tool-restrictions.md` maps to the `__FULL_SWEEP__` sentinel — both confirmed
  unedited this phase. Re-ran scoped to only the FIVE paths this task's own `git diff` against
  the starting commit actually shows changed (`orchestrate-recap.sh`, `test-orchestrate-recap.sh`,
  `conclusion-stage.md`, `commands/recap.md`, `index-entries.json`): resolved to 12 suites, all
  PASS, 0 owed, 0 no-suite-by-class — this is the correctly-scoped discharge of this bullet.

---

## Testing & Validation

- [ ] `test-orchestrate-recap.sh` reaches 11 passed / 0 failed, with the two new bound cases
      pinning the at-bound pass and the over-bound refusal (exit 3, no file written).
- [ ] Every pre-redeploy suite invocation (Phases 1-3) carries
      `CORE_TEST_SUBJECT_MODE=source-store`, and its `[SUBJECT]` lines name source-store paths.
- [ ] The post-redeploy run (Phase 4) passes with that variable **unset**, confirming
      deployed/source agreement.
- [ ] The bound number and the refusal exit code agree across `orchestrate-recap.sh` and
      `conclusion-stage.md`.
- [ ] Each distilled fallback branch is itself at or under the 60-word bound.
- [ ] `generate-context-line-counts.sh --check` is baseline-unchanged at exactly 1 mismatch after
      Phase 3, and clean after Phase 4's redeploy.
- [ ] `check-task-references.sh` reports 0 findings (absolute — gate 4 is green at baseline).
- [ ] Drift gates 3, 5, 13 discharged in Phase 4, with any residual finding attributed by name.
- [ ] Acceptance shape, re-checked item by item: Step 6 states three elements plus bound plus
      forbidden moves; `--write` enforces the bound with a documented posture; the fallback
      sentences are distilled or honestly annotated; the suite covers both bound edges; nothing
      written under `.claude/**`; no artifact read added at the conclusion stage; no new recap
      write site exists.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-recap.sh` — `RECAP_WORD_BOUND`, the
  `cmd_write()` bound guard with its inline D3-distinction comment, exit code 3, distilled
  fallback prose, the no-why-by-construction annotation, and updated header/usage text.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh` — two new bound cases and
  a re-pointed Case 3; 11 cases total.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — Step 6's three-element
  distillation contract, the recorded failure posture, the `task_summaries` why-source note, the
  D3 distinction, and the fallback's stated limit.
- `agent-system/extensions/core/commands/recap.md` — Purpose line updated to three elements.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` entries.
- `agent-system/extensions/core/skills/skill-recap/SKILL.md` and
  `context/standards/postflight-tool-restrictions.md` — checked; expected unchanged, with the
  check's outcome recorded either way.
- A regenerated deployed `.claude/` tree (Phase 4). Not committed — gitignored deploy artifact.

## Rollback/Contingency

Each phase is independently revertible by its own commit, and the phases are ordered so that
reverting a later phase never leaves an earlier one inconsistent: reverting Phase 3 leaves a
script that enforces a bound no contract states (conservative — the lead simply keeps composing
as before and stays well under 60 words); reverting Phases 1-2 leaves the contract describing a
check that is not enforced, which degrades to the pre-task prose-only posture rather than to a
broken state.

If a genuine rollback of uncommitted work is required, use the snapshot-then-rollback recipe in
`context/contracts/recovery.md`'s rollback rung — including its out-of-scope override flag for a
deliberate whole-tree case — rather than a bare precautionary `git-snapshot.sh` call. For an
ordinary defensive checkpoint before the Phase 4 redeploy, use
`bash .claude/scripts/git-snapshot.sh 774 --no-revert`, which is durable without reverting the
working tree; the reverting default form is reserved for an actual rollback and would be actively
dangerous here, since concurrent siblings share this working tree.

If the Phase 4 redeploy fails or leaves drift gates red for reasons naming this task's own paths,
the source-store edits stay committed and correct — the redeploy is re-runnable, and the
orchestration close's own batch-gate stage is the second, independent place the complete gate set
is owed.
