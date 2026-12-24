#!/usr/bin/env bash
# test-logos-manual-lint.sh -- narrow, fixture-driven suite for logos-manual-lint.sh.
#
# Fixtures are built inline via heredocs into a mktemp -d workdir created at suite start;
# nothing here depends on the consumer repository this extension's lint was ported from, or on
# any real specs/ tree. Class B strict mode (a PASSED/FAILED-counter harness that reports every
# case, not abort on the first failure).
#
# Each case builds a complete, minimal Typst root from build_base() (a self-contained
# house-style stand-in using the thmbox package, never the consuming document's own house.typ)
# and then overlays the one file that makes the case compliant or non-compliant, mirroring the
# ported lint's own live upstream test design (one case built from a common base, differing in
# one file).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINT="${SCRIPT_DIR}/../logos-manual-lint.sh"

PASSED=0
FAILED=0

pass() { echo "[PASS] $1"; PASSED=$((PASSED + 1)); }
fail() { echo "[FAIL] $1"; FAILED=$((FAILED + 1)); }
info() { echo "[INFO] $1"; }

if [[ ! -x "$LINT" ]]; then
  fail "prerequisite: $LINT is not executable (or does not exist)"
  echo ""
  echo "$PASSED passed, $FAILED failed"
  exit 1
fi

HAVE_TYPST=0
command -v typst >/dev/null 2>&1 && HAVE_TYPST=1
HAVE_GAWK=0
command -v gawk >/dev/null 2>&1 && HAVE_GAWK=1
HAVE_JQ=0
command -v jq >/dev/null 2>&1 && HAVE_JQ=1

if [[ "$HAVE_GAWK" -eq 0 || "$HAVE_JQ" -eq 0 ]]; then
  fail "prerequisite: gawk and jq must both be on PATH to run this suite"
  echo ""
  echo "$PASSED passed, $FAILED failed"
  exit 1
fi

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

# assert_exit CASE_NAME EXPECTED_EXIT ACTUAL_EXIT
assert_exit() {
  local name="$1" expected="$2" actual="$3"
  if [[ "$actual" -eq "$expected" ]]; then
    pass "${name}: exit code ${actual} (expected ${expected})"
  else
    fail "${name}: exit code ${actual}, expected ${expected}"
  fi
}

# assert_contains CASE_NAME OUTPUT NEEDLE
assert_contains() {
  local name="$1" output="$2" needle="$3"
  if [[ "$output" == *"$needle"* ]]; then
    pass "${name}: output contains '${needle}'"
  else
    fail "${name}: output does NOT contain '${needle}'"
    info "  --- actual output ---"
    while IFS= read -r line; do info "  $line"; done <<< "$output"
  fi
}

# assert_not_contains CASE_NAME OUTPUT NEEDLE
assert_not_contains() {
  local name="$1" output="$2" needle="$3"
  if [[ "$output" != *"$needle"* ]]; then
    pass "${name}: output does NOT contain '${needle}'"
  else
    fail "${name}: output unexpectedly contains '${needle}'"
    info "  --- actual output ---"
    while IFS= read -r line; do info "  $line"; done <<< "$output"
  fi
}

