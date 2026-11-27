# Implementation Plan: Task #565

- **Task**: 565 - Resolve archived prior-art paths when composing dispatch
- **Status**: [IMPLEMENTING]
- **Effort**: 4.8 hours
- **Dependencies**: None
- **Research Inputs**: specs/565_resolve_archived_priorart_paths_when_composing_dis/reports/01_resolve-archived-priorart-paths.md
- **Artifacts**: plans/01_resolve-archived-priorart-paths.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 36a7b718a

## Overview

`task_lookup_dir()` already owns the active-then-archive precedence rule as executable data, but
only for a `(number, name)` pair. This plan adds two functions beside it — a literal-path
resolver and a free-text scanning pass built on top of it — and then wires that single shared
pass into the only two scripts that emit a task's free-text `description`/`prompt` into a
dispatch prompt. A citation that resolves is emitted at its real location; one that does not is
emitted with an explicit inline marker naming it as unresolved, which is the half that converts
the silent failure mode into a loud one.

### Research Integration

Four research findings shape the phase structure. (1) `task_lookup_dir` cannot be reused as the
terminal signal: on a wholly-unresolvable input it returns the active-path shape rather than
failing, so the new resolver needs its own `-e` check on the fully reassembled path — this is
exactly what VERIFY fixture (d) pins. (2) The literal-path regex already exists in the corpus at
`agent-system/extensions/core/scripts/check-working-tree-residue.sh:131`
(`^specs/(archive/)?([0-9]{3})_([^/]+)/`) and is cited as precedent rather than reinvented.
(3) There is no dedicated unit suite for `task-lookup-lib.sh` today, so the VERIFY section's
"extend the existing suite" cannot be read as naming a file that exists; Phase 2 creates one on
`test-common-lib.sh`'s direct-source-and-call model. (4) The multi-match scanning loop lives as a
single shared function in the library, called identically by both composers, which satisfies
"do not special-case a single caller" and the no-second-copy constraint by construction.

Research Recommendations 1-5 are adopted. Recommendation 2's open question is settled in favour
of a shared `task_lookup_resolve_text` in the library.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch flagged three description lines. Checked against live state, not merely restated:

- **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/\*\*"** — CONFIRMED.
  `jq -r '.extensions.core.source_dir' .claude-extensions.json` returns
  `/home/benjamin/.config/nvim/agent-system/extensions/core`, and every file this plan names was
  confirmed present under it. The description's own correction (that `source_dir` is a
  per-extension key, not a top-level one) is accurate.
- **"ORIGIN ... FILED HERE, NOT IN BIMODALLOGIC"** — unchanged and not re-litigated; the siting
  rationale is a filing decision, not a measurable claim about tree content.
- **"(3) Where a path cannot be resolved, say so EXPLICITLY ... This is the ... more important
  half"** — CONFIRMED as still unimplemented. No function anywhere parses a literal
  `specs/{NNN}_{SLUG}/...` string, and neither composer sources `task-lookup-lib.sh`.

Two further re-validations, both of which move something:

- **The research report's one flagged risk has dissolved.** It flagged an undeclared territory
  overlap with concurrent sibling task 520 on `orchestrate-build-dispatch.sh` and its test file,
  and recommended filing a dependency edge. `specs/state.json` now records 520 as
  `status: completed`, so no edge is needed. The remaining non-terminal tasks declaring any of
  this plan's surfaces are 670 (`hold`), 571 (`not_started`) and 592 (`not_started`) — none in
  flight. Re-check at admission rather than trusting this reading.
- **The anticipated `skill-orchestrate/SKILL.md` collision does not materialize.** The task's own
  declared `file_scope` names that file, but a grep for `specs/${` / `specs/$(` interpolation in
  it returns zero hits and it composes no prior-art path. No SKILL.md edit is required, so the
  Territory section's mechanical overlap with the settled-user-decision-route record is moot.
  The declared `file_scope` is correspondingly wrong in both directions — it names a file this
  plan will not touch and omits the two composers it will. `plan-file-scope-harvest.sh` harvests
  this plan's `Files to modify` blocks, so acceptance corrects it; no manual state edit.

### Composition surfaces (ask 4), as derived at plan time

Derived by `grep -rn 'echo "${description}"' --include='*.sh'` over the source store plus manual
confirmation of each hit's context. Exactly two scripts, three free-text emission points:

| # | File | Emission point(s) |
|---|------|-------------------|
| 1 | `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` | `echo "${description}"` (line 680) and `echo "User focus: ${focus_prompt}"` (line 683) |
| 2 | `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` | `echo "${description}"` (line 272) and `echo "${prompt}"` (line 276) |

Ruled out, with reasons: `scripts/generate-todo.sh` (renders user-facing `TODO.md`, not an agent
dispatch prompt), `scripts/orchestrate-record-decision.sh` (hashes `description` for a
fingerprint, never echoes it into prompt text), and `prior_implementation_context` (named only in
`agents/general-research-agent.md`; no script builds or injects it, so it composes nothing).

