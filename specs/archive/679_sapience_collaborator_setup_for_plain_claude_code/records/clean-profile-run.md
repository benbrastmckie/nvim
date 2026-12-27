# Clean-Profile Run: Collaborator-Setup Page

## Approach Used

Fresh scratch `$HOME` with the existing account's own token, per the recorded decision
(`.decisions.json`, cycle 1): a scratch directory tree
(`<session scratchpad>/clean-profile/{home,collaborator-setup-verify-repo}`) carried its own
`.sapience/` directory seeded with a copy of the real `config.json`, `mcp.py`, and
`sapience_cli.py`, and a fresh throwaway git repository stood in for "some other repository."
The scratch tree was deleted (`rm -rf`) immediately after the registration steps below, before
any token-bearing file could linger past this run.

## What Was Executed and Observed

**Section 2 (MCP registration) — exercised and confirmed.**

- `claude mcp add sapience -s local -- python3 "$HOME/.sapience/mcp.py"` (`HOME` = the scratch
  home, run from inside the scratch repo) exited 0 and reported
  `Added stdio MCP server sapience ... to local config`. `claude mcp get sapience` immediately
  after reported `Status: Connected` — the page's documented command works exactly as written.
- The committed-`.mcp.json` alternative (the `${HOME}`/`python3`/`SAPIENCE_HOST` shape from
  section 2) was written into the scratch repo and registered as `Project config (shared via
  .mcp.json)`. Running non-interactively (this dispatch), `claude mcp get` reported
  `Status: Pending approval (run 'claude' here and approve when asked)` — exactly the
  "untrusted/unapproved folder" case the page's headless-run addendum already describes. This
  confirms that addendum rather than correcting it.

**Section 3 (hooks) — exercised and confirmed, against the real `$HOME`.** Because this
repository already carries this extension's identical, byte-for-byte hooks merged into its own
`.claude/settings.local.json`, the five commands from `settings-fragment.json` were run directly
(real `$HOME`, not the scratch one) rather than re-staged under the scratch profile a second
time — the commands themselves are generic and `$HOME`-relative, so this is the same mechanism
the page documents, exercised in place:

- `SessionStart` (`mcp.py --briefing-text`): exited 0, printed a populated "Your Sapience
  remembers…" briefing.
- `UserPromptSubmit` (`sapience_cli.py hook prompt`, fed a synthetic
  `{"session_id": "collaborator-setup-verify-test", "cwd": "<this repo>", "prompt": "..."}`
  payload on stdin): exited 0, printed a `hookSpecificOutput.additionalContext` /
  `systemMessage` pair carrying real vault context — the per-prompt injection the page describes.
- `PreToolUse` (`sapience_cli.py hook tool`, synthetic `Edit` payload): exited 0, printed nothing
  (the dedupe/no-prior-file path for a first-seen session+file pair — not an error).
- `SessionEnd` (`mcp.py --receipt`): exited 0, printed a populated receipt line.
- `Stop` (`mcp.py --effect-line`, wrapped in the `jq -e .` validity gate): exited 0, printed
  nothing (no prior turn tracked for the synthetic session id, so the degrade-to-silence path —
  not an error).

All five hook commands ran without error and produced the shapes the page documents (a populated
briefing/receipt, a populated per-prompt context block, or a correct silent no-op for a synthetic
session with no prior state to report on).

**Section 5 (verify step) — NOT executed as a real write; see "What Was Not Exercised" below.**
The page's write recipe's project-key resolution step WAS exercised read-only: `GET
/v1/people/projects` was called with the real token and its response inspected directly (no
`/ingest-kos` call made). This surfaced a real, out-of-scope defect, corrected in the page before
this phase closed —

**Finding, corrected in the page, recorded for follow-up:** the page's first draft copied its
project-key resolution verbatim from `sapience-remember.sh`'s own jq
(`(if has("projects") then .projects elif (type == "array") then . else [] end) // [] |
map(select((.cid // .id // "") == $cid)) | .[0].key // empty`). Tested directly against the live
`GET /v1/people/projects` response (using a real project's id as the binding cid), this
resolves to empty — the endpoint's real shape is `{ok, candidates, shared, received, invites}`
(already documented in `per-repo-scoping.md`'s "Real Shape" section), and the key lives under
each row's *nested* `project.key`, never a top-level `key`. The corrected filter —
`((.shared // []) + (.received // [])) | map(select(.accepted or .owner)) | map(select((.cid //
.id // "") == $cid)) | .[0].project.key // empty` — resolved correctly in the same test. The page
now uses the corrected filter. **`sapience-remember.sh` itself still carries the broken filter
and is outside this task's `Files to modify`** — every real project-tagged write through it
today silently degrades to untagged-by-project (with its own stderr warning), never reaching the
documented tagged behavior. Recorded via `issue-record.sh` (class `tooling bug or gap`); a
follow-up task to fix `sapience-remember.sh` itself is a decision for the user, not made here.

## What Was Not Exercised, and Why

**The real write-and-verify round trip (section 5, steps a-d) was not executed against any real
Sapience project**, and this is the one half of the documented path this run leaves unverified
end-to-end. Reason: `GET /v1/people/projects` against the real account shows no existing,
genuinely disposable sandbox project. Every accepted/owned row is a real, multi-person
collaboration — the three "shared" (owner: true) rows are the account's own Sapience Papers,
and the "received" rows include "Launch test" (ten real members: Oliver Zahn, Pranav Shinde,
Adam Tucker, Bhanneke, Andrew Jaffe, James Evans, Josh Patterson, plus two "Join Test" scratch
accounts, beyond the account owner), "Team core", "Lean agents", and others — none of them a
project scoped to this one verification. Writing a permanent, unreviewable test note
(`sapience-remember.sh`'s own header: "THERE IS NO DELETE API ... every write ... is therefore
PERMANENT") tagged to any of these would make a test artifact visible to real people who did not
ask for it. Creating a brand-new throwaway project instead is not a safe alternative either:
`sapience-project-bind.sh`'s own header states plainly that project creation "is the ONE
outward-facing mutation that notifies a collaborator immediately" and "MUST happen interactively,
with the user confirming the project NAME, never autonomously" — and its `--to`/auto-detected
single-connection logic means even a brand-new project always notifies some real person. Neither
option is something this implementation agent may decide unilaterally; see this dispatch's
`user_decision` for the choice put to the user.

Per the task's own "done when" bar and Decision 6's own framing, this run therefore exercises
**every mechanical step except the live write and its downstream observables**: MCP registration
(both forms), the hooks (all five), and the write recipe's request-construction logic
(project-key resolution, confirmed correct against live data without actually posting). The two
things Decision 6 already named as unexercised by the fresh-$HOME/existing-account route — a
genuinely non-creator member's own suggestion-view path, and the invite-acceptance step — remain
unexercised for the same reason named there (no second identity). The live write itself is a
*third*, newly-surfaced gap this run found: not an identity gap, but the absence of any existing
project safe to write a disposable test note into.
