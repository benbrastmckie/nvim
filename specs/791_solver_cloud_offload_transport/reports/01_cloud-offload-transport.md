# Research Report: Task #791

**Task**: 791 - Heavy solving runs on a rented CPU, with the oleans landing back in the repository
**Started**: 2026-12-10T02:31:00Z
**Completed**: 2026-12-10T04:05:00Z
**Effort**: ~90 minutes of agent time; no rented-machine time spent (no server was provisioned by
this dispatch)
**Dependencies**: 790 (the extension rename to `solver`, already landed — `agent-system/extensions/solver/`
exists with `manifest.json`, `EXTENSION.md`, `context/project/solver/`, but no `scripts/` yet)
**Sources/Inputs**:
- `agent-system/extensions/solver/{manifest.json,EXTENSION.md,README.md}` (this repo)
- `~/Projects/Sapience/sapience-hackathon`: `docs/offload.md`, `specs/archive/021_controls_step_batches_reuse_trace_length/probes/phase6-logs/full1.log`, `specs/026_cloud_measurement_machine_of_record/` (plan, report, summary, `offload-run/*`, handoffs)
- Live `hcloud` CLI against the real Hetzner account (`server-type list`, `location list`, `image list --type snapshot`, `server list`, `ssh-key list`, `datacenter list`)
- Live `lake --help` / `lake cache help <cmd>` / `lake build --help`, run against both the sapience-hackathon repo's pinned toolchain (Lean 4.35.0 / Lake 5.0.0-src+eb6cafb) and this machine's unpinned default elan toolchain (Lake 5.0.0-src+2fcce72)
- A real `lake build -o <mappings>` invocation against the already-built sapience-hackathon tree, and inspection of the resulting mappings file and `.lake/build/ir/` layout
- GitHub, fetched live: `leanprover/lean4` issues #16924 and #15958
- `.claude/context/formats/report-format.md`, `.claude/rules/source-store-deploy-boundary.md`, `.claude/rules/no-task-references-in-deliverables.md`
**Artifacts**: specs/791_solver_cloud_offload_transport/reports/01_cloud-offload-transport.md (this report)
**Standards**: report-format.md, subagent-return.md
**Landing Target**: the solver extension's source-store directory — `agent-system/extensions/solver/scripts/`, `agent-system/extensions/solver/context/`, its `manifest.json`, `EXTENSION.md`, `README.md` — per this task's own `file_scope` and `.claude/rules/source-store-deploy-boundary.md`.

## Executive Summary

- The task's own GROUND claims were re-checked where checkable and hold: the 9654 s figure is
  real (`full1.log`, found at `specs/archive/...`, not `specs/...` — the bracketed
  "UNRESOLVED PRIOR-ART PATH" note is resolved by that one-directory correction), and Lake 5.0.0
  really does carry `cache stage/unstage/add/get/put/put-staged/clean/services` and `build -o`
  — but **only under the target repository's own pinned `lean-toolchain`**; this machine's
  unpinned default elan toolchain exposes an older Lake with no staging subcommands at all, so
  any script must resolve `lake` through the project's own pin, never the first `lake` on `PATH`.
- A second, independent task in the solving repository itself
  (`sapience-hackathon/specs/026_cloud_measurement_machine_of_record`, currently `in_progress`
  and unrelated to this one) has **already executed most of the mechanical steps this task asks
  for** — real provisioning, a real cold 12-package dependency build timed end to end (935 s),
  a three-way pin gate, a real snapshot with a measured `image_size` (2.76 GB against a 25 GB
  estimate), and disciplined disposal — using `git bundle` transport and a `setsid nohup` +
  sentinel-file remote-build pattern that survives a dropped SSH connection. None of that reuses
  `lake cache stage/unstage`, though: that task brings home only `costs.tsv` text, never built
  artifacts, so the artifact-cache round trip this task needs is still unproven anywhere.
- **The account is shared and currently has a running, billing server** that belongs to that
  other task, not this one (`hcloud server list`: server 179837001, ccx43, hel1, ~1h old, still
  running at research time). A destroy step in this task's script must identify and act only on
  servers it itself created; a blanket "destroy everything on the account" step would destroy
  someone else's live work.
