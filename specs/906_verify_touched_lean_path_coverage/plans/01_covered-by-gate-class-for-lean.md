# Implementation Plan: Task #906

- **Task**: 906 - verify_touched_lean_path_coverage
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: 877 (serialization)
- **Research Inputs**: specs/906_verify_touched_lean_path_coverage/reports/01_lean-path-coverage-gap.md
- **Artifacts**: plans/01_covered-by-gate-class-for-lean.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Land the **covered-by-gate** disposition the research round selected: a reserved sentinel in
`suite-selection-noclass.data`'s `lints` field classifying a touched path as *covered by the
consumer repository's own project gate, not owed*, recognized by a new branch in
`unmapped-fallback-lib.sh`'s classifier, surfaced by `verify-touched.sh` the way `PROJECT-GATE`
already is, and never unioned into `MAIN_SUITES` to run. With a `*.lean` row in place a Lean-only
touched set stops appending open rows to `records/full-sweep-owed.jsonl` and stops exiting `3`, at
zero added runtime cost -- `lake build` stays that phase's own gate, which is what covered-by-gate
records. The `project_gates` resolver branch is **not** taken: it already exists, and would add a
redundant minutes-long second `lake build` to every Lean-touching phase close.

One real ordering edge drives the phasing: the sentinel must be recognized by
`verify-touched.sh`'s preflight (line 347) and `test-suite-selection-data-shape.sh`'s live-corpus
row check (line 125) **before** any row uses it, or every `verify-touched.sh` invocation
repo-wide hard-fails `exit 2` on "names '<sentinel>', which does not exist".

### Premise Re-Validation (dispatch obligation)

- **"no shell suite, no NO-SUITE-BY-CLASS lint, no project gate ... exit 3", over four then two
  Lean paths** -- CONFIRMED unchanged: research reproduced both invocations live, and the refusal
  predicate re-read at `verify-touched.sh:553-558` is exactly as described.
- **"15 open rows across four tasks"** -- CARRIED, NOT RE-DERIVED: an external Lean consumer
  repository's own `records/full-sweep-owed.jsonl`, unreachable from here [CARRIED-UNVERIFIED:
  `.dispatch/6.md` `## Description`]. No action owed here -- those rows close through the existing
  `orchestrate-batch-gate.sh` owed sweep; this plan only stops *new* Lean rows.
- **"lake build plus lake test are the real gates"** -- HALF CONFIRMED: whole-library `lake build`
  is mandatory per `lean-implementation-agent.md`'s Final Verification Stage; `lake test` is
  corroborated nowhere in the `lean` extension, so the row's `reason` names `lake build` only.
- **The task's PROPOSED FILE_SCOPE CHANGE is NOT the complete touch set** -- re-derived at plan
  time. Two further required touch points: `scripts/tests/test-suite-selection-data-shape.sh`,
  which independently re-validates that every `lints` name exists on disk (so the sentinel would
  fail it), and `agent-system/extensions/core/index-entries.json`, whose `line_count` pin for the
  documentation file this plan edits is commit-blocking via `check-extension-docs.sh` Rule R
  (doc-lint, gate 3). Both are declared below.

## Decisions

- **A sentinel, not an empty field and not a second data file.** The data file's own header
  documents an empty `lints` field as INERT, so the class cannot be expressed by omission. A
  reserved slashless token -- `__COVERED_BY_PROJECT_GATE__`, shaped after the existing
  `__FULL_SWEEP__` sentinel -- keeps one data file, one first-match-wins order, one preflight.
- **The sentinel must be the ENTIRE `lints` field.** A row mixing it with real basenames is
  refused as malformed, not half-honoured: "covered by an external gate" and "runs these lints"
  are different claims.
