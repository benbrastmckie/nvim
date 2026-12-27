# Implementation Plan: Let a typed /slice push what it just built

- **Task**: 933 - Let a typed /slice push what it just built
- **Status**: [NOT STARTED]
- **Effort**: 6 hours
- **Dependencies**: 932 (complete), 916 (serialization only)
- **Research Inputs**: specs/933_slice_typed_invocation_pushes_what_it_built/reports/01_slice-stack-push-grant.md
- **Artifacts**: plans/01_slice-typed-push-execution.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

A typed `/slice --stack` or `/slice --pr` currently builds a series and then PRINTS a push line
for the operator to type by hand; neither mode pushes anything itself. This plan adds a fourth
push-grant class (`push_slice_stack`) so a typed `/slice --stack` authorizes the one non-force
push of the landing line it just fast-forwarded, makes `/slice` perform and report the pushes of
both modes inside the same invocation, and brings the rule, contract and registration text into
line before a redeploy. Done when a typed `/slice --stack` ends with the line pushed and no
further typed line; an agent-issued or untyped invocation mints nothing and its push is refused;
a force push and a push of any other branch are refused under the new grant; and both grant
suites cover all three.

### Research Integration

The research report's five findings are carried in directly: the `push_slice_series` mint arm is
the structural precedent for the new arm; the `UserPromptSubmit` hook fires before the agent's
turn, so a build invocation can never mint-and-push for the series it is creating (the
two-invocation shape is structural, not a design choice); the new class belongs in the shared
singleton revocation bucket exactly as every non-series class already does; the remedy-text
dispatcher needs a genuinely new helper because a stack target branch has no distinguishing ref
shape; and `commands/slice.md` is the largest real piece of work, for BOTH modes.

