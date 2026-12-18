# delivery-cause.jq - single executable definition of the delivery cause taxonomy: the six
# causes and their falsifiable statements, the named residues, the emitter-signature table, the
# delivery-surface token pattern, the ordered rule table, and the two functions that read an
# issue-ledger entry through them (`provenance`, `classify`).
#
# Load contract: `jq -L <dir containing this file> 'import "delivery-cause" as dc; ...'`. This
# module imports "class-fold" from the same directory, so one `-L` serves both. Minimum jq
# version: 1.5 (module `import`/`-L` support, Oniguruma `test`); developed and tested against
# jq 1.8.2.
#
# Everything a reader could want to argue with is DATA here, not control flow: a cause is a row
# of `causes`, a residue is a row of `residues`, a rule is a named row of `rules`, an emitter is
# a row of `emitter_signatures`. Changing what the report says about an entry is a one-row,
# evidenced edit to one of those tables -- and the report prints the name of the rule that
# matched each entry, so any assignment can be traced back to the row that made it.
#
# HARD CONSTRAINT (the same one class-fold.jq states): every function in this module is a
# read-time transformation only. None of them ever rewrites a stored `class`, `resolution` or
# any other value in any issues.jsonl or central-errors.jsonl line -- a stored entry is
# byte-identical before and after a caller uses this module.
#
# WHAT A RULE IS, AND WHAT IT IS NOT: the normalised class alone does not identify a delivery
# cause -- entries naming a delivery surface are spread over hundreds of normalised classes, and
# the seed classes each straddle causes. A rule therefore keys on the normalised class, an
# optional case-insensitive text discriminator over `what_happened`, or both. A text
# discriminator is a heuristic over free prose: it can misassign. That is why the residue
# `delivery-unassigned` exists and is counted, and why no rule is ever loosened to empty it.

import "class-fold" as cf;

