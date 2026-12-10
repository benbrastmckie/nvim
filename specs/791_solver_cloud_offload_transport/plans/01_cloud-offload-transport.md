# Implementation Plan: Task #791

- **Task**: 791 - Heavy solving runs on a rented CPU, with the oleans landing back in the repository
- **Status**: [IMPLEMENTING]
- **Effort**: 17 hours
- **Dependencies**: None open (790, the `solver` extension rename, is `[COMPLETED]`)
- **Research Inputs**: specs/791_solver_cloud_offload_transport/reports/01_cloud-offload-transport.md
- **Artifacts**: plans/01_cloud-offload-transport.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Plan Tier**: phased
- **Starting commit**: `9f5e66c41`

## Overview

Build the Lake-target offload transport inside the `solver` extension's source store: a
provider-agnostic run script that provisions a rented machine, ships the target repository's
source to it, builds one Lake target there with the artifact cache enabled, stages the root
package's build outputs, brings them home, unstages them into the local Lake cache, and destroys
the machine on every exit path including a crash. One provider adapter file holds every
provider particular. A mechanical root-package guard refuses any staging set containing a
dependency artifact. A fingerprinted snapshot pays the cold dependency build once. The work is
done when one real control's outputs are shown landing locally and replaying without re-solving,
with before/after timings recorded, and when the same sequence works from a second, clean
checkout.

### Research Integration

The research report is integrated as follows, and four of its recommendations become mechanical
obligations rather than advice:

- **Toolchain resolution** (Recommendation 1) becomes `lib/solver-offload-toolchain-lib.sh` plus
  a hard precondition: resolve `lake` through the target repository's own `lean-toolchain` pin
  and assert that `lake cache --help` lists `stage`/`unstage` before any other work. Re-verified
  live this round: the pinned toolchain (`leanprover/lean4:v4.35.0`) gives Lake
  `5.0.0-src+eb6cafb` with all eight cache subcommands; this machine's default elan toolchain
  gives Lake `5.0.0-src+2fcce72` (Lean 4.27.0-rc1) exposing only `get` and `put`.
- **Tag-scoped ownership** (Recommendation 2) becomes the durable run-state record plus a reaper
  that acts only on resources carrying this task's own label. The account is confirmed
  multi-tenant with a live billing server at plan time (see Premise Re-Validation below).
- **Structural root-package check** (Recommendation 3) becomes `lib/solver-offload-guard-lib.sh`,
  checking the mappings file's recorded output paths against the root package's own build-output
  prefix rather than against a `.so`/`.a` denylist.
- **`git bundle` transport and the `setsid nohup` + remote sentinel build pattern**
  (Recommendation 4) are adopted rather than re-derived; the dropped-SSH-connection failure mode
  the prior art recorded is designed against from the start.
- **The manifest/`EXTENSION.md` contradiction** (Recommendation 5) is resolved: the manifest's
  `provides.scripts` is reconciled in every phase that adds a script, and `EXTENSION.md`'s
  "Deliberately does not provide: ... scripts" sentence is corrected in the registration phase.
- **The snapshot invalidation rule** (Recommendation 6) is narrowed exactly as recommended: the
  `lean-toolchain` file's content plus the pinned revisions of dependencies that build native
  artifacts, not "the manifest" in general.
- **Re-check live account state before provisioning** (Recommendation 7) becomes a precondition
  the preflight script runs, not a note for an agent to remember.

### Premise Re-Validation

The dispatch flagged the whole `## Description` as a trigger-class line. Each checkable claim was
checked this round against the prior report and against live state; the result is stated even
where it only confirms the description.

| Claim | Result this round |
|-------|-------------------|
| Lake 5.0.0 carries `build -o` and `cache stage/unstage/add/get/put/put-staged/clean/services` | **CONFIRMED LIVE**, with a refinement: all eight are present only under the target repository's own pin. The default elan toolchain on this machine exposes only `get`/`put`. |
| The laptop runs `lake cache unstage <dir>` | **CONFIRMED AND SHARPENED LIVE**: `unstage <dir>` reads the mappings at the FIXED filename `outputs.jsonl` inside the staging directory, and `stage <mappings> <dir>` copies the mappings file in. That fixed filename is the guard's single attachment point on both sides. |
| `hcloud` 1.70.0 is on the machine | **CORRECTED LIVE**: `hcloud 1.64.1-dev` at `~/.nix-profile/bin/hcloud`. Not a blocker — account and token both work with it. |
| The token is readable from `/run/secrets/hcloud_token` | **CONFIRMED LIVE**: readable, 64 bytes. |
| The provider answers | **CONFIRMED LIVE 2026-12-10**: `server list`, `image list --type snapshot`, `ssh-key list` and `server-type list` all answered. SSH key `hamsa` (id 133674825) is registered. |
| `hcloud datacenter describe <dc>` is a usable precondition | **REFUTED LIVE**: `API functionality was removed (deprecated_api_endpoint)`. The preflight uses `hcloud location list` / `hcloud server-type list` instead. |
| The unit of offload is a Lake target; dependency artifacts are a separate tree | **STRUCTURALLY CORROBORATED LIVE**: the target repository's `.lake/build/ir/` holds only `LogosAgentSystems`; all twelve dependencies build under `.lake/packages/<dep>/`. |
| A full `check-all.sh` run took 9654 s, logged at `specs/021_.../probes/phase6-logs/full1.log` | **CARRIED from the research report**, which resolved the dispatch's bracketed `[UNRESOLVED PRIOR-ART PATH]` note: the file is under `specs/archive/021_...`, not `specs/021_...`. Not re-read this round (another repository, out of this task's edit scope). |
| One target peaked at 48.6 GB; earlyoom has stopped builds; `#in_turn` serialises at 43 sites | **CARRIED-UNVERIFIED** from the task description. Measured in the solving repository, not re-derived here; nothing in this plan's scope depends on the exact figures. |
| COLD START: 8.4 GB of built dependencies | **CARRIED-UNVERIFIED** from the task description. Adjacent figures that ARE measured: the prior art's real cold 12-package build took 935 s, and the resulting snapshot's `image_size` is **confirmed live this round** at 2.76 GB (snapshot 467071519, description "sf1-measure deps built at d8a0be1, lean 4.35.0, 12 packages"). The plan treats the snapshot size as the measured quantity and the 8.4 GB as an on-disk estimate to confirm during the warm-image phase. |
| lean4 issues 16924 and 15958 describe non-atomic concurrent restores and dependency artifacts scoped to the requesting root | **CARRIED from the research report**, which fetched both live (HTTP 200, both open). Not re-fetched this round. |
| The account is shared and has a running, billing machine that this task did not create | **CONFIRMED LIVE 2026-12-10**: server 179837001 (`sf1-measure`, `ccx43`, `hel1`) still `running`. A blanket destroy would destroy another task's live work. |
| `EXTENSION.md` says "Deliberately does not provide: ... scripts" | **CONFIRMED LIVE**, plus a NEW plan-time finding: that file is **exactly 60 lines**, sitting on `check-extension-docs.sh` Rule U's 60-line ceiling. Adding Cloud Offload prose requires a same-phase trim (Phase 9). |

### Recorded Gate Baselines

Measured at plan time against starting commit `9f5e66c41` (2026-12-10), so the implementer
compares against a number this plan committed to:

