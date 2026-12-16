# Slice CI Tracker

## Overview

`scripts/slice-ci-tracker.sh` is the repo-agnostic CI tracker for an opened slice request, a
sibling to `scripts/slice-series.sh` and `scripts/slice-greenness.sh` (never a subcommand of
either — both siblings' own headers reserve their own closed subcommand sets, and their own
test suites assert the no-subcommand/unknown-subcommand refusals). It answers a question
neither sibling answers: did a given slice's opened request actually pass CI on the forge, as
distinct from `slice-greenness.sh`'s own classification against a declared `closing_gate`
command running locally.

## Record Now, Reconcile Later

The design has no blocking wait anywhere. `record <document-path> <slice-id> <request-url>
<head-sha>` runs exactly once, immediately after a slice's open action has already succeeded,
and persists the minimum a later invocation needs to ask the forge a question: the slice id,
the opened request's URL, and the EXACT head sha that was opened. `check <document-path|->`
runs on a LATER invocation and reads each tracked slice's current CI conclusion read-only from
the forge. Neither subcommand polls, waits, retries, listens for a forge event, or starts a
background process. The operator's next `/slice` invocation is the only reconciliation trigger
there is — `gh event listen`, `gh pr checks --watch`, `gh run watch`, and `glab ci status
--live` are all blocking waiters and are deliberately never used here.

## Siting

A tracker file is written at
`specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json`, built exactly the way
`slice-greenness.sh`'s own `sg_cache_path` builds its own cache path
(`specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`), sibling to it under the
same series directory. `specs/.orchestration/` is already gitignored, directory-class, by
`scripts/lib/runtime-file-patterns.sh` — no new runtime-file-pattern class member was needed for
this tree.

## Tracker Shape

One JSON object per tracked slice:

```json
{
  "slice_id": "<id>",
  "request_url": "<the opened request's URL>",
  "head_sha": "<the exact commit that was opened>",
  "recorded_at": "<UTC timestamp>"
}
```

The head sha is the load-bearing field: a tracker is judged `stale` against it (see below), so
`record` verifies the given sha against that slice's own recorded `commit` in the document
before ever writing the file — refusing (`head_sha_mismatch`) rather than trusting a caller-
supplied value that could silently diverge from what the document actually records.

## The Four Dispositions, Plus the Separate `unread` Degrade

`check` prints exactly one line per tracked slice, in one of four named dispositions — `green`,
`red` (naming the failing check(s)), `running`, `stale` — plus a single, separate fail-open
`unread` degrade line. The `unread` line is never conflated with any of the four: it reports
that no conclusion was actually read, never a guess at one and never a default to green.

## `stale` Is Computed First, Locally, Before Any Forge Call

For every tracked slice, `check` compares the tracker's own recorded `head_sha` against that
slice's CURRENT built `commit` in the given document before doing anything else. A mismatch
reports `stale` and makes NO forge call at all for that slice, for two reasons:

1. **Correctness.** A stale tracker's forge read would answer the wrong commit's question — the
   request it names was opened against a commit the slice no longer builds, so any conclusion
   read for it says nothing about the slice's current state.
2. **Cost.** A local comparison is free; a forge round-trip for a tracker already known to be
   answering the wrong question would be pure waste.

## Platform Detection

The primary branch is the tracker's own `request_url`'s host, the exact `*gitlab*` versus
default switch `slice-series.sh`'s own `ss_forge_request_reconciled` already uses (also
`commands/slice.md` STEP 2's own first leg). The default branch does not assume GitHub
outright: it falls back to whichever of `gh auth status` / `glab auth status` succeeds,
reporting `unread` when neither does. This retains the full STEP 2 rule rather than narrowing
it, even though a real recorded request URL makes that fallback branch rare in practice — a
tracker is only ever written from a request URL a forge create call just returned, so it almost
always names a real github/gitlab host directly.

## The GitHub and GitLab Arms Are Deliberately Asymmetric

