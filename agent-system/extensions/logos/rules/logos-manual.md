---
paths: ["typst/**/*.typ"]
---

# Logos manual house rules

A `.typ` file under a `typst/` directory whose own `STYLE.md` adopts this house style. Full
detail, rationale, and compliant/non-compliant examples for every rule below live under
`context/project/logos/` — see `context/project/logos/README.md` for the navigation index and
the authoritative rule inventory. This file is the condensed, self-sufficient restatement that
reaches a `typst` dispatch with no discovery step.

## Writing style (`standards/writing-style.md`)

- L1 Semicolons: only after a colon in the same sentence.
- L2 Colons: introduce a display/list/specifying clause; at most one per sentence.
- L3 Dashes: an em dash, unspaced, at most one per paragraph; an en dash only for a range.
- L4 Footnotes: none — use a `remark` or the appendix instead.
- L5 Sentence length: at most 40 words (an inline formula counts as one word).
- L6 One sentence per source line.
- L7 Paragraph structure: one job per paragraph, at most six sentences.
- L8 Topic sentence: the first sentence states the paragraph's point, readable alone.
- L9 Person and tense: present tense; never "I"; "we" only with write/call/say/read/abbreviate;
  never "will"/"shall" of later content.
- L10 No filler or hedging phrases.
- L11 No direct questions.
- L12 No announcements ahead of a definition, result, or section.
- L13 No restatement or summary; apply the deletion test.

## Statement environments (`standards/statement-environments.md`)

- L14 The decision procedure: `definition`, `notation`, `convention`, `theorem`, `proposition`,
  `corollary`, `lemma`, `example`, `remark` — nine kinds, chosen by the first "yes" among seven
  questions. **`axiom` is deliberately omitted** (matches the live corpus; state the omission,
  never add the environment silently).
- L15 Label scheme: `ch:`, `sec:`, `app:`, `def:`, `not:`, `conv:`, `thm:`, `prop:`, `cor:`,
  `lem:`, `ex:`, `rem:`, `fig:`/`tab:`/`eq:`, and `prf:` + the statement's own label.
- L16 One counter per chapter, shared by all nine environments, restarting each chapter.
- L17 Titles required on `definition` and `theorem`; no first-line indent inside any environment.

## Proofs in the appendix (`standards/proofs-in-appendix.md`)

- L18 No proof, sketch, or lemma outside `appendix/`.
- L19 Every `theorem`/`proposition`/`corollary`/`lemma` has a label and exactly one `#proof-of`.
- L20 At most two sentences of stated reason after a result, never a proof step.

## Ordering and references (`standards/ordering-and-references.md`)

- L21 No technical term before its one defining occurrence (scanned backward across chapters).
- L22 No forward reference of any kind, outside the proof pointer and a Lean pointer.
- L23 `#gloss(...)` is the one escape mechanism for a term ahead of its definition — never a
  fixed exemption list.
- L24 Reference only through a label (`@kind:slug` or `#ref(<kind:slug>)`), never a hand-typed
  number.
- L25 The introduction alone may describe (never promise) later content and use a term ahead of
  its definition.

## Tables and figures (`standards/tables-and-figures.md`)

- L26 Table size (advisory): more than six body rows or four columns of prose cells should be
  prose or displayed clauses instead.
- L27 Figure/table labels: `fig:`/`tab:`; uncaptioned tables take no number.
- L28 No reference to a figure or table before it appears.

## Manual structure (`standards/manual-structure.md`)

- L29 Chapter/section/appendix hierarchy on one heading counter, split by `#show: appendix`.
- L30 Exactly one `#import`/`#let`/`#set`/`#show` line per chapter or appendix file:
  `#import "../template.typ": *`.
- L31 The main file holds only metadata and `#include` lines; `terms.typ` is the one registry.

## Notation (`standards/notation.md`)

- L32 One macro per notion.
- L33 Every notation `#let` has `// introduced: <label>` directly before it; no use before that
  label.
- L34 A notion shared by more than one manual lives in the shared notation file, imported, not
  redefined.

## Terminology (`standards/terminology.md`)

- L35 Five reserved words, in their one sense each: "interpretation"/"interpret",
  "signature", "first-order", "refer"/"denote", "model".
- L36 Term registry: every `terms.typ` entry has exactly one `#defterm` and a label on exactly
  one element.

## Lean citation (`standards/lean-citation.md`)

- L37 `#leansrc("Module", "name")` (block) and `#leanref("name")` (inline); literal strings on
  one line.
- L38 `correspondence.typ`: one entry per statement, status `proved`/`defined`/`differs`/`none`.
- L39 Every Lean pointer resolves to exactly one declaration, or the full name is required.

## The seven-pass revision protocol (`standards/revision-protocol.md`)

- L40 Order -> Terminology -> Environments -> Lean citation and tables -> Sentences and
  punctuation -> Insight -> Cuts, restarting at pass 1 after any revision.

## Overrides of the `typst` extension (`standards/typst-overrides.md`)

- L41 Five overrides, by this extension's own rule number: no proof-after-statement (overridden
  by L18), no informal previews (by L22/L25), no chapter outline (by L22), no end-of-section
  summary (by L13), no exercises section (no replacement rule).

## The nine mechanical lints

`imports`, `semicolons`, `proof-placement`, `lean-names`, `term-order`, `notation-order`,
`forward-refs`, `missing-proofs`, `term-registry` — run via
`bash .claude/scripts/logos-manual-lint.sh --doc NAME [--root DIR] [--only LIST] [--report]`.
Every rule not named above as mechanical is `by-the-reader`.
