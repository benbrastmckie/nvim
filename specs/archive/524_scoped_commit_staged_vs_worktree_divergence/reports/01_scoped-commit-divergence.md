# Research Report: Task #524

**Task**: 524 - Rule on a staged-vs-working-tree divergence signal for a pathspec commit, and name the partial-stage trap in the staging-scope standard
**Started**: 2026-12-03T01:31:00Z
**Completed**: 2026-12-03T01:31:00Z
**Effort**: medium
**Dependencies**: 461, 484, 501, 717 (all open, file-territory sequencing on the same two-script/one-doc scope)
**Sources/Inputs**: direct read of `agent-system/extensions/core/scripts/git-commit-scoped.sh` (1495 lines), `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` (2713 lines), `agent-system/extensions/core/context/standards/git-staging-scope.md` (1361 lines) at the live source store, all re-derived at research time (2026-12-02), not copied from the task description
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's technical claims are independently re-confirmed against the live script and
  standard: V8's pre-commit intent snapshot (script comment block, now at lines ~185-227) is a
  `git hash-object` of **working-tree** content, never the index; V7 (lines ~152-179) verifies
  only index *presence*, not content equality with what was staged; the "git re-reads the
  working tree at commit time" semantics note is now at lines ~344-353 (moved from the
  description's claimed ~259-270, as the description itself warned it would); and
  `git-staging-scope.md`'s "Concurrency Qualifier" section (now at line 286, not 223-258) states
  the file-granularity limitation but never names `git apply --cached` / sub-file partial
  staging anywhere in the document — confirmed by a repo-wide grep returning zero hits.
- **A finding beyond what the task description states, material to the ruling**: the hazard is
  not confined to a *hand-run* `git commit -- <pathspec>` that bypasses
  `git-commit-scoped.sh`. The script's own commit path (line ~1219) runs
  `git add "${add_pathspecs[@]}"` **unconditionally and unconditionally re-stages the full
  current working-tree content of every named path** immediately before its own commit. This
  means (a) going through the script already erases any caller's prior `git apply --cached`
  partial stage before commit — the script's own flow cannot preserve a sub-file partial stage
  either, so a caller who routes through the script gets the *same* working-tree-wins outcome as
  the hand-run incident, just reached by overwrite rather than by commit-time re-read; and (b)
  for a file with a concurrent sibling's uncommitted edits already sitting in the *working tree*
  (not previously staged for this call at all), the script's own `git add` on that pathspec would
  sweep the sibling's lines into the commit exactly as the hand-run incident did — this is the
  *same* file-granularity problem `git-staging-scope.md`'s existing Concurrency Qualifier section
  already names and remedies via the V5 contended-path lease / working-tree isolation, not a new
  one. The practical conclusion: a pre-commit divergence check (options 1/3) only has a chance of
  preventing the *exact* incident shape when inserted **before** the script's own `git add` call,
  as an advisory that a prior partial stage is about to be clobbered — it cannot make sub-file
  partial staging actually work, because git's add/commit granularity is the file regardless of
  which code path drives it.
- Exit codes 0-9 are already fully allocated in the script's own documented contract (one gate
  each for V3/V5/V6/V8/V9/V10/V13-full/V13-partial plus the baseline 0/1). A new REFUSE-posture
  gate (the stronger half of option 1, or option 3's narrower detector) would need a new exit
  code 10, consistent with the script's existing per-gate exit-code allocation pattern; a
  WARN-only posture needs no new exit code (follows the V7-tolerance precedent of a stderr NOTE
  with no code change).
- The test suite's own naming convention (`V{n}` for a gate, `X{n}` for a false-positive dimension
  pin against one specific gate — e.g. X1-X8 pin V8) gives a ready-made slot for either option:
  a new `V14` (or next free number) gate plus its own `Y{n}`-or-similar false-positive series, the
  precedent being X2 (staged deletion), X3 (rename), X5 (gitignored sweep-up) as the shapes a
  content-divergence check must NOT flag.
