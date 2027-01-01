"""Where to click for each fighter on the fighter select (view/fighter_select.gd _slot), into the online test. grid.py <fighter_select.gd> <gate.mjs>"""
import json, re, sys
src = open(sys.argv[1], encoding="utf-8").read()
ids = re.findall(r'"(\w+)"', re.search(r"^const GRID: Array\[String\] = \[(.*?)\]", src, re.S | re.M)[1])
# shortcut: four faces over three on each banner; another layout stops here: then write its _slot below
assert len(ids) == 14 and re.search(r"^const COLS := 8\b", src, re.M) and re.search(r"^const LOW := 3\b", src, re.M), ("the fighter select changed", ids)
def at(n):
    low = n >= 8
    right = n >= (11 if low else 4)
    first = (11 if right else 8) if low else (4 if right else 0)
    return [47 + (n - first + (.5 if low else 0) + .5) * 83.125 + (4 * 83.125 + 202.5 if right else 0), 38 + 36.5 + 73 * low]
places = {f: at(i) for i, f in enumerate(ids)} | {"random": [480, 38 + 36.5 + 73]}
t, n = re.subn(r"^const GRID = \{.*\};", lambda _: "const GRID = " + json.dumps(places) + ";", open(sys.argv[2], encoding="utf-8").read(), flags=re.M)
t, m = re.subn(r"^const tile = .*$", "const tile = (f) => ({ x: GRID[f][0], y: GRID[f][1] });", t, flags=re.M)
assert n == m == 1, (n, m)
open(sys.argv[2], "w", encoding="utf-8").write(t)
