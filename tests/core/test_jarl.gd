extends GutTest
## The Jarl's four specials (content/moves/dane_axe.json) and the parts of the sim they brought: a special that catches
## as a grab does and carries whom it caught, the short draw after it, the climb along the stick and the Stepping Stone,
## the cloak that turns a fighter away. redesigns/plans/danish_warlord.md has the design.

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
## (it was 52 %) and the loaded Truce (50 %) KO at the second number, not yet at the first.
func test_he_does_not_kill_too_early() -> void:
	for at: Array in [["fsmash", 75, 95], ["Truce", 65, 85]]:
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


## The hook: through a shield, 3 %, the foe hauled in, free 8 frames after him, and no second hook for 60 frames.
func test_the_hook_opens_a_shield_and_hauls_him_in() -> void:
	for shield: int in [N, _in(InputFrame.SHIELD)]:
		var sim := _sim(200, 258)
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_step(sim, N, 5, shield)
		_step(sim, _in(SP, 127), 1, shield)
		assert_true(_until(sim, "haul", N, shield))
		assert_eq(g.state, S.HELD)
		assert_eq(g.percent, 3600, "3 %, x1.2 between two")
		var free := [-1, -1]
		for k in 80:
			_step(sim, _in(0, 40), 1)
			if free[0] < 0 and f.state != S.SPECIAL:
				free[0] = k
			if free[1] < 0 and g.state == S.IDLE:
				free[1] = k
				assert_between(absi(g.x - f.x) / SUB, 10, 34, "hauled in")
		assert_eq(free[1] - free[0], 8, "free 8 frames after him")
	var far := _sim(200, 290)
	_step(far, _in(SP, 127), 1)
	assert_eq(_of(_step(far, N, 60), "grab").size(), 0, "out of his reach")


## In the air both are free on the same frame, and he keeps falling.
func test_the_hook_in_the_air_frees_both_at_once() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	_lift(f, sim, 200, 300)
	_lift(g, sim, 245, 310)
	_step(sim, _in(SP, 127), 1)
	g.vy = f.vy
	assert_true(_until(sim, "haul"))
	var from: int = f.y
	var free := [-1, -1]
	for k in 60:
		_step(sim)
		for i in 2:
			if free[i] < 0 and sim.fighters[i].state == S.AIR:
				free[i] = k
		if free[0] >= 0 and free[1] >= 0:
			break
	assert_gt(free[0], 0)
	assert_eq(free[0], free[1])
	assert_gt(f.y, from)


## A smash waiting as the haul ends skips the carry: 10 frames sooner.
func test_the_smash_after_the_hook_is_shorter() -> void:
	for c: Array in [[InputFrame.C_UP, 10], [InputFrame.C_DOWN, 9], [InputFrame.C_RIGHT, 15]]:
		var sim := _sim(200, 258)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 127), 1)
		assert_true(_until(sim, "haul"))
		while f.state == S.SPECIAL and f.state_frame < 25:
			_step(sim)  # a smash press acts on the frame after it
		var at := -1
		for k in 40:
			var press: int = InputFrame.pack(InputFrame.SMASH, 0, 0, c[0]) if k == 0 else N
			if not _of(_step(sim, press, 1, _in(InputFrame.SHIELD)), "shield_hit").is_empty() and at < 0:
				at = k
		assert_eq(at, c[1], "hits on this frame")


func test_a_hit_on_him_frees_the_hooked_one_at_once() -> void:
	var sim := _sim(200, 250)
	_step(sim, _in(SP, 127), 1)
	assert_true(_until(sim, "haul"))
	_step(sim, N, 5)
	sim.fighters[0].take_hit(90000, 13500, 0, 1, 0)
	_step(sim, N, 3)
	assert_eq(sim.fighters[1].partner, 0)
	assert_eq(sim.fighters[1].state, S.IDLE)
	assert_eq(sim.fighters[0].partner, 0)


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