# canon: the normalised class of a raw `class` string -- class-fold.jq's own mechanical fold,
# then class-fold.jq's own curated alias table. Both halves are read from that module, which
# stays the single home of the fold and of the table; only their two-step composition is
# restated here. It is restated, instead of calling `cf::canon_class`, because jq 1.8.2 aborts
# at compile time (`expand_call_arglist: Unknown function type`) when a module calls an
# arity-overloaded function of a module it imports, and `canon_class` is defined at arity 0
# and arity 1. A top-level program calling `cf::canon_class` is unaffected. If class-fold.jq's
# resolution order ever changes, this one line changes with it.
def canon: cf::fold_class as $f | (cf::class_aliases[$f] // $f);

# statement_reading: how every `statement` below is to be read.
def statement_reading:
  "Each cause is defined by a statement that is true of a delivery step when the cause is absent. The cause is present for a step exactly when its statement is false for that step.";

# causes: the closed taxonomy, in the fixed order every rendering uses.
def causes:
  [
    {
      id: "declaration-drift",
      name: "declaration-vs-difference drift",
      statement: "Every path in the difference is matched by the declaration as authored, and every declared entry matches something in the difference."
    },
    {
      id: "authority-mismatch",
      name: "authority mismatch",
      statement: "The verdict acted on was read from the forge at the time of the act, not taken from a local result standing in for it."
    },
    {
      id: "immutability-deadlock",
      name: "immutability deadlock",
      statement: "A pushed or open slice can be repaired without a human closing its request."
    },
    {
      id: "gate-ordering",
      name: "gate ordering",
      statement: "No refusal is reached before the check whose result would have made that refusal moot."
    },
    {
      id: "territory-contention",
      name: "territory contention",
      statement: "Each path is written by at most one run at a time."
    },
    {
      id: "transport",
      name: "transport",
      statement: "The remote a delivery step needed was reachable and answered."
    }
  ];

# residues: named, counted places an entry lands when no cause claims it. A residue is not a
# cause and is never disposed; it is reported so that its size stays visible.
def residues:
  [
    {
      id: "repository-configuration-skip",
      name: "repository-configuration skip",
      description: "The per-cycle commit skipped a wholly or partly gitignored specs tree. Written mechanically on every such cycle; a property of the repository, not a delivery clash."
    },
    {
      id: "backing-service-transport",
      name: "backing-service transport",
      description: "An external service other than the delivery remote (a vault, an MCP server, a build host) was unreachable. Transport, but not delivery transport."
    },
    {
      id: "delivery-unassigned",
      name: "delivery surface named, cause unassigned",
      description: "The entry names a delivery surface and no cause rule matched it. The honest size of what the rule table does not yet explain."
    },
    {
      id: "no-class",
      name: "no class",
      description: "The entry carries no class at all (an event-origin blocker row), so no class-keyed rule can read it."
    }
  ];

# not_delivery_shaped_id: the total-only bucket for an entry that names no delivery surface and
# matches no class-keyed rule. Counted, never itemised.
def not_delivery_shaped_id: "not-delivery-shaped";

# thin_evidence_floor: a cause evidenced by fewer rows than this is rendered with the
# thin-evidence note below, never as a clean small number.
def thin_evidence_floor: 10;

def thin_evidence_note:
  "Thin evidence: the delivery tools that hit this cause do not write to the issue ledger, so a row appears only when a dispatched agent happened to narrate the clash. A small count here is an absence of recording, not an absence of the cause.";

# emitter_signatures: scripts that write issue rows mechanically. No stored field marks such a
# row, so it is recognised by its normalised class plus a case-sensitive prefix of
# `what_happened`. For a row matching one of these, `resolution` is whatever the script always
# writes (a constant, or null because the script never sets it) -- it carries no judgement about
# whether the friction was addressed.
def emitter_signatures:
  [
    {class: "scope excursion", prefix: "^git-commit-(scoped|phase)\\.sh dropped ", emitter: "git-commit-scoped.sh / git-commit-phase.sh"},
    {class: "source store excursion", prefix: "^(git-commit-phase\\.sh dropped |commit-source-store-path\\.sh (committed|did NOT commit) )", emitter: "git-commit-phase.sh"},
    {class: "stale plan", prefix: "^git-commit-phase\\.sh detected ", emitter: "git-commit-phase.sh"},
    {class: "derived surface staleness", prefix: "^derived_probe_run_all reported ", emitter: "git-commit-phase.sh"},
    {class: "repository configuration", prefix: "^git-commit-(scoped|phase)\\.sh exited [0-9]+ for task ", emitter: "orchestrate-cycle-postflight.sh"},
    {class: "infrastructure/transport unavailable", prefix: "^(sapience-(remember|retrieve)\\.sh[ :]|Task [0-9]+: linked-repo project-key |ACCEPTANCE REPLAY: )", emitter: "postflight-sapience-notes.sh / orchestrate-build-dispatch.sh"},
    {class: "roadmap regenerate blocked, no approval surface", prefix: "^specs/ROADMAP\\.md classifies ", emitter: "orchestrate-conclusion-roadmap.sh"},
    {class: "knowledge capture gap", prefix: "^(issue-record\\.sh refused this invocation|sapience_notes entry [0-9]+/[0-9]+ of task |Task [0-9]+ completed with no sapience_notes )", emitter: "issue-record.sh / postflight-sapience-notes.sh"}
  ];

# delivery_surface_pattern: the closed token list that makes an entry delivery-shaped by its
# text. Applied case-insensitively to `what_happened`.
def delivery_surface_pattern:
  "slice-series|slice\\.md|/slice\\b|\\bslice (plan|series|declaration|paths?|ref|base|id|k[0-9])"
  + "|\\bslices?\\b.{0,40}\\b(cut|push|request|declar|series)"
  + "|/please|please-grant|push[- ]grant|guard-git-push|git-push-granted|\\bgit push"
  + "|\\bpush(ed)? (to|was|is|refus|block)|slice-ci-tracker|slice-greenness|pull request"
  + "|\\bPR ?#?[0-9]+|\\brequest #[0-9]+|\\bgh (pr|run|api)\\b|\\bforge\\b|worktree|file_scope"
  + "|index\\.lock|git-commit-(scoped|phase)|pathspec";

# rules: the ordered rule table. First match wins. Row fields:
#   name     Stable rule name, printed beside every entry the rule assigned.
#   kind     "cause" or "residue" -- which table `id` refers to.
#   id       The cause or residue the rule assigns.
#   classes        null, or the normalised (folded, alias-resolved) classes the rule is
#                  restricted to.
#   class_pattern  absent, or a regex over the normalised class. A rule restricted by class is
#                  satisfied by membership in `classes` OR by `class_pattern`; it exists because
#                  one story is recorded under a long tail of spellings no list keeps up with.
#   pattern        null, or a case-insensitive regex the entry's `what_happened` must match.
#   surface        true when the entry must also carry a delivery-surface token. EVERY rule
#                  with neither `classes` nor `class_pattern` carries `surface: true`: free
#                  prose alone never admits an entry to a cause.
# Order is part of the data. The two emitter rows come first: a row a script wrote about a
# gitignored specs tree or an unreachable vault quotes arbitrary prose (a note's subject line,
# a path) and must not be admitted to a cause by a word inside that quotation. Then the narrow,
# named-refusal rules, then the class-wide rules, then the residues.
def rules:
  [
    {
      name: "repository-configuration-skip-emitter", kind: "residue", id: "repository-configuration-skip",
      classes: ["repository configuration"],
      pattern: "^git-commit-(scoped|phase)\\.sh exited [0-9]+ for task ",
      surface: false
    },
    {
      name: "backing-service-transport-emitter", kind: "residue", id: "backing-service-transport",
      classes: ["infrastructure/transport unavailable"],
      pattern: "^(sapience-(remember|retrieve)\\.sh[ :]|Task [0-9]+: linked-repo project-key |ACCEPTANCE REPLAY: )",
      surface: false
    },
    {
      name: "immutability-named-refusal", kind: "cause", id: "immutability-deadlock",
      classes: null,
      pattern: "locked_slice_paths|abandon_open_request|\\bexit (29|33)\\b|clos(e|ed|ing) (the |a )?(pull request|request|PR)\\b.{0,60}(by hand|re-?cut|abandon)|re-?cut (the )?(whole )?series|frozen (paths|declaration)",
      surface: true
    },
    {
      name: "authority-local-vs-forge", kind: "cause", id: "authority-mismatch",
      classes: null,
      pattern: "green (locally|on the work ref).{0,80}(red|fail)|(red|fail\\w*) on (the )?(request|PR|forge|CI)\\b|local(ly)? (green|pass\\w*|verdict).{0,80}(\\bCI\\b|forge|request)|\\bCI\\b.{0,60}(red|fail\\w*|conclusion).{0,80}local|head(RefOid)? moved|gh pr view.{0,60}(reports|shows|MERGED|CLOSED)|externally advanced|already merged|state MERGED|stale (remote|origin|tracking)|target_not_ancestor",
      surface: true
    },
    {
      name: "declaration-scope-excursion-class", kind: "cause", id: "declaration-drift",
      classes: ["scope excursion"],
      pattern: null,
      surface: false
    },
    {
      name: "declaration-named-refusal-or-scope-text", kind: "cause", id: "declaration-drift",
      classes: null,
      pattern: "path_unassigned|glob_empty|unclaimed_deletion|path_in_two_slices|UNASSIGN|assigned to no slice|declared (slice )?paths?.{0,60}(omit|missing|incomplete|stale|no longer)|file_scope.{0,80}(omit|missing|incomplete|stale|does not (name|include|cover|contain)|outside|not (in|contained))|outside (its|the task's|the) (own )?(declared )?file_scope|not contained in task",
      surface: true
    },
    {
      name: "gate-ordering-refusal-before-detection", kind: "cause", id: "gate-ordering",
      classes: null,
      pattern: "refus\\w*.{0,80}(before|ahead of|prior to).{0,80}(detect|check|probe)|maturity (gate|verdict)|admission (verdict|refus\\w*).{0,120}(slice|milestone)|gate order|ordered (before|ahead)|reached before",
      surface: true
    },
    {
      name: "territory-class", kind: "cause", id: "territory-contention",
      classes: ["cross task ownership/territory", "cross task overlap", "gate lock contention"],
      class_pattern: "territor|\\bconcurren|\\bsibling|lock contention|shared (working )?tree|foreign (work|state|commit|edit|uncommitted|modification|hunk)",
      pattern: null,
      surface: false
    },
    {
      name: "territory-text", kind: "cause", id: "territory-contention",
      classes: null,
      pattern: "sibling (task|dispatch|session|agent)|foreign (uncommitted|commit|hunk|modification|edit)|another (writer|session|agent)'?s? (uncommitted|edit|commit|write)|concurrent (session|dispatch|writer|agent|run)|index\\.lock|lock contention|two (runs|sessions|dispatches|tasks) (claim|edit|touch|writ)",
      surface: true
    },
    {
      name: "transport-class-delivery-remote", kind: "cause", id: "transport",
      classes: ["infrastructure/transport unavailable"],
      pattern: "git (push|fetch|pull|clone|ls-remote)|\\bgh (pr|run|api|auth|repo)\\b|github\\.com|\\bforge\\b|remote (unreachable|hung|refused)|\\bssh\\b",
      surface: false
    },
    {
      name: "transport-text-delivery-remote", kind: "cause", id: "transport",
      classes: null,
      pattern: "(git (push|fetch|pull)|gh (pr|run|api)).{0,80}(timed? ?out|unreachable|connection|503|502|rate limit|could not resolve)",
      surface: true
    },
    {
      name: "backing-service-transport-class", kind: "residue", id: "backing-service-transport",
      classes: ["infrastructure/transport unavailable"],
      pattern: null,
      surface: false
    },
    {
      name: "surface-named-no-cause", kind: "residue", id: "delivery-unassigned",
      classes: null,
      pattern: null,
      surface: true
    }
  ];

# is_emitter_row: true when the entry matches a row of emitter_signatures.
def is_emitter_row:
  . as $e
  | (($e.class // null) | if type == "string" then canon else null end) as $c
  | (($e.what_happened // "") | tostring) as $w
  | if $c == null then false
    else any(emitter_signatures[]; .class == $c and (. as $s | $w | test($s.prefix)))
    end;

# provenance: what an entry's `resolution` field rests on. Input: one issue-ledger entry (the
# issues.jsonl line shape). Output, exactly one of:
#   "emitter-constant"  The row was written by a script (emitter_signatures). Its resolution is
#                       a constant the script always writes, or null because the script never
#                       sets one. Either way it records nothing about what was done.
#   "recorded"          An agent wrote the row and set a resolution.
#   "silent"            An agent wrote the row and set no resolution. Silence means unknown; it
#                       never means resolved.
def provenance:
  if is_emitter_row then "emitter-constant"
  elif ((.resolution // null) | (type == "string" and length > 0)) then "recorded"
  else "silent"
  end;

# provenance_labels: the words every rendering uses for the three provenance states.
def provenance_labels:
  {
    "recorded": "recorded by an agent",
    "emitter-constant": "constant written by the emitter",
    "silent": "silent"
  };

# classify: assign one entry to exactly one cause, one residue, or the not-delivery-shaped
# total. Input: one issue-ledger entry. Output: {kind, id, rule} where kind is "cause",
# "residue" or "none"; `rule` names the rules row that matched, or is a fixed word for the two
# assignments no rules row makes ("no-class-field", "no-rule-no-surface").
def classify:
  . as $e
  | (($e.class // null) | if type == "string" and length > 0 then canon else null end) as $c
  | (($e.what_happened // "") | tostring) as $w
  | if $c == null then {kind: "residue", id: "no-class", rule: "no-class-field"}
    else
      ($w | test(delivery_surface_pattern; "i")) as $surf
      | (
          first(
            rules[]
            | . as $r
            | select(
                (($r.classes == null) and (($r.class_pattern // null) == null))
                or (($r.classes // []) | index($c)) != null
                or ((($r.class_pattern // null) != null) and ($c | test($r.class_pattern)))
              )
            | select(($r.surface | not) or $surf)
            | select(($r.pattern == null) or ($w | test($r.pattern; "i")))
            | {kind: $r.kind, id: $r.id, rule: $r.name}
          )
        ) // {kind: "none", id: not_delivery_shaped_id, rule: "no-rule-no-surface"}
    end;
