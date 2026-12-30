extends GutTest
## The Medjay (content/moves/khopesh.json, redesigns/medjay): his file and his four specials: the sun charge, the fist of
## sand, the golden scarab, the golden rain with the sand kick in the air.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at `at` px, `foe` `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, foe := "gladiator", at := 150) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["medjay", foe]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (at + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if (i == 0) == (gap > 0) else -1
	return sim


func _step(sim: Sim, mine: int, frames: int, his := N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, his]))
		out.append_array(sim.events)
	return out


func _of(seen: Array[Dictionary], what: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == what)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func test_his_file_is_good_and_he_is_in_the_game() -> void:
	assert_eq(Moves.from_file("res://content/moves/khopesh.json").errors, PackedStringArray())
	assert_true("medjay" in Sim.fighter_list())
	assert_eq(_sim().fighters[0]._t.weight, 98)


# --- the sun charge ---

func test_the_bar_fills_in_several_goes_and_only_by_holding() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 100)
	var once: int = me.sun_bar()
	assert_between(once, 80, 100)
	_step(sim, N, 60)
	assert_eq([me.sun_bar(), me.state], [once, S.IDLE], "it keeps what it has")
	_step(sim, _in(SP), 100)
	assert_eq(me.sun_bar(), once * 2)
	assert_false(me.powered())


func test_a_full_bar_waits_for_a_press_and_gives_seven_seconds() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP), Fighter.SUN_FULL + 60)
	assert_eq(me.sun_bar(), Fighter.SUN_FULL, "5.6 seconds of holding")
	assert_eq([me.powered(), me.state], [false, S.IDLE], "a held button is no press")
	_step(sim, N, 5)
	_step(sim, _in(SP), 2)
	assert_eq([me.powered(), _doing(me)], [true, "sun_burst"])
	var used := 0
	for k in 100:
		if me.state != S.SPECIAL:
			break
		_step(sim, N, 1)
	assert_eq(me.state, S.IDLE)
	while me.powered() and used < 1000:
		_step(sim, _in(SP) if used == 50 else N, 1)
		used += 1
		if used == 52:
			assert_eq(me.state, S.IDLE, "nothing to gather while it is on")
	assert_almost_eq(used, 420, 2, "7 seconds, the burst not counted")
	assert_eq(me.sun_bar(), 0)


func test_one_hit_empties_the_bar_and_a_blocked_one_does_not() -> void:
	for bar: int in [200, Fighter.SUN_FULL]:
		for shield: bool in [false, true]:
			var sim := _sim(22)
			var me: Fighter = sim.fighters[0]
			me.sleeve_blow = bar
			var mine: int = _in(InputFrame.SHIELD) if shield else N
			_step(sim, mine, 10)
			var seen := _step(sim, mine, 2, _in(InputFrame.ATTACK))
			seen.append_array(_step(sim, mine, 15))
			assert_gt(_of(seen, "shield_hit" if shield else "hit").size(), 0, "it lands")
			assert_eq(me.sun_bar(), bar if shield else 0, "bar %d, shield %s" % [bar, shield])


func test_a_throw_empties_the_bar() -> void:
	var sim := _sim(20)
	var me: Fighter = sim.fighters[0]
	me.sleeve_blow = 200
	var seen := _step(sim, N, 2, _in(InputFrame.GRAB))
	seen.append_array(_step(sim, N, 25))
	seen.append_array(_step(sim, N, 40, _in(0, -100)))
	assert_eq(_of(seen, "throw").size(), 1)
	assert_eq(me.sun_bar(), 0)


## The foe's side of a fight with the power on or off: [the "hit" event of a forward smash, the states he was in, his %].
func _smashed(power: bool) -> Array:
	var sim := _sim(24)
	var me: Fighter = sim.fighters[0]
	me.sleeve_blow = -400 if power else 0
	var states := {}
	var hits: Array[Dictionary] = []
	for k in 60:
		hits.append_array(_of(_step(sim, N, 1, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT) if k < 2 else N), "hit"))
		states[me.state] = true
	return [hits, states, me.percent]


