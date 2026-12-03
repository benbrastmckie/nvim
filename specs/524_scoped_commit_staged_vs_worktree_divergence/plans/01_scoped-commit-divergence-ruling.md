# Implementation Plan: Task #524

- **Task**: 524 - Rule on a staged-vs-working-tree divergence signal for a pathspec commit, and name the partial-stage trap in the staging-scope standard
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: 461, 484, 501, 717 (all open; file-territory sequencing on the shared two-script/one-doc scope)
- **Research Inputs**: specs/524_scoped_commit_staged_vs_worktree_divergence/reports/01_scoped-commit-divergence.md
- **Artifacts**: plans/01_scoped-commit-divergence-ruling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: c92d2de6f97baf792bfce76f486dea223f8be394

## Overview

This plan rules on the question the task record poses and then discharges the documentation
obligation that the record states is owed regardless of the ruling. **The ruling is option (2):
no new gate and no new exit code in `git-commit-scoped.sh`; sub-file partial staging is treated
as structurally unsupported and documented as such.** The evidence for that ruling is set out
below and was re-derived live, not carried. Three editing phases then land the documentation in
the script header, in the staging-scope standard, and as an executable regression pin in the test
suite, and a fourth redeploys the source store and discharges the deployed-vs-source drift gates.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was checked against the live source store at this
plan's authoring time. Results, stated even where they only confirm the description:

1. **Edit target** — CONFIRMED UNCHANGED. `.claude-extensions.json`'s
   `.extensions.core.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`.
2. **V8 / V7 mechanism and line numbers** — MECHANISM CONFIRMED, LINE NUMBERS MOVED (as the
   description itself warned). The V8 header block is now at roughly lines 185-227, not 164-207;
   its pre-commit snapshot implementation begins at line 1096 (`--- V8 pre-commit intent snapshot
   (run BEFORE git add, immediately after filtered_pathspecs is final)`) and the post-commit check
   sits at roughly 1393-1443, not 780-828. The snapshot is confirmed by direct read to take
   `git hash-object` of **working-tree** content with an explicit `absent` sentinel for a file not
   on disk (lines 1185-1191). The `git commit -- <pathspec>` semantics note moved from the
   description's claimed ~259-270 to lines 344-353 and its substance is confirmed verbatim. V7
   reading index **presence** only is confirmed.
3. **"A defensible outcome here is option (2)"** — ACTED ON. This plan rules on the question; see
   `## The Ruling` below for the evidence, which goes beyond the description's own framing.
4. **The standard's documentation gap** — CONFIRMED, LINE NUMBERS MOVED. The
   `### Concurrency Qualifier: Targeted Staging Is Necessary But Not Sufficient` section is now at
   line 286 with its body running through line 320 (next heading at 322), not 223-258. Its quoted
   sentence is a verbatim match apart from em-dash-versus-`--` rendering. A fresh grep for
   `apply --cached` across the whole source store returns **zero hits** — the trap is genuinely
   undocumented, not merely under-emphasized.
5. **The DO-NOT-RE-LITIGATE list and the hand-run qualifier** — CARRIED AS AN EXCLUSION BOUNDARY
   and, for the hand-run point specifically, independently corroborated: there are exactly **two**
   `git add` call sites in non-test source-store scripts, and **zero** `git apply --cached` call
   sites anywhere. See the ruling below, where this measurement is load-bearing.

### Research Integration

The research report's material new finding is adopted and extended. The report established that
`git-commit-scoped.sh` runs an unconditional `git add "${add_pathspecs[@]}"` (line 1219)
immediately before its own commit, re-staging the full current working-tree content of every
positive pathspec — so routing through the script already erases any caller's prior partial
stage, by overwrite rather than by commit-time re-read, and a divergence check placed anywhere
after that `git add` could never fire. Re-confirmed live at line 1219.

