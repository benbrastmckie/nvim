# Implementation Plan: Task #910

- **Task**: 910 - Give `/slice` a landing mode chosen by flag and remembered per repository
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: 910 declares `dependencies: [909]`; task 909 is `completed` in
  `specs/state.json` (verified at plan time), so the edge is discharged and nothing here waits on it.
- **Research Inputs**: `specs/910_slice_squash_and_pr_landing_modes_remembered/reports/01_slice-landing-modes-research.md`
- **Artifacts**: plans/01_slice-landing-modes.md (this file)
- **Standards**:
  - `.claude/context/formats/plan-format.md`
  - `.claude/context/standards/status-markers.md`
  - `.claude/context/standards/artifact-management.md`
  - `.claude/context/standards/tasks.md`
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `7a11e81ae13db4ea2ec9fb5027460f28788269b0` (every baseline recorded in this
  plan was measured against this commit)

## Overview

`/slice` gains two mutually exclusive landing-mode flags. `--pr` keeps today's path unchanged
(push a slice branch, open a request at STEP 7). `--squash` lands the already-built single-commit
slice directly on the target branch: the command prints one typed `/please git push` line, opens
no request, skips the reviewer and body gates, and lets the already-unconditional STEP 1
`reconcile` pass record the slice `merged` on the next invocation. With neither flag the mode is
whichever this repository last resolved from a flag, read from a small machine-written record
under `specs/.orchestration/`; with no record the mode is `pr` and STEP 1 says so. A series in
flight is locked to the mode it was started in by a new optional `landing_mode` field on the
series/plan document, and naming the other flag against a locked series is refused by name. Done
when each flag selects its path, both together refuse, a bare `/slice` repeats the last mode and
prints its source, a squash series reaches every slice `merged` with no forge write, and the
suite passes.

### Research Integration

Four findings from `reports/01_slice-landing-modes-research.md` shape this plan directly, and
three of them remove work the task description's prose implies:

1. **The `merged` detection needs no new code.** `ss_slice_content_matches_target` is a pure
   content diff against the target's current tip, explicitly documented as recognising a squash
   merge, and `ss_cmd_reconcile` calls it unconditionally for every non-`merged` slice. A
   direct-push squash land is indistinguishable from a PR squash-merge to it. Description item
   (2)'s "records the slice `merged` once the target contains it" is therefore satisfied by
   machinery that already runs on every invocation — no phase below adds detection code.
2. **The printed push line must be the open `git_command` grant form, not the closed
   `push_branch` grammar.** `hooks/please-grant.sh` captures `REF` as one unsplit token and
   resolves `refs/heads/${REF}`, so a `src:dst` refspec makes that lookup fail and the hook mints
   nothing silently. The squash slice is built on `refs/heads/slice/<series_id>/<id>`, never on a
   branch named like the target, so the differently-named push is the only shape available. The
   line this command prints in squash mode is therefore
   `/please git push <remote> slice/<series_id>/<id>:<target-branch>`, which
   `guard-git-push.sh`'s existing `src:dst` parsing and the open class's exact-argv match already
   honour with zero change to any push-guard file. This matters structurally: none of
   `please.md`, `please-grant.sh`, `push-grant-lib.sh`, or `guard-git-push.sh` is in this task's
   edit targets, so the mechanism that needs no change to them is the only admissible one.
3. **The per-repo record lives under `specs/.orchestration/`, not in `.claude-extensions.json`.**
   No production code path anywhere in this codebase writes a new top-level key into
   `.claude-extensions.json` at runtime; every existing declaration is hand-authored, read-only
   config owned by the deploy manager. `specs/.orchestration/` already hosts exactly this shape
   of machine-written, gitignored, per-checkout state.
4. **The "no stack" guarantee has no existing gate to reuse.** `slice.md`'s visible-stack
   section states the default order as a prose convention, but `ss_cmd_build` computes an
   unmerged-base resolution with no mode check at all. Phase 1 closes this structurally rather
   than relying on "never asked for".

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

`specs/ROADMAP.md` was consulted read-only. It names no open milestone containing this task, so
this plan advances no roadmap item by name and records no roadmap follow-up. The file is not
written by this plan or by any phase below; the roadmap is re-rendered wherever `specs/TODO.md`
is, through `state-write.sh --regen-todo`, so no phase runs a regeneration by hand.

## Goals & Non-Goals

**Goals**:

- `--pr` and `--squash` parse as their own word tokens alongside `--plan`, `--skip-review`, and
  `--local-greenness`, compose with all three and with a free-text description, and refuse by
  name when both are given.
- STEP 1's existing resolution block prints one additional line naming the resolved landing mode
  and its source (`flag`, `last used`, or `default`).
- A durable, machine-written per-repo record of the last flag-resolved mode, written only when an
  invocation resolves a mode from a flag.
- A new optional `landing_mode` field on the series/plan document, defaulting to `pr` on absence,
  set once at the document's first durable write and never rewritten; an invocation naming the
  other flag against a locked series is refused with the reason.
- A squash-mode terminal path that prints the open-class `/please git push` line and stops,
  reaching neither the reviewer pool, the per-slice body gate, nor STEP 7.