func test_with_the_power_he_takes_double_damage_and_does_not_move() -> void:
	var plain := _smashed(false)
	var sun := _smashed(true)
	assert_eq([plain[0].size(), sun[0].size()], [1, 1])
	assert_eq(sun[2], plain[2] * 2)
	assert_true(plain[1].has(S.TUMBLE) or plain[1].has(S.HITSTUN))
	assert_eq(sun[1].keys(), [S.IDLE], "he just stands there")


func test_with_the_power_a_throw_hurts_him_and_does_not_throw_him() -> void:
	var sim := _sim(20)
	var me: Fighter = sim.fighters[0]
	me.sleeve_blow = -400
	var seen := _step(sim, N, 2, _in(InputFrame.GRAB))
	seen.append_array(_step(sim, N, 25))
	assert_eq(me.state, S.HELD)
	for k in 40:
		seen.append_array(_step(sim, N, 1, _in(0, -100)))
		assert_false(me.state in [S.TUMBLE, S.HITSTUN], "not thrown")
	assert_eq(_of(seen, "throw").size(), 1)
	assert_gt(me.percent, 0)
	assert_eq([me.partner, sim.fighters[1].partner], [0, 0], "let go")


func test_with_the_power_his_blows_launch_half_as_hard_again() -> void:
	var kb: Array[int] = []
	for power: bool in [false, true]:
		var sim := _sim(28)
		sim.fighters[0].sleeve_blow = -400 if power else 0
		sim.fighters[1].percent = 40000
		var seen := _step(sim, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), 2)
		seen.append_array(_step(sim, N, 40))
		var hits := _of(seen, "hit")
		assert_eq(hits.size(), 1)
		if hits.size() == 1:
			kb.append(int(hits[0].kb))
	if kb.size() == 2:
		assert_almost_eq(kb[1], kb[0] * 3 / 2, 2)


func test_with_the_power_he_runs_at_half_speed() -> void:
	var speed: Array[int] = []
	for power: bool in [false, true]:
		var sim := _sim(260, "gladiator", 110)
		sim.fighters[0].sleeve_blow = -400 if power else 0
		_step(sim, _in(0, 127), 45)
		assert_eq(sim.fighters[0].state, S.RUN)
		speed.append(sim.fighters[0].vx)
	assert_almost_eq(speed[1], speed[0] / 2, 3)


# --- the fist of sand ---

func test_the_fist_rises_ahead_and_hits_hard_once() -> void:
	for gap: int in [45, 70, 95]:
		var sim := _sim(gap)
		var seen := _step(sim, _in(SP, 100), 2)
		seen.append_array(_step(sim, N, 45))
		var hits := _of(seen, "hit")
		assert_eq(hits.size(), 1, "from %d px" % gap)
		if hits.size() == 1:
			assert_eq([hits[0].attacker, hits[0].target, hits[0].angle], [0, 1, 4500], "from %d px" % gap)
			assert_between(int(hits[0].damage), 12500, 14500)
	for gap: int in [-30, 125]:
		var sim := _sim(gap)
		sim.fighters[0].facing = 1
		var seen := _step(sim, _in(SP, 100), 2)
		seen.append_array(_step(sim, N, 60))
		assert_eq(_of(seen, "hit").size(), 0, "%d px: behind him, or too far" % gap)


func test_the_fist_stays_where_it_rose_and_there_is_one() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 100), 2)
	_step(sim, N, 15)
	assert_ne(me.shot, 0)
	var at := Vector2i(me.shot_x, me.shot_y)
	assert_eq(at.y, sim.stage.floor_y, "out of the floor")
	_step(sim, N, 20)
	assert_eq(Vector2i(me.shot_x, me.shot_y), at)
	_step(sim, N, 40)
	assert_eq([me.shot, me.state], [0, S.IDLE])


## The fist rests 40 frames after its end, on the ground and in the air together. [frames from one to the next, pressing on every other step]
func _next_fist(from_air: bool, to_air: bool) -> int:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	me._start_special(me._moves.names.find("sspecial_air" if from_air else "sspecial"))
	for n in range(1, 200):
		var up: bool = to_air if n > 45 else from_air
		if up:  # held in the air, with the air's one fist given back
			me.y = sim.stage.floor_y - 60 * SUB
			me.vy = 0
			me.ground = -1
			me.air_used = 0
			if me.state == S.IDLE:
				me.state = S.AIR
		elif me.ground < 0:
			me.y = sim.stage.floor_y
			me.ground = 0
			me.state = S.IDLE
		_step(sim, _in(SP, 100) if n % 2 == 0 else N, 1)
		if n > 45 and me.state == S.SPECIAL and me.state_frame == 0:
			return n
	return 0


