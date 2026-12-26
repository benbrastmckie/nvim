#!/usr/bin/env bash
# zotero-generate-export.sh - Assisted generation of $LITERATURE_DIR/zotero-library.json
# (Better CSL JSON shape) from the user's LOCAL Zotero installation. No network calls other
# than to the LOCAL Zotero HTTP endpoints on 127.0.0.1 -- there is no "cloud" fallback.
#
# USAGE:
#   zotero-generate-export.sh [--output PATH] [--orchestrator-mode true|false] [--force]
#
# DESCRIPTION:
#   Tries three fallback paths, in preference order, to reconstruct a Better CSL JSON
#   export equivalent to Zotero's File -> Export Library -> "Better CSL JSON" feature:
#
#     Path 1 (preferred, Zotero running, no plugin required):
#       Zotero 7's built-in local HTTP API at
#       http://127.0.0.1:23119/api/users/0/items?format=csljson, paginated.
#
#       PAGINATION CONTRACT: termination is driven by the `Total-Results` response header
#       (read once from the first page), never by "this page returned fewer than `limit`
#       items". Zotero's format=csljson serialization silently drops annotation-typed rows
#       from page BODIES while still counting them in Total-Results and the limit/start
#       window -- verified live (a 100-row window containing 19 annotations serialized to
#       only 81 csljson entries) -- so a short mid-library page is normal, not end-of-data.
#       Each page is written to its own temp file and combined once via `jq -s 'add'` at the
#       end; neither a single page nor the running total ever transits argv (the prior bug:
#       a single `--argjson` argument crossing Linux's 128KiB MAX_ARG_STRLEN cap silently
#       truncated any library past ~200 items while still exiting 0). A failed fetch,
#       malformed body, missing Total-Results, or the max_pages guard all abort loudly
#       (non-zero exit, nothing written) -- there is no error-swallowing fallback left in
#       this path.
#
#       ITEMTYPE FILTER: attachment/note/annotation items are excluded by cross-referencing
#       each window's raw (format=json) response, which carries the authoritative
#       `data.itemType`, keyed by item key -- NOT the CSL `.type` field, which cannot carry
#       this filter (Zotero maps itemType "attachment" to CSL type "document", never to
#       "attachment"; a `.type != "attachment"` predicate was a verified no-op).
#
#     Path 2 (enrichment, requires Zotero running + Better BibTeX plugin):
#       Better BibTeX JSON-RPC at http://localhost:23119/better-bibtex/json-rpc,
#       item.citationkey(itemKeys) -- backfills the real "citation-key" field for items
#       pulled via Path 1 (plain Zotero CSL-JSON has no citation-key; that field is a
#       Better-BibTeX-specific addition).
#
#     Path 3 (fallback, Zotero CLOSED -- the sqlite file is locked while Zotero runs):
#       Direct read of the resolved Zotero sqlite file (see ZOTERO_SQLITE_PATH below),
#       reconstructing CSL-JSON from items/itemData/itemDataValues/fieldsCombined,
#       itemCreators/creators, and itemAttachments. No citekey table exists in zotero.sqlite
#       (Better BibTeX keeps its own separate database), so citation-key is always
#       synthesized for Path 3 entries. Excludes attachment/note/annotation items by
#       itemTypes.typeName (never a hardcoded numeric itemTypeID -- IDs are not stable
#       identifiers across Zotero versions/installations; see fetch_path3()'s own comment
#       for the observed IDs and the prior mismatch this replaced).
#
#       RECONSTRUCTED FIELD SET: citation-key, title, type, author, issued, keyword, abstract,
#       attachments, container-title, page, DOI. "type" maps itemTypes.typeName to its CSL
#       equivalent (journalArticle -> article-journal, bookSection -> chapter, conferencePaper
#       -> paper-conference; book/thesis/manuscript/webpage/report pass through identically; an
#       unmapped typeName passes through verbatim rather than emitting null). "container-title"
#       reads publicationTitle first, then bookTitle -- Zotero base-field-maps bookTitle onto
#       publicationTitle for bookSection, and the live database stores a chapter's container
#       under publicationTitle, not bookTitle. A key whose value would be empty is omitted
#       entirely rather than emitted as "", matching how Path 1's CSL-JSON serializes an
#       absent field.
#
#   Every entry is guaranteed a non-null "citation-key" on output: any item lacking a real
#   Better-BibTeX citekey gets one synthesized deterministically as
#   lower(firstAuthorLast) + year + firstTitleWord, with a numeric suffix appended to
#   disambiguate collisions within the generated set. tier2_search() in
#   literature-discover.sh uses citation-key as doc_id, so a null/duplicate value would
#   break de-duplication downstream.
#
#   A one-time pull via any path is a SNAPSHOT, not Zotero's auto-refreshing "Keep updated"
#   export. A sibling ".zotero-library.meta.json" staleness stamp is written next to the
#   output file recording the generation timestamp, source path, and item count. Re-run
#   this generator (with --force if the output already exists) to refresh the snapshot.
#
# OPTIONS:
#   --output PATH               Output path for zotero-library.json. Defaults to the same
#                                resolve_library_path() order used by zotero-search.sh:
#                                  1. $ZOTERO_LIBRARY
#                                  2. $LITERATURE_DIR/zotero-library.json
#                                  3. ~/Projects/Literature/zotero-library.json
#   --orchestrator-mode true|false
#                                Default false (interactive). When true and no local Zotero
#                                data source is found at all (API unreachable AND no
#                                resolved zotero.sqlite present), emits a visible
#                                "[zotero:auto]" error notice to stderr and exits 1 -- it
#                                NEVER writes a silent empty-but-valid JSON array and NEVER
#                                no-ops silently. The caller is instructed to open Zotero
#                                (or otherwise make a data source available) and re-run.
#   --force                      Regenerate even if the output file already exists
#                                (overwrites the existing snapshot).
#   --allow-shrink               Bypass the shrink guard WITHOUT evaluation (see SHRINK GUARD
#                                below) -- the bypass of last resort, not the normal route
#                                through a correction. A corrupt baseline (see BASELINE
#                                QUALITY below) is normally corrected WITHOUT this flag.
#   -h, --help                   Show this help message.
#
# SHRINK GUARD:
#   Before writing, the resolved item count is compared against the PREVIOUS export's
#   item count (read from .zotero-library.meta.json's "item_count", falling back to
#   `jq 'length'` on the existing export file if the stamp is missing/unparseable). If the
#   candidate count is 0, or is more than a 10% shrink from the previous count, the write is
#   BLOCKED (exit 4, nothing written) unless --allow-shrink is given, OR unless the existing
#   export's BASELINE QUALITY disqualifies it as authoritative (see below) -- in which case the
#   write proceeds WITHOUT --allow-shrink, logging a named baseline-rejected rationale. A
#   BLOCKED or baseline-rejected decision also logs a disappeared-item report: up to 20 of the
#   citation-key/title pairs present in the previous export but absent from the candidate, plus
#   the true total. This is DISTINCT from --force: --force is existence-keyed and pre-fetch
#   ("may I overwrite a file that already exists?", exit 3, evaluated before any fetch even
#   happens, and required just to REACH a fetch when the output already exists) -- it is not a
#   safe stand-in for the shrink guard because every guarded run already carries --force by
#   construction (an existing file always requires --force to regenerate at all). --allow-shrink
#   is content-keyed and post-fetch ("may I overwrite with materially less data than before?"),
#   evaluated only once a fetch has actually completed, and is the BYPASS OF LAST RESORT: it
#   skips the shrink guard entirely, including the baseline-quality evaluation below, so prefer
#   letting the guard correct a corrupt baseline on its own before reaching for this flag. When
#   neither the output file nor its meta stamp exists, there is nothing to protect -- the guard
#   is not applicable and the write proceeds normally.
#
# BASELINE QUALITY (corrupt-baseline correction, no --allow-shrink needed):
#   Before a >10% shrink is blocked, the EXISTING export is itself evaluated for whether it is
#   even a trustworthy baseline. It is treated as non-authoritative (corrupt) only when BOTH
#   signals fire together: its item count exactly equals the raw sqlite `items` table row
#   count (the hallmark of an unfiltered export that enumerated attachments/annotations/notes
#   as bibliographic entries), AND its untitled fraction exceeds a 10% threshold. Either signal
#   alone can occur legitimately (a genuinely small, unfiltered library; a real export with a
#   temporarily sparse title field), so this is conjunctive, never disjunctive -- a disjunctive
#   test would silently stop guarding a genuinely shrinking library. On a disqualified baseline,
#   the candidate is written WITHOUT --allow-shrink, with a rationale line that says the
#   baseline was evaluated and rejected -- never phrased like a plain bypass. This evaluation
#   never applies to a candidate with 0 items, which remains an absolute floor regardless of
#   baseline quality.
#
# ENVIRONMENT:
#   ZOTERO_LIBRARY      Explicit output path override (tier 1 of resolve_library_path()).
#   LITERATURE_DIR      Global library root (default: ~/Projects/Literature).
#   ZOTERO_SQLITE_PATH  Override for the Path 3 sqlite file. If unset, the sqlite path is
#                       resolved by zotero-resolve-sqlite-path.sh: (1) this env override;
#                       (2) <dataDir>/zotero.sqlite auto-detected from the default Zotero
#                       profile's prefs.js when extensions.zotero.useDataDir=true; (3)
#                       ~/Zotero/zotero.sqlite default.
#
# OUTPUT:
#   stdout: the resolved output path on success (machine-readable).
#   stderr: all diagnostics, rationale, and the manual-fallback instructions.
#
# EXIT CODES:
#   0  Export written successfully via Path 1 or Path 3 (the item array may legitimately be
#      empty if the resolved library itself has zero items -- that is NOT the same as "no
#      data source found").
#   1  No local Zotero data source found at all (API unreachable AND no resolved
#      zotero.sqlite present) -- covers BOTH --orchestrator-mode false (manual-fallback
#      instructions printed to stderr) AND --orchestrator-mode true (loud visible error
#      printed to stderr instructing the user to open Zotero; no output file is written or
#      overwritten in either case).
#   2  Argument error.
#   3  Output file already exists and --force was not given.
#   4  Shrink guard blocked the write (candidate item count is 0, or shrank more than 10%
#      from the previous export's recorded count) and --allow-shrink was not given. No output
#      file or meta stamp was written or overwritten.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v jq &>/dev/null; then
  echo "Error: jq is required but not found in PATH" >&2
  exit 1
