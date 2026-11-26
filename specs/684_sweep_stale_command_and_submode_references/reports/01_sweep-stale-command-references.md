# Research Report: Task #684

**Task**: 684 - Sweep stale command and sub-mode references
**Started**: 2026-11-26T18:45:00Z
**Completed**: 2026-11-26T20:10:00Z
**Effort**: Medium-high (one lint extension + corpus-wide fix pass, no new files beyond a fixture/test)
**Dependencies**: None blocking this record; a sibling record (deleting the memory extension) is
ordered AFTER this one per the amendment in the task description.
**Sources/Inputs**:
- Codebase: `agent-system/extensions/**` (full read of
  `core/scripts/lint/lint-dead-command-recommendations.sh`,
  `core/scripts/lib/lint-corpus-scan-lib.sh`, `core/scripts/lib/common.sh`,
  `core/scripts/tests/test-lint-dead-command-recommendations.sh`,
  `memory/commands/distill.md`, `core/commands/telemetry.md`, all 52 `*/commands/*.md` files,
  `literature/commands/literature.md`, `literature/scripts/zotero-*.sh`,
  `core/hooks/wezterm-task-number.sh`, `core/hooks/wezterm-preflight-status.sh`,
  `core/scripts/validate-context-budgets.sh`, `core/context/patterns/context-discovery.md`)
- `grep`/`find` corpus probes re-deriving every figure the dispatch supplied
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **M1 re-derived and confirmed exactly**: `/distill --meta` appears 7 times across 4 files
  (`core/context/contracts/conclusion-stage.md` x3, `core/context/patterns/orchestrate-batch-results-template.md`
  x2, `core/context/formats/events-format.md` x1, `books/context/project/books/patterns/books-revise-submode.md`
  x1), all correctly repointed to `/telemetry --meta` (confirmed accepted by `core/commands/telemetry.md`).
  No uncommitted edits currently sit on the two core files the task description warned about — the
  working tree is clean there, so these are today's real line numbers (335/365/505 and 351/356),
  not stale probe artifacts.
- **M2 is broader than the dispatch's own evidence list.** Beyond the four cited `/zotero --setup`
  sites and two `/errors --fix N` sites, two *more* dead-command-class occurrences surfaced:
  `core/context/guides/hard-mode-routing.md:139` ("indicators in /errors output") and
  `core/scripts/validate-context-budgets.sh:363`'s `dlc_direct_commands` array, which still lists
  `"/errors"` and `"/learn"` as if they route directly. A real remediation script already exists for
  the Zotero case (`literature/scripts/zotero-setup.sh`, documented and wired into `manifest.json`)
  — the fix is "name the real script", not "invent a replacement command".
- **M3 is resolved, not merely adjudicated.** `/sheet --quick` is a **false positive**: it is a
  confirmed duplicate-basename case, and the probe's first-match lookup hit the wrong file.
  `filetypes/commands/sheet.md` has no `--quick`; `founder/commands/sheet.md` documents it fully
  (frontmatter `argument-hint`, a `## Syntax` bullet, and live argument-parsing code). `/literature
  --scan` and `/literature --search` are **confirmed real defects** — `literature/commands/literature.md`'s
  own argument-parsing block has no `--scan`/`--search` branch at all; the real invocations are bare
  `/literature` (integrate/scan mode) and `/literature "query"` (discover mode, no flag).