Ask (4) requires re-deriving this list at implement time rather than trusting it here. Phase 1's
first task does exactly that, and the plan is to be corrected if the re-derivation disagrees.

### Decisions

- **The shared text pass lives in `task-lookup-lib.sh`, not in either composer.** Research
  Recommendation 2's open question. Two composers share the same `description` field shape, and a
  per-composer loop would be the second copy ask (1) forbids.
- **A resolvable citation is emitted silently at its resolved location; only a miss is
  annotated.** An active-task citation is therefore byte-identical, which is why VERIFY fixture
  (b) is a no-visible-change assertion.
- **In-phase verification invokes the SOURCE-STORE runner, not `verify-touched.sh`.** Stated as a
  deviation with its reason: `verify-touched.sh` resolves `run-all.sh` deploy-tree-first
  (confirmed in the plan-time baseline run below, which reported `Mode: deployed`), so a narrowed
  run against an edited-but-not-yet-redeployed source-store file exercises the STALE deployed
  mirror and its pass proves nothing — the exact vacuity
  `lint-subject-resolution-declaration.sh`'s header describes. Each phase below instead names
  `agent-system/extensions/core/scripts/tests/run-all.sh --only <list> --fail-on-new`, where
  `<list>` is `suite_selection_select`'s own measured output for that phase's `Files to modify`
  set, recorded in the phase. This is not a hand-assembled subset: it is the selector's output,
  measured at plan time and reproducible by the implementer. The deployed-tree narrowed battery
  runs once, in Phase 5, after the redeploy.
- **`--fail-on-new` carries the suite-level baseline, and two further baselines are measured
  below because the manifest does not cover them.** `scripts/tests/known-failures.txt` holds 4
  rows at starting commit `36a7b718a` (`test-run-all-parallel.sh`,
  `test-gate-cache-equivalence.sh`, `test-verify-deploy-context-budget.sh`,
  `test-double-loading-check.sh`). `--fail-on-new` classifies a manifest-listed failure as
  expected and exits nonzero only on a NEW one, which is the repository's own committed baseline
  mechanism. It is not sufficient on its own here: Phase 2's selected set contains two suites
  that fail at the starting commit and are NOT manifest rows, so that phase's criteria are
  phrased per-check against the measured counts recorded in the baseline block below rather than
  against an exit code.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; `roadmap_flag` is not set,
so no roadmap review/regenerate phases are added.

## Goals & Non-Goals

**Goals**:
- A literal-path resolver function in `task-lookup-lib.sh` that resolves the directory half
  through `task_lookup_dir`'s existing precedence, preserves the remainder verbatim, and fails
  loudly rather than returning a plausible dead path.
- A single shared free-text scanning pass in the same library, used identically by both
  composers.
- Every composed dispatch's free text emits resolved prior-art paths, or an explicit inline
  marker where a cited path resolves to nothing.
- A dedicated unit suite for `task-lookup-lib.sh` pinning VERIFY fixtures (a)-(d), plus
  end-to-end assertions in both composer suites.

**Non-Goals**:
- No hand-authored file under any deployed `.claude/**` tree. The deployed mirror changes only by
  running the deploy script.
- No un-archiving, and no change to what `/todo` archival moves.
- No rewriting of prior-art citations already frozen in completed task artifacts.
- No change to `task_lookup_dir`'s signature or precedence, and no second copy of the
  archive-normalization rule anywhere.
- No change to `description_fingerprint`, memory retrieval, or literature-briefing inputs: all
  three keep the raw description (see Risks).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Resolving `$description` in place at assignment would change `description_fingerprint` (sha256 over `$description`, `orchestrate-build-dispatch.sh:593`) and silently break Prior-Decision supersession matching; it would also change the memory-retrieval and literature-briefing query strings | H | M | Resolve into a SEPARATE variable consumed only at the emission point. The raw `$description` stays the input to the fingerprint, `sapience-retrieve.sh`, and `literature-briefing-invoke.sh`. Phase 4 carries a negative-control assertion that the fingerprint is unchanged for a description containing an archived citation. |
