# Implementation Plan: Task #523

- **Task**: 523 - Make Gate 27 MISSING_DECLARATION count call sites, not whole-file substring mentions
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: Task 448, Task 511
- **Research Inputs**: specs/523_gate27_missing_declaration_call_site_counting/reports/01_gate27-call-site-counting-predicate.md
- **Artifacts**: plans/01_gate27-call-site-counting-predicate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `90bef628a`

## Overview

`lint-subject-resolution-declaration.sh`'s `MISSING_DECLARATION` check counts whole-file,
unanchored `grep -c` substring occurrences of `common_test_resolve_subject` and
`common_test_declare_subject`, so a header comment naming the resolver identifier without also
naming the declarer flips a fully compliant suite to resolve > declare and trips Gate 27 against
correct code. This plan replaces that predicate with a call-shape-anchored, full-line-comment-
excluding count reusing `lint-test-harness-adoption.sh`'s proven `call_re()` precedent verbatim,
rewrites the script's KNOWN LIMITATION block to state honestly what the new predicate can and
cannot see, adds a regression anchor pinning the false positive, and removes the standing trap by
restoring the de-identified prose in the suites that were reworded around it. Done when the lint
counts genuine call sites only, the false-positive fixture is green, Case 3's seeded genuine
defect is still flagged, and Gate 27 is green on the redeployed tree.

### Research Integration

Three findings from `reports/01_gate27-call-site-counting-predicate.md` drive the phase structure:
(1) candidate (2) from the task description — call-shape anchoring — is the right altitude, with
comment exclusion folded in for free because the sibling lint's `call_re` shape already excludes
comment lines; candidate (1) alone is too weak and candidate (3)'s quoted-fixture tracking buys
nothing on the live corpus. (2) A full-corpus sweep of all 201 files in the lint's default scan
root found exactly one file whose raw counts change (the lint's own self-test, already
permanently allowlisted for an independent reason) and zero files whose final verdict changes.
(3) `shell-script-testing.md`'s existing sentence describing the lint as detecting "a
`common_test_resolve_subject` call with no paired `common_test_declare_subject`" becomes
literally true once the predicate is call-shaped, so the documentation work is a clarification
rather than a correction.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch.

## Goals & Non-Goals

**Goals**:
- Replace check 3's counting predicate with a call-shape-anchored, comment-excluding count that
  does not trip on prose naming either identifier.
- Keep the real defect detectable: a suite with a genuine unpaired resolve call stays flagged.
- Rewrite the KNOWN LIMITATION block so it claims no limitation check 3 no longer has, and
  retains none it still does.
- Remove the standing trap by restoring the de-identified prose to name the helpers directly,
  proving end-to-end on the real corpus that the next author can write the natural phrasing.
- Leave `shell-script-testing.md` positively accurate about what the check counts, not merely
  not-false.

**Non-Goals**:
- The three other bad shapes (`HAND_DUP`, `INLINE_LOOP`, `UNMIGRATED_IMPLICIT_ORDER`) — settled,
  out of scope, and untouched. Their checks stay file-level.
- The Layer-2 file allowlist mechanism and its existing permanent entries.
- The deliberately narrow `scripts/tests/` scan corpus and its documented reason for not using
  `lint_corpus_scan_collect_files`'s shared-corpus path.
- The mandatory-declaration contract itself.
- Quoted-fixture-body / heredoc quote-state tracking (candidate (3)'s second half) — rejected,
  see Decisions.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The call-shape regex under-counts a real call site (env-var-prefixed call, wrapper-function indirection), reintroducing a false positive elsewhere | M | M | Phase 1 re-runs the full-corpus old-vs-new verdict diff over the lint's own default scan root after the real edit lands, not just the three plan-time spot checks; a hand-transcribed regex can differ subtly from what research measured |
| A future suite indirects BOTH identifiers through wrappers called unequal numbers of times, tripping a residual false positive | M | L | Named explicitly in the rewritten KNOWN LIMITATION block rather than left to be rediscovered; the Layer-2 allowlist remains the escape valve |
| A concurrent sibling edits a file in this task's declared scope on the shared working tree | M | M | Re-read every file immediately before editing; stage only this task's own hunks with an explicit file list; never run `git-snapshot.sh` in its reverting default mode |
| The doc clarification moves `shell-script-testing.md`'s line count, staling the generated `line_count` index field | L | H | `index-entries.json` is declared in the same phase that moves the quantity, and that phase regenerates it with the narrowed `--only` form |
| Committing a deliberately-red test case to demonstrate the regression anchor turns Gate 8 red for concurrent siblings | H | — | Avoided by construction: Phase 1 observes the red against the unmodified lint in a scratch directory before editing, then lands the fix and the test case together, so no commit is ever red. See Decisions |

## Decisions

- **Counting predicate**: candidate (2), call-shape anchoring, reusing
  `lint-test-harness-adoption.sh`'s `call_re()` pattern (renamed `subj_call_re()` to avoid an
  identifier clash) plus its `grep -vE '^[0-9]+:[[:space:]]*#'` comment exclusion. Chosen because
  it is already proven in this codebase against the structurally identical problem, closes the
  whole measured false-positive class, and costs nothing over the weaker candidate.