**Premise re-validation (Carried-Figure Discipline).** The dispatch flagged Description line 2
("`/slice` performs the pushes under those grants in the same invocation and reports each
result"). Re-derived against live code at the starting commit, not carried: `grep -n "git
push\|git-push-granted\|/please push" agent-system/extensions/git/commands/slice.md` returns four
hits, all of them printed `/please push <remote> <target-branch>` TEXT (lines 564, 576, 579,
642) and no execution of any kind. The description's line 2 is therefore a requirement to be
built, not a statement of current behavior, and the research's correction stands confirmed. One
further live-code correction to the research itself is recorded under `## Decisions` below: the
`landing_mode` filter must accept BOTH stored spellings, not `"squash"` alone.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided in this dispatch (`roadmap_path` absent); no roadmap consultation
was performed and this plan adds no roadmap entry.

## Goals & Non-Goals

**Goals**:
- A new `push_slice_stack` grant class, minted only by a literally typed `/slice --stack`, for
  one non-force push of the landing line's own branch, bound to the commit the invocation
  fast-forwarded that branch to.
- `/slice` executes the pushes its own invocation authorizes, in both modes, and reports each
  result: success, refusal (guard text verbatim), or non-fast-forward with its remedy.
- A refused or non-fast-forward push is never retried with force, under any code path.
- The rule text, the consent contract, the landing-mode contract and the extension README state
  the new exception; the guard stays the sole enforcer and nothing but a typed `/slice` mints.

**Non-Goals**:
- The force-with-lease push of a rebuilt, already-pushed `--pr` slice keeps its own typed
  `/please push ... --force-with-lease` line (WHAT item 3). Unchanged.
- The once-per-series merge-up and the PR-open step. Unchanged.
- A dedicated revocation bucket for the new class. It joins the existing shared singleton bucket,
  which already carries the system-wide "at most one ad hoc grant live" invariant.
- Any schema change to the series document. `target.remote`, `target.branch`, `work_ref.name` and
  `landing_mode` are all already written by `slice-series.sh`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The series-discovery loop is unfiltered by `landing_mode`, so a repo running one `pr` and one stack series from the same work ref makes BOTH mint arms see 2 matches and refuse | M | M | Filter the new arm by `landing_mode` from the start, accepting both stored spellings; tighten the existing `--pr` arm the same way in the same phase, and cover the dual-mode fixture in `test-please-grant.sh` |
| The remedy-text helper mis-detects an ordinary branch push as a stack landing and recommends `/slice --stack` wrongly | M | M | Scope the helper to the SAME discovery the mint side uses — exactly one in-flight stack-mode series on the current branch whose `.target` equals this exact `(remote, ref)` pair — never a name-shape heuristic |
| An implementation "fixes" a non-fast-forward by appending `--force-with-lease` to the same grant-covered push | H | L | The grant's FORCE field is frozen at `"0"` so it would be refused anyway; the plan states the one remedy (`slice-series.sh merge-up` then a fresh typed line) and Phase 2's verification includes a read-through for any force flag on a grant-covered push path |
| `commands/slice.md` prose asserting "it never pushes" survives the change and becomes false | M | M | Phase 2 corrects the command header sentence; Phase 3 corrects the README's Landing Modes section and the landing-mode contract's own table rows, all declared in `Files to modify` |
| The deployed `.claude/**` tree is stale for every pre-redeploy suite run, so a green suite proves nothing about the edited source | H | H | Every pre-redeploy suite run uses the declared true-read mechanism `CORE_TEST_SUBJECT_MODE=source-store`; the drift gate is deferred by name to Phase 3's redeploy |
| `deploy-headless.sh` returns a non-zero fast-gate verdict for pre-existing, out-of-scope findings and is misread as a landing failure | M | M | The starting-commit baseline below already records this condition; Phase 3's criterion is the LANDING, with each fast-gate finding named and attributed, never a clean fast-gate verdict |

## Decisions

- **Class name `push_slice_stack`.** Reads consistently beside `push_slice_series`, and a
  dedicated class (rather than reusing `push_branch`) is what the task text instructs and what
  the remedy-text dispatcher needs: `push_branch`'s provenance cannot distinguish a `/please
  push`-minted grant from a `/slice --stack`-minted one. The smaller-diff `push_branch`-reuse
  alternative was considered and rejected on that ground.
- **The `landing_mode` filter accepts BOTH `"squash"` and `"stack"`, with absent meaning `"pr"`
  — a correction to the research report.** The report named `"squash"` as "the stored value for
  `--stack`". Live code disagrees: `ss_check_landing_mode` in
  `agent-system/extensions/git/scripts/slice-series.sh` accepts `pr | squash | stack` and
  normalizes `squash|stack` to `squash` only AFTER reading, and `ss_cmd_landing_mode`'s own
  resolution does the same. A mint-side filter testing `== "squash"` alone would silently fail to
  find a document stored with `"stack"`. Both spellings are matched.
- **`git-push-granted.sh`, not a bare `git push`.** Mirrors `/please`'s STEP 4, the one existing
  precedent for agent-executed grant-gated pushing, and inherits its tracking-repoint message and
  audit event. Cost: one `allowed-tools` entry in `commands/slice.md`. The bare-push fallback is
  mechanically sufficient but is not taken.
- **The two-invocation shape is structural.** `hooks/please-grant.sh` is a `UserPromptSubmit`
  hook: it finishes before the agent's turn, so the commit a `--stack` grant must bind to cannot
  exist at mint time on the prompt that performs the first build. The build invocation names the
  next typed line; the next typed `/slice --stack` mints from the already-advanced branch tip and
  pushes in the same turn. No single-invocation build-and-push design is attempted.
- **Scope covers `--pr` as well as `--stack`.** The task Description's own second sentence names
  the `--pr` printed-line gap alongside the `--stack` one, and WHAT item 2 is phrased
  mode-agnostically. The `--pr` side needs no new grant class (`push_slice_series` already exists)
  — only execution and reporting.
- **Four files beyond the dispatch's named EDIT TARGETS are declared.** The dispatch names six;
  this plan adds `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` (where
  `PG_ACTION_CLASSES` lives — the class cannot be registered anywhere else),
  `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` (the research flagged its
  omission explicitly: the consume-side fallback arm is new code with no existing test, and DONE
  WHEN's "the grant suite covers all three" cannot be met from `test-please-grant.sh` alone),
  `agent-system/extensions/git/context/contracts/slice-landing-modes.md` and
  `agent-system/extensions/git/README.md` (both contain sentences this change makes false —
  "The command pushes nothing itself", "Under what grant | the existing closed `push_branch`
  class. No new class", "`--stack` needs no grant class of its own"), plus the two
  `index-entries.json` registration descriptions those edits oblige a review of.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: The `push_slice_stack` grant class, mint and consume [NOT STARTED]

**Goal**: A typed `/slice --stack` mints exactly one non-force grant for the landing line's own
branch, bound to that branch's live tip; `guard-git-push.sh` consumes it; and both grant suites
prove the three refusals DONE WHEN names.

**Tasks**:
- [ ] Register `push_slice_stack` in `PG_ACTION_CLASSES` (`push-grant-lib.sh`), and update the
      `pg_grant_revoke_scoped` bucket comment to name the new class as a SINGLETON-bucket member
      — a regression statement about existing behavior, not a new bucket rule.
- [ ] Add one new helper to `push-grant-lib.sh` — `pg_stack_target_matches REMOTE REF
      [TARGET_REPO]` — returning 0 iff exactly one in-flight series document whose
      `.work_ref.name` resolves to the current branch has a stack-mode `landing_mode` and a
      `.target.remote`/`.target.branch` pair equal to REMOTE/REF. No name-shape heuristic.
- [ ] Add the `--stack` mint arm to `please-grant.sh`'s `/slice[[:space:]]*` case
      (`*" --stack "*) MINT_SOURCE="slice_stack"`), as an own-word match exactly as the `--pr`
      arm already does, resolving the ONE in-flight series for the current branch and filtering
      it by `landing_mode` in `{squash, stack}` (absent means `pr`). `SLICE_MATCHES != 1` mints
      nothing, fail-closed, with the same diagnostic shape the `--pr` arm prints.
- [ ] Set `ACTION_CLASS="push_slice_stack"`, `REMOTE` from `.target.remote`, `REF` from
      `.target.branch`, `FORCE="0"`, and exactly ONE grant (not N — the multiplicity the `--pr`
      arm carries does not apply).
- [ ] Add the `push_slice_stack` branch to `please-grant.sh`'s `HEAD_SHA` resolution: the LIVE
      `refs/heads/<REF>` tip, the same resolution `push_branch` already uses, never
      `pg_series_pinned_commit` — "the commit the invocation fast-forwarded it to" is the
      branch's own tip, not the series' frozen work-ref pin.
- [ ] Add the same `landing_mode` filter to the EXISTING `slice_pr` discovery loop (restricted to
      `pr`), closing the dual-landing-mode ambiguity this task's own addition makes newly
      reachable. This is a separate, second body of work from the new arm above, not a tail of it.
- [ ] Add the consume fallback arm to `guard-git-push.sh`, tried after the plain `push_branch`
      lookup and the existing `push_slice_series` arm both fail, with the same remote/ref/force
      the `push_branch` attempt already computed.
- [ ] Add the remedy-text branch to `guard-git-push.sh`'s refusal dispatcher: before falling
      back to the generic `/please push ...` line, call `pg_stack_target_matches` and, on a
      match, print `/slice --stack` instead.
- [ ] Extend `test-please-grant.sh` with a `push_slice_stack` block mirroring the
      `push_slice_series` block: mint field correctness (class, remote, ref, force, HEAD_SHA =
      the live branch tip), no-series-mints-nothing, ambiguous-mints-nothing, the
      two-landing-modes-on-one-branch fixture (each arm now mints exactly one), an agent-relayed
      `<agent-message ...>` prompt mints nothing, and singleton-bucket participation.
- [ ] Re-read, do not assume obsolete, the existing negative-control loop asserting `/slice
      --stack` mints nothing OF THE `push_slice_series` CLASS in a `pr`-only fixture — it stays
      correct after this change and must keep passing unchanged.
- [ ] Extend `test-guard-git-push.sh` with the consume-side cases: a live `push_slice_stack`
      grant admits exactly ONE non-force push of the bound branch and a second is refused; a
      `--force` and a `--force-with-lease` form are both refused; a push of any other branch is
      refused; and the refusal text names `/slice --stack` for a stack target and the unchanged
      `/please push ...` text for an ordinary branch.

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: roughly +60 lines of hook/library code (one `PG_ACTION_CLASSES` edit, one
new `pg_stack_target_matches` function, one mint arm, one `HEAD_SHA` branch, one consume arm, one
remedy branch) and roughly +200 lines across the two suites. Confirm at implementation time by
measuring the actual diff at HEAD, not by trusting these figures.

**Tier Justification**: the shared grant vocabulary in `push-grant-lib.sh` is consumed by three
hooks and the push wrapper rather than by one module, so the covering check is `bash
agent-system/extensions/core/scripts/verify-touched.sh <this phase's declared paths>`, whose
selector — run ONCE over this phase's whole declared path set — maps it to `test-guard-git-push.sh,
test-please-grant.sh, test-push-grant-consume-once.sh, test-guard-destructive-git.sh,
test-guard-gh-write.sh, test-record-stash-provenance.sh, test-deploy-propagation.sh,
test-lint-hook-registration-paths.sh, test-orchestrate-build-dispatch.sh,
test-postflight-landing-gate.sh, test-solver-offload-provider-seam.sh, test-update-task-status.sh,
test-validate-artifact.sh`, which together reach every consumer of that vocabulary without a full
battery.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - `PG_ACTION_CLASSES` registration,
  the new `pg_stack_target_matches` helper, the revocation-bucket comment
- `agent-system/extensions/git/hooks/please-grant.sh` - the `--stack` mint arm, its `HEAD_SHA`
  branch, and the `landing_mode` filter added to the existing `--pr` arm
- `agent-system/extensions/core/hooks/guard-git-push.sh` - the consume fallback arm and the
  remedy-text branch
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - the new mint-side block
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - the new consume-side block

**Verification**:
- The selector-named suites pass. The deployed tree is stale for every pre-redeploy run, so use
  the declared true-read mechanism:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-guard-git-push.sh,test-please-grant.sh,test-push-grant-consume-once.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh,test-record-stash-provenance.sh,test-deploy-propagation.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-postflight-landing-gate.sh,test-solver-offload-provider-seam.sh,test-update-task-status.sh,test-validate-artifact.sh`.
