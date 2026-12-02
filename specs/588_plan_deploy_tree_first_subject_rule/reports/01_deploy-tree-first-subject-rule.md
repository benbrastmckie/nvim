# Research Report: Task #588

**Task**: 588 - Plan-authoring guidance for a step whose subject resolves from the deployed tree
**Started**: 2026-12-02
**Completed**: 2026-12-02
**Effort**: small (pure-guidance markdown; no executable surface planned)
**Dependencies**: redeploy_phase_declaration_and_gate_criterion (task 509, COMPLETED) — read in full; its rule is reused, not restated or re-decided
**Sources/Inputs**: Codebase read (plan-format.md, plan-format-enforcement.md, planner-agent.md, common.sh, validate-artifact.sh, test-validate-artifact.sh), task 509's landed report/plan/summary, state.json/TODO.md history
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Task 509 already landed a sibling rule — "Pre-redeploy criteria for a deployed-vs-source drift
  gate" (`context/formats/plan-format.md:1065`) — but its `WHEN` clause is deliberately narrow:
  a verification criterion invoking a gate that structurally COMPARES the deployed tree against
  the source store (identified via `scripts/gate-registry.data`'s `input_corpus` column). That
  rule must not be restated or re-decided here.
- This task's own citation (`iss_1794369662047_4YqXde`) is a different guise of the same root
  hazard: a phase's TASK INSTRUCTION, not a verification criterion, named a MUTATING tool
  (`.claude/scripts/init-specs.sh`) whose own code is resolved from the deployed tree. Unlike a
  drift gate (which reports its own staleness loudly, as a FAIL), a stale mutating tool exits 0
  and silently overwrites the very edit the phase just made.
- **Decision**: land this as a new, narrowly-scoped SIBLING subsection in `plan-format.md`
  immediately after 509's clause — not a generalized rule superseding it. The two clauses have
  different triggers (a gate-registry-identified comparison gate vs. any subject, criterion or
  task instruction, resolved from the deployed tree) and different failure signatures (loud FAIL
  vs. silent clean-exit overwrite); merging them would require rewriting 509's already-landed,
  gate-registry-anchored WHEN clause, which this task is explicitly barred from touching.
- Borrow `scripts/lib/common.sh`'s `common_test_resolve_subject` three-value vocabulary
  (`deployed` / `source-store` / `deploy-tree-first`) by name for the new rule's prose, and name
  the three permitted true-read mechanisms exactly as given in the dispatch: pre-edit baseline
  measurement (cite the existing baseline-relative-criteria rule, do not re-specify it), direct
  invocation of the source store's own edited copy, and temporary overwrite-then-restore.
- **Ruling on mechanical enforcement**: advisory prose only, no new `scripts/validate-artifact.sh`
  check. A text-scan for a bare `.claude/**` mention in a phase's task instructions would
  misfire constantly — nearly every meta-task phase legitimately *describes* the deployed mirror
  path of its own edit target (per `source-store-deploy-boundary.md`'s own worked example), and
  distinguishing "this path is being read/executed for its current CONTENT" from "this path is
  named descriptively" is a semantic judgment pattern-matching cannot make reliably. This mirrors
  509's own two stated misfire reasons and adds a third, broader one specific to task-instruction
  text. A narrower, source_dir-to-deployed-path cross-reference check was considered and rejected
  as not "cheap" (see Decisions).
- Propagate the pointer through the same three sites 509 used: `plan-format.md` (the rule
  itself), `rules/plan-format-enforcement.md` (checklist one-liner), and `agents/planner-agent.md`
  (planner-facing MUST/MUST NOT bullet) — this is the mechanism that makes the guidance reachable
  from the planner's own contract, not only from the format document, per the dispatch's own
  constraint.

## Context & Scope

Task 587's implementation hit two guises of one hazard: a plan step whose subject (what it reads
or runs) resolves from the deployed `.claude/**` tree, while the same plan defers redeploy to a
later phase. Task 509 (a prior, now-completed task) already closed the first guise — a
verification criterion asserting an absolute pass/fail on a gate that structurally compares the
deployed tree against the source store. This task's scope is explicitly the SECOND, uncovered
guise: a task instruction (not a criterion) naming a MUTATING tool whose own behavior is resolved
from the deployed tree, generalized to cover task instructions as well as criteria, and to cover
"any subject resolved from the deployed tree" rather than only a drift-comparison gate.

The dispatch names two anchors to reuse rather than reinvent (`common_test_resolve_subject`'s
mode vocabulary, and `plan-format.md`'s existing "Naming a tool's entry point" sibling site) and
one dependency already filed and landed (509) whose rule must not be restated. It also poses two
explicit judgment calls this report must resolve: (1) one generalized rule vs. two sibling
clauses, with reasoning; (2) whether a mechanical check is cheap enough to build, or whether the
honest ruling is advisory-prose-only.

## Findings

### Codebase Patterns

**`scripts/lib/common.sh`'s `common_test_resolve_subject`** (core, verified by direct read,
`agent-system/extensions/core/scripts/lib/common.sh:368-432`) already settles the deployed-vs-
source-store distinction for test-suite subject resolution with a three-value mode vocabulary:
- `deployed` — resolve the deployed candidate only, or fail. A correctness requirement, never
  overridden by the environment.
- `source-store` — resolve the source-store candidate only, or fail. Also a correctness
  requirement, never overridden.
- `deploy-tree-first` (the default for an empty/unset mode) — resolve the deployed candidate if
  it exists, else the source-store candidate. A PREFERENCE, overridable via the
  `CORE_TEST_SUBJECT_MODE` environment variable. The function's own header records why a global
  flip to source-store-first was rejected: the Inter-Cycle Redeploy Checkpoint's pre/post
  divergence signal depends on a pre-redeploy run resolving the stale deployed copy — i.e. the
  deployed-tree-first default is load-bearing elsewhere in the system and must not be changed.

This vocabulary is the correct shared language for the new plan rule: an author and a test suite
should describe "which tree a subject resolves from" with the same three words, not a parallel
or looser set of terms invented for plan-format.md alone.

**`context/formats/plan-format.md`'s existing sibling sites**, both nested under the document's
`## Verification Tiers` umbrella section (`:401`), which already houses non-criteria-only content
(the `Files to modify` / `__WHOLE_TREE__` rules) alongside criteria-specific rules, confirming
that a task-instruction-covering rule fits structurally in this section without requiring a new
top-level section:

- `### Naming a tool's entry point in verification criteria` (`:987`) — requires a criterion to
  name the repository's sanctioned entry point rather than a bare binary, and to check exit
  status rather than diff stdout only. Explicitly advisory-prose-only, no corresponding
  `validate-artifact.sh` check, "an unresolvable or broken bare binary can exit as if it ran
  cleanly while producing no findings at all" — the same false-clean-exit failure shape this
  task's silent-overwrite hazard shares.
- `### Baseline-relative criteria for a gate that is not green at the starting commit` (`:999`) —
  owns the baseline-relative-verdict mechanism in full (measured at plan time against a NAMED
  starting commit, recorded in the plan). This is mechanism (1) of the three permitted true-read
  mechanisms named in the dispatch; the new rule must cite this section by name rather than
  re-specify how a baseline-relative verdict is formed, matching the dispatch's own instruction.
- `### Pre-redeploy criteria for a deployed-vs-source drift gate` (`:1065`) — task 509's landed
  rule, read in full. Its `WHEN` clause: a criterion invokes a gate identified from
  `scripts/gate-registry.data`'s `input_corpus` column as naming both `@extensions` and `.claude`
  (never a gate-number list frozen in prose), AND the plan has a later `__WHOLE_TREE__`-declaring
  phase. Its `WHAT`: the criterion states its own dischargeable suites plus the drift gate
  deferred BY NAME to the redeploy phase. Its `WHERE`: at or after the redeploy phase. Its
  enforcement: advisory-prose-only, with two explicit misfire reasons (a legitimate
  baseline-relative criterion carries no deferral keyword yet is correct; a criterion may invoke
  the underlying checker script directly rather than `verify-deploy.sh --only-gate N`, defeating
  a gate-number-keyed check).
- `### Verification sweep independence` (`:1107`) — the section immediately following where the
  new rule would be sited; unrelated in subject, confirming `:1065`–`:1107` is the correct
  insertion point (directly after 509's clause, before this one).

**Three-site propagation precedent**: task 509's own landed summary
(`specs/509_redeploy_phase_declaration_and_gate_criterion/.return-meta.json`) confirms its rule
was propagated to exactly three files: `context/formats/plan-format.md` (the rule itself),
`rules/plan-format-enforcement.md` (a one-paragraph checklist mirror, `:73-78`, ending "see
plan-format.md's ... for the full rule" plus a restated enforcement-level line), and
`agents/planner-agent.md` (a planner-facing MUST/MUST-NOT bullet pair inside its numbered
authoring-obligations list, `:262-268`, pointing at the same subsection by name). This is the
exact three-site shape the dispatch's own constraint ("reachable from
`agents/planner-agent.md`'s own contract, not only from the format document") requires this
task's rule to repeat.

**`scripts/validate-artifact.sh`**: no existing check inspects task-instruction prose for a
`.claude/**` mention. The one structurally adjacent check (`:748-820`) flags a deployed-tree path
named directly in a phase's `Files to modify:` field (requiring the `__WHOLE_TREE__` sentinel
instead) — a file_scope-declaration concern, not a true-read-before-execution concern, and not
extensible to this rule without a materially different detection target (free-form task-body
prose and bash command text rather than a structured field). Confirmed by direct grep: no
"Pre-redeploy"/"drift gate"/"deployed-vs-source" string appears anywhere in
`scripts/validate-artifact.sh` or `scripts/tests/test-validate-artifact.sh` — 509's own rule has
zero mechanical check today, which is the directly relevant precedent for this report's
enforcement ruling below.

### External Resources

Not applicable — this is a pure internal plan-authoring-contract question with no external
library or API surface; no web research was performed.

## Recommendations

1. Insert a new `###` subsection into `context/formats/plan-format.md`, sited immediately after
   `### Pre-redeploy criteria for a deployed-vs-source drift gate` (`:1065-1106`) and before
   `### Verification sweep independence` (`:1107`), titled along the lines of **"True-read
   obligation for a pre-redeploy step naming a deployed-tree subject"** (exact wording left to
   the planning phase; must not collide with or paraphrase 509's heading). Content shape:
   - **WHEN**: a phase's verification criterion OR task instruction names a subject (a path, a
     tool invocation, or a command) whose CONTENT is resolved from the deployed `.claude/**`
     tree — i.e. resolved under `deployed` or default `deploy-tree-first` semantics, in the
     vocabulary of `scripts/lib/common.sh`'s `common_test_resolve_subject` (cite by function
     name) — AND an earlier phase of the SAME plan has already made the corresponding source-store
     edit, AND the plan's redeploy phase (the one declaring `` `__WHOLE_TREE__` ``) has not yet
     run.
   - **WHAT**: the step must do ONE of three things, named as the permitted set rather than left
     to invention: (a) run at or after the redeploy phase; (b) declare a pre-edit baseline
     measurement with a baseline-relative verdict — cite `### Baseline-relative criteria for a
     gate that is not green at the starting commit` by name, do not re-specify how that verdict is
     formed; (c) declare that it sources or invokes the source store's own edited copy directly
     (`source-store` mode, not `deployed`); (d) declare a temporary overwrite-then-restore of the
     deployed copy around the step. A step that does none of these, and runs before the redeploy
     phase, is what the rule forbids.
   - **Explicit scope note distinguishing it from 509's clause**: this rule is the sibling of,
     not a restatement of, the drift-gate clause above — that rule binds narrowly on a
     gate-registry-identified comparison GATE inside a verification CRITERION; this rule binds on
     ANY subject (criterion or task instruction) whose content, not merely its pass/fail
     comparison, is resolved from the deployed tree. A plan can satisfy the drift-gate clause in
     full and still carry this defect (e.g. a clean task-instruction invocation of a mutating
     tool), since the two triggers are independent — mirror the "independent triggers" framing
     509's clause already uses relative to the baseline-relative clause, for consistency.
   - **Enforcement level**: advisory prose only — see Decisions below for the misfire reasoning.
