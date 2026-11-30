# Research Report: Add /reconcile Command to the Books Extension

- **Task**: 383 - Add /reconcile command to books extension
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T00:00:00Z
- **Effort**: medium (one command file, one direct-execution skill, two small registration edits)
- **Dependencies**: None for this task; a sibling task (lifecycle-hook/write-guard adjudication) is serialized *behind* this one, not a dependency of it
- **Sources/Inputs**:
  - Codebase: `agent-system/extensions/books/**` (source store; the edit target)
  - Codebase: `agent-system/extensions/core/docs/guides/creating-commands.md`, `docs/templates/command-template.md`
  - Codebase: `agent-system/extensions/core/skills/skill-fix-it/SKILL.md`
  - Codebase: `/home/benjamin/Projects/Logos/Verification` (the consuming repository; `books/tool/book-health.sh`, `books/tool/docs-stage.sh`, `.claude-extensions.json`, deployed `.claude/`)
  - `.claude-extensions.json` (source_dir resolution)
- **Artifacts**: this report
- **Landing Target**: `agent-system/extensions/books/commands/reconcile.md`, `agent-system/extensions/books/skills/skill-books-reconcile/SKILL.md`, `agent-system/extensions/books/manifest.json`, `agent-system/extensions/books/EXTENSION.md` — all in the source store, followed by a redeploy

## Executive Summary

