#!/usr/bin/env bash
# lean-plan-compliance-check.sh -- Final Verification Stage step 5's plan-compliance spot-check,
# extracted from lean-implementation-agent.md's inline bash block into a standalone, testable
# script. Behaviour-identical to the pre-extraction block: the Goals-block sed range extraction,
# the backticked-token harvest, the per-name declaration grep across the resolved Lean source
# roots, the replacement_targets integrity sweep, and the passed/failed/skipped verdict --
# EXCEPT for the deliberate changes below, each named so a later reader does not mistake them
# for the original extraction's own behaviour.
#
# Changes beyond the original (behaviour-preserving) extraction:
#
#   GOAL POLARITY (opt-in, default unchanged): an optional `- **Goal Polarity**:` plan-level
#   metadata line lets a refutation-shaped plan -- one whose Goals name identifiers that must be
#   ABSENT from the tree, not present -- reach a correct, positively confirming verdict instead
#   of being failed for achieving its goal. Three states:
#     - absent (no such line in the plan): today's must-exist behaviour, unchanged. Every plan
#       written before this field existed keeps its current verdict.
#     - `refutation`: every harvested name must be ABSENT from the resolved source roots -- all
#       absent -> passed; any present -> failed, naming the present ones. The replacement_targets
#       integrity sweep does not apply under this polarity (it assumes a present declaration
#       whose body can be inspected) and is skipped.
#     - any other explicit value (e.g. `mixed`): a plan whose Goals block genuinely mixes
#       must-exist and must-be-absent identifiers cannot be expressed by this single global
#       field. Such a plan declares an explicit non-refutation value rather than leaving the
#       field absent (which would wrongly apply must-exist semantics to an identifier that must
#       be absent), and the script records `skipped` with a stated reason -- the honest outcome a
#       human previously had to reach by hand, now reached mechanically.
#
#   MEASURED-PIN ADVISORY (opt-in, never fails the plan): when the identifier set is harvested
#   from a `## Lean Challenge Statements` fenced block (must-exist polarity only -- see
#   CHALLENGE-STATEMENTS-PREFERRED HARVEST below), each harvested name's pin status is read from
#   the plan's `<!-- lean-challenge-pin-status:... -->` marker convention (see
#   context/formats/plan-format.md's "Measured, Unpinned, and Gate-Dependent Pins" subsection and
#   lean/rules/plan-compliance.md's "Unmeasured-pin case"): `measured` (with recorded evidence --
#   a `--dry-run --compile` command string present anywhere in the plan), `unpinned` (the
#   default, including a `measured` marker with no recorded evidence), or `gate-dependent` (the
#   command SKIPped in the environment that ran it). An `unpinned` or `gate-dependent` status
#   prints its own `[ADVISORY: ...]` finding line per name; `measured` (with evidence) prints
#   nothing. Advisory-first: no advisory finding here ever sets `compliance_failed`, changes the
#   verdict, or affects the exit code. Never applied under refutation polarity or when no
#   Challenge Statements section was harvested from -- there is no pin to measure in either case.
#
#   RESERVED-KEYWORD DENYLIST: `LEAN_KEYWORDS` below subtracts Lean's reserved keywords from the
#   harvested identifier set, mirroring (independently -- see the comment at `LEAN_KEYWORDS`
#   itself for why this is NOT shared code with) lean-challenge-snapshot.sh's own denylist of the
#   same name. A backticked `sorry` or `box` in prose is no longer harvested as a declaration to
#   find.
#
#   COLON-OPTIONAL GOALS RANGE: the Goals-block `sed` range now accepts `**Goals**` with or
#   without a trailing colon (`**Goals**:`, `**Goals**`, `**Goals** (parenthetical):`), matching
#   the same widening lean-challenge-snapshot.sh's own extract_goal_names() made to its START_RE.
#   See the comment at the `sed` call itself for why the two Goals-block readers must not drift
#   apart on this point.
#
#   DECLARATION-KIND AND DOTTED-NAME WIDENING: the per-name declaration lookup used to grep only
#   `theorem|def|lemma|instance`, so a Goal naming a `structure` (or `abbrev`, `inductive`, ...)
#   was reported [MISSING] even when the declaration plainly existed, and a Goal naming a
#   structure FIELD -- which is not a top-level declaration at all -- was reported [MISSING] too.
#   Independently, the backticked-token harvest rejected dotted names, so a namespaced Goal such
#   as `Foo.bar` was never checked: neither found nor reported missing, simply skipped. Both are
#   fixed by `find_decl_files` / `find_field_files` / `find_module_files` below (see the comments
#   there for the exact kinds, modifiers, namespace resolution, the structure-field fallback, and
#   the module-path fallback) and by the harvest's dotted-token form. Two deliberate harvest exclusions keep the widening from manufacturing new
#   false [MISSING] reports: a dotted token whose FIRST component starts lowercase (`fine.taskRel`,
#   `h.symm`) is a projection on a local variable, not a declaration, and a token whose last
#   component is a file extension (`Refinement.lean`) is a filename. Verdict strings and exit
#   codes are unchanged; only which names are checked and how a present declaration is recognised.
#
#   CHALLENGE-STATEMENTS-PREFERRED HARVEST (must-exist polarity only): when the plan carries a
#   `## Lean Challenge Statements` section with at least one ```lean fenced block, the identifier
#   set to check is harvested from that section's own top-level declaration lines (the same
#   `theorem`/`lemma`/`def`/... shapes `find_decl_files` below recognises), NOT from backticked
#   tokens in **Goals** prose. A Goals bullet routinely backtick-quotes a non-declaration prose
#   token -- a gate id (`C14`) or a schema's display name (`LCU`, whose real Lean identifier is
#   `lcU`) -- and the old prose harvest could not tell such a token apart from a real identifier,
#   producing a spurious [MISSING] / `COMPLIANCE_CHECK: failed` even though every actual
#   declaration was present (see iss_1794251527154_Tj96mP). A ```lean fenced block cannot contain
#   that kind of prose noise, so harvesting from it structurally excludes the false-positive
#   class without weakening the check for a genuinely missing declaration: a name the Challenge
#   Statements block names but the tree does not declare is still reported [MISSING]. Falls back
#   unchanged to the legacy **Goals**-prose harvest whenever no such section is present, the
#   section has no ```lean fenced block, or the fenced block(s) yield zero declaration names --
#   every plan predating this section keeps its current verdict. Never applied under refutation
#   polarity (see GOAL POLARITY above): a refutation plan's named identifiers must be ABSENT, so
#   there is no Challenge Statements code demonstrating them to harvest from.
#
#   LEADING-IDENTIFIER-RUN GOALS-PROSE HARVEST (third narrowing of this one harvest, after the
#   RESERVED-KEYWORD DENYLIST and COLON-OPTIONAL GOALS RANGE above): the legacy **Goals**-prose
#   fallback no longer sweeps every backticked token in the whole Goals range. It now harvests
#   only each bullet's own MAXIMAL LEADING RUN of backtick-delimited identifiers (separated only
#   by whitespace, `,`, `/`, or the word `and`) -- the same per-bullet leading-run rule
#   `plan-format.md`'s `## Lean Challenge Statements` section already documents as the contract,
#   and the rule `lean-challenge-snapshot.sh`'s own `extract_goal_names()` independently
#   implements (see SHARED FRAGILITY at IDENT_PCRE below for the cross-reference). A binder name
#   or a cross-referenced pre-existing identifier cited in a bullet's TRAILING descriptive prose
#   (`` `foo_bar` -- ... for binder `P` with hypothesis `hP` ``) is no longer harvested as a Goal
#   to find: only `foo_bar`, the bullet's leading identifier, is. A non-bulleted line --
#   preamble prose before the first bullet, prose between bullets, or a wrapped continuation
#   line of a bullet that spans more than one physical line -- never carries a leading `-`
#   marker and so is never scanned at all; the per-line bullet-marker match is the entire gate,
#   mirroring the Python sibling's structural preamble exclusion without a dedicated flag.
#   `is_excluded_token()` below still applies to the harvested set afterward, as a redundant
#   second guard, not because the leading-run narrowing alone is insufficient today.
#
#   PLAN-DERIVED SEARCH-SCOPE WIDENING (must-exist polarity only): a plan following this
#   repository's evidence-probe convention pins its Goals in a `.lean` file deliberately outside
#   `lean-src-roots.sh`'s resolved roots (e.g. `specs/evidence/**/*.lean`), so the per-name
#   lookup used to report every such Goal [MISSING] and fail the whole check even though the
#   declaration plainly existed where the plan itself said it would (see iss_1791842368633_NJQxnS).
#   `find_decl_files` and `find_field_files` (and, through its existing reuse of
#   `find_decl_files`, the `replacement_targets` integrity sweep) now search the resolved source
#   roots UNIONED WITH paths the plan under check itself declares: its own harvested
#   "Files to modify" `.lean` entries (via `plan-file-scope-harvest.sh`) and the Challenge
#   snapshot manifest's `project_root`+`challenge_path` join, both derived from the existing
#   `plan_file` argument alone -- no new argument, no caller-side change. Deliberately NOT
#   widened: `find_module_files` (a bare module-path Goal inside a probe file still resolves
#   [MISSING] -- splicing individual files into its directory-shaped roots array would silently
#   miscompute paths) and refutation polarity (a refutation plan's own evidence probe routinely
#   pins the very identifier that must be ABSENT, so unioning it in would manufacture the mirror
#   false failure this widening exists to remove). The whole derivation is fail-soft: no `jq`, an
#   unresolvable harvester, a non-zero harvester exit or empty result, or an absent/unparseable
#   Challenge manifest each degrade silently to today's roots-only behaviour, never to a hard
#   script failure.
#
#   PLAN-COMPLETION GATING (must-exist polarity only): the MUST-EXIST branch used to assert that
#   every harvested name is already declared, with no notion of when that assertion becomes safe
#   to make -- a goal only an end-state (final-phase) declaration can produce was reported
#   [MISSING] and failed the whole check for every phase before that one, indistinguishable from
#   a genuinely diverged plan (see iss_1793993819916_UOHnrR). The MUST-EXIST branch now withholds
#   -- never weakens -- its verdict while the plan's own `### Phase N: {name} [STATUS]` headings
#   (the scripts/lib/phase-heading-patterns.sh grammar plan-format.md already mandates) say work
#   remains, ordered per that library's own mandatory ordering rule:
#     - a non-conforming phase heading anywhere in the file -> INCONCLUSIVE, proceeding with
#       today's unconditional behaviour and one stderr NOTE;
#     - zero conforming phase headings at all -> the same INCONCLUSIVE branch (the "no data, pass
#       through" convention update-task-status.sh's own phase-check already applies -- every
#       legacy plan predating this change keeps its exact current verdict);
#     - some conforming headings closed, some open -> `COMPLIANCE_CHECK: skipped (plan not yet
#       complete: <done>/<total> phases closed; ...)`, exit 0, running neither the per-name loop
#       nor the replacement_targets integrity sweep;
#     - every conforming heading closed (COMPLETED or COMPLETED WITH EXCLUSIONS) -> the existing
#       MUST-EXIST loop and integrity sweep, unchanged -- full-strength enforcement returns
#       automatically, with no further authoring action needed. Deferring the integrity sweep
#       changes nothing observable: it already no-ops against a declaration that does not yet
#       exist.
#   The phase-heading-patterns.sh resolution ladder mirrors plan-file-scope-harvest.sh's own
#   ladder and terminal-override semantics (env override -> self_dir/lib -> repo-relative ->
#   source-store sibling-extension rung); unresolvable degrades silently to today's unconditional
#   behaviour, never to a hard script failure. Refutation polarity is untouched: a refutation
#   plan's success is verifiable at any point in its execution, so this gate is conditioned on
#   must-exist polarity only, exactly as the existing search_roots assignment conditions its own
#   widening.
#
# See test-lean-plan-compliance-check.sh's characterization cases (which this phase's new cases
# sit alongside) for the pre-existing quirks this extraction otherwise still preserves.
#
# Usage: lean-plan-compliance-check.sh <plan_file> <lean_root> [<lean_root> ...]
#
# Prints the per-name [OK]/[MISSING]/[PRESENT]/[INTEGRITY FAIL] lines, plus any
# [ADVISORY: UNMEASURED PIN]/[ADVISORY: GATE-DEPENDENT PIN] lines (see MEASURED-PIN ADVISORY
# above -- these never affect the verdict or exit code), on stdout, followed by a single
# parseable verdict line:
#   COMPLIANCE_CHECK: passed
#   COMPLIANCE_CHECK: failed
#   COMPLIANCE_CHECK: skipped (<reason>)
#
# Exit codes: 0 (passed or skipped -- neither is a script failure, matching the caller's own
# `If "failed", set status: "partial"` instruction, which fires only on the failed verdict),
# 1 (failed), 2 (usage error: missing plan_file argument or no lean_root given).

