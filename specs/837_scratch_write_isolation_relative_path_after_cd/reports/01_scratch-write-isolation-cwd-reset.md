# Research Report: Task #837

**Task**: 837 - Diagnose and contain relative-path writes that reach the primary repository's root after a mid-script cd into a scratch directory
**Started**: 2026-12-15T17:30:00Z
**Completed**: 2026-12-15T17:55:00Z
**Effort**: ~1 hour (reproduction + corpus check)
**Dependencies**: None
**Sources/Inputs**: Direct Bash-tool reproduction in a throwaway scratch git repository; codebase grep of `agent-system/extensions/core/`; the harness's own documented agent-thread behavior
**Artifacts**: This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Mechanism reproduced and confirmed.** The leak is NOT caused by `cd` plus a relative write
  happening together in one Bash tool call — that combination was tested directly and is safe.
  The leak happens when a `cd` executed in one Bash tool call is relied upon by a *later, separate*
  Bash tool call: for a dispatched agent thread, working directory resets to the agent's starting
  directory (the primary repository root) at the start of every new Bash tool invocation. A bare
  relative-path write issued in that later call silently resolves against the reset starting
  directory instead of the scratch location, with no error, whenever a matching relative path also
  happens to exist there — which is true for `specs/`, `src/`, and similar common top-level names
  in virtually any dispatch's own repository.
- **The remedy named in scope item 2 of this task's dispatch (a write-time guard hook that refuses
  a relative-path write in a Bash call that also contains a `cd`) targets the wrong call shape.**
  That exact combination — `cd` and a relative write together in one call — was reproduced as safe,
  and a codebase grep found 22 existing test scripts in `agent-system/extensions/core/scripts/tests/`
  that already rely on this same safe, common idiom. A hook built as scoped in the dispatch would
  have a severe false-positive rate against this codebase's own routine usage while providing zero
  protection against the actual hazard.
- **Recommended remedy: documented recipe change only, no guard hook.** The hazard is a cross-call
  loss of shell state that a single-command, stateless PreToolUse hook cannot reliably distinguish
  from an ordinary, intentional relative-path write against the real repository — the two look
  identical in isolation. The fix is procedural: every write destined for a disjoint scratch
  repository must use an absolute path, or a path explicitly prefixed by the scratch repository's
  own path variable, in every Bash call, never a bare relative path that depends on an earlier
  call's `cd` still being in effect.

## Context & Scope

This task's dispatch recorded the mechanism as **unconfirmed** ("ROOT CAUSE NOT DIAGNOSED... A
sandboxing or path-resolution interaction with a mid-script `cd` across a Bash tool call is
suspected but unconfirmed") and made reproduction the task's first obligation, explicitly
forbidding writing a rule against an unreproduced mechanism. This round:

1. Reproduced the behavior deliberately in a throwaway scratch git repository under the session
   scratchpad, never touching any path in the primary repository that is not a disposable probe
   file.
2. Determined which of the three remedies in scope item 2 (recipe change, guard hook, or both) to
   choose, and recorded the reason.
3. Assessed where an agent about to construct a scratch repository would meet the chosen remedy at
   its point of use.

All probe artifacts (a scratch git repository under
`/tmp/claude-1000/s/341358179825/scratchpad/`, and one leaked untracked file,
`specs/probe_837_h2.txt`, confirmed via `git status --porcelain` to be untracked before removal)
were deleted after the test; no tracked file in the primary repository was read, modified, or at
risk during this research.

## Findings

### Codebase Patterns

- No existing pattern file or hook in `agent-system/extensions/core/` documents or governs this
  behavior. A targeted grep (`scratch repository`, `disjoint.*repositor`, `end-to-end
  demonstration`) found no dedicated "build a disjoint scratch repository" pattern file; the only
  "scratch repo" hits in the corpus
  (`context/patterns/ci-deploy-tree-bootstrap.md`,
  `context/patterns/regeneration-is-manual-only.md`) concern the deploy-engine's own test
  harnesses (`scripts/tests/test-deploy-propagation.sh`, `test-deploy-orphans.sh`), a different use
  case from the end-to-end mechanism demonstration this task's origin incident came from.
- The harness's own per-agent boilerplate notes ("Agent threads always have their cwd reset between
  bash calls, as a result please only use absolute file paths") already states the governing fact
  plainly. A repository-wide grep for this exact phrase and for `cwd reset between` against
  `agent-system/` and `.claude/` returned **zero hits** — this fact is not documented anywhere in
  this codebase's own source store. It is a property of the harness that dispatches agent threads,
  external to and uncontrollable from `agent-system/**`.
- 22 files under `agent-system/extensions/core/scripts/tests/*.sh` use the `cd <dir> && ...relative
  write...` idiom within a single script (the same-call analog of the pattern this task's dispatch
  worried a guard hook might need to flag). This is routine, safe, and in active use throughout the
  test suite.

### External Resources

