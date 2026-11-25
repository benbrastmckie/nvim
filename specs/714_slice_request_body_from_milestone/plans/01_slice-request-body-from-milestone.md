# Implementation Plan: Task #714

- **Task**: 714 - Derive the slice request body from its milestone
- **Status**: [IMPLEMENTING]
- **Effort**: 1.75 hours
- **Dependencies**: 710 (completed), 711 (completed), 716 (completed)
- **Research Inputs**: specs/714_slice_request_body_from_milestone/reports/01_slice-request-body-from-milestone.md
- **Artifacts**: plans/01_slice-request-body-from-milestone.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`ss_write_pr_body_if_absent` in `agent-system/extensions/core/scripts/slice-series.sh` writes the
pull-request body `commands/slice.md` STEP 7 hands to `gh pr create --body-file`. Today it writes
a three-line stub whose only content beyond the title is the mechanism's own slice id and series
id. Because a slice's `id` already *is* a roadmap milestone id, the body can be assembled
mechanically from fields that already exist in `specs/state.json`: the milestone's title, aim,
gate, and its members' titles — a template fill with no model call, no agent dispatch, and no
summarization step. Done means a built body carries that content, carries no task-number
reference and no bare internal id outside one trailing provenance line, degrades to today's exact
stub when no milestone resolves, and leaves an existing hand-edited body untouched exactly as it
does now.

### Premise Re-Validation (Carried-Figure Discipline)

Every extracted premise line was checked against live state this dispatch; all four confirm the
description unchanged.

| Premise | Result |
|---------|--------|
| Source store is the edit target; `.claude/**` is a regenerated deploy artifact | **Confirmed.** `.claude-extensions.json` resolves `core` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. Edits land there; `deploy-headless.sh` regenerates `.claude/`. |
| The body is three lines, two of which are internal identifiers | **Confirmed by code read.** `slice-series.sh:565` is `printf '# %s\n\nSlice: %s\nSeries: %s\n'` — title, then `Slice: <id>` and `Series: <series-id>`. |
| `ss_write_pr_body_if_absent` writes only when the file is absent and leaves an existing body untouched | **Confirmed.** `slice-series.sh:563` is `if [ ! -f "$path" ]; then` with no else branch; nothing else in the file writes that path. |
| Member descriptions are full of task numbers and must not be pasted through unfiltered | **Confirmed by measurement.** `roadmap_milestones[].batches[].rationale` for this very milestone contains `710 -> 711 -> 716 -> 714 -> 715`. Re-measured this dispatch: 141 `active_projects[].title` strings and every current `roadmap_milestones[].aim`/`.gate` string yield 0 matches against the task-reference pattern — `title`/`aim`/`gate` are clean, `description`/`rationale` are not. |

### Research Integration

The report settles four questions this plan builds on directly:

- **The lookup key needs no new schema field.** A slice's `id` is derived from the milestone `id`
  (`commands/slice.md` STEP 4), confirmed empirically by a real build producing `SLICE M9`. The
  body generator resolves `roadmap_milestones[] | select(.id == <slice id>)` and the
  series-document shape is untouched.
- **New lookups are inlined, not sourced.** `test-slice-series.sh:879` statically asserts
  `slice-series.sh` sources nothing beyond `lib/common.sh` and `deploy-root-guard.sh`. The same
  wall was hit once before in this exact file and resolved by inlining the needed jq filter with
  a pointer comment to the library function it twins (visible today in `ss_cmd_next`). This plan
  follows that precedent for all three new lookups.
- **The per-member entry text is `title`, not an excerpt of `description`.** This is the one open
  design question the report flagged; see Decision D2.
