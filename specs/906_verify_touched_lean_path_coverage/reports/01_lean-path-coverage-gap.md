# Research Report: Task #906

**Task**: 906 - verify_touched_lean_path_coverage
**Started**: 2026-12-25T00:00:00Z
**Completed**: 2026-12-25T00:00:00Z
**Effort**: (b) bounded cost — one class row read by `verify-touched.sh` once at a phase close, no build
**Dependencies**: 877 (serialization)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/verify-touched.sh`, `scripts/lib/unmapped-fallback-lib.sh`, `scripts/lib/verification-scope-lib.sh`, `scripts/tests/suite-selection-noclass.data`, `agents/lean-implementation-agent.md`, `scripts/orchestrate-batch-gate.sh`
- Two live `verify-touched.sh` invocations against the exact touched-path sets the dispatch names
- `git log` on `verification-scope-lib.sh` to date the `project_gates` mechanism's landing
- `specs/state.json` (task 921's own completion description, which already names a recommendation for this task)
**Artifacts**: specs/906_verify_touched_lean_path_coverage/reports/01_lean-path-coverage-gap.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The gap is real and reproduced directly: running `verify-touched.sh` against the four named
  Lean paths, and again against two of them, both terminate `FINDING ... zero real coverage`,
  exit `3`, with a durable `OWED-NOT-PAID` row appended to `records/full-sweep-owed.jsonl` for
  every path — exactly as the dispatch description states.
- The `project_gates` resolver the task's own `ALTERNATIVE` branch describes is **not
  hypothetical work to build** — it already landed (`task 854`, 2026-12-15, five days before
  this task's own description was recorded) as a generic, repo-declared mechanism in
  `verification-scope-lib.sh` / `verify-touched.sh`. Choosing the resolver branch today would
  mean *declaring* a Lean `project_gates` entry in a consumer repository's own
  `.claude-extensions.json`, not writing new resolution code.
- Research answers the `ALTERNATIVE` branch's own gating question directly:
  `agents/lean-implementation-agent.md`'s Final Verification Stage makes a full, whole-library
  `lake build` **mandatory** at every phase-end and again before returning `implemented` status
  — "never skip" — independent of `verify-touched.sh` entirely. A Lean-touching phase therefore
  **cannot** close without the project's own Lean build gate having already run. Per-path Lean
  verification is not independently owed; a `project_gates`-based resolver would pay a second,
  redundant `lake build` on the same phase close.
- This confirms, by direct evidence rather than by re-asserting the description's own framing,
  the **REMEDY, RESOLVED** branch already named in the task: land an explicit "covered by the
  project's own gate, not owed" classification for Lean paths, at zero added runtime cost,
  rather than the resolver.
- The existing `NO-SUITE-BY-CLASS` row format (`suite-selection-noclass.data`) cannot express
  this today: its `lints` field names real, on-disk suite basenames, and an **empty** field is
  explicitly documented as inert ("falls the path through to OWED exactly as if no row existed
  at all"). Landing the recommended class requires widening either the row format or the
  classifier (`unmapped-fallback-lib.sh`) with a new "covered, no suite to run" disposition —
  this is design work for the planning phase, not something already built.
- The "15 open rows across four tasks" figure in the dispatch description names an **external**
  consumer repository's own `records/full-sweep-owed.jsonl` — a file this research has no access
  to and cannot re-derive. It is carried here unverified. What IS verified: those rows, wherever
  they live, are discharged by the pre-existing, already-wired `orchestrate-batch-gate.sh`
  owed-sweep mechanism the next time a complete, unnarrowed batch-gate run succeeds for their
  task — no new discharge mechanism is owed by this task.

## Context & Scope

Scope: whether `verify-touched.sh` gives a real coverage answer for a touched set of `.lean`
paths, and which of the task's two named remedies (a generic `project_gates` resolver, or a new
`NO-SUITE-BY-CLASS`-shaped "covered-by-gate" class) should be landed. The task's own description
was recorded 2026-12-20 and explicitly asks this research round to re-derive its claims against
live code rather than accept them at face value (`## Recorded Starting Position`), and to
specifically research "how the `verification_scope` declarable resolver backend is meant to be
used" before any plan is written. This repository (`nvim` config / agent-system source store)
contains no real `.lean` files or `lakefile`; the four named touched paths
(`SpecialCases.lean`, `Examples/CanConditions.lean`, `Syntax.lean`, `Knowledge.lean`) belong to
an external Lean consumer repository, not this one. `verify-touched.sh` does not require touched
paths to exist on disk (its preflight checks only that named *suite* basenames exist), so the
exact empirical measurement the dispatch calls for could still be run here against explicit
path arguments.

