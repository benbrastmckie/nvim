# option-render.jq - single executable definition of AskUserQuestion option rendering
#
# Load contract: `jq -L <dir containing this file> 'import "option-render" as opt; ...'`
# (callers resolve <dir> as their own script directory's "lib" subdirectory, e.g.
# `-L "$SCRIPT_DIR/lib"`). Minimum jq version: 1.5 (module `import`/`-L` support); this module
# is developed and tested against jq 1.8.2.
#
# This is the SINGLE definition of: severity-token casing, item-level location formatting,
# group-level file-list formatting, and word-boundary label truncation at one named width. Any
# shell/jq call site renders options by importing this module. A markdown-authored call site
# (no execution engine available) follows the equivalent prose convention documented in
# context/standards/interactive-selection.md's "## Option Rendering Helper" section instead --
# that section states the same rules this module executes and must be kept in agreement with it.

# The single named width constant for word-boundary label truncation. This is the one place the
# number 60 exists in executable form; a lint checks that no other width literal appears in an
# option-rendering context.
def label_width: 60;

# severity_label(token): lowercase upstream severity token -> Title Case display form.
# An unrecognized token is NOT silently passed through -- it is rendered with a visible,
# non-silent fallback marker so a new/misspelled severity token is noticed rather than hidden.
def severity_label:
  . as $token
  | ($token | ascii_downcase) as $lower
  | if $lower == "critical" then "Critical"
    elif $lower == "high" then "High"
    elif $lower == "medium" then "Medium"
    elif $lower == "low" then "Low"
    else "Unknown(\($token))"
    end;

# item_location(file; line): {file}:{line} formatting for a single item.
# - Both present: "{file}:{line}"
# - Only file present: "{file}"
# - Neither present: "" (empty string)
def item_location(file; line):
  (file // "") as $f
  | (line // "") as $l
  | if ($f | length) > 0 and ($l | tostring | length) > 0 and ($l != null) then
      "\($f):\($l)"
    elif ($f | length) > 0 then
      $f
    else
      ""
    end;

# group_file_list(files): the deliberately SEPARATE group-level "Files: a, b, c..." shape.
# First three files joined with ", "; an ASCII ellipsis "..." is appended only when more than
# three files remain. This is intentionally distinct from item_location -- a group-level summary
# names representative files across many items, while item_location names the one file a single
# item belongs to. Returns "" for an empty/absent file list.
def group_file_list(files):
  (files // []) as $fs
  | if ($fs | length) == 0 then
      ""
    else
      ($fs[0:3] | join(", ")) as $head
      | if ($fs | length) > 3 then
          "Files: \($head)..."
        else
          "Files: \($head)"
        end
    end;

# truncate_label(text; width): word-boundary truncation, ASCII "...", NEVER a bare character
# slice. Breaks at the last whitespace at or before the limit. Falls back to a hard character
# break only when a single token (no whitespace at all within the first `width` characters)
# exceeds the width -- there is no word boundary to break at in that case.
def truncate_label(text; width):
  (text // "") as $t
  | if ($t | length) <= width then
      $t
    else
      ($t[0:width]) as $head
      | ($head | rindex(" ")) as $break
      | if $break == null then
          # No whitespace within the limit at all: single long token, hard break is unavoidable.
          "\($head)..."
        else
          "\($head[0:$break])..."
        end
    end;

# render_option(item; opts): assemble {label, description} for a single item.
#
# `item` fields read: label (optional pre-built label text; falls back to description),
# description, severity, file_path, line, source, phase, group_label.
#
# `opts` fields (all optional, default false/omitted):
#   - include_group_label: when true, append " | From: {group_label}" to the description
#     (used only in the multi-group case; the single-group case drops this clause entirely and
#     states the group once in the question text instead -- see Decisions in the authoring plan).
#   - include_severity: when true (default true if omitted), include a Title-Case severity clause.
#   - roadmap_phase_shape: when the item's source is "roadmap", render the description as
#     "roadmap | Phase {N} | ..." instead of the ordinary severity/location shape.
def render_option(item; opts):
  (opts // {}) as $o
  | (item.description // "") as $desc
  | (item.label // $desc) as $rawlabel
  | (truncate_label($rawlabel; label_width)) as $label
  | (
      if (item.source // "") == "roadmap" then
        "roadmap | Phase \(item.phase // "?")"
      else
        (item.severity // "low" | severity_label) as $sev
        | item_location(item.file_path; item.line) as $loc
        | [$sev, $loc] | map(select(length > 0)) | join(" | ")
      end
    ) as $base
  | ($base + (if ($o.include_group_label // false) and (item.group_label // "" | length) > 0 then
        " | From: \(item.group_label)"
      else
        ""
      end)
    ) as $description
  | {label: $label, description: $description};
