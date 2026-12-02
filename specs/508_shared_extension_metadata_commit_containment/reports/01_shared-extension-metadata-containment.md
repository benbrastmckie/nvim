# Research Report: Task #508

**Task**: 508 - Where does shared extension metadata (index-entries.json) belong in the
Containment model, and how do the repo-wide `--write` sync tools avoid sweeping a concurrent
sibling's unrelated entries into one task's commit
**Started**: 2026-12-02T00:00:00Z
**Completed**: 2026-12-02T00:00:00Z
**Effort**: ~2.5 hours (research)
**Dependencies**: manifest_registration_dropped_from_phase_commit (archived, re-derived below)
**Sources/Inputs**: - Codebase (`agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`,
  `generate-context-line-counts.sh`, `sync-manifest-scripts.sh`, `git-commit-phase.sh`,
  `git-commit-scoped.sh`, `orchestrate-cycle-postflight.sh`), test suites
  (`test-engine-written-state-paths-lib.sh`, `test-manifest-scripts-sync.sh`), the archived
  manifest-half record's report/summary, `context/standards/git-staging-scope.md`
**Artifacts**: - specs/508_shared_extension_metadata_commit_containment/reports/01_shared-extension-metadata-containment.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Half (1) ruling: (1a) — admit `index-entries.json` to the shared allowlist**, by widening
  `engine_written_state_paths()` to a literal, repo-root-relative path per extension
  (`agent-system/extensions/<ext>/index-entries.json`), amending the library's admission bar to
  state explicitly why a sometimes-task-declarable path still belongs. `manifest.json` is
  deliberately **NOT** added here — the manifest-half record already placed it, through a
  different, already-landed mechanism (a local, per-site, structurally-derived splice, not a
  library member), and re-adding it to this library would create two live, possibly-diverging
  rules for the same path. (1a) is the only one of the three vocabulary options that reaches all
  three Containment sites from strictly inside this record's declared territory — the other two
  either require editing a containment site directly (out of territory) or do not actually close
  the drop.
- **Half (2) ruling: give both repo-wide `--write` tools an entry-level narrowing mode.** A
  narrowing argument is a list of the caller's own touched source paths (context-doc paths for
  `generate-context-line-counts.sh`, script paths for `sync-manifest-scripts.sh`); each resolves
  to exactly one entry, and only those entries are corrected/written — never a whole extension,
  never the whole corpus. This is finer-grained than "by extension" and is required to be: the
  provenance-hazard citation that motivates half (2) was three files inside the SAME extension
  (`core`), so an extension-level narrowing would not have prevented it. `--check` stays
  whole-corpus, unnarrowed, in both tools. A malformed narrowing argument must be **refused**
  (exit nonzero, no write performed) rather than silently falling back to the unnarrowed
  whole-corpus write — the opposite failure direction from the engine-written-state library's own
  fail-open posture, because here "fail open" would mean "fail unsafe."
- Recommended implementation shape for the plan phase: a literal, hand-maintained array in
  `engine-written-state-paths-lib.sh` (not a filesystem glob, not a `.claude-extensions.json`
  lookup) — the library's zero-dependency, fixed-constant design is a hard constraint most of
  this record's territory already presupposes (two of the three consuming sites are owned by
  other open records and cannot be touched here even to pass the library a new argument).

## Context & Scope

This is a meta task whose edit target is the source store
(`agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`,
`agent-system/extensions/core/scripts/generate-context-line-counts.sh`,
`agent-system/extensions/core/scripts/sync-manifest-scripts.sh`, and their test suites), never the
deployed `.claude/` tree. The record's TERRITORY note is explicit that `git-commit-phase.sh`,
`git-commit-scoped.sh`, and `orchestrate-cycle-postflight.sh` are **not** declared here — they are
claimed by five other open records, and this record's ruling must not require touching any of
them without first declaring a dependency edge. This constraint turned out to be directly
decision-relevant for half (1) (see Findings).

The research question is narrowly: which of the manifest-half record's three-option vocabulary
(implicit widening / pre-commit obligation / subsumption by the general mechanism) half (1)
should choose, and why, consistent with that record's already-landed ruling; and what shape the
half (2) narrowing-mode ask should take. Implementation detail (exact `awk`/`jq` mechanics) is
the planning phase's job.