## Findings

### Codebase Patterns

**The gap, reproduced directly.** Running (from this repo root, `TASK_DIR` a scratch directory):

```
bash agent-system/extensions/core/scripts/verify-touched.sh --task-dir "$TASK_DIR" \
  --session test_906 --dispatch-seq 1 -- SpecialCases.lean Examples/CanConditions.lean \
  Syntax.lean Knowledge.lean
```

resolves `SELECT: (none)`, runs the full declared `--cost-class free` fallback battery (103
suites, all unrelated to Lean), and terminates:

```
FINDING verify-touched.sh: zero real coverage ran this invocation -- 4 owed path(s), no
resolved suite, no NO-SUITE-BY-CLASS lint, and no project gate; refusing rather than printing
a pass ...
```
exit code `3`. A second invocation against two of the same four paths produces the identical
verdict. `records/full-sweep-owed.jsonl` under the scratch task dir gained one open
(`discharged_ts: null`) row per distinct path after the first run; the second run, which
re-classified two already-open paths, added **no** duplicate rows — `unmapped_fallback_record_owed`
in `unmapped-fallback-lib.sh` is explicitly idempotent per path while an open row exists, by
design (not a defect worth flagging). Both measurements match the dispatch description's claim
exactly.

**The `project_gates` resolver already exists and is already wired ahead of OWED.**
`scripts/lib/verification-scope-lib.sh` function (f)/(g) and `verify-touched.sh`'s "project-gates
classification (ahead of OWED)" block (lines ~388-441) already implement exactly the resolver
the task's `ALTERNATIVE` branch describes in the abstract: a consumer repository declares, in its
own `.claude-extensions.json`'s `verification_scope.project_gates`, one or more
`{name, command, input_corpus, accepts_paths}` entries; a touched path matching an
`input_corpus` prefix is removed from the OWED-bound set before classification, and the named
`command` (e.g. a `lake build` wrapper) is invoked **once per matching gate**, never once per
path. `git log` on `verification-scope-lib.sh` dates this mechanism's full landing to
`task 854` (2026-12-15) and `task 848` (2026-12-15), both committed five days **before** this
task's own description was recorded (2026-12-20) and four weeks after the original
`verification_scope` declaration point (`task 650`, 2026-11-18) and `project_gates` schema
(`task 599`, 2026-11-26). This repository's own `.claude-extensions.json` declares no
`verification_scope` key at all (`jq '.verification_scope' .claude-extensions.json` → absent) —
consistent with this repo having no Lean project of its own; the mechanism is there to be
*declared by a consumer repo*, not something core itself pre-populates.

**The `NO-SUITE-BY-CLASS` class, as it exists today, cannot express "covered, no suite to run."**
`scripts/tests/suite-selection-noclass.data`'s own header states the row contract precisely: the
`lints` field names comma-separated suite basenames that must exist on disk (`verify-touched.sh`'s
preflight, `_vt_suite_exists`, refuses to run otherwise), and "An EMPTY `lints` field is INERT,
not a zero-suite declaration ... A path class that genuinely affects no suite's outcome cannot be
declared here today — it needs a real suite that reads the class." No suite in this core battery
reads Lean source as part of a corpus-wide scan (confirmed: no `.lean`-matching row exists in
either `suite-selection-map.data` or `suite-selection-noclass.data` today), so there is no
existing suite name a Lean row could legitimately cite. Landing the task's recommended class
therefore requires a genuine, if small, design/code change — not merely adding a data row to an
already-capable mechanism:
- `unmapped-fallback-lib.sh`'s `_umf_noclass_lookup`/`unmapped_fallback_classify` would need a
  new disposition (distinct from both `NO-SUITE-BY-CLASS` and `OWED`) for a path whose class is
  declared covered by the phase's own external gate rather than by any suite this battery can
  name.
- `verify-touched.sh` currently unions every `NO-SUITE-BY-CLASS` lint straight into `MAIN_SUITES`
  to actually run (line ~478); a "covered-by-gate" row must NOT be unioned into anything to run,
  yet must still count toward the zero-coverage-refusal predicate (line ~554) the same way
  `PROJECT_GATE_COUNT` already does, or a Lean-only touched set with such a row would still trip
  the `FINDING zero-coverage` refusal despite being legitimately covered.
- The preflight's per-row suite-existence check (`_vt_preflight_check_data_file`, lines ~322-344)
  would need to recognize the new covered-by-gate marker as distinct from a suite-name list, so
  it is not rejected as naming a nonexistent suite.

