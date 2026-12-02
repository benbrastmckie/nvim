# Implementation Plan: Task #513

- **Task**: 513 - Mechanically detect a plan phase that closed without its own commit
- **Status**: [IMPLEMENTING]
- **Effort**: 5.75 hours
- **Dependencies**: 418, 446, 449, 479 — all four terminal (`[COMPLETED]`, archived). Verified by
  the research report against `specs/state.json`; none of their landed work touched this plan's
  declared files in a conflicting way. No re-declaration needed.
- **Research Inputs**: specs/513_phase_commit_boundary_mechanical_check/reports/01_phase_commit_boundary_detection.md
- **Artifacts**: plans/01_phase-commit-boundary-detector.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `bd286b581`

## Overview

`skill_corroborate_phase_counts` (`scripts/skill-base.sh`) gains a per-phase commit-boundary
check: for every phase heading the plan marks closed, assert that a commit whose **subject**
matches the sanctioned closing shape for that phase exists, and that it is reachable from an
expected ref the function now takes as an optional fifth argument (default `HEAD`). Three
outcomes per phase — `ok`, `missing`, `wrong-branch` — with every non-`ok` outcome surfaced on
the function's existing stderr diagnostic channel and recorded durably through
`system-defect-record.sh`. The function's single documented stdout line is unchanged in shape, so
no call site is edited and no contended file is touched.

The detection is advisory end to end. No blocking refusal is introduced anywhere, which satisfies
the acceptance bar's refusal clause vacuously: there is nothing to justify because nothing can
strand verified-green work. The realistic value is a named, counted deviation the next dispatch
and the operator can see — never prevention, since a detection firing at postflight-adjacent time
cannot un-coalesce a commit that already landed.

### Research Integration

Four research decisions are adopted unchanged: siting inside `skill_corroborate_phase_counts`
(not a new standalone script, not an edit to the contended postflight script); subject-only
matching, with `--grep` permitted only as a performance pre-filter whose hit is never the
decision; the optional expected-ref parameter as the fifth positional slot; and the
whole-`specs/`-tree-gitignored skip gated on `specs_tree_is_gitignored` alone.

Two research conclusions are corrected at plan time (see Carried-Figure Re-measurement below).
One forces a structural change to the plan: the report's chosen surfacing channel does not exist
yet, so Phase 1 creates it before anything can use it.

### Carried-Figure Re-measurement

Both of the research report's load-bearing measurements were re-derived at `bd286b581` rather
than carried, and one is materially wrong.

| Claim | Source | Re-measured at `bd286b581` | Verdict |
|---|---|---|---|
| This store carries **zero** coalesced `phase N-M` commits | research report | **72** subject-anchored (`git log --format=%s --all \| grep -cE '^task [0-9]+ phase [0-9]+-[0-9]+:'`); **132** by the report's own `--grep` form | **WRONG** |
| Consumer repository: 139 coalesced across 84 distinct tasks | research report | 127 across 79 distinct tasks (subject-anchored) | moved; direction as expected |
| This store: 4,991 conforming closing / 183 sub-step commits | research report | 4,809 conforming closing / 183 sub-step | moved slightly |
| `skill_corroborate_phase_counts` never reads git history | research report | confirmed — the function body contains no `git` invocation | unchanged |
| The function's stdout line is parsed by no caller beyond the documented three fields | research report | confirmed | unchanged |
| `phase-closure.md` line_count 234; `system-defect-discrimination.md` line_count 644 | `index-entries.json` | both exact against `wc -l` | unchanged, and both will move |

The description's non-numeric hard claims were checked too, and each holds as stated: the
observed instance's two phases genuinely cannot now be separated without rewriting the file (a
history rewrite, barred while other writers are live); a message scan genuinely cannot see the
undeclared shape, which is why the delivered check cross-checks closed-phase markers against
per-phase commits rather than reading messages alone; `(c)` (prose in the closure contract) is
genuinely a complement and never a substitute, which is why it is Phase 4 and not the
deliverable; and the nearest adjacent mechanism genuinely does not cover this shape, because it
reads a commit that fired and returned an error, whereas here no commit was attempted at all and
no exit code exists to surface.

The consequence of the first row is substantive: the report's "0 false positives expected here"
premise does not hold, and this store is a **positive-case** population as well as the consumer
repository. The validation phase therefore measures both repositories rather than treating this
one as a negative control.