Not applicable — this is a harness-internal behavior, not a third-party library or documented API.
No external documentation governs it; the harness's own environment notes (quoted above) are the
only written source, and they already state the fact without elaboration on its failure mode.

### Reproduction (the mechanical core of this round)

**Test H1 — `cd` and relative write in the SAME Bash tool call.**

```bash
# Bash call 1 (single invocation)
DEMO=/tmp/.../scratchpad/demo837_repro
cd "$DEMO"
echo "..." > specs/probe_837.txt
mkdir -p specs/888_probe_demo
echo '{"probe":"837-scratch"}' > specs/888_probe_demo/.return-meta.json
echo "..." > src/a.txt
ls -la specs src specs/888_probe_demo   # all ran, in $DEMO, in the same call
```

Result: all four writes landed correctly and exclusively inside `$DEMO`. A follow-up check against
the primary repository root found **no leaked files at all** — `specs/probe_837.txt`,
`specs/888_probe_demo/`, and `src/a.txt` (`src/` does not even exist at the primary repo root)
were all absent. **H1 does not reproduce the defect.** Same-call `cd`-then-relative-write is safe.

**Test H2 — `cd` in one Bash tool call, relative write in a SEPARATE later call.**

```bash
# Bash call 2 (single invocation)
DEMO=/tmp/.../scratchpad/demo837_repro
cd "$DEMO"
pwd   # -> /tmp/.../scratchpad/demo837_repro
```

```bash
# Bash call 3 (a SEPARATE, later invocation -- no cd issued in this call)
pwd   # -> /home/benjamin/.config/nvim   (NOT the scratch directory from call 2)
echo "PROBE837-H2-TEST" > specs/probe_837_h2.txt
```

Result: `pwd` at the start of call 3 reported the **primary repository root**, not the scratch
directory `cd`'d to in call 2. The relative write in call 3 landed at
`/home/benjamin/.config/nvim/specs/probe_837_h2.txt` — confirmed present via `ls -la`, confirmed
**untracked** via `git status --porcelain` before deletion. **H2 reproduces the defect exactly**:
no error was reported anywhere in call 2 or call 3; the only observable evidence was `pwd`'s own
output, which an agent that does not print it has no way to notice.

**What actually resolves the relative path**: the dispatched agent's own starting working
directory (the primary repository root in this environment), not the directory targeted by any
earlier, separate Bash tool call's `cd`. Working directory does not persist across Bash tool call
boundaries for a dispatched agent thread; it resets to the start directory at the beginning of
every new invocation, silently and unconditionally.

### Why this is not one agent's mistake, confirmed

The incident's own framing holds up under reproduction: nothing in either call's output signals
that the second write missed its intended target. `pwd` was the only tell, and an agent following
a scratch-repository recipe that assumes shell-call continuity (reasonable default expectation for
anyone used to an interactive terminal session) has no reason to print it defensively on every
call. The hazard is specifically the *gap between calls*, not any single command's logic.

### Generated/Derived Companion Surfaces

None identified. No generator produces or depends on the pattern file or hook this task's remedy
would create; a new, hand-authored pattern file is a standalone addition with no regeneration
coupling.

## Decisions

1. **The mechanism is confirmed, not merely suspected.** State this task's "ROOT CAUSE NOT
   DIAGNOSED" framing as resolved: cross-Bash-tool-call working-directory reset for dispatched
   agent threads, exploited by a scratch-repository recipe that issues a `cd` in one call and a
   bare relative-path write in a later, separate call.

2. **Reject the guard-hook shape named in scope item 2 of this task's dispatch** ("a write-time
   guard hook that refuses a relative-path write in a Bash call that also contains a `cd`").
   Reason: this exact call shape — `cd` and a relative write together in one invocation — was
   reproduced as safe (Test H1) and is already in routine, safe use in 22 of this codebase's own
   test scripts. A hook built to this specification would fire on ordinary, correct shell usage
   throughout the existing test suite while providing no defense against the actual hazard, which
   spans two or more *separate* Bash tool calls, not one.

3. **Reject building any stateless, single-command PreToolUse hook as a general guard against this
   hazard.** A hook sees only the text of the one command it is invoked for. The dangerous call (a
   bare relative-path write issued under the mistaken belief that an earlier call's `cd` still
   applies) is textually indistinguishable from an ordinary, intentional relative-path write issued
   against the real repository — both are simply "write a relative path, no `cd` in this command."
   Blocking or warning on every bare relative write without a same-call `cd` would false-positive
   against a very common, legitimate agent pattern (writing into the real repository with a
   relative path, which is itself permitted and routine for direct-execution scripts/tests, even
   though dispatched agents are independently instructed to prefer absolute paths — see the harness
   note quoted in Findings). A correctly-targeted hook would require cross-Bash-tool-call session
   state (tracking "what did a prior call in this session last `cd` to, and has a write since
   referenced it"), which is a materially new, stateful mechanism disproportionate to the
   probability and consequence of this one mistake, and was not pursued in this round given the
   recipe-only remedy below already closes the hazard at zero false-positive cost.

4. **Chosen remedy: documented recipe change only (option (a) from scope item 2), not a guard hook
   and not both.** Every write destined for a disjoint scratch repository must use an absolute
   path, or a path explicitly prefixed by the scratch repository's own path variable (for example
   `"$DEMO/specs/TODO.md"`, never a bare `specs/TODO.md`), in every single Bash call used to build
   or populate it — regardless of any `cd` issued earlier in the same call or in any prior call.
   This directly closes the reproduced mechanism (H2) at the point where it actually occurs, costs
   nothing in false positives (it is advisory documentation, not a blocking check), and does not
   require inventing new cross-call hook state.

