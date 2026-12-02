# Implementation Plan: Task #588

- **Task**: 588 - Plan-authoring guidance for a step whose subject resolves from the deployed tree
- **Status**: [IMPLEMENTING]
- **Effort**: 1.75 hours
- **Dependencies**: redeploy_phase_declaration_and_gate_criterion (landed; its rule is reused, never restated or re-decided)
- **Research Inputs**: specs/588_plan_deploy_tree_first_subject_rule/reports/01_deploy-tree-first-subject-rule.md
- **Artifacts**: plans/01_deploy-tree-first-subject-rule.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Land one new, narrowly-scoped sibling subsection in `context/formats/plan-format.md` stating the
true-read obligation for a plan step whose subject resolves from the deployed `.claude/**` tree
before the plan's own redeploy phase has run, then propagate a pointer to it through the two
sites that put it in front of a plan author and the planner agent respectively
(`rules/plan-format-enforcement.md` and `agents/planner-agent.md`), then redeploy. The change is
pure guidance prose plus one coupled bookkeeping regeneration: no new mechanical check is built,
and that advisory-prose-only outcome is itself a recorded ruling rather than an omission.

All three edits land in the core extension's source store at
`agent-system/extensions/core/` (resolved from `.claude-extensions.json` at
`.extensions.core.source_dir`, verified by direct read during planning), never in the deployed
`.claude/**` mirror.

### Research Integration

The research report settled the two judgment calls this record owed and both are carried into
this plan unchanged:

- **Two sibling clauses, not one generalized rule.** The landed drift-gate clause's `WHEN` is
  anchored to a mechanically identifiable trigger (`scripts/gate-registry.data`'s `input_corpus`
  naming both `@extensions` and `.claude`) and its `WHAT`/`WHERE` are phrased entirely in terms
  of a gate's pass/fail criterion. The guise this record owns is not gate-registry-identifiable
  at all — a task instruction invoking a mutating script has no registry entry — and its failure
  signature is the opposite of a gate's: a silent clean exit that overwrites the phase's own
  edit, rather than a loud and correctly reported FAIL. Folding both into one rule would require
  rewriting the landed clause's gate-registry anchor, which this record is barred from touching.
- **Advisory prose only, no `scripts/validate-artifact.sh` check.** Three candidate check shapes
  were considered and rejected; the decisive one is that distinguishing "this `.claude/**` path
  is being resolved for its current content" from "this path is named descriptively as the
  deployed mirror of the edit target" is a semantic judgment a text scan cannot make, and the
  descriptive case is the overwhelming common case in every meta-task plan. The precise
  low-false-positive variant (cross-referencing a task instruction's `.claude/scripts/<name>.sh`
  invocation against whether an earlier phase of the same plan edited that script's source-store
  mirror) is a plausible future follow-up but requires per-extension `source_dir` mirroring
  resolution and cross-phase state threading that the validator has no facility for — outside
  what this record's "where cheap" constraint licenses.

Verified by direct read during planning, confirming the report's own citations: the three mode
names in `scripts/lib/common.sh`'s `common_test_resolve_subject` header (`deployed` and
`source-store` as correctness requirements never overridden by `CORE_TEST_SUBJECT_MODE`,
`deploy-tree-first` as the overridable preference whose default order the Inter-Cycle Redeploy
Checkpoint's divergence signal depends on); the four relevant `plan-format.md` subsections and
the insertion point between the drift-gate clause and `### Verification sweep independence`; the
existing three-site propagation shape (`plan-format.md` rule, `plan-format-enforcement.md`
checklist paragraph ending in a "see plan-format.md's ... for the full rule" pointer plus a
restated enforcement-level line, `planner-agent.md` MUST/MUST-NOT bullet pair inside its numbered
authoring-obligations list).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided in this dispatch.

### Premise Re-Validation (Carried-Figure Discipline)

Both lines the dispatch extracted as trigger-class shapes were checked against live state, and
both hold:

- **Source-store resolution.** `jq -r '.extensions.core.source_dir' .claude-extensions.json`
  returns `/home/benjamin/.config/nvim/agent-system/extensions/core`; a top-level
  `jq -r '.source_dir'` returns `null`, exactly as the description warns. The source store is
  present on this repository's own filesystem, so this task is correctly sited here.
