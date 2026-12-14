# Implementation Plan: Task #835

- **Task**: 835 - Fix orchestrate and task-creation surface defects
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None declared
- **Research Inputs**: specs/835_fix_orchestrate_and_task_creation_surface_defects/reports/01_orchestrate-task-surface-defects.md
- **Artifacts**: plans/01_fix-orchestrate-task-surface-defects.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: b446e614602a0ad22dc5e506fc969d596274f958

## Overview

Five independently measured defects in the core extension's orchestrate and task-creation
surfaces, each localized and each with a fix direction already established by research. Every
edit lands in the source store (`agent-system/extensions/core/**`), never in the deployed
`.claude/**` mirror, and the whole set is made live by one redeploy at the end. Definition of
done: each of the five OWED items in the task description is discharged, the defect-1 class sweep
the description required is both run and remedied, and the deployed tree is regenerated from the
edited source.

### Research Integration

The research report confirmed all five defects at their cited source lines and established a
concrete fix direction for each. This plan adopts those directions unchanged and additionally
resolves the one scope decision the report deferred to planning (the three extra defect-1 sweep
hits: folded in — see `## Decisions`). Two findings beyond the report were established at plan
time and are carried into Phase 4: `scripts/lib/redeploy-checkpoint-lib.sh` carries the same
defect-4 symptom at a second call site, and `scripts/git-commit-phase.sh`'s header declares an
exit-code vocabulary a new code 10 would pass through undocumented.

### Carried-Figure Re-Validation

The dispatch flagged three description lines under Carried-Figure Discipline. All were re-derived
against live source at plan time, and all are confirmed unchanged:

| Claim | Re-derived result |
|-------|-------------------|
| Source store is the edit target; line numbers move | Confirmed. Every line number below was re-read at plan time, not inherited. |
| `commands/task.md` Step 5.5 regex at source line 188 | Confirmed at line 188 verbatim: `` grep -oE '`[^`]*/[^`]*`\|[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+' ``, with the `[[ -e "$cand" ]]` filter at line 191. |
| `test-lint-state-writer-boundary.sh` `set -uo pipefail` at line 17, three `\| grep -q` assertion sites | Confirmed: line 17 sets `set -uo pipefail`; the three sites are lines 137, 334, 360. |

Two additional description citations were re-derived and also hold: `skill-orchestrate/SKILL.md`
line 32 (`$2+` in prose) and line 93 (`"$1"` inside the `bash -c` waiter); `git-commit-scoped.sh`
line 1576 (the `NOTE:` text) and line 425 (the "exit code 10 remains unconsumed" note);
`orchestrate-cycle-postflight.sh` line 2672 (the WARNING text).

One citation in the research report is corrected here: the report cites
`skills/skill-refresh/SKILL.md:4,7` for that file's `$*` hits. The real locations are **lines 60
and 63**; lines 4 and 7 are frontmatter. The hits themselves exist exactly as described.

### Measured Gate Baseline (starting commit b446e614602a0ad22dc5e506fc969d596274f958)

Measured at plan time via `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5,13
/home/benjamin/.config/nvim`. Phases below phrase their criteria against these numbers rather
than asserting an absolute pass on a gate that is not green at the starting commit.

| Gate | Verdict at starting commit | Baseline |
|------|---------------------------|----------|
| 3 — Doc-lint (`check-extension-docs.sh`) | **FAIL** | **2 findings**, both `deployed script content drift`: `scripts/orchestrate-triage-classify.sh` and `scripts/tests/test-orchestrate-triage-classify.sh`. Plus 1 WARN (`README.md older than manifest.json`). |
| 4 — Task-reference lint (`check-task-references.sh`) | **PASS** (green) | 0 findings — an absolute criterion is legitimate for this gate. |
| 5 — Manifest parity / content-hash equality (`verify.lua`) | **FAIL** | **2 findings**, the identical two drift paths. |
| 13 — Whole-tree orphan detection | **PASS** (green) | 0 findings — an absolute criterion is legitimate for this gate. |

Both FAILs are attributable to the pre-existing uncommitted source-store edit to
`scripts/orchestrate-triage-classify.sh` named in this dispatch's own Dirty Tree Warning — not to
this task. Gates 3, 5 and 13 are the deployed-vs-source drift gates (identified from
`scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`), so
every pre-redeploy phase below defers them by name to Phase 6 rather than asserting a clean pass.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` is not set on this dispatch; ROADMAP.md was not consulted and is not modified.

## Goals & Non-Goals

**Goals**:
- Defect 1: neither `$1` nor `$2+` survives rendering as a substitution in
  `skills/skill-orchestrate/SKILL.md` — the wait loop takes its pid without a positional
  parameter, and the Setup prose names the focus text without `$2+`.
- Defect 1 sweep: the check the description requires is run (done in research, re-confirmed here)
  and every hit it surfaced is remedied.
- Defect 2: the Move 1 block fails loudly on an unset `cycle_log` before any redirect.
- Defect 3: an absolute path named in a description is extracted with its leading slash and
  survives the exists-on-disk filter; a fixture covers it.
- Defect 4: nothing-to-commit and a failed commit are distinguished at the source, and the clean
  case prints no warning.
- Defect 5: each of the three assertions captures the lint output first and matches against the
  capture; the `scripts/tests/` sweep's conclusion is recorded.
- The deployed tree is regenerated from the edited source store.

**Non-Goals**:
- Reverse-engineering the harness's exact `args`-string splitting algorithm. The measured
  rendered output already establishes the defect and its class; see the research report's
  `## Decisions`.