The second correction is the surfacing channel. The report specifies a `system-defect-record.sh`
call, but that script validates `--defect-class` against a **closed seventeen-value enum** and
exits 1 on an unknown value. No existing member names this shape. Under the house
`|| echo "Note: ... (non-fatal)"` idiom the finding would be swallowed — reproducing exactly the
silence this work exists to end. The enum extension is therefore a prerequisite, not scope creep,
and is sanctioned by the discrimination document's own clause ("a closed, extensible list —
extending it is a future task's decision, not silently done by a detection site") and by the two
documented prior instance additions.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the dispatch context; no roadmap consultation was performed and
no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- A mechanical check that, given a plan phase marked closed with no commit of its own, names that
  deviation with no agent self-report anywhere in the path.
- The same single check answers commit **branch target**: a conforming commit that exists but is
  not reachable from the expected ref is reported as its own finding class, distinct from "no
  commit at all".
- Subject-only matching, so a squash commit listing several phases in its body cannot produce a
  false `ok`.
- An expected-ref parameter (default `HEAD`) so a branch-aware caller can pass a resolved work
  branch instead of relying on ambient `HEAD`.
- A documented precondition that the check reads a pre-squash ref, since per-phase commits are
  absent from a post-squash integration branch by design.
- A phase whose changes were entirely gitignored `specs/` paths is not counted as missing a
  commit.
- An eighteenth Signal A instance so the finding has a durable home rather than an ephemeral
  stderr line.
- Delivered coverage stated explicitly against Shape 1 (declared, message-visible coalescing) and
  Shape 2 (undeclared: no commit at all, or a wrong-branch commit), with any uncovered shape
  named.
- The third direction — phase **coalescing**, which neither existing marker/commit synchrony
  direction covers — stated in the phase-closure contract alongside the two that exist.

**Non-Goals**:
- No change to the one-commit-per-phase rule itself, in `context/standards/git-staging-scope.md`
  or `rules/git-workflow.md`. The rule is correct and unchecked; the check must not restate,
  relax, or re-derive it.
- No history rewrite to separate any already-coalesced commit, in either repository.
- No retroactive issue-log backfill for unreported instances.
- No change to the two existing marker/commit synchrony directions, and none to the
  `[PARTIAL]`/`[BLOCKED]` status machinery.
- No blocking refusal at the phase-commit boundary. Stranding verified-green work is a worse
  failure than the deviation it would prevent.
- No edit to `scripts/orchestrate-cycle-postflight.sh`, its test suite, or
  `scripts/orchestrate-stage5-gates.sh`. The design is chosen specifically so no call site needs
  touching; those files are claimed by concurrent siblings this same cycle.
- No new positive predicate in `scripts/lib/commit-attribution-lib.sh`. That library's own header
  names an allow-list as "the one shape this library must never become", because its fail-open
  direction is toward counting. This check's direction is the opposite, so the predicate lives
  beside its one consumer instead.
- No whole-tree regeneration phase. The deployed `.claude/` tree is reconciled by
  `/orchestrate`'s own deploy-checkpoint step, not by a phase here, so this plan declares no
  `__WHOLE_TREE__` claim.
