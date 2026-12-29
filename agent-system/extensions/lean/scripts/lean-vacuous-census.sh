#!/usr/bin/env bash
# lean-vacuous-census.sh -- three-way classification of trivial-bodied Lean declarations.
#
# WHY THIS EXISTS: a plain grep for a declaration whose body is True/Unit/trivial/Trivial cannot
# tell a load-bearing trivial proof (the proposition is genuinely True at that instantiation and
# something consumes the proof) from a papered-over placeholder (the declaration introduces a
# trivially-true proposition rather than inhabiting a stated one, or inhabits one nothing ever
# reads). Neither fact is visible in the body text alone, so this script narrows the ambiguity
# mechanically instead of asking an agent to assert it: a declaration carrying no type ascription
# between its name/binders and `:=` *introduces* True rather than inhabiting a stated
# proposition and is always BLOCKING; a declaration carrying an ascription is BLOCKING only when
# nothing else in the resolved source roots references its name (a dead inhabitant carries no
# load), and otherwise NON-BLOCKING with the ascribed proposition and its referencing sites
# recorded as evidence.
#
# CLASSES (see the per-site record's `class` field):
#   untyped        -- no type ascription between name/binders and `:=`. BLOCKING, unconditionally.
#   typed_consumed -- type ascription present AND at least one reference to the declaration's
#                     name exists elsewhere in the resolved roots. NON-BLOCKING.
#   typed_orphan   -- type ascription present, zero references anywhere in the resolved roots.
#                     BLOCKING.
#   unclassified   -- a single-line trivial-bodied declaration whose head this script's
#                     best-effort parser cannot attribute to a name (e.g. an anonymous
#                     `instance : T := trivial`), or whose head contains more than one
#                     depth-zero `:=`. Fail-closed: BLOCKING, same as `untyped`.
#
# NON-GOAL (carried forward from the grep this replaces): only a SINGLE-LINE declaration head
# (keyword name [binders] [: type] := trivialBody, all on one source line after comment/string
# stripping) is detected at all. A multi-line trivial definition is invisible to this script,
# exactly as it was to the grep -- manual review still applies to that shape.
#
# Usage:
#   lean-vacuous-census.sh <dir-or-file> [<dir-or-file> ...] [--json]
#
# Targets are resolved the same way lean-sorry-census.sh's targets are: via lean-src-roots.sh,
# never a hand-typed literal root. See that script's header for the resolution idiom; it applies
# unchanged here:
#
#   lean_roots_raw="$(bash .claude/scripts/lean-src-roots.sh)" || {
#     echo "lean-src-roots.sh failed (exit $?); aborting -- cannot census without real roots" >&2
#     exit 1
#   }
#   mapfile -t lean_roots <<< "$lean_roots_raw"
#   bash .claude/scripts/lean-vacuous-census.sh "${lean_roots[@]}" --json
#
# Output (plain, default):
#   vacuous_blocking_count: N
#   vacuous_justified_count: M
#   roots_searched:
#   <root>
#   ...
#   vacuous_inventory:
#   <file>:<line>:<class>:<declaration>:<proposition>
#   ...
#   (each typed_consumed site is additionally followed by one "    consumer: <file>:<line>" line
#    per reference found)
#
# Output (--json): a single JSON object --
#   {
#     "vacuous_blocking_count": N,
#     "vacuous_justified_count": M,
#     "roots_searched": ["..."],
#     "sites": [
#       {"declaration": "...", "file": "...", "line": N, "class": "...",
#        "proposition": "...", "consumers": ["file:line", ...]},
#       ...
#     ]
#   }
#
# Exit codes: 0 when vacuous_blocking_count is 0 (a non-zero vacuous_justified_count does NOT
# affect the exit code -- this mirrors the contract's own "must be 0" reader intent: the
# BLOCKING count is the gate); 1 when vacuous_blocking_count is non-zero; 64 on usage error; 65
# when a named target does not exist as a file or directory (loud, not warn-and-skip -- see
# lean-sorry-census.sh's header for why a missing target must never be indistinguishable from a
# clean scan); 66 when every given target exists but together they hold zero `.lean` files.

set -uo pipefail

JSON_OUTPUT=0
TARGETS=()

