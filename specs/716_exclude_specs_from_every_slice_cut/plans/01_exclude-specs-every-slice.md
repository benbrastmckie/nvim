# Implementation Plan: Task #716

- **Task**: 716 - Exclude specs/ from every slice cut
- **Status**: [IMPLEMENTING]
- **Effort**: 4.75 hours
- **Dependencies**: 710 (partition slices from milestones), 711 (`next` / `build --only`) — both landed
- **Research Inputs**: specs/716_exclude_specs_from_every_slice_cut/reports/01_specs-exclusion-not-landing.md
- **Artifacts**: plans/01_exclude-specs-every-slice.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`specs/` is excluded from every slice by two complementary changes to `slice-series.sh`, neither
of which touches how a slice's commit is built: a **standing holdback** so a `specs/**` path in
the difference is classified as not-landing whether or not a series document declares it, and a
**degrade** so a declared `not_landing` glob matching zero difference paths prints a reported
no-op instead of refusing the whole document. The first makes "excluded from every slice"
structural rather than dependent on an operator remembering to declare it; the second makes the
declaration safe under both the tracked and the untracked `specs/` posture, and under the
transition between them. `commands/slice.md` is then updated to stop enumerating `specs/**` into
its defect list and to describe both new printed lines. No `.gitignore` change is required — see
Decisions.

### Research Integration

The research report is adopted on five of its six recommendations and departs deliberately from
one. Adopted: degrade-with-a-printed-note rather than silent suppression (rec. 2); no change to
slice-glob `glob_empty` semantics (rec. 3); do not flip this repository's `.gitignore`
pre-emptively (rec. 4); extend `test-slice-series.sh` using its existing scratch-repo harness
(rec. 5); document the new behavior in `commands/slice.md`'s STEP 4 refusal list (rec. 6).

**The departure, and why.** Recommendation 1 proposed gating the degrade on
`specs-ignore-lib.sh`'s `path_is_gitignored` — degrade only when the zero-hit glob names a
*gitignored* path, refuse otherwise. That gate is insufficient for this requirement on two
independent counts, both verified live at plan time:

1. **The interim state is "untracked", which is not the same as "gitignored".** This repository
   has `specs/` fully tracked (`git ls-files specs/ | wc -l` = 12406) and NOT ignored
   (`git check-ignore -v -- specs 'specs/**'` → rc 1, no output); `grep -n specs .gitignore`
   shows only narrow members (`/specs/tmp/`, literature artifacts, lock classes), no blanket
   `/specs/` block. A `specs/` tree the owner keeps out of the index by simply never
   `git add`-ing it is absent from the difference while `path_is_gitignored` reports *not
   ignored* — so the gate would leave the refusal firing in exactly the interim state it was
   meant to clear.
2. **A zero-hit is also reachable under the target state.** With `specs/` tracked but unchanged
   between target and work ref, a declared `specs/**` entry legitimately matches zero difference
   paths, and a gitignore-keyed gate refuses there too.

The departure is therefore to make the degrade unconditional **for `not_landing`-kind globs
only**, on the structural ground that `not_landing` is a holdback declaration whose sole failure
mode — a path that should have been held back is not — is already caught, more specifically, by
`path_unassigned` (exit 23). A slice's own `paths` glob has no such backstop (a zero-hit there
builds an empty or mis-scoped commit), so it keeps refusing with `glob_empty` exactly as today.

`specs-ignore-lib.sh` is still reused, as the research recommended, but demoted to **note
classification only**: it decides whether the printed note reads `gitignored` or
`no matching difference path`, never whether the degrade happens. This inverts the library's
fail-open hazard in our favor — a stale or missing deployed copy degrades the note's *wording*,
never the script's behavior — which is a strictly better integration than gating the behavior on
it.

The research's prominently-flagged current-state discrepancy is confirmed, not merely inherited:
see Carried-Figure Re-Validation below.

### Carried-Figure Re-Validation

The dispatch's `## Description` carried one extracted trigger-class line: the `exit 25`,
`glob_empty`, "not_landing glob 'specs/**' matches zero paths of the difference" claim. Checked
against the prior artifact and against live state:

- **The code claim is confirmed verbatim.** `agent-system/extensions/core/scripts/slice-series.sh`
  lines 295-303 contain the zero-hit loop, and its `not_landing`-kind branch emits
  `ss_refuse 25 glob_empty "not_landing glob '${g_pattern[j]}' matches zero paths of the
  difference"` — the exact reason string, exit code, and message the description quotes. Exit 25
  is documented in the script's own header table as covering "a declared glob (a slice's own, or
  not_landing)".
