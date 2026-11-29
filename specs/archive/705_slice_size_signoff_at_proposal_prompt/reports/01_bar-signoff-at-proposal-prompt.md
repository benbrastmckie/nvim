# Research Report: Task #705

**Task**: 705 - Interactive size sign-off at the proposal prompt
**Started**: 2026-11-25T17:30:00Z
**Completed**: 2026-11-25T17:36:00Z
**Effort**: small (single prose-only command-file edit plus redeploy)
**Dependencies**: None
**Sources/Inputs**: Codebase (source store under `agent-system/extensions/core/`), the ruling
  decision record, `.claude-extensions.json`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The change is confined entirely to `agent-system/extensions/core/commands/slice.md` (STEP 3
  and STEP 4) — prose only. No change is needed to `scripts/slice-series.sh` or
  `scripts/tests/test-slice-series.sh`: the script already accepts an arbitrary `bar.lines` /
  `bar.files` pair from the candidate document and never validates `bar.source` at all (it is a
  schema comment, not a checked field), so a `"chosen at prompt"` value flows through
  unmodified today.
- STEP 4's `AskUserQuestion` needs a fourth option, `adjust bar`, inserted between `approve` and
  `revise`, with a response handler that asks for a new lines/files pair, re-runs `check` against
  the candidate document with the new bar substituted, and loops back to the top of STEP 4.
- STEP 3's printed line drops the word `unmeasured` from its source label (`default, unmeasured`
  becomes `default`) because, with the percentile measurement withdrawn from this record's own
  scope, there is no measured alternative left for the label to contrast against. STEP 3 stays a
  print, not a question — no other change there.
- No `slice_bar` declaration, no percentile measurement, and no forge call are to be built; this
  is confirmed by direct `grep` — no `slice_bar` key exists anywhere in the source store or
  `.claude-extensions.json`, and `context/standards/repo-level-declarations.md` is untouched by
  this record (correctly absent from its file_scope).