- The dispatch's scope item 4 names a wrong file: `agent-system/extensions/books/merge-sources/claudemd.md` does not exist and never did. Only `core` and `literature` use a `merge-sources/` directory; every other extension, including `books`, keeps a single `EXTENSION.md` at its root (`manifest.json`'s `merge_targets.claudemd.source` confirms `"EXTENSION.md"`). The Commands table and Skill-Agent Mapping table both live in `agent-system/extensions/books/EXTENSION.md`.
- `books.md` (the `/book` command) already anticipated this exact task at its line 13-19: it names "the already-scoped, not-yet-built reconciliation work for the `books` extension (a planned command, a lifecycle postflight hook, and a write guard...)" and explicitly says no definition file exists yet. Once `reconcile.md` lands, that comment becomes stale and should be updated to point at the real command rather than describe it as unbuilt — a necessary follow-on edit, not optional cleanup.
- `skill-books-review` is confirmed as the correct in-extension precedent (per the dispatch's own scope item 2): a frontmatter with **no `Agent` tool**, `AskUserQuestion` reachable only because every interactive gate runs in the lead session, and a shared skeleton (edge-case checks -> candidate identification -> dry-run -> interactive selection -> execution -> log entry) that `skill-books-reconcile` should reuse in simplified form.
- The two underlying probes have an invocation-scope mismatch the dispatch does not resolve: `books/tool/book-health.sh --json` is corpus-wide (optionally filtered by `ROOT...`), while `books/tool/docs-stage.sh BOOK_DIR [--repo-root PATH]` is single-book. `/reconcile` must decide its own invocation shape (corpus-wide with one `docs-stage.sh` call per discovered book, vs. single-book) — this is an open design question for the plan phase, with a recommended default below.
- Unlike `/books --revise` (which filters an append-only observation log against a stored watermark), both probes report **live, re-computed state** with no accumulation. `/reconcile` therefore needs no watermark/cursor file — each run reports the complete current drift picture, a genuine simplification relative to its stated precedent.
- A separate task (task_number 384 in this task's own `specs/TODO.md`, out of this task's scope) is already serialized behind this one to adjudicate whether a lifecycle postflight hook and/or write guard belong alongside `/reconcile`; this task builds the command and skill only, per its own `SCOPE` section.

## Context & Scope

This task adds a new `/reconcile` command (and its backing direct-execution skill) to the
`books` extension's source store, aggregating two already-built, strictly read-only probes
(`books/tool/docs-stage.sh --json`, `books/tool/book-health.sh --json`) into one report, then
interactively proposing follow-up tasks for whatever drift the aggregation surfaces. The probes
themselves, the write-boundary (neither probe gains a write path), and the "no committed
reconciled record" constraint are settled by the dispatch's `CONFIRMED BEHAVIOR DECISION` and
are not re-litigated here. This research instead verifies the starting facts the dispatch
recorded (several of which are 51 days stale), locates the exact precedents to model the new
files on, and resolves the file-path and invocation-scope questions the dispatch leaves open.

The `books` extension's source store is `agent-system/extensions/books/`
(`.claude-extensions.json`'s `source_dir`, confirmed against the consuming repository
`/home/benjamin/Projects/Logos/Verification`, whose own `.claude-extensions.json` resolves
`extensions.books.source_dir` to this exact path). This nvim-config repository does not itself
load the `books` extension (`.claude-extensions.json` has no `books` key here); Logos/Verification
is the live consumer and the right place to verify a deploy/acceptance run.

## Findings

### Codebase Patterns

**Command shape to model on (`books.md`, per the dispatch's own instruction).** `/books` has no
`argument-hint`/`allowed-tools` in its frontmatter at all — just a `description:` line — because
it is a thin, flag-parsing-only Layer-2 file that delegates everything to
`skill-books-review (direct execution)`. It documents two sub-modes with a dispatch table,
a Read-Only-vs-Mutating-at-a-glance table, and explicit `<workflow_execution>`/`<error_handling>`/
`<state_management>` blocks naming every file read and written. `reconcile.md` has only one mode
(no `--review`/`--revise` split), so it should keep the same skeleton minus the sub-mode dispatch
step, with its own Reads/Writes table.

**Skill shape to model on (`skill-books-review/SKILL.md`, per scope item 2).** Frontmatter:
`allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion` — deliberately **no `Agent` tool**,
stated explicitly in prose: `AskUserQuestion` is not reachable from a dispatched subagent on this
harness (measured), so every interactive gate must execute in the lead session that invoked the
command. The file documents a seven-step "Shared Sub-Mode Skeleton" (edge-case checks, candidate
identification, dry-run, interactive selection [mandatory stop], execution, watermark advance,
log entry) and delegates each sub-mode's actual content to an extracted pattern file
(`context/project/books/patterns/books-review-submode.md` / `books-revise-submode.md`) via a
one-line stub pointer, rather than inlining the logic. `skill-books-reconcile` has one mode, so
it can likely inline its own logic directly in `SKILL.md` rather than extracting a second-level
pattern file — but it should keep the no-`Agent`-tool constraint and the "every gate in the lead
session" discipline, since it proposes tasks exactly as `--revise` does.

**The two probes' exact JSON shapes** (read from `/home/benjamin/Projects/Logos/Verification`,
the consuming repository, since the scripts themselves are consuming-repo artifacts, not part of
this extension's source store):
- `books/tool/book-health.sh --json [ROOT]...`: corpus-wide, discovers every committed
  `book.cert.json` outside `books/tests/`/`typst/` via `git ls-files`, optionally narrowed by
  `ROOT...` (a filter on the *reported* list only — signal 8's used-by join always scans the
  unfiltered corpus). Emits `{"schema":1,"report":"book-health","roots":[...],"corpus":{"total":N,"reported":M},"signals":{...},"summary":{...}}`, where `signals` is keyed by the
  twelve `NN_signal_name` keys, each `{"status": "computed"|"unknown"|"struck"|"not_implemented", "value": ..., ["reason": ...], ["blocked_on": ...]}`.
- `books/tool/docs-stage.sh BOOK_DIR [--repo-root PATH]`: single-book only (one `book.toml`
  per invocation). Emits `{"schema":1,"stage":"docs","book":NAME,"document":{...},"document_bytes":{...},"component_bytes":{...},"absent":[...],"tier_compile":...,"names_resolved":...,"unknown":[five fixed names],"notes":[...]}`.
- Both scripts are confirmed, by reading their own header comments, to be exactly as the dispatch
  describes: read-only, stdout-only, build-free, no commit, no certifier run, no `docs-stage.sh`
  invocation triggered by `book-health.sh` (it only invokes `record-read-test.sh --json` and
  `evidence-run.sh --json --tier certify` as read paths).

**Decision 17's "reconciliation" is a different, heavier, unbuilt thing — a naming collision risk, not a scope conflict.** `context/project/books/standards/reconciliation-contract.md`
documents an eight-clause contract (book-convention Decision 17 clause 9) for an agent dispatch
that **rewrites `book.typ`** per stale/missing/orphaned guarantee, compiles every tier, and
prints (never runs) a signing invocation for a person to approve via
`books/tool/approve-guarantees.sh`. That contract is "well specified, unbuilt" and is NOT what
this task builds: the dispatch's `CONFIRMED BEHAVIOR DECISION` is explicit that `/reconcile` is
a read-only-probe aggregator plus an interactive task-proposer, not a `book.typ`-rewriting
dispatch, and that role distinction ("`/reconcile` is NOT a pure read-only passthrough... and
does NOT write a committed reconciled record") deliberately sits between `/certify` (pure
passthrough) and the unbuilt eight-clause contract. Both concepts legitimately share the English
word "reconciliation" inside the same extension, which is a real risk of a future reader
conflating them — addressed under Risks & Mitigations.

**`book.md` already names this exact task, in its own "Out of scope" section** (lines 13-19):
"full documentation reconciliation... is NOT performed by this command. It is owned by the
already-scoped, not-yet-built reconciliation work for the `books` extension (a planned command,
a lifecycle postflight hook, and a write guard — recorded as a move-vs-stay decision, not built
here; no definition file exists for it and none should be created to satisfy this mention)."
This confirms the three-part split (command / hook / write-guard) this task and its serialized
successor implement, and flags that `book.md` itself needs a follow-on edit once `reconcile.md`
exists (see Recommendations).

**Manifest registration is a two-array edit.** `manifest.json`'s `provides.commands` is currently
`["book.md", "certify.md", "books.md"]` and `provides.skills` is
`["skill-books-research", "skill-books-implementation", "skill-books-build",
"skill-books-certify", "skill-books-review"]`. Adding `"reconcile.md"` and
`"skill-books-reconcile"` to each array is the entire manifest change; no new `agents`,
`routing_agents`, `keyword_overrides`, or `observers` entry is implied by this task's scope (no
new agent is introduced, per scope item 2, and `/reconcile` is not task-type routed).

**EXTENSION.md's exact tables to extend** (verified by reading the live file in full):
```
### Skill-Agent Mapping
| Skill | Agent | Purpose |
|-------|-------|---------|
...
| skill-books-review | (direct execution) | `/books --review`/`--revise` convention health |
```
and
```
### Commands
| Command | Usage | Description |
|---------|-------|--------------|
...
| `/books` | `/books --review` / `/books --revise [--dry-run] [--verbose]` | ... |
```
A `/reconcile` row needs to land in both tables, following the existing column conventions.

**Verified-stale starting facts.** Two of the dispatch's "VERIFIED STARTING FACTS (2026-10-10)"
no longer match the live tree at research time (51 days later):
- The claim that `skills/` contains `skill-books-implementation-hard` and
  `skill-books-research-hard` is false in the source store today — `ls agent-system/extensions/books/skills/` shows exactly five directories (`skill-books-build`, `skill-books-certify`,
  `skill-books-implementation`, `skill-books-research`, `skill-books-review`), no `-hard`
  variants. Those `-hard` skill directories DO exist in the consuming repository's deployed
  `.claude/skills/`, so either they are generated at deploy time from the base skills (a
  mechanism this research did not locate and did not need to, since it is orthogonal to this
  task's scope) or the deployed tree there carries extra material beyond what this source store
  emits. This does not affect this task's edits, which touch none of the `-hard` skills.
- All other starting facts (the exact `commands/` listing, the two scripts' read-only/stdout-only
  headers, Decision 17's pre-relocation citation) were re-verified and hold.

### External Resources

Not applicable — this is a pure in-extension/in-repo convention-following task; no external
library or API research was needed.

## Decisions

- **The merge-source path in the dispatch's scope item 4 is corrected**: the Commands table and
  Skill-Agent Mapping table edits land in `agent-system/extensions/books/EXTENSION.md`, not a
  nonexistent `merge-sources/claudemd.md`. This is a factual correction to the dispatch, not a
  judgment call — `books` has no `merge-sources/` directory and its `manifest.json` names
  `EXTENSION.md` as the `claudemd` merge source.
- **No watermark/cursor file is needed for `/reconcile`**, unlike `/books --revise`'s
  `revise-log.json`. Both probes report live, re-computed state with no append-only accumulation
  to filter against, so each `/reconcile` run naturally reports the complete current drift
  picture rather than only "what's new since last run."
- **No new agent, no new `routing_agents`/`keyword_overrides`/`observers` entry** — confirmed
  consistent with scope item 2 and with `/books`/`/book`/`/certify`'s own direct-execution
  pattern; `/reconcile` is not task-type routed.

## Recommendations

1. **Author `commands/reconcile.md` on `books.md`'s skeleton** (frontmatter with just
   `description:`, a Purpose/Layer/Delegates-To block, an argument-parsing step, a
   workflow-execution block naming its single mode, an error-handling block, and a
   state-management Reads/Writes table) rather than the generic task-number `command-template.md`
   — `/reconcile` is not task-scoped and should not adopt GATE IN/session-ID machinery `/book`,
   `/certify`, and `/books` all likewise omit.
2. **Author `skills/skill-books-reconcile/SKILL.md` on `skill-books-review`'s frontmatter
   contract**: no `Agent` tool, `AskUserQuestion` present, every interactive step documented as
   executing in the lead session. Given `/reconcile` has a single mode (no sub-mode split), the
   plan phase should decide whether to inline the full flow in `SKILL.md` directly or extract one
   pattern file under `context/project/books/patterns/` — either is consistent with the
   extension's conventions; inlining is lower-overhead for a single-mode skill and matches
   `skill-books-build`/`skill-books-certify`'s own un-split shape more closely than
   `skill-books-review`'s split one.
3. **Resolve the invocation-scope question explicitly in the plan**: recommend `/reconcile`
   default to corpus-wide (no required argument), running `book-health.sh --json` once and
   `docs-stage.sh --json` once per book directory the same `git ls-files` corpus-discovery recipe
   yields (mirroring `book-health.sh`'s own method, so the two probes can never disagree about
   what the corpus is), with an optional `[ROOT]...` filter mirroring `book-health.sh`'s own
   convention. A single-book mode (`/reconcile <book-name>`, mirroring `/book`) is a defensible
   alternative but loses the cross-book view the two-probe combination makes possible, and a
   corpus default can still be narrowed per-book via `ROOT`.
4. **Write the aggregated report under the consuming repository's `specs/` tree**, mirroring
   `/books --review`'s own precedent path shape
   (`specs/books-evidence/reviews/{YYYYMMDD}-books-review.md`) — e.g.
   `specs/books-evidence/reconciliations/{YYYYMMDD}-reconcile.md` — rather than writing anything
   under `agent-system/**`, which is this extension's own source store and not a target for a
   consuming-repository artifact.
5. **Update `commands/book.md`'s "Out of scope" note (lines 13-19) once `reconcile.md` lands.**
   It currently asserts "no definition file exists for it and none should be created to satisfy
   this mention" — true today, false once this task lands. Point the note at the real
   `/reconcile` command and skill names instead, and keep the lifecycle-hook/write-guard half of
   the sentence pointing at the serialized successor task's adjudication rather than claiming it
   is unbuilt-and-unscoped (it is scoped, just not yet decided).
6. **Add `/reconcile` as a fourth consuming site of the non-blocking convention-version
   comparison** documented in `context/project/books/README.md`'s "Convention version pin and
   staleness comparison" section — the same one-line pointer `skill-books-review/SKILL.md` and
   its two sub-mode pattern files already carry, rather than a new copy of the five-step
   procedure.
7. **Name the Decision-17 distinction explicitly in `reconcile.md`'s own prose** (one or two
   sentences near its Purpose statement) — e.g. "not the eight-clause `book.typ` reconciliation
   contract of Decision 17 clause 9 (`context/project/books/standards/reconciliation-contract.md`),
   which remains unbuilt" — to pre-empt the naming-collision risk named in Findings and Risks.

## Risks & Mitigations

- **Naming collision with Decision 17's "reconciliation" contract.** A future reader (or a
  task created by `/reconcile`'s own interactive proposal step) could conflate this command with
  the unbuilt eight-clause `book.typ`-rewriting contract, which shares the same domain word and
  sits in the same extension. *Mitigation*: Recommendation 7 above; additionally, any task
  `/reconcile` proposes for drift it finds should cite the specific probe/signal that triggered
  it (e.g. "signal `09_guarantee_coverage_per_book` reports `unknown`"), never bare language like
  "reconcile book X" that could be misread as invoking the Decision-17 contract.
- **Both probes report many `unknown`/`not_implemented` signals today** (confirmed by reading
  `book-health.sh`'s own skeleton: several of the twelve signals are permanently `unknown`
  pending `book.record.json` adoption, which has zero real instances). `/reconcile`'s aggregation
  and its interactive proposal step must treat `unknown` as a distinct, non-actionable state —
  never silently promoted to a "drift" finding — mirroring both probes' own house convention
  ("an `unknown` is distinguishable from a zero"; "ABSENT DOCUMENTATION IS NOT A FINDING").
  Getting this wrong would make `/reconcile` propose spurious tasks against structurally-unbuilt
  machinery rather than real documentation drift.
- **Invocation-scope mismatch between the two probes** (corpus-wide vs. single-book) is left
  unresolved by the dispatch. If the plan phase does not settle this explicitly, an
  implementation could default to whichever scope is easiest to wire up rather than the one that
  best serves the "aggregate... into a single report" goal. *Mitigation*: Recommendation 3 is a
  concrete default with a stated rationale, not an open question to defer again.
- **This nvim-config repository does not load the `books` extension**, so "Deploy succeeds" from
  the dispatch's `ACCEPTANCE` section cannot be verified by deploying *this* repo — it must be
  verified in the consuming repository (`/home/benjamin/Projects/Logos/Verification`, confirmed
  to have `books` loaded with `source_dir` pointing back at this exact source store) or by a
  repo-independent manifest/schema lint. *Mitigation*: the implementation/verification phase
  should run its deploy-and-acceptance check against Logos/Verification (or an equivalent host
  with `books` loaded), not against this repository's own `.claude/` tree.

## Context Extension Recommendations

- **Topic**: `/reconcile`'s own eventual pattern/standard documentation.
- **Gap**: `context/project/books/` has no file yet describing the aggregation shape (what counts
  as "drift" across the two probes' combined signal set) independent of the command/skill
  implementation files this task creates.
- **Recommendation**: once the plan settles the invocation-scope and aggregation-shape questions
  this report raises, consider a short `context/project/books/patterns/reconcile-aggregation.md`
  (or an extracted sub-mode file under the skill, per Recommendation 2) documenting the aggregation
  rule by name, the same way `books-review-submode.md`/`books-revise-submode.md` do for `/books`'s
  two sub-modes — so a future second consumer of the aggregated signal set (e.g. the serialized
  lifecycle-hook task, if it rules "yes") has one place to cite rather than re-deriving the rule
  from the command/skill prose.

## Appendix

### Search queries / commands used

- `find . -maxdepth 3 -type d`, `ls commands/ skills/`, `cat manifest.json` in
  `agent-system/extensions/books/`
- `cat EXTENSION.md` (full read)
- `sed -n` reads of `commands/books.md`, `commands/book.md`, `commands/certify.md`,
  `skills/skill-books-review/SKILL.md`, `skills/skill-books-build/SKILL.md`,
  `skills/skill-books-certify/SKILL.md`
- `cat context/project/books/standards/reconciliation-contract.md` (full read)
- `sed -n` reads of `books/tool/book-health.sh` and `books/tool/docs-stage.sh` headers and tails
  in `/home/benjamin/Projects/Logos/Verification`
- `jq` reads of `.claude-extensions.json` in both this repository and
  `/home/benjamin/Projects/Logos/Verification`
- `find . -iname "*merge-source*" -o -iname "EXTENSION.md"` across
  `agent-system/extensions/*/` to confirm the `merge-sources/` vs. `EXTENSION.md` split
- `grep -n "specs/"` and the "Convention version pin and staleness comparison" section in
  `context/project/books/README.md` and `patterns/books-review-submode.md`

### References

- `agent-system/extensions/books/manifest.json`
- `agent-system/extensions/books/EXTENSION.md`
- `agent-system/extensions/books/commands/{book,books,certify}.md`
- `agent-system/extensions/books/skills/skill-books-review/SKILL.md`
- `agent-system/extensions/books/context/project/books/standards/reconciliation-contract.md`
- `agent-system/extensions/books/context/project/books/README.md`
- `agent-system/extensions/books/context/project/books/patterns/books-review-submode.md`
- `agent-system/extensions/books/context/project/books/patterns/books-revise-submode.md`
- `/home/benjamin/Projects/Logos/Verification/books/tool/book-health.sh`
- `/home/benjamin/Projects/Logos/Verification/books/tool/docs-stage.sh`
- `/home/benjamin/Projects/Logos/Verification/.claude-extensions.json`
- `agent-system/extensions/core/docs/guides/creating-commands.md`
- `agent-system/extensions/core/docs/templates/command-template.md`
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` (secondary precedent for
  interactive findings-to-tasks proposal, named by the dispatch alongside `/books --revise`)
