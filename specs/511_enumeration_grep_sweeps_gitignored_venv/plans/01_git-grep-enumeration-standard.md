# Implementation Plan: Task #511

- **Task**: 511 - Require git grep, not plain grep, for scope-hypothesis counts
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/511_enumeration_grep_sweeps_gitignored_venv/reports/01_git-grep-enumeration-standard.md
- **Artifacts**: plans/01_git-grep-enumeration-standard.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: b3ab2d2b4b9c6aafbefc99a16b55c03051bff6ac
- **Integration Branch**: master (checked-out branch; no `integration_branch` is declared in `specs/state.json`)

## Overview

Establish, in one authoritative place, that a count or file set measured for a scope hypothesis,
an audit-result table, or a verification criterion is enumerated against the *repository*, not
against the literal filesystem — and fix the shipped census tool, which commits the exact defect
its own documentation is about to warn callers against. The rule lands as a fourth named bug
class in `context/standards/census-methodology.md`, which already claims the "any repo-wide count
in this agent system" territory and already ships the three-bug-class / "Addressed by" shape this
one slots into. Two one-line pointers then connect the two artifact-format documents that govern
how a count is *asserted* (`plan-format.md`'s Scope Hypothesis field, `report-format.md`'s
Carried-Figure Discipline) to the document that governs how one is *derived*.

The order is deliberate: the tool fix lands first, so the documentation describes a shipped
escape hatch and a shipped record field by their real names rather than promising them.

### Research Integration

Five findings from the research report drive this plan's shape and are not re-litigated here:

- **The authoritative home exists and is silent on this class.** `census-methodology.md` opens by
  claiming any count "derived by scanning the tree" and names exactly three bug classes. A plain
  filesystem walk sweeping in content outside version control is a distinct fourth, not an
  instance of any of the three. Re-derived at plan time: the file is 201 lines, its heading reads
  `## The Three Bug Classes`, and its opening paragraph reads "one of three specific, recurring
  ways" — both need the count corrected, not merely a new subsection appended.
- **Discoverability from the testing standard is already wired.**
  `shell-script-testing.md:1563` already points at `census-methodology.md` by name. Confirmed
  live at plan time. Authoring the rule there satisfies the task description's "discoverable from
  the testing standard" requirement at zero additional edit, and no edit to
  `shell-script-testing.md` is in this plan's scope.
- **The two format documents have no path to the rule.** Re-derived at plan time:
  `plan-format.md`'s `### Counts-are-hypotheses obligation` (line 698) and `report-format.md`'s
  `## Carried-Figure Discipline` (line 87, with its "Enumeration completeness" subsection at line
  252) reference `census-methodology.md` nowhere. These are the "scope hypothesis" and
  "verification criterion" contexts the task description names.
- **`git ls-files` is already this codebase's sanctioned answer.**
  `task-reference-exemptions.md` and `record-version-exemptions.md` both record their lint's
  `git ls-files` enumeration as the reason gitignored/vendored paths are "excluded by
  construction". The rule generalizes an accepted precedent rather than inventing a convention.
- **The shipped tool has the live instance.** `cmd_occurrences()`'s directory branch resolves
  files through `find "$path" -type f -name "$file_glob"` (census-count.sh:184), with no
  gitignore awareness. Re-derived at plan time via `git grep`: no caller anywhere in the tracked
  corpus passes a directory `--path` — every occurrence outside `specs/**` is either
  `census-methodology.md`'s worked examples (all file paths), the script's own usage text and
  `produced_cmd` string, or a fixture in `test-census-count.sh` (all seven fixture invocations
  use a file `--path`). The directory branch has no existing coverage and no existing caller, so
  the fix cannot regress one.

Two research recommendations are adopted with a stated amendment:

- **Adopted verbatim**: the rule's home, its "Bug class 4 / Addressed by" shape, the two pointer
  additions, and the requirement to correct the document's own "three" prose in the same change.
