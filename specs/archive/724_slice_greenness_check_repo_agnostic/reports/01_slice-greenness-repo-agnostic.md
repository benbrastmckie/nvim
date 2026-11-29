# Research Report: Task #724

**Task**: 724 - Make the per-slice greenness check repo-agnostic and agent-system-provided
**Started**: 2026-11-28T21:27:02Z
**Completed**: 2026-11-28
**Effort**: medium (new sibling script + a `verification_scope`-driven reference/classify pipeline + one `/slice` integration point)
**Dependencies**: 711 (completed), 723 (completed)
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/, commands/slice.md, context/standards/repo-level-declarations.md, context/contracts/batch-gate-stage.md), the task record's own measured findings
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The repo-agnostic entry point this facility needs **already exists and needs no schema
  change**: `verification_scope.closing_gate` (read by `scripts/lib/verification-scope-lib.sh`'s
  `verification_scope_closing_gate`) is a single, per-repo-declared shell command that already
  must emit `^FINDING `-prefixed lines — exactly the shape a consuming repository's own
  "diagnose.sh + run-tests.sh" combination would need to normalize to. No new
  `.claude-extensions.json` field is required.
- The classification algorithm this facility needs **already exists** in
  `scripts/lib/deploy-baseline-lib.sh`: `deploy_findings_snapshot` (run + normalize + `sort -u`),
  `deploy_baseline_new_findings` (`comm -13`: findings in a later run absent from an earlier
  one), and `deploy_baseline_confirm_new_findings` (`comm -12` flake confirmation against a
  second run of the same tree) are generic set-difference primitives with no dependency on the
  redeploy context they were built for. This facility's reference-run-once/classify-per-slice
  structure is a direct reuse, not a new algorithm.
- `slice-series.sh`'s own header states its subcommand set is **exactly five, closed, and
  test-asserted** ("any other argument ... is a named refusal", confirmed live in
  `tests/test-slice-series.sh`). The greenness check must ship as a **new sibling script**, not
  a sixth subcommand — consistent with how `verify-touched.sh` and `orchestrate-batch-gate.sh`
  already sit beside `slice-series.sh` and consume its data rather than extending it.
- The addendum's cross-slice-dependency hazard requires generalizing "capture the reference
  once" to "memoize one capture per **distinct commit** that appears as a slice's base or own
  built tree in the series" (topological, not a single global baseline) — because a dependent
  slice's base is a sibling's own built commit, not always the target, and comparing against a
  target-only baseline would misattribute the sibling's own accepted changes to the dependent
  slice.
- `deploy-baseline-lib.sh`'s existing token-to-basename attribution primitive
  (`_deploy_baseline_partition_findings`) is structurally the right tool to repurpose for
  surfacing an **undeclared cross-slice dependency** as its own named finding, distinct from a
  genuine regression — matching a finding's identifier tokens against sibling slices' own
  declared `paths` instead of against a task's `modified_files`.
- Recommended resolution of the addendum's open design question: **report only**, never propose
  a `depends_on` amendment automatically — consistent with every other division-mutation point in
  `/slice` (STEP 4's "moved" block, STEP 6's rebuild/retarget prompts), which always surfaces a
  fact and lets the operator act, never auto-edits the operator-owned series document's
  structural fields.

## Context & Scope

This task's `file_scope` is `commands/slice.md`, `scripts/slice-series.sh`, and
`scripts/tests/test-slice-series.sh` under `agent-system/extensions/core/`. The research question
is architectural: how does a per-slice "does this slice break anything it didn't already break"
check become a facility this agent system provides to any consuming repository, driven by the
series JSON `slice-series.sh` already produces, rather than a markdown-table-parsing tool living
in one consuming repository (sf1-engine) that has already drifted out of sync with its own
repository's current slicing mechanism.

The consuming repository (sf1-engine) is a **separate git repository**, not reachable from this
file_scope or from this repository's filesystem at all. Nothing in this report proposes editing
anything there; the task record's own request to "decide, and record, the fate of" that
repository's superseded tools is addressed as a recommendation for that repository's own future
work, not as code this task can touch.

Research covered: the `verification_scope` declaration surface and its six-function reader
library; the existing Capture/Confirm/Attribute pipeline Move 4's batch gate stage already built
on top of that library; `slice-series.sh`'s own series-document schema (what per-slice tree
identity it already records); and `commands/slice.md`'s step structure, to find where a
per-slice check result would actually surface to an operator.

## Findings

### Codebase Patterns

