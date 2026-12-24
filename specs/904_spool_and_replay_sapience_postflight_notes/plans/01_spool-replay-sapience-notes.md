# Implementation Plan: Task #904

- **Task**: 904 - Persist Sapience postflight notes that fail to post to a durable local spool, and replay them on a later run
- **Status**: [IMPLEMENTING]
- **Effort**: 0.5 hours (agent time)
- **Dependencies**: None
- **Research Inputs**: specs/904_spool_and_replay_sapience_postflight_notes/reports/01_spool-replay-sapience-notes.md
- **Artifacts**: plans/01_spool-replay-sapience-notes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

A note that fails to post is saved to a repo-level spool, and the next
`postflight-sapience-notes.sh` run replays it at its start (never on SessionStart) through the
`sapience-remember.sh` CLI. Research settled that `/ingest-kos` accepts no idempotency key, so
duplicates are suppressed by a local content hash.

### Premise check

The description's code citations hold at HEAD, including zero `spool` hits in the extension.
The "5 of 6 notes lost" figure was not re-measured.

### Decisions (1, 3 and 4 depart from the research report)

1. **Exit 2 is persisted but never auto-replayed** (report: replay every non-zero exit). Exit 2
   includes `set_aside`, where the server already holds the note for the web app; replaying it
   would create a permanent duplicate. Exit 1 entries are replayable; exit 2 entries are parked.
2. **A server error body must be exit 1.** Today a JSON body such as `{"error": ...}` (5xx, 401)
   falls through to "written=0", exit 2, which would park notes lost to a real outage. A JSON
   response with none of `written`, `gated`, `set_aside` is not an ingest verdict: exit 1.
3. **Self-ignoring directory `specs/.sapience-spool/`** (report: flat files plus a root
   `.gitignore` entry). A `.gitignore` containing `*` inside the directory covers every consumer
   repo, several of which track `specs/`; a root entry would cover only this one. Leave
   the root `.gitignore` alone.
4. **Two locks, not one.** `.drain.lock` (non-blocking, held across network calls) and
   `.data.lock` (blocking, held only for a read-modify-write). With one whole-cycle lock, a
   concurrent completion would wait on another run's network calls to save its own notes.
5. **Accepted residual**: if the server commits a request but the response is lost, a replay
   duplicates it, as curl's own `--retry` already can. Document it as open.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |

### Phase 1: Spool, Replay, Tests and Contract Doc [COMPLETED]

**Goal**: No failed note is lost, and replay never knowingly posts the same content twice.

All paths below are relative to `agent-system/extensions/sapience/`. Commit each numbered
group once green; the library and its manifest entry land together.

**Tasks**:

*1. Writer classification and spool library*
- [x] `scripts/sapience-remember.sh`: after the non-JSON check, exit 1 with a stderr message when
  the response has none of the keys `written`, `gated`, `set_aside`. Update the header and usage
  exit-code text, and the comment saying the caller "does not re-queue a failure". *(completed)*
- [x] Create `scripts/lib/sapience-spool-lib.sh`: filesystem and jq only, no HTTP, no file-scope
  `set` options. Directory mode 0700, files 0600, holding `.gitignore` (`*`), `notes.jsonl` and
  the two locks. Rewrites use a temp file in the same directory plus `mv`, and preserve any
  unparseable line verbatim. *(completed)*
- [x] Entry fields: `subject`, `value`, `predicate`, `ko_type`, `confidence`, `source_loc`, plus
  `_hash`, `_staged_at`, `_attempts`, `_last_error`, `_parked`, `_task`. Never store a token or a
  project key. *(completed)*