- **Amended**: the research recommends `git ls-files -- "$path"` (tracked files only) and then
  records, as a risk, that this silently misses a file that is new and not yet `git add`ed. That
  risk is avoidable rather than acceptable: `git ls-files --cached --others --exclude-standard`
  enumerates tracked *and* untracked-but-not-ignored files while still excluding everything
  `.gitignore` covers. It is a strict improvement — it closes the research's own third risk
  entirely instead of documenting it — and it is what Phase 1 implements. Measured at plan time
  over the originating incident's own corpus: `find agent-system/extensions/literature -type f
  -name '*.py'` yields 1483 files; the `--cached --others --exclude-standard` enumeration over
  the same path yields 7, the 1476-file difference being the extension's gitignored
  `scripts/literature-pyenv/venv/`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context and `roadmap_flag` is not
set, so no roadmap file was read and no roadmap phases are added.

### Recorded Baselines (measured at plan time, against the starting commit above)

Four gates whose scope exceeds any single phase's edit scope, measured once here so each phase
compares against a number this plan committed to rather than one discovered mid-phase:

| Gate / check | Baseline at `b3ab2d2b4` | Consequence for criteria |
|---|---|---|
| `bash .claude/scripts/generate-context-line-counts.sh --check` | **GREEN** — 604 entries, 604 exact, 0 mismatch, 0 null | Absolute criterion ("exits 0, 0 mismatches") is correct and used |
| `bash .claude/scripts/tests/run-all.sh --only <the 19 suites this task's paths select>` | **GREEN** — 19 passed, 0 failed (0 expected, 0 NEW) | Absolute criterion ("exits 0, every suite PASS") is correct and used |
| `bash .claude/scripts/check-extension-docs.sh --quiet` (verify-deploy gate 3) | **RED — exactly 1 FAIL finding**: `core: deployed script content drift (deployed != extension source): scripts/tests/test-milestone-maturity-lib.sh` | Baseline-relative only: "no NEW finding beyond the recorded one". Rule R (`line_count`) is separately green within it, so the Rule R sub-check is asserted absolutely |
| `bash .claude/scripts/verify-deploy.sh --only-gate 5 <repo_root>` (deployed-vs-source content-hash equality) | **RED — exactly 1 finding**: `core: Content differs from source: scripts/tests/test-milestone-maturity-lib.sh` | Baseline-relative, and additionally deferred by name to Phase 4 per the pre-redeploy drift-gate rule |

Both RED baselines are the same single pre-existing deployed-vs-source drift on a file outside
this task's scope — it is concurrent sibling task 765's declared territory, not this task's
regression, and not this task's to repair. A redeploy clears it incidentally; a sibling edit
landing mid-run can re-dirty it. Neither outcome is this task's finding.

## Goals & Non-Goals

**Goals**:

- One authoritative, named statement that an enumeration backing a scope hypothesis, an
  audit-result table, or a verification criterion is derived from the repository (`git grep` /
  `git ls-files`), or from an explicitly declared prune of gitignored and vendored paths.
- That statement is discoverable from the testing standard, from the plan format's Scope
  Hypothesis field, and from the report format's Carried-Figure Discipline.
- `census-count.sh occurrences --path <dir>` no longer walks gitignored content by default, and
  carries a loud, documented escape hatch for the case where gitignored content *is* the subject.
- The tool's record block states which walk produced the count, so the method is recorded rather
  than inferred — satisfying the document's own "record the exact command" rule for the one
  parameter that previously had no visible value.

**Non-Goals**:

- No change to `shell-script-testing.md` — its pointer to `census-methodology.md` already exists
  and already carries the discoverability requirement.
- No change to `cmd_membership()`. Its `--tree-cmd`/`--declared-cmd` are caller-supplied shell
  commands, so the new rule governs how a caller writes them; there is no tool-side logic to fix.
- No repo-wide sweep to find and correct existing plain-`grep` enumerations in past artifacts.
  This task establishes the standard forward; retrofitting closed artifacts is not in scope.
- No mechanical enforcement of the new rule (a lint that detects a plain `grep -r` in a plan's
  Scope Hypothesis text). Whether a filesystem walk is deliberate is a semantic judgment, the
  same reason `plan-format.md` records for its own advisory-only obligations.
- No repair of the pre-existing `test-milestone-maturity-lib.sh` deployed-vs-source drift
  recorded in the baseline table above; it is a concurrent sibling's file.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `index-entries.json` is a shared coupled surface: concurrent sibling task 765 edits two core context docs and must update the same file, but does not declare it in its `file_scope` | H | H | Every `line_count` regeneration in this plan uses the narrowed `generate-context-line-counts.sh --write --only <paths>` form, never the corpus-wide `--write`, so this task cannot sweep a sibling's drift into its own commit. Re-read the file immediately before each edit per the territory contract |
