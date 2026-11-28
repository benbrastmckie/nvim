# Implementation Plan: Task #592

- **Task**: 592 - Re-verify or timestamp a task's recorded starting position at dispatch composition
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: 520, 565, 599 — all `completed` in `specs/state.json`, none blocking. 599 is the dependency the description names by the slug `batch_gate_deferral_narrowing_for_project_sources`; this plan is authored against the post-599 committed composer (see Premise Re-Validation L98 below).
- **Research Inputs**: specs/592_dispatch_starting_position_reverification/reports/01_starting-position-reverification.md
- **Artifacts**: plans/01_starting-position-reverification.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `16a287c75` (all baselines below measured against this commit)

## Overview

Give the dispatch composer a new, small `## Recorded Starting Position` section that states when
the task record's description was created and how old that snapshot is at this run's start, and
flags it explicitly as not independently re-verified. This is the fallback the change request
itself names ("failing that, visibly timestamps it and flags it as unverified"), and it fills the
exact hole the existing Premise Re-Validation block leaves open: that block is gated on a prior
artifact existing in the same task directory, so it does no work on a first dispatch, while the
staleness the two cited incidents describe accrues while a task sits un-dispatched and other
tasks' work lands underneath it.

The composer's owner ruling is preserved verbatim: it EMITS a timestamp and an elapsed interval,
both already-stored values, and never adjudicates whether that age means any claim in the
description is now false. No semantic re-derivation happens inside the composer.

One cross-file constraint the research report did not reach governs the design and is settled
here rather than left to the implementer — see `## Decisions`, D1.

### Premise Re-Validation (Carried-Figure Discipline)

Every line the dispatch's own `## Premise Re-Validation` block extracted was checked against the
prior research artifact and against live state. Results are stated explicitly, including where
they only confirm the description unchanged.

| Premise line | Verdict |
|--------------|---------|
| L12: for 918, a refutation that the two parameter constraints cannot be jointly met had already been foreclosed by compiled code (`paramsOk_params` discharging (K1)-(K4)) | **CARRIED-UNVERIFIED**, source named: `/home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl`, outside this repository and outside this task's file scope. Immaterial: nothing in this plan depends on the specific Lean content of that incident, only on the staleness mechanism it illustrates — which this task's own description independently demonstrates, having accrued two appended addenda since its `created` timestamp. |
| L30: the composer "never ADJUDICATES"; it lexically extracts the six trigger shapes, emits them only when the task directory already holds a prior artifact, and attaches no age or verification status | **CONFIRMED against live code at the committed state.** The gate is literally `if [ "${#prior_artifact_list[@]}" -gt 0 ]`, built from a `find` over `reports/ plans/ summaries/`; the rendered block carries the prior-artifact paths, the extracted lines, and the "lexical extraction only — it does not judge whether any line below is still accurate" caveat, and no timestamp, age, or verification-status line of any kind. |
| L64: source-store edits target `agent-system/extensions/**` and cannot be performed or committed from the repository that authored the record | **CONFIRMED.** `jq -r '.extensions.core.source_dir' .claude-extensions.json` returns `/home/benjamin/.config/nvim/agent-system/extensions/core`; all three edit targets resolve under it, and this plan writes nowhere else outside `specs/**`. |
| L76: a bare task number in the migrated text points into the originating repository's space, never this one's | **CONFIRMED as a reading instruction**, carrying no mechanical claim to re-measure. Honored throughout: the only numbers this plan treats as live are this repository's own `dependencies` array values. |
| L98: only the `batch_gate_deferral_narrowing_for_project_sources` edge is restored; match on the slug, since the number in the dependencies array belongs to this repository's space | **CONFIRMED, with the number resolved.** `specs/state.json` gives task 592 `dependencies: [520, 565, 599]`; 599's `project_name` is `batch_gate_deferral_narrowing_for_project_sources` and its status is `completed`. The description's own "#914" is an authoring-repository number and is not read here. The RULING's instruction — "do not plan this task against a pre-#914 reading of the composer" — is therefore satisfied: the composer's last commit touching it is `2cf56cf9c`, which already carries 599's work (`verify_touched_candidates`, `resolved_verify_touched`, and the `project_gates` third-narrowing-form resolution are all present and were read in full). |

Two premises the dispatch did not extract, but which this plan relies on, were also checked:

- The research report's Finding 6 ("zero of the 88 existing `run_sut` fixtures set `created`")
  was **re-measured independently**: `grep -c '"created"'` over the composer's test suite returns
  `0`, and `grep -c 'run_sut '` returns `88`. Confirmed.
- The research report's Finding 4 ruled out `last_updated` as an age carrier because every status
  transition bumps it. **Confirmed directly** without re-reading all five write sites: task 592's
  live `last_updated` is `2026-11-28T02:30:20Z` (today, bumped by this very dispatch's own
  preflight) while its `created` stays at `2026-11-11T11:00:23Z`. The design uses `created` only.

### Research Integration

The report's five findings and five recommendations are carried in essentially intact, with one
material correction and one scope trim:

- Findings 2 and 3 (Premise Re-Validation is round-count-gated; `description_fingerprint` answers
  a content-identity question, not an age question) ground the whole design and are confirmed
  above. Neither existing mechanism is modified — the new block is a third *emission* hanging off
  the same owning subsection, not a third independent *mechanism* with its own persistent state,
  which is what the description warned against.
