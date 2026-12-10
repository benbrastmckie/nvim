# class-fold.jq - single executable definition of issue-log `class` normalization:
# the case/separator fold, the curated semantic alias table, canonical-class resolution, and
# the deterministic representative-spelling picker for a folded group.
#
# Load contract: `jq -L <dir containing this file> 'import "class-fold" as cf; ...'`
# (callers resolve <dir> as their own script directory's "lib" subdirectory, e.g.
# `-L "$SCRIPT_DIR/lib"`, following scripts/tier-selection.sh:44-56's resolution and
# probe-or-refuse-loudly convention). Minimum jq version: 1.5 (module `import`/`-L` support);
# this module is developed and tested against jq 1.8.2.
#
# This is the SINGLE jq-side home of: the mechanical case/separator fold (`fold_class`), the
# curated alias table (`class_aliases`), canonical-class resolution (`canon_class`, both the
# zero-argument form consulting this module's own table and the parameterized
# `canon_class($aliases)` form a caller can pass a different table to), and the
# most-frequent-raw-spelling picker used to choose one proposal's displayed `class` from a
# folded group's raw spellings (`most_frequent_raw`). Previously this logic existed inline, once,
# inside orchestrate-conclusion-aggregate.sh's jq filter; it now lives here so a future reader
# that also needs to group channel (b) evidence across invocations (see
# conclusion-promotion-candidates.sh) calls this one library instead of becoming a third
# independent copy.
#
# SHARED FRAGILITY: `fold_class` is the jq-side twin of issue-record.sh's bash
# `issue_fold_class()` helper. A change to either requires a matching change to the other --
# see issue-record.sh's own comment at its `issue_fold_class()` definition for the reciprocal
# pointer back to this module.
#
# HARD CONSTRAINT: every function in this module is a read-time transformation only. None of
# them ever rewrites a stored `class` value in any issues.jsonl line -- the stored value in any
# fixture or real issues.jsonl is byte-identical before and after a caller uses this module.

# fold_class: lowercase, collapse hyphen/underscore/whitespace runs to a single space, trim
# leading/trailing space. Grouping/comparison-time normalization only.
def fold_class: ascii_downcase | gsub("[-_\\s]+"; " ") | gsub("^ +| +$"; "");

# class_aliases: curated, hand-maintained semantic alias table. Shape:
# {"<folded-variant>": "<folded-canonical>"}, consulted by canon_class AFTER the mechanical
# fold above and BEFORE grouping. Both keys and values are FOLDED forms. Adding an entry here is
# a one-line, evidenced data edit per context/formats/issue-log.md's "Promoting a Class"
# subsection -- never an automatic semantic merge (e.g. collapsing every "scope" variant, or
# "design-gap" into "design-ambiguity"). The mechanical fold above already collapses
# "gate-collision" and "gate_collision" into "gate collision" with no alias entry needed -- the
# "/" separator is what fold_class does not touch, which is why the two entries below exist.
def class_aliases:
  {
    # Measured live against specs/events.jsonl's channel (b) conclusion_proposal_recorded
    # entries, post-mechanical-fold: "verification/gate collision" (6 occurrences, folding
    # together the raw "verification/gate collision" and "verification/gate-collision"
    # spellings) -- one family, aliased to the seed class "gate collision" (37 occurrences of
    # its own post-fold spellings).
    "verification/gate collision": "gate collision",
    # Measured live against the same store, post-mechanical-fold: "verification gate collision"
    # (3 occurrences) -- the same family, missing only the "/" separator.
    "verification gate collision": "gate collision"
  };

# canon_class($aliases): fold, then consult a CALLER-SUPPLIED alias table. This is the
# parameterized form orchestrate-conclusion-aggregate.sh uses today.
def canon_class($aliases): fold_class as $f | ($aliases[$f] // $f);

# canon_class: fold, then consult THIS MODULE's own class_aliases table. Zero-argument
# convenience form for a caller (e.g. conclusion-promotion-candidates.sh) that wants this
# module's curated table rather than supplying its own.
def canon_class: canon_class(class_aliases);

# most_frequent_raw($raws): deterministic representative selection for a folded group -- the
# most frequent raw spelling, tie-broken by the lexicographically smallest spelling (stable
# double sort_by).
def most_frequent_raw($raws): $raws | group_by(.) | map({v: .[0], c: length}) | sort_by(.v) | sort_by(-.c) | .[0].v;
