extends GutTest
## The Warchief's four specials (content/moves/tomahawks.json) and the parts of the sim they brought: the thrown axe,
## the coup and the ancestor's blow, the counter, the line. redesigns/plans/chief.md has the design.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator", players := 2) -> Sim:
	var names := PackedStringArray(["chief", foe])
	while names.size() < players:
		names.append("gladiator")
	var sim := Sim.new(players, 1, 99, Tuning.new(), null, names, stage)
	sim.start_left = 0
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other, 100, 120][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _step(sim: Sim, input := N, frames := 1, other := N) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		var all := PackedInt32Array([input, other])
		while all.size() < sim.fighters.size():
			all.append(N)
		sim.step(all)
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _id(sim: Sim, who: String) -> int:
	return sim.fighters[0]._moves.names.find(who)


## Until he is in move `who`, at most `most` steps.
func _until(sim: Sim, who: String, input := N, most := 60) -> bool:
	for k in most:
		if sim.fighters[0].move == _id(sim, who):
			return true
		_step(sim, input)
	return sim.fighters[0].move == _id(sim, who)


func test_his_file_is_good() -> void:
	var m := Moves.from_file("res://content/moves/tomahawks.json")
	assert_eq(m.errors, PackedStringArray())
	assert_eq(m.taunt, 90)


## Edge first after one whole turn and after two: 10 and 12 %; the handle between them: 5 %. Only the flight counts.
func test_the_axe_bites_at_one_turn_and_at_two() -> void:
	var found := {}
	for gap in range(20, 190, 2):
		var sim := _sim(110, 110 + gap)
		var seen := _step(sim, _in(SP), 40)
		seen.append_array(_step(sim, N, 60))
		var hits := _of(seen, "hit")
		assert_lt(hits.size(), 2, "one axe, one hit")
		if not hits.is_empty():
			var d: int = int(hits[0].damage) * 100 / 126  # the 1v1 x1.2 and a fresh move's x1.05
			found[d] = found.get(d, []) + [gap]
	assert_eq(found.keys().size(), 3, str(found))
	assert_true(found.has(5000) and found.has(10000) and found.has(12000), str(found))
	assert_gt(found[12000].min(), found[10000].max(), "the second distance is the farther one")
	gut.p("bites at 10 %%: %s, at 12 %%: %s px" % [found[10000], found[12000]])


func test_a_longer_hold_throws_farther_and_there_is_one_axe() -> void:
	var ends := []
	for hold in [1, 40]:
		var sim := _sim(110, 380)
		sim.fighters[1].y -= 150 * SUB
		sim.fighters[1].ground = -1
		var seen := _step(sim, _in(SP), hold)
		seen.append_array(_step(sim, N, 60 if hold == 1 else 40))
		var over := _of(seen, "shot_end")
		assert_eq(over.size(), 1)
		ends.append(int(over[0].x) / SUB)
	assert_gt(ends[1], ends[0] + 50)
	var one := _sim(110, 380)
	_step(one, _in(SP), 1)
	_step(one, N, 50)
	assert_true(one.fighters[0].shot != 0 and one.fighters[0].state == S.IDLE, "his hand is free, the axe is not back")
	_step(one, _in(SP), 1)
	assert_ne(one.fighters[0].state, S.SPECIAL, "no second axe")
	assert_eq(_of(_step(one, N, 30), "shot_back").size(), 1)
	_step(one, _in(SP), 1)
	assert_eq(one.fighters[0].state, S.SPECIAL)


func test_the_axe_on_a_shield_and_against_a_blow() -> void:
	var sim := _sim(110, 200)
	var seen: Array[Dictionary] = []
	for k in 70:
		seen.append_array(_step(sim, _in(SP) if k == 0 else N, 1, _in(InputFrame.SHIELD)))
	assert_eq(_of(seen, "shield_hit").size(), 1)
	assert_eq(_of(seen, "hit").size(), 0)
	assert_eq(sim.fighters[0].rebound, 0, "the thrower is not pushed")
	var met := 0
	for at in range(14, 34):
		sim = _sim(110, 200)
		seen = []
		for k in 60:
			seen.append_array(_step(sim, _in(SP) if k == 0 else N, 1, _in(InputFrame.ATTACK, -60, 0) if k == at else N))
		met += _of(seen, "shot_clank").size()
	assert_gt(met, 0, "a tilt at the right moment knocks it down")


## The run goes on to the touch by itself; the touch lands 1 %, earns the coup and slips past.
func test_the_touch_earns_the_coup() -> void:
	var sim := _sim(150, 290)
	var seen := _step(sim, _in(SP, 127), 1)
	assert_true(_until(sim, "touch"))
	seen = _step(sim, N, 45)
	assert_eq(_of(seen, "coup").size(), 1)
	assert_eq(sim.fighters[1].percent, 1260)
	assert_gt(sim.fighters[0].coup, 300)
	assert_gt(sim.fighters[0].x, sim.fighters[1].x, "he is past them")
	sim = _sim(150, 290)
	_step(sim, _in(SP, 127), 1, _in(InputFrame.SHIELD))
	for k in 80:
		_step(sim, N, 1, _in(InputFrame.SHIELD))
	assert_eq(sim.fighters[0].coup, 0, "not off a shield")


func test_the_runs_other_endings_and_the_edge() -> void:
	for c: Array in [[InputFrame.ATTACK, "chop"], [InputFrame.SHIELD, "stop"], [InputFrame.GRAB, "touch"]]:
		var sim := _sim(150, 420)
		_step(sim, _in(SP, 127), 1)
		_step(sim, N, 14)
		_step(sim, _in(c[0]), 1)
		assert_eq(sim.fighters[0].move, _id(sim, c[1]), c[1])
	var edge := _sim(360, 100)
	_step(edge, _in(SP, 127), 1)
	_step(edge, N, 80)
	assert_eq(edge.fighters[0].ground, 0, "he does not run off")
	var air := _sim(150, 420)
	air.fighters[0].y -= 90 * SUB
	air.fighters[0].ground = -1
	air.fighters[0].state = S.AIR
	var from: int = air.fighters[0].x
	_step(air, _in(SP, 127), 1)
	assert_true(_until(air, "touch", N, 20))
	assert_almost_eq((air.fighters[0].x - from) / SUB, 45, 4)


## With a coup a smash's last blow does 4 % more and holds both 8 frames longer; the coup is spent, hit or miss.
func test_the_ancestor_repeats_the_smash() -> void:
	for smash: Array in [[0, 0, 22, "fsmash"], [0, -127, 14, "usmash"]]:
		var got := []
		for coup in [0, 200]:
			var sim := _sim(200, 200 + smash[2])
			sim.fighters[0].coup = coup
			var seen := _step(sim, _in(InputFrame.SMASH, 0, smash[1]), 1)
			seen.append_array(_step(sim, N, 60))
			var hits := _of(seen, "hit")
			assert_eq(hits.size(), 2, "%s: %s" % [smash[3], hits])
			got.append(hits.back())
			assert_eq(sim.fighters[0].coup, 0)
		assert_eq(int(got[1].damage) - int(got[0].damage), 5040, "4 %, fresh, 1v1")
		assert_between(int(got[1].hitlag) - int(got[0].hitlag), 8, 11)
	var late := _sim(200, 420)
	late.fighters[0].coup = 100
	_step(late, _in(InputFrame.SMASH), 1)
	while late.fighters[0].state_frame < 28:
		_step(late)
	late.fighters[1].x = late.fighters[0].x + 24 * SUB
	assert_eq(_of(_step(late, N, 6), "hit").size(), 1, "after a miss the spot stays dangerous")


func test_a_knockdown_loses_the_coup() -> void:
	var sim := _sim()
	sim.fighters[0].coup = 300
	sim.fighters[0].take_hit(120000, 4500, 2, 1, 5)
	assert_eq(sim.fighters[0].state, S.TUMBLE)
	assert_eq(sim.fighters[0].coup, 0)


func test_the_forward_smash_can_hold_its_second_blow_back() -> void:
	var at := []
	for hold in [1, 90]:
		var sim := _sim(200, 420)
		sim.fighters[0].facing = 1
		_step(sim, _in(InputFrame.SMASH), 1)
		var k := 1
		while sim.fighters[0].state_frame < 10:  # past the charge
			_step(sim)
			k += 1
		while sim.fighters[0].state_frame < 22:
			_step(sim, _in(InputFrame.SMASH) if hold > 1 else N)
			k += 1
		at.append(k)
	assert_eq(at[1] - at[0], 14)


## A blow from the front is caught and given back x1.2, from 8 to 28 %; from behind it goes through, and so does a grab.
func test_the_counter() -> void:
	var sim := _sim(200, 226)
	var seen: Array[Dictionary] = []
	for k in 90:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.SMASH) if k == 1 else N))
	assert_eq(_of(seen, "counter").size(), 1)
	assert_eq(sim.fighters[0].percent, 0)
	var back := _of(seen, "hit").filter(func(e: Dictionary) -> bool: return e.attacker == 0)
	assert_eq(back.size(), 1)
	assert_almost_eq(int(back[0].damage), 23700, 200, "15 % fresh, back x1.2 and fresh, and the 1v1 x1.2")
	sim = _sim(200, 176)
	sim.fighters[1].facing = 1
	seen = []
	for k in 60:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.SMASH) if k == 1 else N))
	assert_eq(_of(seen, "counter").size(), 0)
	assert_gt(sim.fighters[0].percent, 0, "from behind")
	sim = _sim(200, 220)
	for k in 14:
		_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.GRAB) if k == 4 else N)
	assert_eq(sim.fighters[0].state, S.HELD, "a grab beats it")


