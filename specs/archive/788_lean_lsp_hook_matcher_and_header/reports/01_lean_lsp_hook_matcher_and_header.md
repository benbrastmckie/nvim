# Research Report: Task #788

**Task**: 788 - lean-lsp hook matcher and header
**Started**: 2026-12-08T17:58:16Z
**Completed**: 2026-12-08T18:15:00Z
**Effort**: small (two source-store files, no new infra)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/lean/**`, `agent-system/extensions/sapience/**`, `agent-system/extensions/core/root-files/settings.json`), live `~/.claude/settings.json` / `~/.dotfiles/config/claude/settings.json`, `.claude/context/patterns/mcp-server-ownership.md`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The registrar's `SessionStart` matcher is `"startup"` only, so it never fires on `clear`,
  `resume`, or `compact` — exactly the gap the dispatch's measured evidence (one fresh Lean repo
  with no registered entry, four older repos with one) demonstrates.
- **Recommendation: drop the matcher entirely** (remove the `"matcher": "startup"` key from both
  the live and dotfiles `SessionStart` entries), mirroring the sibling
  `sapience-mcp-register-project.sh` entry in the exact same `hooks.SessionStart` array, which
  already carries no matcher and already does strictly more per-invocation work (a cross-project
  reap pass plus bidirectional register/remove plus capture coupling) than this hook's simple
  detect-and-register path.
- This is viable, not merely convenient: the dispatch's own manual re-invocation after the fix
  returned `{}` (silent, already-matched) — the hook is idempotent and its fast path (two file
  stats + `git rev-parse`, or a no-op writer call) is cheap even on a `compact` event that fires
  mid-session with no CWD change.
- **Migration gotcha for planning**: `install-lean-lsp-session-hook.sh`'s idempotency check
  (`merge_session_start_entry`) keys only on the hook's command string, not its matcher. Rerunning
  the installer after this fix will NOT upgrade an already-installed `"matcher": "startup"` entry
  in a user's live `~/.claude/settings.json` / `~/.dotfiles/config/claude/settings.json` — the
  plan must add an explicit removal-then-reinstall (or matcher-aware repair) step, or document a
  manual `--remove` + reinstall for any machine that already ran the old installer.
- The header's two false statements (Description lines 4 and 10-11 of the dispatch) are resolved
  together by this same fix: once the matcher is gone, "fires on every session start" is true
  (no contradiction), and the "zero manual steps" fresh-worktree claim becomes accurate rather
  than describing exactly the case the old matcher excluded.

## Context & Scope

Scope is exactly the two files the dispatch names, both in the source store (never the deployed
`.claude/` mirror — `.claude-extensions.json`'s `extensions.lean.source_dir` resolves to
`/home/benjamin/.config/nvim/agent-system/extensions/lean`):

- `agent-system/extensions/lean/hooks/lean-lsp-register-project.sh` — the registrar hook itself,
  including its header comment block.
- `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh` — the installer that
  writes the `hooks.SessionStart` entry into both `~/.claude/settings.json` (live) and
  `~/.dotfiles/config/claude/settings.json` (durable source).

Out of scope: `setup-lean-mcp.sh` (the writer the hook calls) and the sibling
`sapience-mcp-register-project.sh`/`install-sapience-mcp-session-hook.sh` pair — read only for
comparison, not edited.

## Findings

### Codebase Patterns

- **Current registration (both settings files, confirmed live)**: the `hooks.SessionStart` array
  in `~/.claude/settings.json` and `~/.dotfiles/config/claude/settings.json` holds, in order: (1)
  an unrelated sleep-inhibitor entry with no matcher, (2) the lean-lsp entry with
  `"matcher": "startup"`, (3) the sapience entry with **no matcher key at all**. The sapience
  entry's absence of a matcher is the established, already-shipped precedent for "fires on every
  `SessionStart` source" in this exact array.
- **Matcher syntax precedent for non-tool events**: `agent-system/extensions/core/root-files/settings.json`'s
  `Notification` hook uses `"matcher": "permission_prompt|idle_prompt|elicitation_dialog"` —
  pipe-alternation of semantic source names (not tool names), confirming the matcher field
  supports an explicit multi-value list wherever that's wanted, not just `"*"` or a bare omission.
  `wezterm-clear-task-number.sh`'s own `SessionStart` block uses `"matcher": "*"` explicitly,
  while the sapience block omits the key — both forms exist in this codebase's merge sources and
  appear functionally equivalent (match-everything).
- **Hook cost, measured by reading the source**: `lean-lsp-register-project.sh`'s fast path for a
  non-Lean directory is two `[ -f ...]` stats plus one `git rev-parse --show-toplevel`, then
  `echo '{}'; exit 0` — negligible. For a Lean project, it shells out to
  `setup-lean-mcp.sh --project ... --scope project --quiet`, which does a single whole-file `jq`
  read/compare of `~/.claude.json` and writes only on divergence (`--quiet` emits nothing on a
  match). This is the same order of cost the sapience hook already pays on **every** `SessionStart`
  event unconditionally, plus that hook's own additional unconditional reap pass
  (`setup-sapience-mcp.sh --reap` and `--reap-capture`) across every registered project — i.e. the
  sibling hook in the same array already does strictly more work per event than dropping the
  lean-lsp matcher would add.
- **Idempotency check is command-string-only**: `install-lean-lsp-session-hook.sh`'s
  `merge_session_start_entry()` tests `[.hooks.SessionStart[]?.hooks[]?.command // empty] | any(. ==
  $cmd)` — it never inspects `matcher`. A machine that already ran the old installer (matcher
  `"startup"`) will show `(no-op) ... already has the lean-lsp SessionStart hook` on a rerun of a
  fixed installer, leaving the stale matcher in place. The `--remove` path
  (`remove_session_start_entry`) matches on the same command string and removes the whole array
  entry (matcher included), so `--remove` followed by a fresh install does correctly pick up the
  new (matcher-less) template — this is the migration path the plan should specify explicitly.
- **No test couples this hook's specific matcher value**: `test-lint-hook-registration-paths.sh`
  uses `"matcher": "startup"` only as a generic fixture value in unrelated lint-registration test
  cases (duplicate-matcher / cross-matcher scenarios for `tts-notify.sh` and others), not as an
  assertion about `lean-lsp-register-project.sh`'s own registration. No test update is required by
  this specific change.
- **Why `compact` is cheap, not just tolerable**: a `compact` event fires mid-session with the
  session's CWD unchanged from whatever directory it already started in — the hook's `git
  rev-parse`/lakefile check re-derives the identical `PROJECT_PATH` it would have derived at
  session start, and the writer call is a no-op (`{}`) whenever the entry already matches, which
  is the steady-state case once any single session in that directory has registered it. The
  "cost" the dispatch asks to weigh is therefore one cheap, silent subprocess pair per `compact`
  event, not a recurring expensive operation.

### Generated/Derived Companion Surfaces

- `~/.claude/settings.json` and `~/.dotfiles/config/claude/settings.json` are companion surfaces
  of `install-lean-lsp-session-hook.sh` in the sense that the installer (not a generator in the
  usual repo sense) is the sole writer of the `hooks.SessionStart` lean-lsp entry in both — but
  neither file is regenerated from the source-store script automatically; a human or a rerun of
  the installer must apply the fix to already-installed machines. This is the migration gotcha
  flagged above, not a stale-mirror-regeneration case in the usual sense (no `deploy-headless.sh`
  step touches either file). No column or region of either settings file is hand-authored
  specifically for the lean-lsp entry — the whole `hooks.SessionStart` array entry is
  installer-owned.
- The deployed `.claude/` tree is unrelated to this fix: both target files live only in the
  source store and are never mirrored into a deployed `.claude/**` tree by this task (the hook and
  installer run from stable user-level paths — `$HOME/.claude/hooks/...` and
  `$HOME/.claude/scripts/...` — established at install time, independent of any repository's own
  `.claude/` deploy, by design — see the hook's own "Stable-path invariant" header comment).

## Recommendations

1. **Drop the matcher entirely** in both `merge_session_start_entry()`'s jq template (replace
   `{"matcher": "startup", "hooks": [...]}"` with `{"hooks": [...]}"`) and in any `--dry-run` /
   completion prose in `install-lean-lsp-session-hook.sh` that currently says
   `SessionStart(matcher=startup)` or "at the start of every session" — reword to state it fires
   on every `SessionStart` source (startup, resume, clear, compact), matching the sapience
   registrar's own established pattern in the same array.
2. **Add a migration step** to the implementation plan: either (a) have
   `install-lean-lsp-session-hook.sh` detect a stale `"matcher": "startup"` entry for this exact
   command string and repair it in place (extend `merge_session_start_entry`'s idempotency check
   to also compare `matcher`, not just `command`), or (b) document that an already-installed
   machine must run `install-lean-lsp-session-hook.sh --remove` followed by a fresh install to
   pick up the fix. Option (a) is preferable: it keeps the installer's stated idempotency
   guarantee ("running this twice in a row makes no further change") honest across the matcher
   change itself, not just across ordinary reruns.
3. **Rewrite the hook's header** (`lean-lsp-register-project.sh` lines 4, 10-11, and any other
   sentence describing matcher-gated firing) to state plainly: fires on every `SessionStart`
   event, mirroring the sapience registrar; the zero-manual-steps fresh-worktree claim now holds
   unconditionally because no source is excluded. Do not merely delete the contradictory
   parenthetical — rewrite the sentence so it is true on its own, since the dispatch's acceptance
   criterion requires no statement in the header be falsified by the hook's own registration
   behavior.
4. **Do not pursue the "second trigger point" alternative** (e.g. wiring registration into
   `UserPromptSubmit` instead of broadening `SessionStart`). It would fire far more often (every
   user message, not just every session-start event) for no coverage benefit over the matcher-drop
   fix, and it would diverge from the sibling sapience hook's already-established pattern for no
   offsetting gain.
5. **Rejected alternative, stated on its own merits**: a pipe-alternated matcher excluding
   `compact` (`"startup|resume|clear"`) would shave the one cheap no-op invocation per `compact`
   event. This is not worth the inconsistency it introduces with the sapience sibling in the same
   array, given the measured cost of a `compact`-triggered invocation is a single idempotent no-op
   call — strictly smaller than the unconditional reap pass the sapience hook already pays on
   every event without complaint.

## Decisions

- Scope confirmed as exactly the two files named in the dispatch; `setup-lean-mcp.sh` and the
  sapience pair are read-only comparison material, not edit targets.
- Remedy selected: drop the `SessionStart` matcher outright (mirror the sapience sibling),
  rejecting both the narrower pipe-list broadening and the second-trigger-point alternative, for
  the reasons in Recommendations items 4-5.
- The header fix and the matcher fix are one pass, not two: the acceptance criterion's "no
  statement in the hook's header is falsified by its own registration" is satisfied precisely
  because the matcher fix makes the "zero manual steps" claim true rather than requiring its
  removal.

## Risks & Mitigations

- **Risk**: an already-installed machine's live settings files silently keep the old, narrower
  matcher after the source-store fix lands, because the installer's idempotency check does not
  inspect `matcher`. **Mitigation**: Recommendation 2 (matcher-aware repair in
  `merge_session_start_entry`, or an explicit remove-then-reinstall step in the plan).
- **Risk**: a plan that merely deletes the two false sentences from the header, rather than
  rewriting them to describe the corrected behavior, would leave the header silent rather than
  accurate where it needs to assert something positive (the acceptance criterion requires the
  header describe what the hook actually does, not merely avoid false claims). **Mitigation**:
  Recommendation 3 states this explicitly as a rewrite, not a deletion.
- **Risk**: a future reader diffing the lean-lsp and sapience `SessionStart` blocks could read the
  dropped matcher as an oversight rather than a decision. **Mitigation**: the header rewrite
  (Recommendation 3) should name the sapience sibling explicitly as the precedent being matched,
  the same way this report does, so the choice is self-documenting at the point of code.

## Context Extension Recommendations

- **Topic**: SessionStart hook `matcher` source enumeration (`startup`/`resume`/`clear`/`compact`)
  and the pipe-alternation syntax available for non-tool-name matchers.
- **Gap**: no context file under `context/project/lean4/` or a shared hooks-pattern location
  documents the four SessionStart sources or that the matcher field accepts pipe-alternated
  semantic names (only tool-name pipe-alternation, e.g. `"Write|Edit"`, appears documented
  elsewhere). Both this task and its sapience sibling independently re-derived the same session-
  source enumeration from first principles.
- **Recommendation**: add a short subsection to
  `.claude/context/patterns/mcp-server-ownership.md` (which already owns the session-start
  snapshot trap narrative this task's header leans on) enumerating the four SessionStart sources
  and noting the sapience/lean-lsp precedent of omitting the matcher key entirely when a hook
  should fire on all of them.

## Appendix

- Files read: `agent-system/extensions/lean/hooks/lean-lsp-register-project.sh`,
  `agent-system/extensions/lean/scripts/install-lean-lsp-session-hook.sh`,
  `agent-system/extensions/sapience/hooks/sapience-mcp-register-project.sh`,
  `agent-system/extensions/lean/scripts/setup-lean-mcp.sh` (header only),
  `agent-system/extensions/core/root-files/settings.json`,
  `.claude/context/patterns/mcp-server-ownership.md` (lines 180-218),
  `agent-system/extensions/core/scripts/tests/test-lint-hook-registration-paths.sh` (grep only).
- Live state inspected: `jq '.hooks.SessionStart' "$HOME/.claude/settings.json"` and the
  `$HOME/.dotfiles/config/claude/settings.json` equivalent (both confirmed to carry the
  `"matcher": "startup"` lean-lsp entry and the matcher-less sapience entry side by side).
- Search queries: `grep -rn matcher` across `agent-system/extensions/*/root-files/settings.json`
  and `merge-sources/*.json`; `grep -rln lean-lsp-register-project\|install-lean-lsp-session-hook`
  restricted to test files.
