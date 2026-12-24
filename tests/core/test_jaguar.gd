extends GutTest
## The Jaguar (content/moves/macuahuitl.json, redesigns/jaguar): his file, his four specials (the leaping grab, the snake
## punch, the monkey chain, the slam) and what is only his in the normal moves.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at `at` px, `foe` `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, foe := "gladiator", at := 150) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["jaguar", foe]))
	sim.start_left = 0
	for i in 2:
		_put(sim, i, at + i * gap, 0)
		sim.fighters[i].facing = 1 if (i == 0) == (gap > 0) else -1
	return sim


## Fighter i at x px, `up` px over the floor.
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


func _of(seen: Array[Dictionary], what: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == what)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func test_his_file_is_good_and_he_is_in_the_game() -> void:
	assert_eq(Moves.from_file("res://content/moves/macuahuitl.json").errors, PackedStringArray())
	assert_true("jaguar" in Sim.fighter_list())
	assert_eq(_sim().fighters[0]._t.weight, 100)


# --- the leaping grab ---

func test_the_leap_catches_one_far_ahead_and_hurls_him_up() -> void:
	for shield: bool in [false, true]:
		var sim := _sim(90)
		var his: int = _in(InputFrame.SHIELD) if shield else N
		var seen := _step(sim, _in(SP), 2, his)
		seen.append_array(_step(sim, N, 180, his))
		assert_eq(_of(seen, "grab").size(), 1, "shield %s" % shield)
		assert_eq(_of(seen, "pummel").size(), 2, "two squeezes")
		assert_eq(_of(seen, "throw").size(), 1)
		if _of(seen, "throw").size() == 1:
			assert_between(int(_of(seen, "throw")[0].angle), 7000, 11000, "straight up")


func test_the_leap_waits_while_it_is_held_and_stops_at_the_edge() -> void:
	var sim := _sim(-60, "gladiator", 0)
	var me: Fighter = sim.fighters[0]
	me.x = sim.stage.floor_right - 40 * SUB
	me.facing = 1
	_step(sim, _in(SP), 60)
	assert_eq([_doing(me), me.state_frame], ["nspecial", 16])
	assert_gt(me.charge, 30)
	_step(sim, N, 118)
	assert_eq([me.ground, me.x], [0, sim.stage.floor_right])
	_step(sim, N, 5)
	assert_ne(me.state, S.SPECIAL, "it is over")


func test_in_the_air_it_is_one_bound_once() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 150, 250)
	me.facing = 1
	var from: int = me.x
	_step(sim, _in(SP), 2)
	assert_eq(_doing(me), "nspecial_air")
	_step(sim, N, 24)
	assert_between((me.x - from) / SUB, 30, 60)
	while me.state == S.SPECIAL:
		_step(sim, N, 1)
	if me.ground < 0:
		_step(sim, _in(SP), 2)
		assert_ne(_doing(me), "nspecial_air", "spent until he lands")


# --- the snake punch ---

func test_the_snake_sticks_one_on_the_floor_and_strikes_one_in_the_air_down() -> void:
	var sim := _sim(55)
	var seen := _step(sim, _in(SP, 100), 2)
	seen.append_array(_step(sim, N, 30))
	assert_eq(_of(seen, "stuck").size(), 1)
	assert_eq(sim.fighters[1].state, S.STUCK)
	sim = _sim(55)
	seen = _step(sim, _in(SP, 100), 2)
	seen.append_array(_step(sim, N, 20))
	_put(sim, 1, 205, 14)
	seen.append_array(_step(sim, N, 6))
	assert_eq([_of(seen, "stuck").size(), _of(seen, "hit").size()], [0, 1])


# --- the monkey chain ---

func test_the_chain_takes_a_ledge_and_he_climbs_onto_the_stage() -> void:
	for side: int in 2:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		var in_way: int = sim.stage.ledge_side(side)
		_put(sim, 0, sim.stage.ledge_x(side) / SUB - in_way * 60, -70)  # 60 px outside, 70 under the floor
		me.facing = in_way
		var seen := _step(sim, _in(SP, 0, -100), 2)
		seen.append_array(_step(sim, N, 24))
		assert_eq(_doing(me), "chain_climb", "ledge %d" % side)
		assert_eq(_of(seen, "chain").size(), 1)
		if _of(seen, "chain").size() == 1:
			assert_eq([_of(seen, "chain")[0].foe, _of(seen, "chain")[0].x], [-1, sim.stage.ledge_x(side)])
		_step(sim, N, 60)
		assert_eq([me.ground, me.state], [0, S.IDLE], "he stands on the stage")