- **Baseline-relative criterion, measured at the starting commit
  `ba7dc29b218d5768aaeb2bc9c35bed0ec62665cd` on 2026-12-27**: 12 of those 13 suites were green;
  `test-deploy-propagation.sh` was RED (11 assertions passed, 6 failed), every failure rooted in
  `deploy-headless.sh exited 3` with `source-store suite roster lint reported a violation` inside
  that suite's own fixture — while `lint-source-store-suite-roster.sh --verbose` run directly
  against this working tree reports `Total violations: 0` in BOTH its deployed and its
  source-store copy. This suite is therefore held baseline-relative: no NEW failing assertion
  beyond those 6. The other 12 are held absolutely green.
- The deployed-vs-source drift gate is NOT claimed clean here: Phase 3 declares `__WHOLE_TREE__`,
  so that gate is deferred by name to Phase 3's redeploy.

---

### Phase 2: `/slice` performs and reports its own pushes [NOT STARTED]

**Goal**: STEP 5 stops printing a `/please push` line for `--stack`, and STEP 6 actually pushes —
the landing line for `--stack`, each eligible slice branch for `--pr` — reporting every result,
never retrying with force.

**Tasks**:
- [ ] STEP 5, `--stack` block: replace the printed `/please push <remote> <target-branch>` line
      and its undecorated-invocation warning with a short statement that this first-build
      invocation cannot itself push (the mint hook fires before the build) and a `then: /slice
      --stack` line naming the next typed line. STEP 5's "Do not push" instruction is correct
      here and stays.
