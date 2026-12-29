---
paths: ["**/*.nix"]
---

# Nix Development Rules

## Path Pattern

Applies to: `**/*.nix`

## Formatting Standards

### Indentation
- Use 2 spaces for indentation
- Never use tabs
- Soft line limit: 100 characters (excluding leading indentation)

### Expression Layout
- Single-line expressions that fit must remain on one line
- Multi-line lists/attributes require each item on its own line
- Empty sets/lists format compactly: `{}` or `[]`
- First items cannot be placed alongside opening brackets

### Comments
- Use `#` line comments for documentation
- Block comments `/* */` should convert to line comments
- Multiline comments: delimiters on separate lines, content indented

## Module Patterns

### NixOS Module Structure
```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.myService;
in {
  options.services.myService = {
    enable = lib.mkEnableOption "my service";
    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port to listen on";
    };
  };

  config = lib.mkIf cfg.enable {
    # configuration here
  };
}
```

### Home Manager Module Structure
```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.myProgram;
in {
  options.programs.myProgram = {
    enable = lib.mkEnableOption "my program";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.myProgram ];
  };
}
```

### Standard Function Signatures
Declare only the arguments the module actually references, always keeping the `...` so the
module stays valid as callers pass more:
```nix
{ config, lib, pkgs, ... }:   # uses all three
{ pkgs, ... }:                # uses only pkgs
_:                            # uses none
```
Do not pad a signature out to `{ config, lib, pkgs, ... }:` for symmetry. `deadnix` reports any
argument that is declared and never referenced, and `statix`'s `empty_pattern` rejects a bare
`{ ... }:` in favour of `_:`, so a padded signature fails `nix flake check`.

### Options Definition
Always specify `type`, `default`, and `description`:
```nix
myOption = lib.mkOption {
  type = lib.types.str;
  default = "";
  description = "Description of the option";
};
```

### Priority Functions
- `lib.mkDefault` - Set overridable defaults
- `lib.mkForce` - Override values forcefully
- `lib.mkBefore` / `lib.mkAfter` - Control merge order for lists

## Flake Conventions

### Input Patterns
```nix
inputs = {
  nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  # Follow pattern for consistency
  home-manager.url = "github:nix-community/home-manager";
  home-manager.inputs.nixpkgs.follows = "nixpkgs";

  # Non-flake input
  neovim-config = {
    url = "github:user/config";
    flake = false;
  };
};
```

### Output Schema
```nix
outputs = { self, nixpkgs, ... }@inputs: {
  nixosConfigurations."hostname" = nixpkgs.lib.nixosSystem { ... };
  homeConfigurations."user" = home-manager.lib.homeManagerConfiguration { ... };
  packages."x86_64-linux".default = derivation;
  devShells."x86_64-linux".default = derivation;
  overlays.default = final: prev: { ... };
};
```

### Overlay Patterns
Use `final`/`prev` naming (not the deprecated `self`/`super`):
```nix
overlays.default = final: prev: {
  myPackage = prev.myPackage.overrideAttrs (oldAttrs: {
    # overrides
  });
};
```

## Naming Conventions

| Entity | Convention | Examples |
|--------|------------|----------|
| Package names | lowercase with hyphens | `my-package`, `claude-code` |
| Options paths | dot-separated | `services.myService.enable` |
| Variables | snake_case | `cfg`, `pkgs_unstable`, `my_overlay` |
| Attribute names | camelCase (nixpkgs) | `buildInputs`, `extraGroups` |
| Module arguments | lowercase | `config`, `lib`, `pkgs` |
| Overlay variables | `final`, `prev` | (not `self`, `super`) |

## Common Patterns

### Conditional Configuration
```nix
config = lib.mkIf cfg.enable {
  # applied only when enabled
};
```

### Let Bindings
Use for local definitions:
```nix
let
  cfg = config.services.myService;
  pkgs-unstable = inputs.nixpkgs-unstable.legacyPackages.${system};
in {
  # use cfg and pkgs-unstable
}
```

### Inherit
Use to reduce repetition:
```nix
{ inherit (pkgs) git vim; }
# equivalent to: { git = pkgs.git; vim = pkgs.vim; }
```

### Package Overrides
```nix
myPackage = pkgs.myPackage.override {
  enableFeature = true;
};

myPackage = pkgs.myPackage.overrideAttrs (oldAttrs: {
  patches = oldAttrs.patches ++ [ ./my-patch.patch ];
});
```

## Testing and Verification

### Clean Tree Before a Rebuild

Nix copies a git-tracked flake's tree into the store before evaluating it; a `.nix` module or
`flake.lock` that was never `git add`ed is invisible to that copy. Check before recommending or
running a rebuild:

```bash
git status --porcelain -- '*.nix' 'flake.lock'
```

A never-tracked file produces a loud, specific `exit 1` (names the path and the `git add` fix)
from both `nix flake check` and `nixos-rebuild build`/`home-manager build --flake` — not a
silent stale success. A tracked file's unstaged edits are evaluated correctly either way, so
this check targets untracked files specifically, not every uncommitted change. See
`context/project/nix/tools/nixos-rebuild-guide.md`'s "Before You Rebuild: Commit or Stage
First" section for the full reasoning, including the `system.configurationRevision` /
`self.rev` vs `self.dirtyRev` detail.

**Recommend, never commit autonomously**: surface the check's result and offer to commit or
stage the affected files; the user decides. A dirty `.claude-extensions.json` alone (routinely
regenerated by `deploy-headless.sh`) is not a reason to raise this.

### The Gate

`nix flake check` is authoritative and is expected to pass. Where the repository defines its
lints as `checks.<system>.*` flake outputs, that one command runs exactly what CI runs --
`statix`, `deadnix`, `nixfmt --check` and `shellcheck` among them -- so run it before handing
work back, not just `nixos-rebuild build`.

Two invocation details that silently produce a green result for the wrong reason:

- `deadnix` exits 0 on findings unless `--fail` is passed.
- `deadnix --exclude` takes a *variadic* list and matches literal paths, not globs, so a
  trailing path argument is swallowed as another exclude pattern. Feed paths from `find`
  instead.

### Orchestrator-Level Touched-Path Verification

A Nix-only touched-path edit (a home-manager module, a host's `hosts/` file, `flake.nix` itself)
has no covering suite in this agent system's own shell test corpus — no suite scans a consuming
repository's flake or module content, so adding a row for `.nix` paths to the suite-selection
data files would be dishonest coverage. The correct answer for "what should a Nix-only edit
verify" is a declared `verification_scope.project_gates` entry in the consuming repository's
own `.claude-extensions.json`, naming `nix flake check` (see "The Gate" above) as the gate
command. Both touched-path entry points (`verify-touched.sh` and `verify-deploy.sh
--gate8-touched`) honor a declared entry: a touched path the entry's `input_corpus` covers is
invoked through that gate instead of falling back to a full, unnarrowed battery or sweep. See
`context/standards/repo-level-declarations.md`'s "The verification_scope Entry Schema" section
for the full field schema this declaration uses.

A worked example (template, not a universal convention — `input_corpus` must name THIS
repository's own actual Nix-relevant directories, not the three illustrative paths below):

```json
{
  "verification_scope": {
    "project_gates": [
      {
        "name": "nix-flake-check",
        "command": "nix flake check",
        "input_corpus": ["flake.nix", "hosts/", "modules/"],
        "accepts_paths": false
      }
    ]
  }
}
```

`input_corpus` entries are matched as repo-root-relative path PREFIXES, never globs — a path
like `hosts/myhost/default.nix` is covered by the `hosts/` entry above because it starts with
that literal prefix, not because of any pattern expansion.

### Build Commands
```bash
# Check flake syntax and evaluate
nix flake check

# Build NixOS configuration
nixos-rebuild build --flake .#hostname

# Build Home Manager configuration
home-manager build --flake .#user

# Evaluate without building
nix eval .#nixosConfigurations.hostname.config.services
```

### Common Debug Commands
```bash
# Show flake outputs
nix flake show

# Enter a shell with dependencies
nix develop

# Build a specific package
nix build .#myPackage
```

## Do Not

- Use top-level `with pkgs;` (static analysis fails, unclear origins)
- Use `rec { ... }` (risk of infinite recursion, use `let ... in` instead)
- Use lookup paths `<nixpkgs>` (depends on external $NIX_PATH)
- Use bare URLs (RFC 45 deprecation; quote all URLs: `"https://..."`)
- Use `//` for nested updates (shallow merge loses nested data; use `lib.recursiveUpdate`)
- Hardcode store paths (non-reproducible)
- Omit type annotations in `mkOption` (validation failures)
- Use deprecated overlay variables `self`/`super` (use `final`/`prev`)

## Related Context

Load for detailed patterns:
- `@.claude/context/project/nix/domain/nix-language.md`
- `@.claude/context/project/nix/domain/flakes.md`
- `@.claude/context/project/nix/domain/nixos-modules.md`
- `@.claude/context/project/nix/domain/home-manager.md`
- `@.claude/context/project/nix/patterns/module-patterns.md`
- `@.claude/context/project/nix/patterns/overlay-patterns.md`
- `@.claude/context/project/nix/patterns/derivation-patterns.md`
- `@.claude/context/project/nix/standards/nix-style-guide.md`