- `bash .claude/scripts/check-extension-docs.sh --quiet` → **exit 0, PASS for all 18 extensions**
  (`solver` PASS).
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 .` → **exit 0, 4 checks, 0 failures**
  (gate 3 doc-lint PASS; gate 5 declared-vs-deployed parity and content-hash equality PASS;
  gate 13 whole-tree orphan detection PASS).

Both are green at the starting commit, so absolute criteria are legitimate on them — with one
exception this plan designs around: gates **5** and **13** compare the deployed tree against the
source store, and Phases 1-9 deliberately commit source-store files that are not yet deployed.
Those two gates therefore go red by this task's own doing from Phase 1 onward, and every phase
before Phase 10 defers them **by name to Phase 10** rather than asserting a clean pass. Gate 3
is kept green throughout instead of deferred, because its only source-store-driven failure here
(Rule Q, a script on disk absent from `provides.scripts`) is reconciled in the same phase that
adds the script.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap flag was set; no roadmap
consultation applies.

## Goals & Non-Goals

**Goals**:

- A `solver`-extension script set that provisions, syncs, builds, stages, returns, and destroys,
  idempotently and resumably, with destruction on every exit path including an outright kill.
- Exactly one file naming any provider particular, with a mechanical check that no provider name
  leaks anywhere else in the extension.
- A root-package guard that lives in code and refuses a staging set containing a dependency
  artifact, anchored structurally on package ownership rather than on file extensions.
- A fingerprinted warm image that pays the cold dependency build once and states, mechanically,
  what invalidates it.
- One real control's outputs shown landing locally and replaying without re-solving, with
  before/after timings recorded in the task's own `records/`.
- The toolchain's own caveats recorded where a reader meets them: in each script's header where
  the caveat bites, and consolidated in one context note.
- The whole sequence working from a second, clean checkout of the target repository.

**Non-Goals**:

- The cost model and the cost estimate (settled separately; `docs/offload.md` in the solving
  repository already holds them).
- Implicit routing of a build to the rented machine, and its authorisation.
- Any change to the solving repository's own Lean encoding, or to that repository at all beyond
  reading it and writing into its local Lake cache.
- Ollama. Recorded as ruled out — hosted token-billed inference, no job submission, no machine
  rental, no object storage, no file transfer — so the question is not reopened.
- A remote Lake cache service (`lake cache put`/`get` against Reservoir or S3). The transport is
  staging-directory-based; the service path is out of scope.
- Re-adding the provider CLI or the token. Both are machine configuration settled elsewhere;
  this task starts from the credential that exists and only records what the script must check.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A destroy step lists or deletes a machine it did not create | H | M | Every created resource carries a run-scoped label; every "what's mine" query and the reaper filter on that label. No code path ever enumerates the account unfiltered for deletion. Confirmed live at plan time: another task's `ccx43` is running right now. |
| A rented machine outlives its run because the script was killed outright, so no `trap` fired | H | M | Disposal is driven by a durable on-disk run record written before the create call returns, not solely by `trap ... EXIT`. `solver-offload-reap.sh` destroys from that record on a fresh invocation after a crash, and reports what is still running. Phase 6 proves this against a real interrupted run. |
| A dependency's native artifact is staged and corrupts a later local build | H | M | The guard refuses structurally on package ownership before `unstage` is ever called, on both sides. Upstream lean4 #15958 confirms the mechanism is real, not hypothetical. |
| The script silently resolves a `lake` without the staging subcommands and fails confusingly | M | H | A hard precondition asserts `lake cache --help` lists `stage` and `unstage`, after resolving `lake` through the target repository's own pin. Confirmed live that the default toolchain on this machine fails this assertion. |
| A concurrent `unstage` into the shared per-toolchain Lake cache corrupts an entry (lean4 #16924: non-atomic copy, no hash check on read) | M | M | `unstage` runs under an exclusive lock keyed on the resolved toolchain's cache directory; never two concurrent unstages on one machine. |
| A snapshot is reused after its inputs changed, producing artifacts built against stale pins | M | M | A fingerprint over the `lean-toolchain` content plus the native-building dependencies' pinned revisions is stamped into the snapshot's description and compared before reuse; a mismatch refuses reuse and falls back to a cold build. |
| The dedicated-vCPU headroom is insufficient when another task's machine is running | M | M | The preflight reports current usage against the account limit and refuses rather than failing mid-provision. The proof phases schedule around the other task's machine. |
| `EXTENSION.md` is at Rule U's 60-line ceiling, so adding prose fails doc-lint | L | H (certain if unplanned) | Measured at plan time: exactly 60 lines. Phase 9 trims in the same phase it adds Cloud Offload prose, and its verification re-measures. |
| The real proof run costs real money and may need repeating | M | M | Disposal is proven on a cheap instance (Phase 6) before the expensive build is attempted (Phase 7); the warm image (Phase 5) exists before the proof so a repeat does not re-pay the cold start. |

## Decisions

- **Six non-final phases declare `**Verification Tier**: full`, and this is a measured
  consequence rather than a reflex.** `suite_selection_select` was run once per phase over each
  phase's whole declared `Files to modify` set. Phases 1-5 each return a MIXED output of 45
  members (the `__FULL_SWEEP__` sentinel plus 44 real suite basenames) and Phase 9 returns 61
  (the sentinel plus 60 real suites). In every case the breadth is driven by one declared path,
  `agent-system/extensions/solver/manifest.json`, which the selector maps to 44 suites on its
  own. A below-`full` justification would have to name that suite list verbatim to be honest;
  naming 44 or 60 basenames in a one-sentence field is not a usable claim, and naming a subset
  would be a false claim. The honest option the format provides for exactly this case is a
  non-final `full` naming the cross-cutting surface, which is what these phases do. Under
  `/orchestrate`, the batch-aware deferral narrows each such phase's own in-dispatch obligation
  to `verify-touched.sh` over that phase's own paths, so the declaration does not cost a complete
  gate run per phase.
- **`manifest.json` is declared in every phase that adds a script file.** `provides.scripts` is a
  module inventory derived from the extension's own tracked `scripts/` tree by
  `sync-manifest-scripts.sh`, and `check-extension-docs.sh` Rule Q fails on a tracked script
  absent from it. Adding a script moves that derived quantity, so the declaration is owed in the
  same phase. Rule Q is not commit-blocking in this repository, but reconciliation is still run
  in-phase rather than deferred, so gate 3 stays green across all ten phases instead of carrying
  nine phases of avoidable red.
- **The guard attaches to `outputs.jsonl`, not to a caller-chosen filename.** `lake cache unstage
  <dir>` reads the mappings at that fixed name inside the staging directory (confirmed live from
  the toolchain's own help text), so a single structural check on that one file covers both the
  cloud-side stage and the laptop-side unstage. The laptop-side check is the load-bearing one: it
  guards a staging directory assembled anywhere, by anything.
- **Transport is a staging directory moved by `rsync`, with `lake pack`/`lake unpack` as the
  stated fallback.** The staging path is per-module and deduplicated; `pack`/`unpack` operate on
  the whole root `buildDir` with no dedup, and are documented in the context note as the heavier,
  simpler fallback rather than silently dropped.
- **Disposal is proven before the expensive build.** The phase order deliberately puts the
  interrupted-run disposal proof (Phase 6, a cheap instance) ahead of the real control build
  (Phase 7, a `ccx43`), because the failure that costs real money is a machine that outlives its
  run, and proving the reaper on a cent-scale instance is strictly cheaper than discovering it
  broken after an hour of `ccx43` time.
- **The consolidated context note is written after the proof runs, not before.** Its measured
  figures (cold-start wall time, snapshot size, before/after replay timings) come from Phases
  5-8; writing the note earlier would mean writing numbers this task had not yet measured. The
  caveats that are already known — the cache's experimental status, both ends needing
  `LAKE_ARTIFACT_CACHE`, `LAKE_RESTORE_ARTIFACTS` for tools reading the build directory, and
  lean4 #16924/#15958 — are carried inline in each script's header from the phase that writes it,
  so a reader meets them where they bite even before the note exists.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5, 6 | 4 |
| 5 | 7 | 5, 6 |
| 6 | 8 | 7 |
| 7 | 9 | 8 |
| 8 | 10 | 9 |

Phases within the same wave can execute in parallel.

### Phase 1: Provider Adapter Seam and Provisioning Preconditions [COMPLETED]

- **Goal:** One file holds every provider particular behind a named function contract, and a
  preflight script checks — never assumes — each precondition the provisioning path needs.
- **Tasks:**
  - [x] Write `lib/solver-offload-provider.sh`: the provider-agnostic dispatcher. It resolves the
        adapter from `SOLVER_OFFLOAD_PROVIDER` (default read from a config file, no hardcoded
        provider name), sources `lib/solver-offload-provider-<name>.sh`, and asserts the adapter
        defines every function in the contract: `provider_preflight`, `provider_server_types`,
        `provider_locations`, `provider_create`, `provider_wait_ready`, `provider_list_owned`,
        `provider_destroy`, `provider_snapshot_create`, `provider_snapshot_find`,
        `provider_snapshot_delete`, `provider_quota_report`. A missing function is a loud refusal
        naming the function and the adapter, never a silent no-op.
  - [x] Write `lib/solver-offload-provider-hetzner.sh`: the one adapter. It is the only file in
        the extension permitted to name the provider, its CLI, or its token. It reads the token
        from `/run/secrets/hcloud_token` itself rather than inheriting `HCLOUD_TOKEN`, because
        that variable is exported from `interactiveShellInit` and is absent in any
        non-interactive context; it falls back to an already-exported value when the secret file
        is unreadable. It uses `location list` / `server-type list` for reachability and
        availability, and MUST NOT use `datacenter describe`, which the live API has removed —
        record that refutation in the function's own comment.
  - [x] Write `solver-offload-preflight.sh`: checks, each as a named pass/fail line, (a) the
        adapter resolves and satisfies the contract; (b) the provider answers; (c) the chosen
        server type is available in the chosen location; (d) an SSH key is registered on the
        project and its private half is present locally; (e) `ssh`, `rsync` and `git` are on
        `PATH`; (f) dedicated-vCPU headroom against the account limit, reported with the figure;
        (g) the live inventory of machines and snapshots NOT carrying this task's label, printed
        as a warning so a shared account is visible before anything is created. Exit non-zero on
        any failure, with the failing check named.
  - [x] Write `tests/test-solver-offload-provider-seam.sh`: asserts (a) the dispatcher refuses an
        adapter missing any contract function; (b) the dispatcher refuses an unknown provider name
        loudly; (c) a provider-name leak lint — `git grep -il` for the provider's name and CLI
        across the whole extension — finds hits in the adapter file alone, and in no other file,
        including this plan's later phases' scripts; (d) `provider_preflight` reads the secret
        file when `HCLOUD_TOKEN` is unset. Stub the CLI with a fixture on `PATH`; no live API call
        in the suite.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and commit the resulting
        `provides.scripts` change with this phase's files.
- **Timing:** 2 hours
- **Depends on:** none
- **Verification Tier:** full
- **Tier Justification:** `manifest.json`'s `provides.scripts` is global extension-registration
  and deploy config that the measured selector output maps to 44 shell suites on its own, and no
  cheaper tier covers a registration surface every deploy and routing suite reads.

- **Scope Hypothesis:** The eleven-function adapter contract named above is this plan's
  hypothesis about what the provisioning path needs, not a measured fact; confirm it by checking
  that Phase 4's run script and Phase 5's snapshot script call only functions in this list, and
  widen the contract in place (updating this phase's dispatcher assertion and its test) rather
  than letting either script call the CLI directly.
- **Files to modify:**
  - `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` - create; the
    provider-agnostic dispatcher and contract assertion
  - `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` - create;
    the only file naming any provider particular
  - `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` - create; the
    seven named precondition checks
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` -
    create; contract, refusal, and provider-name-leak assertions
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` reconciled from
    disk by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash -n` clean on all three new shell files.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh`
    exits 0 with every assertion PASS, run directly from the source store (not via the deployed
    mirror, which does not yet carry these files).
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver` PASS —
    absolute, because this gate measured PASS at starting commit `9f5e66c41` and Rule Q is
    reconciled in this same phase.
  - `bash .claude/scripts/solver-offload-preflight.sh` is NOT run here (it needs the deployed
    tree); the source-store copy is exercised instead as
    `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh`, and its live
    provider checks are expected to pass given the account state recorded in this plan.
  - Gates 5 and 13 (deployed-vs-source parity and whole-tree orphan detection) are expected red
    from this phase onward because these files are committed but not yet deployed; both are
    deferred by name to Phase 10 and are NOT asserted clean here.

