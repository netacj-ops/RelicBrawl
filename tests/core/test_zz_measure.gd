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
	for c: Array in [["miss", 0, 400, 0], ["hit", 0, 60, 0], ["hit 50", 0, 60, 50], ["hit 100", 0, 60, 100], ["shield", 0, 60, 0], ["air miss 92", 92, 400, 0], ["air miss 37", 37, 400, 0], ["air shield", 92, 70, 0],
			["bounce hit", 92, 70, 0], ["bounce hit 40", 92, 70, 40], ["bounce hit 80", 92, 70, 80], ["bounce hit far", 92, 100, 0], ["hop hit", 37, 50, 0]]:
		var sim := _sim("gladiator", 100 + c[2], c[2], c[1], c[3])
		if c[2] == 400:
			sim.fighters[1].x = 420 * SUB
		var a: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		var from: int = a.x
		var parts := {}
		var hits := []
		var first := -1
		var last := [0, 0]
		var steps := []
		for n in 260:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 127, 0) if n == 0 else N, InputFrame.pack(InputFrame.SHIELD, 0, 0) if c[0].contains("shield") else N]))
			for e in sim.events:
				if e.type == "hit" or e.type == "shield_hit":
					hits.append([e.type, n, int(e.get("damage", 0)) * 100 / 126, e.get("kb", 0), e.get("hitlag", 0)])
			if first < 0 and a.state == S.SPECIAL and a._moves.list[a.move] != null and a.hitlag == 0:
				for h: Moves.Hitbox in a._now().hitboxes:
					if a.state_frame == h.first:
						first = n + 1
			if a.state != S.SPECIAL:
				gut.p("TIME %s: hit box %d, acts after %d steps, %.1f px on, %.1f up, parts %s, hits %s; the foe %s stun %d, %.0f on %.0f up" % [c[0], first, n, float(a.x - from) / SUB, float(sim.stage.floor_y - a.y) / SUB, parts, hits, S.keys()[g.state], g.stun, float(g.x - a.x) / SUB, float(a.y - g.y) / SUB])
				break
			steps.append(snappedf(float(a.x - last[0]) / SUB, 0.1) if n > 0 else 0.0)
			last = [a.x, a.y]
			var who: String = a._moves.names[a.move]
			parts[who] = parts.get(who, 0) + 1
		if c[0] in ["miss", "air miss 92"]:
			gut.p("TIME steps %s" % [steps])
	pass_test("measured")


func test_measure() -> void:
	for row: Array in [["roll", 0], ["bounce", 92], ["fsmash", 0]]:
		_chop = row[0] == "old chop"
		for foe: String in ["gladiator", "monk"]:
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
				gut.p("KILL %s on %s at x %d, gap %d: %d %% (blow %d)" % [row[0], foe, x, gap, at, _try(row[0], foe, x, gap, row[1], 0)[0]])
	pass_test("measured")
