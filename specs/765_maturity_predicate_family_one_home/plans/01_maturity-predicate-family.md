# Implementation Plan: Task #765

- **Task**: 765 - Rule on the maturity predicate family and give it one documented home
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/765_maturity_predicate_family_one_home/reports/01_maturity-predicate-family.md
- **Artifacts**: plans/01_maturity-predicate-family.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Three maturity-shaped predicates range over the same `roadmap_milestones[].id` values, each with
its own consumer, and no surface states all three side by side. The ruling this plan implements
is **all three stay** — each answers a question the other two structurally cannot — so the work
is consolidation, not unification: land a comparison table and an explicit
forbidden-substitution list on one durable standards surface, give the one predicate that lacks
a dedicated writeup its own, and point every existing surface at the result.

The ruling was reached by reading each implementation directly rather than trusting its own
header comment, and is re-derived in this plan's own authoring (see Measured Baselines below)
rather than carried from the research report. Phase 1 lands the deliverable; Phase 2 makes it
findable from the three implementations and the schema reference; Phase 3 redeploys.

### Research Integration

The research report's ruling (keep all three) and its recommended home
(`context/standards/repo-level-declarations.md`) are adopted. Its draft table rows are adopted
as a starting point and corrected where this plan's own re-derivation sharpened a cell — notably
predicate (2)'s rule, which is `$n > 0 and $c == $n` over *declared* vs *resolved-and-closed*
ids (a dangling id counts in the denominator and never the numerator), not simply "every member
closed". Its recommendation 3 (optional cross-reference comments in the three implementations'
headers) is adopted deliberately rather than treated as optional: the forbidden-substitution
list only stops a future agent if that agent finds it, and such an agent is reading an
implementation, not browsing the standards tree.