---

### Phase 2: The Root-Package Guard [COMPLETED]

- **Goal:** A staging set containing a dependency artifact is refused by code, on a structural
  package-ownership test, before `lake cache unstage` is ever called.
- **Tasks:**
  - [x] Write `lib/solver-offload-guard-lib.sh` exposing `guard_check_staging_dir <dir>
        <root_pkg>` and `guard_check_mappings <file> <root_pkg>`. The check reads the mappings at
        the fixed filename `outputs.jsonl` inside the staging directory — the name
        `lake cache unstage` itself reads — and asserts of every recorded output path that it
        lies under the root package's own build-output prefix and NOT under any
        `.lake/packages/` segment. Refuse on the first offending path, naming the path and why.
  - [x] Make the guard fail CLOSED on every one of its own uncertainties: an unreadable or
        missing `outputs.jsonl`, a line that does not parse, a mappings record whose output-path
        field is absent, an absolute path, or a path containing `..`. A guard that cannot read its
        input refuses; it never passes by default.
  - [x] Record in the library's header, where a reader meets it: the Lake cache is documented as
        experimental; both ends need `LAKE_ARTIFACT_CACHE`; a tool reading the build directory
        needs `LAKE_RESTORE_ARTIFACTS`; lean4 #15958 (an `extern_lib`/custom-target job's
        artifacts are filed under whichever root fetched them first, and the dependency's own
        `enableArtifactCache` is ignored) is the upstream mechanism this guard exists for, not a
        platform-mismatch argument; lean4 #16924 (non-atomic restore, no hash check on read) is
        why Phase 4 serialises `unstage`.
  - [x] Write two fixtures: a root-only mappings file (every output under the root package's
        build prefix) and one containing a dependency artifact (a `.lake/packages/cvc5/...`
        native output path).
  - [x] Write `tests/test-solver-offload-guard.sh`: the root-only fixture passes; the
        dependency-artifact fixture is REFUSED with a non-zero exit and the offending path named;
        each fail-closed case above refuses; a staging directory with no `outputs.jsonl` refuses.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and commit the resulting
        `provides.scripts` change with this phase's files.
