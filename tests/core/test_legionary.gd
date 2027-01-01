extends GutTest
## The Legionary (content/moves/pilum_scutum.json): his jabs and steps, the caltrops, the javelin, the wheel, the testudo and the
## order in which his standards wake.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "legionary"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at 200 px, the other one `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 30, foe := "knight") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
	sim.start_left = 0
	for i in 2:
		_put(sim, i, 200 + i * gap, 0)
		sim.fighters[i].facing = 1 - 2 * i
	return sim


func _put(sim: Sim, i: int, x: int, up: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.spawn(0, 0)
	f.x = x * SUB
	f.y = sim.stage.floor_y - up * SUB
	f.ground = 0 if up == 0 else -1
	f.state = S.IDLE if up == 0 else S.AIR


func _step(sim: Sim, mine: int, frames: int, his := N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, his]))
		out.append_array(sim.events)
	return out


func _of(seen: Array[Dictionary], type: String) -> int:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type).size()


func _hits(seen: Array[Dictionary]) -> int:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0).size()


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


## He stands in `move` from its first frame.
func _begin(sim: Sim, move: String) -> Fighter:
	var f: Fighter = sim.fighters[0]
	f._start_attack(Moves.id_of(move), 1)
	return f


## What he deals, tenths of a %, before the 1v1 x1.2; a fresh move has 5 % more.
func _dealt(sim: Sim) -> int:
	return roundi(sim.fighters[1].percent / 120.0)