func test_the_fist_rests_after_its_end() -> void:
	for c: Array in [[false, false, 82], [false, true, 82], [true, true, 76], [true, false, 76]]:
		assert_between(_next_fist(c[0], c[1]), c[2], c[2] + 2, "from the air %s, to the air %s" % [c[0], c[1]])


func test_the_fist_and_the_rain_do_not_lock_each_other() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 100), 2)
	_step(sim, N, 48)
	assert_eq(me.state, S.IDLE)
	assert_gt(me.resting, 0)
	assert_eq(me.cooling(), 0, "the fist does not touch the rain's own time")
	_step(sim, _in(SP, 100), 2)
	assert_ne(me.state, S.SPECIAL, "no second fist yet")
	_step(sim, N, 2)
	_step(sim, _in(SP, 0, 100), 2)
	assert_eq(_doing(me), "dspecial", "the rain is free")
	assert_gt(me.cooling(), 90)
	_step(sim, N, 40)
	assert_eq(me.resting, 0, "and the fist's rest runs on through it")


func test_the_rest_is_saved_and_a_new_life_ends_it() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 100), 2)
	_step(sim, N, 50)
	var left: int = me.resting
	assert_between(left, 1, 39)
	var state := sim.save_state()
	var sum: int = sim.checksum()
	_step(sim, N, 45)
	assert_eq(me.resting, 0)
	sim.load_state(state)
	assert_eq([sim.fighters[0].resting, sim.checksum()], [left, sum])
	sim.fighters[0].resting = left - 1
	assert_ne(sim.checksum(), sum, "the checksum sees it")
	sim.fighters[0].spawn(0, 0)
	assert_eq(sim.fighters[0].resting, 0)


# --- the golden scarab ---

## [px to the side, px up, frames until he is helpless] with the stick held at (x, y) once he hangs from it.
func _fly(x: int, y: int, off := 999) -> Array:
	var sim := _sim(-140, "gladiator", 240)
	var me: Fighter = sim.fighters[0]
	me.facing = 1
	var from := Vector2i(me.x, me.y)
	_step(sim, _in(SP, 0, -100), 2)
	_step(sim, N, 11)
	for k in 200:
		_step(sim, _in(InputFrame.SHIELD if k >= off and k < off + 2 else 0, x, y), 1)
		if me.state == S.HELPLESS:
			return [(me.x - from.x) / SUB, (from.y - me.y) / SUB, k + 13]
	return [0, 0, 0]


func test_the_scarab_is_steered_and_leaves_him_helpless() -> void:
	var still := _fly(0, 0)
	assert_between(int(still[1]), 80, 110)
	assert_eq(int(still[0]), 0)
	assert_between(int(still[2]), 95, 115, "longer than the vulture's 74")
	assert_gt(int(_fly(100, 0)[0]), 60)
	assert_lt(int(_fly(-100, 0)[0]), -60)
	assert_gt(int(_fly(0, -100)[1]), int(still[1]) + 20, "faster up")
	assert_between(int(_fly(0, 100)[1]), 30, int(still[1]) - 20, "slower up")


func test_he_can_let_go_of_the_scarab() -> void:
	assert_between(int(_fly(0, 0, 30)[2]), 40, 65)


func test_the_scarab_comes_once_in_the_air() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	assert_true(me.has_up_special())
	_step(sim, _in(SP, 0, -100), 2)
	_step(sim, N, 60)
	assert_false(me.has_up_special())
	_step(sim, N, 300)
	assert_eq(me.state, S.IDLE)
	assert_true(me.has_up_special())


# --- golden rain ---

## Where a ball lands with nobody in its way, px ahead of him.
const LANDS := [56, 42, 34, 45, 62, 50]


