# Superseded-Tools Disposition: `build-pr-slices.sh` and `negctrl-pr-slices.sh`

## Scope

This record decides the fate of two tools living in a DIFFERENT git repository (the consuming
repository whose own per-slice greenness need motivated this task), unreachable from this
filesystem. Task 724 edits nothing in that repository. This record is a durable recommendation
carried in this task's own history, written because the research and plan that preceded this
task's implementation work identified the tools as superseded and the task record itself asked
for the fate to be decided and recorded, not deferred.

## Decision: Retire Both

- `integration/tools/build-pr-slices.sh`
- `integration/tools/negctrl-pr-slices.sh`

**Retire both**, once the repo-agnostic facility this task ships (`scripts/slice-greenness.sh`
in the core extension's own source store) lands in that repository's own deployed tree.

## Reasoning

- **The exhaustiveness leg is already covered.** `build-pr-slices.sh`'s own
  `--check1-only` mode was the exhaustiveness audit — "does every diff path land in exactly one
  slice" — and that reference has already been repointed in that repository's own division
  document at `slice-series.sh check`, whose assigned/unassigned/in_two_slices output covers
  identical ground. Nothing in this task's own work was needed to make that leg redundant; it
  was already redundant before this task began.
- **The greenness leg is what this task replaces.** `build-pr-slices.sh`'s `check4_one_slice`
  function — run the diagnostics entry script once on the real tree, cache its FAIL set; run the
  project test suite once for the same purpose; run each slice's archived tree and classify
  every failure as known-failing-baseline versus a new regression the slice introduces — is
  structurally the exact algorithm `scripts/slice-greenness.sh` now implements generically: one
  reference capture per distinct commit, memoized, three-way classified against a declared base.
  The repo-local tool's own version of this algorithm becomes dead code the moment the
  repo-agnostic facility is adopted there.
- **Retirement costs nothing in that repository.** Both tools are new in that repository's own
  difference against its main branch and ship via that repository's own release-pipeline slice
  — they have never existed on that repository's main. Retiring them before they ever land on
  main is strictly cheaper than retiring an established tool would be: there is no migration
  period, no deprecation window, and no caller elsewhere in that repository to update.

## What This Decision Does Not Do

This record does not edit, delete, or otherwise touch either tool — both live in a repository
this task cannot reach. It is a recommendation for that repository's own future work: whoever
adopts `scripts/slice-greenness.sh` there should remove `build-pr-slices.sh` and
`negctrl-pr-slices.sh` in the same change, rather than leaving superseded code to drift.

## Operator Flag: A CI Bootstrap Condition That Raises the Priority of Adopting This Facility

Carried here as the originating task record's own unverified evidence, not re-asserted as a
current measurement: at the time that task record was written, the consuming repository's own
`origin/main` carried no `.github/` directory at all, and its only CI workflow
(`.github/workflows/diagnostics.yml`) was itself gated behind two other slices in the same
division. The practical consequence described was that every slice merging before the gate
slice landed would merge with no CI check run against it at all — making a LOCAL per-slice
greenness check (this facility) load-bearing there, not merely a convenience, until that
workflow file itself ships. This condition should be re-verified against that repository's live
state before being acted on; it is flagged here as a reason to prioritize adopting this facility
promptly, not as a claim about that repository's state as of this task's own completion.