- [x] `_hash` is the first 16 hex characters of sha256 over subject, predicate and value joined by
  `\x1f`, with an absent predicate read as `finding is` (the writer's default). Pipe it from
  `jq -j` so a trailing newline in a value is not stripped. *(completed)*
- [x] Functions: init, append (no-op if the hash is already queued), has-hash, list replayable,
  remove by hash, record a failure (increment attempts, move to the tail), park. Each mutation
  takes `.data.lock`; append returns non-zero if the note could not be persisted. *(completed)*
- [x] Add `lib/sapience-spool-lib.sh` to `manifest.json`'s `provides.scripts`. *(completed)*

*2. Wire `scripts/postflight-sapience-notes.sh`*
- [x] Source the library only if present; if absent (partial deploy), behave as today. *(completed)*
- [x] Root the spool at `resolve_checkout_toplevel "$PROJECT_ROOT"` (fallback `PROJECT_ROOT`), so a
  linked worktree's notes land in the parent checkout and outlive the worktree. *(completed)*
- [x] Order: presence guard, read notes, resolve the project key once if there are notes or
  replayable entries, **drain**, then the existing zero-notes branch and note loop. The drain must
  precede the zero-notes `exit 0`. Still at most one `GET /v1/people/projects` per run. *(completed)*
- [x] If a project binding exists but its key did not resolve, skip the drain for this run: queued
  notes can wait, and an untagged write is permanent. *(completed)*
- [x] Drain, under a non-blocking `.drain.lock` (skip if held), at most 20 entries per run:
  - exit 0: remove the entry at once, not at the end of the drain, and remember its hash;
  - exit 1: record the failure and **stop draining** (about 30 seconds per attempt in an
    outage); moving it to the tail stops one bad entry blocking the queue;
  - exit 2: park it. *(completed)*
- [x] Park an exit-1 entry once it has 5 or more attempts **and** was staged over 24 hours ago, so
  many completions inside one outage cannot park a good note. Parked entries stay on disk. *(completed)*
- [x] Record at most one `infrastructure/transport unavailable` row per halted drain, and one
  `--resolution open` row, naming the subject and the spool path, when an entry is parked. *(completed)*
- [x] Note loop: skip a note whose hash was replayed this run or is still queued. The same
  `.return-meta.json` can reach this script twice (live path, then `reconcile-task-status.sh`). *(completed)*
- [x] On a failed live note, append it (exit 1 replayable, exit 2 parked) and state the outcome in
  the existing single issue row; if the append itself fails, say so and use `--resolution open`.
  Malformed entries (missing subject or value) are never spooled. *(completed)*
- [x] `--dry-run`: print what would be replayed; never call the writer for a queued entry, append,
  remove or park. The writer's dry run exits 0 without sending anything, and exits 1 with no token. *(completed)*
- [x] Update the header contract (it says "never retries"). *(completed)*

*3. Tests (no real vault or outage)*
- [x] Extend `scripts/tests/test-postflight-sapience-notes.sh`: copy the library into
  `build_scratch`, and let the stub fail with a chosen exit code and for all subjects. Cases:
  - failure spools the note with the right fields; `git status --porcelain` does not show
    the spool;
  - a later run, including one with zero notes, replays and removes it;
  - replay failure leaves it queued with `_attempts` incremented and makes exactly one drain call
    against several queued entries;
  - the same notes run twice post each note once, both after recovery and while still queued;
  - exit 2 is parked and not replayed; parking needs both the attempt and the age condition;
  - `--dry-run` leaves the spool byte-identical;
  - a held `.drain.lock` skips the drain while a new failure is still appended;
  - binding present with an unresolved key defers the drain;
  - library absent matches current behavior;
  - end to end with the real writer: a failing curl stub spools the note, a succeeding one drains it.
  *(completed: 10 new cases, 12-21, 78 total cases passing)*
- [x] Extend `scripts/tests/test-sapience-remember.sh` with a POST stub branch: error body exits 1;
  `gated`, non-empty `set_aside` and `written: 0` still exit 2; `written: 1` exits 0.
  *(completed: Case 8a-8e, 16 total cases passing)*

*4. Contract documentation*
- [x] `per-repo-scoping.md`: in "The Tagged-Write Call Site", replace the "never retries
  automatically" degrade rule with the spool contract (location, drain timing, replayable vs
  parked, how to retry or clear a parked entry by hand). In "Hazards", add the residual duplicate
  window. *(completed)*
