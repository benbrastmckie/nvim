# Research Report: Task #800

**Task**: 800 - solver_offload_disposal_guard
**Started**: 2026-12-10T16:43:00Z
**Completed**: 2026-12-10T17:10:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/solver/scripts/**), git log/`git log -S`,
specs/791_solver_cloud_offload_transport/issues.jsonl, specs/791.../summaries/01_*.md
**Artifacts**: specs/800_solver_offload_disposal_guard/reports/01_disposal-guard-general-research.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The specific incident (merged stdout/stderr breaking the `provider_create` id parse) is
  already fixed: `provider_create`/`provider_create_from_snapshot`/`provider_snapshot_create` in
  `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` already capture
  stdout and stderr separately (stderr to a `mktemp` file, stdout via command substitution).
- The *fallback-only* bug is also already fixed: `do_destroy` (`solver-offload-run.sh`) and
  `cleanup_on_exit` (`solver-offload-snapshot.sh`) both now call `provider_list_owned` and
  actually `provider_destroy` whatever it finds when `SERVER_ID` is empty, rather than merely
  deciding whether to close the run record.
- **The real remaining gap, confirmed by reading the code, is exactly what the task description
  names**: `provider_list_owned` is consulted ONLY on the empty-`SERVER_ID` branch in both
  `do_destroy` and `cleanup_on_exit`. When `SERVER_ID` is non-empty, both exit paths destroy
  *only* that one cached id and never query `provider_list_owned` at all — so a second resource
  carrying the same run label (a duplicate server from a retried create, an orphaned snapshot
  from `provider_snapshot_create`, or any resource the script itself did not expect) is never
  found or destroyed on that branch. The owned-resource listing is still only a *fallback for one
  specific failure mode*, not the *authority* for teardown.
- `solver-offload-reap.sh` already embodies the authority pattern the task wants generalized: its
  `reap_one_run` NEVER branches on a cached id at all — it unconditionally calls
  `provider_list_owned` by the run's label and destroys everything returned, independent of
  whether any id was ever known. This is the existing, already-proven template to fold into
  `do_destroy`/`cleanup_on_exit` rather than inventing a new mechanism.
- `do_destroy`'s and `cleanup_on_exit`'s fallback-branch logic (lines ~157-183 of
  `solver-offload-run.sh`, ~106-129 of `solver-offload-snapshot.sh`) are near-identical,
  independently-maintained copies — a structural risk, and the natural seam to collapse into one
  shared library function both scripts (and the reaper) call.
- `solver-offload-reap.sh` is never invoked programmatically anywhere in the codebase today —
  only named in three `[ERROR]`/`echo` strings as a manual follow-up command. The "should the
  reaper run unconditionally at exit" question in the task description is therefore live and
  currently answered "no" by default, not by any existing decision record.
- The existing regression suite (`tests/test-solver-offload-run-dryrun.sh`, case 7) only covers
  the empty/unparseable-id branch. There is no case covering a **non-empty** `SERVER_ID` plus an
  **additional** resource under the same label — exactly the scenario the identifier-only
  decision still mishandles. That is the gap a new regression case must close, and the one a
  future regression (reverting to id-only destruction on the non-empty branch) must trip.

## Context & Scope

Researched the solver extension's cloud offload transport (`agent-system/extensions/solver/`)
to determine what currently happens on every disposal exit path, confirm which parts of the
named incident are already fixed, and identify precisely what "the general guard" described in
the task still needs to change. No cloud infrastructure was touched or provisioned; all findings
are from static reading of the scripts/libraries and their existing test suite, plus the git
history and issue record from the task that produced this one.

Source-store boundary: this is a `meta` task whose edit target is
`agent-system/extensions/solver/scripts/**` (the source store for the `solver` extension per
`.claude-extensions.json`'s `source_dir`), never the deployed `.claude/**` mirror — any
implementation phase must edit under `agent-system/extensions/solver/` and redeploy, per
`.claude/rules/source-store-deploy-boundary.md`.

## Findings

### Codebase Patterns

**The provider contract already separates "authority" from "fallback" as a documented
principle, just not consistently applied.** `lib/solver-offload-provider.sh`'s header states
`provider_list_all` is "display only... and MUST NEVER feed a destroy/reap decision" while
`provider_list_owned` "is the only sanctioned source of ids" for destroy/reap. That principle is
already fully honored by `solver-offload-reap.sh`'s `reap_one_run`: it resolves the run's label
via `runstate_get_label`, then unconditionally calls `provider_list_owned "$label"` and destroys
every returned id/type pair — it never reads or branches on any cached server id from the run
record at all. The id a run record may carry (`resources[].value` with `id_known: true`) is used
nowhere in the reaper's destroy decision.

**`do_destroy` (`solver-offload-run.sh:145-193`) and `cleanup_on_exit`
(`solver-offload-snapshot.sh:106-130`) both still gate the owned-listing query behind
`[ -z "$SERVER_ID" ]`:**

```
if [ -z "$SERVER_ID" ]; then
  owned="$(provider_list_owned "$RUN_LABEL" ...)"
  # destroy everything in $owned
  ...
  return 0
fi
if provider_destroy "$SERVER_ID" "server"; then ...   # the ONLY thing destroyed on this branch
```

When `SERVER_ID` is non-empty — the common case, and the case that runs on every successful
offload — `provider_list_owned` is never called. Any resource carrying the run's label that is
not `$SERVER_ID` itself (a second server from a provider-side retry that returned two creates, a
snapshot stamped with the run's label by `provider_snapshot_create` inside
`solver-offload-snapshot.sh --create`, or any resource a future step adds) is invisible to this
exit path and is never destroyed by it. It would only be caught later by a separate,
manually-invoked `solver-offload-reap.sh` run.

**Both fallback branches are near-duplicate, independently-maintained bash** (compare
`solver-offload-run.sh:164-181` against `solver-offload-snapshot.sh:114-127`): same `awk` id/type
extraction, same per-line `provider_destroy` loop, same `[DESTROYED] ... (recovered via label
query, run ...)` / `[ERROR] ... finish with: ... solver-offload-reap.sh ...` messaging, written
twice. `solver-offload-reap.sh`'s `reap_one_run` is a *third*, slightly different
implementation of essentially the same "query by label, destroy everything found" operation
(it additionally re-checks `provider_list_owned` after destruction before closing the record).
Three independent copies of one invariant is itself a defect-surface: a future fix applied to
one (as already happened once, per the incident record) has no mechanical guarantee of reaching
the other two.

**`provider_list_owned` (hetzner adapter) is already label-scoped and multi-type**: it queries
both `hcloud server list --selector ...` and `hcloud image list --type snapshot --selector ...`
under the same run label and returns `"<id> <name|description> <server|snapshot>"` lines — so a
single authority call already surfaces every resource type this transport creates under a given
run, not just servers.

**Runstate gives an independent, already-recorded source of "what did we think we created"**:
`runstate_record_resource` is called with `id_known=0` *before* every provider create call (the
write-before-create discipline the whole reaper design depends on) and again with `id_known=1`
once an id is returned. `run.json`'s `resources[]` array is therefore available at disposal time
as a record of what the run itself knows it attempted to create — a natural basis for
distinguishing "the resource(s) this run expected" from "a resource `provider_list_owned` found
that the run record never knew about" (see Leak-reporting discussion below).

**Confirmed already fixed (not in scope for this task) — the two specific bugs named in the
incident**:
1. `provider_create` (`lib/solver-offload-provider-hetzner.sh:118-143`) captures `err` via a
   `mktemp` file (`2>"$err"`) and `out` via command substitution (`out="$(... 2>"$err")"`) — the
   merged-stdout/stderr capture that broke the jq parse during the real incident is gone;
   stdout alone is now fed to `jq -r '.server.id // empty'`.
2. `do_destroy`'s and `cleanup_on_exit`'s empty-`SERVER_ID` branch already queries
   `provider_list_owned` and actually calls `provider_destroy` on every line returned (not
   merely deciding whether to `runstate_close`) — confirmed by `tests/test-solver-offload-run-dryrun.sh`
   case 7 (`id-parse-failure`), which passes today.

### Generated/Derived Companion Surfaces

None identified. `context/project/solver/domain/cloud-offload.md`'s "Disposal" paragraph
documents the current (already-fixed) behavior in prose; it is hand-authored narrative, not a
generated artifact, and will need a hand edit (not regeneration) once this task's changes land,
since its current wording ("still found and destroyed via the label-scoped `provider_list_owned`
query -- never merely consulted and left running") describes the empty-id fallback case only and
will no longer be the complete picture once the owned-listing becomes the unconditional
authority.

### External Resources

Not applicable — this is a pure in-repo bash/shell defect-closure task against an existing,
already-implemented transport; no external library or API research is needed. (The Hetzner CLI
behavior that originally motivated this is already documented and fixed, per Findings above.)

## Recommendations

1. **Make `provider_list_owned` the unconditional authority on every exit path, not a branch
   gated on `SERVER_ID` being empty.** Change `do_destroy` and `cleanup_on_exit` so that, on
   every exit (success or failure, `SERVER_ID` known or not), the function queries
   `provider_list_owned "$RUN_LABEL"` and destroys every id/type line it returns. A known
   `SERVER_ID` should inform the destroy (e.g. as a cross-check, or to short-circuit a redundant
   `provider_destroy` call already covered by the owned-listing result) but must never be the
   *sole* criterion for what gets destroyed. This is exactly the shape `solver-offload-reap.sh`'s
   `reap_one_run` already uses — generalize that shape into the two in-process exit paths instead
   of inventing new logic.

2. **Collapse the three independent implementations into one shared function.** Add (or extend
   an existing lib, e.g. `solver-offload-runstate-lib.sh`, or a new small
   `solver-offload-dispose-lib.sh`) a single `dispose_owned_by_label <run_id> <label>` (or
   similarly named) function that: queries `provider_list_owned`, destroys every returned
   resource, reports per-resource success/failure, and returns a status `do_destroy`,
   `cleanup_on_exit`, and `reap_one_run` can all call identically. This directly addresses the
   duplication risk noted in Findings and is the most defensible way to guarantee the fix in one
   script cannot silently fail to propagate to the other two — which is precisely how the
   original incident's fallback-only version became inconsistent between `run.sh` and
   `snapshot.sh` in the first place.

3. **Reaper-at-exit decision**: given recommendation 1-2 make `do_destroy`/`cleanup_on_exit`
   behave like a single-run invocation of the reaper's own authority logic, there is no
   remaining reason to keep a separate, weaker exit-time check *and* a separate, stronger,
   manually-invoked reaper — recommend adopting the shared function (recommendation 2) as the
   one implementation, called unconditionally at exit (not conditionally on an empty id) by
   `do_destroy`/`cleanup_on_exit`, and leaving `solver-offload-reap.sh` as the out-of-process
   recovery path for a kill that prevents any trap from firing at all (its documented reason to
   exist, per the "DESTROY GUARANTEE" header comment in `solver-offload-run.sh`). This answers
   the task's open question directly: the reaper's *logic* should run unconditionally at every
   exit (via the shared function), but the separate *script* `solver-offload-reap.sh` keeps its
   distinct, periodic/manual role for the SIGKILL case the in-process trap cannot cover.

4. **Report a genuinely unexpected find loudly, distinct from the already-anticipated
   empty-id recovery.** Cross-check `provider_list_owned`'s result against the run's own
   `run.json` `resources[]` array (already available via the runstate lib). A resource
   `provider_list_owned` returns that the run record never recorded at all (not even as an
   `id_known:0` intent entry) is a genuine anomaly — e.g., a second server from a provider-side
   duplicate-create, not the already-understood "we always intended one server, we just could
   not parse its id" case. Recommend a distinct, louder log line for this case (e.g.
   `[LEAK DETECTED] ...` on stderr, naming the unexpected id/type, with explicit "this resource
   was not recorded by this run") versus the existing `[DESTROYED] ... (recovered via label
   query, run ...)` wording reserved for the anticipated empty-id branch. Destroy both kinds
   either way (silent reaping of a genuine leak would reproduce the original incident's outcome
   at a one-step remove); only the log severity/wording differs. This is a design decision the
   task explicitly asks to be made, not merely implemented — recorded here as the recommended
   answer for the implementation plan to adopt or override.

5. **New/extended regression coverage, in `tests/test-solver-offload-run-dryrun.sh` (and a
   matching case for `solver-offload-snapshot.sh`, which currently has no dedicated dry-run test
   file at all — confirm during planning whether one needs to be created)**: add a case where
   the stub adapter's `provider_create` returns a **non-empty, valid** id AND the stub
   `provider_list_owned` is made to additionally report a **second** resource under the same
   label (simulating a leaked snapshot or a duplicate create). Assert both the originally-known
   id and the extra owned-listing resource are destroyed. This is the case existing case 7 does
   not cover (case 7 only exercises the empty-id branch) and is precisely the case that fails
   today, since the non-empty-`SERVER_ID` branch currently never calls `provider_list_owned` at
   all. This is the test the task asks for: one that "fails if a future edit reintroduces the
   identifier-only decision" — it fails on the *current* code (pre-fix) and must pass once
   recommendation 1 lands, and reverting recommendation 1 later would make it fail again.

## Decisions

- Confirmed via code reading that the two specific bugs named in the task description (merged
  stdout/stderr capture; fallback branch that only decided record-closure rather than
  destroying) are already fixed and verified by existing passing tests — this task's own
  description's framing ("this is not that repair") is accurate and no re-fix of those two
  specific defects is in scope.
- Identified the precise remaining gap as the non-empty-`SERVER_ID` branch's total bypass of
  `provider_list_owned` in both `do_destroy` and `cleanup_on_exit` — this is the concrete code
  location an implementation plan should target, rather than a vaguer "add more disposal
  checks" framing.
- Identified `solver-offload-reap.sh`'s `reap_one_run` as the already-correct template for the
  general guard (unconditional label-scoped query, never gated on a cached id) — recommend
  reusing/sharing its logic rather than designing a new mechanism from scratch.

## Risks & Mitigations

- **Risk**: querying `provider_list_owned` unconditionally on every exit (rather than only on
  the empty-id branch) adds one extra provider API round-trip to every successful run's normal
  exit path. **Mitigation**: this is the same cost `solver-offload-reap.sh` already accepts for
  every run it processes, and the transport already tolerates comparable per-step API latency
  (`provider_wait_ready` polls repeatedly); the safety gain (catching a leaked second resource on
  the common path, not only via a separate manual reaper invocation) outweighs one additional
  label-scoped list call per run.
- **Risk**: collapsing three implementations into one shared function could change `do_destroy`'s
  or `cleanup_on_exit`'s exact exit code / message text, which existing tests assert on verbatim
  (e.g. `grep -q "destroy recovered-id-999 server"` in case 7). **Mitigation**: preserve the
  existing message vocabulary (`[DESTROYED]`, `[ERROR] ... finish with: ...`) in the shared
  function's output, and update/extend tests in the same phase as the refactor rather than after.
- **Risk**: distinguishing "anticipated empty-id recovery" from "genuine leak" (recommendation 4)
  by cross-checking against `run.json`'s `resources[]` could itself mis-fire if a resource is
  correctly recorded with `id_known:0` but the run was resumed under a different process (the
  resume path in `solver-offload-run.sh` already re-reads `resources[]` for a different purpose —
  recovering `SERVER_ID`/`HOST_IP` on resume). **Mitigation**: match on resource *type* plus
  *label* (not a specific id) against the full `resources[]` array (both `id_known:0` and
  `id_known:1` entries), so a resumed run's already-known resource is still recognized as
  anticipated, not reported as a leak; verify this with a dedicated resume-plus-leak test case
  during implementation.

## Context Extension Recommendations

- **Topic**: Disposal-authority pattern for the cloud offload transport.
- **Gap**: `context/project/solver/domain/cloud-offload.md`'s "Disposal" paragraph currently
  documents only the already-fixed empty-id fallback behavior; it will become stale (describing
  a bypassed branch as the complete picture) once this task's "owned-listing is the unconditional
  authority" change lands.
- **Recommendation**: when implementing, update that paragraph in the same phase as the code
  change (hand-edit, not regeneration — it is prose, not a generated surface) to state the new
  unconditional-authority behavior and the shared-function de-duplication, rather than leaving a
  stale description of superseded fallback-only logic in place.

## Appendix

- Files read in full: `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `solver-offload-snapshot.sh`, `solver-offload-reap.sh`,
  `lib/solver-offload-provider.sh`, `lib/solver-offload-provider-hetzner.sh`,
  `lib/solver-offload-runstate-lib.sh` (partial), `tests/test-solver-offload-run-dryrun.sh`,
  `tests/test-solver-offload-provider-seam.sh` (partial), `context/project/solver/domain/cloud-offload.md`.
- Searches: `grep -rn solver-offload-reap` (confirmed never invoked programmatically, only named
  in error strings); `git log --all -S "SERVER_ID being empty"` / `-S "advisory line"` /
  `-S "provider_list_owned"` to locate the originating incident and its fix commits (`c4a0b3498`,
  `88ab0d859`, `b421cfb77` under task 791); `jq` query against `specs/state.json` to confirm
  sibling tasks 801/802 are unrelated in scope.
- Incident record: `specs/791_solver_cloud_offload_transport/issues.jsonl` entry
  `iss_1796877011510_Fg3U9y` (the source of this task's own description).
