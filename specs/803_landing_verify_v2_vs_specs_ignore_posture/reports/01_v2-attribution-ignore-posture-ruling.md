# Research Report: Task #803

**Task**: 803 - Rule on which surface yields where the default specs-tree-ignore posture meets task-landing-verify.sh's V2 attribution check
**Started**: 2026-12-10T20:10:00Z
**Completed**: 2026-12-10T20:30:00Z
**Effort**: small (two source-store files: one lib, one standards doc)
**Dependencies**: None (task 764 depends on this task, not the reverse)
**Sources/Inputs**: Codebase (scripts/lib/runtime-file-patterns.sh, scripts/init-specs.sh, context/standards/orchestrator-runtime-files.md, scripts/task-landing-verify.sh, scripts/git-commit-scoped.sh, context/standards/git-staging-scope.md), task 764's state.json record and research report, task 803's own state.json record
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Ruling: disposition (c).** The repo-root fresh-repo default is narrowed so a new consumer
  repository no longer gets its whole `specs/` tree ignored automatically; `specs/.gitignore`'s
  already-unconditional 32-member ephemeral-only block becomes the sole default, so durable task
  provenance (state.json, TODO.md, reports, plans, summaries) stays tracked by default while
  genuinely ephemeral runtime files do not.
- (a) and (b) (checker-side exemption/skip) are rejected as the primary disposition: they fix the
  status-write refusal but leave both named non-status costs standing forever for any repository
  that keeps the all-ignored posture, and they would make that discouraged posture permanently
  comfortable — directly undercutting this same standards document's own existing warning that a
  consumer who cares about `specs/` durability should track it instead. (d) is rejected as the
  primary disposition because it accepts a structural dead end for a task class whose work is
  otherwise fully complete, when a cheaper, already-documented, zero-code fix exists.
- **Dependent task 764 is abandoned.** Its design (settled by its own research as
  exemption-declaration, not witness-substitution) is the correct shape *if* disposition (a) had
  been chosen, but (a) was not chosen, and building permanent V2 tolerance for the all-ignored
  case contradicts the posture change this ruling makes.