func test_his_file_is_good() -> void:
	assert_eq(Moves.from_file("res://content/moves/pilum_scutum.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 105)
	assert_true(WHO in Sim.fighter_list(), "he can be picked")


func test_his_three_jabs_all_land_on_everybody() -> void:
	for foe in Sim.fighter_list():
		for gap: int in [22, 35]:
			var sim := _sim(gap, foe)
			var seen: Array[Dictionary] = []
			for n in 60:
				seen.append_array(_step(sim, _in(AT) if n % 2 == 0 and n < 44 else N, 1))
			assert_eq(_hits(seen), 3, "%s at %d" % [foe, gap])


func test_the_steps_are_his_own_way() -> void:
	var sim := _sim(300)
	var f := _begin(sim, "jab2")
	var x: int = f.x
	_step(sim, N, 10)
	assert_almost_eq(f.x - x, 6 * SUB, 8)
	sim = _sim(300)
	f = _begin(sim, "fsmash")
	x = f.x
	_step(sim, N, 45)
	assert_almost_eq(f.x - x, 8 * SUB, 8)
	sim = _sim(300)
	f = _begin(sim, "usmash")
	var top := 0
	for n in 40:
		_step(sim, N, 1)
		top = maxi(top, sim.stage.floor_y - f.y)
		assert_eq(f.ground, 0)
	assert_almost_eq(top, 10 * SUB, SUB / 4)
	assert_eq(f.y, sim.stage.floor_y)


func test_over_the_wall_strikes_twice() -> void:
	for foe in Sim.fighter_list():
		var sim := _sim(24, foe)
		_begin(sim, "fsmash")
		assert_eq(_hits(_step(sim, N, 60)), 2, foe)


func test_the_up_tilt_comes_again_but_not_for_ever() -> void:
	for percent: int in [0, 60000]:
		var sim := _sim(16)
		sim.fighters[1].percent = percent
		var links := 0
		for n in 8:
			_begin(sim, "utilt")
			var had: int = sim.fighters[1].percent
			for k in 28:
				_step(sim, N, 1)
			if sim.fighters[1].percent == had or sim.fighters[1].state != S.HITSTUN and sim.fighters[1].state != S.TUMBLE:
				break
			links += 1
		assert_lt(links, 4, "at %d %%" % (percent / 1000))


func test_the_caltrops_wait_for_one_foot() -> void:
	var sim := _sim(120)
	var f := _begin(sim, "dtilt")
	var seen := _step(sim, N, 40)
	assert_eq(_of(seen, "caltrops"), 1)
	assert_almost_eq(f.hook_x, (200 + 47) * SUB, SUB)
	assert_eq(f.hook_y, sim.stage.floor_y)
	f.x = f.hook_x
	assert_eq(_of(_step(sim, N, 3), "caltrops_hit"), 0, "never his own foot")
	f.x = 200 * SUB
	var had := _dealt(sim)
	seen = _step(sim, N, 60, _in(0, -127))
	assert_eq(_of(seen, "caltrops_hit"), 1)
	assert_eq(_dealt(sim) - had, 20)
	assert_true(_of(seen, "damage") == 1 and seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 0), "and it is his doing")
	assert_eq(f.resting, 0, "gone with it")
	_put(sim, 1, 247, 40)  # one who comes down on them after their time
	_begin(sim, "dtilt")
	_step(sim, N, 20)
	var other: Fighter = sim.fighters[1]
	other.percent = 0
	_put(sim, 1, 400, 0)
	_step(sim, N, 160)
	_put(sim, 1, 247, 0)
	assert_eq(_of(_step(sim, N, 20), "caltrops_hit"), 0, "they do not stay")


## His hand strikes on the very frame it lets go of them: the freeze holds him on that frame.
func test_a_blow_on_the_frame_of_the_throw_throws_once() -> void:
	var sim := _sim(300)
	var f := _begin(sim, "dtilt")
	while f.state_frame < 8:
		_step(sim, N, 1)
	_put(sim, 1, 235, 0)
	var seen := _step(sim, N, 1)
	assert_eq(_hits(seen), 1)
	assert_eq(f.state_frame, 9)
	assert_eq(_of(seen, "caltrops") + _of(_step(sim, N, 20), "caltrops"), 1)


func test_a_roll_passes_the_caltrops_and_they_fall_off_an_edge() -> void:
	var sim := _sim(84)
	_begin(sim, "dtilt")
	_step(sim, N, 20)
	var g: Fighter = sim.fighters[1]
	g._enter(S.ROLL_F)
	assert_eq(_of(_step(sim, N, 12), "caltrops_hit"), 0)
	sim = _sim(-150)
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_right - 20 * SUB
	_begin(sim, "dtilt")
	_step(sim, N, 14)
	assert_gt(f.hook_y, sim.stage.floor_y)
	_step(sim, N, 100)
	assert_eq(f.resting, 0, "past the lower line")


## Throws after `held` frames; the events until it is back.
func _throw(sim: Sim, held: int, his := N) -> Array[Dictionary]:
	var out := _step(sim, _in(SP), held, his)
	out.append_array(_step(sim, N, 110, his))
	return out


func test_the_javelin_taps_and_skewers() -> void:
	var sim := _sim(90)
	assert_eq(_hits(_throw(sim, 1)), 1)
	assert_eq(_dealt(sim), 84)
	sim = _sim(90)
	sim.fighters[0].x = 60 * SUB
	sim.fighters[1].x = 160 * SUB
	var g: Fighter = sim.fighters[1]
	var seen := _throw(sim, 90)
	assert_eq(_hits(seen), 2, "through him, and flung off")
	assert_eq(_dealt(sim), 252)
	assert_eq(_of(seen, "ko"), 0)


func test_the_javelin_bears_nobody_over_the_edge() -> void:
	for dir: int in [1, -1]:
		var sim := _sim(40)
		var end: int = sim.stage.floor_right if dir > 0 else sim.stage.deck_left()
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		f.facing = dir
		f.x = end - dir * 90 * SUB
		g.x = end - dir * 40 * SUB
		var borne := false
		_step(sim, _in(SP), 80)
		for n in 60:
			_step(sim, N, 1)
			if f.shot != 0 and f._moves.names[f.shot] == "pilum_on" and f.shot_left > 0 and f.shot_age < 18:
				borne = true
				assert_true((end - g.x) * dir >= 0, "at %d" % n)
		assert_true(borne)


func test_the_javelin_waits_for_the_button_and_a_shield_ends_it() -> void:
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 200)
	assert_eq(f.state_frame, 12)
	assert_eq(f.charge, 50)
	_step(sim, _in(SP | InputFrame.SHIELD), 3)
	assert_eq(f.state, S.SHIELD)
	assert_eq(f.shot, 0)


