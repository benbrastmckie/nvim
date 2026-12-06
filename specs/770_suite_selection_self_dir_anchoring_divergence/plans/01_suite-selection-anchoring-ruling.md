# Implementation Plan: Task #770

- **Task**: 770 - suite_selection_select self-dir anchoring divergence between source-store and
  deployed copies of suite-selection-lib.sh
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: specs/770_suite_selection_self_dir_anchoring_divergence/reports/01_suite-selection-anchoring-ruling.md
- **Artifacts**: plans/01_suite-selection-anchoring-ruling.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `0762bfaf8` (every measurement recorded in this plan was taken against
  this commit; re-measure rather than inherit if HEAD has moved)

## Overview

`suite_selection_select` anchors its default suite-discovery tree to the directory the sourced
copy of `suite-selection-lib.sh` physically lives in, so the same input path yields different
output depending on which byte-identical copy a caller sourced. The fix lands one ruling —
suite discovery anchors on repository structure, mode-detected, over the LOADED extension set —
entirely inside the source-store copy of the library, with no caller-facing API change, and
records the reasoning plus the rejected alternatives in the library's own header where a future
reader of the code will find it. A new dual-copy identity fixture proves the two copies agree,
and the existing Gate 8 suite-selection cases stay green.

Three phases, strictly sequential: author the fixture and observe it red; land the library fix
and the recorded ruling; redeploy and observe the fixture green with the drift gates clean.

### Premise Re-Validation (carried-figure discipline)

Both dispatch lines flagged for re-validation were re-measured live at plan time against
commit `0762bfaf8`. Both are CONFIRMED UNCHANGED:

- **"SOURCE STORE IS THE EDIT TARGET ... every file this task modifies lives under
  `agent-system/extensions/core/`"** — confirmed. `.claude-extensions.json`'s
  `.extensions.core.source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/core`, on this repository's own local
  filesystem, so the task is correctly sited and every edit target below is an ordinary in-repo
  source-store path. The two library copies are byte-identical today (`diff` exit 0), so the
  deployed copy is a pure, current mirror of the edit target even though this repository's
  deployed tree is otherwise reported stale for `core`.
- **"VERIFY: a fixture that sources BOTH copies ... Keep the existing cases in
  `test-gate8-suite-selection.sh` green"** — confirmed, and confirmed still needed. No dual-copy
  fixture exists: the `tests/` directory holds `test-gate8-suite-selection.sh`,
  `test-run-all-selection.sh`, `test-suite-selection-data-shape.sh`,
  `test-verify-deploy-gate-selection.sh` and `test-verify-deploy-gate-selection-crash-net.sh`,
  none of which sources two copies of the library.
- **The live symptom itself** — confirmed verbatim. For input
  `agent-system/extensions/git/commands/slice.md`, the deployed copy returns
  `test-slice-series.sh`; the source-store copy returns `__FULL_SWEEP__`.

### Research Integration

The research report's mechanism analysis is adopted in full: the three source-time variables
`_SSL_SELF_DIR` / `_SSL_SCRIPTS_ROOT` / `_SSL_TESTS_DIR` fix the default discovery tree at
source time from `BASH_SOURCE[0]`, and `_ssl_roots_for_path`'s per-extension override only fires
for a touched path whose own text contains a literal
`agent-system/extensions/<ext>/scripts/` segment — which a `commands/*.md`, `agents/*.md`,
`context/**/*.md` or `skills/*/SKILL.md` path never does. The report's ruling (anchor on
repository structure, mode-detected; reject both self-location and caller-passed root) is adopted
unchanged, as is its rejection reasoning.

Its recommendation is adopted with one measured REFINEMENT, recorded under `## Decisions` below:
the source-store-mode union is over the extensions `.claude-extensions.json` declares loaded,
not over every extension directory present on disk. Plan-time measurement showed the latter
would reintroduce the divergence in the opposite direction.

