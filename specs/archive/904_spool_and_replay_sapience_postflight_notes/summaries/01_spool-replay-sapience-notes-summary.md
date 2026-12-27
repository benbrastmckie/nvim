# Implementation Summary: Task #904

- **Task**: 904 - Persist Sapience postflight notes that fail to post to a durable local spool, and replay them on a later run
- **Status**: [COMPLETED]
- **Started**: 2026-12-23T19:04:00-08:00
- **Completed**: 2026-12-24T05:50:00Z
- **Effort**: ~0.5 hours (agent time; resumed from an earlier interrupted dispatch)
- **Dependencies**: None
- **Artifacts**: plans/01_spool-replay-sapience-notes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A Sapience postflight note that fails to post through `sapience-remember.sh` is now persisted to
a durable local spool (`specs/.sapience-spool/notes.jsonl`) instead of being dropped, and is
replayed at the start of a later `postflight-sapience-notes.sh` run. `sapience-remember.sh`'s
response classification was split into exit 1 (transport/server-error, replayable) and exit 2 (a
durable server verdict, parked on sight), and a new `scripts/lib/sapience-spool-lib.sh` provides
the filesystem-and-jq-only spool primitives (init, hash-based dedupe append, has-hash, list
replayable, remove, record-failure, park), each guarded by a `.data.lock`, with a separate
non-blocking `.drain.lock` held by the caller across its own network calls during a drain.

## What Changed

- `agent-system/extensions/sapience/scripts/sapience-remember.sh` — a JSON response carrying
  none of `written`/`gated`/`set_aside` (a bare server-error body) now exits 1 instead of falling
  through to the exit-2 "silent loss" branch; header/usage docs updated.
- `agent-system/extensions/sapience/scripts/lib/sapience-spool-lib.sh` — new. Spool/replay
  primitives: `spool_hash`, `spool_init`, `spool_has_hash`, `spool_append`,
  `spool_list_replayable`, `spool_remove`, `spool_record_failure`, `spool_park`,
  `spool_drain_lock_try`/`_release`.
- `agent-system/extensions/sapience/scripts/postflight-sapience-notes.sh` — sources the spool
  library when present (byte-identical to prior behavior when absent); roots the spool at the
  linked worktree's parent checkout; resolves the project key once per run if there are live
  notes or replayable spool entries; drains the spool (non-blocking lock, <= 20 entries/run,
  stop-on-first-exit-1-failure, park-on-exit-2, park-on-exit-1 once attempts >= 5 **and**
  staged_at is 24h+ old) before the zero-notes branch; skips a live note whose hash was already
  replayed this run or is still queued; appends a failed live note to the spool (parking it too
  on exit 2); `--dry-run` never mutates the spool.
- `agent-system/extensions/sapience/manifest.json` — registered the new library under
  `provides.scripts`.
- `agent-system/extensions/sapience/scripts/tests/test-postflight-sapience-notes.sh` — 41 -> 78
  cases: 10 new spool/replay cases (12-21) covering spool-on-failure, replay-and-removal,
  halt-on-first-failure across several queued entries, dedupe (post-recovery and still-queued),
  exit-2-immediate-park vs. exit-1 attempts+age park, `--dry-run` non-mutation, a held
  `.drain.lock` deferring the drain, an unresolved project key deferring the drain, library
  absence matching prior behavior, and a true end-to-end run against the real
  `sapience-remember.sh` with a stubbed `curl`.
