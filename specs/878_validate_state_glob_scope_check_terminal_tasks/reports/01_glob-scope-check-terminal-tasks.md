# Research Report: Task #878

**Task**: 878 - Extend validate-state.sh's glob-shaped file_scope check so terminal tasks are not structurally invisible to it
**Started**: 2026-12-17T20:39:34Z
**Completed**: 2026-12-17T20:52:00Z
**Effort**: ~1.5h research; implementation estimated small (one check block, one comment block, two fixtures)
**Dependencies**: None. Sibling task 884 declares `agent-system/extensions/core/scripts/validate-state.sh` in its own `file_scope` -- shared territory, see Risks.
**Sources/Inputs**:
- `agent-system/extensions/core/scripts/validate-state.sh` (source store; byte-identical to the deployed copy today)
- `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh` (canonical `is_glob_entry`)
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` (the downstream consumer)
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` (existing fixtures, content-gating)
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` (Class G, the sibling glob surface)
- `agent-system/extensions/core/commands/task.md:427` (the interactive advisory consumer)
- Live measurement over 27 deployed `specs/state.json` stores on this machine, plus `specs/archive/state.json`
- Git-history reconstruction of the Sapience app repository's 306-entry state, and an executed prototype against it
**Artifacts**:
- `specs/878_validate_state_glob_scope_check_terminal_tasks/reports/01_glob-scope-check-terminal-tasks.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **The defect is reproduced and machine-confirmed, not inferred.** Reconstructing the Sapience app repository's state at commit `0f5218fee` and running the current source-store `validate-state.sh` against it produces, verbatim: `[PASS] No glob-shaped file_scope entries found` -- while that file carries 306 trailing-asterisk entries on `project_number` 201 (`harness_rename_tests_by_subject`, status `completed`). The PASS text asserts a universal negative that is false of the file it just read.
- **The narrowing is inherited, not a cost decision.** Check 11's own comment gives its scope rationale as exactly one clause: "Same non-terminal population as Check 8/9/10." Checks 8 and 9 are dispatch-time collision checks (terminal tasks cannot collide) and Check 10 is a scope-*presence* check (a finished task needs no scope) -- both narrowings are semantically correct for their own subject. Check 11's subject is entry *well-formedness*, and that rationale does not transfer. No cost or noise argument for the narrowing exists anywhere in the file.
- **Widening costs almost nothing, measured.** Across all 27 deployed stores on this machine (779 `active_projects`, 278 of them terminal), widening Check 11 to the full `active_projects` population adds exactly **5** new WARN findings, on 4 completed tasks, in 2 repos -- and all 5 are legitimate globs (`*.lean`, `*.typ`, `.opencode/**`), not malformed entries. Runtime cost is **2 ms** on a 9.7 MB / 776-project / 7,027-entry store (84 ms -> 86 ms): jq's parse dominates, the filter does not.
- **A prototype proves the fix catches the real case.** A widened Check 11, run against the reconstructed 306-entry state, emits 10 WARN lines plus `... and 296 more`, turning the false PASS into an honest finding.
- **Recommendation: option (a), widened, with option (b)'s scope statement discharged as a property of the widened output** -- the two are not exclusive, and (a) alone would leave a new ambiguity in place of the old one (see Decisions). Pure (b) is rejected: it would have reported "none among 83 non-terminal tasks" over the 306 entries -- honest, but still blind.
- **One residual gap stays open and must be stated, not closed here**: archive mode (Checks A1-A6) has no `file_scope` check of any kind, yet `milestone_maturity_member_file_scope` reads `archived_projects`/`completed_projects` scope *by design*. 28 glob entries sit in this repo's archive today, unreachable by Check 11 under either option.

## Context & Scope

Researched: whether Check 11's non-terminal-only scan is a deliberate cost decision or an inherited filter; what widening it would actually cost; whether terminal-task `file_scope` is genuinely read downstream; and which of the task description's two options (widen, or report scope) the evidence supports.

Constraints honoured: the edit target is the source store (`agent-system/extensions/core/**`), never the deployed `.claude/**` mirror. No file was modified during this research; the one prototype was built in the scratchpad, copied into the scripts directory only to satisfy the script's sibling-library resolution, and deleted immediately.

