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
	assert_eq(_sim().fighters[0]._t.weight, 116)  # a tank (the owner)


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
	_put(sim, 0, sim.stage.floor_left / SUB - 190, 0)
	me.ground = -1
	me.state = S.AIR
	me.facing = 1
	var seen := _step(sim, _in(SP, 0, -100), 2)
	seen.append_array(_step(sim, N, 42))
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


## The owner: "Make sure he can actually recover well also with his recovery." He at `out` px beside ledge `side`, `down` px under
## the floor, no jump left; the up special at once, then the stick held to the stage.
func _comes_home(sim: Sim, side: int, out: int, down: int, facing := 1) -> bool:
	var me: Fighter = sim.fighters[0]
	var in_way: int = sim.stage.ledge_side(side)
	_put(sim, 0, sim.stage.ledge_x(side) / SUB - in_way * out, -down)
	me.ground = -1
	me.state = S.AIR
	me.jumps_left = 0
	me.facing = in_way * facing
	_step(sim, _in(0, 127 * in_way), 8)  # held from before: no fresh push turns him
	_step(sim, _in(SP, 60 * in_way, -127), 2)
	for k in 240:  # one the chain caught instead lets him throw it again
		_step(sim, _in(SP, 60 * in_way, -127) if me.state == S.AIR and k % 2 == 0 and me.has_up_special() else _in(0, 127 * in_way), 1)
		if me.ground >= 0 or me.state == S.LEDGE_HANG:
			return true
	return false


func test_he_gets_back_from_afar_and_from_below() -> void:
	for stage: String in Stage.DECKS.keys() + [""]:
		for side in range(1 if Stage.OPEN_LEFT.has(stage) else 0, 2):
			for from: Array in [[120, 0], [100, 60], [60, 90], [10, 110], [-12, 100], [10, 30], [20, -20]]:
				for facing: int in [1, -1]:
					var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["jaguar", "gladiator"]), stage)
					sim.start_left = 0
					assert_true(_comes_home(sim, side, from[0], from[1], facing), "%s, ledge %d, %s px, facing %d" % [stage, side, from, facing])


func test_the_chain_draws_him_out_from_under_the_stage_before_up() -> void:
	for stage: String in Stage.DECKS:
		var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["jaguar", "gladiator"]), stage)
		sim.start_left = 0
		var me: Fighter = sim.fighters[0]
		var st: Stage = sim.stage
		var under := 0
		for side in range(1 if Stage.OPEN_LEFT.has(stage) else 0, 2):
			for deep in [0, 8, 16, 23, 29]:
				for gap in 6:
					_put(sim, 0, st.ledge_x(side) / SUB + st.ledge_side(side) * deep, -((st.floor_bottom - st.floor_y) / SUB + Fighter.HEIGHT_PX + gap))
					me.ground = -1
					me.facing = st.ledge_side(side)
					me._start_special(me._moves.names.find("uspecial"))
					me.state_frame = 21
					if not me._chain_bites(st, me._now()):
						continue
					under += 1
					for k in 40:
						_step(sim, N, 1)
						if me.state_frame > me._now().pull.y:
							break
						assert_false(me.x + Fighter.HALF_W > st.floor_left and me.x - Fighter.HALF_W < st.floor_right
								and me.y > st.floor_y and me.y - Fighter.HEIGHT < st.floor_bottom, "%s, ledge %d, %d in, %d under, frame %d" % [stage, side, deep, gap, me.state_frame])
		assert_gt(under, 0, stage + ": the chain bites from under it")


func test_the_drawn_chain_never_goes_through_a_corner() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	var at: PackedInt32Array = me._moves.get_move(me._moves.names.find("uspecial")).seize_box
	for part in range(1, 5):  # the corner on the chain, a quarter of it out to the whole
		_put(sim, 0, 0, 30)
		me.x = sim.stage.ledge_x(0) - (at[0] + (at[2] - at[0]) * part / 4) * SUB
		me.y = sim.stage.floor_y - (at[1] + (at[3] - at[1]) * part / 4) * SUB
		me.facing = 1
		me._start_special(me._moves.names.find("uspecial"))
		me.state_frame = 21
		assert_true(me._chain_bites(sim.stage, me._now()), "%d of 4" % part)


func test_a_hit_gives_the_chain_back_and_a_foe_on_the_ledge_does_not_stop_it() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_put(sim, 0, 40, 0)
	me.ground = -1
	me.state = S.AIR
	_step(sim, _in(SP, 0, -127), 4)
	assert_false(me.has_up_special())
	me.take_hit(40000, 4500, 0, 1, 4)
	assert_true(me.has_up_special())
	sim = _sim()
	var foe: Fighter = sim.fighters[1]
	foe.spawn(sim.stage.ledge_x(0) / SUB - 10, sim.stage.floor_y / SUB + 5)
	for k in 30:
		if foe.state != S.LEDGE_HANG:
			_step(sim, N, 1)
	assert_eq(foe.state, S.LEDGE_HANG)
	assert_true(_comes_home(sim, 0, 80, 60), "past the one who hangs there, or with him")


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


## The owner, 29 Dec 2026: "He falls too fast, so it doesn't lend him into doing good spikes." Out over the edge, down and
## Attack at once and held: it spikes on its first and its last strong frame, he never falls fast, and he gets home.
func test_the_stamp_spikes_over_the_edge_and_he_gets_home() -> void:
	for at: int in [11, 16]:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		_put(sim, 0, sim.stage.floor_right / SUB + 40, 20)
		me.vy = 1
		var seen: Array[Dictionary] = []
		while me.state_frame < at - 1 or me.state != S.AIR_ATTACK:
			_step(sim, _in(AT, 0, 127), 1)
		_put(sim, 1, me.x / SUB, 0)
		sim.fighters[1].y = me.y + 25 * SUB
		sim.fighters[1].ground = -1
		sim.fighters[1].state = S.AIR
		while me.state == S.AIR_ATTACK:
			seen.append_array(_step(sim, _in(0, 0, 127), 1))
			assert_eq(me.fast_fall, 0)
		var hits := _of(seen, "hit")
		assert_eq(hits.size(), 1, "frame %d" % at)
		assert_true(hits.size() > 0 and hits[0].tags.has("sweetspot"), "frame %d: the spike" % at)
		for k in 240:
			if me.ground >= 0:
				break
			_step(sim, Bot.think(sim, 0, Bot.Mode.FIGHT), 1)
		assert_gte(me.ground, 0, "frame %d: home" % at)
		assert_eq(me.lives, 9, "not by a KO")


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
