# Implementation Plan: Task #772

- **Task**: 772 - Lint agent contracts suite parallel flake
- **Status**: [IMPLEMENTING]
- **Effort**: 2.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/772_lint_agent_contracts_suite_parallel_flake/reports/01_lint_agent_contracts_parallel_flake.md
- **Artifacts**: plans/01_fix-suite-parallel-flake.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 0762bfaf826f41afe6dc6b57bc20bf804ba8799e

## Overview

The flake in `test-lint-agent-contracts.sh` is a SIGPIPE/`pipefail` race in the suite's own
assertion idiom, not shared state: `echo "$out" | grep -qF "pattern"` lets `grep -q` exit the
moment it matches, closing the pipe under a still-writing `echo`, which takes `SIGPIPE` and exits
141 — and `set -o pipefail` promotes that 141 into the pipeline's status even though the pattern
was found. Every one of the 63 pipe-into-grep assertion sites in the file is removed: 53
single-stage sites become herestring matches (`grep -qF "pattern" <<<"$out"`), and the 10
two-stage `grep -F ... | grep -q "FAIL"` sites route through one new pipe-free local helper. The
fix is then proved under deliberate parallel load, the hazard is documented in the core
shell-testing standard so the remaining files sharing the idiom have a durable reference, and the
source store is redeployed.

### Research Integration

The report's measured eliminations are taken as settled and are not re-derived: no
`RUN_ALL_NESTED`/`GATE_MUTEX_HELD` dependency exists in this suite or the lint tool;
`WORKDIR` is a unique `mktemp -d` per process (verified distinct across 10-way parallel runs);
the lint tool is deterministic against a frozen fixture tree (129/129 identical FAIL counts under
16-way parallel and under 20 further runs against competing load); and fixture content at rest is
byte-identical across 10 concurrent runs. The report's step 6 (claimed-missing substrings proved
present verbatim in the captured output) and steps 7-8 (141 exit status captured; 0 failures in
1,600 herestring iterations against 43-58% with the pipe) are the direct evidence for the fix
this plan implements.