- Not the adjacent per-phase generated-surface regeneration question, which is owned elsewhere.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A plan revision reusing phase numbers makes an older same-numbered commit satisfy the subject match, masking a genuine missing-commit case | M | M | Accepted and documented, matching `commit-attribution-lib.sh`'s own recorded residual. Fail-open toward "found" is correct for an advisory detector; fail-closed would fire on every legitimately revised plan. Closing it needs a `dispatch_seq`-bearing commit-message primitive this work does not introduce. |
| The `git log --all` scan slows a per-cycle postflight path | L | L | The candidate scan is captured ONCE per call, not once per phase, and the per-phase loop runs only over closed headings (single digits per task). An equivalent `git log --grep` cost is already paid at the same call-site family by `commit_attribution_count`. |
| The gitignore skip is coarse — it disables the whole check for a wholly-ignored `specs/` tree | L | L | Accepted deliberately. The alternative (reconstructing per-phase change sets from `progress/`, documented Ephemeral) is unreliable. The skip emits a named not-applicable notice rather than silence, so a reader can tell "skipped" from "clean". |
| Extending the Signal A enum touches two files beyond the dispatch's declared scope | M | certain | Sanctioned by the discrimination document's own extensibility clause and two prior precedents. Neither file is claimed by any concurrent sibling this cycle (siblings claim `orchestrate-cycle-postflight.sh`, `git-commit-scoped.sh`, `git-staging-scope.md`, `validate-artifact.sh`, `plan-format.md`, `lint-agent-contracts.sh`, `common.sh`, and extension test suites). |
| Editing two indexed context files moves `wc -l` and breaks the blocking `line_count` truth check | H | certain | `index-entries.json` is declared in BOTH phases that edit an indexed context file, and each of those phases runs `generate-context-line-counts.sh --write` as its own step. The check (`check-extension-docs.sh` Rule R) defaults to `hard`, i.e. blocking, so this cannot be deferred. |
| The new fixtures cannot fail against unmodified code, proving nothing | H | L | Phase 3 authors its end-to-end fixtures BEFORE the wiring lands and records the observed red verdict verbatim as the phase's own evidence. `Commit Mode: atomic-batch` is declared so the expected-red intermediate state is pre-declared rather than ad hoc, and only one commit lands. |
| The suites resolve the DEPLOYED `skill-base.sh`, so a source-store edit appears untested | M | certain | Every phase's suite invocation carries `CORE_TEST_SUBJECT_MODE=source-store`, the sanctioned override that makes `common_test_resolve_subject` resolve the source-store copy. Both forms were confirmed green at the starting commit. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Eighteenth Signal A instance [COMPLETED]

**Goal**: Give the finding a durable, validated home before any detector tries to write one.
`system-defect-record.sh` accepts a new `--defect-class` value, and the discrimination document
names the instance in both the places it owns.

**Tasks**:
- [x] Re-read `scripts/system-defect-record.sh`'s enum `case` block and its usage text, and
      `context/patterns/system-defect-discrimination.md`'s Signal A table, Class (a) registry, and
      the paragraph introducing the most recent prior instance — a concurrent sibling may have
      changed any of them since this plan was authored. *(completed)*
- [x] Add `PHASE_COMMIT_BOUNDARY_ELIDED` to the enum `case` block in
      `scripts/system-defect-record.sh`, and to the usage/`--help` text's class list. Update the
      two cardinality words in that script (the `--defect-class` description and the invalid-value
      error message) from seventeen to eighteen. *(completed: measured 3 cardinality-word lines,
      not 2 as hypothesized -- all 3 updated; see progress notes)*
- [x] Add a Signal A table row to `context/patterns/system-defect-discrimination.md` defining the
      instance: a plan phase whose heading is marked closed has no commit whose **subject** matches
      that phase's sanctioned closing shape, or has one that is not reachable from the expected
      ref. Name the detecting site. *(completed)*
- [x] Add the Class (a) registry row for the new site (`scripts/skill-base.sh`, detecting site
      `skill-base-phase-commit-boundary`), stating that Signal B is deliberately unresolved
      (`--attributed-path "unresolved:scripts/skill-base.sh"`), on the precedent already set by
      `hooks/validate-handoff-location.sh`'s two calls, because the function receives no
      agent identity. *(completed)*
- [x] Add the named-instance paragraph in the document's own house style for a new instance,
      including the explicit sentence that no pre-existing instance was reworded or reinterpreted
      to cover this shape. Update that document's own cardinality wording where it states the
      count. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` and
      review the diff: only `line_count` values may have changed. *(completed: line_count 644 ->
      668 for system-defect-discrimination.md; nothing else changed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/system-defect-record.sh agent-system/extensions/core/context/patterns/system-defect-discrimination.md agent-system/extensions/core/index-entries.json` covers this phase's whole declared set, selecting exactly test-context-reachability.sh, test-deploy-orphans.sh, test-handoff-dispatch-identity.sh, test-index-entries-schema.sh, test-install-uninstall-extension.sh, test-manifest-scripts-sync.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh, test-roadmap-command-registration.sh, test-system-defect-record-signal-b.sh and test-validate-handoff-location.sh — measured by one `suite_selection_select` call over the full declared set, not composed per path.

**Scope Hypothesis**: the enum has exactly seventeen members today and is spelled in exactly two
places inside `scripts/system-defect-record.sh` (the `case` block and the usage text), with the
cardinality word appearing in two further lines of that same file; the discrimination document
carries the vocabulary in exactly three places (Signal A table, Class (a) registry, named-instance
prose). Confirm by `grep -n 'HANDOFF_VALIDATION_FAILED\|seventeen'` across both files before
editing, and correct the task list in place if the count differs.

