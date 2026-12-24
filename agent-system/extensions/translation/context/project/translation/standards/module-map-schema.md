# Module Map Schema

The machine-readable layering map a port's governing record produces at stage 1 of the pipeline
(`patterns/port-pipeline-stages.md`), and the schema the module-layering lint validates against.

## Shape

```json
{
  "layers": ["pure", "io", "domain", "cycle", "drivers"],
  "modules": {
    "<module-name>": {
      "layer": "<one of the layers array, in order>",
      "imports": ["<module-name>", "..."],
      "import_layers": ["<layer-name>", "..."]
    }
  }
}
```

- `layers` -- an ordered array of layer names, lowest first. Order is positional: a layer's
  index in this array is its rank, and rank is what "lower" and "higher" mean below. A real
  port's layer set is typically `pure` (no I/O), `io`, `domain`, `cycle`, `drivers`, but the
  names and count are per-repository; only the ordering property matters to the invariant.
- `modules.<name>.layer` -- the single layer this module is assigned to. Every module has
  exactly one layer.
- `modules.<name>.imports` -- the complete list of other modules this module actually imports,
  both lower-layer and same-layer. This is the authoritative edge list the invariant below is
  checked against; it is not limited to same-layer imports.
- `modules.<name>.import_layers` -- the set of layer names this module is declared to import
  from, independent of which specific modules. Used as a module-level consistency check (see
  "Secondary Check" below), not as a substitute for the per-edge check.

## The Import-Direction Invariant, as a Decidable Predicate

For every module `M` and every module `T` named in `M.imports`, let `rank(X)` be `X.layer`'s
index in the `layers` array (lower index = lower layer). Exactly one of three cases holds, and
each is independently decidable from the map alone:

1. **`rank(T) < rank(M)`** (strictly lower layer) -- **ALLOW**, unconditionally. A module may
   always import a module of a strictly lower layer.
2. **`rank(T) == rank(M)`** (same layer) -- **ALLOW if and only if `T` appears in `M.imports`**,
   which it does by construction of this check (the edge is already being examined because it is
   in `M.imports`) -- so a same-layer edge present in the map is always structurally allowed by
   this half; same-layer import is gated entirely by *whether the edge is declared at all*, not
   by a further condition once declared. There is no undeclared-same-layer case to check,
   because the map only contains declared edges.
3. **`rank(T) > rank(M)`** (strictly higher layer) -- **REJECT, unconditionally.** An edge
   pointing to a higher layer than its own importer is a layering violation regardless of any
   other field; there is no condition under which this case is permitted.

Restated as the two rejection conditions the lint must implement, each independently sufficient:

- **Upward-import rejection**: `rank(T) > rank(M)` for any `T` in `M.imports`. Reject with a
  message naming `M`, `T`, and both ranks. This is the invariant's "may import any lower layer"
  half, stated by its negation.
- **(No same-layer rejection exists at the edge level.)** Because `imports` is the authoritative,
  fully-enumerated edge list, every same-layer entry in it is -- by definition of appearing there
  -- a declared same-layer import, which the invariant's own text ("a same-layer module only when
  its own `imports` list names it") permits. The lint's same-layer check is therefore not an
  edge-level rejection but the **secondary check** below: comparing the *declared* same-layer
  intent (`import_layers`) against the *actual* edge set, to catch a map authored inconsistently
  with itself.

## Secondary Check: `import_layers` Consistency

`import_layers` is a module's own declared summary of which layers it imports from. For each
module `M`:

- Compute `actual_layers = { rank(T).layer_name : T in M.imports }`.
- `M.import_layers` must equal `actual_layers` exactly (as sets). A mismatch -- `import_layers`
  naming a layer no actual import reaches, or omitting a layer an actual import does reach -- is
  a map-authoring error, reported separately from the per-edge upward-import rejection above,
  since it indicates the map itself is internally inconsistent rather than that a real import
  violates layering.

## What the Lint Owes, and What This Schema Already Settles

A module-layering lint implementing this schema has exactly two checks to run, both fully
specified above: the per-edge upward-import rejection, and the per-module `import_layers`
consistency check. Nothing about the invariant's meaning is left for the lint to design --
only the lint's own argument parsing, output format, and exit-code convention remain open.