- Lake's own `-o` flag is root-package-scoped by design, confirmed from its own `--help` text
  ("track the input-to-outputs mappings of targets in the root package touched during the
  build") and from a real run whose mapping file corresponds only to `.lake/build/ir/LogosAgentSystems/*.ltar`
  — the root package's own module namespace, nothing from a dependency package. The root-package
  guard the task asks for therefore has a real mechanical anchor to check against, not just an
  instruction to remember.
- lean4 issue #15958 (confirmed live, open) is sharper and more specific than the task
  description's general framing: it documents that `extern_lib`/custom-target jobs — the exact
  shape of cvc5's native `.so` build — get cached under whichever *root* package happened to
  fetch them first, when the pin is on the dependency. This is direct upstream evidence for why
  dependency-artifact staging is unsafe, not merely a toolchain/platform mismatch argument.
- `hcloud datacenter describe <dc>`, the reachability check the task description itself
  suggests, is dead on the live API (`API functionality was removed`); `hcloud location list`
  and `hcloud server-type list` are the live replacements and both work today.
- The solver extension's own `EXTENSION.md` currently states it "Deliberately does not provide:
  commands, hooks, **scripts**, a settings fragment" and `manifest.json`'s `provides.scripts` is
  `[]` — directly contradicted by this task's own `file_scope`
  (`agent-system/extensions/solver/scripts/`). The plan phase must update both together with
  adding the scripts.

## Context & Scope

This is phase 2 of a two-task series: task 790 (already `[COMPLETED]`) renamed and reshaped the
`z3` extension into `solver`; this task builds the actual cross-machine transport inside that
now-existing extension. The task description is unusually dense and itself carries most of the
mechanical facts (Lake flags, cold-start sizes, the account's existing credential) as settled
GROUND; this round's job was to re-derive what is checkable rather than carry those claims
forward unverified, and to find whatever prior art already exists for the same problem — which
turned out to be substantial, in a different repository entirely.

Scope for this task, per its own description: a provisioning/sync/build/stage/return/destroy
script, one per-provider adapter file (naming Hetzner nowhere else), a mechanical root-package
guard, a warm-image (snapshot) path with a stated invalidation rule, and one real, measured,
end-to-end proof: a control built remotely, landed locally, and replayed locally without
re-solving. The cost model, the estimate, routing/authorization, and any change to the solving
repository's own Lean encoding are explicitly out of scope. Ollama is explicitly ruled out as a
non-fit (token-billed inference, no job submission or machine rental) and is not reopened here.

This repository (`nvim`) is where the transport SCRIPT lives (`agent-system/extensions/solver/`,
a source-store directory per `.claude/rules/source-store-deploy-boundary.md`); the machine the
script targets and proves itself against is `~/Projects/Sapience/sapience-hackathon`, a
*different* git repository on the same machine, sharing the same Hetzner account and the same
`HCLOUD_TOKEN`. That sharing is itself a finding (see Risks & Mitigations).

## Findings

### Codebase Patterns

- **The solver extension's current shape has no `scripts/` yet.** `agent-system/extensions/solver/`
  holds `agents/`, `skills/`, `context/`, `manifest.json`, `EXTENSION.md`, `README.md`,
  `index-entries.json`, `opencode-agents.json` — no `scripts/` directory, and
  `manifest.json`'s `provides.scripts` is `[]`. `EXTENSION.md`'s own "Shape" section states the
  extension "Deliberately does not provide: commands, hooks, scripts, a settings fragment." This
  task's own `file_scope` contradicts that sentence directly, so the plan must change both the
  manifest's `provides.scripts` array and that prose sentence as part of adding the scripts —
  not as an afterthought.
- **No existing per-provider adapter precedent in this codebase.** A search for "adapter" under
  `agent-system/` and `.claude/` found no cloud-provider adapter pattern to reuse; the nearest
  analogous seam is the email extension's wrapper-binary boundary (`agent-system/extensions/email`:
  all mutation goes through nix-built wrapper binaries so the extension itself never calls
  `himalaya`/`notmuch`/`msmtp` directly) — a precedent for "one seam, nothing provider-specific
  leaks past it" as a house style, even though the email case is a different kind of boundary
  (wrapper binary vs. a single adapter file).
- **Existing bash scripts in `.claude/scripts/` already use `trap ... EXIT`-based cleanup**
  (e.g. `git-snapshot.sh`, `orchestrator-postflight.sh`, `roadmap-integration.sh`) — a directly
  reusable local idiom for "destruction is the one step that runs even on an error path."
- **No `coupled_generated_surfaces` entries apply.** `.claude-extensions.json`'s
  `coupled_generated_surfaces` array is absent/empty; nothing in this repository regenerates
  from the solver extension's scripts, so there is no stale-companion-surface hazard to design
  around here beyond the manifest/EXTENSION.md pair already named above.

### External Resources

**Hetzner Cloud, re-verified live against the real account (same `HCLOUD_TOKEN` the task
description names, read from `/run/secrets/hcloud_token`, 64 bytes, readable):**

- `hcloud` 1.64.1-dev is actually on `PATH` right now (`~/.nix-profile/bin/hcloud`), not 1.70.0 —
  a minor drift from the dotfiles declaration, not a blocker; the account and token both work
  with it.
- SSH key `hamsa` (id 133674825) is already registered on the account — matches what the
  sapience-hackathon repo's own prior task found.
- `hcloud server-type list` and `hcloud location list` both work live. `ccx43` (16 dedicated
  vCPU, 64 GB, 360 GB) is available in `fsn1`, `nbg1`, `hel1`, `ash`, `hil`, `sin` — matches the
  cost-model prior art's launchable shape.
- **`hcloud datacenter describe <dc>` is dead**: `hcloud: API functionality was removed
  (deprecated_api_endpoint, ...)`. This is exactly the reachability check the task description
  itself names as a candidate precondition — it must NOT be used. `hcloud location list` (or
  `hcloud server-type list`, which already carries per-location availability) is the live
  replacement.
- **A server is running right now that this task did not create**: `hcloud server list` shows
  id 179837001 (`sf1-measure`, `ccx43`, `hel1`, status `running`, age ~1h), billing at the
  cost-model prior art's recorded USD 0.4431/hour for `hel1`. This belongs to
  sapience-hackathon's own concurrent task 026 (confirmed by cross-referencing its
  `offload-run/provision.txt`, which names the same server id and creation timestamp). The
  account is multi-tenant across repositories/tasks on this machine.
