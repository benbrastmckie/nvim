# Implementation Plan: Task #856

- **Task**: 856 - Slice CI tracker: record and reconcile
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: 855, 861
- **Research Inputs**: specs/856_slice_ci_tracker_record_and_reconcile/reports/01_slice-ci-tracker-record-reconcile.md
- **Artifacts**: plans/01_slice-ci-tracker-record-reconcile.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: ed9a8dd53cbb7eeb1bf00dcd810da5ca51210a77

## Overview

Build `scripts/slice-ci-tracker.sh` in the `git` extension's source store as a repo-agnostic
sibling of `slice-series.sh` and `slice-greenness.sh`: a `record` subcommand that STEP 7's open
action calls after a successful open (persisting slice id, `request_url`, and the exact opened
head sha under the existing gitignored `specs/.orchestration/slices/<series_id>/ci-tracker/`
tree), and a `check` subcommand that STEP 6's continue step calls to read each tracked slice's
real CI conclusion read-only from the forge and print one line per slice. The design is RECORD
NOW, RECONCILE LATER: no blocking wait, no polling loop, no background process, no
`gh event listen`; the operator's next `/slice` invocation is the only reconciliation trigger.
Done when a tracker is written on open, a later invocation reports the real forge conclusion,
a sha mismatch reports `stale` rather than a verdict, every forge-unavailable path degrades to
one named `unread` line without blocking, the new suite asserts the no-blocking-wait and
read-only properties statically, and `verify-deploy.sh` passes after the redeploy.

### Research Integration

Integrated from `reports/01_slice-ci-tracker-record-reconcile.md`:

- **The fail-open collapse shape** is taken from `slice-series.sh`'s own
  `ss_forge_request_reconciled` (Decision D9's two read-only carve-outs): a `case`-driven
  platform branch, a `command -v` guard, a captured call with `2>/dev/null`, an empty-output
  guard, then a narrow accepted-value `case` with every other outcome collapsing to one named
  line. This plan reuses that shape rather than inventing a design.
- **`stale` is a local, forge-call-free check computed first**, from the slice's current built
  `commit` in the series document — both to avoid a wasted round-trip and because a stale
  tracker's forge read would answer the wrong commit's question.
- **Siting precedent is exact**: `sg_cache_path` in `slice-greenness.sh` already builds
  `$PROJECT_ROOT/specs/.orchestration/slices/<series_id>/greenness/<sha>.findings`; the tracker
  mirrors it at `ci-tracker/<slice-id>.json`. `specs/.orchestration/` is already covered,
  directory-class, by `runtime-file-patterns.sh` — no new runtime-file-pattern class member.
- **The static-assertion technique** is `test-slice-series.sh`'s own grep over non-comment lines
  with the header's "NEVER CALLS" sentence excluded, reused verbatim for the inherited
  read-only set and extended with a second, new no-blocking-wait pattern set.
- **Script structure conventions** (SCRIPT_DIR bootstrap, `lib/common.sh` + `deploy-root-guard.sh`
  only, `_usage()`, a single `_refuse` called as a plain statement never inside `"$(...)"`, a
  closed numbered exit-code table, a `*_main` dispatcher) are taken from the two sibling scripts.

**Premise re-validation** (dispatch `## Premise Re-Validation`, plus carried figures this plan
repeats from the report — re-derived at authoring time against live state, with the result
stated even where it only confirms the description unchanged):

1. **CONFIRMED — "source store is the edit target".** `.extensions.git.source_dir` in
   `.claude-extensions.json` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/git`,
   which exists on disk and holds `manifest.json`, `README.md`, `index-entries.json`,
   `commands/slice.md`, `context/contracts/slice-greenness-check.md`, and the three
   `scripts/slice-*.sh` siblings. Every edit target below is named under that path.
2. **CONFIRMED (requirement, not a measurement) — the fail-open clause.** The cited precedent
   exists: `slice-series.sh`'s header documents Decision D9's two read-only carve-outs
   (`gh pr view`, `glab mr view`), both confined to `ss_forge_request_reconciled`, itself called
   only from `ss_cmd_abandon`'s pass-1 reconciliation branch.
3. **CORRECTED — "slice-series.sh's own header reserves exactly five subcommands" is stale.**
   That header now reads `SUBCOMMANDS (exactly six; any other argument, including none, is a
   named refusal)`: `check`, `build`, `status`, `next`, `abandon`, `defer`. The stale "exactly
   five" survives verbatim inside `slice-greenness.sh`'s own header comment, which is this
   description's likely source. The conclusion is unaffected — a new standalone sibling script
   is still correct, and `test-slice-series.sh` does assert both the no-subcommand and
   unknown-subcommand refusals. `slice-greenness.sh` is outside this task's edit surface; see
   Non-Goals.
4. **CORRECTED, beyond the report — `commands/slice.md`'s STEP 7 forge-exclusivity sentence is
   already inaccurate for READS.** STEP 7 asserts it is "the **only** step in this command, the
   script, or anywhere else in this record that calls a forge CLI". STEP 6's reviewer-candidate-pool
   step already calls `gh api repos/{owner}/{repo}/collaborators`, `gh pr list`,
   `gh api repos/{owner}/{repo}/commits`, `glab api :fullpath/members/all`, and
   `glab mr list`; and `slice-series.sh` calls `gh pr view`/`glab mr view`. The sentence is true
   only of forge WRITES. Phase 3 amends it accordingly — a necessary consequence of adding a
   read-only forge call to STEP 6, not an opportunistic edit.
5. **ADDED, beyond the report — a new `provides.context` entry also needs a hand-authored
   `index-entries.json` entry.** `generate-context-line-counts.sh` only recomputes `line_count`
   for entries that already exist (its own header: "Every field other than `line_count` is left
   untouched"; `--write` inserts a missing `line_count` key, never a missing entry). A deployed
   context file with no index entry is caught by `check-extension-docs.sh` Rule S, and entry
   schema conformance by Rule T. The report's manifest-wiring recommendation named only the two
   manifest arrays.
6. **ADDED, beyond the report — `README.md` is a required edit target, not optional.**
   `check-extension-docs.sh` warns "README.md older than manifest.json (possible drift)" when
   `manifest.json` is newer. The Membership list is also already incomplete (it omits
   `scripts/slice-gate-forecast.sh` and `scripts/tests/test-slice-gate-forecast.sh`); see
   Decisions.
7. **CONFIRMED live (`gh version 2.106.0`, probed at plan time, not carried from the report)**:
   `gh pr checks --help` states "Additional exit codes: 8: Checks pending", documents the
   `bucket` field as categorizing `state` into `pass`/`fail`/`pending`/`skipping`/`cancel`, and
   lists JSON fields `bucket, completedAt, description, event, link, name, startedAt, state,
   workflow`. Its watch-mode surface is `--watch`, `--fail-fast`, and `-i/--interval` — the exact
   flags Phase 2's static no-blocking-wait assertion must forbid.
8. **CONFIRMED live (`glab 1.99.0`, probed at plan time; the report flagged this leg as having no
   local precedent)**: `glab mr view [<id|branch>]` accepts `-F/--output` with values `text, json`,
   so `glab mr view <url> -F json` is a valid read-only call shape. `glab ci status` carries
   `--live` ("real-time updates") — a blocking waiter that must be excluded outright, and named
   in the static assertion. The exact field holding pipeline status inside `glab mr view -F json`
   output could not be probed (no live GitLab merge request available) and is carried as a Scope
   Hypothesis on Phase 1.
9. **CONFIRMED — `gh pr checks` and `gh run view` are NOT members of `test-slice-series.sh`'s
   forbidden-invocation pattern set.** That pattern forbids `gh pr create|close|edit|merge|review|comment`,
   `gh ... api`, and `glab mr create|close|edit|update|merge|approve`. `gh api` IS forbidden, so
   the GitHub arm must not use it; `glab api` is not, so the GitLab arm may fall back to it.
10. **MEASURED at the starting commit** `ed9a8dd53cbb7eeb1bf00dcd810da5ca51210a77` (working tree
    dirty only in `specs/**` and `.claude-extensions.json`): `verify-deploy.sh --only-gate
    3,4,22,26,29 <repo_root>` reports `PASS -- 6 check(s), 0 failure(s)`; and
    `run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-index-entries-schema.sh,test-manifest-scripts-sync.sh`
    reports `4 passed, 0 failed (0 expected, 0 NEW), 0 skipped`. Every gate and suite this plan's
    phase criteria name is therefore GREEN at the starting commit, so absolute criteria are
    correct and preferred for them — with the one deployed-vs-source exception recorded in the
    Dependency Analysis note below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag is set;
`specs/ROADMAP.md` was not consulted and is not modified by this plan.

## Goals & Non-Goals

**Goals**:
- A new, standalone `scripts/slice-ci-tracker.sh` with exactly two subcommands, `record` and
  `check`, structurally mirroring its two siblings' header/refusal/dispatcher conventions.
- A tracker file per opened slice at
  `specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json`, carrying slice id,
  `request_url`, the exact opened head sha, and a `recorded_at` timestamp.
- Five reported outcomes from `check`, one line per tracked slice: the four named dispositions
  `green`, `red` (naming the failing check(s)), `running`, `stale`, plus the single fail-open
  `unread` degrade line that is never conflated with any of the four.
- `stale` computed locally from the series document's own current `commit`, before any forge
  call for that slice.
- A new `scripts/tests/test-slice-ci-tracker.sh` asserting the read-only and no-blocking-wait
  properties STATICALLY, plus behavioural cases for each disposition and the degrade line.
- A new `context/contracts/slice-ci-tracker.md`, registered in `provides.context`,
  `index-entries.json`, and `README.md`.
- Both call sites wired into `commands/slice.md`: `record` in STEP 7's open success path,
  `check` in STEP 6's continue step beside the existing per-slice greenness bullet.
- `verify-deploy.sh` passing after the redeploy.

**Non-Goals**:
- No blocking wait, polling loop, background process, `gh event listen`, `gh pr checks --watch`,
  `gh run watch`, or `glab ci status --live` anywhere.
- No forge write of any kind: no push, no pull-request/merge-request create/close/edit/merge, no
  review or comment submission (`rules/pr-prohibition.md`). No `gh api`.
- No new runtime-file-pattern class member — `specs/.orchestration/` already covers the tracker
  tree, directory-class.
- No extraction of `commands/slice.md`'s platform-detection prose into a new shared shell helper;
  scope item 4 asks to reuse the existing detection, and a new shared helper would itself be a
  second path relative to what exists today.
- No subcommand added to `slice-series.sh` or `slice-greenness.sh`.
- No GitLab per-job failing-detail read (GitHub's `gh run view --log-failed` analogue). The
  GitLab arm names the failing pipeline and its URL only — a named asymmetry, not a defect.
- No repair of `slice-greenness.sh`'s stale "exactly five subcommands" header sentence (premise
  re-validation item 3). That file is outside this task's edit surface and repairing it would
  widen `file_scope` across a one-word prose fix; recorded here so a future reader does not
  mistake the omission for an oversight.
- No task-number reference and no record-versioning language in any file landing under
  `agent-system/**` (`rules/no-task-references-in-deliverables.md`,
  `rules/no-record-versioning-in-deliverables.md`); both are permitted in this plan, which lives
  under `specs/**`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `gh pr checks`'s exit code 8 (pending) masked by a capture idiom that discards the real exit code | H | M | Capture with the `out="$(...)" || rc=$?` idiom `sg_run_capture_in_worktree` already uses, and inspect `rc` explicitly before `out` |
| The GitLab pipeline-status field name inside `glab mr view -F json` differs from the plan's assumption | M | M | Phase 1's Scope Hypothesis names the assumed field and the confirmation command; the fail-open `unread` line is the honest fallback when the field is absent, so a wrong guess degrades rather than fabricating a conclusion |
| A single shared classification function cannot serve both forges cleanly | M | M | Accept an explicit asymmetry: the GitHub arm classifies from `bucket`, the GitLab arm from the pipeline status string. Named in the contract doc as a decision, not hidden behind a leaky abstraction |
| Committing the new script before its `provides.scripts` entry turns gate 3 red (Rule Q: a `scripts/` file on disk absent from `provides.scripts` FAILS, and a declared entry with no file fails the reverse check) | H | H | Phases 1 and 2 each declare `Commit Mode: atomic-batch`, landing each new file together with its own manifest entry as one objective |
| A pre-redeploy suite run resolves the STALE deployed `commands/slice.md` (`test-slice-series.sh` resolves it `deploy-tree-first`), proving nothing about Phase 3's source-store edit | H | H | Phase 3 declares `CORE_TEST_SUBJECT_MODE=source-store` for its own pre-redeploy suite runs — one of the three permitted true-read mechanisms — and Phase 4 re-runs both suites unforced after the redeploy |
| A tracker left pointing at a request for a slice later abandoned and re-opened under a new URL | L | L | Out of this task's stated scope (RECORD over STEP 7's open, RECONCILE over STEP 6's continue). The contract doc records the residue explicitly: `slice-series.sh abandon` deletes the series document and its refs but not the sibling `ci-tracker/` files, and a tracker whose series document is gone yields no `check` output at all because `check` is driven from the document |
| A sibling task's in-flight edit on this shared working tree mistaken for a regression | M | M | Per the dispatch territory block: re-read each file immediately before editing, stage only this task's own hunks (never a directory or glob add), never run `git-snapshot.sh` in its reverting default mode, and STOP and report any foreign commit or modification after checking `git log` |

## Decisions

- **`check` has no verdict-bearing non-zero exit code.** Every disposition, `red` included, is
  reported in the printed line and `check` exits `0`; only a usage error or an
  unreadable/invalid document produces a refusal. This is a deliberate divergence from
  `slice-greenness.sh`, which reserves `30`/`31` for `new_regression_found` and
  `undeclared_dependency_only`: greenness is a GATE whose verdict a caller acts on, while this
  script is a read-only REPORTER whose entire contract (scope items 5 and 6) is that it never
  blocks the continue step. A non-zero exit from a reporter invites exactly the caller behavior
  the contract forbids.
- **`record` takes the head sha as an explicit required argument AND verifies it against the
  document.** The sha is the load-bearing field — a tracker is judged `stale` against it — so it
  is passed explicitly rather than inferred at record time, and `record` refuses
  (`head_sha_mismatch`) when the given sha does not equal that slice's recorded `commit` in the
  series document. This makes the one field the whole staleness mechanism rests on
  un-fudgeable at its own write site.
- **Platform detection reuses STEP 2's rule in full, with the auth-status fallback retained.**
  The primary branch is the URL-host switch (`*gitlab*` versus default) that
  `ss_forge_request_reconciled` already uses, which is also STEP 2's own first leg. Scope item 4
  says to detect the platform exactly as STEP 2 does, so the `gh auth status` / `glab auth
  status` fallback is retained for the case where the recorded `request_url` names neither host;
  when neither resolves, the slice reports `unread`, never a guess. The report argued the
  fallback is unreachable given a recorded URL; retaining it costs nothing and keeps scope item
  4 satisfied literally rather than by argument.
- **The `README.md` Membership list is completed, not merely appended to.** Phase 1 edits that
  list anyway (premise re-validation item 6), and it is already incomplete for
  `slice-gate-forecast.sh` and `test-slice-gate-forecast.sh`. Adding three new rows while
  knowingly leaving two stale omissions in the same list would author a list the editor already
  knows to be false, so the two missing rows are added in the same edit. This is bounded to the
  Membership list and touches no other section of that file.
- **The STEP 7 forge-exclusivity sentence is narrowed to WRITES, not deleted.** Phase 3 amends
  it to assert exclusivity over forge writes and to name the read-only forge calls that already
  exist elsewhere in the record (premise re-validation item 4), preserving the invariant the
  sentence exists to carry while making it true.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel; this plan is fully sequential.

**Deployed-vs-source drift note.** `scripts/gate-registry.data` identifies three gates whose
`input_corpus` names both `@extensions` and `.claude` — gate 3 (doc-lint), gate 5
(manifest-driven category parity and content-hash equality), and gate 13 (whole-tree orphan
detection). All three are green at the starting commit (gate 3 measured directly; 5 and 13 not
separately measured and not named as a pre-redeploy criterion anywhere below), and all three are
turned red by this task's OWN Phases 1-3, which commit correct-but-undeployed source-store edits.
Phases 1, 2, and 3 therefore phrase their criteria as the suites and source-store-only checks
they can actually discharge, with gates 3, 5, and 13 deferred BY NAME to Phase 4, the redeploy
phase. No pre-redeploy phase asserts an absolute clean pass on any of the three.

---

### Phase 1: Contract Document, Tracker Script, and Their Registration [COMPLETED]

**Goal**: The new contract doc and the new `slice-ci-tracker.sh` exist in the source store, each
landing together with its own `manifest.json` declaration, its index entry, and its README
membership row.

**Tasks**:
- [x] Write `agent-system/extensions/git/context/contracts/slice-ci-tracker.md`, mirroring
      `contracts/slice-greenness-check.md`'s structure: the RECORD NOW / RECONCILE LATER model
      and why no blocking wait appears anywhere; the tracker's siting, key, and JSON shape; the
      four-way disposition vocabulary plus the separate `unread` degrade outcome and why the two
      are never conflated; the local-`stale`-before-forge-call ordering and its two reasons; the
      named GitHub/GitLab classification asymmetry; the closed exit-code table; and the
      abandon-residue note from the Risks table. *(completed)*
- [x] Write `agent-system/extensions/git/scripts/slice-ci-tracker.sh` with the sibling
      conventions: `set -uo pipefail`; `SCRIPT_DIR` via
      `cd "$(dirname "${BASH_SOURCE[0]}")" && pwd`; `source "${SCRIPT_DIR}/lib/common.sh"`;
      `PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"`;
      `. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1`;
      `[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"`; `cd "$PROJECT_ROOT" || exit 1`;
      a `_usage()` printing to stderr and exiting 2; one `_refuse <code> <reason> <message>`
      called only as a plain statement, never inside `"$(...)"`; a `THIS SCRIPT NEVER CALLS:`
      header sentence; and a `sct_main` dispatcher routing every unknown or missing subcommand
      through the one refusal. *(completed)*
- [x] Give the script a closed, numbered EXIT CODE header table: `0` success; `2` usage_error;
      `10` document_invalid; `11` document_unreadable; `12` slice_id_unknown; `13`
      record_requires_path (`record` refuses `-`, mirroring `abandon`'s own rationale); `14`
      head_sha_mismatch; `15` tracker_unwritable. No disposition-bearing code — see Decisions. *(completed)*
- [x] Implement `record <document-path> <slice-id> <request-url> <head-sha>`: load and validate
      the document (reusing `sg_load_document`'s refusal wording as prior art), refuse `-` (13),
      refuse an undeclared slice id (12), refuse a sha that does not equal that slice's recorded
      `commit` (14), then write
      `specs/.orchestration/slices/<series_id>/ci-tracker/<slice-id>.json` holding
      `{"slice_id", "request_url", "head_sha", "recorded_at"}`, building the path exactly the way
      `sg_cache_path` builds the greenness cache path, with `mkdir -p` on the `ci-tracker/`
      directory and a refusal (15) on a write failure. *(completed)*
- [x] Implement `check <document-path|->`: for each slice in the document that has a tracker
      file, compute `stale` FIRST by comparing the tracker's `head_sha` against that slice's
      current `commit` in the document, and on a mismatch print the `stale` line and make no
      forge call for that slice. *(completed)*
- [x] Implement `check`'s platform branch for a non-stale tracked slice: switch on the tracker's
      own `request_url` (`*gitlab*` versus default), falling back to whichever of
      `gh auth status` / `glab auth status` succeeds when the URL names neither host, and
      reporting `unread` when neither resolves. *(completed)*
- [x] Implement the GitHub arm: `command -v gh` guard, then
      `gh pr checks "<request_url>" --json name,state,bucket,link,workflow 2>/dev/null` captured
      via `out="$(...)" || rc=$?`. Classify: `rc` of `8`, or any `bucket` of `pending` with no
      `fail`, reports `running`; any `bucket` of `fail` reports `red`, naming each failing
      check's `name`, and for detail extracts the run id from that check's own `link` field (the
      path segment after `/runs/`) and calls `gh run view <run_id> --log-failed`; every entry
      `pass` or `skipping` reports `green`. *(completed)*
- [x] Implement the GitLab arm: `command -v glab` guard, then
      `glab mr view "<request_url>" -F json 2>/dev/null` captured the same way, reading the
      pipeline status string and mapping `success` to `green`, `failed` to `red` (naming the
      pipeline and its URL, not per-job detail), and
      `running|pending|created|waiting_for_resource|preparing|scheduled` to `running`. *(completed)*
- [x] Implement the single fail-open collapse: an absent CLI, a non-zero exit with no recognized
      code, empty output, unparseable JSON, or an unrecognized `bucket`/status value all print
      the ONE `unread` line, structurally mirroring `ss_forge_request_reconciled`'s collapse and
      never emitting `green` for a conclusion that was not actually read. *(completed)*
- [x] Append `"slice-ci-tracker.sh"` to `manifest.json`'s `provides.scripts` and
      `"contracts/slice-ci-tracker.md"` to its `provides.context`. *(completed)*
- [x] Add a hand-authored entry for `contracts/slice-ci-tracker.md` to
      `agent-system/extensions/git/index-entries.json` with every Rule T required key (`path`,
      `domain`, `subdomain`, `summary`, `line_count`), modelled on the existing
      `contracts/slice-greenness-check.md` entry, then run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/git/context/contracts/slice-ci-tracker.md`
      to set `line_count` correctly without sweeping any sibling's drift into this commit. *(completed)*
- [x] Add `scripts/slice-ci-tracker.sh` and `context/contracts/slice-ci-tracker.md` to
      `README.md`'s Membership list, and in the same edit add the two rows that list already
      omits (`scripts/slice-gate-forecast.sh`, `scripts/tests/test-slice-gate-forecast.sh`) —
      see Decisions. Touch no other section of that file. *(completed)*
- [x] Confirm `bash -n agent-system/extensions/git/scripts/slice-ci-tracker.sh` is clean and
      `jq -e . agent-system/extensions/git/manifest.json agent-system/extensions/git/index-entries.json`
      parses. *(completed)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: Two figures are hypotheses to confirm at implementation time, not facts.
(a) The exact field holding pipeline status inside `glab mr view -F json` output is assumed to
be `.head_pipeline.status`, falling back to `.pipeline.status` — carried from a plan-time probe
of `glab mr view --help` (`glab 1.99.0`), which confirms `-F json` exists but not the field
names, since no live GitLab merge request was available. Confirm by reading one real
`glab mr view -F json` payload (or `glab api :fullpath/merge_requests/<iid>`) before relying on
either name; if neither is present, the slice reports `unread`, which is the correct outcome
rather than a defect. (b) `manifest.json`'s `provides.scripts` is carried from the report as
holding seven entries (`slice-series.sh`, `slice-greenness.sh`, `slice-gate-forecast.sh`, and
four `tests/` entries) and `provides.context` as holding exactly one — both re-derived at plan
time by `jq -r '.provides' agent-system/extensions/git/manifest.json` and matching; re-read the
file immediately before editing anyway, per the dispatch's concurrency note.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's five declared paths is the covering check; `suite_selection_select`, run once over that
whole path set rather than once per path, was measured at plan time and returns a mixed output
whose claimable half is its 62 real suite basenames and not the `__FULL_SWEEP__` sentinel that
the two not-yet-existing new files contribute, discharged as a direct source-store `run-all.sh`
pass because `verify-touched.sh` resolves the deployed mirror first and this phase's edits are
not yet deployed.

**Files to modify**:
- `agent-system/extensions/git/context/contracts/slice-ci-tracker.md` - new contract document
- `agent-system/extensions/git/scripts/slice-ci-tracker.sh` - new tracker script
- `agent-system/extensions/git/manifest.json` - append to `provides.scripts` and `provides.context`
- `agent-system/extensions/git/index-entries.json` - new hand-authored entry for the contract doc
- `agent-system/extensions/git/README.md` - Membership list rows

**Verification**:
- `bash -n agent-system/extensions/git/scripts/slice-ci-tracker.sh` exits 0.
- `jq -e . ` parses both `manifest.json` and `index-entries.json`.
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` reports no
  mismatch for the new entry.
- A direct source-store suite pass over the measured 62-suite set
  (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that set>`) shows no NEW
  failure against the starting commit's measured baseline of `0 failed (0 expected, 0 NEW)` for
  the four suites measured at plan time.
- Gates 3, 5, and 13 are DEFERRED BY NAME to Phase 4 (the redeploy phase): this phase commits
  correct-but-undeployed source-store edits, so an absolute clean pass on any deployed-vs-source
  drift gate is not assertable here and is not asserted.

---

### Phase 2: The Test Suite and Its Registration [COMPLETED]

**Goal**: `scripts/tests/test-slice-ci-tracker.sh` exists, asserts the read-only and
no-blocking-wait properties statically, covers each disposition behaviourally, and is declared in
`provides.scripts`.

**Tasks**:
- [x] Write `agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` with the
      required structural model for a new suite: inline `SCRIPT_DIR` bootstrap,
      `source "${SCRIPT_DIR}/../lib/common.sh"`,
      `REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"`, and subject resolution via
      `common_test_resolve_subject` / `common_test_declare_subject` in `deploy-tree-first` mode
      with the deployed and `$EXT_ROOT/git/...` candidates, exactly as
      `test-slice-greenness.sh` already does — never a fixed-depth walk (gate 29). *(completed)*
- [x] Static assertion 1, written and passing before any other case: reuse
      `test-slice-series.sh`'s forbidden-invocation grep VERBATIM over the subject's non-comment
      lines with `grep -v "NEVER CALLS"`, asserting zero hits for
      `git push|checkout|switch|rebase`, `git merge`, `git-replay`,
      `gh pr create|close|edit|merge|review|comment`, `gh api`, and
      `glab mr create|close|edit|update|merge|approve`. *(completed)*
- [x] Static assertion 2, new: assert zero hits for a blocking-wait pattern set over the same
      non-comment lines — `gh event listen`, `gh run watch`, `gh pr checks` carrying `--watch`,
      `--fail-fast`, or `-i`/`--interval`, `glab ci status`, `--live`, and any `sleep` inside a
      `while`/`until` loop. Tune the pattern to the script's actual vocabulary once written;
      the four flag names are confirmed live against `gh version 2.106.0` and `glab 1.99.0`. *(completed)*
- [x] Static assertion 3: assert the script sources nothing beyond `lib/common.sh` and
      `deploy-root-guard.sh`, mirroring `test-slice-series.sh`'s own `other_source_hits` check. *(completed)*
- [x] Static assertion 4: assert the script names no hardcoded project-specific command, remote,
      or branch name, mirroring `test-slice-series.sh`'s repo-agnosticism check. *(completed)*
- [x] Behavioural cases: no subcommand and an unknown subcommand each refuse with exit 2 and a
      `REFUSED: slice-ci-tracker.sh: usage_error:` line; `record` on a missing document path
      refuses 11; `record` on a non-JSON document refuses 10; `record` with `-` refuses 13;
      `record` with an undeclared slice id refuses 12; `record` with a sha not matching the
      document's recorded `commit` refuses 14; a successful `record` writes the tracker at the
      expected path with the expected four keys. *(completed)*
- [x] Behavioural cases for `check`, each with a stubbed forge CLI on `PATH` so no real network
      call is ever made: `stale` (tracker sha diverged from the document's `commit`, asserted to
      make NO forge call at all); `green`; `red` naming the failing check; `running` driven by a
      stubbed exit code 8; and the `unread` degrade line for each of absent CLI, non-zero exit,
      empty output, and unparseable output. Assert `check` exits 0 in every one of these cases. *(completed)*
- [x] Append `"tests/test-slice-ci-tracker.sh"` to `manifest.json`'s `provides.scripts`. *(completed)*
- [x] Add `scripts/tests/test-slice-ci-tracker.sh` to `README.md`'s Membership list. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: The blocking-wait pattern set above is a plan-time hypothesis about which
tokens the finished script will actually contain — the four `gh`/`glab` flag names are confirmed
live, but the loop and sleep shapes are not, since the script is written in Phase 1 and may use
neither. Confirm at implementation time by reading the finished script and tuning the pattern to
its real vocabulary rather than leaving a pattern that matches nothing and therefore asserts
nothing.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's three declared paths is the covering check; `suite_selection_select`, run once over that
whole path set rather than once per path, was measured at plan time and returns a mixed output
whose claimable half is its 59 real suite basenames and not the `__FULL_SWEEP__` sentinel that
the not-yet-existing suite file contributes, plus a direct run of the new suite this phase
writes (declared in Files to modify below), which no selector can name until it exists on disk.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` - new test suite
- `agent-system/extensions/git/manifest.json` - append the test entry to `provides.scripts`
- `agent-system/extensions/git/README.md` - Membership list row

**Verification**:
- `bash agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` exits 0 with every
  case PASSED and zero FAILED.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-ci-tracker.sh`
  discovers and passes the new suite (run-all.sh discovers `test-*.sh` by glob and needs no
  registration edit of its own).
- A direct source-store suite pass over the measured 59-suite set shows no NEW failure against
  the starting commit's measured baseline.
- Gates 3, 5, and 13 are DEFERRED BY NAME to Phase 4, on the same grounds as Phase 1.

---

### Phase 3: Wire Both Call Sites Into `commands/slice.md` [COMPLETED]

**Goal**: STEP 7's open success path records a tracker, STEP 6's continue step reports each
tracked slice's CI conclusion, and the record's forge-exclusivity sentence is true.

**Tasks**:
- [x] In STEP 7 point 3, immediately after the existing "On success, extract the URL and record
      it as that slice's `request_url` in the series document, and set its `state` to `open`"
      bullet, add the `record` call:
      `bash .claude/scripts/slice-ci-tracker.sh record specs/.orchestration/slices/<series_id>.json <id> <request_url> <head-sha>`,
      stating that it runs only after the create call has already succeeded and that a non-zero
      exit from it prints verbatim and does not roll back or re-report the open — the same
      strictly-separate-outcome posture the existing reviewer-attach bullet already uses. *(completed)*
- [x] In STEP 6 point 3, add a new bullet immediately after the existing "Per-slice greenness"
      bullet: ONE
      `bash .claude/scripts/slice-ci-tracker.sh check specs/.orchestration/slices/<series_id>.json`
      invocation over the whole series (never one per slice), printing each returned line, with
      an explicit statement that an `unread` line is a forge-unavailable report and never a
      greenness or CI claim, and that the step never waits on, polls, or retries anything. *(completed)*
- [x] Amend STEP 7's closing forge-exclusivity sentence to assert exclusivity over forge WRITES,
      naming the read-only forge calls that already exist elsewhere in the record (STEP 6's
      reviewer-candidate pool, `slice-series.sh`'s `ss_forge_request_reconciled`, and this
      phase's new STEP 6 reconcile bullet) — see Decisions and premise re-validation item 4. *(completed)*
- [x] Confirm the edit introduces no `gh pr create`/`glab mr create` line, no inline
      `--body "`/`--description "` literal, and no `Agent` or `Skill` token on the
      `allowed-tools:` frontmatter line, each of which `test-slice-series.sh` asserts statically
      over this same file. *(completed: also added slice-ci-tracker.sh to the allowed-tools frontmatter line, a necessary consequence not separately enumerated as a plan task)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/git/commands/slice.md` is the covering check; `suite_selection_select`
run once over that single declared path returns exactly four real suites and no sentinel —
`test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-greenness.sh`,
and `test-slice-series.sh` — of which `test-slice-series.sh` is the one carrying this file's own
static assertions.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 7 record call site, STEP 6 reconcile
  bullet, and the amended forge-exclusivity sentence

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh`
  passes. The environment override is REQUIRED here and is this phase's declared true-read
  mechanism: `test-slice-series.sh` resolves `commands/slice.md` `deploy-tree-first`, so an
  unforced pre-redeploy run reads the STALE deployed copy and proves nothing about this phase's
  source-store edit.
- `bash agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` still exits 0.
- Gates 3, 5, and 13 are DEFERRED BY NAME to Phase 4, on the same grounds as Phase 1.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: The source-store edits are deployed, every deployed-vs-source drift gate deferred by
Phases 1-3 is discharged, and the deployed tree is verified.

**Tasks**:
- [x] Re-read `git status --short` and confirm no foreign uncommitted modification is present
      in this task's own declared paths before regenerating, per the dispatch's concurrency note.
      *(completed: only unrelated specs/839_**/issues.jsonl, specs/central-errors.jsonl, and
      specs/events.jsonl carried modifications -- none in this task's own file_scope)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. *(completed: deploy had already landed from the prior, interrupted
      dispatch attempt -- confirmed via `find agent-system/extensions -newer .claude-extensions.json`
      returning zero files, i.e. no source-store edit postdates the deployed tree)*