One recommendation is extended. The research proposed cross-referencing from
`state-management-schema.md`; this plan additionally refreshes the target file's own
`index-entries.json` entry (`summary`, `keywords`), because that entry currently describes only
the file's `derived_artifact_probes` content and names nothing about this family — so adaptive
context discovery cannot surface the new section at all. That edit is free: the same entry is
already being rewritten in Phase 1 for its `line_count`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_flag` was set on this dispatch and no roadmap phases are included. The task touches
the surfaces that *document* roadmap-adjacent predicates but advances no roadmap milestone entry
itself, and this plan writes nothing to `specs/ROADMAP.md`.

## Measured Baselines

Measured at plan authoring time against the task's starting commit, recorded here so the
implementer compares against a number this plan committed to rather than one discovered
mid-phase.

- **Starting commit**: `b3ab2d2b4b9c6aafbefc99a16b55c03051bff6ac`
- **Source store clean at measurement**: `git status --porcelain -- agent-system/` returned
  empty, so these measurements genuinely represent the starting commit rather than a dirty tree.
- **Phase 1's selected suites (9)**: green. Measured as a subset of a 10-suite
  `verify-touched.sh` run over a superset path list, which reported `10 passed, 0 failed
  (0 expected, 0 NEW), 0 skipped`.
- **Phase 2's selected suites (18)**: green. The 9 overlapping with the run above, plus a second
  `run-all.sh --only` pass over the other 9, which reported `9 passed, 0 failed (0 expected,
  0 NEW), 0 skipped`.
- **Gate 4 (task-reference lint)**: PASS, no findings. Absolute criteria are therefore legitimate
  for gate 4 throughout this plan.
- **Gate 3 (doc-lint, `check-extension-docs.sh`)**: **FAIL at the starting commit**, with exactly
  **one** hard issue: `deployed script content drift (deployed != extension source):
  scripts/tests/test-milestone-maturity-lib.sh`. This is pre-existing deploy staleness — the
  dispatch's own deploy-freshness context independently reports `core` stale — and is not caused
  by this task. Everything else gate 3 emitted was a `WARN` or a `skipping drift check` line,
  neither of which affects its verdict. Because gate 3's `input_corpus` names both `@extensions`
  and `.claude`, it is a deployed-vs-source drift gate, so Phases 1 and 2 must NOT assert it
  clean; they defer it by name to Phase 3, which redeploys and is the first phase that can
  legitimately assert it.

## Goals & Non-Goals

**Goals**:
- Rule explicitly on whether any of the three predicates can collapse, with per-pair grounds
  checked against live code.
- Land a comparison table naming, per predicate, its rule, home, consumers, and the one sentence
  saying why it is not one of the others — on one durable standards surface.
- Land an explicit forbidden-substitution list, so a future agent reaching for the wrong
  predicate is stopped by a document.
- Give predicate (2) (rendered goal maturity) its own writeup at the same ceremony as the other
  two, which today it lacks.
- Make the new section reachable from all three implementations, from the schema reference, and
  from adaptive context discovery.

**Non-Goals**:
- Any behavioral change to any of the three predicate implementations. The ruling is that no
  collapse is warranted, so no jq program, library function, or guard is rewritten. Only comment
  headers are touched in the implementations.
- Editing `agent-system/extensions/git/commands/slice.md`. It is predicate (1)'s sole external
  consumer and is read to confirm that, but it is concurrent sibling task 748's declared
  territory this cycle and this task must not write to it.
- Restating in the new section the per-pair reasoning the two existing sections already carry
  well. The new section is an index plus the missing third writeup plus the forbidden list, not
  a third copy.
- Populating `load_when.agents[]` / `load_when.task_types[]` on the target file's index entry.
  See Risks for why that is a deliberate exclusion, not an oversight.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future editor treats the new table as authoritative rule text and lets it drift from the implementations | M | M | Every row cites its home as file + function/jq-variable name, so a reader is pointed back at the code; Phase 2's header pointers make the reverse direction work too |
| Placing the new section before the two existing ones reads as superseding them | L | M | Write it as a short index that defers per-pair detail to the two existing sections by name, rather than restating their content |
| `state-management-schema.md`'s predicate (2) paragraph drifts from the new section | M | M | Cross-reference rather than duplicate; the schema row keeps the field-level contract and gains a pointer, not a second copy of the reasoning |
| Phase 2's suite selection includes `test-slice-series.sh` and `test-slice-greenness.sh`; `test-slice-series.sh` is sibling 748's declared file_scope this cycle | M | M | A failure in either is attributed via `git log`/`git show` on that path before being treated as this task's regression — the suites are only *run*, never edited |
| Adding `planner-agent` or a bare agent name to the index entry's `load_when.agents[]` to aid discovery | H | L | Explicitly excluded (see Non-Goals). The adaptive query ORs its agent, task-type, and command dimensions, so a cross-domain shared agent named in one domain entry's `agents[]` loads that content into every unrelated dispatch. The entry stays `on_demand: true` with `load_when` empty; discovery is improved via `summary`/`keywords` only |
| A bare `generate-context-line-counts.sh --write` rewrites a count a concurrent sibling moved | M | M | Use the narrowed `--write --only PATH` form, which corrects only the named entry in that same extension's file |
| Gate 3's single pre-existing drift FAIL is misread as caused by this task | M | M | Baseline recorded above with the exact drifting path; Phases 1-2 defer gate 3 by name to Phase 3 |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is strictly sequential: Phase 2
points at a section Phase 1 creates, and Phase 3 redeploys what both landed.

### Phase 1: Rule on the family and author its one documented home [COMPLETED]

**Goal**: Confirm each predicate's rule, home, and consumer set against live code, then land the
family section — comparison table, predicate (2)'s own writeup, and the forbidden-substitution
list — in `repo-level-declarations.md`, with the derived index entry reconciled in the same
phase.

**Tasks**:
- [x] Confirm predicate (1) against live code: `milestone_maturity_evaluate` in
      `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`. Confirm the rule is
      dispatched (`progress.status` not `planned`) AND every declared member done AND no member
      `partial`/`blocked`, and that `closed` is deliberately absent. *(completed: verified against
      live code lines 154-230)*
- [x] Confirm predicate (1)'s consumer set by reading `agent-system/extensions/git/commands/slice.md`
      itself (STEP 1 and STEP 4), not the library's docstring. **Read only — do not edit that
      file**; it is sibling 748's territory this cycle. *(completed: read-only, confirmed STEP 1
      line ~82, STEP 4 line ~274; file left unmodified)*
- [x] Confirm predicate (2) against live code: `goal_render` inside `MS_RENDER_JQ` in
      `agent-system/extensions/core/scripts/roadmap-integration.sh`. Confirm `$mature` is
      `$n > 0 and $c == $n`, that `$n` counts declared `milestone_ids` while `$c` counts only
      resolved-and-`closed` entries, and that `$n == 0` omits the Maturity bullet entirely.
      *(completed: verified against live code lines 234-275)*
- [x] Confirm predicate (3) against live code: `GOAL_DERIVE_JQ` and its goal-loop guard in
      `agent-system/extensions/core/scripts/milestone-review-handoff.sh`. Confirm the member test
      is `(.status == "closed") or (.b >= 1 and .b_done == .b)`. *(completed: verified at line 477)*
- [x] Re-measure the closed-milestone/zero-batches fact that predicate (3)'s divergence rests on:
      `jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") | {id, b: ((.batches // [])|length)}]' specs/state.json`.
      Record the measured result in the new section as the divergence's own justification. If the
      measurement no longer shows every closed milestone at zero batches, STOP and report — the
      kept divergence's stated grounds would no longer hold and the ruling needs revisiting.
      *(completed: re-measured, same 8 milestones (M8,M16,M6,M5,M10,M11,M15,M9) all at b:0;
      grounds confirmed to still hold)*
