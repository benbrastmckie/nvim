# Research Report: Task #707

**Task**: 707 - Fix `/please`'s pre-push remote-SHA/ahead-count probe (STEP 2 summary snippet)
**Started**: 2026-11-26T00:20:00Z
**Completed**: 2026-11-26T00:40:00Z
**Effort**: small (doc-only, one bash snippet in one command file)
**Dependencies**: None (independent of task 708, which touches `.claude-extensions.json` and
`agent-system/extensions/core/scripts/deploy-headless.sh` — disjoint file scope from this task's
single target, `agent-system/extensions/core/commands/please.md`)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/commands/please.md`, `slice.md`,
`slice-series.sh`, `verify-deploy.sh`, `check-task-references.sh`, `generate-context-line-counts.sh`),
live shell probes of `git rev-parse`/`git rev-list`/`git merge-base` behavior in a scratch repo
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Confirmed both defects empirically in a scratch repo: the current `remote_sha` line captures a
  garbled two-line value (the literal `remote/ref` argument followed by the fallback text) when
  the ref is absent on the remote, because plain `git rev-parse <name>` still writes the
  unresolved argument to stdout even though it exits non-zero; `commit_count` degrades to the
  literal word `unknown` in the same absent-ref case.
- The one-line `remote_sha` fix (`git rev-parse -q --verify "${remote}/${ref}"`) is already the
  established idiom elsewhere in this codebase (`slice-series.sh`'s `ss_cmd_status`), confirmed
  byte-for-byte correct for both the absent-ref and present-ref cases, including the
  force-with-lease divergence case, in live probes below.
- The `commit_count` fix has two viable bases to count against when the remote ref is absent, and
  research intentionally leaves the choice open for the plan: (1) a slice ref's own recorded
  `base_commit` (read from `specs/.orchestration/slices/<series id>.json`, no code changes to
  `slice-series.sh` needed — only a `jq` read of the data file it already writes), or (2) the
  general-purpose `git merge-base "$ref" <local base branch>` fallback, which needs no ref-shape
  detection at all and resolved correctly in a scratch-repo probe with no `origin/HEAD`
  symbolic ref configured.
- `commands/please.md` carries no `index-entries.json` line-count entry at all (it is a
  `commands/` file; `generate-context-line-counts.sh --check` only tracks `context/**` paths by
  `path`), and the deployed check currently reports 608/608 exact matches with zero drift — so
  this task's territory does **not** need to include `index-entries.json`.
- Gate 4 (`check-task-references.sh`, confirmed by reading `verify-deploy.sh`'s `gate4_run`) is
  the current numbering for the doc/task-reference gate named in this record's `VERIFY BY`
  clause; it currently passes repo-wide with 0 unexempted occurrences. No dedicated
  record-version-language gate exists yet in `verify-deploy.sh` (consistent with
  `no-record-versioning-in-deliverables.md`'s statement that its enforcement consumers are
  "neither built yet").

## Context & Scope

This task owns exactly one defect pair in one copyable bash snippet inside
`agent-system/extensions/core/commands/please.md`'s STEP 2 ("Show the Exact Command and Its
Effect"), which computes and displays `Local SHA` / `Remote SHA` / `Commits: N ahead of
{remote}/{ref}` immediately before the STEP 3 `AskUserQuestion` confirmation gate on an
irreversible push. Scope is explicitly doc-only: `hooks/please-grant.sh`,
`scripts/git-push-granted.sh`, `scripts/lib/push-grant-lib.sh`, and any grant-mint/consume test
suite are owned elsewhere and are not to be touched.

The source-store edit target is confirmed: `agent-system/extensions/core/commands/please.md` is
byte-identical to the deployed `.claude/commands/please.md` (`diff` returned no output), so the
fix must land in the source-store copy and then be redeployed via `deploy-headless.sh` under the
bounded-wait idiom (`timeout 540`, Bash tool timeout raised to 600000ms) per
`context/patterns/external-process-wait.md` Rule 1, exactly as the dispatch's Description
specifies.

Both defects live in these two lines (`agent-system/extensions/core/commands/please.md:114-115`):

```bash
remote_sha="$(git rev-parse "${remote}/${ref}" 2>/dev/null || echo "(does not exist on remote)")"
commit_count="$(git rev-list --count "${remote}/${ref}..${ref}" 2>/dev/null || echo unknown)"
```

## Findings

### Codebase Patterns

- **`-q --verify` is already this codebase's idiom for "does this ref exist" checks.**
  `agent-system/extensions/core/scripts/slice-series.sh`'s `ss_cmd_status` (used by `commands/slice.md`'s
  status reporting) uses `git rev-parse -q --verify "$ref" 2>/dev/null || true` for exactly this
  purpose. Adopting the identical form in `please.md` is consistent with existing convention, not
  a new pattern.
- **Slice refs carry a recorded `base_commit` the operator already relies on.** `slice-series.sh`'s
  header comment documents the series-document schema: each `slices[]` entry has `id`, `ref`
  (`refs/heads/slice/<series id>/<id>`), `commit`, and `base_commit` ("the commit the slice's tree
  was overlaid onto"), persisted to `specs/.orchestration/slices/<series id>.json`. `commands/slice.md`
  is the caller that tells the operator to type `/please push <remote> slice/<series_id>/<id>` —
  so the single most common "ref absent on remote" case `/please` will ever see is precisely a
  freshly built, never-pushed slice ref of this shape. `please.md` itself never touches this file
  today and has no series-id/slice-id parsing logic; adding a read-only `jq` lookup against the
  series document (if a file matching `specs/.orchestration/slices/<series_id>.json` exists for a
  `slice/<series_id>/<id>`-shaped `ref`) stays within the one-file scope boundary — it reads data
  `slice-series.sh` already writes, without editing that script.
- **No existing test exercises this STEP 2 snippet.** `test-please-grant.sh` is the only
  `please`-related suite file and it tests the grant-mint hook (`hooks/please-grant.sh`), not this
  command body's display computation. There is no harness today asserting either `remote_sha` or
  `commit_count` output shape, so the plan is free to decide whether this doc fix needs a new
  assertion (e.g. a small fixture script run manually, since `commands/*.md` bodies are prose
  instructions for Claude to execute, not directly unit-testable shell).
- **A structurally similar `commit_count` pattern exists in `commands/merge.md:156`**
  (`commit_count=$(git rev-list --count $target..HEAD 2>/dev/null || echo "unknown")`), but
  `merge.md` compares against a target branch that is expected to already exist locally, which is
  a materially different precondition from `please.md`'s remote-ref-may-not-exist case. This is
  out of this record's scope per its own Scope Discipline clause (one snippet, one file) and is
  noted here only so a future, separate record does not have to re-discover it.

### External Resources

Not applicable — this is a pure internal shell-semantics and codebase-convention question; no
external documentation beyond `git-rev-parse(1)`/`git-rev-list(1)` semantics (confirmed
empirically below rather than by citation, since the exact stdout-vs-stderr behavior on an
unresolvable revision is not reliably summarized by prose documentation).

### Live Probe Results (git semantics, confirmed in a disposable scratch repo)

All probes ran in `/tmp/please-probe` (a throwaway init'd repo with a bare `/tmp/please-remote`
registered as `origin`, remote-tracking refs seeded via `git update-ref` rather than `git push`,
since this session's `guard-git-push.sh` hook blocks any real `git push` regardless of target
repo).

**Case (a): ref absent on remote** (`ref=slice/series1/a`, never pushed) —
- Old `remote_sha` line: `git rev-parse` exits 128 but still **writes the literal argument to
  stdout** before failing; because the command substitution captures stdout and the exit code is
  simultaneously non-zero, the captured value becomes the two-line garble
  `origin/slice/series1/a\n(does not exist on remote)` — not simply the bare ref name, but a
  concatenation of the unresolved-argument echo and the fallback text. Either rendering (bare
  argument alone, or this two-line garble) defeats the probe's purpose: the operator is shown
  something that looks SHA-adjacent instead of a clean "not on remote" signal.
- New `remote_sha` line (`-q --verify`): produces exactly `(does not exist on remote)` — clean,
  single-line, correct.
- Old `commit_count` line: produces the literal word `unknown`.

**Case (b): ref present on remote, no divergence** (`ref=main`, remote tracking ref seeded to the
same commit) — old and new `remote_sha` forms both produce the identical correct SHA;
`commit_count` correctly reports `0`.

**Case (b), ahead-by-N** (two additional local commits past the seeded remote tip) — `commit_count`
correctly reports `2`; `remote_sha` (new form) still resolves correctly.

**Case (b), force-with-lease divergence** (remote tracking ref rewound to `HEAD~1` to simulate a
remote that moved) — `commit_count` correctly reports `1` (ahead count against the stale local
view of the remote, which is exactly what the force-with-lease summary is supposed to show before
the wrapper's own lease check runs); `remote_sha` (new form) correctly resolves to the simulated
remote tip.

This directly satisfies this record's own "VERIFY BOTH DIRECTIONS" requirement for research: the
`-q --verify` substitution is confirmed, by direct probe rather than by reading documentation, to
change behavior **only** in the absent-ref case and to leave the present-ref case (including the
force-with-lease path) byte-identical.

**`commit_count` general-fallback probe**: in the same scratch repo, with no `origin/HEAD`
symbolic ref configured and no upstream set for the slice branch (both confirmed absent via
`git symbolic-ref refs/remotes/origin/HEAD` and `git rev-parse --abbrev-ref --symbolic-full-name
'slice/series1/a@{u}'`, both of which fail as expected), `git merge-base slice/series1/a main`
still resolved correctly to the common ancestor commit. This confirms the general (non-slice-aware)
fallback — merge-base against the repo's local base branch — is viable on its own, without any
ref-shape detection, wherever a local ref for the base branch already exists (true in every case
`/please` is invoked from, since it is a human-typed command run from the checked-out working
tree).

### `index-entries.json` / line-count drift check

- `grep -n "please.md" agent-system/extensions/core/index-entries.json` returns no match — the
  file has no tracked `path` entry for `commands/please.md` at all. `generate-context-line-counts.sh`
  only validates `context/**` entries' `line_count` against their own `path` field; it has no
  mechanism that would ever notice a `commands/*.md` file's line count, regardless of how much it
  changes.
- Running the deployed check (`bash .claude/scripts/generate-context-line-counts.sh --check`,
  since the source-store copy refuses with a clear "deploy first" error, exactly as its own error
  message states) reports **"CHECK PASSED: all line_count values are exact"** — 608/608 entries,
  0 mismatch, 0 null, 0 missing source, across all 24 loaded extension domains including `core`
  (178 entries, 178 exact).
- Conclusion: `index-entries.json` reconciliation is **not required** by this task. The
  dispatch's own conditional language ("include that file in territory only if
  `generate-context-line-counts.sh --check` actually reports drift") resolves to "do not include
  it" — confirmed by running the check, not assumed.

### Gate numbering confirmation (doc/task-reference gate)

- Read `verify-deploy.sh` directly rather than trusting a carried gate number. The file defines
  `gate1_run` through `gate31_run` as named functions; `gate4_run` (comment header `── 4.
  Task-reference lint gate ──`, `say "4. Task-reference lint (check-task-references.sh
  --quiet)"`) is the current numbering for the task-reference/doc lint named in this record's
  `VERIFY BY` clause. It runs `check-task-references.sh --quiet` unconditionally (no
  source-store-only guard, per that gate's own header comment explaining it disproved the
  guard's premise for this specific check).
- Ran `bash .claude/scripts/check-task-references.sh --quiet` directly: **PASS: 0 unexempted
  task-reference occurrences** repo-wide (9 untracked files included in the scan; none flagged).
- No dedicated gate exists yet for `no-record-versioning-in-deliverables.md`'s pattern class — the
  rule file itself states its two planned enforcement consumers (a repo-wide lint and a write-time
  hook) are "neither built yet," and no `gate*_run` function in `verify-deploy.sh` references
  `record-version` or `record_version`. This record's `VERIFY BY` clause names the doc/task-reference
  gate subset specifically (not a record-version gate), which matches: Gate 4 is the only such gate
  that currently exists and runs.

## Recommendations

1. **`remote_sha` fix (settled, no decision needed)**: change
   `git rev-parse "${remote}/${ref}"` to `git rev-parse -q --verify "${remote}/${ref}"` on line
   114. This is a pure correctness fix with no behavioral trade-off — confirmed identical output
   in every present-ref case probed, and the only change in the absent-ref case is going from a
   garbled/misleading value to the intended clean fallback string.
2. **`commit_count` fix (two viable designs — plan phase should pick one)**:
   - **Option A (slice-aware primary, general fallback secondary)**: when `remote_sha`'s fallback
     fires (ref absent on remote), check whether `$ref` matches the shape `slice/*/*`; if so,
     derive `series_id`/`slice_id` from the ref and read `base_commit` via a `jq` query against
     `specs/.orchestration/slices/${series_id}.json` if that file exists; count commits via
     `git rev-list --count "${base_commit}..${ref}"`. If the ref doesn't match the slice shape, or
     the series document/field is absent, fall back to Option B's merge-base approach. This most
     closely matches the directive's literal phrasing ("for a slice, its recorded `base_commit`;
     in general, the merge-base or the configured upstream") and gives the most precise count for
     the single most common absent-ref case (a freshly built slice's first push).
   - **Option B (general-only, simpler)**: whenever the remote ref is absent, skip slice detection
     entirely and compute `git merge-base "$ref" "$local_base_branch"` where `$local_base_branch`
     is the repo's configured upstream for `$ref` if set (`git rev-parse --abbrev-ref
     --symbolic-full-name "${ref}@{u}"`), else the integration branch recorded in
     `.claude-extensions.json` (`master` in this repo) if that local ref exists, else omit a count
     entirely and print an explicit new-branch line. This needs no ref-shape parsing and no new
     file-read dependency, at the cost of being one merge-base hop less precise than the slice's
     own recorded overlay point when the two happen to diverge (they will not diverge in the
     common case, since a slice's `base_commit` is itself typically an ancestor of the local
     integration branch).
   - Either option must still satisfy the directive's hard requirement: **a first push must never
     display the literal word `unknown`** as its ahead-count. Whichever design is chosen, replace
     the `|| echo unknown` fallback with either a resolved numeric count against the chosen base,
     or an explicit textual new-branch label (e.g. `(new branch — N commit(s) since {base})` or,
     if no base resolves at all, a bare `(new branch, no remote history to compare)`) — never the
     bare word `unknown`.
   - This research does not pick between A and B; both are evidence-backed and scope-compliant.
     The plan phase should state the choice explicitly as a decision, per this record's own
     "Decide which in the plan" instruction.
3. **Territory**: scope the implementation to `agent-system/extensions/core/commands/please.md`
   only, per the Scope Discipline clause and the `index-entries.json`/gate-numbering findings
   above (neither needs to be touched). Redeploy via `deploy-headless.sh` under the bounded-wait
   idiom after the edit, then re-run Gate 4 and the two live-probe cases (absent-ref, present-ref
   including force-with-lease) against the deployed copy to confirm parity with this report's
   scratch-repo probes.
4. **Verification approach for implementation**: since `commands/*.md` bodies are prose/bash
   snippets Claude executes rather than a directly-unit-testable script, the cleanest verification
   is the same live-probe technique used in this report (a disposable scratch repo with
   `git update-ref`-seeded remote-tracking refs, never a real `git push`, to stay clear of
   `guard-git-push.sh`) — reproduced once for the corrected snippet in both directions (a/absent,
   b/present+force-with-lease), with the actual `remote_sha`/`commit_count` output values quoted
   in the implementation summary as the demonstrated evidence this record's `VERIFY BY` clause
   asks for.

## Decisions

- **`index-entries.json` is excluded from this task's territory.** Verified via a live
  `generate-context-line-counts.sh --check` run (608/608 exact, 0 drift) and via `grep` confirming
  `please.md` has no tracked entry at all — not merely asserted from the dispatch's conditional
  wording.
- **The doc/task-reference `VERIFY BY` gate is Gate 4** (`check-task-references.sh`), confirmed by
  reading `verify-deploy.sh`'s `gate4_run` directly rather than carrying forward an assumed number.
- **No record-version-language gate exists to re-run**; `no-record-versioning-in-deliverables.md`'s
  own text already states this, and no `gate*_run` function matching that class was found.
- **`commands/merge.md`'s structurally similar `commit_count` pattern is explicitly left untouched**,
  consistent with this record's own Scope Discipline clause; noted only as a pointer for a future,
  separate record.

## Risks & Mitigations

- **Risk**: choosing Option A (slice-aware) couples `please.md`'s prose to `slice-series.sh`'s
  JSON schema (the `base_commit` field name and the `specs/.orchestration/slices/<series
  id>.json` path), so a future schema change to that script could silently break the lookup.
  **Mitigation**: the `jq` query must degrade gracefully (empty/absent result falls through to
  Option B's merge-base fallback or the explicit new-branch label) rather than failing the whole
  STEP 2 block — this is already implied by shell `||`-chaining conventions used throughout the
  existing snippet.
- **Risk**: a merge-base-only fallback (Option B) could pick the wrong local base branch if the
  repo's `.claude-extensions.json` `integration_branch` has no local ref checked out (e.g. a
  freshly cloned worktree). **Mitigation**: the final fallback tier (no numeric count, explicit
  new-branch label) exists precisely to cover this edge case without ever re-introducing the
  `unknown` word.
- **Risk**: re-testing against a real remote risks tripping `guard-git-push.sh` during
  implementation verification. **Mitigation**: reuse this report's `git update-ref`-seeding
  technique (never a real `git push`) for implementation-phase verification, exactly as done here.

## Context Extension Recommendations

- None. This is a self-contained doc-content fix; no new context file or update to an existing
  one is warranted by anything discovered during this research pass.

## Appendix

- Search/probe commands used: `diff .claude/commands/please.md agent-system/extensions/core/commands/please.md`;
  `grep -n "remote_sha\|commit_count\|STEP 2"` across `please.md`; `grep -rn "base_commit"` across
  `agent-system/extensions/core/`; `grep -n "please" commands/slice.md scripts/slice-series.sh`;
  live scratch-repo probes of `git rev-parse` (plain vs. `-q --verify`) and `git rev-list --count`
  across four cases (absent ref, present ref at parity, present ref ahead-by-2, present ref with
  simulated force-with-lease divergence); `git merge-base` probe with no `origin/HEAD` symbolic
  ref configured; `grep -n "please.md" agent-system/extensions/core/index-entries.json`;
  `bash .claude/scripts/generate-context-line-counts.sh --check`;
  `awk '/^# Gate [0-9]+:/{print NR": "$0}' agent-system/extensions/core/scripts/verify-deploy.sh`
  plus `grep -n "^gate[0-9]*_run()"`; `bash .claude/scripts/check-task-references.sh --quiet`.
- References: `agent-system/extensions/core/commands/please.md`,
  `agent-system/extensions/core/commands/slice.md`,
  `agent-system/extensions/core/commands/merge.md`,
  `agent-system/extensions/core/scripts/slice-series.sh`,
  `agent-system/extensions/core/scripts/verify-deploy.sh`,
  `agent-system/extensions/core/scripts/check-task-references.sh`,
  `agent-system/extensions/core/scripts/generate-context-line-counts.sh`,
  `agent-system/extensions/core/index-entries.json`,
  `.claude/rules/source-store-deploy-boundary.md`,
  `.claude/context/patterns/external-process-wait.md`.