- **Quoted-fixture tracking rejected**: the only live file where it would matter is the lint's own
  self-test, already permanently allowlisted for an independent reason, so it buys zero live-corpus
  correctness — and a regex-only lint cannot track quote state reliably in any case, which the
  sibling lint's own limitation block already concedes.
- **Prose restoration happens here, not as follow-up**: it is the only way to demonstrate
  end-to-end on the real corpus that the trap is gone for the next author rather than that a
  synthetic fixture passes. It is a small, mechanical reword and it is what actually removes the
  standing cost.
- **The regression anchor's RED is observed, not committed.** The anchor must be red before the
  fix and green after, but this repository runs concurrent writers on one shared working tree, so
  committing a knowingly-red suite would turn Gate 8 red for every sibling. Phase 1 therefore runs
  the false-positive fixture against the *unmodified* lint in a scratch directory first and records
  the observed failure in its verification notes, then lands the predicate fix and the new test case
  in the same phase. The red-before property is demonstrated and recorded; no commit is ever red.
- **Documentation gets a clarification, not a correction.** The existing "call with no paired"
  sentence becomes accurate as written under the new predicate, so nothing is wrong to fix — but it
  still leaves a reader unable to tell whether a comment naming the helper counts. A short explicit
  statement that the check counts call-shaped sites in command position and excludes full-line
  comments closes that, which is what the task's DOCUMENTATION obligation asks for.

### Premise Re-Validation Results

All three extracted trigger-class lines from the dispatch description were checked against live
state at plan time. Results, stated explicitly even where they only confirm the description:

1. **Source store is the edit target, redeploy via `deploy-headless.sh`** — CONFIRMED unchanged.
   `agent-system/extensions/core/scripts/deploy-headless.sh` exists; `.claude-extensions.json` is
   present at the project root, so `.claude/**` is a deploy artifact here.
2. **KNOWN LIMITATION block "around lines 42-51"** — CONFIRMED, line numbers unmoved. The block
   header is at line 42 of `lint-subject-resolution-declaration.sh`, running through line 51. The
   `grep -c` lines the description cites "around lines 232-239" have MOVED: they are now at lines
   242-247.
3. **Scope restriction to check 3 only** — CONFIRMED and adopted verbatim; nothing in this plan
   touches checks 1, 2, or 4.

Three further figures were re-derived rather than carried:

- **Gate 27 baseline at starting commit `90bef628a`**: measured green — `Files checked: 201`,
  `Files exempted: 4`, `Total violations: 0`, exit 0. Absolute pass/fail criteria are therefore
  legitimate for this gate throughout the plan (no baseline-relative phrasing is owed).
- **The de-identified prose set is 9 occurrences across 7 files, not 5 files.** The description's
  enumeration of five suites is incomplete and two of its line numbers have moved. Re-derived at
  plan time: `test-force-phases.sh` (25, 50, 90), `test-lint-json-channel-discipline.sh` (18),
  `test-orchestrate-build-dispatch.sh` (9), `test-orchestrate-suggest-next-batch.sh` (**79**, not
  68), `test-reconcile-demote-stranded.sh` (33), plus two the description does not name at all:
  `test-deploy-propagation.sh` (45) and `test-lint-roadmap-batch-proposals.sh` (16). Each was read
  in context: all nine are genuine de-identified references to the shared helper where naming the
  identifier is the natural phrasing.
- **The latent-fragility claim about `test-dispatch-metrics.sh`**: re-confirmed live. Under the
  current predicate it counts 5/5; under the proposed predicate 4/4 — its real call-site count,
  with its line-43 comment (which happens to name both identifiers) correctly excluded. The
  proposed pipeline was also run against the false-positive fixture shape: the unmodified lint
  exits 1 with a `[VIOLATION]` naming the fixture, confirming the regression anchor is genuinely
  red today.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Call-Shape Counting Predicate, Limitation Rewrite, and Regression Anchor [COMPLETED]