fi

API_BASE="http://127.0.0.1:23119/api/users/0/items"
BBT_RPC="http://localhost:23119/better-bibtex/json-rpc"
ZOTERO_SQLITE="$("$SCRIPT_DIR/zotero-resolve-sqlite-path.sh")"

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------

OUTPUT_PATH=""
ORCHESTRATOR_MODE="false"
FORCE="false"
ALLOW_SHRINK="false"

show_usage() {
  cat >&2 << 'USAGE'
USAGE:
  zotero-generate-export.sh [--output PATH] [--orchestrator-mode true|false] [--force]
                            [--allow-shrink]

Generates $LITERATURE_DIR/zotero-library.json (Better CSL JSON) from LOCAL Zotero via
three fallback paths (Zotero 7 local API, Better BibTeX citekey enrichment, direct sqlite
reconstruction). See the header comment in this script for full details.

--force gates OVERWRITING AN EXISTING FILE AT ALL (existence-keyed, pre-fetch, exit 3 if
omitted and the output already exists) -- it is required just to reach a fetch when the
output already exists. --allow-shrink gates a DIFFERENT, LATER decision: whether the freshly
fetched result may overwrite that existing file with dramatically fewer items (content-keyed,
post-fetch, exit 4 if omitted and the shrink guard trips). Reusing --force for both would make
the shrink guard unbypassable independently, since every guarded run already carries --force
by construction.

--allow-shrink is the BYPASS OF LAST RESORT, not the normal route through a correction: the
shrink guard first evaluates whether the EXISTING export's baseline quality even qualifies as
authoritative (its item count exactly matching the raw sqlite items row count, with a high
untitled fraction, is the hallmark of a corrupt unfiltered export). A disqualified baseline is
corrected automatically, without this flag, logging a named baseline-rejected rationale. Reach
for --allow-shrink only when the existing export really is the better data and should simply
be overwritten regardless.
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --output)
      OUTPUT_PATH="${2:-}"
      shift 2
      ;;
    --orchestrator-mode)
      ORCHESTRATOR_MODE="${2:-false}"
      shift 2
      ;;
    --force)
      FORCE="true"
      shift
      ;;
    --allow-shrink)
      ALLOW_SHRINK="true"
      shift
      ;;
    -h|--help)
      show_usage
      exit 0
      ;;
    *)
      echo "Warning: unrecognized argument '$1' ignored" >&2
      shift
      ;;
  esac
