extends GutTest
## The Highlander (content/moves/claymore.json): his four specials (the ghost
## bear, the charge, the three steps with the ankle throw, the counter) and the up tilt whose wolf comes from above to in front.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "celtic_champion"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at `at` px, `foe` `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, foe := "gladiator", at := 150) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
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


func test_his_file_is_good_and_no_swing_reaches_past_the_shinobis() -> void:
	var m := Moves.from_file("res://content/moves/claymore.json")
	assert_eq(m.errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 109)
	for id in 10:
		var far := 0
		for h in m.get_move(id).hitboxes:
			far = maxi(far, maxi(absi(h.x), absi(h.x2)) + h.r)
		assert_between(far, 44 if Moves.NAMES[id] == "usmash" else 53, 65, Moves.NAMES[id])


func test_every_move_ends_by_itself() -> void:
	for id in _sim().fighters[0]._moves.list.size():
		for up: int in [0, 120]:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			var kind: int = f._moves.get_move(id).kind
			if (kind == Moves.Kind.AERIAL) != (up > 0) and kind != Moves.Kind.SPECIAL or f._moves.names[id] == "ledge_attack":
				continue
			_put(sim, 0, 200, up)
			if kind == Moves.Kind.SPECIAL:
				f._start_special(id)
			elif kind == Moves.Kind.AERIAL:
				f._start_aerial(id)
			else:
				f._start_attack(id, 1)
			_step(sim, N, 200)
			assert_eq(f.state, S.IDLE, "%s, %d px up" % [f._moves.names[id], up])


# --- the up tilt and the ghost bear ---

func test_the_wolf_bites_over_him_first_then_hardest_in_front() -> void:
	var damage := []
	for at: Array in [[2, 52], [44, 0]]:
		var sim := _sim()
		_put(sim, 1, 150 + at[0], at[1])
		sim.fighters[1].vy = -900 if at[1] > 0 else 0
		sim.fighters[0]._start_attack(Moves.id_of("utilt"), 1)
		var seen: Array[Dictionary] = []
		for k in 40:
			if at[1] > 0 and k < 14:
				_put(sim, 1, 150 + at[0], at[1])
			seen.append_array(_step(sim, N, 1))
		assert_eq(_of(seen, "hit").size(), 1, "%s" % [at])
		damage.append(sim.fighters[1].percent)
	assert_gt(damage[1], damage[0])


func test_the_bear_strikes_far_ahead_and_late() -> void:
	var sim := _sim(55)
	var seen := _step(sim, _in(SP), 2)
	seen.append_array(_step(sim, N, 20))
	assert_eq(_of(seen, "hit").size(), 0, "slow")
	seen = _step(sim, N, 8)
	assert_eq(_of(seen, "hit").size(), 1)


## He holds Special for `held` frames, then lets go; the foe is hit or not.
func _bear(sim: Sim, held: int, after := 24) -> Array[Dictionary]:
	var out := _step(sim, _in(SP), held)
	out.append_array(_step(sim, N, after))
	return out


func test_the_bear_in_four_steps_by_the_hold() -> void:
	var last := [0, 0, 0]
	for held: int in [2, 40, 70, 120]:
		var sim := _sim(45)
		var hits := _of(_bear(sim, held), "hit")
		assert_eq(hits.size(), 1, "one blow, held %d" % held)
		var now := [int(hits[0].damage), int(hits[0].kb), int(hits[0].hitlag)]
		gut.p("held %d: damage, launch, stop %s" % [held, now])
		for k in 3:
			assert_gt(now[k], last[k], "held %d" % held)
		last = now


func test_the_fuller_the_bear_the_further_it_reaches() -> void:
	var far := []
	for held: int in [2, 40, 70, 120]:
		var most := 0
		for gap in range(40, 110):
			if not _of(_bear(_sim(gap), held), "hit").is_empty():
				most = gap
		far.append(most)
	gut.p("reach by step, px between the two: %s" % [far])
	for k in 3:
		assert_gt(far[k + 1], far[k])
	var up := _sim(70)  # its wisps run along the floor: in the air there are none
	for i in 2:
		_put(up, i, up.fighters[i].x / SUB, 90)
	_step(up, _in(SP), 1)
	up.fighters[0].state_frame = 13
	up.fighters[0].charge = 100
	for i in 2:
		up.fighters[i].vy = 0
	assert_eq(_of(_step(up, N, 12), "hit").size(), 0)


