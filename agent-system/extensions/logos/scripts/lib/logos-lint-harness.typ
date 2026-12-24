// logos-lint-harness.typ -- the query harness logos-manual-lint.sh runs against a document's
// compiled form. It is never built into a PDF and it is generic: it names no house template,
// no notation file, and no statement-environment implementation of its own, so it carries no
// dependency on any one consuming document's own house style assets.
//
// It includes the document's main file, so that a query sees the whole document, and emits
// what three of the nine lints read as metadata:
//
//   <term-registry>    the registry of the document's terms.typ, as data
//   <registry-labels>  for each entry of the registry, its term, its label, and the number
//                      of elements of the document that carry that label
//   <forward-ref>      one for each reference that stands before its target, with the
//                      target's label and the page of the reference
//
// The document itself is expected to emit <defterm> (one per defining occurrence of a term)
// and <missing-proof> (one per provable statement with no label, or with zero or more than one
// proof) through its own house template's commands -- this harness does not supply those
// commands itself.
//
// logos-manual-lint.sh runs, from the document's own Typst root,
//
//   typst query --root . --input doc=NAME --input main=FILE logos-lint-harness.typ \
//     '<label>' --field value
//
// where NAME is the document directory under the root and FILE is the main file, relative to
// the document directory. Both inputs are required.

#let doc = sys.inputs.at("doc")
#let main = sys.inputs.at("main")

#import "/" + doc + "/terms.typ": terms

#include "/" + doc + "/" + main

#metadata(terms) <term-registry>

#context [
  #metadata(terms.map(e => (term: e.term, label: e.label, found: query(label(e.label)).len()))) <registry-labels>
]

// A reference is a forward reference when its target lies after it on the page or on a later
// page. The link from a statement to its proof is a link, not a reference, so it is not
// walked. A citation has no target in the document and is skipped.
#context {
  let after(a, b) = {
    let pa = a.position()
    let pb = b.position()
    pa.page > pb.page or (pa.page == pb.page and pa.y > pb.y)
  }
  for r in query(ref) {
    let hits = query(r.target)
    if hits.len() == 1 and after(hits.first().location(), r.location()) {
      [#metadata((target: str(r.target), page: r.location().page())) <forward-ref>]
    }
  }
}