done

if [ "$ORCHESTRATOR_MODE" != "true" ] && [ "$ORCHESTRATOR_MODE" != "false" ]; then
  echo "Error: --orchestrator-mode must be 'true' or 'false', got: $ORCHESTRATOR_MODE" >&2
  exit 2
fi

# ---------------------------------------------------------------------------
# Resolve output path (mirrors zotero-search.sh's resolve_library_path() order)
# ---------------------------------------------------------------------------
resolve_library_path() {
  if [ -n "${ZOTERO_LIBRARY:-}" ]; then
    echo "$ZOTERO_LIBRARY"
    return
  fi
  if [ -n "${LITERATURE_DIR:-}" ]; then
    echo "${LITERATURE_DIR}/zotero-library.json"
    return
  fi
  echo "${HOME}/Projects/Literature/zotero-library.json"
}

if [ -z "$OUTPUT_PATH" ]; then
  OUTPUT_PATH="$(resolve_library_path)"
fi

META_PATH="$(dirname "$OUTPUT_PATH")/.zotero-library.meta.json"

echo "Rationale: resolved output path to $OUTPUT_PATH (orchestrator-mode=$ORCHESTRATOR_MODE, force=$FORCE)." >&2

if [ -f "$OUTPUT_PATH" ] && [ "$FORCE" != "true" ]; then
  echo "zotero-library.json already exists at $OUTPUT_PATH." >&2
  echo "This generator writes a one-time SNAPSHOT, not an auto-refreshing 'Keep updated' export." >&2
  echo "Pass --force to overwrite it with a freshly generated snapshot." >&2
  exit 3
fi

mkdir -p "$(dirname "$OUTPUT_PATH")"

# ---------------------------------------------------------------------------
# Manual-fallback instructions (mirrors zotero-search.sh lines 143-169 wording)
# ---------------------------------------------------------------------------
manual_fallback_text() {
  cat >&2 << MANUAL

Error: No local Zotero data source found (Zotero API unreachable at $API_BASE and no
zotero.sqlite found at $ZOTERO_SQLITE).

To set up Zotero CSL-JSON export manually instead:

1. Install the Better BibTeX plugin for Zotero:
   https://retorque.re/zotero-better-bibtex/

2. In Zotero, go to:
   File -> Export Library...

3. Choose format: "Better CSL JSON"
   Check "Keep updated" for automatic re-export.

4. Save to one of:
   - The path in \$ZOTERO_LIBRARY environment variable
   - \${LITERATURE_DIR}/zotero-library.json (if \$LITERATURE_DIR is set)
   - ~/Projects/Literature/zotero-library.json (default)

Or set the ZOTERO_LIBRARY environment variable to your export path:
   export ZOTERO_LIBRARY=/path/to/your/library.json

Or, to retry assisted generation instead:
   - Start Zotero (Path 1 pulls your whole library live via the local API), OR
   - Ensure the resolved Zotero sqlite file ($ZOTERO_SQLITE) exists (Path 3 reconstructs a
     snapshot while Zotero is closed -- the sqlite file is locked while Zotero is running).
     If your Zotero uses a custom Data Directory, this is auto-detected from your default
     profile's prefs.js; set \$ZOTERO_SQLITE_PATH to override the resolved path directly.
   Then re-run: zotero-generate-export.sh --output "$OUTPUT_PATH"

MANUAL
}

# ---------------------------------------------------------------------------
# Path 1: Zotero 7 built-in local API (preferred, no plugin required)
# ---------------------------------------------------------------------------
probe_zotero_api() {
  local code
  code="$(curl -s -o /dev/null -w '%{http_code}' --connect-timeout 2 --max-time 3 \
    "${API_BASE}?format=csljson&limit=1" 2>/dev/null)" || code=""
  if [ -z "$code" ]; then
    code="000"
  fi
  echo "$code"
}