- [x] Insert a new `## The Milestone Maturity Predicate Family` section immediately BEFORE the
      existing `## The Maturity Predicate` section, so a reader meets the family overview before
      the two existing deep-dives. Content: a short orienting paragraph; the comparison table
      (columns: Predicate / Rule / Home / Consumer(s) / Why it is not one of the others); a
      dedicated writeup for predicate (2), which has no section of its own on any surface today;
      the measured closed/zero-batches justification; and a **Forbidden Substitutions** list.
      *(completed)*
- [x] Write the Forbidden Substitutions list to cover at least these five, each stating the
      consequence rather than only the prohibition: (a) never gate the goal review handoff on the
      `closed`-only rendered-maturity test — it is vacuous for a goal whose members are
      open-but-fully-done, the exact case the handoff exists to catch, and a closed member
      supplies no batches to enumerate; (b) never compute the roadmap's rendered maturity from
      goal review-readiness — it would render a goal mature while no member has closed,
      conflating declared work done with process complete; (c) never substitute
      `milestone_maturity_evaluate` for either goal-grain predicate — it has no aggregation
      semantics over a `milestone_ids` set, so this is wrong arity, not wrong wording; (d) never
      "fix" the ready-to-cut predicate by requiring `closed` — it would be false for exactly the
      milestones a cut targets, and the member clause would go vacuously true once closing
      emptied the batches; (e) never add a `milestone-maturity-lib.sh` call to the renderer — it
      derives maturity from already-bound `$ms` in one pass, with no second derivation.
      *(completed: all five items (a)-(e) landed)*
- [x] Keep the new section an index, not a third copy: defer predicate (1)'s and predicate (3)'s
      detailed per-pair reasoning to the existing `## The Maturity Predicate` and
      `## The Goal Review-Readiness Predicate` sections by name. *(completed)*
- [x] Refresh the target file's own entry in `agent-system/extensions/core/index-entries.json`:
      extend `summary` so it names this family alongside the `derived_artifact_probes` content it
      currently describes alone, and add family keywords (e.g. `maturity-predicate`,
      `predicate-family`, `forbidden-substitution`). Leave `load_when` empty and `on_demand`
      true — see Non-Goals. *(completed)*
- [x] Reconcile the moved `line_count` in the same phase, narrowed to avoid rewriting a count a
      sibling moved: `bash .claude/scripts/generate-context-line-counts.sh --write --only
      standards/repo-level-declarations.md`. *(deviation: altered — the `--only` value had to be
      the full repo-root-relative path
      `agent-system/extensions/core/context/standards/repo-level-declarations.md`, not the bare
      entry.path; the bare form is refused by the script's own resolution check against
      `KNOWN_FULL_PATHS`. Ran successfully with the full path: line_count corrected 773 -> 833,
      exactly 1 entry changed, `--check` now reports clean)*
- [x] Confirm the landed text carries no task-number reference and no record-versioning language
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). The forbidden-substitution list states
      prohibitions on their own merits; it never attributes one to an earlier draft of the
      document.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: Three counts are asserted here and each is a hypothesis to confirm at
