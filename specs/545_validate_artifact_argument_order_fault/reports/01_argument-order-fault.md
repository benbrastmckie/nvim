# Research Report: Task #545

**Task**: 545 - Make `validate-artifact.sh` report an argument-order fault as an argument-order fault
**Started**: 2026-12-01T14:50:00Z
**Completed**: 2026-12-01T15:30:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**: - Codebase (`agent-system/extensions/core/scripts/validate-artifact.sh`, its test suite, and its call sites), live script invocations
**Artifacts**: - `specs/545_validate_artifact_argument_order_fault/reports/01_argument-order-fault.md` (this report)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The fault is confirmed live: `validate-artifact.sh report <path>` (reversed order) prints
  `[FAIL] File not found: report` at exit `3`, because the file-existence test runs before the
  type-dispatch `case` — exactly as the task description's own root-cause analysis states.
- The naive swap-detection predicate the dispatch's option (a)/(b) text proposes verbatim
  ("the second argument is not one of the three type keywords while the first argument is")
  is **not sufficient on its own** — it misfires on a real file literally named `report` (or
  `plan`/`summary`) paired with a genuinely invalid type string. The fix needs one additional
  guard: only treat the pair as swapped when the first argument is *also* not an existing file.
  This refinement is confirmed against a live fixture below (Findings).
- All in-repo call sites (`orchestrator-postflight.sh`, `skill-base.sh`,
  `hooks/validate-plan-write.sh`) already invoke the script in the documented, correct order and
  treat exit codes `{3,4,5}` identically as an uncounted "could not run" state (one error,
  no message-text parsing). Reusing exit `4` for a new argument-order-fault message (option b)
  therefore needs **zero changes** to any existing consumer.
- Recommendation: option (b), "name the real fault," reusing exit `4` — see Decisions and
  Recommendations below. Option (a) remains fully viable and is documented as the rejected
  alternative on its own merits, per the task's instruction that both are acceptable.
- No existing regression-suite case in `tests/test-validate-artifact.sh` covers argument order
  or arity at all; the suite's ~1200 lines are entirely about plan/report content checks
  downstream of successful argument parsing.
