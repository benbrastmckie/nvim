# Research Report: Task #706

**Task**: 706 - Delete memory extension and repoint refs
**Started**: 2026-12-01
**Completed**: 2026-12-01
**Effort**: Medium-large (deletion is small; content migration and disposition rulings are the
bulk of the work)
**Dependencies**: Task 390 (completed), Task 684 (completed — see Division of Labor below)
**Sources/Inputs**: Codebase exploration only (agent-system/extensions/** source store,
specs/state.json, specs/archive/**), no web search needed
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The memory extension (`agent-system/extensions/memory/`) is safe to delete as an executive
  decision already made by the operator, and every "why safe" claim in the dispatch re-verified
  true against the live tree. But a clean `rm -rf` plus reference-repointing is **not** sufficient
  by itself: one live, wired cross-extension dependency (the email extension's Stage 7 harvest)
  borrows load-bearing specification content from `skill-learn/SKILL.md` that has no home
  elsewhere, and must be migrated, not just repointed, before deletion.
- `/learn`'s capability has a genuine, reportable gap relative to the hosted-store write path
  (`sapience_remember`): no file/directory bulk-ingestion-with-dedup equivalent exists. `/distill
  --revise` and `/distill --learn` are *also* genuinely unique capabilities (event/OTel-correlated
  review; retroactive archived-task sweep) with no successor anywhere — the README's "retargeted
  onto the hosted store" framing describes which store the data lives in, not that the behavior
  moved to a different command.
- Task 684 (sibling sweep) is already completed and already repointed all seven `/distill --meta`
  occurrences to `/telemetry --meta` in four files. This record's remaining scope is the deletion
  itself, plus genuine extension-existence-only citations 684 did not and should not touch.
- **New finding beyond the dispatch's own list**: `memory_candidates`, the field this very agent
  type emits every research dispatch (Stage 5 of this agent's own contract), has the same
  stranded-evidence shape as the dispatch's named 320 `conclusion_proposal_recorded` events — but
  larger (1,189 candidates across 504 of 600 archived tasks) and *still actively being written*
  with no consumer once `/distill --learn` is deleted. This needs the same explicit disposition
  ruling the dispatch demands for the 320 events, and the dispatch does not mention it.
- **Second new finding**: `agent-system/extensions/core/hooks/memory-nudge.sh`, a core-provided,
  always-registered Stop hook, exists solely to nudge the user toward `/learn`. It becomes 100%
  dead code advertising a deleted command in every consuming repo, not merely a stale citation.

## Context & Scope

Researched whether `agent-system/extensions/memory/` can be deleted outright and what surviving
references need repointing, per the dispatch's full description. Re-verified every claim in the
dispatch's "WHY IT IS SAFE TO DELETE" and "ALSO DEAD, SAME CAUSE" sections against the live tree
(all confirmed accurate), settled the `/learn` capability-gap question the dispatch explicitly
asks for, settled the division of labor with the already-completed sibling sweep (task 684), and
went beyond the dispatch's named evidence to find additional live dependencies and a second
stranded-evidence disposition question.

## Findings

### Codebase Patterns

**Source-store layout re-verified**: `agent-system/extensions/memory/` resolves via
`.claude-extensions.json`'s `.extensions.<name>.source_dir` convention (confirmed: this repo's
`.claude-extensions.json` lists `literature`, `sapience`, `lean`, `nix`, `email`, `core`,
`approvals`, `nvim`, `git` as loaded — `memory` is absent, confirming "nothing here deploys it
today"). The extension's own tree: two commands (`learn.md`, `distill.md`), two skills
(`skill-learn`, `skill-distill`), context docs, four bootstrap-harvest scripts (one-shot,
historical, unrelated to the live capability), and the `.memory/` data templates. No `agents/`
directory — both commands are direct-execution, matching the routing table.

**`/distill`'s live sub-mode inventory, re-verified against `commands/distill.md`**: exactly
three live sub-modes — `--auto`, `--revise`, `--learn`. `--meta`/`--review`/`--dream` are
documented at `distill.md` lines 13-14, 28, 74 as already fully moved to `/telemetry` (separate
command, separate skill, separate pattern files, all in `core`, none in `memory`). This confirms
the extension's only remaining *commands* are `/learn` and `/distill --auto|--revise|--learn`.

**Task 684 (sibling sweep) is completed and archived** at
`specs/archive/684_sweep_stale_command_and_submode_references/`. Its summary confirms it already:
- Repointed all seven `/distill --meta` occurrences to `/telemetry --meta` across four files:
  `orchestrate-batch-results-template.md`, `conclusion-stage.md`, `events-format.md`, and (in the
  `books` extension, not loaded in this repo but present in the source store)
  `books-revise-submode.md`. **Re-verified live**: all three core files now read `/telemetry
  --meta`; zero remaining `/distill --meta` in the live tree outside this sweep's own lint
  self-documentation.
- Extended `lint-dead-command-recommendations.sh` to flag-level, corpus-wide validation (the
  "sibling sweep's lint" the dispatch's Verification section names).
- Explicitly deferred the `--meta` evidence-consumer's actual dedup/cap/consolidation behavior to
  "a fresh record against `/telemetry --meta`" — this record correctly does not carry that.
- Left a residual-classification discipline (97→96 members, fully typed, none allowlisted) that
  is a useful model for how this record's own verification should report its residual, if any.

**Division of labor, settled**: 684 owns the generic `/distill --meta`→`/telemetry --meta`
reference-hygiene sweep and its lint (done). This record (706) owns (a) the deletion itself, and
(b) every citation that exists *only because the memory extension exists* — including citations
684 deliberately left untouched because, at 684's landing time, the memory extension (and
`/distill --revise`) still existed and was still a live target. Concretely, `books-revise-
submode.md` needs a **second** pass from this record (684 already fixed its one `--meta`
occurrence there) — see "Surviving Citations Requiring Repoint" below.

### `/learn` Capability-Gap Analysis (dispatch's explicit research question)

`/learn` supports four input modes (text, file, directory, task) with content-mapping
segmentation, MCP-or-grep keyword-overlap search against `.memory/memory-index.json`, and a
mandatory per-segment `AskUserQuestion` confirmation gate choosing among UPDATE (>60% overlap),
EXTEND (30-60%), or CREATE (<30%).

`mcp__sapience__sapience_remember` (the hosted write path) plus `postflight-sapience-notes.sh`
(the automatic wrapup call site) together provide: an agent-authored, bounded (3-8 notes per
completed task), `explicit: true`-gated single subject/value write per note, fired automatically
at the `[IMPLEMENTING]`→`[COMPLETED]` transition. There is no interactive confirmation (the
server's own noise gate substitutes), no UPDATE/EXTEND/CREATE classification (each note is an
independent `sapience_remember` call), and critically: **no file-path or directory-path
ingestion mode at all** — only text.

**Verdict: a genuine, reportable gap exists**, exactly as the dispatch anticipated:
- `/learn /path/to/file.md` and `/learn /path/to/dir/` (bulk, segmented ingestion of existing
  documentation/notes) have no hosted-store equivalent. An operator wanting to seed the hosted
  store from an existing file or directory has no automated path; it would require many manual
  `sapience_remember`-equivalent conversational asks, with no segmentation and no dedup.
- `/learn --task N` for an **already-completed** task predating the `sapience_notes` postflight
  mechanism (or one whose postflight call failed/was skipped) has no retroactive path either —
  that gap is the *same* gap `/distill --learn`'s batch sweep existed to cover (see below), and it
  disappears along with `/distill --learn`.
- Ad hoc text capture (`/learn "quoted text"`) is the one mode with a reasonable informal
  successor: a user can simply ask the agent to remember something and the agent calls
  `sapience_remember` conversationally. This mode's loss is the smallest of the four.

**Recommendation**: report this gap plainly in the plan (per the dispatch's own instruction) and
treat it as accepted capability loss, not something 706 must rebuild — rebuilding a bulk-ingest
path for the hosted store is a new feature, out of this record's reference-hygiene-plus-deletion
scope, and would need its own task if wanted.

### `/distill --revise` and `/distill --learn`: capability loss beyond `/learn`, not named by the dispatch

The dispatch's "WHY IT IS SAFE TO DELETE" section frames `--revise` and `--learn` as "retargeted
onto the hosted Sapience knowledge store" — true of *where the data lives*, but their actual
*behavior* (the clustering, correlation, and sweep logic) is implemented nowhere but inside the
memory extension itself, and has no successor command:

- **`--revise`** (`context/project/memory/patterns/distill-revise-submode.md`, ~290 lines):
  event-and-OTel-correlated review — clusters `events.jsonl` evidence, applies a three-strikes
  recurrence threshold, probes the hosted store once per surviving cluster via
  `sapience-retrieve.sh`, and classifies each cluster as corroborated/contradicted/gap. No
  `/telemetry` sub-mode or other command performs this clustering-then-probe workflow.
- **`--learn`** (`context/project/memory/patterns/distill-learn-submode.md`, ~90+ lines):
  retroactive, batch harvest across *every already-archived task* whose `memory_candidates` were
  never harvested — explicitly distinguished from both `/learn --task N` (single-task, any-time)
  and `/todo`'s archive-time harvest (which, per the Findings below, does not actually appear to
  be implemented in live code). This is the **only** mechanism in the system that sweeps the
  historical backlog of unharvested `memory_candidates`.
- **`--auto`**: local Tier 1 scoring/refine against `.memory/`. Genuinely safe to lose — the
  README's own confirmed claim that "the research/plan/implement-phase auto-retrieval path reads
  the hosted Sapience knowledge store, not this local vault at all" means the local vault
  `--auto` maintains is already not read by anything else.

**Recommendation**: state this capability loss explicitly and plainly in the plan (the operator
has already ruled the extension out, so this does not block the deletion), rather than letting the
README's "retargeted" framing imply nothing is actually lost. If `--revise`'s correlation logic or
`--learn`'s retroactive-sweep logic is still wanted, that is new-feature work for a future record
against `/telemetry` or the hosted store directly — not something 706 builds.

### Load-Bearing Cross-Extension Dependency: Email Extension Stage 7 Harvest (not named by the dispatch)

The email extension's `skill-email-cleanup/SKILL.md` Stage 7 ("Harvest", opt-in, already built —
backed by a live script, `agent-system/extensions/email/scripts/email-preference-harvest.sh`)
writes sender/domain-aggregated preference memories into `.memory/10-Memories/MEM-email-pref-
*.md` using **Bash heredoc/jq directly — never a `skill-learn`/`/learn` dispatch** (SKILL.md Step
7 is explicit about this). So there is no *runtime* code dependency on the memory extension. But
Stage 7's own text repeatedly cites `skill-learn/SKILL.md` as the **specification** it follows:
"the body template from `skill-learn/SKILL.md`'s Namespace-Scoped Tally-Arithmetic subsection,"
"per `skill-learn/SKILL.md`'s Exact-Key Dedup for Reserved Namespaces," and "skill-learn's
retained fuzzy path, §4.2" for near-miss suggestions.

Cross-checking against the email extension's own design doc
(`context/project/email/design/email-to-memory-preferences.md`), most of this content is **already
duplicated there** and does not need migrating:
- §4.1-4.3 (exact-key dedup short-circuit, near-miss-as-suggestion-only, CREATE/EXTEND/UPDATE
  operation mapping) and §3.2/§3.5 (tally model, memory body template) are fully restated in the
  design doc on their own terms.
- §4.4 (batch index regeneration) is also independently stated there.

**One genuine gap remains**: the design doc's §4.2 says "the existing fuzzy search still runs as a
suggestion" for a near-miss (e.g. flagging `email/preferences/gmail/mail.foo.com` as a near-miss
of `email/preferences/gmail/foo.com`) but does not restate *how* — the actual keyword-overlap
algorithm (`skill-learn/SKILL.md`'s Key Term Extraction / Overlap Scoring / Memory Search
sections) is cited by reference only, not duplicated. Deleting `agent-system/extensions/memory/`
wholesale orphans this one piece of specification with no home.

**Recommendation for the plan**: either (a) migrate the Overlap Scoring / Key Term Extraction
algorithm detail (a small, self-contained section) into the email extension's own design doc or a
new sibling file before/as part of this deletion, so Stage 7's near-miss suggestion step keeps a
resolvable specification, or (b) make an explicit, documented decision to drop or simplify the
near-miss-suggestion feature (e.g., a plain substring/domain-prefix check instead of generic
keyword overlap) as part of this deletion, stated as a deliberate behavior change rather than a
silent breakage. Either way this is in-scope for 706 under "any citation that exists only because
the memory extension existed" — it is not optional reference hygiene, because an agent executing
Stage 7 after deletion with no fix would hit an unresolvable citation mid-procedure.

A second, smaller finding in the same area: `context/standards/task-reference-exemptions.md`
(core) makes an "empirically verified" claim that `.memory/**` writes go through the `Write` tool
(hence are covered by `validate-no-task-references.sh`'s PreToolUse gate), citing `skill-learn`
as the example. Once `skill-learn` is deleted, the *remaining* `.memory/**` writer (email's Stage
7, which explicitly uses Bash/jq, not Write/Edit) is **not** covered by that gate — the
"empirically verified" claim becomes actively wrong, not just stale. Recommend this file's
paragraph be corrected to either name the Bash/jq write path's actual (non-)coverage, or drop the
"empirically verified" framing if it can no longer be verified against any live writer.

### `memory-nudge.sh`: a core hook that exists solely to advertise `/learn` (not named by the dispatch)

`agent-system/extensions/core/hooks/memory-nudge.sh` is a Stop-event hook, registered
unconditionally in core's own `merge-sources/settings-hooks.json`, `root-files/settings.json`, and
`manifest.json`'s `hooks` array (line ~573) — i.e. it runs in **every** repo using this
agent-system, independent of whether the memory extension is loaded. Its entire function is
pattern-matching lifecycle-completion messages and emitting `"[memory] Task $TASK_NUM lifecycle
step completed. Consider: /learn --task $TASK_NUM"` (or the task-less variant). There is no other
purpose in the file.

Once `/learn` is deleted, this hook has nothing left to nudge toward — it is not a stale citation
to repoint, it is a mechanism whose entire reason for existing is gone. Repointing it to nudge for
some other command would be inventing new scope; the honest fix is removal: the hook file itself,
plus its three registration sites (`manifest.json` hooks array, `merge-sources/settings-
hooks.json`, `root-files/settings.json`). This is squarely "a citation that exists only because
the memory extension existed," just at the scale of an entire file rather than a sentence.

### `memory_candidates` Disposition — a second stranded-evidence question the dispatch does not name

The dispatch explicitly flags one stranded-evidence backlog (320 `conclusion_proposal_recorded`
events for the `--meta` consumer) and demands an explicit disposition ruling. Research for this
record surfaced a structurally identical, and larger, second case that the dispatch's "measured
2026-11-24" pass did not catch:

- Every research and implementation agent (including this one, per this very dispatch's own
  Stage 5 "Emit Memory Candidates" instruction) emits a `memory_candidates` array into
  `.return-meta.json`. `orchestrator-postflight.sh` (Stage 7c) and `skill-base.sh`'s
  `skill_propagate_memory_candidates` append these into `state.json`'s
  `active_projects[].memory_candidates`.
- The field's documented consumers are exactly two: `/distill --learn`'s retroactive batch sweep
  (deleted by this record) and an "archive-time harvest" attributed to `/todo` in
  `return-metadata-file.md` line 574 ("consumed by `/todo` during archival"). **This second
  consumer does not appear to exist in live code** — `commands/todo.md`, `generate-todo.sh`, and
  `todo-archival-reference.md` contain zero references to `memory_candidates` or any harvest
  logic. (This inconsistency predates and is independent of this deletion; flagged here because
  it changes the disposition math — if `/todo` never actually consumed this field, `/distill
  --learn` was arguably always the *only* consumer, not one of two.)
- **Scale, measured directly**: 504 of 600 archived task directories carry a non-empty
  `memory_candidates` array in their own `.return-meta.json`, totaling **1,189** individual
  candidates. (This count is a direct `.return-meta.json` file scan across every entry currently
  under `specs/archive/*/`; it is not an estimate.) `state.json`'s own `active_projects[]` entries
  currently carry zero `memory_candidates` — the live mirror and the archived-file totals diverge,
  consistent with archival not carrying the array forward into `state.json` (a second, narrower
  inconsistency worth noting but not resolving here).
- Unlike the 320 `conclusion_proposal_recorded` events (a closed historical backlog once the
  prose repoint lands), `memory_candidates` emission is **ongoing and growing** — every future
  research/implementation dispatch keeps adding to a field with zero consumers the moment
  `/distill --learn` is deleted, including this dispatch's own emission at Stage 7 below.

**Recommendation**: the plan must rule on this explicitly, with the same seriousness as the
320-events question:
1. Whether to retire `memory_candidates` emission going forward (editing the "Stage 5: Emit
   Memory Candidates" instructions in `general-research-agent.md`, `general-implementation-agent.
   md`, and `planner-agent.md`, plus the propagation code in `skill-base.sh` and
   `orchestrator-postflight.sh`, plus the schema documentation) — a change to several agent
   contracts and core scripts, plausibly too large for this record's deletion-plus-citation-repoint
   scope, and a strong candidate to recommend as its own follow-up record rather than build here.
2. Whether the existing 1,189-candidate historical backlog is worth a one-off harvest before the
   consumer disappears, or should be marked consumed-without-action, mirroring option (b) of the
   320-events question.
3. At minimum, this record should correct `return-metadata-file.md` line 574's claim that `/todo`
   consumes this field during archival (apparently untrue in live code) regardless of what else is
   decided, since that line is actively misleading independent of this deletion.

This finding is reported, not resolved — building a new consumer or a retirement migration is
new-feature/schema-change work, not reference hygiene, and belongs in the plan's decisions and
likely in a recommended follow-up task rather than in this record's own implementation.

### `state.json`'s `memory_health` Field

Re-verified all three citations the dispatch names:
- `context/schemas/state-schema.json` line 83: full `memory_health` object schema, described as
  "maintained by `/distill`."
- `context/reference/state-management-schema.md` line 72: matching prose description. Line 623
  (`build_errors`' own description) cross-references `memory_health.last_distilled` as an analogy
  for the nullable-field pattern — this cross-reference must be edited too if the field is
  removed, independent of the field's own three lines.
- `specs/state.json`'s live `memory_health` object: `last_distilled: 2026-09-18`,
  `distill_count: 3`, `total_memories: 8`, `health_score: 100`, `status: healthy` — confirmed
  stale and now writer-less.
- **Not named by the dispatch, found during verification**: `validate-state.sh`'s
  `KNOWN_TOP_LEVEL_FIELDS` array (line ~857) hardcodes `memory_health` as a known top-level field,
  and `test-validate-state.sh` runs an explicit "Schema-to-validator drift test" (line ~1973)
  asserting `state-schema.json`'s property-key set and this array stay byte-equal. **This
  confirms `test-validate-state.sh` is the suite that owns `state-schema.json` validation** (the
  dispatch's own open question) — any schema change here must also update
  `KNOWN_TOP_LEVEL_FIELDS` or the drift test fails.
- Precedent exists for a clean field retirement: `scripts/migrate-state-legacy-fields.sh`
  retired three prior dead top-level fields (`artifacts`, `metadata`, top-level `last_updated`)
  with a no-information-loss stdout record before writing, via a deployed `state-write.sh`. This
  is a reusable model if the plan chooses removal over leave-as-inert.

**Recommendation**: present both options (remove with a migration modeled on
`migrate-state-legacy-fields.sh`'s precedent; or leave as inert/historical with the schema
description amended to say so) and let the plan choose — the dispatch already asks for this
ruling explicitly, and a stale-but-harmless field left honestly documented as historical is a
legitimate choice.

### `validate-context-budgets.sh`'s `dlc_direct_commands`

Confirmed live at line 367: `'["/review","/task","/todo","/refresh","/fix-it","/learn","/distill",
"/literature","/project-overview","/tag","/slice","/cite"]'`. Both `/learn` and `/distill` are
still present and must be removed from this array as part of the deletion.