- **`common_test_resolve_subject`'s mode vocabulary.** Read directly at
  `agent-system/extensions/core/scripts/lib/common.sh:368-432`. The three values, the
  correctness-requirement-vs-preference split, the `CORE_TEST_SUBJECT_MODE` precedence rule, the
  loud rejection of an unrecognized mode, and the recorded reason a global flip to
  source-store-first was rejected are all present verbatim as described. No change to this
  function, its default resolution order, or its override semantics is proposed.

Two additional figures measured at plan time rather than inherited (see the per-phase criteria
below for how they are used): at commit `0ab4bbdeb592ee8251679a80ea3b28400959341e`,
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
PASSED (3 checks, 0 failures), and `bash .claude/scripts/generate-context-line-counts.sh --check`
reported 604 entries checked, 604 exact, 0 mismatch, 0 null, 0 missing source.

## Goals & Non-Goals

**Goals**:

- State, once, in `context/formats/plan-format.md`, the true-read obligation for a plan step —
  verification criterion OR task instruction — whose subject's content resolves from the deployed
  `.claude/**` tree before the plan's own redeploy phase runs.
- Name the permitted set of true-read mechanisms explicitly (three, enumerated) rather than
  leaving an author to invent one, and cite the existing baseline-relative-criteria section by
  name for the mechanism it already owns in full.
- Borrow `common_test_resolve_subject`'s three mode names verbatim so a plan author and a test
  suite describe which tree a subject resolves from with the same words.
- State the two-sibling-clauses decision and its reasoning in the `plan-format.md` prose itself,
  so the rationale survives independent of this task's own records.
- Make the rule reachable from `agents/planner-agent.md`'s own contract, not only from the format
  document.
- Record the advisory-prose-only enforcement ruling, with its misfire reasoning, at the same site
  the sibling clauses record theirs.

**Non-Goals**:

- Restating, re-deciding, widening, or narrowing the landed drift-gate clause. It governs the
  gate-comparison guise and is cited, not rewritten.
- Re-specifying how a baseline-relative verdict is formed. That section owns it; this rule cites
  it.
- Any change to `scripts/lib/common.sh` — including its default resolution order, its three-value
  vocabulary, or its environment-override semantics.
- Any change to `scripts/validate-artifact.sh` or `scripts/tests/test-validate-artifact.sh`. The
  dispatch's conditional VERIFY clause ("if a check is built, pin both the flagged and the
  unflagged cases") does not fire, because the ruling is that no check is built.
- Weakening any gate. Doc-lint reported real drift correctly and `init-specs.sh` behaved exactly
  as written; the defect being fixed is a plan step demanding a true read from a stale subject.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A plan author reads only the drift-gate clause and assumes it covers task instructions too, missing the new sibling | M | M | The new clause's own prose cross-references the drift-gate clause and states the independence of the two triggers, matching the pattern that clause already uses for its own predecessor — a reader who finds one is pointed at the other |
| A later contributor merges the two sibling clauses, reintroducing the gate-registry anchor's scope into the task-instruction case or loosening the gate case's precision | M | L | The two-clause decision and its reasoning are stated in the `plan-format.md` prose itself, not only in this task's artifacts |
| Advisory-only enforcement lets the hazard recur | M | M | Same risk the sibling clause already accepted for the same class of reason; the narrower cross-reference check sketched in the research Decisions section remains available as a separately scoped follow-up if the hazard recurs in practice |
| `plan-format.md` grows longer, competing for an author's attention | L | H | The new subsection is sited as a sibling of the existing entry-point and criterion rules and reuses their framing and vocabulary; every mechanism it permits is a pointer to the section that owns it rather than a second copy. Phase 1 carries an explicit length budget |
| `generate-context-line-counts.sh --write` rewrites a `line_count` for a concurrent sibling's own edited context file and that hunk is staged by mistake | M | L | Measured at plan time: the census is 604/604 exact at `0ab4bbdeb`, so the only mismatch `--write` can introduce is the one Phase 1 itself creates. Phase 1 still runs `--check` first, confirms the sole reported mismatch is `formats/plan-format.md`, and stages only that hunk by explicit file list |
| A concurrent sibling's in-flight edit to `scripts/generate-context-line-counts.sh` changes the behavior Phase 1 invokes | L | L | Phase 1 only invokes that script and never edits it, so it is outside this task's `file_scope`; an unexpected failure there is treated as possibly a sibling's in-flight edit and reported rather than fixed in place, per the dispatch's concurrency note |
| The whole-tree redeploy claim in Phase 3 collides with a concurrent sibling also claiming the whole tree | M | M | Declared honestly via the reserved `` `__WHOLE_TREE__` `` sentinel so the admission layer's whole-tree-claim dimension can serialize the two; never substituted with a real wide path |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan's waves are each a single phase:
the propagation pointers must cite a heading that already exists, and the redeploy must follow
every source-store edit.