func test_the_wheel_on_the_ground_and_in_the_air() -> void:
	for held: int in [1, 80]:
		var sim := _sim(24)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, -127), held)
		var seen := _step(sim, N, 100)
		assert_between(_dealt(sim), 90 if held == 1 else 190, 110 if held == 1 else 240, "held %d" % held)
		assert_eq(f.ground, 0)
	var air := _sim(20)
	for i in 2:
		_put(air, i, 200 + 20 * i, 60)
		air.fighters[i].facing = 1 - 2 * i
	var y: int = air.fighters[0].y
	var top: int = y
	_step(air, _in(SP, 0, -127), 1)
	for n in 45:
		_step(air, N, 1)
		top = mini(top, air.fighters[0].y)
	assert_gt(y - top, 90 * SUB, "his way home")
	assert_between(_dealt(air), 130, 160)
	for n in 60:  # the freeze of its hits is long
		if air.fighters[0].state != S.SPECIAL:
			break
		_step(air, N, 1)
	assert_eq(air.fighters[0].state, S.HELPLESS)


func test_the_full_wheel_walks_and_stops_at_the_edge() -> void:
	var sim := _sim(-150)
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_right - 30 * SUB
	_step(sim, _in(SP, 0, -127), 80)
	_step(sim, _in(0, 127), 45)
	assert_eq(f.x, sim.stage.floor_right)
	assert_eq(f.ground, 0)


## The knight strikes him with `move` from the side `side` while he holds his shields up.
func _struck(sim: Sim, move: String, side: int) -> Array[Dictionary]:
	var g: Fighter = sim.fighters[1]
	g.x = sim.fighters[0].x + side * 26 * SUB
	g._start_attack(Moves.id_of(move), -side)
	return _step(sim, _in(SP, 0, 127), g._now().len + 20)


func test_the_testudo_stops_every_side_then_breaks() -> void:
	for side: int in [1, -1]:
		var sim := _sim(26)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, 127), 10)
		assert_true(f.walled())
		assert_gt(_of(_struck(sim, "ftilt", side), "wall"), 0)
		assert_eq(f.percent, 0)
		assert_gt(f.caught, 100)
		assert_eq(_doing(f), "dspecial")
	var sim := _sim(26)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 127), 10)
	f.caught = 255
	_struck(sim, "ftilt", 1)
	assert_eq(_doing(f), "testudo_broken")


func test_the_testudo_marches_and_bursts() -> void:
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 127), 10)
	var x: int = f.x
	_step(sim, _in(SP, 127, 0), 40)
	assert_gt(f.x - x, 30 * SUB)
	f.caught = 200
	sim.fighters[1].x = f.x + 30 * SUB
	_step(sim, N, 30)
	assert_eq(_dealt(sim), 210)


func test_a_grab_goes_through_the_testudo() -> void:
	var sim := _sim(24)
	_step(sim, _in(SP, 0, 127), 10)
	_step(sim, _in(SP, 0, 127), 1, _in(InputFrame.GRAB))
	_step(sim, _in(SP, 0, 127), 12)
	assert_eq(sim.fighters[0].state, S.HELD)


func test_the_testudo_drops_from_the_air() -> void:
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_put(sim, 0, 200, 90)
	_step(sim, _in(SP, 0, 127), 1)
	_step(sim, N, 26)
	assert_eq(f.ground, 0)
	assert_eq(_doing(f), "testudo_land")


## He comes down in his shields, `gap` px beside the other, and has just landed.
func _dropped(gap: int, keep := N, late := -1) -> Sim:
	var sim := _sim(300)
	_put(sim, 0, 200, 90)
	_put(sim, 1, 200 + gap, 0)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 127), 1)
	for k in 60:
		if _doing(f) == "testudo_land":
			break
		_step(sim, _in(SP) if f.y > sim.stage.floor_y - late * SUB and f.state_frame >= 9 else keep, 1)
	assert_eq(_doing(f), "testudo_land")
	return sim


