# Research Report: Task #821

**Task**: 821 - Controls generated glob set disagreement
**Started**: 2026-12-11T21:25:00Z
**Completed**: 2026-12-11T22:10:00Z
**Effort**: light (single landing file, mechanism fully pinned down by direct measurement)
**Dependencies**: None
**Sources/Inputs**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (source store, this repository)
- The consuming repository `/home/benjamin/Projects/Sapience/sapience-hackathon` (read-only to
  this task): `.gitignore`, `lakefile.toml`, `scripts/gen-controls.sh`, `scripts/check-controls.sh`,
  `LogosAgentSystems/SF1/controls.tsv`, `git ls-files` over `LogosAgentSystems/SF1/Controls/`
- `specs/807_offload_replay_gate_real_control_refusal/plans/02_cross-machine-key-divergence.md`
  (prior art: this task is the "recommended as a NEW task" item from that plan's Non-Goals
  section, measured there but deliberately not fixed there)
- `specs/807_offload_replay_gate_real_control_refusal/reports/01_replay_gate_real_control_refusal.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The defect is confirmed exactly as described, independently re-measured.** `ControlsGenerated`
  is a `lean_lib` whose `globs` resolve from the filesystem (`lakefile.toml:77-79` in the
  consuming repo), rooted at a directory the consuming repo's own `.gitignore:5` ignores outright
  (`/LogosAgentSystems/SF1/Controls/Generated`). `git ls-files` there returns exactly 2 of the 118
  files currently on local disk. `solver-offload-run.sh` transports the repo as a `git bundle`
  (`sync` step), which by construction carries only tracked content — the remote clone starts with
  zero files in that directory, not 118, and resolves a different module set under the identical
  target name `ControlsGenerated`.
- **The task description's named fix command is directionally right but mechanically wrong, and
  this report uses the corrected one.** Bare `scripts/gen-controls.sh` (no flags) does NOT
  populate `Controls/Generated/`; it writes `Controls/<Name>.lean` fragment files (`Counter.lean`,
  `Exhausted.lean`, `Reach.lean`, etc.), which are already git-tracked and untouched by this
  defect. The actual generator of the `Generated/` module set is `scripts/check-controls.sh`'s
  internal per-control-row `write()` loop, which itself shells out to
  `gen-controls.sh --variant NAME --fragment FILE --out Controls/Generated/NAME.lean` once per row
  of the tracked `controls.tsv` (62 lines) using the tracked `Controls/seeds/*.subst`/`*.trace`
  files (120 tracked) and the tracked `Model.lean`. This loop runs unconditionally on any
  unscoped, non-`--fixed` invocation of `check-controls.sh`, including under `--dry-run`.
  **Recorded as a `design-record defect or ambiguity` issue** (see Issue Log — logged this
  session) rather than silently substituted.
- **`check-controls.sh --dry-run` is the correct remote pre-build command, not plain
  `check-controls.sh`.** Without `--dry-run`, the script falls through past the generation loop
  into "the run" section, which actually executes every control's `lake build` — duplicating the
  very remote solve the transport exists to perform once. `--dry-run` runs the identical
  generation loop (so the full deterministic module set is written either way) but then only
  issues `lake build --no-build` per module (a metadata check, not a build) — the same zero-cost
  idiom `solver-offload-run.sh` already uses for its own replay gate (`lake build --no-build`,
  referenced at lines 491/514/519).
- **Generation is proven deterministic and committed-input-only**: `Model.lean`, `controls.tsv`,
  and all 120 `Controls/seeds/*` files are tracked; `gen-controls.sh`'s own doc comment states a
  file whose content would not change is left untouched; no Lean/Lake elaboration is required for
  the write step itself (`gen-controls.sh` requires only `python3`, not `lake`/`elan`). This
  matches the task description's claim that no owner ruling is needed — the fix is mechanical.
- **The shared transport script is repo-agnostic by construction** (`--repo`, `--package`,
  `--target` are all CLI args; no project-specific path appears anywhere in
  `solver-offload-run.sh` today). Any fix naming `check-controls.sh` must therefore be gated on
  that file's presence on the remote clone, not unconditional — most consuming repos will not
  have it. This is a design decision for the implementation, not an open research question: an
  existence check (`[ -f scripts/check-controls.sh ]`) composed into the existing `BUILD_CMD`
  string is the natural, lowest-footprint mechanism, consistent with this script's own existing
  idiom of file-existence-gated conditionals (e.g. the `jq` idempotent-install check in the
  `sync` step) and the "no owner ruling needed" framing — it needs no new CLI flag and degrades
  to a no-op for every repo that lacks the file.
- **A parity gap survives the remote-only fix and is worth naming for planning: the local side of
  the "verify" step (the replay gate, which runs `lake build --no-build` locally) compares against
  whatever `Controls/Generated/*.lean` already happens to sit on the local developer's disk** —
  not against a freshly-regenerated set. If local is stale relative to the committed tip (e.g. a
  developer forgot to re-run the generator after a `controls.tsv`/seed edit), the two sides can
  still disagree even after the remote-side fix lands, for a reason unrelated to the transport.
  Running the identical regenerate-before-check step symmetrically, locally, immediately before
  the verify step's `lake build --no-build` call, removes that residual gap at the same cost
  (python3 text substitution, no solve) and is recommended below.
- **Evidence the task description cites (independent runs against `ControlsGenerated` and
  `ControlsReach`) is consistent with, but does not itself prove, this specific mechanism** — this
  report traces the mechanism directly from the filesystem/git state and the two scripts' own
  logic, rather than relying on run-log inference, so the two lines of evidence are independent
  and agree.

## Context & Scope

Researched: why `ControlsGenerated` resolves a different module set locally and on an offloaded
remote machine under the identical Lake target name; whether the fix the task description names
is the right one, mechanically; where in the shared transport script the fix belongs; and whether
the fix can be made without touching the consuming repository (out of scope by the task's own
single named landing target) or hardcoding that repository's layout into shared, repo-agnostic
infrastructure.

**Deliberately out of scope**, per the task description's own framing and confirmed by this
research: any change to the consuming repository's files (read-only to this task; the landing
target is exclusively `agent-system/extensions/solver/scripts/solver-offload-run.sh`); the
adjacent, textually-distinct task of one rented machine serving several Lake targets in one run
(tracked separately: `810_multi_target_offload_run_one_warm_machine`); and any owner ruling on
cost/ceiling policy (generation is mechanical and free of judgment calls, as the task states).

**No rental was made and none was needed.** Every question this report answers was answered by
reading the tracked/ignored state of the consuming repository's git history and by reading the
two scripts' (`gen-controls.sh`, `check-controls.sh`) own logic and doc comments; nothing here
depends on an actual remote build.

## Findings

### Codebase Patterns

**Confirmed root cause, independently re-measured.**
- Consuming repo `.gitignore:5`: `/LogosAgentSystems/SF1/Controls/Generated` (exact line/path).
- Consuming repo `lakefile.toml:77-79`:
  ```
  [[lean_lib]]
  name = "ControlsGenerated"
  roots = ["LogosAgentSystems.SF1.Controls.Generated"]
  globs = ["LogosAgentSystems.SF1.Controls.Generated.+"]
  ```
- `git ls-files LogosAgentSystems/SF1/Controls` returns exactly two paths under `Generated/`
  (`SpawnStartUnlogged.lean`, `SpawnStartUnloggedRefuted.lean`) out of 118 files currently present
  on local disk under that directory — matching the task description's "2 of 118" figure exactly.
- `solver-offload-run.sh`'s `sync` step (around line 316-318) creates a `git bundle` from the
  local branch tip and clones that bundle on the remote (`sync` step, dry-run and real-run
  branches alike). A git bundle carries only what git tracks; the remote clone therefore starts
  with 0 files under `Controls/Generated/`, not 118, before any build runs. The `build` step's
  `BUILD_CMD` (line 356) then runs `lake build ... ${TARGET}` directly against that zero-file
  tree with no generation step at all.

**The generator that actually matters is `check-controls.sh`, not bare `gen-controls.sh`.**
- `gen-controls.sh` with no flags (`mode=all`) writes `Controls/<Name>.lean` from
  `Controls/<Name>.veil` fragments — a different, already-tracked set of files
  (`Counter.lean`, `Exhausted.lean`, `Reach.lean`, etc.), unrelated to the `Generated/` glob root.
- `check-controls.sh` (consuming repo, `scripts/check-controls.sh`) is the script that populates
  `Controls/Generated/`. Reading its body directly: after an unconditional freshness guard
  (`bash scripts/gen-controls.sh --check || bad ...`, line ~474) and a stale-file purge, it defines
  `write()` (line ~493), which calls
  `bash scripts/gen-controls.sh --variant "$name" --fragment "$tmp/frag" ... --out "$cdir/Generated/$name.lean"`
  once per control row, and a loop (`if [ "$fixed_only" -eq 0 ]; then for id in $(ids_of any); do
  ... write ... done; fi`) that calls `write()` for every row of `controls.tsv` whenever the
  script is invoked without naming specific control ids (i.e., with no positional `CONTROL_ID`
  arguments) — which is the unscoped, "everything" invocation shape. This loop runs identically
  whether or not `--dry-run` is given; `--dry-run` only changes what happens *after* generation
  (reporting via `lake build --no-build` instead of actually building).
- Inputs to this loop are exclusively tracked files: `LogosAgentSystems/SF1/controls.tsv` (62
  lines, tracked), `LogosAgentSystems/SF1/Model.lean` (tracked), and all 120 files under
  `LogosAgentSystems/SF1/Controls/seeds/` (tracked, confirmed via `git ls-files`). `gen-controls.sh`
  requires only `python3` to run (no `lake`/`elan`), and its own doc comment states "a file whose
  content would not change is left untouched" — i.e. the write is idempotent and its result is a
  pure function of the tracked inputs, the same on any machine.

**Why `--dry-run` and not a bare invocation.** Without `--dry-run` (and without `--fixed`),
`check-controls.sh` falls through past the generation loop into its "run" section (starting
around line ~614), which calls `run_lake` to actually build/solve every batch of controls — i.e.
it performs the genuine SMT/Veil solve for every control in the table, which is exactly the
redundant-solve cost the offload transport exists to avoid paying twice. `--dry-run` runs the
identical generation loop, then for each module calls `lake build --no-build` purely to report
"up to date" / "would run" / an error — a metadata-only check with no job execution, matching the
transport's own existing replay-gate idiom at `solver-offload-run.sh:491,514,519`
(`lake build --no-build`).

**The shared transport is already repo-agnostic.** `solver-offload-run.sh` takes `--repo`,
`--package`, and `--target` as required CLI flags (lines 66-68, 79-80, 92); no project-specific
path, package name, or Lean module name appears anywhere else in the script. `REMOTE_REPO_DIR`,
`ROOT_PKG`, and `TARGET` are the only repo-specific values and they all come from the caller. This
means a repo-specific generator name cannot be unconditionally woven into `BUILD_CMD` without
either (a) gating it behind an existence check on the remote clone, or (b) adding a new
caller-supplied flag naming the pre-build command. The script already uses pattern (a) for a
different purpose: the `sync` step's idempotent `jq` presence check
(`command -v jq >/dev/null 2>&1 || (... apt-get install -y -qq jq ...)`), which is the same shape
("do nothing if the precondition the remote doesn't have doesn't apply / already holds, else take
the one needed action") this fix would reuse with `[ -f scripts/check-controls.sh ]` in place of
`command -v jq`.

**The verify step's parity gap.** `solver-offload-run.sh`'s `verify` step (replay gate) runs
`lake build --no-build ... --package ${ROOT_PKG} ${TARGET}` **locally** (lines ~491/514/519,
inside the `verify` step body) against whatever is currently on the local filesystem under
`Controls/Generated/`. It does not regenerate that directory first. If a developer's local
checkout has not re-run the generator since the last edit to `controls.tsv`/a seed file (nothing
in this transport enforces that it has), the local module set used for the replay-gate comparison
can itself be stale relative to the committed tip that both the remote clone and a freshly-run
local generator would produce — a second, narrower way for the two sides to disagree that
surviving only the remote-side fix (as named in the task description) would not close.

### Generated/Derived Companion Surfaces

- `Controls/Generated/*.lean` in the consuming repository (`/home/benjamin/Projects/Sapience/sapience-hackathon`) is the generated/derived companion surface this task's anticipated edit (to the shared, repo-agnostic `solver-offload-run.sh`) is about — but that surface itself is owned and regenerated entirely by that repository's own `scripts/check-controls.sh`/`scripts/gen-controls.sh`, which this task does not and must not edit (the consuming repo is read-only here; the single named landing target is `agent-system/extensions/solver/scripts/solver-offload-run.sh`). No file *inside this repository* (the nvim config / source-store repo) is itself generated or derived from anything this task's anticipated edit would touch — `solver-offload-run.sh` is the hand-authored shared transport script, not a generated artifact, and it has no generated companion surface of its own. The coupling this task closes is cross-repo (this repo's transport invoking the consuming repo's own generator correctly), not a same-repo generator/companion-surface pair.

## Recommendations

1. **Insert a conditional, existence-gated regeneration clause into the remote `BUILD_CMD` string**
   (`solver-offload-run.sh`'s `build` step, where `BUILD_CMD` is composed, currently line 356),
   immediately after `cd ${REMOTE_REPO_DIR}` and before the `elan run ... lake build ...` call:
   something in the shape of
   `{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run >/root/offload-controls-regen.log 2>&1 ; } ; ` —
   note the trailing `;` rather than `&&`, so that a nonzero exit from `check-controls.sh` (e.g. an
   unrelated control's `lake build --no-build` reporting an error for a reason having nothing to
   do with the requested `TARGET`) never blocks the real build that follows. This is one
   self-contained edit site in the one landing file the task names; no change to the consuming
   repository, no new CLI flag, and a correct no-op for every repo that lacks
   `scripts/check-controls.sh`.
2. **Close the local-side parity gap named above** by running the same existence-gated
   regeneration step locally, immediately before the `verify` step's `lake build --no-build`
   invocation (also `solver-offload-run.sh`, around lines 491-519), so the replay gate's local
   side is compared against a freshly-regenerated set rather than whatever happens to already be
   on disk. This keeps both comparison points (remote build, local verify) symmetric and removes
   a residual disagreement source this report measured but the task description does not name.
3. **Confirm `python3` is present on the remote base image / warm snapshot** before relying on
   this fix; `gen-controls.sh` requires it and nothing in `solver-offload-run.sh`'s provisioning
   path currently checks for or installs it (unlike the existing `jq` idempotent-install
   precedent in the `sync` step, which is the pattern to copy if `python3` turns out to be
   missing). This is a one-line existence check to add alongside the new regeneration clause, not
   a separate task.
4. **Extend `tests/test-solver-offload-run-dryrun.sh`** (the existing dry-run exercise of every
   transport step) with a case asserting the new clause's shape: a synthetic remote repo tree that
   does/does not carry a `scripts/check-controls.sh` stub, confirming the clause is a no-op in the
   absent case and runs (without ever failing the surrounding build) in the present case.
5. **Do not adopt the task description's literal text (`scripts/gen-controls.sh`) as the command
   to run remotely** — use `scripts/check-controls.sh --dry-run`, for the reasons in Findings
   above. This correction should be carried into the implementation plan explicitly, since the
   bare command would silently do nothing for this defect (it generates the wrong files) while
   appearing to "run the generator."

## Decisions

- The landing mechanism is confirmed as a single edit to
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`'s `build`-step `BUILD_CMD`
  composition (existence-gated, repo-agnostic), not a change to the consuming repository and not
  a new CLI flag threaded through every caller.
- The correct remote command is `scripts/check-controls.sh --dry-run`, not bare
  `scripts/gen-controls.sh` as the task description states; this report's corrected mechanism
  supersedes the literal task-description text for planning purposes. Recorded as an issue-log
  entry this session (class `design-record defect or ambiguity`, severity minor).
- The local-side `verify`-step parity gap (Finding above) is treated as in-scope for this same
  task rather than deferred, since it is the identical mechanism (regenerate from committed
  inputs, zero marginal cost) applied at the second of the two comparison points the transport
  already has, not new scope.

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| `check-controls.sh --dry-run` still issues one `lake build --no-build` per control row (not just the requested `TARGET`'s modules), adding remote wall-clock before the real build | Measured as metadata-only (`--no-build`, no job execution); the existing codebase already pays this exact cost pattern for its own replay gate. If this proves non-negligible on a real run, scoping the invocation to only the rows the requested `TARGET` needs is a narrower follow-up, not a blocker to adopting the unscoped (simpler, always-correct) form first |
| `python3` absent on a given remote image | Name 4 above: an idempotent existence+install check mirroring the `jq` precedent, added in the same edit |
| A consuming repo other than the one studied here uses a different generator filename/convention for its own gitignored glob-resolved Lake targets | Out of scope for this task by its own single named landing target; the existence-gated clause is a no-op for any such repo today, and a second repo's own convention is a separate task if it arises |
| The `;`-terminated (non-`&&`) composition silently swallows a real, relevant failure of the generator itself (e.g. a seed file corrupted) | The regeneration log is redirected to a named remote file (`/root/offload-build.log`'s sibling `/root/offload-controls-regen.log` in the sketch above) rather than discarded, so a planning/implementation phase can decide whether to surface it in the run's own log/report without gating the build on it |

## Context Extension Recommendations

- **Topic**: cross-repo generated-artifact regeneration convention for the cloud offload transport.
- **Gap**: `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (the
  domain doc for this transport) does not currently document any convention for a consuming
  repo's own gitignored, generator-derived Lake target, or how/whether the transport should
  regenerate such content remotely before building.
- **Recommendation**: once this task's fix lands, add a short subsection to `cloud-offload.md`
  naming the existence-gated regeneration pattern as the sanctioned mechanism for this class of
  cross-machine module-set disagreement, so a future consuming repo with its own generator-derived
  glob target has a documented precedent to follow (or extend) rather than rediscovering this
  report's mechanism independently.

## Appendix

- Search queries / commands used: `grep -rn "ControlsGenerated\|ControlsReach"`,
  `grep -rn "gen-controls"`, `git ls-files LogosAgentSystems/SF1/Controls`,
  `find LogosAgentSystems/SF1/Controls/Generated -type f | wc -l`,
  `sed -n` reads of `gen-controls.sh`, `check-controls.sh`, `lakefile.toml`, `.gitignore`
  (consuming repo), and `solver-offload-run.sh` (this repo's source store).
- References: `specs/807_offload_replay_gate_real_control_refusal/plans/02_cross-machine-key-divergence.md`
  (Non-Goals section, the item recommending this task); consuming-repo paths cited inline above by
  exact relative path and, where available, exact line numbers at research time.