- **sf1-engine's task 179 (and any consumer already stuck in the all-ignored posture)**: the
  remedy is available today, requires no code change from this task or from 764, and is already
  documented (in reverse-direction form) in `orchestrator-runtime-files.md`: remove the
  repo-root managed `/specs/` ignore line, `git add` the now-trackable durable files (including
  the stuck task's own `specs/{N}_{slug}/` directory and its `state.json`/`TODO.md` entries)
  under a `task {N}:`-prefixed commit subject, and commit. The moment that commit exists, V2's
  existing, unmodified subject-match check passes on its own — no exemption is needed, and none
  is granted.

## Context & Scope

Researched the contradiction as a posture question, not a script-edit question: this task's own
`file_scope` (`scripts/lib/runtime-file-patterns.sh`, `context/standards/orchestrator-runtime-files.md`)
and its explicit prohibition on editing `task-landing-verify.sh` bound the task to deciding which
*side* of the contradiction gives way. Traced the full mechanism from both ends: the checker side
(`task-landing-verify.sh`'s V2 predicate, its precedent in `git-commit-scoped.sh`'s V13
gitignore-skip, and task 764's completed research into fixing V2 directly) and the posture side
(`scripts/lib/runtime-file-patterns.sh`'s three gitignore-block generators and
`context/standards/orchestrator-runtime-files.md`'s "Fresh-Repo Default" section, which documents
the whole-tree-ignore default and its own durability trade-off explicitly).

## Findings

### Codebase Patterns

- **The contradiction, confirmed exactly as described.** `task-landing-verify.sh:248-260` (V2)
  tests only commit *subject* against `^task {N}(:| phase )`, with no path test; an empty match
  set refuses with exit 11, surfaced as exit 7 through `update-task-status.sh`. When
  `specs_tree_is_gitignored` is true for a repository (root-level `/specs/` rule present),
  `git-commit-scoped.sh`'s V13 gate (confirmed at `git-commit-scoped.sh:1143-1153`) drops every
  positive pathspec under `specs/` before `git add` ever runs, so a qualifying commit can never be
  produced by ordinary task work. V2 has no corresponding awareness.
- **Three gitignore-block generators, not one, live in `scripts/lib/runtime-file-patterns.sh`**:
  `runtime_ignore_block()` (repo-root, 32-member ephemeral class), `runtime_specs_ignore_block()`
  (the same 32-member class, rewritten `specs/`-relative, written unconditionally by
  `scripts/init-specs.sh` into `specs/.gitignore` regardless of posture), and
  `specs_tree_ignore_block()` (exactly one line, `/specs/`, written by `init-specs.sh` to the
  repo-root `.gitignore` **only when `git ls-files -- specs/` is empty at first touch** —
  i.e. only for a genuinely fresh repository, never retroactively for one that already tracks
  anything under `specs/`).
- **The whole-tree default is young and explicitly documents its own trade-off.**
  `orchestrator-runtime-files.md`'s "Fresh-Repo Default: Whole `specs/` Tree Ignored" section
  states the rationale (task state stays local, is shared across every branch, never appears in
  a PR) and, separately, a "Durability of an ignored specs tree" paragraph that already warns:
  "Losing or discarding this working copy loses all of it, with no git history to recover from...
  This project does not provide, and does not recommend adopting, a mechanism to back up an
  ignored specs tree... If specs/ durability matters for a given repository, track it instead."
  This is the project's own, pre-existing position — the ledger-loss cost this task's description
  names is not a new discovery; it is a risk the project already named and already recommends
  against accepting.
- **The inner, narrower block is already written unconditionally in both postures.**
  `init-specs.sh`'s Step 5 (writing `specs/.gitignore`'s managed block via
  `runtime_specs_ignore_block()`) is not conditional on which posture is chosen — it always
  covers the 32-member ephemeral class. Under the current default this block is "functionally
  inert while the root-level `/specs/` line stands" (the doc's own words), because the broader
  rule shadows it. This means the mechanism disposition (c) needs is **already built and already
  deployed everywhere** — the only change needed is to stop writing the *shadowing* repo-root
  rule by default.
- **An already-documented reverse-direction procedure exists, informally stated.** The doc's own
  text ("...regains effect the moment a consumer removes the root-level line to track `specs/`
  again...") and task 803's own description ("context/standards/orchestrator-runtime-files.md's
  existing manual opt-in runbook already covers the reverse direction and is not revoked here")
  both point to the same fact: a consumer switching from the all-ignored posture back to tracked
  needs only to delete the repo-root managed block and commit the now-visible durable files. No
  new procedure needs to be invented by this task for that direction.
- **Task 764's research is sound but premised on keeping the checker-side disposition.**
  Its research report (`specs/764_landing_verify_gitignored_specs_exemption/reports/01_...md`)
  independently confirms the same mechanism and settles the "divergence internal to (a)" this
  task's description raises: 764's design is **exemption-declaration** — V2 reports
  `attribution: "exemption"` distinctly from `attribution: "commit"`, recording the reason on the
  landing proof — never **witness-substitution** (treating the artifact set or events ledger as
  if it were commit evidence). This is the correct design *for disposition (a)*, and would remain
  so if a future task revisits (a); it is recorded here so no future reader has to re-derive it.

### External Resources

Not applicable — this is a pure in-repo policy/mechanism decision; no external library or API is
involved.

### Generated/Derived Companion Surfaces

Two mechanically-pinned fenced blocks are coupled to the lib this task's implementation phase
will edit, and must be kept honest by whichever change lands:

- `context/standards/orchestrator-runtime-files.md`'s plain-`gitignore`-fenced "Consumer Repo
  Setup" block is pinned byte-identical to `runtime_ignore_block()`'s output by
  `scripts/tests/test-runtime-file-tracking.sh` Case 3. Untouched by this ruling (it documents
  the 32-member ephemeral class, not the whole-tree default), but the implementation phase must
  re-verify Case 3 still passes after any edit to the same file.
- The same standards doc's `gitignore-specs-tree-ignore`-fenced block (the `/specs/` one-liner)
  is pinned byte-identical to `specs_tree_ignore_block()`'s output by the same test file, under
  its own distinct fence tag. **This is the one surface disposition (c)'s implementation
  necessarily touches**: whatever the implementation phase has `specs_tree_ignore_block()` emit
  (or decides to retire it as a live default-path generator), this pinned fence and its test case
  must be updated in lockstep, or the doc-sync test fails loudly — which is the intended,
  designed behavior of that pin, not a defect to route around.
- `scripts/init-specs.sh` itself is the actual **call site** that decides, at the fresh-repo
  bootstrap moment, whether to invoke `specs_tree_ignore_block()` at all (`git ls-files --
  specs/` empty check). It is *not* in this task's declared `file_scope`
  (`scripts/lib/runtime-file-patterns.sh`, `context/standards/orchestrator-runtime-files.md`
  only), and this report flags that tension explicitly for the plan phase rather than silently
  working around it (see Risks & Mitigations). Two implementation shapes are both compatible with
  the declared `file_scope` as written, and the plan phase should pick one and say so:
  (i) retarget `specs_tree_ignore_block()` itself to emit a no-op/comment-only block, leaving
  `init-specs.sh`'s call site untouched (strictly in-scope, but leaves a confusing "calls a
  function that does nothing" shape); or (ii) extend the declared `file_scope` to add
  `scripts/init-specs.sh` and remove the call site cleanly (clearer code, but requires a
  file_scope amendment this research task itself did not make).

## Recommendations

1. **Primary edit** (`scripts/lib/runtime-file-patterns.sh`): retire `specs_tree_ignore_block()`
   as a function that produces a whole-tree-ignoring default. The narrow 32-member ephemeral
   class, via `runtime_ignore_block()`/`runtime_specs_ignore_block()`, becomes the *only* pattern
   set `init-specs.sh` writes for a fresh repository. Keep the function's name and header as a
   documented, named historical artifact if useful for the doc-sync pin, but its emitted content
   must no longer include `/specs/`.
2. **Doc edit** (`context/standards/orchestrator-runtime-files.md`): rewrite the "Fresh-Repo
   Default: Whole `specs/` Tree Ignored" section to state the new default (durable provenance
   tracked by default; only the 32-member ephemeral class ignored, for every repository, fresh or
   not) rather than the whole-tree default. Preserve, rather than delete, the existing "Durability
   of an ignored specs tree" warning and the existing reverse-direction note — both become the
   documentation for a consumer that *affirmatively chooses* to still fully ignore `specs/` by
   hand (a supported, but no longer automatic, choice).
3. **Record this ruling's disposition of task 764 inline** in the same standards doc (a short
   paragraph, not a new file): 764's premise (permanent checker-side tolerance for the all-ignored
   case) is superseded by this ruling; its research remains correctly documented for the record,
   but is not implemented.
