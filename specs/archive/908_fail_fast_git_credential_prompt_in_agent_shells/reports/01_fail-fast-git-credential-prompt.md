# Research Report: Task #908

**Task**: 908 - Fail fast git credential prompt in agent shells
**Started**: 2026-12-22T04:43:00Z
**Completed**: 2026-12-22T05:10:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/root-files/settings.json`, `agent-system/extensions/core/merge-sources/settings-hooks.json`, `agent-system/extensions/core/manifest.json`, `lua/neotex/plugins/ai/shared/extensions/loader.lua`, `lua/neotex/plugins/ai/shared/extensions/merge.lua`, `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md`
- Git source (`git/git` master): `prompt.c`
- Anthropic docs: `code.claude.com/docs/en/env-vars`, `code.claude.com/docs/en/settings-reference`
- Local environment probe (`man git`, `env`, `ssh-add -l`, `~/.ssh/config`)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- Both verification claims in the task description are now confirmed true by direct evidence, not assumption: a set-but-empty `GIT_ASKPASS` short-circuits git's own `SSH_ASKPASS` fallback (verified against git's actual `prompt.c` source), and Claude Code's settings `env` block reliably passes an empty-string value through to Bash subprocesses unmodified.
- **The task's literal edit target is a dead end for every already-deployed repository.** `root-files/settings.json` is install-once (`loader.lua`'s `INSTALL_ONCE_ROOT_FILES`): it is copied only when no project copy exists yet and is never overwritten on resync/reload. Editing it protects only a repository that has not yet received its first `.claude/` deploy — it has zero effect on this repository, on the lean-agents repository where the incident actually happened, or on any of the ~11 other already-deployed repositories found on this machine.
- **The mechanically correct edit target is `agent-system/extensions/core/merge-sources/settings-hooks.json`** (despite its name), the one file already registered as `core`'s `merge_targets.settings.source` in `manifest.json`, targeting `.claude/settings.json`. `merge.lua`'s `deep_merge` recurses into nested objects and, for scalar leaves, **adds only if absent — never overwrites** an existing value. Adding a top-level `"env": {"GIT_TERMINAL_PROMPT": "0", "GIT_ASKPASS": ""}` block to that file propagates the two variables into every already-deployed repository's `.claude/settings.json` on its next resync/reload, without disturbing any repo-specific env customization, and with no manifest.json change needed (the `merge_targets.settings` slot is singular — only one source file can be registered per extension for that target).
- No sanctioned agent flow (including the authorized `/please`-gated push path) was found to depend on an interactive git or ssh prompt; this repository's own origin remote is SSH with the needed key already loaded in `ssh-agent`, so the fix carries no identified regression risk for this repo.
- The open question on ssh-transport remotes (verification item 2) has a recommended answer: add `GIT_SSH_COMMAND` with `-oBatchMode=yes` alongside the two git-askpass variables, on the same fail-fast rationale — this machine's live environment currently has `SSH_ASKPASS` pointed at the same seahorse GUI dialog named in the incident, confirming the same hazard class exists for ssh transport today, not merely hypothetically.

## Context & Scope

Researched: (1) whether git's documented askpass/terminal-prompt variables behave as the task
description assumes; (2) whether Claude Code's settings `env` mechanism can carry an empty-string
value through to Bash subprocesses; (3) where a settings.json env-block edit actually lands given
this repository's own deploy architecture, since the task's stated goal is "every agent Bash call
in every deployed repository inherits them" (plural, present tense — i.e. including the already
multiply-deployed fleet, not just new repos going forward); (4) whether an analogous SSH-transport
guard is warranted; (5) whether any sanctioned flow depends on an interactive prompt; (6) where the
lean extension's build-hang guidance should receive the diagnostic line the description asks for.

No code was written; this is a research-only pass per the dispatch's `phase: research`.

## Findings

### Codebase Patterns

**Deploy architecture for `root-files/settings.json` (the literal edit target named in the task
description) is install-once, not propagating.**
`lua/neotex/plugins/ai/shared/extensions/loader.lua:126-144` defines
`INSTALL_ONCE_ROOT_FILES = { ["settings.json"] = true, ["settings.local.json"] = true }`, with the
rationale documented inline: "copied only when no project copy exists yet, never overwritten on
subsequent loads/reloads... a hand-edited project settings file must survive every future
'Load Core' / extension reload." The `root-files/settings.json` file's own top-of-file `_comment`
states this explicitly and instructs: "Add NEW hook registrations to
`core/merge-sources/settings-hooks.json` instead, where they propagate on every resync." This
repository's own `.claude/settings.json` was confirmed to already exist (checked via
`cat .claude/settings.json`), so it is permanently excluded from ever receiving a future edit to
`root-files/settings.json` short of a full manual delete-and-redeploy, which is not an action this
task should require of every one of the ~12 already-deployed repositories found on this machine
(`find ~ -maxdepth 3 -name .claude-extensions.json` lists `.dotfiles`, `nvim` itself,
`theorem_proving_in_lean4`, `Sapience`, `SPSDemo`, `BimodalHarness`, `ModelChecker`, `abood`,
`PersonalWebsite`, `cslib`, `Open-Memory-Protocol`, `BimodalLogic`).

**A governed-key reconciliation mechanism exists (`AUTHORITATIVE_ROOT_FILE_KEYS`,
`loader.lua:148-183`) but does not help here.** It re-asserts specific *top-level scalar* keys from
the source template into an existing install-once target on every load — but today only
`settings.local.json` has any entries (`outputStyle`, `model`, `enableAllProjectMcpServers`), and
the mechanism operates via `target[key] = source[key]` at single-level granularity
(`loader.lua:260-280`). Registering `"env"` as a governed key for `settings.json` would not
selectively add the two new variables — it would **wholesale-replace the entire deployed `env`
object** with the source template's `env` object on every load, silently discarding any
repo-specific env customization not present in the template (e.g. a different
`SLASH_COMMAND_TOOL_CHAR_BUDGET` override). This path was considered and rejected; see
Recommendations.

**The correct propagation mechanism is already in production use for exactly this target.**
`agent-system/extensions/core/manifest.json`'s `merge_targets.settings` entry
(`"source": "merge-sources/settings-hooks.json", "target": ".claude/settings.json"`) is the single
registered settings-merge source for the `core` extension; `merge_targets.settings` is accessed as
a fixed singular key in `init.lua` (confirmed at `init.lua:128-132`, `191-195`, `275-279`), so a
second source file cannot be registered alongside it for the same target — the one existing file
is the only place to add new settings content that must reach already-deployed repos.
`lua/neotex/plugins/ai/shared/extensions/merge.lua`'s `deep_merge` (lines 376-449) recurses into
nested object keys and, at a scalar leaf, only sets the value `if target[key] == nil` — i.e. it
adds a key additively and never overwrites an existing one. `M.write_json` (lines 81-93) encodes
via `vim.json.encode` then pretty-prints via `jq .`, both of which preserve an empty-string JSON
value (`""`) without alteration. The `merge_targets.settings` comment in `manifest.json` (line 22
area) already documents this exact deep-merge-into-`.claude/settings.json` behavior for the
`hooks` key, including a known caveat that is NOT a concern for this task: deep_merge does not
self-heal a drifted value once propagated, but that only matters for renaming/removing an already
-propagated key, not for adding a brand-new one.

**Git's own askpass resolution order, verified against source (not assumed):** `prompt.c`'s
`git_prompt()` (fetched from `git/git` master) resolves the askpass program as:
```c
askpass = getenv("GIT_ASKPASS");
if (!askpass) askpass = repo_config_values(the_repository)->askpass_program;
if (!askpass) askpass = getenv("SSH_ASKPASS");
if (askpass && *askpass) r = do_askpass(askpass, prompt);
```
The `GIT_ASKPASS` lookup tests only for a NULL pointer (`if (!askpass)`); `getenv()` returns a
non-NULL pointer to an empty string for `GIT_ASKPASS=""`, which satisfies that test and
**short-circuits both `core.askpass` and the `SSH_ASKPASS` fallback** — they are never consulted.
The subsequent `if (askpass && *askpass)` guard then evaluates false (empty string), so no askpass
program runs at all; control falls through to `git_terminal_prompt()`, which `GIT_TERMINAL_PROMPT=0`
disables, producing git's own immediate `fatal: could not read Username...` error. This exactly
matches the task description's claim and the desired fail-fast outcome — **a set-but-empty
`GIT_ASKPASS` is sufficient on its own**; the task description's fallback suggestion (a no-op
program like `true`) is not required by this evidence, though it remains a reasonable
belt-and-suspenders alternative if a future git version's checks ever tighten.

**Claude Code settings `env` empty-string pass-through, verified against official docs.** The
env-vars reference documents the precedence pattern for exactly this shape: `"env": {"CLAUDE_CODE_USE_VERTEX": ""}` to "override a variable you can't unset... Claude Code treats the
empty value as unset **for provider selection**. Subprocesses still inherit the empty value." The
"for provider selection" qualifier is specific to Anthropic's own on/off-style variables
(`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`,
`CLAUDE_CODE_TMUX_TRUECOLOR`); it does not generalize to an arbitrary user-defined variable like
`GIT_ASKPASS`, which the docs describe only via the general rule: "Claude Code copies these values
into its environment as written. No shell processes them" and "subprocesses still inherit the
empty value." Combined with the local `merge.lua` JSON round-trip evidence above, this confirms
the empty-string value survives end-to-end: JSON fragment -> deployed `.claude/settings.json` ->
Claude Code process env -> Bash tool subprocess env -> git's `getenv("GIT_ASKPASS")`.

**No sanctioned flow depends on an interactive git/ssh prompt.** `grep` across
`agent-system/extensions/git/` and `agent-system/extensions/core/hooks/guard-git-push.sh` for
askpass/credential/interactive-prompt references found nothing suggesting the authorized
`/please`-gated push path, or any other sanctioned git operation, relies on a human answering a
graphical or terminal prompt. This repository's own `git remote -v` shows an SSH origin
(`git@github.com:benbrastmckie/nvim.git`); `ssh-add -l` shows the needed ED25519 key already
loaded in the running `ssh-agent`, so SSH authentication for push/fetch does not need to prompt at
all under normal operation — `GIT_SSH_COMMAND`'s `-oBatchMode=yes` (see Recommendations) would only
ever be exercised in the already-broken case (key absent from agent, or an unknown host key),
where failing fast is strictly better than hanging.

**The hazard for SSH transport is live on this machine today, not hypothetical.** `env | grep -i
ssh` shows `SSH_ASKPASS=/nix/store/.../seahorse-47.0.1/libexec/seahorse/ssh-askpass` currently set
— the exact GUI dialog program named in the motivating incident — and no `~/.ssh/config`
`BatchMode` setting exists. Nothing currently prevents an ssh-transport git operation (clone/fetch/
push over `ssh://` or `git@host:` syntax) from hanging behind the same class of graphical dialog if
the agent (key) were ever unavailable or an unknown host key were encountered, e.g. a newly added
private dependency hosted on a host not yet in `known_hosts`.

