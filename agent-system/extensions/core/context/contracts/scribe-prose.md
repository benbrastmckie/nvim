# Scribe Prose Contract

This contract is the single owner of what an agent may write as the TEXT of three distinct
prose kinds: a git commit message, a pull-request or merge-request body, and a pull-request,
review, or issue comment. Every other surface that used to state any of these rules directly
(`rules/git-workflow.md`, `context/standards/git-workflow-narrative.md`,
`skills/skill-git-workflow/SKILL.md`) now points here by path instead of restating them. This
contract does not change WHO may write or publish any of the three kinds, WHEN, or through WHICH
primitive — those questions stay answered exactly where they already are (`rules/git-workflow.md`
for commit primitives and timing, `rules/pr-prohibition.md` for publishing). It answers only what
the TEXT itself must look like once something is about to write it.

Every rule below is labelled **BLOCKING** or **ADVISORY**. A BLOCKING rule is mechanically
decidable from the message text alone and is wired into an exit code by
`scripts/git-commit-scoped.sh` and `hooks/guard-commit-citations.sh` (commit messages only — see
"Mechanical Enforcement" below). An ADVISORY rule is a judgment call (voice, whether prose
reads well, whether a convention was followed in spirit) that a script can at most flag; it
never affects an exit code anywhere, for any prose kind.

## 1. Commit Message

### Required Shape (BLOCKING)