- **The zero-coverage refusal predicate is NOT exempted by a covered-by-gate path.** A pure
  covered-by-gate set never reaches it (`OWED_PATHS` is empty), and a MIXED set with one genuinely
  owed path *should* still refuse, because nothing ran for that path. Unlike `PROJECT_GATE_COUNT`,
  covered-by-gate asserts a gate ran **elsewhere in the phase**, never that this invocation ran
  anything, so it must not buy an exemption. What changes instead is the verdict line and summary
  block, which name the covered paths and their declared gate so a nothing-ran pass cannot read as
  a battery pass.
- **No `project_gates` declaration is added anywhere**: a Lean-touching phase cannot close without
  `lake build` having already run over a superset of the touched paths.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Teach the covered-by-gate sentinel to the classifier, entry point, and shape checker [COMPLETED]

**Goal**: The sentinel is recognized everywhere a row could be read, with no row yet using it —
so existing behaviour on every current path class is provably unchanged.

**Tasks**:
- [x] `lib/unmapped-fallback-lib.sh`: add a `COVERED-BY-GATE` branch to
      `unmapped_fallback_classify` — a row whose `lints` field is exactly the sentinel prints
      `COVERED-BY-GATE\t<path>\t<reason>` and does **not** call
      `unmapped_fallback_record_owed`. Document the new disposition as `(d)` in the file's own
      header disposition list alongside (a)/(b)/(c). *(completed)*
- [x] `verify-touched.sh`: exempt the sentinel from `_vt_preflight_check_data_file`'s
      suite-existence loop (line 322-344) while still refusing a row that mixes the sentinel with
      real basenames, and still refusing an empty field. *(completed)*
- [x] `verify-touched.sh`: add a `COVERED-BY-GATE)` case to the classification loop (near line
      453) collecting into a new `COVERED_BY_GATE_LINES` array; do **not** append to
      `NOCLASS_SUITES` or `MAIN_SUITES` (line 478). *(completed)*
- [x] `verify-touched.sh`: print a `COVERED-BY-GATE (matched a covered-by-gate class row; the
      named gate is the phase's own, not run here)` block in the resolution summary, modelled on
      the existing `PROJECT-GATE` block, and add the covered count to both verdict lines.
      *(completed: covered count added to the pass verdict line and to the zero-coverage FINDING
      refusal line)*
- [x] `tests/test-suite-selection-data-shape.sh`: exempt the sentinel from the live-corpus
      suite-existence check (the assertion at line 125) and add polarity cases — sentinel row
      accepted, sentinel-mixed-with-a-real-basename row rejected. *(completed)*
- [x] `tests/test-unmapped-fallback-lib.sh`: add cases over a planted fixture — a sentinel row
      yields exactly one `COVERED-BY-GATE` line, writes **no** `full-sweep-owed.jsonl` row, and
      first-match-wins ordering against a following broader glob is unchanged. *(completed: also
      added a reversed-order precedence case confirming the winner flips with file order)*
- [x] `tests/test-verify-touched.sh`: add a sandbox case asserting a sentinel row produces the
      summary block, zero owed rows, and no `--only`/`--cost-class` invocation for that path.
      *(completed: Case R plus Case S for the mixed covered-by-gate-plus-owed refusal)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths resolves `test-handoff-recover-outcome-concurrent.sh,
test-orchestrate-build-dispatch.sh, test-specs-artifact-corpus.sh,
test-suite-selection-data-shape.sh, test-unmapped-fallback-lib.sh, test-validate-artifact.sh,
test-verify-touched.sh` (measured once over the whole declared set at plan time, no sentinel in
the output — every path maps), which covers the classifier's new output tag and its enumerated
direct dependents; because nothing is redeployed until Phase 3, the real evidence is the direct
source-store run named in the criteria below.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/unmapped-fallback-lib.sh` - new `COVERED-BY-GATE`
  disposition and header documentation
- `agent-system/extensions/core/scripts/verify-touched.sh` - preflight sentinel exemption,
  classification case, summary block, verdict-line counts
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` - sentinel
  exemption plus two polarity cases
