-- Synthetic fixture for test-lean-vacuous-census.sh: no type ascription between the name and
-- `:=`, so this *introduces* True rather than inhabiting a stated proposition. BLOCKING
-- unconditionally, regardless of any reference elsewhere.
def X := True