- The cross-repo overlap the task description flags (two "not_started" records in this same
  repository's own task space, both about `CARRIED-UNVERIFIED` mark validation) could not be
  found as live task records in the current `specs/state.json`/`TODO.md` — see Findings for the
  live re-derivation and why the overlap concern now reads as moot regardless.

## Context & Scope

Researched the argument-parsing guard sequence of
`agent-system/extensions/core/scripts/validate-artifact.sh` (lines 79–159) to determine why a
reversed `<type> <artifact_path>` invocation is misreported as a missing file, to evaluate the
two design options the task approved, and to work out a swap-detection predicate that correctly
discriminates a true reversed invocation from the genuinely ambiguous cases the task enumerates.
Scope was bounded to the argument-parsing section only; the file's much larger plan-specific
content-validation logic (lines ~306 onward) is untouched territory for this task and was not
investigated beyond confirming it is unaffected.

## Findings

### Codebase Patterns

**The guard sequence (confirmed live)**. `validate-artifact.sh` lines 79–159:
1. `artifact_path="${1:-}"`, `artifact_type="${2:-}"` (positional, no flag parsing before this).
2. Both-empty/either-empty check -> usage line + exit `4`.
3. `[ ! -f "$artifact_path" ]` -> `[FAIL] File not found: $artifact_path` + exit `3`.
4. `[ ! -s "$artifact_path" ]` -> `[FAIL] File is empty: ...` + exit `1`.
5. `case "$artifact_type" in report|plan|summary|*)` — the `*)` arm is the only place that could
   name "unknown type," and it is unreachable on a reversed call because step 3 already exited.

Live confirmation (ran directly against the source-store script):
- Correct order (`<path> <type>`) on a well-formed fixture: `[PASS] ... (0 warning(s))`, exit `0`.
- Reversed order (`report <path>`): `[FAIL] File not found: report`, exit `3` — reproduces the
  task description's measured symptom exactly.
- `report plan` (both arguments are type keywords): `[FAIL] File not found: report`, exit `3`
  (today's behavior, unaffected by either fix option per the task's own acceptance criterion).
- `foo bar` (neither argument is a type keyword): `[FAIL] File not found: foo`, exit `3` (today's
  behavior; this is a genuine, correctly-reported missing-file case).
- A genuinely missing path with a valid type (`/tmp/does-not-exist.md report`): `[FAIL] File not
  found: /tmp/does-not-exist.md`, exit `3` — the acceptance criterion this fix must preserve
  byte-for-byte.

**The naive swap predicate under-specifies the ambiguous case the task names explicitly.** The
task's own option (a)/(b) text proposes: "the second argument is not one of the three type
keywords while the first argument is." Tested this predicate's edge against the task's own
third enumerated ambiguous case — "a real file on disk literally named `report`, `plan`, or
`summary`" — using a real file named exactly `report` in the current directory, paired with a
genuinely invalid (mistyped) type argument:

```
$ cd <dir containing a real file named "report">
$ validate-artifact.sh report bogus
[FAIL] Unknown artifact type: bogus (expected: report, plan, summary)
```
(exit `4` — today's correct diagnosis: a real file named `report`, an invalid type `bogus`.)

Under the literal predicate as written, `arg1="report"` is a type keyword and `arg2="bogus"` is
not, so this pair would be (mis)classified as "swapped." Swapping it would check
`[ -f "bogus" ]` (false, in this fixture) and emit a phantom `File not found: bogal`-style
message — replacing an already-correct diagnosis with a new, wrong one. This is the same failure
class the task's own "NOTE THE NEAR-MISS REMEDY" paragraph warns about for the naive
case-dispatch-reordering remedy, just one level deeper in the predicate design.

**The fix**: add one conjunct to the predicate — only classify as swapped when the first
argument is *also not* an existing file:

```
swap_detected := arg1 ∈ {report,plan,summary}  AND  arg2 ∉ {report,plan,summary}  AND  [ ! -f "$arg1" ]
```

Verified this refined predicate against every case the task enumerates, plus the two live
fixtures above:
- True reversed call (`report <real-path-not-coincidentally-named-report>`): `arg1` is a keyword,
  not a file; `arg2` is not a keyword -> swap detected. Correct.
- Both arguments are type keywords (`report plan`): `arg2` IS a keyword -> conjunct false -> no
  swap -> falls through to today's behavior (treats `arg1` as the path) -> unchanged. Matches
  the task's instruction to keep today's behavior for this case.
- Neither argument is a type keyword (`foo bar`): `arg1` is not a keyword -> conjunct false -> no
  swap -> unchanged. Matches the task's instruction.
- Real file literally named `report`/`plan`/`summary`, correct type passed second
  (`report plan` where `./report` is a real file and `plan` is the intended type): both are
  keywords -> falls into the "both keywords" case above -> unaffected, already passes today.
- Real file literally named `report`, invalid type passed second (`report bogus`, confirmed
  live above): `arg1` IS an existing file -> conjunct false -> no swap -> falls through to
  today's (correct) `[FAIL] Unknown artifact type: bogus` diagnosis, unchanged.
- Genuinely missing path, valid type (`nonexistent.md report`): `arg1` is not a keyword -> no
  swap -> unchanged `[FAIL] File not found: nonexistent.md` at exit `3`. Preserves acceptance
  criterion (3) verbatim.

This predicate requires no new state beyond one additional `[ -f ]` test already available in
scope (the same test the script already runs at the next guard step), and is identical in both
design options (a) and (b) — only what happens *after* detection differs.

**Usage line and header comment (acceptance criterion 5)**. Two copies of the contract text
exist today and both would need updating depending on the chosen option:
- Header comment, line 4: `# Usage: validate-artifact.sh <artifact_path> <type> [--fix] [--strict]`
- Runtime usage message, line 126: `echo "Usage: validate-artifact.sh <artifact_path> <type> [--fix] [--strict]"`

For option (a), both must stop implying the order is mandatory (e.g. "`<artifact_path> <type>`
or `<type> <artifact_path>` — either order accepted`"). For option (b), both can stay as
documented/strict, with a note added near the exit-code comment block (lines 7–12) describing
the new argument-order-fault condition and its exit code.

**Call-site survey (exit-code reuse safety for option b)**. Every in-repo invocation already
uses the documented correct order:
- `orchestrator-postflight.sh:256`: `validate-artifact.sh "$artifact_path" "$artifact_kind" --fix`
- `skill-base.sh:785,881`: same two-argument order, same `--fix` flag
- `hooks/validate-plan-write.sh`: resolves the script path only, delegates to the same contract

`skill-base.sh`'s own exit-code-discrimination block (its "D-B" comment, lines ~884–928) treats
exit codes `0`, `1`, and `2` as counted shapes (parses the terminal `[PASS]`/`[FAIL]`/`[FIXED]`
summary line for error/warning/fix counts) and **everything else — including today's `3`, `4`,
and `5` — falls through one shared `*)` arm that records exactly one error without parsing the
message text at all**. A new argument-order-fault message reusing exit `4` therefore changes
zero consumer behavior: it already lands in the same uncounted "could not run" bucket exit `4`
occupies today. This directly derisks the task's own suggestion to reuse exit `4` rather than
mint new vocabulary.

**No existing test coverage for argument order/arity.** `tests/test-validate-artifact.sh`
(1206 lines) covers plan-level Status-line grammar, report-heading conformance, Tier
Justification measurement, Files-to-modify authoring shapes, coupled-generated-surfaces
declarations, and the Carried-Figure-Discipline token checks — all of it *downstream* of
successful two-argument parsing. Grepping the suite for argument-order, arity, "File not found",
or "reversed" language returns nothing. A failing-first case for the reversed invocation
(acceptance criterion 4) is a genuinely new addition, not an extension of an existing case
family. The suite's existing structural conventions to reuse: `common_test_pass`/
`common_test_fail` counters, `common_test_resolve_subject` (`deploy-tree-first` mode) for
locating the subject script, and `$VALIDATE_SRC` (the `source-store` resolution mode) for
exercising the source-store copy directly ahead of its own redeploy phase — the same idiom this
task's own acceptance criterion (4) calls for ("Demonstrate it fails against the source-store
script before the fix").

### External Resources

Not applicable — this is a pure shell-argument-parsing defect local to one script; no external
documentation or library behavior is implicated.

## Decisions

- **Recommend option (b), "name the real fault," reusing exit code `4`.** Rationale: (1) it
  matches the task's own framing verbatim ("report an argument-order fault as an argument-order
  fault"); (2) every real call site already passes the correct order, so strictness costs
  nothing in practice — this is purely a human-invocation diagnostic fix; (3) exit-`4` reuse is
  confirmed zero-impact on every known consumer (see Findings); (4) it keeps the documented
  two-argument contract unambiguous rather than making order "advisory in practice," which the
  task's own text names as option (a)'s cost. This is a recommendation for the planning phase to
  weigh, not a foreclosure — the task explicitly approves either option.
- **Option (a) is rejected on these specific merits, not dismissed**: "accept either order" is
  fully workable (the same swap predicate applies; the chosen action after detection is simply
  "swap and continue" rather than "fail with a named message") and is friction-free for a human
  who transposes the arguments. Its cost, as the task itself states, is making the documented
  order advisory rather than mandatory — a real change to the script's contract surface that a
  planner may reasonably still prefer, e.g. if permissiveness is valued over contract clarity.
  If chosen, the task's own open sub-question ("decide whether to emit an advisory note on the
  swapped path or stay silent") should default to **emit an advisory note** (a `log_info`/`[INFO]`
  line naming the detected swap), since an entirely silent auto-correction would re-introduce a
  smaller version of the same "misdirection" this task exists to remove — a user who re-invokes
  the script after seeing a warning message will not notice their order is still reversed if
  nothing says so.
- **The swap-detection predicate must include the file-existence conjunct** (`! -f "$arg1"`) in
  either option — confirmed necessary above via the `report bogus`-with-a-real-file-named-report
  live fixture. Using the predicate exactly as the task's design-space prose states it, without
  this refinement, would introduce a new misdiagnosis for that specific ambiguous case rather
  than resolving it.
- **The cross-repo/in-repo overlap named in the task could not be reconstructed from this
  repository's live task state.** The task names two "not_started" records
  (`validate_that_every_carried_unverified_mark_names_a_source` and
  `extend_the_carried_figure_obligation_to_a_recommendations_mechanical_claim`) as claiming the
  same two files this task touches. Searching `specs/state.json` and `specs/TODO.md` for those
  project-name strings outside this task's own description text returns nothing — no live task
  record by either name exists today. Independently, `validate-artifact.sh`'s own CFD_TOKENS
  array (lines 226–304) already defines and checks all three tokens the overlap concern
  describes — `CARRIED-UNVERIFIED`, `CORPUS-UNVERIFIED` (the "recommendation that asserts a
  measurable property of the live corpus" token the second record's title names), and
  `COVERAGE-UNVERIFIED` — meaning the substance both named records would have delivered appears
  already shipped in the current script. `git log` on both the script and its test file shows a
  dense, already-closed history of CARRIED-UNVERIFIED-related work (e.g. "advisory source-naming
  well-formedness check," "extend the advisory over the new token," "close the token list,
  redeploy, run the scoped gate set"). Two archived task directories
  (`specs/archive/358_require_rederivation_of_carried_figures_in_artifacts`,
  `specs/archive/360_validate_carried_unverified_names_a_source`) corroborate that this concern
  has already been worked and landed under different task numbers (numbers are renumbered on
  archival, consistent with this repository's own numbering convention). Net: the overlap this
  task flags as "nothing mechanical will catch it" appears to already be resolved by prior,
  unrelated work — a planner/implementer should still re-check at implement time per the task's
  own instruction ("re-derive their state... rather than trusting this snapshot"), but should not
  expect to find live, colliding not-started work under those names.

## Recommendations

- Implement the swap-detection predicate (`arg1 ∈ KEYWORDS ∧ arg2 ∉ KEYWORDS ∧ ¬∃file(arg1)`) as
  a single new guard inserted between the empty-argument check and the `[ ! -f ]` check (i.e.
  immediately after line 129, before line 131 in the current file), so it runs strictly before
  any state-mutating or exiting logic that could preempt it.
- Whichever option is chosen, land the message/behavior change and the usage-line/header-comment
  update (acceptance criterion 5) in the same phase — they are two textual views of one contract
  and drifting them apart recreates a smaller version of this same defect class.
- Write the new test cases in `tests/test-validate-artifact.sh` using the suite's existing
  `$VALIDATE_SRC` (`source-store` resolution mode) for the failing-first case specifically, so it
  genuinely exercises the pre-fix source-store script (acceptance criterion 4's explicit
  instruction), then add the full ambiguous-case matrix found above (both-keywords,
  neither-keyword, literal-file-named-report-with-valid-type, literal-file-named-report-with-
  invalid-type, genuinely-missing-path-with-valid-type) as `$VALIDATE` (`deploy-tree-first`)
  cases confirming post-fix behavior, using `common_test_pass`/`common_test_fail`.
- If option (a) is chosen, add the advisory-note sub-decision recorded above (emit, don't stay
  silent) to the plan's own Decisions, since the task leaves it open.
- Re-run the cross-repo-overlap re-derivation at implement time exactly as the task instructs,
  despite this report's finding that the named records are not currently live — confirm via a
  fresh `specs/state.json`/`TODO.md` search rather than relying on this report's snapshot, since
  task state can change between research and implementation.

## Risks & Mitigations

- **Risk**: the swap predicate could be implemented using only the literal text from the task's
  design-space paragraph (omitting the file-existence conjunct), reintroducing a misdiagnosis for
  the literal-file-named-`report`/`plan`/`summary`-with-invalid-type case.
  **Mitigation**: this report's Findings section demonstrates the failure live and names the
  exact conjunct to add; the Recommendations section names the exact insertion point.
- **Risk**: updating only one of the two usage-text locations (header comment vs. runtime usage
  message) leaves the script's own internal documentation inconsistent, failing acceptance
  criterion (5) partially.
  **Mitigation**: both locations are named explicitly above (line 4 and line 126) so the
  implementer can update both in one pass.
- **Risk**: a new test case added without using `$VALIDATE_SRC` would test the deployed-tree copy
  instead of the source-store copy, silently passing the "failing-first" requirement against the
  wrong file (the deployed copy may already be stale per this repo's own deploy-freshness
  tracking, independent of this task).
  **Mitigation**: named explicitly in Recommendations; the suite already has this exact
  resolution-mode distinction in active use for an unrelated check (the cross-phase ceiling
  consistency cases), so the pattern to copy is already present in the file.

## Context Extension Recommendations

- **Topic**: shell-script argument-order swap detection as a general defensive pattern.
  **Gap**: no existing `.claude/context/` pattern file documents the "detect positional-argument
  swap without a false-positive on a legitimately keyword-shaped value" technique this task
  needs; it was derived fresh here.
  **Recommendation**: if a second script in this codebase ever needs the same kind of
  two-positional-argument swap guard, consider extracting the general shape (keyword-set
  membership test on each side plus an existence/type guard to break ties) into a short pattern
  note under `context/patterns/`. Not urgent — `validate-artifact.sh` is, as far as this research
  found, the only script in the corpus with this specific two-keyword-vs-path shape.

## Appendix

- Search queries / commands used:
  - `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ...` (freshness precheck, `FRESH`)
  - Direct invocations of `agent-system/extensions/core/scripts/validate-artifact.sh` with
    correct order, reversed order, both-keywords, neither-keyword, literal-file-named-`report`
    (with both a valid and an invalid second argument), and genuinely-missing-path fixtures
  - `grep -n` across `validate-artifact.sh` for the guard sequence, CFD_TOKENS, and the usage
    text locations
  - `grep -n` across `tests/test-validate-artifact.sh` for existing argument-order/arity coverage
    (none found) and for its `common_test_*`/`$VALIDATE`/`$VALIDATE_SRC` conventions
  - `grep -rn "validate-artifact.sh"` across `agent-system/` for call-site survey
  - `grep -n` in `skill-base.sh` for the exit-code-discrimination ("D-B") block
  - `grep -n`/`ls` against `specs/state.json`, `specs/TODO.md`, and `specs/archive/` for the
    named cross-repo overlap records
  - `git log --oneline -- agent-system/extensions/core/scripts/validate-artifact.sh` and the same
    for its test file, to corroborate the overlap-is-already-landed finding
- References: `agent-system/extensions/core/scripts/validate-artifact.sh` (lines 1–159 for the
  argument-parsing guard sequence; lines 226–304 for the existing CFD_TOKENS mechanism);
  `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`;
  `agent-system/extensions/core/scripts/skill-base.sh` (exit-code discrimination block);
  `.claude/context/formats/report-format.md`.