func test_he_floats_and_six_balls_pepper_the_floor() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	var at := Vector2i(me.x, me.y)
	var left: Array[int] = []
	var burst: Array[Dictionary] = []
	for k in 100:
		for e in _step(sim, _in(SP, 0, 100) if k < 2 else N, 1):
			if e.type == "rain_ball":
				left.append(me.state_frame)
			elif e.type == "rain_burst":
				burst.append(e)
		if k == 45:
			assert_gt(sim.rain_balls(0).size(), 1, "several are out")
			assert_eq(me.pushes(), false, "a foe can walk under him")
	assert_eq(left, [25, 28, 37, 40, 50, 53] as Array[int])
	assert_eq(Vector2i(me.x, me.y), at, "his place stays")
	assert_eq(burst.size(), 6)
	for e in burst:
		assert_eq(e.y, sim.stage.floor_y)
		assert_almost_eq((int(e.x) - me.x) / SUB, int(LANDS[e.n]), 3, "ball %d" % e.n)
	assert_eq([me.state, me.shot], [S.IDLE, 0])
	assert_eq(sim.rain_balls(0).size(), 0)


func test_his_body_goes_up_with_him_and_comes_down() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 100), 2)
	for k in 88:
		_step(sim, N, 1)
		var low: int = me.hurtboxes().map(func(h: PackedInt32Array) -> int: return maxi(h[1], h[3]) + h[4]).max()
		if _doing(me) == "dspecial" and me.state_frame >= 20 and me.state_frame <= 57:
			assert_between((sim.stage.floor_y - low) / SUB, 34, 46, "frame %d" % me.state_frame)
	assert_eq(me.state, S.IDLE)
	var feet: int = me.hurtboxes().map(func(h: PackedInt32Array) -> int: return maxi(h[1], h[3]) + h[4]).max()
	assert_between((sim.stage.floor_y - feet) / SUB, -1, 6, "he stands on the floor again")


func test_the_balls_hurt_one_who_stands_there_a_little_each() -> void:
	for gap: int in [34, 45, 56]:
		var sim := _sim(gap)
		var seen := _step(sim, _in(SP, 0, 100), 2)
		seen.append_array(_step(sim, N, 98))
		var hits := _of(seen, "hit")
		assert_between(hits.size(), 1, 6, "at %d px" % gap)
		assert_true(hits.all(func(e: Dictionary) -> bool: return int(e.damage) < 3000), "about 2 % a ball")
		assert_eq(_of(seen, "rain_burst").size(), 6, "one that hits is gone: no ball bursts twice")
		assert_eq(sim.fighters[0].percent, 0)


func test_a_blow_stops_only_the_balls_he_has_not_thrown() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 0, 100), 2)
	seen.append_array(_step(sim, N, 30))
	me._enter(S.HITSTUN)
	me.stun = 20
	seen.append_array(_step(sim, N, 60))
	assert_eq([_of(seen, "rain_ball").size(), _of(seen, "rain_burst").size()], [2, 2])


func test_past_the_edge_the_balls_fall_on() -> void:
	var sim := _sim(-200, "gladiator", 385)
	sim.fighters[0].facing = 1
	var seen := _step(sim, _in(SP, 0, 100), 2)
	seen.append_array(_step(sim, N, 100))
	assert_eq([_of(seen, "rain_ball").size(), _of(seen, "rain_burst").size()], [6, 0])


func test_down_special_has_to_cool() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 100), 2)
	_step(sim, N, 90)
	assert_eq(me.state, S.IDLE)
	assert_between(me.cooling(), 60, 90)
	_step(sim, _in(SP, 0, 100), 2)
	assert_ne(me.state, S.SPECIAL, "not yet")
	_step(sim, N, 90)
	assert_eq(me.cooling(), 0)
	_step(sim, _in(SP, 0, 100), 2)
	assert_eq(_doing(me), "dspecial")


func test_the_fist_can_follow_the_rain() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 100), 2)
	_step(sim, N, 82)
	_step(sim, _in(SP, 100), 2)
	assert_eq(_doing(me), "sspecial")
	_step(sim, N, 10)
	assert_eq(me._moves.names[me.shot], "fist")


# --- the sand kick ---