set -uo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <plan_file> <lean_root> [<lean_root> ...]" >&2
  exit 2
fi

plan_file="$1"
shift
lean_roots=("$@")

if [ -z "$plan_file" ] || [ ! -f "$plan_file" ]; then
  echo "COMPLIANCE_CHECK: skipped (plan file not found: $plan_file)"
  exit 0
fi

# GOAL POLARITY resolution -- see the header comment's full three-state description. Accepts an
# optional leading `- ` (list-item form) ahead of the label, matching plan-format.md's own
# metadata-line convention for other plan-level fields.
goal_polarity_raw=$(grep -oP '^\s*-?\s*\*\*Goal Polarity\*\*:\s*\K.+' "$plan_file" 2>/dev/null | head -1)
goal_polarity=$(printf '%s' "${goal_polarity_raw:-}" | tr '[:upper:]' '[:lower:]' | sed -E 's/^\s+|\s+$//g')

if [ -n "$goal_polarity" ] && [ "$goal_polarity" != "refutation" ]; then
  echo "COMPLIANCE_CHECK: skipped (declared Goal Polarity '$goal_polarity_raw' is not 'refutation' -- a mixed or otherwise non-refutation polarity cannot be expressed by this single global field; spot-check deliberately not attempted)"
  exit 0
fi