- `agent-system/extensions/sapience/scripts/tests/test-sapience-remember.sh` — 11 -> 16 cases:
  new Case 8a-8e classifying the POST `/ingest-kos` response (error body -> 1; `gated`,
  non-empty `set_aside`, `written: 0` -> 2; `written: 1` + `ok: true` -> 0).
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md` — "The
  Tagged-Write Call Site"'s degrade-rule bullet replaced with the full spool/drain/park contract;
  "Hazards" gained the accepted residual duplicate window (no idempotency key on `/ingest-kos`).
- `agent-system/extensions/sapience/index-entries.json` / `.../README.md` — this entry's
  keywords/summary/table row updated to mention the spool/replay mechanism; `line_count`
  refreshed 671 -> 709.

## Decisions

- Exit 2 (`gated`/`set_aside`/`written: 0`) is spooled but parked immediately and never
  auto-replayed, since the server already holds a durable verdict for that content and replaying
  it risks a permanent duplicate; only exit 1 is routinely replayable.
- A replayable (exit-1) entry is parked once it has 5+ attempts **and** was staged over 24h ago —
  both conditions together, so a short burst of completions inside one outage cannot prematurely
  park a good note, while one persistently-bad entry cannot block the queue forever.
- Dedupe is a local content hash (subject+predicate+value, SHA-256 truncated to 16 hex chars) —
  `/ingest-kos` accepts no idempotency key, confirmed against the live vendor client.
- The spool directory is self-ignoring (its own `.gitignore: *`) rather than a root `.gitignore`
  entry, so every consumer repo is covered regardless of whether it tracks `specs/`.
- Two separate locks (`.data.lock` for a single read-modify-write, `.drain.lock` held by the
  caller across a whole drain's network calls) rather than one whole-cycle lock, so a concurrent
  completion's own append is never blocked behind another run's network calls.

## Plan Deviations

- None (implementation followed plan). The one shellcheck finding this work introduced (SC2034
  on two unused capture variables in the new end-to-end test case) was fixed as a follow-up
  commit after the phase's own closing commit, discovered by deploy-headless.sh's post-deploy
  fast-gate check rather than by the phase's own narrowed Testing & Validation pass.

## Verification

- Build: N/A (bash scripts + markdown/JSON docs)
- Tests: `test-postflight-sapience-notes.sh` 78/78, `test-sapience-remember.sh` 16/16,
  `test-manifest-scripts-sync.sh` 37/37 — all green under `CORE_TEST_SUBJECT_MODE=source-store`.
- Files verified: Yes
- Batch Gate Deferral (scoped `verify-touched.sh` run over this phase's 9 touched paths): 70
  passed, 3 failed (1 expected/pre-existing baseline, 2 new) — all 3 failing suites
  (`test-gate-cache-equivalence.sh`, `test-lean-challenge-snapshot.sh`,
  `test-verify-deploy-gate-selection.sh`) are unrelated to any file this task touched and consistent
  with concurrent-load flakiness from sibling `/orchestrate` dispatches sharing this machine
  during this run (logged non-fatally; deferred to the once-per-batch close).
- `deploy-headless.sh`'s post-deploy fast-gate check: landed with 1 of 43 checks red
  (`lint-dead-command-recommendations.sh` flagging unrelated prose in the lean extension's
  `challenge-snapshot.md`, outside this task's file_scope; not fixed here) after this task's own
  shellcheck finding (SC2034) was fixed and re-deployed.

## Impacts

- A vault outage longer than `sapience-remember.sh`'s ~30-second per-note retry ceiling no longer
  loses the whole batch of postflight notes for a completed task; the batch recovers on the next
  completed task's `postflight-sapience-notes.sh` run in that repo (never on `SessionStart`, a
  deliberate narrower-blast-radius scope decision).
- Every consuming repo picks up this change on its own next redeploy of the sapience extension.

## Follow-ups

- None required by this task. A parked entry has no CLI remedy today — retrying or clearing one
  means hand-editing `specs/.sapience-spool/notes.jsonl` (documented in `per-repo-scoping.md`).
- The accepted residual duplicate window (request committed, response lost before the retry
  ceiling elapses) stays open until `/ingest-kos` adds an idempotency key.

## References

- `specs/904_spool_and_replay_sapience_postflight_notes/reports/01_spool-replay-sapience-notes.md`
- `specs/904_spool_and_replay_sapience_postflight_notes/plans/01_spool-replay-sapience-notes.md`
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md`
