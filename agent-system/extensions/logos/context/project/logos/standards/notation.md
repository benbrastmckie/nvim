# Notation

Rules L32 to L34.

## L32. One macro per notion

A notion that the manual needs a symbol for gets exactly one macro, and so exactly one glyph. No
second macro is defined for a notion that already has one, even under a different name, and no
one macro stands for two different notions in different chapters.

- Why: a reader who sees one symbol used consistently can rely on it meaning one thing
  throughout; a second macro for the same notion, or the same macro reused for a second notion,
  defeats that reliance silently.
- Compliant: one macro `wid` for the "widget" notion, used identically in every chapter that
  needs it.
- Non-compliant: a second macro `wi` defined later for the same notion, or `wid` quietly reused
  in a later chapter for an unrelated notion.
- Check: by-the-reader.

## L33. The `// introduced: <label>` convention

Every `#let` in a notation file has the comment line `// introduced: <label>` directly before
it, naming the label of the environment that introduces the macro's notion. The macro is not
used (in mathematics or in a code call) before that labelled environment appears in the ordered
source.

- Why: a notation macro is itself a piece of notation introduced by some environment (usually a
  `notation` or `definition`); this convention makes that introducing environment mechanically
  discoverable and checkable, the same way `#defterm` makes a term's defining occurrence
  discoverable.
- Compliant: `// introduced: <def:widget>` immediately before `#let wid = math.upright("W")`,
  with `<def:widget>` appearing earlier in the ordered source than any use of `wid`.
- Non-compliant: a `#let` with no `// introduced:` comment before it, or one used in a formula
  before its introducing label appears.
- Check: `notation-order` (mechanical).

## L34. Shared versus document notation files

A notion that more than one manual under this house style needs has its one macro in the shared
notation file (the consuming repository's own `notation/shared-notation.typ`), imported by each
document's own notation file. A macro of the shared file may name a label that one particular
document lacks, provided that document does not use the macro — the shared file's own label
references are checked against the union of documents that import it, not against any one
document that happens not to need the full set.

- Why: a notion two manuals share (for example a piece of base Veil-system notation) must not be
  defined twice under two names; importing one shared definition is what keeps L32 ("one macro
  per notion") true across documents, not only within one.
- Compliant: a shared macro for a Veil-system notion, imported by both a semantics manual and a
  proof-theory manual, each of which uses it after its own locally-held introducing label.
- Non-compliant: two documents independently defining their own macro for the same shared
  notion, under two different names.
- Check: `notation-order`'s own shared-file exemption clause is mechanical; whether a notion is
  genuinely shared (and so belongs in the shared file rather than a document's own) is
  `by-the-reader`.
