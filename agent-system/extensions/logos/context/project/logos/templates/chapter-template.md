# Chapter template

A copy-ready skeleton for a chapter file under `chapters/`. It passes every mechanical rule this
house style's lints check as written: `imports` (one import line), `proof-placement` (no proof
call), `missing-proofs` (a labelled theorem with exactly one proof-of, once the matching
appendix file below is included too), `term-order` (the term is used only after its own
`#defterm`), and `notation-order` (not exercised by this skeleton, since it defines no macro).

```typst
#import "../template.typ": *

= Widgets

A widget-bearing system has one component beyond its states: a count that changes with each
transition.

#defterm("widget")
#definition("Widget")[
  A _widget_ of a system is a non-negative integer attached to each state, written `w(s)` for a
  state `s`.
] <def:widget>

Widgets never decrease, by the convention this chapter fixes.

#convention[
  From here to the end of this chapter, every transition `s => t` satisfies `w(t) >= w(s)`.
] <conv:widget-monotone>

#example[
  In the two-state system with states `s0` and `s1` and the one transition `s0 => s1`, the
  assignment `w(s0) = 0` and `w(s1) = 3` is a widget consistent with the convention above; the
  assignment `w(s0) = 3` and `w(s1) = 0` is not, since it decreases.
] <ex:widget-instance>

A system whose widget never decreases has a widget that is eventually constant on every
infinite run, which the next result states precisely.

#theorem("Widget Stabilisation")[
  For every history `tau` of a widget-bearing system under the monotonicity convention, there is
  a time `x` such that `w(tau(y)) = w(tau(x))` for every time `y >= x`.
] <thm:widget-stabilisation>

The result turns on two facts: a non-decreasing integer sequence that is bounded above is
eventually constant, and the widget of a reachable state is bounded above by the system's own
finite state count.
```

## File naming

`NN-{topic}.typ`, where `NN` is a two-digit chapter number and `{topic}` is a lowercase,
hyphenated topic name (`00-introduction.typ`, `01-task-frames.typ`, `02-histories.typ`).

## What this skeleton deliberately omits

Per `../standards/typst-overrides.md` L41, this skeleton carries **no chapter outline**, **no
informal preview** of a later formal statement, **no end-of-section summary**, and **no
exercises** — each a `typst` extension convention this house style overrides. It also carries
**no proof**: `#theorem("Widget Stabilisation")` above is proved once, in the matching appendix
file (see `appendix-template.md`), never here.

## Checklist for a new chapter file

- [ ] File named `NN-{topic}.typ` with the correct two-digit number.
- [ ] Exactly one line starting with `#import`, `#let`, `#set`, or `#show`:
      `#import "../template.typ": *` (`manual-structure.md` L30).
- [ ] One level-1 heading, the chapter title.
- [ ] Every registered term used in this chapter has its one `#defterm` call before any other
      use, including uses in earlier chapters scanned backward (`ordering-and-references.md`
      L21).
- [ ] No `#proof-of` call and no `lemma` environment anywhere in the file
      (`proofs-in-appendix.md` L18).
- [ ] Every `theorem`, `proposition`, and `corollary` carries a label, ready for the matching
      appendix file's `#proof-of` call (`proofs-in-appendix.md` L19).
- [ ] No chapter outline, informal preview, end-of-section summary, or exercises
      (`typst-overrides.md` L41).
- [ ] Added to the main document's `#include` list, in numerical order.
