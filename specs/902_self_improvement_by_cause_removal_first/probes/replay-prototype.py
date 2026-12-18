#!/usr/bin/env python3
"""Replay prototype for the cause-first rules (research probe; read-only).

Usage:
  replay-prototype.py CPR_JSONL CAUSES_JSON [--threshold N] [--major costly|blocking] [--last K]

  CPR_JSONL    events-query.sh --event-type conclusion_proposal_recorded --format jsonl
  CAUSES_JSON  delivery-cause-report.sh --format json

Each recorded proposal is given a cause key:
  - the delivery cause or named residue that the reader assigned to the majority of its cited
    entries, when any cited entry reached one (evidence[].id join), else
  - the canonical class (the class-fold.jq fold and alias table, restated in fold()).
The history is then walked session by session, oldest first:
  - a proposal is GATED IN when severity_max is major, or when its cause has now been recorded
    in at least N distinct sessions (this one included);
  - the first gated-in proposal for a cause opens that cause's one standing record
    (a "new candidate"); every later gated-in proposal for it, in the same or a later session,
    ATTACHES to that record as evidence;
  - everything else is RECORDED ONLY.
A delivery cause whose dispositions entry already names a non-terminal task starts with its
standing record open.
Writes nothing.
"""
import collections
import json
import re
import sys

ALIASES = {
    "verification/gate collision": "gate collision",
    "verification gate collision": "gate collision",
}
SEV = {"blocking": 3, "costly": 2, "minor": 1, "none": 0, None: 0, "": 0}


def fold(cls):
    f = re.sub(r"[-_\s]+", " ", (cls or "").lower()).strip()
    return ALIASES.get(f, f)


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    opts = dict(zip(argv[1:], argv[2:]))
    n = int(opts.get("--threshold", 3))
    major_floor = SEV[opts.get("--major", "costly")]
    last_k = int(opts.get("--last", 10))
    key_mode = opts.get("--key", "cause")  # "cause" or "class"

    report = json.load(open(args[1]))
    entry_bucket = {}
    open_at_start = set()
    for c in report["causes"]:
        for e in c["evidence"]:
            entry_bucket[e["id"]] = c["id"]
        for t in (c.get("disposition_detail") or {}).get("tasks") or []:
            if t.get("resolved") and t.get("status") not in ("completed", "abandoned", "expanded"):
                open_at_start.add(c["id"])
    for r in report["residues"]:
        if r["id"] in ("delivery-unassigned", "no-class"):
            continue
        for e in r["evidence"]:
            entry_bucket[e["id"]] = r["id"]

    events = [json.loads(l) for l in open(args[0]) if l.strip()]
    events.sort(key=lambda e: e["timestamp"])
    sessions = collections.OrderedDict()
    for e in events:
        sessions.setdefault(e["session_id"], []).append(e)

    def cause_of(e):
        d = e["detail"]
        if key_mode == "cause":
            hits = collections.Counter(
                entry_bucket[c["entry_id"]] for c in (d.get("citations") or [])
                if c.get("entry_id") in entry_bucket)
            if hits:
                return hits.most_common(1)[0][0]
        return fold(d.get("class"))

    seen_sessions = collections.defaultdict(set)
    standing = set(open_at_start) if key_mode == "cause" else set()
    rows = []
    for sid, evs in sessions.items():
        before = collections.Counter(e["detail"]["channel"] for e in evs)
        by_cause = collections.defaultdict(list)
        for e in evs:
            by_cause[cause_of(e)].append(e)
        new, attach, rec_only, attach_props, rec_props = [], [], [], 0, 0
        for cause, group in by_cause.items():
            seen_sessions[cause].add(sid)
            sev = max(SEV.get(g["detail"].get("severity_max"), 0) for g in group)
            gated = sev >= major_floor or len(seen_sessions[cause]) >= n
            if not gated:
                rec_only.append(cause)
                rec_props += len(group)
            elif cause in standing:
                attach.append(cause)
                attach_props += len(group)
            else:
                standing.add(cause)
                new.append(cause)
        rows.append({
            "session": sid, "first": evs[0]["timestamp"][:16],
            "before_b": before.get("b", 0), "before_c": before.get("c", 0),
            "before": len(evs), "causes": len(by_cause),
            "new": len(new), "attached_causes": len(attach), "attached_proposals": attach_props,
            "recorded_only_causes": len(rec_only), "recorded_only_proposals": rec_props,
            "new_names": sorted(new), "attach_names": sorted(attach),
        })

    out = {
        "threshold": n, "major": opts.get("--major", "costly"), "key": key_mode,
        "sessions_total": len(rows),
        "all": {k: sum(r[k] for r in rows) for k in
                ("before_b", "before_c", "before", "causes", "new", "attached_causes",
                 "recorded_only_causes")},
        "last": rows[-last_k:],
        "last_totals": {k: sum(r[k] for r in rows[-last_k:]) for k in
                        ("before_b", "before_c", "before", "causes", "new", "attached_causes",
                         "recorded_only_causes")},
        "citation_join": {
            "cited": sum(len(e["detail"].get("citations") or []) for e in events),
            "joined_to_cause_or_residue": sum(
                1 for e in events for c in (e["detail"].get("citations") or [])
                if c.get("entry_id") in entry_bucket),
        },
        "standing_at_end": len(standing),
    }
    json.dump(out, sys.stdout, indent=1)


if __name__ == "__main__":
    main(sys.argv)
