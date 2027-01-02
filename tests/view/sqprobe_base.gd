extends "res://tests/view/squire_gate.gd"
## probe
const A := Squire.Act
var use := [{}, {}]
var dealt := [{}, {}]
var took := {}
var lost := {}
var by := {}

func _add(d: Dictionary, k: Variant, n: int) -> void:
	d[k] = d.get(k, 0) + n

func _top(d: Dictionary, n := 24) -> String:
	var keys: Array = d.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return d[a] > d[b])
	return ", ".join(keys.slice(0, n).map(func(k: Variant) -> String: return "%s=%d" % [k, d[k]]))

func _act(k: int) -> String:
	return "cpu" if k < 0 else str(A.keys()[k])

func _match(q: Squire, seed_value: int) -> int:
	var sim := fight(q.fighter, seed_value)
	var seat: int = seed_value % 2
	var eyes := [Squire.Seen.new(), Squire.Seen.new()]
	var last := ["cpu", "cpu"]
	var src := "cpu"
	var mark := []
	for n in 5 * 60 * 60:
		if sim.winner() != -1:
			break
		for i in 2:
			var f: Fighter = sim.fighters[i]
			var s: Squire.Seen = eyes[i]
			var a: int = Squire.action(sim, i, s)
			s.still = s.still + 1 if Squire.can_choose(f) and a < 0 else 0
			s.state = f.state
			s.move = f.move
			s.frame = f.state_frame
			s.jumps = f.jumps_left
			if a >= 0:
				last[i] = _act(a)
				_add(use[0 if i == seat else 1], _act(a), 1)
				if i == seat:
					src = "own " + _act(a) if q._pick == a else "cpu " + _act(a)
					mark.append([n, src, sim.fighters[seat].percent, sim.fighters[1 - seat].percent, sim.fighters[seat].lives, sim.fighters[1 - seat].lives])
		while not mark.is_empty() and n - mark[0][0] >= 90:
			var w: Array = mark.pop_front()
			var got: int = (sim.fighters[1 - seat].percent - w[3]) / 100 if sim.fighters[1 - seat].lives == w[5] else 250
			got -= (sim.fighters[seat].percent - w[2]) / 100 if sim.fighters[seat].lives == w[4] else 250
			_add(by, w[1] + " n", 1)
			_add(by, w[1] + " net", got)
		var inputs := PackedInt32Array([0, 0])
		for i in 2:
			inputs[i] = q.think(sim, i) if i == seat else Bot.think(sim, i, FIGHT, 9)
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		var lives := [sim.fighters[0].lives, sim.fighters[1].lives]
		var off := [Squire.foe_does(sim, sim.fighters[0]) == Squire.Foe.OFF, Squire.foe_does(sim, sim.fighters[1]) == Squire.Foe.OFF]
		var st := [sim.fighters[0].state, sim.fighters[1].state]
		sim.step(inputs)
		for i in 2:
			var side: int = 0 if i == seat else 1
			if sim.fighters[i].lives < lives[i]:
				_add(lost, "%s at %d-%d%% after foe's %s" % ["S" if side == 0 else "C", was[i] / 30000 * 30, was[i] / 30000 * 30 + 29, last[1 - i]], 1)
			elif sim.fighters[i].percent > was[i]:
				_add(dealt[1 - side], last[1 - i], (sim.fighters[i].percent - was[i]) / 1000)
				if side == 0:
					_add(took, "%s/%s by %s" % [src, Fighter.State.keys()[st[i]], last[1 - i]], (sim.fighters[i].percent - was[i]) / 1000)
	var w: int = sim.winner()
	return 0 if w < 0 or w > 1 else (1 if w == seat else -1)

func _probe(name: String, who: String, n: int) -> void:
	var q := Squire.from_data(JSON.parse_string(JSON.stringify(trained(who).to_data())))
	Squire.X = name
	var won := 0
	var drawn := 0
	for k in n:
		var r: int = _match(q, 1201 + k)
		won += int(r == 1)
		drawn += int(r == 0)
	var tag := "PROBE %s [%s] " % [who, name]
	print(tag, "won %d of %d, %d drawn, react %d, charge %s" % [won, n, drawn, q.reaction(), q.charge])
	print(tag, "USE S ", _top(use[0], 30))
	print(tag, "USE C ", _top(use[1], 30))
	print(tag, "DEALT S ", _top(dealt[0], 30))
	print(tag, "DEALT C ", _top(dealt[1], 30))
	print(tag, "TOOK ", _top(took, 30))
	print(tag, "LOST ", _top(lost, 40))
	var out := PackedStringArray()
	for k: String in by:
		if k.ends_with(" n") and by[k] >= 40:
			out.append("%s %dx %d" % [k.trim_suffix(" n"), by[k], by[k.trim_suffix(" n") + " net"] / by[k]])
	print(tag, "NET ", ", ".join(out))
	Squire.X = ""
	assert_true(true)
