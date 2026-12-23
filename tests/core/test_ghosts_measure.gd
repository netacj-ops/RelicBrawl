extends GutTest
## Measuring only, never merged: from which damage the Shaolin's Golden Ghosts and forward smash finish.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const OLD_LINES := {"blast_left": -60, "blast_right": 540, "blast_top": -70, "blast_bottom": 330}
var tune := {}
var last := {}


func _run(who: String, move: String, gap: int, at: int, percent: int, row: Array, old: bool, helped: bool) -> bool:
	var key := str(old)
	if not tune.has(key):
		var t := Tuning.from_file()
		if old:
			for k: String in OLD_LINES:
				t.set(k, OLD_LINES[k])
		tune[key] = t
	var sim := Sim.new(2, 1, 99, tune[key], null, PackedStringArray(["monk", who]), "")
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [at - gap, at][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	g.percent = percent * 1000
	if move == "sspecial":
		f._start_special(f._moves.names.find("sspecial"))
		if not row.is_empty():
			for h: Moves.Hitbox in f._moves.get_move(f.move).hitboxes:
				h.damage = row[0]
				h.bkb = row[1]
				h.kbg = row[2]
	else:
		f._start_attack(Moves.id_of(move), 1)
	last = {}
	for t in 320:
		sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.STAND) if helped and not last.is_empty() else N]))
		for e: Dictionary in sim.events:
			if e.type == "hit" and last.is_empty():
				last = {kb = e.kb, dealt = g.percent - percent * 1000, x = g.x, at = t, far = 0}
		if g.state == S.RESPAWN or g.state == S.OUT:
			return true
		if not last.is_empty():
			last.far = maxi(last.far, g.x - int(last.x))
			if t > int(last.at) + 40 and g.ground >= 0:
				return false
		elif t > 60:
			return false
	return false


func _from(who: String, move: String, gap: int, at: int, row: Array, old: bool, helped: bool) -> int:
	var lo := 0
	var hi := 400
	while lo < hi:
		var mid := (lo + hi) / 2
		if _run(who, move, gap, at, mid, row, old, helped):
			hi = mid
		else:
			lo = mid + 1
	return lo


func test_measure() -> void:
	var rows: Array = []
	for old: bool in [true, false]:
		for gap: int in [66, 30]:
			rows.append(["now", "sspecial", gap, [130, 62, 78] if gap == 66 else [100, 62, 66], old])
		for gap: int in [24, 34, 44]:
			rows.append(["fsmash", "fsmash", gap, [], old])
	for kbg: int in [78, 75, 72, 69, 66, 63]:
		rows.append(["new", "sspecial", 66, [100, 62, kbg], false])
	for kbg: int in [66, 63, 60, 57, 54]:
		rows.append(["new", "sspecial", 30, [80, 62, kbg], false])
	for r: Array in rows:
		var line := "MEASURE %s %s gap %d %s |" % ["update6" if r[4] else "wide", r[0], r[2], r[3]]
		for helped: bool in [false, true]:
			line += " helped" if helped else " still"
			for at: int in [240, 350]:
				for who: String in ["huscarl", "chief", "monk"]:
					line += " %d" % _from(who, r[1], r[2], at, r[3], r[4], helped)
				line += " /"
		_run("huscarl", r[1], r[2], 150, 0, r[3], r[4], false)
		line += " | at 0: %s" % last
		_run("huscarl", r[1], r[2], 150, 60, r[3], r[4], false)
		line += " | at 60: %s" % last
		gut.p(line)
	pass_test("measured")