# build_base DIR -- a complete, minimal, self-contained Typst root at DIR: a shared
# template-core.typ (a thmbox-based stand-in for a real consuming document's own house.typ,
# implementing only what the nine lints need to see: statement environments, #proof-of,
# #defterm/#term/#gloss) and a document directory with one chapter, one appendix file, a
# terms.typ with one registered term ("widget"), and a main file Base.typ. Every case below
# copies this tree and overlays the one file that makes it compliant or non-compliant.
build_base() {
  local dir="$1"
  mkdir -p "$dir/shared" "$dir/document/chapters" "$dir/document/appendix"

  cat > "$dir/shared/template-core.typ" <<'EOF'
#import "@preview/thmbox:0.3.0": thmbox, thmbox-init, sectioned-counter

#let environment-counter = counter("stmt-env")

#let statement(variant) = (..args) => {
  let pa = args.pos()
  let title = if pa.len() == 2 { [(#pa.first())] } else { none }
  let body = pa.last()
  thmbox(
    variant: variant,
    title: title,
    body: body,
    numbering: "1.1",
    counter: environment-counter,
  )
}

#let definition = statement("Definition")
#let theorem = statement("Theorem")
#let proposition = statement("Proposition")
#let corollary = statement("Corollary")
#let lemma = statement("Lemma")
#let example = statement("Example")
#let remark = statement("Remark")
#let notation = statement("Notation")
#let convention = statement("Convention")

#let provable-kinds = ("thm", "prop", "cor", "lem")
#let provable-variants = ("Theorem", "Proposition", "Corollary", "Lemma")

#let proof-link(it) = {
  it
  if it.has("label") {
    let key = str(it.label)
    if key.split(":").first() in provable-kinds {
      context {
        let hits = query(label("prf:" + key))
        if hits.len() != 1 {
          [#metadata(key) <missing-proof>]
        }
      }
    }
  } else {
    let variant = if it.supplement.has("text") { it.supplement.text } else { "" }
    if variant in provable-variants {
      [#metadata("unlabelled " + variant) <missing-proof>]
    }
  }
}

#let proof-of(target, body) = [
  #block[*Proof of #ref(target).* #body] #label("prf:" + str(target))
]

#let statement-rules(body) = {
  show figure.where(kind: "thmbox"): proof-link
  show: thmbox-init()
  show: sectioned-counter(environment-counter, level: 1)
  body
}

#let term-entry(registry, spelling, command, variants: true) = {
  let hits = registry.filter(e => e.term == spelling or (variants and spelling in e.variants))
  if hits.len() == 0 { panic(command + ": \"" + spelling + "\" not in terms.typ") }
  hits.first()
}

#let defterm(registry, spelling, ..shown) = {
  let body = if shown.pos().len() > 0 { shown.pos().first() } else { spelling }
  let entry = term-entry(registry, spelling, "defterm", variants: false)
  [#metadata(entry.term) <defterm>]
  emph(body)
}

#let term(registry, spelling, ..shown) = {
  let entry = term-entry(registry, spelling, "term")
  let body = if shown.pos().len() > 0 { shown.pos().first() } else { spelling }
  body
}

#let gloss(registry, spelling, ..shown) = {
  let _ = term-entry(registry, spelling, "gloss")
  if shown.pos().len() > 0 { shown.pos().first() } else { spelling }
}

#let house-document(title: none, body) = {
  show: statement-rules
  body
}
EOF

  cat > "$dir/document/terms.typ" <<'EOF'
#let terms = (
  (term: "widget", variants: ("widgets",), label: "def:widget"),
)
EOF

  cat > "$dir/document/template.typ" <<'EOF'
#import "/shared/template-core.typ": *
#import "terms.typ": terms as registry

#let defterm = defterm.with(registry)
#let term = term.with(registry)
#let gloss = gloss.with(registry)

#let manual = house-document
EOF

  cat > "$dir/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF

  cat > "$dir/document/appendix/appendix-proofs.typ" <<'EOF'
#import "../template.typ": *

= Proofs

#proof-of(<thm:perp>)[By Definition @def:widget.]
EOF

  cat > "$dir/document/Base.typ" <<'EOF'
#import "template.typ": *

#show: manual.with(title: "Base")

#include "chapters/01-first.typ"

#include "appendix/appendix-proofs.typ"
EOF
}

# run_lint DIR ARGS... -- runs the lint against DIR/document (Base.typ) with the given extra
# args, capturing stdout+stderr and the exit code into OUT and RC (globals, by convention of
# this suite's case blocks below).
run_lint() {
  local dir="$1"; shift
  OUT="$(bash "$LINT" --root "$dir" --doc document --main Base.typ "$@" 2>&1)"
  RC=$?
}

# ------------------------------------------------------------------------------------------
# imports
# ------------------------------------------------------------------------------------------
d="$WORKDIR/imports-pass"; build_base "$d"
run_lint "$d" --only imports
assert_exit "imports pass" 0 "$RC"

d="$WORKDIR/imports-fail"; build_base "$d"
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *
#let stray = 1

= First

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only imports
assert_exit "imports fail" 1 "$RC"
assert_contains "imports fail" "$OUT" "imports:"

# ------------------------------------------------------------------------------------------
# semicolons
# ------------------------------------------------------------------------------------------
d="$WORKDIR/semicolons-pass"; build_base "$d"
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

A widget has two parts: the holder, which is required; and the phase, which is optional.

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only semicolons
assert_exit "semicolons pass (colon precedes)" 0 "$RC"

d="$WORKDIR/semicolons-fail"; build_base "$d"
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

A widget is useful; it helps.

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only semicolons
assert_exit "semicolons fail (no colon precedes)" 1 "$RC"
assert_contains "semicolons fail" "$OUT" "semicolons:"

# ------------------------------------------------------------------------------------------
# proof-placement
# ------------------------------------------------------------------------------------------
d="$WORKDIR/proof-placement-pass"; build_base "$d"
run_lint "$d" --only proof-placement
assert_exit "proof-placement pass" 0 "$RC"

d="$WORKDIR/proof-placement-fail"; build_base "$d"
cat >> "$d/document/chapters/01-first.typ" <<'EOF'