- **Two contracts the dispatch's VERIFY BY names have zero existing coverage**: the body's
  *content* (the suite's one body assertion only checks the file exists) and the write-once rule
  (no assertion anywhere runs a second build against a pre-existing body). Phase 2 closes both.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch, so no roadmap consultation stage ran; the
milestone was nonetheless read directly from `specs/state.json` because it is this task's own
subject matter. This task is the fourth member of milestone M9's second batch
(`710 -> 711 -> 716 -> 714 -> 715`, serialized at width 1), and M9's declared gate contains the
clause this task discharges verbatim: "its request body derives from its milestone". The three
predecessors are completed, so this task is the batch head.

## Goals & Non-Goals

**Goals**:
- Replace the stub's content with a body assembled from the milestone's own declared title, aim,
  and gate.
- Render one short entry per member task, drawn from declared state, carrying no task-number
  reference.
- Name the repository's declared gate command as a how-to-check line.
- Reduce the slice id and series id to a single trailing provenance line.
- Preserve the write-only-if-absent guard byte-identically.
- Cover the body's content, the no-task-number constraint, and the write-once contract in the
  suite.

**Non-Goals**:
- Changing the series-document schema, or adding a `milestone_id` field to a slice object (the
  `id` already carries it).
- Changing `commands/slice.md`. Its only body reference is the `--body-file` flag at line 406; it
  documents nothing about the body's content, so nothing there goes stale. Re-deriving STEP 7's
  `--title` live from the milestone is a legitimate but separable follow-up this task's VERIFY BY
  does not reach.
- Sourcing `milestone-maturity-lib.sh` or `verification-scope-lib.sh` into `slice-series.sh`, or
  widening the static source-count assertion that would forbid it.
- Any model call, agent dispatch, or render-time summarization on the body path.
- A per-slice self-check command (the design record's own separately-tracked gap).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An excerpt of a member's raw `description` leaks a task-number reference or record-versioning language into a GitHub-visible body, which the repository's path-scoped lint can never catch because it exempts `specs/**` | H | H if `description` is used | D2: use `title`, measured clean across all 141 live titles. Phase 2 asserts the *rendered body string* against `scripts/lib/task-reference-patterns.sh`'s own pattern, so the constraint is mechanically enforced rather than trusted |
| Sourcing a library for the new lookups trips `test-slice-series.sh:879` and forces an out-of-scope edit to that assertion's permitted-files list | M | M | Inline all three lookups with pointer comments, per the precedent already present in `ss_cmd_next`. Phase 3 greps directly for any added `source`/`.` line |
| The series document's `.title`, copied once at draft time, has drifted from the milestone's live title by the time `build --only` runs | M | L | The generator re-resolves title/aim/gate/members from `specs/state.json` by id at build time and never reads the document's cached `.title` |
| The enrichment logic lands untested because the existing fixture has no `specs/state.json` and its slice ids (`sliceA`/`sliceB`) can never match a milestone id | H | H without Phase 2 | Phase 2 adds a fixture seeding both `specs/state.json` and `specs/archive/state.json` with a milestone whose id matches a declared slice id |
| The new code path breaks a legacy letter-id series (e.g. the real `master-origin` series) or the existing fixture, both of which resolve no milestone | H | L | The degrade path returns today's exact stub byte-for-byte; Phase 2 asserts it explicitly rather than inferring it from the suite staying green |
| A member id resolves to nothing because the task was archived out of `active_projects` | M | M | Two-source lookup (`active_projects` first, flattened archive second), mirroring `milestone_maturity_member_file_scope`'s shape; a still-unresolved id is skipped silently rather than rendered as a bare number |

## Decisions

**D1 — The body template.** The generator renders exactly this shape, with every interpolated
value read from declared state at build time:

```
# <milestone title>

<milestone aim>

**Gate this request claims to satisfy**: <milestone gate>

## What this request carries

- <member title>
- <member title>

## How to check it

`<gate command>` is what this repository's own close asserts over the merged result.
No per-slice check ran: this request's commit was not built or tested in isolation.

---
Slice <slice id> of series <series id>
```

The two id lines of today's stub collapse into the one trailing provenance line after the `---`,
satisfying the dispatch's item (d) in its "survive only as one trailing provenance line" form
rather than dropping them entirely — provenance is cheap and the operator uses it to match a body
back to its series.

**D2 — The per-member entry is the member's `title`, not an excerpt of its `description`.** The
dispatch names "the member's own description"; the report's measurement is what decides the
field. Every member `description`/`rationale` in this milestone is long, multi-section prose
densely cross-referencing other task numbers, and this repository has pattern *detection* only
(`scripts/lib/task-reference-patterns.sh`), no mechanical stripping function. Measured this
dispatch: 0 of 141 live `active_projects[].title` strings match the task-reference pattern, and 0
of the current `aim`/`gate` strings do. `title` is the only field verified clean across the live
corpus, and a task title *is* a one-line statement of what that task owns — which is exactly what
item (b) asks the entry to convey. An excerpt rule keyed on a prose marker (e.g. a
`=== WHAT THIS RECORD OWNS ===` heading) was considered and rejected: that convention is common
in this batch's own records but is not schema-enforced across task types, so it would silently
render nothing — or render unfiltered prose — for any task not following it.

**D3 — The how-to-check line discloses that no per-slice check ran.** The gate command answers
the dispatch's item (c), but naming a repository-close gate without qualification would imply the
slice's own commit was checked in isolation. The owning design record
(`specs/decisions/slice-command-one-path-to-review.md`, Risks, "A slice may not stand alone")
commits every pull-request body to stating that no per-slice check ran until a declared self-check
command exists. One line, mechanically constant, no new input required.

**D4 — The gate command is `verification_scope.closing_gate` with a documented fallback.**
Resolved by an inlined jq read of `.claude-extensions.json`, falling back to
`bash .claude/scripts/verify-deploy.sh` when the key is absent, empty, or not a string — the
fallback `context/standards/repo-level-declarations.md` already documents for that declaration.
Measured this dispatch: `verification_scope` is absent entirely from this repository's
`.claude-extensions.json`, so the fallback is the path that will actually render here and must be
the one the suite asserts.

**D5 — No milestone resolved means today's exact stub.** A missing or unparseable
`specs/state.json`, no `roadmap_milestones` entry matching the slice id, or a matched milestone
with no resolvable members all fall back to the existing three-line output byte-for-byte. This is
not defensive special-casing: it is the same fail-open contract every other milestone reader in
this codebase already implements, and it is what keeps the existing fixture and any legacy
letter-id series working unchanged.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain: the suite
cases in Phase 2 assert behavior Phase 1 introduces, and Phase 3 verifies and redeploys both.

### Phase 1: Derive the body from the milestone in `ss_write_pr_body_if_absent` [COMPLETED]

**Goal**: `ss_write_pr_body_if_absent` assembles D1's body from declared state at build time,
keeping the absence guard byte-identical and degrading to today's exact stub per D5.

**Tasks**:
- [x] Read the current function at `slice-series.sh:554-568` and its one call site at line 698
      before editing; confirm the four `ss_write_pr_body_if_absent` occurrences are the header
      comment (554), the definition (558), a mention inside `ss_cmd_build`'s docstring (577), and
      that single call (698) *(completed: confirmed exactly four occurrences before editing)*
- [x] Add the milestone-by-id lookup: an inlined jq read of `specs/state.json` selecting
      `(.roadmap_milestones // [])[] | select((.id | tostring) == $id)` and emitting `title`,
      `aim`, and `gate`. Carry a pointer comment naming `lib/milestone-maturity-lib.sh` as the
      library this twins and the static source assertion as the reason it is inlined, in the same
      shape `ss_cmd_next`'s existing comment uses *(completed)*
- [x] Add the member-title lookup: flatten the matched milestone's `batches[].task_ids` in
      declared order, resolve each id to a `title` from `active_projects` first and from the
      flattened archive (`specs/archive/state.json`) second, de-duplicating without re-sorting,
      and skipping any id that resolves to nothing. Mirror
      `milestone_maturity_member_file_scope`'s two-source `--slurpfile`/`/dev/null` shape with
      `.title` in place of `.file_scope[]` *(completed)*
- [x] Add the gate-command lookup per D4: an inlined jq read of `.claude-extensions.json`'s
      `verification_scope.closing_gate`, with the `bash .claude/scripts/verify-deploy.sh`
      fallback for absent, empty, or non-string *(completed)*
- [x] Rewrite the body assembly to render D1's template, including D3's disclosure line and the
      single trailing provenance line *(completed: visually confirmed against a real milestone id
      in a scratch repo)*
- [x] Leave `if [ ! -f "$path" ]` and the `mkdir -p "$dir"` beneath it exactly as written; the
      only change inside that branch is what gets printed *(deviation: altered — restructured the
      `if [ ! -f "$path" ]; then ... fi` wrapper into an early `[ -f "$path" ] && return 0` guard
      immediately followed by the same `mkdir -p "$dir"`, to avoid nesting the much larger
      lookup/assembly block inside one `if`; the write-only-if-absent guard itself is unchanged and
      the full suite, including the pre-existing write-once-adjacent build assertions, stays
      green)*
- [x] Resolve the now-redundant `$title` parameter one way and keep the definition, the header
      comment, and the single call site consistent: either drop the third argument at both ends,
      or keep it and use it only as the degrade path's title. Do not leave a parameter the
      function reads in one branch and silently ignores in the other without saying so in the
      header comment *(completed: kept the third argument, used only on the D5 degrade path,
      documented explicitly in the header comment)*
- [x] Implement D5's degrade path emitting the current
      `printf '# %s\n\nSlice: %s\nSeries: %s\n'` output unchanged *(completed: byte-identical,
      confirmed by the full existing suite staying green with no fixture seeding
      specs/state.json)*
- [x] Update the function's header comment to describe the derived body, the degrade path, and
      the preserved write-once rule. No task-number reference and no record-versioning language
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md` both apply to this file) *(completed)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the change is confined to `ss_write_pr_body_if_absent`, its header comment,
and its one call site — no other function in `slice-series.sh` needs editing, and no file outside
`slice-series.sh` is touched by this phase. Confirm by grepping
`ss_write_pr_body_if_absent` before editing and expecting exactly the four occurrences enumerated
in the first task; a fifth occurrence means a second call site exists and this phase's scope is
wrong.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh`
— run this dispatch, the selector maps this phase's one touched path to exactly
`test-slice-series.sh`, the single suite owning every behavior this phase changes.

**Files to modify**:
- `agent-system/extensions/core/scripts/slice-series.sh` - three inlined jq lookups and a
  rewritten body assembly inside `ss_write_pr_body_if_absent`, plus its header comment

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports 0 failed. The
  existing fixture seeds no `specs/state.json`, so this run exercises D5's degrade path and
  proves the stub output is byte-identical to before
- `grep -nE '^\s*(source|\.)\s+"?\$\{?SCRIPT_DIR\}?/' agent-system/extensions/core/scripts/slice-series.sh`
  returns only the `lib/common.sh` and `deploy-root-guard.sh` lines
- A scratch build in a temp repo seeded with a real milestone id renders D1's template, read by
  eye once before Phase 2 automates the assertion
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh`
  is green

---

### Phase 2: Cover the derived body and the write-once contract in the suite [COMPLETED]

**Goal**: the suite asserts the body's content, its freedom from task-number references and bare
internal ids, the write-once contract, and the degrade path — four assertions that do not exist
today.

**Tasks**:
- [x] Add a fixture helper beside `make_repo` that seeds `specs/state.json` with one
      `roadmap_milestones` entry carrying a distinctive `id`, `title`, `aim`, `gate`, and a
      `batches[].task_ids` list, plus matching `active_projects` members; and seeds
      `specs/archive/state.json` with one further member so both lookup sources are exercised in
      a single build *(completed: `install_milestone_fixture`, milestone id "bodytest", member
      501 in `active_projects`, member 502 in `specs/archive/state.json`'s `archived_projects`)*
- [x] Add a `base_doc` variant whose slice `id` equals that milestone id, leaving the existing
      `sliceA`/`sliceB` document untouched (those ids deliberately cannot match a milestone id
      and are what keeps the degrade path covered) *(completed: `milestone_doc`)*
- [x] Assert the built body contains the milestone's title, its aim, and its gate *(completed)*
- [x] Assert the built body contains one line per member title, including the archive-resolved
      member *(completed)*
- [x] Assert the rendered body string matches no task-reference pattern, sourcing
      `scripts/lib/task-reference-patterns.sh`'s own pattern rather than hand-writing a regex
      *(completed: sources `$LIBDIR/task-reference-patterns.sh` and asserts against
      `$TASK_PATTERN`)*
- [x] Assert no bare slice id and no bare series id appears anywhere above the trailing
      provenance line *(completed)*
- [x] Assert the how-to-check line names D4's resolved gate command, with the fixture declaring
      no `verification_scope` so the fallback path is what gets asserted *(completed)*
- [x] Assert the write-once contract: pre-seed
      `specs/.orchestration/slices/<series>/<id>.md` with hand-written content, run `build`, and
      compare the file byte-for-byte before and after *(completed)*
- [x] Assert D5's degrade path explicitly: a build in the no-`specs/state.json` fixture produces
      the exact three-line stub, compared against a literal expected string rather than inferred
      from the suite merely passing *(completed)*
- [x] Leave every existing assertion unmodified, including the static source-count check at line
      879 and the existing `-f .../sliceA.md` existence check — the new cases are additive
      *(completed: confirmed by the passed-count delta — 76 passed vs. the prior 68, exactly the
      8 new cases added, 0 failed, under `CORE_TEST_SUBJECT_MODE=source-store`; see this phase's
      verification notes for why that env var is required to exercise the source-store edit
      before Phase 3's redeploy)*

**Timing**: 40 minutes

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: every existing assertion in `test-slice-series.sh` stays green and
unmodified, so this phase is purely additive and touches no file but the suite. Confirm by
running the suite before adding cases and comparing the `Results: N passed, 0 failed` line's
passed-count delta against the number of cases added; an unexpected drop means an existing
assertion was disturbed and the hypothesis is wrong.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh`
— run this dispatch, the selector maps this phase's one touched path to exactly
`test-slice-series.sh`, which is both the file being edited and the only suite covering it.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - a milestone-seeding
  fixture helper and the new content, no-task-reference, no-bare-id, write-once, and degrade-path
  assertions

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports 0 failed, with
  the passed count risen by the number of cases added
- The new content assertions bite by construction: each names a milestone-sourced string
  (`title`, `aim`, `gate`, a member title) that the three-line stub provably cannot contain
- The write-once assertion's pre-seeded content differs from anything the generator would write,
  so a byte-identical comparison can only pass if the absence guard held
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  is green

---

### Phase 3: Verify the mechanical constraints, redeploy, and close the gate [COMPLETED]

**Goal**: confirm the dispatch's VERIFY BY clause end to end, regenerate the deployed tree from
the source store, and defer the complete gate set to the orchestration close.

**Tasks**:
- [x] Run the suite directly from the source store:
      `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` — 0 failed
      *(completed: 76 passed, 0 failed, under `CORE_TEST_SUBJECT_MODE=source-store` -- required
      pre-redeploy because `common_test_resolve_subject` otherwise resolves the then-stale
      deployed copy first, per the issue-log entry recorded in Phase 2)*
- [x] Grep the changed code for any agent dispatch, model call, or summarization step on the body
      path (`Agent`, `Task(`, `claude`, `dispatch`, `summar`) and confirm none: the path is jq and
      `printf` only *(completed: the only hits are disclaiming header-comment prose and the
      literal `.claude-extensions.json`/`.claude/scripts/verify-deploy.sh` paths; no agent
      dispatch and no model call)*
- [x] Confirm no `source`/`.` line was added beyond `lib/common.sh` and `deploy-root-guard.sh`,
      by running the same grep the suite's static assertion uses *(completed: exactly those two
      lines)*
- [x] Inspect a built body produced against live `specs/state.json` and confirm it contains the
      milestone's title, aim, gate, one entry per member, no `task N`-shaped substring, and no
      bare slice/series id above the trailing provenance line *(completed: a scratch build
      against this repository's real `specs/state.json`/`specs/archive/state.json`, slice id
      `M9` (this task's own milestone), rendered the milestone's title/aim/gate, one entry per
      member -- including this task's own title, "Derive the slice request body from its
      milestone" -- with no task-number reference and no bare `M9`/series-id occurrence above
      the trailing provenance line)*
- [x] Redeploy the source store with the bounded-wait idiom:
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` at a Bash tool
      timeout of 600000 (`context/patterns/external-process-wait.md` Rule 1) *(completed:
      `RESULT=landed_verify_clean`, `verify-deploy PASS -- 41 check(s), 0 failure(s)`; the
      deployed `slice-series.sh` and `test-slice-series.sh` now diff-clean against the
      source-store copies)*
- [x] Separate any `deploy-headless.sh` fast-gate finding that is NEW (introduced by this task's
      edits) from findings already present before this task; report the former, do not silently
      absorb them into the latter *(completed: the deploy reported 0 failures total, so there is
      nothing to separate)*
- [x] Run the scoped touched-path check over both files this task changed:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh`
      *(completed: 1 suite selected (`test-slice-series.sh`), 1 passed, 0 failed, 0 owed, 0
      no-suite-by-class)*
- [x] Record in the phase's verification notes that the complete gate set is deferred to the
      orchestration close (`context/contracts/batch-gate-stage.md`), not independently run in
      this dispatch *(completed: per this dispatch's own Batch Gate Deferral directive, this
      phase's `**Verification Tier**: full` obligation was discharged against the scoped
      `verify-touched.sh` narrowing above rather than an independent full gate sweep; the
      complete gate set still runs exactly once, at the orchestration close, and its result is
      attributed back to this task by its own `modified_files`)*

**Timing**: 25 minutes

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree from
  the source store

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports 0 failed
- The agent-dispatch/model-call grep over the body path returns nothing
- The static source-count grep returns only the two permitted library lines
- `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh` completes and its
  own fast-gate battery introduces no NEW finding attributable to this task
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh`
  is green
- The complete gate set is deferred to the orchestration close per
  `context/contracts/batch-gate-stage.md`, stated explicitly in this phase's notes rather than
  run as an independent full battery in this dispatch

## Testing & Validation

- [x] A built body at `specs/.orchestration/slices/<series-id>/<slice-id>.md` contains the
      milestone's title, its aim, its gate, and one entry per member task
- [x] That body contains no `task N`-shaped reference, asserted against
      `scripts/lib/task-reference-patterns.sh`'s own pattern over the rendered string
- [x] That body contains no bare slice id or series id above the single trailing provenance line
- [x] An existing hand-edited body survives a rebuild byte-for-byte
- [x] A build with no resolvable milestone (no `specs/state.json`, or a non-matching slice id)
      produces today's exact three-line stub
- [x] A member resolvable only from `specs/archive/state.json` still renders an entry
- [x] The how-to-check line names the resolved gate command, with the documented fallback
      rendering when `verification_scope` is absent
- [x] A grep of the changed code finds no agent dispatch and no model call on the body path
- [x] `slice-series.sh` still sources nothing beyond `lib/common.sh` and `deploy-root-guard.sh`
- [x] `bash agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports 0 failed

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-series.sh` - `ss_write_pr_body_if_absent` assembling
  a milestone-derived body from three inlined jq lookups, with the write-once guard and a
  byte-identical degrade path preserved
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - a milestone-seeding fixture
  and new assertions for body content, the no-task-reference constraint, the no-bare-id
  constraint, the write-once contract, and the degrade path
- The regenerated `.claude/` deploy tree (a build artifact of `deploy-headless.sh`, not a
  hand-authored output)
- `specs/714_slice_request_body_from_milestone/summaries/01_slice-request-body-from-milestone-summary.md`
  at completion

## Rollback/Contingency

Each phase closes with its own commit, so reverting is a per-phase `git revert` of a committed,
verified-green state — no working-tree discard is involved and no snapshot is required.

If a rollback of *uncommitted* work becomes necessary mid-phase, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (which names the invocation shape, including its
out-of-scope override flag), then run the destructive command. An ordinary defensive checkpoint
before a risky edit uses `git-snapshot.sh --no-revert`, which is durable without reverting the
working tree.

The behavioral blast radius is small by construction: the only changed runtime path is what gets
printed inside an already-existing file-absence branch. A body already on disk is never rewritten,
so a defective generator cannot damage an operator's hand-edited body, and the D5 degrade path
means a defect in milestone resolution falls back to the output this mechanism produces today
rather than producing nothing.