2. Propagate a one-paragraph mirror into `rules/plan-format-enforcement.md`, matching the
   existing paragraph shape at `:73-78` (one-sentence summary, "see plan-format.md's `"..."`
   subsection ... for the full rule", "Current enforcement level: advisory prose only, with no
   corresponding `scripts/validate-artifact.sh` check").
3. Extend `agents/planner-agent.md`'s numbered authoring-obligations list (the same list holding
   the existing `:262-268` MUST/MUST-NOT pair for the drift-gate clause) with a parallel
   MUST/MUST-NOT pair pointing at the new subsection by name, so the planner agent encounters the
   rule in its own contract rather than only in the format document — directly satisfying the
   dispatch's placement constraint.
4. Do not touch `scripts/validate-artifact.sh` or `scripts/tests/test-validate-artifact.sh` in
   this change — no check is being built (see Decisions), so the dispatch's conditional
   VERIFY instruction ("if a check is built, pin both flagged and unflagged cases...") does not
   apply. Verification for the eventual plan is therefore the documentary check only: the rule
   present at the sited section, reachable from the planner's own contract, plus a diff
   read-through for the no-task-references / no-record-versioning rules (this report itself
   follows both: no task-number citations above except inside this `specs/**` artifact, and no
   version-lineage language describing the new subsection relative to 509's).

## Decisions

- **One generalized rule vs. two sibling clauses — DECIDED: two sibling clauses.** The drift-gate
  clause's `WHEN` is anchored to a concrete, mechanically-identifiable trigger
  (`scripts/gate-registry.data`'s `input_corpus` column naming both `@extensions` and `.claude`)
  and its `WHAT`/`WHERE` are phrased entirely in terms of a GATE's pass/fail criterion. The new
  guise's trigger is not gate-registry-identifiable at all — a task instruction invoking a
  mutating script has no gate-registry entry — and its failure signature is the opposite of a
  gate's (silent clean exit vs. a loud, correctly-reported FAIL). Folding both into one
  generalized rule would require rewriting 509's landed `WHEN` clause to drop its gate-registry
  anchor, which is explicitly the record that "must not be restated or re-decided under this
  record." Two sibling subsections, cross-referencing each other's independence (as 509's own
  clause already does for baseline-relative criteria), is the correct and lower-risk shape.
- **Mechanical enforcement — DECIDED: advisory prose only.** Three candidate check shapes were
  considered and rejected:
  1. *Bare text-scan for any `.claude/**` mention in task-instruction prose, pre-redeploy,
     without one of three keyword markers nearby.* Rejected: nearly every meta/plan-authoring
     phase legitimately mentions a `.claude/**` path descriptively (as the deployed mirror of its
     own source-store edit target — see `source-store-deploy-boundary-narrative.md`'s own worked
     example), so this would false-flag the overwhelming common case rather than the rare hazard
     case. Distinguishing "resolving this path's current content to execute or compare it" from
     "naming this path as context" is a semantic judgment, not a lexical one.
  2. *Narrower cross-reference: flag a task-instruction's literal `.claude/scripts/<name>.sh`
     invocation only when `<name>.sh`'s source-store mirror was ALSO edited by an earlier phase
     of the SAME plan, with no keyword marker nearby.* This is the precise, low-false-positive
     signal that would actually catch the task 587 hazard (the mutating tool whose own sourced
     library was edited earlier in the same plan). It was rejected as not "cheap": it requires
     per-extension `source_dir`-to-deployed-path mirroring resolution inside a text-scanning
     validator that currently has no such resolution logic, plus cross-phase state threading
     (which earlier phase's `Files to modify` entries correspond to which later phase's task-body
     invocations) that the existing `validate-artifact.sh` per-phase checks do not currently do.
     Building this is a plausible FUTURE follow-up, not something this task's "where cheap"
     constraint licenses building now.
  3. *Keyed on the same `__WHOLE_TREE__`/deployed-path detection the existing `Files to modify`
     check already performs (`:748-820`), extended to task-body text.* Rejected for the same
     reason as (1): that existing check's detection target is a structured field with a narrow,
     enumerable set of legitimate shapes; task-body prose is free text with no such structure, so
     the same detection logic does not transfer without the same false-positive explosion.
  This mirrors 509's own two stated misfire reasons for its narrower, gate-registry-anchored
  check, and extends that same advisory-first judgment to a genuinely harder-to-pattern-match
  surface (free-form task instructions vs. a structured criterion field).
- **Vocabulary reuse — DECIDED**: cite `common_test_resolve_subject`'s three mode names
  (`deployed`, `source-store`, `deploy-tree-first`) verbatim in the new plan-format.md prose,
  rather than inventing parallel terms such as "live tree" / "edited tree" / "pre-redeploy tree".
  No change to `common.sh` itself, its default resolution order, or its environment-override
  semantics is proposed or warranted — the dispatch explicitly forbids this, and nothing found in
  research suggests a reason to revisit it.

## Risks & Mitigations

- **Risk**: a planner reads only `plan-format.md`'s drift-gate clause and assumes it also covers
  task instructions, missing the new sibling clause. **Mitigation**: the new clause's own prose
  explicitly cross-references the drift-gate clause and states the independence of the two
  triggers, matching the pattern 509's clause already uses for the baseline-relative clause — a
  reader who finds one is pointed at the other.
- **Risk**: over time, a contributor "cleans up" the two sibling clauses into one, inadvertently
  reintroducing the gate-registry anchor's scope creep into the task-instruction case (or vice
  versa, loosening the gate case's precision). **Mitigation**: state the two-sibling-clauses
  decision and its reasoning explicitly in the plan-format.md prose itself (not only in this
  research artifact), so the rationale survives independent of this task's own records.
- **Risk**: leaving enforcement advisory-only means the hazard can recur. **Mitigation**: this is
  the same risk 509 already accepted for its own clause, for the same class of reason (false-flag
  risk outweighs mechanical benefit); no new risk is introduced relative to the existing,
  accepted precedent. The follow-up mechanical check sketched in Decisions (option 2) remains
  available as a future, separately-scoped task if the hazard recurs in practice.

## Context Extension Recommendations

None. This is squarely `context/formats/plan-format.md`'s existing domain (the `## Verification
Tiers` section, which already owns the sibling rules this task extends), and the propagation
sites (`rules/plan-format-enforcement.md`, `agents/planner-agent.md`) are the established,
already-documented three-site pattern — no new context file or index entry is warranted.

## Appendix

### Search queries / reads performed
- Direct read: `scripts/lib/common.sh` (header comment and `common_test_resolve_subject`,
  `:368-432`).
- Direct read: `context/formats/plan-format.md` section map (`grep -n "^## \|^### "`) and the
  four relevant subsections in full (`:987-1114`).
- Direct read: `rules/plan-format-enforcement.md` in full (propagation precedent, `:1-78`).
- Direct read: `agents/planner-agent.md:230-280` (planner-facing MUST/MUST-NOT bullets).
- Direct read: task 509's landed `.return-meta.json` (completion summary, modified files,
  memory candidates) and its `TODO.md` entry (status, artifact links).
- grep across `specs/state.json` / `specs/TODO.md` for `redeploy_phase_declaration_and_gate_criterion`
  to locate and confirm the dependency task's number (509) and completed status.
- grep across `scripts/validate-artifact.sh` and `scripts/tests/test-validate-artifact.sh` for
  `drift`/`deploy`/`__WHOLE_TREE__` to confirm current mechanical-enforcement surface and the
  absence of any existing check for 509's own rule (the direct precedent for this report's
  advisory-only ruling).

### References
- `agent-system/extensions/core/scripts/lib/common.sh:368-432`
- `agent-system/extensions/core/context/formats/plan-format.md:987-1114`
- `agent-system/extensions/core/rules/plan-format-enforcement.md:49-78`
- `agent-system/extensions/core/agents/planner-agent.md:230-268`
- `specs/509_redeploy_phase_declaration_and_gate_criterion/.return-meta.json`
- `specs/509_redeploy_phase_declaration_and_gate_criterion/summaries/01_redeploy-phase-gate-criterion-summary.md`
- `specs/587_error_logging_contract_and_central_log/issues.jsonl` (citations `iss_1794369082643_5NQvbe`, `iss_1794369662047_4YqXde`)