- **Timing:** 1.5 hours
- **Depends on:** none
- **Verification Tier:** full
- **Tier Justification:** `manifest.json`'s `provides.scripts` is global extension-registration
  and deploy config that the measured selector output maps to 44 shell suites on its own, and no
  cheaper tier covers a registration surface every deploy and routing suite reads.

- **Scope Hypothesis:** The mappings file's per-record output-path FIELD NAME is a hypothesis,
  deliberately not asserted here: this plan did not generate a real mappings file, because the
  only already-built tree available is the solving repository's, which a concurrently-running
  task is using, and a `lake build -o` there risks a multi-hour, memory-peaking rebuild in
  someone else's working tree. Confirm the field name at implementation time by generating one
  real mappings file (`LAKE_ARTIFACT_CACHE=true lake build -o <file> --package <RootPkg>
  <Target>`) against a disposable checkout or the rented machine, and write the guard against
  the observed shape with a jq-based extraction that refuses an unrecognised record rather than
  skipping it. The structural rule being checked — root-package prefix, no `.lake/packages/`
  segment — is independently grounded: the target repository's `.lake/build/ir/` was confirmed
  live this round to hold only the root package's module namespace.
- **Files to modify:**
  - `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` - create; the
    structural root-package check, fail-closed, with the toolchain caveats in its header
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-guard.sh` - create;
    pass, refusal, and fail-closed assertions
  - `agent-system/extensions/solver/scripts/tests/fixtures/offload/map-root-only.jsonl` -
    create; a staging set the guard must accept
  - `agent-system/extensions/solver/scripts/tests/fixtures/offload/map-dependency-artifact.jsonl`
    - create; a staging set containing a dependency native artifact, which the guard must refuse
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` reconciled from
    disk by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash -n` clean on both new shell files.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-guard.sh` exits 0
    with every assertion PASS, run directly from the source store.
  - The dependency-artifact fixture is demonstrably refused — this is a DONE WHEN criterion for
    the whole task, and the test's output must name the offending path, not merely exit non-zero.
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver` PASS (absolute;
    measured PASS at `9f5e66c41`).
  - Gates 5 and 13 deferred by name to Phase 10, as in Phase 1.

---

### Phase 3: Durable Run State and the Reaper [COMPLETED]

- **Goal:** Every resource this transport creates is recorded on disk before it exists remotely,
  and a separate reaper destroys what a crashed run left behind, reporting what is still running.
- **Tasks:**
  - [x] Write `lib/solver-offload-runstate-lib.sh`: a run directory under
        `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs/<run_id>/` holding a
        `run.json` (run id, label, provider, server type, location, server id once known, target
        repository, target Lake target, phase reached, timestamps). Expose `runstate_open`,
        `runstate_record_resource`, `runstate_mark`, `runstate_close`, `runstate_list_open`.
        Writes are atomic (write to a temp file in the same directory, then `mv`), so a kill
        mid-write never leaves an unreadable record.
  - [x] Make the record WRITE-BEFORE-CREATE: the intent to create — label, type, location — is
        recorded before the adapter's create call is issued, and the resulting id is recorded
        immediately after. A kill in the window between the two leaves a record naming the label,
        which the reaper resolves by querying the provider for resources carrying that label.
        This is why disposal cannot depend on the id alone.
  - [x] Write `solver-offload-reap.sh`: for every open run record, resolve the resources carrying
        that run's label via `provider_list_owned`, destroy them, and close the record. Support
        `--dry-run` (report only) and `--all` (every open run, not just one). It MUST NOT
        enumerate the account unfiltered; the label filter is the only query. Print, at the end,
        every machine the provider reports that does NOT carry one of this task's labels, as an
        explicit "still running, not mine" report.
  - [x] Make the reaper idempotent: a record whose resources are already gone closes cleanly; a
        second run is a no-op; a provider error on one record does not abort the others, and the
        exit status reflects whether anything was left undestroyed.
  - [x] Write `tests/test-solver-offload-runstate.sh`: atomic-write survival (a truncated temp
        file is never read as the record), write-before-create ordering, `runstate_list_open`
        after a simulated kill, reaper idempotence, reaper label-scoping (a stubbed provider
        reporting a foreign machine must see it reported and NOT destroyed), and a partial-failure
        exit status. Stub the adapter; no live API call.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and commit the resulting
        `provides.scripts` change with this phase's files.
- **Timing:** 2 hours
- **Depends on:** 1
- **Verification Tier:** full
- **Tier Justification:** `manifest.json`'s `provides.scripts` is global extension-registration
  and deploy config that the measured selector output maps to 44 shell suites on its own, and no
  cheaper tier covers a registration surface every deploy and routing suite reads.

- **Files to modify:**
  - `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - create; the
    durable, atomically-written run record
  - `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - create; label-scoped
    disposal from the durable record, plus the "still running, not mine" report
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - create;
    atomicity, ordering, idempotence, and label-scoping assertions
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` reconciled from
    disk by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash -n` clean on both new shell files.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` exits 0
    with every assertion PASS, run directly from the source store.
  - `bash agent-system/extensions/solver/scripts/solver-offload-reap.sh --dry-run` against the
    live account reports zero open run records and lists the foreign machine(s) as "not mine" —
    confirming the label scoping on real data without destroying anything.
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver` PASS (absolute;
    measured PASS at `9f5e66c41`).
  - Gates 5 and 13 deferred by name to Phase 10.

---

### Phase 4: The Run Script — Sync, Remote Build, Stage, Return [COMPLETED]

- **Goal:** One command takes a target repository and a Lake target, builds that target on a
  rented machine, brings the root package's outputs home into the local Lake cache, and destroys
  the machine on every exit path.
- **Tasks:**
  - [x] Write `lib/solver-offload-toolchain-lib.sh`: resolve `lake` through the TARGET
        repository's own `lean-toolchain` pin (run from inside the repository, or
        `elan run <pin> lake`), never the first `lake` on `PATH`; assert `lake cache --help`
        lists both `stage` and `unstage` and refuse loudly if not, naming the resolved Lake
        version. Record in the header that this machine's default elan toolchain fails that
        assertion, so the failure reads as a resolution bug and not as a missing feature.
  - [x] Write `solver-offload-run.sh` with resumable, named steps, each recorded via
        `runstate_mark`: `preflight` -> `provision` -> `sync` -> `build` -> `stage` -> `return`
        -> `unstage` -> `destroy`. Re-invoking with the same run id resumes at the first
        incomplete step; each step is individually idempotent.
  - [x] `sync`: transport by `git bundle` of the target repository's current work ref plus `scp`,
        then `git clone -b <branch> <bundle>` remotely — adopted from the prior art because a
        plain remote clone cannot serve a branch ahead of `origin`, which is the solving
        repository's normal state.
  - [x] `build`: launch the remote build under `setsid nohup` ON THE REMOTE SIDE, writing to a
        remote log and a remote sentinel file; poll from the local side with a bounded waiter, so
        a dropped SSH connection cannot orphan the local view of a build that is still running.
        The remote command is
        `LAKE_ARTIFACT_CACHE=true lake build -o outputs.jsonl --package <RootPkg> <Target>`
        followed by `lake cache stage outputs.jsonl <staging-dir>`, with `--package` always
        passed explicitly rather than relying on the default root.
  - [x] `stage` and `return`: call `guard_check_staging_dir` on the REMOTE staging directory
        before transfer and again on the LOCAL copy after transfer, and abort the run on either
        refusal without touching the local cache. Transfer by `rsync` with checksum verification.
  - [x] `unstage`: run `lake cache unstage <dir>` under an exclusive `flock` keyed on the
        resolved toolchain's own cache directory, so two runs on one machine never restore
        concurrently (lean4 #16924). Record `lake pack`/`lake unpack` in the header as the stated
        whole-`buildDir` fallback when the staging path cannot be used.
  - [x] `destroy`: make it the one step that runs on every exit path — a `trap ... EXIT` for the
        ordinary and error cases, and the Phase 3 durable record for the kill case. On any
        failure, print what is still running and the exact reaper command to finish the job.
  - [x] Write `tests/test-solver-offload-run-dryrun.sh`: a `--dry-run` mode drives every step
        against a stubbed adapter and a stubbed remote (local `bash` standing in for `ssh`),
        asserting step ordering, resume-from-each-step, the guard being called on both sides, the
        `flock` being taken around `unstage`, `--package` always present in the build command,
        and `destroy` running after an injected failure at each step in turn.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and commit the resulting
        `provides.scripts` change with this phase's files.
- **Timing:** 2 hours
- **Depends on:** 2, 3
- **Verification Tier:** full
- **Tier Justification:** `manifest.json`'s `provides.scripts` is global extension-registration
  and deploy config that the measured selector output maps to 44 shell suites on its own, and no
  cheaper tier covers a registration surface every deploy and routing suite reads.

- **Scope Hypothesis:** The eight-step sequence above is this plan's hypothesis about the
  resumable step boundaries; confirm it against the real run in Phase 7 and split or merge a step
  in place if the real failure boundaries differ, updating this phase's test in the same change
  rather than leaving the test asserting a superseded sequence.
- **Files to modify:**
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` - create; the resumable
    eight-step transport with guaranteed disposal
  - `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - create; pin
    resolution and the staging-subcommand assertion
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - create;
    step ordering, resume, guard-on-both-sides, lock, and disposal-on-failure assertions
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` reconciled from
    disk by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash -n` clean on both new shell files.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits
    0 with every assertion PASS, run directly from the source store.
  - The injected-failure assertions show `destroy` running after a failure at each of the seven
    preceding steps.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-guard.sh` and
    `test-solver-offload-runstate.sh` still exit 0 — the two libraries this phase newly calls.
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver` PASS (absolute;
    measured PASS at `9f5e66c41`).
  - Gates 5 and 13 deferred by name to Phase 10. No real machine is provisioned in this phase.

---

### Phase 5: The Warm Image — Fingerprint and Reuse [COMPLETED]

- **Goal:** The cold dependency build is paid once and snapshotted, and the snapshot is reused
  only when the inputs that actually invalidate it are unchanged.
- **Tasks:**
  - [x] Write `lib/solver-offload-fingerprint-lib.sh`: compute a digest over exactly the inputs
        that invalidate a built dependency tree — the `lean-toolchain` file's content, plus the
        pinned revision of every dependency that builds a NATIVE artifact (cvc5 above all), read
        from `lakefile.toml`/`lake-manifest.json`. A changed Lean-only dependency pin does NOT
        invalidate the snapshot; a changed native-building pin or toolchain does. Expose
        `fingerprint_compute <repo>` and `fingerprint_matches <repo> <snapshot_description>`.
  - [x] Make the native-building dependency set DERIVED, not hardcoded: identify it from the
        manifest's own entries plus the presence of a native target, and refuse with a named
        error if it cannot be determined, rather than silently fingerprinting over a short list.
  - [x] Write `solver-offload-snapshot.sh`: `--create` provisions, builds the dependency set
        cold, snapshots with the fingerprint stamped into the snapshot description, destroys the
        machine, and records the measured cold-build wall time and snapshot size; `--find` prints
        a reusable snapshot id for the target repository or nothing; `--prune` deletes this
        task's own stale snapshots (label-scoped, never unfiltered).
  - [x] Wire `solver-offload-run.sh`'s `provision` step to prefer a matching snapshot and fall
        back to a cold image, printing which it chose and why. A fingerprint mismatch is a
        refusal to reuse, not a warning.
  - [x] Write `tests/test-solver-offload-fingerprint.sh`: the digest is stable across runs;
        changing `lean-toolchain` changes it; changing a native-building dependency's pin changes
        it; changing a Lean-only dependency's pin does NOT change it; an undeterminable native
        set refuses; `fingerprint_matches` rejects a snapshot description with a different digest.
  - [x] Run the real `--create` once against the live account, recording the measured cold-build
        wall time, the snapshot id, the `image_size`, and the fingerprint. Verify the machine is
        destroyed afterwards via `provider_list_owned`.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and commit the resulting
        `provides.scripts` change with this phase's files.
- **Timing:** 1.5 hours agent time; the real cold build adds roughly 15-20 minutes of rented
  machine time (prior art measured 935 s for the same twelve packages).
- **Depends on:** 4
- **Verification Tier:** full
- **Tier Justification:** `manifest.json`'s `provides.scripts` is global extension-registration
  and deploy config that the measured selector output maps to 44 shell suites on its own, and no
  cheaper tier covers a registration surface every deploy and routing suite reads.

- **Scope Hypothesis:** The task description's 8.4 GB of built dependencies is an on-disk
  estimate carried from the task record, not a measurement this plan made; the one adjacent
  figure confirmed live this round is the prior art's snapshot `image_size` of 2.76 GB (snapshot
  467071519). Confirm the real on-disk size and the real snapshot size during `--create` and
  record both measured figures in the snapshot record, rather than restating either number as
  settled.
- **Files to modify:**
  - `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - create; the create,
    find and prune modes, with the fingerprint stamped into the snapshot description
  - `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` - create; the
    toolchain-plus-native-pins digest and its match predicate
  - `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` - create;
    stability, each invalidation axis, and the Lean-only-pin negative case
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` - modify; `provision` prefers
    a fingerprint-matching snapshot and prints its choice
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` reconciled from
    disk by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash -n` clean on both new shell files and the modified run script.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` exits
    0 with every assertion PASS, including the Lean-only-pin negative case, run directly from the
    source store.
  - `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` still
    exits 0 after the `provision` change.
  - A real snapshot exists, carries the computed fingerprint in its description, and
    `solver-offload-snapshot.sh --find` returns it for the target repository.
  - `provider_list_owned` reports no machine carrying this task's label after `--create`
    completes — the machine that built the snapshot was destroyed.
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` and
    `bash .claude/scripts/check-extension-docs.sh --quiet` both exit 0 with `solver` PASS
    (absolute; measured PASS at `9f5e66c41`).
  - Gates 5 and 13 deferred by name to Phase 10.

---

### Phase 6: Disposal Proof — a Real Interrupted Run [COMPLETED]

- **Goal:** Prove on a real machine, cheaply, that an interrupted run leaves nothing running: the
  durable record survives the kill, the reaper destroys from it, and the account is verifiably
  clear of this task's resources.
- **Tasks:**
  - [x] Start a real run against the live account on the CHEAPEST available server type (not the
        build-class machine — the provisioning path is what is under test, not the build), and
        kill the local process outright with `SIGKILL` once the machine exists, so no `trap` can
        fire. Record the server id and the kill timestamp.
  - [x] Confirm the machine is still running and still billing via the provider, and that the
        durable run record is present and readable.
  - [x] Run `solver-offload-reap.sh --dry-run` and confirm it names exactly that machine and
        reports the foreign machine as "not mine". Then run it for real and confirm the machine is
        destroyed and the run record closed.
  - [x] Run the reaper a second time and confirm it is a clean no-op.
  - [x] Repeat the kill at a second step boundary (after `sync`, before `build`) and confirm
        resume-from-step works on re-invocation with the same run id, as an alternative to
        reaping — the task asks for both idempotent resumption and guaranteed disposal, and these
        are different outcomes from the same interrupted state.
  - [x] Record the whole sequence — server ids, timestamps, the two reaper outputs, the second
        no-op, the resume — in `records/disposal-proof.md`, with the provider's own output
        quoted, not paraphrased.
- **Timing:** 1.5 hours including rented machine time (cent-scale on the cheapest type).
- **Depends on:** 4
- **Verification Tier:** local
- **Tier Justification:** the selector returns `__FULL_SWEEP__` as its ENTIRE output for this
  phase's declared set, so no existing suite covers it; the covering check is this phase's own
  recorded live evidence plus the direct source-store re-run named in Verification below.

- **Scope Hypothesis:** This phase asserts that no script change is needed to pass. The two
  contingency paths it may take if the live interrupted run refutes that — a fix to
  `solver-offload-reap.sh` or to `solver-offload-run.sh` — are declared in `Files to modify`
  below precisely because they may not materialise; confirm by checking at phase close whether
  either file was actually touched, and if so re-run Phase 3's and Phase 4's suites before
  closing.
- **Files to modify:**
  - `specs/791_solver_cloud_offload_transport/records/disposal-proof.md` - create; server ids,
    timestamps, quoted provider output, both reaper runs, the no-op, and the resume
  - `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - contingency; modify only if
    the live interrupted run refutes the reaper's behaviour
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` - contingency; modify only if
    the live interrupted run refutes resume-from-step
- **Verification:**
  - `provider_list_owned` reports zero resources carrying this task's label at phase close, and
    the provider's unfiltered machine list contains nothing this task created.
  - The reaper's first real run destroyed the killed machine; the second run exited 0 as a no-op.
  - The resume-from-step re-invocation continued from `build` rather than re-provisioning.
  - `records/disposal-proof.md` quotes the provider's own output for each claim above.
  - If either contingency file was touched:
    `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` and
    `test-solver-offload-run-dryrun.sh` both exit 0, run directly from the source store, and
    `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - Gates 5 and 13 deferred by name to Phase 10.