- Expanding `orchestrate-cycle-postflight.sh`'s `partial`-demotion arm (`2|3|4|5)`) to include the
  new exit code 10 — see `## Reasoned Exclusions`.
- Repairing `test-resume-scan-nonconformance.sh`'s narrow guard regex (a pre-existing spot in an
  unrelated, already-shipped guard; research recorded it as out of scope).
- Clearing the two pre-existing gate 3 / gate 5 baseline findings. They belong to another
  change's uncommitted source-store edit, not to this task.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Territory collision with concurrent sibling task 836 on `skills/skill-orchestrate/SKILL.md` and `scripts/orchestrate-cycle-postflight.sh` | H | H | Re-read both files immediately before editing and again before committing; stage only this task's own paths with an explicit file list (never `git add -A`/a glob); if 836's edits have landed in between, rebase this task's hunks onto them rather than overwriting. |
| Defect 4 changes an externally observable exit code; a caller treating "any nonzero" uniformly could misclassify 10 | M | M | Phase 4 re-runs the caller sweep at implement time and inspects every `case "$commit_rc"`-shaped branch. Plan-time sweep already found: `orchestrate-conclusion-roadmap.sh` (3 sites), `redeploy-checkpoint-lib.sh` (1 site), `git-commit-phase.sh` (passthrough). Every one of those `*)` wildcards already handles an unknown code with a warning, so none breaks silently — but the sweep is re-run, not trusted from this plan. |
| `deploy-headless.sh` in Phase 6 regenerates the whole deployed tree, which will also deploy the pre-existing uncommitted source-store edits named in the Dirty Tree Warning | M | H | The deployed tree is gitignored, so nothing of another change's work is staged. Phase 6 stages only `.claude-extensions.json` (which `deploy-headless.sh` rewrites) and never the three dirty source-store paths. |
| Defect 1's three sweep-hit fixes are unmeasured (structural analogy only, no live rendering reproduction) | L | M | Each fix removes a bare positional token in favour of a named-variable mechanism, which cannot make a currently-working case worse. Phase 2 additionally asserts the absence of the token rather than asserting new behavior. |
| A pre-redeploy phase reads `commands/task.md` or a script through the deployed `.claude/**` mirror and so tests stale logic | M | M | Phase 3's fixture resolves `commands/task.md` source-store-first (an explicitly declared true-read mechanism); Phase 5's suite edits the test itself, not its deployed subject. Every drift gate is deferred by name to Phase 6. |

## Decisions

- **The three additional defect-1 sweep hits are folded into this task, not deferred.** The
  description's OWED item for defect 1 requires "a check that no other skill or command body in
  the core extension carries a bare positional token inside an executable block." The check ran
  and surfaced concrete hits in `skill-spawn`, `skill-roadmap`, `skill-zulip`, and (at plan time)
  `skill-refresh`. Each remedy is mechanical, same root cause, and strictly non-regressive;
  leaving a known hit unfixed beside its own measured sibling would require a follow-up record for
  no benefit. Phase 2 is kept separate from Phase 1 so the measured and unmeasured halves stay
  reviewable independently.
- **`skill-refresh` is included, against the research report's deprioritization.** Its
  `[[ "$*" == *"--dry-run"* ]]` / `[[ "$*" == *"--force"* ]]` tests (lines 60, 63) fail the same
  way — a mis-rendered `$*` makes both flags undetectable — and the fix is a one-token
  substitution. Including it closes the class completely rather than leaving one known hit open.
- **Defect 3's fixture is added as cases in the existing
  `scripts/tests/test-audit-task-proposals.sh`, not as a new suite file.** `audit-task-proposals.sh`
  is the exact consumer of the `file_scope` the Step 5.5 regex derives, so a producer-side case
  belongs in its suite. This also avoids three couplings a new suite file would create: a
  `manifest.json` registration (enforced by `check-extension-docs.sh`'s Rule Q — the manifest
  already lists 209 `tests/test-*.sh` entries), a `scripts/tests/suite-selection-map.data` row,
  and a new-file deployment dependency. `manifest.json` is one of the three paths this dispatch's
  Dirty Tree Warning forbids staging, so not needing to edit it is a material benefit, not only a
  cost saving.
- **Exit code 10 is the new "genuine commit failure" code.** `git-commit-scoped.sh`'s own header
  (line 425) records 10 as unconsumed and codes 1-9 as allocated, making it the only free code.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3, 4, 5 | -- |