- `hcloud image list --type snapshot` shows one snapshot (id 467071519, 2.76 GB, created from
  that same server) — also not this task's, for the same reason.
- The account's dedicated-vCPU limit is reported as 19 in the cost-model prior art (read from
  the console, not from either API endpoint). With one `ccx43` (16 vCPU) already running, only 3
  dedicated vCPU of headroom remain for any concurrent `ccx43` this task's own proof run might
  need — a real scheduling constraint if both tasks' proof runs ever overlap in time.

**Lake 5.0.0, re-verified live, with a load-bearing toolchain-resolution caveat:**

- Resolved through the sapience-hackathon repo's own pinned `lean-toolchain`
  (`leanprover/lean4:v4.35.0`), `lake --version` reports `Lake version 5.0.0-src+eb6cafb (Lean
  version 4.35.0)` and `lake cache --help` lists exactly: `get`, `put`, `add`, `clean`,
  `services`, and a STAGING COMMANDS group with `stage <map> <dir>`, `unstage <dir>`,
  `put-staged <dir>` — matching the task description's claim verbatim.
- `lake build --help`'s own text: "With the Lake cache enabled, the `-o` option will cause Lake
  to track the input-to-outputs mappings of **targets in the root package** touched during the
  build and write them to the specified file." This is Lake's own stated scoping — `-o` itself
  is root-package-scoped, not merely a convention this task's script must enforce from nothing.
  A live `lake build -o /tmp/.../map.jsonl LogosAgentSystems` against the already-built tree
  (16 lines written, an incremental re-check, not a cold build) hashes to `.ltar` files that
  live under `.lake/build/ir/LogosAgentSystems/*.ltar` — the root package's own module
  namespace — confirming the scoping empirically, not just from the help text.
  `lake cache stage`/`unstage`, by contrast, take an arbitrary mappings file with **no built-in
  package filter of their own** (`lake cache help stage`: "copies all artifacts described within
  the mappings file"); the guard has to exist because `stage`/`unstage` trust whatever mappings
  file they're given, even though `-o`'s own output is already root-scoped by construction.
- `lake cache get --help` documents `LAKE_CACHE_ARTIFACT_ENDPOINT` /
  `LAKE_CACHE_REVISION_ENDPOINT` as the remote-service configuration surface (defaulting to
  Reservoir if unset) — distinct from the `--scope`/`--repo` options `put`/`put-staged`/`add`
  use to avoid artifact-name collisions, since "Lake does not currently use cryptographically
  secure hashes for artifacts and outputs" (`lake cache help add`'s own text — matches the
  "Merkle hash mixture... no cache key to maintain" framing in the task description, but is more
  precise: the hash is not treated as cryptographically collision-resistant, hence the scope
  prefix).