- **The current-state premise is refuted.** The description's "the root `.gitignore` carries a
  `/specs/` block, so nothing under specs/ reaches the difference against main at all" does not
  hold at plan time, by the three live checks quoted in Research Integration above. The research
  report reached the same conclusion independently; re-running the checks at plan time confirms it
  unchanged. `specs/` is in the **target** posture (tracked) right now, not the described interim
  one.
- **Consequence carried into the plan**: the glob_empty mechanism is real and must be fixed, but
  no `.gitignore` flip is available to perform (there is no block to remove), and the fix must not
  be keyed on the gitignore posture. Both are reflected in Decisions and in Phase 4's Scope
  Hypothesis.
- **Also verified live**: `specs/.orchestration/slices/master-origin.json` currently declares
  `not_landing: ["specs/**"]` again (the entry the description says had to be cleared), with its
  single slice `a` at state `merged`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, so no roadmap file was read. From
`specs/state.json`, the task sits under milestone **M9, "Cut slices from milestones one at a
time, verified, until the branch is covered"**, in the width-1-serialized `/slice` batch behind
710 and 711 (both landed) and ahead of 714 (request body) and 715 (abandon). A sibling
`roadmap_milestones` record for a prospective `/slice --plan` names this exclusion as a
dependency of its own open question about where a durable slice plan may live, so the mechanism
built here is consulted downstream — a reason to keep the exclusion explicit and inspectable
rather than hidden.

## Goals & Non-Goals

**Goals**:

- A `specs/**` difference path is held back from every slice of every series without any
  document declaring it, and without an operator remembering to.
- A declared `not_landing` glob matching zero difference paths is a reported no-op, never a
  refusal — under `specs/` tracked, untracked, or gitignored, and across the transition.
- A slice's own `paths` glob matching zero difference paths keeps refusing with `glob_empty`
  (exit 25), unchanged.
- A slice that deliberately claims a `specs/` path in its own `paths` still gets it: the standing
  holdback never outranks an explicit slice declaration.
- Both new behaviors are disclosed on every `check` and `build` run, in printed lines an operator
  reading the proposal table can see, and documented in `commands/slice.md` and in
  `slice-series.sh`'s own header.
- `test-slice-series.sh` covers every new branch, and keeps its existing slice-glob `glob_empty`
  case passing unchanged as the control proving the degrade is kind-scoped, not a blanket demotion.

**Non-Goals**:

- Changing this repository's `specs/` tracking posture, or writing/removing any `.gitignore`
  block. The target posture is already in force (verified above); the mechanism is
  posture-independent by design.
- Changing how `build` constructs a slice's tree. A slice's commit already carries only its own
  declared `paths` pathspecs, so `specs/` content structurally cannot reach a slice's tree; this
  task removes a spurious *refusal*, it does not add an exclusion to tree construction.
- Making the standing holdback configurable (a declaration surface, an environment override, a
  per-document opt-out). One named constant with an always-printed disclosure line; the sanctioned
  override is a slice claiming the path in its own `paths`.
- Resolving the pre-existing `path_unassigned` refusal observed against the live
  `master-origin.json` document (`.claude-extensions.json` assigned to no slice). That is a
  data-coverage gap in one in-flight document, not a mechanism defect.