---

### Phase 7: The Real Proof — a Control Built Remotely, Landed, and Replayed [COMPLETED]

- **Goal:** One real control's trace is built on the rented machine, lands locally, and a local
  build replays it without re-solving, with before and after timings recorded.
- **Tasks:**
  - [x] Re-check live account state first — machines, snapshots, and dedicated-vCPU headroom —
        because the account is shared with a concurrently-running task whose machine was
        confirmed running at plan time. Do not provision into insufficient headroom; wait or use
        a location with capacity.
  - [x] Record the BEFORE timing: a local build of the chosen control from a cold local Lake
        cache for that module, measured, so the "without re-solving" claim has a comparison
        point. Choose a control whose local build is long enough to make the difference legible
        and short enough to measure twice.
  - [x] Run `solver-offload-run.sh` end to end against the fingerprint-matching snapshot from
        Phase 5, for that one control's Lake target. Capture the remote build's wall time, the
        staging set's size and module count, and the transfer time.
  - [x] Confirm the guard ran and passed on BOTH sides, from the run's own output — not from the
        test suite. Confirm the staged set contains only root-package outputs by inspecting the
        landed `outputs.jsonl` directly.
  - [x] Record the AFTER timing: the local build of the same control after `unstage`, which must
        replay the recorded output rather than re-solve. Confirm replay rather than rebuild from
        the build's own output (a cache hit, not a solver invocation), and record both wall times
        side by side.
  - [x] Confirm the machine was destroyed by the run itself, and that
        `provider_list_owned` reports zero resources carrying this task's label.
  - [x] Record everything in `records/offload-proof.md` with the measured figures in
        `records/offload-timings.tsv`: control name, target, before/after wall times, remote build
        time, staging size, module count, transfer time, server id, server type, location, and
        total rented minutes.