func test_the_counter_stops_an_axe() -> void:
	var sim := _sim(200, 290, "", "chief")
	var seen: Array[Dictionary] = []
	for k in 90:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 12 else N, 1, _in(SP) if k == 0 else N))
	assert_eq(_of(seen, "counter").size(), 1)
	assert_eq(_of(seen, "shot_hit").size(), 1)
	assert_eq(sim.fighters[0].percent, 0)


## Off the left end, `out` px from the edge and `down` px under it, facing the stage.
func _off(stage: String, out: int, down: int, side := 0) -> Sim:
	var sim := _sim(200, 240, stage)
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
	f.y = sim.stage.floor_y + down * SUB
	f.facing = sim.stage.ledge_side(side)
	f.ground = -1
	f.state = S.AIR
	return sim


func test_the_line_brings_him_home_on_every_stage() -> void:
	for id: String in ["", "colosseum", "fjord", "temple", "castle", "pyramid"]:
		for side in 2:
			var home := 0
			var bites := {}
			for out in range(12, 70, 12):
				for down in range(20, 110, 10):
					var sim := _off(id, out, down, side)
					var f: Fighter = sim.fighters[0]
					_step(sim, _in(SP, 0, -127), 1)
					for k in 130:
						if f.line != Fighter.Line.NONE:
							bites[f.line] = true
						if f.state == S.LEDGE_HANG or f.lives < 99:
							break
						_step(sim)
					home += int(f.state == S.LEDGE_HANG)
			gut.p("%s side %d: home from %d of 45 places" % [id, side, home])
			assert_gt(home, 12, "%s, side %d" % [id, side])
			assert_eq(bites.size(), 2, "%s: both the ledge and the wall: %s" % [id, bites])