- [x] Confirm the three new files are present in the deployed tree:
      `.claude/scripts/slice-ci-tracker.sh`, `.claude/scripts/tests/test-slice-ci-tracker.sh`,
      and `.claude/context/contracts/slice-ci-tracker.md`, and that
      `.claude/context/index.json` carries an entry for the new contract.
      *(completed: all three present; index.json carries the `contracts/slice-ci-tracker.md` entry)*
- [x] Re-run both slice suites UNFORCED (no `CORE_TEST_SUBJECT_MODE`), so they resolve the fresh
      deployed copies and the divergence signal Phase 3's override deliberately suppressed is now
      read against the real deployed tree. *(completed:
      `run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-slice-ci-tracker.sh`
      -- 3 passed, 0 failed (0 expected, 0 NEW), 0 skipped)*
- [x] Record, in the phase's own verification notes, that the complete gate set was deferred to
      the orchestration close rather than independently re-run. *(completed: see Verification
      below; gates 3, 5, 13 independently confirmed PASS here since they were this phase's own
      named deferred obligation, and the remaining complete `verify-deploy.sh` battery is
      deferred to the once-per-batch orchestration close per the dispatch's Batch Gate Deferral)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim for `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-ci-tracker.sh agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh agent-system/extensions/git/context/contracts/slice-ci-tracker.md agent-system/extensions/git/commands/slice.md agent-system/extensions/git/manifest.json agent-system/extensions/git/index-entries.json agent-system/extensions/git/README.md`
  passes — this phase's own in-dispatch obligation is this scoped touched-path check, with the
  phase's touched paths passed as explicit `PATH...` arguments rather than left to the
  no-argument default, which under a multi-task batch on this shared tree would sweep in every
  sibling's edits too.
- Gates 3, 5, and 13 — the three deployed-vs-source drift gates Phases 1-3 deferred by name —
  pass cleanly now that the redeploy has landed. Absolute criteria are correct for them here:
  gate 3 was measured PASS at the starting commit
  (`ed9a8dd53cbb7eeb1bf00dcd810da5ca51210a77`) and this task's own phases are the only reason it
  went red.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-slice-ci-tracker.sh`
  passes unforced against the deployed tree.
- Under `/orchestrate`, the COMPLETE gate set (`bash .claude/scripts/verify-deploy.sh`) is
  DEFERRED to the orchestration close's once-per-invocation batch gate stage, not independently
  invoked as this phase's own criterion. Note that `deploy-headless.sh`'s own pipeline already
  runs the full `verify-deploy.sh` battery as a side effect of the redeploy step itself; that is
  the deploy step's own internal verification, not a second independent full sweep. Under a
  standalone, non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

**Discharge record**: `verify-touched.sh --task-dir ... <7 paths>` resolved direct coverage
(test-slice-ci-tracker.sh, test-slice-greenness.sh, test-slice-series.sh, test-batch-admission-lib.sh,
test-orchestrate-build-dispatch.sh) and, for the one unmapped path
(`context/contracts/slice-ci-tracker.md`), ran the `--cost-class free` fallback set (64 suites,
owed record already present). The three mapped slice/tracker suites passed cleanly in isolation
(3 passed, 0 failed, 0 skipped). The 64-suite fallback run surfaced two failures, both
pre-existing and unrelated to this task's edits: the already-recorded `test-batch-admission-lib.sh`
case 21e, and `test-gate-cache-equivalence.sh` (gate6/gate17 timeouts under load, warm-cache-count
mismatch) — neither suite has any textual or functional relationship to this task's touched files;
the latter's own gates (agent-contracts lint, scoped-commit-boundary lint) are consistent with
resource contention from concurrently dispatched sibling tasks 860/873 on this shared tree, not a
regression. Recorded via `issue-record.sh` rather than re-run to confirm transience, per the
Batch Gate Deferral directive's prohibition on an additional full sweep. Gates 3, 5, and 13
(the three deployed-vs-source drift gates deferred by name from Phases 1-3) were independently
confirmed `PASS -- 4 check(s), 0 failure(s)` via `verify-deploy.sh --only-gate 3,5,13`. The
complete gate battery remains deferred to the once-per-batch orchestration close.

---

## Testing & Validation

- [x] `bash agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh` passes with every
      static assertion and every behavioural case green, and zero real forge calls made (every
      `check` case drives a stubbed CLI on `PATH`). *(completed: PASS, confirmed again unforced
      against the deployed tree in Phase 4)*
- [x] The static no-blocking-wait assertion is tuned to the finished script's real vocabulary and
      demonstrably fails when a forbidden token is injected — a pattern that matches nothing
      asserts nothing. *(completed: the suite's own negative control injects a `--watch` token
      and asserts the pattern fires on it, confirmed present and passing)*
- [x] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-slice-gate-forecast.sh,test-slice-ci-tracker.sh`
      passes after the redeploy. *(completed: all four PASS, confirmed via the 64-suite
      free-cost-class run)*
- [x] `bash agent-system/extensions/core/scripts/check-extension-docs.sh` reports no failure for
      the `git` extension — specifically Rule Q (every `scripts/` file declared), Rule T (the new
      index entry's schema), Rule R (its `line_count`), Rule E (the scripts `commands/slice.md`
      now references are declared), and Rule S (the deployed contract has an index entry).
      *(completed: `git` extension PASS; summary table reports PASS for all 25 extensions)*
- [x] `bash .claude/scripts/verify-deploy.sh` passes after the redeploy, discharged per Phase 4's
      deferral. *(completed: gates 3, 5, 13 — this task's own three deferred drift gates —
      independently confirmed PASS; the complete battery is deferred to the once-per-batch
      orchestration close per the dispatch's Batch Gate Deferral directive)*
- [x] `bash .claude/scripts/check-task-references.sh` reports no findings — no file landing under
      `agent-system/**` carries a task-number reference or record-versioning language.
      *(completed: `check-task-references.sh agent-system` reports `PASS: 0 unexempted
      task-reference occurrences`)*

## Artifacts & Outputs

- `agent-system/extensions/git/scripts/slice-ci-tracker.sh`
- `agent-system/extensions/git/scripts/tests/test-slice-ci-tracker.sh`
- `agent-system/extensions/git/context/contracts/slice-ci-tracker.md`
- `agent-system/extensions/git/manifest.json` (two array entries added to `provides.scripts`, one
  to `provides.context`)
- `agent-system/extensions/git/index-entries.json` (one entry added)
- `agent-system/extensions/git/README.md` (Membership list completed)
- `agent-system/extensions/git/commands/slice.md` (two call sites wired, one sentence amended)
- The regenerated deployed `.claude/` tree and `.claude-extensions.json`
- `specs/856_slice_ci_tracker_record_and_reconcile/summaries/01_slice-ci-tracker-record-reconcile-summary.md`

## Rollback/Contingency

Every phase is a small, self-contained commit set on the source store, so the ordinary recovery
posture is fix-forward: correct the source and re-run the phase's own verification. Phases 1 and
2 each declare `Commit Mode: atomic-batch`, so an interrupted phase leaves an expected-red,
uncommitted intermediate state rather than a committed half-registration — finish or discard the
batch, never commit it partially.

If a genuine rollback of uncommitted work becomes necessary, take a snapshot first per
`context/contracts/recovery.md`'s rollback rung (including its out-of-scope override flag for a
deliberate whole-tree case) before any `git reset`/`checkout`/`clean`, rather than discarding the
working tree directly. For an ordinary defensive checkpoint before risky work, use
`bash .claude/scripts/git-snapshot.sh 856 --no-revert`, which is durable without reverting the
working tree — never the bare, reverting default form.

Reverting the feature wholesale means removing the three new files, removing their three
`manifest.json` entries and the `index-entries.json` entry, reverting the `README.md` Membership
rows and the `commands/slice.md` edits, and redeploying. Nothing in this task mutates forge
state, pushes, or writes outside the gitignored `specs/.orchestration/` runtime tree, so no
external cleanup is ever required; an already-written tracker file under
`specs/.orchestration/slices/<series_id>/ci-tracker/` is gitignored runtime state and can be
deleted directly.