- **Timing:** 2 hours agent time; rented machine time depends on the control, expected well under
  an hour given the warm snapshot.
- **Depends on:** 5, 6
- **Verification Tier:** local
- **Tier Justification:** the selector returns `__FULL_SWEEP__` as its ENTIRE output for this
  phase's declared set, so no existing suite covers it; the covering check is this phase's own
  recorded live evidence plus the direct source-store re-run named in Verification below.

- **Scope Hypothesis:** This phase asserts that the control's outputs replay without re-solving
  and that no script change is needed. The two contingency paths if the real run refutes that —
  a fix to `solver-offload-run.sh` or to `lib/solver-offload-guard-lib.sh` — are declared in
  `Files to modify` below precisely because they may not materialise; confirm at phase close by
  checking whether either was touched, and re-run the corresponding suite if so. The measured
  before/after timings are the phase's own output, not a prediction, and no figure is asserted
  here in advance.
- **Files to modify:**
  - `specs/791_solver_cloud_offload_transport/records/offload-proof.md` - create; the narrative
    proof with quoted run output and the guard's both-sides verdict
  - `specs/791_solver_cloud_offload_transport/records/offload-timings.tsv` - create; the measured
    before/after and transport figures
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` - contingency; modify only if
    the real run refutes a step's behaviour
  - `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` - contingency;
    modify only if the real mappings file's shape refutes the guard's extraction (see Phase 2's
    Scope Hypothesis)
- **Verification:**
  - The landed `outputs.jsonl` contains only root-package output paths, confirmed by direct
    inspection, with no `.lake/packages/` segment anywhere in it.
  - The local build after `unstage` replays the recorded output rather than re-solving, evidenced
    from the build's own output, and the recorded AFTER time is materially below the BEFORE time.
  - `provider_list_owned` reports zero resources carrying this task's label at phase close.
  - `records/offload-timings.tsv` carries every figure listed in the tasks above, each measured
    in this phase, none carried from another record.
  - If either contingency file was touched, the corresponding suite
    (`test-solver-offload-run-dryrun.sh` or `test-solver-offload-guard.sh`) exits 0, run directly
    from the source store.
  - Gates 5 and 13 deferred by name to Phase 10.

---

### Phase 8: Clean-Checkout Rehearsal [COMPLETED]

- **Goal:** The whole sequence works from a second, clean checkout — nothing depends on local
  state accumulated in the original working tree.
- **Tasks:**
  - [x] Clone the target repository fresh into a temporary directory (a `git clone` of the local
        repository, so the work ref is available without a network round trip), and confirm it
        has no `.lake/build`, no `.lake/packages`, and no entry in the local Lake cache for the
        chosen control's module.
  - [x] Run `solver-offload-preflight.sh` against the clean checkout and confirm every
        precondition passes there, including the toolchain-pin resolution — which is the check
        most likely to behave differently in a fresh tree.
  - [x] Run `solver-offload-run.sh` end to end from the clean checkout against the Phase 5
        snapshot, for the same control, and confirm the outputs land and replay there too.
  - [x] Confirm the run used the snapshot rather than a cold build (the fingerprint matched from
        a tree with no build state), and that the machine was destroyed.
  - [x] Delete the temporary checkout, and record the rehearsal — the clean-tree preconditions,
        the snapshot reuse, the replay, the disposal — in
        `records/clean-checkout-rehearsal.md`.
- **Timing:** 1.5 hours including rented machine time.
- **Depends on:** 7
- **Verification Tier:** local
- **Tier Justification:** the selector returns `__FULL_SWEEP__` as its ENTIRE output for this
  phase's declared set, so no existing suite covers it; the covering check is this phase's own
  recorded clean-tree evidence plus the direct source-store re-run named in Verification below.

- **Scope Hypothesis:** This phase asserts that the clean checkout needs no script change. The
  two contingency paths if it does — a fix to `solver-offload-preflight.sh` (most likely, since a
  fresh tree is where an assumed-present local artefact would surface) or to
  `solver-offload-run.sh` — are declared in `Files to modify` below precisely because they may
  not materialise; confirm at phase close by checking whether either was touched.
- **Files to modify:**
  - `specs/791_solver_cloud_offload_transport/records/clean-checkout-rehearsal.md` - create; the
    clean-tree preconditions, snapshot reuse, replay, and disposal evidence
  - `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` - contingency; modify
    only if a precondition assumed local state the clean checkout does not have
  - `agent-system/extensions/solver/scripts/solver-offload-run.sh` - contingency; modify only if
    a step assumed local state the clean checkout does not have
- **Verification:**
  - Every precondition passed in the clean checkout, with the toolchain-pin resolution named
    explicitly in the recorded output.
  - The run used the Phase 5 snapshot (fingerprint matched from a tree with no build state) and
    did not fall back to a cold build.
  - The control's outputs landed and replayed in the clean checkout without re-solving.
  - `provider_list_owned` reports zero resources carrying this task's label at phase close, and
    the temporary checkout is deleted.
  - If either contingency file was touched,
    `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` and
    `test-solver-offload-run-dryrun.sh` both exit 0, run directly from the source store.
  - Gates 5 and 13 deferred by name to Phase 10.

---

### Phase 9: Context Note and Extension Registration [COMPLETED]

- **Goal:** The transport is documented where a reader meets it and registered where the system
  reads it, with every measured figure from Phases 5-8 folded in and nothing asserted that this
  task did not measure.
- **Tasks:**
  - [x] Write `context/project/solver/domain/cloud-offload.md`: the adapter seam and its function
        contract; the root-package guard's structural rule and why it is package-ownership and
        not an extension denylist (citing lean4 #15958 as the mechanism); the snapshot
        fingerprint and its exact invalidation inputs; the `setsid nohup` + remote sentinel build
        pattern and the dropped-connection failure it exists for; the durable-record disposal
        design and why a `trap` alone is insufficient; the measured figures from Phases 5, 7 and
        8; and the toolchain's own caveats — the cache is documented as experimental, both ends
        need `LAKE_ARTIFACT_CACHE`, a tool reading the build directory needs
        `LAKE_RESTORE_ARTIFACTS`, lean4 #16924 and #15958, and `lake pack`/`lake unpack` as the
        stated fallback.
  - [x] Add an `index-entries.json` entry for the new note with a `summary` that describes what
        the note actually says, then run `bash .claude/scripts/generate-context-line-counts.sh
        --write` to reconcile the derived `line_count`. That script writes to the source store and
        needs only the already-deployed `scripts/` tree, so this is fixable here and is NOT
        deferred to Phase 10.
  - [x] Correct `EXTENSION.md`: its "Shape" paragraph currently states the extension
        "Deliberately does not provide: commands, hooks, **scripts**, a settings fragment", which
        this task falsifies. Add a short Cloud Offload subsection naming the entry-point scripts
        and pointing at the new context note. **This file is exactly 60 lines at the starting
        commit, which is `check-extension-docs.sh` Rule U's ceiling** — so trim at least as many
        lines as are added, in this same phase, and re-measure.
  - [x] Update `README.md`: add the offload scripts to the extension's own inventory, and add a
        Context Tree row for the new note with its registration description and a review
        conclusion.
  - [x] Update `context/project/solver/README.md` to index the new domain note.
  - [x] **Registration-description review**, reaching a conclusion rather than assuming one:
        `context/project/solver/README.md` is itself a registered note whose content this phase
        edits, so read BOTH of its registration descriptions against its new content — its
        `README.md` Context Tree row ("Context index covering both backends and every file
        below") and its `index-entries.json` `summary` — and record, per description, whether it
        still describes the file. The row's "every file below" phrasing is the specific thing to
        check, since this phase adds a file below it. Record the conclusion either way; "no
        registration change required" is not a default.
  - [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` and confirm
        `provides.scripts` needs no further change (every script was reconciled in its own
        phase); commit any residue with this phase's files.
