# Implementation Plan: Task #707

- **Task**: 707 - Fix `/please`'s pre-push remote-SHA/ahead-count probe (STEP 2 summary snippet)
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/707_please_confirm_remote_ref_probe/reports/01_please-remote-ref-probe.md
- **Artifacts**: plans/01_please-remote-ref-probe.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

One copyable bash snippet in `agent-system/extensions/core/commands/please.md`'s STEP 2 computes
the Local SHA / Remote SHA / commits-ahead figures shown to the operator immediately before an
irreversible push. Three of its lines use a probe form that lies when the remote ref is absent:
plain `git rev-parse <name>` writes its own unresolved argument to stdout, so the `|| echo`
fallback value is appended to that argument rather than replacing it, and the commits-ahead line
degrades to the bare word `unknown` in exactly the ordinary first-push case. This plan replaces
the probe with the `-q --verify` form, replaces the `unknown` degradation with a true
new-branch count against the push's own base, demonstrates both the absent-ref and present-ref
directions by live probe in a disposable scratch repo, and redeploys.

### Research Integration

The research report settled four things this plan builds on directly, each by live probe or
direct file read rather than assertion: `-q --verify` is already this codebase's established
ref-existence idiom (`slice-series.sh`'s `ss_cmd_status`); it changes output *only* in the
absent-ref case, leaving the present-ref and force-with-lease paths byte-identical;
`index-entries.json` needs no reconciliation (`please.md` has no tracked entry at all, and
`generate-context-line-counts.sh --check` reports 608/608 exact with zero drift); and the
doc/task-reference gate named in the record's `VERIFY BY` clause is Gate 4
(`check-task-references.sh`), confirmed by reading `verify-deploy.sh`'s `gate4_run`. Research
deliberately left the commits-ahead design open between two options; this plan picks one and
states why under Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation
was performed and no roadmap phases are included.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch flagged three description lines as carried-figure trigger shapes. Each was checked
against the prior research report and against live state during this planning pass; results
stated explicitly, including where the check only confirms the description:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED
   unchanged. `jq` against `.claude-extensions.json` resolves `extensions.core.source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and
   `agent-system/extensions/core/commands/please.md` exists with the defective snippet at lines
   113-115. The deployed `.claude/commands/please.md` is the regenerated mirror.

2. **"`git rev-parse <name>` echoes its own argument and exits 0"** — PARTIALLY INACCURATE in
   its stated mechanism; the defect and the fix are confirmed. Re-probed live during this
   planning pass: `git rev-parse origin/zzz-no-such-ref-707` exits **128**, not 0, while still
   writing the literal argument to stdout. Because command substitution captures that stdout
   *and* the non-zero status then fires the `|| echo` fallback, the captured value is a
   two-line concatenation — `origin/zzz-no-such-ref-707` followed by
   `(does not exist on remote)` — rather than the bare argument alone. The observable harm the
   description reports is real and the prescribed fix is correct: the same probe under
   `-q --verify` captured exactly `(does not exist on remote)`, and against `origin/master`
   both forms returned the identical SHA `b14b8303…`. The mechanism correction matters for the
   implementer's expected-output assertions in Phase 2, which must expect the garbled two-line
   value from the old form, not a bare ref name.

3. **"`commit_count` degrades to the bare word `unknown` in the absent-remote-ref case"** —
   CONFIRMED by the research report's scratch-repo probe and by the structure of line 115
   (`git rev-list --count "${remote}/${ref}..${ref}" 2>/dev/null || echo unknown`), whose
   revision range cannot resolve when the left endpoint does not exist.

**Domain plan-authoring gotcha query (adaptive context discovery)**: queried
`.claude/context/index.json` (313 entries) for a `project/**` entry whose
`load_when.task_types[]` contains `meta` and whose `keywords[]`/`topics[]` name
`plan-authoring`. Zero hits — the only two `plan-authoring` entries
(`project/lean4/patterns/dependency-tracing.md`,
`project/lean4/patterns/plan-authoring-gate-collisions.md`) are scoped to `task_types=lean4`.
The query itself was confirmed non-vacuous by running it without the task-type filter. Zero
hits is the normal case for this task type.

## Goals & Non-Goals

**Goals**:

- The Remote SHA field shows a clean, single-line `(does not exist on remote)` when the remote
  ref is absent, and the unchanged correct SHA when it is present.
- A first push of a new branch never displays the word `unknown` as its ahead-count; it shows a
  true count against the push's own base, explicitly labelled as a new branch, or an explicit
  no-comparable-history line when no base resolves at all.
- Both directions are demonstrated, not argued: absent-ref (new branch) and present-ref
  (ordinary subsequent push, including the force-with-lease path), with the actual captured
  values quoted as evidence.
- The source-store edit is redeployed, and the gate subset the record names is observed clean
  against the redeployed tree.

**Non-Goals**:

- `hooks/please-grant.sh`, `scripts/git-push-granted.sh`, `scripts/lib/push-grant-lib.sh`, and
  every suite asserting grant minting or consumption. Those surfaces are correct and owned by
  other records.
- `commands/merge.md:156`'s structurally similar `commit_count` pattern. Research noted it; its
  precondition (a target branch expected to exist locally) is materially different, and the
  record's Scope Discipline clause confines this work to one snippet in one file.
- `index-entries.json`. Research resolved the dispatch's own conditional ("include that file in
  territory only if `generate-context-line-counts.sh --check` actually reports drift") to "do
  not include it" by running the check. No sequencing edge against other records holding that
  shared territory is therefore needed.
- Any new automated suite for the snippet. `commands/*.md` bodies are prose instructions Claude
  executes, not directly unit-testable shell; the record's demonstration requirement is met by
  the live probe in Phase 2.

## Decisions

1. **Commits-ahead design: Option A (slice-aware primary, general fallback, explicit final
   tier).** Research offered Option A (read a slice ref's recorded `base_commit` from the series
   document, falling back to merge-base) and Option B (merge-base only, no ref-shape parsing),
   declining to choose. Option A is chosen for three reasons: it matches the record's literal
   directive ("for a slice, its recorded `base_commit`; in general, the merge-base or the
   configured upstream"); the single most common absent-remote-ref case `/please` will ever see
   is a freshly built slice ref, because `commands/slice.md` is what tells the operator to type
   `/please push <remote> slice/<series_id>/<id>`; and the recorded `base_commit` is the exact
   commit the slice's tree was overlaid onto, which is strictly more precise than a merge-base
   hop. Option A's one stated risk — coupling the snippet to `slice-series.sh`'s JSON schema —
   is mitigated by tiered `||`-degradation rather than by avoiding the lookup, and the full
   lookup path was validated live during this planning pass against the real series document
   `specs/.orchestration/slices/master-origin.json` (ref `slice/master-origin/a` →
   `series_id=master-origin`, `slice_id=a`, `base_commit=2013f34a…`, which resolves and yields a
   count of 1 against the slice ref). Option A is therefore evidence-backed at authoring time,
   not an asserted preference.

2. **The `local_sha` line is corrected in the same pass.** It carries the identical defect
   (plain `git rev-parse "$ref"` displaying an unresolved argument in a field the operator reads
   as a SHA) and sits in the same three-line block the record declares as its scope unit. Its
   fallback also becomes the informative `(local ref does not exist)` rather than `unknown`,
   parallel to the remote field. Leaving a known-identical defect in the same block of the one
   surface whose purpose is pre-push truthfulness would require a second record to revisit the
   same three lines; this is an in-snippet consistency fix, not a widening into the grant
   scripts the record explicitly fences off.

3. **The Display template changes with the snippet.** Line 126 currently hardcodes
   `{commit_count} ahead of {remote}/{ref}`, which cannot render the new-branch case. The
   snippet builds a single `ahead_line` string and the Display block renders `{ahead_line}`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Sibling task 708 holds `agent-system/extensions/core/scripts/deploy-headless.sh` in its declared file scope, and Phase 3 *runs* that script | H | M | Phase 3 re-reads `git status --short` for that path immediately before invoking the deploy. A foreign uncommitted modification, a foreign commit, or a running build this dispatch did not start means STOP and report per the dispatch's concurrency note and `context/contracts/territory.md` — never proceed and never dismiss it as noise |
| A pre-redeploy suite/gate run silently tests the stale deployed mirror (`verify-touched.sh` resolves `run-all.sh` from `.claude/` in preference to the source store) | M | H | Phase 3 redeploys *before* any suite-backed check. Phase 1's in-phase check is deliberately restricted to gates 3 and 4, which read source-store content directly and are meaningful pre-redeploy |
| The slice series-document schema changes, breaking the `jq` lookup | M | L | Tiered degradation: an empty or absent `base_commit` falls through to the merge-base tier, and that in turn to the explicit no-comparable-history line. No tier can re-introduce `unknown`, and no tier can fail the STEP 2 block as a whole |
| No local ref for the base branch exists (fresh clone / detached worktree), so merge-base cannot resolve | L | L | The final tier prints `(new branch; no remote history to compare)` — a true statement, never `unknown` |
| Verification against a real remote trips `guard-git-push.sh` | H | L | Phase 2 seeds remote-tracking refs with `git update-ref` in a disposable scratch repo under the session scratchpad directory. No `git push` is run at any point, against any repository |
| The corrected snippet is bash inside a prose command body, so no suite covers it | M | H | Acknowledged, not papered over: the suite selector returns `__FULL_SWEEP__` for this path (run during this planning pass). Coverage comes from the Phase 2 live probe plus the Phase 1 gate subset, and Phase 2 exists as its own gated phase precisely so the demonstration cannot be glossed |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Correct the STEP 2 Probe Snippet in the Source Store [COMPLETED]

**Goal**: Replace the three defective probe lines and the Display template's hardcoded
ahead-count line in `agent-system/extensions/core/commands/please.md` so that an absent remote
ref produces a clean fallback and a true, labelled new-branch count, while the present-ref path
is left semantically unchanged.

**Correction target confirmed at authoring time**: the defective lines exist at
`agent-system/extensions/core/commands/please.md:113-115` (verified by `grep -n` during this
planning pass), and the Display template's ahead-count line at 126. If the line numbers have
moved by the time this phase runs (a sibling's unrelated edit, or a reflow), locate the block by
its content — the `remote_sha=`/`commit_count=` assignments inside the fenced bash block under
`### STEP 2: Show the Exact Command and Its Effect` — and proceed; do not treat a line-number
shift as a blocker. If the lines are already corrected, stop and report that rather than
re-applying.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/commands/please.md` immediately before editing
      (sibling concurrency on this shared working tree). *(completed)*
- [x] Replace the `local_sha` line with the verify form and an informative fallback:
      `local_sha="$(git rev-parse -q --verify "$ref" 2>/dev/null || echo "(local ref does not exist)")"`. *(completed)*
- [x] Replace the `remote_sha` line with a single-call form that also records existence, so the *(completed)*
      ahead-count branch below does not re-probe and does not string-compare against the
      fallback literal:
      ```bash
      if remote_sha="$(git rev-parse -q --verify "${remote}/${ref}" 2>/dev/null)"; then
        remote_exists=1
      else
        remote_sha="(does not exist on remote)"
        remote_exists=0
      fi
      ```
- [x] Replace the `commit_count` line with the branching form. Present-ref path keeps today's *(completed)*
      exact computation and wording. Absent-ref path resolves a base in three tiers — recorded
      slice `base_commit`, then merge-base against the configured upstream or the local
      integration branch, then no base — and never emits the word `unknown`:
      ```bash
      if [ "$remote_exists" = "1" ]; then
        commit_count="$(git rev-list --count "${remote}/${ref}..${ref}" 2>/dev/null || echo 0)"
        ahead_line="${commit_count} ahead of ${remote}/${ref}"
      else
        base=""; base_label=""
        case "$ref" in
          slice/*/*)
            series_id="${ref#slice/}"; series_id="${series_id%%/*}"
            slice_id="${ref##*/}"
            series_doc="specs/.orchestration/slices/${series_id}.json"
            if [ -f "$series_doc" ]; then
              base="$(jq -r --arg id "$slice_id" \
                '.slices[]? | select(.id == $id) | .base_commit // empty' \
                "$series_doc" 2>/dev/null | head -n1)"
              [ -n "$base" ] && base_label="recorded slice base ${base}"
            fi
            ;;
        esac
        if [ -z "$base" ]; then
          upstream="$(git rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"
          [ -z "$upstream" ] && upstream="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
          if [ -n "$upstream" ] && git rev-parse -q --verify "$upstream" >/dev/null 2>&1; then
            base="$(git merge-base "$ref" "$upstream" 2>/dev/null || true)"
            [ -n "$base" ] && base_label="merge-base with ${upstream} (${base})"
          fi
        fi
        if [ -n "$base" ]; then
          commit_count="$(git rev-list --count "${base}..${ref}" 2>/dev/null || true)"
        fi
        if [ -n "${commit_count:-}" ]; then
          ahead_line="new branch; ${commit_count} commit(s) since ${base_label}"
        else
          ahead_line="new branch; no remote history to compare"
        fi
      fi
      ```
- [x] Change the Display block's ahead-count line from
      `Commits:      {commit_count} ahead of {remote}/{ref}` to `Commits:      {ahead_line}`,
      and leave the Local SHA / Remote SHA display lines unchanged (their variable names do not
      change). *(completed)*
- [x] Read the surrounding prose for any sentence that describes the old behaviour (an
      `unknown` mention, or a claim about what the Remote SHA field shows when the ref is
      absent) and correct it if present, so the body does not document behaviour it no longer
      has. *(completed: grep found no `unknown` mention or stale-behaviour claim in the surrounding prose; nothing to correct)*
- [x] Confirm no task-number reference and no record-versioning language ("previously", "no
      longer", "v2", a supersession note) entered the file — the edit states the current
      behaviour only. *(completed: grep -n -iE for both pattern classes returned zero matches)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output
for this phase's one touched path (run during this planning pass), so no suite covers the file
and none is claimed; the covering check is the source-store markdown sub-case's gate subset,
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
(repo root as `TARGET`, since it holds both the deployed tree and the source store), together
with the tier's own diff read-through.

**Scope Hypothesis**: this phase touches exactly one file, replacing three assignment lines and
one Display line with roughly 35 lines, and needs no `index-entries.json` reconciliation (that
file tracks only `context/**` paths by `path` and has no entry for `commands/please.md`).
Confirm at implementation time by running
`bash /home/benjamin/.config/nvim/.claude/scripts/generate-context-line-counts.sh --check` after
the edit and observing it still reports all `line_count` values exact; if it instead reports
drift naming this file, STOP and report rather than silently claiming the shared
`index-entries.json` territory.

**Files to modify**:

- `agent-system/extensions/core/commands/please.md` - STEP 2's fenced bash snippet (the
  `local_sha`/`remote_sha`/`commit_count` assignments) and the Display block's ahead-count line.

**Verification**:

- Diff read-through confirming every changed hunk lies inside the fenced bash block or the
  Display block of STEP 2, and that the present-ref computation
  (`git rev-list --count "${remote}/${ref}..${ref}"`) and its wording are byte-identical to
  today's.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  reports both gates run (not SKIP) and clean.
- `bash /home/benjamin/.config/nvim/.claude/scripts/generate-context-line-counts.sh --check`
  still reports all `line_count` values exact.
- `grep -n "unknown" agent-system/extensions/core/commands/please.md` shows no occurrence inside
  the STEP 2 snippet.

---

### Phase 2: Demonstrate Both Directions by Live Probe [COMPLETED]

**Goal**: Show, with captured output rather than argument, that the corrected snippet produces
the intended values for an absent remote ref (new branch) and leaves the present-ref path —
including the force-with-lease divergence case — unchanged.

**Tasks**:

- [x] Create a disposable scratch repo under this session's scratchpad directory with a bare
      repo registered as `origin`. Seed remote-tracking refs with `git update-ref
      refs/remotes/origin/<name> <sha>`. Run no `git push` at any point, against any repository
      — `guard-git-push.sh` blocks it and a real remote is not needed for any case below.
      *(completed: no git push was run anywhere in this phase)*
- [x] Extract the corrected snippet from the edited `please.md` into a scratch shell script in
      the scratchpad (not in the repository), substituting concrete `remote`/`ref` values for
      the `{parsed …}` placeholders. *(completed)*
- [x] **Case (a), absent on remote, slice-shaped ref**: build a `slice/<series>/<id>` branch and
      a matching `specs/.orchestration/slices/<series>.json` carrying a `base_commit`. Confirm
      `remote_sha` is exactly `(does not exist on remote)` and `ahead_line` reports
      `new branch; N commit(s) since recorded slice base <sha>` with N the true count.
      *(completed: remote_sha=[(does not exist on remote)]; ahead_line=[new branch; 2 commit(s) since recorded slice base 33957f37177ddf9fcd75689d1533e10c5522eceb]; old form captured the garbled two-line concatenation `origin/slice/seriesX/sliceA\n(does not exist on remote)`)*
- [x] **Case (a2), absent on remote, ordinary branch**: a non-slice branch with no series
      document. Confirm the merge-base tier fires and `ahead_line` reports
      `new branch; N commit(s) since merge-base with <base> (<sha>)`.
      *(completed: ahead_line=[new branch; 2 commit(s) since merge-base with master (33957f37177ddf9fcd75689d1533e10c5522eceb)])*
- [x] **Case (a3), absent on remote, no resolvable base**: force the no-base tier (an orphan
      branch with no common ancestor and no upstream). Confirm `ahead_line` is
      `new branch; no remote history to compare` and that the word `unknown` appears nowhere in
      any case's output. *(completed: ahead_line=[new branch; no remote history to compare]; `unknown` appeared in no new-path field across any of the seven cases)*
- [x] **Case (b), present on remote, at parity and ahead-by-N**: confirm `remote_sha` resolves
      to the seeded remote SHA and `ahead_line` is `0 ahead of origin/<ref>` and
      `N ahead of origin/<ref>` respectively. Run the old and new `remote_sha` forms
      side-by-side on the same ref and confirm the captured values are identical — this is where
      `-q --verify` must be shown NOT to have changed existing behaviour.
      *(completed: parity gave remote_sha=[33957f37177ddf9fcd75689d1533e10c5522eceb] (old form identical) and ahead_line=[0 ahead of origin/master]; ahead-by-3 gave remote_sha=[33957f37177ddf9fcd75689d1533e10c5522eceb] (old form identical) and ahead_line=[3 ahead of origin/push-branch], old_commit_count=[3] matching exactly)*
- [x] **Case (b2), force-with-lease divergence**: rewind the seeded remote-tracking ref to
      `HEAD~1` and confirm `remote_sha` resolves to that simulated remote tip and `ahead_line`
      reports the correct ahead count against it.
      *(completed: remote_sha=[454936ec4f14c485fa2b6ea5ce32686b07bcff36] (old form identical); ahead_line=[1 ahead of origin/push-branch], old_commit_count=[1] matching exactly)*
- [x] **Case (b3), annotated tag ref**: `/please`'s usage forms accept a tag, so probe one
      present-tag case and confirm the old and new `remote_sha` forms agree.
      *(completed: both old and new remote_sha forms resolved to the identical dereferenced commit SHA e5978d85c43b85da3344d61e902b26449a7d917b for the present annotated tag)*
- [x] Quote each case's literal `remote_sha` and `ahead_line` values in the handoff summary and
      the implementation summary, as the evidence the record's `VERIFY BY` clause asks for.
      *(completed: see Phase 2 progress file and the implementation summary)*
- [x] Remove the scratch repo and scratch script. *(completed: scratch directory rm -rf'd and confirmed removed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: this phase modifies no repository file and runs no repository code — its
entire product is captured probe output in a disposable scratch tree — so the covering check is
the tier's own read-through of that output against the per-case expected values enumerated
above.

**Scope Hypothesis**: seven probe cases (a, a2, a3, b, b2, b3, plus the old-vs-new side-by-side
comparison inside case b) exercise every branch of the corrected snippet. Confirm at
implementation time by checking each `if`/`case` arm of the edited snippet against the case list
and reporting any arm no case reaches, rather than declaring coverage complete on the count
alone.

**Files to modify**:

- None. This phase modifies no repository file; its artifacts live in the session scratchpad and
  are removed at the end. There is correspondingly nothing to stage, and a commit for this
  phase is expected to report nothing to commit — that is the correct outcome here, not a
  failure. The evidence is carried in the handoff and implementation summary prose.

**Verification**:

- Every case above produced its enumerated expected value, with the literal captured strings
  recorded.
- The word `unknown` appears in no case's output.
- Case (b)'s old-vs-new side-by-side comparison showed identical captured values, establishing
  that `-q --verify` changed nothing on the present-ref path.
- No `git push` was executed in this phase.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: Regenerate the deployed tree from the corrected source store, then observe the gate
subset the record names clean against the redeployed (not stale) tree.

**Tasks**:

- [x] Run `git status --short -- agent-system/extensions/core/scripts/deploy-headless.sh
      .claude-extensions.json` and `git log --oneline -3` immediately before deploying. Both
      paths are in sibling task 708's declared file scope. A foreign uncommitted modification, a
      foreign commit this dispatch did not author, or a build already running means STOP and
      report per the dispatch's concurrency note — do not deploy over a sibling's in-flight
      edit. *(deviation: altered — ran the check as specified; it found deploy-headless.sh
      uncommitted-modified with a post-dispatch-start mtime and task 708's lock holder.json
      showing a live heartbeat with status in_progress, so per this same item's own instruction
      the dispatch STOPPED and reported rather than deploying)*
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash
      agent-system/extensions/core/scripts/deploy-headless.sh` with the Bash tool timeout raised
      to 600000 ms, per `context/patterns/external-process-wait.md` Rule 1. Never an unbounded
      wait, never no-op filler polling. *(completed: re-ran the pre-deploy territory check first
      — task 708's lock was released and its status was `implemented`, not `in_progress`, and
      deploy-headless.sh was clean (no uncommitted modification) — then redeployed;
      RESULT=landed_verify_clean, 41 checks, 0 failures)*
- [x] Confirm the deploy reported a clean verify, and that
      `diff .claude/commands/please.md agent-system/extensions/core/commands/please.md` is empty
      — the deployed mirror now carries the correction. *(completed: diff empty)*
- [x] Run the scoped touched-path check:
      `bash /home/benjamin/.config/nvim/.claude/scripts/verify-touched.sh agent-system/extensions/core/commands/please.md`.
      *(completed: first run reported 1 NEW failing suite, test-lint-state-writer-boundary.sh,
      attributable to transient concurrent-dispatch state-writer activity on this shared tree
      (direct re-run of that suite alone: 28/28 passed); a second full verify-touched.sh run
      reported 98 passed, 0 failed — recorded via issue-record.sh, class "test flake")*
- [x] Run `bash /home/benjamin/.config/nvim/.claude/scripts/generate-context-line-counts.sh --check`
      and confirm it reports all `line_count` values exact. *(completed: 608/608 exact, 0
      mismatch, 0 missing)*
- [x] Run `bash /home/benjamin/.config/nvim/.claude/scripts/check-task-references.sh --quiet`
      (Gate 4's own script, the doc/task-reference gate named in the record's `VERIFY BY`
      clause; confirm the gate numbering by reading `verify-deploy.sh`'s `gate4_run` rather than
      trusting this number carried from research) and confirm it passes. *(completed: confirmed
      gate4_run invokes check-task-references.sh --quiet exactly as carried from research; exit
      0, "PASS: 0 unexempted task-reference occurrences")*
- [x] Record the complete gate set as deferred to the orchestration close. *(completed: see
      Batch Gate Deferral note below)*
- [x] Commit this task's own hunks only — an explicit file list, never a directory or glob
      pathspec — per `context/standards/git-staging-scope.md`. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: the deploy regenerates the whole `.claude/` tree, and the only
source-store input this task changed is `commands/please.md`, so the only *content* difference
the deploy should introduce is that one file's mirror. Confirm at implementation time with the
`diff` above plus the deploy's own verify output; a reported content change to an unrelated
deployed path means a sibling's edit is in flight and must be reported, not absorbed.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, so the
  reserved sentinel is declared alongside the real path below (it is deliberately slashless and
  stays inert against every real path predicate).
- `agent-system/extensions/core/commands/please.md` - no further content change in this phase;
  declared because this phase commits it and the deploy regenerates its deployed mirror
  (`.claude/commands/please.md`, a gitignored deploy artifact).

**Verification**:

- `deploy-headless.sh` completed inside the bounded wait and reported a clean verify.
- `diff .claude/commands/please.md agent-system/extensions/core/commands/please.md` is empty.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/commands/please.md` is
  clean (this is this phase's own in-dispatch obligation under `/orchestrate`).
- `generate-context-line-counts.sh --check` clean; `check-task-references.sh --quiet` clean.
- The complete gate set is explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not run independently as this phase's own
  criterion.

---

## Testing & Validation

- [x] Absent remote ref yields exactly `(does not exist on remote)` in the Remote SHA field —
      one line, no unresolved argument. *(completed: Phase 2 case a)*
- [x] Present remote ref yields the same SHA as the pre-correction form, at parity, ahead-by-N,
      under simulated force-with-lease divergence, and for a tag ref. *(completed: Phase 2 cases
      b, b2, b3)*
- [x] No case, in any tier of the absent-ref path, displays the word `unknown`. *(completed:
      Phase 2 cases a, a2, a3)*
- [x] A first push of a slice ref reports a true count against the slice's recorded
      `base_commit`, labelled as a new branch. *(completed: Phase 2 case a)*
- [x] A first push of an ordinary branch reports a true count against its merge-base, labelled
      as a new branch. *(completed: Phase 2 case a2)*
- [x] The no-resolvable-base tier reports an explicit no-comparable-history line. *(completed:
      Phase 2 case a3)*
- [x] Gate 4 (`check-task-references.sh --quiet`) clean. *(completed: Phase 3, exit 0, 0
      unexempted occurrences)*
- [x] `generate-context-line-counts.sh --check` clean. *(completed: Phase 3, 608/608 exact)*
- [x] `deploy-headless.sh` reports a clean verify, and the deployed mirror matches the source
      store. *(completed: Phase 3, RESULT=landed_verify_clean, 41 checks 0 failures; diff against
      source store empty)*
- [x] No `git push` was executed at any point in any phase. *(completed: confirmed throughout —
      guard-git-push.sh blocks it unconditionally outside a /please grant, and none was invoked)*

## Artifacts & Outputs

- Corrected `agent-system/extensions/core/commands/please.md` (STEP 2 snippet and Display
  block).
- Regenerated deployed mirror `.claude/commands/please.md` (gitignored deploy artifact).
- Probe transcript for all seven cases, quoted in the handoff and implementation summary.
- Implementation summary at `specs/707_please_confirm_remote_ref_probe/summaries/`.

## Rollback/Contingency

The change is confined to one markdown file. To revert, restore
`agent-system/extensions/core/commands/please.md` from its pre-change commit with a path-scoped
`git checkout <sha> -- agent-system/extensions/core/commands/please.md` (a path-scoped restore
from a commit, not a working-tree-discarding form) and redeploy. If an ordinary defensive
checkpoint is wanted before Phase 1, use
`bash .claude/scripts/git-snapshot.sh 707 --no-revert` — never the default reverting form, which
would discard sibling task 708's in-flight work on this shared tree.

If Phase 2's probe shows the chosen commits-ahead design misbehaves in any tier, amend Phase 1's
snippet and re-run Phase 2 before Phase 3 deploys; the two-direction demonstration gates the
redeploy by design. If the slice-aware tier proves unworkable, the documented fallback is
research's Option B (merge-base only, dropping the `case slice/*/*` arm) — which requires
deleting that one arm and nothing else, since the merge-base tier already exists below it.
