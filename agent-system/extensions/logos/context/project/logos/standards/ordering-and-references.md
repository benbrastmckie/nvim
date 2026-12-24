# Ordering, forward references, and the escape mechanisms

Rules L21 to L25.

## L21. No technical term before its one defining occurrence

No spelling of a registered term (an entry of the document's `terms.typ`) occurs before the
`#defterm` of that term, reading the files in the order in which the main file includes them. An
occurrence is a whole word of running text outside headings, comments, mathematics, and raw
text, or the argument of a `#term` call; the argument of a `#gloss` call (L23) is not an
occurrence.

- Why: a reader who meets a term for the first time should be meeting its definition, not a use
  that presupposes it. A later chapter's registered term is checked against every earlier
  chapter, because `term-order` scans backward from each chapter it adds, so a sentence added to
  an early chapter is checked against the registry of every chapter that follows it too.
- Compliant: the paragraph before the definition of "history" speaks of "one complete course of
  events of the system" without the word "history".
- Non-compliant: the paragraph before the definition of "history" says "histories will be the
  points at which sentences are evaluated".
- Check: `term-order` (mechanical). It matches a whole word, case-insensitively, so "atom" is
  matched inside "state atom" — a new term's spelling must not already occur as a whole word in
  any earlier line, including inside an earlier compound term. The one exemption is the
  introduction (L25).

## L22. No forward reference of any kind

No reference stands before its target in the compiled document: no pointer to a later chapter,
section, definition, result, example, or figure; no promise ("as we will see", "later", "in due
course", "return to"); no motivation by later use ("this is needed for the completeness proof").
The two licensed exceptions are the proof pointer (`#proof-of`'s own back-link) and a Lean
pointer (`#leansrc`/`#leanref`, see `lean-citation.md`) — neither is a reference in the sense this
rule governs, because neither points a reader at a later *numbered place in this document*.

- Why: a chapter is read in order by a reader who cannot look ahead; every forward pointer breaks
  that assumption for exactly the reader who has not yet read the target.
- Compliant: at the later place, "By Definition 3.1 (Seriality), the history can be extended by
  one step."
- Non-compliant: "The Seriality condition will be essential in Chapter 5, where histories are
  extended."
- Check: `forward-refs` (mechanical; queries the compiled document and flags any reference whose
  target lies later on the page or on a later page). The promise-word and motivation-by-later-use
  forms are not caught by this lint, which sees only reference targets, not prose; those forms
  are `by-the-reader`.

## L23. The `#gloss` escape mechanism

Where a document's own `STYLE.md` permits a term to stand ahead of its defining occurrence, the
term is written `#gloss("...")`. The command prints the spelling as running text, with no
italics and no link, and it stops the compile if the spelling is not in `terms.typ`. This is a
**mechanism**, not a fixed list of exempted terms or sections: a document declares, in its own
`STYLE.md`, which passages may use `#gloss`, and this extension states only that the escape must
go through this one command, never a silent exception hand-maintained in prose.

- Why: two live manuals under this house style disagree on how widely a forward gloss is
  allowed (one permits it only in the introduction, the other also in a chapter's opening
  motivation); porting one manual's particular list into this extension would tighten the other
  manual's already-passing convention and break it. The mechanism — one command, one lint-visible
  marker — is the part every document must share; the scope of its use is a per-document choice.
- Compliant: "#gloss(\"task frames\") are read as collections of states and the transitions among
  them." stood ahead of the `definition` that later introduces "task frame" formally.
- Non-compliant: using the plain word "task frame" ahead of its definition, with no `#gloss` call
  and no link to the eventual defining occurrence.
- Check: `term-order` treats a `#gloss` argument as not an occurrence, so it never fires on one;
  whether a document's own `STYLE.md` permits `#gloss` in the passage where it is used is
  `by-the-reader`.

## L24. Reference only through a label

Every reference is made through a label (`@kind:slug` or `#ref(<kind:slug>)`), never by a
hand-typed number such as "Theorem 4.2". One document keeps to one of the two forms throughout.

- Why: see `statement-environments.md` L15 — a label reference fails loudly, at compile time,
  when its target moves or disappears; a hand-typed number fails silently.
- Compliant: `@thm:perpetuity`, consistently, throughout one document.
- Non-compliant: mixing `@thm:perpetuity` in one chapter with `#ref(<thm:perpetuity>)` in
  another, or either alongside a hand-typed "Theorem 4.2" anywhere.
- Check: by-the-reader.

## L25. The introduction's single exemption

The introductory chapter is the one file exempt from `term-order` (L21). A technical term may
stand there ahead of its defining occurrence, described in ordinary words, provided the later
formal definition agrees with that description. The introduction states no forward reference of
any other kind (L22 still applies in full) — it may *describe* a later chapter's content, in
ordinary words, but it may not *point* at it by label or by promise.

- Why: an introduction that could use no term before its definition could not name its own
  subject; the live house style already implements this as `check-manual.sh --intro FILE`'s
  default (`chapters/00-introduction.typ`), and this rule records that implementation choice as
  a stated rule rather than leaving it an accident of a script default.
- Compliant: "A Veil module describes a system by its states and by the actions that change
  them," in the introduction, well ahead of the formal `definition` of a Veil module in a later
  chapter — with the later definition using the same "states and actions" framing.
- Non-compliant, even in the introduction: "Chapter 3 defines task frames and Chapter 4 proves
  that perpetuity is valid over them." — this is a forward reference by promise, which L22 bars
  everywhere, the introduction included.
- Check: `term-order` implements the exemption itself via its `--intro FILE` flag (mechanical).
  The description-versus-promise distinction is `by-the-reader`.