### `sweep-invalidated-claims.sh` Header Comment

Confirmed at line 27: the comment names "`/distill --learn`'s retroactive batch sweep against the
hosted knowledge store" as the mechanism performing the "positive direction" (a finding already
recorded reaching a sibling task that would otherwise rediscover it). Since the prior Finding
above establishes `/distill --learn` has **no successor** anywhere in the system, the honest
repoint here is **not** "name the new mechanism" (there is none) but **state plainly that nothing
currently performs this positive-direction propagation** — matching the dispatch's own fallback
instruction ("or state plainly that nothing does").

### Surviving Citations Requiring Repoint (outside `agent-system/extensions/memory/`)

Beyond the three items the dispatch names explicitly (`memory_health`, `dlc_direct_commands`,
`sweep-invalidated-claims.sh`), a corpus-wide search for `skill-distill`, `skill-learn`,
`/distill`, `/learn`, and "memory extension" outside `agent-system/extensions/memory/` surfaced:

- **`agent-system/extensions/books/context/project/books/patterns/books-revise-submode.md`**
  (lines 13, 23) — cites "`distill-revise-submode.md` (the watermark mechanism), in the memory
  extension's own pattern directory" as a structural model, and "This is the same rule that
  governs `/distill --revise` and `/telemetry --meta`." Task 684 already fixed this file's one
  `--meta` occurrence; these two remaining citations are to `/distill --revise` (being deleted) and
  survive specifically because the memory extension exists — in this record's scope.
