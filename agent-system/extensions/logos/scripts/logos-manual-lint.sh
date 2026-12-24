#!/usr/bin/env bash
# logos-manual-lint.sh -- runs the nine house-rule lints of a Logos manual document directory
# and fails if any of them finds a violation. Ported, with the same diagnostic shape and
# per-invocation flags, from the live two-consumer house-style system's check-manual.sh; see
# ../context/project/logos/README.md for the rule each lint enforces.
#
# Usage: bash logos-manual-lint.sh --doc NAME [--root DIR] [--main FILE] [--lean-root DIR]
#            [--intro FILE] [--only LINT[,LINT...]] [--report]
#
#   --doc NAME        the document directory, by its name under the Typst root. Required.
#   --root DIR        the Typst project root: the directory that holds the document
#                      directories (default: the current directory).
#   --main FILE       the main file, relative to the document directory (default: the name
#                     of the document directory with each hyphen-separated word capitalised
#                     and the hyphens dropped, so a directory `some-document` has the main
#                     file SomeDocument.typ).
#   --lean-root DIR   the directory of the Lean library that Lean pointers name, relative to
#                     the working directory. There is no default: a document with no Lean
#                     pointer and no correspondence.typ declaration needs none.
#   --intro FILE      the file exempt from term-order, relative to the document directory
#                     (default: chapters/00-introduction.typ).
#   --only LIST       run only the lints named, separated by commas.
#   --report          report mode: every lint runs and prints its violations as it does
#                     without the option; after them the script prints one line for each
#                     lint, `report: <lint> <count>`, and exits 0 whatever the counts are, or
#                     3 if a lint could not run.
#
# Lints: imports, semicolons, proof-placement, lean-names, term-order, notation-order,
# forward-refs, missing-proofs, term-registry. See ../context/project/logos/README.md's rule
# inventory for what each one checks and which rule it enforces.
#
# A violation is printed as `path:line: lint: detail`, or `path: lint: detail` where there is
# no line to name, with the path relative to the document directory.
#
# Clean degradation: term-order, forward-refs, missing-proofs, and term-registry each need the
# document to compile; where `typst` is not on PATH, or the document directory lacks a
# terms.typ, that lint prints `SKIP: lint: reason` and is excluded from both the pass and the
# fail count, rather than failing the run. lean-names needs a Lean root only when the document
# has a Lean pointer; absent both, it reports a clean pass with nothing printed.
#
# Exit codes: 0 every lint passed, or ran as a clean SKIP, or report mode ran every lint;
# 1 at least one violation outside report mode; 2 usage; 3 environment (gawk or jq is not on
# PATH, a lint broke outright, which includes a document that fails to compile when a
# compile-dependent lint is not skipped).
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
doc=""
root="."
main=""
leanroot=""
intro="chapters/00-introduction.typ"
only=""
report=0
lints=(imports semicolons proof-placement lean-names term-order notation-order forward-refs missing-proofs term-registry)

err() { printf 'logos-manual-lint: %s\n' "$*" >&2; }
usage() {
  err "usage: bash logos-manual-lint.sh --doc NAME [--root DIR] [--main FILE] [--lean-root DIR] [--intro FILE] [--only LINT[,LINT...]] [--report]"
  err "lints: ${lints[*]}"
  exit 2
}

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || usage; root="$2"; shift 2 ;;
    --root=*) root="${1#--root=}"; shift ;;
    --doc) (($# >= 2)) || usage; doc="$2"; shift 2 ;;
    --doc=*) doc="${1#--doc=}"; shift ;;
    --main) (($# >= 2)) || usage; main="$2"; shift 2 ;;
    --main=*) main="${1#--main=}"; shift ;;
    --lean-root) (($# >= 2)) || usage; leanroot="$2"; shift 2 ;;
    --lean-root=*) leanroot="${1#--lean-root=}"; shift ;;
    --intro) (($# >= 2)) || usage; intro="$2"; shift 2 ;;
    --intro=*) intro="${1#--intro=}"; shift ;;
    --report) report=1; shift ;;
    --only) (($# >= 2)) || usage; only="$2"; shift 2 ;;
    --only=*) only="${1#--only=}"; shift ;;
    -h | --help) sed -n '2,/^set -u$/{/^set -u$/d;s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) usage ;;
  esac