func test_the_shields_stay_locked_after_the_drop_until_he_presses_again() -> void:
	for keep: int in [N, _in(SP)]:  # let go of, or kept down all the time: no press
		var sim := _dropped(300, keep)
		var f: Fighter = sim.fighters[0]
		var x: int = f.x
		var held := 0
		var open := 0
		for k in 73:
			held += int(_doing(f) == "testudo_land" and f.walled())
			open += int(_doing(f) == "testudo_open")
			assert_ne(_doing(f), "testudo_burst")
			_step(sim, _in(0 if keep == N else SP, 127), 1)
		assert_between(held, 49, 51)
		assert_between(open, 23, 25)
		assert_eq(f.x, x, "he stands")
	for at: int in [2, 20, 40]:
		var sim := _dropped(300, _in(SP))
		var f: Fighter = sim.fighters[0]
		_step(sim, N, at - 1)
		_step(sim, _in(SP), 1)
		var burst := 0
		for k in 12:
			if _doing(f) != "testudo_burst":
				burst += 1
				_step(sim, N, 1)
		assert_eq(_doing(f), "testudo_burst", "pressed %d after he landed" % at)
		assert_between(at + burst, maxi(at, 7), maxi(at, 8) + 2)


func test_a_press_just_before_he_lands_bursts_too() -> void:
	var sim := _dropped(300, N, 40)  # four or five ticks of his fall
	_step(sim, N, 9)
	assert_eq(_doing(sim.fighters[0]), "testudo_burst")


func test_the_landing_wall_is_the_testudos() -> void:
	var sim := _dropped(300)
	var f: Fighter = sim.fighters[0]
	_put(sim, 1, 226, 0)
	sim.fighters[1].facing = -1
	sim.fighters[1]._start_attack(Moves.id_of("ftilt"), -1)
	assert_gt(_of(_step(sim, N, 24), "wall"), 0)
	assert_eq(f.percent, 0)
	assert_gt(f.caught, 100)
	var took: int = f.caught
	_step(sim, _in(SP), 1)
	_step(sim, N, 2)
	assert_eq(_doing(f), "testudo_burst")
	assert_eq(f.caught, took, "the burst deals what it took")
	sim = _dropped(300)
	f = sim.fighters[0]
	_put(sim, 1, 226, 0)
	f.caught = 255
	sim.fighters[1]._start_attack(Moves.id_of("ftilt"), -1)
	_step(sim, N, 20)
	assert_eq(_doing(f), "testudo_broken")
	sim = _dropped(300)
	_put(sim, 1, 224, 0)
	sim.fighters[1].facing = -1
	_step(sim, N, 1, _in(InputFrame.GRAB))
	_step(sim, N, 12)
	assert_eq(sim.fighters[0].state, S.HELD)


## How often the drop and the burst hit as one: every place under him, the burst as early as it goes, a foe of middle weight.
## Too sure would be a kill he cannot answer.
func test_the_drop_and_the_burst() -> void:
	for percent: int in [0, 40, 80, 120]:
		var hit := 0
		var both := 0
		var killed := 0
		for gap in range(-26, 27, 2):
			var sim := _sim(300, "gladiator")
			var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2 / SUB
			_put(sim, 0, middle, 90)
			_put(sim, 1, middle + gap, 0)
			var f: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			var lives: int = g.lives
			_step(sim, _in(SP, 0, 127), 1)
			var free := false
			var struck := 0
			for k in 160:
				var was: int = f.state_frame
				var flies: bool = g.stun > 0
				var seen := _step(sim, _in(SP) if _doing(f) == "testudo_land" and was % 2 == 1 else N, 1)
				if _hits(seen) > 0:
					struck += 1
					if struck == 1:
						hit += 1
					elif struck == 2 and not free:
						both += 1
				elif struck == 1 and g.stun <= 0 and g.hitlag <= 0:
					free = true
				if g.lives < lives:
					killed += int(struck > 1 and flies)
					break
		gut.p("COMBO at %d %%: the drop hit %d of 27, the burst with it %d, killed %d" % [percent, hit, both, killed])
		if percent == 0:
			assert_eq(killed, 0)


