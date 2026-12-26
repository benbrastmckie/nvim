# Port Phase Sizing: One Commit Per Phase, Never an Uncommitted Predecessor

A module-by-module port (`context/project/translation/patterns/port-pipeline-stages.md`'s
nine-stage order) is long enough, and interrupted often enough, that a plan which does not size
its phases deliberately loses work on every dropped dispatch. This pattern states the sizing
discipline a `typescript:port` plan author applies when turning the nine stages into phases.

## The Rule

One commit per phase. A green phase -- its own verification criteria passed -- is committed
before the next phase begins. No phase depends on an uncommitted predecessor: if a dispatch is
interrupted mid-phase, the plan's own phase-heading markers and the git history already agree on
exactly how far the module got, and a successor dispatch resumes from the last committed phase
rather than re-deriving what landed from an in-memory account that no longer exists.

This is the same commit-per-green-substep discipline `rules/git-workflow.md` already states for
every implementation phase in this agent system; a port plan does not get a weaker version of it
just because its stages are individually small. A stage from the nine-stage order maps to one
phase, or is split further when a single stage is itself long enough to risk an interruption
mid-stage -- it is never merged with an adjacent stage into one larger, riskier commit.

## The Closing Trio Is Not One Phase

Stage 9 of the nine-stage order -- benchmark entry plus budget-registry row, a module README
carrying the carried/dropped case list, and the full verification battery -- is, by the
pipeline's own stated evidence, "frequently the longest and the one most likely to be interrupted
mid-run" of the nine. A plan that folds all three into a single closing phase sizes its riskiest
work as its single largest, uncommitted unit -- exactly backwards from the discipline above.

Split it into three separate, individually committed phases instead:

1. **Benchmark and registration** -- the benchmark entry and its budget-registry row, committed
   once both land and the benchmark runs.
2. **Docs plus case list** -- the module README's carried/dropped case list (validated against
   `context/contracts/port-equivalence-case-list.md`) and any other doc the module gate expects,
   committed once `port-case-list-validate.sh` passes.
3. **The gate** -- the full verification battery for the module, committed once it is green (or,
   for committed out-of-scope debt, reconciled against the known-failing ledger --
   `context/project/translation/patterns/known-failing-ledger.md`).

Each of the three has its own, independently checkable verification criterion; none of the three
can be verified as a byproduct of the other two finishing. Keeping them separate means a dropped
dispatch during the gate run never costs the already-landed benchmark or docs work, and a dropped
dispatch during the docs phase never costs the already-landed benchmark.

## Why This, and Not a Single Large Closing Phase

A single closing phase that bundles the benchmark, the docs, and the gate looks smaller on the
plan page -- one heading instead of three -- but it is not actually smaller work, and it
concentrates the pipeline's own highest-risk stage into the one phase with no earlier checkpoint
to fall back to. Splitting it costs three phase headings and three commits; folding it risks the
entire closing stage's work on every dispatch that reaches it.
