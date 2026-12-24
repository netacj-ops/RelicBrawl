extends GutTest
## The Jarl's four specials (content/moves/dane_axe.json) and the parts of the sim they brought: a special that catches
## as a grab does and carries whom it caught, the climb along the stick and the Stepping Stone. test_jarl_specials.gd has the
## leap and the cloak.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray(["huscarl", foe]), stage)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _step(sim: Sim, input := N, frames := 1, other := N) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([input, other]))
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _id(sim: Sim, who: String) -> int:
	return sim.fighters[0]._moves.names.find(who)


## Steps until he is in move `who`.
func _until(sim: Sim, who: String, input := N, other := N) -> bool:
	for k in 60:
		if sim.fighters[0].move == _id(sim, who):
			return true
		_step(sim, input, 1, other)
	return false


## Up in the air, `up` px over the floor.
func _lift(f: Fighter, sim: Sim, px: int, up: int) -> void:
	f.ground = -1
	f.state = S.AIR
	f.x = px * SUB
	f.y = sim.stage.floor_y - up * SUB


func test_his_file_is_good() -> void:
	var m := Moves.from_file("res://content/moves/dane_axe.json")
	assert_eq(m.errors, PackedStringArray())


## His back throw 30 px from the edge knocks a Gladiator out from 90 %, the other fighters' from 94 to 119 % (the wider kill lines of 23 December; the owner accepted the later kills).
func test_his_back_throw_kills_no_sooner_than_the_others() -> void:
	var out := []
	for percent: int in [84, 94]:
		var sim := _sim(0, 0)
		var a: Fighter = sim.fighters[0]
		var t: Fighter = sim.fighters[1]
		a.x = sim.stage.floor_right - 30 * SUB
		t.x = a.x - 20 * SUB
		a.facing = -1
		t.facing = 1
		t.percent = percent * 1000
		var seen := _step(sim, _in(InputFrame.GRAB))
		for k in 400:
			seen.append_array(_step(sim, _in(0, 100) if t.state == S.HELD else N))
		assert_eq(_of(seen, "throw").size(), 1)
		out.append(_of(seen, "ko").any(func(e: Dictionary) -> bool: return e.player == 1 and e.line == Sim.Line.RIGHT))
	assert_eq(out, [false, true])


## Truce: a tap hits on frame 20, never sooner; the longer he leans the harder; he strikes by himself in the end.
func test_truce_hits_harder_the_longer_he_waits() -> void:
	var found := []
	for hold: int in [1, 24, 45, 200]:
		var sim := _sim(200, 232)
		var at := -1
		for k in 140:
			var hits := _of(_step(sim, _in(SP) if k < hold else N), "hit")
			if not hits.is_empty():
				at = k + 1
				found.append(int(hits[0].damage) * 100 / 126)
				break
		if hold == 1:
			assert_eq(at, 20, "the 20th frame from the press")
		if hold == 200:
			assert_eq(at, 20 + 86, "he waits 60 frames at the last stage")
	assert_eq(found, [8000, 13000, 19500, 19500])


## The owner, 2026-12-22: "kills to early on some things". Mid-stage, the Gladiator standing, no stick: the forward smash
## (it was 52 %) and the loaded Truce (50 %) KO at the second number, not yet at the first (106 % and 83 % since the wider kill lines; the owner accepted it).
func test_he_does_not_kill_too_early() -> void:
	for at: Array in [["fsmash", 95, 110], ["Truce", 65, 85]]:
		var out := []
		for p: int in [at[1], at[2]]:
			var sim := _sim(226, 240)
			sim.fighters[1].percent = p * 1000
			if at[0] == "fsmash":
				sim.fighters[0]._start_attack(Moves.id_of("fsmash"), 1)
			var seen := _step(sim, _in(SP) if at[0] == "Truce" else N, 60)
			seen.append_array(_step(sim, N, 200))
			var ko := _of(seen, "ko")
			out.append(not ko.is_empty() and ko[0].line != Sim.Line.BOTTOM)
		assert_eq(out, [false, true], at[0])