func test_a_beast_that_strikes_wakes_the_next() -> void:
	var sim := _sim(30)
	var f: Fighter = sim.fighters[0]
	for turn: Array in [["wolf", 50, 80], ["boar", 40, 120], ["horse", 60, 150], ["minotaur", 50, 280], ["wolf", 50, 80]]:
		for gap: int in [390, turn[1]]:
			_step(sim, N, 60)
			_put(sim, 1, 110 + gap, 0)
			f.x = 110 * SUB  # the horse needs the floor before him
			f.facing = 1
			sim.fighters[1].percent = 0
			_step(sim, _in(SP, 127), 1)
			assert_eq(_doing(f), turn[0], "a miss keeps it")
			_step(sim, N, 45 if gap != turn[1] else 85)
		assert_between(_dealt(sim), int(turn[2]) * 9 / 10, int(turn[2]) * 11 / 10, turn[0])
	assert_eq(f.charges, Fighter.CHARGES - 1)
	f.ko(Vector2i(200, 100))
	assert_eq(f.charges, Fighter.CHARGES, "a lost life: the wolf again")


## With three fighters one wolf can strike the first and catch the second.
func test_a_use_that_struck_and_caught_wakes_one_beast() -> void:
	var sim := _sim(80)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 127), 1)
	assert_eq(_doing(f), "wolf")
	f.wake()
	sim._catch(0, 1)
	assert_eq(f.charges, Fighter.CHARGES - 1)


func test_the_wolf_drags_him_back_to_the_blade() -> void:
	var sim := _sim(80)
	var seen := _step(sim, _in(SP, 127), 1)
	var far := 0
	for k in 60:
		seen.append_array(_step(sim, N, 1))
		if sim.fighters[1].state == S.HELD:
			far = maxi(far, sim.fighters[1].x)
		elif far > 0:
			break
	assert_gt(far - sim.fighters[1].x, 25 * SUB)
	assert_true(_of(seen, "damage") == 1 and seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 0), "the bite is his doing")


func test_a_shield_stops_the_wolf_and_not_the_minotaur() -> void:
	for beast in [0, 3]:
		var sim := _sim(56)
		sim.fighters[0].charges = Fighter.CHARGES - beast
		_step(sim, _in(SP, 127), 1, _in(InputFrame.SHIELD))
		var seen := _step(sim, N, 75, _in(InputFrame.SHIELD))
		assert_eq(_of(seen, "grab"), 1 if beast == 3 else 0)


func test_the_minotaur_carries_nobody_over_the_edge() -> void:
	var sim := _sim(56)
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_right - 80 * SUB
	sim.fighters[1].x = f.x + 56 * SUB
	f.charges = Fighter.CHARGES - 3
	_step(sim, _in(SP, 127), 1)
	var held := 0
	for k in 80:
		_step(sim, N, 1)
		if sim.fighters[1].state == S.HELD:
			held += 1
			assert_between(sim.fighters[1].x, sim.stage.floor_left, sim.stage.floor_right)
	assert_gt(held, 30)


## The beast's drawing hangs on the one it holds. So he goes on from where he was caught, and near an edge the whole way is as much
## shorter as the floor lacks: else it would jump ahead to lift him and back to slam him.
func test_the_minotaur_goes_on_from_where_it_caught_him() -> void:
	for room: int in [300, 64]:
		for gap: int in [30, 45, 60]:
			var sim := _sim(gap)
			var f: Fighter = sim.fighters[0]
			var foe: Fighter = sim.fighters[1]
			f.x = sim.stage.floor_right - room * SUB
			foe.x = f.x + gap * SUB
			f.charges = Fighter.CHARGES - 3
			_step(sim, _in(SP, 127), 1)
			var at := {}
			var was: int = foe.x
			for k in 110:
				_step(sim, N, 1)
				if foe.state == S.HELD:
					at[f.state_frame] = (foe.x - f.x) / SUB
					if f.state_frame <= 20:
						assert_gte(foe.x, was, "%d px off, %d before the edge, frame %d: never back" % [gap, room, f.state_frame])
				was = foe.x
			assert_true(at.has(28), "%d px off: caught" % gap)
			if at.has(28):
				assert_gte(int(at[4]), mini(maxi(42, gap + 11), room - 1), "%d px off: a step on" % gap)
				assert_almost_eq(int(at[20]), mini(84, room), 1)
				assert_almost_eq(int(at[28]), 51 + mini(0, room - 84), 1, "overhead")