# RESERVED-KEYWORD DENYLIST -- independently maintained from lean-challenge-snapshot.sh's own
# LEAN_KEYWORDS (a Python set there, this script's own bash-side list here). Do not attempt to
# share one across the two languages/implementations in this phase; a future consolidation
# should start from this comment and the matching one in lean-challenge-snapshot.sh.
LEAN_KEYWORDS="theorem lemma def abbrev instance structure class inductive axiom sorry by let fun do match with where have show suffices calc exact from if then else end open import namespace section universe variable variables mutual noncomputable private protected partial unsafe deriving extends attribute local scoped macro syntax notation"
is_lean_keyword() {
  local tok="$1" kw
  for kw in $LEAN_KEYWORDS; do
    [ "$tok" = "$kw" ] && return 0
  done
  return 1
}

# COLON-OPTIONAL GOALS RANGE -- see the header comment. END_RE terminates the range at the next
# `**`-prefixed bold lead-in, full stop -- it does NOT special-case the first character after
# `**` to exclude `G`. An earlier `^\*\*[^G]` form tried to dodge re-matching the `**Goals**`
# start line itself by excluding every bold line beginning with `G`, but GNU sed's range
# end-address is already tested starting from the line AFTER the one that matched the start
# address (verified: `/A/,/A/p` over `A`,`B`,`A` prints all three, not just the first), so that
# exclusion was both unnecessary and actively wrong: a later bold lead-in that itself happens to
# start with `G` (e.g. a `**Goals-set policy**` paragraph) failed to terminate the range, letting
# the harvest run on into following prose and pick up unrelated backticked identifiers (see
# iss_1793949902436_VH60CH -- a stray `valid_m4` mention was harvested this way). `^\*\*/` alone
# correctly stops at `**Non-Goals**`, at a `**Goals-`-prefixed lead-in, or at any other bold
# lead-in, with no false "still inside Goals" extension.
#
# SHARED FRAGILITY: lean-challenge-snapshot.sh's own extract_goal_names() applies the same
# colon-optional widening independently (not shared code -- POSIX `sed` here, Python regex
# there). The two readers must not drift apart on which Goals-header shapes they accept; see the
# comment at that script's own START_RE for its half of this cross-reference.
# IDENT_PCRE: one Lean identifier, optionally dotted (`Foo`, `Foo.bar`, `Foo.Bar.baz`). Shared by
# the Goals harvest and the replacement_targets harvest below so the two cannot drift apart on
# which token shapes they accept.
IDENT_PCRE='[a-zA-Z_][a-zA-Z0-9_'"'"']*(?:\.[a-zA-Z_][a-zA-Z0-9_'"'"']*)*'

