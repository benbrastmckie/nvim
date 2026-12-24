# Writing style: sentence, paragraph, punctuation, and economy

Rules L1 to L13. Each rule names the check that enforces it: a lint name from
`logos-manual-lint.sh` (see `../../../../scripts/logos-manual-lint.sh`), or `by-the-reader` where
no script can decide it. A mechanical check runs on the prose stream: the chapter and appendix
source with comments, raw spans, mathematics, and code calls removed (see
`notation.md`'s sibling file `ordering-and-references.md` for where the prose stream itself is
produced, by `logos-prose-stream.awk`).

## L1. Semicolons

A semicolon in running text follows a colon in the same sentence, separating members of the
list that colon opens. No other semicolon is permitted.

- Why: a semicolon elsewhere joins two independent claims that a full stop separates more
  clearly, and a colon-then-semicolon list is the one shape where a semicolon disambiguates
  comma-bearing items.
- Compliant: "A Veil state has two components: the holder, which is a client or none; and the
  phase of each client, which is idle, waiting, granted, or active."
- Non-compliant: "The timeout action clears the holder; the client that held the lock may still
  be active."
- Check: `semicolons` (mechanical).

## L2. Colons

Use a colon to introduce a display, a list, or a clause that specifies what the clause before it
announced. At most one colon per sentence.

- Why: a second colon in one sentence makes the reader hold two open specifications at once.
- Compliant: "A task frame has three components: a set of world states, a temporal order, and a
  task relation."
- Non-compliant: "Note: the order of the components matters: the task relation depends on the
  temporal order."
- Check: by-the-reader.

## L3. Dashes

An em dash is permitted, unspaced, at most one per paragraph. An en dash is permitted only for a
numeric or alphabetic range (`3–7`, `A–C`). No other dash use.

- Why: an em dash used as a parenthetical aside is a second sentence in disguise; capping it at
  one per paragraph keeps the one legitimate use (a tight appositive) from becoming a habit.
- Compliant: "A history assigns a world state to each time in its domain—never two."
- Non-compliant: "A history—a function from times to world states—assigns one world state to
  each time, and every later time—however far off—inherits the same constraint."
- Check: by-the-reader.

## L4. Footnotes

No footnotes. A footnote's content belongs in a `remark` environment (see
`proofs-in-appendix.md`'s sibling `statement-environments.md`) or, where it bears on a later
chapter, in the appendix.

- Why: a footnote is read out of the main line of argument, and this extension's reference rules
  (`ordering-and-references.md`) already require every aside to be addressable by a label. A
  remark has a label; a footnote does not.
- Compliant: a parenthetical aside about an alternative notation stated as `#remark[...]
  <rem:slug>` immediately after the passage it concerns.
- Non-compliant: a superscript footnote marker whose text defines an alternative notation.
- Check: by-the-reader.

## L5. Sentence length

No sentence longer than 40 words. An inline formula counts as one word.

- Why: a sentence over 40 words in formal prose is almost always a chain of subordinate clauses
  that a reader must hold open simultaneously; splitting it costs nothing and restores the
  one-clause-at-a-time reading a proof or a definition needs.
- Compliant: "A history assigns a world state to each time in its domain. Any two of its values
  are related by the task relation over the duration between their times."
- Non-compliant: a single sentence joining the same two claims with "where", "and", and a second
  "where", exceeding 40 words.
- Check: by-the-reader.

## L6. One sentence per source line

Each sentence of running prose begins a new source line. This is a source convention, not a
rendering rule; it makes every other mechanical check in this extension line-addressable.

- Why: every lint in `logos-manual-lint.sh` reports a line number. A multi-sentence source line
  makes that line number point at more than one sentence, and a diagnostic becomes ambiguous
  about which one is wrong.
- Compliant: two sentences on two source lines.
- Non-compliant: two sentences joined on one source line by a full stop and a space.
- Check: by-the-reader (the nine mechanical lints assume this convention but do not themselves
  verify it).

## L7. Paragraph structure

A paragraph does one job: it motivates, it unpacks a definition, it connects two results, it
works an example, or it answers an objection. It has at most six sentences.

- Why: a paragraph that does two jobs forces the reader to discover where the first job ends
  and the second begins; a paragraph with one job is itself the unit a reader can skip.
- Compliant: a three-sentence paragraph, following a definition, that says what each of its
  conditions excludes and nothing else.
- Non-compliant: a paragraph that motivates a definition, states the definition informally in
  passing, and then compares it with an alternative.
- Check: by-the-reader.

## L8. Topic sentence

The first sentence of a paragraph states the paragraph's point and can be read alone, out of
context.

- Why: a reader who scans the first sentence of every paragraph in a section should be able to
  reconstruct the section's argument.
- Compliant: "The task relation of a Veil system need not be functional."
- Non-compliant: "Having considered the above, a further point should be made."
- Check: by-the-reader.

## L9. Person and tense

Write in the present tense. Never write "I". Write "we" only as the subject of "write", "call",
"say", "read", or "abbreviate". Never write "will" or "shall" of a later chapter or a later
result.

- Why: the future tense is the usual vehicle for a forward reference ("we will see that..."); a
  present-tense, first-person-plural-restricted style removes most forward references as a side
  effect, without a separate rule against each one.
- Compliant: "We write `H(F)` for the set of histories of `F`."
- Non-compliant: "We will see that the modal operators can be defined once histories have been
  introduced."
- Check: by-the-reader (overlaps `ordering-and-references.md`'s L22, which the `forward-refs`
  lint enforces mechanically for reference targets, not for prose tense).

## L10. Filler and hedging

Do not write a filler phrase ("note that", "it is worth noting", "of course", "clearly",
"obviously", "essentially", "in fact", "crucially") or a hedge ("roughly", "in some sense", "can
be thought of as", "arguably", "it seems", "tends to"). Assert, or do not assert.

- Why: a filler phrase adds no content and a hedge adds doubt without content; both are the
  commonest padding in drafted mathematical prose and both read as attempts to lower the
  reader's guard before an unsupported claim.
- Compliant: "Every world state of a Veil system has a successor."
- Non-compliant: "It is worth noting that, of course, every world state clearly has a successor."
- Check: by-the-reader.

## L11. Direct questions

No direct question. An indirect question is permitted.

- Why: a rhetorical question invites the reader to supply an answer the text should supply
  itself.
- Compliant: "The task relation settles which state can follow which."
- Non-compliant: "Which state can follow which?"
- Check: by-the-reader.

## L12. No announcements

Do not announce a definition, a result, or a section before giving it. State it.

- Why: "We may now state this precisely with the following definition" adds a sentence that
  carries no content the definition itself does not already carry.
- Compliant: the sentence of motivation followed directly by the definition.
- Non-compliant: "We next define the task relation, which will let us define histories."
- Check: by-the-reader.

## L13. No restatement or summary

Do not restate, at the end of a section or chapter, what a definition or a result already
stated. Delete any sentence whose removal takes no information from a reader who has read the
text before it.

- Why: a summary paragraph repeats content the reader has just read; the deletion test (remove
  the sentence and ask whether a claim is lost) is the operational form of this rule.
- Compliant: a chapter that ends on the last substantive sentence of its last result, with no
  further paragraph.
- Non-compliant: a closing paragraph beginning "In summary" or "We have seen that".
- Check: by-the-reader.
