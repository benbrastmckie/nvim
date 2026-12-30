#!/usr/bin/env bash
set -u
SCRATCH=/tmp/claude-1000/-home-benjamin--config-nvim/c667f107-0524-489d-bac7-e021df9c6135/scratchpad
EXT=/home/benjamin/.config/nvim/agent-system/extensions
CORE=$EXT/core/scripts
SS=$EXT/git/scripts/slice-series.sh
d="$(mktemp -d)/repo"; mkdir -p "$d"
git init -q -b basework "$d"
git -C "$d" config user.email t@e.com; git -C "$d" config user.name T
mkdir -p "$d/.claude/scripts/lib"
cp -r "$CORE/lib/." "$d/.claude/scripts/lib/" 2>/dev/null
cp "$CORE/deploy-root-guard.sh" "$d/.claude/scripts/deploy-root-guard.sh"
cp "$SS" "$d/.claude/scripts/slice-series.sh"
chmod +x "$d"/.claude/scripts/*.sh
echo base >"$d/README.md"; mkdir -p "$d/sliceA"; echo one >"$d/sliceA/f1.txt"
git -C "$d" add README.md sliceA >/dev/null 2>&1; git -C "$d" commit -q -m base
git -C "$d" branch featwork; git -C "$d" checkout -q featwork
mkdir -p "$d/sliceB"; echo one >"$d/sliceB/f1.txt"
git -C "$d" add sliceB >/dev/null 2>&1; git -C "$d" commit -q -m work
git -C "$d" checkout -q basework
mkdir -p "$d/specs/.orchestration/slices"
cat >"$d/specs/.orchestration/slices/s1.json" <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "basework", "commit": ""},
  "work_ref": {"name": "featwork", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "merged", "ref": "refs/heads/slice/s1/sliceA", "commit": "$(git -C "$d" rev-parse basework)", "base_commit": "$(git -C "$d" rev-parse basework)", "request_url": "https://example.invalid/pull/1"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": ["sliceA"], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
python3 "$SCRATCH/t940/patchB.py" "$d/.claude/scripts/slice-series.sh"
jq '.slices |= map(select(.id != "sliceA"))' "$d/specs/.orchestration/slices/s1.json" > "$d/c2.json"
echo "----- REMEDY B: check (merged slice dropped) -----"
( cd "$d" && REPO_ROOT="$d" bash .claude/scripts/slice-series.sh check c2.json 2>&1 ); echo "exit=$?"
echo "----- REMEDY B: build -----"
( cd "$d" && REPO_ROOT="$d" bash .claude/scripts/slice-series.sh build c2.json 2>&1 ); echo "exit=$?"
echo "----- REMEDY B: status -----"
( cd "$d" && REPO_ROOT="$d" bash .claude/scripts/slice-series.sh status c2.json 2>&1 ); echo "exit=$?"
echo "SANDBOX_B: $d"
