# Logos house rules — navigation and rule inventory

This tree carries the house rules for a Logos manual written in Typst: a document under a
`typst/` directory whose own `STYLE.md` adopts this house style. The rules are ported,
substantially unchanged, from a live two-consumer house-style system (`typst/shared/` of the
Logos manual repository); the reserved terminology, the seven-pass revision protocol, and the
numbered override statement against the `typst` extension's own standards are new content,
authored for this extension.

## Navigation

| File | Covers |
|---|---|
| `standards/writing-style.md` | Sentence, paragraph, punctuation, and economy rules (L1–L13) |
| `standards/statement-environments.md` | The nine-environment decision procedure and label/numbering scheme (L14–L17) |
| `standards/proofs-in-appendix.md` | Proofs confined to the appendix (L18–L20) |
| `standards/ordering-and-references.md` | Term order, forward references, the `#gloss` escape (L21–L25) |
| `standards/tables-and-figures.md` | Table size, figure/table labels (L26–L28) |
| `standards/manual-structure.md` | Chapter/section/appendix hierarchy, imports, the main file (L29–L31) |
| `standards/notation.md` | Notation macros and their introduction order (L32–L34) |
| `standards/terminology.md` | The five reserved words, and the term registry check (L35–L36) |
| `standards/lean-citation.md` | Lean pointers and the correspondence table (L37–L39) |
| `standards/revision-protocol.md` | The seven-pass revision protocol (L40) |
| `standards/typst-overrides.md` | What this extension overrides in the `typst` extension, by rule number (L41) |
| `patterns/appendix-proof-pattern.md` | The `#proof-of` call, the `prf:` label, one proof per statement |
| `templates/chapter-template.md` | A copy-ready chapter skeleton |
| `templates/appendix-template.md` | A copy-ready appendix skeleton |

## The rule inventory

The authoritative numbering. Every rule the task that created this extension enumerated has a
row below; where this table and a rule's own file disagree, this table governs.

| Rule | Name | File | Check |
|---|---|---|---|
| L1 | Semicolons | `standards/writing-style.md` | `semicolons` |
| L2 | Colons | `standards/writing-style.md` | by-the-reader |
| L3 | Dashes | `standards/writing-style.md` | by-the-reader |
| L4 | Footnotes | `standards/writing-style.md` | by-the-reader |
| L5 | Sentence length | `standards/writing-style.md` | by-the-reader |
| L6 | One sentence per source line | `standards/writing-style.md` | by-the-reader |
| L7 | Paragraph structure | `standards/writing-style.md` | by-the-reader |
| L8 | Topic sentence | `standards/writing-style.md` | by-the-reader |
| L9 | Person and tense | `standards/writing-style.md` | by-the-reader |
| L10 | Filler and hedging | `standards/writing-style.md` | by-the-reader |
| L11 | Direct questions | `standards/writing-style.md` | by-the-reader |
| L12 | No announcements | `standards/writing-style.md` | by-the-reader |
| L13 | No restatement or summary | `standards/writing-style.md` | by-the-reader |
| L14 | The decision procedure (nine environments; `axiom` omitted) | `standards/statement-environments.md` | by-the-reader |
| L15 | Label scheme | `standards/statement-environments.md` | `missing-proofs` (proof labels only) |
| L16 | One-counter numbering | `standards/statement-environments.md` | by-the-reader |
| L17 | Titles | `standards/statement-environments.md` | by-the-reader |
| L18 | No proof, sketch, or lemma outside the appendix | `standards/proofs-in-appendix.md` | `proof-placement` |
| L19 | Missing proofs | `standards/proofs-in-appendix.md` | `missing-proofs` |
| L20 | A stated reason, never an argument | `standards/proofs-in-appendix.md` | by-the-reader |
| L21 | No technical term before its one defining occurrence | `standards/ordering-and-references.md` | `term-order` |
| L22 | No forward reference of any kind | `standards/ordering-and-references.md` | `forward-refs` |
| L23 | The `#gloss` escape mechanism | `standards/ordering-and-references.md` | `term-order` (exemption clause) |
| L24 | Reference only through a label | `standards/ordering-and-references.md` | by-the-reader |
| L25 | The introduction's single exemption | `standards/ordering-and-references.md` | `term-order` (`--intro` flag) |
| L26 | Table size (advisory) | `standards/tables-and-figures.md` | by-the-reader (advisory) |
| L27 | Figure and table labels | `standards/tables-and-figures.md` | by-the-reader |
| L28 | No reference before a figure or table | `standards/tables-and-figures.md` | `forward-refs` |
| L29 | Chapter, section, and appendix hierarchy | `standards/manual-structure.md` | by-the-reader |
| L30 | One import line per chapter or appendix file | `standards/manual-structure.md` | `imports` |
| L31 | The main file and `terms.typ` | `standards/manual-structure.md` | `term-registry` (registry only) |
| L32 | One macro per notion | `standards/notation.md` | by-the-reader |
| L33 | The `// introduced: <label>` convention | `standards/notation.md` | `notation-order` |
| L34 | Shared versus document notation files | `standards/notation.md` | `notation-order` (shared-file exemption) |
| L35 | The five reserved words | `standards/terminology.md` | by-the-reader |
| L36 | The term registry | `standards/terminology.md` | `term-registry` |
| L37 | `#leansrc` and `#leanref` | `standards/lean-citation.md` | `lean-names` |
| L38 | The `correspondence.typ` table | `standards/lean-citation.md` | `lean-names` |
| L39 | Resolving a Lean name | `standards/lean-citation.md` | `lean-names` |
| L40 | The seven-pass revision protocol | `standards/revision-protocol.md` | by-the-reader |
| L41 | The five overrides (against the `typst` extension) | `standards/typst-overrides.md` | by-the-reader |

Nine rules carry a mechanical check: `imports` (L30), `semicolons` (L1), `proof-placement`
(L18), `lean-names` (L37–L39), `term-order` (L21, L23, L25), `notation-order` (L33–L34),
`forward-refs` (L22, L28), `missing-proofs` (L15, L19), `term-registry` (L31, L36). These are
the nine lints `../../../scripts/logos-manual-lint.sh` implements; several rules above share one
lint where the live house style's own nine-lint design already covers more than one rule with
one check. Every other rule is `by-the-reader`.

## `axiom` is not in this inventory

The task that created this extension named `axiom` among the elements the decision procedure
must cover. `statement-environments.md` L14 states, with its own rationale, why the procedure
omits it: `axiom` appears nowhere in the live Logos manual corpus this house style already
governs — not as an environment, not as a label prefix, and not in either live manual's own
`STYLE.md`. The omission matches that live precedent rather than introducing an environment and
a label prefix no consumer currently uses.

## Scope boundary against `typst`

This extension layers house-style rules over the base `typst` extension; it provides no agents,
skills, or commands of its own (see `../../../README.md`). A document matched by the path-scoped
rule file (`../../../rules/logos-manual.md`) is still a `typst` document in every other respect:
compilation, package usage, and general Typst conventions stay the base `typst` extension's
concern. Only the five items `standards/typst-overrides.md` L41 names are overridden.