- Verification path: `scripts/tests/test-slice-series.sh` (45 passed, 0 failed today, confirmed
  by a direct re-run from the source store) plus `verify-deploy.sh --only-gate 3,4` — gate 3 is
  doc-lint (`check-extension-docs.sh --quiet`) and gate 4 is task-reference lint
  (`check-task-references.sh --quiet`), confirmed live against the current gate registry in
  `verify-deploy.sh` (gate numbering 3/4 matches the dispatch's assumption; not stale). A redeploy
  via `deploy-headless.sh` is required before `verify-touched.sh`'s own gate run would see the
  new prose, since that script resolves `run-all.sh` from the deployed `.claude/` mirror in
  preference to the source store.

## Context & Scope

This record (`slice_size_signoff_at_proposal_prompt`) is the explicitly named successor that
inherits "The user approves it" obligation of
`specs/decisions/slice-command-one-path-to-review.md`'s "The size bar" section, after that
section's own dated amendment withdrew the declared `slice_bar` object and the 75th-percentile
measurement from the build. What remains to satisfy the obligation (E5: the user must approve
the bar) is an interactive sign-off folded directly into the existing STEP 4 proposal prompt,
rather than a separate prompt asked before any slice table exists.

The task's own file_scope is confined to `commands/slice.md`; `context/standards/repo-level-
declarations.md` is explicitly out of scope, matching the amendment note's statement that the
declaration document "leaves the successor set with this change."

## Findings

### Codebase Patterns

- `commands/slice.md` STEP 3 ("The bar line (printed, no question)", lines 185-197 as read) prints
  exactly one line: `bar        1,500 added lines / 30 files   default, unmeasured`, with an
  explanatory sentence that the series schema also accepts `declared` and `measured` sources "for
  a future successor that populates them; this command never produces either." That explanatory
  sentence does not need to change — it already states, correctly, that the shipped command never
  produces `declared` or `measured`. Only the printed label itself (`default, unmeasured` →
  `default`) and the printed example line change.
- STEP 4 ("Prompt 2 — the proposal") already runs `check` against the candidate document before
  printing the table, already handles `revise` by re-drafting the candidate document and
  returning to the top of STEP 4, and already states "The bar, if replaced here, is recorded as
  `chosen at prompt` in the series document once written." The new `adjust bar` option is a
  structurally identical loop: ask free text for the new lines/files pair, substitute it into the
  candidate document's `bar` object (`lines`, `files`, `source: "chosen at prompt"`), re-run
  `check`, and return to the top of STEP 4 — exactly as `revise` already does, but entered through
  a dedicated, more discoverable option rather than free text under `revise`.
- `scripts/slice-series.sh`'s own header comment (line 54) already documents `bar.source` as one
  of `"declared" | "measured" | "default" | "chosen at prompt"` — this value is written by the
  command layer only; `ss_check_bar()` (lines 330-390) reads only `.bar.lines` and `.bar.files`
  from the document and never inspects or validates `.bar.source`. This confirms the script layer
  needs zero changes: it is already source-agnostic.
- `grep -rn "slice_bar"` over the whole source store and `.claude-extensions.json` returns
  nothing — the object was never built, consistent with the amendment's "are not to be
  implemented."
- `scripts/tests/test-slice-series.sh` contains no case that enumerates or asserts against
  `bar.source` values at all (only `grep -n "chosen at prompt"` over the suite returns nothing);
  every fixture document (`base_doc`, etc.) hardcodes `"source": "default"` purely as
  inert fixture data the script never reads. This means the ruling's "territorially confined to
  `commands/slice.md` and its suite" phrasing does not, on inspection, require any new suite case
  for this specific change — the suite currently has no mechanism that tests command-file prose
  at all (no doc-lint-equivalent assertion inside the shell suite), and the bar-source value is
  not script-validated. Re-running the full suite live (`bash
  scripts/tests/test-slice-series.sh`) confirms a clean baseline: `Results: 45 passed, 0 failed`.
  This is a decision point for the plan phase, not a gap this report resolves: whether to add a
  no-op documentation-only suite line, or leave the suite untouched since it has no behavior to
  cover for a prose-only command change.
- `verify-deploy.sh` gate numbering, confirmed live rather than trusted from the dispatch: gate 3
  is `check-extension-docs.sh --quiet` (doc-lint; SKIPs outside the source store), and gate 4 is
  `check-task-references.sh --quiet` (task-reference lint; runs unconditionally, repo-appropriate
  by construction). Both numbers match the dispatch's assumption — no renumbering has occurred.
- `verify-touched.sh` resolves `run-all.sh` from the deployed `.claude/` mirror in preference to
  the source store (per its own documented behavior, confirmed by the comment at line 182 of
  `verify-touched.sh`), so a pre-redeploy gate run through that path would silently test stale
  code. Running `scripts/tests/test-slice-series.sh` directly against the source store (as done
  above) is unaffected by this, since it does not route through `verify-touched.sh`'s mirror
  resolution at all.
- `check-extension-docs.sh` contains no structural lint for `AskUserQuestion` JSON blocks (no
  `grep` match for `AskUserQuestion`/`options[]`/`multiSelect` inside the doc-lint script), so the
  new fourth option is not subject to any schema-shaped doc-lint check beyond whatever generic
  prose checks (heading structure, dead links, etc.) doc-lint already runs project-wide.

### External Resources

Not applicable — this is a self-contained, in-repo prose change with no external dependency,
library, or API surface.

## Recommendations

1. **STEP 3** — change the printed example and its label from:
   ```
   bar        1,500 added lines / 30 files   default, unmeasured
   ```
   to:
   ```
   bar        1,500 added lines / 30 files   default
   ```
   Leave the step's own narrative sentence ("this command never produces either") unchanged — it
   remains accurate. STEP 3 remains a print, not a question; no `AskUserQuestion` is added there.

2. **STEP 4** — insert `adjust bar` between `approve` and `revise` in the `AskUserQuestion`
   options array:
   ```json
   {
     "question": "Approve this proposal?",
     "header": "Confirm Slices",
     "multiSelect": false,
     "options": [
       {"label": "approve", "description": "Write the series file and build every slice that can be built"},
       {"label": "adjust bar", "description": "Set a different lines/files bar and redraw the table"},
       {"label": "revise", "description": "Say what to change (regrouping, dependencies, over_bar_reason)"},
       {"label": "cancel", "description": "Abort. Nothing is written."}
     ]
   }
   ```
   Add a **Response handling** bullet for `"adjust bar"`, placed between the existing `"approve"`
   and `"revise"` bullets: ask for the new lines/files pair as free text, substitute it into the
   candidate document's `bar` object (recording `source: "chosen at prompt"`, identical to how a
   bar replaced through `revise` is already recorded), re-run `check` against the candidate
   document, and return to the top of STEP 4. This is a more discoverable route to the same
   recorded outcome `revise` already produces — not a new schema value, and not a new script
   behavior (the script already accepts any `bar.lines`/`bar.files` pair and never validates
   `bar.source`).

3. **Leave `revise`'s own free-text example list as-is** (it already lists `"bar 1,500 / 30"` as
   one illustrative edit `revise` accepts). The two routes are not mutually exclusive: `revise`
   remains free text that can still change the bar in the same turn as other edits (e.g. "split c
   by directory, bar 2,000 / 40"), while `adjust bar` is the single-purpose, more discoverable
   path when the bar is the only thing being changed. This matches the ruling's framing precisely
   ("a more discoverable route to the same recorded outcome, not a new schema value") and avoids
   narrowing what `revise` already does.

4. **No script or suite change is required.** `scripts/slice-series.sh` and
   `scripts/tests/test-slice-series.sh` need no edits: the bar-source value is command-layer-only
   and already unvalidated by the script. The plan phase should explicitly decide (and state,
   rather than leave implicit) whether to leave the suite untouched or add a documentation-only
   note — there is no script behavior for a new suite case to exercise.

5. **Verification sequencing**: run `scripts/tests/test-slice-series.sh` directly from the source
   store first (already confirmed green, 45/0, as a pre-change baseline), make the
   `commands/slice.md` edit, redeploy via `deploy-headless.sh` using the bounded-wait idiom
   (`timeout 540`, Bash tool timeout 600000), then run `verify-deploy.sh --only-gate 3,4` against
   the deployed tree — not before the redeploy, since gate 3/4 inspect the deployed
   `commands/slice.md`, not the source-store copy directly (gate 3 runs
   `check-extension-docs.sh` against `$TARGET`, and gate 4 likewise against `$TARGET`, both of
   which are the deploy consumer path when invoked post-redeploy). Running these two gates against
   a stale deploy tree before redeploying would test the pre-change prose, not the edit.

## Decisions

- No `slice_bar` object and no percentile measurement are to be implemented by this record's
  successor; this report's own `grep` confirms neither currently exists anywhere in the source
  store or `.claude-extensions.json`, consistent with the ruling's amendment.
- `context/standards/repo-level-declarations.md` is confirmed out of scope: it is untouched by
  this change, and nothing discovered here creates a reason to touch it.
- The script layer (`scripts/slice-series.sh`) and its suite (`scripts/tests/test-slice-series.sh`)
  need no code change: `bar.source` is a command-layer-only, unvalidated field already compatible
  with `"chosen at prompt"` via the existing `revise` path, so `adjust bar` is additive prose only.

## Risks & Mitigations

- **Risk**: redeploying before gates 3/4 run would make those gates test stale prose, giving a
  false pass or false fail unrelated to the actual edit. **Mitigation**: sequence the redeploy
  before the gate run, as stated in Recommendation 5, and do not rely on `verify-touched.sh`'s
  own `run-all.sh` resolution (which prefers the deployed mirror) as a substitute for an explicit
  redeploy step.
- **Risk**: a future reader of STEP 4 could read `adjust bar` and `revise`'s bar-related free-text
  example as two competing, inconsistent mechanisms. **Mitigation**: Recommendation 3 states
  explicitly that both routes record the identical `"chosen at prompt"` outcome, so the plan
  phase should preserve that explicit non-conflict framing in the shipped prose rather than
  silently dropping the bar example from `revise`'s free-text list (which would read as narrowing
  `revise`'s scope, something the ruling's own amendment does not ask for).

## Context Extension Recommendations

None — this is a self-contained command-file change with no missing context-documentation gap
uncovered by this research. (Task type `meta`.)

## Appendix

Search queries / commands used:
- `jq -r '.extensions.core.source_dir' .claude-extensions.json`
- `grep -n "size bar\|Where the number comes\|slice_bar\|percentile\|Amended by\|Discharged by" specs/decisions/slice-command-one-path-to-review.md`
- Full read of `agent-system/extensions/core/commands/slice.md` and
  `specs/decisions/slice-command-one-path-to-review.md`
- `grep -n "bar\|declared\|measured\|chosen at prompt\|default" scripts/slice-series.sh`
- `grep -n "slice_bar\|repo-level-declarations" -r .` (core extension)
- `grep -n "bar\|source" scripts/tests/test-slice-series.sh`
- `bash scripts/tests/test-slice-series.sh` (live run; 45 passed, 0 failed)
- `grep -n "only-gate\|gate_name\|^gate" .claude/scripts/verify-deploy.sh` and inspection of
  `gate3_run`/`gate4_run` bodies in the source-store copy
- `grep -n "unmeasured\|adjust bar\|chosen at prompt"` over the core extension
- `grep -n "AskUserQuestion\|options\[\]\|multiSelect" scripts/check-extension-docs.sh` (no match)
