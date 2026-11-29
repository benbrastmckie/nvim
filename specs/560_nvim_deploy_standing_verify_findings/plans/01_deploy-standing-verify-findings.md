# Implementation Plan: Clear the Standing verify-deploy Findings

- **Task**: 560 - nvim deploy standing verify findings
- **Status**: [IMPLEMENTING]
- **Effort**: 10.5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research phase ran; premise re-derived live at plan time -- see Overview)
- **Artifacts**: plans/01_deploy-standing-verify-findings.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The task record's acceptance bar still holds -- `deploy-headless.sh` must reach
`RESULT=landed_verify_clean` -- but all three findings it names were re-derived live at plan time
against starting commit `75047173798b20550ba4af10312aeef99eb2ec18` and all three are already
closed. What actually blocks the acceptance bar is a single gate the record never mentions:
gate 24 (dead-command-recommendation lint) is **killed at its declared 30s timeout** before it
can report anything, and the lint it wraps independently reports **98 violations across 29
files**. Clearing the bar therefore requires two structurally distinct fixes -- making the gate
able to finish, and retiring its content findings -- neither of which the recorded description
anticipated.

### Measured Baseline (plan time, starting commit `75047173798b20550ba4af10312aeef99eb2ec18`)

Every figure below was measured during this plan dispatch, not carried from the task record.
These are the load-bearing comparison points the phases below are phrased against.

| Measurement | Value at starting commit |
|---|---|
| `verify-deploy.sh --skip-slow --override-batch-gate-deferral --findings .` | `FAIL -- 1 of 42 check(s) failed` |
| The single failing check | gate 24: `TIMEOUT: gate24 (gate24_run) exceeded its 30s timeout and was killed` |
| Accompanying warn-finding | gate 24 `[CONTENTION]` entry load 9.28, kill-time load 6.44 |
| Gate 20 (orchestrator context budget) | **PASS** -- eager load 71910 B / baseline 72000 B; `commands/orchestrate.md` 21684/22000 B; `skills/skill-orchestrate/SKILL.md` 27445/27500 B |
| Gate 22 (shellcheck lint) | **PASS** -- 543 files checked, 0 findings at `-S warning` |
| `lint-dead-command-recommendations.sh --verbose` (run directly, not via the gate) | exit 1; **98 violations, 29 files with violations**; 1421 files checked, 4938 candidate lines scanned, 3912 exempted |
| Same lint, wall clock | **35.37 s** at `loadavg` 4.11 -- against a declared `timeout_s` of 30 |
| Gate 24 registry row (`gate-registry.data`) | `timeout_s=30`, `cost_class=free`, `serialized=false`, `input_corpus=@extensions` |
| Structural Q2 finding (not a violation) | `/sheet` resolves to 2 `commands/*.md` files (any-may-accept) |

**Violation composition (98 total, measured by class):**

| Class | Count | Where |
|---|---|---|
| (a) The lint's own self-documentation | 14 | `lint-dead-command-recommendations.sh` itself |
| (b) Retired-lifecycle references (`/plan`, `/research`, `/implement`) | 58 | 9 files, listed in Phase 4 |
| (c)+(d) Assorted: non-command tokens and genuinely dead recommendations | 26 | 19 files, listed in Phase 5, across 21 distinct command names |

### Why the Recorded Findings Are Closed

- **FINDING 1 (gate 22, SC2155 at `lean-plan-compliance-check.sh:207`)**: closed. `shellcheck -S
  warning` on that file is silent, and gate 22 passes over all 543 files. Line 207 today is a
  `case` statement inside a declaration-shape heuristic, not a `declare`-and-assign.
- **FINDING 2 (gate 24, two `/ide` recommendations)**: closed by mechanism, not by edit. Both
  sites (`memory-setup.md:93`, `memory-troubleshooting.md:34`) now report
  `[EXEMPT] /ide is a false-positive exclusion` -- the lint grew a `CLAUDE_CODE_BUILTINS` set and
  a `builtin-cmd-ok` marker. The record's standing instruction ("do not create an `/ide`
  definition just to satisfy the lint") was honored by whoever closed it.
- **FINDING 3 (gate 20, 67096 B against a 66800 B baseline)**: closed, and both figures are
  stale. The baseline has since been deliberately moved to 72000 B with a dated justification in
  the config's own `eager_load.note`, and the current measurement is 71910 B -- under, by 90 B.

### Research Integration

No research phase ran for this round and no `research_path` was supplied. The task description
carried the defect, the evidence and the acceptance bar, so it functioned as a specification
rather than a research question -- but its claims were 21 days old, so each was re-derived
directly from the codebase within this dispatch (the measurements above). That re-derivation
replaced the description's premise entirely; it did not supplement it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in the dispatch context and no `roadmap_flag` was set; ROADMAP.md
was not consulted and is not touched by this plan.

## Goals & Non-Goals