- [ ] STEP 5, `--pr` block: keep the `grant: /slice --pr` line, and state that the NEXT typed
      `/slice --pr` performs the pushes itself rather than printing lines for the operator.
- [ ] STEP 6, the stack-mode landing push: when this invocation was typed with `--stack`, run
      `bash .claude/scripts/git-push-granted.sh --remote <remote> --ref <target-branch>` and
      report the result inline — success with the new remote SHA; a guard refusal with the guard's
      own stderr printed verbatim; a non-fast-forward with the `slice-series.sh merge-up` remedy
      named, exactly as STEP 5's existing warning text already words it for the manual case.
- [ ] STEP 6, the `--pr` per-slice pushes: for each eligible slice (built, unmerged, whose remote
      ref does not already equal its recorded commit), push `slice/<series_id>/<id>` under the
      grant this invocation's own typed `/slice --pr` minted, one slice at a time, reporting each
      result. A refusal stops that slice only, never the series.
- [ ] A bare `/slice` continue (no flag typed, so nothing minted): print the typed line to run
      instead of attempting a push that would certainly be refused.
- [ ] Leave STEP 6 item 4's rebuild-due, already-pushed slice path exactly as it stands — its own
      typed `/please push ... --force-with-lease` line is deliberately retained (WHAT item 3).
- [ ] Add `Bash(.claude/scripts/git-push-granted.sh:*)` to the `allowed-tools` frontmatter.
- [ ] Correct the command header's "it never pushes and it opens a pull request only in STEP 7"
      sentence to state what is now true: it pushes only what the operator's own typed invocation
      authorizes, under a grant the guard still enforces.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: roughly -35 lines of printed push-line and warning text and +70 lines of
push-execution and result-reporting text, confined to STEP 5 item 5, STEP 6 items 3/4/6/7, the
header paragraph, and the frontmatter. Confirm by reading each named block at HEAD before editing
— in particular that STEP 6 item 4's `--force-with-lease` line is present and left untouched.