A commit message's **subject** (its first line) must be one of two families, each `{prefix}:
{non-empty text}`:

- **Task-scoped**: starts with the literal word `task`, a space, then some run of
  non-colon characters that contains at least one digit (covering a single task number, a
  comma/range list of several, an OpenCode `OC_{N}` identifier, an optional `phase {P}` or
  `phase {P}.{O}` suffix, or any combination), then `:`, one or more spaces, then non-whitespace
  text. This single structural shape — "task", a digit somewhere before the first colon, a
  colon, and non-empty text after it — deliberately does not pin down the exact digit/phase
  grammar, because the real historical range (single task, multi-task lists, task ranges, phase
  ranges, OpenCode identifiers) is wide and growing; pinning it down tighter would refuse real,
  intentional subjects the moment any new combination is used. The *exact* action wording (e.g.
  matching `rules/git-workflow.md`'s Standard Actions table precisely) is ADVISORY, not BLOCKING
  — see below.
- **System-operation**: starts with one of these exact prefixes, each followed by `:` and
  non-whitespace text: `todo`, `errors`, `review`, `sync`, `slice`, `meta`, `orchestrate
  conclusion`. The last two (`meta:`, `orchestrate conclusion:`) are real, live, script-produced
  forms (`meta-builder-agent.md`; `scripts/orchestrate-conclusion-roadmap.sh` and
  `scripts/milestone-review-handoff.sh`) that predate this contract and were never listed in
  `rules/git-workflow.md`'s System Operations table before this contract absorbed it — see that
  rule file's pointer to this section for the authoritative, current list. `orchestrate
  conclusion:` in particular is always followed by free-form descriptive text (e.g. "channel (a)
  direct fixes", "roadmap regenerate", "milestone review handoff") rather than a fixed enum of
  sub-messages; this contract validates the prefix and the presence of non-empty text after it,
  never the exact wording of what follows.

A subject matching neither family is refused. This is a genuinely restrictive rule by design —
every commit this system's own scripts and agents produce already uses one of these two
families — not an oversight to be loosened later.

### Subject Length (BLOCKING)

A subject longer than 500 characters is refused. This bound is derived from this repository's
own measured history (16,612 commits at authoring time: min 3, mean 54, p50 54, p90 82, p99 112,
max 412 characters), not from a conventional 50/72-character rule, which would be grossly out of
distribution here — this repository's commit subjects are routinely information-dense,
task-scoped sentences, and the longest legitimate ones already exceed 400 characters. 500 is
comfortably above the measured maximum, with margin, so it catches only a genuinely degenerate
subject (e.g. a runaway or duplicated string), never a real one. There is no BLOCKING minimum
length as a character count — the "non-empty text after the colon" clause in the shape rule
above already structurally excludes an empty or placeholder subject; a separate numeric minimum
would only risk refusing a real, short, legitimate subject (several exist in this repository's
own pre-convention history at 3–5 characters) without the measurement discipline below having
ever scoped FOR them.

### The Session Trailer (BLOCKING where it applies, ADVISORY for exact shape)

`scripts/git-commit-scoped.sh` unconditionally appends a trailing `Session: {session_id}` line
to every message it commits — this is a property of that script's own construction, not
something validated here for messages that reach it; by the time this contract's check runs
inside that script, the line it would check is a line that script just wrote. What is checked,
for a message that already carries a line of the shape `^Session: ` (whether added by the
primitive above or present in whatever text a bare `git commit` is about to use): the value
after `Session: ` must be non-empty and contain no whitespace.

**A full history measurement found this trailer is NOT universally present even in otherwise
conforming commits** (roughly 400 of 13,638 subjects matching the shape rule above carry no
`Session:` line at all — commits made through one of the other six git-management surfaces this
contract does not touch, or by a human directly). Requiring its PRESENCE as BLOCKING would
therefore refuse real, conforming history — exactly the false-refusal outcome the measurement
discipline below exists to prevent. Presence is **ADVISORY only**: a conforming message SHOULD
carry a `Session:` trailer, generated per
`context/standards/git-workflow-narrative.md`'s Session ID Lifecycle section, but its absence is
never refused. Likewise, the canonical `sess_{unix_timestamp}_{6_char_random}` shape (and its
sanctioned sub-dispatch-suffixed variant, `sess_{timestamp}_{random}_{suffix}`) is the
recommended value shape — ADVISORY — because a nonzero minority of real historical values
(`sess_slice_gate_ordering`, `demo_sess`) do not match it and are not false positives to refuse.

### Attribution Trailers (BLOCKING where present, never required)

A `Co-Authored-By:` line, if present, must match the standard git trailer shape: a name,
then an email address in angle brackets (`Co-Authored-By: {name} <{email}>`). A
`Claude-Session:` line, if present, must be a well-formed `https://` URL
(`Claude-Session: https://{path}`). Neither line is required, and — contrary to an earlier
working assumption — **the two are not reliably paired**: a full history measurement found
roughly 3,958 commits (of 4,522 total `Co-Authored-By:` occurrences and 566 total
`Claude-Session:` occurrences) carrying exactly one of the two, not both. This is expected, not
an error: `Co-Authored-By:` alone is used by non-Claude-Code-CLI co-authorship (e.g. OpenCode's
own `Co-Authored-By: OpenCode <noreply@opencode.ai>`), and `Claude-Session:` has meaning only
inside a Claude Code CLI session. Requiring the pair, or a fixed relative order, would therefore
also be a false-refusal risk and is **not** a BLOCKING rule. Neither line is produced by any
script — both are harness-injected, per-session instruction text that an interactive agent
copies into its own `--message` argument by hand when present; this contract validates their
shape if an agent chooses to include them, nothing more.

### Voice and Content (ADVISORY)

- Use the imperative, present tense for the subject's action text ("fix", "add", "complete" —
  never "fixed", "adding", "completion of").
- The exact action wording for a task-scoped or system-operation subject SHOULD match
  `rules/git-workflow.md`'s Standard Actions / System Operations table where the operation it
  names has a listed convention; a sensible free-text description is acceptable where it does
  not.
- A body beyond the subject line SHOULD explain *why* the change was made, not restate *what*
  changed (visible in the diff already) — this is a judgment call about a specific message's
  content and is never mechanically decidable, hence ADVISORY only, never BLOCKING.
- No filler, no restating the subject line verbatim in the body, no invented detail not grounded
  in the actual change.

## 2. Pull Request / Merge Request Body

**This section is content and voice guidance for an agent DRAFTING this text, consulted the same
way the commit-message section above is.** No mechanical check reads a PR/MR body anywhere —
`rules/pr-prohibition.md` keeps all such text DRAFT-ONLY for an agent (an agent never publishes
one without an explicit `/slice`/`/please` action from the user), and this contract does not add
one. These rules are therefore all effectively ADVISORY in the sense that no script enforces
them, but they are still the single stated standard for what the drafted text should contain —
not a lower bar, only an unenforced one.

