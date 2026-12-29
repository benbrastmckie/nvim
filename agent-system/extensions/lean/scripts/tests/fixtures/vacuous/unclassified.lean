-- Synthetic fixture for test-lean-vacuous-census.sh: a single-line trivial-bodied declaration
-- whose head this script's best-effort parser cannot attribute to a name (an anonymous
-- `instance`, which carries no identifier for the reference census to key on). Fail-closed:
-- BLOCKING, same as untyped.
instance : SomeClass := trivial