**Tier Justification**: `commands/slice.md` is a single command-definition file whose only
executable surface is its `allowed-tools` frontmatter, so the covering check is `bash
agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/git/commands/slice.md`, whose selector maps that one declared path to
`test-batch-admission-lib.sh, test-orchestrate-build-dispatch.sh, test-slice-greenness.sh,
test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 5/STEP 6 push steps, the `allowed-tools`
  frontmatter, and the header's "never pushes" sentence

**Verification**:
- The four selector-named suites pass under the same true-read mechanism:
  `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`.
  **Baseline**: all four were measured green at the starting commit
  `ba7dc29b218d5768aaeb2bc9c35bed0ec62665cd`, so this criterion is absolute, not baseline-relative.
- A diff read-through confirming no edited path appends `--force`, `--force-with-lease`, or any
  other force flag to a grant-covered push, and that STEP 6 item 4's own typed force-with-lease
  line survives verbatim.
- The deployed-vs-source drift gate is NOT claimed clean here: Phase 3 declares `__WHOLE_TREE__`,
  so that gate is deferred by name to Phase 3's redeploy.

---

### Phase 3: Rule, contract and registration text, then the redeploy [NOT STARTED]

**Goal**: Every document that states what `--stack` pushes, under what grant, and by whose hand
matches the behavior Phases 1 and 2 landed; the deployed tree is regenerated from the edited
source store.

**Tasks**:
- [ ] `pr-prohibition.md` §3: add a third scoped-exception bullet naming `push_slice_stack`, its
      mint prefix (a typed `/slice --stack`), its single-grant (not N-per-prompt) shape, and its
      binding to the landing line's own live tip. Separately, re-read §5's `/slice` paragraph
      against the new behavior and record a stated conclusion about whether its sentences still
      hold.
- [ ] `push-consent-relay.md`: add `push_slice_stack` to the "Generalizes to Every Grant Class"
      enumeration. No mechanism change and no new section — that document's own thesis is that the
      relay needs no per-class special case.
- [ ] `please.md`: add one short note that the landing push of an in-flight stack-mode series is
      authorized by typing `/slice --stack`, and that `/please push <remote> <branch>` remains
      available and unchanged for every other branch push.
- [ ] `slice-landing-modes.md`'s `--stack` table: rewrite the "Who pushes it" and "Under what
      grant" rows (both currently assert the operator pushes by hand under the existing closed
      `push_branch` class, with "No new class"), re-check the "How many typed lines per series"
      row against the new flow, and re-word the "Why no force push can arise" paragraph where it
      rests on "the command pushes nothing itself".
- [ ] `git/README.md`: correct the "Landing Modes" section (`--stack` no longer "push nothing ...
      and end with one typed push line for the target"; `--stack` no longer "needs no grant class
      of its own") and the `hooks/please-grant.sh` bullet's parenthetical, which enumerates the
      mint prefixes and omits `/slice --stack`.
- [ ] Registration-description review, with a STATED CONCLUSION for each rather than a default
      assumption: `agent-system/extensions/git/index-entries.json`'s `summary` for
      `contracts/slice-landing-modes.md` (it enumerates the per-mode "what is pushed, by whom,
      under what grant" answers this phase rewrites) and
      `agent-system/extensions/core/index-entries.json`'s `summary` for
      `standards/push-consent-relay.md`. Both are read against the new content before any
      "no registration change required" is recorded.
- [ ] Redeploy: `bash .claude/scripts/deploy-headless.sh`, which also auto-repairs each edited
      context file's derived `line_count` in `index-entries.json`.

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: five prose/markdown files plus two `index-entries.json` registration
entries; the `--stack` typed-lines-per-series count stays ONE (the operator still types one line
per landing — it is `/slice --stack` instead of `/please push ...`), so that table row is expected
to need re-wording rather than a changed number. Confirm by reading the row before editing. The
contingency path `agent-system/extensions/git/context/contracts/slice-greenness-check.md` is
touched ONLY if its `/please push` reference asserts the stack landing path rather than merely
naming the printed line generically — read it and decide before editing it.

**Files to modify**:
- `agent-system/extensions/core/rules/pr-prohibition.md` - §3's third scoped-exception bullet;
  §5's `/slice` paragraph re-read with a stated conclusion
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - the grant-class
  enumeration
- `agent-system/extensions/git/commands/please.md` - one note pointing a stack landing push at the
  typed slice-stack line instead
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - the `--stack` table's
  push/grant/typed-line rows and the no-force-push paragraph
- `agent-system/extensions/git/README.md` - the Landing Modes section and the mint-prefix
  parenthetical
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` - contingency path per
  the Scope Hypothesis above; may not be touched