**Goal**: Replace check 3's whole-file substring counts with a call-shape-anchored,
comment-excluding count; rewrite the KNOWN LIMITATION block to match; and pin the false positive
with a new test case — demonstrating the anchor's red-before property without ever committing a
red suite.

**Tasks**:
- [x] Re-read both declared files immediately before editing — a sibling may have changed them on
      this shared working tree. *(completed)*
- [x] **Observe the RED first, in a scratch directory, before any edit.** Write the false-positive
      fixture (a compliant suite whose comment names the resolver identifier only) to a scratch
      path and run the UNMODIFIED lint against it. Record the observed exit status and
      `[VIOLATION]` line in this phase's verification notes. Expected at plan time: exit 1 with a
      violation naming the fixture. *(completed: exit 1, [VIOLATION] naming the scratch fixture, exactly as expected)*
- [x] Add a `subj_call_re()` helper near `classify_file()`, modeled on
      `lint-test-harness-adoption.sh`'s `call_re()` — the identifier in command position
      (start-of-line, a command separator `; & | ( ) {`, or a `then`/`do`/`else`/`elif` keyword),
      followed by whitespace and an argument-looking character. Rename rather than copy the
      identifier, to avoid any clash. *(completed)*
- [x] Replace the two `grep -c` lines (currently lines 242-243) with, for each identifier, the
      pipeline `grep -nE "$(subj_call_re "$ident")" "$f" 2>/dev/null | grep -vcE
      '^[0-9]+:[[:space:]]*#' || true`. Keep the existing `${var:-0}` defaulting and the `-gt`
      comparison exactly as they are — only the counting changes. *(completed: factored into a
      subj_call_count() helper wrapping the exact pipeline, for readability; defaulting and
      comparison unchanged)*
- [x] Rewrite the KNOWN LIMITATION block (currently lines 42-51) so it is accurate per-check
      rather than uniform: check 3 is now call-site-anchored, requiring the identifier in command
      position and excluding full-line comments; checks 1, 2, and 4 remain file-level structural
      checks, unchanged. State the residual blind spots check 3 still has — a variable-indirected
      call, a heredoc or string-literal fixture that is itself call-shaped, and an under-count
      where a call is reached through an inline environment-variable prefix or a one-line wrapper
      function — and name the Layer-2 allowlist as the escape valve for a suite that genuinely
      needs such a shape. *(completed)*
- [x] Adjust the `DETECTION MODEL (file-level, four checks; ...)` header line so it no longer
      asserts uniform file-level matching across all four checks. *(completed)*
- [x] Add the new passing case to `test-lint-subject-resolution-declaration.sh` as Case 9,
      appended after the existing Case 8 (live-corpus case) and before the summary block, so no
      existing case is renumbered. Fixture: a compliant suite with one correctly-paired
      resolve/declare call whose header comment names `common_test_resolve_subject` literally
      without naming the declarer. Assert exit 0 (not flagged). Comment the case as the
      false-positive regression net it is. *(completed)*
- [x] Run the lint's own suite and confirm Case 3 (seeded genuine missing declaration, currently
      lines 110-137) still passes — the fix must not blind the check to the real defect.
      *(completed: Case 3 passes, run under CORE_TEST_SUBJECT_MODE=source-store for a true read
      of the source-store edit pre-redeploy)*
- [x] Re-run the full-corpus old-vs-new verdict diff over the lint's own default scan root, to
      confirm the hand-transcribed regex matches what research measured. *(completed: byte-identical
      --verbose output old vs new, 201 checked / 4 exempted / 0 violations both ways;
      test-dispatch-metrics.sh raw count moved 5/5 -> 4/4 with verdict unchanged, as predicted)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the predicate change alters the raw resolve/declare counts of exactly one
file in the scan corpus (the lint's own self-test, already permanently allowlisted for an
independent reason) and changes no file's final pass/fail verdict. Carried from
`reports/01_gate27-call-site-counting-predicate.md`'s full-corpus sweep of all 201 files in the
default scan root, and independently re-confirmed at plan time on three spot files
(`test-force-phases.sh` 11/11 unchanged, `test-dispatch-metrics.sh` 5/5 to 4/4,
`test-orchestrate-build-dispatch.sh` 4/4 unchanged). Confirm at implementation time by re-running
that same full-corpus verdict diff after the real edit lands.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two declared paths covers the edit — the selector resolves that path set to exactly
`test-lint-fixture-dependency-declaration.sh`, `test-lint-option-rendering.sh`, and
`test-lint-subject-resolution-declaration.sh`, the last of which is this lint's own fixture suite
and carries the live-corpus assertion that the gate is not red on the real tree.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh` - add a
  call-shape regex helper; replace check 3's two whole-file substring counts with the call-shape
  pipeline; rewrite the KNOWN LIMITATION block and the DETECTION MODEL header line
- `agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh` - add
  Case 9, the false-positive regression net

**Verification**:
- The recorded pre-edit observation shows the false-positive fixture flagged by the unmodified
  lint (non-zero exit, `[VIOLATION]` naming the fixture) — the anchor's RED half.
- `bash agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh`
  exits 0, with Case 3 passing and the new Case 9 passing.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh
  agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh` green.