- Finding 4 (the composer already holds `created` in `TASK_DATA`, unexported but in-process) is
  confirmed: `skill-base.sh`'s `skill_validate_input` sets `TASK_DATA` as a plain shell variable
  and the composer sources `skill-base.sh` in its own shell, so `echo "$TASK_DATA" | jq -r
  '.created // ""'` is available at the composition point with no new plumbing.
- Finding 6 (byte-identical for all 88 existing fixtures) is re-measured and confirmed, and
  becomes Phase 2's case (b).
- **Correction to Recommendation 1.** The report recommends rendering "the elapsed interval to
  `dispatch_start_ts`". Doing so would add per-cycle-varying content to the composed dispatch
  body, which `orchestrate-cycle-plan.sh`'s `cycle_plan_dispatch_hash()` carries an explicit
  STANDING OBLIGATION about — and `dispatch_start_ts` is one of exactly three lines that
  normalizer already strips *because* it is per-cycle-varying. D1 below resolves this inside the
  declared file scope rather than extending a shared convergence guard.
- Recommendation 5 (the sharper fingerprint-plus-first-seen sidecar) is carried forward as a
  deliberately deferred follow-on, recorded in `## Reasoned Exclusions`, not planned here.

### Prior Plan Reference

No prior plan. `specs/592_dispatch_starting_position_reverification/plans/` did not exist before
this round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag was set,
so no roadmap consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- Tell a receiving research or plan agent, up front in the dispatch file, when the task record's
  description snapshot was recorded and how old it is at this run's start.
- Flag that snapshot explicitly as not independently re-verified against live code, a build, or
  an external repository's state.
- Keep the composer's EMITS-not-ADJUDICATES ruling intact: no new semantic judgment of any kind
  inside the composer.
- Add no per-cycle-varying content to the composed dispatch body, so the IDENTICAL DISPATCH HALT
  convergence guard stays live — proven by a hash-stability companion pin, not asserted.
- Preserve byte-identical output for every dispatch whose task record carries no parseable
  `created`, and for all 88 existing test fixtures.
- Document the convention once, in the subsection that already owns the premise concept, so the
  rule cannot drift into a second copy.

**Non-Goals**:

- Re-deriving the semantic truth of any claim in the description inside the composer. Explicitly
  rejected once already (`report-format.md`'s "Internal consistency" paragraph) and rejected
  again here.
- Any new persistent sidecar file, fingerprint cache, or "description last substantively edited"
  field. That is the third independent mechanism the description warns against.
- Any edit to `update-task-status.sh`, `state-write.sh`, `skill-reviser/SKILL.md`, or any other
  writer of `description`/`last_updated`.
- Any commit-SHA age carrier. Barred by this task's own ADDED CONSTRAINT (a squash landing
  orphans a work-branch-only SHA), and satisfied by construction: this design reads only ISO8601
  timestamps already stored in `specs/state.json`.
- Modifying the existing Premise Re-Validation block's gate, trigger set, or wording, or the
  Prior Decisions supersession logic.

## Decisions

**D1 — The age is computed against the run-start epoch carried in `session_id`, never against
`dispatch_start_ts`.** `orchestrate-cycle-plan.sh`'s `cycle_plan_dispatch_hash()` header states a
STANDING OBLIGATION: any future addition of per-cycle-varying content to a composed dispatch file
MUST extend that normalizer's strip pattern in the same change, or the IDENTICAL DISPATCH HALT
silently goes inert — a failure that has already happened once in this codebase (between
2026-10-03 and its repair). An interval derived from `dispatch_start_ts` is per-cycle-varying by
construction: that line is one of the three the normalizer strips, precisely for that reason.

`session_id` is per-RUN stable instead — `/orchestrate` mints one at GATE IN
(`common_session_id()`: `sess_$(date +%s)_${rand}`, suffixed `_${task}` at
`orchestrate-cycle-plan.sh`'s `dispatch_session="${session_id}_${t}"`) and passes the same value on
every cycle of that run. An age derived from its embedded epoch is therefore byte-identical across
every cycle of one run, and changes between runs only when the already-hashed, already-unstripped
`- session_id:` line itself changes. That puts the new content in exactly the family
`cycle_plan_dispatch_hash()`'s own header already blesses as deliberately NOT stripped (the
`## Territory`, `## Batch Gate Deferral`, and `## Outstanding Gate Finding` DECIDED AND RECORDED
notes: stable-for-unchanged-inputs content, whose change between cycles is a genuine behavioral
change the guard should see). No strip-pattern extension is owed, and no file outside the declared
file scope is touched.

Two alternatives were weighed and rejected:

- *Render from `dispatch_start_ts` and extend the strip pattern in the same change.* This is the
  obligation's own prescribed discharge and would be correct, but it expands the file scope to
  `orchestrate-cycle-plan.sh` plus its own test suite (whose Group 27 Case F pins that
  normalizer), adds a per-cycle-varying line to every dispatch, and widens territory on a file
  already shared with other open records — for nothing more than a different arithmetic
  reference. Rejected on cost.
