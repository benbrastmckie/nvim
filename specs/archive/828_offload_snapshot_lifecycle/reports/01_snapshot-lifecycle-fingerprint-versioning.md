# Research Report: Task #828

**Task**: 828 - Offload snapshot lifecycle
**Started**: 2026-12-12T16:01:53Z
**Completed**: 2026-12-12T16:04:51Z
**Effort**: medium (two related but separable fixes confined to four files)
**Dependencies**: 825 (serialization)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh`,
  `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh`,
  `agent-system/extensions/solver/scripts/solver-offload-reap.sh`,
  `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh`,
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` (read-only;
  owned by sibling task 829, not edited), `agent-system/extensions/solver/scripts/tests/`
- Live tool probe: `hcloud image enable-protection --help` (confirms the CLI surface the
  task description's hand-applied remedy used)
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md
**Landing Target**: resolved — the two fixes land directly in the four files already named in
this task's `file_scope`; no new file or location is required.

## Executive Summary

- Confirmed live, by reading the code rather than re-running it: `solver-offload-snapshot.sh`'s
  own `cleanup_on_exit` EXIT trap calls `dispose_owned_by_label`, which destroys **every**
  resource `provider_list_owned` returns for the run's label — and that provider query returns
  labeled **snapshots as well as servers** (`solver-offload-provider-hetzner.sh:221-228`). Since
  `provider_snapshot_create` always stamps the run label onto the new image
  (`provider-hetzner.sh:249-257`), the freshly created snapshot is itself a label-query hit and
  gets destroyed in the same pass as the server, regardless of classification.
- The classification layer (`anticipated`/`recovered`/`leak`) inside `dispose_owned_by_label`
  changes only the *reported* message, never whether `provider_destroy` is called — the file's
  own header already states this ("Every kind is destroyed regardless of classification -- only
  the reporting differs"), confirmed by reading the destroy loop at
  `solver-offload-dispose-lib.sh:145-195`: `provider_destroy` is called unconditionally inside
  the loop body for every target, with no branch that skips a call based on classification.
  Recording the snapshot as a known resource (`id_known=1`) therefore cannot fix the leak by
  itself — it can only silence the `[LEAK DETECTED]` line while the destroy still happens.
- `solver-offload-reap.sh` shares the identical exposure: its own comments claim "reap NEVER
  destroys these [snapshots]" (lines 240-247, 268-276), but `reap_one_run` calls
  `dispose_owned_by_label` with the run's own label (line 129) with no type filter — if a run's
  open record still carries a labeled snapshot (e.g. a crash between `provider_snapshot_create`
  returning and the script's normal exit), a reap on that run would destroy it, contradicting
  the script's own stated promise.
- The fix that fits the file_scope and keeps the provider adapter (owned by sibling task 829)
  untouched is a **type-scoped dispose-exclusion inside `dispose_owned_by_label` itself**: the
  function already receives a generic `type` string ("server"/"snapshot") per target from
  `provider_list_owned`, so excluding `type == "snapshot"` from the destroy set — reporting it
  as retained rather than destroyed/leaked — fixes both `solver-offload-snapshot.sh`'s
  self-destruction and `solver-offload-reap.sh`'s broken promise from one shared change, with no
  change needed to the provider adapter.
- Separately: `fingerprint_stamp` emits a bare `fp:<hex>` token with no recipe-version marker.
  `fingerprint_matches` (the only place the hex is *compared*, not just embedded) is currently
  **dead code outside its own test** — `grep` across every non-test, non-lib caller in the
  extension shows only `fingerprint_stamp`/`fingerprint_compute` are called live; the actual
  reuse decision in `solver-offload-snapshot.sh --find` goes through
  `provider_snapshot_find`'s plain substring match on the token, which has exactly the same
  "silent, undiagnosable mismatch" property the task description measured. Any version-stamping
  fix needs to attach its diagnostic at the `--find`/`--create` call sites in
  `solver-offload-snapshot.sh`, not only inside the dormant `fingerprint_matches`.
- A widened `fingerprint_compute` (documented in the file's own "WIDENED COVERAGE" header,
  Phase 8 of a prior task) already changed the digest's shape once with zero migration path —
  this is the exact scenario the recipe-version stamp needs to make diagnosable going forward,
  not just the one historical widening.

## Context & Scope

This task batches two issues that share one file (`solver-offload-snapshot.sh`) and one shared
library (`solver-offload-dispose-lib.sh`'s disposal authority is also used by
`solver-offload-reap.sh`):

1. **Snapshot lifecycle**: give the offload resource model a way for a snapshot to survive the
   run that creates it, without breaking the existing label-scoped disposal guarantees for
   servers (the "write-before-create", unconditional-label-query, union-not-sole-authority
   design documented at length in `solver-offload-dispose-lib.sh`'s own header, which this task
   must not regress).
2. **Fingerprint recipe versioning**: stamp the digest recipe's own version alongside the hash,
   so a future widening of `fingerprint_compute` (like the one already recorded in that file's
   history) is diagnosable as "the recipe changed" rather than silently indistinguishable from
   "the repository moved."

Scope is confined to the four files in this task's `file_scope`:
`solver-offload-snapshot.sh`, `lib/solver-offload-dispose-lib.sh`, `solver-offload-reap.sh`,
`lib/solver-offload-fingerprint-lib.sh`. `lib/solver-offload-provider-hetzner.sh` and
`solver-offload-preflight.sh` belong to sibling task 829 (concurrent this cycle) and
`solver-offload-run.sh` belongs to sibling task 827 (concurrent this cycle) — both were read
for context only, never proposed as edit targets here.

## Findings

### Codebase Patterns

**The destroy-everything-regardless-of-classification mechanism (confirmed read, not assumed):**

- `provider_list_owned <run_label>` (provider-hetzner.sh:221-228) queries BOTH
  `hcloud server list --selector ...` and `hcloud image list --type snapshot --selector ...`
  under the same label selector, emitting `"<id> <name|description> server"` or
  `"<id> <description> snapshot"` lines — a snapshot carrying the run's label is structurally
  indistinguishable from a server in this query's eyes except for the trailing type token.
- `provider_snapshot_create` (provider-hetzner.sh:257-293) ALWAYS stamps the run label onto the
  new image (`--label solver-offload-run=${run_label}`, defaulting to `unlabeled-snapshot` only
  when no run_label is passed) — by design, so the image is findable via the same label-scoped
  query every other resource uses. This is also exactly what makes it a hit in
  `provider_list_owned`'s snapshot branch moments after creation.
- `dispose_owned_by_label` (dispose-lib.sh:86-204) builds its destroy target set as the
  de-duplicated union of the caller's own known id (`$SERVER_ID`, type "server" in
  `solver-offload-snapshot.sh`'s call) and everything `provider_list_owned` returns — which
  includes the just-created snapshot's id, type "snapshot", because it is label-query-visible
  the instant `provider_snapshot_create` returns. The subsequent classification loop
  (lines 143-195) decides only the *message* (`anticipated`/`recovered`/`leak`); every branch of
  the `if/elif/else` ends in the same unconditional `provider_destroy "$id" "$rtype"` call at
  line 182 — there is no classification outcome that skips the destroy.
- `solver-offload-snapshot.sh`'s `--create` path (lines 127-215) never calls
  `runstate_record_resource` for the snapshot's own id at all — only for the server (lines
  156, 163). Even if it did, recording with `id_known=1` only reclassifies the eventual destroy
  from `leak` to `anticipated`; it does not change whether `provider_destroy` is invoked, per
  the point above. This confirms the task description's own "necessary but not sufficient"
  framing against the actual code, not just by report.
- `solver-offload-reap.sh`'s `reap_one_run` (lines 97-181) calls `dispose_owned_by_label` with
  `known_id=""`/`known_type=""` — resolving purely by the label query, same as every resource
  type. Its own header comments (lines 2, 35-37) and its post-run reporting section (lines
  240-266) state the reaper "NEVER destroys" snapshots and that they are reported purely for
  storage-cost visibility — but nothing in the actual call at line 129 excludes type "snapshot"
  from the destroy set. The promise is currently upheld only by the empirical fact that a
  healthy run's snapshot-producing script (`solver-offload-snapshot.sh`) exits (successfully or
  not) before the record would ever be reaped externally with a live snapshot still attached to
  an *open* run record — i.e. the promise holds today only because nothing currently leaves a
  snapshot attached to an open run long enough for `solver-offload-reap.sh` to be invoked against
  it separately. A crash scenario (kill between `provider_snapshot_create` returning and the
  script's own exit-trap completing, then later an operator-invoked `reap <run_id>`) would
  violate it.
- `solver-offload-run.sh`'s `do_destroy` (lines 155-202) also calls `dispose_owned_by_label`,
  always with `known_type="server"` — this script never creates snapshots, so a dispose-lib fix
  that excludes type "snapshot" from the destroy set changes nothing for this sibling-owned
  caller; confirmed by `grep` showing no `provider_snapshot_create`/`snapshot` reference in
  `solver-offload-run.sh`.

**The fingerprint-stamp gap:**

- `fingerprint_stamp` (fingerprint-lib.sh:216-223) emits exactly `fp:<hex>` — no recipe-version
  marker anywhere in the stamp.
- `fingerprint_matches` (fingerprint-lib.sh:198-214) is the only function that *compares* a
  stamped token against a freshly computed one, and a repo-wide grep
  (`fingerprint_matches\|fingerprint_stamp\|fingerprint_compute`, excluding the lib file itself
  and `tests/`) shows it is called from **no live call site** in the extension — only its own
  regression test exercises it. The actual snapshot-reuse decision in
  `solver-offload-snapshot.sh --find` (lines 94-104) goes through `provider_snapshot_find`,
  which does a bare substring match of the current `fp:<hex>` token against every snapshot's
  description (provider-hetzner.sh:305-314) — functionally equivalent to
  `fingerprint_matches`, but with zero diagnostic path: a non-match just means "nothing found",
  identical in output whether the repository moved or the recipe itself changed shape.
- The file's own header ("WIDENED COVERAGE") documents a real precedent: `fingerprint_compute`
  was already widened once (from a native-only subset to every `lake-manifest.json` pin),
  described there as making "every existing stamp... unmatchable with no migration path." This
  is not a hypothetical risk the task description is anticipating — it is a recorded past
  incident of the exact failure mode the recipe-version stamp is meant to make diagnosable the
  next time it happens.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` (292 lines) and
  `tests/test-solver-offload-fingerprint.sh` (228 lines) are hand-authored regression suites for
  the two libraries in scope, not generated/derived files — but both will need NEW cases added
  (not regenerated) to cover the type-exclusion behavior and the versioned-stamp comparison,
  since both suites currently exercise exactly the pre-fix behavior being changed (confirmed:
  `test-solver-offload-dispose.sh`'s stub `provider_list_owned`/`provider_destroy` seam at
  lines 44-58 has no notion of a retained type today). No generator owns either file; they are
  edited by hand alongside their corresponding lib.
- No other generated/derived companion surface (docs table, index, changelog) was found to be
  forced stale by either fix — `grep` for `fp:` or `dispose_owned_by_label` outside
  `scripts/**` in the solver extension returned nothing.

## Decisions

- Scope the dispose-exclusion fix entirely inside `dispose_owned_by_label`
  (`solver-offload-dispose-lib.sh`), keyed on the generic `type` string the provider contract
  already returns ("snapshot"), rather than touching the provider adapter
  (`solver-offload-provider-hetzner.sh`, owned by sibling task 829) or threading a new
  per-call parameter through every one of the three call sites. This is the smallest change that
  fixes all three exposures (`solver-offload-snapshot.sh`'s self-destruction,
  `solver-offload-reap.sh`'s broken promise, and any future caller) from one place, and it
  matches the file's own stated role as "the single disposal-authority implementation."
- Treat `fingerprint_matches` as the wrong sole target for the versioning fix, since it has no
  live caller; the diagnostic needs to be attached where the reuse decision is actually made —
  `solver-offload-snapshot.sh`'s `--find`/`--create` modes, via the stamped token's own
  structure — not solely inside the currently-dormant comparison function.
- Did not propose touching `solver-offload-preflight.sh` or
  `solver-offload-provider-hetzner.sh`: both are outside this task's `file_scope` and are
  concurrent sibling-task (829) territory this cycle.

## Recommendations

1. **Dispose-exclusion for snapshots, scoped by type, inside `dispose_owned_by_label`.** Add a
   permanent invariant to the shared disposal authority: any target whose `type == "snapshot"`
   is excluded from the destroy set entirely (never passed to `provider_destroy`), reported with
   a new, distinct message — e.g. `[RETAINED] snapshot <id> (run <run_id>)` — rather than
   `[DESTROYED]`/`[LEAK DETECTED]`. This requires no new parameter and no caller-site change:
   `solver-offload-run.sh`'s `do_destroy` never produces a snapshot target, so its behavior is
   unchanged; `solver-offload-snapshot.sh`'s `cleanup_on_exit` and `solver-offload-reap.sh`'s
   `reap_one_run` both become correct by construction. Keep classification against
   `runstate_get_resources` for logging/diagnostic purposes even for a retained snapshot (so an
   operator can still see whether it was anticipated), but let the type check short-circuit
   before the destroy call, not only before the message choice.
2. **Record the snapshot as a run resource too**, even though it is no longer strictly required
   for safety under Recommendation 1: add `runstate_record_resource "$RUN_ID" "snapshot" "..." 0`
   before `provider_snapshot_create` and the matching `id_known=1` call after, mirroring the
   existing server bookkeeping in `solver-offload-snapshot.sh` (lines 156, 163). This keeps the
   run record's own resource list complete for future readers/ledger logic, independent of the
   dispose-exclusion mechanism.
3. **Version-stamp the fingerprint recipe in the token itself**, e.g.
   `fp:v<RECIPE_VERSION>:<hex>` emitted by `fingerprint_stamp`, with a new
   `FINGERPRINT_RECIPE_VERSION` constant at the top of `fingerprint-lib.sh` bumped whenever
   `fingerprint_compute`'s input set changes shape (as it already did once, per the file's own
   "WIDENED COVERAGE" header). Treat a legacy bare `fp:<hex>` stamp (no `v` segment) as
   recipe-version "unversioned" for comparison purposes, not as a parse error.
4. **Attach the diagnostic where the decision actually lives**: in
   `solver-offload-snapshot.sh --find`/`--create`, when `provider_snapshot_find` (or a successor
   lookup) finds no snapshot matching the CURRENT exact token, do a second, separate lookup for
   the newest `fp:`-stamped snapshot regardless of version/hash, parse out its recipe version,
   and print a one-line diagnostic distinguishing "recipe version changed (vX -> vY) — rebuild
   expected" from "repository moved (same recipe vX, different hash)" rather than only "no
   snapshot found." This is the fix that actually resolves the task description's "no diagnostic
   distinguishing ... 'the repository moved' from 'the recipe changed'" complaint, since
   `fingerprint_matches` alone (dormant) cannot reach the user-visible output.
5. **Update both regression suites** (`tests/test-solver-offload-dispose.sh`,
   `tests/test-solver-offload-fingerprint.sh`) with new fixture cases: a labeled-snapshot target
   that must never reach the stub `provider_destroy` log regardless of classification, and a
   versioned-vs-legacy-vs-mismatched-version stamp comparison set.

## Risks & Mitigations

- **Risk**: hardcoding `type == "snapshot"` exclusion inside the shared disposal authority could
  surprise a future caller that genuinely wants `dispose_owned_by_label` to destroy a snapshot
  (there is none today, but the function is documented as "the single disposal-authority
  implementation" for the whole transport). **Mitigation**: `provider_snapshot_delete` already
  exists as the separately-named, deliberate snapshot-deletion path (used by `--prune`'s
  printed instructions) — the exclusion only removes snapshots from the *automatic,
  label-query-driven* destroy path, never from deliberate single-id deletion. Document this
  split explicitly in the lib's own header comment so a future caller is not surprised.
- **Risk**: a legacy stamp with no recipe-version segment could be misread as a parse failure
  by a naive regex, producing a new noisy error instead of the intended clean diagnostic.
  **Mitigation**: the comparison must explicitly special-case the no-`v`-segment legacy shape as
  "version unversioned" rather than erroring, since every snapshot created before this task's
  fix will be in exactly that shape.
- **Risk**: adding a resource record for the snapshot (Recommendation 2) without also landing
  Recommendation 1 would NOT fix the leak by itself (already demonstrated above: `id_known=1`
  changes only classification, not the destroy call) — a partial implementation that lands only
  the bookkeeping change could be mistaken for the actual fix. **Mitigation**: land both in the
  same phase/commit, and keep the type-exclusion as the mechanism the fix's own verification
  checks (a snapshot surviving the EXIT trap is the testable behavior, not merely a resource
  entry existing in run.json).

## Context Extension Recommendations

- **Topic**: cloud-offload disposal-authority invariants.
- **Gap**: `context/project/solver/domain/cloud-offload.md` is referenced by this repository's
  `.claude/CLAUDE.md` Solver Extension section as covering "adapter seam, guard, fingerprint,
  warm image" but was not consulted in this research pass to check whether it already documents
  (or needs updating to document) the "snapshots are never destroyed via the label-scoped
  disposal path" invariant once Recommendation 1 lands.
- **Recommendation**: during planning/implementation, check whether
  `context/project/solver/domain/cloud-offload.md` makes a claim about snapshot teardown that
  the fix would make newly true (or newly contradict if the claim currently says something
  different), and update it in the same phase as the code change rather than leaving the domain
  doc to drift further from the lib's own header comment.

## Appendix

- Search queries used: `grep -n "dispose_owned_by_label\|do_destroy"` across
  `solver-offload-run.sh`; `grep -n "provider_list_owned\|provider_snapshot_create\|provider_destroy\b\|provider_snapshot_find\|provider_snapshot_list_all\|provider_snapshot_delete"` across
  `solver-offload-provider.sh`/`solver-offload-provider-hetzner.sh`; `grep -rn "fingerprint_matches\|fingerprint_stamp\|fingerprint_compute"` across `scripts/` excluding the lib file and `tests/`.
- Files read in full: `solver-offload-snapshot.sh`, `solver-offload-dispose-lib.sh`,
  `solver-offload-reap.sh`, `solver-offload-fingerprint-lib.sh`; partially read:
  `solver-offload-provider-hetzner.sh` (lines 210-359), `solver-offload-runstate-lib.sh`
  (lines 1-135), `solver-offload-run.sh` (grep matches only), `tests/test-solver-offload-dispose.sh`
  (lines 1-60).
- Live probe: `hcloud image enable-protection --help` confirms the CLI surface the task
  description's hand-applied remedy (`hcloud image enable-protection <id> delete` +
  `hcloud image remove-label <id> solver-offload-run`) actually exists on this machine's
  installed `hcloud` binary — not re-run against a real account (no rental was performed).