implementation time, not a fact. (a) The target file is 773 lines and its index entry records
`line_count: 773` — confirm with `wc -l` and `jq` before editing, since a sibling or an
intervening commit can move either. (b) The selector returns the 9 suites named under Tier
Justification for this phase's declared path set — re-run `verify-touched.sh` over the set rather
than assuming. (c) Eight closed milestones each declare zero batches (`M8`, `M16`, `M6`, `M5`,
`M10`, `M11`, `M15`, `M9`), measured at plan authoring time from live `specs/state.json` and
re-measured by this phase's own task above; this figure is also the one the research report
asserted, and this plan re-derived it independently rather than carrying it.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/context/standards/repo-level-declarations.md
agent-system/extensions/core/index-entries.json` is the covering check — the selector, run once
over this phase's whole declared path set, returns these 9 real suites with no `__FULL_SWEEP__`
sentinel: `test-batch-admission-lib.sh`, `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`,
`test-roadmap-command-registration.sh` — among which `test-index-entries-schema.sh` and
`test-generate-context-line-counts.sh` are the two that actually check the derived count this
phase moves, both resolving their subject in `source-store` mode so they read this phase's own
edits rather than the stale deployed mirror.

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - gains the new
  family section, inserted immediately before the existing Maturity Predicate section, with all
  existing sections left intact. Confirmed present at authoring time (773 lines, with both
  existing predicate sections located by heading text); if those headings have moved by
  implementation time, locate them by heading text rather than line number and proceed.
- `agent-system/extensions/core/index-entries.json` - the coupled generated surface this phase's
  prose edit moves (`line_count` for `standards/repo-level-declarations.md`, recorded as 773 at
  authoring time), plus the `summary`/`keywords` refresh for the same entry. Confirmed present at
  authoring time; declared here because the prose edit alone moves the derived count.

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/index-entries.json`
  passes cleanly. An absolute criterion is legitimate here: all 9 suites this selects were
  measured green at the starting commit (see Measured Baselines).
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no stale count for
  `standards/repo-level-declarations.md`.
- The new section contains all three predicates in one table, each row naming a home that
  resolves to a real function or jq variable, and a Forbidden Substitutions list covering at
  least the five items enumerated in this phase's tasks.
- Gate 3 (doc-lint) is **not** asserted clean by this phase. It is a deployed-vs-source drift
  gate, measured FAIL at the starting commit with one pre-existing drift issue, and this phase's
  own committed source-store edits necessarily widen that drift until redeploy. It is deferred by
  name to **Phase 3**. Stating this deferral up front is the correct shape, not a deviation.

---

### Phase 2: Make the family section findable from every existing surface [COMPLETED]

**Goal**: Point the schema reference and all three implementations at the new section by name, so
an agent reaching for a predicate meets the forbidden-substitution list without having to know
the standards file exists.

**Tasks**:
- [x] Re-read each target immediately before editing it (concurrent siblings share this tree).
      *(completed: all five targets re-read fresh immediately before their edits; no drift from
      authoring time found)*