**Standing note on gate 3 for every phase below.** Doc-lint (gate 3) is a deployed-vs-source
drift gate — `scripts/gate-registry.data` gives its `input_corpus` as `@extensions,.claude` — and
this plan declares `` `__WHOLE_TREE__` `` in Phase 3. The landed drift-gate clause therefore
binds on every pre-redeploy phase here: gate 3 was measured PASS at
`0ab4bbdeb592ee8251679a80ea3b28400959341e`, and Phases 1 and 2 turn it red by committing
correct-but-undeployed source-store edits. Each pre-redeploy phase's criteria below accordingly
state what that phase can actually discharge, plus gate 3 deferred BY NAME to Phase 3. This is
the correct shape stated up front, not a fallback, and a phase meeting it exactly is not a
deviation. Gate 4 (task-reference lint) is NOT a drift gate — its `input_corpus` is
`@repo,!specs/**` — and it was measured PASS at the same commit, so it is asserted absolutely
below rather than baseline-relative.

### Phase 1: Author the True-Read Subsection in plan-format.md [COMPLETED]

**Goal**: The new sibling subsection exists at its sited position in
`context/formats/plan-format.md`, stating WHEN the rule binds, WHAT a bound step must do, WHERE
it is legitimately asserted, how it differs from its sibling clause and why they stay separate,
and its advisory-prose-only enforcement level with the misfire reasoning behind that ruling. The
coupled `index-entries.json` `line_count` for that file is regenerated in this same phase.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/context/formats/plan-format.md:1065-1114` immediately
      before editing (a sibling may have changed it), confirming the drift-gate clause's closing
      `**Enforcement level**:` paragraph and the `### Verification sweep independence` heading
      that follows it are both still present and still adjacent. *(completed: boundary intact at
      lines 1099-1107, no displacement)*
- [x] Insert one new `###` subsection between them — after the drift-gate clause's enforcement
      paragraph, before `### Verification sweep independence` — headed
      `### True-read obligation for a pre-redeploy step naming a deployed-tree subject`. If a
      sibling's edit has displaced that boundary, site the new subsection immediately after the
      drift-gate clause wherever it now ends, and record the displacement via `issue-record.sh`.
      *(completed)*
- [x] Write the subsection's `**WHEN this rule binds**` paragraph: a phase's verification
      criterion OR task instruction names a subject — a path, a tool invocation, or a command —
      whose CONTENT is resolved from the deployed `.claude/**` tree, i.e. resolved under
      `deployed` or default `deploy-tree-first` semantics in the vocabulary
      `scripts/lib/common.sh`'s `common_test_resolve_subject` establishes (cite that function by
      name and reuse its three mode names verbatim; introduce no parallel terms); AND an earlier
      phase of the SAME plan has already made the corresponding source-store edit; AND the plan's
      redeploy phase — the one declaring `` `__WHOLE_TREE__` `` — has not yet run. *(completed)*
- [x] Write the `**WHAT the step must do instead**` paragraph as two options, the second with
      exactly three permitted forms, named as the permitted set rather than left to invention:
      (i) run at or after the plan's redeploy phase; or (ii) declare explicitly how it gets a
      true read before redeploy, by one of — a pre-edit baseline measurement with a
      baseline-relative verdict (cite
      `### Baseline-relative criteria for a gate that is not green at the starting commit` by
      name; do NOT re-specify how such a verdict is formed); sourcing or invoking the source
      store's own edited copy directly (`source-store` mode, never `deployed`); or a temporary
      overwrite-then-restore of the deployed copy around the step. State plainly that a step
      declaring none of the three, and running before the redeploy phase, is what this rule
      forbids. *(completed)*