## Off the stage there is no floor to keep to: caught in the air out there, nobody is drawn back through him.
func test_the_minotaur_keeps_him_ahead_past_the_edge() -> void:
	for side: int in [-1, 1]:
		var sim := _sim()
		var end: int = (sim.stage.floor_right if side > 0 else sim.stage.floor_left) / SUB
		_put(sim, 0, end + side * 60, 200)
		_put(sim, 1, end + side * 200, 200)
		var f: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		f.facing = side
		foe.facing = -side
		f.charges = Fighter.CHARGES - 3
		_step(sim, _in(SP, 127 * side), 1)
		_step(sim, N, 24)
		_put(sim, 1, f.x / SUB + side * 40, (sim.stage.floor_y - f.y) / SUB + 1)  # level with him as the grasp opens: a lower one is not caught
		var at := {}
		for k in 110:
			_step(sim, N, 1)
			if foe.state == S.HELD:
				at[f.state_frame] = (foe.x - f.x) * side / SUB
				assert_gt((foe.x - f.x) * side, 0, "side %d, frame %d: ahead of him" % [side, f.state_frame])
		assert_true(at.has(28), "caught")
		if at.has(28):
			assert_almost_eq(int(at[20]), 84, 1)
			assert_almost_eq(int(at[28]), 51, 1, "overhead")


## He at 110 px, `up` px over the floor, and it is the horse's turn.
func _horse(gap: int, up := 0) -> Sim:
	var sim := _sim()
	_put(sim, 0, 110, up)
	_put(sim, 1, 110 + gap, 0)
	sim.fighters[0].charges = Fighter.CHARGES - 2
	return sim


func test_he_rides_a_foe_down_once() -> void:
	var sim := _horse(100)
	var f: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 127), 1)
	seen.append_array(_step(sim, N, 60))
	assert_eq(_hits(seen), 1)
	assert_almost_eq(_dealt(sim), 157, 1)
	assert_gt(f.x, 185 * SUB)  # it brakes as it rams him
	assert_eq(f.ground, 0)


func test_horse_and_boar_throw_clear_whom_they_hit() -> void:
	for turn: Array in [[2, 24], [1, 0]]:  # nobody hangs in front of the rider, nor behind the boar's caller
		for foe: String in ["knight", "shinobi"]:
			var sim := _sim(50, foe)
			_put(sim, 0, 110, 0)
			_put(sim, 1, 160, 0)
			var f: Fighter = sim.fighters[0]
			var g: Fighter = sim.fighters[1]
			f.charges = Fighter.CHARGES - turn[0]
			_step(sim, _in(SP, 127), 1)
			var near := 99999
			var up := 0
			for k in 75:
				_step(sim, N, 1)
				up = maxi(up, sim.stage.floor_y - g.y)
				if g.percent > 0 and _doing(f) != "":
					near = mini(near, (g.x - f.x) * f.facing)
			assert_gt(near, turn[1] * SUB, foe)
			assert_between(near, 0, 200 * SUB, foe)
			assert_gt(up, (25 if turn[0] == 2 else 40) * SUB, foe)


func test_the_up_smash_meets_who_stands_against_him() -> void:
	for foe: String in ["knight", "huscarl"]:
		var sim := _sim(23, foe)
		_step(sim, InputFrame.pack(InputFrame.SMASH, 0, 0, 1), 1)
		assert_gt(_hits(_step(sim, N, 40)), 0, foe)


