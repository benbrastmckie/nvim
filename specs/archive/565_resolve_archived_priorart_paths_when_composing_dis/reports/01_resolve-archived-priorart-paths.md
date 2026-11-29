# Research Report: Task #565

**Task**: 565 - Resolve archived prior-art paths when composing dispatch
**Started**: 2026-11-27T17:30:00Z
**Completed**: 2026-11-27T17:35:00Z
**Effort**: medium
**Dependencies**: None declared; concurrent-sibling overlap discovered (see Risks)
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts, scripts/tests),
BimodalLogic:specs/archive/902_.../issues.jsonl (cross-repo citation verification)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `task_lookup_dir()` in `scripts/lib/task-lookup-lib.sh` already implements the
  active-then-archive directory-resolution precedence this task needs, but only for a
  **directory**, taken as `(project_number, project_name)`, not for a **literal path string**.
  No function in the library (or anywhere else) parses a `specs/{NNN}_{SLUG}/...` string and
  resolves it.
- Exactly two scripts compose a literal, free-text `description` (the field that carries
  prior-art citations) into a dispatch prompt: `scripts/orchestrate-build-dispatch.sh`
  (`echo "${description}"` and `echo "User focus: ${focus_prompt}"`, around line 651 — this is
  the single composer for research/plan/implement dispatches) and
  `scripts/orchestrate-build-aux-dispatch.sh` (`echo "${description}"` and `echo "${prompt}"`,
  around line 272 — the auxiliary-dispatch composer for revise-plan-notification and
  divergence-audit kinds). Neither currently sources `task-lookup-lib.sh`.
- `task_lookup_dir()` cannot be used as-is for the new resolver: on a wholly-unresolvable input
  it silently falls back to the active-path shape rather than signaling failure (by design, for
  its existing new-task use case). The new resolver needs its own existence check on the full
  candidate path (directory **and** remainder), not just on the directory half, to satisfy the
  VERIFY fixture that a resolved directory with a nonexistent remainder must still report
  unresolved.
- `task-lookup-lib.sh` has **no dedicated unit-test file** today, unlike ~20 sibling libraries
  (`test-common-lib.sh`, `test-source-store-path-lib.sh`, etc.) that each get a direct
  source-and-call suite. Its only coverage is indirect, embedded inside four consumer suites.
  This is a real gap the plan phase should decide how to close, not an "existing suite" the
  task description's VERIFY section can simply be read as already pointing at by name.
- A newly-surfaced, undeclared territory overlap: concurrent sibling task 520 (same cycle,
  research phase) declares `file_scope` on exactly `scripts/orchestrate-build-dispatch.sh` and
  its test file — the primary surface this task's asks (2) and (4) must edit. Flagged via
  issue-record (see Risks & Mitigations); the dispatch's own Territory section already
  anticipated this and asked for a re-check once the surface list was derived.

## Context & Scope

Researched what the task description asks for: (1) a literal-path resolver function added to
`task-lookup-lib.sh`, (2) a resolve-on-compose step wired in wherever a prior-art path is
emitted into a dispatch, (3) explicit "unresolved" reporting rather than silent pass-through,
and (4) enumeration of every composition surface via grep (not a single hardcoded caller). Scope
was codebase exploration only — no code was changed in this phase, per phase contract.

## Findings

### Codebase Patterns

**`task_lookup_dir()`'s existing contract** (`scripts/lib/task-lookup-lib.sh:93-108`):
```
task_lookup_dir <project_number> <project_name> <repo_root>
```
Returns, on stdout, `specs/{NNN}_{name}` if that directory exists, else
`specs/archive/{NNN}_{name}` if *that* exists, else the active-path shape unconditionally (its
documented new-task fallback). It never touches a file below the directory level and never
signals "not found" — both properties are correct for its current callers (resolving *this*
task's own working directory, where a never-yet-created directory is a legitimate, expected
case) and both are wrong for the new resolver's job (reporting a stale citation loudly). The new
function must not reuse `task_lookup_dir`'s "always return something" behavior as its own
terminal signal; it needs an independent `-e` check on the fully assembled candidate path.