func test_in_the_air_he_kicks_down_and_it_spikes() -> void:
	var sim := _sim(100)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	for f in sim.fighters:
		f.ground = -1
		f._enter(S.AIR)
	me.y -= 90 * SUB
	foe.x = me.x + 4 * SUB
	foe.y -= 45 * SUB
	foe.vy = -300
	var seen := _step(sim, _in(SP, 0, 100), 2)
	assert_eq(_doing(me), "dspecial_air")
	seen.append_array(_step(sim, N, 20))
	var hits := _of(seen, "hit")
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].angle, 27000, "straight down")
	_step(sim, N, 200)
	assert_eq([me.ground, me.state], [0, S.IDLE])


# --- side B's time, turning, the back throw, the ledge ---

func test_the_fist_strikes_on_frame_nine_also_in_the_air() -> void:
	for air: bool in [false, true]:
		var sim := _sim(70)
		var me: Fighter = sim.fighters[0]
		if air:
			me.ground = -1
			me.y -= 12 * SUB
			me._enter(S.AIR)
		var at := -1
		for k in 40:
			if not _of(_step(sim, _in(SP, 100) if k < 2 else N, 1), "hit").is_empty():
				at = me.state_frame
				break
		assert_eq([_doing(me), at], ["sspecial_air" if air else "sspecial", 9])


func test_the_sun_charge_turns_with_the_stick() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 30)
	assert_eq(me.facing, 1)
	_step(sim, _in(SP, -100), 3)
	assert_eq([_doing(me), me.facing], ["nspecial", -1])
	_step(sim, _in(SP, 100), 6)
	assert_eq(me.facing, 1)


func test_the_back_throw_steps_past_him_and_turns_round() -> void:
	var sim := _sim(20)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	_step(sim, _in(InputFrame.GRAB), 2)
	_step(sim, N, 25)
	assert_eq(me.state, S.GRAB_HOLD)
	var from: int = me.x
	var seen: Array[Dictionary] = []
	for k in 45:
		seen.append_array(_step(sim, _in(0, -100) if k < 2 else N, 1))
	assert_eq(_of(seen, "throw").size(), 1)
	assert_eq([(me.x - from) / SUB, me.facing], [19, -1])
	assert_lt(foe.x, me.x, "behind where he looked, before him now")


func test_the_ledge_attack_brings_him_up_and_strikes() -> void:
	var sim := _sim(-110, "gladiator", 300)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	me.ground = -1
	me.x = sim.stage.ledge_x(1)
	me.y = sim.stage.floor_y + 30 * SUB
	me.facing = -1
	me.ledge = 1
	me._enter(S.LEDGE_HANG)
	foe.x = sim.stage.floor_right - 45 * SUB
	_step(sim, N, 40)
	assert_eq(me.state, S.LEDGE_HANG)
	var seen := _step(sim, _in(InputFrame.ATTACK), 2)
	assert_eq(_doing(me), "ledge_attack")
	seen.append_array(_step(sim, N, 55))  # his 36 frames and the blow's freeze
	assert_eq(_of(seen, "hit").size(), 1)
	assert_eq([me.ground, me.state], [0, S.IDLE])
	assert_almost_eq((sim.stage.floor_right - me.x) / SUB, 28, 2)


# --- rollback ---

func test_every_special_replays_the_same_from_any_frame() -> void:
	var sim := _sim(100, "chief", 180)
	sim.fighters[0].sleeve_blow = Fighter.SUN_FULL - 20
	var script: Array[PackedInt32Array] = []
	for part: Array in [[_in(SP), 50], [N, 20], [_in(SP), 2], [N, 50], [_in(SP, 100), 2], [N, 60], [_in(SP, 0, 100), 2], [N, 100], [_in(SP, 0, -100), 2], [_in(0, 60, 40), 150], [N, 60]]:
		for k in int(part[1]):
			script.append(PackedInt32Array([part[0], _in(SP) if script.size() % 70 < 2 else N]))
	var states: Array[PackedInt64Array] = []
	var sums: Array[int] = []
	for row in script:
		states.append(sim.save_state())
		sim.step(row)
		sums.append(sim.checksum())
	var bad: Array[int] = []
	for at in range(0, script.size() - 10, 7):
		sim.load_state(states[at])
		for k in 10:
			sim.step(script[at + k])
		if sim.checksum() != sums[at + 9]:
			bad.append(at)
	assert_eq(bad, [] as Array[int])