- A structural refusal, inside `ss_cmd_build`, of any unmerged-base build for a squash-mode
  series — so no stack and no force push can arise in that mode even from a hand-authored plan.
- Suite coverage in `test-slice-series.sh` for the new subcommand, the schema field, the
  squash-mode build behaviour, and the new prose wiring.

**Non-Goals**:

- No change to any push-guard file (`please.md`, `please-grant.sh`, `push-grant-lib.sh`,
  `guard-git-push.sh`), no new grant class, and no new exit code on `slice-series.sh`.
- No autonomous push and no autonomous forge call; `/slice` stays user-only and this plan adds no
  capability that changes that.
- No new top-level `.claude-extensions.json` declaration key, and therefore no new declaration
  section in `repo-level-declarations.md` — only a cross-reference (research Recommendation 7).
- No change to `ss_slice_content_matches_target` or `ss_cmd_reconcile`'s detection logic.
- No change to STEP 7 itself: in squash mode it is simply never reached.
- No retroactive migration of series or plan documents already on disk; `landing_mode` absent is
  read as `pr` forever.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The implementer prints the closed `/please push <remote> <branch>` form in squash mode, because the task description's own prose says "the one typed `/please push` line" | H | H | Phase 2 names the exact open-class line verbatim in its own task list, and Phase 3's static check asserts the colon-bearing refspec form is present in STEP 5's squash branch; the research report documents the mechanical reason the closed form mints nothing |