| The deployed `test-census-count.sh` copies the *deployed* `census-count.sh`, so Phase 1's new fixtures would exercise the old tool if run from `.claude/` before Phase 4 redeploys | H | H | Phase 1 declares an explicit true-read mechanism: it runs the **source-store** suite runner directly (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-census-count.sh`), verified at plan time to pass and to exercise the source-store tool |
| The suite's fixtures are built under `mktemp -d`, which is outside any git working tree — so a naive fixture would silently exercise the `find` fallback and assert nothing about the git-aware walk | H | M | The new fixture `git init`s a throwaway repository inside the workdir with its own `.gitignore`, following the 34 suites in this corpus that already use that idiom. The fixture asserts both the git-aware count and the wrong `find` count on the SAME fixture, per this suite's own anti-vacuous-test guard |
| Switching the default walk changes behavior for a caller who wants plain-filesystem semantics, or who runs outside a git working tree | M | L | `--walk auto` (default) falls back to `find` outside a work tree; `--walk find` is the explicit opt-out; `--walk git` refuses loudly rather than falling back silently. The `find` code path is preserved, not removed |
| Appending Bug class 4 while leaving the `## The Three Bug Classes` heading and the "one of three specific, recurring ways" opening prose unchanged leaves the document internally inconsistent | M | M | Phase 2's task list names both sites explicitly and its verification greps for a residual `[Tt]hree [Bb]ug [Cc]lass` / "three specific" occurrence |
| A new `walk_mode:` field in the record block breaks a consumer parsing the block positionally | L | L | Re-derived at plan time: the only parser is `test-census-count.sh`'s `get_field`, which extracts by field name, and `cross-check`'s own last-integer-token reading, which is unaffected by a non-numeric trailing field. The new field is appended, not inserted mid-block |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: the
documentation describes the shipped tool (2 after 1), the pointers cite the section the
documentation creates (3 after 2), and the redeploy observes all three.

---

### Phase 1: Make `occurrences --path <dir>` enumerate the repository, not the filesystem [COMPLETED]

**Goal**: The reference tool stops committing the bug class the next phase documents, and its
record block states which walk produced the number.

**Tasks**:

- [x] Add a `--walk auto|git|find` option to `cmd_occurrences()`, defaulting to `auto`. Reject any
      other value with the same `exit 64` shape the existing `--comment-style` validation uses.
      *(completed)*
- [x] In the `[[ -d "$path" ]]` branch, resolve the walk mode before enumerating: under `auto`,
      use the git-aware walk when `git -C "$path" rev-parse --is-inside-work-tree` succeeds and
      fall back to `find` otherwise; under `git`, refuse with a named error rather than falling
      back silently; under `find`, take the existing branch unchanged. *(completed)*
- [x] Implement the git-aware walk as
      `git -C "$path" ls-files -z --cached --others --exclude-standard`, prefixing each returned
      relative path with `$path/`. Use `--cached --others --exclude-standard` (not bare
      `ls-files`) so an untracked-but-not-ignored new file is still counted while everything
      `.gitignore` covers is excluded — the amendment recorded in Research Integration above.
      *(completed)*
- [x] Apply `--file-glob` to the git-aware walk by basename, matching `find -name` semantics, so
      the two walks differ only in which files exist to them and not in how the glob is read.
      Keep the output NUL-delimited and `sort -z`-stable, as the `find` branch already is.
      *(completed)*
- [x] Emit a `walk_mode:` line in the `occurrences` record block (appended after the existing
      fields, never inserted among them) and add `--walk <mode>` to the `produced_cmd` string, so
      the published command reproduces the count exactly. *(completed)*
- [x] Update the script's own header `Usage:` block and the `occurrences:` option list to document
      `--walk`, naming the gitignored-content-is-the-subject case as what `find` is for.
      *(completed)*
- [x] Add a new fixture group to `scripts/tests/test-census-count.sh` for the fourth bug class.
      Build a throwaway repository inside the suite's `mktemp -d` workdir (`git init`, a
      `.gitignore` naming a `vendored/` directory, one tracked matching file, one untracked
      not-ignored matching file, several matching files inside the ignored directory). Assert,
      on that one fixture: the `find` walk's `files_scanned` is the inflated number, the default
      `auto` walk's is the correct smaller number, and the two `naive_count` values differ
      accordingly — both numbers on the same fixture, per this suite's own anti-vacuous-test
      guard. *(completed)*
- [x] Add two further cases to the same group: `--walk git` outside a work tree refuses loudly
      with a non-zero exit rather than falling back; and the `auto` walk outside a work tree
      produces the same result as `--walk find`, pinning the fallback. *(completed)*
- [x] Assert the record block carries `walk_mode:` and that `produced_cmd` contains the `--walk`
      value, extending the existing record-block case rather than duplicating it. *(completed)*
