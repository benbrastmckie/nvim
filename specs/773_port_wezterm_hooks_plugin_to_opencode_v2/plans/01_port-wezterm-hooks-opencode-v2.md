# Implementation Plan: Task #773

- **Task**: 773 - Port `.opencode/plugins/wezterm-hooks.js` to the OpenCode v2 plugin format so sf1-dev stops reporting a failed plugin
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/773_port_wezterm_hooks_plugin_to_opencode_v2/reports/01_port-wezterm-hooks-opencode-v2.md
- **Artifacts**: plans/01_port-wezterm-hooks-opencode-v2.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Starting Commit**: 0762bfaf826f41afe6dc6b57bc20bf804ba8799e

## Overview

One hand-authored file changes: `.opencode/plugins/wezterm-hooks.js` grows a v2-shaped
`export default { id, setup }` alongside its existing v1 named export, so the same file satisfies
both the OpenCode v2.2.0 loader (which sf1-dev runs and which currently rejects the file with
`SchemaError(Missing key ["default"])`) and the older v1 factory-function loader. The v2 `setup`
reproduces only the TTS / amber-tab half of today's behavior via
`ctx.event.subscribe({ types: [...] })`; the task-number-display / clear-status half is
deliberately not reproduced inside sf1-dev, per the owner's recorded decision. A stale hook-script
filename inside the same file is fixed in passing.

### Research Integration

Every porting fact below is taken from the research report and was re-confirmed against the live
v2.2.0 checkout (`~/coretx-worktrees/sf1-opencode/opencode`) at plan time:

- The loader's schema is `Schema.Struct({ default: Schema.Union([{id, effect}, {id, setup}]) })`
  (`packages/core/src/plugin/module.ts`), decoded with `Schema.decodeUnknownEffect`, which ignores
  excess properties. Extra named exports on the module, and extra keys inside `default`, are
  therefore harmless — this is what makes one dual-shaped file possible rather than two files.
- `setup`-shaped defaults are adapted through `PluginPromise.fromPromise`
  (`"effect" in value ? value : PluginPromise.fromPromise(value)`), so a Promise-style plugin runs
  inside the same host as the `sapience.sf1` reference plugin.
- `session.idle`, `session.status`, `permission.asked` are unchanged v2 event-type strings;
  `question.asked` does not exist in v2 and its replacement is `form.created`
  (`packages/schema/src/{session-status-event,permission,form}.ts`).
- `SubscribeOptions` is `{ types?: ReadonlyArray<Type>, signal?: AbortSignal, onActivity?: () => void }`
  (`packages/client/src/shared-events.ts`) — the `signal` field gives `setup`'s returned cleanup a
  real cancellation mechanism, better than the reference plugin's own `stop`-flag loop break.
- No `$` shell helper exists on v2's Promise `Context`; `node:child_process` is the sanctioned
  replacement (the `sapience.sf1` reference plugin imports `spawnSync` from it directly).

**Two porting facts this plan adds, which the research report does not state:**

1. **Event payloads are enveloped.** `Event.ephemeral({ type, schema })` produces
   `{ id, type, created, data: { ... }, location?, metadata? }`
   (`packages/schema/src/event.ts`, `PayloadBase`). The v1 handler's `event.status?.type` must
   therefore become `ev.data?.status?.type` in the v2 path, not `ev.status?.type`. This is
   confirmed by the reference plugin's own consumption pattern (`ev?.data?.sessionID`,
   `ev?.data?.text`). Porting this field path incorrectly produces a plugin that loads cleanly and
   silently never cancels a pending TTS timer.
2. **The project directory comes from `ctx.location`, not a `directory` argument.** v2's `Context`
   exposes `app` (name/version/channel only) and `location: Location.Info`, whose
   `directory` and `project.directory` are both absolute paths (`packages/schema/src/location.ts`).
   v1's `{ $, directory }` destructuring has no v2 counterpart.

### Prior Decision and Obligation Discharge

