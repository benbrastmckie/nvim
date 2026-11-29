#!/usr/bin/env bash
# test-option-render.sh - unit suite for scripts/lib/option-render.jq
#
# Pins every rendering rule the module defines: severity casing (including the unrecognized-token
# fallback), item_location's three cases, group_file_list's under-/over-three-file boundary, and
# truncate_label's shorter-than-width / exactly-at-width / word-boundary / single-token-longer-
# than-width cases. Also carries fixtures for BOTH tier-3 desc_str branches (ordinary and
# "roadmap") so a future jq-ification of a Python call site has a durable oracle to diff against.
#
# Includes a module-load probe that fails LOUDLY with a named error if `import`/`-L` does not
# work in the running jq, rather than letting a load failure surface downstream as malformed
# option JSON.
#
# Classification: unit (spawns no deploy-headless.sh, verify-deploy.sh, or nested run-all.sh).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(cd "$SCRIPT_DIR/../lib" && pwd)"
MODULE_PATH="$LIB_DIR/option-render.jq"

PASS=0
FAIL=0

fail() {
  echo "FAIL: $1" >&2
  FAIL=$((FAIL + 1))
}

pass() {
  PASS=$((PASS + 1))
}

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    pass
  else
    fail "$desc: expected [$expected], got [$actual]"
  fi
}

# ─── Module-load probe ────────────────────────────────────────────────────────

if [[ ! -f "$MODULE_PATH" ]]; then
  echo "ERROR: test-option-render.sh: module not found at $MODULE_PATH" >&2
  exit 1
fi

if ! jq -n -L "$LIB_DIR" 'import "option-render" as opt; "probe-ok"' >/dev/null 2>&1; then
  echo "ERROR: test-option-render.sh: module-load probe FAILED -- 'import \"option-render\" as opt' did not load from -L \"$LIB_DIR\". This jq may be too old for module import/-L, or the module has a syntax error. Refusing to run the suite against malformed output." >&2
  exit 1
fi
pass

jqrun() {
  jq -n -L "$LIB_DIR" "import \"option-render\" as opt; $1"
}

# ─── severity_label ───────────────────────────────────────────────────────────

assert_eq "severity critical" "Critical" "$(jqrun '"critical" | opt::severity_label' | jq -r .)"
assert_eq "severity high" "High" "$(jqrun '"high" | opt::severity_label' | jq -r .)"
assert_eq "severity medium" "Medium" "$(jqrun '"medium" | opt::severity_label' | jq -r .)"
assert_eq "severity low" "Low" "$(jqrun '"low" | opt::severity_label' | jq -r .)"
assert_eq "severity mixed case input" "Critical" "$(jqrun '"CrItIcAl" | opt::severity_label' | jq -r .)"
assert_eq "severity unrecognized fallback" "Unknown(bogus)" "$(jqrun '"bogus" | opt::severity_label' | jq -r .)"

# ─── item_location ─────────────────────────────────────────────────────────────

assert_eq "location both present" "a.lua:12" "$(jqrun 'opt::item_location("a.lua"; 12)' | jq -r .)"
assert_eq "location file only" "a.lua" "$(jqrun 'opt::item_location("a.lua"; null)' | jq -r .)"
assert_eq "location neither" "" "$(jqrun 'opt::item_location(null; null)' | jq -r .)"

# ─── group_file_list ────────────────────────────────────────────────────────────

assert_eq "file list under 3" "Files: a.lua, b.lua" \
  "$(jqrun 'opt::group_file_list(["a.lua","b.lua"])' | jq -r .)"
assert_eq "file list exactly 3" "Files: a.lua, b.lua, c.lua" \
  "$(jqrun 'opt::group_file_list(["a.lua","b.lua","c.lua"])' | jq -r .)"
assert_eq "file list over 3 (ellipsis)" "Files: a.lua, b.lua, c.lua..." \
  "$(jqrun 'opt::group_file_list(["a.lua","b.lua","c.lua","d.lua"])' | jq -r .)"
assert_eq "file list empty" "" "$(jqrun 'opt::group_file_list([])' | jq -r .)"

# ─── truncate_label ─────────────────────────────────────────────────────────────

assert_eq "truncate shorter than width" "short text" \
  "$(jqrun 'opt::truncate_label("short text"; opt::label_width)' | jq -r .)"

EXACT60="123456789012345678901234567890123456789012345678901234567890"
assert_eq "truncate exactly at width (no ellipsis)" "$EXACT60" \
  "$(jqrun "opt::truncate_label(\"$EXACT60\"; opt::label_width)" | jq -r .)"