#proof-of(<thm:perp>)[A proof placed in the chapter, which this rule bars.]
EOF
run_lint "$d" --only proof-placement
assert_exit "proof-placement fail" 1 "$RC"
assert_contains "proof-placement fail" "$OUT" "proof-placement:"

# ------------------------------------------------------------------------------------------
# notation-order
# ------------------------------------------------------------------------------------------
d="$WORKDIR/notation-order-pass"; build_base "$d"
mkdir -p "$d/document/notation"
cat > "$d/document/notation/doc-notation.typ" <<'EOF'
// introduced: <def:widget>
#let wid = math.upright("W")
EOF
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

The notation $wid$ is used only after its introduction.

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only notation-order
assert_exit "notation-order pass" 0 "$RC"

d="$WORKDIR/notation-order-fail"; build_base "$d"
mkdir -p "$d/document/notation"
cat > "$d/document/notation/doc-notation.typ" <<'EOF'
// introduced: <def:widget>
#let wid = math.upright("W")
EOF
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

The notation $wid$ is used ahead of its introduction.

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only notation-order
assert_exit "notation-order fail" 1 "$RC"
assert_contains "notation-order fail" "$OUT" "notation-order:"

# ------------------------------------------------------------------------------------------
# lean-names (and its clean SKIP when no --lean-root is given for a document that has a
# pointer)
# ------------------------------------------------------------------------------------------
d="$WORKDIR/lean-names-pass"; build_base "$d"
mkdir -p "$d/lean/Demo"
cat > "$d/lean/Demo/Steps.lean" <<'EOF'
namespace Demo
theorem widget : True := trivial
end Demo
EOF
cat >> "$d/document/chapters/01-first.typ" <<'EOF'

#leansrc("Demo.Steps", "widget")
EOF
run_lint "$d" --lean-root "$d/lean/Demo" --only lean-names
assert_exit "lean-names pass (resolves)" 0 "$RC"

d="$WORKDIR/lean-names-fail"; build_base "$d"
mkdir -p "$d/lean/Demo"
cat > "$d/lean/Demo/Steps.lean" <<'EOF'
namespace Demo
theorem widget : True := trivial
end Demo
EOF
cat >> "$d/document/chapters/01-first.typ" <<'EOF'

#leansrc("Demo.Steps", "nosuchdecl")
EOF
run_lint "$d" --lean-root "$d/lean/Demo" --only lean-names
assert_exit "lean-names fail (unresolved)" 1 "$RC"
assert_contains "lean-names fail" "$OUT" "lean-names:"

run_lint "$d" --only lean-names
assert_exit "lean-names SKIP (pointer present, no --lean-root)" 0 "$RC"
assert_contains "lean-names SKIP (pointer present, no --lean-root)" "$OUT" "SKIP"

d="$WORKDIR/lean-names-correspondence"; build_base "$d"
mkdir -p "$d/lean/Demo"
cat > "$d/lean/Demo/Steps.lean" <<'EOF'
namespace Demo
theorem widget : True := trivial
end Demo
EOF
cat > "$d/document/correspondence.typ" <<'EOF'
// correspondence.typ -- one row resolved the same way a #leansrc call is.
#let correspondence = (
  (label: "thm:perp", status: "differs", lean: ((module: "Demo.Steps", name: "widget"),), note: []),
)
EOF
run_lint "$d" --lean-root "$d/lean/Demo" --only lean-names
assert_exit "lean-names pass (correspondence.typ declaration resolves)" 0 "$RC"

cat > "$d/document/correspondence.typ" <<'EOF'
#let correspondence = (
  (label: "thm:perp", status: "differs", lean: ((module: "Demo.Steps", name: "nosuchdecl"),), note: []),
)
EOF
run_lint "$d" --lean-root "$d/lean/Demo" --only lean-names
assert_exit "lean-names fail (correspondence.typ declaration unresolved)" 1 "$RC"
assert_contains "lean-names fail (correspondence.typ declaration unresolved)" "$OUT" "lean-names:"

# ------------------------------------------------------------------------------------------
# term-order
# ------------------------------------------------------------------------------------------
d="$WORKDIR/term-order-pass"; build_base "$d"
run_lint "$d" --only term-order
assert_exit "term-order pass" 0 "$RC"

d="$WORKDIR/term-order-fail"; build_base "$d"
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

A widget is useful, before the term is ever defined.

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only term-order
assert_exit "term-order fail" 1 "$RC"
assert_contains "term-order fail" "$OUT" "term-order:"

# ------------------------------------------------------------------------------------------
# forward-refs
# ------------------------------------------------------------------------------------------
d="$WORKDIR/forward-refs-pass"; build_base "$d"
run_lint "$d" --only forward-refs
assert_exit "forward-refs pass" 0 "$RC"