- **Q1 (flag-acceptance discrimination) has a corpus-grounded answer, not a hypothetical one.**
  Three pre-existing, already-structured documentation conventions between them cover 51 of 52
  command files (`project-overview.md`/`recap.md` correctly have none — they take no flags):
  frontmatter `argument-hint:` (45 files), the `<argument_parsing>` "Sub-Mode Dispatch (first match
  wins, N total)" numbered list (7 files, 5 only there), and a bullet list of `` - `--flag`: ``
  directly under **Input**/Purpose (`email.md`, `task.md`, `orchestrate.md`, others). No corpus-wide
  new declaration block is needed. `distill.md` is the load-bearing proof case: its real flags
  (`--auto`/`--revise`/`--learn`) live inside the Sub-Mode Dispatch list; its moved flags
  (`--meta`/`--review`/`--dream`) appear **only** in the Purpose paragraph, a table footnote, the
  Bare-Invocation Usage block, and the Error Handling section — never inside that list. The
  discrimination the dispatch demands falls out of *where in the file* a flag is named, not a new
  per-command tag.
- **Q2**: the `/sheet` duplicate-basename case should resolve as **any-may-accept** for the
  per-occurrence verdict (the lint cannot know which domain a prose reference means), paired with a
  **separate, one-time structural finding** ("`/sheet` resolves to N files") rather than a per-line
  severity change — this satisfies both halves of the dispatch's framing without adding a severity
  tier.
- **Q3**: recommend **no new severity tier**. Call out the runtime-error-message occurrences in the
  fix commit/PR description as higher-impact, but keep the lint's existing binary VIOLATION/EXEMPT
  model.