- `bash agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh
  --verbose` exits 0 with `Total violations: 0` — an absolute criterion, legitimate because this
  gate was measured green at starting commit `90bef628a` (201 checked, 4 exempted, 0 violations).
- The full-corpus old-vs-new verdict diff shows no file's verdict changing.

---

### Phase 2: Restore the De-Identified Prose to Name the Helpers Directly [COMPLETED]

**Goal**: Remove the standing trap by rewording the comments that were de-identified as a
workaround, so they name `common_test_resolve_subject` and `common_test_declare_subject`
literally — and prove on the real corpus that doing so no longer trips Gate 27.

**Tasks**:
- [x] Re-derive the occurrence set by grep immediately before editing (the plan-time set is below
      in the Scope Hypothesis, but a sibling may have moved lines, and the description's own
      enumeration was already found incomplete). *(completed: re-derived set matched the plan's
      7-file/9-occurrence Scope Hypothesis exactly)*
- [x] Re-read each occurrence in its surrounding context, not just the matched line, before
      rewording it — a few are structural-model notes whose meaning depends on the sentence around
      them. *(completed)*
- [x] Reword each to name the identifier directly where naming it is the natural phrasing. Leave
      any occurrence where de-identified phrasing is genuinely the clearer wording, and say which
      and why in the phase's completion notes. *(completed: all 9 occurrences reworded; none left
      de-identified)*
- [x] Re-run the lint over the live corpus — 0 violations after rewording is the end-to-end proof
      that the trap is gone. *(completed: 201 checked, 4 exempted, 0 violations, exit 0, via
      CORE_TEST_SUBJECT_MODE=source-store)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 9 occurrences across 7 files, re-derived at plan time by grep against the
live source store — `test-force-phases.sh` (lines 25, 50, 90),
`test-lint-json-channel-discipline.sh` (18), `test-orchestrate-build-dispatch.sh` (9),
`test-orchestrate-suggest-next-batch.sh` (79), `test-reconcile-demote-stranded.sh` (33),
`test-deploy-propagation.sh` (45), and `test-lint-roadmap-batch-proposals.sh` (16). This CORRECTS
the dispatch description's enumeration, which named five of the seven files and gave line 68 for
`test-orchestrate-suggest-next-batch.sh`. Confirm at implementation time by re-running the same
grep over the scan root immediately before editing.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's seven declared paths covers the edit — run at plan time, the selector maps every one of
those paths to real covering suites, leaving none unmapped, and the only behavioral surface a
comment-only edit in these files has is the gate-27 lint verdict those suites assert against the
live corpus.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` - reword three comments to
  name the helpers directly
- `agent-system/extensions/core/scripts/tests/test-lint-json-channel-discipline.sh` - reword the
  structural-model comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - reword the
  hyphenated structural-model reference
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - reword the
  directory-subject explanatory comment
- `agent-system/extensions/core/scripts/tests/test-reconcile-demote-stranded.sh` - reword the
  directory-subject explanatory comment
- `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh` - reword the
  REPO_ROOT-resolution comment
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` - reword the
  structural-model comment

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh
  --verbose` exits 0 with `Total violations: 0` after the rewording — absolute criterion,
  legitimate against the green baseline recorded above.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's seven declared
  paths>` green.
- Each reworded comment reads naturally and names the identifier it refers to; any occurrence
  deliberately left de-identified is named with its reason.

---

### Phase 3: Documentation Clarification, Coupled Index Field, Redeploy and Gate Verification [COMPLETED]

**Goal**: Make `shell-script-testing.md` positively accurate about what check 3 counts, reconcile
the generated `line_count` field the doc edit moves, redeploy the source store, and confirm Gate
27 green on the deployed tree.

**Tasks**:
- [x] Re-read `shell-script-testing.md`'s mandatory-declaration passage (currently around lines
      279-295) immediately before editing. *(completed)*
