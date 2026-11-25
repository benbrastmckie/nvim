# Implementation Plan: Task #709

- **Task**: 709 - Declare the work branch and its maturity predicate
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: 699 (landed, `[COMPLETED]`)
- **Research Inputs**: specs/709_declare_work_branch_and_maturity_predicate/reports/01_work-branch-and-maturity-predicate.md
- **Artifacts**: plans/01_work-branch-and-maturity-predicate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Two things land. Part (a) is a one-line declaration, not a design: `integration_branch`'s field,
shape, reader and documentation are already built and live, so this plan declares the key's
*value* in this repository's own `.claude-extensions.json` and names `/slice` as its second
reader. Part (b) is the real gap: a state-computable "ready to cut" maturity predicate, built on
the member done-ness rule that already exists — extracted once into a shared library and consumed
by every site that asks the question, never reimplemented — and wired into `commands/slice.md`'s
STEP 1 as a pre-proposal admission check that refuses while naming the one unmet clause.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was checked against live state. Results, stated
explicitly even where they only confirm the description:

1. **Source store is the edit target; redeploy via `deploy-headless.sh`** — CONFIRMED unchanged.
   `.claude-extensions.json` resolves `core`'s `source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`; `.claude/` is its deploy mirror.
   One nuance this plan depends on: `.claude-extensions.json` itself sits at the repository root
   and is **not** under `agent-system/**`, so the source-store/deploy-boundary rule does not
   cover it — it is the declarations file, not a deploy artifact. Phase 1 edits it directly and
   correctly.
2. **Stages 1-3 exist and work today** — CONFIRMED by spot check, not re-measured in depth.
   `specs/state.json` carries 9 `roadmap_milestones` entries with `progress`/`gate`/`batches`,
   `/roadmap` and the generated `specs/ROADMAP.md` are present, and
   `rules/pr-prohibition.md` plus `/please` are live. Nothing here changes the plan.
3. **Every batch member claims `commands/slice.md` and/or `scripts/slice-series.sh`** — CONFIRMED
   live against `file_scope`. `commands/slice.md`: 699 (completed), 705, 709, 710, 711, 714, 715.
   `scripts/slice-series.sh`: 699 (completed), 705, 710, 711, 714, 715. This record claims
   `commands/slice.md` only and this plan does **not** add `scripts/slice-series.sh` (see
   Decisions).
4. **`/slice` consumes the predicate as an admission check at proposal time** — the premise that
   `/slice` has a pre-proposal place to put it is CONFIRMED: `commands/slice.md:52` is
   `### STEP 1: Resolution (printed, no question)`, which runs before STEP 2's target prompt and
   STEP 4's proposal. The requirement itself is the record's own, not a measurement.

Four corrections to the research report's own figures, each affecting this plan:

- **A second copy of the done-ness rule already exists.** The report concluded the rule is
  "private to this one script". Live grep finds a second copy in
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`'s `DERIVE_JQ` (around lines
  119-126), self-labelled "the same 'done' definition roadmap-integration.sh's MS_RENDER_JQ
  uses, restricted to the fields this script needs". The extraction's call-site set is therefore
  three, not two — exactly the silent-disagreement hazard the description exists to close.
- **The derivation's location is narrower than reported.** The report placed it "roughly lines
  220-320"; the actual `$done`/`$open` derivation is
  `agent-system/extensions/core/scripts/roadmap-integration.sh:281-287`.
- **Three open records claim `scripts/validate-state.sh`, not two.** Live: 480 (`not_started`),
  566 (`not_started`), 671 (`hold`). The deliberate exclusion holds, more strongly than reported.
- **`/slice` has no milestone notion at all today.** `grep -n "milestone\|roadmap"
  commands/slice.md` returns exactly one line (308, the `integration_branch` mention). The
  admission check must therefore resolve its own candidate milestone; the research report did not
  surface this, and Decisions below rules on it.

### Research Integration

- Part (a) is confirmed stale as literally written: do **not** define a new `specs/state.json`
  field. `integration_branch` is fixed by ruling R4 of
  `specs/decisions/branch-topology-and-landing-strategy.md` as a top-level string key in
  `.claude-extensions.json`, documented **Live** in
  `context/standards/repo-level-declarations.md`'s "The `integration_branch` Declaration", read by
  `batch_admission_integration_branch` in `scripts/lib/batch-admission-lib.sh`, and wired into
  `scripts/orchestrate-cycle-plan.sh`. Only the value was never declared here (verified: the
  repository's `.claude-extensions.json` top-level keys are exactly `extensions` and `version`).
- The report's two open questions — the gate-green signal and the predicate's siting — are both
  ruled on in Decisions below rather than deferred to implementation.
- One mechanism the report did not name is the one this extraction should copy:
  `scripts/lib/roadmap-entries-lib.sh` already exports `ROADMAP_ENTRIES_JQ_DEFS` as a defs
  *string* "so a consumer that already runs one large jq program can prepend it instead of
  shelling out a second time". `MS_RENDER_JQ` is exactly such a program. The new library follows
  that precedent verbatim.
- One commit-blocking coupling the report did not name: `scripts/tests/suite-classification.data`
  requires a row for every discovered suite, and `lint/lint-unit-integration-boundary.sh` "fails
  loudly on an unclassified suite". The new suite's row lands in the same phase as the suite.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in the dispatch context; alignment was read directly from
`specs/state.json`. This record is the **head of milestone M9** ("Cut slices from milestones one
at a time, verified, until the branch is covered") and is its own single-member batch. M9's gate
opens with the clause this record owns: "`/slice` refuses to propose against a work branch failing
a state-computable maturity predicate". M9's `progress.status` is `planned`, and its only declared
batch member is 709 itself — a fact Phase 4's verification turns into a live refusal test case.

## Goals & Non-Goals

**Goals**:
- Declare this repository's `integration_branch` value, arming the two admission refusals the
  existing reader already implements.
- Give the member done-ness rule exactly one home, consumed by every site that asks the question.
- Add a maturity predicate computable from `specs/state.json` alone — no git, no diff, no
  heuristic — returning a verdict plus the one unmet clause.
- Make `/slice` refuse before any proposal when the candidate milestone fails the predicate,
  naming the specific unmet clause and the specific member.
- Document the predicate and name `/slice` as `integration_branch`'s second reader.

**Non-Goals**:
- No new `specs/state.json` field for `integration_branch` (ruling R4 fixes it elsewhere; a second
  declaration surface for one concept is the defect, not the deliverable).
- No change to `scripts/validate-state.sh` — deliberately excluded by the record and confirmed
  claimed by three other open records.
- No score, readiness percentage, cached verdict, or any write-back to `specs/state.json`.
- No merged-request coverage fact, no ledger, no ranking heuristic, and no change to
  `scripts/slice-series.sh`'s three-subcommand surface — those belong to later links in this
  chain, and touching them here would overrun this record.
- No change to the rendered `specs/ROADMAP.md`. Phase 2's extraction is behaviour-preserving;
  byte-identical output is its verification criterion, not a regeneration step.
- No re-derivation of `/slice`'s *selection* rule. The admission check resolves a candidate by
  declared array order only (see Decisions), which is the signal the serializer work later in
  this chain is already mandated to use.

## Decisions

Three rulings this plan makes so the implementer does not improvise them.

**D1 — "Gate green" is read as "dispatched, with all declared work done", and says so.**
`roadmap_milestones[].gate` is free prose ("the closing criterion, never a dated measurement"),
and no stored boolean verdict for it exists anywhere in the schema. The report's Option A
(`progress.status == "closed"`) is **rejected** on two independent grounds: a milestone is cut
into a slice *before* it closes (closing follows the merge, per the review/landing flow
`milestone-review-handoff.sh` implements), so requiring `closed` would make the predicate false
for exactly the milestones `/slice` exists to cut; and `roadmap-agent.md`'s closing convention
drops a closed milestone's completed member ids, which would make the member clause vacuously
true for the rest. The ruling is the report's Option B plus a vacuity guard: the predicate
requires the milestone to have been dispatched (`progress.status` is not `planned`), requires a
non-empty declared member set, and does the substantive work in the member clauses. The library
documents in its own header that it verifies the *declared work* is done and never that the gate
prose is semantically satisfied — no false precision.

**D2 — The predicate lives in one new shared library, not in `slice-series.sh` and not inline.**
`scripts/slice-series.sh` is declared "pure git plumbing", its header fixes "exactly three
subcommands", and its suite asserts that surface statically; a `specs/state.json` reader does not
belong there, and claiming that file would widen this batch head's overlap from one shared file to
two across five open records. Inline jq in `commands/slice.md` is barred outright by the record's
own "do not copy the jq". So: a new `scripts/lib/milestone-maturity-lib.sh` holds the extracted
done-ness defs *and* the predicate, and `commands/slice.md` sources it. Commands sourcing a shared
library is established practice here — `commands/review.md:786` and `commands/todo.md:864` already
source `.claude/scripts/lib/roadmap-entries-lib.sh`.

**D3 — The admission check resolves its candidate by declared array order, and introduces no
ranker.** The predicate itself takes an explicit milestone id and is a pure function. Because
`/slice` carries no milestone notion yet, its admission check resolves the candidate as *the first
entry in `roadmap_milestones` array order whose `progress.status` is not `closed`*. Array order is
already the ordered priority signal `/roadmap` maintains, so this adds no second ranker and is a
strict precursor to the array-order selection the serializer work later in this chain will refine
with merged-ness. The resolver lives in the library as its own function so that refinement edits
one function rather than re-deriving a rule in prose. Measured consequence, recorded here so it is
not met as a surprise: `roadmap_milestones[0]` is M9, whose only declared member is 709 itself, so
until this record reaches a terminal status the first `/slice` invocation after this lands refuses
with `member_not_done` naming 709. That is the predicate working, the refusal is informative, and
the operator's sanctioned remedies are to finish the member or reorder the array via `/roadmap`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Folding `milestone-review-handoff.sh`'s copy collides with record 702, which claims that file | M | M | The overlap is real and unordered. Declare the file in this plan's scope, and at dispatch time add the edge (`update-task-status.sh --depends-on-add`) ordering 702 after 709 rather than excluding the file — leaving a third copy of the rule is the exact failure the record exists to prevent. Surface the edge in the handoff. |
| `suite-classification.data` is also claimed by records 703 and 646 | M | M | A row there is mandatory (commit-blocking lint), and this file is a shared registry every suite-adding record touches. 703 already depends on 709 per M9's recorded rationale; note the 646 overlap in the handoff for an edge if 646 dispatches concurrently. |
| `roadmap-integration.sh` is claimed by record 665 | M | M | Unavoidable: the extraction must land at that call site or the rule keeps two homes. Keep the edit surgical (one `source` line plus swapping the derivation for a call to the shared defs) and record the overlap for an ordering edge. |
| "Harmonizing" the two different `open` definitions changes the renderer's output | H | M | Only `done` is shared. The renderer's `open` (non-terminal in `active_projects`) and the handoff script's `open` (ids not in `done`) differ deliberately for a task absent from both stores — the renderer's "missing" token depends on that difference. Extract `done` and the renderer's own `open`; leave the handoff script's narrower `open` derivation alone. Phase 2's byte-identical check catches a violation. |
| Declaring `integration_branch` arms `off_integration_branch` / `dirty_primary_tree` and refuses a future `/orchestrate` | M | L | This is the declaration's documented purpose, not a side effect. Verified safe here: the checked-out branch is `master`, `origin/HEAD` resolves to `origin/master`, and the dirty test excludes `specs/`, `.claude-extensions.json` and `.memory/` and ignores untracked files. Phase 1 verifies admission still admits on the current tree before moving on. |
| A task number or record-versioning phrase leaks into a file under `agent-system/**` | M | M | Every deliverable file in Phases 2-5 is read outside `specs/**`. Cite durable anchors (filenames, section headings, decision-record names) only. Each phase's verification runs `scripts/check-task-references.sh` over its own touched paths. |
| The predicate grows into a reporting surface | M | L | The record bounds it: a verdict plus one unmet clause. The clause enum is closed at five values in Phase 3; a sixth value, a count, or a percentage is out of scope. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |
| 4 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Declare the integration branch [COMPLETED]

**Goal**: Give this repository's already-built `integration_branch` reader a value to read, arming
the two admission refusals it implements.

**Tasks**:
- [x] Re-confirm the key is absent and the branch is as measured: `jq -r 'keys[]'
      /home/benjamin/.config/nvim/.claude-extensions.json` prints exactly `extensions` and
      `version`; `git rev-parse --abbrev-ref HEAD` prints `master`; `git symbolic-ref -q
      refs/remotes/origin/HEAD` prints `refs/remotes/origin/master`. *(completed)*
- [x] Add the top-level key `"integration_branch": "master"` to
      `/home/benjamin/.config/nvim/.claude-extensions.json`, beside `version`, preserving the
      file's existing formatting (edit in place; do not pipe the whole file through `jq`, which
      reflows unrelated records). *(completed)*
- [x] Confirm the reader sees it: source
      `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` and check
      `batch_admission_integration_branch /home/benjamin/.config/nvim` prints `master`.
      *(completed)*
- [x] Confirm admission is not newly refused on the current tree: `batch_admission_evaluate` with
      `dry_run=true` yields `BATCH_ADMISSION_VERDICT=admit` (the dirty test excludes `specs/`,
      `.claude-extensions.json` and `.memory/`, and untracked paths never refuse). *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `.claude-extensions.json` is the repository's shared declarations surface --
the touched-path resolver maps it to 38 suites spanning admission, deploy, commit, routing and
verification -- so no cheaper tier covers it; the covering check is `scripts/verify-touched.sh` over
that one path, which resolves and runs that whole set, with `test-batch-admission-lib.sh` as the
suite that actually exercises the declared key's single reader.

**Files to modify**:
- `/home/benjamin/.config/nvim/.claude-extensions.json` - add the top-level key
  named integration_branch, with value master

**Verification**:
- `jq -r '.integration_branch' .claude-extensions.json` prints `master`, and the file still parses
  (`jq empty`).
- `bash agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` passes.
- `BATCH_ADMISSION_VERDICT` is `admit` for a dry-run evaluation against the current tree.

---

### Phase 2: Extract the member done-ness rule into one shared library [COMPLETED]

**Goal**: Give the done-ness rule exactly one home, and repoint every existing copy at it without
changing any rendered output.

**Tasks**:
- [x] Enumerate every live copy before editing: `grep -rn "archived_projects" \
      agent-system/extensions/core/scripts --include='*.sh'`, then confirm which hits are the
      done-ness rule itself rather than an unrelated archive read. Fold every copy found.
      *(completed: found exactly the two copies the Scope Hypothesis predicted --
      roadmap-integration.sh:283 and milestone-review-handoff.sh:124)*
- [x] Create `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`. Follow
      `scripts/lib/roadmap-entries-lib.sh`'s established contract exactly: sourced never executed,
      sets no shell options, never calls `exit`, internal helpers prefixed `_mml_`, and the jq
      exported as a defs **string** so a consumer already running one large jq program prepends it
      instead of shelling out twice. *(completed)*
- [x] Export `MILESTONE_MATURITY_JQ_DEFS` holding one def that takes the archive object and the
      terminal-status array and returns `{done, open}` with the renderer's exact semantics: `done`
      = terminal in `active_projects`, or absent from `active_projects` and present in the sibling
      archive's `archived_projects`/`completed_projects`/`abandoned_projects`; `open` = non-terminal
      in `active_projects`. State the rule once, in that def's own comment, and nowhere else.
      *(completed: `milestone_maturity_done_open($archive_obj; $active; $terminal)` also returns
      `archived`, since the renderer's title-lookup reduce needs that flattened array too)*
- [x] Rewire `agent-system/extensions/core/scripts/roadmap-integration.sh`: source the new library,
      prepend `${MILESTONE_MATURITY_JQ_DEFS}` into `MS_RENDER_JQ`, and replace the inline
      derivation at lines 281-287 with a call to the shared def. Replace the rule's restatement in
      the `MS_RENDER_JQ` header comment with a pointer to the library. *(completed)*
- [x] Rewire `agent-system/extensions/core/scripts/milestone-review-handoff.sh`: source the new
      library, prepend the defs into `DERIVE_JQ`, and replace its copied `$done` derivation with a
      call to the shared def. **Leave its own narrower `open` derivation untouched** — it is a
      different quantity from the renderer's `open` and the difference is load-bearing.
      *(completed)*
- [x] Confirm no task number and no record-versioning phrasing entered any touched file.
      *(completed: check-task-references.sh --quiet and check-record-versioning.sh --quiet both
      clean (0 blocking) over agent-system/extensions/core)*
- [x] *(deviation: altered — register the new library in
      `agent-system/extensions/core/manifest.json`'s `provides.scripts` list, required for
      `deploy-headless.sh` to actually copy it; not named in Files to modify but covered by
      `__WHOLE_TREE__`)*
- [x] *(deviation: altered — repair three test suites' own isolated `.claude/scripts` fixture
      builders (`test-roadmap-generation.sh`, `test-orchestrate-conclusion-roadmap.sh`,
      `test-migrate-roadmap-to-milestones.sh`) to copy the new library file; not named in Files
      to modify but required for those suites to pass post-extraction, covered by
      `__WHOLE_TREE__`)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: the covering check is `scripts/verify-touched.sh` over the three touched
paths -- which resolves `test-roadmap-generation.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-conclusion-roadmap.sh`, `test-review-stack-prepare.sh`, `test-slice-series.sh`,
`test-skill-base-lifecycle.sh`, `test-migrate-roadmap-to-milestones.sh` and
`test-migrate-roadmap-next-to-state.sh` --
plus a byte-identical `roadmap-integration.sh --print` comparison across the edit, which is what
pins both repointed call sites to unchanged behaviour.

**Scope Hypothesis**: three copies/consumers of the rule exist — the inline derivation at
`scripts/roadmap-integration.sh:281-287`, the `DERIVE_JQ` copy at
`scripts/milestone-review-handoff.sh:119-126`, and the predicate added in Phase 3. The implementer
confirms this with the enumerating `grep` in the first task above before editing, and folds every
copy the grep actually finds rather than the three asserted here.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - NEW: the single home of
  the member done-ness rule, as exported jq defs plus a shell accessor
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - source the library; `MS_RENDER_JQ`
  prepends its defs and calls them instead of deriving `$done`/`$open` inline
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - source the library; its
  own DERIVE_JQ prepends the shared defs and calls them for done, keeping its narrower open
  derivation untouched

**Verification**:
- `bash agent-system/extensions/core/scripts/roadmap-integration.sh --print` output is
  **byte-identical** to the capture taken before the edit (`diff` is empty). A non-empty diff is a
  defect to fix in this phase, never a reason to regenerate `specs/ROADMAP.md`.
- `bash agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` passes.
- `bash agent-system/extensions/core/scripts/milestone-review-handoff.sh` (its own non-mutating
  path) produces the same output as before the edit.
- `grep -c "archived_projects" agent-system/extensions/core/scripts/roadmap-integration.sh
  agent-system/extensions/core/scripts/milestone-review-handoff.sh` shows the rule's jq no longer
  duplicated in either file.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` is clean over the touched
  paths.

---

### Phase 3: Add the maturity predicate and its suite [COMPLETED]

**Goal**: Add the admission predicate and the candidate resolver to the shared library, with a
paired suite that pins the closed clause enum.

**Tasks**:
- [x] Add `milestone_maturity_candidate <state_file>` to the library: prints the `id` of the first
      `roadmap_milestones` entry in array order whose `progress.status` is not `closed`; prints
      nothing when there is none. No ranking, no scoring (D3). *(completed)*
- [x] Add `milestone_maturity_evaluate <state_file> <archive_file> <milestone_id>`, mirroring
      `batch_admission_evaluate`'s established result-variable contract:
      `MILESTONE_MATURITY_VERDICT` (`ready` | `refuse`), `MILESTONE_MATURITY_CLAUSE` (empty on
      `ready`), `MILESTONE_MATURITY_MESSAGE` (empty on `ready`). Return 0 always; never `exit`;
      write nothing to stdout. *(completed)*
- [x] Implement the clause ladder, each step reached only when the one before did not decide, so
      the substantive obstruction is always the one named:
      1. `milestone_not_found` — the id names no entry.
      2. `no_declared_members` — the union of its `batches[].task_ids` is empty (the vacuity guard
         of D1; a closed-and-emptied milestone cannot pass).
      3. `member_partial_or_blocked` — a member's status in `active_projects` is `partial` or
         `blocked`; the message names that member and its status.
      4. `member_not_done` — a member is not done by the shared rule from Phase 2; the message
         names that member.
      5. `milestone_not_dispatched` — `progress.status` is `planned`.
      Use `scripts/lib/status-vocabulary.sh` for the status values rather than inlining literals.
      *(completed: milestone-maturity-lib.sh sources status-vocabulary.sh and gates the
      partial/blocked/planned literals through `status_vocabulary_is_valid` before use, so a
      future enum change degrades the clause test rather than silently comparing a stale string)*
- [x] Document D1 in the library header: what the predicate verifies (the declared work is done)
      and what it explicitly does not (that the `gate` prose is semantically satisfied). No stored
      verdict, no percentage, no write-back. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`
      covering: each of the five clauses; the `ready` case; the done-by-archive case (a member
      absent from `active_projects` and present in the archive) — the clause the shared rule's
      second half exists for; the candidate resolver skipping a `closed` entry; and a missing or
      unparseable state file degrading without killing the caller. *(completed: 30/30 passing)*
- [x] Add the suite's row to `agent-system/extensions/core/scripts/tests/suite-classification.data`
      (TAB-separated `basename<TAB>class<TAB>reason`), in the same phase as the suite itself.
      *(completed)*
- [x] *(deviation: altered — added `# shellcheck disable=SC2034` comments on the three
      ready-path result-variable assignments, matching `batch-admission-lib.sh`'s own
      precedent for the identical pattern; required for the deploy's shellcheck fast-gate to
      pass, not an explicit plan step)*
- [ ] Confirm no task number and no record-versioning phrasing entered any touched file.

**Timing**: 1.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the new functions are called by nothing yet, so the covering check is
`scripts/verify-touched.sh` over the touched paths -- resolving `test-lint-unit-integration-boundary.sh`
`test-run-all-selection.sh` and `test-central-log-lib.sh` for the classification-registry edit --
together with the new paired
suite this phase adds, which the resolver will only return once it exists.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - add the candidate resolver
  and the predicate on top of Phase 2's shared defs
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - NEW: the paired
  suite pinning the five-value clause enum and the done-by-archive case
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - the new suite's required
  classification row (commit-blocking: the boundary lint fails loudly on an unclassified suite)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` passes.
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` reports no
  unclassified suite.
- Sourcing the library under `set -euo pipefail` and calling both functions with a missing state
  file leaves the caller alive.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` is clean over the touched
  paths.

---

### Phase 4: Wire the admission check into `/slice` [COMPLETED]

**Goal**: Make `/slice` refuse before any proposal when the candidate milestone fails the
predicate, naming the one unmet clause.

**Tasks**:
- [x] Confirm the siting assumptions by grep before inserting (see Scope Hypothesis).
      *(completed: `grep -n "integration_branch\|milestone\|roadmap"` returns exactly line 308,
      the integration_branch mention, confirming the Scope Hypothesis)*
- [x] At the **head** of `### STEP 1: Resolution` in
      `agent-system/extensions/core/commands/slice.md`, before the existing `work_ref` block, add
      one bash block that sources `.claude/scripts/lib/milestone-maturity-lib.sh` (the same
      `.claude/scripts/lib/...` form `commands/review.md` and `commands/todo.md` already use),
      resolves the candidate via `milestone_maturity_candidate`, and evaluates
      `milestone_maturity_evaluate`. *(completed)*
- [x] Specify the refusal in prose beside the block: on `refuse`, print
      `MILESTONE_MATURITY_MESSAGE` as a single line and **STOP** — never a partial proposal, never
      a continuation to STEP 2. On `ready`, print one resolution line naming the candidate
      milestone and continue to STEP 2. On no candidate at all (every milestone closed, or no
      milestone layer), print one named line and STOP. *(completed)*
- [x] Add the integration-branch half of admission in the same block: compare the checked-out
      branch against `batch_admission_integration_branch`, and on a mismatch print a named refusal
      naming both branches and STOP. Undeclared stays fail-open with one advisory, matching the
      declaration's documented guarantee. *(completed)*
- [x] Keep every refusal message free of task numbers — `commands/slice.md` is read outside
      `specs/**`. Name the member by its number only where that number is the operator's own
      handle in a runtime-printed message derived from state, never as a prose citation in the
      command body. *(completed: check-task-references.sh --quiet clean over the file)*
- [x] Confirm no record-versioning phrasing entered the file. *(completed: check-record-versioning.sh
      --quiet reports 0 BLOCKING; the file's 1 pre-existing advisory finding, at line 336, is
      unrelated content this phase did not touch)*
- [x] *(deviation: altered — registered `tests/test-milestone-maturity-lib.sh` (added in Phase
      3) in `manifest.json` via `sync-manifest-scripts.sh --write`, caught by this phase's
      deploy's doc-lint rather than at Phase 3 close; covered by `__WHOLE_TREE__`)*
- [x] *(deviation: altered — fixed two shellcheck SC2034 findings in Phase 3's
      `test-milestone-maturity-lib.sh` (an unused `write_fixture` parameter and an unused `read`
      capture), surfaced only once this phase's deploy ran the shellcheck fast-gate)*

**Timing**: 1 hour

**Depends on**: 1, 3

**Verification Tier**: interface

**Tier Justification**: the edit makes `commands/slice.md` the first reader of the predicate and a
second reader of `integration_branch`, so the covering check is the predicate's own suite plus a
live run of the inserted block against this repository's real `specs/state.json`.

**Scope Hypothesis**: `commands/slice.md` carries exactly one `integration_branch` reference (line
308) and no `milestone` or `roadmap` reference at all, so there is no existing candidate-resolution
step to reuse and STEP 1 is the correct insertion point. The implementer confirms with `grep -n
"integration_branch\|milestone\|roadmap" agent-system/extensions/core/commands/slice.md` before
inserting, and re-sites the block if that grep shows otherwise.

**Files to modify**:
- `agent-system/extensions/core/commands/slice.md` - a new admission block at the head of STEP 1
  plus the refusal/continue prose around it

**Verification**:
- The inserted block parses: `bash -n` over the extracted block.
- Run live against this repository: the block refuses with `member_not_done` naming 709, because
  `roadmap_milestones[0]` is M9 whose only declared member is 709 (D3's recorded consequence). This
  is the record's own VERIFY BY refusal case, exercised against real state.
- Run against a fixture copy of `specs/state.json` whose candidate milestone has one `partial`
  member: refuses with `member_partial_or_blocked` naming that member.
- Run against the same fixture with that member set to `completed`: the block prints the resolution
  line and does not stop.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` is clean over
  `commands/slice.md`.

---

### Phase 5: Document, redeploy, and verify end to end [COMPLETED]

**Goal**: Record the declaration's second reader and the predicate's ruling in the declarations
standard, regenerate the deployed tree, and verify the whole chain.

**Tasks**:
- [x] In `agent-system/extensions/core/context/standards/repo-level-declarations.md`'s "The
      `integration_branch` Declaration" section, name `/slice` as a second reader alongside the
      orchestration-admission reader, with the file that implements its check. *(completed)*
- [x] Add a short subsection to the same file documenting the maturity predicate: its library home,
      its single caller, the closed five-value clause enum, and D1's ruling — what "gate green" is
      read as here, and the explicit statement that nothing mechanically verifies the `gate` prose.
      Cross-reference the roadmap closing convention that motivated rejecting the `closed` reading,
      so a future reader does not re-derive the tension (the research report's own context-extension
      recommendation). *(completed: cross-references agents/roadmap-agent.md's "Completed members
      stay while a milestone is open" bullet)*
- [x] Redeploy the source store with the bounded-wait idiom: `timeout 540 bash
      .claude/scripts/deploy-headless.sh` under a Bash tool timeout of 600000
      (`context/patterns/external-process-wait.md` Rule 1). The script's source lives at
      `agent-system/extensions/core/scripts/deploy-headless.sh`; the deployed copy at
      `.claude/scripts/deploy-headless.sh` is the sanctioned entry point to invoke. *(completed:
      verify-deploy's own fast-gate battery PASS -- 41 check(s), 0 failure(s))*
- [x] Run `scripts/verify-touched.sh` over this task's touched paths; if the resolver escalates any
      path to `OWED-NOT-PAID`, add the explicit row to `scripts/tests/suite-selection-map.data`
      (the named normal repair) rather than accepting the escalation. *(completed: no
      OWED-NOT-PAID escalation occurred. SELECT run (121 suites): 119 passed, 1 EXPECTED failure
      (test-gate-cache-equivalence.sh, pre-existing, 0 NEW), 1 skipped. OWED fallback free-cost-class
      run (98 suites, covering the two paths the resolver could not map to a specific suite): 97
      passed, 1 NEW failure (test-lint-state-writer-boundary.sh) that reproduced CLEAN on two
      independent standalone re-runs (28/28, exit 0) and has no relation to this task's touched
      files -- concluded a flake under the ~98-suite parallel run, not a regression; logged as an
      issue*)*
- [x] Confirm the deployed copies match the source store for every file this task touched under
      `agent-system/**`. *(completed: diff -q clean for every touched file)*
- [x] Confirm no task number and no record-versioning phrasing entered any touched file.
      *(completed: check-task-references.sh --quiet and check-record-versioning.sh --quiet both
      clean (0 blocking) over agent-system/extensions/core)*

**Timing**: 1.25 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - name the /slice
  admission check as the integration-branch declaration's second reader, and add the
  maturity-predicate subsection carrying D1's ruling
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, which regenerates the entire deployed
  tree
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - touched only if the
  touched-path resolver escalates one of this task's paths to OWED-NOT-PAID

**Verification**:
- The scoped touched-path check over every path this task modified:
  `bash agent-system/extensions/core/scripts/verify-touched.sh` reports no `OWED-NOT-PAID`
  escalation, and every suite it resolves passes.
- `bash agent-system/extensions/core/scripts/check-task-references.sh` and the
  record-versioning check are clean over every touched path under `agent-system/**`.
- The deploy run exits 0 within its bound, and `.claude/` copies of the touched files match the
  source store.
- The complete gate battery is **explicitly deferred to the orchestration close** (`/orchestrate`'s
  own final move), which owes it once per invocation; this phase does not run an independent full
  battery as its own criterion. A standalone, non-orchestrated run of this phase would run the
  complete set directly instead.

---

## Testing & Validation

- [x] `.claude-extensions.json` declares `integration_branch: "master"` and still parses.
- [x] `roadmap-integration.sh --print` is byte-identical across Phase 2's extraction.
- [x] The done-ness rule's jq exists in exactly one file after Phase 2.
- [x] `test-milestone-maturity-lib.sh` covers all five clauses, the `ready` case, the
      done-by-archive case, and the candidate resolver's `closed`-skipping. *(30/30 passing)*
- [x] `lint-unit-integration-boundary.sh` reports no unclassified suite. *(true for this task's
      own suite; 3 pre-existing unrelated violations under other extensions, logged separately,
      not caused by this task)*
- [x] `/slice`'s admission block refuses with the specific clause and member named, and proceeds
      once the member is complete — the record's own VERIFY BY, exercised both against live state
      and against a fixture.
- [x] `integration_branch` is documented with both readers named, and the predicate's ruling is
      recorded in the declarations standard.
- [x] No task number and no record-versioning phrasing in any file under `agent-system/**`.

## Artifacts & Outputs

- `/home/benjamin/.config/nvim/.claude-extensions.json` with the declared `integration_branch`.
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — the single home of the
  member done-ness rule, the candidate resolver, and the maturity predicate.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` and its
  classification row.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` and
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`, both repointed at the shared
  rule.
- `agent-system/extensions/core/commands/slice.md` with a pre-proposal admission check.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` with both readers
  named and the predicate's ruling recorded.
- A regenerated `.claude/` deploy tree.

## Rollback/Contingency

Each phase is independently revertible and committed on its own. Phase 1 is a one-key config edit
reverted by removing the key, which disarms admission exactly as before. Phase 2 is
behaviour-preserving by construction: if the byte-identical check fails and the cause is not quickly
found, revert that phase's three files and the renderer is untouched. Phases 3 and 4 add new code
paths — reverting Phase 4 leaves `/slice` behaving exactly as it does today with the library present
and unused, which is a safe resting state. Phase 5's documentation is additive, and the deploy is
re-runnable from the source store at any time. Before any intentional rollback that would discard
uncommitted work, take a snapshot first (`bash .claude/scripts/git-snapshot.sh 709`); an ordinary
defensive checkpoint mid-phase uses `--no-revert`.