This plan adds the measurement that converts that finding into a ruling: there is **no caller
population** for the idiom the check would guard. A grep across the entire source store returns
zero `git apply --cached` occurrences, and the only two `git add` sites outside the test tree
(`scripts/git-commit-scoped.sh:1219` and `scripts/commit-source-store-path.sh:158`) each stage the
full working-tree content of their own named paths immediately before their own commit. No
script-mediated caller pre-stages anything at all.

### Prior Plan Reference

No prior plan. This is the task's first plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` was
set, so no roadmap consultation was performed and no roadmap phases are added. `specs/ROADMAP.md`
does exist in the repository; it was deliberately not read, consistent with the dispatch contract.

## The Ruling

**Option (2): documentation only. No pre-commit divergence check is added to
`git-commit-scoped.sh`, no new gate is created, and no new exit code is consumed.**

The evidence, in the order it bears on the decision:

1. **A gate inside the script is absent from the incident's code path.** The incident's commit was
   a hand-run `git commit -- <pathspec>`. The script was never invoked, so no gate added to it
   could have fired. This is the record's own qualifier, and it is decisive for options (1) and
   (3) specifically, which site their detector inside the script.
2. **The idiom the gate would detect has no caller population in this pipeline.** Zero
   `git apply --cached` call sites exist anywhere in the source store. The two non-test `git add`
   sites both stage whole working-tree paths. There is therefore no in-pipeline caller whose
   narrowing intent a pre-`git add` divergence check could represent.
3. **Consequently the check would misattribute what it finds.** Whatever a pre-`git add`
   index-versus-working-tree comparison discovered would be a concurrent sibling's or a hand-run's
   index residue, not this caller's intent — because this caller never stages. Warning on that is
   noise; refusing on it converts a benign concurrent condition into a blocked commit, the far
   more disruptive failure mode against a script whose existing guards are deliberately fail-open.
4. **The ordinary-edited-after-staging population question is dissolved, not answered.** The
   record asks for evidence on whether a file edited further after staging is a real population
   before choosing REFUSE over WARN. Once no gate is added, that question has no consequence: it
   was a question about a detector's false-positive rate, and there is no detector. This plan
   therefore does not investigate it, and records that as a deliberate consequence of the ruling
   rather than an omission.
5. **Sub-file partial staging cannot be made to work at any posture.** Git's add-and-commit
   granularity is the file regardless of which code path drives it. Option (1)'s refusal variant
   would refuse a pattern the script structurally cannot honor either way — a documentation
   decision wearing code's clothing.

**What documentation-only does not mean.** It does not mean no file changes. The ruling creates
three obligations, two of which the record states independently and the third of which keeps the
first two from going stale:

- **The gate-authority map.** The record requires the plan to state which authority each gate
  consults and why they differ. **V7 consults the index, for path PRESENCE only, immediately after
  the script's own `git add` has run — at which moment the index and the working tree are equal by
  construction, so V7 can never observe a prior, narrower index state. V8 consults the WORKING
  TREE, via `git hash-object` of each enumerated path before `git add` runs, compared against what
  landed in `HEAD` after the commit.** Neither gate reads the index for content, so neither can
  see index-versus-working-tree divergence, and V8 compared a correct MATCH in the cited incident
  precisely because its own operative definition of intent is the working tree. That is V8 working
  to contract, not V8 failing. This belongs in the script's header, where every other gate's
  contract already lives, so that a future reader does not re-derive the question and conclude V8
  is broken.
- **The script's own contract, stated plainly.** For every named path, a caller gets the working
  tree as it stands at commit time. The script's unconditional `git add` is itself a second,
  independent mechanism producing that outcome, distinct from the commit-time re-read the header
  already documents.
- **The trap, named in the standard.** The Concurrency Qualifier section tells a reader that path
  granularity is the file and then routes them to two remedies. It must additionally say that the
  obvious sub-file workaround does not survive a pathspec commit and is therefore not an available
  remedy, leaving the lease and tree isolation as the only sanctioned ones.

