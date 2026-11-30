---
name: skill-books-reconcile
description: Aggregate docs-stage.sh --json and book-health.sh --json drift into one reconciliation report, then interactively propose follow-up tasks. Invoke for /reconcile command.
allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion
---

# Books Reconcile Skill (Direct Execution)

Direct execution skill paired with `/reconcile`. This file deliberately carries **no `Agent`
tool** in its frontmatter above, so no interactive gate below can be pushed into a dispatched
subagent — `AskUserQuestion` is not reachable from one on this harness (measured; the same
constraint `skill-books-review/SKILL.md` documents for itself). Every candidate presentation and
confirmation gate in this skill executes inline, in the lead session that invoked `/reconcile`.
Only the two bounded, non-interactive probe calls and the aggregation pass may ever be delegated.

**Not the Decision 17 `book.typ` reconciliation contract.** This skill aggregates two read-only
probes into a report and proposes follow-up tasks for a person to confirm. It is a different,
lighter thing from the book convention's eight-clause `book.typ`-rewriting contract
(`context/project/books/standards/reconciliation-contract.md`, Decision 17 clause 9), which
remains unbuilt. Every task this skill proposes cites the specific probe signal that triggered
it — never bare "reconcile book X" phrasing, which risks being misread as invoking that other,
unbuilt contract.

This skill has a single mode and executes inline without spawning a subagent for any of its
interactive steps.

## Invocation Shape

Corpus-wide by default, with an optional `[ROOT]...` filter mirroring `book-health.sh`'s own
convention:

1. One `books/tool/book-health.sh --json [ROOT]...` call. This call alone discovers the corpus
   (every committed `book.cert.json` outside `books/tests/`/`typst/`, via `git ls-files`,
   optionally narrowed by `ROOT...`).
2. One `books/tool/docs-stage.sh BOOK_DIR [--repo-root PATH]` call **per book directory** in that
   same discovered corpus — never a separately-derived book list. This keeps the two probes from
   ever disagreeing about what the corpus is: `docs-stage.sh` is single-book only, so the corpus
   list this skill feeds it is always the one `book-health.sh` itself just reported.

## Edge Case Checks

- Neither probe's binary is resolvable on `PATH`, or the corpus discovery returns zero books ->
  report this specific condition and return early. No report is written for an empty corpus.
- Run the non-blocking convention-version staleness comparison here (the same procedure
  `skill-books-review/SKILL.md`'s Shared Sub-Mode Skeleton step 1 performs) — see
  `context/project/books/README.md`'s "Convention version pin and staleness comparison" section
  for the full procedure; this is a pointer, not a restatement.

## Aggregation Rule

`book-health.sh --json` emits `{"schema":1,"report":"book-health","roots":[...],"corpus":{"total":N,"reported":M},"signals":{...},"summary":{...}}`,
where `signals` is keyed by the twelve `NN_signal_name` keys, each
`{"status": "computed"|"unknown"|"struck"|"not_implemented", "value": ..., ["reason": ...], ["blocked_on": ...]}`.

`docs-stage.sh --json` emits, per book,
`{"schema":1,"stage":"docs","book":NAME,"document":{...},"document_bytes":{...},"component_bytes":{...},"absent":[...],"tier_compile":...,"names_resolved":...,"unknown":[five fixed names],"notes":[...]}`.

The aggregation walks every book in the corpus and, for that book, joins its
`book-health.sh` signal set with its own `docs-stage.sh` call's `absent`/`unknown`/`notes` keys
into one per-book section of the report, under one report header carrying the corpus-wide
`book-health.sh` `summary`.

**`unknown` is a distinct, non-actionable state, never promoted to a drift finding.** Both
probes' own house convention holds here unchanged: "an `unknown` is distinguishable from a
zero" and "ABSENT DOCUMENTATION IS NOT A FINDING". A `book-health.sh` signal reporting
`"status": "unknown"` or `"status": "not_implemented"`, and a `docs-stage.sh` name appearing in
its own fixed five-entry `unknown` array, are both reported in the aggregated report's raw
signal listing for visibility, but neither is ever counted as drift and neither ever becomes a
candidate for the interactive proposal step below. Only a `book-health.sh` signal reporting
`"status": "computed"` with a value indicating a real gap (per that signal's own documented
semantics), or a concrete `docs-stage.sh` `absent`/`notes` entry, is drift.

## Write Boundary

Neither underlying probe gains a write path here, and this skill triggers no build and no
certifier run: `book-health.sh` and `docs-stage.sh` are invoked exactly as documented in their
own read-only/stdout-only/build-free headers, with no flag or wrapper that would make either one
write. The only file this skill writes is the aggregated report below. No committed reconciled
record is produced, and the eight-clause `book.typ` reconciliation contract of Decision 17
clause 9 is not implemented or invoked.

## Report Destination

`specs/books-evidence/reconciliations/{YYYYMMDD}-reconcile.md`, in the repository this skill
runs in (the consuming repository, never under `agent-system/**`) — mirroring `/books --review`'s
own `specs/books-evidence/reviews/` precedent path shape.

## Interactive Proposal (MANDATORY STOP)

After the aggregated report is written, present every drift finding (per the Aggregation Rule
above — never an `unknown`/`not_implemented` signal) via `AskUserQuestion`
(`multiSelect: true`), **in the lead session only**. No task is created without an explicit,
user-confirmed selection at this step.

Each proposed task's description cites the specific probe and signal (or `docs-stage.sh`
`absent`/`notes` entry) that triggered it — e.g. "signal `09_guarantee_coverage_per_book` reports
a gap", or "`docs-stage.sh` reports `absent: [...]` for book X" — never bare "reconcile book X"
phrasing. Task creation delegates to the `/task` primitive exactly as `/books --revise` and
`/fix-it` already do.

**Lead-session clause.** Every `AskUserQuestion` multiSelect, every per-candidate choice, and the
final confirmation gate execute in the lead session that invoked `/reconcile` — never inside a
dispatched subagent. `AskUserQuestion` is not reachable from a dispatched subagent on this
harness (measured). Only the two probe calls and the aggregation pass above may be delegated;
the proposal gate itself never is.

## Log Entry

Report the aggregated report's own path as this run's write. There is no watermark/cursor file
for `/reconcile` (unlike `/books --revise`'s `revise-log.json`): both probes report live,
re-computed state with no append-only accumulation to filter against, so each run reports the
complete current drift picture.