Research Recommendation 5 (the declarative `suite_selection_by_class` / `by_tag` /
`by_cost_class` functions and `_ssl_discovered_basenames`) is excluded with recorded reasoning —
see `## Reasoned Exclusions`.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` is
set, so no roadmap consultation applies to this plan. `specs/ROADMAP.md` is not read, modified,
or created by any phase below.

## Goals & Non-Goals

**Goals**:
- Rule on the correct anchoring for `suite_selection_select`'s suite discovery and implement that
  one ruling, so the selector's answer cannot depend on which copy of the library was sourced.
- Record the ruling and what breaks under each rejected alternative inside
  `suite-selection-lib.sh`'s own header, where a reader of the library will find it.
- Prove the ruling with a fixture that sources both copies and asserts identical output, red
  before the fix and green after.
- Keep every existing case in `test-gate8-suite-selection.sh` green.

**Non-Goals**:
- Documenting the divergence without closing it. A process note ("measure with the deployed
  library") leaves both measurement modes live and is explicitly insufficient here.
- Any change to the library's public API, its call signature, or any of the call sites that
  source it. The fix is internal.
- Widening `_ssl_discovered_basenames` or the declarative class/tag/cost-class selection
  functions (see `## Reasoned Exclusions`).
- Any hand-edit under `.claude/**`. That tree is regenerated; the only sanctioned way its copy
  changes is the redeploy in Phase 3.

## Decisions

### The ruling: anchor on repository structure, mode-detected, over the loaded extension set

Suite discovery anchors on the repository's own extension structure, resolved per invocation by
the mode marker the library already uses (`<extensions-parent>/core/manifest.json`), and in
source-store mode scans the union of every LOADED extension's `scripts/tests/` + `scripts/`.
Deployed mode is unchanged: its flat merged tree already is that union.

The population that makes the two copies agree is the set of extensions
`.claude-extensions.json` declares, because that is exactly the set the deployed flat tree
contains. Measured at plan time: 9 extensions declared (`approvals core email git lean literature
nix nvim sapience`) against 24 directories on disk. Eight suites live in undeclared extensions —
`books` (5), `typescript` (1), `typst` (2) — and all eight are absent from `.claude/scripts/tests/`.
Seven of the eight textually reference
`agent-system/extensions/core/context/standards/shell-script-testing.md`, a core path whose
selection is already divergent today (deployed 49 suites, source-store 43). A union over
on-disk directories would therefore make source-store mode a strict SUPERSET for that path and
name seven suites that do not exist in a deploy-consumer tree at all — the same divergence
re-created with its sign flipped, failing this task's own identity requirement. The declared set
is what the identity invariant requires.

Resolution of the declared set is an upward walk from the extensions parent to the nearest
ancestor directory containing `.claude-extensions.json`, never a fixed-depth walk —
`scripts/lib/common.sh`'s `common_repo_root()` takes an explicit `levels` argument precisely
because depth differs by caller location, and its own doc-comment records a root-resolution
repair in `lint-agent-contracts.sh` caused by a fixed-depth walk meeting a source-store/deployed
asymmetry of this same family. When no `.claude-extensions.json` is found, the fallback is the
on-disk union: strictly more inclusive, and over-selection is the conservative direction while
under-selection is the defect being fixed.

### Why "the location of the sourced copy" is rejected

It is the mechanism of the defect. Measured live, three times over, at commit `0762bfaf8`:

| Input path | Deployed copy | Source-store copy |
|------------|---------------|-------------------|
| `agent-system/extensions/git/commands/slice.md` | `test-slice-series.sh` | `__FULL_SWEEP__` |
| `agent-system/extensions/core/context/formats/plan-format.md` | 6 suites | 5 suites (no `test-lean-challenge-snapshot.sh`) |
| `agent-system/extensions/core/scripts/lib/common.sh` | 219 suites | 207 suites |

