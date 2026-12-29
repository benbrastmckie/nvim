-- Synthetic fixture for test-lean-vacuous-census.sh: the consumer that makes
-- typed_consumed_declaration.lean's `envAssumed` load-bearing.
def usesEnvAssumed : Model := modelOf envAssumed
