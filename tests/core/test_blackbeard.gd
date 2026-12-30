extends GutTest
## Blackbeard (content/moves/cutlass.json), off the roster until he is drawn: the jab chain, the monkey thrown, bounced
## and away, the rum and the pistol that lights it, the plank and the monkey's reach for the ledge, the ghost ship.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "pirate"
const FOE := "knight"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at `at` px, the foe `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, at := 150, stage := "") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, FOE]), stage)
	sim.start_left = 0
	for i in 2:
		_put(sim, i, at + i * gap, 0)
		sim.fighters[i].facing = 1 if (i == 0) == (gap > 0) else -1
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


func _of(seen: Array[Dictionary], what: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == what)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func _id(f: Fighter, move: String) -> int:
	return f._moves.names.find(move)


func _shot(f: Fighter) -> String:
	return f._moves.names[f.shot] if f.shot != 0 else ""


func test_his_file_is_good_and_he_is_not_on_the_roster() -> void:
	assert_eq(Moves.from_file("res://content/moves/cutlass.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 98)
	assert_false(WHO in Sim.fighter_list())


func test_every_move_ends_by_itself() -> void:
	for id in _sim().fighters[0]._moves.list.size():
		for up: int in [0, 120]:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			var mv: Moves.Move = f._moves.get_move(id)
			if (mv.kind == Moves.Kind.AERIAL) != (up > 0) and mv.kind != Moves.Kind.SPECIAL or mv.name == "ledge_attack" or mv.pet or mv.name == "bottle":
				continue
			_put(sim, 0, 200, up)
			if mv.kind == Moves.Kind.SPECIAL:
				f._start_special(id)
			elif mv.kind == Moves.Kind.AERIAL:
				f._start_aerial(id)
			else:
				f._start_attack(id, 1)
			_step(sim, N, 200)
			assert_eq(f.state, S.IDLE, "%s, %d px up" % [mv.name, up])


# --- the jab ---

func test_held_attack_is_three_cuts_and_the_hard_one() -> void:
	assert_eq(_cuts(90).slice(0, 4), PackedStringArray(["jab1", "jab2", "jab3", "jab_end"]))


func test_letting_go_after_two_cuts_ends_in_the_hard_one() -> void:
	assert_eq(_cuts(16).slice(0, 3), PackedStringArray(["jab1", "jab2", "jab_end"]))


## The jabs in turn, Attack held for so many ticks.
func _cuts(held: int) -> PackedStringArray:
	var sim := _sim()
	var seen := PackedStringArray()
	for k in 90:
		_step(sim, _in(AT) if k < held else N, 1)
		if seen.is_empty() or seen[-1] != _doing(sim.fighters[0]):
			seen.append(_doing(sim.fighters[0]))
	return seen


func test_one_tap_is_one_cut() -> void:
	var sim := _sim()
	_step(sim, _in(AT), 1)
	var was := {}
	for k in 40:
		_step(sim, N, 1)
		was[_doing(sim.fighters[0])] = true
	assert_false(was.has("jab2") or was.has("jab_end"))


func test_the_held_jab_lets_a_foe_go_in_the_end() -> void:
	var sim := _sim(26)
	_step(sim, _in(AT), 600)
	assert_lt(sim.fighters[1].percent, 60000)


# --- the monkey thrown ---

func test_the_monkey_scratches_falls_off_and_comes_home() -> void:
	var sim := _sim(90)
	var me: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP), 2)
	seen.append_array(_step(sim, N, 60))
	assert_eq(_of(seen, "hit").size(), 1)
	assert_eq(_shot(me), "monkey_on")
	assert_false(me.pet_home())
	seen = _step(sim, N, 60)
	assert_gte(_of(seen, "damage").size(), 3, "scratch after scratch")
	assert_eq(_shot(me), "monkey_home")
	seen = _step(sim, N, 200)
	assert_eq(_of(seen, "shot_back").size(), 1)
	assert_eq(me.shot, 0)


func test_a_shield_or_a_miss_sends_the_monkey_back_without_a_scratch() -> void:
	for gap: int in [90, 260]:
		var sim := _sim(gap)
		var his: int = _in(InputFrame.SHIELD) if gap == 90 else N
		_step(sim, N, 10, his)
		var seen := _step(sim, _in(SP), 2, his)
		seen.append_array(_step(sim, N, 260, his))
		assert_eq(_of(seen, "damage").size() + _of(seen, "hit").size(), 0, "%d" % gap)
		assert_eq(sim.fighters[0].shot, 0, "%d" % gap)


func test_the_side_tilt_and_the_back_air_reach_farther_with_the_monkey() -> void:
	for move: String in ["ftilt", "bair"]:
		var far := []
		for away in 2:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			if away == 1:
				f.shot = _id(f, "monkey_home")
				f.shot_left = 300
			f.move = _id(f, move)
			f.state = S.ATTACK if move == "ftilt" else S.AIR_ATTACK
			var reach := 0
			for at in f._now().len:
				f.state_frame = at
				for b in sim.hitboxes(0):
					reach = maxi(reach, maxi(absi(b[0] - f.x), absi(b[2] - f.x)) + b[4])
			far.append(reach)
		assert_gt(far[0], far[1] + 8 * SUB, move)
		assert_gt(far[1], 0, move)


func test_the_monkey_bounces_off_the_floor_and_off_a_foe_back_into_his_hand() -> void:
	for foe_x: int in [150, 300]:
		var sim := _sim()
		_put(sim, 0, 150, 90)
		_put(sim, 1, foe_x, 0)
		var seen := _step(sim, _in(SP, 0, 127), 2)
		seen.append_array(_step(sim, N, 50))
		assert_eq(_of(seen, "hit").size(), 1 if foe_x == 150 else 0, "%d" % foe_x)
		assert_eq(_of(seen, "shot_back").size(), 1, "%d" % foe_x)
		assert_eq(sim.fighters[0].shot, 0)


# --- the rum and the pistol ---

func test_the_rum_soaks_and_only_then_the_blast_burns() -> void:
	var hurt := []
	for soaked in 2:
		var sim := _sim(40)
		var me: Fighter = sim.fighters[0]
		me.set_wet(1, 100 * soaked)
		var seen := _step(sim, _in(SP, 100), 2)
		seen.append_array(_step(sim, N, 200))
		assert_eq(_of(seen, "hit").size(), 1)
		assert_eq(_of(seen, "ignite").size(), soaked)
		assert_eq(_of(seen, "damage").size(), 10 * soaked if sim.fighters[1].lives == 9 else 0)
		assert_eq(me.wet(1), 0, "burnt out")
		hurt.append(sim.fighters[1].percent)
	assert_gt(hurt[1], hurt[0] + 10000)


func test_the_bottle_soaks_whom_it_hits_and_dries() -> void:
	var sim := _sim(90)
	var me: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 0, 127), 2)
	seen.append_array(_step(sim, N, 60))
	assert_eq(_of(seen, "soaked").size(), 1)
	assert_gt(me.wet(1), 0)
	_step(sim, N, 480)
	assert_eq(me.wet(1), 0)


func test_the_down_smash_behind_him_lights_the_rum_too() -> void:
	var sim := _sim(-30, 200)
	var me: Fighter = sim.fighters[0]
	me.facing = 1
	me.set_wet(1, 200)
	me._start_attack(Moves.id_of("dsmash"), 1)
	assert_eq(_of(_step(sim, N, 60), "ignite").size(), 1)


func test_each_foe_has_his_own_rum() -> void:
	var f: Fighter = _sim().fighters[0]
	f.set_wet(3, Fighter.WET_MAX)
	f.set_wet(1, -120)
	f.set_wet(0, 7)
	assert_eq([f.wet(0), f.wet(1), f.wet(2), f.wet(3)], [7, -120, 0, Fighter.WET_MAX])


# --- the ghost ship, the plank ---

func test_the_ghost_ship_strikes_over_him_and_hardest_before_him() -> void:
	var damage := []
	for at: Array in [[2, 60], [38, 0]]:
		var sim := _sim()
		sim.fighters[0]._start_attack(Moves.id_of("utilt"), 1)
		var seen: Array[Dictionary] = []
		for k in 40:
			if k < 14:
				_put(sim, 1, 150 + at[0], at[1])
			seen.append_array(_step(sim, N, 1))
		assert_eq(_of(seen, "hit").size(), 1, "%s" % [at])
		damage.append(sim.fighters[1].percent)
	assert_gt(damage[1], damage[0])


func test_the_monkey_pulls_him_to_a_ledge_only_when_he_has_it() -> void:
	var pulled := []
	for away in 2:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		_put(sim, 0, sim.stage.floor_left / SUB - 60, -60)
		me.jumps_left = 0
		me.facing = 1
		if away == 1:
			me.shot = _id(me, "monkey_home")
			me.shot_left = 300
		var was := false
		_step(sim, _in(SP, 0, -127), 2)
		for k in 75:
			if away == 1:
				me.shot_age = 1
			_step(sim, N, 1)
			was = was or _doing(me) == "monkey_pull"
		pulled.append(was)
	assert_eq(pulled, [true, false])


func test_he_gets_home_from_afar_and_from_below() -> void:
	for stage: String in Stage.DECKS.keys() + [""]:
		for side in 2:
			for from: Array in [[100, 0], [80, 50], [50, 80], [10, 90], [20, -20]]:
				var sim := _sim(200, 150, stage)
				var me: Fighter = sim.fighters[0]
				var in_way: int = sim.stage.ledge_side(side)
				_put(sim, 0, sim.stage.ledge_x(side) / SUB - in_way * from[0], -from[1])
				me.jumps_left = 0
				me.facing = in_way
				_step(sim, _in(SP, 60 * in_way, -127), 2)
				var home := false
				for k in 200:
					_step(sim, _in(0, 127 * in_way if from[0] > 10 or me.y < sim.stage.floor_y + 40 * SUB else 0), 1)
					if me.ground >= 0 or me.state == S.LEDGE_HANG:
						home = true
						break
				assert_true(home, "%s, ledge %d, %s px" % [stage, side, from])


# --- the state, the CPU ---

func test_a_state_taken_back_in_the_middle_of_it_all_goes_the_same_way() -> void:
	var sim := _sim(80)
	sim.fighters[0].set_wet(1, 300)
	_step(sim, _in(SP), 2)
	_step(sim, N, 50)
	var kept := sim.save_state()
	_step(sim, _in(SP, 100), 150)
	var end: int = sim.checksum()
	sim.load_state(kept)
	_step(sim, _in(SP, 100), 150)
	assert_eq(sim.checksum(), end)


func test_the_cpu_uses_every_special_and_stays_on_the_stage() -> void:
	var used := {}
	var wet := 0
	for n in 4:
		var sim := Sim.new(2, n + 1, 3, Tuning.from_file(), null, PackedStringArray([WHO, FOE]))
		sim.start_left = 0
		var alone := 0
		for k in 3600:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT, 1)]))
			if sim.fighters[0].move >= 0 and sim.fighters[0].attacking():
				used[_doing(sim.fighters[0])] = true
			wet += _of(sim.events, "soaked").size()
			alone += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko" and e.player == 0 and e.attacker < 0).size()
		assert_lte(alone, 1, "falls nobody dealt, seed %d" % n)
	for move: String in ["nspecial", "sspecial", "dspecial", "dspecial_air"]:  # uspecial: only once he is off, see below
		assert_true(used.has(move), move)
	assert_gt(wet, 0, "the bottle finds its man")


func test_the_cpu_runs_in_on_one_it_has_soaked_and_lights_him() -> void:
	for gap: int in [40, 110]:
		var sim := _sim(gap, 120)
		sim.fighters[0].set_wet(1, 480)
		var lit := 0
		for k in 240:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), N]))
			lit += _of(sim.events, "ignite").size()
		assert_eq(lit, 1, "%d px" % gap)


func test_the_cpu_brings_him_home() -> void:
	for level: int in [1, 9]:
		var lost := []
		var pulled := false
		for side in 2:
			for out: int in [30, 60, 90]:
				for down: int in [-30, 20, 50]:
					var sim := _sim()
					var me: Fighter = sim.fighters[0]
					_put(sim, 0, sim.stage.ledge_x(side) / SUB - sim.stage.ledge_side(side) * out, -down)
					me.jumps_left = 0
					me.ground = -1
					me.state = S.AIR
					for k in 300:
						sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, level), N]))
						pulled = pulled or _doing(me) == "uspecial"
						if me.lives < 9 or me.ground >= 0 or me.state == S.LEDGE_HANG:
							break
					if me.lives < 9:
						lost.append([side, out, down])
		assert_eq(lost, [], "level %d" % level)
		assert_true(pulled, "uspecial, level %d" % level)
