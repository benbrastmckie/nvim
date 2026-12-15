# Implementation Plan: Task #854

- **Task**: 854 - Stop verify-touched.sh passing silently when it selects no suites
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None (task 848 depends on this task, not the reverse)
- **Research Inputs**: specs/854_verify_touched_zero_suite_gate_map/reports/01_zero_suite_gate_map_research.md
- **Artifacts**: plans/01_zero-suite-gate-map-wiring.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `eb462f1ec`

## Overview

`verify-touched.sh` classifies a touched path it cannot resolve as OWED-NOT-PAID, runs only the
generic `--cost-class free` fallback battery, and exits 0 — so a selection in which *every*
touched path is owed, with zero real covering suites, is indistinguishable at the exit code from a
run that resolved a real suite for every path. Separately, the declaration surface built for
exactly this case (`verification_scope.project_gates`, a consumer repository's own gate scripts)
exists, is documented, and is read by `verification-scope-lib.sh`, but `verify-touched.sh` never
consults it — it is wired only into `orchestrate-build-dispatch.sh`'s advisory prose directive.
This plan closes both halves: it wires `project_gates` into `verify-touched.sh` as a real
classification-and-invocation stage ahead of OWED, and makes a zero-real-coverage run a loud,
non-zero refusal rather than a silent pass. Done when a declaring repository gets automatic
coverage from its own gates, a non-declaring repository gets an unmistakable refusal instead of a
pass, and both behaviors are covered by fixture cases in `test-verify-touched.sh`.

### Research Integration

Findings carried in from `reports/01_zero_suite_gate_map_research.md`:

- The symptom reproduces today at `verify-touched.sh:379-445` and
  `unmapped-fallback-lib.sh:141-168`: `overall_rc` is set only from whichever `run-all.sh`
  invocations actually ran, and the pass verdict reports composition in prose while the exit code
  stays 0.
- `verification_scope.project_gates` already carries exactly the `{name, command, input_corpus,
  accepts_paths}` shape the deliverable's "declared per-project gate map" needs. The gap is
  structural, not cosmetic: `verification-scope-lib.sh`'s own header states `verify-touched.sh`
  reads only readers (a)-(d); `project_gates` is reader (f), consumed today solely by
  `orchestrate-build-dispatch.sh`'s prose.
- The once-per-batch "owed, never forgiven" ledger does not actually hold for this path class:
  `orchestrate-batch-gate.sh:561-565` discharges an owed row on *any* clean full-scope close,
  never on "the owed path was re-verified." The research recommends this be a separate follow-up
  task rather than folded in here; this plan honors that and adds no edit to
  `orchestrate-batch-gate.sh`.
- The research recommends the gate-map wiring and the loud-refusal backstop as **complementary**,
  not as the either/or the dispatch's DELIVERABLE line poses. This plan implements both, for the
  reason the research gives: the wiring alone does nothing for the (today universal) undeclared
  case, and the refusal alone gives a declaring repository no real coverage.
- The research explicitly deferred one decision to this phase — whether the loud refusal should
  also flip `overall_rc` — pending a full caller enumeration. That enumeration was performed this
  dispatch; see `## Decisions`.

### Premise Re-Validation (Carried-Figure Discipline)

Every extracted trigger line from the dispatch's `## Description` was checked against live state
this dispatch. Results stated explicitly, including where they only confirm the description:

1. **"SOURCE STORE IS THE EDIT TARGET ... resolve via `.claude-extensions.json`'s
   `.extensions.core.source_dir`"** — CONFIRMED unchanged. `jq '.extensions.core.source_dir'
   .claude-extensions.json` returns `/home/benjamin/.config/nvim/agent-system/extensions/core`.
   Every edit target in this plan is a source-store path under
   `agent-system/extensions/core/`; no phase names a `.claude/**` path.
2. **"one dispatch had verify-touched.sh select 0 suites and record all 5 touched paths as
   OWED-NOT-PAID ... A zero-suite selection therefore reads as a pass"** — the *mechanism* is
   CONFIRMED against live code (the `overall_rc` path above); the *specific 5-path incident* was
   measured in an external repository and is not re-derivable here. One correction to the
   description's framing, measured this dispatch and material to scope: in **this** repository a
   fully-OWED selection is NOT the common case. `suite_selection_select` run over a
   representative prose-only path
   (`agent-system/extensions/core/context/standards/repo-level-declarations.md`) returns
   `test-batch-admission-lib.sh`, not the sentinel and not nothing — the default backend's grep
   stratum resolves most in-corpus paths. The zero-coverage condition arises for paths genuinely
   outside this repository's own suite corpus, which is exactly the class `project_gates` exists
   to name. This materially de-risks Phase 2 (the refusal will not fire on ordinary in-repo
   prose edits).
3. **"BATCH WITH THE NIX SUITE-MAPPING TASK, DO NOT RUN ALONE ... one shared edit target,
   `scripts/verify-touched.sh`"** — the shared-target premise is **not confirmed**, and the
   research round already corrected it. Task 848's cited symptom (the `__FULL_SWEEP__` sentinel
   reaching a 90-suite battery) cannot be produced by `verify-touched.sh` any more: the sentinel
   is absent from its entire call chain (confirmed this dispatch — `suite_resolver_resolve` over
   every path set in this plan returns real suite basenames and never the sentinel). The live
   sentinel-to-full-sweep collapse is in `verify-deploy.sh --gate8-touched`
   (`verify-deploy.sh:1537-1578`), a different entry point this plan does not touch. The two
   tasks therefore do **not** contend on `verify-touched.sh`. State records task 848 as depending
   on this task, not the reverse, and no sibling in this cycle's territory block claims
   `verify-touched.sh`. This plan proceeds without a co-dispatched 848; correcting 848's own
   description is left to that task's own round, per the research's Decisions section.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and `roadmap_flag` is not
set; no roadmap phases are added. `specs/ROADMAP.md` was not consulted or modified.

## Goals & Non-Goals

**Goals**:
- `verify-touched.sh` reads `verification_scope.project_gates` and classifies a touched path
  falling under a declared gate's `input_corpus` as covered by that gate rather than as OWED.
- A matched gate's `command` is actually invoked, honoring `accepts_paths`, with its exit code
  folded into `overall_rc`.
- A run that resolves zero real covering suites and runs zero project gates, with at least one
  owed path, refuses loudly and non-zero instead of printing a pass verdict.
- Both behaviors are covered by fixture cases in `test-verify-touched.sh`, since no repository
  in this corpus declares `project_gates` today.
- The two documentation surfaces that assert the old behavior are corrected in the same round.

**Non-Goals**:
- Fixing `orchestrate-batch-gate.sh`'s discharge condition (research recommendation 4) — a real
  latent defect, deliberately left as a follow-up rather than folded in.
- Fixing `verify-deploy.sh --gate8-touched`'s sentinel-to-full-sweep collapse — a different
  entry point; it belongs with the corrected task 848.
- Editing task 848's own description or state record — a different task's own artifact.
- Declaring a `verification_scope` key in this repository's own `.claude-extensions.json`. This
  repository declares nothing today and must stay byte-for-byte unaffected; the fixture suite is
  the validation path, not a live self-declaration.
- Any change to `suite-selection-lib.sh` or to `suite-resolver-lib.sh`'s published output shape.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| No live `project_gates` declarer anywhere in this corpus, so the new path is untested against a real declaration | M | H (certain today) | Phase 1 adds fixture cases modeled on Case G's existing sandbox shape, declaring a synthetic `project_gates` entry — never production use as the first test |
| Flipping `overall_rc` breaks an automated consumer | H | L | Caller enumeration performed this dispatch found **zero** mechanical executing callers (see `## Decisions`); the only reader of the exit code outside the fixture suite is a human or agent following a prose directive |
| The refusal fires on ordinary in-repo prose edits, making every prose phase's named verification fail | H | L | Measured this dispatch: in-corpus paths resolve via the grep stratum (see Premise Re-Validation item 2). The refusal predicate is further narrowed to require zero main suites AND zero gates run AND at least one owed path |
| Invoking an arbitrary declared `command` from inside `verify-touched.sh` introduces an unbounded foreground call | M | M | Honor `accepts_paths` exactly as `repo-level-declarations.md` already specifies; for `accepts_paths: false`, the plan does not promise a detached waiter inside the script — see `## Decisions` for the bounded posture Phase 1 takes instead |
| `index-entries.json` is also claimed by sibling task 853 this cycle, and both plans declare `__WHOLE_TREE__` | M | H | Declared honestly in both; `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension plus the Overlap predicate serializes the pair. Re-read the file immediately before editing, stage only this task's own hunks |
| A fixture case that invokes a real gate command leaks outside the sandbox | M | L | The synthetic gate `command` is a sandbox-local stub script recording its argv to a marker file, the same precedent Case D-G already use for `run-all.sh` |

## Decisions

- **The project-gates stage is wired into `verify-touched.sh` itself, not into
  `suite-resolver-lib.sh`.** The research named both as candidate seams.
  `suite_resolver_resolve`'s published output shape is frozen at exactly two line forms (`SELECT
  <suite>` / `UNRESOLVED <path>`), and `suite_resolver_conformance_check` asserts that shape
  against a declared backend's stdout; adding a third `PROJECT-GATE` disposition there would
  break the published contract and the conformance assertion simultaneously. A project gate also
  *runs a command*, which does not belong in a pure-resolution library. The stage therefore sits
  in `verify-touched.sh`, between `suite_resolver_resolve`'s `UNRESOLVED_PATHS` collection and
  the `unmapped_fallback_classify` call.

- **The loud refusal DOES flip `overall_rc` to non-zero.** The research deferred this pending a
  caller enumeration; that enumeration was performed this dispatch and settles it.
  `verify-touched.sh` has **zero** mechanical executing callers: `grep -rn "bash .*verify-touched\.sh"`
  across `agent-system/` returns no invocation outside its own fixture suite, and
  `orchestrate-build-dispatch.sh:1147-1148` only *resolves its path* for interpolation into
  composed prose. Every other mention across `batch-gate-stage.md`, `plan-format.md`,
  `repo-level-declarations.md`, `shell-script-testing.md`, `validate-artifact.sh`, and
  `orchestrate-batch-gate.sh` is documentation or a path/string reference, never an invocation.
  The exit code is therefore read only by a human or agent following a directive, plus
  `test-verify-touched.sh` — whose Case G currently asserts `$? -eq 0` for a fully-OWED run and
  is updated in Phase 2 as part of the same change rather than left to fail.

- **A refusal is distinct from a suite failure in the verdict text.** The existing failure verdict
  ("touched-path run reported a failure -- see the run-all.sh output above") would be misleading
  for a zero-coverage refusal, where no suite failed. Phase 2 emits a third, `FINDING`-prefixed
  verdict string — the convention `verify-touched.sh`'s own preflight already uses — so an agent
  reading a non-zero exit can tell which of the two conditions it is in without reading the
  `run-all.sh` output that does not exist.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: every boundary
below names its own ordering edge.

---

### Phase 1: Wire `project_gates` into the resolution chain ahead of OWED [COMPLETED]

**Goal**: A touched path falling under a declared `project_gates[].input_corpus` prefix is
classified as covered by that gate and the gate's `command` is actually invoked, instead of the
path becoming OWED and getting only the generic fallback battery.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/verify-touched.sh` immediately before editing
      (concurrency: four sibling tasks dispatch this same cycle on this shared tree). *(completed)*
- [x] Add `verification_scope_project_gates "$INVOCATION_ROOT"` resolution alongside the existing
      `tree_roots` / `project_suite_roots` resolution block (around `verify-touched.sh:168-186`),
      reading one compact JSON object per line into an array. Absent/empty output is the normal
      case and must change nothing. *(completed)*
- [x] Insert a classification stage between the `UNRESOLVED_PATHS` collection
      (`verify-touched.sh:~343`) and the `unmapped_fallback_classify` call
      (`verify-touched.sh:~352`): for each unresolved path, test it against each declared gate's
      `input_corpus` entries as repo-root-relative path *prefixes* (the shape the field already
      documents — a prefix/substring test, not a glob), first matching gate wins. A matched path
      is removed from the set handed to `unmapped_fallback_classify` and recorded under a new
      `PROJECT-GATE <path> <gate-name>` disposition. *(completed)*
- [x] Invoke each matched gate's `command` exactly once per gate (not once per path), from the
      invocation root. When `accepts_paths` is literally `true`, append that gate's own matched
      touched paths as arguments; when `false`, invoke `command` with no path arguments. Fold a
      non-zero exit into `overall_rc`. *(completed: command invoked via `bash -c "$cmd \"\$@\"" bash "${paths[@]}"` when accepts_paths is true, `bash -c "$cmd"` otherwise; overall_rc declared ahead of the per-root Run section so a gate failure is never reset to 0)*
- [x] Print matched gates in the existing `resolution summary` block as a `PROJECT-GATE` section,
      alongside `SELECT` / `NO-SUITE-BY-CLASS` / `OWED`, and include the gate count in the pass
      verdict line's composition report. *(completed)*
- [x] Update `verify-touched.sh`'s own header: the library list already sources
      `verification-scope-lib.sh`, so no source line changes; add `project_gates` to the
      `DUAL-MODE` / summary narrative and note the new disposition under `VERDICT STRINGS`.
      *(completed: new "PROJECT GATES" header subsection added after DUAL-MODE, VERDICT STRINGS
      paragraph amended)*
- [x] Correct `verification-scope-lib.sh`'s `Consumers:` header line
      (`verification-scope-lib.sh:93`), which reads `scripts/verify-touched.sh (the entry point;
      reads (a)-(d))` and becomes false the moment this phase lands. This is a comment-only edit
      to a different file, placed here rather than deferred because the claim it carries is
      falsified by this phase specifically and by nothing else. *(completed)*
- [x] Add fixture cases to
      `agent-system/extensions/core/scripts/tests/test-verify-touched.sh`, modeled on Case G's
      existing sandbox + argv-marker shape: (a) a declared well-formed `project_gates` entry
      whose `input_corpus` covers an otherwise-unmapped path classifies `PROJECT-GATE`, invokes
      the stub gate, and writes NO owed record; (b) `accepts_paths: true` appends the matched
      paths to the stub's argv while `accepts_paths: false` does not; (c) a declared entry whose
      `input_corpus` does NOT cover the path leaves Case G's OWED behavior byte-for-byte intact
      (the non-vacuousness contrast this suite's own header requires); (d) a stub gate exiting
      non-zero flips `verify-touched.sh`'s `overall_rc`. *(completed: Cases M, N, O, P added)*
- [x] Run the phase's verification below and commit each green sub-step as it lands. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/verification-scope-lib.sh agent-system/extensions/core/scripts/tests/test-verify-touched.sh` is the narrowing command; the selector run once over this phase's whole declared path set returns `test-orchestrate-batch-gate.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-gate-forecast.sh`, `test-suite-selection-data-shape.sh`, `test-validate-artifact.sh`, `test-verification-scope-lib.sh`, `test-verify-touched.sh` (no `__FULL_SWEEP__`), and the edit adds a new code path inside one script plus a comment-only change in one library, with no externally visible signature change.

**Scope Hypothesis**: three files, no new file created, and no change to `suite-resolver-lib.sh`, `suite-selection-lib.sh`, or `unmapped-fallback-lib.sh`. Confirm at HEAD before editing by re-reading `verify-touched.sh:160-200` and `:335-360` for the two insertion points; if the project-gates stage turns out to require a helper that genuinely belongs in a library, stop and record the deviation rather than silently widening scope. If a `verification_scope`-shaped parse helper is needed, it lands as a `_vt_`-prefixed function inside `verify-touched.sh`, not as a new library file.

**Files to modify**:
- `agent-system/extensions/core/scripts/verify-touched.sh` - project-gates resolution, classification stage, gate invocation, summary + verdict composition, header narrative
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` - `Consumers:` header line corrected from "reads (a)-(d)" to include reader (f); comment-only, no functional change
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` - four new fixture cases for the project-gates stage

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-verify-touched.sh,test-verification-scope-lib.sh,test-suite-resolver-lib.sh,test-unmapped-fallback-lib.sh --jobs auto` passes with 0 failures. This is the real evidence for a source-store edit that has not yet been redeployed: `verify-touched.sh` runs its resolved suites against the DEPLOYED `.claude/scripts/tests/run-all.sh` mirror first, so naming it alone would prove nothing about the source-store edit until Phase 4 lands. Baseline measured at starting commit `eb462f1ec` this dispatch: all four suites GREEN, so an absolute clean-pass criterion is correct here rather than a baseline-relative one.
- A repository declaring no `verification_scope` key shows byte-for-byte unchanged output: re-run Case D and Case G and confirm their assertions are untouched.

---

### Phase 2: Make a zero-real-coverage selection a loud, non-zero refusal [COMPLETED]

**Goal**: A run in which zero real covering suites were selected, zero project gates ran, and at
least one path is owed exits non-zero with a `FINDING`-prefixed verdict that cannot be read as a
pass.

**Tasks**:
- [x] Re-read `verify-touched.sh` immediately before editing. *(completed)*
- [x] Add a zero-coverage predicate at the verdict block (`verify-touched.sh:~440`): true when
      `MAIN_SUITES` is empty AND no project gate ran this invocation (the state Phase 1
      introduces) AND `OWED_PATHS` is non-empty. `--full-sweep` mode is structurally exempt (it
      skips resolution entirely) and must not reach this predicate. *(completed: also gated on
      `overall_rc -eq 0`, so a genuine suite/gate failure is reported by the existing failure
      verdict rather than relabeled)*
- [x] On that predicate, emit a third verdict string, distinct from both existing ones and
      `FINDING`-prefixed per the convention `verify-touched.sh`'s own preflight already uses,
      naming the owed paths and stating explicitly that zero real coverage ran this invocation.
      *(completed)*
- [x] Set a non-zero exit for that condition, distinguishable from a genuine suite failure (the
      existing `overall_rc=1`); confirm the chosen code does not collide with the preflight's
      `exit 2`. *(completed: exit 3, `ZERO_COVERAGE_REFUSAL_RC`)*
- [x] Update `verify-touched.sh`'s `VERDICT STRINGS` header paragraph to name all three verdicts.
      *(completed)*
- [x] Update `test-verify-touched.sh` Case G, which currently asserts `$? -eq 0` for a fully-OWED
      run (`test-verify-touched.sh:249`) and is falsified by this change — change it to assert
      the new non-zero code and the `FINDING` verdict, keeping its owed-record and
      `--cost-class`-invocation assertions intact. *(completed; Case O, this task's own Phase 1
      addition reusing Case G's path, was updated the same way — see progress file deviations)*
- [x] Add a contrasting fixture case: a MIXED run (one resolvable path plus one owed path) still
      exits 0 and prints the ordinary pass verdict, so the refusal is shown to be narrow rather
      than firing on any owed path at all. *(completed: Case Q)*
- [x] Run the phase's verification below and commit each green sub-step as it lands. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

Ordering edge: the predicate reads the "did a project gate run this invocation" state Phase 1
introduces. Written before Phase 1, the refusal would fire on a declaring repository whose gates
did in fact provide real coverage — the exact false positive this ordering prevents.

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-verify-touched.sh` is the narrowing command; the selector run once over this phase's whole declared path set returns `test-orchestrate-build-dispatch.sh`, `test-suite-selection-data-shape.sh`, `test-validate-artifact.sh`, `test-verify-touched.sh` (no `__FULL_SWEEP__`), and the edit is confined to one script's verdict block plus its own fixture suite, with no caller to break (zero mechanical executing callers, enumerated in `## Decisions`).

**Scope Hypothesis**: two files, and no change to any consumer of `verify-touched.sh`'s exit code outside its own fixture suite. The implementer confirms this at HEAD by re-running the enumeration `## Decisions` records — `grep -rn "bash .*verify-touched\.sh\|sh .*verify-touched\.sh" agent-system/ --include=*.sh` — and stops to record a deviation if any executing caller has appeared since this plan was written.

**Files to modify**:
- `agent-system/extensions/core/scripts/verify-touched.sh` - zero-coverage predicate, third `FINDING` verdict string, non-zero exit, `VERDICT STRINGS` header paragraph
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` - Case G exit-code expectation updated; one new mixed-run contrast case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-verify-touched.sh,test-unmapped-fallback-lib.sh,test-suite-selection-data-shape.sh --jobs auto` passes with 0 failures. Source-store suites run directly, for the same pre-redeploy reason given in Phase 1. Baseline at `eb462f1ec`: all three GREEN.
- Manual confirmation that the three verdict strings are pairwise byte-distinct, which Case L already asserts for the existing two — extend that case rather than adding a parallel one.

---

### Phase 3: Correct the two surfaces that assert the old behavior [COMPLETED]

**Goal**: The documentation and composed-prose surfaces that state `project_gates` is read only
by the dispatch directive, and that a fully-OWED run is picked up silently by the once-per-batch
close, match the behavior Phases 1 and 2 landed.

**Tasks**:
- [x] Re-read each target file immediately before editing (sibling task 853 claims
      `index-entries.json` this same cycle). *(completed)*
- [x] In `context/standards/repo-level-declarations.md`'s `## The verification_scope Entry
      Schema` section: add `scripts/verify-touched.sh` to the consumer list for
      `verification_scope_project_gates`, and amend the `project_gates` bullet's closing
      sentence — which currently says an absent declaration "degrades to the existing
      `verify-touched.sh` OWED-NOT-PAID classification plus the once-per-batch close, never a
      block" — to state the new refusal. Amend the fail-open table's `project_gates` rows the
      same way: a declaring repository now gets real mechanical coverage, and an undeclared one
      now gets a loud refusal when coverage reaches zero, while a repository declaring nothing
      still sees no behavior change on any path that resolves. *(completed: field bullet names
      both direct consumers; fail-open table gained two new rows for the matched-gate and
      zero-coverage cases; Decisions Settled's own project_gates bullet also corrected, since it
      carried the same now-false "no loud-failure exception" claim)*
- [x] Add the two-entry-point note the research's Context Extension Recommendation asks for, in
      the same section: `verify-touched.sh` and `verify-deploy.sh --gate8-touched` are parallel
      mechanisms with diverging unmapped-path behavior, and only the former was upgraded to the
      classified OWED / NO-SUITE-BY-CLASS fallback — so a future "why did an unmapped path cause
      a full sweep" report is attributed to the right file on the first pass. State this without
      referencing any task number (this file lands under `agent-system/**`, where
      `rules/no-task-references-in-deliverables.md` applies) and without record-versioning
      language. *(completed: "Two entry points, diverging unmapped-path behavior" paragraph added;
      both lints confirmed clean on the file)*
- [x] In `scripts/orchestrate-build-dispatch.sh`'s `NO APPLICABLE NARROWING FORM` clause
      (`:1328-1340`), amend the sentence asserting that `verify-touched.sh`'s OWED-NOT-PAID
      classification "already covers this case" by recording the path as owed: state that a run
      reaching zero real coverage now refuses non-zero, so an agent reading that exit knows it is
      the expected signal rather than a suite failure. Leave the `UNMAPPABLE CRITERION` clause
      (`:1289-1292`) alone — its claim is about the suite side being "vanishingly rare" and stays
      accurate. *(completed; UNMAPPABLE CRITERION clause left untouched)*
- [x] Review both registration descriptions for `standards/repo-level-declarations.md` against
      the rewritten content and reach a stated conclusion about each, recorded in the phase's own
      notes: (a) its `index-entries.json` `summary` field, which currently enumerates
      `verification_scope (closing_gate, project_gates, project_suite_roots)` — decide whether
      that enumeration still covers the new consumer and two-entry-point content, or needs
      extending; (b) its row in `agent-system/extensions/core/README.md` — confirmed at authoring
      time that **no such row exists** (`grep -n "repo-level-declarations"
      agent-system/extensions/core/README.md` returns nothing), so nothing is owed there; if a
      row has appeared by the time this phase runs, review it the same way as (a). *(completed:
      (a) the enumeration needed extending — it named project_gates generically but said nothing
      about the new direct-consumer split or the two-entry-point content, so the summary was
      extended to name both; `line_count` was also measured at HEAD (934) and updated rather than
      left at the stale starting-commit figure. (b) re-confirmed: still no row in README.md,
      nothing owed)*
- [x] Run the phase's verification below and commit each green sub-step as it lands. *(completed)*

**Timing**: 1 hour

**Depends on**: 2

Ordering edge: the prose states the landed semantics of Phases 1 and 2. Written earlier, it would
be documenting behavior not yet decided — and both amendments turn on the exact refusal condition
and exit code Phase 2 chooses.

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh agent-system/extensions/core/index-entries.json` is the narrowing command; the selector run once over this phase's whole declared path set returns exactly `test-batch-admission-lib.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-force-phases.sh`, `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-recover-message-findings.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-roadmap-command-registration.sh`, and `test-routing-resolution.sh` (no `__FULL_SWEEP__`), and the edits are prose plus one composed `echo` block with no executable logic change.

**Scope Hypothesis**: three declared paths, of which `index-entries.json` may legitimately end up untouched in this phase — its `line_count` for `standards/repo-level-declarations.md` (898 at the starting commit) moves when this phase's prose lands, but `check-extension-docs.sh` Rule R is advisory here (confirmed: no `pre-commit` hook is installed in `.git/hooks/`), so reconciling it in Phase 4's deploy is permitted while the declaration is owed here. The implementer measures the actual new count at HEAD rather than carrying 898 forward.

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - `verification_scope` consumer list, `project_gates` bullet, fail-open table rows, two-entry-point note
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - `NO APPLICABLE NARROWING FORM` clause amended for the new refusal
- `agent-system/extensions/core/index-entries.json` - `line_count` for `standards/repo-level-declarations.md` moves with this phase's prose edit (coupled generated surface; declared here, reconciled in Phase 4); `summary` field reviewed per the registration-description obligation above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-force-phases.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-record-decision.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-unwind-dispatch.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh --jobs auto` passes with 0 failures — the complete selector output for this phase's declared path set, run directly against the source store for the same pre-redeploy reason given in Phase 1. If any of these 18 is already failing at HEAD before this phase's edits, record the measured baseline and phrase the criterion baseline-relative for that suite rather than treating a pre-existing failure as this phase's regression.
- The deployed-vs-source drift gate is NOT asserted clean here: Phase 4 declares `` `__WHOLE_TREE__` ``, so this phase's own dischargeable evidence is the suite run above, and the drift gate plus `line_count` reconciliation are deferred by name to Phase 4's redeploy.
- `bash .claude/scripts/check-task-references.sh` (or the equivalent gate-4 lint run) reports no new task-number reference under `agent-system/**` from this phase's prose.

---

### Phase 4: Redeploy and confirm no residual drift [COMPLETED]

**Goal**: The deployed `.claude/**` tree carries the three edited source-store scripts and the
edited standard, `index-entries.json`'s `line_count` is reconciled, and the task's own touched
paths verify clean against the deployed tree.

**Tasks**:
- [x] Re-read `.claude-extensions.json` immediately before running the deploy (it is already
      modified in the working tree, and sibling task 853 also declares `` `__WHOLE_TREE__` ``
      this cycle; if a foreign commit or a running deploy is observed, STOP and report it after
      checking `git log` rather than proceeding). *(completed: no foreign commit, no running
      deploy process observed via `ps aux`; `.claude-extensions.json`'s pre-dispatch dirtiness
      was already present at this session's own start, not a mid-dispatch race)*
- [x] Run `bash .claude/scripts/deploy-headless.sh`. Note for the implementer: this script runs
      its `line_count` auto-repair (`generate-context-line-counts.sh --write`) **before** the
      deploy invocation (`deploy-headless.sh:335-366`), so the source-store write-back lands
      ahead of regeneration and a second deploy pass is **not** required here. Do not apply the
      generic "re-run deploy after a `--write`-mode regeneration" prescription without first
      confirming residual drift actually exists. *(completed: one deploy pass; returned
      `RESULT=landed_verify_red` — the deploy itself landed, but verify-deploy.sh's fast-gate
      battery had 1/43 checks fail. Confirmed via `diff` that all four of this task's edited
      files deployed byte-identical. The one failing check (eager-load baseline) is attributable
      to concurrent sibling task 846's own uncommitted, not-yet-redeployed `/fix` command
      registration, not to this task — see the progress file's `deviations` entry and the
      recorded issue)*
- [x] Confirm the auto-repair's reported `Changed:` count accounts for the
      `standards/repo-level-declarations.md` entry Phase 3 moved, and that
      `agent-system/extensions/core/index-entries.json` now matches `wc -l` for that file.
      *(completed: both already matched 934/934 before this phase's deploy ran, since Phase 3
      measured and set the value directly; the deploy's own auto-repair found nothing further to
      change for this entry, confirmed by `git status --porcelain` showing no further diff to
      `index-entries.json` after the deploy)*
- [x] Stage and commit only this task's own hunks — never a directory or glob `git add`. *(completed)*
- [x] Run the phase's verification below. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 3

Ordering edge: regeneration must observe every source-store edit from Phases 1-3; running it
earlier would deploy a half-landed tree and reconcile a `line_count` that Phase 3 then moves
again.

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/core/index-entries.json` - `line_count` auto-repaired by the deploy's pre-deploy regeneration pass

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over this task's own paths:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/verification-scope-lib.sh agent-system/extensions/core/scripts/tests/test-verify-touched.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh agent-system/extensions/core/index-entries.json`
  — passing explicit `PATH...` arguments, never the no-argument form, which under a multi-task
  batch on this shared tree would sweep in every sibling's edits. The complete gate set is
  **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s
  once-per-invocation batch gate stage), not independently run here; record that deferral
  explicitly in this phase's verification notes. A standalone, non-orchestrated run of this plan
  instead runs `bash .claude/scripts/verify-deploy.sh` directly.
- The deployed-vs-source drift gate deferred from Phase 3 discharges here: confirm the regenerated
  tree reports no drift for the three edited scripts and the edited standard.

---

## Testing & Validation

- [ ] `test-verify-touched.sh` passes with the new project-gates cases, the updated Case G exit
      expectation, the mixed-run contrast case, and the extended Case L verdict-distinctness
      assertion.
- [ ] `test-verification-scope-lib.sh`, `test-suite-resolver-lib.sh`, and
      `test-unmapped-fallback-lib.sh` still pass unchanged — the plan makes no functional edit to
      any of the three libraries they cover.
- [ ] `test-orchestrate-build-dispatch.sh` passes after the `NO APPLICABLE NARROWING FORM` prose
      amendment (it asserts on the composed directive's text).
- [ ] `test-index-entries-schema.sh` and `test-generate-context-line-counts.sh` pass after the
      `line_count` reconcile.
- [ ] A repository declaring no `verification_scope` key is confirmed unaffected on every path
      that resolves: Case D's narrowed-subset behavior is byte-for-byte unchanged.
- [ ] No new task-number reference and no record-versioning language under `agent-system/**`.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/verify-touched.sh` — project-gates classification and
  invocation stage; zero-coverage refusal verdict and non-zero exit
- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` — corrected consumer header
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` — new and amended fixture
  cases
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — corrected
  `verification_scope` schema prose and the two-entry-point note
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — amended
  `NO APPLICABLE NARROWING FORM` clause
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`
- A regenerated `.claude/**` deploy tree

## Rollback/Contingency

Every phase commits independently and each is individually revertable by `git revert` of its own
commit, in reverse phase order. Phase 1 is additive and fail-open — reverting Phases 2-4 alone
leaves a declaring repository with real gate coverage and restores the old silent-pass exit code,
which is a coherent intermediate state.

If a rollback of uncommitted working-tree changes becomes necessary, take a durable snapshot
first rather than discarding: for a genuine rollback use the snapshot-then-rollback recipe at
`context/contracts/recovery.md`'s rollback rung (including its out-of-scope override flag for the
deliberate whole-tree case); for an ordinary defensive checkpoint before risky work use
`bash .claude/scripts/git-snapshot.sh --no-revert`, which is durable without reverting the
working tree. Never emit the default reverting form as a routine start-of-phase precaution.

Phase 4's redeploy is re-runnable and idempotent: a failed or partial deploy is recovered by
re-running `deploy-headless.sh` after the source store is consistent, never by discarding
source-store edits to reach a clean tree.