**Files to modify**:
- `agent-system/extensions/core/scripts/system-defect-record.sh` - enum `case` member, usage text, two cardinality words
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` - Signal A row, Class (a) registry row, named-instance paragraph, cardinality wording
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the edited context file (coupled generated surface; the check that detects its drift is blocking)

**Verification**:
- `bash agent-system/extensions/core/scripts/system-defect-record.sh --defect-class PHASE_COMMIT_BOUNDARY_ELIDED --detecting-site "manual-smoke" --message "smoke" --attributed-path "unresolved:scripts/skill-base.sh"` exits 0 (or reports a `SUPPRESSED:` dedup outcome), never the invalid-class error — and the same call with a deliberately misspelled class still exits 1.
- `grep -c 'PHASE_COMMIT_BOUNDARY_ELIDED' agent-system/extensions/core/scripts/system-defect-record.sh` is at least 2.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` (check mode, no `--write`) exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths passes cleanly (13 of 13 suites, 0 failed) — this narrowed set was measured green at the starting commit, so the criterion is absolute, not baseline-relative.

---

### Phase 2: Positive closing-subject predicate and per-phase commit resolver [COMPLETED]

**Goal**: The two new primitives exist in `scripts/skill-base.sh`, with their own direct fixtures,
but are wired into nothing. The phase is behaviour-neutral by construction: no existing function
changes.

**Tasks**:
- [x] Re-read `scripts/skill-base.sh` around `skill_corroborate_phase_counts` and
      `scripts/tests/test-corroborate-phase-counts.sh`'s helper block immediately before editing. *(completed)*
- [x] Add `skill_phase_closing_subject_matches <task_number> <phase_number> <subject>` to
      `scripts/skill-base.sh`: returns 0 only when the subject matches the sanctioned closing shape
      `task {N} phase {P}: ` exactly, colon-anchored. Document in the function header that the
      colon anchor is what structurally excludes both the sanctioned per-objective sub-step form
      `task {N} phase {P}.{O}: {objective}` and the coalesced form that motivates this work — the
      latter matches neither of its constituent phase numbers, which is precisely how a strict test
      detects it with no special-casing. Document why the predicate is NOT in
      `commit-attribution-lib.sh`: that library's header forbids an allow-list shape because its
      fail-open direction is toward counting, and this predicate's direction is the opposite. *(completed)*
- [x] Add `skill_phase_commit_boundary_check <repo_root> <task_number> <plan_path> <expected_ref> <log_prefix>`
      to `scripts/skill-base.sh`, resolving `scripts/lib/specs-ignore-lib.sh` and
      `scripts/lib/phase-heading-patterns.sh` through the same deploy-tree-first / source-store
      candidate loop the neighbouring functions already use, and returning 0 unconditionally.
      Behaviour, in order:
      1. If `specs_tree_is_gitignored "$repo_root"` succeeds, emit one named
         `not applicable -- specs tree wholly gitignored` notice on stderr and return 0 without
         examining any phase. Document in the header that this is the only posture under which a
         genuine closing-commit attempt yields no commit at all, because the closing commit's
         staging set always includes the plan file itself.
      2. Enumerate closed phase numbers from `plan_path` via `PHASE_HEADING_DONE_ERE` and
         `extract_phase_number`.
      3. Capture the candidate set ONCE with
         `git -C "$repo_root" log --all --format='%H %s' --extended-regexp --grep="^task ${task_number} phase "`,
         treating the `--grep` hit as a performance pre-filter only.
      4. Per closed phase, re-test each candidate's own subject text with
         `skill_phase_closing_subject_matches` — never trusting the `--grep` hit — then classify:
         no matching candidate is `missing`; matching candidates none of which satisfy
         `git -C "$repo_root" merge-base --is-ancestor <sha> "$expected_ref"` is `wrong-branch`;
         otherwise `ok`.
      5. Emit one stderr line per non-`ok` phase, naming the task number, the phase number, the
         finding class, and the expected ref. Emit nothing for an `ok` phase.
      Leave the `system-defect-record.sh` call out of this phase — it arrives with the wiring. *(completed)*
