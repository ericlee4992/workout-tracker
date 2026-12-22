#!/usr/bin/env python3
"""For every resolved/done ticket: code names in backticks (CamelCase or camelCase(...)) that no longer occur in the
app, server, tests or scripts. A lead list, not findings: later work renames and removes things on purpose."""
import re, subprocess, sys
files = [f for f in subprocess.run(["git", "ls-files", "-z"], capture_output=True, text=True).stdout.split("\0") if f]
code = "\n".join(open(f, errors="replace").read() for f in files if f.endswith((".swift", ".ts", ".mjs", ".sh", ".py", ".plist", ".yml", ".json", ".pbxproj")) and not f.startswith(("work-record", "docs", ".agents")))
words = set(re.findall(r"\w+", code)); paths = {f.rsplit("/", 1)[-1] for f in files}
rows = []
for f in files:
    if "/issues/" not in f or not f.endswith(".md"): continue
    t = open(f).read(); m = re.search(r"^\W*Status\W*\s*([A-Za-z-]+)", t, re.M | re.I)
    if not m or m[1].lower() not in ("resolved", "done"): continue
    names = set()
    for b in re.findall(r"`([^`\n]+)`", t):
        for w in re.findall(r"\b[A-Z][a-z]+[A-Z]\w+\b|\b[a-z]+[A-Z]\w+(?=\()", b): names.add(w)
    gone = sorted(n for n in names if n not in words and n + ".swift" not in paths)
    if names: rows.append((len(gone), len(names), f, gone))
print("tickets", len(rows), "names", sum(r[1] for r in rows), "gone", sum(r[0] for r in rows))
for g, n, f, gone in sorted(rows, reverse=True)[: int(sys.argv[1]) if len(sys.argv) > 1 else 25]: print(f"{g}/{n} {f[12:]}: {' '.join(gone[:9])}")