- **`verification_scope` is already the declared, per-repo entry point this facility needs.**
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`'s "The
  `verification_scope` Entry Schema" section documents six fields (`tree_roots`,
  `project_suite_roots`, `resolver.command`/`resolver.compose`, `project_gates`, `closing_gate`),
  read by `scripts/lib/verification-scope-lib.sh`'s six `verification_scope_*` functions, with an
  absolute fail-open posture: missing file, missing `jq`, absent key, or a malformed entry all
  degrade to documented defaults, never a block. `closing_gate` in particular is defined as "a
  single shell command Move 4's batch gate stage runs in place of `verify-deploy.sh --findings`
  ... MUST emit `^FINDING `-prefixed lines in the same shape". A consuming repository that wraps
  its own `diagnose.sh` and `run-tests.sh` into one command emitting that shape satisfies this
  facility's reference-check contract with zero new declaration surface.
- **One load-bearing divergence from the existing `closing_gate` consumer.** Move 4's batch gate
  stage (`context/contracts/batch-gate-stage.md`, "Evidence Base") defaults to running
  `verify-deploy.sh` when no `closing_gate` is declared. That default is correct there because
  `verify-deploy.sh` tests *this agent system's own deploy tree*. It is wrong for a per-slice
  greenness check, because `verify-deploy.sh` says nothing about a consuming project's own code —
  running it as a silent default would produce a false green for a repository that declared no
  project check at all. The task record's own instruction — "a repository that declares no
  `verification_scope` must get an explicit skipped-no-command report, never a false green" — is
  the correct behavior and matches no existing consumer's default; it must be built fresh for
  this one.
- **The classification algorithm already exists, generically, in `deploy-baseline-lib.sh`.**
  `deploy_findings_snapshot <verify_deploy_path> [args...]` runs a command, filters to `^FINDING `
  lines, and `sort -u`'s them — the function signature is written around `verify-deploy.sh`
  specifically today, but its contract (run a command, normalize its FINDING-shaped output) is
  the same shape `closing_gate`'s own contract already requires, so a thin variant (or a second
  thin wrapper, mirroring `_bg_closing_gate_snapshot`'s existing pattern of wrapping a declared
  command into the same snapshot shape) covers an arbitrary declared command with no new
  algorithm. `deploy_baseline_new_findings <pre> <post>` is a pure `comm -13` set difference — the
  exact "does the slice's tree show a failure the reference tree didn't" question check4 needs.
  `deploy_baseline_confirm_new_findings <candidate> <confirm>` is the flake-confirmation
  `comm -12` intersection against a second run of the same tree, directly reusable to keep a
  load-sensitive suite's noise from being misreported as a slice-introduced regression.
- **`slice-series.sh` already records exactly the tree identity a greenness check needs.** Each
  slice's schema entry carries `commit` (its own built commit), `base_commit` (the commit its
  tree was overlaid onto), and `base_slice` (the sibling id that commit belongs to, empty when the
  base is the target). No series-document schema change is needed to know which two trees to
  compare for any one slice.
- **The subcommand set is closed and test-asserted.** `slice-series.sh`'s own header: "SUBCOMMANDS
  (exactly five; any other argument, including none, is a named refusal)", and
  `tests/test-slice-series.sh` asserts both "no subcommand" and "an unknown subcommand" refuse
  with `usage_error`, exit 2 (lines 186, 191). A sixth subcommand would contradict a statement the
  script's own header makes about itself and would need a change to that assertion's own expected
  behavior. The established sibling-script pattern — `verify-touched.sh`,
  `orchestrate-batch-gate.sh`, `report-suite-coverage.sh` all consume `verification_scope` or
  `slice-series.sh`'s own output without being folded into either script's own subcommand set — is
  the precedent to follow instead.
- **No existing core script materializes an arbitrary commit into an isolated tree.** A
  repository-wide search for `git worktree add` across `agent-system/extensions/core/scripts/`
  returns nothing. `slice-series.sh`'s own header states it "NEVER CALLS: git push, git checkout,
  git switch, git merge, git rebase, git replay, gh, or glab" and that its own test suite asserts
  this statically over its non-comment lines — a greenness check that needs to run a declared
  command against a slice's built tree (and, per the addendum, potentially against several
  distinct base trees) must do so from a **new** script, using an ephemeral
  `git worktree add --detach <scratch-path> <commit>` per tree, cleaned up after use. This is new
  plumbing, not a reuse of an existing primitive, but it preserves `slice-series.sh`'s own
  "never touches HEAD, the shared index, or the working tree" invariant exactly because a worktree
  add touches none of those three things on the primary tree.
- **The attribution primitive generalizes to undeclared-dependency detection.**
  `_deploy_baseline_partition_findings` (backing both `deploy_baseline_self_attributable_findings`
  and `deploy_baseline_unattributable_findings`) matches a finding line's punctuation-stripped
  identifier tokens against a set of basenames, fail-safe toward "still attributable" when
  ambiguous. The addendum's requirement — "surface an undeclared dependency as its own named
  finding, distinct from a genuine red" — is structurally the same matching problem with a
  different basename set: instead of matching against *this task's* `modified_files`, match a
  slice's NEW finding against the declared `paths` globs of **sibling slices not yet in this
  slice's own base chain**. A positive match is evidence the finding's root cause lives in code
  this slice doesn't yet have, not a defect in what it does carry.
- **`/slice`'s own STEP structure already has the right seam.** `commands/slice.md` STEP 5 prints
  a `built <sha>` line immediately before instructing the operator to `/please push`, and
  explicitly states beneath STEP 4's proposal table: "No per-slice check ran; nothing here proves
  slice `b` builds or passes without slice `c`." STEP 6's "continue" step already asks, per slice,
  only about what is factually due (open/merged/rebuild/retarget) — the same per-slice,
  only-what's-due phrasing a greenness verdict would need.
- **Every other division-mutation point in `/slice` reports, never auto-edits.** STEP 4's "moved"
  block states what `check` found changed since a plan was last written, without altering the
  plan itself; STEP 6's rebuild-due and base-retarget-due bullets surface a fact and always ask
  before acting. `depends_on` is the one series-document field the script itself never computes —
  it is operator-declared judgment, not a derived fact, in every path examined.

### External Resources

Not applicable — this is an internal architecture question answered entirely from the existing
codebase; no external documentation or library research was needed.

## Decisions

- **New sibling script, not a sixth `slice-series.sh` subcommand.** Forced by the closed,
  test-asserted five-subcommand set documented above.
- **No new `verification_scope` field.** `closing_gate` already has the right contract
  (single command, `^FINDING `-prefixed output); reuse it as the facility's one declared
  reference-check entry point.
- **Absence of a declared check is an explicit skipped report, never a default to
  `verify-deploy.sh`.** This diverges deliberately from the existing `closing_gate` consumer's own
  default, because `verify-deploy.sh` verifies this agent system's own tree, not a consuming
  project's.
- **Reference capture is memoized per distinct commit, not per slice and not globally-once.**
  The addendum's cross-slice-dependency scenario (a dependent slice's base is a sibling's own
  built commit) means a single target-only baseline would misattribute a sibling's own accepted
  changes to its dependent. Memoizing one capture per distinct commit actually appearing as a
  base or a slice's own tree preserves the "never re-measure the same tree twice" affordability
  property while staying correct across a multi-base series.
- **Undeclared-dependency detection repurposes the existing attribution primitive** against
  sibling slices' own `paths`, surfaced as its own named finding class (e.g.
  `[UNDECLARED-DEPENDENCY]`), distinct from a plain new-regression line — mirroring the existing
  synthetic-tag convention (`[SENTINEL]`, `[CLOSING-GATE-UNUSABLE]`, `[CLOSE-BATTERY-TIMEOUT]`)
  already used elsewhere in this same library family.
- **Reported only, never a proposed `depends_on` amendment.** Consistent with every other
  division-mutation seam in this command family; nothing here forecloses adding a proposed-amendment
  mode later as a separate, additive feature once the detection primitive itself is in place.
- **The consuming repository's superseded tools are out of this task's reach entirely.**
  `integration/tools/build-pr-slices.sh` and `integration/tools/negctrl-pr-slices.sh` live in a
  different git repository. This report records a recommendation (retire both once the
  repo-agnostic facility ships and that repository's own deploy picks it up — the task record
  itself notes both tools are new against that repository's own main and therefore cheap to
  retire) but takes no action on them.

## Recommendations

- Build the facility as a new sibling script (suggested name: `slice-greenness.sh`) under
  `agent-system/extensions/core/scripts/`, sourcing `lib/verification-scope-lib.sh` and
  `lib/deploy-baseline-lib.sh` (or a thin generalization of its snapshot/diff functions) rather
  than re-deriving either.
- Resolve the reference command once per invocation via `verification_scope_closing_gate`; when
  it prints nothing, emit the explicit skipped-no-command report and stop — never fall through to
  any other command.
- For a given series document, compute the set of distinct commits needed (each slice's own
  `commit`, each slice's own `base_commit`), materialize each exactly once via an ephemeral
  `git worktree add --detach`, run the declared command, capture and normalize its findings, and
  tear the worktree down.
- Classify each slice's own findings as: known-baseline (present in its base's own capture too),
  new-regression (present only in the slice's own capture), or undeclared-dependency (a
  new-regression line whose identifier tokens match a sibling slice's own declared `paths` where
  that sibling is not yet in this slice's base chain) — in that checking order, since
  undeclared-dependency is a refinement of new-regression, not a separate pass over different
  input.
- Integrate the verdict into `/slice` STEP 5 (immediately after a `build --only` success, before
  the `/please push` line) and STEP 6 (alongside the existing rebuild-due reporting), printed with
  the same three-way per-slice counts this report's classification produces — answering the STEP
  4 disclaimer's own "nothing here proves it" gap directly at the point the operator is about to
  act on a slice.
- Record a durable cache of each memoized capture under
  `specs/.orchestration/slices/<series_id>/` (sibling to the existing per-slice PR-body files),
  keyed by commit sha, so a later `/slice` invocation's rebuild-due re-check does not re-pay a
  still-valid sibling base's own capture.

## Risks & Mitigations

- **Reference-capture cost still scales with series size for a long dependency chain.** A
  sequential N-slice chain needs N+1 captures even under memoization (one per distinct commit),
  not a single capture reused everywhere. Mitigation: this is the minimum correct cost for a
  topology where each slice's effective tree genuinely differs; the alternative (one global
  baseline) is not cheaper, it is wrong (see Decisions).
- **A consuming repository's `closing_gate` command may itself assume it only ever runs against
  the primary checkout (absolute paths, a build cache keyed to one directory).** Running it
  against an ephemeral worktree could misbehave in ways this agent system cannot detect generically.
  Mitigation: treat a nonzero exit with no parseable `FINDING ` line the same way
  `_bg_closing_gate_snapshot` already treats an unusable `closing_gate` elsewhere — a loud,
  named failure, never a silent empty-findings pass.
- **sf1-engine's own CI bootstrap inversion (no `.github/` on `origin/main`; the only workflow
  ships inside a dependency-blocked slice) means every slice merging before that gate slice lands
  merges with nothing run against it today.** This is evidence for why the facility matters, not
  something this task's file_scope can fix — it is entirely inside the consuming repository. Flag
  it to the operator as a reason to prioritize adopting the facility there once shipped, not as
  additional scope here.
- **Undeclared-dependency detection is a heuristic (token-to-path matching), not a proof.** A false
  negative (a real undeclared dependency whose finding's text happens to name no token matching
  the sibling's paths) degrades gracefully to a plain new-regression report — strictly worse
  information, never worse than today's "no per-slice check ran" status quo. A false positive
  (coincidental token overlap) only adds a maybe-check-this-dependency note to an already-reported
  regression, never suppresses it.

## Context Extension Recommendations

- **Topic**: per-slice greenness checking and the reference-capture-memoization-over-a-topology
  pattern this facility needs.
- **Gap**: no existing context file documents a multi-base-topology capture/classify pipeline;
  `context/contracts/batch-gate-stage.md` documents the single-tree Capture/Confirm/Attribute
  pipeline this facility's capture/diff half is modeled on, but that pipeline assumes one tree
  before and after one event, never several distinct bases across one series.
  `context/standards/repo-level-declarations.md` documents `verification_scope` itself but not
  this new consumer.
- **Recommendation**: once this facility is implemented, add a
  `context/contracts/slice-greenness-check.md` (or a dedicated pattern file under
  `context/patterns/`) documenting the memoization-over-distinct-commits model, the
  undeclared-dependency heuristic and its named finding class, and the reported-only resolution
  of the depends_on-amendment question — and add `slice-greenness.sh` as a named consumer in
  `repo-level-declarations.md`'s `verification_scope` consumer list alongside
  `verify-touched.sh`/`orchestrate-batch-gate.sh`/etc.

## Appendix

- Search queries / commands used: `grep -rln "git worktree add" agent-system/extensions/core/scripts/`;
  `grep -rn "verification_scope" .claude-extensions.json agent-system/`; targeted `sed -n` reads of
  `scripts/slice-series.sh` (header, subcommand/exit-code tables), `scripts/lib/verification-scope-lib.sh`
  (full header and six function bodies), `scripts/lib/deploy-baseline-lib.sh` (header and the four
  exported functions' bodies), `context/standards/repo-level-declarations.md` (the full
  `verification_scope` schema section and its "Decisions Settled" subsection),
  `context/contracts/batch-gate-stage.md` (full file — Evidence Base, Trigger, Narrowed Tier,
  Decisions Carried as Contract sections), and `commands/slice.md` (full file — STEP 4 through
  STEP 7, the "re-derive never rebase" and "hand-authored and declared plans" sections).
- Referenced records: `specs/state.json`'s entry for project 724 (dependencies 711, 723, both
  `completed`); `tests/test-slice-series.sh` lines 186/191 for the closed-subcommand-set assertion.
- Note on the recorded starting position's age: this dispatch's own description was last written
  2026-11-25, three days before this research ran. The codebase facts cited above (schema shapes,
  function signatures, header text, test assertions) were read live against the current tree at
  research time, not carried from the description unverified; the description's own *external*
  claims about sf1-engine's live state (the specific FAIL counts, the specific undeclared
  dependency edges) were not and could not be independently re-verified from this repository, and
  are cited above only as motivating evidence, never as a premise this report's own architectural
  recommendations depend on.