## Findings

### Codebase Patterns

**The engine-written-state allowlist today**
(`agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`): one exported
function, `engine_written_state_paths`, printing a literal three-member JSON array
(`specs/TODO.md`, `specs/state.json`, `specs/events.jsonl`) via `printf`, built with **no** `jq`
dependency and **no** filesystem/`.claude-extensions.json` lookup — a deliberate, stated design
choice ("this set is a fixed constant of the core engine... the function must not acquire a `jq`
dependency it does not need and must still succeed on a host without `jq` installed"). Its
header states the admission bar verbatim: a candidate must be BOTH (a) engine-written on behalf
of every/many tasks, not authored by one task's own dispatch, AND (b) never legitimately
declarable in any one task's own `file_scope`. The header's own rejected-candidates list already
rejects "any task-owned `specs/{NNN}_*/` path" on exactly criterion (b)'s logic — a task's own
directory belongs in that task's own declared `file_scope`, not a universal allowlist that
bypasses declaration.

**All three Containment sites consult this one library with zero custom per-site logic**,
confirmed by direct read of all three call sites and by
`context/standards/git-staging-scope.md`'s "The engine-written-state allowlist is one shared,
canonical definition" section: `orchestrate-cycle-postflight.sh` (line ~292),
`git-commit-phase.sh` (line ~681), and `git-commit-scoped.sh` (line ~614) each `source` the
library and call `engine_written_state_paths()` directly, each falling back independently to the
hardcoded two-literal pair (`specs/TODO.md`, `specs/state.json`) — never the current three-member
set — on any sourcing/parsing failure. **This means widening the library's returned array widens
admission at all three sites with no edit to any of the three site files** — the identical
"zero call-site edits required" property `git-staging-scope.md` already documents for V10's own
historical landing. This is the single most decision-relevant fact for half (1): it is the only
lever inside this record's declared territory (the library plus the two sync tools) that reaches
all three sites, since the three site files themselves are explicitly out of territory here.

**`generate-context-line-counts.sh`** (`--check`/`--write`) iterates every
`agent-system/extensions/*/index-entries.json`, recomputing each entry's `line_count` from `wc
-l` against its resolved source file (`<ext>/context/<entry.path>`). `--write` performs a
surgical `awk` line-oriented rewrite (never a `jq` round-trip, to avoid reformatting unrelated
array styles), but it has **no narrowing flag**: it always iterates and potentially rewrites
every extension's file in one pass. It is invoked automatically by `deploy-headless.sh`
("Pre-deploy line_count auto-repair") on every redeploy, **before** the `nvim`-driven deploy
step, against the SOURCE-store `index-entries.json` files — i.e., mid-dispatch, before the
task's own phase commit, which is exactly how an unrelated extension's or unrelated doc's
line_count correction ends up dirtying the working tree inside a task that never touched that
file directly.

**`sync-manifest-scripts.sh`** (`--check`/`--write`) similarly iterates every extension with a
`scripts/` tree, diffing `git ls-files <ext>/scripts` against `jq '.provides.scripts[]?'` and
inserting any disk-not-declared entry at its alphabetical position via a surgical,
line-oriented `awk` rewrite of the `provides.scripts` array block only (never a whole-document
`jq` round-trip, for the same two-non-canonical-manifests reason). It also has no narrowing
flag and also iterates every extension unconditionally.

**`index-entries.json` exists for all 24 extensions** in this source store (verified: `find
agent-system/extensions -maxdepth 2 -name index-entries.json | wc -l` → 24), each reachable only
as a bare sibling leaf file (`extensions/<name>/index-entries.json`) — there is no common
directory prefix narrower than `agent-system/extensions/` itself that could admit the whole set
via `is_contained()`'s supported matching forms (exact match, directory/glob-ancestor prefix in
either direction, or a literal trailing-`/**` suffix). `is_contained()` has no mid-path wildcard
support (confirmed by direct read of its implementation in `git-commit-phase.sh`, lines
~755-784), so admitting the set via the library necessarily means a literal, enumerated array —
the same kind of fixed list the library already is, just 24 (or 25, counting `specs/events.jsonl`
alongside) members long rather than 3.

### Re-derived: the manifest-half record's landed ruling (not assumed)

Direct read of `specs/archive/486_manifest_registration_dropped_from_phase_commit/`'s report and
summary confirms the ruling and its mechanism, both load-bearing for half (1)'s own decision:

- **Ruling**: Option (1) ("implicit widening") was selected over Option (2) ("pre-commit
  obligation" — rejected because it targets a different failure mode, an edit that was never
  made at all, not an edit that was made and then dropped) and Option (3) ("subsumption by the
  general `proposed_file_scope` mechanism" — rejected because that mechanism, landed by tasks 430
  and 446, mechanizes *recovery* from a drop; it does not *prevent* the first drop or eliminate
  the extra follow-up-commit cost).
- **Mechanism, explicitly NOT the shared library**: implemented as a fourth, local,
  non-declared, structurally-DERIVED splice at `git-commit-phase.sh` (Site 2) and mirrored into
  `git-commit-scoped.sh`'s V10 resolution (Site 3) — never written back to `state.json`'s
  declared `file_scope`, and deliberately **not** added to
  `engine-written-state-paths-lib.sh`. The summary's own Decisions section states the reasoning
  verbatim: "the derivation is a one-line string operation on already-in-hand `files_touched`
  entries with no external dependency, so a new `lib/*.sh` file is not warranted the way it was
  for the engine-written-state and derived-output-prefix allowlists (whose source-of-truth
  genuinely lives in a shared library consulted by multiple Containment sites)." The trigger is:
  any `files_touched` path under `agent-system/extensions/<ext>/scripts/**` (excluding
  `scripts/deprecated/**`) admits `agent-system/extensions/<ext>/manifest.json` for that same
  `<ext>`, derived per-phase from paths already in hand — no static list at all.
- **Known residual gap, out of this record's scope**: the landed fix reached Sites 2 and 3 only.
  Site 1 (`orchestrate-cycle-postflight.sh`) was not mentioned in either the report or the
  summary and is not mirrored there. This is a pre-existing gap in the manifest-half record's own
  coverage, not something half (1) or half (2) of this record is positioned to close —
  `orchestrate-cycle-postflight.sh` is outside this record's declared territory and is
  concurrently claimed by sibling task 501 this same cycle (see Territory block). Recorded via
  `issue-record.sh` (class `scope excursion`, severity minor, resolution `open`) so a future
  reader does not mistake the manifest ruling as having reached all three sites.

**Why this record's half (1) must diverge in mechanism from, while agreeing in spirit with, the
manifest ruling**: both `index-entries.json`'s and `manifest.json`'s underlying obligations
satisfy the same bar-(a)/fail-bar-(b) tension the dispatch describes. The manifest ruling
resolved that tension with a *site-local, per-phase derivation* rather than a shared-library
admission, precisely because deriving the one extension actually touched from already-in-hand
`files_touched` strings is cheap and needs no shared state. That exact derivation shape is
**unavailable to this record** for `index-entries.json`, for two independent reasons: (i) this
record's TERRITORY explicitly excludes `git-commit-phase.sh`/`git-commit-scoped.sh`/
`orchestrate-cycle-postflight.sh` — implementing a manifest-style splice would mean editing files
owned by five other open records, which the record's own TERRITORY note says not to race; and
(ii) even setting territory aside, `index-entries.json`'s trigger condition is coarser than
`manifest.json`'s — the regenerating tool (`generate-context-line-counts.sh --write`, run
automatically by `deploy-headless.sh` on *every* redeploy) is not keyed to "this phase's
`files_touched`" the way the manifest obligation is; it mutates **every** extension's file
whenever **any** context doc anywhere has drifted, independent of which extension the committing
task itself touched. A per-phase `files_touched`-derived splice (admit only the touched
extension's `index-entries.json`) would therefore still leave the SAME provenance hazard half (2)
is about: other extensions' or other entries' corrections picked up by the same `--write` run
would still be silently dropped as excursions (reintroducing half (1)'s problem) or still swept in
alongside the legitimately-declared entry (half (2)'s problem) if the committing task's own
extension happens to be the one with drift. Half (1) and half (2) are therefore genuinely
separate fixes for genuinely separate mechanisms, matching the dispatch's own framing — half (1)
stops the drop at commit time; half (2) stops the sweep at generation time.

### `is_contained()`'s matching semantics (re-confirmed for the admission shape)

Exact match, directory/glob ancestor in either direction, or a literal trailing-`/**` suffix's
base-directory prefix test (`git-commit-phase.sh`, lines ~755-784; the same semantics are shared
structurally by `git-commit-scoped.sh`'s V10 resolution per `git-staging-scope.md`). No mid-path
wildcard (`extensions/*/index-entries.json`) is supported by any site. This settles that the
library's new member(s) must be literal, enumerated, repo-root-relative paths — one per
extension — not a glob pattern, consistent with how the library is already built (a `printf`
literal, not a derived expression).

### External Resources

Not applicable — this is a pure in-repository shell-script/control-flow question with no external
library or API surface.

## Recommendations

### Half (1): (1a), with the admission bar amended, `manifest.json` excluded

1. Widen `engine_written_state_paths()`'s returned JSON array to include a literal entry for
   every current extension's `index-entries.json`
   (`agent-system/extensions/<ext>/index-entries.json`, repo-root-relative, matching the existing
   members' path convention) — 24 new literal members at today's extension count, built the same
   way the existing three are (a hand-written `printf` literal, no `jq`, no filesystem lookup).
   Do **not** change the function's signature or add any argument: two of its three consumers
   (`git-commit-phase.sh`, `git-commit-scoped.sh`) are outside this record's territory, and even a
   one-line call-site change to pass an argument would require editing files this record does not
   declare.
2. Amend the admission bar's criterion (b) with an explicit carve-out, recorded inline (not
   merely in this report), distinguishing two senses of "declarable" the bar's current prose
   conflates: (i) a task's own *deliberate, authored* edit to add or modify one specific entry
   (e.g. registering a brand-new context doc) — still properly declared in that task's own
   `file_scope`, and the allowlist changes nothing about that, since allowlist admission is
   additive to a task's own declaration, never exclusive with it; versus (ii) the *mechanical,
   repo-wide* `line_count` correction `generate-context-line-counts.sh --write` performs on every
   entry of every extension's file, automatically, on every redeploy, regardless of which
   extension the committing task touched — which is the actual engine-written mutation this
   allowlist exists to protect, and which no single task's declaration could ever fully describe
   in advance (the set of entries a given `--write` run will touch depends on which *other*
   context docs have drifted, a fact outside any one task's knowledge at declaration time). The
   bar's existing "task-owned `specs/{NNN}_*/` path" rejected-candidate reasoning does not apply
   here for the same reason: `index-entries.json` is never one task's own exclusive territory the
   way a task's own numbered directory is — it is a shared, multi-writer file every task in that
   extension may touch.
3. Do **not** add `manifest.json` to the library. The manifest-half record already placed it,
   through the different, already-landed, local per-site derivation described above. Adding it
   to this library as well would create two live, structurally different admission mechanisms for
   the same path, with no guarantee the two never diverge (e.g., a future edit narrowing one
   without the other). State this exclusion explicitly in the library's own rejected-candidates
   comment, citing the manifest-half record's mechanism by name, so a future reader does not
   "helpfully" add it a second time.
4. Document the staleness tradeoff explicitly, as a bounded, accepted limitation rather than a
   silent gap: a 25th extension created later will not have its `index-entries.json`
   automatically admitted until this literal list is updated. Recommend (for the planning phase,
   not this record to implement) a one-line addition to the new-extension authoring checklist in
   `docs/guides/creating-extensions.md` instructing authors to register the new extension's
   `index-entries.json` path here — the same kind of one-time bootstrapping step that
   extension creation already requires in several other registries (`.claude-extensions.json`,
   `mcp.json` generation, etc.).
5. Extend `tests/test-engine-written-state-paths-lib.sh`: update Case (b)'s exact-count assertion
   from `3` to the new total; add a positive-presence case for at least two or three
   representative extensions' `index-entries.json` paths (not necessarily all 24, to avoid an
   overfit/brittle fixture, but enough to catch a gross enumeration error); add a new
   membership-creep tripwire case asserting `manifest.json` (for at least one extension) is
   **absent** from the set, pinning the exclusion decided in step 3; keep the existing
   `specs/CHANGE_LOG.md`/`specs/ROADMAP.md` tripwires and the two-literal fallback test
   unmodified, since neither this ruling nor its rationale touches them.

### Half (2): entry-level narrowing mode for both `--write` tools

1. **`generate-context-line-counts.sh --write --only <path>[,<path>...]`** (exact flag name is a
   planning-phase choice; the contract is what matters): each `<path>` is a context-doc path the
   caller itself touched this phase (repo-root-relative, e.g.
   `agent-system/extensions/core/context/standards/git-staging-scope.md`). The tool resolves each
   named path to the one `(extension, entry)` pair it belongs to (same `context_dir`/`entry.path`
   resolution the unnarrowed pass already uses) and corrects/writes **only** those entries,
   leaving every other entry in every extension's file — including other entries in the SAME
   extension's `index-entries.json` — completely untouched, even if independently stale. This is
   the exact mechanism that would have prevented the cited provenance hazard: the three
   incidentally-corrected entries (`plan-format.md`, `progress-file.md`,
   `metadata-file-return.md`) were all inside the SAME extension (`core`) as the task's own
   legitimate edit, so an extension-level (rather than entry-level) narrowing would not have
   excluded them. Entry-level narrowing is therefore the minimum granularity that actually closes
   the hazard, not merely a stricter-than-necessary choice.
2. **`sync-manifest-scripts.sh --write --only <path>[,<path>...]`**: each `<path>` is a script
   file the caller itself added (repo-root-relative, e.g.
   `agent-system/extensions/core/scripts/lib/foo.sh`). The tool inserts **only** the named,
   disk-present-but-undeclared entries into their extension's `provides.scripts` array, via the
   exact same surgical, line-oriented `awk` insertion already implemented — narrowing only
   *which* missing entries are inserted, never touching the per-block rewrite mechanics. A
   missing entry belonging to an extension not named by any `--only` path is left exactly as
   today's unnarrowed drop-and-warn behavior would leave it for an undeclared commit (reported by
   `--check`, not silently inserted).
3. **`--check` stays whole-corpus, unnarrowed, in both tools, unconditionally.** Narrowing is a
   `--write`-only concern; a narrowed `--check` would hide real drift from the operator-run,
   deliberate repo-wide sweep this task's own HARD CONSTRAINTS require to stay available.
4. **A malformed `--only` argument is refused, not silently widened.** This is a deliberate
   *inversion* of the engine-written-state library's own fail-open posture (a library failure
   there falls back to the safe, narrow two-literal pair) — here, falling back to "no narrowing"
   on a malformed argument would silently reproduce the exact unsafe sweep half (2) exists to
   prevent, the opposite of safe. "Malformed" should mean: `--only` passed with an empty value, a
   value that fails to parse as a plausible comma-or-space-separated path list, or (recommended,
   for the planning phase to decide the exact UX) a named path that does not resolve to any known
   entry at all — refuse via the scripts' existing `Usage:`/exit-2 convention, perform **no
   write**, rather than falling through to the unnarrowed full-corpus write.
5. The unnarrowed, whole-corpus `--write` must remain available and unchanged in behavior for a
   deliberate, operator-run repair sweep — narrowing is additive, never a replacement for the
   existing mode.

### VERIFY — test coverage obligations (for the planning phase to schedule)

- `tests/test-engine-written-state-paths-lib.sh`: extended per half (1) step 5 above.
- `sync-manifest-scripts.sh`'s narrowing: extend the existing fixture suite,
  `tests/test-manifest-scripts-sync.sh` (already fixture-driven, already resolves the real
  script source-store-first, already builds a synthetic `EXT_DIR`/`REPO_ROOT`) — this is the
  "nearest existing suite" the dispatch asks to extend rather than create new for this tool. Add
  cases for: a narrowed `--write` correcting only the named missing script while leaving a
  concurrently-missing sibling-extension entry untouched; an unnarrowed `--write` still
  correcting every extension; `--check` behavior unchanged under both an absent and a present
  `--only` flag (i.e., confirm `--only` is accepted or rejected consistently when paired with
  `--check`, per whatever the planning phase decides `--check --only` should mean — most likely a
  rejection, since `--check` is defined as always-whole-corpus); and a malformed `--only` value
  refused with no write performed.
- `generate-context-line-counts.sh` has no dedicated suite today. Create
  `tests/test-generate-context-line-counts.sh`, modeled structurally on
  `test-manifest-scripts-sync.sh`'s own fixture style (synthetic `EXT_DIR`, `pass()`/`fail()`
  counters, `mktemp -d` workdir with `trap EXIT` cleanup, source-store-first resolution). Pin, at
  minimum: a narrowed `--write` correcting only the named entry and leaving a concurrently-wrong
  sibling entry (same extension AND a different extension) untouched; an unnarrowed `--write`
  still correcting the whole corpus; `--check` unchanged and still whole-corpus under both narrow
  and unnarrowed invocation; and a malformed narrowing argument refused.
- Re-run both fixture suites, plus `test-engine-written-state-paths-lib.sh`, against the
  redeployed tree as this task's own scoped verification once implemented.

## Decisions

- **Half (1): ruling (1a) selected** — admit `index-entries.json` (24 literal, repo-root-relative
  paths) to `engine_written_state_paths()`'s returned array; amend the admission bar's criterion
  (b) with the authored-edit-vs-mechanical-mutation distinction; exclude `manifest.json`
  explicitly, citing the manifest-half record's own already-landed, structurally different
  mechanism, rather than adding a second rule for the same path.
- **Ruling (1b) rejected**: having the sync tool "declare what it touched before the commit"
  describes exactly the narrowing mechanism half (2) already asks for, but narrowing alone does
  not admit a path at commit time — it only prevents the tool from touching paths outside the
  caller's own declared edits in the first place. The two asks are complementary, not
  substitutable: (1b)-as-literally-framed would still need SOME Containment-site admission
  mechanism once the (now-narrowed) tool's output needs to be staged, which collapses back to
  (1a) or a manifest-style local splice. Framing half (1)'s ruling as "(1b) alone" would leave the
  drop-and-warn behavior unresolved for the legitimately narrowed case.
- **Ruling (1c) rejected**: no evidence was found that a "general in-dispatch extension channel"
  already subsumes this case the way the manifest-half record's Option (3) was evaluated and
  rejected for `manifest.json` (same reasoning applies here: a recovery mechanism, where one
  exists, is not a first-drop prevention). No such general channel for `index-entries.json`
  specifically was located in this research; closing half (1) under (1c) without identifying the
  subsuming mechanism would misstate what exists, the same error the manifest-half record
  explicitly avoided.
- **Half (2): entry-level (not extension-level) narrowing selected** for both tools, with a
  refuse-on-malformed (fail-closed) posture for the new flag, deliberately asymmetric to the
  shared library's fail-open posture — justified above by the different safety direction each
  mechanism protects.
- **The function signature of `engine_written_state_paths()` is NOT changed** (no new argument),
  preserving every current call site unmodified and keeping both out-of-territory site files
  (`git-commit-phase.sh`, `git-commit-scoped.sh`) untouched by this record.

## Risks & Mitigations

- **Risk**: a literal 24-member (soon more) hardcoded list is a maintenance burden that silently
  goes stale when an extension is added, renamed, or removed. **Mitigation**: document the
  limitation inline in the library's header (next to the existing admission-bar comment) and
  recommend (for the planning phase) a cross-reference from `docs/guides/creating-extensions.md`'s
  new-extension checklist; a stale entry for a *removed* extension is harmless (it simply never
  matches any real path again), and a *missing* entry for a newly-added extension reproduces
  today's pre-ruling behavior for that one extension only (a drop, not a crash), so staleness
  degrades gracefully rather than breaking anything.
- **Risk**: amending the admission bar's prose could be read as license to admit other
  sometimes-task-declarable paths by analogy, eroding the bar's discriminating power.
  **Mitigation**: state the carve-out narrowly, keyed specifically to "a repo-wide mechanical
  regeneration mutates entries beyond what any one task's declaration could describe in advance,"
  not to "this path is sometimes declared" alone — the latter alone is exactly what the existing
  `specs/{NNN}_*/` rejection already warns against, and the amendment must not contradict it.
- **Risk**: the two tools' narrowing flags could drift apart in naming or semantics over time
  (e.g., one accepting comma-separated paths, the other space-separated) since they are two
  separate scripts. **Mitigation**: the planning phase should settle one shared convention
  (same flag name, same separator/parsing rule) explicitly, even though no shared library
  implements the narrowing logic itself (each tool's resolution-to-entry mapping is specific to
  its own data shape).
- **Risk**: a narrowed `--write` invoked with a path that does not belong to ANY entry (a typo, or
  a path outside `context/`/`scripts/` entirely) could be ambiguous between "malformed" (refuse)
  and "legitimately zero-effect" (silently correct nothing). **Mitigation**: left as an explicit
  open UX decision for the planning phase in the VERIFY section above, rather than resolved here
  — both readings satisfy the HARD CONSTRAINT ("refused rather than silently widening to the whole
  corpus"); only "fall through to the unnarrowed whole-corpus write" is forbidden.

## Context Extension Recommendations

- **Topic**: `context/standards/git-staging-scope.md`'s "The engine-written-state allowlist is
  one shared, canonical definition" section currently states the library's three members and the
  admission bar verbatim, but will be stale once half (1) lands (new member count, amended bar
  text, explicit `manifest.json` exclusion).
- **Gap**: a future reader diagnosing an `index-entries.json` drop (or a `manifest.json` drop
  that is NOT fixed by this allowlist) has no durable pointer distinguishing the two mechanisms
  without re-reading both this record and the manifest-half record.
- **Recommendation**: the implementation phase should update that section with the new member
  count/list, the amended bar language, and one explicit sentence naming the manifest-half
  record's mechanism as the reason `manifest.json` is deliberately absent from this library —
  mirroring how that section already documents the own-task-directory member's deliberate
  non-membership for an analogous reason.
- **Topic**: `docs/guides/creating-extensions.md`'s new-extension quick-start has no step
  mentioning `engine-written-state-paths-lib.sh` registration.
- **Gap**: an author creating a 25th extension has no signal that a new allowlist literal is
  owed, beyond re-deriving this record's reasoning from scratch.
- **Recommendation**: add one line to the Quick Start / required-files checklist, cross-referencing
  the library.

## Appendix

- Search/commands used: `find agent-system/extensions -maxdepth 2 -name index-entries.json | wc
  -l`; `grep -n "engine_written_state_paths\|engine-written-state-paths-lib"` over
  `git-commit-scoped.sh`, `git-commit-phase.sh`, `orchestrate-cycle-postflight.sh`; `grep -rl
  "manifest_registration_dropped_from_phase_commit" specs/`; direct reads of
  `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`,
  `generate-context-line-counts.sh`, `sync-manifest-scripts.sh`, the relevant sections of
  `git-commit-phase.sh` (`is_contained()`, the engine-written-state splice, the manifest splice),
  `context/standards/git-staging-scope.md`'s "Three Containment sites" and "engine-written-state
  allowlist" sections, `tests/test-engine-written-state-paths-lib.sh`,
  `tests/test-manifest-scripts-sync.sh`, `docs/guides/creating-extensions.md`; direct reads of
  `specs/archive/486_manifest_registration_dropped_from_phase_commit/reports/01_manifest-registration-containment-rule.md`
  and its summary.
- References: `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`,
  `agent-system/extensions/core/scripts/generate-context-line-counts.sh`,
  `agent-system/extensions/core/scripts/sync-manifest-scripts.sh`,
  `agent-system/extensions/core/scripts/git-commit-phase.sh`,
  `agent-system/extensions/core/scripts/git-commit-scoped.sh`,
  `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`,
  `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-manifest-scripts-sync.sh`,
  `agent-system/extensions/core/context/standards/git-staging-scope.md`,
  `agent-system/extensions/core/docs/guides/creating-extensions.md`,
  `specs/archive/486_manifest_registration_dropped_from_phase_commit/`.