- *Emit only the timestamp, in ISO and epoch form, and let the receiving agent subtract it from
  the `dispatch_start_ts` already in the `## Identity` section.* Zero hash risk and zero
  cleverness, but it under-delivers the change request, which asks that the agent "is told the
  snapshot's age up front" — two epoch integers in different sections is not being told an age.
  Rejected, with its timestamp half kept: the block carries the ISO timestamp and its epoch
  regardless, so this fallback is what remains when the age clause degrades.

**D2 — Degrade to no section at all, never to an "unknown" placeholder.** When `created` is
absent, empty, or fails `date -u -d` parsing, the whole section is omitted. This matches the
composer's established byte-identical-when-absent discipline for every other optional section
(`--compare`, `--gate`, Prior Decisions, Premise Re-Validation, Batch Gate Deferral, Outstanding
Gate Finding) and `task-landing-verify.sh`'s own fail-soft `date -u -d ... 2>/dev/null || true`
idiom, and it is what keeps all 88 existing fixtures byte-identical.

**D3 — The age clause degrades independently of the section.** A present-and-parseable `created`
with a non-conforming `session_id` (field 2 not all digits, or implausibly small) emits the
section with its timestamp and omits only the age clause. The section is never emitted with an
age computed from a reference that is not per-run stable — that invariant is absolute, because it
is what D1's hash-safety argument rests on.