**Lean build-hang guidance insertion point identified.** The file named in the task description's
requested diagnostic addition is
`agent-system/extensions/lean/context/project/lean4/operations/long-builds.md` (source-store path;
the deployed copy is `.claude/context/project/lean4/operations/long-builds.md`, not the edit
target per `source-store-deploy-boundary.md`). Its existing "## Passive progress checks" section
(lines ~137-152) already documents a set of sanctioned, non-`pgrep -f` checks keyed off a PID
obtained from the guard's own `holder_pid` field — "Live `lean` PID's command line" via
`/proc/<PID>/cmdline`, "Accumulated CPU time," and "`VmRSS` trend." This section explicitly warns
against inventing new process-scan patterns ad hoc ("never... inventing a process scan to fill the
gap"), so the new diagnostic line belongs here as one more sanctioned bullet: a `git ... fetch`
(or `ssh`, `git-remote-https`) process found as a **descendant** of the holder PID (e.g. via
`pstree -p <PID>` or walking `/proc/*/stat`'s parent-PID field) while CPU time is flat at zero is a
credential-prompt wait, not a workspace lock — to be checked before escalating to the lock-specific
diagnosis the rest of the file covers. This file is outside task 552's declared territory (verified
against this dispatch's Territory block, which names a different, disjoint file list for 552),
so no cross-task collision exists.

### External Resources

- git `prompt.c` (`git/git` master, fetched directly): confirms the exact askpass resolution
  order and the NULL-vs-empty-string distinction (see Findings above for the quoted function).
- Claude Code docs (`code.claude.com/docs/en/env-vars`): confirms settings-file `env` empty-string
  semantics and subprocess inheritance; the settings-reference page's own `env` key description
  was not fully retrievable in this pass (partial page read), but the env-vars page's precedence
  section fully covers the point needed.
- `man git` (installed git 2.54.0, local): confirms `GIT_ASKPASS` and `GIT_TERMINAL_PROMPT`
  semantics at the documentation level, consistent with the source-level finding above.

### Generated/Derived Companion Surfaces

- **Every deployed repository's `.claude/settings.json`** is a derived/generated surface relative
  to two distinct source-store generators with opposite propagation semantics, both of which this
  task touches:
  - `agent-system/extensions/core/root-files/settings.json` — install-once (`loader.lua`'s
    `INSTALL_ONCE_ROOT_FILES`). Editing this file only affects a repository that has never
    received a `.claude/` deploy before. **It has no effect on any of the ~12 already-deployed
    repositories found on this machine**, including this one.
  - `agent-system/extensions/core/merge-sources/settings-hooks.json` — additively deep-merged into
    every deployed `.claude/settings.json` on each resync/reload (`manifest.json`'s
    `merge_targets.settings`, `merge.lua`'s `deep_merge`). This is the file that actually reaches
    the existing fleet, and the file this task's edit should target for the fix to have the effect
    the task description asks for ("every agent Bash call in every deployed repository inherits
    them").
  - No column or region of either file is hand-authored-and-preserved across regeneration in a
    way that would survive a naive wholesale edit here: `settings-hooks.json` is a pure
    merge-fragment (every key in it is meant to propagate); `root-files/settings.json`'s entire
    content is the install-once "hand-editable, never touched again" region by design, so an edit
    there is not technically unsafe, it is simply inert for every repo that already has a copy.
- `AUTHORITATIVE_ROOT_FILE_KEYS` (`loader.lua`) is a third, narrower generator for install-once
  root files, operating at single top-level-key granularity (never nested). It was considered and
  is not the right vehicle here (see Findings above) because it would wholesale-replace the
  deployed `env` object rather than additively merge into it.
- `specs/TODO.md` and `specs/state.json` carry a verbatim copy of this task's full description
  (generated from the task record by `generate-todo.sh` / written directly by `/task`); no action
  needed here, this is the normal task-metadata rendering pipeline, not a surface this task's own
  edits would make stale.

## Recommendations

- **Edit `agent-system/extensions/core/merge-sources/settings-hooks.json`**, not
  `agent-system/extensions/core/root-files/settings.json`, adding a new top-level `"env"` object:
  `{"GIT_TERMINAL_PROMPT": "0", "GIT_ASKPASS": ""}`. This is the file that actually propagates to
  every already-deployed repository on its next resync/reload via the existing, proven
  `deep_merge`/`merge_targets.settings` mechanism, and it adds the two keys without ever
  overwriting a repo that has already customized them. Values should be JSON strings (`"0"`, not
  `0`), matching the rest of this settings tree's string-typed scalar env convention
  (`SLASH_COMMAND_TOOL_CHAR_BUDGET` is also a quoted string).
- **Also edit `root-files/settings.json`'s own `env` block** with the same two keys, so a brand-new
  repository's very first deploy already carries the protection without waiting for a second
  resync. This is complementary, not a substitute for the merge-sources edit above — the two files
  serve disjoint populations (never-yet-deployed vs. already-deployed).
- **Add `GIT_SSH_COMMAND`** with value `"ssh -o BatchMode=yes"` to the same env block in both
  files, on the same fail-fast rationale, given the live evidence that `SSH_ASKPASS` is already
  pointed at a GUI dialog program on at least one machine in this fleet and no `BatchMode` guard
  exists today. This answers verification item 2 affirmatively rather than leaving ssh transport
  "deliberately left alone." Scope judgment on whether to compose a fuller `GIT_SSH_COMMAND` (e.g.
  also disabling strict host-key prompts) vs. this minimal form belongs to the planning phase; the
  minimal `-o BatchMode=yes` form is sufficient to convert any ssh prompt into an immediate failure
  without changing host-key verification behavior itself.
- **Do not** attempt the `AUTHORITATIVE_ROOT_FILE_KEYS` governed-key route for this change — it
  was evaluated and would risk wholesale-clobbering a deployed repo's other `env` customizations
  (see Findings).
- **Add the diagnostic bullet** to `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md`'s existing "## Passive progress checks" section (source-store path, per
  `source-store-deploy-boundary.md`), phrased consistently with that section's existing bullets
  (PID-sourced from the guard's `holder_pid`, no `pgrep -f` self-match): check for a `git`/`ssh`/
  `git-remote-https` **descendant** of the holder PID at flat zero CPU as the credential-prompt
  signature, to be checked before concluding a workspace lock.
- A verification step worth keeping explicit in the plan: after landing the `settings-hooks.json`
  change, a scratch-tree deploy run (the existing harness,
  `agent-system/extensions/core/scripts/tests/test-deploy-propagation.sh`, which already drives a
  real `deploy-headless.sh` against a throwaway scratch repo) is the right place to assert the new
  `env.GIT_TERMINAL_PROMPT`/`env.GIT_ASKPASS` keys actually land in a freshly-resynced
  `.claude/settings.json`, rather than inventing a new ad hoc check.

## Decisions

- Decided the edit target is `merge-sources/settings-hooks.json`, not `root-files/settings.json`
  alone, because the task's own stated goal ("every agent Bash call in every deployed repository")
  is unreachable from the install-once file for any repository already on disk — this is a
  mechanically verified fact (loader.lua's `INSTALL_ONCE_ROOT_FILES` set and the file's own
  in-repo comment), not a stylistic preference between two equally-valid options.
  <!-- version-ok: software/toolchain pin reference inside a Decisions-section finding, not record-versioning language -->
- Decided not to recommend extending `AUTHORITATIVE_ROOT_FILE_KEYS` to govern `env`, because its
  current single-level `target[key] = source[key]` semantics would replace the whole `env` object
  wholesale rather than merge individual keys, which is a correctness regression risk this task
  should not introduce as a side effect.
- Decided to recommend the `GIT_SSH_COMMAND -oBatchMode=yes` guard affirmatively (resolving
  verification item 2) rather than leaving it open, based on the directly observed live hazard
  (`SSH_ASKPASS` already pointed at a GUI dialog on this machine) rather than a hypothetical.

## Risks & Mitigations

- **Risk**: a deployed repo's `.claude/settings.json` was hand-edited to already set
  `GIT_ASKPASS`/`GIT_TERMINAL_PROMPT` to something else (e.g. a repo that deliberately wants
  interactive credential prompts for some workflow). **Mitigation**: `deep_merge`'s add-only-if-
  absent scalar semantic already protects this — no plan or implementation action is needed beyond
  relying on that existing, proven behavior.
- **Risk**: `GIT_SSH_COMMAND -oBatchMode=yes` could change behavior for a host whose key is not
  yet in `known_hosts`, failing a first-contact ssh operation that would otherwise prompt to trust
  the new key. **Mitigation**: this is the intended fail-fast behavior (silently trusting an
  unknown host key non-interactively is not obviously safer), and no sanctioned agent flow was
  found to depend on first-contact host-key trust prompts; flag this explicitly to the user/plan
  reviewer as a behavior change worth being aware of, not a defect.
- **Risk**: a future git version could change the NULL-vs-empty-string check found in `prompt.c`.
  **Mitigation**: low likelihood (this is long-stable, widely-relied-upon behavior per the mailing-
  list history found during research), and the task description's own fallback (`GIT_ASKPASS=true`)
  remains available as a strictly more defensive alternative if ever needed; not required by
  current evidence.

## Context Extension Recommendations

None. The install-once-vs-merge-sources propagation distinction that this task's main finding
turns on is already documented at the mechanism level in `loader.lua`'s own comments, in
`root-files/settings.json`'s own `_comment`, and in
`agent-system/extensions/core/context/guides/loader-reference.md` (install-once row, lines ~39/77).
No new context file is warranted; a future task editing a `root_files` entry's content (rather than
its registration) would benefit from following this report's reasoning, but that is a research-time
inference, not a documentation gap.

## Appendix

- Search queries used: `grep -rn "GIT_TERMINAL_PROMPT\|GIT_ASKPASS\|SSH_ASKPASS\|GIT_SSH_COMMAND"`;
  `grep -rn "INSTALL_ONCE_ROOT_FILES"`; `grep -rln "merge_settings\|merge-sources"`; WebSearch "git
  GIT_ASKPASS empty string disable askpass SSH_ASKPASS fallback credential prompt"; WebSearch
  "Claude Code settings.json env object empty string value environment variable"; web-fetch agent
  dispatches against `raw.githubusercontent.com/git/git/master/prompt.c`,
  `code.claude.com/docs/en/env-vars.md`, `code.claude.com/docs/en/settings-reference.md`.
- References: `lua/neotex/plugins/ai/shared/extensions/loader.lua:126-183, 260-280`;
  `lua/neotex/plugins/ai/shared/extensions/merge.lua:61-102, 376-449`;
  `agent-system/extensions/core/manifest.json:10-24`;
  `agent-system/extensions/core/root-files/settings.json:1-2, 198-200`;
  `agent-system/extensions/core/merge-sources/settings-hooks.json`;
  `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md:137-152`.