for arg in "$@"; do
  case "$arg" in
    --json)
      JSON_OUTPUT=1
      ;;
    *)
      TARGETS+=("$arg")
      ;;
  esac
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  echo "Usage: lean-vacuous-census.sh <dir-or-file> [<dir-or-file> ...] [--json]" >&2
  exit 64
fi

LEAN_FILES=()
MISSING_TARGETS=()
for target in "${TARGETS[@]}"; do
  if [[ -d "$target" ]]; then
    while IFS= read -r -d '' f; do
      LEAN_FILES+=("$f")
    done < <(find "$target" -type f -name '*.lean' -print0)
  elif [[ -f "$target" ]]; then
    LEAN_FILES+=("$target")
  else
    MISSING_TARGETS+=("$target")
  fi
done

if [[ ${#MISSING_TARGETS[@]} -gt 0 ]]; then
  echo "lean-vacuous-census.sh: target(s) do not exist as a file or directory:" >&2
  printf '  %s\n' "${MISSING_TARGETS[@]}" >&2
  exit 65
fi

if [[ ${#LEAN_FILES[@]} -eq 0 ]]; then
  echo "lean-vacuous-census.sh: target(s) exist but contain zero .lean files -- refusing to report a clean census over nothing scanned. Targets:" >&2
  printf '  %s\n' "${TARGETS[@]}" >&2
  exit 66
fi

classify() {
  python3 - "$@" <<'PYEOF'
import sys, re, json

def strip_lean_comments(text: str) -> str:
    """Depth-counting Lean comment/string stripper -- identical algorithm to
    lean-sorry-census.sh's stripper (single pass, O(n), preserves newlines so line numbers on
    the output match the original file, masks string interiors with spaces)."""
    out, i, n, depth, in_str = [], 0, len(text), 0, False
    while i < n:
        c = text[i]
        if depth == 0 and not in_str:
            if text[i:i + 2] == "--":
                j = text.find("\n", i)
                i = n if j == -1 else j
                continue
            if text[i:i + 2] == "/-":
                depth, i = 1, i + 2
                continue
            if c == '"':
                in_str = True
                out.append(c)
                i += 1
                continue
            out.append(c)
            i += 1
        elif in_str:
            if c == "\\" and i + 1 < n:
                out.append(" ")
                out.append(" ")
                i += 2
                continue
            if c == '"':
                out.append(c)
                in_str = False
                i += 1
                continue
            out.append("\n" if c == "\n" else " ")
            i += 1
        else:
            if text[i:i + 2] == "/-":
                depth += 1
                i += 2
                continue
            if text[i:i + 2] == "-/":
                depth -= 1
                i += 2
                continue
            if c == "\n":
                out.append("\n")
            i += 1
    return "".join(out)


TRIVIAL_BODY_RE = re.compile(r'^(True\.intro|\u27e8\u27e9|True|Unit|trivial|Trivial)$')
HEAD_RE = re.compile(
    r"^\s*(?:noncomputable\s+)?(?:def|theorem|lemma|instance)\s+"
    r"([A-Za-z_][\w.'!?\u2080-\u2089]*)\s*(.*)$"
)
DECL_LINE_RE = re.compile(r'^\s*(?:noncomputable\s+)?(?:def|theorem|lemma|instance)\b')

OPEN = {'(': ')', '[': ']', '{': '}', '\u27e8': '\u27e9'}
CLOSE = set(OPEN.values())


def find_toplevel_assigns(line: str):
    """Return the 0-indexed start positions of every ':=' occurring at bracket depth 0."""
    positions = []
    depth = 0
    i = 0
    n = len(line)
    while i < n:
        c = line[i]
        if c in OPEN:
            depth += 1
        elif c in CLOSE:
            depth = max(0, depth - 1)
        elif depth == 0 and line[i:i + 2] == ':=':
            positions.append(i)
            i += 2
            continue
        i += 1
    return positions


def find_toplevel_colon(rest: str):
    """Return the 0-indexed position of the first ':' in `rest` at bracket depth 0, or -1."""
    depth = 0
    for i, c in enumerate(rest):
        if c in OPEN:
            depth += 1
        elif c in CLOSE:
            depth = max(0, depth - 1)
        elif depth == 0 and c == ':':
            return i
    return -1


# Read every file's original text and stripped text once.
file_text = {}
file_stripped_lines = {}
for path in sys.argv[1:]:
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            text = fh.read()
    except OSError as e:
        print(f"Warning: could not read {path}: {e}", file=sys.stderr)
        continue
    file_text[path] = text
    file_stripped_lines[path] = strip_lean_comments(text).split("\n")

sites = []
for path in sys.argv[1:]:
    if path not in file_stripped_lines:
        continue
    original_lines = file_text[path].split("\n")
    stripped_lines = file_stripped_lines[path]
    for lineno, line in enumerate(stripped_lines, start=1):
        if not DECL_LINE_RE.match(line):
            continue
        assigns = find_toplevel_assigns(line)
        if len(assigns) != 1:
            continue
        idx = assigns[0]
        head, body = line[:idx], line[idx + 2:].strip()
        if not TRIVIAL_BODY_RE.match(body):
            continue

        m = HEAD_RE.match(head)
        if not m:
            sites.append({
                "declaration": "",
                "file": path,
                "line": lineno,
                "class": "unclassified",
                "proposition": "",
                "consumers": [],
            })
            continue

        name, rest = m.group(1), m.group(2)
        colon_pos = find_toplevel_colon(rest)
        if colon_pos == -1:
            cls, proposition = "untyped", ""
        else:
            proposition = rest[colon_pos + 1:].strip()
            if not proposition:
                cls, proposition = "unclassified", ""
            else:
                cls = None  # resolved below via the reference census

        consumers = []
        if cls is None:
            name_re = re.compile(
                r"(?<![\w.'])" + re.escape(name) + r"(?![\w.'])"
            )
            for other_path in sys.argv[1:]:
                if other_path not in file_stripped_lines:
                    continue
                for other_lineno, other_line in enumerate(file_stripped_lines[other_path], start=1):
                    if other_path == path and other_lineno == lineno:
                        continue
                    if name_re.search(other_line):
                        consumers.append(f"{other_path}:{other_lineno}")
            cls = "typed_consumed" if consumers else "typed_orphan"

        sites.append({
            "declaration": name,
            "file": path,
            "line": lineno,
            "class": cls,
            "proposition": proposition,
            "consumers": consumers,
        })

blocking = sum(1 for s in sites if s["class"] in ("untyped", "typed_orphan", "unclassified"))
justified = sum(1 for s in sites if s["class"] == "typed_consumed")

result = {
    "vacuous_blocking_count": blocking,
    "vacuous_justified_count": justified,
    "roots_searched": sys.argv[1:],
    "sites": sites,
}

import os
if os.environ.get("LEAN_VACUOUS_CENSUS_JSON") == "1":
    print(json.dumps(result, indent=2))
else:
    print(f"vacuous_blocking_count: {blocking}")
    print(f"vacuous_justified_count: {justified}")
    print("roots_searched:")
    for r in result["roots_searched"]:
        print(r)
    print("vacuous_inventory:")
    for s in sites:
        print(f"{s['file']}:{s['line']}:{s['class']}:{s['declaration']}:{s['proposition']}")
        for c in s["consumers"]:
            print(f"    consumer: {c}")
PYEOF
}

if [[ $JSON_OUTPUT -eq 1 ]]; then
  CENSUS_OUTPUT="$(LEAN_VACUOUS_CENSUS_JSON=1 classify "${LEAN_FILES[@]}")"
else
  CENSUS_OUTPUT="$(classify "${LEAN_FILES[@]}")"
fi
echo "$CENSUS_OUTPUT"

if [[ $JSON_OUTPUT -eq 1 ]]; then
  BLOCKING_COUNT="$(echo "$CENSUS_OUTPUT" | python3 -c 'import json,sys; print(json.load(sys.stdin)["vacuous_blocking_count"])')"
else
  BLOCKING_COUNT="$(echo "$CENSUS_OUTPUT" | grep -oE '^vacuous_blocking_count: [0-9]+' | grep -oE '[0-9]+')"
fi

if [[ "${BLOCKING_COUNT:-0}" -gt 0 ]]; then
  exit 1
fi
exit 0