**The gating question the `ALTERNATIVE` branch poses is answerable, and answers against the
resolver.** `agents/lean-implementation-agent.md`'s "Final Verification Stage (MANDATORY)"
states, unconditionally and independent of `verify-touched.sh`:
- "Gate every phase-end verification on a full `lake build` of the whole library — never
  `lake build Module.Name` ... A scoped `lake build Module.Name` remains insufficient."
- "Always run full `lake build` again before returning implemented status, **in addition to**"
  the phase-end build.
- "Close a phase or fire a phase commit on a scoped `lake build Module.Name` alone, and skip the
  final full `lake build` verification" is listed as a prohibited behavior ("never").

This means a Lean-touching phase structurally cannot reach its own close without the project's
declared Lean gate (`lake build`, over the **whole** library, a superset of the touched-path
scope) having already run and passed, through a path wholly separate from
`verify-touched.sh`/`project_gates`. A `project_gates` entry invoking `lake build` again for the
touched Lean paths at the Batch Gate Deferral step would therefore be a second, redundant build
on the same phase close — exactly the "measured minutes rather than milliseconds" cost the task
description and task 921's own resolution already name. Per-path Lean verification is **not**
independently owed. The `lake test` half of the description's "lake build plus lake test are the
real gates a Lean path answers to" claim is **not corroborated** anywhere in this repository's
`lean` extension — no reference to `lake test` exists in `agent-system/extensions/lean/`. `lake
test` is a per-consumer-lakefile convention (a target a consumer project may or may not declare),
not something the current `lean-implementation-agent` contract mandates the way it mandates
`lake build`. A plan building the covered-by-gate class should not assume a `lake test` run is
guaranteed the way the `lake build` run is; this half of the claim is carried forward unverified.

### External Resources

Not applicable — this is a self-contained codebase question; no external documentation was
consulted.

### Generated/Derived Companion Surfaces

None identified. `suite-selection-noclass.data` and `suite-selection-map.data` are hand-authored
data files, not generated from another source; neither has a declared generator or
`coupled_generated_surfaces` entry in `.claude-extensions.json`.

## Decisions

- **The resolver branch is not recommended.** Direct evidence (the mandatory, unconditional full
  `lake build` at every Lean phase-end and final-verification step) answers the task's own
  `ALTERNATIVE` gating question in the negative: a Lean-touching phase cannot close without the
  project's Lean gate having run over the touched paths already, through a path independent of
  `verify-touched.sh`. This confirms, rather than merely repeats, the task description's own
  `REMEDY, RESOLVED` choice and task 921's conditional recommendation ("Recommend NO-SUITE-BY-CLASS
  unless research shows per-path Lean verification is independently owed" — it does not).
- **The covered-by-gate class is real design/implementation work, not a one-row data addition.**
  The current `NO-SUITE-BY-CLASS` row format and its classifier (`unmapped-fallback-lib.sh`) have
  no "covered, zero suites to run" disposition; adding one touches the classifier, the
  `verify-touched.sh` union-into-`MAIN_SUITES` step, and the zero-coverage-refusal predicate, in
  addition to the data file. The task's own `PROPOSED FILE_SCOPE CHANGE` (adding
  `suite-selection-noclass.data` and `unmapped-fallback-lib.sh` to the task's declared
  `file_scope`, alongside the already-declared `verify-touched.sh`) is confirmed as the right and
  minimal set of touch points by this research.
- **The "15 open rows across four tasks" figure is carried, not re-derived** — it names an
  external consumer repository's own `records/full-sweep-owed.jsonl`, which this research had no
  access to [CARRIED-UNVERIFIED: specs/906_verify_touched_lean_path_coverage/.dispatch/4.md
  `## Description`]. What is independently confirmed from this repository's own
  `orchestrate-batch-gate.sh` is the discharge *mechanism* such rows rely on: it stamps every
  open row in a task's `records/full-sweep-owed.jsonl` on that task's next complete, unnarrowed
  batch-gate run (never on a dry run, a failing run, or a skip). No new discharge mechanism is
  owed by this task; landing the covered-by-gate class only stops *new* Lean rows from being
  recorded going forward, and existing open rows close the same way they always have.

## Recommendations

