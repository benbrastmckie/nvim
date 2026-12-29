-- Synthetic fixture for test-lean-vacuous-census.sh: `trivial` appears only inside a comment or
-- a string literal, never as a declaration body. Must not be counted at all (not even as
-- unclassified).
-- theorem commentedOut : P := trivial
def strLit : String := "trivial"
