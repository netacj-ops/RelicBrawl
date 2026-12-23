extends GutTest
## The Shaolin's Golden Whirl (redesigns/shaolin/NEUTRAL_B_TORNADO.md): gathered by holding, steered, lifted by presses, five a
## life. The numbers come from content/moves/staff.json and this file says what must stay true of them.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const SH := InputFrame.SHIELD


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", foe]), stage)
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


func _whirl_sim(px := 200, other := 420, stage := "", foe := "gladiator", charge := 90) -> Sim:
	var sim := _sim(px, other, stage, foe)
	_go(sim, charge)
	return sim


## He is on the last frame of his hold and lets go on the next step.
func _go(sim: Sim, charge: int) -> void:
	var f: Fighter = sim.fighters[0]
	f._start_special(_id(sim, "nspecial"))
	f.state_frame = f._now().hold_at
	f.charge = charge


## Runs until he is out of the special: the frames he whirled, and the events.
func _run(sim: Sim, input := N, other := N, tap := false) -> Dictionary:
	var f: Fighter = sim.fighters[0]
	var out := {"whirl": 0, "seen": [] as Array[Dictionary], "top": f.y, "frames": 0, "after": 0}
	var id: int = f.move
	var at := 0
	while f.state == S.SPECIAL and f.move == id and f.state_frame >= at and out.frames < 700:
		at = f.state_frame
		out.seen.append_array(_step(sim, (input | SP) if tap and out.frames % 6 == 0 else input, 1, other))
		out.frames += 1
		out.whirl += int(f.whirling())
		out.after += int(f.state == S.SPECIAL and f.state_frame > f._now().whirl_to)
		out.top = mini(out.top, f.y)
	return out


func _sum(seen: Array[Dictionary]) -> int:
	var d := 0
	for e in _of(seen, "hit"):
		d += int(e.damage)
	return d


func _dealt(v: int) -> int:  # as the file says it: without the fresh move's and the duel's share, tenths of a %
	return roundi(v / 126.0)


## Three small blows and the last one let go at once, seven and a harder one when it is full: about 8 % and 16 %.
func test_a_foe_in_it_stays_and_is_thrown_up_and_out() -> void:
	for row: Array in [[0, 4, 85], [90, 8, 165]]:
		for dir: int in [1, -1]:
			for foe: String in Sim.fighter_list():
				var sim := _whirl_sim(284 if dir == -1 else 196, 280 if dir == -1 else 200, "", foe, row[0])
				sim.fighters[0].facing = dir
				var got := _run(sim)
				var at := "%s, held %d, way %d" % [foe, row[0], dir]
				assert_eq(_of(got.seen, "hit").size(), row[1], at)
				assert_eq(_dealt(_sum(got.seen)), row[2], at)
				var last: Dictionary = _of(got.seen, "hit")[-1]
				assert_between(int(last.angle) if int(last.angle) < 9000 else 18000 - int(last.angle), 5000, 6000, at + ": up and out")
				assert_gt(sim.fighters[0].x * dir, (284 if dir == -1 else 196) * SUB * dir, at + ": it travels")


## With his aura (from 170 %) its small blows hold everybody as they do without it; only the last one is doubled.
func test_the_aura_doubles_the_last_blow_alone() -> void:
	for foe: String in Sim.fighter_list():
		var kbs := []
		for aura: bool in [false, true]:
			var sim := _whirl_sim(200, 225, "", foe)
			sim.fighters[0].percent = 175000
			if not aura:
				sim.fighters[0]._t.aura_from = 0
			kbs.append(_of(_run(sim).seen, "hit").map(func(e: Dictionary) -> int: return e.kb))
		var small: Array = kbs[1].slice(0, -1)
		assert_gt(small.size(), 5, "%s: he is held to the end: %s" % [foe, kbs])
		assert_eq(small, kbs[0].slice(0, -1), "%s: the small blows" % foe)
		if not kbs[0].is_empty() and not kbs[1].is_empty():
			assert_almost_eq(float(kbs[1][-1]), kbs[0][-1] * 2.0, 2.0, "%s: the last" % foe)