# Harvest exclusions beyond the reserved-keyword denylist -- see the header comment's
# DECLARATION-KIND AND DOTTED-NAME WIDENING paragraph for why each exists.
FILE_EXTENSIONS_ERE='^(lean|olean|md|sh|json|typ|txt|py|toml|yaml|yml|tex|bib|csv|pdf|html|log)$'
is_excluded_token() {
  local tok="$1"
  is_lean_keyword "$tok" && return 0
  case "$tok" in
    *.*)
      # Filename-shaped: last component is a file extension.
      printf '%s' "${tok##*.}" | grep -qE "$FILE_EXTENSIONS_ERE" && return 0
      # Projection-shaped: a dotted token whose first component starts lowercase (or `_`) is a
      # field/method access on a local variable (`fine.taskRel`, `hcoarse.trans`), not a
      # namespaced declaration. Lean namespaces and types are capitalised by convention; a
      # lowercase-rooted dotted declaration (`foo.aux`) is the one shape this heuristic forgoes,
      # and it was never checked before this widening either.
      case "${tok%%.*}" in [a-z_]*) return 0 ;; esac
      ;;
  esac
  return 1
}

# ---------------------------------------------------------------------------------------------
# PLAN-DERIVED SEARCH-SCOPE WIDENING (this task's own addition -- see the header's sixth
# inventory entry below). Under must-exist polarity only (Decision D6), find_decl_files and
# find_field_files search the resolved Lean source roots UNIONED WITH paths the plan under
# check itself declares: its own harvested "Files to modify" .lean entries, plus the Challenge
# snapshot manifest's project_root+challenge_path join when one exists. Both are derived
# entirely from the existing $plan_file argument -- no new argument, no caller-side change.
# Refutation polarity keeps the roots-only scope unconditionally (see the search_roots
# assignment below): a refutation plan's own evidence probe routinely pins the very identifier
# that must be ABSENT, so unioning it in would manufacture the mirror false failure this task
# exists to remove. Every failure mode below (no jq, an unresolvable harvester, a non-zero
# harvester exit or empty result, an absent or unparseable Challenge manifest, a harvested path
# that is not `.lean` or does not exist) degrades silently to today's roots-only behaviour --
# this block never turns a degraded derivation into a hard script failure.
#
# Harvester resolution ladder -- first existing-and-readable rung wins; none found is fail-soft,
# not an error. Mirrors lean-comparator-run.sh's env-override-with-sibling-default precedent for
# lake-build-guard.sh, extended with a repo-relative deployed rung and a source-store
# sibling-extension rung: unlike that guard/runner pair, this script and
# plan-file-scope-harvest.sh are siblings only in the DEPLOYED tree (both under .claude/scripts/)
# -- in the source store they live under different extension directories
# (agent-system/extensions/lean/scripts/ vs. agent-system/extensions/core/scripts/).
pcc_self_dir="$(dirname "${BASH_SOURCE[0]:-$0}")"
if [ -n "${LEAN_PLAN_COMPLIANCE_HARVESTER:-}" ]; then
  # An explicitly set override is terminal: used if readable, else treated as unresolved outright
  # (the deliberate test seam for simulating the fully-unresolvable case), never falling through
  # to the sibling-directory/repo-relative/source-store rungs below.
  if [ -r "$LEAN_PLAN_COMPLIANCE_HARVESTER" ]; then
    harvester_bin="$LEAN_PLAN_COMPLIANCE_HARVESTER"
  else
    harvester_bin=""
  fi
elif [ -r "$pcc_self_dir/plan-file-scope-harvest.sh" ]; then
  harvester_bin="$pcc_self_dir/plan-file-scope-harvest.sh"
elif [ -r ".claude/scripts/plan-file-scope-harvest.sh" ]; then
  harvester_bin=".claude/scripts/plan-file-scope-harvest.sh"
elif [ -r "$pcc_self_dir/../../core/scripts/plan-file-scope-harvest.sh" ]; then
  harvester_bin="$pcc_self_dir/../../core/scripts/plan-file-scope-harvest.sh"
else
  harvester_bin=""
fi