- `lake pack`/`lake unpack` are confirmed as the stated fallback: `lake pack` "Packs the root
  package's `buildDir` into a gzip tar archive" and does not build anything; `lake unpack`
  reverses it. Both operate on the whole `buildDir`, with no per-module dedup — the heavier,
  simpler fallback the task description already names it as.
- **Toolchain-resolution hazard, found only by comparison**: this machine's *unpinned default*
  elan toolchain (the one that answers when no `lean-toolchain` file is present, as in this
  `nvim` repository) resolves to `Lake version 5.0.0-src+2fcce72 (Lean version 4.27.0-rc1)`,
  whose `lake cache --help` lists only `get` and `put` — **no `add`/`clean`/`services`, no
  staging commands at all**. Any script this task writes must resolve `lake` through the
  *target repository's own* `lean-toolchain` pin (`cd` into it and let elan resolve, or call
  `elan run $(cat lean-toolchain) lake ...`), never trust whatever `lake` happens to be first on
  `PATH`.
- The Lake cache artifact store itself lives at a shared, per-toolchain location
  (`~/.elan/toolchains/leanprover--lean4---v4.35.0/lake/cache/artifacts/`), not inside the
  project's own `.lake/`. This matters for the warm-image design: restoring a snapshot that
  contains only `.lake/packages` and `.lake/build` without also restoring (or rebuilding) this
  toolchain-level cache directory will not, by itself, make `lake cache stage` find anything to
  stage from a cold cache — the cold-start cost is in the *build*, and the cache directory is a
  separate, also-coupled piece of state.

**lean4 issues #16924 and #15958 — fetched live, both open:**

- **#16924**, "Lake: concurrent restores rewrite cache entries in place, and artifact copies are
  not atomic" (open, `bug`, `P-high`): confirms the task description's claim that reads have no
  hash check ("Lake reads cache entries without a hash check") and that restores are non-atomic
  (`copyFile` = `readBinFile` + `writeBinFile`, which truncates the destination in place; a
  concurrent restore of the same entry falls back to a copy that can leave a truncated shared
  cache file if interrupted). This is a shared-cache-directory hazard, relevant if this task's
  script ever lets two build processes (e.g. a resumed run after a crash, or two concurrent
  proof attempts) restore into the same local Lake cache concurrently.
- **#15958**, "Lake: custom target / extern_lib jobs don't set the current package, so their
  artifacts are cached under the requesting root's scope" (open): this is the *specific*
  upstream confirmation of the root-package hazard, sharper than the task description's general
  "no separate solver process... nothing to intercept at the query level" framing. It says
  plainly that a dependency's `extern_lib`/custom-target artifacts (cvc5's native `.so` build is
  exactly this shape) get filed under whichever root package fetched them first, and that the
  dependency's own `enableArtifactCache` setting is ignored for these targets — the requester's
  setting decides. This is independent, mechanism-level evidence (not just a
  platform/architecture argument) for why staging anything beyond the root package is unsafe.

**Prior art in the solving repository itself
(`~/Projects/Sapience/sapience-hackathon`), found by grep, not assumed:**

- `docs/offload.md` already exists and settles the cost-model side this task deliberately
  excludes (provider = Hetzner Cloud, `ccx43`/`hel1`, snapshot pricing, VAT, egress, billing
  pause mechanics) — useful background, out of this task's scope, and not duplicated here.