- [x] In `agent-system/extensions/core/context/reference/state-management-schema.md`, amend the
      `primary_goals` row (the cell carrying "Goal maturity is NEVER stored: it is derived at
      render time inside `roadmap-integration.sh`'s `MS_RENDER_JQ`...", present at authoring time)
      to cross-reference the new family section by name. Keep the field-level schema contract
      there — it must stay for schema purposes — and add a pointer rather than a second copy of
      the reasoning. If that cell has been reworded by implementation time, attach the pointer to
      whatever sentence now carries the derived-maturity statement rather than reconstructing the
      old wording. *(completed: cell unchanged from authoring time; pointer inserted right after
      the "no `lib/milestone-maturity-lib.sh` call" sentence)*
- [x] Add a one-line header cross-reference in each of the three implementations, naming the new
      section by its heading text, inside the existing comment header (comment regions only — no
      executable line changes):
      `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
      `agent-system/extensions/core/scripts/roadmap-integration.sh`,
      `agent-system/extensions/core/scripts/milestone-review-handoff.sh`. All three confirmed
      present at authoring time. *(completed: all three headers carry the pointer; `git diff`
      confirms every changed line in all three files begins with `#`, i.e. comment region only)*
- [x] Do not restate each predicate's reasoning in its header — the headers already carry it. The
      added line points at the family surface for the *comparison* and the forbidden list only.
      *(completed)*
- [x] Reconcile the `line_count` moved by the `state-management-schema.md` edit, narrowed:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only
      reference/state-management-schema.md`. The three shell scripts are not indexed context
      entries and move no count. *(completed: the edit added text inside an existing table-row
      line rather than adding new lines, so the file's line count stayed 854 before and after;
      --write --only reported 0 changed, and --check confirms clean)*
- [x] Confirm no task-number reference and no record-versioning language in any landed text.
      *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Two assertions to confirm. (a) `state-management-schema.md` is 854 lines
and its index entry records `line_count: 854`, measured at authoring time — confirm before
editing. (b) The selector returns the 18 suites named under Tier Justification for this phase's
declared set, including two slice suites; re-run `verify-touched.sh` over the whole set rather
than assuming, since the selection widens with the three shell paths.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's five declared
paths is the covering check — the selector, run once over the whole set, returns these 18 real
suites with no `__FULL_SWEEP__` sentinel: `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`,
`test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`,
`test-milestone-maturity-lib.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-roadmap-command-registration.sh`, `test-roadmap-generation.sh`,
`test-skill-base-lifecycle.sh`, `test-slice-greenness.sh`, `test-slice-series.sh` — among which
each touched implementation's own suite (`test-milestone-maturity-lib.sh`,
`test-roadmap-generation.sh`, `test-milestone-review-handoff.sh`) is what covers a comment-only
edit that must not have crossed out of its comment region.

**Files to modify**:
- `agent-system/extensions/core/context/reference/state-management-schema.md` - cross-reference
  added to the `primary_goals` row's derived-maturity statement. Confirmed present at authoring
  time (854 lines, statement located).
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - one-line header pointer
  to the family section. Comment region only.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - one-line header pointer to the
  family section. Comment region only.
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - one-line header pointer to
  the family section. Comment region only.
- `agent-system/extensions/core/index-entries.json` - the coupled generated surface this phase's
  prose edit moves (`line_count` for `reference/state-management-schema.md`, recorded as 854 at
  authoring time).

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this phase's five declared paths passes cleanly.
  An absolute criterion is legitimate: all 18 suites this selects were measured green at the
  starting commit (see Measured Baselines).
- **Attribution rule for two of those suites**: `test-slice-series.sh` is concurrent sibling task
  748's declared file_scope this cycle, and `test-slice-greenness.sh` sits in the same adjacent
  area. A failure in either is attributed with `git log`/`git show --name-only` on that path
  before being treated as this task's regression — this phase only runs them, never edits them.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no stale count for
  `reference/state-management-schema.md`.
- Each of the three implementations' headers names the new section, and `git diff` confirms every
  changed hunk in the three shell files lies inside a comment region.
- Gate 3 (doc-lint) is **not** asserted clean by this phase either, for the same reason as Phase
  1; deferred by name to **Phase 3**.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: Regenerate the deployed tree from the source store so the landed edits take effect and
the deployed-vs-source drift gate can be asserted, then close out the task's own verification.

**Tasks**:
- [x] Redeploy under the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`,
      invoked with the Bash tool's `timeout` parameter raised to 600000 (not its 120000ms
      default), per `context/patterns/external-process-wait.md` Rule 1. *(completed: deploy
      landed; internal fast-gate pass reported RESULT=landed_verify_red with 2 of 42 checks
      failed -- both diagnosed as pre-existing/unrelated to this task, see this phase's progress
      file `verification_notes` for the full attribution)*
- [x] Confirm the deployed copy of `repo-level-declarations.md` now carries the new section, and
      that the deployed `index-entries.json`-derived index reflects the refreshed entry.
      *(completed: deployed file is 833 lines with the new section at line 391; deployed
      context/index.json entry carries line_count:833 and the refreshed summary/keywords)*
- [x] Re-run gate 3 and gate 4 and compare against this plan's recorded baseline. *(completed:
      gate 3 (doc-lint) now PASSES fully -- the one pre-existing drift issue cleared on redeploy,
      exactly as this plan anticipated; gate 4 (task-reference lint) PASSES with zero findings,
      matching the absolute baseline)*