- `agent-system/extensions/git/index-entries.json` - registration-summary review target for the
  rewritten landing-modes contract (stated conclusion required), plus the coupled derived
  line_count for every git-extension context file this plan edits
- `agent-system/extensions/core/index-entries.json` - registration-summary review target for the
  rewritten push-consent-relay enumeration (stated conclusion required), plus the coupled derived
  line_count for every core-extension context file this plan edits
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten as a side effect of `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this plan's touched paths passes, including the
  deployed-vs-source drift gate deferred here from Phases 1 and 2. The same baseline-relative
  carve-out recorded in Phase 1 applies to `test-deploy-propagation.sh`: no NEW failing assertion
  beyond the 6 measured at `ba7dc29b218d5768aaeb2bc9c35bed0ec62665cd`.
- The redeploy LANDED. `deploy-headless.sh` may return a non-zero fast-gate verdict for
  pre-existing, out-of-scope findings (the starting-commit baseline already shows the roster-lint
  path returning exit 3 inside the propagation suite's fixture); a `RESULT=landed_verify_red`
  whose findings are each named and attributed to something outside this plan's own `file_scope`
  satisfies this criterion, while a failure to land does not.
- Under `/orchestrate`, the complete gate set is explicitly deferred to the orchestration close
  (Move 4) and is never invoked as this phase's own criterion. A standalone, non-orchestrated run
  of this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.
- `grep -rn 'please push <remote> <target-branch>' agent-system/extensions/` returns no hit that
  this plan has not deliberately retained and named.

## Testing & Validation

- [ ] A typed `/slice --stack` on an in-flight stack series ends with the landing line pushed, and
      prints no further typed line for the operator.
- [ ] An agent-issued invocation (an `<agent-message ...>`-wrapped prompt) and an untyped/bare
      `/slice` mint nothing, and a push attempted under either is refused by `guard-git-push.sh`.
- [ ] A force push under a live `push_slice_stack` grant is refused.
- [ ] A push of any branch other than the one the grant names is refused.
- [ ] `test-please-grant.sh` covers the mint side of all three refusals plus the field
      correctness and the dual-landing-mode fixture.
- [ ] `test-guard-git-push.sh` covers the consume side of all three refusals plus the remedy text.
- [ ] A typed `/slice --pr` on a built series pushes each eligible slice branch and reports each
      result; a rebuilt, already-pushed slice still prints its own typed force-with-lease line.
- [ ] A non-fast-forward push is reported with the `merge-up` remedy and is never retried with
      force.
- [ ] No deliverable file outside `specs/**` gained a task-number reference or record-versioning
      language.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - `push_slice_stack` registered;
  `pg_stack_target_matches` added
- `agent-system/extensions/git/hooks/please-grant.sh` - the fifth mint source
- `agent-system/extensions/core/hooks/guard-git-push.sh` - the new consume arm and remedy branch
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh`,
  `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - the new coverage
- `agent-system/extensions/git/commands/slice.md` - push execution and reporting in both modes
- `agent-system/extensions/core/rules/pr-prohibition.md`,
  `agent-system/extensions/core/context/standards/push-consent-relay.md`,
  `agent-system/extensions/git/commands/please.md`,
  `agent-system/extensions/git/context/contracts/slice-landing-modes.md`,
  `agent-system/extensions/git/README.md` - the stated exception
- `agent-system/extensions/git/index-entries.json`,
  `agent-system/extensions/core/index-entries.json` - reviewed registration descriptions and
  regenerated line counts
- A regenerated deployed `.claude/` tree and `.claude-extensions.json`

## Rollback/Contingency

Each phase is one scoped commit, so `git revert` of a single phase's commit restores that
surface independently: Phase 1's revert removes the class entirely (no grant of it can then be
minted or consumed, and the guard falls back to its prior refusal text), Phase 2's revert
restores the printed push lines, and Phase 3's revert restores the prose plus the prior deployed
tree. The three reverts compose in any order because the later phases only describe or redeploy
what Phase 1 added. No state, schema or persisted document changes, so no data migration is at
risk; a live grant minted before a revert simply expires unconsumed. If an uncommitted rollback
is needed mid-phase, take the snapshot first per `context/contracts/recovery.md`'s rollback rung.