- [x] Grep this phase's own new `+` lines for record-versioning phrasing (`no longer`,
      `previously`, `formerly`, `supersedes`) and for task-number references. *(completed: no
      matches found)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/census-count.sh
agent-system/extensions/core/scripts/tests/test-census-count.sh` — measured once at plan time
over this phase's whole declared path set, `suite_selection_select` returns exactly
`test-census-count.sh`, `test-commit-attribution-lib.sh`, `test-lean-comparator-run.sh`,
`test-lean-sorry-census.sh`, `test-lean-src-roots.sh`, which a `local` check on the two edited
files alone does not reach.

**True-read mechanism (pre-redeploy, declared explicitly)**: the deployed
`.claude/scripts/tests/test-census-count.sh` copies the **deployed** `census-count.sh`, so a
deployed-tree suite run before Phase 4 would exercise the unedited tool against the new
fixtures. This phase therefore invokes the **source store's own edited copy directly** —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-census-count.sh`, whose
suite resolves its subject as `$SCRIPT_DIR/../census-count.sh` and so picks up this phase's edit.
Verified at plan time: that invocation runs and exits 0 against the unedited source store.

**Scope Hypothesis**: Exactly one function (`cmd_occurrences()`) and one enumeration site
(census-count.sh:184) require the change, `cmd_membership()` requires none, and no caller
anywhere in the tracked corpus passes a directory `--path` — so no existing invocation changes
behavior. All three are plan-time measurements, not facts about the moment this phase runs: the
implementer re-confirms with `git grep -n "census-count.sh occurrences" -- . ':!specs'` and
`git grep -n -- '--path' agent-system/extensions/core/scripts/tests/test-census-count.sh`, and
reports any divergence rather than restating these figures. Note also that
`test-census-count.sh` is today OUT of `lint-fixture-dependency-declaration.sh`'s population
(it declares no `require_file` and copies into `$WORKDIR`, not a `.claude/scripts` sandbox root);
keep it that way — do not introduce a sandbox-root `cp` while adding fixtures.

**Files to modify**:

- `agent-system/extensions/core/scripts/census-count.sh` - `--walk` option, git-aware directory
  enumeration with a preserved `find` fallback, `walk_mode:` record field, header/usage text
- `agent-system/extensions/core/scripts/tests/test-census-count.sh` - new bug-class-4 fixture
  group (git-init fixture, inflated-vs-correct counts on one fixture, loud `--walk git` refusal,
  `auto`-outside-a-work-tree fallback) and the extended record-block case

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-census-count.sh` exits
  0 with every case PASS — run against the **source store**, per the declared true-read
  mechanism above, never the deployed copy.
- The five selector-returned suites pass:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-census-count.sh,test-commit-attribution-lib.sh,test-lean-comparator-run.sh,test-lean-sorry-census.sh,test-lean-src-roots.sh`
  exits 0, every suite PASS (absolute criterion, justified by the green suite baseline recorded
  above).
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh --verbose` reports no new
  finding on either edited file.
- The live control case reproduces the fix end to end, run against the source-store copy:
  `bash agent-system/extensions/core/scripts/census-count.sh occurrences --pattern 'json' --path agent-system/extensions/literature --file-glob '*.py' --comment-style hash --walk find`
  reports `files_scanned: 1483` while the same invocation with `--walk auto` reports
  `files_scanned: 7`. Both figures are plan-time measurements of the current tree and are
  hypotheses, not fixed expectations — the implementer reports whatever the two walks actually
  return and confirms only the *direction* (the `find` walk scans the venv, the `auto` walk does
  not) plus that zero `literature-pyenv/venv` path appears under `auto`.
- `walk_mode:` appears in the record block and `--walk` appears in the emitted `command:` line.
- The new prose carries no record-versioning phrasing and no task-number reference.

---

### Phase 2: Author bug class 4 in `census-methodology.md` [COMPLETED]

**Goal**: The rule exists in the one place that already claims this territory, stated in the
document's own established shape, with the document's own count of bug classes corrected in the
same change.

**Tasks**:

- [x] Add `### Bug class 4: a plain recursive grep or find sweeps in gitignored or vendored
      content invisible to the tracked corpus` after bug class 3, following the existing
      two-part shape exactly: a paragraph naming how the count silently comes out wrong, then an
      `**Addressed by**:` paragraph naming the mechanism. *(completed)*
- [x] In the bug-class paragraph, name the three governed contexts from the task description by
      their own field and section names: a `**Scope Hypothesis**:` line
      (`context/formats/plan-format.md`), an audit-result table, and a verification criterion.
      *(completed)*
- [x] In the `**Addressed by**:` paragraph, state the preference as `git grep` for content search
      and `git ls-files` for enumeration (noting `--cached --others --exclude-standard` as the
      form that keeps an untracked new file while still excluding ignored paths), with an
      explicit prune of gitignored and vendored paths as the accepted alternative where neither
      fits; name `census-count.sh occurrences`'s `--walk` option as the shipped mechanism and
      `--walk find` as the deliberate escape hatch; and require that a genuinely intended
      filesystem walk say so explicitly rather than leaving it implicit. *(completed)*
- [x] Name the one legitimate plain-filesystem case so the rule is not read as absolute:
      confirming a provisioned runtime artifact actually exists on disk, as
      `context/patterns/deploy-orphan-detection.md`'s runtime-artifact class already does.
      *(completed)*
- [x] Correct the heading `## The Three Bug Classes` and the opening paragraph's "one of three
      specific, recurring ways" (line 5) to four. Check for any other count statement in the file
      before editing. *(completed: re-grepped after edit, no residual "three" count statement)*