## Past the end of the floor there is none for the wisps to run along: only the paws strike there.
func test_the_full_bears_wisps_stop_where_the_floor_ends() -> void:
	var far := []
	for at: int in [150, _sim().stage.floor_right / SUB - 10]:
		var most := 0
		for gap in range(40, 110):
			var sim := _sim(gap, "gladiator", at)
			_step(sim, _in(SP), 1)
			sim.fighters[0].state_frame = 13
			sim.fighters[0].charge = 100
			for k in 18:
				_put(sim, 1, at + gap, 2)
				if not _of(_step(sim, N, 1), "hit").is_empty():
					most = gap
					break
		far.append(most)
	gut.p("reach on the floor and over its end: %s" % [far])
	assert_gt(far[1], 40)
	assert_gt(far[0], far[1])


func test_the_bear_held_in_the_air_is_no_glide_home() -> void:
	var sim := _sim()
	_put(sim, 0, 200, 300)
	var f: Fighter = sim.fighters[0]
	var slow := 0
	while f.charge < 20 and f.state_frame < 30:
		_step(sim, _in(SP), 1)
		slow = maxi(slow, f.vy)
	assert_lte(slow, 300 + f._t.gravity)
	_step(sim, _in(SP), 25)
	assert_gt(f.charge, 40, "he holds it still")
	assert_gt(f.vy, 600, "and falls")


## The number of the full bear, one after the other from 0 % at the same place, that finishes him.
func _bears_to_finish(who: String, at: int, up: int) -> int:
	var percent := 0
	var stale := 0
	for n in range(1, 7):
		var sim := _sim(41, who, mini(at - 41, 386))
		var g: Fighter = sim.fighters[1]
		_put(sim, 1, 450, 0)
		_step(sim, _in(SP), 125)
		sim.fighters[0].stale = stale
		while sim.fighters[0].state_frame < 23:
			_step(sim, N, 1)
		_put(sim, 1, at, up)
		g.percent = percent
		assert_eq(_of(_step(sim, N, 6), "hit").size(), 1, "one blow, %s at %d, %d up" % [who, at, up])
		percent = g.percent
		stale = sim.fighters[0].stale
		for t in 300:
			sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.STAND)]))
			if g.state == S.RESPAWN or g.state == S.OUT:
				return n
	return 9


func test_two_full_bears_do_not_finish() -> void:
	for who: String in ["huscarl", "knight", "chief", "monk", "shinobi", "medjay", "jaguar", "celtic_champion"]:
		var n: Array = [[240, 0], [350, 0], [385, 0], [385, 20]].map(func(c: Array) -> int: return _bears_to_finish(who, c[0], c[1]))
		gut.p("%s: centre, 40 px, 5 px from the edge, there in the air: full bear %s" % [who, n])
		assert_gte(n.min(), 3, who)


func test_the_bear_turns_with_him_and_falls_by_itself() -> void:
	var sim := _sim(200)
	_step(sim, _in(SP), 30)
	_step(sim, _in(SP, -100), 2)
	assert_eq(sim.fighters[0].facing, -1, "the stick back, while he holds it")
	sim = _sim(200)
	var t := 0
	while sim.fighters[0].state_frame < 24 and t < 300:
		_step(sim, _in(SP), 1)
		t += 1
	assert_between(t, 157, 162, "after the longest hold")