The owner's recorded answer (`.decisions.json`, cycle 1) carries this obligation: port
`session.idle`, `session.status` and `permission.asked` to the v2 Module schema with
`question.asked` remapped to `form.created`; attempt no task-number-display substitute inside
sf1-dev; fix the stale `wezterm-clear-status.sh` path reference. All three parts are discharged by
this plan and are individually verifiable — the first by Phase 2's subscribed `types` array and the
module-shape assertion, the second by the absence of any `command.execute.before` or
`session.hook("prompt")` wiring in the v2 `setup` (Phase 2's verification asserts this negatively),
the third by Phase 1. No second obstruction was found, so no new `user_decision` is raised.

One point of the owner's answer needed plan-time checking rather than assumption: "keeping it
working under plain OpenCode v1.4.0 where the current file still loads." There is **no plain
OpenCode runtime installed on this machine** — no `opencode` on `PATH`, `~/.config/opencode`
contains only `@opencode-ai/plugin@1.4.0` and `@opencode-ai/sdk@1.4.0` type packages with an empty
`plugins/` directory, and the only installed launchers are `sf1`, `sf1-dev` and `sf1-hub-ben`. The
v1 path is therefore preserved by construction and by static assertion, and cannot be
runtime-verified here; Phase 2 preserves it two ways at once (the untouched named export, plus a
`server:` key on the default export matching v1.4.0's own
`PluginModule = { id?, server: Plugin, tui?: never }` type), and the summary records that the v1
path is structurally preserved but not runtime-exercised. This is a recorded limitation, not a
dropped requirement.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch; `ROADMAP.md` was not consulted and is not
modified.

## Goals & Non-Goals

**Goals**:

- `.opencode/plugins/wezterm-hooks.js` loads cleanly under the OpenCode v2.2.0 loader sf1-dev
  runs, producing no `LoadError` / `SchemaError(Missing key ["default"])` line in the log.
- The TTS / amber-tab behavior is preserved inside sf1-dev: trailing-edge idle TTS with
  `TTS_TRAILING_DELAY` (default 1500 ms), busy-cancels-pending-TTS, and immediate TTS on a
  permission request or an elicitation form.
- The v1 factory-function export path is left intact for any plain OpenCode v1.x runtime.
- The stale `wezterm-clear-status.sh` reference is replaced by `wezterm-clear-task-number.sh`.

**Non-Goals**:

- Any task-number-display or clear-status substitute inside the v2 `setup` path. The owner's
  decision forbids it, and research established that v2 exposes no plugin-visible point carrying a
  slash command's literal name and arguments before execution.
- Suppressing project-plugin auto-discovery in `sf1-engine`'s config generator (the "if not wanted"
  branch of Requirement 1). The owner chose to port, so this branch is closed; it would also be an
  edit in a different repository.
- Fixing `.opencode/extensions.json`'s stale `.opencode/hooks/wezterm-clear-status.sh` inventory
  line. That file is a filename inventory with no hashes and no line counts (verified at plan
  time), is not derived from the plugin file, and nothing this plan edits moves a quantity it
  records — so it is not a coupled generated surface for this change.
- Redeploying the `.claude/**` tree. This dispatch's deploy-freshness note reports the deployed
  `core` extension as stale, which is pre-existing and unrelated: nothing in this plan edits
  `.claude/**` or the `agent-system/extensions/` source store.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Porting `event.status?.type` verbatim instead of `ev.data?.status?.type`, so the busy-cancels-TTS path silently never fires | M | H if unguarded | Phase 2 reads every payload field through `ev.data`; Phase 3's verification reads the diff specifically for any surviving non-`data` field access |
| Adding `export default` breaks a v1 loader that reads the default export as a `PluginModule` | M | L | The default export also carries `server: WeztermHooksPlugin`, which satisfies v1.4.0's `PluginModule` type; v2's schema ignores the excess key (`decodeUnknownEffect` default behavior) |
| A `spawn()` failure throws out of the `for await` loop and kills the whole plugin, where v1's `.nothrow()` isolated each call | M | M | Every spawn goes through one helper with `stdio: "ignore"`, an `"error"` listener, and a surrounding `try`/`catch`; the loop body itself is wrapped |
| The hook scripts no-op inside the sf1-dev server because `WEZTERM_PANE` or a needed binary is absent from the server env | L | L | Verified at plan time that `sf1-engine`'s `launchEnv()` spreads `...process.env` (so `WEZTERM_PANE` propagates) and that its `PATH` rewrite via `rgPath()` preserves the inherited `PATH`; the residual case is a non-WezTerm terminal, where the scripts already self-disable |
| The headless loader check in Phase 3 cannot be made to start (credentials, port, config dir) | L | M | Phase 3's headless check is bounded and explicitly best-effort; on failure the loader-level confirmation falls back to an owner-run `sf1-dev` launch recorded as a handoff item, and the static module-shape assertion still stands |
| Sibling task concurrency: another task in this same cycle is editing `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh`, the library whose output this plan's tier justifications quote | L | M | The selector output quoted below is stamped with the starting commit; if a re-run disagrees at implementation time, re-measure and trust the re-run, and treat an unexpected failure outside this plan's one file as possibly a sibling's in-flight edit per the dispatch's territory note |