- [x] Extend `## Tool Boundaries` with the `occurrences` walk boundary: what the git-aware walk
      does and does not see (an ignored path is excluded; an untracked new file is included; a
      file outside any git working tree falls back to `find`), and that `walk_mode:` in the
      record block is how a reader tells which walk produced a published count. *(completed)*
- [x] Regenerate `line_count` for the edited context file with the **narrowed** form only:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/standards/census-methodology.md`
      (the `--only` token resolves against the repo root, so the full source-store path is
      required; the deployed script writes to the **source** `index-entries.json`).
      *(completed: 201 -> 234)*
- [x] Grep this phase's own new `+` lines for record-versioning phrasing and task-number
      references. *(completed: no matches found)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/standards/census-methodology.md
agent-system/extensions/core/index-entries.json` — measured once at plan time over this phase's
whole declared path set, the selector returns a MIXED output (the markdown file is unmapped and
contributes the sentinel; the index file maps), so the honest claim names the real suites:
`test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh`, `test-roadmap-command-registration.sh` — none of which a
`local` check on the edited markdown alone reaches.

**Scope Hypothesis**: Exactly two sites in `census-methodology.md` assert the bug-class count
(the `## The Three Bug Classes` heading at line 35 and "one of three specific, recurring ways" at
line 5), and exactly one `index-entries.json` row needs regenerating
(`standards/census-methodology.md`, declared 201 at plan time). Both are plan-time measurements:
the implementer re-confirms with
`git grep -nE '[Tt]hree ([Bb]ug [Cc]lass|specific)' -- agent-system/extensions/core/context/standards/census-methodology.md`
and `jq -r '.entries[] | select(.path=="standards/census-methodology.md") | .line_count'
agent-system/extensions/core/index-entries.json`, and reports any divergence.

**Files to modify**:

- `agent-system/extensions/core/context/standards/census-methodology.md` - bug class 4, the
  corrected heading and opening count, the `## Tool Boundaries` walk entry
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the `line_count`
  row for the edited context file, regenerated in this same phase because
  `check-extension-docs.sh`'s Rule R is a FAIL rule (`INDEX_TRUTH_GATE_MODE` defaults to `hard`),
  not an advisory one

**Verification**:

- The new subsection exists and follows the sibling shape: `grep -n '^### Bug class 4'` matches
  once, and the subsection contains an `**Addressed by**:` paragraph.
- No residual three-bug-class count statement remains:
  `git grep -nE '[Tt]hree ([Bb]ug [Cc]lass|specific)' -- agent-system/extensions/core/context/standards/census-methodology.md`
  returns nothing.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with 0 mismatches
  (absolute criterion, justified by the green baseline recorded above). If it reports a mismatch
  on a path this task never edited, that is a concurrent sibling's drift: report it and leave it
  alone rather than widening the `--write` call.