- **`agent-system/extensions/core/context/guides/manifest-routing-schema.md`** line 240 — a live
  routing-table row `| memory | skill-learn | learn-agent | ... |` documenting the manifest
  routing schema using `memory` as a worked example. Needs either removal of the row or
  substitution with a still-live example extension.
- **`agent-system/extensions/literature/agents/literature-agent.md`** line 16 — "Direct-execution
  pattern (like `/distill`, `/fix-it`, `/refresh`)" — a comparison citing `/distill` as an example
  of the direct-execution architecture; trivially fixed by dropping `/distill` from the list
  (`/fix-it`, `/refresh` remain valid examples on their own).
- **`agent-system/extensions/core/context/standards/task-reference-exemptions.md`** (~line 103) —
  covered above (Load-Bearing Cross-Extension Dependency finding); needs correction beyond a
  simple repoint since its empirical claim becomes actively wrong, not just stale.
- **`agent-system/extensions/core/docs/guides/creating-extensions.md`** line 1026 and
  **`agent-system/extensions/core/scripts/context-reachability.sh`** line 125 and
  **`agent-system/extensions/core/scripts/lib/task-reference-patterns.sh`** line 66 — each makes a
  passing illustrative or descriptive reference to "the memory extension" (topic-taxonomy
  example; a comparison about `history.jsonl` granularity; a note that `.memory/` is "the vault
  root the memory extension declares in its manifest"). None of these three is operationally
  load-bearing — `.memory/` the directory survives physically regardless of the extension's
  deletion (it is deployed data, not source-store code, and email's Stage 7 still writes there) —
  but each sentence should be reworded to not attribute the directory's existence to an extension
  that no longer exists in the source store.
- **`agent-system/extensions/cslib/skills/skill-pr-review-research/SKILL.md`** and
  **`skill-pr-review-implementation/SKILL.md`** (Stage 7a in both) — both instruct logging
  `memory_candidates` "for `/learn --task N` to harvest later." Given the Findings above
  establish `memory_candidates` has no live consumer regardless of this deletion (a pre-existing
  condition this deletion simply makes undeniable), these two mentions should be corrected to not
  promise a specific harvesting command that will not exist — phrase generically ("logged for
  later harvest; see `memory_candidates` field disposition") pending the broader ruling above,
  rather than naming a specific dead command.
- **`agent-system/extensions/core/scripts/tests/test-validate-no-task-references.sh`** line
  204/206 — a `/learn --task 142` fixture testing the task-reference-exemption lint's category 6.
  This is a pure test fixture exercising generic `--task N` pattern handling; it continues to pass
  regardless of whether `/learn` exists as a real command (the lint does not verify command
  existence). Low priority — optional cosmetic swap to a still-live command, not required for
  correctness.
- **`agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh`** — contains
  `/distill` purely as the lint's own illustrative self-documentation (already classified and
  explicitly exempted by task 684's own residual-classification, category 8: "the lint's own
  worked examples, not corpus content needing a fix"). No action needed here; named only to avoid
  re-litigating something 684 already settled.

### `agent-system/extensions/README.md` Table Row

Confirmed at line 40: `| memory | - | Learning and knowledge management | [README](memory/
README.md) |`. This row must be removed as part of the deletion — the dispatch's Verification
section correctly names `lint-extension-readme-table.sh` as the check that asserts on this table.

## Recommendations

1. **Migrate, don't just delete, the email Stage 7 near-miss-suggestion specification** (Overlap
   Scoring / Key Term Extraction algorithm from `skill-learn/SKILL.md`) into the email extension,
   or explicitly simplify/drop that sub-feature as a documented behavior change — this is the one
   place a pure delete-and-repoint approach would leave a live feature unspecified.
2. **Remove `memory-nudge.sh`** and deregister it from all three sites (`manifest.json` hooks
   array, `merge-sources/settings-hooks.json`, `root-files/settings.json`) rather than repointing
   it — there is no successor nudge target.
3. **Rule on `memory_candidates` disposition** with the same rigor the dispatch demands for the
   320 `conclusion_proposal_recorded` events — likely as a recommended new/sibling task for the
   emission-retirement half (touches three agent contracts plus core scripts), with at minimum a
   correction to `return-metadata-file.md` line 574's inaccurate `/todo`-consumes-it claim done
   here regardless.
4. **Repoint, in this record**: `books-revise-submode.md` (remaining `/distill --revise` and
   "memory extension's own pattern directory" citations), `manifest-routing-schema.md` line 240,
   `literature-agent.md` line 16, `task-reference-exemptions.md`'s empirical-coverage paragraph
   (correct, not just reword), `creating-extensions.md` line 1026, `context-reachability.sh` line
   125, `task-reference-patterns.sh` line 66, both `skill-pr-review-*` Stage 7a mentions,
   `sweep-invalidated-claims.sh`'s header comment (state plainly no mechanism performs the sweep),
   `validate-context-budgets.sh`'s `dlc_direct_commands`, and `agent-system/extensions/README.md`'s
   table row.
5. **Rule on `memory_health`** (remove-with-migration vs. leave-as-inert) and, if removing, update
   `validate-state.sh`'s `KNOWN_TOP_LEVEL_FIELDS` and `state-management-schema.md` line 623's
   cross-reference in the same change — `test-validate-state.sh`'s drift test will otherwise fail.
6. **State the `/learn` and `/distill --revise`/`--learn` capability losses plainly** in the plan's
   own prose (per the dispatch's instruction and the Findings above) rather than letting the
   README's "retargeted" framing stand uncorrected as the final word.
7. **Verification order**: redeploy before running `verify-touched.sh`/the full gate suite, per
   the dispatch's own correct warning that `verify-touched.sh` resolves `run-all.sh` from the
   deployed `.claude/` mirror in preference to the source store.

## Decisions

- **Division of labor with task 684 adopted as stated in the dispatch, confirmed correct by
  684's actual completed scope**: 684 owns the generic sweep and lint (done); 706 owns the
  deletion plus every citation that survives only because the memory extension exists, including
  citations 684 could not yet have touched (`/distill --revise` references, since `--revise` was
  still live when 684 landed).
- **`/learn`'s capability gap is real and should be reported, not silently dropped** — bulk
  file/directory ingestion with dedup/classification has no hosted-store successor.
- **`/distill --revise` and `--learn` are also genuinely unique capabilities with no successor** —
  this goes beyond what the dispatch named for `/learn` alone, and should be stated with equal
  honesty in the plan.
- **The email Stage 7 dependency is load-bearing and must be migrated, not deleted outright** —
  this is the one item in this research that changes the deletion from "pure reference hygiene"
  to "reference hygiene plus one small, scoped content migration."
- **`memory_candidates` disposition is a second stranded-evidence question of comparable or
  greater weight to the dispatch's named 320-events question**, newly surfaced by this research
  and not safe to leave unaddressed by the plan.

## Risks & Mitigations

- **Risk**: deleting the extension before migrating the email Stage 7 near-miss specification
  silently breaks an opt-in-but-live feature the next time it is exercised. **Mitigation**:
  sequence the migration (or the explicit simplification decision) as a phase *before* the
  `rm -rf`, with its own verification (the design doc's §4.2 citation resolves to a real location).
- **Risk**: treating `memory_candidates` as out-of-scope and leaving it silently un-ruled repeats
  exactly the failure mode the dispatch is trying to close for `conclusion_proposal_recorded`.
  **Mitigation**: the plan states a disposition explicitly, even if the chosen disposition is
  "defer to a new task" — silence is the one option this report rules out.
- **Risk**: a schema change to `memory_health` without updating `validate-state.sh`'s
  `KNOWN_TOP_LEVEL_FIELDS` fails the drift test in `test-validate-state.sh`. **Mitigation**: land
  both files in the same phase/commit if removal is chosen.
- **Risk**: `verify-touched.sh` run before redeploy silently tests the stale deployed mirror
  (dispatch's own named risk, re-confirmed). **Mitigation**: redeploy before the pre-landing gate
  pass, or run suite files directly against the source store.

## Context Extension Recommendations

None — this is a meta task; the findings above (email-extension migration need, the
`memory_candidates` disposition gap) are recorded as Decisions/Recommendations for the plan
rather than as new `.claude/context/` documentation gaps.

## Appendix

### Search queries / commands used

- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh` (freshness precheck, result: FRESH)
- `python3 -c "import json; ..."` against `.claude-extensions.json` and `specs/state.json` to
  resolve `source_dir` paths and task 684/390/706 status and dependency edges
- `find`/`grep -rn` over `agent-system/extensions/memory/` for full file inventory
- `grep -rn "distill\|telemetry --meta"` against the three core files 684 claims to have fixed, to
  re-verify live
- `grep -rln "skill-distill\|skill-learn\|/distill\b\|/learn \|/learn\"\|memory extension"` across
  `agent-system --include=*.md --include=*.json --include=*.sh`, excluding
  `agent-system/extensions/memory/`, to find surviving citations (this is the search pattern
  underlying the "Surviving Citations Requiring Repoint" section's enumeration; it is not asserted
  as exhaustive — a narrower or differently-shaped second pattern, e.g. a plain `/distill` or
  `/learn` without the trailing-space/quote anchors used above, could surface additional hits not
  captured here)
- `grep -n "memory_health"` against `state-schema.json`, `state-management-schema.md`,
  `validate-state.sh` (including the `KNOWN_TOP_LEVEL_FIELDS` array and the drift-test comment)
- Direct `.return-meta.json` scan across all 600 `specs/archive/*/` directories via a small shell
  loop with a `python3 -I`-equivalent per-file `json.load`, to produce the 504-task/1,189-candidate
  `memory_candidates` figure
- `grep -rln "memory_candidates"` against `agent-system/extensions/core/skills/` and
  `agent-system/extensions/core/scripts/` to trace the field's writers (`orchestrator-
  postflight.sh`, `skill-base.sh`) and absence of readers in `/todo`'s own files

### References

- `specs/archive/684_sweep_stale_command_and_submode_references/summaries/
  01_sweep-stale-command-references-summary.md` — sibling sweep's completed scope
- `agent-system/extensions/memory/README.md`, `manifest.json`, `commands/distill.md`,
  `commands/learn.md`, `skills/skill-learn/SKILL.md`,
  `context/project/memory/patterns/distill-revise-submode.md`,
  `context/project/memory/patterns/distill-learn-submode.md`
- `agent-system/extensions/email/skills/skill-email-cleanup/SKILL.md` (Stage 7), `agent-system/
  extensions/email/context/project/email/design/email-to-memory-preferences.md`
- `agent-system/extensions/core/hooks/memory-nudge.sh`,
  `agent-system/extensions/core/merge-sources/settings-hooks.json`,
  `agent-system/extensions/core/root-files/settings.json`
- `agent-system/extensions/core/context/formats/return-metadata-file.md` (lines 516-592,
  `memory_candidates`/`sapience_notes` field definitions)
- `agent-system/extensions/core/scripts/validate-state.sh`,
  `agent-system/extensions/core/scripts/tests/test-validate-state.sh`,
  `agent-system/extensions/core/scripts/migrate-state-legacy-fields.sh`