- No recommendation is made on which of the three options should win — the dispatch explicitly
  frames this as a question for the planner, not a prescription — but the finding above (that the
  script's own flow already defeats sub-file partial staging by unconditional re-add, independent
  of the incident's hand-run bypass) is new evidence the planner did not have from the task
  description alone and should weigh directly against option 1's refusal variant: refusing a
  pattern that the script already structurally cannot honor either way is a documentation
  decision wearing code's clothing, which is some evidence toward option 2 or 3 over the stronger
  half of option 1.

## Context & Scope

This is a `meta` task whose edit target is the source store
(`agent-system/extensions/core/**`), per the description's own instruction — never the deployed
`.claude/**` mirror. The research scope was to independently re-verify the description's claims
(line numbers, quoted strings, the V8/V7 mechanism, the standard's documentation gap) against
the live files, and to surface anything the description's own re-derivation might have missed,
without pre-judging which of options (1)/(2)/(3) the plan should choose.

## Findings

### Codebase Patterns

- `git-commit-scoped.sh`'s header comment block is itself the authoritative design record for
  every gate (`V1`-`V13`), each with a dedicated exit code and a paragraph describing the shape
  it catches, the shape it does NOT catch, and (for V8 specifically) a documented history of a
  since-corrected motivating incident. This is the established place to add a new gate's design
  rationale — not a separate standards file — if the plan selects option (1) or (3).
- V8 (lines ~185-227, implementation at the pre-commit snapshot block ~1096-1193 and the
  post-commit check ~1393-1443) is confirmed, by direct read, to use `git hash-object -- "$v8_f"`
  of the **working-tree** file at pre-commit-snapshot time (or an explicit "absent" sentinel for
  a staged deletion), compared post-commit against what actually landed in `HEAD`. It structurally
  cannot see an index-vs-working-tree divergence because it never reads the index at all — exactly
  as the task description states, and now independently confirmed against the current line
  numbers (moved from the description's own~164-207/780-828 to ~185-227/1096-1193+1393-1443).
- V7 (lines ~152-179) verifies, per positive pathspec, that the path is present in `git ls-files`
  and shows no residual unstaged `git diff` against the working tree *immediately after `git
  add` runs*. At that moment staged and working-tree content are definitionally equal (git add
  just ran), so V7's check is a presence/freshness check, not a content-divergence check against
  some PRIOR state of the index — it cannot and does not detect that the index held something
  different a moment earlier (e.g., from a prior `git apply --cached`), because by the time V7
  runs, the script's own `git add` has already overwritten that prior state.
- The "git semantics discovered empirically while diagnosing V8" note (now lines ~344-353) states
  plainly: `git commit -- <pathspec>` re-reads the working tree fresh for each named path at
  commit time, regardless of what was most recently staged. This is the root cause the
  description cites, confirmed verbatim in substance (wording differs trivially from a literal
  quote but the claim is identical).
- **New finding**: the unconditional `git add "${add_pathspecs[@]}"` call (line ~1219) is the
  script's *own* mechanism for ensuring the committed content matches intent for every
  self-staged case — it re-adds the full current working-tree content for every named path
  immediately before commit, every time, with no code path that preserves a pre-existing partial
  index state for a positive pathspec. Practical corollary: the specific "stage a sub-file hunk,
  then have something else commit the whole file" shape can occur IN FULL even when the caller
  correctly uses `git-commit-scoped.sh`, provided the "something else" swept in is simply the
  current working-tree content of that file (from a concurrent sibling's uncommitted edit, or
  from the caller's own further edits after their `git apply --cached`) — the script's add
  reproduces exactly the git semantics the incident hit, it does not insulate the caller from
  them. This matters for ruling on option 1/3: inserting a pre-commit divergence check *after*
  the script's own `git add` (i.e., where V7/V8 currently sit) cannot observe the hazard at all,
  since by then the index already equals the working tree by construction. The check, if added,
  must run against the **pre-existing index state, before the script's own `git add` call**
  (i.e., in the same window V8's pre-commit snapshot already occupies, or earlier) to have any
  chance of detecting that the caller pre-staged something narrower than what the script's own
  add is about to commit.
- Exit codes 0-9 are each already assigned to one documented gate/decision (0 commit created, 1
  nothing-to-commit, 2 V3, 3 V5, 4 V6, 5 V8, 6 V9, 7 V10, 8 V13-full-drop, 9 V13-partial-drop).
  A new REFUSE gate needs exit code 10; a WARN-only gate needs none (stderr NOTE only, as V7's
  tolerated-nonzero-add-exit case already does at line ~1274).
- The test suite (`test-git-commit-scoped.sh`) uses `V{n}` fixtures for each gate and a dedicated
  `X{n}` series (X1-X8, lines ~568-800+) specifically to pin the **false-positive dimensions** of
  V8 — i.e., shapes that must NOT be flagged (a correctly-staged deletion, a directory-move
  rename's vacated source half, a directory pathspec with ephemeral excludes present, a newly
  created ignore-matched file swept up implicitly, the benign nothing-to-commit no-op, V6's
  exit 4 being unaffected, an inverted-predicate tautology probe). Any new divergence gate
  (option 1 or 3) will need an equivalent false-positive series, with the most obvious candidate
  false-positive being exactly what option (1)'s own text flags: **a file edited further after
  it was staged** — i.e. the ordinary non-malicious case where the working tree legitimately
  diverges from a prior `git add` for reasons having nothing to do with a partial-stage attempt
  (the caller simply kept editing). Confirming whether that case is a real population in this
  pipeline (as option 1's text asks) was not resolvable by static code reading alone — it is a
  question about caller *behavior* over time, not about the script's structure — and remains open
  for the plan to decide how to investigate (e.g. via `specs/events.jsonl`/git log inspection of
  historical add-then-edit-then-commit sequences, or by treating it as unknowable and picking the
  WARN posture or option 3's narrower subset-only detection specifically to sidestep this
  population question, since option 3's predicate — index is a STRICT SUBSET of working-tree
  changes — is, by construction, false for the ordinary edited-after-staging case whenever the
  further edit is itself additive beyond the staged hunk rather than a pure superset of it. Note
  the asymmetry is not perfect: an edited-after-staging change that happens to be a pure
  superset of what was staged is indistinguishable from the partial-stage signature under option
  3's own subset predicate, so "sidesteps this population question" is a reduction in false-positive
  surface, not an elimination of it).
- `context/standards/git-staging-scope.md`'s "Concurrency Qualifier: Targeted Staging Is
  Necessary But Not Sufficient" section (now at line 286, body through ~310) is confirmed to state
  "Path granularity is the file — an explicit-path `git add` cannot subdivide a file by author" —
  verbatim match to the description's quote — and routes to the two sanctioned remedies (the V5
  contended-path lease and per-dispatch working-tree isolation) without ever naming
  `git apply --cached` or any sub-file staging attempt. A repository-wide grep for `apply.*cached`
  across `agent-system/extensions/core/` returns zero hits anywhere in scripts, context, or
  tests — the trap is genuinely undocumented, not merely under-emphasized.

### External Resources

Not applicable — this task is pure internal source-store documentation/code analysis; no
external library or API is involved. No web search was performed.

## Recommendations

- The plan should state explicitly, per the task description's own documentation obligation,
  which authority each existing gate consults (V7: index presence immediately post-add; V8:
  working-tree snapshot pre-add vs. HEAD post-commit) and why a new divergence check (if added)
  must be sequenced BEFORE the script's own `git add` call to observe anything at all — this
  placement constraint is new information from this report, not present in the task description,
  and should be stated as a concrete implementation constraint if option (1) or (3) is chosen.
- Whichever option wins, the git-staging-scope.md documentation obligation is independent and
  unconditional per the task description — the plan should treat naming the partial-stage trap in
  the Concurrency Qualifier section as mandatory regardless of the code-change ruling, since it is
  zero-cost relative to the code question and closes a real, currently-zero-hits documentation gap.
- If option (1)'s refusal variant is chosen, the plan should decide the edited-after-staging
  false-positive population question explicitly (with evidence, not assumption) before picking
  REFUSE over WARN, per the task description's own instruction — this report could not resolve
  that population question from static code alone (see Findings, X-series paragraph above; **this
  recommendation's own soundness was checked live**: a `git log` or `events.jsonl` scan for
  historical add-then-further-edit-then-commit sequences was not run in this research pass, so
  the recommendation to decide this with evidence is stated as a planning step for the plan phase,
  not independently validated here).
- Recommend the new gate (if any) reuse the existing `V{n}`/exit-code-10 and `X{n}`-successor
  test-naming conventions rather than inventing a parallel scheme, for consistency with the
  thirteen existing gates and their false-positive pins.

## Decisions

- No decision was made on options (1)/(2)/(3) — the task description is explicit that this is a
  question to rule on, not a prescription, and this research phase's job was to supply verified
  facts for that ruling, not to make it.
- Decided to report the "script's own `git add` already defeats sub-file partial staging,
  independent of the hand-run bypass" finding as the single most material new fact for the
  planner, since it changes the cost/benefit of option (1)'s refusal variant (refusing a pattern
  the script cannot honor either way leans the ruling toward documentation-first).

## Risks & Mitigations

- **Risk**: a new pre-commit divergence check, if placed anywhere OTHER than before the script's
  own `git add` call, would silently never fire (index already equals working tree by the time
  any later point in the script runs). **Mitigation**: the plan must place it in the same window
  V8's snapshot already occupies (before `git add`, after `filtered_pathspecs` is final) and the
  implementation agent should add a regression test asserting the check actually observes a
  pre-staged subset, not just that it exists in the code.
- **Risk**: a REFUSE posture false-positiving on the ordinary edited-after-staging case could
  block legitimate commits mid-dispatch, a far more disruptive failure mode than V8's own
  fail-safe (warn-and-disable-on-error) posture. **Mitigation**: default to WARN unless the plan
  can show the edited-after-staging case is rare/absent in this pipeline's actual call sites (all
  of which currently call `git add` immediately followed by `git commit --`, per the script's own
  header note at line 4-9, which if accurate for every caller would make the window for an
  intervening edit vanishingly small in-process, though it says nothing about a HAND-RUN
  caller — the exact incident class — which has no such guarantee).
- **Risk**: scope creep into re-fixing V8 itself or re-opening the already-closed V5 lease
  decision. **Mitigation**: the task description's "DO NOT RE-LITIGATE" list is explicit and
  should be carried into the plan verbatim as an exclusion boundary.

## Context Extension Recommendations

- none — this is a meta task whose own deliverable IS the context/standards file in question;
  no separate context-extension gap outside the task's own scope was identified.

## Appendix

- Searches performed: `grep -n` for V8/hash-object/git-semantics markers, V5/V7 gate text,
  exit-code block, `apply --cached` across the source store, test suite `V{n}`/`X{n}` naming
  conventions, `git-staging-scope.md`'s Concurrency Qualifier section.
- Files read in full or by targeted line range: `agent-system/extensions/core/scripts/git-commit-scoped.sh`,
  `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`,
  `agent-system/extensions/core/context/standards/git-staging-scope.md`.
- `.claude-extensions.json` confirms `core`'s `source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/core`, matching the description's stated
  edit target.