- [x] Document in the function header that the check reads a **pre-squash** ref: after a squash
      landing, per-phase commits are absent from the integration branch by design, so a post-squash
      ref would report every phase `missing`. State that the function cannot enforce this and the
      caller supplies a still-valid ref. *(completed)*
- [x] Extend `scripts/tests/test-corroborate-phase-counts.sh` with direct fixtures for both new
      functions, never replacing an existing fixture: the predicate accepts the conforming closing
      subject; rejects the sub-step form; rejects the coalesced form for both constituent phase
      numbers; and does not confuse a one-digit phase with a two-digit one sharing its prefix. For
      the resolver, build a throwaway git repository under the suite's own `WORKDIR` using the
      `mktemp -d` + EXIT-trap pattern this suite already uses, and assert `ok`, `missing`, and
      `wrong-branch` each resolve correctly, including the case where passing the side branch
      itself as the expected ref turns a `wrong-branch` into an `ok`. *(completed: Fixtures L/M,
      wrapped in a task-ref-ok marker since the literal commit-subject strings under test trigger
      the task-reference pattern by shape, independent of digit value)*
- [x] Add the subject-only regression guard: a commit whose **body** mentions a phase while its
      subject does not must not yield `ok`. *(completed: Fixture M's phase-4 case)*
- [x] Do NOT fixture the wholly-gitignored-`specs/` skip. That branch is validated by reading
      `scripts/git-commit-scoped.sh`'s all-ignored classification and `rules/git-workflow.md`'s
      skip-is-not-a-gap paragraph, and recording that reading — reproducing a gitignored-repo
      commit flow in a fixture is explicitly out of scope. *(completed: read both; Fixture N only
      confirms the resolver's own early-return notice, not a reproduction of the commit flow)*
- [x] Record in the resolver's header that the expected-ref parameter exists so a branch-aware
      caller can pass a resolved work branch; name the parameter and its default, not any
      prospective caller. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase changes no existing function in `scripts/skill-base.sh` and
leaves both new functions unreachable from any caller, so its behavioural blast radius is zero.
Confirm by `git diff` showing only additive hunks outside every existing function body, and by the
suite's pre-existing 34 assertions all still passing unchanged alongside the new ones.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/skill-base.sh agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` covers both declared paths, selecting exactly test-corroborate-phase-counts.sh, test-force-phases.sh, test-gate-out-derived-staleness.sh, test-gate-out-repair-reporting.sh, test-gate-out-self-attribution.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh, test-lint-task-lookup-adoption.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-build-aux-dispatch.sh, test-orchestrate-build-dispatch.sh, test-orchestrate-close-status-bind.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh, test-orchestrate-unwind-dispatch.sh, test-postflight-marker-schema.sh, test-skill-base-lifecycle.sh, test-update-task-status.sh and test-validate-handoff.sh (one `suite_selection_select` call over the full declared set), and the edit adds only new, unwired functions — no existing signature or behaviour changes, so there is no cross-module surface a stricter tier would reach.

**Files to modify**:
- `agent-system/extensions/core/scripts/skill-base.sh` - two new functions, wired into nothing
- `agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` - new direct fixtures for both

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` exits 0, with the pass count strictly greater than the 34 recorded at the starting commit and zero failures.
- `bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` (deployed-subject default) still exits 0 with 34 passed, confirming the unredeployed tree is unaffected.
- `bash -n agent-system/extensions/core/scripts/skill-base.sh` exits 0; `shellcheck` reports no new finding relative to the baseline recorded under Testing & Validation.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over both declared paths reports no new failing suite relative to that same baseline.

---

### Phase 3: Wire the check into the corroborator, red-first [COMPLETED]

**Goal**: `skill_corroborate_phase_counts` takes an optional fifth expected-ref argument, invokes
the resolver, and records every non-`ok` finding durably. Its stdout line is byte-identical in
shape and no call site is edited.

**Tasks**:
- [x] Re-read `scripts/skill-base.sh` and `scripts/tests/test-corroborate-phase-counts.sh`
      immediately beforehand. *(completed)*
- [x] **Red first**: author the end-to-end fixtures BEFORE the wiring. In a throwaway git
      repository under `WORKDIR`, commit a single coalesced `task {N} phase 1-2: ...` subject
      against a two-phase plan with both phases `[COMPLETED]`, then assert that
      `skill_corroborate_phase_counts` emits the boundary finding for BOTH phase 1 and phase 2.
      Add a companion fixture asserting that a conforming per-phase commit emits no finding, and
      one asserting the function's stdout line is unchanged in shape whether or not a finding
      fired. Run the suite, capture the failing output verbatim, and record it in this phase's
      progress notes as the red-first evidence. *(completed: Fixtures O/P/Q; red evidence recorded
      in progress/phase-3-progress.json -- 49 passed, 2 failed, both Fixture O assertions)*
- [x] Add the fifth positional parameter `expected_ref` to `skill_corroborate_phase_counts`,
      defaulting to `HEAD` when absent or empty. Extend the function's header block to document it
      and to state that no existing caller passes a fifth argument, so every call site's behaviour
      is byte-for-byte preserved. *(completed)*
- [x] Call `skill_phase_commit_boundary_check` from `skill_corroborate_phase_counts` after the
      counts are computed and before the stdout line is echoed, passing the repository root,
      `task_number`, `plan_path`, the resolved `expected_ref`, and `log_prefix`. Guard the call so
      it cannot change `_cpc_rc` or either count, and so a failure inside it cannot propagate:
      the corroborator's contract is unchanged. *(completed: repo_root is $SKILL_REPO_ROOT, the
      file's own pre-existing ambient export)*
- [x] Add the `system-defect-record.sh` call, one per non-`ok` phase, inside
      `skill_phase_commit_boundary_check`: `--defect-class PHASE_COMMIT_BOUNDARY_ELIDED`,
      `--detecting-site "skill-base-phase-commit-boundary"`, `--task "$task_number"`,
      `--attributed-path "unresolved:scripts/skill-base.sh"`, a one-line `--message`, and
      `--extra-detail-json` carrying the phase number, the finding class, and the expected ref.
      Use the same non-fatal `>/dev/null 2>&1 || echo "Note: ... (non-fatal)" >&2` idiom the two
      existing recorder calls in this file already use. *(completed)*
- [x] Re-run the end-to-end fixtures and confirm they now pass; confirm the previously-recorded
      red output is gone. *(completed: 51 passed, 0 failed, both Fixture O assertions now pass)*
- [x] Confirm by reading each of the three call sites (two in
      `scripts/orchestrate-cycle-postflight.sh`, one in `scripts/orchestrate-stage5-gates.sh`) that
      none needs editing, and record that reading. Do not edit those files. *(completed: confirmed
      via grep -- lines 876/971 and 192 respectively, 3 or 4 positional args each, none passes a
      5th; git diff --stat confirms neither file appears in the diff)*

**Timing**: 1.75 hours

**Depends on**: 1, 2

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: the function's arity changes and its callers span `orchestrate-cycle-postflight.sh` and `orchestrate-stage5-gates.sh`, so `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/skill-base.sh agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` is the covering check, selecting exactly test-corroborate-phase-counts.sh, test-force-phases.sh, test-gate-out-derived-staleness.sh, test-gate-out-repair-reporting.sh, test-gate-out-self-attribution.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh, test-lint-task-lookup-adoption.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-build-aux-dispatch.sh, test-orchestrate-build-dispatch.sh, test-orchestrate-close-status-bind.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh, test-orchestrate-unwind-dispatch.sh, test-postflight-marker-schema.sh, test-skill-base-lifecycle.sh, test-update-task-status.sh and test-validate-handoff.sh (one `suite_selection_select` call over the full declared set) — which includes the enumerated direct dependents this tier requires.

**Scope Hypothesis**: exactly three call sites of `skill_corroborate_phase_counts` exist (two in
`scripts/orchestrate-cycle-postflight.sh`, one in `scripts/orchestrate-stage5-gates.sh`), and none
passes a fifth positional argument. Confirm by
`grep -rn 'skill_corroborate_phase_counts' agent-system/extensions/core/` before adding the
parameter; if a fourth call site exists or any site already passes five arguments, stop and revise
the parameter's position rather than shifting a caller's semantics.

**Files to modify**:
- `agent-system/extensions/core/scripts/skill-base.sh` - fifth parameter, the guarded call, the recorder calls
- `agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` - end-to-end fixtures, authored red first

**Verification**:
- The red-first evidence is recorded: the end-to-end coalesced-boundary fixture was observed FAILING against the unwired code, with the output captured verbatim, before the wiring landed.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` exits 0 with zero failures and a pass count greater than Phase 2's.
- The stdout-shape fixture passes: the line is still `phases_completed=<int> phases_total=<int> plan_markers_verified=<true|absent>` whether or not a boundary finding fired.
- `git diff --stat` touches exactly the two declared paths — neither `orchestrate-cycle-postflight.sh` nor `orchestrate-stage5-gates.sh` nor either of their suites appears.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over both declared paths reports no new failing suite relative to the baseline recorded under Testing & Validation.

---

### Phase 4: Real-history validation and the third-direction statement [COMPLETED]

**Goal**: The check is measured against both repositories' actual history, its coverage is stated
explicitly against Shape 1 and Shape 2 with any uncovered shape named, and the phase-closure
contract records phase coalescing as the third direction neither existing direction covers.

**Tasks**:
- [x] Re-derive both populations live rather than carrying any figure from this plan or the
      research report, subject-anchored in both repositories:
      `git log --format=%s --all | grep -cE '^task [0-9]+ phase [0-9]+-[0-9]+:'` and the
      distinct-task count derived from the same selection, for this repository and for the consumer
      repository named in the task record. *(completed: this repo 72/63, consumer repo 127/79 --
      see progress/phase-4-progress.json)*
- [x] Drive the delivered check over a sample of real closed-phase plans in each repository and
      confirm: it reports the coalesced population; it does NOT fire on a conforming
      `task {N} phase {P}:` commit; and it does NOT fire on the sanctioned per-objective sub-step
      form `task {N} phase {P}.{O}: {objective}`. Record the measured numbers and the sampling
      method. *(completed: real samples from both repositories confirmed all three properties --
      see progress/phase-4-progress.json for the full sampling method and results)*
- [x] Re-read `context/contracts/phase-closure.md`'s `## Marker/commit synchrony is bidirectional`
      section immediately beforehand. *(completed)*
- [x] Add the third-direction statement to that section: a commit carrying one phase's marker
      promotion together with the NEXT phase's work satisfies promotion-on-commit literally while
      still coalescing two phase boundaries into one commit, so neither existing direction covers
      it. Name the detecting function and its three finding classes, and state the pre-squash-ref
      precondition and the wholly-gitignored-`specs/` skip. State the coverage honestly: Shape 1
      and Shape 2 are both covered; the same-numbered-phase-across-a-plan-revision case is NOT
      covered and is named as such. Do not restate, relax, or re-derive the one-commit-per-phase
      rule — cite its owning file and section heading instead. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` and
      review the diff: only `line_count` values may have changed. *(completed: line_count 234 ->
      261 for phase-closure.md; nothing else changed)*
- [x] Re-check the four dependency edges' current status and record, without acting on them, that
      they remain terminal and cost nothing. *(completed: all four remain archived/terminal)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: the coalesced population at this plan's authoring commit was 72 in this
repository and 127 across 79 distinct tasks in the consumer repository, both subject-anchored.
These are hypotheses, not facts, and both will have moved by implementation time — re-derive each
with the commands in the first task above and record the measured values rather than citing these.
This phase's edits are confined to one contract file plus the regenerated `line_count` for it; no
further file is expected to change.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/phase-closure.md` - the third-direction statement and the honest coverage statement
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the edited contract file (coupled generated surface; the check that detects its drift is blocking)

**Verification**:
- The re-derived populations for both repositories are recorded in the phase's own notes, measured at implementation time, with any divergence from this plan's table stated.
- The check demonstrably reports a real coalesced boundary from each repository's history and demonstrably does not fire on either sanctioned conforming subject form.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` (check mode) exits 0.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` exits 0 with zero failures.
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check over this phase's own declared paths — `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/phase-closure.md agent-system/extensions/core/index-entries.json` — passing cleanly (0 failed), an absolute criterion because this narrowed set was measured green at the starting commit. The complete gate set is explicitly DEFERRED to the orchestration close's once-per-invocation batch gate stage, not independently invoked here. A standalone, non-orchestrated run of this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

**Baseline measured at the starting commit `bd286b581`** (phrase every criterion above relative to
these, never as an absolute clean pass on a gate wider than a phase's own edit scope):

- [ ] `bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` — 34
      passed, 0 failed (deployed-subject default).
- [ ] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh`
      — 34 passed, 0 failed.
- [ ] `verify-touched.sh` over `skill-base.sh` + `test-corroborate-phase-counts.sh` selects 22
      suites. **This narrowed pass is NOT green at the starting commit**, measured at
      `bd286b581`: `20 passed, 2 failed (0 expected, 2 NEW), 0 skipped, 22 total`. The two
      failures are `test-skill-base-lifecycle.sh` (71 passed, 1 failed) and
      `test-update-task-status.sh` (102 passed, 1 failed), both emitting
      `WARNING: generate-todo.sh failed (non-fatal)` — consistent with contention from the
      sibling tasks sharing this working tree, not necessarily a standing defect. This is why
      every phase criterion above is phrased baseline-relative. **Phases 2 and 3 must hold
      exactly these two suites at this baseline and introduce no third failing suite; a third
      failure, or a change in either suite's failing-assertion count, is a regression this plan
      owns.**
- [ ] `verify-touched.sh` over the Phase 1 declared set selects 12 suites; over the Phase 4
      declared set, 7 (a subset of the 12). Their union was measured at `bd286b581` and **is
      green**: `13 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 13 total`, 0 owed, 0
      no-suite-by-class, across 4 touched paths. Phases 1 and 4 therefore take an **absolute**
      clean-pass criterion on their own narrowed set, not a baseline-relative one — the
      baseline-relative phrasing above is confined to Phases 2 and 3, whose wider selection
      includes the two already-failing suites.
- [ ] `generate-context-line-counts.sh` (check mode) exits 0; `phase-closure.md` is 234 lines and
      `system-defect-discrimination.md` is 644, both matching their declared `line_count`.

**Acceptance bar**:

- [ ] A check names a coalesced phase boundary mechanically, with no agent self-report anywhere in
      the path.
- [ ] Run against real history, the check reports each repository's re-derived coalesced
      population, and fires on neither `task {N} phase {P}: {phase_name}` nor
      `task {N} phase {P}.{O}: {objective}`.
- [ ] Coverage is stated explicitly against Shape 1 and Shape 2, with the uncovered
      same-numbered-phase-across-a-revision case named rather than implied.
- [ ] No blocking refusal is introduced anywhere, so no verified-green work can be stranded — the
      refusal clause is satisfied vacuously, and that is stated rather than left inferred.
- [ ] A new case in the existing suite fixtures a coalesced boundary and was observed FAILING
      against the unmodified code before the fix landed, with the output captured.
- [ ] The deploy verification this store requires reports clean afterwards, discharged at the
      orchestration close.
- [ ] No edited file outside `specs/**` carries a task-number reference, a record-versioning
      phrase, or any of the record-only identifiers (the originating task number, the issue entry
      id, adjacent record numbers, commit shas, or measured counts).

## Artifacts & Outputs

- `scripts/skill-base.sh` — `skill_phase_closing_subject_matches`,
  `skill_phase_commit_boundary_check`, and `skill_corroborate_phase_counts`'s fifth parameter and
  guarded call.
- `scripts/system-defect-record.sh` — the eighteenth `--defect-class` member.
- `context/patterns/system-defect-discrimination.md` — Signal A row, Class (a) registry row, and
  named-instance paragraph.
- `context/contracts/phase-closure.md` — the third-direction and honest-coverage statement.
- `scripts/tests/test-corroborate-phase-counts.sh` — direct fixtures for both primitives plus the
  red-first end-to-end coalesced-boundary fixtures.
- `index-entries.json` — regenerated `line_count` values for the two edited context files.
- A task summary recording the re-derived populations and the delivered coverage.

## Rollback/Contingency

Every phase lands as one commit, so reverting a phase is `git revert` of that commit; no history
rewrite is needed and none is permitted while other writers are live. The changes are additive and
advisory by construction: the two new functions are reachable only from
`skill_corroborate_phase_counts`, whose stdout contract and return code are unchanged, so reverting
Phase 3 alone restores exactly the pre-change behaviour while leaving Phases 1 and 2 harmlessly in
place. If the detector proves noisy in practice against the real populations Phase 4 measures, the
cheapest contingency is to leave the resolver in place and remove only the recorder call, keeping
the stderr diagnostic — the finding stays visible without accumulating defect rows. If
`generate-context-line-counts.sh --write` produces a diff beyond `line_count` values, discard that
regeneration and re-run it after re-reading the file, rather than committing the reformatting.