- Plan the **covered-by-gate** class (not the resolver): a new row in
  `suite-selection-noclass.data` (or a sibling data file, planning's call) expressing "this path
  class is covered by the consumer repository's own project gate, not owed," recognized by a new
  disposition in `unmapped-fallback-lib.sh`'s classifier, surfaced in `verify-touched.sh`'s
  verdict summary the same way `PROJECT-GATE` already is today (a named disposition line, folded
  into the zero-coverage-refusal exemption, never unioned into `MAIN_SUITES` to actually run).
- Scope the plan's `file_scope` to the three files this research confirms are the real touch
  points: `agent-system/extensions/core/scripts/verify-touched.sh` (already declared),
  `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh`, and
  `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` (both proposed by
  the task description and confirmed above as the minimal real touch set — see
  `proposed_file_scope` in this round's `.return-meta.json`).
- Do not assume `lake test` is unconditionally run the way `lake build` is; if the plan wants the
  covered-by-gate class to also vouch for `lake test` coverage, it should independently confirm
  that claim against a real consumer lakefile/implementation-agent contract rather than carrying
  it forward from this task's own description.
- No action needed on the 15 open external rows: they are not this task's concern and close
  through the existing `orchestrate-batch-gate.sh` owed-sweep discharge on that other
  repository's own next complete, unnarrowed batch-gate run.

## Risks & Mitigations

- **Risk**: a plan could mistake the already-built `project_gates` mechanism for unfinished work
  and spend effort "building" a resolver that already exists. **Mitigation**: this report names
  the exact landing commits (`task 854`, `task 848`) and the exact reader functions
  (`verification_scope_project_gates`, `verification_scope_classify_by_project_gates`) so a
  future reader does not re-derive this from scratch.
- **Risk**: widening `NO-SUITE-BY-CLASS` without also updating the zero-coverage-refusal
  predicate (`verify-touched.sh` line ~554) would silently reintroduce a false `FINDING`
  refusal for a legitimately-covered Lean-only touched set, or, if done carelessly in the other
  direction, silently reintroduce the old "unmapped means run everything" / false-pass risk the
  `OWED-NOT-PAID` mechanism was built to close. **Mitigation**: the plan should add a case to
  whatever regression suite covers `verify-touched.sh`'s verdict computation
  (`test-verify-touched.sh`) exercising a covered-by-gate row directly, not just the data-file
  shape.
- **Risk**: a consumer repository that previously relied on the generic `project_gates` resolver
  for Lean paths (if any such repository declared one in its own `.claude-extensions.json`) would
  now also have a covered-by-gate row firing first-match-wins — the plan should check row-order
  precedence (`suite-selection-noclass.data`'s own documented first-match-wins rule) against
  `project_gates`' classification-ahead-of-OWED ordering to avoid a surprising precedence flip.
  Not confirmed to be a live conflict today (no repository here declares either for Lean), but
  worth a plan-time check rather than a runtime surprise.

## Context Extension Recommendations

- **Topic**: `NO-SUITE-BY-CLASS` vs. `project_gates` — when to use which.
- **Gap**: `context/standards/repo-level-declarations.md`'s `verification_scope` schema section
  documents `project_gates` fully, but nothing in the context tree states the decision rule this
  research had to re-derive (a resolver is right only when the gate is NOT already mandatorily
  run elsewhere in the same phase close; otherwise a zero-cost "covered" class is right).
- **Recommendation**: once the covered-by-gate class lands, add a short decision-rule note to
  `context/standards/repo-level-declarations.md` (or a sibling doc) stating this distinction, so
  the next task facing the same choice for a different file type does not have to re-derive it
  from the lean implementation agent's own Final Verification Stage prose.

## Appendix

- Search/commands used: `jq '.verification_scope'` and `.claude-extensions.json` top-level keys;
  `grep -i lean` over `suite-selection-map.data`; full read of `suite-selection-noclass.data`;
  full read of `verify-touched.sh`, `verification-scope-lib.sh`,
  `unmapped-fallback-lib.sh` (first ~160 lines); `grep -n "lake build\|lake test\|Final
  Verification" agents/lean-implementation-agent.md`; `git log --oneline -- .../verification-scope-lib.sh`
  plus per-commit `git log -1 --date=iso` for the four landing commits; two live
  `verify-touched.sh --task-dir ... -- <paths>` invocations against a scratch task dir; `jq`
  queries against `specs/state.json` for task 906's and task 921's own stored descriptions;
  `grep -n "discharge\|full-sweep-owed" orchestrate-batch-gate.sh`.
- References: `agent-system/extensions/core/scripts/verify-touched.sh`,
  `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh`,
  `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh`,
  `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data`,
  `agent-system/extensions/lean/agents/lean-implementation-agent.md`,
  `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh`,
  `specs/906_verify_touched_lean_path_coverage/.dispatch/4.md`.
