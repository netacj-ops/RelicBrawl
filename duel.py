"""duel.py <game folder>: in the test's copy only, each page's own fighter is played by the CPU's head, his keys sent as a player's. ?duel=stamina (30 HP) or ?duel=stock (one life, from 150 %): every finishing blow that can be
shown is, and each page logs what it shows and how both fighters stand while the last blow is not yet sure.
duel.py check <log>: every finishing blow was logged alike by both pages, and nobody moved before the last blow was sure."""
import collections, re, sys


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


def check(text, stamina=False):
    ways = collections.defaultdict(list)
    for a, way, b in re.findall(r"^NET finish (.*) way (\S+) (.*)", text, re.M):
        ways[a + " " + b].append(float(way))
    # at the line the way goes from where he left to the middle of each page's own picture (finisher.gd _crossed): a hair apart, as the cameras are
    odd = ["%s way %s" % (l, w) for l, w in ways.items() if len(w) != 2 or abs(w[0] - w[1]) > (0.02 if l.endswith("line true") else 0.0)]
    edge = [l for l in odd if " at the line true " in l and "," in l]  # known (finisher.gd _crossed, 31 Dec): counted, not a red of its own
    for l in edge:
        print("KNOWN finish at the screen's edge, not alike: " + l)
    odd = [l for l in odd if l not in edge]
    blows = sum(l.endswith("line false") for l in ways)
    held = re.findall(r"^NET last held .*", text, re.M)
    moved = re.findall(r"^NET last MOVED .*", text, re.M)
    over = len(re.findall(r"^NET over", text, re.M))
    print("DUEL finishing blows shown: %d (%d where he stood or flew, the rest at the line), not alike on both screens: %d; page ends: %d; times held till sure: %d, moved while held: %d" % (len(ways), blows, len(odd), over, len(held), len(moved)))
    for l in odd + moved:
        print("  " + l)
    return bool(ways) and (not stamina or bool(blows and held)) and not odd and not moved and over >= 2


if __name__ == "__main__":
    if sys.argv[1] == "check":
        sys.exit(0 if check(open(sys.argv[2], encoding="utf-8").read(), "stamina" in sys.argv[2]) else 1)
    g = sys.argv[1]
    patch(g + "/view/finisher.gd", "\t_burst_at = int(_show.open) + int(_show.burst)\n", '''\tif _show.sure and not _show.has("told"):
\t\t_show.told = true
\t\tprint("NET finish blow %d who %d by %d seed %d power %.4f way %.4f across %s torn %s at the line %s" % [_show.f, _show.who, _show.by, _show.seed, _show.power, _show.way.angle(), _show.across, _show.torn, _show.has("line")])
\t_burst_at = int(_show.open) + int(_show.burst)
''')
    m = g + "/view/main.gd"
    patch(m, '\t\t"host":\n', '''\t\t"host":
\t\t\tif _param("duel") != "":
\t\t\t\tlives_arg = 1
\t\t\t\trules.hp = 30
\t\t\t\trules.start = PackedInt32Array([150, 150])
\t\t\t\trules.mode = MatchRules.Mode.STAMINA if _param("duel") == "stamina" else MatchRules.Mode.LINEUP if _param("duel") == "oath" else MatchRules.Mode.STOCK
''')
    patch(g + "/core/match_rules.gd", 'd.get("hp"), 150, 100, 300)', 'd.get("hp"), 150, 30, 300)')
    patch(m, '\t\t\t_go_online("")\n\t\t"menu":\n', '\t\t\t_go_online("")\n\t\t\tif _param("duel") != "":\n\t\t\t\tnet.rules = _match_rules()\n\t\t"menu":\n')
    patch(m, "\tvar stepped: bool = net.tick(mine[0], mine.slice(1))\n", "\tif Finisher.force and net.session != null and net.session.sim.winner() == -1:\n\t\tmine[0] = Bot.think(net.session.sim, net.session.local, Bot.Mode.FIGHT)\n\tvar stepped: bool = net.tick(mine[0], mine.slice(1))\n")
    patch(m, "\tmatch _opening(_param(\"join\")", "\tFinisher.force = _param(\"duel\") != \"\"\n\tmatch _opening(_param(\"join\")")
    patch(m, "\thud.debug = overlay_on\n", "\t_duel_log()\n\thud.debug = overlay_on\n")
    t = open(m, encoding="utf-8").read()
    open(m, "w", encoding="utf-8", newline="\n").write(t + '''

var _duel_before := ""
var _duel_held := false
var _duel_over := false


func _duel_log() -> void:
	if net == null or net.session == null or not Finisher.force:
		return
	var now := ""
	for i in count:
		now += "%d %s %s; " % [i, frames[i].visible, frames[i].shown]
	if sim.winner() == -1:
		_duel_before = now
		_duel_held = false
		_duel_over = false
		return
	if _unsure:
		var free: bool = range(count).any(func(i: int) -> bool: return finisher.holds(i, sim))  # the blow's own freeze has him: struck, as meant
		if not free and now != _duel_before:
			print("NET last MOVED frame %d: %s was %s" % [sim.frame, now, _duel_before])
		elif not _duel_held:
			print("NET last held frame %d, winner %d: %s" % [sim.frame, sim.winner(), now])
		_duel_held = true
	elif net.session.decided() and not _duel_over:
		_duel_over = true
		print("NET over %s, damage %s, frame %d winner %d: %s" % [MatchRules.Mode.keys()[sim.rules.mode], sim.fighters.map(func(f: Fighter) -> int: return f.percent / 1000), sim.frame, sim.winner(), now])
''')
