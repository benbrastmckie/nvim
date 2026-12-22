# Research Report: Task #757

**Task**: 757 - Fix backlog-prompt-filter.sh passing its proposals document as a command-line argument, which exceeds MAX_ARG_STRLEN and fails the filter closed on any mature backlog
**Started**: 2026-12-15T09:23:00Z
**Completed**: 2026-12-15T10:05:00Z
**Effort**: small (single-file, single-hunk fix plus one new regression-test case)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/backlog-prompt-filter.sh` (full read)
- Codebase: `agent-system/extensions/core/scripts/audit-task-proposals.sh` (sibling audit, lines 200-515)
- Codebase: `agent-system/extensions/core/scripts/backfill-file-scope.sh` (sibling audit)
- Codebase: `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` (existing suite structure, fixture corpus)
- Codebase: `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` (Corroboration Bar design intent)
- Live measurement: `getconf PAGE_SIZE` / `getconf ARG_MAX` on this machine
- Live reproduction: synthetic oversized proposals document run against the unmodified script, then against a locally patched copy (both executed from this repository, no files left behind)
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- The defect is confirmed exactly as described: `backlog-prompt-filter.sh:295` passes its whole proposals document via `--argjson proposals "$PROPOSALS_DOC"`, which places the full JSON text on argv and is bounded by Linux's fixed, non-configurable `MAX_ARG_STRLEN` (32 * `PAGE_SIZE` = 131072 bytes on this machine), not by `ARG_MAX` (2097152 bytes here). Raising `ulimit` cannot fix this.
- **Live-reproduced**: a synthetic proposals document of 142,766 bytes (argv payload) fed to the unmodified script fails exactly as the symptom states: `jq: Argument list too long`, caught by the script's own `$? -ne 0` check, exit 2, fail-closed, zero stdout.
- **Fix verified working**: a locally patched copy (never committed to the repo) that swaps `--argjson proposals "$PROPOSALS_DOC"` for `--slurpfile proposals_arr <(printf '%s' "$PROPOSALS_DOC")` and `$proposals[] as $entry` for `$proposals_arr[0][] as $entry` processes the identical 142,766-byte document with exit 0 and well-formed `prompt_worthy_verdicts`/`counts` output (`{"corroborated":600,"weakly_corroborated":0,"uncorroborated":0}` on the synthetic fixture). This is the same pattern the same invocation already uses for `live_arr`/`archive_arr` two lines below.
- **Sibling audit (as the task description requested)**: `audit-task-proposals.sh:502` has the textually identical pattern (`--argjson proposals "$PROPOSALS_JSON"`), but its `$PROPOSALS_JSON` is built (lines 204-235) from a single caller-supplied proposal (title/description/file_scope/id) and stays small regardless of backlog size — it is not exposed to this failure mode in practice, though it is the same latent defect class and should be fixed for consistency/defense-in-depth while the file is already open. `backfill-file-scope.sh:237` (`--argjson updates "$UPDATES_JSON"`) accumulates one small file-path array per backfilled task across the WHOLE backlog and is a much lower-probability second instance of the same class (a one-time migration utility, and its payload is just paths, not full verdict objects) — worth a one-line mention in the plan but not necessarily a required fix.
- A regression test fits naturally into the existing `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` suite, which already has a `run_filter()` helper and a synthetic fixture corpus; no new test infrastructure is needed, only a new fixture case with an oversized NDJSON document and an `exit 0` assertion.
- The "WORTH CONSIDERING" suggestion (distinguish "the filter could not run" from "the filter ran and found everything prompt-worthy" in what callers see) is viable but is a judgment call for planning, not something this research resolves — see Risks & Mitigations.

## Context & Scope

Scope was exactly the dispatch's own description: confirm the root cause, confirm the measured
threshold, confirm the suggested fix actually resolves the symptom without regressing the small-
document path, and audit sibling scripts for the same defect class. No implementation was
performed — this is the research phase only. The landing target was already fixed by the
dispatch (`agent-system/extensions/core/scripts/backlog-prompt-filter.sh`, source store; the
deployed `.claude/scripts/` copy regenerates from it), so no separate landing-target search was
needed.

## Findings

### Codebase Patterns

- **Confirmed root cause** (`agent-system/extensions/core/scripts/backlog-prompt-filter.sh:294-300`):
  ```
  RESULT="$(jq -c -n \
    --argjson proposals "$PROPOSALS_DOC" \
    --slurpfile live_arr <(printf '%s' "$LIVE_DOC") \
    --slurpfile archive_arr <(printf '%s' "$ARCHIVE_DOC") \
    ...
  ```
  `$PROPOSALS_DOC` is the full `jq -cs '.'`-slurped NDJSON input (line 131) — it scales with
  however many proposal/verdict objects the caller piped in, which in turn scales with the live
  backlog size (`audit-task-proposals.sh` emits one such object per candidate record it compares
  against). `live_arr`/`archive_arr` two lines below already use `--slurpfile` with process
  substitution (`<(printf '%s' "$LIVE_DOC")`), which passes only a short `/dev/fd/N` path on
  argv — no size ceiling. `--argjson` has no such indirection; the full string lands on argv.

- **Threshold corroborated on this machine**:
  ```
  $ getconf PAGE_SIZE   → 4096
  $ getconf ARG_MAX     → 2097152
  32 * 4096 = 131072    (MAX_ARG_STRLEN, fixed, not configurable via ulimit)
  ```
  `ARG_MAX` (2097152) is sixteen times larger and is not the binding constraint — consistent with
  the dispatch's BimodalLogic measurement citing the identical two figures. Anyone diagnosing from
  the literal error text (which says nothing about argument *count* vs. *per-argument length*)
  would reasonably but wrongly reach for `ulimit -s`/`ulimit -a`; neither affects
  `MAX_ARG_STRLEN`.

- **Live reproduction, unmodified script**: a synthetic 600-verdict proposals document (argv
  payload 142,766 bytes once slurped to a single `-c` line, well above 131072) piped into the
  unmodified script, from this repository root, failed exactly as described:
  ```
  ERROR: backlog-prompt-filter.sh: internal jq error -- fail CLOSED: ...jq: Argument list too long
  exit: 2
  ```
  This is the identical failure signature the task description quotes
  (`jq: Argument list too long`), the identical fail-closed exit code (2), and the identical
  zero-stdout behavior — reproduced directly against the live script in this repository rather
  than merely inferred from the error text.

- **Fix verified**: a locally patched COPY of the script (written only to the session scratchpad
  and a transient dotfile inside the scripts directory, removed immediately after the test —
  nothing was left in the working tree; `git status --porcelain` on the scripts directory is
  confirmed clean) changed only two lines:
  - `--argjson proposals "$PROPOSALS_DOC" \` → `--slurpfile proposals_arr <(printf '%s' "$PROPOSALS_DOC") \`
  - `$proposals[] as $entry |` → `$proposals_arr[0][] as $entry |`

  Run against the identical 142,766-byte document, this exits 0 and emits well-formed
  `prompt_worthy_verdicts`/`counts` (`{"corroborated":600,"weakly_corroborated":0,"uncorroborated":0}`
  for the synthetic fixture, where every synthetic verdict was constructed to be
  mechanically-matched with no declared `file_scope` on the proposal side, i.e. the fail-closed
  "corroborated unconditionally" branch — this is the expected branch for that fixture shape, not
  a sign the dilution/specificity logic was bypassed). No other line in the script needed to
  change — the `$FILE_SCOPE_OVERLAP_JQ_DEFS` splice, the `live_arr`/`archive_arr` handling, and
  every `def` in the jq program body are untouched by this fix.

### Sibling Audit (requested by the task description)

The description explicitly asks: "audit the same file (and its siblings under
`extensions/core/scripts/`) for any other `--argjson` or `--arg` whose value is a whole document
rather than a scalar." A `grep -n -B1 -- '--argjson' *.sh` sweep across
`agent-system/extensions/core/scripts/*.sh`, read in context at each hit, found:

| Script | Line | Pattern | Exposed to this failure mode? |
|---|---|---|---|
| `backlog-prompt-filter.sh` | 295 | `--argjson proposals "$PROPOSALS_DOC"` | **Yes — this is the bug.** Scales with backlog size via `audit-task-proposals.sh`'s own output. |
| `audit-task-proposals.sh` | 502 | `--argjson proposals "$PROPOSALS_JSON"` | Textually the same pattern, but `$PROPOSALS_JSON` (built lines 204-235) is a single caller-supplied proposal object (title/description/file_scope/id) — its size does not scale with the live backlog. Same latent defect class; low practical risk today, but worth fixing for consistency since the file family is already being touched. |
| `backfill-file-scope.sh` | 237 | `--argjson updates "$UPDATES_JSON"` | `$UPDATES_JSON` accumulates one small harvested-`file_scope`-array entry per backfilled task across the WHOLE backlog (line 206, inside the backfill loop). Scales with backlog size in principle, but the per-task payload is just an array of path strings (no verdict/metadata objects), so it would need a much larger backlog than `backlog-prompt-filter.sh`'s case to reach 131072 bytes; also a one-time migration utility rather than a per-task-creation hot path. Lowest-priority of the three. |
| Every other `--argjson`/`--arg` hit across `assess-repo-health.sh`, `check-consumer-freshness.sh`, `check-deploy-freshness.sh`, `check-gate-evidence.sh`, `check-working-tree-residue.sh`, `claude-refresh.sh`, `command-gate-in.sh`, `command-gate-out.sh`, `context-reachability.sh`, `discharge-blocker.sh`, `dispatch-metrics.sh` | various | scalars (counts, booleans, single numbers, single short strings) or bounded per-item arrays (one path, one index) | No — none of these values is a whole corpus-scaled document. |

No other hidden instance of "a whole document passed via `--argjson`/`--arg`" was found beyond
the three rows above.

### Test Infrastructure Already in Place

`agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` (345 lines) is an
existing hermetic fixture suite for exactly this script. It already provides:
- `run_filter() { jq -c '.' "$1" | bash "$SCRIPT_UNDER_TEST" --state-file "$2" --archive-file "$3"; }`
- A synthetic, `mktemp -d`-scoped fixture corpus (`CORPUS_DIR/state.json`, `.../archive/state.json`)
  covering narrow-match, diluted-match, directory-prefix, and catch-all cases.
- `common_test_*` helpers shared with `test-audit-task-proposals.sh`'s own structural model.

A new case — a synthetic NDJSON input engineered to exceed 131072 bytes once `jq -cs` slurps it,
plus an `exit 0` assertion against `run_filter` — fits directly into this existing suite with no
new test infrastructure. The report author's own repro script (not checked into the repo;
ephemeral, scratchpad-only) generated such a document by padding `shared_paths` strings across
~600 synthetic verdict objects; an equivalent in-suite generator (e.g. a bash loop emitting N
padded verdict objects into one proposal's `verdicts` array) would serve the same purpose without
depending on Python.

### Generated/Derived Companion Surfaces

None identified. `backlog-prompt-filter.sh` is hand-authored shell/jq; it has no generator and no
downstream file that is mechanically regenerated from it. The deployed `.claude/scripts/` copy is
a byte-identical deploy artifact of the source-store file (per the dispatch's own "LANDING
TARGET" note) — it regenerates wholesale on the next deploy and is not a companion surface with
any hand-authored sub-region.

## Recommendations

1. **The fix**: in `agent-system/extensions/core/scripts/backlog-prompt-filter.sh`, change
   `--argjson proposals "$PROPOSALS_DOC"` to `--slurpfile proposals_arr <(printf '%s'
   "$PROPOSALS_DOC")`, and change the single reference `$proposals[] as $entry` (in the jq
   program body, immediately above the `JQPROG` heredoc terminator) to `$proposals_arr[0][] as
   $entry`. This mirrors the two `--slurpfile ... <(printf ...)` siblings already in the same
   invocation. Verified live against a 142,766-byte synthetic document (see Findings).
2. **Add a regression test** to the existing `tests/test-backlog-prompt-filter.sh` suite: a
   fixture that constructs a proposals document comfortably above 131072 bytes (padding content,
   not a realistic backlog — size is the only variable that matters) and asserts `run_filter`
   exits 0 with well-formed `counts`. This directly operationalizes the dispatch's own
   VERIFICATION criterion and guards against regression.
3. **Fix the identical pattern in `audit-task-proposals.sh:502`** (`--argjson proposals
   "$PROPOSALS_JSON"` → the same `--slurpfile`-with-process-substitution swap) while the file
   family is already open for this reason, even though it is not currently exposed in practice
   (see Sibling Audit table) — closes the same latent defect class rather than leaving one sibling
   instance behind.
4. **`backfill-file-scope.sh:237`**: lower priority; flag for the planner's awareness but do not
   require a fix in this task unless the plan finds it cheap to include. It is a one-time
   migration utility, not a per-task-creation hot path, and its payload grows far more slowly with
   backlog size than the other two.
5. Do not touch `ulimit`/`ARG_MAX` anywhere as a "fix" — confirmed above, this is not the binding
   constraint and would not resolve the symptom.

## Decisions

- The suggested fix (slurpfile + process substitution, mirroring the two existing siblings in the
  same jq invocation) is confirmed correct and sufficient; no alternative (e.g. writing to a temp
  file) is necessary or preferable, since the process-substitution form is already the file's own
  established convention two lines away.
- Scope for this task's fix is `backlog-prompt-filter.sh` itself (the dispatch's landing target).
  Whether to additionally fix `audit-task-proposals.sh`'s textually identical but practically
  unexposed instance in the same task, versus deferring it, is left to the plan — Recommendation 3
  states the case for doing it now; this is not re-litigated as a separate decision.

## Risks & Mitigations

- **Risk**: the "WORTH CONSIDERING" suggestion in the task description — having the fail-closed
  branch distinguish "the filter could not run" from "the filter ran and found everything
  prompt-worthy" in what it reports to callers — would change every caller's contract (currently:
  non-zero exit means "fall back to treating every non-`genuinely-new`, non-`scope-blind` verdict
  as prompt-worthy," per the script's own header). Implementing it is a larger, caller-touching
  change; the planner should decide whether it belongs in this task or a follow-up. Not resolved
  here — flagged for planning judgment, as the dispatch itself frames it ("not prejudged").
  **Mitigation**: the fix in this report (Recommendation 1) already makes the distinction
  mostly moot for the measured failure mode, since the root cause (an avoidable argv ceiling, not
  a genuine "could not run") is removed; the fail-closed posture remains correct for any future,
  genuinely-different internal jq error.
- **Risk**: a regression test built with an unrealistically large synthetic document could itself
  be slow or brittle. **Mitigation**: the repro in this report used ~600 small padded objects
  (148,771 bytes raw NDJSON) and ran in well under a second; the existing suite's fixture style
  (small, hand-written JSON) scales fine to this size.
- **Risk**: fixing `audit-task-proposals.sh`'s sibling instance (Recommendation 3) touches a
  second script with its own test suite (`test-audit-task-proposals.sh`); if included, the plan
  should budget a quick regression check there too, even though no currently-exposed failure
  mode was found for it.

## Context Extension Recommendations

None. The existing `context/patterns/backlog-reconciliation.md` and the script's own header
comments already document the Corroboration Bar design and the fail-closed contract; no gap in
project context documentation was identified by this research.

## Appendix

- Search/verification commands used:
  - `grep -n "argjson\|slurpfile\|PROPOSALS_DOC\|LIVE_DOC\|ARCHIVE_DOC\|MAX_ARG_STRLEN\|ARG_MAX" agent-system/extensions/core/scripts/backlog-prompt-filter.sh`
  - `getconf PAGE_SIZE`, `getconf ARG_MAX` (live measurement on this machine)
  - `grep -n -B1 -- '--argjson' *.sh` across `agent-system/extensions/core/scripts/` (sibling audit)
  - Live repro: a synthetic ~600-object NDJSON proposals document (148,771 bytes raw; 142,766
    bytes once `jq -cs`-slurped) piped through the unmodified script with `--state-file`/
    `--archive-file` pointed at synthetic fixtures in the session scratchpad — reproduced the
    exact `jq: Argument list too long` / exit 2 / fail-closed symptom.
  - Fix verification: an identical run against a two-line-patched copy of the script (written to
    a transient dotfile inside `agent-system/extensions/core/scripts/`, removed immediately after
    the test; `git status --porcelain` on that directory confirmed clean afterward) — exit 0,
    well-formed output.
- `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` — existing suite
  structure consulted for the regression-test recommendation (`run_filter()` helper, fixture
  corpus shape, `common_test_*` conventions).
