#!/usr/bin/env python3
"""local-solve-detect.py - Decide whether one tool call would start a solve on this machine.

Usage: local-solve-detect.py < PreToolUse-payload.json
Output: one line naming what would solve, or nothing. Exit status is always 0: the caller
(hooks/guard-local-solve.sh) blocks on output and never on a status, so a crash here fails open.

WHAT COUNTS AS A SOLVE. A Lean file holding a solver command of `lean_markers`, or a Lake target
or module matching `lake_targets`, or a command matching `command_patterns`. The first has a
built-in default (Veil's explicit-state checks, traces and per-action checks). The other two come
from the repository's own `solve-targets.json`, since only the repository knows which of its
targets solve:

    {"schema": 1,
     "lean_markers": ["^#model_check\\b"],
     "lake_targets": ["Controls*", "Pkg.Controls.*"],
     "command_patterns": ["scripts/cost-controls\\.sh\\b.*--baseline"]}

Each field is optional. `lean_markers` replaces the default, and a file whose solving is part of
the ordinary library build is left out of it deliberately: see
context/project/solver/domain/offload-authorization.md, "The Guard".

WHAT IS LET THROUGH. `lake build --no-build`, which only asks Lake what it holds; a command whose
program is not a build, an elaborator, a shell or a wrapper of one (so `grep`, `git`, `ssh` and
the offload transport itself); and a script under `scripts/` or `.claude/scripts/` of the
repository, which is judged by `command_patterns` alone and carries its own gate.

KNOWN LIMITS. The detector reads command text. A script that builds its file list at run time, or
a program that starts Lean by itself, is not seen.
"""
import fnmatch
import json
import os
import re
import shlex
import sys

DEFAULT_MARKERS = [
    r"^\s*#(model_check|temporal_check|check_action)\b",
    r"^\s*(un)?sat trace\b",
    r"^\s*#expect_\w+.*\bin\s+#(model_check|temporal_check|check_action)\b",
]
WRAPPERS = {"timeout", "nohup", "setsid", "nice", "ionice", "env", "systemd-run", "time", "stdbuf",
            "elan", "exec", "command"}
SHELLS = {"bash", "sh", "zsh"}
OPS = {";", "&&", "||", "|", "&", "|&", "(", ")", "{", "}", "\n", ";;"}
KEYWORDS = {"do", "then", "else", "elif", "if", "while", "until", "!"}
HEREDOC = re.compile(r"<<-?\s*(['\"]?)([A-Za-z_]\w*)\1")


def root_of(cwd):
    d = os.path.abspath(cwd or ".")
    while True:
        if any(os.path.exists(os.path.join(d, f)) for f in
               ("solve-targets.json", "lakefile.toml", "lakefile.lean", ".git")):
            return d
        up = os.path.dirname(d)
        if up == d:
            return os.path.abspath(cwd or ".")
        d = up


def config(root):
    try:
        with open(os.path.join(root, "solve-targets.json"), encoding="utf-8") as fh:
            c = json.load(fh)
    except (OSError, ValueError):
        c = {}
    return {
        "markers": [re.compile(m, re.M) for m in c.get("lean_markers", DEFAULT_MARKERS)],
        "targets": c.get("lake_targets", []),
        "patterns": [re.compile(p) for p in c.get("command_patterns", [])],
    }


def strip_heredocs(text):
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        out.append(lines[i])
        ends = [m.group(2) for m in HEREDOC.finditer(lines[i])]
        i += 1
        for end in ends:
            while i < len(lines) and lines[i].strip() != end:
                i += 1
            i += 1
    return "\n".join(out)


def simple_commands(text):
    """The simple commands of a shell text, each a list of words. Unparseable text gives none."""
    for line in strip_heredocs(text).replace("\\\n", " ").split("\n"):
        try:
            lex = shlex.shlex(line, posix=True, punctuation_chars=";&|()\n")
            lex.whitespace_split = True
            lex.commenters = "#"
            words = list(lex)
        except ValueError:
            continue
        cur = []
        for w in words:
            if w in OPS or (w and set(w) <= set(";&|()")):
                if cur:
                    yield cur
                cur = []
            elif w in KEYWORDS and not cur:
                continue
            else:
                cur.append(w)
        if cur:
            yield cur


def solving_file(path, cwd, cfg):
    p = path if os.path.isabs(path) else os.path.join(cwd, path)
    try:
        with open(p, encoding="utf-8", errors="replace") as fh:
            text = fh.read(4_000_000)
    except OSError:
        return False
    return any(m.search(text) for m in cfg["markers"])


