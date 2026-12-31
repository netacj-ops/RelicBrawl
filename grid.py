"""The fighters' places on the fighter select, from the commit's own GRID, into the online test's list. grid.py <fighter_select.gd> <gate.mjs>"""
import json, re, sys
ids = re.findall(r'"(\w+)"', re.search(r"^const GRID: Array\[String\] = \[(.*?)\]", open(sys.argv[1]).read(), re.S | re.M)[1])
t, n = re.subn(r"^const GRID = \{.*\};", "const GRID = " + json.dumps({f: i for i, f in enumerate(ids)}) + ";", open(sys.argv[2]).read(), flags=re.M)
assert n == 1 and len(ids) == 20, (n, ids)
open(sys.argv[2], "w").write(t)