## The CPU holds it for one far off or behind a shield, and lets go when he comes.
func test_the_cpu_holds_the_bear_and_lets_go() -> void:
	for row: Array in [["far", 120, N, true], ["near", 45, N, false], ["shield", 45, _in(InputFrame.SHIELD), true]]:
		var sim := _sim(row[1])
		_step(sim, _in(SP), 13, row[2])
		var mine: int = Bot.think(sim, 0, Bot.Mode.FIGHT, 9)
		assert_eq(InputFrame.held(mine, SP), row[3], row[0])
	var sim := _sim(120)
	_step(sim, _in(SP), 60)
	_put(sim, 1, 150 + 50, 0)
	assert_false(InputFrame.held(Bot.think(sim, 0, Bot.Mode.FIGHT, 9), SP), "he came")


# --- the charge ---

func test_the_charge_runs_him_down_and_stops_at_the_edge() -> void:
	var sim := _sim(110)
	var seen := _step(sim, _in(SP, 100), 2)
	seen.append_array(_step(sim, N, 70))
	assert_eq(_of(seen, "hit").size(), 1)
	sim = _sim(-60)
	var me: Fighter = sim.fighters[0]
	me.x = sim.stage.floor_right - 40 * SUB
	me.facing = 1
	_step(sim, _in(SP, 100), 2)
	_step(sim, N, 50)
	assert_eq([me.ground, me.x], [0, sim.stage.floor_right])


func test_a_press_in_the_charge_is_the_long_cut() -> void:
	var sim := _sim()
	_step(sim, _in(SP, 100), 2)
	_step(sim, N, 26)
	_step(sim, _in(AT), 2)
	assert_eq(_doing(sim.fighters[0]), "artos_cut")


# --- the three steps ---

func test_three_steps_and_a_last_jump_each_higher() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	var booms := 0
	var top := 0
	var was := 0
	_step(sim, _in(SP, 0, -127), 2)
	for k in 70:
		_step(sim, N, 1)
		booms += int(me.vy <= -1250 and was > -1250)
		was = me.vy
		top = maxi(top, (sim.stage.floor_y - me.y) / SUB)
	assert_eq(booms, 4)
	assert_between(top, 150, 175)
	assert_eq(me.state, S.HELPLESS)


## He throws the one over him straight down, and rises on.
func test_he_takes_one_over_him_by_the_ankles_and_throws_him_down() -> void:
	for off: bool in [false, true]:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		var x: int = sim.stage.floor_left / SUB - 60 if off else 200
		_put(sim, 0, x, 30)
		_put(sim, 1, x + 4, 120)
		var seen := _step(sim, _in(SP, 0, -127), 2)
		var after := 0
		for k in 60:
			seen.append_array(_step(sim, N, 1))
			if _of(seen, "throw").size() == 1:
				after = mini(after, me.vy)
		assert_eq(_of(seen, "grab").size(), 1, "off the stage %s" % off)
		assert_eq(_of(seen, "throw").size(), 1)
		if _of(seen, "throw").size() == 1:
			assert_eq(int(_of(seen, "throw")[0].angle), 27000, "straight down")
		assert_eq(after, -1500, "he has his last jump")
		if off:
			assert_gt(sim.fighters[1].y, me.y + 60 * SUB)
		else:
			assert_eq(_of(seen, "bounce").size(), 1, "a hard bounce")


func test_the_steps_take_nobody_beside_or_under_him() -> void:
	var sim := _sim(12)
	var seen := _step(sim, _in(SP, 0, -127), 2)
	seen.append_array(_step(sim, N, 60))
	assert_eq(_of(seen, "grab").size(), 0)


## At `out` px beside ledge `side`, `down` px under the floor, no jump left; the up special at once, the stick held to the stage.
func test_he_gets_home_from_afar_and_from_below() -> void:
	for stage: String in Stage.DECKS.keys() + [""]:
		for side in range(1 if Stage.OPEN_LEFT.has(stage) else 0, 2):
			for from: Array in [[110, 0], [90, 60], [60, 100], [10, 110], [10, 30], [20, -20]]:
				var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "gladiator"]), stage)
				sim.start_left = 0
				var me: Fighter = sim.fighters[0]
				var in_way: int = sim.stage.ledge_side(side)
				_put(sim, 0, sim.stage.ledge_x(side) / SUB - in_way * from[0], -from[1])
				me.ground = -1
				me.state = S.AIR
				me.jumps_left = 0
				me.facing = in_way
				_step(sim, _in(SP, 60 * in_way, -127), 2)
				var home := false
				for k in 200:
					_step(sim, _in(0, 127 * in_way if from[0] > 10 or me.y < sim.stage.floor_y + 40 * SUB else 0), 1)  # beside the wall: up first, not in under it
					if me.ground >= 0 or me.state == S.LEDGE_HANG:
						home = true
						break
				assert_true(home, "%s, ledge %d, %s px" % [stage, side, from])


