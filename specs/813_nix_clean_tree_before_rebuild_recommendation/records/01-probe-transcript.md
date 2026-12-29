# Phase 1 Probe Transcript: Untracked `.nix` Files and `configurationRevision`

Scratch repo: `/tmp/claude-1000/s/655207660217/scratchpad/nix-clean-tree-probe` (session
scratchpad, not committed to this repository). `nix (Nix) 2.34.9`, `home-manager 26.05-pre`.

## Probe (a): untracked `.nix` module imported by a flake, `nix flake check`

Setup: minimal flake with `nixosConfigurations.probehost`; added `extra-module.nix`, imported it
from the (tracked) `configuration.nix`, left `extra-module.nix` untracked (`?? extra-module.nix`
in `git status --porcelain`).

Command: `nix --extra-experimental-features "nix-command flakes" flake check --no-build`

Result: **exit 1** (not a silent success, not a stale-success-while-omitting-the-change):

```
warning: Git tree '.../nix-clean-tree-probe' is dirty
evaluating flake...
checking flake output 'nixosConfigurations'...
error:
       … while checking the NixOS configuration 'nixosConfigurations.probehost'
       error: Path 'extra-module.nix' in the repository ".../nix-clean-tree-probe" is not tracked by Git.

       To make it visible to Nix, run:

       git -C ".../nix-clean-tree-probe" add "extra-module.nix"
```

**Correction to the task description's GROUNDING claim**: the claim characterized the failure as
either confusing or a silent stale-success. Empirically it is neither — Nix special-cases this
exact situation and names the untracked path plus the exact fix command. The real risk is not an
opaque failure; it is that a rebuild simply refuses to proceed until the file is staged, which is
still a surprise to a user who expected the working-tree copy of an unstaged-but-already-`git
add`ed-once file to be picked up (it is — see probe (b)) and assumed the same held for a
brand-new file.

## Probe (a), repeated: `nixos-rebuild build --flake`

Command: `nixos-rebuild build --flake ".#probehost"` (same dirty tree).

Result: **exit 1**, identical error surfaced through the `nixos-rebuild` wrapper:

```
error: Path 'extra-module.nix' in the repository ".../nix-clean-tree-probe" is not tracked by Git.
To make it visible to Nix, run:
git -C ".../nix-clean-tree-probe" add "extra-module.nix"
Command 'nix ... build ... .#nixosConfigurations."probehost".config.system.build.toplevel' returned non-zero exit status 1.
```

Same outcome through `nixos-rebuild`'s wrapper, confirming the behavior is not `flake check`-only.

## Probe (b): tracked file modified but NOT staged (contrast case)

Setup: `extra-module.nix` committed (now tracked); `configuration.nix` (tracked, already
committed) edited to add `environment.etc."unstaged-marker".text = "..."` and left unstaged
(`git status --porcelain` showed ` M configuration.nix`, nothing staged).

Command: `nix eval '.#nixosConfigurations.probehost.config.environment.etc' --apply 'e:
builtins.attrNames e'`

Result: `"unstaged-marker"` **is present** in the evaluated attribute set. Nix's git-tree fetcher
copies the current working-tree content of already-tracked files regardless of staging state; it
only excludes files that have never been `git add`ed at all. **This narrows the task
description's framing**: there is no separate "tracked but modified" risk distinct from the
untracked-file risk — a tracked file's unstaged edits are evaluated correctly. The landed
guidance must name the risk precisely as "never-tracked (never `git add`ed) files", not more
broadly as "any uncommitted change."

## Probe (c): `self.rev` vs `self.dirtyRev` and `system.configurationRevision`

Command (clean, fully committed tree): `nix eval '.#revInfo'` where `revInfo = { hasRev = self ?
rev; hasDirtyRev = self ? dirtyRev; revOrFallback = self.rev or (self.dirtyRev or
"unknown-dirty"); }`.

Result (clean): `{ hasDirtyRev = false; hasRev = true; revOrFallback =
"80595b357a4059ef33fff7d92dc640383e2fb8fe"; }`

Command (same expression, tree dirty — `flake.nix`/`configuration.nix` edited, unstaged):

Result (dirty): `{ hasDirtyRev = true; hasRev = false; revOrFallback =
"9743367e16db034f3ca7880c6040c2fdb9bc80f4-dirty"; }`

**Confirms the GROUNDING claim precisely**: on a dirty tree `self.rev` is absent entirely
(`hasRev = false`); `self.dirtyRev` is the fallback and carries a literal `-dirty` suffix on the
revision string. A flake using the common `system.configurationRevision = self.rev or
"unknown";` pattern (no `dirtyRev` fallback) loses the revision entirely on a dirty tree, landing
on the literal string `"unknown"` rather than any trace of the actual commit.

## Probe (d): home-manager — untracked module imported by `home.nix`

Setup: added `inputs.home-manager` (following `nixpkgs`) and a `homeConfigurations.probeuser`
output; added `extra-home-module.nix`, imported from the tracked `home.nix`, left
`extra-home-module.nix` untracked.

Command: `home-manager build --flake ".#probeuser"`

Result: **exit 1**, the identical Nix-level error surfaced through the `home-manager` CLI:

```
error: Path 'extra-home-module.nix' in the repository ".../nix-clean-tree-probe" is not tracked by Git.
To make it visible to Nix, run:
git -C ".../nix-clean-tree-probe" add "extra-home-module.nix"
```

**Confirms the guides must not drift**: `home-manager build --flake`/`switch --flake` hits the
exact same git-tree-copy mechanism as `nixos-rebuild --flake`, with the identical error shape.
The home-manager guide's new section states this by cross-reference to the rebuild guide rather
than re-deriving it.

## Summary of corrections carried into the landed content (Phase 1 tasks 3-4)

1. The failure mode for a never-tracked `.nix` file is a loud, specific, actionable error (names
   the path and the `git add` fix) — not "confusing" and not a silent stale success. State it as
   what it verifiably is.
2. The risk is scoped to files that have NEVER been `git add`ed, not to "any uncommitted change"
   — a tracked file's unstaged edits ARE picked up correctly. Phrase the guidance's check as
   "untracked `.nix`/`flake.lock` files", not "dirty tree" generically, so the guidance does not
   overclaim risk on ordinary WIP edits to already-tracked files.
3. `system.configurationRevision = self.rev or "unknown"` silently degrades to `"unknown"` on a
   dirty tree (no error, just information loss) — this is the one place where "silent" is the
   accurate word, and it is the recommendation's strongest motivating case for committing, not
   the untracked-file case (which already fails loudly on its own).
4. `home-manager build`/`switch --flake` behaves identically to `nixos-rebuild --flake`.

## Registration Description Review (Phase 1, task 5)

- `index-entries.json` summary for `nixos-rebuild-guide.md` ("NixOS system rebuild commands and
  workflows") and for `home-manager-guide.md` ("Home Manager CLI commands and configuration
  workflows"): both already generic enough to cover the new clean-tree section without being
  misleading. **Conclusion: no change required** for either summary string.
- `EXTENSION.md` lines 29-30 (Context list, one-liners per guide): these were specific enough
  ("System rebuild, testing, rollback" / "Home Manager CLI and configuration workflows") that
  the new section was not implied. **Conclusion: changed** — appended ", clean-tree check before
  rebuild" to both lines. `EXTENSION.md` is 33 lines total after the edit, well under its 60-line
  limit.
