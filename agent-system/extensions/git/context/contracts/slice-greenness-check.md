# Slice Greenness Check

## Overview

`scripts/slice-greenness.sh` is the repo-agnostic per-slice greenness facility: a sibling to
`scripts/slice-series.sh` (never a sixth subcommand of that script — its own header reserves
exactly five, and its own suite asserts the no-subcommand/unknown-subcommand refusals), driven
by the series JSON `slice-series.sh` already produces and by the resolved project root's own
declared `verification_scope.closing_gate` command
(`context/standards/repo-level-declarations.md`'s "The `verification_scope` Entry Schema"
section). It answers the question a slice gate must answer when its baseline is not green and
will not be: does a given slice break anything that was not already broken, relative to the
base it was actually built on.

The facility is pure classification over already-known commits and an already-declared command.
It never mutates the series document, never pushes, never calls a forge CLI, and never touches
the primary working tree, HEAD, or the shared index — every capture it performs happens inside
its own ephemeral, detached `git worktree`, torn down on every exit path.

## Why A Single Global Baseline Is Wrong, Not Merely More Expensive

A naive design captures the declared command once against the series' own target commit and
diffs every slice's own capture against that one baseline. This is wrong, not just slower than
necessary, whenever a slice's real base is a sibling's own built commit rather than the target —
which is exactly the shape a dependency chain produces (`sliceB` depends on `sliceA`, so
`sliceB`'s tree is `sliceA`'s commit plus `sliceB`'s own paths overlaid). Diffing `sliceB`
against the TARGET's baseline, rather than against `sliceA`'s own capture, misattributes every
finding `sliceA` already introduced (and that `sliceB` is entitled to inherit) to `sliceB`
itself — a false positive that would make the check actively wrong, not merely imprecise.

## Memoization Model

The declared command is instead captured once per DISTINCT COMMIT the series needs — the union
of every processed slice's own built `commit` and its `base_commit` — never once globally and
never once per slice. This is the minimum correct cost for a topology where each slice's
effective tree genuinely differs from every other's: a sequential N-slice chain needs N+1
captures (the target plus each slice's own commit), and no cheaper scheme is correct, because
fewer captures than distinct trees means at least one tree's check result is being reused for a
tree it was never run against.

Each capture is memoized in a durable, commit-sha-keyed cache so that a later `/slice` `status`
re-check, or a rebuild-due re-derive, never re-pays a still-valid sibling base's capture:

- **Location**: `specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`, sibling to
  the existing per-slice pull-request body files at
  `specs/.orchestration/slices/<series_id>/<id>.md`. `specs/.orchestration/` is already covered,
  directory-class, by `scripts/lib/runtime-file-patterns.sh` and is already gitignored — no new
  runtime-file-pattern class member was needed for this cache.
- **Key**: the commit sha alone. A sha pins a tree exactly, so a capture against it can never go
  stale with respect to that tree.
- **Invalidation beyond the key**: the sha does NOT pin the declared command itself — a
  repository's own `verification_scope.closing_gate` can change between two `/slice`
  invocations. Each cache entry therefore also records the exact command string it was captured
  with; a read whose currently-declared command differs from the recorded one is treated as a
  MISS, never a stale hit, even though the sha itself still matches.
- **Format**: one JSON object per file, `{"command": "<the declared command string>",
  "findings": ["FINDING ...", ...]}`.

`--refresh` bypasses the cache unconditionally for every distinct commit in the run, forcing a
fresh capture even when the key and the command both still match.

**Confirmed to generalize unchanged to a commit-cut slice** (`slice-series.sh`'s `cut_commit`
build mode, which builds a slice's tree as a named commit's own tree less the not-landing set,
never a base overlaid with selected diff entries): this model memoizes by commit sha alone, with
no assumption anywhere in it about HOW that sha's tree was built. A commit-cut slice's `commit`
and `base_commit` are ordinary git commit shas, populated through the same fields this section
already describes, so the union this section captures against already includes them with no
special case. Confirmed, not merely asserted, by that addition's own build fixture (a
two-milestone commit-cut series whose built commits round-trip through this exact memoization
key with no observed divergence from the overlay-built case).

## Ephemeral Worktree Capture

Each cache miss materializes its commit via `git worktree add --detach <scratch> <sha>` under a
`mktemp -d` scratch parent OUTSIDE the repository tree (never inside it), runs the declared
command there via `scripts/lib/deploy-baseline-lib.sh`'s `deploy_baseline_command_snapshot`
primitive (sourced fresh inside a `timeout`-bounded child shell, so the bound wraps the declared
command's own execution rather than only this script's bookkeeping), and tears the worktree down
immediately — `git worktree remove --force` followed by `git worktree prune` — on return. A
file-based registry (`SG_SCRATCH_REGISTRY`, one path per line, never an in-memory array) backs a
single `trap ... EXIT` as a belt-and-suspenders cleanup for the refusal/interrupt paths that
never reach the per-call inline teardown: the capture call is always reached through a `$(...)`
command substitution, which bash always runs in a subshell, so an array append inside it would
never be visible to the registering code's own caller.

Each capture is bounded by `SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC` (default 900 seconds,
env-overridable) — derived from a representative project test-suite reference capture clocked at
2m08s in the record that motivated this facility, with roughly 7x headroom for a heavier
declared command while keeping a single capture's worst case bounded and known. A timeout
(`timeout`'s own rc 124) synthesizes one identifier-free
`FINDING gate0 [SLICE-GREENNESS-TIMEOUT] ...` line naming the bound, modelled on
`scripts/orchestrate-batch-gate.sh`'s own `[CLOSE-BATTERY-TIMEOUT]` pattern — a runaway declared
command becomes a loud, named finding, never unbounded wall clock and never a false green.

## Three-Way Classification

For each processed slice, `scripts/lib/deploy-baseline-lib.sh`'s existing `comm -13`-based
`deploy_baseline_new_findings` primitive is reused, never re-derived, against the slice's
DECLARED base's own capture — never a base silently widened to make the slice pass. Widening
would hide exactly the signal this classification exists to surface: a slice built without its
real (undeclared) dependency present in its base cannot be green in isolation, and a check that
reports that as a plain failure teaches the operator to distrust the check. Checking order
matters because the second classification below is a refinement of the first, not an
independent third test:

1. **Known-baseline**: every finding present in both the slice's own capture and its declared
   base's capture. Counted, never reported as a slice defect.
2. **New-regression** (the candidate set `deploy_baseline_new_findings` returns): every finding
   present in the slice's own capture but absent from its base's. Each candidate is then tested
   for reclassification into (3) below; whatever is not reclassified stays a plain
   new-regression.
3. **Undeclared cross-slice dependency**: a candidate new-regression whose punctuation-stripped
   identifier-shaped token (a token containing `/`, or ending in a known source suffix — the
   same shape `scripts/lib/deploy-baseline-lib.sh`'s `_deploy_baseline_partition_findings`
   already recognizes) matches, via bash `[[ token == glob ]]` (`*` CROSSES `/`, the same
   semantics `suite-selection-map.data` and `.claude-extensions.json`'s
   `coupled_generated_surfaces.trigger_glob` already use), the declared `paths` glob of a
   SIBLING SLICE OUTSIDE the evaluated slice's own base chain. The base chain is the transitive
   closure of `base_slice` (falling back to `depends_on` at any node whose `base_slice` is
   empty), bounded by a visited set so a malformed or cyclic document cannot loop the walk. An
   identifier-free finding is NEVER reclassified — absence of evidence is never used as evidence
   of an undeclared dependency.

A glob-match primitive is used here rather than `deploy_baseline_unattributable_findings`'s own
basename-equality one, deliberately: a slice's `paths` are globs, whose basenames are not
comparable by equality, so the matching PREDICATE differs even though the matching PROBLEM
(token-to-path attribution) is the one that library already solves for a different direction.

**Both failure directions of this heuristic degrade safely.** A false negative (a genuine
undeclared dependency whose finding text happens to name no path-shaped token) reports a plain
new-regression — strictly better than no check at all, and no worse than the facility's
predecessor ever was. A false positive (an unrelated finding that happens to textually match an
out-of-chain sibling's glob) only adds a maybe-check-this-dependency note to an already-reported
regression; it never suppresses one, and never turns a genuine red into a silent pass.

## Reported Only

The classification never writes to the series document, never proposes a `depends_on`
amendment, and never mutates `depends_on` — mirroring every other division-mutation seam in the
`/slice` command family, where a fact is surfaced and the operator decides. A future
proposed-amendment mode (offering to add the detected edge, rather than only reporting it)
remains available later as a separate, additive feature; this facility deliberately ships the
smaller, reported-only shape first, because a proposal would put the checker in the business of
editing the division, which the reported-only shape never does.

## The Skipped-No-Command Posture — A Deliberate Divergence

A repository that declares no `verification_scope.closing_gate` (or declares it malformed) gets
an explicit, named skipped report and a reserved, non-zero, non-refusal exit code — never a
default to `verify-deploy.sh`, never a guessed project command, and never a silent
empty-findings pass that would read as green. This is the deliberate divergence from this
field's other consumer, `scripts/orchestrate-batch-gate.sh`'s shared gate battery
(`context/contracts/batch-gate-stage.md`), which DOES default to `verify-deploy.sh` on absence.
The two defaults are both correct, because the two consumers verify different things: the batch
gate stage verifies this agent system's OWN deploy tree, which is always present, so defaulting
to it on absence is still a meaningful check; this facility verifies a CONSUMING REPOSITORY'S
OWN project code, about which `verify-deploy.sh` says nothing — defaulting to it here would be a
false green, reading as "this slice is clean" when in fact no check ran at all. See
`context/standards/repo-level-declarations.md`'s `closing_gate` bullet under "Decisions Settled"
for the full two-consumer account.

## Integration Points

Running this check at either call site below requires the explicit `--local-greenness` flag on
the `/slice` invocation. A default invocation (no flag) runs neither call: it prints an explicit
not-measured statement at each site instead, naming CI as the sole authority for that slice's or
series' greenness — silence never reads as green. The flag reproduces today's behavior exactly,
exit-20 skipped-no-command reporting included.

With `--local-greenness` present, `commands/slice.md`'s STEP 5 (on approval, immediately after a
successful `build --only`) runs `slice-greenness.sh check --only <id>` for the slice just built
and prints its outcome, **printed, never gating** — the status line (and, on the next typed
invocation, the push itself — `/slice --pr` or `/slice --stack`, whichever this series uses)
proceeds regardless of the verdict, so the operator decides whether to land a known-red slice,
now knowing rather than not knowing. STEP 6 (the continue step, on a later `/slice` while a series is
in flight) runs ONE `slice-greenness.sh check` over the whole series (never one invocation per
slice, which would re-pay every shared base's capture) and prints each slice's line, including
the undeclared-dependency outcome as its own named line distinct from a plain red.

## Evidence Base

Motivated by a measured, consuming-repository-side defect report (unverifiable from this
repository and not re-asserted here as fact): a per-slice greenness check existed only as a
repo-local tool coupled to a markdown table format the division process had already moved away
from, was unrunnable against the current division mechanism, and ran against a baseline that
was itself substantially red. The decided fate of that repository's own now-superseded tools is
recorded in this facility's own task-management history, not duplicated here.
