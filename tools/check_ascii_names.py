#!/usr/bin/env python3
"""WoW runs strict Lua 5.1: names (variables, table keys like foo = 1) must be plain ASCII.
LuaJIT accepts accented names, so the simulator can't catch this. This scans every addon's
Lua code (outside strings and comments) for non-ASCII characters.
  python3 tools/check_ascii_names.py"""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
bad = 0
for f in sorted(ROOT.glob("Twiz*/*.lua")):
    src = f.read_bytes().decode("utf-8")
    i, n, line, code = 0, len(src), 1, []
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            end = src.find("]" + m.group(1) + "]", i) + len(m.group(1)) + 2 if m else src.find("\n", i)
            if end < 2: end = n
            line += src[i:end].count("\n"); i = end; continue
        m = re.match(r"\[(=*)\[", src[i:])
        if m:
            end = src.find("]" + m.group(1) + "]", i) + len(m.group(1)) + 2
            line += src[i:end].count("\n"); i = end; continue
        if c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                j += 2 if src[j] == "\\" else 1
            line += src[i:j].count("\n"); i = j + 1; continue
        if ord(c) > 127:
            print(f"{f.relative_to(ROOT)}:{line}: non-ASCII name/code: {src[max(0,i-20):i+10]!r}"); bad += 1
            while i < n and ord(src[i]) > 127: i += 1
            continue
        if c == "\n": line += 1
        i += 1
print("ok - all names are ASCII" if not bad else f"{bad} problem(s)")
sys.exit(1 if bad else 0)