- [x] Add a short, explicit statement that the lint counts call-shaped sites in command position
      and excludes full-line comments, so a comment naming a helper is not counted. The existing
      "a `common_test_resolve_subject` call with no paired `common_test_declare_subject`" sentence
      becomes accurate as written under the new predicate and needs no correction — the addition
      closes the separate gap that a reader otherwise cannot tell whether comments count.
      *(completed)*
- [x] Regenerate the coupled `line_count` field with the narrowed form (the full
      repo-root-relative path is required; the bare index `entry.path` is refused with exit 2):
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/core/context/standards/shell-script-testing.md`. Confirm
      `index-entries.json`'s entry for `standards/shell-script-testing.md` moved off its plan-time
      value of 1603, and that only that one entry changed. Run this step BEFORE the redeploy — it
      writes to the source store and needs only the already-deployed `scripts/` tree, not a
      redeploy of this task's own edits. *(completed: moved 1603 -> 1611; exactly 1 of 604 entries
      changed)*
- [x] Redeploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh`. *(completed:
      deploy landed; see verification notes for the internal verify-deploy result)*
- [x] Confirm Gate 27 green on the redeployed tree:
      `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 27
      /home/benjamin/.config/nvim`. *(completed: PASS -- 1 check(s), 0 failure(s))*
- [x] Run the scoped touched-path check over this task's own touched paths and record that the
      complete gate set is deferred to the orchestration close. *(completed: attempted
      (2 bounded tries, 300s/560s), mapped to 57 heavy covering suites, timed out mid-run with
      nothing failed in what completed; deferred to the once-per-batch close -- see verification
      notes)*

**Timing**: 45 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/context/standards/shell-script-testing.md` - add the explicit
  statement of what check 3 counts and what it excludes
- `agent-system/extensions/core/index-entries.json` - the generated `line_count` field for the
  standards/shell-script-testing.md entry, moved by the doc edit above and regenerated in this
  same phase
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 27 <repo root>` reports gate 27
  PASS on the redeployed tree. Absolute criterion, legitimate against the green baseline measured
  at starting commit `90bef628a`.
- `index-entries.json`'s `line_count` for `standards/shell-script-testing.md` matches the doc's
  actual line count, and no other entry changed.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this task's touched paths>` green.
- The complete gate set is DEFERRED to the orchestration close (the once-per-invocation batch gate
  stage, `context/contracts/batch-gate-stage.md`), not independently run in this dispatch. This
  phase's own in-dispatch obligation is the scoped touched-path check above plus this explicit
  deferral.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh`
      exits 0 — all cases including the unmodified Case 3 and the new Case 9.
- [ ] The false-positive fixture is confirmed red against the unmodified lint before the fix and
      green after.
- [ ] `bash agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh
      --verbose` exits 0 with 0 violations, both after the predicate change and after the prose
      restoration.
- [ ] Gate 27 green on the redeployed tree via `verify-deploy.sh --only-gate 27`.
- [ ] `verify-touched.sh` green over each phase's own declared paths.
- [ ] The complete gate set runs once at the orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh` — call-shape
  predicate for check 3, rewritten KNOWN LIMITATION block
- `agent-system/extensions/core/scripts/tests/test-lint-subject-resolution-declaration.sh` — new
  false-positive regression case
- Seven test suites under `agent-system/extensions/core/scripts/tests/` — prose restored to name
  the helpers directly
- `agent-system/extensions/core/context/standards/shell-script-testing.md` — explicit statement of
  what check 3 counts and excludes
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count`
- Regenerated deployed `.claude/**` tree

## Rollback/Contingency

Every phase commits independently and the edits are confined to one lint script, its own test
suite, seven test-suite comment blocks, one standards document, and one generated index field.
Reverting means reverting the relevant commits and redeploying — no data migration, no state
transition, nothing irreversible.

If the full-corpus verdict diff in Phase 1 shows a newly-flagged file that is genuinely compliant,
the correct response is to fix the regex forward (the expected cause is a call shape the pattern
does not reach, such as an inline environment-variable prefix) rather than to revert — and to name
that shape in the KNOWN LIMITATION block. If a genuinely-needed call shape cannot be reached by any
regex, the Layer-2 allowlist is the sanctioned escape valve, with a one-line reason.

If a rollback of uncommitted work becomes necessary, take a snapshot first per
`context/contracts/recovery.md`'s rollback rung, which names the exact invocation shape including
its out-of-scope override flag. Do not use the reverting default form as a routine precaution —
concurrent siblings are live on this working tree.
