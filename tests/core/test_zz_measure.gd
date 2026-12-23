extends GutTest
## Not for the game: lowest KO % of the Warchief's side special (old or new) beside his forward smash. No DI, uncharged.
const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
var _chop := false  # today's chop strength in the roll's place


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
	if _chop:
		for h: Moves.Hitbox in a._moves.get_move(Moves.NAMES.size() + 1).hitboxes:
			h.damage = 90
			h.angle = 361
			h.bkb = 46
			h.kbg = 64
			h.hitlag = 120
	return sim


## [damage in %, KO'd off a side or the top]; a fall off the bottom does not count (as test_content.gd's _kos).
func _try(kind: String, foe: String, x: int, gap: int, up: int, p: int) -> Array:
	var sim := _sim(foe, x, gap, up, p)
	var first := InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if kind == "fsmash" else InputFrame.pack(InputFrame.SPECIAL, 127, 0)
	var most := 0
	var v: Fighter = sim.fighters[1]
	for n in 400:
		sim.step(PackedInt32Array([first if n == 0 else N, N]))
		for e in sim.events:
			if e.type == "hit" and e.attacker == 0:
				most = maxi(most, int(e.damage) * 100 / 126)
			if e.type == "ko" and e.player == 1:
				return [most, e.y < sim.stage.blast_top or e.x > sim.stage.blast_right or e.x < sim.stage.blast_left]
		if n >= 10 and not sim.fighters[0].attacking() and sim.fighters[0].state != S.SPECIAL and v.ground >= 0 and v.hitlag == 0 and v.kb_speed == 0 and v.state != S.HITSTUN and v.state != S.TUMBLE:
			break
	return [most, false]


func test_a_times() -> void:
	for c: Array in [["miss", 0, 400], ["hit", 0, 60], ["shield", 0, 60], ["air miss", 92, 400], ["air bounce hit", 92, 110]]:
		var sim := _sim("huscarl", 100 + c[2], c[2], c[1], 0)
		if c[2] == 400:
			sim.fighters[1].x = 420 * SUB  # not 60: put off the floor on the left he is set to its right end, and pushes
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


func test_measure() -> void:
	for row: Array in [["bounce", 92]]:
		_chop = row[0] == "old chop"
		for foe: String in ["gladiator", "huscarl", "monk"]:
			for x: int in [240, 350, 385]:
				var gap := 28 if row[0] == "fsmash" else 60
				if row[0] == "bounce":
					for g in range(30, 170, 4):
						if _try("bounce", foe, x, g, 92, 0)[0] == 16000:
							gap = g + 4
							break
				var at := -1
				for p in range(0, 251, 10):
					if _try(row[0], foe, x, gap, row[1], p)[1]:
						at = p
						for q in range(maxi(p - 9, 0), p):
							if _try(row[0], foe, x, gap, row[1], q)[1]:
								at = q
								break
						break
				gut.p("KO %s on %s at x %d, gap %d: %d %% (blow %d)" % [row[0], foe, x, gap, at, _try(row[0], foe, x, gap, row[1], 0)[0]])
	pass_test("measured")