func test_a_shield_ends_the_truce_and_the_air_has_one_stage() -> void:
	var sim := _sim(200, 232)
	_step(sim, _in(SP), 30)
	_step(sim, _in(SP | InputFrame.SHIELD), 1)
	assert_eq(sim.fighters[0].move, _id(sim, "rise"))
	assert_eq(_of(_step(sim, N, 60), "hit").size(), 0)
	sim = _sim(200, 232)
	for f in sim.fighters:
		_lift(f, sim, f.x / SUB, 150)
	var hits := _of(_step(sim, _in(SP), 24), "hit")
	assert_eq(hits.size(), 1, "held in the air it strikes all the same")
	assert_eq(int(hits[0].damage) * 100 / 126, 8000)


## The heave climbs about 85 px, straight up or leaning; then he is helpless.
func test_the_heave_climbs_by_the_stick() -> void:
	var ends := []
	for stick: Array in [[0, -127], [127, -90]]:
		var sim := _sim(200, 440)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, -127), 1)
		var top: int = f.y
		for k in 40:
			_step(sim, _in(0, stick[0], stick[1]))
			top = mini(top, f.y)
		ends.append([(sim.stage.floor_y - top) / SUB, f.x / SUB - 200])
		_step(sim, N, 60)
		assert_true(f.state in [S.LANDING, S.IDLE], "down again")
	assert_between(ends[0][0], 83, 88)
	assert_eq(ends[0][1], 0)
	assert_between(ends[1][0], 70, 76)
	assert_between(ends[1][1], 38, 50)


## Off the stage it takes the ledge up to 20 px over his usual reach; on the causeway he climbs over the end.
func test_the_beard_finds_the_ledge_or_the_causeways_end() -> void:
	for stage: String in ["", "causeway"]:
		var best := 0
		for down in range(60, 170, 10):
			var sim := _sim(200, 300, stage)
			var f: Fighter = sim.fighters[0]
			sim.stage.blast_bottom = 900 * SUB
			sim.stage.blast_left = -900 * SUB
			_lift(f, sim, sim.stage.floor_left / SUB - 14, -down)
			f.facing = 1
			_step(sim, _in(SP, 0, -127), 1)
			for k in 70:
				_step(sim, _in(0, 0, -60))
				if f.state == S.LEDGE_HANG or (f.state == S.SPECIAL and f.move == _id(sim, "over")):
					best = down
					break
			if sim.stage.walk_off and best == down:
				_step(sim, N, 40)
				assert_eq(f.ground, 0, "he stands on the causeway")
				assert_gt(f.x, sim.stage.floor_left + 15 * SUB)
		assert_gt(best, 125, "%s: from this far under the floor" % stage)


## "A little quicker to snap off", no farther (the owner, 23 Dec 2026): the first blow on 7, off on 13, and hook, blow, flight and drawings end together.
func test_the_up_special_comes_out_quickly_and_reaches_as_far_as_before() -> void:
	var sim := _sim()
	var mv: Moves.Move = sim.fighters[0]._moves.get_move(_id(sim, "uspecial"))
	assert_eq(mv.hitboxes.map(func(h: Moves.Hitbox) -> int: return h.first).min(), 7)
	var flight: int = mv.along.find_custom(func(v: int) -> bool: return v > 0)
	assert_eq([mv.movement[flight].x, mv.movement[flight].y, mv.along[flight]], [13, 26, 1554], "14 frames at the speed it had")
	assert_eq(mv.hitboxes.map(func(h: Moves.Hitbox) -> int: return h.last).max(), 26)
	assert_eq(mv.ledge_from, 27)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, -127), 1)
	var top := f.y
	var off := -1
	for k in 40:
		_step(sim, _in(0, 0, -127))
		if off < 0 and f.ground < 0:
			off = f.state_frame
		top = mini(top, f.y)
	assert_between(off, 13, 14, "in the air")
	assert_almost_eq(float(sim.stage.floor_y - top) / SUB, 85.0, 3.0, "his climb")