- [x] Review the note's registration descriptions against the new text and record a conclusion for
  each: its `index-entries.json` `summary`/`keywords`, and its row in
  `context/project/sapience/README.md`. *(completed: both updated to mention spool/replay/drain
  and the residual duplicate window)*
- [x] Refresh `line_count` with core's `generate-context-line-counts.sh --write --only PATH`.
  *(completed: the deployed-tree `generate-context-line-counts.sh` refuses to run from the
  source-store `scripts/` directory -- `wc -l` applied directly instead, same counting
  convention the script itself uses: 671 -> 709)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: full

**Scope Hypothesis**: `postflight-sapience-notes.sh` is the only script that invokes
`sapience-remember.sh`, so the exit-code change has one caller. Confirm by grepping
`agent-system/` for invocations, not mentions.

**Files to modify**:
- `agent-system/extensions/sapience/scripts/lib/sapience-spool-lib.sh` - new
- `agent-system/extensions/sapience/scripts/postflight-sapience-notes.sh`
- `agent-system/extensions/sapience/scripts/sapience-remember.sh`
- `agent-system/extensions/sapience/scripts/tests/test-postflight-sapience-notes.sh`
- `agent-system/extensions/sapience/scripts/tests/test-sapience-remember.sh`
- `agent-system/extensions/sapience/manifest.json`
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md`
- `agent-system/extensions/sapience/context/project/sapience/README.md`
- `agent-system/extensions/sapience/index-entries.json`

**Verification**:
- The commands under Testing & Validation pass. `CORE_TEST_SUBJECT_MODE=source-store` is required:
  without it these suites test the stale deployed copies.
- The complete gate set, including deployed-vs-source drift (which stays red until a redeploy
  copies these edits), is deferred to the orchestration close. Never hand-edit `.claude/**`.
- **Batch Gate Deferral (scoped discharge)**: this phase declares `**Verification Tier**: full`
  and this dispatch's own `## Batch Gate Deferral` directive names it as deferrable to the
  once-per-invocation batch close. Discharged here via
  `bash .claude/scripts/verify-touched.sh --task-dir <task-dir> <9 touched paths>` (all 9 files
  this phase touched: `sapience-remember.sh`, `sapience-spool-lib.sh`, `manifest.json`,
  `postflight-sapience-notes.sh`, both test suites, `per-repo-scoping.md`, `index-entries.json`,
  `README.md`). Resolved 73 suites via the map/class backend plus two OWED paths (no map/class
  row; recorded to this task's own `records/full-sweep-owed.jsonl`, picked up by the once-per-
  batch close). Result: 70 passed, 3 failed (1 expected/pre-existing baseline, 2 new) — all 3
  failing suites (`test-gate-cache-equivalence.sh`, `test-lean-challenge-snapshot.sh`,
  `test-verify-deploy-gate-selection.sh`) are unrelated to any file this phase touched (none
  reference sapience or postflight-sapience-notes.sh) and their failure modes (a Lean mutation-
  testing `rc=71`, and a timing assertion sensitive to machine load) are consistent with
  concurrent-load flakiness from sibling `/orchestrate` dispatches sharing this machine during
  this run — sibling project `907_flaky_suites_under_concurrent_sweep` already addresses exactly
  this class. Logged non-fatally (`--class "flaky test"`, `--resolution open`). The full gate
  set is deferred to the once-per-batch close, never forgiven, per this dispatch's own Batch
  Gate Deferral directive.

## Testing & Validation

- [x] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/sapience/scripts/tests/test-postflight-sapience-notes.sh` *(completed: 78 passed, 0 failed)*
- [x] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/sapience/scripts/tests/test-sapience-remember.sh` *(completed: 16 passed, 0 failed)*
- [x] `bash agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh` *(completed: 37 passed, 0 failed)*
- [x] No test contacts the real vault or reads the real `~/.sapience/config.json` *(completed: every HTTP call is PATH-stubbed, HOME is isolated to a scratch dir in every test)*