extra_paths=()
if command -v jq >/dev/null 2>&1; then
  if [ -n "$harvester_bin" ]; then
    harvest_json=$(bash "$harvester_bin" "$plan_file" 2>/dev/null)
    harvest_rc=$?
    if [ "$harvest_rc" -eq 0 ] && [ -n "$harvest_json" ]; then
      while IFS= read -r hpath; do
        [ -n "$hpath" ] || continue
        case "$hpath" in
          *.lean) [ -f "$hpath" ] && extra_paths+=("$hpath") ;;
        esac
      done < <(printf '%s' "$harvest_json" | jq -r '.[]' 2>/dev/null)
    else
      echo "lean-plan-compliance-check.sh: NOTE: plan-file-scope-harvest.sh ($harvester_bin) produced no usable Files-to-modify list for $plan_file (exit $harvest_rc); continuing with the resolved source roots alone." >&2
    fi
  else
    echo "lean-plan-compliance-check.sh: NOTE: plan-file-scope-harvest.sh could not be resolved (override via LEAN_PLAN_COMPLIANCE_HARVESTER); continuing with the resolved source roots alone." >&2
  fi

  # Challenge manifest join (Decision D4) -- absence is normal, never an error, so this half
  # emits no stderr note of its own; it simply contributes nothing to extra_paths.
  pcc_task_dir="$(dirname "$(dirname "$plan_file")")"
  pcc_manifest="$pcc_task_dir/challenge/manifest.json"
  if [ -f "$pcc_manifest" ]; then
    pcc_proj_root=$(jq -r '.project_root // empty' "$pcc_manifest" 2>/dev/null)
    pcc_chal_path=$(jq -r '.challenge_path // empty' "$pcc_manifest" 2>/dev/null)
    if [ -n "$pcc_proj_root" ] && [ -n "$pcc_chal_path" ]; then
      pcc_chal_file="$pcc_proj_root/$pcc_chal_path"
      [ -f "$pcc_chal_file" ] && extra_paths+=("$pcc_chal_file")
    fi
  fi
else
  echo "lean-plan-compliance-check.sh: NOTE: jq not found on PATH; plan-derived search-scope widening skipped, continuing with the resolved source roots alone." >&2
fi

if [ "${#extra_paths[@]}" -gt 0 ]; then
  mapfile -t extra_paths < <(printf '%s\n' "${extra_paths[@]}" | sort -u)
fi

# search_roots (Decision D6) -- assigned exactly once, conditioned on polarity, so neither
# find_decl_files nor find_field_files is duplicated to express the widening.
if [ "$goal_polarity" = "refutation" ]; then
  search_roots=("${lean_roots[@]}")
else
  search_roots=("${lean_roots[@]}" "${extra_paths[@]}")
fi
# ---------------------------------------------------------------------------------------------

# ---------------------------------------------------------------------------------------------
# Declaration-line ERE fragments -- see the header comment's DECLARATION-KIND AND DOTTED-NAME
# WIDENING. Defined here (ahead of the harvest below, rather than alongside find_decl_files
# further down) so the CHALLENGE-STATEMENTS-PREFERRED HARVEST immediately below can reuse the
# identical declaration-line shape the per-name lookup uses -- the harvest and the lookup can
# never recognise different declaration shapes.
#
# A declaration line is recognised as: optional indentation, zero or more `@[...]` attribute
# groups, zero or more modifiers, a declaration kind, whitespace, the name, and a terminator that
# is not an identifier character or `.` (so `foo` never matches `theorem foo.bar` or `theorem
# foobar`). All three pieces are ERE fragments consumed by `grep -E`.
DECL_ATTR_ERE='(@\[[^]]*\][[:space:]]*)*'
DECL_MOD_ERE='((private|protected|noncomputable|partial|unsafe|nonrec)[[:space:]]+)*'
DECL_KINDS_ERE='(theorem|lemma|def|abbrev|instance|structure|class[[:space:]]+inductive|class|inductive|opaque|axiom)'
NAME_END_ERE="([^A-Za-z0-9_'.]|\$)"

escape_dots() { printf '%s' "$1" | sed 's/\./\\./g'; }

# decl_line_ere NAME -> the ERE matching a top-level declaration of exactly NAME (dots literal).
decl_line_ere() {
  printf '^[[:space:]]*%s%s%s[[:space:]]+%s%s' \
    "$DECL_ATTR_ERE" "$DECL_MOD_ERE" "$DECL_KINDS_ERE" "$(escape_dots "$1")" "$NAME_END_ERE"
}

# ---------------------------------------------------------------------------------------------
# CHALLENGE-STATEMENTS-PREFERRED HARVEST -- see the header comment's own section for the full
# rationale (false-positive class this removes, and why it never applies under refutation
# polarity). Extracts the `## Lean Challenge Statements` section (if any), then every ```lean
# fenced block within it (possibly several, concatenated in document order -- mirrors
# lean-challenge-snapshot.sh's own extract_r1()), then the declared NAME of every top-level
# declaration line in that body using the identical DECL_ATTR_ERE/DECL_MOD_ERE/DECL_KINDS_ERE
# fragments decl_line_ere above uses. Yields nothing (never an error) when the section is
# absent, has no ```lean fence, or the fence has no top-level declaration -- the caller below
# falls back to the legacy Goals-prose harvest in every such case.
challenge_names_raw=""
if [ "$goal_polarity" != "refutation" ]; then
  challenge_names_raw=$(
    awk '
      started && /^## / { exit }
      started { print }
      /^## Lean Challenge Statements[[:space:]]*$/ { started = 1 }
    ' "$plan_file" \
    | awk '
        infence && /^```[[:space:]]*$/ { infence = 0; next }
        infence { print }
        /^```lean[[:space:]]*$/ { infence = 1 }
      ' \
    | grep -oP "^[[:space:]]*${DECL_ATTR_ERE}${DECL_MOD_ERE}${DECL_KINDS_ERE}[[:space:]]+\\K${IDENT_PCRE}" \
    | sort -u
  )