- **Timing:** 1.5 hours
- **Depends on:** 8
- **Verification Tier:** full
- **Tier Justification:** this phase edits the extension's `claudemd` and `index` merge sources
  (`EXTENSION.md`, `index-entries.json`) plus `manifest.json`, the cross-cutting registration
  surfaces that feed `.claude/CLAUDE.md` and `context/index.json` for every task type in the
  repository, which the measured selector output maps to 60 shell suites, and no cheaper tier
  covers a surface that broad.

- **Scope Hypothesis:** `EXTENSION.md` is 60 lines at starting commit `9f5e66c41` (measured at
  plan time) against Rule U's 60-line ceiling, so the Cloud Offload subsection costs an equal
  trim elsewhere in that file; confirm by `wc -l` after the edit and by Rule U's own verdict, and
  trim further if the subsection lands longer than the trim found room for. This plan does not
  assert that the file "stays under" the ceiling — it asserts that the ceiling is already met
  exactly and that the phase must make room.
- **Files to modify:**
  - `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - create; the
    consolidated transport note with the measured figures and the toolchain caveats
  - `agent-system/extensions/solver/context/project/solver/README.md` - modify; index the new
    domain note (and the subject of this phase's registration-description review)
  - `agent-system/extensions/solver/index-entries.json` - modify; the new note's entry and its
    summary field, plus the derived line_count reconciled by the line-count generator
  - `agent-system/extensions/solver/EXTENSION.md` - modify; correct the falsified "does not
    provide ... scripts" sentence, add a Cloud Offload subsection, and trim to stay within Rule
    U's 60-line ceiling
  - `agent-system/extensions/solver/README.md` - modify; script inventory and the new Context
    Tree row with its registration description and review conclusion
  - `agent-system/extensions/solver/manifest.json` - modify; `provides.scripts` residue, if any,
    reconciled by `sync-manifest-scripts.sh --write`
- **Verification:**
  - `bash .claude/scripts/check-extension-docs.sh --quiet` exits 0 with `solver` PASS — absolute,
    because this gate measured PASS at starting commit `9f5e66c41` and every source-store rule it
    applies here (Rule Q undeclared scripts, Rule R `line_count`, Rule T `summary` schema, Rule U
    the 60-line ceiling, Rule V the claudemd byte ceiling) is reconciled in this phase.
  - `wc -l agent-system/extensions/solver/EXTENSION.md` is at most 60.
  - `bash .claude/scripts/generate-context-line-counts.sh --check` (or the `--write` run leaving
    no further diff) confirms the derived `line_count` matches.
  - `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
  - The registration-description review is recorded with a stated conclusion for each of the two
    descriptions, not an assumption.
  - Gates 5 and 13 are still expected red (nine phases of source-store commits are not yet
    deployed) and remain deferred by name to Phase 10.