## Goals & Non-Goals

**Goals**:

- Rule on the question, with the ruling and its evidence recorded in the durable artifacts rather
  than only in this plan.
- Record the gate-authority map and the plain-language contract in `git-commit-scoped.sh`'s header.
- Name the partial-stage trap explicitly in `git-staging-scope.md`'s Concurrency Qualifier section.
- Convert the "sub-file partial staging does not survive" claim from prose into an executed
  assertion in the test suite, so a future change to the unconditional `git add` breaks a test
  rather than silently falsifying three documents.
- Redeploy the source store and discharge the deployed-vs-source drift gates.

**Non-Goals**:

- Any new gate, refusal, warning, or exit code in `git-commit-scoped.sh`. Exit codes 0-9 remain
  exactly as allocated; code 10 remains unconsumed.
- Any executable behavior change in `git-commit-scoped.sh`. The header edit changes comment lines
  only.
- Re-litigating V5's contended-path lease and first-claim posture; V8's existence, its
  working-tree snapshot, or its exit code 5; the bare-`git commit` prohibition; or the settled
  bare-directory-pathspec policy and its lint.
- Investigating the edited-after-staging caller population (dissolved by the ruling; see evidence
  item 4).
- Amending `scripts/commit-source-store-path.sh`, which lines 158-166 show to be a **second,
  independent** `git add -- <path>` plus `git commit -- <path>` pair outside
  `git-commit-scoped.sh`, carrying the same working-tree-wins property. This is a live finding
  from this plan's own reads, beyond both the record and the research report, and it is
  deliberately left out of scope: the file is not in this record's declared three-file territory,
  and widening into it would collide with the backlog's existing sequencing. It is recorded here
  so the finding is not lost.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A header-comment edit crosses out of the comment block and changes executable behavior | H | L | Phase 1 runs `bash -n` on the source-store copy and a diff read-through confirming every hunk lies inside the leading `#` block |