- Adding a cross-reference into `context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo
  Default" section, or a `context/index.json` entry for `specs-ignore-lib.sh` (the research's
  Context Extension Recommendation). Both are outside this task's declared `file_scope` and are
  recorded as follow-ups rather than widened into it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The standing holdback is implicit behavior in a script documented as "pure plumbing over a declared document", surprising an operator who reads only the document | M | M | Always-printed `not_landing_standing=` disclosure line (zeros shown as zeros, like `slice.md`'s other fixed lines); named constant with its own header comment; documented in both the script header's schema section and `slice.md` STEP 4 |
| The unconditional `not_landing` degrade masks a genuine typo in a holdback glob | L | M | Accepted and bounded: a typo'd holdback is inert, and any path it failed to hold back trips `path_unassigned` (23) with a more specific message. The degrade note is printed, not silent, so the stale entry stays visible in the proposal output |
| The degrade changes an assertion the existing suite pins (a `not_landing` zero-hit → exit 25) | M | H | Phase 1 inverts that one case and the script change in the *same* phase, so the phase closes green rather than leaving a known-red suite between phases; the slice-glob case beside it stays untouched as the control |
| `specs/**` glob semantics differ between `[[ ]]` matching and git pathspec intuition | M | L | Verified at plan time: `[[ specs/716_x/plans/01_a.md == specs/** ]]` matches, `[[ specsfoo/a == specs/** ]]` does not, `[[ specs/a == specs/** ]]` matches. The standing constant uses the same `[[ ]]` form the existing glob loop already uses |
| Adding prose to `commands/slice.md` trips a doc-lint finding that did not exist before this task's own edits, surfacing inside `deploy-headless.sh`'s own fast-gate verification | L | M | Phase 3's verification runs the narrowed check over `slice.md` before Phase 4's redeploy, so a new doc-lint finding is attributed to the edit rather than confused with the expected deployed-vs-source drift every source-store edit produces until the redeploy lands |
| `slice.md`'s "Every one of the five fixed lines" sentence silently goes stale when a sixth line is added | L | H | Phase 3 lists that sentence as an explicit task item, not an incidental edit |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: Phases 1 and 2
edit the same function (`ss_check_assignment_and_globs`) in the same file and must serialize;
Phase 3 documents what Phases 1 and 2 actually landed; Phase 4 verifies and redeploys the whole.

---

### Phase 1: Degrade a zero-hit `not_landing` glob to a reported no-op [COMPLETED]

**Goal**: A declared `not_landing` glob matching zero difference paths prints a note and
continues; a slice's own glob still refuses with `glob_empty` (25).

**Tasks**:

- [x] In `ss_check_assignment_and_globs`'s zero-hit loop (currently lines ~295-303), split the two
      branches: keep `ss_refuse 25 glob_empty "slice '<id>' glob ... matches zero paths of the
      difference"` for `g_kind == slice`, and for `g_kind == notland` append the pattern plus a
      classified reason to a new `SS_NOTLAND_DEGRADED` array instead of refusing.
- [x] Add a guarded source of `scripts/lib/specs-ignore-lib.sh` near the existing `lib/common.sh`
      source, mirroring `git-commit-scoped.sh`'s V13 pattern exactly (`source ... 2>/dev/null`
      plus an availability flag plus a `declare -F` check). Use it ONLY to classify the note's
      reason: `gitignored` when `path_is_gitignored "$PROJECT_ROOT" "<pattern>"` returns 0,
      `no matching difference path` otherwise or when the library is unavailable.
- [x] Add `ss_print_degraded_notes`, emitting one stdout line per entry:
      `not_landing_degraded=<pattern> (<reason>; zero matches treated as a no-op)`. Call it from
      `ss_cmd_check` immediately after the `not_landing=` counts line, and from `build`'s
      validation path (the `ss_check_assignment_and_globs` call at ~line 497) so both subcommands
      disclose it.
- [x] Update the script header: exit-code table entry 25 narrows to "a declared **slice** glob
      matches zero paths of the difference"; the `check` subcommand's clause (c) and the
      `not_landing` schema key description both state that a zero-hit `not_landing` glob is a
      reported no-op and why (the `path_unassigned` backstop).
- [x] Invert the existing suite case at `test-slice-series.sh` ~lines 230-232: a `not_landing`
      glob matching zero difference paths now exits 0 and prints a `not_landing_degraded=` line
      naming the pattern. Keep the slice-glob case immediately above it refusing with
      `glob_empty`, exit 25, byte-unchanged.
- [x] Add a scratch-repo case whose `.gitignore` actually ignores the probed `not_landing` path,
      asserting exit 0 and a `not_landing_degraded=` note whose reason reads `gitignored` — the
      case that exercises the `specs-ignore-lib.sh` classification branch.
- [x] Add a case asserting the degrade also fires under `build` (not only `check`), so the
      shared-validation claim is tested rather than assumed.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` covers this edit — the selector maps this phase's touched set to the single suite `test-slice-series.sh`, which is the subject's own full regression battery.

**Scope Hypothesis**: the line citations above are plan-time positions, not fixed addresses — the
zero-hit loop was read at `slice-series.sh` lines 295-303 and the `not_landing` zero-hit suite
case at `test-slice-series.sh` lines 230-232, and exactly one `ss_refuse 25` call site per glob
kind was found. Confirm by locating each by its own text (`ss_refuse 25 glob_empty`, and the
assertion label naming `not_landing glob matching zero difference paths`) rather than by line
number, since Phase 1's own edits shift every later line.

**Files to modify**:

- `agent-system/extensions/core/scripts/slice-series.sh` - split the zero-hit loop by glob kind; guarded `specs-ignore-lib.sh` source; `SS_NOTLAND_DEGRADED` array and `ss_print_degraded_notes`; header exit-code table, clause (c), and `not_landing` schema key
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - invert the `not_landing` zero-hit case; add the gitignored-reason case and the `build`-path case

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports green, with suite `test-slice-series.sh` in its resolved set.
- The static no-push/no-forge assertion (the suite's first case) still passes — the guarded
  `source` added here introduces no forbidden invocation.
- Grepping the script for `ss_refuse 25` finds exactly one remaining call site, in the
  `slice`-kind branch.

---

### Phase 2: Hold `specs/**` back from every slice, standing [COMPLETED]

**Goal**: A `specs/**` difference path is classified as not-landing without any document
declaring it, a slice's own claim on such a path still wins, and the standing holdback is
disclosed on every run.

**Tasks**:

- [x] Add a named constant beside the other top-level state in `slice-series.sh`:
      `SS_STANDING_NOT_LANDING=("specs/**")`, with a header-style comment stating what it is (the
      patterns held back from every slice of every series whether or not a document declares
      them), why `specs/` is on it (task-management artifacts are never part of a reviewable
      slice), and what the sanctioned override is (a slice claiming the path in its own `paths`).
- [x] In `ss_check_assignment_and_globs`'s per-path classification, extend only the final `else`
      branch — the one that currently calls `ss_refuse 23 path_unassigned`. Before refusing, test
      the path against each `SS_STANDING_NOT_LANDING` pattern with the same unquoted-RHS
      `[[ "$p" == $pattern ]]` form the existing glob loop uses (keeping its
      `# shellcheck disable=SC2053` annotation). On a match: increment `SS_NOTLAND` and a new
      `SS_STANDING_HITS`, do not increment `SS_UNASSIGNED`, and continue. On no match, refuse 23
      exactly as today.
- [x] Leave the `slice_hits` and declared-`not_landing` branches ahead of it untouched, so
      precedence is structural: a slice's own glob already wins before the standing test is
      reached, and a declared `not_landing` entry still counts as a declared hit (keeping its glob
      non-empty and its note unprinted).
- [x] Add `SS_STANDING_HITS=0` to the initialized counter block and print, from `ss_cmd_check`
      after the counts line and from `build`'s validation path, one always-present line:
      `not_landing_standing=specs/** hits=<n> (standing exclusion; task artifacts never land in a
      slice)` — with zeros shown as zeros.
- [x] Update the script header: the `not_landing` schema key notes that the standing set augments
      whatever a document declares, and the `check` subcommand's clause (b) states that an
      unassigned path matching the standing set is held back rather than refused.
- [x] Add suite cases to `test-slice-series.sh`: (i) a `specs/` path in the difference, claimed by
      no slice and declared in no `not_landing` entry, exits 0 and counts toward `not_landing`
      rather than refusing 23; (ii) a slice whose own `paths` claims that `specs/` path takes
      precedence — the path is `assigned`, and `hits=0` on the standing line; (iii) the standing
      line is printed with `hits=0` on the existing happy path (no `specs/` paths present at all);
      (iv) a non-`specs/` unassigned path still refuses with `path_unassigned`, exit 23.
      *(completed: (i)-(iii) are new cases via `make_repo_with_specs`; (iv) is already pinned
      unchanged by the pre-existing `path_unassigned` case above, which claims no `specs/` path)*
- [x] Extend the fixture only as far as (i)-(ii) need: `make_repo` gains `specs/` content, or the
      new cases build their own scratch repo, whichever leaves the existing `diff_total=4` /
      `assigned=3 ... not_landing=1` assertions at ~line 325 unchanged.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` covers this edit — the selector maps this phase's touched set to the single suite `test-slice-series.sh`.

**Scope Hypothesis**: `specs/**` is expected to be the only pattern the standing set needs, and
the only insertion point required is the `path_unassigned` `else` branch — confirm at
implementation time by re-reading `ss_check_assignment_and_globs` end to end and checking that no
other call site classifies a difference path, and that `build`'s tree construction
(`ss_slice_diff_entries`) reads only a slice's own `paths` so it needs no standing-set awareness.

**Files to modify**:

- `agent-system/extensions/core/scripts/slice-series.sh` - `SS_STANDING_NOT_LANDING` constant; standing test in the `path_unassigned` branch; `SS_STANDING_HITS` counter and its printed line; header clause (b) and `not_landing` schema key
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` - four new standing-holdback cases and the minimal fixture extension they need

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh` reports green.
- The pre-existing happy-path count assertions (`diff_total=4`,
  `assigned=3 unassigned=0 in_two_slices=0 not_landing=1`) still pass unchanged, proving the
  standing set is inert where no `specs/` path is present.
- A manual `check` against the live `specs/.orchestration/slices/master-origin.json` no longer
  depends on its declared `specs/**` entry: removing that entry from a throwaway copy of the
  document and piping it to `check` produces no `path_unassigned` refusal for any `specs/` path
  (the pre-existing `.claude-extensions.json` refusal is out of scope and may still appear).

---

### Phase 3: Document both behaviors in `/slice`'s own command definition [COMPLETED]

**Goal**: An operator reading `commands/slice.md` sees that `specs/**` is standing-excluded, that
`glob_empty` now applies to slice globs only, and what the two new printed lines mean.

**Tasks**:

- [x] In STEP 4's "The diff is a defect detector, never a partition source" paragraph, remove the
      parenthetical "(Until a declared `specs/` exclusion from this union lands, this defect list
      will be dominated by `specs/**` paths — expected at this point, not a break.)" and replace
      it with a statement that `specs/**` is held back by `slice-series.sh`'s standing exclusion
      and must therefore be neither enumerated into `not_landing` nor reported as a defect.
      *(completed)*
- [x] Update the refusal bullet list under the `check` invocation: `glob_empty` now names a
      slice's own glob only, and a zero-hit `not_landing` entry is reported as
      `not_landing_degraded=` rather than refusing. *(completed)*
- [x] Add the standing-exclusion line to the printed proposal block so the table an operator
      approves discloses it, and update the "Every one of the five fixed lines (`assigned`,
      `not landing`, `defect`, `generated`, `cost`)" sentence to match the new count and name.
      *(completed: added a "specs excluded" row; sentence now reads six fixed lines)*
- [x] State, once, that the sanctioned way to land a `specs/` path in a slice is to declare it in
      that slice's own `paths` — the standing holdback never outranks an explicit slice claim.
      *(completed)*
- [x] Re-read the edited STEP 4 end to end for internal consistency: the defect computation, the
      table block, the fixed-line sentence, and the refusal list must all agree on where a
      `specs/` path goes. *(completed: confirmed consistent, no stray specs/** enumeration
      instruction remains)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md` is the covering check — `suite_selection_select` maps this path to no suite (`__FULL_SWEEP__`, the expected result for a pure-guidance markdown file with no executable surface), so `verify-touched.sh`'s own classification of the unmapped path, not a suite claim, is what covers it.

**Files to modify**:

- `agent-system/extensions/core/commands/slice.md` - STEP 4's defect-detector paragraph, refusal bullet list, printed proposal block, and the fixed-line sentence

**Verification**:

- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/slice.md` reports green, with its classification of the unmapped path stated explicitly rather than reported as a suite pass.
- Diff read-through confirming every changed hunk lies in prose, and that no `specs/**`
  enumeration instruction survives anywhere in STEP 4.
- The printed-block line count and the fixed-line sentence's stated count agree.

---

### Phase 4: Verify the posture, redeploy, and close the gate [COMPLETED]

**Goal**: The `specs/` posture this task targets is confirmed in force, the source-store edits are
deployed, and the gate obligation is discharged.

**Tasks**:

- [x] Re-verify the live posture and record the result in the summary: `git ls-files specs/ | wc
      -l` is non-zero (tracked), `git check-ignore -v -- specs 'specs/**'` returns rc 1 (not
      ignored), and `grep -n '^/*specs/*$' .gitignore` finds no blanket block. If — and only if —
      a blanket `/specs/` block has appeared since plan time, remove it (that is the "flip" the
      task description anticipated), since the target state is `specs/` tracked.
      *(completed: tracked=12414 files, check-ignore rc=1 (not ignored), no blanket block found
      -- target posture confirmed unchanged from plan time)*
- [x] Do not add a `/specs/` block, and do not untrack anything under `specs/`: the exclusion this
      task delivers is posture-independent and the owner's stated target is tracked. *(completed:
      no .gitignore edit made)*
- [x] Redeploy the source store with `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh`
      under the bounded-wait idiom (Bash tool timeout 600000, per
      `context/patterns/external-process-wait.md` Rule 1), and confirm the deployed
      `.claude/scripts/slice-series.sh`, `.claude/scripts/tests/test-slice-series.sh`, and
      `.claude/commands/slice.md` carry this task's changes. *(completed: RESULT=landed_verify_clean;
      all three deployed files confirmed byte-identical to their source-store copies via diff -q)*
- [x] Re-run the suite against the deployed tree (`bash .claude/scripts/tests/test-slice-series.sh`)
      so the deploy-tree-first subject resolution exercises the deployed copy, not only the
      source-store one. *(completed: 68 passed, 0 failed, no stale-copy warning)*
- [x] Separate any `deploy-headless.sh` fast-gate finding that is NEW (introduced by this task's
      own edits) from the expected deployed-vs-source content drift every source-store edit
      produces until the redeploy lands; fix the former, report the latter as expected.
      *(completed: deploy-headless.sh's own 41-check fast-gate battery reported PASS with 0
      failures and no drift findings -- nothing to separate)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: no `.gitignore` edit is expected to be needed — verified at plan time by the
three checks in this phase's first task, all of which showed `specs/` tracked and not ignored.
Confirm by re-running them at implementation time rather than assuming the plan-time result still
holds; a changed result means performing the removal named in that task, never adding a block.

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree from the source store
- `.gitignore` - conditional and expected to be a no-op: touched only if the Scope Hypothesis above is refuted at implementation time

**Verification**:

- The scoped touched-path check over this task's own touched paths:
  `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/slice-series.sh agent-system/extensions/core/scripts/tests/test-slice-series.sh agent-system/extensions/core/commands/slice.md`
  reports green.
- `bash .claude/scripts/tests/test-slice-series.sh` passes against the redeployed tree.
- The complete gate set is **deferred to the orchestration close** (Move 4), which owns the
  once-per-invocation full battery; this phase does not invoke an independent full-battery run of
  its own.

---

## Testing & Validation

- [ ] A `not_landing` glob matching zero difference paths exits 0 and prints
      `not_landing_degraded=<pattern> (...)` under both `check` and `build`.
- [ ] That note's reason reads `gitignored` when the pattern names a genuinely gitignored path and
      `no matching difference path` otherwise.
- [ ] A slice's own glob matching zero difference paths still refuses with `glob_empty`, exit 25.
- [ ] A `specs/` difference path claimed by no slice and declared in no `not_landing` entry exits
      0 and counts toward `not_landing`, not `unassigned`.
- [ ] A slice whose own `paths` claims that `specs/` path gets it: the path is `assigned` and the
      standing line reports `hits=0`.
- [ ] A non-`specs/` unassigned path still refuses with `path_unassigned`, exit 23.
- [ ] `not_landing_standing=` is printed on every `check` and `build`, zeros shown as zeros.
- [ ] The suite's static no-push/no-forge assertion still passes.
- [ ] The pre-existing happy-path count assertions pass unchanged.
- [ ] The suite passes against both the source-store and the redeployed copy.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/slice-series.sh` — standing holdback, kind-scoped
  `glob_empty` degrade, two new disclosure lines, updated header contract
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — one inverted case and seven
  new cases
- `agent-system/extensions/core/commands/slice.md` — STEP 4 defect-detector paragraph, refusal
  list, proposal block, fixed-line sentence
- The redeployed `.claude/` tree carrying all three
- `specs/716_exclude_specs_from_every_slice_cut/summaries/01_*-summary.md` at completion

## Follow-Ups (recorded, not in scope)

- A cross-reference in `context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo Default:
  Whole `specs/` Tree Ignored" section noting that the tracked posture now reaches the same
  "never appears in a pull request" outcome through the standing slice exclusion rather than
  through a gitignore rule.
- A `context/index.json` entry (or a topic tag on the existing `orchestrator-runtime-files.md`
  entry) covering `specs-ignore`/gitignore-posture, per the research report's Context Extension
  Recommendation — now additionally motivated by `slice-series.sh` becoming the library's second
  consumer.

## Rollback/Contingency

Every phase is a scoped, committed edit to three source-store files plus a regenerated deploy
tree, so reverting is `git revert` of this task's commits followed by a redeploy. If the standing
holdback (Phase 2) proves surprising in practice, it can be removed on its own — emptying
`SS_STANDING_NOT_LANDING` restores today's behavior exactly while leaving Phase 1's degrade (the
part the owner's blocked series actually needed) in place, which is why the two are separate
phases rather than one. If the degrade (Phase 1) proves to mask a real authoring defect, the
narrower gitignore-keyed gate the research proposed remains available as a fallback: it is a
one-line condition added to the same branch, with the already-sourced `specs-ignore-lib.sh` in
place.