fi

if [ -n "$challenge_names_raw" ]; then
  goal_names_raw="$challenge_names_raw"
  harvest_source="the '## Lean Challenge Statements' section's declaration lines"
else
  # DEFERRED (out of scope -- see LEADING-IDENTIFIER-RUN GOALS-PROSE HARVEST in the header
  # comment, and specs/504_lean_goals_block_harvest_contract/reports/01_goals-block-harvest-
  # contract.md): this range anchor (`^\*\*Goals\*\*`) does not accept the list-item
  # `- **Goals**:` form that lean-challenge-snapshot.sh's own START_RE (`^-?\s?\*\*Goals\*\*`)
  # accepts. That header-shape gap is deliberately not fixed here.
  #
  # LEADING-IDENTIFIER-RUN HARVEST: stage one ("^\s*+-\s*+\K(?:...)+") captures each bullet's own
  # maximal leading run of backtick-delimited identifiers (separated only by whitespace, `,`,
  # `/`, or `and`); a non-bulleted line (no leading `-` marker -- preamble prose, interstitial
  # prose, or a wrapped continuation line) matches nothing and so contributes no names. The
  # leading `\s*+`/`\s*+` quantifiers before `\K` are POSSESSIVE, not greedy: a plain greedy
  # `\s*` here lets PCRE backtrack into donating the single space after the bullet marker to the
  # `(?:...)+` alternation (which itself accepts a bare whitespace character), so a prose-leading
  # bullet with no leading backtick would otherwise still report a one-character match instead of
  # no match at all -- verified mechanically against the C13 archived-plan shape during planning.
  # Stage two re-extracts the individual backticked tokens from that captured run with the
  # existing grep -oP + tr -d + sort -u pipeline below.
  goal_names_raw=$(sed -n '/^\*\*Goals\*\*/,/^\*\*/p' "$plan_file" \
    | grep -oP '^\s*+-\s*+\K(?:`'"$IDENT_PCRE"'`|[\s,/]|and\b)+' \
    | grep -oP '`'"$IDENT_PCRE"'`' | tr -d '`' | sort -u)
  harvest_source="each Goals bullet's leading identifier run"
fi

goal_names=""
for name in $goal_names_raw; do
  is_excluded_token "$name" && continue
  goal_names="$goal_names $name"
done
goal_names=$(printf '%s\n' $goal_names | sort -u)

if [ -z "$goal_names" ]; then
  echo "COMPLIANCE_CHECK: skipped (no non-keyword identifiers found via $harvest_source in $plan_file)"
  exit 0
fi

# --- MEASURED-PIN ADVISORY (see header comment for the full contract) -----------------------
# Only meaningful when the identifier set was harvested from a `## Lean Challenge Statements`
# fenced block (challenge_names_raw non-empty) under must-exist polarity -- a refutation plan
# never reaches here with challenge_names_raw set (see the `goal_polarity != refutation` guard
# above it), and a plan with no Challenge Statements section has no pin to measure at all, so
# this block is a pure no-op in both cases.
if [ -n "$challenge_names_raw" ]; then
  pin_default=$(grep -oP '<!--\s*lean-challenge-pin-status:\s*\K[a-z-]+(?=\s*-->)' "$plan_file" 2>/dev/null | head -1)
  [ -z "$pin_default" ] && pin_default="unpinned"
  pin_has_evidence=false
  if grep -qP '(?=.*lean-challenge-snapshot\.sh)(?=.*--dry-run)(?=.*--compile)' "$plan_file" 2>/dev/null; then
    pin_has_evidence=true
  fi
  for name in $goal_names; do
    pin_name_status=$(grep -oP "<!--\s*lean-challenge-pin-status:\s*[a-z-]+\s+\Q$name\E\s*-->" "$plan_file" 2>/dev/null \
      | grep -oP 'pin-status:\s*\K[a-z-]+' | head -1)
    pin_status="${pin_name_status:-$pin_default}"
    if [ "$pin_status" = "measured" ] && [ "$pin_has_evidence" != true ]; then
      # A `measured` marker with no recorded evidence anywhere in the plan is read identically
      # to `unpinned` -- the marker alone is not evidence (see plan-format.md's "Measured,
      # Unpinned, and Gate-Dependent Pins" subsection).
      pin_status="unpinned"
    fi
    case "$pin_status" in
      measured) : ;; # clean -- measured with recorded evidence, no finding
      gate-dependent)
        echo "  [ADVISORY: GATE-DEPENDENT PIN] $name — pin status is 'gate-dependent' (lean-challenge-snapshot.sh --dry-run --compile announced a SKIP; no toolchain or Lake project detectable at measurement time, not an authoring gap)" ;;
      *)
        echo "  [ADVISORY: UNMEASURED PIN] $name — pin status is '$pin_status'; run 'lean-challenge-snapshot.sh <task> <project_root> --dry-run --compile' and record the evidence (see plan-format.md's \"Measured, Unpinned, and Gate-Dependent Pins\" subsection)" ;;
    esac
  done
fi
# ---------------------------------------------------------------------------------------------