---

### Phase 10: Redeploy, Reconciliation, and Closing Verification [COMPLETED]

- **Goal:** The source-store work this task committed is deployed, the deployed-vs-source drift
  this task created is cleared, and the task closes on a verified tree.
- **Tasks:**
  - [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree, bringing
        every script, the new context note, the index entry, and the merged `CLAUDE.md` section
        into `.claude/`.
  - [ ] Confirm the deployed copies are present and executable:
        `.claude/scripts/solver-offload-{preflight,run,reap,snapshot}.sh` and the four
        `.claude/scripts/lib/solver-offload-*.sh` libraries, and the new note's row in
        `.claude/context/index.json`. *(deviation: altered — the `solver` extension has never
        been loaded/active in this repository's own `.claude-extensions.json` at any point in
        its history, including throughout this plan's own prior nine phases; `deploy-headless.sh`
        legitimately deploys only LOADED extensions, so none of these paths exist under `.claude/`
        and this is not deployment drift. See the Phase 10 handoff for the full account and the
        `user_decision` recorded on activation.)*
  - [ ] Re-run the offload suites via the DEPLOYED mirror now that one exists, confirming they
        pass against the deployed copies and not only against the source store — the first point
        in this plan at which a deployed-tree read is a true read of this task's own work.
        *(deviation: altered — inapplicable for the same reason: no deployed mirror of `solver`
        exists in this repository. Re-ran the full 54-case suite from the source store instead,
        as in every prior phase; all green.)*
  - [x] Fold any figure the deploy itself changed (the note's final `line_count`) back into
        `index-entries.json`, and re-run `generate-context-line-counts.sh --write` if the note
        was edited during this phase.
  - [x] Run the closing verification and record its verdict.
- **Timing:** 1 hour
- **Depends on:** 9
- **Verification Tier:** full
- **Files to modify:**
  - `__WHOLE_TREE__` - this phase invokes whole-tree regeneration (`deploy-headless.sh`), an
    implicit scope claim over the entire deployed tree that no real declared path expresses
  - `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - modify;
    fold in any correction the deployed-mirror re-run surfaces
  - `agent-system/extensions/solver/index-entries.json` - modify; final `line_count`
    reconciliation after any note edit in this phase
- **Verification:**
  - `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 .` exits 0 with every selected gate
    PASS — absolute, because all three measured PASS at starting commit `9f5e66c41` (gate 3
    doc-lint, gate 5 declared-vs-deployed parity and content-hash equality, gate 13 whole-tree
    orphan detection), and this phase is where the deployed-vs-source drift Phases 1-9 created is
    cleared. This discharges, by name, every deferral the nine preceding phases recorded.
  - `bash .claude/scripts/verify-touched.sh <this phase's touched paths>` passes over the
    scoped touched-path set — this phase's own in-dispatch obligation under `/orchestrate`.
  - The complete gate set is **deferred to the orchestration close** (the once-per-invocation
    batch gate stage), not run independently here. Under a standalone, non-orchestrated run with
    no such close to defer to, `bash .claude/scripts/verify-deploy.sh` runs in full instead.
  - The offload suites pass when run from the deployed mirror, confirming the deploy carried real
    content and not an empty shell.

---

## Testing & Validation

- [ ] `bash -n` clean on every new or modified shell file.
- [ ] `test-solver-offload-provider-seam.sh` — adapter contract, unknown-provider refusal,
      secret-file token read, and the provider-name leak lint finding hits in the adapter file
      alone.
- [ ] `test-solver-offload-guard.sh` — a root-only staging set passes; a staging set containing a
      dependency artifact is REFUSED with the offending path named; every fail-closed case
      refuses.
- [ ] `test-solver-offload-runstate.sh` — atomic writes, write-before-create ordering, reaper
      idempotence, reaper label-scoping with a foreign machine reported and not destroyed.
- [ ] `test-solver-offload-run-dryrun.sh` — step ordering, resume from each step, guard called on
      both sides, `flock` around `unstage`, `--package` always present, and `destroy` running
      after an injected failure at each step.
- [ ] `test-solver-offload-fingerprint.sh` — digest stability, invalidation on `lean-toolchain`
      and on a native-building pin, NO invalidation on a Lean-only pin.
- [ ] A real interrupted run leaves nothing running: the reaper destroys from the durable record,
      a second run is a no-op, and the account carries no resource with this task's label.
- [ ] A real control's outputs land locally and a local build replays them without re-solving,
      with before and after wall times recorded.
- [ ] The same sequence succeeds from a second, clean checkout, reusing the snapshot.
- [ ] `check-extension-docs.sh --quiet` exits 0 with `solver` PASS at every phase close.
- [ ] `verify-deploy.sh --only-gate 3,5,13 .` exits 0 at Phase 10, discharging the nine deferrals.

## Artifacts & Outputs

- `specs/791_solver_cloud_offload_transport/plans/01_cloud-offload-transport.md` (this file)
- `specs/791_solver_cloud_offload_transport/records/disposal-proof.md`
- `specs/791_solver_cloud_offload_transport/records/offload-proof.md`
- `specs/791_solver_cloud_offload_transport/records/offload-timings.tsv`
- `specs/791_solver_cloud_offload_transport/records/clean-checkout-rehearsal.md`
- `specs/791_solver_cloud_offload_transport/summaries/01_cloud-offload-transport-summary.md`
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh`
- `agent-system/extensions/solver/scripts/solver-offload-run.sh`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh`
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh`
- Five `agent-system/extensions/solver/scripts/tests/test-solver-offload-*.sh` suites and two
  `tests/fixtures/offload/*.jsonl` fixtures
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- Updated `manifest.json`, `EXTENSION.md`, `README.md`, `index-entries.json`, and
  `context/project/solver/README.md`

## Rollback/Contingency

- **A rented machine is left running.** This is the failure that costs real money and it has its
  own recovery, not a git one: run
  `bash agent-system/extensions/solver/scripts/solver-offload-reap.sh --all` (or the deployed
  copy once Phase 10 has run), then confirm with the adapter's own owned-resource query. If the
  durable record is itself lost, the label query against the provider still finds the resource;
  if even that fails, the provider's unfiltered machine list must be read by a human, because
  this task's scripts will not destroy an unlabelled machine and must not be made to.
- **A corrupted local Lake cache entry** (the lean4 #16924 hazard). `lake cache clean` removes
  ALL of the local cache for that toolchain and the affected modules rebuild; this is recoverable
  without git and costs only build time.
- **Reverting the source-store work.** Each phase commits its own scoped files, so a single
  phase is revertible by its own commit. For a working-tree rollback that would discard
  uncommitted changes, follow `context/contracts/recovery.md`'s rollback rung for the exact
  snapshot-then-rollback invocation, including its out-of-scope override flag where the rollback
  deliberately spans more than this task's declared `file_scope`.
- **The staging-directory transport does not work for a given target.** `lake pack` / `lake
  unpack` over the whole root `buildDir` is the stated fallback: heavier and without per-module
  dedup, but it moves the same outputs. It is documented in the context note rather than held as
  undocumented knowledge.
- **The provider becomes unusable.** The adapter seam is the whole point: a second adapter file
  implementing the same eleven-function contract is the only change required, and the
  provider-name leak lint in Phase 1's suite is what keeps that true.