- `agent-system/extensions/core/scripts/tests/test-unmapped-fallback-lib.sh` - classifier cases
- `agent-system/extensions/core/scripts/tests/test-verify-touched.sh` - end-to-end sandbox case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-unmapped-fallback-lib.sh,test-verify-touched.sh,test-suite-selection-data-shape.sh,test-orchestrate-build-dispatch.sh,test-handoff-recover-outcome-concurrent.sh,test-specs-artifact-corpus.sh,test-validate-artifact.sh`
  PASSes (direct source-store run — the real pre-redeploy evidence; `verify-touched.sh` itself
  would run the DEPLOYED mirror's suites, which do not yet carry these edits).
- A `verify-touched.sh` run over any currently-mapped path set still prints an identical
  resolution summary to its pre-change output (no row uses the sentinel yet).

---

### Phase 2: Land the `*.lean` covered-by-gate row, document the decision rule, and measure [COMPLETED]

**Goal**: A Lean-only touched set classifies covered-by-gate, records no owed row, and exits 0.

**Tasks**:
- [x] `tests/suite-selection-noclass.data`: add a `*.lean` row whose `lints` field is the
      sentinel and whose `reason` names the covering gate — the whole-library `lake build` that
      `lean-implementation-agent.md`'s Final Verification Stage makes mandatory at every Lean
      phase-end and again before an `implemented` return. Place it with its precedence position
      stated, and extend the file header with the sentinel's format contract beside the existing
      "An EMPTY `lints` field is INERT" paragraph. *(completed)*
- [x] Confirm the row's glob scope: `*` crosses `/` under this file's documented matching
      semantics, so `*.lean` matches both `SpecialCases.lean` and `Examples/CanConditions.lean`.
      Probe whether `lakefile.lean` and `lean-toolchain` resolve UNRESOLVED too and state the
      conclusion; add rows only if they do. *(completed: both already resolve SELECT via the
      default backend's own basename/grep pairing, never UNRESOLVED -- confirmed by a direct
      `suite_resolver_resolve` probe; no contingency row added)*
- [x] Re-run the dispatch's two measurements from the source-store entry point against a scratch
      `--task-dir`: once over `SpecialCases.lean Examples/CanConditions.lean Syntax.lean
      Knowledge.lean`, once over two of them. Record exit status, the summary block, and the
      resulting `records/full-sweep-owed.jsonl` content (expected: no new open row). *(completed:
      four-path run exit 0, 4 covered-by-gate, no owed file written; two-path run exit 0, 2
      covered-by-gate, no owed file written)*
- [x] `context/standards/repo-level-declarations.md`: add a short subsection stating the decision
      rule research had to re-derive — a `project_gates` resolver is right only when the gate is
      **not** already mandatorily run elsewhere in the same phase close; otherwise the zero-cost
      covered-by-gate class is right — and amend the existing `verification_scope` table row that
      enumerates the refusal condition so it names the new disposition. *(completed: added
      "Resolver vs. Class: The Decision Rule" subsection)*
- [x] Review this note's registration description against the new content: `index-entries.json`'s
      `summary` for `standards/repo-level-declarations.md` (core's `README.md` carries no row for
      this file — confirmed at plan time). Reach a stated conclusion; edit the summary if it no
      longer describes the content, or record "no registration change required" with the reason.
      *(completed: summary no longer fully described the content, edited to add the new clause;
      README.md absence reconfirmed)*
- [x] Regenerate the coupled `line_count` pin in the same phase:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      (`check-extension-docs.sh` Rule R fails doc-lint on a stale count, so this cannot wait for
      Phase 3). *(completed: ran via the deployed entry point, narrowed with `--only`; exactly 1
      entry changed, repo-wide `--check` now reports CHECK PASSED, and `check-extension-docs.sh`
      shows zero Rule R findings)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths resolves `test-batch-admission-lib.sh, test-context-reachability.sh,