- **Q4**: the same negative-context technique that solves Q1 at the flag level generalizes to the
  command level and is the only tractable rule: a bare `/plan`/`/implement`/`/research` mention is
  EXEMPT when its own sentence/section is self-identifying as historical ("Historical", "Superseded
  note", "the former", explicit removal framing) or self-identifying as a template/pattern stand-in
  (`core/context/formats/command-structure.md` literally says "`/plan`... are not themselves real
  commands" about its own usage). What remains after that filter is a short, genuinely live list —
  two operative WezTerm hooks (`wezterm-task-number.sh`, `wezterm-preflight-status.sh`) still regex-match
  `/research|/plan|/implement` as if invocable, plus their doc counterpart
  (`nvim/context/project/neovim/hooks/wezterm-integration.md`) — and those should be fixed (dead
  alternation branches removed), not merely reported.
- **A scope gap in the existing lint that the dispatch's own evidence already implies but does not
  name explicitly**: the lint currently scans only `*.md` and `*.json` (`lint-corpus-scan-lib.sh`
  call site). All of M2's dispatch-supplied evidence for `/zotero --setup` and `/errors --fix N`
  lives in `*.sh` files. Widening the *matched shape* (point B) is necessary but insufficient without
  also widening the *scanned file types* to include `*.sh` — these are two independent axes, and the
  plan should treat them as two separate decisions.

## Context & Scope

Research scope: re-derive every figure the dispatch supplied under its own caveat ("re-derive, do
not trust these counts"), resolve the four open design questions (Q1-Q4) with a corpus-grounded
mechanism rather than a hypothetical one, and determine exactly what the planning phase needs to
decide before implementation starts. This is a **meta** task; the edit target is the source store
(`agent-system/extensions/**`), resolved via `.claude-extensions.json`'s `extensions.core.source_dir`.
No files were edited during this research pass — only read, and `.return-meta.json` was initialized.

The task description's amendment (2026-11-24) narrows this record's scope relative to its original
filing: `/distill` is being deleted by a sibling record ordered after this one, so the lint change
(the durable half of this work) must not depend on `/distill` existing, and the false-pass fixture
must use a synthetic command file rather than `/distill --meta` itself.

## Findings

### Codebase Patterns

**The existing lint's architecture (`lint-dead-command-recommendations.sh`, 332 lines) is sound
and should be extended, not forked.** It already:
- enumerates valid commands by walking `*/commands/*.md` (case-insensitively excluding `README.md`)
  under the resolved extensions root, with **no hardcoded allowlist**;
- additively unions in any extra directory passed as a scan-path argument, which is exactly the
  mechanism the fixture suite uses to introduce a synthetic command with no edit to the lint itself
  (Case 3 in `test-lint-dead-command-recommendations.sh`);
- resolves the project root and the extensions root identically whether run from the source-store
  copy or the deployed copy, via `common_repo_root`/`common_test_ext_root` in `lib/common.sh`;
- scans the full corpus (`context/`, `docs/`, embedded JSON) deliberately, not just the
  executable-surface subset `adoption-lint-conventions.md` scopes an adoption lint to;
- sources `lib/lint-corpus-scan-lib.sh` for file collection (`lint_corpus_scan_collect_files`,
  which additionally reuses `verify-deploy.sh`'s shared corpus cache on the unmodified default
  scan) and flag parsing (`lint_corpus_scan_parse_flags`), both shared across a seven-member lint
  cluster — this is the library the flag-level extension should also use, not a parallel one.

**File-type scope is narrower than the fix requires.** `lint_corpus_scan_collect_files FILES
"${DEFAULT_SCAN:-}" '*.md' '*.json' -- "${SCAN_PATHS[@]}"` is the only file-collection call site —
`*.sh` is never included. Both of M2's dispatch-cited evidence classes (`/zotero --setup` in
`zotero-chunk.sh`/`zotero-attach-chunks.sh`; `/errors --fix N` in `wezterm-task-number.sh`) live in
`.sh` files. The plan must decide, as an explicit, separate design point from the shape-widening in
item B, whether to add `'*.sh'` to the glob set for this lint (the call-site signature already
accepts an arbitrary pattern list, so this is a one-line change) and, if so, how to phrase the
matched shape for a bash `echo "...command..." >&2` line, which is never backtick-delimited the way
markdown prose is.

**Command-file flag-documentation conventions (Q1 evidence).** Across the 52 non-README
`*/commands/*.md` files:

| Convention | Files carrying it | Notes |
|---|---|---|
| Frontmatter `argument-hint:` | 45 | Single YAML line; tokens like `--rebuild`, `--quick`, `--sync` appear literally |
| `<argument_parsing>` "Sub-Mode Dispatch (first match wins, N total)" numbered list | 7 (`books.md`, `telemetry.md`, `email.md`, `cite.md`, `distill.md`, `learn.md`, `literature.md`) | `literature.md`/`cite.md` have both this and `argument-hint` |
| Bullet list `` - `--flag`: description `` directly under **Input**/Purpose | `email.md`, `task.md`, `orchestrate.md`, `books.md` (its "Additional Flags"), others | Overlaps with the two above |
| Neither | `project-overview.md`, `recap.md` | Correct — both are documented as bare, flag-less invocations |

This union covers every command file with no gaps. `distill.md` is the proof case for the
discrimination the dispatch demands: its three real sub-modes (`--auto`, `--revise`, `--learn`) are
the only entries inside the numbered Sub-Mode Dispatch list (`memory/commands/distill.md:28-32`);
every other mention of `--meta`/`--review`/`--dream` in that same file — the frontmatter
`description:`, the Purpose paragraph, the "Validate Sub-Mode Availability" step's footnote, the
Bare-Invocation Usage block, and the Error Handling block's "Unknown flag" line — sits outside that
list. A parser that only harvests `argument-hint:` tokens plus the Sub-Mode Dispatch list's own
entries (and the equivalent top-level bullet-list convention for files using that shape) would
correctly accept `--auto`/`--revise`/`--learn` for `/distill` and correctly refuse to accept
`--meta`/`--review`/`--dream`, with **zero new declaration block** added to any command file.

**Duplicate basename confirmed structurally (Q2 evidence).** `find */commands/*.md -name sheet.md`
returns exactly two files: `filetypes/commands/sheet.md` (spreadsheet-file command, no `--quick`)
and `founder/commands/sheet.md` (cost-breakdown command, documents `--quick` in its
`argument-hint:`, a `## Syntax` bullet, and a literal `grep -qE '^--quick'` branch in its own
body). The *existing* lint's `collect_commands_from_root` already overwrites
`VALID_SET["sheet"]=1` twice (harmless at the command-name level, since existence is boolean), but
a flag-level extension cannot collapse two files into one boolean without deciding a policy — this
is exactly the ambiguity M3 named.

**`/literature --scan`/`--search` are real, not probe noise.** `literature/commands/literature.md`'s
own `<argument_parsing>` step_1 lists exactly five flag branches —
`--rebuild`/`--validate`/`--index`/`--convert`, plus the no-flag path-like/numeric/text
classification that constitutes "Mode A Discover" and "Mode B Integrate" — and no `--scan` or
`--search` branch exists anywhere in it. The corpus nonetheless carries `/literature --search
"query"` in `literature-agent.md`, `agent-exploration.md`, `literature-search-mode.md` (inside a
script's own usage-error message), `skill-cite/SKILL.md` (twice, once inside an embedded JSON
`description` string), and `literature-ingest-mode.md`; `/literature --scan` appears once, in
`skill-literature/SKILL.md:193`. All six are confirmed stale: the accepted shapes are bare
`/literature` (scan/integrate) and `/literature "query"` (discover), never a `--scan`/`--search`
flag.

**M4's bare-triad class, re-derived with a tighter pattern than a plain substring grep.** A naive
`grep -c '/implement'` style count inflates badly from path-like substring matches (`127`/`188`/`47`
raw); anchoring to `(^|[^A-Za-z0-9_/.-])/word\b` narrows to `28`/`31`/`28`. Reading every hit shows
they split cleanly into two classes:
- **Self-identifying historical/explanatory prose** (exempt by inspection): `docs/architecture/handoff-schema.md`
  ("Historical"-adjacent framing), `context/patterns/multi-task-operations.md` ("Superseded note",
  "Historical:"), `context/patterns/skill-lifecycle.md` ("the former per-command ... has since
  been"), `context/formats/command-structure.md` (explicitly: "`/plan`, `/research` and
  `/implement` are not themselves real commands" — it is a format-template document using `/plan`
  as a labeled stand-in), `agent-frontmatter-standard.md` (documents a historical model-tier
  rationale, not a live recommendation to type the command), and
  `lint-dead-command-recommendations.sh`'s own header comment (explaining *why the lint exists*,
  which necessarily names the three removed commands).
- **Still-operative, genuinely dead pattern matching** (should be fixed, not just reported):
  `core/hooks/wezterm-task-number.sh`'s Tier 1a regex
  `^[[:space:]]*/?(research|plan|implement|revise|spawn|orchestrate)[[:space:]]+([0-9]...)` and its
  sibling `core/hooks/wezterm-preflight-status.sh` both still branch on literal `/research`/`/plan`/`/implement`
  as if a user could type them (they cannot — `/orchestrate` already covers the task-number-setting
  behavior these hooks exist for, since `orchestrate` is itself in the same alternation). Their doc
  counterpart `nvim/context/project/neovim/hooks/wezterm-integration.md` documents the same dead
  patterns (`` /research N` or `/research N, N-N, N` ``, etc.) as current behavior. These three files
  are the right fix target for M4 — not a mechanical rewrite of the 20+ historical-prose hits.
- **A genuinely harder middle case** that a historical-framing filter alone will not catch cleanly:
  `core/context/patterns/context-discovery.md`'s own check-list ("Generic commands (must NOT appear
  in project/* entries): `/plan`, `/implement`, `/research`...") and
  `core/scripts/validate-context-budgets.sh`'s `dlc_direct_commands`/`dlc_route_table` which still
  treat `/plan`/`/implement`/`/research` as named routing keys. These are neither a live
  recommendation to run the command nor an explicit "this was removed" historical note — they are
  negative-example/internal-label usages that happen to still be harmless (the check they drive
  returns vacuously true/absent now that no domain file can possibly list a command that doesn't
  exist) but are themselves stale in spirit. Recommend reporting these rather than rewriting them in
  this pass; they are a `/telemetry --meta`-style follow-up candidate, not something this record's
  zero-tolerance exit bar should be read as requiring a mechanical edit for, since M4's own
  instruction is explicit: "a validator that cannot make it [the judgment call] must report the
  occurrence rather than rewrite it."

**M5 false positives verified safe under both existing and proposed matching.** `/tmp`, `/proc`,
`/dev` never appear adjacent to a `commands/*.md`-shaped basename and are filesystem paths by
construction; `/ide` and `/help` are both explicitly documented in-corpus as "Claude Code's
native/built-in" commands (`memory/README.md`, `memory/context/project/memory/memory-setup.md`,
`memory/context/project/memory/memory-troubleshooting.md`, `core/docs/guides/creating-commands.md`).
Neither has a `commands/*.md` file in this corpus and neither should ever get one — these need a
small, explicitly-documented exclusion set for Claude Code's own built-in surface (a short, fixed
list: `/ide`, `/help`, `/clear`, `/compact`, `/cost`, `/doctor`, `/init`, `/login`, `/logout`,
`/mcp`, `/memory`, `/model`, `/permissions`, `/resume`, `/status`, `/statusline`,
`/terminal-setup`, `/vim`, `/bug`, `/add-dir`, `/agents`, `/export`, `/hooks`, `/context`,
`/config`), plus a path-prefix exclusion (`/tmp`, `/proc`, `/dev`, `/etc`, `/var`, `/usr`, `/home`,
`/sys`, `/opt`, `/bin`, `/sbin`, `/root`, `/boot`, `/run`, `/srv`, `/mnt`, `/media`). This is a
bounded, Claude-Code-interface-scoped exception to the "no hardcoded allowlist" posture — it names
things *outside* this system's own command surface, which is the same boundary the lint's NET-SIZE
RATIONALE already draws between in-scope and out-of-scope concerns.

### External Resources

None consulted — this is a pure codebase-internal defect class with no external API or library
surface involved.

## Recommendations

1. **Extend `lint-dead-command-recommendations.sh` in place** (confirming the dispatch's own
   instruction A): add a second detection pass that, for every backtick-delimited `` `/cmd --flag` ``
   or `` `/cmd flag` `` reference found anywhere in the already-widened corpus scan (not just
   `Next:`/`Run` lines), resolves `cmd` against the existing `VALID_SET` enumeration and, if valid,
   additionally resolves `flag` against a **per-command accepted-flag set** built by: (a) tokenizing
   the command file's frontmatter `argument-hint:` line for `--[A-Za-z][A-Za-z0-9-]*` tokens, union
   (b) tokenizing every `--flag` token that appears either inside the file's `<argument_parsing>`
   Sub-Mode Dispatch numbered list or inside a top-level `` - `--flag`: `` bullet directly under
   **Input**/Purpose, **excluding** any such token whose containing line/section is itself a
   negative-context sentence (contains "moved to", "removed", "no longer available", "deprecated",
   "available at", or sits inside an "Error Handling"/`<error_handling>` block). This reuses 100% of
   existing documentation conventions; no command file needs a new declaration block.
2. **Add `'*.sh'` to this lint's scanned file types**, as a change independent of the shape-widening
   in (1) above — `lint_corpus_scan_collect_files`'s call site already accepts an arbitrary pattern
   list. Phrase the `.sh`-specific match as a plain (non-backtick) `/cmd` or `/cmd --flag` token
   inside a quoted string on an `echo .../comment line, since shell error messages and hook comments
   never carry markdown backticks.
3. **Add the M5 exclusion set** (Claude Code built-ins + filesystem path prefixes) as a small,
   explicitly-commented, fixed list inside the lint — document it the same way the lint already
   documents its NET-SIZE RATIONALE, as a deliberate, bounded exception rather than scope creep.
4. **Q2 resolution**: for a command name resolving to 2+ `commands/*.md` files, treat an occurrence
   as EXEMPT if the flag is accepted by **any** resolving file (any-may-accept), and separately emit
   exactly one structural finding per ambiguous basename ("`/sheet` resolves to N files: ...") in the
   lint's summary output, not per-occurrence. This answers Q2 without adding per-occurrence severity
   machinery.
5. **Q3 resolution**: do not add a severity tier. Note the runtime-error-message occurrences
   (M2) as the highest-priority fix in the implementation commit message, but let the lint's output
   stay a flat VIOLATION list.
6. **Fix order for C**: M1 (7 occurrences, 4 files, unambiguous target `/telemetry --meta`) first;
   then the live M2 occurrences (`zotero-chunk.sh:133`, `zotero-attach-chunks.sh:100,106`,
   `zotero-write.sh:88` → name `zotero-setup.sh` by its bare basename, matching this corpus's own
   script-reference convention seen in `agents/literature-agent.md`/`README.md`/`zotero-scripts.md`;
   `wezterm-task-number.sh:12,65` and `wezterm-integration.md:90` → drop the dead `/errors --fix N`
   tier entirely, since no replacement command exists and no evidence suggests one should); then the
   confirmed M3 defects (`/literature --scan` → bare `/literature`; `/literature --search "query"` →
   `/literature "query"`, across the six files listed above); M3's `/sheet --quick` claim is a false
   positive and needs no fix, only the Q2 validator behavior change. M4's two operative hook files
   plus their doc page should be fixed (drop `research|plan|implement` from the regex alternation and
   from the doc's Tier-1 bullet list); the remaining ~20 historical-prose M4 hits and the
   `context-discovery.md`/`validate-context-budgets.sh` negative-example hits should be reported, not
   mechanically rewritten, per the dispatch's explicit instruction.
7. **New fixture, not `/distill --meta`**: per the 2026-11-24 amendment, build the false-pass-trap
   fixture around a synthetic command file (e.g. a scratch `commands/fakecmd.md` whose Purpose
   paragraph says `` `--retired` moved to `/othercmd` `` and whose real Sub-Mode Dispatch list
   contains only `--live`), proving the negative-context exclusion actually fires, independent of
   `/distill`'s own eventual deletion.

## Decisions

- The flag-level extension stays inside `lint-dead-command-recommendations.sh`; a second file is
  not warranted (the dispatch's own instruction, now confirmed against the actual script contents —
  no genuine host-incompatibility was found).
- The accepted-flag set is derived purely from existing documentation shapes (frontmatter
  `argument-hint:`, the Sub-Mode Dispatch numbered list, the top-level bullet-list convention) with
  a negative-context exclusion; no corpus-wide new declaration block is proposed.
- `/sheet --quick` is adjudicated as a **false positive** (not a defect to fix) — the duplicate
  basename is real and needs a validator-behavior decision, but there is no stale text to edit for
  this specific flag.
- `/literature --scan` and `/literature --search` are adjudicated as **confirmed defects** requiring
  a text fix across six files.
- `/errors --fix N` is adjudicated as a **removed-command residue with no replacement built**: the
  fix is to delete the dead code path (hooks) and dead doc text, not to invent a `/errors` command
  or point at a different existing command, since no sibling command fulfills "fix errors for task
  N" today (`/fix-it` is a different, tag-scanning feature; `issue-record.sh`/`central-errors.jsonl`
  is a logging substrate with no slash-command front end).
- M4's bare-triad occurrences are adjudicated by a two-way split (self-identifying historical prose
  = exempt and left alone; still-operative dead pattern-matching code = fixed); a third, harder
  middle class (negative-example/internal-label usages in `context-discovery.md` and
  `validate-context-budgets.sh`) is explicitly deferred to a report-only finding rather than an edit
  in this pass.

## Risks & Mitigations

- **Risk**: a generic flag-acceptance parser could still misfire on a command file using a fourth,
  undiscovered convention. **Mitigation**: the union of the three conventions above covers all 52
  non-README command files with zero gaps as measured; if the implementation phase discovers a
  52nd-style outlier, treat it as a fourth positive-detection rule addition, not a reason to abandon
  the enumeration approach for a hardcoded allowlist.
- **Risk**: widening the matched shape to "any backtick command reference" could produce a large
  volume of new findings purely from M4-class historical prose, making "retire findings to zero"
  (item D) look unreachable. **Mitigation**: the historical-framing negative-context filter
  (Q4) is intentionally the same mechanism as the flag-level filter (Q1), so it should be built once
  and shared; budget planning time specifically for tuning this filter's keyword list against the
  ~20 confirmed-historical M4 hits enumerated above, since under-filtering here is the single
  biggest risk to reaching a zero-finding landing state.
- **Risk**: fixing the two WezTerm hooks' regex could silently change tab-title behavior for some
  currently-working invocation shape. **Mitigation**: `/orchestrate` is already in the same
  alternation group as the three dead commands being removed from it, so removing
  `research|plan|implement` from `(research|plan|implement|revise|spawn|orchestrate)` cannot
  disable any currently-firing case — no live invocation of `/research N`, `/plan N`, or `/implement
  N` can exist today (none of those three has a `commands/*.md` file), so the branch is provably
  dead, not merely probably dead.
- **Risk**: the `.sh`-scope widening (file types) could pull in noisy matches from scripts that
  legitimately print a path starting with `/` (e.g. `/tmp/...`) inside an echo statement.
  **Mitigation**: the same M5 path-prefix exclusion list already recommended for the `.md`/`.json`
  scan applies identically to `.sh` content.

## Context Extension Recommendations

- **Topic**: command accepted-flag enumeration conventions.
- **Gap**: no existing context file documents that command files use three distinct, non-uniform
  conventions (`argument-hint:` frontmatter / Sub-Mode Dispatch numbered list / top-level bullet
  list) to declare accepted flags, nor that a "mentioned as moved/removed" flag must be excluded by
  negative context rather than by position alone. `index.json`'s command/lint-tagged entries
  (`patterns/adoption-lint-conventions.md`, `project/literature/patterns/literature-command-modes.md`)
  do not cover this.
- **Recommendation**: after this task lands, add a short standards file (e.g.
  `context/standards/command-flag-declaration-conventions.md`) documenting the three conventions,
  the negative-context exclusion rule, and the `distill.md` worked example, so a future command
  author or lint author does not have to re-derive this from scratch the way this research pass did.

## Appendix

Search queries / commands used (representative, not exhaustive):
- `jq -r '.extensions.core.source_dir' .claude-extensions.json` — source-store resolution
- `grep -rn '/distill --meta' .` / `grep -rn '/zotero --setup' .` / `grep -rn '/errors --fix\|/errors ' .`
  — M1/M2 re-derivation
- `find . -path '*/commands/*.md' | xargs -I{} basename {} | sort -u` — command-name enumeration,
  confirming `sheet.md` duplication
- `grep -rnE '(^|[^A-Za-z0-9_/.-])/(plan|implement|research)\b'` — tightened M4 re-count (28/31/28
  vs. a naive substring count of 188/127/47)
- `grep -rl 'Sub-Mode Dispatch\|<argument_parsing>' */commands/*.md` — Q1 convention-coverage probe
- Full reads: `lint-dead-command-recommendations.sh`, `lint-corpus-scan-lib.sh`,
  `test-lint-dead-command-recommendations.sh`, `memory/commands/distill.md`,
  `core/commands/telemetry.md`, `literature/commands/literature.md`,
  `founder/commands/sheet.md`, `filetypes/commands/sheet.md`, `email/commands/email.md`,
  `core/hooks/wezterm-task-number.sh`