Deliberately out of scope: closing the archive-mode gap (a new Check A7 over `archived_projects`/`completed_projects` -- a parallel check set, a materially larger change); the stale carried figure in `context/patterns/file-footprint-overlap.md:96`; and any change to `orchestrate-predispatch-review.sh` Class G.

## Findings

### Codebase Patterns

**The three cited anchors are accurate against the source store.** `:173` (summary bullet), `:1101` (the `--strict` cross-reference inside Check 10's comment), and `:1155` (the check's own declaration) all resolve correctly in `agent-system/extensions/core/scripts/validate-state.sh`. The deployed copy is byte-identical to the source store today (`diff` = 0 lines) even though the dispatch's deploy-freshness context reports extension `core` as stale -- the staleness is in some other core file.

**Check 11's scan population and its stated reason.** The check at `:1155` filters `active_projects` to non-terminal entries, and its comment's entire scope rationale is the final clause: `Same non-terminal population as Check 8/9/10.` That is a consistency argument, not a cost argument. The surrounding comment discusses at length *why a glob is not invalid* (it stays legitimate for the Containment predicate) but says nothing about why terminal tasks are excluded.

**Why the sibling checks' narrowing is correct and Check 11's is not.**

| Check | Subject | Why non-terminal is right for it | Transfers to Check 11? |
|---|---|---|---|
| 8 | coarse whole-directory roots, by blast radius | blast radius is a dispatch-time collision notion | No |
| 9 | duplicate entries within one scope | same | No |
| 10 | scope *presence* | a finished task legitimately has no scope; nothing will be dispatched against it | No |
| 11 | entry *shape* / well-formedness | a terminal task's entries are still read downstream | — |

Check 10's narrowing is additionally *asserted* by a dedicated fixture (`test-validate-state.sh`, "Check 10 terminal-exclusion fixture": a completed entry with no `file_scope` must produce no finding). That fixture scopes to Check 10 only and is unaffected by widening Check 11.

**The downstream consumer that reads terminal scope, and the exact mechanism of the silent failure.** `scripts/lib/milestone-maturity-lib.sh`'s `milestone_maturity_member_file_scope` (`:378`) unions `file_scope` over a milestone's member task ids from **both** `active_projects` **and** the sibling archive's `archived_projects`/`completed_projects` (`:402-403`). Milestone members are by construction mostly completed -- reading terminal scope is this consumer's primary purpose, not an edge case. It then pipes those paths through `_mml_resolve_renames` (`:344`), whose substitution is a bare associative-array lookup:

```bash
printf '%s\n' "${_mml_rn_map[$p]:-$p}"
```

This is exact string equality. An entry `tests/foo.py*` never equals the rename map's key `tests/foo.py`, so it falls through to the `:-$p` default unchanged -- no warning, no non-zero return. The library's own comment anticipates one graceful-degrade case (a rename git reports as delete+add) and names `slice-series.sh`'s `ss_check_no_unclaimed_deletions` as the independent catch for it; the malformed-entry case has no such catch. Mechanism confirmed by reading, not inferred.

**The sibling glob surface is not a parallel defect.** `orchestrate-predispatch-review.sh` Class G applies `is_glob_entry` to *batch candidates*, which are non-terminal by construction. Its narrowing is correct and needs no change.

**Archive mode has no `file_scope` check at all.** Checks A1-A6 cover top-level shape, `project_number` type, `project_name`/`task_type` presence, status membership, unknown per-entry fields, and duplicate `project_number`. None touches `file_scope`. `--archive --fix` refuses loudly precisely because "`--fix` repairs only active-mode Check 9 ... which has no archive-mode analogue."

**The verdict surfaces in three places, and only one of them is ambiguous.** (1) the PASS line at `:1178`, `No glob-shaped file_scope entries found` -- names no population, unlike Check 10's PASS which already says `among $scope_denominator non-terminal task(s)`; (2) the per-finding WARN lines at `:1182`, which name a `project_number` and so carry their population implicitly; (3) `commands/task.md:427`, which greps the literal string `file_scope` out of base-mode output into an interactive task-creation advisory -- both the PASS line and the WARN lines already match that grep.

**There is no info-level output channel.** `validate-state.sh` has exactly three: `log_pass` / `log_fail` / `log_warn` (`:625-627`), each incrementing its own counter. This is a hard constraint on option (b) -- see Decisions.

