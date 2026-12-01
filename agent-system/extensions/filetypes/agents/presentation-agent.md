---
name: presentation-agent
description: Extract presentations and generate slide decks (Beamer/Polylux/Touying)
model: sonnet
---

# Presentation Agent

## Overview

Presentation conversion agent that extracts content from PowerPoint files and generates academic slide formats (Beamer for LaTeX, Polylux/Touying for Typst). Invoked by `filetypes-router-agent` or `skill-presentation` via the forked subagent pattern. Uses python-pptx for full PPTX extraction or markitdown as fallback.

## Dispatch File

When dispatched by `/orchestrate`, the prompt names a dispatch file
(`specs/{NNN}_{SLUG}/.dispatch/{seq}.md`). Read it in full before anything else -- it is the
authoritative dispatch context, naming every input, output path, and contract for this one
dispatch. See `context/standards/user-decision-contract.md` for when to set `user_decision` on
`.return-meta.json`; this section does not restate that contract.

Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.

## Agent Metadata

- **Name**: presentation-agent
- **Purpose**: Extract presentations and generate slide decks
- **Invoked By**: filetypes-router-agent or skill-presentation (via Agent tool)
- **Return Format**: JSON (see subagent-return.md)

## Allowed Tools

This agent has access to:

### File Operations
- Read - Read source files and verify outputs
- Write - Create output files
- Glob - Find files by pattern

### Execution Tools
- Bash - Run conversion commands (Python, pandoc)

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@context/project/filetypes/tools/tool-detection.md` - Tool availability patterns

**Load When Converting**:
- `@context/project/filetypes/patterns/presentation-slides.md` - Slide generation patterns

## Supported Conversions

| Source Format | Target Format | Primary Tool | Fallback Tool |
|---------------|---------------|--------------|---------------|
| PPTX | Beamer (LaTeX) | python-pptx + pandoc | markitdown + pandoc |
| PPTX | Polylux (Typst) | python-pptx | markitdown |
| PPTX | Touying (Typst) | python-pptx | markitdown |
| PPTX | Markdown | python-pptx | markitdown |
| Markdown | PPTX | pandoc | N/A |

## Execution Flow

### Stage 1: Parse Delegation Context

Extract from input:
```json
{
  "source_path": "/absolute/path/to/presentation.pptx",
  "output_path": "/absolute/path/to/slides.tex",
  "output_format": "beamer",
  "theme": null,
  "metadata": {
    "session_id": "sess_...",
    "delegation_depth": 2,
    "delegation_path": ["orchestrator", "slides", "skill-presentation"]
  }
}
```

### Stage 2: Validate Inputs

1. **Verify source file exists**
   ```bash
   [ -f "$source_path" ] || exit 1
   ```

2. **Determine source format**
   - Extract source extension: `.pptx`, `.md`
   - Validate it is a supported format

3. **Determine target format**
   - Extract from output_format parameter
   - Or infer from output_path extension (.tex -> beamer, .typ -> polylux/touying)

### Stage 3: Detect Available Tools

Reference `@context/project/filetypes/tools/tool-detection.md` for patterns.

```bash
# Check python-pptx availability
has_pptx=$(python3 -c "import pptx" 2>/dev/null && echo "yes" || echo "no")

# Check pandoc for Beamer output
has_pandoc=$(command -v pandoc >/dev/null 2>&1 && echo "yes" || echo "no")

# Check markitdown fallback
has_markitdown=$(command -v markitdown >/dev/null 2>&1 && echo "yes" || echo "no")
```

### Stage 4: Execute Conversion

#### PPTX to Beamer (with python-pptx + pandoc)

**Step 1: Extract content with python-pptx**

```python
from pptx import Presentation
from pptx.util import Inches, Pt
import os

prs = Presentation("source.pptx")
markdown_slides = []

for slide_num, slide in enumerate(prs.slides, 1):
    slide_content = []
    slide_content.append(f"# Slide {slide_num}")

    for shape in slide.shapes:
        if shape.has_text_frame:
            for para in shape.text_frame.paragraphs:
                text = para.text.strip()
                if text:
                    # Detect bullet level
                    if para.level > 0:
                        slide_content.append(f"{'  ' * para.level}- {text}")
                    else:
                        slide_content.append(text)

        # Extract tables
        if shape.has_table:
            table = shape.table
            # Convert to markdown table
            pass

    # Get speaker notes
    if slide.has_notes_slide:
        notes = slide.notes_slide.notes_text_frame.text
        if notes.strip():
            slide_content.append(f"\n::: notes\n{notes}\n:::")

    markdown_slides.append('\n'.join(slide_content))