d="$WORKDIR/forward-refs-fail"; build_base "$d"
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

See @thm:perp for the result, cited before it appears.

#defterm("widget")
#definition("Widget")[A _widget_ is a thing.] <def:widget>

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only forward-refs
assert_exit "forward-refs fail" 1 "$RC"
assert_contains "forward-refs fail" "$OUT" "forward-refs:"

# ------------------------------------------------------------------------------------------
# missing-proofs
# ------------------------------------------------------------------------------------------
d="$WORKDIR/missing-proofs-pass"; build_base "$d"
run_lint "$d" --only missing-proofs
assert_exit "missing-proofs pass" 0 "$RC"

d="$WORKDIR/missing-proofs-fail"; build_base "$d"
cat > "$d/document/appendix/appendix-proofs.typ" <<'EOF'
#import "../template.typ": *

= Proofs
EOF
run_lint "$d" --only missing-proofs
assert_exit "missing-proofs fail (no proof)" 1 "$RC"
assert_contains "missing-proofs fail" "$OUT" "missing-proofs:"

# ------------------------------------------------------------------------------------------
# term-registry
# ------------------------------------------------------------------------------------------
d="$WORKDIR/term-registry-pass"; build_base "$d"
run_lint "$d" --only term-registry
assert_exit "term-registry pass" 0 "$RC"

d="$WORKDIR/term-registry-fail"; build_base "$d"
cat > "$d/document/terms.typ" <<'EOF'
#let terms = (
  (term: "widget", variants: ("widgets",), label: "def:widget"),
  (term: "gadget", variants: (), label: "def:gadget"),
)
EOF
run_lint "$d" --only term-registry
assert_exit "term-registry fail (unregistered defterm)" 1 "$RC"
assert_contains "term-registry fail" "$OUT" "term-registry:"

# ------------------------------------------------------------------------------------------
# Clean degradation: the three harness-based lints SKIP (not fail) when the document directory
# has no terms.typ at all -- the condition those three lints all share.
# ------------------------------------------------------------------------------------------
d="$WORKDIR/no-terms-skip"; build_base "$d"
rm -f "$d/document/terms.typ"
cat > "$d/document/template.typ" <<'EOF'
#import "/shared/template-core.typ": *

#let manual = house-document
EOF
cat > "$d/document/chapters/01-first.typ" <<'EOF'
#import "../template.typ": *

= First

#theorem("Perpetuity")[Every widget perpetuates.] <thm:perp>
EOF
run_lint "$d" --only term-order,forward-refs,term-registry
assert_exit "clean SKIP: three harness-based lints, no terms.typ" 0 "$RC"
assert_contains "clean SKIP: three harness-based lints, no terms.typ" "$OUT" "SKIP"
assert_not_contains "clean SKIP: three harness-based lints, no terms.typ" "$OUT" "[FAIL]"

# ------------------------------------------------------------------------------------------
# CLI contract: no --doc -> exit 2; nonexistent --doc -> exit 2; --help -> exit 0.
# ------------------------------------------------------------------------------------------
d="$WORKDIR/cli"; build_base "$d"
bash "$LINT" --root "$d" --main Base.typ >/dev/null 2>&1; ec_nodoc=$?
assert_exit "CLI: no --doc given" 2 "$ec_nodoc"

bash "$LINT" --root "$d" --doc does-not-exist --main Base.typ >/dev/null 2>&1; ec_baddoc=$?
assert_exit "CLI: nonexistent --doc" 2 "$ec_baddoc"

bash "$LINT" --help >/dev/null 2>&1; ec_help=$?
assert_exit "CLI: --help" 0 "$ec_help"

# ------------------------------------------------------------------------------------------
# Full run over the clean base: all nine lints pass together, and --report exits 0 with a
# count line per lint.
# ------------------------------------------------------------------------------------------
d="$WORKDIR/full-pass"; build_base "$d"
run_lint "$d"
assert_exit "full run: all nine lints, clean base" 0 "$RC"
assert_contains "full run: all nine lints, clean base" "$OUT" "9 lints run, 0 failed"

run_lint "$d" --report
assert_exit "report mode: clean base" 0 "$RC"
assert_contains "report mode: clean base" "$OUT" "report: imports 0"

if [[ "$HAVE_TYPST" -eq 0 ]]; then
  info "typst is not on PATH in this environment -- the compile-dependent cases above still ran, since the test harness never special-cased HAVE_TYPST; a missing typst would have surfaced as a SKIP in those cases' own output, inspected above, not as a silent pass."
fi

echo ""
echo "$PASSED passed, $FAILED failed"
if [[ "$FAILED" -eq 0 ]]; then
  exit 0
else
  exit 1
fi