done

[ -n "$doc" ] || { err "no document named: give --doc NAME"; usage; }
doc="${doc%/}"
[ -d "$root" ] || { err "no such directory: $root"; exit 2; }
root="$(cd "$root" && pwd)"
[ -d "$root/$doc" ] || { err "the root $root holds no document directory $doc"; exit 2; }
docdir="$(cd "$root/$doc" && pwd)"
if [ -z "$main" ]; then
  IFS='-' read -r -a words <<< "${doc##*/}"
  for w in "${words[@]}"; do main+="${w^}"; done
  main+=".typ"
fi
[ -f "$docdir/$main" ] || { err "the document directory $docdir does not hold the main file $main"; exit 2; }
if [ -n "$leanroot" ]; then
  [ -d "$leanroot" ] || { err "no such directory: $leanroot"; exit 2; }
  leanroot="$(cd "$leanroot" && pwd)"
fi

selected=()
if [ -n "$only" ]; then
  IFS=',' read -r -a wanted <<< "$only"
  for w in "${wanted[@]}"; do
    known=0
    for l in "${lints[@]}"; do [ "$l" = "$w" ] && known=1; done
    ((known)) || { err "unknown lint: $w"; usage; }
    selected+=("$w")
  done
else
  selected=("${lints[@]}")
fi

command -v gawk >/dev/null 2>&1 || { err "environment: gawk is not on PATH"; exit 3; }
command -v jq >/dev/null 2>&1 || { err "environment: jq is not on PATH"; exit 3; }
have_typst=0
command -v typst >/dev/null 2>&1 && have_typst=1
prose="$here/lib/logos-prose-stream.awk"
[ -f "$prose" ] || { err "environment: $prose is missing"; exit 3; }
leanlib="$here/lib/logos-lean-index.awk"
[ -f "$leanlib" ] || { err "environment: $leanlib is missing"; exit 3; }
harness_typ="$here/lib/logos-lint-harness.typ"

tmp="$(mktemp -d)" || { err "environment: mktemp failed"; exit 3; }
harness_copy="$root/.logos-manual-lint-harness.typ"
cleanup() { rm -rf "$tmp"; rm -f "$harness_copy"; }
trap cleanup EXIT

# The chapter and appendix files, relative to the document directory, in byte order.
chapters=(); appendices=()
while IFS= read -r f; do chapters+=("$f"); done \
  < <(cd "$docdir" && find chapters -maxdepth 1 -name '*.typ' -type f 2>/dev/null | LC_ALL=C sort)
while IFS= read -r f; do appendices+=("$f"); done \
  < <(cd "$docdir" && find appendix -maxdepth 1 -name '*.typ' -type f 2>/dev/null | LC_ALL=C sort)
content=("${chapters[@]}" "${appendices[@]}")

# The chapter and appendix files in the order in which the main file includes them.
ordered=()
while IFS= read -r f; do
  case "$f" in chapters/*.typ | appendix/*.typ) [ -f "$docdir/$f" ] && ordered+=("$f") ;; esac
done < <(sed -n 's/^#include "\([^"]*\)".*/\1/p' "$docdir/$main")

# Each lint prints its violations and returns 0 (pass), 1 (violations), 2 (clean SKIP), or 3
# (broken).

lint_imports() {
  local f out=0
  for f in "${content[@]}"; do
    gawk -v file="$f" '
      /^[ \t]*#(import|let|set|show)([ \t:(]|$)/ {
        if ($0 == "#import \"../template.typ\": *" && !seen) { seen = 1; next }
        printf "%s:%d: imports: only the one line #import \"../template.typ\": * may start with #import, #let, #set or #show\n", file, NR
        bad = 1
      }
      END {
        if (!seen) { printf "%s: imports: the line #import \"../template.typ\": * is missing\n", file; bad = 1 }
        exit bad
      }' "$docdir/$f" || out=1
  done
  return $out
}