- [x] Write the paragraph distinguishing this clause from its sibling, and recording why they
      stay separate rather than merging: the drift-gate clause binds narrowly on a
      gate-registry-identified comparison GATE inside a verification CRITERION, and reports its
      own staleness loudly as a FAIL; this clause binds on ANY subject — criterion or task
      instruction — whose CONTENT, not merely whose pass/fail comparison, resolves from the
      deployed tree, and its failure is silent: a mutating tool resolved from the deployed tree
      regenerates its output from stale logic and overwrites the very edit the phase just made,
      with a clean exit status and nothing in the output to say so. State that the two triggers
      are independent — a plan can satisfy the drift-gate clause in full and still carry this
      defect — mirroring the independent-triggers framing that clause already uses for its own
      sibling. *(completed)*
- [x] Write the `**WHERE legitimately asserted**` line (at or after the plan's own redeploy
      phase) and the `**Enforcement level**: advisory prose only` paragraph, naming the concrete
      misfire reason: a text scan cannot distinguish a path being resolved for its current
      content from a path named descriptively as the deployed mirror of the phase's own
      source-store edit target, and the descriptive case is the common one in every meta-task
      plan, so a check would false-flag the common case rather than the rare hazard. Note that a
      narrower cross-reference check keyed on whether an earlier phase of the same plan edited
      the invoked script's source-store mirror is the plausible future hook, requiring
      per-extension `source_dir` mirroring resolution and cross-phase state threading the
      validator does not have today. *(completed)*
- [x] Keep the subsection within a 45-line budget, pointers preferred over restatement, per the
      dispatch's explicit length constraint. If the draft exceeds it, cut restated material in
      favor of a named cross-reference rather than cutting any of WHEN / WHAT / WHERE / the
      sibling distinction / the enforcement ruling. *(completed: 39 lines, within budget)*
- [x] Grep the new lines for forbidden phrasing before committing: no task-number references
      (`task N`, `tasks N-M`, `(task N)`) and no record-versioning language (`no longer`,
      `previously`, `formerly`, `supersedes`, `used to`, `withdrawn`, a version label on the
      section). The "sibling of, not a restatement of" framing the adjacent clause already uses
      is the sanctioned way to relate the two without draft-lineage phrasing. *(completed: clean)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check` and confirm the ONLY
      reported mismatch is the `formats/plan-format.md` entry in the core extension's
      `index-entries.json`. If any other entry is reported, STOP: that is a concurrent sibling's
      drift, not this phase's, and must be reported rather than absorbed. *(completed: sole
      mismatch confirmed, declared 1497, actual 1536)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write`, then
      `git diff -- agent-system/extensions/core/index-entries.json` and confirm the diff is the
      single `line_count` line for that entry. *(completed: single-line diff confirmed)*
- [x] Commit both files by explicit file list — never a directory or glob pathspec — per the
      dispatch's concurrency note. *(completed)*

**Timing**: 0.9 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/formats/plan-format.md agent-system/extensions/core/index-entries.json` is the covering check, run once over this phase's whole declared path set.

**Scope Hypothesis**: this phase's edit is confined to one new `###` subsection in one markdown
file plus one regenerated `line_count` line in `index-entries.json`, and the `--write` call can
touch no other entry because the census was measured 604/604 exact at
`0ab4bbdeb592ee8251679a80ea3b28400959341e`. The implementer confirms this by the `--check`-then-
`--write`-then-`git diff` sequence in the task list above, and treats any additional reported
entry as a sibling's drift to report rather than a figure to absorb.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - the new `###` subsection, sited between the drift-gate clause and `### Verification sweep independence`
- `agent-system/extensions/core/index-entries.json` - the `formats/plan-format.md` entry's `line_count`, regenerated in this same phase because doc-lint's Rule R fails on a numeric mismatch