## The hook from under the edge never drags a man down through the stage he stands on.
func test_the_haul_leaves_him_on_the_stage() -> void:
	var caught := 0
	for deep in range(0, 40, 3):
		for back: int in [6, 10, 14, 20, 28, 36]:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			_lift(f, sim, sim.stage.floor_left / SUB - back, 34 - deep)
			f.facing = 1
			g.x = sim.stage.floor_left + (14 if back < 20 else 1) * SUB
			_step(sim, _in(SP, 127), 1)
			for k in 70:
				_step(sim)
				if g.state == S.HELD:
					caught += 1
					assert_true(g.y <= sim.stage.floor_y or g.x + Fighter.HALF_W <= sim.stage.floor_left, "%d %d: not inside the stage" % [deep, back])
					if f.y > sim.stage.floor_y:
						assert_lte(g.y, sim.stage.floor_y, "%d %d: he stays up there" % [deep, back])
				if g.state == S.OUT or g.state == S.RESPAWN:
					fail_test("%d %d: he died of it" % [deep, back])
	assert_gt(caught, 20, "the hook caught him at the edge")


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
	g.ledge = 0
	f._start_special(_id(sim, "dspecial"))
	sim._turn_away(0, 1)
	assert_eq(g.ledge, -1)


## Once per airtime, and never on a shield: there the head just hits.
func test_the_stone_is_no_shield_breaker() -> void:
	var sim := _sim(200, 214)
	var seen := _step(sim, _in(SP, 0, -127), 1, _in(InputFrame.SHIELD))
	seen.append_array(_step(sim, N, 30, _in(InputFrame.SHIELD)))
	assert_eq(_of(seen, "grab").size(), 0)
	assert_gt(_of(seen, "shield_hit").size(), 0)


## The cloak turns him away for 12 frames without a scratch; the second press is the boot, 6 %.
func test_the_cloak_and_the_boot() -> void:
	var sim := _sim(200, 224)
	var g: Fighter = sim.fighters[1]
	_step(sim, _in(SP, 0, 127), 1)
	var seen := _step(sim, N, 12)
	assert_eq(_of(seen, "turn_away").size(), 1)
	assert_eq(g.facing, 1, "his back to the Jarl")
	assert_eq(g.percent, 0)
	assert_eq(g.state, S.GRAB_RELEASE)
	seen = _step(sim, _in(SP), 1)
	assert_eq(sim.fighters[0].move, _id(sim, "boot"))
	seen.append_array(_step(sim, N, 12))
	assert_eq(_of(seen, "hit").size(), 1)
	_step(sim, N, 30)
	assert_gt(g.x, 240 * SUB)


func test_the_cloak_missed_slips_back() -> void:
	var sim := _sim(200, 400)
	_step(sim, _in(SP, 0, 127), 1)
	_step(sim, N, 14)
	_step(sim, _in(SP), 1)
	_step(sim, N, 6)
	assert_eq(sim.fighters[0].move, _id(sim, "slip"))
	_step(sim, N, 14)
	assert_between(200 - sim.fighters[0].x / SUB, 23, 28)
	assert_eq(sim.fighters[0].state, S.IDLE)


func test_the_cloak_drops_a_thrown_axe() -> void:
	var sim := _sim(200, 300, "", "chief")
	var dropped := 0
	for at in range(20, 40):
		sim = _sim(200, 300, "", "chief")
		var seen: Array[Dictionary] = []
		for k in 70:
			seen.append_array(_step(sim, _in(SP, 0, 127) if k == at else N, 1, _in(SP) if k == 0 else N))
		if _of(seen, "hit").is_empty():
			dropped += _of(seen, "shot_clank").size()
	assert_gt(dropped, 2)


func test_the_cloak_slows_one_fall() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	_lift(f, sim, 200, 400)
	var fell := []
	for k in 2:
		var from: int = f.y
		f.vy = 600
		_step(sim, _in(SP, 0, 127), 1)
		_step(sim, N, 37)
		fell.append(f.y - from)
	assert_lt(fell[0] * 2, fell[1], "only the first of an airtime")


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
func test_a_rollback_in_the_middle_of_a_haul_and_a_stone() -> void:
	for up: bool in [false, true]:
		var sim := _sim(200, 214 if up else 250)
		_step(sim, _in(SP, 0, -127) if up else _in(SP, 127), 1)
		assert_true(_until(sim, "stone" if up else "haul"))
		_step(sim, N, 10)
		var kept := sim.save_state()
		_step(sim, N, 40)
		var end := sim.checksum()
		sim.load_state(kept)
		_step(sim, N, 40)
		assert_eq(sim.checksum(), end)