- `specs/026_cloud_measurement_machine_of_record` (status `in_progress`, a *different,
  currently-active* task unrelated to this one, found live via `hcloud server list` as noted
  above) has already executed most of the *mechanical* steps this task's own WORK items ask
  for, as a byproduct of a different goal (making a rented machine the measurement-of-record for
  a cost metric, not proving the Lake artifact-cache round trip):
  - Real provisioning (`hcloud server create --type ccx43 --location hel1 --image debian-13
    --ssh-key hamsa`), SSH-reachable in ~15 s.
  - Transport by `git bundle` + `scp` + `git clone -b <branch> <bundle>`, explicitly because a
    GitHub clone would not serve a branch ahead of `origin` — a real decision this task's own
    script should expect to make the same way, since the solving repository's branch state is
    the same shape.
  - A **documented operational failure mode and its fix**: the first remote-build launch used
    `nohup ssh root@host bash build.sh > local.log`, which makes the SSH *connection* the
    build's lifeline; the connection dropped mid-build ("Connection timed out") and the local log
    stopped, even though the remote build kept running to completion. The fix recorded for next
    time: `setsid nohup` **on the remote side**, writing to a remote log/sentinel file, polled
    from the local side — this is a directly reusable lesson for this task's own "sync source,
    build" step.
  - A real cold dependency build timed end to end: 935 s total (925 s default target + 10 s
    `ControlsExpect`) for the same twelve packages this task's own GROUND names (veil, auto,
    cvc5, Lasso, batteries, aesop, smt, plus four more) — a real, if indirect, corroboration of
    the task description's 8.4 GB / cold-start framing.
  - A three-point pin gate (cvc5 `--version`, the veil fork's pinned git revision, the
    `lean-toolchain` file) run and passed before trusting any measurement — a model for this
    task's own "what invalidates the snapshot" question: the toolchain file and the manifest's
    pinned revisions are exactly what that prior task already checks.
  - A real snapshot taken and measured: `image_size` 2.76 GB (`GET /v1/images/<id>`), against
    the cost-model page's own 25 GB estimate — the task's own COLD START figure (8.4 GB of
    built dependencies) is closer to this measured snapshot size than to the stale 25 GB
    estimate, which is a useful sanity check for this task's own snapshot-size expectations.
  - Disciplined disposal: server deleted within ~8 minutes when a pre-build gate did not
    resolve cleanly (cost ≈USD 0.06), verified empty afterward via `hcloud server list` /
    `hcloud image list --type snapshot`.
  - **What that prior task does NOT do, and this task still must**: it never runs `lake cache
    stage`/`unstage`. Its "bring the text home" step is `scp`-ing `costs.tsv` and captured
    condition logs — plain text, not built artifacts — explicitly because its own plan states
    `docs/runs/*.txt` and the built `.lake` tree do not come home in that workflow at all. The
    artifact-cache round trip (stage on the rented machine, unstage locally, replay without
    re-solving) that is this task's actual DONE WHEN criterion is therefore **not yet proven
    anywhere**, in either repository, by either task.

### Generated/Derived Companion Surfaces

- `agent-system/extensions/solver/manifest.json`'s `provides.scripts` array (currently `[]`) is
  a companion surface of whatever scripts land under `agent-system/extensions/solver/scripts/`:
  the extension-loading machinery reads `provides.scripts` to know what to deploy, so every new
  script name must be added there by hand — there is no generator that derives this list from
  the directory listing.
  `agent-system/extensions/solver/EXTENSION.md` similarly describes the extension's shape in
  prose (currently "Deliberately does not provide: ... scripts ...") and is a merge source into
  `.claude/CLAUDE.md` (`merge_targets.claudemd` in the manifest) — both are hand-authored and
  both must be updated together with adding the scripts; neither regenerates automatically.
- No other generated/derived surface was identified as coupled to this task's anticipated edits.

## Decisions

- **Treat the sapience-hackathon repository's `specs/026_cloud_measurement_machine_of_record` as
  read-only prior art, not as a resource to act on.** It is a live, currently `in_progress` task
  in a different repository, with its own running billable server; this dispatch only read its
  artifacts (plan, report, summary, `offload-run/*`, handoffs) and the live `hcloud` state they
  reference. Nothing there was modified.