fetch_path1() {
  local start=0
  local limit=100
  local total=""
  local page_index=0
  local max_pages=2000
  local tmpdir
  local hdr_file page_file filtered_file http_code url
  local raw_file raw_url raw_http_code excluded_file

  tmpdir="$(mktemp -d)" || {
    echo "fetch_path1: error - mktemp -d failed; aborting, no write." >&2
    return 1
  }
  # Cleans up on every exit path, including an interrupting signal mid-loop. Each controlled
  # return point below ALSO removes tmpdir and clears the trap explicitly, so this is a
  # backstop for INT/TERM, not the only cleanup mechanism.
  trap 'rm -rf "$tmpdir"' EXIT INT TERM

  while :; do
    page_file="$tmpdir/page_${page_index}.json"
    url="${API_BASE}?format=csljson&limit=${limit}&start=${start}"

    # Capture response headers only on the first request -- that is the sole place
    # Total-Results is read from; every later request needs only the body.
    if [ -z "$total" ]; then
      hdr_file="$tmpdir/hdr"
      http_code="$(curl -s -D "$hdr_file" -o "$page_file" -w '%{http_code}' \
        --connect-timeout 2 --max-time 20 "$url" 2>/dev/null)" || http_code=""
    else
      http_code="$(curl -s -o "$page_file" -w '%{http_code}' \
        --connect-timeout 2 --max-time 20 "$url" 2>/dev/null)" || http_code=""
    fi

    if [ -z "$http_code" ] || [ "$http_code" != "200" ]; then
      echo "fetch_path1: error - request for start=$start failed (http_code=${http_code:-<none>}); aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    if [ ! -s "$page_file" ] || ! jq empty "$page_file" 2>/dev/null; then
      echo "fetch_path1: error - malformed or unreadable JSON body for start=$start; aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    if [ -z "$total" ]; then
      total="$(grep -i '^Total-Results:' "$hdr_file" 2>/dev/null | tail -n1 | tr -d '\r' | awk '{print $2}')"
      if [ -z "$total" ] || ! [[ "$total" =~ ^[0-9]+$ ]]; then
        echo "fetch_path1: error - missing or non-numeric Total-Results header on the first response; aborting, no write." >&2
        rm -rf "$tmpdir"
        trap - EXIT INT TERM
        return 1
      fi
    fi

    # Exclude attachment/note/annotation items using Zotero's AUTHORITATIVE data.itemType,
    # cross-referenced from the same window's raw (format=json) response by item key -- NOT
    # the CSL .type string, which cannot carry this filter: Zotero maps its "attachment"
    # itemType to CSL type "document" (never "attachment"), so a `.type != "attachment"`
    # predicate is a verified no-op (0 items removed across a full live sweep). Annotation
    # items are already absent from the csljson body itself (see the genuine-end-of-
    # pagination comment below), so this exclusion set only ever actually removes
    # attachment/note keys from $page_file in practice, but is computed uniformly for all
    # three excluded types in case that ever changes.
    raw_file="$tmpdir/raw_${page_index}.json"
    raw_url="${API_BASE}?format=json&limit=${limit}&start=${start}"
    raw_http_code="$(curl -s -o "$raw_file" -w '%{http_code}' \
      --connect-timeout 2 --max-time 20 "$raw_url" 2>/dev/null)" || raw_http_code=""

    if [ -z "$raw_http_code" ] || [ "$raw_http_code" != "200" ]; then
      echo "fetch_path1: error - raw-format (itemType) request for start=$start failed (http_code=${raw_http_code:-<none>}); aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    if [ ! -s "$raw_file" ] || ! jq empty "$raw_file" 2>/dev/null; then
      echo "fetch_path1: error - malformed or unreadable raw-format JSON body for start=$start; aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    excluded_file="$tmpdir/excluded_${page_index}.json"
    if ! jq -c '[.[] | select(.data.itemType as $t | ($t == "attachment" or $t == "note" or $t == "annotation")) | .key]' \
      "$raw_file" > "$excluded_file" 2>/dev/null; then
      echo "fetch_path1: error - failed to compute itemType exclusion set at start=$start; aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    filtered_file="$tmpdir/filtered_${page_index}.json"
    if ! jq --slurpfile excl "$excluded_file" \
      '($excl[0] // []) as $ex |
       [.[] | select( ((((.id // "") | split("/") | last)) as $k | ($ex | index($k))) == null )]' \
      "$page_file" > "$filtered_file" 2>/dev/null; then
      echo "fetch_path1: error - failed to apply itemType exclusion filter at start=$start; aborting, no write." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi

    page_index=$(( page_index + 1 ))
    start=$(( start + limit ))

    if [ "$start" -ge "$total" ]; then
      # Genuine end of pagination. A short (or even zero-length) page is NOT the
      # termination signal here -- format=csljson silently drops annotation-typed rows
      # from page bodies without adjusting Total-Results or the start/limit window, so a
      # short mid-library page is normal. Total-Results is the only trustworthy signal.
      break
    fi

    if [ "$page_index" -ge "$max_pages" ]; then
      echo "fetch_path1: error - max_pages ($max_pages) reached at start=$start before reaching total=$total; aborting, no write. Raise max_pages if this is a legitimately larger library." >&2
      rm -rf "$tmpdir"
      trap - EXIT INT TERM
      return 1
    fi
  done

  local combined
  combined="$(jq -s 'add' "$tmpdir"/filtered_*.json 2>/dev/null)" || combined=""
  if [ -z "$combined" ] || ! echo "$combined" | jq empty 2>/dev/null; then
    echo "fetch_path1: error - failed to combine paged results via jq -s 'add'; aborting, no write." >&2
    rm -rf "$tmpdir"
    trap - EXIT INT TERM
    return 1
  fi

  rm -rf "$tmpdir"
  trap - EXIT INT TERM

  # Ensure every item has a "citation-key" key (null if absent, as plain Zotero CSL-JSON
  # export never includes it -- only Better BibTeX-authored exports do). A failure here is
  # routed to the same loud-abort contract as the rest of this function, not swallowed.
  local final
  final="$(echo "$combined" | jq '[.[] | . + {"citation-key": (.["citation-key"] // null)}]' 2>/dev/null)" || final=""
  if [ -z "$final" ]; then
    echo "fetch_path1: error - failed to default citation-key on the combined result; aborting, no write." >&2
    return 1
  fi
  echo "$final"
}

# ---------------------------------------------------------------------------
# Path 2: Better BibTeX JSON-RPC citekey enrichment
# ---------------------------------------------------------------------------
probe_bbt_rpc() {
  local code
  code="$(curl -s -o /dev/null -w '%{http_code}' --connect-timeout 2 --max-time 3 \
    -X POST -H 'Content-Type: application/json' \
    -d '{"jsonrpc":"2.0","method":"item.search","params":[""],"id":0}' \
    "$BBT_RPC" 2>/dev/null)" || code=""
  if [ -z "$code" ]; then
    code="000"
  fi
  echo "$code"
}

enrich_path2() {
  local items_json="$1"

  local keys_json
  keys_json="$(echo "$items_json" | jq -c '[.[] | (.id // "") | split("/") | last] | map(select(. != ""))' 2>/dev/null || echo "[]")"

  local key_count
  key_count="$(echo "$keys_json" | jq 'length' 2>/dev/null || echo 0)"
  if [ "$key_count" -eq 0 ]; then
    echo "$items_json"
    return
  fi

  local rpc_body
  rpc_body="$(jq -n --argjson keys "$keys_json" '{jsonrpc:"2.0",method:"item.citationkey",params:[$keys],id:1}' 2>/dev/null)" || rpc_body=""

  if [ -z "$rpc_body" ]; then
    echo "$items_json"
    return
  fi

  local rpc_response
  rpc_response="$(curl -s --connect-timeout 2 --max-time 20 -X POST -H 'Content-Type: application/json' \
    -d "$rpc_body" "$BBT_RPC" 2>/dev/null)" || rpc_response=""

  if [ -z "$rpc_response" ] || ! echo "$rpc_response" | jq empty 2>/dev/null; then
    echo "Rationale: Better BibTeX JSON-RPC call failed or returned invalid JSON; citation-key enrichment skipped for this run, will synthesize deterministic keys instead." >&2
    echo "$items_json"
    return
  fi

  local citekey_map
  citekey_map="$(echo "$rpc_response" | jq -c '.result // {}' 2>/dev/null || echo "{}")"

  echo "$items_json" | jq --argjson m "$citekey_map" '
    [.[] | . as $it |
      ( ($it.id // "") | split("/") | last ) as $key |
      ($m[$key] // null) as $ck |
      if $ck != null and $ck != "" then ($it + {"citation-key": $ck}) else $it end
    ]
  ' 2>/dev/null || echo "$items_json"
}

# ---------------------------------------------------------------------------
# Path 3: direct sqlite reconstruction (fallback, Zotero closed)
# ---------------------------------------------------------------------------
fetch_path3() {
  local raw
  raw="$(sqlite3 -readonly -json "$ZOTERO_SQLITE" "
    SELECT
      it.itemID AS itemID,
      it.key AS itemKey,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='title' LIMIT 1)
        LIMIT 1
      ) AS title,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='abstractNote' LIMIT 1)
        LIMIT 1
      ) AS abstractNote,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='date' LIMIT 1)
        LIMIT 1
      ) AS itemDate,
      ityp.typeName AS itemTypeName,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='publicationTitle' LIMIT 1)
        LIMIT 1
      ) AS publicationTitle,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='bookTitle' LIMIT 1)
        LIMIT 1
      ) AS bookTitle,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='pages' LIMIT 1)
        LIMIT 1
      ) AS pages,
      (
        SELECT idv.value FROM itemData id
        JOIN itemDataValues idv ON idv.valueID = id.valueID
        WHERE id.itemID = it.itemID
          AND id.fieldID = (SELECT fieldID FROM fieldsCombined WHERE fieldName='DOI' LIMIT 1)
        LIMIT 1
      ) AS doi,
      (
        SELECT json_group_array(json_object('family', c.lastName, 'given', c.firstName))
        FROM itemCreators ic JOIN creators c ON c.creatorID = ic.creatorID
        WHERE ic.itemID = it.itemID AND ic.creatorTypeID = 8
        ORDER BY ic.orderIndex
      ) AS authorsJson,
      (
        SELECT group_concat(t.name, ', ') FROM itemTags itg JOIN tags t ON t.tagID = itg.tagID
        WHERE itg.itemID = it.itemID
      ) AS tagsCsv,
      (
        SELECT json_group_array(json_object('path', ia.path, 'attKey', aitem.key))
        FROM itemAttachments ia JOIN items aitem ON aitem.itemID = ia.itemID
        WHERE ia.parentItemID = it.itemID AND ia.contentType = 'application/pdf'
      ) AS attachmentsJson
    FROM items it
    JOIN itemTypes ityp ON ityp.itemTypeID = it.itemTypeID
    JOIN libraries lib ON lib.libraryID = it.libraryID AND lib.type = 'user'
    -- Exclude attachment/note/annotation items by TYPE NAME (never a hardcoded numeric ID --
    -- itemTypeID values are not guaranteed stable across Zotero versions/installations, which
    -- is exactly how this query previously shipped broken: NOT IN (1, 3, 28) was meant to
    -- exclude attachment/note/annotation but on this installation 1/3/28 are actually
    -- artwork/audioRecording/podcast (observed: attachment=2, note=26, annotation=37) -- a
    -- verified no-op that let ~61% attachment/note stub entries into every sqlite-path export.
    -- This correction materially REDUCES the exported item count on the sqlite path (stub
    -- entries with empty title/author/issued fields are dropped). A first post-fix
    -- regeneration run over a pre-fix export is EXPECTED to trip the shrink guard above and
    -- legitimately needs --allow-shrink once, to move the recorded baseline to the corrected,
    -- true bibliographic count.
    WHERE it.itemTypeID NOT IN (
      SELECT itemTypeID FROM itemTypes WHERE typeName IN ('attachment', 'note', 'annotation')
    );
  " 2>/dev/null)" || raw="[]"

  if [ -z "$raw" ]; then
    raw="[]"
  fi
  if ! echo "$raw" | jq empty 2>/dev/null; then
    raw="[]"
  fi

  echo "$raw" | jq --arg home "$HOME" '
    def extract_year(d):
      if (d // "") == "" then null
      else
        ( [ (d | scan("[0-9]{4}")) ] | first ) as $first |
        if $first == null then null else ($first | tonumber) end
      end;

    # Map itemTypes.typeName to its CSL equivalent. An unmapped typeName passes through
    # verbatim rather than emitting null -- a silent null would recreate the dropped-field
    # defect for any type this table misses.
    def csl_type:
      {
        "journalArticle": "article-journal",
        "bookSection": "chapter",
        "conferencePaper": "paper-conference",
        "book": "book",
        "thesis": "thesis",
        "manuscript": "manuscript",
        "webpage": "webpage",
        "report": "report"
      } as $map |
      ($map[.] // .);

    [.[] |
      {
        "citation-key": null,
        "title": (.title // ""),
        "type": ((.itemTypeName // "") | csl_type),
        "author": (.authorsJson // "[]" | fromjson),
        "issued": (
          extract_year(.itemDate) as $y |
          if $y == null then {"date-parts": [[]]} else {"date-parts": [[$y]]} end
        ),
        "keyword": (.tagsCsv // ""),
        "abstract": (.abstractNote // ""),
        "attachments": (
          (.attachmentsJson // "[]" | fromjson) |
          map(
            (.path // "") as $p |
            if ($p | startswith("storage:")) then
              { "path": ($home + "/Zotero/storage/" + (.attKey // "") + "/" + ($p[8:])) }
            else
              { "path": $p }
            end
          )
          | map(select(.path != ""))
        )
      }
      # container-title reads publicationTitle first, then bookTitle (Zotero base-field-maps
      # bookTitle onto publicationTitle for bookSection; the live database stores a chapters
      # container under publicationTitle). Omit a key whose value is empty rather than
      # emitting "", matching how Path 1s CSL-JSON serializes an absent field.
      + (
          ((.publicationTitle // .bookTitle // "") ) as $container |
          if $container == "" then {} else {"container-title": $container} end
        )
      + (((.pages // "") ) as $p | if $p == "" then {} else {"page": $p} end)
      + (((.doi // "") ) as $d | if $d == "" then {} else {"DOI": $d} end)
    ]
  ' 2>/dev/null || echo "[]"
}

# ---------------------------------------------------------------------------
# Deterministic non-null citation-key synthesis (shared by all paths)
# ---------------------------------------------------------------------------
# lower(firstAuthorLast) + year + firstTitleWord, disambiguated on collision within the
# generated set by appending "-2", "-3", etc. Real (non-null, non-empty) citation-keys
# (e.g. backfilled by Path 2) are left untouched.
#
# Single bulk `jq` pass over the whole array (a `reduce` carrying a per-base-key counts map
# as state), rather than a per-item bash loop re-parsing/re-serializing the whole array on
# every iteration -- the per-item loop was O(N) `jq` process spawns x O(N) JSON re-parse/
# re-serialize work per spawn, which is quadratic in N and the root cause of the multi-minute
# hang this function used to produce at library sizes in the low thousands. On a bulk-`jq`
# failure, this emits a diagnostic to stderr and nothing on stdout (never `echo "[]"`, which
# would be indistinguishable from a genuinely empty library); the call site's FINAL_COUNT
# guard aborts loudly with no write when that happens.
synthesize_citekeys() {
  local items_json="$1"
  local count
  count="$(echo "$items_json" | jq 'length' 2>/dev/null || echo 0)"

  if [ "$count" -eq 0 ]; then
    echo "[]"
    return
  fi

  local result
  result="$(echo "$items_json" | jq -c '
    def norm_key:
      if . == null then "" else tostring end;
    def strip_fn:
      ascii_downcase | gsub("[^a-z0-9]"; "");
    def synth_fam:
      (((.author[0].family // "") | strip_fn)) as $f |
      if $f == "" then "noauthor" else $f end;
    def synth_yr:
      (((.issued["date-parts"][0][0] // "nd") | tostring)) as $y |
      if ($y == "" or $y == "null") then "nd" else $y end;
    def synth_word:
      ((((.title // "") | split(" ") | map(select(length > 0)) | (.[0] // "")) | strip_fn)) as $w |
      if $w == "" then "notitle" else $w end;

    reduce .[] as $item (
      {"out": [], "counts": {}};
      (($item["citation-key"]) | norm_key) as $ek |
      if ($ek == "" or $ek == "null") then
        ($item | synth_fam) as $fam |
        ($item | synth_yr) as $yr |
        ($item | synth_word) as $word |
        ($fam + $yr + $word) as $base |
        ((.counts[$base] // 0) + 1) as $n |
        (if $n == 1 then $base else ($base + "-" + ($n | tostring)) end) as $final_key |
        {
          "out": (.out + [ ($item | .["citation-key"] = $final_key) ]),
          "counts": (.counts + { ($base): $n })
        }
      else
        {
          "out": (.out + [ ($item | .["citation-key"] = $ek) ]),
          "counts": .counts
        }
      end
    ) | .out
  ' 2>/dev/null)"

  if [ -z "$result" ]; then
    echo "synthesize_citekeys: error - bulk jq citekey synthesis failed; aborting with no output." >&2
    return 1
  fi

  echo "$result"
}

# BASELINE_UNTITLED_THRESHOLD: fraction (0..1) of untitled entries in the existing export above
# which, combined with an exact raw-items-count match, the existing export is treated as
# non-authoritative (corrupt) rather than a legitimate shrinking library. 0.10 (10%) --
# comfortably below the ~17.7% (716/4042) untitled fraction measured on the corrupt baseline
# this guard is meant to catch, and comfortably above the near-zero untitled fraction any real
# bibliographic export should carry.
BASELINE_UNTITLED_THRESHOLD="0.10"

# compute_untitled_fraction PATH -- fraction of entries in the export at PATH with an empty or
# missing title. Prints "" (not a number) on a missing/unreadable file or empty array, which
# callers must treat as "not established", never as 0.
compute_untitled_fraction() {
  local path="$1"
  if [ ! -f "$path" ]; then
    echo ""
    return
  fi
  jq -r '
    length as $n |
    if $n == 0 then ""
    else
      ([.[] | select((.title // "") == "")] | length) as $untitled |
      ($untitled / $n)
    end
  ' "$path" 2>/dev/null || echo ""
}

# compute_raw_items_count -- the raw `items` table row count of the resolved Zotero sqlite
# database, or "" (not a number) if the sqlite path is unresolvable (e.g. a Path 1 run with no
# local sqlite file) -- callers must treat "" as "not established", never as 0.
compute_raw_items_count() {
  if [ ! -f "$ZOTERO_SQLITE" ] || ! command -v sqlite3 &>/dev/null; then
    echo ""
    return
  fi
  sqlite3 -readonly "$ZOTERO_SQLITE" "SELECT COUNT(*) FROM items;" 2>/dev/null || echo ""
}

# report_disappeared_items PREVIOUS_ITEMS_PATH CANDIDATE_ITEMS_JSON -- on any blocked or
# baseline-rejected decision, diffs the previous export's citation-key/title identity against
# the candidate's and logs up to MAX_DISAPPEARED_REPORT of the entries present before and
# absent after, plus the true total (never silently capped without saying so). Identity is
# citation-key when present, falling back to title -- matching how the guard's two inputs
# (citation-key, title) are described throughout this file. A missing/unparseable previous
# file or candidate JSON is a silent no-op (this is a best-effort diagnostic, never a reason to
# fail the guard itself).
report_disappeared_items() {
  local previous_path="$1"
  local candidate_json="$2"
  local max_report=20

  if [ ! -f "$previous_path" ] || [ -z "$candidate_json" ]; then
    return
  fi
  if ! echo "$candidate_json" | jq empty 2>/dev/null; then
    return
  fi

  local report
  report="$(jq -n --slurpfile prev "$previous_path" --argjson cand "$candidate_json" --argjson max "$max_report" '
    def ident: ((.["citation-key"] // null) // (.title // "")) ;
    ($prev[0] // []) as $p |
    ($cand | map(ident)) as $cand_idents |
    ($p | map(select((ident as $i | ($cand_idents | index($i)) == null)))) as $disappeared |
    {
      total: ($disappeared | length),
      sample: ($disappeared | .[0:$max] | map({"citation-key": (.["citation-key"] // null), "title": (.title // "")}))
    }
  ' 2>/dev/null)" || return

  local total
  total="$(echo "$report" | jq -r '.total // 0' 2>/dev/null)" || total=0
  if [ "$total" -eq 0 ]; then
    return
  fi

  echo "Shrink guard: disappeared-item report -- $total entr$([ "$total" -eq 1 ] && echo y || echo ies) present in the previous export but absent from the candidate. Showing up to $max_report:" >&2
  echo "$report" | jq -r '.sample[] | "  - [\(.["citation-key"] // "no-citekey")] \(.title // "(no title)")"' >&2
}

# ---------------------------------------------------------------------------
# Shrink guard: refuse to overwrite an existing export with dramatically fewer items
# unless --allow-shrink is given. Applies to every path (1, 2, and 3) -- the loss scenario
# is defined by what gets WRITTEN, not by which path produced it. See the SHRINK GUARD
# section in the header comment for the full --force-vs-allow-shrink rationale.
#
# Before blocking a >10% shrink, the existing export's BASELINE QUALITY is itself evaluated:
# when its item count exactly equals the raw sqlite `items` row count AND its untitled
# fraction exceeds BASELINE_UNTITLED_THRESHOLD, the baseline is treated as non-authoritative
# (corrupt) rather than a legitimate shrinking library, and the write proceeds with a named
# baseline-rejected rationale -- never a silent pass, and never worded like a plain
# --allow-shrink bypass. Both signals must fire together: either alone can occur legitimately
# (a genuinely unfiltered small library; a real but temporarily sparse title field), so a
# disjunctive test would silently stop guarding a genuinely shrinking library. This evaluation
# never applies to the zero-candidate-items block below, which remains an absolute floor
# regardless of baseline quality.
# ---------------------------------------------------------------------------
check_shrink_guard() {
  local candidate_count="$1"
  local candidate_items="${2:-}"
  local previous_count=""
  local previous_source=""

  if [ -f "$META_PATH" ]; then
    previous_count="$(jq -r '.item_count // empty' "$META_PATH" 2>/dev/null)" || previous_count=""
    if [ -n "$previous_count" ]; then
      previous_source="$META_PATH"
    fi
  fi

  if [ -z "$previous_count" ] && [ -f "$OUTPUT_PATH" ]; then
    previous_count="$(jq 'length' "$OUTPUT_PATH" 2>/dev/null)" || previous_count=""
    if [ -n "$previous_count" ]; then
      previous_source="$OUTPUT_PATH (re-parsed directly; meta stamp missing or unparseable)"
    fi
  fi

  if [ -z "$previous_count" ]; then
    if [ -f "$META_PATH" ] || [ -f "$OUTPUT_PATH" ]; then
      # A prior export and/or stamp exists on disk but neither yielded a usable count --
      # an unknown baseline is NOT a safe baseline. Block rather than guess.
      echo "Shrink guard: BLOCKED. A previous export or meta stamp exists at $OUTPUT_PATH / $META_PATH but its item count could not be determined (corrupt or unreadable). An unknown baseline is not treated as safe." >&2
      echo "Pass --allow-shrink to proceed anyway." >&2
      return 1
    fi
    # This branch is the exception, not the norm, for THIS library: a real, complete export
    # is expected to already be on disk in the live/primary scenario this guard protects.
    # It IS the legitimate outcome for a genuinely first-ever regeneration, though.
    echo "Shrink guard: not applicable -- no previous export or meta stamp found at $OUTPUT_PATH / $META_PATH. Proceeding." >&2
    return 0
  fi

  if ! [[ "$previous_count" =~ ^[0-9]+$ ]]; then
    echo "Shrink guard: BLOCKED. Previous item count read from $previous_source is not a valid non-negative integer ('$previous_count')." >&2
    echo "Pass --allow-shrink to proceed anyway." >&2
    return 1
  fi

  if [ "$candidate_count" -eq 0 ]; then
    echo "Shrink guard: BLOCKED. Candidate export has 0 items; previous export ($previous_source) had $previous_count. Refusing to overwrite a real export with an empty one." >&2
    echo "Pass --allow-shrink to proceed anyway (e.g. zotero-generate-export.sh --force --allow-shrink ...)." >&2
    report_disappeared_items "$OUTPUT_PATH" "$candidate_items"
    return 1
  fi

  # Block when candidate < previous * 0.9 (a >10% shrink), computed integer-safe as
  # candidate*10 < previous*9.
  if [ $(( candidate_count * 10 )) -lt $(( previous_count * 9 )) ]; then
    # Evaluate baseline quality before blocking. A baseline is non-authoritative only when
    # BOTH signals fire -- its count exactly equals the raw sqlite items row count, AND its
    # untitled fraction exceeds BASELINE_UNTITLED_THRESHOLD.
    local raw_items_count untitled_fraction
    raw_items_count="$(compute_raw_items_count)"
    untitled_fraction="$(compute_untitled_fraction "$OUTPUT_PATH")"

    if [ -n "$raw_items_count" ] && [[ "$raw_items_count" =~ ^[0-9]+$ ]] \
       && [ "$previous_count" -eq "$raw_items_count" ] \
       && [ -n "$untitled_fraction" ] \
       && awk -v f="$untitled_fraction" -v t="$BASELINE_UNTITLED_THRESHOLD" 'BEGIN { exit !(f > t) }'; then
      echo "Shrink guard: baseline REJECTED as non-authoritative (corrupt). Previous export ($previous_source) has $previous_count items, exactly matching the raw sqlite 'items' row count ($raw_items_count) -- the hallmark of an unfiltered export that enumerated attachments/annotations/notes as entries -- and an untitled fraction of $untitled_fraction, exceeding the $BASELINE_UNTITLED_THRESHOLD threshold. Evaluated and rejected, not bypassed: proceeding with the $candidate_count-item candidate as the correction." >&2
      report_disappeared_items "$OUTPUT_PATH" "$candidate_items"
      return 0
    fi

    echo "Shrink guard: BLOCKED. Candidate export has $candidate_count items, a >10% shrink from the previous $previous_count (source: $previous_source). Threshold: candidate must be >= 90% of previous. Baseline quality check: raw items row count=${raw_items_count:-not-established}, untitled fraction=${untitled_fraction:-not-established} (threshold $BASELINE_UNTITLED_THRESHOLD) -- did not qualify as non-authoritative, so the baseline is still treated as safe." >&2
    echo "Pass --allow-shrink to proceed anyway (e.g. zotero-generate-export.sh --force --allow-shrink ...)." >&2
    report_disappeared_items "$OUTPUT_PATH" "$candidate_items"
    return 1
  fi

  echo "Shrink guard: OK. Candidate count $candidate_count vs. previous $previous_count (source: $previous_source)." >&2
  return 0
}

# ---------------------------------------------------------------------------
# Atomic writes
# ---------------------------------------------------------------------------
write_output() {
  local items_json="$1"
  local tmp_out
  tmp_out="${OUTPUT_PATH}.tmp.$$"
  echo "$items_json" | jq '.' > "$tmp_out"
  mv "$tmp_out" "$OUTPUT_PATH"
}

write_meta_stamp() {
  local source="$1"
  local source_path="$2"
  local item_count="$3"
  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  local meta
  meta="$(jq -n \
    --arg generated "$now" \
    --arg source "$source" \
    --arg source_path "$source_path" \
    --argjson count "$item_count" \
    '{
      "_generated": $generated,
      "source": $source,
      "source_path": $source_path,
      "item_count": $count,
      "note": "This is a one-time snapshot of your local Zotero library, NOT an auto-refreshing \"Keep updated\" export. Re-run zotero-generate-export.sh --force to pull a fresh snapshot."
    }')"

  local tmp_meta
  tmp_meta="${META_PATH}.tmp.$$"
  echo "$meta" | jq '.' > "$tmp_meta"
  mv "$tmp_meta" "$META_PATH"
}

# ---------------------------------------------------------------------------
# Generation control flow
# ---------------------------------------------------------------------------
ITEMS='[]'
SOURCE=""
SOURCE_PATH=""

API_PROBE="$(probe_zotero_api)"

if [ "$API_PROBE" = "200" ]; then
  echo "Rationale: Zotero local API reachable at $API_BASE; using Path 1 (live pull)." >&2
  if ! ITEMS="$(fetch_path1)"; then
    echo "[zotero:auto] Error: Path 1 (Zotero local API) failed partway through pagination. Aborting WITHOUT writing $OUTPUT_PATH -- overwriting a complete export with a truncated one is exactly the data-loss failure mode this abort exists to prevent. See the fetch_path1 diagnostic above for the specific cause. Re-run once resolved, or close Zotero so Path 3 (direct sqlite reconstruction) runs instead." >&2
    exit 1
  fi
  SOURCE="zotero7-local-api"
  SOURCE_PATH="$API_BASE"

  BBT_PROBE="$(probe_bbt_rpc)"
  if [ "$BBT_PROBE" = "200" ]; then
    echo "Rationale: Better BibTeX JSON-RPC reachable at $BBT_RPC; enriching citation-keys (Path 2)." >&2
    ITEMS="$(enrich_path2 "$ITEMS")"
    SOURCE="zotero7-local-api+bbt-citekeys"
  else
    echo "Rationale: Better BibTeX JSON-RPC not reachable (probe returned $BBT_PROBE); citation-keys will be synthesized deterministically for any item lacking one." >&2
  fi
elif [ -f "$ZOTERO_SQLITE" ] && command -v sqlite3 &>/dev/null; then
  echo "Rationale: Zotero local API not reachable (probe returned $API_PROBE); falling back to Path 3 (direct sqlite reconstruction of $ZOTERO_SQLITE while Zotero is closed)." >&2
  ITEMS="$(fetch_path3)"
  SOURCE="sqlite-reconstruction"
  SOURCE_PATH="$ZOTERO_SQLITE"
else
  if [ "$ORCHESTRATOR_MODE" = "true" ]; then
    # No local Zotero data source found at all. This branch MUST fail loudly and MUST NOT
    # write an empty (or any) zotero-library.json -- a silent empty-but-valid export
    # looks like a legitimate zero-item library to every downstream
    # consumer, masking the real "no data source" condition. Orchestrator/non-interactive
    # callers get a visible logged error and a non-zero exit instead, exactly like the
    # interactive branch below, phrased for an unattended context.
    echo "[zotero:auto] Error: no local Zotero data source found (API probe returned $API_PROBE at $API_BASE, and no zotero.sqlite at the resolved path $ZOTERO_SQLITE). Orchestrator mode does NOT write a silent empty-but-valid zotero-library.json for this condition -- doing so would be indistinguishable from a genuinely empty library. Open Zotero (Path 1, live API) or ensure the resolved sqlite path exists (Path 3), then re-run: zotero-generate-export.sh --orchestrator-mode true --output \"$OUTPUT_PATH\". If your Zotero uses a custom Data Directory, set \$ZOTERO_SQLITE_PATH to override auto-detection. No output file was written or overwritten." >&2
    exit 1
  else
    manual_fallback_text
    exit 1
  fi
fi

ITEMS="$(synthesize_citekeys "$ITEMS")"

FINAL_COUNT="$(echo "$ITEMS" | jq 'length' 2>/dev/null)" || FINAL_COUNT=""
if [ -z "$FINAL_COUNT" ] || ! [[ "$FINAL_COUNT" =~ ^[0-9]+$ ]]; then
  echo "Error: failed to compute the final item count from the generated result; aborting, no write." >&2
  exit 1
fi

if [ "$ALLOW_SHRINK" = "true" ]; then
  echo "Rationale: --allow-shrink given; shrink guard bypassed without evaluation." >&2
elif ! check_shrink_guard "$FINAL_COUNT" "$ITEMS"; then
  exit 4
fi

write_output "$ITEMS"

write_meta_stamp "$SOURCE" "$SOURCE_PATH" "$FINAL_COUNT"

echo "Rationale: wrote $FINAL_COUNT entries to $OUTPUT_PATH (source: $SOURCE)." >&2
echo "This is a ONE-TIME SNAPSHOT, not an auto-refreshing 'Keep updated' export -- re-run this generator (--force) to refresh it. Staleness stamp: $META_PATH" >&2

echo "$OUTPUT_PATH"
exit 0