The third row disproves the narrowest possible reading of the defect, that it only bites non-core
paths: `lib/common.sh` is a core path and still loses 12 suites in source-store mode
(`test-lean-challenge-observe.sh`, `test-please-grant.sh`,
`test-postflight-sapience-notes.sh`, the seven `test-sapience-*.sh` suites,
`test-slice-greenness.sh`, `test-slice-series.sh`). The per-extension override cannot help any
of these, because the override keys on the TOUCHED path's own text and these touched paths name
core.

### Why "an explicit caller-passed root" is rejected

The library exists to be the single source of truth for this mapping across the call sites that
source it. Requiring each to compute and pass a root would break the documented
zero-extra-argument public API at every one of them, duplicate the mode detection the library
and `run-all.sh` each already implement, and still not guarantee two callers agree — the
`common_repo_root()` / `lint-agent-contracts.sh` precedent above is this corpus's own live
example of exactly that caller-level drift. It trades one centralized hazard for many
decentralized ones.

### Why the existing header caution against a corpus-wide scan does not survive this ruling

The library's `SCOPE` header currently states that per-extension resolution is scoped to the one
extension a touched path names, never a corpus-wide search, on the grounds that a corpus-wide
stratum (b) grep risks a coincidental cross-extension basename collision. That reasoning does
not hold as a reason to keep source-store mode narrow, because deployed mode already bears
exactly that risk and always has: its flat merged tree puts every loaded extension's suites in
one directory, so the stratum (b) grep there is already corpus-wide. Keeping source-store mode
narrow does not avoid the collision risk; it only makes the two copies disagree about it. The
collision's consequence is also asymmetric with the defect's: an extra suite selected is
conservative over-coverage, while a missing suite is a false `__FULL_SWEEP__`-or-silence claim of
the kind that let three phases of a prior plan under-claim their own verification scope. Phase 2
rewrites that paragraph to state the ruling above on its own merits.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A union over on-disk extensions instead of declared ones re-creates the divergence with its sign flipped | H | M | The ruling above fixes the population as the declared set; Phase 1 case E and Phase 3's re-measurement of `shell-script-testing.md` (49 vs 43 today) both catch an on-disk union |
| Widening the source-store scan multiplies `grep -l -F` sweeps per path and slows the selector | M | L | `run-all.sh` already pays this cost on every invocation; Phase 2 times a representative multi-path call before and after rather than assuming |
| Over-widening starts mapping paths that are legitimately unmappable, turning a correct `__FULL_SWEEP__` into a false green | H | L | Phase 1 case E asserts a path that is `__FULL_SWEEP__` in BOTH copies today stays `__FULL_SWEEP__` in both after the fix |
| The dual-copy fixture reads red after Phase 2 and is misread as a regression | M | H | Phase 2's criteria state the expected-red explicitly and defer the identity assertion to Phase 3 by number; the fixture cannot go green until the redeploy carries the fix into `.claude/**` |
| Three sibling tasks in this same cycle also declare `__WHOLE_TREE__` and share this working tree | M | H | Phase 3 declares `__WHOLE_TREE__` so batch admission serializes it; every phase re-reads its target file immediately before editing and stages only its own named paths |
| Phase 3's redeploy sweeps in sibling tasks' committed source-store edits, since this repository's deployed `core` tree is already reported stale | M | H | Expected and unavoidable for a whole-tree regeneration; Phase 3 reads `git log` before concluding anything about a failure outside this task's own two files, and reports a foreign change rather than absorbing it |
| The library header rewrite reintroduces draft-history phrasing barred under `agent-system/**` | L | M | Phase 2's task list requires the paragraph to state the current design only, with no "previously"/"no longer"/"an earlier ruling" framing and no task-number citation |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is strictly sequential by
construction: the fixture must be observed RED before the fix exists, and the identity assertion
cannot pass until the fix is deployed.

### Phase 1: Dual-Copy Identity Fixture, Observed Red [COMPLETED]

**Goal**: A new suite that sources both copies of `suite-selection-lib.sh` and asserts they
return identical output for the same input path, failing now for the documented reason.