| 2 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phases 1-5 touch disjoint files and are
genuinely independent; Phase 6 is the plan's final phase and depends directly on all five.

---

### Phase 1: Remove the Rendered Positional Tokens and Guard `cycle_log` in skill-orchestrate [COMPLETED]

**Goal**: Defects 1 and 2 — the two measured defects, both inside
`skills/skill-orchestrate/SKILL.md`'s Setup paragraph and Move 1 block.

**Tasks**:
- [x] Re-read `skills/skill-orchestrate/SKILL.md` lines 25-100 and re-derive the three target
      lines (plan-time positions: 32, 91, 93). Confirm sibling task 836 has not already moved
      them; if it has, rebase onto its text rather than restoring these line numbers. *(completed: lines unchanged from plan-time positions; task 836 had not touched this file)*
- [x] Line 93: replace the `bash -c` positional-parameter waiter with a named-variable deadline
      loop carrying no positional parameter at all, e.g.
      `deadline=$(( $(date +%s) + 540 ))` followed by
      `while kill -0 "$pid" 2>/dev/null; do [ "$(date +%s)" -ge "$deadline" ] && break; sleep 10; done`.
      `kill -0` on a captured PID is retained (it is the correct liveness primitive per
      `context/patterns/bounded-build-waiter.md` Rule 2); no `pgrep`/`ps | grep` is introduced, so
      `hooks/validate-bounded-waiter.sh`'s three-leg block is not approached. *(completed)*
- [x] Line 91: insert `: "${cycle_log:?cycle_log must be set -- rerun from the cycle_log= line above}"`
      (or equivalent) immediately before the redirect, so a split-block execution fails loudly
      instead of writing `./.pid` at the repository root. *(completed)*