func test_the_chain_without_a_hold_leaves_him_helpless() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, sim.stage.floor_left / SUB - 170, 0)
	me.ground = -1
	me.state = S.AIR
	me.facing = 1
	var seen := _step(sim, _in(SP, 0, -100), 2)
	seen.append_array(_step(sim, N, 36))
	assert_eq([me.state, _of(seen, "chain").size()], [S.HELPLESS, 0])


func test_the_chain_draws_a_foe_in_and_booms_him() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 200, 20)
	me.facing = 1
	_put(sim, 1, 245, 75)
	sim.fighters[1].vy = -900  # he hangs about there as it comes
	var seen := _step(sim, _in(SP, 0, -100), 2)
	seen.append_array(_step(sim, N, 110))
	assert_eq(_of(seen, "chain").size(), 1)
	assert_eq(_of(seen, "pummel").size(), 4, "four booms")
	assert_eq(_of(seen, "throw").size(), 1)
	assert_eq(sim.fighters[1].partner, 0)
	assert_ne(me.state, S.HELPLESS, "a catch on his way home does not doom him")


# --- the slam ---

func test_the_slam_rises_and_comes_down_on_him() -> void:
	var sim := _sim(20)
	var me: Fighter = sim.fighters[0]
	var top := 0
	var seen: Array[Dictionary] = []
	for k in 90:
		seen.append_array(_step(sim, _in(SP, 0, 100) if k < 2 else N, 1))
		top = maxi(top, (sim.stage.floor_y - me.y) / SUB)
	assert_between(top, 54, 66)
	assert_eq(_of(seen, "hit").size(), 1)
	assert_eq(me.ground, 0)


func test_a_missed_slam_can_be_punished() -> void:
	var sim := _sim(200)
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 150, 120)
	_step(sim, _in(SP, 0, 100), 2)
	assert_eq(_doing(me), "dspecial_air")
	while me.ground < 0:
		_step(sim, N, 1)
	assert_eq(_doing(me), "slam_land")
	_step(sim, N, 30)
	assert_eq(me.state, S.SPECIAL)


# --- the normal moves ---

func test_the_shield_charge_drives_on_only_into_a_body() -> void:
	for shield: bool in [false, true]:
		var sim := _sim(62)
		var me: Fighter = sim.fighters[0]
		var his: int = _in(InputFrame.SHIELD) if shield else N
		var seen := _step(sim, N, 12, his)
		me._start_attack(Moves.id_of("dash_attack"), 1)
		var drove := false
		for k in 70:
			seen.append_array(_step(sim, N, 1, his))
			drove = drove or _doing(me) == "dash_drive"
		assert_eq(drove, not shield)
		assert_eq(_of(seen, "shield_hit" if shield else "hit").size(), 1 if shield else 2)


func test_the_clap_springs_once_until_he_lands() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 150, 260)
	var up: int = _in(AT, 0, -100)
	_step(sim, up, 2)
	_step(sim, N, 2)
	assert_lt(me.vy, 0)
	while me.state == S.AIR_ATTACK:
		_step(sim, N, 1)
	if me.ground < 0:
		_step(sim, up, 2)
		_step(sim, N, 2)
		assert_gt(me.vy, 0, "not again")


func test_the_stamp_falls_fast_by_itself() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 150, 300)
	me._start_aerial(Moves.id_of("dair"))
	_step(sim, N, 9)
	assert_eq(me.fast_fall, 0)
	_step(sim, N, 5)
	assert_eq(me.fast_fall, 1)


func test_the_hop_back_stops_at_the_edge() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	me.x = sim.stage.floor_left + 4 * SUB
	me._start_attack(Moves.id_of("jab3"), -1)
	me.state_frame = 20
	_step(sim, N, 10)
	assert_eq(me.ground, 0)


## The axe on a shield: two and a half blows' worth.
func test_the_axe_is_very_hard_on_shields() -> void:
	var left := []
	for move: String in ["utilt", "ftilt"]:
		var sim := _sim(30)
		_step(sim, N, 12, _in(InputFrame.SHIELD))
		var before: int = sim.fighters[1].shield_hp
		sim.fighters[0]._start_attack(Moves.id_of(move), 1)
		_step(sim, N, 45, _in(InputFrame.SHIELD))
		left.append(before - sim.fighters[1].shield_hp)
	assert_gt(left[0], left[1] * 2)
	assert_gt(left[0], 28000)