4. **Record the sf1-engine-179-class remedy inline**: a consumer already stuck in the all-ignored
   posture removes its own repo-root managed block and commits its durable `specs/` state under
   the task's commit-subject convention — no code change required, available immediately,
   independent of whether or when this task's own implementation phase lands.
5. **Flag the `init-specs.sh` call-site tension for the plan phase** (see Generated/Derived
   Companion Surfaces above) rather than resolving it unilaterally in a research report — the plan
   phase is the correct point to pick shape (i) or (ii) and adjust `file_scope` if needed.
6. **Re-run `scripts/tests/test-runtime-file-tracking.sh`** after the edit (both Case 3's existing
   pin and the `specs_tree_ignore_block()` pin covering the `gitignore-specs-tree-ignore` fence)
   as the implementation phase's verification step.

## Decisions

- **Disposition chosen: (c).** Argued from the two documents, not assumed: `orchestrator-runtime-files.md`'s own "Durability of an ignored specs tree" section already treats the all-ignored
  posture as a deliberate trade-off the project does not recommend when durability matters;
  disposition (c) makes the default match that recommendation, which (a)/(b) do not — they would
  instead make the discouraged posture's worst consequence (permanent unrecoverable task-ledger
  risk, uncitable artifacts) *pain-free for orchestration purposes*, removing the only pressure
  that currently nudges a consumer back toward tracking.
- **(a) rejected as primary.** Checker-side exemption fixes only the status-write refusal. It does
  not address the ledger-one-`git-clean`-from-loss cost or the uncitable-artifact cost named in
  this task's description — both remain standing for any repository the exemption lets stay
  all-ignored indefinitely. A ruling choosing (a) would have to explicitly accept both costs
  forever for that class of repository; this ruling declines to accept them when a cheaper
  alternative (narrow the default) exists.
- **(b) rejected as primary**, for the identical reason as (a) — it is the same checker-side
  disposition at a coarser grain (skip rather than distinguish), with the same uncovered costs
  and the same tension against the project's own durability recommendation.
- **(d) rejected as primary.** Defining a task class to rest permanently below completed when its
  work is genuinely finished (sf1-engine's task 179: all five plan phases complete, follow-on
  tasks correctly filed) treats a structural defect as a permanent feature rather than fixing the
  cheaper of the two sides. (d) is, however, the correct **residual** terminus for the narrow case
  of a consumer that, after this ruling ships, deliberately keeps (or re-adopts) the all-ignored
  posture anyway: such a consumer has made an informed, documented choice, and a specs-only task
  in that repository rests below completed until that consumer performs the already-documented
  reverse-direction switch. This is not a second primary disposition — it is this ruling's stated
  answer for the one case (c) cannot reach by construction (an existing or future repository that
  keeps the old posture by explicit, informed choice).