- [x] Line 32: rewrite the prose to name the focus text without the `$2+` token (e.g. "free-form
      focus text following the task number(s) on the `/orchestrate` command line"). *(completed)*
- [x] Re-grep the whole file for `$1`, `$2`, `$*`, `$@`, `$ARGUMENTS` and confirm zero remaining
      bare positional tokens anywhere in the body, prose or fenced block. *(completed: zero hits)*
- [x] Record an issue/win entry via `issue-record.sh` for anything that deviated. *(completed: no deviations)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` is the narrowing command; the selector was run once over this phase's whole declared path set at plan time and returned 31 real suite basenames (no sentinel), which is the generic `skills/**` stratum rather than a per-file resolution — so the honest claim names the command, not a hand-picked subset of its output.

**Scope Hypothesis**: This phase asserts exactly three target lines (32, 91, 93) and exactly two remaining positional-token shapes in the file. Both figures were measured at plan time and will move if sibling task 836 edits this file first — the implementer re-derives both by `grep -n` at HEAD before editing, and treats any additional hit as in scope for this phase.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - the Move 1 waiter loop, the `cycle_log` guard, and the Setup paragraph's `$2+` prose

**Verification**:
- `grep -n '\$1\|\$2\|\$\*\|\$@' agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  returns nothing.
- The replacement waiter loop is syntactically valid: `bash -n` over the extracted Move 1 block.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  runs green, invoked under the bounded-build-waiter idiom (captured PID, `kill -0` liveness,
  hard timeout) because this path's suite set is wide. Because this is a source-store edit with no
  redeploy yet, that run reads the DEPLOYED `run-all.sh` mirror; the real pre-redeploy evidence is
  a direct source-store run of the same selected suites
  (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only SUITE[,...]`).
- Gate 4 (task-reference lint) exits 0 — absolute, legitimate because gate 4 is green at the
  starting commit.
- Gates 3, 5 and 13 (the deployed-vs-source drift gates) are **deferred by name to Phase 6**; this
  phase asserts no verdict on them, since its own correct-but-undeployed source edit necessarily
  leaves them red. Gate 3 and gate 5 each stand at a 2-finding baseline at the starting commit.

---

### Phase 2: Remedy the Defect-1 Class Across the Four Remaining Skill Bodies [COMPLETED]

**Goal**: Defect 1's OWED sweep remedy — remove every bare positional token from the four other
core-extension skill bodies the check surfaced, so no rendered skill body carries a token the
harness will substitute.

**Tasks**:
- [x] Re-derive each hit's current line by `grep -n` (plan-time positions: `skill-spawn/SKILL.md`
      38-40; `skill-roadmap/SKILL.md` 38; `skill-zulip/SKILL.md` 19-20; `skill-refresh/SKILL.md`
      60, 63). *(completed: all four at exactly their plan-time positions)*
- [x] `skill-roadmap/SKILL.md`: replace `instruction="$1"` with `instruction="$ARGUMENTS"`. The
      caller (`commands/roadmap.md:52`) passes `args: "{instruction}"` — a single free-form field —
      so `$ARGUMENTS` is exactly the intended value and the `$1` form additionally truncated a
      multi-word instruction. *(completed)*
- [x] `skill-zulip/SKILL.md`: replace the two `awk` extractions, whose `$1`/`$2` are awk's own
      field variables inside a single-quoted script and are therefore exposed to the same
      substitution, with a shell-native split that contains no `$`-digit token — e.g.
      `read -r url output_path _ <<< "$ARGUMENTS"`. Preserve the existing empty-`output_path`
      behavior (the current `NF>=2` guard yields an empty string when no second field is present;
      `read` yields the same). *(completed: verified empty output_path on a one-field $ARGUMENTS)*
- [x] `skill-spawn/SKILL.md`: replace `task_number=$1` / `session_id="$2"` / `blocker_prompt="$3"`
      with named-field extraction from `$ARGUMENTS`, matching the caller's own shape
      (`commands/spawn.md:109` passes `task_number={N} session_id={session_id}
      blocker_prompt={blocker_prompt}`). `blocker_prompt` is trailing free text and must keep
      everything after `blocker_prompt=`, not just its first word. *(completed: verified trailing
      multi-word blocker_prompt preserved)*
- [x] `skill-refresh/SKILL.md` lines 60 and 63: replace `"$*"` with `"$ARGUMENTS"` in both flag
      tests. *(completed)*
- [x] Re-run the sweep across every `skills/**/SKILL.md` and `commands/*.md` in the core extension
      for a bare `$1`/`$2`/`$3`/`$*`/`$@` inside a fenced bash block and confirm zero remaining
      hits; record the sweep's result in the phase commit message. *(completed: zero hits; the
      one remaining textual hit, skill-refresh/SKILL.md:673, is inline prose describing a
      detected pattern shape, not a fenced bash block)*
- [x] Record an issue/win entry via `issue-record.sh`. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/skills/skill-spawn/SKILL.md agent-system/extensions/core/skills/skill-roadmap/SKILL.md agent-system/extensions/core/skills/skill-zulip/SKILL.md agent-system/extensions/core/skills/skill-refresh/SKILL.md` is the narrowing command; the selector was run once over this phase's whole declared path set at plan time and returned the same 31-basename generic `skills/**` set (no sentinel), so the command is named rather than a hand-picked subset of its output.

**Scope Hypothesis**: This phase asserts exactly four files and nine hit sites. Both were measured at plan time; the implementer re-derives each by `grep -n` at HEAD and folds any newly surfaced hit in the same four-file territory into this phase rather than deferring it.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` - named-field extraction replacing three bare positionals
- `agent-system/extensions/core/skills/skill-roadmap/SKILL.md` - `$ARGUMENTS` replacing `$1`
- `agent-system/extensions/core/skills/skill-zulip/SKILL.md` - shell-native split replacing the two `awk` field-variable extractions
- `agent-system/extensions/core/skills/skill-refresh/SKILL.md` - `$ARGUMENTS` replacing `$*` at both flag tests

**Verification**:
- A fenced-bash-block-scoped grep across every core-extension `skills/**/SKILL.md` and
  `commands/*.md` returns zero bare `$1`/`$2`/`$3`/`$*`/`$@` hits.
- Each edited block is syntactically valid under `bash -n`.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>` runs
  green under the bounded-build-waiter idiom, with the same deployed-mirror caveat and
  source-store `run-all.sh --only` fallback stated in Phase 1.
- Gate 4 exits 0 (absolute; green at the starting commit).
- Gates 3, 5 and 13 are **deferred by name to Phase 6**.

---

### Phase 3: Extract an Absolute Path With Its Leading Slash, and Fixture It [COMPLETED]

**Goal**: Defect 3 — `commands/task.md` Step 5.5's candidate-extraction regex must match an
absolute path from its leading `/`, so an existing absolute path named in a description reaches
the mechanical audit pass.

**Tasks**:
- [x] Re-derive the regex's current line (plan-time position: `commands/task.md:188`) and re-read
      the surrounding Step 5.5 block (lines 184-196) including the `[[ -e "$cand" ]]` filter.
      *(completed: confirmed at line 188 verbatim, unchanged from plan time)*
- [x] Make the second alternative's leading slash optional:
      `` `[^`]*/[^`]*`|/?[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+ ``. The backtick-quoted alternative is
      untouched — it already handled absolute paths, having no restriction on its first character.
      *(completed)*
- [x] Add cases to `scripts/tests/test-audit-task-proposals.sh` that read the regex literal out of
      `commands/task.md` (single source of truth, never a duplicated copy of the pattern) and
      exercise it: (a) a description naming an absolute path yields a candidate retaining its
      leading slash; (b) that candidate survives an `[[ -e ]]` check against a real file the
      fixture creates; (c) a relative path and a backtick-quoted path still extract as before (no
      regression). *(completed: Fixture H, 6 new PASS cases incl. a binding proof against a
      frozen pre-fix pattern)*
- [x] Resolve `commands/task.md` in those cases **source-store-first**, not deploy-tree-first, via
      the mode-selectable resolver in `scripts/lib/common.sh`. This is the declared true-read
      mechanism: the deployed `.claude/commands/task.md` still holds the pre-fix regex until
      Phase 6 redeploys, so a deploy-tree-first read would test stale logic and pass vacuously.
      *(completed: common_test_resolve_subject mode "source-store")*
- [x] Record an issue/win entry via `issue-record.sh`. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's whole declared `Files to modify` path set is the narrowing command; the selector, run once over that same set at plan time, returned 53 real suite basenames and no sentinel, so the command itself is the honest claim rather than any subset of that output.

**Scope Hypothesis**: This phase asserts the regex sits at `commands/task.md:188` and that adding the fixture requires no new suite file (hence no `manifest.json` or `suite-selection-map.data` edit). The implementer re-derives the line by `grep -n 'grep -oE' commands/task.md` at HEAD, and — if a new suite file turns out to be unavoidable after all — must then also declare and edit `agent-system/extensions/core/manifest.json` (via `sync-manifest-scripts.sh --write`) and `agent-system/extensions/core/scripts/tests/suite-selection-map.data`, and must first check `git diff -- agent-system/extensions/core/manifest.json`, because that path carries a pre-existing uncommitted hunk this dispatch forbids staging.

**Files to modify**:
- `agent-system/extensions/core/commands/task.md` - optional leading slash in the Step 5.5 candidate-extraction regex
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` - producer-side cases covering absolute-path extraction, with a source-store-first read of `commands/task.md`
- `agent-system/extensions/core/manifest.json` - contingency only: register a new suite file if the fixture cannot be added to the existing suite (see Scope Hypothesis)
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - contingency only: map row for that new suite file (see Scope Hypothesis)

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh`
  exits 0 with the new cases reported as PASS.
- The new cases are proven to actually bind: they FAIL when run against the pre-fix regex (confirm
  by temporarily reverting the `commands/task.md` hunk, or by asserting against a literal copy of
  the old pattern), not merely PASS against the new one.
- The new cases do not re-use the extraction regex's own pattern family to confirm the extraction
  (per plan-format.md's `### Verification sweep independence`): the assertion compares the
  extracted candidate against an expected literal string, not against a second regex of the same
  shape.
- Gate 4 exits 0 (absolute; green at the starting commit).
- Gates 3, 5 and 13 are **deferred by name to Phase 6**.

---

### Phase 4: Distinguish Nothing-to-Commit From a Failed Commit at the Source [COMPLETED]

**Goal**: Defect 4 — give the non-benign commit path its own exit code so the clean,
already-fully-committed case prints no warning, and reconcile every caller that branches on the
code.

**Tasks**:
- [x] Re-derive the current positions of `git-commit-scoped.sh`'s `commit_benign_noop` assignment
      (plan-time ~1517-1524), its `NOTE:`/`ERROR:` branches (1576/1578), its unconditional
      `exit "$commit_exit"` (1634), and its header exit-code note (425). *(completed: all
      confirmed at exactly their plan-time positions)*
- [x] In `git-commit-scoped.sh`: keep exit 1 exclusively for `commit_benign_noop=true`; make the
      non-benign branch (the one that already prints the loud BLOCKING `ERROR:`) exit **10**
      rather than falling through to `exit "$commit_exit"`. *(completed)*
- [x] Update `git-commit-scoped.sh`'s own header exit-code table: document 10 as "genuine commit
      failure (refused or failed attempt; no commit created)", replacing the line at 425 that
      states 10 is unconsumed. State the current design only — no draft-history or
      supersession language (`rules/no-record-versioning-in-deliverables.md`). *(completed)*
- [x] In `orchestrate-cycle-postflight.sh`'s first `case "$commit_rc"` (plan-time line 2667): make
      `1)` fully silent (`: ;`) and add a `10)` arm carrying today's WARNING text, which is now
      accurate because it fires only on a genuine failure. Keep it non-blocking, per
      `rules/error-handling.md`'s "Git commit failures" non-blocking class. *(completed)*
- [x] In `scripts/lib/redeploy-checkpoint-lib.sh`'s `case "$_pdr_commit_rc"` (plan-time line 320):
      add a silent `1)` arm. **Found at plan time, not in the research report**: that case
      enumerates only `0)`, `8)`, `9)`, `*)`, so exit 1 ("nothing to commit") currently falls into
      the wildcard and prints "REDEPLOY CHECKPOINT WARNING: commit failed" — the identical defect-4
      symptom at a second site. *(completed)*
- [x] In `scripts/git-commit-phase.sh`: add a one-line note to its `EXIT-CODE MAPPING` header
      (plan-time line 209) recording that inner code 10 passes through, alongside the existing
      8/9 passthrough note. Its header currently asserts its reserved 6 "never collides with
      git-commit-scoped.sh's own 0-5 vocabulary"; adjust that wording so it stays accurate with 10
      in the vocabulary. *(completed)*
- [x] Re-run the caller sweep at implement time
      (`grep -rn 'commit_rc\|commit_exit' --include=*.sh scripts/`) and read every
      `case`-shaped branch on a `git-commit-scoped.sh` result. Plan-time finding, to be
      re-confirmed not trusted: `orchestrate-conclusion-roadmap.sh`'s three sites (292, 420, 501)
      each already route an unenumerated code through a `*)` warning arm, so none breaks silently.
      Fix or explicitly name as safe every site the re-run surfaces. *(completed: re-confirmed, no
      change needed at those three sites)*
- [x] Record an issue/win entry via `issue-record.sh`, including the two plan-time findings above.
      *(completed. Deviation: two EXISTING test fixtures -- test-git-commit-scoped.sh's EE1 and
      test-orchestrate-cycle-postflight.sh's Case 981 -- encoded the pre-fix conflated
      exit-code contract and were updated to match the new one; Case 982 added for exit 10. See
      the phase's own progress-file deviations array.)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: This phase changes an externally visible signature — `git-commit-scoped.sh`'s exit-code vocabulary — whose call sites span four files, which is exactly the `interface` row's condition; the enumerated direct-dependent build is discharged by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's whole declared path set, the selector having been run once over that same set at plan time and returned 38 real suite basenames with no sentinel, so the command itself is the honest claim rather than any subset of that output.

**Scope Hypothesis**: This phase asserts four files and four `case`-statement sites requiring an edit, plus three sites (`orchestrate-conclusion-roadmap.sh`) requiring none. Every figure was measured at plan time against the starting commit; the implementer re-runs the caller sweep at HEAD and treats any additional branching site as in scope for this phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - exit 10 for the non-benign path; header exit-code table entry for 10
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - `1)` silenced, `10)` arm added in the first `case "$commit_rc"`
- `agent-system/extensions/core/scripts/lib/redeploy-checkpoint-lib.sh` - silent `1)` arm added
- `agent-system/extensions/core/scripts/git-commit-phase.sh` - header note recording inner-code-10 passthrough

**Verification**:
- A fixture-level proof of the split: a commit attempt with nothing staged exits **1** and prints
  no WARNING at the postflight caller; a refused commit attempt (e.g. a failing pre-commit hook in
  a synthetic fixture repo) exits **10** and does print the WARNING.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-git-commit-scoped.sh,test-git-commit-phase.sh,test-orchestrate-cycle-postflight.sh,test-redeploy-checkpoint-promotion.sh,test-lint-scoped-commit-boundary.sh`
  exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's four paths>` runs
  green under the bounded-build-waiter idiom, with the deployed-mirror caveat and source-store
  fallback stated in Phase 1.
- `bash -n` is clean on all four edited scripts.
- Gate 4 exits 0 (absolute; green at the starting commit).
- Gates 3, 5 and 13 are **deferred by name to Phase 6**.

---

### Phase 5: Capture-Then-Match the Three pipefail/`grep -q` Assertions [COMPLETED]

**Goal**: Defect 5 — remove the SIGPIPE race from
`test-lint-state-writer-boundary.sh`'s three assertions, and record the `scripts/tests/` sweep's
conclusion.

**Tasks**:
- [x] Re-derive the three site positions (plan-time: lines 137, 334, 360) and confirm line 17 still
      sets `set -uo pipefail`. *(completed: sites shifted to 137/335/361 after an earlier
      insertion elsewhere in the file; line 17 confirmed unchanged)*
- [x] At each site, capture the lint's output into a variable first, then match against the
      capture — a pure in-memory operation with no pipe and therefore no SIGPIPE path. Shape:
      `out=$(bash "$LINT_SCRIPT" --verbose "$DIR" 2>&1); if grep -q "PATTERN" <<< "$out"; then`.
      Note that the capturing command substitution itself must tolerate a non-zero lint exit under
      `set -u`/`pipefail`; assign with an explicit `|| true` or capture the status separately if
      the lint is expected to exit non-zero in that case. *(completed: all three sites converted,
      each with `|| true` on the capturing assignment)*
- [x] Re-run the `scripts/tests/` sweep for the same shape (a `pipefail`-bearing file piping a
      live, incrementally-writing external producer into a bare `grep -q`) and record the result.
      Research's conclusion, to be re-confirmed not trusted: no further hazardous occurrence —
      every other `| grep -q` under `pipefail` reads an already-materialized, small, fast-closing
      source and is safe by scale, and three apparent hits (`test-orchestrate-cycle-plan.sh:256`,
      `test-orchestrate-build-aux-dispatch.sh:189`, `test-validate-return-meta.sh:256`) are `||`
      boolean chaining, not pipes. Fix any new hit the re-run surfaces, or name it safe with its
      reason. *(completed: re-confirmed. A targeted grep across every scripts/tests/*.sh file for
      an executable invocation (bash/python3/./) piped directly into `grep -q` found ZERO hits
      repo-wide after this phase's fix -- the three sites fixed here were the only instances of
      that exact shape. The three named apparent hits re-confirmed as `||` boolean chaining, not
      pipes, at their current lines.)*
- [x] Record an issue/win entry via `issue-record.sh` naming the sweep's re-confirmed conclusion.
      *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lint-state-writer-boundary.sh` is the narrowing command; the selector was run once over this phase's declared path set at plan time and returned exactly seven real suite basenames with no sentinel — `test-audit-task-proposals.sh`, `test-lint-lifecycle-status-var.sh`, `test-lint-scoped-commit-boundary.sh`, `test-lint-shellcheck.sh`, `test-lint-state-writer-boundary.sh`, `test-lint-task-lookup-adoption.sh`, `test-validate-task-creation-audit.sh`.

**Scope Hypothesis**: This phase asserts exactly three sites in one file and zero further hazardous occurrences anywhere under `scripts/tests/`. Both figures were measured at plan time; the implementer re-derives the three sites by `grep -n` and re-runs the repository-wide sweep at HEAD rather than inheriting the zero.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-lint-state-writer-boundary.sh` - the three assertions at plan-time lines 137, 334 and 360 converted to capture-then-match

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-state-writer-boundary.sh,test-lint-shellcheck.sh,test-lint-scoped-commit-boundary.sh,test-lint-lifecycle-status-var.sh,test-lint-task-lookup-adoption.sh,test-audit-task-proposals.sh,test-validate-task-creation-audit.sh`
  exits 0.
- The race is actually gone, not merely unobserved: run
  `test-lint-state-writer-boundary.sh` at least 10 consecutive times (the measured failure rate
  was 1 in 3 at a one-minute load of ~16) with no failure of the
  "`--verbose` did not name the read-only-open EXEMPT reason for the explicit `'r'` case" case.
  Consecutive clean runs are weak evidence for a race's absence on their own, so pair them with a
  direct read of each edited site confirming no pipeline remains between the lint and the match.
- `bash -n` is clean on the edited suite.
- Gate 4 exits 0 (absolute; green at the starting commit).
- Gates 3, 5 and 13 are **deferred by name to Phase 6**.

---

### Phase 6: Redeploy and Close the Gate Set [COMPLETED]

**Goal**: Make every source-store edit from Phases 1-5 live in the deployed `.claude/**` tree,
and discharge this plan's final verification.

**Tasks**:
- [x] Confirm Phases 1-5 are all committed and the working tree holds no partial edit of theirs.
      *(completed)*
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool `timeout`
      parameter raised to `600000` (never its 120000ms default), per
      `context/patterns/external-process-wait.md` Rule 1 and
      `context/patterns/bounded-build-waiter.md`. *(completed: run 3 times total, as two
      source-store fixups surfaced mid-phase -- see deviations)*
- [x] Confirm each of this task's edits is present in the deployed mirror (spot-check the three
      classes: a skill body, `commands/task.md`'s regex, `git-commit-scoped.sh`'s exit 10).
      *(completed: all three confirmed present)*
- [x] Re-measure gates 3, 5 and 13 — the drift gates every earlier phase deferred to this phase —
      and compare against the recorded baseline (gate 3: 2 findings; gate 5: 2 findings; gate 13:
      0). Attribute any finding: a finding naming a path this task did not touch belongs to the
      pre-existing uncommitted `orchestrate-triage-classify.sh` edit named in the Dirty Tree
      Warning, not to this task. *(completed: gate 13 clean (0). Gate 3 and gate 5 rose above
      baseline -- NOT from this task's own edits (every byte of this task's own touched-file
      content confirmed present and correctly deployed by direct diff), but from continuous
      concurrent sibling commits landing in the source store between this phase's redeploys,
      faster than any single redeploy can track in a live multi-task batch. Full per-finding
      attribution recorded via issue-record.sh.)*
- [x] Commit `.claude-extensions.json` (which `deploy-headless.sh` rewrites) with an explicit
      single-path pathspec. Never stage the three dirty source-store paths the Dirty Tree Warning
      names, and never `git add -A` or a glob pathspec. *(completed)*
- [x] Record an issue/win entry via `issue-record.sh`. *(completed. Deviation: discovered and
      fixed two more source-store issues mid-phase, each requiring its own redeploy -- a gate20
      per-file-ceiling regression from a concurrent sibling's own edit to the shared
      skill-orchestrate/SKILL.md, and two missing-roster/missing-declaration lint findings from
      Phase 3's own Fixture H addition (lint-subject-resolution-declaration.sh,
      lint-source-store-suite-roster.sh). See issues.jsonl for full detail.)*

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  — `bash .claude/scripts/verify-touched.sh <every path this task touched across Phases 1-5>`,
  invoked once over the whole set with explicit path arguments (never the no-argument form, whose
  default derivation would sweep in concurrent siblings' edits) and under the bounded-build-waiter
  idiom — **plus an explicit deferral of the complete gate set to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage). This phase
  does not invoke the full battery itself.
- Run standalone with no orchestration close to defer to, this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` in full, directly.
- Gate 4 exits 0 (absolute; green at the starting commit).
- Gates 3 and 5: **no new findings relative to the recorded 2-finding baseline** at starting commit
  `b446e614602a0ad22dc5e506fc969d596274f958`, each gate run at its full scope with its exit status
  checked (never a stdout-diff-only comparison). The redeploy may legitimately clear both
  baselines by deploying the pre-existing source edit — a drop below baseline is an acceptable
  outcome, an increase is not.
- Gate 13: exits 0 (absolute; green at the starting commit) — no deployed-but-undeclared file and
  no ghost `context/index.json` row results from this task's edits.

---

## Reasoned Exclusions

- **Exit code 10 is deliberately NOT added to `orchestrate-cycle-postflight.sh`'s second
  `case "$commit_rc"` demotion arm (`2|3|4|5)`, plan-time line 2759).** Once nothing-to-commit and
  a genuine failure are distinguished, exit 10 does describe the condition that arm demotes on —
  a just-completed implement dispatch whose work is on disk, uncommitted. Adding it would
  nonetheless change which tasks get demoted to `[PARTIAL]`, a real behavior change with its own
  blast radius, and it is beyond the OWED text (which asks only that the two be distinguished at
  the source and that the clean case print no warning). Recorded here as a separable follow-up
  requiring its own measurement, not an oversight.
- **`test-resume-scan-nonconformance.sh`'s narrow guard regex is not repaired.** Its
  `nonconforming_phase_headings[[:space:]]*\|[[:space:]]*grep -q` pattern requires the function
  name to be followed immediately by the pipe, so it would not catch a real call like
  `nonconforming_phase_headings "$file" | grep -q .`. A pre-existing spot in an unrelated,
  already-shipped guard; out of scope, carried forward from the research report's own exclusion.
- **The two pre-existing gate 3 / gate 5 baseline findings are not cleared.** They are drift from
  another change's uncommitted source-store edit to `scripts/orchestrate-triage-classify.sh`,
  named in this dispatch's Dirty Tree Warning, which this dispatch's commits must never stage.

## Testing & Validation

- [ ] Zero bare positional tokens (`$1`, `$2`, `$3`, `$*`, `$@`) remain inside any fenced bash
      block of any core-extension `skills/**/SKILL.md` or `commands/*.md`.
- [ ] `skill-orchestrate/SKILL.md`'s Move 1 block guards `cycle_log` before every redirect, and
      its waiter contains no positional parameter.
- [ ] A description naming an absolute path yields a candidate retaining its leading slash, and
      that candidate survives the `[[ -e ]]` filter — proven by a fixture that FAILS against the
      pre-fix regex.
- [ ] `git-commit-scoped.sh` exits 1 for nothing-to-commit and 10 for a genuine failure; the
      postflight caller prints no warning for 1 and does print one for 10.
- [ ] `test-lint-state-writer-boundary.sh` passes 10 consecutive runs with no SIGPIPE-attributable
      failure.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the union of suites named
      across Phases 1-5>` exits 0.
- [ ] Gate 4 and gate 13 exit 0; gates 3 and 5 show no new findings against their recorded
      2-finding baselines.
- [ ] The deployed tree carries every one of this task's source-store edits.

## Artifacts & Outputs

- `specs/835_fix_orchestrate_and_task_creation_surface_defects/plans/01_fix-orchestrate-task-surface-defects.md` (this plan)
- Edited source-store files, as enumerated per phase above (9 files across Phases 1-5, plus 2
  contingency paths in Phase 3)
- A regenerated deployed `.claude/**` tree and a rewritten `.claude-extensions.json` (Phase 6)
- `specs/835_fix_orchestrate_and_task_creation_surface_defects/issues.jsonl` entries recorded as
  work proceeds
- A completion summary at `specs/835_fix_orchestrate_and_task_creation_surface_defects/summaries/01_*-summary.md`

## Rollback/Contingency

Each phase commits independently and touches a disjoint file set, so any single phase reverts
with `git revert <sha>` without disturbing the others. Phase 6's redeploy is idempotent and
regenerates from whatever source state is current, so reverting a source-store phase and
redeploying restores the prior deployed content.

If a rollback of uncommitted working-tree content becomes necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag for a deliberate whole-tree case — not a bare
precautionary `git-snapshot.sh` call. For an ordinary defensive checkpoint before risky work, use
`bash .claude/scripts/git-snapshot.sh --no-revert 835`, which is durable without reverting the
working tree.

The highest-risk single change is Phase 4's exit-code split, because it is externally observable.
If a caller is found to misclassify exit 10 after the fact, the minimal containment is to revert
Phase 4's `git-commit-scoped.sh` hunk alone (restoring the unconditional
`exit "$commit_exit"`), which returns every caller to today's conflated-but-known behavior while
leaving Phases 1-3 and 5 intact.
