extends "res://tests/core/test_immortal.gd"
func test_trace() -> void:
	for foe: String in ["jaguar", "knight"]:
		var sim := _sim(75, foe)
		_step(sim, _in(0, 127), 12)
		for n in 34:
			_step(sim, _in(AT, 127) if n == 0 else N, 1)
			var a: Fighter = sim.fighters[0]
			var b: Fighter = sim.fighters[1]
			print("TR ", foe, " ", n, " ", _doing(a), " ", a.state_frame, " lag ", a.hitlag, " x ", a.x / SUB, " mask ", a.hit_mask, " foe ", S.keys()[b.state], " ", b.x / SUB, " up ", (sim.stage.floor_y - b.y) / SUB, " stun ", b.stun, " lag ", b.hitlag, " in ", b.intangible(), " box ", sim.hitboxes(0).map(func(h: PackedInt32Array) -> Array: return Array(h).map(func(v: int) -> int: return v / SUB)), " body ", b.hurtboxes().map(func(h: PackedInt32Array) -> Array: return [h[0] / SUB, h[1] / SUB, h[2] / SUB, h[3] / SUB, h[4] / SUB, h[6]]))
	var r := MatchRules.new()
	r.teams = PackedInt32Array([0, 1, 0])
	var sim := Sim.new(3, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "chief", "knight"]), "", 0, r)
	sim.start_left = 0
	_put(sim, 2, 60, 0)
	_put(sim, 0, 200, 0)
	_put(sim, 1, 310, 0)
	sim.fighters[0].facing = 1
	sim.fighters[1].facing = -1
	for n in 90:
		sim.step(PackedInt32Array([_in(SP) if n == 11 else N, _in(SP) if n == 0 else N, N]))
		if sim.events.any(func(e: Dictionary) -> bool: return e.type == "shot_turned"):
			_put(sim, 2, 262, 0)
		var c: Fighter = sim.fighters[1]
		print("TM ", n, " ", _doing(sim.fighters[0]), " ", sim.fighters[0].state_frame, " chief ", S.keys()[c.state], " ", c.x / SUB, " ", c.percent, " shot ", c.shot, " ", c.shot_x / SUB, " ", (sim.stage.floor_y - c.shot_y) / SUB, " ", c.shot_dir, " left ", c.shot_left, " mate ", sim.fighters[2].x / SUB, " ev ", sim.events.map(func(e: Dictionary) -> String: return e.type))