- [x] Spot-check that this task's own edits did not disturb the two existing predicate sections.
      *(completed: both `## The Maturity Predicate` and `## The Goal Review-Readiness Predicate`
      confirmed byte-identical to the pre-task commit, in both source store and deployed tree)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which
  is an implicit scope claim over the entire deployed tree that no real declared path can
  express. Declared with the reserved sentinel rather than a real wide path, which would trip
  the coarse-declaration lint and loosen the containment guard for every consumer of this task's
  `file_scope`.

**Verification**:
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh` over the union of this task's own touched paths
  (Phase 1's two plus Phase 2's five), **plus** gate 3 and gate 4, which this phase is the first
  one entitled to assert. The complete gate set is explicitly **deferred to the orchestration
  close** (the once-per-invocation batch gate stage) rather than independently run here. Under a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- **Gate 3 criterion, phrased against the recorded baseline** rather than absolutely: gate 3 was
  FAIL at the starting commit with exactly one hard issue — deployed-vs-source content drift on
  `scripts/tests/test-milestone-maturity-lib.sh`. After this redeploy that pre-existing drift is
  expected to clear, so the criterion is: **gate 3 reports no drift issue attributable to this
  task's own files**, and no NEW hard issue relative to the recorded baseline of one. If the
  pre-existing issue persists, confirm via `git log` that it is not this task's doing before
  treating it as a regression; it predates this task and the dispatch's own deploy-freshness
  context independently reported `core` stale.
- **Gate 4 criterion, absolute**: gate 4 was measured PASS with zero findings at the starting
  commit, so it must still report zero findings. This also confirms no task-number reference
  leaked into any file landed under `agent-system/**`.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no stale count for
  either edited context file.

---

## Testing & Validation

- [x] All three predicate implementations are behaviorally unchanged — `git diff` over the three
      scripts shows comment-region edits only. *(verified: cumulative `git diff` against the
      starting commit shows every changed line in all three scripts begins with `#`)*
- [x] The comparison table names, per predicate: its rule, its home (file + function or jq
      variable), its consumers, and one sentence on why it is not one of the others.
- [x] Predicate (2) has a dedicated writeup, which it lacked on every surface beforehand.
- [x] The forbidden-substitution list is explicit and covers all five items Phase 1 enumerates.
- [x] Each kept divergence carries its own measured justification, including the re-measured
      closed-milestone/zero-batches figure.
- [x] The three implementations and the schema reference all point at the family section by name.
- [x] No file landed under `agent-system/**` carries a task-number reference or
      record-versioning language. *(verified: swept every file this task touched under
      agent-system/, zero matches)*
- [x] `agent-system/extensions/git/commands/slice.md` is unmodified by this task. *(verified:
      `git diff` against the starting commit shows zero changes to that file)*

## Artifacts & Outputs

- A new `## The Milestone Maturity Predicate Family` section in
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`, carrying the
  comparison table, predicate (2)'s own writeup, the measured divergence justification, and the
  forbidden-substitution list.
- A refreshed index entry for that file (`summary`, `keywords`, `line_count`) and a reconciled
  `line_count` for `state-management-schema.md`, both in
  `agent-system/extensions/core/index-entries.json`.
- A cross-reference in `state-management-schema.md`'s `primary_goals` row.
- One-line header pointers in the three predicate implementations.
- A regenerated deployed `.claude/` tree.

## Rollback/Contingency

Every phase is additive prose or a comment line, so reverting is per-file and low-risk. If a
phase must be undone, revert that phase's own commit with `git revert` rather than discarding the
working tree — concurrent siblings share this tree, so no destructive git on uncommitted work,
and no `git-snapshot.sh` in its reverting default mode. If a defensive checkpoint is wanted
before Phase 3's redeploy, use `bash .claude/scripts/git-snapshot.sh 765 --no-revert`, which is
durable without reverting the tree.

If the Phase 1 re-measurement contradicts the closed-milestone/zero-batches fact, do not proceed
to author the table: the kept divergence's stated grounds would no longer hold, the ruling itself
is back in question, and that is a reporting outcome rather than an implementation one.