**Tasks**:
- [x] Re-confirm, before writing any expected value, that the two copies are byte-identical
      (`diff .claude/scripts/lib/suite-selection-lib.sh
      agent-system/extensions/core/scripts/lib/suite-selection-lib.sh`, exit 0). If they are not,
      stop: the fixture's red would then be attributable to deploy staleness rather than to the
      anchoring defect, and the plan's reading of the symptom needs revisiting first.
      *(completed: re-confirmed, diff exit 0)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh`,
      resolving its roots through the corpus's `common_test_repo_root` / `common_test_ext_root`
      convention rather than a fixed-depth walk. *(completed)*
- [x] Source each copy in its own SEPARATE subshell per case. Sourcing both into one shell
      collides on every `_ssl_`-prefixed function name and on the three `_SSL_*` variables, which
      would make the comparison meaningless rather than merely awkward.
      *(completed: `select_via` sources each copy in its own `( ... )` subshell)*
- [x] Encode five cases, each asserting the two copies' outputs are identical, with the expected
      pre-fix divergence recorded per case. Re-measure each row live before encoding it rather
      than copying the figures below:
      - (A) `agent-system/extensions/git/commands/slice.md` — the reproducer. Additionally assert
        the agreed output is non-sentinel and contains `test-slice-series.sh`, so the case cannot
        pass by both copies agreeing on `__FULL_SWEEP__`.
      - (B) `agent-system/extensions/core/context/formats/plan-format.md` — a CORE doc path,
        diverging today by exactly one suite (`test-lean-challenge-snapshot.sh`).
      - (C) `agent-system/extensions/core/scripts/lib/common.sh` — a CORE library path, diverging
        today by 12 suites. Assert set identity, not a hardcoded count: the corpus-wide total
        drifts as suites are added.
      - (D) `agent-system/extensions/core/scripts/orchestrate-recap.sh` — a control that already
        agrees in both copies (`test-orchestrate-recap.sh`), guarding against a fix that
        perturbs the agreeing case.
      - (E) `agent-system/extensions/nix/context/project/nix/domain/flakes.md` — a control that is
        `__FULL_SWEEP__` in BOTH copies today. Assert it stays `__FULL_SWEEP__` in both, so
        over-widening into a false mapping fails loudly.
      *(completed: re-measured live at implementation time against each of the five paths;
      figures matched the plan's recorded rows exactly (case B's one-suite gap, case C's 12-suite
      gap). Each `CASE_*_PATH` basename is written split across a string-literal boundary in the
      fixture itself, a deviation this phase's own re-measurement surfaced: the new suite file
      lives in core's own `scripts/tests/` directory, so an unsplit literal basename anywhere in
      its text — including its header prose — would make stratum (b)'s corpus-wide grep select
      the fixture itself as a hit for that basename once this file is part of the scanned corpus,
      corrupting cases D and E's exact-match assertions. See the new file's own "SELF-MATCH
      PRECAUTION" comment for the full account; the precedent is
      `test-validate-artifact.sh`'s `TJ_UNMAPPED_PATH` PID-suffix guard against the same
      stratum-(b) self-match hazard.)*
- [x] Run the new suite directly and confirm it FAILS, with cases A, B and C reporting the
      divergence and cases D and E passing. *(completed: 5 passed, 3 failed — exactly cases A, B,
      C failing (disagree) and D, E passing (agree), matching the required observation)*
- [x] Register the suite's expected behavior nowhere in `known-failures.txt` — it is a
      deliberately-red-then-green fixture, not a tolerated failure. *(completed: confirmed absent)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts a five-case set and the specific pre-fix divergences in
rows A, B and C (measured at plan time against commit `0762bfaf8`: `test-slice-series.sh` vs
`__FULL_SWEEP__`; 6 vs 5 suites; 219 vs 207 suites). Confirm each by re-running
`suite_selection_select` against both copies for that one path before encoding the case, and
treat a changed figure as a corpus drift to re-record, not as a reason to skip the case.

**Tier Justification**: the selector returns `__FULL_SWEEP__` as its entire output for this
phase's declared path set, because that file exists in neither tree yet, so no suite covers it
and none is claimed; the covering check is `bash .claude/scripts/verify-touched.sh` over that
declared path plus a direct run of the new suite this phase authors.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` - new dual-copy identity suite, five cases

