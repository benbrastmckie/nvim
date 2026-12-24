# Manual structure

Rules L29 to L31.

## L29. Chapter, section, and appendix hierarchy

A manual's chapters are level-1 headings, its sections and subsections level-2 and level-3
headings, and its appendices level-1 headings placed after the one `#show: appendix` call in the
main file. Chapters are numbered 1, 2, ...; appendices A, B, ... on the same heading counter (see
`statement-environments.md` L16 for how the statement-environment counter tracks this).

- Why: one heading counter, split by the appendix marker, is what lets "Chapter 2" and "Appendix
  A" both resolve unambiguously from the same counter value, with no separate appendix-lettering
  bookkeeping to keep in sync by hand.
- Compliant: a main file that `#include`s its chapters in order, calls `#show: appendix` once,
  then `#include`s its appendix files.
- Non-compliant: an appendix file included before the `#show: appendix` call, or a `#show:
  appendix` call repeated in more than one place.
- Check: by-the-reader.

## L30. One import line per chapter or appendix file

A file under `chapters/` or `appendix/` has exactly one line that starts with `#import`, `#let`,
`#set`, or `#show`, and that line is `#import "../template.typ": *`. No other such line appears
anywhere in the file.

- Why: every document-wide binding (the house environments, the registry commands, the Lean
  table) is meant to flow from the one document template; a chapter file that adds its own
  `#let` or `#show` silently diverges from every other chapter's view of those names.
- Compliant: a chapter file whose only such line is `#import "../template.typ": *`, at the top.
- Non-compliant: a chapter file with a second line reading `#let shorthand = ...` partway down.
- Check: `imports` (mechanical).

## L31. The main file and `terms.typ`

The main file names the document's title, author, date, and abstract, applies the document
function, and `#include`s every chapter and appendix file in reading order; it holds no prose of
its own beyond the abstract. `terms.typ` is the one file that declares the document's registry
of technical terms: each entry names the term, its accepted spelling variants, and the label of
the environment that defines it (see `terminology.md` L36 for the registry-integrity check this
file's entries must satisfy).

- Why: concentrating the term registry in one file, separate from the chapters that use it, is
  what lets `term-order` (L21) and `term-registry` (L36) check every chapter against one shared
  source of truth rather than against each other.
- Compliant: a main file that only sets document metadata and lists `#include` lines; a
  `terms.typ` with one entry per registered term.
- Non-compliant: a definition written directly in the main file instead of in a chapter, or a
  term used in a chapter with no corresponding `terms.typ` entry.
- Check: `term-registry` enforces `terms.typ`'s own well-formedness (mechanical); whether the
  main file itself carries stray prose is `by-the-reader`.
