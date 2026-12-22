# Research Report: Task #841

**Task**: 841 - Make `update-task-status.sh`'s no-op branch report a failed state write as a failure instead of printing OK and exiting 0, and close the validator gap that let the malformed input through unreported.
**Started**: 2026-12-14
**Completed**: 2026-12-14
**Effort**: light (single-script, well-bounded edit; no architectural ambiguity)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/update-task-status.sh` (source store; mirrored
  byte-for-byte to `.claude/scripts/update-task-status.sh` and `.opencode/...`)
- Codebase: `agent-system/extensions/core/scripts/validate-state.sh` (source store; same mirroring)
- Codebase: `agent-system/extensions/core/scripts/test-state-write-concurrency.sh` (established
  isolated-temp-root suite precedent, confirmed structurally relevant to how a forced
  `state-write.sh` failure should be fixtured)
- Codebase: `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` (existing
  `--depends-on-add` test cases 17a-17h, 18a-18b; idempotence precedent at case 17c2)
- Codebase: `agent-system/extensions/core/scripts/tests/test-validate-state.sh` (existing Check 14
  fixtures C14a-C14e, `resolve_content_gated` pattern)
- Live `jq` experiments reproducing the exact crash and the false-PASS mechanism
**Artifacts**:
- This report: `specs/841_update_task_status_no_op_branch_silent_write_failure/reports/01_no-op-branch-silent-write-failure.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- Both premise claims in the task description check out against live code, confirmed by direct
  reading: the no-op branch in `update_state_json()` (source:
  `agent-system/extensions/core/scripts/update-task-status.sh:1557-1676`) has exactly six
  `state-write.sh ... || { echo "Warning: ... (non-fatal)" >&2; }` sites that all fall through to
  an unconditional `return 0` at line 1676, and the unconditional `echo "OK: ..."` print at lines
  1946-1952 and zero exit then follow regardless of any of those six writes having failed.
