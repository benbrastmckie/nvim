# logos-prose-stream.awk -- reads one Typst source file and prints, line for line, either its
# running-text prose or its code, so the text lints of logos-manual-lint.sh can run on either
# stream without re-parsing Typst syntax themselves.
#
#   gawk -v mode=MODE -f logos-prose-stream.awk FILE
#
# One line is printed for each line read, tab-separated:
#
#   <line number> <kind> <text>
#
#   kind   b   the source line is blank
#          h   the source line is a heading (it starts with `=`)
#          t   any other line
#
#   mode=prose (the default)
#       <text> is what a reader reads as running text. Removed, each character replaced by a
#       space: comments (`//` to end of line, `/* ... */`), raw text in backticks, mathematics
#       between dollar signs, a code call (`#name` and its parenthesised arguments, strings
#       included), a whole line starting with #import, #include, #let, #set, or #show, a
#       reference (`@label`), and a label (`<label>`). The content argument of a call, in square
#       brackets, is running text and is kept.
#   mode=code
#       the complement: <text> holds the mathematics, the names called with `#` and their
#       arguments, and whole #import/#include/#let/#set/#show lines. Comments, raw text, and
#       running text are removed.
#
# Comments, raw text, mathematics, and call arguments may run over several lines. `://` is not a
# comment, so a URL in running text survives. A backslash escapes the character after it.
BEGIN {
  if (mode == "") mode = "prose"
  if (mode != "prose" && mode != "code") {
    print "logos-prose-stream.awk: unknown mode " mode > "/dev/stderr"; exit 2
  }
  incomment = 0; inraw = 0; inmath = 0; depth = 0; instr = 0
}
function prose(s) { out = out (mode == "prose" ? s : blank(s)) }
function code(s) { out = out (mode == "code" ? s : blank(s)) }
function blank(s,   r) { r = s; gsub(/[^\t]/, " ", r); return r }
{
  line = $0; n = length(line); out = ""; i = 1
  plain = (!incomment && !inraw && !inmath && depth == 0 && !instr)
  kind = "t"
  if (line ~ /^[ \t]*$/) kind = "b"
  else if (plain && line ~ /^[ \t]*=+[ \t]/) kind = "h"
  if (plain && line ~ /^[ \t]*#(import|include|let|set|show)([ \t:(]|$)/) {
    code(line); print NR "\t" kind "\t" out; next
  }
  while (i <= n) {
    c = substr(line, i, 1); c2 = substr(line, i, 2)
    if (incomment) {
      if (c2 == "*/") { incomment--; out = out "  "; i += 2 }
      else if (c2 == "/*") { incomment++; out = out "  "; i += 2 }
      else { out = out " "; i++ }
      continue
    }
    if (inraw) {
      if (inraw == 3 && substr(line, i, 3) == "```") { inraw = 0; out = out "   "; i += 3 }
      else if (inraw == 1 && c == "`") { inraw = 0; out = out " "; i++ }
      else { out = out " "; i++ }
      continue
    }
    if (instr) {
      if (c == "\\") { code(c2); i += 2 }
      else { if (c == "\"") instr = 0; code(c); i++ }
      continue
    }
    if (c2 == "//" && substr(line, i - 1, 1) != ":") { out = out blank(substr(line, i)); break }
    if (c2 == "/*") { incomment = 1; out = out "  "; i += 2; continue }
    if (inmath) {
      if (c == "\\") { code(c2); i += 2 }
      else if (c == "\"") { instr = 1; code(c); i++ }
      else if (c == "$") { inmath = 0; out = out " "; i++ }
      else { code(c); i++ }
      continue
    }
    if (depth > 0) {
      if (c == "\"") instr = 1
      else if (c == "(") depth++
      else if (c == ")") depth--
      code(c); i++
      continue
    }
    if (c == "\\") { out = out " "; prose(substr(line, i + 1, 1)); i += 2; continue }
    if (c == "`") {
      k = 0; while (substr(line, i + k, 1) == "`") k++
      if (k == 2) { out = out "  "; i += 2 }
      else if (k >= 3) { inraw = 3; out = out blank(substr(line, i, k)); i += k }
      else { inraw = 1; out = out " "; i++ }
      continue
    }
    if (c == "$") { inmath = 1; out = out " "; i++; continue }
    if (c == "#") {
      rest = substr(line, i + 1)
      if (match(rest, /^[A-Za-z_][A-Za-z0-9_.-]*/)) {
        out = out " "; code(substr(rest, 1, RLENGTH)); i += 1 + RLENGTH
        if (substr(line, i, 1) == "(") { depth = 1; code("("); i++ }
      } else { out = out " "; i++ }
      continue
    }
    if (c == "@") {
      rest = substr(line, i + 1)
      if (match(rest, /^[A-Za-z0-9_][A-Za-z0-9_:.-]*/)) { out = out blank(substr(line, i, 1 + RLENGTH)); i += 1 + RLENGTH; continue }
    }
    if (c == "<") {
      rest = substr(line, i)
      if (match(rest, /^<[A-Za-z0-9_][A-Za-z0-9_:.-]*>/)) { out = out blank(substr(rest, 1, RLENGTH)); i += RLENGTH; continue }
    }
    prose(c); i++
  }
  print NR "\t" kind "\t" out
}