# find_decl_files NAME -> prints every file under the resolved roots that declares NAME, one per
# line; prints nothing when none does.
#
# Step 1 matches the fully-qualified spelling verbatim (`theorem Foo.bar`). Step 2, for a dotted
# NAME only, resolves the namespaced spelling: for each split `P.S` of NAME (P = leading
# components, S = the rest), a file declaring `S` counts iff it also opens a `namespace` whose
# own dotted path ENDS with P -- `namespace P`, `namespace Outer.P`, or (for nested namespaces)
# just P's last component. This is a same-file approximation: it does not prove the declaration
# sits textually inside that namespace block, but it rules out the loose reading in which
# `Foo.comm` would be satisfied by any `theorem comm` anywhere in the tree.
find_decl_files() {
  local name="$1" files
  files=$(grep -rlE "$(decl_line_ere "$name")" "${search_roots[@]}" 2>/dev/null)
  if [ -z "$files" ] && [[ "$name" == *.* ]]; then
    local rest="$name" prefix="" f
    while [[ "$rest" == *.* ]]; do
      prefix="${prefix:+$prefix.}${rest%%.*}"
      rest="${rest#*.}"
      local prefix_last="${prefix##*.}"
      local ns_ere
      ns_ere="^[[:space:]]*namespace[[:space:]]+([A-Za-z_][A-Za-z0-9_']*\.)*($(escape_dots "$prefix")|${prefix_last})[[:space:]]*$"
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        grep -qE "$ns_ere" "$f" 2>/dev/null && files="${files:+$files
}$f"
      done < <(grep -rlE "$(decl_line_ere "$rest")" "${search_roots[@]}" 2>/dev/null)
    done
  fi
  [ -n "$files" ] && printf '%s\n' "$files" | sort -u
}

# find_field_files NAME -> prints every file in which NAME is declared as a `structure`/`class`
# FIELD: an indented line of the form `name : ...` or `name (binders) : ...`, with the colon not
# immediately followed by `=` (which would be a `where`-instance assignment, not a field). For a
# dotted NAME (`Struct.field`) the search is confined to the files that declare `Struct` (via
# find_decl_files, so a namespaced structure resolves too); for a bare NAME it is tree-wide. A
# field is not a top-level declaration, so the main loops report it [OK] with its own note rather
# than [MISSING] -- the false-negative this fallback exists to remove.
field_line_ere() {
  printf '^[[:space:]]+%s([[:space:]]*\\([^)]*\\))*[[:space:]]*:([^=]|$)' "$(escape_dots "$1")"
}
find_field_files() {
  local name="$1" f
  if [[ "$name" == *.* ]]; then
    local struct="${name%.*}" field="${name##*.}"
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      grep -qE "$(field_line_ere "$field")" "$f" 2>/dev/null && printf '%s\n' "$f"
    done < <(find_decl_files "$struct")
  else
    grep -rlE "$(field_line_ere "$name")" "${search_roots[@]}" 2>/dev/null
  fi
}

# find_module_files NAME -> prints the `.lean` file NAME denotes as a Lean MODULE path, if any:
# `A.B.C` is `<root>/A/B/C.lean` under some resolved root, or `<root>/B/C.lean` when `A` is that
# root's own directory name (`Logos.Foundations.Truth` under root `Logos/`). A Goal that names a
# module (one it creates or revises) is neither a declaration nor a field, and was never checked
# before dotted names were harvested; without this step the harvest widening would have turned
# such a Goal from silently skipped into a false [MISSING].
find_module_files() {
  local name="$1" root rel
  rel="${name//.//}.lean"
  for root in "${lean_roots[@]}"; do
    [ -f "$root/$rel" ] && printf '%s\n' "$root/$rel"
    if [ "${name%%.*}" = "$(basename "$root")" ] && [[ "$name" == *.* ]]; then
      local rel_inner="${name#*.}"
      rel_inner="${rel_inner//.//}.lean"
      [ -f "$root/$rel_inner" ] && printf '%s\n' "$root/$rel_inner"
    fi
  done
}
# ---------------------------------------------------------------------------------------------

compliance_failed=false

if [ "$goal_polarity" = "refutation" ]; then
  # REFUTATION POLARITY: every harvested name must be ABSENT from the resolved source roots.
  for name in $goal_names; do
    if [ -n "$(find_decl_files "$name")" ]; then
      echo "  [PRESENT] $name — found in the resolved source roots (must be ABSENT under refutation polarity)"
      compliance_failed=true
    elif [ -n "$(find_field_files "$name")" ]; then
      echo "  [PRESENT] $name — found as a structure/class field in the resolved source roots (must be ABSENT under refutation polarity)"
      compliance_failed=true
    elif [ -n "$(find_module_files "$name")" ]; then
      echo "  [PRESENT] $name — found as a Lean module under the resolved source roots (must be ABSENT under refutation polarity)"
      compliance_failed=true
    else
      echo "  [OK] $name — absent from the resolved source roots, as required under refutation polarity"
    fi
  done
  # The replacement_targets integrity sweep assumes a present declaration whose body can be
  # inspected -- it does not apply under refutation polarity and is deliberately skipped.