**D4 — Placement: immediately after `## Description`.** The section goes directly after the
Description block (and its optional `User focus:` line), ahead of the verification-scoping
comment block that currently sits there. Rationale: the change request's own words, "told the
snapshot's age up front", and the precedent that same neighbouring block records for itself
("Emitted here, immediately after Description ... so a reader working the dispatch file top-down
meets this constraint before the plan body"). It is NOT co-located with the late-rendered
`## Premise Re-Validation` section as the research report preferred, because that section renders
far below the memory-context and Prior Decisions blocks — the opposite of up front. The two stay
documented together in one owning subsection (Phase 3), so the rule itself cannot drift.

**D5 — Phase-agnostic emission.** The section renders on research, plan, and implement dispatches
alike. The change request names research and plan agents, but an implement dispatch acts on the
same description premise, the IDENTICAL DISPATCH HALT applies to every phase (its
`last_dispatch_phase` accounting is phase-keyed, and only the plan-progress freeze is
implement-only), and D1's hash safety is phase-independent. A phase gate here would buy nothing
and would need its own justification.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The new block introduces per-cycle-varying content and silently neuters the IDENTICAL DISPATCH HALT | H | L | D1 removes the mechanism by construction (per-run-stable reference, never `dispatch_start_ts`), and Phase 2 case (e) pins it with the same `cycle_plan_dispatch_hash()` harness Groups 18 and 24 already use — two builds differing in `--seq` and `--dispatch-start-ts` must hash equal *with the block present* |
| A receiving agent reads the age as a verdict ("old, so ignore the description" / "young, so trust it") | M | M | Word the caveat in the same EMITS-not-ADJUDICATES register the adjacent block already uses; Phase 1 forbids judgment vocabulary in the emitted prose and Phase 2 asserts its absence |
| New prose breaks an existing assertion that requires a string's ABSENCE | M | M | Group 22 case (a) asserts the whole dispatch content does NOT contain `contradict`. Phase 1 forbids that word (and any synonym-of-judgment) in the new block's prose; Phase 2 re-runs the full suite, where any such collision surfaces immediately |
| A test comment naming a source file's literal basename wrongly widens the suite-coverage mapping | L | M | `suite_selection_select`'s reference stratum is a bare `grep -l -F` for a basename across every `test-*.sh`. Phase 2 must not introduce a NEW literal basename into the suite; the one occurrence of the format file's basename that already exists there (line 763) is what legitimately maps Phase 3's path to this suite, and Phase 3's Tier Justification rests on that pre-existing occurrence, not on one Phase 2 adds |
| A sibling overwrites a hunk on the shared working tree | M | M | One concurrent sibling (task 738) is scheduled this cycle; its three declared paths share none with this task's three. Still: re-read each file immediately before editing, stage explicit file lists only, never `git-snapshot.sh` in its reverting default mode, and STOP and report on any foreign commit or foreign uncommitted modification |
| The known uncommitted, unattributed hunk in `orchestrate-build-dispatch.sh` gets committed or reverted by this task | M | L | Plan and implement against the committed state (`2cf56cf9c`). That hunk sits in the implement-dispatch-body Batch Gate Deferral region (~lines 814-825 of the committed file); this plan's edit regions are the gatherer block near the Premise Re-Validation gatherer and the renderer immediately after the Description section — no overlap. Stage only this task's own hunks; never commit, revert, or build on the foreign one |
| `date -u -d` is GNU-only and unportable to BSD/macOS | L | L | Not a new risk: `task-landing-verify.sh:193,201` and `dispatch-metrics.sh:255-256` already ship this exact idiom in this codebase. Adopting it adds no platform-support regression, and D2's fail-soft means a `date` that cannot parse simply omits the section |

### Coupled generated surfaces — checked, none owed

Three candidate generated surfaces were checked at plan time and none derives a quantity these
edits move, so no coupled-surface declaration is owed in any phase:

- The eager-context budget (`measure-eager-context.sh --check`, gate 20's input) measures the
  parent chain, the predicted assembled `.claude/CLAUDE.md`, resolved `@`-imports, and
  `.claude/rules/*.md`. Measured live: TOTAL 71872 B, 0 volatile-file hits, CHECK PASSED.
  `context/formats/report-format.md` is a lazily-loaded context file and appears in none of those
  channels; neither the composer script nor its test suite is eager context either.
- `test-orchestrate-context-growth.sh`'s per-task-per-cycle byte probe explicitly EXCLUDES the
  dispatch file from lead-visible bytes (the lead reads a fixed one-line pointer, never the
  dispatch body), so adding a dispatch section cannot move that number.
- `.claude/context/index.json` is generated from per-extension `index-entries.json`. It carries
  `formats/report-format.md` as a path entry only, with no byte count or content-derived field
  that a prose edit inside the file would change.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Emit `## Recorded Starting Position` from the composer [COMPLETED]

**Goal**: The composer renders a new section stating the description snapshot's recorded
timestamp and its age at this run's start, flagged as not independently re-verified, gated on a
present-and-parseable `created` and degrading to nothing otherwise.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` immediately
      before editing and confirm the two edit regions against the committed state (`git show
      2cf56cf9c:...` for comparison): the gatherer goes after the Premise Re-Validation gatherer
      block and before the `# ─── Write specs/.../dispatch/{seq}.md` banner; the renderer goes at
      the `echo ""` that closes the Description/`User focus:` block, immediately ahead of the
      `# Emitted here, immediately after Description and ahead of the Plan/Continuation/Phase
      Mission group` comment. Confirm the known foreign uncommitted hunk is still confined to the
      implement-dispatch-body Batch Gate Deferral region and does not overlap either region. If a
      foreign commit or a second foreign modification has appeared, STOP and report. *(completed:
      the known hunk landed as a normal, well-attributed commit, eacee3b19, between plan
      authoring and this dispatch -- confirmed confined to lines ~814-825 with no overlap against
      either of this phase's two edit regions; recorded as a win via issue-record.sh, no stop
      warranted)*
- [x] Add the gatherer. Read `created` from the in-process `TASK_DATA` shell variable
      (`echo "$TASK_DATA" | jq -r '.created // ""'`) — never `TASK_DATA_FILE`, never a second
      `state.json` read. Convert with the codebase's existing fail-soft idiom,
      `created_epoch="$(date -u -d "$created" +%s 2>/dev/null || true)"`. Leave the block variable
      empty (so no section renders) when `created` is empty or `created_epoch` is empty. *(completed)*
- [x] Derive the per-run-stable reference epoch from `session_id`'s second underscore-delimited
      field, guarded strictly: it must match `^[0-9]+$` and exceed a sanity floor (use
      `1500000000`), and the difference `run_epoch - created_epoch` must be non-negative.
      Any guard failing omits ONLY the age clause (D3), never the section. *(completed)*
- [x] Render the age in whole days with integer arithmetic (`(( (run_epoch - created_epoch) /
      86400 ))`): `under 1 day` for 0, `1 day` for 1, `N days` otherwise. No `date` call, no
      floating point, no locale-dependent formatting. *(completed)*
- [x] Add the renderer: a `## Recorded Starting Position` heading, a `- recorded_at:` line
      carrying the ISO string and its epoch in parentheses, an `- age_at_run_start:` line when the
      age clause survives its guards, and a short caveat paragraph. The caveat must (i) state that
      the composer reports the record's own age and never judges whether any claim inside the
      description is still accurate, (ii) state that no part of the `## Description` has been
      independently re-verified against live code, a build, or an external repository's state at
      composition time, (iii) instruct the agent to re-derive any claim about external state
      before scoping work on it, and (iv) point at `report-format.md`'s `## Carried-Figure
      Discipline` section, "The premise a dispatch acts on" subsection, by name. *(completed)*
- [x] MUST NOT: do not use the word `contradict`, or any adjudication vocabulary (stale, wrong,
      superseded, disagrees, invalid), anywhere in the emitted prose. Group 22 case (a) asserts
      `contradict`'s absence over the whole composed dispatch content, and the EMITS-not-
      ADJUDICATES ruling forbids the register regardless. *(completed: verified by direct grep
      over the rendered echo lines)*
- [x] MUST NOT: do not emit the literal strings `mtime`, `sha256`, `date +%s`, or `stat ` in the
      rendered body. Groups 18 and 24 grep the implement dispatch body for exactly that pattern
      family. *(completed: verified by direct grep over the rendered echo lines)*
- [x] Write the gatherer's header comment in the same register as its two neighbours, recording:
      the owning subsection by name; that `created` is the carrier and why neither `last_updated`
      (bumped by every preflight/postflight on every phase) nor a commit SHA (orphaned by a
      squash landing) is usable; and — load-bearing for a future reader — that the age's reference
      epoch comes from `session_id` rather than `dispatch_start_ts` specifically so the rendered
      line is per-RUN stable and therefore does NOT trip `cycle_plan_dispatch_hash()`'s STANDING
      OBLIGATION, naming that function and that obligation explicitly. *(completed)*
- [x] Run `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` over the edited
      script and resolve any new finding. *(completed: 0 findings)*
- [x] Record issues and wins via `issue-record.sh` as they arise; if this phase genuinely found
      nothing to record, attest that explicitly rather than recording silently nothing. *(completed:
      recorded the foreign-commit-resolved observation as a win)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — measured at plan time via
`suite_selection_select` to resolve a 9-suite set (`test-force-phases.sh`,
`test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-record-decision.sh`, `test-orchestrate-recover-message-findings.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-routing-resolution.sh`) which covers both this
file's own composition logic and its one cross-file consumer of the composed body
(`test-orchestrate-cycle-plan.sh`), so no broader tier reaches anything this one misses.

**Scope Hypothesis**: that the two edit regions sit where the committed state puts them (the
gatherer after the Premise Re-Validation gatherer at committed lines 632-650; the renderer at the
committed line 695 `echo ""`) and that `created` is reachable from `TASK_DATA` at the composition
point. Both are hypotheses about a file carrying a foreign uncommitted hunk, so line numbers may
have shifted: confirm by re-reading the file and locating the two anchors by their comment text,
never by line number, before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - add the new block's
  gatherer and its renderer immediately after the Description section

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` still
  reports `Failed: 0` (plan-time baseline at `16a287c75`: `Passed: 263`, `Failed: 0`; the count
  may rise only once Phase 2 lands, never fall)
- The scoped touched-path check above reports a verdict recorded verbatim, with 0 failed suites
  (plan-time baseline at `16a287c75`: 9 suites selected, 9 passed, 0 failed, 0 owed, 0
  no-suite-by-class)
- A hand-built dispatch for a task whose record carries `created` renders the section with both
  lines; one whose record omits `created` renders no section at all (Phase 2 mechanizes both)
- `lint-shellcheck.sh` reports no new finding over the edited file

---

### Phase 2: Group 26 coverage, including the hash-stability companion pin [COMPLETED]

**Goal**: The composer's own suite pins every branch of the new emission, and proves — with the
real normalizer, not a stand-in — that the new block adds no per-cycle-varying content.

**Tasks**:
- [x] Re-measure, before authoring, that no existing fixture sets `created`:
      `grep -c '"created"' agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`
      must return `0`, and `grep -c 'run_sut '` must return `88`. If either has changed, state the
      new numbers and adjust case (b)'s claim rather than restating the plan's. *(completed:
      re-measured unchanged at 0 and 88)*
- [x] Append `Group 26` after Group 25, following the suite's established group shape: a banner
      comment stating what is pinned and why, a `common_test_info` line, per-case `run_sut`
      invocations with `assert_contains`/`assert_not_contains`, and a closing `build_fixture`
      restore. *(completed)*
- [x] Case (a) — `created` present and parseable, `session_id` conforming: write a fixture
      `specs/state.json` carrying a known `created` (use a fixed value such as
      `2026-01-01T00:00:00Z`) and invoke with an explicit conforming session id that overrides
      `run_sut`'s own hardcoded `--session sess_test_fixture` (a later `--session` wins the
      composer's arg loop). Assert: the `## Recorded Starting Position` heading is present; the
      `recorded_at` line carries the ISO value and its epoch; the `age_at_run_start` line carries
      the exact whole-day figure the two fixed epochs imply (compute it in the test, do not
      hardcode a number derived by hand); the caveat names "The premise a dispatch acts on"; and
      the block contains none of `contradict`, `stale`, `superseded`. *(completed: the three
      vocabulary assertions are scoped to the new block's own extracted text via a sed-range
      helper, not the whole dispatch body -- see Testing & Validation note below)*
- [x] Case (b) — `created` absent: restore the default fixture and assert the heading is
      completely absent, establishing byte-identity with pre-feature output for all 88 existing
      fixtures. *(completed)*
- [x] Case (c) — `created` present but malformed (a string `date -u -d` cannot parse): assert the
      heading is absent AND the SUT still exits 0. A fail-soft path that turns into a non-zero
      exit is the regression this case exists for. *(completed)*
- [x] Case (d) — `created` parseable, `session_id` non-conforming (keep `run_sut`'s own
      `sess_test_fixture`, whose second field is not numeric): assert the heading IS present and
      the `recorded_at` line IS present, but the `age_at_run_start` line is absent. This pins D3.
      *(completed)*
- [x] Case (e) — hash-stability companion pin: reuse Group 18's harness (`g18_hash_fn`,
      byte-extracted from the real `orchestrate-cycle-plan.sh`) to build two implement dispatches
      **with the block present** (case (a)'s fixture), differing in `--seq` and
      `--dispatch-start-ts` but sharing one conforming `--session`, and assert the two
      `cycle_plan_dispatch_hash()` digests are EQUAL. Assert additionally that the body contains
      no `mtime|sha256|date \+%s|stat ` content, matching Groups 18(f) and 24(f). *(completed)*
- [x] Case (f) — negative control for D1: build two dispatches with the same `--seq` and
      `--dispatch-start-ts` but DIFFERENT conforming session ids whose epochs differ by more than
      a day, and assert the two digests DIFFER. Without this, case (e) alone is also satisfied by
      an implementation that silently emits no age at all. *(completed)*
- [x] MUST NOT: do not introduce a new literal source-file basename into any comment or assertion
      label in this suite. `suite_selection_select`'s reference stratum is a bare `grep -l -F`
      over `test-*.sh` basenames, so a new literal name silently widens this suite's measured
      coverage of that file. Refer to a file in prose instead where one must be named. *(completed:
      the only `.sh` basename appearing in Group 26's new text, `orchestrate-cycle-plan.sh`, was
      already present elsewhere in this file before this edit -- verified by grep)*
- [x] Restore the default fixture state at the end of the group (`build_fixture`), matching every
      other group's own restore convention. *(completed)*
- [x] Record issues and wins via `issue-record.sh` as they arise, or attest explicitly that there
      were none. *(completed: recorded an issue for the case-(a) vocabulary-scoping bug found and
      fixed during this phase)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — measured at plan
time to resolve 4 suites (`test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`,
`test-orchestrate-cycle-plan.sh`), of which the edited suite is itself the direct and only
consumer of its own new group, so nothing a broader tier runs can observe this edit's effect
earlier.

**Scope Hypothesis**: that zero of the suite's 88 `run_sut` fixtures set `created`, measured at
plan time as `grep -c '"created"'` = 0 and `grep -c 'run_sut '` = 88 — which is what makes case
(b)'s byte-identity claim hold for all of them without retrofitting any. Confirm by re-running
both greps as this phase's first task, and independently by case (b) itself.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - append
  Group 26 (six cases) after Group 25

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` reports
  `Failed: 0` with `Passed:` strictly greater than the plan-time baseline of 263, and every
  Group 26 case among the passes
- Cases (e) and (f) both pass — equal digests across differing `--seq`/`--dispatch-start-ts`, and
  differing digests across differing session epochs. (e) passing while (f) fails means the age
  clause is not rendering at all and is a failure, not a pass
- The scoped touched-path check above reports 0 failed suites

---

### Phase 3: Document the convention in the owning subsection [COMPLETED]

**Goal**: `report-format.md`'s "The premise a dispatch acts on" subsection states the age-and-
unverified-flag emission as the named fallback for the case its own "Cost" paragraph excludes, so
the rule lives in exactly one place.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/formats/report-format.md`'s
      `## Carried-Figure Discipline` section immediately before editing, and confirm the four
      anchor paragraphs are where this plan found them: "**The premise a dispatch acts on**"
      (line 194), "**Owner ruling — split by capability**" (203), "**Mechanical conflict
      DETECTION is excluded, in writing.**" (214), "**Cost**" (220), "**Enumeration
      completeness.**" (225). *(completed: all five anchors confirmed at exactly those line
      numbers, unshifted since plan authoring)*
- [x] Insert one new paragraph between the "**Cost**" paragraph and "**Enumeration
      completeness.**", recording: that the composer additionally states the task record's own
      recorded timestamp and its age at the run's start, flagged as not independently
      re-verified; that this is the change request's named fallback for exactly the case the
      preceding "Cost" paragraph excludes (a first dispatch, where no prior artifact exists to
      drive the lexical check); that it emits an already-stored value and adjudicates nothing, so
      the Owner ruling above governs it unchanged; and that it degrades to no emission rather than
      to an "unknown" placeholder when the record carries no parseable timestamp. *(completed)*
- [x] State, in that same paragraph, the two carrier exclusions as settled rulings rather than
      open questions: not `last_updated` (bumped by every preflight/postflight call on every
      phase, so it measures when a status transition was last recorded, not when the description's
      content was last written) and not a commit SHA (a squash landing orphans a work-branch-only
      SHA — this task's own ADDED CONSTRAINT). *(completed)*
- [x] Record the reference-epoch ruling in one clause, so a future editor of the composer does not
      "simplify" it away: the age is computed against the run-start epoch carried in `session_id`,
      not against the dispatch's own composition timestamp, so the emitted line is per-run stable
      and does not add per-cycle-varying content to the dispatch body. Name
      `cycle_plan_dispatch_hash()`'s STANDING OBLIGATION as the reason. *(completed)*
- [x] MUST NOT: do not restate the rule in the composer's header comment as a second normative
      copy, and do not add a new standalone contract document. The subsection's own "Placement
      record" paragraph already rejected both placements; Phase 1's comment is an
      implementation-side pointer, not a second statement of the rule. *(completed: no new
      standalone document added; Phase 1's header comment is the already-sanctioned pointer)*
- [x] MUST NOT: reference no task number anywhere in this file — it is a deliverable outside
      `specs/**` (`.claude/rules/no-task-references-in-deliverables.md`). Cite the durable anchors
      instead (the subsection heading, the function name, the field names). *(completed: verified
      by `grep -n 'task [0-9]'` over the whole file, no match)*
- [x] MUST NOT: use record-versioning language ("previously", "no longer", "v2", "superseded")
      — `.claude/rules/no-record-versioning-in-deliverables.md`. State the current design only.
      *(completed: verified by a case-insensitive grep over the new hunk, no match)*
- [x] Record issues and wins via `issue-record.sh` as they arise, or attest explicitly that there
      were none. *(completed: nothing to record for this phase -- the edit landed on the first
      attempt with no deviation)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/formats/report-format.md` — measured at plan time to resolve
exactly one suite, `test-orchestrate-build-dispatch.sh` (via the literal basename already present
at that suite's line 763, not one this plan adds), and the edit is confined to markdown prose
with no compile or elaboration surface, so a diff read-through plus that one suite covers it.

**Files to modify**:
- `agent-system/extensions/core/context/formats/report-format.md` - one new paragraph inside the
  Carried-Figure Discipline section, between the "Cost" and "Enumeration completeness" paragraphs

**Verification**:
- The new paragraph sits inside `## Carried-Figure Discipline`, after "**Cost**" and before
  "**Enumeration completeness.**", and the existing "Owner ruling", "Mechanical conflict
  DETECTION", "Cost", and "Placement record" paragraphs are textually unchanged
- `grep -n 'task [0-9]' ` and a record-version-language read-through over the changed hunk both
  come back clean
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` reports
  `Failed: 0` (this file's prose is asserted by no case; the suite is named because the resolver
  maps the path to it)
- `bash agent-system/extensions/core/scripts/validate-artifact.sh` raises no new advisory over
  the changed file

---

### Phase 4: Scoped verification, redeploy, and cross-surface audit [COMPLETED]

**Goal**: Confirm the change is coherent across all three surfaces, uncontaminated by sibling
edits, deployed, and verified against this task's own touched paths — with the complete gate set
explicitly deferred to the orchestration close.

**Tasks**:
- [x] Re-read every file this plan touched and confirm no sibling has overwritten a hunk: check
      `git log --oneline` for foreign commits over the three paths and `git diff` for foreign
      uncommitted modifications. The one known foreign hunk in
      `orchestrate-build-dispatch.sh` (the `--task-dir` addition to the implement body's
      `verify-touched.sh` invocation) must still be present and uncommitted, and must still be
      excluded from this task's own staged hunks. If a second foreign modification or a foreign
      commit appears, STOP and report rather than proceeding. *(completed: that known hunk was
      already observed landing as a normal, well-attributed commit (eacee3b19) during Phase 1 --
      recorded there as a win, confirmed not overlapping either of this task's edit regions.
      Re-checked at Phase 4: `git log --oneline` over the three edited paths since that commit
      shows only this task's own three phase commits (5bd34d8d1, 4c2f53c74, 370e9bed4); `git
      status --porcelain` over the three paths is empty. No second foreign modification or
      commit appeared; no stop warranted)*
- [x] Audit the three surfaces for agreement: the composer's emitted section and header comment,
      the suite's Group 26 assertions, and `report-format.md`'s new paragraph must state the same
      carrier (`created`), the same reference epoch (`session_id`'s run-start epoch), the same
      degrade behavior (no section; age clause independently omittable), and the same owner
      ruling. Any disagreement is fixed here, not recorded as acceptable drift. *(completed: all
      three surfaces confirmed in agreement by direct re-read)*
- [x] Confirm the EMITS-not-ADJUDICATES ruling is textually intact and unweakened in
      `report-format.md`, and that the new paragraph claims no adjudication capability for the
      composer. *(completed: the new paragraph explicitly states the composer "adjudicates
      nothing" and that only the receiving agent decides what the age means; the four pre-existing
      anchor paragraphs are byte-identical per `git diff`)*
- [x] Confirm nothing in `orchestrate-cycle-plan.sh` was modified: `git diff --stat
      agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` must be empty. D1's whole
      point is that this file needs no change; a diff here means the design drifted. *(completed:
      confirmed empty)*
- [x] Deploy, as the last step before verification and before returning:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000, per the bounded-wait idiom). Every source-store edit must land BEFORE this run; if
      a further source-store edit becomes necessary afterwards, re-run `deploy-headless.sh` as a
      genuinely new final step rather than treating it as a trailing fix. *(completed: deploy
      landed; RESULT=landed_verify_red on deploy-headless.sh's own built-in full gate battery, with
      2 of 41 checks failing -- both pre-existing and unrelated to this task's 3 files: a stray
      task-number reference inside an untracked root-level `.return-meta.json` that pre-dates this
      dispatch and is outside this task's file scope, and gate24 killed on a load-correlated 30s
      timeout the harness itself flags as "possibly load-correlated, never auto-passed". Recorded
      via issue-record.sh. Deployed mirror verified to carry all three edits)*
- [x] Run the scoped touched-path check over this task's own modified paths, passed as explicit
      arguments: `bash .claude/scripts/verify-touched.sh <this task's modified paths>`, or the
      `agent-system/extensions/core/scripts/verify-touched.sh` form when the deployed mirror is
      absent. Never the no-argument form. Record the verdict verbatim, including any failure and
      the evidence that it is pre-existing. *(completed: `.claude/scripts/verify-touched.sh
      --task-dir <task_dir> <3 paths>` -- verdict: 9 suite(s) selected, 9 passed, 0 failed, 0
      owed, 0 no-suite-by-class, matching the plan-time baseline exactly. No failure to explain)*
- [x] State explicitly, in this phase's verification notes, that the complete gate set is deferred
      to this orchestration's close (Move 4's batch gate stage) and is not independently run here.
      *(completed: the complete gate set is deferred to the once-per-batch orchestration close;
      this phase's own obligation is discharged by the scoped verify-touched.sh run above.
      deploy-headless.sh's own built-in full battery ran only as an unavoidable side effect of the
      mandatory Deploy Ordering step, not as a second, independently-invoked full sweep by this
      task)*
- [x] Record each issue and win via `issue-record.sh`; if this phase genuinely found nothing to
      record, attest that explicitly rather than recording silently nothing. *(completed: recorded
      the two pre-existing, unrelated deploy-gate findings as an issue)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: that the composer suite is green at `263` passes / `0` failures and the
scoped 9-suite set is green at `9` passed / `0` failed / `0` owed, both measured at starting
commit `16a287c75` at plan time. Confirm by re-running both before reading any new failure as
this task's own regression.

**Files to modify**:
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, which regenerates the entire deployed
  tree
- (no other file — this phase reads, audits, deploys, and verifies; it writes nothing else
  outside `specs/**`)

**Verification**:
- The scoped touched-path check over this task's own modified paths, invoked with those paths as
  explicit arguments, reports a verdict recorded verbatim; any failure is either fixed or shown to
  be pre-existing and unrelated, with the evidence stated. Plan-time baseline at `16a287c75`:
  9 suites selected, 9 passed, 0 failed, 0 owed, 0 no-suite-by-class
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` reports
  `Failed: 0` with `Passed:` strictly greater than 263
- `deploy-headless.sh` completes and the deployed `.claude/scripts/orchestrate-build-dispatch.sh`
  and `.claude/context/formats/report-format.md` carry this task's edits
- `git diff --stat` over `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` is empty
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close and that
  deferral is stated in this phase's notes — this phase does not invoke an independent full
  battery. A standalone, non-orchestrated run of this phase (no Move 4 to defer to) instead runs
  the complete gate set directly

---

## Reasoned Exclusions

- **A fingerprint-plus-first-seen-at sidecar** (`{description_fingerprint, first_seen_at}`,
  reset whenever the fingerprint changes) would be strictly more precise than `created`, which
  never advances past an appended addendum — this task's own description has gained two addenda
  since its `created` value. Excluded: it is in substance the third independent mechanism the
  change request warns against (a new persistent file, a new read/write cycle, and new failure
  modes in a stale or corrupt sidecar), and `created`'s imprecision fails in the safe direction —
  an agent is told to re-check something that turns out to be fine, never told nothing about
  something stale. Revisit only on evidence that `created`-based age produces false-positive
  flags often enough to be ignored.
- **Extending `cycle_plan_dispatch_hash()`'s strip pattern** — correct, and the obligation's own
  prescribed discharge, but unnecessary under D1 and not free (a fourth and fifth file in scope,
  a shared convergence guard touched, and a genuinely per-cycle-varying line added to every
  dispatch). Excluded on cost, not on correctness.
- **Mechanically re-verifying any claim in the description** — excluded in writing by
  `report-format.md`'s "Mechanical conflict DETECTION is excluded" paragraph and by the composer's
  owner ruling. Nothing here reopens it.
- **A new dedicated "description last substantively edited" state.json field** — excluded by the
  dispatch's closed edit-target list; it would require touching `update-task-status.sh` and every
  other description writer.

## Testing & Validation

- [ ] `test-orchestrate-build-dispatch.sh` passes with Group 26's six cases: block present with
      both lines on a conforming fixture; absent when `created` is absent; absent and exit 0 when
      `created` is malformed; present-without-age on a non-conforming session id; equal digests
      across differing `--seq`/`--dispatch-start-ts`; differing digests across differing session
      epochs
- [ ] `Failed: 0`, `Passed:` > 263 (plan-time baseline at `16a287c75`: 263/0)
- [ ] The scoped 9-suite touched-path run reports 9 passed, 0 failed, 0 owed (plan-time baseline
      at `16a287c75`: identical)
- [ ] `lint-shellcheck.sh` reports no new finding over the edited composer
- [ ] `validate-artifact.sh` raises no new advisory over the edited format file
- [ ] `orchestrate-cycle-plan.sh` is unmodified
- [ ] No task-number reference and no record-versioning language in either deliverable file
- [ ] The deployed mirror carries both edits after `deploy-headless.sh`

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — a new
  `## Recorded Starting Position` section, gated on a parseable `created`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — Group 26,
  six cases including the hash-stability pin and its negative control
- `agent-system/extensions/core/context/formats/report-format.md` — one new paragraph in
  `## Carried-Figure Discipline`
- The regenerated deployed tree under `.claude/`
- `specs/592_dispatch_starting_position_reverification/summaries/01_starting-position-reverification-summary.md`
  at completion

## Rollback/Contingency

Every phase touches exactly one file and commits per green sub-step, so a single
`git revert <sha>` of that phase's commit restores the prior state; no migration, schema change,
or data write is involved. The design is additive and gated: a dispatch whose task record carries
no parseable `created` is byte-identical to today's output, so even a half-landed Phase 1 cannot
change any existing dispatch's content except by emitting the new section.

If Phase 2 case (e) or (f) cannot be made to pass — that is, if the new block turns out to move
the digest, or to be hash-stable only because no age ever renders — do NOT weaken or delete the
pin. Stop and take the rejected first alternative in D1 instead: render from `dispatch_start_ts`,
extend `cycle_plan_dispatch_hash()`'s strip pattern in the same change with its own DECIDED AND
RECORDED note, add the matching case to `test-orchestrate-cycle-plan.sh`'s Group 27, and record
the file-scope expansion (`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and its
test suite) via `update-task-status.sh --file-scope-add` before editing either.

Before any intentional rollback that a guard would otherwise block, run
`bash .claude/scripts/git-snapshot.sh 592` first; for an ordinary defensive checkpoint before
risky work, use `--no-revert` instead.