- The eight selector-returned suites pass:
  `bash .claude/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
  exits 0, every suite PASS (absolute criterion, justified by the green suite baseline above).
- `bash .claude/scripts/check-extension-docs.sh --quiet` reports **no NEW finding beyond the one
  recorded baseline finding** (`core: deployed script content drift ...
  test-milestone-maturity-lib.sh`) — baseline-relative, not an absolute exit 0, because this gate
  is RED at the starting commit. Within it, Rule R (`line_count` accuracy) must be clean
  absolutely: no `Rule R:` line may appear in the output.
- **Deferred by name to Phase 4**: deployed-vs-source content drift for this phase's committed
  source-store edit (verify-deploy gate 5) is not dischargeable here and is not asserted here.
- The new prose carries no record-versioning phrasing and no task-number reference.

---

### Phase 3: Point the two artifact-format documents at the rule [COMPLETED]

**Goal**: An author writing a Scope Hypothesis, or asserting an enumeration in a report, can
reach the derivation rule from where they already are.

**Tasks**:

- [x] Add one cross-reference to `context/formats/plan-format.md`'s
      `### Counts-are-hypotheses obligation` section: a Scope Hypothesis's confirmation command
      is itself an enumeration, and how to derive one correctly is governed by
      `context/standards/census-methodology.md`'s bug class 4. State it as a pointer, never a
      restatement — the anti-duplication posture that section's own neighbours already follow.
      *(completed)*
- [x] Add one cross-reference to `context/formats/report-format.md`'s
      `## Carried-Figure Discipline`, adjacent to its "Enumeration completeness" subsection,
      naming bug class 4 as the sibling failure: that subsection governs *under*-counting from a
      missed site, while bug class 4 governs *over*-counting from content outside the tracked
      corpus. Again a pointer, not a restatement. *(completed)*
- [x] Check each insertion against the surrounding section's own voice and reference style before
      writing, so neither reads as bolted on. *(completed)*
- [x] Regenerate `line_count` for both edited context files with the **narrowed** form only:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/formats/plan-format.md,agent-system/extensions/core/context/formats/report-format.md`.
      *(completed)*
- [x] Grep this phase's own new `+` lines for record-versioning phrasing and task-number
      references. *(completed: no matches found)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/formats/plan-format.md
agent-system/extensions/core/context/formats/report-format.md
agent-system/extensions/core/index-entries.json` — measured once at plan time over this phase's
whole declared path set, the selector returns 14 real suites with no sentinel —
`test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-lean-challenge-snapshot.sh`, `test-manifest-scripts-sync.sh`,
`test-orchestrate-build-dispatch.sh`, `test-phase-heading-patterns.sh`,
`test-plan-file-scope-harvest.sh`, `test-resume-scan-nonconformance.sh`,
`test-roadmap-command-registration.sh`, `test-validate-artifact.sh` — several of which consume
these two format documents as corpus, and none of which a `local` check on the edited markdown
alone reaches.

**Scope Hypothesis**: Exactly one insertion per document, two documents, and exactly two
`index-entries.json` rows need regenerating (`formats/plan-format.md` at 1536 and
`formats/report-format.md` at 424, both declared at plan time). Neither document references
`census-methodology.md` today. All of these are plan-time measurements: the implementer
re-confirms with
`git grep -c census-methodology -- agent-system/extensions/core/context/formats/`
(expected 0 before the edit) and the matching `jq` read of both `line_count` rows, and reports
any divergence.

**Files to modify**:

- `agent-system/extensions/core/context/formats/plan-format.md` - one cross-reference in
  `### Counts-are-hypotheses obligation`
- `agent-system/extensions/core/context/formats/report-format.md` - one cross-reference in
  `## Carried-Figure Discipline`, beside "Enumeration completeness"
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the `line_count`
  rows for both edited context files, regenerated in this same phase for the same Rule R reason
  as Phase 2

**Verification**:

- Both pointers exist and resolve:
  `git grep -c census-methodology -- agent-system/extensions/core/context/formats/` returns 2,
  one per file, and the named target section (`### Bug class 4 ...`) exists in
  `census-methodology.md`.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with 0 mismatches
  (absolute criterion, green baseline).
- The 14 selector-returned suites pass:
  `bash .claude/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-snapshot.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-phase-heading-patterns.sh,test-plan-file-scope-harvest.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-validate-artifact.sh`
  exits 0, every suite PASS (absolute criterion, green suite baseline).
- `bash .claude/scripts/check-extension-docs.sh --quiet` reports no NEW finding beyond the one
  recorded baseline finding; no `Rule R:` line appears.
- **Deferred by name to Phase 4**: deployed-vs-source content drift for this phase's committed
  source-store edits (verify-deploy gate 5) is not asserted here.
- The new prose carries no record-versioning phrasing and no task-number reference.

---

### Phase 4: Redeploy and verify [COMPLETED]

**Goal**: The deployed tree matches the source store, and the whole change set is verified
against the gates that cover it.

**Tasks**:

- [x] Redeploy the source store into the working tree:
      `timeout 540 bash .claude/scripts/deploy-headless.sh` — invoked with the Bash tool's
      `timeout` parameter raised to 600000, not its 120000 default, per the bounded-wait idiom in
      `context/patterns/external-process-wait.md` Rule 1. The deployed tree is already stale for
      `core` at the starting commit, independently of this task's edits, so this redeploy is
      owed regardless. *(completed: RESULT=landed_verify_red -- landed, 1 unrelated pre-existing
      FAIL on Gate 20 eager-load budget, confirmed out of this task's scope; see deviations)*
- [x] Run the scoped touched-path check over this task's own declared file set. Derive the suite
      list by calling `suite_selection_select` **once** over the whole union of this plan's
      `Files to modify` paths — never once per path with the results composed by hand — and run
      exactly what it returns. The plan-time measurement of that union returns a MIXED output
      (the sentinel from `census-methodology.md`, which maps to no suite, alongside 19 real suite
      basenames — the same 19 the baseline table above records as green), so the honest discharge
      is those 19 suites; re-derive rather than restating them if the selection map has changed by
      the time this phase runs. *(completed via `verify-touched.sh --task-dir ...`: the 19
      mapped suites matched the prediction exactly and passed cleanly; the sentinel triggered the
      OWED free-cost-class fallback, which passed cleanly under serial execution -- see
      deviations for the flaky-under-parallel-load finding)*
- [x] Re-run the source-store control case from Phase 1 against the now-**deployed** tool
      (`bash .claude/scripts/census-count.sh occurrences ... --walk find` versus `--walk auto`)
      and confirm the deployed copy behaves as the source-store copy did — this is the first
      point in the plan where a deployed-tree read of `census-count.sh` is a true read.
      *(completed: deployed copy reproduces files_scanned 1483 (find) vs 7 (auto), identical to
      the source-store copy)*
- [x] Run `bash .claude/scripts/check-extension-docs.sh --quiet` (verify-deploy gate 3), which
      covers Rule R source `line_count` accuracy as a FAIL rule. *(completed: PASS: all
      extensions OK -- the redeploy cleared both the pre-existing baseline finding and this
      task's own deferred drift findings)*
- [x] Discharge the drift gate deferred by name from Phases 2 and 3:
      `bash .claude/scripts/verify-deploy.sh --only-gate 5 <repo_root>`, run from the repository
      root (a source-store directory cannot be the `TARGET`; gate0 exits 2 before gate selection
      is consulted). *(completed: PASS -- 1 check(s), 0 failure(s))*
- [x] Defer the complete gate battery to the orchestration close. Under `/orchestrate` this
      phase's own obligation is the scoped touched-path check above **plus** this explicit
      deferral; it must not stand in for the full set, which is owed once per orchestration
      invocation at the batch gate stage and is never forgiven. *(completed: no unscoped
      `verify-deploy.sh` or full `run-all.sh` sweep was run independently in this dispatch)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: The selector returns a mixed output over this task's touched-path union —
the `__FULL_SWEEP__` sentinel contributed by `census-methodology.md` alongside 19 real suite
basenames — so the expected discharge is those 19 suites, not a full corpus sweep and not a
sentinel-only claim. Measured at plan time, not a fact about the moment this phase runs: the
implementer re-derives the set with one `suite_selection_select` call over the whole declared
path union and runs whatever it returns, reporting any divergence.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed `.claude/**` tree; the reserved sentinel declares that whole-tree claim so a
  concurrently scheduled task that would also regenerate the tree is serialized against this one
- `agent-system/extensions/core/index-entries.json` - only if the post-deploy
  `generate-context-line-counts.sh --check` reports residual drift that Phases 2 and 3 did not
  already repair; expected to need no edit

**Verification**:

- `deploy-headless.sh` reports a successful `RESULT=`; the redeploy is a precondition for every
  check below, because all three of the suite run, the doc-lint and the drift gate read from the
  deployed tree.
- The suite run derived from the single `suite_selection_select` call over the declared path
  union exits 0 with every suite PASS. A selected-subset pass is explicitly **not** evidence
  about the unselected corpus; that is what the deferral below is for.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 with 0 mismatches
  (absolute criterion, green baseline).
- `bash .claude/scripts/check-extension-docs.sh --quiet`: no NEW finding beyond the one recorded
  baseline finding, and no `Rule R:` line at all. The redeploy is expected to clear that baseline
  finding incidentally; if it reappears, confirm against `git log` whether the cause is a
  concurrent sibling's edit to `test-milestone-maturity-lib.sh` before treating it as this task's
  regression.
- `bash .claude/scripts/verify-deploy.sh --only-gate 5 <repo_root>`: no finding naming any path in
  this task's own `Files to modify` set. The baseline's single
  `test-milestone-maturity-lib.sh` finding is held at baseline, for the same sibling-territory
  reason.
- The deployed `census-count.sh` reproduces the Phase 1 control case: the two walks disagree in
  the documented direction, and no `literature-pyenv/venv` path appears under `--walk auto`.
- **Deferred by name to the orchestration close**: the complete gate battery
  (`verify-deploy.sh` across all gates, and `run-all.sh` over the full suite corpus) is
  discharged once at the batch gate stage, not re-invoked independently as this phase's own
  criterion.

---

## Testing & Validation

- [x] The fourth bug class is covered by a fixture that would fail against the unfixed tool: the
      same fixture asserts both the inflated `find` count and the correct git-aware count, so a
      fixture both walks would get right never counts as coverage. *(completed)*
- [x] The `find` fallback is pinned, not merely preserved: a case asserts that `auto` outside a
      git working tree matches `--walk find` exactly. *(completed)*
- [x] The loud-refusal path is pinned: `--walk git` outside a work tree exits non-zero with a
      named error, never silently falling back. *(completed)*
- [x] The record block's new `walk_mode:` field and the `--walk` value in `produced_cmd` are
      asserted, so a published count carries the method that produced it. *(completed)*
- [x] Every existing fixture in `test-census-count.sh` still passes unchanged — all seven use a
      file `--path` and so never reach the directory branch this task edits. *(completed:
      13 passed, 0 failed overall)*
- [x] `census-methodology.md` is internally consistent after the edit: four bug classes, four
      named in the heading and opening prose, each with an `**Addressed by**:` paragraph.
      *(completed: 4 `### Bug class` headings, 4 `**Addressed by**:` paragraphs)*
- [x] Both new cross-references resolve to a section that exists, checked by grep rather than by
      reading. *(completed)*
- [x] `index-entries.json` `line_count` is exact for all three edited context files, and no row
      outside this task's own edits was rewritten. *(completed: confirmed via `git show` on both
      commits -- exactly the 3 expected rows changed)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/census-count.sh` — `--walk auto|git|find`, git-aware
  directory enumeration, `walk_mode:` record field
- `agent-system/extensions/core/scripts/tests/test-census-count.sh` — bug-class-4 fixture group
- `agent-system/extensions/core/context/standards/census-methodology.md` — bug class 4, corrected
  bug-class count, extended `## Tool Boundaries`
- `agent-system/extensions/core/context/formats/plan-format.md` — one cross-reference
- `agent-system/extensions/core/context/formats/report-format.md` — one cross-reference
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` rows for the three
  edited context files
- Regenerated deployed `.claude/**` tree (Phase 4)
- `specs/511_enumeration_grep_sweeps_gitignored_venv/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Every phase is independently revertable and none performs a destructive or irreversible
operation. The `find` code path is preserved rather than replaced, so reverting Phase 1 restores
the prior enumeration exactly; `--walk find` additionally gives a caller the old behavior without
any revert at all.

- **Phase 1 fails** (the git-aware walk misbehaves, or a fixture cannot be made to discriminate):
  revert the two files and record the finding. Phases 2-3 are still deliverable on their own —
  the documentation rule stands without the tool fix, with the `--walk` references dropped and
  the live instance recorded as a known defect instead. State that honestly rather than
  documenting a mechanism that does not ship.
- **Phase 2 or 3 fails**: revert the edited markdown and re-run
  `generate-context-line-counts.sh --write --only <the reverted paths>` to restore the matching
  `line_count` rows, so Rule R returns to its green baseline.
- **Phase 4's redeploy fails**: the source store is unchanged by a failed deploy and the working
  tree's `.claude/**` is a disposable artifact, so re-run the deploy. Do **not** hand-patch any
  file under `.claude/**` to converge the tree — that masks the divergence the gate exists to
  report.
- **A concurrent sibling's edit collides on `index-entries.json`**: re-read the file, keep only
  this task's own rows, and re-run the narrowed `--write --only` form. Never resolve a collision
  with the corpus-wide `--write`.
- If a rollback requires discarding uncommitted work, take a non-reverting checkpoint first
  (`bash .claude/scripts/git-snapshot.sh 511 --no-revert`); the reverting default form is barred
  here, because this tree is shared with three concurrently dispatched sibling tasks.