func test_it_carries_two_foes_at_once() -> void:
	var sim := Sim.new(3, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", "gladiator", "huscarl"]))
	sim.start_left = 0
	for i in 3:
		sim.fighters[i].spawn(0, 0)
		sim.fighters[i].x = [196, 204, 188][i] * SUB
		sim.fighters[i].y = sim.stage.floor_y
		sim.fighters[i].ground = 0
		sim.fighters[i].state = S.IDLE
	_go(sim, 90)
	var hits := {1: 0, 2: 0}
	for k in 260:
		sim.step(PackedInt32Array([N, N, N]))
		for e in _of(sim.events, "hit"):
			hits[e.target] += 1
	assert_eq(hits, {1: 8, 2: 8})


## Steering out he is free after two blows against its way, after four or five along with it: a full one has eight.
func test_a_foe_can_steer_out_of_it() -> void:
	for foe: String in ["gladiator", "knight", "ronin"]:
		for way: int in [1, -1]:
			var sim := _whirl_sim(196, 200, "", foe)
			var n := 0
			for k in 160:
				n += _of(_step(sim, N, 1, _in(0, 127 * way) if n > 0 else N), "hit").size()
			gut.p("%s %d: %d blows" % [foe, way, n])
			assert_between(n, 2, 5, "%s, %d" % [foe, way])


func test_the_gathering_ends_by_itself_and_is_lost_by_shield_roll_and_a_blow() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	var held := 0
	while not f.whirling() and held < 400:
		_step(sim, _in(SP))
		held += 1
	assert_eq(held, 11 + f._now().hold_max, "90 frames to full, and two seconds more")
	assert_eq(f.charges, Fighter.CHARGES - 1)
	for how: String in ["shield", "roll", "air", "blow"]:
		sim = _sim(200, 222 if how == "blow" else 420)
		f = sim.fighters[0]
		if how == "air":
			f.y -= 120 * SUB
			f.ground = -1
			f.state = S.AIR
		_step(sim, _in(SP), 40)
		assert_eq(f.state, S.SPECIAL)
		if how == "blow":
			sim.fighters[1]._start_attack(Moves.id_of("jab1"), -1)
			_step(sim, _in(SP), 12)
			assert_gt(f.percent, 0)
		else:
			_step(sim, _in(SP | SH, 127 if how == "roll" else 0), 3)
		assert_ne(f.state, S.SPECIAL, how)
		assert_eq(f.charges, Fighter.CHARGES, how + ": costs nothing")
		_step(sim, N, 90)
		_step(sim, _in(SP), 12)
		assert_between(f.charge, 1, 5, how + ": he begins again")


func test_five_a_life_then_a_short_gesture() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	for n in 5:
		assert_eq(f.charges, 5 - n)
		f.x = 200 * SUB
		f.facing = 1
		_step(sim, _in(SP))
		_step(sim, N, 200)
	assert_eq([f.charges, f.state], [0, S.IDLE])
	for up: int in [0, 100]:
		f.y -= up * SUB
		if up > 0:
			f.ground = -1
			f.state = S.AIR
		_step(sim, _in(SP))
		assert_eq(f.move, _id(sim, "spent"))
		_step(sim, _in(SP), 26)
		assert_ne(f.state, S.SPECIAL)
		assert_ne(f.state, S.HELPLESS)
		assert_eq(f.charges, 0)
		_step(sim, N, 60)
	f.y = (sim.stage.blast_bottom / SUB + 20) * SUB
	f.x = 0
	f.ground = -1
	f.state = S.AIR
	_step(sim)
	assert_eq(f.charges, 5, "a new life")


## Four presses lift him less than his own height each time he whirls, on a floor or not, and add 16 frames, no more.
func test_presses_lift_him_a_little_and_never_for_ever() -> void:
	for charge: int in [0, 90]:
		var plain := _run(_whirl_sim(200, 100, "", "gladiator", charge))
		var sim := _whirl_sim(200, 100, "", "gladiator", charge)
		var high := _run(sim, N, N, true)
		var rose: int = (sim.stage.floor_y - high.top) / SUB
		gut.p("held %d: %d frames, %d with four presses, %d px up; open for %d" % [charge, plain.whirl, high.whirl, rose, plain.after])
		assert_eq(high.whirl - plain.whirl, 16)
		assert_between(rose, 14, 34)
		assert_between(plain.after, 48, 56, "open for nearly a second")


func test_the_floors_end_holds_him_unless_he_steers_out() -> void:
	for dir: int in [1, -1]:
		for out: bool in [false, true]:
			var sim := _whirl_sim()
			var f: Fighter = sim.fighters[0]
			f.x = (sim.stage.floor_right - 40 * SUB) if dir == 1 else (sim.stage.floor_left + 40 * SUB)
			f.facing = dir
			var left := false
			for k in 86:
				_step(sim, _in(0, 127 * dir) if out else N)
				left = left or f.ground < 0
			assert_eq(left, out, "way %d" % dir)


## Off the stage he comes to an end, does not whirl again before he lands, and his fan still brings him up; at the edge he can take it.
func test_in_the_air_it_is_once_and_the_fan_is_left() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.y -= 160 * SUB
	f.ground = -1
	f.state = S.AIR
	_go(sim, 0)
	var y: int = f.y
	_run(sim)
	assert_eq(f.state, S.AIR, "free, not helpless")
	assert_gt(f.y, y, "it does not rise by itself")
	_step(sim, _in(SP))
	assert_eq(f.state, S.AIR, "no second one")
	assert_true(f.has_up_special())
	for dir: int in [1, -1]:
		sim = _sim()
		f = sim.fighters[0]
		_go(sim, 0)
		f.x = sim.stage.ledge_x(0 if dir == 1 else 1) - dir * 90 * SUB
		f.y = sim.stage.floor_y - 30 * SUB
		f.ground = -1
		f.facing = dir
		for k in 90:
			_step(sim, _in(0, 127 * dir))
			if f.state == S.LEDGE_HANG:
				break
		assert_eq(f.state, S.LEDGE_HANG, "way %d" % dir)


func test_nobody_is_carried_out_for_ever() -> void:
	for dir: int in [1, -1]:
		var sim := _whirl_sim()
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		var end: int = sim.stage.floor_right if dir == 1 else sim.stage.floor_left
		f.x = end - dir * 50 * SUB
		f.facing = dir
		g.x = f.x + dir * 6 * SUB
		var far := 0
		for k in 160:
			_step(sim, _in(0, 127 * dir))
			if g.state == S.HITSTUN:
				far = maxi(far, (g.x - end) * dir / SUB)
		gut.p("carried %d px out" % far)
		assert_lt(far, 45)


func test_starting_in_the_air_it_goes_on_over_a_landing() -> void:
	var sim := _sim(200, 100)
	var f: Fighter = sim.fighters[0]
	f.y -= 20 * SUB
	f.ground = -1
	f.state = S.AIR
	_go(sim, 90)
	var got := _run(sim)
	assert_eq(f.ground, 0)
	assert_eq(f.air_used, 0, "landed: he has it again")
	assert_between(got.after, 48, 56, "the end is not cut short")


## A full shield holds against a full whirl; nobody behind it is dragged, and he ends past it.
func test_a_shield_holds_and_he_slides_past() -> void:
	for charge: int in [0, 90]:
		var sim := _whirl_sim(196, 224, "", "gladiator", charge)
		var g: Fighter = sim.fighters[1]
		g.state = S.SHIELD
		var from: int = g.x
		var broke := false
		for k in 170:
			_step(sim, N, 1, _in(SH))
			broke = broke or g.state == S.SHIELD_BREAK
		gut.p("held %d: shield %d of %d, moved %d px, he is %d past" % [charge, g.shield_hp, g._t.shield_max, (g.x - from) / SUB, (sim.fighters[0].x - g.x) / SUB])
		assert_false(broke)
		assert_eq(g.percent, 0)
		assert_gt(sim.fighters[0].x, g.x)


func test_a_blow_in_the_whirl_ends_it_and_frees_whom_it_held() -> void:
	var sim := _whirl_sim(150, 190)
	var f: Fighter = sim.fighters[0]
	sim.fighters[1]._start_attack(Moves.id_of("fsmash"), -1)
	sim.fighters[1].state_frame = sim.fighters[1]._now().hitboxes[0].first - 5
	for k in 60:
		_step(sim)
		if f.percent > 0:
			break
	assert_gt(f.percent, 0, "a smash reaches farther than his strips")
	assert_false(f.whirling())
	assert_eq(f.charges, 4, "it had started")


## A thrown axe is struck down by his strips as by any other blow (Sim._clank_shots), and he whirls on.
func test_a_thrown_axe_is_struck_down() -> void:
	var sim := _whirl_sim(110, 330, "", "chief")
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	g._start_special(g._moves.names.find("nspecial"))
	var clanks := 0
	for k in 50:
		clanks += _of(_step(sim), "shot_clank").size()
	assert_eq([clanks, f.percent, f.whirling()], [1, 0, true])


## The last blow of a full one: from the middle of the floor it finishes nobody under 130 %.
func test_it_seldom_finishes_early() -> void:
	var first := {}
	for foe: String in Sim.fighter_list():
		for p in range(60, 301, 10):
			var sim := _whirl_sim(236, 240, "", foe)
			sim.fighters[1].percent = p * 1000
			_run(sim)
			_step(sim, N, 200)
			if sim.fighters[1].lives < 99:
				first[foe] = p
				break
	gut.p("finishes from: %s" % first)
	for foe: String in first:
		assert_gte(first[foe], 130, foe)


## The match's launch rate does not loosen it, and a thin platform is no way down for whom it holds.
func test_it_holds_him_at_every_launch_rate() -> void:
	for rate: int in [50, 200]:
		var sim := _whirl_sim(196, 200)
		for f in sim.fighters:
			f._t.launch_rate = rate
		assert_eq(_of(_run(sim).seen, "hit").size(), 8, "%d %%" % rate)


func test_shield_in_the_air_leaves_him_the_whirl() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.y -= 150 * SUB
	f.ground = -1
	f.state = S.AIR
	_step(sim, _in(SP), 20)
	_step(sim, _in(SP | SH))
	assert_eq([f.air_used & 1, f.charges, f.state == S.SPECIAL], [0, 5, false])


## Every start of a whirl, played from a saved state in between, comes out the same: charges, lifts and whom it drags are in it.
func test_a_rewind_gives_the_same_whirl() -> void:
	for back: int in [1, 7]:
		var sim := _whirl_sim(150, 190)
		var again := _sim()
		for k in 180:
			var inputs := PackedInt32Array([_in(SP if k % 9 == 0 else 0, [127, 0, -127][k / 30 % 3]), _in(0, 60 if k % 40 > 30 else 0)])
			var guess := PackedInt32Array([_in(0, -127), N])
			again.load_state(sim.save_state())
			for n in back:
				again.step(guess)
			again.load_state(sim.save_state())
			again.step(inputs)
			sim.step(inputs)
			if again.checksum() != sim.checksum():
				fail_test("apart at %d" % k)
				return
	for field: StringName in [&"charges", &"lifts"]:
		var sim := _sim()
		var was: int = sim.checksum()
		sim.fighters[0].set(field, 3)
		assert_ne(sim.checksum(), was, field)