func test_in_the_air_he_rides_level_and_once() -> void:
	var sim := _horse(390, 90)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 127), 18)
	assert_eq(_doing(f), "horse")
	var y: int = f.y
	_step(sim, N, 28)
	assert_eq(f.y, y)
	_step(sim, N, 13)
	assert_eq(f.state, S.AIR)
	_step(sim, _in(SP, 127), 2)
	assert_ne(_doing(f), "horse")


func test_a_jump_gets_him_off_the_horse() -> void:
	for up: int in [0, 90]:
		var sim := _horse(390, up)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 127), 1)
		_step(sim, N, 24)
		assert_eq(_doing(f), "horse")
		_step(sim, _in(InputFrame.JUMP), 6)
		assert_eq(f.state, S.AIR)
		assert_lt(f.vy, 0)


func test_all_of_it_is_saved() -> void:
	var sim := _sim(60)
	var pads: Array[int] = [_in(AT, 0, 90), N, N, _in(SP), _in(SP), _in(SP, 0, 127), _in(SP, 60, 0), N, _in(SP, 0, -127), N]
	for k in 200:
		_step(sim, pads[(k / 12) % pads.size()], 1, _in(AT if k % 40 < 2 else 0, -127 if k % 80 < 40 else 127))
	var kept := sim.save_state()
	var sums: Array[int] = []
	for round_n in 2:
		sim.load_state(kept)
		for k in range(200, 420):
			_step(sim, pads[(k / 12) % pads.size()], 1, _in(AT if k % 40 < 2 else 0, -127 if k % 80 < 40 else 127))
		sums.append(sim.checksum())
	assert_eq(sums[0], sums[1])


func test_his_throws_all_let_go_and_the_step_stays_on_the_floor() -> void:
	for way: Vector2i in [Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, -127), Vector2i(0, 127)]:
		var sim := _sim(30)
		var f: Fighter = sim.fighters[0]
		for i in 2:
			sim.fighters[i].x += sim.stage.floor_right - 232 * SUB  # the foe two px from the edge
		_step(sim, _in(InputFrame.GRAB), 1)
		_step(sim, N, 16)
		assert_eq(sim.fighters[1].state, S.HELD, "a grab reaches 38 px")
		_step(sim, _in(0, way.x, way.y), 1)
		var seen := _step(sim, N, 50)
		assert_eq(_of(seen, "throw"), 1, str(way))
		assert_eq(f.ground, 0, str(way))


## No animal of his is to be huge, and none is to reach less far than his own blade; the minotaur stands about 1.5 times as tall as he.
func test_his_beasts_are_small_and_still_reach_past_his_blade() -> void:
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/move/fx.json")).fx.lg_beasts
	var spirits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/spirits.json")).spirits
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/legionary/legionary.json"))
	var tall: float = -float(man.anims.idle.rects[0][6]) * float(man.zoom) / 2.0
	assert_between(tall, 40.0, 45.0, "he himself, as the others")
	for name: String in spirits:
		if name.begins_with("lg_"):
			for p: Array in spirits[name].poses:
				assert_lt(float(fx.rects[p[1]][3]) * float(fx.px) / 2.0, tall * (1.75 if name.begins_with("lg_bull") else 1.0), name)
	assert_between(float(fx.rects[int(spirits.lg_bull.poses[1][1])][3]) * float(fx.px) / 2.0 / tall, 1.4, 1.6, "the minotaur")
	var moves := Moves.from_file("res://content/moves/pilum_scutum.json")
	var ahead := func(move: String, beast: bool) -> int:
		return moves.get_move(moves.names.find(move)).hitboxes.reduce(func(far: int, h: Moves.Hitbox) -> int: return maxi(far, maxi(h.x, h.x2) + h.r) if ("spirit" in h.tags) == beast else far, 0)
	var blade: int = maxi(ahead.call("ftilt", false), ahead.call("fsmash", false))
	for beast: String in ["wolf", "boar", "minotaur"]:
		assert_gte(ahead.call(beast, true), blade, beast)
