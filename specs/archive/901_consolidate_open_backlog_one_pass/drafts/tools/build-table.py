#!/usr/bin/env python3
"""build-table.py -- regenerate the After block and the per-task rows of reports/01_verdict-table-as-executed.md
from live state. Everything above the '## After' heading is kept as written. Read-only on state."""
import json,statistics,re,datetime,sys
R="/home/benjamin/.config/nvim"; T=R+"/specs/901_consolidate_open_backlog_one_pass"
m=json.load(open(T+"/reports/01_consolidation-map.json"))
base=json.load(open(T+"/drafts/baseline.json"))
st=json.load(open(R+"/specs/state.json")); ar=json.load(open(R+"/specs/archive/state.json"))
live={p["project_number"]:p for p in st["active_projects"]}
arch={p["project_number"]:p for p in ar["completed_projects"]}
pre={p["project_number"]:p for p in json.load(open(T+"/drafts/pre-pass-survivors.json"))}
surv_of={n:g["survivor"] for g in m["groups"] for n in g["members"]}
groups={g["survivor"]:g for g in m["groups"]}
notes=json.load(open(T+"/drafts/tools/row-notes.json"))
op=[p for p in st["active_projects"] if p["status"]!="completed"]
lens=sorted(len(p["description"]) for p in op)
edges=[(p["project_number"],d) for p in op for d in (p.get("dependencies") or [])]
openids={p["project_number"] for p in op}
dangling=[e for e in edges if e[1] not in openids]
over=sorted(p["project_number"] for p in op if len(p["description"])>2500)
held=sorted(p["project_number"] for p in op if p["status"]=="hold")
pending=[n for n in surv_of if n in openids]+[t["task"] for t in m["abandon_on_premise"] if t["task"] in openids]
out=[]
out.append("## After\n")
out.append(f"Measured {datetime.datetime.now(datetime.UTC).strftime('%Y-%m-%dT%H:%M:%SZ')} on live `specs/state.json`, with the same query as the Before block.\n")
out.append("| Measure | Before | After |\n|---|---|---|")
out.append(f"| Open tasks | 92 | {len(op)} |")
out.append(f"| Of which meta | 81 | {sum(1 for p in op if p.get('task_type')=='meta')} |")
out.append(f"| Median description length | 4,394 | {statistics.median(lens):,.0f} |")
out.append(f"| Longest description | 20,415 | {max(lens):,} |")
out.append(f"| Descriptions over 2,500 characters | 84 | {len(over)} |")
out.append(f"| Total description text | 506,699 | {sum(lens):,} |")
out.append(f"| Dependency edges on open tasks | 136 | {len(edges)} |")
out.append(f"| Held | 7 | {len(held)}: {', '.join(map(str,held))} |\n")
out.append("Edges on open tasks: "+"; ".join(f"{a} to {b}" for a,b in sorted(edges))+".")
out.append("Edges to a task that is not open: "+("; ".join(f"{a} to {b}" for a,b in sorted(dangling)) if dangling else "none")+".\n")
if notes.get("_after_note"): out.append(notes["_after_note"]+"\n")
if pending:
    out.append(f"**Not yet archived ({len(pending)}): {', '.join(map(str,sorted(pending)))}.** "+notes["_pending"]+"\n")
out.append("### Records over 2,500 characters\n")
out.append("| Task | Length | Why |\n|---|---|---|")
for n in over:
    out.append(f"| {n} | {len(live[n]['description']):,} | {notes['over'].get(str(n),'Still to be archived; its original text is unchanged.' if n in pending else '')} |")
out.append("\n## Disposition of every task open at the start\n")
out.append("| Task | Status at start | Length before | Disposition, as executed | Length after | Ground |\n|---|---|---|---|---|---|")
blens=notes["before_len"]; bstat=notes["before_status"]
for n in base["ids"]:
    ground=m["grounds"].get(str(n),"")
    if n==901: disp="this task"; ground="This task."
    elif n in m["left_alone"]: disp="left alone"
    elif n in groups:
        g=groups[n]; parts=["held" if live[n]["status"]=="hold" else "kept"]
        if g["members"]:
            parts.append("absorbs "+", ".join(map(str,g["members"])))
        rv=(live[n].get("route_verdict") or {}).get("verdict")
        if g["route"]: parts.append("route "+g["route"])
        if g["edges"]: parts.append("edge to "+", ".join(map(str,g["edges"])))
        disp="; ".join(parts)
    elif n in surv_of:
        s=surv_of[n]
        disp=(f"merged into {s}" + (" (held)" if live[s]["status"]=="hold" else "")) if n in arch and n not in live else f"merge into {s} PENDING: still open"
    else:
        disp="abandoned" if n in arch and n not in live else "abandon PENDING: still open"
    extra=notes["rows"].get(str(n),"")
    after=f"{len(live[n]['description']):,}" if n in live else "archived"
    out.append(f"| {n} | {bstat[str(n)]} | {blens[str(n)]:,} | {disp} | {after} | {ground}{(' '+extra) if extra else ''} |")
out.append("\n"+notes["_tail"])
p=T+"/reports/01_verdict-table-as-executed.md"
s=open(p).read()
i=s.find("\n## After")
head=s if i<0 else s[:i+1]
open(p,"w").write(head.rstrip("\n")+"\n\n"+"\n".join(out)+"\n")
ids_in_table=[int(x) for x in re.findall(r'^\| (\d+) \| (?:hold|not_started|implementing|partial|planned|planning|researched|researching) ',open(p).read(),re.M)]
print("rows:",len(ids_in_table),"equals baseline set:",set(ids_in_table)==set(base["ids"]) and len(ids_in_table)==len(base["ids"]))
print("open",len(op),"median",statistics.median(lens),"over",len(over),"edges",len(edges),"dangling",dangling,"pending",sorted(pending))
