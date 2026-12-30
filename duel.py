"""duel.py <game folder>: in the test's copy only. ?duel=stamina (100 HP) or ?duel=stock (one life): every finishing blow that can be
shown is, and each page logs what it shows and how both fighters stand while the last blow is not yet sure.
duel.py check <log>: every finishing blow was logged alike by both pages, and nobody moved before the last blow was sure."""
import collections, re, sys


def patch(path, old, new):
    t = open(path, encoding="utf-8").read()
    assert t.count(old) == 1, (path, old, t.count(old))
    open(path, "w", encoding="utf-8", newline="\n").write(t.replace(old, new))


def check(text):
    count = collections.Counter(re.findall(r"^NET finish .*", text, re.M))
    odd = [l for l, k in count.items() if k != 2]
    held = re.findall(r"^NET last held .*", text, re.M)
    moved = re.findall(r"^NET last MOVED .*", text, re.M)
    over = len(re.findall(r"^NET over", text, re.M))
    print("DUEL finishing blows shown: %d, not alike on both screens: %d; page ends: %d; times held till sure: %d, moved while held: %d" % (len(count), len(odd), over, len(held), len(moved)))
    for l in odd + moved:
        print("  " + l)
    return bool(count) and not odd and not moved and over >= 2


if __name__ == "__main__":
    if sys.argv[1] == "check":
        sys.exit(0 if check(open(sys.argv[2], encoding="utf-8").read()) else 1)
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
\t\t\t\trules.hp = 100
\t\t\t\trules.mode = MatchRules.Mode.STAMINA if _param("duel") == "stamina" else MatchRules.Mode.STOCK
''')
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
		print("NET over frame %d winner %d: %s" % [sim.frame, sim.winner(), now])
''')