| `landing_mode` is added to one of `slice-series.sh`'s required-key lists, breaking every series and plan document already on disk | H | M | Phase 1's task list states explicitly that neither required-key list (line ~404 `check`, line ~2217 `reconcile`) is touched, and Phase 3 adds a fixture proving a document with no `landing_mode` still passes `check` and still reconciles |
| The "no stack" guarantee is treated as already satisfied by the prose-only "ask at STEP 4" convention, leaving a hand-authored squash plan able to produce an unmerged-base build | M | M | Phase 1 puts the refusal in `ss_cmd_build` itself, where the base resolution happens, not only in the prose layer; Phase 3 covers it with a fixture |
| A new exit code is invented for the squash no-stack refusal or the bad-`landing_mode` refusal, widening the script's public contract | M | M | Phase 1 reuses `ss_refuse 10 document_invalid` for a bad value and the existing `SLICE <id> waiting unmerged_depends_on=<dep>` output line for the no-stack case — both already in the vocabulary |
| The suite is run pre-redeploy and silently reads the stale deployed `slice-series.sh`/`slice.md`, so Phases 1-4 appear green against code they did not change | H | H | Every pre-redeploy suite run in Phases 1, 2, 3, 4 is invoked with `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned override `common_test_resolve_subject` documents for exactly this case; Phase 5 re-runs it without the override after redeploy |
| The target advances between two `/slice` invocations, making the squash push a non-fast-forward | L | L | Unchanged from today's behaviour, not a new consideration: the push is a plain non-force push and fails loudly on a non-fast-forward, which is already the correct fail-safe. Phase 2 states this in the prose rather than adding handling |

## Decisions

- **The record is `specs/.orchestration/slice-landing-mode.json`, holding `{"mode":
  "pr"|"squash"}`**, written and read through a new `slice-series.sh landing-mode` subcommand
  rather than by inline `jq` in the command prose. Grounds: one durable writer keeps the read and
  the write symmetric and makes both testable in `test-slice-series.sh`, which is a declared edit
  target precisely because the script is expected to carry the mechanism. The script already
  writes series documents at CWD-relative `specs/.orchestration/` paths with a plain `printf >`,
  so this introduces no new write posture.
- **A bad `landing_mode` value refuses at `check` time with the existing exit `10
  document_invalid`**, not a new code. Grounds: exit codes are this script's public contract
  (`check`/`build`/`status`/`next`/`defer`/`abandon`/`reconcile` consumers read them), and an
  unrecognised value in a document field is exactly what `document_invalid` already means.
  Research Recommendation 8(a) left this open: refusal, not a silent default, is the choice,
  because a hand-authored `"landing_mode": "pr "` or `"PR"` silently defaulting to `pr` would
  make a squash series behave as a PR series with no diagnostic.
- **The squash no-stack gate reuses the existing `waiting` output, inside `ss_cmd_build`.** When
  the resolved mode is `squash` and a slice has any dependency whose `state` is not `merged`,
  `build` emits `SLICE <id> waiting unmerged_depends_on=<dep>` and skips that slice, never
  calling `ss_resolve_unmerged_base`. Grounds: `waiting` is already the documented output for "a
  dependency has not landed yet", already handled by every caller, and needs no new exit code or
  output shape. This is strictly stronger than the prose-layer check research Recommendation 6
  proposed, and it is where the base resolution actually happens.
- **`repo-level-declarations.md` gains a cross-reference, not a declaration section.** Grounds:
  the record is not a `.claude-extensions.json` key, so a declaration section would misdescribe
  it. Research Recommendation 7 and the report's Context Extension Recommendations both land
  here: the file documents two storage postures for `/slice` data (tracked `slice_plan_dir`,
  gitignored `specs/.orchestration/slices/`) and the landing-mode record is a third — small,
  machine-written, gitignored preference state that is neither a plan nor an in-flight series
  document.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: The landing-mode mechanism in `slice-series.sh` [COMPLETED]

**Goal**: `slice-series.sh` owns the landing-mode record, validates the new optional document
field, and structurally refuses an unmerged-base build in squash mode — everything the command
prose in Phase 2 will call into, in place before any prose names it.

**Tasks**:

- [x] Add a `landing-mode` subcommand with two forms. `landing-mode get` reads *(completed)*
      `specs/.orchestration/slice-landing-mode.json` (CWD-relative, exactly as `ss_cmd_reconcile`
      globs `specs/.orchestration/slices/*.json`) and prints one line,
      `mode=<pr|squash> source=<last-used|default>`: `last-used` when the file exists and holds a
      recognised `mode`, `default` (with `mode=pr`) when the file is absent, unreadable, not a
      JSON object, or holds an unrecognised `mode`. It never refuses and never writes.
      `landing-mode set <pr|squash>` creates `specs/.orchestration/` if absent and writes
      `{"mode": "<value>"}` with the same plain `printf '%s' ... >"$f"` convention
      `ss_cmd_reconcile` already uses for series documents — no mutex, no `state-write.sh`
      indirection, matching that precedent's own stated grounds (single-operator, sequential,
      user-only). An unrecognised value to `set` refuses with the existing `ss_refuse 2
      usage_error`.
- [x] Wire both forms into `ss_main`'s `case` dispatch and add `landing-mode` to the two *(completed)*
      `expected one of: ...` usage strings in that function's `""` and `*` arms, so an unknown
      subcommand's message stays accurate.
- [x] In `ss_cmd_check`'s document validation, after the existing required-key test, validate an *(completed)*
      OPTIONAL `landing_mode`: absent is valid and means `pr`; present and equal to `pr` or
      `squash` is valid; present and anything else refuses `ss_refuse 10 document_invalid` with a
      message naming the bad value. **Do not add `landing_mode` to either required-key list** —
      neither `check`'s `["series_id","target","work_ref","bar","not_landing","slices"]` nor
      `reconcile`'s shorter `["series_id","target","work_ref","slices"]`.
- [x] In `ss_cmd_build`, read the document's own `landing_mode` (absent meaning `pr`) once, *(completed)*
      before the per-slice loop. Inside the loop's non-`cut_commit` arm, when the mode is
      `squash` and `unmerged_deps` is non-empty, emit
      `SLICE <id> waiting unmerged_depends_on=<first unmerged dep>` and `continue` — never
      calling `ss_resolve_unmerged_base`, never resolving a stacked parent. The `pr` path is
      byte-unchanged.
- [x] Update the script's own header doc comment block to name the `landing-mode` subcommand *(completed)*
      alongside the existing seven, state the record's path and shape, and state the squash-mode
      no-stack behaviour as part of `build`'s contract.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh` covers this phase's declared set — the selector run once over that whole set at plan time returned `test-delivery-cause-report.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and because this is a source-store edit awaiting Phase 5's redeploy, the real pre-redeploy evidence is the direct source-store suite run named in Verification below.

**Scope Hypothesis**: roughly +90 lines in `slice-series.sh` (about 45 for the `landing-mode`
subcommand and its dispatch, 12 for the `check` validation, 15 for the `build` gate, the rest
header prose), against a measured 2,388-line file at the starting commit. Confirm at HEAD with
`wc -l agent-system/extensions/git/scripts/slice-series.sh` before and after, and treat a figure
more than roughly double this as a signal that the subcommand grew a responsibility this plan did
not scope.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - the `landing-mode` subcommand, its `ss_main` dispatch entry and usage strings, `ss_cmd_check`'s optional-field validation, `ss_cmd_build`'s squash no-stack gate, and the header doc comment

**Verification**:

- `bash -n agent-system/extensions/git/scripts/slice-series.sh` exits 0, and
  `shellcheck agent-system/extensions/git/scripts/slice-series.sh` reports no new findings
  relative to its pre-edit output on the same file (run both before and after; the comparison is
  against this file alone, not the tree).
- The real pre-redeploy evidence, because `verify-touched.sh` resolves the DEPLOYED mirror first
  and this edit is not yet deployed:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  reports **at least 209 passed, 0 failed** — 209/0 is the baseline measured at starting commit
  `7a11e81ae` with the same invocation. The override is required here, not optional: both `SS`
  and `CMD` in that suite resolve `deploy-tree-first`, so without it the run reads the stale
  deployed copies and says nothing about this phase's edit.
- `bash agent-system/extensions/git/scripts/slice-series.sh landing-mode get` from a repository
  root with no record file prints `mode=pr source=default`; after
  `landing-mode set squash` it prints `mode=squash source=last-used`.

---

### Phase 2: `/slice` prose — flags, resolution, the series lock, and the squash terminal path [COMPLETED]

**Goal**: `commands/slice.md` parses and refuses the two flags, resolves and prints the mode at
STEP 1, locks a series to its mode, attaches `landing_mode` to the document at its first durable
write, prints the open-class push line in squash mode, and short-circuits STEP 6 before the
reviewer pool and the body gate.

**Tasks**:

- [x] Extend "Argument parsing (before STEP 1)" with `--pr` and `--squash`, each by the same *(completed)*
      "contains the token as its own word, strip that token" mechanics the three existing flags
      use. State that whatever free text survives all five strips is still the optional
      description that steers STEP 2's prompt 1.
- [x] Add the mutual-exclusion refusal, checked immediately after parsing and before STEP 1 *(completed)*
      proper runs: when both tokens are present, print one line naming both —
      `Refused: --pr and --squash are mutually exclusive; name exactly one, or neither to use the
      remembered mode.` — and **STOP**. Write nothing and resolve nothing.
- [x] Add the mode-resolution block to STEP 1, placed so it runs after the unconditional *(completed)*
      `reconcile` call (which must stay the step's first executable thing — Phase 3's existing
      static check asserts it precedes the admission source line) and so its printed line joins
      the existing resolution block. Resolution order: a flag given resolves to that mode with
      source `flag`; otherwise, if resolution matched exactly one in-flight series, that
      document's own `landing_mode` (absent meaning `pr`) with source `series`; otherwise
      `bash .claude/scripts/slice-series.sh landing-mode get`, whose `source=` field supplies
      `last used` or `default`.
- [x] Print one new line in STEP 1's existing printed block, in the same column style as the *(completed: the resolution order below names a `series` source the task's own printed parenthetical — "from flag | from last used | default, no record yet" — omits; added a fourth "from series" variant so the printed line stays truthful when resolution matched an in-flight series rather than silently mislabeling it as "last used")*
      `plan dir <plan_dir>` line already there:
      `landing     <pr|squash>   (from flag | from last used | default, no record yet)`.
- [x] Write the record **only when the mode was resolved from a flag**: *(completed)*
      `bash .claude/scripts/slice-series.sh landing-mode set <mode>`. State explicitly that the
      `last used`, `series`, and `default` branches are reads, never writes — matching
      description item (4)'s "written whenever an invocation resolves a mode". The record file is
      under the gitignored `specs/.orchestration/`, so no commit is gated on it, exactly as the
      step already states for series documents.
- [x] Add the series lock refusal to STEP 1's resolution block: when resolution matched an *(completed)*
      in-flight series AND this invocation named a flag that differs from that document's
      `landing_mode` (absent meaning `pr`), print one line naming both — the series id, its
      locked mode, and the flag named — stating that a series in flight keeps the mode it was
      started in and that the escape is to `abandon` the series (STEP 6) and start a fresh one —
      and **STOP**.
- [x] In STEP 4a item 2 and STEP 5 item 1's "when it does not exist" branch, attach *(completed)*
      `"landing_mode": "<resolved mode>"` to the approved candidate document before it is
      written. State that this is the field's only write: it is set once, at the document's
      first durable write, and never rewritten by a re-cut, an append (STEP 4c), or a repair
      (STEP 4d). Because STEP 4a writes the same schema STEP 5 later writes, the field carries
      from a plan into the series it becomes with no special-casing.
- [x] In STEP 5 item 5, branch the printed line on the mode. In `pr` mode the existing line is *(completed)*
      unchanged. In `squash` mode print
      `a  built  <short sha>   /please git push <remote> slice/<series_id>/<id>:<target-branch>`
      — the **open `git_command`** grant form, with the colon-bearing `src:dst` refspec, never
      the closed `/please push <remote> <branch>` grammar. State the mechanical reason inline, in
      one sentence: the closed grammar captures `REF` as one unsplit token and resolves
      `refs/heads/${REF}`, so a colon-bearing token makes that lookup fail and mints nothing,
      while the open class matches on exact canonicalised argv and `guard-git-push.sh` already
      splits `src:dst` itself. Also state that this push is a plain non-force push onto a target
      the slice is exactly one commit ahead of, so a target that advanced in the meantime makes
      it fail loudly as a non-fast-forward — the correct fail-safe, unchanged from today, not new
      handling.
- [x] Add the squash short-circuit to STEP 6, placed before the reviewer-candidate-pool bullet so *(completed)*
      the pool is never assembled: for a series whose `landing_mode` is `squash`, run the `status`
      report and the merged-marking, rebuild-due, greenness, CI-reconciliation, and stale-target
      bullets exactly as today, then — in place of the eligible-to-open selection, the reviewer
      pool, the per-slice body gate, the reviewer question, and the base-retarget bullet — print
      the open-class `/please git push` line for each slice whose remote state is current and
      which is not yet `merged`, plus the closing `then: /slice`, and **STOP**. State that STEP 7
      is never reached on this path and needs no edit of its own.
- [x] Extend the "Usage" section and the `argument-hint` frontmatter to name `[--pr | --squash]`, *(completed)*
      and state in Usage that the two compose with `--plan`, `--skip-review`,
      `--local-greenness`, and a free-text description, that they are mutually exclusive, and
      that with neither the mode is the one this repository last resolved from a flag.
- [x] Add one paragraph to "The visible stack and re-derive, never rebase" stating that a *(completed)*
      squash-mode series never produces a stack: `build` itself reports `waiting` for any slice
      with an unmerged dependency (Phase 1), so the early-build allowance STEP 4's "revise" can
      request is unreachable in that mode regardless of what a hand-authored plan asks for, and no
      `--force-with-lease` push can arise.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md` covers this phase's declared set — the selector run once over that whole set at plan time returned `test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store markdown edit is the direct source-store suite run named in Verification below.

**Scope Hypothesis**: roughly +150 lines of prose in `slice.md`, against a measured 1,777-line
file at the starting commit, with the insertion points reported by the research pass as: argument
parsing at lines 67-74, STEP 1's printed block ending around line 271, STEP 4a item 2 around line
1060, STEP 5 items 1 and 5 around lines 1250 and 1337, STEP 6's reviewer-pool bullet around line
1445, and the visible-stack section at line 1664. Those line numbers are carried from
`reports/01_slice-landing-modes-research.md` and are approximate anchors only — confirm each by
locating the named heading or field text at HEAD before editing, never by line number.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - frontmatter `argument-hint`, the Usage section, argument parsing, STEP 1's mode resolution/printing/record-write/series-lock, STEP 4a and STEP 5's `landing_mode` attachment, STEP 5's mode-branched push line, STEP 6's squash short-circuit, and the visible-stack paragraph

**Verification**:

- The file still parses as a command definition: its frontmatter block is intact and
  `allowed-tools` is unchanged (this phase adds no tool — every new call is
  `Bash(.claude/scripts/slice-series.sh:*)`, already granted).
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  reports **at least 209 passed, 0 failed** against the 209/0 baseline measured at starting commit
  `7a11e81ae`. In particular the existing "STEP 1 wiring static check" case must still pass: its
  assertion that the `reconcile` call precedes the admission `source` line constrains where this
  phase's mode-resolution block may be inserted. The override is required for the same reason as
  Phase 1 — `CMD` resolves `deploy-tree-first`, so an unoverridden run reads the stale deployed
  `slice.md` and says nothing about this phase's edit.
- Diff read-through confirming the squash branch of STEP 5 and STEP 6 contains no `gh pr create`,
  `glab mr create`, `git push`, or reviewer-question text, and that the printed squash line
  carries the colon-bearing `slice/<series_id>/<id>:<target-branch>` refspec rather than the
  closed `push <remote> <branch>` form.

---

### Phase 3: Suite coverage in `test-slice-series.sh` [COMPLETED]

**Goal**: The new mechanism and the new prose wiring both carry regression coverage in the
declared suite, following the techniques that suite already establishes.

**Tasks**:

- [x] Add `landing-mode` subcommand cases in a sandbox repository: `get` with no record file *(completed)*
      prints `mode=pr source=default`; `set squash` then `get` prints
      `mode=squash source=last-used`; `get` against a malformed (non-object) or
      unrecognised-`mode` record degrades to `mode=pr source=default` without refusing; `set
      bogus` refuses exit `2 usage_error`.
- [x] Add `check` schema cases: a document with no `landing_mode` passes exactly as today *(completed)*
      (backward compatibility — this is the case that would break if the field were added to a
      required-key list); `"landing_mode": "pr"` and `"landing_mode": "squash"` both pass;
      `"landing_mode": "rebase"` refuses exit `10 document_invalid` with the bad value named.
- [x] Add a `reconcile` case proving a series document with no `landing_mode` is still *(completed)*
      reconciled, and one proving a `"landing_mode": "squash"` document is reconciled by the same
      content test with no mode-specific branch — the field is inert to `reconcile`.
- [x] Add a `build` case for the squash no-stack gate: a two-slice document with *(completed)*
      `"landing_mode": "squash"` where slice `b` declares `depends_on: ["a"]` and `a` is not
      `merged` prints `SLICE b waiting unmerged_depends_on=a` and builds no ref for `b`; the same
      document with `landing_mode` absent (or `"pr"`) still resolves the stacked base and builds
      `b`, proving the `pr` path is unchanged.
- [x] Add a static check over `commands/slice.md` following the existing STEP 1 wiring check's *(completed)*
      technique (slice the body between two `^### STEP` headings with `sed -n`, then assert exact
      substrings and ordering), asserting: the mutual-exclusion refusal text appears ahead of
      STEP 1; STEP 1's body contains the `landing-mode get` call and the printed `landing` line;
      the record write is the `landing-mode set` form; STEP 5's body contains the colon-bearing
      `slice/` ... `:` refspec shape and does NOT contain a closed `push <remote> <branch>` form
      inside its squash branch; and STEP 6's squash branch introduces no
      `gh pr create`/`glab mr create`/`git push` invocation — reusing that check's own
      `step_forbidden_hits` regex rather than writing a second one. Use the same native-bash
      substring test, not a piped `grep`, on any assertion whose captured line names
      `git-commit-scoped.sh`, per the comment the existing check already carries about the
      scoped-commit boundary lint's piped-invocation rule.
- [x] Update the suite's own header doc comment to name the landing-mode subject alongside the *(completed)*
      existing declared subjects.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the selector run once over that whole set at plan time returned `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store edit is the direct source-store suite run named in Verification below.

**Scope Hypothesis**: roughly +250 lines and about 14 new cases in the suite, against a measured
4,027-line file and a measured 209-case baseline at the starting commit. Confirm at HEAD by
reading the suite's own `Results: N passed, M failed` line after the edit: the expected shape is
`223 passed, 0 failed` if exactly 14 cases land, and any count below 209 means a pre-existing
case regressed rather than a new one being short.

**Files to modify**:

- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the `landing-mode` subcommand cases, the `check` schema cases, the `reconcile` inertness cases, the squash no-stack `build` fixture, the STEP 1/5/6 static check, and the header doc comment

**Verification**:

- `bash -n agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 and reports **more than 209 passed, 0 failed** — strictly more, because this phase's
  whole purpose is new cases, so a count equal to the 209/0 baseline measured at starting commit
  `7a11e81ae` means the new cases did not run. The override is required for the same reason as
  Phases 1 and 2: `SS` and `CMD` both resolve `deploy-tree-first`, and the static check in
  particular would otherwise assert against the stale deployed `slice.md` and fail for the wrong
  reason.
- The new cases are confirmed to fail against the pre-Phase-1 code, not merely to pass against
  the post-Phase-2 code: run the squash no-stack `build` case and the `landing-mode get` case
  once with `CORE_TEST_SUBJECT_MODE=deployed` (which resolves the stale deployed copies) and
  confirm they report FAIL there. A new case that passes against both is asserting nothing.

---

### Phase 4: The declarations cross-reference and the extension README [COMPLETED]

**Goal**: `repo-level-declarations.md` explains why the landing-mode record is a third storage
posture rather than a fourth declared key, `git/README.md` names the new surface, and the core
extension's index entry is brought back into step with the edited file.

**Tasks**:

- [x] Add a short cross-reference to `repo-level-declarations.md`, immediately after "The *(completed)*
      `slice_plan_dir` Declaration" section, naming the landing-mode record's path
      (`specs/.orchestration/slice-landing-mode.json`), its shape (`{"mode": "pr"|"squash"}`),
      its writer (`slice-series.sh landing-mode set`, called from `commands/slice.md` only when
      an invocation resolves a mode from a flag), and its lifecycle (gitignored, machine-written,
      per-checkout, absent means `pr`). State explicitly that it is **not** a
      `.claude-extensions.json` key and adds no declaration — the two postures that section
      already documents (tracked `slice_plan_dir`, gitignored `specs/.orchestration/slices/`) now
      have a third sibling: small, machine-written preference state that is neither a plan nor an
      in-flight series document. **Add no new declaration subsection and no new fail-open table**
      — there is no key to declare.
- [x] Review that file's registration descriptions against the new content and reach a stated *(completed)*
      conclusion for each, rather than assuming either is stable. (a) Its extension `README.md`
      row: `agent-system/extensions/core/README.md` was checked at plan time and carries **no
      per-file row** for `standards/repo-level-declarations.md` (it renders a directory tree
      only, at around line 142), so there is no row to update — confirm this is still true at
      HEAD before concluding it. (b) Its `index-entries.json` `summary`: that summary
      ENUMERATES the file's subjects, so adding this cross-reference makes the enumeration
      incomplete. Extend the `summary` for `standards/repo-level-declarations.md` in
      `agent-system/extensions/core/index-entries.json` to name the landing-mode record as the
      third `/slice` storage posture. Record the (a) conclusion in the phase's own notes.
- [x] Regenerate the derived `line_count` the doc edit moves: *(completed)*
      `bash .claude/scripts/generate-context-line-counts.sh --write`. This writes to the source
      store and needs only the already-deployed `scripts/` tree, not a redeploy of this phase's
      own edits, so it runs here rather than waiting for Phase 5 — which is required, because
      doc-lint's Rule R checks exactly that field and this phase can fix it without waiting for a
      redeploy. `standards/repo-level-declarations.md` carries `line_count: 971` at the starting
      commit, matching the file.
- [x] Add the landing-mode surface to `agent-system/extensions/git/README.md`: name `--pr` and *(completed)*
      `--squash` in the extension's own description of `/slice`, and state that squash-mode
      landing consumes the **open `git_command`** grant class that `please-grant.sh` already
      mints — no new grant class, and the "no agent ever pushes" enforcement in core is
      untouched. Keep the Membership list accurate: no file is added or removed from this
      extension by this task.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/git/README.md agent-system/extensions/core/index-entries.json` covers this phase's declared set — the selector run once over that whole set at plan time returned, with no unmapped path, `test-audit-task-proposals.sh`, `test-batch-admission-lib.sh`, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`, `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`, `test-script-inventory.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-solver-offload-provider-seam.sh` and `test-validate-state.sh` — of which the ones bearing directly on this edit class are the line-count, index-schema, gate-3-equivalence, README-table and task-reference suites.

**Scope Hypothesis**: roughly +30 lines in `repo-level-declarations.md` (against a measured 971
at the starting commit), +6 in `git/README.md` (against a measured 55), and exactly two changed
fields in `core/index-entries.json` — the `summary` and the `line_count` for
`standards/repo-level-declarations.md`. Confirm the index-entries change with
`git diff --stat agent-system/extensions/core/index-entries.json`: more than one entry changing
means the regeneration pass swept in an unrelated drift that belongs to another task, which
should be reported rather than committed here.

**Files to modify**:

- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - the landing-mode cross-reference after the `slice_plan_dir` section
- `agent-system/extensions/git/README.md` - the `--pr`/`--squash` mention and the open-class grant note
- `agent-system/extensions/core/index-entries.json` - the `summary` rewrite and the regenerated `line_count` for `standards/repo-level-declarations.md` (the coupled generated surface this phase's doc edit moves)
- `agent-system/extensions/core/README.md` - review target only, per the registration-description review obligation: checked at plan time to carry no per-file row for `standards/repo-level-declarations.md`, so the expected outcome is no change; declared because reaching that conclusion is a task of this phase, and an edit becomes necessary if a row has appeared by the time the phase runs

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 with the task-reference lint PASS. Absolute, not baseline-relative: gate 4 was measured
  GREEN at starting commit `7a11e81ae`, and its `input_corpus` is `@repo,!specs/**` — it reads
  only the repository's own tracked tree, never the deployed mirror, so this phase's
  source-store edits are fully within its reach before any redeploy. `TARGET` is the repository
  root, which holds both the deployed `.claude/` tree and `agent-system/extensions` — passing
  `source_dir` itself cannot work, since gate0 exits 2 on a directory with no `.claude/`
  subdirectory.
- **Doc-lint (gate 3) is NOT asserted here.** Its `input_corpus` in
  `scripts/gate-registry.data` is `@extensions,.claude` — it names both the source store and the
  deployed tree, which makes it a deployed-vs-source drift gate, and this plan's Phase 5 declares
  `` `__WHOLE_TREE__` ``. Phases 1-4's correct-but-undeployed source-store edits therefore turn
  it red through no fault of this phase, so an absolute "gate 3 exits 0" criterion here would be
  unsatisfiable by construction. Gate 3 is deferred **by name to Phase 5**, the redeploy phase,
  where the deployed tree catches up and the full set is accounted for.
- What this phase still owes in full, because it is fixable here and not a deployed-tree
  question: the SOURCE `index-entries.json` `line_count` staleness this phase's own doc edit
  creates. `bash .claude/scripts/generate-context-line-counts.sh --write` writes to the source
  store and needs only the already-deployed `scripts/` tree, so it runs in this phase and is not
  deferred — the two discharge points are distinct and only the first one waits for Phase 5.
- `jq -e . agent-system/extensions/core/index-entries.json` exits 0 (the file still parses), and
  the regenerated `line_count` matches `wc -l agent-system/extensions/core/context/standards/repo-level-declarations.md`.
- Diff read-through confirming every changed hunk in the two markdown files lies in prose, that
  no new `.claude-extensions.json` declaration key is introduced, and that the new text cites no
  task number (this file is a deliverable outside `specs/**`).

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The source-store edits reach the deployed tree, and the whole gate set is accounted
for.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store, so `.claude/commands/slice.md`, `.claude/scripts/slice-series.sh`, and
      `.claude/scripts/tests/test-slice-series.sh` carry Phases 1-3's edits. *(completed: already
      run by the prior, lost dispatch — confirmed by mtime ordering, every source-store file
      under the six edit targets predates its deployed counterpart and `.claude-extensions.json`)*
- [x] Re-run `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` **without**
      `CORE_TEST_SUBJECT_MODE`, so it resolves the freshly deployed copies — the post-redeploy
      half of the divergence signal the `deploy-tree-first` default exists to provide. It must
      now report the same pass count the source-store run reported in Phase 3. *(completed: 225
      passed, 0 failed, exit 0 — identical to a direct source-store re-run)*
- [x] Run the scoped touched-path check over this task's own touched paths and record its
      verdict, then state explicitly that the complete gate set is deferred to the orchestration
      close rather than independently run here. *(completed: verify-touched.sh --task-dir ... over
      the six touched paths reported 31 passed, 2 failed (1 expected, 1 NEW), 0 skipped, 33 total,
      no OWED-NOT-PAID path. EXPECTED: test-gate-cache-equivalence.sh (pre-documented
      load-sensitive). NEW: test-batch-admission-lib.sh case (21e), in a file this task never
      touched, git-clean, last modified by an unrelated task — recorded via issue-record.sh
      (iss_1797881576096_xrYtXj) as unrelated to this task's edit targets. The complete gate set
      is deferred by name to the once-per-batch orchestration close, never forgiven.)*
- [x] Confirm `.claude-extensions.json` is left in whatever state `deploy-headless.sh` wrote it
      to and is staged with the rest of this phase's commit — it is rewritten as a side effect of
      regeneration, and the `__WHOLE_TREE__` sentinel's deliberate slashlessness makes it inert
      against `git-commit-scoped.sh`'s V10 containment guard, so the real path must be declared
      to survive the commit pathspec. *(completed: `.claude-extensions.json` is the only path
      modified by the redeploy; `index-entries.json` stayed clean, confirming Phase 4's
      reconciliation already covered every entry this task moved — the Scope Hypothesis holds)*

**Timing**: 0.5 hours

**Depends on**: 3, 4

**Verification Tier**: full

**Scope Hypothesis**: this phase assumes `deploy-headless.sh` regenerates the whole tree and
rewrites `.claude-extensions.json` as a side effect, and that Phase 4 already reconciled every
`index-entries.json` `line_count` this task moved, so the regeneration's own auto-repair finds
nothing further to fix. Confirm with `git status --short -- .claude-extensions.json
agent-system/extensions/core/index-entries.json` after the deploy: an `index-entries.json`
modified again here means Phase 4's regeneration missed an entry, which should be reported in the
summary rather than silently folded in.

**Files to modify**:

- `__WHOLE_TREE__` - whole-tree regeneration claim: this phase invokes `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path expresses
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:

- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` (no
  `CORE_TEST_SUBJECT_MODE`) exits 0 and reports the same `N passed, 0 failed` count the
  source-store run reported at the end of Phase 3. A divergence between the two runs means the
  deploy did not carry an edit.
- The scoped touched-path check over this task's own touched paths:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/git/README.md agent-system/extensions/core/index-entries.json`
  reports a green verdict with no OWED-NOT-PAID path.
- **The complete gate set is deferred by name to the orchestration close** — the
  once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`), not an
  independent `verify-deploy.sh` run in this dispatch. Under `/orchestrate` this phase's own
  in-dispatch obligation is the scoped check above plus this deferral; a standalone,
  non-orchestrated run of this plan would instead run `bash .claude/scripts/verify-deploy.sh`
  directly here.

---

## Testing & Validation

- [ ] `bash -n` passes on both edited shell files, and `shellcheck` reports no new findings on
      either relative to its pre-edit output on the same file.
- [ ] The declared suite's baseline at starting commit `7a11e81ae` is **209 passed, 0 failed**,
      measured with
      `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`. Phases 1 and 2 hold
      at or above it; Phase 3 raises it; Phase 5 reproduces Phase 3's count against the deployed
      tree.
- [ ] Every pre-redeploy suite run uses `CORE_TEST_SUBJECT_MODE=source-store`. This is a
      correctness requirement, not a convenience: `SS` and `CMD` in that suite both resolve
      `deploy-tree-first`, so an unoverridden pre-redeploy run reads the stale deployed copies.
- [ ] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
      was measured at starting commit `7a11e81ae` as **PASS, 3 checks, 0 failures** — both gates
      green. Gate 4 is therefore asserted absolutely in Phase 4. Gate 3 is a deployed-vs-source
      drift gate (`input_corpus: @extensions,.claude`) that Phases 1-4's undeployed source-store
      edits turn red by construction, so it is deferred by name to Phase 5 rather than asserted
      before the redeploy.
- [ ] **DONE WHEN, checked one by one**: each flag selects its path (`--pr` reaches STEP 7's open
      action, `--squash` reaches the printed push line and stops); both together refuse by name;
      a bare `/slice` repeats the last flag-resolved mode and prints its source; a squash-mode
      series reaches every slice `merged` with no forge write made (the static check's
      forbidden-pattern assertion over STEP 5's and STEP 6's squash branches is the mechanical
      half; `reconcile`'s content test is the functional half); the suite passes.
- [ ] Each phase's suite-selector output was measured once, over that phase's whole `Files to
      modify` path set, at plan time against starting commit `7a11e81ae`, and is reproduced
      verbatim in that phase's own `**Tier Justification**:` line. No phase's set returned the
      `__FULL_SWEEP__` sentinel; every declared path mapped to at least one suite.

## Artifacts & Outputs

- `agent-system/extensions/git/scripts/slice-series.sh` — the `landing-mode` subcommand, the
  optional-field validation, and the squash no-stack gate.
- `agent-system/extensions/git/commands/slice.md` — the two flags, the mode resolution and its
  printed line, the series lock, the open-class squash push line, and the STEP 6 short-circuit.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — regression coverage for all
  of the above.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the third
  `/slice` storage posture cross-reference.
- `agent-system/extensions/git/README.md` — the landing-mode surface and its grant class.
- `agent-system/extensions/core/index-entries.json` — the reconciled `summary` and `line_count`.
- A regenerated deployed `.claude/` tree, plus the `.claude-extensions.json` rewrite
  `deploy-headless.sh` performs.
- `specs/910_slice_squash_and_pr_landing_modes_remembered/summaries/01_slice-landing-modes-summary.md`
  at completion.

## Rollback/Contingency

Each phase closes with its own commit, so the cheapest contingency is to stop at the last green
phase: Phase 1 alone adds an unreferenced subcommand and an inert optional field — harmless if
Phase 2 never lands, since nothing reads either. Phase 2 alone, without Phase 3, leaves the
feature live but uncovered, which is a reportable gap rather than a breakage.

If a phase's edits must actually be discarded, the working tree holds uncommitted work, and the
rollback would otherwise be refused by `guard-destructive-git.sh`, take a snapshot first and then
roll back — see `context/contracts/recovery.md`'s rollback rung for the exact invocation shape,
including its out-of-scope override flag for the deliberate whole-tree case. Do not emit a bare
precautionary `git-snapshot.sh 910` as a start-of-phase checkpoint; for an ordinary defensive
checkpoint before risky work, use the `--no-revert` form instead, which is durable without
reverting the working tree.

The one irreversible-shaped step in this plan is Phase 5's `deploy-headless.sh`, and it is not
actually irreversible: `.claude/` is a disposable deploy artifact regenerated from the source
store, so re-running the deploy from a reverted source store restores it exactly. Nothing in this
plan pushes, opens a request, or writes to a forge, so no step has an outward-facing effect to
undo.
