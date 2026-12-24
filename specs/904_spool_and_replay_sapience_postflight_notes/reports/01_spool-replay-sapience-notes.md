# Research Report: Task #904

**Task**: 904 - Persist Sapience postflight notes that fail to post to a durable local spool, and replay them on a later run
**Started**: 2026-12-23T18:40:00Z
**Completed**: 2026-12-24T02:47:00Z
**Effort**: medium (one new shell library, two call-site edits, one domain-doc update, extended test coverage)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/sapience/scripts/sapience-remember.sh`, `postflight-sapience-notes.sh`, `sapience-tag-pending.sh`, `lib/sapience-api-lib.sh`, `context/project/sapience/domain/per-repo-scoping.md`, `scripts/tests/test-postflight-sapience-notes.sh`, `scripts/tests/test-sapience-remember.sh`
- Codebase (core, pattern precedent): `agent-system/extensions/core/scripts/lib/central-log-lib.sh`
- Vendor client (live, auto-updated 2026-12-22): `~/.sapience/mcp.py`, `~/.sapience/extract_local.py`
- Repository `.gitignore` conventions for machine-local runtime state
**Artifacts**:
- `specs/904_spool_and_replay_sapience_postflight_notes/reports/01_spool-replay-sapience-notes.md` (this report)
**Standards**: report-format.md, subagent-return.md, return-metadata-file.md

## Executive Summary

- **The idempotency-key question is settled: `/ingest-kos` accepts no idempotency key today.**
  A full-text search of the auto-updated vendor client (`~/.sapience/mcp.py`, v434, last updated
  2026-12-22 — current as of this research) finds no `idempotency`, `client_ko_id`, or
  `request_id`-shaped field anywhere a KO body is constructed for `/ingest-kos`, across all three
  call sites that build one (`sapience_remember`'s MCP tool body, `wrapup_text`'s
  `source: "mcp-wrapup"` body, and `extract_local.py`'s own `post_kos()`/`_strip_meta()` path).
  The vendor's own content-hash dedupe (`_ko_hash()` = `sha256(subject\x1fpredicate\x1fobject_value)[:16]`)
  is explicitly **client-local only** — `_strip_meta()` strips it before every POST, so the server
  never sees it and cannot use it to dedupe either. **Recommendation: content-hash dedupe**,
  mirroring this exact vendor convention, is the mechanism — not a passed idempotency key (does
  not exist) and not a server-side sent-ledger (no such API).
- **New shared logic belongs in a brand-new lib file, not `sapience-api-lib.sh`.** The spool/replay
  feature needs zero HTTP helpers of its own: replay re-invokes the unchanged
  `sapience-remember.sh` CLI with saved arguments, exactly like the live path does today. Since
  `sapience-api-lib.sh` is an HTTP-helper library and `sapience-remember.sh` does not source it
  (and wiring it in is explicitly out of this task's scope per the dispatch), the research
  recommendation is a new `scripts/lib/sapience-spool-lib.sh`, sourced only by
  `postflight-sapience-notes.sh` — never by `sapience-remember.sh`, which needs no behavioral
  change at all under this design.
- **Spool ownership sits in `postflight-sapience-notes.sh`, not `sapience-remember.sh`.**
  `sapience-remember.sh`'s own header already states it is "a general-purpose write primitive
  with other future callers" that deliberately does not enforce caller-side policy (the 3-8-note
  ceiling is enforced one layer up, by design). The spool/replay/dedupe policy is exactly that
  shape of caller-side concern, and `postflight-sapience-notes.sh` already owns the per-note
  degrade classification this feature extends.
- **Storage location: `specs/.sapience-spool.jsonl` + `specs/.sapience-spool.lock`**, a repo-root,
  gitignored, `flock`-guarded JSONL ledger — structurally identical to the core extension's own
  `specs/central-errors.jsonl` + `specs/.central-errors.lock` pattern (found in
  `central-log-lib.sh`), which is a closer, in-repo, pure-bash precedent than the dispatch's own
  pointer to `sapience-tag-pending.sh`'s vendor-mirroring Python-style lock. **Not** under
  `.claude/**` (disposable, redeployed, would silently lose queued notes) and **not** under the
  completed task's own `specs/{NNN}_{SLUG}/` directory (the spool must survive across different
  tasks' completions, since the outage that stranded the notes is repo-wide, not task-scoped).
- **`--dry-run` must never drain the spool.** `sapience-remember.sh --dry-run` unconditionally
  exits 0 without a network call; if replay ran under `--dry-run` and treated that exit as
  confirmation, it would delete queued notes that were never actually sent. This is a concrete
  correctness hazard the plan must close, not an edge case to discover during implementation.
- Every extension write path already runs through `sapience-remember.sh`'s own retry; this task
  adds persistence and replay **above** that retry, not a replacement for it.

## Context & Scope

Scope: the extension-owned surfaces named in the dispatch's FILE SCOPE
(`agent-system/extensions/sapience/scripts/sapience-remember.sh`,
`scripts/postflight-sapience-notes.sh`, `scripts/lib/`, `scripts/tests/`, and
`context/project/sapience/domain/per-repo-scoping.md`). Explicitly out of scope: the vendor-owned
`~/.sapience/mcp.py`/`extract_local.py` (read-only research target to answer the idempotency-key
question) and any change to the vault's own API.

Constraint carried forward from the dispatch, verified rather than assumed: a write through
`/ingest-kos` is permanent (no delete API) and the replay design must not create duplicate,
permanent, unreviewed knowledge objects as a result of retrying.

Settled scope decision carried forward unchanged: the replay drain runs only at the start of each
`postflight-sapience-notes.sh` invocation (task-completion boundary), never on `SessionStart`.

## Findings

### Codebase Patterns

**`sapience-remember.sh` (`agent-system/extensions/sapience/scripts/sapience-remember.sh:302-323`)**
already retries transient failures (`curl --retry 3 --retry-delay 1 --retry-connrefused`, ~30s
ceiling per note) and documents, in its own header (lines 302-306), exactly the gap this task
closes: "the caller in postflight-sapience-notes.sh makes one call per note and does not re-queue
a failure." Its exit-code contract is unchanged by this design: `0` on `written >= 1` or
`--dry-run`; `1` on bad args/unresolvable slug/no token/curl transport failure/non-JSON response;
`2` on a silent-loss response shape (`gated`, `set_aside`, or `written == 0`).

**`postflight-sapience-notes.sh` (`:272-319`)** owns the per-note loop, the producer-schema-
violation skip (missing `subject`/`value` — never reaches `sapience-remember.sh` at all, and must
never reach the spool either, since there is nothing retryable about malformed input), and the
existing degrade rule: a non-zero `sapience-remember.sh` exit is mirrored by one
`infrastructure/transport unavailable` issue row and the loop continues. This degrade rule is the
exact point the spool-write must hook into: on `remember_rc != 0` for a note that DID have valid
`subject`/`value` (i.e., `sapience-remember.sh` was actually invoked), append the note to the
spool **in addition to** the existing issue-record mirror, rather than instead of it.

**`sapience-tag-pending.sh` (`:179-257`)** is genuine local prior art for a load-mutate-rewrite
cycle under a blocking exclusive lock (`flock -x 9` on `~/.sapience/.ledger.lock`, held for the
WHOLE cycle, not per-record) with an atomic `tmp.$$` + `mv` rewrite at mode `0600` — the dispatch's
own pointer to this file is accurate prior art for the shape of the operation, but it is a vendor-
homedir-scoped pattern (the lock and ledger both live in `~/.sapience/`, outside any repository).

**`central-log-lib.sh` (`agent-system/extensions/core/scripts/lib/central-log-lib.sh:203-219`)**
is a closer match for THIS feature's actual storage shape: a `specs/`-rooted JSONL file guarded by
`flock -x 201 ... 201> "<specs>/.central-errors.lock"`, in pure bash, already living in this exact
codebase (not a vendor file to mirror by analogy). It only appends (never removes/rewrites), so it
is not a complete template, but its `specs/<name>.jsonl` + `specs/.<name>.lock` naming and its
flock idiom are the most directly reusable local precedent for this feature's lock file. Combined
with `sapience-tag-pending.sh`'s atomic rewrite-on-mutation shape, the two together cover the full
needed operation: lock once, read-all, drain+rewrite, append, atomic replace.

**`sapience-api-lib.sh`** (`scripts/lib/sapience-api-lib.sh`) is the extension's only existing
`scripts/lib/` file. It is sourced today by `sapience-retrieve.sh`, `sapience-vault-read.sh`,
`sapience-publish.sh`, and `sapience-project-bind.sh` — confirmed by direct `grep`, matching the
dispatch's own pointer. `sapience-remember.sh` does not source it. The dispatch flagged "wiring
the writer onto the lib" as a decision this research must make explicitly. **Finding: it does not
need to be made**, because this feature's logic is not HTTP-helper logic at all — replay is a
shell-out to the unchanged `sapience-remember.sh` binary, never a raw `curl`/`sapience_post` call.
Nothing about this feature needs `sapience-api-lib.sh`'s host/token resolution or its
`sapience_post`/`sapience_get` helpers. The dispatch's named "larger change to a permanent-write
path" is therefore avoidable entirely, not merely deferrable.

### Idempotency-Key Research (dispatch-mandated, verified rather than assumed)

The dispatch explicitly forbids assuming `sapience-remember.sh`'s documented tradeoff (no
idempotency key; a lost-response race can duplicate a note) is still accurate, and requires
re-verifying against the live vault/vendor client before choosing a dedupe mechanism. This was
checked directly rather than inferred from the existing comment:

- `grep -n "idempot\|client_ko_id\|dedupe_key\|request_id\|Idempotency" ~/.sapience/*.py` returns
  no hit relevant to `/ingest-kos` (the one `idempotentHint` hit in `mcp.py:1479` is an MCP tool
  *annotation* for the protocol's own read-only/idempotent-tool metadata, unrelated to KO
  deduplication).
- `~/.sapience/extract_local.py:408-411` defines `_ko_hash(k)` — `sha256(subject + '\x1f' +
  predicate + '\x1f' + object_value)[:16]` — used exclusively for the **client-local**
  `pending_kos.jsonl` staging queue's own dedupe (`_queue_add`, `:463-476`).
- `extract_local.py`'s posting path (`_review_local` → `_strip_meta(r)`) strips exactly the
  `_hash`/`_staged_at` bookkeeping fields before every `POST /ingest-kos` call — the hash never
  reaches the server, confirming the server has no visibility into this dedupe key and therefore
  cannot be using it (or any other client-supplied key) to deduplicate on its own side.
- `~/.sapience/update.log` confirms `mcp.py` was auto-updated as recently as 2026-12-22 and
  reported "current" on 2026-12-23 (today), so this is not a stale read of an old client version.

**Conclusion**: no idempotency key exists on this endpoint today. The dispatch's three named
options collapse to one live choice — **content-hash dedupe**, implemented as a local sent-state
ledger keyed by the identical `_ko_hash()` formula the vendor already trusts for this exact
purpose. This is not a new invention; it is reusing a convention the vault's own ecosystem already
relies on for the same problem (avoiding a duplicate KO from a record that might get processed
twice).

### Design Recommendation (for the planning phase)

This research recommends the following concrete shape; the plan should treat it as the starting
design rather than re-deriving it from the open questions:

1. **New file**: `agent-system/extensions/sapience/scripts/lib/sapience-spool-lib.sh`. Pure
   filesystem/jq logic, no HTTP, no `set -e`/`-u` at file scope (matching `sapience-api-lib.sh`'s
   own sourcing-safety convention). Exposes something like `spool_path`, `spool_append <json-note>`,
   `spool_drain <remember_bin> [--dry-run]` (returns replay results, never mutates the file under
   `--dry-run`), each entry carrying the full `sapience-remember.sh` argument set plus a
   `_hash` (the `_ko_hash()` formula), `_staged_at`, `_attempts`, and `_last_error`.
2. **Storage**: `specs/.sapience-spool.jsonl` (data) + `specs/.sapience-spool.lock` (flock, held
   for the whole load-drain-append-rewrite cycle per invocation, mirroring
   `sapience-tag-pending.sh`'s whole-cycle lock discipline and `central-log-lib.sh`'s
   `specs/.<name>.lock` naming). Repo-root-scoped (resolved from `PROJECT_ROOT`, exactly as
   `postflight-sapience-notes.sh` already resolves it today) — **not** task-directory-scoped,
   because the spool must outlive and span every task's own completion.
3. **Call-site change** (`postflight-sapience-notes.sh`): at the very start of the script (before
   the current task's own note loop), drain the spool — for each entry, re-invoke
   `sapience-remember.sh` with its saved arguments; on `written >= 1` (exit 0), remove the entry;
   on failure, increment `_attempts` and leave it queued, recording an
   `infrastructure/transport unavailable` issue row exactly as today. In the existing per-note
   loop, on `remember_rc != 0` for a note that reached `sapience-remember.sh` at all (i.e., passed
   the existing subject/value presence check), additionally append it to the spool via
   `spool_append` before continuing — never for a producer-schema-violation skip, which is not
   retryable and already classified separately.
4. **Dedupe**: before appending a new failure to the spool, skip the append if an entry with the
   identical `_hash` is already queued (defends against appending the same content twice within
   one run). This is a belt-and-suspenders local check; it does not and cannot fully close the
   "sent but response lost" race named in `sapience-remember.sh`'s own header — that race is a
   pre-existing, already-accepted tradeoff this task does not have the means to close (no
   idempotency key exists), and the spool does not make it worse on the FIRST attempt — only a
   bounded replay-attempt ceiling (below) keeps it from compounding across many retried runs.
5. **`--dry-run` correctness (load-bearing, not optional)**: `postflight-sapience-notes.sh
   --dry-run` must skip the drain-removal step entirely — it may print what it WOULD replay, but
   must never delete a spooled entry on a `--dry-run` "success," because `sapience-remember.sh
   --dry-run` always exits 0 without ever contacting the server. Treating that exit as
   confirmation would silently destroy queued, never-actually-sent notes. This must be an explicit
   test case (see Verification below), not an implicit assumption.
6. **Bounded replay ceiling (recommended, not dispatch-mandated)**: cap `_attempts` (suggest 5) so
   a permanently-failing entry (e.g., content the server's noise gate reliably gates) does not
   silently retry forever on every future task completion in the repository. On crossing the cap,
   stop auto-retrying that entry but keep it queued (never silently drop it — the whole point of
   this task is zero silent loss) and emit one escalated issue row naming it for manual attention.
   This is a judgment call the plan should confirm or override, not a hard requirement extracted
   from the dispatch text.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/sapience/manifest.json`'s `provides.scripts` array lists every
  deployed script/lib/test file by exact relative path (confirmed via `jq '.provides.scripts'`).
  A new `lib/sapience-spool-lib.sh` (and any new test file, if a dedicated suite is added rather
  than extending the existing one) must be added to this array or it will not be copied into
  `.claude/scripts/` on deploy. This file is **not owned** by this task's declared file_scope and
  is **not a generator** in the usual "regenerated from a source" sense — it is a hand-maintained
  manifest whose own `provides.scripts` array must be hand-edited to add each new path. Flagged
  here as a required companion edit, proposed into `proposed_file_scope` below.
- The repository root `.gitignore` has no entry for the new spool data/lock files and needs one.
  This is also outside the declared file_scope and is proposed below. No other generated surface
  (TODO.md, state.json, index.json, etc.) is implicated by this change.

## Recommendations

- Site new spool/replay logic in a new `scripts/lib/sapience-spool-lib.sh`, sourced only by
  `postflight-sapience-notes.sh`. Do not wire `sapience-remember.sh` onto `sapience-api-lib.sh`
  for this feature — it is unnecessary, and the dispatch's own pointer already flagged that wiring
  as riskier than it looks for a permanent-write path.
- Implement dedupe via content-hash (`_ko_hash()`'s exact formula), not a passed idempotency key
  (confirmed not to exist) and not a server-side ledger (no such API exists to query against).
- Store the spool at `specs/.sapience-spool.jsonl` + `specs/.sapience-spool.lock`, gitignored,
  repo-root-scoped, flock-guarded for the whole drain-and-append cycle per invocation — mirroring
  `central-log-lib.sh`'s bash flock idiom and `sapience-tag-pending.sh`'s atomic tmp+mv rewrite.
- Treat `--dry-run` propagation into the drain path as a correctness requirement with its own test
  case, not an afterthought: a dry-run must never remove a spooled entry.
- Add a bounded replay-attempt ceiling with an escalation issue row, to keep a permanently-failing
  note from retrying forever while still never silently dropping it.
- Extend `test-postflight-sapience-notes.sh` (not `test-sapience-remember.sh`, whose subject script
  is unchanged by this design) with cases for: spool-on-failure (a failed note appears in the
  spool file with the right fields), replay-with-dedupe (a pre-seeded spool entry is replayed and
  removed on stubbed success, left queued with `_attempts` incremented on stubbed failure),
  dry-run-never-mutates-spool, and the replay-ceiling escalation.
- Update `context/project/sapience/domain/per-repo-scoping.md`'s "The Tagged-Write Call Site"
  section (the dispatch's own declared in-scope doc) to document the spool/replay addition to the
  degrade rule, and add a short new subsection analogous to the existing "There is no delete API"
  Hazards entries, naming the accepted residual duplicate-risk window explicitly (pre-existing,
  not newly introduced, not newly closable).

## Decisions

- **No idempotency key is passed to `/ingest-kos`**: none exists on this vault as of this
  research (verified live against the current, auto-updated vendor client, not assumed from the
  pre-existing code comment).
- **Dedupe mechanism: local content-hash**, reusing the vendor's own `_ko_hash()` formula rather
  than inventing a new one.
- **New shared logic lives in a new `scripts/lib/sapience-spool-lib.sh`**, not in
  `sapience-api-lib.sh` and not inline-duplicated into both `sapience-remember.sh` and
  `postflight-sapience-notes.sh` — `sapience-remember.sh` needs no change at all under this
  design.
- **Spool is repo-root-scoped** (`specs/.sapience-spool.jsonl`), not task-directory-scoped,
  because the outage this task defends against is repo-wide, not bound to one task.
- **Spool is gitignored**, unlike `specs/central-errors.jsonl`/`specs/events.jsonl` (which are
  deliberately committed durable logs). The spool is a transient work queue whose entries are
  removed once successfully replayed, not an audit trail meant to be read later, and it may carry
  pending personal finding text that should not sit in git history while unposted — the closer
  analogy is `~/.sapience/pending_kos.jsonl` (never git-tracked at all) than
  `specs/central-errors.jsonl`. This diverges from the one in-repo `specs/*.jsonl` precedent that
  IS committed, so it is called out here as an explicit decision for the plan to ratify or
  override, not an unexamined default.

## Risks & Mitigations

- **Residual duplicate-write risk is pre-existing and not fully closable.** The lost-response race
  `sapience-remember.sh`'s own header already accepts (request lands on the server, response is
  lost before `--max-time` elapses, client sees a transport failure) still exists for a *spooled*
  retry exactly as it does for a live call today. Spooling does not make the FIRST retry riskier
  than today's existing retry already is; a bounded replay-attempt ceiling (recommended above)
  keeps it from compounding across many future retried runs of a permanently-failing note. No
  design available to this task (no idempotency key, no delete API, no query-before-write
  deduplication guaranteed reliable against ranking/matching noise) closes this residual risk
  completely — it is accepted, and should be stated as such in the updated domain doc rather than
  implied away.
- **`--dry-run` draining a spool based on a fake success signal** is a concrete, easily-missed
  correctness bug (see Design Recommendation #5) — mitigated by making it an explicit named test
  case rather than an implementation detail.
- **Concurrent `postflight-sapience-notes.sh` invocations in the same repository** (two
  overlapping `/orchestrate` completions) could race on the spool file without the flock — fully
  mitigated by the whole-cycle `flock` recommended above, following `sapience-tag-pending.sh`'s
  own precedent for exactly this hazard class (its header cites Ari Sklar #8, 2026-09-19, for the
  un-locked version of this exact bug).
- **Manifest/`.gitignore` edits fall outside the dispatch's declared file_scope.** Mitigated by
  surfacing both explicitly in `proposed_file_scope` below rather than silently assuming they are
  out of reach; `state.json`'s `file_scope` additions are additive-only and never auto-remove
  anything the task already declared.

## Context Extension Recommendations

- **Topic**: gitignored-but-not-ephemeral "work queue" class of runtime state.
- **Gap**: `context/standards/orchestrator-runtime-files.md`'s Class Table (core extension,
  referenced by `.gitignore`'s own comments) currently distinguishes "disposable per-cycle
  scratch" from "durable machine-local state" (the deploy ledger, the gate cache) but has no
  named row for a *queue whose entries are drained and removed over time* (this spool;
  `~/.sapience/pending_kos.jsonl` is the vendor's own analog, but it lives outside any
  repository). A future reader deciding where to put the next such queue would benefit from one
  more named class in that table.
- **Recommendation**: out of this task's own scope (the table lives in the core extension, not
  sapience), but worth a follow-up note the next time that core document is touched — not
  something this research report's own edit scope should attempt directly.

## Appendix

### Search Queries / Commands Used

- `grep -rni spool agent-system/extensions/sapience/` (confirmed: no existing spool mechanism)
- `grep -n "idempot\|client_ko_id\|dedupe_key\|request_id\|Idempotency" ~/.sapience/*.py`
- `grep -n "_ko_hash\|_hash\b" ~/.sapience/extract_local.py`
- `grep -n "ingest-kos\|ingest_kos" ~/.sapience/mcp.py`
- `jq '.provides.scripts' agent-system/extensions/sapience/manifest.json`
- `grep -rln "flock" agent-system/extensions/core/scripts/*.sh agent-system/extensions/core/scripts/lib/*.sh`
- Direct reads: `sapience-remember.sh`, `postflight-sapience-notes.sh`, `sapience-tag-pending.sh`,
  `lib/sapience-api-lib.sh`, `central-log-lib.sh`, `per-repo-scoping.md`,
  `test-sapience-remember.sh`, `test-postflight-sapience-notes.sh` (headers/case list),
  `~/.sapience/mcp.py` (lines 1550-1640), `~/.sapience/extract_local.py` (lines 400-480,
  1170-1229), `~/.sapience/update.log` (tail).

### References

- `agent-system/extensions/sapience/scripts/sapience-remember.sh`
- `agent-system/extensions/sapience/scripts/postflight-sapience-notes.sh`
- `agent-system/extensions/sapience/scripts/sapience-tag-pending.sh`
- `agent-system/extensions/sapience/scripts/lib/sapience-api-lib.sh`
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md`
- `agent-system/extensions/sapience/scripts/tests/test-postflight-sapience-notes.sh`
- `agent-system/extensions/sapience/scripts/tests/test-sapience-remember.sh`
- `agent-system/extensions/core/scripts/lib/central-log-lib.sh`
- `agent-system/extensions/sapience/manifest.json`
- `~/.sapience/mcp.py`, `~/.sapience/extract_local.py`, `~/.sapience/update.log` (vendor-owned,
  research-only; never edited)