| The regression pin asserts the documented contract so loosely that it passes for the wrong reason | M | M | Phase 3 pairs the positive pin with a negative control that fails if the partial stage were in fact preserved, and runs the suite in source-store mode so the new case is actually executed |
| Phases 1-3 commit correct-but-undeployed source-store edits, turning the deployed-vs-source drift gates red mid-task | M | H (certain) | Those gates (3, 5, 13 — identified from `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are deferred BY NAME to Phase 4 and asserted nowhere earlier |
| `verify-touched.sh` resolves the deployed `run-all.sh` first, so Phase 3's new test case would not be executed at all | H | H | Phase 3 declares its true-read mechanism explicitly: the source-store `run-all.sh` form, confirmed at authoring time to select source-store mode and run the source-store suite file |
| Editing an indexed `context/**` file silently staleness the derived `index-entries.json` `line_count` | L | H (certain) | Phase 2 declares `index-entries.json` in its own `Files to modify` and reconciles it in-phase via `generate-context-line-counts.sh --write`; Phase 4's regeneration touches it again |
| Scope creep into a code change after the ruling says not to | M | L | The Non-Goals list above is the exclusion boundary; the implementer treats any impulse toward a gate as out of scope and records it rather than acting on it |
| A concurrent sibling writer edits one of the three declared files mid-dispatch — the very hazard this record reports | M | M | The record's dependency edges already serialize this task against every open task naming `git-commit-scoped.sh`; the implementer reviews `git status --short` and `git diff --staged` before each commit per the required review flow |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files.

### Phase 1: Record the ruling and the gate-authority map in the script header [COMPLETED]

**Goal**: `git-commit-scoped.sh`'s header states its own plain-language contract, the
per-gate authority map, and the ruling that no divergence gate is added — so a future reader
reaching the same question finds it already answered rather than re-deriving it and concluding V8
is defective.

**Tasks**:

- [x] Re-derive the live line numbers for the V7 block, the V8 block, the exit-code block, and the
      `git commit -- <pathspec>` semantics note before editing; they moved between record creation
      and this plan and will move again.
- [x] Extend the existing semantics note (around line 344) with the second, independent mechanism:
      the script's own unconditional `git add` at line 1219 re-stages the full current working-tree
      content of every positive pathspec immediately before the commit, so a caller's prior
      sub-file partial stage is discarded by overwrite as well as by commit-time re-read.
- [x] State the script's contract in one plain sentence: for every named path, a caller gets the
      working tree as it stands at commit time. Sub-file partial staging is unsupported — not
      merely unreliable — and no posture of this script can make it work, because git's
      add-and-commit granularity is the file.
- [x] Add the gate-authority map: V7 consults the index for path PRESENCE only, immediately after
      `git add`, when index and working tree are equal by construction; V8 consults the WORKING
      TREE via `git hash-object` before `git add`, compared against `HEAD` after the commit.
      Neither reads the index for content, so neither can observe index-versus-working-tree
      divergence — and a MATCH from V8 against a narrower pre-existing index is V8 working to
      contract, not failing.
- [x] Record the ruling and its reason: no divergence gate is added, because the idiom has no
      caller population (zero `git apply --cached` sites; both non-test `git add` sites stage whole
      working-tree paths) and because a gate inside this script is absent from the hand-run code
      path where the hazard was observed. State that exit code 10 remains unconsumed.
- [x] Confirm every added line sits inside the leading `#` header comment block and that no
      executable line changed. *(completed: bash -n exits 0; diff read-through confirms every
      hunk is `#`-prefixed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash -n agent-system/extensions/core/scripts/git-commit-scoped.sh` reads
the edited source-store copy directly and is the specific check that catches the one way a
comment-only edit can break this file — a hunk escaping the `#` block — with zero executable lines
changed.

**Scope Hypothesis**: the header's V7 block is at roughly lines 152-179, the V8 block at 185-227,
the exit-code block at 53-110, and the semantics note at 344-353, all measured at commit
c92d2de6f. Confirm each by `grep -n` before editing rather than trusting these numbers.

**Files to modify**:

- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - header comment block only: extend
  the semantics note, add the plain-language contract sentence, add the gate-authority map, record
  the ruling. Exists; confirmed by direct read at authoring time. If the header's structure has
  been reorganized by a sibling task by the time this phase runs, place the additions beside the
  existing per-gate contract paragraphs wherever they then live rather than recreating the old
  layout.

**Verification**:

- `bash -n agent-system/extensions/core/scripts/git-commit-scoped.sh` exits 0.
- A diff read-through confirms every changed hunk lies inside the leading `#` comment block and
  that the executable body is byte-identical.
- The deployed-vs-source drift gates (3, 5, 13) are NOT asserted here; they are deferred by name
  to Phase 4, which is the first phase that can discharge them.

---

### Phase 2: Name the partial-stage trap in the staging-scope standard [COMPLETED]

**Goal**: the Concurrency Qualifier section names the trap explicitly, so a reader who has just
been told that path granularity is the file does not reach for `git apply --cached` as the obvious
sub-file workaround and get a silently unsound result.

**Tasks**:

- [x] Re-derive the live location of the `### Concurrency Qualifier: Targeted Staging Is Necessary
      But Not Sufficient` section (line 286 with its body through 320 at commit c92d2de6f) before
      editing. *(completed: confirmed still at line 286)*
- [x] Immediately after the existing "Path granularity is the file" sentence and before the
      remedies paragraph, state that the obvious sub-file workaround is not available: staging a
      subset of a file's changes (`git apply --cached` or any equivalent) does not survive a
      `git commit -- <pathspec>`, which re-reads the working tree fresh for each named path at
      commit time; and `git-commit-scoped.sh` itself re-stages the full working-tree content of
      every positive pathspec immediately before its own commit, so routing through the sanctioned
      script does not preserve a partial stage either.
- [x] State the consequence plainly: the first-claim contended-path lease and per-dispatch
      working-tree isolation remain the only two sanctioned remedies for the shared-file hazard,
      and sub-file staging is not a third.
- [x] Reconcile the derived `line_count` for this file in `index-entries.json` via
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, which
      writes to the source store and needs only the already-deployed `scripts/` tree. *(completed:
      ran via the deployed `.claude/scripts/generate-context-line-counts.sh --write`; declared
      1361 corrected to actual 1373)*
- [x] Confirm no task-number reference and no record-versioning language entered either file.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**:
`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/git-staging-scope.md agent-system/extensions/core/index-entries.json`
is the specific covering check — the selector was run once over this phase's whole declared path
set at authoring time and mapped it to ten real suites (`test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-git-commit-phase.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh`, `test-roadmap-command-registration.sh`,
`test-todo-move-pair-staging.sh`), measured 10 passed / 0 failed at commit c92d2de6f; the suites'
subject data is the source store itself, so the runner's deploy-tree-first resolution is not a
stale read for this phase's edit.

**Scope Hypothesis**: `git-staging-scope.md` is 1361 lines and `index-entries.json` records
`line_count: 1361` for `standards/git-staging-scope.md`, both measured at commit c92d2de6f;
confirm with `wc -l` and a `grep -n` of the entry before relying on the pairing.

**Files to modify**:

- `agent-system/extensions/core/context/standards/git-staging-scope.md` - add the partial-stage
  trap to the Concurrency Qualifier section. Section exists at line 286; confirmed by direct read
  at authoring time. If the section has been renamed or relocated by a sibling task, place the
  addition wherever the file-granularity sentence then lives rather than recreating the section.
- `agent-system/extensions/core/index-entries.json` - the coupled derived surface: this phase's
  prose edit moves the `line_count` the entry above records. Declared here because the quantity
  moves here; the check that detects the drift (`check-extension-docs.sh` Rule R) is not
  commit-blocking in this repository (no `pre-commit` hook is installed), and the in-phase
  reconciliation above resolves it anyway.

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's two paths>` reports
  10 suites selected, 0 failed — the same set and verdict measured at the starting commit.
- A diff read-through confirms the addition sits inside the Concurrency Qualifier section and that
  the two existing remedies are presented unchanged, not re-litigated.
- `grep` confirms zero task-number references and zero record-versioning phrasings in both files.
- The deployed-vs-source drift gates (3, 5, 13) are NOT asserted here; deferred by name to Phase 4.

---

### Phase 3: Pin the documented contract with a regression test [COMPLETED]

**Goal**: the claim the two preceding phases assert in prose is executed rather than merely
written, so a future change to the unconditional `git add` breaks a test instead of silently
falsifying three documents.

**Tasks**:

- [x] Re-derive the next free test-series prefix and the suite's current length before editing.
      *(completed: confirmed prefixes V/X/Y/Z/AA/BB in use, AB/CC/DD zero hits -- CC is next free;
      suite was 2713 lines before editing)*
- [x] Add a positive case: in a scratch fixture, stage a strict sub-file subset of a tracked file's
      changes into the index, invoke `git-commit-scoped.sh` on that path, and assert that the
      commit landed the FULL working-tree content — i.e. the partial stage did not survive — and
      that the script exited 0 with no divergence diagnostic, since none is specified.
      *(completed: CC1)*
- [x] Add a negative control in the same fixture shape that fails if the partial stage were in
      fact preserved, so the positive case cannot pass for the wrong reason. *(completed: CC2 --
      verified by deliberately breaking CC1's expected value, confirming it then FAILS, then
      restoring)*
- [x] Follow the suite's existing idioms (`common_test_pass` / `common_test_fail`, a
      `build_repo_*`-style fixture helper where one already fits) rather than introducing a
      parallel harness. *(completed: used build_repo covered and run_commit unchanged)*
- [x] Run the suite in source-store mode so the new cases are actually executed, and confirm the
      run reports source-store mode rather than deployed mode. *(completed: confirmed "Mode:
      source-store" in both the single-suite and nine-suite invocations)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the specific covering check is
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-claude-refresh-matcher.sh,test-commit-source-store-path.sh,test-generate-task-order.sh,test-git-commit-phase.sh,test-git-commit-scoped.sh,test-lint-scoped-commit-boundary.sh,test-orchestrate-record-decision.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-unwind-dispatch.sh`
— the selector's complete nine-suite output for this phase's touched path, run through the
source-store form because that is the phase's declared true-read mechanism: the new cases exist
only in the source store, and `verify-touched.sh` resolves the deployed `run-all.sh` first and
would run the stale copy that lacks them.

**Scope Hypothesis**: the suite is 2713 lines at commit c92d2de6f, its case-series prefixes `V`,
`X`, `Y`, `Z`, `AA`, and `BB` are in use, and `AB`, `CC`, and `DD` each return zero hits — so `CC`
is the next free prefix in the established `AA` to `BB` progression. Re-run that grep before
naming the cases.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` - add the positive pin and
  its negative control, before the `Summary` block at the file's end. Exists; confirmed by direct
  read at authoring time.

**Verification**:

- The nine-suite source-store invocation named in this phase's Tier Justification reports
  `Mode: source-store`, runs the source-store suite paths, and exits with 9 passed / 0 failed.
  Measured at commit c92d2de6f: the source-store mode selection and `test-git-commit-scoped.sh`
  itself were confirmed green by running that single-suite form (1 passed / 0 failed), and all nine
  suites were confirmed green under the deployed runner as a subset of Phase 1's 23-suite pass; the
  nine-suite source-store invocation as one call was not itself run at authoring time.
- Deliberately breaking the assertion (temporarily, then restoring) makes the new positive case
  fail — confirming the pin observes the behavior rather than asserting a tautology.
- The deployed-vs-source drift gates (3, 5, 13) are NOT asserted here; deferred by name to Phase 4.

---

### Phase 4: Redeploy the source store and discharge the drift gates [COMPLETED]

**Goal**: the deployed `.claude/**` tree carries the three preceding phases' source-store edits,
and the deployed-vs-source drift gates that those phases deliberately left red are discharged
here, at the first point where they can legitimately be asserted.

**Tasks**:

- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the whole
      deployed tree from the source store. *(completed: deploy landed; see deviation note below)*
- [x] Confirm the three edited files' deployed mirrors carry the new content. *(completed:
      grep-confirmed the ruling text, the trap text, and the CC1/CC2 cases present in the
      deployed .claude/ mirrors of git-commit-scoped.sh, git-staging-scope.md, and
      test-git-commit-scoped.sh respectively)*
- [x] Discharge the deployed-vs-source drift gates that Phases 1-3 deferred by name: gate 3
      (doc-lint), gate 5 (manifest-driven category parity plus content-hash equality), and gate 13
      (whole-tree orphan detection) — the three gates `scripts/gate-registry.data` identifies by an
      `input_corpus` naming both `@extensions` and `.claude`. *(completed: all three PASS in the
      deploy-headless.sh run's own verify-deploy.sh output)*
- [x] Run the scoped touched-path check over this task's own touched paths and record the result.
      *(completed: verify-touched.sh over the 4 touched paths reports 32 passed / 0 failed / 0
      owed)*
- [x] Record explicitly that the complete gate set is deferred to the orchestration close rather
      than independently run in this dispatch. *(completed: recorded here and via issue-record.sh;
      see deviation note below)*

**Deviation note**: `deploy-headless.sh` ran its own internal full `verify-deploy.sh` battery
(bypassing the batch-gate-pending deferral that a standalone `verify-deploy.sh` invocation
observed, which reported `DEFERRED` for this same invocation) and exited 3, reporting 1 of 42
checks failed: gate 20 (orchestrator context budget lock), an eager-load total exceeding its
recorded baseline against `commands/orchestrate.md` and `skills/skill-orchestrate/SKILL.md` —
neither file touched by this task. The deploy itself landed (confirmed by direct grep of the
deployed mirrors, task above). Gates 3, 5, and 13 — this task's own named obligation — all PASS
in that same run. Gate 20's failure is therefore pre-existing or concurrent-sibling drift,
covered by this task's Batch Gate Deferral directive (the complete gate set, including gate 20,
is deferred to the once-per-invocation batch close, never independently discharged here) rather
than a defect this task introduced. Recorded via `issue-record.sh` (class: gate collision,
severity: minor).

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path can express.
- `agent-system/extensions/core/index-entries.json` - regeneration auto-repairs the derived
  `line_count` as a side effect, so this phase touches the file again even though Phase 2 already
  reconciled it.

**Verification**:

- `bash agent-system/extensions/core/scripts/deploy-headless.sh` lands the deploy and the
  deployed mirrors of the three edited files carry the new content. The script's own internal
  full `verify-deploy.sh` battery exited 3 on an unrelated check (gate 20, pre-existing/
  concurrent-sibling drift against files this task never touched) — see the Deviation note
  under Tasks above; this task's own obligation (gates 3, 5, 13, and the scoped touched-path
  check below) is independently confirmed green.
- Gates 3, 5, and 13 — deferred by name from Phases 1-3 — pass here, confirming no residual
  deployed-vs-source drift from this task's commits.
- The scoped touched-path check over this task's own touched paths
  (`bash .claude/scripts/verify-touched.sh <this task's touched paths>`) reports no failures.
- The complete gate set is explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation stage) rather than independently
  invoked as this phase's own criterion. Under a standalone, non-orchestrated run with no such
  close to defer to, `bash .claude/scripts/verify-deploy.sh` runs here directly instead.

---

## Testing & Validation

- [x] `bash -n` on the edited `git-commit-scoped.sh` exits 0 and its executable body is unchanged.
- [x] The ten suites covering the standard and `index-entries.json` pass, matching the 10/0 verdict
      measured at the starting commit.
- [x] `test-git-commit-scoped.sh` passes in source-store mode with the new positive pin and its
      negative control present.
- [x] The new positive pin demonstrably fails when its assertion is temporarily inverted.
- [x] Gates 3, 5, and 13 pass after the Phase 4 redeploy.
- [x] Zero task-number references and zero record-versioning phrasings in every file landing under
      `agent-system/**`.
- [x] The script's documented exit-code allocation is unchanged: 0-9 as before, 10 unconsumed.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — header carrying the plain-language
  contract, the gate-authority map, and the ruling.
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — Concurrency Qualifier
  section naming the partial-stage trap.
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` — the regression pin and
  its negative control.
- `agent-system/extensions/core/index-entries.json` — reconciled derived `line_count`.
- A regenerated deployed `.claude/**` tree.
- An implementation summary recording the ruling, so the decision survives independently of this
  plan file.

## Rollback/Contingency

Every change is additive comment, prose, or test text, with no executable behavior change in any
shipped script, so the blast radius of a revert is the documentation itself. Each phase commits
separately, so a single phase can be reverted with `git revert` of its own commit followed by a
`deploy-headless.sh` re-run to resynchronize the deployed tree. Should the regression pin in Phase
3 prove unable to assert the contract honestly — for instance if the fixture cannot construct a
genuine sub-file partial stage within the suite's harness — the pin is dropped and the
documentation phases stand on their own; that is a reduction in durability, not a failure of the
ruling, and it is recorded as such rather than worked around with a weaker assertion that passes
for the wrong reason.