**Verification**:
- Diff read-through confirming every changed hunk in `plan-format.md` lies inside the new prose
  subsection, that no adjacent subsection's text was altered, and that WHEN / WHAT (two options,
  three named mechanisms) / WHERE / the sibling distinction with its stay-separate reasoning /
  the enforcement ruling are each present.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/formats/plan-format.md agent-system/extensions/core/index-entries.json`
  exits 0. Measured at plan time, this selects twelve suites:
  `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-index-entries-schema.sh`,
  `test-install-uninstall-extension.sh`, `test-lean-challenge-snapshot.sh`,
  `test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`,
  `test-phase-heading-patterns.sh`, `test-plan-file-scope-harvest.sh`,
  `test-resume-scan-nonconformance.sh`, `test-roadmap-command-registration.sh`,
  `test-validate-artifact.sh`.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 after the `--write` call.
- Gate 4 (task-reference lint) absolute PASS:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0. Asserted absolutely because gate 4 is not a drift gate and was measured PASS at
  `0ab4bbdeb592ee8251679a80ea3b28400959341e`.
- Gate 3 (doc-lint, a deployed-vs-source drift gate) is deferred BY NAME to Phase 3, the
  redeploy phase. An absolute clean pass on it is not asserted here and its red state in this
  phase is expected, not a deviation.

---

### Phase 2: Propagate the Pointer to the Enforcement Rule and the Planner Contract [COMPLETED]

**Goal**: A plan author reading the enforcement checklist, and the planner agent reading its own
authoring-obligations list, each encounter the new rule and are pointed at the subsection that
states it in full — satisfying the dispatch's constraint that the guidance be reachable from
`agents/planner-agent.md`'s own contract, not only from the format document.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/rules/plan-format-enforcement.md` immediately before
      editing, confirming the existing three bolded checklist paragraphs and their shape.
      *(completed)*
- [x] Append one paragraph in exactly that established shape: a bolded one-sentence statement of
      the obligation, then `— see plan-format.md's "True-read obligation for a pre-redeploy step
      naming a deployed-tree subject" subsection under ``## Verification Tiers`` for the full
      rule`, then `**Current enforcement level**: advisory prose only, with no corresponding
      ``scripts/validate-artifact.sh`` check.` Do not restate the three mechanisms here; the
      pointer carries them. *(completed)*
- [x] Re-read `agent-system/extensions/core/agents/planner-agent.md:252-270` immediately before
      editing, confirming the numbered authoring-obligations list and the existing MUST/MUST-NOT
      bullet pair for the drift-gate clause are still shaped as read at plan time. *(completed:
      shaped as expected, item 8)*
- [x] Add a parallel MUST/MUST-NOT bullet pair to that same list, inside the same numbered item
      that already holds the verification-criteria obligations: the positive bullet stating that
      a step whose subject resolves from the deployed tree must either run at or after the
      redeploy phase or declare one of the three named true-read mechanisms, pointing at the new
      subsection by name; the `**MUST NOT**` bullet stating that a pre-redeploy step must not
      silently rely on a deployed-tree read or a deployed-tree mutating-tool invocation, because
      the overwrite is silent and clean-exiting. *(completed)*
- [x] Confirm the heading text cited in both files matches the heading actually written in
      Phase 1, character for character. *(completed: verified identical)*
- [x] Grep the new lines for task-number references and record-versioning phrasing, as in
      Phase 1. *(completed: clean)*
- [x] Commit both files by explicit file list. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/rules/plan-format-enforcement.md agent-system/extensions/core/agents/planner-agent.md` is the covering check, run once over this phase's whole declared path set.

**Files to modify**:
- `agent-system/extensions/core/rules/plan-format-enforcement.md` - one appended checklist paragraph in the established shape, ending in a pointer plus a restated enforcement-level line
- `agent-system/extensions/core/agents/planner-agent.md` - one MUST/MUST-NOT bullet pair added to the existing numbered authoring-obligations item, pointing at the new subsection by name

**Verification**:
- Diff read-through confirming both additions match the established local shape and that the
  cited heading text is identical to the heading Phase 1 wrote.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/rules/plan-format-enforcement.md agent-system/extensions/core/agents/planner-agent.md`
  exits 0. Measured at plan time, this selects one suite:
  `test-plan-file-scope-harvest.sh`.
- Gate 4 absolute PASS:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0, on the same measured-green basis as Phase 1.
- Gate 3 (doc-lint) is deferred BY NAME to Phase 3. Not asserted here.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: The three source-store edits are present in the deployed `.claude/**` tree, the drift
gate deferred by both earlier phases is discharged, and the complete gate set is deferred to the
orchestration close.

**Tasks**:

- [x] Confirm Phases 1 and 2 are committed and the working tree holds no uncommitted hunk of this
      task's own. *(completed: confirmed clean on agent-system/ before deploy)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: RESULT=landed_verify_clean, 42 checks 0 failures)*
