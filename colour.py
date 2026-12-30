"""The online check with colours: each game says which it uses, each guest steps his at the camp. colour.py game <net_game.gd> | gate <gate.mjs>"""
import sys
what, path = sys.argv[1:]
t = open(path, encoding="utf-8").read()
if what == "game":
    old = 'print("NET seat %d stage %s fighters %s" % [net.me, stage_id, ",".join(picks)])'
    new = 'print("NET seat %d stage %s fighters %s colours %s mine %d" % [net.me, stage_id, ",".join(picks), ",".join(Array(rules.alts).map(func(c: int) -> String: return str(c))), alt])'
else:
    old = '    await hold(g);\n    key(g, "keyDown", "Enter")'
    new = '    await hold(g); await sleep(300);\n    for (let c = 0; c < games.indexOf(g); c++) { key(g, "keyDown", "d"); await sleep(120); key(g, "keyUp", "d"); await sleep(120); }\n    key(g, "keyDown", "Enter")'
assert t.count(old) == 1, (what, t.count(old))
open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))
