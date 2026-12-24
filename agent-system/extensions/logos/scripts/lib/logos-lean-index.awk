# logos-lean-index.awk -- a light, self-contained index of the declarations of one Lean 4
# source file, qualified by its enclosing `namespace`/`section` stack.
#
#   gawk -v relfile=REL -f logos-lean-index.awk FILE
#
# Prints one line per declaration: `<relfile>\t<qualified name>`. A `namespace NAME ... end
# NAME` or `section NAME ... end NAME` nest is tracked on a stack; an anonymous `section ...
# end` pushes and pops an empty segment and so does not affect qualification. A line comment
# (`--`) and a block comment (`/- ... -/`, which may nest) are stripped before matching, which
# is enough to avoid the common false positive of a declaration keyword mentioned in a comment,
# though not a full parse of Lean 4 syntax -- this index exists to resolve a manual's
# `#leansrc`/`#leanref` pointers and a `correspondence.typ` entry against real declaration
# names, not to type-check anything.
#
# Declaration keywords recognised: theorem, lemma, def, abbrev, instance, structure, inductive,
# class, axiom. An optional `private`, `protected`, or `noncomputable` modifier before the
# keyword is skipped. `@[...]` attribute lines are skipped (they carry no declaration name of
# their own).
BEGIN {
  depth = 0
  blockdepth = 0
}
{
  line = $0
  # Strip a line comment, which is NOT nested-comment-aware across lines (that would need
  # buffering), but Lean source does not open a block comment and a line comment on the same
  # physical line together.
  if (blockdepth == 0) {
    p = index(line, "--")
    if (p > 0) line = substr(line, 1, p - 1)
  }
  # Track a (possibly nested) block comment, stripping its content on this line.
  out = ""
  i = 1; n = length(line)
  while (i <= n) {
    c2 = substr(line, i, 2)
    if (blockdepth > 0) {
      if (c2 == "-/") { blockdepth--; i += 2 }
      else if (c2 == "/-") { blockdepth++; i += 2 }
      else i++
      continue
    }
    if (c2 == "/-") { blockdepth++; i += 2; continue }
    out = out substr(line, i, 1); i++
  }
  line = out
  if (line ~ /^[ \t]*$/) next
  if (line ~ /^[ \t]*@\[/) next

  if (match(line, /^[ \t]*namespace[ \t]+([A-Za-z_][A-Za-z0-9_'.]*)/, m)) {
    depth++; seg[depth] = m[1]; next
  }
  if (match(line, /^[ \t]*section([ \t]+([A-Za-z_][A-Za-z0-9_'.]*))?/, m)) {
    depth++; seg[depth] = (2 in m) ? m[2] : ""; next
  }
  if (match(line, /^[ \t]*end([ \t]+([A-Za-z_][A-Za-z0-9_'.]*))?[ \t]*$/, m)) {
    if (depth > 0) depth--
    next
  }
  if (match(line, /^[ \t]*(private[ \t]+|protected[ \t]+|noncomputable[ \t]+)*(theorem|lemma|def|abbrev|instance|structure|inductive|class|axiom)[ \t]+([A-Za-z_][A-Za-z0-9_'.]*)/, m)) {
    name = m[3]
    qualified = ""
    for (k = 1; k <= depth; k++) if (seg[k] != "") qualified = qualified (qualified == "" ? "" : ".") seg[k]
    qualified = (qualified == "") ? name : qualified "." name
    print relfile "\t" qualified
  }
}