## Recommendations

1. **Author a new pattern file** under
   `agent-system/extensions/core/context/patterns/` (implementation's naming choice; a name such as
   `scratch-repository-write-isolation.md` is suggested) carrying:
   - The reproduced mechanism in Findings above (both the H1 safe case and the H2 hazard case),
     stated plainly enough that an agent reading it recognizes its own in-progress recipe.
   - The rule from Decision 4: every scratch-repository write uses an absolute or
     variable-prefixed path, in every call, never a bare relative path, regardless of any `cd`.
   - An explicit statement that `cd`-then-relative-write *within one Bash call* is safe and
     common, and is not what the rule is about — so the rule does not get over-applied to the
     routine, safe pattern this round confirmed.
   - A pointer to the harness's own documented cwd-reset behavior for agent threads as the
     underlying cause, so a future reader does not mistake this for a sandboxing bug to chase
     further.
2. **Reference the new pattern file from the point of use, per this task's own DONE WHEN clause.**
   This round found no existing canonical "surface that instructs an agent to build a disjoint
   scratch repository" in the corpus — the only "scratch repo" hits found concern the unrelated
   deploy-engine test-harness use case. The planning/implementation phase should either (a) locate
   whatever ad hoc surface(s) currently prompt an agent to build an end-to-end demonstration
   against a disjoint repository (for example, hard-mode or `--hard` contract text, or a
   CLAUDE.md/context file discussing end-to-end mechanism demonstrations) and add a pointer there,
   or (b) if no such surface exists yet, add the pointer to the most general applicable surface
   (candidates to check: `context/patterns/batch-orchestration-guardrails.md`,
   `context/standards/orchestrator-runtime-files.md`, or a CLAUDE.md section discussing
   demonstration/verification recipes) so a future agent meets the rule before writing its first
   scratch-repo command, not only by independently discovering the new pattern file.
3. **Do not build a guard hook for this hazard.** If a future incident recurs despite the
   documentation, reconsider a stateful, cross-call session-tracking hook at that time with its own
   measured false-positive evaluation — do not retrofit the single-command hook shape this round
   rejected.

## Risks & Mitigations

- **Risk**: a documentation-only remedy relies on an agent actually reading the new pattern file
  before building a scratch repository, with no mechanical enforcement. **Mitigation**: Recommendation
  2's point-of-use referencing is the primary mitigation already available; a future repeat
  incident is the signal to revisit whether mechanical enforcement (the deferred stateful hook) is
  now justified.
- **Risk**: a future reader rediscovers the H1 same-call `cd`+write pattern, mistakes it for the
  hazard, and proposes exactly the rejected hook again. **Mitigation**: Recommendation 1 explicitly
  calls out the H1 case as safe and names it as the common, non-hazardous pattern, directly in the
  new pattern file, not only in this report.
- **Risk**: this report's probe-file cleanup could itself have been incomplete. **Mitigation**:
  `git status --porcelain` was re-run after cleanup; the scratch repository under
  `/tmp/.../scratchpad/` was removed in full; no tracked file in the primary repository was ever
  touched by this round's reproduction.

## Context Extension Recommendations

- **Topic**: cross-Bash-tool-call working-directory behavior for dispatched agent threads.
- **Gap**: this fact is stated only in per-agent harness-injected boilerplate notes, never in any
  `agent-system/**` context file, so it is invisible to anyone reading this codebase's own
  documentation rather than a live agent's injected instructions.
- **Recommendation**: the new pattern file from Recommendation 1 above serves as this codebase's
  first durable, source-controlled statement of the fact; no separate context file is needed beyond
  that one.

## Appendix

- Search queries used: `grep -rliE "scratch.?repo|disjoint.*repositor|demonstrat.*against a
  deployed|end-to-end demonstrat"`, `grep -rln "cwd reset between bash calls"`,
  `grep -rlE '^\s*cd ' agent-system/extensions/core/scripts/tests/*.sh`
- Reproduction commands and outputs are reproduced verbatim in the Findings section above.
- No external documentation was consulted; this is a harness-internal behavior with no public
  specification beyond the per-session environment notes quoted above.