- **The (a) internal divergence, settled for the record though (a) was not chosen**:
  task 764's design — exemption-declaration (`attribution: "commit"` vs. `"exemption"`, recorded
  on the landing proof) rather than witness-substitution (treating the artifact set or events
  ledger as commit evidence) — is the correct shape *if* a future task ever revisits disposition
  (a). It is not implemented by this ruling.
- **Task 764's disposition: abandoned.** Its entire premise — teach V2 to tolerate the
  all-ignored case permanently — is superseded by narrowing the default so that case becomes the
  consumer's own explicit, informed opt-in rather than something orchestration tooling needs to
  accommodate forever. 764's research artifact is correctly documented and not wasted (it settles
  the internal-(a) divergence above, and remains available if a future task reopens (a)), but no
  further implementation work proceeds against it.
- **sf1-engine's task 179 and any consumer already stuck**: remedy is the existing,
  already-documented reverse-direction procedure (remove the repo-root managed block; commit the
  durable files under the task's own commit-subject convention), available today, requiring no
  change from this task or from 764. This directly satisfies the described contradiction for an
  already-stuck task without waiting for this task's implementation phase to land.

## Risks & Mitigations

- **Risk**: `scripts/init-specs.sh` is the actual call site that decides whether to invoke
  `specs_tree_ignore_block()`, and it is outside this task's declared `file_scope`.
  **Mitigation**: flagged explicitly above (Generated/Derived Companion Surfaces,
  Recommendation 5) rather than silently worked around; the plan phase chooses between retargeting
  the function's output (strictly in-scope but leaves an inert function) or extending `file_scope`
  to include the call site (cleaner, needs an explicit scope amendment).
- **Risk**: a consumer repository that has already adopted the all-ignored posture gets no
  automatic benefit from this ruling — the new default only affects a repository with nothing yet
  tracked under `specs/` at its first `init-specs.sh` run. **Mitigation**: this is deliberate, not
  an oversight — the task's own OUT OF SCOPE clause reserves posture changes to existing
  consumers' own decision; the reverse-direction procedure is already documented and is the
  correct, cheap remedy such a consumer can apply unilaterally, with no dependency on this task's
  own implementation phase.
- **Risk**: narrowing the default could be read as reopening a deliberately-made design decision
  (the whole-tree-ignore default was added for a real reason: task state never appearing in a PR
  diff). **Mitigation**: that benefit is preserved as an opt-in, not removed — a consumer that
  wants it can still hand-add the repo-root `/specs/` line (exactly the inverse of today's
  "Manual opt-in runbook"); only the automatic, unexamined default changes, and only for a
  repository that has not yet made any choice at all.
- **Risk**: `scripts/tests/test-runtime-file-tracking.sh`'s byte-identical pin on the
  `gitignore-specs-tree-ignore` fence will fail the instant `specs_tree_ignore_block()`'s output
  changes, if the fenced doc block is not updated in the same change. **Mitigation**: named
  explicitly in Recommendation 6 as the implementation phase's verification step; this is the
  pin's intended, designed behavior (catch exactly this drift), not a defect.

## Context Extension Recommendations

None identified beyond the edits this ruling already directs. `orchestrator-runtime-files.md` is
already the single canonical home for this policy; no new standards file is warranted for a
narrowing of a default it already documents in full.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 25 803` (freshness precheck)
- `jq -r '.active_projects[] | select(.project_number==803)' specs/state.json`
- `jq -r '.active_projects[] | select(.project_number==764)' specs/state.json`
- `jq -r '.extensions.core.source_dir' .claude-extensions.json`
- Direct reads: `scripts/lib/runtime-file-patterns.sh` (full header, all three block generators),
  `context/standards/orchestrator-runtime-files.md` (Overview through Related Documentation,
  including the full Class Table, Consumer Repo Setup, Fresh-Repo Default, Untracking, and
  Verification sections), `scripts/task-landing-verify.sh` (V2 region, grep for exit 11 and
  attribution), `specs/764_landing_verify_gitignored_specs_exemption/reports/01_gitignored-specs-exemption.md`
  (full), `context/standards/git-staging-scope.md` (Per-Operation Contract section)

### References

- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh`
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`
- `agent-system/extensions/core/scripts/task-landing-verify.sh` (read-only; not edited by this task)
- `agent-system/extensions/core/scripts/git-commit-scoped.sh`
- `agent-system/extensions/core/context/standards/git-staging-scope.md`
- `agent-system/extensions/core/scripts/init-specs.sh`
- `specs/764_landing_verify_gitignored_specs_exemption/reports/01_gitignored-specs-exemption.md`
