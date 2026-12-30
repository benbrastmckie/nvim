#!/usr/bin/env bash
set -u
EXT=/home/benjamin/.config/nvim/agent-system/extensions
CORE=$EXT/core/scripts
SS=$EXT/git/scripts/slice-series.sh
WORKDIR="$(mktemp -d)"
d="$WORKDIR/repo"
mkdir -p "$d"
git init -q -b basework "$d"
git -C "$d" config user.email t@e.com
git -C "$d" config user.name T
mkdir -p "$d/.claude/scripts/lib"
cp -r "$CORE/lib/." "$d/.claude/scripts/lib/" 2>/dev/null
cp "$CORE/deploy-root-guard.sh" "$d/.claude/scripts/deploy-root-guard.sh"
cp "$SS" "$d/.claude/scripts/slice-series.sh"
chmod +x "$d"/.claude/scripts/*.sh
# base commit == target: sliceA content ALREADY LANDED here (the merged slice)
echo base >"$d/README.md"
mkdir -p "$d/sliceA"
echo one >"$d/sliceA/f1.txt"
git -C "$d" add README.md sliceA >/dev/null 2>&1
git -C "$d" commit -q -m base
git -C "$d" branch featwork
git -C "$d" checkout -q featwork
mkdir -p "$d/sliceB"
echo one >"$d/sliceB/f1.txt"
git -C "$d" add sliceB >/dev/null 2>&1
git -C "$d" commit -q -m work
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
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "merged", "ref": "refs/heads/slice/s1/sliceA", "commit": "$(git -C "$d" rev-parse basework)", "request_url": "https://example.invalid/pull/1"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": ["sliceA"], "over_bar_reason": "", "state": "open", "ref": "refs/heads/slice/s1/sliceB", "request_url": "https://example.invalid/pull/2"}
  ]
}
EOF
run() {
  echo "----- $1 -----"
  ( cd "$d" && REPO_ROOT="$d" bash .claude/scripts/slice-series.sh check "$2" 2>&1 )
  echo "exit=$?"
}
# CONFIG 1: candidate = durable document (merged slice still declared)
run "CONFIG 1: merged slice kept" specs/.orchestration/slices/s1.json
# CONFIG 2: drop merged slice, keep sliceB depends_on sliceA
jq '.slices |= map(select(.id != "sliceA"))' "$d/specs/.orchestration/slices/s1.json" > "$d/c2.json"
run "CONFIG 2: merged slice dropped, depends_on kept" c2.json
# CONFIG 3: drop merged slice AND the dangling depends_on
jq '.slices |= map(select(.id != "sliceA") | if .id=="sliceB" then .depends_on=[] else . end)' "$d/specs/.orchestration/slices/s1.json" > "$d/c3.json"
run "CONFIG 3: merged slice dropped, depends_on edited" c3.json
echo "SANDBOX: $d"