GitHub's `gh pr checks --json name,state,bucket,link,workflow` already classifies every check
into one of a closed `bucket` vocabulary (`pass`, `fail`, `pending`, `skipping`, `cancel`) and
names the failing ones individually, so the GitHub arm reports `red` with each failing check's
own name and digs out a failing run's own per-job detail via `gh run view <run_id>
--log-failed` — the run id is the path segment after `/runs/` in that check's own `link` field.
GitLab's `glab mr view <url> -F json` instead exposes one pipeline-level status string for the
whole merge request (read from `.head_pipeline.status`, falling back to `.pipeline.status`), so
the GitLab arm names the failing pipeline and its URL only. This is a named asymmetry between
the two arms, not a feature gap papered over with a shared abstraction that would have to lie
about one side or the other — there is no GitLab per-job failing-detail read, by design.

`gh pr checks`'s own documented exit code 8 ("checks pending") is classified as `running`
directly, ahead of parsing its JSON output, so a pending-checks exit is never mistaken for an
unparseable-output degrade.

## Fail Open, Absolutely

An absent forge CLI, a non-zero exit with no recognized meaning, empty output, unparseable
JSON, or an unrecognized bucket/status value all collapse to the SAME single `unread` line,
structurally mirroring `ss_forge_request_reconciled`'s own collapse (a `case`-driven platform
branch, a `command -v` guard, a captured call with stderr discarded, an empty-output guard,
then a narrow accepted-value `case` with every other outcome collapsing to one named line).
`check` never blocks its caller and never emits `green` for a conclusion it did not actually
read.

## `check` Has No Verdict-Bearing Exit Code

Every disposition, `red` included, is reported in the printed line; `check` exits `0` whenever
it successfully loads and processes the given document. This is a deliberate divergence from
`slice-greenness.sh`, which reserves non-zero exit codes (`30`/`31`) for its own gate verdicts:
greenness is a GATE whose verdict a caller acts on, while this script is a read-only REPORTER
whose entire contract is that it never blocks the caller. A non-zero exit from a reporter
invites exactly the caller behavior (treating its own exit code as a gate) that contract
forbids. Only a usage error or an unreadable/invalid document produces a refusal.

## Exit Codes

A closed, numbered table:

| Code | Reason | Meaning |
|------|--------|---------|
| 0 | success | a clean run of either subcommand |
| 2 | usage_error | no subcommand, an unknown subcommand, a missing/extra argument, or an unrecognized flag |
| 10 | document_invalid | the candidate document is not a JSON object, has no `slices` array, or has no `series_id` string |
| 11 | document_unreadable | the candidate document path does not exist (or stdin could not be read) |
| 12 | slice_id_unknown | `record`'s given slice id is not declared in the document |
| 13 | record_requires_path | `record` refuses `-` for its document-path argument |
| 14 | head_sha_mismatch | `record`'s given head sha does not equal that slice's own recorded `commit` in the document |
| 15 | tracker_unwritable | the tracker directory could not be created, or the tracker file could not be written |

There is no disposition-bearing exit code — see "`check` Has No Verdict-Bearing Exit Code"
above.

## Integration Points

`commands/slice.md` STEP 7's open success path calls `record` immediately after the create call
has already succeeded, only once that call has succeeded — a non-zero exit from `record` prints
verbatim and neither rolls back nor re-reports the already-successful open, the same strictly-
separate-outcome posture that step's existing reviewer-attach bullet already uses. STEP 6's
continue step calls `check` ONCE over the whole series (never once per slice) beside the
existing per-slice greenness bullet, printing each returned line and stating explicitly that an
`unread` line is a forge-unavailable report, never a greenness or CI claim, and that the step
never waits on, polls, or retries anything.

## Abandon Residue

`slice-series.sh abandon` deletes a series document and the local refs it records, but not the
sibling `ci-tracker/` tracker files this script writes. A tracker left behind for an abandoned
series yields no `check` output at all once its series document is gone, because `check` is
driven entirely from the document — it never scans the `ci-tracker/` directory independently.
This residue is harmless and requires no cleanup from either script: a stray tracker file under
`specs/.orchestration/slices/<series_id>/ci-tracker/` is gitignored runtime state like every
other file in that tree, and can be deleted directly if ever noticed.