lint_semicolons() {
  local f out=0
  for f in "${content[@]}"; do
    gawk -v mode=prose -f "$prose" "$docdir/$f" | gawk -F'\t' -v file="$f" '
      {
        if ($2 == "b" || $2 == "h") colon = 0
        if ($2 == "b") next
        text = $3; n = length(text); hit = 0
        for (i = 1; i <= n; i++) {
          c = substr(text, i, 1)
          if (c == ":") colon = 1
          else if (c == ";") { if (!colon) hit = 1 }
          else if (c ~ /[.?!]/ && (i == n || substr(text, i + 1, 1) ~ /[ \t\]]/)) colon = 0
        }
        if (hit) { printf "%s:%d: semicolons: a semicolon that follows no colon in its sentence\n", file, $1; bad = 1 }
        if ($2 == "h") colon = 0
      }
      END { exit bad }' || out=1
  done
  return $out
}

lint_proof_placement() {
  local f out=0
  for f in "${chapters[@]}"; do
    gawk -v file="$f" '
      /^[ \t]*#proof/ { printf "%s:%d: proof-placement: a proof stands in a chapter; proofs belong in appendix/\n", file, NR; bad = 1 }
      END { exit bad }' "$docdir/$f" || out=1
  done
  return $out
}

# lean_index -- writes $tmp/lean-index: one line `<file>\t<qualified name>` for each
# declaration under --lean-root, relative to the directory above it.
lean_index() {
  [ -f "$tmp/lean-index" ] && return 0
  local f rel base
  base="$(dirname "$leanroot")"
  : > "$tmp/lean-index"
  while IFS= read -r -d '' f; do
    rel="${f#"$base"/}"
    gawk -v relfile="$rel" -f "$leanlib" "$f" >> "$tmp/lean-index" || return 3
  done < <(find "$leanroot" -name '*.lean' -type f -print0 | LC_ALL=C sort -z)
  return 0
}

