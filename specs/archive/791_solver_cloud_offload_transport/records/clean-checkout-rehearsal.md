# Clean-Checkout Rehearsal

A second, genuinely clean checkout of the target repository (a plain `git clone` of the local
repository into a scratch directory, no network round trip) was used to prove the whole sequence
works from a tree with no local build state at all.

## Clean-tree preconditions

```
$ git clone <local-repo> <scratch-dir>
$ ls .lake
ls: cannot access '.lake': No such file or directory
```
No `.lake/build`, no `.lake/packages`, and (a fortiori) no local Lake cache entry for
`ControlsExpect` -- the checkout had never been touched by Lake at all.

**A real design gap was found and fixed by this rehearsal**, before the rehearsal itself could
succeed:

1. `solver-offload-preflight.sh` did not accept a `--repo` argument or check toolchain/
   dependency resolution at all -- added check (h): `toolchain_assert_staging_support` plus a
   dependency-resolution check (`lake env printenv`, confirmed live to clone every pinned
   dependency at its EXACT manifest revision, never an upgrade -- this is also the precondition
   `fingerprint_compute` needs, since its native-set derivation reads each dependency's own
   `.lake/packages/<dep>/lakefile.*`, which does not exist pre-resolution).
2. **A genuine fingerprint non-determinism bug**: computing the fingerprint from this clean,
   dependency-resolved-but-never-built checkout produced a DIFFERENT value than the one computed
   from the original, fully-built local checkout, for the IDENTICAL pinned dependency set. Root
   cause: the fingerprint library's native-building-set derivation used TWO detectors (an
   empirical `.so`-presence check, preferred when available, and a static lakefile-declaration
   fallback), and one dependency (`Qq`) had a `.so` present on the fully-built machine (forced
   there, apparently, by some other precompiled package depending on it) but declares NEITHER
   `precompileModules` NOR `extern_lib` in its own lakefile -- so the two checkouts' native-sets
   differed (`{smt, Qq, cvc5, auto}` vs `{smt, cvc5, auto}`) despite identical pins. Fixed:
   dropped the empirical detector entirely; the native-set is now derived from the STATIC
   declaration alone, which is a pure function of the repository's own pinned state and
   therefore identical on any checkout. **The Phase 5 snapshot was regenerated** (the old one's
   stamped fingerprint, computed under the old two-detector formula, no longer matched) --
   `467144359` deleted, `467177879` created in its place with the corrected fingerprint
   `fp:7fc83a6f71bf82438042a49e5c3b448a67b6a1788c0c4b0eba3c47d064223fcf`, cold build 1104 s /
   1329 jobs, confirmed via a second real `--create` run.

`solver-offload-preflight.sh --repo <clean-checkout> --server-type ccx43 --location hel1
--ssh-key hamsa` against the real account, every check PASS, including the new check (h):
```
[PASS] toolchain_assert_staging_support: resolved Lake (Lake version 5.0.0-src+eb6cafb (Lean version 4.35.0)) exposes stage and unstage
[PASS] (h) toolchain resolution and staging-subcommand assertion for <clean-checkout>
[PASS] (h) dependencies resolve at their pinned revisions for <clean-checkout>
=== preflight PASS: all checks succeeded ===
```

## The real run, end to end, from the clean checkout

`solver-offload-run.sh --repo <clean-checkout> --package LogosAgentSystems --target
ControlsExpect --server-type ccx43 --location hel1 --ssh-key hamsa --run-id clean-checkout-1`,
against the real account, SUCCEEDED on the first attempt (no further fixes needed once the
fingerprint determinism bug above was corrected):

```
=== step: preflight (run clean-checkout-1) ===
...
=== step: provision (run clean-checkout-1) ===
[INFO] provision: using fingerprint-matching snapshot 467177879 (fp:7fc83a6f71bf82438042a49e5c3b448a67b6a1788c0c4b0eba3c47d064223fcf)
=== step: sync (run clean-checkout-1) ===
=== step: build (run clean-checkout-1) ===
=== step: stage (run clean-checkout-1) ===
=== step: return (run clean-checkout-1) ===
=== step: unstage (run clean-checkout-1) ===
=== step: destroy (run clean-checkout-1) ===
Waiting for delete_server (server: 179869596) ...
Waiting for delete_server (server: 179869596) ... done
Server 179869596 deleted
[DESTROYED] server 179869596 (run clean-checkout-1)
```

The `[INFO] provision: using fingerprint-matching snapshot ...` line is the direct evidence that
the run used the WARM SNAPSHOT, not a cold image -- the fingerprint matched from a tree with no
build state at all, exactly the case the warm-image mechanism exists to serve. No `[FAIL]` line
anywhere in the trace.

## Replay confirmed in the clean checkout too

```
$ elan run leanprover/lean4:v4.35.0 lake build ControlsExpect
✔ [2/3] Unpacked LogosAgentSystems.SF1.Controls.Expect
Build completed successfully (3 jobs).
```
`Unpacked`, not `Built` -- the control's outputs landed and replayed in the clean checkout
without re-solving, identically to Phase 7's own proof in the original checkout.

## Disposal

`hcloud server list` reported zero servers account-wide immediately after this run closed. The
temporary checkout directory was deleted after the rehearsal completed.

## Summary

| Claim | Evidence |
|---|---|
| The clean checkout starts with no local build state | Direct `ls .lake` failure before anything ran |
| Every precondition passes in the clean checkout, including toolchain-pin resolution | `solver-offload-preflight.sh`'s own PASS lines, including the new check (h) |
| The run used the snapshot (fingerprint matched from a tree with no build state) | The `provision` step's own `[INFO] ... using fingerprint-matching snapshot` line |
| The control's outputs landed and replayed without re-solving | `Unpacked`, not `Built`, identical to Phase 7 |
| The machine was destroyed and the temporary checkout deleted | `hcloud server list` empty; checkout directory removed |
