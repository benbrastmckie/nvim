# Research Report: Task #605

**Task**: 605 - Flag an advisory known-failures roster row whose named suite now passes
**Started**: 2026-12-15T00:00:00Z
**Completed**: 2026-12-15T00:00:00Z
**Effort**: medium
**Dependencies**: Task 476, Task 523, Task 586, Task 604
**Sources/Inputs**: - Codebase read (`run-all.sh`, `known-failures.txt`, `shell-script-testing.md`, `test-run-all-failure-reporting.sh`, `test-gate8-expected-new-distinction.sh`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- `run-all.sh` already builds the exact inverse data the new check needs: `FAILED_SUITE_NAMES`
  is populated at two PASS/FAIL-branch sites. Adding a parallel `PASSED_SUITE_NAMES` array at
  the corresponding PASS branches (sequential `~line 901`, parallel `~line 1139`) gives "did this
  roster row's suite run and pass" for free, with no new scanning or re-run logic.
- The "passed vs. not run" distinction the dispatch insists on falls out automatically from this
  site choice: a narrowed-out, skipped, or still-failing suite never enters `PASSED_SUITE_NAMES`,
  so it is structurally impossible for the check built this way to false-positive a not-run suite.
- A second, independent dimension (dangling `specs/`-rooted path citations in a roster row's
  `reason` field) needs one new thing the current parse loop discards: the `reason` field itself,
  currently read into `_kf_reason` and dropped. Capturing it into a `KNOWN_FAILURE_REASON` map
  keyed the same way as `KNOWN_FAILURE_CATEGORY` is the matching site for this second check.
- A real, load-bearing constraint governs ANY new output this task adds: the verdict-line
  extraction contract (`shell-script-testing.md`) forbids the literal token `[FAIL]` anywhere in
  non-blocking advisory output, because Gate 8 greps for it. Both new checks' output lines must
  honor this, exactly as the existing EXPECTED/NEW roster annotation already does.
- Live roster state has drifted again since the dispatch description was written: it now carries
  exactly 2 rows (`test-run-all-parallel.sh`, `test-gate-cache-equivalence.sh`), not the 3 or 4
  the description's "CURRENT ROSTER STATE" / "CORRECTION" sections claim. This does not change
  scope — recorded as an issue, not acted on.
- Existing test infrastructure (`test-run-all-failure-reporting.sh`'s mktemp-fixture-with-a-copy-
  of-the-real-run-all.sh pattern) is the natural site for this task's own regression coverage; no
  new test harness pattern is needed.

## Context & Scope

Researched the missing mechanism described in task 605: `run-all.sh` classifies a *failing*
suite against `scripts/tests/known-failures.txt` (EXPECTED vs. NEW) but has no code path that
walks the roster itself to ask whether a *listed* suite is still actually failing. The task adds
that inverse check, plus (per an amendment baked into the dispatch) a second, independently-
motivated check: whether a `specs/`-rooted path a roster row's `reason` text cites still resolves
on disk.

Both checks are advisory-only by explicit requirement: neither may change the exit code of an
otherwise-green run absent an explicit, not-yet-decided opt-in, mirroring `--fail-on-new`'s own
posture (annotation unconditional; only the exit-code consequence is flag-gated).

## Findings

### Codebase Patterns

**Where `KNOWN_FAILURE_CATEGORY` is built** (`agent-system/extensions/core/scripts/tests/run-all.sh:560-569`,
not the dispatch-cited `~538-547` — line numbers have drifted since the description was written):

```bash
KNOWN_FAILURES_FILE="$SCRIPT_DIR/known-failures.txt"
MANIFEST_PRESENT=false
declare -A KNOWN_FAILURE_CATEGORY=()
if [ -f "$KNOWN_FAILURES_FILE" ]; then
  MANIFEST_PRESENT=true
  while IFS='|' read -r kf_base kf_category _kf_reason _kf_owner; do
    [ -n "$kf_base" ] || continue
    case "$kf_base" in \#*) continue ;; esac
    KNOWN_FAILURE_CATEGORY["$kf_base"]="$kf_category"
  done < "$KNOWN_FAILURES_FILE"
fi
```

`_kf_reason` (field 3) is already parsed, then discarded by convention (leading underscore =
intentionally unused). The dangling-path check needs this field; the fix is to stop discarding
it — capture it into a new `KNOWN_FAILURE_REASON["$kf_base"]="$kf_reason"` map (rename the loop
variable to drop its underscore once it's used) in this same loop. No new file-parsing work is
needed; this is the single existing parse site for the whole file.

**Where failures are classified today** (`run-all.sh:1168-1184`, roughly matching the dispatch's
cited `~966-988`):

```bash
EXPECTED_COUNT=0
NEW_COUNT=0
declare -a FAILED_SUITE_STATUS=()
for _failed_name in "${FAILED_SUITE_NAMES[@]}"; do
  _failed_base="$(basename "$_failed_name")"
  if [ -n "${KNOWN_FAILURE_CATEGORY[$_failed_base]:-}" ]; then
    FAILED_SUITE_STATUS+=("EXPECTED"); EXPECTED_COUNT=$((EXPECTED_COUNT + 1))
  else
    FAILED_SUITE_STATUS+=("NEW"); NEW_COUNT=$((NEW_COUNT + 1))
  fi
done
```

This walks `FAILED_SUITE_NAMES` (populated at exactly two sites: the sequential FAIL branch at
`run-all.sh:907` and the parallel FAIL branch at `run-all.sh:1145`) and probes
`KNOWN_FAILURE_CATEGORY` per failing suite. **There is no `PASSED_SUITE_NAMES` array today** —
the two corresponding PASS branches (`run-all.sh:901` sequential, `run-all.sh:1139` parallel)
only increment `PASS_COUNT`; they never record *which* suites passed. Adding
`PASSED_SUITE_NAMES+=("$suite_name")` / `PASSED_SUITE_NAMES+=("$suite")` at those two sites,
mirroring `FAILED_SUITE_NAMES`'s own shape exactly, is the minimal addition needed. The stale-row
check then becomes: for each key in `KNOWN_FAILURE_CATEGORY`, is that basename present (by
basename match, same `basename "$x"` normalization `FAILED_SUITE_NAMES` already uses) in
`PASSED_SUITE_NAMES`? If yes, the row is stale.

**Why "passed vs. not run" is automatically correct at this site.** A suite excluded by
`--only`/`--class`/`--tag`/`--cost-class` narrowing never enters the final `SUITES` array at all
(filtering happens before `TOTAL_DISCOVERED` is computed, per the file's own header comment), so
it can never reach either PASS branch and never enters `PASSED_SUITE_NAMES`. A suite that is
`[SKIP]`ped (missing exec bit, or a source-store-required suite skipped in a consumer repo) also
never reaches a PASS branch. Only a suite that actually ran via `timeout ... bash "$suite"` and
exited 0 lands in `PASSED_SUITE_NAMES`. This means the load-bearing predicate the dispatch
insists on (PASSED, not merely NOT-FAILING) is satisfied by construction, not by an extra
condition someone has to remember to add — the two PASS branches are the *only* way into the new
array.

**Skip/narrow interaction confirmed by direct read**, not just inference: `run-all.sh`'s own
header states filtering "happens before `TOTAL_DISCOVERED` is computed and every downstream
mechanism inherits it for free, same as `--only`'s own site" (lines 155-159), and the SKIP
branches (sequential `~875-890`; parallel `SUITE_RESULT[i]="SKIP"` at `~1083`, consumed at
`~1133-1136`) are structurally disjoint from both PASS branches.

### Dangling-path-citation check: field and regex considerations

The amendment's measured instance — `test-gate-cache-equivalence.sh`'s roster row — cites
`specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md` twice in the
live file: once in the `reason` field ("A prior triage (specs/170_.../02_corpus-triage-
ledger.md) already names this exact suite...") and once in the `owner` field ("needs-owner
(specs/170_.../02_corpus-triage-ledger.md is the existing triage home...)"). Confirmed:

```
$ ls specs/170_isolate_shell_suites_from_host_state          # absent
$ ls specs/archive/170_isolate_shell_suites_from_host_state  # present
$ ls specs/archive/170_isolate_shell_suites_from_host_state/reports/
01_ambient-host-state-audit.md  02_corpus-triage-ledger.md
```

The dispatch's `SCOPE OF THE PATH CHECK` explicitly restricts the check to the `reason` field
only. For this specific row that restriction does not cause a miss, because the citation also
independently appears in `reason` — but it is a real scope decision worth flagging for planning:
a future row that cites a stale path *only* in `owner` would go undetected under a reason-only
scope. Worth naming explicitly in the plan rather than silently assuming full coverage.

A naive `specs/[A-Za-z0-9_./-]+` extraction regex against the live file also matches
`specs/state.json` (in the `test-gate-cache-equivalence.sh` reason text, describing what the
suite's own fixture checks out — not a triage-home citation). That path happens to resolve
today, so it would not false-flag, but it demonstrates the regex is not narrowly "task-artifact
path" shaped — it is a generic `specs/`-rooted path matcher. This is fine and matches the
dispatch's own scope statement ("Validate `specs/`-rooted path citations... flag a cited path
that does not exist on disk") — existence is the only test that matters, not whether the path
looks like a task directory. The archive-sibling suggestion is a second, additional step only
when the un-resolved path's component after `specs/` looks like a task directory (i.e., when
`specs/archive/<same-suffix>` resolves).

Trailing-punctuation handling is already clean in the measured instance: a character class of
`[A-Za-z0-9_./-]` naturally stops before a literal `)`,  `,`, or `.` used as sentence punctuation
(verified directly: `grep -oE 'specs/[A-Za-z0-9_./-]+' known-failures.txt` returns the two clean
paths with no trailing parenthesis). A `.` immediately followed by `md)` is retained correctly
because `.` is in the class and the extraction is greedy up to the first non-class character,
which is the closing paren. This should still be spot-checked again at implementation time
against whatever final reason-field prose exists then, since roster rows are free-form prose.

### Advisory-output constraint (verdict-line extraction contract)

`shell-script-testing.md`'s own "End-of-run failure roster and the known-failures baseline" and
"Verdict-line extraction contract" sections state two hard constraints that bind both new
checks' output:

1. **Never emit the literal token `[FAIL]`** in the new advisory line(s). `run-all.sh` already
   carries a standing "CRITICAL CONSTRAINT" comment near its roster-block emission for exactly
   this reason: `verify-deploy.sh`'s Gate 8 folds every `grep -F '[FAIL]'` hit into a `FINDING
   gate8` row, so output using that token would silently create phantom findings.
2. **Gate 8 reads only two signals from `run-all.sh`'s captured output today**: the exit code,
   and whether the `[run-all] Failing suites (` header is present. A new, separately-worded
   advisory line (for either staleness check) is therefore invisible to Gate 8 unless Gate 8 is
   also updated to recognize it — which the dispatch does not ask for. This is worth flagging as
   an explicit non-decision for planning: ship the advisory purely as `run-all.sh`-level output
   (out of Gate 8's scope, as scoped), or also wire a non-blocking `WARN-FINDING gate8` surface
   the way the all-EXPECTED case already does via `warn_advisory()`. The dispatch's own framing
   ("a stale-row report must stay a REPORT, not become a new failure mode") is satisfied either
   way; the open question is purely visibility, not correctness.

### Existing precedent for the output's own posture (unconditional vs. opt-in)

`--fail-on-new` is instructive precedent, not a template to copy verbatim: its *annotation*
(`(EXPECTED)`/`(NEW)` on each roster entry, the trailing `(E expected, X NEW)` tally clause) is
always printed whenever a manifest is present — unconditional. Only the *exit-code* consequence
is behind the `--fail-on-new` opt-in flag. The same split (unconditional reporting, opt-in
exit-code impact) is directly reusable for both new checks and requires no new flag at all for
the reporting half — only if the plan decides staleness should ever be able to fail a run would a
new opt-in flag (e.g. `--fail-on-stale-roster`) be needed. The dispatch leaves this ruling open
for the plan phase; this precedent is the strongest naturally-occurring answer found in the
codebase.

### Test coverage site

`test-run-all-failure-reporting.sh` already exercises exactly the fixture shape the new checks
need: a `mktemp` WORKDIR holding a copy of the real `run-all.sh` plus synthetic fixture suites and
a fixture-local `known-failures.txt`, with existing case sets for the missing-manifest case,
mixed EXPECTED/NEW classification, and the byte-identical-tally-prefix invariant. New cases
("a fixture-local roster row names an all-green fixture suite -> stale warning fires, exit stays
0" and "the same roster row, but the suite is excluded via `--only` -> no stale warning") fit
directly into this file's existing case-set structure with no new harness needed.
`test-gate8-expected-new-distinction.sh`'s separate fixture-repo pattern (a full copied
`run-all.sh` + sibling `known-failures.txt` under its own temp tree) is the matching site if the
plan decides to also wire Gate 8 visibility (see the open question above).

A separate, unrelated `test-lint-source-store-suite-roster.sh` exists in the same directory but
tests a *different* "roster" (`lint-source-store-suite-roster.sh`'s suite-discoverability
allowlist) — a naming coincidence, not an overlap, confirmed by reading its header.

### Generated/Derived Companion Surfaces

- `.claude/scripts/tests/run-all.sh` and `.claude/scripts/tests/known-failures.txt` are deployed
  mirrors of `agent-system/extensions/core/scripts/tests/{run-all.sh,known-failures.txt}`,
  regenerated by `deploy-headless.sh` from the source store. Per the dispatch's own instruction,
  edits land only at the source-store path; the deployed copy is refreshed by running
  `deploy-headless.sh` after the edit, not hand-edited.
- `.claude/context/standards/shell-script-testing.md` is the equivalent deployed mirror of
  `agent-system/extensions/core/context/standards/shell-script-testing.md`; same rule applies.
- No `coupled_generated_surfaces` entry is declared in `.claude-extensions.json` for this area
  (checked: the key is absent), so there is no additional mechanical trigger-glob to consult
  beyond the source-store/deploy pairing already named in the dispatch.

### External Resources

Not applicable — this is a pure codebase-internal mechanism addition; no external library or
documentation was consulted.

## Recommendations

1. **Site**: implement both checks inside `run-all.sh`'s existing post-run classification block
   (after the current EXPECTED/NEW loop, ~line 1184), not as a standalone scanner — exactly as
   the dispatch directs, and now concretely confirmed as the only site holding both halves.
2. **Stale-row ("now passes") check**: add `PASSED_SUITE_NAMES` at the two PASS branches
   (`run-all.sh:901`, `:1139`); after the existing EXPECTED/NEW loop, iterate
   `"${!KNOWN_FAILURE_CATEGORY[@]}"` and flag any key present (by basename) in
   `PASSED_SUITE_NAMES`.
3. **Dangling-path check**: capture `reason` into `KNOWN_FAILURE_REASON` in the existing parse
   loop; after parsing, for each reason string extract `specs/[A-Za-z0-9_./-]+` tokens, test `-e`
   on each, and when absent additionally probe a `specs/archive/`-prefixed sibling to suggest the
   fix. Scope this to the `reason` field only, per the dispatch, and note the owner-field blind
   spot explicitly in the output's own header comment so it is a documented limitation, not a
   silent gap.
4. **Output discipline**: never emit the literal token `[FAIL]`; keep both checks' output
   unconditional-but-non-blocking (report always when a manifest is present and a hit exists;
   change exit code only behind a not-yet-named opt-in flag, mirroring `--fail-on-new`'s own
   split between always-on annotation and opt-in exit consequence).
5. **Gate 8 visibility**: treat as an explicit open decision for the plan, not a default — either
   ruling (leave purely at `run-all.sh` level, or also surface via `warn_advisory()`-style
   `WARN-FINDING gate8`) satisfies the dispatch's "report, not new failure mode" requirement.
6. **Tests**: extend `test-run-all-failure-reporting.sh` with stale-row cases (full-corpus pass,
   narrowed-run non-flag case) and dangling-path cases (missing path, missing path with an
   existing archive sibling, resolving path) rather than building a new test file.
7. **Docs**: once the check lands, add a short subsection to `shell-script-testing.md`'s existing
   "End-of-run failure roster and the known-failures baseline" area describing the new checks —
   this is the same file the dispatch already names as shared territory with tasks 511/523/the
   prerequisite fixture-drift-lint task, so keep the addition narrowly scoped to this task's own
   checks.

## Decisions

- No implementation decisions were made during research; the two open rulings the dispatch
  explicitly defers to planning (unconditional-warning vs. opt-in-flag posture; Gate 8 visibility
  or not) are left open above as recommendations with a reasoned default, not pre-decided.

## Risks & Mitigations

- **Risk**: a regex-based `specs/`-path extractor over free-form prose is inherently fragile
  (punctuation boundaries, future rows with differently-shaped citations).
  **Mitigation**: scope strictly to the stated character class and the `reason` field only (per
  dispatch), and add both a no-citation and a trailing-punctuation test case to the regression
  suite so a future prose change that breaks extraction is caught immediately rather than
  silently under- or over-matching.
- **Risk**: adding `PASSED_SUITE_NAMES` at both PASS branches touches the same two code regions
  (`run-all.sh:901`, `:1139`) task 586 (the standing suite/gate wall-clock cost consumer) also
  edits per the dispatch's own territory section, and task 476 adds roster rows (opposite
  direction). **Mitigation**: the dispatch already resolves this as a sequencing concern via
  `Depends on` (tasks 476, 523, 586, 604 all precede this one) — no action needed beyond
  re-reading `run-all.sh` immediately before editing, per the standard concurrent-siblings
  discipline.
- **Risk**: `owner`-field-only path citations (a row whose only citation sits in `owner`, not
  `reason`) are structurally outside this check's stated scope and would go undetected.
  **Mitigation**: documented explicitly above and recommended for an explicit scope note in the
  shipped code's own comment, so it reads as a documented boundary, not a silent gap discovered
  later the same way this task's own motivating instance was discovered.

## Context Extension Recommendations

- **Topic**: known-failures.txt roster staleness checks (both dimensions).
- **Gap**: `shell-script-testing.md`'s "End-of-run failure roster and the known-failures
  baseline" section documents the EXPECTED/NEW failure-side classification in detail but has no
  section at all for a passed-row or dangling-citation check, because neither exists yet.
- **Recommendation**: once implemented, add a short subsection there (not a new standalone file)
  describing both new checks, their unconditional-but-non-blocking posture, and the owner-field
  scope boundary — consistent with this file's own stated preference for one source of truth
  rather than a duplicated prose list.

## Appendix

- Search queries / commands used: `grep -n "FAILED_SUITE_NAMES\|KNOWN_FAILURE_CATEGORY\|fail-on-new\|..."`
  against `run-all.sh`; `awk -F'|' '...' known-failures.txt` (field-count check); `grep -oE
  'specs/[A-Za-z0-9_./-]+' known-failures.txt`; direct `ls` checks confirming the archived vs.
  live path for `specs/170_isolate_shell_suites_from_host_state`; `jq` reads of
  `.claude-extensions.json` (`core.source_dir`, `coupled_generated_surfaces`).
- References: `agent-system/extensions/core/scripts/tests/run-all.sh`,
  `agent-system/extensions/core/scripts/tests/known-failures.txt`,
  `agent-system/extensions/core/context/standards/shell-script-testing.md`,
  `agent-system/extensions/core/scripts/tests/test-run-all-failure-reporting.sh`,
  `agent-system/extensions/core/scripts/tests/test-gate8-expected-new-distinction.sh`,
  `agent-system/extensions/core/scripts/tests/test-lint-source-store-suite-roster.sh`.
