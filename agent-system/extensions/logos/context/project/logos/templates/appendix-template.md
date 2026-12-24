# Appendix template

A copy-ready skeleton for an appendix file under `appendix/`. Paired with
`chapter-template.md`'s "Widget Stabilisation" theorem, it passes `imports`, `proof-placement`
(the proof call is legal here, since this file is under `appendix/`, not `chapters/`), and
`missing-proofs` (exactly one `#proof-of` naming `<thm:widget-stabilisation>`).

```typst
#import "../template.typ": *

= Proofs

#proof-of(<thm:widget-stabilisation>)[
  The widget of each state along `tau` is a non-negative integer, by Definition
  @def:widget. By Convention @conv:widget-monotone it does not decrease from one state
  to the next along any transition of `tau`. A non-decreasing sequence of non-negative
  integers bounded above by the system's finite state count must stop increasing by some
  time `x`, since it can increase at most finitely many times before reaching that bound.
  From `x` onward the sequence is therefore constant.
]
```

## File naming

`appendix-proofs-NN.typ` for a block of proofs tied to one chapter's results
(`appendix-proofs-01-first.typ`), or `appendix-lean-correspondence.typ` for the one file that
calls `#lean-table()` (see `../standards/lean-citation.md` L38). Both are `appendix/*.typ` files,
reached only after the main file's one `#show: appendix` call (`../standards/manual-structure.md`
L29).

## What belongs here and nowhere else

Every proof of the manual: the `#proof-of` call is legal only under `appendix/`
(`../standards/proofs-in-appendix.md` L18), and this file is where it is written. A proof
restates nothing the statement itself already said beyond what the argument needs; it opens on
its first real step and ends when the claim is reached, naming the label (`@def:widget`,
`@conv:widget-monotone`) of each definition and convention it uses rather than restating their
content (`../standards/ordering-and-references.md` L24: reference only through a label).

## Checklist for a new appendix file

- [ ] File named `appendix-proofs-NN.typ` or `appendix-lean-correspondence.typ`.
- [ ] Exactly one line starting with `#import`, `#let`, `#set`, or `#show`:
      `#import "../template.typ": *`.
- [ ] One level-1 heading (`= Proofs`, or the file's own topic if the manual splits its appendix
      into more than one section).
- [ ] Every `#proof-of` call names a label that a chapter file actually declares, and no label is
      the target of more than one `#proof-of` call (`../standards/proofs-in-appendix.md` L19).
- [ ] Every reference inside a proof is to a label, never a hand-typed number
      (`../standards/ordering-and-references.md` L24).
- [ ] Added to the main document's `#include` list, after the one `#show: appendix` call, in
      numerical order.