**Verification**:
- The new suite runs and exits non-zero, with cases A, B and C each naming the two copies'
  differing outputs and cases D and E passing.
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` resolves the new
  path to the new suite itself (stratum 0 self-identity) once the file exists in the source
  store; the deployed tree does not yet hold it, so an unmapped classification here is the
  expected OWED-NOT-PAID outcome and is discharged by Phase 3's post-redeploy re-run, not read as
  a miss.
- Gates 3, 5 and 13 (the deployed-vs-source drift gates, identified from
  `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are
  deferred BY NAME to Phase 3, the redeploy phase. This phase adds a source-store file with no
  deployed counterpart, so an absolute clean pass on those gates is not assertible here and is
  not claimed.

---

### Phase 2: Land the Ruling in the Library and Record Its Reasoning [COMPLETED]

**Goal**: The source-store library resolves suite discovery over the loaded extension set in
source-store mode, with the ruling and its rejected alternatives recorded in the file's own
header.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` immediately
      before editing. Three sibling tasks are dispatched on this same working tree this cycle.
      *(completed)*
- [x] Add a loaded-extension-set resolver: locate the nearest ancestor of the extensions parent
      containing `.claude-extensions.json` by an upward walk (never a fixed-depth walk), read
      `.extensions | keys`, and fall back to the on-disk union when no such file is found.
      Compute it once per invocation, in the style of the existing `_ssl_extensions_parent`
      helper, not once per path.
      *(completed: `_ssl_loaded_extension_names`, called once from the new
      `_ssl_invocation_context` helper shared by `suite_selection_select` and
      `suite_selection_unmapped`)*
- [x] Generalize `_ssl_roots_for_path` from a two-line emitter to a multi-pair emitter: in
      source-store mode, every loaded extension's `(scripts, scripts/tests)` pair, ordered with
      the pair for the extension the touched path itself names FIRST where it names one, so a
      precedence-sensitive stratum (a) hit resolves as it does today. In deployed mode, the
      single existing pair, unchanged. *(completed)*
- [x] Update `_ssl_resolve_one` to iterate every emitted pair, accumulating stratum 0, (a) and
      (b) hits into the existing `sort -u` union. This mirrors the deployed flat tree's semantics
      exactly, which is what makes the two copies agree. *(completed)*
- [x] Rewrite the `SCOPE` header paragraph, and the `MAPPING STRATA` preamble sentence that
      depends on it, to state this ruling and what breaks under each rejected alternative — the
      self-location anchoring and the caller-passed root — on their own merits. State the current
      design only: no "previously", "no longer", "an earlier ruling", "formerly", or any other
      phrasing relative to an unstated past, and no task-number citation. Both are barred under
      `agent-system/**`. *(completed)*
- [x] Note in the same header that this ruling governs the touched-path mapping, and that
      `_ssl_discovered_basenames` and the declarative class/tag/cost-class selection functions
      remain scoped to the library's own tests directory, so a reader does not infer a
      corpus-wide scope the code does not have. *(completed)*
- [x] Verify the fix by sourcing the SOURCE-STORE copy directly and re-running all five of Phase
      1's case paths through it. This is a source-store-mode true read of the edited copy, not a
      deployed-tree read, and is the only form of confirmation available before Phase 3's
      redeploy. *(completed: all five cases now return byte-identical output to the deployed
      copy except case C, which gains exactly one additional, legitimate entry
      (`test-suite-selection-dual-copy.sh`, Phase 1's own new fixture, a genuine source-store-mode
      consumer of `common.sh` not yet deployed) — case C's residual gap is deploy staleness, not
      the anchoring defect, and is discharged by Phase 3's redeploy)*
- [x] Time a representative multi-path `suite_selection_select` call against the source-store
      copy before and after the edit, and record both figures. Report a regression rather than
      absorbing it. *(completed: ~33ms before, ~575ms after, for the same 5-path call — a ~17x
      increase from scanning every loaded extension's root pair instead of one fixed pair.
      Reported, not absorbed, via issue-record.sh (class "performance", severity minor); the
      plan's named contingency (batching stratum (b)'s grep into one multi-root invocation) was
      not applied in this phase since the absolute added cost is small relative to run-all.sh's
      own typical suite-execution cost)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the fix is confined to one file and that no call site
needs to change, on the basis that all call sites source the library at a path relative to their
own `SCRIPT_DIR` and none passes a root today. Confirm before editing with
`grep -rl "suite-selection-lib.sh" agent-system/extensions/ --include="*.sh"`, and confirm after
editing that no file outside this phase's declared set required a change. If any caller does, the
single-file hypothesis is falsified and the added path is declared before it is committed.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` runs the seven suites the
selector maps this phase's declared path to — `test-gate8-suite-selection.sh`,
`test-gate-slow-bucket-split.sh`, `test-orchestrate-build-dispatch.sh`,
`test-run-all-selection.sh`, `test-suite-resolver-lib.sh`, `test-validate-artifact.sh`,
`test-verify-touched.sh` — which is the enumerated consumer set of the two internal helpers being
changed, whose public API is unchanged.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` - loaded-extension-set resolver; `_ssl_roots_for_path` emits every loaded extension's root pair in source-store mode; `_ssl_resolve_one` iterates all pairs; `SCOPE` and `MAPPING STRATA` header rewritten to record the ruling and the rejected alternatives

**Verification**:
- Sourcing the source-store copy directly returns, for all five of Phase 1's case paths, the
  same output the deployed copy returns today: `test-slice-series.sh` for case A, the 6-suite set
  for case B, the 219-suite set for case C, `test-orchestrate-recap.sh` for case D, and
  `__FULL_SWEEP__` for case E. Re-measure the deployed side in the same step rather than
  comparing against this plan's recorded figures alone.
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` is baseline-unchanged against
  the baseline this plan measured at commit `0762bfaf8`: 6 of 7 suites pass, and
  `test-gate-slow-bucket-split.sh` fails exactly its two pre-existing cases
  ("case(a): slow+nonslow union (10) != real discovered total (0)" and "case(a): slow/non-slow
  overlap (sum=10, union=0)"), 7 passed / 2 failed. That suite is NOT registered in
  `known-failures.txt`, so `run-all.sh` tags it `(NEW)`; the tag is expected here and is not
  evidence of a regression from this phase. Any third failing case in that suite, or any failure
  in the other six suites, IS this phase's regression.
- `test-gate8-suite-selection.sh` passes, as it does at the starting commit.
- The dual-copy fixture from Phase 1 is still expected RED at the end of this phase: it compares
  the now-fixed source-store copy against a deployed copy that does not yet carry the fix. Its
  green assertion is deferred to Phase 3 by number. Reading this red as a regression would be a
  misreading, and recording it as a deviation would mislabel a correct outcome.
- Gates 3, 5 and 13 are deferred BY NAME to Phase 3. This phase commits a correct source-store
  edit with no deployed counterpart, which is precisely what turns a content-equality drift gate
  red; an absolute clean pass on them is not assertible here and is not claimed.

---

### Phase 3: Redeploy and Verify Identity End to End [COMPLETED]

**Goal**: The fix reaches the deployed tree, the dual-copy fixture passes, and the drift gates
are clean.

**Tasks**:
- [x] Check `git log` and `git status --short` first. This repository's deployed `core` tree is
      already reported stale and three sibling tasks share this working tree, so the regeneration
      will carry their committed source-store edits too. Confirm what is present is either this
      task's work or an identifiable sibling's before proceeding; report a foreign uncommitted
      modification or a build you did not start rather than proceeding.
      *(completed: confirmed `git log`/`git status --short` showed only this task's own and
      identifiable sibling tasks' (771-774) committed work plus pre-existing, unrelated
      `git stash list` entries from before this session)*
- [x] Regenerate the deployed tree: `timeout 540 bash .claude/scripts/deploy-headless.sh`,
      invoked with the Bash tool's `timeout` parameter raised to 600000 per
      `context/patterns/external-process-wait.md` Rule 1. Do not hand-patch any file under
      `.claude/**` as a substitute.
      *(completed: ran three times. First run landed with 3/42 fast-gate failures, one of which
      — doc-lint — was this phase's own new fixture file not yet declared in core's
      `manifest.json` `provides.scripts`; repaired via
      `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write`, a one-line
      addition to `manifest.json` *(deviation: altered — a required manifest registration for
      Phase 1's new fixture file, not named by this phase's task text but required for the
      fixture to deploy cleanly)*. Second run surfaced a genuine shellcheck SC1090 finding in the
      new fixture's dynamic `source`, fixed with a `# shellcheck source=/dev/null` directive (the
      corpus's own established idiom) *(deviation: altered — a shellcheck-conformance fix to
      Phase 1's fixture file, surfaced only once that file became part of the deploy-time lint
      corpus)*. Third run landed clean of every finding this task's own files could cause; the
      one remaining fast-gate failure (orchestrator context-budget baseline: eager-load total
      exceeds its recorded baseline) is unrelated to this task's file scope — pre-existing,
      confirmed unrelated to `suite-selection-lib.sh` or the new fixture via
      `measure-eager-context.sh --check` (0 volatile-file hits; the baseline-exceedance is a
      separate, pre-existing assertion this task's files do not touch))*
- [x] Re-confirm the two copies are byte-identical again after the redeploy.
      *(completed: `diff` exit 0)*
- [x] Run the dual-copy fixture and confirm it now PASSES all five cases.
      *(completed: 8 passed, 0 failed)*
- [x] Re-run `suite_selection_select` for the reproducer against both copies and confirm both
      return `test-slice-series.sh`. *(completed: both copies return exactly `test-slice-series.sh`)*
- [x] Re-measure `agent-system/extensions/core/context/standards/shell-script-testing.md` through
      both copies and confirm they agree. If the agreed result exceeds the 49 suites the deployed
      copy returns today by naming any of `test-books-*.sh`,
      `test-validate-evidence-append-only.sh`, `test-typescript-verify.sh`,
      `test-chapter-quality-check.sh` or `test-typst-element-lint.sh`, the implementation unioned
      on-disk extensions rather than declared ones and must be corrected before this phase
      closes. *(completed: both copies return exactly 49 suites, byte-identical sets, with none
      of the five named undeclared-extension suites present — confirms the implementation unions
      the DECLARED set, not the on-disk set)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire deployed tree

**Verification**:
- `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` passes all five
  cases, sourced against a deployed copy that now carries the fix. This is the task's VERIFY
  requirement discharged: red before the fix, green after.
- `test-gate8-suite-selection.sh` passes, keeping its existing cases green as the task requires.
- `bash .claude/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/lib/suite-selection-lib.sh
  agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` is
  baseline-unchanged against the baseline recorded in Phase 2 — the same single pre-existing
  `test-gate-slow-bucket-split.sh` failure at 7 passed / 2 failed, every other selected suite
  passing, plus the new dual-copy suite passing.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13
  /home/benjamin/.config/nvim` passes. These are the three drift gates Phases 1 and 2 deferred
  here by name; this is the first point in the plan at which an absolute pass on them is
  assertible, because the redeploy has now eliminated the deployed-vs-source content gap those
  phases' own edits opened. `TARGET` is the repository root holding both `.claude/` and
  `agent-system/extensions`, never a `source_dir`.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus the `--only-gate 3,5,13` run; the complete gate set is deferred to the orchestration
  close (`context/contracts/batch-gate-stage.md`), recorded as deferred rather than independently
  run. A standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` in full directly.

## Testing & Validation

- [x] The dual-copy fixture fails before Phase 2's fix and passes after Phase 3's redeploy —
      both observed, not inferred. *(observed: Phase 1 5 passed/3 failed; Phase 2 7 passed/1
      failed (deploy-staleness-only residual); Phase 3 8 passed/0 failed)*
- [x] All five fixture cases pass, including control case D (already-agreeing path unperturbed)
      and control case E (unmappable-in-both path not spuriously mapped). *(confirmed)*
- [x] `test-gate8-suite-selection.sh` green at the starting commit and green at the end.
      *(confirmed: 26 passed, 0 failed)*
- [x] The narrowed suite set over the library path is baseline-unchanged against the baseline
      measured at commit `0762bfaf8`. *(confirmed: same 7 suites, same two pre-existing
      `test-gate-slow-bucket-split.sh` case failures, throughout)*
- [x] Gates 3, 5 and 13 pass after the redeploy. *(confirmed: `verify-deploy.sh --skip-slow
      --only-gate 3,5,13` — PASS, 4 checks, 0 failures)*
- [x] No file under `.claude/**` was hand-edited at any point; its only change is Phase 3's
      regeneration. *(confirmed: every edit landed under `agent-system/extensions/core/`; the
      deployed tree's only change is `deploy-headless.sh`'s own regeneration)*
- [x] No task-number reference and no record-versioning phrasing in any file landing under
      `agent-system/**`. *(confirmed: `check-task-references.sh` repo-wide — 0 occurrences;
      `check-record-versioning.sh` repo-wide — 3 BLOCKING occurrences, all pre-existing and
      confined to `lua/neotex/plugins/tools/himalaya/docs/`, none in `agent-system/**`)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` — the ruling implemented,
  and its reasoning plus rejected alternatives recorded in the file's own header.
- `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` — the dual-copy
  identity fixture.
- The regenerated deployed tree, carrying both of the above.
- An execution summary under
  `specs/770_suite_selection_self_dir_anchoring_divergence/summaries/`.

## Reasoned Exclusions

- **`_ssl_discovered_basenames` and the declarative `suite_selection_by_class` / `by_tag` /
  `by_cost_class` functions.** These are scoped to the library's own tests directory alone and
  carry a structurally similar narrow-in-source-store-mode scope for
  `suite-classification.data` / `suite-cost-hints.txt`-driven selection. Excluded because this
  task's ASK and VERIFY are both scoped to `suite_selection_select`'s touched-path mapping, and
  because the divergence for the declarative path has not been measured — including it would mean
  changing behavior this plan has no reproduction for. Phase 2 records the boundary in the
  library's header so a reader does not infer a corpus-wide scope the code does not have, and a
  separate task can measure and rule on it.
- **The originating process workaround** ("measure the selector with the deployed library").
  Excluded as insufficient by the task's own framing: it leaves both measurement modes live and
  the silent disagreement intact, which is the defect rather than its remedy.

## Rollback/Contingency

Every phase's edits are confined to two source-store files, each committed per green sub-step, so
reverting is a scoped revert of this task's own commits followed by a redeploy. Take a defensive
checkpoint with `bash .claude/scripts/git-snapshot.sh 770 --no-revert` before Phase 2's library
edit; use the default reverting form only for a genuine rollback, never as a routine checkpoint.

If Phase 2's widening proves to cost measurably more than the timing comparison tolerates, the
contingency is to narrow the stratum (b) grep's per-pair cost (a single multi-root `grep -l`
invocation rather than one per pair) rather than to retreat to the narrow source-store scan — the
identity invariant is the task's deliverable and is not traded for selector latency.

If Phase 3's redeploy fails for a reason outside this task's two files, treat it as possibly a
sibling task's in-flight edit: check `git log`, report it, and do not revert the tree.