# --- the counter ---

## The Gladiator's side smash into his counter, at `up` px over the floor or past the left edge.
func _countered(sim: Sim) -> Array[Dictionary]:
	var me: Fighter = sim.fighters[0]
	me._start_special(me._moves.names.find("dspecial"))
	me.state_frame = 6
	var foe: Fighter = sim.fighters[1]
	if foe.ground >= 0:
		foe._start_attack(Moves.id_of("jab1"), foe.facing)
	else:
		foe._start_aerial(Moves.id_of("nair"))
	return _step(sim, N, 20)


func test_the_counter_pins_him_drives_the_blade_in_turns_it_tears_it_out_and_leaps_off() -> void:
	var sim := _sim(24)
	var me: Fighter = sim.fighters[0]
	var seen := _countered(sim)
	assert_eq([_of(seen, "counter").size(), _of(seen, "grab").size(), me.percent], [1, 1, 0])
	assert_eq(_doing(me), "pin")
	assert_eq(sim.fighters[1].y, sim.stage.floor_y, "on the floor before him")
	var held := 0
	seen = []
	for k in 92:
		seen.append_array(_step(sim, N, 1))
		if sim.fighters[1].state == S.HELD and me.state_frame > 8:
			held += 1
			assert_eq([sim.fighters[1].x - me.x, sim.fighters[1].y], [15 * SUB * me.facing, sim.stage.floor_y], "he lies where the blade goes in")
	assert_gt(held, 55)
	assert_eq([_of(seen, "pummel").size(), _of(seen, "throw").size()], [2, 1], "in, turned, out")
	assert_eq(sim.fighters[1].percent, 18000, "15 %, as shown one on one")
	assert_lt(me.ground, 0, "he leaps off")
	assert_eq(me.drawn()[0], "pin")


func test_in_the_air_he_takes_him_down_or_stabs_there_and_springs_off() -> void:
	for off: bool in [false, true]:
		var sim := _sim()
		var me: Fighter = sim.fighters[0]
		var x: int = sim.stage.floor_left / SUB - 70 if off else 200
		_put(sim, 0, x, 90)
		_put(sim, 1, x + 16, 90)
		me.facing = 1
		sim.fighters[1].facing = -1
		var seen := _countered(sim)
		var did := PackedStringArray()
		var low := 0
		for k in 160:
			seen.append_array(_step(sim, N, 1))
			if not _doing(me) in did:
				did.append(_doing(me))
			if _doing(me) == "pin_air":
				low = maxi(low, me.y)
		assert_eq(_of(seen, "grab").size(), 1, "off the stage %s" % off)
		assert_eq(_of(seen, "throw").size(), 1)
		assert_true(("pin_off" if off else "pin") in did, "%s" % did)
		assert_lt(low, sim.stage.floor_y + 20 * SUB, "he lets go of him before he is far under the floor")


func test_a_missed_counter_stands_open_and_a_blow_from_behind_beats_it() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 100), 2)
	_step(sim, N, 48)
	assert_eq(_doing(me), "dspecial")
	assert_eq(me.state, S.SPECIAL)
	sim = _sim(24)
	sim.fighters[0].facing = -1
	var seen := _countered(sim)
	assert_eq(_of(seen, "counter").size(), 0)