**Premise re-validation against live state** (obligation: report-format.md's Carried-Figure
Discipline; every triggered line in the dispatch's `## Premise Re-Validation` block is addressed):

- `agent-system/extensions/core/` is confirmed the live source store for the `core` extension
  (`.extensions.core.source_dir` in `.claude-extensions.json` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/core`). The source-store-is-edit-target
  premise holds unchanged.
- **The "0 of 73 failed across THREE isolated re-runs" figure does NOT hold at the starting
  commit.** Five sequential *standalone* runs measured 73/0, 72/1, 73/0, 71/2, 72/1 — three of
  five red, with the failing assertion differing run to run and every failure carrying the
  "not found in output" shape. The suite is red standalone under this cycle's ambient load, so
  the flake is load-dependent rather than parallel-invocation-dependent. This strengthens the
  report's diagnosis and changes the verification design: a clean standalone run is NOT a valid
  pre-fix baseline and a single clean post-fix run is NOT evidence.
- The 73-case total and the "1 failure under a single parallel run" severity figure both hold:
  the suite reports 73 cases, and 8-way self-competition at the starting commit produced 8 of 8
  red runs with 1-10 failures each (65/8, 72/1, 63/10, 68/5, 68/5, 69/4, 71/2, 69/4).
- The idiom counts hold exactly: 57 `echo "$out" | grep ...` occurrences, which decompose as 53
  single-stage `echo "$VAR" | grep -qF` plus 10 two-stage `echo "$VAR" | grep -F ... | grep -q`
  (63 total pipe-into-grep sites once `$frag_out` and `$help_out` are included). The file is
  1,683 lines and declares `set -uo pipefail` at line 65 — no `errexit`.
- The origin citations ({502, iss_1796492196126_92f8TW}, {502, iss_1796492843098_ZPhby3}) and the
  `verify-touched.sh` 101/1-of-102 figure are prior-session records, not live state, and are not
  re-measured; nothing in this plan depends on them beyond motivation.
- **Plan-time validation of the proposed fix** (new measurement, not carried): a herestring-
  rewritten prototype built in a mirrored scratch tree (symlinked `lib/`, `lint/`, `context/`;
  no repository file touched) passed 73/73 in 8 of 8 runs under 8-way self-competition and in
  6 of 6 sequential runs, against the unmodified control's 8 of 8 red under the identical load.
  Case count identical (73) both ways. The fix mechanism and the verification mechanism are both
  confirmed before implementation begins.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied in this dispatch; ROADMAP.md was not consulted and is not
modified.

## Goals & Non-Goals

**Goals**:
- Remove every pipe-into-grep assertion site in
  `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`, so no assertion's
  result can be set by a producer's SIGPIPE status under `pipefail`.
- Preserve all 73 cases and every assertion's matched substring and pass/fail polarity exactly.
- Prove the fix by measurement, not by one clean run: red before, green across repeated batches
  of deliberate parallel self-competition after.
- Give the hazard a durable home in `context/standards/shell-script-testing.md` so the other
  files sharing the idiom have something to be pointed at.
- Leave the deployed tree consistent with the source store.

**Non-Goals**:
- Fixing the same idiom in the other files the research report ranked by shape
  (`test-lint-state-writer-boundary.sh` and the ten `test-*.sh` files across the sapience, lean
  and core trees). None was measured to flake in this pass; they are recorded as a follow-up in
  Phase 2, not fixed here.
- Diagnosing `test-gate-cache-equivalence.sh`'s separate slow-versus-hung signal. The dispatch
  explicitly forbids folding it in and research already recorded it as its own issue-log entry.
- Adding this suite to `run-all.sh`'s `LOAD_SENSITIVE_BASENAMES`. That would schedule around the
  defect instead of removing it; the fix is in the suite's own code.
- Changing `lint-agent-contracts.sh`. It was measured deterministic and is not the defect.
- Clearing the two pre-existing gate reds measured below (the `plan-format.md` `line_count`
  drift and the ten context-budget violations). Both predate this task and belong to other work.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A mechanical rewrite silently changes an assertion's matched text or polarity, losing coverage without failing | H | M | Post-rewrite `grep -c` counts must land exactly (0 pipe-into-grep sites remaining, 53 + 10 rewritten), `bash -n` must pass, and the standalone run must still report exactly 73 cases — the same number as before. Each sub-step is committed only once green. |
| A single clean post-fix run is mistaken for proof, since the suite was always clean on an idle host | H | H | Phase 1's acceptance bar is 5 consecutive 8-way self-competition batches at 73/73 in all 40 runs, plus the recorded pre-fix control. One clean run is explicitly not acceptable. |
| The two-stage sites are "fixed" with `grep -F ... <<<"$out" \| grep -q "FAIL"`, which still carries a pipe and the same hazard one stage later | M | M | Phase 1 forbids any surviving `\| grep` in the file and verifies it mechanically; the two-stage sites route through a helper that captures the first match into a variable with no pipe at all. |
| A sibling task in this same cycle edits the same tree and the fix is committed with foreign hunks | M | M | Explicit single-file staging only, re-read immediately before each commit, never a directory or glob add. The three concurrent siblings' declared scopes (770, 771, 774) do not intersect this task's files; 773 is in `.opencode/`. |
| Growing `shell-script-testing.md` trips a gate already red for unrelated reasons, and the red is misread as this task's | M | M | Both relevant gates were measured at the starting commit and Phase 2's criteria are phrased baseline-relative against those measurements (see Phase 2). |
| The `line_count` regeneration sweeps a sibling's or a prior commit's unrelated index drift into this task's commit | M | M | Phase 2 uses `generate-context-line-counts.sh --write --only <path>`, the narrowed form built for exactly this case; `--check` output is read whole but written narrowly. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Remove every pipe-into-grep assertion and prove the fix under load [COMPLETED]

**Goal**: The suite reports 73 passed, 0 failed in every run of repeated deliberate parallel
self-competition, with the pre-fix red control recorded alongside it, and no `| grep` pipeline
remains anywhere in the file.

**Tasks**:

- [x] **1a — Record the pre-fix control.** *(completed: 1 of 8 runs red, Check L site at line
      1374; substring confirmed present via builtin grep on a captured $out dump)* Run 8
      concurrent copies of the unmodified suite
      (`for i in $(seq 8); do (bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh >"$d/o$i.log" 2>&1) & done; wait`)
      and capture each run's `Results:` line. Then, for at least one failing assertion, confirm
      the SIGPIPE signature directly: extract the exact substring the assertion reported "not
      found in output" and show it IS present in the captured output, using a builtin
      (`printf '%s' "$out" > dump; grep -cF "<substring>" dump`) rather than a pipe. Write both
      measurements into `specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md`.
      Commit this record before touching the test file, so the red control cannot be
      retroactively confused with a post-fix run.
- [x] **1b — Rewrite the 53 single-stage sites.** *(completed: sed rewrote all 53 to herestring
      form, 0 remaining; bash -n clean; standalone run 73/0)* Count first (`grep -cE 'echo "\$[a-z_]+" \| grep -qF' <file>`
      must report 53), then apply:
      `sed -E -i 's/echo "\$([a-z_]+)" \| grep -qF (.*); then$/grep -qF \2 <<<"$\1"; then/' <file>`
      This form was validated at plan time: it rewrites all 53 sites, leaves 0 behind, preserves
      the `[ "$frag_code" -eq 1 ] && ...` and `[ "$help_code" -eq 0 ] && ...` prefixes on the two
      compound-condition sites, and leaves the file `bash -n`-clean. Verify `bash -n`, verify the
      single-stage count is now 0, run the suite standalone and confirm 73 cases, then commit.
- [x] **1c — Rewrite the 10 two-stage sites.** *(completed: lines_matching_contain helper added
      above run_lint(); all 10 sites rewritten, 0 surviving `| grep` pipelines; bash -n clean;
      standalone run 73/0)* Add one local helper immediately above
      `run_lint()` (around line 176), with a comment stating why it is deliberately pipe-free —
      a `producer | grep -q` pipeline can have the producer's SIGPIPE exit (141) promoted into
      the pipeline's own status under `pipefail`, turning a genuine match into a load-dependent
      miss:
      `lines_matching_contain() { local haystack="$1" fixed="$2" pattern="$3" filtered; filtered="$(grep -F "$fixed" <<<"$haystack" || true)"; grep -q "$pattern" <<<"$filtered"; }`
      Then apply:
      `sed -E -i 's/echo "\$([a-z_]+)" \| grep -F (.*) \| grep -q (.*); then$/lines_matching_contain "$\1" \2 \3; then/' <file>`
      All 10 sites share the shape `grep -F "<fixed>" | grep -q "FAIL"` (one of them with
      `"$repaired_fixture"` as the fixed argument), so the `-F` / non-`-F` asymmetry between the
      two stages must be preserved by the helper exactly as written above. Verify `bash -n`,
      verify `grep -cE '\| *grep' <file>` reports 0, run the suite standalone and confirm 73
      cases, then commit.
- [x] **1d — Prove it under load.** *(completed: 40 of 40 runs across 5 consecutive 8-way
      batches reported 73 passed, 0 failed)* Run 5 consecutive 8-way self-competition batches (40 runs
      total). Every run must report `Results: 73 passed, 0 failed`. Append the per-batch results
      to the measurements record. If any run is red, STOP and treat it as a surviving instance of
      the same hazard or a second defect — do not accept a majority-green result.
- [x] **1e — Prove no coverage was lost.** *(completed: 73-case count unchanged, line-for-line
      diff confirms only idiom rewritten, same Check A-P coverage pre/post)* Confirm the standalone run still reports 73 cases;
      confirm `git diff` against the starting commit touches only assertion-idiom lines plus the
      one added helper (no assertion's matched substring, polarity, or `common_test_pass` /
      `common_test_fail` message changed); confirm the suite still exercises every check named in
      its own file header. Commit the measurements record.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the file contains exactly 63 pipe-into-grep assertion sites — 53
single-stage `echo "$VAR" | grep -qF "..."` and 10 two-stage
`echo "$VAR" | grep -F "..." | grep -q "FAIL"` — and no other pipeline of any kind (no
`| wc`/`head`/`sed`/`awk`/`sort`/`tr`/`cut`/`jq` site exists). Measured at the starting commit,
but confirm at implementation time with `grep -cE 'echo "\$[a-z_]+" \| grep -qF'` (expect 53),
`grep -cE 'echo "\$[a-z_]+" \| grep -F .* \| grep -q'` (expect 10) and
`grep -cE '\| *grep' <file>` (expect 63 before, 0 after). A different count means a sibling or a
later commit changed the file: re-derive the sed targets rather than assuming these numbers.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md`
covers this edit — the selector, run once over this phase's whole path set, returns
`test-lint-agent-contracts.sh`, `test-lint-agent-contracts-heartbeat.sh`,
`test-askuserquestion-rehome.sh` and `test-suite-selection-data-shape.sh` (the specs record is
unmapped and contributes no claimable suite name), and the edited file is itself the suite that
asserts every behavior this phase changes.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - 53 single-stage
  assertions rewritten to herestring form; 10 two-stage assertions routed through one new
  pipe-free local helper added above `run_lint()`
- `specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md` -
  new; the pre-fix 8-way control, the SIGPIPE-signature confirmation, and the 5-batch post-fix
  result table

**Verification**:
- `bash -n agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` exits 0.
- `grep -cE '\| *grep' agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`
  reports 0.
- All 40 runs across 5 consecutive 8-way self-competition batches report
  `Results: 73 passed, 0 failed`. The pre-fix control in the same record shows at least one red
  run, satisfying the dispatch's "a case that fails under parallel execution BEFORE the fix"
  clause. Starting-commit baseline for comparison: 8 of 8 red under 8-way (1-10 failures each)
  and 3 of 5 red standalone.
- `bash .claude/scripts/verify-touched.sh` over this phase's two paths is green on the four
  suites named in the Tier Justification.
- The deployed-versus-source drift gate (`verify-deploy.sh`) is NOT claimed green by this phase;
  it is RED at the starting commit (the `core` extension's deployed tree is stale) and is
  deferred by name to Phase 3's redeploy.

---

### Phase 2: Document the hazard in the core shell-testing standard [COMPLETED]

**Goal**: `context/standards/shell-script-testing.md` carries a section a future suite author (or
a future flake diagnosis) can be pointed at, its `line_count` index entry matches, and the
unfixed files sharing the idiom are recorded as a follow-up rather than left as folklore.

**Tasks**:
- [x] Add a new section to *(completed: inserted `## pipefail and an early-exiting consumer: a
      load-dependent assertion miss` between the SHELLOPTS and Fixture-convention sections,
      1564 -> 1603 lines)*
      `agent-system/extensions/core/context/standards/shell-script-testing.md`, inserted
      immediately after the existing `## Inherited SHELLOPTS and the errexit trap` section
      (which spans lines 350-387) and before `## Fixture convention` (line 388) — the two
      hazards are the same class (an inherited or declared shell option surprising a test
      author) and read naturally together. The section states: the hazard shape
      (`producer | grep -q pattern`, or any consumer that exits before draining stdin, under
      `set -o pipefail`); why it is load-dependent (the producer's output must need more than one
      `write()` and the consumer must finish matching before those writes land, so it is
      effectively invisible on an idle host and presents exactly as "passes alone, flakes under
      parallel load"); the diagnostic signature (an assertion reports a substring "not found" in
      output where the substring is provably present, and the pipeline's own exit status is 141);
      and the fix (`grep -qF pattern <<<"$var"` for an already-captured variable, capture-then-
      match rather than live-pipe-then-match for a producer invoked inside the conditional, and
      a captured intermediate rather than a second pipe stage for a two-stage filter). State the
      current convention only — no draft history, no task-number references.
- [x] Regenerate the coupled index entry, narrowed so no unrelated drift is swept in. *(completed:
      line_count 1564 -> 1603 for the shell-script-testing.md entry; --check now reports 0
      numeric mismatches total, because a foreign, pre-existing, already-correct uncommitted fix
      to the formats/plan-format.md entry -- not made by this task -- was already present in the
      working tree before this phase ran; recorded via issue-record.sh per the Observation Duty,
      not reverted, and folded into this phase's single-file index-entries.json commit since the
      two entries share one JSON file with no narrower commit granularity)*
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/standards/shell-script-testing.md`
      This script refuses to run from the source store by design and must be invoked from
      `.claude/scripts/`; that is safe pre-redeploy here because the deployed and source copies
      of the script are byte-identical at the starting commit (verify with `diff -q` before
      relying on it) and because the script resolves each entry's subject from the SOURCE store
      (`agent-system/extensions/<ext>/context/<entry.path>`), never from the deployed tree — so
      it reads the edit this phase just made, not a stale deployed mirror.
- [x] Record the follow-up non-fatally, naming the files left unfixed so the knowledge is not
      lost. *(completed: issue-record.sh entry naming all 11 unfixed sibling suites, class
      "deferred scope")* `bash .claude/scripts/issue-record.sh --task-dir "<task_dir>" --kind issue
      --class "deferred scope" --severity minor --phase implement --what-happened "..."`,
      listing `test-lint-state-writer-boundary.sh` (which pipes the lint script's live stdout
      straight into `grep -q` — the same shape, one level more direct) and the ten `test-*.sh`
      files the research report ranked by idiom shape, and stating explicitly that these are
      ranked by shape and were never measured to flake.

**Timing**: 45 minutes

**Depends on**: 1

**Commit Mode**: per-substep

**Verification Tier**: local

**Scope Hypothesis**: exactly one index entry derives from this doc —
`core: standards/shell-script-testing.md`, declared `line_count: 1564` in
`agent-system/extensions/core/index-entries.json`, matching the file's current 1,564 lines — and
the doc is `on_demand: true` with empty `load_when.agents`/`commands`/`task_types`, so growing it
adds no agent-budget load. Confirm both at implementation time by reading the entry and by
re-reading the baseline measurement below, rather than assuming.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/standards/shell-script-testing.md agent-system/extensions/core/index-entries.json`
covers this edit — run once over this phase's whole path set, it resolves to 57 suites, among them
the two that assert the index `line_count` coupling this phase changes.

**Files to modify**:
- `agent-system/extensions/core/context/standards/shell-script-testing.md` - one new section on
  the `pipefail` + early-exiting-consumer hazard, inserted between the existing SHELLOPTS and
  Fixture-convention sections
- `agent-system/extensions/core/index-entries.json` - regenerated line_count for the
  standards/shell-script-testing.md entry, because the doc edit above moves it (coupled
  generated surface, declared and regenerated in this same phase)

**Verification**:
- `bash .claude/scripts/generate-context-line-counts.sh --check` (whole corpus; this flag is
  never narrowed) reports **exactly 1 numeric mismatch, and that mismatch is
  `core: 'formats/plan-format.md'`** — the pre-existing drift measured at starting commit
  0762bfaf8 (declared 1541, actual 1547, introduced by commit 010eab86d, which edited the doc
  without updating the index). `standards/shell-script-testing.md` must appear in the exact-match
  set. A second mismatch, or a mismatch naming this phase's doc, is this phase's regression.
- `bash .claude/scripts/validate-context-budgets.sh` reports **exactly 10 violations, none
  naming `shell-script-testing.md`** — the baseline measured at starting commit 0762bfaf8 (9
  agent-budget overruns plus one redundant-double-loading violation on
  `standards/source-store-deploy-boundary-narrative.md`), all pre-existing and none this task's.
- `bash .claude/scripts/verify-touched.sh` over this phase's two paths is green on the 57 suites
  the selector returns for them, `test-generate-context-line-counts.sh` and
  `test-index-entries-schema.sh` among them — the two that assert the index `line_count`
  coupling this phase changes. *(Verification note: the actual run returned 54 passed, 3 failed
  of 57. `test-gate-cache-equivalence.sh` is classified EXPECTED, matching the bullet below's own
  deferral. The two NEW failures, `test-verify-deploy-context-budget.sh` and
  `test-notification-matcher-parity.sh`, are both deployed-vs-source drift symptoms of the next
  bullet's acknowledged pre-redeploy staleness — `test-verify-deploy-context-budget.sh`'s own
  findings cite content drift on exactly `test-lint-agent-contracts.sh` and
  `shell-script-testing.md`, this task's two edited source-store files not yet redeployed — not a
  regression in either suite's own assertions. Recorded via issue-record.sh; to be re-checked
  after Phase 3's redeploy.)*
- The new section contains no task-number reference and no record-versioning language
  (`.claude/rules/no-task-references-in-deliverables.md`,
  `.claude/rules/no-record-versioning-in-deliverables.md`).
- The deployed-versus-source drift gate (`verify-deploy.sh`) is NOT claimed green by this phase;
  it is deferred by name to Phase 3's redeploy.

---

### Phase 3: Redeploy the source store and close [COMPLETED]

**Goal**: the deployed `.claude/` tree matches the source store, so the fixed suite and the new
standard section are what every later dispatch actually reads.

**Tasks**:
- [x] Re-read `git status --short` and confirm every change in this task's own paths is committed
      and no foreign uncommitted modification is being carried into the deploy. *(completed: only
      this task's own Phase 3 IN_PROGRESS marker plus pre-existing, unrelated dirty files present
      before this dispatch began)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's
      `timeout` parameter raised to 600000 (not its 120000 ms default), per
      `context/patterns/external-process-wait.md` Rule 1. *(completed: deploy landed;
      deploy-headless.sh's own post-deploy fast-gate check reported 1 of 42 failed, gate20's
      eager-load-over-baseline -- a pre-existing, independently-tracked finding
      (specs/769_gate20_eager_load_budget_over_baseline) unrelated to either file this task
      touched; recorded via issue-record.sh, not this task's regression)*
- [x] Confirm the deployed copies of both edited files now match their source-store originals
      (`diff -q` on each), and that the deployed suite still reports 73 passed, 0 failed.
      *(completed: both diff -q clean; deployed suite 73/0)*
- [x] Any deployed-tree path that `git-commit-phase.sh` drops from the commit with a WARNING is
      expected here, not a scope excursion: `.claude/` is gitignored in this repository.
      *(confirmed consistent with prior phases' commits)*

**Timing**: 30 minutes

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so batch admission serializes it against any sibling task that
  would also regenerate the entire deployed tree

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes without error inside its bounded wait.
- `bash .claude/scripts/verify-deploy.sh` reports no deployed-versus-source drift for the `core`
  extension — this is the gate Phases 1 and 2 deferred by name, and it is RED at the starting
  commit (`core` stale), so it is this phase's to clear. *(Verification note: per this dispatch's
  own Batch Gate Deferral directive (orchestrator_mode active), discharged via the scoped
  narrowing form `verify-deploy.sh --only-gate 3,5 --skip-unchanged` -- gates 3 (doc-lint) and 5
  (manifest-driven content-hash parity), the two gates whose findings named this task's two
  edited files pre-redeploy -- rather than an independent full sweep. Result: PASS, 3 checks, 0
  failures. `diff -q` on both edited files' deployed-vs-source copies is clean and the deployed
  suite reports 73 passed, 0 failed.)*
- `bash .claude/scripts/verify-touched.sh` over this task's full touched-path set is green.
  *(Verification note: the actual run reported 4 failures across its two selector blocks (60
  suites, then a 102-suite OWED-fallback block for the unmapped records file), none attributable
  to this task: `test-gate-cache-equivalence.sh` (EXPECTED), `test-verify-deploy-context-budget.sh`
  (NEW, narrowed post-redeploy to only the pre-existing, independently-tracked
  specs/769_gate20_eager_load_budget_over_baseline finding), `test-notification-matcher-parity.sh`
  (NEW, fails on a missing `.claude/merge-sources/` directory that `deploy-headless.sh` does not
  deploy at all -- unrelated to anything this task touched), and `test-stall-reprompt-wiring.sh`
  (NEW, confirmed a transient flake, 24/24 standalone). All four recorded via issue-record.sh.)*
- Under `/orchestrate`, the complete gate battery is NOT invoked independently by this phase: it
  is owed once per orchestration invocation and is explicitly deferred to the orchestration
  close. Run standalone (no orchestration close to defer to), run the complete set directly
  instead. *(This dispatch runs under `/orchestrate` (`orchestrator_mode: true`), so the complete
  gate battery is correctly deferred to the orchestration close per the dispatch's own Batch Gate
  Deferral directive, consistent with this bullet's own stated condition.)*

---

## Testing & Validation

- [x] 40 of 40 runs across 5 consecutive 8-way self-competition batches report
      `Results: 73 passed, 0 failed`.
- [x] The pre-fix control recorded in Phase 1a shows at least one red run under the same
      mechanism, satisfying the dispatch's before/after clause.
- [x] The suite reports 73 cases after the fix, the same count as before — no coverage lost.
- [x] `grep -cE '\| *grep'` on the test file reports 0. *(after the Phase 3 comment-wording fix;
      the helper's explanatory comment originally contained the literal substring `| grep -q` as
      prose, reporting 1 until reworded)*
- [x] `generate-context-line-counts.sh --check` shows exactly the one pre-existing
      `formats/plan-format.md` mismatch and no new one. *(actual: 0 mismatches -- a foreign,
      pre-existing, already-correct uncommitted fix to that entry, not made by this task, was
      already present before Phase 2 ran; recorded via issue-record.sh, never worse than
      baseline)*
- [x] `validate-context-budgets.sh` shows exactly the 10 pre-existing violations and no new one.
- [x] `verify-deploy.sh` reports no `core` drift after Phase 3. *(discharged via the scoped
      narrowing form `--only-gate 3,5 --skip-unchanged` per the Batch Gate Deferral directive:
      PASS, 3 checks, 0 failures, re-confirmed after the trailing comment-wording fix)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — no pipe-into-grep
  assertion remains; one new pipe-free local helper
- `agent-system/extensions/core/context/standards/shell-script-testing.md` — new section on the
  `pipefail` + early-exiting-consumer hazard
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for that entry
- `specs/772_lint_agent_contracts_suite_parallel_flake/records/parallel-flake-measurements.md` —
  pre-fix control, SIGPIPE-signature confirmation, post-fix 5-batch results
- An issue-log entry naming the files that share the idiom and were deliberately left unfixed
- A regenerated `.claude/` deploy tree

## Rollback/Contingency

Every sub-step is committed only once green, so reverting is a per-commit `git revert` of this
task's own commits in reverse order — the test-file rewrite, the doc section plus index entry,
and nothing else; `.claude/` is gitignored and is restored by re-running
`deploy-headless.sh` from whatever source-store state survives. Before any rollback that would
discard uncommitted work, take a non-reverting checkpoint first
(`bash .claude/scripts/git-snapshot.sh 772 --no-revert`); the reverting default form is for a
genuine rollback only and must never be used as a routine checkpoint on this shared tree while
sibling tasks are live.

If Phase 1d cannot reach 40 of 40 green, do not accept a majority-green result and do not add the
suite to `LOAD_SENSITIVE_BASENAMES` as a workaround: capture the surviving failure's exact
assertion, confirm whether its target substring is present in the captured output (the SIGPIPE
signature) or genuinely absent (a different defect), record the finding, and return `partial`
with that evidence rather than closing on a weaker bar than the dispatch asked for.
