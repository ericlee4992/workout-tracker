#!/usr/bin/env python3
"""Counts quoted in ../audit-2026-12-21.md. Read-only; run from the repository root: python3 <this file>.
Prints file names and counts only, never a matched personal value."""
import os, re, subprocess, urllib.parse
from collections import Counter
run = lambda *a: subprocess.run(a, capture_output=True, text=True).stdout
files = [f for f in run("git", "ls-files", "-z").split("\0") if f]
text = {}
for f in files:
    if os.path.islink(f) or not os.path.isfile(f): continue
    b = open(f, "rb").read()
    if b"\0" not in b[:8000]: text[f] = b.decode("utf-8", "replace")

# 1. Markdown links whose target file does not exist (fenced and inline code removed first).
LINK = re.compile(r"\]\((?:<([^>\n]+)>|(/Users/[^)\n]+)|([^)\s]+))(?:\s+\"[^\"]*\")?\)")  # the home paths contain a space
target = lambda m: urllib.parse.unquote(m[1] or m[2] or m[3])
dead, absolute = Counter(), Counter()
for f, t in text.items():
    if not f.endswith(".md"): continue
    t = re.sub(r"```.*?```", "", t, flags=re.S); t = re.sub(r"`[^`\n]*`", "", t)
    for m in LINK.finditer(t):
        u = target(m)
        if re.match(r"[a-z][a-z0-9+.-]*:", u) or u.startswith("#") or "<" in u: continue  # "<…>" is a template placeholder
        area = "docs/archive" if f.startswith("docs/archive") else "skills" if f.startswith((".agents", ".claude")) else f
        if u.startswith("/"): absolute[area] += 1; continue
        if not os.path.exists(os.path.join(os.path.dirname(f), u.split("#")[0])): dead[area] += 1
print("1. dead relative links:", dict(dead)); print("   absolute-path links:", sum(absolute.values()), "in", len(absolute), "files;", dict(Counter({}) + sum((Counter({k.split("/")[1]: v}) for k, v in absolute.items()), Counter())))

# 2. Exposure: files holding each kind of value.
KIND = {"device hardware ID": r"\b0000[0-9A-Fa-f]{4}-[0-9A-Fa-f]{16}\b", "home folder path": r"/Users/[a-z0-9]+/",
        "free team ID": r"X68M8SR6NA", "personal mailbox": r"[\w.+-]+@(?:gmail|icloud|me|naver|outlook)\.com"}
for k, p in KIND.items():
    hit = [f for f, t in text.items() if re.search(p, t)]
    print(f"2. {k}: {len(hit)} files"); 
    if k in ("device hardware ID", "personal mailbox"): print("     " + "\n     ".join(hit))

# 3. Review files under work-record/.
md = [f for f in files if f.startswith("work-record/") and f.endswith(".md")]
prompts = [f for f in md if re.search(r"(review|crosscheck)[^/]*prompt|prompt[^/]*(review|crosscheck)", os.path.basename(f))]
reports = [f for f in md if re.search(r"review|crosscheck", os.path.basename(f)) and f not in prompts and "/issues/" not in f]
size = lambda fs: round(sum(os.path.getsize(f) for f in fs) / 1e6, 1)
print(f"3. reports {len(reports)} ({size(reports)} MB), prompts {len(prompts)} ({size(prompts)} MB)")
rs, ps, src, to = set(reports), set(prompts), Counter(), Counter()
for f, t in text.items():
    if not f.endswith(".md"): continue
    for m in LINK.finditer(t):
        p = os.path.normpath(os.path.join(os.path.dirname(f), target(m).split("#")[0]))
        if p in rs: to["report"] += 1; src["ticket" if "/issues/" in f else "other"] += 1
        if p in ps: to["prompt"] += 1
print("   links to them:", dict(to), "reports linked from", dict(src))
code = [(f, l) for f, t in text.items() if f.endswith((".swift", ".ts", ".sh", ".py", ".mjs", ".yml")) and not f.startswith("work-record") for l in t.split("\n") if "codex-review" in l]
print(f"   code lines citing codex-review: {len(code)} in {len({f for f, _ in code})} files; naming a prompt: {sum('-prompt' in l for _, l in code)}")
same = Counter(os.path.basename(f) for f in reports); print("   same report name in several folders:", [(n, c) for n, c in same.most_common(6)])

# 4. Tickets: status word, unticked boxes.
tick = [f for f in md if "/issues" in f]; word, boxes = Counter(), []
for f in tick:
    m = re.search(r"^\W*Status\W*\s*([A-Za-z-]+)", text[f], re.M | re.I); w = m[1].lower() if m else "none"; word[w] += 1
    n = len(re.findall(r"^\s*- \[ \]", text[f], re.M))
    if n and w in ("resolved", "done"): boxes.append((n, f))
print(f"4. {len(tick)} files under issues*/; first status word:", dict(word.most_common())); print(f"   unticked boxes in resolved/done tickets: {sum(n for n, _ in boxes)} in {len(boxes)} files")

# 5. Vendored skills.
A = ".agents/skills"; own = [d for d in sorted(os.listdir(A)) if not os.path.islink(f"{A}/{d}") and os.path.isdir(f"{A}/{d}")]
auto = [d for d in own if "disable-model-invocation: true" not in open(f"{A}/{d}/SKILL.md").read()]
print(f"5. {len(own)} real folders in {A}, {len(os.listdir(A)) - len(own)} links; agent may start by itself: {auto}")
# 6. Sizes.
sz = Counter()
for f in files:
    if f.startswith("work-record/") and os.path.isfile(f): sz[f.split("/")[1]] += os.path.getsize(f)
print("6. work-record", round(sum(sz.values()) / 1e6), "MB:", [(k, round(v / 1e6)) for k, v in sz.most_common(5)])