- **Did not provision any real machine in this research round.** Spinning up a Hetzner server
  to validate the provisioning path would cost real money and is exactly the kind of
  outward-facing, hard-to-reverse action that calls for confirmation first; the live,
  no-cost checks already run (`server-type list`, `location list`, `ssh-key list`, `image list`,
  `server list`, `lake --help`/`lake cache help <cmd>`, a real but free `lake build -o` against
  an already-built tree) were sufficient to validate every claim in scope for research.
- **The root-package guard's mechanical anchor is `lake build -o`'s own target-scoping, not a
  from-scratch invention.** The plan should design the guard as a check that every path named in
  a staging mappings file resolves under the root package's own `.lake/build/ir/<RootPkg>/` (or
  equivalent root-package build output prefix) before calling `lake cache stage`/`unstage`,
  rather than trying to enumerate "dependency artifact" paths by name or extension — `.so` is a
  derived symptom (native extern_lib output), not the actual boundary; the actual boundary is
  package ownership, and `-o`'s root-only scope already gives a byproduct-free way to check it.

## Recommendations

1. **Resolve `lake` through the target repository's own pin in every script, never through
   whatever is first on `PATH`.** Either run from inside the repository and let `elan` resolve
   the pin automatically, or call `elan run $(cat lean-toolchain | sed 's/.*://') lake ...`
   explicitly. The default-toolchain Lake on this machine lacks the staging subcommands
   entirely; a script that silently uses it would fail in a way that looks like the feature
   doesn't exist, not like a resolution bug.
2. **Mint a unique, checkable name/tag for every server this task's own script creates, and
   scope every "what's mine" query (and the destroy step) to that tag — never to "everything on
   the account."** The account is shared with at least one other concurrently-running task in a
   different repository right now; a destroy step that lists and deletes indiscriminately is a
   real, demonstrated hazard, not a hypothetical one.
3. **Build the root-package guard against `lake build -o`'s own root-package scoping, checked
   structurally against the mappings file's recorded output paths, not against a denylist of
   extensions (`.so`, `.a`) or directory names.** This generalizes correctly to any future native
   dependency, and it matches a mechanism Lake already documents and that this round verified
   empirically.
4. **Reuse the sapience-hackathon prior task's `git bundle` transport and `setsid nohup` +
   remote sentinel-file build pattern** rather than re-deriving a transport and discovering the
   dropped-SSH-connection failure mode again; both are already written down with the exact
   commands in that task's `offload-run/provision.txt`.
5. **Update `agent-system/extensions/solver/manifest.json`'s `provides.scripts` array and
   `EXTENSION.md`'s "Shape" paragraph together with adding the scripts**, in the plan/implement
   phases — not as a follow-up. The current prose directly contradicts this task's file_scope
   today.
6. **State the warm-image invalidation rule as: the `lean-toolchain` file's content, and every
   `[[require]] ... rev =` pin in `lakefile.toml`/`lake-manifest.json` for a dependency that
   builds a native artifact (cvc5 above all).** This is the exact three-point set the
   sapience-hackathon prior task's pin gate already checks, and is strictly narrower than "the
   manifest" in general — a changed *Lean-only* dependency pin does not invalidate a snapshot
   built from native artifacts, only a changed pin on a package that builds something
   platform-specific does.
7. **Before any real provisioning run in the implement phase, re-check `hcloud server list` and
   `hcloud image list --type snapshot` live** (not from this report) — the account's state is
   actively changing from a concurrent task's own work, and this round's snapshot of it will be
   stale by the time implementation starts.

## Risks & Mitigations

- **Risk: a destroy/cleanup step targets or lists a server it did not create.** Observed live:
  the account currently has another task's running server. Mitigation: tag-scoped
  identification (Recommendation 2); never call a bare "delete all" against the account.
- **Risk: the script silently resolves an `lake` without staging subcommands and fails in a
  confusing way.** Observed live: this machine's own default elan toolchain is such a `lake`.
  Mitigation: Recommendation 1, plus a precondition check that asserts `lake cache --help`
  contains `stage`/`unstage` before proceeding, failing loudly and early if not.