test-deploy-orphans.sh, test-engine-written-state-paths-lib.sh,
test-generate-context-line-counts.sh, test-index-entries-schema.sh,
test-install-uninstall-extension.sh, test-manifest-scripts-sync.sh,
test-roadmap-command-registration.sh, test-specs-artifact-corpus.sh,
test-suite-selection-data-shape.sh, test-verify-touched.sh` (measured once over the whole
declared set at plan time, no sentinel in the output), which covers a data-row and
documentation-only edit confined to files those suites read directly.

**Scope Hypothesis**: one `*.lean` row suffices for the four named paths, and no `lakefile.lean`
or `lean-toolchain` row is needed. Confirm at implementation by probing those two paths through
`suite_selection_select` before adding either; if `lakefile.lean` resolves UNRESOLVED, the
contingency row lands in the same already-declared data file (no new path).

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` - the `*.lean`
  covered-by-gate row plus the sentinel's header contract
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - resolver-vs-class
  decision rule; refusal-condition row amended to name the new disposition
- `agent-system/extensions/core/index-entries.json` - coupled line_count pin regenerated, and the
  entry summary reviewed as a registration description (edited only if it no longer matches)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-suite-selection-data-shape.sh,test-verify-touched.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-batch-admission-lib.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh`
  PASSes (direct source-store run — pre-redeploy evidence, as in Phase 1).
- Both recorded measurements exit `0`, print the `COVERED-BY-GATE` summary block naming every
  Lean path, and leave `records/full-sweep-owed.jsonl` with zero new open rows.
- Doc-lint: no NEW `FINDING gate3` row relative to the baseline the implementer measures at this
  phase's own starting commit (the deployed-vs-source drift gates 3 and 5 are expected red before
  Phase 3's redeploy and are deferred **by name** to it; Rule R's `line_count` finding is this
  phase's own and must be clean).

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/` tree carries the new disposition, and the drift gates deferred
from Phases 1-2 are asserted clean after redeploy.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` (or the extension picker's reload entry) to
      regenerate the deployed tree from the source store. *(completed: deploy landed, 12
      extensions resynced. Bundled fast-gate verification showed 3 of 43 checks failed, all
      confirmed unrelated to this task -- translation extension's pre-existing missing agent
      files, a concurrent sibling task's in-flight git-extension source edit (confirmed by
      mtime), and an unrelated skill-typst-research/SKILL.md gap; the core extension itself is
      PASS post-redeploy. Full attribution recorded in issues.jsonl)*
- [x] Re-run one measurement through the **deployed** entry point
      (`bash .claude/scripts/verify-touched.sh --task-dir <scratch> -- SpecialCases.lean
      Syntax.lean`) and confirm it matches Phase 2's source-store result. *(completed: byte-for-
      byte match -- exit 0, 2 covered-by-gate, 0 owed)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__`

**Verification**:
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this
  phase's own touched paths, plus `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 .`
  PASSing — gates 3 and 5 are the deployed-vs-source drift gates Phases 1-2 deferred by name to
  this one, and 13 confirms the redeploy orphaned nothing. The complete gate set is deferred to
  the orchestration close (`context/contracts/batch-gate-stage.md`), not run again here.

## Testing & Validation

- [x] A sentinel row classifies `COVERED-BY-GATE`, runs no suite for that path, and writes no
      owed row (unit, `test-unmapped-fallback-lib.sh`). *(verified)*
- [x] A row mixing the sentinel with a real basename is refused by preflight and by the data-shape
      suite; an empty `lints` field still falls through to OWED exactly as before. *(verified)*
- [x] A Lean-only touched set exits `0` with a `COVERED-BY-GATE` summary block; a MIXED set
      (one Lean path plus one genuinely unmapped non-Lean path) still refuses with exit `3`.
      *(verified: test-verify-touched.sh Case R and Case S, plus the real Phase 2/3 measurements)*
- [x] Every currently-mapped and currently-NO-SUITE-BY-CLASS path class resolves exactly as before
      (no precedence flip from the new row). *(verified: Phase 1's currently-mapped-path probe
      printed an identical resolution summary with 0 covered-by-gate)*
