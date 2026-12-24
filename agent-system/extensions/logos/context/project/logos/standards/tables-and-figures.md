# Tables and figures

Rules L26 to L28.

## L26. Table size (advisory)

A table with more than six body rows, or more than four columns, where every cell is prose, must
be written as prose or as a sequence of displayed clauses instead. This threshold is
**advisory**: no mechanical check in this extension's lint script enforces it.

- Why: the owner's "no large table where prose or displayed clauses serve" rule has no corpus
  measurement behind any specific number — no live Logos manual under this house style currently
  has a table near this size, so a mechanical lint tuned against a real violation does not yet
  exist. Recording the threshold as a rule, advisory for now, states the owner's intent without
  manufacturing a lint that could never have been tested against a real failing case.
- Compliant: the operators of a logic and their readings, given as a `list-table` of five rows
  describing five operators.
- Non-compliant: a nine-row, five-column table of operator, symbol, reading, truth clause, and
  Lean name, where every cell is a sentence fragment.
- Check: by-the-reader (advisory; promote to a mechanical `table-size` lint once a real violation
  exists to test it against — see the `build.sh`/`check-manual.sh` convention this extension's
  own `logos-manual-lint.sh` follows for how a new lint is added without disturbing the other
  nine).

## L27. Figure and table labels

A figure or a table that carries a caption is numbered and labelled: `fig:slug` for a figure,
`tab:slug` for a table (see `statement-environments.md` L15 for the full label-prefix table). A
table with no caption takes no number, so the numbered tables and figures of a chapter stay
consecutive.

- Why: an unlabelled table cannot be the target of a reference, and L24 already requires every
  reference to resolve through a label.
- Compliant: `#grid-table(caption: [...], ...) <tab:phases>`.
- Non-compliant: a numbered table with no label, cited in prose as "the table above".
- Check: by-the-reader.

## L28. No reference before a figure or table

A reference to a figure or a table must not stand before it in the compiled document — this is
the figure/table-specific consequence of L22's general ban on forward references. The sentence
that announces an upcoming figure or table carries no reference to it ("it is printed in full
below" is permitted; "see Figure 3.1 below" is not), and the first genuine reference follows the
figure or table.

- Why: a reference to a figure the reader has not yet reached is exactly the forward-reference
  failure mode L22 already names; this rule states the figure/table-specific instance because it
  is also where the live house style's own `forward-refs` lint fires most often in practice.
- Compliant: "The transition structure is printed in full below." followed by the figure, and
  only then "Figure 3.1 shows the two states a successful request reaches."
- Non-compliant: "As Figure 3.1 below shows, the transition is deterministic." stated before the
  figure appears.
- Check: `forward-refs` (mechanical; the same lint that enforces L22 generally, since a figure or
  table reference is a reference like any other to the compiled document).