**The literal-path regex convention already exists elsewhere in the corpus.**
`scripts/check-working-tree-residue.sh:130` already parses exactly this shape:
```bash
if [[ "$path" =~ ^specs/(archive/)?([0-9]{3})_([^/]+)/ ]]; then
  local num="$((10#${BASH_REMATCH[2]}))"
  local task_dir="specs/${BASH_REMATCH[1]}${BASH_REMATCH[2]}_${BASH_REMATCH[3]}"
```
This is a direct, reusable template for the new resolver's own parse step (group 1 = optional
`archive/` prefix to tolerate an already-resolved input per VERIFY fixture (b), group 2 = padded
number, group 3 = slug, with the trailing `/...` remainder captured separately for the
existence check). Re-deriving this pattern independently would be a second copy of a parsing
idiom that is not itself the "archive-normalization rule" `task_lookup_dir` owns, but is close
enough that the plan should cite this file as precedent rather than inventing a new regex shape.

**Composition surfaces (ask 4), derived by grep for literal `description`/`prompt` interpolation
into dispatch-file bodies** (`grep -rln 'echo "\${description}"' scripts/*.sh` plus manual
confirmation of each hit's context):

1. `scripts/orchestrate-build-dispatch.sh` — the sole composer for `research`/`plan`/`implement`
   phase dispatches (one script, parameterized by `$phase`). The `## Description` section
   (`echo "${description}"`, ~line 651) and the immediately following `User focus:
   ${focus_prompt}` line (used when a planner's `research_questions` or a human `--lit`/ad hoc
   focus string is forwarded) are the two free-text emission points. `TASK_DIR_ABS` here is
   **not** resolved internally — it arrives pre-resolved from the caller
   (`orchestrate-cycle-plan.sh`, which already sources `task-lookup-lib.sh` and calls
   `task_lookup_dir` for *this* task's own directory before invoking the composer). Neither
   `orchestrate-build-dispatch.sh` nor its test file `scripts/tests/test-orchestrate-build-dispatch.sh`
   currently sources `task-lookup-lib.sh` — it will need to, to reach the new resolver.
2. `scripts/orchestrate-build-aux-dispatch.sh` — the auxiliary-dispatch composer (never
   postflighted, `orchestrator_mode: false`). Its `## Description` section
   (`echo "${description}"`, ~line 272) and its `## Prompt` section (`echo "${prompt}"`,
   constructed per `kind` — e.g. the `revise-plan-notification` and `divergence-audit` cases
   seen in the surrounding `case` statement) are both free text that can carry the same stale
   citation shape, since `description` here is the same state.json field as surface 1. This file
   also does not currently source `task-lookup-lib.sh`.

Other `description`-echoing sites found and **ruled out** as non-composition surfaces:
`scripts/generate-todo.sh` (renders user-facing `TODO.md`, not an agent dispatch prompt — the
task's own title and NON-GOALS scope this to dispatch composition specifically) and
`scripts/orchestrate-record-decision.sh` (only hashes `description` for a fingerprint field,
never echoes it into prompt text).

**`prior_implementation_context` is a dead reference, not a third surface.** This agent's own
Stage 1.6 instructions (`agents/general-research-agent.md`) describe consuming a
`prior_implementation_context` delegation field "the skill preflight has already collected and
injected" — but `grep -rln 'prior_implementation_context' .` across the whole source store
returns only that one file. No script anywhere actually builds or injects this field today.
Treat it as a documented-but-unimplemented hook, not a composition surface to wire in this task;
worth flagging to whoever owns that stage's contract, but out of scope here (ask (4) is about
`specs/` path interpolation in *existing* composed text, and this field composes nothing yet).

**No dedicated test file exists for `task-lookup-lib.sh`.** The library is sourced by ~35 other
scripts (`grep -rl 'task-lookup-lib.sh' .`), but its own functions are exercised only
indirectly, inside four consumer suites: `scripts/tests/test-orchestrate-cycle-plan.sh` (Group
21, Cases A-E — the closest analog, explicitly built to exercise `task_lookup_dir` via a real
`orchestrate-build-dispatch.sh` for archived/terminal/forced-phase task directories),
`scripts/tests/test-orchestrate-predispatch-review.sh` (exercises
`task_lookup_archived_projects_json`'s absent-archive-file contract),
`scripts/tests/test-git-commit-scoped.sh`, and `scripts/tests/test-redeploy-checkpoint-promotion.sh`.
By contrast, ~20 other `scripts/lib/*.sh` files (`common.sh`, `source-store-path-lib.sh`,
`verification-scope-lib.sh`, etc.) each have a direct `test-{lib}.sh` unit suite that sources
the library and calls its functions directly (model: `test-common-lib.sh`'s header comment,
which names this exact shape: "sources the library directly rather than driving a subprocess").
The VERIFY section's phrase "extend the existing suite covering task-lookup-lib.sh" should not
be read as naming a single pre-existing dedicated file — there isn't one.

### External Resources

Not applicable — this is a pure codebase-internal mechanism change with no external library or
API surface.

## Recommendations

1. **New function location and shape.** Add the resolver to `task-lookup-lib.sh` as a second
   function (not a rewrite of `task_lookup_dir`), e.g. `task_lookup_resolve_path <literal_path>
   <repo_root>`: parse with the `^specs/(archive/)?([0-9]{3})_([^/]+)(/.*)?$` regex (precedent:
   `check-working-tree-residue.sh:130`), call `task_lookup_dir` on the extracted
   `(project_number, slug)` to get the directory half, re-attach the captured remainder
   verbatim, then independently test `[ -e "${repo_root}/${candidate}" ]` on the **full**
   reassembled path before returning it — returning a non-zero exit (not an echoed fallback)
   when either the regex fails to match or the full-path existence check fails. This single
   function discharges VERIFY fixtures (a), (b), and (d) directly: (a) and (b) via
   `task_lookup_dir`'s own precedence, (d) via the independent full-path existence check that
   `task_lookup_dir` deliberately does not perform. Fixture (c) (not a `specs/` path at all, or
   numbers matching no task on either side) falls out of the same regex-then-existence-check
   path with no special-casing.
2. **Resolve-on-compose glue is a second decision the plan must make explicitly**: whether the
   multi-match "scan free prose for every `specs/...` substring, resolve each, substitute or
   annotate in place" loop lives as a *second* shared function in `task-lookup-lib.sh` (e.g.
   `task_lookup_resolve_text`, built atop `task_lookup_resolve_path`) sourced identically by both
   composers, or is written once per composer. Given ask (4)'s explicit "do not special-case a
   single caller" and that there are exactly two composers sharing the same `description` field
   shape, a single shared text-scanning function is the cheaper, less duplicative choice and
   keeps the "no second copy of the archive-normalization rule" constraint satisfied by
   construction (both composers call into the same lib, neither reimplements the scan).
3. **Explicit-miss rendering (ask 3)**: the simplest in-place approach is a global
   substitution pass over `$description` (and `$focus_prompt`, and aux's `$prompt`) before each
   `echo`, replacing every matched `specs/{NNN}_{slug}/...` substring with either the resolved
   path (on success) or a bracketed inline marker naming the literal citation and stating it
   could not be resolved under either the active or archive location (on failure) — avoiding a
   new dispatch section and keeping the fix local to the existing emission points.
4. **Wiring**: both `orchestrate-build-dispatch.sh` and `orchestrate-build-aux-dispatch.sh` will
   need a new `source .../lib/task-lookup-lib.sh` line (neither currently has one) plus the
   substitution call immediately before their respective `echo "${description}"` /
   `echo "${prompt}"` / `echo "User focus: ..."` lines.
5. **Test placement**: given finding that no dedicated `test-task-lookup-lib.sh` exists, and
   that the new function is pure and disk-fixture-driven (no dispatch-building context needed),
   recommend creating `scripts/tests/test-task-lookup-lib.sh` following the `test-common-lib.sh`
   direct-source-and-call model for the four VERIFY fixtures (a)-(d) against the library
   function itself, **plus** a smaller integration-style addition to
   `scripts/tests/test-orchestrate-build-dispatch.sh` and
   `scripts/tests/test-orchestrate-build-aux-dispatch.sh` proving the resolve-on-compose
   substitution actually fires end-to-end in a composed dispatch file. This is a recommendation
   for the plan to adopt or override, not a decision binding the implementer.

## Decisions

- Treated `prior_implementation_context` as out of scope for this task (unimplemented hook, not
  an existing composition surface) rather than as a third surface to wire — see Findings.
- Treated `scripts/generate-todo.sh` as out of scope (TODO.md rendering, not dispatch
  composition) — consistent with the task's own title and NON-GOALS framing.
- Did not attempt to pre-select a final function name or exact substitution mechanism; left as
  an explicit plan-phase decision (Recommendations 1-3) since multiple reasonable shapes exist
  and the task description defers this detail to implement-time re-derivation.

## Risks & Mitigations

- **Undeclared territory overlap with concurrent sibling task 520.** Task 520's `file_scope`
  (`scripts/orchestrate-build-dispatch.sh`, `scripts/tests/test-orchestrate-build-dispatch.sh`)
  is exactly the primary surface this task's Recommendations 3-4 require editing. The two tasks
  are dispatched in the same `/orchestrate` cycle. The dispatch's own Territory section
  anticipated this ("re-run the overlap predicates once it is derived") rather than asserting
  disjointness for this pair. Recorded as an issue-log entry (class `scope excursion`,
  severity `minor`) at research time; mitigation is for the plan/admission step to file an
  explicit dependency edge (565 depends on or sequences after 520) rather than relying on the
  disjoint-subject precedent that only covers the already-settled skill-orchestrate/SKILL.md
  pair.
- **Multi-match substitution could mis-fire inside already-correct paths or non-path prose
  resembling the pattern** (e.g. a sentence that happens to contain `specs/042_foo` as a
  conceptual example rather than a live citation). Mitigation: the existence-check-gated design
  means a correctly-formed, already-resolvable citation is simply echoed back unchanged (no
  visible change for the common case), and the regex's directory-level anchor
  (`[0-9]{3}_[^/]+`) makes accidental matches on unrelated prose unlikely; the plan should still
  budget a fixture for "resolved path emitted unchanged" (VERIFY fixture (b)) at the composer
  integration-test level, not just the lib level.
- **Cross-repo citation staleness in the task description itself was independently
  reproduced**: the cited BimodalLogic issue entry's own live path
  (`specs/902_.../issues.jsonl`) no longer exists — task 902 has since archived — and the entry
  was only found at `specs/archive/902_.../issues.jsonl`. This is not a defect in this task's
  description (the content was correct as of filing) but a live demonstration of exactly the
  defect being fixed, recorded as a win (class `measurement-cheap`) at research time.

## Context Extension Recommendations

- **Topic**: direct unit-test coverage convention for `scripts/lib/*.sh`.
- **Gap**: no context file states that every shared `lib/` file is expected to carry a dedicated
  `test-{lib}.sh` unit suite (the pattern is only discoverable by noticing ~20 of ~37 lib files
  follow it and `task-lookup-lib.sh` does not). `context/standards/shell-script-testing.md`
  exists but was not checked in this pass for whether it already states this expectation
  explicitly.
- **Recommendation**: if `shell-script-testing.md` does not already codify "every `lib/*.sh`
  file gets a direct-source `test-{lib}.sh` suite" as a stated convention, this task's own
  Recommendation 5 (adding `test-task-lookup-lib.sh`) is a natural opportunity to also add that
  one-sentence convention there, closing the gap for future lib authors. Left as a
  recommendation rather than acted on, since confirming the file's current content was out of
  this pass's budget.

## Appendix

- Search queries used: `jq -r '.extensions.core.source_dir' .claude-extensions.json`;
  `grep -rl 'task-lookup-lib.sh' .`; `grep -rln 'echo "\${description}"' scripts/*.sh`;
  `grep -rln 'prior_implementation_context' .`; `grep -rn 'specs/\${' scripts/*.sh
  scripts/lib/*.sh`; cross-repo verification against
  `/home/benjamin/Projects/BimodalLogic/specs/archive/902_.../issues.jsonl`.
- Key files read: `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`,
  `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` (lines ~590-680),
  `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` (lines ~230-285),
  `agent-system/extensions/core/scripts/check-working-tree-residue.sh` (lines ~115-145),
  `agent-system/extensions/core/scripts/tests/test-common-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-run-all-selection.sh`.