| A cross-repo absolute citation (e.g. `/home/benjamin/Projects/BimodalLogic/specs/902_.../issues.jsonl`, a shape that really appears in descriptions) would fail an existence check against THIS repo root and be falsely marked unresolved | H | H | The scanner treats a match as a candidate only when it is NOT immediately preceded by `/`, or when it is preceded by exactly the `repo_root/` prefix. A match inside a foreign absolute path is left verbatim, unmarked. Fixture (e) pins this. |
| A match inside this repo's own absolute path (`${TASK_DIR_ABS}` reaches `$prompt` in the aux composer) could be corrupted | M | M | Substring substitution of the relative candidate preserves the absolute prefix by construction: `<repo_root>/specs/736_x/...` becomes `<repo_root>/specs/archive/736_x/...`. Fixture (f) pins this. |
| A `sed`-based substitution would mangle `&`, backslashes and newlines in arbitrary description text | H | H | Pure-bash scan-and-rebuild (`[[ =~ ]]` plus `${var:offset:length}`), never `sed`/`awk`. |
| Prose that merely resembles a path (a conceptual `specs/042_foo` example) gets annotated | L | M | The existence check gates annotation: a resolvable citation is emitted unchanged, so the common case is byte-identical. An unresolvable conceptual example does get the marker — accepted, since a named miss is recoverable and the alternative is the silent failure this task exists to close. |
| Adding a new test suite without a `suite-classification.data` row fails gate 8 | M | H | `test-lint-unit-integration-boundary.sh` Case 8 runs `lint-unit-integration-boundary.sh` against the LIVE tests directory and asserts zero violations, and that lint reports an unclassified discovered suite as a COVERAGE GAP violation. The row is written in the SAME phase that adds the suite (Phase 2), not deferred. |
| An in-phase narrowed run against the deployed mirror would be vacuous for a source-store edit | H | H | See Decisions: in-phase checks invoke the source-store `run-all.sh`; the deployed battery runs once in Phase 5 after `deploy-headless.sh`. |
| Task-number references or record-versioning language leak into a file under `agent-system/**` | M | M | Gate 4 (task-reference lint) and the doc lint catch these. Both are permitted in this plan and in the task description, and forbidden in every file the phases below write. Cite durable anchors (filenames, function names) in code comments. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 2, 4 |

Phases within the same wave can execute in parallel. Phases 2 and 3 are content-independent:
Phase 2 touches only the tests tree, Phase 3 only the two composers.

**Plan-time gate baselines, measured against starting commit `36a7b718a` and recorded here so
the implementer compares against a number this plan committed to rather than one discovered
mid-phase.** Three separate measurements, because the three gates below have three different
starting states:

1. **Phases 1, 3, 4's suite sets are GREEN.**
   `bash agent-system/extensions/core/scripts/verify-touched.sh` over the five already-existing
   touched source files selected **42 suites, 0 owed, 0 no-suite-by-class** and reported
   **42 passed, 0 failed (0 expected, 0 NEW), 0 skipped**. None of the four
   `known-failures.txt` rows is in that set. Phases 3 and 4's narrower sets are subsets of it, so
   their criteria are absolute (`exit 0`).

2. **Phase 2's suite set is NOT green: 8 passed, 3 failed (1 expected, 2 NEW) of 11.**
   `verify-touched.sh` over `suite-classification.data` and `suite-cost-hints.txt` selected
   **11 suites** and reported that result. The three failures, named individually so a new one
   cannot hide among them:
   - `test-verify-deploy-context-budget.sh` — EXPECTED, a `known-failures.txt` row.
   - `test-gate-slow-bucket-split.sh` — **NEW, pre-existing, not this task's**: case(a) reports
     `slow+nonslow union (10) != real discovered total (0)`.
   - `test-lint-unit-integration-boundary.sh` — **NEW, pre-existing, not this task's**: its
     live-corpus case (see baseline 3).
   Phase 2's criterion is therefore per-check and baseline-relative: those three and only those
   three may fail, each with the same failing case as above.

3. **The unit/integration lint already has standing violations, in both corpora.**
   `lint-unit-integration-boundary.sh` reports **2 violations across 186 discovered suites**
   against the source-store corpus (`--tests-dir agent-system/extensions/core/scripts/tests`) and
   **5 violations across 214** against the deployed corpus. The standing violations are
   `test-check-working-tree-residue.sh` (no classification row) and `test-slice-series.sh`
   (classified `unit` but references `verify-deploy.sh`) in both corpora, plus
   `test-lean-challenge-observe.sh`, `test-sapience-remember.sh` and
   `test-sapience-tag-pending.sh` (no row) in the deployed corpus only. All five are owned
   elsewhere. Phase 2's lint criterion is therefore "the count is unchanged at 2 (source-store) /
   5 (deployed) and `test-task-lookup-lib.sh` does not appear in the violation list", never
   "the lint exits 0".

---

### Phase 1: Literal-path resolver and shared text pass in task-lookup-lib.sh [COMPLETED]

**Goal**: The archive-awareness rule becomes callable on a literal path string and on free text,
without a second copy of the rule and without touching `task_lookup_dir`.

**Tasks**:
- [x] Re-derive the composition-surface list per ask (4): `grep -rn 'echo "${description}"'`,
      `grep -rn 'echo "${prompt}"'`, and `grep -rn 'specs/\${'` over
      `agent-system/extensions/*/scripts`, `*/skills`, `*/agents`. Compare against the
      "Composition surfaces" table above. If the re-derivation finds a surface the table omits,
      wire it too and say so in the phase's commit message; if it finds fewer, say which and why.
      *(completed: re-derivation confirms the table exactly -- 2 scripts, 3 emission points; the
      `specs/${` hits are each-task's-own-directory construction, not prior-art citation, so none
      is a new surface)*
