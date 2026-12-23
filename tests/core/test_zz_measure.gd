extends GutTest
## Not for the game: lowest KO % of the Warchief's side special (old or new) beside his forward smash. No DI, uncharged.
const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB


func _sim(foe: String, x: int, gap: int, up: int, p: int) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["chief", foe]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (x - gap * (1 - i)) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	var a: Fighter = sim.fighters[0]
	if up > 0:
		a.y -= up * SUB
		a.ground = -1
		a.state = S.AIR
	sim.fighters[1].percent = p * 1000
	return sim


## [damage in %, KO'd]
func _try(kind: String, foe: String, x: int, gap: int, up: int, p: int) -> Array:
	var sim := _sim(foe, x, gap, up, p)
	var a: Fighter = sim.fighters[0]
	var first := InputFrame.pack(InputFrame.SMASH, 0, 0) if kind == "fsmash" else InputFrame.pack(InputFrame.SPECIAL, 127, 0)
	var most := 0
	if kind == "chop":
		a._start_special(a._moves.names.find("chop"))
		first = N
	for n in 420:
		sim.step(PackedInt32Array([first if n == 0 else N, N]))
		for e in sim.events:
			if e.type == "hit" and e.attacker == 0:
				most = maxi(most, int(e.damage) * 100 / 126)
		if sim.fighters[1].lives < 9:
			return [most, true]
		if n > 150 and sim.fighters[1].state == S.IDLE:
			break
	return [most, false]


func test_measure() -> void:
	var names: PackedStringArray = _sim("monk", 240, 60, 0, 0).fighters[0]._moves.names
	var rows := [["fsmash", 0, 0], ["chop", 0, 0]] if names.has("chop") else [["fsmash", 0, 0], ["roll", 0, 11000], ["bounce", 92, 16000]]
	for row: Array in rows:
		for foe: String in ["huscarl", "monk"]:
			for x: int in [240, 350, 385]:
				var gap := 28 if row[0] in ["fsmash", "chop"] else 60
				if row[0] == "bounce":
					for g in range(30, 170, 2):
						if _try("bounce", foe, x, g, 92, 0)[0] == 16000:
							gap = g + 4
							break
				var at := -1
				for p in range(6, 260, 3):
					var r: Array = _try(row[0], foe, x, gap, row[1], p)
					if r[1]:
						at = p
						break
				gut.p("KO %s on %s at x %d, gap %d: %d %% (blow %d)" % [row[0], foe, x, gap, at, _try(row[0], foe, x, gap, row[1], 0)[0]])
	for c: Array in [["miss", 0, 400], ["hit", 0, 60], ["shield", 0, 60], ["air miss", 92, 400], ["air bounce hit", 92, 110]]:
		var sim := _sim("huscarl", 100 + c[2], c[2], c[1], 0)
		if c[2] == 400:
			sim.fighters[1].x = 60 * SUB
		var a: Fighter = sim.fighters[0]
		var from: int = a.x
		var parts := {}
		var hits := []
		for n in 260:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 127, 0) if n == 0 else N, InputFrame.pack(InputFrame.SHIELD, 0, 0) if c[0] == "shield" else N]))
			for e in sim.events:
				if e.type == "hit":
					hits.append([n, int(e.damage) * 100 / 126, e.kb, e.hitlag])
			if a.state != S.SPECIAL:
				gut.p("TIME %s: acts after %d steps, %.1f px, parts %s, hits %s" % [c[0], n, float(a.x - from) / SUB, parts, hits])
				break
			var who: String = a._moves.names[a.move]
			parts[who] = parts.get(who, 0) + 1
	pass_test("measured")