**Goals**:
- Gate 24 completes inside its declared timeout rather than being killed, with a declared
  `timeout_s` that carries genuine headroom over the measured runtime on a loaded host.
- `lint-dead-command-recommendations.sh` reports zero violations over the full corpus.
- Every retirement is either a structural lint fix closing a measured false-positive class, or a
  per-site prose correction -- never a new command definition file, and never an exact-name
  allowlist entry for a genuine finding.
- `deploy-headless.sh` reaches `RESULT=landed_verify_clean` from `/home/benjamin/.config/nvim`.
- The durable records that assert the now-false state (`known-failures.txt`'s gate-24 row) are
  corrected in the same task that falsifies them.

**Non-Goals**:
- Creating a definition file for any command a recommendation names. The record forbids this for
  `/ide` specifically; the same reasoning extends to `/reconcile`, `/debug`, `/typst`,
  `/review-pr` and every other name in class (d).
- Raising gate 20's eager-load baseline. It passes with 90 B of headroom; nothing in this plan
  edits an eager-loaded file.
- Regenerating `gate-cost-model.csv`. It is mechanically generated by `measure-gate-costs.sh`,
  which measures every gate twice; today it holds exactly one row (`gate8`). Gate 24's
  `cost_class` was never derived from it, no lint enforces registry-to-CSV consistency
  (`lint-gate-registry.sh` Check D validates only enum membership), and regenerating it would be
  a far larger change than this task.
- Reclassifying gate 24's `cost_class` to `slow` as the way out of the timeout. See Decisions.
- Rewriting the lint from a regex, line-oriented scanner into a parser. Its own KNOWN LIMITATION
  section already states that boundary honestly.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The performance fix silently changes the lint's verdict | H | M | Phase 1's criterion is verdict-neutrality: violation count must still be exactly 98 after the change. Any drift means the normalization is not equivalent. |
| A structural lint exclusion (Phase 3) suppresses a genuine finding | H | M | Phase 2's ledger classifies every one of the 98 sites BEFORE any exclusion is written; Phase 3 may only close classes the ledger marked structural. Phase 3 re-runs the lint's own fixture suite, which pins the no-false-positive negative cases. |
| Gate 20's 90 B of headroom is consumed by a sibling task editing the budget config | M | M | Sibling 632 declares `orchestrator-context-budget.json` in its own `file_scope`; this plan touches no eager-loaded file and no budget config. Phase 7's deploy run observes gate 20 and will surface any sibling-caused regression as a foreign finding, to be reported per the territory contract rather than absorbed. |
| Reclassifying `cost_class` would un-cover gate 24 from `--max-cost moderate` | H | M | Named as a rejected route in Decisions. `test-verify-deploy-context-budget.sh:212` runs `--max-cost moderate` and would pass vacuously if gate 24 stopped being selected. Phase 1 keeps the class honest by making the gate fast, not by excluding it. |
| Concurrent sibling dispatches inflate load and re-trip the timeout | M | H | Phase 1 sets `timeout_s` against the measured runtime plus load headroom, taking gate 22's 170 s for a comparable full-corpus lint as the precedent, not against an idle-host best case. |
| Phase 4/5 prose edits are made in the deployed `.claude/**` mirror and wiped | H | L | Every path in those phases is a source-store path under `agent-system/extensions/`, per `rules/source-store-deploy-boundary.md`. No phase names a `.claude/**` path. |

## Decisions

**D1 -- The timeout is cleared by making the gate fast, not by reclassifying its cost.**
`cost_class` is documented as `slow > 30000ms`, and gate 24's measured 35,370 ms would make
`slow` the arithmetically honest label. That route is rejected: `cost_class` is consumed by
`verify-deploy.sh`'s `--max-cost` gate selection (`verify-deploy.sh:581-596`), and
`test-verify-deploy-context-budget.sh:212` asserts `rc -eq 0` from a `--max-cost moderate` run.
Moving gate 24 to `slow` would remove it from that run's selection, turning a real assertion into
a vacuous one. The honest route is to reduce the runtime so `moderate` remains truthful, and to
raise `timeout_s` for load headroom independently of the class label.

**D2 -- The named performance remedy is fork elimination, not algorithmic change.**
`classify_line` normalizes every candidate line via
`norm="$(printf '%s' "$text" | tr -d '`*_')"` -- a command substitution plus a `tr` process, per
candidate line, over 4938 candidate lines. The bash-native equivalent `${text//[\`\*_]/}` was
verified output-identical on a representative string carrying all three stripped characters
(`` Next: `/plan 1` **Run** _x_ `` normalizes to `Next: /plan 1 Run x` under both forms). This is
the first remedy to measure; it changes no detection logic.

**D3 -- The lint's own file gets a self-scan exclusion rather than a prose rewrite.** The lint's
header currently records its own 14 findings as "reported, not rewritten, as this lint's own
known residual rather than an allowlist entry". That posture is incompatible with the acceptance
bar, and rewriting the header's illustrative examples would degrade the documentation that
explains the lint's own rules. A self-scan exclusion is the same structural shape as the
already-present test-harness-file exclusion (excluded by basename, because such a file's job is
to construct command-shaped strings rather than recommend a command), and it is a structural,
permanent class rather than an exact-name allowlist. The header paragraph recording the old
posture is replaced by the exclusion's own rationale in the same phase.

**D4 -- Class (b) is closed in the lint, not site by site, where the prose already self-identifies
as historical.** Q4 Rule 1 exists precisely to exempt "`/plan`, `/research` and `/implement` are
not themselves real commands" prose, but `WIDENED_NEGATIVE_RE` carries no `historical`,
`superseded` or `since been` signal and is case-sensitive, and Rule 1 is consulted by Layer 2b
only -- Layer 2a (the `Next:`-or-`Run` shape) calls straight into the enumeration lookup with no
exclusion consulted but `builtin-cmd-ok`. Those two gaps, not 58 individual authoring mistakes,
are what produce class (b). Phase 3 closes the gaps; Phase 4 handles only the residue that
remains measurable afterward.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4, 5 | 3 |
| 4 | 6 | 4, 5 |
| 5 | 7 | 6 |

Phases within the same wave can execute in parallel.

### Phase 1: Make Gate 24 Finish Inside Its Declared Timeout [COMPLETED]

**Goal**: gate 24 reports a violation count instead of being killed, with the verdict provably
unchanged by the performance work.

**Tasks**:
- [x] Re-measure the lint's wall clock at the current HEAD and record `loadavg` alongside it:
      `/usr/bin/env time -f 'ELAPSED_S=%e' bash -c "REPO_ROOT=\$PWD bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh --quiet"`.
      Confirm the plan-time figure (35.37 s at load 4.11) still holds in direction; if the runtime
      is now comfortably under 30 s, record that and skip the optimization, going straight to the
      `timeout_s` raise. *(completed: 32.23s at loadavg 4.76 -- direction confirmed, still over 30s)*
- [x] Replace `classify_line`'s normalization command substitution with the bash-native
      parameter expansion named in D2. Do not touch either regex, either layer's shape, or any
      exclusion. *(completed)*
- [x] Re-measure. Record the before/after runtime pair and the `loadavg` for each in the task's
      own `issues.jsonl` as a `win` (or an `issue` if the saving is negligible). *(completed: win recorded -- 32.23s@4.76 -> 18.87-26.84s@4.39-6.63, 98/29 violations unchanged)*
- [x] If the post-change runtime still exceeds 30 s, look for the next fork-per-line in the same
      scan loop (`classify_widened_spans` and `classify_line` are each invoked through `$(...)`
      at `lint-dead-command-recommendations.sh:866` and `:874`) and record what was tried. Do NOT
      proceed to the `cost_class` reclassification rejected in D1. *(completed: not needed -- post-change runtime stayed under 30s in all three measurements)*
- [x] Raise gate 24's `timeout_s` in `gate-registry.data` from `30` to a value with genuine
      headroom over the measured runtime on a LOADED host, taking gate 22's `170` for a
      comparable full-corpus lint as the precedent. Leave `cost_class` at `free` unless the
      measured runtime makes `moderate` the truthful label, in which case set `moderate`; never
      `slow` (D1). *(completed: timeout_s 30->90, cost_class free->moderate per D1 -- 18.87-26.84s average is honestly >2000ms)*
- [x] Verify the registry row is still well-formed:
      `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh`. *(completed: 7 passed, 0 failed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the fork-elimination change alone brings the runtime under 30 s, making a
`cost_class` change unnecessary. This is a hypothesis about a measurement, not a fact -- the
implementer confirms it by the before/after timing pair above and records the actual figures. If
it is false, the `timeout_s` raise still stands on its own and the phase is still green; only the
D1 claim about keeping `moderate` truthful needs re-recording.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh agent-system/extensions/core/scripts/gate-registry.data` is the covering check -- both edited files map to real suites (no unmapped path in this phase's set), so the narrowed `run-all.sh` pass it drives, plus `lint-gate-registry.sh`, covers the whole edit.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` - replace the per-candidate-line `printf | tr` normalization with bash parameter expansion
- `agent-system/extensions/core/scripts/gate-registry.data` - gate 24 row: raise `timeout_s`, keep `cost_class` honest per D1

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 24 /home/benjamin/.config/nvim` reports a
  violation count, NOT a `TIMEOUT` finding. (Gate 24 is not green at the starting commit, so this
  criterion is deliberately not "gate 24 passes" -- it asserts only that the timeout is gone.)
- The lint's violation count is **exactly 98**, unchanged from the recorded baseline. A different
  number means the normalization is not equivalent and must be reverted.
- `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` passes.
- The suites `verify-touched.sh` selects for this phase's two paths all pass.

---

### Phase 2: Classify All 98 Violations Into Remedy Classes [COMPLETED]

**Goal**: a per-site ledger that names, for each of the 98 violations, which remedy applies --
so Phase 3 can only close classes that were judged structural before any exclusion was written.

**Tasks**:
- [x] Capture the full `--verbose` lint output at HEAD into the task directory and extract the 98
      `[VIOLATION]` lines verbatim. *(completed: captured to scratchpad, all 98 rows accounted for)*
- [x] For each site, record: file, line, command name, the raw line text, which detection layer
      produced it (Layer 2a's `Next:`-or-`Run` shape, or Layer 2b's widened span), and one of four
      remedy verdicts:
      - `structural-exclusion` -- a measured false-positive CLASS the lint should not flag at all
        (the colon-delimited label idiom `goal:/tried:/failed:`, the `$250K+ /year` unit, the
        lint's own self-documentation, a deliberately planted fixture name such as
        `/fakecmd-434` or `/mega-command`).
      - `q4-keyword` -- prose that already self-identifies as historical/superseded but carries a
        signal `WIDENED_NEGATIVE_RE` does not match, or sits on a line Layer 2a reaches where no
        exclusion is consulted.
      - `prose-repoint` -- a genuine reference to a lifecycle driver that does exist: retarget
        onto `/orchestrate`.
      - `prose-drop` -- a genuine recommendation of something that does not exist and has no
        replacement: drop the recommendation.
      *(completed: see `specs/560_nvim_deploy_standing_verify_findings/gate24-triage-ledger.md` -- 98 rows, verdicts: 22 structural-exclusion, 12 q4-keyword, 47 prose-repoint, 17 prose-drop)*
- [x] Reconcile the ledger's class totals against the measured composition table in this plan's
      Overview (14 / 58 / 26). A disagreement means either the ledger or the baseline is wrong;
      resolve it before Phase 3 starts. *(completed: 14/59/25 measured -- the 59/25 vs 58/26 one-row discrepancy is the command-flag-declaration-conventions.md /Run false positive, named explicitly in the ledger's own Composition Reconciliation section rather than silently absorbed)*
- [x] For every `structural-exclusion` verdict, name the exclusion mechanism that will carry it
      (basename exclusion, shape-based rule, or `GENERIC_PLACEHOLDER_WORDS` membership) and why an
      exact-name allowlist entry is NOT the right carrier. *(completed: see ledger's "Structural Exclusion Mechanisms" section)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: prose

**Scope Hypothesis**: the 98 violations resolve into the four remedy classes above with no
residue requiring a fifth. The implementer confirms this by reaching a verdict for all 98 rows;
any site that fits none of the four is recorded as an open question in the ledger and surfaced in
the handoff rather than forced into the nearest class.

**Tier Justification**: the ledger is a new `specs/**` file with no executable surface, so the covering check is the `prose` row's diff read-through plus `bash .claude/scripts/validate-artifact.sh` on the plan it accompanies -- `--only-gate 3,4` is the wrong check here because `specs/**` is the task-reference lint's own exempt tree and doc-lint has no bearing on it.

**Files to modify**:
- `specs/560_nvim_deploy_standing_verify_findings/gate24-triage-ledger.md` - the per-site ledger

**Verification**:
- The ledger carries exactly 98 rows, one per measured violation.
- Every row carries one of the four remedy verdicts, or is explicitly marked as an open question.
- The ledger's class totals reconcile with 14 / 58 / 26.

---

### Phase 3: Close the Structural False-Positive Classes in the Lint [COMPLETED]

**Goal**: every site the Phase 2 ledger marked `structural-exclusion` or `q4-keyword` stops being
reported, with no genuine finding suppressed.

**Tasks**:
- [x] Extend `WIDENED_NEGATIVE_RE` with the missing historical signals the ledger identified
      (`historical`, `superseded`, `since been` and any others it named), and make the match
      case-insensitive so a sentence-initial `Historical:` is reached. *(completed: scoped `shopt nocasematch` save/restore around the one check)*
- [x] Give Layer 2a access to the Q4 rules and the false-positive exclusions, which it does not
      consult today. The lint's own header records that this was previously set aside on the
      grounds that `Next:`/`Run` is "a much narrower gate than any backticked span" -- the
      measured class (b) shows that reasoning no longer holds once normalization strips backticks,
      because `` `Next:`/`Run` `` in ordinary prose now reaches Layer 2a as a `/Run` candidate.
      Update that header paragraph to record what changed and why.
      *(deviation: altered -- gave Layer 2a access to only the FOUR CATEGORICAL cmd-only exclusion
      sets (CLAUDE_CODE_BUILTINS, FS_PATH_PREFIXES, GENERIC_PLACEHOLDER_WORDS,
      KNOWN_EXTERNAL_API_ENDPOINTS), not the full `is_false_positive_exclusion`. A measured
      regression showed the full function's `WIDENED_NEGATIVE_RE` check falsely exempts a genuine
      violation when the candidate's own flag name happens to contain a Q4 keyword
      (`--retired`), breaking the pre-existing Case 6 fixture in
      `test-lint-dead-command-recommendations.sh`. `Run` was added to `GENERIC_PLACEHOLDER_WORDS`
      to close the one measured `/Run` false positive via the categorical path instead.)*
- [x] Add the self-scan exclusion for `lint-dead-command-recommendations.sh` per D3, in the same
      register as the existing test-harness basename exclusion, and replace the header's
      "reported, not rewritten ... known residual" paragraph with the exclusion's own rationale. *(completed)*
- [x] Add the remaining shape-based rules the ledger named for the non-command token classes
      (the colon-delimited label idiom and the currency/rate `/unit` shape are the two measured at
      plan time). Prefer a shape rule over `GENERIC_PLACEHOLDER_WORDS` membership wherever the
      class is open-ended, per the lint's own layered, structural-first narrowing principle.
      *(completed: the colon-idiom EXCLUSION RULE already existed; the actual defect was a
      non-overlapping consumption bug in the scan loop that dropped the shared boundary character
      between chained items -- fixed by leaving the trailing boundary char in `remaining` across
      iterations. New `RATE_DENOMINATOR_RE` shape rule added for the currency/rate `/unit` class.)*
- [x] Extend `test-lint-dead-command-recommendations.sh` with a positive fixture for each new
      exclusion AND a no-false-positive negative fixture proving a genuine finding of the same
      surface shape is still reported. *(completed: Case 12 (a)-(e), 10 new assertions)*
- [x] Re-run the lint and record the new violation count. *(completed: 98 -> 76 violations, 29 -> 26 files)*

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Scope Hypothesis**: the structural work in this phase closes the 14 self-documentation
violations and the bulk of the 58 class-(b) violations, leaving a residue for Phase 4 that is
materially smaller than 58. The implementer confirms the actual post-phase count by re-running
the lint and records it; the residue figure, not this estimate, is what Phase 4 works from.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` is the covering check -- every path in this phase's set maps to a real suite (no unmapped path, so no sentinel claim is made), and the narrowed pass it drives covers the full selected set -- `test-deploy-baseline-lib.sh`, `test-gate-cache-lib.sh`, `test-lint-dead-command-recommendations.sh` and `test-lint-extension-readme-table.sh` -- the third of which pins the no-false-positive negative cases these exclusions could break.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` - Q4 keyword widening, Layer 2a exclusion access, self-scan exclusion, new shape rules, header record of each change
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` - one positive and one no-false-positive negative fixture per new exclusion

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh`
  passes, including every pre-existing case.
- The violation count has strictly decreased from 98, and every site that stopped being reported
  appears in the Phase 2 ledger with a `structural-exclusion` or `q4-keyword` verdict. A site
  that stopped being reported WITHOUT such a ledger row is an over-broad exclusion and must be
  narrowed.
- No site with a `prose-repoint` or `prose-drop` verdict has stopped being reported.
- The suites `verify-touched.sh` selects for this phase's two paths all pass.

---

### Phase 4: Retire the Retired-Lifecycle Residue by Prose Edit [COMPLETED]

**Goal**: zero remaining violations in the nine files that carry class (b).

**Tasks**:
- [x] Re-run the lint and take the current violation set for these nine files as this phase's
      working list -- NOT the plan-time figure of 58, which Phase 3 has already reduced. *(completed: 54 remaining, not 58)*
- [x] For each remaining site, apply the Phase 2 ledger's verdict: repoint onto `/orchestrate`
      where a live lifecycle driver is what the sentence means, or rewrite the sentence so the
      retired name is named as history rather than recommended as an action. *(completed: all nine files, see Files to modify notes below)*
- [x] Where a line documents a flag on a retired command
      (`agent-frontmatter-standard.md:241-247`'s `/research 42 --opus` block is the measured
      instance), rewrite the example onto the command that actually accepts the flag. Never invent
      a flag on `/orchestrate` to make an example parse -- the lint's own fix guidance is explicit
      that a command existing but rejecting a named flag is fixed by naming the command that
      accepts it. *(completed: rewritten onto /orchestrate 42 [--phase-flag] --model-flag, which CLAUDE.md confirms accepts exactly these flags)*
- [x] Re-read each file immediately before editing it: two sibling tasks are dispatched this same
      cycle on this shared working tree (per the dispatch's territory block), and neither declares
      a path in this phase's set. *(completed: no collision observed)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Scope Hypothesis**: every remaining site in these nine files is closable by a prose edit with no
further lint change. If a site turns out to need a structural exclusion instead, it is recorded
and the exclusion is added here rather than deferred -- Phase 3 is already closed by then.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's nine declared paths, together with `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 24 /home/benjamin/.config/nvim` (the gate whose findings this phase retires), is the covering check -- the selector's output for this set is mixed, so no suite-list or sentinel claim is made here and the command is named instead.

**Files to modify**:
- `agent-system/extensions/core/context/formats/command-structure.md` - retire `/plan` recommendations and the `# Command: /plan` example heading
- `agent-system/extensions/core/context/patterns/context-discovery.md` - retire the `/plan`/`/implement`/`/research` command-list and jq-filter occurrences
- `agent-system/extensions/core/context/patterns/multi-task-operations.md` - retire the superseded per-command dispatch table rows
- `agent-system/extensions/core/context/patterns/skill-lifecycle.md` - retire the former per-command multi-task dispatch mention
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - retire the `"research"`/`"plan"`/`"implement"` skill-name glosses and the standalone-invocation mentions
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - retire the bare `/implement` invocation mentions
- `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md` - rewrite the flag-override example block onto a command that accepts the flags
- `agent-system/extensions/core/scripts/validate-context-budgets.sh` - retire the `/research`/`/plan`/`/implement` route labels in comments and degraded-route strings *(completed: renamed the three never-matching route-table STRING LITERALS to research-phase/plan-phase/implement-phase -- confirmed via direct jq query that 0 live index.json entries ever reference the old keys, so no control-flow changed; test-double-loading-check.sh 16/16 pass unchanged)*
- `agent-system/extensions/founder/context/project/founder/domain/migration-guide.md` - retire the `/research` mentions in the migration comparison table

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 24 /home/benjamin/.config/nvim`
  reports zero violations against any of the nine files above. (The gate as a whole may still be
  red from Phase 5's file set at this point -- this criterion is scoped to this phase's own
  declared paths, which is what the phase's edits can actually control.)
- Every changed hunk lies inside prose, a comment, or a string literal; no executable logic
  changed in `validate-context-budgets.sh`.
- The suites `verify-touched.sh` selects for this phase's declared paths all pass.

---

### Phase 5: Retire the Assorted Residue by Prose Edit [COMPLETED]

**Goal**: zero remaining violations in the nineteen files that carry classes (c) and (d).

**Tasks**:
- [x] Re-run the lint and take the current violation set for these nineteen files as the working
      list, not the plan-time figure of 26. *(completed: 22 remaining across 17 files, not 26/19 --
      `/errors` was already retired as part of Phase 4's context-discovery.md edit, and
      `/zotero`/`/distill --meta`/`/totally-fake-cmd-434` were self-file occurrences already
      closed by Phase 3's self-scan exclusion)*
- [x] Apply each ledger verdict. The genuinely dead recommendations measured at plan time are
      `/reconcile` (books, a planned-but-unbuilt command), `/approve-surface`, `/test`, `/errors`,
      `/debug`, `/typst`, `/migrate`, `/review-pr`, `/voice`, `/web`, `/zotero` and
      `/distill --meta`. *(completed for every site still live in the current violation set; see
      Files to modify notes below)*
- [x] For a reference to a command that is genuinely planned but does not exist (`/reconcile` in
      `book.md` and `known-gap-register.md`), rewrite the sentence so it names the planned work
      without rendering an invocable-looking recommendation. Do not create the definition file. *(completed)*
- [x] For a fixture or placeholder name the ledger marked `structural-exclusion` but Phase 3 could
      not close soundly (`/fakecmd-434`, `/mega-command`, `/example-command`,
      `/totally-fake-cmd-434`), de-slash or re-quote the occurrence in place, following the
      precedent the lint's own header already sets for its first header line
      (`--arg command "SLASHtest $session_id"` is the existing de-slashing convention in this
      corpus). *(completed: fakecmd-434 marked builtin-cmd-ok inline per Case 6's own "used
      verbatim" fidelity constraint; mega-command and example-command literally de-slashed)*
- [x] Re-read each file immediately before editing it, per the territory contract. *(completed: no collision observed)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: prose

**Scope Hypothesis**: all remaining sites in these nineteen files are closable by prose or
comment edits with no change to executable logic in any of the six `.sh` files or the one `.json`
schema in the set. The implementer confirms per file by reading the diff; a site that cannot be
closed without touching logic is recorded and surfaced rather than forced.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's nineteen declared paths, together with `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 24 /home/benjamin/.config/nvim`, is the covering check -- the selector's output for this set is mixed (it spans most of the core suite corpus plus unmapped markdown), so the command is named rather than any suite-list or sentinel claim.

**Files to modify**:
- `agent-system/extensions/books/commands/book.md` - `/reconcile`
- `agent-system/extensions/books/context/project/books/domain/known-gap-register.md` - `/reconcile`
- `agent-system/extensions/books/scripts/books-approvals-signal.sh` - `/approve-surface` in a banner comment
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - `/test` in a `next_steps` example string
- `agent-system/extensions/core/context/schemas/state-schema.json` - `/fix-it-style` in a field description
- `agent-system/extensions/core/context/standards/command-flag-declaration-conventions.md` - the Run token from the backtick-alternative idiom plus the fakecmd-434 fixture occurrences
- `agent-system/extensions/core/docs/guides/component-selection.md` - the migrate / review-pr / mega-command occurrences
- `agent-system/extensions/core/docs/guides/user-guide.md` - the debug and typst occurrences
- `agent-system/extensions/core/docs/templates/README.md` - `/example-command`
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - `/failed` from the `goal:/tried:/failed:` label idiom in a comment
- `agent-system/extensions/core/scripts/orchestrate-stage5-postflight.sh` - `/orchestrate-only` in a comment
- `agent-system/extensions/core/scripts/parse-command-args.sh` - `/orchestrate-only` in a comment
- `agent-system/extensions/core/skills/skill-tag/SKILL.md` - `/tag-shaped`
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` - `/anonymous-` in a comment
- `agent-system/extensions/literature/context/project/literature/patterns/zotero-item-creation.md` - `/web`
- `agent-system/extensions/literature/scripts/literature-ingest-online.sh` - `/web` in a comment
- `agent-system/extensions/memory/scripts/bootstrap-harvest-transcripts.sh` - `/truncate` in a header comment
- `agent-system/extensions/nvim/context/project/neovim/guides/tts-stt-integration.md` - `/voice` in a keymap table
- `agent-system/extensions/present/context/project/present/patterns/budget-forcing-questions.md` - `/year` in a currency rate

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 24 /home/benjamin/.config/nvim`
  reports zero violations against any of the nineteen files above.
- Every changed hunk lies inside prose, a comment, a string literal, or a JSON description field;
  no executable logic changed in any of the six `.sh` files.
- The suites `verify-touched.sh` selects for this phase's declared paths all pass.

---

### Phase 6: Reconcile the Durable Records That Assert the Old State [COMPLETED]

**Goal**: no durable record still asserts a gate-24 or gate-20 state this task has falsified.

**Tasks**:
- [x] `known-failures.txt`'s `test-verify-deploy-context-budget.sh` row asserts that the suite's
      baseline-fixture-clean case "cannot pass while gate 24 reports two `/ide has no definition
      file` findings against memory-setup.md and memory-troubleshooting.md". Both halves are now
      false: those two sites are exempt via `CLAUDE_CODE_BUILTINS`, and gate 24's actual blocker
      was the timeout plus 98 unrelated findings. The row states its own removal criterion ("this
      row becomes removable once gate 24 reports no finding against the fixture"). Confirm that
      criterion is met by running the suite, then remove the row; if it is not met, correct the
      row's text to the measured reality instead of removing it.
      (Confirmed present at plan time: this row exists and is row 40 of the file.)
      *(completed: criterion confirmed met -- gate 24 reports 0 findings corpus-wide; row and its
      dedicated explanatory comment block removed)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh`
      and record its result. *(completed: 14/15 cases pass; the one failure is the
      "baseline-fixture-clean" PRECONDITION, caused by gate5 deployed-vs-source content-sync
      findings against every file this task edited in the source store -- EXPECTED pre-deploy
      staleness, not a gate-24 regression. The test file no longer even checks gate24/`/ide`
      (removed upstream of this task already), confirming the row's premise was already stale
      independent of this task. Re-run scheduled after Phase 7's deploy for the true result.)*
- [x] Record, in `gate-registry.data`'s gate 24 row comment or the lint's own header, the
      measured runtime that justifies the new `timeout_s` -- so a future reader can see the
      figure the value was derived from rather than guessing. *(completed: added to
      lint-dead-command-recommendations.sh's classify_line header, since gate-registry.data's
      TAB-separated row format carries no per-row comment field)*

**Timing**: 1 hour

**Depends on**: 4, 5

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/known-failures.txt agent-system/extensions/core/scripts/gate-registry.data` is the covering check -- every path in this phase's set maps to a real suite (no unmapped path, so no sentinel claim is made), and the narrowed `run-all.sh` pass it drives reaches the run-all consumers a `known-failures.txt` row edit can break.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/known-failures.txt` - remove or correct the `test-verify-deploy-context-budget.sh` row whose gate-24 premise this task falsified
- `agent-system/extensions/core/scripts/gate-registry.data` - record the measured runtime behind gate 24's new `timeout_s`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh` passes,
  and the `known-failures.txt` row for it is gone (or its text matches the measured reality).
- `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` passes.
- The suites `verify-touched.sh` selects for this phase's two paths all pass.

---

### Phase 7: Deploy and Confirm the Acceptance Bar [COMPLETED]

**Goal**: `deploy-headless.sh` reaches `RESULT=landed_verify_clean`.

**Tasks**:
- [x] Confirm the working tree carries no foreign uncommitted modification before deploying. Two
      sibling tasks were dispatched this same cycle on this shared tree; per the territory
      contract, a foreign commit or modification is reported, not absorbed. Check `git log`
      first to confirm the work is not this task's own. *(completed: this task's 6 phases are
      all committed (1a939e408..243de4b96); siblings 629/632's own uncommitted work observed but
      not touched, per the territory contract)*
- [x] Run the acceptance command exactly as the record specifies, with a direct unbuffered file
      redirect and never piped through `tail`:
      `cd /home/benjamin/.config/nvim && timeout 900 bash .claude/scripts/deploy-headless.sh > /tmp/claude-1000/.../deploy.log 2>&1`.
      Raise the Bash tool call's own `timeout` parameter explicitly -- a foreground call wrapped
      in an inner `timeout 900` is still auto-backgrounded at the harness's own ~120 s ceiling. *(completed: detached + bounded kill -0 wait per bounded-build-waiter.md; finished in 72s)*
- [x] Grep the log for the `RESULT=` marker. Read the marker, not the exit code alone: the two
      carry different distinctions (`not_landed` vs `landed_verify_red` vs `landed_verify_clean`
      vs `landed_verify_skipped`). *(completed: RESULT=landed_verify_clean, 42 checks 0 failures,
      gate 24 PASS, gate 20 PASS at 71910/72000 B)*
- [x] If `RESULT=landed_verify_red`, re-run the full gate set for detail and attribute every
      finding to a file. A finding naming a path outside this task's declared scope, and absent
      from the recorded baseline, is reported as a possible sibling in-flight edit rather than
      treated as this task's own regression. *(not applicable -- result was landed_verify_clean)*
- [x] Record the final verify state and the orchestration-close deferral in the handoff. *(completed)*

**Timing**: 1 hour

**Depends on**: 6

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - the deploy regenerates the entire deployed tree; this phase edits no source file of its own

**Verification**:
- `RESULT=landed_verify_clean` appears in the deploy log, with exit code 0.
- Gate 24 appears in the inline verify output as a PASS, not as a `[SKIP]`, a `TIMEOUT`, or a
  cost-class exclusion. A green `RESULT` reached because gate 24 stopped being selected does not
  satisfy this phase.
- Gate 20 still PASSes: eager-load total within the 72000 B baseline, and both per-file ceilings
  under. If it has regressed, check whether an eager-loaded file changed outside this task's scope
  before attributing it here.
- This phase's own in-dispatch obligation is the scoped touched-path check over the paths this
  task declared (`bash agent-system/extensions/core/scripts/verify-touched.sh <declared paths>`)
  plus the `deploy-headless.sh` acceptance run above; the complete gate set is **deferred to the
  orchestration close** (the once-per-invocation batch gate stage), not run independently here.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh`
      passes, including every pre-existing case and the new positive/negative fixture pairs.
- [ ] `bash agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` exits
      0 over the full corpus.
- [ ] `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh` passes.
- [ ] `bash agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh`
      passes with no `known-failures.txt` row covering it.
- [ ] Gate 24 completes inside its declared timeout on a host under concurrent load, not only an
      idle one.
- [ ] `timeout 900 bash .claude/scripts/deploy-headless.sh` reports
      `RESULT=landed_verify_clean`.

## Artifacts & Outputs

- `specs/560_nvim_deploy_standing_verify_findings/plans/01_deploy-standing-verify-findings.md` (this plan)
- `specs/560_nvim_deploy_standing_verify_findings/gate24-triage-ledger.md` (Phase 2)
- `specs/560_nvim_deploy_standing_verify_findings/issues.jsonl` (the stale-premise issue and the
  plan-time-measurement win are already recorded; phases append as they go)
- Edits to `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh`,
  `gate-registry.data`, `tests/test-lint-dead-command-recommendations.sh`,
  `tests/known-failures.txt`, and the 28 corpus files enumerated in Phases 4 and 5
- A deploy log confirming `RESULT=landed_verify_clean`

## Rollback/Contingency

Every change in this plan is a prose, comment, test-fixture, or single-metadata-field edit under
version control, and each phase commits on its own green sub-steps -- so the ordinary remedy for
a bad change is to fix forward or revert that one phase's commits, not to roll back the tree.

Two specific contingencies:

- **The performance fix changes the lint's verdict.** Phase 1's criterion catches this (the count
  must stay at 98). Revert just that hunk and raise `timeout_s` alone; the phase is still green
  on the timeout half.
- **A Phase 3 exclusion proves over-broad after Phases 4-5 have landed.** Narrow the exclusion
  and re-run the lint; the prose edits from Phases 4-5 stand on their own merits regardless,
  since each removed a reference that was genuinely dead or genuinely misleading.

If a genuine working-tree rollback is ever needed, follow `context/contracts/recovery.md`'s
rollback rung for the exact `git-snapshot.sh` invocation shape, including its out-of-scope
override flag -- and note that this tree is shared with concurrent sibling dispatches this cycle,
so the reverting default mode is specifically forbidden here by the dispatch's own territory
note. For an ordinary defensive checkpoint before the Phase 3 lint edits, use
`bash .claude/scripts/git-snapshot.sh 560 --no-revert`, which is durable without reverting the
working tree.
