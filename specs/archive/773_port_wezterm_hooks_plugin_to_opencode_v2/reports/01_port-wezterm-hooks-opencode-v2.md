# Research Report: Task #773

**Task**: 773 - Port .opencode/plugins/wezterm-hooks.js to the OpenCode v2 plugin format so sf1-dev stops reporting a failed plugin.
**Started**: 2026-12-06T04:30:00Z
**Completed**: 2026-12-06T05:10:00Z
**Effort**: medium (small edit, but required tracing a monorepo's plugin-loader and event schema to confirm four event mappings)
**Dependencies**: None
**Sources/Inputs**: Codebase (`.opencode/plugins/wezterm-hooks.js`, `.opencode/hooks/`, `.opencode/extensions.json`), `~/.local/share/opencode/log/opencode-local.log`, `~/coretx-worktrees/sf1-opencode/opencode` (the OpenCode v2.2.0 monorepo sf1-dev actually runs), `~/Projects/Sapience/sf1-engine/sf1-v2/opencode-plugin/src/plugin.ts` (the reference v2 plugin), `~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts` (config generator), `~/.sf1/opencode/opencode.jsonc`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The root cause named in the task description is confirmed exactly against the real loader
  source (`packages/core/src/plugin/module.ts` in the OpenCode v2.2.0 checkout `sf1-dev` actually
  runs, `~/coretx-worktrees/sf1-opencode/opencode`): the `Module` runtime schema requires
  `default: { id, effect } | { id, setup }`, and `wezterm-hooks.js`'s named export
  `WeztermHooksPlugin` has no `default` key at all, producing exactly the logged
  `SchemaError(Missing key ["default"])`.
- Three of the four event mappings the task flagged as unconfirmed have clean, low-risk v2
  equivalents: `session.idle` and `session.status` are unchanged event-type strings (now consumed
  via `ctx.event.subscribe({types:[...]})` instead of a `event:` callback), `permission.asked` is
  an unchanged event-type string, and `question.asked` has been renamed to `form.created` (with
  `form.replied`/`form.cancelled` alongside it) — there is no `question.asked` type anywhere in
  the v2 schema.
- The fourth mapping does **not** have a clean equivalent: v2 has **no event, and no plugin hook,
  that fires with a slash command's name and arguments before it runs.** The `CommandDomain` a
  Promise plugin receives only exposes `list`/`transform` (to *add* new commands)/`reload`; the
  only command-related event in the whole v2 event manifest is `command.updated` (the command
  *registry* changed, not an *invocation*). The closest analogue, `ctx.session.hook("prompt", ...)`,
  fires on the *expanded* template text for a markdown-defined command (`/research 773` has
  already become the full `/research` command body by the time this hook runs) rather than the
  literal `/research 773` the user typed — it cannot reproduce today's `wezterm-task-number.sh`
  regex matching without further design work. This blocks a faithful, no-further-decisions port of
  the task-number-display / clear-status half of the plugin; the TTS/amber-tab half ports cleanly.
- A second, pre-existing and independent bug was found inside the very file this task edits: line
  85 of `wezterm-hooks.js` shells out to `.opencode/hooks/wezterm-clear-status.sh`, a filename that
  no longer exists on disk — it was renamed to `wezterm-clear-task-number.sh` (confirmed by the
  `// Replaces wezterm-clear-status.sh` comment inside `wezterm-preflight-status.sh`). This call
  has been silently failing (swallowed by `.nothrow()`) independent of the v2 export-shape bug,
  and should be fixed in the same edit regardless of which port path is chosen.
- Recommended approach: port to `export default { id: "wezterm-hooks", setup(ctx) }` per
  Requirement 2, using `ctx.event.subscribe({types:["session.idle","session.status","permission.asked"]})`
  for the TTS/amber-tab behavior (a clean 1:1 port) and Node's own `child_process` (not a `$`
  shell helper, which v2's Promise `Context` does not expose at all) to invoke the hook scripts.
  Decide the task-number/clear-status question with the owner before implementation, since no
  mechanical research finding resolves it — see Decisions and the User-Decision note below.

## Context & Scope

Researched: the exact v2 plugin-module schema sf1-dev's loader enforces; the v2 Promise-plugin
`Context` shape and its event/hook surface; a verified mapping for each of the four event names
the task description flagged as needing confirmation (`session.idle`, `permission.asked`,
`question.asked`, `command.execute.before`); what mechanism would let the owner suppress
project-plugin auto-discovery from `sf1-engine`'s own config generator if the TTS/amber-tab
feature is not wanted inside `sf1-dev`; and whether `.opencode/plugins/wezterm-hooks.js` or
`.opencode/hooks/*.sh` are themselves generated/mirrored files (they are not).

Out of scope: writing the ported plugin itself (this is a research dispatch); the separate
`sf1_dev_quiet_presentation_pass` task (visible in the same log excerpt, a distinct task) that
touches unrelated TUI/footer presentation code.

## Findings

### Codebase Patterns

- `.opencode/plugins/wezterm-hooks.js` (89 lines) exports only
  `export const WeztermHooksPlugin = async ({ $, directory }) => ({ event, "command.execute.before" })`.
  It uses the Bun-shell `$` helper (`.cwd(directory).quiet().nothrow()`) to invoke four scripts in
  `.opencode/hooks/`: `tts-notify.sh`, `wezterm-notify.sh`, `wezterm-task-number.sh`, and (at line
  85) `wezterm-clear-status.sh`.
- `.opencode/hooks/` on disk contains `wezterm-clear-task-number.sh`, **not**
  `wezterm-clear-status.sh`. `wezterm-preflight-status.sh` line 7 states
  `# Replaces wezterm-clear-status.sh in UserPromptSubmit hooks.`, and `.opencode/settings.json`
  (the Claude-Code-hook config, a separate subsystem from the OpenCode plugin) already calls
  `wezterm-clear-task-number.sh`. The OpenCode plugin's own reference at line 85 was never
  updated to match — an independent, pre-existing bug inside the exact file this task edits.
  `.opencode/extensions.json` (a deploy-manifest inventory, unrelated to plugin loading) lists
  both filenames, which is a separate, cosmetic staleness in that inventory and not something
  this task needs to fix.
- `wezterm-task-number.sh` does its own regex parsing of a `{"prompt": "..."}` JSON blob on
  stdin, matching patterns such as `^[[:space:]]*/?(research|plan|implement|revise|spawn)[[:space:]]+([0-9][0-9,' '-]*)`.
  It already tolerates an optional leading `/`, so whatever text reaches it must look like the
  literal user-typed command line (`/research 773`), not an expanded template body.
- `~/.sf1/opencode/opencode.jsonc` (generated by `sf1 install`, rewritten on every install) lists
  exactly one plugin, `sapience.sf1` (pointing at `~/Projects/Sapience/sf1-engine/sf1-v2/opencode-plugin`).
  `~/.config/opencode` (plain OpenCode, confirmed `@opencode-ai/plugin@1.4.0`) has no plugin entry
  either. Neither config file names `wezterm-hooks.js`.

### External Resources (verified against the actual v2 monorepo and reference plugin, not docs)

**Where sf1-dev's "v2" actually lives.** `sf1-dev` (`~/.dotfiles/packages/sf1-dev.nix`) execs
`~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1`, which runs its TypeScript against the OpenCode
build at `SF1_OPENCODE_ROOT` (default `~/coretx-worktrees/sf1-opencode/opencode`,
`"version": "2.2.0"` in its own `package.json`). This is a third, distinct OpenCode install from
both `~/.config/opencode` (`@opencode-ai/plugin@1.4.0`) and the harness-local
`~/.config/.opencode` (`@opencode-ai/plugin@1.1.11`) — neither of those two packages' own
`Plugin = (input) => Promise<Hooks>` factory-function type is what sf1-dev's loader enforces.
The authoritative schema is the one inside the v2.2.0 checkout itself, read directly:

- **Loader and schema** (`packages/core/src/plugin/module.ts`, lines 82-95, 176-194): a module's
  decoded `default` must satisfy
  `Schema.Struct({ default: Schema.Union([{id, effect}, {id, setup}]) })`; the `effect` branch is
  distinguished by `typeof input === "function"` on the `effect` key, the `setup` branch likewise
  on `setup`. A `setup`-shaped default is adapted into the Effect runtime via `PluginPromise.fromPromise`
  (`packages/core/src/plugin/promise.ts` → `packages/plugin/src/promise/adapter.ts`), so a Promise
  plugin runs unchanged inside the same Effect-based plugin host the `sapience.sf1` plugin uses.
- **Exact logged error reproduced**: `packages/core/src/plugin/module.ts` line 184-192 raises
  `LoadError({ message: "Plugin must export a default definition with an id and an effect or
  setup function.", cause })` whenever `Schema.decodeUnknownEffect(Module)` fails — this is
  character-for-character the `SchemaError(Missing key ["default"])` cause logged at
  `~/.local/share/opencode/log/opencode-local.log` lines 12147/13109/14535/15949 (refs
  `err_7ac04a84`, `err_3f713a25`, `err_7536f82f`, `err_dadc8783`), confirming the task's root
  cause claim precisely.
- **Auto-discovery mechanism** (`packages/core/src/plugin/source-directory.ts` +
  `packages/core/src/config/plugin/source.ts`): every config-root directory is scanned for a
  `plugin/` or `plugins/` child directory; any `.js`/`.ts` file or subdirectory found there
  becomes an `{type:"add", target}` operation automatically, independent of anything in
  `opencode.jsonc`'s `plugins` array. This is exactly why `.opencode/plugins/wezterm-hooks.js`
  loads at all when sf1-dev's working directory is this repo, confirming the task description's
  claim verbatim.
- **v2 Promise-plugin shape** (`packages/plugin/src/promise/plugin.ts`):
  `export interface Plugin { readonly id: string; readonly setup: (context: Context) =>
  Promise<Cleanup|void> | Cleanup | void }`. This matches the reference file named in the task,
  `~/Projects/Sapience/sf1-engine/sf1-v2/opencode-plugin/src/plugin.ts` line 1753:
  `const plugin = { id: "sapience.sf1", async setup(ctx) {...} }; export default plugin`
  (comment there: `/** OpenCode V2 Promise plugin (structurally Plugin.define({ id, setup })). */`).
- **No `$` shell helper in v2's Promise `Context`.** The full `Context` interface
  (`packages/plugin/src/promise/plugin.ts` lines 25-58) exposes `app, location, options, agent,
  aisdk, command, credential, event, experimental, integration, mcp, model, generate, permission,
  plugin, provider, reference, rpc, session, shell, skill, storage, tool, vcs, websearch, worktree`
  — no `$`/shell-execute convenience at all. `shell` here (`ShellDomain`) is a *hook into shell
  command creation* (`"create.before"`, carrying `{command, cwd, timeout, shell, env}`), not a way
  to run a command. The sf1 reference plugin itself confirms the sanctioned replacement: it
  imports `spawnSync` from Node's `node:child_process` directly (`plugin.ts` line 9) rather than
  using any plugin-provided shell helper. A ported `wezterm-hooks.js` must do the same (e.g.
  `child_process.spawn("bash", [script], { cwd: directory, stdio: "ignore" })`, wrapped so a
  spawn failure cannot throw out of the event handler — the v1 code's `.nothrow()` equivalent).
- **Event-type mapping, confirmed per name** (all read from
  `~/coretx-worktrees/sf1-opencode/opencode/packages/schema/src/*.ts`, the live schema sf1-dev's
  server validates against):

  | v1 name used today | v2 status | Evidence |
  |---|---|---|
  | `session.idle` | **Unchanged type string**, consumable via `ctx.event.subscribe({types:["session.idle"]})`. Marked `// deprecated` in favor of `session.status` with `status.type === "idle"`, but still defined and still fires. | `packages/schema/src/session-status-event.ts` lines 46-51 |
  | `session.status` (busy/idle, already used by the current plugin to cancel a pending TTS timer) | **Unchanged type string.** `status: {type: "idle"\|"retry"\|"busy", ...}` | same file, lines 9-43 |
  | `permission.asked` | **Unchanged type string.** `Request` payload fields are a superset of v1's (adds `save`, `source`, `message`). | `packages/schema/src/permission.ts` lines 25-47 |
  | `question.asked` | **Renamed.** No `question.asked`/`question.ask` type exists anywhere in the v2 schema (grep across `packages/schema/src` and `packages/protocol/src` returns nothing). The elicitation-dialog concept is now `form.created` (with `form.replied`/`form.cancelled`). | `packages/schema/src/form.ts` lines 172-176 |
  | `command.execute.before` | **No equivalent.** The only command-related event in the entire v2 `ServerDefinitions`/`Definitions` manifest is `command.updated` (`packages/schema/src/command.ts`) — fired when the command *registry* changes, never on an *invocation*. The `CommandDomain` a Promise plugin receives (`packages/plugin/src/promise/command.ts`) exposes only `list`, `transform` (to register *new* commands via `editor.add`), and `reload` — no hook for an *existing* command's execution. | `packages/schema/src/command.ts`; `packages/plugin/src/promise/command.ts`; `packages/plugin/src/promise/session.ts` (`SessionHooks` enumerates `prompt, context, compaction, generate, title, model.request, http.request, http.response, experimental.ws.*, retry` — no `command`) |

  The `event.subscribe` async-iterable itself is confirmed directly in the `sapience.sf1`
  reference plugin (`plugin.ts`, tail of the file): `for await (const ev of
  ctx.event.subscribe({ types })) { ... }`, exactly the pattern the ported `wezterm-hooks.js`
  should use in place of the removed `event:` callback.

- **Why `command.execute.before` has no faithful replacement — traced to the actual client/server
  boundary, not inferred.** A markdown-defined slash command (`.opencode/commands/research.md`,
  etc.) is registered server-side through the *same* `ctx.command.transform` mechanism a plugin
  would use (`packages/core/src/config/plugin/command.ts`). Its registered `execute()` receives
  `input.prompt.text` as only the **arguments** portion (`SessionCommand.execute`,
  `packages/core/src/session/command.ts`, calls `commands.execute({name: input.command, invocation:
  {prompt: {text: input.text}, ...}})` with `command` and `text` already split by the caller), then
  expands `$ARGUMENTS`/`$1`/etc. against the command's own template
  (`evaluateTemplate()` in `packages/core/src/config/plugin/command.ts`), and only *then* calls
  `ctx.session.prompt({...text})` — which is what finally fires the `session.hook("prompt")` a
  Promise plugin can observe (`SessionPrompt.prepare`, `packages/core/src/session/prompt.ts`, line
  42: `hooks.trigger("session", "prompt", {...})`). By the time that hook fires, the literal
  `/research 773` is gone; `prompt.text` is the fully expanded command body. There is no
  plugin-visible point between "`/research 773` arrives at the server as `{command:"research",
  text:"773"}`" and "the expanded prompt is about to reach the model" — the `prompt` hook is the
  *only* observable point, and it is strictly after template expansion for a markdown command.
  Session-hook("prompt") would still correctly observe *ordinary free-text* follow-ups verbatim
  (Tier 3 of today's logic, a no-op), since those never go through command expansion at all — only
  the Tier 1/Tier 2 (task-number set / non-task-command clear) behavior is affected.
- **Config-level suppression mechanism, for Requirement 1's "if not wanted" path.**
  `ConfigPluginSource.scan()` (`packages/core/src/config/plugin/source.ts`, lines 113-120, 158)
  applies any explicit `"plugins"` config entries *after* auto-discovery, specifically so an
  explicit entry can remove an auto-discovered one: a string entry prefixed with `-` (e.g.
  `"-/home/benjamin/.config/nvim/.opencode/plugins/wezterm-hooks.js"`) is parsed as a `{type:
  "remove", target}` operation (`parse()`, same file, lines 113-120) and cancels the
  auto-discovered add. `sf1-engine`'s own config generator
  (`~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts` line ~317, which already builds the
  `plugins: [{package: b.pluginDir, options: {...}}]` array written into
  `~/.sf1/opencode/opencode.jsonc`) is the natural place to add such a `"-<absolute-path>"` entry
  if the owner decides against porting — this is the literal mechanism the task description
  gestures at ("stop sf1-dev loading project plugins through its config generator in sf1-engine"),
  now backed by the exact schema field and code path rather than left as a vague pointer.

### Generated/Derived Companion Surfaces

None identified. `.opencode/plugins/wezterm-hooks.js` and `.opencode/hooks/*.sh` are
hand-authored, not mirrored from `.claude/` (checked `.claude-extensions.json`'s
`installed_files` inventories and `.claude/scripts/export-to-markdown.sh`/`sync-core-commands.sh`
— neither names this plugin or hooks directory) and not regenerated by any build step in either
this repo or the `sf1-engine` checkout. `.opencode/extensions.json`'s inventory entry for
`wezterm-clear-status.sh` is stale (the file it names no longer exists), but that inventory file
is a separate deploy-manifest listing, not a generator this task's edits would need to re-run.

## Recommendations

1. Port to `export default { id: "wezterm-hooks", setup(ctx) { ...; return cleanup } }` per
   Requirement 2. Replace the removed `event:` callback with
   `for await (const ev of ctx.event.subscribe({ types: ["session.idle", "session.status",
   "permission.asked"] })) { ... }` inside an async IIFE started from `setup`, matching the
   `sapience.sf1` reference plugin's own pattern; return a `cleanup` function that flips a `stop`
   flag the loop checks, since v2 Promise plugins receive no separate unload/dispose callback
   argument beyond the one returned from `setup` itself.
2. Replace every `$\`bash ${hookDir}/...\`.cwd(directory).quiet().nothrow()` call with Node's
   `node:child_process` (e.g. `spawn(script, { cwd: directory, stdio: "ignore" })`, with an
   `"error"` listener so a spawn failure cannot throw inside the event loop) — there is no `$`
   helper available in v2's Promise `Context` to replace it with.
3. Fix the independent `wezterm-clear-status.sh` → `wezterm-clear-task-number.sh` filename bug at
   the same time, regardless of which path Requirement 1 resolves to — it is inside the exact file
   being edited and is currently a silent no-op.
4. For `question.asked`, rename to `form.created` when/if that behavior is ported — no other
   change needed to the TTS-firing logic itself (fire immediately, cancel any pending idle timer).
5. For the task-number/clear-status behavior (today's `command.execute.before` handler), do not
   assume a drop-in v2 replacement exists — none of v2's event manifest or any Promise-plugin hook
   carries a slash command's literal name+arguments before execution (see Findings above for the
   full trace). Two honest options for the owner, neither of them "guessed": (a) drop the
   task-number/clear-status feature from the sf1-dev port specifically (keep it working under
   plain OpenCode v1.4.0, where the current file still loads, per Requirement 3's keep-or-record
   choice already in the task description), or (b) accept a materially different implementation —
   observing `ctx.session.hook("prompt", ...)` and pattern-matching against the free-text case
   only (Tier 3 stays correct automatically; Tiers 1/2 would need either a new mechanism this
   research did not find or acceptance that they simply will not fire inside sf1-dev). This
   research does not pick between (a) and (b); it is the exact ambiguity Requirement 1 already
   asks the owner to resolve, now sharpened by a confirmed "no mechanical equivalent exists" fact
   rather than an open question.
6. If the owner's answer to Requirement 1 is "not wanted," implement the suppression via a
   `"-<absolute path to .opencode/plugins/wezterm-hooks.js>"` entry added to the `plugins:` array
   `sf1-engine`'s `bin/sf1.ts` config generator builds (see Findings' "Config-level suppression
   mechanism") rather than hand-editing the generated `~/.sf1/opencode/opencode.jsonc`, which `sf1
   install` overwrites — this directly matches Requirement 1's own phrasing and is now backed by
   the exact code path (`ConfigPluginSource.scan()`'s remove-operation parsing) rather than a
   guess. Note this edit target is outside this repository (`~/Projects/Sapience/sf1-engine`);
   whichever task implements it should be sited in that repository per
   `source-store-deploy-boundary.md`'s task-siting rule if that rule's source-store resolution
   applies there (it is a different project, not this nvim repo's `.claude/` source store, so that
   rule's specific resolution mechanism does not apply — flagging only so a future implementer
   does not conflate the two).

## Decisions

- Confirmed the loader, schema, and all four event-name mappings against the actual OpenCode
  v2.2.0 source sf1-dev runs (`~/coretx-worktrees/sf1-opencode/opencode`), not the two other,
  differently-versioned `@opencode-ai/plugin` packages present on this machine
  (`~/.config/opencode`'s 1.4.0 and the harness-local `~/.config/.opencode`'s 1.1.11) — those two
  still use the older factory-function `Plugin = (input) => Promise<Hooks>` shape and were not
  used as the basis for any finding above.
- Did not attempt to design or prototype the task-number/clear-status port itself; Requirement 1
  already calls for an owner decision, and this research found that decision cannot be shortcut by
  a previously-unknown v2 mechanism — there isn't one.

## Risks & Mitigations

- **Risk**: assuming `ctx.session.hook("prompt", ...)` is a drop-in replacement for
  `command.execute.before` and shipping a port that silently never fires the task-number display
  for slash commands (only for plain free text, which was never the hard case). **Mitigation**:
  Recommendation 5's explicit (a)/(b) framing; do not implement either silently.
- **Risk**: reusing the v1 `.nothrow()` semantics incorrectly, letting a failed `spawn()` call
  throw synchronously inside the `event.subscribe` loop and kill the whole plugin (unlike a single
  v1 hook invocation failing in isolation). **Mitigation**: wrap each spawn in a try/catch and/or
  an `"error"` event listener per Recommendation 2.
- **Risk**: porting against `~/.config/opencode` or `~/.config/.opencode`'s older
  `@opencode-ai/plugin` typings (both still installed on this machine) instead of the v2.2.0
  checkout sf1-dev actually runs, producing a plugin that type-checks against the wrong contract.
  **Mitigation**: this report's every schema/event claim is sourced from
  `~/coretx-worktrees/sf1-opencode/opencode`, not from either `@opencode-ai/plugin` npm package;
  an implementer should keep using that checkout as the reference, not the npm packages.

## Context Extension Recommendations

- **Topic**: sf1-dev's actual OpenCode version and plugin contract.
- **Gap**: Nothing in `.claude/context/` currently records that `sf1-dev` runs a *third*,
  separately-versioned OpenCode checkout (`~/coretx-worktrees/sf1-opencode/opencode`, v2.2.0)
  distinct from both `~/.config/opencode` (v1.4.0) and the harness-local `~/.config/.opencode`
  (v1.1.11), or that only the v2.2.0 checkout's own source is authoritative for sf1-dev's plugin
  loader/schema/event manifest.
- **Recommendation**: if sf1-dev-adjacent work recurs, consider a short note in
  `~/.dotfiles/docs/sf1-dev-memory.md` (which already documents sf1-dev's Python/memory
  configuration) naming the three OpenCode installs and which one sf1-dev's loader actually
  enforces, to save a future task from re-deriving this from the log and the checkout.

## Appendix

- Search queries / commands used: direct `Read`/`grep`/`find` over
  `.opencode/plugins/wezterm-hooks.js`, `.opencode/hooks/`, `.opencode/extensions.json`,
  `.opencode/settings.json`; `~/.local/share/opencode/log/opencode-local.log` (grepped for the
  four `err_*` refs); `~/.sf1/opencode/opencode.jsonc`; package.json version checks under
  `~/.config/opencode`, `~/.config/.opencode`, `~/coretx-worktrees/sf1-opencode/opencode`; full
  reads of `packages/core/src/plugin/module.ts`, `packages/plugin/src/promise/{plugin,adapter,
  session,permission,shell,command,event}.ts`, `packages/schema/src/{session-status-event,
  permission,form,command,event-manifest}.ts`, `packages/core/src/config/plugin/{source,
  command}.ts`, `packages/core/src/plugin/source-directory.ts`, `packages/core/src/session/
  {prompt,command}.ts`, `packages/core/src/command.ts`; `~/Projects/Sapience/sf1-engine/sf1-v2/
  opencode-plugin/src/plugin.ts` (reference plugin, id/setup shape and `event.subscribe` usage);
  `~/Projects/Sapience/sf1-engine/sf1-v2/bin/sf1.ts` (config generator, plugins array).
- No web search was used; everything above is sourced from the actual checked-out source the
  running system uses, which is authoritative and more current than any training-data knowledge
  of OpenCode's plugin API.
