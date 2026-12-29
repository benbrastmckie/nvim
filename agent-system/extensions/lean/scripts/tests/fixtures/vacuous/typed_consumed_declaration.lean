-- Synthetic fixture for test-lean-vacuous-census.sh. Mirrors the measured false-positive shape:
-- a typed trivial proof whose proposition is genuinely True at this instantiation (no
-- assumption is declared) and whose proof is consumed elsewhere.
theorem envAssumed : (Sys).assumptions env := trivial