def target_hit(args, cfg):
    for a in args:
        name = a.lstrip("+@").split("/")[-1].split(":")[0]
        if not a.startswith("-") and any(fnmatch.fnmatchcase(name, t) for t in cfg["targets"]):
            return name
    return None


def check_words(words, cwd, root, cfg, depth):
    i = 0
    while i < len(words):                       # step over assignments and wrappers
        base = os.path.basename(words[i])
        if re.match(r"^[A-Za-z_]\w*=", words[i]):
            i += 1
        elif base in WRAPPERS:
            i += 1
            while i < len(words) and os.path.basename(words[i]) not in (
                    WRAPPERS | SHELLS | {"lake", "lean", "lake-build-guard.sh"}):
                i += 1
        else:
            break
    if i >= len(words):
        return None
    prog, rest = os.path.basename(words[i]), words[i + 1:]
    leans = [w for w in rest if w.endswith(".lean")]

    if prog == "lean" or (prog == "lake" and rest[:1] == ["lean"]):
        return next((f"lean {f}" for f in leans if solving_file(f, cwd, cfg)), None)
    if prog == "lake" and "env" in rest:
        return check_words(rest[rest.index("env") + 1:], cwd, root, cfg, depth)
    if (prog == "lake" or prog == "lake-build-guard.sh") and "build" in rest:
        if "--no-build" in rest:
            return None
        hit = target_hit(rest, cfg)
        return f"lake build {hit}" if hit else None
    if prog in SHELLS:
        if "-c" in rest and rest.index("-c") + 1 < len(rest):
            return check(rest[rest.index("-c") + 1], cwd, root, cfg, depth + 1)
        rest = [w for k, w in enumerate(rest) if not (w.startswith("-") and k == 0)]
        if not rest:
            return None
        return check_script(rest[0], rest[1:], cwd, root, cfg, depth)
    if "/" in words[i] and words[i].endswith(".sh"):
        return check_script(words[i], rest, cwd, root, cfg, depth)
    return None


def check_script(script, args, cwd, root, cfg, depth):
    if os.path.basename(script) == "lake-build-guard.sh":
        return check_words(["lake"] + args, cwd, root, cfg, depth)
    path = os.path.realpath(script if os.path.isabs(script) else os.path.join(cwd, script))
    for own in ("scripts", os.path.join(".claude", "scripts")):
        if path.startswith(os.path.realpath(os.path.join(root, own)) + os.sep):
            return None
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            text = fh.read(400_000)
    except OSError:
        return None
    if re.search(r"\blake\s+env\s+lean\b|(^|[;&|\s])lean\s+[\"']?\$", text, re.M):
        named = [a for a in args if a.endswith(".lean")] + re.findall(r"[\w./-]+\.lean", text)
        for f in named:
            if solving_file(f, cwd, cfg):
                return f"{script} running lean on {f}"
    return check(text, cwd, root, cfg, depth + 1)


def check(text, cwd, root, cfg, depth=0):
    if depth > 3:
        return None
    for words in simple_commands(text):
        if words[0] == "cd" and len(words) > 1:
            d = os.path.expanduser(words[1])
            d = d if os.path.isabs(d) else os.path.join(cwd, d)
            if os.path.isdir(d):
                cwd = d
                root = root_of(cwd)
                cfg = config(root)
            continue
        line = " ".join(words)
        if os.path.basename(words[0]) not in ("grep", "rg", "git", "cat", "sed", "echo", "printf"):
            for p in cfg["patterns"]:
                if p.search(line):
                    return line[:160]
        hit = check_words(words, cwd, root, cfg, depth)
        if hit:
            return hit
    return None


def main():
    payload = json.load(sys.stdin)
    tool, args = payload.get("tool_name", ""), payload.get("tool_input") or {}
    cwd = payload.get("cwd") or os.getcwd()
    root = root_of(cwd)
    cfg = config(root)
    hit = None
    if tool == "Bash":
        hit = check(args.get("command") or "", cwd, root, cfg)
    elif tool.startswith("mcp__lean-lsp__"):
        path = args.get("file_path")
        if path and solving_file(path, root, cfg):
            hit = f"{tool} on {path}"
        elif any(m.search(args.get("code") or "") for m in cfg["markers"]):
            hit = f"{tool} on a snippet with a solver command"
    if hit:
        print(hit)


try:
    main()
except Exception:  # fail open: a broken detector must not block every command
    pass