- [x] Add `task_lookup_resolve_path <literal_path> <repo_root>`: match
      `^specs/(archive/)?([0-9]{3})_([^/]+)(/.*)?$` (precedent:
      `agent-system/extensions/core/scripts/check-working-tree-residue.sh:131`); on a match, pass
      `$((10#${BASH_REMATCH[2]}))` and `${BASH_REMATCH[3]}` to `task_lookup_dir`, re-attach
      `${BASH_REMATCH[4]}` verbatim, then test `[ -e "${repo_root}/${candidate}" ]` on the FULL
      reassembled path. On success print the candidate and return 0. On a regex miss OR a failed
      existence check, print nothing and return 1 — never an echoed fallback. *(altered in Phase
      3: a real call site -- the plan-revision aux prompt's `${TASK_DIR_ABS}`-embedded
      output-file instruction -- names a file about to be WRITTEN, so the existence check always
      failed there even though no archive redirection was needed. Widened to a three-way return:
      0 resolved, 1 genuinely unresolvable (directory absent on both sides, or redirected and
      still dead), 2 directory already correct but trailing segment not yet written (left
      unmarked by the caller). See Phase 3's corresponding task for the full account and fixture
      (h) added to Phase 2's suite.)*
- [x] Add `task_lookup_resolve_text <text> <repo_root>`: scan `$text` for every
      `specs/(archive/)?[0-9]{3}_[^/[:space:]]+(/[^[:space:]]*)?` occurrence; for each, apply the
      candidate guard (a match is a candidate only when it is NOT immediately preceded by `/`, or
      is preceded by exactly `${repo_root}/`); call `task_lookup_resolve_path`; substitute the
      resolved path on success, or append the inline marker
      `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]` immediately after
      the literal citation on failure. Print the rebuilt text. Pure bash only — `[[ =~ ]]` plus
      `${var:offset:length}` slicing, never `sed` or `awk`, and newlines preserved exactly.
      *(completed: the marker is appended as a single space plus the bracketed text, not glued
      with zero separator — the trailing-segment character class is whitespace-bounded, not
      bracket-aware, so a glued marker made a re-scan's own match run on into the marker text and
      double-annotate; pinned by the idempotency check this phase ran)*
- [x] Guard against double-annotation: skip a match already immediately followed by the marker.
      *(completed)*
- [x] Extend the library header's `Usage:` list with both new functions, in the same shape the
      four existing entries use. Do not restate the archive-normalization rule in either new
      function's own comment; point at `task_lookup_dir` instead. *(completed)*
- [x] Leave `task_lookup_dir` byte-identical. *(completed: confirmed via `git diff` showing zero
      removed lines in the function's body)*

**Timing**: 1.0 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`, plus a scratch-shell `source` of that same source-store copy calling both new functions against a `mktemp -d` fixture, covers this edit, because the file is a function-only library with no top-level side effects and this phase adds no call site anywhere in the tree.

**Scope Hypothesis**: that there are exactly two composer scripts with three free-text emission
points (the table above). Confirm by re-running the three greps in this phase's first task before
relying on it; the hypothesis is this plan's, not a measured fact at implement time.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh` - two new functions plus the header `Usage:` entries; `task_lookup_dir` untouched

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh agent-system/extensions/core/scripts/lib/task-lookup-lib.sh` exits 0.
- A scratch shell sourcing the source-store copy resolves an archived fixture path to its
  `specs/archive/...` location, an active fixture path unchanged, and returns nonzero with empty
  stdout for a nonexistent one.
- `git diff` shows no change inside `task_lookup_dir`'s body.

---

### Phase 2: Dedicated unit suite plus its two registry rows [COMPLETED]

**Goal**: The four VERIFY fixtures, and the three further shapes this plan identified, are pinned
by a direct-source unit suite that gate 8 discovers and classifies.

**Tasks**:
- [x] Create `agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` on
      `test-common-lib.sh`'s structural model: `source "$SCRIPT_DIR/../lib/common.sh"` and call
      `common_test_pass`/`common_test_fail`/`common_test_info` (harness shape (b) —
      `lint-test-harness-adoption.sh` flags a bare `pass`/`fail`/`info` call with neither a local
      definition nor a `lib/common.sh` source). `mktemp -d` workdir with a `trap ... EXIT`
      cleanup; exit 0 all-pass / 1 any-fail / 2 environment error.
- [x] Build one fixture repo root holding both an active task directory
      (`specs/{NNN}_{slug}/reports/01_x.md`) and an archived one
      (`specs/archive/{MMM}_{slug}/reports/01_y.md`).
- [x] Fixture (a): a literal `specs/{MMM}_{slug}/reports/01_y.md` whose task is archived resolves
      to `specs/archive/{MMM}_{slug}/reports/01_y.md`.
- [x] Fixture (b): an active task's path resolves unchanged, byte-identical. *(completed)*
- [x] Fixture (c): an unresolvable path (a number matching no task on either side, and separately
      a string that is not a `specs/` path at all) returns nonzero with empty stdout, and through
      `task_lookup_resolve_text` carries the marker.
- [x] Fixture (d): a path whose DIRECTORY half resolves but whose trailing segments do not exist
      under either location is still reported unresolved, never silently half-resolved.
- [x] Fixture (e): a cross-repo absolute citation (an absolute path whose prefix is not the
      fixture's `repo_root`) is left verbatim and unmarked.
- [x] Fixture (f): a match embedded in an absolute path UNDER `repo_root` keeps its absolute
      prefix and gets the archive-resolved tail.
- [x] Fixture (g): multi-match text with one resolvable and one unresolvable citation resolves
      the first and marks only the second; and re-running the pass over already-marked text adds
      no second marker.
- [x] Add one row to `agent-system/extensions/core/scripts/tests/suite-classification.data`:
      `test-task-lookup-lib.sh<TAB>unit<TAB><reason>`. This is commit-blocking, not advisory —
      see the Risks table.
- [x] Measure the new suite's wall time and append one `basename,wall_ms` row to
      `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt`. Append one row only; do
      NOT re-run `measure-gate-costs.sh --regen-hints`, which would re-measure all 172 rows of an
      advisory-only file whose missing row produces a gate 8 `[COST-DRIFT]` WARN-FINDING rather
      than a failure.

**Timing**: 1.2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-central-log-lib.sh,test-gate-slow-bucket-split.sh,test-lint-unit-integration-boundary.sh,test-measure-gate-costs.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-script-inventory.sh,test-specs-artifact-corpus.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh --fail-on-new` covers this edit, that list being `suite_selection_select`'s measured output at plan time for this phase's two pre-existing declared paths (the new suite file itself does not yet exist, so the selector cannot name it; it is run directly in this phase's Verification below).

**Scope Hypothesis**: that `suite-classification.data` and `suite-cost-hints.txt` are the only two
registry surfaces a newly added suite must touch — gate 8 discovers suites by glob, so no runner
edit is needed. Confirm by running this phase's Verification commands before treating the phase as
green; if a third registry refuses the new basename, declare it here and add it.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` - new suite, fixtures (a)-(g)
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one `unit` row for the new suite, with its reason
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - one measured `basename,wall_ms` row

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` exits 0 with every
  fixture (a)-(g) reported PASS.
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh --tests-dir agent-system/extensions/core/scripts/tests`
  reports **2 violations, baseline-unchanged** (not exit 0 — see baseline 3), and
  `test-task-lookup-lib.sh` does NOT appear in its violation list. Its appearance there means the
  classification row is missing or malformed; a count of 3 is this phase's own regression.
- `bash agent-system/extensions/core/scripts/lint/lint-test-harness-adoption.sh agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh`
  and `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh`
  each exit 0. These are scoped to the one new file, which has no standing violations, so the
  absolute form is correct here.
- The `run-all.sh --only ... --fail-on-new` invocation named in the Tier Justification is read
  PER-CHECK against baseline 2, not by its exit code, which will be nonzero on the two
  pre-existing NEW failures: `test-verify-deploy-context-budget.sh` stays EXPECTED,
  `test-gate-slow-bucket-split.sh` keeps failing only its case(a) union assertion, and
  `test-lint-unit-integration-boundary.sh` keeps failing only its live-corpus case at the counts
  in baseline 3. Every other suite in the set PASSES. A fourth failing suite, or a different
  failing case inside any of those three, is this phase's own regression.

---

### Phase 3: Resolve-on-compose in both dispatch composers [COMPLETED]

**Goal**: Both composers emit resolved prior-art paths, or a named miss, at all three free-text
emission points, with the fingerprint and retrieval inputs untouched.

**Tasks**:
- [x] In `orchestrate-build-dispatch.sh`, add `source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"`
      alongside the existing `source "${SCRIPT_DIR}/skill-base.sh"` (line 261). The file
      currently sources no `lib/task-lookup-lib.sh`.
- [x] Immediately before the `## Description` emission (line 680), compute
      `description_resolved="$(task_lookup_resolve_text "$description" "$SKILL_REPO_ROOT")"` and
      emit that; likewise `focus_prompt_resolved` for the `User focus:` line (line 683).
- [x] Leave the raw `$description` as the sole input to the `description_fingerprint` sha256
      (line 593), to `sapience-retrieve.sh` (lines 363/365), and to
      `literature-briefing-invoke.sh` (lines 440-460). Resolution must not reach any of them.
- [x] Leave the Premise Re-Validation block's lexical extraction (line 641) reading the raw
      `$description` — it quotes what the description asserts, it does not point the receiving
      agent at a file to open.
- [x] In `orchestrate-build-aux-dispatch.sh`, add the same `source` line alongside its
      `source "${SCRIPT_DIR}/skill-base.sh"` (line 149), and resolve `$description` before its
      `## Description` emission (line 272) and `$prompt` before its `## Prompt` emission
      (line 276), into separate variables.
- [x] Confirm the `${TASK_DIR_ABS}`-bearing `plan-revision` prompt survives the pass unchanged:
      `TASK_DIR_ABS` arrives already archive-resolved from `skill_validate_input`, so the
      embedded match must be emitted byte-identical. This is fixture (f)'s shape at a real call
      site. *(deviation: altered — this did NOT initially survive unchanged: the embedded
      citation names a file about to be WRITTEN (`.plan-revised.json`), which does not exist yet,
      so `task_lookup_resolve_path`'s existence check failed and the text was wrongly annotated
      with the unresolved marker. Confirmed by direct test against the real repo before this fix.
      Root cause: this is a genuinely different shape from fixture (d)'s "redirected but still
      dead" case — here the directory needs NO archive redirection at all (already active,
      correct). Fixed by widening `task_lookup_resolve_path` to a three-way return (0 resolved /
      1 genuinely unresolvable / 2 directory-correct-but-trailing-segment-not-yet-written, left
      unmarked) and updating `task_lookup_resolve_text`'s dispatch on that return — a change to
      `task-lookup-lib.sh`, outside this phase's own declared `Files to modify`, pinned by a new
      fixture (h) added to Phase 2's suite and re-verified there (13/13 PASS, no regression on
      fixtures (a)-(g), lint-unit-integration-boundary.sh still 2/187 unchanged))*

**Timing**: 0.9 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-force-phases.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-record-decision.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-unwind-dispatch.sh,test-routing-resolution.sh --fail-on-new` covers this edit, that list being `suite_selection_select`'s measured output at plan time for this phase's two declared paths.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - one new `source` line; resolved-variable computation and emission at its two free-text points
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` - one new `source` line; resolved-variable computation and emission at its two free-text points

**Verification**:
- The `run-all.sh --only ... --fail-on-new` invocation named in the Tier Justification exits 0,
  with `test-orchestrate-build-dispatch.sh`'s pre-existing Group 22 (Premise Re-Validation) and
  the supersession-fingerprint assertions still PASS.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh`
  exits 0.
- `git diff` shows the fingerprint, memory-retrieval and literature-briefing call sites still
  reading the raw `$description`.

---

### Phase 4: End-to-end resolve-on-compose coverage in both composer suites [COMPLETED]

**Goal**: The substitution is proven to fire in a real composed dispatch file, not only in the
library, and the negative controls are pinned.

**Tasks**:
- [x] In `test-orchestrate-build-dispatch.sh`, add a group whose fixture holds an ARCHIVED task
      directory and a `description` citing that task's live `specs/{NNN}_{slug}/...` path. Assert
      the composed `.dispatch/{seq}.md` carries the `specs/archive/...` path and not the live one.
- [x] Assert an unresolvable citation in the same fixture's description reaches the composed file
      carrying the `[UNRESOLVED PRIOR-ART PATH: ...]` marker.
- [x] Assert an ACTIVE task's citation is emitted byte-identical (VERIFY fixture (b) at the
      composer level — the no-visible-change common case).
- [x] Assert the same for the `User focus:` line via `--focus`. *(completed)*
- [x] Negative control: assert `description_fingerprint`-driven supersession marking behaves
      identically for a description containing an archived citation, proving resolution did not
      reach the fingerprint.
- [x] In `test-orchestrate-build-aux-dispatch.sh`, add the parallel assertions for its
      `## Description` and `## Prompt` sections, including the `TASK_DIR_ABS`-embedded-match
      byte-identity case.
- [x] Neither suite changes class, so both keep their existing `suite-classification.data` rows. *(completed: no row edits needed)*

**Timing**: 1.2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh --fail-on-new` covers this edit, that list being `suite_selection_select`'s measured output at plan time for this phase's two declared paths.

**Scope Hypothesis**: that two test files are the whole surface of this phase. If Phase 1's
re-derivation found a third composition surface, that surface's own suite joins this phase's
`Files to modify` block and task list, and the selector list in the Tier Justification is
re-measured.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - new resolve-on-compose group plus the fingerprint negative control
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh` - new resolve-on-compose group for `## Description` and `## Prompt`

**Verification**:
- The `run-all.sh --only ... --fail-on-new` invocation named in the Tier Justification exits 0,
  with the new assertions reported PASS.
- `bash agent-system/extensions/core/scripts/lint/lint-fixture-dependency-declaration.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh`
  exits 0. *(verified: exits 0, "Suites selected: 0, Total violations: 0" — but NOT for the
  reason stated above. This lint's own suite-selection predicate requires a `require_file` call
  or a named `REQUIRED_*` array AND a `cp` line whose destination resolves under a sandbox root;
  neither suite copies `orchestrate-build-dispatch.sh`/`orchestrate-build-aux-dispatch.sh` into a
  sandbox at all -- both invoke the real source-store script directly via a `SKILL_REPO_ROOT`
  environment override, confirmed by grep for `require_file`/`REQUIRED_`/sandbox-destination `cp`
  across both files (none found). So neither suite is in this lint's population and there is no
  "declared copy list" for either composer to appear in. The criterion's pass/fail outcome is
  correct -- the lint exits 0 -- but the premise that `task-lookup-lib.sh` is "a new dependency
  [that] must appear in the suite's declared copy list" does not describe how either suite
  actually works.)*

---

### Phase 5: Redeploy, no-second-copy confirmation, and the full gate [COMPLETED]

**Goal**: The deployed mirror carries the change, the no-second-copy constraint is confirmed
mechanically, and the complete gate obligation is discharged.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` — regenerate the deployed tree so gate 5's
      content-hash equality holds and the deployed suites exercise the new code. *(completed: two
      redeploys were needed. The first run surfaced a genuine gap this task introduced --
      `scripts/tests/test-task-lookup-lib.sh` was on disk but not declared in the core
      extension's `manifest.json` `provides.scripts`, failing the doc-lint check inside
      `deploy-headless.sh`'s own fast-gate battery; repaired via `bash
      agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write`. The same run's
      `verify-touched.sh` pass separately surfaced that the new suite file was missing its
      executable bit in the SOURCE STORE (`-rw-r--r--` instead of `-rwxr-xr-x`, causing a `[SKIP]
      not executable` in the deployed run); repaired via `chmod +x`. Both fixes landed before the
      second, clean redeploy; `diff -q` confirms every one of this task's 8 touched files is
      byte-identical between the source store and the deployed tree.)*
- [x] Confirm by grep that no second copy of the archive-normalization rule was introduced:
      `grep -rn 'specs/archive/' agent-system/extensions --include='*.sh' | grep -v 'scripts/lib/task-lookup-lib.sh'`,
      then state for each hit why it is not a re-implementation of the precedence rule. Record the
      hit count and the verdict. *(completed: 160 hits. A second, targeted search for the actual
      precedence SHAPE -- an `-d "active"` existence test followed by an `elif -d "...archive..."`
      existence test, the pattern `task_lookup_dir` implements -- returns ZERO hits anywhere
      outside `task-lookup-lib.sh`, confirming no second copy exists. The 160 broader hits fall
      into five non-reimplementing categories: (1) prose/comments naming `specs/archive/` paths;
      (2) reads/writes of the sibling `specs/archive/state.json` FILE -- a wholly different,
      pre-existing archive-awareness mechanism (`task_lookup_archived_projects_json`'s own
      concern), never a directory-existence precedence decision; (3) this task's own new files
      (comments in the two composers, and fixture construction in the three new/extended test
      suites, all of which CALL `task_lookup_resolve_text`/build throwaway fixture directories to
      exercise it, never reimplement its logic); (4) the deprecated archival scripts
      (`archive-task.sh`, `vault-operation.sh`, `orphan-detection.sh`) that physically MOVE a
      directory during archival -- the origin of the active/archive split, not a consumer
      resolving a citation against it; (5) `task-lock.sh`/`check-working-tree-residue.sh` scanning
      BOTH trees at a fixed depth for staleness/lock-reaping, an unrelated operational concern.
      Verdict: no second copy.)*
- [x] `bash .claude/scripts/lint/lint-task-lookup-adoption.sh` exits 0. Note in the record that
      this lint targets the full-record `jq` lookup shape, not the directory precedence rule, so
      the grep above is the actual confirmation the VERIFY section asks for — the lint alone does
      not discharge it. *(completed: exits 0, 483 files checked, 313 candidate lines scanned, 313
      exempted, 0 violations)*
- [x] Confirm no file this task wrote under `agent-system/**` carries a task-number reference or
      record-versioning language. *(completed: `check-task-references.sh` run individually against
      each of this task's 6 script files -- 0 occurrences each. `check-record-versioning.sh` run
      against the same 6 files -- 0 BLOCKING in every file; the two composer files and one test
      file carry pre-existing ADVISORY findings (7, 1, and 4 respectively) at line numbers well
      outside this task's own edits, confirmed by inspection, not introduced here.)*
- [x] Run the scoped touched-path check over every path this task touched, then defer the
      complete gate set to the orchestration close. *(completed: see Verification below)*

**Timing**: 0.5 hours

**Depends on**: 2, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; it hand-authors no file

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` exits 0. *(observed: exit 3 (`landed_verify_red`) on
  a tree that otherwise deploys cleanly -- `diff -q` confirms all 8 of this task's touched files
  are byte-identical between the source store and the deployed tree, so the DEPLOY itself landed
  correctly. The nonzero exit traces to exactly 2 of `deploy-headless.sh`'s internal 41-check
  fast-gate battery, BOTH confirmed unrelated to this task's edits before accepting them: (1) the
  task-reference lint flags a stray root-level `.return-meta.json` (not under `specs/`, not
  written by this task -- a different dispatch's own artifact, left where this task found it;
  see the Issue Log); (2) the dead-command-recommendation lint reports 99 violations across 30
  files, none of which is any of this task's 8 touched files (confirmed by grep against the
  violation list). Two real defects WERE found and fixed by this same task during this phase --
  see the corresponding Tasks entry above -- and both are reflected in the deployed tree now.
  `deploy-headless.sh`'s internal fast-gate battery is itself part of the "complete gate set"
  this phase's own Batch Gate Deferral directive defers to the once-per-invocation orchestration
  close; a nonzero exit here, for reasons demonstrated unrelated to this task's own files, is
  exactly the cross-task noise that deferral exists to keep off this phase's own critical path.)*
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/task-lookup-lib.sh agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh agent-system/extensions/core/scripts/tests/suite-classification.data agent-system/extensions/core/scripts/tests/suite-cost-hints.txt`
  is read per-check against the baseline block above, not by its exit code. This run's selection
  is baseline 1's 42-suite set UNION baseline 2's 11-suite set plus the new
  `test-task-lookup-lib.sh`, so the only permitted failures are baseline 2's three
  (`test-verify-deploy-context-budget.sh`, `test-gate-slow-bucket-split.sh`,
  `test-lint-unit-integration-boundary.sh`), each failing the same case it fails at commit
  `36a7b718a`. `verify-touched.sh` does not pass `--fail-on-new`, so its exit code will be 1 on
  those three alone; a fourth failing suite is this task's own regression. *(observed: exactly
  those three failed, each confirmed failing the SAME case named in the baseline --
  `test-gate-slow-bucket-split.sh` case(a) "slow+nonslow union (10) != real discovered total
  (0)"; `test-lint-unit-integration-boundary.sh`'s live-corpus case, now 5 violations across 215
  discovered (was 214; the +1 is this task's own new deployed suite, the violation COUNT and SET
  are unchanged, and `test-task-lookup-lib.sh` is not among them); `test-verify-deploy-context-budget.sh`'s
  known baseline fixture failure. 51 passed, 0 skipped (an earlier run reported 1 skipped --
  `test-task-lookup-lib.sh` itself, the executable-bit defect fixed in the Tasks entry above --
  re-run clean after the fix). No fourth failing suite; no regression.)*
- Under `/orchestrate`, the COMPLETE gate set is explicitly DEFERRED to the once-per-invocation
  orchestration close (`context/contracts/batch-gate-stage.md`); this phase does not invoke the
  full battery itself. On a standalone, non-orchestrated run with no such close, this phase runs
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- The no-second-copy grep's hit count and per-hit verdict are recorded in the phase's commit
  message or the task summary.

---

## Testing & Validation

- [ ] VERIFY fixture (a): an archived task's literal `specs/{NNN}_{SLUG}/reports/...` path
      resolves to its `specs/archive/...` location.
- [ ] VERIFY fixture (b): an active task's path resolves unchanged.
- [ ] VERIFY fixture (c): an unresolvable path is reported unresolved rather than passed through.
- [ ] VERIFY fixture (d): a path whose trailing segments exist under neither location is still
      reported unresolved, never silently half-resolved.
- [ ] Plan-added fixtures (e), (f), (g): a cross-repo absolute citation is left verbatim; a match
      under this repo's own absolute prefix keeps that prefix; multi-match and already-marked
      text behave.
- [ ] End-to-end: a composed dispatch file carries the archive-resolved path, the marker for a
      miss, and an unchanged active citation, in both composers.
- [ ] Negative control: `description_fingerprint` unchanged for a description carrying an
      archived citation.
- [ ] No second copy of the archive-normalization rule, confirmed by grep with a recorded hit
      count and per-hit verdict.
- [ ] `task_lookup_dir`'s signature and precedence unchanged.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh` — two new functions
- `agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` — new unit suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data`,
  `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` — one row each
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`,
  `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` — wired composers
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`,
  `agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh` — new
  assertion groups
- Regenerated `.claude/` deploy tree (mechanical, gitignored, never hand-authored)
- `specs/565_resolve_archived_priorart_paths_when_composing_dis/summaries/01_*-summary.md`

## Rollback/Contingency

Every phase is a separate commit, so `git revert` of a single phase's commit undoes it in
isolation. The composer edits are additive at their emission points only — reverting the `source`
line and the resolved-variable computations restores byte-identical composition, since the raw
`$description` remains the input to every other consumer. The library's two new functions have no
caller until Phase 3, so Phases 1 and 2 are inert on their own and safe to leave landed if the
wiring is reverted. If a phase's working tree must be discarded, take a checkpoint first:
`bash .claude/scripts/git-snapshot.sh 565 --no-revert` for an ordinary defensive checkpoint, or
the default reverting form only for a genuine rollback. Any revert of a source-store file must be
followed by `bash .claude/scripts/deploy-headless.sh` so the deployed mirror does not keep the
reverted code.
