#!/usr/bin/env python3
"""Counts quoted in ../audit-2026-12-21.md, read from one Git revision (default: the audited `main`), not the working
copy. Read-only. Run from the repository root: python3 <this file> [revision]
Prints file names and counts only, never a matched personal value. Links are checked to the file, not the heading."""
import os, re, subprocess, sys, urllib.parse
from collections import Counter
REV = sys.argv[1] if len(sys.argv) > 1 else "17f0755a"
git = lambda *a, **k: subprocess.run(["git", *a], capture_output=True, check=True, **k).stdout
size, mode, blob = {}, {}, {}
for row in git("ls-tree", "-r", "-l", "-z", REV).decode().split("\0"):
    if not row: continue
    meta, f = row.split("\t", 1); m, _, oid, n = meta.split(); mode[f], blob[f], size[f] = m, oid, int(n)
files = sorted(size)
dirs = {"/".join(f.split("/")[:i]) for f in files for i in range(1, f.count("/") + 1)} | {"."}
want = [f for f in files if mode[f] != "120000" and not f.endswith((".png", ".jpg", ".jpeg", ".store"))]
raw, text, pos = git("cat-file", "--batch", input="\n".join(blob[f] for f in want).encode()), {}, 0
for f in want:
    end = raw.index(b"\n", pos); n = int(raw[pos:end].split()[2]); b = raw[end + 1:end + 1 + n]; pos = end + n + 2
    if b"\0" not in b[:8000]: text[f] = b.decode("utf-8", "replace")
base = os.path.basename
LINK = re.compile(r"\]\((?:<([^>\n]+)>|(/Users/[^)\n]+)|([^)\s]+))(?:\s+\"[^\"]*\")?\)")  # home paths contain a space
def links(f):
    t = re.sub(r"`[^`\n]*`", "", re.sub(r"```.*?```", "", text[f], flags=re.S))
    for m in LINK.finditer(t):
        u = urllib.parse.unquote(m[1] or m[2] or m[3])
        if not re.match(r"[a-z][a-z0-9+.-]*:|#", u) and "<" not in u: yield u.split("#")[0]
join = lambda f, u: os.path.normpath(os.path.join(os.path.dirname(f), u))
docs = [f for f in text if f.endswith(".md")]
print("Revision", REV)

dead, absolute = Counter(), Counter()
for f in docs:
    for u in links(f):
        if u.startswith("/"): absolute["/".join(f.split("/")[:2])] += 1
        elif join(f, u) not in size and join(f, u) not in dirs: dead["docs/archive" if f.startswith("docs/archive/") else f] += 1
print("1. dead relative links:", dict(dead)); print("   absolute-path links:", sum(absolute.values()), dict(absolute))

team = re.search(r'APPLE_TEAM_ID"\s*:\s*"(\w+)"', text["server/wrangler.jsonc"])[1]  # public configuration; not repeated here
KIND = {"device hardware ID": r"\b0000[0-9A-Fa-f]{4}-[0-9A-Fa-f]{16}\b", "home folder path": r"/Users/[a-z0-9]+/", "team ID": team}
for k, p in KIND.items(): print(f"2. {k}: {sum(bool(re.search(p, t)) for t in text.values())} files")

md = [f for f in docs if f.startswith("work-record/")]
prompts = {f for f in md if re.search(r"(review|crosscheck)[^/]*prompt|prompt[^/]*(review|crosscheck)", base(f))}
reports = {f for f in md if re.search(r"review|crosscheck", base(f)) and "/issues/" not in f} - prompts
mb = lambda fs: round(sum(size[f] for f in fs) / 1e6, 2)
print(f"3. reports {len(reports)} ({mb(reports)} MB), prompts {len(prompts)} ({mb(prompts)} MB)")
move = {f for f in reports | prompts if not f.startswith("work-record/release/")}
hit, moved = Counter(), Counter()
for f in docs:
    for u in links(f):
        if not u or u.startswith("/"): continue
        p = join(f, u); hit["report" if p in reports else "prompt" if p in prompts else "-"] += 1
        a, b = f in move, p in move
        if a or b: moved["between moved files" if a and b else "into them" if b else "out of them"] += 1
print("   links to them:", hit["report"], "+", hit["prompt"], "| moving all but release/:", len(move), "files,", dict(moved))
code = [(f, l) for f, t in text.items() if f.endswith((".swift", ".ts", ".sh", ".py", ".mjs", ".yml")) and not f.startswith("work-record") for l in t.split("\n") if "codex-review" in l]
print(f"   code lines containing 'codex-review': {len(code)} in {len({f for f, _ in code})} files")
print("   same report name in several folders:", Counter(base(f) for f in reports).most_common(3))

tick = [f for f in md if "/issues" in f]; word, boxes = Counter(), []
for f in tick:
    m = re.search(r"^\W*Status\W*\s*([A-Za-z-]+)", text[f], re.M | re.I); w = m[1].lower() if m else "none"; word[w] += 1
    n = len(re.findall(r"^\s*- \[ \]", text[f], re.M))
    if n and w in ("resolved", "done"): boxes.append(n)
print(f"4. {len(tick)} files under issues*/; resolved + done {word['resolved'] + word['done']}; unticked boxes in those: {sum(boxes)} in {len(boxes)} files")

top = Counter()
for f in files:
    if f.startswith("work-record/"): top[f.split("/")[1]] += size[f]
ref = [f for f in files if f.startswith("work-record/redesign-floodlight/reference/") and f.endswith(".png")]
print("5. work-record", round(sum(top.values()) / 1e6), "MB:", [(k, round(v / 1e6)) for k, v in top.most_common(3)], f"| reference/ PNG: {len(ref)}, {mb(ref)} MB")