### Measured Baselines (at starting commit 0762bfaf826f41afe6dc6b57bc20bf804ba8799e)

- `suite_selection_select ".opencode/plugins/wezterm-hooks.js"` (run once over this plan's entire
  `Files to modify` path set, which is that single path) returns exactly `__FULL_SWEEP__` — a
  sentinel-only output, so the honest claim is the sentinel claim: **no shell suite covers this
  file.** `unmapped_fallback_classify` on the same path returns
  `OWED  .opencode/plugins/wezterm-hooks.js  owed: no map row ... and no class row ...`.
- The path is a deploy-consumer-tree path outside `specs/**`, so the applicable gate subset is
  `--only-gate 4` (task-reference lint) and **not** `3,4`: doc-lint (gate 3) correctly SKIPs
  outside the source store, and naming it would make every selected gate SKIP.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .` was measured **PASS**
  (1 check, 0 failures) at the starting commit, so the phase criteria below may be phrased
  absolutely rather than baseline-relative.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Fix the Stale Hook-Script Reference and Restate the File's Contract [COMPLETED]

**Goal**: Land the one independent, pre-existing bug fix inside the target file, and rewrite the
file's header comment so it describes the dual-loader contract the next phase creates — before any
behavior is ported, so the fix is attributable on its own and survives even if Phase 2 is revised.

**Tasks**:
- [x] Re-read `.opencode/plugins/wezterm-hooks.js` immediately before editing (a sibling task may
      have touched the tree; this file is not in any sibling's declared scope, so a foreign
      modification here is a STOP-and-report condition, not something to merge past). *(completed:
      re-read before editing; `git status --porcelain` on the file was clean, no foreign edit)*
- [x] Replace the `wezterm-clear-status.sh` filename at the `command.execute.before` handler's
      second `$` call with `wezterm-clear-task-number.sh`. Confirm first, by `ls`, that
      `.opencode/hooks/wezterm-clear-task-number.sh` exists and `.opencode/hooks/wezterm-clear-status.sh`
      does not — if that is not what the directory shows, stop and report rather than editing.
      *(completed: confirmed by ls, then replaced)*
- [x] Rewrite the header block comment to state: the file has two export shapes, which loader
      consumes which, that the v2 shape deliberately omits the task-number / clear-status behavior
      and why (no v2 mechanism carries a slash command's literal name and arguments before
      execution), and that the task-number behavior remains available only through the v1 export
      path. Do not reference any task number in the comment — this file is outside `specs/**`.
      *(completed)*
- [x] Leave the v1 factory body otherwise byte-identical: no refactor, no reformatting.
      *(completed: only the header comment and the one filename string changed)*

**Timing**: 0.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh .opencode/plugins/wezterm-hooks.js`
classifies this phase's whole declared path set as OWED with no mapped suite (the selector's entire
output is the sentinel `__FULL_SWEEP__`, measured above), so the covering checks for a
comment-and-one-string-literal edit are that classified run plus
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .`.

**Files to modify**:
- `.opencode/plugins/wezterm-hooks.js` - stale hook filename corrected; header comment rewritten to
  describe the dual-loader contract

**Verification**:
- `grep -c 'wezterm-clear-status\.sh' .opencode/plugins/wezterm-hooks.js` returns 0, and
  `grep -c 'wezterm-clear-task-number\.sh'` returns 1.
- `node --check` is not applicable to an ESM module; instead
  `node --input-type=module -e "await import('/home/benjamin/.config/nvim/.opencode/plugins/wezterm-hooks.js')"`
  exits 0, proving the file still parses as ESM after the edit.
- `bash .claude/scripts/verify-touched.sh .opencode/plugins/wezterm-hooks.js` reports its own
  narrowed verdict with the path classified OWED (no suite), and
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .` reports PASS.

---

### Phase 2: Add the v2 `export default { id, setup }` Port [COMPLETED]

**Goal**: Make the same file load under the v2.2.0 loader and reproduce the TTS / amber-tab half of
today's behavior there, without disturbing the v1 export path and without introducing any
task-number substitute.

**Tasks**:
- [x] Add, below the existing named export, a module-level `setup(ctx)` implementation that:
      creates an `AbortController`; derives `hookDir` as
      `` `${ctx.location.project.directory}/.opencode/hooks` `` (falling back to
      `ctx.location.directory` when `project.directory` is absent); holds the same
      `pendingTtsTimer` / `TTS_TRAILING_DELAY_MS` state the v1 factory holds, read from
      `process.env.TTS_TRAILING_DELAY` with the same `1500` default and the same `parseInt(..., 10)`
      form. *(completed)*
- [x] Inside `setup`, start an async IIFE consuming
      `ctx.event.subscribe({ types: ["session.idle", "session.status", "permission.asked", "form.created"], signal: controller.signal })`
      with `for await`. Wrap the loop in `try`/`catch` so an abort or a transport error cannot
      reject unhandled. *(completed)*
- [x] Port the three behaviors, reading **every** payload field through the `data` envelope:
      `session.idle` clears any pending timer and starts a new trailing-edge timer that runs
      `tts-notify.sh` then `wezterm-notify.sh`; `session.status` cancels a pending timer when
      `ev.data?.status?.type !== "idle"`; `permission.asked` and `form.created` cancel any pending
      timer and run `tts-notify.sh` immediately. *(completed)*
- [x] Add one `runHook(script)` helper using `node:child_process`'s `spawn("bash", [script], { cwd, stdio: "ignore" })`,
      with an `"error"` listener and an enclosing `try`/`catch`, so a missing script or a failed
      spawn is swallowed exactly as v1's `.nothrow()` swallowed it and can never throw into the
      event loop. Import `child_process` at the top of the file (`import { spawn } from "node:child_process"`).
      *(completed)*
- [x] Return a cleanup function from `setup` that clears any pending timer and calls
      `controller.abort()`. *(completed)*
- [x] Add `export default { id: "wezterm-hooks", setup, server: WeztermHooksPlugin }`. The `server`
      key is deliberate: it satisfies v1.4.0's `PluginModule = { id?, server, tui? }` shape for any
      v1 loader that reads the default export, and v2's `Schema.decodeUnknownEffect` ignores it as
      an excess property. Do not add an `effect` key — its presence would select the wrong union
      branch. *(completed)*
- [x] Add **no** `command.execute.before` handler, no `ctx.command.*` use, and no
      `ctx.session.hook("prompt", ...)` use in the v2 path. The omission is the owner's decision and
      must be visible as an absence, with the header comment from Phase 1 explaining it. *(completed:
      confirmed by direct read of the `setup` function body)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: The edit changes the module's own export surface, whose only consumers are
two loaders living outside this repository and not buildable from it, so the dependent-side check is
a module-shape assertion against both loaders' recorded contracts, run together with
`bash .claude/scripts/verify-touched.sh .opencode/plugins/wezterm-hooks.js` (whose selector output
for this path set is the sentinel `__FULL_SWEEP__`, i.e. no shell suite covers the file) and
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .`.

**Scope Hypothesis**: This phase is hypothesized to touch exactly one file and to grow it from 89
lines to roughly 150-180, with the v1 factory body unchanged. The implementer confirms by running
`git diff --stat -- .opencode/plugins/wezterm-hooks.js` (expect one file changed) and
`git diff -- .opencode/plugins/wezterm-hooks.js` read through for any unintended hunk inside the v1
factory; a second file appearing in the diff, or a hunk inside the v1 `event:` handler, falsifies
the hypothesis and must be reported rather than absorbed.

**Files to modify**:
- `.opencode/plugins/wezterm-hooks.js` - adds the `node:child_process` import, a `setup(ctx)`
  implementation, one hook-spawn helper, and the dual-shaped default export

**Verification**:
- Module shape, asserted in one run and covering both loaders' contracts:
  `node --input-type=module -e "const m = await import('/home/benjamin/.config/nvim/.opencode/plugins/wezterm-hooks.js'); const d = m.default; if (typeof d?.id !== 'string') throw new Error('v2: default.id missing'); if (typeof d?.setup !== 'function') throw new Error('v2: default.setup not a function'); if ('effect' in d) throw new Error('v2: unexpected effect key'); if (typeof d?.server !== 'function') throw new Error('v1: default.server missing'); if (typeof m.WeztermHooksPlugin !== 'function') throw new Error('v1: named export lost'); console.log('shape OK', d.id)"`
  exits 0 and prints `shape OK wezterm-hooks`. These four predicates are exactly what
  `packages/core/src/plugin/module.ts`'s `Module` union and `@opencode-ai/plugin@1.4.0`'s
  `PluginModule`/`Plugin` types require.
- `grep -nE '\bev\.(status|sessionID|type)\b' .opencode/plugins/wezterm-hooks.js` returns nothing
  outside `ev.type` — i.e. no payload field is read off the envelope root instead of `ev.data`.
- `grep -cE 'command\.execute\.before|ctx\.command|session\.hook' .opencode/plugins/wezterm-hooks.js`
  returns 0 occurrences inside the `setup` body (the v1 factory's own
  `"command.execute.before"` key is expected to remain and is not a match for `ctx.command` or
  `session.hook`); confirm by reading the `setup` body, since this is the negative half of the
  owner's obligation.
- `grep -c 'TTS_TRAILING_DELAY' .opencode/plugins/wezterm-hooks.js` returns 2 (one per export path),
  and both use the `|| "1500"` default.
- `bash .claude/scripts/verify-touched.sh .opencode/plugins/wezterm-hooks.js` reports its narrowed
  verdict with the path classified OWED, and
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .` reports PASS.

---

### Phase 3: Loader-Level Confirmation and Honest Hand-Off of What Only the Owner Can See [COMPLETED]

**Goal**: Confirm against the real v2 loader — not a replicated predicate — that the file now loads,
and state precisely which of the task's done-when criteria an agent can and cannot discharge.

**Tasks**:
- [x] Record the pre-run tail position of the sf1-dev log:
      `wc -l < ~/.local/share/opencode/log/opencode-local.log` (and note the newest file in that
      directory, in case this run writes to a differently-named log). *(completed: 20408 lines
      pre-run; log file is `~/.local/share/opencode/log/opencode-local.log`, the only file in that
      directory)*
- [x] Attempt a bounded, headless v2 server start with this repository as the project directory, so
      the same auto-discovery path that currently fails is exercised. All four components were
      verified present at plan time:
      `cd /home/benjamin/.config/nvim && OPENCODE_CONFIG_DIR="$HOME/.sf1/opencode" OPENCODE_DISABLE_AUTOUPDATE=1 nohup ~/coretx-worktrees/sf1-opencode/tools/node_modules/.bin/bun --config=$HOME/coretx-worktrees/sf1-opencode/opencode/packages/cli/bunfig.toml run $HOME/coretx-worktrees/sf1-opencode/opencode/packages/cli/src/index.ts serve --hostname 127.0.0.1 --port 47731 > "$SCRATCH/serve.log" 2>&1 & pid=$!`
      then wait with `context/patterns/bounded-build-waiter.md`'s bounded `kill -0` idiom on the
      captured `pid` (cap the wait at 90 seconds), then terminate it with `kill "$pid"`. This is
      explicitly best-effort: a start failure for an unrelated reason (credentials, port, config
      dir) is recorded, not treated as a port defect. *(completed: attempted, failed immediately --
      see next item)*
- [x] Grep the new log region and the captured `serve.log` for the loader's own failure strings:
      `Plugin must export a default definition`, `Missing key \["default"\]`, `failed to load plugin`,
      and `wezterm-hooks`. The port is confirmed when `wezterm-hooks` appears in a `loading plugin`
      line (or in no line at all, if the server did not reach plugin loading) and none of the three
      failure strings appears in the new region. *(completed: 0 occurrences of any of the three
      failure strings in `serve.log`; the server process exited immediately with
      `error: preload not found "@opentui/solid/preload"` -- an unrelated bun/`@opentui` module
      resolution defect in the `sf1-opencode` worktree's CLI entrypoint, reproduced twice, before
      reaching plugin loading at all; the main log did not grow (still 20408 lines), confirming no
      new region was written)*
- [x] If the headless start cannot be reached in the bounded window, record that explicitly and fall
      back to the static module-shape assertion from Phase 2 as the only automated loader evidence.
      *(completed: recorded via issue-record.sh, class "verification environment unreachable";
      Phase 2's module-shape assertion re-run and confirmed still exits 0, `shape OK wezterm-hooks`)*
- [x] Apply any corrective edit the loader check reveals, re-running Phase 2's verification
      afterwards. *(completed: no corrective edit -- the headless-start failure is unrelated to
      wezterm-hooks.js; Phase 2's verification re-run and confirmed green with no changes)*
- [x] Record in the implementation summary, as an owner-run hand-off rather than a claim: a fresh
      interactive `sf1-dev` launch showing no "plugin failed" badge, `/plugins` listing no failed
      server plugin, and an idle turn audibly triggering TTS with an amber tab. These require an
      interactive WezTerm terminal with audio and cannot be observed by an agent. Record alongside
      them that the plain-OpenCode v1 path is structurally preserved but was not runtime-exercised,
      because no plain OpenCode runtime is installed on this machine. *(completed: recorded in the
      summary)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `.opencode/plugins/wezterm-hooks.js` - contingent corrective edits only, if the loader check
  reveals a shape or field-path defect; no edit is expected on the success path

**Verification**:
- No occurrence of `Plugin must export a default definition`, `Missing key ["default"]`, or
  `failed to load plugin` naming `wezterm-hooks` in the log region written during this phase's
  bounded headless run (or an explicit record that the headless run could not start, with the
  reason).
- Phase 2's module-shape assertion still exits 0 after any corrective edit.
- This phase's own in-dispatch obligation under `/orchestrate` is the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh .opencode/plugins/wezterm-hooks.js` (the path set's
  selector output is the sentinel `__FULL_SWEEP__`, so it is classified OWED and carried to the
  close) together with `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .`; the
  complete gate set is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`),
  not independently run here and not forgiven. Were this a standalone, non-orchestrated run with no
  such close, this phase would run `bash .claude/scripts/verify-deploy.sh` in full instead.
- The summary names the three owner-run criteria above as outstanding owner confirmation, with no
  language implying an agent observed them.

---

## Testing & Validation

- [x] The file parses as ESM and its default export satisfies the v2 `Module` union's `{id, setup}`
      branch (`typeof id === "string"`, `typeof setup === "function"`, no `effect` key).
      *(completed: module-shape assertion exits 0, prints `shape OK wezterm-hooks`)*
- [x] The v1 path survives twice over: the named export `WeztermHooksPlugin` is still a function, and
      `default.server` is the same function. *(completed: same assertion confirms both)*
- [x] Every v2 payload field is read through `ev.data`. *(completed: confirmed by grep and read --
      only `ev.type` is read off the envelope root, which is the documented exception)*
- [x] No `wezterm-clear-status.sh` reference remains anywhere in the file. *(completed: grep count 0)*
- [x] The v2 `setup` contains no command-invocation hook of any kind. *(completed: confirmed by
      direct read of the `setup` function body)*
- [x] `verify-deploy.sh --skip-slow --only-gate 4 .` passes (measured PASS at the starting commit,
      so a failure here is attributable to this change). *(completed: PASS, re-confirmed in all
      three phases)*
- [ ] Owner-run, recorded as outstanding rather than claimed: no "plugin failed" badge on a fresh
      `sf1-dev` launch, `/plugins` clean, idle turn triggers TTS and the amber tab. *(outstanding:
      requires an interactive WezTerm terminal with audio; cannot be observed by an agent. The
      automated headless loader check in Phase 3 could not be reached -- the sf1-opencode worktree's
      bun CLI entrypoint fails immediately with an unrelated `@opentui/solid/preload` resolution
      error, before reaching plugin loading -- so the module-shape assertion is the only automated
      loader evidence obtained.)*

## Artifacts & Outputs

- Modified: `.opencode/plugins/wezterm-hooks.js` (dual-shaped export; v2 TTS/amber-tab port; stale
  hook filename fixed).
- `specs/773_port_wezterm_hooks_plugin_to_opencode_v2/summaries/01_port-wezterm-hooks-opencode-v2-summary.md`,
  recording the three owner-run criteria as outstanding and the v1 path as structurally preserved
  but not runtime-exercised.

## Rollback/Contingency

The change is confined to one file with no companion surfaces and no generated artifact, so rollback
is a content restore, never a destructive tree operation. Restore the pre-change content
non-destructively with
`git show 0762bfaf826f41afe6dc6b57bc20bf804ba8799e:.opencode/plugins/wezterm-hooks.js > .opencode/plugins/wezterm-hooks.js`,
then re-run Phase 1's ESM-parse check. Do not use a pathspec `git checkout --`/`git restore` form or
`git-snapshot.sh` in its reverting default mode: sibling tasks are live on this same working tree
this cycle. If only the v2 half proves wrong, the narrower contingency is to delete the
`export default` block and leave Phase 1's filename fix in place — that intermediate state is
exactly today's behavior plus one genuine bug fix, and is a legitimate resting point.