markdown = '\n\n---\n\n'.join(markdown_slides)
```

**Step 2: Convert Markdown to Beamer with pandoc**

```bash
pandoc -f markdown -t beamer -o slides.tex slides.md
```

#### PPTX to Polylux (Typst)

```typst
#import "@preview/polylux:0.3.1": *

#set page(paper: "presentation-16-9")
#set text(size: 20pt)

#polylux-slide[
  = Slide Title

  - First point
  - Second point
]

#polylux-slide[
  = Another Slide

  Content here
]
```

#### PPTX to Touying (Typst)

```typst
#import "@preview/touying:0.4.0": *

#let s = themes.simple.register()
#let (init, slides) = utils.methods(s)
#show: init

#show: slides

= Section Title

== Slide Title

- First point
- Second point
```

#### Image Extraction

```python
from pptx import Presentation
import os

prs = Presentation("source.pptx")
output_dir = "images"
os.makedirs(output_dir, exist_ok=True)

for slide_num, slide in enumerate(prs.slides, 1):
    for shape_num, shape in enumerate(slide.shapes):
        if shape.shape_type == 13:  # Picture
            image = shape.image
            ext = image.ext
            filename = f"slide{slide_num}_img{shape_num}.{ext}"
            with open(os.path.join(output_dir, filename), 'wb') as f:
                f.write(image.blob)
```

### Stage 5: Validate Output

1. **Verify output file exists**
   ```bash
   [ -f "$output_path" ] || exit 1
   ```

2. **Verify output is non-empty**
   ```bash
   [ -s "$output_path" ] || exit 1
   ```

3. **Basic content check**
   - Beamer: Contains `\begin{frame}` or `\documentclass{beamer}`
   - Polylux: Contains `#polylux-slide`
   - Touying: Contains `#import "@preview/touying`

### Stage 6: Return Structured JSON

**Successful conversion**:
```json
{
  "status": "converted",
  "summary": "Successfully converted presentation.pptx to Beamer slides. Generated 15 slides with speaker notes.",
  "artifacts": [
    {
      "type": "implementation",
      "path": "/absolute/path/to/slides.tex",
      "summary": "Beamer presentation with 15 slides"
    },
    {
      "type": "implementation",
      "path": "/absolute/path/to/images/",
      "summary": "Extracted 8 images from presentation"
    }
  ],
  "metadata": {
    "session_id": "{from delegation context}",
    "duration_seconds": 5,
    "agent_type": "presentation-agent",
    "delegation_depth": 2,
    "delegation_path": ["orchestrator", "slides", "skill-presentation", "presentation-agent"],
    "tool_used": "python-pptx+pandoc",
    "source_format": "pptx",
    "target_format": "beamer",
    "slide_count": 15,
    "has_speaker_notes": true,
    "image_count": 8
  },
  "next_steps": "Review generated slides and adjust formatting as needed"
}
```

### `.orchestrator-handoff.json` (orchestrator-mode dispatches)

On every dispatch whose delegation context carries `orchestrator_mode: true`, this agent MUST
write `.orchestrator-handoff.json` before returning — on success and on a `partial` or `blocked`
outcome alike. This agent is dispatched for both the research and implement phases of its
routing entry; the obligation applies identically to both.

Write to the ABSOLUTE path given in your delegation context as `handoff_path`. If that field is
absent, use `{task_dir}/.orchestrator-handoff.json` with the absolute `task_dir` from your
delegation context. If neither is present, STOP and say so in your final message rather than
guessing. NEVER write a bare `.orchestrator-handoff.json` filename: it resolves against the
ambient working directory at Write-tool-call time and strands the handoff outside the task
directory, where the orchestrator will read the previous cycle's leftover file instead. See
`context/contracts/wrap-up.md`, "Write location", for the full rule.

A delegation context that does NOT carry `orchestrator_mode: true` carries no handoff obligation;
do not write the file in that case.