else
  # ---------------------------------------------------------------------------------------------
  # PLAN-COMPLETION GATING (must-exist polarity only) -- see the header comment's own section for
  # the full rationale. Resolution ladder for scripts/lib/phase-heading-patterns.sh mirrors
  # plan-file-scope-harvest.sh's own ladder and terminal-override semantics above: an explicit
  # env override is terminal (used if readable, else treated as unresolved outright, never
  # falling through), then the deployed sibling-directory rung, then a repo-relative rung, then
  # the source-store sibling-extension rung.
  if [ -n "${LEAN_PLAN_COMPLIANCE_PHASE_LIB:-}" ]; then
    if [ -r "$LEAN_PLAN_COMPLIANCE_PHASE_LIB" ]; then
      phase_lib_bin="$LEAN_PLAN_COMPLIANCE_PHASE_LIB"
    else
      phase_lib_bin=""
    fi
  elif [ -r "$pcc_self_dir/lib/phase-heading-patterns.sh" ]; then
    phase_lib_bin="$pcc_self_dir/lib/phase-heading-patterns.sh"
  elif [ -r ".claude/scripts/lib/phase-heading-patterns.sh" ]; then
    phase_lib_bin=".claude/scripts/lib/phase-heading-patterns.sh"
  elif [ -r "$pcc_self_dir/../../core/scripts/lib/phase-heading-patterns.sh" ]; then
    phase_lib_bin="$pcc_self_dir/../../core/scripts/lib/phase-heading-patterns.sh"
  else
    phase_lib_bin=""
  fi

  phase_gate_skip=""
  if [ -n "$phase_lib_bin" ]; then
    # shellcheck disable=SC1090
    source "$phase_lib_bin"
    # Mandatory ordering rule (see phase-heading-patterns.sh's own header): whole-file
    # non-conformance check FIRST, named INCONCLUSIVE branch second, filtered count trusted only
    # in the else branch. The boolean predicate is used; the forbidden
    # `nonconforming_phase_headings <file> | grep -q .` pipe form never appears here.
    if has_nonconforming_phase_headings "$plan_file"; then
      echo "lean-plan-compliance-check.sh: NOTE: $plan_file has a non-conforming phase heading (see scripts/lib/phase-heading-patterns.sh); plan-completion gating is INCONCLUSIVE, proceeding with today's unconditional MUST-EXIST behaviour." >&2
    else
      phase_total=$(grep -cE "$PHASE_HEADING_TOTAL_ERE" "$plan_file" 2>/dev/null) || phase_total=0
      phase_done=$(grep -cE "$PHASE_HEADING_DONE_ERE" "$plan_file" 2>/dev/null) || phase_done=0
      if [ "$phase_total" -eq 0 ]; then
        # No conforming phase headings at all -- the "no data, pass through" convention
        # update-task-status.sh's own phase-check already applies. Every legacy plan predating
        # this change keeps its exact current verdict.
        echo "lean-plan-compliance-check.sh: NOTE: $plan_file has no conforming '### Phase N: ... [STATUS]' headings; plan-completion gating is INCONCLUSIVE, proceeding with today's unconditional MUST-EXIST behaviour." >&2
      elif [ "$phase_done" -lt "$phase_total" ]; then
        phase_gate_skip="skipped (plan not yet complete: ${phase_done}/${phase_total} phases closed; an end-state deliverable cannot be judged missing before the phase that produces it has run)"
      fi
    fi
  else
    echo "lean-plan-compliance-check.sh: NOTE: phase-heading-patterns.sh could not be resolved (override via LEAN_PLAN_COMPLIANCE_PHASE_LIB); continuing with today's unconditional MUST-EXIST behaviour." >&2
  fi

  if [ -n "$phase_gate_skip" ]; then
    echo "COMPLIANCE_CHECK: $phase_gate_skip"
    exit 0
  fi
  # ---------------------------------------------------------------------------------------------

  # MUST-EXIST POLARITY (default, unchanged): every harvested name must be PRESENT. The trailing
  # scope phrase below names the plan's own declared paths too (Decision D8): find_decl_files and
  # find_field_files now search search_roots, which can include a hit outside the resolved source
  # roots, so a hit there is no longer honestly described as "in the resolved source roots"
  # alone. find_module_files stays roots-only (unchanged -- see the header's DECLARATION-KIND AND
  # DOTTED-NAME WIDENING paragraph and this task's Non-Goals), so its own [OK] line keeps its
  # original, still-accurate phrasing untouched.
  for name in $goal_names; do
    if [ -n "$(find_decl_files "$name")" ]; then
      echo "  [OK] $name — found in the resolved source roots or the plan's own declared paths"
    elif [ -n "$(find_field_files "$name")" ]; then
      echo "  [OK] $name — found as a structure/class field in the resolved source roots or the plan's own declared paths"
    elif [ -n "$(find_module_files "$name")" ]; then
      echo "  [OK] $name — found as a Lean module under the resolved source roots"
    else
      echo "  [MISSING] $name — not found in the resolved source roots or the plan's own declared paths"
      compliance_failed=true
    fi
  done

  replacement_targets=$(grep -oP '(?:replacement for|replaces|bypasses|supersedes)\s+`'"$IDENT_PCRE"'`' "$plan_file" 2>/dev/null \
    | grep -oP '`'"$IDENT_PCRE"'`' | tr -d '`')
  for replaced in $replacement_targets; do
    for new_name in $goal_names; do
      new_file=$(find_decl_files "$new_name" | head -1)
      if [ -n "$new_file" ] && grep -q "\b${replaced}\b" "$new_file"; then
        echo "  [INTEGRITY FAIL] $new_name delegates to $replaced"
        compliance_failed=true
      fi
    done
  done
fi

if [ "$compliance_failed" = true ]; then
  echo "COMPLIANCE_CHECK: failed"
  exit 1
else
  echo "COMPLIANCE_CHECK: passed"
  exit 0
fi