- The `validate-state.sh` Check 14 false-PASS is **not** caused by `// {}` admitting the string
  unchanged (the task description's own caution to re-derive, not assume, proved correct). The
  real mechanism: `($dr | keys[])` is called on `$dr` once it is bound from a
  `dependency_rationale` value that is a bare JSON string, which is a genuine jq runtime error
  (`string ("...") has no keys`, jq exit 5) — not a silent pass-through. Because the ENTIRE Check
  14 program body is one top-level array literal (`[ ... ][]`), that error aborts construction of
  the whole array before any element streams out, and the call site captures output via
  `check14_findings=$(jq ... 2>/dev/null)` with no exit-status check. Empty stdout +
  `[[ -z "$check14_findings" ]]` reads as "no findings" → `log_pass`. Reproduced live (see
  Findings).
- `--depends-on-add` is the sole writer of `dependency_rationale` through this script, and it is
  reachable ONLY inside the `state_is_noop` branch (its own flag-level restriction forces the
  call to resolve to a status no-op) — so the jq crash reported in the bug (`has($k)` on a
  string) and the Check 14 false-PASS both trace back to the exact same unvalidated field.
- Fix shape for Defect 1 is already established by this file's own precedent at
  `update-task-status.sh:1803-1808` (the real, non-no-op write branch's analogous
  `state-write.sh` call: `if ! ... ; then return 1; fi`) and by exit code 2's documented meaning
  ("state.json update failed") in the script's own header comment (lines 27-29). The cleanest
  change: track success per no-op-branch site, and on failure, print one named `Error:` line and
  `exit 2` **directly from inside the no-op branch** (bypassing the generic caller message at
  line 1826) so the specific mutation name is genuinely the final line, matching the
  already-established direct-`exit`-after-specific-message precedent at lines 1890-1904.
- Fix shape for Defect 2 (Check 14) and the boundary-validation "ALSO REQUIRED" item are both
  small, surgical, and follow conventions the surrounding code already uses on the same lines.

## Context & Scope

Scope is exactly the three items the dispatch names: (1) the six no-op-branch write sites in
`update-task-status.sh` must turn a failed `state-write.sh` call into a nonzero exit with a
named final line, never a zero exit with a trailing `OK:`; (2) `validate-state.sh`'s Check 14
must additionally flag a non-object `dependency_rationale` (still passing cleanly on
absent/null); (3) the sole in-script writer of `dependency_rationale` (`--depends-on-add`) should
hard-refuse a pre-existing non-object `dependency_rationale` at argument-validation time, before
ever reaching the jq transform. `state-write.sh`'s own behavior is explicitly out of scope — it
already refuses the malformed transform and leaves the file untouched, which is correct; the
defect is entirely in how the caller (`update-task-status.sh`) treats that refusal, and in how
the validator (`validate-state.sh`) treats the malformed field it should have caught first.

**Source-store resolution** (per `.claude/rules/source-store-deploy-boundary.md`): the
`.claude-extensions.json` manifest's `core` extension entry resolves `source_dir` to
`agent-system/extensions/core`. `diff` confirms `.claude/scripts/update-task-status.sh` and
`agent-system/extensions/core/scripts/update-task-status.sh` are byte-identical today — the
`.claude/` copy is the disposable deployed mirror. Any implementation must edit the source-store
copies (`agent-system/extensions/core/scripts/update-task-status.sh`,
`agent-system/extensions/core/scripts/validate-state.sh`, and their paired test files under
`agent-system/extensions/core/scripts/tests/` and
`agent-system/extensions/core/scripts/test-state-write-concurrency.sh`'s sibling conventions),
never the `.claude/scripts/` mirror directly.

## Findings

### Codebase Patterns

**Defect 1 — the six no-op-branch sites (`update-task-status.sh:1557-1676`)**

All six sites live inside `if [[ "$state_is_noop" == "true" ]]; then ... fi` (lines 1557-1677),
one `elif` arm each, sharing the identical shape `"$SCRIPT_DIR/state-write.sh" ... || { echo
"Warning: ... (non-fatal)" >&2; }` with no propagation of failure:

1. **file_scope merge** (lines 1564-1574) — `FILE_SCOPE_ADD_LEN -gt 0`
2. **research_questions/route_verdict write** (lines 1575-1607) — `RESEARCH_QUESTIONS_LEN -gt 0
   || ROUTE_VERDICT_LEN -gt 0` (one combined call; these two fields are not mutually exclusive)
3. **hold-reason update** (lines 1608-1624) — `HOLD_SET == "true"`
4. **blocked_cause update** (lines 1625-1640) — `BLOCKED_CAUSE_SET == "true"`
5. **dependencies merge** (lines 1641-1670) — `DEPENDS_ON_ADD_LEN -gt 0` — the exact site the
   bug report's reproduction hit
6. **bare TODO.md regen** (lines 1671-1674) — the `else` fallback, reached on a plain
   preflight/postflight replay against an already-resolved status with none of the above flags
   set

After the `if/elif` chain, line 1676 is an unconditional `return 0`, regardless of which branch
ran or whether its `state-write.sh` call succeeded. The caller (`if ! update_state_json; then
echo "Error: failed to update state.json ..." >&2; exit 2; fi` at lines 1825-1828) therefore
never sees a failure signal from this path. Execution continues into PHASE 3 (`update_plan_file`,
line 1913), PHASE 4 (deploy-pending-marker clear, lines 1933-1944 — explicitly gated OFF for the
no-op case since it requires `state_is_noop != "true"`, so it is inert here), and finally the
unconditional `echo "OK: task $task_number state.json already at '$STATE_STATUS' (no-op); ..."`
at line 1948, with the whole script then falling through its normal (zero) exit.

**The established failure-propagation precedent already exists in the same function, one case
below.** The REAL (non-no-op) write path's single closing `state-write.sh` call, lines 1803-1808:

```bash
if ! "$SCRIPT_DIR/state-write.sh" \
  "$jq_filter" \
  "${jq_args[@]}" \
  --regen-todo; then
  return 1
fi
```

This `return 1` is exactly what makes `if ! update_state_json; then ... exit 2; fi` fire for the
real-write path today. The no-op branch's six sites are the ONLY places in this function that
swallow a `state-write.sh` failure instead of propagating it — a shape inconsistency within the
same function, not a deliberate design choice (the surrounding comments at lines 1557-1563 and
1608-1663 explain *why each site exists* and *why it preserves idempotence*, but never explain
why failure is swallowed — strong evidence this is an oversight, consistent with the task's own
framing).

**"Final line names the mutation" — a second established precedent, also in this same file**, at
lines 1890-1904 (`update_plan_file`'s postflight branch): on failure it prints several specific
`Error: ...` lines naming exactly what went wrong and what is now inconsistent, then calls `exit
3` directly — never returning control to a generic caller-side message. This is the shape to
reuse for Defect 1: have each no-op-branch site, on `state-write.sh` failure, print one `Error:`
line naming the specific mutation that did not land, then `exit 2` directly from inside
`update_state_json()` (not `return 1`) — guaranteeing that named line is genuinely the last thing
printed, rather than being followed by the generic `Error: failed to update state.json for task
$task_number` from line 1826 (which would otherwise become the true final line and defeat the
"names the mutation" requirement). Exit code 2 is already documented ("`2` - state.json update
failed") and is the correct code to reuse — no new exit code needed.

**Idempotence is unaffected by this fix.** Every one of the six `state-write.sh` invocations is
already, by the surrounding code's own comments, designed to be a byte-for-byte no-op when the
target value already matches (`unique` merges, `=` overwrites that are no-ops when values are
already equal). `state-write.sh` itself only fails when it genuinely cannot complete the write
(e.g., a malformed transform, a lock-acquisition timeout) — a case where the write is not a
no-op success but a real failure. Changing "swallow + return 0" to "report + exit 2" changes
nothing about the SUCCESS path's idempotence; it only removes the false-positive OK on a genuine
failure. Case 17c2 in the existing test suite (`postflight 3 research sess_test_17c2
--depends-on-add='[1]' ...`, a repeated identical call) already proves the success-path
idempotence property and should continue to pass unmodified.

**Defect 2 — Check 14's false PASS (`validate-state.sh:1466-1501`)**

The current Check 14 program:

```jq
[
  .active_projects[] |
  . as $entry |
  ($entry.project_number) as $pn |
  (($entry.dependencies // []) | map(tostring)) as $dep_strs |
  ($entry.dependency_rationale // {}) as $dr |
  [
    ($dr | keys[]) as $k |
    ($dr[$k]) as $v |
    ( ... three conditional finding-arrays ... )
  ][]
]
| .[]
```

Live reproduction (two-entry fixture, one well-formed `dependency_rationale` object, one a bare
string) confirms: `jq` raises `jq: error (at <file>): string ("...") has no keys` and exits 5.
Because the whole comprehension is nested inside ONE outer `[ ... ]` literal spanning every
`active_projects[]` entry, the error aborts the ENTIRE array construction — no partial output is
emitted even for the well-formed entries evaluated before the bad one. The call site
(`validate-state.sh:1493`): `check14_findings=$(jq -r "$_check14_prog" "$STATE_FILE"
2>/dev/null)` discards stderr and never inspects jq's own exit status; with stdout empty, `[[ -z
"$check14_findings" ]]` is true, so `log_pass "Check 14: ..."` fires at line 1495 — a genuine jq
crash is silently read as "no findings."

This directly matches DEFECT 1's root cause: `--depends-on-add`'s no-op-branch dependencies-merge
site (`update-task-status.sh:1658-1664`) does `((.dependency_rationale // {}) as $base | ... if
($base | has($k)) ...)`. `has()` on a string value raises `jq: error ... Cannot check whether
string has a string key` — the exact error text quoted in the bug report — which is the same
root field (a string-valued `dependency_rationale`) crashing a differently-shaped jq expression
(`has()` here, `keys` in Check 14) for the identical underlying reason: nothing upstream has ever
asserted that `dependency_rationale`, once present, must be an object.

**The task's own caution ("do not assume the `// {}` binding is the whole story") is confirmed
correct**: `// {}` only ever substitutes `{}` for a `null` or `false` left-hand value; a string is
neither, so it passes through `// {}` completely unchanged into `$dr`. The actual fault is two
layers down — the subsequent `keys`/`has()` call on that unchanged string value — compounded by
Check 14's own error-swallowing call site treating a crash as an empty, passing result.

**Fix shape for Check 14**: add an explicit type guard ahead of the `keys`-based comprehension,
so a non-object, non-null `dependency_rationale` produces a normal WARN finding instead of a jq
runtime error:

```jq
($entry.dependency_rationale) as $raw |
(
  if ($raw != null and ($raw | type) != "object") then
    ["project_number \($pn): dependency_rationale is type \($raw | type), not an object (expected {\"<pred>\": {kind: ...}} or absent/null)"]
  else
    ($raw // {}) as $dr |
    [
      ($dr | keys[]) as $k |
      ...
    ][]
  end
)
```

This keeps every existing C14a-C14e fixture's expected behavior (`C14e`'s absent-rationale case
and an equivalent null case both still skip the type-violation branch via `$raw != null`) while
converting the crash into a normal, named WARN. Belt-and-suspenders hardening worth considering
in the plan: also check jq's own exit status at the call site
(`check14_findings=$(jq -r ... 2>&1); rc=$?`) so that ANY future unexpected jq crash on this
program surfaces loudly rather than silently passing — the type guard above should make this
unreachable for the known case, but the call site's blind `2>/dev/null` + `-z` check is itself a
latent footgun independent of this specific field.

**ALSO REQUIRED — boundary hard-error for `dependency_rationale`**

`dependency_rationale` is written through `update-task-status.sh` in exactly one place: the
`--depends-on-add` flag's constant-generating merge (`{"kind": "serialization"}` per newly-added
predecessor), reachable only inside the no-op branch (line 1641) and previewed in the dry-run
path (lines 1521-1533) — confirmed by grepping every `dependency_rationale` occurrence in the
file. There is no `--dependency-rationale=<value>` flag; the script never accepts a caller-
supplied `dependency_rationale` value directly. What it DOES do, unguarded, is read the
TASK'S OWN PRE-EXISTING `dependency_rationale` out of `state.json` (`(.dependency_rationale //
{}) as $base`) and merge into it. The "ALSO REQUIRED" ask is therefore: validate that
pre-existing value's TYPE at argument-validation time, before ever reaching the transform —
exactly mirroring this file's own existing shape for `--depends-on-add`,  `--file-scope-add`,
`--research-questions`, and `--route-verdict` (all validated early, around lines 499-693, each
with a named `Error: ... ` message and `exit 1`, well before any no-op/dry-run/real-write
branching occurs).

The natural insertion point is immediately adjacent to the existing `--depends-on-add`
existence-refusal block (`update-task-status.sh:744-752`, which already runs right after
`STATE_FILE` existence is confirmed at line 739): read the task's current
`dependency_rationale` from `STATE_FILE`, and if it is present and not an object, hard-error with
a named message and `exit 1`, guarded by `[[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]` (the only condition
under which this script ever touches the field). This converts the originally-reported "jq error
from inside a transform" into a "hard error at the boundary" exactly as the dispatch asks, and it
also defangs the dry-run preview path (lines 1521-1533), which currently performs the same
unguarded `// {}` read for its preview computation and would otherwise still echo a misleading
preview for a task whose stored `dependency_rationale` is already malformed.

### External Resources

None consulted — this is a pure codebase defect with a fully self-contained fix; no external
documentation or library behavior is implicated. `jq`'s `keys`/`has()` semantics on non-object
types were confirmed directly via live `jq` invocations (quoted above) rather than web research.

### Generated/Derived Companion Surfaces

- `.claude/scripts/update-task-status.sh` and `.opencode/scripts/update-task-status.sh` (and the
  equivalent `.opencode/extensions/core/scripts/update-task-status.sh`) are deploy-regenerated
  mirrors of `agent-system/extensions/core/scripts/update-task-status.sh`; same relationship for
  `validate-state.sh`. Edit only the `agent-system/extensions/core/scripts/` source-store copies;
  the deployed mirrors are overwritten on the next `[Reload All]`/`[Regenerate]` or
  `deploy-headless.sh` run and are never hand-authored. No hand-authored sub-region was found
  that survives regeneration in either file — both deployed copies are confirmed byte-identical
  to their source-store counterparts today (`diff` exit 0).
- No other generated/derived surface (TODO.md, an index, a schema doc) is coupled to this change.
  `TODO.md` is unaffected since it is `generate-todo.sh`'s output, not touched by this fix's
  logic (the fix changes error-propagation and validation, not TODO.md's rendering).

## Recommendations

1. **Defect 1 fix**: in each of the six no-op-branch sites
   (`update-task-status.sh:1564-1674`), replace the bare `echo "Warning: ... (non-fatal)" >&2`
   failure arm with: keep the `Warning:` line (reworded slightly if useful, e.g. to name which
   mutation), then immediately print one `Error: task $task_number: <mutation-name> did not land
   (state-write.sh failed) ` line and `exit 2` **directly** (not `return 1`) — matching the
   `update_plan_file` precedent at lines 1890-1904 so the named line is unambiguously the final
   output. This is six small, mechanically identical edits, one per site, each naming its own
   mutation (`file_scope merge`, `research_questions/route_verdict write`, `hold_reason update`,
   `blocked_cause update`, `dependencies merge`, `TODO.md regen`).
2. **Defect 2 fix**: add the type-guard branch shown above to Check 14's jq program
   (`validate-state.sh:1466-1492`), before the existing `keys`-based comprehension, keeping the
   check at WARN tier (consistent with its documented advisory-first promotion criterion).
   Optionally also capture and check jq's own exit status at the call site
   (`validate-state.sh:1493`) as a hardening measure against any future crash-reads-as-pass
   recurrence on this same program, though the type guard alone resolves the specific defect.
3. **Boundary-validation fix**: add a new validation block near
   `update-task-status.sh:744-752` (immediately after `STATE_FILE` existence is confirmed, guarded
   by `[[ "$DEPENDS_ON_ADD_LEN" -gt 0 ]]`) that reads the task's current `dependency_rationale`
   from `STATE_FILE` and hard-errors (`exit 1`, named message) if it is present and not a JSON
   object — mirroring the existing `--depends-on-add`/`--file-scope-add`/`--research-questions`/
   `--route-verdict` early-validation shape exactly.
4. **Tests**: extend `agent-system/extensions/core/scripts/tests/test-update-task-status.sh`
   with one new case per no-op-branch site (six total) that forces `state-write.sh` to fail (the
   established precedent in `test-state-write-concurrency.sh` is an isolated-temp-root copy of
   the real scripts; forcing failure here only needs `state-write.sh` itself to fail
   deterministically — e.g. a stubbed/wrapped `state-write.sh` that exits nonzero, since
   `state-write.sh`'s own transform logic is explicitly out of scope per the dispatch) and assert
   nonzero exit plus the absence of any `OK:` line in stdout. Extend
   `agent-system/extensions/core/scripts/tests/test-validate-state.sh` with a new Check 14
   fixture (sibling to C14a-C14e, e.g. `C14f`) asserting a string-valued `dependency_rationale`
   now draws a named WARN and still exits 0, plus confirm the existing C14e-style absent/null
   fixtures keep passing cleanly. Add one more `--depends-on-add` case (sibling to 17a-17h)
   proving the new boundary hard-error on a fixture whose stored `dependency_rationale` is
   already a string, and re-confirm case 17c2's idempotent-replay assertion is unaffected by the
   Defect 1 change.

## Decisions

- Treat the bare TODO.md regen (`update-task-status.sh:1671-1674`) as in-scope for Defect 1,
  per the dispatch's explicit six-site enumeration, even though it carries no caller-supplied
  flag value of its own — it still represents the caller's implicit request that TODO.md reflect
  current state on every preflight/postflight call, and its failure mode is identical in shape
  to the other five sites.
- Treat the two `non-fatal` sites the dispatch explicitly excludes (the plan-file update at
  `update-task-status.sh:1890-1904`'s warn-branch for the PREFLIGHT case, and the deploy_pending
  marker clear at lines 1933-1944) as out of scope, confirmed by direct reading: both are
  genuinely advisory side effects independent of the caller's requested status/field mutation,
  matching the dispatch's own discriminator ("a swallowed failure is acceptable only where the
  failed thing is not what the caller asked for").
- Confirmed, via direct reading and live `jq` reproduction, that the dispatch's instruction not
  to assume `// {}` is the whole story was correct — recorded as a `claim_invalidations`-eligible
  finding below rather than left only in report prose, since it is a mechanically-reproduced
  refutation of a plausible-sounding but wrong hypothesis about the root cause.
- Did not attempt to fix `state-write.sh` itself (explicitly out of scope) nor to change
  `--depends-on-add`'s own validated-input shape beyond the new boundary check on the
  PRE-EXISTING stored value — the flag's own supplied value (`DEPENDS_ON_ADD`) was already fully
  validated at lines 682-693.

## Risks & Mitigations

- **Risk**: changing six sites from "warn and continue" to "error and exit" could surprise an
  existing caller that relies on the current silent-success behavior (e.g., an orchestrator
  script that never checks `update-task-status.sh`'s exit code on these specific no-op calls).
  **Mitigation**: this is precisely the behavior the task exists to change — a caller silently
  trusting a no-op OK that did not actually land is the bug, not a compatibility requirement to
  preserve. The fix only changes behavior on a GENUINE write failure (previously silent,
  henceforth loud); the success/idempotent path is untouched.
- **Risk**: the Check 14 type-guard could, in a repository with pre-existing (already-landed)
  string-valued `dependency_rationale` entries, suddenly surface a batch of new WARN findings
  where none appeared before. **Mitigation**: this is the intended fix (closing exactly the
  validator gap the dispatch names) and WARN-tier findings are non-blocking by this check's own
  documented promotion criterion; `--strict` callers are unaffected unless/until the check is
  promoted to FAIL tier, which is not part of this task's scope.
- **Risk**: a future caller could add a NEW no-op-branch write site without following the
  established failure-propagation pattern, reintroducing the same hazard class at a seventh
  site. **Mitigation**: not mechanically preventable within this task's scope; the plan should
  consider leaving an explicit code comment at the top of the no-op branch naming the required
  shape for any future site (a lightweight, in-file guard against recurrence), though this is a
  recommendation, not a requirement the dispatch itself asks for.

## Context Extension Recommendations

- **Topic**: Caller-requested-mutation vs. advisory-side-effect discriminator for swallowed
  `state-write.sh` failures.
- **Gap**: the useful discriminator this task's description states ("a swallowed failure is
  acceptable only where the failed thing is not what the caller asked for") is not currently
  documented anywhere outside this one task's own description — a future author adding a new
  no-op-branch write site, or auditing the two legitimately-excluded `non-fatal` sites, has no
  durable reference for this rule.
- **Recommendation**: after this task lands, consider adding a short note to
  `context/standards/git-staging-scope.md` or a new small standards file describing this
  discriminator generally, so future `update-task-status.sh` (or sibling scripts') maintainers
  have a citable rule rather than re-deriving it from this task's own (task-scoped,
  non-durable) description.

## Appendix

### Search Queries / Commands Used

- `find . -iname "update-task-status.sh"` / `find . -iname "validate-state.sh"` /
  `find . -iname "test-state-write-concurrency.sh" -o -iname "test-update-task-status*"`
- `diff .claude/scripts/update-task-status.sh agent-system/extensions/core/scripts/update-task-status.sh`
  (confirmed byte-identical deploy mirror)
- `python3 -c "import json; ... .claude-extensions.json ... source_dir"` (resolved source store)
- `grep -n "no-op\|no_op\|noop"` / `grep -n "dependency_rationale"` /
  `grep -n "DEPENDS_ON_ADD"` across `update-task-status.sh`
- Live `jq` reproductions: `keys` on a bare string (exit 5, `has no keys`); a two-entry
  `active_projects[]` fixture mirroring Check 14's exact program, confirming total array
  construction failure and empty stdout under `2>/dev/null`
- `grep -n "Check 14\|dependency_rationale" agent-system/extensions/core/scripts/validate-state.sh`
- Read of existing test fixtures: `test-update-task-status.sh` cases 17a-17h, 18a-18b;
  `test-validate-state.sh` fixtures C14a-C14e and the `resolve_content_gated` pattern

### References

- `agent-system/extensions/core/scripts/update-task-status.sh` (lines 27-29 exit-code table,
  1499-1823 `update_state_json()`, 1557-1676 no-op branch, 1803-1808 real-write precedent,
  1890-1904 named-error-then-exit precedent, 499-693 early flag validation block, 682-752
  `--depends-on-add` validation/existence-refusal)
- `agent-system/extensions/core/scripts/validate-state.sh` (lines 1445-1501 Check 14)
- `agent-system/extensions/core/scripts/test-state-write-concurrency.sh` (isolated-temp-root
  test-harness precedent named by the dispatch)
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` (cases 17a-17h, 18a-18b)
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` (fixtures C14a-C14e)
- `.claude-extensions.json` (`core` extension's `source_dir`)