### Required Shape

- A short title (kept under ~70 characters where the forge supports one).
- A body organized under clear sections — minimally a summary of what changed and why, and,
  where applicable, a test plan naming how the change was verified.

### Must / Must Not

- Must describe the actual change being proposed, grounded in what was really done — never a
  fabricated or anticipated outcome.
- Must not claim a test passed, a gate ran clean, or a measurement was taken unless that
  specific claim is true and was actually checked in this work.
- Must not include a task number, task-management artifact reference, or other ephemeral
  internal metadata as the substance of the body — see
  `rules/no-task-references-in-deliverables.md`'s exemption list (PR/branch metadata is exempt
  for naming purposes, e.g. a branch name, but the body's substantive prose is not a carve-out
  to restate task-management bookkeeping in).
- Must not narrate the body's own draft history — no labelling it as a later iteration of
  itself, and no claiming it replaces an earlier draft's decisions — see
  `rules/no-record-versioning-in-deliverables.md`.

### Voice

Clear, scannable prose aimed at a human reviewer who has not seen the working session: state the
change and its motivation plainly, let the diff speak for the mechanical detail, and keep the
summary short enough to read in one pass.

## 3. Pull Request, Review, or Issue Comment

**Same draft-only posture as §2**: no mechanical check reads this text either, and
`rules/pr-prohibition.md` §4 keeps submission (and any edit to an already-published one) behind
an explicit human-granted action. The rules below govern what the drafted text should say.

### Required Shape

A comment is scoped to one point: a specific finding, a specific question, or a specific
response to something already said in the thread. It is not a second PR body.

### Must / Must Not

- Must reflect a fresh read of the thread's current state taken in the same step as drafting the
  comment — a stale read risks duplicating or contradicting a position someone else has since
  posted (see `context/standards/git-workflow-narrative.md`'s Review and Comment Prohibition
  section for the motivating failure modes this guards against).
- Must not restate the PR body or repeat a point already made earlier in the same thread.
- Must not alter the substance of an already-published comment or review by any means once it
  exists — there is no grant that authorizes this, ever (`rules/pr-prohibition.md` §4).

### Voice

Direct and specific: name the exact line, finding, or question, and say what follow-up (if any)
it needs. Avoid hedged, vague, or purely social commentary.

## False-Refusal Measurement Scope

The DONE WHEN bar for the BLOCKING tier above is that it refuses zero commit messages already in
this repository's history. That measurement is scoped to the **conforming subset** — every
historical commit subject that already matches §1's Required Shape rule (a task-scoped or
system-operation prefix followed by `:` and non-empty text) — never the repository's entire,
historically mixed commit log. A large population of pre-convention, directly human-authored ad
hoc subjects (`update`, `cleanup`, `minor`, `Merge branch '...'`, bare `test`) predates every
convention this contract states and is not produced by any governed path today; measuring the
false-refusal rate against that population would show a nonzero rate for nearly every rule here
and would not describe anything this contract is meant to validate going forward. See
`specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/false-refusal-measurement.md`
for the recorded subset definition, its size, and the per-rule zero count.

## Mechanical Enforcement

Only §1 (commit message) is mechanically checked, and only its BLOCKING rules affect an exit
code — never an ADVISORY one, anywhere. Two call sites share one library
(`scripts/lib/scribe-prose-patterns.sh`), mirroring the existing
`scripts/lib/task-reference-patterns.sh` / `scripts/lib/record-version-patterns.sh` two-library
shape: a step inside `scripts/git-commit-scoped.sh`, immediately before its `git commit` call,
validating the fully-constructed `$full_message`; and `hooks/guard-commit-citations.sh`'s
existing bare-`git commit` bypass coverage, extended to validate the `-m "..."` text it already
extracts for its own detection regex. §2 and §3 have no mechanical check at all — see the notes
under each section above.
