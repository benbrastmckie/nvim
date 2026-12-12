# Research Report: Offload Capacity Headroom Refusal

## Metadata (required)

- **Task**: 829 - offload_capacity_headroom_refusal
- **Started**: 2026-12-12T16:10:00Z
- **Completed**: 2026-12-12T16:45:00Z
- **Effort**: implementation estimated at 1-1.5 hours: one adapter function signature/body
  change plus one preflight call-site update (~50-70 lines), plus new test cases in one existing
  suite (~60-90 lines)
- **Dependencies**: None declared in state.json. No file-scope overlap with the two concurrent
  siblings this cycle (827: `solver-offload-run.sh`; 828: snapshot/dispose/reap/fingerprint libs)
- **Sources/Inputs**:
  - Source store (edit target, matches the task's own `file_scope`):
    `agent-system/extensions/solver/scripts/solver-offload-preflight.sh`,
    `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh`
  - Adjacent source-store files read for contract/context (not edited):
    `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh`,
    `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
    `agent-system/extensions/solver/scripts/lib/solver-offload-cost-lib.sh`,
    `agent-system/extensions/solver/scripts/solver-offload-candidate-check.sh`,
    `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`,
    `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json`
  - Reference implementation (a different repository's source tree, read directly):
    `/home/benjamin/Projects/Sapience/sapience-hackathon/scripts/check-offload-headroom.sh`,
    `.../specs/039_control_artifact_replay_key_agreement/plans/01_*.md` (Phase 11),
    `.../specs/039_control_artifact_replay_key_agreement/notes/05_capacity-gate.md`,
    `.../docs/offload.md`
  - Live provider reads this session (`hcloud` 1.64.1-dev, token from `/run/secrets/hcloud_token`,
    confirmed present and readable): `hcloud server list -o json`, `hcloud server-type list -o
    json`, `hcloud server-type describe cpx51 -o json`, and direct `curl` probes of
    `GET /v1/limits`, `/v1/quotas`, `/v1/resource_limits`, `/v1/pricing`
  - Sibling task artifact (read for cross-reference only, not edited):
    `specs/825_offload_mechanical_safety_guards/reports/01_offload-safety-guards-research.md`
    and the now-landed Guard 1/2/3 commits it describes
  - `specs/state.json`'s own `project_number: 829` entry (for `file_scope`, `dependencies`)
- **Artifacts**: `specs/829_offload_capacity_headroom_refusal/reports/01_capacity-headroom-refusal-research.md`
- **Standards**: status-markers.md, artifact-management.md, tasks.md, report-format.md
- **Landing Target**: library modules — the solver extension's offload scripts under
  `agent-system/extensions/solver/scripts/` (`lib/solver-offload-provider-hetzner.sh`,
  `solver-offload-preflight.sh`), resolved from `.claude-extensions.json`'s
  `extensions.solver.source_dir`, per `.claude/rules/source-store-deploy-boundary.md`

## Executive Summary

- The description's core factual claims are all confirmed, several of them re-verified live
  this session rather than only read from code: `provider_quota_report` sums dedicated vCPU
  cores correctly across the unfiltered account-wide server list and then only ever prints
  `[INFO]`, so preflight check (f) structurally cannot FAIL today.
- A complete, tested reference implementation exists and is directly portable:
  `check-offload-headroom.sh` (Phase 11, task 39, `/home/benjamin/Projects/Sapience/sapience-hackathon`,
  status `[COMPLETED]`). It already does everything this task's description asks: a recorded
  conservative limit against a measured interval, a dedicated-vs-shared distinction, an
  availability-correct (never price-inferred) alternative-shape suggestion on refusal, and a
  boot-condition assertion (disk/arch) against the retained snapshot image.
- **The "second independent fix" the description names is already correctly implemented in
  this source store** — `provider_server_types` (used by preflight check (c)) reads
  `locations[].available`, never `prices[]` presence, and this was re-verified live this
  session against the exact trap case (`cpx51`/`hel1`: a published hourly rate alongside
  `available: false`). The work here is to *preserve* that correctness when absorbing the
  reference gate's own alternative-shape logic, not to fix a defect that exists in this store.
- The task's `file_scope` (`solver-offload-provider-hetzner.sh`,
  `solver-offload-preflight.sh`) is sufficient for the headroom comparison itself, but does
  **not** reach `solver-offload-run.sh`, whose own internal "preflight" step never calls
  `provider_quota_report` at all today — it only calls the generic `provider_preflight` and the
  (already-landed, task 825) `campaign_ceiling_check`. Closing check (f) alone fixes the
  *standalone* preflight script's own false confidence; it does not by itself close the
  measured incident's actual race, which was between two separate script invocations 40 s
  apart. See Recommendation 7.
- No lockfile is needed or recommended; the live, unfiltered `hcloud server list` read
  `provider_quota_report` already performs is itself the authoritative, crash-proof registry —
  confirmed as the right call by reading `solver-offload-run.sh`'s own disposal/reap code, which
  already treats that same list as ground truth.

## Context & Scope

The task asks for two changes, both scoped to two source-store files already named in the
task's own `file_scope`: make preflight check (f) able to FAIL against a recorded dedicated-core
headroom limit, and confirm/preserve availability being read from `locations[].available` rather
than inferred from `prices[]` presence. This round re-derived every mechanical claim in the
description against live code and, where an hcloud token was available in this environment
(it is — confirmed this session, in contrast to a now-stale environment note from an earlier
session), against the live provider API directly, rather than carrying the description's figures
forward unverified. No file was edited; no provider-mutating call was made (no server, snapshot,
or SSH key was created, modified, or destroyed).

## Findings

### Codebase Patterns

1. **Check (f) is structurally incapable of failing today.**
   `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` line ~194 calls
   `provider_quota_report` with no arguments and no exit-code check — it is not part of the
   `FAILURES` accounting at all (contrast with checks (a)-(e), which each do
   `FAILURES=$((FAILURES + 1))` on failure). `provider_quota_report` itself
   (`lib/solver-offload-provider-hetzner.sh:352-360`) sums
   `.[] | select(.server_type.cpu_type == "dedicated") | .server_type.cores` from an unfiltered
   `hcloud server list -o json`, prints it as `[INFO] account-wide: N server(s), M dedicated
   vCPU core(s) in use`, then a second `[INFO]` line stating no limit endpoint exists, and
   `return 0` unconditionally.

2. **The availability-vs-price fix is already correctly implemented, not missing.**
   `provider_server_types()` (`lib/solver-offload-provider-hetzner.sh:91-109`), the function
   preflight check (c) consumes, filters on `select([.locations[]? | select(.name == $loc and
   .available == true)] | length > 0)` — i.e. exactly `locations[].available`, never `prices[]`
   membership. Its own header comment already names the `cpx11` trap case from a prior round.
   `git log` shows this file (and this function) unchanged since task 791's initial adapter
   commit, so this is not a recent fix riding in alongside this task's own work — it predates
   this task. A repo-wide grep for any other place that reads `.prices[]` or `price_hourly` as
   an availability signal found none; `cost_lookup_shape`/`cost-lib.sh` only ever prices a shape
   already assumed chosen, from a static tracked table, and never infers availability from it.

3. **`solver-offload-run.sh`'s own "preflight" step never calls `provider_quota_report` at
   all.** Its `preflight)` case (lines ~292-306) calls `toolchain_assert_staging_support`,
   `provider_preflight` (generic reachability/token/CLI checks only — no server-type or
   dedicated-core logic), and `campaign_ceiling_check` (the task-825 Guard 3 cumulative-dollar
   check). None of these touch dedicated-core headroom. This means today's measured incident's
   real shape — a standalone `solver-offload-preflight.sh` PASS, then a separately-launched
   `solver-offload-run.sh` refused by the provider ~40 s later — has two independent causes: (i)
   check (f) cannot fail (this task's stated target), and (ii) even a fixed check (f) lives in a
   script the actual provisioning path never re-invokes. `solver-offload-run.sh` is outside this
   task's `file_scope` (confirmed against `specs/state.json`'s `project_number: 829` entry), so
   closing (ii) is a follow-up, not part of this task — see Recommendation 7.

4. **`provider_quota_report` is one of the 14 contract functions** asserted present on every
   adapter (`lib/solver-offload-provider.sh:16-29`, `_solver_offload_provider_contract`). Its
   doc comment already reads "reports current usage against the account's resource limit" —
   the contract's own framing anticipates a comparison, even though the sole real adapter
   (hetzner) does not yet perform one. The only other three references to the function name are
   no-op stub definitions (`{ :; }`, no parameter list) in
   `test-solver-offload-runstate.sh`, `test-solver-offload-preflight-shape.sh`, and
   `test-solver-offload-run-dryrun.sh` — none constrain or depend on its signature, so adding
   parameters to the real implementation is a safe, non-breaking change against the existing
   test suites.

5. **No existing test exercises check (f)'s PASS/FAIL behavior.** The three test files that stub
   `provider_quota_report` all reduce it to a no-op specifically so it stays out of their own
   assertions; `test-solver-offload-preflight-shape.sh` (the suite closest in subject matter)
   tests only `default_shape` resolution (checks (a)-(c)'s inputs), not check (f)'s outcome.
   Adding the new FAIL/PASS behavior currently has zero regression coverage.

### Live Re-Verification (this session, not carried)

An `HCLOUD_TOKEN` is live and readable in this environment this session (`/run/secrets/hcloud_token`,
confirmed present, `hcloud` 1.64.1-dev confirmed on PATH) — unlike a prior session's memory note
recording no active context. This made direct re-verification possible rather than relying only
on the description's and the reference repository's carried figures:

- `hcloud server list -o json` → `[]`. **0 servers, 0 dedicated vCPU cores in use, right now**,
  on this account.
- `GET /v1/limits`, `/v1/quotas`, `/v1/resource_limits` → `404` each, confirmed by direct `curl`
  against `api.hetzner.cloud` with the live token. `GET /v1/pricing`'s top-level `pricing` object
  carries no limit- or quota-shaped key (`currency`, `floating_ip(s)`, `image`,
  `load_balancer_types`, `primary_ips`, `server_backup`, `server_types`, `vat_rate`, `volume`).
  The description's "no API to ask" claim is confirmed live, not carried.
- `hcloud server-type describe cpx51 -o json` → `cpu_type: shared`, and all three EU locations
  (`fsn1`, `nbg1`, `hel1`) carry `available: false` with a `deprecation.unavailable_after:
  2025-12-31T23:59:59Z`, **while** the same shape still publishes a live `hel1` hourly rate of
  `0.1338`. This is the exact "published rate while unavailable" trap the description and the
  reference gate both name, reproduced live this session rather than only read from a comment.
- The account's dedicated-core **limit itself** cannot be read by any endpoint (confirmed above),
  and this round did not provoke a refusal to measure it directly — doing so deliberately costs
  money and, per the reference implementation's own header note, "tells the provider's abuse
  heuristics a strange story" for no narrowing benefit beyond what is already recorded. The
  `[16, 31]` interval and the `19` console reading below are therefore carried, not re-derived.

### The Reference Implementation (External Repository)

`/home/benjamin/Projects/Sapience/sapience-hackathon/scripts/check-offload-headroom.sh`
(introduced by that repository's task 39, Phase 11, status `[COMPLETED]` in that repository's
own plan) is a complete, already-exercised solution to exactly this task's two stated fixes,
combined into one gate:

- **Recorded limit as a measured interval**, not a looked-up number: `LIMIT_CONSERVATIVE=16`,
  `LIMIT_INTERVAL="[16, 31]"`, derived in a comment from "16 dedicated cores were in use
  (one ccx43) and a request for 16 more was refused" [CARRIED-UNVERIFIED:
  `/home/benjamin/Projects/Sapience/sapience-hackathon/scripts/check-offload-headroom.sh`
  header comment, plus `specs/039_control_artifact_replay_key_agreement/notes/05_capacity-gate.md`,
  "The limit, recorded as the measured interval it is" section]. The gate refuses only above the
  conservative end and prints the whole interval in its refusal text.
- **Dedicated-vs-shared distinction**: a `shared`-cpu_type request bypasses the allowance check
  entirely and says explicitly that headroom was not consulted, not that it was found — avoiding
  a misleading PASS framing.
- **Availability read correctly**: its own `avail()` helper reads only
  `locations[].available`, with an explicit comment ("A published rate for {loc} is not
  availability: a deprecated shape keeps its rate") — the same discipline already present in
  this source store's `provider_server_types`, confirmed independently rather than copied.
- **Actionable refusal**: on refusal it lists shared alternatives in the same location that are
  both available and large enough on disk to boot the target image, each with cores/memory/rate.
- **A test seam** (`CHECK_OFFLOAD_HEADROOM_FAKE_USED_CORES`) lets the refusal path be exercised
  on an idle account without a live refusal, loudly announcing itself whenever active so a faked
  verdict can never be mistaken for a live one — directly reusable as a design for this task's
  own new test coverage (Recommendation 5).
- A companion council-read data point: that repository's `docs/offload.md` records "The
  account's dedicated-vCPU limit is **19**, read from the console on 2026-12-09"
  [CARRIED-UNVERIFIED: `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/offload.md`,
  "One full suite" section]. This is consistent with, but more precise than, the `[16, 31]`
  measured interval (19 falls inside it), and is itself three days older than the measured
  refusal. Console-reported account limits are not guaranteed stable (support can raise them on
  request), so the conservative, refusal-tolerant `16` the reference gate actually uses — rather
  than the more precise but single-sourced `19` — is the safer constant to port, and this report
  recommends keeping that choice rather than tightening to `19`.
- This script is **not wired into any caller** in that repository (confirmed by grep: every
  other match of its name is inside its own file) — it is a standalone, manually-invoked gate.
  Nothing about its absorption into the solver extension depends on how that repository
  eventually calls it.

### Generated/Derived Companion Surfaces

- `.claude/scripts/solver-offload-preflight.sh` and
  `.claude/scripts/lib/solver-offload-provider-hetzner.sh` in **this** repository are deployed
  mirrors of the two source-store files this task edits, regenerated by
  `bash .claude/scripts/deploy-headless.sh`. They go stale the moment this task's edits land in
  the source store, until that command is re-run — ordinary post-edit redeploy, not a special
  hazard.
- The same two files are also deployed, independently, into two other repositories on this
  machine: `/home/benjamin/Projects/Sapience/sf1-engine/.claude/scripts/...` and
  `/home/benjamin/Projects/Sapience/sapience-hackathon/.claude/scripts/...`. Both were confirmed
  this session to currently be **byte-identical** to this source store's current (pre-fix)
  copies for `solver-offload-preflight.sh`; `sapience-hackathon`'s copy of
  `solver-offload-provider-hetzner.sh` is also byte-identical, while `sf1-engine`'s copy of that
  one file is already missing an unrelated, separately-landed addition
  (`provider_snapshot_list_all`), i.e. it was already stale before this task. None of these
  three deployed mirrors are owned by this task or this repository's own deploy script — each
  consuming repository must redeploy independently once this fix lands upstream, exactly the
  pattern task 825's own report recorded as Recommendation 2 for its own (different) guards.
  No hand-authored region survives regeneration in any of these three files: they are fully
  generated mirrors with no sub-region carve-out.
- No part of `offload-pricing.json`, `offload-policy.json`, or any other tracked domain doc in
  this extension is a generated/derived surface that this task's edits would force stale; they
  are hand-authored data files this task does not touch.

## Decisions

1. **Absorb the reference gate's mechanism, not its file.** The reference `check-offload-headroom.sh`
   is a separate repository's own standalone script with its own CLI, its own Python inline
   interpreter, and its own JSON plumbing; porting it verbatim would duplicate logic this source
   store's `provider_server_types`/`provider_quota_report` already partly own. The mechanism to
   absorb is: (a) the recorded conservative interval as a named constant with its derivation in
   a comment, (b) the dedicated-vs-shared bypass, (c) the availability-correct alternative-shape
   listing, (d) the boot-condition style of assertion where applicable. These belong inside
   `provider_quota_report` itself (hetzner adapter) and its one call site in
   `solver-offload-preflight.sh`, matching this task's own `file_scope`.
2. **No lockfile.** `solver-offload-run.sh`'s own disposal/reap logic already treats the live,
   unfiltered `hcloud server list` as the authoritative registry (see `provider_list_owned`,
   `provider_list_all`, and the reap script's use of them) — the same data source
   `provider_quota_report` already reads. A separate lease file would introduce exactly the
   stale-lease-after-crash hazard the description warns about, for no additional safety the live
   read does not already provide. This matches the description's own stated reasoning and this
   report found no code pattern anywhere in the extension that contradicts it.
3. **Keep the limit as a script-level constant with a derivation comment, not a policy JSON
   field.** `offload-policy.json`'s existing fields (`ceiling_usd`, `campaign_ceiling_usd`,
   `default_solve_site`, `default_shape`) are all *operator* authorization choices; the
   dedicated-core limit is a *measured provider fact*, the same category as the rates in
   `offload-pricing.json` — but unlike those rates, it cannot be read live, so it is recorded as
   code with a comment rather than as data with a `read_at`/`source` pair the way the pricing
   table already is. This mirrors the reference implementation's own choice exactly.
4. **Port the conservative `16`, not the more precise but single-sourced `19`.** See the
   reference-implementation finding above; the four-day-older console reading corroborates but
   does not supersede the measured refusal interval, and the conservative value costs nothing on
   a false refusal while the looser value risks reproducing the measured incident.

## Recommendations

1. **Change `provider_quota_report`'s signature and body** (hetzner adapter only — the one real
   adapter) to accept the requested `<server_type>` and `<location>`: resolve the requested
   shape's `cores`/`cpu_type` from a live `hcloud server-type describe`/`list` read (reusing the
   JSON `provider_server_types` already fetches rather than a second shape-list parse where
   avoidable); for a `shared` request, print a PASS-shaped line stating the allowance was not
   consulted and return 0; for a `dedicated` request, sum cores from the unfiltered account-wide
   server list exactly as today, add the requested shape's own cores, and compare against a new
   named constant (`SOLVER_OFFLOAD_HETZNER_DEDICATED_CORE_LIMIT_CONSERVATIVE=16`, with the
   `[16, 31]` interval in a comment) — printing `[FAIL]`-shaped output and returning 1 on
   exceeding it, `[PASS]`-shaped output and returning 0 otherwise. Call-site update needed: the
   stub no-op definitions in the three test files remain valid since bash does not enforce
   function arity.
2. **Update `solver-offload-preflight.sh`'s check (f) call site** to pass `"$SERVER_TYPE"
   "$LOCATION"`, capture the exit code, and fold it into `FAILURES` like checks (a)-(e) — it is
   currently the one check excluded from that accounting.
3. **Port the availability-correct alternative-shape suggestion** on a check-(f) FAIL: list
   shared-cpu_type shapes available (via `locations[].available`, reusing
   `provider_server_types`'s existing filter rather than re-deriving a second availability read)
   in the requested location, with cores/memory and, where prescribable, their rate from
   `offload-pricing.json` via `cost_lookup_shape` (absent-is-silent on a price-table miss,
   consistent with that function's own miss contract) — so the refusal names a next step rather
   than only stating a cause.
4. **Update both files' comments that currently call `provider_quota_report` "NOT a headroom
   check"** once the comparison is real — this exact correction was already recorded as a named
   follow-up by the reference task's own notes
   [CARRIED-UNVERIFIED: `.../notes/05_capacity-gate.md`, "Follow-ups recorded..." item 1], and
   leaving the old comment in place after this task lands would misdescribe the new behavior to
   the next reader.
5. **Add new test cases to `test-solver-offload-preflight-shape.sh`** (the suite closest in
   subject matter, already isolated via a stub adapter) covering: a dedicated request that would
   push the stub's seeded usage over the conservative limit (FAIL, named interval in output), a
   dedicated request within the limit (PASS), a shared request (PASS, "allowance not consulted"
   wording, never consulting the stub's seeded usage), and a boundary case exactly at the
   conservative limit. A test seam mirroring the reference gate's
   `CHECK_OFFLOAD_HEADROOM_FAKE_USED_CORES` (or reuse of the existing stub-adapter pattern this
   suite already uses to seed `provider_server_types`'/`provider_quota_report`'s inputs) avoids
   needing a live refusal to exercise the FAIL path.
6. **File a follow-up task (new task, out of this task's `file_scope`) to wire the same
   comparison into `solver-offload-run.sh`'s own "preflight" step**, beside its existing
   `campaign_ceiling_check` call. Without this, the measured incident's actual two-invocation
   race (a separately-run `solver-offload-preflight.sh`, then a later `solver-offload-run.sh`
   that never re-checks) persists even after this task lands, because the fixed check only lives
   in the standalone advisory script, not in the script that actually calls `provider_create`.
7. **File a follow-up (out of this task's `file_scope`) adding the shared alternative shapes
   this new refusal would name to the tracked `offload-pricing.json`**, so a same-cycle fallback
   to a named alternative can actually be priced through `solver-offload-estimate.sh` without an
   operator having to hand-build an overlay table the way the reference repository's own task 39
   had to. This is the same gap that task's own follow-up note recorded
   [CARRIED-UNVERIFIED: `.../notes/05_capacity-gate.md`, "Follow-ups recorded..." item 2].
8. **Redeploy** this repository's own `.claude/` mirror after landing (`deploy-headless.sh`), and
   record the `sf1-engine`/`sapience-hackathon` deploy gap as a note for whoever next works in
   those repositories — this task has no mechanism to redeploy a different repository and should
   not attempt to.

## Risks & Mitigations

- **The recorded `[16, 31]` interval could be stale if the account's limit changes** (a support
  request could raise or lower it). Mitigation: a false refusal (limit actually higher than 16)
  costs only a re-read and is explicitly named in the refusal text as conservative, not certain
  — the same posture already adopted by the reference implementation and recorded as Decision 4
  above; a false PASS (limit actually lower than measured) is bounded by the measured refusal
  itself and degrades to exactly today's provider-side refusal, which is the status quo this
  task improves on rather than regresses from.
- **Changing `provider_quota_report`'s signature is a contract-function change.** Mitigation:
  confirmed only one real adapter (hetzner) implements it non-trivially, and all three test-file
  stub definitions are argument-count-agnostic no-ops, so no existing caller or stub breaks.
- **Porting the reference gate's alternative-shape suggestion risks reintroducing the
  prices[]-as-availability trap if written fresh instead of reusing `provider_server_types`'s
  existing filter.** Mitigation: Recommendation 3 above explicitly calls for reuse, not a
  parallel re-implementation, specifically to avoid this.
- **Three repositories carry deployed mirrors of the files this task edits.** Mitigation:
  Recommendation 8; each repository's own redeploy is out of this task's reach and is recorded
  as a note rather than attempted here.

## Context Extension Recommendations

None identified. The existing domain docs (`cloud-offload.md`, `offload-authorization.md`, the
provider contract comment in `solver-offload-provider.sh`) already describe the 14-function
contract and the authorization ladder at the right level of detail; this task's own comment
updates (Recommendation 4) are in-file corrections, not a gap in `.claude/context/`.

## Appendix

- Live commands run this session (read-only; no resource created, modified, or destroyed):
  `hcloud server list -o json`; `hcloud server-type list -o json`; `hcloud server-type describe
  cpx51 -o json`; `hcloud context list`; `hcloud version`; `curl -H "Authorization: Bearer $TOK"
  https://api.hetzner.cloud/v1/{limits,quotas,resource_limits,pricing}`; `git log --oneline` and
  `git log -p` against `solver-offload-provider-hetzner.sh`; `diff` of the three repositories'
  deployed mirrors against this source store's current files.
- Reference-implementation paths cited above are absolute filesystem paths into a separate,
  unrelated local repository (`/home/benjamin/Projects/Sapience/sapience-hackathon`), read
  directly this session for this comparison; nothing there was modified.
- Carried, not re-derived this round, each marked at point of use above: the `[16, 31]` measured
  interval and its derivation narrative; the `19`-core console reading dated 2026-12-09; the two
  "Follow-ups recorded" items from the reference task's own notes file. Re-provoking the refusal
  to re-derive the interval was deliberately not attempted (see "Live Re-Verification" above).
