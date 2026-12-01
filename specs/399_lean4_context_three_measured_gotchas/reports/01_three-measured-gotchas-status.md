# Research Report: Task #399

**Task**: 399 - Record three measured lean4 gotchas: IO-forced timing harnesses, docstring/set_option order, and shadowed decide
**Started**: 2026-12-01T08:10:00Z
**Completed**: 2026-12-01T08:25:00Z
**Effort**: small (verification-heavy, near-zero remaining write surface)
**Dependencies**: 398 (ordering constraint on `index-entries.json`; confirmed archived/complete)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/lean/context/project/lean4/**`, `index-entries.json`, `README.md`, `tools/mcp-tools-guide.md`, `tools/blocked-mcp-tools.md`
- Git history: `git log`/`git show` on `index-entries.json`, the dispatch's cited commit `f49576632`, and the later reconciliation commit `9a43026d2`
- `.opencode/extensions/lean/settings-fragment.json` (live MCP tool roster) for the mcp-tools-guide.md staleness check
- `bash .claude/scripts/check-extension-docs.sh lean` (extension-doc consistency validator)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All three gotchas this task was created to record are **already fully landed** in the source
  store, from the exact issue-log entries the task description cites: GOTCHA 1 in a new file
  `patterns/measurement-harness-strictness.md` (siting option (c)), GOTCHA 2 in
  `domain/lean4-syntax.md`'s new "Common Pitfalls" section, GOTCHA 3 in
  `patterns/tactic-patterns.md`'s `decide` entry. This confirms the dispatch's own
  2026-10-13-appended note.
- The "what remains genuinely undone" the appended note flagged — the `index-entries.json` leg
  not updated, and a stale README `line_count` — is **also already done**, by a later, unrelated
  commit (`9a43026d2`, 2026-10-16, "orchestrate conclusion: channel (a) direct fixes"), which
  landed the `line_count` correction for `lean4-syntax.md`, `tactic-patterns.md`,
  `dependency-tracing.md`, the new `measurement-harness-strictness.md` entry, and `README.md` in
  one pass. Every figure the dispatch's note cited as stale is now current, and
  `check-extension-docs.sh lean` passes clean today.
- The **one item still genuinely open** is the GOTCHA 1 side-note: `mcp-tools-guide.md` remains
  silent on `lean_profile_proof` and `lean_run_code` (and, measured further in this pass, on most
  of the lean-lsp MCP server's other tools too — see Findings). No one-line pointer was added
  alongside GOTCHA 1, and no explicit follow-up task exists for the broader reconciliation.
- **Recommendation**: a plan for this task should be scoped to exactly that one remaining
  decision — add a short pointer in `measurement-harness-strictness.md` recommending
  `lean_profile_proof` for proof-cost questions over a hand-rolled harness, and record the
  broader `mcp-tools-guide.md` reconciliation as an explicit follow-up task (not absorbed here).
  Everything else this task was opened to do is complete and needs no further edit.

## Context & Scope

This task's dispatch carries a description written 2026-10-13 (with a same-day appended
addendum already noting the three gotchas were landed by commit `f49576632`) but the task's
`## Recorded Starting Position` age is 48 days relative to the dispatch's own earlier line, and
the actual elapsed time to this run is roughly seven weeks. Per the dispatch's own instruction
("Re-verify before planning" / "Re-verify exactly as that paragraph already instructs rather
than trusting it"), this research pass re-derived every factual claim in the description against
the live source-store tree and git history rather than trusting either the original premise or
the appended note. Scope was bounded to: (1) confirming whether the three gotchas and the
index-reconciliation are actually present today, (2) checking the one explicitly-undecided item
(the `mcp-tools-guide.md` pointer-or-follow-up decision for GOTCHA 1), and (3) running the
extension's own consistency validator rather than hand-verifying every `index-entries.json` field.

## Findings

### Codebase Patterns

**All three gotchas are present, correctly sited, and match the "WHAT IS OWED" checklist:**

- GOTCHA 1 — `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md`
  (50 lines, new file, siting option (c)). States the mechanism (a pure `let` is not a forcing
  point; nothing ties the measured interval to the interval the work actually happens in) and the
  fix (force the value through an `IO` action before the second clock read), with before/after
  Lean snippets. Registered in `context/project/lean4/README.md`'s Key Files list.
- GOTCHA 2 — `domain/lean4-syntax.md`'s `## Common Pitfalls` -> `### set_option ... in Must
  Precede Any Docstring`. Preserves the exact parse-error text verbatim
  (`unexpected token set_option; expected lemma`), states the required ordering, and separately
  calls out Mathlib's `maxHeartbeats` style linter's explanatory-comment requirement. Keeps the
  "chained `set_option ... in` lines are otherwise unproblematic" clause the dispatch asked to
  preserve.
- GOTCHA 3 — `patterns/tactic-patterns.md`'s `decide` entry, "Pitfall — a local `decide`
  definition shadows `Decidable.decide` as a term." States the general rule exactly as required:
  an exported core name can be shadowed by a same-named local definition, and `_root_.foo` does
  not recover an exported name because its real home is its defining namespace (no
  `_root_.decide` escape exists). The concrete `FormalSystem` illustration from the source
  investigation was dropped entirely rather than kept as a labeled example — a reasonable call
  given this file ships to repositories with no `FormalSystem` namespace, but worth noting as a
  deliberate deviation from the dispatch's literal "keep the concrete example" instruction (the
  general rule itself, which is what actually travels across repositories, is intact and
  correctly stated).

**Siting matches the recommended split exactly**: (a) for GOTCHAS 2/3 into `lean4-syntax.md` /
`tactic-patterns.md`, (c) for GOTCHA 1 into a new measurement-specific file. The rejected options
((b) forcing GOTCHA 1 into `operations/long-builds.md`, (d) one combined file) were not written
up anywhere as explicitly rejected-with-reasons, but since the committed outcome already matches
the dispatch's own stated preference ("the one the natures suggest"), there is no live siting
decision left to re-litigate.

**`index-entries.json` is fully reconciled, not merely "probably fine"**:

| File | Recorded `line_count` | Actual (`wc -l`) |
|---|---|---|
| `domain/lean4-syntax.md` | 153 | 153 |
| `patterns/tactic-patterns.md` | 159 | 159 |
| `patterns/measurement-harness-strictness.md` | 50 | 50 |
| `README.md` | 33 | 33 |

This reconciliation happened in commit `9a43026d2` ("orchestrate conclusion: channel (a) direct
fixes", 2026-10-16), three days after the dispatch's appended note was written — a different,
unrelated dispatch's housekeeping pass happened to close this exact gap before this task's own
dispatch ran. `README.md` has since grown further (two more Key Files bullets landed in later,
unrelated commits) and its `index-entries.json` `line_count` tracks that growth correctly (33,
matching the file's current actual length) — i.e. the reconciliation did not go stale again.
Running `bash .claude/scripts/check-extension-docs.sh lean` (the extension's own canonical
consistency check, which validates `line_count`, `load_when` key legality, and routing-target
deployment in one pass) confirms: `lean PASS`, with the two advisory items the tool reports being
unrelated core-deploy-drift items (an observer script and a hook script not yet deployed),
not anything in the lean extension's own content.

### External Resources

- The live lean-lsp MCP tool roster (from `.opencode/extensions/lean/settings-fragment.json`,
  mirrored by the lean extension's own settings fragment) carries 19 distinct tools:
  `lean_build`, `lean_code_actions`, `lean_completions`, `lean_declaration_file`,
  `lean_diagnostic_messages`, `lean_file_outline`, `lean_get_widgets`, `lean_get_widget_source`,
  `lean_goal`, `lean_hammer_premise`, `lean_hover_info`, `lean_leanfinder`, `lean_leansearch`,
  `lean_local_search`, `lean_loogle`, `lean_multi_attempt`, `lean_profile_proof`, `lean_run_code`,
  `lean_state_search`, `lean_term_goal`, `lean_verify`.
- `mcp-tools-guide.md` (207 lines) gives a full subsection only to `lean_goal`,
  `lean_hover_info`, `lean_completions`, `lean_multi_attempt`, `lean_local_search`,
  `lean_minimal_hypotheses` (not in the live roster above — possibly renamed/retired; out of
  scope to resolve here), and `lean_build`, plus a "Search Tools" section. Neither
  `lean_profile_proof` nor `lean_run_code` appears anywhere in the file — the dispatch's claim
  is confirmed, and the gap is wider than just those two tools: roughly half the live roster has
  no documented entry at all. `blocked-mcp-tools.md` does not list either tool, so the omission
  is staleness, not a deliberate safety exclusion.

## Decisions

- **No re-opening of the siting question.** The already-landed split (syntax/elaboration
  gotchas into `lean4-syntax.md`/`tactic-patterns.md`; the measurement gotcha into a new,
  dedicated file) matches the dispatch's own stated preference, is correctly registered in
  `README.md`, and is correctly indexed. Nothing here warrants rewriting or re-siting.
- **No action on `index-entries.json`.** Confirmed consistent for every file this task's
  description names, via both manual `wc -l` comparison and the extension's own validator.
  Re-running a reconciliation pass here would be a no-op.
- **The `mcp-tools-guide.md` disposition is the one decision this task still owes**, per the
  "WHAT IS OWED" list's explicit "either ... or ... explicitly" framing. This report recommends
  **both halves**, not an either/or: a one-line pointer (cheap, directly tied to GOTCHA 1, and
  prevents a future agent from reaching for a hand-rolled IO timing harness when a purpose-built
  MCP tool already exists for proof-cost measurement) **and** an explicit follow-up task for the
  full reconciliation (the roughly-half-undocumented live tool roster is a materially larger job
  than this task's own scope, exactly as the dispatch's "NOT IN SCOPE" section already says).

## Recommendations

- Add one short note to `measurement-harness-strictness.md` (e.g. a closing line under "The
  General Rule" or a new short "See Also" line): something to the effect of "For per-theorem
  proof-cost questions, prefer the lean-lsp MCP server's `lean_profile_proof` tool over a
  hand-rolled IO timing harness — it profiles tactic cost directly and avoids this pitfall
  entirely." This is a small, low-risk addition that directly serves the file's own stated
  purpose (stopping a future agent from re-paying GOTCHA 1's cost) and requires no new
  `index-entries.json` entry (the file's `line_count` will need a one-line bump).
- Record, as an explicit follow-up task (separate from this one, `task_type: meta`,
  `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md` as edit target):
  reconcile `mcp-tools-guide.md` against the live 19-tool lean-lsp roster. Roughly half the live
  tools (`lean_code_actions`, `lean_declaration_file`, `lean_diagnostic_messages`,
  `lean_file_outline`, `lean_get_widgets`, `lean_get_widget_source`, `lean_hammer_premise`,
  `lean_leanfinder`, `lean_leansearch`, `lean_loogle`, `lean_profile_proof`, `lean_run_code`,
  `lean_state_search`, `lean_term_goal`, `lean_verify`) have no documented entry; two of those
  (`lean_diagnostic_messages`, `lean_file_outline`) are already separately flagged as blocked in
  `blocked-mcp-tools.md`, so the real undocumented-and-usable count is smaller than the raw list
  but still substantial. This is explicitly out of scope for the present task and should not be
  absorbed into it.
- A plan for this task, if one is written, should be scoped to exactly the two bullets above —
  there is no other outstanding write surface. If the planner judges the one-line pointer small
  enough to not warrant a full plan/implement cycle of its own, folding it into whatever task
  eventually does the broader `mcp-tools-guide.md` reconciliation (as its one already-known
  concrete finding) is also a reasonable disposition; this report does not mandate a specific
  task-shape, only that the content lands somewhere and is not silently dropped.

## Risks & Mitigations

- **Risk**: a plan phase re-derives the "three gotchas are missing" premise from the dispatch's
  original (pre-addendum) description text rather than from this report, and proposes re-writing
  content that already exists correctly. **Mitigation**: this report's Findings section states
  the current, re-verified state plainly; a plan consuming this report should cite it rather than
  the raw task description for the current-state claims.
- **Risk**: the recommended one-line `lean_profile_proof` pointer is written without checking
  what `lean_profile_proof` actually measures (this report did not invoke the tool itself, only
  confirmed its name is in the live roster and absent from the guide). **Mitigation**: an
  implementation step adding that pointer should phrase it conservatively ("prefer ... for
  per-theorem tactic profiling", matching the dispatch's own suggested wording) rather than
  asserting specifics about the tool's output shape that have not been verified here.
- **Risk**: a future reconciliation of `mcp-tools-guide.md` treats `lean_minimal_hypotheses`
  (documented today but absent from the live roster checked in this pass) as something to leave
  alone without checking why it is undocumented-elsewhere-but-present-here. **Mitigation**: flag
  this discrepancy explicitly to whoever picks up the follow-up task (noted above) rather than
  letting it go unmentioned.

## Context Extension Recommendations

- **Topic**: Lean MCP tool-guide staleness tracking.
- **Gap**: there is no standing mechanism (lint, periodic check, or even a tracked task) that
  detects when `mcp-tools-guide.md` drifts behind the live lean-lsp MCP tool roster declared in
  the settings fragments. This report found the drift by manual comparison; nothing would have
  surfaced it otherwise.
- **Recommendation**: out of scope to build here (this task's own "NOT IN SCOPE" section already
  excludes new scripts/hooks/linters), but worth naming for whoever takes the follow-up task: a
  simple diff between `mcp-tools-guide.md`'s documented tool names and the settings-fragment
  tool list would catch this class of drift mechanically in the future.

## Appendix

### Search queries used

- `grep -rn "monoMsNow\|monoNanosNow\|elapsed" agent-system/extensions/lean` — re-verify the
  dispatch's original "no timing primitive" premise (now false, as the appended note already
  anticipated: the new file contains `IO.monoMsNow`).
- `grep -n "set_option\|maxHeartbeats\|decide" .../domain/lean4-syntax.md` — re-verify GOTCHA 2/3
  presence.
- `git log --oneline -- agent-system/extensions/lean/index-entries.json` and `git show
  9a43026d2` — located the commit that performed the index reconciliation the dispatch's
  appended note said was still outstanding.
- `python3 -I` one-liners reading `index-entries.json` directly, cross-checked against `wc -l`
  on each named file.
- `bash .claude/scripts/check-extension-docs.sh lean` — authoritative consistency check in place
  of hand-verifying every `load_when`/`line_count` field.
- `grep -n "mcp__lean-lsp__" .opencode/extensions/lean/settings-fragment.json
  agent-system/extensions/lean/settings-fragment.json` — live MCP tool roster for the staleness
  check.
- `grep -n "lean_profile_proof\|lean_run_code" .../tools/mcp-tools-guide.md
  .../tools/blocked-mcp-tools.md` — confirmed the gap is staleness, not deliberate exclusion.

### References

- `agent-system/extensions/lean/context/project/lean4/patterns/measurement-harness-strictness.md`
- `agent-system/extensions/lean/context/project/lean4/domain/lean4-syntax.md`
- `agent-system/extensions/lean/context/project/lean4/patterns/tactic-patterns.md`
- `agent-system/extensions/lean/context/project/lean4/README.md`
- `agent-system/extensions/lean/context/project/lean4/tools/mcp-tools-guide.md`
- `agent-system/extensions/lean/index-entries.json`
- Commits: `f49576632` (the original three-gotcha landing), `9a43026d2` (the index-reconciliation
  this task's dispatch had flagged as outstanding)