## The Warchief's thrown axe stops at the blade and nobody is caught.
func test_a_shot_is_only_stopped() -> void:
	var sim := _sim(100, "chief")
	var me: Fighter = sim.fighters[0]
	var seen: Array[Dictionary] = []
	_step(sim, N, 2, _in(SP))
	for k in 90:
		if sim.fighters[1].shot > 0 and absi(sim.fighters[1].shot_x - me.x) < 50 * SUB and me.state == S.IDLE:
			me._start_special(me._moves.names.find("dspecial"))
			me.state_frame = 6
		seen.append_array(_step(sim, N, 1))
	assert_eq([_of(seen, "counter").size(), _of(seen, "grab").size(), me.percent], [1, 0, 0])


## An axe the caught one threw before flies past the one who holds him.
func test_what_the_held_one_threw_before_does_not_free_him() -> void:
	var sim := _sim(24, "chief")
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	_countered(sim)
	_step(sim, N, 20)
	assert_eq([_doing(me), foe.state], ["pin", S.HELD])
	for mv: Moves.Move in foe._moves.list:
		if mv != null and mv.shot > 0:
			foe.shot = mv.shot
			foe.shot_left = 40
	assert_gt(foe.shot, 0)
	foe.shot_x = me.x + 40 * SUB * me.facing
	foe.shot_y = me.y - 25 * SUB
	foe.shot_dir = -me.facing
	foe.shot_age = 0
	foe.shot_mask = 0
	_step(sim, N, 20)
	assert_eq([_doing(me), me.percent, foe.state], ["pin", 0, S.HELD])
	assert_lt((foe.shot_x - me.x) * me.facing, 0, "it went through his place")


# --- the CPU ---

func test_the_cpu_uses_every_special_and_comes_home() -> void:
	var used := {}
	var all := ["nspecial", "sspecial", "uspecial", "ankles", "dspecial", "collar"]
	for seed_value in 40:  # until each was seen; "collar": the counter answered a blow. Whether it then catches a body (pin) is luck; the test of the counter has that
		if used.has_all(all):
			break
		for foe: String in ["gladiator", "chief"]:
			var sim := Sim.new(2, 1 + seed_value, 3, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
			for k in 3600:
				sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
				if sim.fighters[0].state == S.SPECIAL:
					used[_doing(sim.fighters[0])] = true
	for move: String in all:
		assert_true(used.has(move), "%s in %s" % [move, used.keys()])
	for level: int in [1, 5, 9]:
		var lost := []
		for side in 2:
			for out: int in [10, 30, 60, 90]:
				for down: int in [-30, 20, 60, 100]:
					if down == 100 and out > 30:
						continue
					var sim := _sim()
					var me: Fighter = sim.fighters[0]
					_put(sim, 0, sim.stage.ledge_x(side) / SUB - sim.stage.ledge_side(side) * out, -down)
					me.ground = -1
					me.state = S.AIR
					me.jumps_left = 0
					var lives: int = me.lives
					for k in 400:
						_step(sim, Bot.think(sim, 0, Bot.Mode.FIGHT, level), 1)
						if me.lives < lives or me.ground >= 0 or me.state == S.LEDGE_HANG:
							break
					if me.lives < lives:
						lost.append([side, out, down])
		assert_lte(lost.size(), 3, "level %d, of 28: %s" % [level, lost])


## The ancestor who repeats two of his smashes strikes with his own sword, a little over the Highlander's, weaker, and nobody twice.
func test_the_ancestors_sword_strikes_too() -> void:
	for c: Array in [["fsmash", 1], ["dsmash", -1]]:
		for up: int in [24, 0]:
			var sim := _sim()
			var tags: Array[bool] = []
			sim.fighters[0].facing = 1
			sim.fighters[0]._start_attack(Moves.id_of(c[0]), 1)
			for n in 60:
				if sim.fighters[1].hitlag == 0 and tags.is_empty():
					_put(sim, 1, sim.fighters[0].x / SUB + int(c[1]) * 46, up)
				sim.step(PackedInt32Array([N, N]))
				for e: Dictionary in sim.events:
					if e.type == "hit" and e.attacker == 0:
						tags.append(e.tags.has("spirit"))
			assert_eq(tags, [up > 0] as Array[bool], "%s, %d px up" % [c[0], up])