lint_lean_names() {
  local f
  : > "$tmp/pointers"
  for f in "${content[@]}"; do
    gawk -v file="$f" '
      /^[ \t]*\/\// { next }
      {
        s = $0
        while ((p = index(s, "#lean")) > 0) {
          s = substr(s, p)
          if (match(s, /^#leansrc\("[^"]*",[ \t]*"[^"]*"\)/)) {
            call = substr(s, 1, RLENGTH); split(call, q, "\"")
            print file "\t" NR "\tsrc\t" q[2] "\t" q[4]; s = substr(s, RLENGTH + 1)
          } else if (match(s, /^#leanref\("[^"]*"\)/)) {
            call = substr(s, 1, RLENGTH); split(call, q, "\"")
            print file "\t" NR "\tref\t\t" q[2]; s = substr(s, RLENGTH + 1)
          } else if (match(s, /^#lean(src|ref)[^A-Za-z0-9_-]/)) {
            print file "\t" NR "\tbad\t\t"; s = substr(s, 9)
          } else s = substr(s, 6)
        }
      }' "$docdir/$f" >> "$tmp/pointers"
  done
  if [ -f "$docdir/correspondence.typ" ]; then
    gawk -v file="correspondence.typ" '
      /^[ \t]*\/\// { next }
      match($0, "module:[ \t]*\"[^\"]*\",[ \t]*name:[ \t]*\"[^\"]*\"") {
        split(substr($0, RSTART, RLENGTH), q, "\"")
        print file "\t" NR "\tsrc\t" q[2] "\t" q[4]
      }' "$docdir/correspondence.typ" >> "$tmp/pointers"
  fi
  [ -s "$tmp/pointers" ] || return 0
  if [ -z "$leanroot" ]; then
    echo "SKIP: lean-names: the document has a Lean pointer, but no --lean-root DIR was given" >&2
    return 2
  fi
  lean_index || { err "environment: the Lean declaration index could not be built"; return 3; }
  gawk -F'\t' '
    function matches(full, name) {
      return full == name || (length(full) > length(name) && substr(full, length(full) - length(name)) == "." name)
    }
    FNR == NR { n++; F[n] = $1; D[n] = $2; next }
    {
      where = $1 ":" $2 ": lean-names: "
      if ($3 == "bad") { print where "the arguments of a Lean pointer are string literals on one line"; bad = 1; next }
      name = $5; file = ""
      if ($3 == "src") {
        file = $4; gsub(/\./, "/", file); file = file ".lean"
      }
      exact = 0; count = 0; list = ""; delete seen
      for (i = 1; i <= n; i++) {
        if (file != "" && F[i] != file) continue
        if (!matches(D[i], name) || (D[i] in seen)) continue
        seen[D[i]] = 1; count++; list = list (list == "" ? "" : ", ") D[i]
        if (D[i] == name) exact = 1
      }
      if (count == 0) {
        print where (file == "" ? "no declaration named " name : "no declaration named " name " under the module " $4); bad = 1
      } else if (count > 1 && !exact) {
        print where name " names more than one declaration (" list "); write the full name"; bad = 1
      }
    }
    END { exit bad }' "$tmp/lean-index" "$tmp/pointers"
}

# harness LABEL -- queries logos-lint-harness.typ for the metadata with that label, writing the
# values (a JSON array) to $tmp/q-LABEL.json. Returns 2 (SKIP) if typst is not on PATH or
# terms.typ is missing, 3 if the query itself fails.
harness() {
  local label="$1"
  [ -f "$tmp/q-$label.json" ] && return 0
  if ((!have_typst)); then
    echo "SKIP: typst is not on PATH; a lint that needs the compiled document is skipped" >&2
    return 2
  fi
  [ -f "$docdir/terms.typ" ] || { echo "SKIP: $docdir has no terms.typ; a lint that needs the compiled document is skipped" >&2; return 2; }
  [ -f "$harness_typ" ] || { err "environment: $harness_typ is missing"; return 3; }
  # typst refuses a query file outside its own --root, so the harness is copied into the
  # document's Typst root for the duration of the query and removed on exit (see the `cleanup`
  # trap above). This extension's own scripts/lib/ directory is never inside a consuming
  # document's Typst root, which is why the copy is necessary at all.
  cp "$harness_typ" "$harness_copy" || { err "environment: cannot stage the query harness at $harness_copy"; return 3; }
  if ! (cd "$root" && typst query --root . --ignore-system-fonts --diagnostic-format short \
    --input "doc=$doc" --input "main=$main" ".logos-manual-lint-harness.typ" "<$label>" --field value) > "$tmp/q-$label.json" 2> "$tmp/q-err"; then
    cat "$tmp/q-err" >&2
    rm -f "$tmp/q-$label.json"
    err "environment: typst query for <$label> failed"
    return 3
  fi
  return 0
}

calls() {
  [ -f "$tmp/calls" ] && return 0
  local f i=0
  : > "$tmp/calls"
  for f in "${ordered[@]}"; do
    i=$((i + 1))
    gawk -v file="$f" -v idx="$i" '
      /^[ \t]*\/\// { next }
      {
        s = $0
        while (match(s, /#(defterm|term)\("[^"]*"/)) {
          call = substr(s, RSTART, RLENGTH); split(call, q, "\"")
          print idx "\t" file "\t" NR "\t" (call ~ /^#defterm/ ? "D" : "T") "\t" q[2]
          s = substr(s, RSTART + RLENGTH)
        }
      }' "$docdir/$f" >> "$tmp/calls"
  done
}

lint_term_order() {
  local f i=0 rc
  harness term-registry; rc=$?
  ((rc)) && return $rc
  jq -r '.[0][] | . as $e | ([$e.term] + $e.variants)[] | [$e.term, .] | @tsv' \
    "$tmp/q-term-registry.json" > "$tmp/spellings" || return 3
  calls
  : > "$tmp/prose"
  for f in "${ordered[@]}"; do
    i=$((i + 1))
    [ "$f" = "$intro" ] && continue
    gawk -v mode=prose -f "$prose" "$docdir/$f" \
      | gawk -F'\t' -v file="$f" -v idx="$i" '$2 == "t" { print idx "\t" file "\t" $1 "\tP\t" $3 }' >> "$tmp/prose"
  done
  gawk -F'\t' -v intro="$intro" '
    function note(s, idx, file, line) {
      if (!(s in occ) || idx * 1000000 + line < occ[s]) { occ[s] = idx * 1000000 + line; at[s] = file ":" line }
    }
    FILENAME == ARGV[1] { n++; S[n] = $2; termof[$2] = $1; next }
    FILENAME == ARGV[2] {
      if ($4 == "D") { if (!($5 in def)) { def[$5] = $1 * 1000000 + $3; defat[$5] = $2 ":" $3 } }
      else if ($2 != intro && ($5 in termof)) note($5, $1, $2, $3)
      next
    }
    {
      text = " " tolower($5) " "
      for (k = 1; k <= n; k++) {
        s = tolower(S[k]); rest = text
        while ((p = index(rest, s)) > 0) {
          before = substr(rest, p - 1, 1); after = substr(rest, p + length(s), 1)
          if (before !~ /[a-z0-9]/ && after !~ /[a-z0-9]/) { note(S[k], $1, $2, $3); break }
          rest = substr(rest, p + 1)
        }
      }
    }
    END {
      for (k = 1; k <= n; k++) {
        s = S[k]; t = termof[s]
        if ((s in occ) && (t in def) && occ[s] < def[t]) {
          printf "%s: term-order: the term \"%s\" is used before its defining occurrence (%s)\n", at[s], s, defat[t]
          bad = 1
        }
      }
      exit bad
    }' "$tmp/spellings" "$tmp/calls" "$tmp/prose"
}

notation_files() {
  local up
  (cd "$docdir" && find notation -maxdepth 1 -name '*.typ' -type f 2>/dev/null | LC_ALL=C sort)
  up="$(printf '%s' "$doc" | sed 's|[^/][^/]*|..|g')"
  (cd "$docdir" && find notation -maxdepth 1 -name '*.typ' -type f 2>/dev/null | LC_ALL=C sort) \
    | while IFS= read -r f; do
        sed -n 's|^#import "/\([^"]*\.typ\)".*|\1|p' "$docdir/$f"
      done | LC_ALL=C sort -u | while IFS= read -r f; do
        [ -f "$root/$f" ] && printf '%s/%s\n' "$up" "$f"
      done
}

lint_notation_order() {
  local f i=0
  : > "$tmp/macros"; : > "$tmp/raw"; : > "$tmp/code"
  while IFS= read -r f; do
    gawk -v file="$f" '
      /^#let[ \t]+[A-Za-z_]/ {
        name = $0; sub(/^#let[ \t]+/, "", name); sub(/[^A-Za-z0-9_-].*/, "", name)
        label = ""
        if (prev ~ /^\/\/ introduced: <[^<>]+>[ \t]*$/) { label = prev; sub(/^\/\/ introduced: </, "", label); sub(/>[ \t]*$/, "", label) }
        print file "\t" NR "\t" name "\t" label "\t" (file ~ /^\.\.\// ? 1 : 0)
      }
      { prev = $0 }' "$docdir/$f" >> "$tmp/macros"
  done < <(notation_files)
  [ -s "$tmp/macros" ] || return 0
  for f in "${ordered[@]}"; do
    i=$((i + 1))
    gawk -v file="$f" -v idx="$i" '!/^[ \t]*\/\// { print idx "\t" file "\t" NR "\tR\t" $0 }' "$docdir/$f" >> "$tmp/raw"
    gawk -v mode=code -f "$prose" "$docdir/$f" \
      | gawk -F'\t' -v file="$f" -v idx="$i" '{ print idx "\t" file "\t" $1 "\tC\t" $3 }' >> "$tmp/code"
  done
  gawk -F'\t' '
    FILENAME == ARGV[1] { n++; MF[n] = $1; ML[n] = $2; MN[n] = $3; LB[n] = $4; SH[n] = $5; next }
    FILENAME == ARGV[2] {
      if ($5 ~ /^[ \t]*#(definition|notation|convention|theorem|proposition|corollary|lemma|example|remark)[(\[]/) { open = $1 * 1000000 + $3; openat = $2 ":" $3; openfile = $2 }
      for (k = 1; k <= n; k++) {
        if (LB[k] == "" || (k in start) || index($5, "<" LB[k] ">") == 0) continue
        if (openfile == $2) { start[k] = open; startat[k] = openat }
        else { start[k] = $1 * 1000000 + $3; startat[k] = $2 ":" $3 }
      }
      if ($5 ~ /\][ \t]*<[^<>]+>/) openfile = ""
      next
    }
    {
      for (k = 1; k <= n; k++) {
        if (k in use) continue
        rest = " " $5 " "
        while ((p = index(rest, MN[k])) > 0) {
          before = substr(rest, p - 1, 1); after = substr(rest, p + length(MN[k]), 1)
          if (before !~ /[A-Za-z0-9_.-]/ && after !~ /[A-Za-z0-9_-]/) { use[k] = $1 * 1000000 + $3; useat[k] = $2 ":" $3; break }
          rest = substr(rest, p + 1)
        }
      }
    }
    END {
      for (k = 1; k <= n; k++) {
        where = MF[k] ":" ML[k] ": notation-order: "
        if (LB[k] == "") { print where "the macro " MN[k] " has no introduced comment on the line before it"; bad = 1; continue }
        if (!(k in start) && SH[k] == 1 && !(k in use)) continue
        if (!(k in start)) { print where "the label <" LB[k] "> that introduces " MN[k] " is not in the sources"; bad = 1; continue }
        if ((k in use) && use[k] < start[k]) {
          print useat[k] ": notation-order: the macro " MN[k] " is used before <" LB[k] ">, which introduces it (" startat[k] ")"; bad = 1
        }
      }
      exit bad
    }' "$tmp/macros" "$tmp/raw" "$tmp/code"
}

raw_lines() {
  [ -f "$tmp/rawall" ] && return 0
  local f
  : > "$tmp/rawall"
  for f in "${ordered[@]}"; do
    gawk -v file="$f" '!/^[ \t]*\/\// { print file "\t" NR "\t" $0 }' "$docdir/$f" >> "$tmp/rawall"
  done
}

lint_forward_refs() {
  local rc
  harness forward-ref; rc=$?
  ((rc)) && return $rc
  jq -r '[.[].target] | unique | .[]' "$tmp/q-forward-ref.json" > "$tmp/targets" || return 3
  [ -s "$tmp/targets" ] || return 0
  raw_lines
  gawk -F'\t' -v main="$main" '
    FILENAME == ARGV[1] { n++; T[n] = $1; next }
    {
      for (k = 1; k <= n; k++) {
        if (k in at) continue
        rest = $3
        while ((p = index(rest, "@" T[k])) > 0) {
          if (substr(rest, p + 1 + length(T[k]), 1) !~ /[A-Za-z0-9_:-]/) { at[k] = $1 ":" $2; break }
          rest = substr(rest, p + 1)
        }
        if (!(k in at) && index($3, "ref(<" T[k] ">") > 0) at[k] = $1 ":" $2
      }
    }
    END {
      for (k = 1; k <= n; k++)
        print ((k in at) ? at[k] : main) ": forward-refs: the reference to <" T[k] "> stands before it"
      exit 1
    }' "$tmp/targets" "$tmp/rawall"
}

lint_missing_proofs() {
  if ((!have_typst)); then
    echo "SKIP: missing-proofs: typst is not on PATH" >&2
    return 2
  fi
  if ! (cd "$docdir" && typst query --root "$root" --ignore-system-fonts --diagnostic-format short \
    "$main" "<missing-proof>" --field value) > "$tmp/missing.json" 2> "$tmp/q-err"; then
    cat "$tmp/q-err" >&2
    err "environment: typst query for <missing-proof> failed"
    return 3
  fi
  jq -r '.[]' "$tmp/missing.json" > "$tmp/missing" || return 3
  [ -s "$tmp/missing" ] || return 0
  raw_lines
  gawk -F'\t' -v main="$main" '
    FILENAME == ARGV[1] { n++; K[n] = $1; next }
    { for (k = 1; k <= n; k++) if (!(k in at) && index($3, "<" K[k] ">") > 0) at[k] = $1 ":" $2 }
    END {
      for (k = 1; k <= n; k++) {
        if (K[k] ~ /^unlabelled /) print main ": missing-proofs: " K[k] " has no label, so it can have no proof"
        else print ((k in at) ? at[k] : main) ": missing-proofs: <" K[k] "> does not have exactly one #proof-of"
      }
      exit 1
    }' "$tmp/missing" "$tmp/rawall"
}

lint_term_registry() {
  local rc
  harness registry-labels; rc=$?
  ((rc)) && return $rc
  harness defterm; rc=$?
  ((rc)) && return $rc
  jq -r '.[0][] | [.term, .label, .found] | @tsv' "$tmp/q-registry-labels.json" > "$tmp/entries" || return 3
  jq -r '.[]' "$tmp/q-defterm.json" > "$tmp/defterms" || return 3
  [ -f "$docdir/terms.typ" ] || { err "environment: $docdir/terms.typ is missing"; return 3; }
  gawk -F'\t' '
    FILENAME == ARGV[1] { count[$0]++; next }
    FILENAME == ARGV[2] { n++; T[n] = $1; L[n] = $2; F[n] = $3; next }
    { for (k = 1; k <= n; k++) if (!(k in line) && index($0, "term: \"" T[k] "\"") > 0) line[k] = FNR }
    END {
      for (k = 1; k <= n; k++) {
        where = "terms.typ" ((k in line) ? ":" line[k] : "") ": term-registry: "
        c = count[T[k]] + 0
        if (c == 0) { print where "the term \"" T[k] "\" has no defining occurrence"; bad = 1 }
        else if (c > 1) { print where "the term \"" T[k] "\" has " c " defining occurrences"; bad = 1 }
        if (F[k] != 1) { print where "the label <" L[k] "> of the term \"" T[k] "\" is on " F[k] " elements of the document"; bad = 1 }
      }
      exit bad
    }' "$tmp/defterms" "$tmp/entries" "$docdir/terms.typ"
}

failed=0; broken=0; skipped=0; counts=()
for l in "${selected[@]}"; do
  "lint_${l//-/_}" > "$tmp/out-$l" 2> "$tmp/err-$l"; rc=$?
  cat "$tmp/out-$l"
  cat "$tmp/err-$l" >&2
  case "$rc" in
    0) ;;
    1) failed=$((failed + 1)) ;;
    2) skipped=$((skipped + 1)) ;;
    *) broken=$((broken + 1)) ;;
  esac
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ]; then counts+=("$l $(wc -l < "$tmp/out-$l" | tr -d ' ')"); else counts+=("$l -"); fi
done

if ((report)); then
  for c in "${counts[@]}"; do printf 'report: %s\n' "$c"; done
fi
printf 'logos-manual-lint: %d lints run, %d failed, %d skipped\n' "${#selected[@]}" "$failed" "$skipped"
((broken == 0)) || exit 3
((report)) && exit 0
((failed == 0)) || exit 1
exit 0
