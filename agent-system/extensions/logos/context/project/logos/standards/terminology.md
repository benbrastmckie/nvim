# Reserved terminology

Rules L35 and L36. Reservation (L35) is a by-the-reader obligation: no lint can tell whether a
given use of "model" is the reserved sense or an ordinary English use of the word, so a reviewer
must read each flagged occurrence in context. L36 ("term-registry") is the one mechanical check
in this file, and it governs registry well-formedness, not reserved sense.

## L35. The five reserved words

The owner's own review comments on manual drafts reserve the following five words to the senses
given. A manual under this house style uses each only in its reserved sense; any other sense
needs a different word.

- **"Interpretation" / "interpret".** The one step from expressions in an object language to
  their semantic values. A state does not interpret anything; a state is a record of typed
  values. Write "a state is a record of typed values" rather than "a state supplies an
  interpretation of its sorts and symbols".
- **"Signature".** The non-logical vocabulary of the object language — its sorts, function
  symbols, and relation symbols. A Veil module declares sorts and typed components; it does not
  have a "signature" in the Veil sense. Write "a module declares sorts and typed components"
  rather than "a module's signature".
- **"First-order".** A property of the object language's quantifiers. Never a property of Veil
  states or of a Veil module; a Veil component may range over most Lean types in the
  metalanguage, which is not what "first-order" describes.
- **"Refer" / "denote".** What a singular term of the object language does. A formula is true at
  a point of evaluation; it does not "refer". A predicate applies to objects; it does not
  "denote" them. Write "a formula is true at a point of evaluation" rather than "a formula
  refers to the current state".
- **"Model".** A structure that interprets the object language, in the standard logical sense. A
  Veil artefact is a module, and what it determines is a transition system; neither is a "model"
  in the Veil sense. Write "a module determines a transition system" rather than "a module is a
  model of the system".

- Why: these five reservations correct four habits the owner's review comments on earlier drafts
  identified by name, each with a stated replacement that is shorter than the phrase it replaces;
  recording them here lets a reviewing agent check a draft against the same standard the owner
  already applied by hand.
- Compliant: "A Veil state is a record of typed values, one for each mutable component."
- Non-compliant: "Each state supplies a first-order interpretation, and a formula refers to the
  current state." — three of the five reserved words misused in one sentence.
- Check: by-the-reader. A mechanical flag could match the five strings cheaply, but every match
  still needs a reader's judgment of sense (the word "model" has an ordinary English use this
  house style does not forbid outside the reserved technical sense); this extension does not
  implement that flag as a blocking lint for exactly that reason — see `writing-style.md`'s
  parallel judgment calls for L2, L7, L8, L11, and L12, none of which is mechanically checked
  either.

## L36. The term registry

Every entry of `terms.typ` has exactly one `#defterm` call in the document, and that entry's
label is attached to exactly one element of the document. An entry with zero defining occurrences,
more than one, or a label attached to more or fewer than one element, is a violation.

- Why: the registry is the one shared source of truth `term-order` (`ordering-and-references.md`
  L21) and `notation-order` (`notation.md` L33) both depend on; an entry whose label does not
  resolve to exactly one place in the document makes every reference through that label
  ambiguous or broken.
- Compliant: one entry `(term: "widget", variants: ("widgets",), label: "def:widget")`, with
  exactly one `#defterm("widget")` call in the document and exactly one element labelled
  `<def:widget>`.
- Non-compliant: a `terms.typ` entry for "widget" with no `#defterm("widget")` call anywhere in
  the document, or with two.
- Check: `term-registry` (mechanical; queries the compiled document for every `#defterm` call and
  for how many elements carry each registered label).
