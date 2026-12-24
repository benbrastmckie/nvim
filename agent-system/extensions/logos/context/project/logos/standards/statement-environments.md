# Statement environments: the decision procedure and the label scheme

Rules L14 to L17. Ported in structure from the live consumer house style's seven-question
procedure, which this extension carries forward unchanged except for the omission recorded under
L14.

## L14. The decision procedure

There are **nine** environments: `definition`, `notation`, `convention`, `theorem`,
`proposition`, `corollary`, `lemma`, `example`, `remark`. Choose the environment by the first
question below that is answered yes.

1. Does the passage introduce a new concept and a term for it? Use `definition`.
2. Does it introduce only a way of writing something already defined? Use `notation`.
3. Does it fix a choice or an assumption that holds from here to a stated point? Use
   `convention`.
4. Does it assert something that needs proof?
   - If later text of the body relies on it and a reader would cite it, use `theorem`.
   - If the body relies on it and it is routine, use `proposition`.
   - If it follows from the one result directly before it by a short argument, use `corollary`.
   - If only proofs rely on it, use `lemma` and place it in the appendix.
5. Does it apply the item just stated to a particular case? Use `example`.
6. Could a reader skip it and lose nothing that later text uses? Use `remark`.
7. Otherwise write prose.

**`axiom` is deliberately omitted from this procedure.** `axiom` appears in neither the
`definition`/`theorem`/... family above nor as a label prefix in any live Logos manual under
this house style: no chapter states a primitive assumption as an `axiom` environment, and no
`STYLE.md` of a consuming document asks for one. Every passage that might otherwise be called an
axiom is, under this procedure, a `convention` (where it is a choice in force to a stated point)
or a `definition` (where it fixes a structural requirement as part of what a term means). Adding
an unused tenth environment and an `ax:` label prefix would introduce a decision point this
procedure's own consumers never exercise. If a future manual under this house style needs a
genuine axiom schema no `convention` or `definition` can state, that need is a reason to revisit
this omission, not a reason to route around it silently.

- Why: `SEU:27-134` in the base `typst` extension's `semantic-element-usage.md` gives purposes
  for six kinds and none for `proposition`, `notation`, or `convention`; this procedure supplies
  the missing three and turns the choice of `theorem` vs. `proposition` vs. `corollary` vs.
  `lemma` into a question about dependence, which a reader can check against the finished text.
- Compliant: the statement that every world state lies on some history is a `proposition`, since
  the truth clause for the modal operators relies on it and it is routine.
- Non-compliant: the same statement placed in a `remark`, where a later proof silently depends on
  it.
- Check: by-the-reader, with one mechanical backstop: a `remark` that is the target of a
  reference from outside a `remark` fails (part of `forward-refs`'s scope, since the `remark` was
  never meant to be depended on).

## L15. Label scheme

Every environment, chapter, section, and appendix has a label. The text before the first colon
names the kind; the slug after it is lower case with hyphens.

| Kind | Prefix | Kind | Prefix |
|---|---|---|---|
| chapter (level 1) | `ch:` | theorem | `thm:` |
| section (levels 2–3) | `sec:` | proposition | `prop:` |
| appendix (level 1) | `app:` | corollary | `cor:` |
| definition | `def:` | lemma | `lem:` |
| notation | `not:` | example | `ex:` |
| convention | `conv:` | remark | `rem:` |
| figure, table, equation | `fig:`, `tab:`, `eq:` | proof | `prf:` + the statement's own label |

The `prf:` label is attached by the `#proof-of` pattern (see `../patterns/appendix-proof-pattern.md`)
and is never written by hand.

A reference is always made through the label, never by a hand-typed number: `@kind:slug` or
`#ref(<kind:slug>)`. One document keeps to one of the two forms. A bibliography key is written
`@key`.

- Why: a hand-typed number ("Theorem 4.2") breaks silently when an earlier environment is
  inserted or removed; a label reference breaks loudly, at compile time, when its target is
  missing.
- Compliant: `<prop:occurrence>`, cited as `@prop:occurrence`.
- Non-compliant: "the definition of histories in the semantics chapter", or a hand-typed "Theorem
  4.2".
- Check: `missing-proofs` covers the four provable kinds' proof labels specifically; label-prefix
  agreement generally is by-the-reader.

## L16. One-counter numbering

All nine environments share one counter per chapter, restarting at each chapter. A number is
printed with the chapter's own number, or with the appendix's own letter: "3.1" is the first
environment of Chapter 3, "B.1" the first of Appendix B. The label follows the call:
`#definition("Title")[...] <def:slug>`.

- Why: a reader who sees "Proposition 3.8" expects the eighth environment of Chapter 3 of any
  kind, not the eighth proposition specifically; a shared counter is what makes that expectation
  correct.
- Compliant: a chapter whose first definition is 3.1, whose first theorem is 3.2, and whose
  second definition is 3.3.
- Non-compliant: a chapter with its own counter per kind, so that "Definition 1" and "Theorem 1"
  coexist in the same chapter.
- Check: by-the-reader (a compile-time consequence of the shared `environment-counter`
  convention in the consuming document's own `house.typ`-equivalent template; this extension
  does not ship that template — see `manual-structure.md`).

## L17. Titles

Every `definition` and every `theorem` has a title, printed in parentheses after the number. No
paragraph inside any of the nine environments takes a first-line indent, whatever the paragraph
indent of the surrounding document is. Prose stands before every environment; `writing-style.md`'s
L12 ("no announcements") governs what that prose must not do.

- Why: a title gives a reader scanning the table of contents, or a cross-reference, something to
  recognize beyond a bare number.
- Compliant: `#theorem("Perpetuity")[...] <thm:perpetuity>`.
- Non-compliant: an untitled theorem, or a first-line-indented paragraph inside a `definition`.
- Check: by-the-reader.