- **Risk: a dependency's native artifact (cvc5's `.so`, or a future one) gets staged into the
  cache under the wrong package's scope and silently corrupts a later build on a different
  architecture.** Confirmed as a real, open upstream defect (#15958), not a hypothetical.
  Mitigation: Recommendation 3 (structural root-package check), plus never staging anything
  broader than the root package's own output prefix regardless of what a mappings file claims.
- **Risk: a concurrent restore into a shared Lake cache directory corrupts a cache entry**
  (#16924, open, non-atomic `copyFile`, no hash check on read). Mitigation: the script's own
  `unstage` step should run as a single serialized operation per machine (never two concurrent
  unstages into the same cache), consistent with the task's broader "idempotent, resumable"
  requirement — this is a reason to enforce that seriality, not just a style preference.
- **Risk: `hcloud datacenter describe` (named in the task description as a candidate
  precondition) is dead on the live API** and would make a precondition check fail
  unconditionally, every time, for a reason unrelated to actual reachability. Mitigation: use
  `hcloud location list` / `hcloud server-type list` instead, confirmed live and working.
- **Risk: a rented machine outlives its run because of a crash mid-script, not just an ordinary
  error.** The sapience-hackathon prior task's own disposal discipline (destroy within minutes
  of an unresolved gate) is a good precedent, but that task's own crash path (a dropped SSH
  connection) shows the *local* process can lose its own liveness signal while the *remote*
  machine keeps running and billing. Mitigation: the destroy step must be driven by a durable
  local record of "a server with this tag exists," checked and acted on even on a fresh
  invocation after a crash — not solely by an in-process `trap ... EXIT`, which cannot fire if
  the whole script (not just a subshell) is killed outright.

## Context Extension Recommendations

- **Topic**: cloud offload transport for the solver extension.
- **Gap**: `.claude/context/index.json` has no entries at all under the solver extension's
  context tree for this topic (confirmed: a query for `path` containing `"solver"` returns
  nothing), and there is currently no `agent-system/extensions/solver/context/project/solver/`
  file describing the rented-machine transport, the root-package guard, or the warm-image
  invalidation rule.
- **Recommendation**: once implemented, add a domain file (e.g.
  `context/project/solver/domain/cloud-offload.md`) documenting the adapter seam, the guard's
  structural check, the snapshot invalidation rule, and the `setsid nohup`/sentinel-file remote
  build pattern, and register it in `index-entries.json` so it is discoverable the way the
  extension's other domain files already are.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh ... 28 791` → `FRESH`
- `jq -r '.active_projects[] | select(.project_number==791)' specs/state.json`
- `find agent-system/extensions/solver -type f`
- `grep -rl "hcloud" --include="*.sh" ~/Projects/Sapience/sapience-hackathon`
- `find ~/Projects/Sapience/sapience-hackathon -iname "*offload*" -o -iname "*rent*" -o -iname "*hetzner*"`
- `cat ~/Projects/Sapience/sapience-hackathon/docs/offload.md`
- `cat ~/Projects/Sapience/sapience-hackathon/specs/026_cloud_measurement_machine_of_record/offload-run/{provision,pins,clock,disposal}.txt` and `snapshot.json`
- `hcloud server-type list`, `hcloud location list`, `hcloud datacenter list` (failed, deprecated), `hcloud image list --type snapshot`, `hcloud server list`, `hcloud ssh-key list` (live, `HCLOUD_TOKEN` from `/run/secrets/hcloud_token`)
- `lake --help`, `lake build --help`, `lake cache --help`, `lake cache help stage|unstage|put-staged|add`, run against both the sapience-hackathon repo's pinned toolchain and this machine's default elan toolchain
- A real `lake build -o /tmp/.../map.jsonl LogosAgentSystems` against the already-built
  sapience-hackathon tree, and inspection of the resulting mappings file plus `.lake/build/ir/`
- A `web-fetch` agent dispatch fetching `https://github.com/leanprover/lean4/issues/16924` and
  `.../issues/15958` live (HTTP 200 both, no redirect)

### References

- `docs/offload.md`, `specs/026_cloud_measurement_machine_of_record/plans/01_cloud-measurement-machine-record.md`, and its `offload-run/` artifacts, all in `~/Projects/Sapience/sapience-hackathon` (a different repository — cited here as external prior art, not as a task reference within this repository).
- `agent-system/extensions/solver/{manifest.json,EXTENSION.md}` in this repository.
- `leanprover/lean4` issues #16924 and #15958 (GitHub, fetched live 2026-12-10).