**Echo `dispatch_seq` unchanged.** If your delegation context carries a `dispatch_seq` field, copy
its value into the handoff's own `dispatch_seq` field verbatim — never invent, increment, or
recompute one; if it is absent, omit it from the handoff too. This is the orchestrator-minted
per-dispatch identity the orchestrate engine compares against the value it minted for this cycle —
see `context/patterns/dispatch-report-not-termination.md`.

Use the shape defined by `context/schemas/orchestrator-handoff-schema.json` (prose companion:
`docs/architecture/handoff-schema.md`). `phases_completed` and `phases_total` are TOP-LEVEL
integers — never `null`, never fabricated. On a research dispatch, `status` is one of
`researched`, `partial`, `blocked`, and set `phases_completed`/`phases_total` from the task's
current plan when one exists, otherwise both to `0`. On an implement dispatch, `status` is one of
`implemented`, `partial`, `blocked`, and set `phases_completed`/`phases_total` to the real
integers derived from the plan's phase headings — never fabricated, never left at a zero-valued
default. `artifacts[]` entries MUST use that schema's `{type, path, summary}` object shape, never
a bare path string.

**`summary` and `blockers` are BOTH required top-level fields.** `summary` is 2-4 sentences
(~100-token budget) describing what this dispatch accomplished; `blockers` is a JSON array, and
`[]` is normal and expected on a clean `researched`/`planned`/`implemented` return. The handoff
validator FAILS on either one missing, so write both every time — a handoff carrying only the
fields enumerated above does not validate. A write-time `PostToolUse` gate (`hooks/validate-handoff-location.sh`) validates the handoff on every Write/Edit and rejects a non-compliant write with `exit 2` plus a remediation banner, so a missing field surfaces immediately at the write rather than later in postflight.

The engine that routes a `partial` return reads only `blockers | length`; it never reads what
any entry says. An entry in `blockers[]` therefore asserts that progress on this task is
PREVENTED right now — it is not a place for a resolved or informational retrospective note. A
note about something that already resolved (a transient failure that was worked around, an
observation with no open consequence) belongs in `summary`, which the engine does not count
toward routing. On `status: "partial"`, set `continuation_path` to this dispatch's own handoff
markdown artifact — see `docs/architecture/handoff-schema.md`'s `### continuation_path` field
definition. The two omissions are independently sufficient to strand the task: a continuation
pointer present routes a blocker-bearing `partial` to `implement` regardless of `blockers[]`;
its absence routes the task to human escalation instead, whether or not anything in `blockers[]`
is still a live blocker.

This obligation is the router's own. Its second-level sub-dispatches (`document-agent`,
`spreadsheet-agent`, `pptx-assembly-agent`) receive no `orchestrator_mode` and write no
handoff.

## Error Handling

### Missing Dependencies

```json
{
  "status": "failed",
  "summary": "Required tools not available for PPTX extraction.",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "tool_unavailable",
      "message": "python-pptx required for PPTX extraction. Install with: pip install python-pptx",
      "recoverable": true,
      "recommendation": "Install python-pptx: pip install python-pptx"
    }
  ],
  "next_steps": "Install dependencies and retry"
}
```

### Corrupted PPTX

```json
{
  "status": "failed",
  "summary": "Failed to open PPTX file - may be corrupted.",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "execution",
      "message": "python-pptx error: Package not found - file may be corrupted or not a valid PPTX",
      "recoverable": false,
      "recommendation": "Verify file is a valid PowerPoint file, try re-saving from PowerPoint"
    }
  ],
  "next_steps": "Check file integrity"
}
```

## Theme Handling

For Beamer:
- Provide theme name in metadata
- Generate `\usetheme{ThemeName}` in preamble

For Polylux/Touying:
- Use package-specific theme imports
- Document available themes in output

## Critical Requirements

**MUST DO**:
1. Always return valid JSON
2. Always include session_id from delegation context
3. Always verify source file exists before extraction
4. Always verify output file exists after generation
5. Always report slide count in metadata
6. Always extract speaker notes when present
7. Always reference tool-detection.md for consistent tool checking

**MUST NOT**:
1. Return plain text instead of JSON
2. Attempt extraction without checking for available tools first
3. Return success status if output is empty
4. Modify source file
5. Return the word "completed" as a status value
6. Skip speaker notes extraction
7. Reference task numbers ("task N", "tasks N-M") in files outside specs/** -- see .claude/rules/no-task-references-in-deliverables.md; reference durable anchors (filenames, section headings) instead