**The caller enumeration in the `--strict` comment is stale.** The comment at `:67-72` claims a four-caller list "confirmed at implementation time": `commands/task.md`, `verify-deploy.sh` gate 10, `tests/test-init-specs.sh`, `tests/test-validate-state.sh`. At least four further live call sites now exist: `skills/skill-roadmap/SKILL.md:127` (base mode), `tests/test-orchestrate-suggest-next-batch.sh:67`, `tests/test-migrate-roadmap-to-milestones.sh:285`, and `tests/test-orchestrate-cycle-plan.sh:9596` (copies the script into a fixture tree). The comment's *conclusion* still holds -- re-verified by grep, **no live caller passes `--strict`**; the two `--strict` mentions in `orchestrate-batch-admit.sh` (`:340`, `:354`) are promotion-criterion prose in comments, and `orchestrate-conclusion-roadmap.sh:565` documents a deliberate non-wiring -- but the list itself must be corrected, not merely re-asserted.

**Fixture content-gating is a required, non-obvious step.** `test-validate-state.sh` resolves its subject validator per check-group via `resolve_content_gated` (`:53`), which tries source-store first, deployed second, and accepts a candidate only if it matches **every** supplied grep pattern. Check 11's current gate is `resolve_content_gated SCOPE_VALIDATOR "validate-state.sh (Check 10/11)" "Check 10" "Check 11"`. A new fixture asserting post-change behaviour must be gated on a token present **only** in the changed validator, or it can silently resolve against a stale deployed copy and fail spuriously. The file's own stated precedent is to grep the last check added in a batch (see the `Check A6` gate's comment).

### Measured Evidence

**Reproduction of the false PASS** (the central measurement). Reconstructed state: `git show 0f5218fee:specs/state.json` from the Sapience app repository.

| Measurement | Result |
|---|---|
| Trailing-asterisk entries in that state | 306, all on `project_number` 201 |
| That task's status | `completed` (terminal) |
| Sample entries | `tests/test_accounts_v34723.py*`, `tests/test_akshat_mcp_1030.py*`, `tests/test_alex_nits_1102_ui.py*` |
| Current Check 11 verdict against it | `[PASS] No glob-shaped file_scope entries found` |
| Run summary | 14 passed, 71 warnings, 0 failed |

The 306 figure is independently re-derived here from git history, not carried from the task description: 20+ consecutive commits touching `specs/state.json` each hold exactly 306 such entries. The remediation has landed -- that repository now carries 0.

**Prototype verdict under widening.** Replacing the non-terminal filter with the full `active_projects` population, run against the same reconstructed state: 10 `Glob-shaped file_scope entry: project_number 201, entry 'tests/...py*'` WARN lines plus the `... and 296 more` line; warnings 71 -> 82; exit code unchanged (0, WARN-only).

**Cost of widening, across every deployed store on this machine.** 27 stores, 779 `active_projects` entries, 278 terminal.

| Repository | New findings | Entries |
|---|---|---|
| `Projects/BimodalLogic` | 1 | `specs/evidence/seam-gluing-ray-product/*.lean` |
| `Projects/Logos/Vision` | 4 | `sapience/construction/chapters/*.typ`; `sapience/bridge/typst/appendices/*.typ`; `sapience/bridge/typst/chapters/*.typ`; `.opencode/**` |
| all 25 others, incl. this repo (43 terminal tasks, 834 entries) | 0 | — |

Total: **5 new WARN findings machine-wide**, every one a legitimate glob. Counted with the canonical `is_glob_entry` predicate (`test("[*?\\[]")`) and cross-checked by a second, differently-shaped enumeration that printed each carrying task with its status and entry list; both agree.

**Runtime cost.** Non-terminal filter vs. whole population, 5 runs each:

| Store | Non-terminal only | All projects | Delta |
|---|---|---|---|
| this repo's live store (1.3 MB, 126 projects, 834 entries) | 16 ms | 20 ms | +4 ms |
| synthetic large store (9.7 MB, 776 projects, 752 terminal, 7,027 entries) | 84 ms | 86 ms | +2 ms |

The delta does not grow with the terminal population, because jq's parse of the file dominates both.

**Archive population, unreachable under either option.** This repo's `specs/archive/state.json`: 727 `completed_projects` + 49 `archived_projects`, 7,027 scope entries, **28 glob-shaped** -- e.g. `.claude/**`, `agent-system/extensions/core/**`, `agent-system/extensions/*/agents/*-research-agent.md`, `specs/367_.../summaries/01_*-summary.md`.

### Generated/Derived Companion Surfaces

- **`.claude/scripts/validate-state.sh`** -- the deploy mirror of the edit target. Owned by `deploy-headless.sh`; wholly regenerated, no hand-authored region. Must be redeployed, and byte-identity confirmed, per the task's DONE WHEN. Bounded-wait idiom required: `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's `timeout` parameter raised to 600000.
- **`.claude/scripts/tests/test-validate-state.sh`** -- same, for the fixture file.
- **`agent-system/extensions/core/manifest.json:586`** already lists `tests/test-validate-state.sh` in the suite roster that `scripts/lint/lint-source-store-suite-roster.sh` enforces. No new entry is needed, because this task extends an existing test file rather than adding one.
- **No path-to-suite mapping requires updating.** `.claude-extensions.json` declares no `coupled_generated_surfaces` array (the advisory consult is a no-op here), and no suite-selection library carries a `validate-state.sh` path mapping.
- No other generated surface was found. Notably, **no** `context/` or `docs/` file mentions "Check 11" at all, so widening its scope forces no documentation regeneration.

### Adjacent, Out of Scope

`context/patterns/file-footprint-overlap.md:96` carries the figure "(observed: 3 of 249)" for live glob-shaped `file_scope` entries. The live count in this repo is 0 of 834 in `active_projects` and 28 of 7,027 in the archive. The figure is stale, the file is outside this task's edit target, and correcting it is a separate change.

## Decisions

1. **The narrowing is an inherited filter, not a cost or noise decision.** Evidence: the comment's sole scope rationale is population-consistency with Checks 8/9/10; those three narrowings each rest on a subject-specific reason that does not transfer to a well-formedness check; and no cost or noise argument appears anywhere in the file. The task description's caution against widening blindly is therefore discharged by evidence rather than deferred to -- the thing it warns might exist does not exist.

2. **Recommend option (a) -- widen to the full `active_projects` population -- with option (b)'s scope statement discharged as a property of the widened output, not as a substitute for it.** The two were framed as alternatives; the evidence says the superset is both correct and nearly free. Widening alone would replace one ambiguity with a subtler one (a PASS would then mean "none among `active_projects`", silently excluding a 7,027-entry archive that a live consumer reads), so the population must be named on the PASS line regardless of which option is taken.

3. **Pure option (b) is rejected.** Against the reconstructed 306-entry state it would have printed, accurately, "no glob-shaped entries among 83 non-terminal tasks" -- honest, and still blind to all 306. The task's own framing ("a check whose whole purpose is to catch malformed scope entries returned PASS over 306 of them") is satisfied only by a check that can see them.

4. **The scope statement must ride `log_pass`, never a new `log_warn`.** There is no info channel, and every `log_warn` increments `WARNINGS`. A scope statement emitted as a WARN would print unconditionally on every run, making `validate-state.sh --strict` exit 1 permanently against every store on earth. This is the single most consequential implementation constraint found.

5. **Terminal findings need their own WARN text.** The existing message's stated consequence -- "invisible to overlap-based collision detection (Check 8 above, and orchestrate-predispatch-review.sh Classes C/D/E)" -- is *false* for a terminal task: no dispatch will ever collide with a finished task. Emitting it unchanged over terminal entries would trade a false PASS for a false explanation. The applicable consequence for a terminal entry is the one measured above: it is read by `milestone_maturity_member_file_scope` and falls through `_mml_resolve_renames`'s exact-match substitution unrewritten.

6. **Check 11 stays WARN-only in base mode, and `--strict` still promotes it.** Its PROMOTION CRITERION ("advisory indefinitely -- globs remain legitimate for the Containment consumer") is unaffected by a population change and should be left standing verbatim. What changes is only the *reach* of the advisory.

7. **The archive gap is reported, not closed.** A Check A7 over `archived_projects`/`completed_projects` is a genuinely separate change against a parallel check set with its own entry shapes and its own `--archive --fix` refusal posture. Naming the boundary on the PASS line is in scope; implementing A7 is a follow-up.

## Recommendations

**1. Widen the Check 11 scan to the full `active_projects` population, partitioned by status.**
Drop the `is_terminal` filter at `:1155`'s jq program and carry each finding's status (or a derived `terminal` boolean) into the finding object alongside `project_number` and `entry`. The prototype that produced the measurements above did the minimal version of this: delete the `def is_terminal` line and the `$nonterm` binding, and iterate `$all[] as $task` directly.

**2. Emit two distinct WARN texts, keyed on the finding's population.**
- Non-terminal findings: keep the existing message **verbatim**. The fixture at `test-validate-state.sh` greps `Glob-shaped file_scope entry: project_number 1, entry '\*/agents/\*\*'` and the text is deliberately parallel to `orchestrate-predispatch-review.sh:975`'s Class G message; changing it breaks both the fixture and that parity.
- Terminal findings: a new message naming the consequence that actually applies -- that the entry is read by `lib/milestone-maturity-lib.sh`'s `milestone_maturity_member_file_scope` and passes through `_mml_resolve_renames`'s exact-match rename substitution unrewritten. It must retain the literal substring `file_scope` to stay inside `commands/task.md:427`'s advisory grep.

**3. Name the population on the PASS line, and keep naming it when findings exist.**
Replace `No glob-shaped file_scope entries found` with a form that states what was scanned and what was not -- the counts of non-terminal and terminal `active_projects` entries scanned, and explicitly that `specs/archive/state.json`'s `archived_projects`/`completed_projects` are **not** covered by any check. Model the wording on Check 10's existing PASS (`No missing/null/empty file_scope found among N non-terminal task(s)`), which already does the first half of this. Extend the `... and N more` line the same way so the population travels with a findings-present verdict too, satisfying the task's "surfaced wherever Check 11's verdict is surfaced" requirement at both exits.

**4. Add two regression fixtures to `test-validate-state.sh`.**
- The fixture the task requires: a **terminal** (`status: "completed"`) entry carrying a trailing-asterisk `file_scope` entry (e.g. `tests/test_foo.py*`), asserting the terminal-population WARN fires, that the non-terminal control entry draws the non-terminal message, and that exit stays 0 in base mode.
- A companion asserting the PASS line's scope statement: a store with **zero** glob entries across a mixed terminal/non-terminal population, asserting the PASS text names both counts. This is the fixture that makes option (b)'s half of the fix falsifiable rather than cosmetic.
- Gate both on a **new** `resolve_content_gated` token unique to the changed validator (a distinctive substring of the new scope-statement text), following the file's own `Check A6` precedent. Reusing the existing `"Check 10" "Check 11"` gate would let the new fixtures resolve against a pre-change deployed copy and fail spuriously.
- Add a `--strict` assertion over the terminal fixture: it must exit 1 under `--strict` and 0 without, confirming the new findings join the promotion path like every other Check 11 finding.

**5. Correct three comment sites, and record the decision where the next reader will hit it.**
- `:1155`'s comment: replace `Same non-terminal population as Check 8/9/10.` with the finding in Decision 1 -- that Checks 8/9/10's narrowings rest on subject-specific reasons (collision-time blast radius; scope presence for dispatch) that a well-formedness check does not share -- plus the measured widening cost (5 new findings across 27 stores; +2 ms on a 9.7 MB store) and the named downstream consumer. Leave the PROMOTION CRITERION paragraph standing verbatim.
- `:173`'s summary bullet: re-state the population so the header summary and the check agree.
- `:1101`: this is the `--strict` cross-reference the task flags. Two corrections. Its parenthetical `(Phase 4/Check 11 below)` labels the `--strict` *flag* as though it were Check 11 and should point at the `--strict` section at `:55` instead. And the caller enumeration at `:67-72` must be refreshed to the eight-plus live call sites found above -- its conclusion (no live caller passes `--strict`) was re-verified and still holds, so state it as re-verified with the corrected list, not merely re-asserted. Note alongside it the one real behavioural consequence: a store carrying historical terminal-task globs now exits 1 under `--strict` where it previously exited 0.
- `:58`'s D5 enumeration (`Checks 3, 4, 8, 9, 10, AND 11`) and the exit-code note at `:105` both remain accurate -- Check 11 stays WARN-only in base mode and `--strict`-promoted. No change needed; confirm rather than edit.

**6. Redeploy and confirm byte-identity.**
`timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to 600000), then `diff` the source-store and deployed copies of **both** `scripts/validate-state.sh` and `scripts/tests/test-validate-state.sh` and confirm zero output. The dispatch reports extension `core` as stale, so a redeploy is required regardless of this task's own edits.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **Shared territory**: sibling task 884 declares `scripts/validate-state.sh` in its own `file_scope` and is dispatched this same cycle on this same tree. | Re-read the file immediately before editing; stage only this task's own hunks with an explicit file list, never a directory or glob `git add`; never run `git-snapshot.sh` in its reverting default mode. Treat a foreign modification to `validate-state.sh` as 884's in-flight work and stop to report rather than proceeding. |
| A scope statement emitted via `log_warn` makes `--strict` exit 1 forever, against every store. | Decision 4: the statement rides `log_pass`. Assert in the companion fixture that a glob-free store exits 0 under `--strict`. |
| Changing the existing non-terminal WARN text breaks the fixture at `test-validate-state.sh` and Class G parity at `orchestrate-predispatch-review.sh:975`. | Recommendation 2: that text is kept verbatim; only a new, separate terminal-population message is added. |
| The new fixtures resolve against a stale deployed validator and fail spuriously. | Recommendation 4: a new `resolve_content_gated` token unique to the changed validator. |
| Widening floods `commands/task.md:427`'s interactive advisory in a repo with historical terminal-task globs (the reconstructed case would add 11 lines about one finished task). | Measured as 5 lines machine-wide today, so the live cost is negligible. The display cap at 10 plus the `... and N more` line already bounds the worst case. The terminal-population message should read as the advisory it is -- informational about a finished task, not an action item. |
| The PASS line's new text could be read as covering the archive. | Recommendation 3: the statement names the archive exclusion explicitly. |
| Plan-time reliance on the `--strict` caller enumeration, which was found stale once already. | Re-run the grep at implementation time rather than trusting either the current comment or this report's list. |

## Context Extension Recommendations

None. This is a `meta` task, and no `context/` or `docs/` file mentions Check 11 at all -- the check's full rationale lives in its own comment block, which is where Recommendation 5 keeps it. The one documentation-adjacent finding (the stale "3 of 249" figure in `context/patterns/file-footprint-overlap.md:96`) is a correction to an existing file outside this task's edit target, not a context gap.

## Appendix

**The general shape, for reuse.** A gate consults a narrower population than the one that can carry the fault, and reports PASS over the gap rather than reporting that it did not look. The diagnostic question that separates a correct narrowing from an inherited one: *does the check's own subject become meaningless outside the narrowed population, or merely unactionable there?* Check 10's subject (scope presence for dispatch) becomes meaningless for a finished task -- correct narrowing. Check 11's subject (entry well-formedness) stays fully meaningful, because a live consumer still reads those entries -- inherited narrowing. A PASS line that names its own denominator, as Check 10's already does, makes the distinction visible to the next reader without requiring them to re-derive it.

**Commands used (reproducible).**
- Reproduction: `git show 0f5218fee:specs/state.json > <scratch>/sapience-hist.json` in the Sapience app repository, then `bash agent-system/extensions/core/scripts/validate-state.sh <scratch>/sapience-hist.json`
- Canonical predicate for all counts: `def is_glob_entry: test("[*?\\[]");` (from `scripts/lib/file-scope-overlap.sh:62`)
- Cross-repo survey: `find /home/benjamin/Projects -maxdepth 4 -path "*specs/state.json"`, one jq pass per store counting terminal-population glob entries
- Timing: 5 runs per variant, `date +%s%N` around a bare `jq -c` of each program against the same file
- Synthetic large store: this repo's `specs/archive/state.json` re-keyed as `{next_project_number, active_projects}` (776 projects, 7,027 entries)

**A note on the prototype's execution.** `validate-state.sh` resolves `lib/common.sh` and `lib/status-vocabulary.sh` relative to its own directory and exits 2 when neither candidate path resolves. A copy run from the scratchpad therefore aborts before reaching Check 11 -- and that abort is quiet enough (`RC=0` from the grep pipeline) to look like "the check found nothing." The prototype was run from inside `agent-system/extensions/core/scripts/` and deleted immediately afterwards. Any future prototype of this script must be run from a directory where its sibling libraries resolve, or its silence will be misread.