- [x] Confirm the new subsection is present in the deployed
      `.claude/context/formats/plan-format.md`, and the two pointers in the deployed
      `.claude/rules/plan-format-enforcement.md` and `.claude/agents/planner-agent.md`. This read
      is legitimately a deployed-tree read because it runs AT the redeploy phase — the first
      option the new rule itself permits. *(completed: all three confirmed present by direct
      grep of the deployed tree)*
- [x] Discharge the gate 3 deferral both earlier phases named:
      `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`.
      *(completed: 3 checks, 0 failures)*
- [x] Commit any deploy-side bookkeeping this task owns by explicit file list, if the deploy
      produces any. *(deviation: the deploy regenerated `.claude-extensions.json` with a
      different extension loadout than before the run; that change is not an effect of this
      task's own source-store edits and is not in this task's declared file_scope, so it was left
      uncommitted and reported via issue-record.sh rather than absorbed — see the
      Rollback/Contingency guidance on concurrent-sibling collisions)*

**Timing**: 0.35 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree; declared with the reserved sentinel so the admission layer's whole-tree-claim dimension can serialize against a concurrent sibling making the same claim

**Verification**:
- The deployed `.claude/context/formats/plan-format.md` contains the new subsection, and the
  deployed `.claude/rules/plan-format-enforcement.md` and `.claude/agents/planner-agent.md` each
  contain their pointer to it by name.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 — this is the discharge point for the gate 3 deferral Phases 1 and 2 stated, and the
  scoped touched-path check that is this phase's own in-dispatch obligation.
- The complete gate set is explicitly DEFERRED to the orchestration close (the once-per-invocation
  batch gate stage), not run independently as this phase's own criterion.

---

## Testing & Validation

- [x] The new subsection is present at its sited position in the source-store
      `context/formats/plan-format.md`, between the drift-gate clause and
      `### Verification sweep independence`. *(completed)*
- [x] The subsection states WHEN it binds, WHAT a bound step must do (two options, with the three
      permitted true-read mechanisms named), WHERE it is legitimately asserted, how it differs
      from the drift-gate clause and why the two stay separate, and its advisory-prose-only
      enforcement level with the misfire reason. *(completed)*
- [x] `common_test_resolve_subject` is cited by name and its three mode names are reused verbatim;
      no parallel vocabulary is introduced and no change to that function is made. *(completed)*
- [x] The baseline-relative-criteria section is cited by name for the mechanism it owns, and that
      mechanism is not re-specified. *(completed)*
- [x] The rule is reachable from `agents/planner-agent.md`'s own contract and from
      `rules/plan-format-enforcement.md`, with the cited heading text matching the written heading
      exactly in both. *(completed)*
- [x] No file landing under `agent-system/**` carries a task-number reference or
      record-versioning phrasing. *(completed: grepped clean)*
- [x] `scripts/validate-artifact.sh` and `scripts/tests/test-validate-artifact.sh` are unchanged,
      consistent with the recorded advisory-prose-only ruling. *(completed: confirmed untouched
      by this task)*
- [x] Gate 3 and gate 4 both PASS at Phase 3, after redeploy. *(completed: 3 checks, 0 failures)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/formats/plan-format.md` — one new `###` subsection
- `agent-system/extensions/core/index-entries.json` — one regenerated `line_count`
- `agent-system/extensions/core/rules/plan-format-enforcement.md` — one appended checklist
  paragraph
- `agent-system/extensions/core/agents/planner-agent.md` — one MUST/MUST-NOT bullet pair
- A regenerated deployed `.claude/**` tree carrying all of the above
- An implementation summary under `specs/588_plan_deploy_tree_first_subject_rule/summaries/`

## Rollback/Contingency

Every phase is a prose or bookkeeping edit to a tracked file, committed per phase by explicit
file list. To revert, `git revert` the phase commits in reverse order and re-run
`bash .claude/scripts/deploy-headless.sh`; no schema, no executable surface, and no state file is
touched, so no migration or data repair is involved. If the Phase 1 insertion point has been
displaced by a concurrent sibling's edit and the new subsection cannot be sited cleanly, stop
after Phase 1, record the collision via `issue-record.sh`, and return `partial` with a
continuation pointer rather than forcing the insertion.