## The Stepping Stone: they change places, he ends 35 px higher than his climb, the other one no more than 30 px lower
## and free with his jump and his up special.
func test_the_stepping_stone() -> void:
	for up: int in [40, 75]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_lift(f, sim, 200, 150)
		_step(sim, _in(SP, 0, -127), 1)
		_step(sim, _in(0, 0, -127), 10)
		_lift(g, sim, 206, (sim.stage.floor_y - f.y) / SUB + up)
		g.jumps_left = 0
		var from: int = f.y
		var was := 0
		while f.move != _id(sim, "stone") and f.state == S.SPECIAL:
			_step(sim, _in(0, 0, -127))
			was = g.y
		assert_eq(f.move, _id(sim, "stone"))
		assert_eq(g.state, S.HELD)
		var top: int = f.y
		var freed := false
		for k in 50:
			_step(sim)
			top = mini(top, f.y)
			if not freed and g.state != S.HELD:
				freed = true
				assert_between(g.y - was, 0, 31 * SUB, "lowered at most 30 px")
				assert_eq(g.jumps_left, 1)
				assert_lt(f.y, g.y, "he is over him")
				assert_eq(g.percent, 3600 + 7200)
				_step(sim)
				assert_eq(g.state, S.AIR, "free at once")
		assert_true(freed)
		assert_between((from - top) / SUB, 110, 135, "85 + 35 px from %d px under him" % up)


## Begun on the floor beside a standing foe it is the same climb: no landing on the floor he starts from.
func test_the_stone_from_the_ground() -> void:
	for beside: int in [14, 20]:
		var sim := _sim(200, 200 + beside)
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_step(sim, _in(SP, 0, -127), 1)
		assert_true(_until(sim, "stone"))
		assert_eq(g.percent, 3600, "hooked, not hit too")
		var top: int = f.y
		for k in 30:
			_step(sim)
			assert_eq(f.state, S.SPECIAL)
			top = mini(top, f.y)
		assert_eq(g.percent, 3600 + 7200)
		assert_eq(g.y, sim.stage.floor_y, "the step stays on the floor")
		assert_gt((sim.stage.floor_y - top) / SUB, 100, "and he goes up")


## Taken off a ledge he keeps no hold on it.
func test_a_hanger_caught_lets_the_ledge_go() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	g.ground = -1
	g.state = S.LEDGE_HANG
	g.ledge = 0
	g.x = sim.stage.floor_left - 5 * SUB
	g.y = sim.stage.floor_y + 30 * SUB
	f._start_special(_id(sim, "uspecial"))
	sim._catch(0, 1)
	assert_eq(g.ledge, -1)


## Once per airtime, and never on a shield: there the head just hits.
func test_the_stone_is_no_shield_breaker() -> void:
	var sim := _sim(200, 214)
	var seen := _step(sim, _in(SP, 0, -127), 1, _in(InputFrame.SHIELD))
	seen.append_array(_step(sim, N, 30, _in(InputFrame.SHIELD)))
	assert_eq(_of(seen, "grab").size(), 0)
	assert_gt(_of(seen, "shield_hit").size(), 0)


## The down tilt pulls him in and leaves him standing; the up air drags him down.
func test_the_pulls() -> void:
	var sim := _sim(200, 236)
	var g: Fighter = sim.fighters[1]
	_step(sim, _in(InputFrame.ATTACK, 0, 60), 1)
	_step(sim, N, 40)
	assert_lt(g.x, 228 * SUB)
	assert_eq(g.ground, 0)
	sim = _sim()
	g = sim.fighters[1]
	_lift(sim.fighters[0], sim, 200, 100)
	_lift(g, sim, 212, 135)
	var hits := _of(_step(sim, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP), 14), "hit")
	assert_eq(hits.size(), 1)
	_step(sim, N, 8)
	assert_gt(g.y, sim.stage.floor_y - 125 * SUB)


## Saved and loaded in the middle of a carry, the game goes on the same.
func test_a_rollback_in_the_middle_of_a_stone() -> void:
	var sim := _sim(200, 214)
	_step(sim, _in(SP, 0, -127), 1)
	assert_true(_until(sim, "stone"))
	_step(sim, N, 10)
	var kept := sim.save_state()
	_step(sim, N, 40)
	var end := sim.checksum()
	sim.load_state(kept)
	_step(sim, N, 40)
	assert_eq(sim.checksum(), end)
