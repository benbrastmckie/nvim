#!/usr/bin/env bash
# logos-verify.sh -- the hooks.verification entry point this extension's own task type
# (`logos`) unlocks at gate-out. It locates the repository's Typst document directories under
# a `typst/` root, runs logos-manual-lint.sh over each, and reports per-document counts.
#
# Usage: bash logos-verify.sh [--root DIR]
#
#   --root DIR   the repository root to search from (default: the current directory).
#
# A "document directory" is a direct child of `<root>/typst/` that holds its own `terms.typ`
# file -- the one file every document under this house style declares (see
# ../context/project/logos/standards/manual-structure.md L31). A directory with no `terms.typ`
# (for example a `shared/` asset directory) is not a document and is skipped.
#
# Clean no-op: a repository with no `typst/` directory, or whose `typst/` directory holds no
# document directory, exits 0 with an explicit message. This is the expected state for a
# repository where this extension is loaded as a dependency of `typst` but no Logos manual
# lives in it (yet).
#
# An optional LOGOS_LEAN_ROOT environment variable, if set, is passed to every document's lint
# invocation as --lean-root; this script does not guess a Lean root on its own, since its
# location is a per-repository convention this extension does not standardise. A document with
# a Lean pointer and no LOGOS_LEAN_ROOT set degrades cleanly to a SKIP on the lean-names lint
# (see logos-manual-lint.sh's own clean-degradation contract) rather than failing the run.
#
# Exit codes: 0 every document's lints passed, or SKIPped cleanly, or no document directory
# was found; 1 at least one document had a real lint violation; 3 a lint broke outright on at
# least one document.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="."

err() { printf 'logos-verify: %s\n' "$*" >&2; }

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || { err "usage: bash logos-verify.sh [--root DIR]"; exit 2; }; root="$2"; shift 2 ;;
    --root=*) root="${1#--root=}"; shift ;;
    -h | --help)
      sed -n '2,/^set -u$/{/^set -u$/d;s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) err "unknown argument: $1"; exit 2 ;;
  esac
done

[ -d "$root" ] || { err "no such directory: $root"; exit 2; }
root="$(cd "$root" && pwd)"
typroot="$root/typst"

if [ ! -d "$typroot" ]; then
  printf 'logos-verify: no typst/ directory under %s -- nothing to check (clean no-op)\n' "$root"
  exit 0
fi

docs=()
while IFS= read -r -d '' d; do
  [ -f "$d/terms.typ" ] && docs+=("$(basename "$d")")
done < <(find "$typroot" -mindepth 1 -maxdepth 1 -type d -print0 | LC_ALL=C sort -z)

if [ "${#docs[@]}" -eq 0 ]; then
  printf 'logos-verify: typst/ under %s holds no document directory (no terms.typ found) -- nothing to check (clean no-op)\n' "$root"
  exit 0
fi

lean_args=()
if [ -n "${LOGOS_LEAN_ROOT:-}" ]; then
  lean_args=(--lean-root "$LOGOS_LEAN_ROOT")
fi

failed=0; broken=0
for d in "${docs[@]}"; do
  printf 'logos-verify: %s\n' "$d"
  bash "$here/logos-manual-lint.sh" --root "$typroot" --doc "$d" "${lean_args[@]}"
  rc=$?
  case "$rc" in
    0) ;;
    1) failed=$((failed + 1)) ;;
    *) broken=$((broken + 1)) ;;
  esac
done

printf 'logos-verify: %d document(s) checked, %d with violations, %d broken\n' "${#docs[@]}" "$failed" "$broken"
((broken == 0)) || exit 3
((failed == 0)) || exit 1
exit 0
