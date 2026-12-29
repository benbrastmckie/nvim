-- Synthetic fixture for test-lean-vacuous-census.sh: a type ascription is present, but nothing
-- anywhere in the resolved roots references this declaration's name. A typed-but-dead trivial
-- proof carries no load and is indistinguishable in effect from a placeholder. BLOCKING.
theorem orphanTyped : SomeProp := trivial
