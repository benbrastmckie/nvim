#!/usr/bin/env python3
# cause-prototype.py - research-time prototype of a cause classifier over the central ledger.
# NOT the deliverable: it exists so the figures in reports/01_delivery-cause-ledger-research.md
# can be re-derived. The deliverable is a jq module plus a bash reader in the source store.
#
# Usage (from the repository root):
#   jq -L agent-system/extensions/core/scripts/lib -c 'import "class-fold" as cf;
#     select(.origin_store=="issues.jsonl") | {id:.central_id, t:.recorded_at,
#     repo:(.origin_repo|split("/")|last), c:(.entry.class|cf::canon_class), raw:.entry.class,
#     sev:.entry.severity, res:(.entry.resolution//"NULL"), w:.entry.what_happened,
#     tags:.entry.tags, phase:.entry.phase, td:.entry.task_dir}' specs/central-errors.jsonl > flat.jsonl
#   python3 cause-prototype.py flat.jsonl
import json,re,sys,collections,random
rows=[json.loads(l) for l in open(sys.argv[1])]
# --- emitter provenance: mechanical writers identified by (class, text signature)
MECH=[('scope excursion',r'^git-commit-(scoped|phase)\.sh dropped'),
      ('repository configuration',r'^git-commit-scoped\.sh exited'),
      ('infrastructure/transport unavailable',r'^(sapience-(remember|retrieve)\.sh|Task \d+: linked-repo project-key|ACCEPTANCE REPLAY)'),
      ('roadmap regenerate blocked, no approval surface',r'^specs/ROADMAP\.md classifies'),
      ('knowledge capture gap',r'.'),('source store excursion',r'^git-commit-phase'),('stale plan',r'^git-commit-phase'),
      ('derived surface staleness',r'^git-commit-phase')]
def mech(r):
    return any(r['c']==c and re.search(p,r['w']) for c,p in MECH)
# --- delivery surface tokens (closed list)
SURF=r'slice-series|slice\.md|/slice\b|\bslice (plan|series|declaration|paths?|ref|base|id|k\d)|\bslices?\b.{0,40}\b(cut|push|request|declar|series)|/please|please-grant|push[- ]grant|guard-git-push|git-push-granted|\bgit push|\bpush(ed)? (to|was|is|refus|block)|slice-ci-tracker|slice-greenness|pull request|\bPR ?#?\d+|\brequest #\d+|\bgh (pr|run|api)\b|\bforge\b|worktree|file_scope|index\.lock|git-commit-(scoped|phase)|pathspec'
# --- cause rules: first match wins, in this order. (id, class-set, text-regex) ; either may be None
RULES=[
 ('immutability deadlock', None, r'locked_slice_paths|abandon_open_request|\bexit (29|33)\b|clos(e|ed|ing) (the |a )?(pull request|request|PR)\b.{0,60}(by hand|re-?cut|abandon)|re-?cut (the )?(whole )?series|frozen (paths|declaration)'),
 ('authority mismatch', None, r'green (locally|on the work ref).{0,80}(red|fail)|(red|fail\w*) on (the )?(request|PR|forge|CI)|local(ly)? (green|pass\w*|verdict).{0,80}(CI|forge|request)|\bCI\b.{0,60}(red|fail\w*|conclusion).{0,80}local|head(RefOid)? moved|gh pr view.{0,60}(reports|shows|MERGED|CLOSED)|externally advanced|already merged|state MERGED|stale (remote|origin|tracking)|target_not_ancestor'),
 ('declaration-vs-difference drift', {'scope excursion','source store excursion'}, None),
 ('declaration-vs-difference drift', None, r'path_unassigned|glob_empty|unclaimed_deletion|path_in_two_slices|UNASSIGN|assigned to no slice|declared (slice )?paths?.{0,60}(omit|missing|incomplete|stale|no longer)|file_scope.{0,80}(omit|missing|incomplete|stale|does not (name|include|cover|contain)|outside|not (in|contained))|outside (its|the task\'s|the) (own )?(declared )?file_scope|not contained in task'),
 ('gate ordering', None, r'refus\w*.{0,80}(before|ahead of|prior to).{0,80}(detect|check|probe)|maturity (gate|verdict)|admission (verdict|refus\w*|gate).{0,120}(slice|milestone|batch)|gate order|ordered (before|ahead)|reached before'),
 ('territory contention', {'cross task ownership/territory','concurrency','concurrent sibling noise','cross task overlap','gate lock contention','concurrent session','concurrent writer'}, None),
 ('territory contention', None, r'sibling (task|dispatch|session|agent)|foreign (uncommitted|commit|hunk|modification|edit)|another (writer|session|agent)\'?s? (uncommitted|edit|commit|write)|concurrent (session|dispatch|writer|agent|run)|index\.lock|lock contention|two (runs|sessions|dispatches|tasks) (claim|edit|touch|writ)'),
 ('transport', {'infrastructure/transport unavailable'}, r'git (push|fetch|pull|clone|ls-remote)|\bgh \b|github|forge|remote (unreachable|hung|refused)|ssh|\bCI\b'),
 ('transport', None, r'(git (push|fetch|pull)|gh (pr|run|api)).{0,80}(timed? ?out|unreachable|connection|503|502|rate limit|could not resolve)'),
]
def classify(r):
    surf=bool(re.search(SURF,r['w'],re.I))
    for cid,cls,pat in RULES:
        okc = (cls is None) or (r['c'] in cls)
        okt = (pat is None) or bool(re.search(pat,r['w'],re.I))
        # text-only rules additionally require a delivery surface token; class rules do not
        if cls is None and not surf: continue
        if okc and okt: return cid
    if r['c']=='infrastructure/transport unavailable': return 'RESIDUE: transport, not delivery (vault or other backing service)'
    if surf: return 'RESIDUE: delivery surface named, no cause rule matched'
    return None
out=collections.defaultdict(list)
for r in rows:
    r['mech']=mech(r); k=classify(r); r['cause']=k
    if k: out[k].append(r)
print('ledger rows (issues.jsonl origin):',len(rows),' admitted:',sum(len(v) for v in out.values()))
for k,v in sorted(out.items(), key=lambda kv:-len(kv[1])):
    ev=sum((r['tags'].get('occurrence') or {}).get('count',1) if isinstance(r['tags'],dict) else 1 for r in v)
    inc=len({(r['repo'],r['td']) for r in v})
    res=collections.Counter(('mech:' if r['mech'] else 'agent:')+r['res'] for r in v)
    repos=collections.Counter(r['repo'] for r in v)
    mon=collections.Counter(r['t'][:7] for r in v)
    ncls=len({r['c'] for r in v})
    print(f"\n## {k}\n rows={len(v)} events={ev} incidents(repo,task)={inc} classes={ncls} window={min(r['t'] for r in v)[:10]}..{max(r['t'] for r in v)[:10]}\n months={dict(sorted(mon.items()))}\n repos={dict(repos.most_common())}\n resolution={dict(res.most_common())}")