LONGTEXT="This is a moderately long description that definitely exceeds the sixty character width limit for sure"
TRUNC_RESULT="$(jqrun "opt::truncate_label(\"$LONGTEXT\"; opt::label_width)" | jq -r .)"
# Word-boundary check: strip trailing "...", result must not end mid-word (i.e. the character
# immediately preceding where "..." was appended, in the original string, must be whitespace or
# the break point itself was a word boundary -- verified here by confirming the truncated text
# (minus ellipsis) is itself a prefix ending at a word boundary in LONGTEXT).
TRUNC_NO_ELLIPSIS="${TRUNC_RESULT%...}"
if [[ "$LONGTEXT" == "$TRUNC_NO_ELLIPSIS"* ]]; then
  REMAINDER="${LONGTEXT#"$TRUNC_NO_ELLIPSIS"}"
  if [[ -z "$TRUNC_NO_ELLIPSIS" || "${TRUNC_NO_ELLIPSIS: -1}" == " " || "${REMAINDER:0:1}" == " " ]]; then
    pass
  else
    fail "truncate long text breaks mid-word: [$TRUNC_RESULT]"
  fi
else
  fail "truncate long text result is not a prefix of input: [$TRUNC_RESULT]"
fi
if [[ ${#TRUNC_NO_ELLIPSIS} -le 60 ]]; then
  pass
else
  fail "truncate long text exceeds width: [$TRUNC_NO_ELLIPSIS] (${#TRUNC_NO_ELLIPSIS} chars)"
fi

SINGLETOKEN="Supercalifragilisticexpialidocioussupercalifragilisticexpialidocioussupercalifragilisticexpialidocious"
TRUNC_SINGLE="$(jqrun "opt::truncate_label(\"$SINGLETOKEN\"; opt::label_width)" | jq -r .)"
assert_eq "truncate single token longer than width (hard break fallback)" \
  "${SINGLETOKEN:0:60}..." "$TRUNC_SINGLE"

# No mid-word break across a small representative corpus of varying lengths/boundary positions.
for sample in \
  "exactly sixty chars xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx" \
  "a short one" \
  "word boundary right at the edge of the sixty character limit here now" \
  "one-single-long-hyphenated-token-with-no-spaces-anywhere-in-it-at-all-whatsoever"; do
  result="$(jqrun "opt::truncate_label(\$ARGS.positional[0]; opt::label_width)" --args "$sample" | jq -r .)"
  no_ellipsis="${result%...}"
  if [[ "$sample" == "$no_ellipsis"* ]]; then
    rem="${sample#"$no_ellipsis"}"
    if [[ -z "$no_ellipsis" || "${no_ellipsis: -1}" == " " || -z "$rem" || "${rem:0:1}" == " " ]]; then
      pass
    else
      fail "mid-word break detected for sample [$sample] -> [$result]"
    fi
  else
    fail "truncate result not a prefix for sample [$sample] -> [$result]"
  fi
done

# ─── render_option: both tier-3 desc_str branches ───────────────────────────────

ORDINARY_DESC="$(jqrun 'opt::render_option({description:"Fix null pointer dereference", severity:"high", file_path:"a.lua", line:12}; {}) | .description' | jq -r .)"
assert_eq "render_option ordinary branch" "High | a.lua:12" "$ORDINARY_DESC"

ROADMAP_DESC="$(jqrun 'opt::render_option({description:"Add caching layer", source:"roadmap", phase:3}; {}) | .description' | jq -r .)"
assert_eq "render_option roadmap branch" "roadmap | Phase 3" "$ROADMAP_DESC"

GROUP_DESC="$(jqrun 'opt::render_option({description:"Fix bug", severity:"low", file_path:"b.lua", line:5, group_label:"Bimodal fixes"}; {include_group_label:true}) | .description' | jq -r .)"
assert_eq "render_option multi-group includes From clause" "Low | b.lua:5 | From: Bimodal fixes" "$GROUP_DESC"

SINGLEGROUP_DESC="$(jqrun 'opt::render_option({description:"Fix bug", severity:"low", file_path:"b.lua", line:5, group_label:"Bimodal fixes"}; {}) | .description' | jq -r .)"
assert_eq "render_option single-group drops From clause by default" "Low | b.lua:5" "$SINGLEGROUP_DESC"

LABEL_FALLBACK="$(jqrun 'opt::render_option({description:"A description used as the label fallback since no explicit label is given"}; {}) | .label' | jq -r .)"
if [[ "${#LABEL_FALLBACK}" -le 63 ]]; then
  pass
else
  fail "render_option label fallback exceeds truncation width: [$LABEL_FALLBACK]"
fi

# ─── Results ─────────────────────────────────────────────────────────────────

echo "test-option-render.sh: $PASS passed, $FAIL failed" >&2
if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
exit 0