## On the causeway there is no ledge: the climb ends standing on the floor, 20 px in.
func test_the_line_on_the_causeway() -> void:
	var stood := 0
	for out in range(12, 60, 10):
		for down in range(20, 100, 10):
			var sim := _off("causeway", out, down)
			var f: Fighter = sim.fighters[0]
			_step(sim, _in(SP, 0, -127), 1)
			var bit := false
			for k in 130:
				bit = bit or f.line == Fighter.Line.EDGE
				_step(sim)
			if bit:
				assert_eq(f.ground, 0)
				assert_almost_eq(f.x, sim.stage.floor_left + 20 * SUB, SUB)
				stood += 1
	assert_gt(stood, 2)


func test_over_the_edge_with_a_chop_and_letting_go() -> void:
	var sim := _off("", 40, 80)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, -127), 1)
	assert_true(_until(sim, "haul"))
	var over := false
	for k in 60:
		_step(sim, _in(InputFrame.ATTACK) if k % 2 == 0 else N)
		over = over or f.move == _id(sim, "over")
	assert_true(over)
	assert_eq(f.ground, 0)
	sim = _off("", 40, 80)
	f = sim.fighters[0]
	_step(sim, _in(SP, 0, -127), 1)
	assert_true(_until(sim, "haul"))
	_step(sim, N, 6)
	_step(sim, _in(InputFrame.JUMP), 1)
	assert_eq(f.state, S.HELPLESS)
	assert_lt(f.vy, 0)


func test_a_miss_leaves_him_helpless_and_a_hit_gives_it_back() -> void:
	var sim := _off("", 120, 0)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, -127 * 0, -127), 1)
	for k in 40:
		_step(sim)
	assert_eq(f.state, S.HELPLESS)
	assert_false(f.has_up_special())
	f.take_hit(20000, 4500, 2, 1, 3)
	assert_true(f.has_up_special())


## Every button at random, two Warchiefs among four: loading any earlier state and playing on gives the same match.
func test_rollback_and_mirror_safe() -> void:
	var rng := RandomNumberGenerator.new()
	for m in 4:
		rng.seed = 100 + m
		var sim := Sim.new(4, m, 99, Tuning.new(), null, ["chief", "chief", "ronin", "knight"], ["", "causeway"][m % 2])
		sim.start_left = 0
		var script: Array[PackedInt32Array] = []
		var held := PackedInt32Array([N, N, N, N])
		var states: Array[PackedInt64Array] = []
		var sums := PackedInt64Array()
		var seen := {}
		for k in 1500:
			for i in 4:
				if rng.randi() % 9 == 0:
					held[i] = _in([0, SP, SP, SP, InputFrame.SMASH, InputFrame.ATTACK, InputFrame.JUMP, InputFrame.SHIELD, InputFrame.GRAB][rng.randi() % 9],
						[-127, 0, 0, 60, 127][rng.randi() % 5], [-127, 0, 0, 127][rng.randi() % 4])
			script.append(held.duplicate())
			states.append(sim.save_state())
			sim.step(script[k])
			sums.append(sim.checksum())
			for e in sim.events:
				seen[e.type] = seen.get(e.type, 0) + 1
			for f in sim.fighters:
				assert(f.state != S.SPECIAL or f.move >= 16)
		for back in 40:
			var at: int = rng.randi() % 1400
			sim.load_state(states[at])
			for k in range(at, at + 60):
				sim.step(script[k])
			if sim.checksum() != sums[at + 59]:
				fail_test("match %d differs after going back to %d" % [m, at])
				return
		gut.p("match %d: %s" % [m, seen])
	pass_test("same")
